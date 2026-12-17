# -*- coding: utf-8 -*-
"""
Blender 5.3 全流程建模脚本：《负岳》小地图（神兽背上 3D 城建地图）—— 九宫里坊 1×1 网格重制版

设计依据：
  - 《针对目前模拟城市经营游戏的制作要求.pdf》：九区域（中心圣碑、四角神话遗迹、四方建造区）、
    最大缩放看进建筑内部、最小缩放全视约 1/3 九宫、三关边缘远景、西端半隐龙首、陡峭神兽山背。
  - “黑客松游戏开发”网格规则：普通建筑统一 1×1 格、以格心落位；本作将 2D 等距格放大为 14m×14m
    的 3D 正交格，一座 12m 级精细 3D 建筑恰好占满一个 1×1 地块。

生成内容：
  1. exports/Fuyue_GridCity_3DMap.blend                完整母版（复用神兽、石碑、三关远景与三座高精度建筑）
  2. exports/Fuyue_GridCity_Terrain.glb                神兽背甲网格高原 + 11×11 地块 + 道路 + 中央圣坛 + 四角奇观 + 街坊固定设施
  3. exports/Fuyue_GridCity_BuildingKit.glb            8 种 1×1 程序化精模建筑套件（县衙/镇岳塔/民居/商铺/农田/百工坊/粮仓/水井）

旧版九宫地图仍保留在 Fuyue_NineZones_3DMap.blend 与旧 GLB 中，本脚本只读取旧母版作为素材来源，
输出全部写入 Fuyue_GridCity_* 新文件。
"""

import os
import sys
import json
import math
import random
import bpy
import bmesh
from mathutils import Vector, Matrix

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)
ROOT = os.path.dirname(SCRIPT_DIR)

try:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass

from build_3d_nine_zones_map import (  # noqa: E402
    make_pbr_mat, add_prim, build_curved_roof, import_glb_objects,
    append_master_building, export_collections_glb, get_collection, link_to_col,
    fbm2, smoothstep, lerp, lerp_col, clamp01, set_smooth, SHARED_BLENDS,
)
from grid_city_buildings import get_kit_materials, KIT_BUILDERS, finish_kit  # noqa: E402
import build_3d_nine_zones_map as legacy_assets  # noqa: E402

# 共享素材库位置可能随 OneDrive 同步目录变化，按候选路径解析出真正存在的那一个
_SHARED_CANDIDATES = [
    SHARED_BLENDS,
    r"C:\Users\ZhuanZ\OneDrive\附件\负岳_共享素材库\Blender_Assets",
    r"C:\Users\ZhuanZ\OneDrive\负岳_共享素材库\Blender_Assets",
    r"C:\Users\ZhuanZ\Documents\Blender\Assets",
]
for _cand in _SHARED_CANDIDATES:
    if _cand and os.path.exists(os.path.join(_cand, "负岳_白浮水车.blend")):
        SHARED_BLENDS = _cand
        legacy_assets.SHARED_BLENDS = _cand
        print("[素材库] 共享 Blender 素材目录:", _cand)
        break

EXPORT_DIR = os.path.join(ROOT, "exports")
MASTER_DIR = os.path.join(ROOT, "masters")
os.makedirs(MASTER_DIR, exist_ok=True)
OLD_BLEND = os.path.join(EXPORT_DIR, "Fuyue_NineZones_3DMap.blend")
OUT_BLEND = os.path.join(MASTER_DIR, "Fuyue_GridCity_3DMap.blend")
SPEC_PATH = os.path.join(ROOT, "data", "grid_map_spec.json")

with open(SPEC_PATH, "r", encoding="utf-8") as f:
    SPEC = json.load(f)

GRID_N = int(SPEC["grid"]["size"])
CELL = float(SPEC["grid"]["cell_m"])
BUILD_Y = float(SPEC["grid"]["build_y"])
CENTER_Y = float(SPEC["grid"]["center_terrace_y"])
SE_POOL_Y = float(SPEC["grid"]["se_pool_y"])
GRID_HALF = GRID_N * CELL * 0.5          # 77.0m
TOP_Z = 11.0                              # 网格下方高原顶面
TOP_H = 83.5                              # 高原平台半边长（圆角矩形）
TOP_R = 15.0                              # 高原平台圆角
CLIFF_W = 21.0                            # 陡坡宽度（高原边缘 -> 神兽背甲）
OUTER_HALF = 108.0                        # 地形网格覆盖半径
ROAD_COLS = set(SPEC["grid"]["road_cols"])
ROAD_ROWS = set(SPEC["grid"]["road_rows"])
BIX_SCALE = 4.6
BIX_Z = -2.8


# ==============================================================================
# 0. 格坐标与分类工具
# ==============================================================================
def cell_center_bl(gx, gy):
    """网格坐标 (gx, gy)，gy=0 为北。返回 Blender 世界 XY（Blender +Y = 北）。"""
    return ((gx - (GRID_N - 1) * 0.5) * CELL, ((GRID_N - 1) * 0.5 - gy) * CELL)


def cell_center_godot(gx, gy):
    return ((gx - 5) * CELL, (gy - 5) * CELL)


def cell_kind(gx, gy):
    """返回 'road' / 'center' / 'N' 'S' 'E' 'W' / 'NW' 'NE' 'SW' 'SE'"""
    if gx in ROAD_COLS or gy in ROAD_ROWS:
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
    return "unknown"


def valid_build_cell(gx, gy):
    return cell_kind(gx, gy) in ("N", "S", "E", "W")


# ==============================================================================
# 1. 以旧母版为素材库，清理为网格重制版
# ==============================================================================
def purge_collection(cname):
    c = bpy.data.collections.get(cname)
    if not c:
        return
    for ob in list(c.all_objects):
        if ob.name in bpy.data.objects:
            bpy.data.objects.remove(ob, do_unlink=True)
    bpy.data.collections.remove(c)


def prepare_base_from_old():
    bpy.ops.wm.open_mainfile(filepath=OLD_BLEND)
    bpy.context.preferences.filepaths.save_version = 0
    print("[基础] 已打开旧母版:", OLD_BLEND)

    # 删除旧奇观、旧街坊底座、旧建筑；保留 01 神兽、03 圣碑、07/08/09 三关边缘、10 灯光相机
    for cname in ("04_四角神话奇观遗迹", "05_四向城建街坊底座", "06_高精度3D营城建筑示范"):
        purge_collection(cname)
    # 旧地形集合：只保留西方龙首云障，其余旧地形/水系网格删除
    c_ter = bpy.data.collections.get("02_九宫山岳地形与水系")
    if c_ter:
        for ob in list(c_ter.all_objects):
            if not ob.name.startswith("Western_DragonMist"):
                bpy.data.objects.remove(ob, do_unlink=True)
        c_ter.name = "02_九宫网格地形与地块"
    # 删除旧网格生成的相机之外的多余旧集合？保留 10_相机与灯光预设

    col_terrain = bpy.data.collections.get("02_九宫网格地形与地块") or get_collection("02_九宫网格地形与地块")
    col_wonders = get_collection("04_四角神话奇观_网格版")
    col_infra = get_collection("05_网格街坊固定设施")
    col_arch = get_collection("06_网格营城建筑_1x1")
    col_kit = get_collection("11_1x1建筑套件模板")
    col_rig = bpy.data.collections.get("10_相机与灯光预设") or get_collection("10_相机与灯光预设")
    col_stele = bpy.data.collections.get("03_中央通天负岳石碑_三阶")
    col_bixi = bpy.data.collections.get("01_神兽本体与空甲")
    col_s1 = bpy.data.collections.get("07_第一关边缘_山下连绵草原")
    col_s2 = bpy.data.collections.get("08_第二关边缘_高空星河火烧云")
    col_s3 = bpy.data.collections.get("09_第三关边缘_瀚海黄沙与雪山")

    # 3.6x -> 4.6x 巨岳尺度，让 154m×154m 网格完整坐落在神兽背甲之上
    holder = bpy.data.objects.get("Bixi_Colossal_Carrier")
    if holder:
        holder.scale = (BIX_SCALE, BIX_SCALE, BIX_SCALE)
        holder.location = (0.0, 0.0, BIX_Z)
        print("[基础] 神兽缩放:", holder.scale[:], "位置:", holder.location[:])
    for ob in bpy.data.objects:
        if ob.name.startswith("Scute_"):
            ob.hide_render = True
            ob.hide_viewport = True
    # 旧版西方龙首云障体积过大且不透气，这里移除，稍后用更轻薄的云雾重新生成
    for ob in list(bpy.data.objects):
        if ob.name.startswith("Western_DragonMist"):
            bpy.data.objects.remove(ob, do_unlink=True)

    bpy.context.scene.frame_set(1)
    bpy.context.view_layer.update()
    return {
        "terrain": col_terrain, "wonders": col_wonders, "infra": col_infra,
        "arch": col_arch, "kit": col_kit, "rig": col_rig, "stele": col_stele,
        "bixi": col_bixi, "s1": col_s1, "s2": col_s2, "s3": col_s3,
    }


# ==============================================================================
# 2. 材质与倒角地块工具
# ==============================================================================
def bevel_box(name, col, mat, loc, size, bevel=0.06, rot=(0.0, 0.0, 0.0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0, calc_uvs=True)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bevel > 1e-4:
        try:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, offset_type='OFFSET', segments=1, profile=0.5, affect='EDGES')
        except Exception as exc:
            print("  bevel skipped:", exc)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    col.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def build_grid_materials():
    def mat(name, col, rough=0.66, metal=0.03, emi=None, estr=0.0):
        return make_pbr_mat(name, base_color=col, roughness=rough, metallic=metal, emission_color=emi, emission_strength=estr)

    m = {}
    m["joint"] = mat("Mat_Grid_Joint", (0.035, 0.045, 0.052, 1.0), 0.80, 0.0)
    m["gold"] = mat("Mat_Grid_GoldInlay", (0.78, 0.56, 0.20, 1.0), 0.28, 0.78, (0.95, 0.68, 0.24), 0.14)
    m["stone"] = mat("Mat_Grid_WhiteJade", (0.67, 0.65, 0.58, 1.0), 0.58, 0.04)
    m["stone_dark"] = mat("Mat_Grid_DeepJade", (0.10, 0.15, 0.15, 1.0), 0.52, 0.08)
    # 道路：深青石 + 浅青石嵌边
    m["road_base"] = mat("Mat_Grid_RoadBase", (0.085, 0.105, 0.12, 1.0), 0.64, 0.06)
    m["road_A"] = mat("Mat_Grid_RoadInlayA", (0.20, 0.235, 0.25, 1.0), 0.56, 0.06)
    m["road_B"] = mat("Mat_Grid_RoadInlayB", (0.165, 0.20, 0.215, 1.0), 0.58, 0.06)
    m["road_line"] = mat("Mat_Grid_RoadCenterLine", (0.62, 0.54, 0.37, 1.0), 0.55, 0.04)
    # 建造地块四色（底 + A/B 两色嵌板，形成清晰 1×1 棋盘）
    zones = {
        "N": ((0.17, 0.27, 0.19, 1.0), (0.36, 0.47, 0.35, 1.0), (0.32, 0.43, 0.31, 1.0)),
        "S": ((0.27, 0.22, 0.15, 1.0), (0.55, 0.48, 0.35, 1.0), (0.50, 0.43, 0.31, 1.0)),
        "E": ((0.33, 0.24, 0.13, 1.0), (0.62, 0.48, 0.27, 1.0), (0.56, 0.42, 0.23, 1.0)),
        "W": ((0.23, 0.29, 0.32, 1.0), (0.52, 0.59, 0.64, 1.0), (0.47, 0.54, 0.59, 1.0)),
    }
    for z, (base_c, a_c, b_c) in zones.items():
        m[f"{z}_base"] = mat(f"Mat_Grid_Base_{z}", base_c, 0.70, 0.03)
        m[f"{z}_A"] = mat(f"Mat_Grid_Plot_{z}_A", a_c, 0.60, 0.04)
        m[f"{z}_B"] = mat(f"Mat_Grid_Plot_{z}_B", b_c, 0.62, 0.04)
    # 中央圣碑台：墨玉底 + 汉白玉嵌板
    m["center_base"] = mat("Mat_Grid_CenterBase", (0.08, 0.12, 0.12, 1.0), 0.50, 0.10)
    m["center_A"] = mat("Mat_Grid_CenterJadeA", (0.64, 0.62, 0.54, 1.0), 0.50, 0.06)
    m["center_B"] = mat("Mat_Grid_CenterJadeB", (0.59, 0.57, 0.49, 1.0), 0.52, 0.06)
    # 四角神话遗迹地块：玄青玉底
    m["corner_base"] = mat("Mat_Grid_CornerBase", (0.07, 0.10, 0.11, 1.0), 0.56, 0.10)
    m["corner_A"] = mat("Mat_Grid_CornerJadeA", (0.20, 0.26, 0.26, 1.0), 0.52, 0.08)
    m["corner_B"] = mat("Mat_Grid_CornerJadeB", (0.17, 0.23, 0.23, 1.0), 0.54, 0.08)
    # 流沙河池底：池塘 9 格
    m["pool_base"] = mat("Mat_Grid_PoolBase", (0.045, 0.105, 0.12, 1.0), 0.40, 0.16)
    m["pool_water"] = mat("Mat_Grid_PoolWater", (0.035, 0.30, 0.33, 1.0), 0.10, 0.28)
    m["water"] = mat("Mat_Grid_JadeWater", (0.055, 0.37, 0.40, 1.0), 0.13, 0.20)
    return m


# ==============================================================================
# 3. 网格正下方的平坦高原 + 四周陡峭神兽山背
# ==============================================================================
def sd_round_box(x, y, hx, hy, r):
    qx = abs(x) - (hx - r)
    qy = abs(y) - (hy - r)
    return math.hypot(max(qx, 0.0), max(qy, 0.0)) + min(max(qx, qy), 0.0) - r


def sample_grid_terrain(x, y):
    n_macro = fbm2(x * 0.032 + 11.3, y * 0.032 - 5.7, octaves=4)
    n_micro = fbm2(x * 0.14 - 3.1, y * 0.14 + 8.4, octaves=3)
    sdf = sd_round_box(x, y, TOP_H, TOP_H, TOP_R)

    if sdf <= 0.0:
        # 平台：网格下方保持绝对平整，仅外围 6.5m 裙边允许微微起伏
        z = TOP_Z + (n_micro - 0.5) * 0.22 * smoothstep(-5.0, 0.0, sdf)
    elif sdf < CLIFF_W:
        t = sdf / CLIFF_W
        base = lerp(TOP_Z, -7.0, t ** 0.88)
        crag = (fbm2(x * 0.05 + 7.7, y * 0.05 - 2.2, octaves=3) - 0.48) * 6.2 * (math.sin(math.pi * t) ** 1.15)
        strata = math.sin(sdf * 0.95 + n_macro * 4.5) * 0.34 * t * (1.0 - t) * 4.0
        z = base + crag + strata
    else:
        z = -7.0 + (n_macro - 0.5) * 1.8

    # ---------------- 边缘色彩：四区主题从网格外缘自然漫出，与神兽岩甲衔接 ----------------
    c_grass_a = (0.24, 0.38, 0.26, 1.0)
    c_grass_b = (0.38, 0.52, 0.33, 1.0)
    col = lerp_col(c_grass_a, c_grass_b, clamp01(n_macro * 1.15 + n_micro * 0.15))
    if sdf <= 0.0:
        w_e = smoothstep(56.0, 84.0, x) * (1.0 - smoothstep(46.0, 64.0, abs(y)))
        w_w = smoothstep(56.0, 84.0, -x) * (1.0 - smoothstep(46.0, 64.0, abs(y)))
        w_nw = 1.0 - smoothstep(0.72, 1.08, math.hypot((x + 58.0) / 27.0, (y - 58.0) / 27.0))
        w_ne = 1.0 - smoothstep(0.72, 1.08, math.hypot((x - 58.0) / 27.0, (y - 58.0) / 27.0))
        w_sw = 1.0 - smoothstep(0.72, 1.08, math.hypot((x + 58.0) / 27.0, (y + 58.0) / 27.0))
        w_se = 1.0 - smoothstep(0.72, 1.08, math.hypot((x - 58.0) / 27.0, (y + 58.0) / 27.0))
        c_sand = lerp_col((0.68, 0.56, 0.36, 1.0), (0.79, 0.67, 0.45, 1.0), n_micro)
        c_snow = lerp_col((0.69, 0.75, 0.79, 1.0), (0.86, 0.90, 0.93, 1.0), clamp01(n_micro * 1.2))
        c_basalt = lerp_col((0.24, 0.23, 0.22, 1.0), (0.36, 0.35, 0.33, 1.0), n_micro)
        c_kunlun = lerp_col((0.50, 0.52, 0.38, 1.0), (0.36, 0.50, 0.50, 1.0), n_micro)
        col = lerp_col(col, c_sand, clamp01(w_e * 0.92 + w_se * 0.95))
        col = lerp_col(col, c_snow, clamp01(w_w * 0.95 + w_nw * 0.95))
        col = lerp_col(col, c_basalt, w_sw * 0.92)
        col = lerp_col(col, c_kunlun, w_ne * 0.80)
        # 网格与下方垫板所在区域统一为中性深色
        if max(abs(x), abs(y)) < GRID_HALF + 1.0:
            col = (0.22, 0.25, 0.24, 1.0)

    # 陡坡：青黛玄武岩层 + 鎏金矿脉，衔接神兽背甲
    w_cliff = smoothstep(0.0, 0.18, sdf / CLIFF_W)
    if w_cliff > 0.001:
        bands = 0.5 + 0.5 * math.sin(sdf * 1.15 + fbm2(x * 0.06, y * 0.06, 2) * 5.2)
        cliff_col = lerp_col((0.15, 0.19, 0.20, 1.0), (0.30, 0.35, 0.34, 1.0), clamp01(bands * 0.55 + n_macro * 0.45))
        vein = smoothstep(0.68, 0.84, fbm2(x * 0.10 + 8.0, y * 0.10 - 2.0, 3)) * (1.0 - smoothstep(0.62, 0.95, sdf / CLIFF_W))
        cliff_col = lerp_col(cliff_col, (0.64, 0.49, 0.24, 1.0), vein * 0.40)
        col = lerp_col(col, cliff_col, w_cliff)
    return z, col


def build_grid_plateau(col):
    nx, ny = 220, 220
    x_min, x_max = -OUTER_HALF, OUTER_HALF
    y_min, y_max = -OUTER_HALF, OUTER_HALF
    bm = bmesh.new()
    grid = []
    vcols = []
    for iy in range(ny + 1):
        y = lerp(y_min, y_max, iy / ny)
        row = []
        for ix in range(nx + 1):
            x = lerp(x_min, x_max, ix / nx)
            z, col_rgba = sample_grid_terrain(x, y)
            row.append(bm.verts.new((x, y, z)))
            vcols.append(col_rgba)
        grid.append(row)
    for iy in range(ny):
        for ix in range(nx):
            cx = (grid[iy][ix].co.x + grid[iy + 1][ix + 1].co.x) * 0.5
            cy = (grid[iy][ix].co.y + grid[iy + 1][ix + 1].co.y) * 0.5
            if sd_round_box(cx, cy, TOP_H, TOP_H, TOP_R) > CLIFF_W - 1.2:
                continue
            try:
                bm.faces.new((grid[iy][ix], grid[iy][ix + 1], grid[iy + 1][ix + 1], grid[iy + 1][ix]))
            except ValueError:
                pass
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for lp in f.loops:
            lp[uv].uv = ((lp.vert.co.x - x_min) / (x_max - x_min), (lp.vert.co.y - y_min) / (y_max - y_min))
    me = bpy.data.meshes.new("GridCity_CliffPlateau")
    bm.to_mesh(me)
    bm.free()
    set_smooth(me)
    ca = me.color_attributes.new(name="Col", type='BYTE_COLOR', domain='POINT')
    flat = []
    for c in vcols:
        flat.extend(c)
    ca.data.foreach_set("color", flat)
    # 只用顶点色（导出为 glTF COLOR_0），不叠加 rock.png，避免把粉紫纹理带进山体
    mat_terrain = make_pbr_mat("Mat_Grid_Terrain", roughness=0.88, metallic=0.02, use_vcol=True)
    me.materials.append(mat_terrain)
    ob = bpy.data.objects.new("GridCity_CliffPlateau", me)
    col.objects.link(ob)
    print("[地形] 网格高原顶点数:", len(me.vertices), "面数:", len(me.polygons))
    return ob


# ==============================================================================
# 4. 11×11 规整地块、道路、圣坛台阶
# ==============================================================================
def build_tiles_and_plaza(col_tiles, col_infra, gm):
    # 4.1 深色勾缝垫层，保证每格之间都有清晰的 0.28m 网格缝
    bevel_box("Grid_MortarUnderlay", col_tiles, gm["joint"], (0, 0, 10.92), (GRID_N * CELL + 1.3, GRID_N * CELL + 1.3, 0.22), bevel=0.0)

    stats = {"N": 0, "S": 0, "E": 0, "W": 0, "road": 0, "center": 0, "corner": 0}
    for gy in range(GRID_N):
        for gx in range(GRID_N):
            cx, cy = cell_center_bl(gx, gy)
            kind = cell_kind(gx, gy)
            if kind == "road":
                top_z = BUILD_Y
                base_mat, inlay_mat = gm["road_base"], (gm["road_A"] if (gx + gy) % 2 == 0 else gm["road_B"])
                stud = False
                ex = 13.74
                iz = 12.86
                stats["road"] += 1
            elif kind == "center":
                top_z = CENTER_Y
                base_mat, inlay_mat = gm["center_base"], (gm["center_A"] if (gx + gy) % 2 == 0 else gm["center_B"])
                stud = True
                ex = 13.70
                iz = 12.78
                stats["center"] += 1
            elif kind == "SE":
                top_z = SE_POOL_Y
                base_mat, inlay_mat = gm["pool_base"], gm["pool_water"]
                stud = False
                ex = 13.72
                iz = 13.16
                stats["corner"] += 1
            elif kind in ("NW", "NE", "SW"):
                top_z = BUILD_Y
                base_mat, inlay_mat = gm["corner_base"], (gm["corner_A"] if (gx + gy) % 2 == 0 else gm["corner_B"])
                stud = False
                ex = 13.72
                iz = 12.82
                stats["corner"] += 1
            else:
                # N / S / E / W 可建 1×1 地块
                top_z = BUILD_Y
                base_mat = gm[f"{kind}_base"]
                inlay_mat = gm[f"{kind}_A"] if (gx + gy) % 2 == 0 else gm[f"{kind}_B"]
                stud = True
                ex = 13.72
                iz = 12.82
                stats[kind] += 1

            # 母板：13.72m×13.72m×0.30m，倒角 0.06m
            bevel_box(f"Tile_{gx:02d}_{gy:02d}_Slab", col_tiles, base_mat, (cx, cy, top_z - 0.21), (ex, ex, 0.30), bevel=0.06)
            # 嵌板：12.82m，形成 0.45m 宽的内退边线
            if kind == "SE":
                bevel_box(f"Tile_{gx:02d}_{gy:02d}_Pool", col_tiles, inlay_mat, (cx, cy, top_z - 0.035), (iz, iz, 0.07), bevel=0.02)
            else:
                bevel_box(f"Tile_{gx:02d}_{gy:02d}_Inlay", col_tiles, inlay_mat, (cx, cy, top_z - 0.03), (iz, iz, 0.06), bevel=0.025)
            # 四角鎏金界钉：可建地块 / 圣坛地块上空置清晰可辨
            if stud:
                ss = 0.58
                off = 5.90
                for si, (sx, sy) in enumerate([(-off, -off), (off, -off), (-off, off), (off, off)]):
                    bevel_box(f"Tile_{gx:02d}_{gy:02d}_Stud{si}", col_tiles, gm["gold"], (cx + sx, cy + sy, top_z + 0.025), (ss, ss, 0.05), bevel=0.02)
            # 道路嵌板中心细金线（不遮格缝，只强调道路走向）
            if kind == "road":
                if gx in ROAD_COLS:
                    bevel_box(f"Tile_{gx:02d}_{gy:02d}_CenterLine", col_tiles, gm["road_line"], (cx, cy, top_z + 0.006), (0.12, 11.4, 0.012), bevel=0.0)
                if gy in ROAD_ROWS:
                    bevel_box(f"Tile_{gx:02d}_{gy:02d}_CenterLineH", col_tiles, gm["road_line"], (cx, cy, top_z + 0.008), (11.4, 0.12, 0.012), bevel=0.0)

    print("[网格] 地块统计:", stats, "合计", sum(stats.values()))
    assert stats["N"] == stats["S"] == stats["E"] == stats["W"] == 9, "每区必须恰有 3×3=9 个 1×1 可建格"
    assert stats["road"] == 40 and stats["center"] == 9 and stats["corner"] == 36

    # 4.2 中央 3×3 圣碑高台（顶面 12.45m，比普通地块高 1.27m）
    bevel_box("CenterTerrace_Plinth", col_infra, gm["stone_dark"], (0, 0, 11.31), (41.7, 41.7, 1.46), bevel=0.10)
    bevel_box("CenterTerrace_GoldBand", col_infra, gm["gold"], (0, 0, 11.72), (41.92, 41.92, 0.16), bevel=0.03)
    bevel_box("CenterTerrace_WhiteSill", col_infra, gm["stone"], (0, 0, 12.05), (41.8, 41.8, 0.14), bevel=0.04)
    bevel_box("CenterTerrace_BaseSkirt", col_infra, gm["stone_dark"], (0, 0, 11.24), (43.0, 43.0, 0.36), bevel=0.08)

    # 四向登坛石阶：从道路面 11.18 升至 12.45，每向 5 级
    step_n = 5
    step_rise = (CENTER_Y - BUILD_Y) / step_n
    step_depth = 0.72
    step_w = 9.2
    base_edge = 21.0
    for side, (dx, dy) in enumerate([(0.0, 1.0), (0.0, -1.0), (1.0, 0.0), (-1.0, 0.0)]):
        for i in range(step_n):
            dist = base_edge + (step_n - i - 0.5) * step_depth
            top_z = BUILD_Y + (i + 1) * step_rise
            px, py = dx * dist, dy * dist
            sx, sy = (step_w, step_depth + 0.02) if abs(dy) > 0.5 else (step_depth + 0.02, step_w)
            bevel_box(f"CenterTerrace_Stair_{side}_{i}", col_infra, gm["stone"], (px, py, (11.1 + top_z) * 0.5), (sx, sy, top_z - 11.1), bevel=0.045)
            # 石阶前沿鎏金压条
            edge = dist + (step_depth * 0.42) * (1 if abs(dy) > 0.5 else 0)  # 占位，下方按方向重算
            ex, ey = (px, py + dy * (step_depth * 0.42)) if abs(dy) > 0.5 else (px + dx * (step_depth * 0.42), py)
            bsx, bsy = (step_w, 0.08) if abs(dy) > 0.5 else (0.08, step_w)
            bevel_box(f"CenterTerrace_StairGold_{side}_{i}", col_infra, gm["gold"], (ex, ey, top_z + 0.012), (bsx, bsy, 0.024), bevel=0.0)
        # 石阶两侧鎏金望柱
        for side_sgn in (-1.0, 1.0):
            for k, dist2 in enumerate((base_edge + 0.55, base_edge + 3.55)):
                if abs(dy) > 0.5:
                    px, py = side_sgn * (step_w * 0.5 + 0.32), dy * dist2
                else:
                    px, py = dx * dist2, side_sgn * (step_w * 0.5 + 0.32)
                top_h = 1.45 if k == 1 else 1.78
                bevel_box(f"CenterTerrace_Post_{side}_{side_sgn}_{k}", col_infra, gm["stone"], (px, py, 11.18 + top_h * 0.5), (0.34, 0.34, top_h), bevel=0.05)
                bevel_box(f"CenterTerrace_PostCap_{side}_{side_sgn}_{k}", col_infra, gm["gold"], (px, py, 11.18 + top_h + 0.10), (0.48, 0.48, 0.2), bevel=0.06)
    return stats


# ==============================================================================
# 4.5 自然地表版基层：草甸 / 金沙 / 瑞雪 / 碧水 + 细象牙金网格线（参考松汀营造）
# ==============================================================================
GROUND_Y = 11.01


def build_natural_ground_materials():
    def mat(name, col, rough=0.80, metal=0.02, emi=None, estr=0.0):
        return make_pbr_mat(name, base_color=col, roughness=rough, metallic=metal, emission_color=emi, emission_strength=estr)

    m = {}
    # 自然地表三色一组，逐格轻微变化，远看是连片草甸 / 沙地 / 雪原，近看有 1×1 地块层次
    palettes = {
        "N": [(0.075, 0.235, 0.060, 1.0), (0.105, 0.275, 0.070, 1.0), (0.140, 0.315, 0.082, 1.0)],
        "S": [(0.125, 0.270, 0.060, 1.0), (0.160, 0.315, 0.075, 1.0), (0.195, 0.345, 0.085, 1.0)],
        "E": [(0.340, 0.230, 0.100, 1.0), (0.400, 0.280, 0.130, 1.0), (0.290, 0.200, 0.090, 1.0)],
        "W": [(0.300, 0.360, 0.420, 1.0), (0.360, 0.420, 0.480, 1.0), (0.260, 0.320, 0.380, 1.0)],
        "NW": [(0.300, 0.370, 0.430, 1.0), (0.360, 0.430, 0.490, 1.0), (0.260, 0.330, 0.390, 1.0)],
        "NE": [(0.245, 0.375, 0.215, 1.0), (0.300, 0.430, 0.245, 1.0), (0.205, 0.335, 0.190, 1.0)],
        "SW": [(0.150, 0.135, 0.120, 1.0), (0.205, 0.180, 0.155, 1.0), (0.115, 0.105, 0.100, 1.0)],
        "pool": [(0.035, 0.280, 0.310, 1.0), (0.050, 0.330, 0.360, 1.0), (0.028, 0.240, 0.280, 1.0)],
        "road": [(0.240, 0.225, 0.190, 1.0), (0.210, 0.200, 0.170, 1.0), (0.270, 0.250, 0.210, 1.0)],
    }
    for key, cols in palettes.items():
        for i, c in enumerate(cols):
            nm = f"Mat_NG_{key}_{i}"
            if key == "pool":
                m[f"{key}_{i}"] = mat(nm, c, 0.10, 0.28)
            elif key == "SW":
                m[f"{key}_{i}"] = mat(nm, c, 0.86, 0.02)
            else:
                m[f"{key}_{i}"] = mat(nm, c, 0.86, 0.0)
    # 网格线：温润象牙金，不刺眼，在草地、金沙、雪地、碧水上都清晰可读
    m["line"] = mat("Mat_NG_SurveyLine", (0.72, 0.65, 0.47, 1.0), 0.58, 0.08, (0.95, 0.82, 0.55), 0.08)
    m["line_snow"] = mat("Mat_NG_SnowLine", (0.16, 0.22, 0.30, 1.0), 0.55, 0.10, (0.30, 0.42, 0.55), 0.06)
    m["line_center"] = mat("Mat_NG_CenterGoldLine", (0.80, 0.58, 0.22, 1.0), 0.32, 0.72, (0.95, 0.72, 0.3), 0.10)
    m["line_pool"] = mat("Mat_NG_PoolLine", (0.56, 0.74, 0.70, 1.0), 0.35, 0.10, (0.40, 0.80, 0.80), 0.12)
    # 青石街巷：浅暖灰石板 + 两道车辙石带 + 中心浅金嵌石
    m["road_band"] = mat("Mat_NG_RoadCobbleBand", (0.32, 0.29, 0.23, 1.0), 0.66, 0.03)
    m["road_center"] = mat("Mat_NG_RoadCenterInlay", (0.44, 0.39, 0.29, 1.0), 0.52, 0.06)
    m["road_medallion"] = mat("Mat_NG_RoadMedallion", (0.36, 0.33, 0.27, 1.0), 0.56, 0.05)
    m["road_joint"] = mat("Mat_NG_RoadJoint", (0.13, 0.125, 0.11, 1.0), 0.78, 0.02)
    # 中央圣坛汉白玉
    m["center_base"] = mat("Mat_NG_CenterBase", (0.055, 0.085, 0.088, 1.0), 0.50, 0.10, None, 0.0)
    m["center_0"] = mat("Mat_NG_CenterJadeA", (0.255, 0.305, 0.285, 1.0), 0.50, 0.06, None, 0.0)
    m["center_1"] = mat("Mat_NG_CenterJadeB", (0.215, 0.265, 0.250, 1.0), 0.52, 0.06, None, 0.0)
    m["stone"] = mat("Mat_NG_WhiteJade", (0.40, 0.40, 0.355, 1.0), 0.58, 0.04, None, 0.0)
    m["stone_dark"] = mat("Mat_NG_DeepJade", (0.060, 0.090, 0.092, 1.0), 0.52, 0.08, None, 0.0)
    m["gold"] = mat("Mat_NG_Gold", (0.62, 0.45, 0.16, 1.0), 0.28, 0.78, (0.95, 0.68, 0.24), 0.10)
    # 草簇、野花、砂石、雪团、余烬
    m["tuft"] = mat("Mat_NG_Tuft", (0.075, 0.235, 0.060, 1.0), 0.86, 0.0, None, 0.0)
    m["tuft_light"] = mat("Mat_NG_TuftLight", (0.17, 0.35, 0.10, 1.0), 0.84, 0.0, None, 0.0)
    m["dry"] = mat("Mat_NG_DryGrass", (0.43, 0.36, 0.18, 1.0), 0.88, 0.0, None, 0.0)
    m["flower_white"] = mat("Mat_NG_FlowerWhite", (0.85, 0.84, 0.72, 1.0), 0.70, 0.0, (0.9, 0.88, 0.75), 0.15)
    m["flower_yellow"] = mat("Mat_NG_FlowerYellow", (0.88, 0.63, 0.13, 1.0), 0.66, 0.0, (0.95, 0.68, 0.16), 0.20)
    m["flower_pink"] = mat("Mat_NG_FlowerPink", (0.80, 0.36, 0.34, 1.0), 0.70, 0.0, (0.85, 0.38, 0.36), 0.12)
    m["flower_blue"] = mat("Mat_NG_FlowerBlue", (0.26, 0.42, 0.70, 1.0), 0.66, 0.0, (0.3, 0.5, 0.8), 0.12)
    m["snow_clump"] = mat("Mat_NG_SnowClump", (0.48, 0.54, 0.59, 1.0), 0.66, 0.0, None, 0.0)
    m["pebble"] = mat("Mat_NG_Pebble", (0.30, 0.31, 0.31, 1.0), 0.72, 0.02, None, 0.0)
    m["ice_bit"] = mat("Mat_NG_IceBit", (0.36, 0.58, 0.68, 1.0), 0.20, 0.10, (0.4, 0.7, 0.85), 0.20)
    m["ember"] = mat("Mat_NG_Ember", (1.0, 0.40, 0.10, 1.0), 0.40, 0.0, (1.0, 0.32, 0.06), 2.2)
    return m


def _ground_tile(col, name, mat, cx, cy, top_z):
    """一块与邻格无缝相接的地表薄片（14m×14m），顶面即自然地面，格缝由网格线覆盖。"""
    return bevel_box(name, col, mat, (cx, cy, top_z - 0.0225), (14.0, 14.0, 0.045), bevel=0.0)


def _meadow_decor(col, gx, gy, cx, cy, theme, mats):
    """可建格上的小型草簇 / 野花 / 碎雪 / 砂石装饰；全部位于建筑台基半径 5.3m 以内，
    一旦玩家在该格建造，装饰自然被 11.4m 台基盖住，不影响 1×1 逻辑与观感。"""
    rng = random.Random(gx * 9173 + gy * 3571 + 29)
    n_clusters = 4
    for k in range(n_clusters):
        ang = rng.uniform(0.0, math.tau)
        rad = rng.uniform(0.8, 4.6)
        px = cx + math.cos(ang) * rad
        py = cy + math.sin(ang) * rad
        if theme in ("N", "S", "NE"):
            for b in range(3):
                ox, oy = rng.uniform(-0.28, 0.28), rng.uniform(-0.28, 0.28)
                h = rng.uniform(0.34, 0.72)
                add_prim("cyl", f"Decor_{gx}_{gy}_{k}_Grass{b}", col, mats["tuft"] if b % 2 == 0 else mats["tuft_light"],
                         loc=(px + ox, py + oy, GROUND_Y + h * 0.5), rot=(rng.uniform(-0.18, 0.18), rng.uniform(-0.18, 0.18), 0.0),
                         segments=5, r1=rng.uniform(0.14, 0.22), r2=0.015, depth=h)
            if theme == "NE":
                flower_key = "flower_white" if (gx + gy + k) % 2 == 0 else "flower_yellow"
            else:
                flower_key = "flower_white" if (gx + gy + k) % 3 == 0 else ("flower_yellow" if (gx + gy + k) % 3 == 1 else "flower_pink")
            for f in range(2):
                ox, oy = rng.uniform(-0.55, 0.55), rng.uniform(-0.55, 0.55)
                add_prim("sphere", f"Decor_{gx}_{gy}_{k}_Flower{f}", col, mats[flower_key],
                         loc=(px + ox, py + oy, GROUND_Y + rng.uniform(0.34, 0.52)), scale=(rng.uniform(0.10, 0.16),) * 3, u=6, v=4)
        elif theme == "E":
            for b in range(3):
                ox, oy = rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3)
                h = rng.uniform(0.28, 0.55)
                add_prim("cyl", f"Decor_{gx}_{gy}_{k}_Dry{b}", col, mats["dry"],
                         loc=(px + ox, py + oy, GROUND_Y + h * 0.5), rot=(rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), 0.0),
                         segments=5, r1=rng.uniform(0.12, 0.2), r2=0.015, depth=h)
            if k == 0:
                add_prim("sphere", f"Decor_{gx}_{gy}_{k}_PebbleA", col, mats["pebble"], loc=(px + 0.4, py, GROUND_Y + 0.10), scale=(0.34, 0.28, 0.16), u=7, v=5)
                add_prim("sphere", f"Decor_{gx}_{gy}_{k}_PebbleB", col, mats["pebble"], loc=(px - 0.3, py + 0.35, GROUND_Y + 0.07), scale=(0.22, 0.18, 0.11), u=7, v=5)
            add_prim("sphere", f"Decor_{gx}_{gy}_{k}_DesertBloom", col, mats["flower_yellow"], loc=(px, py, GROUND_Y + 0.35), scale=(0.12, 0.12, 0.10), u=6, v=4)
        elif theme in ("W", "NW"):
            add_prim("sphere", f"Decor_{gx}_{gy}_{k}_SnowA", col, mats["snow_clump"], loc=(px, py, GROUND_Y + 0.10), scale=(rng.uniform(0.42, 0.7), rng.uniform(0.36, 0.6), rng.uniform(0.14, 0.24)), u=8, v=5)
            if k < 2:
                add_prim("cyl", f"Decor_{gx}_{gy}_{k}_IceBladeA", col, mats["ice_bit"], loc=(px + 0.35, py - 0.2, GROUND_Y + 0.32), rot=(0.15, -0.1, 0.3), segments=5, r1=0.10, r2=0.01, depth=0.62)
                add_prim("cyl", f"Decor_{gx}_{gy}_{k}_IceBladeB", col, mats["ice_bit"], loc=(px + 0.5, py + 0.1, GROUND_Y + 0.24), rot=(-0.2, 0.12, 0.8), segments=5, r1=0.08, r2=0.01, depth=0.46)
            else:
                add_prim("sphere", f"Decor_{gx}_{gy}_{k}_WinterBud", col, mats["flower_white"], loc=(px - 0.2, py + 0.2, GROUND_Y + 0.26), scale=(0.12, 0.12, 0.12), u=6, v=4)
        elif theme == "SW":
            add_prim("sphere", f"Decor_{gx}_{gy}_{k}_BasaltA", col, mats["pebble"], loc=(px, py, GROUND_Y + 0.09), scale=(rng.uniform(0.3, 0.5), rng.uniform(0.26, 0.42), rng.uniform(0.14, 0.22)), u=6, v=4)
            if k == 0 or k == 2:
                add_prim("sphere", f"Decor_{gx}_{gy}_{k}_Ember", col, mats["ember"], loc=(px + 0.25, py - 0.1, GROUND_Y + 0.13), scale=(0.12, 0.12, 0.08), u=6, v=4)


def build_natural_ground_and_plaza(col_tiles, col_infra, gm):
    """11×11 自然地表：草甸/沙地/雪原/碧水 + 细象牙金网格线 + 青石街巷 + 中央圣碑高台。"""
    stats = {"N": 0, "S": 0, "E": 0, "W": 0, "road": 0, "center": 0, "corner": 0}
    zone_to_pal = {"NW": "NW", "NE": "NE", "SW": "SW", "SE": "pool"}

    for gy in range(GRID_N):
        for gx in range(GRID_N):
            cx, cy = cell_center_bl(gx, gy)
            kind = cell_kind(gx, gy)
            rng = random.Random(gx * 131 + gy * 977 + 7)
            if kind == "center":
                top_z = CENTER_Y
                mat_base = gm["center_base"]
                mat_in = gm["center_0"] if (gx + gy) % 2 == 0 else gm["center_1"]
                bevel_box(f"CenterTile_{gx:02d}_{gy:02d}_Slab", col_tiles, mat_base, (cx, cy, top_z - 0.21), (13.72, 13.72, 0.30), bevel=0.06)
                bevel_box(f"CenterTile_{gx:02d}_{gy:02d}_Inlay", col_tiles, mat_in, (cx, cy, top_z - 0.03), (12.82, 12.82, 0.06), bevel=0.025)
                stats["center"] += 1
                continue
            if kind == "SE":
                top_z = SE_POOL_Y
                pal_key = "pool"
                stats["corner"] += 1
                line_mat = gm["line_pool"]
            elif kind in ("NW", "NE", "SW"):
                top_z = GROUND_Y
                pal_key = zone_to_pal[kind]
                stats["corner"] += 1
                line_mat = gm["line_snow"] if kind == "NW" else gm["line"]
            elif kind == "road":
                top_z = GROUND_Y
                pal_key = "road"
                stats["road"] += 1
                line_mat = gm["line"]
            else:
                top_z = GROUND_Y
                pal_key = kind
                stats[kind] += 1
                line_mat = gm["line_snow"] if kind == "W" else gm["line"]

            # 1) 14m×14m 自然地表薄片（无缝相接，不同格有 3 种细微色差）
            mat_idx = rng.randrange(3)
            _ground_tile(col_tiles, f"Ground_{gx:02d}_{gy:02d}", gm[f"{pal_key}_{mat_idx}"], cx, cy, top_z)

            # 2) 细象牙金网格线：每格只画北边与西边，最外圈补东/南边，天然避免重面
            z_line = top_z + 0.020
            bevel_box(f"GridLine_{gx:02d}_{gy:02d}_N", col_tiles, line_mat, (cx, cy + 7.0, z_line), (14.16, 0.18, 0.04), bevel=0.0)
            bevel_box(f"GridLine_{gx:02d}_{gy:02d}_W", col_tiles, line_mat, (cx - 7.0, cy, z_line), (0.18, 14.0, 0.04), bevel=0.0)
            if gx == GRID_N - 1:
                bevel_box(f"GridLine_{gx:02d}_{gy:02d}_E", col_tiles, line_mat, (cx + 7.0, cy, z_line), (0.18, 14.0, 0.04), bevel=0.0)
            if gy == GRID_N - 1:
                bevel_box(f"GridLine_{gx:02d}_{gy:02d}_S", col_tiles, line_mat, (cx, cy - 7.0, z_line), (14.16, 0.18, 0.04), bevel=0.0)

            # 3) 道路：两道浅色车辙石带 + 中心嵌石；路口为菱形石徽
            if kind == "road":
                is_v = gx in ROAD_COLS
                is_h = gy in ROAD_ROWS
                if is_v and is_h:
                    bevel_box(f"RoadMedallion_{gx:02d}_{gy:02d}_Outer", col_tiles, gm["road_medallion"],
                              (cx, cy, top_z + 0.014), (4.8, 4.8, 0.028), bevel=0.03, rot=(0, 0, math.pi * 0.25))
                    bevel_box(f"RoadMedallion_{gx:02d}_{gy:02d}_Gold", col_tiles, gm["line"],
                              (cx, cy, top_z + 0.030), (2.7, 2.7, 0.022), bevel=0.02, rot=(0, 0, math.pi * 0.25))
                elif is_v:
                    for side in (-1, 1):
                        bevel_box(f"RoadBand_{gx:02d}_{gy:02d}_{side}", col_tiles, gm["road_band"],
                                  (cx + side * 3.15, cy, top_z + 0.014), (0.42, 13.2, 0.028), bevel=0.02)
                    bevel_box(f"RoadInlay_{gx:02d}_{gy:02d}", col_tiles, gm["road_center"],
                              (cx, cy, top_z + 0.015), (0.26, 11.6, 0.03), bevel=0.0)
                elif is_h:
                    for side in (-1, 1):
                        bevel_box(f"RoadBand_{gx:02d}_{gy:02d}_{side}", col_tiles, gm["road_band"],
                                  (cx, cy + side * 3.15, top_z + 0.014), (13.2, 0.42, 0.028), bevel=0.02)
                    bevel_box(f"RoadInlay_{gx:02d}_{gy:02d}", col_tiles, gm["road_center"],
                              (cx, cy, top_z + 0.015), (11.6, 0.26, 0.03), bevel=0.0)

            # 4) 可建格的小草丛 / 野花（奇观格保持干净，把空间让给四角神话景观）
            if kind in ("N", "S", "E", "W"):
                _meadow_decor(col_tiles, gx, gy, cx, cy, kind, gm)
            elif kind == "SE":
                pass

    # 流沙河池面三圈浅碧涟漪（中心格）
    scx, scy = cell_center_bl(9, 9)
    for ri, rad in enumerate((3.3, 6.0, 8.7)):
        add_prim("torus", f"SE_PoolRipple_{ri}", col_tiles, gm["line_pool"],
                 loc=(scx, scy, SE_POOL_Y + 0.032 + ri * 0.006), R=rad, r=0.065, segments=44, sides=6)

    print("[自然地面] 地块统计:", stats, "合计", sum(stats.values()))
    assert stats["N"] == stats["S"] == stats["E"] == stats["W"] == 9, "每区必须恰有 3×3=9 个 1×1 可建格"
    assert stats["road"] == 40 and stats["center"] == 9 and stats["corner"] == 36

    # 中央 3×3 圣碑高台（12.45m）：墨玉高台 + 汉白玉顶板 + 鎏金线脚
    bevel_box("CenterTerrace_Plinth", col_infra, gm["stone_dark"], (0, 0, 11.31), (41.7, 41.7, 1.46), bevel=0.10)
    bevel_box("CenterTerrace_GoldBand", col_infra, gm["gold"], (0, 0, 11.72), (41.92, 41.92, 0.16), bevel=0.03)
    bevel_box("CenterTerrace_WhiteSill", col_infra, gm["stone"], (0, 0, 12.05), (41.8, 41.8, 0.14), bevel=0.04)
    bevel_box("CenterTerrace_BaseSkirt", col_infra, gm["stone_dark"], (0, 0, 11.24), (43.0, 43.0, 0.36), bevel=0.08)
    # 圣坛九宫金线：4 纵 + 4 横，坐标 -21 / -7 / +7 / +21
    for i, off in enumerate((-21.0, -7.0, 7.0, 21.0)):
        bevel_box(f"CenterGridLine_V{i}", col_tiles, gm["line_center"], (off, 0.0, CENTER_Y + 0.021), (0.20, 42.16, 0.042), bevel=0.0)
        bevel_box(f"CenterGridLine_H{i}", col_tiles, gm["line_center"], (0.0, off, CENTER_Y + 0.021), (42.16, 0.20, 0.042), bevel=0.0)

    # 四向登坛石阶：从街巷面 11.06 升至 12.45，每向 5 级
    step_n = 5
    step_rise = (CENTER_Y - BUILD_Y) / step_n
    step_depth = 0.72
    step_w = 9.2
    base_edge = 21.0
    for side, (dx, dy) in enumerate([(0.0, 1.0), (0.0, -1.0), (1.0, 0.0), (-1.0, 0.0)]):
        for i in range(step_n):
            dist = base_edge + (step_n - i - 0.5) * step_depth
            top_z = BUILD_Y + (i + 1) * step_rise
            px, py = dx * dist, dy * dist
            sx, sy = (step_w, step_depth + 0.02) if abs(dy) > 0.5 else (step_depth + 0.02, step_w)
            bevel_box(f"CenterTerrace_Stair_{side}_{i}", col_infra, gm["stone"], (px, py, (10.98 + top_z) * 0.5), (sx, sy, top_z - 10.98), bevel=0.045)
            if abs(dy) > 0.5:
                ex, ey = px, py + dy * (step_depth * 0.42)
                bsx, bsy = step_w, 0.08
            else:
                ex, ey = px + dx * (step_depth * 0.42), py
                bsx, bsy = 0.08, step_w
            bevel_box(f"CenterTerrace_StairGold_{side}_{i}", col_infra, gm["gold"], (ex, ey, top_z + 0.012), (bsx, bsy, 0.024), bevel=0.0)
        for side_sgn in (-1.0, 1.0):
            for k, dist2 in enumerate((base_edge + 0.55, base_edge + 3.55)):
                if abs(dy) > 0.5:
                    px, py = side_sgn * (step_w * 0.5 + 0.32), dy * dist2
                else:
                    px, py = dx * dist2, side_sgn * (step_w * 0.5 + 0.32)
                top_h = 1.45 if k == 1 else 1.78
                bevel_box(f"CenterTerrace_Post_{side}_{side_sgn}_{k}", col_infra, gm["stone"], (px, py, BUILD_Y + top_h * 0.5), (0.34, 0.34, top_h), bevel=0.05)
                bevel_box(f"CenterTerrace_PostCap_{side}_{side_sgn}_{k}", col_infra, gm["gold"], (px, py, BUILD_Y + top_h + 0.10), (0.48, 0.48, 0.2), bevel=0.06)
    return stats


# ==============================================================================
# 5. 四角神话遗迹（全部落在四角 3×3 街区内，基座贴合地面）
# ==============================================================================
def build_grid_wonders(col_wonders):
    nature_dir = os.path.join(ROOT, "assets", "nature")
    mat_ice = make_pbr_mat("Mat_Grid_IceCrystal", base_color=(0.72, 0.92, 0.98, 1.0), roughness=0.15, metallic=0.10,
                           emission_color=(0.44, 0.84, 0.96), emission_strength=0.65, alpha=0.88)
    mat_snow_jade = make_pbr_mat("Mat_Grid_SnowJade", base_color=(0.74, 0.78, 0.81, 1.0), roughness=0.52, metallic=0.04)
    mat_cyan_roof = make_pbr_mat("Mat_Grid_KunlunCyanGlaze", base_color=(0.07, 0.30, 0.34, 1.0), roughness=0.34, metallic=0.16)
    mat_gold = make_pbr_mat("Mat_Grid_MythGold", base_color=(0.80, 0.58, 0.21, 1.0), roughness=0.30, metallic=0.78,
                            emission_color=(0.95, 0.72, 0.28), emission_strength=0.28)
    mat_verm = make_pbr_mat("Mat_Grid_MythVermilion", base_color=(0.50, 0.11, 0.08, 1.0), roughness=0.42)
    mat_glow = make_pbr_mat("Mat_Grid_MythAmberGlow", base_color=(1.0, 0.70, 0.28, 1.0), roughness=0.30,
                            emission_color=(1.0, 0.62, 0.18), emission_strength=3.6)
    mat_ruin_stone = make_pbr_mat("Mat_Grid_RuinStone", base_color=(0.16, 0.15, 0.14, 1.0), roughness=0.76, metallic=0.12)
    mat_chain = make_pbr_mat("Mat_Grid_BronzeChain", base_color=(0.20, 0.28, 0.25, 1.0), roughness=0.45, metallic=0.68)
    mat_water = make_pbr_mat("Mat_Grid_WonderWater", base_color=(0.045, 0.34, 0.37, 1.0), roughness=0.12, metallic=0.22)
    mat_jade = make_pbr_mat("Mat_Grid_WonderJade", base_color=(0.76, 0.80, 0.76, 1.0), roughness=0.48, metallic=0.05)

    # ------------------------------------------------------------------
    # (1) 西北街（gx 0..2, gy 0..2）| 天山天池：镜池、雪峰、冰晶、瑶池仙榭
    # ------------------------------------------------------------------
    cx, cy = -56.0, 56.0
    # 抬高 0.1m 的汉白玉池沿与镜面碧水（压住 3×3 街心，同时不遮外围网格）
    add_prim("cyl", "NW_Tianshan_PoolBed", col_wonders, mat_ruin_stone, loc=(cx, cy, 11.11), segments=40, r1=7.1, r2=7.1, depth=0.14)
    add_prim("cyl", "NW_Tianshan_MirrorWater", col_wonders, mat_water, loc=(cx, cy, 11.23), segments=40, r1=6.75, r2=6.75, depth=0.08)
    add_prim("torus", "NW_Tianshan_PoolRim", col_wonders, mat_snow_jade, loc=(cx, cy, 11.24), R=7.05, r=0.30, segments=44)
    for i in range(8):
        ang = i * math.tau / 8 + math.pi / 8
        add_prim("box", f"NW_Tianshan_RimJade_{i}", col_wonders, mat_jade,
                 loc=(cx + 7.0 * math.cos(ang), cy + 7.0 * math.sin(ang), 11.30), rot=(0, 0, ang + math.pi * 0.5),
                 scale=(1.3, 0.36, 0.16))
    import_glb_objects(os.path.join(nature_dir, "Peak_Tianshou.glb"), col_wonders,
                       "NW_Tianshan_MainPeak", (cx - 7.5, cy + 9.0, 10.35), rot_z=0.55, scale=1.55)
    import_glb_objects(os.path.join(nature_dir, "Peak_Juyong.glb"), col_wonders,
                       "NW_Tianshan_SidePeak", (cx + 9.5, cy + 9.5, 10.05), rot_z=-0.80, scale=1.28)
    import_glb_objects(os.path.join(nature_dir, "Crag_Waterfall.glb"), col_wonders,
                       "NW_Tianshan_Waterfall", (cx + 12.0, cy - 1.5, 10.0), rot_z=-0.35, scale=1.28)
    import_glb_objects(os.path.join(nature_dir, "Tree_GuestPine.glb"), col_wonders,
                       "NW_Tianshan_GuestPine", (cx + 9.5, cy - 8.5, 11.0), rot_z=0.4, scale=0.88)
    # 瑶池汉白玉水榭
    pvx, pvy = cx - 1.5, cy - 4.6
    add_prim("cyl", "NW_Yaochi_JadeTerrace", col_wonders, mat_snow_jade, loc=(pvx, pvy, 11.68), segments=8, r1=4.2, r2=4.0, depth=1.0)
    add_prim("cyl", "NW_Yaochi_TerraceGoldBand", col_wonders, mat_gold, loc=(pvx, pvy, 12.12), segments=8, r1=4.05, r2=4.0, depth=0.12)
    for ca in range(6):
        ang = ca * math.tau / 6
        add_prim("cyl", f"NW_Yaochi_Col_{ca}", col_wonders, mat_verm,
                 loc=(pvx + 2.8 * math.cos(ang), pvy + 2.8 * math.sin(ang), 13.65), segments=10, r1=0.18, r2=0.16, depth=2.9)
        add_prim("sphere", f"NW_Yaochi_Lantern_{ca}", col_wonders, mat_glow,
                 loc=(pvx + 3.15 * math.cos(ang), pvy + 3.15 * math.sin(ang), 14.55), scale=(0.2, 0.2, 0.26), u=8, v=6)
    build_curved_roof("NW_Yaochi_PavRoof", col_wonders, mat_cyan_roof, mat_gold,
                      loc=(pvx, pvy, 15.15), width=5.8, depth=5.8, roof_h=2.3, overhang=0.8, oct_roof=True)
    # 冰晶灵簇
    for i, (ix, iy, ih, tilt) in enumerate([(cx + 3.4, cy + 1.6, 4.6, 0.12), (cx + 4.7, cy + 0.2, 3.4, -0.18), (cx + 1.8, cy + 0.3, 3.8, 0.15), (cx - 2.2, cy + 2.8, 3.0, -0.1)]):
        add_prim("cyl", f"NW_IceCrystal_{i}", col_wonders, mat_ice,
                 loc=(ix, iy, 11.25 + ih * 0.38), rot=(tilt, -tilt * 0.7, i * 1.1),
                 segments=6, r1=0.70, r2=0.04, depth=ih)
    # 池畔雪松与小灯
    for i, (px, py) in enumerate([(cx - 14.0, cy + 15.5), (cx - 16.5, cy + 2.0)]):
        import_glb_objects(os.path.join(nature_dir, "Tree_GuestPine.glb"), col_wonders,
                           f"NW_Tianshan_Pine_{i}", (px, py, 11.0), rot_z=0.8 + i * 0.9, scale=0.70)

    # ------------------------------------------------------------------
    # (2) 东北街（gx 8..10, gy 0..2）| 昆仑仙宫：重檐金阙、悬浮仙屿、云桥、山门
    # ------------------------------------------------------------------
    cx, cy = 56.0, 56.0
    kz = 11.28
    import_glb_objects(os.path.join(nature_dir, "Peak_Juyong.glb"), col_wonders,
                       "NE_Kunlun_CragBack", (cx + 7.2, cy + 8.2, 10.65), rot_z=2.2, scale=1.38)
    import_glb_objects(os.path.join(nature_dir, "Tree_AncientCypress.glb"), col_wonders,
                       "NE_Kunlun_CypressA", (cx - 8.8, cy + 6.2, 11.08), rot_z=0.3, scale=0.92)
    import_glb_objects(os.path.join(nature_dir, "Tree_AncientCypress.glb"), col_wonders,
                       "NE_Kunlun_CypressB", (cx + 7.0, cy - 7.2, 11.08), rot_z=1.7, scale=0.84)
    # 主仙殿（重檐凌霄金阙）
    add_prim("box", "NE_Kunlun_MainPlinth", col_wonders, mat_snow_jade, loc=(cx, cy, kz + 0.90), scale=(11.5, 8.6, 2.2))
    add_prim("box", "NE_Kunlun_PlinthGoldBand", col_wonders, mat_gold, loc=(cx, cy, kz + 1.62), scale=(11.8, 8.9, 0.2))
    for i, (sx, sy) in enumerate([(-1, 1), (1, 1), (-1, -1), (1, -1)]):
        add_prim("box", f"NE_Kunlun_FrontStair_{i}", col_wonders, mat_snow_jade,
                 loc=(cx + sx * 2.9, cy + sy * (4.3 + 0.55), kz + 0.42), scale=(1.9, 1.1, 0.84)) if sy < 0 else None
    for i, sx in enumerate((-3.6, -1.8, 0.0, 1.8, 3.6)):
        add_prim("cyl", f"NE_Kunlun_FrontCol_{i}", col_wonders, mat_verm,
                 loc=(cx + sx, cy - 3.36, kz + 2.9), segments=12, r1=0.22, r2=0.20, depth=3.4)
    add_prim("box", "NE_Kunlun_HallCore", col_wonders, mat_verm, loc=(cx, cy + 0.2, kz + 4.0), scale=(8.6, 6.0, 4.2))
    add_prim("box", "NE_Kunlun_HallGlowWin", col_wonders, mat_glow, loc=(cx, cy - 2.84, kz + 4.0), scale=(5.0, 0.10, 2.3))
    for i, sx in enumerate((-3.3, -1.6, 0.0, 1.6, 3.3)):
        add_prim("box", f"NE_Kunlun_DoorLattice_{i}", col_wonders, mat_verm,
                 loc=(cx + sx, cy - 2.92, kz + 4.0), scale=(0.16, 0.10, 2.5))
    build_curved_roof("NE_Kunlun_LowerEave", col_wonders, mat_cyan_roof, mat_gold,
                      loc=(cx, cy + 0.2, kz + 5.85), width=10.6, depth=8.0, roof_h=2.2, overhang=1.12, rot_z=-0.0)
    add_prim("box", "NE_Kunlun_UpperStory", col_wonders, mat_verm, loc=(cx, cy + 0.2, kz + 7.70), scale=(5.8, 4.2, 2.6))
    add_prim("box", "NE_Kunlun_UpperGlow", col_wonders, mat_glow, loc=(cx, cy - 1.94, kz + 7.70), scale=(3.8, 0.10, 1.5))
    for i, sx in enumerate((-2.3, -0.8, 0.8, 2.3)):
        add_prim("box", f"NE_Kunlun_UpperLattice_{i}", col_wonders, mat_verm,
                 loc=(cx + sx, cy - 2.00, kz + 7.70), scale=(0.13, 0.09, 1.62))
    build_curved_roof("NE_Kunlun_TopRoof", col_wonders, mat_cyan_roof, mat_gold,
                      loc=(cx, cy + 0.2, kz + 9.05), width=7.4, depth=5.6, roof_h=2.6, overhang=1.05)
    add_prim("torus", "NE_Kunlun_CelestialRing", col_wonders, mat_gold,
             loc=(cx, cy + 0.2, kz + 10.85), rot=(0.25, -0.2, 0), R=6.8, r=0.16, segments=44)
    add_prim("sphere", "NE_Kunlun_RoofPearl", col_wonders, mat_glow, loc=(cx, cy + 0.2, kz + 12.0), scale=(0.42, 0.42, 0.55), u=12, v=8)
    # 前方悬浮仙屿山门
    gx, gy = cx - 11.0, cy - 8.0
    add_prim("cyl", "NE_Kunlun_FloatRock", col_wonders, mat_ruin_stone, loc=(gx, gy, 10.72), segments=7, r1=3.8, r2=1.1, depth=4.6)
    add_prim("torus", "NE_Kunlun_FloatRockGoldVein", col_wonders, mat_gold, loc=(gx, gy, 11.5), R=3.45, r=0.12, segments=24)
    add_prim("cyl", "NE_Kunlun_GateDeck", col_wonders, mat_snow_jade, loc=(gx, gy, 13.06), segments=8, r1=3.9, r2=3.6, depth=0.62)
    add_prim("torus", "NE_Kunlun_GateDeckGoldRim", col_wonders, mat_gold, loc=(gx, gy, 13.39), R=3.72, r=0.11, segments=28)
    for sx_off in (-1.35, 1.35):
        add_prim("cyl", f"NE_Kunlun_GatePillar_{sx_off}", col_wonders, mat_verm,
                 loc=(gx + sx_off, gy - sx_off * 0.6, 15.25), segments=10, r1=0.22, r2=0.20, depth=2.9)
    add_prim("box", "NE_Kunlun_GateLintel", col_wonders, mat_gold, loc=(gx, gy, 16.64), rot=(0, 0, math.atan2(-0.6 * 2.7, 2.7)), scale=(3.6, 0.24, 0.26))
    build_curved_roof("NE_Kunlun_CloudGateRoof", col_wonders, mat_cyan_roof, mat_gold,
                      loc=(gx, gy, 16.80), width=4.8, depth=4.8, roof_h=2.0, overhang=0.75, oct_roof=True)
    add_prim("sphere", "NE_Kunlun_GatePearl", col_wonders, mat_glow, loc=(gx, gy, 19.1), scale=(0.24, 0.24, 0.32), u=10, v=7)
    # 汉白玉云桥：从山门向主殿前阶平缓抬升
    p_start = Vector((gx + 2.15, gy + 2.25, 13.32))
    p_end = Vector((cx - 4.85, cy - 2.65, 13.62))
    for bi in range(9):
        t = bi / 8.0
        bp = p_start.lerp(p_end, t)
        bp.z += math.sin(t * math.pi) * 1.10
        add_prim("box", f"NE_Kunlun_CloudBridge_{bi}", col_wonders, mat_snow_jade,
                 loc=bp, rot=(0, 0, math.atan2(p_end.y - p_start.y, p_end.x - p_start.x)), scale=(1.05, 2.0, 0.30))
        for side in (-0.92, 0.92):
            add_prim("box", f"NE_Kunlun_CloudBridgeRail_{bi}_{side}", col_wonders, mat_jade,
                     loc=bp + Vector((-math.sin(math.atan2(p_end.y - p_start.y, p_end.x - p_start.x)) * side,
                                      math.cos(math.atan2(p_end.y - p_start.y, p_end.x - p_start.x)) * side, 0.42)),
                     rot=(0, 0, math.atan2(p_end.y - p_start.y, p_end.x - p_start.x)), scale=(1.0, 0.14, 0.44))

    # ------------------------------------------------------------------
    # (3) 西南街（gx 0..2, gy 8..10）| 不周山：擎天断柱、悬浮柱头、玄铜锁链、地火金裂
    # ------------------------------------------------------------------
    cx, cy = -56.0, -56.0
    import_glb_objects(os.path.join(nature_dir, "Rock_Cluster.glb"), col_wonders,
                       "SW_Buzhou_RocksA", (cx - 6.5, cy - 6.0, 11.15), rot_z=0.9, scale=2.0)
    import_glb_objects(os.path.join(nature_dir, "Rock_Cluster.glb"), col_wonders,
                       "SW_Buzhou_RocksB", (cx + 8.0, cy - 7.5, 10.95), rot_z=2.5, scale=1.7)
    import_glb_objects(os.path.join(nature_dir, "Rock_Cluster.glb"), col_wonders,
                       "SW_Buzhou_RocksC", (cx - 9.0, cy + 7.0, 11.0), rot_z=1.6, scale=1.45)
    tilt_rot = (math.radians(14), math.radians(-11), math.radians(22))
    add_prim("cyl", "SW_Buzhou_BrokenPillar_Lower", col_wonders, mat_ruin_stone,
             loc=(cx, cy, 21.15), rot=tilt_rot, segments=12, r1=4.2, r2=3.5, depth=17.5)
    add_prim("cyl", "SW_Buzhou_MoltenCore", col_wonders, mat_glow,
             loc=(cx + 1.6, cy + 1.4, 29.55), rot=tilt_rot, segments=10, r1=2.4, r2=2.1, depth=1.6)
    add_prim("cyl", "SW_Buzhou_FloatingCapital", col_wonders, mat_ruin_stone,
             loc=(cx + 4.5, cy + 3.5, 35.55), rot=(math.radians(24), math.radians(-18), 0.4), segments=12, r1=3.3, r2=3.9, depth=6.2)
    add_prim("torus", "SW_Buzhou_BronzeCollar", col_wonders, mat_gold,
             loc=(cx - 0.25, cy - 0.25, 20.25), rot=tilt_rot, R=4.05, r=0.28, segments=24)
    for fi, (fx, fy, fz, fs) in enumerate([
        (7.0, -0.5, 31.2, 1.5), (-2.5, 5.0, 32.9, 1.8), (2.0, -3.5, 33.7, 1.3), (8.5, 5.5, 27.2, 1.2)
    ]):
        add_prim("cyl", f"SW_Buzhou_FloatShard_{fi}", col_wonders, mat_ruin_stone,
                 loc=(cx + fx, cy + fy, fz), rot=(fi * 0.7, fi * 1.1, fi * 0.5), segments=5, r1=fs, r2=fs * 0.3, depth=fs * 2.1)
    for ci, (ax, ay, az) in enumerate([(cx - 9.5, cy - 7.5, 11.55), (cx + 10.5, cy - 7.5, 11.45), (cx - 8.5, cy + 8.5, 11.4)]):
        p0 = Vector((ax, ay, az))
        p1 = Vector((cx + 0.8, cy + 0.5, 25.15))
        links_n = 11
        for li in range(links_n):
            t = li / (links_n - 1)
            lp = p0.lerp(p1, t)
            lp.z -= math.sin(t * math.pi) * 1.1
            d_vec = (p1 - p0).normalized()
            rot_q = d_vec.to_track_quat('Z', 'Y').to_euler()
            add_prim("box", f"SW_Buzhou_Chain_{ci}_{li}", col_wonders, mat_chain,
                     loc=lp, rot=rot_q, scale=(0.45, 0.25 if li % 2 == 0 else 0.55, 1.35))
    add_prim("box", "SW_Buzhou_LeylineGlowA", col_wonders, mat_glow, loc=(cx + 1.0, cy - 0.3, 11.23), rot=(0, 0, -0.55), scale=(15.5, 1.0, 0.16))
    add_prim("box", "SW_Buzhou_LeylineGlowB", col_wonders, mat_glow, loc=(cx - 0.6, cy + 1.2, 11.23), rot=(0, 0, 0.95), scale=(10.0, 0.65, 0.14))
    add_prim("box", "SW_Buzhou_RiftSlabA", col_wonders, mat_ruin_stone, loc=(cx + 0.6, cy, 11.14), rot=(0, 0, -0.55), scale=(15.0, 2.0, 0.16))
    add_prim("box", "SW_Buzhou_RiftSlabB", col_wonders, mat_ruin_stone, loc=(cx - 0.8, cy + 0.8, 11.13), rot=(0, 0, 0.95), scale=(9.6, 1.4, 0.14))

    # ------------------------------------------------------------------
    # (4) 东南街（gx 8..10, gy 8..10）| 流沙河：弱水漩涡、镇河古碑、浮石河灯
    # ------------------------------------------------------------------
    cx, cy = 56.0, -56.0
    add_prim("torus", "SE_Liusha_VortexSeal_Outer", col_wonders, mat_gold, loc=(cx, cy, 11.06), R=7.55, r=0.24, segments=44)
    add_prim("torus", "SE_Liusha_VortexSeal_Mid", col_wonders, mat_jade, loc=(cx, cy, 11.05), R=6.2, r=0.14, segments=40)
    add_prim("torus", "SE_Liusha_VortexSeal_Inner", col_wonders, mat_glow, loc=(cx, cy, 11.13), R=4.05, r=0.17, segments=34)
    add_prim("torus", "SE_Liusha_VortexSeal_Heart", col_wonders, mat_gold, loc=(cx, cy, 11.16), R=2.25, r=0.13, segments=28)
    add_prim("cyl", "SE_Liusha_CenterObelisk", col_wonders, mat_ruin_stone, loc=(cx, cy, 14.55), segments=6, r1=1.45, r2=0.85, depth=8.5)
    for i in range(4):
        ang = i * math.pi * 0.5 + math.pi * 0.25
        add_prim("box", f"SE_Liusha_ObeliskGlyph_{i}", col_wonders, mat_glow,
                 loc=(cx + 1.15 * math.cos(ang), cy + 1.15 * math.sin(ang), 15.3), rot=(0, 0, ang),
                 scale=(0.08, 0.6, 2.6))
    add_prim("sphere", "SE_Liusha_TopBeacon", col_wonders, mat_glow, loc=(cx, cy, 19.25), scale=(0.66, 0.66, 0.86), u=12, v=8)
    add_prim("torus", "SE_Liusha_BeaconHalo", col_wonders, mat_gold, loc=(cx, cy, 19.25), rot=(0.35, 0.2, 0), R=1.65, r=0.10, segments=28)
    floats = [
        (5.2, 0.0, 11.22), (3.85, 4.29, 11.48), (-1.99, 6.15, 11.22),
        (-8.03, 2.74, 11.48), (-8.41, -4.27, 11.22), (-1.23, -9.25, 11.48), (8.74, -7.11, 11.22),
    ]
    for si, (fx, fy, fz) in enumerate(floats):
        sx_, sy_ = cx + fx, cy + fy
        add_prim("cyl", f"SE_Liusha_FloatStone_{si}", col_wonders, mat_ruin_stone, loc=(sx_, sy_, fz), segments=7, r1=1.28, r2=0.72, depth=1.05)
        add_prim("sphere", f"SE_Liusha_RiverLantern_{si}", col_wonders, mat_glow, loc=(sx_, sy_, fz + 0.72), scale=(0.38, 0.38, 0.42), u=10, v=7)
        add_prim("cyl", f"SE_Liusha_LotusSeat_{si}", col_wonders, mat_jade, loc=(sx_, sy_, fz + 0.53), segments=10, r1=0.62, r2=0.55, depth=0.08)
        if si in (2, 5):
            add_prim("box", f"SE_Liusha_BrokenStele_{si}", col_wonders, mat_ruin_stone,
                     loc=(sx_ + 0.35, sy_, fz + 1.75), rot=(0.08, -0.12, si * 0.5), scale=(1.1, 0.42, 3.4))
            add_prim("box", f"SE_Liusha_BrokenSteleGlow_{si}", col_wonders, mat_glow,
                     loc=(sx_ + 0.35, sy_ - 0.22, fz + 1.78), rot=(0.08, -0.12, si * 0.5), scale=(0.32, 0.05, 1.9))
    # 池面莲灯与四角镇水石
    for i, (lx, ly) in enumerate([(-11.5, -11.5), (11.5, -11.5), (-11.5, 11.5), (11.5, 11.5)]):
        add_prim("torus", f"SE_Liusha_CornerSeal_{i}", col_wonders, mat_gold, loc=(cx + lx, cy + ly, 11.04), R=1.05, r=0.10, segments=24)
        add_prim("sphere", f"SE_Liusha_CornerOrb_{i}", col_wonders, mat_glow, loc=(cx + lx, cy + ly, 11.25), scale=(0.28, 0.28, 0.36), u=10, v=7)


# ==============================================================================
# 6. 固定街坊设施：望龙台牌坊、四角路口的宫灯、道路灯柱、外缘古树与界柱
# ==============================================================================
def _simple_lantern(col, name, x, y, base_z, pole_h=3.2, lamp_s=0.28, big=False):
    mat_wood = make_pbr_mat("Mat_Grid_StreetWood", base_color=(0.36, 0.15, 0.10, 1.0), roughness=0.55, metallic=0.04)
    mat_stone = make_pbr_mat("Mat_Grid_StreetStone", base_color=(0.62, 0.60, 0.54, 1.0), roughness=0.70, metallic=0.02)
    mat_lamp = make_pbr_mat("Mat_Grid_StreetLampGlow", base_color=(1.0, 0.80, 0.42, 1.0), roughness=0.30,
                            emission_color=(1.0, 0.68, 0.24), emission_strength=3.2)
    mat_roof = make_pbr_mat("Mat_Grid_StreetLampRoof", base_color=(0.13, 0.21, 0.24, 1.0), roughness=0.40, metallic=0.12)
    mat_gold = make_pbr_mat("Mat_Grid_StreetGold", base_color=(0.84, 0.64, 0.25, 1.0), roughness=0.30, metallic=0.78)
    if big:
        add_prim("cyl", name + "_Base", col, mat_stone, loc=(x, y, base_z + 0.16), segments=8, r1=1.0, r2=0.86, depth=0.32)
        add_prim("cyl", name + "_Post", col, mat_wood, loc=(x, y, base_z + 1.86), segments=10, r1=0.22, r2=0.16, depth=2.8)
        add_prim("cyl", name + "_Neck", col, mat_gold, loc=(x, y, base_z + 3.30), segments=10, r1=0.40, r2=0.32, depth=0.22)
        add_prim("sphere", name + "_Globe", col, mat_lamp, loc=(x, y, base_z + 3.85), scale=(0.56, 0.56, 0.68), u=12, v=8)
        for k in range(4):
            ang = k * math.pi * 0.5
            add_prim("box", f"{name}_Rib_{k}", col, mat_wood,
                     loc=(x + 0.58 * math.cos(ang), y + 0.58 * math.sin(ang), base_z + 3.85),
                     rot=(0, 0, ang), scale=(0.10, 0.10, 1.05))
        add_prim("torus", name + "_Ring", col, mat_gold, loc=(x, y, base_z + 4.22), R=0.80, r=0.06, segments=22)
        build_curved_roof(name + "_Roof", col, mat_roof, mat_gold, loc=(x, y, base_z + 4.48),
                          width=2.15, depth=2.15, roof_h=0.95, overhang=0.42, oct_roof=True)
        add_prim("sphere", name + "_Finial", col, mat_gold, loc=(x, y, base_z + 5.54), scale=(0.16, 0.16, 0.22), u=8, v=6)
    else:
        add_prim("box", name + "_Base", col, mat_stone, loc=(x, y, base_z + 0.16), scale=(0.62, 0.62, 0.32))
        add_prim("cyl", name + "_Post", col, mat_wood, loc=(x, y, base_z + 0.32 + pole_h * 0.5), segments=8, r1=0.12, r2=0.09, depth=pole_h)
        add_prim("box", name + "_Arm", col, mat_wood, loc=(x + 0.36, y, base_z + 0.32 + pole_h - 0.12), scale=(0.86, 0.10, 0.10))
        add_prim("sphere", name + "_Globe", col, mat_lamp, loc=(x + 0.64, y, base_z + 0.32 + pole_h - 0.45), scale=(lamp_s, lamp_s, lamp_s * 1.28), u=10, v=7)
        add_prim("cyl", name + "_Cap", col, mat_gold, loc=(x + 0.64, y, base_z + 0.32 + pole_h - 0.18), segments=8, r1=0.18, r2=0.12, depth=0.12)


def build_fixed_infrastructure(col_infra, gm):
    mat_wood = make_pbr_mat("Mat_Grid_StreetWood", base_color=(0.36, 0.15, 0.10, 1.0), roughness=0.55, metallic=0.04)
    mat_stone = make_pbr_mat("Mat_Grid_StreetStone", base_color=(0.62, 0.60, 0.54, 1.0), roughness=0.70, metallic=0.02)
    mat_stone_dark = make_pbr_mat("Mat_Grid_StreetStoneDark", base_color=(0.28, 0.31, 0.32, 1.0), roughness=0.62, metallic=0.06)
    mat_gold = make_pbr_mat("Mat_Grid_StreetGold", base_color=(0.84, 0.64, 0.25, 1.0), roughness=0.30, metallic=0.78)
    mat_lamp = make_pbr_mat("Mat_Grid_StreetLampGlow", base_color=(1.0, 0.80, 0.42, 1.0), roughness=0.30,
                            emission_color=(1.0, 0.68, 0.24), emission_strength=3.2)
    mat_roof = make_pbr_mat("Mat_Grid_StreetLampRoof", base_color=(0.13, 0.21, 0.24, 1.0), roughness=0.40, metallic=0.12)

    # 6.1 西端【望龙台】：伸入神兽西侧云崖的汉白玉观景露台，直面云雾中威严龙首
    tx, ty = -88.5, 0.0
    add_prim("cyl", "West_DragonView_TerraceOct", col_infra, mat_stone, loc=(tx, ty, 10.38), segments=16, r1=9.6, r2=8.8, depth=1.56)
    add_prim("cyl", "West_DragonView_JadeInlay", col_infra, mat_stone, loc=(tx, ty, 11.24), segments=16, r1=7.8, r2=7.8, depth=0.10)
    add_prim("torus", "West_DragonView_CompassRing", col_infra, mat_gold, loc=(tx, ty, 11.32), R=6.2, r=0.14, segments=44)
    add_prim("torus", "West_DragonView_InnerRing", col_infra, mat_gold, loc=(tx, ty, 11.32), R=2.5, r=0.10, segments=32)
    add_prim("cyl", "West_DragonView_CompassNeedleA", col_infra, gm["stone_dark"], loc=(tx, ty, 11.34), segments=4, r1=0.24, r2=0.02, depth=5.4, rot=(0, 0, 0))
    add_prim("cyl", "West_DragonView_CompassNeedleB", col_infra, mat_gold, loc=(tx, ty, 11.35), segments=4, r1=0.18, r2=0.02, depth=3.8, rot=(0, 0, math.pi * 0.5))
    # 弧形白玉栏杆（西半圈，面向龙首）
    n_posts = 11
    post_pts = []
    for i in range(n_posts):
        # 从正北经正西到正南的弧形栏杆，面向龙首方向
        ang = math.pi * 0.5 + i * math.pi / (n_posts - 1)
        px, py = tx + 8.35 * math.cos(ang), ty + 8.35 * math.sin(ang)
        post_pts.append((px, py))
        bevel_box(f"West_DragonView_RailPost_{i}", col_infra, mat_stone, (px, py, 11.20 + 0.62), (0.34, 0.34, 1.24), bevel=0.05)
        bevel_box(f"West_DragonView_RailCap_{i}", col_infra, mat_gold, (px, py, 11.20 + 1.32), (0.46, 0.46, 0.16), bevel=0.05)
    for i in range(n_posts - 1):
        x0, y0 = post_pts[i]
        x1, y1 = post_pts[i + 1]
        mx, my = (x0 + x1) * 0.5, (y0 + y1) * 0.5
        seg_len = math.hypot(x1 - x0, y1 - y0)
        ang = math.atan2(y1 - y0, x1 - x0)
        bevel_box(f"West_DragonView_RailTop_{i}", col_infra, mat_stone, (mx, my, 11.20 + 1.02), (seg_len + 0.12, 0.20, 0.18), bevel=0.04, rot=(0, 0, ang))
        bevel_box(f"West_DragonView_RailMid_{i}", col_infra, mat_stone, (mx, my, 11.20 + 0.62), (seg_len + 0.08, 0.14, 0.14), bevel=0.03, rot=(0, 0, ang))
    # 连接桥面
    bevel_box("West_DragonView_BridgeDeck", col_infra, mat_stone, (-78.7, 0.0, 11.0), (3.8, 6.8, 0.36), bevel=0.06)
    for i, sy in enumerate((-3.25, 3.25)):
        bevel_box(f"West_DragonView_BridgeRail_{i}", col_infra, mat_stone, (-78.7, sy, 11.62), (3.8, 0.22, 0.9), bevel=0.05)
    # 望龙牌坊
    gx = -81.3
    for i, sy in enumerate((-3.55, 3.55)):
        bevel_box(f"West_DragonGate_Col_{i}", col_infra, mat_wood, (gx, sy, 11.15 + 2.45), (0.46, 0.46, 4.9), bevel=0.08)
        bevel_box(f"West_DragonGate_ColBase_{i}", col_infra, mat_stone, (gx, sy, 11.42), (0.82, 0.82, 0.5), bevel=0.07)
    bevel_box("West_DragonGate_BeamA", col_infra, mat_wood, (gx, 0.0, 14.95), (0.42, 8.2, 0.42), bevel=0.06)
    bevel_box("West_DragonGate_BeamB", col_infra, mat_gold, (gx, 0.0, 15.55), (0.32, 7.2, 0.26), bevel=0.05)
    bevel_box("West_DragonGate_Plaque", col_infra, gm["stone_dark"], (gx + 0.28, 0.0, 15.15), (0.12, 2.5, 0.78), bevel=0.04)
    bevel_box("West_DragonGate_PlaqueText", col_infra, mat_gold, (gx + 0.36, 0.0, 15.15), (0.06, 1.95, 0.44), bevel=0.02)
    build_curved_roof("West_DragonGate_Roof", col_infra, mat_roof, mat_gold, loc=(gx, 0.0, 15.95), width=2.6, depth=9.2, roof_h=1.65, overhang=0.68)
    for i, sy in enumerate((-2.35, 2.35)):
        add_prim("cyl", f"West_DragonGate_LanternCord_{i}", col_infra, mat_wood, loc=(gx + 0.55, sy, 15.2), segments=8, r1=0.05, r2=0.05, depth=0.7)
        add_prim("sphere", f"West_DragonGate_Lantern_{i}", col_infra, mat_lamp, loc=(gx + 0.55, sy, 14.72), scale=(0.25, 0.25, 0.33), u=10, v=7)
        add_prim("cyl", f"West_DragonGate_LanternCap_{i}", col_infra, mat_gold, loc=(gx + 0.55, sy, 14.40), segments=8, r1=0.14, r2=0.08, depth=0.08)
    # 平台小灯
    for i, (lx, ly) in enumerate([(-85.5, -5.8), (-85.5, 5.8), (-92.0, -4.8), (-92.0, 4.8)]):
        _simple_lantern(col_infra, f"West_DragonView_Lantern_{i}", lx, ly, 11.2, pole_h=2.5, lamp_s=0.25)

    # 6.2 四个路口的八角宫灯（网格 3/7 行列交叉点 = 街坊十字要冲）
    for i, (gx_, gy_) in enumerate([(3, 3), (7, 3), (3, 7), (7, 7)]):
        cx, cy = cell_center_bl(gx_, gy_)
        _simple_lantern(col_infra, f"Crossroad_Lantern_{i}", cx, cy, BUILD_Y, big=True)

    # 6.3 道路中段灯柱（为街巷提供暖光纵深，全部位于道路格中心，绝不占用 1×1 可建格）
    road_lamp_cells = [(3, 1), (7, 1), (3, 5), (7, 5), (3, 9), (7, 9), (1, 3), (5, 3), (9, 3), (1, 7), (5, 7), (9, 7)]
    for i, (gx_, gy_) in enumerate(road_lamp_cells):
        cx, cy = cell_center_bl(gx_, gy_)
        # 让灯柱偏离道路中轴，保持御道视线通畅
        if gx_ in ROAD_COLS:
            cx += 4.3 if (gy_ // 2) % 2 == 0 else -4.3
        else:
            cy += 4.3 if (gx_ // 2) % 2 == 0 else -4.3
        _simple_lantern(col_infra, f"Street_Lantern_{i:02d}", cx, cy, BUILD_Y, pole_h=3.3, lamp_s=0.27)

    # 6.4 外缘平台古树（位于网格外 6.5m 裙边，不占可建格）
    tree_specs = [
        ("Tree_GinkgoAutumn.glb", "GridTree_NW_Ginkgo", (-55.0, 82.1, 10.90), 0.45, 0.78),
        ("Tree_AncientCypress.glb", "GridTree_NE_Cypress", (55.0, 82.1, 10.90), 1.25, 0.80),
        ("Tree_WeepingWillow.glb", "GridTree_SW_Willow", (-51.5, -82.1, 10.90), 0.75, 0.80),
        ("Tree_GinkgoAutumn.glb", "GridTree_SE_Ginkgo", (53.0, -82.1, 10.90), 2.35, 0.78),
        ("Tree_GinkgoAutumn.glb", "GridTree_East_Ginkgo", (82.1, -50.0, 10.90), 1.10, 0.78),
        ("Tree_AncientCypress.glb", "GridTree_East_Cypress", (82.1, 50.0, 10.90), 2.1, 0.80),
        ("Tree_GuestPine.glb", "GridTree_West_PineA", (-82.1, -50.0, 10.90), 0.55, 0.82),
        ("Tree_GuestPine.glb", "GridTree_West_PineB", (-82.1, 50.0, 10.90), 1.75, 0.82),
    ]
    for tfile, tname, tloc, trotz, tsc in tree_specs:
        import_glb_objects(os.path.join(ROOT, "assets", "nature", tfile), col_infra, tname, tloc, rot_z=trotz, scale=tsc)

    # 6.5 网格四角界柱（明确标定 11×11 网格的方形边界）
    for i, (sx, sy) in enumerate([(-1, 1), (1, 1), (-1, -1), (1, -1)]):
        px, py = sx * 79.6, sy * 79.6
        z0 = sample_grid_terrain(px, py)[0]
        bevel_box(f"GridBoundary_Post_{i}", col_infra, mat_stone_dark, (px, py, z0 + 1.6), (0.95, 0.95, 3.2), bevel=0.12)
        bevel_box(f"GridBoundary_Cap_{i}", col_infra, mat_gold, (px, py, z0 + 3.32), (1.2, 1.2, 0.24), bevel=0.08)
        add_prim("sphere", f"GridBoundary_Orb_{i}", col_infra, mat_lamp, loc=(px, py, z0 + 3.78), scale=(0.36, 0.36, 0.46), u=12, v=8)


def build_western_dragon_mist(col):
    """西端龙首云障：轻薄、低伏的几缕云气环绕龙颈下缘，让龙首从云雾中半隐半现，而非被厚重白云遮死。"""
    mat_mist = make_pbr_mat(
        "Mat_Grid_DragonMist", base_color=(0.86, 0.90, 0.93, 1.0), roughness=0.95,
        emission_color=(0.78, 0.85, 0.92), emission_strength=0.10, alpha=0.22,
    )
    specs = [
        (-112.0, 0.0, 6.0, 13.0, 22.0, 4.2),
        (-121.0, -24.0, 5.0, 15.0, 18.0, 4.8),
        (-121.0, 24.0, 5.0, 15.0, 18.0, 4.8),
        (-133.0, -34.0, 3.0, 18.0, 18.0, 5.4),
        (-133.0, 34.0, 3.0, 18.0, 18.0, 5.4),
        (-144.0, 0.0, 2.0, 22.0, 32.0, 6.0),
        (-156.0, -20.0, 0.0, 20.0, 20.0, 6.4),
        (-156.0, 20.0, 0.0, 20.0, 20.0, 6.4),
        (-170.0, 0.0, -2.0, 24.0, 34.0, 7.0),
    ]
    for i, (cx, cy, cz, sx, sy, sz) in enumerate(specs):
        add_prim("sphere", f"Western_DragonMist_Soft_{i:02d}", col, mat_mist,
                 loc=(cx, cy, cz), scale=(sx, sy, sz), u=18, v=10, smooth=True)


# ==============================================================================
# 7. 1×1 建筑套件模板与初始网格建筑布置
# ==============================================================================
LANDMARK_FILES = {
    "yunjian": ("负岳_云笺书院.blend", "负岳_云笺书院"),
    "yudeng": ("负岳_鱼灯酒楼.blend", "负岳_鱼灯酒楼"),
    "baifu": ("负岳_白浮水车.blend", "负岳_白浮水车"),
}


def build_kit_templates(col_kit, mats):
    roots = {}
    print("[套件] 生成 1×1 精模建筑套件 ...")
    for kind, info in SPEC["building_types"].items():
        if info.get("source") != "kit":
            continue
        node_name = info["kit_node"]
        builder = KIT_BUILDERS[kind]
        root = builder(col_kit, node_name, mats)
        root["kit_key"] = kind
        root["is_kit_template"] = True
        roots[kind] = root
        # 打印套件尺寸，核对 1×1 约束
        bpy.context.view_layer.update()
        xs, ys, zs = [], [], []
        for ob in root.children_recursive:
            if ob.type != "MESH":
                continue
            for c in ob.bound_box:
                w = ob.matrix_world @ Vector(c)
                xs.append(w.x); ys.append(w.y); zs.append(w.z)
        if xs:
            print(f"  {node_name:14s} X[{min(xs):6.2f},{max(xs):6.2f}] Y[{min(ys):6.2f},{max(ys):6.2f}] H={max(zs):5.2f}m  零件={len(root.children_recursive)}")
    return roots


def populate_initial_buildings(col_arch, mats):
    occupied = set()
    cache = {}
    print("[初始] 按 grid_map_spec.json 在 1×1 格心布置初始建筑 ...")
    for idx, item in enumerate(SPEC["initial_buildings"]):
        gx, gy = int(item["gx"]), int(item["gy"])
        typ = item["type"]
        rot = int(item.get("rot", 0))
        assert valid_build_cell(gx, gy), f"初始建筑 {typ} 落在非可建格 ({gx},{gy})"
        assert (gx, gy) not in occupied, f"初始建筑重叠于格 ({gx},{gy})"
        occupied.add((gx, gy))
        info = SPEC["building_types"][typ]
        cx, cy = cell_center_bl(gx, gy)
        name = f"Bldg_{gx:02d}_{gy:02d}_{typ}"
        rz = math.radians(90.0 * rot)
        if info["source"] == "landmark":
            blend_name, col_name = LANDMARK_FILES[typ]
            root = append_master_building(blend_name, col_name, col_arch, name, (cx, cy, BUILD_Y), rot_z=rz, scale=1.0)
            if root is None:
                raise RuntimeError("无法追加高精度建筑母版: " + blend_name)
        else:
            root = KIT_BUILDERS[typ](col_arch, name, mats, origin=(cx, cy, BUILD_Y), rot_z=rz)
        if root is not None:
            root["grid_building"] = True
            root["grid_gx"] = gx
            root["grid_gy"] = gy
            root["grid_type"] = typ
            root["grid_zone"] = cell_kind(gx, gy)
            root["is_building_root"] = True
            cache[name] = root
    print(f"[初始] 已布置 {len(occupied)} 座 1×1 建筑（南北各 4、东西各 4），占用格 {sorted(occupied)}")
    return cache


# ==============================================================================
# 8. 相机预设、灯光与渲染基础设置
# ==============================================================================
def setup_grid_cameras(col_rig):
    # 删除旧相机（保留 Sun_Main 与 Sky_Fill 两盏灯）
    for ob in list(col_rig.objects):
        if ob.type == 'CAMERA':
            bpy.data.objects.remove(ob, do_unlink=True)

    def make_cam(name, loc, target, ortho_scale=None, fov=38.0):
        cd = bpy.data.cameras.new(name)
        cd.clip_start = 0.2
        cd.clip_end = 1800.0
        if ortho_scale is not None:
            cd.type = 'ORTHO'
            cd.ortho_scale = ortho_scale
        else:
            cd.type = 'PERSP'
            cd.lens_unit = 'FOV'
            cd.angle = math.radians(fov)
        ob = bpy.data.objects.new(name, cd)
        col_rig.objects.link(ob)
        ob.location = loc
        ob.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
        return ob

    make_cam("Cam_Grid_01_Overview", (150.0, -190.0, 158.0), (-2.0, 0.0, 7.0), fov=42.0)
    make_cam("Cam_Grid_02_MinThird", (44.0, -80.0, 66.0), (0.0, -19.0, 12.5), ortho_scale=112.0)
    make_cam("Cam_Grid_03_YunjianInterior", (22.6, 24.0, 23.4), (14.0, 42.0, 13.9), ortho_scale=18.6)
    make_cam("Cam_Grid_04_YudengInterior", (-4.2, -89.0, 23.6), (-14.0, -70.0, 14.6), ortho_scale=19.0)
    make_cam("Cam_Grid_05_DragonHead", (-16.0, -98.0, 50.0), (-102.0, 0.0, 13.5), fov=46.0)
    make_cam("Cam_Grid_06_Axonometric", (64.0, -98.0, 168.0), (0.0, 0.0, 7.5), ortho_scale=192.0)
    make_cam("Cam_Grid_07_GridCloseup", (34.0, -60.0, 42.0), (14.0, -14.0, 12.5), ortho_scale=58.0)

    sc = bpy.context.scene
    sc.camera = bpy.data.objects.get("Cam_Grid_01_Overview")
    if sc.world is None:
        w = bpy.data.worlds.new("GridCity_World")
        sc.world = w
    sc.world.use_nodes = True
    bg = next((n for n in sc.world.node_tree.nodes if n.type == 'BACKGROUND'), None)
    if bg:
        bg.inputs[0].default_value = (0.55, 0.67, 0.80, 1.0)
        bg.inputs[1].default_value = 0.78
    sun = bpy.data.objects.get("Sun_Main")
    if sun and sun.data:
        sun.data.color = (1.0, 0.90, 0.76)
        sun.data.energy = 3.9
        sun.data.angle = math.radians(2.8)
        sun.rotation_euler = (math.radians(52), math.radians(14), math.radians(-38))
    fill = bpy.data.objects.get("Sky_Fill")
    if fill and fill.data:
        fill.data.color = (0.68, 0.82, 1.0)
        fill.data.energy = 1.15
        fill.data.angle = math.radians(25.0)
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 32
    sc.cycles.use_denoising = True
    sc.view_settings.view_transform = 'AGX' if 'AGX' in [i.identifier for i in sc.view_settings.bl_rna.properties['view_transform'].enum_items] else 'AgX'
    try:
        sc.view_settings.look = 'AgX - Medium High Contrast'
    except Exception:
        pass
    sc.view_settings.exposure = 0.15
    sc.frame_set(1)


def export_grid_glb(collections, filepath, vcol_mode="ACTIVE"):
    """导出 GLB：vcol_mode='ACTIVE' 可把 Blender 顶点色写成 glTF COLOR_0（供 Godot 顶点色材质使用）。"""
    def live_objects(c):
        out = []
        for o in list(c.all_objects):
            if o is None:
                continue
            try:
                _ = o.name
            except ReferenceError:
                continue
            out.append(o)
        return out

    collections = [c for c in collections if c is not None]
    prev_hidden = [(c, c.hide_viewport) for c in collections]
    for c in collections:
        c.hide_viewport = False
        for o in live_objects(c):
            o.hide_viewport = False
            try:
                o.hide_set(False)
            except Exception:
                pass
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action='DESELECT')
    count = 0
    for c in collections:
        for o in live_objects(c):
            try:
                o.select_set(True)
                count += 1
            except Exception as exc:
                print("  select failed:", o.name, exc)
    print(f"Exporting {count} objects -> {filepath} (vcol={vcol_mode})")
    valid_props = {p.identifier for p in bpy.ops.export_scene.gltf.get_rna_type().properties}
    gltf_kwargs = {
        "filepath": filepath,
        "export_format": 'GLB',
        "use_selection": True,
        "export_apply": True,
        "export_yup": True,
        "export_attributes": True,
        "export_vertex_color": vcol_mode,
        "export_all_vertex_colors": False,
        "export_active_vertex_color_when_no_material": (vcol_mode == "ACTIVE"),
    }
    filtered = {k: v for k, v in gltf_kwargs.items() if k in valid_props}
    bpy.ops.export_scene.gltf(**filtered)
    bpy.ops.object.select_all(action='DESELECT')
    for c, was_hidden in prev_hidden:
        try:
            c.hide_viewport = was_hidden
        except ReferenceError:
            pass
    bpy.context.view_layer.update()


# ==============================================================================
# 9. 主流程
# ==============================================================================
def main():
    print("=" * 78)
    print("《负岳》小地图 · 九宫里坊 1×1 网格版 | Blender 5.3 构建开始")
    print("=" * 78)
    cols = prepare_base_from_old()
    gm = build_natural_ground_materials()
    mats = get_kit_materials()

    print("[步骤 1/7] 生成神兽背甲上的平坦网格高原与陡峭山背...")
    build_grid_plateau(cols["terrain"])

    print("[步骤 2/7] 生成 11×11 自然地表街区（青绿草甸/金沙/瑞雪/碧水 + 细象牙金网格线）...")
    build_natural_ground_and_plaza(cols["terrain"], cols["infra"], gm)

    print("[步骤 3/7] 生成四角神话遗迹（天山天池 / 昆仑仙宫 / 不周山 / 流沙河）...")
    build_grid_wonders(cols["wonders"])

    print("[步骤 4/7] 生成望龙台、街巷宫灯、外缘古树与网格界柱...")
    build_fixed_infrastructure(cols["infra"], gm)
    build_western_dragon_mist(cols["infra"])

    print("[步骤 5/7] 生成 8 种 1×1 建筑套件模板...")
    build_kit_templates(cols["kit"], mats)

    print("[步骤 6/7] 按 spec 在格心布置 16 座初始建筑（复用三座高精度 3D 建筑）...")
    populate_initial_buildings(cols["arch"], mats)

    print("[步骤 7/7] 设置相机灯光、导出 GLB 并保存母版...")
    setup_grid_cameras(cols["rig"])

    # 导出前保持套件模板可见可选；导出后隐藏
    kit_glb = os.path.join(EXPORT_DIR, "Fuyue_GridCity_BuildingKit.glb")
    export_grid_glb([cols["kit"]], kit_glb, vcol_mode="NONE")
    terrain_glb = os.path.join(EXPORT_DIR, "Fuyue_GridCity_Terrain.glb")
    export_grid_glb([cols["terrain"], cols["wonders"], cols["infra"]], terrain_glb, vcol_mode="ACTIVE")
    # 重导出三关边缘世界，确保顶点色以 COLOR_0 写入 GLB（修复旧版 Godot 中远景发白/偏色）
    export_grid_glb([cols["s1"]], os.path.join(EXPORT_DIR, "Fuyue_Outer_Stage1_Grassland.glb"), vcol_mode="ACTIVE")
    export_grid_glb([cols["s2"]], os.path.join(EXPORT_DIR, "Fuyue_Outer_Stage2_HighSky.glb"), vcol_mode="ACTIVE")
    export_grid_glb([cols["s3"]], os.path.join(EXPORT_DIR, "Fuyue_Outer_Stage3_DesertSnow.glb"), vcol_mode="ACTIVE")

    # 母版中隐藏套件模板（放在原点，仅作为可复用库保存）
    cols["kit"].hide_viewport = True
    cols["kit"].hide_render = True
    for ob in cols["kit"].all_objects:
        ob.hide_render = True

    # 母版默认显示第一关边缘世界；第二、三关边缘在 Godot/渲染脚本中切换
    cols["s1"].hide_viewport = False
    cols["s1"].hide_render = False
    cols["s2"].hide_viewport = True
    cols["s2"].hide_render = True
    cols["s3"].hide_viewport = True
    cols["s3"].hide_render = True

    try:
        bpy.ops.outliner.orphans_purge(do_local_ids=True, do_linked_ids=True, do_recursive=True)
    except Exception as exc:
        print("  孤立数据清理提示:", exc)
    try:
        bpy.ops.file.pack_all()
    except Exception as exc:
        print("  打包提示:", exc)

    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND, compress=True)
    print("ALL DONE ->", OUT_BLEND)


if __name__ == "__main__":
    main()
