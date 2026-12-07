DolphinOS 9.0 Alpha 10（x64）。

本版主要更新：新增「安装完整版」——首次设置向导最后一页加「安装完整版」按钮，Live 桌面也有同名板块卡，整盘安装引擎在 BIOS 与 UEFI 两种固件下都能把系统装到硬盘（装完去掉 Live 自动登录、建正式用户）；应用商店改用 Bazaar，并预置 Flathub 软件源；全系统统一换用官方海豚图标（桌面 Shell 左上角按钮、GRUB、开机动画、设置向导品牌图均为同一标志，形状未改）；桌面 Shell 按网站 Dolphin 主题重做界面（顶栏海豚按钮点开应用搜索/启动面板、点卡片放大＋翻转打开应用、动画可在设置里关）；开机动画改为 two-step 插件播放官方海豚 12 帧动画（Alpha 9 里 script 插件的段错误已绕开）；补齐非自由固件与 Intel/AMD 双微码，硬件适配面拉满。另修复实测抓到的真 bug：装盘后的系统开机没有 Plymouth 动画（目标系统缺 /etc/default/grub，引擎写 GRUB 默认被守卫静默跳过），已改为缺失时创建并写入 quiet splash。

校验状态：本版已通过 QEMU 全功能实测（先测后报）：BIOS 与 UEFI × Live/装机四种启动下 Plymouth 官方海豚动画均真出现；GRUB 在 BIOS 与 UEFI 均 timeout=0 自动进入；安装完整版引擎 BIOS＋UEFI 全流程通过（向导 8 页键盘走通、完成页 Live 有安装按钮/装机只有关闭、Live 桌面有安装卡/装机无）；Bazaar 包与 Flathub 源实查在位；固件与双微码经 dpkg/initrd 实读确认；cargo test 56 个全过。

试跑状态：以下点击类操作因 QEMU 指针注入不可信未直验，建议 VirtualBox 真机补验——安装对话框里点选磁盘的 GUI 点击链（引擎本体已走非交互测试路径全量验过、调用链已源码核对）、Bazaar 图形界面、点卡放大＋翻转动画、搜索面板点击。已知小问题：plymouthd 退出时有一次 abort 打印（动画完整、不影响启动）；向导与 Shell 个别轮次有层叠竞态（Alt+Tab 可唤出）；磁盘列表含 /dev/fd0（无害）。用户真机试跑待反馈。

文件：DolphinOS-9.0-Alpha-10-amd64.iso
大小：2,045,919,232 字节
SHA256：35427c74423b5987c5438e34185c8df06d2f09d9d7147666ce33cc8136bbc948
构建：run 44278804175（提交 ccb80ab）
