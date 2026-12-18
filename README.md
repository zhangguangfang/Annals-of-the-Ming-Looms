# 大明织造录（暂定名）— 2026 锦衣黑客松「文脉新生」工作区

- **参赛赛道**：AI 游戏（赛题三：大明风骨）
- **核心定位**：明代官营织造局管理者视角 · 微缩城建调度 × 丝染织造全工序 × 明代衣冠规范设计 × 历史事件决议
- **工程位置**：`D:\MingZhizao_Hackathon\`
- **关键节点**：
  - `12.18 11:00`：开赛创作与留痕启动
  - `12.19 10:00`：永乐宴会厅工位**中期核验**（打开电脑备查：工程 + AI 记录 + 进度截图）
  - `12.19 23:00`：**作品最终提交截止**（建议 21:00 封板打包 + 录完试玩视频）
  - `12.20 10:30`：明十三陵游客中心**现场演示**（5 分钟 / 压缩 4 分钟边玩边讲 + 2 分钟问答）

## 目录索引

| 目录 / 文件 | 用途 |
| :--- | :--- |
| `game_project/` | Godot 4.7.2 Standard 主工程（GL Compatibility，自带离线兜底与演示快捷键） |
| `assets_raw/` | 原始工程美术与过程留痕（3D 源文件、2D 分层服饰、AI 提示词原图、人工纠偏对比图） |
| `hackathon_records/` | 全队共用五大留痕台账（12.19 中期核验 & 官方两份记录表一键填报源） |
| `docs/` | 史料考据速查手册、现场演示脚本、官方选手现场手册 PDF 副本 |
| `snapshots/` | 按时间戳自动打包的工程快照（使用 `scripts_tools/create_snapshot.ps1` 生成） |
| `recordings/` | OBS 录屏输出目录（`progress_clips/` 放过程短片，`final_demo/` 放终审试玩视频） |
| `exports/` | Godot 导出包（`windows/`）与最终 U 盘交付目录（`usb_submission_pack/`） |
| `scripts_tools/` | 一键快照、一键导出、一键 U 盘打包辅助脚本 |

## 常用快捷命令（在 PowerShell 中运行）

```powershell
# 1. 每 2-3 小时创建一次时间戳工程快照并自动写入进度日志
powershell -ExecutionPolicy Bypass -File D:\MingZhizao_Hackathon\scripts_tools\create_snapshot.ps1 -Note "里程碑说明"

# 2. 一键导出 Windows 独立运行包到 exports\windows\MingZhizao.exe
powershell -ExecutionPolicy Bypass -File D:\MingZhizao_Hackathon\scripts_tools\export_windows.ps1

# 3. 一键汇总封板 EXE + 试玩视频 + 全部留痕记录到 exports\usb_submission_pack\
powershell -ExecutionPolicy Bypass -File D:\MingZhizao_Hackathon\scripts_tools\pack_submission.ps1
```
