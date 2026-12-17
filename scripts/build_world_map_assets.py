# -*- coding: utf-8 -*-
"""
生成《负岳》第一张地图（2D 水墨神话史诗风大世界选关地图）精修版全套高清资源：
- 采用宋元青绿水墨长卷宣纸晕染 + 柔边水墨云雾 + 星宿天河 + 瀚海雪岳
- 关卡浮岛立绘融合精致东方古建实景水墨化缩影（呼应3D营城建筑）+《造梦西游》式云托仙岛与鎏金匾额
- 2D 卡通水墨神兽“负岳”角色采用有机衔接的四肢肩胯、龙颈弧线与水墨设色渐变（支持朝向自动翻转）
- 所有文字均采用 textbbox 像素级居中，零重叠、构图疏密有致
"""

import os
import math
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(ROOT, "assets", "world_map")
RENDER_DIR = os.path.join(ROOT, "renders")
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(RENDER_DIR, exist_ok=True)

FONT_CALLIGRAPHY = r"C:\Windows\Fonts\STXINGKA.TTF"
FONT_LISHU = r"C:\Windows\Fonts\STLITI.TTF"
FONT_KAITI = r"C:\Windows\Fonts\STKAITI.TTF"
FONT_SONGTI = r"C:\Windows\Fonts\STSONG.TTF"


def get_font(path, size):
    for candidate in [path, FONT_KAITI, FONT_SONGTI, r"C:\Windows\Fonts\simkai.ttf", r"C:\Windows\Fonts\msyh.ttc"]:
        if os.path.exists(candidate):
            try:
                return ImageFont.truetype(candidate, size)
            except Exception:
                continue
    return ImageFont.load_default()


def draw_centered_text(draw, cx, cy, text, font, fill):
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    draw.text((cx - tw / 2 - bbox[0], cy - th / 2 - bbox[1]), text, font=font, fill=fill)
    return tw, th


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


def paste_soft_ink_cloud(canvas, cx, cy, scale=1.0, color=(246, 239, 224), alpha=155, rim_gold=True):
    """在独立图层绘制柔和水墨晕染祥云，避免生硬矢量黑边"""
    bw, bh = int(280 * scale), int(160 * scale)
    if bw < 16 or bh < 16:
        return
    sub = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sub)
    ox, oy = bw // 2, bh // 2 + int(8 * scale)
    blobs = [
        (-62, 12, 36), (-30, -8, 46), (10, -16, 50), (48, -4, 38), (74, 14, 28),
        (-12, 16, 40), (26, 16, 40), (-84, 20, 22), (92, 20, 20)
    ]
    if rim_gold:
        for bx, by, br in blobs[:5]:
            sd.ellipse([
                ox + (bx - br) * scale, oy + (by - br * 0.68 - 3) * scale,
                ox + (bx + br) * scale, oy + (by + br * 0.68 - 1) * scale
            ], fill=(246, 206, 128, int(alpha * 0.75)))
    for bx, by, br in blobs:
        sd.ellipse([
            ox + (bx - br) * scale, oy + (by - br * 0.68) * scale,
            ox + (bx + br) * scale, oy + (by + br * 0.68) * scale
        ], fill=(*color, alpha))
    sub = sub.filter(ImageFilter.GaussianBlur(radius=max(1.8, 3.2 * scale)))
    # 叠加纤细水墨卷云丝线
    sd2 = ImageDraw.Draw(sub)
    for sx, sy, sr in [(-24, 4, 22), (16, 0, 26), (48, 8, 17)]:
        box = [ox + (sx - sr) * scale, oy + (sy - sr * 0.6) * scale, ox + (sx + sr) * scale, oy + (sy + sr * 0.6) * scale]
        sd2.arc(box, start=195, end=350, fill=(138, 114, 78, int(alpha * 0.45)), width=max(1, int(1.8 * scale)))
    canvas.alpha_composite(sub, (int(cx - bw // 2), int(cy - bh // 2)))


def draw_crisp_cloud_pedestal(draw, cx, cy, scale=1.0, fill=(249, 242, 226, 245), outline=(86, 74, 60, 195), gold=(244, 202, 118, 230)):
    """用于关卡浮岛和神兽脚下的精致祥云托座"""
    blobs = [
        (-56, 10, 34), (-26, -8, 42), (10, -12, 45), (44, -4, 36), (68, 12, 26),
        (-12, 15, 36), (24, 15, 36)
    ]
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


def draw_crane(draw, x, y, s=1.0, flip=False):
    d = -1 if flip else 1
    wing1 = [(x, y), (x - 18 * s * d, y - 22 * s), (x - 34 * s * d, y - 12 * s), (x - 12 * s * d, y - 4 * s)]
    wing2 = [(x + 4 * s * d, y - 2 * s), (x + 14 * s * d, y - 24 * s), (x + 28 * s * d, y - 18 * s), (x + 12 * s * d, y - 4 * s)]
    body = [(x - 16 * s * d, y + 4 * s), (x, y - 3 * s), (x + 22 * s * d, y - 6 * s), (x + 10 * s * d, y + 3 * s)]
    draw.polygon(wing1, fill=(248, 244, 236, 225), outline=(45, 48, 52, 185))
    draw.polygon(wing2, fill=(238, 234, 224, 215), outline=(45, 48, 52, 185))
    draw.polygon(body, fill=(52, 56, 60, 215))
    draw.ellipse([x + 19 * s * d - 2 * s, y - 8 * s, x + 19 * s * d + 2 * s, y - 4 * s], fill=(196, 56, 42, 220))


def draw_mountain_range(base_rgba, y_base, amp, seed, color_top, color_bot, snow_cap=False, x_range=(0, 1920), ink_edge=True):
    w, h = base_rgba.size
    rng = random.Random(seed)
    xs = np.arange(w, dtype=np.float32)
    curve = np.full(w, float(y_base), dtype=np.float32)
    for freq, weight in [(0.0032, 0.50), (0.0085, 0.28), (0.021, 0.14), (0.052, 0.08)]:
        ph = rng.uniform(0, math.tau)
        curve -= np.abs(np.sin(xs * freq + ph)) * amp * weight
        curve += np.cos(xs * freq * 1.37 + ph * 0.7) * amp * weight * 0.35

    x0, x1 = x_range
    mask_x = np.ones(w, dtype=np.float32)
    fade = 180.0
    if x0 > 0:
        mask_x *= np.clip((xs - x0) / fade, 0.0, 1.0)
    if x1 < w:
        mask_x *= np.clip((x1 - xs) / fade, 0.0, 1.0)
    curve = y_base - (y_base - curve) * mask_x

    arr = np.zeros((h, w, 4), dtype=np.uint8)
    ys = np.arange(h, dtype=np.float32)[:, None]
    top = curve[None, :]
    span = np.maximum(18.0, (y_base + amp * 0.55) - top)
    t = np.clip((ys - top) / span, 0.0, 1.0)
    inside = (ys >= top) & (mask_x[None, :] > 0.01)

    for c in range(3):
        col = color_top[c] * (1.0 - t) + color_bot[c] * t
        arr[:, :, c] = np.where(inside, np.clip(col, 0, 255), 0).astype(np.uint8)
    alpha_fade = (1.0 - np.clip((ys - (y_base + amp * 0.18)) / (amp * 0.78 + 45.0), 0.0, 1.0)) * mask_x[None, :]
    arr[:, :, 3] = np.where(inside, np.clip((color_top[3] * (1.0 - t * 0.35)) * alpha_fade, 0, 255), 0).astype(np.uint8)

    if snow_cap:
        snow_mask = inside & (t < 0.28)
        snow_blend = np.clip((0.28 - t) / 0.28, 0.0, 1.0) ** 0.78
        for c, sv in enumerate((246, 249, 252)):
            arr[:, :, c] = np.where(snow_mask, np.clip(arr[:, :, c] * (1 - snow_blend * 0.85) + sv * snow_blend * 0.85, 0, 255), arr[:, :, c]).astype(np.uint8)

    layer = Image.fromarray(arr, mode="RGBA")
    if ink_edge:
        d = ImageDraw.Draw(layer)
        pts = [(int(x), int(curve[x])) for x in range(max(0, x0), min(w, x1), 3) if mask_x[x] > 0.08]
        if len(pts) > 2:
            edge_col = (242, 246, 250, 165) if snow_cap else (44, 50, 54, 115)
            d.line(pts, fill=edge_col, width=2)
    return Image.alpha_composite(base_rgba, layer)


# 关卡节点在 1920x1080 大地图上的标准锚点（与 Godot WorldMap2D.gd 完全同步）
STAGE_POSITIONS = [
    (360, 748),   # 第一关 · 苍原初辟
    (935, 365),   # 第二关 · 九霄星汉
    (1455, 680),  # 第三关 · 瀚海雪岳
    (1615, 255),  # 自由经营 · 九州同辉
]


def build_world_map_background():
    W, H = 1920, 1080
    scroll_path = os.path.join(ROOT, "assets", "maps", "scroll.png")
    scroll = Image.open(scroll_path).convert("RGBA")
    scroll_fit = scroll.resize((W, int(H * 0.84)), Image.Resampling.LANCZOS)

    n1 = fbm_noise(H, W, scales=(6, 18, 48, 120), seed=11)
    n2 = fbm_noise(H, W, scales=(24, 72, 160), seed=77)
    paper = np.zeros((H, W, 4), dtype=np.float32)
    paper[:, :, 0] = 233 + (n1 - 0.5) * 20 + (n2 - 0.5) * 14
    paper[:, :, 1] = 219 + (n1 - 0.5) * 18 + (n2 - 0.5) * 12
    paper[:, :, 2] = 191 + (n1 - 0.5) * 16 + (n2 - 0.5) * 10
    paper[:, :, 3] = 255
    canvas = Image.fromarray(np.clip(paper, 0, 255).astype(np.uint8), mode="RGBA")

    scroll_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    scroll_soft = ImageEnhance.Color(scroll_fit).enhance(0.92)
    s_arr = np.asarray(scroll_soft, dtype=np.float32)
    sy = np.linspace(0, 1, s_arr.shape[0])[:, None]
    s_arr[:, :, 3] = np.clip(np.minimum(sy / 0.24, 1.0) * 212.0, 0, 255)
    scroll_layer.paste(Image.fromarray(s_arr.astype(np.uint8), "RGBA"), (0, H - scroll_fit.height))
    canvas = Image.alpha_composite(canvas, scroll_layer)

    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)

    # 中上：第二关【九霄星汉】深邃水墨星穹 + 火烧云霞光
    sky_dist = np.sqrt(((xx - 945.0) / 730.0) ** 2 + ((yy - 135.0) / 415.0) ** 2)
    sky_mask = np.clip(1.16 - sky_dist, 0.0, 1.0) ** 1.38 * (0.74 + 0.26 * n2)
    sky_layer = np.zeros((H, W, 4), dtype=np.float32)
    sky_layer[:, :, 0] = 24 + 28 * n1
    sky_layer[:, :, 1] = 39 + 42 * n2
    sky_layer[:, :, 2] = 72 + 52 * n1
    sky_layer[:, :, 3] = np.clip(sky_mask * 232.0, 0, 255)
    canvas = Image.alpha_composite(canvas, Image.fromarray(sky_layer.astype(np.uint8), "RGBA"))

    sunset_layer = np.zeros((H, W, 4), dtype=np.float32)
    band = np.exp(-(((sky_dist - 0.80) / 0.25) ** 2)) * np.clip((585.0 - yy) / 260.0, 0.0, 1.0) * (0.58 + 0.62 * n1)
    sunset_layer[:, :, 0] = 234 + 20 * n2
    sunset_layer[:, :, 1] = 114 + 58 * n1
    sunset_layer[:, :, 2] = 64 + 44 * (1.0 - n1)
    sunset_layer[:, :, 3] = np.clip(band * 190.0, 0, 255)
    canvas = Image.alpha_composite(canvas, Image.fromarray(sunset_layer.astype(np.uint8), "RGBA"))

    # 星辰与二十八宿金线
    star_img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(star_img)
    rng = random.Random(2026)
    for _ in range(230):
        sx = rng.randint(190, 1730)
        sy = rng.randint(24, 430)
        m = float(sky_mask[sy, sx])
        if m < 0.18:
            continue
        r = rng.choice([1.0, 1.2, 1.6, 2.3, 3.1])
        alpha = int(min(248, m * rng.randint(175, 295)))
        col = rng.choice([(255, 243, 198, alpha), (255, 214, 142, alpha), (205, 232, 255, alpha)])
        sd.ellipse([sx - r, sy - r, sx + r, sy + r], fill=col)
        if r >= 2.2:
            sd.line([(sx - r * 3.2, sy), (sx + r * 3.2, sy)], fill=(255, 236, 178, alpha // 2), width=1)
            sd.line([(sx, sy - r * 3.2), (sx, sy + r * 3.2)], fill=(255, 236, 178, alpha // 2), width=1)

    for pts in [
        [(520, 110), (568, 128), (612, 154), (656, 174), (674, 218), (728, 224), (748, 180)],
        [(1145, 92), (1198, 118), (1256, 108), (1308, 140), (1368, 128), (1412, 166)],
        [(795, 86), (852, 72), (912, 92), (968, 78), (1024, 108)],
    ]:
        sd.line(pts, fill=(246, 206, 126, 130), width=2)
        for px, py in pts:
            sd.ellipse([px - 4, py - 4, px + 4, py + 4], fill=(255, 238, 176, 238))
            sd.ellipse([px - 8, py - 8, px + 8, py + 8], outline=(246, 198, 110, 95), width=1)
    canvas = Image.alpha_composite(canvas, star_img)

    # 左下苍原青绿晕染 & 右侧瀚海大漠雪峰
    g_dist = np.sqrt(((xx - 350.0) / 600.0) ** 2 + ((yy - 825.0) / 380.0) ** 2)
    g_mask = np.clip(1.12 - g_dist, 0.0, 1.0) ** 1.2 * (0.65 + 0.35 * n1)
    grass_layer = np.zeros((H, W, 4), dtype=np.float32)
    grass_layer[:, :, 0] = 82 + 42 * n2
    grass_layer[:, :, 1] = 148 + 42 * n1
    grass_layer[:, :, 2] = 112 + 28 * n2
    grass_layer[:, :, 3] = np.clip(g_mask * 135.0, 0, 255)
    canvas = Image.alpha_composite(canvas, Image.fromarray(grass_layer.astype(np.uint8), "RGBA"))

    d_dist = np.sqrt(((xx - 1560.0) / 570.0) ** 2 + ((yy - 750.0) / 410.0) ** 2)
    d_mask = np.clip(1.15 - d_dist, 0.0, 1.0) ** 1.15 * (0.7 + 0.3 * n2)
    dune_wave = 0.5 + 0.5 * np.sin(xx * 0.028 + yy * 0.045 + n1 * 3.5)
    desert_layer = np.zeros((H, W, 4), dtype=np.float32)
    desert_layer[:, :, 0] = 218 + 26 * dune_wave
    desert_layer[:, :, 1] = 166 + 28 * dune_wave
    desert_layer[:, :, 2] = 94 + 22 * dune_wave
    desert_layer[:, :, 3] = np.clip(d_mask * 165.0, 0, 255)
    canvas = Image.alpha_composite(canvas, Image.fromarray(desert_layer.astype(np.uint8), "RGBA"))

    # 雪峰群与青绿山峦
    canvas = draw_mountain_range(canvas, y_base=495, amp=190, seed=301,
                                 color_top=(88, 122, 148, 222), color_bot=(175, 168, 152, 155),
                                 snow_cap=True, x_range=(1160, 1920), ink_edge=True)
    canvas = draw_mountain_range(canvas, y_base=560, amp=140, seed=309,
                                 color_top=(108, 140, 162, 205), color_bot=(198, 174, 134, 140),
                                 snow_cap=True, x_range=(1240, 1920), ink_edge=True)
    canvas = draw_mountain_range(canvas, y_base=805, amp=88, seed=412,
                                 color_top=(216, 164, 88, 182), color_bot=(182, 130, 66, 118),
                                 snow_cap=False, x_range=(1160, 1920), ink_edge=False)
    canvas = draw_mountain_range(canvas, y_base=655, amp=130, seed=108,
                                 color_top=(62, 120, 106, 188), color_bot=(132, 166, 130, 112),
                                 snow_cap=False, x_range=(0, 740), ink_edge=True)

    # 柔边水墨祥云与火烧霞云晕染
    for cx, cy, sc in [(615, 365, 1.15), (755, 425, 0.95), (1120, 400, 1.12), (1255, 335, 0.9)]:
        paste_soft_ink_cloud(canvas, cx, cy, scale=sc, color=(248, 172, 118), alpha=158, rim_gold=True)

    for cx, cy, sc in [
        (135, 535, 1.15), (565, 650, 0.95), (845, 615, 1.12),
        (1145, 555, 0.95), (1785, 510, 1.05), (1750, 905, 1.18),
        (155, 935, 1.12), (890, 920, 1.15)
    ]:
        paste_soft_ink_cloud(canvas, cx, cy, scale=sc, color=(248, 241, 226), alpha=165, rim_gold=True)

    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)

    # 四个神话史诗风背景小地标（精选无遮挡位置，丰富世界观）
    lore_font = get_font(FONT_KAITI, 20)
    lore_landmarks = [
        (215, 355, "不周断柱", "buzhou"),
        (555, 255, "天山瑶池", "tianshan"),
        (1265, 215, "昆仑仙阙", "kunlun"),
        (1195, 845, "流沙古渡", "liusha"),
    ]
    for lx, ly, ltitle, kind in lore_landmarks:
        paste_soft_ink_cloud(overlay, lx, ly + 18, scale=0.68, color=(245, 237, 220), alpha=195, rim_gold=True)
        if kind == "buzhou":
            od.polygon([(lx - 18, ly + 14), (lx - 8, ly - 48), (lx + 10, ly - 40), (lx + 4, ly + 14)],
                       fill=(84, 76, 70, 215), outline=(42, 38, 35, 225))
            od.polygon([(lx + 12, ly - 44), (lx + 24, ly - 60), (lx + 30, ly - 46), (lx + 18, ly - 34)],
                       fill=(212, 146, 76, 215))
        elif kind == "tianshan":
            od.polygon([(lx - 34, ly + 12), (lx - 10, ly - 40), (lx + 14, ly + 12)], fill=(96, 142, 168, 215))
            od.polygon([(lx - 10, ly - 40), (lx - 21, ly - 17), (lx + 2, ly - 17)], fill=(248, 250, 252, 235))
            od.ellipse([lx - 26, ly + 2, lx + 28, ly + 16], fill=(78, 186, 182, 225), outline=(235, 248, 248, 195))
        elif kind == "kunlun":
            od.rectangle([lx - 22, ly - 16, lx + 22, ly + 8], fill=(158, 62, 50, 215))
            od.polygon([(lx - 34, ly - 14), (lx, ly - 30), (lx + 34, ly - 14)], fill=(46, 102, 108, 230), outline=(236, 196, 118, 190))
            od.polygon([(lx - 25, ly - 26), (lx, ly - 40), (lx + 25, ly - 26)], fill=(46, 102, 108, 230), outline=(236, 196, 118, 190))
        elif kind == "liusha":
            od.ellipse([lx - 38, ly - 6, lx + 38, ly + 16], fill=(212, 162, 80, 205), outline=(108, 158, 152, 185))
            od.rectangle([lx - 5, ly - 28, lx + 5, ly + 4], fill=(88, 82, 74, 215))
        bbox = od.textbbox((0, 0), ltitle, font=lore_font)
        tw = bbox[2] - bbox[0]
        od.rounded_rectangle([lx - tw / 2 - 12, ly + 24, lx + tw / 2 + 12, ly + 50], radius=8,
                             fill=(244, 234, 212, 208), outline=(132, 108, 76, 175), width=1)
        draw_centered_text(od, lx, ly + 37, ltitle, lore_font, (62, 52, 44, 235))

    # 仙鹤点缀
    draw_crane(od, 685, 255, s=0.92, flip=False)
    draw_crane(od, 728, 232, s=0.70, flip=False)
    draw_crane(od, 1145, 258, s=0.84, flip=True)

    # 迁徙古道与《造梦西游》式祥云踏石轨迹
    routes = [
        (STAGE_POSITIONS[0], STAGE_POSITIONS[1], -110),
        (STAGE_POSITIONS[1], STAGE_POSITIONS[2], -85),
        (STAGE_POSITIONS[2], STAGE_POSITIONS[3], 55),
    ]
    for (x0, y0), (x1, y1), bend in routes:
        mx = (x0 + x1) * 0.5 + (y1 - y0) * 0.10
        my = (y0 + y1) * 0.5 + bend
        steps_n = 12
        pts = []
        for i in range(steps_n + 1):
            t = i / steps_n
            bx = (1 - t) ** 2 * x0 + 2 * (1 - t) * t * mx + t ** 2 * x1
            by = (1 - t) ** 2 * y0 + 2 * (1 - t) * t * my + t ** 2 * y1
            pts.append((bx, by))
        for i in range(len(pts) - 1):
            if i % 2 == 0:
                od.line([pts[i], pts[i + 1]], fill=(196, 148, 72, 180), width=4)
        for i in range(2, steps_n - 1, 2):
            px, py = pts[i]
            od.ellipse([px - 22, py - 8, px + 22, py + 11], fill=(92, 74, 48, 125))
            od.ellipse([px - 20, py - 10, px + 20, py + 7], fill=(250, 239, 212, 232), outline=(198, 152, 78, 215), width=2)
            od.arc([px - 12, py - 6, px + 12, py + 3], 190, 350, fill=(186, 142, 74, 175), width=2)

    canvas = Image.alpha_composite(canvas, overlay)

    # 宣纸古典暗角与双线边框
    vig = np.zeros((H, W, 4), dtype=np.float32)
    edge_d = np.minimum(np.minimum(xx, W - xx) / 135.0, np.minimum(yy, H - yy) / 105.0)
    vig[:, :, 0], vig[:, :, 1], vig[:, :, 2] = 58, 44, 30
    vig[:, :, 3] = (np.clip(1.0 - edge_d, 0.0, 1.0) ** 1.8) * 112.0
    canvas = Image.alpha_composite(canvas, Image.fromarray(vig.astype(np.uint8), "RGBA"))

    fd = ImageDraw.Draw(canvas)
    fd.rectangle([18, 18, W - 19, H - 19], outline=(78, 64, 48, 195), width=3)
    fd.rectangle([28, 28, W - 29, H - 29], outline=(172, 136, 80, 160), width=1)

    # 左上角卷首题签（加宽留白，朱砂方印居右绝不压字）
    fd.rounded_rectangle([50, 46, 552, 166], radius=12, fill=(245, 235, 214, 228), outline=(126, 98, 64, 215), width=2)
    fd.rounded_rectangle([56, 52, 546, 160], radius=9, outline=(196, 158, 96, 155), width=1)
    title_f = get_font(FONT_CALLIGRAPHY, 52)
    sub_f = get_font(FONT_KAITI, 20)
    fd.text((74, 58), "负岳 · 山河行纪", font=title_f, fill=(38, 32, 28, 248))
    fd.text((78, 124), "点选关卡胜景 · 神兽踏云迁徙入城", font=sub_f, fill=(96, 78, 58, 238))
    # 朱砂印章独立置于右侧 (482, 62)
    sx0, sy0 = 482, 62
    fd.rounded_rectangle([sx0, sy0, sx0 + 48, sy0 + 48], radius=5, fill=(172, 48, 34, 238))
    seal_f = get_font(FONT_LISHU, 19)
    draw_centered_text(fd, sx0 + 24, sy0 + 14, "山河", seal_f, (252, 238, 208, 248))
    draw_centered_text(fd, sx0 + 24, sy0 + 34, "永固", seal_f, (252, 238, 208, 248))

    out_path = os.path.join(OUT_DIR, "world_map_bg.png")
    canvas.save(out_path, "PNG")
    print("Saved:", out_path)
    return canvas


def load_building_miniature(name, target_size):
    """读取项目已有的高精度等距建筑渲染图并柔化为水墨设色微缩仙岛地标"""
    p = os.path.join(ROOT, "assets", "city", "isometric", name)
    im = Image.open(p).convert("RGBA")
    # 裁剪有效非透明区域
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    im.thumbnail((target_size, target_size), Image.Resampling.LANCZOS)
    im = ImageEnhance.Color(im).enhance(0.94)
    im = ImageEnhance.Contrast(im).enhance(1.05)
    return im


def build_stage_standee(filename, stage_tag, stage_name, theme):
    """
    2x 超采样关卡浮岛立绘（融合真实3D古建微缩奇观+水墨山岳光轮+《造梦西游》云托仙岛+鎏金匾额）
    """
    SS = 2
    W, H = 430 * SS, 390 * SS
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = W // 2, int(H * 0.46)

    halo_cols = {
        "grass": [(138, 206, 172, 56), (240, 228, 190, 148), (88, 152, 128, 195)],
        "sky": [(248, 142, 86, 75), (30, 48, 88, 228), (248, 202, 114, 225)],
        "desert": [(238, 186, 102, 72), (246, 232, 196, 158), (198, 146, 76, 205)],
        "free": [(252, 214, 124, 92), (54, 116, 114, 195), (246, 196, 98, 238)],
    }[theme]
    d.ellipse([cx - 240, cy - 228, cx + 240, cy + 195], fill=halo_cols[0])
    d.ellipse([cx - 198, cy - 188, cx + 198, cy + 158], fill=halo_cols[1], outline=halo_cols[2], width=6)
    d.ellipse([cx - 182, cy - 172, cx + 182, cy + 142], outline=(255, 240, 196, 130), width=2)

    # 后景山水天象衬底
    if theme == "grass":
        d.polygon([(cx - 165, cy + 35), (cx - 72, cy - 125), (cx + 22, cy + 38)], fill=(72, 134, 118, 245), outline=(38, 62, 56, 220))
        d.polygon([(cx - 18, cy + 38), (cx + 76, cy - 142), (cx + 168, cy + 40)], fill=(56, 112, 104, 245), outline=(38, 62, 56, 220))
        d.ellipse([cx - 210, cy + 8, cx + 210, cy + 104], fill=(96, 168, 118, 255), outline=(44, 78, 56, 235), width=4)
        bldg = load_building_miniature("Baifu.png", 290)
        im.alpha_composite(bldg, (cx - bldg.width // 2 - 22, cy - bldg.height // 2 - 18))
    elif theme == "sky":
        for sx, sy, sr in [(-125, -118, 5), (-82, -145, 4), (96, -132, 6), (135, -90, 4), (48, -155, 5)]:
            d.ellipse([cx + sx - sr, cy + sy - sr, cx + sx + sr, cy + sy + sr], fill=(255, 240, 178, 250))
        d.line([(cx - 125, cy - 118), (cx - 82, cy - 145), (cx + 48, cy - 155), (cx + 96, cy - 132), (cx + 135, cy - 90)],
               fill=(250, 212, 132, 175), width=3)
        d.ellipse([cx - 210, cy + 10, cx + 210, cy + 104], fill=(238, 116, 70, 255), outline=(142, 48, 38, 235), width=4)
        bldg = load_building_miniature("Yunjian.png", 295)
        im.alpha_composite(bldg, (cx - bldg.width // 2 - 14, cy - bldg.height // 2 - 18))
    elif theme == "desert":
        for px, pw, ph in [(cx - 76, 120, 172), (cx + 76, 126, 184), (cx + 2, 114, 206)]:
            d.polygon([(px - pw, cy + 34), (px, cy - ph), (px + pw, cy + 34)], fill=(88, 124, 152, 255), outline=(40, 56, 72, 230))
            d.polygon([(px - pw * 0.44, cy - ph + ph * 0.44), (px, cy - ph), (px + pw * 0.44, cy - ph + ph * 0.44),
                       (px + pw * 0.12, cy - ph + ph * 0.56), (px - pw * 0.16, cy - ph + ph * 0.52)],
                      fill=(248, 251, 255, 250))
        d.ellipse([cx - 212, cy + 10, cx + 212, cy + 106], fill=(224, 168, 86, 255), outline=(136, 92, 42, 235), width=4)
        bldg = load_building_miniature("Yudeng-Day.png", 285)
        im.alpha_composite(bldg, (cx - bldg.width // 2 - 18, cy - bldg.height // 2 - 20))
    else:
        d.ellipse([cx - 212, cy + 10, cx + 212, cy + 106], fill=(86, 156, 130, 255), outline=(224, 178, 92, 245), width=5)
        b1 = load_building_miniature("Yunjian.png", 220)
        b2 = load_building_miniature("Yudeng.png", 235)
        im.alpha_composite(b1, (cx - b1.width + 12, cy - b1.height // 2 - 4))
        im.alpha_composite(b2, (cx - 24, cy - b2.height // 2 - 14))

    # 右侧耸立发光【负岳】神碑标识（随关卡逐级增高）
    d = ImageDraw.Draw(im)
    stele_h = {"grass": 122, "sky": 152, "desert": 176, "free": 198}[theme]
    sx = cx + 88
    sy_bot = cy + 56
    sy_top = sy_bot - stele_h
    d.ellipse([sx - 38, sy_top - 22, sx + 38, sy_bot + 10], fill=(255, 218, 118, 78))
    d.rectangle([sx - 20, sy_top, sx + 20, sy_bot], fill=(62, 74, 82, 255), outline=(248, 204, 108, 255), width=4)
    d.polygon([(sx - 30, sy_top), (sx, sy_top - 28), (sx + 30, sy_top)], fill=(238, 184, 78, 255), outline=(92, 58, 22, 240))
    sf = get_font(FONT_CALLIGRAPHY, 30)
    draw_centered_text(d, sx, sy_top + 28, "负", sf, (255, 232, 148, 255))
    draw_centered_text(d, sx, sy_top + 64, "岳", sf, (255, 232, 148, 255))

    # 浮岛底部环抱祥云托座
    cloud_fill = (252, 202, 152, 245) if theme == "sky" else (249, 242, 226, 246)
    draw_crisp_cloud_pedestal(d, cx - 92, cy + 114, scale=1.45, fill=cloud_fill)
    draw_crisp_cloud_pedestal(d, cx + 92, cy + 114, scale=1.45, fill=cloud_fill)
    draw_crisp_cloud_pedestal(d, cx, cy + 134, scale=1.68, fill=cloud_fill)

    # 关卡名鎏金朱漆牌匾（像素级居中）
    pw, ph = 336, 82
    px0, py0 = cx - pw // 2, H - ph - 20
    d.rounded_rectangle([px0 + 5, py0 + 7, px0 + pw + 5, py0 + ph + 7], radius=18, fill=(24, 18, 14, 135))
    plaque_bg = (40, 34, 32, 248) if theme != "free" else (126, 40, 30, 248)
    d.rounded_rectangle([px0, py0, px0 + pw, py0 + ph], radius=18, fill=plaque_bg, outline=(236, 190, 104, 255), width=5)
    d.rounded_rectangle([px0 + 9, py0 + 9, px0 + pw - 9, py0 + ph - 9], radius=13, outline=(188, 142, 74, 180), width=2)

    tag_f = get_font(FONT_KAITI, 23)
    tb = d.textbbox((0, 0), stage_tag, font=tag_f)
    tw = tb[2] - tb[0]
    d.rounded_rectangle([cx - tw / 2 - 20, py0 - 18, cx + tw / 2 + 20, py0 + 16], radius=11,
                        fill=(168, 50, 36, 252), outline=(246, 208, 128, 255), width=3)
    draw_centered_text(d, cx, py0 - 1, stage_tag, tag_f, (255, 244, 214, 255))

    name_f = get_font(FONT_CALLIGRAPHY, 44)
    draw_centered_text(d, cx, py0 + 46, stage_name, name_f, (255, 236, 186, 255))

    out = im.resize((W // SS, H // SS), Image.Resampling.LANCZOS)
    path = os.path.join(OUT_DIR, filename)
    out.save(path, "PNG")
    print("Saved:", path)
    return out


def build_bixi_2d_cartoon(filename, jumping=False):
    """
    2D 卡通水墨神话神兽“负岳”（默认朝右迎接迁徙前路，Godot 中往回跳时自动水平翻转）：
    四肢肩胯与龟甲裙边自然有机相连，背驮青山松柏与发光负岳石碑，神态威严又灵动！
    """
    SS = 2
    W, H = 310 * SS, 270 * SS
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx, cy = W // 2 - 18, H // 2 + (8 if jumping else 22)
    ink = (34, 38, 42, 255)

    # 1. 脚下祥云托座
    if not jumping:
        draw_crisp_cloud_pedestal(d, cx + 10, cy + 92, scale=1.65, fill=(250, 243, 226, 236))
    else:
        draw_crisp_cloud_pedestal(d, cx - 42, cy + 98, scale=1.12, fill=(255, 238, 200, 195))

    # 2. 远侧后足、前足与卷云石尾（先画于龟甲后层，自然衔接入身体）
    # 石尾（朝左后方卷起）
    tail_y = cy + (4 if jumping else 18)
    d.polygon([
        (cx - 110, cy + 16), (cx - 172, tail_y - 18), (cx - 184, tail_y + 4),
        (cx - 156, tail_y + 28), (cx - 104, cy + 40)
    ], fill=(78, 102, 106, 255), outline=ink)

    # 远侧双足（从壳下自然伸出柱状石腿）
    for lx, ly in [(cx - 58, cy + (46 if jumping else 54)), (cx + 68, cy + (42 if jumping else 54))]:
        d.rounded_rectangle([lx - 26, cy + 8, lx + 26, ly + 28], radius=22, fill=(72, 92, 96, 255), outline=ink, width=6)

    # 3. 龟背微缩青绿山水、迎客松与发光【负岳】石碑
    d.polygon([(cx - 88, cy - 32), (cx - 46, cy - 112), (cx + 4, cy - 32)], fill=(54, 114, 108, 255), outline=ink)
    d.polygon([(cx - 24, cy - 34), (cx + 22, cy - 126), (cx + 68, cy - 34)], fill=(68, 138, 124, 255), outline=ink)
    for px, py, pr in [(cx - 68, cy - 96, 24), (cx - 88, cy - 86, 19), (cx - 50, cy - 84, 18)]:
        d.ellipse([px - pr, py - pr * 0.62, px + pr, py + pr * 0.62], fill=(56, 128, 86, 255), outline=ink, width=4)

    bx0, by0 = cx - 18, cy - 174
    d.ellipse([bx0 - 26, by0 - 20, bx0 + 70, by0 + 110], fill=(255, 216, 116, 92))
    d.rectangle([bx0, by0, bx0 + 44, by0 + 106], fill=(60, 72, 80, 255), outline=(248, 204, 106, 255), width=5)
    d.polygon([(bx0 - 10, by0), (bx0 + 22, by0 - 26), (bx0 + 54, by0)], fill=(240, 186, 78, 255), outline=ink)
    bf = get_font(FONT_CALLIGRAPHY, 28)
    draw_centered_text(d, bx0 + 22, by0 + 30, "负", bf, (255, 234, 152, 255))
    draw_centered_text(d, bx0 + 22, by0 + 66, "岳", bf, (255, 234, 152, 255))

    # 4. 龙颈与威严灵动的2D卡通龙首（朝右 +X，与身体胸甲浑然一体）
    hx, hy = cx + 148, cy - (24 if jumping else 10)
    # 饱满弧形龙颈与胸甲过渡
    d.polygon([
        (cx + 76, cy + 44), (cx + 88, cy - 18), (hx - 24, hy - 22),
        (hx - 6, hy + 34), (cx + 106, cy + 48)
    ], fill=(104, 126, 124, 255), outline=ink)
    # 胸腹金色横甲纹
    for ny in range(int(cy + 4), int(cy + 38), 12):
        d.arc([cx + 88, ny - 6, hx - 10, ny + 10], 30, 150, fill=(236, 194, 106, 230), width=4)

    # 鎏金双龙角与白金龙鬃（向左上扬起）
    d.polygon([(hx - 14, hy - 34), (hx - 64, hy - 102), (hx - 40, hy - 52), (hx - 74, hy - 72), (hx - 34, hy - 24)],
              fill=(236, 184, 92, 255), outline=ink)
    for my_off in (-22, -4, 14):
        d.polygon([(hx - 24, hy + my_off), (hx - 74, hy + my_off - 14), (hx - 52, hy + my_off + 12)],
                  fill=(242, 235, 216, 255), outline=ink)

    # 5. 巨龟背甲（覆盖在龙颈根部与远侧腿之上，层次自然）
    shell_box = [cx - 128, cy - 66, cx + 114, cy + 72]
    d.pieslice(shell_box, start=176, end=364, fill=(66, 112, 114, 255), outline=ink, width=7)
    inner_box = [cx - 108, cy - 50, cx + 96, cy + 56]
    d.pieslice(inner_box, start=179, end=361, fill=(88, 138, 134, 255), outline=(238, 194, 104, 245), width=5)
    d.polygon([(cx - 40, cy - 40), (cx + 28, cy - 40), (cx + 52, cy - 2), (cx - 64, cy - 2)],
              fill=(74, 124, 122, 255), outline=(242, 198, 108, 240))
    d.ellipse([cx - 20, cy - 30, cx + 8, cy - 4], fill=(72, 198, 186, 255), outline=(255, 220, 128, 255), width=4)

    # 裙甲拱形肩窝与金边（带腿部拱口弧度，彻底告别“轮子感”！）
    d.rounded_rectangle([cx - 134, cy - 4, cx + 118, cy + 26], radius=15, fill=(102, 122, 118, 255), outline=ink, width=6)
    for rx in range(cx - 114, cx + 104, 36):
        d.arc([rx, cy + 2, rx + 26, cy + 20], 0, 180, fill=(242, 194, 98, 245), width=4)

    # 6. 近侧粗壮石腿（上端带肩甲护腕与躯干紧密咬合，下端平底三金爪踏在云上）
    fg_legs = [
        (cx - 76, cy + 14, -14 if jumping else 0),  # 后腿
        (cx + 52, cy + 14, 16 if jumping else 0),   # 前腿
    ]
    for lx, ly_top, swing in fg_legs:
        ly_bot = ly_top + (52 if jumping else 64)
        fx = lx + swing
        # 腿柱连肩窝多边形
        d.polygon([
            (lx - 26, ly_top), (lx + 26, ly_top),
            (fx + 32, ly_bot - 12), (fx + 28, ly_bot),
            (fx - 28, ly_bot), (fx - 32, ly_bot - 12)
        ], fill=(108, 130, 126, 255), outline=ink)
        d.line([(lx - 26, ly_top), (lx + 26, ly_top)], fill=(102, 122, 118, 255), width=5)
        # 膝甲金纹
        d.arc([fx - 20, ly_top + 14, fx + 20, ly_top + 32], 15, 165, fill=(238, 194, 102, 235), width=4)
        # 三枚圆润金石趾爪
        for c_off in (-16, 0, 16):
            d.pieslice([fx + c_off - 9, ly_bot - 15, fx + c_off + 9, ly_bot + 5], start=180, end=360,
                       fill=(244, 210, 140, 255), outline=ink, width=3)

    # 7. 龙首前景刻画
    d.ellipse([hx - 44, hy - 46, hx + 56, hy + 42], fill=(114, 138, 136, 255), outline=ink, width=6)
    d.ellipse([hx + 14, hy - 18, hx + 80, hy + 32], fill=(124, 148, 144, 255), outline=ink, width=6)
    d.arc([hx + 14, hy - 2, hx + 72, hy + 26], start=25, end=170, fill=ink, width=5)
    d.polygon([(hx + 38, hy + 21), (hx + 45, hy + 33), (hx + 52, hy + 20)], fill=(252, 248, 236, 255), outline=ink)
    # 琥珀神目
    d.ellipse([hx - 6, hy - 26, hx + 32, hy + 12], fill=(32, 24, 22, 255), outline=ink, width=4)
    d.ellipse([hx - 1, hy - 21, hx + 27, hy + 7], fill=(248, 170, 48, 255))
    d.ellipse([hx + 7, hy - 13, hx + 21, hy + 1], fill=(42, 26, 20, 255))
    d.ellipse([hx + 13, hy - 18, hx + 22, hy - 9], fill=(255, 250, 232, 255))
    d.polygon([(hx - 14, hy - 46), (hx + 38, hy - 28), (hx - 8, hy - 28)], fill=(242, 194, 96, 255), outline=ink)
    # 迎风飘逸金龙须
    d.line([(hx + 66, hy + 2), (hx + 108, hy - 16), (hx + 128, hy - 6)], fill=(248, 212, 126, 255), width=6)
    d.line([(hx + 62, hy + 13), (hx + 100, hy + 26), (hx + 122, hy + 18)], fill=(248, 212, 126, 255), width=5)

    out = im.resize((W // SS, H // SS), Image.Resampling.LANCZOS)
    path = os.path.join(OUT_DIR, filename)
    out.save(path, "PNG")
    print("Saved:", path)
    return out


def build_fx_sprites():
    im = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([12, 16, 244, 112], outline=(246, 198, 102, 225), width=6)
    d.ellipse([34, 28, 222, 100], outline=(56, 68, 72, 175), width=4)
    d.ellipse([62, 40, 194, 88], outline=(255, 232, 164, 165), width=3)
    im.save(os.path.join(OUT_DIR, "ink_ripple.png"), "PNG")

    cp = Image.new("RGBA", (180, 110), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cp)
    draw_crisp_cloud_pedestal(cd, 90, 56, scale=0.82, fill=(250, 242, 224, 235))
    cp.save(os.path.join(OUT_DIR, "cloud_step.png"), "PNG")


def build_showcase_poster(bg, standees, bixi_idle, bixi_jump):
    comp = bg.copy()
    for img, (x, y) in zip(standees, STAGE_POSITIONS):
        comp.alpha_composite(img, (x - img.width // 2, y - int(img.height * 0.56)))

    # 神兽驻留在第一关浮岛右侧云阶旁，不遮挡关卡立绘！
    sx, sy = STAGE_POSITIONS[0]
    comp.alpha_composite(bixi_idle, (sx + 135 - bixi_idle.width // 2, sy - 42 - bixi_idle.height // 2))

    # 跃向第二关的动态腾跃残影示意
    ghost = bixi_jump.copy()
    ga = np.asarray(ghost, dtype=np.float32)
    ga[:, :, 3] *= 0.62
    comp.alpha_composite(Image.fromarray(ga.astype(np.uint8), "RGBA"), (665 - ghost.width // 2, 468 - ghost.height // 2))

    d = ImageDraw.Draw(comp)
    f_tip = get_font(FONT_KAITI, 22)
    tip = "当前驻留：【第一关 · 苍原初辟】  |  点击任意关卡立绘，2D 神兽将踏云跃迁并开启对应关卡 3D 城邦"
    tb = d.textbbox((0, 0), tip, font=f_tip)
    tw = tb[2] - tb[0]
    bar_w, bar_h = tw + 84, 52
    bx, by = (1920 - bar_w) // 2, 1080 - bar_h - 32
    d.rounded_rectangle([bx, by, bx + bar_w, by + bar_h], radius=26, fill=(36, 30, 26, 226), outline=(224, 180, 98, 235), width=2)
    draw_centered_text(d, 1920 // 2, by + bar_h // 2, tip, f_tip, (252, 238, 206, 248))

    out_p = os.path.join(RENDER_DIR, "Map1_WorldMap_Showcase.png")
    comp.save(out_p, "PNG")
    print("Saved showcase:", out_p)


if __name__ == "__main__":
    bg = build_world_map_background()
    s1 = build_stage_standee("stage_1_grassland.png", "第一关", "苍原初辟", "grass")
    s2 = build_stage_standee("stage_2_highsky.png", "第二关", "九霄星汉", "sky")
    s3 = build_stage_standee("stage_3_desertsnow.png", "第三关", "瀚海雪岳", "desert")
    s4 = build_stage_standee("stage_4_freeplay.png", "自由经营", "九州同辉", "free")
    b_idle = build_bixi_2d_cartoon("bixi_2d_idle.png", jumping=False)
    b_jump = build_bixi_2d_cartoon("bixi_2d_jump.png", jumping=True)
    build_fx_sprites()
    build_showcase_poster(bg, [s1, s2, s3, s4], b_idle, b_jump)
