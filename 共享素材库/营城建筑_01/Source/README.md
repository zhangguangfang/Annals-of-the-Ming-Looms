# 制作与复测入口

母版可直接打开。只有重建模型或补充同构图的变体时才需要运行以下脚本。在解压后的本地副本中操作，输出沿用同名文件。用独立的 Blender 后台进程执行，构造脚本会创建空场景。

## 从资产到画面

| 目标 | 入口与依赖 |
| --- | --- |
| 几何、材质、庭院 | kit.py、carpentry.py、garden.py、weather.py、staffage.py |
| 三栋建筑 | baifu.py、yunjian.py、yudeng.py、lantern.py，分别以 A、B、C 标识三栋 |
| 远景和实时导出 | town.py 与 realtime.py。GLB 的第二组 UV 存材质与发光控制值 |
| 棚景、资产分类和渲染 | studio.py、paper.py、catalog.py、plates.py |
| 纹理 | Maps 已齐全。需要重算程序纹理时用安装了 NumPy 和 SciPy 的 Python 运行 fields.py。画卷单独保留 |
| 复测 | audit.py 需要 NumPy 和 Pillow。readback.py 用 Blender 执行。三个 .gd 运行检查用 Godot 执行 |

## 本地命令

以下 PowerShell 命令在完整包根目录执行。BLENDER_BIN 和 GODOT_BIN 分别指向本机 Blender 5.3.1 与 Godot 4.7.2 控制台程序。常用参数示范以白浮水车为例，书院改用 B 和 Yunjian，酒楼改用 C 和 Yudeng。

```powershell
& $env:BLENDER_BIN --background --factory-startup --python-exit-code 2 -P Source/build.py -- id=A save catalog inspect cycle px=2400 spp=64
& $env:BLENDER_BIN --background --factory-startup --python-exit-code 2 -P Source/build.py -- id=A game inspect cycle
& $env:BLENDER_BIN --background --factory-startup --python-exit-code 2 -P Source/build.py -- id=A game low inspect cycle
& $env:BLENDER_BIN --background --factory-startup --python-exit-code 2 -P Source/plates.py -- name=Baifu main
& $env:BLENDER_BIN --background --factory-startup --python-exit-code 2 -P Source/plates.py -- name=Baifu macro
& $env:BLENDER_BIN --background --factory-startup --python-exit-code 2 -P Source/plates.py -- name=Baifu iso
& $env:BLENDER_BIN --background --factory-startup --python-exit-code 2 -P Source/plates.py -- name=Baifu twilight sprites
```

首次重建资产分类时保留 Plates/Previews，或先使用 build.py 的 icons 参数单独渲染缩略图。母版读取已内嵌的材质。更换 Maps 中的图片后应重新制作母版并核对导出图。

## 验证

```powershell
& $env:BLENDER_BIN --background --factory-startup --python-exit-code 2 -P Source/readback.py -- master
python Source/audit.py
& $env:GODOT_BIN --headless --path Godot --import
$dest = (New-Item -ItemType Directory -Force -Path Tests/LocalCheck).FullName
& $env:GODOT_BIN --path Godot --rendering-method gl_compatibility --script "$PWD/Source/exercise.gd" -- $dest
& $env:GODOT_BIN --path Godot --rendering-method gl_compatibility --script "$PWD/Source/check_sprites.gd" -- $dest
& $env:GODOT_BIN --headless --path Godot --script "$PWD/Source/animation.gd"
```

audit.py 会读取本批 Tests 文件夹内的构件报告并重新核对实物文件。修改几何结构后，用带 inspect 和 cycle 的上述构造命令重做相应报告。运行样机不依赖 Tests 或 Source。
