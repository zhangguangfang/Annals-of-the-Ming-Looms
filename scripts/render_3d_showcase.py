# -*- coding: utf-8 -*-
"""
从 exports/Fuyue_NineZones_3DMap.blend 渲染 6 张核心验收与展示大图（Cycles + AgX + Denoise）：
1. Map2_01_Stage1_Grassland_Overview.png     —— 九宫全景 + 第一关山下连绵苍原 + 陡峭龟背山坡
2. Map2_02_MinZoom_OneThirdMap.png           —— 最小缩放档（全视约1/3九宫区域，建筑体量饱满清晰）
3. Map2_03_MaxZoom_Yunjian_Interior.png      —— 最大缩放档（看进云笺书院讲堂画卷、学子书案与锦鲤庭院内部）
4. Map2_04_MaxZoom_Yudeng_Interior.png       —— 最大缩放档（看进鱼灯酒楼二层宴席、锦鲤花灯与临水河埠内部）
5. Map2_05_WestDragonHead_Stage2_HighSky.png —— 西区望龙台半隐半现威严龙首 + 第二关高空璀璨星空与火烧云
6. Map2_06_Stage3_DesertSnow_FullStele.png   —— 第三关身下遍地黄沙大漠与远方雪山 + 三阶通天圣碑盛景
"""

import os
import math
import time
import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BLEND_PATH = os.path.join(ROOT, "exports", "Fuyue_NineZones_3DMap.blend")
RENDER_DIR = os.path.join(ROOT, "renders")
os.makedirs(RENDER_DIR, exist_ok=True)


def set_col_vis(name, vis):
    c = bpy.data.collections.get(name)
    if c:
        c.hide_render = not vis
        c.hide_viewport = not vis


def set_stele_tier(tier):
    """控制中央通天石碑在渲染中的进阶高度（1=初立, 2=兴盛碑亭, 3=通天宝顶）"""
    t2 = bpy.data.objects.get("Stele_Tier2_Prosperity")
    t3 = bpy.data.objects.get("Stele_Tier3_HeavenCrown")
    for root, show in [(t2, tier >= 2), (t3, tier >= 3)]:
        if not root:
            continue
        stack = [root]
        while stack:
            o = stack.pop()
            o.hide_render = not show
            o.hide_viewport = not show
            stack.extend(o.children)


def set_world_sky(color_rgba, strength, sun_color=(1.0, 0.90, 0.76), sun_energy=3.8):
    sc = bpy.context.scene
    if sc.world and sc.world.use_nodes:
        bg = next((n for n in sc.world.node_tree.nodes if n.type == 'BACKGROUND'), None)
        if bg:
            bg.inputs[0].default_value = color_rgba
            bg.inputs[1].default_value = strength
    sun = bpy.data.objects.get("Sun_Main")
    if sun and sun.data:
        sun.data.color = sun_color
        sun.data.energy = sun_energy


def aim_camera(cam_name, loc, target, ortho_scale=None, fov=None):
    cam = bpy.data.objects.get(cam_name)
    if not cam:
        return
    cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    if ortho_scale is not None:
        cam.data.type = 'ORTHO'
        cam.data.ortho_scale = ortho_scale
    elif fov is not None:
        cam.data.type = 'PERSP'
        cam.data.angle = math.radians(fov)
    bpy.context.scene.camera = cam


def render_shot(filename, res_x=1440, res_y=900, samples=28):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 5
    sc.render.resolution_x = res_x
    sc.render.resolution_y = res_y
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = 'PNG'
    out = os.path.join(RENDER_DIR, filename)
    sc.render.filepath = out
    t0 = time.time()
    bpy.ops.render.render(write_still=True)
    print(f"Rendered {filename} in {time.time() - t0:.1f}s")


def main():
    bpy.ops.wm.open_mainfile(filepath=BLEND_PATH)

    # 1. 第一关：九宫山河与山下连绵苍原全景（展示九宫布局、南北草地城邦、四角奇观、陡峭龟背与山下草原高低差）
    set_col_vis("07_第一关边缘_山下连绵草原", True)
    set_col_vis("08_第二关边缘_高空星河火烧云", False)
    set_col_vis("09_第三关边缘_瀚海黄沙与雪山", False)
    set_stele_tier(2)
    set_world_sky((0.55, 0.70, 0.82, 1.0), 0.78, sun_color=(1.0, 0.91, 0.78), sun_energy=3.9)
    aim_camera("Cam_01_FullNineZones_Overview", (124.0, -142.0, 112.0), (-8.0, 0.0, 9.5), fov=41.0)
    render_shot("Map2_01_Stage1_Grassland_Overview.png", 1440, 860, samples=26)

    # 2. PDF 最小缩放标准视角：全视约三分之一个九格地图区域（石碑神坛 + 南区芳洲水街 + 流沙河过渡）
    aim_camera("Cam_02_MinZoom_OneThirdMap", (44.0, -78.0, 56.0), (2.0, -22.0, 13.5), ortho_scale=68.0)
    render_shot("Map2_02_MinZoom_OneThirdMap.png", 1440, 860, samples=26)

    # 3. PDF 最大缩放标准视角 A：直视【云笺书院】精细 3D 内部（讲堂画卷、先生授业、学子书案、紫藤锦鲤）
    # 云笺书院位于 (-14.5, 35.5, 11.12), rot_z = -12 deg，正门敞轩朝向 -Y 偏西
    aim_camera("Cam_03_MaxZoom_YunjianInterior", (-6.2, 17.5, 20.4), (-14.8, 35.5, 13.6), ortho_scale=17.5)
    render_shot("Map2_03_MaxZoom_Yunjian_Interior.png", 1280, 860, samples=32)

    # 4. PDF 最大缩放标准视角 B：直视【鱼灯酒楼】精细 3D 内部（一二层宴席、巨型锦鲤花灯、蒸笼酒坛与临水码头）
    # 鱼灯酒楼位于 (-14.5, -34.8, 11.10), rot_z = +18 deg
    aim_camera("Cam_04_MaxZoom_YudengInterior", (-4.8, -53.2, 20.8), (-14.5, -34.8, 15.0), ortho_scale=18.2)
    render_shot("Map2_04_MaxZoom_Yudeng_Interior.png", 1280, 860, samples=32)

    # 5. 第二关高空璀璨星空与绚烂火烧云 + 往最西建设望见云雾中威严探出的神兽龙首！
    set_col_vis("07_第一关边缘_山下连绵草原", False)
    set_col_vis("08_第二关边缘_高空星河火烧云", True)
    set_col_vis("09_第三关边缘_瀚海黄沙与雪山", False)
    set_stele_tier(2)
    set_world_sky((0.08, 0.10, 0.22, 1.0), 0.62, sun_color=(1.0, 0.68, 0.42), sun_energy=3.2)
    aim_camera("Cam_05_WesternBuild_DragonHead", (-8.0, -76.0, 44.0), (-92.0, -4.0, 14.5), fov=45.0)
    render_shot("Map2_05_WestDragonHead_Stage2_HighSky.png", 1440, 860, samples=26)

    # 6. 第三关神兽身下遍地黄沙大漠与皑皑雪山 + 中央通天圣碑三阶满级盛景！
    set_col_vis("07_第一关边缘_山下连绵草原", False)
    set_col_vis("08_第二关边缘_高空星河火烧云", False)
    set_col_vis("09_第三关边缘_瀚海黄沙与雪山", True)
    set_stele_tier(3)
    set_world_sky((0.76, 0.66, 0.52, 1.0), 0.76, sun_color=(1.0, 0.86, 0.66), sun_energy=4.1)
    aim_camera("Cam_01_FullNineZones_Overview", (132.0, -138.0, 96.0), (0.0, 4.0, 14.0), fov=46.0)
    render_shot("Map2_06_Stage3_DesertSnow_FullStele.png", 1440, 860, samples=26)


if __name__ == "__main__":
    main()
