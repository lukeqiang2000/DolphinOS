#!/usr/bin/env python3
# DolphinOS 开机体验素材生成器
#
# Alpha 10 起，海豚标志统一使用用户提供的官方版本
# （仓库根 assets/dolphin-logo.svg，用户 2026-11-18 提供、令全系统
# 换用）。硬规则：海豚本体的路径/比例/配色一律原样，只许等比缩放与
# 栅格化；官方 SVG 仅去掉了一层独立的白色背景 rect（让背景透明），
# 本体零改动。本生成器只做：栅格化与整图平移/合成，绝不重绘海豚本体。
#
# 产出：
#   1. image/config/bootloaders/splash.svg
#      —— GRUB 菜单背景：纯黑底 + 居中官方标志栅格图（data URI），
#         无渐变、无文字（2026-12-03 用户定：开机画面纯黑底只留
#         中间一个 logo）；live-build 转 800x600 splash.png。
#   2. image/config/bootloaders/grub-pc/live-theme/select_*.png
#      —— GRUB 主题选中项九宫格切片（Dolphin 蓝圆角条，与海豚无关）。
#   3. image/config/includes.chroot/usr/share/plymouth/themes/dolphin/
#      animation-0001.png 与 throbber-0001.png（同一张静态图、两组名字）
#      —— Plymouth two-step 主题：纯黑底 + 居中官方标志，无动画、
#         无加载条（2026-12-03 用户定：去掉开机动画与蓝色渐变）。
#         two-step 按 animation-%04d / throbber-%04d 取帧，只给 1 帧
#         即静态显示。script 插件在 plymouth 26.134.222 里必崩
#         （见 ALPHA10-REPORT.md），故仍走 two-step 实现。
#   4. apps/{shell,greeter,oobe}/ui/dolphin.png
#      —— 三个自研应用的品牌图（顶栏海豚按钮/登录屏/向导），512px 宽。
#
# 重新生成：python3 image/boot-assets/generate.py
# 依赖：Pillow、cairosvg（或 rsvg-convert）与 DejaVu Sans 字体。

import base64
import io
import os
import subprocess
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
IMAGE_DIR = os.path.dirname(HERE)  # .../image
REPO_DIR = os.path.dirname(IMAGE_DIR)  # 仓库根
LOGO_SVG = os.path.join(REPO_DIR, "assets", "dolphin-logo.svg")
SPLASH_SVG = os.path.join(IMAGE_DIR, "config", "bootloaders", "splash.svg")
GRUB_THEME_DIR = os.path.join(IMAGE_DIR, "config", "bootloaders", "grub-pc", "live-theme")
PLYMOUTH_DIR = os.path.join(
    IMAGE_DIR, "config", "includes.chroot", "usr", "share", "plymouth", "themes", "dolphin"
)
APP_UI_DIRS = [
    os.path.join(REPO_DIR, "apps", app, "ui") for app in ("shell", "greeter", "oobe")
]

ACCENT = (19, 112, 243)  # Dolphin 蓝 #1370f3（GRUB 选中条用）


def load_logo_png(width):
    """把官方标志 SVG 栅格化为指定宽度的透明 PNG（等比缩放，本体零改动）。"""
    try:
        import cairosvg

        data = cairosvg.svg2png(url=LOGO_SVG, output_width=width)
        return Image.open(io.BytesIO(data)).convert("RGBA")
    except ImportError:
        pass
    # 退路：rsvg-convert
    proc = subprocess.run(
        ["rsvg-convert", "-w", str(width), LOGO_SVG],
        capture_output=True, check=True,
    )
    return Image.open(io.BytesIO(proc.stdout)).convert("RGBA")


# ---------------------------------------------------------------------------
# 1) GRUB / syslinux 共用 splash.svg（800x600 画布）
# ---------------------------------------------------------------------------
def write_splash_svg():
    logo = load_logo_png(400)
    buf = io.BytesIO()
    logo.save(buf, format="PNG", optimize=True)
    b64 = base64.b64encode(buf.getvalue()).decode("ascii")
    # 纯黑底、只留正中一个官方标志（2026-12-03 定案）：无渐变、无光晕、
    # 无文字、无波浪线。标志 400x267 居中：x=(800-400)/2，y=(600-267)/2≈166。
    svg = f"""<?xml version="1.0" encoding="UTF-8"?>
<!-- DolphinOS 引导菜单背景（live-build 自动转 PNG：GRUB 800x600 / syslinux 640x480）
     由 image/boot-assets/generate.py 生成，请勿手改本文件，改生成器后重跑。
     海豚为用户提供的官方标志（assets/dolphin-logo.svg）栅格化内嵌，本体零改动。
     画面口径（2026-12-03 定案）：纯黑底，只留正中一个 logo，无渐变/文字/装饰。 -->
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="800" height="600" viewBox="0 0 800 600">
  <rect width="800" height="600" fill="#000000"/>
  <image x="200" y="166" width="400" height="267" xlink:href="data:image/png;base64,{b64}"/>
</svg>
"""
    os.makedirs(os.path.dirname(SPLASH_SVG), exist_ok=True)
    with open(SPLASH_SVG, "w", encoding="utf-8") as f:
        f.write(svg)
    print("splash.svg:", SPLASH_SVG, len(svg), "bytes")


# ---------------------------------------------------------------------------
# 2) GRUB 选中项九宫格切片（24x24 圆角蓝条切 9 块）
# ---------------------------------------------------------------------------
def write_select_pixmaps():
    os.makedirs(GRUB_THEME_DIR, exist_ok=True)
    img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, 23, 23], radius=8, fill=ACCENT + (255,))
    boxes = {
        "nw": (0, 0, 8, 8), "n": (8, 0, 16, 8), "ne": (16, 0, 24, 8),
        "w": (0, 8, 8, 16), "c": (8, 8, 16, 16), "e": (16, 8, 24, 16),
        "sw": (0, 16, 8, 24), "s": (8, 16, 16, 24), "se": (16, 16, 24, 24),
    }
    for name, box in boxes.items():
        img.crop(box).save(os.path.join(GRUB_THEME_DIR, f"select_{name}.png"))
    print("select_*.png: 9 files in", GRUB_THEME_DIR)


# ---------------------------------------------------------------------------
# 3) Plymouth 静态图（1024x640 透明底，单帧）
#    2026-12-03 定案：去掉开机动画，纯黑底只留正中一个官方标志。
#    帧本身透明（只含居中标志本体，像素零改动），黑底由 dolphin.plymouth
#    的 BackgroundStartColor/BackgroundEndColor=0x000000 提供；two-step
#    按 animation-%04d / throbber-%04d 取帧，只写 0001 一帧即静态显示。
# ---------------------------------------------------------------------------
def write_frames():
    os.makedirs(PLYMOUTH_DIR, exist_ok=True)
    logo = load_logo_png(620)  # 620x413
    frame = Image.new("RGBA", (1024, 640), (0, 0, 0, 0))
    # 标志居中：x=(1024-620)/2，y=(640-413)/2
    frame.alpha_composite(logo, (512 - logo.width // 2, 320 - logo.height // 2))
    for prefix in ("animation", "throbber"):
        path = os.path.join(PLYMOUTH_DIR, f"{prefix}-0001.png")
        frame.save(path, optimize=True)
        print(f"{prefix}-0001.png:", os.path.getsize(path), "bytes")
    # 清掉旧动画帧（0002 起）：只留单帧，避免 two-step 继续播旧动画。
    for prefix in ("animation", "throbber"):
        for i in range(2, 100):
            stale = os.path.join(PLYMOUTH_DIR, f"{prefix}-{i:04d}.png")
            if os.path.exists(stale):
                os.remove(stale)
                print("removed stale frame:", stale)


# ---------------------------------------------------------------------------
# 4) 自研应用品牌图（Shell 顶栏按钮 / 登录屏 / 向导），512px 宽透明底
# ---------------------------------------------------------------------------
def write_app_logos():
    logo = load_logo_png(512)
    for ui_dir in APP_UI_DIRS:
        path = os.path.join(ui_dir, "dolphin.png")
        logo.save(path, optimize=True)
        print("app logo:", path, os.path.getsize(path), "bytes")


if __name__ == "__main__":
    if not os.path.exists(LOGO_SVG):
        sys.exit(f"official logo not found: {LOGO_SVG}")
    write_splash_svg()
    write_select_pixmaps()
    write_frames()
    write_app_logos()
