# Builds a new version into the dist folder, where the installed apps find it.
#   .\tool\release.ps1            Windows
#   .\tool\release.ps1 -Android   Windows and Android (needs the Android SDK)
param([switch]$Android)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$dist = Join-Path $root 'dist'
$utf8 = New-Object Text.UTF8Encoding $false

$flutter = Join-Path $env:USERPROFILE 'develop\flutter\bin\flutter.bat'
if (-not (Test-Path $flutter)) { $flutter = 'flutter' }
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { $env:Path += ';C:\Program Files\Git\cmd' }

$pubspec = Join-Path $root 'pubspec.yaml'
$text = [IO.File]::ReadAllText($pubspec)
if ($text -notmatch '(?m)^version: (\d+\.\d+)\.(\d+)\+(\d+)') { throw 'No version line in pubspec.yaml' }
# Every release gets a new version as well: 0.1.0 becomes 0.1.1.
$name = "$($Matches[1]).$([int]$Matches[2] + 1)"
$build = [int]$Matches[3] + 1
$flags = @('--release', "--build-name=$name", "--build-number=$build", "--dart-define=APP_VERSION=$name", "--dart-define=APP_BUILD=$build")

$gitHubFile = Join-Path $PSScriptRoot 'github.json'
if (Test-Path $gitHubFile) {
    # So that the Android app knows where updates are without being told.
    $repo = ([IO.File]::ReadAllText($gitHubFile) | ConvertFrom-Json).repo
    $flags += "--dart-define=UPDATE_SOURCE=https://github.com/$repo/releases/latest/download"
}

function Get-Entry($file) {
    [ordered]@{
        version = $name
        build   = $build
        file    = Split-Path $file -Leaf
        sha256  = (Get-FileHash $file -Algorithm SHA256).Hash.ToLower()
        size    = (Get-Item $file).Length
    }
}

if ($Android -and -not (Test-Path (Join-Path $root 'android\key.properties'))) {
    throw 'The Android key is missing. Run tool\android-key.ps1 first.'
}

New-Item -ItemType Directory -Force $dist | Out-Null
$listFile = Join-Path $dist 'latest.json'
$list = [ordered]@{}
if (Test-Path $listFile) {
    $before = [IO.File]::ReadAllText($listFile) | ConvertFrom-Json
    foreach ($p in $before.PSObject.Properties) { $list[$p.Name] = $p.Value }
}

Push-Location $root
try {
    & $flutter build windows @flags
    if ($LASTEXITCODE -ne 0) { throw 'The Windows build failed.' }
    $zip = Join-Path $dist "audiobooks-windows-$name+$build.zip"
    & "$env:SystemRoot\System32\tar.exe" -a -cf $zip -C (Join-Path $root 'build\windows\x64\runner\Release') .
    if ($LASTEXITCODE -ne 0) { throw 'The Windows build could not be packed.' }
    $list['windows'] = Get-Entry $zip

    if ($Android) {
        & $flutter build apk @flags
        if ($LASTEXITCODE -ne 0) { throw 'The Android build failed.' }
        $apk = Join-Path $dist "audiobooks-android-$name+$build.apk"
        Copy-Item (Join-Path $root 'build\app\outputs\flutter-apk\app-release.apk') $apk -Force
        $list['android'] = Get-Entry $apk
    }
}
finally { Pop-Location }

# The list goes last, so an app never sees a version that is not all there.
[IO.File]::WriteAllText("$listFile.tmp", ($list | ConvertTo-Json -Depth 5), $utf8)
Move-Item "$listFile.tmp" $listFile -Force
[IO.File]::WriteAllText($pubspec, ($text -replace '(?m)^version: .*?(\r?)$', "version: $name+$build`$1"), $utf8)

$keep = @($list.Values | ForEach-Object { $_.file })
Get-ChildItem $dist -File | Where-Object { $_.Name -match '^audiobooks-(windows|android)-.*\.(zip|apk)$' -and $keep -notcontains $_.Name } | Remove-Item
"Version $name (build $build) is ready in $dist"
if ($Android -and (Test-Path $gitHubFile)) { & (Join-Path $PSScriptRoot 'publish-github.ps1') }
