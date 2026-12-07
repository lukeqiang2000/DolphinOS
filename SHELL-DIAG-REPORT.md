# DolphinOS Shell 不显示深查报告（Alpha 9）

**日期：** 2026-11-18
**范围：** 只诊断 dolphin-shell 为什么在 Alpha 9 的 VirtualBox 试跑里不显示。不修代码、不构建、未改仓库源码。
**用户实证（Alpha 9，光驱挂的确认是 Alpha 9 ISO）：** Live 自动登录进桌面后，桌面是裸 labwc——左键点桌面弹出 labwc 根菜单（终端×2、设置、浏览器、Reconfigure、Exit），没有 Shell 的顶栏和卡片。

---

## 结论（先行）

**会话链、配置、启动器、Shell 二进制本身全部无罪——已用 ISO 里的原装二进制在本地 chroot 里端到端复现「一切正常、Shell 全屏显示」。故障出在真机图形路径上，头号嫌疑是：Shell 的全屏窗口被 labwc 放到了另一块（不可见的）输出上；本地双输出实验用原装二进制完整复现了用户看到的画面（可见输出只剩蓝底＋根菜单，Shell 全屏在另一块输出上）。**

### 嫌疑排序

| # | 嫌疑 | 状态 | 证据 |
|---|---|---|---|
| 1 | **多输出放置：全屏窗口落到非可见输出** | **机制已本地实证复现；VM 当时是否真有 ≥2 块启用输出未实证** | chroot 双输出实验：HEADLESS-1 只剩 swaybg 蓝底（与用户所见一致），HEADLESS-2 是全屏 Shell。vmwgfx 有 8 个 CRTC（Alpha 8 cage 日志实证），VirtualBox 多显示器/幻影输出下合成器可启用多块输出 |
| 2 | Shell 在 vmwgfx 的 GL 路径上崩溃或卡死（femtovg/EGL） | 未排除、无直接证据 | Shell 是全系统唯一的 GL/EGL 客户端（swaybg、foot 都是 wl_shm）；本地 headless 下 EGL 回落软件路径，复现不出真机 GL 路径。若崩溃，启动器日志会有 3 次尝试记录——日志随 Live 关机已消失 |
| 3 | 会话链断裂（greetd→dolphin-session→labwc→autostart→启动器） | **已排除** | chroot 用 ISO 原装文件逐环跑通（见实验 E3）；且用户能看到的根菜单正是 ISO 的 /etc/xdg/labwc/menu.xml，证明 labwc 运行时确实读了该配置目录 |
| 4 | autostart 未执行 / 644 权限问题 | **已排除** | labwc 经 /bin/sh 执行 autostart、不要求 +x：本地 0.7.1 与 chroot 内 0.20.3 均实测 644 的 autostart 正常执行（swaybg 起来、心跳文件写出） |
| 5 | 配置目录选错（~/.config/labwc 遮蔽 /etc/xdg/labwc） | **已排除** | 镜像 /etc/skel 无 labwc 配置、/home 为空，live 用户无 ~/.config/labwc；运行时菜单即 /etc/xdg/labwc/menu.xml 本尊 |
| 6 | Shell 二进制缺库 / GLIBC 不合 | **已排除** | release 二进制仅依赖 libfontconfig/libgcc_s/libm/libc，最高 GLIBC_2.43，镜像 libc6 正是 2.43-7；chroot 里原装二进制实跑正常 |
| 7 | Shell 启动读配置 panic（设置/布局文件缺失） | **已排除** | dolphin-config 的 load_settings/load_layout 全部容错回默认（源码实读）；空 HOME 实验正常 |
| 8 | dolphin-session 的 pixman 兜底影响 Shell | **已排除** | 本地 0.7.1 与 chroot 0.20.3 两组 pixman 实验里 Shell 均正常渲染存活 |
| 9 | set_fullscreen 请求本身不被 labwc 接受 | **已排除** | chroot 单输出下 labwc 0.20.3 正确执行全屏（无标题栏、占满输出）；0.7.1 不执行全屏但窗口照常浮动显示 |

**置信度：** 「软件侧无罪、故障在真机图形路径」——高（原装二进制端到端复现成功）。「头号嫌疑＝多输出放置」——中（机制 1:1 复现，但 VM 当时启用的输出数没有直接证据；与嫌疑 2 的区分只差一份 /tmp/dolphin-shell.log，见第 4 节）。

---

## 1. 会话链实读（check9b rootfs 逐字核对）

```
greetd [initial_session]  command = /usr/local/bin/dolphin-session, user = user
        ↓
dolphin-session           export WLR_NO_HARDWARE_CURSORS=1、LANG=C.UTF-8；
                          labwc "$@"（无参数裸启），stdout/stderr → /tmp/labwc.log；
                          若 labwc <10 秒且非 0 退出 → WLR_RENDERER=pixman 重试一次
        ↓
labwc 0.20.3-1            配置目录 = /etc/xdg/labwc（greetd 不设 XDG_CONFIG_HOME/
                          XDG_CONFIG_DIRS，会话里取默认值；镜像无 ~/.config/labwc）
        ↓
/etc/xdg/labwc/autostart  ① swaybg -c '#0b5bcb' &（蓝底兜底）
（权限 644，labwc 经 sh 执行）  ② /usr/local/bin/dolphin-shell-launcher &
                          ③ 写心跳 /tmp/dolphin-desktop-ready
        ↓
dolphin-shell-launcher    绝对路径 /usr/bin/dolphin-shell，最多 3 次尝试，
                          每次记开始/退出码/时长到 /tmp/dolphin-shell.log
        ↓
/usr/bin/dolphin-shell    Slint 1.19.0（winit 后端 + femtovg 渲染器，EGL/wayland
                          运行时 dlopen——NEEDED 里只有 fontconfig/gcc/m/libc）
```

- 用户看到的根菜单与 `/etc/xdg/labwc/menu.xml` 逐条一致（终端（自研）、终端（foot 兜底）、文件管理器、浏览器、设置、Reconfigure、Exit）——**这是 labwc 在 Alpha 9 真机上确实加载了 /etc/xdg/labwc 配置的运行时实证**，与 autostart 同目录。
- rc.xml 只有 Alt+Tab 与终端快捷键，无输出/窗口放置相关配置。
- dolphin-session 的 pixman 兜底只影响合成器自身渲染器，不改变客户端连接方式（实验 E2/E4 证明 pixman 下 Shell 照常工作）。

## 2. Shell 本体审查

- main.rs 启动顺序：squircle 自检（纯计算）→ load_settings（容错）→ load_layout（容错）→ `AppWindow::new()?` → `set_fullscreen(true)` → `ui.run()`。窗口创建前的步骤无任何可 panic 点（配置路径不存在一律回默认；HOME 缺失回落 /root）。
- .slint 的 AppWindow 无显式宽高，靠 set_fullscreen 占满输出——**这意味着窗口最终出现在哪块输出、是否全屏，完全由合成器对 xdg_toplevel fullscreen 请求的处置决定**，Shell 自己不指定输出（winit/Slint 也没有给它指定输出的手段）。
- 字体：镜像内 dejavu/droid/noto 齐全（Alpha 9 报告已核），chroot 实跑渲染中文正常。

## 3. 实验记录（全部在本 VM 完成）

| # | 实验 | 环境 | 结果 |
|---|---|---|---|
| E0 | 本地 labwc 0.7.1 headless＋ISO 的 autostart（644 原样）＋ISO 启动器＋极简 env＋空 HOME＋cwd=/ | debug 版 Shell | autostart 照常执行（心跳✔、swaybg✔）；首跑因本地缺启动器文件报 not found（本地环境差异，非 ISO 问题），补上启动器后整链跑通 |
| E1 | 同 E0 完整链 | debug 版 Shell | Shell 存活并渲染（顶栏时钟＋8 卡片＋系统卡截图 ✔）；0.7.1 不理全屏请求、带标题栏浮动显示（与 Alpha 9 报告旧结论一致） |
| E2 | 同 E1 但 labwc 加 WLR_RENDERER=pixman | debug 版 Shell | Shell 照常存活渲染，截图与 E1 一致——pixman 合成器不杀 Shell |
| E3 | **chroot 进 check9b rootfs**：原装 labwc 0.20.3＋原装 dolphin-session/autostart/启动器＋**原装 release Shell**，headless 单输出、极简 env | 全原装 | **整链一次跑通**：Shell 第 1 次尝试即存活、**全屏显示**（无标题栏，截图 `shell-diag-evidence/chroot-1output-shell-fullscreen.png`）；labwc 日志出现 foreign-toplevel 提示里带「(DolphinOS Shell)」字样，证明窗口确实在 0.20.3 里映射成功 |
| E4 | 同 E3 但 WLR_RENDERER=pixman | 全原装 | 同样跑通，Shell 存活、截图正常——dolphin-session 的兜底路径无罪 |
| E5 | 同 E3 但 **WLR_HEADLESS_OUTPUTS=2** | 全原装 | **Shell 全屏落在 HEADLESS-2；HEADLESS-1 只剩 swaybg 纯蓝底**（截图 `chroot-2output-output1-bare-blue.png` / `chroot-2output-output2-shell.png`）——与用户试跑所见（裸 labwc＋根菜单可用、无 Shell）1:1 吻合 |

实验后已清理：chroot 的 bind 挂载全部卸载，本地临时放的启动器/符号链接已删除；rootfs 仅多了实验日志（在 check9b 的 tmp/ 里）与 home/user 空目录。

## 4. 还差的真机证据（下次试跑取证清单）

本地能复现的都复现完了，嫌疑 1 与 2 的最终区分**必须靠下次试跑时 VM 里的三份日志**（Live 关机即消失，务必关机前取）：

在桌面左键点出根菜单 →「终端（foot 兜底）」，在 foot 里依次跑：

```sh
cat /tmp/dolphin-shell.log     # 关键：只有 attempt 1 且无 exited 行 = Shell 还活着（指向嫌疑1：窗口在别处）
                               # 若有 3 次 attempt + exited rc=… = Shell 在真机崩溃（指向嫌疑2），rc 与报错原文即根因
ps aux | grep -E 'dolphin|labwc' | grep -v grep
for f in /sys/class/drm/*/status; do echo "$f: $(cat $f)"; done   # 几块输出是 connected（嫌疑1的直接证据）
cat /tmp/dolphin-session.log   # labwc 是第几次尝试起来的（是否走了 pixman 兜底）
cat /tmp/labwc.log
```

留存方式：**不要先关机/重启**；把上面输出在 foot 里显示出来后，像前几次一样截图发回即可（Live 的 /tmp 与家目录都在内存里，关机全丢；若想留文件，可在 foot 里 `cp /tmp/dolphin-shell.log /tmp/labwc.log /tmp/dolphin-session.log /dev/shm/` 也没用——必须带出 VM：截图，或用 VirtualBox 共享文件夹/拖放把三个 log 拷出）。

次选证据：试跑时留意 VirtualBox「查看」菜单/窗口状态栏显示的显示器数，以及 GRUB 阶段是否闪过两块屏；若宿主机是远程串流（GameViewer 等），串流只推主显示器，副输出上的 Shell 在串流里天然不可见——这与嫌疑 1 叠加时，用户侧表现就是「Shell 不存在」。

## 5. 修复方向建议（只建议，本轮未动手）

1. **先取证再修**：按第 4 节清单拿一次日志，嫌疑 1/2 立见分晓，避免又一轮盲修。
2. 若证实是多输出放置：
   - autostart 里在启动器之前先做输出收敛：用 wlr-randr（需确认镜像内有此工具，没有则加包）把非 connected/非主输出 `--off`，或按 /sys/class/drm 的 status 只保留第一块 connected 输出再拉 Shell；
   - 或在 labwc rc.xml 里给 Shell 加窗口规则固定输出（labwc windowRules 的适用性需另查 0.20.3 文档）；
   - 治本仍是原计划的 layer-shell 贴附（layer 表面按输出逐个创建，不存在「窗口被放走」的问题），但那是已知的未做项、工作量大，先用输出收敛止血。
3. 若证实是 GL 崩溃：按日志里的 rc 与报错原文定位（EGL 初始化 / dmabuf / syncobj 方向逐一排），可考虑给 Shell 会话加 `SLINT_BACKEND=winit-software` 或让启动器在失败时以软件渲染环境变量重试——具体以日志为准，现在不预设。
4. 顺手建议（与根因无关）：dolphin-session/autostart 把 `ls /sys/class/drm/*/status` 的结果也写进 /tmp 日志，以后每次试跑自带输出清单，省一轮取证。

---

## 附：证据文件

- 截图：`~/workspace/dolphinos/shell-diag-evidence/`（chroot 单输出全屏正常、双输出 1 号裸蓝底、双输出 2 号 Shell）
- 实读文件：check9b/rootfs-full 的 etc/greetd/config.toml、usr/local/bin/{dolphin-session,dolphin-shell-launcher}、etc/xdg/labwc/{autostart,rc.xml,menu.xml}、usr/bin/dolphin-shell（readelf）
- 源码：apps/shell/src/main.rs、apps/shell/ui/app-window.slint、apps/dolphin-config/src/lib.rs、apps/Cargo.lock（slint 1.19.0）
