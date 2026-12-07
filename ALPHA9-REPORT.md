# DolphinOS Alpha 9 报告

**日期：** 2026-11-18
**提交链：** `29b11c1`（Alpha 8）→ **`a66b117`**（Alpha 9，单提交，25 个文件，+231/−48）→ **`f138a4d`**（Alpha 9 补丁：补上漏掉的 xwayland 包名行，见 §5.3）
**构建：** GitHub Actions run **44201283733**（成功，32 分 56 秒；第一版 run 44194721419 成功但缺 xwayland，已作废，见 §5.3）
**ISO（正式版）：** **1,928,970,240 字节**，SHA256 **`af8daa2afe320919ea65e449ae0047e6c79b3f9a36a40ee465fb28a6bd391b43`**
**Artifact：** `dolphinos-amd64-iso` id **14383717119**，zip **1,916,868,464 字节**，未过期
**状态：** 全部校验通过；等用户试跑（下载落地仍等用户 gopeed 自下载、由主代理另行收尾，本任务不做 PC 落地）

---

## 1. 用户试跑报告（Alpha 8，2026-11-18 05:57–05:58）

用户在 VirtualBox（vmwgfx/SVGA3D，远程串流截图）试跑 Alpha 8，报告 6 项：

| # | 问题 | 截图 |
|---|---|---|
| 1 | 开机停在 GRUB 菜单等选择，应自动进入、不显示菜单 | 图 1 |
| 2 | GRUB 第二条目与第三行中文显示为方框问号 | 图 1 |
| 3 | 自研软件无法打开，只能打开 foot 终端（foot 另有 locale 非 UTF-8 警告） | 图 3 |
| 4 | 桌面什么也没有：纯蓝底＋光标，无卡片无顶栏 | 图 2 |
| 5 | 在桌面点 exit 报错：掉出 cage/labwc 日志 | 图 4 |
| 6 | DolphinOS 图标太丑（图 1 的线条海豚标志） | 图 1 |

已确认的正面项（勿回归）：GRUB 海豚主题渲染正常；Live 自动登录进了桌面；光标可见（软件光标生效）；foot 能开能打字。

截图在 `~/workspace/user/files/`：`BC8A5F0D-…jpg`（GRUB）、`92BB333D-…jpg`（空桌面）、`30781662-…jpg`（foot）、`8465BCD8-…jpg`（exit 日志）。

---

## 2. 逐项根因与修复

### 2.1 GRUB 菜单停留（问题 1）

- **根因（实证）：** Alpha 8 ISO 的 `/boot/grub/config.cfg` 里没有任何 `set timeout` 行，GRUB 默认等 5 秒才进默认条目。
- **修复：** 模板 `image/config/bootloaders/grub-pc/grub.cfg` 顶部加 `set timeout_style=hidden`＋`set timeout=1`（隐藏菜单、留 1 秒恢复窗口）；`0010-grub-branding.hook.binary` 同步加双保险——最终 grub.cfg 缺 timeout 两行时强制插入（幂等，已在合成的 pre-hook 文件上实测）。
- **可恢复性：** 1 秒窗口内按住 **Shift（BIOS）或 Esc（UEFI）**可调出菜单；超时即自动启动默认条目。UEFI/BIOS 双路不受影响（timeout 机制与平台无关）。

### 2.2 菜单中文方框（问题 2）

- **根因（实证）：** 模板含中文标签 4 处（高级安装选项、工具...、UEFI 固件设置、校验启动介质完整性）；0010 hook 只把 fail-safe 换成「安全模式」，中文仍进菜单；GRUB 主题字体 Unifont 无 CJK 字形，故全是方框。syslinux_common 三模板已是英文，无需改。
- **修复：** 4 处标签全改英文（Advanced install options...、Utilities...、UEFI Firmware Settings、Verify boot medium integrity）；fail-safe → `Safe Mode`；模板内中文注释也一并改英文。**不给 GRUB 塞中文字体**（任务口径）。
- **验证：** 模板文件 `grep -cP '[^\x00-\x7F]'` = 0（零非 ASCII）。构建产物里再实读最终 grub.cfg 确认（见 §5 新增项）。

### 2.3＋2.4 Shell 未显示、自研软件打不开（问题 3、4）

- **诊断（实证）：**
  - 本机装 labwc 0.7.1＋swaybg＋grim＋xwayland，`cargo build -p dolphin-shell` 后 WLR_BACKENDS=headless 跑 labwc＋仓库 autostart：labwc、swaybg、dolphin-shell 进程全在，grim 截图显示 **Shell 正常渲染**（28px 顶栏＋时钟、8 张卡片、系统板块卡）。**Shell 代码＋autostart＋labwc 组合本身没问题**。
  - ISO 内核查（Alpha 8 squashfs 提取）：`/etc/xdg/labwc/autostart` 与仓库逐字一致；release 版 dolphin-shell 24,540,360 字节、stripped、仅需 libfontconfig/libc/libm/libgcc_s；镜像内 libEGL/libGLESv2/libwayland-client、dejavu/droid/noto 字体全在。**故 VM 里 Shell 一次都没出现，最可能原因是启动时崩溃／竞态，而非缺库缺字体**；确切原因须靠 Alpha 9 的启动器日志定位（VM 的 `/tmp/dolphin-shell.log`）。
  - release 二进制本地跑不了：sid 构建的二进制需 GLIBC_2.43，Ubuntu 24.04 只有 2.39。本地只能测 debug 版。
- **修复：**
  1. **全屏兜底**（`apps/shell/src/main.rs`）：`AppWindow::new()?` 后加 `ui.window().set_fullscreen(true)`。Alpha 8 浮动窗口 1280x800 一次都没出现，全屏是最彻底的兜底——窗口不再依赖合成器摆放，在任何分辨率下都完整可见；顶栏与卡片仍在 Shell 内部绘制。
  2. **启动器＋日志**（新建 `image/config/includes.chroot/usr/local/bin/dolphin-shell-launcher`，755）：最多 3 次尝试、快速失败（<10 秒）隔 2 秒重试、每次记开始时间／退出码／运行时长到 `/tmp/dolphin-shell.log`（Shell 自身输出也追加到同一文件）；稳定运行 ≥10 秒后退出视为正常结束不再重拉。autostart 改走启动器。本地替身实测：秒退 shell 重试 3 次后 rc=1、日志完整；稳定跑 12 秒的 shell 只跑 1 次、rc=0 正常结束。
  3. **全屏策略说明：** 本机 labwc 0.7.1 headless 下 `set_fullscreen(true)` 已置 `is_fullscreen=true`（Slint 侧确认），但截图仍带 labwc 标题栏、未全屏——原因未定（可能是 labwc 0.7.1 headless 不响应全屏请求；镜像内 sid labwc 为 **0.20.3**，行为可能不同）。用 cage（强制全屏）跑同一 debug Shell：截图全屏无标题栏、渲染正常，证明 Slint/winit 全屏请求本身无误。labwc 文档（镜像内 rc.xml.all）没有 Fullscreen 动作，只有 Maximize/ToggleMaximize，故不加 rc.xml 窗口规则（最大化会保留标题栏且与全屏状态交互未验证）。**最终判定等用户试跑**：若 labwc 0.20.3 仍不响应，Shell 仍是浮动窗口、但启动器保证它至少出现且可从卡片拉起其余应用。
  4. **全屏后的可达性：** 全屏后 labwc 根菜单（右键桌面）不可达；Shell 自带终端／文件／设置卡片＋Super+Shift+Enter 的 foot 兜底仍可用（autostart 保留 foot 绑定，见 §2.5 补充）。
- **未做：** Shell 的 layer-shell 贴附仍是已知未做项（不在本次范围）。

### 2.5 exit 报错与 cage 日志糊屏（问题 5）

- **根因（实证）：**
  - 图 4 日志：libseat 连 /run/seatd.sock 权限拒绝后回落 logind 成功开 seat；DRM 后端 vmwgfx 初始化成功（8 CRTC、16 planes）、EGL 1.5、GLES2 渲染器 SVGA3D（Mesa 26.2.6-1）；随后红字 `Cannot find Xwayland binary "/usr/bin/Xwayland"`、`Cannot create XWayland server`；末尾乱码行含 `Protocol error 7` 与 `handle for plane 0: Invalid argument`。
  - **缺 XWayland A/B 实证（本机 cage 0.1.5）：** 有 XWayland 时 cage 带 /bin/sleep 5 跑满 5.026 秒 rc=0；藏起 /usr/bin/Xwayland 后仍跑满 5.026 秒 rc=0，只多两行 ERROR 日志。**在 0.1.5 里缺 XWayland 不是致命的**；但镜像内是 sid cage 0.3.1，行为可能不同，且 X11 客户端本来就需要它。
  - plane 0 错误最可能是 cage 死亡后的 teardown 噪声（labwc 在同一 vmwgfx 上 atomic 正常），未实证。**不假称已在真机验过。**
  - 「点 exit」的实际路径：labwc 根菜单（右键桌面）→ Exit；退出 labwc 后会话结束，cage 的 stderr 日志直接显示在 VT 上——这是 cage/labwc 退出后把终端还给 greetd 的正常现象，不是崩溃本身。Alpha 8 的问题是**登出后 cage 起不来、登录屏没出现**，而非 exit 本身。
- **修复：**
  1. **包列表加 `xwayland`**（`image/config/package-lists/dolphinos.list.chroot`）：cage 启动时创建 XWayland 服务，`Cannot create XWayland server` 不再出现；X11 客户端也需要它。
  2. **新建 `image/config/includes.chroot/usr/local/bin/dolphin-greeter-session`（755）：** 登录屏包装——cage 首启失败时改 `WLR_DRM_NO_ATOMIC=1`（legacy modesetting，绕过 vmwgfx atomic 提交失败）重试一次，两次都失败睡 5 秒再退出（防 greetd 重拉刷屏）；导出 LANG=C.UTF-8；日志 `/tmp/dolphin-greeter-session.log` 与 `/tmp/dolphin-greeter.log`。greetd config.toml 的 default_session 改走它（注释同步说明 Alpha 9 原因）；0090 hook 的 grep 串与兜底内容同步为新包装命令（Alpha 8 首建重复节事故教训）＋新增两个新脚本的 chmod +x 兜底。本地替身实测：cage 两次失败 → 重试带 NO_ATOMIC → 睡 5 秒 → rc=1；cage 成功 → rc=0。
  3. **退出不糊屏：** 包装脚本把 cage 的 stderr 重定向到 `/tmp/dolphin-greeter.log`，cage/labwc 的日志不再直接刷到 VT 屏幕；登出后 greeter 重新拉起（或失败时 5 秒后退出、greetd 按自身策略处理）。

### 2.6 图标重做（问题 6）

- **旧版问题：** 线条海豚（仅描边＋10% 透明填充），在深蓝底上单薄，用户原话「太丑」。
- **新版（自有素材、未盗用他人商标图）：** 同一套 OUTLINE 控制点改**实心渲染**——身体纵向渐变（浅顶 #eaf4ff → #b9d9ff → 深底 #7fb2f5）、白色腹斑（50% 透明椭圆、轮廓裁剪）、深色描边 #1c4f9e 定形、实心胸鳍（#8fbdf7＋描边）、深色眼睛 #123a6b＋白点高光、嘴线。SVG 与 Plymouth 帧由 `image/boot-assets/generate.py` 一并重生成（同一轮廓控制点，保证两处长得一致）。
- **目检：** CairoSVG 渲染新 splash.svg（`alpha9-previews/splash-new.png`）与 frame-03/frame-00（`alpha9-previews/frame-03-new.png`、`frame-00-new.png`）均已目检通过——实心海豚、腹斑、眼睛、胸鳍、气泡俱全。frame-00/06 文件偏小（12KB vs 其余 ~50KB）只是未旋转帧压缩率更高，内容正常。
- **预览图：** `~/workspace/dolphinos/alpha9-previews/`（splash-new.png、frame-03-new.png、frame-00-new.png），供用户看；不进 ISO 仓库。

### 2.7 顺带小修：foot locale 警告（问题 3 附带）

- **根因（实证）：** 镜像内 `/etc/default/locale` 确实存在（LANG=C.UTF-8），但 `common-session` 根本不含 pam_env 行（只有 pam_permit/pam_deny/pam_umask/pam_unix/pam_systemd），greetd 会话从不读它，故会话实际跑在 locale 'C'。
- **修复：** `dolphin-session` 开头加 `export LANG=C.UTF-8`（附 PAM 缺 pam_env 的注释），覆盖整个图形会话；greeter 包装脚本同样导出。

---

## 3. 改动清单（提交 a66b117，25 个文件）

| 文件 | 改动 |
|---|---|
| `image/config/bootloaders/grub-pc/grub.cfg` | 顶部 `set timeout_style=hidden`＋`set timeout=1`；4 处中文标签改英文；中文注释改英文 |
| `image/config/hooks/live/0010-grub-branding.hook.binary` | fail-safe → `Safe Mode`；最终 grub.cfg 缺 timeout 两行时强制插入（幂等） |
| `image/config/package-lists/dolphinos.list.chroot` | 新增 `xwayland` |
| `image/config/includes.chroot/usr/local/bin/dolphin-session` | 加 `export LANG=C.UTF-8` |
| `image/config/includes.chroot/usr/local/bin/dolphin-greeter-session`（新建，755） | 登录屏包装：cage 失败改 WLR_DRM_NO_ATOMIC=1 重试、两次失败睡 5 秒再退出、日志 |
| `image/config/includes.chroot/usr/local/bin/dolphin-shell-launcher`（新建，755） | Shell 启动器：最多 3 次、快速失败重试、记日志 |
| `image/config/includes.chroot/etc/xdg/labwc/autostart` | Shell 改走 `/usr/local/bin/dolphin-shell-launcher &` |
| `image/config/includes.chroot/etc/greetd/config.toml` | default_session 改 `/usr/local/bin/dolphin-greeter-session` |
| `image/config/hooks/live/0090-dolphin-session.hook.chroot` | grep 串与兜底内容同步为新包装命令；新增两个新脚本的 chmod +x 兜底 |
| `apps/shell/src/main.rs` | import 加 `ComponentHandle`；`AppWindow::new()?` 后加 `ui.window().set_fullscreen(true)` |
| `image/boot-assets/generate.py` | 标志改实心渲染（渐变＋腹斑＋描边＋实心鳍＋眼＋高光）；SVG 与帧同款 |
| `image/config/bootloaders/splash.svg` | 重生成（新标志） |
| `image/config/includes.chroot/usr/share/plymouth/themes/dolphin/frame-00..11.png` | 重生成（新标志，12 帧） |
| `image/ci-build.sh` | 文件头注释改 Alpha 9 |

---

## 4. 本地验证（构建前已完成）

- **cargo test --workspace：51/51 通过**（与 Alpha 8 持平）。
- **cargo build -p dolphin-shell：** 通过；headless 下 labwc＋autostart 组合截图显示 Shell 正常渲染（28px 顶栏＋时钟、8 张卡片、系统板块卡）。
- **cage 冒烟：** 同一 debug Shell 在 cage headless 下全屏渲染正常（无标题栏），证明 Slint/winit 全屏请求本身无误；本地 labwc 0.7.1 headless 不响应全屏是该版本的 quirk（镜像内 labwc 0.20.3，待用户试跑确认）。
- **启动器替身实测：** 秒退 shell → 3 次重试、rc=1、日志完整；稳定 12 秒 shell → 1 次、rc=0。
- **greeter 包装替身实测：** cage 两次失败 → 带 NO_ATOMIC 重试 → 睡 5 秒 → rc=1；cage 成功 → rc=0。
- **0010 hook 实测：** 合成的 pre-hook grub.cfg 上跑过——条目变「DolphinOS Alpha (amd64 Safe Mode)」、无 fail-safe/Live system 残留、timeout 两行在位、二次运行不重复插入。
- **grub.cfg 模板：** 零非 ASCII（`grep -cP '[^\x00-\x7F]'` = 0）。
- **新标志目检：** splash-new.png、frame-03-new.png、frame-00-new.png 均已看过，见 §2.6。
- **脚本语法：** 两个新包装脚本 `sh -n` 通过；0090 hook `sh -n` 通过；config.toml 经 tomllib 解析通过（三节齐全）。
- **注意：** 同一消息批次内编辑与 exec 存在竞态（两次实测：generate.py 首次运行报了已删掉的 line_width 参数、grub.cfg grep 在编辑落盘前读到旧内容）；复核时以磁盘最终状态为准。

---

## 5. 构建与 ISO 校验

### 5.1 第一版构建（run 44194721419，提交 a66b117）

- **结果：** success，24 分 5 秒；artifact `dolphinos-amd64-iso` id **14379932583**，zip **1,906,059,945 字节**，未过期。
- **ISO：** **1,918,103,552 字节**，SHA256 **`6494b01f1f1265d5b08319ca27042f6b69a324227805f9b913548cf589d1c4b8`**。VM 校验副本在 `~/workspace/dolphinos/downloads/44194721419/`（解包核验目录 `check9a/`，内含 filesystem.squashfs 与 rootfs-full 全量解包）。
- **CI 日志：** FEATURE_WEBKIT_RESULT=OK、FEATURE_GST_RESULT=OK；cargo test（dolphin-shape）6 passed。
- **六项实读（Alpha 8 同套路）：全部通过**
  1. config.toml 经 tomllib 解析 OK：三节（terminal vt=1、default_session、initial_session）齐全；`[default_session]` 恰好一节且命令为 `/usr/local/bin/dolphin-greeter-session`、user `_greetd`；`[initial_session]` 在位。（注：文件内 `[default_session]` 字符串出现两次，另一次在注释「Alpha 8 首建的重复 [default_session] 事故教训」里，不影响解析。）
  2. cage 0.3.1-1、adwaita-icon-theme 51.0-1、labwc 0.20.3-1 均在 dpkg status 在位。
  3. Plymouth dolphin 主题描述符＋脚本＋12 帧齐全（帧大小与新生成文件逐字节一致：12182/49760/51114/51115/51095/49670/12295/49862/51289/51417/51294/49975），plymouthd.conf 为 Theme=dolphin；GRUB 主题 theme.txt 与 9 张 select_*.png 切片在位；splash.png 在位，**42,276 字节**（Alpha 8 为 44,233 字节——新标志已进镜像）。
  4. grub.cfg 主条目为「DolphinOS Alpha (amd64)」、内核行含 `boot=live components live-config.noautologin quiet splash`，安全模式条目为「DolphinOS Alpha (amd64 Safe Mode)」。
  5. dolphin-session 含 `WLR_NO_HARDWARE_CURSORS=1`（第 28 行）与 `LANG=C.UTF-8`（第 34 行）。
  6. 9 个自研二进制全在 /usr/bin（greeter 23,946,448、shell 24,540,360、settings 23,807,176、files 23,631,048、terminal 21,091,472、browser 23,532,744、player 21,378,216、photos 21,705,864、oobe 24,351,944 字节）。
- **新增项实读：**
  - grub.cfg 含 `timeout_style=hidden`＋`timeout=1`，且**零非 ASCII 字符**（`grep -cP '[^\x00-\x7F]'` = 0）；全部菜单标签英文 —— 通过
  - 新标志文件在位（splash.png 42,276 字节≠ Alpha 8 的 44,233；12 帧均为新版大小）—— 通过
  - xwayland 在 dpkg status 在位（/usr/bin/Xwayland 存在）—— **失败，见 §5.3**
  - 两个新包装脚本在位且可执行（dolphin-greeter-session 1,889 字节、dolphin-shell-launcher 1,500 字节，均为 rwxr-xr-x）—— 通过
  - shell 全屏代码在源码在位（`set_fullscreen(true)`，提交 a66b117 内）—— 通过
  - autostart 内容已核对（swaybg 蓝底＋`/usr/local/bin/dolphin-shell-launcher &`＋心跳）—— 通过

### 5.2 第一版构建的其余核查

- `/live/filesystem.packages` 已提取（`check9a/iso/filesystem.packages`）；grub.cfg 与 config.cfg 已提取（`check9a/iso/`）。

### 5.3 xwayland 漏装事故与补丁重建

- **发现：** 第一版镜像实读发现 **xwayland 未装入**：dpkg status 无 `Package: xwayland` 条目、`/usr/bin/Xwayland` 不存在、`/live/filesystem.packages` 中 xwayland 出现 0 次；镜像内仅有无关目录 `/etc/xdg/Xwayland-session.d`（属其他包）。
- **根因：** 提交 a66b117 对 `dolphinos.list.chroot` 的改动只加了 3 行注释，没加裸包名行 `xwayland`（live-build 包列表里 `#` 开头是注释，只有裸行才装包）。CI 日志里出现的「waybar xwayland alsa-utils」一行是 apt 缓存包名转储（同页还有 texlive、nvidia-driver 等），不是安装集——不能当作装入证据。
- **教训：** 包列表改动必须在构建产物里实读 dpkg status/filesystem.packages 核对，不能只看 CI 日志里出现包名就当装上了；注释与包名行要分开核对。
- **补丁：** 提交 **`f138a4d`**（1 个文件，+1 行）：在注释后补裸行 `xwayland`，已推送 main。
- **重建：** run **44201283733**（success，32 分 56 秒）。artifact `dolphinos-amd64-iso` id **14383717119**，zip **1,916,868,464 字节**；ISO **1,928,970,240 字节**，SHA256 **`af8daa2afe320919ea65e449ae0047e6c79b3f9a36a40ee465fb28a6bd391b43`**。VM 校验副本在 `~/workspace/dolphinos/downloads/44201283733/`（解包核验目录 `check9b/`）。
- **xwayland 复核（重建版）：全部通过** —— `/live/filesystem.packages` 含 `xwayland 2:24.1.15-1`；dpkg status 有 `Package: xwayland`（Version 2:24.1.15-1）；`/usr/bin/Xwayland` 在位（2,599,888 字节，可执行）。另抽查：grub.cfg 仍含 timeout 两行且零非 ASCII；config.toml 仍为新包装命令、三节齐全；两个包装脚本在位可执行。
- **第一版 ISO（6494b01f…c4b8）作废、勿落地**（缺 xwayland，cage 仍会报 Cannot create XWayland server；目录已打 `DEFECTIVE-DO-NOT-USE.txt` 标记）。**正式 Alpha 9 产物为重建版（af8daa2a…b43）。**

---

## 6. 未验证清单（等用户试跑）

1. GRUB 自动进入（1 秒隐藏倒计时）与英文条目实际显示（首要项）。
2. Shell 全屏与启动器日志（`/tmp/dolphin-shell.log` 能否定位 Alpha 8 的崩溃原因；labwc 0.20.3 是否响应全屏请求）。
3. greeter 端到端（登录）与 cage 在 vmwgfx 下登出重进（WLR_DRM_NO_ATOMIC=1 重试是否生效、日志是否还糊屏）。
4. XWayland 在位后 cage 的 `Cannot create XWayland server` 是否消失；plane 0 Invalid argument 是否随之消失（未实证，疑为 cage 死亡后的 teardown 噪声）。
5. Live 自动登录、GRUB 版式、Plymouth 播放交接、webkit/gst 真播放（Alpha 8 同款未验项，顺延）。
6. 新标志在真机/VirtualBox GRUB 与 Plymouth 下的实际观感（本地渲染预览仅供参考）。

**不做 PC 落地：** 下载落地仍等用户 gopeed 自下载、由主代理另行收尾。

---

## 7. 测试环境清理

- /tmp/labwctest3 里的 labwc（本机诊断用）已在 cage 冒烟前按 PID 文件 kill；/tmp/dsl-test.sh、/tmp/wraptest/ 为测试用启动器副本与替身脚本，可删。
- `~/workspace/dolphinos/check9/`（Alpha 8 squashfs 1.66GB＋rootfs-full 全量解包）校验完可删；`check9a/`（第一版构建核验，作废产物证据）与 `check9b/`（正式版核验）同理，留待日后清理。
- /tmp 曾因 squashfs 提取写满 512MB（已清理，现余 ~504MB）；大文件一律落 workspace。
