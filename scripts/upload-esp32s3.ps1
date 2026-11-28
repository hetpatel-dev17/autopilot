[CmdletBinding()]
param(
    [ValidatePattern('^COM[0-9]+$')][string]$Port = 'COM15',
    [string]$Distro = 'Ubuntu-24.04',
    [int]$Baud = 460800,
    [switch]$BuildOnly,
    [switch]$FlashOnly
)

$ErrorActionPreference = 'Stop'
if ($BuildOnly -and $FlashOnly) { throw 'Choose either BuildOnly or FlashOnly.' }
$repo = Split-Path -Parent $PSScriptRoot
$images = Join-Path $repo 'build/esp32s3'

Push-Location $repo
try {
    if (-not $FlashOnly) {
        & wsl.exe -d $Distro -- bash ./scripts/build-esp32s3.sh
        if ($LASTEXITCODE -ne 0) { throw "ArduCopter build failed ($LASTEXITCODE)." }
    }
    if ($BuildOnly) { return }

    if ($Port -notin [System.IO.Ports.SerialPort]::GetPortNames()) {
        throw "$Port is unavailable. Connect the board through USB-UART."
    }
    $pioCore = if ($env:PLATFORMIO_CORE_DIR) { $env:PLATFORMIO_CORE_DIR } else {
        Join-Path $env:USERPROFILE '.platformio'
    }
    $python = Join-Path $pioCore 'penv/Scripts/python.exe'
    $esptool = Join-Path $pioCore 'packages/tool-esptoolpy/esptool.py'
    if (-not (Test-Path $python) -or -not (Test-Path $esptool)) {
        throw 'The PlatformIO Python environment or esptool package is missing.'
    }

    $layout = Get-Content (Join-Path $images 'flasher_args.json') -Raw | ConvertFrom-Json
    if ($layout.extra_esptool_args.chip -ne 'esp32s3') { throw 'Unexpected flash target.' }
    $flashFiles = @()
    foreach ($entry in $layout.flash_files.PSObject.Properties) {
        $file = Join-Path $images ([IO.Path]::GetFileName($entry.Value))
        if ((Get-Item -LiteralPath $file).Length -eq 0) { throw "Empty firmware image $file." }
        $flashFiles += @($entry.Name, $file)
    }
    $writeOptions = @($layout.write_flash_args)
    & $python $esptool --chip esp32s3 --port $Port --baud $Baud write_flash @writeOptions @flashFiles
    if ($LASTEXITCODE -ne 0) { throw "Flashing failed ($LASTEXITCODE). Close any application using $Port and retry." }
}
finally {
    Pop-Location
}
