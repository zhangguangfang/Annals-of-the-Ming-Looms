# 百工衣冠四款

本目录的 atlas.png 是 ImageGen 在 2026 年 12 月 18 日生成的透明底四格素材原稿。为游戏美术设计，未经服饰史专家定版。形制、阶层、使用年代均需按具体订单核对。工匠围裙与衣物补丁表达劳作情境，避免当作固定阶层标记。

## 生成要求摘要

明代服饰图谱，透明底，工笔设色。四套正视空衣，交领右衽，无人像、字样、官补和冠帽。以蓝青衣身与褐色缘饰区分染区。左上农户麻衣短褐及补裤，右上素雅短袄配长褶裙，左下商贾宽袖直身，右下窄袖匠衣配工作围裙。

## 接入

游戏资源位于 game_project/assets/costumes/templates/。独立清单 manifest_civilian_four.json 适用于 2.0 设计台。将其 templates 组按 costume_id 合入玩法清单。主分支原 1.1 清单保持原状。不要直接用 2.0 清单覆盖 1.1 清单。

|目录|形制 ID|推荐用料|主色与辅色|
|---|---|---|---|
|costume_duanhe|farmer_duanhe|棉麻|黛灰、茶褐|
|costume_aoqun|common_aoqun|素布、彩布|浅青灰、赭黄|
|costume_zhishen|merchant_zhishen|绸、缎|绀蓝、赤褐|
|costume_gongjiang|artisan_workwear|棉麻|靛青、赭黄|

四款均禁用额外官补、冠帽、革带、霞帔。服装自带布带。预览图保留原稿色，实际染色由双染区决定。Godot 自动提取通道并验证 20 张 PNG 均为 768×960 RGBA。base_gray 为灰度衣身，mask_rgb 的 R、G、B 对应主、辅、纹样区，sheen_ao 的 R、G、B 对应明暗、高光、领口固色区，ink_lineart 为边线。分区按原图冷暖色自动生成，非手工逐像素描边，建议近看衣领和补丁交界。每款原稿像素高度约 680，过度放大会损失细节。
