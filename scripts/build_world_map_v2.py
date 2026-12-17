# -*- coding: utf-8 -*-
"""
生成《负岳》第一张地图 v2「山河三界图」：
- 三大区域（苍原 / 九霄 / 瀚海）由三幅独立重彩国风神话底图构成，色调与背景强对比
- 以水墨云海 + 金边祥云柔化交界，统一宣纸肌理、鎏金画框、题跋与神话地标注释
- 重制四枚关卡浮岛立绘（与三大区域配色一一对应），复用 2D 神兽负岳
- 输出：assets/world_map/world_map_bg.png、stage_*.png、renders/Map1_WorldMap_Showcase_v2.png

底图来源：assets/world_map/_realm_src/zone{1,2,3}_*.png（AI 绘制的三域重彩神话底图，已处理水印）
用法: python build_world_map_v2.py [bg|cards|showcase|all]
"""
import os
import sys
import math
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "world_map")
RENDER_DIR = os.path.join(ROOT, "renders")
SRC_DIR = os.path.join(OUT_DIR, "_realm_src")

W, H = 1920, 1080

FONT_XINGKA = r"C:\Windows\Fonts\STXINGKA.TTF"   # 行楷
FONT_LISHU = r"C:\Windows\Fonts\STLITI.TTF"      # 隶书
FONT_KAITI = r"C:\Windows\Fonts\STKAITI.TTF"     # 楷体
FONT_SONG = r"C:\Windows\Fonts\STSONG.TTF"       # 宋体
FONT_WEIBEI = r"C:\Windows\Fonts\STXINWEI.TTF"   # 新魏
FONT_HEITI = r"C:\Windows\Fonts\simhei.ttf"

GOLD = (238, 198, 112)
GOLD_LIGHT = (255, 232, 170)
GOLD_DEEP = (168, 120, 48)
INK = (24, 20, 18)

# 关卡节点锚点（与 Godot scripts/WorldMap2D.gd 的 STAGES.pos 同步）
STAGE_POSITIONS = [
    (322, 704),   # 第一关 · 苍原初辟（苍原·青绿）
    (1105, 704),  # 第二关 · 九霄星汉（九霄·星火）
    (1690, 708),  # 第三关 · 瀚海雪岳（瀚海·金雪）
    (980, 196),   # 终章 · 九州同辉（南天金阙）
]

# 神兽驻留偏移（相对关卡锚点，与 WorldMap2D.gd 的 bixi_offset 同步）
BIXI_OFFSETS = [(-140, -10), (118, -18), (128, -26), (-146, 20)]


def font(path, size):
    for cand in (path, FONT_KAITI, FONT_SONG, r"C:\Windows\Fonts\simkai.ttf", r"C:\Windows\Fonts\msyh.ttc"):
        if os.path.exists(cand):
            try:
                return ImageFont.truetype(cand, size)
            except Exception:
                continue
    return ImageFont.load_default()


def text_size(d, text, f):
    b = d.textbbox((0, 0), text, font=f)
    return b[2] - b[0], b[3] - b[1], b


def draw_centered(d, cx, cy, text, f, fill, stroke=None, stroke_w=0):
    tw, th, b = text_size(d, text, f)
    x = cx - tw / 2 - b[0]
    y = cy - th / 2 - b[1]
    if stroke is not None and stroke_w > 0:
        d.text((x, y), text, font=f, fill=fill, stroke_width=stroke_w, stroke_fill=stroke)
    else:
        d.text((x, y), text, font=f, fill=fill)
    return tw, th


def draw_vertical(d, cx, y0, text, f, fill, gap=4, stroke=None, stroke_w=0):
    """竖排文字，逐字居中堆叠；返回占用高度"""
    y = y0
    for ch in text:
        tw, th, b = text_size(d, ch, f)
        x = cx - tw / 2 - b[0]
        if stroke is not None and stroke_w > 0:
            d.text((x, y - b[1]), ch, font=f, fill=fill, stroke_width=stroke_w, stroke_fill=stroke)
        else:
            d.text((x, y - b[1]), ch, font=f, fill=fill)
        y += int(th + gap)
    return y - y0


def fbm_noise(h, w, scales=(12, 28, 64, 140), weights=(0.12, 0.22, 0.32, 0.34), seed=42):
    rng = np.random.default_rng(seed)
    acc = np.zeros((h, w), dtype=np.float32)
    for sc, wt in zip(scales, weights):
        gh = max(2, h // sc + 2)
        gw = max(2, w // sc + 2)
        grid = rng.random((gh, gw), dtype=np.float32)
        im = Image.fromarray((grid * 255).astype(np.uint8), mode="L").resize((w, h), Image.Resampling.BICUBIC)
        acc += (np.asarray(im, dtype=np.float32) / 255.0) * wt
    mn, mx = acc.min(), acc.max()
    return (acc - mn) / max(1e-6, mx - mn)


def smoothstep(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def paste_soft_ink_cloud(canvas, cx, cy, scale=1.0, color=(246, 239, 224), alpha=155, rim_gold=True):
    """柔和水墨晕染祥云（带鎏金云头与细卷云丝线）"""
    bw, bh = int(280 * scale), int(160 * scale)
    if bw < 16 or bh < 16:
        return
    sub = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sub)
    ox, oy = bw // 2, bh // 2 + int(8 * scale)
    blobs = [(-62, 12, 36), (-30, -8, 46), (10, -16, 50), (48, -4, 38), (74, 14, 28),
             (-12, 16, 40), (26, 16, 40), (-84, 20, 22), (92, 20, 20)]
    if rim_gold:
        for bx, by, br in blobs[:5]:
            sd.ellipse([ox + (bx - br) * scale, oy + (by - br * 0.68 - 3) * scale,
                        ox + (bx + br) * scale, oy + (by + br * 0.68 - 1) * scale],
                       fill=(246, 206, 128, int(alpha * 0.72)))
    for bx, by, br in blobs:
        sd.ellipse([ox + (bx - br) * scale, oy + (by - br * 0.68) * scale,
                    ox + (bx + br) * scale, oy + (by + br * 0.68) * scale], fill=(*color, alpha))
    sub = sub.filter(ImageFilter.GaussianBlur(radius=max(1.8, 3.2 * scale)))
    sd2 = ImageDraw.Draw(sub)
    for sx, sy, sr in [(-24, 4, 22), (16, 0, 26), (48, 8, 17)]:
        box = [ox + (sx - sr) * scale, oy + (sy - sr * 0.6) * scale, ox + (sx + sr) * scale, oy + (sy + sr * 0.6) * scale]
        sd2.arc(box, start=195, end=350, fill=(138, 114, 78, int(alpha * 0.45)), width=max(1, int(1.8 * scale)))
    canvas.alpha_composite(sub, (int(cx - bw // 2), int(cy - bh // 2)))


def draw_crisp_cloud_pedestal(draw, cx, cy, scale=1.0, fill=(249, 242, 226, 245), outline=(86, 74, 60, 195), gold=(244, 202, 118, 230)):
    """关卡浮岛脚下的精致祥云托座"""
    blobs = [(-56, 10, 34), (-26, -8, 42), (10, -12, 45), (44, -4, 36), (68, 12, 26), (-12, 15, 36), (24, 15, 36)]
    for bx, by, br in blobs:
        p = 3.2 * scale
        draw.ellipse([cx + (bx - br) * scale - p, cy + (by - br * 0.68) * scale - p,
                      cx + (bx + br) * scale + p, cy + (by + br * 0.68) * scale + p], fill=outline)
    for bx, by, br in blobs[:5]:
        p = 1.6 * scale
        draw.ellipse([cx + (bx - br) * scale - p, cy + (by - br * 0.68) * scale - p * 1.4,
                      cx + (bx + br) * scale + p, cy + (by + br * 0.68) * scale], fill=gold)
    for bx, by, br in blobs:
        draw.ellipse([cx + (bx - br) * scale, cy + (by - br * 0.68) * scale,
                      cx + (bx + br) * scale, cy + (by + br * 0.68) * scale], fill=fill)
    for sx, sy, sr in [(-24, 4, 20), (14, 1, 23), (44, 8, 15)]:
        draw.arc([cx + (sx - sr) * scale, cy + (sy - sr * 0.6) * scale,
                  cx + (sx + sr) * scale, cy + (sy + sr * 0.6) * scale],
                 start=195, end=352, fill=(146, 118, 76, 155), width=max(2, int(2.4 * scale)))


# ============================================================================
# 一、三域底图合成
# ============================================================================
ZONES = [
    dict(key="z1", file="zone1_cangyuan.png", vis=(0, 640), fit=(0, 670), anchor=(0.0, 0.42)),
    dict(key="z2", file="zone2_jiuxiao.png", vis=(640, 1320), fit=(612, 1350), anchor=(0.5, 0.0)),
    dict(key="z3", file="zone3_hanhai.png", vis=(1320, 1920), fit=(1290, 1920), anchor=(0.5, 0.5)),
]
SEAM1 = 640.0
SEAM2 = 1320.0
SEAM_AMP = 42.0
SEAM_HW = 18.0
WM_CROP_BOTTOM = 104  # 裁掉生成图右下角水印


def cover_fit(im, rw, rh, anchor=(0.5, 0.5)):
    iw, ih = im.size
    s = max(rw / iw, rh / ih)
    nw, nh = max(rw, int(round(iw * s))), max(rh, int(round(ih * s)))
    im2 = im.resize((nw, nh), Image.Resampling.LANCZOS)
    ox = int(round((nw - rw) * anchor[0]))
    oy = int(round((nh - rh) * anchor[1]))
    return im2.crop((ox, oy, ox + rw, oy + rh))


def seam_curve(base, phase, freq, amp=SEAM_AMP):
    """随山势蛇行蜿蜒的分界曲线（低频大摆幅 + 中频 + 高频细颤），避免垂直切线感"""
    ys = np.arange(H, dtype=np.float32)
    return (base + amp * (0.55 * np.sin(ys * freq * 0.62 + phase)
                          + 0.30 * np.sin(ys * freq * 1.72 + phase * 1.9 + 0.7)
                          + 0.15 * np.sin(ys * freq * 3.9 + phase * 0.6)))


def smooth_noise(h, w, cell_y, cell_x, seed):
    """低分辨率随机场双三次放大，得到柔和的云雾噪声（0..1）"""
    rng = np.random.default_rng(seed)
    gh, gw = max(2, h // cell_y + 2), max(2, w // cell_x + 2)
    g = (rng.random((gh, gw)) * 255).astype(np.uint8)
    im = Image.fromarray(g, "L").resize((w, h), Image.Resampling.BICUBIC)
    return np.asarray(im, dtype=np.float32) / 255.0


def compose_backdrop():
    xs = np.arange(W, dtype=np.float32)[None, :]
    b1 = seam_curve(SEAM1, 0.6, 0.0125)[:, None]
    b2 = seam_curve(SEAM2, 1.7, 0.0110)[:, None]

    # 边界毛笔晕散噪声：让融合边缘在 ±16px 内不规则羽化，像墨气洇开
    n_edge = (smooth_noise(H, W, 34, 60, 11) - 0.5) * 2.0 * 20.0
    n_edge2 = (smooth_noise(H, W, 30, 48, 23) - 0.5) * 2.0 * 20.0

    layers = []
    for z in ZONES:
        im = Image.open(os.path.join(SRC_DIR, z["file"])).convert("RGB")
        iw, ih = im.size
        im = im.crop((0, 0, iw, ih - WM_CROP_BOTTOM))
        fx0, fx1 = z["fit"]
        fitted = cover_fit(im, fx1 - fx0, H, z["anchor"]).convert("RGBA")
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        layer.paste(fitted, (fx0, 0))
        # 两侧以边缘像素外推铺满整幅，使融合完全由蜿蜒云缝蒙版支配，杜绝拟合矩形硬边
        la = np.asarray(layer).copy()
        if fx0 > 0:
            la[:, :fx0] = la[:, fx0:fx0 + 1]
        if fx1 < W:
            la[:, fx1:] = la[:, fx1 - 1:fx1]
        layers.append(Image.fromarray(la, "RGBA"))

    rgb = np.asarray(layers[0], dtype=np.float32)[:, :, :3].copy()

    l2 = np.asarray(layers[1], dtype=np.float32)
    t1 = (xs + n_edge - (b1 - SEAM_HW)) / (2 * SEAM_HW)
    t2 = (xs + n_edge2 - (b2 - SEAM_HW)) / (2 * SEAM_HW)
    a2 = smoothstep(t1) * (1.0 - smoothstep(t2))
    a2 = (a2 * (l2[:, :, 3] / 255.0))[:, :, None]
    rgb = rgb * (1 - a2) + l2[:, :, :3] * a2

    l3 = np.asarray(layers[2], dtype=np.float32)
    a3 = (smoothstep(t2) * (l3[:, :, 3] / 255.0))[:, :, None]
    rgb = rgb * (1 - a3) + l3[:, :, :3] * a3

    canvas = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    return canvas


def soften_seams(canvas):
    """在三域交界处晕染水墨云气：横向拉丝的柔雾 + 随高度明灭的云带，把硬切缝化为云海过渡"""
    arr = np.asarray(canvas, dtype=np.float32)[:, :, :3].copy()
    ys = np.arange(H, dtype=np.float32)
    xs = np.arange(W, dtype=np.float32)[None, :]

    # 横向云丝噪声（水平长、垂直窄 → 云浪拉丝感）
    wisp_a = smooth_noise(H, W, 26, 150, 101)
    wisp_b = smooth_noise(H, W, 9, 70, 131)
    wisp_c = smooth_noise(H, W, 54, 320, 151)
    wisp = np.clip(0.50 * wisp_a + 0.28 * wisp_b + 0.22 * wisp_c, 0.0, 1.0)

    for base, phase, freq, warm, seed in ((SEAM1, 0.6, 0.0125, 0, 3), (SEAM2, 1.7, 0.0110, 1, 9)):
        b = seam_curve(base, phase, freq)[:, None]
        # 沿高度起伏的云带包络（有的高度云浓、有的高度云淡）
        env = (0.50 + 0.30 * np.sin(ys * 0.0102 + phase * 2.3) + 0.20 * np.sin(ys * 0.0251 + seed * 1.7)
               + 0.30 * np.exp(-((ys - 70.0) / 150.0) ** 2) + 0.22 * np.exp(-((ys - 1020.0) / 120.0) ** 2))
        env = np.clip(env, 0.0, 1.0) ** 1.25
        env = env[:, None]
        sigma = (32.0 + 12.0 * np.sin(ys * 0.0074 + phase * 1.3 + seed) + 6.0 * np.sin(ys * 0.021 + seed))[:, None]
        fog = np.exp(-((xs - b) / sigma) ** 2)
        # 云丝拉丝调制：让雾气成缕成团，而非均匀光带
        streak = np.clip((wisp - 0.28) / 0.52, 0.0, 1.0)
        a = np.clip(0.92 * fog * env * (0.16 + 0.84 * streak), 0.0, 0.80)
        col = np.array([255, 240, 214] if warm else [252, 244, 228], dtype=np.float32)
        a3 = a[:, :, None]
        arr = arr * (1 - a3) + col * a3

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def grade_and_frame(canvas):
    """整卷统一：宣纸纤维颗粒 + 四周压暗 + 鎏金画框"""
    n = fbm_noise(H, W, scales=(3, 8, 24, 70), weights=(0.30, 0.30, 0.24, 0.16), seed=2026)
    grain = 1.0 + (n - 0.5) * 0.085
    arr = np.asarray(canvas, dtype=np.float32)[:, :, :3] * grain[:, :, None]

    # 暗角（四角压暗约 22%，边缘微压）
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    dx = (xx / W - 0.5) * 2.0
    dy = (yy / H - 0.5) * 2.0
    r = np.sqrt((dx * 0.92) ** 2 + (dy * 0.92) ** 2)
    vig = 1.0 - 0.24 * smoothstep((r - 0.62) / 0.78)
    arr *= vig[:, :, None]

    out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(out)

    # 外黑边（模拟卷轴装裱）
    d.rectangle([0, 0, W - 1, H - 1], outline=(16, 13, 12, 255), width=10)
    # 鎏金双线
    d.rectangle([12, 12, W - 13, H - 13], outline=(206, 162, 86, 225), width=4)
    d.rectangle([21, 21, W - 22, H - 22], outline=(240, 208, 132, 130), width=2)
    # 四角如意云头
    for cx, cy, fx, fy in ((21, 21, 1, 1), (W - 22, 21, -1, 1), (21, H - 22, 1, -1), (W - 22, H - 22, -1, -1)):
        _corner_ornament(d, cx, cy, fx, fy)
    # 上下边中点菱花
    for mx, my in ((W // 2, 12), (W // 2, H - 13), (12, H // 2), (W - 13, H // 2)):
        _diamond(d, mx, my, 9, (240, 208, 132, 230))
    return out


def _diamond(d, cx, cy, r, fill, outline=None):
    pts = [(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)]
    d.polygon(pts, fill=fill, outline=outline)


def _corner_ornament(d, cx, cy, fx, fy):
    """回纹 + 云卷角花，fx/fy 为朝内方向"""
    col = (240, 208, 132, 215)
    col2 = (240, 208, 132, 140)
    # 方回纹
    p = [(cx, cy + fy * 26), (cx + fx * 26, cy + fy * 26), (cx + fx * 80, cy + fy * 26)]
    d.line(p, fill=col, width=3)
    p2 = [(cx + fx * 26, cy), (cx + fx * 26, cy + fy * 14), (cx + fx * 50, cy + fy * 14)]
    d.line(p2, fill=col, width=3)
    p3 = [(cx + fx * 52, cy + fy * 26), (cx + fx * 52, cy + fy * 10), (cx + fx * 66, cy + fy * 10)]
    d.line(p3, fill=col2, width=2)
    # 云卷
    bx = cx + fx * 96
    by = cy + fy * 26
    box = [bx - 12, by - 12, bx + 12, by + 12]
    d.arc(box, 0, 320, fill=col, width=3)


def _text_layer():
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


def composite_with_shadow(canvas, layer, blur=5, shadow_alpha=0.7, offset=(0, 3)):
    a = layer.split()[3].point(lambda v: int(v * shadow_alpha))
    sh = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    sh.putalpha(a)
    if blur > 0:
        sh = sh.filter(ImageFilter.GaussianBlur(blur))
    canvas.alpha_composite(sh, offset)
    canvas.alpha_composite(layer)


# ---------------- 题跋 / 区域题名 / 地标注释 ----------------
def draw_title_block(canvas):
    """左上角题跋：负岳朱印 + 山河三界图 + 三域色标"""
    layer = _text_layer()
    d = ImageDraw.Draw(layer)
    x0, y0, w, h = 26, 24, 404, 112
    # 阴影
    d.rounded_rectangle([x0 + 4, y0 + 5, x0 + w + 4, y0 + h + 5], radius=14, fill=(0, 0, 0, 110))
    # 墨底
    d.rounded_rectangle([x0, y0, x0 + w, y0 + h], radius=14, fill=(18, 15, 20, 216), outline=(232, 190, 108, 235), width=3)
    d.rounded_rectangle([x0 + 7, y0 + 7, x0 + w - 7, y0 + h - 7], radius=10, outline=(190, 144, 74, 150), width=1)
    # 朱印
    sx, sy, ss = x0 + 16, y0 + 22, 68
    d.rounded_rectangle([sx, sy, sx + ss, sy + ss], radius=8, fill=(158, 36, 28, 248), outline=(250, 214, 136, 245), width=2)
    d.rounded_rectangle([sx + 5, sy + 5, sx + ss - 5, sy + ss - 5], radius=5, outline=(255, 224, 160, 110), width=1)
    fs = font(FONT_XINGKA, 27)
    draw_centered(d, sx + ss / 2, sy + 19, "负", fs, (255, 240, 208, 255))
    draw_centered(d, sx + ss / 2, sy + 48, "岳", fs, (255, 240, 208, 255))
    # 主标题
    ft = font(FONT_XINGKA, 42)
    tx = x0 + 98
    d.text((tx + 2, y0 + 15 + 2), "山河三界图", font=ft, fill=(0, 0, 0, 170))
    d.text((tx, y0 + 15), "山河三界图", font=ft, fill=(255, 235, 182, 255))
    # 副题
    fsub = font(FONT_KAITI, 16)
    d.text((tx + 2, y0 + 66), "负岳 · 三界迁徙录", font=fsub, fill=(236, 214, 172, 235))
    # 三域色标
    fchip = font(FONT_KAITI, 14)
    chips = [("苍原·青绿", (86, 190, 148)), ("九霄·星火", (255, 128, 66)), ("瀚海·金雪", (244, 190, 92)), ("金阙·终章", (255, 224, 150))]
    cx = tx + 2
    cy = y0 + 91
    for label, col in chips:
        d.ellipse([cx, cy + 5, cx + 10, cy + 15], fill=(*col, 255), outline=(20, 16, 14, 220))
        d.text((cx + 14, cy), label, font=fchip, fill=(240, 230, 212, 240))
        tw, _, _ = text_size(d, label, fchip)
        cx += 14 + tw + 16
    composite_with_shadow(canvas, layer, blur=6, shadow_alpha=0.55, offset=(0, 3))


def draw_realm_title(canvas, cx, top, big, subtitle, seal_char, accent, ribbon=(126, 92)):
    """区域大标题：水墨竖幅 + 行楷大字 + 朱印小章 + 横排副题"""
    layer = _text_layer()
    d = ImageDraw.Draw(layer)
    rw, rh = ribbon

    # 水墨笔触竖幅：多层模糊椭圆叠加成不规则的墨条
    ink = Image.new("RGBA", (rw + 36, rh + 30), (0, 0, 0, 0))
    di = ImageDraw.Draw(ink)
    di.rounded_rectangle([18, 8, 18 + rw, 8 + rh], radius=26, fill=(14, 13, 18, 150))
    di.rounded_rectangle([22, 16, 18 + rw - 4, 8 + rh - 8], radius=20, fill=(14, 13, 18, 96))
    ink = ink.filter(ImageFilter.GaussianBlur(7))
    layer.alpha_composite(ink, (int(cx - (rw + 36) / 2), int(top - 8)))

    # 行楷大字竖排
    fb = font(FONT_XINGKA, 80)
    total = len(big) * 80 + (len(big) - 1) * 4
    y = top + (rh - total) / 2 - 16
    draw_vertical(d, cx, y, big, fb, (255, 238, 188, 255), gap=4, stroke=(30, 18, 10, 220), stroke_w=3)

    # 朱印小章
    ss = 32
    sy = top + rh - 14
    d.rounded_rectangle([cx - ss / 2, sy, cx + ss / 2, sy + ss], radius=5, fill=(*accent, 250), outline=(252, 222, 150, 235), width=2)
    fseal = font(FONT_KAITI, 21)
    draw_centered(d, cx, sy + ss / 2 - 1, seal_char, fseal, (255, 244, 220, 255))

    # 横排副题
    fsub = font(FONT_KAITI, 20)
    sy2 = sy + ss + 12
    d.rounded_rectangle([cx - 88, sy2 - 3, cx + 88, sy2 + 27], radius=15, fill=(16, 14, 18, 150))
    draw_centered(d, cx, sy2 + 12, subtitle, fsub, (248, 232, 196, 250), stroke=(20, 14, 10, 200), stroke_w=2)
    composite_with_shadow(canvas, layer, blur=5, shadow_alpha=0.6, offset=(0, 3))


def draw_landmark_tag(canvas, cx, top, text, accent=(236, 196, 112), dark=(18, 15, 18)):
    """神话地标竖签：暗底金边 + 金色菱形标 + 竖排楷字"""
    f = font(FONT_KAITI, 19)
    h = len(text) * 23 + 26
    w = 36
    layer = _text_layer()
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle([cx - w / 2, top, cx + w / 2, top + h], radius=11, fill=(*dark, 176), outline=(*accent, 200), width=2)
    _diamond(d, cx, top + 12, 5, (*accent, 245))
    draw_vertical(d, cx, top + 22, text, f, (252, 236, 198, 255), gap=2)
    composite_with_shadow(canvas, layer, blur=4, shadow_alpha=0.65, offset=(0, 2))


def build_world_map_background():
    canvas = compose_backdrop()
    canvas = soften_seams(canvas)
    canvas = grade_and_frame(canvas)

    # 三域题名（位于各域左上角，避开主体奇观）
    draw_realm_title(canvas, 112, 404, "苍原", "第一域 · 人间青绿", "人", (34, 122, 96))
    draw_realm_title(canvas, 706, 70, "九霄", "第二域 · 天界星火", "天", (46, 52, 150))
    draw_realm_title(canvas, 1410, 74, "瀚海", "第三域 · 西极金雪", "西", (164, 86, 34))

    # 神话地标注释
    tags = [
        # 苍原
        (250, 300, "天山瑶池"), (558, 24, "扶桑神木"), (592, 600, "白浮水车"),
        # 九霄
        (800, 30, "南天门"), (1132, 118, "银河"), (1006, 456, "昆仑仙宫"), (1282, 372, "朱雀"),
        # 瀚海
        (1482, 34, "不周山"), (1672, 286, "九层佛塔"), (1466, 684, "月牙泉"),
    ]
    for cx, top, text in tags:
        draw_landmark_tag(canvas, cx, top, text)

    draw_title_block(canvas)

    out_p = os.path.join(OUT_DIR, "world_map_bg.png")
    canvas.save(out_p, "PNG")
    print("Saved bg:", out_p, canvas.size)
    return canvas


# ============================================================================
# 二、关卡浮岛立绘 v2（与三域配色一一对应）
# ============================================================================
def _grad_rgba(w, h, top, bot):
    t = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None, None]
    arr = np.array(top, dtype=np.float32)[None, None, :] * (1 - t) + np.array(bot, dtype=np.float32)[None, None, :] * t
    arr = np.broadcast_to(arr, (h, w, 3)).astype(np.uint8)
    return Image.fromarray(arr, "RGB").convert("RGBA")


def _ellipse_mask(w, h, box):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).ellipse(box, fill=255)
    return m


def load_building_miniature(name, target_size):
    p = os.path.join(ROOT, "assets", "city", "isometric", name)
    im = Image.open(p).convert("RGBA")
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    im.thumbnail((target_size, target_size), Image.Resampling.LANCZOS)
    im = ImageEnhance.Color(im).enhance(1.02)
    im = ImageEnhance.Contrast(im).enhance(1.06)
    return im


THEME = {
    "grass": dict(glow=(84, 214, 160, 120), ring=(24, 104, 82, 255), rim=(140, 224, 180, 255),
                  sky_top=(255, 250, 232), sky_bot=(196, 234, 206), line=(32, 86, 70, 220),
                  ground=(96, 172, 118, 255), ground_line=(34, 78, 56, 235),
                  accent=(24, 116, 90), plaque=(16, 52, 42, 250), ped=(252, 246, 232, 246),
                  ped_line=(84, 70, 52, 195), ped_gold=(244, 206, 124, 235), stele=124, bldg=("Baifu.png", 306)),
    "sky": dict(glow=(255, 132, 64, 120), ring=(22, 26, 84, 255), rim=(132, 104, 214, 255),
                sky_top=(16, 22, 70), sky_bot=(66, 40, 118), line=(240, 208, 130, 230),
                ground=(238, 116, 66, 255), ground_line=(128, 40, 32, 240),
                accent=(52, 56, 150), plaque=(18, 22, 64, 250), ped=(253, 210, 172, 246),
                ped_line=(116, 62, 46, 200), ped_gold=(255, 208, 130, 240), stele=152, bldg=("Yunjian.png", 316)),
    "desert": dict(glow=(255, 186, 84, 120), ring=(150, 84, 30, 255), rim=(250, 204, 124, 255),
                   sky_top=(255, 234, 190), sky_bot=(250, 206, 150), line=(120, 70, 30, 220),
                   ground=(226, 166, 84, 255), ground_line=(122, 78, 34, 240),
                   accent=(158, 76, 30), plaque=(58, 34, 18, 250), ped=(253, 238, 204, 246),
                   ped_line=(96, 72, 48, 200), ped_gold=(250, 208, 120, 240), stele=176, bldg=("Yudeng-Day.png", 300)),
    "free": dict(glow=(255, 214, 120, 130), ring=(132, 30, 26, 255), rim=(255, 220, 132, 255),
                 sky_top=(64, 22, 38), sky_bot=(168, 60, 36), line=(252, 220, 150, 235),
                 ground=(70, 140, 118, 255), ground_line=(232, 186, 96, 245),
                 accent=(160, 42, 32), plaque=(120, 36, 28, 250), ped=(254, 240, 208, 246),
                 ped_line=(96, 70, 44, 200), ped_gold=(250, 208, 120, 240), stele=198, bldg=None),
}


def build_stage_standee(filename, stage_tag, stage_name, theme):
    th = THEME[theme]
    SS = 2
    Wc, Hc = 430 * SS, 390 * SS
    im = Image.new("RGBA", (Wc, Hc), (0, 0, 0, 0))
    cx, cy = Wc // 2, int(Hc * 0.46)

    # 0. 浮岛投影（让立绘从繁复底图上“浮”起来）
    sh = Image.new("RGBA", (Wc, Hc), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([cx - 208, cy - 168, cx + 208, cy + 196], fill=(0, 0, 0, 130))
    sh = sh.filter(ImageFilter.GaussianBlur(16))
    im.alpha_composite(sh, (0, 14))

    # 1. 外发光
    gl = Image.new("RGBA", (Wc, Hc), (0, 0, 0, 0))
    ImageDraw.Draw(gl).ellipse([cx - 252, cy - 238, cx + 252, cy + 206], fill=th["glow"])
    gl = gl.filter(ImageFilter.GaussianBlur(14))
    im.alpha_composite(gl)

    d = ImageDraw.Draw(im)
    # 2. 主环与高光金边
    d.ellipse([cx - 206, cy - 196, cx + 206, cy + 166], fill=th["ring"])
    d.ellipse([cx - 206, cy - 196, cx + 206, cy + 166], outline=th["rim"], width=6)
    d.ellipse([cx - 194, cy - 184, cx + 194, cy + 154], outline=(255, 240, 200, 90), width=2)

    # 3. 内盘（天象/天色渐变）
    inner_box = [cx - 176, cy - 166, cx + 176, cy + 136]
    grad = _grad_rgba(Wc, Hc, th["sky_top"], th["sky_bot"])
    mask = _ellipse_mask(Wc, Hc, inner_box)
    im.paste(grad, (0, 0), mask)
    d = ImageDraw.Draw(im)

    # 4. 各域天象与地貌衬底
    if theme == "grass":
        for sx, sy, sr in [(-108, -124, 26)]:
            d.ellipse([cx + sx - sr - 8, cy + sy - sr - 8, cx + sx + sr + 8, cy + sy + sr + 8], fill=(255, 196, 120, 80))
            d.ellipse([cx + sx - sr, cy + sy - sr, cx + sx + sr, cy + sy + sr], fill=(226, 70, 44, 255))
        for bx, by, bw in [(-40, -150, 54), (60, -132, 44), (-128, -84, 40)]:
            d.ellipse([cx + bx - bw, cy + by - bw * 0.32, cx + bx + bw, cy + by + bw * 0.32], fill=(255, 252, 240, 150))
        d.polygon([(cx - 168, cy + 36), (cx - 84, cy - 92), (cx - 12, cy + 36)], fill=(52, 124, 116, 250), outline=th["line"])
        d.polygon([(cx - 84, cy - 92), (cx - 12, cy + 36), (cx - 40, cy + 36), (cx - 70, cy - 30)], fill=(96, 176, 148, 235))
        d.polygon([(cx - 6, cy + 36), (cx + 74, cy - 118), (cx + 166, cy + 36)], fill=(38, 100, 106, 250), outline=th["line"])
        d.polygon([(cx + 74, cy - 118), (cx + 166, cy + 36), (cx + 106, cy + 36), (cx + 52, cy - 36)], fill=(84, 158, 142, 235))
        d.polygon([(cx - 96, cy - 66), (cx - 84, cy - 92), (cx - 66, cy - 58), (cx - 78, cy - 68)], fill=(238, 248, 246, 240))
        d.polygon([(cx + 60, cy - 96), (cx + 74, cy - 118), (cx + 92, cy - 90), (cx + 78, cy - 100)], fill=(238, 248, 246, 240))
    elif theme == "sky":
        rng = random.Random(2026)
        for _ in range(34):
            sx = rng.uniform(-160, 160)
            sy = rng.uniform(-150, 96)
            if (sx / 172.0) ** 2 + ((sy - 8) / 160.0) ** 2 > 1.0:
                continue
            sr = rng.choice([2, 2, 3, 3, 4])
            d.ellipse([cx + sx - sr, cy + sy - sr, cx + sx + sr, cy + sy + sr], fill=(255, 240, 190, rng.randint(150, 245)))
        pts = [(-130, -92), (-86, -128), (-30, -118), (20, -142), (74, -120), (128, -104)]
        d.line([(cx + px, cy + py) for px, py in pts], fill=(250, 212, 132, 190), width=3)
        for px, py in pts:
            d.ellipse([cx + px - 6, cy + py - 6, cx + px + 6, cy + py + 6], fill=(255, 236, 168, 245))
        mx, my = cx + 108, cy - 128
        d.ellipse([mx - 30, my - 30, mx + 30, my + 30], fill=(255, 234, 168, 70))
        d.ellipse([mx - 20, my - 20, mx + 20, my + 20], fill=(252, 240, 204, 255))
        d.ellipse([mx - 6, my - 24, mx + 28, my + 8], fill=th["sky_top"])
    else:  # desert & free
        if theme == "desert":
            d.ellipse([cx - 112, cy - 60, cx - 28, cy + 24], fill=(255, 178, 84, 90))
            d.ellipse([cx - 96, cy - 44, cx - 44, cy + 8], fill=(236, 104, 48, 255))
        for px, pw, ph in [(cx - 82, 110, 158), (cx + 74, 118, 172), (cx - 2, 104, 196)]:
            d.polygon([(px - pw, cy + 34), (px, cy - ph), (px + pw, cy + 34)], fill=(70, 108, 148, 255), outline=(34, 52, 74, 235))
            # 背光面（右侧深蓝）与受光棱线
            d.polygon([(px, cy - ph), (px + pw, cy + 34), (px + pw * 0.24, cy + 34), (px + pw * 0.14, cy - ph * 0.3)], fill=(48, 82, 122, 240))
            d.line([(px, cy - ph), (px + pw * 0.14, cy - ph * 0.2), (px - pw * 0.1, cy + 34)], fill=(176, 204, 232, 130), width=3)
            # 积雪披肩（不规则雪线 + 冷影）
            d.polygon([(px - pw * 0.42, cy - ph + ph * 0.42), (px, cy - ph), (px + pw * 0.42, cy - ph + ph * 0.42),
                       (px + pw * 0.20, cy - ph + ph * 0.53), (px + pw * 0.04, cy - ph + ph * 0.47),
                       (px - pw * 0.16, cy - ph + ph * 0.56), (px - pw * 0.26, cy - ph + ph * 0.50)], fill=(250, 252, 255, 252))
            d.polygon([(px, cy - ph), (px + pw * 0.42, cy - ph + ph * 0.42), (px + pw * 0.20, cy - ph + ph * 0.53),
                       (px + pw * 0.04, cy - ph + ph * 0.47)], fill=(206, 224, 244, 230))

    # 5. 地面台地
    d.ellipse([cx - 200, cy + 6, cx + 200, cy + 104], fill=th["ground"], outline=th["ground_line"], width=4)
    if theme == "free":
        d.arc([cx - 190, cy + 12, cx + 190, cy + 98], 200, 340, fill=(255, 226, 150, 150), width=4)

    # 6. 建筑微缩
    if theme == "free":
        b1 = load_building_miniature("Yunjian.png", 236)
        b2 = load_building_miniature("Yudeng.png", 250)
        im.alpha_composite(b1, (cx - b1.width + 16, cy - b1.height // 2 - 8))
        im.alpha_composite(b2, (cx - 22, cy - b2.height // 2 - 16))
    else:
        bname, bs = th["bldg"]
        b = load_building_miniature(bname, bs)
        im.alpha_composite(b, (cx - b.width // 2 - 18, cy - b.height // 2 - 20))

    # 7. 逐关增高的【负岳】神碑
    d = ImageDraw.Draw(im)
    stele_h = th["stele"]
    sx = cx + 86
    sy_bot = cy + 58
    sy_top = sy_bot - stele_h
    d.ellipse([sx - 40, sy_top - 26, sx + 40, sy_bot + 12], fill=(255, 218, 118, 86))
    d.rectangle([sx - 20, sy_top, sx + 20, sy_bot], fill=(56, 64, 76, 255), outline=(250, 208, 112, 255), width=4)
    d.polygon([(sx - 31, sy_top), (sx, sy_top - 28), (sx + 31, sy_top)], fill=(242, 190, 84, 255), outline=(92, 58, 22, 240))
    sf = font(FONT_XINGKA, 29)
    draw_centered(d, sx, sy_top + 28, "负", sf, (255, 234, 152, 255))
    draw_centered(d, sx, sy_top + 63, "岳", sf, (255, 234, 152, 255))

    # 8. 祥云托座
    draw_crisp_cloud_pedestal(d, cx - 94, cy + 114, scale=1.45, fill=th["ped"], outline=th["ped_line"], gold=th["ped_gold"])
    draw_crisp_cloud_pedestal(d, cx + 94, cy + 114, scale=1.45, fill=th["ped"], outline=th["ped_line"], gold=th["ped_gold"])
    draw_crisp_cloud_pedestal(d, cx, cy + 134, scale=1.68, fill=th["ped"], outline=th["ped_line"], gold=th["ped_gold"])

    # 9. 鎏金朱漆匾额
    pw, ph = 340, 84
    px0, py0 = cx - pw // 2, Hc - ph - 20
    d.rounded_rectangle([px0 + 5, py0 + 7, px0 + pw + 5, py0 + ph + 7], radius=18, fill=(12, 10, 10, 150))
    d.rounded_rectangle([px0, py0, px0 + pw, py0 + ph], radius=18, fill=th["plaque"], outline=(240, 196, 108, 255), width=5)
    d.rounded_rectangle([px0 + 9, py0 + 9, px0 + pw - 9, py0 + ph - 9], radius=13, outline=(196, 150, 80, 185), width=2)
    tag_f = font(FONT_KAITI, 23)
    tb = d.textbbox((0, 0), stage_tag, font=tag_f)
    tw = tb[2] - tb[0]
    d.rounded_rectangle([cx - tw / 2 - 20, py0 - 19, cx + tw / 2 + 20, py0 + 17], radius=11,
                        fill=(*th["accent"], 252), outline=(248, 212, 134, 255), width=3)
    draw_centered(d, cx, py0, stage_tag, tag_f, (255, 246, 220, 255))
    name_f = font(FONT_XINGKA, 46)
    draw_centered(d, cx, py0 + 47, stage_name, name_f, (255, 238, 190, 255))

    out = im.resize((Wc // SS, Hc // SS), Image.Resampling.LANCZOS)
    path = os.path.join(OUT_DIR, filename)
    out.save(path, "PNG")
    print("Saved standee:", path)
    return out


def build_all_cards():
    cards = [
        build_stage_standee("stage_1_grassland.png", "第一关", "苍原初辟", "grass"),
        build_stage_standee("stage_2_highsky.png", "第二关", "九霄星汉", "sky"),
        build_stage_standee("stage_3_desertsnow.png", "第三关", "瀚海雪岳", "desert"),
        build_stage_standee("stage_4_freeplay.png", "终章 · 自由经营", "九州同辉", "free"),
    ]
    return cards


# ============================================================================
# 三、合成定妆大图
# ============================================================================
def build_showcase_poster(bg, standees, bixi_idle, bixi_jump):
    comp = bg.copy()
    for img, (x, y) in zip(standees, STAGE_POSITIONS):
        comp.alpha_composite(img, (x - img.width // 2, y - int(img.height * 0.56)))

    # 神兽驻留于第一关立绘左侧云阶 + 跃向第二关的动态残影
    (sx, sy), (ox, oy) = STAGE_POSITIONS[0], BIXI_OFFSETS[0]
    comp.alpha_composite(bixi_idle, (sx + ox - bixi_idle.width // 2, sy + oy - bixi_idle.height // 2))

    # 第一关 → 第二关的金色虚线跃迁弧与小踏云（暗示神兽腾跃方向，不遮挡底图）
    p0 = np.array([440.0, 652.0]); p1 = np.array([1040.0, 652.0]); pk = np.array([740.0, 396.0])
    arc = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    da = ImageDraw.Draw(arc)
    n = 30
    for i in range(n):
        u = (i + 0.5) / n
        px = (1 - u) ** 2 * p0[0] + 2 * (1 - u) * u * pk[0] + u ** 2 * p1[0]
        py = (1 - u) ** 2 * p0[1] + 2 * (1 - u) * u * pk[1] + u ** 2 * p1[1]
        if i % 2 == 0:
            r = 4.2 - 1.4 * abs(u - 0.5)
            da.ellipse([px - r, py - r, px + r, py + r], fill=(255, 232, 168, 185))
    comp.alpha_composite(arc)
    for u, sc, col, al in ((0.16, 0.42, (255, 244, 224), 150), (0.36, 0.36, (255, 236, 200), 135),
                           (0.62, 0.36, (255, 236, 200), 135), (0.82, 0.42, (255, 244, 224), 150)):
        px = (1 - u) ** 2 * p0[0] + 2 * (1 - u) * u * pk[0] + u ** 2 * p1[0]
        py = (1 - u) ** 2 * p0[1] + 2 * (1 - u) * u * pk[1] + u ** 2 * p1[1]
        paste_soft_ink_cloud(comp, px, py + 14, scale=sc, color=col, alpha=al, rim_gold=False)

    d = ImageDraw.Draw(comp)
    f_tip = font(FONT_KAITI, 22)
    tip = "当前驻留：【第一关 · 苍原初辟】  |  点击任意关卡立绘，2D 神兽踏云跃迁，三域山河任其纵横"
    tb = d.textbbox((0, 0), tip, font=f_tip)
    tw = tb[2] - tb[0]
    bar_w, bar_h = tw + 84, 52
    bx, by = (W - bar_w) // 2, H - bar_h - 30
    d.rounded_rectangle([bx, by, bx + bar_w, by + bar_h], radius=26, fill=(30, 24, 22, 228), outline=(228, 184, 100, 240), width=2)
    draw_centered(d, W // 2, by + bar_h // 2, tip, f_tip, (252, 238, 206, 248))

    out_p = os.path.join(RENDER_DIR, "Map1_WorldMap_Showcase_v2.png")
    comp.convert("RGB").save(out_p, "PNG")
    print("Saved showcase:", out_p)
    return comp


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "all"
    if mode in ("bg", "all"):
        build_world_map_background()
    if mode in ("cards", "all"):
        build_all_cards()
    if mode in ("showcase", "all"):
        import build_world_map_assets as legacy
        legacy.OUT_DIR = OUT_DIR
        b_idle = legacy.build_bixi_2d_cartoon("bixi_2d_idle.png", jumping=False)
        b_jump = legacy.build_bixi_2d_cartoon("bixi_2d_jump.png", jumping=True)
        legacy.build_fx_sprites()
        cards = [Image.open(os.path.join(OUT_DIR, n)).convert("RGBA") for n in
                 ("stage_1_grassland.png", "stage_2_highsky.png", "stage_3_desertsnow.png", "stage_4_freeplay.png")]
        bg = Image.open(os.path.join(OUT_DIR, "world_map_bg.png")).convert("RGBA")
        build_showcase_poster(bg, cards, b_idle, b_jump)
