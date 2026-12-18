# -*- coding: utf-8 -*-
"""
《大明织造录》五维布料与“先布料→再成衣”两段式素材生成器
====================================================================
严格按照五维顺序：材质 → 织法 → 提花 → 染色 → 绣花
- 材质 (3): cotton(棉), ramie(麻), silk(丝)
- 织法 (3): juan(绢), luo(罗), jin(锦)
- 提花 (5): none(无), cloud(四合如意云), small_lotus(缠枝宝相莲), branch_flower(折枝四季花), sea_cliff(海水江崖纹)
- 染色 (7): plain(素色), crimson(绯), blue(青), green(绿), black(玄), deep_purple(深紫), brown(褐色)
- 绣花 (5): none(无), embroidered_cloud(彩云绣), embroidered_peony(折枝牡丹绣), embroidered_lotus(缠枝莲绣), embroidered_crane(仙鹤祥瑞绣)

硬性约束：
1. 材质 == ramie(麻) => 织法必须为 juan(绢)，提花必须为 none(无)
2. 织法 == jin(锦)   => 提花不能为 none(无)

产出目录：
- game_project/assets/costumes/fabrics/<material>_<weave>.png (7 张 512x512 RGBA 无缝肌理图: R=高度, G=丝光, B=罗眼镂空)
- game_project/assets/costumes/fabrics/bolt_mask.png & bolt_frame.png (768x960 布匹卷轴展示遮罩与紫檀卷轴装饰层)
- game_project/assets/costumes/embroideries/<id>.png (4 张 512x512 RGBA 透明底工笔彩丝绣花图)
- game_project/assets/costumes/fabrics/samples/*.png (典型五维布料实物成品图)
- game_project/assets/costumes/previews/fabric_tag_matrix.png (12 块典型布料标签矩阵图)
- game_project/assets/costumes/previews/fabric_to_garment_pipeline.png (3 组“先布料→再成衣(长袍/短衣/裙子)”两段式对照图)
- game_project/assets/costumes/fabric_manifest.json (完整规则与资产索引)
"""

from __future__ import annotations

import json
import math
import os
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

# ---------------------------------------------------------------------------
# Paths
# ---------------------------------------------------------------------------
PROJECT_ROOT = Path(r"C:\Users\ZhuanZ\orca\workspaces\MingZhizao_Hackathon\游戏玩法探讨")
COSTUMES_DIR = PROJECT_ROOT / "game_project" / "assets" / "costumes"
FABRICS_DIR = COSTUMES_DIR / "fabrics"
SAMPLES_DIR = FABRICS_DIR / "samples"
EMBROIDERIES_DIR = COSTUMES_DIR / "embroideries"
PATTERNS_DIR = COSTUMES_DIR / "patterns"
TEMPLATES_DIR = COSTUMES_DIR / "templates"
PREVIEWS_DIR = COSTUMES_DIR / "previews"
FONT_PATH = PROJECT_ROOT / "game_project" / "assets" / "fonts" / "NotoSansSC-VF.ttf"

# ---------------------------------------------------------------------------
# 5-Dimension Canonical Definitions
# ---------------------------------------------------------------------------
MATERIALS = [
    {"id": "cotton", "label": "棉", "desc": "柔软哑光，细密棉纤肌理，亲肤耐穿", "sheen_base": 0.14, "contrast": 1.06, "value": 12},
    {"id": "ramie", "label": "麻", "desc": "粗犷竹节苎麻，清凉挺括（仅限平纹绢织、无提花）", "sheen_base": 0.08, "contrast": 1.22, "value": 11},
    {"id": "silk", "label": "丝", "desc": "湖丝熟练，柔润流光，官服礼服上品", "sheen_base": 0.54, "contrast": 0.98, "value": 24},
]

WEAVES = [
    {"id": "juan", "label": "绢", "desc": "细密平纹交织，素雅匀净", "sheen_add": 0.04, "openwork": 0.0, "gold": 0.0, "value_mult": 1.0},
    {"id": "luo", "label": "罗", "desc": "明代绞经镂空纱罗，轻盈透气现孔眼", "sheen_add": 0.10, "openwork": 0.85, "gold": 0.04, "value_mult": 1.28},
    {"id": "jin", "label": "锦", "desc": "重纬织锦提花，华贵厚重（必须配提花纹样）", "sheen_add": 0.22, "openwork": 0.0, "gold": 0.58, "value_mult": 1.65},
]

JACQUARDS = [
    {"id": "none", "label": "无", "pattern_file": "patterns/plain.png", "strength": 0.0, "scale": 4.0},
    {"id": "cloud", "label": "四合如意云", "pattern_file": "patterns/cloud.png", "strength": 0.46, "scale": 4.2},
    {"id": "small_lotus", "label": "缠枝宝相莲", "pattern_file": "patterns/small_lotus.png", "strength": 0.44, "scale": 4.2},
    {"id": "branch_flower", "label": "折枝四季花", "pattern_file": "patterns/branch_flower.png", "strength": 0.46, "scale": 3.8},
    {"id": "sea_cliff", "label": "海水江崖纹", "pattern_file": "patterns/sea_cliff.png", "strength": 0.50, "scale": 4.4},
]

DYES = [
    {"id": "plain", "label": "素色", "full_label": "素色（无色）", "hex": "#EBE3D0", "rgb": (235, 227, 208), "note": "本色素白，未施草木染"},
    {"id": "crimson", "label": "绯", "full_label": "茜草绯红", "hex": "#A6362E", "rgb": (166, 54, 46), "note": "1–4品官服正色 / 昏礼吉服"},
    {"id": "blue", "label": "青", "full_label": "蓼蓝官青", "hex": "#2E5874", "rgb": (46, 88, 116), "note": "5–7品官服正色 / 士人道袍"},
    {"id": "green", "label": "绿", "full_label": "槐蓝官绿", "hex": "#3A6C4F", "rgb": (58, 108, 79), "note": "8–9品官服正色 / 雅致裙襕"},
    {"id": "black", "label": "玄", "full_label": "橡碗玄黑", "hex": "#2A2D34", "rgb": (42, 45, 52), "note": "军礼战袍 / 沉稳缘边"},
    {"id": "deep_purple", "label": "深紫", "full_label": "紫草深紫", "hex": "#4A2648", "rgb": (74, 38, 72), "note": "明代深沉紫草绛紫，端庄贵气"},
    {"id": "brown", "label": "褐色", "full_label": "沉香古褐", "hex": "#76563E", "rgb": (118, 86, 62), "note": "民间常服 / 农工耐污古褐"},
]

EMBROIDERIES = [
    {"id": "none", "label": "无", "file": "", "strength": 0.0, "scale": 3.4},
    {"id": "embroidered_cloud", "label": "彩云绣", "file": "embroideries/embroidered_cloud.png", "strength": 0.92, "scale": 3.4},
    {"id": "embroidered_peony", "label": "折枝牡丹绣", "file": "embroideries/embroidered_peony.png", "strength": 0.94, "scale": 3.2},
    {"id": "embroidered_lotus", "label": "缠枝莲绣", "file": "embroideries/embroidered_lotus.png", "strength": 0.92, "scale": 3.4},
    {"id": "embroidered_crane", "label": "仙鹤祥瑞绣", "file": "embroideries/embroidered_crane.png", "strength": 0.96, "scale": 3.0},
]

FORM_CATEGORIES = [
    {
        "id": "robe",
        "label": "长袍",
        "forms": [
            "civil_round_collar",
            "scholar_dao_robe",
            "scholar_lanshan",
            "merchant_zhishen",
            "military_yesa",
            "imperial_feiyu_robe",
        ],
    },
    {
        "id": "short_jacket",
        "label": "短衣",
        "forms": [
            "farmer_duanhe",
            "artisan_workwear",
            "military_padded",
            "winter_cotton_ao",
        ],
    },
    {
        "id": "skirt_set",
        "label": "裙子",
        "forms": [
            "common_aoqun",
            "lady_bijia_jifu",
            "lady_wedding",
        ],
    },
]

LEGAL_MATERIAL_WEAVES = [
    ("cotton", "juan"),
    ("cotton", "luo"),
    ("cotton", "jin"),
    ("ramie", "juan"),
    ("silk", "juan"),
    ("silk", "luo"),
    ("silk", "jin"),
]

DYE_BY_ID = {d["id"]: d for d in DYES}
MAT_BY_ID = {m["id"]: m for m in MATERIALS}
WEAVE_BY_ID = {w["id"]: w for w in WEAVES}
JACQ_BY_ID = {j["id"]: j for j in JACQUARDS}
EMB_BY_ID = {e["id"]: e for e in EMBROIDERIES}


def validate_fabric_spec(spec: Dict[str, str]) -> Tuple[bool, str]:
    mat = spec.get("material", "cotton")
    weave = spec.get("weave", "juan")
    jacq = spec.get("jacquard", "none")
    dye = spec.get("dye", "plain")
    emb = spec.get("embroidery", "none")
    if mat not in MAT_BY_ID:
        return False, f"未知材质: {mat}"
    if weave not in WEAVE_BY_ID:
        return False, f"未知织法: {weave}"
    if jacq not in JACQ_BY_ID:
        return False, f"未知提花: {jacq}"
    if dye not in DYE_BY_ID:
        return False, f"未知染色: {dye}"
    if emb not in EMB_BY_ID:
        return False, f"未知绣花: {emb}"
    if mat == "ramie":
        if weave != "juan":
            return False, "材质为「麻」时，织法只能为「绢」"
        if jacq != "none":
            return False, "材质为「麻」时，提花只能为「无」"
    if weave == "jin" and jacq == "none":
        return False, "织法为「锦」时，提花不能为「无」"
    return True, "合乎织造规制"


def format_fabric_tags(spec: Dict[str, str]) -> str:
    return " · ".join([
        MAT_BY_ID[spec["material"]]["label"],
        WEAVE_BY_ID[spec["weave"]]["label"],
        "提花:" + JACQ_BY_ID[spec["jacquard"]]["label"],
        DYE_BY_ID[spec["dye"]]["label"],
        "绣:" + EMB_BY_ID[spec["embroidery"]]["label"],
    ])


def load_font(size: int) -> ImageFont.FreeTypeFont:
    candidates = [
        str(FONT_PATH),
        r"C:\Windows\Fonts\msyh.ttc",
        r"C:\Windows\Fonts\simhei.ttf",
        r"C:\Windows\Fonts\simsun.ttc",
    ]
    for c in candidates:
        if os.path.exists(c):
            try:
                return ImageFont.truetype(c, size)
            except Exception:
                pass
    return ImageFont.load_default()


# ---------------------------------------------------------------------------
# 1. Seamless Procedural Material x Weave Micro-Texture Generator (512x512)
#    Channels: R = weave_height, G = silk_sheen, B = luo_openwork, A = 255
# ---------------------------------------------------------------------------
def _periodic_noise(size: int, freq_x: int, freq_y: int, seed: int) -> np.ndarray:
    """Generate smooth 2D periodic noise on [0, 1] with exact tile wrap."""
    rng = np.random.default_rng(seed)
    grid = rng.uniform(0.0, 1.0, (freq_y, freq_x)).astype(np.float32)
    y = np.linspace(0, freq_y, size, endpoint=False)
    x = np.linspace(0, freq_x, size, endpoint=False)
    yi = np.floor(y).astype(int) % freq_y
    xi = np.floor(x).astype(int) % freq_x
    yi1 = (yi + 1) % freq_y
    xi1 = (xi + 1) % freq_x
    ty = (y - np.floor(y)).astype(np.float32)
    tx = (x - np.floor(x)).astype(np.float32)
    # smoothstep
    ty = ty * ty * (3.0 - 2.0 * ty)
    tx = tx * tx * (3.0 - 2.0 * tx)
    c00 = grid[yi[:, None], xi[None, :]]
    c10 = grid[yi[:, None], xi1[None, :]]
    c01 = grid[yi1[:, None], xi[None, :]]
    c11 = grid[yi1[:, None], xi1[None, :]]
    top = c00 * (1.0 - tx[None, :]) + c10 * tx[None, :]
    bot = c01 * (1.0 - tx[None, :]) + c11 * tx[None, :]
    return top * (1.0 - ty[:, None]) + bot * ty[:, None]


def build_material_weave_texture(material: str, weave: str, size: int = 512) -> Image.Image:
    y_idx, x_idx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = x_idx / size  # [0, 1)
    v = y_idx / size  # [0, 1)
    tau = 2.0 * math.pi

    seed_base = (hash(f"{material}_{weave}") & 0xFFFF) + 101
    fine_grain = _periodic_noise(size, 64, 64, seed_base)
    med_grain = _periodic_noise(size, 16, 16, seed_base + 7)
    slub_h = _periodic_noise(size, 8, 64, seed_base + 19)
    slub_v = _periodic_noise(size, 64, 8, seed_base + 31)

    height = np.full((size, size), 0.50, dtype=np.float32)
    sheen = np.full((size, size), 0.15, dtype=np.float32)
    openwork = np.zeros((size, size), dtype=np.float32)

    if weave == "juan":
        if material == "ramie":
            # 麻·绢：粗犷竹节平纹，纵横经纬清晰且有粗细不均竹节感
            warp = np.sin(u * 48.0 * tau)
            weft = np.sin(v * 44.0 * tau)
            checker = np.sin(u * 24.0 * tau) * np.sin(v * 22.0 * tau)
            slub = (slub_h - 0.5) * 0.42 + (slub_v - 0.5) * 0.36
            height = 0.50 + 0.14 * warp + 0.14 * weft + 0.10 * checker + slub + (fine_grain - 0.5) * 0.18
            sheen = 0.05 + 0.06 * np.clip(height, 0.0, 1.0)
        elif material == "cotton":
            # 棉·绢：细密柔和棉平纹，微哑光绒感
            warp = np.sin(u * 64.0 * tau)
            weft = np.sin(v * 64.0 * tau)
            checker = np.sin(u * 32.0 * tau) * np.sin(v * 32.0 * tau)
            height = 0.50 + 0.09 * warp + 0.09 * weft + 0.08 * checker + (fine_grain - 0.5) * 0.15 + (med_grain - 0.5) * 0.08
            sheen = 0.12 + 0.08 * med_grain + 0.04 * warp
        else:
            # 丝·绢：极细高密真丝平绢，柔和斜向珍珠丝光
            warp = np.sin(u * 96.0 * tau)
            weft = np.sin(v * 96.0 * tau)
            checker = np.sin(u * 48.0 * tau) * np.sin(v * 48.0 * tau)
            silk_wave = 0.5 + 0.5 * np.sin((u * 2.0 + v * 1.0) * tau + 0.5 * np.sin(v * 3.0 * tau))
            height = 0.52 + 0.045 * warp + 0.045 * weft + 0.04 * checker + 0.06 * (silk_wave - 0.5) + (fine_grain - 0.5) * 0.04
            sheen = 0.52 + 0.34 * (silk_wave ** 1.6) + 0.06 * warp

    elif weave == "luo":
        # 明代绞经纱罗：清晰规律菱形/横列微孔眼
        cols = 24.0 if material == "cotton" else 32.0
        rows = 24.0 if material == "cotton" else 32.0
        # 交错菱形孔眼中心
        gx = (u * cols) % 1.0
        gy = (v * rows) % 1.0
        row_parity = np.floor(v * rows) % 2.0
        gx_shift = (u * cols + 0.5 * row_parity) % 1.0
        dx = gx_shift - 0.5
        dy = gy - 0.5
        # 椭圆菱形罗眼
        dist = np.sqrt((dx / 0.34) ** 2 + (dy / 0.25) ** 2)
        hole = np.clip(1.0 - np.clip((dist - 0.42) / 0.38, 0.0, 1.0), 0.0, 1.0)
        # 绞经棱线围绕孔眼
        twist_ridge = np.exp(-((dist - 0.95) ** 2) / 0.14)
        fine_warp = np.sin(u * (cols * 3.0) * tau)
        fine_weft = np.sin(v * (rows * 3.0) * tau)
        if material == "cotton":
            height = 0.52 + 0.16 * twist_ridge - 0.22 * hole + 0.06 * fine_warp + 0.05 * fine_weft + (fine_grain - 0.5) * 0.12
            sheen = 0.16 + 0.10 * twist_ridge - 0.08 * hole
            openwork = np.clip(hole * 0.88, 0.0, 1.0)
        else:
            silk_wave = 0.5 + 0.5 * np.sin((u * 3.0 + v * 1.0) * tau + 0.4 * np.sin(v * 4.0 * tau))
            height = 0.54 + 0.15 * twist_ridge - 0.18 * hole + 0.04 * fine_warp + 0.05 * (silk_wave - 0.5) + (fine_grain - 0.5) * 0.04
            sheen = 0.56 + 0.30 * (silk_wave ** 1.5) + 0.12 * twist_ridge - 0.24 * hole
            openwork = np.clip(hole * 0.95, 0.0, 1.0)

    elif weave == "jin":
        # 重纬提花织锦：立体斜纹浮线 + 细密菱格织锦暗底 + 华贵缎光
        twill_a = np.sin((u * 48.0 + v * 48.0) * tau)
        twill_b = np.sin((u * 16.0 - v * 16.0) * tau)
        brocade_diamond = np.abs(np.sin(u * 8.0 * tau)) * np.abs(np.sin(v * 8.0 * tau))
        weft_rib = np.sin(v * 80.0 * tau)
        if material == "cotton":
            height = 0.50 + 0.12 * twill_a + 0.07 * twill_b + 0.10 * (brocade_diamond - 0.4) + 0.05 * weft_rib + (fine_grain - 0.5) * 0.10
            sheen = 0.28 + 0.22 * brocade_diamond + 0.08 * np.clip(twill_a, 0.0, 1.0)
        else:
            satin_wave = 0.5 + 0.5 * np.sin((u * 2.0 + v * 2.0) * tau + 0.6 * np.sin(u * 4.0 * tau))
            height = 0.53 + 0.09 * twill_a + 0.06 * twill_b + 0.12 * (brocade_diamond - 0.4) + 0.04 * weft_rib + (fine_grain - 0.5) * 0.03
            sheen = 0.66 + 0.28 * (satin_wave ** 1.4) + 0.14 * brocade_diamond

    r = np.clip(height * 255.0, 0, 255).astype(np.uint8)
    g = np.clip(sheen * 255.0, 0, 255).astype(np.uint8)
    b = np.clip(openwork * 255.0, 0, 255).astype(np.uint8)
    a = np.full((size, size), 255, dtype=np.uint8)
    rgba = np.stack([r, g, b, a], axis=-1)
    return Image.fromarray(rgba, mode="RGBA")


# ---------------------------------------------------------------------------
# 2. Gongbi Silk Embroidery Textures (512x512 RGBA, seamless 2x2 tile)
#    Rich multi-color thread embroidery with directional stitch sheen & gold outline
# ---------------------------------------------------------------------------
def _draw_wrapped(draw: ImageDraw.ImageDraw, size: int, fn, cx: float, cy: float, *args, **kwargs):
    for ox in (-size, 0, size):
        for oy in (-size, 0, size):
            fn(draw, cx + ox, cy + oy, *args, **kwargs)


def _add_stitch_texture(img: Image.Image) -> Image.Image:
    """Apply subtle directional silk embroidery stitch grain over non-transparent pixels."""
    arr = np.array(img, dtype=np.float32)
    h, w, _ = arr.shape
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    # Fine diagonal satin-stitch micro-ridges
    stitch = 0.5 + 0.5 * np.sin((x * 1.45 + y * 0.65) * 1.6)
    cross = 0.5 + 0.5 * np.sin((x * 0.4 - y * 1.2) * 2.1)
    mod = 0.90 + 0.14 * stitch + 0.05 * cross
    alpha_mask = arr[:, :, 3:4] > 12.0
    rgb = np.where(alpha_mask, np.clip(arr[:, :, :3] * mod[:, :, None], 0, 255), arr[:, :, :3])
    out = np.concatenate([rgb, arr[:, :, 3:4]], axis=-1).astype(np.uint8)
    return Image.fromarray(out, mode="RGBA")


def _draw_ruyi_cloud_emb(d: ImageDraw.ImageDraw, cx: float, cy: float, scale: float):
    # Gold outline + layered cinnabar/teal/ivory Ming cloud embroidery
    gold = (228, 190, 96, 245)
    gold_hi = (250, 224, 146, 255)
    cinnabar = (196, 66, 54, 240)
    jade = (84, 152, 134, 240)
    ivory = (246, 236, 212, 245)

    # Trailing tail ribbon
    tail_pts = [
        (cx - 46 * scale, cy + 16 * scale),
        (cx - 10 * scale, cy + 28 * scale),
        (cx + 38 * scale, cy + 22 * scale),
        (cx + 76 * scale, cy + 36 * scale),
        (cx + 42 * scale, cy + 38 * scale),
        (cx - 8 * scale, cy + 40 * scale),
    ]
    d.polygon(tail_pts, fill=jade, outline=gold)

    # Three cloud lobes (Ming ruyi head)
    lobes = [
        (cx - 34 * scale, cy + 4 * scale, 26 * scale, 22 * scale, jade),
        (cx + 34 * scale, cy + 4 * scale, 26 * scale, 22 * scale, jade),
        (cx, cy - 12 * scale, 34 * scale, 28 * scale, cinnabar),
        (cx, cy - 10 * scale, 22 * scale, 18 * scale, ivory),
    ]
    for lx, ly, rx, ry, col in lobes:
        d.ellipse([lx - rx - 3 * scale, ly - ry - 3 * scale, lx + rx + 3 * scale, ly + ry + 3 * scale], fill=gold)
        d.ellipse([lx - rx, ly - ry, lx + rx, ly + ry], fill=col)

    # Inner spiral gold couching lines
    for lx, ly, r in [(cx - 32 * scale, cy + 4 * scale, 12 * scale), (cx + 32 * scale, cy + 4 * scale, 12 * scale), (cx, cy - 10 * scale, 14 * scale)]:
        d.arc([lx - r, ly - r, lx + r, ly + r], 30, 310, fill=gold_hi, width=max(2, int(3 * scale)))


def _draw_peony_emb(d: ImageDraw.ImageDraw, cx: float, cy: float, scale: float):
    gold = (232, 194, 98, 250)
    leaf_dark = (52, 108, 78, 242)
    leaf_hi = (98, 156, 108, 245)
    stem = (118, 92, 54, 245)
    petal_deep = (182, 54, 64, 244)
    petal_mid = (224, 118, 122, 245)
    petal_light = (248, 218, 206, 250)

    # Branch stem
    d.line([(cx - 64 * scale, cy + 52 * scale), (cx - 18 * scale, cy + 16 * scale), (cx + 46 * scale, cy - 36 * scale)], fill=stem, width=max(3, int(5 * scale)))

    # Leaves
    leaf_specs = [
        (cx - 44 * scale, cy + 28 * scale, -0.5, 28 * scale, 13 * scale),
        (cx - 12 * scale, cy + 44 * scale, 0.4, 30 * scale, 14 * scale),
        (cx + 46 * scale, cy + 12 * scale, -0.35, 30 * scale, 13 * scale),
        (cx + 34 * scale, cy - 36 * scale, 0.6, 24 * scale, 11 * scale),
    ]
    for lx, ly, ang, rx, ry in leaf_specs:
        pts = []
        for k in range(16):
            th = k * 2.0 * math.pi / 16.0
            px = math.cos(th) * rx
            py = math.sin(th) * ry
            qx = lx + px * math.cos(ang) - py * math.sin(ang)
            qy = ly + px * math.sin(ang) + py * math.cos(ang)
            pts.append((qx, qy))
        d.polygon(pts, fill=leaf_dark, outline=gold)
        # Inner leaf vein
        d.line([(lx - rx * 0.7 * math.cos(ang), ly - rx * 0.7 * math.sin(ang)),
                (lx + rx * 0.7 * math.cos(ang), ly + rx * 0.7 * math.sin(ang))], fill=leaf_hi, width=max(2, int(2.5 * scale)))

    # Layered peony petals
    for ring, (cnt, rad, prx, pry, col) in enumerate([
        (8, 28 * scale, 22 * scale, 17 * scale, petal_deep),
        (7, 18 * scale, 17 * scale, 13 * scale, petal_mid),
        (5, 9 * scale, 12 * scale, 9 * scale, petal_light),
    ]):
        for i in range(cnt):
            ang = i * 2.0 * math.pi / cnt + ring * 0.35
            px = cx + math.cos(ang) * rad
            py = cy + math.sin(ang) * rad
            d.ellipse([px - prx - 2, py - pry - 2, px + prx + 2, py + pry + 2], fill=gold)
            d.ellipse([px - prx, py - pry, px + prx, py + pry], fill=col)

    # Golden stamen cluster
    d.ellipse([cx - 11 * scale, cy - 11 * scale, cx + 11 * scale, cy + 11 * scale], fill=(214, 152, 42, 255), outline=gold)
    for i in range(8):
        ang = i * math.pi / 4.0
        sx = cx + math.cos(ang) * 7 * scale
        sy = cy + math.sin(ang) * 7 * scale
        d.ellipse([sx - 2.5 * scale, sy - 2.5 * scale, sx + 2.5 * scale, sy + 2.5 * scale], fill=(255, 236, 168, 255))


def _draw_lotus_emb(d: ImageDraw.ImageDraw, cx: float, cy: float, scale: float):
    gold = (232, 192, 92, 250)
    gold_hi = (252, 228, 154, 255)
    teal = (62, 134, 118, 244)
    coral = (206, 86, 72, 244)
    ivory = (248, 238, 214, 248)

    # Flowing gold scroll vine
    for sign in (-1, 1):
        d.arc(
            [cx + sign * 24 * scale - 44 * scale, cy - 44 * scale, cx + sign * 24 * scale + 44 * scale, cy + 44 * scale],
            20 if sign > 0 else 200,
            160 if sign > 0 else 340,
            fill=gold,
            width=max(3, int(5 * scale)),
        )
        # Curled teal vine leaf
        lx = cx + sign * 58 * scale
        ly = cy + sign * 14 * scale
        d.ellipse([lx - 16 * scale, ly - 9 * scale, lx + 16 * scale, ly + 9 * scale], fill=teal, outline=gold)

    # Baoxiang lotus petals (8 pointed petals)
    for i in range(8):
        ang = i * math.pi / 4.0
        p_tip = (cx + math.cos(ang) * 44 * scale, cy + math.sin(ang) * 44 * scale)
        p_l = (cx + math.cos(ang - 0.32) * 20 * scale, cy + math.sin(ang - 0.32) * 20 * scale)
        p_r = (cx + math.cos(ang + 0.32) * 20 * scale, cy + math.sin(ang + 0.32) * 20 * scale)
        col = coral if i % 2 == 0 else ivory
        d.polygon([(cx, cy), p_l, p_tip, p_r], fill=col, outline=gold)

    # Inner lotus heart
    d.ellipse([cx - 17 * scale, cy - 17 * scale, cx + 17 * scale, cy + 17 * scale], fill=teal, outline=gold_hi, width=max(2, int(3 * scale)))
    d.ellipse([cx - 9 * scale, cy - 9 * scale, cx + 9 * scale, cy + 9 * scale], fill=gold_hi)


def _draw_crane_emb(d: ImageDraw.ImageDraw, cx: float, cy: float, scale: float):
    gold = (234, 198, 102, 250)
    ivory = (248, 244, 232, 252)
    feather_shade = (212, 208, 198, 246)
    ink = (38, 42, 48, 248)
    crown = (198, 46, 42, 255)
    cloud_teal = (76, 144, 128, 235)

    # Small auspicious cloud beneath crane
    d.ellipse([cx - 46 * scale, cy + 32 * scale, cx + 4 * scale, cy + 56 * scale], fill=cloud_teal, outline=gold)
    d.ellipse([cx - 10 * scale, cy + 28 * scale, cx + 42 * scale, cy + 52 * scale], fill=cloud_teal, outline=gold)

    # Upper sweeping wing
    wing_u = [
        (cx - 10 * scale, cy - 2 * scale),
        (cx - 58 * scale, cy - 48 * scale),
        (cx - 24 * scale, cy - 56 * scale),
        (cx + 12 * scale, cy - 34 * scale),
        (cx + 16 * scale, cy - 8 * scale),
    ]
    d.polygon(wing_u, fill=ivory, outline=gold)
    # Lower wing
    wing_d = [
        (cx - 6 * scale, cy + 4 * scale),
        (cx + 58 * scale, cy - 34 * scale),
        (cx + 68 * scale, cy - 8 * scale),
        (cx + 28 * scale, cy + 14 * scale),
    ]
    d.polygon(wing_d, fill=feather_shade, outline=gold)
    # Ink wing tips
    for fx, fy in [(-50, -44), (-36, -48), (56, -24), (62, -12)]:
        d.ellipse([cx + fx * scale - 7 * scale, cy + fy * scale - 4 * scale, cx + fx * scale + 7 * scale, cy + fy * scale + 4 * scale], fill=ink)

    # Body + tail
    d.ellipse([cx - 26 * scale, cy - 12 * scale, cx + 22 * scale, cy + 16 * scale], fill=ivory, outline=gold)
    tail = [(cx - 22 * scale, cy + 2 * scale), (cx - 54 * scale, cy + 18 * scale), (cx - 40 * scale, cy + 26 * scale), (cx - 16 * scale, cy + 12 * scale)]
    d.polygon(tail, fill=ink, outline=gold)

    # Graceful neck, head, red crown, gold beak
    neck_pts = [(cx + 16 * scale, cy - 4 * scale), (cx + 38 * scale, cy - 22 * scale), (cx + 46 * scale, cy - 32 * scale)]
    d.line(neck_pts, fill=ivory, width=max(5, int(9 * scale)))
    d.line(neck_pts, fill=gold, width=max(1, int(2 * scale)))
    hx, hy = cx + 48 * scale, cy - 34 * scale
    d.ellipse([hx - 9 * scale, hy - 8 * scale, hx + 9 * scale, hy + 8 * scale], fill=ivory, outline=gold)
    d.ellipse([hx - 4 * scale, hy - 9 * scale, hx + 5 * scale, hy - 2 * scale], fill=crown)
    d.polygon([(hx + 7 * scale, hy - 2 * scale), (hx + 24 * scale, hy + 2 * scale), (hx + 7 * scale, hy + 4 * scale)], fill=gold)
    # Slender legs
    d.line([(cx - 12 * scale, cy + 12 * scale), (cx - 44 * scale, cy + 36 * scale)], fill=ink, width=max(2, int(3 * scale)))
    d.line([(cx - 6 * scale, cy + 14 * scale), (cx - 32 * scale, cy + 40 * scale)], fill=ink, width=max(2, int(3 * scale)))


def build_embroidery_texture(emb_id: str, size: int = 512) -> Image.Image:
    # Supersample 2x for crisp gongbi embroidery edges
    ss = size * 2
    img = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Staggered 2x2 periodic placement for seamless tiling
    centers = [
        (ss * 0.25, ss * 0.25, 1.55),
        (ss * 0.75, ss * 0.75, 1.55),
        (ss * 0.75, ss * 0.25, 1.15),
        (ss * 0.25, ss * 0.75, 1.15),
    ]
    fn_map = {
        "embroidered_cloud": _draw_ruyi_cloud_emb,
        "embroidered_peony": _draw_peony_emb,
        "embroidered_lotus": _draw_lotus_emb,
        "embroidered_crane": _draw_crane_emb,
    }
    fn = fn_map[emb_id]
    for cx, cy, sc in centers:
        _draw_wrapped(d, ss, fn, cx, cy, sc)

    img = img.resize((size, size), Image.Resampling.LANCZOS)
    img = _add_stitch_texture(img)
    return img


# ---------------------------------------------------------------------------
# 3. Fabric Bolt Presentation Assets (768x960) for Court Fabric Orders
# ---------------------------------------------------------------------------
def build_fabric_bolt_assets() -> Tuple[Image.Image, Image.Image]:
    """
    Create:
    - bolt_mask.png: 768x960 RGBA where R=cloth area, G=drape fold shading, B=selvedge gold trim, A=cloth mask
    - bolt_frame.png: 768x960 RGBA carved rosewood scroll rollers & silk ribbon tie framing the cloth bolt
    """
    w, h = 768, 960
    mask = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    frame = Image.new("RGBA", (w, h), (0, 0, 0, 0))

    # Cloth display rectangle: x=[132, 636], y=[132, 828] with soft woven drape curves
    x0, x1 = 132, 636
    y0, y1 = 132, 828

    arr = np.zeros((h, w, 4), dtype=np.uint8)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    # Slight tapered hanging cloth contour
    in_y = (yy >= y0) & (yy <= y1)
    edge_wave = 3.5 * np.sin((yy - y0) / (y1 - y0) * 5.0 * math.pi)
    in_x = (xx >= (x0 + edge_wave)) & (xx <= (x1 - edge_wave))
    inside = in_y & in_x

    # Soft drape shadow + top/bottom cylinder shading
    u = np.clip((xx - x0) / (x1 - x0), 0.0, 1.0)
    v = np.clip((yy - y0) / (y1 - y0), 0.0, 1.0)
    drape = 0.86 + 0.10 * np.sin(u * 3.0 * math.pi) - 0.07 * np.cos(v * 2.0 * math.pi)
    top_bot_roll = 1.0 - 0.24 * (np.exp(-((v) / 0.06) ** 2) + np.exp(-((1.0 - v) / 0.06) ** 2))
    shade = np.clip(drape * top_bot_roll, 0.55, 1.0)

    # Gold woven selvedge stripe near left/right margins (Ming official textile hallmark)
    selvedge = ((u > 0.025) & (u < 0.042)) | ((u > 0.958) & (u < 0.975))

    arr[:, :, 0] = np.where(inside, 255, 0)
    arr[:, :, 1] = np.where(inside, (shade * 255.0).astype(np.uint8), 0)
    arr[:, :, 2] = np.where(inside & selvedge, 255, 0)
    arr[:, :, 3] = np.where(inside, 255, 0)
    mask = Image.fromarray(arr, mode="RGBA")

    # Carved rosewood top & bottom rollers + brass end-caps + ink border on frame
    d = ImageDraw.Draw(frame)
    wood_dark = (68, 34, 24, 255)
    wood_mid = (104, 54, 38, 255)
    wood_hi = (146, 86, 58, 255)
    brass = (206, 168, 86, 255)
    brass_dark = (132, 98, 42, 255)
    ink = (42, 34, 28, 210)

    # Hanging silk cord at top
    d.line([(384, 58), (220, 114)], fill=(154, 56, 44, 235), width=4)
    d.line([(384, 58), (548, 114)], fill=(154, 56, 44, 235), width=4)
    d.ellipse([375, 48, 393, 66], fill=brass, outline=brass_dark, width=2)

    for ry in (114, 822):
        # Drop shadow
        d.rounded_rectangle([94, ry + 8, 674, ry + 34], radius=10, fill=(28, 22, 18, 64))
        # Rosewood shaft
        d.rounded_rectangle([96, ry, 672, ry + 28], radius=10, fill=wood_dark, outline=ink, width=2)
        d.rounded_rectangle([100, ry + 4, 668, ry + 16], radius=6, fill=wood_mid)
        d.line([(108, ry + 7), (660, ry + 7)], fill=wood_hi, width=2)
        # Brass end knobs
        for bx in (80, 664):
            d.rounded_rectangle([bx, ry - 3, bx + 24, ry + 31], radius=7, fill=brass, outline=brass_dark, width=2)
            d.line([(bx + 4, ry + 4), (bx + 20, ry + 4)], fill=(246, 224, 154, 255), width=2)

    # Subtle cloth side ink edges
    d.line([(x0, y0), (x0, y1)], fill=(46, 38, 30, 130), width=2)
    d.line([(x1, y0), (x1, y1)], fill=(46, 38, 30, 130), width=2)

    return mask, frame


# ---------------------------------------------------------------------------
# 4. Two-Stage Offline Composer:
#    Stage A: Compose Fabric Image from 5-Dimension Tags
#    Stage B: Cut/Map that Fabric Image onto Garment Template -> Garment Image
# ---------------------------------------------------------------------------
def compose_fabric_image(spec: Dict[str, str], size: int = 512, tile_repeat: float = 2.0) -> Image.Image:
    ok, msg = validate_fabric_spec(spec)
    if not ok:
        raise ValueError(f"非法布料组合 {spec}: {msg}")

    mat_info = MAT_BY_ID[spec["material"]]
    weave_info = WEAVE_BY_ID[spec["weave"]]
    jacq_info = JACQ_BY_ID[spec["jacquard"]]
    dye_info = DYE_BY_ID[spec["dye"]]
    emb_info = EMB_BY_ID[spec["embroidery"]]

    # Load material x weave micro texture
    mw_path = FABRICS_DIR / f"{spec['material']}_{spec['weave']}.png"
    mw_img = Image.open(mw_path).convert("RGBA")
    mw_arr = np.array(mw_img, dtype=np.float32) / 255.0

    # Tile to target size
    y_idx, x_idx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = x_idx / size
    v = y_idx / size

    def sample_tiled(src: np.ndarray, rep: float) -> np.ndarray:
        sh, sw = src.shape[:2]
        sx = (np.floor(u * rep * sw).astype(int)) % sw
        sy = (np.floor(v * rep * sh).astype(int)) % sh
        return src[sy, sx]

    mw_rep = 2.4 if spec["material"] == "ramie" else 2.8
    mw = sample_tiled(mw_arr, mw_rep * (tile_repeat / 2.0))
    weave_h = mw[:, :, 0]
    sheen_m = mw[:, :, 1]
    openwork = mw[:, :, 2] * float(weave_info["openwork"])

    # Base dye RGB
    dye_rgb = np.array(dye_info["rgb"], dtype=np.float32) / 255.0
    luma = float(np.dot(dye_rgb, [0.299, 0.587, 0.114]))
    dark_lift = 1.0 - np.clip((luma - 0.06) / 0.24, 0.0, 1.0)

    # Apply material contrast + weave height shading
    contrast = float(mat_info["contrast"])
    shade = np.clip(0.86 + (weave_h - 0.5) * 0.52 * contrast, 0.54, 1.20)
    col = dye_rgb[None, None, :] * shade[:, :, None]

    # Diagonal soft silk roll + material sheen
    sheen_strength = float(mat_info["sheen_base"]) + float(weave_info["sheen_add"])
    roll = 0.5 + 0.5 * np.sin((u * 1.4 + v * 0.45) * 2.0 * math.pi)
    spec_val = (roll ** 2.6) * sheen_m * sheen_strength
    sheen_tint = 0.62 * np.array([1.0, 0.96, 0.88], dtype=np.float32) + 0.38 * np.clip(dye_rgb + 0.20, 0.0, 1.0)
    col = col + sheen_tint[None, None, :] * (spec_val * (0.28 + 0.36 * dark_lift))[:, :, None]

    # Luo openwork micro-pores (darker translucent backing peep-through + crisp rim highlight)
    if openwork.max() > 0.02:
        pore_bg = np.array([0.18, 0.16, 0.14], dtype=np.float32) * (0.65 + 0.55 * luma)
        col = col * (1.0 - 0.58 * openwork[:, :, None]) + pore_bg[None, None, :] * (0.58 * openwork[:, :, None])

    # Stage A.3: Jacquard (woven-in tonal/gold brocade motif)
    if spec["jacquard"] != "none":
        pat_path = COSTUMES_DIR / jacq_info["pattern_file"]
        pat_arr = np.array(Image.open(pat_path).convert("RGBA"), dtype=np.float32) / 255.0
        pat = sample_tiled(pat_arr, float(jacq_info["scale"]) * (tile_repeat / 4.0))
        pat_a = pat[:, :, 3] * float(jacq_info["strength"])
        gold_str = float(weave_info["gold"])
        tonal = np.clip(dye_rgb * 1.32 + np.array([0.11, 0.10, 0.08]), 0.0, 1.0)
        if luma > 0.72:
            # On pale plain cloth, jacquard reads as subtle warm ivory/champagne sheen
            tonal = np.array([0.74, 0.69, 0.58], dtype=np.float32)
        gold_col = np.array([0.91, 0.74, 0.36], dtype=np.float32)
        pat_col = tonal * (1.0 - gold_str) + gold_col * gold_str
        blend = np.clip(pat_a * (1.0 + 0.45 * gold_str), 0.0, 0.86)[:, :, None]
        col = col * (1.0 - blend) + pat_col[None, None, :] * blend

    # Stage A.5: Embroidery (vivid silk thread stitched OVER the dyed & woven fabric)
    if spec["embroidery"] != "none":
        emb_path = COSTUMES_DIR / emb_info["file"]
        emb_arr = np.array(Image.open(emb_path).convert("RGBA"), dtype=np.float32) / 255.0
        emb = sample_tiled(emb_arr, float(emb_info["scale"]) * (tile_repeat / 3.4))
        ea = (emb[:, :, 3] * float(emb_info["strength"]))[:, :, None]
        # Slight stitched shadow under embroidery
        col = col * (1.0 - ea * 0.96) + emb[:, :, :3] * (ea * 0.96)

    out_rgb = np.clip(col * 255.0, 0, 255).astype(np.uint8)
    out_a = np.full((size, size, 1), 255, dtype=np.uint8)
    return Image.fromarray(np.concatenate([out_rgb, out_a], axis=-1), mode="RGBA")


def compose_garment_from_fabric(
    fabric_img: Image.Image,
    costume_id: str,
    trim_dye_id: str = "black",
) -> Image.Image:
    """
    Stage B: Take the ALREADY-GENERATED fabric_img (Stage A output) and drape/cut it
    onto a canonical 768x960 Ming garment template using base_gray, mask_rgb, sheen_ao, ink_lineart.
    """
    tdir = TEMPLATES_DIR / costume_id
    base = np.array(Image.open(tdir / "base_gray.png").convert("RGBA"), dtype=np.float32) / 255.0
    mask = np.array(Image.open(tdir / "mask_rgb.png").convert("RGBA"), dtype=np.float32) / 255.0
    sheen_ao = np.array(Image.open(tdir / "sheen_ao.png").convert("RGBA"), dtype=np.float32) / 255.0
    ink = np.array(Image.open(tdir / "ink_lineart.png").convert("RGBA"), dtype=np.float32) / 255.0

    h, w, _ = base.shape
    fab_arr = np.array(fabric_img.convert("RGBA"), dtype=np.float32) / 255.0
    fh, fw = fab_arr.shape[:2]

    # Tile fabric image across the 768x960 garment canvas (natural cloth scale)
    yy, xx = np.mgrid[0:h, 0:w]
    sx = (xx * 2) % fw
    sy = (yy * 2) % fh
    fab_tiled = fab_arr[sy, sx, :3]

    # Secondary trim color (collar/edging/skirt contrast)
    trim_rgb = np.array(DYE_BY_ID.get(trim_dye_id, DYE_BY_ID["black"])["rgb"], dtype=np.float32) / 255.0

    w_r = mask[:, :, 0:1]
    w_g = mask[:, :, 1:2]
    w_tot = np.maximum(w_r + w_g, 1e-4)
    cloth_col = (fab_tiled * w_r + trim_rgb[None, None, :] * w_g) / w_tot

    gray = np.clip(0.82 * 0.08 + base[:, :, 0:1] * 0.92, 0.28, 1.06)
    ao = 0.68 + 0.32 * sheen_ao[:, :, 0:1]
    sheen = sheen_ao[:, :, 1:2] * 0.34
    protect = np.clip(sheen_ao[:, :, 2:3], 0.0, 1.0)

    col = cloth_col * (gray * ao * 1.18) + sheen * 0.22
    # Protect rosewood hanger, white inner collar, gold buttons
    col = col * (1.0 - protect) + base[:, :, :3] * protect
    # Ink lineart
    ink_a = ink[:, :, 3:4] * 0.80 * (1.0 - protect * 0.88)
    col = col * (1.0 - ink_a) + ink[:, :, :3] * ink_a

    rgba = np.concatenate([np.clip(col * 255.0, 0, 255), np.clip(base[:, :, 3:4] * 255.0, 0, 255)], axis=-1).astype(np.uint8)
    return Image.fromarray(rgba, mode="RGBA")


# ---------------------------------------------------------------------------
# 5. Preview Sheets (Matrix + Two-Stage Pipeline Showcase)
# ---------------------------------------------------------------------------
def build_fabric_tag_matrix(samples: List[Tuple[str, Dict[str, str], Image.Image]]) -> Image.Image:
    cols, rows = 4, 3
    cw, ch = 410, 340
    pad = 24
    header_h = 92
    W = pad * 2 + cols * cw + (cols - 1) * 18
    H = header_h + pad + rows * ch + (rows - 1) * 18 + pad

    canvas = Image.new("RGB", (W, H), (245, 236, 215))
    d = ImageDraw.Draw(canvas)
    f_title = load_font(34)
    f_sub = load_font(18)
    f_lbl = load_font(17)
    f_tag = load_font(15)

    d.rectangle([0, 0, W, header_h - 6], fill=(33, 75, 68))
    d.text((28, 14), "《大明织造录》五维布料标签实样矩阵（材质 → 织法 → 提花 → 染色 → 绣花）", fill=(246, 239, 224), font=f_title)
    d.text((28, 56), "严格校验约束：麻 → 仅绢+无提花 ｜ 锦 → 必有提花 ｜ 7色（含深紫替换藕荷淡紫） ｜ 提花暗纹与彩丝绣花分层叠加", fill=(228, 201, 151), font=f_sub)

    for idx, (title, spec, fab_img) in enumerate(samples[: cols * rows]):
        r = idx // cols
        c = idx % cols
        x = pad + c * (cw + 18)
        y = header_h + pad + r * (ch + 18)
        d.rounded_rectangle([x, y, x + cw, y + ch], radius=8, fill=(250, 245, 232), outline=(181, 152, 94), width=2)
        thumb = fab_img.resize((cw - 24, 218), Image.Resampling.LANCZOS)
        canvas.paste(thumb.convert("RGB"), (x + 12, y + 12))
        d.rectangle([x + 12, y + 12, x + cw - 12, y + 230], outline=(156, 124, 72), width=2)
        d.text((x + 14, y + 240), title, fill=(37, 54, 50), font=f_lbl)
        d.text((x + 14, y + 268), format_fabric_tags(spec), fill=(129, 47, 37), font=f_tag)
        # Rule badge
        rule_note = "约束: 麻限绢+无提花" if spec["material"] == "ramie" else ("约束: 锦必配提花" if spec["weave"] == "jin" else "合礼合法组合")
        d.text((x + 14, y + 298), rule_note, fill=(89, 101, 95), font=f_tag)

    return canvas


def build_two_stage_pipeline_sheet() -> Image.Image:
    cases = [
        (
            "【版型：长袍】过肩通袖赐服",
            {"material": "silk", "weave": "jin", "jacquard": "sea_cliff", "dye": "deep_purple", "embroidery": "embroidered_cloud"},
            "costume_cifu_feiyu",
            "blue",
        ),
        (
            "【版型：短衣】农户短褐（麻布硬约束验证）",
            {"material": "ramie", "weave": "juan", "jacquard": "none", "dye": "brown", "embroidery": "none"},
            "costume_duanhe",
            "black",
        ),
        (
            "【版型：裙子】民间袄裙（丝罗提花+牡丹绣）",
            {"material": "silk", "weave": "luo", "jacquard": "small_lotus", "dye": "crimson", "embroidery": "embroidered_peony"},
            "costume_aoqun",
            "green",
        ),
    ]

    W, H = 1780, 760
    canvas = Image.new("RGB", (W, H), (245, 236, 215))
    d = ImageDraw.Draw(canvas)
    f_title = load_font(32)
    f_sub = load_font(18)
    f_h = load_font(18)
    f_sm = load_font(15)

    d.rectangle([0, 0, W, 84], fill=(129, 47, 37))
    d.text((26, 12), "《大明织造录》两段式生成管线验收：先生成五维布料图片 → 再裁制对应版型成衣", fill=(248, 241, 224), font=f_title)
    d.text((26, 52), "长袍 / 短衣 / 裙子 三大版型实测 · 同一张布料图直接输入成衣模板着色合成", fill=(238, 208, 152), font=f_sub)

    card_w = 562
    for i, (label, spec, cid, trim_id) in enumerate(cases):
        x = 26 + i * (card_w + 22)
        y = 104
        ch = 634
        d.rounded_rectangle([x, y, x + card_w, y + ch], radius=10, fill=(250, 245, 232), outline=(181, 152, 94), width=2)
        d.text((x + 16, y + 14), label, fill=(37, 54, 50), font=f_h)
        d.text((x + 16, y + 42), format_fabric_tags(spec), fill=(129, 47, 37), font=f_sm)

        # Stage 1: fabric image
        fab_img = compose_fabric_image(spec, size=512, tile_repeat=2.0)
        fab_thumb = fab_img.resize((190, 190), Image.Resampling.LANCZOS)
        canvas.paste(fab_thumb.convert("RGB"), (x + 18, y + 160))
        d.rectangle([x + 18, y + 160, x + 208, y + 350], outline=(156, 124, 72), width=2)
        d.text((x + 26, y + 132), "① 先生成布料图片", fill=(33, 75, 68), font=f_sm)

        # Arrow
        d.line([(x + 218, y + 255), (x + 254, y + 255)], fill=(155, 47, 36), width=4)
        d.polygon([(x + 254, y + 247), (x + 268, y + 255), (x + 254, y + 263)], fill=(155, 47, 36))

        # Stage 2: garment generated FROM fabric_img
        garment = compose_garment_from_fabric(fab_img, cid, trim_dye_id=trim_id)
        g_thumb = garment.resize((276, 345), Image.Resampling.LANCZOS)
        bg_card = Image.new("RGBA", g_thumb.size, (238, 229, 206, 255))
        bg_card.alpha_composite(g_thumb)
        canvas.paste(bg_card.convert("RGB"), (x + 272, y + 100))
        d.rectangle([x + 272, y + 100, x + 548, y + 445], outline=(156, 124, 72), width=2)
        d.text((x + 286, y + 76), "② 用该布料裁制成衣图片", fill=(33, 75, 68), font=f_sm)

        # Detail breakdown at bottom
        d.line([(x + 16, y + 470), (x + card_w - 16, y + 470)], fill=(205, 185, 144), width=1)
        lines = [
            f"1. 材质：{MAT_BY_ID[spec['material']]['label']}    2. 织法：{WEAVE_BY_ID[spec['weave']]['label']}",
            f"3. 提花：{JACQ_BY_ID[spec['jacquard']]['label']}    4. 染色：{DYE_BY_ID[spec['dye']]['full_label']}",
            f"5. 绣花：{EMB_BY_ID[spec['embroidery']]['label']}    版型模板：{cid}",
        ]
        for li, ln in enumerate(lines):
            d.text((x + 18, y + 486 + li * 34), ln, fill=(65, 76, 72), font=f_sm)

    return canvas


def main() -> None:
    FABRICS_DIR.mkdir(parents=True, exist_ok=True)
    SAMPLES_DIR.mkdir(parents=True, exist_ok=True)
    EMBROIDERIES_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEWS_DIR.mkdir(parents=True, exist_ok=True)

    print("[1/5] Generating 7 legal material x weave seamless textures (512x512)...")
    weave_files = {}
    for mat, wv in LEGAL_MATERIAL_WEAVES:
        img = build_material_weave_texture(mat, wv, size=512)
        fname = f"{mat}_{wv}.png"
        img.save(FABRICS_DIR / fname)
        weave_files[f"{mat}_{wv}"] = f"fabrics/{fname}"
        print(f"  - fabrics/{fname}")

    print("[2/5] Generating 4 gongbi silk embroidery textures (512x512 RGBA)...")
    for emb in EMBROIDERIES:
        if emb["id"] == "none":
            continue
        img = build_embroidery_texture(emb["id"], size=512)
        out_path = COSTUMES_DIR / emb["file"]
        img.save(out_path)
        print(f"  - {emb['file']}")

    print("[3/5] Generating fabric bolt presentation mask & carved rosewood scroll frame (768x960)...")
    bolt_mask, bolt_frame = build_fabric_bolt_assets()
    bolt_mask.save(FABRICS_DIR / "bolt_mask.png")
    bolt_frame.save(FABRICS_DIR / "bolt_frame.png")

    print("[4/5] Composing 12 representative 5-dim fabric samples & preview sheets...")
    sample_defs = [
        ("01 麻布素绢（严格约束样本）", {"material": "ramie", "weave": "juan", "jacquard": "none", "dye": "plain", "embroidery": "none"}),
        ("02 麻布古褐（农工耐污）", {"material": "ramie", "weave": "juan", "jacquard": "none", "dye": "brown", "embroidery": "none"}),
        ("03 麻布青绢彩云绣", {"material": "ramie", "weave": "juan", "jacquard": "none", "dye": "blue", "embroidery": "embroidered_cloud"}),
        ("04 棉布玄绢素面（军用底布）", {"material": "cotton", "weave": "juan", "jacquard": "none", "dye": "black", "embroidery": "none"}),
        ("05 棉罗莲纹绿布", {"material": "cotton", "weave": "luo", "jacquard": "small_lotus", "dye": "green", "embroidery": "none"}),
        ("06 棉锦云纹深紫", {"material": "cotton", "weave": "jin", "jacquard": "cloud", "dye": "deep_purple", "embroidery": "none"}),
        ("07 丝绢素白折枝牡丹绣", {"material": "silk", "weave": "juan", "jacquard": "none", "dye": "plain", "embroidery": "embroidered_peony"}),
        ("08 丝绢官青云纹（永乐朝布）", {"material": "silk", "weave": "juan", "jacquard": "cloud", "dye": "blue", "embroidery": "none"}),
        ("09 丝罗绯红缠枝莲绣", {"material": "silk", "weave": "luo", "jacquard": "small_lotus", "dye": "crimson", "embroidery": "embroidered_lotus"}),
        ("10 丝罗深紫折枝花", {"material": "silk", "weave": "luo", "jacquard": "branch_flower", "dye": "deep_purple", "embroidery": "embroidered_cloud"}),
        ("11 丝锦绯红仙鹤祥瑞绣", {"material": "silk", "weave": "jin", "jacquard": "cloud", "dye": "crimson", "embroidery": "embroidered_crane"}),
        ("12 丝锦海水江崖深紫御锦", {"material": "silk", "weave": "jin", "jacquard": "sea_cliff", "dye": "deep_purple", "embroidery": "embroidered_crane"}),
    ]
    rendered_samples = []
    for title, spec in sample_defs:
        fab_img = compose_fabric_image(spec, size=512, tile_repeat=2.0)
        slug = f"{spec['material']}_{spec['weave']}_{spec['jacquard']}_{spec['dye']}_{spec['embroidery']}.png"
        fab_img.save(SAMPLES_DIR / slug)
        rendered_samples.append((title, spec, fab_img))

    matrix = build_fabric_tag_matrix(rendered_samples)
    matrix.save(PREVIEWS_DIR / "fabric_tag_matrix.png")

    pipeline_sheet = build_two_stage_pipeline_sheet()
    pipeline_sheet.save(PREVIEWS_DIR / "fabric_to_garment_pipeline.png")

    print("[5/5] Writing fabric_manifest.json...")
    manifest = {
        "schema_version": "2.2",
        "generated_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "dimension_order": ["material", "weave", "jacquard", "dye", "embroidery"],
        "dimension_labels": ["材质", "织法", "提花", "染色", "绣花"],
        "constraints": [
            {"if": {"material": "ramie"}, "must": {"weave": ["juan"], "jacquard": ["none"]}, "note": "材质为麻时，织法只能为绢，提花只能为无"},
            {"if": {"weave": "jin"}, "forbid": {"jacquard": ["none"]}, "note": "织法为锦时，提花不能为无"},
        ],
        "materials": MATERIALS,
        "weaves": WEAVES,
        "jacquards": JACQUARDS,
        "dyes": DYES,
        "embroideries": EMBROIDERIES,
        "form_categories": FORM_CATEGORIES,
        "material_weave_textures": weave_files,
        "bolt_assets": {
            "mask": "fabrics/bolt_mask.png",
            "frame": "fabrics/bolt_frame.png",
        },
        "previews": {
            "matrix": "previews/fabric_tag_matrix.png",
            "two_stage_pipeline": "previews/fabric_to_garment_pipeline.png",
        },
    }
    (COSTUMES_DIR / "fabric_manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print("ALL FABRIC & TWO-STAGE ASSETS GENERATED SUCCESSFULLY!")


if __name__ == "__main__":
    main()
