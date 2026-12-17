# -*- coding: utf-8 -*-
"""
从 exports/Fuyue_GridCity_3DMap.blend 渲染《负岳》小地图（九宫里坊 1×1 网格）验收/展示大图。

用法：
  blender -b --python scripts/render_grid_city_showcase.py
  blender -b --python scripts/render_grid_city_showcase.py -- --preview --shots overview,axon
"""

import os
import sys
import math
import time
import bpy
from mathutils import Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(SCRIPT_DIR)
BLEND_PATH = os.path.join(ROOT, "masters", "Fuyue_GridCity_3DMap.blend")
RENDER_DIR = os.path.join(ROOT, "renders")
PREVIEW_DIR = os.path.join(ROOT, "scratch", "grid_preview")
os.makedirs(RENDER_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)

try:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass

OUTER_COLS = {
    1: "07_第一关边缘_山下连绵草原",
    2: "08_第二关边缘_高空星河火烧云",
    3: "09_第三关边缘_瀚海黄沙与雪山",
}


def set_outer_stage(stage):
    for s, cname in OUTER_COLS.items():
        c = bpy.data.collections.get(cname)
        if c:
            vis = (s == stage)
            c.hide_render = not vis
            c.hide_viewport = not vis


def set_stele_tier(tier):
    for name, show in (("Stele_Tier2_Prosperity", tier >= 2), ("Stele_Tier3_HeavenCrown", tier >= 3)):
        root = bpy.data.objects.get(name)
        if not root:
            continue
        stack = [root]
        while stack:
            o = stack.pop()
            o.hide_render = not show
            o.hide_viewport = not show
            stack.extend(o.children)


def set_sky(color_rgba, strength, sun_color=(1.0, 0.90, 0.76), sun_energy=3.9):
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
    fill = bpy.data.objects.get("Sky_Fill")
    if fill and fill.data:
        fill.data.energy = max(0.45, sun_energy * 0.30)


def aim(cam_name, loc, target, ortho_scale=None, fov=None):
    cam = bpy.data.objects.get(cam_name)
    if not cam:
        raise RuntimeError("Camera missing: " + cam_name)
    cam.location = loc
    cam.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    if ortho_scale is not None:
        cam.data.type = 'ORTHO'
        cam.data.ortho_scale = ortho_scale
    elif fov is not None:
        cam.data.type = 'PERSP'
        cam.data.angle = math.radians(fov)
    bpy.context.scene.camera = cam


def render_to(path, rx, ry, samples):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 5
    sc.render.resolution_x = rx
    sc.render.resolution_y = ry
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = 'PNG'
    sc.render.filepath = path
    bpy.context.view_layer.update()
    t0 = time.time()
    bpy.ops.render.render(write_still=True)
    print(f"[RENDER] {os.path.basename(path)}  {time.time() - t0:.1f}s")


def shot_overview(preview=False):
    set_outer_stage(1)
    set_stele_tier(3)
    set_sky((0.50, 0.65, 0.80, 1.0), 0.74, sun_color=(1.0, 0.91, 0.78), sun_energy=3.6)
    aim("Cam_Grid_01_Overview", (154.0, -232.0, 134.0), (-4.0, 0.0, 4.0), fov=45.0)
    render_to(os.path.join(PREVIEW_DIR if preview else RENDER_DIR, "preview_overview.png" if preview else "Map2_Grid_01_Overview_Stage1.png"),
              720 if preview else 1440, 480 if preview else 860, 8 if preview else 28)


def shot_axon(preview=False):
    set_outer_stage(1)
    set_stele_tier(3)
    set_sky((0.52, 0.67, 0.81, 1.0), 0.76, sun_color=(1.0, 0.92, 0.80), sun_energy=3.6)
    aim("Cam_Grid_06_Axonometric", (64.0, -98.0, 168.0), (0.0, 0.0, 7.5), ortho_scale=198.0)
    render_to(os.path.join(PREVIEW_DIR if preview else RENDER_DIR, "preview_axon.png" if preview else "Map2_Grid_06_Axonometric_Grid.png"),
              720 if preview else 1440, 500 if preview else 980, 8 if preview else 28)


def shot_min_third(preview=False):
    set_outer_stage(1)
    set_stele_tier(2)
    set_sky((0.50, 0.65, 0.80, 1.0), 0.74, sun_color=(1.0, 0.91, 0.78), sun_energy=3.6)
    aim("Cam_Grid_02_MinThird", (44.0, -80.0, 66.0), (0.0, -19.0, 12.5), ortho_scale=112.0)
    render_to(os.path.join(PREVIEW_DIR if preview else RENDER_DIR, "preview_min_third.png" if preview else "Map2_Grid_02_MinZoom_OneThird.png"),
              720 if preview else 1440, 480 if preview else 860, 8 if preview else 28)


def shot_yunjian(preview=False):
    set_outer_stage(1)
    set_stele_tier(3)
    set_sky((0.50, 0.65, 0.80, 1.0), 0.74, sun_color=(1.0, 0.91, 0.78), sun_energy=3.6)
    aim("Cam_Grid_03_YunjianInterior", (22.6, 24.0, 23.4), (14.0, 42.0, 13.9), ortho_scale=18.6)
    render_to(os.path.join(PREVIEW_DIR if preview else RENDER_DIR, "preview_yunjian.png" if preview else "Map2_Grid_03_MaxZoom_Yunjian_Interior.png"),
              720 if preview else 1280, 480 if preview else 860, 8 if preview else 32)


def shot_yudeng(preview=False):
    set_outer_stage(1)
    set_stele_tier(3)
    set_sky((0.42, 0.60, 0.78, 1.0), 0.76, sun_color=(1.0, 0.90, 0.76), sun_energy=3.6)
    aim("Cam_Grid_04_YudengInterior", (-4.2, -89.0, 23.6), (-14.0, -70.0, 14.6), ortho_scale=19.0)
    render_to(os.path.join(PREVIEW_DIR if preview else RENDER_DIR, "preview_yudeng.png" if preview else "Map2_Grid_04_MaxZoom_Yudeng_Interior.png"),
              720 if preview else 1280, 480 if preview else 860, 8 if preview else 32)


def shot_dragon(preview=False):
    set_outer_stage(2)
    set_stele_tier(3)
    set_sky((0.07, 0.09, 0.20, 1.0), 0.60, sun_color=(1.0, 0.66, 0.40), sun_energy=2.8)
    aim("Cam_Grid_05_DragonHead", (-12.0, -102.0, 50.0), (-112.0, 0.0, 12.5), fov=48.0)
    render_to(os.path.join(PREVIEW_DIR if preview else RENDER_DIR, "preview_dragon.png" if preview else "Map2_Grid_05_WestDragonHead_Stage2.png"),
              720 if preview else 1440, 480 if preview else 860, 8 if preview else 28)


def shot_stage3(preview=False):
    set_outer_stage(3)
    set_stele_tier(3)
    set_sky((0.72, 0.63, 0.50, 1.0), 0.74, sun_color=(1.0, 0.86, 0.66), sun_energy=3.7)
    aim("Cam_Grid_01_Overview", (146.0, -188.0, 132.0), (-4.0, 0.0, 9.0), fov=44.0)
    render_to(os.path.join(PREVIEW_DIR if preview else RENDER_DIR, "preview_stage3.png" if preview else "Map2_Grid_07_Stage3_DesertSnow_Overview.png"),
              720 if preview else 1440, 480 if preview else 860, 8 if preview else 28)


def shot_gridcloseup(preview=False):
    set_outer_stage(1)
    set_stele_tier(2)
    set_sky((0.50, 0.65, 0.80, 1.0), 0.74, sun_color=(1.0, 0.91, 0.78), sun_energy=3.6)
    aim("Cam_Grid_07_GridCloseup", (30.0, -75.0, 43.0), (14.0, -42.0, 12.2), ortho_scale=64.0)
    render_to(os.path.join(PREVIEW_DIR if preview else RENDER_DIR, "preview_gridcloseup.png" if preview else "Map2_Grid_08_GridCloseup_1x1.png"),
              720 if preview else 1440, 480 if preview else 860, 8 if preview else 30)


SHOTS = {
    "overview": shot_overview,
    "axon": shot_axon,
    "min_third": shot_min_third,
    "yunjian": shot_yunjian,
    "yudeng": shot_yudeng,
    "dragon": shot_dragon,
    "stage3": shot_stage3,
    "gridcloseup": shot_gridcloseup,
}


def main():
    argv = sys.argv
    args = argv[argv.index("--") + 1:] if "--" in argv else []
    preview = "--preview" in args
    names = []
    if "--shots" in args:
        names = [s.strip() for s in args[args.index("--shots") + 1].split(",") if s.strip()]
    if not names:
        names = ["overview", "axon", "min_third", "yunjian", "yudeng", "dragon", "stage3", "gridcloseup"]
    bpy.ops.wm.open_mainfile(filepath=BLEND_PATH)
    bpy.context.preferences.filepaths.save_version = 0
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.use_denoising = True
    try:
        sc.view_settings.look = 'AgX - Medium High Contrast'
    except Exception:
        pass
    sc.view_settings.exposure = 0.0
    for nm in names:
        if nm in SHOTS:
            SHOTS[nm](preview)
        else:
            print("Unknown shot:", nm)
    print("RENDER_DONE", names)


if __name__ == "__main__":
    main()
