# Puts the Android update from dist into Google Drive, where the phone gets it.
# release.ps1 runs this when tool\drive.json exists:
#   { "folder": "G:\\My Drive\\...", "list": "<file id>", "apk": "<file id>" }
# Both files are shared by link. They are overwritten and never replaced, since
# a new file would get a new id.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$dist = Join-Path $root 'dist'
$drive = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'drive.json')) | ConvertFrom-Json
$apk = Join-Path $drive.folder 'audiobooks-android.apk'
$listFile = Join-Path $drive.folder 'latest.json'
foreach ($f in $apk, $listFile) { if (-not (Test-Path $f)) { throw "$f is missing. Is Google Drive running?" } }

[Net.ServicePointManager]::SecurityProtocol = 'Tls12'
function Get-Url($id) { "https://drive.usercontent.google.com/download?id=$id&export=download&confirm=t" }

# Asks without any sign-in, as the phone does.
function Test-Shared($id, $name) {
    $type = ''
    try {
        $request = [Net.WebRequest]::Create((Get-Url $id))
        $request.Timeout = 20000
        $type = $request.GetResponse().ContentType
        $request.Abort()
    } catch { }
    if (-not $type -or $type -like 'text/html*') {
        throw "$name is not shared by link in Google Drive. Share it, then run tool\publish-drive.ps1."
    }
}

$entry = ([IO.File]::ReadAllText((Join-Path $dist 'latest.json')) | ConvertFrom-Json).android
Test-Shared $drive.list 'latest.json'
Test-Shared $drive.apk 'audiobooks-android.apk'
[IO.File]::Copy((Join-Path $dist $entry.file), $apk, $true)

# The list goes last, once Drive hands out the new file.
$url = Get-Url $drive.apk
$until = (Get-Date).AddMinutes(15)
while ($true) {
    $size = -1
    try {
        $request = [Net.WebRequest]::Create($url)
        $request.Timeout = 20000
        $response = $request.GetResponse()
        $size = $response.ContentLength
        $request.Abort()
    } catch { }
    if ($size -eq $entry.size) { break }
    if ((Get-Date) -gt $until) { throw 'Google Drive does not have the new file yet. Run tool\publish-drive.ps1 again later.' }
    Start-Sleep 5
}
$entry | Add-Member driveId $drive.apk
$json = [ordered]@{ android = $entry } | ConvertTo-Json -Depth 5
[IO.File]::WriteAllText($listFile, $json, (New-Object Text.UTF8Encoding $false))
"Version $($entry.version) (build $($entry.build)) is in Google Drive"
