# 《大明织造录》Annals of the Ming Looms（GDD v2.1 · 9×9 粮匠联动版）

- **赛事与赛道**：2026 首届锦衣黑客松「文脉新生」· AI 游戏 · 赛题二《礼乐文明》
- **引擎版本**：Godot 4.7.2（GL Compatibility，2.5D 等距 / 3D 可切换）
- **核心设计文档**：[docs/GDD_大明织造录_终版_v2.1.md](docs/GDD_大明织造录_终版_v2.1.md)

## 核心玩法亮点

- **9×9 活水青草沙盘**：中轴活水官河、双石拱桥、预置 2×2 官营织造署与宣纸山水画卷背景；白浮活水车赋能周边 2 格农、粮、丝、染建筑（【白浮活水润坊】）。
- **四维经营与粮匠硬约束**：统筹**库银、粮食、匠人、考成**。兴修**稻麦良田 + 水力磨坊**产粮，余粮充盈时四合院空席自然吸引良匠入籍；缺粮触发【灶冷釜冰】降效，断粮导致**匠人出逃**乃至**【匠户逃亡 · 罢工喧哗】**恶性事件与御史问责。
- **朱批敕令 + 民间礼俗双轨**：完成永乐、景泰、万历三幕硬性朝廷礼服敕令，并通过自主服装设计台承接正统民间礼仪定制反哺经营。
- **亲手裁的衣裳穿满城**：民单交付后，同城书生、商贾、闺秀等会陆续换上玩家设计的主色、缘色、纹样与版型；同款“追订”会自动找上门，紫草等染料随流行涨价，绸缎庄挂出同色布匹。阶段按钮可一键“近观”穿样的人。
- **官服交付仪式与五阶城市**：交付官造成衣时，礼部仪仗由城外经石桥/官道入署，织工装箱、正使宣旨，随后护送成衣出城，织造署挂上「御赐织造」匾额。城市从草创、初具规模、商贸兴盛、皇家织造一路生长到江南织造中心夜市。详见 [docs/城市风尚与交付仪式.md](docs/城市风尚与交付仪式.md)。
- **三层信息展示与地图模式**：常驻 HUD 只保留资源、纪年、敕令、生产进度与危机警示条；仓市/财政/排产/民单/匠人/时代收进默认收起的侧栏；尚衣绘坊、总账阁、衣冠图鉴、名匠列传、历史事件作为沉浸式界面。地图支持正常、生产、水利、人口、商业五种模式（`M` 键循环）。详见 [docs/信息展示层级.md](docs/信息展示层级.md)。

## 快速运行

1. 使用 Godot 4.7.2 打开 `game_project/project.godot`，按 **`F5`** 直接启动主场景 `res://scenes/Grid9x9Demo.tscn`。
2. 命令行运行自动化自检：
   ```powershell
   & 'C:\Users\ZhuanZ\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path '.\game_project' --script res://scripts/grid9x9_demo/Grid9x9Selftest.gd
   ```
   街市风尚、官服交付仪式与五阶城市专项自测：
   ```powershell
   & 'C:\Users\ZhuanZ\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path '.\game_project' --script res://scripts/grid9x9_demo/StreetSelftest.gd
   ```
   去掉 `--headless` 并设置环境变量 `MING_STREET_SHOTS` 为输出目录（如 `.\docs\street-shots`）可同时生成 15 张实景验收截图。

   信息层级与地图模式专项自测：
   ```powershell
   & 'C:\Users\ZhuanZ\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path '.\game_project' --script res://scripts/grid9x9_demo/BureauSelftest.gd
   ```
   设置环境变量 `MING_BUREAU_SHOTS` 可在窗口模式下输出 13 张界面截图。

## 目录结构

- `game_project/`：Godot 4.7.2 游戏工程（`scenes/Grid9x9Demo.tscn`、`scripts/grid9x9_demo/`、`Fuyue_City/`、`exports/`、`assets/`）
- `docs/`：GDD v2.1、明代织造考据速查手册与演示脚本
- `hackathon_records/`：黑客松留痕台账
- `scripts_tools/`：打包与导出辅助脚本
