[CmdletBinding()]
param(
    [Parameter(Mandatory,ParameterSetName='Legacy')][string]$GamePath,
    [Parameter(Mandatory,ParameterSetName='Rehearsal')][ValidatePattern('^[a-f0-9]{32}$')][string]$RehearsalId
)
$ErrorActionPreference = 'Stop'
$targetVersion = '2.0.0-alpha.2'
$package = Join-Path $PSScriptRoot 'build\FT04-check'
if ($PSCmdlet.ParameterSetName -eq 'Rehearsal') {
    $build = Join-Path $PSScriptRoot 'build'
    $run = Join-Path $build "FT09-$RehearsalId"
    $GamePath = Join-Path $run 'game'
    $package = Join-Path $run 'package'
    $targetVersion = '2.0.0-alpha.4'
}
$game = (Resolve-Path -LiteralPath $GamePath).ProviderPath
$mods = Join-Path $game 'Mods'
$dest = Join-Path $mods 'EmilyFoundation'
function Get-EmilyDigest([string]$file) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $stream = [IO.File]::OpenRead($file)
        try { return [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','') }
        finally { $stream.Dispose() }
    } finally { $sha.Dispose() }
}
$data = Join-Path $dest 'foundation-data'
function Assert-EmilyIdle {
    if (Get-Process -Name StardewModdingAPI,'Stardew Valley',Emily.Cli -ErrorAction SilentlyContinue) {
        throw 'Close the game, SMAPI and Emily CLI before updating.'
    }
}
function Assert-EmilyDirectory([string]$path) {
    $item = Get-Item -LiteralPath $path -Force
    if (!$item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Expected a regular directory: $path"
    }
}
function Get-EmilyInventory([string]$root) {
    Assert-EmilyDirectory $root
    foreach ($item in Get-ChildItem -LiteralPath $root -Recurse -Force) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Linked files are not supported.' }
        if (!$item.PSIsContainer) {
            $relative = $item.FullName.Substring($root.Length + 1)
            $hash = Get-EmilyDigest $item.FullName
            if (!$hash) { throw "Cannot hash $relative" }
            "$relative|$hash"
        }
    }
}
function Assert-EmilyMatch($expected, $actual) {
    if (!$expected -or !$actual -or (Compare-Object $expected $actual)) { throw 'Inventory or SHA256 mismatch.' }
}
function Assert-EmilyPackage([string]$root, [string]$version) {
    $manifest = Get-Content -LiteralPath (Join-Path $root 'manifest.json') -Raw | ConvertFrom-Json
    if ($manifest.UniqueID -cne 'Xavees.EmilyFoundation' -or $manifest.EntryDll -cne 'Emily.Mod.dll' -or
        $manifest.Version -cne $version) { throw 'Unexpected mod or version.' }
    foreach ($name in 'Emily.Mod.dll','Emily.Application.dll','Emily.Domain.dll','Emily.Infrastructure.dll','DSharpPlus.dll','e_sqlite3.dll') {
        if ((Get-Item -LiteralPath (Join-Path $root $name)).Length -le 0) { throw "Missing dependency: $name" }
    }
    $ledger = @(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'database\checksums.sha256'))
    $files = @(Get-ChildItem -LiteralPath (Join-Path $root 'migrations') -File -Filter '*.sql')
    if ($ledger.Count -ne 11 -or $files.Count -ne 11) { throw 'Expected 11 migrations.' }
    foreach ($line in $ledger) {
        if ($line -notmatch '^([a-f0-9]{64})  (V[0-9]{3}_\w+\.sql)$') { throw 'Invalid migration ledger.' }
        $hash = $Matches[1]
        $file = Join-Path $root "migrations\$($Matches[2])"
        if ((Get-EmilyDigest $file) -ne $hash) { throw 'Migration drift.' }
    }
}
if ($RehearsalId) {
    Assert-EmilyDirectory $build
    Assert-EmilyDirectory $run
} else { Assert-EmilyIdle }
foreach ($folder in $game,$mods,$dest,$data,$package) { Assert-EmilyDirectory $folder }
if (Test-Path -LiteralPath (Join-Path $mods 'YuzuruFoundation')) { throw 'Conflicting legacy Foundation.' }
$original = @(Get-EmilyInventory $dest)
$new = @(Get-EmilyInventory $package)
Assert-EmilyPackage $dest '2.0.0-alpha.2'
Assert-EmilyPackage $package $targetVersion
if ($new -match '(^|\\)(config\.json|[^\\]+\.db(?:-wal|-shm|-journal)?)\|' -or $new -match '^(foundation-data\\|Stardew.*\.dll\||config\.json\|)' -or
    (Test-Path -LiteralPath (Join-Path $package 'foundation-data'))) { throw 'Package contains local data or game files.' }
$db = Join-Path $data 'emily.db'
if ((Get-Item -LiteralPath $db).Length -le 0 -or !(Test-Path -LiteralPath (Join-Path $data 'config.json'))) {
    throw 'Missing Foundation data.'
}
foreach ($suffix in '-wal','-journal','-shm') {
    if (Test-Path -LiteralPath ($db+$suffix)) { throw 'SQLite sidecar present. Check database shutdown first.' }
}
$probe = [IO.File]::Open($db,'Open','Read','None')
$probe.Dispose()
$expected = $new + @($original -match '^foundation-data\\')
$work = Join-Path $game ('Emily-update-' + [guid]::NewGuid().ToString('N'))
$stage = Join-Path $work 'stage'
$backup = Join-Path $work 'previous'
$failed = Join-Path $work 'failed'
[void](New-Item -ItemType Directory -Path $work)
Copy-Item -LiteralPath $package -Destination $stage -Force -Recurse
Copy-Item -LiteralPath $data -Destination (Join-Path $stage 'foundation-data') -Force -Recurse
Assert-EmilyMatch $expected @(Get-EmilyInventory $stage)
Assert-EmilyMatch $original @(Get-EmilyInventory $dest)
$original | Set-Content -LiteralPath (Join-Path $work 'previous.sha256') -Encoding UTF8
if (!$RehearsalId) { Assert-EmilyIdle }
# Both renames remain on the same volume. Keep the complete old folder outside Mods.
[IO.Directory]::Move($dest,$backup)
$installed = $false
try {
    Assert-EmilyMatch $original @(Get-EmilyInventory $backup)
    [IO.Directory]::Move($stage,$dest)
    $installed = $true
    Assert-EmilyMatch $expected @(Get-EmilyInventory $dest)
    Assert-EmilyPackage $dest $targetVersion
} catch {
    if ($installed) { [IO.Directory]::Move($dest,$failed) }
    [IO.Directory]::Move($backup,$dest)
    Assert-EmilyMatch $original @(Get-EmilyInventory $dest)
    throw
}
Write-Output $backup
