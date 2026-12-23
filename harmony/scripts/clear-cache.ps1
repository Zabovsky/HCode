<#
.SYNOPSIS
  Clears the HCode ArkWeb cache on a connected MatePad and relaunches the app.
#>
param(
  [string]$Device
)

$ErrorActionPreference = "Stop"
$deveco = "C:\Program Files\Huawei\DevEco Studio"

function Find-SdkHome {
  $candidates = @(
    $env:DEVECO_SDK_HOME,
    (Join-Path $deveco "sdk"),
    "$env:LOCALAPPDATA\Huawei\Sdk",
    "$env:LOCALAPPDATA\OpenHarmony\Sdk"
  ) | Where-Object { $_ -and (Test-Path $_) }
  if ($candidates.Count -eq 0) { throw "HarmonyOS SDK not found. Install DevEco Studio with SDK 6.1.1(24)." }
  return $candidates[0]
}

function Find-Hdc([string]$sdk) {
  $candidates = @(
    (Get-Command hdc -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source),
    "$sdk\default\openharmony\toolchains\hdc.exe",
    "$deveco\sdk\default\openharmony\toolchains\hdc.exe"
  ) | Where-Object { $_ -and (Test-Path $_) }
  if ($candidates.Count -eq 0) { throw "hdc not found in the HarmonyOS SDK." }
  return $candidates[0]
}

function Get-ConnectedDevice([string]$hdc, [string]$requested) {
  if ($requested) { return $requested }
  $lines = & $hdc list targets -v 2>&1 | ForEach-Object { "$_" }
  $usb = @()
  $tcp = @()
  foreach ($line in $lines) {
    if ($line -notmatch "Connected") { continue }
    $id = ($line -split "\s+")[0]
    if (-not $id) { continue }
    if ($line -match "USB") { $usb += $id; continue }
    $tcp += $id
  }
  foreach ($id in @($usb + $tcp)) {
    $probe = & $hdc -t $id shell "echo HCODE_OK" 2>&1 | Out-String
    if ($probe -match "HCODE_OK") { return $id }
  }
  throw "No reachable tablet. Enable USB or Wi-Fi debugging, unlock MatePad, and confirm the debugging prompt."
}

$hdc = Find-Hdc (Find-SdkHome)
$target = Get-ConnectedDevice $hdc $Device
Write-Host "Tablet: $target"
Write-Host "Stopping HCode"
& $hdc -t $target shell "aa force-stop com.hcode.matepad" | Out-Host
Write-Host "Clearing HCode cache"
$cleanOut = & $hdc -t $target shell "bm clean -n com.hcode.matepad -c" 2>&1 | Out-String
Write-Host $cleanOut
if ($LASTEXITCODE -or $cleanOut -match '(?i)error:|failed') {
  throw "bm clean failed"
}
Write-Host "Starting HCode"
& $hdc -t $target shell "aa start -a EntryAbility -b com.hcode.matepad"
Write-Host "HCode cache cleared on $target."
