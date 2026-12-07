# DolphinOS 9.0 Alpha 11 验收测试报告（Calamares 安装器版）

- 测试日期：2026-11-19（VM 本地 CST；来宾内时钟为 EST）
- 测试人：Muse（QEMU 实测，按用户铁规：先下载、先实测、后汇报）
- 被测构建：GitHub Actions run **44434527811**（仓库 lukeqiang2000/DolphinOS，提交 dfd9694＋30e96aa；首建 44432206830 因 sid 删除 policykit-1 包名失败，改 polkitd＋pkexec 后重建成功）
- 实施记录：`~/workspace/dolphinos/ALPHA11-CALAMARES-PREP.md`

## 0. 结论先行

**Calamares 图形安装链机械层面端到端成立，但 Alpha 11 当前构建不可发布。**

- 安装器本体全程走通：桌面卡启动 → pkexec 免密提权 → 品牌与 Dolphin 样式 → 欢迎/地区/键盘/擦除分区/建用户/摘要/安装/完成页，两轮实测均到达 "All done."。
- **致命 bug（1 个）**：收尾步骤 `shellprocess@finalize` 的配置从未被 Calamares 读到（实例声明缺 `config:` 字段，Calamares 去找 `shellprocess.conf` 而不是 `shellprocess@finalize.conf`），job 拿到空脚本、零命令执行、还报成功。结果装盘系统里 finalize 的全部动作都没发生，其中最要命的是 greetd 配置没重写：Live 的自动登录段 `[initial_session] user="user"` 原样留在装盘系统里，而 live 用户已被 removeuser 删除 → **greetd PAM 认证失败循环、服务被 start-limit 停掉，装盘系统没有任何图形登录界面**。控制台登录正常、系统本身能启动，但普通用户装完机面对的是坏掉的登录。
- 修复只是一行配置（见 §5），修完必须重跑本报告 §4 的装盘验收腿再发布。

## 1. 产物

| 项 | 值 |
|---|---|
| ISO 文件 | live-image-amd64.hybrid.iso（artifact `dolphinos-amd64-iso`，zip 2,098,098,233 字节） |
| ISO 大小 | **2,110,216,192 字节** |
| ISO SHA256 | **e73c772e722b172b2fe82e2d3bac0d46e18c2132ca06d6b9459fb1f0b0be1548** |
| 本地路径 | `~/workspace/dolphinos/downloads/44434527811/dolphinos-amd64-iso/` |

## 2. 测试环境与方法

- QEMU（本机自备 qemu-system-x86_64，TCG 软模拟；宿主约 1.5 共享 CPU，整体很慢）：内存 3072MB、-vga std、1280×800、monitor/QMP unix sock、串口落盘。
- 本轮全程 BIOS 启动（live 与装盘各一轮完整＋live 诊断一轮）；UEFI 两路未跑（见 §7）。
- 安装目标盘：20G qcow2（`install-target11.qcow2`）。
- 驱动方式：截屏＋PS/2 相对鼠标归位点击（桌面可靠）＋键盘 Alt+N / Alt+I 等助记键走 Calamares 向导；装盘系统用 tty3 控制台＋journalctl 取证；finalize 根因用 live 会话内 `calamares -d` 调试日志定位。
- 中途宿主服务重启过一次、杀掉第一轮 QEMU（安装 9% 时）——Alpha 10 测试时同样发生过，属宿主问题、非来宾故障，重跑即完成。

## 3. 逐项验收

### 3.1 静态检查（ISO 解包比对）——通过

- ISO 内 `/etc/calamares` 整树、三个启动器脚本（dolphin-calamares / dolphin-calamares-root / dolphin-calamares-finalize）与仓库 `diff -r` **字节一致**；旧 dolphin-install 已不存在。
- 四套 QSS（dolphin/metro/fluent/material）、branding（branding.desc / stylesheet.qss / logo / welcome / slide1–3.png）齐全；品牌图源自用户原稿 `dolphin_vector.svg`，海豚 path 未动。
- dpkg 状态：calamares 3.4.3-1、polkitd、pkexec 均 install ok；自备 polkit 动作 `org.dolphinos.calamares` 与 rules.d 规则在位。
- ISO grub.cfg 为 timeout=0 / hidden（Alpha 11 新口径）。

### 3.2 Live 会话——通过

- GRUB 自动进入；Plymouth 官方海豚动画（溅水环＋DolphinOS ALPHA 字标，帧间有变化，形状与原稿一致）；Shell 桌面加载；Live 自动登录；「安装完整版」卡在位；无豆腐块字。
- 小瑕疵（与 Alpha 10 同族）：开机后第一次点击会被持有焦点的 OOBE 窗口吞掉，Shell 获得焦点后点击正常（两轮复现，第二下起正常，状态行显示「已打开 dolphin-calamares」）。
- live2 启动中瞥见 plymouthd 退出 abort 回溯打印（ply_event_loop 断言）——Alpha 10 已知上游小毛病，外观性、启动不受影响。

### 3.3 安装器启动链（头号未验风险）——通过

- `dolphin-calamares`（桌面卡真实点击）→ 读 settings.toml 主题（无配置时回退 dolphin）→ **pkexec 无密码弹窗**（自备 polkit 动作放行；Debian 自带动作是 auth_admin，Live 无密码用户本会被卡死，本版刻意设计正确）→ root 包装补会话 env → Calamares 起来。
- Welcome 页：官方海豚 logo/welcome 大图形状正确；Dolphin QSS 生效（深藏青底＋靛蓝高亮，侧栏 Welcome/Location/Keyboard/Partitions/Users/Summary/Install/Finish）；经正规启动器启动时界面语言为 American English。

### 3.4 完整 GUI 安装（live2 轮，键盘驱动）——通过

Welcome（American English）→ Location（默认 America/New York）→ Keyboard（Generic 105-key / English US）→ Partitions（**Erase disk 预选**、No swap、ext4、/dev/vda 20G）→ Users（姓名 Tester、登录名 tester 自动派生、主机名 dolphin-test、密码 test1234 两次，全绿勾）→ Summary（MSDOS 表、20479MiB ext4、boot 标志、bootloader 装 /dev/vda）→ Install（2% 设 boot 标志 → 12/24/35/48% "Filling up filesystems"（qcow2 实测约 450MB/分写入）→ 92% "Install bootloader."）→ **Finish 页 "All done. DolphinOS 9.0 Alpha 11 has been installed on your computer."**，Restart now 复选框在位（未勾），Done 正常关闭。安装全程无失败 job。

- 幻灯 slide1（欢迎使用 DolphinOS 9.0 Alpha 11）、slide2（四款内置主题）均显示；小瑕疵：1280×800 窗口下 slide1 大标题右侧似有轻微裁切，slide2 正常。

### 3.5 装盘系统（拔 ISO 从硬盘启动）——部分通过，图形登录不通过

通过的部分：

- GRUB/内核 7.3.4/systemd 正常从硬盘启动；主机名 dolphin-test 正确。
- **控制台 tester/test1234 登录成功**；`/etc/passwd` 有 `tester:x:1000:1000:Tester:/home/tester:/bin/bash`、**live 用户 user 已不存在**（removeuser 真生效）。
- fstab 正确：`UUID=b518c9f3-ca9e-49be-a3f4-b9b4d22b6c3e / ext4 defaults 0 1`；tester 的 sudo 需密码且 test1234 可用；bootloader 正常。

不通过的部分（全部源于同一个 finalize bug，见 §5）：

- **greetd.service failed（start-limit-hit）**：反复报错 `pam_unix(greetd:account): could not identify user (from getpwnam(user))`、`authentication error: pam_acct_mgmt: AUTH_ERR`、`unable to start greeter: session start failed`，重启计数 5 次后放弃。装盘系统 `/etc/greetd/config.toml` 仍是 Live 原版，`[initial_session] command="/usr/local/bin/dolphin-session" user="user"` 还在——自动登录一个已被删除的用户，PAM 必然失败。**装盘系统没有可用的图形登录。**
- `/etc/calamares`、`/etc/live`、`/lib/live` **都还在**；dpkg 中 calamares 3.4.3-1、live-boot 1:20250815 **仍为已安装**（purge 没发生）。
- `/etc/default/grub` 没有 finalize 应写的 TIMEOUT/CMDLINE/DISABLE 行 → 装盘启动全程文本日志、**没有 quiet splash 图形启动画面**（实测如此）。

### 3.6 主题→QSS 切换——部分验证

- 四套 QSS 文件在位（静态确认）；默认（无 settings.toml）→ dolphin.qss 的映射经两轮实测眼见生效。
- 非默认主题：在 live 会话写入 `~/.config/dolphinos/settings.toml` 为 `theme = "Metro"` 并经启动器拉起，启动器解析路径与默认路径同一代码、输入已确认落盘；但 QEMU 内 VT 切换异常（图形会话 VT 无法切回查看），**Metro/Fluent/Material 三套样式的实际上屏效果本轮无法验证**（低风险：同一映射代码，仅 sed 取值不同）。

### 3.7 单元测试

- 本轮未重跑 cargo 测试（宿主算力有限）；引用施工方结果：cargo check 干净、dolphin-shell 11 个单元测试全过（见 PREP 记录）。

## 4. 核心 bug：finalize 配置从未被读取（致命）

**现象**：安装界面全程无报错、正常到达 All done，但 finalize 的每一项动作（重写 greetd 配置、写 /etc/default/grub、删 /etc/live 与 /lib/live 与 /etc/calamares、purge live 包与 calamares）在装盘系统上全部没有发生。

**复现**：按 §3.4 正常安装一遍，拔 ISO 启动装盘系统，查 `/etc/greetd/config.toml` 与 `systemctl status greetd` 即见。100% 复现（本轮唯一一次完整安装即中招；且根因是静态配置错误，与环境无关）。

**根因（calamares -d 日志实证，live3 轮，来宾时钟 03:22:59）**：

```
void Calamares::Module::loadConfigurationFile(const QString&)
    WARNING: No config file for "shellprocess" found anywhere at
        "/home/user/src/modules/shellprocess/shellprocess.conf"
        "/etc/calamares/modules/shellprocess.conf"
        "/usr/share/calamares/modules/shellprocess.conf"
virtual void ShellProcessJob::setConfigurationMap(const QVariantMap&)
    WARNING: No script given for ShellProcessJob "shellprocess@finalize"
virtual void Calamares::CppJobModule::loadSelf()
    CppJobModule "shellprocess@finalize" loading complete.
```

即：`settings.conf` 的 `instances:` 只写了 `{id: finalize, module: shellprocess}`、**没有 `config:` 字段**，Calamares 因此按默认名去找 `shellprocess.conf`，而本版把文件命名为 `shellprocess@finalize.conf`——从未被打开。job 拿到空配置、脚本列表为空，执行时零命令、退出成功，安装界面自然毫无察觉；finalize 脚本本身又逐项 `|| true`，双保险地静默。

连带说明：同一份日志里 locale / keyboard / initramfs / umount 也有 "No config file" 警告，但那四个模块本就没打算给配置文件、用内置默认且功能实测正常，属无害；只有 shellprocess 这一处是真丢配置。

**修复建议（任选其一，一行级）**：

1. 首选（上游 calamares-settings-debian 的标准写法）：在 settings.conf 的 instances 条目下加一行 `config: shellprocess@finalize.conf`。
2. 或把配置文件改名为 `shellprocess.conf`（当前只有一个 shellprocess 实例，无冲突）。
3. 或删掉 `instances:` 声明、只在 exec 序列保留 `shellprocess@finalize`（自动实例会按 `模块@实例.conf` 找）。

另建议（纵深防御）：构建/冒烟环节 grep 一次 Calamares 会话日志中的 `No script given`，避免这类「静默空转」再次溜过。

## 5. 其他观察（非致命）

- 开机第一次点击被 OOBE 窗口焦点吞掉（§3.2），第二下正常；与 Alpha 10 的 OOBE/Shell 层叠竞态同族。
- slide1 大标题在 1280×800 下右侧似轻微裁切（外观，待大窗口复核）。
- plymouthd 退出 abort 回溯（Alpha 10 已知，上游问题，外观性）。
- 诊断中发现：绕过启动器、直接 `sudo calamares` 启动时界面语言会随机落到立陶宛语/波兰语等（Calamares 无 locale 时的回退行为）；经正规启动器两轮均为 American English。属测试方法产物、非产品问题，但说明启动器路径对语言环境有实际作用，不要绕开它启动。

## 6. 未覆盖项（无法验证）

- **装盘首启 OOBE**（无安装页版本）：被 §4 的 greetd bug 阻断——图形会话根本起不来，无法验证；修完 finalize 后随装盘验收一并补测。
- **UEFI 两路**（live-uefi / installed-uefi）：本轮未跑（BIOS 路已完整覆盖且耗时已长）；Alpha 11 的 EFI 资产与 Alpha 10 同源（A10 已验），但严格计本轮记未测。
- **Metro/Fluent/Material QSS 上屏效果**：见 §3.6。

## 7. 总判定

| 验收面 | 判定 |
|---|---|
| ISO 完整性与静态配置 | 通过 |
| Live 会话（GRUB/Plymouth/Shell/自动登录） | 通过 |
| pkexec 提权链（头号风险） | 通过 |
| 品牌与 Dolphin QSS | 通过 |
| 完整 GUI 安装走通 | 通过 |
| 装盘系统基础（启动/用户/分区/引导/sudo） | 通过 |
| finalize 收尾（greetd/GRUB/清理/purge） | **不通过（致命，根因明确）** |
| 装盘图形登录 | **不通过（被 finalize bug 阻断）** |
| 装盘 OOBE 首启 | 无法验证（被阻断） |
| UEFI 两路 | 未测 |
| 非默认 QSS 上屏 | 无法验证（低风险） |

**一句话：安装器换装 Calamares 的方向成立、主链全通，但 finalize 一行配置缺失让装盘系统开局没有图形登录——修 `config:` 一行、重建、重测装盘腿（§3.5）通过后，Alpha 11 才可发布。**

## 8. 证据索引（截屏在 `~/workspace/dolphinos/alpha11-work/runs/<run>/`）

- a11-live1：f02/f04 Plymouth 动画、f07 桌面＋安装卡、t02 polkitd 进程、t04 Welcome（终端启动）、i04 分区页（空盘）、i05–i07 Users 表单、i08 Summary、i09 安装 1%＋slide2、i10 安装 9%。
- a11-live2：f02 plymouthd abort 回溯、f06 桌面、c04 状态行「已打开 dolphin-calamares」、c05 Welcome（卡启动）、i01 分区页、i02 表单完成、i03 Summary、i04 安装 2%＋slide1、i05 12%、i11 92% Install bootloader、i12 **All done**。
- a11-inst1：f01/f02 启动文本日志、v3 tty3 登录提示（主机名）、v3b 控制台登录成功＋greetd failed、v3c greetd PAM 报错、v3d config.toml 全文＋passwd、v3e /etc/calamares·/etc/live·/lib/live 残留＋dpkg、v3g fstab。
- a11-live3：v3d/v3e **finalize 根因日志原文**、v3f 全部 "No config file" 警告清单、v3g settings.toml 改 Metro 落盘、t03–t05 calamares -d 窗口。
- 装盘磁盘保留在 `~/workspace/dolphinos/alpha11-work/install-target11.qcow2`（20G 虚拟 / 4.67G 实际），可供复查。
