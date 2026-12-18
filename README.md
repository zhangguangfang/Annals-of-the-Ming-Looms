# 《负岳》— 黑客松新游戏开发

模拟经营 + 神话史诗游戏工程。Godot 4.7.2 + Blender 5.x，2D 水墨大地图 + 3D 精细城邦双地图结构。

**GitHub 仓库**：https://github.com/zhangguangfang/fuyue-hackathon-game （私有，仅受邀合作者可访问）

---

## 一、合作者必读：先装 Git LFS

本仓库用 **Git LFS** 托管大型二进制（`.blend` / `.glb` / `.rar`，共 64 个文件约 1.36 GB）。不装 LFS 直接 clone，拿到的会是几行文本指针而不是模型。

```bash
# 1. 安装 Git LFS（任选其一）
# Windows: 从 https://git-lfs.com 下载安装，或 winget install GitHub.GitLFS
# macOS:   brew install git-lfs
# Linux:   sudo apt install git-lfs

# 2. 全局装一次钩子
git lfs install

# 3. 克隆（LFS 文件会自动下载）
git clone https://github.com/zhangguangfang/fuyue-hackathon-game.git
cd fuyue-hackathon-game

# 如果 clone 时跳过了 LFS 下载，补拉：
git lfs pull
```

> 网络慢导致大文件拉取失败时：`git config lfs.https://github.com/zhangguangfang/fuyue-hackathon-game.git/info/lfs.locksverify false` 再 `git lfs pull`。

## 二、目录结构

| 目录 | 内容 |
| --- | --- |
| `project.godot` | Godot 4.7.2 工程入口，直接 F5 运行 |
| `scripts/` | 全部 GDScript：`WorldMap2D.gd`（2D 大地图）、`BixiGridCityMap3D.gd`（网格城邦）、`MainApp.gd`、素材生成脚本 |
| `Fuyue_Shaders/` | 雾消散 `fog_dissolve.gdshader` 等自定义 shader |
| `Fuyue_City/`、`Fuyue_EmptyShell/`、`Fuyue_Audio/`、`Fuyue_Icons/` | 城邦场景、神兽空壳、音频、图标（Godot 可用模块） |
| `assets/`、`exports/`、`masters/` | bixi/city 素材、导出的 glb 与 `.blend` 母版（LFS 托管） |
| `preview/world_map_v4.html` | 大地图单文件可交互预览，双击浏览器打开即可试玩 |
| `renders/` | 大地图四态图、Godot 实机截图 |
| `data/grid_map_spec.json` | 1×1 网格地图规格 |
| `共享素材库/` | 从 OneDrive 共享库归档的分类素材（只读性质，勿直接改） |
| `共享素材库/Blender_Assets/` | Blender 资产库：7 个 `.blend` 母版 + 分类文件（LFS 托管） |
| `共享素材库/Godot_Assets/` | Godot 素材镜像：`Fuyue*()` 全套模块、音频、shader、预览图 |
| `共享素材库/营城建筑_01/` | 营城建筑交接册、离线图录、QA 记录、透明图 |
| `共享素材库/大地图_山河三界图_v4.5/` | 大地图完整归档（含可交互预览与定稿规格 README） |
| `共享素材库/合作者使用说明.md`、`SYNC_STATUS.txt` | 原 OneDrive 素材库的接入指南与同步记录 |

## 三、当前进度

- **大地图（第一张）已定稿 v4.5**：三域水墨实景 + 逐关解锁 + 累计散雾 + 全清长卷 + 终章仙碑。详见 `共享素材库/大地图_山河三界图_v4.5/README.md`。
- **3D 城邦（第二张）**：神兽背上 1×1 网格建造进行中，中央通天石碑随经营升阶。
- **《大明织造录 v1.1》Demo**：永乐·礼制重建、弘治·务本崇俭（节用考核、查粮、套裁/赶工、商约）、万历·奢华与财政（岁造、织金竞售）三时代经营已接通；启动与验收自测（164 passed）见 `V11_DEMO运行说明.md`。
- **未接线**：3D 关卡通关后尚未调用 `world_map.mark_stage_cleared(stage_id)` 回写大地图进度，合作者接手时优先补这个。

## 四、协作约定

1. 用分支开发，`main` 保持可运行；改完提 PR，不直接强推 `main`。
2. `.blend` / `.glb` 由 LFS 托管，改完正常 `git add` / `commit` 即可，LFS 会自动上传。
3. `.godot/` 本地缓存已加入 `.gitignore`，**不要提交**；Godot 打开工程会自动重建。
4. 新增建筑/素材请放对应模块目录，不要在 `共享素材库/` 归档区内部直接修改（那是同步镜像）。
5. 换行符：文本文件统一 LF（见 `.gitattributes`）。

## 五、原 OneDrive 共享素材库

`C:\Users\ZhuanZ\OneDrive\附件\负岳_共享素材库`（本机路径），合作者接入步骤见 `共享素材库/合作者使用说明.md`。本仓库的 `共享素材库/` 目录是它的分类归档副本，方便无 OneDrive 权限的合作者直接取用。
