import { common, ChildProcessArgs, ChildProcessOptions, childProcessManager } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import { http } from '@kit.NetworkKit';
import { util } from '@kit.ArkTS';
import { webview } from '@kit.ArkWeb';

const DOMAIN = 0x0000;
const PORT = 4096;

@Entry
@Component
struct Index {
  @State status: string = 'Starting HCode on this device…';
  @State ready: boolean = false;
  @State failed: boolean = false;
  @State pageUrl: string = '';
  @State uiReady: boolean = false;
  @State away: boolean = false;
  private controller: webview.WebviewController = new webview.WebviewController();
  private started: boolean = false;
  private password: string = '';

  aboutToAppear(): void {
    this.boot();
  }

  onBackPress(): boolean {
    return this.goBack();
  }

  build() {
    Column() {
      if (this.ready) {
        if (this.away) {
          Row() {
            Button('Назад')
              .fontSize(16)
              .height(36)
              .padding({ left: 16, right: 16 })
              .onClick(() => {
                this.goBack();
              })
          }
          .width('100%')
          .padding({ left: 12, right: 12, top: 8, bottom: 8 })
          .backgroundColor('#111827')
        }
        Stack() {
          Web({ src: this.pageUrl, controller: this.controller })
            .width('100%')
            .height('100%')
            .javaScriptAccess(true)
            .domStorageAccess(true)
            .databaseAccess(true)
            .onlineImageAccess(true)
            .mixedMode(MixedMode.All)
            .cacheMode(CacheMode.Default)
            .multiWindowAccess(false)
            .onLoadIntercept((event: OnLoadInterceptEvent): boolean => {
              const url: string = event.data.getRequestUrl();
              this.away = !this.isAppUrl(url);
              return false;
            })
            .onPageEnd((event: OnPageEndEvent): void => {
              this.uiReady = true;
              this.away = !this.isAppUrl(event.url);
              this.status = 'HCode';
            })
            .onWindowNew((event: OnWindowNewEvent): void => {
              const url: string = event.targetUrl;
              if (url) {
                this.away = !this.isAppUrl(url);
                this.loadPage(url);
              }
            })
          if (!this.uiReady) {
            Column() {
              Text(this.status)
                .fontSize(18)
                .fontColor('#E5E7EB')
                .padding(24)
                .textAlign(TextAlign.Center)
            }
            .width('100%')
            .height('100%')
            .backgroundColor('#0B0D10')
            .justifyContent(FlexAlign.Center)
          }
        }
        .width('100%')
        .layoutWeight(1)
      } else {
        Text(this.status)
          .fontSize(18)
          .fontColor(this.failed ? '#F87171' : '#E5E7EB')
          .padding(24)
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0B0D10')
    .justifyContent(this.ready ? FlexAlign.Start : FlexAlign.Center)
  }

  private isAppUrl(url: string): boolean {
    return url.startsWith('http://127.0.0.1:')
      || url.startsWith('http://localhost:')
      || url.startsWith('about:')
      || url.startsWith('data:')
      || url.startsWith('blob:');
  }

  private goBack(): boolean {
    if (!this.ready) {
      return false;
    }
    try {
      if (this.controller.accessBackward()) {
        this.controller.backward();
        return true;
      }
    } catch (_err) {
    }
    if (this.away && this.pageUrl) {
      this.away = false;
      this.loadPage(this.pageUrl);
      return true;
    }
    return false;
  }

  private loadPage(url: string): void {
    try {
      this.controller.loadUrl(url);
    } catch (_err) {
    }
  }

  private async boot(): Promise<void> {
    if (this.started) {
      return;
    }
    this.started = true;
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      hilog.info(DOMAIN, 'HCode', 'resourceDir %{public}s bundleCodeDir %{public}s', context.resourceDir, context.bundleCodeDir);
      const payload = this.resolvePayload(context);
      if (!payload) {
        this.fail('HCode payload is missing from the app package.');
        return;
      }
      hilog.info(DOMAIN, 'HCode', 'payload %{public}s', payload);
      const home = `${context.filesDir}/home`;
      this.ensureDir(home);
      this.ensureDir(`${context.filesDir}/tmp`);
      this.password = util.generateRandomUUID(true) + util.generateRandomUUID(true);
      const params =
        `{"home":"${this.escape(home)}","tmp":"${this.escape(`${context.filesDir}/tmp`)}","payload":"${this.escape(payload)}","assets":"${this.escape(`${payload}/assets`)}","password":"${this.escape(this.password)}","port":${PORT},"log":"${this.escape(`${context.filesDir}/hcode-node.log`)}"}`;
      const args: ChildProcessArgs = {
        entryParams: params,
        fds: {}
      };
      const options: ChildProcessOptions = {
        isolationMode: false
      };
      this.status = 'Launching the on-device HCode runtime…';
      const pid = await childProcessManager.startNativeChildProcess('libhcodenode.so:Main', args, options);
      hilog.info(DOMAIN, 'HCode', 'native child pid %{public}d', pid);
      this.status = 'Waiting for the local HCode server…';
      const ok = await this.waitForServer();
      if (!ok) {
        this.fail(`Server did not start. See ${context.filesDir}/hcode-node.log`);
        return;
      }
      this.status = 'Signing in to the local HCode server…';
      this.pageUrl = `http://127.0.0.1:${PORT}/?password=${encodeURIComponent(this.password)}`;
      this.ready = true;
    } catch (err) {
      this.fail(`Failed to start HCode: ${JSON.stringify(err)}`);
    }
  }

  private resolvePayload(context: common.UIAbilityContext): string {
    const candidates = [
      `${context.resourceDir}/hcode`,
      `${context.resourceDir}/resfile/hcode`,
      `${context.bundleCodeDir}/resources/resfile/hcode`,
      `${context.bundleCodeDir}/entry/resources/resfile/hcode`
    ];
    for (let i = 0; i < candidates.length; i++) {
      try {
        fs.accessSync(`${candidates[i]}/boot.mjs`);
        return candidates[i];
      } catch (_err) {
      }
    }
    return '';
  }

  private ensureDir(path: string): void {
    try {
      fs.mkdirSync(path);
    } catch (_err) {
    }
  }

  private async waitForServer(): Promise<boolean> {
    const token = this.base64(`opencode:${this.password}`);
    for (let i = 0; i < 60; i++) {
      const client = http.createHttp();
      try {
        const response = await client.request(`http://127.0.0.1:${PORT}/api/info`, {
          method: http.RequestMethod.GET,
          header: {
            'Authorization': `Basic ${token}`
          },
          connectTimeout: 400,
          readTimeout: 400
        });
        client.destroy();
        if (response.responseCode === 200) {
          return true;
        }
      } catch (_err) {
        client.destroy();
      }
      await this.sleep(200);
    }
    return false;
  }

  private base64(value: string): string {
    const helper = new util.Base64Helper();
    const bytes = new Uint8Array(value.length);
    for (let i = 0; i < value.length; i++) {
      bytes[i] = value.charCodeAt(i);
    }
    return helper.encodeToStringSync(bytes);
  }

  private sleep(ms: number): Promise<void> {
    return new Promise((resolve) => {
      setTimeout(() => {
        resolve();
      }, ms);
    });
  }

  private fail(message: string): void {
    this.failed = true;
    this.status = message;
    hilog.error(DOMAIN, 'HCode', '%{public}s', message);
  }

  private escape(value: string): string {
    return value.replace(/\\/g, '\\\\').replace(/"/g, '\\"');
  }
}
