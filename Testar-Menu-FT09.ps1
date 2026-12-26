param([Parameter(Mandatory)][ValidatePattern('^FT09-[a-f0-9]{32}$')][string]$Run)
$ErrorActionPreference='Stop'
$game='C:\Program Files (x86)\Steam\steamapps\common\Stardew Valley'
if (Get-Process -Name StardewModdingAPI,'Stardew Valley',Emily.Cli -ErrorAction SilentlyContinue) {throw 'Feche o jogo e a CLI.'}
$root=Join-Path $PSScriptRoot "build\$Run"
$r=Get-Content -LiteralPath "$root\report.json" -Raw | ConvertFrom-Json
if ($r.run -ne $Run -or $r.status -ne 'PASS' -or $r.steps.Upgrade.status -ne 'PASS') {throw 'Rodada sem aprovacao'}
$src="$root\game\Mods\EmilyFoundation"
$session=Join-Path $root ('Menu-'+[guid]::NewGuid().ToString('N'))
$mods="$session\Mods"
[void](New-Item -ItemType Directory -Path $mods)
Copy-Item -LiteralPath $src -Destination $mods -Recurse
$mod="$mods\EmilyFoundation"
function Get-MenuDigest($path) {
    $sha=[Security.Cryptography.SHA256]::Create()
    try {return [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($path))).Replace('-','')}
    finally {$sha.Dispose()}
}
$files=@($r.steps.Package.sha256.PSObject.Properties)
if ($files.Count -ne 16 -or @(Get-ChildItem $mod -Filter '*.dll' -Recurse).Count -ne 15) {throw 'Inventario inesperado'}
foreach ($f in $files) {
    if ((Get-MenuDigest "$mod\$($f.Name)") -ne $f.Value) {throw 'Pacote divergente'}
}
$backup=@(Get-ChildItem "$root\game\Emily-update-*\previous\foundation-data" -Directory)
if ($backup.Count -ne 1) {throw 'Backup ausente'}
foreach ($name in 'emily.db','config.json') {
    if ((Get-MenuDigest "$mod\foundation-data\$name") -ne (Get-MenuDigest "$($backup[0].FullName)\$name")) {throw 'Dados divergentes'}
}
if ((Get-Content "$mod\foundation-data\config.json" -Raw | ConvertFrom-Json).communicationMode -ne 'disabled') {throw 'Discord ativo'}
$info=[Diagnostics.ProcessStartInfo]::new()
$info.FileName="$game\StardewModdingAPI.exe"
$info.WorkingDirectory=$game
$info.Arguments='--mods-path "'+$mods+'"'
$info.UseShellExecute=$false
foreach ($key in @($info.EnvironmentVariables.Keys)) {if ($key -like 'EMILY_*') {$info.EnvironmentVariables.Remove($key)}}
Write-Host 'FT09 - Somente menu. Apos EMILY READY digite emily_diagnostics duas vezes. Use Sair no jogo.'
$child=[Diagnostics.Process]::Start($info)
"START $Run" | Set-Content "$session\events.txt"
$child.WaitForExit()
"EXIT $($child.ExitCode)" | Add-Content "$session\events.txt"
Write-Host "FT09 encerrado. Codigo $($child.ExitCode)"
