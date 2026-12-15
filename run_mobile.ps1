<#
.SYNOPSIS
  Run Prayog on a connected Android phone (USB debugging or wireless ADB over hotspot).

.EXAMPLE
  .\run_mobile.ps1
  Runs on the currently connected Android device (wireless :5555 if present, otherwise USB).

.EXAMPLE
  .\run_mobile.ps1 -Wireless
  Switches a USB-connected phone to wireless ADB (port 5555) on the shared hotspot and runs the app.

.EXAMPLE
  .\run_mobile.ps1 -Ip 10.70.125.180
  Connects to the phone at 10.70.125.180:5555 over the hotspot and runs the app.
#>
param(
    [switch]$Wireless,
    [string]$Ip,
    [switch]$Release,
    [int]$Port = 5555
)

$ErrorActionPreference = 'Stop'
$RepoRoot = $PSScriptRoot
Set-Location $RepoRoot

foreach ($cmd in @('adb', 'flutter')) {
    if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) {
        Write-Error "'$cmd' was not found in PATH. Please install it or add it to PATH."
        exit 1
    }
}

function Get-AdbDevices {
    $lines = & adb devices 2>$null
    $devices = @()
    foreach ($line in $lines) {
        if ($line -match '^\s*(\S+)\s+(device|offline|unauthorized)\s*$') {
            $devices += [PSCustomObject]@{
                Id     = $Matches[1]
                Status = $Matches[2]
            }
        }
    }
    return $devices
}

function Get-PhoneWifiIp {
    param([string]$Serial)
    $route = & adb -s $Serial shell ip route 2>$null
    foreach ($line in $route) {
        if ($line -match '\bsrc\s+(\d+\.\d+\.\d+\.\d+)\b') {
            return $Matches[1]
        }
    }
    $addr = & adb -s $Serial shell ip -f inet addr show wlan0 2>$null
    foreach ($line in $addr) {
        if ($line -match '\binet\s+(\d+\.\d+\.\d+\.\d+)/') {
            return $Matches[1]
        }
    }
    return $null
}

# Connect explicitly if -Ip was provided
if ($Ip) {
    $target = "${Ip}:${Port}"
    Write-Host "Connecting to $target via ADB..." -ForegroundColor Cyan
    & adb connect $target
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to connect to $target."
        exit 1
    }
}

$devices = Get-AdbDevices
$ready = @($devices | Where-Object { $_.Status -eq 'device' })
$unauth = @($devices | Where-Object { $_.Status -eq 'unauthorized' })

if ($unauth.Count -gt 0 -and $ready.Count -eq 0) {
    Write-Error "Device '$($unauth[0].Id)' is unauthorized. Check your phone screen and accept the USB debugging prompt."
    exit 1
}

if ($ready.Count -eq 0) {
    Write-Error "No Android device found. Enable USB debugging, connect via USB or hotspot, and try again."
    exit 1
}

$usbDevices = @($ready | Where-Object { $_.Id -notmatch ':\d+$' -and $_.Id -notmatch '^emulator-' })
$wifiDevices = @($ready | Where-Object { $_.Id -match ':\d+$' })

# If -Wireless is requested and no Wi-Fi device is connected yet, switch USB device to TCP/IP
if ($Wireless -and $wifiDevices.Count -eq 0) {
    if ($usbDevices.Count -eq 0) {
        Write-Error "No USB device found to enable wireless debugging."
        exit 1
    }
    $usbId = $usbDevices[0].Id
    $detectedIp = Get-PhoneWifiIp -Serial $usbId
    if (-not $detectedIp) {
        Write-Error "Could not detect the phone's Wi-Fi/hotspot IP address. Ensure the phone and PC are on the same hotspot."
        exit 1
    }
    Write-Host "Enabling wireless ADB on $usbId (port $Port)..." -ForegroundColor Cyan
    & adb -s $usbId tcpip $Port | Out-Null
    Start-Sleep -Seconds 2
    $target = "${detectedIp}:${Port}"
    Write-Host "Connecting to $target..." -ForegroundColor Cyan
    & adb connect $target
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to connect to $target."
        exit 1
    }
    $devices = Get-AdbDevices
    $ready = @($devices | Where-Object { $_.Status -eq 'device' })
    $wifiDevices = @($ready | Where-Object { $_.Id -match ':\d+$' })
}

# Pick target device: prefer wireless :5555 if present, otherwise first ready device
$targetDevice = if ($Ip) {
    "${Ip}:${Port}"
} elseif ($wifiDevices.Count -gt 0) {
    $wifiDevices[0].Id
} else {
    $ready[0].Id
}

Write-Host "Target Android device: $targetDevice" -ForegroundColor Green

$flutterArgs = @('run', '-d', $targetDevice)
$envFile = Join-Path $RepoRoot '.env'
if (Test-Path $envFile) {
    $flutterArgs += "--dart-define-from-file=$envFile"
} else {
    Write-Warning ".env not found at $envFile. Running without --dart-define-from-file=.env."
}

if ($Release) {
    $flutterArgs += '--release'
}

Write-Host "Running: flutter $($flutterArgs -join ' ')" -ForegroundColor Cyan
& flutter @flutterArgs
exit $LASTEXITCODE
