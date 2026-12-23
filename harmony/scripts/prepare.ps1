$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$repo = Split-Path -Parent $root
$libDir = Join-Path $root "entry\libs\arm64-v8a"
$payloadDir = Join-Path $root "entry\src\main\resources\resfile\hcode"
$runtimeCache = Join-Path $repo ".cache\ohos-node-runtime"
$nodeDist = Join-Path $repo "packages\cli\dist-node"

New-Item -ItemType Directory -Force -Path $libDir, $payloadDir, $runtimeCache | Out-Null

$libnode = Join-Path $runtimeCache "libnode.so"
$cxx = Join-Path $runtimeCache "libc++_shared.so"
if (-not (Test-Path $libnode) -or (Get-Item $libnode).Length -lt 100000000) {
  Write-Host "Downloading libnode.so"
  Invoke-WebRequest -Uri "https://github.com/fellow99/ohos-node-runtime/releases/download/v26.13.0/libnode-arm64.so" -OutFile $libnode
}
if (-not (Test-Path $cxx) -or (Get-Item $cxx).Length -lt 1000000) {
  Write-Host "Downloading libc++_shared.so"
  Invoke-WebRequest -Uri "https://github.com/fellow99/ohos-node-runtime/releases/download/v26.13.0/libc++_shared.so" -OutFile $cxx
}

Get-ChildItem $libDir -Filter "libnode.so*" -ErrorAction SilentlyContinue | Remove-Item -Force
$legacyInclude = Join-Path $libDir "include"
if (Test-Path $legacyInclude) { Remove-Item $legacyInclude -Recurse -Force }
Copy-Item $libnode (Join-Path $libDir "libnode.so.147") -Force
Copy-Item $cxx (Join-Path $libDir "libc++_shared.so") -Force

if (-not (Test-Path (Join-Path $nodeDist "opencode.mjs"))) {
  throw "Node payload missing at $nodeDist. Build it with: bun run --cwd packages/cli build:node --bundle-only --skip-install"
}

Copy-Item (Join-Path $nodeDist "opencode.mjs") (Join-Path $payloadDir "opencode.mjs") -Force
$assetsSrc = Join-Path $nodeDist "assets"
$assetsDst = Join-Path $payloadDir "assets"
if (Test-Path $assetsDst) { Remove-Item $assetsDst -Recurse -Force }
Copy-Item $assetsSrc $assetsDst -Recurse -Force
$ptyIndex = Join-Path $assetsDst "@lydell\node-pty-linux-arm64\lib\index.js"
if (-not (Test-Path $ptyIndex)) {
  throw "Node PTY entry missing at $ptyIndex"
}
Copy-Item (Join-Path $root "overlay\pty-index.js") $ptyIndex -Force
Write-Host "Prepared Harmony native libs and HCode payload"
