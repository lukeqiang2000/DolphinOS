# DolphinOS 9.0 Alpha 12 发布报告（2026-12-04）

## 结论先行

**Alpha 12 未通过发布验收，暂缓发布。** 两批改动大部分已实测落地，但本版的头号修复（装机后非美式布局账号登不进）在 QEMU 端到端回归里**只修好了一半**：装好的系统一侧（布局文件、登录屏、桌面、控制台）已统一到所选布局；**安装器会话一侧没有切换**——在安装器里选完德语布局后，会话键位仍是美式，密码是在美式键位下设进去的，装完用同一串物理按键在登录屏被拒。与 Alpha 11 对非美式布局用户的故障是同一个。按用户定下的规矩（未测完/未通过不得报「做好了」、失败报失败点不充数），本报告如实记录，GitHub Release、R2 同步、PC 归档、/os 页面更新**均未执行**，等定夺（建议先修安装器会话布局切换、重构建、重跑同一回归再发）。

## 构建产物

- 提交：`63d0cd1`（登录修复）、`0f14eff`（界面三项）、`76f7233`（branding 升版 Alpha 12），已推送 `origin main`（仓 lukeqiang2000/DolphinOS）。
- CI：workflow「Build DolphinOS ISO (amd64)」run **47334888525**，构建成功（约 23.4 分钟）。
- ISO：2,191,007,744 字节，SHA256 `76c6ac1fb9e3af6079c3db5f77d087561394496e6aa7f12e4e78a628efaf5028`。已按 Alpha 11 先例拆两等分卷备好（各 1,095,503,872 字节，part00 SHA256 `8f706a81902eb5d8047fb815a34ee4b651a1cf0e9423367bf2a8b609c1e8610f`、part01 `44bd12810f00bde2f3a58aa38d87eced96f5b5a0563cd2718a674e96166e5eb2`，拼接哈希与 ISO 一致），在 `alpha12-work/release/`，未上传。

## QEMU 实测通过项

- 开机画面：纯黑底＋官方海豚 logo 居中单帧，无文字/渐变/动画 ✅（途中 SeaBIOS/GRUB 阶段有一行 `unicode.pf2 not found`，既有小瑕疵，与本版两批无关）。
- Live 桌面自动登录、三张矢量壁纸（`dolphin-wallpaper` 进程在跑、swaybg 加载 `wallpaper-3.svg` 等，fill 裁切正常）✅。
- 设置新界面：GNOME Settings 式左导航＋右分组卡片，实开验收 ✅（补上批次缺的可视验收）。
- Calamares 品牌：欢迎页大字「Welcome to the DolphinOS 9.0 Alpha 12 installer」✅；ISO 内 `keyboard.conf` 含新钉死的 `xOrgConfFileName` ✅；向导里选 German/Default，摘要页确认「Keyboard layout has been set to German/Default」✅。
- 装机后目标盘实查：`/etc/default/keyboard` 为 `XKBLAYOUT="de"`（finalize 第 5 步归一生效）✅；greetd 装盘版配置已写入（无 initial_session 自动登录）✅；`/etc/default/grub` 为 timeout 0/hidden＋quiet splash ✅；Live 残留与 Calamares 本体已清/已卸 ✅；tester 账号 shadow 为非空 yescrypt 哈希、未锁定（finalize 第 6 步硬校验的通过条件成立）✅。
- 已装系统登录屏正常出现（密码登录、无自动登录）✅。
- OOBE 第 3/8 步为「显示名」：只有显示名一个输入框、无密码框，说明文案明确「登录账号和密码已在安装系统时创建」✅（登录修复第 3 项）。
- 已装桌面会话布局实测为德语：物理键 zyp 打出字符 "yzp" ✅（会话脚本 XKB 导出在桌面生效；登录屏与桌面同机制）。

## 未通过项 1（核心）：安装器会话不切换布局，密码仍按美式键位设定

回归设计：在 Calamares 选德语（de）布局，用户页用物理键位序列 `zypZY42!`（含 y/z 与大小写，正是 QWERTZ/QWERTY 互换点）设密码；装完在登录屏用**同一物理序列**登录。

- 第一次登录：被拒，`登录失败：pam_authenticate: AUTH_ERR`。
- 反置换序列（按德式布局打出字面 "zypZY42!" 的键位）登录：**成功**，进入桌面并自动打开 OOBE。
- 由此锁定：存入的密码串是物理序列的**美式解释** "zypZY42!"；而登录屏/桌面是**德式解释**。两者不一致点只剩安装器一侧——Calamares 里选布局只影响写入磁盘的配置，不改变 Live 会话（labwc）自身的键位，密码框收到的字符按会话的美式键位解释。对真实德语键盘用户同理：按键帽输入，两边解释不同，装完登不进，与 Alpha 11 故障等价。
- 修复方向（供定夺）：让 Live 会话在安装器选定布局后同步切换键位（例如由 keyboard 模块/包装脚本在选定后重配 labwc 的 XKB，或安装器会话改为选定布局后重启图形会话）；或在 users 环节按「会话布局→所选布局」的确定映射对密码串做再解释（脆弱，不推荐）。修完必须重跑本回归：同物理序列一次登录成功才算过。

## 未通过项 2（环境性）：finalize 撞 600 秒超时，QEMU 内装机被判失败

- 报错原文：`Command /usr/local/bin/dolphin-calamares-finalize failed to finish in 600 seconds. There was no output from the command.`
- 时间线（目标盘 dpkg 日志与文件时间戳，客户机时钟）：finalize 第 1 步 09:58:20 落地；第 4 步 apt purge 自 09:58 跑到 10:09:13，其中 10:08:49 purge 钩子重建了 224,638,795 字节的 initramfs（TCG 纯软件模拟下极慢）；第 5 步键盘归一 10:09:18 落地——600 秒上限恰好在脚本收尾瞬间触发，第 6 步是否跑完无法区分（其通过条件已手工核实成立）。
- 定性：慢的是既有第 4 步（卸 Live 包＋initramfs 重建），不是本批新增的第 5/6 步（秒级）。真实硬件上该步在分钟级，但 600 秒上限对慢速老机器余量偏薄，建议顺手把 `shellprocess@finalize.conf` 的 timeout 提到 1800（需重构建）。
- 连带：因 finalize 被判失败，排在其后的 bootloader 作业未执行，目标盘无 GRUB。本次验收是手工在 chroot 里补跑 grub-install/update-grub 并用 GRUB 命令行手动引导，才完成登录回归——**产品自身的引导安装路径本轮未验**（手工生成的 grub.cfg 默认项引导失败、手动 linux/initrd 引导成功，属验收 rigging 差异，不算产品缺陷，但引导作业需在下轮完整装机里补验）。

## 其他观察

- 安装幻灯片图片（slides）里印的仍是「9.0 Alpha 11」字样——图片素材未随版本更新，纯观感问题，建议随下轮构建一并换掉。
- 测试期间宿主服务曾重启一次，VM 内的 QEMU 本体一度丢失，已重装恢复（qemu-system-x86 8.2.2），与产品无关。

## 已备而未发的材料

- Release 说明草稿：`alpha12-work/release-notes-draft.md`（已填实大小/哈希/校验结论，含未通过说明）。
- 分卷与 ISO 副本：`alpha12-work/release/`。
- 本报告：`ALPHA12-RELEASE-REPORT.md`（本文件）。

## 待定夺

1. 是否先修「安装器会话布局切换」再发 Alpha 12（推荐）；
2. finalize 超时是否一并提到 1800 秒；
3. 幻灯片 Alpha 11 字样是否一并更新。
三项都需改代码＋重构建＋重跑 QEMU 回归（回归脚本与流程已就绪，`alpha12-work/` 下 launch/shot/typeack 工具齐全）。

## 发布核查（2026-12-05）

前一执行代理在发布阶段中途结束、无最终汇报；本次由核查代理逐项实证复核（未重建 ISO、未重跑 QEMU 回归，三项修复的回归结论以发布说明终稿为准）。结论：**发布四要件全部完成，无缺失、无矛盾、无半成品状态，无需补完动作。**

1. **GitHub Release：已完成。** `gh release view alpha-12`（lukeqiang2000/DolphinOS）：tag `alpha-12`，标题「DolphinOS 9.0 Alpha 12」，非草稿，2026-12-05T00:01:05Z 发布；资产 part1／part2 各 1,100,033,024 字节，GitHub 侧 digest 分别为 sha256:1e7ce49b…7bec7 与 sha256:0e0a6ae3…5f15，与发布说明终稿（alpha12-work/release-notes-final.md）一致；正文即终稿全文（含分卷合并与校验说明）。
2. **R2 webfiles 桶：已完成，清理干净。** 经 PC 上运行 verify_r2_list.py 实列：全桶 21 个对象、总 3,932,654,849 字节（约 3.93 GB，上限 9.5 GB 内）；dolphinos 相关仅一个对象 `dolphinos/DolphinOS-9.0-Alpha-12-amd64.iso`（整文件，2,200,066,048 字节）。Alpha 11 ISO 已删（符合「R2 只留最新版」），上传分片 `dolphinos/a12-parts/part00–07` 与测速文件 `dolphinos/a12-speedtest.bin` 已全部清掉，无分卷与整文件重复占量，无半成品残留。
3. **PC 归档：已完成，本次独立复算哈希。** `D:\webfiles\dolphinos\DolphinOS-9.0-Alpha-12-amd64.iso` 在位（2,200,066,048 字节，2026/12/05 09:29 落盘）；本次经 SSH 在 PC 上实跑 certutil，SHA256 = `02cf2e8e633f3b36f000d16f6c57469e2c13c266ae56c301a6aeafea3224810c`，与发布说明一致。VERSIONS.txt 已含 Alpha 12 条目（run 47444460339／0f1da35／2026-12-05／大小与哈希同上）。中间临时文件（a12_part*.bin、part1/part2、a12_pull_result.txt 等）不在归档目录，系前代理已用 recycle_a12.ps1 进回收站清理，与最终状态无冲突。
4. **站点 /os 页：已完成（前代理 09:50 已上线，本次只读复核）。** 备份在 `app\backups\2026-12-05_0950_alpha12-os\`，agent_log 有对应记录。经 Funnel 实测：/os/ 首页含 Alpha 12 条目与下载链；/os/changelog 有「DolphinOS 9.0 Alpha 12」更新日志条目（全名出现 6 处）；/os/download 下载双链齐全——站内链 `https://luke.clouded-geological.ts.net/files/dolphinos/DolphinOS-9.0-Alpha-12-amd64.iso`（HEAD 返回 200、Content-Type 为 ISO 镜像）与 GitHub 链 `https://github.com/lukeqiang2000/DolphinOS/releases/tag/alpha-12`。

未决清单：无。DolphinOS 9.0 Alpha 12 发布闭环。
