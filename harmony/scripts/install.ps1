<#
.SYNOPSIS
  Builds HCode and installs it on a connected MatePad.

.DESCRIPTION
  One command from a cloned repository to a running tablet app:
  dependencies, Web UI, linux-arm64 Node payload, HAP, hdc install, launch.
  Signing stays in the local DevEco config and is never written by this script.
#>
param(
  [switch]$Rebuild,
  [switch]$SkipLaunch,
  [string]$Device
)

$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$harmony = Join-Path $repo "harmony"
$deveco = "C:\Program Files\Huawei\DevEco Studio"

function Add-PathFront([string]$dir) {
  if ($dir -and (Test-Path $dir) -and ($env:PATH -notlike "*$dir*")) {
    $env:PATH = "$dir;$env:PATH"
  }
}

function Require-Command([string]$name, [string]$hint) {
  if (-not (Get-Command $name -ErrorAction SilentlyContinue)) { throw "$name not found. $hint" }
}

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

function Ensure-Rust {
  Add-PathFront "$env:USERPROFILE\.cargo\bin"
  $toolchain = $env:RUSTUP_TOOLCHAIN
  if (-not $toolchain) {
    $listed = & rustup toolchain list 2>$null
    $toolchain = ($listed | ForEach-Object { ($_ -split "\s+")[0] } | Where-Object { $_ } | Select-Object -First 1)
  }
  if ($toolchain) { $env:RUSTUP_TOOLCHAIN = $toolchain }
  Require-Command "cargo" "Install Rust from https://rustup.rs and the wasm32-unknown-unknown target."
  Require-Command "rustup" "Install Rust from https://rustup.rs."
  $targets = & rustup target list --installed
  if ($targets -notcontains "wasm32-unknown-unknown") {
    Write-Host "Installing Rust target wasm32-unknown-unknown"
    & rustup target add wasm32-unknown-unknown
    if ($LASTEXITCODE) { throw "rustup target add wasm32-unknown-unknown failed" }
  }
  Require-Command "wasm-bindgen" "Install wasm-bindgen-cli matching packages/desktop/Cargo.lock."
}

function Ensure-LocalProperties([string]$sdk) {
  $path = Join-Path $harmony "local.properties"
  if (Test-Path $path) { return }
  $sdkDir = $sdk -replace "\\", "\\"
  Set-Content -Path $path -Value "sdk.dir=$sdkDir" -Encoding ascii
}

function Find-SignedHap {
  $hap = Join-Path $harmony "entry\build\default\outputs\default\entry-default-signed.hap"
  if (Test-Path $hap) { return $hap }
  $unsigned = Join-Path $harmony "entry\build\default\outputs\default\entry-default-unsigned.hap"
  if (Test-Path $unsigned) {
    throw "HAP is unsigned. Open harmony/ in DevEco Studio, enable automatic signing for com.hcode.matepad, then rerun this script."
  }
  throw "Signed HAP was not produced."
}

Set-Location $repo
Add-PathFront "$env:APPDATA\npm"
Add-PathFront "$env:USERPROFILE\.cargo\bin"
Add-PathFront "$deveco\tools\ohpm\bin"
Add-PathFront "$deveco\tools\hvigor\bin"
Add-PathFront "$deveco\tools\node"
Add-PathFront "$deveco\jbr\bin"
Add-PathFront "$deveco\sdk\default\openharmony\toolchains"

Require-Command "bun" "Install Bun 1.4.4 or newer from https://bun.sh."
Require-Command "pwsh" "Install PowerShell 7."
$sdk = Find-SdkHome
$env:DEVECO_SDK_HOME = $sdk
if (Test-Path "$deveco\tools\node") { $env:NODE_HOME = "$deveco\tools\node" }
$hdc = Find-Hdc $sdk
Add-PathFront (Split-Path -Parent $hdc)
Ensure-Rust
Require-Command "hvigorw" "Install DevEco Studio so hvigorw is available."
Require-Command "ohpm" "Install DevEco Studio so ohpm is available."

$target = Get-ConnectedDevice $hdc $Device
Write-Host "Tablet: $target"

Write-Host "Installing JavaScript dependencies"
& bun install
if ($LASTEXITCODE) { throw "bun install failed" }

$webIndex = Join-Path $repo "packages\desktop\target\web\index.html"
$webManifest = Join-Path $repo "packages\desktop\target\web\split-manifest.json"
if ($Rebuild -or -not (Test-Path $webIndex) -or -not (Test-Path $webManifest)) {
  Write-Host "Building Web UI"
  Push-Location (Join-Path $repo "packages\desktop")
  try {
    & pwsh -NoProfile -File ".\scripts\web.ps1" -NoServe
    if ($LASTEXITCODE) { throw "Web UI build failed" }
  } finally {
    Pop-Location
  }
}

$nodePayload = Join-Path $repo "packages\cli\dist-node\opencode.mjs"
if ($Rebuild -or -not (Test-Path $nodePayload)) {
  Write-Host "Building linux-arm64 Node payload"
  $env:OPENCODE_TARGET = "linux-arm64"
  & bun run --cwd (Join-Path $repo "packages\cli") build:node --bundle-only --skip-install
  if ($LASTEXITCODE) { throw "Node payload build failed" }
}

Write-Host "Preparing Harmony payload"
& pwsh -NoProfile -File (Join-Path $harmony "scripts\prepare.ps1")
if ($LASTEXITCODE) { throw "prepare.ps1 failed" }

Ensure-LocalProperties $sdk
Push-Location $harmony
try {
  Write-Host "Installing Harmony packages"
  & ohpm install
  if ($LASTEXITCODE) { throw "ohpm install failed" }
  Write-Host "Assembling HAP"
  & hvigorw assembleHap --mode module -p product=default -p buildMode=debug --no-daemon
  if ($LASTEXITCODE) { throw "hvigor assembleHap failed" }
} finally {
  Pop-Location
}

$hap = Find-SignedHap
Write-Host "Stopping HCode before install"
& $hdc -t $target shell "aa force-stop com.hcode.matepad" | Out-Host
Write-Host "Installing $hap"
$installOut = & $hdc -t $target install -r $hap 2>&1 | Out-String
Write-Host $installOut
if ($LASTEXITCODE -or $installOut -match '(?i)error:|failed to install|Install failed') {
  throw "hdc install failed"
}

# ArkWeb keeps the previous Web UI in the app cache after a HAP update.
Write-Host "Clearing HCode cache so the new Web UI loads"
& $hdc -t $target shell "bm clean -n com.hcode.matepad -c" | Out-Host

if (-not $SkipLaunch) {
  Write-Host "Starting HCode"
  & $hdc -t $target shell "aa start -a EntryAbility -b com.hcode.matepad"
}

Write-Host "HCode is installed on $target."
