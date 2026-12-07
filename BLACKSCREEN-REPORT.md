# DolphinOS Alpha 6 登录后黑屏根因调查

日期：2026-11-17。范围：只调查、不改文件、不 push、不触发构建。
说明：用户照片 IMG_7016.jpeg 未传给本轮调查，结论依据用户在 Dolphin AI 的文字描述
（「输完密码以后没有报错，一直黑屏」；VirtualBox 窗口一片黑、虚拟机仍在跑、任务管理器
显示占内存 1,923.1 MB）+ Alpha 6 镜像配置实证 + labwc 官方文档，
**并经用户 2026-11-17 18:14 在 Dolphin AI 的澄清（消息 id mwkjcfmx91d52e）确认**。

## 结论（先说，已由用户澄清确认）

**不是崩溃，是 labwc 空桌面的正常表现——而且桌面其实已经进去了。**

用户 18:14 澄清：图形桌面已经进去了（labwc），左键显示桌面、右键菜单可用、
界面透明、可输命令，登录用户为 user。也就是说前面说的「一直黑屏」不是进不去
桌面，而是桌面本身是黑底/透明、没有内容，看起来像黑屏。

Alpha 6 登录后启动的是一个没有任何配置、没有任何 autostart、没有任何壁纸、
没有任何面板、也没有自研 Shell 的裸 labwc。按 labwc 官方文档，这种状态下
「你会看到一个空白屏幕」——整个屏幕就是纯黑底，除鼠标光标外什么都没有，
不点右键、不敲快捷键就一直黑下去，看起来和死机一模一样，但合成器其实在正常跑。

置信度：**已确认**。用户亲测的「右键菜单可用、可输命令」就是第六节原定的关键
鉴别动作，结果为阳性——labwc 活着且可交互，空桌面定性成立，无需再验证。

---

## 一、Alpha 6 登录后到底应该显示什么：配置实证

### 1. 登录链（Alpha 6 构建提交 aad5860 的实际配置）

`image/config/includes.chroot/etc/greetd/config.toml`（aad5860 版，实读）：

```toml
[terminal]
vt = 1

[default_session]
command = "/usr/sbin/agreety --cmd labwc"
user = "_greetd"
```

即：agreety 校验密码通过后直接执行裸 `labwc`，没有任何包装脚本、没有任何
环境变量、没有任何启动参数。

### 2. 镜像里有什么、没有什么（实证，非推测）

| 项目 | 实证结果 | 证据 |
|---|---|---|
| labwc 本体 | 有，`/usr/bin/labwc` | check6/ 从 Alpha 6 squashfs 解出的 rootfs 实读 |
| labwc 配置 `~/.config/labwc/`（rc.xml / autostart / menu.xml / environment） | **没有** | 全镜像配置树 grep `autostart\|wallpaper\|swaybg\|wbg` 零命中；includes.chroot 里只有 greetd 配置和 labwc.desktop 两个文件；check6 rootfs 里无任何 labwc 配置文件、无 `/etc/skel` 模板 |
| 壁纸工具（swaybg / wbg 等） | **没有** | `image/config/package-lists/dolphinos.list.chroot` 包列表里没有；包列表只有 live-boot、live-config、systemd-sysv、labwc、seatd、greetd、foot、thunar、network-manager、pipewire、wireplumber、xdg-desktop-portal-wlr、fonts-noto-cjk |
| 面板/任务栏（waybar 等） | **没有** | 同上，包列表里没有 |
| 自研 Shell `dolphin-shell` | **没有** | 未打包进 ISO；`apps/shell/` 只在 VM 仓库里，且其 README 明确写「尚未接 layer-shell 贴附 labwc（当前是普通窗口）」 |
| 自研 greeter | **没有** | agreety 占位（SPEC.md §2 写明「第一阶段先用 greetd + agreety 占位跑通登录链」） |
| 桌面启动应用 | **没有** | 无 autostart，就没有任何应用会被自动拉起；foot、thunar 虽装了，但没人启动它们 |

所以 Alpha 6 登录后「应该显示的东西」清单是空的：**黑底 + 鼠标光标**。
这不是某个环节丢了文件，而是第一阶段本来就只做到「登录链跑通、labwc 能起来」，
桌面内容一件都还没接上去。

### 3. 官方文档佐证

labwc 官方 Getting Started（https://labwc.github.io/getting-started.html）原文：

> If you start `labwc` with no prior configuration you will be greeted by a blank screen.
> If you click on the desktop you will see your root-menu containing only
> 'Reconfigure' and 'Exit' (and 'Terminal' from version 0.9.0 onwards).

即：无配置启动 labwc = 空白屏幕；桌面上点右键才出现仅含 Reconfigure / Exit
（0.9.0 起加 Terminal）的根菜单。Alpha 6 的状态与这段描述逐字吻合。

---

## 二、区分两种黑屏：本轮是哪一种

|  | A. labwc 渲染失败退出（崩溃） | B. labwc 在跑、画面全黑无内容（空桌面） |
|---|---|---|
| 屏幕表现 | 报错文字刷屏后回到 agreety 登录框，或反复闪回登录 | 一片黑、无报错、一直黑 |
| 进程状态 | labwc 已退出；greetd 会重新拉起登录会话 | labwc 进程在跑；虚拟机持续占内存 |
| 先例 | VMware 未开 3D 那次：屏幕满是 EGL_NOT_INITIALIZED / Could not initialize renderer 等红字，`unable to create renderer`，会话失败 | 本轮 |
| 用户描述吻合度 | **不吻合**：用户明确说「没有报错」 | **吻合**：无报错、一直黑、虚拟机在跑（1,923.1 MB） |

关键逻辑链：

1. **如果 labwc 退出了，用户不会一直看到黑屏。** Alpha 6 的会话命令是
   `agreety --cmd labwc`——labwc 一退出，agreety 随之退出，greetd 会重新拉起
   默认会话，用户会再次看到 agreety 登录框（或循环闪回），而不是静止的黑屏。
   「一直黑」本身就说明会话进程没有退出。
2. **如果渲染器初始化失败，屏幕上会有报错。** wlroots 渲染失败是显式报错
   （VMware 那次就是实证：EGL / renderer 报错直接打在屏幕上）。
   本轮「输完密码以后没有报错」，说明渲染器初始化通过了，画面已经交到 labwc 手里。
3. **内存占用 1,923.1 MB 与「虚拟机在跑」一致**，但它本身不是决定性证据
   （Live 系统 + 内核 + labwc 待机也会占到这个量级）；决定性的是第 1、2 点
   加上「无配置 labwc = 空白屏幕」的官方定性。

### 残留不确定性（诚实列出）

- 照片未看到，无法确认黑屏是均匀纯黑还是带鼠标光标/带闪烁。
- ~~未做「右键出菜单」鉴别~~ **已由用户 18:14 澄清消除**：右键菜单可用、可输命令，
  空桌面定性已确认；A 类崩溃循环的可能性已排除。

---

## 三、VirtualBox 下的渲染变量

- **显卡控制器**：Linux 客机应选 **VMSVGA**（VirtualBox 对 Linux 客机的默认推荐，
  用主线内核 vmwgfx 驱动）。选 VBoxSVGA 时 Wayland 下有黑屏/低分辨率的已知问题报告，
  应避免。
- **3D 加速开 / 关**：对「启动成功但黑屏」这个症状**不是决定因素**。
  - 开 3D：走宿主机 GPU，渲染快。
  - 关 3D：Mesa 回落到 llvmpipe 软件渲染，wlroots 的 GLES 渲染器一般仍能初始化
    成功（只是慢），labwc 照样起来、照样是黑空桌面。
  - 真正由 3D 关导致的是上一类故障（VMware 那次）：渲染器初始化直接失败、
    屏幕刷报错、会话退出——本轮没有这些现象。
- **显存**：建议 128 MB，避免高分辨率下帧缓冲不足（次要变量）。

结论：不要用「开/关 3D」去解释本轮黑屏；开 3D 也不会让 Alpha 6 长出桌面内容来，
因为内容根本就没装进镜像。

---

## 四、刚加的 pixman 兜底对本轮有没有用

**没有用——两个原因，缺一不可：**

1. **Alpha 6 里根本没有这个兜底。** `dolphin-session` 包装脚本和
   `WLR_RENDERER=pixman` 重试逻辑目前只在工作区未提交的改动里
   （`image/config/includes.chroot/usr/local/bin/dolphin-session`，
   见 RENDERER-FIX-REPORT.md），要到 Alpha 7 构建才进镜像。
   Alpha 6 的会话命令仍是裸 `labwc`。
2. **就算在 Alpha 7 里，它也只对「labwc 秒退」生效。** 兜底的触发条件是
   「labwc 运行不足 10 秒且以非 0 退出码退出」才重试。labwc 在跑但黑屏时，
   进程根本不退出，兜底永远不会被触发。
   它修的是 VMware 无 3D 时的渲染器初始化失败，不是「桌面没内容」。

一句话：pixman 兜底是渲染失败的药，黑屏空桌面需要的是「给桌面放内容」，
两者不对症。

---

## 五、Alpha 7 修复清单（按优先级）

> 版本号口径：用户 2026-11-17 18:00 定——ISO 按 Alpha / Beta / 正式版迭代，
> 不用 V 几的写法；本轮下一版即 Alpha 7。
>
> **方向修正（按用户 18:14 澄清）：Alpha 7 的修复重点是给桌面加可见内容
> （Shell / 壁纸 / 顶栏），而不是只修渲染器启动失败。** labwc 已经能成功启动
> 并可交互，渲染器不是瓶颈；pixman 兜底可以保留作保险，但它解决不了
> 「桌面没内容」——没有 Shell 和壁纸，Alpha 7 仍会是一片黑。

### P0——必须有，否则 Alpha 7 仍会「黑屏」

1. **打包自研 Shell 并 autostart 拉起。**
   - 把 `dolphin-shell` 二进制打进镜像（deb 包或 includes.chroot 的
     `/usr/local/bin/dolphin-shell`），并在
     `image/config/includes.chroot/etc/skel/.config/labwc/autostart` 里加
     `dolphin-shell &`（经 /etc/skel 让 live 用户自动获得该配置）。
   - 前置条件：自研路先完成 Shell 的 layer-shell 贴附（当前 README 明确写
     「尚未接 layer-shell，当前是普通窗口」）——没接好就 autostart 的话，
     Shell 只会以普通窗口形式出现，顶栏贴不住。
   - 验收：登录后立即看到 28px 窄顶栏 + 板块网格卡片。
2. **先给一个临时背景兜底（与 Shell 解耦，Shell 崩了也能证明桌面活着）。**
   - 包列表加 `swaybg`，autostart 里在 Shell 之前加
     `swaybg -c '#0b5bcb' &`（Dolphin 蓝，与网站主色一致；或先放纯色，
     等自研壁纸/开机 SVG 海豚动画就绪后再换图）。
   - 验收：即使 `dolphin-shell` 启动失败，屏幕也是蓝色而非黑色，
     用户能一眼区分「合成器活着、Shell 没起来」和「合成器死了」。
3. **补 labwc 基础配置。**
   - `/etc/skel/.config/labwc/rc.xml`：至少配 Alt+Tab 切换、Super+Enter 拉 foot
     终端（foot 已在包列表里），让用户黑屏时也有办法自救开终端。
   - `/etc/skel/.config/labwc/menu.xml`：根菜单保留 Reconfigure / Exit，
     加 Terminal / 设置 / 关机入口。

### P1——诊断能力（下次再黑屏不用猜）

4. **会话日志落盘。** 改 `dolphin-session`：labwc 的 stdout/stderr 重定向到
   `/tmp/labwc.log`（现只有 `/tmp/dolphin-session.log` 记起止时间与退出码，
   记不到 labwc 自己的报错）。同时把两份日志的路径写进 Alpha 7 发布说明。
5. **启动自检信号。** autostart 末尾加一行写心跳文件
   （如 `date > /tmp/dolphin-desktop-ready`），用户在 tty 里一看文件在不在，
   就知道 autostart 跑没跑完。

### P2——虚拟机体验

6. **发布说明写清 VirtualBox 推荐设置**：显卡控制器 VMSVGA、显存 128 MB、
   3D 加速开（开不了也行，llvmpipe 能进，只是慢；并注明 pixman 兜底只管
   渲染失败、不管空桌面）。

### Alpha 7 发布前冒烟清单（建议固定下来）

- 登录 → 蓝色背景 + 顶栏 + 卡片出现（不再是黑屏）。
- 右键桌面 → 根菜单出现。
- 杀掉 dolphin-shell → 蓝色背景仍在、顶栏消失（证明背景与 Shell 解耦）。
- Ctrl+Alt+F2 切 tty → `ps aux | grep labwc` 能看到 labwc；
  `cat /tmp/dolphin-session.log /tmp/labwc.log` 有内容。

---

## 六、用户在虚拟机里验证本轮结论的步骤（Alpha 6，30 秒）

**本节已由用户 18:14 澄清完成，无需再做——留作记录：**

1. **动鼠标、点一下桌面右键**——用户已做：右键菜单可用，左键显示桌面，
   界面透明、可输命令，登录用户为 user。空桌面实锤：labwc 活得好好的，
   只是没内容。
2. （未用到）如果右键没反应：按 **Host 键（默认右 Ctrl）+ F2** 切到 tty2，
   用 `user` / `live` 登录，跑 `ps aux | grep labwc`、
   `journalctl -u greetd --no-pager | tail -20` 鉴别进程是否在跑。
   `ls -l /tmp/dolphin-session.log` 在 Alpha 6 里**没有这个文件**
   （兜底脚本还没进镜像），有反而说明拿错了版本。

## 附：证据文件清单

- `image/config/includes.chroot/etc/greetd/config.toml`（工作区版已含
  dolphin-session；Alpha 6 构建提交 aad5860 版为 `agreety --cmd labwc`，
  `git show aad5860:...` 实读核对过）
- `image/config/package-lists/dolphinos.list.chroot`（无 swaybg / 面板 /
  dolphin-shell）
- `check6/`（Alpha 6 squashfs 解出物：仅有 `/usr/bin/labwc`，无 labwc 配置、
  无 autostart、无壁纸工具）
- `docs/SPEC.md` §2、§6（自研 Shell / greeter 第一阶段占位口径）
- `apps/shell/README.md`（Shell 未接 layer-shell、未打包）
- `RENDERER-FIX-REPORT.md`（pixman 兜底的触发条件与生效范围）
- labwc 官方 Getting Started：https://labwc.github.io/getting-started.html
