# DolphinOS 渲染器兜底修复报告（VMware 无 3D 时 labwc 起不来）

日期：2026-11-17。范围：只改 `image/` 下的镜像配置，未动 `apps/`；未 git push、未触发 Actions 构建。

## 问题实证（用户截图）

VMware 里登录后 labwc 启动失败，会话随之失败，报错链为：

- `VMware: No 3D enabled`
- `MESA-EGL: warning: egl: failed to create dri2 screen`
- `eglInitialize, error: EGL_NOT_INITIALIZED (0x3001), "DRI2: failed to create screen"`
- `[render/egl.c] Failed to initialize EGL`、`[render/gles2/renderer.c] Could not initialize EGL`
- `[render/vulkan/renderer.c] Could not match drm and vulkan device`
- `[render/wlr_renderer.c] Could not initialize renderer`、`[../src/server.c] unable to create renderer`

即 wlroots 渲染器在无 3D 加速环境下初始化失败，labwc 秒退。解决方向：渲染器初始化失败时改用 wlroots 的 pixman 软件渲染器（`WLR_RENDERER=pixman`）启动。

## 改动（3 个文件）

### 1. 新增会话包装脚本 `image/config/includes.chroot/usr/local/bin/dolphin-session`

- sh 脚本，文件权限 755，git 索引中已记为 `100755`（已 `git add` 暂存核对）。
- 逻辑：
  1. 先按默认方式启动 `labwc`（参数透传）；
  2. 用起止时间戳算运行时长：**运行不足 10 秒且退出码非 0** 才判定为启动失败（渲染器初始化失败的典型形态），随即以 `WLR_RENDERER=pixman labwc` 重试一次，并透传重试的退出码；
  3. 退出码为 0、或已运行满 10 秒后才退出的，一律不重试、直接透传退出码——正常会话（用户登出才退出）不会误触发重试。
- 两次尝试的开始、退出码、运行时长都追加写到 `/tmp/dolphin-session.log`，便于在 Live 系统里事后诊断；日志写失败不阻挡会话启动。

### 2. `image/config/includes.chroot/etc/greetd/config.toml`

- `default_session` 的 command 由
  `"/usr/sbin/agreety --cmd labwc"`
  改为
  `"/usr/sbin/agreety --cmd /usr/local/bin/dolphin-session"`
- 其余字段逐字未动：`[terminal] vt = 1`、`user = "_greetd"`。

### 3. `image/config/hooks/live/0090-dolphin-session.hook.chroot`

- 原 hook 的双保险校验写的是旧命令串 `/usr/sbin/agreety --cmd labwc`：若不跟着改，新 config.toml 会被判为「不匹配」并在文件末尾再追加一段重复的 `[default_session]`。已同步改为新命令串（校验与兜底追加都用新串）。
- 新增：chroot 阶段若 `/usr/local/bin/dolphin-session` 在位则 `chmod +x` 兜底（防权限位丢失），不在位则往 stderr 打警告。
- 原有 `systemctl enable greetd/seatd`、`systemctl mask getty@tty1.service`、seatd 组保证逻辑逐字未动。

## 本地静态验证（VM 本地，未进真 ISO）

- `sh -n` 对包装脚本与 hook 均通过。
- 用 PATH 里放假 `labwc`（按模式模拟不同退出形态，每次调用记录所用渲染器）实测包装脚本，四种情况全部符合预期：

| 情况 | 假 labwc 行为 | 实际结果 |
|---|---|---|
| 秒退失败 | 默认渲染立即 exit 1；pixman 时 exit 0 | 被调用 2 次，第 2 次带 `WLR_RENDERER=pixman`，包装脚本退出码 0；日志完整记录两次尝试（rc=1 elapsed=0s → pixman rc=0） |
| 正常长运行成功 | 运行 11 秒后 exit 0 | 只调用 1 次（默认渲染），退出码 0，无重试 |
| 长运行后失败 | 运行 11 秒后 exit 3 | 只调用 1 次，退出码 3 原样透传，无重试（证明运行时长门槛防误触发） |
| 快速正常退出 | 立即 exit 0 | 只调用 1 次，退出码 0，无重试 |

## 生效范围与现行版本说明（重要）

- 本修复只改了仓库里的镜像配置，**要到下一版 ISO（Alpha 7）构建出来才生效，尚未在真 ISO / 真 VMware 里验证**。
- 现行 Alpha 6 ISO 在 VMware 里仍然会撞上这个报错；临时办法是**先给虚拟机开启 3D 加速**（VMware 设置里勾选 Accelerate 3D graphics）再进桌面，或改用 VirtualBox/真机试跑。Alpha 7 出来后，无 3D 环境会自动走 pixman 软件渲染进桌面（能进，但渲染性能会低一些）。
