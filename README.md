# 《大明织造录》Annals of the Ming Looms（GDD v2.1 · 9×9 粮匠联动版）

- **赛事与赛道**：2026 首届锦衣黑客松「文脉新生」· AI 游戏 · 赛题二《礼乐文明》
- **引擎版本**：Godot 4.7.2（GL Compatibility，2.5D 等距 / 3D 可切换）
- **核心设计文档**：[docs/GDD_大明织造录_终版_v2.1.md](docs/GDD_大明织造录_终版_v2.1.md)

## 核心玩法亮点

- **9×9 活水青草沙盘**：中轴活水官河、双石拱桥、预置 2×2 官营织造署与宣纸山水画卷背景；白浮活水车赋能周边 2 格农、粮、丝、染建筑（【白浮活水润坊】）。
- **四维经营与粮匠硬约束**：统筹**库银、粮食、匠人、考成**。兴修**稻麦良田 + 水力磨坊**产粮，余粮充盈时四合院空席自然吸引良匠入籍；缺粮触发【灶冷釜冰】降效，断粮导致**匠人出逃**乃至**【匠户逃亡 · 罢工喧哗】**恶性事件与御史问责。
- **朱批敕令 + 民间礼俗双轨**：完成永乐、景泰、万历三幕硬性朝廷礼服敕令，并通过自主服装设计台承接正统民间礼仪定制反哺经营。

## 快速运行

1. 使用 Godot 4.7.2 打开 `game_project/project.godot`，按 **`F5`** 直接启动主场景 `res://scenes/Grid9x9Demo.tscn`。
2. 命令行运行自动化自检：
   ```powershell
   & 'C:\Users\ZhuanZ\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path '.\game_project' --script res://scripts/grid9x9_demo/Grid9x9Selftest.gd
   ```

## 目录结构

- `game_project/`：Godot 4.7.2 游戏工程（`scenes/Grid9x9Demo.tscn`、`scripts/grid9x9_demo/`、`Fuyue_City/`、`exports/`、`assets/`）
- `docs/`：GDD v2.1、明代织造考据速查手册与演示脚本
- `hackathon_records/`：黑客松留痕台账
- `scripts_tools/`：打包与导出辅助脚本
