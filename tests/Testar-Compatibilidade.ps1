$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
# A hosted checkout may be on another drive. Keep the tilde fixture under the profile.
$fixtureRoot = if ($root.StartsWith("$HOME\",[StringComparison]::OrdinalIgnoreCase)) {
    Join-Path $root 'build\Audit-Menu'
} else { Join-Path $HOME '.emily-tests\Audit-Menu' }
$dir = Join-Path $fixtureRoot ('FarmTest-' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $dir -Force)
$log = Join-Path $dir 'fixture.txt'
@('COMPATIBILITY_TEST','EXIT_OK') | Set-Content "$dir\events.txt"
$full = Join-Path $dir 'Mods'
if (!$full.StartsWith("$HOME\",[StringComparison]::OrdinalIgnoreCase)) { throw 'Run under user profile for tilde test' }
$short = '~' + $full.Substring($HOME.Length)
$menu = @(
    '[12:00:00 INFO  SMAPI] Loaded 3 mods:',
    '[12:00:00 INFO  SMAPI]    Console Commands 4.5.2',
    '[12:00:00 INFO  SMAPI]    Generic Mod Config Menu 1.16.0',
    '[12:00:00 INFO  SMAPI]    Emily 2.0 Foundation 2.0.0-alpha.2',
    '[12:00:00 INFO  Emily 2.0 Foundation] EMILY CONFIG | mode=disabled | token_present=False | webhook_valid=False',
    '[12:00:01 INFO  Emily 2.0 Foundation] EMILY READY | schema=11 |',
    '[12:00:02 TRACE game] setGameMode titleScreenGameMode',
    '[12:01:02 TRACE game] Disconnected: ClosedGame',
    '[12:01:03 TRACE SMAPI] Disposing...'
)
function Test-EmilyMenu([string]$name,[string]$path,[array]$lines,[bool]$expected) {
    (@("[12:00:00 INFO  SMAPI] Mods go here: $path") + $lines) | Set-Content $log
    $audit = & "$root\Validar-Fazenda.ps1" -SessionPath $dir -SmapiLog $log -PassThru
    if ($audit.MenuCompatibilityVerified -ne $expected) { throw $name }
    "PASS $name"
}
Test-EmilyMenu 'absolute path' $full $menu $true
Test-EmilyMenu 'profile abbreviation' $short $menu $true
Test-EmilyMenu 'short stay' $short ($menu -replace '12:01:02','12:01:01') $false
Test-EmilyMenu 'unexpected mod' $short ($menu -replace 'Console Commands','Other') $false
Test-EmilyMenu 'credentials present' $short ($menu -replace 'token_present=False','token_present=True') $false
Test-EmilyMenu 'warning' $short ($menu + '[12:00:12 WARN  SMAPI] warning') $false
Test-EmilyMenu 'save load' $short ($menu + '[12:00:12 TRACE SMAPI] Context: loading save') $false
try {
    Test-EmilyMenu 'wrong directory' ('~\other\' + (Split-Path $dir -Leaf) + '\Mods') $menu $false
    throw 'Unexpected path accepted'
} catch {
    if ($_.Exception.Message -ne 'SMAPI log belongs to another session') { throw }
    'PASS wrong directory rejected'
}
