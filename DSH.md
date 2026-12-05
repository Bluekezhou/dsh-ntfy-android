# DSH 闹钟（基于 ntfy-android 的二次开发）

这是 [binwiederhier/ntfy-android](https://github.com/binwiederhier/ntfy-android) 的个人分支，配合 `dsh-plugin-notifications` 使用：协议完全不变（标准 ntfy 订阅），只改手机端体验。`upstream` 远端指向官方仓库，`origin` 是本分支。

## 与官方 APK 的差异

| 行为 | 官方 | 本分支 |
|---|---|---|
| 最高优先级（priority 5）通知 | 只响一次；要循环响铃需在设置里打开「持续以最高优先级提醒」 | 默认循环响铃直到划掉（闹钟音频流），复用官方的 insistent 实现 |
| 锁屏显示 | 普通横幅 | `fullScreenIntent` + `CATEGORY_ALARM`，锁屏上也直接弹出 |
| 划掉通知 | 只停止响铃 | 如果通知带「清掉的 GET 动作」（DSH 的「知道了」），划掉时自动执行，宿主停止重复提醒 |
| 预置订阅 | 无 | 构建时 `-Pdsh.defaultSubscriptionUrl=https://ntfy.sh/<topic>`，首次启动自动订阅；topic 不进仓库 |
| 包名 / 名称 | `io.heckel.ntfy` / ntfy | `dev.dsh.alarm` / DSH 闹钟，可与官方 App 并存 |

其余功能（自建服务器、即时投递前台服务、UnifiedPush、附件等）保持上游原样，便于继续合并上游更新。

## 在 DSH 宿主机上构建（无需 root）

```bash
tools/setup-host-build.sh            # JDK 21 + Android SDK 到 ~/.local/share/android-build，然后 assembleFdroidDebug
```

带预置 topic 的调试包（topic 只在命令行里，不写入仓库）：

```bash
ANDROID_HOME=$HOME/.local/share/android-build/sdk JAVA_HOME=$HOME/.local/share/android-build/jdk \
./gradlew assembleFdroidDebug -Pdsh.defaultSubscriptionUrl=https://ntfy.sh/<topic>
# 产物：app/build/outputs/apk/fdroid/debug/app-fdroid-debug.apk
```

调试包可直接侧载（Android 需允许安装未知来源）。正式包用 `assembleFdoidRelease`，需要先配置签名（`keytool` 生成 keystore，口令放在 `~/.gradle/gradle.properties`，不要提交）。

## 手机上的设置（HyperOS / MIUI）

1. 应用信息：自启动开、省电策略无限制、通知允许；多任务里锁定。
2. 首次启动会提示电池优化与通知权限，全部允许；「全屏通知」权限保持开启（锁屏弹闹钟需要）。
3. ntfy → Settings → Channel settings → **Max**：铃声选闹钟音、振动选长 pattern，需要穿透勿扰时开 Override Do Not Disturb。

## 与 DSH 插件的配合

插件发送的是标准 ntfy JSON：`priority: 5` + `tags: ["alarm_clock"]` + `actions: [{action: "http", method: "GET", url: "<DSH>/notifications/ack/<token>", clear: true}]`。本分支看到「清掉的 GET 动作」就把它当作确认：划掉 = 知道了。`priority: 3`（notify）保持普通通知。
