# DolphinOS 登录 Bug 修复报告（源码级，未发布）

- 日期：2026-12-03（Asia/Shanghai）
- 触发：用户在 VirtualBox 装 Alpha 11 后，用 Calamares 建的账号图形/tty 均登不进（2026-12-03 凌晨定根因方向，本报告是按该方向的源码修复）。
- 结论：**三项修复均已落到源码并通过可做的本地验证**；未打 ISO、未做装机复测——真机/QEMU 装机验证留待下个 Alpha 按既有「先测后报」口径执行。改动未提交 git（见文末清单，等主线决定提交）。

## 根因方向（已定，不复述排查过程）

1. 装机写入的密码可能与本意不一致：密码只在 Calamares users 页掩码输入、确认框只校验两次一致；而装机选定的键盘布局传不到登录屏——keyboard 模块无配置文件（走内置默认、日志报 "No config file"，Alpha 11 报告已记录），其布局产出（X11 配置）既不归一到 Debian 权威文件 `/etc/default/keyboard`，登录屏（cage）与桌面（labwc）两个 wlroots 会话也从不读任何布局文件、恒用默认 us。布局只要不是 us，装机时打的密码与登录时打的就不是同一串字符。
2. 设密码环节零装后校验：users 模块之后没有任何一步核对新用户的 shadow 条目，设密码静默失败（条目缺失/为空/被锁定）会一路放行成一个谁也登不进的系统；再叠加 pam_faillock 失败锁定，用户越试越锁。
3. OOBE 向导「账号」步误导：该步只收显示名（`Settings.account_name`，dolphin-config 注释即「本机账号显示名」），却带一个密码框——密码只在内存做长度校验后即丢弃，不建账号、不设密码，用户极易以为登录密码是在这里设的。

## 修复

### 1. 新账号 shadow 硬校验（finalize 第 6 项）

- 文件：`image/config/includes.chroot/usr/local/bin/dolphin-calamares-finalize`
- finalize 在目标 chroot 内、removeuser 之后运行，此刻剩下的普通用户（1000≤UID<60000）即新建账号。逐个断言：`/etc/shadow` 条目存在、密码字段非空、不以 `!`/`*` 开头（未锁定）；一个普通用户都没有同样算失败。任一不过：日志打明确错误行并 `exit 1`，Calamares 把安装标为失败——这是 finalize 恒 exit 0 口径的唯一例外，脚本头与 `shellprocess@finalize.conf` 注释已同步说明理由。顺带对每个新用户跑 `faillock --reset`（容错）清掉装机阶段不该有的失败计数。
- 文件：`image/config/includes.chroot/etc/calamares/modules/shellprocess@finalize.conf`（仅注释更新，说明新口径）。

### 2. 键盘布局三处一致

- 新文件：`image/config/includes.chroot/etc/calamares/modules/keyboard.conf`——显式钉死 `xOrgConfFileName: "/etc/X11/xorg.conf.d/00-keyboard.conf"`，结束 keyboard 模块「No config file」走默认的状态。
- finalize 新增第 5 项「键盘布局归一」：读回 X11 配置里用户选定的 XkbModel/Layout/Variant/Options（缺失时依次回退到 `/etc/default/keyboard` 现值、pc105/us），写入 `/etc/default/keyboard`（console-setup 据此设控制台键位）；`/etc/vconsole.conf` 若存在则同步其 KEYMAP 为主布局。
- 文件：`image/config/includes.chroot/usr/local/bin/dolphin-greeter-session`、`.../dolphin-session`——启动 cage/labwc 前读 `/etc/default/keyboard`，把非空字段导出为 `XKB_DEFAULT_MODEL/LAYOUT/VARIANT/OPTIONS`。至此装机（Calamares）、控制台（console-setup）、登录屏（cage）、桌面（labwc）四处同一套键位。

### 3. OOBE「账号」步去误导

- 文件：`apps/oobe/ui/app-window.slint`、`apps/oobe/src/wizard.rs`、`apps/oobe/src/main.rs`
- 整框移除密码输入（Slint 属性/控件、状态机 `password` 字段及其校验、main.rs 的回读全部删净）；步名与标题由「账号/创建本机账号」改为「显示名/本机显示名」，并加说明文案：登录账号和密码已在安装系统时创建，这里只填显示名，不新建账号、不改登录密码，改密码去「设置」。校验只剩显示名必填。

## 验证（本地已做）

- finalize：`sh -n`/`dash -n` 语法通过；在 /tmp 沙箱用路径改写副本＋伪造 passwd/shadow/X11 配置实测四场景——A 正常哈希+de 布局：exit 0、`/etc/default/keyboard` 正确写出 de/nodeadkeys；B 密码字段 `!$6$...`（锁定）：exit 1 且错误行明确；C shadow 无该用户条目：exit 1；D 无 X11 配置、已有 fr 布局：exit 0 且 fr 被保留。
- 会话脚本：`sh -n` 通过；XKB 导出片段单独实测，MODEL/LAYOUT/VARIANT 正确导出、空 OPTIONS 正确跳过。
- OOBE：`cargo test --offline -p dolphin-oobe` 编译通过（含 Slint 界面代码生成），3 个状态机测试全过（账号步测试已按新口径改写）。
- 配置：keyboard.conf 等三个 Calamares YAML 经解析校验有效；settings.conf 序列无需改（keyboard 本就在 show/exec 中、且在 finalize 之前）。

## 遗留 / 未验

- 未打 ISO、未做 QEMU 装机复测：需在下个 Alpha 构建后按既有口径实测——重点：选非 us 布局装机→登录屏输密码应一次成功；人为破坏 shadow（如模拟 users 设密码失败）应让安装明确报错而非装出哑系统。
- Calamares keyboard 模块内置默认除 X11 配置外还写什么（如 localectl 路径）未在本轮深挖；finalize 的归一以 X11 配置为源头，已覆盖「模块只写了 X11 配置」的最坏情况。
- 改动文件（git 未提交）：`dolphin-calamares-finalize`、`shellprocess@finalize.conf`、`keyboard.conf`（新）、`dolphin-greeter-session`、`dolphin-session`、`apps/oobe/src/wizard.rs`、`apps/oobe/src/main.rs`、`apps/oobe/ui/app-window.slint`，及本报告。
