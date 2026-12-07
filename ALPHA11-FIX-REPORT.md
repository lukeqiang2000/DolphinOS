# DolphinOS 9.0 Alpha 11 — Calamares finalize 致命 bug 修复与复测报告

- 日期：2026-11-19（Asia/Shanghai）
- 前置报告：`ALPHA11-REPORT.md`（首轮验收，finalize 未执行的完整取证）、`ALPHA11-CALAMARES-PREP.md`
- 结论：**修复有效，复测核心项全部通过。** 装盘系统可正常图形登录；finalize 的各项收尾均已真实执行。仅剩一个小残留（4 个 live-* 辅助子包未被 purge 列表覆盖）与两项未验项（UEFI 路、非默认主题 QSS 上屏），见文末。

## 1. 修复

- 文件：`image/config/includes.chroot/etc/calamares/settings.conf`
- 改动（一行）：`instances:` 的 finalize 条目补上 `config: shellprocess@finalize.conf`，Calamares 不再去找不存在的 `shellprocess.conf`。
- 提交：`e7ec45c`（`fix(calamares): give finalize instance its config file so the finalize script actually runs`），已推送 `main`。
- 静态复核：从新 ISO 抽出 squashfs 读回 settings.conf，确认含该行。

## 2. 构建与新 ISO

- GitHub Actions run：**44452543000**（2026-11-19 03:35:50Z 触发，约 27 分钟，success）
- Artifact：`dolphinos-amd64-iso`（id 14497890719，zip 2,095,686,910 字节）
- ISO：`live-image-amd64.hybrid.iso`
  - 大小：**2,107,797,504 字节**
  - SHA256：**be5e928f02d0da952f8e4e88764b10db1d1d26b596cc4c8640af97b0ce6c647f**
  - 本地副本：`~/workspace/dolphinos/downloads/44452543000/dolphinos-amd64-iso/`
- 注：下载途中 VM 磁盘配额曾打满（主代理已紧急清理旧 run 目录），最终经 GitHub API + curl 断点续传完成，大小逐字对上。

## 3. 复测环境

- 系统 QEMU 8.2.2（便携 QEMU 树在清盘中丢失，改用 apt 系统包），BIOS/SeaBIOS 路，virtio 盘 20G（新盘 `install-target11fix.qcow2`），3G 内存、2 vCPU。
- 脚手架：`~/workspace/dolphinos/alpha11-work/`（`launch_fix.sh`、截屏/键鼠工具链；新增慢速键入 `bin/type2.py`——本轮发现 0.25 秒/键的快速键入在 Slint 终端里会丢字/串行错乱，0.9 秒/键稳定）。
- 证据截屏：`alpha11-work/runs/a11-fix1/`（Live+安装）、`runs/a11-fix2/`（装盘启动/登录/OOBE/tty3 取证）。

## 4. 复测逐项结论

### Live 与安装（轻量冒烟，第二次全程走通）
| 项 | 结果 |
|---|---|
| GRUB 自动进 Live、Plymouth 官方海豚动画 | ✅ |
| Live 自动登录进 Shell、「安装完整版」卡在位 | ✅ |
| 点卡经 pkexec 链拉起 Calamares（状态行「已打开 dolphin-calamares」，免密放行） | ✅ |
| 品牌/Dolphin QSS（Welcome 页标题 Alpha 11、侧栏六页） | ✅ |
| 向导全程：Location/Keyboard 默认 → Erase disk 预选（ext4、MBR）→ 建用户 Tester/tester、主机名 dolphin-test、密码校验通过 → Summary → Install | ✅ |
| 安装完成 "All done."（无失败弹窗；本轮总时长约 28 分钟，主因宿主限速） | ✅ |

### 装盘系统（本轮核心，全新验证）
| 项 | 结果 | 证据 |
|---|---|---|
| 磁盘启动出现 **Plymouth splash** | ✅ | `a11-fix2/b01`：官方海豚开机动画（旧版为纯文本启动） |
| **greetd 图形登录界面出现** | ✅ | `a11-fix2/b03`：DolphinOS 登录卡（用户名/密码/登录） |
| **tester 登录进 Shell 桌面** | ✅ | `a11-fix2/b08`：桌面卡片 + 顶栏时钟 |
| **首启 OOBE 自动运行、无安装页** | ✅ | 同上：设置向导第 1/8 步·语言 → 第 2/8 步·网络（可跳过）；装盘桌面无「安装完整版」卡 |
| 无 live 用户 | ✅ | tty3：`/home` 仅 tester；`id` = uid 1000(tester)，含 sudo 组 |
| /etc/live、/lib/live 不存在 | ✅ | tty3 `ls` 三处均 No such file or directory |
| /etc/calamares 已清 | ✅ | 同上 |
| greetd 配置已换装盘版 | ✅ | config.toml 仅 `[terminal]` + `[default_session]`（dolphin-greeter-session），**无 `[initial_session]`**，文件头注明由 dolphin-calamares-finalize 改写 |
| /etc/default/grub 已写入 | ✅ | `GRUB_CMDLINE_LINUX_DEFAULT="quiet splash"`（与 splash 实景互证） |
| calamares 已 purge | ✅ | `dpkg -l` 无 calamares |
| live 主包已 purge | ✅（带小残留） | live-boot / live-config / live-tools 本体均不在 dpkg 列表；**残留 4 个辅助子包仍为 ii**：live-boot-doc、live-boot-initramfs-tools、live-config-doc、live-config-systemd。原因：finalize 脚本 purge 列表只写了 `live-boot live-config live-tools calamares` 四个包名，未含子包。功能上无影响（无 live 配置/目录残留、系统正常），如需字面清零，下一版把子包名补进 purge 列表即可 |
| finalize 日志 | 说明 | 脚本 `log()` 只写 stdout（进 Calamares 会话日志，随 Live 会话消散），目标系统 /var/log 无单独日志文件；其执行由上述全部落盘结果反证 |

## 5. 未验项（如实标注）

- **UEFI 路**：未测（本轮仍 BIOS/MBR 路，与首轮同）。
- **非默认主题 QSS（Metro/Fluent/Material You）上屏**：未验（QEMU VT/会话切换限制与首轮相同，低风险；Dolphin 默认 QSS 已实测上屏）。
- OOBE 仅走通前 2 步（语言、网络），未完整走完 8 步；Live 侧本轮未重复 `calamares -d` 调试日志复核（静态复核已确认配置落盘）。

## 6. 红线遵守

未发布、未上传 GitHub Release、未改 /os 页面、未归档 ISO 到 PC——等主代理在复测通过后统一安排发布记账（Alpha 11 全名、VERSIONS.txt、/os 更新日志与下载链等）。
