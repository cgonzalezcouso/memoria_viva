# Genera el keystore de release (PKCS12) y android/key.properties sin BOM.
# Uso (desde la raíz del repo):
#   powershell -ExecutionPolicy Bypass -File tooling/create_release_keystore.ps1

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$keystoreDir = Join-Path $root 'android\keystore'
$keystorePath = Join-Path $keystoreDir 'memoria_viva-release.p12'
$keyPropertiesPath = Join-Path $root 'android\key.properties'
$alias = 'memoria_viva'

if (-not (Get-Command keytool -ErrorAction SilentlyContinue)) {
    Write-Error 'No se encontró keytool. Instala un JDK y añade su bin al PATH.'
}

New-Item -ItemType Directory -Force -Path $keystoreDir | Out-Null

if (Test-Path $keystorePath) {
    Write-Host "Ya existe: $keystorePath"
    Write-Host 'No se sobrescribe. Borra el archivo solo si sabes lo que haces.'
    exit 1
}

$storePassword = Read-Host 'Password del keystore (mín. 8 caracteres)' -AsSecureString
$keyPassword = Read-Host 'Password de la clave (Enter = misma que el keystore)' -AsSecureString

function Convert-SecureToPlain([SecureString]$value) {
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($value)
    try {
        return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
}

$storePlain = Convert-SecureToPlain $storePassword
$keyPlain = Convert-SecureToPlain $keyPassword
if ([string]::IsNullOrWhiteSpace($keyPlain)) {
    $keyPlain = $storePlain
}

if ($storePlain.Length -lt 8) {
    Write-Error 'El password del keystore debe tener al menos 8 caracteres.'
}

Write-Host 'Generando keystore PKCS12 (válido 25 años)...'
& keytool -genkeypair `
    -v `
    -storetype PKCS12 `
    -keystore $keystorePath `
    -alias $alias `
    -keyalg RSA `
    -keysize 2048 `
    -validity 9125 `
    -storepass $storePlain `
    -keypass $keyPlain `
    -dname 'CN=Memoria Viva, OU=Mobile, O=Cristian Gonzalez Couso, L=Spain, C=ES'

$relativeStore = '../keystore/memoria_viva-release.p12'
$lines = @(
    "storePassword=$storePlain"
    "keyPassword=$keyPlain"
    "keyAlias=$alias"
    "storeFile=$relativeStore"
)
$utf8NoBom = New-Object System.Text.UTF8Encoding $false
[System.IO.File]::WriteAllLines($keyPropertiesPath, $lines, $utf8NoBom)

Write-Host ''
Write-Host "Keystore: $keystorePath"
Write-Host "Config:   $keyPropertiesPath"
Write-Host 'Guarda una copia del .p12 y de las contraseñas fuera del repo (gestor de secretos).'
Write-Host 'Nunca subas android/keystore/ ni android/key.properties a Git.'
