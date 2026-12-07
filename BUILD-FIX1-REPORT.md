# DolphinOS 首轮 ISO 构建失败修复报告（BUILD-FIX1）

- 时间：2026-11-16 22:47–22:50（Asia/Shanghai）
- 失败轮次：run 43878545487（2026-11-16 21:54 失败，xorriso 退出码 32）
- 修复提交：c4045f0（已推送 main）
- 新一轮构建：run 43889894080，确认已进入 in_progress（结果待跟进）

## 根因

不是包缺失，也不是 live-build 的 EFI 功能坏了，而是 **build.sh 里 `lb config` 的 `--bootloaders` 参数写法错误，导致 grub-efi 被静默丢弃**：

1. live-build（sid 版 1:20250814）的 `lb config` 对 `--bootloaders` 只取一个参数值（源码 `config` 脚本：`LB_BOOTLOADERS="${2}"; shift 2`，帮助里也写作单个 `"BOOTLOADERS"` 列表参数）。
2. build.sh 原来写的是 `--bootloaders grub-pc grub-efi`（两个词），于是 `LB_BOOTLOADERS` 只拿到 `grub-pc`，第二个词 `grub-efi` 成了无人处理的位置参数，被静默忽略，lb config 不报错。
3. 随后 `Prepare_config()` 按 LB_BOOTLOADERS 拆分 BIOS/EFI 选择时先 `unset LB_BOOTLOADER_EFI`，列表里又没有 grub-efi，于是生成的 `config/binary` 里 `LB_BOOTLOADER_EFI=""`。
4. 构建时 `lb binary_grub-efi` 第一行守卫就是 `LB_BOOTLOADER_EFI != "grub-efi" 则 exit 0`，所以它全程静默跳过——失败日志里该阶段一行输出都没有，`binary/boot/grub/efi.img`（El Torito EFI 引导镜像）从未生成。
5. 但 `lb binary_iso` 对 iso-hybrid＋grub-pc 无条件给 xorriso 加 `-efi-boot-part --efi-boot-image`（要求把 El Torito EFI 镜像暴露为 GPT 分区），而 EFI 条目又不存在，最终 libisofs 报 `No newly added El Torito EFI boot image found for exposure as GPT partition`，xorriso 退出 32。

### 本地实证（非猜测）

从 deb.debian.org 拉取与 CI 相同版本的 live-build 20250814 的 .deb，解包读源码确认上述逻辑后，又在本 VM 用该版本实际跑了两次 `lb config` 对照（同一套参数、仅 --bootloaders 写法不同）：

| 写法 | 生成的 config/binary |
|---|---|
| 旧：`--bootloaders grub-pc grub-efi` | `LB_BOOTLOADER_BIOS="grub-pc"`、`LB_BOOTLOADER_EFI=""`、`LB_BOOTLOADERS="grub-pc"` |
| 新：`--bootloaders "grub-pc,grub-efi"` | `LB_BOOTLOADER_BIOS="grub-pc"`、`LB_BOOTLOADER_EFI="grub-efi"`、`LB_BOOTLOADERS="grub-pc grub-efi"` |

旧写法精确复现了失败轮次的行为（grub-pc 阶段正常跑、grub-efi 阶段静默跳过）。

另外排除了其他常见嫌疑：包列表无需补包——`binary_grub-efi` 会按 `Check_package` 机制把 grub-efi-amd64-bin、grub-common、mtools、dosfstools 等临时装进 chroot 使用（与 binary_grub-pc 的行为一致），Secure Boot 默认 auto 为尽力而为、缺 signed 包只警告不失败。

## 改动（仅 image/build.sh，1 个文件）

1. lb config 参数行（原第 23 行，现第 26 行）：
   - 改前：`--bootloaders grub-pc grub-efi \`
   - 改后：`--bootloaders "grub-pc,grub-efi" \`
2. 其上方注释同步更新：把参数示例改成逗号分隔的单参数写法，并注明「写成两个词时第二个词会被静默丢弃、EFI 变空、xorriso 报 El Torito EFI 错误」以防以后被改回去。

`image/config/` 下文件未改；apps/ 未改（故未跑 cargo test）；build.sh 已过 `sh -n` 语法检查。

## 新一轮构建

- 提交：c4045f0「修复 ISO 构建缺失 EFI 引导镜像：--bootloaders 改为单个逗号分隔参数，避免 grub-efi 被 lb config 静默丢弃」，已 push origin main。
- 新 run：**43889894080**，2026-11-16 22:49（CST）触发，写报告时状态 in_progress。
- 预期本轮 `lb binary_grub-efi` 会真正执行并生成 efi.img，xorriso 不再报 El Torito EFI 错误；构建结果由父级继续跟进。
