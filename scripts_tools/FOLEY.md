# 松汀拟音与夜景

本版在 `game_project/assets/audio/foley/` 新增 37 个短音效和 1 段循环环境声。全部由项目内脚本原创合成，未采样第三方录音、语音、音源库或音乐。合作者可以随游戏分发并修改音频和生成脚本。原有的季结与交付声沿用项目中的 `Settle.ogg` 和 `Raise.ogg`。

## 制作和复现

Godot 运行时直接载入成品，不需要安装 Python。重制音频时，可在仓库根目录运行以下命令。

```powershell
python -m pip install numpy scipy imageio-ffmpeg
python scripts_tools/render_foley.py
python scripts_tools/render_night.py
```

短音效采用 44.1 kHz、16 位单声道 PCM。阻尼共振模拟木质、石质和金属撞击，滤波噪声模拟衣料、谷物、木箱和水流，随时间变化的频率模拟水泡和鸟鸣。短延时反射模拟院落回声。

夜景采用 32 kHz 双声道 Ogg Vorbis。24 秒循环包含低处风声、两岸的水流、疏密变化的水滴和三组错落虫鸣。脚本复用同目录下 `compose_eras.py` 的滤波、响度测量和编码工具。首尾做等功率交叉淡化，编码后重新解码核查长度与接缝。成品约为 −30 LUFS。

## 游戏接入

| 交互 | 声音 |
| --- | --- |
| 按键、分类、翻页、开合、确认、拒绝、倍速、敕令、布样 | tap、tab、page、open、close、confirm、reject、time、decree、cloth |
| 农田、桑麻、居民 | field 谷穗与鸟声、leaves 叶响与高鸟鸣、person 足音衣袂与佩玉 |
| 道路、磨坊、河道、码头 | stone 石板、mill 水轮与木轴、water 水流、dock 木船与浪花 |
| 仓库、官仓、民房 | warehouse 闩锁与木箱、grain 谷物入仓、home 木门 |
| 织造、裁缝、染坊、市集、铁匠、孔庙 | loom 机杼、snip 剪刀、dye 染缸、coins 钱串、forge 打铁、bell 钟鸣 |
| 开工、竣工、拆除 | build 锤击、complete 礼磬、demolish 木石散落 |
| 四大名胜奠基与落成 | pagoda_start/finish、garden_start/finish、temple_start/finish、city_god_start/finish |

`InteractionAudio.gd` 提供建筑和按钮的音色映射。新增按钮可通过 `button.set_meta("sfx", "page")` 指定声音。若业务回调已在当前帧播放声音，通用按钮音会让位。F8 静音同时停止已发出的短音效。交互回归测试使用 `godot --headless --path game_project --script res://scripts/grid9x9_demo/InteractionSelftest.gd`。
