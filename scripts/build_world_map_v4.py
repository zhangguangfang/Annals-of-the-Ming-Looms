# -*- coding: utf-8 -*-
"""
《负岳》大地图 v4.2：淡彩水墨 · 薄雾朦胧 + 雾散见景 + 名胜古迹立绘 + 祥云
在 v3「淡彩水墨」审阅版基础上：
1. 域雾改「薄雾」：未到访之域仍罩一层薄雾，但能隐约看见朦胧的远山/大漠/星空
2. 三张「域雾」层（fog_zone1/2/3.png）平时覆于三域之上；神兽跃至某域时该域雾由中心向外完全散尽
   （Godot 端用 fog_dissolve.gdshader 做径向消散；通关后对应域雾永久消失，由 WorldMap2D 存档记录）
3. 关卡立绘去掉圆框，改为独立名胜古迹立绘（悬空寺 / 广寒宫 / 月牙泉鸣月阁 / 九州同辉鎏金仙碑）
4. 神兽与立绘脚下的云改为中式祥云（如意云头 + 卷云纹 + 云尾），与柔雾形成质感反差

输出：
- assets/world_map/world_map_bg.png（无雾清景底图）、fog_zone{1,2,3}.png、stage_{1..4}_*.png、bixi_2d_{idle,jump}.png
- renders/review_v4/state_*.png（初始薄雾 / 逐关通关后的合成状态）
用法: python build_world_map_v4.py [all|bg|fog|cards|bixi|states]
"""
import os
import sys
import math
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

import build_world_map_v2 as v2
import build_world_map_v3 as v3

ROOT = v2.ROOT
OUT_DIR = v2.OUT_DIR
SRC_V3 = v3.SRC_DIR
SRC_V4 = os.path.join(OUT_DIR, "_realm_src_v4")
REVIEW_DIR = os.path.join(v2.RENDER_DIR, "review_v4")
os.makedirs(REVIEW_DIR, exist_ok=True)
os.makedirs(OUT_DIR, exist_ok=True)

W, H = 1920, 1080
FONT_XINGKA = v2.FONT_XINGKA
FONT_KAITI = v2.FONT_KAITI

# 在 v3 错落布局基础上，将九霄 / 瀚海整体略上移，给底部信息面板留出空间（立绘匾额不被遮挡）
# v4.3 三域铺满各自地盘：域面放大、域内整片实景（core 0.90 实心，仅外缘 0.90..1.14 羽化入纸），
# 与雾的覆盖范围严格重合 —— 雾散之处皆有清晰景致，不再出现「雾散了却是一片空纸」
ZONES = [dict(z) for z in v3.ZONES_V3]
for _z in ZONES:
    if _z["key"] == "z1":       # 苍原：青绿山水（群峰、日出、飞瀑、长河草甸整幅入画）
        _z.update(cx=400, cy=318, rx=520, ry=345, sat=1.04, brightness=1.01, blend=0.02, lift=0.0,
                  contrast=1.06, core=(0.90, 0.24), halo=(0.74, 0.42), anchor=(0.5, 0.5))
    elif _z["key"] == "z2":     # 九霄：黛蓝星夜（银河、弯月、仙宫、云海整幅入画）
        _z.update(cx=1590, cy=765, rx=385, ry=310, sat=1.62, brightness=1.10, blend=0.0, lift=0.0,
                  contrast=1.14, core=(0.90, 0.24), halo=(0.74, 0.42), anchor=(0.55, 0.45))
    elif _z["key"] == "z3":     # 瀚海：金漠黄沙 + 冷蓝雪峰 + 月牙泉（整幅入画）
        _z.update(cx=860, cy=790, rx=390, ry=240, sat=1.42, brightness=1.04, blend=0.0, lift=0.0,
                  contrast=1.10, core=(0.90, 0.24), halo=(0.74, 0.42), anchor=(0.5, 0.56))
STAGE_POSITIONS = [(405, 348), (1580, 722), (830, 728), (1150, 305)]
BIXI_OFFSETS = [(-150, 6), (132, -12), (-152, 10), (146, -10)]
CARD_NAMES = v3.CARD_NAMES
FOG_NAMES = {1: "fog_zone1.png", 2: "fog_zone2.png", 3: "fog_zone3.png"}
# 全境清明长卷（三关皆通后替换底图：整幅皆实景，不再有似雾的宣纸留白）
FULL_SRC_NAME = "full_scroll_base.png"
FULL_BG_NAME = "world_map_bg_full.png"
# 三域题签位置（两版底图共用，切换时题签不漂移）
LABEL_CANGYUAN = dict(cx=78, cy=118, text="苍原", halo=(244, 240, 230), halo_alpha=170)
LABEL_HANHAI = dict(cx=500, cy=800, text="瀚海", halo=(244, 240, 230), halo_alpha=185)
LABEL_JIUXIAO = dict(cx=1322, cy=640, text="九霄", ink=(244, 238, 222, 246), halo=(24, 26, 44), halo_alpha=165)

# 关卡 → 所属域（4=终章，全图雾散）
STAGE_ZONE = {1: 1, 2: 2, 3: 3, 4: 0}


# ============================================================================
# 一、名胜古迹抠图（品红底 → 透明）
# ============================================================================
def cutout_magenta(path):
    im = Image.open(path).convert("RGB")
    arr = np.asarray(im, dtype=np.float32)
    h, w, _ = arr.shape
    border = np.concatenate([arr[:16].reshape(-1, 3), arr[-16:].reshape(-1, 3),
                             arr[:, :16].reshape(-1, 3), arr[:, -16:].reshape(-1, 3)])
    K = np.median(border, axis=0)
    R, G, B = arr[..., 0], arr[..., 1], arr[..., 2]
    score = 0.5 * (R + B) - G
    kscore = 0.5 * (K[0] + K[2]) - K[1]
    lo, hi = 34.0, max(56.0, kscore * 0.50)
    a = 1.0 - v2.smoothstep((score - lo) / (hi - lo))

    yy, xx = np.mgrid[0:h, 0:w]
    a[(xx > w * 0.88) & (yy > h * 0.92)] = 0.0
    a = np.clip((a - 0.06) / 0.94, 0.0, 1.0)

    A = a[..., None]
    F = (arr - (1.0 - A) * K[None, None, :]) / np.maximum(A, 0.10)
    F = np.clip(F, 0, 255)
    # 去品红溢色：全图把被品红压低的 G 抬回 (R+B)/2 附近（对红木/金色影响极小）
    g = np.maximum(F[..., 1], 0.5 * (F[..., 0] + F[..., 2]) - 10.0)
    F = np.stack([F[..., 0], g, F[..., 2]], axis=-1)
    # 多抬一点的柔化（老素材若有粉色雾边）
    edge = (a < 0.92)[..., None]
    g2 = np.maximum(F[..., 1], 0.5 * (F[..., 0] + F[..., 2]) - 2.0)
    F = np.where(edge, np.stack([F[..., 0], g2, F[..., 2]], axis=-1), F)

    rgba = np.dstack([F, a * 255.0]).astype(np.uint8)
    out = Image.fromarray(rgba, "RGBA")
    bbox = out.split()[3].point(lambda v: 255 if v > 28 else 0).getbbox()
    return out.crop(bbox)


def cutout_rose(path, lo=10.0, span=22.0, spill=6.0):
    """抠「暗玫红底」（鸣月阁 159,63,86 / 九州巨碑 190,44,96）：色度键不够稳，改按色度坐标 (R-G, B-G) 到背景的距离抠图，
    再对边缘做暖色去溢（把偏玫红的 B 压回 G 附近），红漆门扉/金瓦/米白墙/玄青石均不会漏抠。
    lo/span 为色度距离的 alpha 过渡区间（[lo, lo+span] 由 0 到 1），spill 为 B 相对 G 的超出上限。"""
    im = Image.open(path).convert("RGB")
    arr = np.asarray(im, dtype=np.float32)
    h, w, _ = arr.shape
    border = np.concatenate([arr[:20].reshape(-1, 3), arr[-20:].reshape(-1, 3),
                             arr[:, :20].reshape(-1, 3), arr[:, -20:].reshape(-1, 3)])
    K = np.median(border, axis=0)
    R, G, B = arr[..., 0], arr[..., 1], arr[..., 2]
    krg, kbg = float(K[0] - K[1]), float(K[2] - K[1])
    d = np.sqrt((R - G - krg) ** 2 + (B - G - kbg) ** 2)
    a = v2.smoothstep((d - lo) / span)

    yy, xx = np.mgrid[0:h, 0:w]
    a[(xx > w * 0.86) & (yy > h * 0.93)] = 0.0

    A = a[..., None]
    F = (arr - (1.0 - A) * K[None, None, :]) / np.maximum(A, 0.12)
    F = np.clip(F, 0, 255)
    # 去玫红溢色：暖色建筑里 B 不应显著高于 G
    F[..., 2] = np.minimum(F[..., 2], F[..., 1] + spill)

    rgba = np.dstack([F, a * 255.0]).astype(np.uint8)
    out = Image.fromarray(rgba, "RGBA")
    bbox = out.split()[3].point(lambda v: 255 if v > 28 else 0).getbbox()
    return out.crop(bbox)


def cutout_glow_stele(path, gold=(255, 228, 140), lo=95.0, span=40.0, gamma=0.9, spill=6.0):
    """抠「自带金色背光晕」的仙碑（品红底 171,20,81）：光晕像素是「品红→金」的混色，色度键 / 色度距离都会留一圈红边。
    这里做两色解混：把每像素向 (金 - 品红) 方向投影得光晕 alpha，颜色统一还原为金色；石碑本体（色度距离 d≥lo+span）
    仍按原色去背混色。成品自带柔金背光，放在任何底图上都干净。"""
    im = Image.open(path).convert("RGB")
    arr = np.asarray(im, dtype=np.float32)
    h, w, _ = arr.shape
    border = np.concatenate([arr[:14].reshape(-1, 3), arr[-14:].reshape(-1, 3),
                             arr[:, :14].reshape(-1, 3), arr[:, -14:].reshape(-1, 3)])
    K = np.median(border, axis=0)
    R, G, B = arr[..., 0], arr[..., 1], arr[..., 2]
    krg, kbg = float(K[0] - K[1]), float(K[2] - K[1])
    d = np.sqrt((R - G - krg) ** 2 + (B - G - kbg) ** 2)

    Gvec = np.array(gold, dtype=np.float32)
    D = Gvec - K
    delta = arr - K[None, None, :]
    proj = np.clip((delta @ D) / float(D @ D), 0.0, 1.0)
    solid = v2.smoothstep((d - lo) / span)
    alpha = np.maximum(solid, (proj ** gamma) * 0.92)

    As = np.maximum(solid, 1e-3)[..., None]
    Fs = np.clip((arr - (1.0 - As) * K[None, None, :]) / As, 0, 255)
    Fs[..., 2] = np.minimum(Fs[..., 2], Fs[..., 1] + spill)
    Fh = np.broadcast_to(Gvec[None, None, :], arr.shape)
    F = np.where((solid < 0.6)[..., None], Fh, Fs)
    alpha = np.clip(alpha, 0.0, 1.0)

    yy, xx = np.mgrid[0:h, 0:w]
    alpha[(xx > w * 0.85) & (yy > h * 0.93)] = 0.0      # 去右下角水印
    alpha[:6] = 0; alpha[-6:] = 0; alpha[:, :6] = 0; alpha[:, -6:] = 0

    rgba = np.dstack([F, alpha * 255.0]).astype(np.uint8)
    out = Image.fromarray(rgba, "RGBA")
    bbox = out.split()[3].point(lambda v: 255 if v > 36 else 0).getbbox()
    return out.crop(bbox)


def build_landmarks():
    """生成四张透明底名胜古迹立绘，缓存到 assets/world_map/_landmarks/"""
    cache = os.path.join(OUT_DIR, "_landmarks")
    os.makedirs(cache, exist_ok=True)
    files = {"grass": ("lm1b_xuankongsi.png", cutout_magenta),
             "sky": ("lm2_guanghangong.png", cutout_magenta),
             "desert": ("lm3_mingyuege.png", cutout_rose),
             # 终章「九州同辉」：金碧辉煌的仙家巨碑（青白玉碑身 + 鎏金大字 + 盘龙华表 + 自带金色背光晕）
             "free": ("lm4_jiuzhoubei.png", cutout_glow_stele)}
    out = {}
    for key, (fn, cutter) in files.items():
        p = os.path.join(cache, os.path.splitext(fn)[0] + ".png")
        if not os.path.exists(p):
            im = cutter(os.path.join(SRC_V4, fn))
            im.save(p)
        else:
            im = Image.open(p).convert("RGBA")
        out[key] = im
        print("landmark", key, im.size)
    return out


# ============================================================================
# 二、中式祥云（如意云头 + 卷云纹 + 云尾）
# ============================================================================
def _spiral_pts(cx, cy, r0, turns, a0, mirror, squash=0.72, steps=48):
    pts = []
    sgn = -1.0 if mirror else 1.0
    for i in range(steps + 1):
        t = i / steps
        ang = a0 + t * turns * 2.0 * math.pi
        r = r0 * (0.10 + 0.90 * t)
        pts.append((cx + sgn * r * math.cos(ang), cy + r * squash * math.sin(ang)))
    return pts


def _polyline(d, pts, col, width):
    try:
        d.line(pts, fill=col, width=int(round(width)), joint="curve")
    except TypeError:
        d.line(pts, fill=col, width=int(round(width)))


def draw_xiangyun(d, cx, cy, scale=1.0, fill=(251, 245, 231, 248), outline=None,
                  gold=(186, 152, 96), shade=(233, 221, 198), **kw):
    """中式祥云：扁平设色 + 墨线勾边 + 卷云纹；width 约 224*scale，height 约 70*scale"""
    if outline is None:
        outline = (56, 52, 50, 240)
    fill = tuple(fill)
    if len(fill) == 3:
        fill = (*fill, 250)
    s = float(scale)
    ol = (outline[0], outline[1], outline[2], 236)
    sh = (shade[0], shade[1], shade[2], fill[3] if len(fill) > 3 else 250)

    def E(bx, by, rx, ry, col, grow=0.0):
        d.ellipse([cx + (bx - rx - grow) * s, cy + (by - ry - grow) * s,
                   cx + (bx + rx + grow) * s, cy + (by + ry + grow) * s], fill=col)

    lobes = [(0, -8, 38), (-40, -2, 29), (40, -2, 29), (-75, 6, 21), (75, 6, 21),
             (-101, 15, 12), (101, 15, 12), (-19, 15, 22), (19, 15, 22)]
    base_rx, base_ry, base_y = 100, 16, 27
    grow = 4.6

    # 1) 外轮廓（所有形状放大一圈的描边色）
    for bx, by, br in lobes:
        E(bx, by, br, br, ol, grow)
    E(0, base_y, base_rx, base_ry, ol, grow)
    # 云尾尖梢（左右各一缕小云气）
    for sgn in (-1, 1):
        d.polygon([(cx + sgn * 108 * s, cy + 8 * s), (cx + sgn * 132 * s, cy + 15 * s), (cx + sgn * 104 * s, cy + 22 * s)], fill=ol)

    # 2) 填色
    for bx, by, br in lobes:
        E(bx, by, br, br, fill)
    E(0, base_y, base_rx, base_ry, fill)
    for sgn in (-1, 1):
        d.polygon([(cx + sgn * 106 * s, cy + 10 * s), (cx + sgn * 128 * s, cy + 15 * s), (cx + sgn * 102 * s, cy + 21 * s)], fill=fill)

    # 3) 底部暗面（每朵云头下缘一道浅影）
    for bx, by, br in lobes:
        E(bx, by + br * 0.44, br * 0.66, br * 0.42, sh)
    E(0, base_y + 3, base_rx * 0.94, base_ry * 0.62, sh)
    # 4) 下缘再压回一点亮色，制造圆润云肚
    for bx, by, br in lobes:
        E(bx - br * 0.12, by + br * 0.10, br * 0.52, br * 0.40, fill)

    # 5) 卷云纹（墨线螺旋）
    lw = max(1.6, 2.9 * s)
    _polyline(d, _spiral_pts(cx + 0 * s, cy - 10 * s, 24 * s, 1.62, math.radians(-96), False), ol, lw)
    _polyline(d, _spiral_pts(cx - 40 * s, cy - 4 * s, 15.5 * s, 1.50, math.radians(-108), False), ol, lw)
    _polyline(d, _spiral_pts(cx + 40 * s, cy - 4 * s, 15.5 * s, 1.50, math.radians(-108), True), ol, lw)
    _polyline(d, _spiral_pts(cx - 76 * s, cy + 4 * s, 10.0 * s, 1.38, math.radians(-120), False), ol, lw * 0.86)
    _polyline(d, _spiral_pts(cx + 76 * s, cy + 4 * s, 10.0 * s, 1.38, math.radians(-120), True), ol, lw * 0.86)

    # 6) 金色点睛：螺旋心小圆点 + 如意云头金边短弧
    for gx, gy, gr in ((0, -10, 2.6), (-40, -4, 2.0), (40, -4, 2.0)):
        d.ellipse([cx + (gx - gr) * s, cy + (gy - gr) * s, cx + (gx + gr) * s, cy + (gy + gr) * s],
                  fill=(gold[0], gold[1], gold[2], 220))


# ============================================================================
# 三、底图（清景，无雾）与「域雾」层
# ============================================================================
def load_zone_image_v5(z):
    """v4 三域调色：淡彩但各有本色；九霄夜空补星点与月晕，瀚海黄沙增暖。"""
    im = Image.open(os.path.join(SRC_V3, z["file"])).convert("RGB")
    iw, ih = im.size
    im = im.crop((0, 0, iw, ih - v3.WM_CROP_BOTTOM))
    im = ImageEnhance.Color(im).enhance(z.get("sat", 1.0))
    im = ImageEnhance.Contrast(im).enhance(z.get("contrast", 1.0))
    im = ImageEnhance.Brightness(im).enhance(z.get("brightness", 1.0))
    arr = np.asarray(im, dtype=np.float32)
    paper_rgb = np.array([237, 230, 214], dtype=np.float32)
    arr = arr * (1 - z.get("blend", 0.0)) + paper_rgb[None, None, :] * z.get("blend", 0.0)

    if z["key"] == "z2":
        # 暗部（夜空）向靛蓝偏色，亮部（月、仙宫灯火）保留暖金
        h, w, _ = arr.shape
        lum = arr.mean(axis=2) / 255.0
        wd = 1.0 - v2.smoothstep((lum - 0.20) / 0.42)
        tint = np.array([0.82, 0.95, 1.34], dtype=np.float32)
        arr = arr * (1.0 + (tint[None, None, :] - 1.0) * wd[:, :, None])
        arr = np.clip(arr, 0, 255)
        # 月晕（原图月牙约在 34.5%W, 9.8%H）
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        mx, my = w * 0.345, h * 149.0 / 1236.0
        r = np.sqrt((xx - mx) ** 2 + (yy - my) ** 2)
        glow = 0.55 * np.exp(-(r / 74.0) ** 2) + 0.26 * np.exp(-(r / 170.0) ** 2)
        moon = np.array([255, 238, 196], dtype=np.float32)
        arr = arr * (1 - np.clip(glow, 0, 0.7)[:, :, None]) + moon[None, None, :] * np.clip(glow, 0, 0.7)[:, :, None]
        # 疏星：上半幅随机星点（避让月晕中心与仙宫）
        rng = random.Random(20261216)
        star = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        ds = ImageDraw.Draw(star)
        placed = 0
        while placed < 120:
            sx = rng.uniform(0.03, 0.97) * w
            sy = (rng.random() ** 1.35) * 0.56 * h
            if (sx - mx) ** 2 + (sy - my) ** 2 < 120 ** 2:
                continue
            if sy > 0.40 * h and 0.28 * w < sx < 0.78 * w:   # 避开中下部仙宫与云海
                continue
            sr = rng.choice([1.0, 1.0, 1.4, 1.4, 1.8, 2.4])
            al = rng.randint(120, 235)
            ds.ellipse([sx - sr, sy - sr, sx + sr, sy + sr], fill=(255, 244, 214, al))
            if sr > 1.7:
                ds.line([(sx - sr * 3.2, sy), (sx + sr * 3.2, sy)], fill=(255, 240, 204, al // 2), width=1)
                ds.line([(sx, sy - sr * 3.2), (sx, sy + sr * 3.2)], fill=(255, 240, 204, al // 2), width=1)
            placed += 1
        glow2 = star.filter(ImageFilter.GaussianBlur(1.6))
        base_im = Image.fromarray(arr.astype(np.uint8), "RGB").convert("RGBA")
        base_im.alpha_composite(glow2)
        base_im.alpha_composite(star)
        arr = np.asarray(base_im.convert("RGB"), dtype=np.float32)

    elif z["key"] == "z3":
        # 暖色（黄沙、落日）加金，冷色（雪峰、天）保持青蓝
        warm = np.clip((arr[..., 0] - arr[..., 2]) / 70.0, 0.0, 1.0)
        tint = np.array([1.10, 1.01, 0.86], dtype=np.float32)
        arr = arr * (1.0 + (tint[None, None, :] - 1.0) * warm[:, :, None])
        arr = np.clip(arr, 0, 255)

    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


def compose_zones(paper):
    base = np.asarray(paper.convert("RGB"), dtype=np.float32).copy()
    prepared = []
    for z in ZONES:
        img = load_zone_image_v5(z)
        fw, fh = int(z["rx"] * 2 * 1.18), int(z["ry"] * 2 * 1.18)
        fitted = v2.cover_fit(img, fw, fh, z["anchor"]).convert("RGBA")
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        layer.paste(fitted, (int(z["cx"] - fw / 2), int(z["cy"] - fh / 2)))
        arr = np.asarray(layer, dtype=np.float32)[:, :, :3].copy()
        blur_arr = np.asarray(layer.convert("RGB").filter(ImageFilter.GaussianBlur(44)), dtype=np.float32)
        core, halo = v3.zone_masks(z)
        prepared.append((arr, blur_arr, core, halo))

    # 大范围同色洇染收淡（只在域外缘轻轻渗色，域内以实景为主）
    for arr, blur_arr, core, halo in prepared:
        ha = (halo * 0.20)[:, :, None]
        base = base * (1 - ha) + blur_arr * ha
    for arr, blur_arr, core, halo in prepared:
        ca = core[:, :, None]
        base = base * (1 - ca) + arr * ca
    return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def build_bg():
    paper = v3.make_paper()
    canvas = compose_zones(paper)
    canvas = v3.final_grade(canvas)
    canvas = v3.draw_frame(canvas)

    for kw in (LABEL_CANGYUAN, LABEL_HANHAI, LABEL_JIUXIAO):
        v3.draw_zone_label(canvas, **kw)
    v3.draw_ink_title(canvas)

    out = os.path.join(OUT_DIR, "world_map_bg.png")
    canvas.convert("RGB").save(out, "PNG")
    print("Saved bg:", out)
    return canvas


def draw_title_light(canvas):
    """全境清明长卷上的题名：夜空底色改月白字 + 靛蓝墨晕，朱印不变"""
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    f = v2.font(FONT_XINGKA, 68)
    cx, y0 = 1778, 78
    ink = (246, 240, 222, 248)
    glow_c = (22, 26, 46, 178)
    chars = "山河三界图"
    gl = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dg = ImageDraw.Draw(gl)
    y = y0
    for ch in chars:
        tw, th, b = v2.text_size(dg, ch, f)
        dg.text((cx - tw / 2 - b[0], y - b[1]), ch, font=f, fill=glow_c, stroke_width=8, stroke_fill=glow_c)
        y += int(th + 14)
    layer.alpha_composite(gl.filter(ImageFilter.GaussianBlur(7)))
    y = y0
    for ch in chars:
        tw, th, b = v2.text_size(d, ch, f)
        d.text((cx - tw / 2 - b[0], y - b[1]), ch, font=f, fill=ink)
        y += int(th + 14)
    ss = 46
    sx, sy = cx - ss / 2, y + 14
    d.rounded_rectangle([sx, sy, sx + ss, sy + ss], radius=5, fill=(158, 50, 40, 242))
    fs = v2.font(FONT_KAITI, 18)
    v2.draw_centered(d, cx, sy + 13, "负", fs, (250, 240, 222, 250))
    v2.draw_centered(d, cx, sy + 32, "岳", fs, (250, 240, 222, 250))
    canvas.alpha_composite(layer)


def load_full_scroll():
    """读取 AI「三界长卷」底图（青绿晨山 / 金漠雪岳 / 靛蓝星夜一整幅），修补水印并铺满 1920×1080。"""
    im = Image.open(os.path.join(SRC_V4, FULL_SRC_NAME)).convert("RGB")
    if im.size != (W, H):
        im = v2.cover_fit(im, W, H, (0.5, 0.5))
    arr = np.asarray(im, dtype=np.float32).copy()
    # 右下角「AI生成」水印：克隆左侧云海纹理羽化覆盖
    x0, y0, x1, y1 = 1752, 984, W, H
    sw = x1 - x0
    patch = arr[y0:y1, x0 - sw - 6:x1 - sw - 6].copy()
    hh, ww = y1 - y0, x1 - x0
    yy, xx = np.mgrid[0:hh, 0:ww].astype(np.float32)
    m = (v2.smoothstep((xx + 10.0) / 36.0) * v2.smoothstep(yy / 30.0))[:, :, None]
    arr[y0:y1, x0:x1] = arr[y0:y1, x0:x1] * (1 - m) + patch * m
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


def build_bg_full():
    """全境清明底图：三关皆通后整幅换成三界长卷 —— 苍原青绿延至左下、瀚海金漠铺满中下、九霄星夜云海笼住右上，处处皆景、无留白似雾。"""
    canvas = load_full_scroll().convert("RGBA")
    canvas = v3.final_grade(canvas)
    canvas = v3.draw_frame(canvas)
    for kw in (LABEL_CANGYUAN, LABEL_HANHAI, LABEL_JIUXIAO):
        v3.draw_zone_label(canvas, **kw)
    draw_title_light(canvas)

    out = os.path.join(OUT_DIR, FULL_BG_NAME)
    canvas.convert("RGB").save(out, "PNG")
    print("Saved bg full:", out)
    return canvas


def _dd_map(z):
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    ca, sa = math.cos(z["rot"]), math.sin(z["rot"])
    dx, dy = xx - z["cx"], yy - z["cy"]
    u = (dx * ca + dy * sa) / z["rx"]
    v = (-dx * sa + dy * ca) / z["ry"]
    d = np.sqrt(u * u + v * v)
    n1 = v2.smooth_noise(H, W, 110, 140, z["seed"])
    n2 = v2.smooth_noise(H, W, 44, 56, z["seed"] + 7)
    return d + (n1 - 0.5) * 0.34 + (n2 - 0.5) * 0.10


def build_fog_one(z, seed=55):
    dd = _dd_map(z)
    # 雾的轮廓与域面实景 (core 0.90, 0.24) 对齐：dd≤0.86 全罩、到 1.14 散尽 —— 雾只罩在景上，散后即见全幅实景
    cover = 1.0 - v2.smoothstep((dd - 0.86) / 0.28)
    w1 = v2.smooth_noise(H, W, 36, 150, seed)
    w2 = v2.smooth_noise(H, W, 12, 62, seed + 5)
    wisp = np.clip(0.62 * w1 + 0.38 * w2, 0.0, 1.0)
    # 薄雾：不跳跃时雾下景色「隐约可见」——中心 0.62~0.76 不透明度（约透出三成景致），边缘云丝更淡
    a = cover * (0.62 + 0.14 * wisp)
    a = np.clip(a, 0.0, 0.78)
    # 雾的色调贴近宣纸，略偏冷一点点
    rgb = np.zeros((H, W, 3), dtype=np.float32)
    rgb[:] = (250.0, 247.0, 240.0)
    rgba = np.dstack([rgb, a * 255.0]).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def build_fog():
    for i, z in enumerate(ZONES):
        zid = {"z1": 1, "z2": 2, "z3": 3}[z["key"]]
        fog = build_fog_one(z, seed=55 + zid * 17)
        out = os.path.join(OUT_DIR, FOG_NAMES[zid])
        fog.save(out, "PNG")
        print("Saved fog:", out)


# ============================================================================
# 四、关卡立绘 v4：去圆框 + 名胜古迹 + 祥云
# ============================================================================
THEME_V4 = {
    "grass": dict(lm="grass", lm_box=(300, 252), lm_dx=-10, lm_bottom=238,
                  stele_dx=104, stele_h=112, plaque=(40, 66, 58, 238),
                  accent=(58, 100, 88), cloud_fill=(250, 245, 232, 250)),
    "sky": dict(lm="sky", lm_box=(310, 250), lm_dx=-8, lm_bottom=238,
                stele_dx=132, stele_h=142, plaque=(38, 42, 72, 238),
                accent=(62, 68, 112), cloud_fill=(248, 245, 236, 250)),
    "desert": dict(lm="desert", lm_box=(300, 256), lm_dx=-6, lm_bottom=240,
                   stele_dx=98, stele_h=166, plaque=(74, 56, 40, 238),
                   accent=(130, 90, 54), cloud_fill=(250, 245, 234, 250)),
    # 终章：名胜本身即巍峨仙碑（瘦高）—— 不再另立旁侧记关小碑（免与神兽背负之碑「三碑并列」），地影收窄免两侧露边
    "free": dict(lm="free", lm_box=(336, 246), lm_dx=0, lm_bottom=246,
                 stele_dx=126, stele_h=190, side_stele=False, plaque=(90, 48, 42, 238),
                 accent=(134, 64, 48), cloud_fill=(250, 245, 234, 250),
                 shadow_w=64, shadow_y=(232, 260), shadow_alpha=34,
                 ground_w=56, ground_y=(228, 250)),
}


def build_stage_standee_v4(filename, stage_tag, stage_name, theme, landmarks):
    th = THEME_V4[theme]
    SS = 2
    Wc, Hc = 430 * SS, 390 * SS
    im = Image.new("RGBA", (Wc, Hc), (0, 0, 0, 0))
    cx = Wc // 2

    # 0. 极轻落影（瘦高立绘用较窄且上贴碑座的地影，避免两侧露成灰带）
    sw_ = th.get("shadow_w", 128)
    sy0, sy1 = th.get("shadow_y", (248, 288))
    sh = Image.new("RGBA", (Wc, Hc), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([cx - sw_ * SS, sy0 * SS, cx + sw_ * SS, sy1 * SS],
                               fill=(30, 28, 26, th.get("shadow_alpha", 46)))
    sh = sh.filter(ImageFilter.GaussianBlur(12 * SS))
    im.alpha_composite(sh)

    d = ImageDraw.Draw(im)

    # 1. 名胜古迹（透明底立绘，无圆框）+ 淡淡落影
    lm_raw = landmarks[th["lm"]].copy()
    lm_raw.thumbnail((th["lm_box"][0] * SS, th["lm_box"][1] * SS), Image.Resampling.LANCZOS)
    lx = cx + th["lm_dx"] * SS - lm_raw.width // 2
    ly = int(th["lm_bottom"] * SS) - lm_raw.height
    lm_sh = Image.new("RGBA", (Wc, Hc), (0, 0, 0, 0))
    a_sh = lm_raw.split()[3].point(lambda v: int(v * 0.30))
    dark = Image.new("RGBA", lm_raw.size, (34, 30, 26, 255))
    dark.putalpha(a_sh)
    lm_sh.paste(dark, (lx + 2 * SS, ly + 4 * SS), dark)
    lm_sh = lm_sh.filter(ImageFilter.GaussianBlur(5 * SS))
    im.alpha_composite(lm_sh)
    im.alpha_composite(lm_raw, (lx, ly))
    d = ImageDraw.Draw(im)

    # 2. 名胜之下仅留一笔淡墨地影（祥云只属于神兽脚下，立绘不再设祥云）
    gw_ = th.get("ground_w", 118)
    gy0, gy1 = th.get("ground_y", (244, 270))
    gd = Image.new("RGBA", (Wc, Hc), (0, 0, 0, 0))
    dg = ImageDraw.Draw(gd)
    dg.ellipse([cx - gw_ * SS, gy0 * SS, cx + gw_ * SS, gy1 * SS], fill=(52, 48, 44, 58))
    gd = gd.filter(ImageFilter.GaussianBlur(5 * SS))
    im.alpha_composite(gd)
    d = ImageDraw.Draw(im)

    # 3. 逐关增高的【负岳】神碑（立于名胜右侧；终章立绘自身即巨碑，不再另立）
    if th.get("side_stele", True):
        _draw_side_stele(d, cx, th, SS)
    d = ImageDraw.Draw(im)

    # 4. 素签匾额
    _draw_plaque(d, cx, th, SS, stage_tag, stage_name)

    out = im.resize((Wc // SS, Hc // SS), Image.Resampling.LANCZOS)
    path = os.path.join(OUT_DIR, filename)
    out.save(path, "PNG")
    print("Saved standee:", path)
    return out


def _draw_side_stele(d, cx, th, SS):
    stele_h = th["stele_h"]
    sx = cx + th["stele_dx"] * SS
    sy_bot = 246 * SS
    sy_top = sy_bot - stele_h * SS
    d.ellipse([sx - 30 * SS, sy_top - 18 * SS, sx + 30 * SS, sy_bot + 6 * SS], fill=(240, 212, 146, 42))
    d.rectangle([sx - 15 * SS, sy_top, sx + 15 * SS, sy_bot], fill=(64, 72, 82, 255), outline=(210, 180, 122, 245), width=3 * SS // 2 + 1)
    d.polygon([(sx - 23 * SS, sy_top), (sx, sy_top - 21 * SS), (sx + 23 * SS, sy_top)], fill=(212, 174, 110, 255), outline=(96, 66, 34, 230))
    sf = v2.font(FONT_XINGKA, 24 * SS)
    v2.draw_centered(d, sx, sy_top + 24 * SS, "负", sf, (248, 230, 176, 255))
    v2.draw_centered(d, sx, sy_top + 54 * SS, "岳", sf, (248, 230, 176, 255))


def _draw_plaque(d, cx, th, SS, stage_tag, stage_name):
    # 4. 素签匾额
    pw, ph = 296 * SS, 72 * SS
    px0, py0 = cx - pw // 2, 302 * SS
    d.rounded_rectangle([px0 + 3 * SS, py0 + 5 * SS, px0 + pw + 3 * SS, py0 + ph + 5 * SS], radius=14 * SS, fill=(26, 22, 20, 92))
    d.rounded_rectangle([px0, py0, px0 + pw, py0 + ph], radius=14 * SS, fill=th["plaque"], outline=(202, 182, 146, 230), width=3 * SS // 2 + 1)
    tag_f = v2.font(FONT_KAITI, 20 * SS)
    tb = d.textbbox((0, 0), stage_tag, font=tag_f)
    tw = tb[2] - tb[0]
    d.rounded_rectangle([cx - tw / 2 - 18 * SS, py0 - 17 * SS, cx + tw / 2 + 18 * SS, py0 + 15 * SS], radius=10 * SS,
                        fill=(*th["accent"], 242), outline=(206, 190, 158, 220), width=2 * SS // 2 + 1)
    v2.draw_centered(d, cx, py0 - 1 * SS, stage_tag, tag_f, (244, 236, 218, 250))
    name_f = v2.font(FONT_XINGKA, 42 * SS)
    v2.draw_centered(d, cx, py0 + 42 * SS, stage_name, name_f, (242, 232, 210, 250))


def build_all_cards(landmarks):
    return [
        build_stage_standee_v4(CARD_NAMES[0], "第一关", "苍原初辟", "grass", landmarks),
        build_stage_standee_v4(CARD_NAMES[1], "第二关", "九霄星汉", "sky", landmarks),
        build_stage_standee_v4(CARD_NAMES[2], "第三关", "瀚海雪岳", "desert", landmarks),
        build_stage_standee_v4(CARD_NAMES[3], "终章 · 自由经营", "九州同辉", "free", landmarks),
    ]


# ============================================================================
# 五、神兽 2D 精灵（脚下改为祥云）
# ============================================================================
def build_bixi():
    import build_world_map_assets as legacy
    legacy.OUT_DIR = OUT_DIR
    orig = legacy.draw_crisp_cloud_pedestal

    def patched(draw, cx, cy, scale=1.0, fill=(250, 244, 232, 248), outline=None, gold=None, **kw):
        fill = tuple(fill)
        if len(fill) == 3:
            fill = (*fill, 250)
        # legacy 传入的 fill 带透明度（236/195），是叠加用的；祥云本身要有实体感
        solid = (fill[0], fill[1], fill[2], 250)
        draw_xiangyun(draw, cx, cy - 8 * scale, scale=scale * 1.02, fill=solid,
                      outline=(56, 52, 50), gold=(182, 148, 92), shade=(232, 220, 197))

    legacy.draw_crisp_cloud_pedestal = patched
    try:
        b_idle = legacy.build_bixi_2d_cartoon("bixi_2d_idle.png", jumping=False)
        b_jump = legacy.build_bixi_2d_cartoon("bixi_2d_jump.png", jumping=True)
    finally:
        legacy.draw_crisp_cloud_pedestal = orig
    return b_idle, b_jump


# ============================================================================
# 六、状态合成图（审阅用）
# ============================================================================
def render_state(active_stage, cards, bixi_idle, out_name, cleared=()):
    """cleared：已通关的关卡集合（对应域雾永久消失）。驻留关卡所在域雾必散，其余未通关之域保留薄雾；
    第三关（或终章）通关后，底图整体换成「全境清明」三界长卷，不再有似雾的宣纸留白。"""
    full_clear = (3 in cleared) or (4 in cleared)
    bg = Image.open(os.path.join(OUT_DIR, FULL_BG_NAME if full_clear else "world_map_bg.png")).convert("RGBA")
    comp = bg.copy()
    active_zone = STAGE_ZONE.get(active_stage, 1)
    visited = {STAGE_ZONE.get(s, 0) for s in cleared} | {active_zone}
    if 0 in visited or 4 in cleared:
        visited = {1, 2, 3}
    for zid in (1, 2, 3):
        fog = Image.open(os.path.join(OUT_DIR, FOG_NAMES[zid])).convert("RGBA")
        if zid in visited:
            continue   # 雾散：不在该域上叠加雾层
        comp.alpha_composite(fog)
    for img, (x, y) in zip(cards, STAGE_POSITIONS):
        comp.alpha_composite(img, (x - img.width // 2, y - int(img.height * 0.56)))
    # 神兽
    bixi = ImageEnhance.Color(bixi_idle.convert("RGB")).enhance(0.9)
    r, g, b = bixi.split()
    bixi = Image.merge("RGBA", (r, g, b, bixi_idle.split()[3]))
    idx = active_stage - 1
    sx, sy = STAGE_POSITIONS[idx]
    ox, oy = BIXI_OFFSETS[idx]
    comp.alpha_composite(bixi, (sx + ox - bixi.width // 2, sy + oy - bixi.height // 2))

    out = os.path.join(REVIEW_DIR, out_name)
    comp.convert("RGB").save(out, "PNG")
    print("Saved:", out)


def build_states():
    cards = [Image.open(os.path.join(OUT_DIR, n)).convert("RGBA") for n in CARD_NAMES]
    bixi_idle = Image.open(os.path.join(OUT_DIR, "bixi_2d_idle.png")).convert("RGBA")
    # state_1：初始（第一关驻留，后两域仅罩薄雾、隐约见景）
    render_state(1, cards, bixi_idle, "state_1.png", cleared=())
    # state_2：第一关通关后跃至第二关（苍原雾永久消失，九霄随跃迁散尽，瀚海仍薄雾）
    render_state(2, cards, bixi_idle, "state_2.png", cleared=(1,))
    # state_3：一、二关通关后跃至第三关（三域皆明）
    render_state(3, cards, bixi_idle, "state_3.png", cleared=(1, 2))
    # state_4：三关皆通关，终章全图雾散
    render_state(4, cards, bixi_idle, "state_4.png", cleared=(1, 2, 3))


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "all"
    if mode in ("bg", "all"):
        build_bg()
    if mode in ("bg", "fullbg", "all"):
        build_bg_full()
    if mode in ("fog", "all"):
        build_fog()
    if mode in ("cards", "all"):
        lm = build_landmarks()
        build_all_cards(lm)
    if mode in ("bixi", "all"):
        build_bixi()
    if mode in ("states", "all"):
        build_states()
