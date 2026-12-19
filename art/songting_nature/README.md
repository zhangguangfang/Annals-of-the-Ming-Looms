# 松汀山石与林木

按 R1 一格宽度 1.0 制作。模型位于 `res://assets/songting/nature/`，将独立 GLB 拖入 Godot 场景即可。原点在地表，根部或石底略埋入地面。保留原材质和顶点色，树冠为封闭的四边面网格团块。GLB 导出时会按渲染格式三角化。

| 图鉴位置 | 文件 | 宽 × 高（格） | 建议位置 |
|---|---|---|---|
| 上一 | tree_pine.glb | 0.91 × 0.76 | 庭外、坡岸，横枝朝空地 |
| 上二 | tree_camphor.glb | 0.61 × 0.68 | 民居后院、林带 |
| 上三 | tree_ginkgo.glb | 0.52 × 0.83 | 桥头、书院旁 |
| 上四 | tree_maple.glb | 0.60 × 0.55 | 墙角、绿树间 |
| 下一 | rock_peak.glb | 0.66 × 0.55 | 庭园主石 |
| 下二 | rock_moss.glb | 0.65 × 0.28 | 路边、树下 |
| 下三 | rock_ridge.glb | 0.68 × 0.44 | 地图边缘、坡脚 |
| 下四 | rock_shore.glb | 0.64 × 0.19 | 水岸、浅滩 |

在 Blender 5.3 打开 Songting_Nature.blend 可编辑每组模型。进入编辑模式，鼠标悬停于枝叶团后按 L 可选中单团。catalog.png 为全套图鉴，village.png 为与 R1 原有建筑的 Blender 合景。合景建筑未打包进母版。

运行 Blender 的后台命令 `blender -b --factory-startup -P build.py` 会重新生成并覆盖母版、同名 GLB 和两张预览，手工修改请另存副本。
