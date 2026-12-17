# -*- coding: utf-8 -*-
"""生成《负岳》小地图九宫里坊 1×1 网格蓝图（2D 平面图），数据直接读取 data/grid_map_spec.json。"""

import os
import json
import math
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPEC_PATH = os.path.join(ROOT, "data", "grid_map_spec.json")
OUT_PATH = os.path.join(ROOT, "renders", "Map2_Grid_00_GridBlueprint.png")
os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)

with open(SPEC_PATH, "r", encoding="utf-8") as f:
    SPEC = json.load(f)

W, H = 1800, 1180
BG = (244, 238, 224)
INK = (40, 42, 40)
MUTED = (108, 104, 92)
GOLD = (166, 122, 48)
PAPER = (249, 244, 232)

FONT_TITLE = r"C:\Windows\Fonts\STXINGKA.TTF"
FONT_LITI = r"C:\Windows\Fonts\STLITI.TTF"
FONT_BODY = r"C:\Windows\Fonts\msyh.ttc"
FONT_BOLD = r"C:\Windows\Fonts\msyhbd.ttc"
FONT_MONO = r"C:\Windows\Fonts\consola.ttf"


def font(path, size, fallback=FONT_BODY):
    for p in (path, fallback, FONT_BODY):
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, size)
            except Exception:
                continue
    return ImageFont.load_default()


def c255(rgb, a=255):
    return (int(rgb[0]), int(rgb[1]), int(rgb[2]), a)


def rounded(d, box, radius, fill=None, outline=None, width=1):
    d.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)


def wrap_cn(draw, text, fnt, max_w):
    lines, cur = [], ""
    for ch in text:
        if ch == "\n":
            lines.append(cur)
            cur = ""
            continue
        if draw.textlength(cur + ch, font=fnt) > max_w and cur:
            lines.append(cur)
            cur = ch
        else:
            cur += ch
    if cur:
        lines.append(cur)
    return lines


def main():
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img, "RGBA")

    # 宣纸底纹
    import random
    rng = random.Random(20261217)
    for _ in range(9000):
        x, y = rng.randrange(W), rng.randrange(H)
        a = rng.randrange(4, 14)
        c = rng.choice([(120, 96, 60), (80, 96, 72), (160, 130, 90)])
        d.point((x, y), fill=(*c, a))
    for _ in range(46):
        x0, y0 = rng.randrange(-100, W), rng.randrange(H)
        x1, y1 = x0 + rng.randrange(200, 800), y0 + rng.randrange(-30, 30)
        d.line([(x0, y0), (x1, y1)], fill=(120, 100, 70, 10), width=rng.randrange(1, 3))

    # 外框
    rounded(d, (26, 24, W - 26, H - 24), 22, fill=None, outline=(150, 122, 72, 150), width=2)
    rounded(d, (38, 36, W - 38, H - 36), 16, fill=None, outline=(150, 122, 72, 80), width=1)

    # 标题
    d.text((70, 48), "《负岳》小地图 · 九宫里坊 1×1 网格蓝图", font=font(FONT_TITLE, 50), fill=INK)
    d.text((72, 112), "神兽背甲上的 11×11 正交网格  |  每格 14m  |  普通建筑严格占 1×1 格、格心落位、90° 正交朝向", font=font(FONT_BODY, 19), fill=MUTED)
    d.line([(70, 148), (W - 70, 148)], fill=(160, 134, 88, 150), width=2)

    # 网格参数
    N = int(SPEC["grid"]["size"])
    cell = 70
    gap = 3
    gx0, gy0 = 112, 200
    total = N * cell + (N - 1) * gap
    gx1, gy1 = gx0 + total, gy0 + total

    zones = SPEC["zones"]
    fixed = SPEC["fixed_blocks"]
    btypes = SPEC["building_types"]
    initial = SPEC["initial_buildings"]
    occ = {(int(b["gx"]), int(b["gy"])): b for b in initial}

    def cell_kind(gx, gy):
        if gx in SPEC["grid"]["road_cols"] or gy in SPEC["grid"]["road_rows"]:
            return "road"
        if 4 <= gx <= 6 and 4 <= gy <= 6:
            return "center"
        if 4 <= gx <= 6 and gy < 3:
            return "N"
        if 4 <= gx <= 6 and gy > 7:
            return "S"
        if gy <= 2 and gx <= 2:
            return "NW"
        if gy <= 2 and gx >= 8:
            return "NE"
        if gy >= 8 and gx <= 2:
            return "SW"
        if gy >= 8 and gx >= 8:
            return "SE"
        if gx <= 2:
            return "W"
        if gx >= 8:
            return "E"
        return "road"

    zone_fill = {
        "N": (126, 164, 96), "S": (144, 172, 100), "E": (203, 170, 108), "W": (174, 196, 208),
        "road": (201, 193, 175), "center": (233, 224, 202),
        "NW": (166, 192, 205), "NE": (150, 180, 132), "SW": (142, 126, 112), "SE": (112, 164, 168),
    }
    zone_edge = {
        "N": (86, 122, 64), "S": (104, 132, 68), "E": (152, 116, 58), "W": (110, 140, 158),
        "road": (156, 148, 132), "center": (176, 144, 84),
        "NW": (100, 136, 154), "NE": (96, 128, 82), "SW": (96, 84, 76), "SE": (66, 116, 124),
    }
    zone_short = {"N": "北区", "S": "南区", "E": "东区", "W": "西区"}

    # 网格底
    rounded(d, (gx0 - 20, gy0 - 20, gx1 + 20, gy1 + 20), 14, fill=(236, 228, 211, 255), outline=(160, 134, 88, 150), width=2)

    f_cell = font(FONT_BODY, 14)
    f_cell_b = font(FONT_BOLD, 15)
    f_small = font(FONT_BODY, 11)
    f_tiny = font(FONT_BODY, 10)
    f_coord = font(FONT_MONO, 12)

    # 坐标标注
    for i in range(N):
        px = gx0 + i * (cell + gap) + cell // 2
        py = gy0 + i * (cell + gap) + cell // 2
        d.text((px, gy0 - 14), str(i), font=f_coord, fill=MUTED, anchor="mm")
        d.text((gx0 - 14, py), str(i), font=f_coord, fill=MUTED, anchor="mm")
    d.text((gx0 - 14, gy0 - 14), "y\\x", font=f_coord, fill=MUTED, anchor="mm")

    for gy in range(N):
        for gx in range(N):
            x = gx0 + gx * (cell + gap)
            y = gy0 + gy * (cell + gap)
            box = (x, y, x + cell, y + cell)
            kind = cell_kind(gx, gy)
            fill = zone_fill[kind]
            edge = zone_edge[kind]
            rounded(d, box, 9, fill=(*fill, 255), outline=(*edge, 255), width=2)

            # 内部细网格装饰（1×1）
            d.line([(x + cell // 2, y + 8), (x + cell // 2, y + cell - 8)], fill=(*edge, 30), width=1)
            d.line([(x + 8, y + cell // 2), (x + cell - 8, y + cell // 2)], fill=(*edge, 30), width=1)

            # 中心圣坛 / 奇观 / 道路
            if kind == "center":
                if gx == 5 and gy == 5:
                    d.ellipse((x + 12, y + 8, x + cell - 12, y + cell - 8), fill=(60, 70, 68, 235), outline=(190, 150, 70, 255), width=3)
                    d.text((x + cell // 2, y + cell // 2 - 4), "负岳", font=font(FONT_BOLD, 16), fill=(250, 226, 168), anchor="mm")
                    d.text((x + cell // 2, y + cell // 2 + 16), "圣碑", font=f_small, fill=(232, 216, 184), anchor="mm")
                else:
                    d.text((x + cell // 2, y + cell // 2 - 6), "圣坛", font=f_small, fill=(108, 96, 72), anchor="mm")
                    d.text((x + cell // 2, y + cell // 2 + 11), "3×3", font=f_tiny, fill=(140, 124, 92), anchor="mm")
                continue
            if kind in ("NW", "NE", "SW", "SE"):
                label = {"NW": "天山天池", "NE": "昆仑仙宫", "SW": "不周山", "SE": "流沙河"}[kind]
                if gx == (1 if kind in ("NW", "SW") else 9) and gy == (1 if kind in ("NW", "NE") else 9):
                    d.ellipse((x + 9, y + 9, x + cell - 9, y + cell - 9), fill=(255, 250, 238, 220), outline=(*edge, 255), width=3)
                    d.text((x + cell // 2, y + cell // 2 - 6), label[:2], font=font(FONT_BOLD, 17), fill=(*edge, 255), anchor="mm")
                    d.text((x + cell // 2, y + cell // 2 + 14), label[2:], font=f_small, fill=(70, 70, 62), anchor="mm")
                else:
                    d.text((x + cell // 2, y + cell // 2), "奇观区", font=f_small, fill=(*edge, 230), anchor="mm")
                continue
            if kind == "road":
                d.text((x + cell // 2, y + cell // 2), "街", font=f_small, fill=(120, 110, 92), anchor="mm")
                continue

            # 可建 1×1 格：已建 / 空地
            if (gx, gy) in occ:
                b = occ[(gx, gy)]
                info = btypes[b["type"]]
                is_lm = info.get("source") == "landmark"
                c_fill = (86, 62, 42, 242) if is_lm else (250, 246, 236, 248)
                c_edge = (196, 150, 72, 255) if is_lm else (*edge, 255)
                c_text = (255, 236, 196) if is_lm else (46, 46, 40)
                rounded(d, (x + 4, y + 4, x + cell - 4, y + cell - 4), 7, fill=c_fill, outline=c_edge, width=2 if is_lm else 1)
                short = info.get("short", info.get("label", b["type"]))
                label_font = font(FONT_BOLD, 17 if len(short) <= 2 else 15)
                d.text((x + cell // 2, y + cell // 2 - 7), short, font=label_font, fill=c_text, anchor="mm")
                tag = "高精 3D" if is_lm else "1×1"
                d.text((x + cell // 2, y + cell // 2 + 16), tag, font=f_tiny, fill=(226, 196, 144) if is_lm else MUTED, anchor="mm")
                # 左上角 1×1 标
                rounded(d, (x + 7, y + 7, x + 34, y + 23), 4, fill=(255, 255, 255, 185) if not is_lm else (64, 44, 30, 220))
                d.text((x + 20, y + 15), "1×1", font=f_tiny, fill=(*edge, 255) if not is_lm else (255, 230, 180), anchor="mm")
            else:
                # 空地：金色虚线边框
                for k in range(0, cell - 8, 10):
                    d.line([(x + 6 + k, y + 5), (x + 6 + k + 5, y + 5)], fill=(180, 138, 58, 230), width=2)
                    d.line([(x + 6 + k, y + cell - 5), (x + 6 + k + 5, y + cell - 5)], fill=(180, 138, 58, 230), width=2)
                    d.line([(x + 5, y + 6 + k), (x + 5, y + 6 + k + 5)], fill=(180, 138, 58, 230), width=2)
                    d.line([(x + cell - 5, y + 6 + k), (x + cell - 5, y + 6 + k + 5)], fill=(180, 138, 58, 230), width=2)
                d.text((x + cell // 2, y + cell // 2 - 7), "空", font=font(FONT_BOLD, 18), fill=(112, 92, 58), anchor="mm")
                d.text((x + cell // 2, y + cell // 2 + 14), "可建 1×1", font=f_tiny, fill=(132, 110, 72), anchor="mm")

    # 四向街区名称标注（放在网格外侧）
    d.text(((gx0 + gx1) // 2, gy0 - 38), "北区 · 苍原翠甸（第一关开放 · 3×3 可建街区）", font=font(FONT_BOLD, 18), fill=(72, 102, 56), anchor="mm")
    d.text(((gx0 + gx1) // 2, gy1 + 36), "南区 · 芳洲水岸（第一关开放 · 3×3 可建街区）", font=font(FONT_BOLD, 18), fill=(96, 110, 56), anchor="mm")
    d.text((gx0 - 18, (gy0 + gy1) // 2), "西区\n苍雪琼台\n第 3 关", font=font(FONT_BOLD, 15), fill=(78, 108, 128), anchor="rm", align="right", spacing=6)
    d.text((gx1 + 18, (gy0 + gy1) // 2), "东区\n鸣沙绿洲\n第 2 关", font=font(FONT_BOLD, 15), fill=(142, 104, 48), anchor="lm", align="left", spacing=6)

    # 底部说明（限定在网格宽度内自动换行，避免被右侧面板遮挡）
    legend_texts = [
        "图例：实心米白卡 = 普通 1×1 建筑（初始 24 座）；深褐金边卡 = 高精度 3D 地标（云笺书院 / 鱼灯酒楼 / 白浮水车）；虚线金框 = 可建空地（初始 12 格）。",
        "读法：行 gy 自北向南 0→10，列 gx 自西向东 0→10；街巷位于第 3、7 行与第 3、7 列，共 40 格；中央 3×3 圣坛与四角 3×3 奇观区不可建普通建筑。",
    ]
    ly = gy1 + 48
    f_legend = font(FONT_BODY, 13)
    for txt in legend_texts:
        for ln in wrap_cn(d, txt, f_legend, gx1 - gx0):
            d.text((gx0, ly), ln, font=f_legend, fill=MUTED)
            ly += 20
        ly += 2

    # ---------------- 右侧信息栏 ----------------
    px0 = gx1 + 98
    px1 = W - 64
    pw = px1 - px0
    py = 196
    rounded(d, (px0, py, px1, py + 856), 18, fill=(250, 246, 236, 240), outline=(168, 142, 96, 190), width=2)

    ix = px0 + 26
    iy = py + 22
    d.text((ix, iy), "网格规格", font=font(FONT_BOLD, 24), fill=INK)
    d.line([(ix, iy + 36), (px1 - 26, iy + 36)], fill=(168, 142, 96, 150), width=2)
    iy += 48
    specs = [
        ("总网格", "11 × 11 = 121 格"),
        ("单格边长", "14m × 14m（可容纳 12m 级精细 3D 建筑）"),
        ("可建地块", "4 个 3×3 街区 = 36 格（每格仅 1 座 1×1 建筑）"),
        ("街巷道路", "第 3、7 行 + 第 3、7 列 = 40 格"),
        ("中央圣坛", "3×3 = 9 格（负岳通天圣碑，不可建）"),
        ("四角奇观", "4 × 3×3 = 36 格（天池/仙宫/不周山/流沙河）"),
        ("建筑占地", "全部普通建筑 1×1，轴对齐 0°/90°/180°/270°"),
    ]
    for k, v in specs:
        d.text((ix, iy), k, font=font(FONT_BOLD, 15), fill=GOLD)
        lines = wrap_cn(d, v, font(FONT_BODY, 15), pw - 132)
        for li, ln in enumerate(lines):
            d.text((ix + 102, iy + li * 21), ln, font=font(FONT_BODY, 15), fill=INK)
        iy += max(1, len(lines)) * 21 + 9

    iy += 6
    d.text((ix, iy), "初始布局（24 座已建 / 12 格可建空地）", font=font(FONT_BOLD, 21), fill=INK)
    d.line([(ix, iy + 32), (px1 - 26, iy + 32)], fill=(168, 142, 96, 150), width=2)
    iy += 44
    rows = [
        ("北区", "县衙 · 镇岳塔 · 民居 · 商铺 · 白浮水车 · 云笺书院", "空地：3"),
        ("南区", "百工坊 · 商铺 · 民居 · 粮仓 · 鱼灯酒楼 · 白浮水车", "空地：3"),
        ("东区", "鱼灯酒楼 · 水井 · 农田 · 民居 · 粮仓 · 白浮水车", "空地：3"),
        ("西区", "云笺书院 · 商铺 · 水井 · 百工坊 · 民居 · 鱼灯酒楼", "空地：3"),
    ]
    for z, names, empty in rows:
        d.text((ix, iy), z, font=font(FONT_BOLD, 15), fill=GOLD)
        d.text((ix + 52, iy), names, font=font(FONT_BODY, 14), fill=INK)
        d.text((px1 - 28, iy), empty, font=font(FONT_BODY, 13), fill=(140, 104, 48), anchor="ra")
        iy += 28
    iy += 6
    d.text((ix, iy), "三关开放与圣碑成长", font=font(FONT_BOLD, 21), fill=INK)
    d.line([(ix, iy + 32), (px1 - 26, iy + 32)], fill=(168, 142, 96, 150), width=2)
    iy += 42
    stele = SPEC["stele"]
    rules = [
        "第一关「苍原初辟」：北区 + 南区开放（初始 12 座），东/西街区祥云封界。",
        "第二关「九霄星汉」：解锁东区（+6 座）；第三关「瀚海雪岳」：解锁西区（+6 座）。",
        "自由经营：四区全开；玩家可在任意空 1×1 格继续营建。",
        "圣碑成长：累计建成 ≥ %d 座 → 二阶飞檐碑亭；≥ %d 座 → 三阶通天宝顶。" % (int(stele["tier2_at_built"]), int(stele["tier3_at_built"])),
        "交互：左键空地块建造 · 右键建筑拆除 · R 旋转朝向 · B 快速建造 · F 可建格高亮。",
        "镜头：最大看进建筑室内；最小常规全视约 1/3 九宫；全景/网格俯览仅作审图。",
    ]
    for r in rules:
        d.ellipse((ix, iy + 7, ix + 7, iy + 14), fill=GOLD)
        lines = wrap_cn(d, r, font(FONT_BODY, 14), pw - 62)
        for li, ln in enumerate(lines):
            d.text((ix + 18, iy + li * 21), ln, font=font(FONT_BODY, 14), fill=INK)
        iy += len(lines) * 21 + 6

    # 页脚
    d.text((70, H - 30), "《负岳》项目 · 小地图网格重制版 · 数据源 data/grid_map_spec.json · Blender 5.3 / Godot 4.7.2", font=font(FONT_BODY, 13), fill=MUTED)
    d.text((W - 70, H - 30), "1×1 格心落位 · 轴对齐 · 九宫分区", font=font(FONT_BOLD, 13), fill=GOLD, anchor="ra")

    img.save(OUT_PATH, "PNG")
    print("BLUEPRINT_SAVED", OUT_PATH)


if __name__ == "__main__":
    main()
