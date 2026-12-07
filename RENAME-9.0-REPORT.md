# DolphinOS 存量 ISO 统一 9.0 改名报告（2026-11-18 晚）

用户 2026-11-18 21:17 点选定案：全部存量 ISO 统一按 9.0 改名。本报告覆盖 Alpha 6/7/8/9；Alpha 10 由记账工人负责，本次未动其文件与上传（其归档已由该工人以 `DolphinOS-9.0-Alpha-10-amd64.iso` 落盘 webfiles，见文末备注）。

## 一、PC `D:\webfiles\dolphinos\`（对外下载目录）— 完成并验证

| 旧名 | 新名 | 大小（字节） | SHA256（改名前＝改名后） |
|---|---|---|---|
| DolphinOS-Alpha-6-amd64.iso | DolphinOS-9.0-Alpha-6-amd64.iso | 2,183,731,200 | 08075a0daa4d3d4ed8385875008b89da60423fea48f904f2db341b99fc501cf9 ✓ |
| DolphinOS-Alpha-7-amd64.iso | DolphinOS-9.0-Alpha-7-amd64.iso | 1,853,083,648 | e8ca3d08b280f4467012526e1e671cb2f9af7029b651c4929b4416416114c135 ✓ |
| DolphinOS-Alpha-8-amd64.iso | DolphinOS-9.0-Alpha-8-amd64.iso | 1,918,316,544 | d26385cf16be385ff46e24c0e3750c3cdc48fa9b58299aea13b4509511387f7f ✓ |
| DolphinOS-Alpha-9-amd64.iso | DolphinOS-9.0-Alpha-9-amd64.iso | 1,928,970,240 | af8daa2afe320919ea65e449ae0047e6c79b3f9a36a40ee465fb28a6bd391b43 ✓ |

改名前后均逐个 certutil 实算 SHA256，与官方版本记录逐字一致；只改名、内容未动。

## 二、PC `D:\dolphinos\iso\`（存档目录）— 改名完成并验证，但整夹随后被他人移入回收站（重要）

四个 ISO 已就地改名（旧名 → 新名同上表），改名前 SHA256 四个全对，改名后目录清单核对新名与大小无误；更新后的 VERSIONS.txt（1,489 字节）也在其中。

**但 2026-11-18 21:36:14（CST），整个 `D:\dolphinos` 文件夹（11,948,915,173 字节）被移入 D 盘回收站**（回收站元数据 `$IJJN8GO` 实证，删除时间与原路径无误）。这不是本工人所为：同一时段（21:32–21:42）还有一轮成批清理把 `D:\recovery_out\client_minecraft`（9.28GB，21:39）、`D:\recovery_out\mcserver2`（4.58GB，21:36）、`D:\world-rescue-20261117`（478MB，21:41）、`D:\webfiles\dolphinos\live-image-amd64.hybrid.iso`（Alpha 10 中间副本，21:42，其后已由记账工人重拷回位）等一并移入回收站，像是另一路在做磁盘清理。**是谁干的需主代理核对**（疑似并行清理类工人；本工人未获授权恢复，已保持原状未动）。

现状核查：改名成果完好保存在回收站 `D:\$Recycle.Bin\S-1-5-21-1111575023-1807164487-1679566741-1001\$RJJN8GO\iso\` 内，四个新名 ISO 与更新后的 VERSIONS.txt 都在，四个 ISO 已在回收站路径下逐个重算 SHA256，与官方版本逐字一致（6: 08075a0d…f501cf9；7: e8ca3d08…114c135；8: d26385cf…8fa9b582；9: af8daa2a…391b43）。**可从回收站一键还原即恢复原位**，是否还原请主代理/用户定夺（注意别和那路清理的意图冲突）。

## 三、GitHub Release（仓库 lukeqiang2000/DolphinOS）— 完成并验证

| Release | 标题 | tag（未改） | 资产 |
|---|---|---|---|
| Alpha 7（id 449234857） | DolphinOS Alpha 7 → **DolphinOS 9.0 Alpha 7** | alpha-7 | DolphinOS-Alpha-7-amd64.iso → **DolphinOS-9.0-Alpha-7-amd64.iso**（REST API 改名成功，大小 1,853,083,648 不变） |
| Alpha 8（id 449329985） | DolphinOS Alpha 8 → **DolphinOS 9.0 Alpha 8** | alpha-8 | DolphinOS-Alpha-8-amd64.iso → **DolphinOS-9.0-Alpha-8-amd64.iso**（API 改名成功，大小 1,918,316,544 不变） |
| Alpha 9（id 449391241，草稿） | DolphinOS Alpha 9 → **DolphinOS 9.0 Alpha 9** | alpha-9（草稿态 API 显示 untagged-*，发布时生效） | 无资产（仍是待补传状态，本次未动） |
| Alpha 6 | **无 GitHub Release**（只有 PC 存档与 /os 链接），无可改 | — | — |
| Alpha 10（id 449989978） | 已是「DolphinOS 9.0 Alpha 10」，按要求未动 | alpha-10 | 未动 |

改后已用 API 回读全部 Release 复核：标题、tag、资产名均为新规。

## 四、VERSIONS.txt — 完成并验证（现随存档夹在回收站内）

位置 `D:\dolphinos\iso\VERSIONS.txt`（webfiles 目录没有该文件）。共 5 处存档路径文件名（Alpha 7 有两条重复条目各一处）已同步改：

- `D:\dolphinos\iso\DolphinOS-Alpha-6-amd64.iso` → `DolphinOS-9.0-Alpha-6-amd64.iso`
- `D:\dolphinos\iso\DolphinOS-Alpha-7-amd64.iso` → `DolphinOS-9.0-Alpha-7-amd64.iso`（×2 处）
- `D:\dolphinos\iso\DolphinOS-Alpha-8-amd64.iso` → `DolphinOS-9.0-Alpha-8-amd64.iso`
- `D:\dolphinos\iso\DolphinOS-Alpha-9-amd64.iso` → `DolphinOS-9.0-Alpha-9-amd64.iso`

条目本身用「Alpha N =」记法、没有「DolphinOS Alpha N」全名标题，故无标题可同步。改后 1,489 字节，SFTP 回读与改稿逐字一致、新名 5 处/旧名 0 处。该文件现随 `D:\dolphinos` 整夹在回收站内（见第二节），还原后即生效；Alpha 10 条目仍待记账工人补（补时请基于还原后的现行文件追加，勿覆盖本次改名）。

## 五、/os 网站链接影响清单（本次未部署修改，供 /os 备料同步）

现行线上页面在 PC `app\os\`，以下引用仍是旧名，webfiles 改名后 Funnel 主链即刻失效、GitHub 备链在资产改名后同步失效，/os 备料/部署时须逐处把 `DolphinOS-Alpha-N-amd64.iso` 换成 `DolphinOS-9.0-Alpha-N-amd64.iso`（标题文案如「DolphinOS Alpha 9」按新规写作「DolphinOS 9.0 Alpha 9」由备料时一并定）：

- `app\os\index.html` 第 205 行：Funnel 主链 Alpha 9（首页「下载最新版」按钮）。
- `app\os\download.html` 第 196 行（文件名展示）、203 行（Funnel 主链 Alpha 9）、204 行（GitHub 备链 alpha-9）、213 行（校验命令示例里的文件名）。
- `app\os\changelog.html`：Alpha 9 第 199/204/205 行、Alpha 8 第 217/222/223 行、Alpha 7 第 235/240/241 行、Alpha 6 第 252/257 行（每档各含文件名展示＋Funnel 主链，7/8/9 档另含 GitHub 备链；Alpha 9 的 GitHub 备链指向尚不存在的资产，属既有状态）。
- VM 本地草稿源 `~/workspace/dolphinos/os-site/os/` 里 index/download/changelog 三页仍停在 Alpha 6 旧文案与旧名链接，备料时以 PC 现行为准、勿用草稿覆盖。
- 另注意：/os 的 Alpha 10 条目与下载链由记账工人备料中，文件名应直接用 `DolphinOS-9.0-Alpha-10-amd64.iso`（其 webfiles 归档已是此名）。

在 /os 更新部署前，网站上 Alpha 6–9 的下载按钮会 404（文件已改名）；如需过渡，可由主代理决定是否先行小修 /os 链接或等备料一并部署。

## 六、操作留痕与备注

- PC 侧全部 SSH 操作经 ssh.py 自动记入 `Desktop\files\muse_tools\SSH_LOG.txt`，另补了一行英文摘要（含 SFTP 更新 VERSIONS.txt 一事）。
- 验证插曲：改名后首轮并行哈希验证撞上当时正进行的大规模删除/拷贝，SSH 通道两次读超时；其后改为逐个串行验证全部通过。期间误判过一次「D 盘掉线」，实为文件夹被移入回收站所致，已查清（见第二节）。
- 未碰 webserve、Minecraft 进程；未动 Alpha 10 的任何文件（webfiles 里其 0 字节占位是记账工人在途状态，现已被其换成正式文件 `DolphinOS-9.0-Alpha-10-amd64.iso`，2,045,919,232 字节）。
