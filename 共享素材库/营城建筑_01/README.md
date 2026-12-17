# 《负岳》营城建筑 01

[打开离线画廊](index.html)　[图文交接册](营城建筑交接册.pdf)　[验证记录](QA.md)　[素材登记](ASSET_LICENSES.md)

三栋可编辑建筑各有一套近景模型、一套远景模型和四张等距状态图。先用画廊对照实模、局部与概念稿。要直接用到等距地图，取 2D 模块即可。

| 建筑 | 可编辑母版 | 识别特征与活动表现 | 主图 |
| --- | --- | --- | --- |
| 白浮水车 | [Baifu.blend](Studio/Baifu.blend) | 竹筒水轮、灌渠与稻田。水轮 12 秒一周 | [2400 px](Plates/Baifu.png) |
| 云笺书院 | [Yunjian.blend](Studio/Yunjian.blend) | 临池讲堂、书廊和丝绢画卷。建筑主体静止 | [2400 px](Plates/Yunjian.png) |
| 鱼灯酒楼 | [Yudeng.blend](Studio/Yudeng.blend) | 红绸、鱼灯、临河侧灶与酒柜。锦鲤花灯 8 秒三摆 | [2400 px](Plates/Yudeng.png) |

## 取用 Blender 资产

可直接用 Blender 5.3.1 打开母版，F12 渲染当前布光。也可以把 `Studio` 作为独立资产库，进入「负岳 / 营城建筑」追加集合。三栋建筑的七张贴图分别内嵌。资产集合不含摄影棚、灯光或相机。保留整套布光时请在本地另存母版。母版以米为单位，+Z 向上，−Y 朝街面。人物是能单独隐藏的固定姿势陈设。

| 构件分组 | 可单独拖入的 12 项 |
| --- | --- |
| 白浮 | 筒车、赑屃吐水口、束竹长案、临水柳 |
| 云笺 | 天寿山色、经籍书架、阅书案、迎客松 |
| 鱼灯 | 锦鲤花灯、葫芦酒幌、笼屉明档、柜台与酒坛 |

## 使用 Godot 4.7.2

独立版在本地导入 [Godot/project.godot](Godot/project.godot)，按 F5。共享素材库保留原来的启动场景，先把其中的 Godot_Assets 复制到本地，再打开对应场景按 F6。在同步目录外运行编辑器可以避免把导入缓存传回云盘。

- [三维模块](Godot/Fuyue_City/Guide.md) 的入口是 `Fuyue_City/Review.tscn`。1、2、3 换楼，鼠标左拖环绕，滚轮缩放。N 切昼夜，L 切近远景，A 切活动，F 切灯会，P 切人物，I 切等距。
- [二维模块](Godot/Fuyue_City_2D/Guide.md) 的入口是 `Fuyue_City_2D/Sheet.tscn`。N 和 A 分别切换光照与营业状态。0 并排，1、2、3 查看单栋。可只复制此模块。
- 每个模块都应放在目标项目的 project.godot 旁，保持文件夹名及 .uid、.import。纯模型位于 `Godot/Fuyue_City/Art/Model`，文件名含 `_Town` 的是城镇远景。水流与微风使用 Godot 着色器，独立 GLB 保留水轮与鱼灯轨道。

## 原画与建模资料

- [等距母图索引](Plates/Isometric/anchors.json) 逐张记录 1920 像素母图和 960 像素游戏图的对应关系。统一 2:1 等距，方位 45°，俯角 30°。两套图从左上角起算的地面中心分别为 (960, 1280)、(480, 640)。
- `Plates/Details` 存六张局部图，`Plates/Previews` 存十五张资产缩略图。[第一轮概念稿](Reference/index.html) 仅供回看方向。各建筑在建模时按部件拆分和活动空间重新安排了比例与陈设。
- `Maps` 存原始贴图。[制作说明](Source/README.md) 列出建模、渲染与验证入口。一般取用无需安装这些制作工具。

本批仅交付美术资产与预览，未改动主游戏的设置、关卡、经济或占地规则。
