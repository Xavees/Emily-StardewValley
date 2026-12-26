$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$id = 'FarmTest-' + [guid]::NewGuid().ToString('N')
$dir = Join-Path $root "build\Audit-Reconnect\$id"
[void](New-Item -ItemType Directory -Path $dir -Force)
$log = Join-Path $dir 'fixture.txt'
$smapi = '[12:00:00 INFO  SMAPI] '
$bot = '[12:00:01 INFO  Emily 2.0 Foundation] EMILY | '
$start = $smapi + '$>emily_discord start'
$socket = $bot + 'Gateway socket opened'
$ready = $bot + 'Gateway ready'
$resume = $bot + 'Gateway resumed'
$drop = $bot + 'Gateway disconnected'
$status = $bot + 'mode=gateway | gateway_ready=True | command_registered=True'
$slash = $bot + 'Slash acknowledged'
$button = $bot + 'Button acknowledged'
$base = @("$smapi" + "Mods go here: C:\test\$id\Mods")
$base += @("$smapi" + 'Loaded 1 mods:')
$base += @($start,$socket,$ready,($bot + 'Guild command registered'))
$end = @(($smapi + 'Context: returning to title'),($bot + 'mode=stopped | gateway_ready=False | command_registered=False'),($smapi + 'Disposing...'))
function Test-EmilyRecovery([string]$name,[array]$sequence,[bool]$expected,[string[]]$extra=@()) {
    (@('RECONNECT_TEST','ONE_MOD','EXIT_OK') + $extra) | Set-Content "$dir\events.txt"
    ($base + $sequence + $end) | Set-Content $log
    $r = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
    if ($r.AutomaticRecoveryVerified -ne $expected -or !$r.ExitedCleanly -or !$r.Isolated) { throw $name }
    if ($expected -and ($r.TitleStops -ne 1 -or ($r.NetworkResumes + $r.NewSessionsAfterDrop) -ne 1)) { throw $name }
    "PASS $name"
}
$ok = @($drop,$socket,$resume,$status,$slash,$button)
Test-EmilyRecovery 'resume' $ok $true
Test-EmilyRecovery 'new session' @($drop,$socket,$ready,$status,$slash,$button) $true
Test-EmilyRecovery 'status alone' @($status,$status) $false
Test-EmilyRecovery 'TCP alone' @($status,$slash,$button) $false @('GATEWAY_TCP_FAILED','GATEWAY_TCP_OK')
Test-EmilyRecovery 'manual restart' (@($start) + $ok) $false
Test-EmilyRecovery 'missing socket' @($drop,$resume,$status,$slash,$button) $false
Test-EmilyRecovery 'missing button' @($drop,$socket,$resume,$status,$slash) $false
Test-EmilyRecovery 'second loss' ($ok + @($drop)) $false
Test-EmilyRecovery 'public request' $ok $false @('TEST_REQUESTED')
Test-EmilyRecovery 'error prevents approval' $ok $false @('CHECK_CONSOLE')
$initial = $base
$base = $base[0..2]
Test-EmilyRecovery 'initial connection failure' @(($bot + 'Discord error | Exception')) $false @('CHECK_CONSOLE')
$failed = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
if (!$failed.ReviewRequired -or $failed.SocketOpenings -or $failed.StartRequests -ne 1) { throw 'Invalid failure report' }
function Test-EmilyStability([string]$name,[array]$events,[bool]$expected) {
    $events | Set-Content "$dir\events.txt"
    $r = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
    if ($r.StabilityVerified -ne $expected -or $r.ReviewRequired -eq $expected) { throw $name }
    "PASS $name"
}
($initial + @($slash,$button) + $end) | Set-Content $log
$series = @('STABILITY_TEST','ONE_MOD','REGISTERED','GATEWAY_TCP_OK') +
    @(1..30 | ForEach-Object { "SAMPLE_OK_$_" }) +
    @('STABILITY_30_MIN','SLASH_OK','BUTTON_OK','STOP_COMPLETED','EXIT_OK')
Test-EmilyStability 'complete series' $series $true
Test-EmilyStability 'missing sample' ($series -ne 'SAMPLE_OK_18') $false
Test-EmilyStability 'missing interaction' ($series -ne 'BUTTON_OK') $false
Test-EmilyStability 'network outage' ($series + 'GATEWAY_TCP_FAILED') $false
Test-EmilyStability 'interrupted' ($series + 'STOP_REQUESTED') $false
($initial + @($slash,$button,$end[-1])) | Set-Content $log
Test-EmilyStability 'direct exit keeps strict verdict pending' ($series -ne 'STOP_COMPLETED') $false
$direct = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
$markers9 = @('RECONNECT_TEST','ONE_MOD','EXIT_OK','GATEWAY_API_HTTP_200','CONNECT_REQUESTED',('ALPHA4_RUN FT09-' + [guid]::NewGuid().ToString('N')))
$prefix9 = @(($smapi + "Mods go here: $dir\Mods"),$initial[1],($smapi + 'Emily 2.0 Foundation 2.0.0-alpha.4 by Xavees'),
    ($bot + 'EMILY CONFIG | mode=gateway | token_present=True | webhook_valid=False'),
    '[12:00:01 INFO  Emily 2.0 Foundation] EMILY READY | schema=11 | SQLite=3',
    ($bot + 'Farm session active')) + $initial[2..5]
$end9 = $end[0..1] + @(($bot + 'Farm session closed'),$end[2],$end[1])
function Test-EmilyRecovery9($name,$fixture,$expected,$markers=$markers9) {
    $markers | Set-Content "$dir\events.txt"
    $fixture | Set-Content $log
    $r = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
    if ($r.FT09RecoveryVerified -ne $expected -or $r.ReviewRequired -eq $expected) { throw $name }
    "PASS FT09 $name"
}
$full9 = $prefix9 + $ok + $end9
Test-EmilyRecovery9 'resume and title' $full9 $true
Test-EmilyRecovery9 'new session and title' ($full9 -replace 'Gateway resumed','Gateway ready') $true
Test-EmilyRecovery9 'missing button' ($full9 -ne $button) $false
Test-EmilyRecovery9 'manual restart' ($prefix9 + $start + $ok + $end9) $false
Test-EmilyRecovery9 'manual stop' $full9 $false ($markers9 + 'STOP_REQUESTED')
Test-EmilyRecovery9 'missing close' ($full9 -notmatch 'Farm session closed') $false
Test-EmilyRecovery9 'no disposal' ($full9 -ne $end[2]) $false
Test-EmilyRecovery9 'save load' ($full9 + ($smapi + 'Context: loading save')) $false
Test-EmilyRecovery9 'missing exit' $full9 $false ($markers9 -ne 'EXIT_OK')
Test-EmilyRecovery9 'wrong version' ($full9 -replace 'alpha\.4','alpha.3') $false
Test-EmilyRecovery9 'no post-drop status' ($full9 -ne $status) $false
Test-EmilyRecovery9 'second mod' ($full9 -replace 'Loaded 1','Loaded 2') $false
function Test-EmilyRecoverySplit($name,$fixture,$recovered,$disposed,$title) {
    $markers9 | Set-Content "$dir\events.txt"
    $fixture | Set-Content $log
    $r = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
    if ($r.AutomaticRecoveryVerified -ne $recovered -or $r.StoppedDuringDisposal -ne $disposed -or
        $r.GatewayStoppedAtTitle -ne $title -or $r.FT09RecoveryVerified -ne $title -or
        $r.ReviewRequired -eq $title) { throw $name }
    "PASS FT09 $name"
}
$dispose9 = $prefix9 + $ok + @('[12:00:02 TRACE game] Disconnected: ClosedGame',$end[2],$end[1],($bot + 'Farm session closed'),$end[1])
Test-EmilyRecoverySplit 'resume then disposal only' $dispose9 $true $true $false
Test-EmilyRecoverySplit 'resume then title' $full9 $true $false $true
Test-EmilyRecoverySplit 'disposal without close' ($dispose9 -notmatch 'Farm session closed') $true $false $false
Test-EmilyRecoverySplit 'disposal missing post-recovery button' ($dispose9 -ne $button) $false $false $false
Test-EmilyRecoverySplit 'manual restart before resume' ($prefix9 + $start + $ok + $end9) $false $false $false
Test-EmilyRecoverySplit 'second drop after button' ($prefix9 + $ok + $drop + $end9) $false $false $false
Test-EmilyRecoverySplit 'manual stop after button' ($dispose9 + ($smapi + '$>emily_discord stop')) $false $false $false
if (!$direct.StabilityWindowPassed -or $direct.TitleStopConfirmed) { throw 'Direct exit classification' }
