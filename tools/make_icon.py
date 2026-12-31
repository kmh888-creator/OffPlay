#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""OffPlay v2.1.0 应用图标生成器（「断网」主题：Wi-Fi 被一横划掉 + 底层游戏元素）。

设计（纯手工绘制，不是 AI 生成）：
  背景：沿用 v1.5 的天蓝 → 宝石蓝对角渐变（保持不变）；
  底层：白色游戏手柄（圆角机身 + 左下/右下握把 + 十字方向键镂空 + 两个按键镂空），代表离线小游戏；
  顶层：白色 Wi-Fi 图标（圆环弧 + 底部圆点），被一条横向圆角粗线「一横」划掉，
        横线两侧留出渐变底色的缝隙，看起来像把 Wi-Fi 从中间切断 → “断网也能玩”。

全部用几何图形 + 布尔遮罩（PIL ImageDraw / ImageChops）在 3× 超采样画布上绘制后 LANCZOS 缩小，
可用 `python3 tools/make_icon.py` 重新生成；不依赖任何外部图片素材或生成模型。

产出：
  ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png       （不透明 RGB，满版圆角由系统裁切）
  android/app/src/main/res/mipmap-*/ic_launcher.png         （传统图标，已烘焙 squircle 圆角）
  android/app/src/main/res/mipmap-*/ic_launcher_background.png（自适应图标背景，108dp 满版渐变）
  android/app/src/main/res/mipmap-*/ic_launcher_foreground.png（自适应图标前景，透明底白色字形）
  android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml （自适应图标描述）
  android_extras/*/res/mipmap-*/ic_launcher.png             （安装器 / 打包器同款图标）
"""
import json
import math
import os
import sys
from PIL import Image, ImageChops, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# ---- 配色（沿用 v1.5，保持不变） ----
STOPS = [
    (0.00, (92, 200, 255)),   # #5CC8FF 亮天蓝
    (0.52, (46, 139, 255)),   # #2E8BFF 中蓝
    (1.00, (11, 92, 255)),    # #0B5CFF 宝石蓝
]

CORNER = 0.2237  # iOS 圆角遮罩比例（仅传统 Android 图标使用）

# ---- 几何参数（归一化坐标，x/y 均为 0..1） ----
# Wi-Fi：弧线圆心 = 图标底部圆点位置
WIFI_CX, WIFI_CY = 0.50, 0.455
WIFI_RADII = (0.110, 0.198, 0.286)  # 内 / 中 / 外 三条弧半径
WIFI_STROKE = 0.050                  # 弧线粗细
WIFI_HALF_ANGLE = 48.0               # 弧线从正上方往左右各展开的角度
WIFI_DOT_R = 0.045                   # 底部圆点半径

# 划掉 Wi-Fi 的「一横」：横向圆角粗线，横穿中弧与外弧
BAR_Y = 0.266            # 横线中心 y（外弧完整保留在横线上方，横线切断中弧）
BAR_X0, BAR_X1 = 0.155, 0.845
BAR_THICK = 0.054        # 横线粗细
BAR_GAP = 0.020          # 横线与 Wi-Fi 之间的渐变底色缝隙

# 游戏手柄（底层游戏元素）
PAD_BODY = (0.185, 0.560, 0.815, 0.730)  # x0, y0, x1, y1
PAD_BODY_R = 0.085
PAD_GRIP_R = 0.096
PAD_GRIP_L = (0.262, 0.762)      # 左握把圆心
PAD_GRIP_R_PT = (0.738, 0.762)   # 右握把圆心
# 十字方向键（镂空）中心 / 尺寸
DPAD_C = (0.318, 0.646)
DPAD_LEN = 0.150
DPAD_W = 0.050
# 右侧两个圆按键（镂空）
BTN_R = 0.033
BTN_A = (0.652, 0.618)
BTN_B = (0.712, 0.674)


def lerp_color(t):
    t = min(max(t, 0.0), 1.0)
    for i in range(len(STOPS) - 1):
        t0, c0 = STOPS[i]
        t1, c1 = STOPS[i + 1]
        if t <= t1:
            k = 0.0 if t1 == t0 else (t - t0) / (t1 - t0)
            return tuple(int(round(c0[j] + (c1[j] - c0[j]) * k)) for j in range(3))
    return STOPS[-1][1]


def gradient_fast(size):
    """按行预计算 + 水平偏移实现对角渐变（背景与 v1.5 完全一致）。"""
    lut = [lerp_color(i / 1023.0) for i in range(1024)]
    img = Image.new('RGB', (size, size))
    px = img.load()
    ax, ay = 0.30, 0.70
    span = size - 1
    for y in range(size):
        base = ay * y / span
        step = ax / span
        for x in range(size):
            idx = int((base + step * x) * 1023.0)
            if idx < 0:
                idx = 0
            elif idx > 1023:
                idx = 1023
            px[x, y] = lut[idx]
    return img


def _ring_sector(dr, S, cx, cy, r_mid, stroke, half_deg, fill=255, n=260):
    """圆环扇区（弧线）：外弧顺时针 + 内弧逆时针围成的多边形。"""
    r_out = (r_mid + stroke / 2.0) * S
    r_in = (r_mid - stroke / 2.0) * S
    ox, oy = cx * S, cy * S
    pts = []
    for i in range(n + 1):
        a = math.radians(-half_deg + 2.0 * half_deg * i / n)
        pts.append((ox + math.sin(a) * r_out, oy - math.cos(a) * r_out))
    for i in range(n, -1, -1):
        a = math.radians(-half_deg + 2.0 * half_deg * i / n)
        pts.append((ox + math.sin(a) * r_in, oy - math.cos(a) * r_in))
    dr.polygon(pts, fill=fill)


def _h_bar(dr, S, x0, x1, cy, thick, fill=255):
    r = thick / 2.0 * S
    dr.rounded_rectangle([x0 * S, (cy - thick / 2.0) * S, x1 * S, (cy + thick / 2.0) * S], radius=r, fill=fill)


def wifi_mask(S):
    """Wi-Fi 图标遮罩（三条弧 + 底部圆点），再被「一横」连同两侧缝隙一起切掉。"""
    m = Image.new('L', (S, S), 0)
    dr = ImageDraw.Draw(m)
    for r in WIFI_RADII:
        _ring_sector(dr, S, WIFI_CX, WIFI_CY, r, WIFI_STROKE, WIFI_HALF_ANGLE)
    # 底部圆点
    dr.ellipse([
        (WIFI_CX - WIFI_DOT_R) * S, (WIFI_CY - WIFI_DOT_R) * S,
        (WIFI_CX + WIFI_DOT_R) * S, (WIFI_CY + WIFI_DOT_R) * S,
    ], fill=255)
    # 切口：横线 + 两侧缝隙（把 Wi-Fi 切成上下两半）
    cut = Image.new('L', (S, S), 0)
    cd = ImageDraw.Draw(cut)
    _h_bar(cd, S, BAR_X0, BAR_X1, BAR_Y, BAR_THICK + 2.0 * BAR_GAP)
    return ImageChops.subtract(m, cut)


def bar_mask(S):
    """划掉 Wi-Fi 的那「一横」：独立的白色横向圆角粗线。"""
    m = Image.new('L', (S, S), 0)
    dr = ImageDraw.Draw(m)
    _h_bar(dr, S, BAR_X0, BAR_X1, BAR_Y, BAR_THICK)
    return m


def pad_mask(S):
    """底层游戏手柄遮罩：圆角机身 + 两个握把 − 十字方向键 − 两个圆按键（相减即镂空）。"""
    body = Image.new('L', (S, S), 0)
    dr = ImageDraw.Draw(body)
    x0, y0, x1, y1 = PAD_BODY
    dr.rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], radius=PAD_BODY_R * S, fill=255)
    for gx, gy in (PAD_GRIP_L, PAD_GRIP_R_PT):
        dr.ellipse([(gx - PAD_GRIP_R) * S, (gy - PAD_GRIP_R) * S, (gx + PAD_GRIP_R) * S, (gy + PAD_GRIP_R) * S], fill=255)

    holes = Image.new('L', (S, S), 0)
    hd = ImageDraw.Draw(holes)
    # 十字方向键
    dcx, dcy = DPAD_C
    _h_bar(hd, S, dcx - DPAD_LEN / 2, dcx + DPAD_LEN / 2, dcy, DPAD_W)
    vw = DPAD_W * S
    vh = DPAD_LEN * S
    hd.rounded_rectangle([dcx * S - vw / 2.0, dcy * S - vh / 2.0, dcx * S + vw / 2.0, dcy * S + vh / 2.0], radius=vw / 2.0, fill=255)
    # 两个圆按键
    for bx, by in (BTN_A, BTN_B):
        hd.ellipse([(bx - BTN_R) * S, (by - BTN_R) * S, (bx + BTN_R) * S, (by + BTN_R) * S], fill=255)
    return ImageChops.subtract(body, holes)


def glyph_mask(S):
    """整枚图标字形（白色部分）的遮罩：Wi-Fi（被切断） + 一横 + 游戏手柄。"""
    m = wifi_mask(S)
    m = ImageChops.lighter(m, bar_mask(S))
    m = ImageChops.lighter(m, pad_mask(S))
    return m


def glyph_rgba(S):
    """返回白底透明通道字形 RGBA（与 S 同大）。"""
    mask = glyph_mask(S)
    white = Image.new('RGBA', (S, S), (255, 255, 255, 255))
    white.putalpha(mask)
    return white


def mask_squircle(size):
    """squircle 近似：superellipse (|x|^n + |y|^n <= 1, n=5) 由 PIL 圆角矩形近似。"""
    m = Image.new('L', (size, size), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=int(round(CORNER * size)), fill=255)
    return m


# 自适应图标前景缩放：整体缩到 0.74× 居中，保证在圆形 / 圆角方形启动器遮罩下都不被裁切
ADAPT_SCALE = 0.70


def main():
    preview = '--preview' in sys.argv
    hi = 3072  # 3× 超采样（1024 的 3 倍）

    bg_hi = gradient_fast(hi)
    fg_hi = glyph_rgba(hi)

    # 满版母版（iOS 用）
    master_hi = bg_hi.convert('RGBA')
    master_hi.alpha_composite(fg_hi)
    master = master_hi.resize((1024, 1024), Image.LANCZOS).convert('RGB')

    # ---------- iOS AppIcon ----------
    ios_dir = os.path.join(ROOT, 'ios/Runner/Assets.xcassets/AppIcon.appiconset')
    cj = json.load(open(os.path.join(ios_dir, 'Contents.json'), 'r', encoding='utf-8'))
    for it in cj['images']:
        w, h = it['size'].split('x')
        scale = int(it['scale'].replace('x', ''))
        px = int(round(float(w) * scale))
        img = master.resize((px, px), Image.LANCZOS) if px != 1024 else master
        img.convert('RGB').save(os.path.join(ios_dir, it['filename']), optimize=True)
    print('iOS AppIcon: %d 张' % len(cj['images']))

    # ---------- Android 传统图标（烘焙 squircle 圆角） ----------
    legacy = master_hi.copy()
    legacy.putalpha(mask_squircle(hi))
    legacy = legacy.resize((1024, 1024), Image.LANCZOS)
    legacy_dens = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
    res = os.path.join(ROOT, 'android/app/src/main/res')
    for d, px in legacy_dens.items():
        p = os.path.join(res, 'mipmap-' + d, 'ic_launcher.png')
        legacy.resize((px, px), Image.LANCZOS).save(p)
    print('Android legacy ic_launcher: %d 张' % len(legacy_dens))

    # 安装器 / 打包器同款图标
    extras_n = 0
    for name in ('installer', 'packager'):
        for d, px in legacy_dens.items():
            p = os.path.join(ROOT, 'android_extras', name, 'res', 'mipmap-' + d, 'ic_launcher.png')
            if os.path.isdir(os.path.dirname(p)):
                legacy.resize((px, px), Image.LANCZOS).save(p)
                extras_n += 1
    print('android_extras ic_launcher: %d 张' % extras_n)

    # ---------- Android 自适应图标（108dp 画布，前景透明底字形） ----------
    inner_px = int(round(1024 * ADAPT_SCALE / 2)) * 2
    inner = glyph_rgba(hi).resize((inner_px, inner_px), Image.LANCZOS)
    fg = Image.new('RGBA', (1024, 1024), (255, 255, 255, 0))
    fg.paste(inner, ((1024 - inner_px) // 2, (1024 - inner_px) // 2), inner)
    bg = bg_hi.resize((1024, 1024), Image.LANCZOS)
    adapt_dens = {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432}
    for d, px in adapt_dens.items():
        dirp = os.path.join(res, 'mipmap-' + d)
        fg.resize((px, px), Image.LANCZOS).save(os.path.join(dirp, 'ic_launcher_foreground.png'))
        bg.resize((px, px), Image.LANCZOS).save(os.path.join(dirp, 'ic_launcher_background.png'))
    print('Android adaptive fg/bg: %d 张' % (len(adapt_dens) * 2))

    # ---------- Android 自适应图标描述 ----------
    anydpi = os.path.join(res, 'mipmap-anydpi-v26')
    os.makedirs(anydpi, exist_ok=True)
    xml = '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
'''
    open(os.path.join(anydpi, 'ic_launcher.xml'), 'w', encoding='utf-8').write(xml)
    print('Android adaptive xml: mipmap-anydpi-v26/ic_launcher.xml')

    # ---------- 预览图（圆角遮罩 + 浅/深背景对照） ----------
    if preview:
        out_dir = os.path.join(ROOT, 'tools/icon_preview')
        os.makedirs(out_dir, exist_ok=True)
        sq = master.resize((1024, 1024), Image.LANCZOS).convert('RGBA')
        sq.putalpha(mask_squircle(1024))
        # 浅色
        light = Image.new('RGB', (1400, 600), (242, 242, 247))
        light.paste(sq.resize((420, 420), Image.LANCZOS), (120, 90), sq.resize((420, 420), Image.LANCZOS))
        xoff = 620
        for px in [180, 120, 87, 60, 40]:
            t = sq.resize((px, px), Image.LANCZOS)
            light.paste(t, (xoff, 260 - px // 2), t)
            xoff += px + 36
        light.save(os.path.join(out_dir, 'preview_light.png'))
        # 深色
        dark = Image.new('RGB', (1400, 600), (28, 28, 30))
        dark.paste(sq.resize((420, 420), Image.LANCZOS), (120, 90), sq.resize((420, 420), Image.LANCZOS))
        xoff = 620
        for px in [180, 120, 87, 60, 40]:
            t = sq.resize((px, px), Image.LANCZOS)
            dark.paste(t, (xoff, 260 - px // 2), t)
            xoff += px + 36
        dark.save(os.path.join(out_dir, 'preview_dark.png'))
        # 1024 母版 / 512 预览另存一份到 tools/icon_preview
        master.save(os.path.join(out_dir, 'icon_1024_master.png'))
        sq.resize((512, 512), Image.LANCZOS).save(os.path.join(out_dir, 'icon_512.png'))
        # 自适应图标模拟（bg + fg 合成后按 72dp 可见区裁切）
        comp = bg.convert('RGBA')
        comp.alpha_composite(fg)
        v = int(1024 * 72 / 108)
        o = (1024 - v) // 2
        crop = comp.crop((o, o, o + v, o + v)).resize((360, 360), Image.LANCZOS).convert('RGBA')
        circ = Image.new('L', (360, 360), 0)
        ImageDraw.Draw(circ).ellipse([0, 0, 359, 359], fill=255)
        sqr = mask_squircle(360)
        adapt = Image.new('RGB', (1000, 440), (242, 242, 247))
        a = crop.copy()
        a.putalpha(circ)
        adapt.paste(a, (70, 40), a)
        b = crop.copy()
        b.putalpha(sqr)
        adapt.paste(b, (500, 40), b)
        adapt.save(os.path.join(out_dir, 'preview_adaptive.png'))
        print('preview ->', out_dir)

    print('done')


if __name__ == '__main__':
    main()
