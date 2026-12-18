# -*- coding: utf-8 -*-
r"""
《大明织造录》v1.1 平铺分层服饰素材主生成脚本（本地程序化工笔风）
输出目录：
  - D:\黑客松新游戏开发\assets\costumes\
    * templates/<costume_id>/{base_gray,mask_rgb,ink_lineart,sheen_ao,preview_default}.png
    * badges/{wen_01..06,wu_01..04}.png
    * patterns/{plain,small_lotus,cloud,branch_flower,sea_cliff}.png
    * headwear/{pingdingjin,wushamao,fengguan}.png
    * belts/{su_dai,yu_dai,huaxi_dai,jinsahua_dai,sujin_dai,yinsahua_dai,suyin_dai,wujiao_dai}.png
    * accessories/{hanger_wood,xiapei}.png
    * previews/*.png
    * manifest.json
不调用任何外部/OpenDev API，仅依赖本地 PIL + numpy + scipy 与仓库既有织纹/宣纸底噪。
"""
import json
import math
import os
import sys
from datetime import datetime
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import costume_art_lib as L

OUT_ROOT = os.path.join(L.REPO_ROOT, "assets", "costumes")

# 7 个合法正色（严格排除明黄 / imperial_yellow）
POSITIVE_COLORS = [
    {"id": "su_bai", "name": "素白（本白）", "hex": "#ebe3d0", "dye_note": "未漂/轻漂本白丝麻", "rank_group": "civilian_common"},
    {"id": "qing_liaolan", "name": "菘蓝青（蓼蓝正色）", "hex": "#2f5b73", "dye_note": "蓼蓝发酵多次浸染", "rank_group": "official_5_7"},
    {"id": "songhua", "name": "松花绿", "hex": "#9fa96f", "dye_note": "浅槐黄套淡蓼蓝", "rank_group": "civilian_scholar"},
    {"id": "ouhe", "name": "藕荷", "hex": "#c59ca9", "dye_note": "苏木/紫草淡染微灰", "rank_group": "civilian_mingfu"},
    {"id": "fei_qiancao", "name": "茜绯（茜草正色）", "hex": "#a13a31", "dye_note": "乌梅/明矾媒染茜草", "rank_group": "official_1_4"},
    {"id": "xuan", "name": "玄（深黑）", "hex": "#26272b", "dye_note": "五倍子/橡碗子+绿矾", "rank_group": "formal_trim_common"},
    {"id": "lv", "name": "绿（蓝套绿）", "hex": "#3b6c51", "dye_note": "槐花黄与蓼蓝双步套染", "rank_group": "official_8_9"},
]
COLOR_MAP = {c["id"]: c for c in POSITIVE_COLORS}

# 6 组面料（与 order_samples_v1.json 严格一致）
FABRICS = [
    {"id": "cotton_plain", "name": "棉麻布", "era_min": 1, "weave_contrast": 1.15, "silk_sheen": 0.08, "gold_thread": 0.0},
    {"id": "su_chou", "name": "素绸", "era_min": 1, "weave_contrast": 0.90, "silk_sheen": 0.34, "gold_thread": 0.0},
    {"id": "an_hua_ling", "name": "暗花绫", "era_min": 2, "weave_contrast": 0.95, "silk_sheen": 0.44, "gold_thread": 0.0},
    {"id": "robe_silk", "name": "生丝袍料（练丝）", "era_min": 3, "weave_contrast": 0.95, "silk_sheen": 0.48, "gold_thread": 0.0},
    {"id": "zhuang_hua_duan", "name": "妆花缎", "era_min": 4, "weave_contrast": 1.00, "silk_sheen": 0.62, "gold_thread": 0.25},
    {"id": "zhi_jin_jin", "name": "织金锦", "era_min": 4, "weave_contrast": 1.05, "silk_sheen": 0.66, "gold_thread": 0.85},
]
FABRIC_MAP = {f["id"]: f for f in FABRICS}

# 6 套形制模板元信息（与 v1.1 §9/§10 及 GarmentDesignPanel.gd 别名映射）
TEMPLATE_META = [
    {
        "costume_id": "costume_yuanling_bufu",
        "name": "圆领补服",
        "era_min": 1,
        "legacy_aliases": ["civil_official_round_collar_robe", "official_round_collar"],
        "default_main": "qing_liaolan",
        "default_trim": "su_bai",
        "default_pattern": "cloud",
        "default_fabric": "robe_silk",
        "default_badge": "wen_02",
        "default_headwear": "wushamao",
        "default_belt": "yinsahua_dai",
        "allowed_badge_sides": ["civil", "military"],
        "allowed_headwear": ["wushamao"],
        "allowed_belts": ["yu_dai", "huaxi_dai", "jinsahua_dai", "sujin_dai", "yinsahua_dai", "suyin_dai", "wujiao_dai"],
        "badge_center_1x": [384, 290],
        "badge_size_1x": 126,
        "has_xiapei": False,
        "shares_base_with": None,
        "collar_note": "圆领右衽暗扣，内露素白中衣领缘，前胸整块无缝方形补子（非清代对开）。",
    },
    {
        "costume_id": "costume_daopao",
        "name": "士人交领道袍",
        "era_min": 1,
        "legacy_aliases": ["scholar_dao_robe", "scholar_robe"],
        "default_main": "songhua",
        "default_trim": "xuan",
        "default_pattern": "plain",
        "default_fabric": "cotton_plain",
        "default_badge": None,
        "default_headwear": "pingdingjin",
        "default_belt": "su_dai",
        "allowed_badge_sides": [],
        "allowed_headwear": ["pingdingjin"],
        "allowed_belts": ["su_dai"],
        "badge_center_1x": None,
        "badge_size_1x": 0,
        "has_xiapei": False,
        "shares_base_with": None,
        "collar_note": "标准交领右衽（呈小写 y 形，左襟压右襟），宽袖素缘，暗摆在内。",
    },
    {
        "costume_id": "costume_yisao",
        "name": "武官曳撒",
        "era_min": 2,
        "legacy_aliases": ["military_official_ye_sa", "military_yesa"],
        "default_main": "fei_qiancao",
        "default_trim": "xuan",
        "default_pattern": "sea_cliff",
        "default_fabric": "an_hua_ling",
        "default_badge": "wu_02",
        "default_headwear": "wushamao",
        "default_belt": "jinsahua_dai",
        "allowed_badge_sides": ["military"],
        "allowed_headwear": ["wushamao"],
        "allowed_belts": ["yu_dai", "huaxi_dai", "jinsahua_dai", "sujin_dai", "yinsahua_dai", "suyin_dai", "wujiao_dai"],
        "badge_center_1x": [384, 294],
        "badge_size_1x": 118,
        "has_xiapei": False,
        "shares_base_with": None,
        "collar_note": "上衣交领右衽（y 形），下接细密马面褶裙与膝襕/裙襕；无清代马蹄袖。",
    },
    {
        "costume_id": "costume_zhanpao",
        "name": "军用战袍胖袄",
        "era_min": 2,
        "legacy_aliases": ["military_fat_jacket", "military_padded_coat"],
        "default_main": "fei_qiancao",
        "default_trim": "xuan",
        "default_pattern": "plain",
        "default_fabric": "cotton_plain",
        "default_badge": None,
        "default_headwear": None,
        "default_belt": "su_dai",
        "allowed_badge_sides": [],
        "allowed_headwear": [],
        "allowed_belts": ["su_dai", "wujiao_dai"],
        "badge_center_1x": None,
        "badge_size_1x": 0,
        "has_xiapei": False,
        "shares_base_with": None,
        "collar_note": "景泰战时短身絮棉绗缝胖袄，交领右衽（y 形），平直利落袖口。",
    },
    {
        "costume_id": "costume_nvzi_changfu",
        "name": "立领长袄+马面裙（常服版）",
        "era_min": 1,
        "legacy_aliases": ["womens_daily_attire"],
        "default_main": "ouhe",
        "default_trim": "songhua",
        "default_pattern": "small_lotus",
        "default_fabric": "su_chou",
        "default_badge": None,
        "default_headwear": None,
        "default_belt": None,
        "allowed_badge_sides": [],
        "allowed_headwear": [],
        "allowed_belts": ["su_dai"],
        "badge_center_1x": None,
        "badge_size_1x": 0,
        "has_xiapei": False,
        "shares_base_with": "costume_nvzi_lifu",
        "collar_note": "明代立领配两粒金属子母扣（非清代盘扣），大襟右衽，琵琶袖，马面裙两侧打褶+襕边。",
    },
    {
        "costume_id": "costume_nvzi_lifu",
        "name": "大袖衫+霞帔（礼服版）",
        "era_min": 3,
        "legacy_aliases": ["female_wedding_attire", "female_wedding_cape"],
        "default_main": "fei_qiancao",
        "default_trim": "lv",
        "default_pattern": "branch_flower",
        "default_fabric": "zhuang_hua_duan",
        "default_badge": None,
        "default_headwear": "fengguan",
        "default_belt": None,
        "allowed_badge_sides": [],
        "allowed_headwear": ["fengguan"],
        "allowed_belts": [],
        "badge_center_1x": None,
        "badge_size_1x": 0,
        "has_xiapei": True,
        "shares_base_with": "costume_nvzi_changfu",
        "collar_note": "与常服共用立领内袄与马面裙底层比例，外罩对襟阔大袖衫，叠加独立霞帔与凤冠层。",
    },
]
TEMPLATE_MAP = {t["costume_id"]: t for t in TEMPLATE_META}


def hex_to_rgb01(hx: str):
    h = hx.lstrip("#")
    return np.array([int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)], dtype=np.float32) / 255.0


def _poly_mask(pts, size=(L.SW, L.SH)) -> np.ndarray:
    im = Image.new("L", size, 0)
    ImageDraw.Draw(im).polygon(pts, fill=255)
    return np.asarray(im, dtype=np.float32) / 255.0


def _line_mask(pts, width=10, size=(L.SW, L.SH)) -> np.ndarray:
    im = Image.new("L", size, 0)
    ImageDraw.Draw(im).line(pts, fill=255, width=width, joint="curve")
    return np.asarray(im, dtype=np.float32) / 255.0


def _new_canvas():
    """初始化 2x 分层工作画布。"""
    return {
        "alpha": np.zeros((L.SH, L.SW), dtype=np.float32),
        "mask_r": np.zeros((L.SH, L.SW), dtype=np.float32),
        "mask_g": np.zeros((L.SH, L.SW), dtype=np.float32),
        "mask_b": np.zeros((L.SH, L.SW), dtype=np.float32),
        "protect": np.zeros((L.SH, L.SW), dtype=np.float32),
        "protect_rgb": np.full((L.SH, L.SW, 3), 240.0, dtype=np.float32),
        "fold_hi": np.zeros((L.SH, L.SW), dtype=np.float32),
        "fold_lo": np.zeros((L.SH, L.SW), dtype=np.float32),
        "ao": np.ones((L.SH, L.SW), dtype=np.float32),
        "sheen": np.zeros((L.SH, L.SW), dtype=np.float32),
        "ink": Image.new("RGBA", (L.SW, L.SH), (0, 0, 0, 0)),
    }


def _ink(c):
    return ImageDraw.Draw(c["ink"])


def _add_fabric_zone(c, poly, zone="R", b_val=0.0, protect_rgb=None, ink_w=6, ink_col=(38, 29, 22, 240), clear_under=False):
    m = _poly_mask(poly)
    if clear_under:
        inv = 1.0 - m
        c["fold_hi"] *= inv
        c["fold_lo"] *= inv
        c["sheen"] *= inv
        c["ao"] = c["ao"] * inv + 1.0 * m
        c["mask_b"] *= inv
        ink_arr = np.asarray(c["ink"], dtype=np.float32)
        ink_arr[..., 3] *= inv
        c["ink"] = Image.fromarray(np.clip(ink_arr, 0, 255).astype(np.uint8), "RGBA")
    c["alpha"] = np.maximum(c["alpha"], m)
    if zone == "R":
        c["mask_r"] = np.maximum(c["mask_r"], m)
        c["mask_g"] = c["mask_g"] * (1.0 - m * 0.99)
    elif zone == "G":
        c["mask_g"] = np.maximum(c["mask_g"], m)
        c["mask_r"] = c["mask_r"] * (1.0 - m * 0.99)
    elif zone == "FIXED":
        c["protect"] = np.maximum(c["protect"], m)
        c["mask_r"] *= (1.0 - m)
        c["mask_g"] *= (1.0 - m)
        if protect_rgb is not None:
            for ch in range(3):
                c["protect_rgb"][..., ch] = np.where(m > 0.3, protect_rgb[ch], c["protect_rgb"][..., ch])
    if b_val > 0.0:
        c["mask_b"] = np.maximum(c["mask_b"], m * b_val)
    if ink_w > 0:
        L.draw_ink_stroke(_ink(c), list(poly) + [poly[0]], width=ink_w, color=ink_col)
    return m


def _add_stripe_zone(c, pts, width, zone="G", b_val=0.0, protect_rgb=None):
    m = _line_mask(pts, width=width)
    m = m * (c["alpha"] > 0.25).astype(np.float32)
    if zone == "G":
        c["mask_g"] = np.maximum(c["mask_g"], m)
        c["mask_r"] = c["mask_r"] * (1.0 - m)
    elif zone == "FIXED":
        c["protect"] = np.maximum(c["protect"], m)
        c["mask_r"] *= (1.0 - m)
        c["mask_g"] *= (1.0 - m)
        if protect_rgb is not None:
            for ch in range(3):
                c["protect_rgb"][..., ch] = np.where(m > 0.3, protect_rgb[ch], c["protect_rgb"][..., ch])
    if b_val > 0.0:
        c["mask_b"] = np.maximum(c["mask_b"], m * b_val)
    return m


def _add_pleat_shadow(c, x_top, x_bot, y_top, y_bot, width=10, amp=28.0):
    pts = [(x_top, y_top), (x_bot, y_bot)]
    m = _line_mask(pts, width=width)
    c["fold_lo"] += gaussian_filter(m, sigma=6.5) * amp
    c["fold_hi"] += gaussian_filter(_line_mask([(x_top + 10, y_top), (x_bot + 12, y_bot)], width=max(4, width - 2)), sigma=8.0) * (amp * 0.55)
    L.draw_tapered_stroke(_ink(c), pts, 2.0, 4.2, 3.0, color=(42, 32, 24, 155))


def _add_inner_cross_collar(c, cx, y_top=278, y_v=392, w_neck=96, draw_outer_v=False, collar_band_w=24, zone_trim=False):
    """绘制内层素白中衣交领（严格右衽：viewer 视角右上->左下压左上->右下，呈 y 形）。"""
    # 左半内领（underneath, viewer top-left -> center）
    under_pts = [(cx - w_neck, y_top + 4), (cx - w_neck + 22, y_top), (cx + 12, y_v - 4), (cx - 12, y_v + 12)]
    # 右半内领（on top, viewer top-right -> center-left）
    top_pts = [(cx + w_neck, y_top + 4), (cx + w_neck - 22, y_top), (cx - 30, y_v + 20), (cx - 8, y_v + 34)]
    if not zone_trim:
        _add_fabric_zone(c, under_pts, zone="FIXED", protect_rgb=(242, 236, 222), ink_w=3, ink_col=(72, 62, 50, 210))
        _add_fabric_zone(c, top_pts, zone="FIXED", protect_rgb=(246, 240, 228), ink_w=4, ink_col=(52, 42, 34, 230))
    if draw_outer_v:
        # 外衣交领宽边（G 通道：左襟压右襟 y 形）
        # viewer top-left -> center（被压在下）
        l_band = [(cx - w_neck - collar_band_w, y_top + 2), (cx - w_neck + 4, y_top - 4), (cx + 10, y_v + 14), (cx - 18, y_v + 48)]
        _add_fabric_zone(c, l_band, zone="G", b_val=0.35, ink_w=5)
        # viewer top-right -> center -> viewer lower-left waist (连续压襟，构成标准 y 字)
        r_band_pts = [
            (cx + w_neck + collar_band_w, y_top + 2),
            (cx + w_neck - 4, y_top - 4),
            (cx - 10, y_v + 26),
            (cx - 216, 738),
            (cx - 188, 766),
            (cx + 22, y_v + 54),
        ]
        _add_fabric_zone(c, r_band_pts, zone="G", b_val=0.35, ink_w=5)
        # 主压襟长线（从右上直贯左下腰际）
        L.draw_ink_stroke(_ink(c), [(cx + w_neck + collar_band_w - 2, y_top + 6), (cx + 16, y_v + 52), (cx - 190, 766)], width=5, color=(34, 26, 20, 250))
        L.draw_ink_stroke(_ink(c), [(cx - 216, 738), (cx - 190, 766)], width=4, color=(34, 26, 20, 240))
        # 右腋系带（viewer 左侧）
        L.draw_ink_stroke(_ink(c), [(cx - 208, 748), (cx - 244, 774)], width=6, color=(56, 44, 34, 235))
        L.draw_ink_stroke(_ink(c), [(cx - 204, 756), (cx - 224, 796)], width=5, color=(56, 44, 34, 220))


def _add_metal_button(c, x, y, r=10):
    """明代金属子母扣（严禁清代布艺盘扣）。"""
    d = _ink(c)
    d.ellipse((x - r, y - r, x + r, y + r), fill=(198, 162, 82, 255), outline=(66, 46, 22, 255), width=3)
    d.ellipse((x - r * 0.45, y - r * 0.45, x + r * 0.45, y + r * 0.45), fill=(238, 214, 146, 255))
    m = np.zeros((L.SH, L.SW), dtype=np.float32)
    yy, xx = np.mgrid[max(0, int(y - r - 2)):min(L.SH, int(y + r + 3)), max(0, int(x - r - 2)):min(L.SW, int(x + r + 3))]
    dist = (xx - x) ** 2 + (yy - y) ** 2
    sub = (dist <= (r + 1) ** 2).astype(np.float32)
    m[max(0, int(y - r - 2)):min(L.SH, int(y + r + 3)), max(0, int(x - r - 2)):min(L.SW, int(x + r + 3))] = sub
    c["protect"] = np.maximum(c["protect"], m)
    c["protect_rgb"][..., 0] = np.where(m > 0.5, 206, c["protect_rgb"][..., 0])
    c["protect_rgb"][..., 1] = np.where(m > 0.5, 168, c["protect_rgb"][..., 1])
    c["protect_rgb"][..., 2] = np.where(m > 0.5, 84, c["protect_rgb"][..., 2])


def _finalize_template(c, tex_dict, weave_kind="silk", sheen_amp=0.62, b_default=0.82):
    """合成 768x960 的 base_gray / mask_rgb / ink_lineart / sheen_ao 四张贴图。"""
    alpha = np.clip(c["alpha"], 0.0, 1.0)
    alpha_soft = np.clip(gaussian_filter(alpha, sigma=0.7), 0.0, 1.0)
    yy, xx = np.mgrid[0:L.SH, 0:L.SW].astype(np.float32)
    nx = (xx - L.CX) / (L.SW * 0.42)

    # 织物高频肌理（已完全去偏色）
    silk_t = L._tile_to(tex_dict["silk"], L.SH, L.SW)
    grain_t = L._tile_to(tex_dict["grain"], L.SH, L.SW)
    if weave_kind == "cotton":
        tex_mod = 9.0 * grain_t + 3.5 * silk_t
    elif weave_kind == "damask":
        tex_mod = 10.5 * silk_t + 3.0 * grain_t
    else:
        tex_mod = 7.5 * silk_t + 2.8 * grain_t

    # 柔和顶光 + 柱面立体明暗 + 褶皱凹凸
    cyl = 1.0 - 0.14 * np.clip(nx * nx, 0.0, 1.35)
    top_grad = 1.04 - 0.09 * np.clip((yy - 260.0) / 1550.0, 0.0, 1.0)
    gray = (206.0 * cyl * top_grad) + c["fold_hi"] * 0.95 - c["fold_lo"] * 1.15 + tex_mod
    gray = np.clip(gray, 86.0, 248.0)

    # base_gray: RGBA（非保护区为中性灰度；保护区保留本色如素白中衣领/金属扣）
    prot = np.clip(c["protect"], 0.0, 1.0)
    base_rgba = np.zeros((L.SH, L.SW, 4), dtype=np.float32)
    for ch in range(3):
        p_col = c["protect_rgb"][..., ch] * (0.86 + 0.14 * (gray / 206.0))
        base_rgba[..., ch] = gray * (1.0 - prot) + p_col * prot
    base_rgba[..., 3] = alpha_soft * 255.0

    # mask_rgb: 归一化保证 R+G 不超过 1，B 保留提花暗花权重
    mr = np.clip(c["mask_r"], 0.0, 1.0)
    mg = np.clip(c["mask_g"], 0.0, 1.0)
    mb = np.clip(c["mask_b"], 0.0, 1.0) * (1.0 - prot)
    # 防止 R/G 同时过强导致染混
    overlap = np.maximum(mr + mg - 1.0, 0.0)
    mr = np.clip(mr - overlap * mg, 0.0, 1.0)
    # 非透明处但未标记保护或 G 时兜底归 R
    unassigned = np.clip((alpha > 0.35).astype(np.float32) - np.maximum(mr, mg) - prot, 0.0, 1.0)
    mr = np.clip(mr + unassigned, 0.0, 1.0) * (1.0 - prot)
    mg = mg * (1.0 - prot)
    mask_rgb = np.stack([mr, mg, mb], axis=-1) * 255.0

    # sheen_ao: R=AO 阴影，G=丝绸光泽（斜向绸光+褶峰高光），B=固定保护区
    ao = np.clip(c["ao"] - c["fold_lo"] / 130.0, 0.32, 1.0)
    diag_sheen = 0.5 + 0.5 * np.sin((xx * 0.0085 + yy * 0.0038) + 0.6)
    ridge_sheen = np.clip(c["fold_hi"] / 34.0, 0.0, 1.0)
    sheen = np.clip((0.28 * diag_sheen + 0.58 * ridge_sheen + 0.14 * (silk_t * 0.5 + 0.5)) * sheen_amp, 0.0, 1.0) * (1.0 - prot)
    sheen_ao = np.stack([ao, np.maximum(sheen, c["sheen"]), prot], axis=-1) * 255.0

    # 裁切 ink 到衣服轮廓以内微扩 2px
    ink_np = np.asarray(c["ink"], dtype=np.float32)
    ink_clip = np.clip(gaussian_filter(alpha, sigma=1.6) * 2.2, 0.0, 1.0)
    ink_np[..., 3] *= ink_clip

    base_img = Image.fromarray(np.clip(base_rgba, 0, 255).astype(np.uint8), "RGBA").resize((L.CANVAS_W, L.CANVAS_H), Image.Resampling.LANCZOS)
    mask_img = Image.fromarray(np.clip(mask_rgb, 0, 255).astype(np.uint8), "RGB").resize((L.CANVAS_W, L.CANVAS_H), Image.Resampling.LANCZOS)
    ink_img = Image.fromarray(np.clip(ink_np, 0, 255).astype(np.uint8), "RGBA").resize((L.CANVAS_W, L.CANVAS_H), Image.Resampling.LANCZOS)
    sheen_img = Image.fromarray(np.clip(sheen_ao, 0, 255).astype(np.uint8), "RGB").resize((L.CANVAS_W, L.CANVAS_H), Image.Resampling.LANCZOS)
    return base_img, mask_img, ink_img, sheen_img


def _standard_wide_robe_silhouette(cx=L.CX, y_hem=1790, sleeve_drop=900, sleeve_span=650, cuff_w=475, flare=325):
    """构建明代宽袖长袍外轮廓（左/右对称阔袖 + 弧垂衣摆）。"""
    left_sleeve = L.catmull_rom([
        (cx - 108, 286),
        (cx - 292, 344),
        (cx - 498, 434),
        (cx - sleeve_span, 560),
        (cx - sleeve_span + 16, sleeve_drop - 60),
        (cx - sleeve_span + 92, sleeve_drop),
        (cx - 462, sleeve_drop + 42),
        (cx - 322, 742),
        (cx - 252, 650),
    ], 12, False)
    right_sleeve = [(cx * 2 - x, y) for (x, y) in reversed(left_sleeve)]
    body_left = L.catmull_rom([
        (cx - 252, 650),
        (cx - 254, 920),
        (cx - 282, 1280),
        (cx - flare, y_hem - 16),
    ], 10, False)
    hem = L.cubic_bezier((cx - flare, y_hem - 16), (cx - 120, y_hem + 14), (cx + 120, y_hem + 14), (cx + flare, y_hem - 16), 20)
    body_right = L.catmull_rom([
        (cx + flare, y_hem - 16),
        (cx + 282, 1280),
        (cx + 254, 920),
        (cx + 252, 650),
    ], 10, False)
    neck_back = L.cubic_bezier((cx + 108, 286), (cx + 42, 274), (cx - 42, 274), (cx - 108, 286), 12)
    return neck_back + left_sleeve[1:] + body_left[1:] + hem[1:] + body_right[1:] + right_sleeve[1:]


def _add_robe_folds(c, cx=L.CX, y_hem=1790, waist_y=L.WAIST_Y, sleeve_drop=890):
    # 双袖垂坠褶
    for sgn in (-1, 1):
        L.draw_fold_ridge(c["fold_hi"], c["fold_lo"], L.cubic_bezier((cx + sgn * 220, 390), (cx + sgn * 380, 480), (cx + sgn * 480, 620), (cx + sgn * 505, sleeve_drop - 30), 18), sigma=16.0, amp=19.0)
        L.draw_fold_ridge(c["fold_hi"], c["fold_lo"], L.cubic_bezier((cx + sgn * 265, 505), (cx + sgn * 385, 620), (cx + sgn * 410, 740), (cx + sgn * 425, sleeve_drop + 10), 16), sigma=14.0, amp=16.0)
        L.draw_fold_ridge(c["fold_hi"], c["fold_lo"], L.cubic_bezier((cx + sgn * 310, 380), (cx + sgn * 500, 480), (cx + sgn * 580, 610), (cx + sgn * 585, sleeve_drop - 80), 16), sigma=14.0, amp=15.0)
        # 腋下 AO
        arm_m = _line_mask([(cx + sgn * 252, 650), (cx + sgn * 320, 750)], width=46)
        c["ao"] -= gaussian_filter(arm_m, sigma=20.0) * 0.24
        L.draw_tapered_stroke(_ink(c), L.cubic_bezier((cx + sgn * 252, 650), (cx + sgn * 276, 560), (cx + sgn * 304, 460), (cx + sgn * 312, 360), 16), 2.5, 4.2, 2.0, (44, 34, 26, 130))
    # 身前纵向垂褶
    for ox, sway in [(-185, -35), (-98, -14), (0, 0), (96, 14), (186, 36)]:
        pts = L.cubic_bezier((cx + ox, waist_y + 18), (cx + ox + sway * 0.4, 1200), (cx + ox + sway * 0.8, 1520), (cx + ox + sway, y_hem - 36), 18)
        L.draw_fold_ridge(c["fold_hi"], c["fold_lo"], pts, sigma=18.0, amp=18.0 if ox != 0 else 11.0)
    # 上胸肩褶
    for sgn in (-1, 1):
        L.draw_fold_ridge(c["fold_hi"], c["fold_lo"], L.cubic_bezier((cx + sgn * 150, 360), (cx + sgn * 195, 560), (cx + sgn * 208, 720), (cx + sgn * 190, waist_y - 20), 14), sigma=15.0, amp=13.0)
    # 腰带下方柔和投影 AO
    belt_ao = np.exp(-((np.mgrid[0:L.SH, 0:L.SW][0].astype(np.float32) - (waist_y + 42)) / 36.0) ** 2)
    c["ao"] -= belt_ao * 0.14 * c["alpha"]


def build_yuanling_bufu(tex_dict):
    """1. 圆领补服（盘领大袖、右衽暗扣、整块无缝胸前补子、内露白领缘）。"""
    c = _new_canvas()
    cx = L.CX
    robe_poly = _standard_wide_robe_silhouette(cx=cx, y_hem=1790, sleeve_drop=905, sleeve_span=648, flare=336)
    _add_fabric_zone(c, robe_poly, zone="R", b_val=0.88, ink_w=6)

    # 暗摆（两侧内折线条）
    for sgn in (-1, 1):
        bai_pts = [(cx + sgn * 252, 860), (cx + sgn * 282, 1782)]
        L.draw_tapered_stroke(_ink(c), bai_pts, 3.0, 4.5, 3.5, (42, 32, 24, 165))
        L.draw_tapered_stroke(_ink(c), [(cx + sgn * 238, 920), (cx + sgn * 260, 1780)], 2.0, 3.2, 2.5, (48, 38, 28, 120))

    # 宽袖口与下摆缘边（轻微 G 提花/缘边区）
    hem_band = L.cubic_bezier((cx - 332, 1742), (cx - 110, 1768), (cx + 110, 1768), (cx + 332, 1742), 20)
    hem_band += L.cubic_bezier((cx + 336, 1774), (cx + 118, 1804), (cx - 118, 1804), (cx - 336, 1774), 20)
    m_hem = _poly_mask(hem_band) * c["alpha"]
    c["mask_b"] = np.maximum(c["mask_b"], m_hem * 0.98)
    L.draw_ink_stroke(_ink(c), hem_band[:21], width=3, color=(42, 32, 24, 140))

    # 圆领暗扣线：从前领右缘（viewer 左）弧向腋下（wearer's right side）
    seam = L.cubic_bezier((cx - 102, 328), (cx - 178, 376), (cx - 216, 444), (cx - 248, 650), 22)
    L.draw_ink_stroke(_ink(c), seam, width=4, color=(38, 28, 22, 225))
    _add_metal_button(c, cx - 102, 336, r=9)
    _add_metal_button(c, cx - 178, 412, r=8)
    _add_metal_button(c, cx - 224, 535, r=8)

    # 盘领领口（先挖深内领影，再画素白中衣领缘，最后盖外圆领边）
    neck_hole = L.cubic_bezier((cx - 104, 290), (cx - 72, 374), (cx + 72, 374), (cx + 104, 290), 20)
    neck_hole += L.cubic_bezier((cx + 104, 290), (cx + 42, 276), (cx - 42, 276), (cx - 104, 290), 12)
    _add_fabric_zone(c, neck_hole, zone="FIXED", protect_rgb=(218, 208, 192), ink_w=3, ink_col=(72, 58, 46, 200))
    # 素白中衣领缘露边（微呈右衽交错）
    inner_l = [(cx - 82, 292), (cx - 60, 286), (cx + 10, 354), (cx - 10, 366)]
    inner_r = [(cx + 82, 292), (cx + 60, 286), (cx - 22, 362), (cx + 4, 372)]
    _add_fabric_zone(c, inner_l, zone="FIXED", protect_rgb=(244, 238, 224), ink_w=3, ink_col=(82, 70, 56, 200))
    _add_fabric_zone(c, inner_r, zone="FIXED", protect_rgb=(248, 242, 230), ink_w=3, ink_col=(62, 52, 42, 215))
    # 盘领外圈（G 通道保留极窄领缘供微调/同色兼容）
    outer_collar = L.cubic_bezier((cx - 118, 290), (cx - 82, 404), (cx + 82, 404), (cx + 118, 290), 22)
    outer_collar += L.cubic_bezier((cx + 96, 292), (cx + 64, 374), (cx - 64, 374), (cx - 96, 292), 20)
    _add_fabric_zone(c, outer_collar, zone="G", b_val=0.30, ink_w=5)

    _add_robe_folds(c, cx=cx, y_hem=1790, sleeve_drop=905)
    return _finalize_template(c, tex_dict, weave_kind="silk", sheen_amp=0.68)


def build_daopao(tex_dict):
    """2. 士人交领道袍（交领右衽 y 形，宽袖，护领素缘，暗摆在内，无补子）。"""
    c = _new_canvas()
    cx = L.CX
    robe_poly = _standard_wide_robe_silhouette(cx=cx, y_hem=1790, sleeve_drop=915, sleeve_span=660, flare=326)
    _add_fabric_zone(c, robe_poly, zone="R", b_val=0.58, ink_w=6)

    # 护领与下摆宽缘（G 通道）
    hem_band = L.cubic_bezier((cx - 324, 1736), (cx - 110, 1762), (cx + 110, 1762), (cx + 324, 1736), 20)
    hem_band += L.cubic_bezier((cx + 326, 1774), (cx + 118, 1804), (cx - 118, 1804), (cx - 326, 1774), 20)
    _add_fabric_zone(c, hem_band, zone="G", b_val=0.25, ink_w=4)

    # 左右袖口缘边（G 通道）
    for sgn in (-1, 1):
        cuff = [(cx + sgn * 646, 560), (cx + sgn * 630, 860), (cx + sgn * 562, 916), (cx + sgn * 538, 902), (cx + sgn * 602, 848), (cx + sgn * 618, 566)]
        _add_fabric_zone(c, cuff, zone="G", b_val=0.18, ink_w=4)
        # 暗摆折线
        L.draw_tapered_stroke(_ink(c), [(cx + sgn * 246, 860), (cx + sgn * 270, 1742)], 2.5, 4.0, 3.0, (42, 32, 24, 150))

    # 交领内中衣 + 外领宽缘（严格右衽 y 形）
    neck_back = L.cubic_bezier((cx - 102, 286), (cx - 60, 314), (cx + 60, 314), (cx + 102, 286), 16)
    neck_back += [(cx + 102, 286), (cx + 42, 274), (cx - 42, 274)] + [(cx - 102, 286)]
    _add_fabric_zone(c, neck_back, zone="FIXED", protect_rgb=(210, 200, 186), ink_w=3, ink_col=(72, 60, 48, 190))
    _add_inner_cross_collar(c, cx=cx, y_top=282, y_v=542, w_neck=96, draw_outer_v=True, collar_band_w=32)

    _add_robe_folds(c, cx=cx, y_hem=1790, sleeve_drop=915)
    return _finalize_template(c, tex_dict, weave_kind="cotton", sheen_amp=0.45)


def build_yisao(tex_dict):
    """3. 武官曳撒（上衣交领右衽，腰接细密马面褶裙+膝襕+裙襕，无马蹄袖）。"""
    c = _new_canvas()
    cx = L.CX
    # 上衣与稍收束的阔袖（绝非清代马蹄袖）
    left_sleeve = L.catmull_rom([
        (cx - 106, 286),
        (cx - 286, 344),
        (cx - 486, 434),
        (cx - 624, 558),
        (cx - 612, 748),
        (cx - 562, 792),
        (cx - 436, 768),
        (cx - 306, 688),
        (cx - 238, 636),
    ], 12, False)
    right_sleeve = [(cx * 2 - x, y) for (x, y) in reversed(left_sleeve)]
    upper_poly = L.cubic_bezier((cx + 106, 286), (cx + 42, 274), (cx - 42, 274), (cx - 106, 286), 12)
    upper_poly += left_sleeve[1:] + [(cx - 238, 895), (cx + 238, 895)] + right_sleeve[1:]
    _add_fabric_zone(c, upper_poly, zone="R", b_val=0.65, ink_w=6)

    # 下裙：宽大微扩细密褶裙（腰 895 到下摆 1785）
    hem_curve = L.cubic_bezier((cx - 376, 1770), (cx - 140, 1802), (cx + 140, 1802), (cx + 376, 1770), 22)
    skirt_poly = [(cx - 238, 895)] + hem_curve + [(cx + 238, 895)]
    _add_fabric_zone(c, skirt_poly, zone="R", b_val=0.52, ink_w=6)

    # 马面褶裙：中央光面两侧密褶（每侧 6 褶，先绘褶线再压盖膝襕/裙襕以防线条透出）
    for sgn in (-1, 1):
        for k in range(6):
            t0 = 0.24 + k * 0.14
            t1 = 0.26 + k * 0.145
            xt = cx + sgn * 238 * t0
            xb = cx + sgn * 368 * t1
            _add_pleat_shadow(c, xt, xb, 902, 1766, width=10, amp=26.0)
        # 两侧开衩暗示
        L.draw_ink_stroke(_ink(c), [(cx + sgn * 242, 920), (cx + sgn * 290, 1260)], width=5, color=(34, 24, 20, 220))
        # 平直袖口边（G 通道）
        cuff = [(cx + sgn * 612, 560), (cx + sgn * 604, 748), (cx + sgn * 556, 786), (cx + sgn * 524, 780), (cx + sgn * 568, 738), (cx + sgn * 580, 566)]
        _add_fabric_zone(c, cuff, zone="G", b_val=0.70, ink_w=4, clear_under=True)

    # 膝襕（装饰横带，G + B 强提花，清除下层褶线防穿帮）
    knee_top = L.cubic_bezier((cx - 322, 1280), (cx - 110, 1300), (cx + 110, 1300), (cx + 322, 1280), 20)
    knee_bot = L.cubic_bezier((cx + 340, 1418), (cx + 120, 1442), (cx - 120, 1442), (cx - 340, 1418), 20)
    _add_fabric_zone(c, knee_top + knee_bot, zone="G", b_val=0.98, ink_w=4, clear_under=True)

    # 裙襕底边（G + B 强提花，清除下层褶线防穿帮）
    hemb_top = L.cubic_bezier((cx - 368, 1696), (cx - 128, 1724), (cx + 128, 1724), (cx + 368, 1696), 20)
    hemb_bot = list(reversed(hem_curve))
    _add_fabric_zone(c, hemb_top + hemb_bot, zone="G", b_val=0.98, ink_w=4, clear_under=True)

    # 交领右衽 y 形
    neck_back = L.cubic_bezier((cx - 102, 286), (cx - 60, 314), (cx + 60, 314), (cx + 102, 286), 16) + [(cx + 42, 274), (cx - 42, 274)]
    _add_fabric_zone(c, neck_back, zone="FIXED", protect_rgb=(210, 200, 186), ink_w=3, ink_col=(72, 60, 48, 190))
    _add_inner_cross_collar(c, cx=cx, y_top=282, y_v=498, w_neck=94, draw_outer_v=True, collar_band_w=28)
    # 上衣腰缝 + 双袖柔和褶皱
    L.draw_ink_stroke(_ink(c), [(cx - 238, 895), (cx + 238, 895)], width=5, color=(34, 26, 20, 235))
    for sgn in (-1, 1):
        L.draw_fold_ridge(c["fold_hi"], c["fold_lo"], L.cubic_bezier((cx + sgn * 210, 390), (cx + sgn * 365, 470), (cx + sgn * 470, 595), (cx + sgn * 505, 758), 16), sigma=15.0, amp=18.0)
    return _finalize_template(c, tex_dict, weave_kind="damask", sheen_amp=0.66)


def build_zhanpao(tex_dict):
    """4. 军用战袍胖袄（景泰短身絮棉绗缝，交领右衽，平直利落袖口）。"""
    c = _new_canvas()
    cx = L.CX
    y_hem = 1358
    left_sleeve = L.catmull_rom([
        (cx - 108, 288),
        (cx - 294, 344),
        (cx - 498, 434),
        (cx - 606, 540),
        (cx - 592, 668),
        (cx - 548, 696),
        (cx - 442, 678),
        (cx - 310, 624),
        (cx - 246, 590),
    ], 12, False)
    right_sleeve = [(cx * 2 - x, y) for (x, y) in reversed(left_sleeve)]
    hem = L.cubic_bezier((cx - 312, y_hem - 16), (cx - 110, y_hem + 14), (cx + 110, y_hem + 14), (cx + 312, y_hem - 16), 20)
    body_l = L.catmull_rom([(cx - 246, 590), (cx - 246, 870), (cx - 278, 1120), (cx - 312, y_hem - 16)], 10, False)
    body_r = [(cx * 2 - x, y) for (x, y) in reversed(body_l)]
    coat_poly = L.cubic_bezier((cx + 108, 288), (cx + 42, 274), (cx - 42, 274), (cx - 108, 288), 12)
    coat_poly += left_sleeve[1:] + body_l[1:] + hem[1:] + body_r[1:] + right_sleeve[1:]
    _add_fabric_zone(c, coat_poly, zone="R", b_val=0.35, ink_w=6)

    # 胖袄厚实棉布绗缝纹理（竖道+微菱格）
    for qx in range(cx - 230, cx + 231, 56):
        pts = [(qx, 420), (qx + (qx - cx) * 0.14, y_hem - 36)]
        m_q = _line_mask(pts, width=8) * c["alpha"]
        c["fold_lo"] += gaussian_filter(m_q, sigma=5.5) * 14.0
        c["fold_hi"] += gaussian_filter(np.roll(m_q, 14, axis=1), sigma=9.0) * 10.0
        L.draw_ink_stroke(_ink(c), pts, width=2, color=(46, 36, 28, 95))
    for qy in range(520, y_hem - 50, 128):
        pts = [(cx - 290, qy), (cx + 290, qy)]
        m_q = _line_mask(pts, width=7) * c["alpha"]
        c["fold_lo"] += gaussian_filter(m_q, sigma=4.5) * 10.0
        L.draw_ink_stroke(_ink(c), pts, width=2, color=(46, 36, 28, 80))

    # 下摆宽缘与平直袖口（G 通道）
    hemb = L.cubic_bezier((cx - 306, y_hem - 58), (cx - 110, y_hem - 30), (cx + 110, y_hem - 30), (cx + 306, y_hem - 58), 18)
    hemb += list(reversed(hem))
    _add_fabric_zone(c, hemb, zone="G", b_val=0.22, ink_w=4)
    for sgn in (-1, 1):
        cuff = [(cx + sgn * 598, 540), (cx + sgn * 586, 668), (cx + sgn * 542, 692), (cx + sgn * 504, 684), (cx + sgn * 548, 658), (cx + sgn * 560, 546)]
        _add_fabric_zone(c, cuff, zone="G", b_val=0.18, ink_w=4)
        L.draw_fold_ridge(c["fold_hi"], c["fold_lo"], L.cubic_bezier((cx + sgn * 215, 385), (cx + sgn * 365, 455), (cx + sgn * 485, 535), (cx + sgn * 515, 655), 14), sigma=16.0, amp=19.0)
        # 战袍侧开衩与护边钉扣
        L.draw_ink_stroke(_ink(c), [(cx + sgn * 276, 1080), (cx + sgn * 308, y_hem - 24)], width=4, color=(36, 28, 22, 210))

    # 交领右衽 y 形
    neck_back = L.cubic_bezier((cx - 102, 288), (cx - 60, 314), (cx + 60, 314), (cx + 102, 288), 16) + [(cx + 42, 274), (cx - 42, 274)]
    _add_fabric_zone(c, neck_back, zone="FIXED", protect_rgb=(210, 200, 186), ink_w=3, ink_col=(72, 60, 48, 190))
    _add_inner_cross_collar(c, cx=cx, y_top=282, y_v=494, w_neck=94, draw_outer_v=True, collar_band_w=30)
    return _finalize_template(c, tex_dict, weave_kind="cotton", sheen_amp=0.22)


def _build_nvzi_shared_skirt_and_jacket(c, cx=L.CX):
    """构建女子常服与礼服共用的底层体系：马面裙（打褶+裙襕）+ 立领大襟右衽长袄（金属子母扣）。"""
    # 1. 下装：明代马面裙（G 通道主染，下摆裙襕强提花 B）
    hem = L.cubic_bezier((cx - 388, 1772), (cx - 135, 1806), (cx + 135, 1806), (cx + 388, 1772), 24)
    skirt_poly = [(cx - 246, 980)] + hem + [(cx + 246, 980)]
    _add_fabric_zone(c, skirt_poly, zone="G", b_val=0.45, ink_w=6)
    # 裙襕底缘织花带（强 B 通道）
    lan_top = L.cubic_bezier((cx - 374, 1624), (cx - 128, 1656), (cx + 128, 1656), (cx + 374, 1624), 22)
    lan_top2 = L.cubic_bezier((cx + 384, 1742), (cx + 134, 1774), (cx - 134, 1774), (cx - 384, 1742), 22)
    m_lan = _poly_mask(lan_top + lan_top2) * c["alpha"]
    c["mask_b"] = np.maximum(c["mask_b"], m_lan * 1.0)
    L.draw_ink_stroke(_ink(c), lan_top, width=4, color=(42, 32, 24, 170))
    L.draw_ink_stroke(_ink(c), list(reversed(lan_top2)), width=4, color=(42, 32, 24, 170))
    # 中央光面马面边缘线 + 两侧密褶
    for sgn in (-1, 1):
        L.draw_ink_stroke(_ink(c), [(cx + sgn * 84, 985), (cx + sgn * 124, 1784)], width=4, color=(38, 28, 22, 195))
        for k in range(5):
            t0 = 0.38 + k * 0.145
            xt = cx + sgn * 246 * t0
            xb = cx + sgn * 380 * (t0 + 0.02)
            _add_pleat_shadow(c, xt, xb, 988, 1768, width=10, amp=27.0)
    # 马面下端轻描垂褶
    L.draw_fold_ridge(c["fold_hi"], c["fold_lo"], [(cx, 1020), (cx, 1765)], sigma=18.0, amp=9.0)

    # 2. 上装：立领长袄（琵琶袖 + 右衽大襟 + 两粒金属子母扣，R 通道主染）
    left_sleeve = L.catmull_rom([
        (cx - 102, 304),
        (cx - 280, 356),
        (cx - 468, 444),
        (cx - 586, 566),
        (cx - 560, 742),
        (cx - 498, 796),
        (cx - 418, 772),
        (cx - 320, 680),
        (cx - 242, 616),
    ], 12, False)
    right_sleeve = [(cx * 2 - x, y) for (x, y) in reversed(left_sleeve)]
    ao_hem = L.cubic_bezier((cx - 280, 1054), (cx - 100, 1086), (cx + 100, 1086), (cx + 280, 1054), 18)
    jacket_poly = L.cubic_bezier((cx + 102, 304), (cx + 42, 294), (cx - 42, 294), (cx - 102, 304), 12)
    jacket_poly += left_sleeve[1:] + [(cx - 242, 820), (cx - 280, 1054)] + ao_hem[1:] + [(cx + 242, 820)] + right_sleeve[1:]
    _add_fabric_zone(c, jacket_poly, zone="R", b_val=0.88, ink_w=6, clear_under=True)
    # 上衣下摆暗影 AO 落于马面裙上
    ao_band = np.exp(-((np.mgrid[0:L.SH, 0:L.SW][0].astype(np.float32) - 1094.0) / 30.0) ** 2)
    c["ao"] -= ao_band * 0.18 * (c["mask_g"] > 0.2).astype(np.float32)

    # 大襟右衽弧线（从领前向 viewer 左侧=wearer's right side 弧下）
    dajin = L.cubic_bezier((cx - 46, 338), (cx - 118, 376), (cx - 188, 434), (cx - 244, 622), 20)
    L.draw_ink_stroke(_ink(c), dajin, width=4, color=(38, 28, 22, 235))
    # 素白小立领与两粒金属子母扣（绝非清代布盘扣）
    stand_collar = L.cubic_bezier((cx - 88, 282), (cx - 32, 272), (cx + 32, 272), (cx + 88, 282), 14)
    stand_collar += L.cubic_bezier((cx + 96, 334), (cx + 36, 344), (cx - 36, 344), (cx - 96, 334), 14)
    _add_fabric_zone(c, stand_collar, zone="FIXED", protect_rgb=(244, 238, 224), ink_w=4, ink_col=(48, 38, 30, 235))
    _add_metal_button(c, cx - 22, 298, r=9)
    _add_metal_button(c, cx - 22, 326, r=9)
    _add_metal_button(c, cx - 170, 424, r=8)
    _add_metal_button(c, cx - 226, 540, r=8)

    # 袖口滚边（细腻素缘）
    for sgn in (-1, 1):
        cuff = [(cx + sgn * 586, 566), (cx + sgn * 560, 742), (cx + sgn * 500, 792), (cx + sgn * 474, 782), (cx + sgn * 528, 730), (cx + sgn * 554, 570)]
        _add_fabric_zone(c, cuff, zone="G", b_val=0.65, ink_w=4)
        L.draw_fold_ridge(c["fold_hi"], c["fold_lo"], L.cubic_bezier((cx + sgn * 204, 390), (cx + sgn * 365, 470), (cx + sgn * 468, 600), (cx + sgn * 490, 755), 14), sigma=15.0, amp=17.0)
    for ox in (-138, 0, 140):
        L.draw_fold_ridge(c["fold_hi"], c["fold_lo"], [(cx + ox, 470), (cx + ox * 1.15, 1035)], sigma=17.0, amp=13.0)


def build_nvzi_changfu(tex_dict):
    """5. 立领长袄 + 马面裙（常服版，永乐开放）。"""
    c = _new_canvas()
    _build_nvzi_shared_skirt_and_jacket(c, cx=L.CX)
    return _finalize_template(c, tex_dict, weave_kind="silk", sheen_amp=0.60)


def build_nvzi_lifu(tex_dict):
    """6. 大袖衫 + 霞帔礼服版（万历开放；共用常服马面裙与立领底盘，外罩对襟阔大袖衫）。"""
    c = _new_canvas()
    cx = L.CX
    _build_nvzi_shared_skirt_and_jacket(c, cx=cx)

    # 叠加外罩大袖衫左右阔袖与对襟飘逸长身（开曲线分段避免 Catmull-Rom 闭合过冲刺出衣架）
    for sgn in (-1, 1):
        sleeve_curve = L.catmull_rom([
            (cx + sgn * 84, 304),
            (cx + sgn * 290, 344),
            (cx + sgn * 536, 424),
            (cx + sgn * 706, 560),
            (cx + sgn * 696, 1060),
            (cx + sgn * 586, 1170),
            (cx + sgn * 372, 1094),
            (cx + sgn * 292, 960),
        ], 12, False)
        flap_curve = L.catmull_rom([
            (cx + sgn * 292, 960),
            (cx + sgn * 308, 1290),
            (cx + sgn * 340, 1510),
        ], 10, False)
        hem_curve = L.cubic_bezier(
            (cx + sgn * 340, 1510),
            (cx + sgn * 265, 1546),
            (cx + sgn * 180, 1548),
            (cx + sgn * 106, 1538),
            12,
        )
        outer_side = sleeve_curve + flap_curve[1:] + hem_curve[1:] + [(cx + sgn * 74, 312)]
        _add_fabric_zone(c, outer_side, zone="R", b_val=0.96, ink_w=6, clear_under=True)
        # 阔大袖口与对襟通长织金花缘（G 通道 + 强 B 提花）
        cuff_edge = [(cx + sgn * 706, 560), (cx + sgn * 696, 1060), (cx + sgn * 654, 1110), (cx + sgn * 626, 1076), (cx + sgn * 658, 1030), (cx + sgn * 668, 568)]
        _add_fabric_zone(c, cuff_edge, zone="G", b_val=1.0, ink_w=4, clear_under=True)
        duijin_edge = [(cx + sgn * 74, 312), (cx + sgn * 116, 316), (cx + sgn * 144, 1532), (cx + sgn * 104, 1538)]
        _add_fabric_zone(c, duijin_edge, zone="G", b_val=1.0, ink_w=4, clear_under=True)
        hem_edge = [(cx + sgn * 104, 1480), (cx + sgn * 336, 1460), (cx + sgn * 340, 1510), (cx + sgn * 106, 1538)]
        _add_fabric_zone(c, hem_edge, zone="G", b_val=1.0, ink_w=4, clear_under=True)
        L.draw_fold_ridge(c["fold_hi"], c["fold_lo"], L.cubic_bezier((cx + sgn * 240, 390), (cx + sgn * 450, 490), (cx + sgn * 560, 740), (cx + sgn * 580, 1120), 16), sigma=18.0, amp=20.0)
        L.draw_fold_ridge(c["fold_hi"], c["fold_lo"], L.cubic_bezier((cx + sgn * 185, 620), (cx + sgn * 225, 960), (cx + sgn * 255, 1280), (cx + sgn * 260, 1480), 16), sigma=15.0, amp=16.0)
    return _finalize_template(c, tex_dict, weave_kind="damask", sheen_amp=0.76)


def _paste_centered(canvas_rgba: Image.Image, overlay_rgba: Image.Image, cx: int, cy: int, size_wh=None):
    ov = overlay_rgba if size_wh is None else overlay_rgba.resize(size_wh, Image.Resampling.LANCZOS)
    x0 = cx - ov.width // 2
    y0 = cy - ov.height // 2
    canvas_rgba.alpha_composite(ov, dest=(x0, y0))


def composite_garment(
    tmpl_dir: str,
    meta: dict,
    main_hex: str,
    trim_hex: str,
    pattern_img: Image.Image = None,
    pattern_scale: float = 5.5,
    pattern_strength: float = 0.42,
    weave_contrast: float = 1.0,
    silk_sheen: float = 0.36,
    gold_thread: float = 0.0,
    badge_img: Image.Image = None,
    headwear_img: Image.Image = None,
    belt_img: Image.Image = None,
    xiapei_img: Image.Image = None,
    hanger_img: Image.Image = None,
    error_main: float = 0.0,
    error_trim: float = 0.0,
    error_badge: float = 0.0,
) -> Image.Image:
    """以与 garment_dye.gdshader 一致的数值公式在 CPU 合成平铺样衣预览图（RGBA 768x960）。"""
    base_rgba = np.asarray(Image.open(os.path.join(tmpl_dir, "base_gray.png")).convert("RGBA"), dtype=np.float32) / 255.0
    mask = np.asarray(Image.open(os.path.join(tmpl_dir, "mask_rgb.png")).convert("RGB"), dtype=np.float32) / 255.0
    aux = np.asarray(Image.open(os.path.join(tmpl_dir, "sheen_ao.png")).convert("RGB"), dtype=np.float32) / 255.0
    ink = np.asarray(Image.open(os.path.join(tmpl_dir, "ink_lineart.png")).convert("RGBA"), dtype=np.float32) / 255.0

    h, w = base_rgba.shape[:2]
    mc = hex_to_rgb01(main_hex)
    tc = hex_to_rgb01(trim_hex)
    pc = hex_to_rgb01("#f3e9d1")
    ec = hex_to_rgb01("#d62924")

    gray = np.clip(0.86 + (base_rgba[..., 0] - 0.86) * weave_contrast, 0.18, 1.0)
    ao = 0.68 + 0.32 * aux[..., 0]
    sheen = aux[..., 1] * silk_sheen
    prot = aux[..., 2]

    wr, wg, wb = mask[..., 0], mask[..., 1], mask[..., 2]
    w_sum = np.maximum(wr + wg, 1.0)
    blend_w = np.clip(wr + wg, 0.0, 1.0)[..., None]
    dye = (1.0 - blend_w) * np.array([0.94, 0.91, 0.85], dtype=np.float32) + blend_w * ((mc * wr[..., None] + tc * wg[..., None]) / w_sum[..., None])
    dye = dye * (1.0 - prot[..., None] * 0.88) + base_rgba[..., :3] * (prot[..., None] * 0.88)

    luma = 0.299 * dye[..., 0] + 0.587 * dye[..., 1] + 0.114 * dye[..., 2]
    dark_lift = np.clip((0.32 - luma) / (0.32 - 0.08), 0.0, 1.0)
    dark_lift = dark_lift * dark_lift * (3.0 - 2.0 * dark_lift)

    col = dye * (gray * ao * 1.12)[..., None]
    sheen_tint = 0.65 * np.array([1.0, 0.97, 0.92], dtype=np.float32) + 0.35 * (dye + 0.18)
    col += sheen_tint * (sheen * (0.28 + 0.52 * dark_lift))[..., None]

    if pattern_img is not None and pattern_strength > 0.01:
        p_rgba = np.asarray(pattern_img.convert("RGBA"), dtype=np.float32) / 255.0
        ph, pw = p_rgba.shape[:2]
        yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
        py = (np.floor(yy / h * pattern_scale * ph).astype(np.int32)) % ph
        px = (np.floor(xx / w * pattern_scale * pw).astype(np.int32)) % pw
        p_tile = p_rgba[py, px]
        pat_amt = wb * p_tile[..., 3] * pattern_strength * (1.0 - prot)
        pat_tint = pc * (1.0 - gold_thread) + np.array([0.87, 0.72, 0.34], dtype=np.float32) * gold_thread
        target = pat_tint * (0.72 + 0.35 * gray)[..., None]
        col = col * (1.0 - pat_amt[..., None]) + (col * 0.18 + target * 0.82) * pat_amt[..., None]

    ink_rgb = ink[..., :3] * (1.0 - dark_lift[..., None] * 0.55) + np.array([0.32, 0.30, 0.28], dtype=np.float32) * (dark_lift[..., None] * 0.55)
    col = col * (1.0 - ink[..., 3:4] * 0.92) + ink_rgb * (ink[..., 3:4] * 0.92)

    if error_main > 0.0 or error_trim > 0.0:
        err = np.clip(np.maximum(error_main * wr, error_trim * wg), 0.0, 1.0)
        col = col * (1.0 - err[..., None] * 0.52) + ec * (err[..., None] * 0.52)

    out_rgba = np.zeros((h, w, 4), dtype=np.uint8)
    out_rgba[..., :3] = np.clip(col * 255.0, 0, 255).astype(np.uint8)
    out_rgba[..., 3] = np.clip(base_rgba[..., 3] * 255.0, 0, 255).astype(np.uint8)
    garment = Image.fromarray(out_rgba, "RGBA")

    # 分层叠加：木衣架 -> 样衣投影 -> 样衣 -> 霞帔 -> 补子 -> 革带 -> 冠帽
    stage = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    if hanger_img is not None:
        stage.alpha_composite(hanger_img)
    # 极淡样衣投影
    g_sh = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sh_a = garment.getchannel("A").filter(ImageFilter.GaussianBlur(7))
    g_sh_np = np.zeros((h, w, 4), dtype=np.uint8)
    g_sh_np[..., :3] = (46, 36, 26)
    g_sh_np[..., 3] = np.clip(np.asarray(sh_a, dtype=np.float32) * 0.18, 0, 255).astype(np.uint8)
    stage.alpha_composite(Image.fromarray(g_sh_np, "RGBA"), dest=(6, 10))
    stage.alpha_composite(garment)

    if xiapei_img is not None:
        stage.alpha_composite(xiapei_img)

    if badge_img is not None and meta.get("badge_center_1x"):
        bcx, bcy = meta["badge_center_1x"]
        bsz = meta["badge_size_1x"]
        b_ov = badge_img.resize((bsz, bsz), Image.Resampling.LANCZOS)
        if error_badge > 0.0:
            bd_np = np.asarray(b_ov, dtype=np.float32) / 255.0
            bd_np[..., :3] = bd_np[..., :3] * 0.48 + ec * 0.52
            b_ov = Image.fromarray(np.clip(bd_np * 255.0, 0, 255).astype(np.uint8), "RGBA")
            dr_e = ImageDraw.Draw(b_ov)
            dr_e.rectangle((0, 0, bsz - 1, bsz - 1), outline=(228, 38, 32, 255), width=6)
        _paste_centered(stage, b_ov, bcx, bcy)

    if belt_img is not None:
        stage.alpha_composite(belt_img)

    if headwear_img is not None:
        stage.alpha_composite(headwear_img)

    return stage


def _card_frame(bg: Image.Image, title: str, subtitle: str, tex_dict: dict):
    d = ImageDraw.Draw(bg)
    w, h = bg.size
    d.rectangle((18, 18, w - 18, h - 18), outline=(128, 98, 62), width=3)
    d.rectangle((26, 26, w - 26, h - 26), outline=(176, 148, 108), width=1)
    f_title = L.load_font(42, kai=True)
    f_sub = L.load_font(21, kai=False)
    d.text((48, 38), title, fill=(44, 32, 22), font=f_title)
    d.text((50, 92), subtitle, fill=(104, 84, 62), font=f_sub)
    d.line([(48, 130), (w - 48, 130)], fill=(156, 128, 88), width=2)
    return d


def generate_previews(tex_dict, hanger_img, xiapei_img, badge_imgs, pat_imgs, hw_imgs, belt_imgs):
    prev_dir = os.path.join(OUT_ROOT, "previews")
    os.makedirs(prev_dir, exist_ok=True)
    f_lbl = L.load_font(24, kai=True)
    f_sm = L.load_font(17, kai=False)
    f_id = L.load_font(14, kai=False)

    # 1. 六套形制模板总览图（contact_sheet_templates.png）
    cw, ch = 1980, 1260
    sheet = L.make_xuan_backdrop(cw, ch, tex_dict)
    d = _card_frame(sheet, "《大明织造录》v1.1 六套平铺服饰形制总览", "统一 768×960 画布 · 灰度底图 + RGB 分区 Mask + 独立配件叠加 · 严格右衽 · 零明黄/五爪龙纹", tex_dict)
    card_w, card_h = 610, 520
    for idx, meta in enumerate(TEMPLATE_META):
        col_i = idx % 3
        row_i = idx // 3
        x0 = 48 + col_i * (card_w + 27)
        y0 = 156 + row_i * (card_h + 24)
        d.rounded_rectangle((x0, y0, x0 + card_w, y0 + card_h), radius=10, fill=(248, 242, 228), outline=(176, 148, 108), width=2)
        p_img = Image.open(os.path.join(OUT_ROOT, "templates", meta["costume_id"], "preview_default.png")).convert("RGBA")
        p_sm = p_img.resize((352, 440), Image.Resampling.LANCZOS)
        sheet.paste(p_sm, (x0 + 18, y0 + 26), p_sm)
        tx = x0 + 382
        d.text((tx, y0 + 36), meta["name"].split("（")[0], fill=(42, 30, 20), font=f_lbl)
        era_txt = {1: "永乐（第1幕）", 2: "景泰（第2幕）", 3: "万历（第3幕）"}[meta["era_min"]]
        lines = [
            f"ID: {meta['costume_id']}",
            f"解锁: {era_txt}",
            f"主色: {COLOR_MAP[meta['default_main']]['name'].split('（')[0]}",
            f"辅色: {COLOR_MAP[meta['default_trim']]['name'].split('（')[0]}",
            f"面料: {FABRIC_MAP[meta['default_fabric']]['name']}",
            f"纹样: {meta['default_pattern']}",
            f"补子: {meta['default_badge'] or '无（锁死）'}",
            f"冠帽: {meta['default_headwear'] or '无'}",
        ]
        for li, txt in enumerate(lines):
            d.text((tx, y0 + 90 + li * 31), txt, fill=(78, 64, 48), font=f_id if li == 0 else f_sm)
        # 展示 3 张缩略技术层（base/mask/sheen）
        tdir = os.path.join(OUT_ROOT, "templates", meta["costume_id"])
        for ti, (fn, tag) in enumerate([("base_gray.png", "灰度"), ("mask_rgb.png", "Mask"), ("sheen_ao.png", "AO/光")]):
            ti_im = Image.open(os.path.join(tdir, fn)).convert("RGB").resize((62, 78), Image.Resampling.LANCZOS)
            lx = tx + ti * 70
            sheet.paste(ti_im, (lx, y0 + 380))
            d.rectangle((lx, y0 + 380, lx + 62, y0 + 458), outline=(140, 118, 88), width=1)
            d.text((lx + 10, y0 + 462), tag, fill=(96, 78, 56), font=f_sm)
    sheet.save(os.path.join(prev_dir, "contact_sheet_templates.png"))

    # 2. 七正色实时染色测试（验证玄色/素白可读性，绝无明黄）
    sw_w, sw_h = 2040, 740
    sw = L.make_xuan_backdrop(sw_w, sw_h, tex_dict)
    d = _card_frame(sw, "七种合法正色实时草木染验证（含玄色/素白褶皱可读性）", "全部来自《天工开物·彰施》草木染正色 · 已彻底排除明黄（imperial_yellow）", tex_dict)
    yl_dir = os.path.join(OUT_ROOT, "templates", "costume_yuanling_bufu")
    yl_meta = TEMPLATE_MAP["costume_yuanling_bufu"]
    card_sw = 266
    for idx, col_d in enumerate(POSITIVE_COLORS):
        x0 = 42 + idx * (card_sw + 16)
        y0 = 160
        d.rounded_rectangle((x0, y0, x0 + card_sw, y0 + 530), radius=8, fill=(248, 242, 228), outline=(176, 148, 108), width=2)
        ren = composite_garment(
            yl_dir, yl_meta,
            main_hex=col_d["hex"],
            trim_hex="#ebe3d0" if col_d["id"] != "su_bai" else "#2f5b73",
            pattern_img=pat_imgs["cloud"],
            pattern_strength=0.38 if col_d["id"] != "su_bai" else 0.25,
            silk_sheen=0.46 if col_d["id"] != "xuan" else 0.62,
            badge_img=badge_imgs["wen_02"],
            belt_img=belt_imgs["yinsahua_dai"],
            hanger_img=hanger_img,
        )
        sm = ren.resize((250, 312), Image.Resampling.LANCZOS)
        sw.paste(sm, (x0 + 8, y0 + 14), sm)
        # 色卡块
        hr = tuple(int(col_d["hex"].lstrip("#")[k:k + 2], 16) for k in (0, 2, 4))
        d.rounded_rectangle((x0 + 20, y0 + 344, x0 + 82, y0 + 394), radius=4, fill=hr, outline=(52, 40, 30), width=2)
        d.text((x0 + 96, y0 + 344), col_d["name"].split("（")[0], fill=(38, 28, 20), font=f_lbl)
        d.text((x0 + 96, y0 + 378), col_d["hex"].upper(), fill=(92, 74, 54), font=f_sm)
        d.text((x0 + 20, y0 + 414), f"ID: {col_d['id']}", fill=(78, 64, 48), font=f_sm)
        d.text((x0 + 20, y0 + 444), col_d["dye_note"], fill=(96, 78, 56), font=f_sm)
        d.text((x0 + 20, y0 + 474), f"用途域: {col_d['rank_group']}", fill=(116, 98, 74), font=f_sm)
    sw.save(os.path.join(prev_dir, "swatch_sheet_colors.png"))

    # 3. 10 枚整块方形明代补子总览（文 6 + 武 4，pending）
    bw, bh = 1660, 760
    bs = L.make_xuan_backdrop(bw, bh, tex_dict)
    d = _card_frame(bs, "十枚整块无缝明代补子占位图集（wen_01..06 / wu_01..04）", "historiography: pending（校核前仅按 badge_side 文禽/武兽校验，严禁将未校核鸟兽-品级映射写入生产规则）", tex_dict)
    for i in range(1, 7):
        bid = f"wen_0{i}"
        x0 = 56 + (i - 1) * 260
        y0 = 168
        d.rounded_rectangle((x0, y0, x0 + 236, y0 + 266), radius=8, fill=(248, 242, 228), outline=(168, 138, 96), width=2)
        bm = badge_imgs[bid].resize((188, 188), Image.Resampling.LANCZOS)
        bs.paste(bm, (x0 + 24, y0 + 16), bm)
        d.text((x0 + 26, y0 + 218), f"{bid} · 文禽补·样{i}", fill=(42, 30, 20), font=f_sm)
    for i in range(1, 5):
        bid = f"wu_0{i}"
        x0 = 56 + (i - 1) * 260
        y0 = 460
        d.rounded_rectangle((x0, y0, x0 + 236, y0 + 266), radius=8, fill=(248, 242, 228), outline=(168, 138, 96), width=2)
        bm = badge_imgs[bid].resize((188, 188), Image.Resampling.LANCZOS)
        bs.paste(bm, (x0 + 24, y0 + 16), bm)
        d.text((x0 + 26, y0 + 218), f"{bid} · 武兽补·样{i}", fill=(42, 30, 20), font=f_sm)
    d.rounded_rectangle((1106, 460, 1598, 726), radius=8, fill=(238, 230, 212), outline=(176, 148, 108), width=2)
    d.text((1134, 492), "形制考据自查说明", fill=(42, 30, 20), font=f_lbl)
    for k, note in enumerate([
        "• 整块无缝方形，非清代对开式前胸补",
        "• 底部含海水江崖与祥云衬底构图",
        "• 严禁五爪龙纹（龙纹不入任何选项池）",
        "• 图录未收高阶/其余品级留待考据增补",
        "• 全部 10 枚独立 256×256 PNG 分层",
    ]):
        d.text((1134, 540 + k * 34), note, fill=(84, 68, 48), font=f_sm)
    bs.save(os.path.join(prev_dir, "badge_sheet_10.png"))

    # 4. 纹样 / 冠帽 / 革带 / 霞帔与木衣架配件盘点图
    aw, ah = 1860, 1040
    asheet = L.make_xuan_backdrop(aw, ah, tex_dict)
    d = _card_frame(asheet, "暗花纹样、冠帽、革带与独立配件图层总览", "无缝四方连续暗花（5 种） · 冠帽（3 顶） · 革带（8 条） · 木衣架与霞帔（2 件）", tex_dict)
    d.text((54, 150), "一、无缝暗花纹样（叠加于 Mask B 通道）", fill=(48, 34, 22), font=f_lbl)
    for idx, pid in enumerate(["plain", "small_lotus", "cloud", "branch_flower", "sea_cliff"]):
        x0 = 54 + idx * 244
        y0 = 194
        swatch_bg = Image.new("RGBA", (180, 180), (47, 91, 115, 255))
        # 2x2 平铺缩略以直观核验四方连续接缝
        p_src = pat_imgs[pid]
        tiled = Image.new("RGBA", (p_src.width * 2, p_src.height * 2), (0, 0, 0, 0))
        for tx in (0, p_src.width):
            for ty in (0, p_src.height):
                tiled.paste(p_src, (tx, ty))
        pt = tiled.resize((180, 180), Image.Resampling.LANCZOS)
        swatch_bg.alpha_composite(pt)
        asheet.paste(swatch_bg.convert("RGB"), (x0, y0))
        d.rectangle((x0, y0, x0 + 180, y0 + 180), outline=(120, 96, 66), width=2)
        d.text((x0 + 8, y0 + 190), pid, fill=(56, 42, 30), font=f_sm)
    d.text((1310, 150), "二、衣架与霞帔", fill=(48, 34, 22), font=f_lbl)
    for idx, (lbl, im) in enumerate([("hanger_wood", hanger_img), ("xiapei", xiapei_img)]):
        x0 = 1310 + idx * 248
        y0 = 194
        d.rounded_rectangle((x0, y0, x0 + 220, y0 + 220), radius=8, fill=(248, 242, 228), outline=(168, 138, 96), width=2)
        crop = im.crop((140, 80, 628, 800)) if lbl == "xiapei" else im.crop((160, 70, 608, 300))
        crop.thumbnail((200, 180), Image.Resampling.LANCZOS)
        asheet.paste(crop, (x0 + (220 - crop.width) // 2, y0 + (188 - crop.height) // 2), crop)
        d.text((x0 + 54, y0 + 192), lbl, fill=(56, 42, 30), font=f_sm)

    d.text((54, 444), "三、明代冠帽（对齐衣架铜钩上方）", fill=(48, 34, 22), font=f_lbl)
    for idx, (hid, hname) in enumerate([("pingdingjin", "四方平定巾"), ("wushamao", "乌纱帽"), ("fengguan", "凤冠/翟冠")]):
        x0 = 54 + idx * 320
        y0 = 490
        d.rounded_rectangle((x0, y0, x0 + 292, y0 + 196), radius=8, fill=(248, 242, 228), outline=(168, 138, 96), width=2)
        crop = hw_imgs[hid].crop((220, 6, 548, 128))
        crop.thumbnail((260, 140), Image.Resampling.LANCZOS)
        asheet.paste(crop, (x0 + (292 - crop.width) // 2, y0 + (152 - crop.height) // 2), crop)
        d.text((x0 + 20, y0 + 160), f"{hname} ({hid})", fill=(56, 42, 30), font=f_sm)

    d.text((54, 718), "四、革带（对齐腰部 y=448 @ 1x）", fill=(48, 34, 22), font=f_lbl)
    belt_names = [
        ("su_dai", "素带"), ("yu_dai", "玉带"), ("huaxi_dai", "花犀带"), ("jinsahua_dai", "金钑花带"),
        ("sujin_dai", "素金带"), ("yinsahua_dai", "银钑花带"), ("suyin_dai", "素银带"), ("wujiao_dai", "乌角带"),
    ]
    for idx, (bid, bname) in enumerate(belt_names):
        col_i = idx % 4
        row_i = idx // 4
        x0 = 54 + col_i * 442
        y0 = 764 + row_i * 124
        d.rounded_rectangle((x0, y0, x0 + 416, y0 + 108), radius=8, fill=(248, 242, 228), outline=(168, 138, 96), width=2)
        crop = belt_imgs[bid].crop((230, 424, 538, 582))
        crop.thumbnail((370, 74), Image.Resampling.LANCZOS)
        asheet.paste(crop, (x0 + (416 - crop.width) // 2, y0 + 6), crop)
        d.text((x0 + 22, y0 + 78), f"{bname} ({bid})", fill=(56, 42, 30), font=f_sm)
    asheet.save(os.path.join(prev_dir, "patterns_headwear_belts_sheet.png"))

    # 5. 3 张订单样本渲染展示（order_samples_v1.json）
    orders_cfg = [
        (
            "order_01_practice_daopao.png",
            "ord_practice_daopao_01",
            "样本单 1 · 永乐练习单（试制士人道袍）",
            "松花绿 + 棉麻布 + 四方平定巾（不耗料/不计分）",
            "costume_daopao", "songhua", "xuan", "plain", "cotton_plain", None, "pingdingjin", "su_dai", None,
        ),
        (
            "order_02_official_5rank.png",
            "ord_official_first_01",
            "样本单 2 · 首张正式官单（五品文官服）",
            "菘蓝青 + 生丝袍料 + wen_02 + 乌纱帽（辅配五品银钑花带）",
            "costume_yuanling_bufu", "qing_liaolan", "su_bai", "cloud", "robe_silk", "wen_02", "wushamao", "yinsahua_dai", None,
        ),
        (
            "order_03_civil_nvzi.png",
            "ord_civil_nvzi_01",
            "样本单 3 · 女子常服民单（春日新服）",
            "藕荷长袄 + 松花马面裙 + 素绸 + 小缠枝莲（估价无驳回）",
            "costume_nvzi_changfu", "ouhe", "songhua", "small_lotus", "su_chou", None, None, None, None,
        ),
    ]
    ow, oh = 1860, 920
    osheet = L.make_xuan_backdrop(ow, oh, tex_dict)
    d = _card_frame(osheet, "《大明织造录》docs/order_samples_v1.json 三张样本单合成效果", "按真实订单 JSON 字段分层叠加 · 严格遵循 v1.1 §9/§10 规则与平铺衣架陈列", tex_dict)
    for idx, (fn, oid, title, desc, cid, mc, tc, pid, fid, bid, hid, bltid, xp) in enumerate(orders_cfg):
        fab = FABRIC_MAP[fid]
        ren = composite_garment(
            os.path.join(OUT_ROOT, "templates", cid),
            TEMPLATE_MAP[cid],
            main_hex=COLOR_MAP[mc]["hex"],
            trim_hex=COLOR_MAP[tc]["hex"],
            pattern_img=pat_imgs[pid],
            pattern_strength=0.40 if pid != "plain" else 0.12,
            weave_contrast=fab["weave_contrast"],
            silk_sheen=fab["silk_sheen"],
            gold_thread=fab["gold_thread"],
            badge_img=badge_imgs[bid] if bid else None,
            headwear_img=hw_imgs[hid] if hid else None,
            belt_img=belt_imgs[bltid] if bltid else None,
            xiapei_img=xp,
            hanger_img=hanger_img,
        )
        # 单张导出带暖宣底
        single_bg = L.make_xuan_backdrop(768, 960, tex_dict).convert("RGBA")
        single_bg.alpha_composite(ren)
        single_bg.convert("RGB").save(os.path.join(prev_dir, fn))

        x0 = 48 + idx * 598
        y0 = 158
        d.rounded_rectangle((x0, y0, x0 + 572, y0 + 724), radius=10, fill=(248, 242, 228), outline=(176, 148, 108), width=2)
        sm = ren.resize((464, 580), Image.Resampling.LANCZOS)
        osheet.paste(sm, (x0 + 54, y0 + 18), sm)
        d.text((x0 + 28, y0 + 612), title, fill=(40, 28, 18), font=f_lbl)
        d.text((x0 + 28, y0 + 652), f"订单ID: {oid}", fill=(104, 82, 58), font=f_sm)
        d.text((x0 + 28, y0 + 682), desc, fill=(78, 62, 46), font=f_sm)
    osheet.save(os.path.join(prev_dir, "sample_orders_showcase.png"))

    # 6. 礼制报错红框高亮对照图（error_highlight_demo.png，不含任何自动改错按钮）
    ew, eh = 1500, 860
    esheet = L.make_xuan_backdrop(ew, eh, tex_dict)
    d = _card_frame(esheet, "设计台报错部位标红反馈演示（无一键合规/代拟）", "对应订单样本 §4.1 五品文官服：误选茜绯袍色 + 武兽补时，Shader 与图层分别标红错误部位", tex_dict)
    ok_img = composite_garment(
        os.path.join(OUT_ROOT, "templates", "costume_yuanling_bufu"),
        TEMPLATE_MAP["costume_yuanling_bufu"],
        main_hex=COLOR_MAP["qing_liaolan"]["hex"],
        trim_hex=COLOR_MAP["su_bai"]["hex"],
        pattern_img=pat_imgs["cloud"],
        pattern_strength=0.38,
        silk_sheen=0.46,
        badge_img=badge_imgs["wen_02"],
        headwear_img=hw_imgs["wushamao"],
        belt_img=belt_imgs["yinsahua_dai"],
        hanger_img=hanger_img,
    )
    err_img = composite_garment(
        os.path.join(OUT_ROOT, "templates", "costume_yuanling_bufu"),
        TEMPLATE_MAP["costume_yuanling_bufu"],
        main_hex=COLOR_MAP["fei_qiancao"]["hex"],
        trim_hex=COLOR_MAP["su_bai"]["hex"],
        pattern_img=pat_imgs["cloud"],
        pattern_strength=0.38,
        silk_sheen=0.46,
        badge_img=badge_imgs["wu_01"],
        headwear_img=hw_imgs["wushamao"],
        belt_img=belt_imgs["yinsahua_dai"],
        hanger_img=hanger_img,
        error_main=0.90,
        error_badge=1.0,
    )
    for idx, (im, hdr, sub, col_hdr) in enumerate([
        (err_img, "驳回态（待玩家自改）", "提示：五品文官服青色，此为茜绯；文官配禽补，此为武兽补", (168, 42, 36)),
        (ok_img, "合格态（可落印排产）", "五品文官菘蓝青袍 + 文禽补 wen_02 + 乌纱帽（品质≥60）", (42, 108, 66)),
    ]):
        x0 = 66 + idx * 704
        y0 = 160
        d.rounded_rectangle((x0, y0, x0 + 664, y0 + 664), radius=10, fill=(248, 242, 228), outline=col_hdr, width=3)
        sm = im.resize((448, 560), Image.Resampling.LANCZOS)
        esheet.paste(sm, (x0 + 108, y0 + 16), sm)
        d.text((x0 + 36, y0 + 586), hdr, fill=col_hdr, font=f_lbl)
        d.text((x0 + 36, y0 + 624), sub, fill=(78, 62, 46), font=f_sm)
    esheet.save(os.path.join(prev_dir, "error_highlight_demo.png"))


def main():
    os.makedirs(OUT_ROOT, exist_ok=True)
    tex_dict = L.load_textures()
    print("[1/6] Generating hanger_wood & xiapei...")
    acc_dir = os.path.join(OUT_ROOT, "accessories")
    os.makedirs(acc_dir, exist_ok=True)
    hanger_img = L.build_hanger_wood(tex_dict)
    hanger_img.save(os.path.join(acc_dir, "hanger_wood.png"))
    L.build_xiapei(tex_dict, acc_dir)
    xiapei_img = Image.open(os.path.join(acc_dir, "xiapei.png")).convert("RGBA")

    print("[2/6] Generating 10 whole-square Ming badges (wen_01..06, wu_01..04)...")
    badge_specs = L.build_badges(tex_dict, os.path.join(OUT_ROOT, "badges"))
    badge_imgs = {s["id"]: Image.open(os.path.join(OUT_ROOT, s["file"])).convert("RGBA") for s in badge_specs}

    print("[3/6] Generating 5 seamless patterns...")
    pat_ids = L.build_patterns(tex_dict, os.path.join(OUT_ROOT, "patterns"))
    pat_imgs = {pid: Image.open(os.path.join(OUT_ROOT, "patterns", f"{pid}.png")).convert("RGBA") for pid in pat_ids}

    print("[4/6] Generating 3 headwear & 8 belts...")
    hw_ids = L.build_headwear(tex_dict, os.path.join(OUT_ROOT, "headwear"))
    hw_imgs = {hid: Image.open(os.path.join(OUT_ROOT, "headwear", f"{hid}.png")).convert("RGBA") for hid in hw_ids}
    belt_ids = L.build_belts(tex_dict, os.path.join(OUT_ROOT, "belts"))
    belt_imgs = {bid: Image.open(os.path.join(OUT_ROOT, "belts", f"{bid}.png")).convert("RGBA") for bid in belt_ids}

    print("[5/6] Generating 6 canonical garment templates (base_gray/mask_rgb/ink_lineart/sheen_ao/preview_default)...")
    builders = {
        "costume_yuanling_bufu": build_yuanling_bufu,
        "costume_daopao": build_daopao,
        "costume_yisao": build_yisao,
        "costume_zhanpao": build_zhanpao,
        "costume_nvzi_changfu": build_nvzi_changfu,
        "costume_nvzi_lifu": build_nvzi_lifu,
    }
    for meta in TEMPLATE_META:
        cid = meta["costume_id"]
        tdir = os.path.join(OUT_ROOT, "templates", cid)
        os.makedirs(tdir, exist_ok=True)
        base_img, mask_img, ink_img, sheen_img = builders[cid](tex_dict)
        base_img.save(os.path.join(tdir, "base_gray.png"))
        mask_img.save(os.path.join(tdir, "mask_rgb.png"))
        ink_img.save(os.path.join(tdir, "ink_lineart.png"))
        sheen_img.save(os.path.join(tdir, "sheen_ao.png"))
        fab = FABRIC_MAP[meta["default_fabric"]]
        prev = composite_garment(
            tdir, meta,
            main_hex=COLOR_MAP[meta["default_main"]]["hex"],
            trim_hex=COLOR_MAP[meta["default_trim"]]["hex"],
            pattern_img=pat_imgs[meta["default_pattern"]],
            pattern_strength=0.40 if meta["default_pattern"] != "plain" else 0.12,
            weave_contrast=fab["weave_contrast"],
            silk_sheen=fab["silk_sheen"],
            gold_thread=fab["gold_thread"],
            badge_img=badge_imgs[meta["default_badge"]] if meta["default_badge"] else None,
            headwear_img=hw_imgs[meta["default_headwear"]] if meta["default_headwear"] else None,
            belt_img=belt_imgs[meta["default_belt"]] if meta["default_belt"] else None,
            xiapei_img=xiapei_img if meta["has_xiapei"] else None,
            hanger_img=hanger_img,
        )
        prev.save(os.path.join(tdir, "preview_default.png"))
        print(f"  - {cid} saved.")

    print("[6/6] Writing manifest.json and preview contact sheets...")
    manifest = {
        "schema_version": "1.1",
        "generated_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "generator": "scripts/generate_costume_assets.py + scripts/costume_art_lib.py (local procedural PIL+numpy+scipy, 2x supersampled)",
        "canvas_size": [L.CANVAS_W, L.CANVAS_H],
        "shader_path": "res://Fuyue_Shaders/garment_dye.gdshader",
        "mask_contract": {
            "R": "主衣身 (main_color)",
            "G": "领缘/护领/下裙/膝襕 (trim_color)",
            "B": "暗花提花区 (pattern_tex, 可与 R/G 重叠)",
        },
        "sheen_ao_contract": {
            "R": "AO 阴影",
            "G": "丝绸光泽/褶峰高光",
            "B": "固定本色保护区（素白中衣领缘/立领/金属子母扣）",
        },
        "layer_order_bottom_to_top": [
            "accessories/hanger_wood.png",
            "templates/<costume_id> (garment_dye.gdshader)",
            "accessories/xiapei.png (only costume_nvzi_lifu)",
            "badges/<badge_id>.png (centered whole square)",
            "belts/<belt_id>.png",
            "headwear/<headwear_id>.png",
        ],
        "compliance": {
            "track": "赛题二《礼乐文明》",
            "no_tomb_raiding": True,
            "flat_lay_only_no_human_model": True,
            "strict_youren_collar": True,
            "no_qing_elements": True,
            "imperial_yellow_excluded": True,
            "five_clawed_dragon_excluded": True,
            "overstepping_gold_embroidery_excluded": True,
            "opendev_api_used": False,
        },
        "alias_map_to_garment_panel": {
            t["costume_id"]: t["legacy_aliases"] for t in TEMPLATE_META
        },
        "colors": POSITIVE_COLORS,
        "fabrics": FABRICS,
        "patterns": [{"id": pid, "file": f"patterns/{pid}.png", "tileable": True} for pid in pat_ids],
        "badges": badge_specs,
        "headwear": [{"id": hid, "file": f"headwear/{hid}.png"} for hid in hw_ids],
        "belts": [{"id": bid, "file": f"belts/{bid}.png"} for bid in belt_ids],
        "accessories": [
            {"id": "hanger_wood", "file": "accessories/hanger_wood.png"},
            {"id": "xiapei", "file": "accessories/xiapei.png"},
        ],
        "templates": TEMPLATE_META,
    }
    with open(os.path.join(OUT_ROOT, "manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=2)

    generate_previews(tex_dict, hanger_img, xiapei_img, badge_imgs, pat_imgs, hw_imgs, belt_imgs)
    print("ALL DONE =>", OUT_ROOT)


if __name__ == "__main__":
    main()
