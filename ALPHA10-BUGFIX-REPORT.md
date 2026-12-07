# DolphinOS 9.0 Alpha 10 用户实测四问题 — 源码诊断与修复报告

- 来源：用户 2026-11-19 13:36 在已发布的 Alpha 10 ISO 上实测报告四条。
- 范围：只做源码级诊断＋修复＋提交，未构建 ISO、未跑 QEMU（Alpha 11 复测正在并行占用）；下列每条都标了下一构建需在 QEMU 验的点。
- 提交（在 Alpha 11 修复 e7ec45c 之上，main 分支）：
  - Bug 1 网格：`3914d45`
  - Bug 2 电源：`ffd3559`
  - Bug 3 Bazaar：`09e6cb0`
  - Bug 4 媒体打开：`e30fe3e`

## Bug 1：大屏时桌面板块无法自动调整

- **根因**：网格布局把列数写死为 4。`apps/shell/ui/app-window.slint` 旧版卡片摆位用 `Math.mod(i, 4)` / `Math.floor(i / 4)`（旧 357–369 行一带），容器高度、系统卡与状态行位置也全按 `/4` 推导；Shell 窗口本身是全屏的（`apps/shell/src/main.rs:130` `set_fullscreen(true)`），所以换到 1920×1080 等大屏，网格仍只有 4 列贴在左侧、右侧大片空白。另外一份写死的 4 列在动画几何里：`apps/shell/src/logic.rs` 旧 `card_rect` 用 `idx % 4` / `idx / 4`。
- **修复**：列数改为随窗口宽度自适应——`.slint` 新增 `grid-cols` 属性（阈值链：n 列需 184＋(n−1)×176 px，2–12 列；1280→7 列、1920→10 列），`grid-rows`、容器高度、卡片坐标、系统卡/状态行位置全部改按列数推导；`logic.rs` 新增同阈值的纯函数 `grid_columns(width)` 并给 `card_rect`/`anim_frame` 加列数参数，动画定时器运行时读 UI 的 `grid-cols` 传进去，保证翻转替身起点与卡片实际位置一致。窗口全屏，所以 root.width 即屏幕宽度，换分辨率即时重排。
- **校验**：`cargo test -p dolphin-shell` 12 个单测全过（含新增 `grid_columns_adapts_to_width`，覆盖 320/536/712/1280/1920/2560/3840 各档与 card_rect 跟随列数）。
- **待 QEMU 验**：1920×1080 与 2560×1440 下桌面实际列数与留白；调序箭头、点卡打开动画起点在大列数下对位；小分辨率（1024×768→5 列）不溢出。

## Bug 2：关机和重启按键无反应

- **根因（两层叠加）**：
  1. 授权链缺失：按钮回调是接好的（`app-window.slint:403-404` → `main.rs` 旧 316-321 行），动作是 `loginctl poweroff|reboot`，其授权走 polkit（org.freedesktop.login1.power-off/reboot）。但 Alpha 10 的包清单里**根本没有 polkitd**（`git show ccb80ab:…/dolphinos.list.chroot` 无 polkit 任何条目；polkitd/pkexec 是 Alpha 11 为 Calamares 才加的），图形会话里也没有任何 polkit 认证代理（labwc autostart 未拉起 agent）——授权无从完成，loginctl 必然非零退出。
  2. 失败被吞：旧代码是 `let _ = Command::new("loginctl")…spawn()`，spawn 成功只代表二进制起来了，退出码从不检查、界面零反馈（对比打开设置走的 `spawn_app` 还会写状态行）。于是任何失败在用户眼里都是「点了没反应」。
- **修复**：
  - 镜像新增 `etc/polkit-1/rules.d/50-dolphin-power.rules`：本地会话主体对 power-off/reboot（含 multiple-sessions 与 ignore-inhibit 变体）直接放行 YES——单用户桌面系统的通行口径（polkitd 已在现行包清单内，规则开机即生效）。
  - Shell 改 `power_action()`：等命令结束并核对退出状态，loginctl 失败自动退到 `systemctl`，两者都失败把真实错误写进桌面状态行，不再静默。
- **校验**：`cargo check -p dolphin-shell` 通过。
- **待 QEMU 验**：Live 与装盘两态各点一次关机/重启，确认真关机/真重启；若仍失败，状态行会直接显示 loginctl 的报错原文，照着再定位（这正是本次把错误透出来的目的）。

## Bug 3：Bazaar 加载缓慢

- **根因**：镜像只做了「加源」没做「备数据」。`image/config/hooks/live/0110-bazaar-flathub.hook.chroot` 旧版只有 `flatpak remote-add`——它只写 /var/lib/flatpak 的源配置，不下载任何数据（Alpha 10 静态实读也只确认到 `[remote "flathub"]` 在位）。Bazaar 首启必须先把 Flathub 整份 appstream 目录（XML＋图标，数十 MB）下载并部署完才能列出应用，在虚拟机＋慢网络下这段时间就是用户感知的「加载缓慢」；镜像里没有预置任何 appstream 数据（check11 解包清单中 /var/lib/flatpak 下无 appstream 内容）。
- **修复**：0110 hook 在 remote-add 后增加 `flatpak --system update --appstream flathub`，构建期把目录数据预置进系统仓库，开机打开商店即可直接浏览；失败只警告不中断构建（构建环境无网络时最坏退回首启现拉，不让整轮构建陪葬）。
- **诚实说明**：预置消掉的是「首启现下载＋部署」这一大段；Bazaar/libappstream 首启解析目录、建本地缓存仍要几秒，属其自身行为，消不掉。另外构建机若在 chroot 阶段无外网，预取会失败并打警告——**下一构建时要专门看构建日志里有没有这条警告**，有警告说明预置没生效、需改走离线注入 appstream 文件的方式。
- **待 QEMU/构建验**：构建日志确认 appstream 预取成功（无警告）；ISO 里查 /var/lib/flatpak/appstream/flathub 有数据；Live 首启 Bazaar 计时并与 Alpha 10 对比。

## Bug 4：Video 和 Music 无法 GUI 打开文件

- **根因（三层叠加，两个方向都断）**：
  1. 文件管理器双击打不开：`apps/files/src/main.rs:140-155` 双击文件走 `xdg-open`，但 **xdg-utils 从未进包清单**（check11 的 filesystem.packages 共 988 个包，无 xdg-utils），二进制不存在，双击任何文件都是 spawn 失败。
  2. 关联缺失：就算 xdg-open 在，`dolphin-player.desktop` 旧版**没有 MimeType=、Exec 也没有 %F**，全镜像**没有任何 mimeapps.list**——没有任何关联能把媒体文件路由到播放器（系统里也没有别的播放器兜底）。
  3. 播放器自身没有 GUI 打开入口：播放列表只能来自命令行参数（`apps/player/src/main.rs:85` 收 args），界面上没有打开文件的按钮/对话框，列表为空时的提示语原文就是「可用命令行参数传入文件或目录」；且媒体过滤只有视频扩展名（`apps/player/src/logic.rs:8` VIDEO_EXTS），mp3/flac 等音频连参数/目录扫描都会被过滤——系统没有独立音乐应用，播放器本是唯一媒体播放器，音乐这条线等于没接。
- **修复**：
  - 包清单加 `xdg-utils`。
  - `dolphin-player.desktop`：`Exec=dolphin-player %F`，补全 17 种视频＋音频 MimeType。
  - 新增系统级 `etc/xdg/mimeapps.list`：上述类型默认全部指向 dolphin-player.desktop（已脚本核对与 desktop 的 MimeType 逐项一致）。
  - 播放器：新增 AUDIO_EXTS 并统一 `is_media()`（目录扫描/参数/浏览都认音频）；新增内置「打开文件」浏览面板（播放列表上方按钮展开：目录导航、上级目录、点文件即入列并播放），逻辑层 `list_media_dir()`（目录在前、媒体在后、滤隐藏与非媒体）带单测。
- **校验**：`cargo test -p dolphin-player` 5 个单测全过（含更新后的目录扫描含 mp3 断言与新增浏览列表测试）；desktop 与 mimeapps 两份类型清单一致性已核。
- **待 QEMU 验**：文件管理器双击 mp4 与 mp3 各一次，确认播放器被拉起且文件在列表里；从桌面/文件管理器右键「打开方式」类路径（如有）确认默认项是播放器；播放器内点「打开文件」浏览到目录、点文件能入列播放；gst 后端真解码播放不在本条范围（沿用既有后端验证口径）。
- **同类未报问题（未动，留待用户定）**：`dolphin-photos.desktop` 同样没有 MimeType=/%F——双击图片目前靠 xdg-utils 补装后能落到系统其他看图默认项的程度有限，照片关联建议下一轮一并补（本次按工单范围只修视频/音乐）。

## 总体验收清单（下一构建）

1. 构建日志：0110 hook 无 appstream 预取警告；dpkg 清单含 xdg-utils。
2. QEMU/VirtualBox：大屏（≥1920）桌面列数自适应；关机/重启真生效；Bazaar 首启计时对比；双击 mp4/mp3 与播放器内打开文件各走一遍。
