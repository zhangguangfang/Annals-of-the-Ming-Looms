# 负岳 · 营城建筑 | 2D 等距模块

把 `Fuyue_City_2D` 整体放在 `project.godot` 旁即可独立使用。此目录只含 Sprite2D、Node2D、中文预览、透明 PNG 和导入设置，不依赖 GLB、三维模块或单例。

打开 `Sheet.tscn` 按 F6 并排看三栋，1 / 2 / 3 或单击切到单栋，0 或再单击返回。N 切换昼夜，A 切换有无人活动。

| 场景 | 表现 |
| --- | --- |
| Baifu2D.tscn | 工坊、水轮、灌渠、稻田，休息时收去工匠和提水流 |
| Yunjian2D.tscn | 正堂、书廊、紫藤和荷池，休息时保留书案与笔砚 |
| Yudeng2D.tscn | 酒楼、柜台、侧灶和码头，休息时收去人物、鱼灯和红绸 |

每栋四张静态渲染，日 / 夜 × 营业 / 休息。文件名中 `Day` 和 `Night` 对应光照，`-Quiet` 对应休息。暖窗和常设檐灯属于场景光照。切换不含逐帧动画。

```gdscript
var house = preload("res://Fuyue_City_2D/Yudeng2D.tscn").instantiate()
add_child(house)
house.position = Vector2(480, 640)
house.set_night(true)
house.set_occupied(true)
```

每张 960 × 960，2:1 等距投影，正交相机方位 45°、俯角 30°。地面中心设在左上角起算的 (480, 640)。场景已设置 `centered = false` 和 `offset = Vector2(-480, -640)`，将节点位置对准目标地块中心即可。每米按相机平面 50 像素计量。Blender +X 投影为 (35.355, 17.678)，+Y 为 (35.355, -17.678)，+Z 为 (0, -43.301)。高分辨率等距包中的 1920 × 1920 母图使用相同构图，坐标成倍。

这些素材未绑定格数、消耗、收益、交互区或历史项目的地图规则。
