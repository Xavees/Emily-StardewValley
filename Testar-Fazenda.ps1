param(
    [string]$GamePath='C:\Program Files (x86)\Steam\steamapps\common\Stardew Valley',
    [string]$ServerId,
    [string]$ChannelId,
    [switch]$PrepareOnly,
    [switch]$Reconnect,
    [switch]$Stability,
    [switch]$Compatibility,
    [switch]$Lifecycle,
    [switch]$RepeatLifecycle,
    [switch]$GatewayLifecycle,
    [switch]$DirectExit,
    [switch]$Multiplayer,
    [switch]$Diagnostics,
    [switch]$DiagnosticFailure,
    [switch]$Alpha4Farm,
    [ValidatePattern('^FT0[89]-[a-f0-9]{32}$')][string]$Alpha4Run
)
$ft09 = $Alpha4Run -like 'FT09-*'
$recovery9 = $ft09 -and $Reconnect
if ($recovery9) {
    if ($Compatibility -or $GatewayLifecycle -or $Diagnostics -or $DiagnosticFailure -or $Lifecycle -or $Multiplayer -or $Alpha4Farm -or $RepeatLifecycle -or $DirectExit -or $Stability) { throw 'FT09 reconexao exige Emily isolada.' }
} elseif ($ft09 -and !($GatewayLifecycle -and $Compatibility)) { throw 'FT09 exige Gateway com os tres mods.' }
if ($Alpha4Farm -and !$Alpha4Run) { throw 'Informe -Alpha4Run com a rodada aprovada.' }
if ($Alpha4Run -and !$recovery9) {
    if ($DiagnosticFailure -or $Diagnostics) { throw 'FT08 exige uma sessao separada.' }
    if ($GatewayLifecycle) {
        if ($Alpha4Farm -or $Lifecycle -or $RepeatLifecycle -or $Multiplayer -or ($Compatibility -and !$ft09) -or $Stability -or $Reconnect -or $DirectExit) {
            throw 'FT08 Gateway exige uma sessao isolada.'
        }
    } else { $Diagnostics = $true }
}
if ($DiagnosticFailure) { $Diagnostics = $true }
$ErrorActionPreference = 'Stop'
if ($Diagnostics) {
    if ($GatewayLifecycle -or $DirectExit -or $Stability -or $Reconnect -or ($Compatibility -and !$Alpha4Farm) -or $Multiplayer -or $RepeatLifecycle -or $Lifecycle) { throw 'Diagnostico exige um teste separado.' }
    $Lifecycle = $true
}
if ($Multiplayer) {
    if ($RepeatLifecycle -or $Compatibility -or $DirectExit) { throw 'Multiplayer exige um ciclo simples.' }
    $Lifecycle = $true
}
if ($DirectExit) {
    if ($Stability) { throw 'Saida direta e estabilidade sao testes separados.' }
    $GatewayLifecycle = $true
}
if ($Reconnect -and $Stability) { throw 'Escolha apenas um teste.' }
if ($GatewayLifecycle -and $Reconnect) { throw 'Escolha apenas um teste.' }
$restrictedTest = $Reconnect -or $Stability -or $GatewayLifecycle
if ($RepeatLifecycle) { $Lifecycle = $true }
if ($Lifecycle -and $restrictedTest) { throw 'FT05 exige uma sessao isolada.' }
if ($Compatibility -and $RepeatLifecycle) { throw 'Compatibilidade exige um ciclo por teste.' }
$sharedGateway = $Compatibility -and $GatewayLifecycle
if ($Compatibility -and ($Reconnect -or $Stability -or $DirectExit)) { throw 'Compatibilidade exige um ciclo simples.' }
$offline = $Lifecycle -or ($Compatibility -and !$sharedGateway)
function Get-EmilySha256([string]$path) {
    # Use the same SHA-256 algorithm even when PowerShell 5.1 can't load Get-FileHash.
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $stream = [System.IO.File]::OpenRead($path)
        try { return [System.BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '') }
        finally { $stream.Dispose() }
    } finally { $sha.Dispose() }
}
function Test-EmilyStatusKey([long]$nowMs) {
    # Ignore key repeats until the user has released S for at least one second.
    $allowed = ($nowMs - $script:lastStatusKeyMs) -ge 1000
    $script:lastStatusKeyMs = $nowMs
    return $allowed
}
function Read-EmilyIdentifier([string]$label, [string]$value) {
    while ($value -cnotmatch '^[1-9][0-9]{0,19}$' -or !($value -as [uint64])) {
        $value = (Read-Host $label).Trim()
    }
    return $value
}
function Assert-EmilyClosed {
    if (Get-Process -Name StardewModdingAPI,'Stardew Valley',Emily.Cli -ErrorAction SilentlyContinue) {
        throw 'Feche o jogo e a CLI normalmente antes do teste.'
    }
}
function Write-EmilyEvent([string]$eventName) {
    Add-Content -LiteralPath $report -Value ("{0:HH:mm:ss} {1}" -f (Get-Date),$eventName)
    Write-Host $eventName
}
function Test-EmilyGatewayAccess {
    Add-Type -AssemblyName System.Net.Http
    $handler = [System.Net.Http.HttpClientHandler]::new()
    $handler.AllowAutoRedirect = $false
    $client = [System.Net.Http.HttpClient]::new($handler)
    $response = $null
    try {
        $client.Timeout = [TimeSpan]::FromSeconds(12)
        $client.DefaultRequestHeaders.Authorization = [System.Net.Http.Headers.AuthenticationHeaderValue]::new('Bot',$info.EnvironmentVariables['EMILY_DISCORD_TOKEN'])
        $response = $client.GetAsync('https://discord.com/api/v10/gateway/bot',[System.Net.Http.HttpCompletionOption]::ResponseHeadersRead).GetAwaiter().GetResult()
        $code = [int]$response.StatusCode
        Write-EmilyEvent "GATEWAY_API_HTTP_$code"
        return ($code -eq 200)
    } catch {
        Write-EmilyEvent 'GATEWAY_API_REQUEST_FAILED'
        return $false
    } finally {
        if ($response) { $response.Dispose() }
        $client.Dispose()
    }
}
function Send-EmilyCommand([ValidateSet('emily_status','emily_config','emily_discord status','emily_discord start','emily_discord test','emily_discord stop')][string]$command) {
    # SMAPI 4.5.2 Windows uses UTF-16LE on redirected console streams.
    $bytes = [Text.Encoding]::Unicode.GetBytes($command + [Environment]::NewLine)
    $pipe = $process.StandardInput.BaseStream
    $pipe.Write($bytes,0,$bytes.Length)
    $pipe.Flush()
}
function Get-EmilyEvent([string]$line) {
    if ($line -notmatch '\[Emily 2\.0 Foundation\]\s+(?:EMILY \| )?(.*)$') { return }
    $message = $Matches[1]
    switch -Regex ($message) {
        '^EMILY READY \| schema=11 \|' { return 'DB_READY' }
        '^EMILY CONFIG \| mode=gateway \| token_present=True' { return 'CONFIG_OK' }
        '^Gateway ready$' { return 'READY' }
        '^Farm session active$' { return 'FARM_OPEN' }
        '^Farm session closed$' { return 'FARM_CLOSED' }
        '^Farm startup cancelled$' { return 'FARM_START_CANCELLED' }
        '^Gateway resumed$' { return 'RESUMED' }
        '^Gateway disconnected$' { return 'DISCONNECTED' }
        '^Gateway socket opened$' { return 'SOCKET_OPENED' }
        '^Gateway socket error$' { return 'SOCKET_ERROR' }
        '^Guild command registered$' { return 'REGISTERED' }
        '^Bot test delivered$' { return 'DELIVERED' }
        '^Slash acknowledged$' { return 'SLASH_OK' }
        '^Button acknowledged$' { return 'BUTTON_OK' }
        '^mode=stopped \| gateway_ready=False \| command_registered=False$' {
            if ($line -match '\] EMILY \| mode=stopped ') { return 'STOP_COMPLETED' }
            return 'STOPPED'
        }
        '^mode=gateway \| gateway_ready=True \| command_registered=True' { return 'ONLINE' }
        '^mode=gateway ' { return 'CONNECTING' }
        '^Discord requires an initialized foundation and an active host' { return 'HOST_REQUIRED' }
        '^(CHANNEL_ACCESS view=(True|False) send=(True|False)|SCOPE_DENIED guild_match=(True|False) channel_match=(True|False)|MESSAGE_SEND HTTP [0-9]{3}|CHANNEL_LOOKUP HTTP [0-9]{3}|DESTINATION_MISMATCH)$' { return $message }
        '(?i)error|failed|disabled|invalid|busy|already in use' { return 'CHECK_CONSOLE' }
    }
}

if (!$PrepareOnly -and (Get-Process -Name StardewModdingAPI,'Stardew Valley',Emily.Cli -ErrorAction SilentlyContinue)) {
    Write-Host 'Feche o Stardew Valley, o SMAPI e a CLI normalmente. Esta janela vai aguardar.'
    while (Get-Process -Name StardewModdingAPI,'Stardew Valley',Emily.Cli -ErrorAction SilentlyContinue) {
        Start-Sleep -Seconds 2
    }
}
if (!$offline) {
    $guild = Read-EmilyIdentifier 'ID do servidor de teste' $ServerId
    $channel = Read-EmilyIdentifier 'ID do canal de teste' $ChannelId
}
$game = (Resolve-Path -LiteralPath $GamePath).ProviderPath
$package = Join-Path $PSScriptRoot 'build\FT04-check'
if ($Lifecycle -or $GatewayLifecycle -or $recovery9) {
    $package = Join-Path $PSScriptRoot 'build\FT05-check'
    if ($Diagnostics) { $package = Join-Path $PSScriptRoot 'build\FT06-check' }
    $expectedVersion = '2.0.0-alpha.3'
    if ($Alpha4Run) {
        $runFolder = Join-Path "$PSScriptRoot\build" $Alpha4Run
        $approved = Get-Content -LiteralPath "$runFolder\report.json" -Raw | ConvertFrom-Json
        if ($approved.run -ne $Alpha4Run -or $approved.status -ne 'PASS' -or $approved.steps.Package.status -ne 'PASS') {
            throw 'FT08 sem aprovacao da suite local.'
        }
        if ($ft09 -and $approved.steps.Upgrade.status -ne 'PASS') { throw 'FT09 sem ensaio de atualizacao aprovado.' }
        $package = Join-Path $runFolder 'package'
        $expectedVersion = '2.0.0-alpha.4'
    }
    $manifest = Get-Content -LiteralPath "$package\manifest.json" -Raw | ConvertFrom-Json
    if ($manifest.UniqueID -ne 'Xavees.EmilyFoundation' -or $manifest.Version -ne $expectedVersion) { throw 'Pacote de teste invalido.' }
}
$installed = Join-Path $game 'Mods\EmilyFoundation'
$session = Join-Path $PSScriptRoot ('build\FarmTest-' + [guid]::NewGuid().ToString('N'))
$mods = Join-Path $session 'Mods'
$mod = Join-Path $mods 'EmilyFoundation'
$report = Join-Path $session 'events.txt'
[void](New-Item -ItemType Directory -Path "$mod\migrations" -Force)
[void](New-Item -ItemType Directory -Path "$mod\foundation-data")
# Copy only verified application files. Never copy the host database, config, or another mod.
$names = @('manifest.json','Emily.Application.dll','Emily.Domain.dll','Emily.Infrastructure.dll',
    'Emily.Mod.dll','Dapper.dll','DSharpPlus.dll','e_sqlite3.dll','Microsoft.Bcl.AsyncInterfaces.dll',
    'Microsoft.Data.Sqlite.dll','Microsoft.Extensions.Logging.Abstractions.dll','Newtonsoft.Json.dll',
    'SQLitePCLRaw.batteries_v2.dll','SQLitePCLRaw.core.dll','SQLitePCLRaw.provider.e_sqlite3.dll',
    'System.Collections.Immutable.dll')
foreach ($name in $names) {
    $source = Join-Path $package $name
    $hash = Get-EmilySha256 $source
    if ($Alpha4Run -and $approved.steps.Package.sha256.$name -ne $hash) { throw "FT08 arquivo divergente: $name" }
    if (!$Lifecycle -and !$GatewayLifecycle -and !$recovery9 -and (Get-EmilySha256 (Join-Path $installed $name)) -ne $hash) { throw "Versao divergente: $name" }
    Copy-Item -LiteralPath $source -Destination $mod
    if ((Get-EmilySha256 (Join-Path $mod $name)) -ne $hash) { throw "Falha na copia: $name" }
}
$ledger = @(Get-Content -LiteralPath "$PSScriptRoot\database\checksums.sha256")
if ($ledger.Count -ne 11) { throw 'Historico de migrations inesperado.' }
foreach ($row in $ledger) {
    if ($row -notmatch '^([a-f0-9]{64})  (V[0-9]{3}_\w+\.sql)$') { throw 'Checksum invalido.' }
    $name = $Matches[2]
    $hash = $Matches[1]
    if ((Get-EmilySha256 "$package\migrations\$name") -ne $hash) { throw "Migration divergente: $name" }
    Copy-Item -LiteralPath "$package\migrations\$name" -Destination "$mod\migrations"
    if ((Get-EmilySha256 "$mod\migrations\$name") -ne $hash) { throw "Falha na copia: $name" }
}
$config = [ordered]@{version=1;communicationMode='gateway';locale='pt-BR';panelRefreshSeconds=60;discordGuildId=$guild;discordChannelId=$channel}
if ($offline) {
    $config = [ordered]@{version=1;communicationMode='disabled';locale='pt-BR';panelRefreshSeconds=60}
}
if ($Compatibility) {
    foreach ($addon in 'ConsoleCommands','GenericModConfigMenu') {
        $origin = Join-Path "$game\Mods" $addon
        $dest = Join-Path $mods $addon
        [void](New-Item -ItemType Directory -Path $dest)
        foreach ($file in 'manifest.json',"$addon.dll") {
            Copy-Item -LiteralPath "$origin\$file" -Destination $dest
            if ((Get-EmilySha256 "$origin\$file") -ne (Get-EmilySha256 "$dest\$file")) { throw 'Copia divergente' }
        }
    }
    foreach ($folder in 'assets','i18n') {
        [void](New-Item -ItemType Directory -Path "$dest\$folder")
        Get-ChildItem -LiteralPath "$origin\$folder" -File |
            Where-Object { $_.Extension -in '.json','.png' } |
            Copy-Item -Destination "$dest\$folder"
    }
}
if ($DiagnosticFailure) { $config['ft06InvalidField'] = 'FT06_PRIVATE_MARKER' }
[IO.File]::WriteAllText("$mod\foundation-data\config.json",($config | ConvertTo-Json))
if ($sharedGateway) {
    $verified = @{}
    foreach ($item in Get-ChildItem -LiteralPath $mods -Recurse -Force -File) {
        $verified[$item.FullName] = Get-EmilySha256 $item.FullName
    }
}
Write-Host "Registro local: $report"
if ($Alpha4Run) {
    $verified = @{}
    foreach ($item in Get-ChildItem -LiteralPath $mods -Recurse -Force -File) {
        $verified[$item.FullName] = Get-EmilySha256 $item.FullName
    }
    Write-EmilyEvent "ALPHA4_RUN $Alpha4Run"
    if ($Alpha4Farm) { Write-EmilyEvent 'ALPHA4_FARM' }
}
Write-EmilyEvent 'PREPARED'
if ($PrepareOnly) { return }
if ($offline) {
    if ($Alpha4Farm) {
        if ($Compatibility) {
            Write-Host 'FT08 | Emily Alpha 4 + Console Commands + Generic Mod Config Menu. Discord desativado.'
        } else { Write-Host 'FT08 | Somente Emily Alpha 4, sem Discord.' }
        Write-Host 'Nao carregue saves existentes.'
        Write-Host 'Use NOVO e pule a introducao. Na fazenda temporaria, pause com Esc.'
        Write-Host 'Apos Farm session active, digite emily_diagnostics uma vez no SMAPI.'
        Write-Host 'Volte ao titulo antes de dormir. Apos Farm session closed, repita emily_diagnostics.'
        Write-Host 'Apos a segunda resposta aguarde ate 5 s por TITLE_CHECKPOINT. Use SAIR no menu do jogo.'
        Write-Host 'Mantenha o terminal aberto ate DIAGNOSTICS_OK ou REVIEW_REQUIRED.'
    } elseif ($Alpha4Run) {
        Write-Host 'FT08 | Emily Alpha 4 isolada, sem Discord. Nao abra fazendas.'
        Write-Host 'No menu principal, apos EMILY READY, digite emily_diagnostics DUAS vezes no console SMAPI.'
        Write-Host 'Confira failures=0 nas duas respostas e use Sair pelo menu do jogo.'
    } elseif ($Diagnostics) {
        Write-Host 'FT06 | Somente Emily, sem Discord. Nao abra fazendas.'
        if ($DiagnosticFailure) {
            Write-Host 'EMILY CONFIG INVALID em vermelho e esperado apenas nesta copia de teste.'
            Write-Host 'No menu, apos EMILY READY, digite emily_diagnostics. Aguarde failures=1 e use Sair.'
        } else {
            Write-Host 'No menu principal, digite emily_diagnostics no console SMAPI. Aguarde failures=0 e use Sair no jogo.'
        }
    } elseif ($Lifecycle) {
        if ($Compatibility) { Write-Host 'FT05 | Emily Alpha 3, Console Commands e Generic Mod Config Menu, sem Discord.' }
        else { Write-Host 'FT05 | Somente Emily Alpha 3, sem Discord.' }
        Write-Host 'Saves normais continuam visiveis.'
        if ($Multiplayer) {
            Write-Host 'Cooperativo > Hospedar nova fazenda com uma cabana. Pule a introducao.'
            Write-Host 'Aguarde Farm session active. Convide um amigo sem Emily. Aguarde a entrada e depois a saida dele.'
            Write-Host 'O tempo avanca no multiplayer. Volte ao titulo antes de dormir e aguarde 10 s.'
        } else {
            Write-Host 'Use NOVO, pule a introducao, pause com Esc por 10 s. Volte ao titulo sem dormir e aguarde 10 s.'
        }
        if ($RepeatLifecycle) { Write-Host 'SEM FECHAR O JOGO, repita com NOVO uma segunda vez. Volte ao titulo e aguarde 10 s.' }
        Write-Host 'Depois use Sair no menu principal.'
        Write-Host 'Nao abra uma fazenda existente.'
    } else {
        Write-Host 'Teste no menu principal. Emily sem Discord, Console Commands e Generic Mod Config Menu.'
        Write-Host 'Nao abra fazendas. Aguarde 1 minuto no menu principal e use Sair.'
    }
    if ((Read-Host 'Digite SIM para abrir o jogo') -ne 'SIM') { return }
    Assert-EmilyClosed
    $expectedCount = if ($Compatibility) { 3 } else { 1 }
    if (@(Get-ChildItem -LiteralPath $mods -Force).Count -ne $expectedCount) { throw 'Pasta de teste alterada.' }
    if ($Alpha4Run) {
        $currentFiles = @(Get-ChildItem -LiteralPath $mods -Recurse -Force -File)
        if ($currentFiles.Count -ne $verified.Count) { throw 'FT08 pasta de teste alterada.' }
        foreach ($item in $currentFiles) {
            if ($verified[$item.FullName] -ne (Get-EmilySha256 $item.FullName)) { throw 'FT08 copia alterada.' }
        }
    }
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = Join-Path $game 'StardewModdingAPI.exe'
    $info.WorkingDirectory = $game
    $info.Arguments = '--mods-path "' + $mods + '"'
    $info.UseShellExecute = $false
    $info.EnvironmentVariables.Remove('EMILY_DISCORD_WEBHOOK')
    $info.EnvironmentVariables.Remove('EMILY_DISCORD_TOKEN')
    $info.EnvironmentVariables.Remove('EMILY_FT05_GUEST_TEST')
    if ($Diagnostics) { Write-EmilyEvent 'DIAGNOSTICS_TEST' }
    if ($DiagnosticFailure) { Write-EmilyEvent 'CONFIG_FAILURE_TEST' }
    if ($Multiplayer) {
        $info.EnvironmentVariables['EMILY_FT05_GUEST_TEST'] = '1'
        Write-EmilyEvent 'MULTIPLAYER_TEST'
    }
    if ($Lifecycle) { Write-EmilyEvent 'LIFECYCLE_TEST' } else { Write-EmilyEvent 'COMPATIBILITY_TEST' }
    if ($Lifecycle -and $Compatibility) { Write-EmilyEvent 'FARM_COMPATIBILITY' }
    if ($RepeatLifecycle) { Write-EmilyEvent 'REPEAT_LIFECYCLE' }
    $child = [Diagnostics.Process]::Start($info)
    try {
        if ($Alpha4Farm) {
            # The log may still belong to a prior session during startup. The validator
            # checks the exact mods path before any checkpoint is accepted.
            $liveLog = Join-Path $env:APPDATA 'StardewValley\ErrorLogs\SMAPI-latest.txt'
            while (!$child.WaitForExit(1000)) {
                try {
                    $tail = Get-Content -LiteralPath $liveLog -Tail 60 -ErrorAction Stop
                    if (!($tail -match 'EMILY \| Farm session closed$')) { continue }
                    $partial = & "$PSScriptRoot\Validar-Fazenda.ps1" -SessionPath $session -PassThru
                    if (!$partial.FarmReturnObserved) { continue }
                    $partial | Format-List | Out-File "$session\checkpoint.txt" -Encoding utf8
                    Write-EmilyEvent 'TITLE_CHECKPOINT'
                    break
                } catch {
                    if ($child.HasExited) { break }
                    if (!$checkpointWarning) {
                        Write-Host 'Leitura parcial indisponivel. A verificacao final continua ativa.'
                        $checkpointWarning = $true
                    }
                }
            }
        }
        $child.WaitForExit()
        if ($child.ExitCode -ne 0) {
            Write-EmilyEvent 'CHECK_EXIT'
            if (!$Alpha4Farm) { return }
        } else { Write-EmilyEvent 'EXIT_OK' }
    } finally { $child.Dispose() }
    $audit = & "$PSScriptRoot\Validar-Fazenda.ps1" -SessionPath $session -PassThru
    $audit | Format-List | Out-File "$session\audit.txt" -Encoding utf8
    if ($Diagnostics) {
        if ($audit.DiagnosticsVerified) { Write-EmilyEvent 'DIAGNOSTICS_OK' } else { Write-EmilyEvent 'REVIEW_REQUIRED' }
        return
    }
    if ($Lifecycle) {
        if ($audit.LifecycleVerified) { Write-EmilyEvent 'LIFECYCLE_OK' } else { Write-EmilyEvent 'REVIEW_REQUIRED' }
        return
    }
    if (!$audit.MenuCompatibilityVerified) { Write-EmilyEvent 'REVIEW_REQUIRED'; return }
    Write-EmilyEvent 'MENU_COMPATIBILITY_OK'
    return
}

$phase = if ($ft09) { 'FT09 | RC1 em teste' } elseif ($Alpha4Run) { 'FT08 | Alpha 4' } elseif ($GatewayLifecycle) { 'FT05' } else { 'FT04' }
Write-Host "Emily $phase | Servidor $guild | Canal $channel"
if ($sharedGateway) {
    Write-Host 'Emily, Console Commands e Generic Mod Config Menu compartilham o processo e podem acessar o token do bot.'
    Write-Host 'Envio publico desativado. Aguarde THREE_MODS e FARM_OPEN antes de C.'
} else { Write-Host 'Somente a Emily sera carregada.' }
if ($Alpha4Run) { Write-Host 'Sem envio publico. Confirme servidor e canal. Aguarde FARM_OPEN antes de C.' }
Write-Host 'Os saves habituais continuam visiveis. Use NOVO e pule a introducao.'
Write-Host 'Nao carregue uma fazenda existente. Nao durma nem passe o dia.'
if ((Read-Host 'Digite SIM para abrir o SMAPI de teste') -ne 'SIM') { Write-EmilyEvent 'CANCELLED'; return }
$process = New-Object Diagnostics.Process
$info = $process.StartInfo
$info.FileName = Join-Path $game 'StardewModdingAPI.exe'
$info.WorkingDirectory = $game
$info.Arguments = '--mods-path "' + $mods + '"'
$info.UseShellExecute = $false
$info.RedirectStandardInput = $true
$info.RedirectStandardOutput = $true
$info.StandardOutputEncoding = [Text.Encoding]::Unicode
$info.EnvironmentVariables.Remove('EMILY_DISCORD_WEBHOOK')
$info.EnvironmentVariables.Remove('EMILY_FT05_GUEST_TEST')
$info.EnvironmentVariables.Remove('EMILY_DISCORD_TOKEN')
Write-EmilyEvent 'WAITING_TOKEN'
$secret = Read-Host 'Token do BOT Emily (entrada oculta)' -AsSecureString
try {
    if (!$secret.Length) { throw 'Token vazio.' }
    Assert-EmilyClosed
    $expectedCount = if ($sharedGateway) { 3 } else { 1 }
    if (@(Get-ChildItem -LiteralPath $mods -Force).Count -ne $expectedCount) { throw 'Pasta de teste alterada.' }
    $info.EnvironmentVariables['EMILY_DISCORD_TOKEN'] = [Net.NetworkCredential]::new('', $secret).Password.Trim()
    if ($restrictedTest) {
        if (!(Test-EmilyGatewayAccess)) {
            Write-Host 'Teste interrompido antes do jogo. Confira a rede e o token local. Informe apenas o codigo acima.'
            return
        }
        Assert-EmilyClosed
    }
    if ($sharedGateway -or $Alpha4Run) {
        $currentFiles = @(Get-ChildItem -LiteralPath $mods -Recurse -Force -File)
        if ($currentFiles.Count -ne $verified.Count) { throw 'Conteudo da pasta alterado.' }
        foreach ($item in $currentFiles) {
            if ($verified[$item.FullName] -ne (Get-EmilySha256 $item.FullName)) { throw 'Arquivo de teste alterado.' }
        }
    }
    [void]$process.Start()
} finally {
    $info.EnvironmentVariables.Remove('EMILY_DISCORD_TOKEN')
    $secret.Dispose()
}
Write-EmilyEvent 'SMAPI_STARTED'
Write-Host 'No jogo, escolha NOVO. Ao entrar na fazenda, pause com Esc e volte a esta janela.'
if ($GatewayLifecycle) {
    Write-EmilyEvent 'LIFECYCLE_TEST'
    Write-EmilyEvent 'GATEWAY_LIFECYCLE'
    if ($sharedGateway) { Write-EmilyEvent 'FARM_COMPATIBILITY' }
    if ($DirectExit) { Write-EmilyEvent 'DIRECT_EXIT_TEST' }
    Write-Host 'Aguarde FARM_OPEN. C conecta uma vez. T desativado. P cancela o teste.'
    if ($Stability) {
        Write-EmilyEvent 'STABILITY_TEST'
        Write-Host 'Aguarde STABILITY_30_MIN antes do comando e do botao. Mantenha o jogo pausado e o computador acordado.'
    }
} elseif ($Stability) {
    Write-EmilyEvent 'STABILITY_TEST'
    Write-Host 'C inicia. Mantenha o jogo pausado e a internet ligada. P cancela. S e T desativados.'
} elseif ($Reconnect) {
    Write-EmilyEvent 'RECONNECT_TEST'
    Write-Host 'C conecta uma vez | S consulta estado | P interrompe o teste | T desativado'
} else { Write-Host 'C conecta | T envia uma mensagem | S consulta estado | P desconecta' }
if ($DirectExit) { Write-Host 'Apos BUTTON_OK, use Sair para a area de trabalho dentro da fazenda. Nao use P nem volte ao titulo.' }
else { Write-Host 'Para testar a parada automatica, volte ao titulo pelo jogo sem usar P.' }
if (!$Stability -and !$GatewayLifecycle) { Write-Host 'Depois aperte S uma vez.' }
$keyClock = [Diagnostics.Stopwatch]::StartNew()
$script:lastStatusKeyMs = -1000
if (!$DirectExit) { Write-Host 'Apos o teste, volte ao titulo pelo jogo e feche o jogo normalmente.' }
$sent = $false
$modsReady = $false
$configOK = $false
$db = $false
$online = $false
$started = $false
$farmOpen = $false
$lost = $false
$probe = $null
$lastProbe = ''
$nextProbe = 0
$registeredOnce = $false
$monitor = $false
$samples = 0
$awaitingStatus = $false
$sampling = $false
$read = $process.StandardOutput.ReadLineAsync()
try {
    while ($true) {
        # Independent TCP reachability only. Never use this to mark the bot online.
        if ($monitor -and !$process.HasExited) {
            $now = $keyClock.ElapsedMilliseconds
            if ($sampling -and $now -ge $due) {
                if ($awaitingStatus -or $now -gt ($due + 10000)) {
                    Write-EmilyEvent 'SAMPLE_TIMEOUT'
                    $sampling = $false
                    Write-Host 'Amostra perdida. Volte ao titulo e feche o jogo.'
                } else {
                    Send-EmilyCommand 'emily_discord status'
                    $awaitingStatus = $true
                    $due = $now + 10000
                }
            }
            if ($probe -and ($pending.IsCompleted -or $now -ge $deadline)) {
                $result = 'GATEWAY_TCP_FAILED'
                try {
                    if ($pending.IsCompleted) {
                        $pending.GetAwaiter().GetResult()
                        $result = 'GATEWAY_TCP_OK'
                    }
                } catch { } finally { $probe.Dispose(); $probe = $null }
                if ($result -ne $lastProbe) {
                    Write-EmilyEvent $result
                    $lastProbe = $result
                }
                $nextProbe = $now + $(if ($Stability) { 60000 } else { 5000 })
            }
            if (!$probe -and $now -ge $nextProbe) {
                $probe = [Net.Sockets.TcpClient]::new()
                $deadline = $now + 3000
                try { $pending = $probe.ConnectAsync('gateway.discord.gg',443) }
                catch { $probe.Dispose(); $probe = $null; $nextProbe = $now + 5000; Write-EmilyEvent 'PROBE_ERROR' }
            }
        }
        if ($read.Wait(150)) {
            $line = $read.Result
            if ($null -eq $line) { break }
            $read = $process.StandardOutput.ReadLineAsync()
            if ($line -match '\[SMAPI\] Loaded (\d+) mods?:') {
                $modsReady = [int]$Matches[1] -eq $expectedCount
                if (!$modsReady) { Write-EmilyEvent 'UNEXPECTED_MODS' }
                elseif ($sharedGateway) { Write-EmilyEvent 'THREE_MODS' }
                else { Write-EmilyEvent 'ONE_MOD' }
            }
            $eventName = Get-EmilyEvent $line
            if ($eventName) {
                Write-EmilyEvent $eventName
                switch ($eventName) {
                    'CHECK_CONSOLE' {
                        if ($restrictedTest -and !$registeredOnce) { Write-Host 'Falha antes do registro. Mantenha a internet ligada, volte ao titulo e feche o jogo.' }
                    }
                    'CONFIG_OK' { $configOK = $true }
                    'DB_READY' { $db = $true }
                    'FARM_OPEN' { $farmOpen = $true }
                    'FARM_CLOSED' {
                        $farmOpen = $false
                        if (($GatewayLifecycle -or $recovery9) -and !$DirectExit) { Write-Host 'Feche o jogo pelo menu principal.' }
                    }
                    'BUTTON_OK' {
                        if ($recovery9) { Write-Host 'Escolha Sair para o titulo, sem P. Espere STOP_COMPLETED e FARM_CLOSED com o menu principal aberto. So depois feche o jogo.' }
                        elseif ($DirectExit) { Write-Host 'Agora saia diretamente para a area de trabalho pelo menu do jogo, sem usar P.' }
                        elseif (($GatewayLifecycle -or $recovery9) -and (!$Stability -or $samples -eq 30)) { Write-Host 'Volte ao titulo sem usar P. Aguarde STOP_COMPLETED e FARM_CLOSED.' }
                    }
                    'REGISTERED' {
                        $online = $true
                        if ($GatewayLifecycle -and !$Stability) {
                            $registeredOnce = $true
                            Write-Host 'Use /emily-test no canal de teste e clique uma vez em Testar.'
                        } elseif ($Stability) {
                            if (!$registeredOnce) {
                                $registeredOnce = $monitor = $sampling = $true
                                $due = $keyClock.ElapsedMilliseconds + 60000
                                Write-Host '30 minutos iniciados. Aguarde STABILITY_30_MIN antes de testar o comando e o botao.'
                            }
                        } elseif ($Reconnect) {
                            if (!$registeredOnce) {
                                $registeredOnce = $monitor = $true
                                Write-Host 'Pause. Aguarde GATEWAY_TCP_OK. Desconecte a internet ate DISCONNECTED ou 120 s, o que vier primeiro. Reconecte a internet. Nao aperte C de novo.'
                                Write-Host 'ONLINE indica estado local. GATEWAY_TCP_OK indica acesso TCP. Nenhum dos dois comprova reconexao.'
                            }
                        } else { Write-Host 'T envia uma mensagem. No Discord use /emily-test e clique em Testar.' }
                    }
                    'HOST_REQUIRED' { $started = $false }
                    'ONLINE' {
                        $online = $true
                        if ($sampling -and $awaitingStatus) {
                            $awaitingStatus = $false
                            $samples++
                            Write-EmilyEvent "SAMPLE_OK_$samples"
                            $due = $keyClock.ElapsedMilliseconds + 60000
                            if ($samples -eq 30) {
                                $sampling = $false
                                Write-EmilyEvent 'STABILITY_30_MIN'
                                Write-Host 'Agora use /emily-test e clique em Testar. Aguarde BUTTON_OK e volte ao titulo sem usar P.'
                                if (!$GatewayLifecycle) { Write-Host 'Feche o jogo pelo menu.' }
                            }
                        }
                    }
                    'DISCONNECTED' {
                        $online = $false
                        $lost = $true
                        if ($Stability) { $sampling = $false; Write-Host 'Queda detectada. Volte ao titulo e feche o jogo.' }
                        if ($Reconnect) { Write-Host 'Reconecte a internet agora. Aguarde RESUMED ou READY.' }
                    }
                    'STOP_COMPLETED' { $monitor = $online = $false }
                    'STOPPED' { $online = $false }
                }
                if (!$Stability -and ($eventName -eq 'RESUMED' -or ($lost -and $eventName -eq 'READY'))) {
                    $lost = $false
                    Send-EmilyCommand 'emily_discord status'
                    Write-Host 'Aguarde ONLINE. Use /emily-test no canal de testes e clique em Testar.'
                }
            }
        }
        if (!$process.HasExited -and [Console]::KeyAvailable) {
            $key = [Console]::ReadKey($true).Key
            switch ($key) {
                'C' {
                    if (($GatewayLifecycle -or $recovery9) -and !$farmOpen) { Write-Host 'Aguarde FARM_OPEN.' }
                    elseif ($modsReady -and $db -and $configOK -and !$online -and !($restrictedTest -and $started)) {
                        Send-EmilyCommand 'emily_discord start'
                        $started = $true
                        Write-EmilyEvent 'CONNECT_REQUESTED'
                    } else { Write-Host 'Verifique os mods, DB_READY, CONFIG_OK e o estado da conexao.' }
                }
                'T' {
                    if ($restrictedTest) { Write-Host 'Envio publico desativado neste teste.' }
                    elseif ($online -and !$sent) {
                        $sent = $true
                        Send-EmilyCommand 'emily_discord test'
                        Write-EmilyEvent 'TEST_REQUESTED'
                    } else { Write-Host 'Aguarde REGISTERED. Apenas uma tentativa por sessao.' }
                }
                'S' {
                    if (!$Stability -and (Test-EmilyStatusKey $keyClock.ElapsedMilliseconds)) {
                        Write-EmilyEvent 'STATUS_REQUESTED'
                        Send-EmilyCommand 'emily_discord status'
                    }
                }
                'P' { Write-EmilyEvent 'STOP_REQUESTED'; Send-EmilyCommand 'emily_discord stop'; $online = $false }
            }
        }
    }
    if ($process.WaitForExit(10000) -and $process.ExitCode -eq 0) { Write-EmilyEvent 'EXIT_OK' }
    else { Write-EmilyEvent 'CHECK_EXIT' }
} finally {
    if ($probe) { $probe.Dispose() }
    $process.Dispose()
}
try {
    & "$PSScriptRoot\Validar-Fazenda.ps1" -SessionPath $session |
        Out-String -Width 160 | Tee-Object -FilePath "$session\audit.txt"
} catch {
    Write-EmilyEvent 'AUDIT_INCOMPLETE'
    Write-Warning 'Confira o log SMAPI antes de abrir o jogo novamente.'
}
