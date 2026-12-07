# DolphinOS 9.0 Alpha 11 发布记账报告

- 执行时间：2026-11-19 20:16–20:50（Asia/Shanghai）
- 结论：**部分完成**。Release 页面已上线；ISO 资产与 PC 归档被两个硬限制卡住（见下），
  /os Beta 177 全部备料已就绪但按先例未在文件到位前部署。未硬凑、未跳校验。

## 1. GitHub Release —— ⚠️ 页面已上线，资产无法上传（GitHub 2 GiB 硬限制）

- Release：https://github.com/lukeqiang2000/DolphinOS/releases/tag/alpha-11
  标题「DolphinOS 9.0 Alpha 11」、tag `alpha-11`、已发布（非草稿），
  说明正文已按 Alpha 10 惯例写全（Calamares 安装器＋四项修复＋finalize 清理、
  QEMU 实测结论、未验项、文件/大小/SHA256/构建号）。`gh release view` 核对：
  name/tag/draft=false 均对，assets=0。
- **资产上传失败，根因是硬限制**：本版 ISO 为 2,187,384,832 字节（2.037 GiB），
  超过 GitHub 单个 Release 资产上限 2,147,483,648 字节（2 GiB）约 38 MiB。
  curl 直调 API 实证报错原文：`size must be less than 2147483648`
  （field: size，ReleaseAsset Validation Failed 422）。
  gh 上传同样被 uploads.github.com 以 `stream error: stream ID 7; CANCEL` 掐断
  （与 Alpha 10 两次失败同症；Alpha 10 的 ISO 是 2,045,919,232 字节、在限内，
  最终由 PC 侧传成；本版超限，任何一侧都传不了单文件资产）。
- 可选出路（待用户定）：① ISO 拆两半作两个资产上传（下载后需手动拼接，
  /os 备用直链格式要跟着改）；② 下一构建把 ISO 压回 2 GiB 以内再补传；
  ③ 就此不放 GitHub 资产（Alpha 9 有先例：Release 无资产、主链走本站）。
  本轮未擅自选，Release 页先挂着（正文已注明文件信息）。

## 2. PC 归档 —— ❌ 未完成（传输通道实测全灭，等用户 gopeed 老路）

四条通道全部实测（数字为实测值，不编造）：

| 通道 | 实测 | 结论 |
|---|---|---|
| VM→PC SFTP（ssh.py 代理＋Tailscale） | 约 17 KB/s；调大窗口后约 22 KB/s；4 路并行 6 分钟磁盘零增长 | 2.1 GB 需约 30 小时，不可用 |
| PC→GitHub 直连（gh run download 构建产物） | 约 12 KB/s（20:23 启动，20:30 仅 15 MB） | 不可用，已停并清理 |
| PC 本地代理 10808/10809 转发 GitHub | curl 测速 code=000 不通 | 不可用 |
| VM→GitHub 上传 | 速率本身可观（下载实测 7 MB/s），但资产超 2 GiB 被拒 | 见第 1 节 |

- 唯一走通的老路（Alpha 10 先例＋用户既定口径）：**用户本人用 gopeed
  （128 线程、直连）下载构建产物**，下完后由 Muse 做收尾（解压、SHA256 校验、
  归档到 `D:\webfiles\dolphinos\DolphinOS-9.0-Alpha-11-amd64.iso`、补 VERSIONS.txt、
  部署 /os）。下载目标：GitHub Actions run **44473733696** 的 artifact
  `dolphinos-amd64-iso`（artifact id 14506184524），内含
  `live-image-amd64.hybrid.iso`（2,187,384,832 字节，
  SHA256 `d46af72b4aabfc37c5d552bd2dfc144d1fbc758c00473e1d91223fcf3c834243`，
  本地副本已在 VM 侧逐字核对一致）。
- 清理已做：试传留下的 5,603,328 字节残片 ISO 与测速分片（chunktest0–3、
  chunk100）已全部送回收站（非永久删除），`D:\webfiles\dolphinos\` 目录
  复查恢复为 Alpha 6–10 五个文件原样；一次性计划任务 MuseAlpha11Release
  已删除；PC 侧工作目录 `muse_tools\alpha11-release\` 留有脚本与日志备查。
  全部 SSH 操作经 ssh.py 自动记入 SSH_LOG.txt。

## 3. VERSIONS.txt —— ⏸ 待归档后补（两行已备好）

- 原 VERSIONS.txt 随 `D:\dolphinos` 被用户清理后不可达，回收站原路径实查
  已不存在；现行归档目录 `D:\webfiles\dolphinos\` 内本就没有该文件。
- 待 ISO 归档落盘后，在 `D:\webfiles\dolphinos\VERSIONS.txt` 新建并写入两行
  （Alpha 10 行是上次记账备好但没补上的，一并补齐），内容已备在
  `~/workspace/alpha11-release/VERSIONS-append.txt`，格式照既有口径
  （全名 / run / 提交 / 日期 / 更新点 / 存档路径 / 字节数 / SHA256）。

## 4. /os 页面（v2.2 Beta 177） —— ⏸ 备料全就绪，未部署（等 ISO 到位）

按 Alpha 10 记账的明确提醒「链接等文件到位后再部署」，本轮只备料不动线上
（线上仍为 Beta 176，PID 25928，未受任何影响；未杀进程、未重启）。
底本全部取自 PC 现行文件（2026-11-19 20:2x 实拉），备料在
`~/workspace/alpha11-release/`：

- `os-new/download.html`：标题/徽章/主卡改 Alpha 11，简介换 Calamares＋四项修复，
  kv 换新文件名/2,187,384,832 字节（约 2.04 GiB）/新 SHA256（大写），
  下载双链换 alpha-11（主链 Funnel＋备用 GitHub Release），校验步骤、
  「Alpha 11 说明」三卡（更新内容/校验状态/待真机补验）、旧版名单补 Alpha 10；
  英文词典追加全部新键（旧键保留），繁体词典补「Alpha 11 說明」键。
- `os-new/changelog.html`：Alpha 11 条目整段置顶（7 条更新＋kv＋双链按钮），
  英文词典补新条目全部键，繁体补說明键；Alpha 10 及以下条目原样保留。
- `os-new/index.html`： hero 下载按钮换 Alpha 11 双链中的主链与新文案，
  「Alpha 阶段提醒」换 Alpha 11 版文案，「现行版本」改 Alpha 11
  （2026-11-19，run 44473733696）；英/繁词典均补新键；
  截图说明仍写 Alpha 10（图本身就是 Alpha 10 实拍，未动）。
- `os-new/beta-changelogs.json`：顶部新增 v2.2 Beta 177 条目
  （「/os 页面发布 DolphinOS 9.0 Alpha 11……」中英双语），格式与原文件一致。
- `stamp-new/`（index.html、music.html、music-test.html、server.js）：
  版本戳 2.2.151 → 2.2.152，每文件仅 1 处；server.js 只动 theme.js 注入戳一行，
  未碰 prepareServiceSource 定位标记，`node --check` 通过；
  三页内联脚本均已抽出逐个 `node --check` 通过。
- 部署时照老规矩执行即可：备份到 `app\backups\`（新目录名
  建议 `2026-11-19_XXXXXX_beta177-os-alpha11`）→ SFTP 上传 8 个文件 →
  只杀 9178 的 node 进程等看门狗拉起 → curl 拉 /os 三页核对 Alpha 11 与新链。

## 5. 验收对照

- [x] GitHub Release 页在位：标题/tag/正文核对无误（资产缺失，原因见第 1 节）
- [ ] GitHub 资产大小与 SHA256 —— 资产不存在（2 GiB 硬限制）
- [ ] PC 归档哈希 —— ISO 未落盘（等用户 gopeed 下载构建产物）
- [ ] VERSIONS.txt 已更新 —— 两行已备好，待归档后写入
- [ ] /os 线上可见 Alpha 11 —— 备料就绪，未部署（等归档，避免死链）

## 6. 收尾动作清单（ISO 到位后按序执行）

1. 用户 gopeed 下载 run 44473733696 的 artifact zip 并告知；
2. Muse 解压 → 复制为 `D:\webfiles\dolphinos\DolphinOS-9.0-Alpha-11-amd64.iso`
   → certutil 验 SHA256 须等于 `d46af72b…c834243`；
3. 写 `D:\webfiles\dolphinos\VERSIONS.txt`（VERSIONS-append.txt 两行）；
4. 部署 Beta 177（第 4 节备料）并 curl 核对三页；
5. GitHub 资产按用户定的出路处理（拆分/等下版压小/不放）。
