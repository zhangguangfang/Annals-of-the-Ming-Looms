# Godot 本地素材库 · 《负岳》第三版 (Assets)

本目录为本机通用 Godot 4.7.2（Compatibility 渲染器）素材库，已注册到 Godot 项目管理器中。既可以直接在 Godot 编辑器里打开本工程预览与试听，也可以按模块直接复制文件夹到任意新项目中调用。

## 一、目录索引

| 目录 | 内容说明 | 快速复用方式 |
| --- | --- | --- |
| `Fuyue/` | **完整自包含即用场景包**（合装赑屃 + 十三境 + `Bixi.tscn` 控制接口 + `Preview.tscn` 环绕预览 + `Summits.json`） | 将整个 `Fuyue/` 文件夹复制到新项目的 `project.godot` 旁，拖入 `Bixi.tscn` 即可，详细接口见 `Fuyue/Guide.md` |
| `Fuyue_EmptyShell/` | **空甲版赑屃独立包**（`Bixi-Animated.glb` + `BixiEmpty.tscn` + `PreviewEmpty.tscn`） | 需要自行设计背上新建筑与地图时直接复制使用 |
| `Fuyue_Environment/` | **天寿山河与十三境独立网格**（`Valley.glb`、`Summits.glb`、`Bixi_Realtime.glb`、`Mineral.res` 三维石纹、`Summits.json`、`Preview_Environment.tscn`） | 可按需拷贝单一 GLB 或石纹资源，打开 `Preview_Environment.tscn` 按 `F6` 预览 |
| `Fuyue_Shaders/` | **9 套原创 `.gdshader` 着色器**（`amber` 琥珀眼、`cascade` 瀑布云雾、`crag` 崖岩、`crane` 飞鹤、`heaven` 天空云海、`jade` 青石古玉、`paper` 宣纸水墨、`spark` 灯火星火、`summits` 十三境地貌） | 直接复制 `.gdshader` 到目标项目并绑定到 `ShaderMaterial` |
| `Fuyue_Audio/` | **6 条原创 Ogg 音轨**（`Cloudrise.ogg` 开场配乐、`Valley.ogg` 山谷风声循环、`Answer` / `Raise` / `Settle` / `Unfold` 互动音效） | 直接复制到目标项目配给 `AudioStreamPlayer` |
| `Fuyue_Icons/` | **7 个原创 SVG 矢量图标与剪影**（`Fuyue.svg` 题字、`Sigil.svg` 印章、`lantern.svg`、`traveler.svg`、`cape.svg`、`sleeve.svg`、`boot.svg`） | 直接用于 UI、项目图标或 2D 叠加剪影 |
| `Previews/` | 精选高清参考静帧与十三境美术图鉴 | 查阅参考构图、色彩与尺度 |
| `Packages/` | 原始可分发归档 `Fuyue-03-Godot-Ready.zip`（含 `.gdignore`，不参与导入扫描） | 方便发给队友或跨机复用 |

## 二、在 Godot 编辑器内快速预览

打开本项目后：
- 按 **`F5`**：运行默认展示 `Fuyue/Preview.tscn`（合装赑屃 + 十三境）
  - `空格`：启停镜头环绕
  - `1` / `2` / `3`：播放苏醒 (`Wake`) / 呼吸待机 (`Idle`) / 十三甲轮动 (`Thirteen`)
  - `G`：升降中央 07 负岳碑，`R`：放平全部甲片，`T`：显隐十三境山景
- 打开 `Fuyue_EmptyShell/PreviewEmpty.tscn` 按 **`F6`**：预览空甲本体（`1` 苏醒、`2` 待机、`空格` 停转）
- 打开 `Fuyue_Environment/Preview_Environment.tscn` 按 **`F6`**：预览环境网格（`1` 天寿山河、`2` 十三境、`3` 同屏、`空格` 停转）

## 三、版权与来源

本素材库中《负岳》模型、纹理、着色器、脚本、矢量图与音频均由《负岳》项目以 AI 辅助方式原创制作，详见 `ASSET_LICENSES.md`。


## 负岳 · 营城建筑 01

本次新增的模块各自独立，保留原素材库默认启动项。

- [三维建筑](Fuyue_City/Guide.md) 打开 `Fuyue_City/Review.tscn` 按 F6，1 / 2 / 3 切换白浮水车、云笺书院、鱼灯酒楼。左键环绕，滚轮缩放，N 昼夜，L 近远景，A 营业，P 人物，F 灯会。
- [2D 等距建筑](Fuyue_City_2D/Guide.md) 打开 `Fuyue_City_2D/Sheet.tscn` 按 F6，使用 N 或 A 查看 12 张透明素材。可以只复制 Fuyue_City_2D。
