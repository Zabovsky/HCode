<p align="center">
  <img src="assets/logo.png" alt="HCode" width="128" />
</p>

<h1 align="center">HCode</h1>

<p align="center">Independent HarmonyOS fork of OpenCode for Huawei MatePad Edge.</p>

<p align="center">
  <a href="https://github.com/Zabovsky/HCode">GitHub</a> ·
  <a href="https://github.com/anomalyco/opencode">OpenCode upstream</a> ·
  <a href="https://github.com/Zabovsky/HCode/issues">Issues</a>
</p>

<p align="center">
  <a href="README.md">English</a> |
  <a href="README.ru.md">Русский</a> |
  <a href="README.zh.md">简体中文</a> |
  <a href="README.zht.md">繁體中文</a>
</p>

**HCode** is an independent fork of [OpenCode](https://github.com/anomalyco/opencode). The canonical source is [github.com/Zabovsky/HCode](https://github.com/Zabovsky/HCode). The project focus is running the agent natively on the tablet: a Node server lives inside the HAP, and the UI opens in the built-in ArkWeb view.

HCode is maintained separately from the OpenCode team.

## Repository

Search GitHub by the full name `Zabovsky/HCode`, or open [https://github.com/Zabovsky/HCode](https://github.com/Zabovsky/HCode). GitHub omits forks from default search results, so `fork:true Zabovsky/HCode` also finds this repository.

```powershell
git clone https://github.com/Zabovsky/HCode.git
cd HCode
```

Default branch: `dev`. Upstream: [anomalyco/opencode](https://github.com/anomalyco/opencode). Issues and pull requests belong on [Zabovsky/HCode](https://github.com/Zabovsky/HCode/issues).

## How it works

1. The `com.hcode.matepad` app starts on the tablet.
2. ArkTS launches the native child process `libhcodenode.so`.
3. That process loads `libnode.so` and starts the HCode server on `127.0.0.1:4096`.
4. ArkWeb opens the local agent Web UI.

Target devices: HarmonyOS tablets and 2-in-1s, ABI `arm64-v8a`.

## Layout

| Path | Purpose |
| --- | --- |
| [`harmony/`](./harmony) | Native HarmonyOS app: ArkTS, ArkWeb, NAPI bridge to Node |
| [`harmony/scripts/install.ps1`](./harmony/scripts/install.ps1) | Builds the HAP and installs it on a connected tablet |
| [`harmony/scripts/prepare.ps1`](./harmony/scripts/prepare.ps1) | Copies `libnode` and the HCode Node payload into the HAP |
| [`packages/`](./packages) | Agent engine: CLI, server, Web UI, providers |
| [`packages/cli`](./packages/cli) | Builds the Node payload packaged into the app |
| [`packages/desktop`](./packages/desktop) | Builds the Web UI opened in ArkWeb |

## Requirements

Build on a Windows PC, then install the HAP on a connected tablet.

- [Bun](https://bun.sh) 1.4.4 or newer
- [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/) with HarmonyOS SDK `6.1.1(24)`
- Rust with the `wasm32-unknown-unknown` target and `wasm-bindgen-cli` matching `packages/desktop/Cargo.lock`
- `hdc` from the HarmonyOS SDK, tablet with USB debugging enabled
- PowerShell 7 for `web.ps1` and `prepare.ps1`

## Install on the tablet

From the repository root, after cloning:

```powershell
git clone https://github.com/Zabovsky/HCode.git
cd HCode
pwsh harmony/scripts/install.ps1
```

Or double-click [`build.bat`](./build.bat) in the repository root. That file always rebuilds the Web UI, Node payload, and HAP, then installs the app.

If the tablet still shows the previous Web UI after an update, double-click [`clear-cache.bat`](./clear-cache.bat). It stops HCode, clears the app cache, and starts it again.

The script installs dependencies, builds the Web UI and linux-arm64 Node payload, assembles a signed HAP, installs it with `hdc`, and starts `com.hcode.matepad`. Rebuild everything with `-Rebuild`.

The first signed build needs a one-time DevEco debug signature for `com.hcode.matepad`. Open [`harmony/`](./harmony) in DevEco Studio, enable automatic signing, then rerun the script. Keep certificate paths and passwords out of git.

After launch, the app starts the local server and opens the UI. Node logs go to `filesDir/hcode-node.log` inside the app sandbox.

## Engine development

On a PC the engine still builds and runs like OpenCode:

```powershell
bun install
bun dev
```

TUI: `bun dev [directory]`. Package internals are documented in [`AGENTS.md`](./AGENTS.md).

## License

The code is released under [MIT](./LICENSE). HCode is an independent fork of OpenCode, published at [github.com/Zabovsky/HCode](https://github.com/Zabovsky/HCode).
