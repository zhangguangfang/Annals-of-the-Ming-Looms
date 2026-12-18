# 《大明织造录》（Annals of the Ming Looms）— 2026 锦衣黑客松「文脉新生」主工程

- **参赛赛道**：AI 游戏（赛题二：礼乐文明 · 明代衣冠礼制与官营织造）
- **核心定位**：明代官营织造局管理者视角 · 9×9 等距城建调度 × 丝染织造全工序 × 明代衣冠规范设计 × 历史事件决议
- **GitHub 仓库**：`https://github.com/zhangguangfang/Annals-of-the-Ming-Looms`（私有仓库，已配置 Git LFS，支持 GitHub Desktop 一键同步）
- **引擎版本**：Godot 4.7.2 Standard（GL Compatibility 渲染器，内置开源中文字体 `NotoSansSC-VF.ttf`）
- **关键赛程节点**：
  - `12.18 11:00`：开赛创作与留痕启动
  - `12.19 10:00`：永乐宴会厅工位**中期核验**（工程 + AI 记录 + 进度截图）
  - `12.19 23:00`：**作品最终提交截止**（建议 21:00 封板打包 + 录完试玩视频）
  - `12.20 10:30`：明十三陵游客中心**现场演示**（5 分钟边玩边讲 + 2 分钟问答）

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
3. 打开工程后直接按 **`F5`** 即可启动当前可玩 Demo（默认主场景为 `res://scenes/MingZhizaoDemo.tscn`）。
4. 也可运行命令行验收自测（86 项自动化断言）：
   ```powershell
   & "Godot_v4.7.2-stable_win64_console.exe" --headless --path ".\game_project" --script res://scripts/v11_demo/V11AcceptanceSelftest.gd
   ```

---

## 二、统一目录索引

| 目录 / 文件 | 用途 |
| :--- | :--- |
| `game_project/` | **Godot 4.7.2 主工程入口**（包含 `project.godot`、`scenes/MingZhizaoDemo.tscn`、`scripts/`、3D 建筑模型 `Fuyue_City/`、2D v3 分层服饰 `assets/costumes/`、着色器 `Fuyue_Shaders/garment_dye.gdshader`、音频 `Fuyue_Audio/`、v1.1 配置与样本数据 `data/`） |
| `assets_raw/` | 原始工程美术与过程留痕（`3d_buildings/` Blender 母版与建模脚本、`2d_costumes/` v3 源包、`ai_prompts_and_generations/` 生成脚本与 QA 文档、`manual_fixes_comparison/` 人工纠偏前后对比图） |
| `docs/` | GDD 终版、v1.1 施工规格、订单样本规则、明代官营织造考据速查手册、现场演示脚本、官方选手现场手册 PDF |
| `hackathon_records/` | 全队共用五大留痕台账（12.19 中期核验 & 官方两份记录表一键填报源） |
| `scripts_tools/` | 一键快照（`create_snapshot.ps1`）、一键导出 Windows 包（`export_windows.ps1`）、一键 U 盘打包（`pack_submission.ps1`） |
| `snapshots/` / `recordings/` / `exports/` | 本地快照、OBS 录屏与打包输出目录（不入 Git，由本地和 U 盘留存） |

---

## 三、协作约定与常用快捷命令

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
