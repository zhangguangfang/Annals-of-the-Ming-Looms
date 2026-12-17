# -*- coding: utf-8 -*-
"""
Blender 5.3 全流程建模脚本：《负岳》第二张地图 —— 神兽背上九宫格精细 3D 城建地图
生成内容：
1. exports/Fuyue_NineZones_3DMap.blend          (完整 3D 母版：含巨型神兽本体、西方云中威严龙首、九宫山背陡坡地形、
                                                 三阶可拔高通天负岳石碑、四角神话遗迹、四向城建区与高精度3D建筑群、三关身下边缘远景)
2. exports/Fuyue_NineZones_Terrain_Wonders.glb  (九宫山背地形 + 街巷水系石桥 + 四角神话奇观 + 西方龙首云障)
3. exports/Fuyue_Central_Stele_Tiers.glb        (中央通天石碑：底座 + 一阶初立 + 二阶繁华碑亭 + 三阶通天宝顶，供 Godot 动态拔高)
4. exports/Fuyue_Outer_Stage1_Grassland.glb     (第一关边缘：神兽身下百丈苍茫连绵草原与远河)
5. exports/Fuyue_Outer_Stage2_HighSky.glb       (第二关边缘：高空璀璨星空穹顶与绚烂火烧云海)
6. exports/Fuyue_Outer_Stage3_DesertSnow.glb    (第三关边缘：遍地黄沙磅礴大漠与环绕皑皑雪山)
"""

import os
import sys
import math
import random
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXPORT_DIR = os.path.join(ROOT, "exports")
GEN_TEX_DIR = os.path.join(ROOT, "assets", "maps", "generated")
os.makedirs(EXPORT_DIR, exist_ok=True)
os.makedirs(GEN_TEX_DIR, exist_ok=True)

SHARED_BLENDS = r"C:\Users\ZhuanZ\OneDrive\负岳_共享素材库\Blender_Assets"


# ==============================================================================
# 0. 基础数学与材质工具（全兼容 Cycles AgX 与 glTF 2.0 / Godot 4.7）
# ==============================================================================
def smoothstep(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / max(1e-6, e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def lerp_col(c1, c2, t):
    return tuple(c1[i] + (c2[i] - c1[i]) * t for i in range(4))


def hash2(x, y):
    n = math.sin(x * 127.1 + y * 311.7) * 43758.5453123
    return n - math.floor(n)


def value_noise(x, y):
    ix, iy = math.floor(x), math.floor(y)
    fx, fy = x - ix, y - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    a = hash2(ix, iy)
    b = hash2(ix + 1, iy)
    c = hash2(ix, iy + 1)
    d = hash2(ix + 1, iy + 1)
    return lerp(lerp(a, b, ux), lerp(c, d, ux), uy)


def fbm2(x, y, octaves=4):
    val = 0.0
    amp = 0.5
    freq = 1.0
    for _ in range(octaves):
        val += amp * value_noise(x * freq, y * freq)
        freq *= 2.03
        amp *= 0.5
    return val


def ensure_stele_inscription_texture():
    """生成高清鎏金篆楷【负岳】石碑碑文贴图"""
    tex_path = os.path.join(GEN_TEX_DIR, "stele_fuyue_gold.png")
    if os.path.exists(tex_path):
        return tex_path
    try:
        from PIL import Image, ImageDraw, ImageFont
        W, H = 512, 1024
        im = Image.new("RGBA", (W, H), (34, 42, 46, 255))
        d = ImageDraw.Draw(im)
        # 青金石暗纹与鎏金双边框
        rng = random.Random(77)
        for _ in range(900):
            rx, ry = rng.randint(0, W - 1), rng.randint(0, H - 1)
            rr = rng.randint(4, 22)
            v = rng.randint(28, 56)
            d.ellipse([rx - rr, ry - rr, rx + rr, ry + rr], fill=(v, v + 10, v + 14, 95))
        d.rectangle([28, 28, W - 29, H - 29], outline=(238, 190, 92, 255), width=10)
        d.rectangle([48, 48, W - 49, H - 49], outline=(182, 138, 62, 235), width=4)
        # 顶部祥云日月纹
        d.arc([136, 72, 376, 212], 180, 360, fill=(244, 200, 104, 240), width=7)
        f_big = ImageFont.truetype(r"C:\Windows\Fonts\STXINGKA.TTF", 230) if os.path.exists(r"C:\Windows\Fonts\STXINGKA.TTF") else ImageFont.load_default()
        f_sub = ImageFont.truetype(r"C:\Windows\Fonts\STLITI.TTF", 42) if os.path.exists(r"C:\Windows\Fonts\STLITI.TTF") else ImageFont.load_default()
        for idx, ch in enumerate(["负", "岳"]):
            cy = 340 + idx * 285
            bb = d.textbbox((0, 0), ch, font=f_big)
            tw, th = bb[2] - bb[0], bb[3] - bb[1]
            d.text((W // 2 - tw / 2 - bb[0], cy - th / 2 - bb[1]), ch, font=f_big, fill=(255, 222, 122, 255))
        sub = "万古山河 · 苍生共筑"
        bb = d.textbbox((0, 0), sub, font=f_sub)
        d.text((W // 2 - (bb[2] - bb[0]) / 2 - bb[0], 875), sub, font=f_sub, fill=(236, 194, 108, 235))
        im.save(tex_path, "PNG")
    except Exception as e:
        print("Inscription texture fallback:", e)
    return tex_path


def get_collection(name, parent=None):
    col = bpy.data.collections.get(name)
    if not col:
        col = bpy.data.collections.new(name)
        if parent is None:
            bpy.context.scene.collection.children.link(col)
        else:
            parent.children.link(col)
    return col


def link_to_col(obj, col):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    col.objects.link(obj)


def make_pbr_mat(name, base_color=(0.5, 0.55, 0.5, 1.0), roughness=0.78, metallic=0.0,
                 emission_color=None, emission_strength=0.0, use_vcol=False, alpha=1.0,
                 tex_path=None, tex_scale=1.0):
    mat = bpy.data.materials.get(name)
    if mat:
        return mat
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (420, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (100, 0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    bsdf.inputs["Base Color"].default_value = base_color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if alpha < 0.999:
        bsdf.inputs["Alpha"].default_value = alpha
        if hasattr(mat, " surface_render_method"):
            mat.surface_render_method = 'BLENDED'
        elif hasattr(mat, "blend_method"):
            mat.blend_method = 'BLEND'

    if use_vcol:
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Col"
        vc.location = (-360, 120)
        if tex_path and os.path.exists(tex_path):
            tex_img = bpy.data.images.load(tex_path, check_existing=True)
            tn = nt.nodes.new("ShaderNodeTexImage")
            tn.image = tex_img
            tn.location = (-380, -140)
            uv = nt.nodes.new("ShaderNodeTexCoord")
            uv.location = (-740, -140)
            mp = nt.nodes.new("ShaderNodeMapping")
            mp.location = (-560, -140)
            mp.inputs["Scale"].default_value = (tex_scale, tex_scale, tex_scale)
            nt.links.new(uv.outputs["UV"], mp.inputs["Vector"])
            nt.links.new(mp.outputs["Vector"], tn.inputs["Vector"])
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = 'RGBA'
            mix.blend_type = 'MULTIPLY'
            mix.inputs["Factor"].default_value = 0.28
            mix.location = (-120, 80)
            nt.links.new(vc.outputs["Color"], mix.inputs[6])
            nt.links.new(tn.outputs["Color"], mix.inputs[7])
            nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
        else:
            nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
    elif tex_path and os.path.exists(tex_path):
        tex_img = bpy.data.images.load(tex_path, check_existing=True)
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = tex_img
        tn.location = (-260, 80)
        nt.links.new(tn.outputs["Color"], bsdf.inputs["Base Color"])
        if emission_strength > 0.0:
            nt.links.new(tn.outputs["Color"], bsdf.inputs["Emission Color"])

    if emission_color is not None and emission_strength > 0.0:
        if not (tex_path and os.path.exists(tex_path)):
            bsdf.inputs["Emission Color"].default_value = (*emission_color[:3], 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    elif emission_strength > 0.0:
        bsdf.inputs["Emission Strength"].default_value = emission_strength

    return mat


def set_smooth(mesh):
    for p in mesh.polygons:
        p.use_smooth = True


def add_prim(kind, name, col, mat, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), **kwargs):
    bm = bmesh.new()
    if kind == "box":
        bmesh.ops.create_cube(bm, size=1.0, calc_uvs=True)
    elif kind == "cyl":
        segs = kwargs.get("segments", 24)
        r1 = kwargs.get("r1", 1.0)
        r2 = kwargs.get("r2", r1)
        depth = kwargs.get("depth", 1.0)
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, calc_uvs=True)
    elif kind == "sphere":
        bmesh.ops.create_uvsphere(bm, u_segments=kwargs.get("u", 20), v_segments=kwargs.get("v", 14), radius=1.0, calc_uvs=True)
    elif kind == "torus":
        # 用多段圆环生成浮空仙环/玉环
        segs = kwargs.get("segments", 36)
        sides = kwargs.get("sides", 12)
        R = kwargs.get("R", 1.0)
        r = kwargs.get("r", 0.08)
        rings = []
        for i in range(segs):
            a = math.tau * i / segs
            ca, sa = math.cos(a), math.sin(a)
            ring_v = []
            for j in range(sides):
                b = math.tau * j / sides
                rr = R + r * math.cos(b)
                zz = r * math.sin(b)
                ring_v.append(bm.verts.new((rr * ca, rr * sa, zz)))
            rings.append(ring_v)
        for i in range(segs):
            ni = (i + 1) % segs
            for j in range(sides):
                nj = (j + 1) % sides
                bm.faces.new((rings[i][j], rings[ni][j], rings[ni][nj], rings[i][nj]))

    # 烘焙缩放到顶点，保持对象 scale=(1,1,1) 方便法线与导出
    bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if kwargs.get("smooth", kind in ("sphere", "torus")):
        set_smooth(me)
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    ob.rotation_euler = rot
    col.objects.link(ob)
    return ob


def build_curved_roof(name, col, mat_tile, mat_trim, loc, width, depth, roof_h, overhang=0.8, rot_z=0.0, oct_roof=False):
    """构建带东方飞檐翘角的精致古建坡屋顶（四角反宇上翘）"""
    bm = bmesh.new()
    if oct_roof:
        segs = 8
        rad = width * 0.55
        apex = bm.verts.new((0, 0, roof_h))
        mid_ring = []
        eave_ring = []
        for i in range(segs):
            a = math.tau * i / segs + math.pi / 8
            mid_ring.append(bm.verts.new((rad * 0.56 * math.cos(a), rad * 0.56 * math.sin(a), roof_h * 0.44)))
            # 檐角上翘
            eave_ring.append(bm.verts.new(((rad + overhang) * math.cos(a), (rad + overhang) * math.sin(a), 0.16)))
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((mid_ring[i], mid_ring[ni], apex))
            bm.faces.new((eave_ring[i], eave_ring[ni], mid_ring[ni], mid_ring[i]))
    else:
        # 歇山/庑殿反宇曲线屋面（7x7 网格，四角自然飞翘）
        nx, ny = 8, 8
        hw = width * 0.5 + overhang
        hd = depth * 0.5 + overhang
        grid = []
        for iy in range(ny + 1):
            ty = (iy / ny) * 2.0 - 1.0
            row = []
            for ix in range(nx + 1):
                tx = (ix / nx) * 2.0 - 1.0
                r_dist = max(abs(tx) * 0.86, abs(ty))
                # 东方举折凹曲屋面 + 四角起翘
                sag = (1.0 - r_dist) ** 1.38
                corner_lift = (abs(tx) * abs(ty)) ** 2.1 * (roof_h * 0.34)
                z = sag * roof_h + corner_lift
                row.append(bm.verts.new((tx * hw, ty * hd, z)))
            grid.append(row)
        for iy in range(ny):
            for ix in range(nx):
                f = bm.faces.new((grid[iy][ix], grid[iy][ix + 1], grid[iy + 1][ix + 1], grid[iy + 1][ix]))
                f.material_index = 0
        # 金色正脊装饰梁
        ret = bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=(width * 0.48, 0.26, 0.28), verts=ret["verts"])
        bmesh.ops.translate(bm, vec=(0.0, 0.0, roof_h + 0.06), verts=ret["verts"])
        for f in bm.faces:
            if all(v in ret["verts"] for v in f.verts) and mat_trim:
                f.material_index = 1
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    set_smooth(me)
    me.materials.append(mat_tile)
    if mat_trim:
        me.materials.append(mat_trim)
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    ob.rotation_euler = (0, 0, rot_z)
    col.objects.link(ob)
    return ob


# ==============================================================================
# 1. 九宫山岳地形高度与四象色彩场（无缝平滑过渡 + 陡峭神兽山背边缘）
# ==============================================================================
def canal_sdf(x, y):
    """贯通全城的灵泉水脉与护城清渠：西北天山天池 -> 北区草甸 -> 环碑玉渠 -> 南区水街 -> 东南流沙河 & 东区绿洲泉"""
    d = 999.0
    # 1) 环绕中央石碑神坛的八角护坛玉渠 (R ≈ 17.5m)
    r0 = math.hypot(x, y)
    d = min(d, abs(r0 - 17.6) - 1.55)

    # 2) 西北天池 (-48, 36) 流向北区水车与主渠的溪流
    if -52.0 <= x <= 22.0 and 16.0 <= y <= 44.0:
        # 柔和蜿蜒溪道 y_stream(x)
        ys = 35.5 - 4.0 * smoothstep(-48.0, 10.0, x) + 1.8 * math.sin(x * 0.11)
        d = min(d, abs(y - ys) - 1.65)
        # 北连护坛渠支脉
        if abs(x - 6.5) < 6.0 and 17.0 <= y <= 33.0:
            d = min(d, abs(x - 6.5) - 1.45)

    # 3) 南区昌平芳洲漕渠水街（正好贴合鱼灯酒楼临水河埠！）
    if -28.0 <= x <= 56.0 and -45.0 <= y <= -17.0:
        ys2 = -28.2 - 5.5 * smoothstep(16.0, 52.0, x) + 1.1 * math.sin(x * 0.10)
        d = min(d, abs(y - ys2) - 1.95)
        if abs(x + 5.5) < 6.0 and -29.0 <= y <= -17.0:
            d = min(d, abs(x + 5.5) - 1.45)

    # 4) 东区鸣沙绿洲月牙清泉池 (+50, +3)
    d_oasis = math.hypot((x - 51.5) * 0.85, (y - 2.5) * 1.15) - 6.8
    d = min(d, d_oasis)

    # 5) 东南流沙河弱水漩涡盆地 (+54, -36)
    d_liusha = math.hypot((x - 53.5) * 0.82, (y + 35.5) * 0.95) - 13.5
    d = min(d, d_liusha)

    return d


def road_mask(x, y):
    """连接中央石碑与东、南、西、北四大建造区的青石御道与街坊支路"""
    m = 0.0
    # 南北中轴青石御道
    if abs(y) <= 50.0:
        m = max(m, 1.0 - smoothstep(2.4, 4.0, abs(x)))
    # 东西中轴御道（直达西端望龙台 x=-74）
    if -75.0 <= x <= 68.0:
        m = max(m, 1.0 - smoothstep(2.4, 4.0, abs(y)))
    # 北区横街 (y = +27.5, x in [-26, 26])
    if abs(x) <= 28.0:
        m = max(m, 1.0 - smoothstep(1.9, 3.2, abs(y - 26.8)))
    # 南区临水长街 (y = -24.5, x in [-28, 28])
    if abs(x) <= 28.0:
        m = max(m, 1.0 - smoothstep(1.9, 3.2, abs(y + 23.8)))
    # 东区与西区南北向坊巷 (x = ±38.5, y in [-18, 18])
    if abs(y) <= 20.0:
        m = max(m, 1.0 - smoothstep(1.8, 3.0, abs(abs(x) - 38.0)))
    return m


# 预定义建筑台基平坦锁定区 (x, y, rx, ry)，确保每栋 12m×12m 精细 3D 建筑严丝合缝坐落！
BUILDING_PADS = [
    # 北区（第一关开放 - 草地）：云笺书院、白浮水车 + 预留建造位
    (-14.5, 35.5, 8.2, 7.5), (14.5, 35.5, 7.8, 7.5),
    (-28.0, 21.5, 6.8, 6.5), (28.0, 21.5, 6.8, 6.5),
    # 南区（第一关开放 - 草地）：鱼灯酒楼（紧邻水街 y=-28.2）、云笺/水车 + 预留位
    (-14.5, -35.2, 7.8, 7.2), (14.5, -35.2, 7.8, 7.2),
    (-28.0, -20.5, 6.8, 6.5), (28.0, -20.5, 6.8, 6.5),
    # 东区（第二关开放 - 暖金沙洲绿洲）：白浮水车（傍绿洲泉）、鱼灯酒楼 + 预留位
    (48.0, 13.5, 7.6, 7.2), (48.0, -13.5, 7.6, 7.2), (63.5, 0.0, 7.0, 6.8),
    # 西区（第三关开放 - 瑞雪松原）：云笺书院、鱼灯酒楼 + 望龙台观景广场
    (-48.0, 13.5, 7.6, 7.2), (-48.0, -13.5, 7.6, 7.2), (-63.5, 0.0, 7.0, 6.8),
]


def sample_terrain(x, y):
    """
    计算九宫山背地形任意 (x, y) 处的高度 z 与平滑过渡顶点色 rgba
    """
    n_macro = fbm2(x * 0.032 + 11.3, y * 0.032 - 5.7, octaves=4)
    n_micro = fbm2(x * 0.14 - 3.1, y * 0.14 + 8.4, octaves=3)

    # 椭圆神兽背甲包络：半长轴 Rx=95m，半短轴 Ry=60m（完美落入 3.6x 赑屃缘甲石鳞内侧）
    ang = math.atan2(y / 60.0, x / 95.0)
    rim_jitter = 0.035 * math.sin(ang * 7.0) + 0.022 * math.cos(ang * 13.0) + (n_macro - 0.5) * 0.045
    ell_r = math.sqrt((x / 95.0) ** 2 + (y / 60.0) ** 2) + rim_jitter

    # 高原主体高度 Z = +11.0m；向边缘陡峭跌落至 Z = +1.5m ~ -6.5m，呈现立体巍峨的神兽山坡感！
    plateau_mask = 1.0 - smoothstep(0.76, 1.03, ell_r)
    cliff_crag = (n_macro - 0.45) * 4.8 * smoothstep(0.70, 0.94, ell_r) * (1.0 - smoothstep(0.96, 1.08, ell_r))
    z = lerp(-6.2, 11.0, plateau_mask ** 0.72) + cliff_crag

    if ell_r < 0.88:
        # 内部九宫微地形起伏
        undulate = (n_macro - 0.5) * 1.15 + (n_micro - 0.5) * 0.28

        # 建筑地块平坦锁定（突出建筑台基美感，不悬空不穿模）
        flat_lock = 0.0
        for px, py, rx, ry in BUILDING_PADS:
            pd = max(abs(x - px) / rx, abs(y - py) / ry)
            flat_lock = max(flat_lock, 1.0 - smoothstep(0.78, 1.18, pd))
        # 中央神碑广场平整锁
        r0 = math.hypot(x, y)
        center_raise = (1.0 - smoothstep(11.5, 16.2, r0)) * 1.45
        flat_lock = max(flat_lock, 1.0 - smoothstep(14.0, 21.0, r0))
        flat_lock = max(flat_lock, road_mask(x, y))

        z += undulate * (1.0 - flat_lock) + center_raise

        # 四角神话奇观山肩抬升与盆地塑造：
        # 1) 西北角 天山天池 (-55, +36)：环形雪岭包绕高山瑶池台地 (Z=+15.8m)
        d_nw = math.hypot((x + 54.0) * 0.85, (y - 36.0) * 1.05)
        nw_mtn = (1.0 - smoothstep(8.0, 23.0, d_nw)) * 5.6
        # 天池湖盆微凹
        nw_pool = (1.0 - smoothstep(5.5, 9.5, math.hypot(x + 53.0, y - 36.5))) * (-1.65)
        z += nw_mtn + nw_pool

        # 2) 东北角 昆仑仙宫 (+55, +36)：三叠仙山琼台 (Z=+15m -> +21m)
        d_ne = math.hypot((x - 55.0) * 0.85, (y - 36.0) * 1.05)
        ne_tier1 = (1.0 - smoothstep(11.0, 23.0, d_ne)) * 4.5
        ne_tier2 = (1.0 - smoothstep(5.5, 11.5, d_ne)) * 4.2
        z += ne_tier1 + ne_tier2

        # 3) 西南角 不周山 (-55, -36)：苍莽巨岩裂谷与天柱基座山台
        d_sw = math.hypot((x + 55.0) * 0.85, (y + 36.0) * 1.05)
        sw_crag = (1.0 - smoothstep(7.0, 22.0, d_sw)) * (4.8 + (n_macro - 0.4) * 3.5)
        # 贯穿裂谷沟壑
        rift = math.exp(-(((x + 54.0 + (y + 36.0) * 0.6) / 2.4) ** 2)) * (1.0 - smoothstep(6.0, 15.0, d_sw))
        z += sw_crag - rift * 2.8

        # 4) 水渠与流沙河下切河床
        c_sdf = canal_sdf(x, y)
        if c_sdf < 1.8:
            cut = (1.0 - smoothstep(-1.2, 1.8, c_sdf)) * 1.55
            # 道路跨越水渠处保留石桥基或浅滩过渡
            z -= cut * (1.0 - road_mask(x, y) * 0.35)

    # ---------------- 四象与奇观平滑色彩场（东方宋画青绿设色调和，绝不割裂） ----------------
    # 基础温润青绿草甸色（南北两区主色）
    c_grass_a = (0.31, 0.51, 0.34, 1.0)
    c_grass_b = (0.42, 0.58, 0.38, 1.0)
    col = lerp_col(c_grass_a, c_grass_b, clamp01(n_macro * 1.15))

    # 东区：宋画赭石暖金沙洲与绿洲草甸平滑过渡 (x > 18, |y| < 28)
    w_east = smoothstep(18.0, 36.0, x) * (1.0 - smoothstep(17.0, 31.0, abs(y - 1.5)))
    # 加上东南流沙河沙岸自然延伸
    w_liusha_sand = 1.0 - smoothstep(10.0, 24.0, math.hypot((x - 53.5) * 0.82, (y + 35.5) * 0.95))
    w_sand = clamp01(max(w_east, w_liusha_sand * 0.92) + (n_macro - 0.5) * 0.16 * smoothstep(14.0, 26.0, x))
    c_sand = lerp_col((0.73, 0.58, 0.36, 1.0), (0.82, 0.68, 0.45, 1.0), n_micro)
    # 绿洲泉水周边返青翠绿
    oasis_green = 1.0 - smoothstep(6.5, 12.5, math.hypot((x - 51.5) * 0.85, (y - 2.5) * 1.15))
    w_sand *= (1.0 - oasis_green * 0.72)
    col = lerp_col(col, c_sand, clamp01(w_sand))

    # 西区：清雅瑞雪青石松原 + 西北天山雪域自然连绵 (x < -18)
    w_west = smoothstep(-18.0, -36.0, -x if False else 0.0)  # careful sign!
    w_west = smoothstep(18.0, 36.0, -x) * (1.0 - smoothstep(18.0, 32.0, abs(y + 1.0)))
    w_tianshan = 1.0 - smoothstep(11.0, 26.0, math.hypot((x + 54.0) * 0.85, (y - 36.0) * 1.05))
    w_snow = clamp01(max(w_west * 0.88, w_tianshan * 0.95) + (n_macro - 0.5) * 0.18 * smoothstep(14.0, 26.0, -x))
    # 宋画瑞雪并非死白，而是温润月白青灰交织苔石微露
    c_snow = lerp_col((0.68, 0.75, 0.78, 1.0), (0.88, 0.91, 0.93, 1.0), clamp01(n_micro * 1.25))
    col = lerp_col(col, c_snow, w_snow)

    # 东北昆仑仙宫青玉金岩台地色
    w_kunlun = 1.0 - smoothstep(9.0, 22.0, math.hypot((x - 55.0) * 0.85, (y - 36.0) * 1.05))
    col = lerp_col(col, (0.36, 0.50, 0.50, 1.0), w_kunlun * 0.78)

    # 西南不周山苍古玄武赤金裂岩色
    d_sw2 = math.hypot((x + 55.0) * 0.85, (y + 36.0) * 1.05)
    w_buzhou = 1.0 - smoothstep(8.0, 22.0, d_sw2)
    col = lerp_col(col, (0.34, 0.31, 0.30, 1.0), w_buzhou * 0.85)

    # 河床石滩湿润青玉色
    c_sdf = canal_sdf(x, y)
    if c_sdf < 2.0:
        w_bed = 1.0 - smoothstep(-0.5, 2.0, c_sdf)
        col = lerp_col(col, (0.18, 0.42, 0.43, 1.0), w_bed * 0.85)

    # 青石御道与建筑台坪暖灰青石板色
    rm = road_mask(x, y)
    pad_stone = 0.0
    for px, py, rx, ry in BUILDING_PADS:
        pd = max(abs(x - px) / (rx * 0.88), abs(y - py) / (ry * 0.88))
        pad_stone = max(pad_stone, (1.0 - smoothstep(0.85, 1.05, pd)) * 0.58)
    w_pave = max(rm * 0.88, pad_stone)
    if w_pave > 0.01:
        pave_col = lerp_col((0.58, 0.56, 0.51, 1.0), (0.66, 0.63, 0.57, 1.0), n_micro)
        col = lerp_col(col, pave_col, w_pave)

    # 四周边缘陡峭山背岩坡：神兽苍古青黛玄武岩与铜绿苔痕，突出立体巍峨山坡感！
    w_cliff = smoothstep(0.73, 0.91, ell_r)
    if w_cliff > 0.01:
        cliff_col = lerp_col((0.23, 0.28, 0.30, 1.0), (0.34, 0.42, 0.41, 1.0), n_macro)
        # 岩层鎏金矿脉微光点缀，与赑屃龟甲材质浑然天成
        gold_vein = smoothstep(0.72, 0.82, n_micro) * 0.35
        cliff_col = lerp_col(cliff_col, (0.72, 0.56, 0.28, 1.0), gold_vein)
        col = lerp_col(col, cliff_col, w_cliff)

    return z, col


def clamp01(v):
    return max(0.0, min(1.0, v))


def build_nine_zones_terrain(col_terrain):
    """生成 220x160 高精度顶点着色九宫山岳地形网格 + 清澈灵泉水面网格"""
    nx, ny = 220, 160
    x_min, x_max = -104.0, 104.0
    y_min, y_max = -68.0, 68.0

    bm = bmesh.new()
    verts_grid = []
    vcols = []

    for iy in range(ny + 1):
        y = lerp(y_min, y_max, iy / ny)
        row = []
        for ix in range(nx + 1):
            x = lerp(x_min, x_max, ix / nx)
            z, rgba = sample_terrain(x, y)
            v = bm.verts.new((x, y, z))
            row.append(v)
            vcols.append(rgba)
        verts_grid.append(row)

    for iy in range(ny):
        for ix in range(nx):
            # 裁剪掉椭圆外过远的多余四角平面，让神兽四肢、缘甲与西方龙颈完整露出！
            v00 = verts_grid[iy][ix]
            ell_test = (v00.co.x / 102.0) ** 2 + (v00.co.y / 66.0) ** 2
            if ell_test > 1.06:
                continue
            bm.faces.new((
                verts_grid[iy][ix],
                verts_grid[iy][ix + 1],
                verts_grid[iy + 1][ix + 1],
                verts_grid[iy + 1][ix],
            ))

    uv_lay = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for lp in f.loops:
            lp[uv_lay].uv = ((lp.vert.co.x - x_min) / (x_max - x_min), (lp.vert.co.y - y_min) / (y_max - y_min))

    me = bpy.data.meshes.new("NineZones_MountainPlateau")
    bm.to_mesh(me)
    bm.free()
    set_smooth(me)

    ca = me.color_attributes.new(name="Col", type='BYTE_COLOR', domain='POINT')
    flat = []
    for rgba in vcols:
        flat.extend(rgba)
    ca.data.foreach_set("color", flat)

    rock_tex = os.path.join(ROOT, "assets", "maps", "rock.png")
    mat_terrain = make_pbr_mat(
        "Mat_NineZones_Terrain", roughness=0.84, metallic=0.04,
        use_vcol=True, tex_path=rock_tex, tex_scale=26.0
    )
    me.materials.append(mat_terrain)

    ob_terrain = bpy.data.objects.new("NineZones_MountainPlateau", me)
    col_terrain.objects.link(ob_terrain)

    # 建造贯穿九宫的碧玉清泉水面与流沙河金沙弱水面
    bm_w = bmesh.new()
    wnx, wny = 140, 100
    w_grid = []
    w_cols = []
    for iy in range(wny + 1):
        y = lerp(-56.0, 54.0, iy / wny)
        row = []
        for ix in range(wnx + 1):
            x = lerp(-76.0, 76.0, ix / wnx)
            # 西北天池水面抬高到 +15.15m，流沙河略低 +10.25m，其余主城水渠 +10.45m
            z_w = 10.48
            d_nw = math.hypot(x + 53.0, y - 36.5)
            if d_nw < 13.5:
                z_w = lerp(10.48, 15.18, 1.0 - smoothstep(8.5, 13.5, d_nw))
            d_se = math.hypot((x - 53.5) * 0.82, (y + 35.5) * 0.95)
            wcol = (0.14, 0.56, 0.56, 0.88)
            if d_se < 16.0:
                t_ls = 1.0 - smoothstep(9.0, 16.0, d_se)
                z_w = lerp(z_w, 10.28, t_ls)
                swirl = 0.5 + 0.5 * math.sin(d_se * 1.4 - math.atan2(y + 35.5, x - 53.5) * 3.0)
                wcol = lerp_col(wcol, lerp_col((0.76, 0.56, 0.24, 0.92), (0.18, 0.52, 0.48, 0.90), swirl), t_ls)
            row.append(bm_w.verts.new((x, y, z_w)))
            w_cols.append(wcol)
        w_grid.append(row)

    for iy in range(wny):
        for ix in range(wnx):
            cx_m = (w_grid[iy][ix].co.x + w_grid[iy + 1][ix + 1].co.x) * 0.5
            cy_m = (w_grid[iy][ix].co.y + w_grid[iy + 1][ix + 1].co.y) * 0.5
            if canal_sdf(cx_m, cy_m) < 2.2 or math.hypot(cx_m + 53.0, cy_m - 36.5) < 9.8:
                bm_w.faces.new((w_grid[iy][ix], w_grid[iy][ix + 1], w_grid[iy + 1][ix + 1], w_grid[iy + 1][ix]))

    uv_w = bm_w.loops.layers.uv.new("UVMap")
    for f in bm_w.faces:
        for lp in f.loops:
            lp[uv_w].uv = ((lp.vert.co.x + 76.0) / 152.0, (lp.vert.co.y + 56.0) / 110.0)

    me_w = bpy.data.meshes.new("NineZones_Waterways")
    bm_w.to_mesh(me_w)
    bm_w.free()
    set_smooth(me_w)
    ca_w = me_w.color_attributes.new(name="Col", type='BYTE_COLOR', domain='POINT')
    flat_w = []
    for c in w_cols:
        flat_w.extend(c)
    ca_w.data.foreach_set("color", flat_w)

    ripple_tex = os.path.join(ROOT, "assets", "maps", "ripples.png")
    mat_water = make_pbr_mat(
        "Mat_Jade_Water", roughness=0.14, metallic=0.10,
        use_vcol=True, alpha=0.90, tex_path=ripple_tex, tex_scale=18.0
    )
    me_w.materials.append(mat_water)
    ob_water = bpy.data.objects.new("NineZones_Waterways", me_w)
    col_terrain.objects.link(ob_water)
    return ob_terrain, ob_water


# ==============================================================================
# 2. 导入神兽本体（3.6x 巨岳尺度 + Idle 姿态 + 西方威严云中龙首遮罩）
# ==============================================================================
def build_bixi_and_western_clouds(col_bixi, col_terrain):
    bixi_glb = os.path.join(ROOT, "Fuyue_EmptyShell", "Bixi-Animated.glb")
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=bixi_glb)
    imported = list(set(bpy.data.objects) - before)

    root_objs = [o for o in imported if o.parent is None]
    bixi_holder = bpy.data.objects.new("Bixi_Colossal_Carrier", None)
    col_bixi.objects.link(bixi_holder)

    for o in imported:
        link_to_col(o, col_bixi)
        if o in root_objs:
            o.parent = bixi_holder
        # 切换骨架到 Idle-loop 呼吸姿态，确保与 Godot 运行态坐标 100% 一致
        if o.type == 'ARMATURE' and o.animation_data:
            idle_act = next((a for a in bpy.data.actions if "Idle" in a.name), None)
            if idle_act:
                o.animation_data.action = idle_act
        # 下沉原有 13 片平坦小动甲，让九宫山岳高原直接从巨龟石壳中巍峨生长出来
        if o.name.startswith("Scute_"):
            o.hide_render = True
            o.hide_viewport = True

    bixi_holder.scale = (3.6, 3.6, 3.6)
    bixi_holder.location = (0.0, 0.0, -2.2)
    bpy.context.scene.frame_set(1)
    bpy.context.view_layer.update()

    # 西方龙首半隐半现云海带（x = -96..-155）：遮掩颈部下段与下颌，让威严龙角、神目与长须破云而出！
    mat_mist = make_pbr_mat(
        "Mat_Dragon_CloudVeil", base_color=(0.91, 0.90, 0.86, 1.0),
        roughness=0.92, emission_color=(0.88, 0.86, 0.82), emission_strength=0.18, alpha=0.76
    )
    cloud_specs = [
        (-98.0, 0.0, 7.5, (14.0, 34.0, 5.5)),
        (-116.0, -14.0, 5.0, (20.0, 24.0, 6.8)),
        (-116.0, 14.0, 5.0, (20.0, 24.0, 6.8)),
        (-136.0, 0.0, 2.5, (24.0, 36.0, 7.5)),
        (-156.0, -18.0, 1.0, (22.0, 22.0, 7.0)),
        (-156.0, 18.0, 1.0, (22.0, 22.0, 7.0)),
        (-178.0, 0.0, -3.5, (26.0, 34.0, 8.5)),
    ]
    for i, (cx, cy, cz, sc) in enumerate(cloud_specs):
        add_prim("sphere", f"Western_DragonMist_{i:02d}", col_terrain, mat_mist,
                 loc=(cx, cy, cz), scale=sc, u=18, v=12, smooth=True)
    return bixi_holder


# ==============================================================================
# 3. 中央区域 (0, 0)：三阶可拔高通天【负岳】神碑（神圣感与繁华度逐阶递进）
# ==============================================================================
def build_central_towering_stele(col_stele):
    mat_white_jade = make_pbr_mat("Mat_WhiteJade_Stone", base_color=(0.84, 0.82, 0.76, 1.0), roughness=0.58, metallic=0.05)
    mat_dark_basalt = make_pbr_mat("Mat_Stele_Basalt", base_color=(0.17, 0.21, 0.23, 1.0), roughness=0.46, metallic=0.18)
    mat_bronze_gold = make_pbr_mat("Mat_Gilded_Bronze", base_color=(0.86, 0.67, 0.29, 1.0), roughness=0.32, metallic=0.76,
                                   emission_color=(0.95, 0.72, 0.28), emission_strength=0.25)
    mat_cyan_tile = make_pbr_mat("Mat_Imperial_CyanTile", base_color=(0.14, 0.38, 0.42, 1.0), roughness=0.38, metallic=0.12)
    mat_vermilion = make_pbr_mat("Mat_Vermilion_Lacquer", base_color=(0.64, 0.19, 0.14, 1.0), roughness=0.44, metallic=0.08)
    mat_lantern = make_pbr_mat("Mat_Sacred_Lantern", base_color=(1.0, 0.78, 0.38, 1.0), roughness=0.35,
                               emission_color=(1.0, 0.68, 0.24), emission_strength=3.2)
    mat_beam = make_pbr_mat("Mat_Heaven_Beam", base_color=(1.0, 0.86, 0.48, 1.0), roughness=0.2,
                            emission_color=(1.0, 0.82, 0.42), emission_strength=2.2, alpha=0.26)

    inscr_tex = ensure_stele_inscription_texture()
    mat_inscription = make_pbr_mat("Mat_Stele_Inscription", base_color=(0.9, 0.8, 0.5, 1.0), roughness=0.40,
                                   metallic=0.35, emission_strength=0.55, tex_path=inscr_tex)

    # 创建四个逻辑父节点，方便 Godot 按经营进度平滑拔高石碑与点亮繁华建筑！
    root_base = bpy.data.objects.new("Stele_Altar_Base", None)
    root_t1 = bpy.data.objects.new("Stele_Tier1_Core", None)
    root_t2 = bpy.data.objects.new("Stele_Tier2_Prosperity", None)
    root_t3 = bpy.data.objects.new("Stele_Tier3_HeavenCrown", None)
    for r in (root_base, root_t1, root_t2, root_t3):
        r.location = (0, 0, 12.45)
        col_stele.objects.link(r)

    def attach(ob, parent):
        ob.parent = parent
        ob.matrix_parent_inverse = parent.matrix_world.inverted()
        return ob

    z0 = 12.45
    # --- 底座：双层八角汉白玉青玉祭坛 + 四向御阶 ---
    attach(add_prim("cyl", "Altar_Oct_Lower", col_stele, mat_white_jade, loc=(0, 0, z0 + 0.55),
                    segments=8, r1=14.2, r2=13.4, depth=1.5), root_base)
    attach(add_prim("cyl", "Altar_Oct_Upper", col_stele, mat_white_jade, loc=(0, 0, z0 + 1.65),
                    segments=8, r1=10.2, r2=9.6, depth=1.1), root_base)
    attach(add_prim("cyl", "Altar_Gold_Compass", col_stele, mat_bronze_gold, loc=(0, 0, z0 + 2.22),
                    segments=16, r1=6.8, r2=6.6, depth=0.12), root_base)
    for idx, ang in enumerate([0.0, math.pi * 0.5, math.pi, math.pi * 1.5]):
        dx, dy = math.cos(ang), math.sin(ang)
        for st in range(5):
            dist = 10.2 + st * 1.15
            sz = z0 + 1.85 - st * 0.36
            ob_s = add_prim("box", f"Altar_Step_{idx}_{st}", col_stele, mat_white_jade,
                            loc=(dx * dist, dy * dist, sz), rot=(0, 0, ang), scale=(1.35, 4.4, 0.42))
            attach(ob_s, root_base)

    # --- 第一阶（初立 · 高耸古碑主体 + 镇坛石灯）：总高约 21m (Z_top ≈ 33.5m) ---
    attach(add_prim("box", "Stele_Pedestal_Block", col_stele, mat_dark_basalt,
                    loc=(0, 0, z0 + 3.6), scale=(5.8, 4.0, 2.8)), root_t1)
    attach(add_prim("box", "Stele_Pedestal_GoldTrim", col_stele, mat_bronze_gold,
                    loc=(0, 0, z0 + 5.05), scale=(6.2, 4.4, 0.38)), root_t1)
    # 主碑身
    attach(add_prim("box", "Stele_Main_Shaft", col_stele, mat_dark_basalt,
                    loc=(0, 0, z0 + 13.8), scale=(4.3, 2.2, 17.5)), root_t1)
    # 南北双面鎏金【负岳】碑额铭文板（精确映射正面 UV (0..1, 0..1) 保证文字端正清晰）
    for side_y, flip_x in [(-1.15, False), (1.15, True)]:
        bm_tab = bmesh.new()
        v0 = bm_tab.verts.new((-1.75 if not flip_x else 1.75, 0.0, -7.1))
        v1 = bm_tab.verts.new((1.75 if not flip_x else -1.75, 0.0, -7.1))
        v2 = bm_tab.verts.new((1.75 if not flip_x else -1.75, 0.0, 7.1))
        v3 = bm_tab.verts.new((-1.75 if not flip_x else 1.75, 0.0, 7.1))
        fc = bm_tab.faces.new((v0, v1, v2, v3))
        uv_t = bm_tab.loops.layers.uv.new("UVMap")
        for lp, uv_c in zip(fc.loops, [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]):
            lp[uv_t].uv = uv_c
        me_tab = bpy.data.meshes.new(f"Stele_Tablet_{'S' if side_y < 0 else 'N'}")
        bm_tab.to_mesh(me_tab)
        bm_tab.free()
        me_tab.materials.append(mat_inscription)
        ob_tab = bpy.data.objects.new(me_tab.name, me_tab)
        ob_tab.location = (0.0, side_y, z0 + 14.0)
        col_stele.objects.link(ob_tab)
        attach(ob_tab, root_t1)
    # 两侧鎏金云纹抱柱
    for sx in (-2.22, 2.22):
        attach(add_prim("box", f"Stele_Gold_Spine_{'W' if sx < 0 else 'E'}", col_stele, mat_bronze_gold,
                        loc=(sx, 0, z0 + 13.8), scale=(0.34, 2.38, 17.6)), root_t1)
    # 初阶碑首庑殿顶
    attach(build_curved_roof("Stele_Tier1_Cap", col_stele, mat_cyan_tile, mat_bronze_gold,
                             loc=(0, 0, z0 + 22.4), width=5.4, depth=3.2, roof_h=2.4, overhang=0.9), root_t1)
    # 四盏镇坛长明石灯
    for i, (lx, ly) in enumerate([(-6.8, -6.8), (6.8, -6.8), (-6.8, 6.8), (6.8, 6.8)]):
        attach(add_prim("cyl", f"T1_StoneLantern_Pole_{i}", col_stele, mat_white_jade,
                        loc=(lx, ly, z0 + 3.4), segments=8, r1=0.35, r2=0.28, depth=2.4), root_t1)
        attach(add_prim("box", f"T1_StoneLantern_Glow_{i}", col_stele, mat_lantern,
                        loc=(lx, ly, z0 + 4.8), scale=(0.68, 0.68, 0.76)), root_t1)
        attach(build_curved_roof(f"T1_StoneLantern_Cap_{i}", col_stele, mat_dark_basalt, None,
                                 loc=(lx, ly, z0 + 5.2), width=1.1, depth=1.1, roof_h=0.65, overhang=0.25), root_t1)

    # --- 第二阶（繁华进阶 · 通天碑身加高至 33m + 四角飞檐碑亭 + 浮空金环） ---
    attach(add_prim("box", "Stele_Tier2_UpperShaft", col_stele, mat_dark_basalt,
                    loc=(0, 0, z0 + 27.2), scale=(3.7, 1.85, 11.5)), root_t2)
    for sx in (-1.92, 1.92):
        attach(add_prim("box", f"Stele_T2_GoldRib_{'W' if sx < 0 else 'E'}", col_stele, mat_bronze_gold,
                        loc=(sx, 0, z0 + 27.2), scale=(0.30, 2.0, 11.6)), root_t2)
    attach(add_prim("torus", "Stele_T2_HaloRing", col_stele, mat_bronze_gold,
                    loc=(0, 0, z0 + 26.5), rot=(math.radians(10), 0, 0), R=4.8, r=0.16, segments=42), root_t2)

    # 四角朱漆飞檐繁华碑亭（围绕神坛四角，挂满暖光灯笼）
    for i, (px, py) in enumerate([(-9.4, -9.4), (9.4, -9.4), (-9.4, 9.4), (9.4, 9.4)]):
        pz = z0 + 1.4
        attach(add_prim("cyl", f"T2_Pav_Plinth_{i}", col_stele, mat_white_jade,
                        loc=(px, py, pz + 0.35), segments=8, r1=2.6, r2=2.5, depth=0.7), root_t2)
        for ca in range(4):
            ang = math.pi * 0.25 + ca * math.pi * 0.5
            cx, cy = px + 1.65 * math.cos(ang), py + 1.65 * math.sin(ang)
            attach(add_prim("cyl", f"T2_Pav_Col_{i}_{ca}", col_stele, mat_vermilion,
                            loc=(cx, cy, pz + 2.3), segments=12, r1=0.18, r2=0.16, depth=3.2), root_t2)
            attach(add_prim("sphere", f"T2_Pav_Lantern_{i}_{ca}", col_stele, mat_lantern,
                            loc=(px + 2.15 * math.cos(ang), py + 2.15 * math.sin(ang), pz + 3.55),
                            scale=(0.28, 0.28, 0.36)), root_t2)
        attach(build_curved_roof(f"T2_Pav_Roof_{i}", col_stele, mat_cyan_tile, mat_bronze_gold,
                                 loc=(px, py, pz + 3.85), width=4.2, depth=4.2, roof_h=1.95, overhang=0.75, oct_roof=True), root_t2)

    # --- 第三阶（通天圣境 · 总高拔升至 47m！鎏金重檐天宫碑冠 + 八根蟠龙华表 + 冲霄神光柱） ---
    attach(add_prim("box", "Stele_Tier3_SkyShaft", col_stele, mat_dark_basalt,
                    loc=(0, 0, z0 + 38.2), scale=(3.1, 1.55, 11.2)), root_t3)
    attach(add_prim("box", "Stele_Tier3_GoldCore", col_stele, mat_lantern,
                    loc=(0, 0, z0 + 38.2), scale=(1.1, 1.68, 8.8)), root_t3)
    # 重檐鎏金天宫宝顶
    attach(build_curved_roof("Stele_Tier3_LowerCrown", col_stele, mat_cyan_tile, mat_bronze_gold,
                             loc=(0, 0, z0 + 43.2), width=5.6, depth=3.6, roof_h=2.1, overhang=1.0), root_t3)
    attach(build_curved_roof("Stele_Tier3_UpperCrown", col_stele, mat_bronze_gold, mat_bronze_gold,
                             loc=(0, 0, z0 + 45.2), width=4.2, depth=2.8, roof_h=2.4, overhang=0.85), root_t3)
    attach(add_prim("sphere", "Stele_Tier3_SunPearl", col_stele, mat_lantern,
                    loc=(0, 0, z0 + 48.2), scale=(0.85, 0.85, 1.15)), root_t3)
    # 双层交错悬浮天环
    attach(add_prim("torus", "Stele_T3_SkyHalo_A", col_stele, mat_bronze_gold,
                    loc=(0, 0, z0 + 38.5), rot=(math.radians(16), math.radians(-10), 0), R=6.4, r=0.18, segments=48), root_t3)
    attach(add_prim("torus", "Stele_T3_SkyHalo_B", col_stele, mat_lantern,
                    loc=(0, 0, z0 + 41.2), rot=(math.radians(-14), math.radians(12), 0), R=4.6, r=0.12, segments=42), root_t3)
    # 八根汉白玉鎏金蟠龙华表环绕外坛
    for i in range(8):
        ang = i * math.tau / 8 + math.pi / 8
        hx, hy = 13.0 * math.cos(ang), 13.0 * math.sin(ang)
        hz = z0 + 1.2
        attach(add_prim("cyl", f"T3_Huabiao_Pillar_{i}", col_stele, mat_white_jade,
                        loc=(hx, hy, hz + 3.6), segments=14, r1=0.40, r2=0.34, depth=7.2), root_t3)
        attach(add_prim("box", f"T3_Huabiao_CloudWing_{i}", col_stele, mat_bronze_gold,
                        loc=(hx, hy, hz + 6.5), rot=(0, 0, ang), scale=(1.75, 0.22, 0.42)), root_t3)
        attach(add_prim("sphere", f"T3_Huabiao_Beacon_{i}", col_stele, mat_lantern,
                        loc=(hx, hy, hz + 7.45), scale=(0.42, 0.42, 0.52)), root_t3)
    # 冲霄柔和神光束
    attach(add_prim("cyl", "Stele_T3_HeavenLightBeam", col_stele, mat_beam,
                    loc=(0, 0, z0 + 46.0), segments=24, r1=3.2, r2=1.4, depth=64.0, smooth=True), root_t3)


# ==============================================================================
# 4. 四角神话气息绚丽古代遗迹（天山天池、昆仑仙宫、不周山、流沙河）
# ==============================================================================
def import_glb_objects(glb_path, target_col, prefix, loc, rot_z=0.0, scale=1.0):
    if not os.path.exists(glb_path):
        return []
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=glb_path)
    new_objs = list(set(bpy.data.objects) - before)
    roots = [o for o in new_objs if o.parent is None]
    holder = bpy.data.objects.new(prefix, None)
    target_col.objects.link(holder)
    for o in new_objs:
        link_to_col(o, target_col)
        if o in roots:
            o.parent = holder
    holder.location = loc
    holder.rotation_euler = (0, 0, rot_z)
    holder.scale = (scale, scale, scale)
    return new_objs


def build_four_mythical_wonders(col_wonders):
    nature_dir = os.path.join(ROOT, "assets", "nature")
    mat_ice = make_pbr_mat("Mat_Ice_Crystal", base_color=(0.74, 0.93, 0.98, 1.0), roughness=0.15, metallic=0.1,
                           emission_color=(0.48, 0.86, 0.96), emission_strength=0.65, alpha=0.86)
    mat_snow_jade = make_pbr_mat("Mat_Snow_Jade", base_color=(0.88, 0.91, 0.93, 1.0), roughness=0.52)
    mat_cyan_roof = make_pbr_mat("Mat_Kunlun_CyanGlaze", base_color=(0.12, 0.42, 0.46, 1.0), roughness=0.34, metallic=0.16)
    mat_gold = make_pbr_mat("Mat_Myth_Gold", base_color=(0.88, 0.68, 0.28, 1.0), roughness=0.30, metallic=0.78,
                            emission_color=(0.95, 0.72, 0.28), emission_strength=0.3)
    mat_verm = make_pbr_mat("Mat_Myth_Vermilion", base_color=(0.66, 0.20, 0.15, 1.0), roughness=0.42)
    mat_glow = make_pbr_mat("Mat_Myth_AmberGlow", base_color=(1.0, 0.74, 0.30, 1.0), roughness=0.3,
                            emission_color=(1.0, 0.62, 0.18), emission_strength=3.6)
    mat_ruin_stone = make_pbr_mat("Mat_Archaic_RuinStone", base_color=(0.28, 0.26, 0.25, 1.0), roughness=0.76, metallic=0.12)
    mat_chain = make_pbr_mat("Mat_Archaic_BronzeChain", base_color=(0.32, 0.40, 0.36, 1.0), roughness=0.45, metallic=0.68)

    # ---------- (1) 西北角 (-54, +36)：天山天池（雪岭环抱瑶池碧水、冰晶仙莲、飞瀑松台） ----------
    import_glb_objects(os.path.join(nature_dir, "Peak_Tianshou.glb"), col_wonders,
                       "NW_Tianshan_MainPeak", (-62.5, 43.5, 13.8), rot_z=0.5, scale=1.65)
    import_glb_objects(os.path.join(nature_dir, "Peak_Juyong.glb"), col_wonders,
                       "NW_Tianshan_SidePeak", (-46.5, 45.5, 13.5), rot_z=-0.8, scale=1.35)
    import_glb_objects(os.path.join(nature_dir, "Crag_Waterfall.glb"), col_wonders,
                       "NW_Tianshan_Waterfall", (-43.5, 34.5, 11.4), rot_z=-0.35, scale=1.45)
    import_glb_objects(os.path.join(nature_dir, "Tree_GuestPine.glb"), col_wonders,
                       "NW_Tianshan_GuestPine", (-46.5, 29.0, 13.8), rot_z=0.4, scale=1.25)

    # 瑶池临水汉白玉观景仙榭与冰晶莲柱
    add_prim("cyl", "NW_Yaochi_JadeTerrace", col_wonders, mat_snow_jade,
             loc=(-57.5, 31.5, 15.6), segments=8, r1=4.2, r2=4.0, depth=1.0)
    for ca in range(6):
        ang = ca * math.tau / 6
        add_prim("cyl", f"NW_Yaochi_Col_{ca}", col_wonders, mat_snow_jade,
                 loc=(-57.5 + 2.8 * math.cos(ang), 31.5 + 2.8 * math.sin(ang), 17.5),
                 segments=10, r1=0.18, r2=0.16, depth=2.9)
    build_curved_roof("NW_Yaochi_PavRoof", col_wonders, mat_cyan_roof, mat_gold,
                      loc=(-57.5, 31.5, 19.0), width=5.8, depth=5.8, roof_h=2.3, overhang=0.8, oct_roof=True)
    # 湖中绽放冰晶灵簇
    for i, (ix, iy, ih, tilt) in enumerate([(-52.5, 37.5, 4.6, 0.12), (-51.2, 36.2, 3.4, -0.18), (-54.2, 36.0, 3.8, 0.15)]):
        add_prim("cyl", f"NW_IceCrystal_{i}", col_wonders, mat_ice,
                 loc=(ix, iy, 15.2 + ih * 0.35), rot=(tilt, -tilt * 0.7, i * 1.1),
                 segments=6, r1=0.75, r2=0.04, depth=ih)

    # ---------- (2) 东北角 (+55, +36)：昆仑仙宫（重峦琼阙、悬浮仙山、汉白玉云桥、金环紫气） ----------
    import_glb_objects(os.path.join(nature_dir, "Peak_Juyong.glb"), col_wonders,
                       "NE_Kunlun_CragBack", (63.0, 44.0, 14.5), rot_z=2.2, scale=1.55)
    import_glb_objects(os.path.join(nature_dir, "Tree_AncientCypress.glb"), col_wonders,
                       "NE_Kunlun_CypressA", (46.5, 42.0, 15.2), rot_z=0.3, scale=1.2)
    import_glb_objects(os.path.join(nature_dir, "Tree_AncientCypress.glb"), col_wonders,
                       "NE_Kunlun_CypressB", (61.0, 29.0, 14.8), rot_z=1.7, scale=1.15)

    # 昆仑主仙殿（二叠高台之上重檐凌霄金阙）
    kz = 19.6
    add_prim("box", "NE_Kunlun_MainPlinth", col_wonders, mat_snow_jade, loc=(55.5, 36.5, kz + 0.8), scale=(11.5, 8.6, 2.2))
    add_prim("box", "NE_Kunlun_HallCore", col_wonders, mat_verm, loc=(55.5, 36.5, kz + 3.9), scale=(8.6, 6.2, 4.2))
    add_prim("box", "NE_Kunlun_HallGlowWin", col_wonders, mat_glow, loc=(55.5, 36.5, kz + 3.9), scale=(6.2, 6.32, 2.4))
    build_curved_roof("NE_Kunlun_LowerEave", col_wonders, mat_cyan_roof, mat_gold,
                      loc=(55.5, 36.5, kz + 5.7), width=10.6, depth=8.0, roof_h=2.2, overhang=1.15, rot_z=-0.35)
    add_prim("box", "NE_Kunlun_UpperStory", col_wonders, mat_verm, loc=(55.5, 36.5, kz + 7.6), scale=(5.8, 4.2, 2.6))
    add_prim("box", "NE_Kunlun_UpperGlow", col_wonders, mat_glow, loc=(55.5, 36.5, kz + 7.6), scale=(4.2, 4.32, 1.5))
    build_curved_roof("NE_Kunlun_TopRoof", col_wonders, mat_cyan_roof, mat_gold,
                      loc=(55.5, 36.5, kz + 8.9), width=7.4, depth=5.6, roof_h=2.6, overhang=1.05, rot_z=-0.35)
    add_prim("torus", "NE_Kunlun_CelestialRing", col_wonders, mat_gold,
             loc=(55.5, 36.5, kz + 10.5), rot=(0.25, -0.2, 0), R=6.8, r=0.16, segments=44)

    # 前方悬浮仙屿配殿与汉白玉弧形彩虹云桥
    add_prim("cyl", "NE_Kunlun_FloatRock", col_wonders, mat_ruin_stone,
             loc=(44.5, 28.5, 16.2), segments=7, r1=3.8, r2=1.1, depth=4.6)
    add_prim("cyl", "NE_Kunlun_GateDeck", col_wonders, mat_snow_jade,
             loc=(44.5, 28.5, 18.6), segments=8, r1=3.9, r2=3.7, depth=0.6)
    build_curved_roof("NE_Kunlun_CloudGateRoof", col_wonders, mat_cyan_roof, mat_gold,
                      loc=(44.5, 28.5, 21.4), width=4.8, depth=4.8, roof_h=2.0, overhang=0.75, oct_roof=True)
    for sx_off in (-1.3, 1.3):
        add_prim("cyl", f"NE_Kunlun_GatePillar_{sx_off}", col_wonders, mat_verm,
                 loc=(44.5 + sx_off, 28.5 - sx_off * 0.6, 20.1), segments=10, r1=0.22, r2=0.2, depth=2.6)
    # 云桥拱段
    for bi in range(9):
        t = bi / 8.0
        bx = lerp(45.5, 51.8, t)
        by = lerp(29.5, 33.8, t)
        bz = lerp(18.7, 20.4, t) + math.sin(t * math.pi) * 1.65
        add_prim("box", f"NE_Kunlun_CloudBridge_{bi}", col_wonders, mat_snow_jade,
                 loc=(bx, by, bz), rot=(0, 0, math.atan2(4.3, 6.3)), scale=(1.2, 2.2, 0.32))

    # ---------- (3) 西南角 (-55, -36)：不周山遗迹（上古擎天断柱、悬浮崩裂神石、玄铜锁链、地火金裂） ----------
    import_glb_objects(os.path.join(nature_dir, "Rock_Cluster.glb"), col_wonders,
                       "SW_Buzhou_RocksA", (-61.0, -41.0, 14.5), rot_z=0.9, scale=2.2)
    import_glb_objects(os.path.join(nature_dir, "Rock_Cluster.glb"), col_wonders,
                       "SW_Buzhou_RocksB", (-46.5, -42.5, 13.8), rot_z=2.5, scale=1.9)

    # 巨型倾斜上古擎天断柱（直径近 8 米，带鎏金神纹凹槽）
    tilt_rot = (math.radians(14), math.radians(-11), math.radians(22))
    add_prim("cyl", "SW_Buzhou_BrokenPillar_Lower", col_wonders, mat_ruin_stone,
             loc=(-55.0, -36.0, 21.5), rot=tilt_rot, segments=12, r1=4.2, r2=3.5, depth=17.5)
    # 断口炽热神脉金核
    add_prim("cyl", "SW_Buzhou_MoltenCore", col_wonders, mat_glow,
             loc=(-53.4, -34.6, 29.8), rot=tilt_rot, segments=10, r1=2.4, r2=2.1, depth=1.6)
    # 悬浮在半空的上半截崩裂天柱柱头与浮空碎岩
    add_prim("cyl", "SW_Buzhou_FloatingCapital", col_wonders, mat_ruin_stone,
             loc=(-50.5, -32.5, 35.8), rot=(math.radians(24), math.radians(-18), 0.4),
             segments=12, r1=3.3, r2=3.9, depth=6.2)
    add_prim("torus", "SW_Buzhou_BronzeCollar", col_wonders, mat_gold,
             loc=(-55.2, -36.2, 20.5), rot=tilt_rot, R=4.05, r=0.28, segments=24)
    for fi, (fx, fy, fz, fs) in enumerate([
        (-48.0, -36.5, 31.5, 1.5), (-57.5, -31.0, 33.2, 1.8), (-53.0, -39.5, 34.0, 1.3), (-46.5, -30.5, 27.5, 1.2)
    ]):
        add_prim("cyl", f"SW_Buzhou_FloatShard_{fi}", col_wonders, mat_ruin_stone,
                 loc=(fx, fy, fz), rot=(fi * 0.7, fi * 1.1, fi * 0.5), segments=5, r1=fs, r2=fs * 0.3, depth=fs * 2.1)
    # 四条粗犷玄铜镇山锁链斜拉天柱
    for ci, (ax, ay, az) in enumerate([(-64.5, -42.5, 14.8), (-44.5, -43.5, 14.2), (-63.5, -27.5, 14.0)]):
        p0 = Vector((ax, ay, az))
        p1 = Vector((-54.2, -35.5, 25.5))
        links_n = 11
        for li in range(links_n):
            t = li / (links_n - 1)
            lp = p0.lerp(p1, t)
            lp.z -= math.sin(t * math.pi) * 1.1  # 自然悬链垂度
            d_vec = (p1 - p0).normalized()
            rot_q = d_vec.to_track_quat('Z', 'Y').to_euler()
            add_prim("box", f"SW_Buzhou_Chain_{ci}_{li}", col_wonders, mat_chain,
                     loc=lp, rot=rot_q, scale=(0.45, 0.25 if li % 2 == 0 else 0.55, 1.35))
    # 裂谷赤金发光灵脉
    add_prim("box", "SW_Buzhou_LeylineGlow", col_wonders, mat_glow,
             loc=(-54.0, -36.0, 12.1), rot=(0, 0, -0.55), scale=(15.5, 1.1, 0.6))

    # ---------- (4) 东南角 (+54, -36)：流沙河古渡（弱水金沙漩涡、镇河古碑群、浮石河灯、玉带拱桥） ----------
    # 从天寿山河借入精雕【玉带石桥】横跨流沙河入口！
    tianshou_blend = os.path.join(SHARED_BLENDS, "负岳_天寿山河.blend")
    if os.path.exists(tianshou_blend):
        with bpy.data.libraries.load(tianshou_blend, link=False) as (data_from, data_to):
            if "负岳_玉带石桥_Jade_Bridge" in data_from.objects:
                data_to.objects = ["负岳_玉带石桥_Jade_Bridge"]
        for ob in data_to.objects:
            if ob:
                col_wonders.objects.link(ob)
                ob.name = "SE_Liusha_JadeBridge"
                ob.location = (41.5, -31.5, 10.6)
                ob.rotation_euler = (0, 0, math.radians(-38))
                ob.scale = (0.95, 1.05, 0.95)

    # 漩涡中心镇河玄金罗盘与残存古渡碑阵
    add_prim("torus", "SE_Liusha_VortexSeal_Outer", col_wonders, mat_gold,
             loc=(54.0, -36.0, 10.42), R=7.6, r=0.22, segments=40)
    add_prim("torus", "SE_Liusha_VortexSeal_Inner", col_wonders, mat_glow,
             loc=(54.0, -36.0, 10.52), R=4.1, r=0.16, segments=32)
    add_prim("cyl", "SE_Liusha_CenterObelisk", col_wonders, mat_ruin_stone,
             loc=(54.0, -36.0, 14.2), segments=6, r1=1.45, r2=0.85, depth=8.5)
    add_prim("sphere", "SE_Liusha_TopBeacon", col_wonders, mat_glow,
             loc=(54.0, -36.0, 18.9), scale=(0.65, 0.65, 0.85))
    # 螺旋排布的流沙浮石与引魂河灯
    for si in range(7):
        ang = si * 0.92
        rad = 5.2 + si * 1.15
        sx = 54.0 + rad * math.cos(ang)
        sy = -36.0 + rad * 0.85 * math.sin(ang)
        add_prim("cyl", f"SE_Liusha_FloatStone_{si}", col_wonders, mat_ruin_stone,
                 loc=(sx, sy, 10.55 + (si % 2) * 0.35), segments=7, r1=1.35, r2=0.75, depth=1.1)
        add_prim("box", f"SE_Liusha_RiverLantern_{si}", col_wonders, mat_glow,
                 loc=(sx, sy, 11.45 + (si % 2) * 0.35), scale=(0.45, 0.45, 0.58))
        if si in (2, 5):
            add_prim("box", f"SE_Liusha_BrokenStele_{si}", col_wonders, mat_ruin_stone,
                     loc=(sx + 0.4, sy, 12.6), rot=(0.08, -0.12, ang), scale=(1.1, 0.42, 3.6))


# ==============================================================================
# 5. 四向城建经营区（突出 3D 建筑建模优势：精雕台基、临水驳岸、坊门街灯、望龙台与母版3D建筑群）
# ==============================================================================
def append_master_building(blend_name, col_name, target_col, inst_name, loc, rot_z=0.0, scale=1.0):
    """从共享素材库追加原版高精度 Cycles/PBR 3D 营城建筑（完整保留内部家具、人物、画卷、鱼灯与水轮！）"""
    bpath = os.path.join(SHARED_BLENDS, blend_name)
    if not os.path.exists(bpath):
        print("WARN missing blend:", bpath)
        return None
    with bpy.data.libraries.load(bpath, link=False) as (data_from, data_to):
        if col_name in data_from.collections:
            data_to.collections = [col_name]
    if not data_to.collections or data_to.collections[0] is None:
        return None
    src_col = data_to.collections[0]
    holder = bpy.data.objects.new(inst_name, None)
    target_col.objects.link(holder)
    all_objs = list(src_col.all_objects)
    obj_set = set(all_objs)
    for o in all_objs:
        link_to_col(o, target_col)
        if o.parent is None or o.parent not in obj_set:
            o.parent = holder
    bpy.data.collections.remove(src_col)
    holder.location = loc
    holder.rotation_euler = (0, 0, rot_z)
    holder.scale = (scale, scale, scale)
    return holder


def build_city_zones_and_architecture(col_infra, col_arch):
    """
    col_infra: 导出到 Terrain_Wonders.glb 的街坊石台、石桥、牌坊、街灯与望龙台（为 3D 建筑提供博物馆级展台底座）
    col_arch : Blender 母版中预置的高精度 3D 建筑群与古树（Godot 中则直接实例化动态 Baifu/Yunjian/Yudeng.tscn！）
    """
    mat_plinth = make_pbr_mat("Mat_City_LimestonePlinth", base_color=(0.72, 0.69, 0.62, 1.0), roughness=0.68)
    mat_curb = make_pbr_mat("Mat_City_SlateCurb", base_color=(0.36, 0.40, 0.42, 1.0), roughness=0.62)
    mat_wood = make_pbr_mat("Mat_City_TimberArch", base_color=(0.56, 0.19, 0.14, 1.0), roughness=0.46)
    mat_tile = make_pbr_mat("Mat_City_BlueTile", base_color=(0.15, 0.34, 0.38, 1.0), roughness=0.40)
    mat_gold = make_pbr_mat("Mat_City_GoldTrim", base_color=(0.85, 0.66, 0.28, 1.0), roughness=0.34, metallic=0.72)
    mat_lamp = make_pbr_mat("Mat_City_StreetLamp", base_color=(1.0, 0.80, 0.42, 1.0), roughness=0.32,
                            emission_color=(1.0, 0.70, 0.26), emission_strength=3.0)

    # 1) 四座跨越护坛玉渠的汉白玉平拱桥 (N / S / E / W, R=17.6m)
    for tag, bx, by, rz in [("N", 0, 17.6, 0), ("S", 0, -17.6, 0), ("E", 17.6, 0, math.pi * 0.5), ("W", -17.6, 0, math.pi * 0.5)]:
        add_prim("box", f"City_CanalBridge_Deck_{tag}", col_infra, mat_plinth,
                 loc=(bx, by, 11.28), rot=(0, 0, rz), scale=(5.4, 5.8, 0.48))
        for side in (-2.4, 2.4):
            ox = bx + (side if rz == 0 else 0)
            oy = by + (0 if rz == 0 else side)
            add_prim("box", f"City_CanalBridge_Rail_{tag}_{side}", col_infra, mat_plinth,
                     loc=(ox, oy, 11.82), rot=(0, 0, rz), scale=(0.32, 5.8, 0.72))

    # 2) 西区尽头【望龙台】汉白玉观景露台与牌坊（X = -74m，站在此处正对云雾中探出的威严龙首！）
    add_prim("cyl", "West_DragonView_Terrace", col_infra, mat_plinth,
             loc=(-73.5, 0.0, 10.9), segments=12, r1=8.2, r2=8.8, depth=1.4)
    for ai in range(-3, 4):
        ang = math.pi + ai * 0.24
        rx, ry = -73.5 + 7.6 * math.cos(ang), 7.6 * math.sin(ang)
        add_prim("box", f"West_DragonView_Post_{ai}", col_infra, mat_plinth,
                 loc=(rx, ry, 12.1), rot=(0, 0, ang), scale=(0.42, 0.42, 1.25))
    # 望龙牌坊
    for py_s in (-3.2, 3.2):
        add_prim("cyl", f"West_Paifang_Col_{py_s}", col_infra, mat_wood,
                 loc=(-66.5, py_s, 13.5), segments=12, r1=0.28, r2=0.25, depth=4.8)
    build_curved_roof("West_Paifang_Roof", col_infra, mat_tile, mat_gold,
                      loc=(-66.5, 0.0, 15.9), width=2.4, depth=8.6, roof_h=1.55, overhang=0.65)

    # 3) 街巷暖光宫灯（衬托建筑夜间与黄昏氛围，引导街道纵深视线）
    lamp_coords = [
        (-4.2, 24.5), (4.2, 24.5), (-4.2, -22.5), (4.2, -22.5),
        (24.5, -4.0), (24.5, 4.0), (-24.5, -4.0), (-24.5, 4.0),
        (-22.5, 29.0), (22.5, 29.0), (-22.5, -26.5), (22.5, -26.5),
        (40.5, 8.5), (40.5, -8.5), (-40.5, 8.5), (-40.5, -8.5), (-70.0, -4.8), (-70.0, 4.8)
    ]
    for i, (lx, ly) in enumerate(lamp_coords):
        tz, _ = sample_terrain(lx, ly)
        add_prim("cyl", f"Street_Lantern_Post_{i:02d}", col_infra, mat_wood,
                 loc=(lx, ly, tz + 1.45), segments=8, r1=0.11, r2=0.09, depth=2.9)
        add_prim("box", f"Street_Lantern_Arm_{i:02d}", col_infra, mat_wood,
                 loc=(lx, ly, tz + 2.85), scale=(0.75, 0.12, 0.12))
        add_prim("sphere", f"Street_Lantern_Bulb_{i:02d}", col_infra, mat_lamp,
                 loc=(lx + 0.28, ly, tz + 2.58), scale=(0.24, 0.24, 0.32))

    # 4) 待建空地块精致青石坊界标（提示玩家可自由扩建的 12m×12m 标准营城地块）
    empty_plots = [
        ("Plot_N_West", -28.0, 21.5), ("Plot_N_East", 28.0, 21.5),
        ("Plot_S_West", -28.0, -20.5), ("Plot_S_East", 28.0, -20.5),
        ("Plot_E_Outer", 63.5, 0.0), ("Plot_W_Outer", -63.5, 0.0),
    ]
    for pname, px, py in empty_plots:
        pz, _ = sample_terrain(px, py)
        add_prim("box", pname + "_Apron", col_infra, mat_plinth, loc=(px, py, pz - 0.12), scale=(11.6, 11.6, 0.36))
        add_prim("box", pname + "_Border", col_infra, mat_curb, loc=(px, py, pz - 0.16), scale=(12.2, 12.2, 0.28))

    # 5) 核心亮点：在四大建造区精选最佳朝向与水系接口，摆入高精度 3D 营城建筑母版！
    # 注意：建筑在 Blender 中 -Y 为正门街面（鱼灯酒楼临水面、书院讲堂敞轩面、水车水轮侧面），
    # 我们让主要建筑敞开面朝向南/东南主视角 (-Y / +X-Y)，使镜头拉近时能一眼望进讲堂与二楼宴席内部！
    showcase_buildings = [
        # 北区（第一关开放 - 草地）：云笺书院（坐北朝南，敞轩书案正对镜头！）+ 白浮水车（跨白浮清泉溪流！）
        ("负岳_云笺书院.blend", "负岳_云笺书院", "Arch_N1_YunjianAcademy", (-14.5, 35.5, 11.12), math.radians(-12), 1.0),
        ("负岳_白浮水车.blend", "负岳_白浮水车", "Arch_N2_BaifuWatermill", (14.5, 35.2, 11.08), math.radians(15), 1.0),
        # 南区（第一关开放 - 草地）：鱼灯酒楼（临芳洲漕渠水街，锦鲤花灯与二层宴饮通透可见！）+ 云笺书院南院
        ("负岳_鱼灯酒楼.blend", "负岳_鱼灯酒楼", "Arch_S1_YudengTavern", (-14.5, -34.8, 11.10), math.radians(18), 1.0),
        ("负岳_白浮水车.blend", "负岳_白浮水车", "Arch_S2_BaifuSouth", (14.8, -34.6, 11.08), math.radians(-22), 1.0),
        # 东区（第二关解锁 - 鸣沙绿洲）：白浮水车（傍月牙绿洲泉）+ 鱼灯酒楼（沙洲行商酒肆）
        ("负岳_白浮水车.blend", "负岳_白浮水车", "Arch_E1_OasisWatermill", (48.0, 13.2, 11.12), math.radians(-35), 1.0),
        ("负岳_鱼灯酒楼.blend", "负岳_鱼灯酒楼", "Arch_E2_OasisTavern", (48.0, -13.5, 11.12), math.radians(-18), 1.0),
        # 西区（第三关解锁 - 苍雪琼台）：云笺书院（雪松书院）+ 鱼灯酒楼（暖灯映瑞雪，极致反差凸显室内细节！）
        ("负岳_云笺书院.blend", "负岳_云笺书院", "Arch_W1_SnowAcademy", (-48.0, 13.5, 11.12), math.radians(22), 1.0),
        ("负岳_鱼灯酒楼.blend", "负岳_鱼灯酒楼", "Arch_W2_SnowTavern", (-48.0, -13.5, 11.12), math.radians(28), 1.0),
    ]
    for bfile, cname, iname, bloc, brot, bsc in showcase_buildings:
        # 建筑下方铺设承托石台，完美衔接 -0.53m 台基
        add_prim("box", iname + "_BasePad", col_infra, mat_curb,
                 loc=(bloc[0], bloc[1], bloc[2] - 0.52), rot=(0, 0, brot), scale=(12.6, 12.6, 0.55))
        append_master_building(bfile, cname, col_arch, iname, bloc, rot_z=brot, scale=bsc)

    # 6) 街坊园林古树点缀（垂柳依水、金秋银杏、苍松翠柏，疏密得当绝不遮挡建筑正面！）
    nature_dir = os.path.join(ROOT, "assets", "nature")
    trees = [
        ("Tree_WeepingWillow.glb", "CityTree_Willow_N", (2.5, 31.5, 10.7), 0.4, 0.95),
        ("Tree_WeepingWillow.glb", "CityTree_Willow_S", (1.8, -28.8, 10.6), 2.1, 0.95),
        ("Tree_GinkgoAutumn.glb", "CityTree_Ginkgo_N", (-25.5, 34.5, 11.0), 1.1, 0.90),
        ("Tree_GinkgoAutumn.glb", "CityTree_Ginkgo_E", (43.5, 1.5, 10.9), 0.7, 0.88),
        ("Tree_GuestPine.glb", "CityTree_Pine_W1", (-61.5, 11.5, 11.0), -0.6, 0.92),
        ("Tree_AncientCypress.glb", "CityTree_Cypress_W2", (-61.5, -11.5, 11.0), 1.4, 0.95),
    ]
    for tfile, tname, tloc, trotz, tsc in trees:
        import_glb_objects(os.path.join(nature_dir, tfile), col_infra, tname, tloc, rot_z=trotz, scale=tsc)


# ==============================================================================
# 6. 三关神兽身下边缘远景世界（Z = -44m ~ -60m 强烈高低差 + 截然不同的色调与视觉呈现）
# ==============================================================================
def build_stage1_outer_grassland(col_s1):
    """
    第一关边缘：神兽移动到草原 —— 山下（Z = -46m，低于主城近 58 米！）连绵起伏的苍茫青黛牧野与蜿蜒银河。
    色调专门采用带大气透视青蓝色偏的远景苍黛翠青色，与神兽背上温暖明朗的营城草地及朱漆建筑形成鲜明区分！
    """
    nx, ny = 96, 96
    span = 460.0
    bm = bmesh.new()
    grid = []
    vcols = []
    for iy in range(ny + 1):
        y = lerp(-span, span, iy / ny)
        row = []
        for ix in range(nx + 1):
            x = lerp(-span, span, ix / nx)
            r = math.hypot(x * 0.85, y)
            n1 = fbm2(x * 0.009 + 4.2, y * 0.009 - 2.8, octaves=4)
            n2 = fbm2(x * 0.026 - 7.1, y * 0.026 + 5.3, octaves=3)
            # 远处连绵丘陵群山在天际微微隆起，神兽正下方平坦低垂
            horizon_hills = smoothstep(145.0, 410.0, r) * (22.0 + n1 * 42.0)
            z = -50.0 + (n1 - 0.5) * 14.0 + (n2 - 0.5) * 4.5 + horizon_hills

            # 蜿蜒穿过山下草原的远方银带长河
            river_y = -95.0 + 48.0 * math.sin(x * 0.0095)
            d_riv = abs(y - river_y)
            is_riv = 1.0 - smoothstep(12.0, 24.0, d_riv)
            z -= is_riv * 3.5

            # 大气透视苍黛青草原色调（比龟背草地更偏冷青苍茫，绝不雷同！）
            c_low = (0.16, 0.34, 0.33, 1.0)
            c_high = (0.25, 0.45, 0.40, 1.0)
            c_dist = (0.32, 0.48, 0.54, 1.0)
            col = lerp_col(c_low, c_high, clamp01(n1 * 1.2))
            col = lerp_col(col, c_dist, smoothstep(180.0, 430.0, r) * 0.72)
            if is_riv > 0.05:
                col = lerp_col(col, (0.48, 0.68, 0.76, 1.0), is_riv * 0.88)

            row.append(bm.verts.new((x, y, z)))
            vcols.append(col)
        grid.append(row)

    for iy in range(ny):
        for ix in range(nx):
            bm.faces.new((grid[iy][ix], grid[iy][ix + 1], grid[iy + 1][ix + 1], grid[iy + 1][ix]))

    me = bpy.data.meshes.new("Stage1_UnderBeast_Prairie")
    bm.to_mesh(me)
    bm.free()
    set_smooth(me)
    ca = me.color_attributes.new(name="Col", type='BYTE_COLOR', domain='POINT')
    flat = []
    for c in vcols:
        flat.extend(c)
    ca.data.foreach_set("color", flat)

    mat_s1 = make_pbr_mat("Mat_Stage1_DistantPrairie", roughness=0.90, metallic=0.0, use_vcol=True)
    me.materials.append(mat_s1)
    ob = bpy.data.objects.new("Stage1_UnderBeast_Prairie", me)
    col_s1.objects.link(ob)

    # 山腰环绕薄雾环带（强化龟背高崖与山下草原的百丈悬殊高低差！）
    mat_haze = make_pbr_mat("Mat_Stage1_ValleyMist", base_color=(0.76, 0.86, 0.88, 1.0), roughness=0.95,
                            emission_color=(0.70, 0.82, 0.86), emission_strength=0.2, alpha=0.38)
    for i in range(14):
        ang = i * math.tau / 14
        rx, ry = 148.0 * math.cos(ang), 108.0 * math.sin(ang)
        add_prim("sphere", f"Stage1_ValleyMist_{i:02d}", col_s1, mat_haze,
                 loc=(rx, ry, -24.0 + (i % 3) * 2.5), scale=(42.0, 28.0, 5.5), u=14, v=10, smooth=True)


def build_stage2_outer_highsky(col_s2):
    """
    第二关边缘：神兽移动到九霄高空 —— 边缘深渊与天际尽是璀璨星空与绚烂火烧云海！
    """
    # 1) 翻涌的绚烂火烧云海地形层（赤金、珊瑚橘、晚霞绛紫渐变）
    nx, ny = 88, 88
    span = 450.0
    bm = bmesh.new()
    grid = []
    vcols = []
    for iy in range(ny + 1):
        y = lerp(-span, span, iy / ny)
        row = []
        for ix in range(nx + 1):
            x = lerp(-span, span, ix / nx)
            r = math.hypot(x * 0.85, y)
            # 中央留出深邃星渊孔洞，四周云涛翻卷
            n1 = fbm2(x * 0.013 + 9.1, y * 0.013 + 3.4, octaves=4)
            billow = abs(math.sin(x * 0.022 + n1 * 4.0) * math.cos(y * 0.024 - n1 * 3.2))
            z = -44.0 + n1 * 18.0 + billow * 11.0 + smoothstep(130.0, 390.0, r) * 24.0

            # 火烧云绚丽色彩：高处炽金珊瑚橙，低谷暮紫深蓝
            t_fire = clamp01((z + 42.0) / 28.0)
            c_violet = (0.18, 0.12, 0.28, 1.0)
            c_crimson = (0.78, 0.26, 0.22, 1.0)
            c_gold = (1.00, 0.68, 0.26, 1.0)
            col = lerp_col(c_violet, c_crimson, smoothstep(0.0, 0.58, t_fire))
            col = lerp_col(col, c_gold, smoothstep(0.48, 1.0, t_fire))

            row.append(bm.verts.new((x, y, z)))
            vcols.append(col)
        grid.append(row)

    for iy in range(ny):
        for ix in range(nx):
            bm.faces.new((grid[iy][ix], grid[iy][ix + 1], grid[iy + 1][ix + 1], grid[iy + 1][ix]))

    me = bpy.data.meshes.new("Stage2_SunsetFireCloudSea")
    bm.to_mesh(me)
    bm.free()
    set_smooth(me)
    ca = me.color_attributes.new(name="Col", type='BYTE_COLOR', domain='POINT')
    flat = []
    for c in vcols:
        flat.extend(c)
    ca.data.foreach_set("color", flat)

    mat_firecloud = make_pbr_mat("Mat_Stage2_FireClouds", roughness=0.72, use_vcol=True,
                                 emission_color=(0.95, 0.42, 0.18), emission_strength=0.45)
    me.materials.append(mat_firecloud)
    col_s2.objects.link(bpy.data.objects.new("Stage2_SunsetFireCloudSea", me))

    # 立体蓬松火烧云团环绕神兽外缘
    mat_puff_gold = make_pbr_mat("Mat_Stage2_GlowCloudGold", base_color=(0.98, 0.56, 0.26, 1.0), roughness=0.65,
                                 emission_color=(1.0, 0.52, 0.20), emission_strength=0.85, alpha=0.88)
    mat_puff_rose = make_pbr_mat("Mat_Stage2_GlowCloudRose", base_color=(0.72, 0.25, 0.36, 1.0), roughness=0.70,
                                 emission_color=(0.82, 0.28, 0.32), emission_strength=0.55, alpha=0.85)
    rng = random.Random(202)
    for i in range(24):
        ang = i * math.tau / 24 + rng.uniform(-0.1, 0.1)
        dist = rng.uniform(135.0, 235.0)
        cx, cy = dist * math.cos(ang), dist * 0.78 * math.sin(ang)
        cz = rng.uniform(-32.0, -14.0)
        mat_c = mat_puff_gold if i % 2 == 0 else mat_puff_rose
        add_prim("sphere", f"Stage2_FireCloudBillow_{i:02d}", col_s2, mat_c,
                 loc=(cx, cy, cz), scale=(rng.uniform(24, 42), rng.uniform(18, 34), rng.uniform(7, 13)), u=16, v=12, smooth=True)

    # 2) 璀璨星穹与深渊星河（合并为单一高效发光星群网格，数百颗璀璨金蓝星辰环绕上下四方！）
    bm_s = bmesh.new()
    star_cols = []
    for i in range(360):
        theta = rng.uniform(0, math.tau)
        phi = rng.uniform(-0.32, 1.25)
        rad = rng.uniform(240.0, 440.0)
        sx = rad * math.cos(phi) * math.cos(theta)
        sy = rad * math.cos(phi) * math.sin(theta)
        sz = rad * math.sin(phi) - 18.0
        # 避免落入神兽躯体内部
        if abs(sx) < 150 and abs(sy) < 100 and -35 < sz < 45:
            continue
        sr = rng.uniform(0.9, 2.8)
        ret = bmesh.ops.create_icosphere(bm_s, subdivisions=1, radius=sr)
        for v in ret["verts"]:
            v.co += Vector((sx, sy, sz))
        scol = rng.choice([(1.0, 0.92, 0.68, 1.0), (1.0, 0.72, 0.42, 1.0), (0.68, 0.86, 1.0, 1.0)])
        for _ in ret["verts"]:
            star_cols.append(scol)

    me_s = bpy.data.meshes.new("Stage2_StarryCosmos")
    bm_s.to_mesh(me_s)
    bm_s.free()
    ca_s = me_s.color_attributes.new(name="Col", type='BYTE_COLOR', domain='POINT')
    flat_s = []
    for c in star_cols:
        flat_s.extend(c)
    ca_s.data.foreach_set("color", flat_s)
    mat_stars = make_pbr_mat("Mat_Stage2_Stars", roughness=0.1, use_vcol=True,
                             emission_color=(1.0, 0.88, 0.62), emission_strength=4.5)
    me_s.materials.append(mat_stars)
    col_s2.objects.link(bpy.data.objects.new("Stage2_StarryCosmos", me_s))


def build_stage3_outer_desertsnow(col_s3):
    """
    第三关边缘：神兽移动到沙漠 —— 神兽身下遍地黄沙与磅礴起伏的赤金大漠，天际环绕巍峨皑皑雪山群峰！
    """
    nx, ny = 104, 104
    span = 470.0
    bm = bmesh.new()
    grid = []
    vcols = []
    for iy in range(ny + 1):
        y = lerp(-span, span, iy / ny)
        row = []
        for ix in range(nx + 1):
            x = lerp(-span, span, ix / nx)
            r = math.hypot(x * 0.86, y)
            n1 = fbm2(x * 0.010 - 6.3, y * 0.010 + 4.1, octaves=4)
            n2 = fbm2(x * 0.032 + 2.2, y * 0.032 - 8.5, octaves=3)

            # 磅礴新月形大漠沙垄波纹
            dune_ridge = abs(math.sin(x * 0.026 + y * 0.014 + n1 * 2.8)) ** 0.65
            z_dune = -52.0 + dune_ridge * 14.5 + (n1 - 0.5) * 12.0

            # 外圈 (R > 250m) 拔地而起环绕磅礴大漠的昆仑大雪山群峰（高达 Z = +55m！）
            mtn_t = smoothstep(235.0, 430.0, r)
            jag = abs(math.sin(math.atan2(y, x) * 11.0 + n1 * 4.5)) * 0.55 + n2 * 0.45
            mtn_h = (mtn_t ** 1.35) * (48.0 + jag * 68.0)
            z = z_dune + mtn_h

            # 遍地赤金黄沙色调 -> 山麓苍岩 -> 峰顶皑皑白雪！
            c_sand_dark = (0.68, 0.44, 0.20, 1.0)
            c_sand_lit = (0.88, 0.67, 0.35, 1.0)
            col = lerp_col(c_sand_dark, c_sand_lit, clamp01(dune_ridge * 0.85 + n2 * 0.25))

            if mtn_h > 8.0:
                w_rock = smoothstep(8.0, 28.0, mtn_h)
                col = lerp_col(col, (0.34, 0.39, 0.46, 1.0), w_rock)
            if z > -6.0 and r > 250.0:
                w_snowcap = smoothstep(-6.0, 18.0, z)
                col = lerp_col(col, (0.94, 0.96, 0.99, 1.0), w_snowcap)

            row.append(bm.verts.new((x, y, z)))
            vcols.append(col)
        grid.append(row)

    for iy in range(ny):
        for ix in range(nx):
            bm.faces.new((grid[iy][ix], grid[iy][ix + 1], grid[iy + 1][ix + 1], grid[iy + 1][ix]))

    me = bpy.data.meshes.new("Stage3_DesertDunes_SnowPeaks")
    bm.to_mesh(me)
    bm.free()
    set_smooth(me)
    ca = me.color_attributes.new(name="Col", type='BYTE_COLOR', domain='POINT')
    flat = []
    for c in vcols:
        flat.extend(c)
    ca.data.foreach_set("color", flat)

    mat_s3 = make_pbr_mat("Mat_Stage3_DesertAndSnowMtns", roughness=0.82, use_vcol=True)
    me.materials.append(mat_s3)
    col_s3.objects.link(bpy.data.objects.new("Stage3_DesertDunes_SnowPeaks", me))


# ==============================================================================
# 7. 灯光、多视角相机预设与模块化 GLB / Blender 母版导出
# ==============================================================================
def setup_studio_lighting_and_cameras(col_rig):
    sc = bpy.context.scene
    w = bpy.data.worlds.new("Fuyue_World")
    sc.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND')
    bg.inputs[0].default_value = (0.58, 0.69, 0.80, 1.0)
    bg.inputs[1].default_value = 0.72

    # 温暖东方斜阳主光 + 天青漫反射补光（最能凸显古建飞檐瓦垄与室内纵深光影！）
    sun_d = bpy.data.lights.new("Sun_Main", 'SUN')
    sun_d.color = (1.0, 0.90, 0.76)
    sun_d.energy = 3.8
    sun_d.angle = math.radians(2.8)
    sun = bpy.data.objects.new("Sun_Main", sun_d)
    col_rig.objects.link(sun)
    sun.rotation_euler = (math.radians(52), math.radians(14), math.radians(-38))

    fill_d = bpy.data.lights.new("Sky_Fill", 'SUN')
    fill_d.color = (0.68, 0.82, 1.0)
    fill_d.energy = 1.05
    fill_d.angle = math.radians(25.0)
    fill = bpy.data.objects.new("Sky_Fill", fill_d)
    col_rig.objects.link(fill)
    fill.rotation_euler = (math.radians(42), math.radians(-18), math.radians(145))

    def make_cam(name, loc, target, ortho_scale=None, fov=36.0):
        cd = bpy.data.cameras.new(name)
        cd.clip_start = 0.2
        cd.clip_end = 1500.0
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

    # 预设 5 台叙事与审图镜头（严格覆盖 PDF 全部视角需求！）
    cam_over = make_cam("Cam_01_FullNineZones_Overview", (125.0, -145.0, 118.0), (-6.0, 0.0, 10.0), fov=40.0)
    make_cam("Cam_02_MinZoom_OneThirdMap", (38.0, -68.0, 52.0), (-2.0, -18.0, 13.0), ortho_scale=68.0)
    make_cam("Cam_03_MaxZoom_YunjianInterior", (-6.0, 16.5, 19.8), (-14.5, 35.5, 13.6), ortho_scale=18.5)
    make_cam("Cam_04_MaxZoom_YudengInterior", (-4.5, -52.5, 20.5), (-14.5, -34.8, 14.8), ortho_scale=19.2)
    make_cam("Cam_05_WesternBuild_DragonHead", (-22.0, -58.0, 36.0), (-92.0, -2.0, 17.5), fov=42.0)
    sc.camera = cam_over

    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 32
    sc.cycles.use_denoising = True
    sc.view_settings.view_transform = 'AgX'
    sc.view_settings.look = 'AgX - Medium High Contrast'
    sc.view_settings.exposure = 0.15


def export_collections_glb(collections, filepath):
    bpy.ops.object.select_all(action='DESELECT')
    count = 0
    for c in collections:
        for o in c.all_objects:
            o.hide_viewport = False
            o.select_set(True)
            count += 1
    print(f"Exporting {count} objects -> {filepath}")
    valid_props = {p.identifier for p in bpy.ops.export_scene.gltf.get_rna_type().properties}
    gltf_kwargs = {
        "filepath": filepath,
        "export_format": 'GLB',
        "use_selection": True,
        "export_apply": True,
        "export_yup": True,
        "export_attributes": True,
        "export_vertex_color": 'MATERIAL',
    }
    filtered = {k: v for k, v in gltf_kwargs.items() if k in valid_props}
    bpy.ops.export_scene.gltf(**filtered)
    bpy.ops.object.select_all(action='DESELECT')


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)

    col_bixi = get_collection("01_神兽本体与空甲")
    col_terrain = get_collection("02_九宫山岳地形与水系")
    col_stele = get_collection("03_中央通天负岳石碑_三阶")
    col_wonders = get_collection("04_四角神话奇观遗迹")
    col_infra = get_collection("05_四向城建街坊底座")
    col_arch = get_collection("06_高精度3D营城建筑示范")
    col_s1 = get_collection("07_第一关边缘_山下连绵草原")
    col_s2 = get_collection("08_第二关边缘_高空星河火烧云")
    col_s3 = get_collection("09_第三关边缘_瀚海黄沙与雪山")
    col_rig = get_collection("10_相机与灯光预设")

    print("[1/6] 构建神兽巨躯与西方龙首云障...")
    build_bixi_and_western_clouds(col_bixi, col_terrain)

    print("[2/6] 构建九宫无缝过渡山背地形与清泉水系...")
    build_nine_zones_terrain(col_terrain)

    print("[3/6] 构建中央三阶可生长通天【负岳】石碑...")
    build_central_towering_stele(col_stele)

    print("[4/6] 构建四角神话遗迹（天山天池、昆仑仙宫、不周山、流沙河）...")
    build_four_mythical_wonders(col_wonders)

    print("[5/6] 构建四向城建街坊与高精度 3D 营城建筑示范群...")
    build_city_zones_and_architecture(col_infra, col_arch)

    print("[6/6] 构建三关神兽身下边缘远景世界并导出 GLB 与母版 Blend...")
    build_stage1_outer_grassland(col_s1)
    build_stage2_outer_highsky(col_s2)
    build_stage3_outer_desertsnow(col_s3)
    setup_studio_lighting_and_cameras(col_rig)

    # 模块化导出供 Godot 4.7 实时交互场景无缝装载
    export_collections_glb([col_terrain, col_wonders, col_infra],
                           os.path.join(EXPORT_DIR, "Fuyue_NineZones_Terrain_Wonders.glb"))
    export_collections_glb([col_stele],
                           os.path.join(EXPORT_DIR, "Fuyue_Central_Stele_Tiers.glb"))
    export_collections_glb([col_s1],
                           os.path.join(EXPORT_DIR, "Fuyue_Outer_Stage1_Grassland.glb"))
    export_collections_glb([col_s2],
                           os.path.join(EXPORT_DIR, "Fuyue_Outer_Stage2_HighSky.glb"))
    export_collections_glb([col_s3],
                           os.path.join(EXPORT_DIR, "Fuyue_Outer_Stage3_DesertSnow.glb"))

    # 默认在 Blender 母版中显示第一关山下草原（第二、三关远景隐藏于大纲视图中，用户随时可一键点亮眼睛切换查看）
    col_s2.hide_viewport = True
    col_s2.hide_render = True
    col_s3.hide_viewport = True
    col_s3.hide_render = True

    try:
        bpy.ops.file.pack_all()
    except Exception as e:
        print("Pack note:", e)

    blend_out = os.path.join(EXPORT_DIR, "Fuyue_NineZones_3DMap.blend")
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=blend_out, compress=True)
    print("ALL DONE ->", blend_out)


if __name__ == "__main__":
    main()
