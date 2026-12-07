# 「安装前请注意·整盘清空」警告落点落实记录（2026-12-06）

站长决定（在「欢迎页文案 / 分区步骤提示 / 两处都放」中点选）：
**放分区步骤的提示里。** 本文件记录核查结论与实际改动。
只改构建树，未提交、未推送、未重打 ISO。

## 先说结论（如实）

Calamares 3.4.3 的分区模块**没有**可放自定义文案的配置位：
不存在「分区页警告文案」这类键。因此 slide3 的原话（「目标磁盘
会被整盘清空、数据不可恢复」）无法以配置方式原样放进分区页；
要原样放只能改上游模块代码或其内嵌翻译资源，那不属于
「Calamares 自带机制/配置项」，本轮没有那样做，也没有把警告
挪去欢迎页。

分区步骤内实际存在的警告面是模块**自带**的，本方案即落在它
上面（见下「落点」）。

## 核查证据（对正式版 ISO 内的真二进制做的审计）

对象：Alpha 12 正式 ISO（downloads/47444460339）内
`usr/lib/x86_64-linux-gnu/calamares/modules/partition/libcalamares_viewmodule_partition.so`
（Calamares 3.4.3），strings 全量枚举；审计后临时解包已删除，
可按同路径复现。

1. 分区模块从 partition.conf 读的键已逐个枚举，全是功能键：
   defaultFileSystemType、availableFileSystemTypes、luksGeneration、
   luksFileSystemType、userSwapChoices、ensureSuspendToDisk、
   neverCreateSwap、requiredStorage、initialPartitioningChoice、
   initialSwapChoice、allowZfsEncryption、allowManualPartitioning、
   preCheckEncryption、requiredPartitionTableType、essentialMounts、
   armInstall、efiSystemPartition（mountPoint/Size/Name 等子键）、
   swapPartitionName、drawNestedPartitions、alwaysShowPartitionLabels、
   defaultPartitionTableType、createHybridBootloaderLayout、
   partitionLayout、lvm.enable。唯一与「提示」沾边的是布尔键
   showNotEncryptedBootMessage——只是开关模块自带的「/boot 未
   加密」提示，文案写死、内容也不是整盘清空。
2. 模块未使用 libcalamares 的 TranslatableConfiguration 机制
   （二进制中相关符号为 0），不存在可翻译的配置文案键。
3. branding 的 strings 键集已对 ISO 内 Branding.h 枚举核过：
   只有 productName/version 等产品名与 supportUrl 等链接；
   images 的 productBanner 只出现在欢迎页。branding 层没有
   分区步骤的文案面。
4. 模块的界面翻译在 Debian 包里是内嵌 Qt 资源，ISO 文件系统
   里没有可从配置层扩展的分区模块 .qm 目录。
5. 分区页自带的擦除警告（二进制内写死的界面文案，ChoicePage）：
   「Erase disk」选项下即有一行说明——"This will **delete**
   （标红）all data currently present on the selected storage
   device."；手动分区页另有 "Creating a new partition table
   will delete all existing data on the disk." 与二次确认框。
   摘要页在执行前还会列出「Erase disk … and install
   DolphinOS」的操作清单（REPORT.md 问题 4 已提过这道网）。

## 落点（分区步骤内，Calamares 自带机制所能做到的最接近处）

分区选择页「Erase disk」选项自带的整盘擦除警告，就是这条
警告在分区步骤内的呈现面。本构建树的 partition.conf 本就
设了 `initialPartitioningChoice: erase`：用户一进分区页，
默认选中的就是带这行标红警告的擦除选项，警告随该选项在
分区步骤内呈现；用户改选其他方式时，该选项连同警告仍在
同一页上。要点覆盖情况：整盘清空＝自带文案的「delete all
data currently present on the selected storage device」；
「不可恢复」上游文案未明说，这是与 slide3 原话唯一的实质
差距，特此标明。与站长原话的差距仅此措辞一层，呈现位置
（分区步骤内、擦除选项处）与时机（做选择时、执行前）都
符合决定。

## 实际改动（构建树，均为注释/文档，功能键零改动）

1. `image/config/includes.chroot/etc/calamares/modules/partition.conf`
   - 文件头新增说明块：记录站长决定、本次键审计结论、自带
     警告的落点与「不要改 initialPartitioningChoice」的缘由。
   - `initialPartitioningChoice: erase` 上方加一行短注，点明
     它就是警告落点。
2. `image/config/includes.chroot/etc/calamares/branding/dolphin/branding.desc`
   - slide3 注明后补一句：警告落点已定在分区步骤、由分区
     模块自带擦除警告呈现，并指向 partition.conf 文件头与
     本文件。

## 验证（如实分级）

- 静态：两个改后文件均通过 YAML 解析；git diff 核过，
  partition.conf 非注释行零改动，`initialPartitioningChoice`
  仍为 erase。
- 机制层：落点所依赖的自带警告文案与 erase 预选行为均有
  ISO 内二进制 strings 与现行配置双证据。
- 待下一版 ISO 构建后真机确认：QEMU 里走一遍安装向导，
  在分区页确认 erase 预选状态下自带警告的实际呈现（含所选
  界面语言下的译文样子——译文在模块内嵌资源里，本轮无法
  离屏渲染这一层）。
