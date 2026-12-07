# DolphinOS Alpha 9 QEMU 试跑取证报告

**日期：** 2026-11-18
**范围：** 只试跑取证，不改任何代码、不构建 Alpha 10。两件事：① Shell 未显示问题的 QEMU 复现取证（承接 `SHELL-DIAG-REPORT.md`）；② 追加取证：启动时为何满屏跑命令、没有 Plymouth 海豚开机动画。
**ISO：** Alpha 9 正式产物（run 44201283733），`~/workspace/dolphinos/downloads/44201283733/dolphinos-amd64-iso/live-image-amd64.hybrid.iso`，1,928,970,240 字节，SHA256 `af8daa2afe320919ea65e449ae0047e6c79b3f9a36a40ee465fb28a6bd391b43`，与 `ALPHA9-REPORT.md` 记录一致（试跑前实测复核）。
**环境：** 本机（Muse VM）QEMU 8.2.2，无 KVM、纯 TCG 模拟，guest 2 vCPU / 2GB 内存，SeaBIOS 从 ISO 启动，全程 headless，用 HMP monitor 的 screendump 截屏、串口文件＋foot 内打字（sendkey）取回 guest 日志。TCG 下 guest 时钟显著慢于真实硬件，文中时间均为相对阶段而非性能数据。
**证据目录：** `~/workspace/dolphinos/qemu-trial-alpha9/`（截屏 PNG、串口日志、ISO 提取物、分析脚本）。

---

## 结论（先行）

1. **Shell 在 QEMU 里两次都正常显示。** 单输出（std VGA）与双输出（virtio-gpu，max_outputs=2）两轮，全栈真实启动（systemd → greetd 自动登录 → dolphin-session → labwc → autostart → 启动器 → Shell）后，Shell 都出现在主输出上：顶栏＋8 张卡片＋系统板块卡完整渲染。两轮的 `/tmp/dolphin-shell.log` 都只有 `attempt 1`、无任何退出行——Shell 一次启动成功且持续存活。**这进一步坐实深查结论「软件侧无罪」。**
2. **头号嫌疑（多输出放置）在 QEMU 里复现不了，且原因明确：** virtio-gpu 如实上报第二连接器为 `disconnected`（guest 内实读 `card0-Virtual-2/status = disconnected`），labwc 只启用真正 connected 的输出，Shell 无处可「跑偏」。VirtualBox 的 vmwgfx 会枚举 8 个 CRTC、其幻影输出的连接状态与 virtio-gpu 的诚实上报不同——**嫌疑 1 在 VirtualBox 上仍未排除也未证实，最终区分仍需深查报告第 4 节的那份真机日志**（`/tmp/dolphin-shell.log`＋`/sys/class/drm/*/status`）。
3. **第二嫌疑（GL 路径崩溃）被 QEMU 证据削弱：** 两轮里 Shell 的 EGL 都初始化失败（`egl: failed to create dri2 screen`、第一轮还有 ZINK 失败），Mesa 回落后 Shell 照常渲染存活。Shell 对 GL 失败是容错的、不会因此不显示。vmwgfx 的 SVGA3D GL 路径与 QEMU 的两种虚拟 GPU 都不同，真机专属崩溃仍不能 100% 排除，但「GL 一失败 Shell 就没」不成立。
4. **新发现（确定性故障）：Plymouth 开机动画必然崩溃——这就是「满屏跑命令、没有开机动画」的根因。** 三轮启动（含一轮启动早期每 7 秒一张的密集截屏，共 28 帧）里，**没有任何一帧出现过海豚动画或蓝色渐变背景**（逐帧色彩分析：蓝色像素占比全程为 0）。plymouthd 三次都在显示 dolphin 主题的瞬间段错误，崩溃回溯三次完全一致、且跨两种虚拟 GPU 复现：
   `ply_boot_splash_show → script.so: script_lib_sprite_refresh → libply-splash-graphics: ply_console_viewer_hide(+0x4)`。
   plymouthd 一死，`plymouth-start.service` 报 FAILED，systemd 的文字日志直接滚屏——正是用户看到的画面。配置侧全部正确（见第 3 节实读：`quiet splash` 在位、主题在 rootfs 与 initramfs 里都齐全、主题选择走 plymouthd.conf 的 `Theme=dolphin`），**坏的是 plymouth 26.134.222 的 script 插件在刷新精灵时踩空指针，与主题图片内容、GPU 型号无关的可能性最大**（精确到源码行需 plymouth 源码级调试，不在本轮取证范围）。

---

## 1. 第一轮：单输出（std VGA / bochs DRM）

配置：`-vga std`，guest 内只有一块 DRM 卡 `card0`＋一个连接器 `card0-Virtual-1`。

| 阶段（启动后） | 画面 | 说明 |
|---|---|---|
| ~5 秒 | 全黑（800×600） | GRUB 隐藏倒计时期（timeout_style=hidden），无菜单停留 |
| ~60 秒 | plymouthd 崩溃的内存映射转储（文字） | 崩溃处理程序正在慢速打印 maps（详见第 3 节） |
| ~120 秒 | 同上（画面未变） | TCG 下打印整段 maps＋回溯耗时约 2 分钟 |
| ~210 秒 | 完整回溯＋systemd 文字日志滚动 | `plymouth-start.service` FAILED 后 boot 继续 |
| ~330 秒 | **Shell 桌面完整显示** | 顶栏（时钟 03:08）＋8 卡＋系统卡，光标可见 |

逐项对照任务清单：
- **① GRUB 是否自动进入：是。** 全程未给任何键盘输入，启动从 GRUB 隐藏倒计时直接进入内核，未停在菜单。（第三轮密集截屏另见 SeaBIOS→「Welcome to GRUB!」的文字帧，以及一行 `error: file '/boot/grub/fonts/unicode.pf2' not found.`——BIOS 版 GRUB 核心找字体路径与 ISO 里 `unicode.pf2` 的实际位置对不上，属闪过即走的小瑕疵，不阻断启动；GRUB 菜单按设计隐藏，此项与用户报的「GRUB 停菜单」不同源。）
- **② 是否自动登录进桌面：是。** greetd initial_session 自动登录（Live 口径），无密码提示，直接进 Shell 桌面。
- **③ Shell 是否显示：是，显示在唯一输出上**（截屏 `r1-t330.png`）。

guest 内日志（经 foot＋串口取回，原文存 `r1-serial.log`）：

`/tmp/dolphin-shell.log` 全文：
```
2026-11-18 03:07:24 shell-launcher: attempt 1: dolphin-shell
dolphin-shape: squircle 点列 64 点，首点 (100.0, 0.0)
MESA-EGL: warning: failed to get driver name for fd -1
MESA-EGL: warning: MESA-LOADER: failed to retrieve device information
MESA-EGL: warning: failed to get driver name for fd -1
MESA: error: ZINK: failed to choose pdev
MESA-EGL: warning: egl: failed to create dri2 screen
```
只有 attempt 1、无 exited 行——按深查报告的判读标准：**Shell 还活着**（本轮它确实在屏上）。

其余实读：
- `/sys/class/drm/` 只有 `card0`、`card0-Virtual-1`，其 status 为 `connected`（**1 块输出**）。
- 进程在位：`dolphin-session`(872)、`labwc`(881)、`swaybg -c #0b5bcb`(925)、`dolphin-shell-launcher`(926)、`dolphin-shell`(930)。
- `/tmp/labwc.log` 尾部只有无害警告（XCURSOR 变量未设、Xwayland glamor 回落软件、xkbcomp 符号警告），无输出/窗口相关错误。

## 2. 第二轮：双输出（virtio-gpu，max_outputs=2）

配置：`-vga none -device virtio-vga,id=gpu0,max_outputs=2`，对 head 0 / head 1 分别 screendump。

| 阶段 | head 0（主输出） | head 1（第二输出） |
|---|---|---|
| ~60 秒 | plymouthd 崩溃 maps 转储（与第一轮同一崩溃） | QEMU 占位字样「Display output is not active.」 |
| ~180 秒 | 完整崩溃回溯（偏移与第一轮逐字一致）＋systemd 滚动 | 同上（从未被点亮） |
| ~300 秒 | 裸 labwc：swaybg 纯蓝底＋光标，无 Shell | 同上 |
| ~420 秒 | **Shell 桌面完整显示**（时钟 03:18） | 同上 |

guest 内实读（`r2-serial.log`）：
```
/sys/class/drm/card0-Virtual-1/status:connected
/sys/class/drm/card0-Virtual-2/status:disconnected
```
`/tmp/dolphin-shell.log`：同样只有 `attempt 1`（03:16:36）、无退出行；两行 `egl: failed to create dri2 screen` 警告后回落软件渲染。

判读：
- 第二输出在 guest 眼里是 **disconnected**，labwc 没有启用它，head 1 从未有过 scanout。**QEMU 的 virtio-gpu 不会制造 VirtualBox 式幻影输出，本轮无法复现头号嫌疑**——这是环境差异，不是嫌疑被排除：深查实验 E5 已证明「只要第二块输出被启用，Shell 全屏就会落过去」；VirtualBox 试跑里第二块输出是否被启用，仍只有真机日志能回答。
- ~300 秒时的「纯蓝底无 Shell」是 TCG 慢导致的中间态（会话已起、Shell 未映射完），~420 秒 Shell 正常出现；与真机「等多久都不出现」不是同一现象，勿混淆。
- GRUB 与自动登录同第一轮：无人干预直达桌面。

---

## 3. Plymouth 专项：为什么没有开机动画、只有满屏命令

### 3.1 密集截屏（第三轮，单输出 std VGA，每 7 秒一帧，共 28 帧）

帧序列（文件 `r3-f01.png`～`r3-f28.png`，色彩分析脚本 `analyze_frames.py`，判据：dolphin 主题背景为蓝色渐变，顶色 RGB(13,99,217)，任一帧动画渲染出来，蓝色像素占比应接近满屏）：

| 帧 | 分辨率 | 内容 | 彩色像素 | 蓝色像素 |
|---|---|---|---|---|
| f01–f03 | 800×600 | 全黑 | 0.000 | 0.000 |
| f04–f07 | 720×400 | SeaBIOS→「Booting from DVD/CD...」→「Welcome to GRUB!」＋unicode.pf2 报错行（文字模式） | 0.000 | 0.000 |
| f08–f19 | 1280×800 | plymouthd 崩溃 maps 转储（静止画面，逐帧一致） | 0.000 | 0.000 |
| f20–f28 | 1280×800 | 崩溃回溯全文＋`[FAILED] plymouth-start.service`＋systemd 文字滚动 | 0.001 | 0.000 |

**28 帧里蓝色像素占比全程为 0——海豚动画从未渲染出哪怕一帧。** 动画不是「一闪而过没截到」：崩溃发生在 plymouthd 显示主题的第一次精灵刷新时（见 3.3），在任何帧被呈现之前。

### 3.2 ISO 内容实读（check9b 解包＋ISO 直读）

| 检查项 | 结果 |
|---|---|
| plymouth 包 | 已装：plymouth 26.134.222-1（dpkg status 实读）；`plymouthd`、`plymouth` 二进制在位 |
| 海豚主题（rootfs） | 在位：`/usr/share/plymouth/themes/dolphin/` 含 `dolphin.plymouth`、`dolphin.script`、frame-00…11.png 共 12 帧；描述符 ModuleName=script、ImageDir/ScriptFile 路径正确 |
| script 插件（rootfs） | 在位：`/usr/lib/x86_64-linux-gnu/plymouth/script.so`（及 details/text/tribar 插件、renderers/drm.so、frame-buffer.so） |
| 主题选择 | `/etc/plymouth/plymouthd.conf` 为 `Theme=dolphin`（覆盖 `plymouthd.defaults` 的出厂值 ceratopsian）；**`/etc/alternatives/default.plymouth` 不存在**（见下方说明） |
| initramfs | `/live/initrd.img-7.3.4+deb14-amd64` 实读清单（3538 项）：plymouthd/plymouth、`script.so`、`etc/plymouth/plymouthd.conf`、**dolphin 主题全套（描述符＋脚本＋12 帧）**都在内；同入的还有 details/text 主题 |
| grub.cfg（BIOS） | ISO `/boot/grub/grub.cfg` 主条目：`boot=live components live-config.noautologin quiet splash`——**quiet、splash 都在**；timeout_style=hidden＋timeout=1 |
| grub.cfg（EFI） | ESP（`/boot/grub/efi.img`）内只有引导桩：`search --set=root --file /.disk/info` 后 `configfile ($root)/boot/grub/grub.cfg`——**EFI 与 BIOS 共用同一份 grub.cfg**，quiet/splash 同样生效 |

关于 alternatives 缺失的说明（避免误判）：仓库 `0100-plymouth-theme.hook.chroot` 的注释假设「initramfs 收录哪套主题看 default.plymouth alternatives」，但实读镜像内 plymouth 26.x 的 initramfs hook 原文，它取主题的方式是运行 `plymouth-set-default-theme`（读 plymouthd.conf 的 Theme=），**不查 alternatives**。所以最终镜像里没有 default.plymouth alternatives 是与现行机制脱节的旧假设残留，**不是本次故障的原因**——主题确实被正确选中并打进了 initramfs（3.1/3.3 的运行时证据也证明 dolphin 主题被实际加载执行）。

`dolphin.script` 本身（47 行）是标准 script 主题写法：设蓝色渐变背景、载入 12 帧 PNG、居中放一个 Sprite、注册 refresh 回调每 3 拍换一帧、无进度条。脚本内容无非常规调用。

### 3.3 运行时崩溃证据（三轮一致）

三轮启动在 plymouth 阶段全部崩溃，回溯（第一轮 t210、第二轮 t180、第三轮 f24 三张截屏逐字一致，地址偏移相同）：

```
libc.so.6(+0x406b0)
libply-splash-graphics.so.5(ply_console_viewer_hide+0x4)
plymouth/script.so(script_lib_sprite_refresh+0x402)
plymouth/script.so(+0x6a99)
plymouth/script.so(+0x6d4e)
libply-splash-core.so.5(ply_boot_splash_show+0xf7)
plymouthd(+0x91c2) ... plymouthd(main+0x98a)
```
随后 systemd 输出 `[FAILED] Failed to start plymouth-start.service - Show Plymouth Boot Screen.`，boot 文字日志开始滚屏直至登录。

### 3.4 根因判断

- **直接原因：plymouthd 在显示 dolphin 主题的第一时间段错误。** 调用链是「显示启动画面（ply_boot_splash_show）→ script 插件刷新精灵（script_lib_sprite_refresh）→ 隐藏控制台查看器（ply_console_viewer_hide）」，在最后一步 +0x4 处踩空（典型的空指针解引用形态）。崩溃与显示内容无关的旁证：三轮、两种虚拟 GPU（bochs、virtio-gpu）、偏移分毫不差——这是 plymouth 26.134.222 的 script 插件与本主题「加载即建 Sprite」组合下的确定性崩溃，而不是某块显卡的驱动问题。
- **与用户症状的对应：** plymouthd 死后无人接管画面，内核与 systemd 的文字输出直接落在控制台上——即「满屏跑命令、没有开机动画」。QEMU 里复现的画面与用户描述一致；且该崩溃发生在 plymouth 用户态代码里、不依赖 vmwgfx，**有很高把握 VirtualBox 里是同一次崩溃**（未在真机直接取证：VirtualBox 里可查的对应证据是 plymouth 的 coredump/journal，Live 关机即失，下次试跑时可在 foot 里跑 `coredumpctl list` 与 `journalctl -b | grep -i plymouth` 当场确认）。
- 被排除的常见原因：没带 `splash` 参数（实读在位）、主题没进 initramfs（实读在位）、主题没被选中（conf 为 dolphin 且崩溃回溯证明 script 主题被执行）、帧图缺失（12 帧齐全）。

---

## 4. 与深查报告两名嫌疑的对照（更新）

| 嫌疑 | 深查结论 | 本轮 QEMU 证据后 |
|---|---|---|
| 1. 多输出放置（Shell 全屏落到不可见输出） | 机制已本地复现（E5），VM 当时输出数未实证 | **维持待证。** QEMU 的 virtio-gpu 诚实上报 disconnected，制造不出幻影输出；两轮 Shell 都落在主输出，与「软件无罪」一致。VirtualBox 是否启用了第二块输出，仍等真机 `/tmp/dolphin-shell.log`＋`/sys/class/drm/*/status` 一锤定音 |
| 2. Shell 在 vmwgfx GL 路径崩溃/卡死 | 未排除、无直接证据 | **可能性下降。** 两轮 QEMU 里 Shell 的 EGL 都失败并回落软件渲染，Shell 均存活显示（attempt 1 无退出行）；「GL 出问题＝Shell 不显示」在 QEMU 两种 GPU 上都不成立。vmwgfx 的 SVGA3D 路径不在此列，真机专属崩溃仍靠同一份日志区分（3 次 attempt＋rc 即是） |

另：本轮 Plymouth 崩溃是与 Shell 问题**互相独立**的第二个故障，不要混为一谈——它解释的是开机阶段（动画缺失＋文字滚屏），不是桌面阶段（Shell 缺失）。

---

## 5. 修复建议（只建议，本轮未动手；含开源实例借鉴）

### 5.1 Shell 输出放置（针对嫌疑 1）

1. **会话启动先做输出收敛（止血，labwc 官方口径）：** labwc 配置手册明确支持 `<core><autoEnableOutputs>no</autoEnableOutputs>`，并注明关掉后需用 `wlr-randr` 或 kanshi 这类外部工具管理输出。DolphinOS 可在 autostart 里、拉起 Shell 之前，先按 `/sys/class/drm/*/status` 只保留第一块 connected 输出、其余用 wlr-randr `--off`（镜像需带 wlr-randr），从源头消除「窗口被放到别的输出」。
2. **内核层关幻影输出（治本候选）：** KMS 的 `video=<连接器>:d` 参数可在驱动加载前把指定连接器强制置为 DRM_FORCE_OFF（内核 modedb 文档与社区 KMS 实践的常规做法，专治幻影/问题输出）。vmwgfx 的连接器名为 Virtual-N 形态，可在 GRUB 内核行给 Virtual-2…Virtual-8 逐个加 `:d`——但这会写死「永远单屏」，与多屏支持的产品方向冲突，建议只作 VirtualBox 环境的临时验证手段：若加了之后 Shell 出现，即反证嫌疑 1 成立。
3. **cage 的先例（登录屏侧）：** kiosk 合成器 cage 对多输出给了显式模式开关 `-m last`（只用最后接入的一块屏）与 `-m extend`（跨屏扩展），不靠隐式放置。DolphinOS 的 greeter 已由 cage 托管，可给它加 `-m last`，保证登录屏永远只落一块屏（桌面侧的 labwc 没有等价开关，才需要第 1 条的收敛）。
4. **Ubuntu Frame 的先例（长期结构）：** Canonical 的 Ubuntu Frame（Mir 系 kiosk Shell）默认把同一内容镜像到所有输出，并提供声明式的 `display`/`display-layouts` 配置精确指定每块输出的布局与应用归属——「全屏 Shell 出现在每块输出上」从结构上消灭放置问题。DolphinOS 原计划的 layer-shell 贴附正是同一思路：Shell 按输出逐个建层表面、每块屏都有完整界面，落地时建议同时支持镜像多输出。
5. **labwc 源码层面的注脚（Ubuntu 源码树同版 labwc 的 view.h）：** 全屏视图的几何由其「primary output」决定，且合成器可在全屏前用 `view_set_output()` 指定输出——放置决定权在合成器。若将来考虑给 labwc 打补丁或提上游 issue，这是对应的接口位置。
6. **取证习惯（深查报告已建议，此处重申）：** dolphin-session/autostart 把启动时的 `/sys/class/drm/*/status` 清单写进 /tmp 日志，以后每次试跑自带输出清单。

### 5.2 Plymouth 崩溃

1. **先二分定位（主题内容 vs script 插件）：** 同一镜像临时把主题换成 plymouth 自带主题各试一次——`details`/`text`（非 script 插件）验证管线；若包里有现成的 script 类主题（如 plymouth-themes 的 script 主题）再试 script 路线。若只有 dolphin 崩，查 `dolphin.script` 与帧图（尺寸/格式）；若所有 script 主题都崩，即 plymouth 26.134.222 的 script 插件回归，应升级/降级 plymouth 或向 Debian 报 bug（附本报告的回溯偏移）。
2. **可疑点优先排查：** 崩溃点在 sprite 刷新时隐藏 console viewer。dolphin.script 在脚本加载期就 `Sprite()` 建精灵并注册 refresh——可试把建精灵推迟到 Plymouth 的启动回调内（有些 script 主题这样写），验证是否绕开空指针。此为假设性试验，需实测，不预设结论。
3. **真机坐实：** 下次 VirtualBox 试跑时在 foot 里留 `coredumpctl list`、`journalctl -b | grep -i plymouth` 截图，把 QEMU 推断换成真机实证（与 Shell 取证清单可合并为同一次操作）。
4. **临时观感方案（若短期修不好）：** 把默认主题暂切 `details`（无动画但至少是干净的细节页）或保留现状（文字滚屏）——取决于用户对「开机动画优先」还是「不黑屏糊字优先」的取舍，属产品决定，列出备选即可。

### 5.3 vmwgfx 图形栈的社区通行做法（针对嫌疑 2 的预案）

VirtualBox 的 vmwgfx（VMSVGA）在 Wayland 圈是已知的不稳定源：Omarchy 的 VirtualBox 指南指出其 dmabuf 缓冲共享与合成器预期不合、GL 客户端需强制软件渲染；社区 dotfiles 亦有给 wlroots 系会话设 `WLR_RENDERER=pixman` 的 VirtualBox 专用变通。DolphinOS 已有同类兜底（`WLR_NO_HARDWARE_CURSORS=1`、labwc 失败时 pixman 重试）；若真机日志最终指向 GL 崩溃，给 Shell 会话加一档软件渲染回落（如 `SLINT_BACKEND=winit-software` 或 Mesa 软件渲染环境变量由启动器在重试时启用）是与社区实践一致的修法。

---

## 6. 证据文件清单

目录 `~/workspace/dolphinos/qemu-trial-alpha9/`：

- 第一轮：`r1-t005/t060/t120/t210/t330.png`（启动各阶段）、`r1-foot1/2/3.png`（foot 取证过程）、`r1-serial.log`（guest 日志原文：shell.log、DRM 状态、进程、labwc.log 尾）
- 第二轮：`r2-t060-h0/h1.png`、`r2-t180-h0.png`、`r2-t300-h0/h1.png`、`r2-t420-h0.png`、`r2-serial.log`（shell.log 与双连接器 status 原文）
- 第三轮（Plymouth 密集截屏）：`r3-f01.png`～`r3-f28.png`、`analyze_frames.py`（逐帧色彩分析）、`ppm2png.py`、`hmp.py`、`typetext.py`（控制脚本）
- ISO 提取物：`isoextract/grub.cfg`、`isoextract/config.cfg`、`isoextract/efi.img`、`isoextract/initrd.img` 与 `isoextract/initrd-list.txt`（initramfs 全清单）
- 镜像解包（既有）：`~/workspace/dolphinos/check9b/rootfs-full/`（plymouth 配置、主题、initramfs hook、dpkg status 实读来源）

## 7. 本轮局限（如实记录）

- **没有 vmwgfx**：QEMU 无法模拟 VirtualBox 的 VMSVGA/vmwgfx，嫌疑 1 的幻影输出与嫌疑 2 的 SVGA3D GL 路径都无法在此直接复现；本轮结论对真机是「强旁证＋机制排除」，不是真机实证。
- **TCG 时序失真**：所有「秒数」只表示阶段顺序；真机上各阶段快得多，中间态（如第二轮的蓝底间隙）在真机可能短到不可见。
- **SeaBIOS 启动**：本轮用 BIOS 路径启动；UEFI 路径只做了 grub.cfg 静态实读（与 BIOS 共用同一份、含 quiet splash），未做 UEFI 实启（OVMF 已装，可按需补跑）。
- Plymouth 崩溃只定位到函数级回溯；精确源码行与触发条件需 plymouth 源码＋符号调试，不在本轮范围。
