<p align="center">
  <img src="assets/logo.png" alt="HCode" width="128" />
</p>

<h1 align="center">HCode</h1>

<p align="center">面向華為 MatePad Edge 的獨立 HarmonyOS OpenCode 分支。</p>

<p align="center">
  <a href="https://github.com/Zabovsky/HCode">GitHub</a> ·
  <a href="https://github.com/anomalyco/opencode">OpenCode 上游</a> ·
  <a href="https://github.com/Zabovsky/HCode/issues">Issues</a>
</p>

<p align="center">
  <a href="README.md">English</a> |
  <a href="README.ru.md">Русский</a> |
  <a href="README.zh.md">简体中文</a> |
  <a href="README.zht.md">繁體中文</a>
</p>

**HCode** 是 [OpenCode](https://github.com/anomalyco/opencode) 的獨立分支。儲存庫位址是 [github.com/Zabovsky/HCode](https://github.com/Zabovsky/HCode)。專案方向是在平板上原生執行智慧體：HAP 內啟動 Node 服務，介面由內建 ArkWeb 開啟。

HCode 獨立維護，與 OpenCode 團隊分開。

## 儲存庫

在 GitHub 搜尋完整名稱 `Zabovsky/HCode`，或開啟 [https://github.com/Zabovsky/HCode](https://github.com/Zabovsky/HCode)。GitHub 預設搜尋會隱藏 fork，因此也可以用 `fork:true Zabovsky/HCode` 找到本儲存庫。

```powershell
git clone https://github.com/Zabovsky/HCode.git
cd HCode
```

預設分支：`dev`。上游專案：[anomalyco/opencode](https://github.com/anomalyco/opencode)。Issue 和 Pull Request 請提交到 [Zabovsky/HCode](https://github.com/Zabovsky/HCode/issues)。

## 運作方式

1. 平板啟動應用 `com.hcode.matepad`。
2. ArkTS 拉起原生 child 行程 `libhcodenode.so`。
3. 該行程載入 `libnode.so`，並在 `127.0.0.1:4096` 啟動 HCode 服務。
4. ArkWeb 開啟本機智慧體 Web UI。

目標裝置：HarmonyOS 平板和 2-in-1，ABI 為 `arm64-v8a`。

## 目錄結構

| 路徑 | 用途 |
| --- | --- |
| [`harmony/`](./harmony) | 原生 HarmonyOS 應用：ArkTS、ArkWeb、連接 Node 的 NAPI 橋 |
| [`harmony/scripts/install.ps1`](./harmony/scripts/install.ps1) | 建置 HAP 並安裝到已連接的平板 |
| [`harmony/scripts/prepare.ps1`](./harmony/scripts/prepare.ps1) | 將 `libnode` 和 HCode Node 套件複製進 HAP |
| [`packages/`](./packages) | 智慧體引擎：CLI、服務、Web UI、模型提供方 |
| [`packages/cli`](./packages/cli) | 建置打包進應用的 Node 套件 |
| [`packages/desktop`](./packages/desktop) | 建置在 ArkWeb 中開啟的 Web UI |

## 環境需求

先在 Windows 電腦上建置，再把 HAP 安裝到已連接的平板。

- [Bun](https://bun.sh) 1.4.4 或更新版本
- [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/)，HarmonyOS SDK `6.1.1(24)`
- 帶 `wasm32-unknown-unknown` 目標的 Rust，以及與 `packages/desktop/Cargo.lock` 相符的 `wasm-bindgen-cli`
- HarmonyOS SDK 中的 `hdc`，平板已開啟 USB 偵錯
- PowerShell 7，用於執行 `web.ps1` 和 `prepare.ps1`

## 安裝到平板

複製之後，在儲存庫根目錄執行：

```powershell
git clone https://github.com/Zabovsky/HCode.git
cd HCode
pwsh harmony/scripts/install.ps1
```

也可以雙擊儲存庫根目錄的 [`build.bat`](./build.bat)。該檔案會始終重編 Web UI、Node 套件和 HAP，然後安裝應用。

如果更新後平板仍顯示舊的 Web UI，請雙擊 [`clear-cache.bat`](./clear-cache.bat)。它會停止 HCode、清除應用快取並重新啟動。

腳本會安裝相依套件、建置 Web UI 和 linux-arm64 Node 套件、組出已簽署 HAP、透過 `hdc` 安裝並啟動 `com.hcode.matepad`。完整重編使用 `-Rebuild`。

第一次簽署建置需要在 DevEco Studio 中開啟 [`harmony/`](./harmony)，為 `com.hcode.matepad` 啟用自動簽署，然後重新執行腳本。憑證路徑和密碼不要提交到 git。

啟動後應用會自行拉起本機服務並開啟介面。Node 日誌寫在應用沙箱的 `filesDir/hcode-node.log`。

## 引擎開發

在電腦上，引擎仍按 OpenCode 的方式建置和執行：

```powershell
bun install
bun dev
```

TUI：`bun dev [directory]`。套件內部說明見 [`AGENTS.md`](./AGENTS.md)。

## 授權

程式碼以 [MIT](./LICENSE) 發布。HCode 是 OpenCode 的獨立分支，發布位址為 [github.com/Zabovsky/HCode](https://github.com/Zabovsky/HCode)。
