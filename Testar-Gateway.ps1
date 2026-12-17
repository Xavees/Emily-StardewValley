param([string]$ServerId, [string]$ChannelId, [switch]$Hybrid)
$ErrorActionPreference = 'Stop'
$cli = Join-Path $PSScriptRoot 'src\Emily.Cli\bin\Release\net10.0\Emily.Cli.exe'
$report = Join-Path $PSScriptRoot 'build\gateway-session.txt'
[void][IO.Directory]::CreateDirectory((Split-Path $report))
function Write-EmilyState([string]$state) {
    Add-Content -LiteralPath $report -Value $state
    Write-Host $state
}
function Read-EmilyId([string]$label) {
    do { $id = (Read-Host $label).Trim() } until ($id -cmatch '^[1-9][0-9]{0,19}$' -and ($id -as [uint64]))
    return $id
}
if (!(Test-Path $cli) -or (Get-Process -Name Emily.Cli -ErrorAction SilentlyContinue)) {
    throw 'Verifique o build e feche outras instancias da CLI.'
}
if (Test-Path $report) {
    Copy-Item -LiteralPath $report -Destination (Join-Path $PSScriptRoot ("build\gateway-" + [guid]::NewGuid().ToString('N') + ".txt"))
}
Set-Content -LiteralPath $report -Value 'INPUT'
Write-Host 'Emily Alpha 2 | Feche qualquer outro Gateway da Emily antes de continuar.'
Write-Host 'Discord > Configuracoes > Avancado > Modo desenvolvedor. Clique direito para copiar cada ID.'
$guild = if ($ServerId -cmatch '^[1-9][0-9]{0,19}$') { $ServerId } else { Read-EmilyId 'ID do servidor de TESTE' }
$channel = if ($ChannelId -cmatch '^[1-9][0-9]{0,19}$') { $ChannelId } else { Read-EmilyId 'ID do canal de TESTE' }
Write-Host "Servidor $guild | Canal $channel | Registro de /emily-test e uma mensagem de teste."
if ($Hybrid) {
    Write-Host 'Modo hibrido. Use somente um webhook do canal de testes.'
    Write-Host 'Apos a entrega pelo bot, F pausa o Gateway, envia OUTRO teste por webhook e reinicia o Gateway.'
}
if ((Read-Host 'Confira o destino. Digite SIM para continuar') -ne 'SIM') { Write-EmilyState 'CANCELLED'; return }
$process = New-Object Diagnostics.Process
$info = $process.StartInfo
$info.FileName = $cli
$info.Arguments = if ($Hybrid) { "--test-hybrid $guild $channel" } else { "--test-gateway $guild $channel" }
$info.UseShellExecute = $false
$info.RedirectStandardInput = $true
$info.RedirectStandardOutput = $true
$info.EnvironmentVariables.Remove('EMILY_DISCORD_WEBHOOK')
$secret = $null
$hook = $null
try {
    if ($Hybrid) {
        $hook = Read-Host 'URL do webhook do canal de teste (entrada oculta)' -AsSecureString
        if (!$hook.Length) { throw 'Webhook vazio' }
        $info.EnvironmentVariables['EMILY_DISCORD_WEBHOOK'] = [Net.NetworkCredential]::new('', $hook).Password.Trim()
    }
    $secret = Read-Host 'Token do BOT Emily (entrada oculta)' -AsSecureString
    if (!$secret.Length) { throw 'Token vazio' }
    $info.EnvironmentVariables['EMILY_DISCORD_TOKEN'] = [Net.NetworkCredential]::new('', $secret).Password.Trim()
    [void]$process.Start()
} finally {
    $info.EnvironmentVariables.Remove('EMILY_DISCORD_TOKEN')
    $info.EnvironmentVariables.Remove('EMILY_DISCORD_WEBHOOK')
    if ($secret) { $secret.Dispose() }
    if ($hook) { $hook.Dispose() }
}
try {
    Write-EmilyState 'CONNECTING'
    $process.StandardInput.WriteLine('discord-start')
    $sent = $false
    $botDelivered = $false
    $fallbackRequested = $false
    $restarting = $false
    $deadline = [datetime]::UtcNow.AddSeconds(90)
    while (!$process.HasExited) {
        $read = $process.StandardOutput.ReadLineAsync()
        do {
            if ([datetime]::UtcNow -gt $deadline) { Write-EmilyState 'TIMEOUT'; return }
            if (![Console]::IsInputRedirected -and [Console]::KeyAvailable) {
                $key = [Console]::ReadKey($true).Key
                if ($key -eq 'Q') { Write-EmilyState 'STOP_REQUESTED'; return }
                if ($key -eq 'F' -and $Hybrid -and $botDelivered -and !$fallbackRequested) {
                    $fallbackRequested = $true
                    Write-EmilyState 'FALLBACK_REQUESTED'
                    $process.StandardInput.WriteLine('diagnose-fallback')
                }
            }
        } until ($read.Wait(500))
        $line = $read.Result
        if ($null -eq $line) { break }
        if ($line -match '(SCOPE_DENIED guild_match=(True|False) channel_match=(True|False)|CHANNEL_ACCESS view=(True|False) send=(True|False)|DESTINATION_MISMATCH|(CHANNEL_LOOKUP|MESSAGE_SEND) HTTP [0-9]{3})$') {
            Write-EmilyState $Matches[1]
            continue
        }
        Write-Host $line
        if ($line -match '(?:EMILY ERROR \| |failed: )(\w+)$') {
            Write-EmilyState ("ERROR " + $Matches[1])
            if ($sent -and $Matches[1] -eq 'UnauthorizedException') {
                Write-Host 'Acesso negado. Tente /emily-test e o botao Testar. Nao havera reenvio.'
                $deadline = [datetime]::UtcNow.AddMinutes(20)
                Write-Host 'Sessao ativa por 20 minutos. Pressione Q nesta janela para encerrar.'
                continue
            }
            break
        }
        if ($line -match 'Gateway ready$') { Write-EmilyState 'READY' }
        if ($line -match 'Gateway resumed$') { Write-EmilyState 'RESUMED' }
        if ($line -match 'Gateway socket opened$') { Write-EmilyState 'SOCKET_OPENED' }
        if ($line -match 'Gateway socket error$') { Write-EmilyState 'SOCKET_ERROR' }
        if ($line -match 'Gateway disconnected$') { Write-EmilyState 'DISCONNECTED' }
        if ($line -match 'GATEWAY_PAUSED$') { Write-EmilyState 'GATEWAY_PAUSED' }
        if ($line -match 'GATEWAY_RESTARTING$') { $restarting = $true; Write-EmilyState 'GATEWAY_RESTARTING' }
        if ($line -match 'Webhook test delivered$') {
            Write-EmilyState 'WEBHOOK_DELIVERED'
            if (!$fallbackRequested) { Write-Host 'Gateway indisponivel no envio inicial. Encerrando sem repetir.'; break }
        }
        if ($restarting -and $line -match 'Guild command registered$') {
            $restarting = $false
            Write-EmilyState 'RESTART_REGISTERED'
            Write-Host 'Gateway reiniciado. Use /emily-test e clique em Testar novamente.'
        }
        if (!$sent -and $line -match 'Guild command registered$') {
            $sent = $true
            Write-EmilyState 'REGISTERED'
            $process.StandardInput.WriteLine('discord-status')
            $process.StandardInput.WriteLine('discord-test')
        }
        if ($line -match 'Bot test delivered$') {
            $botDelivered = $true
            Write-EmilyState 'DELIVERED'
            if ($Hybrid) { Write-Host 'Pressione F nesta janela para testar a contingencia por webhook uma vez.' }
            Write-Host 'Use /emily-test e clique em Testar. Sessao ativa por 20 minutos. Pressione Q nesta janela para encerrar.'
            $deadline = [datetime]::UtcNow.AddMinutes(20)
        }
        if ($line -match 'Slash acknowledged$') { Write-EmilyState 'SLASH_OK' }
        if ($line -match 'Button acknowledged$') {
            Write-EmilyState 'BUTTON_OK'
            Write-Host 'Botao confirmado. A Emily continua online para novos testes.'
        }
    }
} finally {
    if (!$process.HasExited) {
        $process.StandardInput.WriteLine('discord-stop')
        $process.StandardInput.WriteLine('exit')
        $process.StandardInput.Close()
        if (!$process.WaitForExit(15000)) { $process.Kill(); Write-EmilyState 'FORCED_STOP' }
        elseif ($process.ExitCode -eq 0) { Write-EmilyState 'EXIT_OK' }
    }
    $process.Dispose()
    Write-Host 'Sessao encerrada. A Emily esta offline nesta CLI.'
}
