# 负岳 · 营城建筑 | 三维模块

适用于 Godot 4.7.2 Standard 的 Compatibility 渲染器。它是一套独立美术样机，没有经济、计时、碰撞或关卡逻辑。将整个 `Fuyue_City` 复制到目标项目的 `project.godot` 旁，保留目录名，首次打开等待资源导入。无需安装插件、Autoload、字体或导出模板。

## 先看模型

在本地素材库打开 `res://Fuyue_City/Review.tscn` 按 F6。独立包可直接按 F5。中文字体按系统可用字族回退。

| 操作 | 作用 |
| --- | --- |
| 1 / 2 / 3 | 白浮水车、云笺书院、鱼灯酒楼 |
| 鼠标左拖、右拖或中键拖、滚轮 | 环绕、平移、缩放 |
| 空格、R、I | 启停镜头环绕、复位、45° 方位及 30° 俯角的 2:1 等距视角 |
| N、L | 昼夜光照、近景与城镇远景网格 |
| A、P、F | 活动状态、近景人物显隐、酒楼鱼灯和红绸显隐 |
| H | 隐藏或恢复面板 |

镜头旋转与建筑自身动画分别控制。这里的三组人物为有固定姿势的环境陈设。远景版保留识别特征和主要动件，省略小人物。室内灯光、日夜背景和预览相机均由审图场景控制，不随单体混入目标工程。

## 单独复用

直接拖入 `Baifu.tscn`、`Yunjian.tscn` 或 `Yudeng.tscn`。编辑器显示近景 GLB，运行后由每个实例设置独立材质、动件和状态。Godot 采用米制比例、+Y 朝上、+Z 朝向街面。节点原点对应地块中心的地面基准，石台底部约在其下 0.53 米。地块边界由石台给出，树冠与檐角会探出。请让调用方按需要确定占地、遮挡和碰撞。

```gdscript
var mill = preload("res://Fuyue_City/Baifu.tscn").instantiate()
mill.town_detail = true
add_child(mill)
mill.set_town_detail(false)
mill.set_illumination(0.82, true)
mill.set_inhabitants(true)
mill.set_active(true)
var rotor = mill.get_part("Wheel")
```

| 接口 | 行为 |
| --- | --- |
| `set_active(on)` | 暂停或恢复本实例的轮转、风动和灯摆。停工时关闭局部光源并隐去人物、提水流和飞沫，保留天然水面 |
| `set_illumination(value, enable_lamps)` | 设置 0 至 2 的自发光倍率与是否启用本地 OmniLight3D。默认不点亮局部灯，适合多实例 |
| `set_inhabitants(on)` | 近景人物层。休息或远景时不显示，恢复近景及活动后按上次选择显示 |
| `set_festival(on)` | 仅酒楼，控制 `Carp`、`FestivalSilks` 及对应局部照明 |
| `set_town_detail(on)` | 切换近远资产，保留时间相位与当前状态。切换后应重新调用 `get_part` 获取节点 |
| `get_part(tag)` | 获取当前网格节点，当前级别没有时返回 null |
| `speed`、`frozen` | 0 至 2 倍速和冻结当前动画姿态。冻结不改变营业或显示状态 |

| 模型 | 近景三角面 | 远景三角面 | 可查节点示例 |
| --- | ---: | ---: | --- |
| Baifu | 74,584 | 6,932 | Wheel、Irrigation、Channel、Fall、Splashes、Willow、Rice |
| Yunjian | 84,564 | 9,530 | CloudScroll、WritingDesks、KoiWater、PurpleRain |
| Yudeng | 136,502 | 8,242 | Carp、FestivalSilks、Banquet、LanternRow、Reflections |

`Art/Model` 含原始 GLB 及 Godot 解出的原图。带 `_Town` 的文件为专门制作的简化网格。GLB 含普通 PBR 材质、顶点色、环境遮蔽与必要的内嵌画面。第二组 UV 储存材质类型和发光信息，请避免重算。单独使用 GLB 可读取水轮 12 秒一周、鱼灯 8 秒三摆动画。水流与风的细微形变由 Godot 着色器实现。

完整美术著作登记见随包的 ASSET_LICENSES.md。
