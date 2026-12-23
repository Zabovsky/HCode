<p align="center">
  <img src="assets/logo.png" alt="HCode" width="128" />
</p>

<h1 align="center">HCode</h1>

<p align="center">Независимый HarmonyOS-форк OpenCode для Huawei MatePad Edge.</p>

<p align="center">
  <a href="https://github.com/Zabovsky/HCode">GitHub</a> ·
  <a href="https://github.com/anomalyco/opencode">исходный OpenCode</a> ·
  <a href="https://github.com/Zabovsky/HCode/issues">Issues</a>
</p>

<p align="center">
  <a href="README.md">English</a> |
  <a href="README.ru.md">Русский</a> |
  <a href="README.zh.md">简体中文</a> |
  <a href="README.zht.md">繁體中文</a>
</p>

**HCode** — независимый форк [OpenCode](https://github.com/anomalyco/opencode). Канонический репозиторий: [github.com/Zabovsky/HCode](https://github.com/Zabovsky/HCode). Основное направление проекта — нативный запуск агента на планшете: внутри HAP работает Node-сервер HCode, а интерфейс открывается во встроенном ArkWeb.

HCode развивается отдельно от команды OpenCode.

## Репозиторий

Ищите на GitHub полное имя `Zabovsky/HCode` или откройте [https://github.com/Zabovsky/HCode](https://github.com/Zabovsky/HCode). Поиск GitHub по умолчанию скрывает форки, поэтому репозиторий находится и запросом `fork:true Zabovsky/HCode`.

```powershell
git clone https://github.com/Zabovsky/HCode.git
cd HCode
```

Ветка по умолчанию: `dev`. Исходный проект: [anomalyco/opencode](https://github.com/anomalyco/opencode). Issues и pull request’ы — в [Zabovsky/HCode](https://github.com/Zabovsky/HCode/issues).

## Как это работает

1. Приложение `com.hcode.matepad` стартует на планшете.
2. ArkTS запускает нативный child-процесс `libhcodenode.so`.
3. Процесс поднимает `libnode.so` и сервер HCode на `127.0.0.1:4096`.
4. ArkWeb открывает локальный Web UI агента.

Целевые устройства: планшеты и 2-in-1 на HarmonyOS, ABI `arm64-v8a`.

## Структура

| Путь | Назначение |
| --- | --- |
| [`harmony/`](./harmony) | Нативное HarmonyOS-приложение: ArkTS, ArkWeb, NAPI-мост к Node |
| [`harmony/scripts/install.ps1`](./harmony/scripts/install.ps1) | Собирает HAP и ставит его на подключённый планшет |
| [`harmony/scripts/prepare.ps1`](./harmony/scripts/prepare.ps1) | Копирует `libnode` и Node-пакет HCode в HAP |
| [`packages/`](./packages) | Движок агента: CLI, сервер, Web UI, провайдеры |
| [`packages/cli`](./packages/cli) | Сборка Node-пакета, который кладётся в приложение |
| [`packages/desktop`](./packages/desktop) | Сборка Web UI, который открывается в ArkWeb |

## Требования

Сборка идёт на Windows-ПК, затем HAP ставится на подключённый планшет.

- [Bun](https://bun.sh) 1.4.4 или новее
- [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/) с HarmonyOS SDK `6.1.1(24)`
- Rust с целью `wasm32-unknown-unknown` и `wasm-bindgen-cli` той же версии, что в `packages/desktop/Cargo.lock`
- `hdc` из HarmonyOS SDK, планшет с включённой отладкой по USB
- PowerShell 7 для скриптов `web.ps1` и `prepare.ps1`

## Установка на планшет

Из корня репозитория после клонирования:

```powershell
git clone https://github.com/Zabovsky/HCode.git
cd HCode
pwsh harmony/scripts/install.ps1
```

Либо дважды щёлкните [`build.bat`](./build.bat) в корне репозитория. Этот файл всегда пересобирает Web UI, Node-пакет и HAP, затем ставит приложение.

Если после обновления планшет всё ещё показывает старый Web UI, дважды щёлкните [`clear-cache.bat`](./clear-cache.bat). Он останавливает HCode, очищает кэш приложения и запускает его снова.

Скрипт ставит зависимости, собирает Web UI и Node-пакет linux-arm64, подписывает HAP, устанавливает его через `hdc` и запускает `com.hcode.matepad`. Полная пересборка: `-Rebuild`.

Для первой подписанной сборки один раз откройте [`harmony/`](./harmony) в DevEco Studio и включите автоматическую подпись `com.hcode.matepad`, затем снова запустите скрипт. Пути сертификатов и пароли в git не попадают.

После запуска приложение само поднимает локальный сервер и открывает интерфейс. Лог Node пишется в `filesDir/hcode-node.log` внутри песочницы приложения.

## Разработка движка

На ПК движок по-прежнему собирается и запускается как OpenCode:

```powershell
bun install
bun dev
```

TUI: `bun dev [directory]`. Документация по внутреннему устройству пакетов лежит в [`AGENTS.md`](./AGENTS.md).

## Лицензия

Код распространяется по [MIT](./LICENSE). HCode — независимый форк OpenCode, опубликованный на [github.com/Zabovsky/HCode](https://github.com/Zabovsky/HCode).
