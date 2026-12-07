# DolphinOS Alpha 7 打包报告

日期：2026-11-17。范围：把全部自研应用打包进 ISO，产出 Alpha 7。

## 结论先说

- **构建成功（第一轮即过）**：提交 `183e97b`，工作流 run `44064380731`，26 分 13 秒，success。
- **9 个自研二进制全部进镜像**（squashfs 实读逐个核对，见下表），greetd 已指向 dolphin-greeter，labwc 配置与蓝底兜底都在。
- **两个 feature 都编译通过**：browser 的 webkit、player 的 gst 在 sid 容器里装齐开发包后试编成功，ISO 里用的是 feature 版二进制（不是降级版）。
- **ISO 落地未完成（网络原因，正在自动续跑）**：今晚 PC 方向带宽只有约 30–50 KB/s（PC 直下 Azure 与 VM→PC 的 SFTP 实测都一样慢），1.84 GB 预计要十几个小时。已留 PC 本地计划任务自动跑完并收尾（见「ISO 落地状态」），不要误以为已在 D 盘就位。
- **真机/VirtualBox 试跑未验证**：按分工由用户本人试跑，本报告不声称能进桌面已实测。

## 提交与构建

- 提交：`183e97b`「Alpha 7: 全部自研应用打包进 ISO」（79 文件，+7152/-108），已 push 到 github.com/lukeqiang2000/DolphinOS 的 main。
- 纳入内容：apps/ 全部自研（11 crate、Cargo.lock）、image/ 会话接线与 CI 脚本、工作流改动。未纳入：target/ 等构建产物、check6/、tools-*/、各 REPORT.md、log_iso_upload.ps1（均为本地文件，沿用仓库既有口径）。
- 注：本提交之后仓库又多了两个提交（c43c059 开机体验层、0db494e 软件光标），是并行工作的成果，**不在 Alpha 7 ISO 里**，未触发新构建。
- 工作流：run 44064380731，artifact `dolphinos-amd64-iso`（id 14319824711，zip 1,841,015,569 字节，保留 7 天）。

## 构建方式改动（image/ci-build.sh + 工作流）

- ISO 改在 debian:sid 特权容器里先编译应用再构建：容器内装 cargo/rustc、build-essential、pkg-config、libfontconfig1-dev、libxkbcommon-dev、libssl-dev、libgtk-3-dev、libsoup-3.0-dev、**libwebkit2gtk-4.1-dev、libgstreamer1.0-dev、libgstreamer-plugins-base1.0-dev**。
- `cargo build --release` 全量编译 → strip → 注入 `image/config/includes.chroot/usr/bin/`（只在 CI 工作区，不进 git）。
- feature 试编：`cargo build --release -p dolphin-browser --features webkit` 与 `-p dolphin-player --features gst` 各一次，脚本打标记、失败自动降级默认版。本轮标记实读日志：**FEATURE_WEBKIT_RESULT=OK、FEATURE_GST_RESULT=OK**。

## 9 个二进制进镜像实证（Alpha 7 squashfs 逐个回读）

| 二进制 | 字节数 | 说明 |
|---|---|---|
| dolphin-shell | 24,540,360 | 默认版 |
| dolphin-oobe | 24,351,944 | 默认版 |
| dolphin-greeter | 23,946,448 | 默认版 |
| dolphin-settings | 23,807,176 | 默认版 |
| dolphin-files | 23,631,048 | 默认版 |
| dolphin-browser | 23,532,744 | **webkit feature 版**（构建时间戳晚于默认批，为试编后替换） |
| dolphin-photos | 21,705,864 | 默认版 |
| dolphin-player | 21,378,216 | **gst feature 版**（同上） |
| dolphin-terminal | 21,091,472 | 默认版 |

另实读确认：`/usr/bin/swaybg` 在位；`/usr/local/bin/dolphin-session` 在位。

## 会话接线改动清单

- **greetd**：`image/config/includes.chroot/etc/greetd/config.toml` 的 default_session 改为 `command = "/usr/bin/dolphin-greeter"`、`user = "_greetd"`（按 greeter README 对接法）；ISO 内实读一致。agreety 不再是默认会话（它随 greetd 包自带、仍在镜像里，不是独立包）。
- **pixman 兜底保留**：greeter 的 `start_session` 命令由裸 `labwc` 改为 `/usr/local/bin/dolphin-session`（apps/greeter/src/greetd.rs，含单测更新，本机 cargo test -p dolphin-greeter 5/5 过）；dolphin-session 仍是「labwc 秒退才以 WLR_RENDERER=pixman 重试」，并按黑屏报告 P1 把 labwc 的 stdout/stderr 追加落盘到 `/tmp/labwc.log`。
- **labwc 系统级配置**（includes.chroot/etc/xdg/labwc/，ISO 内实读一致）：
  - `rc.xml`：Alt+Tab / Alt+Shift+Tab 切换窗口；Super+Enter 开自研 dolphin-terminal；Super+Shift+Enter 开 foot 兜底终端。
  - `autostart`：`swaybg -c '#0b5bcb'` 蓝底兜底 → `dolphin-shell`（输出落 /tmp/labwc.log）→ 写心跳 `/tmp/dolphin-desktop-ready`。
  - `menu.xml`：根菜单含自研终端、foot、文件、浏览器、设置、Reconfigure、Exit。
- **hook**（0090）：双保险校验串改为 dolphin-greeter；新增 9 个 /usr/bin/dolphin-* 在位检查与 chmod；原 mask getty@tty1、enable greetd/seatd 逻辑未动。
- **包列表**：加 swaybg、libfontconfig1、libxkbcommon0、libwebkit2gtk-4.1-0、libgstreamer1.0-0、libgstreamer-plugins-base1.0-0、gstreamer1.0-plugins-base/good；**移除 thunar**（文件管理由 dolphin-files 接替）；**保留 foot** 作兜底终端（Super+Shift+Enter 与根菜单均可达）。
- **.desktop**：9 个应用入口进 /usr/share/applications（greeter 为 NoDisplay）。
- **grub.cfg 实读**：主入口含 `boot=live components live-config.noautologin` ✓。

## ISO 校验（VM 校验副本实测）

- ISO 大小：**1,853,083,648 字节**；SHA256：**e8ca3d08b280f4467012526e1e671cb2f9af7029b651c4929b4416416114c135**。
- 校验方法：gh run download 取 artifact 到 VM workspace，xorriso 提 grub.cfg、unsquashfs/sqfscat 解 squashfs 逐项实读（结果见上）。校验中间物 check7/ 已删；**ISO 副本暂时保留在 ~/workspace/dolphinos/downloads/44064380731/**，因为 PC 落地尚未完成，这是除 GitHub artifact（7 天过期）外唯一的完整副本，PC 落地核验后再删。

## ISO 落地状态（未完成，自动续跑中）

目标：`D:\dolphinos\iso\DolphinOS-Alpha-7-amd64.iso`（不覆盖旧版、C 盘旧文件未动、Alpha 6 存档完好）。

实测经过（如实记录）：
1. 按现行规矩先走 PC 直下载：VM 取签名直链（有效期只有约 10 分钟）→ PC 计划任务 MuseDolphinA7Download(in) curl 断点续传。第一轮因签名在 VM 校验下载期间过期而失败（Azure 回 AuthenticationFailed，zip 只落 544 字节错误体，已删）；换新签名后下载跑通，但 **PC 侧速度只有约 51 KB/s**（curl 日志实测），1.84 GB 预计约 10 小时。
2. 改走 VM→PC 的 SFTP 传已校验 ISO：实测约 37 KB/s，50 分钟只传 110 MB；第二轮 19 分钟传 26 MB，同量级慢。今晚两个方向的链路都慢，属网络状态，非脚本问题。
3. 现行安排（都在 PC 本地、与 VM 无关、可无人值守跑完）：
   - 计划任务 **MuseDolphinA7Download2** 正在跑 a7_download2.ps1：单条 curl 长连接续传 alpha7.zip（签名只在建连时校验，连接不断就能下完；断了会以 -C - 续传，但续传需要新签名——脚本每轮重读 a7url.txt，若中途断线，需有人刷新一次签名 URL 文件才会继续）。
   - 计划任务 **MuseDolphinA7Finalize** 守候中：等下载脚本写出「extract done」后，自动把解出的 ISO 复制为 `D:\dolphinos\iso\DolphinOS-Alpha-7-amd64.iso`，核对大小 1853083648 与 SHA256（与上表一致才算数），把结果写 `D:\dolphinos\iso\alpha7-final.txt`，并按 Alpha 6 同格式给 VERSIONS.txt 追加 Alpha 7 一行、给 SSH_LOG 补记一行。**VERSIONS.txt 的 Alpha 7 行要等这个收尾任务核验通过后才会出现，现在还没追加。**
   - 截至本报告：alpha7.zip 约 50 MB（20:39 实测），D 盘目标 ISO 尚未就位；SFTP 的 26 MB 残件已删除以免误认。

## 未验证 / 风险（明确标注）

- **真机/VirtualBox 试跑未做**：能否经 dolphin-greeter 登录进桌面、Shell 顶栏与卡片是否正常显示、蓝底兜底是否生效，都要等用户试跑 Alpha 7 后才知道。
- **greeter 端到端未联调**：dolphin-greeter 与 greetd 的真实问答、以及 Slint 界面在 greetd 拉起方式下的显示（图形 greeter 通常需要合成器环境），仍是首次真机验证的风险点；若登录屏起不来，可在 tty 用 user/live 登录排查 /tmp/labwc.log 与 journalctl -u greetd。
- browser 的 webkit 版与 player 的 gst 版只做到「编译通过并进镜像」，内嵌渲染/真播放未在真机运行验证。
- PC 落地完成时间取决于网络恢复；完成证据看 `D:\dolphinos\iso\alpha7-final.txt` 的 match=True。
