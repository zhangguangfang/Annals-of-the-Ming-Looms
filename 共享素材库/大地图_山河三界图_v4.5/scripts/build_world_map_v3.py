# -*- coding: utf-8 -*-
"""
《负岳》大地图 v3「山河三界图 · 淡彩水墨」审阅版
改动重点（相对 v2）：
1. 画风降调：三域底图改为低饱和淡彩水墨，整体降饱和、与宣纸底色融合，去掉鎏金重彩与满幅堆砌
2. 布局错落：苍原（左上）、瀚海（中下）、九霄（右下）呈三角形散落，不再左中右均分；中间大片留白
3. 过渡柔和：每域用不规则水墨晕染蒙版羽化入宣纸，并铺一层大范围同色渗化，让颜色自然洇开
4. 文字削减：只保留右上题名 + 三域两字竖签 + 一枚朱印；删除副题、色标、地标签、底部提示条
5. 画框简化：细墨线 + 单道淡金线，去掉回纹角花与菱花
6. 立绘降调：去外发光、去厚重祥云托座与重金匾额，改素雅圆窗 + 单朵云 + 素签

输出到 renders/review_v3/（不覆盖 v2 资源，供审阅）
用法: python build_world_map_v3.py [bg|cards|showcase|grid|all]
"""
import os
import sys
import math
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

import build_world_map_v2 as v2

ROOT = v2.ROOT
SRC_DIR = os.path.join(v2.OUT_DIR, "_realm_src_v3")
REVIEW_DIR = os.path.join(v2.RENDER_DIR, "review_v3")
os.makedirs(REVIEW_DIR, exist_ok=True)

W, H = v2.W, v2.H
FONT_XINGKA = v2.FONT_XINGKA
FONT_KAITI = v2.FONT_KAITI
WM_CROP_BOTTOM = 60  # 裁掉生成图右下角水印

# ---------------------------------------------------------------------------
# 三域错落布局（印章式分布：左上 / 中下 / 右下）
# ---------------------------------------------------------------------------
ZONES_V3 = [
    dict(key="z1", name="苍原", file="v3_zone1_cangyuan.png",
         cx=395, cy=315, rx=488, ry=332, rot=-0.05, seed=101,
         sat=0.84, brightness=0.99, blend=0.10, lift=0.00,
         core=(0.50, 0.60), halo=(0.32, 1.02), anchor=(0.5, 0.45)),
    dict(key="z3", name="瀚海", file="v3_zone3_hanhai.png",
         cx=830, cy=878, rx=350, ry=232, rot=0.04, seed=303,
         sat=0.86, brightness=0.99, blend=0.10, lift=0.00,
         core=(0.52, 0.58), halo=(0.36, 1.05), anchor=(0.5, 0.55)),
    dict(key="z2", name="九霄", file="v3_zone2_jiuxiao.png",
         cx=1582, cy=812, rx=392, ry=308, rot=0.03, seed=202,
         sat=0.78, brightness=1.10, blend=0.15, lift=0.085,
         core=(0.46, 0.66), halo=(0.28, 1.08), anchor=(0.55, 0.45)),
]

# 关卡立绘锚点（沿用 v2 约定：pos 为立绘底部中心附近，绘制于 (x-w/2, y-0.56h)）
STAGE_POSITIONS_V3 = [
    (405, 348),    # 第一关 · 苍原初辟（左上 · 苍原域）
    (1585, 818),   # 第二关 · 九霄星汉（右下 · 九霄域）
    (828, 882),    # 第三关 · 瀚海雪岳（中下 · 瀚海域）
    (1150, 305),   # 终章 · 九州同辉（右上留白）
]
BIXI_OFFSETS_V3 = [(-150, 6), (132, -12), (-152, 10), (-148, 18)]


# ---------------------------------------------------------------------------
# 宣纸底
# ---------------------------------------------------------------------------
def make_paper():
    base = np.array([237, 230, 214], dtype=np.float32)
    n1 = v2.fbm_noise(H, W, scales=(70, 150, 340), weights=(0.30, 0.36, 0.34), seed=7)
    n2 = v2.fbm_noise(H, W, scales=(2, 6, 18, 52), weights=(0.34, 0.30, 0.22, 0.14), seed=13)
    tone = 1.0 + (n1 - 0.5) * 0.055 + (n2 - 0.5) * 0.045
    arr = base[None, None, :] * tone[:, :, None]

    yy = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    arr[:, :, 0] += (yy - 0.5) * 4.0
    arr[:, :, 2] -= (yy - 0.5) * 5.0

    ink = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    di = ImageDraw.Draw(ink)
    xs = np.arange(W, dtype=np.float32)
    for base_y, amp, freq, phase, alpha in (
        (1030.0, 46.0, 0.0034, 0.7, 24),
        (1058.0, 32.0, 0.0052, 2.3, 30),
    ):
        ridge = base_y - amp * (0.6 * np.sin(xs * freq + phase) + 0.4 * np.sin(xs * freq * 2.3 + phase * 1.7))
        pts = [(float(x), float(y)) for x, y in zip(xs[::8], ridge[::8])] + [(W, H), (0, H)]
        di.polygon(pts, fill=(92, 96, 100, alpha))
    ink = ink.filter(ImageFilter.GaussianBlur(3.5))
    paper = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    paper.alpha_composite(ink)
    return paper


# ---------------------------------------------------------------------------
# 单域底图处理
# ---------------------------------------------------------------------------
def load_zone_image(z):
    im = Image.open(os.path.join(SRC_DIR, z["file"])).convert("RGB")
    iw, ih = im.size
    im = im.crop((0, 0, iw, ih - WM_CROP_BOTTOM))
    im = ImageEnhance.Color(im).enhance(z["sat"])
    im = ImageEnhance.Brightness(im).enhance(z["brightness"])
    arr = np.asarray(im, dtype=np.float32)
    paper_rgb = np.array([237, 230, 214], dtype=np.float32)
    arr = arr * (1 - z["blend"]) + paper_rgb[None, None, :] * z["blend"]
    if z["lift"] > 0:
        arr = arr * (1 - z["lift"]) + 255.0 * z["lift"]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


def zone_masks(z):
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    ca, sa = math.cos(z["rot"]), math.sin(z["rot"])
    dx, dy = xx - z["cx"], yy - z["cy"]
    u = (dx * ca + dy * sa) / z["rx"]
    v = (-dx * sa + dy * ca) / z["ry"]
    d = np.sqrt(u * u + v * v)

    n1 = v2.smooth_noise(H, W, 110, 140, z["seed"])
    n2 = v2.smooth_noise(H, W, 44, 56, z["seed"] + 7)
    wob = (n1 - 0.5) * 0.34 + (n2 - 0.5) * 0.10
    dd = d + wob

    c0, cw = z["core"]
    core = 1.0 - v2.smoothstep((dd - c0) / cw)
    h0, hw = z["halo"]
    halo = 1.0 - v2.smoothstep((dd - h0) / hw)
    return core.astype(np.float32), halo.astype(np.float32)


def compose_zones(paper):
    base = np.asarray(paper.convert("RGB"), dtype=np.float32).copy()
    prepared = []
    for z in ZONES_V3:
        img = load_zone_image(z)
        fw, fh = int(z["rx"] * 2 * 1.18), int(z["ry"] * 2 * 1.18)
        fitted = v2.cover_fit(img, fw, fh, z["anchor"]).convert("RGBA")
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        layer.paste(fitted, (int(z["cx"] - fw / 2), int(z["cy"] - fh / 2)))
        arr = np.asarray(layer, dtype=np.float32)[:, :, :3].copy()
        blur_arr = np.asarray(layer.convert("RGB").filter(ImageFilter.GaussianBlur(56)), dtype=np.float32)
        core, halo = zone_masks(z)
        prepared.append((arr, blur_arr, core, halo))

    # 第一遍：大范围淡色洇染（颜色向纸面渗开）
    for arr, blur_arr, core, halo in prepared:
        ha = (halo * 0.42)[:, :, None]
        base = base * (1 - ha) + blur_arr * ha
    # 第二遍：主体画面（不规则羽化蒙版）
    for arr, blur_arr, core, halo in prepared:
        ca = core[:, :, None]
        base = base * (1 - ca) + arr * ca
    return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def final_grade(canvas):
    img = canvas.convert("RGB")
    img = ImageEnhance.Color(img).enhance(0.93)
    arr = np.asarray(img, dtype=np.float32)
    n = v2.fbm_noise(H, W, scales=(3, 9, 26, 76), weights=(0.28, 0.30, 0.24, 0.18), seed=2026)
    grain = 1.0 + (n - 0.5) * 0.055
    arr = arr * grain[:, :, None]

    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    dx = (xx / W - 0.5) * 2.0
    dy = (yy / H - 0.5) * 2.0
    r = np.sqrt(dx * dx + dy * dy)
    vig = 1.0 - 0.10 * v2.smoothstep((r - 0.72) / 0.72)
    arr *= vig[:, :, None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def draw_frame(canvas):
    d = ImageDraw.Draw(canvas)
    d.rectangle([0, 0, W - 1, H - 1], outline=(52, 46, 40, 255), width=8)
    d.rectangle([17, 17, W - 18, H - 18], outline=(176, 150, 106, 180), width=2)
    return canvas


# ---------------------------------------------------------------------------
# 文字：题名 + 三域两字竖签 + 朱印
# ---------------------------------------------------------------------------
def draw_ink_title(canvas):
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    f = v2.font(FONT_XINGKA, 68)
    cx, y0 = 1778, 78
    ink = (50, 43, 35, 242)
    y = y0
    for ch in "山河三界图":
        tw, th, b = v2.text_size(d, ch, f)
        d.text((cx - tw / 2 - b[0], y - b[1]), ch, font=f, fill=ink)
        y += int(th + 14)
    ss = 46
    sx, sy = cx - ss / 2, y + 14
    d.rounded_rectangle([sx, sy, sx + ss, sy + ss], radius=5, fill=(158, 50, 40, 236))
    fs = v2.font(FONT_KAITI, 18)
    v2.draw_centered(d, cx, sy + 13, "负", fs, (250, 240, 222, 250))
    v2.draw_centered(d, cx, sy + 32, "岳", fs, (250, 240, 222, 250))
    canvas.alpha_composite(layer)


def draw_zone_label(canvas, cx, cy, text, ink=(48, 42, 34, 230), halo=(240, 234, 220), halo_alpha=120, size=56):
    f = v2.font(FONT_XINGKA, size)
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    chars = list(text)
    ys = [cy - (len(chars) * size + (len(chars) - 1) * 8) / 2 + i * (size + 8) for i in range(len(chars))]

    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dg = ImageDraw.Draw(glow)
    for ch, yy in zip(chars, ys):
        tw, th, b = v2.text_size(dg, ch, f)
        x = cx - tw / 2 - b[0]
        dg.text((x, yy - b[1]), ch, font=f, fill=(*halo, halo_alpha), stroke_width=7, stroke_fill=(*halo, halo_alpha))
    glow = glow.filter(ImageFilter.GaussianBlur(7))
    layer.alpha_composite(glow)

    d = ImageDraw.Draw(layer)
    for ch, yy in zip(chars, ys):
        tw, th, b = v2.text_size(d, ch, f)
        x = cx - tw / 2 - b[0]
        d.text((x, yy - b[1]), ch, font=f, fill=ink)
    canvas.alpha_composite(layer)


def build_bg():
    paper = make_paper()
    canvas = compose_zones(paper)
    canvas = final_grade(canvas)
    canvas = draw_frame(canvas)

    draw_zone_label(canvas, 100, 122, "苍原")
    draw_zone_label(canvas, 528, 752, "瀚海")
    draw_zone_label(canvas, 1326, 682, "九霄", ink=(242, 234, 214, 244), halo=(26, 28, 46), halo_alpha=152)
    draw_ink_title(canvas)

    out = os.path.join(REVIEW_DIR, "bg_v3.png")
    canvas.convert("RGB").save(out, "PNG")
    print("Saved:", out)
    return canvas


# ---------------------------------------------------------------------------
# 关卡立绘 v3：素雅圆窗 + 单朵云 + 素签（去发光、去重金）
# ---------------------------------------------------------------------------
THEME_V3 = {
    "grass": dict(sky_top=(247, 245, 234), sky_bot=(212, 228, 216),
                  ring=(58, 100, 88), rim=(182, 204, 188),
                  line=(62, 92, 80, 220), ground=(132, 168, 138), ground_line=(60, 88, 74),
                  accent=(58, 100, 88), plaque=(40, 66, 58, 238),
                  cloud=(246, 242, 232, 222), cloud_line=(118, 108, 94, 160),
                  cloud_gold=(204, 190, 160, 140), stele=118, bldg=("Baifu.png", 300)),
    "sky": dict(sky_top=(46, 52, 88), sky_bot=(98, 90, 134),
                ring=(48, 54, 88), rim=(150, 150, 190),
                line=(212, 198, 164, 220), ground=(168, 124, 104), ground_line=(94, 62, 56),
                accent=(62, 68, 112), plaque=(38, 42, 72, 238),
                cloud=(244, 240, 232, 222), cloud_line=(120, 112, 104, 160),
                cloud_gold=(212, 200, 176, 140), stele=150, bldg=("Yunjian.png", 310)),
    "desert": dict(sky_top=(249, 242, 226), sky_bot=(236, 214, 186),
                   ring=(134, 96, 60), rim=(212, 188, 150),
                   line=(118, 82, 48, 220), ground=(198, 164, 116), ground_line=(116, 86, 54),
                   accent=(130, 90, 54), plaque=(74, 56, 40, 238),
                   cloud=(246, 240, 228, 222), cloud_line=(118, 104, 86, 160),
                   cloud_gold=(206, 188, 152, 140), stele=174, bldg=("Yudeng-Day.png", 296)),
    "free": dict(sky_top=(88, 64, 70), sky_bot=(156, 110, 98),
                 ring=(126, 62, 52), rim=(224, 194, 150),
                 line=(236, 214, 170, 225), ground=(120, 152, 134), ground_line=(148, 118, 84),
                 accent=(134, 64, 48), plaque=(90, 48, 42, 238),
                 cloud=(246, 240, 228, 222), cloud_line=(120, 104, 88, 160),
                 cloud_gold=(208, 190, 156, 140), stele=196, bldg=None),
}


def load_building_v3(name, target_size):
    p = os.path.join(ROOT, "assets", "city", "isometric", name)
    im = Image.open(p).convert("RGBA")
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    im.thumbnail((target_size, target_size), Image.Resampling.LANCZOS)
    im = ImageEnhance.Color(im).enhance(0.90)
    im = ImageEnhance.Contrast(im).enhance(1.03)
    return im


def build_stage_standee_v3(filename, stage_tag, stage_name, theme):
    th = THEME_V3[theme]
    SS = 2
    Wc, Hc = 430 * SS, 390 * SS
    im = Image.new("RGBA", (Wc, Hc), (0, 0, 0, 0))
    cx, cy = Wc // 2, int(Hc * 0.46)

    # 0. 极轻落影（仅托住立绘，不做外发光）
    sh = Image.new("RGBA", (Wc, Hc), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([cx - 206, cy - 160, cx + 206, cy + 196], fill=(28, 26, 24, 66))
    sh = sh.filter(ImageFilter.GaussianBlur(20))
    im.alpha_composite(sh, (0, 16))

    d = ImageDraw.Draw(im)
    # 1. 主环 + 细边
    d.ellipse([cx - 204, cy - 194, cx + 204, cy + 164], fill=(*th["ring"], 255))
    d.ellipse([cx - 204, cy - 194, cx + 204, cy + 164], outline=(*th["rim"], 255), width=5)

    # 2. 内盘
    inner_box = [cx - 176, cy - 166, cx + 176, cy + 136]
    grad = v2._grad_rgba(Wc, Hc, th["sky_top"], th["sky_bot"])
    mask = v2._ellipse_mask(Wc, Hc, inner_box)
    im.paste(grad, (0, 0), mask)
    d = ImageDraw.Draw(im)

    # 3. 各域天象地貌衬底（低饱和）
    if theme == "grass":
        sx, sy, sr = -108, -124, 24
        d.ellipse([cx + sx - sr - 7, cy + sy - sr - 7, cx + sx + sr + 7, cy + sy + sr + 7], fill=(238, 186, 132, 60))
        d.ellipse([cx + sx - sr, cy + sy - sr, cx + sx + sr, cy + sy + sr], fill=(214, 122, 96, 235))
        for bx, by, bw in [(-40, -150, 52), (60, -132, 42), (-128, -84, 38)]:
            d.ellipse([cx + bx - bw, cy + by - bw * 0.32, cx + bx + bw, cy + by + bw * 0.32], fill=(252, 250, 242, 140))
        d.polygon([(cx - 168, cy + 36), (cx - 84, cy - 92), (cx - 12, cy + 36)], fill=(88, 136, 126, 245), outline=th["line"])
        d.polygon([(cx - 84, cy - 92), (cx - 12, cy + 36), (cx - 40, cy + 36), (cx - 70, cy - 30)], fill=(124, 170, 152, 225))
        d.polygon([(cx - 6, cy + 36), (cx + 74, cy - 118), (cx + 166, cy + 36)], fill=(74, 120, 118, 245), outline=th["line"])
        d.polygon([(cx + 74, cy - 118), (cx + 166, cy + 36), (cx + 106, cy + 36), (cx + 52, cy - 36)], fill=(110, 156, 144, 225))
        d.polygon([(cx - 96, cy - 66), (cx - 84, cy - 92), (cx - 66, cy - 58), (cx - 78, cy - 68)], fill=(238, 244, 240, 230))
        d.polygon([(cx + 60, cy - 96), (cx + 74, cy - 118), (cx + 92, cy - 90), (cx + 78, cy - 100)], fill=(238, 244, 240, 230))
    elif theme == "sky":
        rng = random.Random(2026)
        for _ in range(30):
            sx = rng.uniform(-160, 160)
            sy = rng.uniform(-150, 96)
            if (sx / 172.0) ** 2 + ((sy - 8) / 160.0) ** 2 > 1.0:
                continue
            sr = rng.choice([2, 2, 3, 3, 3])
            d.ellipse([cx + sx - sr, cy + sy - sr, cx + sx + sr, cy + sy + sr], fill=(240, 230, 196, rng.randint(120, 200)))
        pts = [(-130, -92), (-86, -128), (-30, -118), (20, -142), (74, -120), (128, -104)]
        d.line([(cx + px, cy + py) for px, py in pts], fill=(212, 192, 148, 170), width=2)
        for px, py in pts:
            d.ellipse([cx + px - 5, cy + py - 5, cx + px + 5, cy + py + 5], fill=(238, 222, 178, 235))
        mx, my = cx + 108, cy - 128
        d.ellipse([mx - 28, my - 28, mx + 28, my + 28], fill=(238, 224, 184, 56))
        d.ellipse([mx - 19, my - 19, mx + 19, my + 19], fill=(242, 232, 204, 245))
        d.ellipse([mx - 6, my - 22, mx + 26, my + 8], fill=th["sky_top"])
    else:
        if theme == "desert":
            d.ellipse([cx - 112, cy - 60, cx - 28, cy + 24], fill=(238, 186, 118, 70))
            d.ellipse([cx - 96, cy - 44, cx - 44, cy + 8], fill=(210, 130, 86, 240))
        for px, pw, ph in [(cx - 82, 110, 158), (cx + 74, 118, 172), (cx - 2, 104, 196)]:
            d.polygon([(px - pw, cy + 34), (px, cy - ph), (px + pw, cy + 34)], fill=(108, 134, 164, 250), outline=(64, 80, 100, 230))
            d.polygon([(px, cy - ph), (px + pw, cy + 34), (px + pw * 0.24, cy + 34), (px + pw * 0.14, cy - ph * 0.3)], fill=(84, 108, 140, 235))
            d.polygon([(px - pw * 0.42, cy - ph + ph * 0.42), (px, cy - ph), (px + pw * 0.42, cy - ph + ph * 0.42),
                       (px + pw * 0.20, cy - ph + ph * 0.53), (px + pw * 0.04, cy - ph + ph * 0.47),
                       (px - pw * 0.16, cy - ph + ph * 0.56), (px - pw * 0.26, cy - ph + ph * 0.50)], fill=(246, 248, 250, 250))
            d.polygon([(px, cy - ph), (px + pw * 0.42, cy - ph + ph * 0.42), (px + pw * 0.20, cy - ph + ph * 0.53),
                       (px + pw * 0.04, cy - ph + ph * 0.47)], fill=(208, 220, 234, 225))

    # 4. 地面台地
    d.ellipse([cx - 200, cy + 6, cx + 200, cy + 104], fill=(*th["ground"], 255), outline=(*th["ground_line"], 255), width=4)

    # 5. 建筑微缩
    if theme == "free":
        b1 = load_building_v3("Yunjian.png", 232)
        b2 = load_building_v3("Yudeng.png", 246)
        im.alpha_composite(b1, (cx - b1.width + 16, cy - b1.height // 2 - 8))
        im.alpha_composite(b2, (cx - 22, cy - b2.height // 2 - 16))
    else:
        bname, bs = th["bldg"]
        b = load_building_v3(bname, bs)
        im.alpha_composite(b, (cx - b.width // 2 - 18, cy - b.height // 2 - 20))

    # 6. 逐关增高的【负岳】神碑
    d = ImageDraw.Draw(im)
    stele_h = th["stele"]
    sx = cx + 86
    sy_bot = cy + 58
    sy_top = sy_bot - stele_h
    d.ellipse([sx - 36, sy_top - 24, sx + 36, sy_bot + 10], fill=(240, 212, 146, 54))
    d.rectangle([sx - 19, sy_top, sx + 19, sy_bot], fill=(64, 72, 82, 255), outline=(214, 184, 126, 255), width=3)
    d.polygon([(sx - 29, sy_top), (sx, sy_top - 26), (sx + 29, sy_top)], fill=(214, 176, 112, 255), outline=(96, 66, 34, 235))
    sf = v2.font(FONT_XINGKA, 27)
    v2.draw_centered(d, sx, sy_top + 27, "负", sf, (248, 230, 176, 255))
    v2.draw_centered(d, sx, sy_top + 60, "岳", sf, (248, 230, 176, 255))

    # 7. 单朵素云托座（柔和、不再叠三层）
    v2.draw_crisp_cloud_pedestal(d, cx - 70, cy + 118, scale=1.32, fill=th["cloud"], outline=th["cloud_line"], gold=th["cloud_gold"])
    v2.draw_crisp_cloud_pedestal(d, cx + 64, cy + 124, scale=1.24, fill=th["cloud"], outline=th["cloud_line"], gold=th["cloud_gold"])

    # 8. 素签匾额（深色底 + 单线）
    pw, ph = 296, 72
    px0, py0 = cx - pw // 2, Hc - ph - 22
    d.rounded_rectangle([px0 + 3, py0 + 5, px0 + pw + 3, py0 + ph + 5], radius=14, fill=(26, 22, 20, 96))
    d.rounded_rectangle([px0, py0, px0 + pw, py0 + ph], radius=14, fill=th["plaque"], outline=(202, 182, 146, 230), width=3)
    tag_f = v2.font(FONT_KAITI, 20)
    tb = d.textbbox((0, 0), stage_tag, font=tag_f)
    tw = tb[2] - tb[0]
    d.rounded_rectangle([cx - tw / 2 - 18, py0 - 17, cx + tw / 2 + 18, py0 + 15], radius=10,
                        fill=(*th["accent"], 242), outline=(206, 190, 158, 220), width=2)
    v2.draw_centered(d, cx, py0 - 1, stage_tag, tag_f, (244, 236, 218, 250))
    name_f = v2.font(FONT_XINGKA, 42)
    v2.draw_centered(d, cx, py0 + 42, stage_name, name_f, (242, 232, 210, 250))

    out = im.resize((Wc // SS, Hc // SS), Image.Resampling.LANCZOS)
    path = os.path.join(REVIEW_DIR, filename)
    out.save(path, "PNG")
    print("Saved standee:", path)
    return out


CARD_NAMES = ["stage_1_grassland.png", "stage_2_highsky.png", "stage_3_desertsnow.png", "stage_4_freeplay.png"]


def build_all_cards():
    return [
        build_stage_standee_v3(CARD_NAMES[0], "第一关", "苍原初辟", "grass"),
        build_stage_standee_v3(CARD_NAMES[1], "第二关", "九霄星汉", "sky"),
        build_stage_standee_v3(CARD_NAMES[2], "第三关", "瀚海雪岳", "desert"),
        build_stage_standee_v3(CARD_NAMES[3], "终章 · 自由经营", "九州同辉", "free"),
    ]


def build_showcase():
    bg = Image.open(os.path.join(REVIEW_DIR, "bg_v3.png")).convert("RGBA")
    comp = bg.copy()
    cards = [Image.open(os.path.join(REVIEW_DIR, n)).convert("RGBA") for n in CARD_NAMES]
    for img, (x, y) in zip(cards, STAGE_POSITIONS_V3):
        comp.alpha_composite(img, (x - img.width // 2, y - int(img.height * 0.56)))

    bixi = Image.open(os.path.join(v2.OUT_DIR, "bixi_2d_idle.png")).convert("RGBA")
    # 神兽轻度降饱和，贴合淡彩
    rgb = ImageEnhance.Color(bixi.convert("RGB")).enhance(0.86)
    r, g, b, a = rgb.split() + (bixi.split()[3],)
    bixi = Image.merge("RGBA", (r, g, b, a))
    sx, sy = STAGE_POSITIONS_V3[0]
    ox, oy = BIXI_OFFSETS_V3[0]
    comp.alpha_composite(bixi, (sx + ox - bixi.width // 2, sy + oy - bixi.height // 2))

    out = os.path.join(REVIEW_DIR, "showcase_v3.png")
    comp.convert("RGB").save(out, "PNG")
    print("Saved:", out)
    return comp


def build_grid():
    im = Image.open(os.path.join(REVIEW_DIR, "bg_v3.png")).convert("RGB")
    d = ImageDraw.Draw(im)
    f = v2.font(v2.FONT_HEITI, 18)
    for x in range(0, W, 100):
        d.line([(x, 0), (x, H)], fill=(255, 80, 60) if x % 500 == 0 else (120, 140, 160), width=1)
        d.text((x + 3, 3), str(x), font=f, fill=(200, 40, 30))
    for y in range(0, H, 100):
        d.line([(0, y), (W, y)], fill=(255, 80, 60) if y % 500 == 0 else (120, 140, 160), width=1)
        d.text((3, y + 3), str(y), font=f, fill=(200, 40, 30))
    im.save(os.path.join(REVIEW_DIR, "_grid.png"))


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "all"
    if mode in ("bg", "all"):
        build_bg()
    if mode in ("cards", "all"):
        build_all_cards()
    if mode in ("showcase", "all"):
        build_showcase()
    if mode in ("grid", "all"):
        build_grid()
