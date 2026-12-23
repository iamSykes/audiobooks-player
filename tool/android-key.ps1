# Makes the key that every Android version is signed with. Run once.
#
# Android only accepts an update signed with the same key as the installed app.
# Without the key, the app would have to be removed and installed again, so keep
# a copy of the whole folder somewhere safe. It never belongs in git.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$folder = Join-Path $env:USERPROFILE 'audiobooks-signing'
$store = Join-Path $folder 'audiobooks.jks'
$saved = Join-Path $folder 'key.properties'
$used = Join-Path $root 'android\key.properties'

if (Test-Path $store) {
    # A new computer or a fresh copy of the project: only connect it again.
    if (-not (Test-Path $saved)) { throw "The key is there, but not its password file: $saved" }
    if (-not (Test-Path $used)) { Copy-Item $saved $used }
    "The key already exists in $folder"
    return
}
if ((Test-Path $saved) -or (Test-Path $used)) { throw 'There is a key.properties without its key. Restore the key from your copy.' }

$keytool = 'C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe'
$bytes = New-Object byte[] 24
$random = [Security.Cryptography.RandomNumberGenerator]::Create()
$random.GetBytes($bytes)
$random.Dispose()
$password = -join ($bytes | ForEach-Object { $_.ToString('x2') })

New-Item -ItemType Directory -Force $folder | Out-Null
$env:AUDIOBOOKS_KEY = $password
try {
    # From the environment, so the password is not in the list of processes.
    & $keytool -genkeypair -keystore $store -storetype PKCS12 -alias audiobooks -keyalg RSA -keysize 4096 -validity 36500 -dname 'CN=Audiobooks' -storepass:env AUDIOBOOKS_KEY
    if ($LASTEXITCODE -ne 0) { throw 'The key could not be made.' }
}
finally { Remove-Item Env:AUDIOBOOKS_KEY }

$lines = "storeFile=$($store -replace '\\', '/')`npassword=$password`nalias=audiobooks`n"
[IO.File]::WriteAllText($saved, $lines, (New-Object Text.UTF8Encoding $false))
Copy-Item $saved $used
"The key is in $folder. Keep a copy of that folder somewhere safe."
