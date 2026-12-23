<p align="center">
  <img src="assets/logo.png" alt="HCode" width="128" />
</p>

<h1 align="center">HCode</h1>

<p align="center">面向华为 MatePad Edge 的独立 HarmonyOS OpenCode 分支。</p>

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

**HCode** 是 [OpenCode](https://github.com/anomalyco/opencode) 的独立分支。仓库地址是 [github.com/Zabovsky/HCode](https://github.com/Zabovsky/HCode)。项目方向是在平板上原生运行智能体：HAP 内启动 Node 服务，界面由内置 ArkWeb 打开。

HCode 独立维护，与 OpenCode 团队分开。

## 仓库

在 GitHub 搜索完整名称 `Zabovsky/HCode`，或打开 [https://github.com/Zabovsky/HCode](https://github.com/Zabovsky/HCode)。GitHub 默认搜索会隐藏 fork，因此也可以用 `fork:true Zabovsky/HCode` 找到本仓库。

```powershell
git clone https://github.com/Zabovsky/HCode.git
cd HCode
```

默认分支：`dev`。上游项目：[anomalyco/opencode](https://github.com/anomalyco/opencode)。Issue 和 Pull Request 请提交到 [Zabovsky/HCode](https://github.com/Zabovsky/HCode/issues)。

## 工作方式

1. 平板启动应用 `com.hcode.matepad`。
2. ArkTS 拉起原生 child 进程 `libhcodenode.so`。
3. 该进程加载 `libnode.so`，并在 `127.0.0.1:4096` 启动 HCode 服务。
4. ArkWeb 打开本地智能体 Web UI。

目标设备：HarmonyOS 平板和 2-in-1，ABI 为 `arm64-v8a`。

## 目录结构

| 路径 | 用途 |
| --- | --- |
| [`harmony/`](./harmony) | 原生 HarmonyOS 应用：ArkTS、ArkWeb、连接 Node 的 NAPI 桥 |
| [`harmony/scripts/install.ps1`](./harmony/scripts/install.ps1) | 构建 HAP 并安装到已连接的平板 |
| [`harmony/scripts/prepare.ps1`](./harmony/scripts/prepare.ps1) | 将 `libnode` 和 HCode Node 包复制进 HAP |
| [`packages/`](./packages) | 智能体引擎：CLI、服务、Web UI、模型提供方 |
| [`packages/cli`](./packages/cli) | 构建打包进应用的 Node 包 |
| [`packages/desktop`](./packages/desktop) | 构建在 ArkWeb 中打开的 Web UI |

## 环境要求

先在 Windows 电脑上构建，再把 HAP 安装到已连接的平板。

- [Bun](https://bun.sh) 1.4.4 或更新版本
- [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/)，HarmonyOS SDK `6.1.1(24)`
- 带 `wasm32-unknown-unknown` 目标的 Rust，以及与 `packages/desktop/Cargo.lock` 匹配的 `wasm-bindgen-cli`
- HarmonyOS SDK 中的 `hdc`，平板已开启 USB 调试
- PowerShell 7，用于运行 `web.ps1` 和 `prepare.ps1`

## 安装到平板

克隆之后，在仓库根目录执行：

```powershell
git clone https://github.com/Zabovsky/HCode.git
cd HCode
pwsh harmony/scripts/install.ps1
```

也可以双击仓库根目录的 [`build.bat`](./build.bat)。该文件会始终重编 Web UI、Node 包和 HAP，然后安装应用。

如果更新后平板仍显示旧的 Web UI，请双击 [`clear-cache.bat`](./clear-cache.bat)。它会停止 HCode、清除应用缓存并重新启动。

脚本会安装依赖、构建 Web UI 和 linux-arm64 Node 包、组装已签名 HAP、通过 `hdc` 安装并启动 `com.hcode.matepad`。全量重编使用 `-Rebuild`。

第一次签名构建需要在 DevEco Studio 中打开 [`harmony/`](./harmony)，为 `com.hcode.matepad` 启用自动签名，然后重新运行脚本。证书路径和密码不要提交到 git。

启动后应用会自行拉起本地服务并打开界面。Node 日志写在应用沙箱的 `filesDir/hcode-node.log`。

## 引擎开发

在电脑上，引擎仍按 OpenCode 的方式构建和运行：

```powershell
bun install
bun dev
```

TUI：`bun dev [directory]`。包内部说明见 [`AGENTS.md`](./AGENTS.md)。

## 许可证

代码以 [MIT](./LICENSE) 发布。HCode 是 OpenCode 的独立分支，发布地址为 [github.com/Zabovsky/HCode](https://github.com/Zabovsky/HCode)。
