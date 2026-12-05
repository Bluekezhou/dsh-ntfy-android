# DSH 通知（基于 ntfy-android 的二次开发）

这是 [binwiederhier/ntfy-android](https://github.com/binwiederhier/ntfy-android) 的个人分支，配合 `dsh-plugin-notifications` 使用：协议完全不变（标准 ntfy 订阅），只改手机端体验。`upstream` 远端指向官方仓库，`origin` 是本分支。

## 与官方 APK 的差异

| 行为 | 官方 | 本分支 |
|---|---|---|
| 最高优先级（priority 5）通知 | 只响一次；循环响铃需手动打开「持续以最高优先级提醒」 | 默认循环响铃直到停止，复用官方的 insistent 实现 |
| 怎么停 | 通知清掉才停；「知道了」这类动作要等后台请求完成 | 任何动作按钮一按立刻停；新增本地「停止响铃」按钮（不走网络）；单次响铃 60 秒上限 |
| 划掉通知 | 只停止响铃 | 若通知带「清掉的 GET 动作」（DSH 的「知道了」），划掉时自动执行，宿主停止重复提醒 |
| 响铃音频流 | 固定闹钟音频流 | 设置项「响铃音频流」：通知流（默认，静音/振动模式不出声）或闹钟流（静音也响） |
| 迟到的消息 | 照常循环响 | 超过 5 分钟才到达的不循环响，只显示；重复投递（同秒同文）去重 |
| 锁屏 | 内容隐藏，按钮不显示 | 公开版本带正文和按钮，不解锁即可看内容、按「停止响铃」 |
| 点通知 | 打开通知的 click 链接 | 一律打开 App（详情页顺带停响）；App 内点消息无动作 |
| 常驻通知「正在监听」 | 状态栏 + 下拉栏 | 状态栏不显示，仅下拉栏底部一行灰字（HyperOS 需要它可见才不杀后台） |
| 电池优化横幅 | 可「稍后提醒」后隐藏 | 未豁免前常显，直到进 Doze 白名单 |
| 预置订阅 | 无 | 构建时 `-Pdsh.defaultSubscriptionUrl=https://ntfy.sh/<topic>`，首次启动自动订阅；topic 不进仓库 |
| 包名 / 名称 | `io.heckel.ntfy` / ntfy | `dev.dsh.alarm` / DSH 通知，可与官方 App 并存 |

其余功能（自建服务器、即时投递前台服务、UnifiedPush、附件等）保持上游原样，便于继续合并上游更新。

## 在 DSH 宿主机上构建（无需 root）

```bash
tools/setup-host-build.sh            # JDK 21 + Android SDK 到 ~/.local/share/android-build，然后 assembleFdroidDebug
```

国内网络下带镜像与预置 topic 的构建（topic 只在命令行里，不写入仓库）：

```bash
ANDROID_HOME=$HOME/.local/share/android-build/sdk JAVA_HOME=$HOME/.local/share/android-build/jdk \
./gradlew --init-script tools/china-mirrors.init.gradle assembleFdroidDebug \
  -Pdsh.defaultSubscriptionUrl=https://ntfy.sh/<topic>
# 产物：app/build/outputs/apk/fdroid/debug/app-fdroid-debug.apk
```

调试包直接侧载（Android 需允许安装未知来源）。正式包用 `assembleFdoidRelease`，需先配置签名（`keytool` 生成 keystore，口令放 `~/.gradle/gradle.properties`，不要提交）。版本号按发布批次改，日常构建用提交号或时间戳命名。

## 手机上的设置（HyperOS / MIUI，缺一项后台就断）

1. 应用信息 → **省电策略 → 无限制**（默认的「智能限制后台运行」会掐后台联网，息屏两分钟就断）。
2. App 首页电池优化横幅 → 系统对话框 → 允许（进 Doze 白名单，日志里 `ignoring optimizations` 应为 true）。
3. 应用信息 → 自启动 开；多任务里锁定。
4. 系统设置 → 应用 → 闹钟和提醒 → 允许（重连定时更准）。
5. ntfy 设置 → Channel settings → **Max**：铃声选闹钟音、振动选长 pattern；需要穿透勿扰时开 Override Do Not Disturb。

## 与 DSH 插件的配合

插件发送的是标准 ntfy JSON：`priority: 5` + `tags: ["alarm_clock"]` + `actions: [{action: "http", method: "GET", url: "<DSH>/notifications/ack/<token>", clear: true}]`。本分支看到「清掉的 GET 动作」就把它当作确认：划掉 = 知道了。`priority: 3`（notify）保持普通通知。排查问题用 ntfy 设置 → 日志 → 分享。
