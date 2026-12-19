# 《大明织造录》Annals of the Ming Looms（GDD v2.1 · 9×9 粮匠联动版）

- **赛事与赛道**：2026 首届锦衣黑客松「文脉新生」· AI 游戏 · 赛题二《礼乐文明》
- **引擎版本**：Godot 4.7.2（Vulkan Forward+，2.5D 等距 / 3D 可切换，1440×810）
- **核心设计文档**：[docs/GDD_大明织造录_终版_v2.1.md](docs/GDD_大明织造录_终版_v2.1.md)

## r1版本

安装 Git LFS 后检出 `r1版本`，运行 `git lfs pull`，在 Godot 4.7.2 中导入 [game_project/project.godot](game_project/project.godot)，按 F5 运行。音频已随项目提供，无需安装 Python。

稻麦良田、麦田、苎麻田、桑园及石板路可立即使用。其余建筑、河道、桥梁、码头和提花坊改建均需一个游戏年。常速下永乐、弘治、万历分别为 22.5、20、42 秒。序章把一年压缩到 2.5 秒演示。施工期间点击建筑可查进度，竣工后才启用功能。桥梁和码头须等河道竣工再建。

## 核心玩法亮点

- **9×9 活水青草沙盘**：中轴活水官河、双石拱桥、预置 2×2 官营织造署与宣纸山水画卷背景；白浮活水车赋能周边 2 格农、粮、丝、染建筑（【白浮活水润坊】）。
- **四维经营与粮匠硬约束**：统筹**库银、粮食、匠人、考成**。兴修**稻麦良田 + 水力磨坊**产粮，余粮充盈时四合院空席自然吸引良匠入籍；缺粮触发【灶冷釜冰】降效，断粮导致**匠人出逃**乃至**【匠户逃亡 · 罢工喧哗】**恶性事件与御史问责。
- **朱批敕令 + 民间礼俗双轨**：横跨**永乐盛世（1409–1424）、弘治中兴（1488–1505）、万历繁华**三幕朝廷礼服敕令（按样排产、五维物料核算、批量交付），并通过自主服装设计台承接正统民间礼仪定制反哺经营。
- **经营总览与排产预测**：左侧「经营总览」大面板覆盖**本季收支、排产调度、工坊与行情、交付账簿**四页；实时核算未来 12 季余粮、同坊排队含交期预测、置顶抢占与撤单 80% 退料试算。
- **《大明衣冠图鉴》与《名匠列传》**：统一采用宣纸 / 黛青 / 泥金 / 朱印视觉规范，接入侧栏与「典藏」页签。交付成衣自动收入图鉴（支持分类筛选、自定义改名与跨局持久化）；四位固定开局名匠支持**培养升阶、授予匠首（绣坊/织造/染坊/商行）、择徒传艺与换幕继任**。
- **三朝音景**：永乐《朝阙鸣钟》、弘治《溪桥晚渡》、万历《灯市织金》换朝时渐变，夜间叠入溪流虫鸣。按 `F8` 切换静音。详见[配乐制作](scripts_tools/ERA_MUSIC.md)和[交互拟音](scripts_tools/FOLEY.md)。
- **亲手裁的衣裳穿满城与五阶城市**：民单交付后居民换穿玩家设计，触发同款追订与紫草涨价；官服交付触发礼部仪仗入城、装箱、宣旨、过桥与挂匾；城市演进五阶并自带昼夜光影。详见 [docs/城市风尚与交付仪式.md](docs/城市风尚与交付仪式.md)。
- **三层信息展示与五类地图模式**：常驻 HUD 精简清晰，六页签侧栏默认收起，支持正常 / 生产 / 水利 / 人口 / 商业五类地图模式（`M` 键循环）。详见 [docs/信息展示层级.md](docs/信息展示层级.md)。
- **全程序章教学（HUD 常驻可见）**：后半段覆盖**经营总览、排产预测、置顶与撤单试算**，教学期间保留顶部资源条与敕令条供对照，可随时跳过。

## 操作说明与快捷键

| 按键 / 操作 | 功能 |
| :--- | :--- |
| `W A S D` / 方向键 | 移动沙盘镜头 |
| 鼠标滚轮 | 缩放镜头 |
| `Q` / `E` 或 `Shift` + 中键拖动 | 旋转 / 环视沙盘 |
| `V` / `P` | 切换正北俯视 / 等距视角 |
| `R` | 旋转待建建筑朝向 |
| 鼠标左键 | 建造建筑 / 点击居民查看身份与名匠徽记 |
| 鼠标右键 | 拆除建筑 |
| `I` | 打开 / 关闭总账阁（库房全览） |
| `M` | 循环切换地图模式（正常 / 生产 / 水利 / 人口 / 商业） |
| `F` | 镜头聚焦当前目标 |
| `Space` | 暂停 / 继续游戏计时 |
| `F8` | 昼夜音景与音效静音 / 开启 |
| `Esc` | 关闭当前弹窗 / 经营总览 / 典藏卷宗并恢复计时 |
| `1` / `2` / `3` | 演示跳幕（永乐 / 弘治 / 万历，非序章期间） |

## 快速运行与自动化自测

1. 使用 Godot 4.7.2 打开 `game_project/project.godot`，按 **`F5`** 直接启动主场景 `res://scenes/Grid9x9Demo.tscn`。
2. 命令行运行自动化自测（将 `$god` 替换为本机 `Godot_v4.7.2-stable_win64_console.exe` 路径）：
   ```powershell
   $god = 'C:\Users\ZhuanZ\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
   foreach ($s in @('Grid9x9Selftest','BatchSelftest','StreetSelftest','EconomySelftest','EmbroiderySelftest','BureauSelftest','PrologueSelftest','ContentSelftest')) {
     & $god --headless --path '.\game_project' --script "res://scripts/grid9x9_demo/$s.gd"
   }
   ```
   - `Grid9x9Selftest`：主玩法与粮匠闭环回归（307 项）
   - `BureauSelftest`：三层信息展示、五类地图模式、图鉴与名匠集成（60 项）
   - `PrologueSelftest`：全程序章与经营总览教学（36 项）
   - `ContentSelftest`：图鉴持久化与名匠培养/授职/师徒/换幕继任数据层（29 项）
   - `BatchSelftest`（28 项）/ `EconomySelftest`（26 项）/ `StreetSelftest`（16 项）/ `EmbroiderySelftest`（1 项）
3. 截图参数：窗口模式下设置环境变量 `MING_STREET_SHOTS` 可输出街市实景截图；设置 `MING_BUREAU_SHOTS` 可输出界面与典藏截图。

## 实机验收截图与性能概览

- **经营总览与序章后半段**：`docs/garment-ui/prologue_econ_step.png`、`docs/garment-ui/econ_01_overview.png` ~ `econ_05_ledger.png`
- **典藏新版（图鉴 / 名匠 / 历史事件）**：`docs/garment-ui/ui_09_archive_costume.png` ~ `ui_11_archive_history.png`
- **街市与仪式实景**：`docs/street-shots/`（15 张）
- **性能实测摘要**（RTX 2060 · Vulkan 1.4.351 Forward+ · 1440×810）：
  - 冷启动到第 2 帧约 **2.12 s**（其中 `scene.load` 1.47 s，主因 `Grid9x9Demo.gd` 预加载 29 个建筑 GLB）
  - 稳态帧率：常态 **90.4 FPS**（avg 11.06 ms），夜景交互后 **120.6 FPS**（avg 8.29 ms）
  - 地图模式切换 15.8–21.2 ms（2 帧）；经营总览 17.3 ms；典藏卷宗 24.4 ms；尚衣绘坊首开 108.9 ms；库房总账首开 68.7 ms
  - 完整资源包体检与优化建议见 [hackathon_records/01_工程进度与版本快照日志.md](hackathon_records/01_工程进度与版本快照日志.md)

## 目录结构

- `game_project/`：Godot 4.7.2 游戏工程（`scenes/Grid9x9Demo.tscn`、`scripts/grid9x9_demo/`、`Fuyue_City/`、`assets/` 含 `audio/`、`costumes/`、`fonts/`、`songting/`）
- `docs/`：GDD v2.1、考据速查手册、信息展示层级、城市风尚与交付仪式、演示脚本与实机验收截图
- `hackathon_records/`：黑客松留痕台账与性能/自测验收记录
- `scripts_tools/`：打包与导出辅助脚本
