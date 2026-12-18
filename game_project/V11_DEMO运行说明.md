# 《大明织造录 v1.1》试玩入口

打开 `D:\MingZhizao_Hackathon\game_project\project.godot`，在 Godot 中按 F5 即可启动 Demo。命令行启动方式如下。

```powershell
& 'C:\Users\ZhuanZ\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --path 'D:\MingZhizao_Hackathon\game_project' --scene res://scenes/MingZhizaoDemo.tscn
```

验收自测命令如下。

```powershell
& 'C:\Users\ZhuanZ\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path 'D:\MingZhizao_Hackathon\game_project' --script res://scripts/v11_demo/V11AcceptanceSelftest.gd
```

项目默认启动场景当前指向 `MingZhizaoDemo.tscn`，原 `scenes/Main.tscn` 和 `scripts/ui/Main.gd` 仍保留。原规则文件 `data/ming_rules_reference.json` 保留，Demo 使用并列文件 `data/ming_rules_reference_v11.json`。