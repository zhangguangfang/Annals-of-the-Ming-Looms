# -*- coding: utf-8 -*-
"""
《大明织造录》服饰分层美术公共库（本地程序化工笔管线）
- 画布规格：768x960（2x 超采样 1536x1920 绘制后 Lanczos 下采样）
- 纹理底噪：从仓库 assets/maps/silk.png、grain.png 与 assets/nature/textures/xuan_paper.png
  提取零均值纯灰度织纹与宣纸纤维（彻底剥离原图粉红通道偏色）。
- 垂直坐标对齐（2x 空间 1536x1920）：
  * 冠帽区：y = 22..185（位于衣架铜钩上方，无碰撞）
  * 铜钩区：y = 182..258
  * 木衣架横肩：顶 y = 258，肩端 x = CX +- 342, y = 392
  * 衣领区：y = 278..385
  * 腰带线：y = 895
  * 胸前补子中心：(CX, 575)，渲染尺寸 2x 约 252x252（1x 约 126x126）
  * 长袍下摆：y = 1790；战袍胖袄下摆：y = 1350
- 严格遵守明代礼制与防幻觉规则：
  * 所有交领严格为右衽（呈小写 y 形，观察者视角右上到左下压襟）。
  * 严禁清代元素（无马蹄袖、无立领盘扣、无大拉翅、无朝珠）。
  * 官补全部为整块无缝方形（非清代对开式），仅使用 wen_01..06 / wu_01..04 占位 ID。
"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter

REPO_ROOT = r"D:\黑客松新游戏开发"
CANVAS_W, CANVAS_H = 768, 960
SS = 2
SW, SH = CANVAS_W * SS, CANVAS_H * SS  # 1536 x 1920
CX = SW // 2  # 768
WAIST_Y = 895

FONT_KAI = r"C:\Windows\Fonts\simkai.ttf"
FONT_SANS = r"D:\MingZhizao_Hackathon\game_project\assets\fonts\NotoSansSC-VF.ttf"
FONT_SANS_FALLBACK = r"C:\Windows\Fonts\Noto Sans SC Medium (TrueType).otf"


def load_font(size: int, kai: bool = True) -> ImageFont.FreeTypeFont:
    candidates = [FONT_KAI, FONT_SANS_FALLBACK, FONT_SANS] if kai else [FONT_SANS_FALLBACK, FONT_SANS, FONT_KAI]
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except Exception:
                continue
    return ImageFont.load_default()


def _tile_to(arr: np.ndarray, h: int, w: int) -> np.ndarray:
    ah, aw = arr.shape[:2]
    ry = (h + ah - 1) // ah
    rx = (w + aw - 1) // aw
    return np.tile(arr, (ry, rx))[:h, :w]


def _highpass_norm(gray_f: np.ndarray, sigma: float = 10.0) -> np.ndarray:
    low = gaussian_filter(gray_f, sigma=sigma, mode="wrap")
    hp = gray_f - low
    std = float(np.std(hp))
    if std < 1e-5:
        return np.zeros_like(gray_f)
    return np.clip(hp / (2.5 * std), -1.0, 1.0)


def load_textures():
    """提取纯灰度高频丝绸经纬纹、棉麻颗粒、宣纸帘纹。"""
    silk_path = os.path.join(REPO_ROOT, "assets", "maps", "silk.png")
    grain_path = os.path.join(REPO_ROOT, "assets", "maps", "grain.png")
    xuan_path = os.path.join(REPO_ROOT, "assets", "nature", "textures", "xuan_paper.png")

    if os.path.exists(silk_path):
        s_arr = np.asarray(Image.open(silk_path).convert("RGB"), dtype=np.float32)
        s_lum = 0.55 * s_arr[..., 0] + 0.45 * s_arr[..., 2]
        silk_fine = _highpass_norm(s_lum, sigma=3.5)
        silk_soft = _highpass_norm(s_lum, sigma=18.0)
        silk_tex = np.clip(0.72 * silk_fine + 0.28 * silk_soft, -1.0, 1.0)
    else:
        yy, xx = np.mgrid[0:256, 0:256]
        silk_tex = 0.5 * np.sin((xx + yy) * 0.9) + 0.5 * np.sin((xx - yy) * 0.9)

    if os.path.exists(grain_path):
        g_arr = np.asarray(Image.open(grain_path).convert("L"), dtype=np.float32)
        grain_tex = _highpass_norm(g_arr, sigma=4.5)
    else:
        rng = np.random.default_rng(7)
        grain_tex = rng.normal(0, 0.3, (256, 256)).astype(np.float32)

    if os.path.exists(xuan_path):
        x_arr = np.asarray(Image.open(xuan_path).convert("RGB"), dtype=np.float32)
        x_g = x_arr[..., 1]
        x_fine = _highpass_norm(x_g, sigma=2.2)
        x_cloud = _highpass_norm(x_g, sigma=26.0)
        xuan_tex = np.clip(0.45 * x_fine + 0.55 * x_cloud, -1.0, 1.0)
    else:
        xuan_tex = grain_tex

    return {"silk": silk_tex, "grain": grain_tex, "xuan": xuan_tex}


def make_xuan_backdrop(w: int, h: int, tex_dict: dict, warm_tone=(241, 233, 214)) -> Image.Image:
    """生成温润古籍宣纸底图，用于预览展示与图录图版。"""
    x_tile = _tile_to(tex_dict["xuan"], h, w)
    g_tile = _tile_to(tex_dict["grain"], h, w)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx / max(w - 1, 1)) * 2.0 - 1.0
    ny = (yy / max(h - 1, 1)) * 2.0 - 1.0
    vig = 1.0 - 0.11 * np.clip(nx * nx * 0.7 + ny * ny * 0.7, 0.0, 1.4)
    laid = 0.008 * np.sin(yy * 0.42)
    mod = vig + x_tile * 0.030 + g_tile * 0.014 + laid
    rgb = np.zeros((h, w, 3), dtype=np.float32)
    for c in range(3):
        rgb[..., c] = np.clip(warm_tone[c] * mod, 0, 255)
    return Image.fromarray(rgb.astype(np.uint8), "RGB")


def catmull_rom(pts, samples_per_seg=18, closed=False):
    pts = [tuple(p) for p in pts]
    n = len(pts)
    if n < 2:
        return pts
    ext = ([pts[-1]] + pts + [pts[0], pts[1]]) if closed else ([pts[0]] + pts + [pts[-1]])
    out = []
    segs = n if closed else n - 1
    for i in range(segs):
        p0, p1, p2, p3 = ext[i], ext[i + 1], ext[i + 2], ext[i + 3]
        for s in range(samples_per_seg):
            t = s / float(samples_per_seg)
            t2, t3 = t * t, t * t * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            out.append((x, y))
    if not closed:
        out.append(pts[-1])
    return out


def cubic_bezier(p0, p1, p2, p3, steps=28):
    out = []
    for i in range(steps + 1):
        t = i / float(steps)
        mt = 1.0 - t
        x = mt**3 * p0[0] + 3 * mt**2 * t * p1[0] + 3 * mt * t**2 * p2[0] + t**3 * p3[0]
        y = mt**3 * p0[1] + 3 * mt**2 * t * p1[1] + 3 * mt * t**2 * p2[1] + t**3 * p3[1]
        out.append((x, y))
    return out


def draw_ink_stroke(draw: ImageDraw.ImageDraw, pts, width: int = 5, color=(38, 30, 23, 240)):
    if len(pts) < 2:
        return
    draw.line(pts, fill=color, width=width, joint="curve")
    r = max(1, width // 2)
    for ep in (pts[0], pts[-1]):
        draw.ellipse((ep[0] - r, ep[1] - r, ep[0] + r, ep[1] + r), fill=color)


def fill_and_ink(draw: ImageDraw.ImageDraw, pts, fill, ink=(36, 26, 20, 255), width: int = 4):
    draw.polygon(pts, fill=fill)
    if len(pts) >= 2:
        draw_ink_stroke(draw, list(pts) + [pts[0]], width=width, color=ink)


def draw_tapered_stroke(draw: ImageDraw.ImageDraw, pts, w_start: float, w_mid: float, w_end: float, color=(42, 34, 27, 205)):
    n = len(pts)
    if n < 2:
        return
    for i in range(n - 1):
        t = (i + 0.5) / max(n - 1, 1)
        if t < 0.5:
            w = w_start + (w_mid - w_start) * math.sin(t * math.pi)
        else:
            w = w_mid + (w_end - w_mid) * (1.0 - math.cos((t - 0.5) * math.pi))
        ri = max(1, int(round(w)))
        draw.line([pts[i], pts[i + 1]], fill=color, width=ri)
        if i % 3 == 0:
            r = w * 0.5
            draw.ellipse((pts[i][0] - r, pts[i][1] - r, pts[i][0] + r, pts[i][1] + r), fill=color)


def draw_fold_ridge(field_hi: np.ndarray, field_lo: np.ndarray, pts, sigma=11.0, amp=16.0):
    h, w = field_hi.shape
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).line(pts, fill=255, width=max(2, int(sigma * 0.5)), joint="curve")
    arr = np.asarray(mask, dtype=np.float32) / 255.0
    ridge = gaussian_filter(arr, sigma=sigma)
    shifted = gaussian_filter(np.roll(arr, int(sigma * 0.85), axis=1), sigma=sigma * 1.25)
    field_hi += ridge * amp
    field_lo += shifted * amp * 1.15


def downsample_rgba(img: Image.Image) -> Image.Image:
    return img.resize((CANVAS_W, CANVAS_H), Image.Resampling.LANCZOS)


def downsample_rgb(img: Image.Image) -> Image.Image:
    return img.resize((CANVAS_W, CANVAS_H), Image.Resampling.LANCZOS)


def build_hanger_wood(tex_dict: dict) -> Image.Image:
    """明式黄花梨素木衣架（顶钩 y=182..258，横肩 y=258..392）。"""
    img = Image.new("RGBA", (SW, SH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # 铜质挂钩
    hook_pts = cubic_bezier((CX, 248), (CX, 208), (CX - 6, 186), (CX + 20, 178), 18)
    hook_pts += cubic_bezier((CX + 20, 178), (CX + 46, 170), (CX + 48, 202), (CX + 30, 214), 16)
    hook_pts += cubic_bezier((CX + 30, 214), (CX + 14, 224), (CX + 6, 236), (CX + 2, 256), 12)
    draw_ink_stroke(d, hook_pts, width=12, color=(86, 65, 34, 255))
    draw_ink_stroke(d, [(p[0] - 2, p[1] - 1) for p in hook_pts], width=7, color=(166, 132, 72, 255))
    draw_ink_stroke(d, [(p[0] - 2, p[1] - 2) for p in hook_pts[:26]], width=3, color=(228, 202, 136, 230))
    d.rounded_rectangle((CX - 18, 244, CX + 18, 274), radius=7, fill=(116, 86, 42, 255), outline=(66, 46, 22, 255), width=3)
    d.rectangle((CX - 10, 250, CX - 3, 268), fill=(204, 170, 102, 190))

    # 微弧木肩横梁
    top_curve = cubic_bezier((CX - 344, 396), (CX - 220, 306), (CX - 110, 262), (CX, 260), 30)
    top_curve += cubic_bezier((CX, 260), (CX + 110, 262), (CX + 220, 306), (CX + 344, 396), 30)
    bot_curve = cubic_bezier((CX + 344, 396), (CX + 356, 416), (CX + 334, 434), (CX + 310, 424), 14)
    bot_curve += cubic_bezier((CX + 310, 424), (CX + 190, 358), (CX + 96, 324), (CX, 320), 26)
    bot_curve += cubic_bezier((CX, 320), (CX - 96, 324), (CX - 190, 358), (CX - 310, 424), 26)
    bot_curve += cubic_bezier((CX - 310, 424), (CX - 334, 434), (CX - 356, 416), (CX - 344, 396), 14)
    beam_poly = top_curve + bot_curve

    # 下横杆
    d.rounded_rectangle((CX - 270, 388, CX + 270, 408), radius=9, fill=(92, 56, 34, 240), outline=(52, 30, 18, 255), width=3)

    beam_mask = Image.new("L", (SW, SH), 0)
    ImageDraw.Draw(beam_mask).polygon(beam_poly, fill=255)
    mb = np.asarray(beam_mask, dtype=np.float32) / 255.0
    yy, xx = np.mgrid[0:SH, 0:SW].astype(np.float32)
    wood_grain = np.sin((yy * 0.24 + np.sin(xx * 0.015) * 4.0)) * 0.5 + 0.5
    wood_fine = _tile_to(tex_dict["grain"], SH, SW)
    shade = np.clip(1.08 - (yy - 260) / 230.0 * 0.34, 0.68, 1.12)
    r = np.clip((118 + wood_grain * 24 + wood_fine * 12) * shade, 0, 255)
    g = np.clip((74 + wood_grain * 15 + wood_fine * 8) * shade, 0, 255)
    b = np.clip((45 + wood_grain * 10 + wood_fine * 6) * shade, 0, 255)
    wood_layer = Image.fromarray(np.stack([r, g, b, mb * 255.0], axis=-1).astype(np.uint8), "RGBA")

    shadow = beam_mask.filter(ImageFilter.GaussianBlur(10))
    sh_np = np.zeros((SH, SW, 4), dtype=np.uint8)
    sh_np[..., 0:3] = (50, 38, 28)
    sh_np[..., 3] = np.clip(np.asarray(shadow, dtype=np.float32) * 0.22, 0, 255).astype(np.uint8)
    img = Image.alpha_composite(Image.fromarray(sh_np, "RGBA"), img)
    img = Image.alpha_composite(img, wood_layer)
    d2 = ImageDraw.Draw(img)
    draw_ink_stroke(d2, top_curve, width=4, color=(208, 166, 120, 160))
    draw_ink_stroke(d2, beam_poly + [beam_poly[0]], width=4, color=(46, 28, 18, 245))
    for sgn in (-1, 1):
        d2.ellipse((CX + sgn * 320 - 5, 404 - 5, CX + sgn * 320 + 5, 404 + 5), fill=(184, 146, 80, 235), outline=(66, 46, 22, 240), width=2)
    return downsample_rgba(img)


def _draw_cloud_curl(d: ImageDraw.ImageDraw, cx, cy, s, fill, outline, width=3):
    d.ellipse((cx - s * 1.1, cy - s * 0.7, cx + s * 1.1, cy + s * 0.75), fill=fill, outline=outline, width=width)
    d.ellipse((cx - s * 1.7, cy - s * 0.1, cx - s * 0.45, cy + s * 0.9), fill=fill, outline=outline, width=width)
    d.ellipse((cx + s * 0.45, cy - s * 0.1, cx + s * 1.7, cy + s * 0.9), fill=fill, outline=outline, width=width)
    d.ellipse((cx - s * 0.95, cy - s * 0.45, cx + s * 0.95, cy + s * 0.65), fill=fill)
    d.arc((cx - s * 0.75, cy - s * 0.35, cx + s * 0.25, cy + s * 0.55), 140, 350, fill=outline, width=max(1, width - 1))


def _draw_badge_frame(size, bg_rgb, border_rgb, gold_rgb, tex_dict):
    arr = np.zeros((size, size, 4), dtype=np.uint8)
    s_tex = _tile_to(tex_dict["silk"], size, size)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    sheen = 1.0 + 0.08 * np.sin((xx + yy) * 0.018) + s_tex * 0.085
    for c in range(3):
        arr[..., c] = np.clip(bg_rgb[c] * sheen, 0, 255).astype(np.uint8)
    arr[..., 3] = 255
    img = Image.fromarray(arr, "RGBA")
    d = ImageDraw.Draw(img)

    pad = int(size * 0.03)
    d.rectangle((0, 0, size - 1, size - 1), outline=(38, 28, 18, 255), width=4)
    d.rectangle((pad, pad, size - pad, size - pad), outline=gold_rgb, width=14)
    p2 = int(size * 0.075)
    d.rectangle((p2, p2, size - p2, size - p2), outline=border_rgb, width=6)
    for pos in range(p2 + 8, size - p2 - 8, 28):
        d.line([(pos, p2 - 11), (pos + 14, p2 - 11)], fill=(96, 70, 28, 230), width=3)
        d.line([(pos, size - p2 + 11), (pos + 14, size - p2 + 11)], fill=(96, 70, 28, 230), width=3)
        d.line([(p2 - 11, pos), (p2 - 11, pos + 14)], fill=(96, 70, 28, 230), width=3)
        d.line([(size - p2 + 11, pos), (size - p2 + 11, pos + 14)], fill=(96, 70, 28, 230), width=3)
    p3 = int(size * 0.095)
    d.rectangle((p3, p3, size - p3, size - p3), outline=gold_rgb, width=4)

    wave_y = int(size * 0.80)
    wave_cols = [(border_rgb[0], border_rgb[1], border_rgb[2], 235), (gold_rgb[0], gold_rgb[1], gold_rgb[2], 220), (235, 224, 198, 210)]
    for row in range(3):
        yy0 = wave_y + row * 16
        wc = wave_cols[row % 3]
        for wx in range(p3, size - p3 + 32, 46):
            d.pieslice((wx - 28, yy0 - 12, wx + 28, yy0 + 44), 180, 360, fill=wc, outline=(42, 32, 22, 200), width=2)
    rock_pts = [(size * 0.42, size - p3), (size * 0.45, size * 0.72), (size * 0.50, size * 0.67), (size * 0.56, size * 0.73), (size * 0.59, size - p3)]
    fill_and_ink(d, rock_pts, (gold_rgb[0] - 25, gold_rgb[1] - 28, max(0, gold_rgb[2] - 22), 255), (44, 34, 24, 230), 3)
    return img, d


def _draw_bird_variant(d: ImageDraw.ImageDraw, size: int, idx: int, gold, ivory, accent, ink):
    c = size * 0.5
    if idx == 1:  # 展翅仰首·长颈水禽
        _draw_cloud_curl(d, size * 0.28, size * 0.25, 24, ivory, ink, 3)
        _draw_cloud_curl(d, size * 0.73, size * 0.28, 22, ivory, ink, 3)
        _draw_cloud_curl(d, size * 0.24, size * 0.64, 19, ivory, ink, 3)
        lw = catmull_rom([(c - 18, c + 12), (c - 108, c - 36), (c - 152, c - 122), (c - 72, c - 82), (c - 22, c - 26)], 10, True)
        rw = catmull_rom([(c + 18, c + 12), (c + 108, c - 30), (c + 152, c - 118), (c + 78, c - 78), (c + 24, c - 24)], 10, True)
        fill_and_ink(d, lw, ivory, ink, 4)
        fill_and_ink(d, rw, ivory, ink, 4)
        for k in range(4):
            d.line([(c - 30 - k * 24, c - 10 - k * 14), (c - 100 - k * 16, c - 94 + k * 8)], fill=ink, width=4)
            d.line([(c + 30 + k * 24, c - 10 - k * 14), (c + 100 + k * 16, c - 94 + k * 8)], fill=ink, width=4)
        d.ellipse((c - 56, c - 10, c + 56, c + 58), fill=ivory, outline=ink, width=4)
        fill_and_ink(d, [(c - 22, c + 46), (c, c + 104), (c + 24, c + 46)], (42, 42, 46, 255), ink, 3)
        draw_ink_stroke(d, [(c - 14, c + 52), (c - 28, c + 120)], 7, ink)
        draw_ink_stroke(d, [(c + 14, c + 52), (c + 30, c + 116)], 7, ink)
        neck = cubic_bezier((c + 12, c - 4), (c + 30, c - 52), (c - 16, c - 116), (c + 4, c - 142), 20)
        draw_ink_stroke(d, neck, 24, ink)
        draw_ink_stroke(d, neck, 17, ivory)
        d.ellipse((c - 18, c - 158, c + 24, c - 122), fill=ivory, outline=ink, width=4)
        d.ellipse((c - 8, c - 158, c + 10, c - 144), fill=accent)
        fill_and_ink(d, [(c - 16, c - 142), (c - 64, c - 134), (c - 14, c - 128)], gold, ink, 3)
    elif idx == 2:  # 栖岩回首·锦尾长羽禽
        _draw_cloud_curl(d, size * 0.27, size * 0.26, 22, gold, ink, 3)
        _draw_cloud_curl(d, size * 0.72, size * 0.24, 24, ivory, ink, 3)
        for k in range(4):
            tail = cubic_bezier((c + 20, c + 14), (c + 78 + k * 14, c + 40), (c + 106 + k * 10, c + 104 - k * 8), (c + 92 - k * 24, c + 162 - k * 18), 16)
            draw_ink_stroke(d, tail, 20 - k * 2, ink)
            draw_ink_stroke(d, tail, 13 - k * 2, accent if k % 2 == 0 else gold)
        body = catmull_rom([(c - 68, c + 10), (c - 22, c - 42), (c + 52, c - 12), (c + 56, c + 42), (c - 20, c + 56)], 10, True)
        fill_and_ink(d, body, accent, ink, 4)
        wing = catmull_rom([(c - 24, c - 8), (c + 34, c - 26), (c + 64, c + 18), (c + 8, c + 36)], 10, True)
        fill_and_ink(d, wing, gold, ink, 4)
        for k in range(4):
            d.line([(c - 10 + k * 14, c + 4), (c + 28 + k * 8, c + 24)], fill=ink, width=3)
        fill_and_ink(d, [(c - 62, c - 46), (c - 38, c - 12), (c - 66, c + 10)], gold, ink, 3)
        d.ellipse((c - 90, c - 92, c - 36, c - 40), fill=gold, outline=ink, width=4)
        draw_ink_stroke(d, [(c - 68, c - 90), (c - 22, c - 116)], 8, accent)
        draw_ink_stroke(d, [(c - 68, c - 84), (c - 18, c - 96)], 6, gold)
        fill_and_ink(d, [(c - 88, c - 68), (c - 122, c - 56), (c - 86, c - 54)], ivory, ink, 3)
        draw_ink_stroke(d, [(c - 14, c + 50), (c - 22, c + 118)], 8, gold)
        draw_ink_stroke(d, [(c + 12, c + 50), (c + 20, c + 118)], 8, gold)
    elif idx == 3:  # 开屏立姿·翠羽扇尾禽
        _draw_cloud_curl(d, size * 0.24, size * 0.23, 20, ivory, ink, 3)
        _draw_cloud_curl(d, size * 0.78, size * 0.22, 20, ivory, ink, 3)
        for k in range(9):
            a = math.radians(-165 + k * 18.7)
            tx = c + math.cos(a) * 144
            ty = c + 12 + math.sin(a) * 138
            draw_ink_stroke(d, [(c, c + 16), (tx, ty)], 18, gold if k % 2 == 0 else accent)
            d.ellipse((tx - 16, ty - 16, tx + 16, ty + 16), fill=(62, 138, 128, 255), outline=ink, width=3)
            d.ellipse((tx - 7, ty - 7, tx + 7, ty + 7), fill=gold, outline=ink, width=2)
        d.ellipse((c - 48, c - 10, c + 48, c + 64), fill=(52, 108, 114, 255), outline=ink, width=4)
        neck = cubic_bezier((c, c - 8), (c - 18, c - 64), (c + 10, c - 104), (c - 4, c - 128), 16)
        draw_ink_stroke(d, neck, 24, ink)
        draw_ink_stroke(d, neck, 17, (52, 108, 114, 255))
        d.ellipse((c - 24, c - 146, c + 18, c - 110), fill=(52, 108, 114, 255), outline=ink, width=4)
        fill_and_ink(d, [(c - 22, c - 128), (c - 54, c - 120), (c - 20, c - 116)], gold, ink, 3)
        for dx in (-14, 0, 14):
            draw_ink_stroke(d, [(c + dx * 0.3, c - 144), (c + dx, c - 170)], 3, gold)
            d.ellipse((c + dx - 4, c - 176, c + dx + 4, c - 168), fill=gold)
        draw_ink_stroke(d, [(c - 12, c + 60), (c - 18, c + 118)], 8, gold)
        draw_ink_stroke(d, [(c + 12, c + 60), (c + 18, c + 118)], 8, gold)
    elif idx == 4:  # 斜掠云间·凌空归雁形
        _draw_cloud_curl(d, size * 0.25, size * 0.28, 22, ivory, ink, 3)
        _draw_cloud_curl(d, size * 0.72, size * 0.62, 22, ivory, ink, 3)
        w1 = catmull_rom([(c - 24, c + 8), (c - 118, c - 72), (c - 146, c - 134), (c - 42, c - 68), (c + 8, c - 12)], 10, True)
        w2 = catmull_rom([(c + 14, c + 16), (c + 112, c - 26), (c + 150, c - 86), (c + 58, c - 44), (c + 22, c + 6)], 10, True)
        fill_and_ink(d, w1, ivory, ink, 4)
        fill_and_ink(d, w2, ivory, ink, 4)
        body = catmull_rom([(c - 70, c - 16), (c - 2, c - 18), (c + 64, c + 36), (c + 26, c + 64), (c - 42, c + 30)], 10, True)
        fill_and_ink(d, body, gold, ink, 4)
        fill_and_ink(d, [(c - 58, c - 8), (c - 124, c - 34), (c - 114, c - 50), (c - 42, c - 22)], ivory, ink, 4)
        d.ellipse((c - 144, c - 58, c - 106, c - 26), fill=ivory, outline=ink, width=4)
        fill_and_ink(d, [(c - 140, c - 44), (c - 172, c - 36), (c - 138, c - 30)], accent, ink, 3)
        fill_and_ink(d, [(c + 52, c + 36), (c + 116, c + 78), (c + 88, c + 92), (c + 34, c + 56)], (60, 56, 52, 255), ink, 3)
    elif idx == 5:  # 孤石立姿·银羽长尾禽
        _draw_cloud_curl(d, size * 0.25, size * 0.24, 20, gold, ink, 3)
        _draw_cloud_curl(d, size * 0.74, size * 0.25, 22, ivory, ink, 3)
        t1 = cubic_bezier((c + 16, c + 12), (c + 96, c + 24), (c + 132, c + 88), (c + 78, c + 148), 18)
        t2 = cubic_bezier((c + 12, c + 26), (c + 76, c + 52), (c + 94, c + 110), (c + 42, c + 162), 18)
        draw_ink_stroke(d, t1, 24, ink)
        draw_ink_stroke(d, t1, 17, ivory)
        draw_ink_stroke(d, t2, 20, ink)
        draw_ink_stroke(d, t2, 13, ivory)
        d.ellipse((c - 64, c - 22, c + 44, c + 56), fill=ivory, outline=ink, width=4)
        for k in range(5):
            d.arc((c - 42 + k * 14, c - 8, c - 6 + k * 14, c + 36), 60, 250, fill=ink, width=3)
        neck = cubic_bezier((c - 38, c - 8), (c - 64, c - 46), (c - 48, c - 98), (c - 66, c - 118), 16)
        draw_ink_stroke(d, neck, 28, ink)
        draw_ink_stroke(d, neck, 21, ivory)
        d.ellipse((c - 92, c - 134, c - 44, c - 94), fill=ivory, outline=ink, width=4)
        d.ellipse((c - 80, c - 126, c - 56, c - 108), fill=accent)
        fill_and_ink(d, [(c - 90, c - 118), (c - 124, c - 108), (c - 88, c - 104)], gold, ink, 3)
        draw_ink_stroke(d, [(c - 18, c + 52), (c - 22, c + 116)], 8, accent)
        draw_ink_stroke(d, [(c + 8, c + 52), (c + 16, c + 116)], 8, accent)
    else:  # idx == 6 涉水莲鹭·纤足静立禽
        _draw_cloud_curl(d, size * 0.72, size * 0.24, 22, ivory, ink, 3)
        d.ellipse((size * 0.16, size * 0.68, size * 0.36, size * 0.80), fill=(72, 128, 92, 240), outline=ink, width=3)
        draw_ink_stroke(d, [(size * 0.26, size * 0.74), (size * 0.22, size * 0.90)], 5, (56, 98, 66, 255))
        d.ellipse((size * 0.64, size * 0.68, size * 0.84, size * 0.80), fill=(72, 128, 92, 240), outline=ink, width=3)
        d.ellipse((c - 50, c - 8, c + 52, c + 52), fill=ivory, outline=ink, width=4)
        d.arc((c - 34, c + 2, c + 44, c + 44), 10, 175, fill=ink, width=4)
        neck = cubic_bezier((c - 24, c - 4), (c - 56, c - 36), (c + 24, c - 98), (c - 18, c - 134), 20)
        draw_ink_stroke(d, neck, 22, ink)
        draw_ink_stroke(d, neck, 15, ivory)
        d.ellipse((c - 42, c - 150, c + 6, c - 116), fill=ivory, outline=ink, width=4)
        draw_ink_stroke(d, [(c - 4, c - 144), (c + 42, c - 160)], 6, ivory)
        fill_and_ink(d, [(c - 40, c - 136), (c - 86, c - 124), (c - 38, c - 124)], gold, ink, 3)
        draw_ink_stroke(d, [(c + 4, c + 48), (c + 6, c + 126)], 6, ink)
        draw_ink_stroke(d, [(c - 18, c + 48), (c - 44, c + 84), (c - 22, c + 104)], 6, ink)


def _draw_beast_variant(d: ImageDraw.ImageDraw, size: int, idx: int, gold, ivory, accent, ink):
    """明代绣补风格武兽剪影（昂首挺胸、云纹卷鬣、利爪屈势，避免幼态圆眼直柱腿）。"""
    c = size * 0.5
    gold_dk = (146, 110, 48, 255)
    if idx == 1:  # 卷鬃瑞狮（昂首戏球·卷云鬃）
        _draw_cloud_curl(d, size * 0.24, size * 0.23, 22, gold, ink, 3)
        _draw_cloud_curl(d, size * 0.76, size * 0.25, 22, ivory, ink, 3)
        # 绣球与飘带
        ribbon = cubic_bezier((c - 122, c + 36), (c - 156, c + 12), (c - 166, c - 44), (c - 134, c - 64), 14)
        draw_ink_stroke(d, ribbon, 8, accent)
        d.ellipse((c - 146, c + 30, c - 100, c + 76), fill=accent, outline=ink, width=4)
        d.arc((c - 146, c + 30, c - 100, c + 76), 20, 170, fill=gold, width=4)
        d.line([(c - 123, c + 30), (c - 123, c + 76)], fill=gold, width=4)
        # 火焰卷尾
        tail = cubic_bezier((c + 72, c + 4), (c + 136, c - 14), (c + 144, c - 98), (c + 86, c - 134), 20)
        draw_ink_stroke(d, tail, 26, ink)
        draw_ink_stroke(d, tail, 17, gold)
        tail_tuft = catmull_rom([(c + 88, c - 134), (c + 114, c - 158), (c + 96, c - 114), (c + 64, c - 124)], 8, True)
        fill_and_ink(d, tail_tuft, accent, ink, 3)
        # 后肢（后踏弓步）
        hind_l = catmull_rom([(c + 34, c + 14), (c + 76, c + 28), (c + 92, c + 68), (c + 72, c + 116), (c + 50, c + 112), (c + 56, c + 72), (c + 26, c + 46)], 10, True)
        fill_and_ink(d, hind_l, gold_dk, ink, 4)
        hind_r = catmull_rom([(c + 46, c + 22), (c + 98, c + 46), (c + 114, c + 108), (c + 92, c + 122), (c + 78, c + 112), (c + 74, c + 66), (c + 36, c + 44)], 10, True)
        fill_and_ink(d, hind_r, gold, ink, 4)
        # 矫健弓身
        body = catmull_rom([(c - 64, c - 26), (c + 6, c - 22), (c + 74, c - 4), (c + 76, c + 42), (c + 18, c + 44), (c - 34, c + 56), (c - 78, c + 24)], 10, True)
        fill_and_ink(d, body, gold, ink, 4)
        d.arc((c - 22, c + 8, c + 56, c + 46), 190, 350, fill=gold_dk, width=4)
        # 前肢（左前举拍球，右前支撑）
        fore_back = catmull_rom([(c - 34, c + 28), (c - 48, c + 78), (c - 74, c + 116), (c - 52, c + 124), (c - 22, c + 92), (c - 10, c + 40)], 10, True)
        fill_and_ink(d, fore_back, gold_dk, ink, 4)
        fore_front = catmull_rom([(c - 56, c + 16), (c - 88, c + 42), (c - 104, c + 64), (c - 86, c + 76), (c - 56, c + 56), (c - 34, c + 38)], 10, True)
        fill_and_ink(d, fore_front, gold, ink, 4)
        for px, py in [(-102, 64), (-70, 118), (62, 114), (96, 118)]:
            d.ellipse((c + px - 10, c + py - 6, c + px + 10, c + py + 7), fill=ivory, outline=ink, width=2)
        # 卷云狮鬃（多层焰弧）
        mane = catmull_rom([(c - 118, c - 56), (c - 104, c - 108), (c - 52, c - 124), (c - 6, c - 102), (c + 10, c - 50), (c - 14, c + 8), (c - 62, c + 22), (c - 104, c - 2)], 10, True)
        fill_and_ink(d, mane, accent, ink, 4)
        for k in range(10):
            a = math.radians(k * 36)
            mx = c - 54 + math.cos(a) * 44
            my = c - 48 + math.sin(a) * 44
            d.arc((mx - 16, my - 16, mx + 16, my + 16), k * 36, k * 36 + 210, fill=gold if k % 2 == 0 else ivory, width=5)
        # 狮面（威严剑眉、方吻、朱舌）
        face = catmull_rom([(c - 90, c - 68), (c - 70, c - 92), (c - 30, c - 86), (c - 18, c - 48), (c - 44, c - 24), (c - 86, c - 36)], 10, True)
        fill_and_ink(d, face, gold, ink, 4)
        d.polygon([(c - 78, c - 70), (c - 58, c - 62), (c - 72, c - 56)], fill=ivory, outline=ink)
        d.polygon([(c - 34, c - 72), (c - 52, c - 62), (c - 38, c - 56)], fill=ivory, outline=ink)
        d.ellipse((c - 72, c - 64, c - 64, c - 57), fill=ink)
        d.ellipse((c - 46, c - 64, c - 38, c - 57), fill=ink)
        d.polygon([(c - 78, c - 44), (c - 44, c - 46), (c - 52, c - 34), (c - 72, c - 34)], fill=accent, outline=ink)
        draw_ink_stroke(d, [(c - 86, c - 78), (c - 58, c - 66)], 5, ink)
        draw_ink_stroke(d, [(c - 26, c - 78), (c - 50, c - 66)], 5, ink)
    elif idx == 2:  # 奔跃斑虎（猛扑腾云·蓄势长尾）
        _draw_cloud_curl(d, size * 0.23, size * 0.25, 22, ivory, ink, 3)
        _draw_cloud_curl(d, size * 0.77, size * 0.23, 22, gold, ink, 3)
        # S 形长尾带虎斑
        tail = cubic_bezier((c + 78, c + 12), (c + 148, c - 4), (c + 122, c - 98), (c + 148, c - 134), 20)
        draw_ink_stroke(d, tail, 20, ink)
        draw_ink_stroke(d, tail, 13, gold)
        for t_i in (4, 8, 12, 16):
            tx, ty = tail[t_i]
            d.ellipse((tx - 6, ty - 5, tx + 6, ty + 5), fill=ink)
        # 蓄势后肢
        hind = catmull_rom([(c + 34, c + 8), (c + 78, c + 10), (c + 106, c + 56), (c + 116, c + 112), (c + 92, c + 122), (c + 74, c + 72), (c + 36, c + 44)], 10, True)
        fill_and_ink(d, hind, gold_dk, ink, 4)
        hind_f = catmull_rom([(c + 18, c + 14), (c + 64, c + 26), (c + 80, c + 84), (c + 62, c + 122), (c + 38, c + 118), (c + 46, c + 72), (c + 16, c + 42)], 10, True)
        fill_and_ink(d, hind_f, gold, ink, 4)
        # 虎躯（流线伏跃）
        body = catmull_rom([(c - 72, c - 26), (c - 12, c - 36), (c + 76, c - 6), (c + 76, c + 42), (c + 12, c + 36), (c - 54, c + 48), (c - 84, c + 18)], 10, True)
        fill_and_ink(d, body, gold, ink, 4)
        # 腹底象牙白毛
        belly = catmull_rom([(c - 50, c + 26), (c + 10, c + 22), (c + 58, c + 32), (c + 36, c + 44), (c - 22, c + 42)], 8, True)
        d.polygon(belly, fill=ivory)
        # 虎斑纹
        for sx, dx in [(-44, -6), (-18, -10), (10, -8), (36, -6), (58, -4)]:
            draw_ink_stroke(d, [(c + sx, c - 28), (c + sx + dx, c - 2), (c + sx + dx * 0.4, c + 18)], 6, ink)
        # 健硕前肢
        fore_b = catmull_rom([(c - 34, c + 22), (c - 78, c + 56), (c - 104, c + 112), (c - 80, c + 120), (c - 52, c + 78), (c - 16, c + 42)], 10, True)
        fill_and_ink(d, fore_b, gold_dk, ink, 4)
        fore_f = catmull_rom([(c - 52, c + 8), (c - 102, c + 38), (c - 126, c + 88), (c - 104, c + 100), (c - 76, c + 62), (c - 34, c + 34)], 10, True)
        fill_and_ink(d, fore_f, gold, ink, 4)
        # 猛虎首（侧昂怒啸）
        head = catmull_rom([(c - 118, c - 52), (c - 92, c - 86), (c - 42, c - 84), (c - 28, c - 46), (c - 48, c - 12), (c - 98, c - 14)], 10, True)
        fill_and_ink(d, head, gold, ink, 4)
        fill_and_ink(d, [(c - 102, c - 78), (c - 94, c - 100), (c - 76, c - 82)], gold_dk, ink, 3)
        fill_and_ink(d, [(c - 64, c - 82), (c - 50, c - 102), (c - 42, c - 78)], gold_dk, ink, 3)
        # 王字额纹与厉眼
        for wy in (-68, -60, -52):
            draw_ink_stroke(d, [(c - 84, c + wy), (c - 58, c + wy)], 4, ink)
        draw_ink_stroke(d, [(c - 71, c - 70), (c - 71, c - 50)], 4, ink)
        d.polygon([(c - 102, c - 46), (c - 82, c - 42), (c - 94, c - 36)], fill=ivory, outline=ink)
        d.ellipse((c - 96, c - 45, c - 88, c - 38), fill=ink)
        d.polygon([(c - 118, c - 30), (c - 92, c - 30), (c - 98, c - 18), (c - 114, c - 20)], fill=accent, outline=ink)
        draw_ink_stroke(d, [(c - 106, c - 48), (c - 78, c - 42)], 4, ink)
        # 须髯
        for dy in (-6, 4):
            draw_ink_stroke(d, [(c - 116, c - 26 + dy), (c - 142, c - 24 + dy * 1.6)], 2, ivory)
    elif idx == 3:  # 厚肩雄健熊罴形（回首咆哮·阔胸厚爪）
        _draw_cloud_curl(d, size * 0.25, size * 0.24, 22, gold, ink, 3)
        _draw_cloud_curl(d, size * 0.76, size * 0.26, 22, ivory, ink, 3)
        br_mid = (132, 92, 54, 255)
        br_dk = (92, 62, 36, 255)
        br_hi = (168, 126, 78, 255)
        # 后肢
        hb = catmull_rom([(c + 24, c + 12), (c + 78, c + 24), (c + 96, c + 78), (c + 88, c + 118), (c + 52, c + 120), (c + 44, c + 78), (c + 12, c + 48)], 10, True)
        fill_and_ink(d, hb, br_dk, ink, 4)
        hf = catmull_rom([(c + 44, c + 18), (c + 102, c + 42), (c + 116, c + 106), (c + 92, c + 124), (c + 64, c + 118), (c + 62, c + 72), (c + 24, c + 44)], 10, True)
        fill_and_ink(d, hf, br_mid, ink, 4)
        # 厚肩熊躯
        body = catmull_rom([(c - 86, c - 14), (c - 38, c - 68), (c + 34, c - 44), (c + 86, c - 2), (c + 88, c + 56), (c + 18, c + 64), (c - 64, c + 58)], 10, True)
        fill_and_ink(d, body, br_mid, ink, 4)
        # 背脊金毫纹
        for k in range(4):
            draw_ink_stroke(d, [(c - 22 + k * 24, c - 50 + k * 4), (c - 6 + k * 24, c - 24 + k * 6)], 5, gold)
        # 前肢（宽厚踏步）
        fb = catmull_rom([(c - 60, c + 22), (c - 90, c + 74), (c - 102, c + 116), (c - 70, c + 122), (c - 48, c + 86), (c - 24, c + 42)], 10, True)
        fill_and_ink(d, fb, br_dk, ink, 4)
        ff = catmull_rom([(c - 38, c + 24), (c - 64, c + 78), (c - 58, c + 122), (c - 24, c + 122), (c - 14, c + 74), (c + 2, c + 40)], 10, True)
        fill_and_ink(d, ff, br_mid, ink, 4)
        # 利爪
        for px, py in [(-96, 118), (-52, 120), (62, 118), (94, 120)]:
            for cdx in (-8, 0, 8):
                draw_ink_stroke(d, [(c + px + cdx, c + py - 4), (c + px + cdx - 4, c + py + 10)], 4, ivory)
        # 雄首与颈毛
        ruff = catmull_rom([(c - 110, c - 46), (c - 86, c - 86), (c - 32, c - 82), (c - 16, c - 34), (c - 46, c + 12), (c - 98, c + 2)], 10, True)
        fill_and_ink(d, ruff, br_hi, ink, 4)
        head = catmull_rom([(c - 124, c - 52), (c - 104, c - 84), (c - 56, c - 78), (c - 44, c - 40), (c - 74, c - 14), (c - 118, c - 20)], 10, True)
        fill_and_ink(d, head, br_mid, ink, 4)
        d.ellipse((c - 104, c - 94, c - 84, c - 74), fill=br_dk, outline=ink, width=3)
        d.ellipse((c - 68, c - 92, c - 48, c - 72), fill=br_dk, outline=ink, width=3)
        # 吻部与怒眼
        snout = [(c - 134, c - 44), (c - 116, c - 46), (c - 108, c - 24), (c - 130, c - 20)]
        fill_and_ink(d, snout, ivory, ink, 3)
        d.ellipse((c - 136, c - 42, c - 124, c - 30), fill=ink)
        d.polygon([(c - 102, c - 58), (c - 82, c - 54), (c - 94, c - 48)], fill=ivory, outline=ink)
        d.ellipse((c - 96, c - 57, c - 88, c - 50), fill=ink)
        draw_ink_stroke(d, [(c - 108, c - 62), (c - 80, c - 54)], 4, ink)
    else:  # idx == 4 海涛独角甲兽形（犀/海马意象·踏涛扬角）
        _draw_cloud_curl(d, size * 0.24, size * 0.22, 22, ivory, ink, 3)
        _draw_cloud_curl(d, size * 0.76, size * 0.24, 22, gold, ink, 3)
        st_mid = (76, 108, 126, 255)
        st_dk = (48, 72, 86, 255)
        st_hi = (118, 148, 164, 255)
        # 火焰尾
        tail = cubic_bezier((c + 78, c + 2), (c + 132, c + 6), (c + 132, c - 70), (c + 94, c - 106), 16)
        draw_ink_stroke(d, tail, 14, ink)
        draw_ink_stroke(d, tail, 9, gold)
        # 四肢（踏涛弯势）
        hb = catmull_rom([(c + 28, c + 12), (c + 82, c + 24), (c + 98, c + 78), (c + 86, c + 118), (c + 60, c + 116), (c + 56, c + 72), (c + 22, c + 44)], 10, True)
        fill_and_ink(d, hb, st_dk, ink, 4)
        fb = catmull_rom([(c - 34, c + 20), (c - 72, c + 64), (c - 94, c + 112), (c - 72, c + 122), (c - 44, c + 84), (c - 12, c + 42)], 10, True)
        fill_and_ink(d, fb, st_dk, ink, 4)
        # 甲躯
        body = catmull_rom([(c - 74, c - 16), (c + 6, c - 44), (c + 78, c - 8), (c + 82, c + 50), (c + 8, c + 54), (c - 64, c + 48)], 10, True)
        fill_and_ink(d, body, st_mid, ink, 4)
        # 背甲分节金线与背鳍云焰
        for arc_x in (-16, 22, 54):
            d.arc((c + arc_x - 36, c - 42, c + arc_x + 24, c + 54), 95, 265, fill=gold, width=4)
        for fx in (-38, -8, 22, 50):
            d.polygon([(c + fx, c - 36), (c + fx + 14, c - 58), (c + fx + 22, c - 32)], fill=st_hi, outline=ink)
        # 前近肢
        ff = catmull_rom([(c - 56, c + 14), (c - 96, c + 42), (c - 118, c + 82), (c - 96, c + 96), (c - 68, c + 64), (c - 34, c + 36)], 10, True)
        fill_and_ink(d, ff, st_mid, ink, 4)
        hf = catmull_rom([(c + 44, c + 20), (c + 86, c + 46), (c + 104, c + 102), (c + 82, c + 116), (c + 62, c + 72), (c + 30, c + 42)], 10, True)
        fill_and_ink(d, hf, st_mid, ink, 4)
        for px, py in [(-106, 90), (-82, 118), (74, 112), (92, 110)]:
            d.ellipse((c + px - 10, c + py - 6, c + px + 10, c + py + 7), fill=gold, outline=ink, width=2)
        # 昂首与弯角
        head = catmull_rom([(c - 68, c - 30), (c - 116, c - 36), (c - 140, c + 6), (c - 122, c + 40), (c - 62, c + 36)], 10, True)
        fill_and_ink(d, head, st_hi, ink, 4)
        horn = cubic_bezier((c - 122, c - 12), (c - 142, c - 46), (c - 166, c - 68), (c - 144, c - 88), 14)
        draw_ink_stroke(d, horn, 18, ink)
        draw_ink_stroke(d, horn, 12, ivory)
        d.polygon([(c - 108, c - 10), (c - 84, c - 8), (c - 94, c + 2)], fill=gold, outline=ink)
        d.ellipse((c - 102, c - 10, c - 94, c - 3), fill=ink)
        d.line([(c - 134, c + 16), (c - 104, c + 22)], fill=ink, width=3)


def build_badges(tex_dict: dict, out_dir: str):
    os.makedirs(out_dir, exist_ok=True)
    S = 512
    gold = (206, 168, 88, 255)
    ivory = (242, 234, 212, 255)
    ink = (36, 26, 20, 255)
    specs = []
    civil_bgs = [
        ((126, 36, 36), (48, 72, 102), (194, 62, 54, 255)),
        ((42, 62, 92), (146, 52, 44), (196, 76, 58, 255)),
        ((38, 82, 74), (138, 56, 46), (194, 88, 62, 255)),
        ((56, 58, 88), (144, 66, 48), (186, 72, 52, 255)),
        ((114, 42, 52), (56, 78, 92), (192, 62, 54, 255)),
        ((46, 74, 86), (128, 66, 48), (194, 78, 52, 255)),
    ]
    for i in range(1, 7):
        bg, brd, acc = civil_bgs[i - 1]
        img, d = _draw_badge_frame(S, bg, brd, gold, tex_dict)
        _draw_bird_variant(d, S, i, gold, ivory, acc, ink)
        img.resize((256, 256), Image.Resampling.LANCZOS).save(os.path.join(out_dir, f"wen_0{i}.png"))
        specs.append({"id": f"wen_0{i}", "side": "civil", "display_name": f"文禽补·样{i}", "file": f"badges/wen_0{i}.png", "historiography": "pending"})

    mil_bgs = [
        ((96, 38, 32), (38, 54, 74), (196, 64, 46, 255)),
        ((64, 42, 34), (126, 48, 38), (192, 66, 44, 255)),
        ((42, 54, 68), (132, 56, 38), (184, 74, 48, 255)),
        ((82, 34, 42), (44, 74, 82), (188, 70, 50, 255)),
    ]
    for i in range(1, 5):
        bg, brd, acc = mil_bgs[i - 1]
        img, d = _draw_badge_frame(S, bg, brd, gold, tex_dict)
        _draw_beast_variant(d, S, i, gold, ivory, acc, ink)
        img.resize((256, 256), Image.Resampling.LANCZOS).save(os.path.join(out_dir, f"wu_0{i}.png"))
        specs.append({"id": f"wu_0{i}", "side": "military", "display_name": f"武兽补·样{i}", "file": f"badges/wu_0{i}.png", "historiography": "pending"})
    return specs


def _draw_wrapped(draw: ImageDraw.ImageDraw, size: int, fn, cx: float, cy: float, *args):
    for ox in (-size, 0, size):
        for oy in (-size, 0, size):
            fn(draw, cx + ox, cy + oy, *args)


def build_patterns(tex_dict: dict, out_dir: str):
    os.makedirs(out_dir, exist_ok=True)
    S = 256
    s_tex = _tile_to(tex_dict["silk"], S, S)
    plain = np.zeros((S, S, 4), dtype=np.uint8)
    plain[..., 0:3] = 242
    plain[..., 3] = np.clip((s_tex * 0.5 + 0.5) * 16.0, 0, 22).astype(np.uint8)
    Image.fromarray(plain, "RGBA").save(os.path.join(out_dir, "plain.png"))

    # small_lotus（严格四方连续藤蔓与六瓣缠枝莲）
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    col = (248, 240, 220, 182)
    col_soft = (232, 220, 194, 128)
    def leaf_m(dr, lx, ly, sgn):
        dr.polygon([(lx, ly), (lx + sgn * 16, ly - 10), (lx + sgn * 24, ly - 2), (lx + sgn * 12, ly + 8)], fill=col_soft)
    for row in (32, 96, 160, 224):
        shift = 0 if row in (32, 160) else 64
        phase = 0.0 if row in (32, 160) else -math.pi * 0.5
        vine_pts = [(i * 4, row + math.sin((i * 4) * (2.0 * math.pi / S) + phase) * 24.0) for i in range(-4, S // 4 + 5)]
        d.line(vine_pts, fill=col_soft, width=3, joint="curve")
        for lx, ly, sgn in [(shift + 34, row + 14, -1), (shift + 94, row - 16, 1), (shift + 162, row + 18, -1), (shift + 220, row - 14, 1)]:
            _draw_wrapped(d, S, leaf_m, lx % S, ly, sgn)

    def lotus_bloom(dr, cx, cy, r):
        for k in range(6):
            a = k * math.pi / 3.0 - math.pi / 2.0
            px, py = cx + math.cos(a) * r, cy + math.sin(a) * r
            dr.ellipse((px - r * 0.48, py - r * 0.48, px + r * 0.48, py + r * 0.48), fill=col)
        dr.ellipse((cx - r * 0.55, cy - r * 0.55, cx + r * 0.55, cy + r * 0.55), fill=col_soft, outline=col, width=2)
        dr.ellipse((cx - r * 0.25, cy - r * 0.25, cx + r * 0.25, cy + r * 0.25), fill=(252, 246, 228, 220))

    for bx, by in [(64, 32), (192, 32), (128, 96), (0, 96), (64, 160), (192, 160), (128, 224), (0, 224)]:
        _draw_wrapped(d, S, lotus_bloom, bx, by, 14)
    img.save(os.path.join(out_dir, "small_lotus.png"))

    # cloud
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def cloud_m(dr, cx, cy):
        dr.ellipse((cx - 24, cy - 16, cx + 24, cy + 16), fill=(246, 238, 218, 136), outline=(252, 246, 230, 198), width=3)
        dr.ellipse((cx - 38, cy - 2, cx - 10, cy + 20), fill=(246, 238, 218, 128), outline=(252, 246, 230, 188), width=2)
        dr.ellipse((cx + 10, cy - 2, cx + 38, cy + 20), fill=(246, 238, 218, 128), outline=(252, 246, 230, 188), width=2)
        dr.ellipse((cx - 18, cy - 10, cx + 18, cy + 12), fill=(246, 238, 218, 122))
        dr.line([(cx - 30, cy + 14), (cx - 56, cy + 26), (cx - 72, cy + 18)], fill=(248, 240, 220, 168), width=3)
        dr.line([(cx + 30, cy + 14), (cx + 56, cy + 28)], fill=(248, 240, 220, 152), width=3)

    for bx, by in [(64, 52), (192, 52), (128, 128), (0, 128), (64, 204), (192, 204)]:
        _draw_wrapped(d, S, cloud_m, bx, by)
    img.save(os.path.join(out_dir, "cloud.png"))

    # branch_flower
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def peony(dr, cx, cy):
        for k in range(4):
            a = k * math.pi * 0.5 + 0.4
            pts = [(cx + math.cos(a + i * 0.14) * (36 + i * 6), cy + math.sin(a + i * 0.14) * (36 + i * 6)) for i in range(6)]
            dr.line(pts, fill=(240, 228, 200, 150), width=3)
            lx, ly = pts[-1]
            dr.ellipse((lx - 10, ly - 6, lx + 10, ly + 6), fill=(240, 228, 200, 134))
        for k in range(8):
            a = k * math.pi * 0.25
            px, py = cx + math.cos(a) * 26, cy + math.sin(a) * 26
            dr.ellipse((px - 14, py - 14, px + 14, py + 14), fill=(248, 240, 220, 170), outline=(255, 250, 236, 198), width=2)
        for k in range(5):
            a = k * math.pi * 0.4 + 0.3
            px, py = cx + math.cos(a) * 14, cy + math.sin(a) * 14
            dr.ellipse((px - 9, py - 9, px + 9, py + 9), fill=(252, 246, 230, 195))
        dr.ellipse((cx - 8, cy - 8, cx + 8, cy + 8), fill=(245, 224, 168, 210))

    for bx, by in [(64, 64), (192, 192)]:
        _draw_wrapped(d, S, peony, bx, by)
    img.save(os.path.join(out_dir, "branch_flower.png"))

    # sea_cliff（严格四方连续海水江崖暗花：交错重浪拱弧 + 浪间软溶江崖小峰，零底边截断）
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def wave_scale(dr, cx, cy):
        for r_rad, alpha, lw in [(32, 192, 3), (24, 130, 3), (16, 178, 2), (9, 98, 2)]:
            dr.arc((cx - r_rad, cy - r_rad + 14, cx + r_rad, cy + r_rad + 14), 180, 360, fill=(248, 240, 220, alpha), width=lw)

    def cliff_crest(dr, cx, cy):
        # 礁峰底缘收成弧形融入浪纹，避免在贴图底边产生平切硬断线
        peak = [(cx - 26, cy + 20), (cx - 12, cy - 8), (cx, cy - 26), (cx + 12, cy - 8), (cx + 26, cy + 20), (cx, cy + 12)]
        dr.polygon(peak, fill=(242, 232, 206, 138), outline=(255, 250, 236, 196))
        dr.line([(cx, cy - 24), (cx - 4, cy + 12)], fill=(255, 250, 236, 158), width=2)
        for r_rad, alpha in [(20, 176), (13, 128)]:
            dr.arc((cx - 22 - r_rad, cy + 22 - r_rad, cx - 22 + r_rad, cy + 22 + r_rad), 195, 345, fill=(250, 244, 224, alpha), width=2)
            dr.arc((cx + 22 - r_rad, cy + 22 - r_rad, cx + 22 + r_rad, cy + 22 + r_rad), 195, 345, fill=(250, 244, 224, alpha), width=2)

    for row in range(4):
        yy0 = row * 64 + 32
        shift = 0 if row % 2 == 0 else 32
        for col_i in range(4):
            cx = (col_i * 64 + shift) % S
            _draw_wrapped(d, S, wave_scale, cx, yy0)
    # 交错点缀两个完全落在周期内部并跨边包裹的江崖浪峰
    for px, py in [(128, 128), (0, 256)]:
        _draw_wrapped(d, S, cliff_crest, px % S, py % S)
    img.save(os.path.join(out_dir, "sea_cliff.png"))
    return ["plain", "small_lotus", "cloud", "branch_flower", "sea_cliff"]


def build_headwear(tex_dict: dict, out_dir: str):
    os.makedirs(out_dir, exist_ok=True)
    # 1. 四方平定巾（y=30..176）
    img = Image.new("RGBA", (SW, SH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cy_base = 158
    cap_poly = [(CX - 134, cy_base), (CX - 118, 56), (CX, 34), (CX + 118, 56), (CX + 134, cy_base), (CX + 110, cy_base + 12), (CX, cy_base + 22), (CX - 110, cy_base + 12)]
    fill_and_ink(d, cap_poly, (42, 42, 46, 255), (20, 18, 16, 255), 4)
    fill_and_ink(d, [(CX - 114, 58), (CX, 34), (CX + 114, 58), (CX, 84)], (58, 58, 64, 255), (26, 24, 22, 240), 3)
    d.line([(CX, 84), (CX, cy_base + 22)], fill=(26, 24, 22, 240), width=4)
    for sx in (-64, -32, 32, 64):
        d.line([(CX + sx, 68), (CX + sx * 1.05, cy_base + 12)], fill=(78, 78, 86, 185), width=3)
    fill_and_ink(d, [(CX - 132, cy_base - 18), (CX, cy_base + 4), (CX + 132, cy_base - 18), (CX + 134, cy_base + 6), (CX, cy_base + 24), (CX - 134, cy_base + 6)], (30, 30, 34, 255), (92, 90, 96, 175), 3)
    downsample_rgba(img).save(os.path.join(out_dir, "pingdingjin.png"))

    # 2. 乌纱帽（后高前低阶梯状 + 水平双翅，y=28..180）
    img = Image.new("RGBA", (SW, SH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for sgn in (-1, 1):
        wing = catmull_rom([(CX + sgn * 84, 118), (CX + sgn * 190, 108), (CX + sgn * 256, 120), (CX + sgn * 246, 148), (CX + sgn * 186, 152), (CX + sgn * 84, 142)], 10, True)
        fill_and_ink(d, wing, (32, 32, 36, 255), (86, 86, 94, 165), 3)
    back_crown = catmull_rom([(CX - 84, 138), (CX - 80, 40), (CX, 26), (CX + 80, 40), (CX + 84, 138)], 12, True)
    fill_and_ink(d, back_crown, (38, 38, 42, 255), (20, 20, 22, 255), 4)
    front_crown = catmull_rom([(CX - 98, 160), (CX - 90, 94), (CX, 82), (CX + 90, 94), (CX + 98, 160), (CX, 178)], 12, True)
    fill_and_ink(d, front_crown, (46, 46, 52, 255), (20, 20, 22, 255), 4)
    d.arc((CX - 82, 30, CX + 82, 98), 195, 345, fill=(98, 98, 110, 195), width=4)
    d.arc((CX - 90, 88, CX + 90, 140), 195, 345, fill=(106, 106, 118, 190), width=4)
    d.line([(CX - 98, 160), (CX, 178), (CX + 98, 160)], fill=(90, 86, 78, 210), width=5)
    downsample_rgba(img).save(os.path.join(out_dir, "wushamao.png"))

    # 3. 凤冠/翟冠（点翠暗金，博鬓垂珠，y=26..230）
    img = Image.new("RGBA", (SW, SH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    gold = (208, 168, 86, 255)
    gold_dk = (128, 92, 38, 255)
    jade_blue = (46, 128, 146, 255)
    pearl = (244, 240, 228, 255)
    ruby = (176, 48, 46, 255)
    for sgn in (-1, 1):
        fill_and_ink(d, [(CX + sgn * 84, 134), (CX + sgn * 160, 142), (CX + sgn * 154, 176), (CX + sgn * 96, 170)], (38, 44, 52, 255), gold, 3)
        draw_ink_stroke(d, [(CX + sgn * 100, 152), (CX + sgn * 144, 156)], 4, jade_blue)
        for tx in (110, 130, 148):
            draw_ink_stroke(d, [(CX + sgn * tx, 172), (CX + sgn * tx, 226)], 3, gold)
            for py in (184, 198, 212, 226):
                d.ellipse((CX + sgn * tx - 4, py - 4, CX + sgn * tx + 4, py + 4), fill=pearl, outline=gold_dk, width=1)
    dome = catmull_rom([(CX - 102, 166), (CX - 108, 68), (CX, 34), (CX + 108, 68), (CX + 102, 166), (CX, 180)], 14, True)
    fill_and_ink(d, dome, (34, 34, 42, 255), gold, 4)
    for ox, oy, r in [(0, 96, 26), (-54, 112, 19), (54, 112, 19), (-32, 68, 15), (32, 68, 15)]:
        d.ellipse((CX + ox - r, oy - r, CX + ox + r, oy + r), fill=jade_blue, outline=gold, width=4)
        d.ellipse((CX + ox - r * 0.48, oy - r * 0.48, CX + ox + r * 0.48, oy + r * 0.48), fill=ruby, outline=pearl, width=2)
    for ox in (-46, 0, 46):
        d.ellipse((CX + ox - 11, 38 - 9, CX + ox + 11, 38 + 11), fill=gold, outline=gold_dk, width=2)
        d.ellipse((CX + ox - 5, 22, CX + ox + 5, 32), fill=pearl)
    for px in range(CX - 88, CX + 92, 18):
        py = 162 + int(12 * (1.0 - abs(px - CX) / 96.0))
        d.ellipse((px - 6, py - 6, px + 6, py + 6), fill=pearl, outline=gold_dk, width=1)
    downsample_rgba(img).save(os.path.join(out_dir, "fengguan.png"))
    return ["pingdingjin", "wushamao", "fengguan"]


def build_belts(tex_dict: dict, out_dir: str):
    os.makedirs(out_dir, exist_ok=True)
    y_mid = WAIST_Y
    x_l, x_r = CX - 262, CX + 262
    specs = [
        ("su_dai", (64, 72, 92), None, False, True),
        ("yu_dai", (134, 38, 36), (232, 230, 214), False, False),
        ("huaxi_dai", (98, 56, 36), (72, 46, 32), True, False),
        ("jinsahua_dai", (128, 38, 34), (206, 166, 76), True, False),
        ("sujin_dai", (128, 38, 34), (212, 174, 84), False, False),
        ("yinsahua_dai", (46, 52, 68), (206, 210, 216), True, False),
        ("suyin_dai", (46, 52, 68), (214, 218, 222), False, False),
        ("wujiao_dai", (44, 42, 44), (64, 62, 66), False, False),
    ]
    out_ids = []
    for bid, base_rgb, plaque_rgb, carved, is_sash in specs:
        img = Image.new("RGBA", (SW, SH), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        if is_sash:
            top = cubic_bezier((x_l, y_mid - 20), (CX - 90, y_mid - 4), (CX + 90, y_mid - 4), (x_r, y_mid - 20), 24)
            bot = cubic_bezier((x_r, y_mid + 26), (CX + 90, y_mid + 42), (CX - 90, y_mid + 42), (x_l, y_mid + 26), 24)
            fill_and_ink(d, top + bot, (*base_rgb, 246), (28, 26, 24, 240), 4)
            fill_and_ink(d, [(CX - 34, y_mid + 12), (CX - 62, y_mid + 240), (CX - 18, y_mid + 248), (CX - 4, y_mid + 26)], (*base_rgb, 242), (28, 26, 24, 220), 3)
            fill_and_ink(d, [(CX + 4, y_mid + 26), (CX + 18, y_mid + 244), (CX + 62, y_mid + 236), (CX + 34, y_mid + 12)], (*base_rgb, 242), (28, 26, 24, 220), 3)
            d.rounded_rectangle((CX - 34, y_mid - 16, CX + 34, y_mid + 44), radius=12, fill=(base_rgb[0] + 16, base_rgb[1] + 16, base_rgb[2] + 16, 255), outline=(28, 26, 24, 245), width=4)
        else:
            top = cubic_bezier((x_l - 8, y_mid - 30), (CX - 110, y_mid - 10), (CX + 110, y_mid - 10), (x_r + 8, y_mid - 30), 24)
            bot = cubic_bezier((x_r + 8, y_mid + 28), (CX + 110, y_mid + 48), (CX - 110, y_mid + 48), (x_l - 8, y_mid + 28), 24)
            fill_and_ink(d, top + bot, (*base_rgb, 250), (28, 22, 18, 255), 4)
            draw_ink_stroke(d, top, 4, (min(255, base_rgb[0] + 45), min(255, base_rgb[1] + 35), min(255, base_rgb[2] + 30), 220))
            for ox, pw in [(-200, 44), (-118, 54), (0, 68), (118, 54), (200, 44)]:
                py = y_mid + int(12 * (1.0 - abs(ox) / 260.0))
                d.rounded_rectangle((CX + ox - pw // 2, py - 18, CX + ox + pw // 2, py + 22), radius=8, fill=(*plaque_rgb, 255), outline=(42, 34, 26, 245), width=3)
                d.rounded_rectangle((CX + ox - pw // 2 + 6, py - 12, CX + ox + pw // 2 - 6, py + 16), radius=5, outline=(min(255, plaque_rgb[0] + 30), min(255, plaque_rgb[1] + 30), min(255, plaque_rgb[2] + 30), 200), width=2)
                if carved:
                    d.ellipse((CX + ox - 10, py - 6, CX + ox + 10, py + 10), outline=(48, 36, 22, 200), width=2)
                    d.line([(CX + ox - pw // 2 + 10, py + 2), (CX + ox + pw // 2 - 10, py + 2)], fill=(48, 36, 22, 170), width=2)
        downsample_rgba(img).save(os.path.join(out_dir, f"{bid}.png"))
        out_ids.append(bid)
    return out_ids


def build_xiapei(tex_dict: dict, out_dir: str):
    """明代霞帔双带与金累丝坠子（配 costume_nvzi_lifu，织金深绛对比边缘以突出层次）。"""
    os.makedirs(out_dir, exist_ok=True)
    img = Image.new("RGBA", (SW, SH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    gold = (224, 186, 98, 255)
    gold_dk = (128, 92, 34, 255)
    crimson_deep = (102, 22, 30, 255)
    ink = (36, 18, 16, 250)
    for sgn in (-1, 1):
        strip = [(CX + sgn * 112, 332), (CX + sgn * 162, 344), (CX + sgn * 36, 1388), (CX + sgn * 2, 1430), (CX - sgn * 6, 1382)]
        fill_and_ink(d, strip, crimson_deep, ink, 4)
        draw_ink_stroke(d, [(CX + sgn * 120, 338), (CX + sgn * 2, 1392)], 8, gold)
        draw_ink_stroke(d, [(CX + sgn * 154, 346), (CX + sgn * 30, 1384)], 8, gold)
        for t in (0.16, 0.32, 0.48, 0.64, 0.80):
            mx = CX + sgn * (137 + (16 - 137) * t)
            my = 342 + (1380 - 342) * t
            _draw_cloud_curl(d, mx, my, 13, gold, gold_dk, 2)
    fill_and_ink(d, [(CX - 34, 1370), (CX + 34, 1370), (CX, 1448)], gold, ink, 3)
    d.ellipse((CX - 18, 1386, CX + 18, 1426), fill=(188, 56, 48, 255), outline=ink, width=3)
    d.ellipse((CX - 24, 1446, CX + 24, 1508), fill=gold, outline=ink, width=4)
    d.ellipse((CX - 10, 1460, CX + 10, 1492), fill=(242, 236, 218, 240), outline=ink, width=2)
    for dx in (-12, -4, 4, 12):
        draw_ink_stroke(d, [(CX + dx, 1508), (CX + dx * 1.15, 1572)], 4, crimson_deep)
        d.ellipse((CX + dx - 3, 1508, CX + dx + 3, 1516), fill=gold)
    downsample_rgba(img).save(os.path.join(out_dir, "xiapei.png"))
    return "xiapei"
