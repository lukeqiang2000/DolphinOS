# DolphinOS GitHub Actions 构建设置报告

日期：2026-11-16 21:2x（CST）。任务：按用户 2026-11-16 21:24 点选定案，用 GitHub Actions 构建 DolphinOS ISO 镜像。

## 一、现状检查结果

- 工作目录 `~/workspace/dolphinos/` 第一阶段骨架完整：`image/build.sh`、`image/config/`（包列表、greetd 配置、labwc 会话文件、chroot hook）、`apps/` Cargo workspace（dolphin-shape + dolphin-shell）、`docs/SPEC.md`、`STAGE1-REPORT.md` 均在位，与第一阶段报告一致。
- 检查时该目录还不是 git 仓库、无远程（本轮已初始化，见第三节）。
- GitHub 登录账号：lukeqiang2000。当前令牌 scopes：`gist`、`read:org`、`repo`——**没有 `workflow`**（与此前 PCL_ReRust 工作流推不上去是同一个缺口）。

## 二、工作流文件（已写好，在本地提交里）

文件：`.github/workflows/build-iso.yml`（已通过 YAML 语法校验）。

- 触发：`workflow_dispatch` 手动触发；以及 push 到 main 且改动 `image/**`、`apps/**` 或工作流本身时。
- 运行环境：`ubuntu-24.04`，整单超时 180 分钟。
- 步骤：checkout → 安装构建依赖（live-build、debootstrap、debian-archive-keyring、squashfs-tools、xorriso、grub 相关，以及 Slint 构建要的 fontconfig/xkbcommon 等系统库）→ 装 Rust 工具链（dtolnay/rust-toolchain@stable）→ `cargo test -p dolphin-shape` → `cargo build -p dolphin-shell` → 构建 ISO → 用 actions/upload-artifact 上传 `image/*.iso`，保留期 7 天。
- 另新增 `.gitignore`：排除 `apps/target/`（本地约 3.1 GB 构建产物）与 ISO/live-build 中间产物，避免误提交进仓库。

### 对构建脚本的适配说明（最小适配，未改已定规格）

- `image/build.sh` 本身**一字未改**：sid、amd64 先行、labwc 默认会话、GRUB 2 等已定规格全部保留。
- 适配放在工作流层：ubuntu-24.04 自带的 live-build 是 3.0~a57 老分支，参数名与 Debian 版不同（脚本用的 `--bootloaders` 复数在老版里是 `--bootloader` 单数），直接在宿主机以 sudo 跑 `build.sh` 必然失败。因此工作流按 STAGE1-REPORT 的建议，在 `debian:sid` 特权容器（`docker run --privileged`）里原样执行 `image/build.sh`，容器内装 Debian 版 live-build/debootstrap。宿主机侧也照常安装了 live-build/debootstrap 依赖，保持工具链齐备。

## 三、仓库与推送结果

- 已用 gh 在 lukeqiang2000 名下新建**公开**仓库：https://github.com/lukeqiang2000/DolphinOS
- 本地已 `git init`（main 分支）、关联远程 origin，并完成首个提交 `f929211`（31 个文件，含工作流与 .gitignore；apps/target 已确认未被跟踪）。
- **推送被 GitHub 拒绝，首轮构建未能触发。** 拒绝原文：

  > refusing to allow an OAuth App to create or update workflow `.github/workflows/build-iso.yml` without `workflow` scope

- 结果：远程仓库目前是空仓（isEmpty），本地提交完好保留，未丢失任何东西；按任务要求未换任何方法绕过。

## 四、阻塞项（需要用户本人操作一次）

当前 gh 令牌缺 `workflow` 权限范围，任何包含 `.github/workflows/` 文件的推送都会被拒（PCL_ReRust 的工作流也是卡在同一处）。解除办法只有用户本人跑一次：

```
gh auth refresh -h github.com -s workflow
```

按提示在浏览器里完成设备码授权即可。补完权限后，后续动作不需要再改任何文件：

1. 在 `~/workspace/dolphinos/` 直接 `git push -u origin main`（本地提交 f929211 现成）；
2. 推送成功后 push 触发会自动起一轮构建，也可再用 `gh workflow run build-iso.yml` 手动触发；
3. 用 `gh run watch` 跟首轮结果，ISO 产物在 run 的 Artifacts 里下载（保留 7 天）。

## 五、下一步建议

1. 用户补完 workflow 权限后，第一时间推送并触发首轮构建，验证两件事：容器内 live-build 能否完整跑通 sid 的 chroot 阶段（本 VM 沙箱卡住的正是这一步，Actions 的特权容器不受此限），以及正式包列表里的包在 sid 是否齐全（labwc、greetd 等）。
2. 首轮若失败，优先看失败步骤日志：最可能的是 sid 包名变动或 live-build 在容器里的挂载细节，按日志逐项修工作流或包列表，不要改已定规格。
3. 首轮 ISO 产出后，按 SPEC 的冒烟清单由用户 x64 真机/QEMU 验证：能进 greetd 登录链、能进 labwc 桌面、能开占位应用。
4. PCL_ReRust 那边同样缺推的 `.github/workflows/build.yml`，补完 workflow 权限后可以顺手一并补推。
