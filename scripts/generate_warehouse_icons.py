# -*- coding: utf-8 -*-
"""
《大明织造录》细分库房 · 工笔水墨风原料与库存图标生成器 (128x128 RGBA, 2x 超采样)
输出目录：game_project/assets/costumes/warehouse_icons/
"""
from pathlib import Path
import math
from PIL import Image, ImageDraw

OUT_DIR = Path(r"C:\Users\ZhuanZ\orca\workspaces\MingZhizao_Hackathon\游戏玩法探讨\game_project\assets\costumes\warehouse_icons")
INK = (44, 38, 32, 245)


def make_canvas():
    img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # 宣纸圆印托底，确保所有图标视觉风格统一、辨识度极高
    d.ellipse([14, 14, 242, 242], fill=(247, 240, 222, 248), outline=(182, 152, 96, 235), width=5)
    d.ellipse([22, 22, 234, 234], outline=(212, 192, 148, 170), width=2)
    return img, d


def finalize(img: Image.Image, name: str):
    out = img.resize((128, 128), Image.Resampling.LANCZOS)
    out.save(OUT_DIR / f"{name}.png")
    print(f"  - warehouse_icons/{name}.png")


def draw_raw_grain():
    img, d = make_canvas()
    # 三枝饱满麦穗 + 麻绳扎束
    gold = (212, 162, 58, 255)
    gold_hi = (242, 206, 108, 255)
    stem = (158, 124, 54, 255)
    for angle, dx in [(-0.28, -24), (0.0, 0), (0.28, 24)]:
        bx, by = 128 + dx * 0.3, 204
        tx, ty = 128 + dx * 1.4, 62
        d.line([(bx, by), (tx, ty)], fill=stem, width=7)
        for k in range(6):
            t = 0.22 + k * 0.12
            px = bx + (tx - bx) * t
            py = by + (ty - by) * t
            for side in (-1, 1):
                gx = px + side * 12
                gy = py - 4
                d.ellipse([gx - 10, gy - 6, gx + 10, gy + 6], fill=gold if k % 2 == 0 else gold_hi, outline=INK, width=2)
        # 麦芒
        d.line([(tx, ty), (tx + dx * 0.25, ty - 18)], fill=stem, width=3)
    # 束腰红绳
    d.rounded_rectangle([94, 156, 162, 174], radius=6, fill=(166, 56, 44, 255), outline=INK, width=3)
    finalize(img, "raw_grain")


def draw_grain_food():
    img, d = make_canvas()
    # 木斗盛满白米
    d.ellipse([54, 72, 202, 140], fill=(250, 246, 234, 255), outline=INK, width=3)
    # 细米粒质感
    for mx, my in [(90, 96), (112, 88), (138, 92), (160, 98), (105, 110), (130, 108), (154, 112), (124, 82), (144, 100)]:
        d.ellipse([mx - 6, my - 3, mx + 6, my + 3], fill=(232, 224, 202, 255))
    # 梯形木斗
    d.polygon([(50, 108), (206, 108), (186, 198), (70, 198)], fill=(158, 106, 58, 255), outline=INK, width=4)
    d.polygon([(56, 116), (200, 116), (195, 134), (61, 134)], fill=(186, 132, 76, 255))
    # 铁箍
    d.line([(60, 150), (196, 150)], fill=(72, 68, 64, 255), width=7)
    d.line([(66, 182), (190, 182)], fill=(72, 68, 64, 255), width=6)
    finalize(img, "grain_food")


def draw_cotton():
    img, d = make_canvas()
    # 褐色棉萼托叶 + 蓬松三瓣白棉桃
    calyx = (122, 84, 48, 255)
    d.line([(128, 164), (128, 212)], fill=(104, 72, 42, 255), width=8)
    for pts in [
        [(128, 174), (64, 146), (86, 178)],
        [(128, 174), (192, 146), (170, 178)],
        [(128, 178), (110, 136), (146, 136)],
    ]:
        d.polygon(pts, fill=calyx, outline=INK)
    fluff_shade = (232, 226, 212, 255)
    fluff = (252, 250, 244, 255)
    for cx, cy, r in [(92, 122, 40), (164, 122, 40), (128, 92, 44), (128, 132, 36)]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fluff_shade, outline=INK, width=3)
    for cx, cy, r in [(96, 116, 30), (160, 116, 30), (128, 88, 34), (128, 124, 28)]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fluff)
    finalize(img, "cotton")


def draw_ramie():
    img, d = make_canvas()
    # 交错青绿苎麻茎束与麻纤维丝
    green_dark = (68, 112, 72, 255)
    green_mid = (104, 152, 92, 255)
    fiber = (196, 174, 126, 255)
    for dx in (-26, -12, 2, 16, 30):
        d.line([(106 + dx * 0.6, 206), (128 + dx * 1.1, 56)], fill=green_dark if dx < 0 else green_mid, width=9)
        d.line([(106 + dx * 0.6, 206), (128 + dx * 1.1, 56)], fill=fiber, width=3)
    # 苎麻宽叶
    for lx, ly, rx, ry in [(82, 102, 28, 14), (174, 96, 28, 14), (168, 134, 24, 12)]:
        d.ellipse([lx - rx, ly - ry, lx + rx, ly + ry], fill=green_mid, outline=INK, width=3)
    # 麻绳捆扎
    d.rounded_rectangle([86, 146, 166, 166], radius=6, fill=(168, 132, 78, 255), outline=INK, width=3)
    finalize(img, "ramie")


def draw_plant_dye():
    img, d = make_canvas()
    # 明代草木染钵（茜红 + 蓼蓝 + 紫草三色染汁小瓮）
    pots = [
        (84, 146, (166, 54, 46, 255)),   # 茜红
        (172, 146, (46, 88, 116, 255)),  # 蓼蓝
        (128, 102, (74, 38, 72, 255)),   # 深紫草
    ]
    for cx, cy, col in pots:
        d.ellipse([cx - 42, cy - 12, cx + 42, cy + 44], fill=(122, 106, 92, 255), outline=INK, width=4)
        d.ellipse([cx - 38, cy - 22, cx + 38, cy + 16], fill=(176, 158, 136, 255), outline=INK, width=3)
        d.ellipse([cx - 30, cy - 16, cx + 30, cy + 10], fill=col)
        d.ellipse([cx - 16, cy - 10, cx - 2, cy - 2], fill=(255, 246, 230, 150))
    finalize(img, "plant_dye")


def draw_silkworm():
    img, d = make_canvas()
    # 翠绿桑叶托着三枚玉白蚕茧
    leaf = (76, 136, 84, 255)
    leaf_v = (122, 178, 112, 255)
    d.polygon([(48, 150), (96, 82), (176, 84), (212, 148), (168, 198), (82, 196)], fill=leaf, outline=INK)
    d.line([(56, 150), (202, 146)], fill=leaf_v, width=4)
    # 三枚椭圆玉白蚕茧
    for cx, cy in [(98, 134), (156, 136), (128, 112)]:
        d.ellipse([cx - 32, cy - 22, cx + 32, cy + 22], fill=(246, 242, 228, 255), outline=INK, width=3)
        d.ellipse([cx - 22, cy - 14, cx + 16, cy + 10], fill=(255, 253, 246, 255))
        d.arc([cx - 22, cy - 12, cx + 22, cy + 12], 20, 160, fill=(214, 206, 186, 200), width=2)
    finalize(img, "silkworm")


def draw_raw_silk():
    img, d = make_canvas()
    # 绞成八字结的银白光润生丝束
    silk_shade = (218, 224, 226, 255)
    silk_hi = (250, 252, 252, 255)
    for off, col in [(0, silk_shade), (-4, silk_hi)]:
        d.ellipse([60 + off, 54, 196 + off, 146], outline=col, width=22)
        d.ellipse([60 + off, 110, 196 + off, 202], outline=col, width=22)
    d.ellipse([60, 54, 196, 146], outline=INK, width=3)
    d.ellipse([60, 110, 196, 202], outline=INK, width=3)
    # 丝绞中腰青丝结
    d.rounded_rectangle([88, 112, 168, 144], radius=10, fill=(46, 98, 116, 255), outline=INK, width=3)
    d.line([(96, 122), (160, 122)], fill=(142, 198, 206, 220), width=3)
    finalize(img, "raw_silk")


def draw_gold_thread():
    img, d = make_canvas()
    # 紫檀木线轴缠满赤金丝线
    wood = (110, 56, 38, 255)
    gold_dark = (186, 134, 34, 255)
    gold_mid = (232, 184, 62, 255)
    gold_hi = (254, 228, 126, 255)
    # 上下木轴盘
    d.rounded_rectangle([62, 54, 194, 78], radius=8, fill=wood, outline=INK, width=4)
    d.rounded_rectangle([62, 178, 194, 202], radius=8, fill=wood, outline=INK, width=4)
    # 缠绕金线圆柱
    d.rectangle([80, 78, 176, 178], fill=gold_dark, outline=INK, width=4)
    for y in range(86, 174, 10):
        d.line([(83, y), (173, y + 3)], fill=gold_mid, width=6)
        d.line([(96, y), (138, y + 2)], fill=gold_hi, width=3)
    # 飘出的一缕赤金线尾
    d.arc([158, 126, 222, 198], 260, 120, fill=gold_hi, width=5)
    finalize(img, "gold_thread")


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    print("Generating 8 warehouse gongbi icons...")
    draw_raw_grain()
    draw_grain_food()
    draw_cotton()
    draw_ramie()
    draw_plant_dye()
    draw_silkworm()
    draw_raw_silk()
    draw_gold_thread()
    print("DONE!")


if __name__ == "__main__":
    main()
