# Installs the version in the dist folder for the current Windows user, with a
# Start menu shortcut. Needed once: after that, the app updates itself.
$ErrorActionPreference = 'Stop'
$dist = Join-Path (Split-Path $PSScriptRoot -Parent) 'dist'
$target = Join-Path $env:LOCALAPPDATA 'Programs\Audiobooks'

if (Test-Path $target) {
    "Audiobooks is already installed in $target"
    'To update it, open Settings in the app and choose Check for updates.'
    return
}
$entry = ([IO.File]::ReadAllText((Join-Path $dist 'latest.json')) | ConvertFrom-Json).windows
$zip = Join-Path $dist $entry.file
if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $entry.sha256) { throw 'The file in dist is damaged. Run release.ps1 again.' }

New-Item -ItemType Directory -Force $target | Out-Null
& "$env:SystemRoot\System32\tar.exe" -xf $zip -C $target
if ($LASTEXITCODE -ne 0) { Remove-Item $target -Recurse -Force; throw 'The app could not be unpacked.' }
[IO.File]::WriteAllText((Join-Path $target 'update-source.txt'), 'installed', (New-Object Text.UTF8Encoding $false))

$shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Programs')) 'Audiobooks.lnk'))
$shortcut.TargetPath = Join-Path $target 'audiobooks.exe'
$shortcut.Save()
"Installed version $($entry.version) (build $($entry.build)) in $target"
