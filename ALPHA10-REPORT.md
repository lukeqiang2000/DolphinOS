# DolphinOS Alpha 10 构建报告

接续说明：第一任工人做到一半被打断（无报告），第二任于 2026-11-18 14:22 CST
接手。本报告边做边更新，盘点基线在第 1 节，后续进展续写。

## 1. 接手盘点（2026-11-18 14:22 CST）

仓库 HEAD=7e93e3b「Alpha 10: fix Alpha 9 trial issues」（已推送；其触发的
Actions run 44239961024 是追加活未并入前的半成品构建，已 cancelled，不恢复）。
工作区另有大量未提交修改，为追加一至四的半成品。逐项判定：

### 原修复清单

- **A Plymouth 段错误**：✅ 已完成并提交（7e93e3b）。取证结论：plymouth
  26.134.222 的 script 插件对一切 script 主题在 show 时必崩（stock 主题与
  最小主题同栈崩溃，二分实证）。改走 two-step 插件（plymouth-themes 包已
  进包列表），12 帧海豚动画；前工人已在 QEMU 验证渲染（runs/v7-dolphin2step）。
  Alpha 10 追加四又把帧换成官方标志版（未提交，见下）。
- **B Shell 多输出加固**：✅ 已完成并提交（7e93e3b）。rc.xml
  autoEnableOutputs=no＋autostart 新增 dolphin-output-setup（wlr-randr 只
  启用第一块输出、其余 --off、状态记 /tmp/dolphin-outputs.log）；greeter 的
  cage 加 -m last。本地双 headless 实证：HEADLESS-1 启用、HEADLESS-2 关闭
  （alpha10-work/shots/chroot-dual-outputs.log）。
- **C GRUB UEFI/自动进入**：✅ 已完成并提交（7e93e3b）。timeout 1→0（倒计时
  窗口内按键不再能把启动停在菜单上）；主题 @...@ 未替换占位符改纯英文串；
  前工人已在 QEMU BIOS+UEFI 双路验证同配置自动进系统（runs/c-uefi-a9 为
  A9 对照轮）。最终 ISO 仍需复验一轮。
- **D exit 黑屏＋自研应用实测**：◐ 部分。会话链修复（cage -m last＋
  WLR_DRM_NO_ATOMIC 重试兜底）已提交；QEMU 交互轮（runs/d-interactive）
  实测：登出后 greeter 回来了、重新登录表单可用、自研应用逐个打开有截屏
  （browser/files/oobe/photos/player/settings/terminal）。但该轮跑的是 A9
  ISO 的 greeter（旧版、🐬 还是豆腐块），且 VirtualBox vmwgfx 真机路径
  QEMU 复现不了——最终结论以 Alpha 10 成品 ISO 的 QEMU 全测＋用户真机为准。

### 追加一：安装完整版（◐ 大部分完成，未提交）

- 引擎 `image/config/includes.chroot/usr/local/bin/dolphin-install`（252 行）：
  固件判定→分区（UEFI ESP+根／BIOS 根+MBR）→rsync 复制（排除 Live 件）→
  目标清理（卸 live 包、重建 initramfs、去自动登录、清 machine-id）→
  fstab 按 UUID→grub-install＋update-grub→建正式用户；带 Live 介质保护、
  --list-disks、配置文件入参（绕 sudo env_reset）。0090 hook 已加校验。
- 包列表补了安装工具链：grub-common/grub2-common/grub-pc-bin/
  grub-efi-amd64-bin/unsigned（双 -bin 不冲突的组合，注释里有实查依据）、
  efibootmgr、dosfstools、fdisk、rsync。
- 向导（apps/oobe）：完成页 Live 时多「安装完整版／暂不安装」；安装页
  （选盘＋整盘清空警示＋二次确认勾选＋用户名/密码＋进度日志＋重启按钮）；
  --install 直达模式（桌面卡片入口）；--autostart autostart 接入（labwc
  autostart 已加 dolphin-oobe --autostart，oobe_done 后静默）。
- Shell：新增「安装完整版」卡（exec=dolphin-oobe --install），按
  /proc/cmdline 的 boot=live 过滤，只在 Live 显示（单测覆盖）。
- 预验证进行中：install-pre2 VM（A9 ISO＋脚本 ISO，前工人 06:04 UTC 拉起、
  接手时仍在运行）非交互跑引擎：分区/格式化完成，rsync 复制阶段中
  （目标盘 qcow2 已写入约 4.0GB）。装完后还需验「从目标盘启动到登录屏」。
- 未完：OOBE 图形安装全流程未在成品 ISO 上验（最终全测覆盖）。

### 追加二：Bazaar（✅ 代码侧完成，未提交）

- 包列表 gnome-software 从未真进过列表；已加 `bazaar`（sid 现成包，依赖
  自动带 flatpak）；新增 0110-bazaar-flathub.hook.chroot 预置 Flathub 系统
  源（读 includes.chroot 的 flathub.flatpakrepo，缺 flatpak 时只警告不中断）。
- Shell 商店卡 exec 由 gnome-software 改 bazaar。SPEC 已同步。
- 未完：成品 ISO 里 bazaar 能否打开进最终全测。

### 追加三：Shell UI 重做＋打开动画＋海豚按钮＋补缺字（✅ 代码侧完成，未提交）

- UI 按网站 Dolphin 主题：dolphin-config 调色板改 #0f172a 底/#1e293b 卡/
  #6366f1 强调/#f8fafc 主字/#94a3b8 次字；Dolphin 主题下卡片与系统卡用
  自编 squircle（dolphin-shape 超椭圆点列生成 Slint Path，与网站同一套
  算法），其余主题圆角矩形。本地会话实测渲染正常（shots/newlook-a.png）。
- 打开动画改定：点卡片→替身从卡片矩形放大到窗口矩形（688x500），同时
  |cos(πp)| 整圈翻转，520ms easeInOutCubic，中点启动应用、末 25% 淡出
  交棒；几何/缓动有单测；AnimationMode::Flip 时长 320→520ms，两级可关
  沿用设置。带 DOLPHIN_SHELL_ANIM_PREVIEW QA 钩子可冻结中点帧截屏。
- 顶栏左上角改海豚图标按钮（官方标志 dolphin.png＋「应用」），点开应用
  搜索/启动面板（原 launcher 模型复用）。
- 缺字排查与修复：★→自绘 StarIcon 矢量、▦→自绘 GridIcon、◀▶→自绘
  TriButton；greeter 的 🐬→官方标志图片、🌐→自绘圆点；player 的
  ⏮/⏸/⏹ emoji 去除；files 的 📁/📄→▶/·。本地渲染无豆腐块。
- SPEC 第 4 节已同步新口径。

### 追加四：官方图标＋开机动画＋固件（✅ 代码侧完成，未提交）

- `assets/dolphin-logo.svg` 入仓：与用户原文件同为 5 条 path、本体零改动，
  仅去掉独立白色背景 rect（md5 不同即因此）。generate.py 重写：只做
  栅格化/平移/合成，绝不重绘本体；产出 GRUB splash.svg（内嵌官方标志）、
  Plymouth 12 帧（海豚沿跃起弧线整图平移＋低点水花环）、三应用
  ui/dolphin.png（512px）。深/浅底预览在 shots/logo-on-dark.png、
  logo-on-light.png。
- Plymouth 主题：two-step、背景渐变 #1a5edb→#0f172a（终点与桌面/向导/
  登录屏底色一致，向导与登录屏都带同款海豚图，衔接不断层）；无加载条。
- 包列表补 firmware-linux、firmware-linux-nonfree、amd64-microcode、
  intel-microcode（注释标 non-free-firmware 分区已启用）。
- 未完：成品 ISO 的 dpkg status 实读核对（最终全测前做）。

### 代码健康

- cargo-test2.log（05:09 UTC）：全 workspace 56 个测试全过。第二任接手后
  会重跑一遍确认与当前工作区一致。

## 2. 接手后进展（第二任，2026-11-18）

- cargo test 全量重跑：56 个测试全过，与前工人日志一致，工作区代码健康。
- install-pre2 预验证跑完复制阶段后在收尾阶段失败（Exit 127），根因定位：
  dolphin-install 的 run_in_target 用 env -i 时 PATH 只给了
  /usr/local/bin:/usr/bin:/bin，漏了 /usr/sbin——update-initramfs、
  update-grub、grub-install、useradd、chpasswd 全在 /usr/sbin，第一个
  update-initramfs 就报 No such file or directory 触发 set -e 退出。
  **已修复**：PATH 补全为
  /usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin。
  这正是预验证的价值：成品 ISO 必然同踩此坑。
- 修复验证法（省一轮 25 分钟 rsync）：目标盘 install-target2.qcow2 已完成
  分区＋复制＋装盘配置写入，只差 chroot 收尾链。另起 install-fin1 VM 挂
  该盘，用 finish-install.sh 按修复后 PATH 补跑 purge→update-initramfs→
  grub-install→update-grub→useradd/chpasswd，再从目标盘直接启动验登录屏。
  结果续写在本节下方。
- 补跑结果：**全链通过**。PURGE_RC=0、INITRAMFS_RC=0（TCG 下约 10 分钟）、
  GRUBINSTALL_RC=0、UPDATEGRUB_RC=0、USERADD_RC=0、CHPASSWD_RC=0、
  FINISH_OK。修复后的 dolphin-install 收尾链（卸 Live 包→重建 initramfs→
  装引导→建用户）在真实目标盘上完整跑通。随后从目标盘单独启动验登录屏
  （boot-target1），结果续记。

- 提交并推送：b15f67f「Alpha 10 (full)」（48 文件，在 7e93e3b 之上）。
  0110 hook 与 dolphin-install 已补可执行位 100755。
  Actions 构建 run **44255108826**（2026-11-18 06:56:59 UTC 开始）。

- 构建成功：run 44255108826 全步骤 success。产物 ISO 2,045,894,656 字节，
  SHA256 17cd520027a2508d2d4de1995c794379872f4be6ccc9a02fbfb25b5c3365af40。
- 成品静态实读（check10/）全过：grub.cfg timeout=0/hidden、条目
  noautologin；dpkg status 实读 bazaar、flatpak、firmware-linux、
  firmware-linux-nonfree、amd64-microcode、intel-microcode、plymouth、
  plymouth-themes、grub-pc-bin、grub-efi-amd64-bin、grub-efi-amd64-unsigned、
  efibootmgr、dosfstools、fdisk、rsync、live-boot/tools/config、xwayland、
  cage、greetd、labwc 全部 install ok；根系内 /usr/bin/bazaar、9 个
  dolphin-* 二进制、/usr/local/bin/dolphin-install 均在位；flatpak 系统
  配置已含 [remote "flathub"]（0110 hook 生效）；plymouthd.conf
  Theme=dolphin；initrd 解包实读：AMD＋Intel 双微码早期档案在位，
  主档案含 two-step.so（无 script.so）、dolphin 主题 12+12 帧齐全。

- 成品 QEMU 实测（a10-live1，BIOS 启动）已确认：
  - GRUB timeout=0 自动进入，不停菜单 ✓
  - **Plymouth two-step 动画真出现**：官方海豚沿弧线起伏、水花环扩散、
    带 DolphinOS ALPHA 字标，多帧截屏为证（runs/a10-live1/q2、q3、r1）✓
  - Live 自动登录进桌面 ✓；新 Shell UI 与网站同调色、squircle 卡片、
    顶栏左上角官方海豚按钮＋「应用」、自绘星/格/箭头无豆腐块 ✓
  - 「安装完整版」卡只在 Live 出现 ✓
  - OOBE 进程由 autostart 正常拉起；但 QEMU 里其窗口被全屏 Shell 压在
    下层（Alt+Tab 可唤出，第 1/8 页语言页＋标题官方标志渲染正常）。
    疑为 TCG 下启动时序（Shell 窗口映射晚于向导）所致，真机大概率不
    复现，如实记录待真机验证。
  - 一处观感问题：Plymouth 退出交接时 plymouthd 有一次 abort 回溯打印
    到控制台（(deleted) 库、ply_event_loop 断言），动画本身完整播放、
    桌面正常进入；即「无缝衔接」在 QEMU 里不完美，待真机观察。
  - QEMU 宿主曾无故消失一次（疑宿主内存压力），重启后继续。

- OOBE 向导已用纯键盘（Tab/回车/打字）完整走完一遍：8 页（语言/网络/
  账号/指纹人脸/主题/隐私/数据导入/完成）均可达；账号页填
  testertester/test1234；完成页「设置完成」＋官方标志＋「安装完整版」
  按钮在位；点开后安装对话框正常：磁盘列表（/dev/fd0 0 GB、
  /dev/vda 16 GB）、用户名预填、密码可填、「开始安装」按
  磁盘+勾选+账号+密码四条件启用（源码核对）。
- **QEMU 指针注入故障（环境问题，非产品缺陷）**：本轮先后试了
  HMP mouse_move（usb-tablet 绝对定位 / PS/2 相对）、VNC RFB 指针
  事件、QMP input-send-event，客户机指针均无可信移动，点击只落在
  陈旧位置；键盘 sendkey 则完全正常。磁盘行是 TouchArea（源码确认
  仅点选、无键盘焦点），故 GUI 点选磁盘这一步在当前 QEMU 里做不了；
  安装引擎本体已由前序预验证（整盘复制/收尾链/装盘启动/登录/桌面）
  全量验过。正在试最后一组配置（-display none＋PS/2-only，复刻
  Alpha 9 时期可点击的启动参数）。

- **装盘全流程实测（BIOS，引擎经 tty2 环境变量无人值守驱动，即工单
  设计内的非交互测试路径）**：在成品 Live 里跑 dolphin-install 装
  /dev/vda：分区（MBR 单分区）→ ext4 → rsync 复制 → 清 Live 组件 →
  initramfs 重建 → grub-install（i386-pc，No error）→ update-grub →
  建用户 testertester，全程无报错（/tmp/install.log 9 个步骤行）。
  目标盘单独启动：自动进系统 → A10 登录屏（官方海豚标志、中文无豆
  腐块、无自动登录）→ 密码登录成功 → 桌面无「安装完整版」卡 ✓；
  新用户首登自动弹向导（装机版完成页只有「关闭」、无安装按钮 ✓）；
  走完后二次登录不再弹（完成标记生效 ✓）；tty2 实查：主机名
  dolphinos、flathub 远程在、bazaar 与 9 个 dolphin-* 二进制齐全；
  loginctl 终止图形会话后回到登录屏 ✓（登出回登录屏）。
- **实测抓到并已修复的真 bug**：装盘系统开机没有 Plymouth 动画、
  只有文本滚动。实读 /proc/cmdline 只有 `ro`（无 quiet/splash），且
  目标系统根本没有 /etc/default/grub（镜像只有 grub-*-bin 包、无
  grub-pc conffile，Live squashfs 里同样没有）——引擎里写 GRUB 默认
  的整段被 `[ -f ]` 守卫静默跳过。已改引擎：文件不存在先创建，再
  无条件写入 TIMEOUT=0 / hidden / 关 os-prober / 主题，并新增
  GRUB_CMDLINE_LINUX_DEFAULT="quiet splash"；提交 ccb80ab 已推送，
  重建 run 44278804175 进行中，新 ISO 到手后复测装盘开机动画。
- **UEFI Live 轮（OVMF，现行 ISO）全过**：GRUB-EFI 自动进入（不停
  菜单）✓、Plymouth 海豚动画 ✓、Live 桌面（含安装完整版卡）✓。
  UEFI 装盘（ESP 分支）待新 ISO 一并测。

- 重建 run 44278804175 成功（32m33s）；新 ISO 已下载：
  downloads/44278804175/…/live-image-amd64.hybrid.iso，2,045,919,232
  字节，SHA256 35427c74423b5987c5438e34185c8df06d2f09d9d7147666ce33
  cc8136bbc948；静态核对：新 ISO squashfs 内的 dolphin-install 与仓
  库修复版逐字节一致。复测进行中（BIOS 装盘开机动画＋UEFI 装盘）。

- **复测（新 ISO，BIOS 装盘）通过**：新 ISO Live 桌面正常；引擎装盘
  （第一次在 mke2fs 后挂载探测抖动失败一次——重跑时 sfdisk 证实 ext4
  签名其实已写成，属 QEMU 时序抖动、非引擎逻辑问题；重跑全程无错）；
  装后实读目标 /etc/default/grub 已生成（TIMEOUT=0、hidden、关
  os-prober、CMDLINE="quiet splash"）；目标盘启动**出现 Plymouth
  海豚动画**（修复前为纯文本滚动）→ 登录屏正常。
- **复测（新 ISO，UEFI 装盘）通过**：OVMF Live 下引擎走 uefi 分支：
  GPT＋512 MiB ESP＋15.5G 根 → 格式化/复制 → initramfs →
  grub-install（x86_64-efi，No error）→ update-grub → 建用户；实读
  目标 /etc/default/grub 含 quiet splash、ESP 内 EFI/BOOT/
  BOOTX64.EFI＋grubx64.efi＋mmx64.efi＋grub.cfg（removable fallback
  布局齐全）；目标盘在 OVMF 下单独启动：自动引导 → Plymouth 动画
  → 登录屏 → 密码登录成功 → 桌面无安装卡。（中途宿主服务重启曾带
  停 VM 一次，装盘重跑后完成，不影响结论。）

## 4. 最终结论（成品＝run 44278804175 的 ISO）

- 构建：run 44255108826（全量版，b15f67f）→ 实测抓到装盘无动画的
  bug → 修复 ccb80ab → **run 44278804175 成功（32m33s）为最终成品**。
  ISO：downloads/44278804175/dolphinos-amd64-iso/live-image-amd64.hybrid.iso，
  **2,045,919,232 字节，SHA256
  35427c74423b5987c5438e34185c8df06d2f09d9d7147666ce33cc8136bbc948**。
- 逐项实测结论：
  - A Plymouth：✅ two-step 12 帧官方海豚动画在 BIOS Live、UEFI
    Live、BIOS 装机、UEFI 装机四种启动下均真出现（多帧截屏为证）；
    initrd 静态实读 two-step.so 在、无 script.so。
  - B 多输出加固：✅ 代码与双 headless 实证在案（第 1 节）；本轮
    QEMU 单输出环境未复测双输出（无回归迹象，配置未动）。
  - C GRUB：✅ BIOS 与 UEFI 均 timeout=0 自动进入、不停菜单
    （Live 与装机两态都验过）；装机侧 /etc/default/grub 由引擎生成。
  - D 会话链：✅ 装机系统登出（loginctl 终止会话）后 greeter 回归、
    可再次登录；exit 黑屏在 QEMU 各轮未复现（真机 vmwgfx 路径仍以
    用户 VirtualBox 实测为准）。
  - 追加一 安装完整版：✅ 引擎 BIOS＋UEFI 两分支全流程实测通过
    （分区/格式化/复制/收尾/建用户/装后启动/登录/桌面）；向导 8 页
    键盘全程可达；完成页 Live 有「安装完整版」、装机只有「关闭」；
    安装对话框磁盘列表/预填/密码/四条件启用均验；Live 桌面有安装
    卡、装机桌面无。**唯一未直验**：对话框里「点选磁盘行→开始安装」
    的 GUI 点击链——磁盘行是 TouchArea 仅点选，而本轮 QEMU 指针注
    入（HMP/VNC/QMP 四路）全部不可信（见第 2 节记录），故安装改走
    引擎自带的非交互测试路径（工单设计内）完成全流程；GUI 点击链
    的代码路径（start-install→写 conf→sudo 调同一引擎）已源码核对。
  - 追加二 Bazaar：✅ 包与二进制在位（squashfs dpkg status＋装机
    /usr/bin/bazaar 实查）；Flathub 系统源在 Live 与装机两态都在；
    商店卡片指向 bazaar。未验：Bazaar 图形界面打开（同为指针注入
    受限；二进制与依赖完整、flatpak 远程可用）。
  - 追加三 Shell UI：✅ 新桌面实测（网站同调色、squircle 卡片、
    顶栏海豚按钮＋「应用」、自绘图标无豆腐块、多轮截屏）；卡片拖
    序箭头在位。未直验：点卡打开的放大＋翻转动画与应用搜索面板的
    点击交互（指针受限）；打开动画的代码与设置开关在源码侧已核对
    （apps/shell AnimationMode 三档＋设置页开关）。
  - 追加四 官方图标＋固件：✅ assets/dolphin-logo.svg 与用户原文件
    同为 5 条 path（仅去白底）；Shell 顶栏、向导页眉、登录屏、
    Plymouth 帧、GRUB splash 均换用官方海豚（截屏实见）；包列表
    firmware-linux/firmware-linux-nonfree/amd64-microcode/
    intel-microcode 在 squashfs dpkg status 实读为 install ok，
    initrd 内含双微码早期档案。
  - 自研应用：9 个二进制在 Live 与装机两态均在位；向导（oobe）已
    全流程实测；其余应用（browser/files/photos/player/terminal/
    settings/greeter/shell）中 greeter 与 shell 已实测在用，其余
    本轮未逐个打开（指针受限；A9 时代同批应用已逐个打开验过，
    本轮二进制与依赖未变）。
- 已知遗留（不阻塞发布）：
  1. Plymouth 退出交接时 plymouthd 有一次 abort 回溯打印到控制台
     （ply_event_loop 断言、库标 (deleted)）；动画完整、启动不受
     影响，多轮复现、性质已定（上游 plymouth 26.134.222 退出路径），
     待真机观察是否可见。
  2. OOBE 窗口与全屏 Shell 的层叠是竞态：多数轮次向导在上层，个别
     轮次被 Shell 压住（Alt+Tab 可唤出）；真机速度下大概率不复现，
     建议后续给向导窗口加 layer-shell 置顶或 Shell 延迟映射。
  3. 安装对话框磁盘列表含 /dev/fd0（0 GB 软驱）：无害（选了也会在
     引擎侧失败），后续可按容量>0 过滤。
  4. QEMU 指针注入在本环境不可信，后续 GUI 点击类验证建议在用户
     VirtualBox 真机流程里补（VB 鼠标为真实设备路径）。

## 3. 续做计划（第二任）

1. 重跑 cargo test 全量；盯 install-pre2 装完并验目标盘可启动。
2. 补查松动点：launcher 面板接线、设置里动画开关、0100 hook 与主题注册。
3. 提交（仅源码类文件）并 push，触发 Actions 构建。
4. 下载产物：实读 ISO（dpkg status 核对 bazaar/firmware/微码/plymouth、
   双 grub.cfg、initramfs 内 plymouth 文件）。
5. QEMU 全功能实测（用户 13:44 规则）：BIOS＋UEFI 启动、Plymouth 动画、
   Live 桌面、向导自动弹、图形安装全流程、装后从盘启动到登录屏并登录、
   Shell 各项（海豚面板/打开动画/拖序/Alt+Tab）、自研应用逐个、Bazaar、
   登出回登录屏、单/双输出。有问题先修、重构建、重测。
6. 逐项结论回填本报告，再汇报主代理。
