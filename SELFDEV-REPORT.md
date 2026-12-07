# DolphinOS 自研应用总报告（SELFDEV）

日期：2026-11-17。范围：把 apps/ 下全部自研应用从占位骨架做成可编译、可测试的 MVP 正式版，并接进 Cargo workspace。未动 image/ 的 ISO 构建配置，未 git push，未触发 GitHub Actions。

## 总览

- workspace 成员现为 11 个 crate：dolphin-shape（既有）、dolphin-config（新增共享库）、shell、settings、greeter、files、terminal、browser、player、photos、oobe。
- **全量验证（协调者本机实跑）**：`cargo build` 成功，9 个应用二进制全部产出（target/debug/）；`cargo test` 全 workspace **51 个测试全过、0 失败**；9 个二进制逐个在 Xvfb 下启动冒烟，全部正常进入事件循环（超时杀掉时 exit=124，无 panic、无崩溃；仅有一条无害的 xdg/dbus 缺失警告）。
- 分工：3 路子代理并行（A: files+photos；B: terminal+player；C: browser+greeter+oobe），协调者做 dolphin-config、shell 升级、settings、合并与全量验证。合并期只修了 shell 的 2 处问题（`slint::Length` 不存在改为直接传 f32；`transform-scale-x` 不能挂组件根元素，移到内层矩形）。

## 测试结果原文（cargo test，按 crate）

```text
dolphin-browser   running 6 tests   test result: ok. 6 passed; 0 failed
dolphin-config    running 6 tests   test result: ok. 6 passed; 0 failed
dolphin-files     running 4 tests   test result: ok. 4 passed; 0 failed
dolphin-greeter   running 5 tests   test result: ok. 5 passed; 0 failed
dolphin-oobe      running 3 tests   test result: ok. 3 passed; 0 failed
dolphin-photos    running 3 tests   test result: ok. 3 passed; 0 failed
dolphin-player    running 4 tests   test result: ok. 4 passed; 0 failed
dolphin-settings  running 4 tests   test result: ok. 4 passed; 0 failed
dolphin-shape     running 6 tests   test result: ok. 6 passed; 0 failed
dolphin-shell     running 6 tests   test result: ok. 6 passed; 0 failed
dolphin-terminal  running 4 tests   test result: ok. 4 passed; 0 failed
合计 51 passed; 0 failed（另有 2 个空的 doc-test 套件 0 passed; 0 failed）
```

## 逐应用完成度

### dolphin-config（共享配置库，无二进制）— 完成
- 全系统设置唯一真源：`~/.config/dolphinos/settings.toml`（`DOLPHINOS_CONFIG_DIR` 可覆盖目录）。
- 内容：主题 Theme（Dolphin/Metro/Fluent/Pixel）、打开动画 AnimationMode（Flip/Popup/None，含时长）、语言、账号名、隐私开关（telemetry/crash_reports 默认关）、oobe_done、import_source。
- `palette(theme)`：每主题一份配色 + 圆角 + 超椭圆指数（Metro 圆角 0、Pixel 24、Fluent 4、Dolphin 18，四者互异，有单测断言）。
- 容错：文件缺失/损坏回退默认值。Shell、settings、oobe 三方共用。

### dolphin-shell（桌面 Shell）— MVP 正式版，二进制 `dolphin-shell`
- 28px 窄顶栏只放找应用入口、状态占位、时钟（每秒刷新）。
- 板块网格桌面：常用 4 应用（文件/浏览器/终端/设置）直接成卡，其余按板块（媒体/系统）顺序排列；启动优先同目录二进制、退回 PATH。
- 打开动画三档真实生效：翻转＝卡片横向缩放模拟绕竖轴翻转（|cos(πp)| 曲线，翻到中点启动应用，320ms）；弹入＝放大回落（160ms）；无动画＝直接启动。档位取自共享设置。
- 左上角找应用入口：文字约 3.5 秒后自动隐藏、悬停再显示；点开搜索面板（名称/exec 过滤），点结果启动。
- 桌面位置记忆：卡片 ◀ ▶ 调序，顺序持久化到 `~/.config/dolphinos/desktop.toml`，重启按序恢复（未知 id 丢弃、新应用补齐，logic 有单测）。
- 系统板块卡：设置/重启/关机（loginctl）。
- 多主题在数据/配色/形状层生效：启动按当前主题 palette 渲染（圆角、配色、形状指数随主题变）。
- 未做到：未接 layer-shell 贴附 labwc（现为普通窗口）；卡片轮廓用 Slint 圆角矩形，未把 dolphin-shape 点列喂 Path 逐点绘制；调序是按钮而非鼠标拖拽；桌面放文件、通知横幅、Alt+Tab 属后续/合成器职责；Metro 全屏磁贴、Fluent 任务栏等形态级整套重排未做（仅数据层皮肤）；顶栏状态图标为占位，未接真实网络/电量。

### dolphin-settings（设置）— MVP 正式版，二进制 `dolphin-settings`
- 主题四选一、动画三档、语言（简体中文/English）、隐私双开关，全部即时经 dolphin-config 落盘，与 Shell/oobe 共用同一份配置；界面显示配置文件路径与保存状态。
- 未做到：更新页仅口径说明（apt 小更新 + 整版升级通道），未在应用内触发检查更新；改主题需重启 Shell 才生效（无热切换）；网络/声音/显示等系统页未做。

### dolphin-greeter（图形登录屏）— MVP 正式版，二进制 `dolphin-greeter`
- greetd IPC 客户端：按 greetd 真实协议实现（u32 小端长度前缀 + JSON，$GREETD_SOCK 的 UnixStream），四种请求/三种响应结构体齐全并有单测。
- Authenticator 接口：GreetdAuthenticator 走 create_session → secret 问答回密码 → start_session ["labwc"]，密码校验由 greetd/PAM 在服务端完成（这是正确的架构，greeter 本身不碰影子文件）；DemoAuthenticator 仅 `--demo` 时用（用户名非空 + 密码 ≥4），README 明示非真校验。
- UI：居中登录卡（用户名/密码框、错误与状态文本、成功显示「验证通过，正在启动会话…」）；指纹/人脸预留按钮按 fprintd/Howdy 探测给不同「未就绪」文案。
- README 已写清对接法：改 /etc/greetd/config.toml 的 default_session.command 指向 dolphin-greeter。
- 未做到：未在真实 greetd 会话端到端联调；指纹/人脸只能探测提示、不能真登录；多因子第二次追问回 null 收尾。

### dolphin-files（文件管理器）— MVP 正式版，二进制 `dolphin-files`
- 目录浏览：目录优先 + 名称不区分大小写排序、人类可读大小、隐藏文件开关（默认不显示点文件）。
- 导航：后退/前进/上级 + 浏览器式历史栈；单击选中、双击进目录、双击文件 xdg-open 打开（失败状态栏报错）；状态栏显示条目数与路径；起始目录取命令行参数或 $HOME。
- 未做到：无地址栏输入/面包屑/搜索/排序切换；无新建/删除/重命名等文件操作。

### dolphin-terminal（终端）— MVP 正式版，二进制 `dolphin-terminal`
- portable-pty 0.8 打开 pty 跑 $SHELL（工作目录 $HOME），读线程经 mpsc + 40ms Timer 喂网格刷新。
- VT 解析不从零造：vte 0.15 的 Parser+Perform 实现网格状态机（print/折行/滚屏、\r \n \x08 \t、CSI 光标移动/定位/清屏/清行，SGR 与未知序列安全忽略）。
- 输入：FocusScope key-pressed 转发（回车 \r、退格 \x7f、Ctrl+字母控制码、方向键等 CSI 序列）。
- 未做到：网格固定 100×30 未随窗口 resize（resize 逻辑已备未接线，pty 尺寸未同步）；无颜色渲染（单色文本）、无 scrollback/选区复制；仅 Xvfb 冒烟，未在真实图形会话手测。

### dolphin-browser（浏览器）— Slint 壳 MVP，二进制 `dolphin-browser`；WebKit 内核未在本机集成（见专节）
- 纯逻辑：normalize_url（保留 http(s) 前缀、域名补 https://、其余走 DuckDuckGo 搜索、自写 percent-encode）、History（push 截断前进栈、back/forward）。
- UI：后退/前进/刷新/主页 + 地址栏回车导航、标题/URL 区、状态栏。默认构建导航走 xdg-open 系统浏览器，状态文本如实说明未启用内嵌引擎。
- feature `webkit`（默认关）：webkitview.rs 按 gtk 0.18 / webkit2gtk 2.0 真实 API 写了独立 WebView 窗口加载 URL 的实现，main 在 feature 开时调用。
- 未做到：内嵌渲染、多标签、书签/历史持久化、页面标题/进度回传均无；历史栈只切 UI 状态、不重拉系统浏览器页面。

### dolphin-player（视频播放器）— 逻辑 MVP，二进制 `dolphin-player`；GStreamer 后端未在本机集成（见专节）
- 纯逻辑：Playlist（add/add_dir 只收 mp4/mkv/webm/avi/mov 按名排序、循环 next/prev、remove 修索引、jump）；PlayState 状态机 tick 推进、到尾自动切下一首、无曲目停；format_time（mm:ss / h:mm:ss）；音量 clamp 0..=100。
- Backend trait（play/pause/resume/stop/seek）：默认 SimulatedBackend 只记状态跑通 UI/状态机；feature `gst` 下有 GstBackend 的 playbin 骨架，初始化失败自动回退模拟后端。
- UI：左侧列表（当前项 ▶）、中央占位区（文件名+状态）、底部控制条（上下首、播放/暂停、停止、进度 Slider+时间、音量）；命令行参数收文件/目录。
- 未做到：模拟后端无真实画面/声音（时长为 180 秒占位）；列表只能经命令行参数填充（无打开文件按钮、列表项不可点选，jump 逻辑已备未接 UI）；GStreamer 视频嵌入 Slint 窗口未做。

### dolphin-photos（照片查看器）— MVP 正式版，二进制 `dolphin-photos`
- 扫描目录（不递归）只收图片扩展名（png/jpg/jpeg/gif/bmp/webp）按名排序；image::image_dimensions 读尺寸，损坏文件跳过并计数提示。
- 中央大图：make_thumbnail 等比缩放（最长边 1600）生成 RGBA 转 SharedPixelBuffer 显示；底部上一张/下一张（循环）+「第 i/n 张 · 文件名 · WxH」；左右方向键切换；目录由命令行参数指定（默认 ~/Pictures）。
- 未做到：无文件夹选择对话框（换目录靠参数重启）；无缩放/旋转/幻灯片。

### dolphin-oobe（首次设置向导）— MVP 正式版，二进制 `dolphin-oobe`
- 8 步状态机：语言、网络、账号、指纹/人脸、选主题、隐私、数据导入、完成；上一步/下一步 + 步骤进度显示。
- 校验：账号步要求用户名非空、密码若填须 ≥4 位；密码只在内存校验、finish 后清零、绝不落盘（有单测断言落盘文件不含密码）。
- finish 把语言/主题/账号名/隐私开关/导入来源经 dolphin-config 落盘并置 oobe_done=true（finish_to(path) 可注入路径供测试）。
- 主题步点选即时以 palette 配色块预览。
- 未做到：网络不真连 Wi-Fi、生物识别不真录入、数据导入只记录路径不拷贝文件；与开机 SVG 动画的无缝衔接未做。

## 浏览器 WebKitGTK 与播放器 GStreamer 的真实情况（重要，不夸大）

本机（构建 VM）实测：运行时库存在（libwebkit2gtk-4.1.so.0、libgstreamer-1.0.so.0、libpam.so.0 都在），但**开发包缺失**——pkg-config 找不到 webkit2gtk-4.1、gstreamer-1.0、gtk+-3.0，没有头文件与 .pc，webkit2gtk/wry/gtk/gstreamer 这些 -sys crate 在本机构建不了。因此：

- browser 的 `webkit` feature 与 player 的 `gst` feature 代码均已按目标版本真实 API 写好（browser: gtk 0.18 + webkit2gtk 2.0；player: gstreamer 0.23 playbin），但**在本机未启用、未编译、未运行验证**，首次在有 -dev 包的环境构建时可能需要小修。报告与各 README、代码注释均按此口径注明。
- 默认构建的浏览器用 xdg-open 打开页面、播放器用模拟后端——UI 与全部纯逻辑是真跑通的，但「内嵌 WebKit 渲染」和「GStreamer 真播放」这两件事现在还没有。

## 下一步打包进 ISO 的建议

二进制清单（建议统一装到 /usr/bin，均为 `dolphin-*` 前缀）：
`dolphin-shell`、`dolphin-settings`、`dolphin-greeter`、`dolphin-files`、`dolphin-terminal`、`dolphin-browser`、`dolphin-player`、`dolphin-photos`、`dolphin-oobe`（另需 gnome-software 作为应用商店，非自研）。

1. 先 `cargo build --release` 并 strip：当前 debug 产物每个约 350MB（含调试符号），绝不能直接进 ISO；release+strip 后预计每个降到十几 MB 量级（打包前实测为准）。
2. 打包构建环境需装开发包：libwebkit2gtk-4.1-dev、libgstreamer1.0-dev + libgstreamer-plugins-base1.0-dev、libgtk-3-dev，开启 browser 的 webkit 与 player 的 gst feature 各构建验证一次，再决定 ISO 默认是否启用这两个 feature。
3. 会话接线（属 image/ 改动，等主代理另行安排）：greetd 的 default_session.command 改指 dolphin-greeter（替换 agreety）；labwc autostart 拉起 dolphin-shell；package-lists 里可移除 thunar、foot 占位（agreety 是 greetd 自带、无独立包，保留无妨）；为 9 个应用各写一份 .desktop 放 /usr/share/applications（Shell 的启动命令与商店识别都靠它更稳）。
4. ISO 版本口径按用户 2026-11-17 新规：下一版记为 Alpha 7，ISO 不覆盖旧版、统一放 PC 的 D 盘。
5. 打包前真机冒烟清单（规格既定）：能装、能进桌面（greeter 登录链）、能开全部自研应用、能升级；其中 greeter 与 greetd 的端到端联调、terminal 在真实会话的输入手感、photos 大图性能，建议在 x64 真机重点验。
