# -*- coding: utf-8 -*-
"""把 preview/_template_v4.html 与 assets/world_map 下的 PNG 内联成单文件交互预览 preview/world_map_v4.html"""
import os, base64

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PREVIEW = os.path.join(ROOT, "preview")
ASSETS = os.path.join(ROOT, "assets", "world_map")
NAMES = ["world_map_bg.png", "world_map_bg_full.png", "fog_zone1.png", "fog_zone2.png", "fog_zone3.png",
         "stage_1_grassland.png", "stage_2_highsky.png", "stage_3_desertsnow.png", "stage_4_freeplay.png",
         "bixi_2d_idle.png", "bixi_2d_jump.png", "ink_ripple.png", "cloud_step.png"]

tpl = open(os.path.join(PREVIEW, "_template_v4.html"), encoding="utf-8").read()
items = []
for n in NAMES:
    b64 = base64.b64encode(open(os.path.join(ASSETS, n), "rb").read()).decode("ascii")
    items.append('"%s":"data:image/png;base64,%s"' % (n, b64))
out = tpl.replace("/*__B64__*/{}", "{" + ",".join(items) + "}")
dst = os.path.join(PREVIEW, "world_map_v4.html")
open(dst, "w", encoding="utf-8").write(out)
print("written", dst, round(len(out) / 1e6, 2), "MB")
