param([string]$GamePath='C:\Program Files (x86)\Steam\steamapps\common\Stardew Valley')
$ErrorActionPreference='Stop'
if(Get-Process -Name StardewModdingAPI,'Stardew Valley' -ErrorAction SilentlyContinue){throw 'Close Stardew Valley and SMAPI first'}
$mods=Join-Path $GamePath 'Mods'
$old=Join-Path $mods 'YuzuruFoundation'
$dest=Join-Path $mods 'EmilyFoundation'
$build=Join-Path $PSScriptRoot 'build\EmilyFoundation'
if(!(Test-Path (Join-Path $build 'Emily.Mod.dll'))){throw 'Build Emily first'}
if(Test-Path $dest){throw 'EmilyFoundation already exists; refusing to overwrite'}
$backup=Join-Path $GamePath ('Emily-upgrade-backup-'+[guid]::NewGuid().ToString('N'))
$stage=Join-Path $GamePath ('Emily-upgrade-stage-'+[guid]::NewGuid().ToString('N'))
Copy-Item $build $stage -Recurse
try {
    $data=Join-Path $old 'foundation-data'
    if(Test-Path $old){
        Copy-Item $old $backup -Recurse
        if(Test-Path $data){
            $newData=Join-Path $stage 'foundation-data'
            Copy-Item $data $newData -Recurse
            foreach($suffix in @('','-wal','-journal')){
                $source=Join-Path $newData ('yuzuru.db'+$suffix)
                $target=Join-Path $newData ('emily.db'+$suffix)
                if(Test-Path $source){if(Test-Path $target){throw 'Conflicting database names'}; Move-Item $source $target}
            }
            # SHM is a transient WAL index; SQLite regenerates it from WAL.
            $shm=Join-Path $newData 'yuzuru.db-shm'
            if(Test-Path $shm){Remove-Item $shm -Force}
        }
    }
    Move-Item $stage $dest
    if(Test-Path $old){Move-Item $old (Join-Path $backup 'original-installed-folder')}
    Write-Host "Installed: $dest"
    if(Test-Path $backup){Write-Host "Backup: $backup"}
} catch {
    Write-Warning 'Installation interrupted. Keep the old backup and do not start both foundations.'
    throw
}
