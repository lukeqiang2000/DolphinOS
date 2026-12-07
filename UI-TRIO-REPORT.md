# DolphinOS 界面三项报告（源码级，未发布）

- 日期：2026-12-03（Asia/Shanghai）
- 任务：todolist「DolphinOS 界面三项」——开机画面纯黑底居中 logo、桌面背景用 ospng 三张照片转 SVG 动态随机轮换、设置仿 GNOME Settings 优化。
- 结论：**三项均已落到源码并通过本地可做的验证**；未打 ISO、未提交 git（与上一项同口径，等主线决定）。真机/QEMU 观感验证留下个 Alpha 按既有「先测后报」口径执行。

## 1. 开机画面：纯黑底 + 居中官方 logo（去掉动画与蓝色渐变）

现状勘察：开机画面有两层——GRUB 菜单背景 `splash.svg`（蓝渐变 + 标志 + DolphinOS/ALPHA 字样 + 波浪线）与 Plymouth 主题（two-step 插件，蓝渐变背景起止色 + 官方海豚 12 帧动画）。两层都按新口径改：

- `image/boot-assets/generate.py`（生成器，产物由它重跑生成，未手改产物）：
  - `write_splash_svg()`：背景改纯黑 `#000000` rect，删渐变/光晕/文字/波浪线，只留官方标志栅格图居中（400x267，x=200、y=166）。
  - `write_frames()`：由 12 帧动画改为单帧静态图——1024x640 透明画布只含居中官方标志（620x413），以 animation-0001.png / throbber-0001.png 两名写出，并自动删除 0002 起的旧帧（two-step 只取到 1 帧即静态显示）。
  - 顺带清掉不再用的文字/水花常量与 `math`/`ImageFont` 导入，文件头产出说明同步新口径。
- `image/config/includes.chroot/usr/share/plymouth/themes/dolphin/dolphin.plymouth`：`BackgroundStartColor`/`BackgroundEndColor` 均改 `0x000000`（纯黑无渐变），Description 与注释改述新规格。口令对话框素材（bullet/entry 等）保留未动。
- `image/config/includes.chroot/etc/plymouth/plymouthd.conf`、`image/config/hooks/live/0100-plymouth-theme.hook.chroot`：仅注释措辞对齐（「开机动画」→「开机画面」、「12 帧图」→「单张静态标志图」），逻辑未动；hook `sh -n` 通过。
- 产物变化：splash.svg 重生成（17,233 B）；主题目录只剩 animation-0001.png 与 throbber-0001.png（各 23,070 B），旧 22 张帧图已删。
- 标志本体零改动（硬规则）：用的仍是生成器既有管线 `assets/dolphin-logo.svg`。已核对：该文件与用户提供的 `~/workspace/user/files/dolphin_vector.svg` 的 5 条 path 路径数据逐字一致，唯一差别是仓库版去掉了白色背景 rect（透明底）——黑底画面必须用透明版，用户原文件的白底 rect 上黑屏会成白框。

## 2. 桌面背景：ospng 三张照片转 SVG 内置 + 随机轮换

- 素材：PC `C:\Users\luke\Desktop\files\muse_tools\ospng\` 三张 HEIC 全景照（IMG_6913/6918/6922，7869x3905 / 13133x3830 / 14478x3774），经 sftp_down.py 取回存 `ospng-source/`（仓库工作区，未进镜像）。
- 转换管线：heif-convert 解码 → PIL 缩到宽 1280 → vtracer 彩色矢量化（tools-venv 新装 vtracer 1.0.0；参数：max_colors=40、filter_speckle=8、color_precision=6、layer_difference=24、length_threshold=5.0、path_precision=3、spline 模式）。产物为真矢量路径（非位图套壳），呈色块插画风。成品放 `image/config/includes.chroot/usr/share/dolphinos/wallpapers/`：
  - wallpaper-1.svg：1,738,704 B（1280x635）
  - wallpaper-2.svg：494,606 B（1280x373）
  - wallpaper-3.svg：456,711 B（1280x334）
  - 合计 2,690,021 B（约 2.6 MiB）。
- 轮换机制（新文件 `image/config/includes.chroot/usr/local/bin/dolphin-wallpaper`，已 +x）：labwc autostart 后台拉起，会话内**每 10 分钟随机换一张**（随机避开当前张），`swaybg -i <svg> -m fill` 铺满；先起新图再杀旧图避免露底。兜底：壁纸缺失或 swaybg 秒退（SVG 加载失败）时 `exec swaybg -c '#0b5bcb'` 退回旧纯蓝底行为。
- `image/config/includes.chroot/etc/xdg/labwc/autostart`：第 1 步由直接 `swaybg -c` 改为调用 dolphin-wallpaper，注释同步。
- `image/config/package-lists/dolphinos.list.chroot`：新增 `librsvg2-common`——swaybg 经 gdk-pixbuf 显示 SVG 靠 librsvg 的 pixbuf 加载器，缺它壁纸加载失败（脚本会兜底成蓝底、壁纸不出，必须进包列表）。
- 注意：三张都是宽幅全景（最宽 3.8:1），16:9 屏上 fill 模式会上下裁切只显示中段，属全景素材的固有效果，画面主体（海湾与山体）都在中段。

## 3. 设置优化：GNOME Settings 式布局

- 只改 `apps/settings/ui/app-window.slint`（整体重构）+ `apps/settings/README.md`（一句布局说明）；对外属性（theme/animation/language-index、telemetry、crash-reports、config-path、status-text）与回调签名与旧版完全一致，`src/main.rs`、`src/logic.rs` 未动。
- 新布局：窗口 900x640；左侧 264px 分类导航（标题区 + 色块字形导航项：外观/语言/隐私/关于，选中项深蓝灰高亮、悬停微亮），右侧内容区按页切换——24px 页标题 + 说明行 + 分组卡片（12px 圆角、1px 描边、行间缩进分隔线、卡片 clip 防悬停底色溢角）。
- 控件语言对齐 GNOME Settings：单选项改右侧圆点单选指示（选中为 Dolphin 蓝实心点 + 蓝圈），开关项改滑动开关（46x24 轨道 + 白色旋钮，150ms 滑动动画，开启为 Dolphin 蓝）。配色仍用设置应用既有的深色系与 Dolphin 蓝 #1370f3；导航色块为本项目自有色块 + 汉字/字母字形，未使用 GNOME 图标素材。
- 内容归位：外观页 = 主题卡 + 打开动画卡；语言页 = 界面语言卡；隐私页 = 数据发送卡（两个开关，文案未改）；关于页 = 更新说明卡 + 配置文件位置卡（原单页底部的路径信息移到这里）；保存状态改在内容区底部状态条显示（有文本时才出现）。

## 验证（本地已做）

- 开机画面：generate.py 重跑无报错；splash.svg 经 XML 解析 + CairoSVG 800x600 渲染目检——纯黑底、官方海豚居中、无文字；Plymouth 单帧合成到黑底目检——标志居中、无其他元素；主题目录确认只剩 0001 两帧。
- 壁纸：三张 SVG 均通过 XML 解析与 CairoSVG 渲染目检（海岸海湾全景、方向正确、色块插画风一致）；dolphin-wallpaper 经 `sh -n`/`dash -n`；用假 swaybg 做功能实测——INTERVAL 改 3 秒的测试副本 9 秒内依次调起三张不同壁纸（-m fill 参数正确），空壁纸目录时准确 exec 纯蓝底兜底。
- 设置：`cargo build --offline -p dolphin-settings` 编译通过（4 个 warning 均为 logic.rs 既有 dead-code，与界面无关）；`cargo test --offline -p dolphin-settings` 4 个单测全过。

## 遗留 / 未验

- 设置新界面未做可视截图验收：本机 VM 跑不起 GUI 截图（Xvfb 下缺 libxkbcommon-x11 库、且无 Wayland 合成器；与应用本身无关），布局观感留下个 Alpha 在 QEMU 里看。Slint 布局写法均沿用已发布 shell/oobe 的既有惯用法，编译已过。
- Plymouth/GRUB 新画面、壁纸轮换与 SVG 在真实 swaybg（gdk-pixbuf+librsvg）下的栅格化效果未上真机/QEMU 验证，留下个 Alpha 构建后按既有口径实测：重点看开机黑底 logo、登录后壁纸出现且 10 分钟一换、SVG 壁纸清晰度（1280 宽栅格化在 1080p 屏上略软，属矢量化参数取舍，如需更锐可下个版本提输入宽度，代价是体积变大）。
- 改动未提交 git：本报告与 ospng-source/ 原图、wallpapers/、dolphin-wallpaper 等新文件均为未跟踪状态，与仓库现状（多份报告同样未跟踪）一致，等主线决定提交。
