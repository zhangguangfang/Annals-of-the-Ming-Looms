# 负岳 · 赑屃与十三境

给 Godot 4.7.2 Stable Standard 的独立场景。请把压缩包里的 **Fuyue 整个目录** 放在新项目的 `project.godot` 旁边。等待引擎导入内嵌纹理和模型，首次打开会生成图像与导入缓存。

如果你拿到的是完整模型工程包，先把 `Studio/DropIn` 复制到项目根目录并命名为 `Fuyue`，再把 `Studio/Bixi-Atlas.glb` 与 `Studio/Summits.json` 放进去。两种接入方式选一种即可。目录内保留 `Bixi-Atlas.glb.import`，其中已关闭动画关键帧精简，避免苏醒动作出现额外偏差。

## 先看一圈

在 Godot 中打开 `Fuyue/Preview.tscn`，按 F6。这里有单独的相机和三点布光。空格停转或恢复环绕，`1` 苏醒，`2` 待机，`3` 轮流抬升，`G` 升降中央碑，`R` 放平全部，`T` 显隐山景。停转只影响相机。

## 接入自己的地图

把 **Bixi.tscn** 拖进 3D 场景，给自己的场景配置光源和相机。把移动和整体缩放放在外层 Bixi 上，避免与内部根运动冲突。沿局部 −X 方向是龙首。全长约 106 单位，甲片行程上限 1.17 单位。优先使用匀比缩放。独立模型不带峡谷、动态云雾、灯笼互动、背景乐或 HUD。

```gdscript
# 挂在拥有 Bixi 子节点的场景上。子节点先完成初始化。
extends Node3D

func _ready() -> void:
    $Bixi.awakened.connect(_after_wake)
    $Bixi.play_wake()

func _after_wake() -> void:
    $Bixi.set_lift(7, 1.0, 1.1)
    $Bixi.set_lift(11, 0.55, 0.9)
```

| 接口 | 用法 |
| --- | --- |
| `opening` | 检查器里选择 Idle 待机、Wake 苏醒或 Thirteen 十三甲轮动 |
| `landscapes_visible` | 只控制十三处预制地貌。关闭后可挂自己的建筑 |
| `playback_speed` | 动作播放速度，0 至 3。甲片手动升降使用单独的秒数 |
| `play_wake()` | 从头播放 50 秒苏醒，结束时过渡到待机并发出 `awakened` |
| `play_idle()` | 回到呼吸待机，保留当前各片高度 |
| `play_thirteen()` | 结束手动升降，重新播放 12 秒的整套轮动 |
| `set_lift(id, fraction, seconds)` | 甲片编号 1 至 13。比例限制在 0 至 1，时间默认 0.76 秒，传 0 立即生效。正在轮动时切回待机，同一片可在行程中改向。返回是否受理 |
| `get_lift(id)`、`level_all(seconds)` | 读当前升高比例，或让所有甲片回到基准面 |
| `get_anchor(id)` | 返回甲片 Node3D。在这里挂子物体会随动。原点是模型枢轴，须按甲面实际高度调整子物体的局部 Y |
| `get_site(id)` | 返回山景节点。要替换一处时可以隐藏该节点并挂自己的布景 |

依次为 01 烽火岭、02 叠翠、03 雄关、04 晨钟、05 古柏、06 书院、07 负岳碑、08 飞檐、09 驿道、10 清泉、11 引渠、12 稻浪、13 灯市。附带的 `Summits.json` 使用同样编号。`position` 是甲片在本体空间的初始坐标，`height` 是预制山景最高处的局部高度。轮廓仅供布景参考。

每个实例使用自己的动画副本。脚本仅从待机和苏醒副本移除导入器补入的甲片位置轨，不改变原 GLB。运行时请通过上述方法控制动作，避免外部 AnimationPlayer 和升降补间同时写同一处位置。

该场景不写入全局配置，不需要 Autoload 或额外插件。模型、纹理和脚本由《负岳》项目以 AI 辅助方式原创制作。此包未包含引擎二进制。