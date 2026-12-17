# 《负岳》大地图定稿 · 山河三界图 v4.5

> 存放位置：OneDrive 共享素材库 `负岳_共享素材库 / 大地图_山河三界图_v4.5`。本目录自包含，供 Orca 与其他协作者直接读取。

> 状态：**已定稿**（2026-12-16）。本文件是大地图定稿的规格说明，供后续开发（Orca / Godot 工程）直接读取与引用。
> 设计基准：1920×1080 横版 · 水墨国风 + 三域重彩实景（青绿苍原 / 靛蓝九霄 / 金漠瀚海）+ 全清三界长卷。
> 定位：两张地图中的**第一张 · 2D 大世界选关地图**；只承担一至三关的传送与终章入口，不做 3D 渲染。

## 一、交付入口

| 交付物 | 位置（本目录内相对路径） |
| --- | --- |
| 可交互预览（单文件网页，含完整点击流程） | `preview/world_map_v4.html`（双击用浏览器打开） |
| 资产与脚本包 ZIP（35.9 MB） | `负岳_大地图_山河三界图_v4.5_资产与脚本.zip` |
| 规格说明 | 本文件 `README.md` |
| 底图 / 雾层 / 立绘 / 地标 | `assets/world_map/`、`assets/world_map/_landmarks/` |
| 实机脚本 | `scripts/WorldMap2D.gd`（`class_name WorldMap2D`，Control，铺满 1920×1080 设计分辨率） |
| 生成脚本 | `scripts/build_world_map_v4.py`（`all/bg/fullbg/fog/cards/bixi/states`）+ `scripts/build_preview_html.py` |
| 雾消散 shader | `Fuyue_Shaders/fog_dissolve.gdshader` |
| 模型 / 截图 | `renders/state_1..4.png`、`renders/stage4_card_preview.png`、`renders/Godot_Live_*.png`、`renders/doc/*.jpg`（本说明用图） |
| 完整 Godot 工程（含源图与编辑器缓存，不在此处） | `C:/Users/ZhuanZ/Desktop/黑客松新游戏开发`（Godot 4.7.2）；存档 `user://fuyue_progress.cfg` |

> 预览页支持整条流程试玩：点击立绘 → 神兽跳跃 → 点底部「踏入负岳 3D 城邦」即模拟通关当前关 → 返回大地图看累计散雾与解锁。

## 二、定稿画面

**初始态（仅第一关苍原清明，九霄、瀚海为可隐约见景的薄雾，终章仙碑已立于金阙之上；注：此处的静态四态图不含锁定压暗，实机 / 预览页中未解锁立绘会压暗并挂「未解锁」签牌）**

![初始态：仅苍原清明](renders/doc/01_state_init.jpg)

**通过第一关：苍原雾永久散尽，第二关「九霄星汉」解锁**

![通关第一关](renders/doc/02_state_cleared1.jpg)

**通过第二关：苍原 + 九霄雾全散，第三关「瀚海雪岳」解锁**

![通关第二关](renders/doc/03_state_cleared2.jpg)

**三关皆通：全图雾尽，整幅切换为「全境清明」三界长卷，终章「九州同辉」解锁**

![全清长卷](renders/doc/04_state_allclear.jpg)

**终章立绘：金碧辉煌的仙家巨碑（青白玉碑身 + 鎏金「九州同辉」+ 盘龙金柱 + 宝珠金晕背光）**

![终章仙碑卡片](renders/doc/05_stage4_stele.jpg)

**Godot 实机（带完整 UI）：初始界面（未解锁签牌 + 底部关卡信息面板 + 「踏入负岳 3D 城邦」入口）、腾跃中雾渐散、全清后长卷**

![Godot 实机初始界面](renders/doc/10_godot_init_ui.jpg)

![Godot 实机腾跃中](renders/doc/06_godot_jump_mid.jpg)

![Godot 实机全清](renders/doc/07_godot_allclear.jpg)

**两张底图（无 UI）：初始底图 / 全清长卷**

![初始底图](renders/doc/09_bg_base.jpg)

![全清长卷](renders/doc/08_bg_full.jpg)

## 三、地图设定总览

地图为 16:9 画卷，四周鎏金画框、宣纸底纹，右上题名「山河三界图」（月白字 + 朱印「负岳」）。

| 关卡 | 名称 | 域 | 立绘（地标） | 锚点 pos | 神兽偏移 | 解锁条件 |
| --- | --- | --- | --- | --- | --- | --- |
| 第一关 | 苍原初辟 | 第一域 · 人间青绿 | 悬空寺（依崖古寺 + 瀑布群峰） | (405, 348) | (-150, 6) | 默认开放 |
| 第二关 | 九霄星汉 | 第二域 · 天界星火 | 广寒宫（云上仙宫 + 月桂） | (1580, 722) | (132, -12) | 通关第一关 |
| 第三关 | 瀚海雪岳 | 第三域 · 西极金雪 | 月牙泉 · 鸣月阁（金漠雪岳环抱） | (830, 728) | (-152, 10) | 通关第二关 |
| 终章 · 自由经营 | 九州同辉 | 南天金阙 · 三界同辉 | 九州仙碑（金碧辉煌仙家巨碑） | (1150, 305) | (146, -10) | 通关第三关 |

**三域视觉语言**

- **苍原（左上）**：青绿晨光——淡彩群峰、天池飞瀑、青溪草甸、晨日归鸟，悬空寺依崖而立。
- **九霄（右下）**：靛蓝星夜——银河斜贯、弯月疏星、云海仙宫、飞天掠影，广寒宫浮于云上。
- **瀚海（中下）**：金漠雪岳——金黄沙丘、月牙清泉、驼队缓行、残柱斜天，冷蓝雪峰与鸣月阁同框。
- **全清长卷**：晨→昏→夜渐变的 16:9 三界全景（左青绿山水瀑布、中下金漠雪岳月牙泉、右靛蓝星夜银河云海），三关皆通后由透明渐显整幅替换底图，原留白处不再有雾、不再有空白。

## 四、核心规则（已实机验证）

1. **关卡逐关解锁**：第一关默认开放；通过第 N 关解锁第 N+1 关；通过第三关解锁终章。未解锁关卡：立绘压暗去色（modulate ≈ 0.52,0.52,0.57）+ 挂「未解锁」签牌，悬停不放大；点击被拦截——立绘抖动 + 顶部提示条（如「第二关 · 九霄星汉 尚未解封 —— 请先通关【第一关 · 苍原初辟】」），**不触发跳跃**。
2. **薄雾可隐约见景**：未到访之域覆 RGBA 雾层（峰值 α ≤ 0.78，径向噪声撕裂边缘），站远也能隐约看见远山 / 大漠 / 星空。
3. **跳跃即散雾**：神兽腾空全程，目标域雾由域心向外径向散尽（`fog_dissolve.gdshader`，`progress` 0→1），落地时该域已完全清晰。
4. **通关累计散雾**：
   - 通第一关 → 苍原雾永久消失；
   - 通第二关 → 苍原 + 九霄雾全散；
   - 通第三关 → 三域雾全散，底图渐变为全清长卷（约 2.4s），终章解锁；终章（4）通关同样全图雾散。
   - 已散之雾不回退；进度写入存档，重启 / 从 3D 城邦返回时由 `reload_progress()` 即时恢复（雾、锁、全清底图一次到位）。
5. **神兽站位与朝向**：驻留时始终站在所驻立绘侧边（偏移见上表），朝立绘方向水平翻转；跳跃为高抛物线（高度 160~290px，时长 0.62~1.05s），途中飘祥云粒子、落地生墨波涟漪。
6. **3D 城邦出入口**：`enter_stage_requested(stage_id)` 由 `MainApp.gd` 接 `_enter_3d_stage`；3D 中返回时 `_switch_to_world_map()` 调 `world_map.reload_progress()`。

## 五、空间坐标表（1920×1080，Godot 与 HTML 预览共用）

**三域雾心 / 消散半径（归一化，`WorldMap2D.FOG_ZONES`）**

| 域 | center (x, y) | spread | 对应底图 ZONES (cx, cy, rx, ry) | 域标题位置 |
| --- | --- | --- | --- | --- |
| 苍原 | (0.20833, 0.29444) | 0.6562 | (400, 318, 520, 345) | (78, 118) 墨字纸晕 |
| 九霄 | (0.82813, 0.70833) | 0.4904 | (1590, 765, 385, 310) | (1322, 640) 月白字靛蓝晕 |
| 瀚海 | (0.44792, 0.73148) | 0.4937 | (860, 790, 390, 240) | (500, 800) 墨字纸晕 |

- 实景铺满：域内 `core=(0.90, 0.24)`（90% 实心，外缘 0.90~1.14 羽化入纸），`halo=(0.74, 0.42)` 洇染 0.20；雾覆盖范围 `dd≤0.86` 全罩、`1.14` 散尽，雾与实景严格对齐——**雾散之处必有清晰景致**。
- HTML 预览对应 `ZONE_FOG` 像素半径：苍原 (395, 315, 649)、九霄 (1620, 765, 485)、瀚海 (860, 790, 488)。
- 关卡立绘 pos / 神兽偏移 / 域标位置见第三节与上文；终章仙碑立绘框中置，神兽驻其右侧云头。

## 六、工程落点

**Godot（`scripts/WorldMap2D.gd`）**

- 常量：`DESIGN_W/H = 1920/1080`、`FOG_ZONES[3]`、`STAGE_ZONE = {1:1, 2:2, 3:3, 4:0}`、`STAGES[4]`（id/tag/name/realm/accent/pos/bixi_offset/tex/zones/outer/desc）、`SAVE_PATH = "user://fuyue_progress.cfg"`。
- 信号：`enter_stage_requested(stage_id)`、`locked_stage_clicked(stage_id)`。
- 关键方法：`mark_stage_cleared(stage_id)`（累计散雾 + 存档 + 解锁 + 全清切图）、`reload_progress()`、`_stage_unlocked(id)`、`_world_fully_cleared()`、`_set_full_bg(show_full, dur)`、`_set_fog_anim(zone, target, dur)`、`select_and_jump_to(target_stage, auto_enter_after=false)`。
- 节点：`bg_rect`（`world_map_bg.png`）→ `full_bg_rect`（`world_map_bg_full.png`，初始 Alpha 0）→ 三域 `fog_layers`（ShaderMaterial `fog_dissolve.gdshader`）→ `stage_buttons`（立绘 + 匾额）→ `bixi_sprite` → `lock_badges` / `info` 面板。
- **待接线**：3D 城邦通关判定处调用 `world_map.mark_stage_cleared(stage_id)`（1~3 为关卡，4 为终章）；目前仅预览页与 `wm2d_capture.gd` 测试脚本触发通关。

**预览页（`preview/world_map_v4.html`，9.18 MB 单文件）**

- 模板 `preview/_template_v4.html` 内联全部 PNG base64；`build_preview_html.py` 负责重建。
- 进度存 `localStorage["fuyue_cleared_zones"]`（累计）；`clearStage(n)`、`isUnlocked(i)`、`refreshLocks()`、`syncFullBg(instant)`（三域全清时显示 `#bgfull` 长卷）、`fogProg`。
- hash 调试参数：`#reset=1` 清空进度；`#clear=1` / `#clear=1,2` / `#clear=1,2,3` 注入已通关域；`#goto=N` 直接驻第 N 关；`#auto=N` 600ms 后自动跳第 N 关。
- 底部按钮「踏入负岳 3D 城邦」= 模拟通关当前关（`onEnter` → `clearStage(current+1)`）。

**资产清单（`assets/world_map/`）**

- `world_map_bg.png`（初始底图 1920×1080）、`world_map_bg_full.png`（全清长卷 1920×1080）
- `fog_zone1.png` / `fog_zone2.png` / `fog_zone3.png`（苍原 / 九霄 / 瀚海雾层 RGBA）
- `stage_1_grassland.png`、`stage_2_highsky.png`、`stage_3_desertsnow.png`、`stage_4_freeplay.png`（四立绘）
- `bixi_2d_idle.png`、`bixi_2d_jump.png`、`cloud_step.png`、`ink_ripple.png`
- `_landmarks/`：`lm1b_xuankongsi.png`、`lm2_guanghangong.png`、`lm3_mingyuege.png`、`lm4_jiuzhoubei.png`
- 源图（未入 ZIP）：`_realm_src/`（三域 9:16 原图）、`_realm_src_v3/`、`_realm_src_v4/`（`full_scroll_base.png` 长卷原图、`lm4_jiuzhoubei.png` 仙碑品红底原图）

**重建命令**

```bash
cd C:/Users/ZhuanZ/Desktop/黑客松新游戏开发/scripts
python build_world_map_v4.py all   # 底图 / 雾 / 立绘 / 四态图
python build_preview_html.py       # 重建单文件预览
# 改 PNG 后须重导入：Godot_v4.7.2...console.exe --headless --editor --quit（否则 -s 脚本用旧缓存纹理）
```

## 七、验收记录（v4.5）

- **Godot 实机**（`scratch/wm2d_capture.gd`，窗口模式 8 步截图）：初始仅苍原清、拒跳第二 / 三关、通 1 后苍原散、跳 2 途中雾渐散（中段约 0.35）、驻第二关、通 2 后一 + 二域散、驻第三关、通 3 时全清长卷渐显（中段 fullbg 0.57 → 结束 1.00）、读档保持；`--autotest` 通过 `GODOT_AUTOTEST_COMPLETE`。
- **HTML 预览**：`node --check` 通过；无头 Chrome 截 `html_v44_init`（初始）与 `html_v44_clear3_goto4`（全清 + 终章仙碑）核对。
- **实机图**：`renders/Godot_Live_01..08_*.png`（含 `04_Jump2_Mid`、`07b_FullReveal`、`08_AllClear`）；**四态图**：`renders/review_v4/state_1..4.png`；**仙碑卡片**：`renders/review_v4/stage4_card_preview.png`。

## 八、版本历程（要点）

| 版本 | 变更 |
| --- | --- |
| v2 | 三域分色重彩底图 + 关卡立绘 + 2D 神兽；新的关卡锚点 |
| v3 | 淡彩水墨统一、宣纸题跋、地标竖签 |
| v4.2 | 薄雾可隐约见景；跳跃全程散雾；通关对应域永久散雾；GSAP 式 shader 径向消散 |
| v4.3 | 逐关解锁 + 累计散雾（通 2 清一、二域，通 3 全清）+ 未解锁拦截与签牌；三域实景铺满，雾散之处必有景；瀚海改立月牙泉鸣月阁（替代莫高窟），沙漠建筑与区域融合 |
| v4.4 | 全清长卷：三关皆通后连留白处一并替换为三界全景底图，全图无雾无空白 |
| v4.5 | 终章「九州同辉」建筑定稿为金碧辉煌的仙家巨碑（青白玉碑身 + 鎏金大字 + 盘龙金柱 + 宝珠金晕背光），去旁侧小碑避免三碑并列；地影收窄贴合碑座 |

## 九、后续待办（大地图侧已冻结，不再改动 v4.5）

1. 接线：3D 城邦通关判定调用 `world_map.mark_stage_cleared(stage_id)`，打通「3D 通关 → 返回大地图看散雾 / 解锁」。
2. 第二张地图（3D 城邦玩法图）：按需求做 9 宫格区域、中央通天石碑、四角神话奇观；小地图按 1×1 网格重做并复用现有 3D 建模。
3. 大地图如需联动：终章 desc 与 3D 三阶石碑、昼夜灯会、四向建造区状态保持一致（文案已写在 `STAGES[3].desc`）。
