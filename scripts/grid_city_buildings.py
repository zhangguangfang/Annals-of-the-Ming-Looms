# -*- coding: utf-8 -*-
"""
《负岳》小地图 1×1 建筑套件（Blender 程序化精模）

所有套件均以「格心为原点、地面为 z=0、正面朝 -Y（导出 Godot 后为 +Z）」制作，
外轮廓控制在 11.4m × 11.4m 以内，严格适配 14m × 14m 的 1×1 地块。
包含 8 种普通营城建筑：县衙、镇岳塔、民居、商铺、农田、百工坊、粮仓、水井。
"""

import math
import bpy
from mathutils import Matrix

from build_3d_nine_zones_map import add_prim, build_curved_roof, make_pbr_mat


# ==============================================================================
# 材质库（统一名称前缀，避免与旧场景材质冲突）
# ==============================================================================
_PALETTE = {
    "stone":        ((0.52, 0.49, 0.43, 1.0), 0.76, 0.02, None, 0.0),
    "stone_light":  ((0.66, 0.62, 0.54, 1.0), 0.68, 0.02, None, 0.0),
    "stone_dark":   ((0.20, 0.22, 0.23, 1.0), 0.62, 0.08, None, 0.0),
    "brick":        ((0.36, 0.23, 0.17, 1.0), 0.80, 0.00, None, 0.0),
    "wall":         ((0.76, 0.71, 0.58, 1.0), 0.82, 0.00, None, 0.0),
    "wall_warm":    ((0.62, 0.52, 0.36, 1.0), 0.82, 0.00, None, 0.0),
    "plaster":      ((0.80, 0.75, 0.62, 1.0), 0.84, 0.00, None, 0.0),
    "timber":       ((0.24, 0.105, 0.06, 1.0), 0.58, 0.04, None, 0.0),
    "red":          ((0.50, 0.105, 0.075, 1.0), 0.48, 0.05, None, 0.0),
    "teal":         ((0.07, 0.25, 0.28, 1.0), 0.40, 0.10, None, 0.0),
    "roof":         ((0.060, 0.110, 0.135, 1.0), 0.40, 0.12, None, 0.0),
    "roof_light":   ((0.090, 0.150, 0.180, 1.0), 0.44, 0.10, None, 0.0),
    "thatch":       ((0.44, 0.32, 0.15, 1.0), 0.86, 0.00, None, 0.0),
    "gold":         ((0.78, 0.58, 0.20, 1.0), 0.30, 0.78, None, 0.0),
    "bronze":       ((0.32, 0.22, 0.10, 1.0), 0.38, 0.70, None, 0.0),
    "iron":         ((0.08, 0.09, 0.10, 1.0), 0.38, 0.35, None, 0.0),
    "glow":         ((1.00, 0.66, 0.28, 1.0), 0.32, 0.00, (1.00, 0.56, 0.20), 3.0),
    "window":       ((0.93, 0.70, 0.38, 1.0), 0.45, 0.00, (1.00, 0.62, 0.28), 2.0),
    "water":        ((0.04, 0.30, 0.34, 1.0), 0.12, 0.25, None, 0.0),
    "soil":         ((0.16, 0.11, 0.07, 1.0), 0.92, 0.00, None, 0.0),
    "crop":         ((0.20, 0.40, 0.11, 1.0), 0.82, 0.00, None, 0.0),
    "leaf_dark":    ((0.055, 0.18, 0.09, 1.0), 0.86, 0.00, None, 0.0),
    "leaf_light":   ((0.20, 0.36, 0.13, 1.0), 0.84, 0.00, None, 0.0),
    "blossom":      ((0.78, 0.46, 0.42, 1.0), 0.82, 0.00, None, 0.0),
    "cloth_teal":   ((0.07, 0.29, 0.32, 1.0), 0.82, 0.00, None, 0.0),
    "cloth_cream":  ((0.78, 0.72, 0.56, 1.0), 0.84, 0.00, None, 0.0),
    "cloth_red":    ((0.50, 0.09, 0.07, 1.0), 0.78, 0.00, None, 0.0),
    "ceramic":      ((0.10, 0.24, 0.35, 1.0), 0.25, 0.10, None, 0.0),
    "ink":          ((0.04, 0.045, 0.05, 1.0), 0.60, 0.00, None, 0.0),
}

_MATS = None


def get_kit_materials():
    global _MATS
    if _MATS is not None:
        return _MATS
    mats = {}
    for key, (col, rough, metal, emi, strength) in _PALETTE.items():
        name = "Mat_Kit_" + "_".join(p.capitalize() for p in key.split("_"))
        mats[key] = make_pbr_mat(
            name, base_color=col, roughness=rough, metallic=metal,
            emission_color=emi, emission_strength=strength,
        )
    _MATS = mats
    return mats


# ==============================================================================
# 基础构件
# ==============================================================================
def _box(objs, col, name, mat, loc, size, rot=(0.0, 0.0, 0.0)):
    ob = add_prim("box", name, col, mat, loc=loc, rot=rot, scale=size)
    objs.append(ob)
    return ob


def _cyl(objs, col, name, mat, loc, r1, r2, depth, segs=16, rot=(0.0, 0.0, 0.0), smooth=False):
    ob = add_prim("cyl", name, col, mat, loc=loc, rot=rot, r1=r1, r2=r2, depth=depth, segments=segs, smooth=smooth)
    objs.append(ob)
    return ob


def _sphere(objs, col, name, mat, loc, size, u=12, v=8):
    ob = add_prim("sphere", name, col, mat, loc=loc, scale=size, u=u, v=v, smooth=True)
    objs.append(ob)
    return ob


def _torus(objs, col, name, mat, loc, R, r, rot=(0.0, 0.0, 0.0), segments=24, sides=8):
    ob = add_prim("torus", name, col, mat, loc=loc, rot=rot, R=R, r=r, segments=segments, sides=sides)
    objs.append(ob)
    return ob


def _roof(objs, col, name, mats, loc, width, depth, roof_h, overhang, tile="roof", oct_roof=False, rot_z=0.0):
    ob = build_curved_roof(
        name, col, mats[tile], mats["gold"], loc=loc,
        width=width, depth=depth, roof_h=roof_h, overhang=overhang,
        rot_z=rot_z, oct_roof=oct_roof,
    )
    objs.append(ob)
    return ob


def _lantern(objs, col, name, mats, loc, s=0.24):
    x, y, z = loc
    _cyl(objs, col, name + "_Top", mats["timber"], (x, y, z + s * 0.62), s * 0.42, s * 0.42, 0.08, segs=10)
    _sphere(objs, col, name + "_Glow", mats["glow"], (x, y, z), (s, s, s * 1.22), u=10, v=7)
    _cyl(objs, col, name + "_Bottom", mats["timber"], (x, y, z - s * 0.62), s * 0.32, s * 0.32, 0.06, segs=10)


def _tree(objs, col, name, mats, loc, h=3.0, spread=1.25, leaf="leaf_dark", accent=None, seed=0):
    x, y, z = loc
    _cyl(objs, col, name + "_Trunk", mats["timber"], (x, y, z + h * 0.30), 0.16, 0.10, h * 0.60, segs=8)
    _sphere(objs, col, name + "_CrownA", mats[leaf], (x, y, z + h * 0.78), (spread, spread * 0.92, h * 0.33), u=12, v=8)
    _sphere(objs, col, name + "_CrownB", mats[leaf], (x - spread * 0.55, y + spread * 0.18, z + h * 0.63), (spread * 0.62, spread * 0.58, h * 0.23), u=10, v=7)
    _sphere(objs, col, name + "_CrownC", mats[leaf], (x + spread * 0.52, y - spread * 0.15, z + h * 0.66), (spread * 0.58, spread * 0.56, h * 0.22), u=10, v=7)
    if accent:
        ox = spread * 0.42 if seed % 2 == 0 else -spread * 0.45
        _sphere(objs, col, name + "_AccentA", mats[accent], (x + ox, y - spread * 0.35, z + h * 0.82), (spread * 0.34, spread * 0.30, h * 0.13), u=8, v=6)
        _sphere(objs, col, name + "_AccentB", mats[accent], (x - ox * 0.7, y + spread * 0.22, z + h * 0.72), (spread * 0.28, spread * 0.25, h * 0.11), u=8, v=6)


def _window(objs, col, name, mats, loc, w, h, facing="S", frame=0.12):
    """带木框的暖光窗。facing: S(-Y), N(+Y), E(+X), W(-X)"""
    x, y, z = loc
    if facing in ("S", "N"):
        sgn = -1.0 if facing == "S" else 1.0
        _box(objs, col, name + "_Frame", mats["timber"], (x, y, z), (w + frame * 2, 0.12, h + frame * 2))
        _box(objs, col, name + "_Glow", mats["window"], (x, y + sgn * 0.065, z), (w, 0.05, h))
        _box(objs, col, name + "_MullV", mats["timber"], (x, y + sgn * 0.085, z), (0.07, 0.04, h))
        _box(objs, col, name + "_MullH", mats["timber"], (x, y + sgn * 0.085, z), (w, 0.04, 0.07))
    else:
        sgn = 1.0 if facing == "E" else -1.0
        _box(objs, col, name + "_Frame", mats["timber"], (x, y, z), (0.12, w + frame * 2, h + frame * 2))
        _box(objs, col, name + "_Glow", mats["window"], (x + sgn * 0.065, y, z), (0.05, w, h))
        _box(objs, col, name + "_MullV", mats["timber"], (x + sgn * 0.085, y, z), (0.04, 0.07, h))
        _box(objs, col, name + "_MullH", mats["timber"], (x + sgn * 0.085, y, z), (0.04, w, 0.07))


def finish_kit(name, col, objs, origin=(0.0, 0.0, 0.0), rot_z=0.0):
    """把同一建筑的所有零件挂到根 Empty 下，根原点落在格心地面。"""
    root = bpy.data.objects.new(name, None)
    col.objects.link(root)
    for ob in objs:
        ob.parent = root
        ob.matrix_parent_inverse = Matrix.Identity(4)
    root.empty_display_size = 0.8
    root.location = origin
    root.rotation_euler = (0.0, 0.0, rot_z)
    return root


# ==============================================================================
# 1. 民居 Kit_Residence —— 一进小院：门楼、影壁小院、正房三间、院树
# ==============================================================================
def build_kit_residence(col, prefix, mats, origin=(0, 0, 0), rot_z=0.0):
    objs = []
    N = prefix
    _box(objs, col, N + "_Plinth", mats["stone"], (0, 0, 0.19), (11.4, 11.4, 0.38))
    _box(objs, col, N + "_PlinthInlay", mats["stone_light"], (0, 0, 0.41), (10.65, 10.65, 0.06))
    z0 = 0.44
    # 正房三间
    _box(objs, col, N + "_HallFooting", mats["stone_dark"], (0, 1.35, z0 + 0.22), (7.9, 5.5, 0.44))
    _box(objs, col, N + "_HallWall", mats["wall"], (0, 1.35, z0 + 2.15), (7.4, 5.0, 3.9))
    _box(objs, col, N + "_HallBrickSkirt", mats["brick"], (0, 1.35, z0 + 0.55), (7.48, 5.08, 0.55))
    for i, x in enumerate((-3.62, -1.25, 1.25, 3.62)):
        _box(objs, col, N + f"_FrontCol_{i}", mats["red"], (x, -1.22, z0 + 2.05), (0.28, 0.28, 4.1))
        _box(objs, col, N + f"_FrontColBase_{i}", mats["stone"], (x, -1.22, z0 + 0.22), (0.46, 0.46, 0.3))
    _box(objs, col, N + "_FrontLintel", mats["timber"], (0, -1.20, z0 + 3.92), (7.7, 0.34, 0.36))
    _box(objs, col, N + "_FrontBeamLow", mats["timber"], (0, -1.20, z0 + 0.38), (7.5, 0.30, 0.30))
    # 朱门与暖光门缝
    _box(objs, col, N + "_DoorFrame", mats["timber"], (0, -1.21, z0 + 1.68), (2.1, 0.14, 3.05))
    _box(objs, col, N + "_DoorL", mats["red"], (-0.46, -1.30, z0 + 1.62), (0.86, 0.08, 2.72))
    _box(objs, col, N + "_DoorR", mats["red"], (0.46, -1.30, z0 + 1.62), (0.86, 0.08, 2.72))
    _box(objs, col, N + "_DoorGlow", mats["glow"], (0, -1.35, z0 + 1.62), (0.08, 0.04, 2.55))
    for sx in (-0.46, 0.46):
        _sphere(objs, col, N + f"_DoorKnob_{sx}", mats["gold"], (sx * 0.55, -1.36, z0 + 1.55), (0.07, 0.04, 0.07), u=8, v=6)
    for i, x in enumerate((-2.45, 2.45)):
        _window(objs, col, N + f"_FrontWin_{i}", mats, (x, -1.24, z0 + 2.35), 1.35, 1.25, facing="S")
    _roof(objs, col, N + "_MainRoof", mats, (0, 1.30, z0 + 4.10), 8.4, 6.2, 2.5, 0.8, tile="roof")
    for i, sx in enumerate((-3.95, 3.95)):
        _sphere(objs, col, N + f"_RoofFinial_{i}", mats["gold"], (sx, 1.30, z0 + 4.10 + 2.5 + 0.22), (0.25, 0.25, 0.36), u=8, v=6)
    # 前院院墙 + 瓦顶
    for i, sx in enumerate((-1, 1)):
        _box(objs, col, N + f"_CourtWall_{i}", mats["wall"], (sx * 4.55, -3.52, z0 + 0.86), (2.0, 3.3, 1.72))
        _box(objs, col, N + f"_CourtWallSkirt_{i}", mats["brick"], (sx * 4.55, -3.52, z0 + 0.35), (2.06, 3.36, 0.45))
        _box(objs, col, N + f"_CourtWallCap_{i}", mats["roof"], (sx * 4.55, -3.52, z0 + 1.80), (2.34, 3.56, 0.2))
        _box(objs, col, N + f"_CourtWallCapRidge_{i}", mats["roof_light"], (sx * 4.55, -3.52, z0 + 1.93), (0.28, 3.62, 0.12))
        _box(objs, col, N + f"_SideWall_{i}", mats["wall"], (sx * 5.15, 2.0, z0 + 0.82), (0.24, 2.8, 1.64))
    # 院门
    for i, sx in enumerate((-1, 1)):
        _box(objs, col, N + f"_GatePost_{i}", mats["red"], (sx * 1.55, -5.12, z0 + 1.28), (0.34, 0.34, 2.56))
        _box(objs, col, N + f"_GatePostBase_{i}", mats["stone"], (sx * 1.55, -5.12, z0 + 0.24), (0.52, 0.52, 0.4))
        _box(objs, col, N + f"_GateLeaf_{i}", mats["red"], (sx * 0.74, -5.12, z0 + 1.22), (1.2, 0.10, 2.28))
    _box(objs, col, N + "_GateLintel", mats["timber"], (0, -5.12, z0 + 2.42), (3.9, 0.38, 0.34))
    _box(objs, col, N + "_GatePlaque", mats["gold"], (0, -5.33, z0 + 2.42), (1.5, 0.06, 0.36))
    _roof(objs, col, N + "_GateRoof", mats, (0, -5.10, z0 + 2.68), 3.3, 1.35, 0.66, 0.36, tile="roof_light")
    # 灯笼、院树、石径、陶缸
    for i, sx in enumerate((-1.35, 1.35)):
        _lantern(objs, col, N + f"_DoorLantern_{i}", mats, (sx, -1.62, z0 + 3.35), 0.25)
    _box(objs, col, N + "_GardenPath", mats["stone_light"], (0, -3.22, z0 + 0.07), (2.1, 3.6, 0.10))
    _tree(objs, col, N + "_CourtTree", mats, (-4.25, -3.35, z0 + 0.04), h=2.9, spread=1.15, leaf="leaf_light", accent="blossom", seed=1)
    _cyl(objs, col, N + "_Jar", mats["ceramic"], (4.35, -2.2, z0 + 0.42), 0.38, 0.5, 0.84, segs=12, smooth=True)
    _sphere(objs, col, N + "_JarShrub", mats["leaf_light"], (4.35, -2.2, z0 + 1.20), (0.55, 0.55, 0.62), u=10, v=7)
    return finish_kit(N, col, objs, origin, rot_z)


# ==============================================================================
# 2. 商铺 Kit_Shop —— 两层临街铺面：彩棚、柜台、货品、二层挑廊与酒旗
# ==============================================================================
def build_kit_shop(col, prefix, mats, origin=(0, 0, 0), rot_z=0.0):
    objs = []
    N = prefix
    _box(objs, col, N + "_Plinth", mats["stone"], (0, 0, 0.19), (11.4, 11.4, 0.38))
    _box(objs, col, N + "_PlinthInlay", mats["stone_light"], (0, 0, 0.41), (10.9, 10.9, 0.06))
    z0 = 0.44
    # 一层铺面
    _box(objs, col, N + "_GroundWall", mats["wall"], (0, 1.10, z0 + 1.80), (8.0, 5.2, 3.6))
    _box(objs, col, N + "_GroundSkirt", mats["brick"], (0, 1.10, z0 + 0.5), (8.08, 5.28, 0.55))
    _box(objs, col, N + "_ShopFrontBacking", mats["window"], (0, -1.53, z0 + 2.0), (7.4, 0.08, 2.5))
    for i, x in enumerate((-3.9, -2.0, 0.0, 2.0, 3.9)):
        _box(objs, col, N + f"_ShopCol_{i}", mats["red"], (x, -1.68, z0 + 1.82), (0.3, 0.3, 3.7))
        _box(objs, col, N + f"_ShopColBase_{i}", mats["stone"], (x, -1.68, z0 + 0.22), (0.48, 0.48, 0.3))
    _box(objs, col, N + "_ShopLintel", mats["timber"], (0, -1.66, z0 + 3.60), (8.3, 0.36, 0.4))
    # 柜台与货品
    _box(objs, col, N + "_Counter", mats["timber"], (0, -2.45, z0 + 0.64), (7.6, 1.25, 1.28))
    _box(objs, col, N + "_CounterTop", mats["stone_light"], (0, -2.45, z0 + 1.32), (7.9, 1.42, 0.12))
    goods = [(-2.7, "ceramic"), (-1.8, "gold"), (-0.9, "cloth_red"), (0.2, "ceramic"), (1.3, "gold"), (2.5, "cloth_teal")]
    for i, (gx, gk) in enumerate(goods):
        _box(objs, col, N + f"_GoodsBox_{i}", mats[gk], (gx, -2.42, z0 + 1.55), (0.52, 0.5, 0.34))
        _sphere(objs, col, N + f"_GoodsTop_{i}", mats[gk], (gx, -2.42, z0 + 1.78), (0.22, 0.22, 0.16), u=8, v=6)
    # 彩条布棚（前倾）
    stripe_x = [-3.3, -2.2, -1.1, 0.0, 1.1, 2.2, 3.3]
    for i, sx in enumerate(stripe_x):
        mat = mats["cloth_teal"] if i % 2 == 0 else mats["cloth_cream"]
        _box(objs, col, N + f"_Awning_{i}", mat, (sx, -3.18, z0 + 3.14), (1.08, 2.9, 0.10), rot=(math.radians(11), 0, 0))
    _box(objs, col, N + "_AwningValance", mats["cloth_teal"], (0, -4.58, z0 + 2.72), (8.7, 0.08, 0.32))
    for i, sx in enumerate((-3.9, 3.9)):
        _box(objs, col, N + f"_AwningPole_{i}", mats["timber"], (sx, -4.45, z0 + 1.65), (0.14, 0.14, 2.75))
    # 招牌
    _box(objs, col, N + "_SignFrame", mats["timber"], (0, -1.88, z0 + 4.45), (4.4, 0.26, 1.08))
    _box(objs, col, N + "_SignPlaque", mats["gold"], (0, -2.02, z0 + 4.45), (3.75, 0.08, 0.72))
    _box(objs, col, N + "_SignField", mats["ink"], (0, -2.07, z0 + 4.45), (3.3, 0.05, 0.48))
    for i, sx in enumerate((-0.95, 0.0, 0.95)):
        _box(objs, col, N + f"_SignGlyph_{i}", mats["gold"], (sx, -2.105, z0 + 4.45), (0.34, 0.03, 0.3))
    # 二层楼阁与挑廊
    _box(objs, col, N + "_UpperFloorSlab", mats["timber"], (0, 1.10, z0 + 3.86), (7.8, 5.3, 0.3))
    _box(objs, col, N + "_UpperWall", mats["wall"], (0, 1.30, z0 + 5.18), (7.0, 4.6, 2.5))
    _box(objs, col, N + "_BalconyDeck", mats["timber"], (0, -1.65, z0 + 4.02), (7.8, 2.4, 0.22))
    _box(objs, col, N + "_BalconyRailTop", mats["red"], (0, -2.72, z0 + 5.02), (7.8, 0.16, 0.14))
    _box(objs, col, N + "_BalconyRailMid", mats["red"], (0, -2.72, z0 + 4.55), (7.8, 0.10, 0.08))
    for i in range(7):
        rx = -3.75 + i * 1.25
        _box(objs, col, N + f"_BalconyPost_{i}", mats["red"], (rx, -2.72, z0 + 4.52), (0.13, 0.13, 1.05))
    for i, wx in enumerate((-2.3, 0.0, 2.3)):
        _window(objs, col, N + f"_UpperWin_{i}", mats, (wx, -1.02, z0 + 5.25), 1.55, 1.3, facing="S")
    _box(objs, col, N + "_UpperBeam", mats["timber"], (0, -1.05, z0 + 6.38), (7.3, 0.28, 0.3))
    _roof(objs, col, N + "_MainRoof", mats, (0, 1.25, z0 + 6.52), 7.9, 5.3, 2.15, 0.85, tile="roof")
    for i, sx in enumerate((-3.75, 3.75)):
        _sphere(objs, col, N + f"_RoofFinial_{i}", mats["gold"], (sx, 1.25, z0 + 6.52 + 2.15 + 0.22), (0.24, 0.24, 0.34), u=8, v=6)
    # 灯笼与酒旗
    for i, sx in enumerate((-2.9, 2.9)):
        _lantern(objs, col, N + f"_AwningLantern_{i}", mats, (sx, -4.25, z0 + 2.48), 0.25)
    _cyl(objs, col, N + "_FlagPole", mats["timber"], (4.65, -3.75, z0 + 2.55), 0.09, 0.07, 5.1, segs=8)
    _box(objs, col, N + "_FlagCloth", mats["cloth_red"], (4.14, -3.75, z0 + 3.85), (1.05, 0.06, 2.15))
    _box(objs, col, N + "_FlagGoldBand", mats["gold"], (4.14, -3.79, z0 + 4.82), (1.09, 0.04, 0.14))
    _box(objs, col, N + "_FlagGlyph", mats["cloth_cream"], (4.14, -3.80, z0 + 3.9), (0.38, 0.03, 0.5))
    # 门前货箱与竹筐
    for i, (cx, cy, cs, cz) in enumerate([(4.25, -2.45, 0.85, 0.44), (4.28, -2.42, 0.62, 1.25), (-4.2, -3.0, 0.78, 0.44)]):
        _box(objs, col, N + f"_Crate_{i}", mats["timber"], (cx, cy, z0 + cz + cs * 0.5), (cs, cs, cs))
    _cyl(objs, col, N + "_BasketA", mats["thatch"], (-4.25, -2.15, z0 + 0.5), 0.42, 0.52, 0.65, segs=12, smooth=True)
    _sphere(objs, col, N + "_BasketFruit", mats["gold"], (-4.25, -2.15, z0 + 0.88), (0.42, 0.42, 0.2), u=10, v=6)
    _box(objs, col, N + "_FrontMat", mats["cloth_teal"], (0.4, -4.15, z0 + 0.05), (3.0, 1.1, 0.06))
    return finish_kit(N, col, objs, origin, rot_z)


# ==============================================================================
# 3. 农田 Kit_Farm —— 水旱相间田垄、稻禾、木栅、稻草人与引水竹渠
# ==============================================================================
def build_kit_farm(col, prefix, mats, origin=(0, 0, 0), rot_z=0.0):
    objs = []
    N = prefix
    _box(objs, col, N + "_Base", mats["stone_dark"], (0, 0, 0.14), (11.4, 11.4, 0.28))
    _box(objs, col, N + "_SoilBed", mats["soil"], (0, 0, 0.39), (10.25, 10.25, 0.22))
    # 四周石埂
    for i, (cx, cy, sx, sy) in enumerate([(0, -5.45, 11.3, 0.42), (0, 5.45, 11.3, 0.42), (-5.45, 0, 0.42, 10.5), (5.45, 0, 0.42, 10.5)]):
        _box(objs, col, N + f"_Curb_{i}", mats["stone"], (cx, cy, 0.42), (sx, sy, 0.58))
    # 3 条蓄水沟 + 4 条田垄
    ridges = [-3.62, -1.21, 1.21, 3.62]
    water_y = [-2.42, 0.0, 2.42]
    for i, wy in enumerate(water_y):
        _box(objs, col, N + f"_WaterFurrow_{i}", mats["water"], (0, wy, 0.52), (9.7, 0.82, 0.08))
        _box(objs, col, N + f"_FurrowMud_{i}", mats["soil"], (0, wy, 0.47), (9.75, 1.0, 0.06))
    for ri, ry in enumerate(ridges):
        _box(objs, col, N + f"_Ridge_{ri}", mats["soil"], (0, ry, 0.61), (9.7, 1.08, 0.3))
        for ci, cx in enumerate((-3.9, -2.6, -1.3, 0.0, 1.3, 2.6, 3.9)):
            # 每丛三束稻禾（低面数小锥体），行列整齐体现 1×1 田块
            for k, (ox, oy, lean) in enumerate([(-0.2, 0.0, -0.18), (0.0, -0.15, 0.0), (0.22, 0.08, 0.2)]):
                _cyl(objs, col, N + f"_Rice_{ri}_{ci}_{k}", mats["crop"] if (ci + k) % 3 else mats["leaf_light"],
                     (cx + ox, ry + oy, 0.98), 0.16, 0.02, 0.66, segs=5, rot=(math.radians(lean * 40), math.radians(lean * 60), 0))
    # 木栅栏（四边，前留入口）
    for side, (sx, sy) in enumerate([("N", 5.12), ("E", 5.12), ("W", -5.12)]):
        if side == 0:
            for i in range(6):
                px = -4.8 + i * 1.92
                _box(objs, col, N + f"_FencePost_N_{i}", mats["timber"], (px, 5.20, 0.92), (0.16, 0.16, 1.1))
            _box(objs, col, N + "_FenceRail_N1", mats["timber"], (0, 5.20, 1.22), (9.9, 0.11, 0.12))
            _box(objs, col, N + "_FenceRail_N2", mats["timber"], (0, 5.20, 0.82), (9.9, 0.11, 0.12))
        else:
            for i in range(5):
                py = -4.0 + i * 2.0
                _box(objs, col, N + f"_FencePost_{sx}_{i}", mats["timber"], (sy, py, 0.86), (0.15, 0.15, 1.0))
            _box(objs, col, N + f"_FenceRail_{sx}_1", mats["timber"], (sy, 0, 1.14), (0.11, 8.9, 0.11))
            _box(objs, col, N + f"_FenceRail_{sx}_2", mats["timber"], (sy, 0, 0.77), (0.11, 8.9, 0.11))
    for i, px in enumerate((-4.8, -1.2, 2.4, 4.8)):
        _box(objs, col, N + f"_FencePost_S_{i}", mats["timber"], (px, -5.20, 0.86), (0.16, 0.16, 1.0))
    _box(objs, col, N + "_FenceRail_SW", mats["timber"], (-3.55, -5.20, 1.10), (2.55, 0.11, 0.11))
    _box(objs, col, N + "_FenceRail_SE", mats["timber"], (3.60, -5.20, 1.10), (2.45, 0.11, 0.11))
    # 稻草人
    _cyl(objs, col, N + "_ScarecrowPole", mats["timber"], (-3.55, 2.55, 1.72), 0.10, 0.08, 2.6, segs=8)
    _box(objs, col, N + "_ScarecrowArm", mats["timber"], (-3.55, 2.55, 2.32), (1.65, 0.1, 0.1))
    _box(objs, col, N + "_ScarecrowTunic", mats["red"], (-3.55, 2.55, 2.12), (0.9, 0.28, 0.86))
    _box(objs, col, N + "_ScarecrowSleeveL", mats["red"], (-4.22, 2.55, 2.25), (0.5, 0.24, 0.30))
    _box(objs, col, N + "_ScarecrowSleeveR", mats["red"], (-2.88, 2.55, 2.25), (0.5, 0.24, 0.30))
    _sphere(objs, col, N + "_ScarecrowHead", mats["thatch"], (-3.55, 2.55, 2.86), (0.29, 0.29, 0.31), u=10, v=6)
    _cyl(objs, col, N + "_ScarecrowHat", mats["thatch"], (-3.55, 2.55, 3.08), 0.56, 0.05, 0.34, segs=12)
    # 竹制引水渠与前石槽
    _cyl(objs, col, N + "_BambooPipe", mats["thatch"], (2.6, -4.95, 0.92), 0.16, 0.16, 1.9, segs=8, rot=(math.radians(90), 0, 0))
    _box(objs, col, N + "_InletStone", mats["stone"], (2.6, -5.42, 0.48), (1.1, 0.5, 0.36))
    _box(objs, col, N + "_InletWater", mats["water"], (2.6, -4.35, 0.58), (0.32, 1.08, 0.06))
    # 竹筐、谷物蓝与木牌
    _cyl(objs, col, N + "_GrainBasket", mats["thatch"], (4.2, -4.2, 0.82), 0.36, 0.46, 0.62, segs=12, smooth=True)
    _sphere(objs, col, N + "_GrainHeap", mats["gold"], (4.2, -4.2, 1.14), (0.38, 0.38, 0.2), u=10, v=6)
    _box(objs, col, N + "_FieldSignPost", mats["timber"], (-4.65, -4.35, 1.2), (0.12, 0.12, 1.8))
    _box(objs, col, N + "_FieldSign", mats["wall_warm"], (-4.65, -4.32, 2.0), (1.0, 0.10, 0.62))
    return finish_kit(N, col, objs, origin, rot_z)


# ==============================================================================
# 4. 百工坊 Kit_Workshop —— 敞棚工坊：砖砌锻炉烟囱、铁砧、木料、水槽与工具架
# ==============================================================================
def build_kit_workshop(col, prefix, mats, origin=(0, 0, 0), rot_z=0.0):
    objs = []
    N = prefix
    _box(objs, col, N + "_Plinth", mats["stone"], (0, 0, 0.2), (11.4, 11.4, 0.4))
    _box(objs, col, N + "_PlinthInlay", mats["stone_dark"], (0, 0, 0.43), (10.7, 10.7, 0.06))
    z0 = 0.46
    # 敞棚木柱与后墙
    for i, (px, py) in enumerate([(-4.0, -2.9), (-1.3, -2.9), (1.3, -2.9), (4.0, -2.9), (-4.0, 2.8), (-1.3, 2.8), (1.3, 2.8), (4.0, 3.0)]):
        _box(objs, col, N + f"_ShedPost_{i}", mats["timber"], (px, py, z0 + 1.9), (0.28, 0.28, 3.8))
        _box(objs, col, N + f"_ShedPostBase_{i}", mats["stone"], (px, py, z0 + 0.2), (0.45, 0.45, 0.28))
    _box(objs, col, N + "_BackWall", mats["brick"], (0, 3.25, z0 + 1.8), (8.2, 0.36, 3.6))
    _box(objs, col, N + "_BackWallCap", mats["stone_dark"], (0, 3.25, z0 + 3.66), (8.5, 0.5, 0.2))
    _box(objs, col, N + "_SideWallW", mats["wall_warm"], (-4.1, 0.9, z0 + 1.6), (0.28, 4.0, 3.2))
    _box(objs, col, N + "_SideWallE_Low", mats["brick"], (4.1, 1.4, z0 + 1.15), (0.3, 3.0, 2.3))
    _box(objs, col, N + "_FrontBeam", mats["timber"], (0, -2.9, z0 + 3.68), (8.7, 0.32, 0.36))
    _box(objs, col, N + "_BackBeam", mats["timber"], (0, 3.0, z0 + 3.68), (8.7, 0.32, 0.36))
    # 敞棚大屋顶
    _roof(objs, col, N + "_ShedRoof", mats, (0, 0.15, z0 + 3.88), 8.8, 6.6, 2.05, 0.85, tile="roof")
    for i, sx in enumerate((-4.2, 4.2)):
        _sphere(objs, col, N + f"_RoofFinial_{i}", mats["gold"], (sx, 0.15, z0 + 3.88 + 2.05 + 0.22), (0.23, 0.23, 0.32), u=8, v=6)
    # 砖砌锻炉与烟囱
    _box(objs, col, N + "_ForgeBase", mats["stone_dark"], (3.15, 1.9, z0 + 0.35), (2.8, 2.8, 0.7))
    _box(objs, col, N + "_ForgeBody", mats["brick"], (3.15, 1.9, z0 + 1.75), (2.3, 2.4, 2.1))
    _box(objs, col, N + "_ForgeMouthFrame", mats["iron"], (3.15, 0.68, z0 + 1.65), (1.35, 0.16, 1.25))
    _box(objs, col, N + "_ForgeFire", mats["glow"], (3.15, 0.58, z0 + 1.62), (0.92, 0.07, 0.86))
    _box(objs, col, N + "_ForgeHood", mats["iron"], (3.15, 1.9, z0 + 2.95), (2.5, 2.6, 0.26))
    _box(objs, col, N + "_Chimney", mats["brick"], (3.62, 2.62, z0 + 4.85), (0.95, 0.95, 3.8))
    _box(objs, col, N + "_ChimneyBandA", mats["stone_dark"], (3.62, 2.62, z0 + 5.45), (1.12, 1.12, 0.22))
    _box(objs, col, N + "_ChimneyCap", mats["stone_dark"], (3.62, 2.62, z0 + 6.82), (1.25, 1.25, 0.24))
    # 工作台、铁砧与工具
    _box(objs, col, N + "_WorkbenchTop", mats["timber"], (-1.6, -2.2, z0 + 1.02), (3.8, 1.45, 0.22))
    for i, (bx, by) in enumerate([(-3.35, -2.78), (-0.15, -2.78), (-3.35, -1.62), (-0.15, -1.62)]):
        _box(objs, col, N + f"_WorkbenchLeg_{i}", mats["timber"], (bx, by, z0 + 0.48), (0.2, 0.2, 0.96))
    _box(objs, col, N + "_AnvilBase", mats["timber"], (-1.95, -2.2, z0 + 1.3), (0.85, 0.7, 0.36))
    _box(objs, col, N + "_AnvilBody", mats["iron"], (-1.95, -2.2, z0 + 1.6), (0.95, 0.46, 0.3))
    _box(objs, col, N + "_AnvilHorn", mats["iron"], (-1.28, -2.2, z0 + 1.62), (0.5, 0.22, 0.18))
    _box(objs, col, N + "_HammerHandle", mats["timber"], (-1.2, -2.05, z0 + 1.86), (0.9, 0.08, 0.08), rot=(0, 0, 0.25))
    _box(objs, col, N + "_HammerHead", mats["iron"], (-0.78, -1.94, z0 + 1.9), (0.28, 0.2, 0.2))
    # 待加工木料与小件
    for i, (lx, ly, ang, lr) in enumerate([(0.9, -2.05, 0.05, 0.0), (0.95, -2.38, -0.06, 0.0), (0.92, -2.2, 0.0, 0.42)]):
        _cyl(objs, col, N + f"_Plank_{i}", mats["wall_warm"], (lx, ly, z0 + 1.22 + lr), 0.16, 0.16, 1.85, segs=10, rot=(math.radians(90), 0, math.radians(90) + ang), smooth=True)
    # 原木堆（西侧）
    _cyl(objs, col, N + "_LogA", mats["timber"], (-3.35, 1.95, z0 + 0.36), 0.30, 0.30, 2.3, segs=10, rot=(0, math.radians(90), 0), smooth=True)
    _cyl(objs, col, N + "_LogB", mats["timber"], (-3.35, 1.95, z0 + 0.92), 0.28, 0.28, 2.3, segs=10, rot=(0, math.radians(90), 0.08), smooth=True)
    _cyl(objs, col, N + "_LogC", mats["wall_warm"], (-3.35, 1.32, z0 + 0.36), 0.27, 0.27, 2.1, segs=10, rot=(0, math.radians(90), -0.04), smooth=True)
    for i, lx in enumerate((-4.25, -3.35, -2.45)):
        _cyl(objs, col, N + f"_LogEnd_{i}", mats["wall_warm"], (lx, 1.95, z0 + 0.36), 0.24, 0.24, 0.06, segs=10, rot=(0, math.radians(90), 0))
    # 淬火水槽与木桶
    _box(objs, col, N + "_QuenchTrough", mats["timber"], (4.2, -2.2, z0 + 0.38), (1.55, 2.25, 0.72))
    _box(objs, col, N + "_QuenchWater", mats["water"], (4.2, -2.2, z0 + 0.72), (1.2, 1.9, 0.08))
    _cyl(objs, col, N + "_Bucket", mats["timber"], (4.2, -3.55, z0 + 0.38), 0.34, 0.42, 0.64, segs=12, smooth=True)
    # 工具挂架（后墙）
    _box(objs, col, N + "_ToolRail", mats["timber"], (-1.6, 3.02, z0 + 2.6), (3.6, 0.12, 0.14))
    for i, tx in enumerate((-2.9, -2.2, -1.5, -0.8)):
        _box(objs, col, N + f"_ToolShaft_{i}", mats["timber"], (tx, 2.95, z0 + 2.2), (0.08, 0.08, 0.75))
        _box(objs, col, N + f"_ToolHead_{i}", mats["iron"], (tx, 2.95, z0 + 1.83), (0.34, 0.14, 0.2))
    _lantern(objs, col, N + "_LanternA", mats, (-3.2, -3.1, z0 + 3.35), 0.26)
    _lantern(objs, col, N + "_LanternB", mats, (0.4, -3.1, z0 + 3.35), 0.26)
    return finish_kit(N, col, objs, origin, rot_z)


# ==============================================================================
# 5. 粮仓 Kit_Granary —— 双圆囤：石基、彩绘仓身、双层草顶、粮袋与晒簟
# ==============================================================================
def build_kit_granary(col, prefix, mats, origin=(0, 0, 0), rot_z=0.0):
    objs = []
    N = prefix
    _box(objs, col, N + "_Plinth", mats["stone"], (0, 0, 0.25), (11.4, 11.4, 0.5))
    _box(objs, col, N + "_PlinthInlay", mats["stone_light"], (0, 0, 0.53), (10.7, 10.7, 0.06))
    z0 = 0.56

    def round_granary(tag, cx, cy, base_r, body_h, roof_r, roof_h, door_w):
        _cyl(objs, col, N + f"_{tag}_Base", mats["stone_dark"], (cx, cy, z0 + 0.28), base_r + 0.25, base_r + 0.32, 0.56, segs=8)
        _cyl(objs, col, N + f"_{tag}_Body", mats["wall_warm"], (cx, cy, z0 + 0.56 + body_h * 0.5), base_r, base_r * 0.95, body_h, segs=16, smooth=True)
        _cyl(objs, col, N + f"_{tag}_Skirt", mats["brick"], (cx, cy, z0 + 0.76), base_r + 0.04, base_r + 0.04, 0.42, segs=16, smooth=True)
        for bi, bz in enumerate((0.36, 0.68)):
            rr = base_r * (1.01 - bi * 0.045)
            _torus(objs, col, N + f"_{tag}_Band_{bi}", mats["timber"], (cx, cy, z0 + 0.56 + body_h * bz), rr, 0.075, segments=24, sides=6)
        _cyl(objs, col, N + f"_{tag}_EaveAnnulus", mats["timber"], (cx, cy, z0 + 0.56 + body_h + 0.02), roof_r + 0.1, roof_r * 0.94, 0.2, segs=16, smooth=True)
        # 双层草顶
        _cyl(objs, col, N + f"_{tag}_RoofLower", mats["thatch"], (cx, cy, z0 + 0.56 + body_h + 0.24 + roof_h * 0.26), roof_r, roof_r * 0.64, roof_h * 0.58, segs=16, smooth=True)
        _cyl(objs, col, N + f"_{tag}_RoofUpper", mats["thatch"], (cx, cy, z0 + 0.56 + body_h + 0.24 + roof_h * 0.66), roof_r * 0.68, 0.16, roof_h * 0.62, segs=16, smooth=True)
        _cyl(objs, col, N + f"_{tag}_RoofRing", mats["gold"], (cx, cy, z0 + 0.56 + body_h + 0.24 + roof_h * 0.44), roof_r * 0.66, roof_r * 0.66, 0.12, segs=16, smooth=True)
        _sphere(objs, col, N + f"_{tag}_ApexPearl", mats["gold"], (cx, cy, z0 + 0.56 + body_h + 0.24 + roof_h * 0.99), (0.24, 0.24, 0.32), u=8, v=6)
        # 前门与雨棚
        dy = cy - base_r + 0.03
        _box(objs, col, N + f"_{tag}_DoorFrame", mats["timber"], (cx, dy - 0.06, z0 + 0.56 + 1.18), (door_w + 0.32, 0.18, 2.28))
        _box(objs, col, N + f"_{tag}_DoorLeaf", mats["red"], (cx, dy - 0.17, z0 + 0.56 + 1.16), (door_w, 0.08, 2.06))
        _box(objs, col, N + f"_{tag}_DoorSeam", mats["glow"], (cx, dy - 0.22, z0 + 0.56 + 1.16), (0.07, 0.04, 1.86))
        _roof(objs, col, N + f"_{tag}_DoorCanopy", mats, (cx, dy - 0.55, z0 + 0.56 + 2.34), door_w + 0.9, 1.2, 0.52, 0.3, tile="roof_light")

    # 主囤（偏后左）与副囤（偏前右）
    round_granary("Main", -1.35, 0.95, 3.05, 4.25, 4.15, 2.75, 1.35)
    round_granary("Small", 3.55, -2.35, 1.85, 2.95, 2.55, 1.85, 0.9)
    # 门前石阶
    _box(objs, col, N + "_MainStep", mats["stone_light"], (-1.35, -2.42, z0 + 0.16), (2.5, 1.1, 0.32))
    _box(objs, col, N + "_SmallStep", mats["stone_light"], (3.55, -4.42, z0 + 0.13), (1.8, 0.85, 0.26))
    # 粮袋堆
    sack_specs = [(-4.15, -3.55, 0.56, 0.44, 0.38), (-3.38, -3.75, 0.54, 0.44, 0.36), (-4.05, -3.02, 0.52, 0.42, 0.36), (-3.55, -3.39, 0.48, 0.4, 0.34)]
    for i, (sx, sy, sw, sd, sh) in enumerate(sack_specs):
        zz = z0 + (0.30 if i < 3 else 0.84)
        _sphere(objs, col, N + f"_Sack_{i}", mats["cloth_cream"], (sx, sy, zz), (sw, sd, sh), u=10, v=7)
        _cyl(objs, col, N + f"_SackTie_{i}", mats["timber"], (sx, sy, zz + sh * 0.85), 0.12, 0.2, 0.22, segs=8)
    # 竹匾晒谷与谷堆
    _cyl(objs, col, N + "_DryingTrayA", mats["thatch"], (-3.9, 1.2, z0 + 0.18), 1.45, 1.52, 0.22, segs=16, smooth=True)
    _sphere(objs, col, N + "_GrainPileA", mats["gold"], (-3.9, 1.2, z0 + 0.38), (1.15, 1.15, 0.34), u=12, v=7)
    _cyl(objs, col, N + "_DryingTrayB", mats["thatch"], (-3.85, -1.2, z0 + 0.22), 1.1, 1.15, 0.22, segs=16, smooth=True)
    _cyl(objs, col, N + "_GrainBasket", mats["thatch"], (4.25, 3.25, z0 + 0.44), 0.5, 0.62, 0.82, segs=12, smooth=True)
    _sphere(objs, col, N + "_GrainBasketTop", mats["gold"], (4.25, 3.25, z0 + 0.88), (0.56, 0.56, 0.22), u=10, v=6)
    # 小树与木梯
    _tree(objs, col, N + "_Tree", mats, (4.35, 2.2, z0 + 0.02), h=2.8, spread=0.95, leaf="leaf_light", seed=2)
    for i in range(5):
        _box(objs, col, N + f"_LadderRung_{i}", mats["timber"], (1.82, -3.12, z0 + 0.55 + i * 0.55), (0.66, 0.1, 0.08))
    _box(objs, col, N + "_LadderRailA", mats["timber"], (1.52, -3.12, z0 + 1.55), (0.09, 0.1, 2.9), rot=(0, math.radians(-17), 0))
    _box(objs, col, N + "_LadderRailB", mats["timber"], (2.12, -3.12, z0 + 1.55), (0.09, 0.1, 2.9), rot=(0, math.radians(-17), 0))
    _lantern(objs, col, N + "_Lantern", mats, (0.75, -3.2, z0 + 2.08), 0.24)
    return finish_kit(N, col, objs, origin, rot_z)


# ==============================================================================
# 6. 水井 Kit_Well —— 八角井栏、辘轳小亭、水槽、竹丛与洗衣石台
# ==============================================================================
def build_kit_well(col, prefix, mats, origin=(0, 0, 0), rot_z=0.0):
    objs = []
    N = prefix
    _box(objs, col, N + "_Plinth", mats["stone"], (0, 0, 0.16), (11.4, 11.4, 0.32))
    _box(objs, col, N + "_PlinthInlay", mats["stone_light"], (0, 0, 0.34), (10.7, 10.7, 0.06))
    z0 = 0.37
    # 井口区域铺地（略高石台）
    _cyl(objs, col, N + "_WellDais", mats["stone_dark"], (0, 0, z0 + 0.14), 3.1, 3.2, 0.3, segs=8)
    _cyl(objs, col, N + "_WellCurb", mats["stone"], (0, 0, z0 + 0.3 + 0.56), 1.66, 1.56, 1.12, segs=8)
    _cyl(objs, col, N + "_WellCurbCoping", mats["stone_light"], (0, 0, z0 + 0.3 + 1.16), 1.86, 1.80, 0.18, segs=8)
    _cyl(objs, col, N + "_WellWater", mats["water"], (0, 0, z0 + 0.3 + 1.08), 1.3, 1.3, 0.1, segs=24, smooth=True)
    _cyl(objs, col, N + "_WellInnerShadow", mats["ink"], (0, 0, z0 + 0.3 + 0.92), 1.34, 1.34, 0.12, segs=24, smooth=True)
    # 辘轳亭
    for i, sx in enumerate((-1, 1)):
        _box(objs, col, N + f"_WellPost_{i}", mats["timber"], (sx * 1.95, 0, z0 + 1.95), (0.26, 0.26, 3.5))
        _box(objs, col, N + f"_WellPostBase_{i}", mats["stone_dark"], (sx * 1.95, 0, z0 + 0.25), (0.5, 0.5, 0.42))
        _box(objs, col, N + f"_WellBrace_{i}", mats["timber"], (sx * 1.95, 0, z0 + 3.2), (0.22, 1.4, 0.22), rot=(math.radians(-25), 0, 0))
    _box(objs, col, N + "_WellCrossBeam", mats["red"], (0, 0, z0 + 3.78), (4.5, 0.28, 0.32))
    _cyl(objs, col, N + "_WellWindlass", mats["timber"], (0, 0, z0 + 3.36), 0.32, 0.32, 0.26, segs=14, rot=(0, math.radians(90), 0), smooth=True)
    _cyl(objs, col, N + "_WellRopeDrum", mats["thatch"], (0, 0, z0 + 3.36), 0.25, 0.25, 0.64, segs=14, rot=(0, math.radians(90), 0), smooth=True)
    _box(objs, col, N + "_WellCrankArm", mats["iron"], (2.28, 0.0, z0 + 3.36), (0.12, 0.12, 0.72), rot=(math.radians(90), 0, 0))
    _box(objs, col, N + "_WellCrankGrip", mats["timber"], (2.28, 0.52, z0 + 3.36), (0.13, 0.46, 0.13), rot=(math.radians(90), 0, 0))
    _roof(objs, col, N + "_WellRoof", mats, (0, 0, z0 + 4.08), 3.35, 2.95, 1.08, 0.56, tile="roof_light")
    _sphere(objs, col, N + "_WellFinial", mats["gold"], (0, 0, z0 + 4.08 + 1.08 + 0.18), (0.2, 0.2, 0.28), u=8, v=6)
    # 吊桶与绳索
    _box(objs, col, N + "_WellRope", mats["thatch"], (0, -0.06, z0 + 2.55), (0.06, 0.06, 1.35))
    _cyl(objs, col, N + "_WellBucket", mats["timber"], (0, -0.06, z0 + 1.82), 0.28, 0.34, 0.5, segs=12, smooth=True)
    _torus(objs, col, N + "_WellBucketHoop", mats["iron"], (0, -0.06, z0 + 2.02), 0.34, 0.035, segments=16, sides=6)
    # 石水槽与木槽
    _box(objs, col, N + "_Trough", mats["stone"], (3.65, -2.5, z0 + 0.42), (2.55, 1.25, 0.84))
    _box(objs, col, N + "_TroughRim", mats["stone_light"], (3.65, -2.5, z0 + 0.86), (2.7, 1.4, 0.14))
    _box(objs, col, N + "_TroughWater", mats["water"], (3.65, -2.5, z0 + 0.82), (2.15, 0.9, 0.08))
    _cyl(objs, col, N + "_TroughSpout", mats["thatch"], (2.35, -2.5, z0 + 0.96), 0.13, 0.13, 0.95, segs=8, rot=(0, math.radians(90), 0))
    _box(objs, col, N + "_WashBoard", mats["timber"], (-3.65, -2.55, z0 + 0.5), (2.2, 1.25, 0.18), rot=(math.radians(7), 0, 0))
    _box(objs, col, N + "_WashBoardLegA", mats["timber"], (-4.5, -2.2, z0 + 0.25), (0.16, 1.2, 0.5))
    _box(objs, col, N + "_WashBoardLegB", mats["timber"], (-2.8, -2.2, z0 + 0.25), (0.16, 1.2, 0.5))
    _box(objs, col, N + "_WashCloth", mats["cloth_teal"], (-3.65, -2.62, z0 + 0.64), (1.2, 0.78, 0.08), rot=(math.radians(7), 0, 0.1))
    # 竹丛、树与桶架
    for i, (bx, by, bh) in enumerate([(-4.35, 2.5, 3.6), (-3.95, 2.95, 3.1), (-4.65, 3.05, 3.3), (-4.15, 3.35, 2.7)]):
        _cyl(objs, col, N + f"_BambooStalk_{i}", mats["leaf_light"], (bx, by, z0 + bh * 0.5), 0.07, 0.045, bh, segs=6)
        _sphere(objs, col, N + f"_BambooLeavesA_{i}", mats["leaf_dark"], (bx + 0.3, by - 0.2, z0 + bh * 0.92), (0.72, 0.55, 0.42), u=9, v=6)
        _sphere(objs, col, N + f"_BambooLeavesB_{i}", mats["leaf_light"], (bx - 0.28, by + 0.1, z0 + bh * 0.78), (0.58, 0.45, 0.36), u=8, v=6)
    _tree(objs, col, N + "_Tree", mats, (4.2, 3.05, z0 + 0.02), h=3.4, spread=1.2, leaf="leaf_dark", accent="blossom", seed=3)
    _box(objs, col, N + "_PathA", mats["stone_light"], (0, -3.75, z0 + 0.04), (1.8, 2.5, 0.08))
    _box(objs, col, N + "_PathB", mats["stone_light"], (0.2, -3.1, z0 + 0.04), (2.2, 1.2, 0.08))
    _lantern(objs, col, N + "_Lantern", mats, (-1.95, -1.85, z0 + 2.2), 0.22)
    return finish_kit(N, col, objs, origin, rot_z)


# ==============================================================================
# 7. 镇岳塔 Kit_Pagoda —— 八角五层楼阁式宝塔：朱墙、青瓦飞檐、暖窗、鎏金塔刹
# ==============================================================================
def build_kit_pagoda(col, prefix, mats, origin=(0, 0, 0), rot_z=0.0):
    objs = []
    N = prefix
    _cyl(objs, col, N + "_BaseLow", mats["stone"], (0, 0, 0.26), 4.9, 4.7, 0.52, segs=8)
    _cyl(objs, col, N + "_BaseMid", mats["stone_light"], (0, 0, 0.68), 4.25, 4.1, 0.42, segs=8)
    _cyl(objs, col, N + "_BaseTop", mats["stone_dark"], (0, 0, 0.97), 3.72, 3.62, 0.24, segs=8)
    for i in range(4):
        ang = i * math.pi * 0.5
        # 四向踏步
        for st in range(3):
            dist = 4.55 + st * 0.48
            top_z = 0.34 + st * 0.24
            ox, oy = math.cos(ang) * dist, math.sin(ang) * dist
            step_size = (0.5, 2.3, top_z) if i % 2 == 0 else (2.3, 0.5, top_z)
            _box(objs, col, N + f"_Step_{i}_{st}", mats["stone_light"], (ox, oy, top_z * 0.5 + 0.02), step_size)
    # 五层塔身
    tiers = [
        (5.2, 2.55, 1.10, "red"),
        (4.4, 2.25, 0.98, "wall_warm"),
        (3.7, 2.02, 0.88, "red"),
        (3.0, 1.85, 0.80, "wall_warm"),
        (2.35, 1.72, 0.74, "red"),
    ]
    z = 1.09
    for ti, (body_w, body_h, roof_h, body_mat) in enumerate(tiers):
        r = body_w * 0.5
        _cyl(objs, col, N + f"_Tier{ti}_Body", mats[body_mat], (0, 0, z + body_h * 0.5), r * 1.04, r * 0.98, body_h, segs=8, rot=(0, 0, math.pi / 8))
        _cyl(objs, col, N + f"_Tier{ti}_Lintel", mats["timber"], (0, 0, z + body_h - 0.16), r * 1.06, r * 1.06, 0.24, segs=8, rot=(0, 0, math.pi / 8))
        _cyl(objs, col, N + f"_Tier{ti}_Waist", mats["timber"], (0, 0, z + 0.18), r * 1.08, r * 1.08, 0.22, segs=8, rot=(0, 0, math.pi / 8))
        # 四正面暖窗
        for side, (dx, dy) in enumerate([(0, -1), (0, 1), (1, 0), (-1, 0)]):
            dist = r * 0.86
            ww = body_w * 0.25
            wh = body_h * 0.36
            if side < 2:
                _box(objs, col, N + f"_Tier{ti}_Win{side}_Frame", mats["timber"], (dx * dist, dy * dist, z + body_h * 0.56), (ww + 0.22, 0.14, wh + 0.22))
                _box(objs, col, N + f"_Tier{ti}_Win{side}_Glow", mats["window"], (dx * dist, dy * (dist + 0.075), z + body_h * 0.56), (ww, 0.05, wh))
                _box(objs, col, N + f"_Tier{ti}_Win{side}_BarV", mats["timber"], (dx * dist, dy * (dist + 0.10), z + body_h * 0.56), (0.06, 0.04, wh))
                _box(objs, col, N + f"_Tier{ti}_Win{side}_BarH", mats["timber"], (dx * dist, dy * (dist + 0.10), z + body_h * 0.56), (ww, 0.04, 0.06))
            else:
                _box(objs, col, N + f"_Tier{ti}_Win{side}_Frame", mats["timber"], (dx * dist, dy * dist, z + body_h * 0.56), (0.14, ww + 0.22, wh + 0.22))
                _box(objs, col, N + f"_Tier{ti}_Win{side}_Glow", mats["window"], (dx * (dist + 0.075), dy * dist, z + body_h * 0.56), (0.05, ww, wh))
                _box(objs, col, N + f"_Tier{ti}_Win{side}_BarV", mats["timber"], (dx * (dist + 0.10), dy * dist, z + body_h * 0.56), (0.04, 0.06, wh))
                _box(objs, col, N + f"_Tier{ti}_Win{side}_BarH", mats["timber"], (dx * (dist + 0.10), dy * dist, z + body_h * 0.56), (0.04, ww, 0.06))
        # 底层正门
        if ti == 0:
            _box(objs, col, N + "_MainDoorFrame", mats["timber"], (0, -r * 0.87, z + 1.02), (1.45, 0.16, 1.95))
            _box(objs, col, N + "_MainDoorL", mats["red"], (-0.33, -r * 0.87 - 0.1, z + 0.96), (0.62, 0.07, 1.72))
            _box(objs, col, N + "_MainDoorR", mats["red"], (0.33, -r * 0.87 - 0.1, z + 0.96), (0.62, 0.07, 1.72))
            _box(objs, col, N + "_MainDoorGlow", mats["glow"], (0, -r * 0.87 - 0.145, z + 0.96), (0.06, 0.03, 1.6))
        # 反宇八角飞檐
        _roof(objs, col, N + f"_Tier{ti}_Eave", mats, (0, 0, z + body_h - 0.04), body_w * 1.06, body_w * 1.06, roof_h, 0.72, tile="roof", oct_roof=True)
        # 檐角风铃（四个正方位）
        er = (body_w * 1.06 * 0.55 + 0.72) * 0.95
        for ci in range(8):
            ca = ci * math.tau / 8 + math.pi / 8
            if ci % 2 == 0:
                _sphere(objs, col, N + f"_Tier{ti}_Bell{ci}", mats["gold"], (er * math.cos(ca) * 0.97, er * math.sin(ca) * 0.97, z + body_h + 0.30), (0.12, 0.12, 0.2), u=6, v=5)
        z += body_h + roof_h - 0.32
    # 塔刹
    top_z = z + 0.42
    _cyl(objs, col, N + "_SpireShaft", mats["gold"], (0, 0, top_z + 1.05), 0.10, 0.055, 2.25, segs=10, smooth=True)
    for i, (sr, sz) in enumerate([(0.66, 0.12), (0.56, 0.42), (0.46, 0.70), (0.36, 0.95), (0.26, 1.18)]):
        _torus(objs, col, N + f"_SpireRing_{i}", mats["gold"], (0, 0, top_z + sz), sr, 0.06, segments=20, sides=6)
    _sphere(objs, col, N + "_SpirePearl", mats["glow"], (0, 0, top_z + 2.32), (0.3, 0.3, 0.38), u=12, v=8)
    _cyl(objs, col, N + "_SpireTip", mats["gold"], (0, 0, top_z + 2.72), 0.08, 0.005, 0.65, segs=8)
    # 底层大香炉与石灯
    _cyl(objs, col, N + "_Censer", mats["bronze"], (0, -4.15, 0.56), 0.48, 0.58, 0.65, segs=12, smooth=True)
    _sphere(objs, col, N + "_CenserSmoke", mats["cloth_cream"], (0, -4.15, 1.12), (0.36, 0.36, 0.26), u=8, v=6)
    for sx in (-2.7, 2.7):
        _box(objs, col, N + f"_StoneLanternPost_{sx}", mats["stone"], (sx, -4.15, 0.72), (0.34, 0.34, 1.44))
        _sphere(objs, col, N + f"_StoneLanternGlow_{sx}", mats["glow"], (sx, -4.15, 1.62), (0.34, 0.34, 0.4), u=8, v=6)
    return finish_kit(N, col, objs, origin, rot_z)


# ==============================================================================
# 8. 县衙 Kit_Yamen —— 一进官署：正堂五开间、朱柱、鸣冤鼓、仪门与石狮
# ==============================================================================
def build_kit_yamen(col, prefix, mats, origin=(0, 0, 0), rot_z=0.0):
    objs = []
    N = prefix
    _box(objs, col, N + "_Plinth", mats["stone"], (0, 0, 0.28), (11.4, 11.4, 0.56))
    _box(objs, col, N + "_PlinthInlay", mats["stone_light"], (0, 0, 0.59), (10.85, 10.85, 0.06))
    z0 = 0.62
    # 正堂台基
    _box(objs, col, N + "_HallPlatform", mats["stone_dark"], (0, 1.35, z0 + 0.32), (9.3, 6.1, 0.64))
    _box(objs, col, N + "_HallPlatformTop", mats["stone_light"], (0, 1.35, z0 + 0.67), (9.0, 5.8, 0.08))
    hz = z0 + 0.7
    # 正堂五开间
    _box(objs, col, N + "_HallWall", mats["wall"], (0, 1.55, hz + 2.28), (8.25, 4.7, 4.56))
    _box(objs, col, N + "_HallBrickSkirt", mats["brick"], (0, 1.55, hz + 0.55), (8.33, 4.78, 0.62))
    for i, x in enumerate((-4.1, -2.05, 0.0, 2.05, 4.1)):
        _box(objs, col, N + f"_HallCol_{i}", mats["red"], (x, -0.86, hz + 2.35), (0.34, 0.34, 4.7))
        _box(objs, col, N + f"_HallColBase_{i}", mats["stone_light"], (x, -0.86, hz + 0.2), (0.56, 0.56, 0.3))
    _box(objs, col, N + "_HallLintel", mats["timber"], (0, -0.85, hz + 4.44), (8.55, 0.38, 0.38))
    _box(objs, col, N + "_HallBeamLow", mats["timber"], (0, -0.85, hz + 0.35), (8.45, 0.32, 0.32))
    # 中央朱门、门钉与匾额
    _box(objs, col, N + "_HallDoorFrame", mats["timber"], (0, -0.82, hz + 1.95), (2.75, 0.18, 3.45))
    _box(objs, col, N + "_HallDoorL", mats["red"], (-0.64, -0.94, hz + 1.92), (1.2, 0.08, 3.1))
    _box(objs, col, N + "_HallDoorR", mats["red"], (0.64, -0.94, hz + 1.92), (1.2, 0.08, 3.1))
    _box(objs, col, N + "_HallDoorGlow", mats["glow"], (0, -0.99, hz + 1.92), (0.08, 0.04, 2.95))
    for sx in (-1, 1):
        for k in range(4):
            for j in range(3):
                _sphere(objs, col, N + f"_DoorStud_{sx}_{k}_{j}", mats["gold"], (sx * (0.35 + k * 0.2), -1.0, hz + 0.95 + j * 0.72), (0.055, 0.035, 0.055), u=6, v=5)
    _box(objs, col, N + "_HallPlaqueFrame", mats["timber"], (0, -0.90, hz + 4.0), (2.9, 0.14, 0.82))
    _box(objs, col, N + "_HallPlaque", mats["gold"], (0, -0.99, hz + 4.0), (2.5, 0.06, 0.58))
    _box(objs, col, N + "_HallPlaqueInk", mats["ink"], (0, -1.03, hz + 4.0), (2.1, 0.04, 0.38))
    for i, wx in enumerate((-3.05, 3.05)):
        _window(objs, col, N + f"_HallWin_{i}", mats, (wx, -0.82, hz + 2.7), 1.25, 1.35, facing="S")
    _roof(objs, col, N + "_HallRoof", mats, (0, 1.45, hz + 4.55), 9.4, 7.0, 2.95, 0.82, tile="roof")
    for i, sx in enumerate((-4.4, 4.4)):
        _sphere(objs, col, N + f"_HallFinial_{i}", mats["gold"], (sx, 1.45, hz + 4.55 + 2.95 + 0.25), (0.28, 0.28, 0.4), u=8, v=6)
    # 正堂前台阶
    for i in range(4):
        _box(objs, col, N + f"_HallStep_{i}", mats["stone_light"], (0, -2.35 - i * 0.34, z0 + 0.56 - i * 0.16), (3.4, 0.42, 0.16))
    # 仪门
    gy = -4.35
    for i, sx in enumerate((-1, 1)):
        _box(objs, col, N + f"_GateCol_{i}", mats["red"], (sx * 2.25, gy, z0 + 2.25), (0.38, 0.38, 4.5))
        _box(objs, col, N + f"_GateColBase_{i}", mats["stone"], (sx * 2.25, gy, z0 + 0.22), (0.62, 0.62, 0.35))
        _box(objs, col, N + f"_GateSideWall_{i}", mats["wall"], (sx * 3.85, gy, z0 + 1.2), (2.6, 0.34, 2.4))
        _box(objs, col, N + f"_GateSideCap_{i}", mats["roof_light"], (sx * 3.85, gy, z0 + 2.48), (2.85, 0.56, 0.2))
    _box(objs, col, N + "_GateLintel", mats["timber"], (0, gy, z0 + 4.34), (5.3, 0.42, 0.42))
    _box(objs, col, N + "_GateSecondBeam", mats["red"], (0, gy, z0 + 3.55), (4.9, 0.34, 0.3))
    _box(objs, col, N + "_GatePlaqueFrame", mats["timber"], (0, gy - 0.26, z0 + 3.95), (2.6, 0.12, 0.78))
    _box(objs, col, N + "_GatePlaque", mats["gold"], (0, gy - 0.34, z0 + 3.95), (2.25, 0.06, 0.54))
    _box(objs, col, N + "_GatePlaqueInk", mats["ink"], (0, gy - 0.38, z0 + 3.95), (1.85, 0.04, 0.34))
    for i, sx in enumerate((-1.65, 1.65)):
        _box(objs, col, N + f"_GateLeaf_{i}", mats["red"], (sx * 0.62, gy + 0.02, z0 + 1.9), (1.16, 0.10, 3.5))
        _box(objs, col, N + f"_GateLeafStud_{i}", mats["gold"], (sx * 0.62, gy - 0.05, z0 + 2.0), (0.22, 0.05, 0.22))
    _roof(objs, col, N + "_GateRoof", mats, (0, gy, z0 + 4.62), 5.8, 2.35, 1.35, 0.62, tile="roof")
    for i, sx in enumerate((-2.65, 2.65)):
        _sphere(objs, col, N + f"_GateFinial_{i}", mats["gold"], (sx, gy, z0 + 4.62 + 1.35 + 0.19), (0.2, 0.2, 0.28), u=8, v=6)
        _lantern(objs, col, N + f"_GateLantern_{i}", mats, (sx, gy - 0.58, z0 + 3.68), 0.24)
    # 石狮与须弥座
    for i, sx in enumerate((-3.35, 3.35)):
        _box(objs, col, N + f"_LionPedestal_{i}", mats["stone"], (sx, -3.65, z0 + 0.42), (1.05, 1.05, 0.84))
        _box(objs, col, N + f"_LionPedestalTop_{i}", mats["stone_light"], (sx, -3.65, z0 + 0.88), (1.2, 1.2, 0.12))
        _sphere(objs, col, N + f"_LionBody_{i}", mats["stone_light"], (sx, -3.6, z0 + 1.33), (0.4, 0.52, 0.42), u=10, v=7)
        _sphere(objs, col, N + f"_LionHead_{i}", mats["stone_light"], (sx, -3.95, z0 + 1.78), (0.33, 0.33, 0.34), u=10, v=7)
        _sphere(objs, col, N + f"_LionMane_{i}", mats["stone"], (sx, -3.75, z0 + 1.86), (0.32, 0.32, 0.28), u=9, v=6)
        _box(objs, col, N + f"_LionPaw_{i}", mats["stone_light"], (sx, -4.06, z0 + 1.08), (0.5, 0.24, 0.22))
    # 鸣冤鼓
    _box(objs, col, N + "_DrumStand", mats["timber"], (4.35, -3.1, z0 + 0.72), (0.75, 1.05, 1.44))
    _cyl(objs, col, N + "_DrumBody", mats["red"], (4.35, -3.68, z0 + 1.55), 0.52, 0.52, 0.42, segs=16, rot=(math.radians(90), 0, 0), smooth=True)
    _cyl(objs, col, N + "_DrumSkin", mats["cloth_cream"], (4.35, -3.9, z0 + 1.55), 0.46, 0.46, 0.04, segs=16, rot=(math.radians(90), 0, 0), smooth=True)
    _box(objs, col, N + "_DrumStick", mats["timber"], (3.75, -3.75, z0 + 1.95), (0.08, 0.08, 0.85), rot=(math.radians(28), 0, 0))
    # 前院铺地与石灯
    _box(objs, col, N + "_CourtPath", mats["stone_light"], (0, -2.95, z0 + 0.04), (2.9, 2.1, 0.08))
    for i, sx in enumerate((-4.65, 4.65)):
        _box(objs, col, N + f"_StoneLampPost_{i}", mats["stone_dark"], (sx, -4.95, z0 + 0.95), (0.34, 0.34, 1.9))
        _sphere(objs, col, N + f"_StoneLampGlow_{i}", mats["glow"], (sx, -4.95, z0 + 2.02), (0.36, 0.36, 0.42), u=8, v=6)
        _box(objs, col, N + f"_StoneLampCap_{i}", mats["roof_light"], (sx, -4.95, z0 + 2.36), (0.9, 0.9, 0.16))
    return finish_kit(N, col, objs, origin, rot_z)


KIT_BUILDERS = {
    "residence": build_kit_residence,
    "shop": build_kit_shop,
    "farm": build_kit_farm,
    "workshop": build_kit_workshop,
    "granary": build_kit_granary,
    "well": build_kit_well,
    "pagoda": build_kit_pagoda,
    "yamen": build_kit_yamen,
}
