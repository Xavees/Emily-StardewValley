param([string]$GamePath='C:\Program Files (x86)\Steam\steamapps\common\Stardew Valley')
$ErrorActionPreference='Stop'
$project=Join-Path $PSScriptRoot 'src\Emily.Mod\Emily.Mod.csproj'
$out=Join-Path $PSScriptRoot 'build\EmilyFoundation'
if(!(Test-Path (Join-Path $GamePath 'StardewModdingAPI.dll'))){throw 'SMAPI not found'}
if(Test-Path $out){Remove-Item $out -Recurse -Force}
dotnet build $project -c Release -r win-x64 --self-contained false "-p:GamePath=$GamePath" -o $out
if($LASTEXITCODE -ne 0){throw 'Build failed'}
$native=Get-ChildItem $out -Recurse -Filter e_sqlite3.dll | Select-Object -First 1
if(!$native){throw 'Native SQLite missing'}
$target=Join-Path $out 'e_sqlite3.dll'
if($native.FullName -ne $target){Copy-Item $native.FullName $target -Force}
if(!(Test-Path (Join-Path $out 'Emily.Mod.dll'))){throw 'Mod DLL missing'}
Write-Host "Build: $out"
