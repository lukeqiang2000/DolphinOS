# DolphinOS 9.0 Alpha 10 发布记账

记账时间：2026-11-18 晚。成品：构建 run 44278804175（提交链 b15f67f→ccb80ab），
ISO 2,045,919,232 字节，SHA256
35427c74423b5987c5438e34185c8df06d2f09d9d7147666ce33cc8136bbc948。
实测结论见 ALPHA10-REPORT.md（QEMU 全功能实测通过，点击类待真机补验）。
命名口径（2026-11-18 21:15/21:17 用户定案）：全名「DolphinOS 9.0 Alpha 10」，
文件名 DolphinOS-9.0-Alpha-10-amd64.iso，GitHub tag 仍为 alpha-10。

## 1. PC 归档 —— ✅ 已就位（主代理经用户 gopeed 下载件办理）

- 最终归档：`D:\webfiles\dolphinos\DolphinOS-9.0-Alpha-10-amd64.iso`，
  2,045,919,232 字节（2026-11-18 21:42 目录实查在位）。
- 来源：用户用 gopeed 下载构建产物 zip（Downloads\dolphinos-amd64-iso (4).zip）
  后由主代理解压归档；本工人原先的 VM→PC SFTP 直传已按指示停掉，
  其在 webfiles 留下的 0 字节旧名空壳 `DolphinOS-Alpha-10-amd64.iso`
  已于约 21:47 送回收站（单个文件，非文件夹）。
- PC 侧 SHA256 复核：待 certutil 结果回填（本文件末尾附记）。
- `D:\dolphinos\iso\` 旧存档未动（见第 3 节的突发情况）。

## 2. GitHub Release —— ⚠️ 页面已上线，资产上传 VM 侧两次失败，待 PC 侧上传

- Release：https://github.com/lukeqiang2000/DolphinOS/releases/tag/alpha-10
  标题「DolphinOS 9.0 Alpha 10」、tag alpha-10、已发布；说明正文已按
  Alpha 9 惯例写全（更新点、QEMU 实测结论、点击类待补验标注、文件/大小/
  SHA256/构建号），正文首行与文件行已同步为 9.0 全名与新文件名。
- 资产上传两次尝试均失败，失败点相同：
  `Post "https://uploads.github.com/repos/lukeqiang2000/DolphinOS/releases/449989978/assets?...": stream error: stream ID 7; CANCEL; received from peer`
  第一次约 25 分钟（与 PC 归档共用出口），第二次约 28 分钟（出口独享、
  资产直用新名），均为 uploads.github.com 侧掐断单连接长传。与 Alpha 9
  当时的失败同类。结论：VM 出口传 2 GB 级单连接资产过不去，不要再在
  VM 侧重试。
- 待办（唯一可行路）：从用户 PC 侧把
  `D:\webfiles\dolphinos\DolphinOS-9.0-Alpha-10-amd64.iso` 上传到该
  Release（PC 直连 GitHub 无 VM 出口限制；PC 上 gh 是否可用未确认，
  也可用网页端 Release 页上传）。传成后的资产直链即：
  https://github.com/lukeqiang2000/DolphinOS/releases/download/alpha-10/DolphinOS-9.0-Alpha-10-amd64.iso

## 3. VERSIONS.txt —— ⛔ 条目已备好，但原文件当前不可达

- 突发情况：2026-11-18 约 21:36，`D:\dolphinos` 整个目录被移入回收站
  （非本工人所为，本工人已按主代理问询如实回复；按指示未做任何还原）。
  21:5x 实查 `D:\dolphinos` 已不在原位，故其内
  `D:\dolphinos\iso\VERSIONS.txt` 暂时无法按原路径更新。
- 待 VERSIONS.txt 恢复可达（或主代理指定新位置）后，把下面这一行原样
  追加到文件末尾（格式照既有各行：全名 / run / 提交 / 日期 / 更新点 /
  存档路径 / 字节数 / SHA256）：

DolphinOS 9.0 Alpha 10 = run 44278804175 / ccb80ab / 2026-11-18 / 新增安装完整版（向导末页＋桌面卡、整盘安装引擎 BIOS/UEFI 双分支）、应用商店改 Bazaar 并预置 Flathub、全系统换官方海豚图标、Shell 按网站重做（海豚按钮启动面板、点卡放大翻转）、开机动画换 two-step 12 帧官方海豚、补固件与双微码、修装盘无开机动画 / D盘存档 D:\webfiles\dolphinos\DolphinOS-9.0-Alpha-10-amd64.iso / 2045919232 bytes / SHA256 35427c74423b5987c5438e34185c8df06d2f09d9d7147666ce33cc8136bbc948

## 4. /os 网站更新备料 —— 待主代理部署（本次只备料，未动线上）

底本为 PC 现行 `app\os\download.html`（17,385 字节）与
`app\os\changelog.html`（18,675 字节），2026-11-18 晚拉回复核。
注意前置条件：download 页的 GitHub 备用链要等第 2 节资产上传成功后
才有效，部署时机请排在资产到位之后（或明知备链暂 404 先上主链）。

### 4.1 download.html 改法（Alpha 9 → DolphinOS 9.0 Alpha 10）

1. `<title>下载 DolphinOS - Alpha 9</title>` → `下载 DolphinOS 9.0 Alpha 10`。
2. i18n 字典两处（en/zh-TW）的 `'Alpha 9 说明'` 键改为新节标题
   `'DolphinOS 9.0 Alpha 10 说明'`（译文对应 About / 說明）。
3. 徽章 `当前版本 · Alpha 9` → `当前版本 · DolphinOS 9.0 Alpha 10`。
4. 主卡标题 `DolphinOS Alpha 9（x64）` → `DolphinOS 9.0 Alpha 10（x64）`。
5. 主卡简介段替换为：
   「2026-11-18 发布 · 构建 run 44278804175 · 本版变化：新增『安装完整版』——向导最后一页与 Live 桌面都有入口，整盘安装引擎在 BIOS 与 UEFI 下都能把系统装到硬盘；应用商店改用 Bazaar 并预置 Flathub；全系统统一换用官方海豚图标；桌面 Shell 按网站重做（顶栏海豚按钮点开应用搜索/启动面板、点卡片放大＋翻转打开应用）；开机动画改 two-step 插件播放官方海豚 12 帧；补齐非自由固件与 Intel/AMD 双微码；另修复装盘系统开机无 Plymouth 动画。本版已通过 QEMU 全功能实测（BIOS/UEFI × Live/装机），点击类操作待 VirtualBox 真机补验，见下方『DolphinOS 9.0 Alpha 10 说明』。」
6. kv 表：文件 `DolphinOS-9.0-Alpha-10-amd64.iso`；大小
   `2,045,919,232 字节（约 1.91 GiB）`；SHA256（页面惯例大写）
   `35427C74423B5987C5438E34185C8DF06D2F09D9D7147666CE33CC8136BBC948`；
   「适用」「Live 登录」两行不变。
7. 按钮：主链 `https://luke.clouded-geological.ts.net/files/dolphinos/DolphinOS-9.0-Alpha-10-amd64.iso`，
   文案「下载 DolphinOS 9.0 Alpha 10（约 1.91 GiB）」；备链
   `https://github.com/lukeqiang2000/DolphinOS/releases/download/alpha-10/DolphinOS-9.0-Alpha-10-amd64.iso`，
   文案「备用下载 · GitHub Release」。
8. 主链说明段里的「约 1.80 GiB」两处 → 「约 1.91 GiB」。
9. 「下载后先校验」步骤：大小改 2,045,919,232 字节；命令里的文件名
   改 `DolphinOS-9.0-Alpha-10-amd64.iso`。
10. 「Alpha 9 说明」整节换成「DolphinOS 9.0 Alpha 10 说明」，三张卡：
    - 本版更新了什么：安装完整版（向导末页按钮＋桌面卡、整盘安装引擎
      BIOS/UEFI 双分支，装完去自动登录、建正式用户）；应用商店改
      Bazaar＋预置 Flathub；全系统官方海豚图标（Shell 顶栏、GRUB、
      开机动画、向导品牌图，形状未改）；Shell 按网站 Dolphin 主题
      重做（海豚按钮启动面板、点卡放大＋翻转、动画可关）；开机动画
      two-step 12 帧；固件与双微码补齐；修装盘无开机动画。
    - 校验状态：已通过 QEMU 全功能实测：BIOS/UEFI × Live/装机四种
      启动 Plymouth 动画均出现；GRUB 双固件 timeout=0 自动进入；
      安装引擎双分支全流程通过（向导 8 页键盘走通、完成页 Live 有
      安装按钮/装机只有关闭、Live 桌面有安装卡/装机无）；Bazaar 包
      与 Flathub 源实查在位；固件/双微码 dpkg 与 initrd 实读确认；
      cargo test 56 个全过。
    - 待真机补验：QEMU 指针注入不可信，以下点击类未直验，建议
      VirtualBox 按既有口径（VMSVGA、显存 128MB、关 3D 加速）补验：
      安装对话框点选磁盘的 GUI 点击链（引擎本体已走非交互路径全量
      验过）、Bazaar 图形界面、点卡放大＋翻转动画、搜索面板点击。
      已知小问题：plymouthd 退出时一次 abort 打印（动画完整、不影响
      启动）；磁盘列表含 /dev/fd0（无害）。
11. 「旧版本保留」note：名单补上 Alpha 9（Alpha 9、Alpha 8、Alpha 7
    与 Alpha 6）；并注意旧版条目里的文件名/链接已随 9.0 改名变化，
    见 4.3 的提醒。

### 4.2 changelog.html 改法

在页内注释标明的追加位置（Alpha 9 条目上方）整段新增：

- entry-head：`DolphinOS 9.0 Alpha 10` ＋ `2026-11-18 发布 · x64`
- changes：
  1. 新增「安装完整版」：首次设置向导最后一页和 Live 桌面都有入口，整盘安装引擎支持 BIOS 与 UEFI，装完去掉 Live 自动登录并建正式用户。
  2. 应用商店改用 Bazaar 并预置 Flathub 源；全系统统一换用官方海豚图标（Shell 顶栏按钮、GRUB、开机动画、向导品牌图，形状未改）。
  3. 桌面 Shell 按网站 Dolphin 主题重做界面：顶栏海豚按钮点开应用搜索/启动面板，点卡片放大＋翻转打开应用（动画可在设置里关）；开机动画改 two-step 插件播放官方海豚 12 帧；补齐非自由固件与 Intel/AMD 双微码。
  4. 修复装盘后的系统开机没有 Plymouth 动画（目标系统缺 /etc/default/grub 时引擎静默跳过写入）。
  5. 状态：已通过 QEMU 全功能实测（BIOS/UEFI × Live/装机四种启动、安装双分支全流程、向导 8 页）；安装对话框点选磁盘、Bazaar 界面、点卡动画、搜索面板点击等待 VirtualBox 真机补验；用户真机试跑待反馈。
- kv：文件 `DolphinOS-9.0-Alpha-10-amd64.iso`；大小 `2,045,919,232 字节（约 1.91 GiB）`；SHA256 大写同 4.1 第 6 点。
- 按钮：主链同 4.1 第 7 点，文案「下载 DolphinOS 9.0 Alpha 10（约 1.91 GiB）」；备链同上，文案「备用下载 · GitHub」。

### 4.3 部署时连带提醒（不属本版备料，防漏）

- changelog 里 Alpha 9/8/7/6 旧条目的文件名与双链仍是旧名
  （DolphinOS-Alpha-N-amd64.iso），而 webfiles 与 GitHub 资产已统一
  改 9.0 名，旧条目链接需随改名口径一并更新，否则旧版下载 404。
- download.html 的 i18n 字典里还有共享的节标题键，改名时勿误伤
  「Alpha 9 说明」以外条目。

## 附记

- PC 归档 SHA256 复核结果：见本文件同目录的后续补充行（certutil 实测）。
