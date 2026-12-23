# Contributing to HCode

HCode is an independent fork of [OpenCode](https://github.com/anomalyco/opencode). The project focus is a native HarmonyOS app for Huawei MatePad Edge: the HAP starts a local Node server, and ArkWeb opens the agent UI.

The changes most likely to be accepted are:

- HarmonyOS app, packaging, and on-device runtime fixes
- Bug fixes in the agent engine
- Environment-specific fixes for the tablet
- Documentation improvements

If you are unsure whether a change fits, open an issue on [Zabovsky/HCode](https://github.com/Zabovsky/HCode/issues) first.

> [!NOTE]
> PRs that mix unrelated engine refactors with tablet packaging changes are hard to review. Keep each PR focused.

## Development

Build the HarmonyOS app on a Windows PC, then install the HAP on a connected tablet. Full commands are in [`README.md`](./README.md).

Requirements:

- [Bun](https://bun.sh) 1.4.4 or newer
- [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/) with HarmonyOS SDK `6.1.1(24)`
- Rust with `wasm32-unknown-unknown` and `wasm-bindgen-cli` matching `packages/desktop/Cargo.lock`
- `hdc` from the HarmonyOS SDK
- PowerShell 7 for `web.ps1` and `prepare.ps1`

Typical HAP flow from the repository root:

```powershell
pwsh harmony/scripts/install.ps1
```

The first signed build needs a one-time DevEco debug signature for `com.hcode.matepad`. Open [`harmony/`](./harmony), enable automatic signing, then rerun the script.

On a PC the engine still runs like OpenCode:

```powershell
bun install
bun dev
```

`bun dev` starts the V2 CLI and TUI. Pass a directory to open another project, or `.` to open this repository.

For the Rune Web UI in `packages/desktop`, always run Cargo and `scripts/*` with `packages/desktop` as the working directory. Never pass `--manifest-path packages/desktop/Cargo.toml` from the monorepo root:

```powershell
cd packages/desktop
pwsh scripts/web.ps1
```

### Layout

- `harmony/`: native HarmonyOS app, ArkWeb shell, and the NAPI child process that loads Node
- `harmony/scripts/install.ps1`: builds the HAP and installs it on a connected tablet
- `harmony/scripts/prepare.ps1`: copies `libnode`, C++ runtime, and the HCode Node payload into the HAP
- `packages/schema`: shared wire and storage contracts
- `packages/core`: domain behavior and persistence
- `packages/protocol`: public API definitions
- `packages/server`: HTTP server and runtime composition
- `packages/client`: generated TypeScript clients
- `packages/cli`: command-line entrypoint and Node payload used by the tablet app
- `packages/tui`: terminal interface for PC engine development
- `packages/desktop`: Rune workspace that builds the Web UI opened in ArkWeb
- `packages/plugin`: plugin API

Generated HAP payload files (`opencode.mjs`, `assets/`, `harmony/entry/libs`) stay out of git. Rebuild them with `pwsh harmony/scripts/install.ps1`.

### Verification

- For `harmony/` changes, build the HAP, install it on the tablet, and confirm the local server starts and ArkWeb opens the UI. Node logs go to `filesDir/hcode-node.log` in the app sandbox.
- For engine packages, run typechecks and tests from the affected package rather than the repository root:

```bash
cd packages/core
bun run test
bun typecheck
```

Follow package-specific instructions in nearby `AGENTS.md` files. `packages/desktop` has no automated tests by policy; verify Web UI changes by running `cd packages/desktop && pwsh scripts/guardrails.ps1` and rebuilding the bundle. After changing the public Protocol or Server `HttpApi`, run `bun run generate` from `packages/client`; never edit generated client files directly.

Follow the repository [style guide](./AGENTS.md).

## Pull Requests

### Link Issues When Required

Bug fixes, chores, and tests should reference an existing issue. Documentation, refactor, and feature PRs are exempt. When required, use `Fixes #123` or `Closes #123` in the PR description.

Before implementing new tablet or product functionality, open a feature request describing the problem, why it belongs in HCode, and the proposed approach if you have one.

Base branches on `dev` and complete the provided pull request template.

### Keep It Focused

- Keep PRs small and focused.
- Explain the problem and why the change fixes it.
- Check whether the functionality already exists.
- For UI changes, include before-and-after screenshots or video.
- For logic changes, explain what you tested and how a reviewer can verify it.

### Keep It Brief

Write a short explanation in your own words. If the change cannot be explained briefly, the PR may be too large.

### Use Conventional Titles

Use `type(scope): summary`. Supported types are `feat`, `fix`, `docs`, `chore`, `refactor`, and `test`. The scope is optional.

Examples:

- `docs: update contributing guide`
- `fix(harmony): wait for the local server before opening ArkWeb`
- `feat(cli): package the linux-arm64 Node payload`

## Issues

Use the repository issue tracker for bug reports and feature requests. Include the tablet model, HarmonyOS version, and `hcode-node.log` when the report is about the on-device app.
