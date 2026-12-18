# 《大明织造录》2D 平铺分层服饰素材管线与 QA 说明（v1.1 / v2 精修版）

- **生成时间**：2026-12-18 16:35:54
- **赛题与合规基线**：2026 首届锦衣黑客松「文脉新生」· AI 游戏赛道 · **赛题二《礼乐文明》**
- **生成方式**：本地确定性程序化美术管线（`PIL + numpy + scipy`，2x 超采样抗锯齿 + 仓库既有织纹高通提取），**未调用任何 OpenDev / NextLabs API**（保留 500 元算力补偿基金资格）。
- **辅助环境与接口型号**：Antigravity (Orca)，当前接口型号 `gemini-4-neon`。

## 一、双 D 盘交付路径

| 用途 | 路径 |
| :--- | :--- |
| 工程运行态素材（67 PNG + `manifest.json`） | `D:\黑客松新游戏开发\assets\costumes\` |
| 生成脚本与工具库 | `D:\黑客松新游戏开发\scripts\costume_art_lib.py`、`generate_costume_assets.py` |
| Godot 4.7.2 着色器 | `D:\黑客松新游戏开发\Fuyue_Shaders\garment_dye.gdshader` |
| 赛事原始素材归档镜像 | `D:\MingZhizao_Hackathon\assets_raw\2d_costumes\` |
| 管线脚本与 QA 留痕归档 | `D:\MingZhizao_Hackathon\assets_raw\ai_prompts_and_generations\` |
| 人工/QA 精修前后对比图 | `D:\MingZhizao_Hackathon\assets_raw\manual_fixes_comparison\` |

## 二、素材清点（共 67 张 PNG + `manifest.json`）

- **6 套规范样衣模板**（每套 5 层，共 30 张，统一 `768×960`）：
  - `costume_yuanling_bufu`（圆领补服）
  - `costume_daopao`（士人交领道袍）
  - `costume_yisao`（武官曳撒）
  - `costume_zhanpao`（军用战袍胖袄；素面絮棉，Mask B 通道为 0）
  - `costume_nvzi_changfu`（立领长袄 + 马面裙，常服版）
  - `costume_nvzi_lifu`（大袖衫 + 霞帔，礼服版；与常服共用内袄与马面裙比例）
  - 每套图层：`base_gray.png`、`mask_rgb.png`、`ink_lineart.png`、`sheen_ao.png`、`preview_default.png`
- **10 枚整块无缝明式方形补子**（`256×256 RGBA`，共 10 张）：`wen_01..06`（文禽）、`wu_01..04`（武兽），全部标记 `historiography: pending`，校核前仅按 `badge_side` 校验。
- **5 张四方连续暗花纹样**（`256×256 RGBA`）：`plain`、`small_lotus`、`cloud`、`branch_flower`、`sea_cliff`。
- **3 顶明代冠帽**（`768×960 RGBA`）：`pingdingjin`、`wushamao`、`fengguan`。
- **8 条革带**（`768×960 RGBA`）：`su_dai`、`yu_dai`、`huaxi_dai`、`jinsahua_dai`、`sujin_dai`、`yinsahua_dai`、`suyin_dai`、`wujiao_dai`。
- **2 件独立配件**（`768×960 RGBA`）：`hanger_wood`、`xiapei`。
- **9 张验收与样本预览图**：`contact_sheet_templates`、`swatch_sheet_colors`、`badge_sheet_10`、`patterns_headwear_belts_sheet`、`order_01_practice_daopao`、`order_02_official_5rank`、`order_03_civil_nvzi`、`sample_orders_showcase`、`error_highlight_demo`。

## 三、Shader 通道与叠加契约

- **`mask_rgb.png`**：`R` = 主衣身（`main_color`）；`G` = 领缘/护领/下裙/膝襕（`trim_color`）；`B` = 暗花提花区（`pattern_tex`，可与 R/G 重叠）。
- **`sheen_ao.png`**：`R` = AO 阴影；`G` = 丝绸光泽/褶峰高光；`B` = 固定本色保护区（素白中衣领缘/立领/金属子母扣）。
- **叠加顺序（自底向上）**：`hanger_wood` -> 模板本体（`garment_dye.gdshader`） -> `xiapei`（仅 `costume_nvzi_lifu`） -> `badges/<id>.png` -> `belts/<id>.png` -> `headwear/<id>.png`。
- **素材去偏色说明**：复用主仓库 `assets/maps/silk.png` 与 `assets/nature/textures/xuan_paper.png` 原图含明显洋红/粉紫偏色，管线内已通过通道分离与高通滤波提取中性织纹（`silk` 取 `0.55*R + 0.45*B`，`xuan_paper` 取 `G` 通道），另复用中性灰 `assets/maps/grain.png`，确保草木染零串色。

## 四、合规与形制自检

- 严格平铺木衣架陈列，无真人模特与换装动画。
- 交领严格右衽（小写 `y` 形，左襟压右襟）；女子立领采用两粒金属子母扣，无清代盘扣、马蹄袖或对开补子。
- 7 种正向草木染色（`su_bai`、`qing_liaolan`、`songhua`、`ouhe`、`fei_qiancao`、`xuan`、`lv`）及全部选项池/文件名中均排除 `明黄`/`imperial_yellow`、`五爪龙`/`dragon`、`超品金绣`。
- 设计台 `error_highlight_demo` 与 Shader 仅提供报错部位高亮，不含一键自动改错/一键合规按钮。
- Godot 4.7.2 无头校验：`garment_dye.gdshader` 编译通过，`SHADER_OK uniforms=17`，`EXIT=0`。

## 五、v1 -> v2 QA 修复记录

1. **`FIX-01` 分层遮挡穿帮与霞帔明度对比修正**（对比图：`manual_fixes_comparison/fix01_garment_layering_and_xiapei_before_after.png`）
   - 修复 `costume_yisao` 膝襕/裙襕透出下裙竖褶线（调整绘制顺序并增加 `clear_under` 遮罩擦除）。
   - 修复 `costume_nvzi_changfu`（`ord_civil_nvzi_01`）立领长袄下摆透出马面裙褶线。
   - 深化 `xiapei` 深绯镶金配色与层叠遮挡，解决在 `fei_qiancao` 茜绯大袖衫上融合及底层接缝透出问题。
2. **`FIX-02` 武官补子（`wu_01..04`）造型精修**（对比图：`manual_fixes_comparison/fix02_military_badges_before_after.png`）
   - 重构狮、虎、熊、彪比例、鬃毛与刺绣纹路层次，保持整块无缝明式方补及底部海水江崖衬底；仍保留 `historiography: pending`。
3. **排版与脚本清洁**：调整 `contact_sheet_templates.png` 卡片 ID 字号至 14px 避免 `costume_yuanling_bufu` 触边；将 `generate_costume_assets.py` 文档字符串改为原始字符串消除 `SyntaxWarning`。
4. **已知轻微瑕疵**：`patterns_headwear_belts_sheet.png` 汇总缩略格内 `su_dai` 下垂飘带略微裁切（源透明贴图 `belts/su_dai.png` 完整无裁切）。
