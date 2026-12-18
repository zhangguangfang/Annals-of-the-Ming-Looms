# 《大明织造录》v1.1 Demo 临时运行说明

工程位置：`D:\黑客松新游戏开发`

本 Demo 使用独立场景入口 `scenes/MingZhizaoDemo.tscn`，保留该仓库原有 `project.godot`、`scripts/MainApp.gd` 和默认主场景。

使用 Godot 4.7.2 打开 D 盘工程后运行 `scenes/MingZhizaoDemo.tscn`。命令行也可直接指定该场景：

```powershell
& 'C:\Users\ZhuanZ\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --path 'D:\黑客松新游戏开发' 'res://scenes/MingZhizaoDemo.tscn'
```

地图自检参数为 `-- --grid-selftest`。建造操作为左键落建、右键拆除、滚轮缩放、中键拖动、R 旋转，暂停与 1×/2× 调速在左侧控制区。`Ctrl+Shift+1/2/3` 可演示跳幕。

此为可运行的第一版经营切片。订单样本结构已随 v1.1 资料保留在 `docs/`，完整练习单教学、逐单 options/checks 数据驱动等内容仍待后续接入。
