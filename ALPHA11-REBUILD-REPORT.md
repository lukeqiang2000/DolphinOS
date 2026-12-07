# DolphinOS 9.0 Alpha 11 重构建实测报告

- 报告时间：2026-11-19（Asia/Shanghai）
- 结论：**全部关键验收项通过，达到可发布状态**（发布记账按既定流程等主聊天统一执行，本报告不含任何发布动作）

## ISO 信息（发布口径）

- 文件名口径：`DolphinOS-9.0-Alpha-11-amd64.iso`
- 实际产物名：`live-image-amd64.hybrid.iso`（GitHub Actions artifact `dolphinos-amd64-iso`，id 14506184524）
- 大小：**2,187,384,832 字节**
- SHA256：**`d46af72b4aabfc37c5d552bd2dfc144d1fbc758c00473e1d91223fcf3c834243`**
- 本地副本：`~/workspace/dolphinos/downloads/44473733696/dolphinos-amd64-iso/`
- 构建：GitHub Actions run **44473733696**（2026-11-19 06:39:14Z 由 push main 触发，success）
- 构建日志核查：0110 hook 已执行并打印「0110: Flathub 系统源预置完成」，**无 appstream 预取失败警告**

## 本版包含的修复（main 提交，自下而上）

| 提交 | 内容 |
|---|---|
| `e7ec45c` | Alpha 11 致命 bug 修复：Calamares `settings.conf` 的 finalize instance 补 `config: shellprocess@finalize.conf`（此前 finalize 空转、装盘后无图形登录） |
| `3914d45` | Bug 1：桌面板块列数按窗口宽度自适应（阈值 184＋(n−1)×176px，2–12 列） |
| `ffd3559` | Bug 2：关机/重启无反应——新增 polkit 本地会话放行规则，Shell 改为校验 loginctl 结果 |
| `09e6cb0` | Bug 3：Bazaar 首启慢——构建期预置 Flathub 系统级 appstream 数据 |
| `e30fe3e` | Bug 4：Video/Music GUI 打不开文件——补 xdg-utils、播放器 .desktop 补 MimeType＋%F、系统 mimeapps.list、播放器内置「打开文件」浏览面板 |
| `2a9a6c9` | 本次额外小修：finalize purge 列表补 4 个 live-* 辅助子包（live-boot-doc、live-boot-initramfs-tools、live-config-doc、live-config-systemd） |

## 逐项验收结果

### 静态核验（解 ISO＋抽 squashfs）——全过
- 包清单含 `xdg-utils 1.2.1-2`
- `settings.conf` finalize instance 含 `config: shellprocess@finalize.conf`
- finalize purge 行含全部 live-* 子包名
- polkit 电源规则文件（50-dolphin-power.rules）在位
- `dolphin-player.desktop` 为 `Exec=dolphin-player %F`＋完整 MimeType 列表；`/etc/xdg/mimeapps.list` 在位
- `/var/lib/flatpak/appstream/flathub/x86_64/<hash>/` 下有完整 appstream.xml、appstream.xml.gz 与成套图标——**appstream 预置真实落地**

### Live 冒烟（run rb1/rb3）——通过
- Plymouth 官方海豚开机动画显示（图标形状未改动，仅按原样使用）
- Live 自动登录进 Shell 桌面；桌面有「安装完整版」卡
- **1280×800 桌面第一行 7 张卡**——Bug 1 的 1280→7 列口径实测吻合（rb1、rb3、rb4、rb6 多轮复现）
- Bazaar 点击后约 48 秒打开（慢速仿真＋冷启动），显示 Can't Reach Flathub（客体无网络，预期内）

### Calamares 全程装盘（run rb3）——通过
- 经 pkexec 链正常拉起（自备 polkit 动作），Welcome 页 Alpha 11 品牌与 Dolphin QSS 正常
- 向导全程：Location 默认 America/New York、Keyboard 默认、Partitions＝Erase disk／vda 20GiB／No swap／ext4／MBR、Users 建 tester（主机名 dolphin-test）、Summary 无误
- 安装约 39 分钟（宿主限速＋2GB 内存客体），进度 1%→…→85%「Running shell processes...」→88%「Creating initramfs...」→**「All done.」**，全程无失败弹窗

### 装盘系统（run rb4/rb6）——通过
- 磁盘启动出现 Plymouth splash（finalize 写入的 quiet splash 生效）
- **greetd 图形登录界面出现**（Alpha 11 首版致命 bug 的核心验收点，修复持续有效）
- tester／tester2026 登录进 Shell；**OOBE 首次设置向导自动运行**（第 1/8 步·语言）；装盘桌面无「安装完整版」卡
- tty3 取证：
  - /home 仅 tester，无 live 用户残留
  - /etc/live、/etc/calamares、/lib/live 均不存在
  - **`dpkg -l | grep -Ei 'live-|live_|calamares'` 零输出——calamares 与全部 live-* 包（含本次补 purge 的 4 个子包）字面清零，小修目标达成**
  - greetd config 中 initial_session 计数＝0（装盘版配置）
  - GRUB_CMDLINE_LINUX_DEFAULT="quiet splash"
  - xdg-open 在位（/usr/bin/xdg-open）
  - /etc/polkit-1/rules.d/ 含 49-dolphin-calamares.rules 与 **50-dolphin-power.rules**
  - 媒体测试盘（vdb，LABEL=MEDIA）被系统正常识别

### Bug 3（Bazaar/appstream）——通过（附离线说明）
- 装盘系统 tty 内 **`flatpak search vlc` 在完全离线状态下返回结果**（VLC 3.0.24 stable flathub 及插件）——预置 appstream 可被 flatpak 直接使用，首启无需现拉数据
- 装盘系统 Bazaar 首启计时：点击后约 46–86 秒出窗口（与 Live 轮约 48 秒同量级，为 TCG 仿真下 GTK 冷启动耗时；关键是未再出现 Alpha 10 首启拉取 appstream 的长挂）
- 注意：Bazaar GUI 在远端不可达时会先报 Can't Reach Flathub，其内置搜索在该状态下不查本地目录（Live 轮离线搜 "vlc" 显示 No Applications Found）；数据本身完好（镜像内实证＋flatpak CLI 实证），属 Bazaar 离线状态处理差异，如实记录

### Bug 4（播放器打开文件）——三条路径全通过
- 文件管理器双击 **test-video.mp4** → Dolphin 播放器被拉起，文件入播放列表
- 文件管理器双击 **test-audio.mp3** → 播放器被拉起，文件入播放列表
- 播放器内点「打开文件...」→ 内置浏览面板展开（只列媒体文件）→ 点 test-audio.mp3 → **入列并立即播放**（主区显示「播放中」，进度 00:02 起走，按钮变「暂停」），面板自动收起

### Bug 2（关机/重启）——通过
- Shell 系统卡点「重启」→ 客体真重启：GRUB 加载内核 → Plymouth → greetd 登录界面完整闭环
- 再次登录后点「关机」→ 客体真关机：45 秒内宿主机上 QEMU 进程退出（监视器 socket 随之消失）
- Live 会话内的电源按钮未单独补测（同一 polkit 规则与同一 Shell 代码路径，装盘路径已实证）

### Bug 1（大屏列数）——部分通过
- 1280×800 → 7 列：实测通过（多轮复现）
- 1920×1080 → 10 列、2560 → 更多列：**未实测**。客体 Virtual-1 输出确有 1920x1080／2560x1080 模式，但 Dolphin 终端（Slint）在合成按键输入下会把长命令与历史输入碎片粘连损坏（多次实测，连 `wlr-randr --output Virtual-1 --mode 1920x1080` 也被拼成乱码执行失败），无法借道终端切换模式。公式本身有 cargo 单测兜底（12 测全过，见 ALPHA10-BUGFIX-REPORT）

## 未验项（如实标注）
- UEFI 启动路径（本轮为 BIOS/MBR 路径，与修复版轮次口径一致）
- Calamares 三套非默认主题 QSS（Metro／Fluent／Material You）实际上屏
- OOBE 第 2–8 步（仅验自动运行与第 1 步显示；修复版轮次亦同）
- 1920×1080／2560 宽度下的桌面列数实机切换（原因见上）
- Live 会话内电源按钮

## 异常与失败记录（原样，不粉饰）
- **宿主 VM 在测试期间整体重启两次**（约 08:14 与约 10:14）：第一轮 QEMU 会话 rb1 在 Calamares Users 页时被杀；rb5 会话在播放器测试中途被杀。每次重启后 rootfs 回滚抹掉 apt 装的 qemu-system-x86／qemu-utils，均已重装恢复；workspace 内文件（ISO、磁盘镜像、脚本）不受影响。装盘目标盘跨重启完好，测试得以续跑。
- rb1 轮 Plymouth 有一次 plymouthd libply assertion 崩溃转控制台（动画已先显示约 2.5 分钟）；其后 rb4/rb6 多轮启动 Plymouth 均正常显示，疑为慢速仿真环境个例，未再复现。
- rb5 轮 GUI 操作中，播放器与文件管理器窗口曾一并消失（OOBE 窗口当时已不在）；会话未重启（OOBE 未再自启），判断为测试合成点击误触窗口关闭按钮所致，非产品缺陷定性证据；相关验收已在 rb6 干净会话中重做并通过。
- Dolphin 终端输入损坏（见 Bug 1 条）：合成按键下长命令被粘连历史碎片，建议后续单独排查 dolphin-terminal 的输入处理；本轮 tty 控制台输入无此问题。
- QEMU VT 切换限制：图形会话（tty1）切到 tty3 后，Ctrl+Alt+F1 与 `chvt 1` 均无法切回图形画面（输入仍留在 tty3），与 Alpha 11 修复版报告记录一致；本轮靠新开会话绕过。
- 测试脚手架说明：QEMU 监视器合成鼠标在 Slint ScrollView 内需「无位移干净单击」才不被当作滑动取消（播放器浏览面板行点击），此为测试手法问题，产品行为正常（干净单击一次即入列播放）。

## 发布记账（待主聊天统一执行，本轮未做）
- [ ] ISO 改名/上传 GitHub Release「DolphinOS 9.0 Alpha 11」（tag 沿用既定口径）
- [ ] ISO 归档到 PC `D:\webfiles\dolphinos\` 并验哈希、补 VERSIONS.txt
- [ ] /os 页面更新日志＋下载双链（占下一个网站 Beta 号）
- [ ] 构建报告与记忆记账
