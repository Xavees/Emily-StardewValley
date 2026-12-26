$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$dir = Join-Path $root ('build\Audit-FT05\FarmTest-' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $dir -Force)
$log = Join-Path $dir 'fixture.txt'
@('LIFECYCLE_TEST','EXIT_OK') | Set-Content "$dir\events.txt"
$source = '[12:00:00 INFO  Emily 2.0 Foundation]'
$lines = @(
    "[12:00:00 INFO  SMAPI] Mods go here: $dir\Mods",
    '[12:00:00 INFO  SMAPI] Loaded 1 mods:',
    '[12:00:00 INFO  SMAPI]    Emily 2.0 Foundation 2.0.0-alpha.3 by Xavees',
    "$source EMILY CONFIG | mode=disabled | token_present=False | webhook_valid=False",
    "$source EMILY READY | schema=11 | SQLite=3.53.4",
    "$source EMILY | Farm session active",
    '[12:00:01 TRACE SMAPI] Context: returning to title',
    "$source EMILY | Farm session closed",
    '[12:00:02 TRACE SMAPI] Disposing...'
)
function Test-EmilyCycle([string]$name,[array]$fixture,[bool]$expected) {
    $fixture | Set-Content $log
    $audit = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
    if ($audit.LifecycleVerified -ne $expected) { throw $name }
    "PASS $name"
}
Test-EmilyCycle 'FT05 cycle' $lines $true
Test-EmilyCycle 'old version' ($lines -replace 'alpha\.3','alpha.2') $false
Test-EmilyCycle 'direct exit' ($lines -notmatch 'returning to title') $false
Test-EmilyCycle 'missing cleanup' ($lines -notmatch 'session closed') $false
Test-EmilyCycle 'duplicate opening' ($lines + $lines[5]) $false
Test-EmilyCycle 'module error' ($lines + "$source EMILY | Farm module Example close failed | Exception") $false
Test-EmilyCycle 'unexpected gateway' ($lines + "$source EMILY | Gateway ready") $false
Add-Content "$dir\events.txt" 'REPEAT_LIFECYCLE'
$play = "[12:00:00 TRACE game] setGameMode( 'playingGameMode (3)' )"
$cycle = @($play) + $lines[5..7]
$two = $lines[0..4] + $cycle + $cycle + $lines[8]
Test-EmilyCycle 'two sessions in one process' $two $true
Test-EmilyCycle 'one cycle instead of two' ($lines[0..4] + $cycle + $lines[8]) $false
Test-EmilyCycle 'second farm before cleanup' ($lines[0..4] + $cycle[0..2] + $play + $lines[7] + $lines[5..8]) $false
Test-EmilyCycle 'duplicate database initialization' ($lines[0..4] + $cycle + $lines[4] + $cycle + $lines[8]) $false
Test-EmilyCycle 'unexpected third cycle' ($lines[0..4] + $cycle + $cycle + $cycle + $lines[8]) $false
Test-EmilyCycle 'second cleanup absent' ($two[0..11] + $lines[8]) $false
@('LIFECYCLE_TEST','GATEWAY_LIFECYCLE','GATEWAY_API_HTTP_200','CONNECT_REQUESTED','EXIT_OK') | Set-Content "$dir\events.txt"
$head = $lines[0..4] -replace 'mode=disabled \| token_present=False','mode=gateway | token_present=True'
$stop = "$source EMILY | mode=stopped | gateway_ready=False | command_registered=False"
$active = $head + @($play,$lines[5],'[12:00:00 INFO  SMAPI] $>emily_discord start',
    "$source EMILY | Gateway socket opened","$source EMILY | Gateway ready",
    "$source EMILY | Guild command registered","$source EMILY | Slash acknowledged","$source EMILY | Button acknowledged")
$gateway = $active + @($lines[6],$stop,$lines[7],$lines[8],$stop)
Test-EmilyCycle 'gateway stops at title before disposal' $gateway $true
Test-EmilyCycle 'disposal alone is insufficient' ($active + $lines[6..8] + $stop) $false
Test-EmilyCycle 'status query cannot prove stop' ($gateway -replace 'EMILY \| mode=stopped','mode=stopped') $false
Test-EmilyCycle 'manual stop' ($gateway + '[12:00:00 INFO  SMAPI] $>emily_discord stop') $false
Test-EmilyCycle 'stop before title' ($active + $stop + $lines[6..8]) $false
Test-EmilyCycle 'missing button' ($gateway -notmatch 'Button acknowledged') $false
Test-EmilyCycle 'unexpected public delivery' ($gateway + "$source EMILY | Bot test delivered") $false
Test-EmilyCycle 'disconnect error' ($gateway + "$source EMILY | Disconnect: Exception") $false
$pair = $active[-2..-1]
$finish = @($lines[6],$stop,$lines[7],$lines[8],$stop)
Test-EmilyCycle 'two complete interaction pairs' ($active + $pair + $finish) $true
$audit = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if ($audit.SlashAcks -ne 2 -or $audit.ButtonAcks -ne 2 -or !$audit.GatewayStoppedAtTitle) { throw 'incorrect interaction counts' }
Test-EmilyCycle 'unfinished second command' ($active + $pair[0] + $finish) $false
Test-EmilyCycle 'reversed second pair' ($active + $pair[1] + $pair[0] + $finish) $false
Test-EmilyCycle 'button alone after pair' ($active + $pair[1] + $finish) $false
Test-EmilyCycle 'interaction after title' ($active + $lines[6] + $pair + $finish[1..4]) $false
Test-EmilyCycle 'second registration' ($active + "$source EMILY | Guild command registered" + $pair + $finish) $false
Test-EmilyCycle 'duplicate stop before disposal' ($active + $pair + $lines[6] + $stop + $finish[1..4]) $false
Test-EmilyCycle 'manual stop after two pairs' ($active + $pair + '[12:00:00 INFO  SMAPI] $>emily_discord stop' + $finish) $false
Add-Content "$dir\events.txt" 'DIRECT_EXIT_TEST'
$endGame = '[12:00:01 TRACE game] Disconnected: ClosedGame'
$direct = $active + @($endGame,$lines[8],$stop,$lines[7],$stop)
Test-EmilyCycle 'direct exit drains gateway and farm' $direct $true
$audit = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if (!$audit.DirectExitVerified -or $audit.GatewayStoppedAtTitle) { throw 'Incorrect shutdown type' }
Test-EmilyCycle 'title return is not direct exit' $gateway $false
Test-EmilyCycle 'direct exit missing cleanup' ($direct -notmatch 'Farm session closed') $false
Test-EmilyCycle 'direct exit missing final status' ($direct[0..($direct.Count-2)]) $false
Test-EmilyCycle 'direct exit timeout' ($direct + '[12:00:01 WARN  Emily 2.0 Foundation] Farm module shutdown still pending.') $false
Test-EmilyCycle 'direct exit manual disconnect' ($direct + '[12:00:00 INFO  SMAPI] $>emily_discord stop') $false
Test-EmilyCycle 'direct exit incomplete game shutdown' ($direct -ne $endGame) $false
Test-EmilyCycle 'direct exit late interaction' ($direct + $pair) $false
Test-EmilyCycle 'direct exit with extra cancelled farm needs review' ($direct + "$source EMILY | Farm startup cancelled") $false
$audit = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if ($audit.Closes -ne 1 -or $audit.CancelledStarts -ne 1) { throw 'Cancelled startup miscounted' }
$markers = @('LIFECYCLE_TEST','GATEWAY_LIFECYCLE','GATEWAY_API_HTTP_200','CONNECT_REQUESTED','STABILITY_TEST','REGISTERED','GATEWAY_TCP_OK') +
    @(1..30 | ForEach-Object { "SAMPLE_OK_$_" }) +
    @('STABILITY_30_MIN','SLASH_OK','BUTTON_OK','FARM_CLOSED','EXIT_OK')
$polls = foreach ($minute in 1..30) {
    $at = '12:{0:00}:00' -f $minute
    "[$at INFO  SMAPI] " + '$>emily_discord status'
    "[$at INFO  Emily 2.0 Foundation] mode=gateway | gateway_ready=True | command_registered=True"
}
$combined = $active[0..($active.Count-3)] + $polls + (($pair + $finish) -replace '12:00:', '12:31:')
function Test-EmilyCombined([string]$name,[array]$fixture,[array]$markers,[bool]$expected) {
    $markers | Set-Content "$dir\events.txt"
    $fixture | Set-Content $log
    $audit = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
    if ($audit.StabilityVerified -ne $expected -or $audit.ReviewRequired -eq $expected) { throw $name }
    "PASS $name"
}
Test-EmilyCombined 'combined window and title' $combined $markers $true
Test-EmilyCombined 'short by one second' ($combined -replace '12:30:00','12:29:59') $markers $false
Test-EmilyCombined 'missing status reply' ($combined -notmatch '12:14:00 INFO  Emily') $markers $false
Test-EmilyCombined 'missing sample marker' $combined ($markers -ne 'SAMPLE_OK_7') $false
Test-EmilyCombined 'failed TCP probe' $combined ($markers + 'GATEWAY_TCP_FAILED') $false
Test-EmilyCombined 'window without title' ($combined -notmatch 'returning to title') $markers $false
@('LIFECYCLE_TEST','FARM_COMPATIBILITY','EXIT_OK') | Set-Content "$dir\events.txt"
$multi = ($lines[0..2] -replace 'Loaded 1 mods','Loaded 3 mods') +
    @('[12:00:00 INFO  SMAPI]    Console Commands 4.5.2','[12:00:00 INFO  SMAPI]    Generic Mod Config Menu 1.16.0') +
    $lines[3..4] + $play + $lines[5..8]
Test-EmilyCycle 'offline compatibility in farm' $multi $true
Test-EmilyCycle 'menu only is insufficient' ($multi -notmatch 'playingGameMode') $false
Test-EmilyCycle 'unapproved companion' ($multi -replace 'Console Commands','Other') $false
Test-EmilyCycle 'additional mod' ($multi -replace 'Loaded 3 mods','Loaded 4 mods') $false
Test-EmilyCycle 'credentials in shared process' ($multi -replace 'token_present=False','token_present=True') $false
Test-EmilyCycle 'no closure in compatibility mode' ($multi -notmatch 'session closed') $false
Add-Content "$dir\events.txt" @('GATEWAY_LIFECYCLE','GATEWAY_API_HTTP_200','CONNECT_REQUESTED','THREE_MODS')
$shared = $multi[0..4] + $gateway[3..($gateway.Count-1)]
Test-EmilyCycle 'three mods with active Gateway' $shared $true
Test-EmilyCycle 'missing companion with Gateway' ($shared -notmatch 'Generic Mod Config Menu') $false
Test-EmilyCycle 'single mod cannot prove coexistence' $gateway $false
Test-EmilyCycle 'public send in shared session' ($shared + "$source EMILY | Bot test delivered") $false
Test-EmilyCycle 'shared Gateway missing stop' ($shared -ne $stop) $false
@('LIFECYCLE_TEST','MULTIPLAYER_TEST','EXIT_OK') | Set-Content "$dir\events.txt"
$join = "$source EMILY | Guest joined without Emily"
$leave = "$source EMILY | Guest left"
$coop = $lines[0..4] + $play + $lines[5] + $join + $leave + $lines[6..8]
Test-EmilyCycle 'remote guest without Emily' $coop $true
Test-EmilyCycle 'guest has Emily' ($coop -replace 'without Emily','with Emily') $false
Test-EmilyCycle 'no guest' ($coop -notmatch 'Guest ') $false
Test-EmilyCycle 'guest did not leave first' ($coop -ne $leave) $false
Test-EmilyCycle 'guest departure after title' (($coop -ne $leave) + $leave) $false
Test-EmilyCycle 'duplicate guest' ($coop[0..7] + $join + $coop[8..11]) $false
Test-EmilyCycle 'unexpected credentials in multiplayer' ($coop -replace 'token_present=False','token_present=True') $false
Test-EmilyCycle 'guest triggers second farm opening' ($coop[0..7] + $lines[5] + $coop[8..11]) $false
@('LIFECYCLE_TEST','DIAGNOSTICS_TEST','EXIT_OK') | Set-Content "$dir\events.txt"
$menu = $lines[0..4] + @('[12:00:01 TRACE game] setGameMode titleScreenGameMode','[12:00:01 INFO SMAPI] $>emily_diagnostics',"$source EMILY DIAGNOSTICS | failures=0",$lines[8])
function Test-EmilyDiagnostics([string]$name,[array]$fixture,[bool]$expected) {
    $fixture | Set-Content $log
    $audit = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
    if ($audit.DiagnosticsVerified -ne $expected) { throw $name }
    "PASS $name"
}
Test-EmilyDiagnostics 'FT06 menu' $menu $true
$single = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if ($single.DiagnosticQueries -ne 1 -or $single.CleanRepeatVerified) { throw 'Single query counted as repeat' }
'PASS single query is not a repeat'
$twice = $menu[0..7] + $menu[6..8]
Test-EmilyDiagnostics 'two successful queries' $twice $true
$doubleQuery = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if ($doubleQuery.DiagnosticQueries -ne 2 -or !$doubleQuery.CleanRepeatVerified) { throw 'Missing repeated diagnostics' }
'PASS double query confirmed'
Test-EmilyDiagnostics 'second query unanswered' ($twice[0..8] + $lines[8]) $false
Test-EmilyDiagnostics 'second result without command' ($twice[0..7] + $twice[9..10]) $false
Test-EmilyDiagnostics 'second result changed' ($twice[0..8] + ($twice[9] -replace 'failures=0','failures=1') + $lines[8]) $false
Test-EmilyDiagnostics 'missing diagnostic' ($menu -notmatch 'DIAGNOSTICS') $false
Test-EmilyDiagnostics 'failure recorded' ($menu -replace 'failures=0','failures=1') $false
Test-EmilyDiagnostics 'unexpected world' ($menu + $play) $false
Test-EmilyDiagnostics 'credentials present' ($menu -replace 'token_present=False','token_present=True') $false
Test-EmilyDiagnostics 'missing query' ($menu -notmatch 'emily_diagnostics') $false
Add-Content "$dir\events.txt" 'CONFIG_FAILURE_TEST'
$invalid = '[12:00:00 ERROR Emily 2.0 Foundation] EMILY CONFIG INVALID | Discord disabled | InvalidOperationException'
$result = "$source EMILY DIAGNOSTICS | failures=1 | last=Configuration | type=InvalidOperationException"
$failure = $menu[0..2] + $invalid + $menu[4..6] + $result + $lines[8] + ($result -replace 'INFO','WARN')
Test-EmilyDiagnostics 'controlled config failure' $failure $true
Test-EmilyDiagnostics 'missing shutdown summary' $failure[0..8] $false
Test-EmilyDiagnostics 'wrong operation' ($failure -replace 'Configuration','Database') $false
Test-EmilyDiagnostics 'extra failure' ($failure -replace 'failures=1','failures=2') $false
Test-EmilyDiagnostics 'extra warning' ($failure + '[12:00:01 WARN SMAPI] unexpected') $false
Test-EmilyDiagnostics 'private marker' ($failure + 'FT06_PRIVATE_MARKER') $false
Test-EmilyDiagnostics 'unexpected gateway' ($failure + "$source EMILY | Gateway ready") $false
Test-EmilyDiagnostics 'normal session instead of failure' $menu $false
$typo = "[12:00:01 ERROR SMAPI] Unknown command 'emily_diagnostic'; type 'help' for a list of available commands."
Test-EmilyDiagnostics 'unknown command still requires review' ($failure[0..5] + $typo + $failure[6..9]) $false
$review = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if (!$review.ReviewRequired -or $review.UnexpectedIssues -ne 1 -or $review.UnknownCommands -ne 1) { throw 'Incorrect issue counts' }
'PASS unknown command counted separately'
$run = 'FT08-' + [guid]::NewGuid().ToString('N')
$markers = @('LIFECYCLE_TEST','DIAGNOSTICS_TEST','EXIT_OK')
$markers + "ALPHA4_RUN $run" | Set-Content "$dir\events.txt"
$alpha4 = $twice -replace 'alpha\.3','alpha.4'
Test-EmilyDiagnostics 'FT08 clean menu' $alpha4 $true
$checked = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if (!$checked.IsolatedAlpha4 -or $checked.IsolatedAlpha3 -or $checked.Alpha4Run -ne $run) { throw 'Wrong build association' }
'PASS FT08 report association'
Test-EmilyDiagnostics 'FT08 rejects prior build' $twice $false
Test-EmilyDiagnostics 'FT08 requires both replies' ($menu -replace 'alpha\.3','alpha.4') $false
Test-EmilyDiagnostics 'FT08 rejects extra mod' ($alpha4 -replace 'Loaded 1','Loaded 2') $false
Test-EmilyDiagnostics 'FT08 rejects save load' ($alpha4 + '[12:00:02 TRACE SMAPI] Context: loading save') $false
Test-EmilyDiagnostics 'FT08 rejects token' ($alpha4 -replace 'token_present=False','token_present=True') $false
$markers | Set-Content "$dir\events.txt"
Test-EmilyDiagnostics 'FT08 requires explicit run' $alpha4 $false
$markers + @("ALPHA4_RUN $run",'ALPHA4_FARM') | Set-Content "$dir\events.txt"
$cycle4 = $alpha4[0..5] + $play + $lines[5] + $alpha4[6..7] + $lines[6..7] + $alpha4[8..10]
Test-EmilyDiagnostics 'FT08 farm and title queries' $cycle4 $true
$cycleReport = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if (!$cycleReport.Alpha4FarmVerified -or $cycleReport.Alpha4Run -ne $run) { throw 'FT08 farm audit mismatch' }
'PASS FT08 farm report linked'
Test-EmilyDiagnostics 'FT08 farm rejects menu only' $alpha4 $false
Test-EmilyDiagnostics 'FT08 farm rejects missing close' ($cycle4 -ne $lines[7]) $false
Test-EmilyDiagnostics 'FT08 farm rejects missing open' ($cycle4 -ne $lines[5]) $false
Test-EmilyDiagnostics 'FT08 farm rejects both queries before title' ($cycle4[0..9] + $alpha4[8..9] + $lines[6..8]) $false
Test-EmilyDiagnostics 'FT08 farm rejects diagnostic failure' ($cycle4 -replace 'failures=0','failures=1') $false
Test-EmilyDiagnostics 'FT08 farm rejects save load' ($cycle4 + '[12:00:02 TRACE SMAPI] Context: loading save') $false
Test-EmilyDiagnostics 'FT08 farm rejects Gateway' ($cycle4 + "$source EMILY | Gateway ready") $false
Test-EmilyDiagnostics 'FT08 farm rejects prior version' ($cycle4 -replace 'alpha\.4','alpha.3') $false
$markers + 'ALPHA4_FARM' | Set-Content "$dir\events.txt"
Test-EmilyDiagnostics 'FT08 farm rejects missing package marker' $cycle4 $false
$onlineMarkers = @('LIFECYCLE_TEST','GATEWAY_LIFECYCLE','GATEWAY_API_HTTP_200','CONNECT_REQUESTED','EXIT_OK',"ALPHA4_RUN $run")
$onlineMarkers | Set-Content "$dir\events.txt"
$online4 = $gateway -replace 'alpha\.3','alpha.4'
Test-EmilyCycle 'FT08 gateway stops at title' $online4 $true
$proof = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if (!$proof.Alpha4GatewayVerified -or !$proof.GatewayStoppedAtTitle -or $proof.Alpha4Run -ne $run) { throw 'FT08 Gateway proof incomplete' }
'PASS FT08 gateway report linked'
Test-EmilyCycle 'FT08 rejects older gateway' $gateway $false
Test-EmilyCycle 'FT08 rejects gateway save load' ($online4 + '[12:00:01 TRACE SMAPI] Context: loading save') $false
Test-EmilyCycle 'FT08 requires gateway button' ($online4 -notmatch 'Button acknowledged') $false
Test-EmilyCycle 'FT08 rejects manual gateway stop' ($online4 + '[12:00:01 INFO SMAPI] $>emily_discord stop') $false
Test-EmilyCycle 'FT08 rejects public delivery' ($online4 + "$source EMILY | Bot test delivered") $false
Test-EmilyCycle 'FT08 rejects extra gateway mod' ($online4 -replace 'Loaded 1','Loaded 2') $false
Test-EmilyCycle 'FT08 requires closure before exit' ($online4 -ne $lines[7]) $false
$onlineMarkers + 'CONNECT_REQUESTED' | Set-Content "$dir\events.txt"
Test-EmilyCycle 'FT08 rejects second connection' $online4 $false
$onlineMarkers -ne 'GATEWAY_API_HTTP_200' | Set-Content "$dir\events.txt"
Test-EmilyCycle 'FT08 rejects absent credential preflight' $online4 $false
$onlineMarkers -notmatch '^ALPHA4_RUN' | Set-Content "$dir\events.txt"
Test-EmilyCycle 'FT08 gateway requires build association' $online4 $false
$online9 = ($online4 -replace 'Loaded 1','Loaded 3') + @(
    '[12:00:00 INFO  SMAPI]    Console Commands 4.5.2 by SMAPI',
    '[12:00:00 INFO  SMAPI]    Generic Mod Config Menu 1.16.0 by spacechase0')
$markers9 = ($onlineMarkers -replace 'FT08-','FT09-') + @('THREE_MODS','FARM_COMPATIBILITY')
$markers9 | Set-Content "$dir\events.txt"
Test-EmilyCycle 'FT09 gateway with companions' $online9 $true
$proof9 = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if (!$proof9.FT09GatewayCompatibilityVerified -or !$proof9.GatewayStoppedAtTitle) { throw 'FT09 missing proof' }
Test-EmilyCycle 'FT09 wrong GMCM' ($online9 -replace '1\.16\.0','1.16.1') $false
Test-EmilyCycle 'FT09 wrong console' ($online9 -replace 'Console Commands','Other') $false
Test-EmilyCycle 'FT09 missing button' ($online9 -notmatch 'Button acknowledged') $false
Test-EmilyCycle 'FT09 saving forbidden' ($online9 + '[12:00:01 TRACE SMAPI] Context: saving') $false
Test-EmilyCycle 'FT09 four mods' ($online9 -replace 'Loaded 3','Loaded 4') $false
foreach ($event in 'EXIT_OK','FARM_COMPATIBILITY','THREE_MODS','GATEWAY_API_HTTP_200') {
    ($markers9 -ne $event) | Set-Content "$dir\events.txt"
    Test-EmilyCycle "FT09 missing $event" $online9 $false
}
($markers9 -replace 'FT09-','FT08-') | Set-Content "$dir\events.txt"
Test-EmilyCycle 'FT08 still requires isolated gateway' $online9 $false
$compat4 = $markers + @("ALPHA4_RUN $run",'ALPHA4_FARM','FARM_COMPATIBILITY')
$compat4 | Set-Content "$dir\events.txt"
$three4 = ($cycle4[0..2] -replace 'Loaded 1','Loaded 3') +
    @('[12:00:00 INFO  SMAPI]    Console Commands 4.5.2 by SMAPI',
      '[12:00:00 INFO  SMAPI]    Generic Mod Config Menu 1.16.0 by spacechase0') + $cycle4[3..14]
Test-EmilyDiagnostics 'FT08 three mods in farm' $three4 $true
$proof = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if (!$proof.Alpha4CompatibilityVerified -or $proof.IsolatedAlpha4 -or $proof.Alpha4Run -ne $run) { throw 'Incorrect FT08 compatibility result' }
'PASS FT08 compatibility report linked'
Test-EmilyDiagnostics 'FT08 compatibility requires three mods' $cycle4 $false
Test-EmilyDiagnostics 'FT08 rejects other companion' ($three4 -replace 'Console Commands','Other') $false
Test-EmilyDiagnostics 'FT08 rejects unexpected version' ($three4 -replace '1\.16\.0','1.16.1') $false
Test-EmilyDiagnostics 'FT08 rejects a fourth mod' ($three4 -replace 'Loaded 3','Loaded 4') $false
Test-EmilyDiagnostics 'FT08 rejects credentials with companions' ($three4 -replace 'token_present=False','token_present=True') $false
Test-EmilyDiagnostics 'FT08 rejects saving' ($three4 + '[12:00:02 TRACE SMAPI] Context: saving') $false
Test-EmilyDiagnostics 'FT08 requires close with companions' ($three4 -ne $lines[7]) $false
$compat4 -ne 'FARM_COMPATIBILITY' | Set-Content "$dir\events.txt"
Test-EmilyDiagnostics 'FT08 requires explicit compatibility mode' $three4 $false
$pending4 = $compat4 -ne 'EXIT_OK'
$pending4 | Set-Content "$dir\events.txt"
$beforeExit = $three4 -notmatch 'Disposing\.\.\.'
Test-EmilyDiagnostics 'FT08 incomplete log cannot pass' $beforeExit $false
$partial = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if (!$partial.FarmReturnObserved -or !$partial.ReviewRequired -or $partial.DisposalObserved -or $partial.NormalExitConfirmed -or $partial.Alpha4CompatibilityVerified) { throw 'Incorrect partial verdict' }
'PASS FT08 title observed without exit'
Test-EmilyDiagnostics 'FT08 disposal without process result' $three4 $false
$compat4 | Set-Content "$dir\events.txt"
Test-EmilyDiagnostics 'FT08 process result without disposal' $beforeExit $false
$compat4 + 'CHECK_EXIT' | Set-Content "$dir\events.txt"
Test-EmilyDiagnostics 'FT08 conflicting exit codes' $three4 $false
$pending4 + 'TITLE_CHECKPOINT' | Set-Content "$dir\events.txt"
Test-EmilyDiagnostics 'FT08 checkpoint is not final approval' $beforeExit $false
$compat4 + 'TITLE_CHECKPOINT' | Set-Content "$dir\events.txt"
Test-EmilyDiagnostics 'FT08 checkpoint and both exit signals' $three4 $true
Test-EmilyDiagnostics 'FT08 checkpoint cannot hide shutdown error' ($three4 + '[12:00:03 ERROR SMAPI] shutdown failed') $false
$compat4 | Set-Content "$dir\events.txt"
$farmPair = $three4[10..11]
$menuPair = $three4[14..15]
$extraFarm = $three4[0..11] + $farmPair + $three4[12..16]
Test-EmilyDiagnostics 'FT08 repeated complete farm query without checkpoint' $extraFarm $true
Test-EmilyDiagnostics 'FT08 repeated complete menu query' ($three4[0..15] + $menuPair + $three4[16]) $true
Test-EmilyDiagnostics 'FT08 missing farm query with two menu queries' ($three4[0..9] + $three4[12..15] + $menuPair + $three4[16]) $false
Test-EmilyDiagnostics 'FT08 repeated farm query missing response' ($three4[0..11] + $farmPair[0] + $three4[12..16]) $false
Test-EmilyDiagnostics 'FT08 repeated menu response without query' ($three4[0..15] + $menuPair[1] + $three4[16]) $false
Test-EmilyDiagnostics 'FT08 failed additional query' ($three4[0..11] + ($farmPair -replace 'failures=0','failures=1') + $three4[12..16]) $false
Test-EmilyDiagnostics 'FT08 query during transition' ($three4[0..12] + $farmPair + $three4[13..16]) $false
$pending4 | Set-Content "$dir\events.txt"
Test-EmilyDiagnostics 'FT08 repeat cannot replace process exit' $extraFarm $false
Test-EmilyDiagnostics 'FT08 repeated queries still require disposal' ($extraFarm -notmatch 'Disposing\.\.\.') $false
$repeatProof = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if (!$repeatProof.FarmReturnObserved -or $repeatProof.Alpha4CompatibilityVerified -or !$repeatProof.ReviewRequired) { throw 'Incomplete repeated cycle' }
'PASS FT08 repeated cycle permits intermediate checkpoint only'
