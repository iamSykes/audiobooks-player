# Puts the Android update from dist on GitHub, where the phone gets it.
# release.ps1 runs this when tool\github.json exists: { "repo": "owner/name" }
# Only the app and the list go there, never the code.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$dist = Join-Path $root 'dist'
$repo = ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'github.json')) | ConvertFrom-Json).repo
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { $env:Path += ';C:\Program Files\GitHub CLI' }
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'GitHub CLI is not installed.' }

$entry = ([IO.File]::ReadAllText((Join-Path $dist 'latest.json')) | ConvertFrom-Json).android
$tag = "v$($entry.version)"
$temp = Join-Path $env:TEMP "audiobooks-publish-$($entry.build)"
New-Item -ItemType Directory -Force $temp | Out-Null
try {
    # GitHub changes some characters in names, so it gets a plain one.
    $apk = Join-Path $temp 'audiobooks-android.apk'
    [IO.File]::Copy((Join-Path $dist $entry.file), $apk, $true)
    $entry.file = 'audiobooks-android.apk'
    $list = Join-Path $temp 'latest.json'
    $json = [ordered]@{ android = $entry } | ConvertTo-Json -Depth 5
    [IO.File]::WriteAllText($list, $json, (New-Object Text.UTF8Encoding $false))

    # Not visible until both files are there.
    & gh release create $tag $apk $list --repo $repo --draft --title "Audiobooks $($entry.version)" --notes "Android app, version $($entry.version) (build $($entry.build))."
    if ($LASTEXITCODE -ne 0) { throw 'GitHub did not take the files. Run tool\publish-github.ps1 again later.' }
    & gh release edit $tag --repo $repo --draft=false --latest
    if ($LASTEXITCODE -ne 0) { throw "The release $tag is still a draft on GitHub." }
}
finally { Remove-Item $temp -Recurse -Force }
"Version $($entry.version) (build $($entry.build)) is on GitHub"
