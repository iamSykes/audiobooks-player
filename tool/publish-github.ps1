# Puts the newest Windows and Android apps from dist on GitHub, where the
# installed apps get them. release.ps1 runs this at the end. The place is in
# tool\github.json: { "repo": "owner/name" }
# Only the apps and the list go there, never the code.
$ErrorActionPreference = 'Stop'
$dist = Join-Path (Split-Path $PSScriptRoot -Parent) 'dist'
$repo = ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'github.json')) | ConvertFrom-Json).repo
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { $env:Path += ';C:\Program Files\GitHub CLI' }
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'GitHub CLI is not installed.' }

$apps = [IO.File]::ReadAllText((Join-Path $dist 'latest.json')) | ConvertFrom-Json
$version = $apps.windows.version # Every release has a new Windows app.
$tag = "v$version"
$temp = Join-Path $env:TEMP "audiobooks-publish-$($apps.windows.build)"
New-Item -ItemType Directory -Force $temp | Out-Null
try {
    # Both apps are in every release, even one that did not change, because the
    # installed apps only look at the newest release.
    $files = @()
    $notes = @()
    foreach ($app in $apps.PSObject.Properties) {
        $entry = $app.Value
        # GitHub changes some characters in names, so each gets a plain one.
        $plain = "audiobooks-$($app.Name)$([IO.Path]::GetExtension($entry.file))"
        [IO.File]::Copy((Join-Path $dist $entry.file), (Join-Path $temp $plain), $true)
        $entry.file = $plain
        $files += Join-Path $temp $plain
        $notes += "$($app.Name): version $($entry.version) (build $($entry.build))"
    }
    $list = Join-Path $temp 'latest.json'
    [IO.File]::WriteAllText($list, ($apps | ConvertTo-Json -Depth 5), (New-Object Text.UTF8Encoding $false))
    $files += $list

    # Not visible until every file is there.
    & gh release create $tag @files --repo $repo --draft --title "Audiobooks $version" --notes ($notes -join "`n")
    if ($LASTEXITCODE -ne 0) { throw 'GitHub did not take the files. Run tool\publish-github.ps1 again later.' }
    & gh release edit $tag --repo $repo --draft=false --latest
    if ($LASTEXITCODE -ne 0) { throw "The release $tag is still a draft on GitHub." }
}
finally { Remove-Item $temp -Recurse -Force }
"Version $version is on GitHub"
