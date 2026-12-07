# DolphinOS 9.0 Alpha 11 — Calamares 安装器替换（备料/实施记录）

用户定案：2026-11-19 08:19（Alpha 10 自研安装页「开始安装」点不动、无报错——
OOBE 以 `sudo -n` 拉引擎、stderr 不回读、失败静默）。改用 Calamares +
Dolphin 主题定制 + 系统 4 个自带主题（Dolphin/Metro/Fluent/Pixel=Material You）的样式。

## 探索结论（已核实）

- 底座 live-build（image/build.sh + image/config），包列表
  `image/config/package-lists/dolphinos.list.chroot`，文件覆盖
  `image/config/includes.chroot/`，chroot hooks 在 `image/config/hooks/live/`。
- 旧流程：Shell 卡片 exec=`dolphin-oobe --install`（apps/shell/src/logic.rs）→
  OOBE 安装页（apps/oobe slint + main.rs 的 on_start_install）→ 写
  `$XDG_RUNTIME_DIR/dolphin-install.conf` → `sudo -n /usr/local/bin/dolphin-install`
  → rsync 整盘安装引擎（image/config/includes.chroot/usr/local/bin/dolphin-install）。
- 主题真源：`~/.config/dolphinos/settings.toml` 的 `theme = "Dolphin|Metro|Fluent|Pixel"`
  （apps/dolphin-config），启动器据此选 Calamares 样式表，读不到回退 Dolphin。
- Debian sid 现行 Calamares = **3.4.3-1**（Qt6），已下载 .deb 实查：
  - 模块齐全：welcome/locale/keyboard/partition/users/summary/finished +
    partition/mount/unpackfs/machineid/fstab/localecfg/removeuser/shellprocess/
    bootloader/initramfs/hwclock/networkcfg/umount 都在。
  - 包内不带 /etc/calamares（由发行版自备，正合本任务）。
  - 自带 polkit 动作 io.calamares.calamares（exec.path=/usr/bin/calamares，
    allow_active=auth_admin）——Live 无密码用户会被挡，故自带一套：
    本项目动作 org.dolphinos.calamares 指向 root 包装脚本、免密放行。
  - branding 目录支持 stylesheet.qss（默认主题样式表放这里）。
- calamares-settings-debian 14.0.2-1 实查作格式参照：settings.conf、
  unpackfs 源 `/run/live/medium/live/filesystem.squashfs`、users/partition/
  mount/fstab/machineid/finished/bootloader.conf 的 3.4 键名均按它与各模块
  .schema.yaml 对齐（bootloader 的 installEFIFallback、efiBootloaderId 已核）。
- greetd：Live 版 config.toml 带 [initial_session] 自动登录；装盘必须去掉——
  由 finalize 脚本在目标内重写（内容与旧引擎写的那份一致）。
- 版本字符串：仓库内无集中版本文件（版本靠 Release 命名）；本次落在
  Calamares branding（9.0 Alpha 11）、grub.cfg 注释、SPEC 安装节。

## 方案

- 序列：show = welcome, locale, keyboard, partition, users, summary；
  exec = partition, mount, unpackfs, machineid, fstab, locale, keyboard,
  localecfg, hwclock, networkcfg, users, removeuser, shellprocess@finalize,
  initramfs, bootloader, umount；show = finished。
  （不用 displaymanager——greetd 不在其支持列表，归 finalize；不用 grubcfg——
  /etc/default/grub 由 finalize 按旧引擎口径写全，bootloader 的 grub-mkconfig 读它。）
- finalize（shellprocess，目标 chroot 内跑 /usr/local/bin/dolphin-calamares-finalize）：
  重写 greetd 配置（去自动登录）、写 /etc/default/grub（timeout 0/hidden、
  quiet splash、关 os-prober）、删 /etc/live 等 Live 残留、purge
  live-boot/live-config/live-tools 与 calamares 本体、清 /home/user 残留。
  全程 || true 兜底、恒 exit 0（单项失败不拖垮整次安装，与旧引擎口径一致）。
- 入口：Shell 卡片 exec 改 `dolphin-calamares`；OOBE 完成页「安装完整版」
  按钮改回调 launch-installer（spawn 启动器）；`dolphin-oobe --install`
  保留兼容（转拉启动器后退出）。OOBE 自研安装页与引擎调用整段删除。
- 启动链：dolphin-calamares（用户态，读主题选样式）→ pkexec →
  dolphin-calamares-root（root 态，补 XDG_RUNTIME_DIR/WAYLAND_DISPLAY 后
  `calamares -stylesheet <主题>.qss`，QT_QPA_PLATFORM=wayland;xcb 兜底）。
- 样式：/etc/calamares/styles/{dolphin,metro,fluent,material}.qss 四份，
  配色取 apps/dolphin-config 的 palette()；branding 内 stylesheet.qss = dolphin 份。
- 素材：~/workspace/user/files/dolphin_vector.svg 只删独立白色背景 rect
  （与 assets/dolphin-logo.svg 同一处理），tools-venv 的 cairosvg 栅格化
  （与 image/boot-assets/generate.py 同工具链），海豚形状零改动。

## 文件清单（实施中勾选）

新增（includes.chroot）：
- [x] etc/calamares/settings.conf
- [x] etc/calamares/modules/{welcome,partition,users,unpackfs,mount,fstab,machineid,removeuser,bootloader,finished}.conf
- [x] etc/calamares/modules/shellprocess@finalize.conf
- [x] etc/calamares/branding/dolphin/{branding.desc,stylesheet.qss,logo.png,welcome.png,slide1..3.png}
- [x] etc/calamares/styles/{dolphin,metro,fluent,material}.qss
- [x] usr/local/bin/dolphin-calamares{,-root,-finalize}
- [x] usr/share/polkit-1/actions/org.dolphinos.calamares.policy
- [x] etc/polkit-1/rules.d/49-dolphin-calamares.rules
- [x] usr/share/applications/dolphin-installer.desktop

修改：
- [x] image/config/package-lists/dolphinos.list.chroot（+calamares +polkitd +policykit-1 +squashfs-tools；注释更新）
- [x] image/config/hooks/live/0090-dolphin-session.hook.chroot（校验名单 dolphin-install → calamares 三件）
- [x] apps/oobe/ui/app-window.slint（删安装页；完成页按钮改 launch-installer）
- [x] apps/oobe/src/main.rs（删安装处理；--install 兼容转拉启动器）
- [x] apps/shell/src/logic.rs（卡片 exec 改 dolphin-calamares；parse_exec 测试例改 --autostart）
- [x] apps/shell/src/main.rs（注释里的旧 exec 例同步）
- [x] image/config/bootloaders/grub-pc/grub.cfg（注释 Alpha 10 → 11）
- [x] docs/SPEC.md（安装节改 Calamares 口径）

删除：
- [x] image/config/includes.chroot/usr/local/bin/dolphin-install（引擎退役）

## 构建（已完成）

- 主提交 dfd9694（38 文件，+949/−549）；push 到 main 自动触发 workflow。
- 首建 run 44432206830 **失败**（16m52s，chroot 装包阶段）：`E: Package
  'policykit-1' has no installation candidate`——sid 已删该二进制包名，
  是我方清单写错。修复提交 30e96aa 改为 polkitd + pkexec。
- 重建 run 44434527811 **成功**（22m10s）：
  https://github.com/lukeqiang2000/DolphinOS/actions/runs/44434527811
  产物 artifact `dolphinos-amd64-iso`（zip 2,098,098,233 字节；内含
  live-image-amd64.hybrid.iso 约 2.0G）。0090 钩子完整性校验无 ERROR；
  本地 cargo check（oobe+shell，含 --tests）与 dolphin-shell 11 个单测
  全过。**QEMU 验收未做**——按分工由主代理在构建后安排，本报告不下
  「做好了」结论。
