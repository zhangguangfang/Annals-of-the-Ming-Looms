# 《大明织造录》（Annals of the Ming Looms）— 2026 锦衣黑客松「文脉新生」主工程

- **参赛赛道**：AI 游戏（赛题二：礼乐文明 · 明代衣冠礼制与官营织造）
- **核心定位**：明代官营织造局管理者视角 · 9×9 等距城建调度 × 丝染织造全工序 × 明代衣冠规范设计 × 历史事件决议
- **GitHub 仓库**：`https://github.com/zhangguangfang/Annals-of-the-Ming-Looms`（私有仓库，已配置 Git LFS，支持 GitHub Desktop 一键同步）
- **引擎版本**：Godot 4.7.2 Standard（内置开源中文字体 `NotoSansSC-VF.ttf`）
- **核心设计文档**：[docs/GDD_大明织造录_终版_v2.1.md](docs/GDD_大明织造录_终版_v2.1.md)
- **关键赛程节点**：
  - `12.18 11:00`：开赛创作与留痕启动
  - `12.19 10:00`：永乐宴会厅工位**中期核验**（工程 + AI 记录 + 进度截图）
  - `12.19 23:00`：**作品最终提交截止**（建议 21:00 封板打包 + 录完试玩视频）
  - `12.20 10:30`：明十三陵游客中心**现场演示**（5 分钟边玩边讲 + 2 分钟问答）

> 本 README 合并了两条开发历史：v1.1 统一工程（跨分支收口的服饰/音频/3D 母版与全流程留痕）与 GDD v2.1「9×9 粮匠联动版」（松汀沙盘、道路河网与两款桥梁）。两个可玩 Demo 均已保留在 `game_project/scenes/` 下，默认主场景为 v2.1 的 `Grid9x9Demo.tscn`。

---

## 一、合作者一键同步与打开指南（GitHub Desktop + Godot）

### 1. 首次克隆 / 已有本地仓库同步
本仓库使用 **Git LFS** 托管 `.glb`、`.blend`、`.ogg`、`.ttf` 等大型资产（GitHub Desktop 内置支持 Git LFS）：

1. **首次拉取（未克隆过本仓库）**：
   - 打开 **GitHub Desktop** → `File` → `Clone Repository...` → 在 GitHub.com 列表中选择 **`zhangguangfang/Annals-of-the-Ming-Looms`**，克隆到本地（建议纯英文路径，如 `D:\MingZhizao_Hackathon`）。
   - 如果使用命令行：`git lfs install` 后执行 `git clone https://github.com/zhangguangfang/Annals-of-the-Ming-Looms.git`。
2. **已有旧版仓库的合作者**：
   - 在 **GitHub Desktop** 中切换到 `main` 分支，点击顶部 **`Fetch origin`** → **`Pull origin`** 即可平滑同步至整合后的统一目录结构（原《负岳》旧根目录历史已完整归档保存在 `archive/legacy-fuyue-v11` 分支，随时可回溯）。

### 2. 用 Godot 4.7.2 打开并运行
1. 打开 **Godot 4.7.2** 项目管理器，点击 **导入 (Import)**。
2. 选择仓库内的 **`game_project/project.godot`**。
3. 打开工程后直接按 **`F5`** 即可启动默认主场景 `res://scenes/Grid9x9Demo.tscn`（GDD v2.1 松汀沙盘 9×9 玩法）。
4. 另一条 v1.1 完整流程 Demo 仍保留在 `res://scenes/MingZhizaoDemo.tscn`，可在 Godot 中手动打开运行。
5. 命令行验收自测（按 demo 选择脚本）：
   ```powershell
   # v2.1 松汀沙盘 9x9 自检
   & "Godot_v4.7.2-stable_win64_console.exe" --headless --path ".\game_project" --script res://scripts/grid9x9_demo/Grid9x9Selftest.gd
   # v1.1 全流程自检
   & "Godot_v4.7.2-stable_win64_console.exe" --headless --path ".\game_project" --script res://scripts/v11_demo/V11AcceptanceSelftest.gd
   ```

---

## 二、核心玩法亮点（GDD v2.1 · 9×9 粮匠联动版）

- **9×9 松汀沙盘**：复用旧 demo 的地形和光照。开局仅预置 2×2 官营织造署。河道可灌溉邻近的田地，并为磨坊和丝染作坊提供活水。
- **四维经营与粮匠硬约束**：统筹**库银、粮食、匠人、考成**。兴修**稻麦良田 + 水力磨坊**产粮，余粮充盈时四合院空席自然吸引良匠入籍；缺粮触发【灶冷釜冰】降效，断粮导致**匠人出逃**乃至**【匠户逃亡 · 罢工喧哗】**恶性事件与御史问责。
- **朱批敕令 + 民间礼俗双轨**：完成永乐、景泰、万历三幕硬性朝廷礼服敕令，并通过自主服装设计台承接正统民间礼仪定制反哺经营。

### v2.1 Demo 操作（Grid9x9Demo）
1. 按 **`F5`** 启动主场景 `res://scenes/Grid9x9Demo.tscn`。
   - **WASD** 移动、**滚轮**缩放、**Q/E** 旋转、**Shift + 鼠标中键拖动**环视、**V** 切换正北俯视、**R** 复位。
   - 在「道路河流」里选道路、素河道或景观河道，左键逐格铺设，右键拆除。相邻路段自动拼接，两类河道可以互通，也能接到草木染坊东南角的出水口。
   - 选「桥梁」后点击直河道，桥梁按河道样式和走向放置，桥头自动接路。右键拆桥会保留河道。改动水网使河段变为非直段时，桥梁自动拆除。
   - 新染坊和缫丝院在「织造作坊」，画坊、金银作坊及裁缝铺的装饰款在「工艺陈设」。
   - 右上角「自由建造」开启后，所有建造栏项目免费解锁，提花坊也可以在空地直接建造。

---

## 三、统一目录索引

| 目录 / 文件 | 用途 |
| :--- | :--- |
| `game_project/` | **Godot 4.7.2 主工程入口**（`project.godot`、`scenes/Grid9x9Demo.tscn` 与 `scenes/MingZhizaoDemo.tscn`、`scripts/`、3D 建筑模型 `Fuyue_City/`、松汀沙盘资产 `assets/songting/`、2D v3 分层服饰 `assets/costumes/`、着色器 `Fuyue_Shaders/garment_dye.gdshader`、音频 `Fuyue_Audio/`、v1.1 配置与样本数据 `data/`） |
| `assets_raw/` | 原始工程美术与过程留痕（`3d_buildings/` Blender 母版与建模脚本、`2d_costumes/` v3 源包、`ai_prompts_and_generations/` 生成脚本与 QA 文档、`manual_fixes_comparison/` 人工纠偏前后对比图） |
| `docs/` | GDD v2.1 终版、v1.1 施工规格、订单样本规则、明代官营织造考据速查手册、现场演示脚本、官方选手现场手册 PDF |
| `hackathon_records/` | 全队共用五大留痕台账（12.19 中期核验 & 官方两份记录表一键填报源） |
| `scripts_tools/` | 一键快照（`create_snapshot.ps1`）、一键导出 Windows 包（`export_windows.ps1`）、一键 U 盘打包（`pack_submission.ps1`） |
| `snapshots/` / `recordings/` / `exports/` | 本地快照、OBS 录屏与打包输出目录（不入 Git，由本地和 U 盘留存） |

---

## 四、协作约定与常用快捷命令

- **协作原则**：日常开发先在 GitHub Desktop 点 `Pull origin`，尽量在自己负责的模块目录或个人分支提交；不要提交 `.godot/` 本地缓存（已由 `.gitignore` 忽略）。
- **快捷运维脚本（PowerShell）**：
  ```powershell
  # 1. 每 2-3 小时创建一次时间戳工程快照并自动写入进度日志
  powershell -ExecutionPolicy Bypass -File .\scripts_tools\create_snapshot.ps1 -Note "里程碑说明"

  # 2. 一键导出 Windows 独立运行包到 exports\windows\MingZhizao.exe
  powershell -ExecutionPolicy Bypass -File .\scripts_tools\export_windows.ps1

  # 3. 一键汇总封板 EXE + 试玩视频 + 全部留痕记录到 exports\usb_submission_pack\
  powershell -ExecutionPolicy Bypass -File .\scripts_tools\pack_submission.ps1
  ```
