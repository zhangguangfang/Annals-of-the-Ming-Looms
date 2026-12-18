# 《大明织造录 v1.1》Demo 运行说明

## 工程位置

暂存交付目录为 `D:\黑客松新游戏开发`。Godot 工程入口是该目录下的 `project.godot`。

## 启动 Demo

Demo 场景为 `res://scenes/MingZhizaoDemo.tscn`。在 Godot 编辑器中打开该场景并按 `F6` 运行。

也可以在命令行运行。请将 Godot 可执行文件路径替换为本机安装位置。

```powershell
& 'C:\Users\ZhuanZ\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --path 'D:\黑客松新游戏开发' --scene res://scenes/MingZhizaoDemo.tscn
```

项目默认主场景保持原样，因此需要明确指定 Demo 场景。

## 运行验收自测

```powershell
& 'C:\Users\ZhuanZ\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path 'D:\黑客松新游戏开发' --script res://scripts/v11_demo/V11AcceptanceSelftest.gd
```

本次 D 盘副本自测结果为 **86 passed、0 failed、0 skipped**。场景使用 headless 模式启动并运行 5 秒，退出码为 0，未报告启动错误。

## 样本规则备注

- 官单补子目前按文补或武补类别核验。样本中的具体补子 ID 仍标记为待史实校核。
- 民单样本的 `flags.counts_toward_prestige=false` 与 `pricing.prestige_rule` 的品质达标加 3 声望规则不一致。Demo 依施工规格和定价规则，在品质达到 75 时加 3 声望。
