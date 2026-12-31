#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""OffPlay v1.5.0 应用图标生成器（iOS 18 自带应用简约风格）。

设计：天蓝 → 宝石蓝的对角渐变满版底 + 居中 2×2 圆角方块（代表“小游戏合集”）。
完全程序化绘制（2× 超采样 + LANCZOS 下采样），保证边缘锐利、渐变干净。

用法：
  python3 tools/make_icon.py            # 生成全部平台图标资源
  python3 tools/make_icon.py --preview  # 另外输出文档预览图

产出：
  ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png       （不透明 RGB，满版圆角由系统裁切）
  android/app/src/main/res/mipmap-*/ic_launcher.png         （传统图标，已烘焙 squircle 圆角）
  android/app/src/main/res/mipmap-*/ic_launcher_background.png（自适应图标背景，108dp 满版渐变）
  android/app/src/main/res/mipmap-*/ic_launcher_foreground.png（自适应图标前景，透明底白色字形）
  android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml （自适应图标描述）
"""
import json
import os
import sys
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# ---- 配色（参照 iOS 18 系统图标渐变） ----
STOPS = [
    (0.00, (92, 200, 255)),   # #5CC8FF 亮天蓝
    (0.52, (46, 139, 255)),   # #2E8BFF 中蓝
    (1.00, (11, 92, 255)),    # #0B5CFF 宝石蓝
]

# ---- 几何（相对画布边长的比例） ----
SQ = 0.232       # 单个方块边长
GAP = 0.052      # 方块间距
RAD = 0.055      # 圆角半径
CORNER = 0.2237  # iOS 圆角遮罩比例（仅传统 Android 图标使用）


def lerp_color(t):
    t = min(max(t, 0.0), 1.0)
    for i in range(len(STOPS) - 1):
        t0, c0 = STOPS[i]
        t1, c1 = STOPS[i + 1]
        if t <= t1:
            k = 0.0 if t1 == t0 else (t - t0) / (t1 - t0)
            return tuple(int(round(c0[j] + (c1[j] - c0[j]) * k)) for j in range(3))
    return STOPS[-1][1]


def gradient(size):
    """对角渐变：左上亮 → 右下深，逐行填充（快，且 1024 级别足够平滑）。"""
    # 为消除色带，先在 1024 纵向逐行插值，再横向斜切
    img = Image.new('RGB', (size, size))
    px = img.load()
    # 对角方向 t = (0.30*x + 0.70*y)
    ax, ay = 0.30, 0.70
    for y in range(size):
        ty = ay * (y / (size - 1))
        for x in range(size):
            px[x, y] = lerp_color(ax * (x / (size - 1)) + ty)
    return img


def gradient_fast(size):
    """按行预计算 + 水平偏移实现对角渐变（比逐像素快 100 倍）。"""
    # 先做一条水平渐变带（256 级），再对每行按其起点 t 采样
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


def glyph_layer(size):
    """透明底上画 2×2 白色圆角方块，返回 RGBA（与 size 同大）。"""
    img = Image.new('RGBA', (size, size), (255, 255, 255, 0))
    d = ImageDraw.Draw(img)
    s = SQ * size
    g = GAP * size
    r = RAD * size
    total = 2 * s + g
    o = (size - total) / 2.0
    for row in range(2):
        for col in range(2):
            x0 = o + col * (s + g)
            y0 = o + row * (s + g)
            d.rounded_rectangle([x0, y0, x0 + s, y0 + s], radius=r, fill=(255, 255, 255, 255))
    return img


def mask_squircle(size):
    """squircle 近似：superellipse (|x|^n + |y|^n <= 1, n=5) 由 PIL 圆角矩形近似。"""
    m = Image.new('L', (size, size), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=int(round(CORNER * size)), fill=255)
    return m


def main():
    preview = '--preview' in sys.argv
    hi = 2048  # 2× 超采样

    bg_hi = gradient_fast(hi)
    fg_hi = glyph_layer(hi)

    # 满版母版（iOS 用）
    master_hi = bg_hi.copy()
    master_hi.paste(fg_hi, (0, 0), fg_hi)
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
    legacy = master_hi.convert('RGBA')
    legacy.putalpha(mask_squircle(hi))
    legacy = legacy.resize((1024, 1024), Image.LANCZOS)
    legacy_alpha = legacy
    legacy_dens = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
    res = os.path.join(ROOT, 'android/app/src/main/res')
    for d, px in legacy_dens.items():
        p = os.path.join(res, 'mipmap-' + d, 'ic_launcher.png')
        legacy_alpha.resize((px, px), Image.LANCZOS).save(p)
    print('Android legacy ic_launcher: %d 张' % len(legacy_dens))

    # ---------- Android 自适应图标（108dp 画布，前景透明底字形） ----------
    # 字形在 108dp 画布上保持与母版相同比例（落在 66dp 安全区内）
    # 前景字形缩到 0.84×，使其在 72dp 可见区内约占 63%（各类启动器裁切下都留有余量）
    fg = Image.new('RGBA', (1024, 1024), (255, 255, 255, 0))
    inner = fg_hi.resize((860, 860), Image.LANCZOS)
    fg.paste(inner, ((1024 - 860) // 2, (1024 - 860) // 2), inner)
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
        # 1024 母版另存一份到 tools/icon_preview
        master.save(os.path.join(out_dir, 'icon_1024_master.png'))
        # 自适应图标模拟（bg + fg 合成后按 72dp 可见区裁切）
        comp = bg.copy()
        comp.paste(fg, (0, 0), fg)
        v = int(1024 * 72 / 108)
        o = (1024 - v) // 2
        crop = comp.crop((o, o, o + v, o + v)).resize((360, 360), Image.LANCZOS).convert('RGBA')
        circ = Image.new('L', (360, 360), 0)
        ImageDraw.Draw(circ).ellipse([0, 0, 359, 359], fill=255)
        sqr = mask_squircle(360)
        adapt = Image.new('RGB', (1000, 440), (242, 242, 247))
        a = crop.copy(); a.putalpha(circ); adapt.paste(a, (70, 40), a)
        b = crop.copy(); b.putalpha(sqr); adapt.paste(b, (500, 40), b)
        adapt.save(os.path.join(out_dir, 'preview_adaptive.png'))
        print('preview ->', out_dir)

    print('done')


if __name__ == '__main__':
    main()
