param(
    [Parameter(Mandatory=$true)][string]$SessionPath,
    [string]$SmapiLog = "$env:APPDATA\StardewValley\ErrorLogs\SMAPI-latest.txt",
    [switch]$PassThru
)
$ErrorActionPreference = 'Stop'
$id = (Get-Item -LiteralPath $SessionPath).Name
if ($id -notmatch '^FarmTest-[a-f0-9]{32}$') { throw 'Invalid session directory' }
$events = @(Get-Content -LiteralPath (Join-Path $SessionPath 'events.txt') |
    ForEach-Object { $_ -replace '^\d\d:\d\d:\d\d ','' })
$lines = @(Get-Content -LiteralPath $SmapiLog)
if (!($lines -match ('Mods go here: .*\\' + $id + '\\Mods\s*$'))) {
    throw 'SMAPI log belongs to another session'
}
$recovery9 = ($events -contains 'RECONNECT_TEST') -and [bool]($events -match '^ALPHA4_RUN')
if ($recovery9) {
    $paths = @($lines -match ' INFO +SMAPI\] Mods go here: ')
    if ($paths.Count -ne 1) { throw 'Ambiguous SMAPI mods path' }
    $actual = ($paths[0] -replace '^.*Mods go here: ','').Trim()
    if ($actual.StartsWith('~\')) { $actual = Join-Path $HOME $actual.Substring(2) }
    if ($actual -ne (Join-Path (Get-Item -LiteralPath $SessionPath).FullName 'Mods')) { throw 'Wrong FT09 session' }
    if ($events -match '^(COMPATIBILITY_TEST|LIFECYCLE_TEST|STABILITY_TEST)$') { throw 'Mixed FT09 sessions' }
}
if ($events -contains 'COMPATIBILITY_TEST' -or $events -contains 'LIFECYCLE_TEST') {
    $paths = @($lines -match ' INFO +SMAPI\] Mods go here: ')
    if ($paths.Count -ne 1) { throw 'Ambiguous SMAPI mods path' }
    $actual = ($paths[0] -replace '^.*Mods go here: ','').Trim()
    if ($actual.StartsWith('~\')) { $actual = Join-Path $HOME $actual.Substring(2) }
    $expected = Join-Path (Get-Item -LiteralPath $SessionPath).FullName 'Mods'
    if ($actual -ne $expected) { throw 'SMAPI log belongs to another session' }
    $modsOK = [bool]($lines -match 'INFO +SMAPI\] Loaded 3 mods:')
    foreach ($name in 'Console Commands','Generic Mod Config Menu','Emily 2.0 Foundation') {
        if (!($lines -match ('INFO +SMAPI\] +' + [regex]::Escape($name) + ' '))) { $modsOK = $false }
    }
    if ($events -contains 'LIFECYCLE_TEST') {
        $diagnosticTest = $events -contains 'DIAGNOSTICS_TEST'
        $farmCompatibility = $events -contains 'FARM_COMPATIBILITY'
        $multiplayer = $events -contains 'MULTIPLAYER_TEST'
        $repeat = $events -contains 'REPEAT_LIFECYCLE'
        $gatewayTest = $events -contains 'GATEWAY_LIFECYCLE'
        $directExit = $events -contains 'DIRECT_EXIT_TEST'
        $disposing = $false
        $required = if ($repeat) { 'DB PLAY OPEN TITLE CLOSE PLAY OPEN TITLE CLOSE EXIT' } else { 'DB OPEN TITLE CLOSE EXIT' }
        if ($farmCompatibility) { $required = 'DB PLAY OPEN TITLE CLOSE EXIT' }
        $trace = foreach ($line in $lines) {
            switch -Regex ($line) {
                'TRACE +game\] setGameMode.*playingGameMode' { if ($repeat -or $gatewayTest -or $farmCompatibility -or $multiplayer -or $diagnosticTest) { 'PLAY' } }
                'INFO +SMAPI\] \$>emily_diagnostics$' { if ($diagnosticTest) { 'QUERY' } }
                'ERROR +Emily 2\.0 Foundation\] EMILY CONFIG INVALID \| Discord disabled \| InvalidOperationException$' { if ($diagnosticTest) { 'INVALID' } }
                'Emily 2\.0 Foundation\] EMILY DIAGNOSTICS' {
                    if ($diagnosticTest) {
                        if ($line -match 'INFO +Emily 2\.0 Foundation\] EMILY DIAGNOSTICS \| failures=0$') { 'OK' }
                        elseif ($line -match '(INFO|WARN) +Emily 2\.0 Foundation\] EMILY DIAGNOSTICS \| failures=1 \| last=Configuration \| type=InvalidOperationException$') {
                            if ($line -match 'WARN +Emily') { 'FINAL' } else { 'FAILURE' }
                        } else { 'UNEXPECTED' }
                    }
                }
                'INFO +Emily 2\.0 Foundation\] EMILY \| Guest joined without Emily$' { 'JOIN' }
                'INFO +Emily 2\.0 Foundation\] EMILY \| Guest joined with Emily$' { 'MODDED_JOIN' }
                'INFO +Emily 2\.0 Foundation\] EMILY \| Guest left$' { 'LEAVE' }
                'SMAPI\] \$>emily_discord start$' { if ($gatewayTest) { 'START' } }
                'Emily 2\.0 Foundation\] EMILY \| Gateway socket opened$' { if ($gatewayTest) { 'SOCKET' } }
                'Emily 2\.0 Foundation\] EMILY \| Gateway ready$' { if ($gatewayTest) { 'READY' } }
                'Emily 2\.0 Foundation\] EMILY \| Guild command registered$' { if ($gatewayTest) { 'REGISTER' } }
                'Emily 2\.0 Foundation\] EMILY \| Slash acknowledged$' { if ($gatewayTest) { 'SLASH' } }
                'Emily 2\.0 Foundation\] EMILY \| Button acknowledged$' { if ($gatewayTest) { 'BUTTON' } }
                'Emily 2\.0 Foundation\] EMILY \| mode=stopped \| gateway_ready=False \| command_registered=False$' {
                    if ($gatewayTest -and (!$disposing -or $directExit)) { 'STOP' }
                }
                'TRACE +game\] Disconnected: ClosedGame$' { if ($directExit) { 'GAME_END' } }
                'INFO +Emily 2\.0 Foundation\] EMILY READY \| schema=11 \|' { 'DB' }
                'INFO +Emily 2\.0 Foundation\] EMILY \| Farm session active$' { 'OPEN' }
                'INFO +Emily 2\.0 Foundation\] EMILY \| Farm startup cancelled$' { 'CANCEL' }
                'TRACE +SMAPI\] Context: returning to title' { 'TITLE' }
                'INFO +Emily 2\.0 Foundation\] EMILY \| Farm session closed$' { 'CLOSE' }
                'TRACE +SMAPI\] Disposing\.\.\.$' { $disposing = $true; 'EXIT' }
            }
        }
        $alpha3 = [bool]($lines -match 'INFO +SMAPI\] +Emily 2\.0 Foundation 2\.0\.0-alpha\.3 ')
        $isolated = [bool]($lines -match 'INFO +SMAPI\] Loaded 1 mods?:') -and $alpha3
        $runs = @($events -match '^ALPHA4_RUN')
        $alpha4 = $runs.Count -gt 0
        $version4 = $alpha4 -and !$alpha3 -and @($lines -match 'INFO +SMAPI\] Loaded \d+ mods?:').Count -eq 1 -and
            @($lines -match 'INFO +SMAPI\] +Emily 2\.0 Foundation 2\.0\.0-alpha\.4 ').Count -eq 1
        $isolated4 = $version4 -and [bool]($lines -match 'INFO +SMAPI\] Loaded 1 mods?:')
        $ft09 = $runs.Count -eq 1 -and $runs[0] -match '^ALPHA4_RUN FT09-[a-f0-9]{32}$'
        $companions9 = $ft09 -and $version4 -and $modsOK -and $gatewayTest -and !$diagnosticTest -and
            @($events -eq 'FARM_COMPATIBILITY').Count -eq 1 -and @($events -eq 'THREE_MODS').Count -eq 1 -and
            @($events -eq 'EXIT_OK').Count -eq 1 -and @($events -eq 'GATEWAY_LIFECYCLE').Count -eq 1 -and
            @($lines -match 'INFO +SMAPI\] +Console Commands 4\.5\.2(?: |$)').Count -eq 1 -and
            @($lines -match 'INFO +SMAPI\] +Generic Mod Config Menu 1\.16\.0(?: |$)').Count -eq 1
        $companions4 = $version4 -and $farmCompatibility -and $modsOK -and $diagnosticTest -and !$gatewayTest -and
            $events -contains 'ALPHA4_FARM' -and @($events -eq 'FARM_COMPATIBILITY').Count -eq 1 -and
            @($lines -match 'INFO +SMAPI\] +Console Commands 4\.5\.2(?: |$)').Count -eq 1 -and
            @($lines -match 'INFO +SMAPI\] +Generic Mod Config Menu 1\.16\.0(?: |$)').Count -eq 1
        $runOK = (($isolated4 -and !$farmCompatibility) -or $companions4) -and $runs.Count -eq 1 -and $runs[0] -match '^ALPHA4_RUN FT08-[a-f0-9]{32}$'
        $runOK = $runOK -or $companions9
        $expectedMods = if ($ft09) {
            $companions9 -and !$directExit -and !$multiplayer -and
                !($events -match '^(ALPHA4_FARM|STABILITY_TEST|CONFIG_FAILURE_TEST|ONE_MOD|CHECK_EXIT)$')
        } elseif ($alpha4) {
            $runOK -and $gatewayTest -and !$diagnosticTest -and !$directExit -and !$multiplayer -and !$farmCompatibility -and
                !($events -match '^(ALPHA4_FARM|STABILITY_TEST|CONFIG_FAILURE_TEST|THREE_MODS)$')
        } elseif ($farmCompatibility) {
            $modsOK -and $alpha3 -and !$repeat -and !$directExit -and
                (!$gatewayTest -or ($events -contains 'THREE_MODS' -and $events -notcontains 'STABILITY_TEST'))
        } else { $isolated }
        $offline = [bool]($lines -match 'EMILY CONFIG \| mode=disabled \| token_present=False \| webhook_valid=False') -and
            !($lines -match 'EMILY \| Gateway |token_present=True|webhook_valid=True')
        $issues = @($lines -match '^\[\d\d:\d\d:\d\d +(WARN|ERROR|ALERT) +|EMILY \| .*failed|EMILY \| Discord error')
        $modeOK = $offline
        if ($gatewayTest) {
            $modeOK = !$repeat -and [bool]($lines -match 'EMILY CONFIG \| mode=gateway \| token_present=True \| webhook_valid=False') -and
                $events -contains 'GATEWAY_API_HTTP_200' -and @($events -eq 'CONNECT_REQUESTED').Count -eq 1 -and
                !($events -match '^(STOP_REQUESTED|TEST_REQUESTED|DELIVERED|CHECK_CONSOLE|UNEXPECTED_MODS)$') -and
                !($lines -match 'SMAPI\] \$>emily_discord (stop|test)|EMILY \| (Gateway (resumed|disconnected|socket error)|Disconnect:|Bot test delivered|Webhook test delivered|SCOPE_DENIED)')
        }
        if ($gatewayTest -and $alpha4) {
            $modeOK = $modeOK -and !($lines -match 'Context: loading save|Context: saving|Saving the game') -and
                !($events -match '^(SOCKET_ERROR|DISCONNECTED|HOST_REQUIRED|AUDIT_INCOMPLETE|CHECK_EXIT)$')
        }
        $sequence = $trace -join ' '
        $sequenceOK = $sequence -eq $required
        if ($multiplayer) {
            $sequenceOK = !$gatewayTest -and !$repeat -and !$directExit -and !$farmCompatibility -and
                $events -notcontains 'STABILITY_TEST' -and $sequence -eq 'DB PLAY OPEN JOIN LEAVE TITLE CLOSE EXIT'
        } elseif ($directExit) {
            # On direct exit, Dispose drains the status after Stop and again after final disposal.
            $sequenceOK = $gatewayTest -and $events -notcontains 'STABILITY_TEST' -and
                $sequence -match '^DB PLAY OPEN START SOCKET READY REGISTER(?: SLASH BUTTON)+ GAME_END EXIT STOP CLOSE STOP$'
        } elseif ($gatewayTest) {
            # A user may exercise the ephemeral command more than once in one session.
            $sequenceOK = $sequence -match '^DB PLAY OPEN START SOCKET READY REGISTER(?: SLASH BUTTON)+ TITLE STOP CLOSE EXIT$'
        }
        $ok = $expectedMods -and $modeOK -and !$issues.Count -and $events -contains 'EXIT_OK' -and $sequenceOK
        if ($diagnosticTest) {
            $fault = $events -contains 'CONFIG_FAILURE_TEST'
            $unexpected = $issues
            $valid = $offline -and !$issues.Count -and $sequence -match '^DB(?: QUERY OK)+ EXIT$'
            if ($fault) {
                $offline = !($lines -match 'EMILY \| Gateway |token_present=True|webhook_valid=True|EMILY CONFIG \| mode=')
                $unexpected = @($issues -notmatch '^\[\d\d:\d\d:\d\d (ERROR +Emily 2\.0 Foundation\] EMILY CONFIG INVALID \| Discord disabled \| InvalidOperationException|WARN +Emily 2\.0 Foundation\] EMILY DIAGNOSTICS \| failures=1 \| last=Configuration \| type=InvalidOperationException)$')
                $valid = $offline -and !$unexpected.Count -and $issues.Count -eq 2 -and
                    $sequence -match '^INVALID DB(?: QUERY FAILURE)+ EXIT FINAL$'
            }
            $alpha4Farm = $events -contains 'ALPHA4_FARM'
            if ($alpha4Farm) {
                $valid = $alpha4 -and !$fault -and $offline -and !$issues.Count -and
                    @($events -eq 'ALPHA4_FARM').Count -eq 1 -and
                    $sequence -match '^DB PLAY OPEN(?: QUERY OK)+ TITLE CLOSE(?: QUERY OK)+(?: EXIT)?$'
            }
            $versionOK = if ($alpha4) {
                $runOK -and !$gatewayTest -and !$repeat -and !$multiplayer -and !$directExit -and
                    !($lines -match 'Context: saving|Saving the game') -and
                    !$fault -and ($alpha4Farm -or $sequence -eq 'DB QUERY OK QUERY OK EXIT')
            } else { $isolated }
            $observed = $versionOK -and $valid -and [bool]($lines -match 'setGameMode.*titleScreenGameMode') -and
                !($lines -match 'Context: loading save|ft06InvalidField|FT06_PRIVATE_MARKER|SMAPI\] \$>emily_discord ')
            $exitTrace = @($trace -eq 'EXIT').Count -eq 1
            $normalExit = @($events -eq 'EXIT_OK').Count -eq 1 -and $events -notcontains 'CHECK_EXIT'
            $passed = $observed -and $exitTrace -and $normalExit
            $summary = [pscustomobject]@{
                Session=$id; Sequence=$sequence; IsolatedAlpha3=$isolated; DiscordDisabled=$offline
                IsolatedAlpha4=$isolated4
                FarmReturnObserved=($alpha4Farm -and $observed)
                DisposalObserved=$exitTrace; NormalExitConfirmed=$normalExit
                Alpha4FarmVerified=($alpha4Farm -and $passed)
                Alpha4CompatibilityVerified=($companions4 -and $passed)
                Alpha4Run=$(if ($alpha4 -and $versionOK) { $runs[0].Substring(11) })
                DiagnosticQueries=@($trace -eq 'QUERY').Count
                CleanRepeatVerified=($passed -and !$fault -and @($trace -eq 'QUERY').Count -ge 2)
                UnexpectedIssues=$unexpected.Count
                UnknownCommands=@($unexpected -match 'ERROR +SMAPI\] Unknown command ').Count
                ControlledFailure=$fault; DiagnosticsVerified=$passed; ReviewRequired=(!$passed)
            }
            if ($PassThru) { $summary } else { $summary | Format-List }
            return
        }
        $result = [pscustomobject]@{
            Session=$id; IsolatedAlpha3=$isolated; DiscordDisabled=$offline; Sequence=$sequence
            IsolatedAlpha4=$isolated4
            Alpha4Run=$(if ($runOK) { $runs[0].Substring(11) })
            FT09GatewayCompatibilityVerified=($companions9 -and $ok)
            Alpha4GatewayVerified=($alpha4 -and $gatewayTest -and $ok)
            ExpectedModsLoaded=$expectedMods
            SlashAcks=@($trace -eq 'SLASH').Count; ButtonAcks=@($trace -eq 'BUTTON').Count
            GatewayStoppedAtTitle=($gatewayTest -and $modeOK -and $sequence -match ' TITLE STOP CLOSE EXIT$')
            DirectExitVerified=($directExit -and $ok)
            MultiplayerVerified=($multiplayer -and $ok)
            ExpectedCycles=$(if ($repeat) { 2 } else { 1 })
            Opens=@($trace -eq 'OPEN').Count; Closes=@($trace -eq 'CLOSE').Count
            CancelledStarts=@($trace -eq 'CANCEL').Count
            ReviewEvents=$issues.Count; LifecycleVerified=$ok; ReviewRequired=(!$ok)
        }
        if ($events -contains 'STABILITY_TEST') {
            $series = ($events -match '^(REGISTERED|SAMPLE_OK_\d+|STABILITY_30_MIN|SLASH_OK|BUTTON_OK|FARM_CLOSED|EXIT_OK)$') -join ' '
            $expectedSamples = (1..30 | ForEach-Object { "SAMPLE_OK_$_" }) -join ' '
            $ordered = $series -match "^REGISTERED $expectedSamples STABILITY_30_MIN(?: SLASH_OK BUTTON_OK)+ FARM_CLOSED EXIT_OK$"
            $failed = $events -match '^(SAMPLE_TIMEOUT|SOCKET_ERROR|DISCONNECTED|PROBE_ERROR|GATEWAY_TCP_FAILED)$'
            $times = @($lines -match 'INFO +Emily 2\.0 Foundation\] (EMILY \| Guild command registered|mode=gateway \| gateway_ready=True \| command_registered=True)$')
            $elapsed = 0
            $cadence = $times.Count -eq 31
            $previous = $null
            foreach ($entry in $times) {
                if ($entry -notmatch '^\[(\d\d:\d\d:\d\d) ') { $cadence = $false; break }
                $now = [timespan]::Parse($Matches[1])
                if ($null -ne $previous) {
                    $gap = ($now - $previous).TotalSeconds
                    if ($gap -lt 0) { $gap += 86400 }
                    if ($gap -lt 59 -or $gap -gt 81) { $cadence = $false }
                    $elapsed += $gap
                }
                $previous = $now
            }
            $stable = $gatewayTest -and $ok -and $ordered -and !$failed -and $cadence -and $elapsed -ge 1800 -and
                $events -contains 'GATEWAY_TCP_OK' -and @($lines -match 'SMAPI\] \$>emily_discord status$').Count -eq 30
            $result | Add-Member NoteProperty StabilitySamples @($events -match '^SAMPLE_OK_').Count
            $result | Add-Member NoteProperty ObservedSeconds $elapsed
            $result | Add-Member NoteProperty StabilityVerified $stable
            $result.ReviewRequired = !$stable
        }
        if ($PassThru) { $result } else { $result | Format-List }
        return
    }
    $disabled = [bool]($lines -match 'EMILY CONFIG \| mode=disabled \| token_present=False \| webhook_valid=False') -and
        !($lines -match 'EMILY \| Gateway |token_present=True|webhook_valid=True')
    $dbOK = [bool]($lines -match 'EMILY READY \| schema=11 \|')
    $issues = @($lines -match '^\[\d\d:\d\d:\d\d +(WARN|ERROR|ALERT) +|Context: loading save')
    $seconds = -1
    $titleAt = $null
    foreach ($line in $lines) {
        if ($line -match '^\[(\d\d:\d\d:\d\d) TRACE game\] setGameMode.*titleScreenGameMode') {
            $titleAt = [timespan]::Parse($Matches[1])
        } elseif ($line -match '^\[(\d\d:\d\d:\d\d) TRACE game\] setGameMode') {
            $titleAt = $null
        } elseif ($null -ne $titleAt -and $line -match '^\[(\d\d:\d\d:\d\d) TRACE game\] Disconnected: ClosedGame') {
            $seconds = ([timespan]::Parse($Matches[1]) - $titleAt).TotalSeconds
            if ($seconds -lt 0) { $seconds += 86400 }
        }
    }
    $clean = $events -contains 'EXIT_OK' -and [bool]($lines -match 'SMAPI\] Disposing\.\.\.')
    $ok = $modsOK -and $disabled -and $dbOK -and !$issues.Count -and $clean -and $seconds -ge 60
    $result = [pscustomobject]@{
        Session=$id; ExpectedModsLoaded=$modsOK; DiscordDisabled=$disabled; DatabaseReady=$dbOK
        ReviewEvents=$issues.Count; TitleSeconds=$seconds; ExitedCleanly=$clean
        MenuCompatibilityVerified=$ok; ReviewRequired=(!$ok)
    }
    if ($PassThru) { $result } else { $result | Format-List }
    return
}
$online = $false
$manual = $false
$returned = $false
$autoStop = 0
$manualStop = 0
$registrations = 0
$resume = 0
$delivered = 0
$dropped = $false
$recovery = 'idle'
$reidentified = 0
$confirmed = 0
$starts = 0
$timeline = foreach ($line in $lines) {
    if ($line -notmatch '^\[(\d\d:\d\d:\d\d) +(\w+) +(SMAPI|Emily 2\.0 Foundation)\] (.*)$') { continue }
    $time,$level,$source,$msg = $Matches[1],$Matches[2],$Matches[3],$Matches[4]
    if ($level -eq 'ERROR') { "$time ERROR"; continue }
    if ($source -eq 'SMAPI') {
        switch -Regex ($msg) {
            '^\$>emily_discord start$' {
                $starts++
                $recovery = 'idle'
                $manual = $returned = $online = $dropped = $false
                "$time START"
            }
            '^\$>emily_discord stop$' { $recovery = 'idle'; $manual = $true; "$time STOP_REQUEST" }
            '^Context: returning to title' { $recovery = 'idle'; $returned = $online; "$time TITLE" }
            '^Disposing\.\.\.$' { "$time DISPOSING" }
        }
        continue
    }
    # Only asynchronous transport reports can confirm a stop. A status query cannot.
    switch -Regex ($msg) {
        '^EMILY READY \| schema=11 \|' { if ($recovery9) { "$time DB" } }
        '^EMILY \| Farm session active$' { if ($recovery9) { "$time OPEN" } }
        '^EMILY \| Farm session closed$' { if ($recovery9) { "$time CLOSE" } }
        '^EMILY \| Guild command registered$' {
            $online = $true
            $registrations++
            "$time REGISTERED"
        }
        '^EMILY \| Bot test delivered$' { $delivered++; "$time DELIVERED" }
        '^EMILY \| Gateway disconnected$' {
            if (!$returned -and !$manual) { $confirmed = 0 }
            $dropped = $dropped -or $online
            $online = $false
            $recovery = 'idle'
            "$time DISCONNECTED"
        }
        '^EMILY \| Gateway socket opened$' {
            if ($dropped -and !$manual -and !$returned) { $recovery = 'socket' }
            "$time SOCKET_OPENED"
        }
        '^EMILY \| Gateway (resumed|ready)$' {
            $kind = $Matches[1].ToUpperInvariant()
            if ($recovery -eq 'socket' -and $dropped -and !$manual -and !$returned) {
                if ($kind -eq 'RESUMED') { $resume++ } else { $reidentified++ }
                $recovery = 'connected'
            }
            $dropped = $false
            if ($kind -eq 'RESUMED' -or $recovery -eq 'connected') { $online = $true }
            "$time $kind"
        }
        '^(EMILY \| )?mode=gateway \| gateway_ready=True \| command_registered=True$' {
            if ($recovery -eq 'connected') { $recovery = 'online'; "$time BACK_ONLINE" }
        }
        '^EMILY \| Slash acknowledged$' {
            if ($recovery -eq 'online') { $recovery = 'slash'; "$time SLASH_AFTER_RECOVERY" }
        }
        '^EMILY \| Button acknowledged$' {
            if ($recovery -eq 'slash') { $confirmed++; $recovery = 'complete'; "$time BUTTON_AFTER_RECOVERY" }
        }
        '^EMILY \| mode=stopped \| gateway_ready=False \| command_registered=False$' {
            if ($manual) { $manualStop++; "$time MANUAL_STOP" }
            elseif ($returned -and $online) { $autoStop++; "$time TITLE_STOP" }
            else { "$time STOP_UNCLASSIFIED" }
            $online = $manual = $returned = $dropped = $false
            $recovery = 'idle'
        }
        '^EMILY \| (Disconnect:|Discord error|Registration failed|Slash failed|Button failed)' { "$time ERROR" }
    }
}
if (!$PassThru) { $timeline }
$requests = @($events -eq 'TEST_REQUESTED').Count
$ack = @($events -eq 'DELIVERED').Count
if ($requests -gt 1 -or $ack -gt 1 -or $delivered -gt 1) { throw 'Multiple sends or requests' }
$hasError = [bool]($timeline -match ' ERROR$') -or $events -contains 'CHECK_CONSOLE'
$result = [pscustomobject]@{
    Session = $id
    ReviewRequired = $hasError
    StartRequests = $starts
    SocketOpenings = @($timeline -match ' SOCKET_OPENED$').Count
    GatewayDisconnects = @($timeline -match ' DISCONNECTED$').Count
    TcpFailureObserved = ($events -contains 'GATEWAY_TCP_FAILED')
    TcpProbeSucceeded = ($events -contains 'GATEWAY_TCP_OK')
    PublicSendRequests = $requests
    Isolated = ($events -contains 'ONE_MOD' -and $events -notcontains 'UNEXPECTED_MODS' -and [bool]($lines -match 'SMAPI\] Loaded 1 mods?:'))
    Registrations = $registrations
    SingleDeliveryConfirmed = ($requests -eq 1 -and $ack -eq 1 -and $delivered -eq 1)
    Slash = @($events -eq 'SLASH_OK').Count
    Button = @($events -eq 'BUTTON_OK').Count
    ManualStops = $manualStop
    TitleStops = $autoStop
    NetworkResumes = $resume
    NewSessionsAfterDrop = $reidentified
    AutomaticRecoveryVerified = (!$hasError -and $confirmed -gt 0 -and $starts -eq 1 -and $events -contains 'RECONNECT_TEST' -and $requests -eq 0 -and $delivered -eq 0 -and $ack -eq 0)
    ExitedCleanly = ($events -contains 'EXIT_OK' -and [bool]($timeline -match ' DISPOSING$'))
}
if ($recovery9) {
    $runs = @($events -match '^ALPHA4_RUN')
    $flow = ($timeline -replace '^\d\d:\d\d:\d\d ', '') -join ' '
    $recoveryPattern = '^DB OPEN START SOCKET_OPENED READY REGISTERED DISCONNECTED(?: DISCONNECTED)* SOCKET_OPENED (RESUMED|READY) BACK_ONLINE SLASH_AFTER_RECOVERY BUTTON_AFTER_RECOVERY'
    $ordered = $flow -match ($recoveryPattern + '( |$)')
    $titleEnd = $flow -match ($recoveryPattern + ' TITLE TITLE_STOP CLOSE DISPOSING( STOP_UNCLASSIFIED)?$')
    $disposeEnd = $flow -match ($recoveryPattern + ' DISPOSING STOP_UNCLASSIFIED CLOSE( STOP_UNCLASSIFIED)?$')
    $valid = $result.AutomaticRecoveryVerified -and $ordered -and $result.Isolated -and $result.ExitedCleanly -and
        $runs.Count -eq 1 -and $runs[0] -match '^ALPHA4_RUN FT09-[a-f0-9]{32}$' -and
        @($lines -match 'INFO +SMAPI\] Loaded \d+ mods?:').Count -eq 1 -and
        @($lines -match 'INFO +SMAPI\] +Emily 2\.0 Foundation 2\.0\.0-alpha\.4 ').Count -eq 1 -and
        [bool]($lines -match 'EMILY CONFIG \| mode=gateway \| token_present=True \| webhook_valid=False') -and
        !($lines -match 'Context: loading save|Context: saving|Saving the game|\$>emily_discord (stop|test)| ERROR | ALERT ') -and
        !($events -match '^(STOP_REQUESTED|CHECK_EXIT|HOST_REQUIRED|THREE_MODS|AUDIT_INCOMPLETE)$')
    foreach ($marker in 'GATEWAY_API_HTTP_200','ONE_MOD','CONNECT_REQUESTED','EXIT_OK','RECONNECT_TEST') {
        if (@($events -eq $marker).Count -ne 1) { $valid = $false }
    }
    # Network recovery and the required return to title are separate observations.
    $result.AutomaticRecoveryVerified = $valid
    $result | Add-Member NoteProperty StoppedDuringDisposal ($valid -and $disposeEnd)
    $result | Add-Member NoteProperty GatewayStoppedAtTitle ($valid -and $titleEnd)
    $result | Add-Member NoteProperty FT09RecoveryVerified ($valid -and $titleEnd)
    $result.ReviewRequired = !$result.FT09RecoveryVerified
}
if ($events -contains 'STABILITY_TEST') {
    $samples = @($events -match '^SAMPLE_OK_')
    $expected = 1..30 | ForEach-Object { "SAMPLE_OK_$_" }
    $sequence = ($events -match '^(REGISTERED|SAMPLE_OK_\d+|STABILITY_30_MIN|SLASH_OK|BUTTON_OK|STOP_COMPLETED|EXIT_OK)$') -join ' '
    $prefix = "REGISTERED $($expected -join ' ') STABILITY_30_MIN SLASH_OK BUTTON_OK"
    $complete = $sequence -eq "$prefix STOP_COMPLETED EXIT_OK"
    $direct = $sequence -eq "$prefix EXIT_OK"
    $bad = $events -match '^(SAMPLE_TIMEOUT|SOCKET_ERROR|DISCONNECTED|STOP_REQUESTED|PROBE_ERROR|GATEWAY_TCP_FAILED)$'
    $healthy = (!$bad -and !$hasError -and $result.Isolated -and $result.ExitedCleanly -and
        $starts -eq 1 -and $result.SocketOpenings -eq 1 -and $result.GatewayDisconnects -eq 0 -and
        $result.TcpProbeSucceeded -and $registrations -eq 1 -and
        $requests -eq 0 -and $ack -eq 0 -and $delivered -eq 0)
    $verified = $healthy -and $complete -and $autoStop -eq 1
    $result | Add-Member NoteProperty StabilityWindowPassed ($healthy -and ($complete -or $direct))
    $result | Add-Member NoteProperty TitleStopConfirmed ($autoStop -eq 1)
    $result | Add-Member NoteProperty StabilitySamples $samples.Count
    $result | Add-Member NoteProperty StabilityVerified $verified
    $result.ReviewRequired = !$verified
}
if ($PassThru) { $result } else { $result | Format-List }
