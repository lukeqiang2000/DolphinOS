# DolphinOS Alpha 8 打包报告

日期：2026-11-17。范围：合并开机体验层（boot-experience 分支）、修复 Alpha 7 实测的登录屏启动失败、构建 Alpha 8。

## 结论先说

- **Alpha 8 已构建成功，以 run `44121243229`（提交 `29b11c1`）的产物为准**：ISO 1,918,316,544 字节，SHA256 `d26385cf16be385ff46e24c0e3750c3cdc48fa9b58299aea13b4509511387f7f`，VM 校验副本在 `~/workspace/dolphinos/downloads/44121243229/`。
- **登录屏修复已进镜像并经静态实读确认**：greetd 的 default_session 改为 `/usr/bin/cage -s -- /usr/bin/dolphin-greeter`，cage 0.3.1-1 已装进镜像；本地冒烟实证 cage 能给 greeter 提供显示环境、Alpha 7 的报错消失（见「cage 冒烟验证」）。
- **首建（run 44111933531）产物作废、勿用**：镜像实读发现 config.toml 被 0090 hook 追加了一节重复的旧版 `[default_session]`，TOML 解析失败、greetd 会起不来。已定位修复并重建（见「首建作废与修复」）；作废产物目录里放了 `DEFECTIVE-DO-NOT-USE.txt` 标记。
- **开机体验层已随本版首次进镜像**：GRUB 海豚主题、Plymouth 海豚动画、Live 自动登录、软件光标四项均在镜像内实读在位（见「ISO 校验」）。
- **真机/VirtualBox 试跑未验证**：按分工由用户本人试跑；greeter 在真实 greetd 下的端到端登录仍是首次真机验证项。

## 提交与构建

main 提交链（均已推送 github.com/lukeqiang2000/DolphinOS）：

| 提交 | 内容 |
|---|---|
| `c43c059` | 开机体验层：GRUB 海豚主题 + Plymouth 海豚动画 + Live 自动登录（boot-experience 分支，本次快进合并进 main） |
| `0db494e` | dolphin-session 强制软件光标 WLR_NO_HARDWARE_CURSORS=1（同上） |
| `aad8613` | Alpha 8：greeter 改由 cage 托管（config.toml + 包列表 + ci-build.sh 版本注释） |
| `29b11c1` | Alpha 8 修复：0090 hook 的 greetd 双保险串同步为 cage 形式 |

构建（同一工作流 build-iso.yml，各只触发一次）：

| run | 提交 | 结果 | artifact |
|---|---|---|---|
| 44111933531 | aad8613 | success（26 分 39 秒）但产物有缺陷，**作废** | id 14342064870，zip 1,906,214,564 字节 |
| **44121243229** | **29b11c1** | **success（34 分 09 秒），正式产物** | **id 14348416605，zip 1,906,213,089 字节** |

两次构建的 CI 日志里 FEATURE_WEBKIT_RESULT=OK、FEATURE_GST_RESULT=OK 均确认（browser 的 webkit 版、player 的 gst 版二进制进镜像）。

## 改动清单

1. **合并 boot-experience → main**：快进合并（183e97b..0db494e），无冲突。GRUB 主题文件、Plymouth 接线、greetd 的 `[initial_session]`、`dolphin-session` 的软件光标开关随合并入 main，并确认在位。
2. **登录屏修复（核心）**：
   - `image/config/includes.chroot/etc/greetd/config.toml`：default_session 的 command 改为 `/usr/bin/cage -s -- /usr/bin/dolphin-greeter`，user 仍为 `_greetd`；initial_session（Live 自动登录直达 dolphin-session）一字未动。文件头注释写清了为什么要套 cage。
   - `image/config/package-lists/dolphinos.list.chroot`：新增 `cage`、`adwaita-icon-theme`（后者按 CURSOR-FIX-REPORT 的建议显式声明，原靠传递依赖带入）。
3. **0090 hook 同步修复**（首建作废后）：`image/config/hooks/live/0090-dolphin-session.hook.chroot` 里双保险的 grep 串与兜底追加内容同步改为 cage 形式，并加注释写明「改 default_session 命令时两处必须同步改」。
4. **版本戳**：全仓核查后确认——**镜像内没有统一的数字版本戳**：没有 os-release 覆盖、没有版本文件，品牌素材（GRUB 条目、splash、Plymouth 帧图）只写「Alpha」不带数字；「Alpha 7」字样只出现在注释里。本次把描述当前构建的 `image/ci-build.sh` 文件头注释改为 Alpha 8；工作流、rc.xml 等处的「Alpha 7 起/Alpha 7：」属历史沿革注释，保留未动。版本身份实际由 ISO 文件名与 PC 侧 VERSIONS.txt 承载（落地环节处理）。

## cage 方案核实依据

- **Debian sid 有 cage 包**：packages.debian.org 实查 sid 为 cage 0.3.1-1（amd64），「Kiosk compositor for Wayland」，依赖 libwlroots-0.20；镜像内 dpkg status 与 filesystem.packages 也实读确认 cage 0.3.1-1 已装。
- **参数以实证为准**：cage(1) 手册页（manpages）与本机 cage 0.1.5 的 `-h` 输出一致：`-s` = Allow VT switching（允许 Ctrl+Alt+Fn 切换虚拟终端，登录屏出问题时能切 tty 排查）；`--` 为应用参数分隔符；用法 `cage [OPTIONS] [--] APPLICATION`。greetd 托管图形 greeter 用 cage 是 gtkgreet/regreet 等的通行做法。
- **为什么不用备选（labwc 托管）**：cage 在 sid 可用且冒烟通过，未触发备选条件。

## cage 冒烟验证（本机 Ubuntu 24.04，cage 0.1.5 + 本地编译的 dolphin-greeter）

- **对照组**：裸跑 `dolphin-greeter --demo`（清掉 WAYLAND_DISPLAY/WAYLAND_SOCKET/DISPLAY），逐字复现 Alpha 7 实测报错：`neither WAYLAND_DISPLAY nor WAYLAND_SOCKET nor DISPLAY is set` + `No backends configured`，进程立即退出。证明本地二进制与故障同源、对照有效。
- **实验组**：`WLR_BACKENDS=headless` 下跑 `cage -s -- dolphin-greeter --demo`：greeter 不再报显示环境错误，正常进入事件循环并持续运行满 12 秒（被 timeout 终止，rc=124）。日志里只有 headless 环境的无害噪声（无 GPU 的 drm/EGL 探测警告、无 session bus 的提示，以及强杀时 cage 的收尾断言），greeter 本体零报错。
- **口径说明**：本机 cage 是 Ubuntu 的 0.1.5、镜像里是 sid 的 0.3.1，`-s` 语义两边一致（手册与源码分析互证）；冒烟只证明「合成器能把显示环境给到 greeter」，不等于真实 greetd 登录链已通——那要真机试跑。

## cargo test

合并与改动后在 apps/ 跑全量 `cargo test --workspace`：**51 passed / 0 failed**，与 Alpha 7 时一致（browser 6、config 6、files 4、greeter 5、oobe 3、photos 3、player 4、settings 4、shape 6、shell 6、terminal 4）。

## 首建作废与修复（如实记录）

- 首建 run 44111933531 的 ISO 校验时发现：镜像内 `/etc/greetd/config.toml` 末尾多出一整节 `[default_session]`（内容是 Alpha 7 的裸 greeter 命令），全文出现两个同名表，`tomllib` 解析直接失败——这份 ISO 拿去启动，greetd 读不了配置，登录链根本起不来。
- 根因：0090 hook 有一段「双保险」：grep config.toml 里有没有 `command = "/usr/bin/dolphin-greeter"`，没有就追加一节。它是按 Alpha 7 的命令串写的；Alpha 8 的命令变成 cage 形式后 grep 不中，hook 便把旧节追加了上去。Alpha 7 时代命令串一致，这颗雷一直没响。
- 修复：提交 29b11c1 把 hook 的 grep 串与兜底追加内容同步为 cage 形式并加警示注释；重建 run 44121243229 后实读复核：`[default_session]` 恰好一节、TOML 解析通过。
- 教训：凡是「按固定文本匹配再补丁」的 hook，都是配置改名/改形时的暗雷；以后改会话命令先全仓搜旧串。

## ISO 校验（修复版 run 44121243229，逐项实读）

校验方法：gh run download 取 artifact 到 VM workspace；pycdlib（tools-venv）提 ISO 内 /live 与 /boot/grub；本地 squashfs-tools 4.6.1 的 sqfscat/unsquashfs 实读 squashfs。校验中间物已删。

| # | 校验项 | 结果 |
|---|---|---|
| ① | /etc/greetd/config.toml | **通过**：tomllib 解析 OK；default_session 恰好一节，command = `/usr/bin/cage -s -- /usr/bin/dolphin-greeter`、user = `_greetd`；initial_session 在位（command = /usr/local/bin/dolphin-session、user = user）；terminal vt = 1 |
| ② | cage 二进制 | **通过**：/usr/bin/cage 在位；filesystem.packages 与 dpkg status 均确认 cage 0.3.1-1 已装；adwaita-icon-theme 51.0-1 亦确认已装 |
| ③ | Plymouth dolphin 主题 | **通过**：dolphin.plymouth、dolphin.script、frame-00..11 共 12 帧齐全；/etc/plymouth/plymouthd.conf 为 Theme=dolphin |
| ④ | GRUB 主题 | **通过**：/boot/grub/live-theme/theme.txt 与 9 张 select_*.png 切片在位；splash.png 在位（44,233 字节）；grub.cfg 主条目为「DolphinOS Alpha (amd64)」、内核行含 `boot=live components live-config.noautologin quiet splash`，安全模式条目为「DolphinOS Alpha (amd64 安全模式)」 |
| ⑤ | 软件光标开关 | **通过**：/usr/local/bin/dolphin-session 第 28 行 `export WLR_NO_HARDWARE_CURSORS=1` |
| ⑥ | 9 个自研二进制 | **通过**：dolphin-shell/settings/greeter/files/terminal/browser/player/photos/oobe 全在 /usr/bin |

## 未验证 / 风险（明确标注）

- **greeter 端到端未联调（首要项）**：真实 greetd 拉起 cage+cage 里 greeter 与 greetd 的 IPC 问答、输密码后 start_session 进桌面，要等用户试跑 Alpha 8 才知道；冒烟只覆盖了「显示环境初始化」这一层。
- **cage 在真实显示后端下未验**：冒烟用的是 wlroots headless 后端；VirtualBox（VMSVGA）/真机的 DRM 后端下 cage 的渲染初始化、与 seatd/logind 的 seat 获取，均未实测。若 cage 在 VM 里渲染失败，登录屏仍可能黑屏——排查路径：切 tty 看 `journalctl -u greetd` 与 cage 输出。
- **开机体验层真机表现未验**：GRUB 主题实际版式与中文字形、splash 实际出图、Plymouth 动画播放与「动画→登录」交接黑闪、Live 自动登录的单次语义与登出回登录屏，均沿用 BOOT-EXPERIENCE-REPORT 的未验证清单，等试跑。
- **webkit/gst 只到编译通过**：browser 内嵌渲染、player 真播放未在真机运行验证（与 Alpha 7 同口径）。
- **ISO 落地未做**：按分工由主代理建落地收尾（PC 下载/校验/入 D 盘存档）；数据备好：run 44121243229、artifact id 14348416605（zip 1,906,213,089 字节）、ISO 1,918,316,544 字节、SHA256 `d26385cf16be385ff46e24c0e3750c3cdc48fa9b58299aea13b4509511387f7f`。
