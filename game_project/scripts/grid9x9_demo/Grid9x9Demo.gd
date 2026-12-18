extends Node3D
class_name Grid9x9Demo

const KIT_FILE := "res://exports/Fuyue_GridCity_BuildingKit.glb"
const BAIFU_SCENE := "res://Fuyue_City/Baifu.tscn"
const YUDENG_SCENE := "res://Fuyue_City/Yudeng.tscn"
const TAILOR_GLB := "res://Fuyue_City/Art/Model/Yongle_Tailor_Shop_Town.glb"
const PAPER_SHADER := preload("res://Fuyue_City/Art/Paper.gdshader")
const SCROLL_TEX := preload("res://Fuyue_City/Art/Model/Yunjian_scroll.png")
const GRASS_SHADER := preload("res://scripts/grid9x9_demo/MingGrass.gdshader")
const RIVER_SHADER := preload("res://scripts/grid9x9_demo/MingRiver.gdshader")
const DESK_SCRIPT := preload("res://scripts/grid9x9_demo/GarmentDeskModal.gd")
const CivilianMarketEngine := preload("res://scripts/grid9x9_demo/CivilianMarketEngine.gd")
const WAREHOUSE_SCRIPT := preload("res://scripts/grid9x9_demo/WarehouseModal.gd")
const FABRIC_SHADER := preload("res://scripts/grid9x9_demo/FabricSwatch.gdshader")
const FabricSpec := preload("res://scripts/grid9x9_demo/FabricSpec.gd")

const GRID_N := 9
const CELL_M := 7.0
const HALF_EXTENT := GRID_N * CELL_M * 0.5
const RIVER_ROW := 4
const BRIDGE_COLS := [1, 4]
const OFFICE_CELLS := [Vector2i(4, 1), Vector2i(5, 1), Vector2i(4, 2), Vector2i(5, 2)]
const ROAD_CELLS := [
	Vector2i(4, 3),
	Vector2i(4, 5), Vector2i(4, 6), Vector2i(4, 7), Vector2i(4, 8),
	Vector2i(1, 5),
]
const SEASON_SECONDS := 18.0

# === 宣纸宋韵配色体系 ===
const COL_PAPER := Color("f7f1e3ec")
const COL_PAPER_DEEP := Color("ece2cd")
const COL_INK := Color("1c2b28")
const COL_INK_MUTED := Color("445650")
const COL_TEAL := Color("1f4d45")
const COL_TEAL_LIGHT := Color("2c645a")
const COL_CINNABAR := Color("9e3427")
const COL_GOLD := Color("9e783a")
const COL_BORDER := Color("b9a47c")
const COL_IVORY := Color("faf4e6")

const ERAS := [
	{
		"id": "yongle", "name": "第一幕 · 永乐盛世 · 礼乐初定", "short": "永乐",
		"year_start": 1409, "year_end": 1424, "duration": 360.0,
		"bg": Color("dfd4c0"), "paper_tint": Color("c7c2b6"), "midnight": 0.0,
		"ambient": Color("d5e2eb"), "ambient_e": 0.50,
		"sun_color": Color("ffe7cd"), "sun_energy": 0.60, "bounce_e": 0.16,
		"grain_price": 3.0,
		"court_fabric_order": {
			"kind": "court", "order_type": "fabric", "id": "court_fabric_yongle",
			"title": "永乐岁造 · 官青云纹丝绢",
			"desc": "【官府布料敕令】按「材质→织法→提花→染色→绣花」织造：丝 · 绢 · 四合如意云 · 青 · 无，品质 ≥ 65！",
			"req_fabric_spec": {"material": "silk", "weave": "juan", "jacquard": "cloud", "dye": "blue", "embroidery": "none"},
			"batch_qty": 12, "quality_min": 65.0, "payout": 45.0, "exam_gain": 8.0,
		},
		"court_order": {
			"kind": "court", "order_type": "garment", "id": "court_yongle",
			"title": "永乐朝会 · 三品文官绯红孔雀圆领补服",
			"desc": "【官府成衣敕令】布料：丝·绢·四合如意云·绯·无；版型：长袍·文武圆领补服；配孔雀补，品质 ≥ 70！",
			"req_fabric_spec": {"material": "silk", "weave": "juan", "jacquard": "cloud", "dye": "crimson", "embroidery": "none"},
			"req_form_category": "robe",
			"req_form": "civil_round_collar", "req_fabrics": ["robe_fabric", "gold_brocade"],
			"req_dye": "crimson", "req_badge": "civil", "req_gold": false, "quality_min": 70.0,
			"batch_qty": 12, "duration": 270.0, "payout": 95.0, "exam_gain": 15.0,
			"fail_title": "【礼部申饬 · 永乐岁造误期】",
			"fail_silver": 25.0, "fail_exam": 20.0, "fail_debuff_seasons": 1, "fail_conscript": false,
		},
		"abilities": [
			{"id": "baifu_flow", "label": "白浮清流", "desc": "磨坊与漂染产速 +20%"},
			{"id": "libu_praise", "label": "礼部嘉许", "desc": "朝廷官服补助银 +20%"},
		],
	},
	{
		"id": "jingtai", "name": "第二幕 · 景泰风云 · 礼兵济急", "short": "景泰",
		"year_start": 1449, "year_end": 1457, "duration": 360.0,
		"bg": Color("ccb99f"), "paper_tint": Color("b8a892"), "midnight": 0.15,
		"ambient": Color("d7cbb8"), "ambient_e": 0.46,
		"sun_color": Color("ffd5a6"), "sun_energy": 0.56, "bounce_e": 0.14,
		"grain_price": 5.0,
		"court_fabric_order": {
			"kind": "court", "order_type": "fabric", "id": "court_fabric_jingtai",
			"title": "景泰军需 · 古褐平纹麻布",
			"desc": "【官府布料敕令】京营急需耐污军用麻布！须按规制：麻 · 绢 · 无提花 · 褐色 · 无绣花（麻仅限绢织无提花），品质 ≥ 60！",
			"req_fabric_spec": {"material": "ramie", "weave": "juan", "jacquard": "none", "dye": "brown", "embroidery": "none"},
			"batch_qty": 18, "quality_min": 60.0, "payout": 55.0, "exam_gain": 10.0,
		},
		"court_order": {
			"kind": "court", "order_type": "garment", "id": "court_jingtai",
			"title": "京师保卫 · 武官玄绯虎豹曳撒（军礼急造）",
			"desc": "【官府成衣敕令】布料：丝·罗·海水江崖纹·玄·无；版型：长袍·武官曳撒；配虎豹补，品质 ≥ 75！",
			"req_fabric_spec": {"material": "silk", "weave": "luo", "jacquard": "sea_cliff", "dye": "black", "embroidery": "none"},
			"req_form_category": "robe",
			"req_form": "military_yesa", "req_fabrics": ["robe_fabric", "gold_brocade"],
			"req_dye": "black", "req_badge": "military", "req_gold": false, "quality_min": 75.0,
			"batch_qty": 16, "duration": 240.0, "payout": 115.0, "exam_gain": 15.0,
			"fail_title": "【京营误期 · 御史弹劾】",
			"fail_silver": 35.0, "fail_exam": 30.0, "fail_debuff_seasons": 1, "fail_conscript": true,
		},
		"abilities": [
			{"id": "rush_shift", "label": "急造班次", "desc": "农圃与织机产速 +30%"},
			{"id": "military_farm", "label": "军屯稳粮", "desc": "良田磨坊产粮 +25%，品质 +8"},
		],
	},
	{
		"id": "wanli", "name": "第三幕 · 万历维新 · 礼奢宁俭", "short": "万历",
		"year_start": 1573, "year_end": 1582, "duration": 420.0,
		"bg": Color("cbb99d"), "paper_tint": Color("b9a78d"), "midnight": 0.25,
		"ambient": Color("ded0b4"), "ambient_e": 0.48,
		"sun_color": Color("ffdfa4"), "sun_energy": 0.62, "bounce_e": 0.17,
		"grain_price": 4.0,
		"court_fabric_order": {
			"kind": "court", "order_type": "fabric", "id": "court_fabric_wanli",
			"title": "万历内府 · 深紫江崖彩云锦",
			"desc": "【官府布料敕令】内府岁造紫草深紫御锦！须按规制：丝 · 锦 · 海水江崖纹 · 深紫 · 彩云绣（锦必配提花），品质 ≥ 78！",
			"req_fabric_spec": {"material": "silk", "weave": "jin", "jacquard": "sea_cliff", "dye": "deep_purple", "embroidery": "embroidered_cloud"},
			"batch_qty": 15, "quality_min": 78.0, "payout": 75.0, "exam_gain": 12.0,
		},
		"court_order": {
			"kind": "court", "order_type": "garment", "id": "court_wanli",
			"title": "万历大典 · 一品仙鹤织金妆花朝服",
			"desc": "【官府成衣敕令】布料：丝·锦·四合如意云·绯·仙鹤祥瑞绣；版型：长袍·圆领补服；织入金线配仙鹤补，品质 ≥ 80！",
			"req_fabric_spec": {"material": "silk", "weave": "jin", "jacquard": "cloud", "dye": "crimson", "embroidery": "embroidered_crane"},
			"req_form_category": "robe",
			"req_form": "civil_round_collar", "req_fabrics": ["gold_brocade"],
			"req_dye": "crimson", "req_badge": "gold", "req_gold": true, "quality_min": 80.0,
			"batch_qty": 10, "duration": 300.0, "payout": 165.0, "exam_gain": 20.0,
			"fail_title": "【考成法严惩 · 停职察看】",
			"fail_silver": 50.0, "fail_exam": 35.0, "fail_debuff_seasons": 1, "fail_conscript": false,
		},
		"abilities": [
			{"id": "official_civil", "label": "官督民织", "desc": "民间礼服溢价 +25%"},
			{"id": "kaocheng_craft", "label": "考成精工", "desc": "花楼成布品质 +15"},
		],
	},
]

const BUILDINGS := [
	{"id": "grain_field", "cat": "livelihood", "label": "稻麦良田", "short": "产原粮 · 灌田+25%", "cost": 10.0, "workers": 1, "phase": 1, "cycle": 6.0, "badge": Color("c79432"), "desc": "每季产6份原粮，须送入水力磨坊碾磨为口粮。"},
	{"id": "mill", "cat": "livelihood", "label": "水力磨坊", "short": "磨口粮 · 推磨+30%", "cost": 18.0, "workers": 1, "phase": 1, "cycle": 6.0, "badge": Color("a66b38"), "desc": "将2原粮碾磨为3粮食，保障匠人增员、防断粮出逃。"},
	{"id": "residence", "cat": "livelihood", "label": "匠户四合院", "short": "+2匠席 · 粮足入籍", "cost": 18.0, "workers": 0, "phase": 1, "cycle": 0.0, "badge": Color("547562"), "desc": "增加2个匠人席位上限，余粮充盈时自动吸引良匠投奔。"},
	{"id": "waterwheel", "cat": "livelihood", "label": "白浮活水车", "short": "限临河 · 润2格", "cost": 20.0, "workers": 0, "phase": 1, "cycle": 0.0, "badge": Color("2b787a"), "desc": "限河岸首排建造，赋能周边2格良田/磨坊/农圃/丝染。"},
	{"id": "farm", "cat": "weaving", "label": "桑棉染料圃", "short": "点切换棉/麻/染/蚕", "cost": 12.0, "workers": 1, "phase": 1, "cycle": 6.0, "badge": Color("5f854d"), "desc": "按阶段点击切换种植：棉花、苎麻、草木染料或蚕茧。"},
	{"id": "loom", "cat": "weaving", "label": "织机坊", "short": "织素布 / 官袍料", "cost": 25.0, "workers": 1, "phase": 1, "cycle": 7.5, "badge": Color("7d6247"), "desc": "1阶棉麻织素布；3阶生丝+染料织基础官用袍料。"},
	{"id": "embroidery_tailor", "cat": "weaving", "label": "裁绣成衣坊", "short": "绣官补 / 织金补", "cost": 30.0, "workers": 1, "phase": 1, "cycle": 8.0, "badge": Color("9b453b"), "desc": "3阶生丝+染料绣文武补子；4阶加金线绣一品织金补。"},
	{"id": "dye_workshop", "cat": "weaving", "label": "草木染坊", "short": "染彩布 · 漂清+15品", "cost": 28.0, "workers": 1, "phase": 2, "cycle": 7.0, "badge": Color("8e3d42"), "desc": "第2阶解锁：草木染色，邻近活水车大幅提升成布品质。"},
	{"id": "silk_wash", "cat": "weaving", "label": "练丝漂洗坊", "short": "蚕茧→生丝 · +15品", "cost": 22.0, "workers": 1, "phase": 3, "cycle": 7.0, "badge": Color("477685"), "desc": "第3阶解锁：煮练蚕茧脱胶得优质生丝，官服与补子源头。"},
	{"id": "jacquard_loom", "cat": "weaving", "label": "升级花楼", "short": "2级双人 · 织金袍料", "cost": 60.0, "workers": 2, "phase": 4, "cycle": 9.0, "badge": Color("b8882e"), "desc": "第4阶解锁：点击已建织机坊升级，强制需双人协同织金。"},
	{"id": "silk_market", "cat": "market", "label": "绸缎市集", "short": "民单+2 · 繁荣坊市", "cost": 24.0, "workers": 0, "phase": 1, "cycle": 0.0, "badge": Color("b54932"), "desc": "增加每季刷新的正统民间礼仪订单槽位(+2)，反哺库银。"},
]

const CIVILIAN_TEMPLATES := [
	{"title": "市井合单 · 书商农共裁", "desc": "掌柜看着办吧！十位书生、九位商贾并三户庄稼汉凑一炉同裁，太贵农家压价、太素商贾书生又嫌寒酸，全凭掌柜权衡！", "customer_rank": "commoner", "clarity": "vague", "audience": [{"group": "scholar", "count": 10}, {"group": "merchant", "count": 9}, {"group": "farmer", "count": 3}], "duration": 110.0, "penalty_silver": 14.0, "pref_form": "merchant_zhishen", "pref_fabric": "colored_cloth", "pref_dye": "blue", "pref_trim": "brown", "pref_pattern": "cloud", "era_min": 0},
	{"title": "秦淮诗社 · 暮紫秋烟", "desc": "「湖上秋烟生暮紫，半江松色入轻衫。」众友只留此一联，任掌柜依诗意裁布定色。", "customer_rank": "commoner", "clarity": "poetic", "audience": [{"group": "scholar", "count": 8}, {"group": "lady", "count": 5}], "duration": 100.0, "penalty_silver": 12.0, "pref_form": "scholar_dao_robe", "pref_fabric": "colored_cloth", "pref_dye": "deep_purple", "pref_trim": "green", "pref_pattern": "cloud", "era_min": 0},
	{"title": "坊间百姓 · 四季素衣", "desc": "寻常百姓家定做素净常服，喜素棉麻布与本色素白。", "customer_rank": "commoner", "clarity": "clear", "audience": [{"group": "farmer", "count": 4}, {"group": "artisan", "count": 2}], "duration": 95.0, "penalty_silver": 8.0, "pref_form": "scholar_dao_robe", "pref_fabric": "plain_cloth", "pref_dye": "plain", "pref_trim": "black", "pref_pattern": "plain", "era_min": 0},
	{"title": "国子监生员 · 冠礼道袍", "desc": "士人加冠礼用道袍，偏爱草木彩布与蓼蓝官青，端方儒雅。", "customer_rank": "commoner", "clarity": "clear", "audience": [{"group": "scholar", "count": 6}], "duration": 100.0, "penalty_silver": 10.0, "pref_form": "scholar_dao_robe", "pref_fabric": "colored_cloth", "pref_dye": "blue", "pref_trim": "black", "pref_pattern": "cloud", "era_min": 0},
	{"title": "江南书生 · 春游道袍", "desc": "明日赴湖上诗会，想裁一袭绿意道袍，素白缘边，衣上隐约见些小莲花便好。", "customer_rank": "commoner", "clarity": "poetic", "audience": [{"group": "scholar", "count": 7}], "duration": 95.0, "penalty_silver": 10.0, "pref_form": "scholar_dao_robe", "pref_fabric": "colored_cloth", "pref_dye": "green", "pref_trim": "plain", "pref_pattern": "small_lotus", "era_min": 0},
	{"title": "漕运码头 · 商匠同批", "desc": "河埠头行商携工匠脚夫一道来添置秋衣，商贾图体面、匠农图耐穿，掌柜看着搭配！", "customer_rank": "commoner", "clarity": "vague", "audience": [{"group": "merchant", "count": 8}, {"group": "artisan", "count": 6}, {"group": "farmer", "count": 4}], "duration": 105.0, "penalty_silver": 13.0, "pref_form": "merchant_zhishen", "pref_fabric": "colored_cloth", "pref_dye": "blue", "pref_trim": "brown", "pref_pattern": "plain", "era_min": 0},
	{"title": "农户张伯 · 春耕短褐", "desc": "春耕下地，袖口得收得住。来件茶褐色的粗布短衣，沾了泥也不显眼。", "customer_rank": "commoner", "clarity": "clear", "audience": [{"group": "farmer", "count": 8}], "duration": 90.0, "penalty_silver": 8.0, "pref_form": "farmer_duanhe", "pref_fabric": "plain_cloth", "pref_dye": "brown", "pref_trim": "black", "pref_pattern": "plain", "era_min": 0},
	{"title": "采桑女 · 暮春新衣", "desc": "想裁一身青绿素雅袄裙，衣缘用些茶褐色，素净就好。", "customer_rank": "commoner", "clarity": "clear", "audience": [{"group": "lady", "count": 3}, {"group": "farmer", "count": 4}], "duration": 95.0, "penalty_silver": 9.0, "pref_form": "common_aoqun", "pref_fabric": "colored_cloth", "pref_dye": "green", "pref_trim": "brown", "pref_pattern": "plain", "era_min": 0},
	{"title": "绸庄东家 · 开市迎客", "desc": "新铺开张，想穿件沉稳的青色直身。有些光泽，别太招摇。", "customer_rank": "commoner", "clarity": "clear", "audience": [{"group": "merchant", "count": 6}], "duration": 100.0, "penalty_silver": 12.0, "pref_form": "merchant_zhishen", "pref_fabric": "colored_cloth", "pref_dye": "blue", "pref_trim": "brown", "pref_pattern": "plain", "era_min": 0},
	{"title": "木匠陈师傅 · 作坊添衣", "desc": "刨木时最怕袖子挂住工具。要件玄色窄袖匠衣，棉麻布就成。", "customer_rank": "commoner", "clarity": "clear", "audience": [{"group": "artisan", "count": 7}], "duration": 90.0, "penalty_silver": 8.0, "pref_form": "artisan_workwear", "pref_fabric": "plain_cloth", "pref_dye": "black", "pref_trim": "brown", "pref_pattern": "plain", "era_min": 0},
	{"title": "里巷老丈 · 过冬棉袄", "desc": "北风起得早，家里老人想裁件厚实古褐絮棉冬袄，配玄黑棉裤才经寒。", "customer_rank": "commoner", "clarity": "clear", "audience": [{"group": "farmer", "count": 6}, {"group": "artisan", "count": 3}], "duration": 90.0, "penalty_silver": 9.0, "pref_form": "winter_cotton_ao", "pref_fabric": "plain_cloth", "pref_dye": "brown", "pref_trim": "black", "pref_pattern": "plain", "era_min": 0},
	{"title": "乡试举子 · 放榜襕衫", "desc": "秋闱放榜在即，急需一袭蓼蓝官青大袖襕衫，黑缘横襕须端正，隐织如意云纹。", "customer_rank": "commoner", "clarity": "clear", "audience": [{"group": "scholar", "count": 8}], "duration": 100.0, "penalty_silver": 11.0, "pref_form": "scholar_lanshan", "pref_fabric": "colored_cloth", "pref_dye": "blue", "pref_trim": "black", "pref_pattern": "cloud", "era_min": 0},
	{"title": "京营家眷 · 御寒胖袄", "desc": "秋寒将至，军户订制厚实胖袄，偏爱玄色或绯红彩布。", "customer_rank": "commoner", "clarity": "clear", "audience": [{"group": "military_kin", "count": 8}, {"group": "farmer", "count": 4}], "duration": 85.0, "penalty_silver": 12.0, "pref_form": "military_padded", "pref_fabric": "colored_cloth", "pref_dye": "black", "pref_trim": "crimson", "pref_pattern": "plain", "era_min": 1},
	{"title": "翰林家眷 · 寿宴比甲", "desc": "府中老太君大寿，想制一件茜绯或深紫缠枝莲长比甲，配雅绿马面裙与长袄。", "customer_rank": "lady", "clarity": "clear", "audience": [{"group": "lady", "count": 6}, {"group": "scholar", "count": 2}], "duration": 105.0, "penalty_silver": 14.0, "pref_form": "lady_bijia_jifu", "pref_fabric": "robe_fabric", "pref_dye": "crimson", "pref_trim": "green", "pref_pattern": "small_lotus", "era_min": 1},
	{"title": "金陵雅宴 · 紫霞莲影", "desc": "「绛紫云霞映莲影，金缕轻风入画屏。」名门家眷与徽商大贾共订节庆盛装，重丝光与绣艺。", "customer_rank": "lady", "clarity": "poetic", "audience": [{"group": "lady", "count": 6}, {"group": "merchant", "count": 7}], "duration": 110.0, "penalty_silver": 16.0, "pref_form": "lady_bijia_jifu", "pref_fabric": "robe_fabric", "pref_dye": "deep_purple", "pref_trim": "green", "pref_pattern": "small_lotus", "era_min": 1},
	{"title": "书香门第 · 昏礼霞帔", "desc": "良家亲迎嘉礼！喜绯红袍料或织金妆花、大袖衫配点翠凤冠霞帔，加金线溢价极高。", "customer_rank": "lady", "clarity": "clear", "audience": [{"group": "lady", "count": 5}], "duration": 115.0, "penalty_silver": 16.0, "pref_form": "lady_wedding", "pref_fabric": "robe_fabric", "pref_dye": "crimson", "pref_trim": "green", "pref_pattern": "branch_flower", "era_min": 2},
	{"title": "功臣府邸 · 赐宴过肩袍", "desc": "万历恩赐大宴，须织造绯红官青撞色过肩通袖礼袍，海水江崖织金妆花，气度非凡。", "customer_rank": "commoner", "clarity": "clear", "audience": [{"group": "merchant", "count": 5}, {"group": "scholar", "count": 4}], "duration": 115.0, "penalty_silver": 18.0, "pref_form": "imperial_feiyu_robe", "pref_fabric": "gold_brocade", "pref_dye": "crimson", "pref_trim": "blue", "pref_pattern": "sea_cliff", "era_min": 2},
]

const RES_NAMES := {
	"raw_grain": "原粮", "cotton": "棉花", "ramie": "苎麻", "plant_dye": "染料", "silkworm": "蚕茧", "gold_thread": "金线",
	"plain_cloth": "素布", "colored_cloth": "彩布", "raw_silk": "生丝", "robe_fabric": "袍料",
	"gold_brocade": "织金袍料", "badge": "官补", "gold_badge": "织金补",
}

const CROP_COLORS := {
	"cotton": Color("e2dbc9"),
	"ramie": Color("6e9162"),
	"plant_dye": Color("a64940"),
	"silkworm": Color("58855c"),
}

# === 核心经营数据（GDD v2.1） ===
var silver := 80.0
var grain := 30.0
var artisans := 3
var artisan_capacity := 3
var assigned_artisans := 0
var court_exam := 65.0
var base_quality := 60.0

var inv: Dictionary = {
	"raw_grain": 4, "cotton": 2, "ramie": 2, "plant_dye": 0, "silkworm": 0, "gold_thread": 0,
	"plain_cloth": 1, "colored_cloth": 0, "raw_silk": 0, "robe_fabric": 0,
	"gold_brocade": 0, "badge": 0, "gold_badge": 0,
}
# 细分五维布匹库存（每条：{spec, qty, quality, tier}）与已制成衣柜
var fabric_stock: Array[Dictionary] = []
var garment_stock: Array[Dictionary] = []
var warehouse_subtab := "raw" # raw | fabrics | ornaments
var _ui_tex_cache: Dictionary = {}

var era_index := 0
var era_elapsed := 0.0
var season_timer := 0.0
var season_count := 1
var current_phase := 1
var paused := false
var time_speed := 1.0
var game_over := false

# 粮匠联动与恶性事件追踪
var grain_status := "abundant" # abundant | tight | famine
var consecutive_famine_seasons := 0
var total_desertions := 0
var era_desertions := 0
var strike_debuff_seasons := 0
var order_fail_debuff_seasons := 0
var conscripted_artisans := 0
var conscript_seasons := 0
var jingtai_refugee_triggered := false
var market_penalty_seasons := 0

# 订单与时代目标
var court_order: Dictionary = {}
var court_fabric_order: Dictionary = {}
var court_fabric_done := false
var court_remaining := 270.0
var court_done := false
var court_failed := false
var court_urgent_played := false
var civilian_orders: Array[Dictionary] = []
var civilian_sold_count := 0
var civilian_overdue_count := 0
var active_trend_id := "steady_market"
var trend_seasons_left := 2
var triggered_events: Dictionary = {}
var wanli_luxury_sold := 0
var crafted_gallery: Array[String] = []
var unlocked_abilities: Dictionary = {}
var era_goals_done: Dictionary = {}

# 沙盘与 3D 对象
var occupied: Dictionary = {}
var building_specs_by_id: Dictionary = {}
var selected_build_id := "grain_field"
var active_build_cat := "livelihood"
var active_drawer_tab := "warehouse"
var drawer_open := true
var demolish_mode := false
var hover_cell := Vector2i(-1, -1)

var kit_library: Node3D
var kit_nodes: Dictionary = {}
var terrain_root: Node3D
var buildings_root: Node3D
var glow_root: Node3D
var preview_glow_root: Node3D
var walker_root: Node3D
var paper_floor_mat: ShaderMaterial
var spinning_wheels: Array[Dictionary] = []
var walkers: Array[Dictionary] = []
var hover_mesh: MeshInstance3D

# 相机（默认 2.5D 正交等距，可按 P 切换 3D 透视）
var camera: Camera3D
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var bounce_light: DirectionalLight3D
var is_ortho := true
var cam_target := Vector3(0.0, 0.5, 1.5)
var cam_yaw := deg_to_rad(45.0)
var cam_pitch := deg_to_rad(33.5)
var cam_ortho_size := 52.0
var cam_persp_dist := 66.0
var dragging_pan := false
var dragging_orbit := false
var last_mouse := Vector2.ZERO

# UI 字体与节点
var font_serif: SystemFont
var ui_layer: CanvasLayer
var silver_val_lbl: Label
var grain_val_lbl: Label
var grain_pill_lbl: Label
var grain_pill_panel: PanelContainer
var artisan_val_lbl: Label
var exam_val_lbl: Label
var era_title_lbl: Label
var season_bar: ProgressBar
var speed_btns: Dictionary = {}
var proj_btn: Button
var era_jump_btns: Array[Button] = []
var court_panel: PanelContainer
var court_title_lbl: Label
var court_bar: ProgressBar
var court_fabric_btn: Button
var court_action_btn: Button
var cat_btns: Dictionary = {}
var dock_cards_row: HBoxContainer
var dock_desc_lbl: Label
var demolish_tab_btn: Button
var drawer_body_panel: PanelContainer
var drawer_toggle_btn: Button
var drawer_tab_btns: Dictionary = {}
var tab_warehouse: VBoxContainer
var tab_civilian: VBoxContainer
var tab_goals: VBoxContainer
var grain_detail_lbl: Label
var inv_grid: GridContainer
var inv_subtab_btns: Dictionary = {}
var inv_visual_box: VBoxContainer
var market_grain_btn: Button
var civilian_box: VBoxContainer
var goal_lbl: Label
var ability_box: HBoxContainer
var toast_panel: PanelContainer
var toast_lbl: Label
var toast_timer := 0.0
var modal_host: Control
var desk_modal: Control
var warehouse_modal: Control


func _ready() -> void:
	for b in BUILDINGS:
		building_specs_by_id[String(b["id"])] = b
	font_serif = SystemFont.new()
	font_serif.font_names = PackedStringArray(["STZhongsong", "SimSun", "Songti SC", "Noto Serif CJK SC", "Microsoft YaHei"])
	_setup_lighting()
	_setup_camera()
	_load_3d_kit()
	_init_subdivided_warehouse()
	_build_9x9_terrain()
	_place_weaving_office()
	_create_hover_cursor()
	_build_ui()
	_enter_era(0, false)
	_refresh_water_glows()
	_rebuild_dock_cards()
	_refresh_all_ui()
	_update_camera()


# === 柔光古画影调（对齐 Fuyue_City 校准，彻底告别过曝） ===

func _setup_lighting() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("dfd4c0")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d5e2eb")
	env.ambient_light_energy = 0.50
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.light_color = Color("ffe7cd")
	sun.light_energy = 0.60
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 130.0
	sun.shadow_bias = 0.036
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	sun.position = Vector3(-18.0, 28.0, 16.0)
	sun.look_at(Vector3.ZERO)

	bounce_light = DirectionalLight3D.new()
	bounce_light.light_color = Color("ffeed4")
	bounce_light.light_energy = 0.16
	bounce_light.shadow_enabled = false
	add_child(bounce_light)
	bounce_light.position = Vector3(12.0, 18.0, -22.0)
	bounce_light.look_at(Vector3.ZERO)


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.name = "Isometric25DCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = cam_ortho_size
	camera.fov = 34.0
	camera.near = 0.5
	camera.far = 420.0
	camera.current = true
	add_child(camera)


func _update_camera() -> void:
	var dist := 100.0 if is_ortho else cam_persp_dist
	var offset := Vector3(
		sin(cam_yaw) * cos(cam_pitch),
		sin(cam_pitch),
		cos(cam_yaw) * cos(cam_pitch)
	) * dist
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL if is_ortho else Camera3D.PROJECTION_PERSPECTIVE
	camera.size = cam_ortho_size
	camera.position = cam_target + offset
	camera.look_at(cam_target, Vector3.UP)


func _load_3d_kit() -> void:
	var packed := load(KIT_FILE) as PackedScene
	if packed == null:
		push_warning("未能加载建筑套件: " + KIT_FILE)
		return
	kit_library = packed.instantiate() as Node3D
	kit_library.visible = false
	add_child(kit_library)
	for child in kit_library.get_children():
		if child is Node3D:
			kit_nodes[child.name] = child


func _cell_to_world(cell: Vector2i, y: float = 0.0) -> Vector3:
	return Vector3((float(cell.x) - 4.0) * CELL_M, y, (float(cell.y) - 4.0) * CELL_M)


func _world_to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x / CELL_M + 4.0), roundi(pos.z / CELL_M + 4.0))


func _in_grid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < GRID_N and cell.y >= 0 and cell.y < GRID_N


func _cell_kind(cell: Vector2i) -> String:
	if cell.y == RIVER_ROW and cell.x in BRIDGE_COLS:
		return "bridge"
	if cell.y == RIVER_ROW:
		return "river"
	if cell in OFFICE_CELLS:
		return "office"
	if cell in ROAD_CELLS:
		return "road"
	return "buildable"


# === 9×9 青草古韵沙盘 + 宣纸山水底卷 ===

func _build_9x9_terrain() -> void:
	terrain_root = Node3D.new()
	terrain_root.name = "Terrain9x9"
	add_child(terrain_root)
	buildings_root = Node3D.new()
	buildings_root.name = "Buildings"
	add_child(buildings_root)
	glow_root = Node3D.new()
	glow_root.name = "WaterGlows"
	add_child(glow_root)
	preview_glow_root = Node3D.new()
	preview_glow_root.name = "PreviewGlows"
	add_child(preview_glow_root)
	walker_root = Node3D.new()
	walker_root.name = "ArtisanWalkers"
	add_child(walker_root)

	# 底层明代宣纸山水画卷（直接复用项目 Paper.gdshader + Yunjian_scroll.png）
	var scroll_plane := MeshInstance3D.new()
	var sp_mesh := PlaneMesh.new()
	sp_mesh.size = Vector2(420.0, 420.0)
	scroll_plane.mesh = sp_mesh
	paper_floor_mat = ShaderMaterial.new()
	paper_floor_mat.shader = PAPER_SHADER
	paper_floor_mat.set_shader_parameter("handscroll", SCROLL_TEX)
	paper_floor_mat.set_shader_parameter("tint", Color("c7c2b6"))
	paper_floor_mat.set_shader_parameter("midnight", 0.0)
	scroll_plane.material_override = paper_floor_mat
	scroll_plane.position = Vector3(0.0, -1.75, 0.0)
	terrain_root.add_child(scroll_plane)

	# 温润青石古木沙盘底座
	var plinth := MeshInstance3D.new()
	var plinth_mesh := BoxMesh.new()
	plinth_mesh.size = Vector3(GRID_N * CELL_M + 2.4, 1.5, GRID_N * CELL_M + 2.4)
	plinth.mesh = plinth_mesh
	plinth.position = Vector3(0.0, -1.05, 0.0)
	var plinth_mat := StandardMaterial3D.new()
	plinth_mat.albedo_color = Color("5e5446")
	plinth_mat.roughness = 0.94
	plinth_mat.metallic_specular = 0.08
	plinth.material_override = plinth_mat
	terrain_root.add_child(plinth)

	# 共享青草着色器与古碧河水着色器
	var grass_mat := ShaderMaterial.new()
	grass_mat.shader = GRASS_SHADER
	grass_mat.set_shader_parameter("cell_size", CELL_M)

	var river_mat := ShaderMaterial.new()
	river_mat.shader = RIVER_SHADER

	var road_mat_a := StandardMaterial3D.new()
	road_mat_a.albedo_color = Color("998f7c")
	road_mat_a.roughness = 0.96
	road_mat_a.metallic_specular = 0.04

	var road_mat_b := StandardMaterial3D.new()
	road_mat_b.albedo_color = Color("8f8573")
	road_mat_b.roughness = 0.96
	road_mat_b.metallic_specular = 0.04

	var office_mat := StandardMaterial3D.new()
	office_mat.albedo_color = Color("a69980")
	office_mat.roughness = 0.94
	office_mat.metallic_specular = 0.05

	# 逐格铺设青草地、青石道与活水官河
	for gx in range(GRID_N):
		for gy in range(GRID_N):
			var cell := Vector2i(gx, gy)
			var kind := _cell_kind(cell)
			var tile := MeshInstance3D.new()
			var box := BoxMesh.new()
			if kind == "river":
				box.size = Vector3(CELL_M + 0.06, 0.16, CELL_M - 0.08)
				tile.position = _cell_to_world(cell, -0.18)
				tile.material_override = river_mat
			else:
				box.size = Vector3(CELL_M + 0.02, 0.30, CELL_M + 0.02)
				tile.position = _cell_to_world(cell, -0.08)
				match kind:
					"bridge":
						tile.material_override = road_mat_a
					"office":
						tile.material_override = office_mat
					"road":
						tile.material_override = road_mat_a if (gx + gy) % 2 == 0 else road_mat_b
					_:
						tile.material_override = grass_mat
			tile.mesh = box
			terrain_root.add_child(tile)

			if kind == "bridge":
				_add_stone_bridge(cell)

	# 河道南北青石驳岸线
	var curb_mat := StandardMaterial3D.new()
	curb_mat.albedo_color = Color("968e7e")
	curb_mat.roughness = 0.90
	curb_mat.metallic_specular = 0.08
	for side_z: float in [-0.5, 0.5]:
		var z_world: float = (float(RIVER_ROW) - 4.0 + side_z) * CELL_M
		var curb := MeshInstance3D.new()
		var cmesh := BoxMesh.new()
		cmesh.size = Vector3(GRID_N * CELL_M + 0.2, 0.36, 0.46)
		curb.mesh = cmesh
		curb.position = Vector3(0.0, -0.02, z_world)
		curb.material_override = curb_mat
		terrain_root.add_child(curb)

	# 沙盘外圈素雅青石台沿
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color("8c7d66")
	rim_mat.roughness = 0.88
	rim_mat.metallic_specular = 0.1
	for edge in [
		[Vector3(0.0, 0.06, -HALF_EXTENT - 0.35), Vector3(GRID_N * CELL_M + 1.2, 0.28, 0.6)],
		[Vector3(0.0, 0.06, HALF_EXTENT + 0.35), Vector3(GRID_N * CELL_M + 1.2, 0.28, 0.6)],
		[Vector3(-HALF_EXTENT - 0.35, 0.06, 0.0), Vector3(0.6, 0.28, GRID_N * CELL_M + 1.2)],
		[Vector3(HALF_EXTENT + 0.35, 0.06, 0.0), Vector3(0.6, 0.28, GRID_N * CELL_M + 1.2)],
	]:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = edge[1]
		bar.mesh = bm
		bar.position = edge[0]
		bar.material_override = rim_mat
		terrain_root.add_child(bar)

	# 沙盘四角点缀低矮江南松石，增强自然古韵（完全位于可建格外）
	_add_corner_foliage()


func _add_corner_foliage() -> void:
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color("5c4836")
	trunk_mat.roughness = 0.95
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color("44643c")
	leaf_mat.roughness = 0.92
	leaf_mat.metallic_specular = 0.05
	var spots := [
		Vector3(-HALF_EXTENT - 2.4, -0.4, -HALF_EXTENT - 1.2),
		Vector3(HALF_EXTENT + 2.2, -0.4, -HALF_EXTENT - 1.4),
		Vector3(-HALF_EXTENT - 2.2, -0.4, HALF_EXTENT + 1.6),
		Vector3(HALF_EXTENT + 2.5, -0.4, HALF_EXTENT + 1.2),
	]
	for p in spots:
		var tree := Node3D.new()
		tree.position = p
		terrain_root.add_child(tree)
		var trunk := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.top_radius = 0.22
		tc.bottom_radius = 0.32
		tc.height = 2.6
		trunk.mesh = tc
		trunk.position.y = 1.3
		trunk.material_override = trunk_mat
		tree.add_child(trunk)
		var crown := MeshInstance3D.new()
		var cs := SphereMesh.new()
		cs.radius = 1.65
		cs.height = 2.4
		crown.mesh = cs
		crown.position.y = 3.1
		crown.material_override = leaf_mat
		tree.add_child(crown)


func _add_stone_bridge(cell: Vector2i) -> void:
	var root := Node3D.new()
	root.position = _cell_to_world(cell, 0.0)
	terrain_root.add_child(root)
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color("a39884")
	stone_mat.roughness = 0.93
	stone_mat.metallic_specular = 0.05
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(CELL_M * 0.76, 0.34, CELL_M + 0.4)
	deck.mesh = dm
	deck.position = Vector3(0.0, 0.22, 0.0)
	deck.material_override = stone_mat
	root.add_child(deck)
	for sx: float in [-CELL_M * 0.35, CELL_M * 0.35]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.26, 0.78, CELL_M + 0.2)
		rail.mesh = rm
		rail.position = Vector3(sx, 0.62, 0.0)
		rail.material_override = stone_mat
		root.add_child(rail)


func _place_weaving_office() -> void:
	var rec := {"id": "office", "label": "官营织造署", "origin": Vector2i(4, 1), "progress": 0.0, "crop": "", "node": null, "label_node": null}
	var root := Node3D.new()
	root.name = "WeavingOffice2x2"
	var center := (_cell_to_world(Vector2i(4, 1)) + _cell_to_world(Vector2i(5, 2))) * 0.5
	root.position = Vector3(center.x, 0.08, center.z)
	buildings_root.add_child(root)

	if kit_nodes.has("Kit_Yamen"):
		var model := (kit_nodes["Kit_Yamen"] as Node3D).duplicate() as Node3D
		model.visible = true
		model.scale = Vector3.ONE * 1.06
		root.add_child(model)
	else:
		root.add_child(_make_fallback_box(Color("9e392f"), 11.0, 5.5))

	var lantern_mat := StandardMaterial3D.new()
	lantern_mat.albedo_color = Color("b53428")
	lantern_mat.emission_enabled = true
	lantern_mat.emission = Color("e86f3a")
	lantern_mat.emission_energy_multiplier = 0.85
	for lx: float in [-3.2, 3.2]:
		var l := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.38
		l.mesh = sm
		l.position = Vector3(lx, 2.7, 5.9)
		l.material_override = lantern_mat
		root.add_child(l)

	rec["node"] = root
	rec["label_node"] = _attach_3d_label(root, "官营织造署", 11.5, Color("fff3d4"))
	for c in OFFICE_CELLS:
		occupied[c] = rec


func _create_hover_cursor() -> void:
	hover_mesh = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(CELL_M - 0.25, CELL_M - 0.25)
	hover_mesh.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.90, 0.62, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	hover_mesh.material_override = mat
	hover_mesh.visible = false
	add_child(hover_mesh)


func _attach_3d_label(parent: Node3D, text: String, height: float, color: Color = Color("faf2dc")) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = Vector3(0.0, height, 0.0)
	lbl.font_size = 34
	lbl.pixel_size = 0.0135
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.modulate = color
	lbl.outline_modulate = Color("22302c")
	lbl.outline_size = 11
	parent.add_child(lbl)
	return lbl


func _make_fallback_box(col: Color, size_xz: float = 4.6, height: float = 3.2) -> Node3D:
	var root := Node3D.new()
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(size_xz, height, size_xz)
	m.mesh = b
	m.position.y = height * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	m.material_override = mat
	root.add_child(m)
	return root


func _spawn_building_visual(cell: Vector2i, b_id: String, crop: String = "cotton") -> Dictionary:
	var root := Node3D.new()
	root.name = "B_%s_%d_%d" % [b_id, cell.x, cell.y]
	root.position = _cell_to_world(cell, 0.08)
	buildings_root.add_child(root)

	var label_h := 6.0
	var crop_indicator: MeshInstance3D = null
	var model: Node3D = null

	match b_id:
		"waterwheel":
			var ps := load(BAIFU_SCENE) as PackedScene
			if ps:
				model = ps.instantiate() as Node3D
				model.set("town_detail", true)
				model.set("dynamic_lights", false)
				model.scale = Vector3.ONE * 0.53
				model.position.y = 0.25
				if cell.y == RIVER_ROW + 1:
					model.rotation.y = PI
				root.add_child(model)
				if model.has_method("set_active"):
					model.call("set_active", true)
				if model.has_method("set_illumination"):
					model.call("set_illumination", 0.22, false)
			label_h = 6.0
		"silk_market":
			var ps := load(YUDENG_SCENE) as PackedScene
			if ps:
				model = ps.instantiate() as Node3D
				model.set("town_detail", true)
				model.set("dynamic_lights", false)
				model.scale = Vector3.ONE * 0.54
				model.position.y = 0.25
				root.add_child(model)
				if model.has_method("set_active"):
					model.call("set_active", true)
				if model.has_method("set_illumination"):
					model.call("set_illumination", 0.35, false)
			label_h = 7.6
		"embroidery_tailor":
			var ps := load(TAILOR_GLB) as PackedScene
			if ps:
				model = ps.instantiate() as Node3D
				model.scale = Vector3.ONE * 1.02
				root.add_child(model)
			label_h = 6.5
		"grain_field":
			if kit_nodes.has("Kit_Farm"):
				model = (kit_nodes["Kit_Farm"] as Node3D).duplicate() as Node3D
				model.visible = true
				model.scale = Vector3.ONE * 0.56
				root.add_child(model)
			var wheat_mat := StandardMaterial3D.new()
			wheat_mat.albedo_color = Color("c5973b")
			wheat_mat.roughness = 0.92
			wheat_mat.metallic_specular = 0.05
			for row_i in range(-1, 2):
				var strip := MeshInstance3D.new()
				var sm := BoxMesh.new()
				sm.size = Vector3(4.5, 0.5, 0.72)
				strip.mesh = sm
				strip.position = Vector3(0.0, 0.50, float(row_i) * 1.35)
				strip.material_override = wheat_mat
				root.add_child(strip)
			label_h = 4.4
		"mill":
			if kit_nodes.has("Kit_Granary"):
				model = (kit_nodes["Kit_Granary"] as Node3D).duplicate() as Node3D
				model.visible = true
				model.scale = Vector3.ONE * 0.54
				root.add_child(model)
			var wheel_pivot := Node3D.new()
			wheel_pivot.position = Vector3(2.4, 1.8, 0.0)
			root.add_child(wheel_pivot)
			var wmat := StandardMaterial3D.new()
			wmat.albedo_color = Color("6b4b2e")
			wmat.roughness = 0.9
			var rim := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 1.2
			cm.bottom_radius = 1.2
			cm.height = 0.32
			rim.mesh = cm
			rim.rotation.z = PI * 0.5
			rim.material_override = wmat
			wheel_pivot.add_child(rim)
			for spoke_i in range(4):
				var spoke := MeshInstance3D.new()
				var sb := BoxMesh.new()
				sb.size = Vector3(0.42, 2.55, 0.20)
				spoke.mesh = sb
				spoke.rotation.x = float(spoke_i) * PI * 0.25
				spoke.material_override = wmat
				wheel_pivot.add_child(spoke)
			spinning_wheels.append({"node": wheel_pivot, "cell": cell})
			label_h = 7.2
		"residence":
			if kit_nodes.has("Kit_Residence"):
				model = (kit_nodes["Kit_Residence"] as Node3D).duplicate() as Node3D
				model.visible = true
				model.scale = Vector3.ONE * 0.55
				root.add_child(model)
			label_h = 6.2
		"farm":
			if kit_nodes.has("Kit_Farm"):
				model = (kit_nodes["Kit_Farm"] as Node3D).duplicate() as Node3D
				model.visible = true
				model.scale = Vector3.ONE * 0.56
				root.add_child(model)
			crop_indicator = MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = Vector3(3.7, 0.42, 2.5)
			crop_indicator.mesh = cb
			crop_indicator.position = Vector3(0.0, 0.40, 0.0)
			var cmat := StandardMaterial3D.new()
			cmat.albedo_color = CROP_COLORS.get(crop, Color("e2dbc9"))
			cmat.roughness = 0.92
			crop_indicator.material_override = cmat
			root.add_child(crop_indicator)
			label_h = 4.4
		"silk_wash":
			if kit_nodes.has("Kit_Well"):
				model = (kit_nodes["Kit_Well"] as Node3D).duplicate() as Node3D
				model.visible = true
				model.scale = Vector3.ONE * 0.56
				root.add_child(model)
			label_h = 5.6
		"dye_workshop":
			if kit_nodes.has("Kit_Workshop"):
				model = (kit_nodes["Kit_Workshop"] as Node3D).duplicate() as Node3D
				model.visible = true
				model.scale = Vector3.ONE * 0.55
				root.add_child(model)
			var dye_cols := [Color("9c342d"), Color("2f576e"), Color("3e6949")]
			for di in range(3):
				var cloth := MeshInstance3D.new()
				var cbm := BoxMesh.new()
				cbm.size = Vector3(0.72, 1.45, 0.16)
				cloth.mesh = cbm
				cloth.position = Vector3(-1.25 + float(di) * 1.25, 1.05, 2.65)
				var dm := StandardMaterial3D.new()
				dm.albedo_color = dye_cols[di]
				dm.roughness = 0.88
				cloth.material_override = dm
				root.add_child(cloth)
			label_h = 6.2
		"loom":
			if kit_nodes.has("Kit_Workshop"):
				model = (kit_nodes["Kit_Workshop"] as Node3D).duplicate() as Node3D
				model.visible = true
				model.scale = Vector3.ONE * 0.55
				root.add_child(model)
			label_h = 6.2
		"jacquard_loom":
			if kit_nodes.has("Kit_Pagoda"):
				model = (kit_nodes["Kit_Pagoda"] as Node3D).duplicate() as Node3D
				model.visible = true
				model.scale = Vector3.ONE * 0.44
				root.add_child(model)
			label_h = 9.8

	if model == null:
		root.add_child(_make_fallback_box(Color("9d7750")))

	var spec: Dictionary = building_specs_by_id.get(b_id, {})
	var lbl := _attach_3d_label(root, String(spec.get("label", b_id)), label_h)
	return {"node": root, "label_node": lbl, "crop_indicator": crop_indicator}


# === 帧更新与输入交互 ===

func _process(delta: float) -> void:
	_handle_keyboard_pan(delta)
	_animate_world(delta)

	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and toast_panel:
			toast_panel.visible = false

	if paused or game_over:
		return

	var dt := delta * time_speed
	era_elapsed += dt
	season_timer += dt

	_process_production(dt)
	_process_court_timer(dt)
	_process_civilian_timers(dt)
	_check_phase_progression()
	_check_era_goals()

	if season_timer >= SEASON_SECONDS:
		season_timer -= SEASON_SECONDS
		_settle_season()

	var era: Dictionary = ERAS[era_index]
	if era_elapsed >= float(era["duration"]):
		if era_index < ERAS.size() - 1:
			_enter_era(era_index + 1, true)
		else:
			_finish_game("万历十年御览总评")

	_refresh_all_ui()


func _handle_keyboard_pan(delta: float) -> void:
	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move.x += 1.0
	if move.length_squared() > 0.0:
		move = move.normalized()
		var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
		var forward := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
		cam_target += (right * move.x - forward * move.y) * 28.0 * delta
		cam_target.x = clampf(cam_target.x, -26.0, 26.0)
		cam_target.z = clampf(cam_target.z, -26.0, 26.0)
		_update_camera()
	if Input.is_key_pressed(KEY_Q):
		cam_yaw -= 1.2 * delta
		_update_camera()
	if Input.is_key_pressed(KEY_E):
		cam_yaw += 1.2 * delta
		_update_camera()


func _animate_world(delta: float) -> void:
	var active_wheels: Array[Dictionary] = []
	for item in spinning_wheels:
		var node: Node3D = item.get("node")
		if not is_instance_valid(node):
			continue
		var c: Vector2i = item.get("cell", Vector2i(-1, -1))
		var spd := 2.6 if _has_water_bonus(c) else 1.2
		if not paused and not game_over:
			node.rotation.x += delta * spd * time_speed
		active_wheels.append(item)
	spinning_wheels = active_wheels

	var alive_walkers: Array[Dictionary] = []
	for w in walkers:
		var n: Node3D = w["node"]
		if not is_instance_valid(n):
			continue
		w["t"] = float(w["t"]) + delta * 0.35
		var t := float(w["t"])
		n.position = (w["from"] as Vector3).lerp(w["to"] as Vector3, minf(1.0, t))
		n.position.y = 0.7 + absf(sin(t * 14.0)) * 0.25
		if t >= 1.0:
			n.queue_free()
		else:
			alive_walkers.append(w)
	walkers = alive_walkers


func _unhandled_input(event: InputEvent) -> void:
	if desk_modal and desk_modal.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			desk_modal.visible = false
		return
	if warehouse_modal and warehouse_modal.visible:
		if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.keycode == KEY_I):
			warehouse_modal.visible = false
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.ctrl_pressed and ke.shift_pressed:
			if ke.keycode == KEY_1: _enter_era(0, true); return
			if ke.keycode == KEY_2: _enter_era(1, true); return
			if ke.keycode == KEY_3: _enter_era(2, true); return
			if ke.keycode == KEY_F:
				grain = 0.0
				_settle_season()
				_refresh_all_ui()
				return
		match ke.keycode:
			KEY_SPACE:
				paused = not paused
				_refresh_all_ui()
			KEY_P:
				is_ortho = not is_ortho
				_update_camera()
				_refresh_all_ui()
			KEY_I:
				_open_warehouse_modal("all")
			KEY_R:
				cam_target = Vector3(0.0, 0.5, 1.5)
				cam_yaw = deg_to_rad(45.0)
				cam_pitch = deg_to_rad(33.5)
				cam_ortho_size = 52.0
				cam_persp_dist = 66.0
				_update_camera()

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			cam_ortho_size = clampf(cam_ortho_size - 4.0, 22.0, 74.0)
			cam_persp_dist = clampf(cam_persp_dist - 5.0, 28.0, 105.0)
			_update_camera()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			cam_ortho_size = clampf(cam_ortho_size + 4.0, 22.0, 74.0)
			cam_persp_dist = clampf(cam_persp_dist + 5.0, 28.0, 105.0)
			_update_camera()
		elif mb.button_index == MOUSE_BUTTON_MIDDLE or (mb.button_index == MOUSE_BUTTON_RIGHT and not mb.shift_pressed):
			if mb.pressed:
				last_mouse = mb.position
				dragging_pan = true
			else:
				var moved := mb.position.distance_to(last_mouse)
				dragging_pan = false
				if mb.button_index == MOUSE_BUTTON_RIGHT and moved < 5.0:
					var cell := _raycast_cell(mb.position)
					if _in_grid(cell) and occupied.has(cell):
						_demolish_at(cell)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.shift_pressed:
			dragging_orbit = mb.pressed
			last_mouse = mb.position
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var cell := _raycast_cell(mb.position)
			if _in_grid(cell):
				_on_cell_clicked(cell)

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if dragging_orbit:
			cam_yaw -= mm.relative.x * 0.008
			cam_pitch = clampf(cam_pitch + mm.relative.y * 0.006, deg_to_rad(22.0), deg_to_rad(65.0))
			_update_camera()
		elif dragging_pan:
			var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
			var forward := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
			var scale := cam_ortho_size * 0.0018 if is_ortho else cam_persp_dist * 0.0014
			cam_target += (-right * mm.relative.x - forward * mm.relative.y) * scale
			cam_target.x = clampf(cam_target.x, -26.0, 26.0)
			cam_target.z = clampf(cam_target.z, -26.0, 26.0)
			_update_camera()
		else:
			_update_hover(mm.position)


func _raycast_cell(screen_pos: Vector2) -> Vector2i:
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return Vector2i(-1, -1)
	var t := -origin.y / dir.y
	if t < 0.0:
		return Vector2i(-1, -1)
	return _world_to_cell(origin + dir * t)


func _update_hover(screen_pos: Vector2) -> void:
	var cell := _raycast_cell(screen_pos)
	if cell == hover_cell:
		return
	hover_cell = cell
	_clear_children(preview_glow_root)
	if not _in_grid(cell):
		hover_mesh.visible = false
		return
	hover_mesh.visible = true
	hover_mesh.position = _cell_to_world(cell, 0.12)
	var mat := hover_mesh.material_override as StandardMaterial3D
	if demolish_mode:
		mat.albedo_color = Color(0.82, 0.25, 0.20, 0.45)
		return
	var check := _can_place(cell, selected_build_id)
	mat.albedo_color = Color(0.86, 0.89, 0.56, 0.42) if bool(check["ok"]) else Color(0.82, 0.28, 0.22, 0.42)
	if selected_build_id == "waterwheel" and bool(check["ok"]):
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				if absi(dx) + absi(dy) <= 2 and not (dx == 0 and dy == 0):
					var nc := cell + Vector2i(dx, dy)
					if _in_grid(nc) and _cell_kind(nc) == "buildable":
						_spawn_glow_tile(preview_glow_root, nc, Color(0.24, 0.65, 0.66, 0.30))


# === 建造、升级、拆除与点击交互 ===

func _can_place(cell: Vector2i, b_id: String) -> Dictionary:
	if not _in_grid(cell):
		return {"ok": false, "reason": "超出 9×9 坊市边界"}
	var spec: Dictionary = building_specs_by_id.get(b_id, {})
	if spec.is_empty():
		return {"ok": false, "reason": "未知建筑"}
	if int(spec["phase"]) > current_phase:
		return {"ok": false, "reason": "第 %d 阶工艺尚未解锁" % int(spec["phase"])}
	if b_id == "jacquard_loom":
		if occupied.has(cell) and String(occupied[cell]["id"]) == "loom":
			return {"ok": true, "reason": ""}
		return {"ok": false, "reason": "请点击已建成的「织机坊」进行升级"}
	var kind := _cell_kind(cell)
	if kind != "buildable":
		return {"ok": false, "reason": "此处为河道/石桥/官道/官署，不可建造"}
	if occupied.has(cell):
		return {"ok": false, "reason": "该地块已有建筑"}
	if b_id == "waterwheel" and not (cell.y == RIVER_ROW - 1 or cell.y == RIVER_ROW + 1):
		return {"ok": false, "reason": "白浮活水车必须紧邻河岸（北岸或南岸首排）建造"}
	return {"ok": true, "reason": ""}


func _on_cell_clicked(cell: Vector2i) -> void:
	if demolish_mode:
		_demolish_at(cell)
		return
	if occupied.has(cell):
		var rec: Dictionary = occupied[cell]
		var rec_id := String(rec["id"])
		if rec_id == "office":
			_open_court_desk()
			return
		if selected_build_id == "jacquard_loom" and rec_id == "loom":
			_upgrade_to_jacquard(cell)
			return
		if rec_id == "farm":
			_cycle_farm_crop(cell)
			return
		_toast("已选中【%s】%s（右键可拆除）" % [String(rec["label"]), " · 享受活水加成" if _has_water_bonus(cell) else ""])
		return
	_build_at(cell, selected_build_id)


func _build_at(cell: Vector2i, b_id: String) -> bool:
	if silver < 0.0:
		_toast("【库银亏空】赤字期间禁止新建建筑，请先售卖民间成衣回血！", COL_CINNABAR)
		return false
	var check := _can_place(cell, b_id)
	if not bool(check["ok"]):
		_toast(String(check["reason"]), COL_CINNABAR)
		return false
	if b_id == "jacquard_loom":
		return _upgrade_to_jacquard(cell)

	var spec: Dictionary = building_specs_by_id[b_id]
	var cost := float(spec["cost"])
	var req_workers := int(spec["workers"])
	if silver < cost:
		_toast("库银不足！建造【%s】需要 %d 两。" % [String(spec["label"]), roundi(cost)], COL_CINNABAR)
		return false

	silver -= cost
	var crop := "cotton"
	var vis := _spawn_building_visual(cell, b_id, crop)
	var rec := {
		"id": b_id, "label": String(spec["label"]), "origin": cell,
		"progress": 0.0, "crop": crop,
		"node": vis["node"], "label_node": vis["label_node"], "crop_indicator": vis["crop_indicator"],
		"active": true,
	}
	occupied[cell] = rec
	if b_id == "residence":
		artisan_capacity += 2
		_toast("建成【匠户四合院】！匠人席位 +2（余粮充盈时自动吸引良匠入籍）。", COL_TEAL)
	else:
		var msg := "建成【%s】（-%d 两）。" % [String(spec["label"]), roundi(cost)]
		if req_workers > 0 and _recalc_assigned_artisans() < req_workers:
			msg += "（空闲匠人不足，粮足扩编后自动上岗）"
		_toast(msg, COL_INK)

	if b_id == "waterwheel":
		_refresh_water_glows()
	_recalc_building_staffing()
	_refresh_all_ui()
	return true


func _upgrade_to_jacquard(cell: Vector2i) -> bool:
	if not occupied.has(cell) or String(occupied[cell]["id"]) != "loom":
		_toast("请点击已建的织机坊进行花楼升级。", COL_CINNABAR)
		return false
	if current_phase < 4:
		_toast("第 4 阶（万历）方可升级花楼提花坊！", COL_CINNABAR)
		return false
	if silver < 60.0:
		_toast("升级花楼提花坊需要 60 两库银。", COL_CINNABAR)
		return false
	silver -= 60.0
	var old_node: Node3D = occupied[cell].get("node")
	if is_instance_valid(old_node):
		old_node.queue_free()
	var vis := _spawn_building_visual(cell, "jacquard_loom")
	occupied[cell]["id"] = "jacquard_loom"
	occupied[cell]["label"] = "花楼提花坊"
	occupied[cell]["progress"] = 0.0
	occupied[cell]["node"] = vis["node"]
	occupied[cell]["label_node"] = vis["label_node"]
	_recalc_building_staffing()
	_toast("升级【花楼提花坊】成功！强制需挽花工+织手双人协同。", COL_GOLD)
	_refresh_all_ui()
	return true


func _demolish_at(cell: Vector2i) -> void:
	if not occupied.has(cell):
		return
	var rec: Dictionary = occupied[cell]
	var b_id := String(rec["id"])
	if b_id == "office":
		_toast("官营织造署为朝廷钦定衙署，不可拆除。", COL_CINNABAR)
		return
	var spec: Dictionary = building_specs_by_id.get(b_id, {})
	var refund := roundf(float(spec.get("cost", 0.0)) * 0.5)
	silver += refund
	if b_id == "residence":
		artisan_capacity = maxi(3, artisan_capacity - 2)
		artisans = mini(artisans, artisan_capacity)
	var node: Node3D = rec.get("node")
	if is_instance_valid(node):
		node.queue_free()
	occupied.erase(cell)
	if b_id == "waterwheel":
		_refresh_water_glows()
	_recalc_building_staffing()
	_toast("已拆除【%s】，折返银 %d 两。" % [String(rec["label"]), roundi(refund)], COL_INK)
	_refresh_all_ui()


func _cycle_farm_crop(cell: Vector2i) -> void:
	var rec: Dictionary = occupied[cell]
	var options: Array[String] = ["cotton", "ramie"]
	if current_phase >= 2:
		options.append("plant_dye")
	if current_phase >= 3:
		options.append("silkworm")
	var idx := options.find(String(rec["crop"]))
	var next_crop := options[(idx + 1) % options.size()]
	rec["crop"] = next_crop
	var ind: MeshInstance3D = rec.get("crop_indicator")
	if is_instance_valid(ind) and ind.material_override is StandardMaterial3D:
		(ind.material_override as StandardMaterial3D).albedo_color = CROP_COLORS.get(next_crop, Color.WHITE)
	_toast("桑棉染料圃切换种植：【%s】" % String(RES_NAMES.get(next_crop, next_crop)), COL_TEAL)
	_recalc_building_staffing()


# === 活水加成（白浮活水润坊） ===

func _has_water_bonus(cell: Vector2i) -> bool:
	for k in occupied:
		var rec: Dictionary = occupied[k]
		if String(rec["id"]) == "waterwheel":
			var wc: Vector2i = rec["origin"]
			if absi(cell.x - wc.x) + absi(cell.y - wc.y) <= 2:
				return true
	return false


func _refresh_water_glows() -> void:
	_clear_children(glow_root)
	var lit: Dictionary = {}
	for k in occupied:
		var rec: Dictionary = occupied[k]
		if String(rec["id"]) != "waterwheel":
			continue
		var wc: Vector2i = rec["origin"]
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				if absi(dx) + absi(dy) <= 2 and not (dx == 0 and dy == 0):
					var nc := wc + Vector2i(dx, dy)
					if _in_grid(nc) and _cell_kind(nc) == "buildable" and not lit.has(nc):
						lit[nc] = true
						_spawn_glow_tile(glow_root, nc, Color(0.20, 0.56, 0.56, 0.22))


func _spawn_glow_tile(parent: Node3D, cell: Vector2i, col: Color) -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(CELL_M - 0.45, CELL_M - 0.45)
	m.mesh = p
	m.position = _cell_to_world(cell, 0.09)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	parent.add_child(m)


# === 匠人排班与生产循环 ===

func _effective_artisans() -> int:
	return maxi(0, artisans - conscripted_artisans)


func _recalc_assigned_artisans() -> int:
	return _effective_artisans() - assigned_artisans


func _recalc_building_staffing() -> void:
	var avail := _effective_artisans()
	assigned_artisans = 0
	var ordered: Array[Vector2i] = []
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if String(rec["id"]) == "office" or cell != rec["origin"]:
			continue
		ordered.append(cell)
	ordered.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _staff_priority(String(occupied[a]["id"])) < _staff_priority(String(occupied[b]["id"]))
	)
	for cell in ordered:
		var rec: Dictionary = occupied[cell]
		var b_id := String(rec["id"])
		var spec: Dictionary = building_specs_by_id.get(b_id, {})
		var req := int(spec.get("workers", 0))
		if req == 0:
			rec["active"] = true
		elif avail >= req:
			avail -= req
			assigned_artisans += req
			rec["active"] = true
		else:
			rec["active"] = false
		_update_building_label(cell, rec)


func _staff_priority(b_id: String) -> int:
	match b_id:
		"grain_field": return 1
		"mill": return 2
		"farm": return 3
		"silk_wash": return 4
		"dye_workshop": return 5
		"loom": return 6
		"embroidery_tailor": return 7
		"jacquard_loom": return 8
		_: return 9


func _update_building_label(cell: Vector2i, rec: Dictionary) -> void:
	var lbl: Label3D = rec.get("label_node")
	if not is_instance_valid(lbl):
		return
	var b_id := String(rec["id"])
	var title := String(rec["label"])
	if b_id == "farm":
		title += "·%s" % String(RES_NAMES.get(String(rec["crop"]), "棉"))
	if not bool(rec.get("active", true)):
		lbl.text = "%s [缺匠]" % title
		lbl.modulate = Color("ffb3a6")
		return
	if _has_water_bonus(cell) and b_id in ["grain_field", "farm", "mill", "silk_wash", "dye_workshop"]:
		lbl.text = "%s · 活水" % title
		lbl.modulate = Color("ccf5ee")
	else:
		lbl.text = title
		lbl.modulate = Color("faf2dc")


func _exam_speed_mult() -> float:
	if court_exam >= 80.0:
		return 1.15 # 上等考成：朝廷褒奖、匠心振奋，产速 +15%
	elif court_exam < 50.0:
		return 0.85 # 严督考成：御史掣肘、工期紧迫，产速 -15%
	return 1.0


func _exam_court_payout_mult() -> float:
	if court_exam >= 80.0:
		return 1.20
	elif court_exam < 50.0:
		return 0.90
	return 1.0


func _exam_civil_payout_mult() -> float:
	if court_exam >= 80.0:
		return 1.10 # 官局美誉传扬坊间，民单溢价 +10%
	elif court_exam < 50.0:
		return 0.88 # 官声受损，坊间压价 -12%
	return 1.0


func _exam_buff_desc() -> String:
	if court_exam >= 80.0:
		return "上等嘉许：产速+15% · 官银+20% · 民价+10%"
	elif court_exam < 50.0:
		return "严督掣肘：产速-15% · 官限-15% · 民价-12%"
	return "称职督造：产速/拨银正常基准"


func _global_speed_mult() -> float:
	var mult := _exam_speed_mult()
	if silver < 0.0: mult *= 0.70
	if grain_status == "tight": mult *= 0.85
	elif grain_status == "famine": mult *= 0.70
	if strike_debuff_seasons > 0: mult *= 0.50
	if order_fail_debuff_seasons > 0: mult *= 0.80
	return mult


func _process_production(dt: float) -> void:
	var global_mult := _global_speed_mult()
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		var b_id := String(rec["id"])
		if b_id == "office" or cell != rec["origin"] or not bool(rec.get("active", true)):
			continue
		var spec: Dictionary = building_specs_by_id.get(b_id, {})
		var cycle := float(spec.get("cycle", 0.0))
		if cycle <= 0.0:
			continue
		var local_mult := global_mult
		var has_water := _has_water_bonus(cell)
		match b_id:
			"grain_field":
				if has_water: local_mult *= 1.25
				if unlocked_abilities.has("military_farm"): local_mult *= 1.25
			"mill":
				if has_water: local_mult *= 1.30
				if unlocked_abilities.has("baifu_flow"): local_mult *= 1.20
				if unlocked_abilities.has("military_farm"): local_mult *= 1.25
			"farm":
				if has_water: local_mult *= 1.25
				if unlocked_abilities.has("rush_shift"): local_mult *= 1.30
			"dye_workshop":
				if has_water: local_mult *= 1.25
				if unlocked_abilities.has("baifu_flow"): local_mult *= 1.20
			"silk_wash":
				if unlocked_abilities.has("baifu_flow"): local_mult *= 1.20
			"loom":
				if unlocked_abilities.has("rush_shift"): local_mult *= 1.30

		rec["progress"] = float(rec["progress"]) + dt * local_mult
		if float(rec["progress"]) >= cycle:
			rec["progress"] = fmod(float(rec["progress"]), cycle)
			_produce_cycle(b_id, rec, cell, has_water)


func _produce_cycle(b_id: String, rec: Dictionary, _cell: Vector2i, has_water: bool) -> void:
	match b_id:
		"grain_field":
			inv["raw_grain"] = int(inv["raw_grain"]) + 2
		"mill":
			if int(inv["raw_grain"]) >= 2:
				inv["raw_grain"] = int(inv["raw_grain"]) - 2
				grain += 3.0
		"farm":
			var crop := String(rec["crop"])
			inv[crop] = int(inv.get(crop, 0)) + 1
		"silk_wash":
			if int(inv["silkworm"]) >= 1:
				inv["silkworm"] -= 1
				inv["raw_silk"] += 1
				base_quality = maxf(base_quality, minf(100.0, 60.0 + 15.0 + (15.0 if has_water else 0.0)))
		"dye_workshop":
			if int(inv["plain_cloth"]) >= 1 and int(inv["plant_dye"]) >= 1:
				inv["plain_cloth"] -= 1
				inv["plant_dye"] -= 1
				_consume_fabric_stock({}, "plain_cloth")
				var dye_cycle: String = ["blue", "green", "brown", "crimson", "deep_purple"][season_count % 5]
				var jq_cycle: String = ["none", "cloud", "small_lotus"][season_count % 3]
				_add_fabric_stock({"material": "cotton", "weave": "luo", "jacquard": jq_cycle, "dye": dye_cycle, "embroidery": "none"}, 1, roundi(base_quality + (15.0 if has_water else 0.0)), "colored_cloth")
				if has_water:
					base_quality = maxf(base_quality, 75.0)
		"loom":
			if current_phase >= 3 and int(inv["raw_silk"]) >= 1 and int(inv["plant_dye"]) >= 1:
				inv["raw_silk"] -= 1
				inv["plant_dye"] -= 1
				var silk_spec := {"material": "silk", "weave": "luo" if era_index == 1 else "juan", "jacquard": "sea_cliff" if era_index == 1 else "cloud", "dye": "black" if era_index == 1 else ("crimson" if season_count % 2 == 0 else "blue"), "embroidery": "none"}
				_add_fabric_stock(silk_spec, 1, roundi(base_quality + 6.0), "robe_fabric")
			elif int(inv["cotton"]) >= 1:
				inv["cotton"] -= 1
				_add_fabric_stock({"material": "cotton", "weave": "juan", "jacquard": "none", "dye": "plain", "embroidery": "none"}, 1, roundi(base_quality), "plain_cloth")
			elif int(inv["ramie"]) >= 1:
				inv["ramie"] -= 1
				_add_fabric_stock({"material": "ramie", "weave": "juan", "jacquard": "none", "dye": "brown" if era_index == 1 else "plain", "embroidery": "none"}, 1, roundi(base_quality), "plain_cloth")
		"jacquard_loom":
			if int(inv["raw_silk"]) >= 2 and int(inv["plant_dye"]) >= 1:
				inv["raw_silk"] -= 2
				inv["plant_dye"] -= 1
				var bonus := 10.0 + (15.0 if unlocked_abilities.has("kaocheng_craft") else 0.0)
				base_quality = minf(100.0, maxf(base_quality, 75.0 + bonus))
				if int(inv["gold_thread"]) >= 1:
					inv["gold_thread"] -= 1
					var jin_spec := {"material": "silk", "weave": "jin", "jacquard": "sea_cliff" if season_count % 2 == 0 else "cloud", "dye": "deep_purple" if season_count % 2 == 0 else "crimson", "embroidery": "embroidered_cloud" if season_count % 2 == 0 else "embroidered_crane"}
					_add_fabric_stock(jin_spec, 1, roundi(base_quality), "gold_brocade")
				else:
					_add_fabric_stock({"material": "silk", "weave": "luo", "jacquard": "branch_flower", "dye": "deep_purple", "embroidery": "embroidered_peony"}, 1, roundi(base_quality), "robe_fabric")
		"embroidery_tailor":
			if current_phase >= 3 and int(inv["raw_silk"]) >= 1 and int(inv["plant_dye"]) >= 1:
				inv["raw_silk"] -= 1
				inv["plant_dye"] -= 1
				if current_phase >= 4 and int(inv["gold_thread"]) >= 1 and int(inv["gold_badge"]) < 2:
					inv["gold_thread"] -= 1
					inv["gold_badge"] += 1
				else:
					inv["badge"] += 1


# === 核心季结：粮匠联动（增员 / 灶冷釜冰 / 匠人出逃 / 恶性事件） ===

func _season_grain_need() -> float:
	return float(artisans) * 2.0


func _estimated_season_grain_prod() -> float:
	var fields := 0.0
	var mills := 0.0
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if cell != rec["origin"] or not bool(rec.get("active", true)):
			continue
		var has_w := _has_water_bonus(cell)
		if String(rec["id"]) == "grain_field":
			fields += 6.0 * (1.25 if has_w else 1.0)
		elif String(rec["id"]) == "mill":
			mills += 9.0 * (1.30 if has_w else 1.0)
	return minf(fields * 1.5, mills)


func _settle_season() -> void:
	season_count += 1
	if strike_debuff_seasons > 0: strike_debuff_seasons -= 1
	if order_fail_debuff_seasons > 0: order_fail_debuff_seasons -= 1
	if market_penalty_seasons > 0: market_penalty_seasons -= 1
	if conscript_seasons > 0:
		conscript_seasons -= 1
		if conscript_seasons == 0:
			conscripted_artisans = 0

	var wage := float(artisans) * 2.0
	silver -= wage

	var need := _season_grain_need()
	if grain >= need:
		grain -= need
		consecutive_famine_seasons = 0
		if grain >= need * 1.5:
			grain_status = "abundant"
			if artisans < artisan_capacity:
				var gain := 2 if (grain >= need * 2.5 and artisan_capacity - artisans >= 2) else 1
				artisans += gain
				_spawn_walker(true, "良匠入籍 +%d" % gain)
				_toast("【仓廪充盈】余粮充足，吸引 %d 名良匠入籍投奔！（%d/%d）" % [gain, artisans, artisan_capacity], COL_TEAL)
			else:
				_toast("第 %d 季结算：工食银 -%d 两，口粮 -%d 份，仓廪安稳。" % [season_count, roundi(wage), roundi(need)], COL_INK)
		elif grain < need:
			grain_status = "tight"
			_toast("【灶冷釜冰】余粮不足下季口粮！已暂停增员且产速 -15%，速建磨坊或籴粮！", Color("9c6618"))
		else:
			grain_status = "abundant"
	else:
		grain = 0.0
		grain_status = "famine"
		consecutive_famine_seasons += 1
		if artisans > 0:
			artisans -= 1
			total_desertions += 1
			era_desertions += 1
			_spawn_walker(false, "断粮出逃 -1")
			_toast("【断粮危机 · 匠人出逃】官局无粮发饷，1 名匠人连夜出逃！（剩余 %d 人）" % artisans, COL_CINNABAR)

		if artisans <= 0:
			_recalc_building_staffing()
			_finish_game("【匠散局空 · 罢官去职】\n长期断粮导致在籍匠户逃亡殆尽，官营织造局彻底停摆，朝廷下旨革职查办！")
			return

		if consecutive_famine_seasons >= 2 or (total_desertions >= 2 and total_desertions % 2 == 0):
			strike_debuff_seasons = 1
			market_penalty_seasons = 1
			court_exam = maxf(0.0, court_exam - 15.0)
			_show_event_modal(
				"【恶性事件 · 匠户逃亡与罢工喧哗】",
				"因官局持续断粮、匠户接连出逃，余下匠人停机请愿喧哗，引来工部与巡城御史稽查问责！\n\n" +
				"• 全作坊罢工怠工：下季产速 -50%\n" +
				"• 御史参奏失职：考成 -15（当前 %d）\n" % roundi(court_exam) +
				"• 坊市信誉受损：下季民间礼仪订单槽位 -2\n\n" +
				"建议立即打开右侧【仓市】应急籴粮，或增建【稻麦良田 + 水力磨坊】稳住粮仓！",
				[{"label": "急筹粮饷，安抚匠户", "cb": func() -> void: pass}],
				COL_CINNABAR
			)
			if court_exam <= 0.0:
				_finish_game("【考成失期 · 罢官去职】\n粮荒激变匠户导致御史连番弹劾，考成归零，革职查办！")
				return

	# 时令风尚随季节流转演变
	if trend_seasons_left > 0:
		trend_seasons_left -= 1
	if trend_seasons_left <= 0:
		_rotate_market_trend()

	if era_index == 1 and not jingtai_refugee_triggered and era_elapsed >= 55.0:
		jingtai_refugee_triggered = true
		_trigger_jingtai_refugee_event()
	elif not modal_host.visible and season_count >= 2:
		_maybe_trigger_historical_event()

	_recalc_building_staffing()
	_refresh_civilian_orders()


func _rotate_market_trend() -> void:
	var pool: Array[String] = ["jiangnan_poetry", "bitter_winter", "canal_merchants"]
	if era_index == 1:
		pool = ["wartime_thrift", "bitter_winter", "canal_merchants"]
	elif era_index == 2:
		pool = ["canal_merchants", "jiangnan_poetry", "bitter_winter"]
	var next_id := pool[(season_count + era_index) % pool.size()]
	active_trend_id = next_id
	trend_seasons_left = 2
	var tr := CivilianMarketEngine.get_trend(active_trend_id)
	_toast("【风尚更易】%s：%s" % [String(tr["name"]), String(tr["desc"])], COL_GOLD)


func _maybe_trigger_historical_event() -> void:
	# 按时间与幕次触发意外事件/历史决议与紧急订单（单局每件最多触发一次）
	if era_index == 0 and season_count >= 2 and not triggered_events.has("snow_urgent"):
		triggered_events["snow_urgent"] = true
		_trigger_snow_urgent_event()
	elif era_index == 0 and season_count >= 4 and not triggered_events.has("purple_dye_shortage"):
		triggered_events["purple_dye_shortage"] = true
		_trigger_purple_dye_event()
	elif era_index == 1 and season_count >= 3 and not triggered_events.has("huishang_mixed_urgent"):
		triggered_events["huishang_mixed_urgent"] = true
		_trigger_huishang_urgent_event()
	elif season_count >= 3 and not triggered_events.has("libu_inspection"):
		triggered_events["libu_inspection"] = true
		_trigger_libu_inspection_event()


func _inject_urgent_civilian_order(order_dict: Dictionary) -> void:
	var ord := order_dict.duplicate(true)
	ord["kind"] = "civilian"
	ord["urgent"] = true
	ord["remaining"] = float(ord.get("duration", 80.0))
	ord["order_seed"] = int(season_count * 97 + civilian_sold_count * 13 + era_index * 31)
	civilian_orders.push_front(ord)
	_refresh_all_ui()


func _trigger_snow_urgent_event() -> void:
	active_trend_id = "bitter_winter"
	trend_seasons_left = 2
	var accept_winter := func() -> void:
		_inject_urgent_civilian_order({
			"title": "【急单】飞雪救急 · 军民冬袄",
			"desc": "大雪封道！十二户农家与八户军属急需厚实过冬棉袄或胖袄，切莫用奢华丝绸导致买不起价！",
			"customer_rank": "commoner",
			"clarity": "clear",
			"audience": [{"group": "farmer", "count": 12}, {"group": "military_kin", "count": 8}],
			"duration": 78.0,
			"penalty_silver": 20.0,
			"pref_form": "winter_cotton_ao",
			"pref_fabric": "plain_cloth",
			"pref_dye": "brown",
			"pref_trim": "black",
			"pref_pattern": "plain",
			"era_min": 0,
		})
		_toast("已承接【飞雪救急】冬衣急单，请速至右侧【民单】裁制交付！", COL_CINNABAR)
	var decline_winter := func() -> void:
		court_exam = maxf(0.0, court_exam - 4.0)
		_toast("已婉拒飞雪急单，考成 -4。", COL_GOLD)
	_show_event_modal(
		"【天象骤变 · 飞雪急制冬衣】",
		"京畿忽降早雪，寒风刺骨！里巷老户与戍边军属急凑 20 领冬衣急单，愿付高价但催交极紧：\n\n" +
		"• 客群：12 农夫 · 8 军户（切忌拿昂贵丝绸充数）\n" +
		"• 当前风尚转为「北风骤寒 · 急需冬衣」（棉袄/胖袄 +35%）",
		[
			{
				"label": "接下紧急冬衣批单（限时 78 秒，逾期罚 20 两）",
				"cb": accept_winter
			},
			{
				"label": "量力婉拒（免违约风险，但考成 -4）",
				"cb": decline_winter
			},
		],
		COL_TEAL
	)


func _trigger_purple_dye_event() -> void:
	var buy_dye := func() -> void:
		silver -= 16.0
		active_trend_id = "jiangnan_poetry"
		trend_seasons_left = 2
		inv["plant_dye"] = int(inv["plant_dye"]) + 2
		_toast("抢购紫草成功！获染料 +2，坊间盛行「尚紫崇云」风尚！", COL_GOLD)
	var save_silver := func() -> void:
		active_trend_id = "steady_market"
		trend_seasons_left = 1
		_toast("稳健保本，坊间风尚趋于平实。", COL_INK)
	_show_event_modal(
		"【江南紫草歉收 · 染坊风尚抉择】",
		"今年江南紫草减产，市面紫草深紫染料紧俏；恰逢秦淮诗会开幕，文人与名门争相求购深紫雅服：",
		[
			{
				"label": "重金从徽商抢购紫草（-16 两 → 尚紫崇云风尚 2 季，书生/闺秀溢价 +25%）",
				"disabled": silver < 16.0,
				"cb": buy_dye
			},
			{
				"label": "顺势简朴保本（不花银两，维持岁时平和）",
				"cb": save_silver
			},
		],
		COL_GOLD
	)


func _trigger_huishang_urgent_event() -> void:
	active_trend_id = "canal_merchants"
	trend_seasons_left = 2
	var accept_batch := func() -> void:
		_inject_urgent_civilian_order({
			"title": "【急单】漕运合单 · 书商农团裁",
			"desc": "船期只候半日！十位书生、九位徽商并三名随船农夫同订一批衣装，掌柜须权衡各阶层出价与料档！",
			"customer_rank": "commoner",
			"clarity": "vague",
			"audience": [{"group": "scholar", "count": 10}, {"group": "merchant", "count": 9}, {"group": "farmer", "count": 3}],
			"duration": 85.0,
			"penalty_silver": 18.0,
			"pref_form": "merchant_zhishen",
			"pref_fabric": "colored_cloth",
			"pref_dye": "deep_purple",
			"pref_trim": "brown",
			"pref_pattern": "cloud",
			"era_min": 0,
		})
		_toast("已接下漕运混合急单！请综合考量书生、商贾与农夫偏好！", COL_GOLD)
	var decline_batch := func() -> void:
		_toast("已婉拒码头急单，按部就班经营。", COL_INK)
	_show_event_modal(
		"【漕运大通 · 徽商书生联合急单】",
		"南北漕船刚抵码头，十位赴考书生、九位徽州大贾与三名随行农夫凑了一批混合急单，点名让本局看着办：",
		[
			{
				"label": "承接混合急单（10书生·9商贾·3农夫，限时 85 秒，逾期罚 18 两）",
				"cb": accept_batch
			},
			{
				"label": "专注常规经营（婉拒急单）",
				"cb": decline_batch
			},
		],
		COL_GOLD
	)


func _trigger_libu_inspection_event() -> void:
	if court_exam >= 75.0:
		var reward := func() -> void:
			silver += 35.0
			court_exam = minf(100.0, court_exam + 6.0)
			_toast("礼部嘉许！获赏银 +35 两，考成 +6！", COL_TEAL)
		_show_event_modal(
			"【礼部微服巡察 · 御赐嘉许】",
			"礼部侍郎微服访查京师织造，见本局考成高居 %d 分，衣冠严守《大明会典》，特奏请嘉奖：\n\n• 恩赏库银 +35 两\n• 考成 +6" % roundi(court_exam),
			[{"label": "叩谢天恩", "cb": reward}],
			COL_TEAL
		)
	elif court_exam < 55.0:
		var penalize := func() -> void:
			silver -= 15.0
			_toast("礼部申饬，罚银 -15 两，请尽快完成官造提振考成！", COL_CINNABAR)
		_show_event_modal(
			"【礼部微服巡察 · 申饬罚俸】",
			"御史暗访织造局，察觉本局考成偏低（%d 分），督造松懈，当即罚俸以儆效尤：\n\n• 罚没库银 -15 两" % roundi(court_exam),
			[{"label": "领罚整肃", "cb": penalize}],
			COL_CINNABAR
		)
	else:
		var encourage := func() -> void:
			base_quality = minf(100.0, base_quality + 4.0)
			_toast("礼部例查勉励，成布基础品质 +4！", COL_GOLD)
		_show_event_modal(
			"【礼部例行巡查 · 劝勉勤勉】",
			"巡察御史检视织造账册与样衣，评曰循例称职（考成 %d 分），勉励本局严守礼制、保质增产。" % roundi(court_exam),
			[{"label": "谨记训勉（品质 +4）", "cb": encourage}],
			COL_GOLD
		)


func _spawn_walker(incoming: bool, caption: String) -> void:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.42
	cap.height = 1.35
	body.mesh = cap
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("347a4b") if incoming else Color("b53528")
	body.material_override = mat
	root.add_child(body)
	_attach_3d_label(root, caption, 2.2, Color("d2ffd0") if incoming else Color("ffb6ab"))
	var south_gate := _cell_to_world(Vector2i(4, 8), 0.7)
	var plaza := _cell_to_world(Vector2i(4, 3), 0.7)
	root.position = south_gate if incoming else plaza
	walker_root.add_child(root)
	walkers.append({"node": root, "from": root.position, "to": plaza if incoming else south_gate, "t": 0.0})


# === 时代更替、敕令与订单 ===

func _check_phase_progression() -> void:
	var target := 1
	if era_index == 0:
		if era_elapsed >= 120.0: target = 3
		elif era_elapsed >= 45.0: target = 2
	elif era_index == 1:
		target = 3
	else:
		target = 4
	if target > current_phase:
		current_phase = target
		_rebuild_dock_cards()
		_toast("工艺进阶！解锁第 %d 阶作坊与原料。" % current_phase, COL_GOLD)


func _enter_era(idx: int, show_popup: bool) -> void:
	era_index = clampi(idx, 0, ERAS.size() - 1)
	era_elapsed = 0.0
	era_desertions = 0
	var era: Dictionary = ERAS[era_index]
	current_phase = 1 if era_index == 0 else (3 if era_index == 1 else 4)
	if era_index == 2:
		base_quality = maxf(base_quality, 68.0)

	world_env.environment.background_color = era["bg"]
	world_env.environment.ambient_light_color = era["ambient"]
	world_env.environment.ambient_light_energy = float(era["ambient_e"])
	sun.light_color = era["sun_color"]
	sun.light_energy = float(era["sun_energy"])
	bounce_light.light_energy = float(era["bounce_e"])
	if paper_floor_mat:
		paper_floor_mat.set_shader_parameter("tint", era["paper_tint"])
		paper_floor_mat.set_shader_parameter("midnight", float(era["midnight"]))

	court_order = (era["court_order"] as Dictionary).duplicate(true)
	court_fabric_order = (era["court_fabric_order"] as Dictionary).duplicate(true)
	court_fabric_done = false
	var time_mult := 1.10 if court_exam >= 80.0 else (0.85 if court_exam < 50.0 else 1.0)
	court_remaining = float(court_order["duration"]) * time_mult
	court_done = false
	court_failed = false
	court_urgent_played = false
	active_trend_id = "jiangnan_poetry" if era_index == 0 else ("wartime_thrift" if era_index == 1 else "canal_merchants")
	trend_seasons_left = 2
	_refresh_civilian_orders()
	_rebuild_dock_cards()

	if show_popup:
		var msg := ""
		match era_index:
			0:
				msg = "迁都北平，重定汉官衣冠礼制。先建【稻麦良田 + 水力磨坊】稳住粮仓，再起【匠户四合院】扩充人手，备战首道永乐官服敕令！"
			1:
				msg = "【土木堡急报 · 于谦督防京师】\n京师戒严，市集应急粮价暴涨至 5 两/份！朝廷急颁军礼敕令赶制武官曳撒，务必守住粮仓防止匠人出逃！"
			2:
				msg = "【张居正考成法 · 大典御用】\n解锁第 4 阶「金线」与「2级花楼提花坊（双人协同）」，质量门槛升至 80 分！善用民间昏礼华服高溢价赚银养匠，完成一品织金朝服！"
		_show_event_modal("时代更替 · " + String(era["name"]), msg, [{"label": "遵旨领命", "cb": func() -> void: pass}], COL_GOLD)

	_refresh_all_ui()


func _process_court_timer(dt: float) -> void:
	if court_done or court_failed:
		return
	court_remaining = maxf(0.0, court_remaining - dt)
	var total := float(court_order.get("duration", 270.0))
	if court_remaining <= total * 0.25 and not court_urgent_played:
		court_urgent_played = true
		_toast("【急报】朝廷朱批敕令剩余不足 25%，速至设计台落印交旨！", COL_CINNABAR)
	if court_remaining <= 0.0:
		_trigger_court_failure()


func _trigger_court_failure() -> void:
	court_failed = true
	var fine := float(court_order.get("fail_silver", 25.0))
	var exam_loss := float(court_order.get("fail_exam", 20.0))
	silver -= fine
	court_exam = maxf(0.0, court_exam - exam_loss)
	order_fail_debuff_seasons = int(court_order.get("fail_debuff_seasons", 1))
	var extra := ""
	if bool(court_order.get("fail_conscript", false)) and artisans > 1:
		conscripted_artisans = 1
		conscript_seasons = 1
		extra = "\n• 强制征调 1 名匠人赴边（持续 1 季）"
		_recalc_building_staffing()

	_show_event_modal(
		String(court_order.get("fail_title", "【朝廷敕令逾期惩罚】")),
		"规定期限内未能交付朝廷岁造，礼部与御史台即刻问责：\n\n• 罚没库银 -%d 两\n• 考成重扣 -%d（当前 %d）\n• 工部申饬：下季全作坊产速 -20%%%s" % [roundi(fine), roundi(exam_loss), roundi(court_exam), extra],
		[{"label": "领罪受罚", "cb": func() -> void: pass}],
		COL_CINNABAR
	)
	if court_exam <= 0.0 or (era_index == 2 and court_exam < 40.0):
		_finish_game("【考成失期 · 罢官去职】\n朝廷敕令误期且考成跌破红线，朝廷下旨革去织造督理之职！")


func _trigger_jingtai_refugee_event() -> void:
	_show_event_modal(
		"【景泰仁政抉择 · 流民求活】",
		"土木堡战事爆发，大批织工流民逃至京师织造局门外求活。\n若开仓赈济，可得宝贵人手，但此后每季口粮消耗也将大增：",
		[
			{
				"label": "开仓赈济（-15 粮、-10 两 → 匠人 +2、席位 +2、考成 +10）",
				"disabled": grain < 15.0 or silver < 10.0,
				"cb": Callable(self, "_on_refugee_accept"),
			},
			{
				"label": "闭仓自保（省下粮银，但考成 -5）",
				"cb": Callable(self, "_on_refugee_refuse"),
			},
		],
		COL_GOLD
	)


func _on_refugee_accept() -> void:
	grain -= 15.0
	silver -= 10.0
	artisan_capacity += 2
	artisans += 2
	court_exam = minf(100.0, court_exam + 10.0)
	_spawn_walker(true, "流民入局 +2")
	_recalc_building_staffing()
	_toast("以工代赈！收容 2 名流民匠人，考成 +10，请务必保障磨坊供粮！", COL_TEAL)
	_refresh_all_ui()


func _on_refugee_refuse() -> void:
	court_exam = maxf(0.0, court_exam - 5.0)
	_toast("已闭仓自保，考成 -5。", COL_GOLD)
	_refresh_all_ui()


func _process_civilian_timers(dt: float) -> void:
	if civilian_orders.is_empty():
		return
	var expired_indices: Array[int] = []
	for i in range(civilian_orders.size()):
		var ord: Dictionary = civilian_orders[i]
		var rem := float(ord.get("remaining", float(ord.get("duration", 95.0)))) - dt
		ord["remaining"] = rem
		if rem <= 20.0 and not bool(ord.get("_urgent_notified", false)):
			ord["_urgent_notified"] = true
			_toast("【民单临期】「%s」仅剩不足 20 秒，逾期将赔付违约银！" % String(ord["title"]), Color("9c5d18"))
		if rem <= 0.0:
			expired_indices.append(i)
	if not expired_indices.is_empty():
		expired_indices.reverse()
		for idx in expired_indices:
			var lost_ord: Dictionary = civilian_orders[idx]
			var fine := float(lost_ord.get("penalty_silver", 10.0))
			silver -= fine
			civilian_overdue_count += 1
			court_exam = maxf(0.0, court_exam - 2.0)
			civilian_orders.remove_at(idx)
			_toast("【民单逾期违约】「%s」误期！赔付违约金 -%d 两，考成 -2。" % [String(lost_ord["title"]), roundi(fine)], COL_CINNABAR)
		_refresh_civilian_orders()


func _refresh_civilian_orders() -> void:
	var slots := 2
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if cell == rec["origin"] and String(rec["id"]) == "silk_market":
			slots += 2
	if market_penalty_seasons > 0:
		slots = maxi(1, slots - 2)
	var eligible: Array[Dictionary] = []
	for tpl in CIVILIAN_TEMPLATES:
		if int(tpl["era_min"]) <= era_index:
			eligible.append(tpl)
	while civilian_orders.size() > slots and not bool(civilian_orders[civilian_orders.size() - 1].get("urgent", false)):
		civilian_orders.pop_back()
	var attempts := 0
	while civilian_orders.size() < slots and attempts < 24:
		attempts += 1
		var pick: Dictionary = eligible[(civilian_sold_count + civilian_overdue_count + civilian_orders.size() + season_count + attempts - 1) % eligible.size()].duplicate(true)
		var dup := false
		for existing in civilian_orders:
			if String(existing.get("title", "")) == String(pick.get("title", "")):
				dup = true
				break
		if dup and eligible.size() > slots:
			continue
		pick["kind"] = "civilian"
		pick["remaining"] = float(pick.get("duration", 95.0))
		pick["order_seed"] = int(season_count * 73 + civilian_sold_count * 19 + civilian_orders.size() * 7 + era_index * 101)
		civilian_orders.append(pick)


func _open_court_fabric_desk() -> void:
	if court_fabric_done:
		_toast("本幕官府布料敕令已圆满验布入库！", COL_TEAL)
		return
	var bonus_q := 8.0 if unlocked_abilities.has("military_farm") else 0.0
	desk_modal.call("open_for_order", court_fabric_order, inv, minf(100.0, base_quality + bonus_q), era_index, 1.0)


func _open_court_desk() -> void:
	if court_done:
		_toast("本幕朝廷敕令已圆满落印交旨！", COL_TEAL)
		return
	if court_failed:
		_toast("本幕敕令已逾期受罚，请推进至下幕。", COL_CINNABAR)
		return
	var bonus_q := 8.0 if unlocked_abilities.has("military_farm") else 0.0
	desk_modal.call("open_for_order", court_order, inv, minf(100.0, base_quality + bonus_q), era_index, 1.0)


func _open_civilian_desk(order_idx: int) -> void:
	if order_idx < 0 or order_idx >= civilian_orders.size():
		return
	var civ_bonus := 1.25 if unlocked_abilities.has("official_civil") else 1.0
	var bonus_q := 8.0 if unlocked_abilities.has("military_farm") else 0.0
	var ord := civilian_orders[order_idx].duplicate(true)
	ord["_slot_idx"] = order_idx
	ord["trend_id"] = active_trend_id
	ord["exam_civil_mult"] = _exam_civil_payout_mult()
	desk_modal.call("open_for_order", ord, inv, minf(100.0, base_quality + bonus_q), era_index, civ_bonus)


func _on_desk_submitted(result: Dictionary) -> void:
	var sel: Dictionary = result["selection"]
	var fabric_key := String(sel["fabric"])
	inv[fabric_key] = maxi(0, int(inv.get(fabric_key, 0)) - 1)
	_consume_fabric_stock(sel.get("fabric_spec", {}), fabric_key)
	var badge_key := String(sel["badge_inv_key"])
	if not badge_key.is_empty():
		inv[badge_key] = maxi(0, int(inv.get(badge_key, 0)) - 1)
	if bool(sel["gold"]):
		inv["gold_thread"] = maxi(0, int(inv.get("gold_thread", 0)) - 1)

	var payout := float(result["payout"])
	var qual := float(result["quality"])
	garment_stock.push_front({
		"order_type": String(sel.get("order_type", "garment")),
		"title": String((result.get("order", {}) as Dictionary).get("title", sel.get("form_label", "成品"))),
		"costume_id": String(sel.get("costume_id", "costume_daopao")),
		"fabric_spec": (sel.get("fabric_spec", FabricSpec.default_spec()) as Dictionary).duplicate(true),
		"fabric_tags": String(sel.get("fabric_tags", "")),
		"quality": roundi(qual),
		"payout": roundi(payout),
	})
	if bool(result["is_court"]) and bool(result.get("is_fabric_order", false)):
		court_fabric_done = true
		var mult := _exam_court_payout_mult()
		if unlocked_abilities.has("libu_praise"): mult += 0.20
		var final_silver := roundf(payout * mult)
		silver += final_silver
		var exam_gain := float(court_fabric_order.get("exam_gain", 10.0))
		court_exam = minf(100.0, court_exam + exam_gain)
		crafted_gallery.append("【官造布料】%s（%s，品质 %d）" % [String(court_fabric_order["title"]), String(sel.get("fabric_tags", "")), roundi(qual)])
		_toast("官府验布落印！拨银 +%d 两，考成 +%d！" % [roundi(final_silver), roundi(exam_gain)], COL_GOLD)
	elif bool(result["is_court"]):
		court_done = true
		var mult := _exam_court_payout_mult()
		if unlocked_abilities.has("libu_praise"): mult += 0.20
		var final_silver := roundf(payout * mult)
		silver += final_silver
		var exam_gain := float(court_order.get("exam_gain", 15.0)) + (5.0 if qual >= float(court_order.get("quality_min", 70.0)) + 10.0 else 0.0)
		court_exam = minf(100.0, court_exam + exam_gain)
		crafted_gallery.append("【官造成衣】%s（品质 %d）" % [String(court_order["title"]), roundi(qual)])
		_toast("物勒工名 · 落印交旨！拨银 +%d 两，考成 +%d！" % [roundi(final_silver), roundi(exam_gain)], COL_GOLD)
	else:
		silver += payout
		civilian_sold_count += 1
		if era_index == 2 and payout >= 45.0:
			wanli_luxury_sold += 1
		crafted_gallery.append("【民礼】%s·%s（售 %d 两）" % [String(sel.get("dye_label", "")), String(sel["form_label"]), roundi(payout)])
		var slot := int((result["order"] as Dictionary).get("_slot_idx", -1))
		if slot >= 0 and slot < civilian_orders.size():
			civilian_orders.remove_at(slot)
		_refresh_civilian_orders()
		_toast("民间礼服成交！获利银 +%d 两（品质 %d）。" % [roundi(payout), roundi(qual)], COL_TEAL)

	_check_era_goals()
	_refresh_all_ui()


func _on_desk_rejected(reason: String, penalty_exam: float) -> void:
	court_exam = maxf(0.0, court_exam - penalty_exam)
	_toast("%s（考成 -%d）" % [reason, roundi(penalty_exam)], COL_CINNABAR)
	_refresh_all_ui()


func _check_era_goals() -> void:
	var has_water_boosted := false
	var has_full_jacquard := false
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if cell != rec["origin"]: continue
		var b_id := String(rec["id"])
		if b_id in ["mill", "dye_workshop", "grain_field"] and _has_water_bonus(cell):
			has_water_boosted = true
		if b_id == "jacquard_loom" and bool(rec.get("active", false)):
			has_full_jacquard = true

	match era_index:
		0:
			if has_water_boosted: era_goals_done["y1"] = true
			if artisans >= 5 and era_desertions == 0: era_goals_done["y2"] = true
			if court_done: era_goals_done["y3"] = true
		1:
			if era_desertions == 0 and season_count >= 2: era_goals_done["j1"] = true
			if court_done: era_goals_done["j2"] = true
			if court_exam >= 60.0: era_goals_done["j3"] = true
		2:
			if has_full_jacquard and int(inv["gold_brocade"]) >= 1: era_goals_done["w1"] = true
			if wanli_luxury_sold >= 1: era_goals_done["w2"] = true
			if court_done: era_goals_done["w3"] = true


func _current_era_goal_count() -> int:
	var prefix := "y" if era_index == 0 else ("j" if era_index == 1 else "w")
	var cnt := 0
	for k in era_goals_done:
		if String(k).begins_with(prefix):
			cnt += 1
	return cnt


func _market_buy(res_key: String, price: float, amount: int = 1) -> void:
	if silver < price:
		_toast("库银不足 %d 两，无法采买！" % roundi(price), COL_CINNABAR)
		return
	silver -= price
	if res_key == "grain":
		grain += float(amount)
		if grain >= _season_grain_need():
			grain_status = "abundant" if grain >= _season_grain_need() * 1.5 else "tight"
		_toast("市集应急籴粮 +%d 份（-%d 两）！" % [amount, roundi(price)], COL_TEAL)
	else:
		inv[res_key] = int(inv.get(res_key, 0)) + amount
		_toast("市集急购【%s】+%d（-%d 两）。" % [String(RES_NAMES.get(res_key, res_key)), amount, roundi(price)], COL_TEAL)
	_refresh_all_ui()


func _finish_game(reason: String) -> void:
	if game_over:
		return
	game_over = true
	paused = true
	var ending := "【循吏守正 · 考成合格】"
	if artisans <= 0 or court_exam <= 0.0 or (era_index == 2 and court_failed and court_exam < 40.0):
		ending = "【考成失期 / 匠散局空 · 罢官去职】"
	elif court_exam >= 80.0 and total_desertions <= 1:
		ending = "【礼乐宗师 · 一代冠冕】"
	var gallery_text := "尚未录入成衣" if crafted_gallery.is_empty() else "\n".join(crafted_gallery.slice(0, 6))
	_show_event_modal(
		"终局结案 · " + ending,
		"%s\n\n最终考成：%d 分 | 结余库银：%d 两 | 在籍匠人：%d 人 | 累计出逃：%d 人\n\n《大明衣冠礼制图录》留档：\n%s" % [
			reason, roundi(court_exam), roundi(silver), artisans, total_desertions, gallery_text
		],
		[{"label": "重开一局", "cb": func() -> void: get_tree().reload_current_scene()}],
		COL_GOLD
	)


# ==============================================================================
# === 全新明代宣纸宋韵 UI 体系（分区清晰、呼吸感强、绝不遮挡沙盘） ===
# ==============================================================================

func _style_box(bg: Color, border: Color, bw: int = 1, radius: int = 7, pad_h: int = 10, pad_v: int = 8, shadow: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	if shadow:
		s.shadow_color = Color(0.12, 0.11, 0.09, 0.18)
		s.shadow_size = 8
		s.shadow_offset = Vector2(0, 3)
	return s


func _make_seal(text: String, bg: Color = COL_CINNABAR, sz: Vector2 = Vector2(36, 36), font_sz: int = 13) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = sz
	p.add_theme_stylebox_override("panel", _style_box(bg, bg.darkened(0.15), 1, 4, 2, 2))
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font_serif)
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", COL_IVORY)
	l.add_theme_constant_override("line_spacing", -2)
	p.add_child(l)
	return p


func _make_vsep() -> ColorRect:
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(1, 28)
	sep.color = Color(0.68, 0.60, 0.46, 0.45)
	return sep


func _make_stat_block(parent: HBoxContainer, title: String, dot_col: Color) -> Label:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	parent.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 5)
	vb.add_child(top)
	var dot := ColorRect.new()
	dot.custom_minimum_size = Vector2(8, 8)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.color = dot_col
	top.add_child(dot)
	var cap := Label.new()
	cap.text = title
	cap.add_theme_font_size_override("font_size", 11)
	cap.add_theme_color_override("font_color", COL_INK_MUTED)
	top.add_child(cap)

	var val := Label.new()
	val.add_theme_font_size_override("font_size", 16)
	val.add_theme_color_override("font_color", COL_INK)
	vb.add_child(val)
	return val


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "HUDLayer"
	add_child(ui_layer)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.set_color("font_color", "Label", COL_INK)
	theme.set_color("font_color", "Button", COL_INK)
	theme.set_color("font_hover_color", "Button", COL_IVORY)
	theme.set_color("font_pressed_color", "Button", COL_IVORY)
	theme.set_color("font_disabled_color", "Button", Color("968e80"))
	theme.set_stylebox("normal", "Button", _style_box(COL_PAPER_DEEP, COL_BORDER, 1, 5, 10, 5))
	theme.set_stylebox("hover", "Button", _style_box(COL_TEAL_LIGHT, COL_TEAL, 1, 5, 10, 5))
	theme.set_stylebox("pressed", "Button", _style_box(COL_TEAL, COL_TEAL, 1, 5, 10, 5))
	theme.set_stylebox("disabled", "Button", _style_box(Color("e6decb"), Color("cfc4ad"), 1, 5, 10, 5))
	root.theme = theme
	ui_layer.add_child(root)

	# ------------------------------------------------------------------
	# ① 左上角 · 核心资源与人口栏（宣纸卡片 + 朱红方印）
	# ------------------------------------------------------------------
	var res_panel := PanelContainer.new()
	res_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	res_panel.offset_left = 14
	res_panel.offset_top = 12
	res_panel.add_theme_stylebox_override("panel", _style_box(COL_PAPER, COL_BORDER, 1, 8, 12, 8, true))
	root.add_child(res_panel)

	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 12)
	res_panel.add_child(res_row)

	res_row.add_child(_make_seal("织\n造", COL_CINNABAR, Vector2(32, 38), 12))
	silver_val_lbl = _make_stat_block(res_row, "库银", Color("b5842a"))
	res_row.add_child(_make_vsep())

	var grain_wrap := HBoxContainer.new()
	grain_wrap.add_theme_constant_override("separation", 7)
	res_row.add_child(grain_wrap)
	grain_val_lbl = _make_stat_block(grain_wrap, "粮食 (口粮)", Color("5d8a47"))
	grain_pill_panel = PanelContainer.new()
	grain_pill_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grain_pill_lbl = Label.new()
	grain_pill_lbl.add_theme_font_size_override("font_size", 11)
	grain_pill_panel.add_child(grain_pill_lbl)
	grain_wrap.add_child(grain_pill_panel)

	res_row.add_child(_make_vsep())
	artisan_val_lbl = _make_stat_block(res_row, "匠人 (派/籍/席)", Color("2b636b"))
	res_row.add_child(_make_vsep())
	exam_val_lbl = _make_stat_block(res_row, "朝廷考成", COL_CINNABAR)

	# ------------------------------------------------------------------
	# ② 右上角 · 历史纪年与时间流逝盘
	# ------------------------------------------------------------------
	var time_panel := PanelContainer.new()
	time_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	time_panel.offset_right = -14
	time_panel.offset_left = -380
	time_panel.offset_top = 12
	time_panel.add_theme_stylebox_override("panel", _style_box(COL_PAPER, COL_BORDER, 1, 8, 12, 8, true))
	root.add_child(time_panel)

	var time_vbox := VBoxContainer.new()
	time_vbox.add_theme_constant_override("separation", 5)
	time_panel.add_child(time_vbox)

	var time_top := HBoxContainer.new()
	time_top.add_theme_constant_override("separation", 6)
	time_vbox.add_child(time_top)

	era_title_lbl = Label.new()
	era_title_lbl.add_theme_font_override("font", font_serif)
	era_title_lbl.add_theme_font_size_override("font_size", 15)
	era_title_lbl.add_theme_color_override("font_color", COL_INK)
	era_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_top.add_child(era_title_lbl)

	for pair in [["pause", "停"], ["1x", "1×"], ["2x", "2×"]]:
		var key := String(pair[0])
		var sb := Button.new()
		sb.text = String(pair[1])
		sb.focus_mode = Control.FOCUS_NONE
		sb.custom_minimum_size = Vector2(34, 24)
		sb.pressed.connect(func() -> void:
			if key == "pause":
				paused = not paused
			elif key == "1x":
				paused = false
				time_speed = 1.0
			else:
				paused = false
				time_speed = 2.0
			_refresh_all_ui()
		)
		time_top.add_child(sb)
		speed_btns[key] = sb

	proj_btn = Button.new()
	proj_btn.focus_mode = Control.FOCUS_NONE
	proj_btn.custom_minimum_size = Vector2(56, 24)
	proj_btn.pressed.connect(func() -> void: is_ortho = not is_ortho; _update_camera(); _refresh_all_ui())
	time_top.add_child(proj_btn)

	var time_bot := HBoxContainer.new()
	time_bot.add_theme_constant_override("separation", 6)
	time_vbox.add_child(time_bot)

	var season_cap := Label.new()
	season_cap.text = "季结进度"
	season_cap.add_theme_font_size_override("font_size", 11)
	season_cap.add_theme_color_override("font_color", COL_INK_MUTED)
	time_bot.add_child(season_cap)

	season_bar = ProgressBar.new()
	season_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	season_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	season_bar.custom_minimum_size = Vector2(0, 10)
	season_bar.show_percentage = false
	season_bar.max_value = 100.0
	season_bar.add_theme_stylebox_override("background", _style_box(Color("dfd4bd"), COL_BORDER, 1, 4, 0, 0))
	season_bar.add_theme_stylebox_override("fill", _style_box(COL_TEAL, COL_TEAL, 0, 4, 0, 0))
	time_bot.add_child(season_bar)

	for ei in range(3):
		var eb := Button.new()
		eb.text = String(ERAS[ei]["short"]).substr(0, 1)
		eb.tooltip_text = "演示跳幕：" + String(ERAS[ei]["name"])
		eb.focus_mode = Control.FOCUS_NONE
		eb.custom_minimum_size = Vector2(26, 22)
		var idx := ei
		eb.pressed.connect(func() -> void: _enter_era(idx, true))
		time_bot.add_child(eb)
		era_jump_btns.append(eb)

	# ------------------------------------------------------------------
	# ③ 顶部居中偏下 · 朱批敕令卷轴条（典雅紧凑，不压迫沙盘）
	# ------------------------------------------------------------------
	court_panel = PanelContainer.new()
	court_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	court_panel.offset_left = -265
	court_panel.offset_right = 265
	court_panel.offset_top = 74
	court_panel.add_theme_stylebox_override("panel", _style_box(Color("fbf4e4f0"), COL_CINNABAR, 2, 8, 10, 7, true))
	root.add_child(court_panel)

	var c_row := HBoxContainer.new()
	c_row.add_theme_constant_override("separation", 10)
	court_panel.add_child(c_row)

	c_row.add_child(_make_seal("敕\n令", COL_CINNABAR, Vector2(28, 34), 11))

	var c_mid := VBoxContainer.new()
	c_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_mid.add_theme_constant_override("separation", 4)
	c_row.add_child(c_mid)

	court_title_lbl = Label.new()
	court_title_lbl.add_theme_font_size_override("font_size", 13)
	court_title_lbl.add_theme_color_override("font_color", COL_CINNABAR)
	c_mid.add_child(court_title_lbl)

	court_bar = ProgressBar.new()
	court_bar.custom_minimum_size = Vector2(0, 11)
	court_bar.show_percentage = false
	court_bar.max_value = 100.0
	court_bar.add_theme_stylebox_override("background", _style_box(Color("e6d7bf"), Color("c49b76"), 1, 4, 0, 0))
	court_bar.add_theme_stylebox_override("fill", _style_box(COL_CINNABAR, COL_CINNABAR, 0, 4, 0, 0))
	c_mid.add_child(court_bar)

	court_fabric_btn = Button.new()
	court_fabric_btn.text = "布料敕令"
	court_fabric_btn.focus_mode = Control.FOCUS_NONE
	court_fabric_btn.custom_minimum_size = Vector2(88, 32)
	court_fabric_btn.add_theme_color_override("font_color", COL_IVORY)
	court_fabric_btn.add_theme_stylebox_override("normal", _style_box(COL_TEAL, Color("163933"), 1, 5, 8, 5))
	court_fabric_btn.add_theme_stylebox_override("hover", _style_box(COL_TEAL_LIGHT, Color("163933"), 1, 5, 8, 5))
	court_fabric_btn.pressed.connect(_open_court_fabric_desk)
	c_row.add_child(court_fabric_btn)

	court_action_btn = Button.new()
	court_action_btn.text = "成衣交旨"
	court_action_btn.focus_mode = Control.FOCUS_NONE
	court_action_btn.custom_minimum_size = Vector2(88, 32)
	court_action_btn.add_theme_color_override("font_color", COL_IVORY)
	court_action_btn.add_theme_stylebox_override("normal", _style_box(COL_CINNABAR, Color("7a241a"), 1, 5, 8, 5))
	court_action_btn.add_theme_stylebox_override("hover", _style_box(Color("b83e2f"), Color("7a241a"), 1, 5, 8, 5))
	court_action_btn.pressed.connect(_open_court_desk)
	c_row.add_child(court_action_btn)

	# ------------------------------------------------------------------
	# ④ 右侧紧凑可折叠抽屉（仓市 / 民单 / 政绩 三页签）
	# ------------------------------------------------------------------
	var drawer_wrap := VBoxContainer.new()
	drawer_wrap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	drawer_wrap.offset_top = 84
	drawer_wrap.offset_right = -14
	drawer_wrap.offset_left = -296
	drawer_wrap.add_theme_constant_override("separation", 6)
	root.add_child(drawer_wrap)

	var drawer_bar := PanelContainer.new()
	drawer_bar.add_theme_stylebox_override("panel", _style_box(COL_PAPER, COL_BORDER, 1, 7, 6, 5, true))
	drawer_wrap.add_child(drawer_bar)

	var d_tabs := HBoxContainer.new()
	d_tabs.add_theme_constant_override("separation", 5)
	drawer_bar.add_child(d_tabs)

	for pair in [["warehouse", "仓市"], ["civilian", "民单"], ["goals", "政绩"]]:
		var tid := String(pair[0])
		var tb := Button.new()
		tb.text = String(pair[1])
		tb.focus_mode = Control.FOCUS_NONE
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func() -> void:
			active_drawer_tab = tid
			drawer_open = true
			_refresh_drawer_tabs()
		)
		d_tabs.add_child(tb)
		drawer_tab_btns[tid] = tb

	drawer_toggle_btn = Button.new()
	drawer_toggle_btn.text = "收起"
	drawer_toggle_btn.focus_mode = Control.FOCUS_NONE
	drawer_toggle_btn.pressed.connect(func() -> void:
		drawer_open = not drawer_open
		_refresh_drawer_tabs()
	)
	d_tabs.add_child(drawer_toggle_btn)

	drawer_body_panel = PanelContainer.new()
	drawer_body_panel.add_theme_stylebox_override("panel", _style_box(COL_PAPER, COL_BORDER, 1, 8, 12, 10, true))
	drawer_wrap.add_child(drawer_body_panel)

	var drawer_stack := VBoxContainer.new()
	drawer_body_panel.add_child(drawer_stack)

	# --- 抽屉页 1：仓市 ---
	tab_warehouse = VBoxContainer.new()
	tab_warehouse.add_theme_constant_override("separation", 8)
	drawer_stack.add_child(tab_warehouse)

	grain_detail_lbl = Label.new()
	grain_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grain_detail_lbl.add_theme_font_size_override("font_size", 12)
	grain_detail_lbl.add_theme_color_override("font_color", COL_INK_MUTED)
	tab_warehouse.add_child(grain_detail_lbl)

	var inv_head := HBoxContainer.new()
	inv_head.add_theme_constant_override("separation", 6)
	tab_warehouse.add_child(inv_head)

	var inv_title := Label.new()
	inv_title.text = "细分库房"
	inv_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_title.add_theme_font_override("font", font_serif)
	inv_title.add_theme_font_size_override("font_size", 14)
	inv_head.add_child(inv_title)

	var full_wh_btn := Button.new()
	full_wh_btn.text = "库房全览 [I]"
	full_wh_btn.focus_mode = Control.FOCUS_NONE
	full_wh_btn.add_theme_font_size_override("font_size", 11)
	full_wh_btn.add_theme_color_override("font_color", COL_IVORY)
	full_wh_btn.add_theme_stylebox_override("normal", _style_box(COL_TEAL, Color("163933"), 1, 4, 7, 2))
	full_wh_btn.add_theme_stylebox_override("hover", _style_box(COL_TEAL_LIGHT, Color("163933"), 1, 4, 7, 2))
	full_wh_btn.pressed.connect(func() -> void: _open_warehouse_modal("all"))
	inv_head.add_child(full_wh_btn)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 4)
	tab_warehouse.add_child(sub_row)
	for sp in [["raw", "原料"], ["fabrics", "布匹"], ["ornaments", "补饰"]]:
		var sid := String(sp[0])
		var sb := Button.new()
		sb.text = String(sp[1])
		sb.focus_mode = Control.FOCUS_NONE
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.add_theme_font_size_override("font_size", 12)
		sb.pressed.connect(func() -> void:
			warehouse_subtab = sid
			_refresh_all_ui()
		)
		sub_row.add_child(sb)
		inv_subtab_btns[sid] = sb

	inv_grid = GridContainer.new()
	inv_grid.columns = 2
	inv_grid.add_theme_constant_override("h_separation", 6)
	inv_grid.add_theme_constant_override("v_separation", 5)
	tab_warehouse.add_child(inv_grid)

	inv_visual_box = VBoxContainer.new()
	inv_visual_box.add_theme_constant_override("separation", 5)
	tab_warehouse.add_child(inv_visual_box)

	var mkt_title := Label.new()
	mkt_title.text = "市集应急采买"
	mkt_title.add_theme_font_override("font", font_serif)
	mkt_title.add_theme_font_size_override("font_size", 14)
	tab_warehouse.add_child(mkt_title)

	var m_grid := GridContainer.new()
	m_grid.columns = 2
	m_grid.add_theme_constant_override("h_separation", 6)
	m_grid.add_theme_constant_override("v_separation", 5)
	tab_warehouse.add_child(m_grid)

	market_grain_btn = Button.new()
	market_grain_btn.focus_mode = Control.FOCUS_NONE
	market_grain_btn.pressed.connect(func() -> void:
		var price := float(ERAS[era_index]["grain_price"])
		_market_buy("grain", price * 2.0, 2)
	)
	m_grid.add_child(market_grain_btn)

	for item in [
		["cotton", "棉花+2 · 4两", 4.0, 2],
		["plant_dye", "染料+2 · 6两", 6.0, 2],
		["silkworm", "蚕茧+2 · 10两", 10.0, 2],
		["gold_thread", "金线+1 · 12两", 12.0, 1],
	]:
		var mb := Button.new()
		mb.text = String(item[1])
		mb.focus_mode = Control.FOCUS_NONE
		mb.pressed.connect(func() -> void: _market_buy(String(item[0]), float(item[2]), int(item[3])))
		m_grid.add_child(mb)

	# --- 抽屉页 2：民单 ---
	tab_civilian = VBoxContainer.new()
	tab_civilian.add_theme_constant_override("separation", 6)
	drawer_stack.add_child(tab_civilian)

	var civ_tip := Label.new()
	civ_tip.text = "承接正统民间礼服定制，以浮动溢价反哺官造："
	civ_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	civ_tip.add_theme_font_size_override("font_size", 12)
	civ_tip.add_theme_color_override("font_color", COL_INK_MUTED)
	tab_civilian.add_child(civ_tip)

	civilian_box = VBoxContainer.new()
	civilian_box.add_theme_constant_override("separation", 6)
	tab_civilian.add_child(civilian_box)

	# --- 抽屉页 3：政绩 ---
	tab_goals = VBoxContainer.new()
	tab_goals.add_theme_constant_override("separation", 8)
	drawer_stack.add_child(tab_goals)

	var g_title := Label.new()
	g_title.text = "本幕时代目标（每成 1 项可免费点亮能力）"
	g_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g_title.add_theme_font_size_override("font_size", 12)
	g_title.add_theme_color_override("font_color", COL_INK_MUTED)
	tab_goals.add_child(g_title)

	goal_lbl = Label.new()
	goal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_lbl.add_theme_font_size_override("font_size", 13)
	tab_goals.add_child(goal_lbl)

	ability_box = HBoxContainer.new()
	ability_box.add_theme_constant_override("separation", 6)
	tab_goals.add_child(ability_box)

	# ------------------------------------------------------------------
	# ⑤ 底部居中 · 分类悬浮建筑坞 Dock（彻底释放画面视野！）
	# ------------------------------------------------------------------
	var dock_outer := VBoxContainer.new()
	dock_outer.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dock_outer.offset_left = -430
	dock_outer.offset_right = 430
	dock_outer.offset_bottom = -12
	dock_outer.offset_top = -132
	dock_outer.add_theme_constant_override("separation", 5)
	root.add_child(dock_outer)

	var cat_row := HBoxContainer.new()
	cat_row.add_theme_constant_override("separation", 6)
	dock_outer.add_child(cat_row)

	for pair in [["livelihood", "民生粮匠"], ["weaving", "织造作坊"], ["market", "坊市商贸"]]:
		var cid := String(pair[0])
		var cb := Button.new()
		cb.text = String(pair[1])
		cb.focus_mode = Control.FOCUS_NONE
		cb.custom_minimum_size = Vector2(92, 28)
		cb.pressed.connect(func() -> void:
			demolish_mode = false
			active_build_cat = cid
			# 自动切至该分类首个已解锁建筑
			for b in BUILDINGS:
				if String(b["cat"]) == cid and int(b["phase"]) <= current_phase:
					selected_build_id = String(b["id"])
					break
			_rebuild_dock_cards()
			_refresh_all_ui()
		)
		cat_row.add_child(cb)
		cat_btns[cid] = cb

	demolish_tab_btn = Button.new()
	demolish_tab_btn.text = "✕ 拆除"
	demolish_tab_btn.focus_mode = Control.FOCUS_NONE
	demolish_tab_btn.custom_minimum_size = Vector2(74, 28)
	demolish_tab_btn.pressed.connect(func() -> void:
		demolish_mode = not demolish_mode
		_refresh_all_ui()
	)
	cat_row.add_child(demolish_tab_btn)

	var desc_pill := PanelContainer.new()
	desc_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_pill.add_theme_stylebox_override("panel", _style_box(Color("f7f1e3d9"), COL_BORDER, 1, 6, 10, 3))
	cat_row.add_child(desc_pill)

	dock_desc_lbl = Label.new()
	dock_desc_lbl.add_theme_font_size_override("font_size", 12)
	dock_desc_lbl.add_theme_color_override("font_color", COL_INK_MUTED)
	dock_desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	desc_pill.add_child(dock_desc_lbl)

	var dock_panel := PanelContainer.new()
	dock_panel.add_theme_stylebox_override("panel", _style_box(COL_PAPER, COL_BORDER, 1, 9, 10, 8, true))
	dock_outer.add_child(dock_panel)

	dock_cards_row = HBoxContainer.new()
	dock_cards_row.add_theme_constant_override("separation", 8)
	dock_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_panel.add_child(dock_cards_row)

	# --- 优雅飘字提示（悬浮在建筑坞上方） ---
	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_panel.offset_left = -310
	toast_panel.offset_right = 310
	toast_panel.offset_bottom = -142
	toast_panel.offset_top = -180
	toast_panel.visible = false
	toast_panel.add_theme_stylebox_override("panel", _style_box(Color("fbf5e7f5"), COL_GOLD, 2, 8, 14, 7, true))
	root.add_child(toast_panel)
	toast_lbl = Label.new()
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_lbl.add_theme_font_size_override("font_size", 14)
	toast_panel.add_child(toast_lbl)

	# --- 左上资源栏下方微操作指引（不与底部建筑坞重叠） ---
	var hint_panel := PanelContainer.new()
	hint_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	hint_panel.offset_left = 14
	hint_panel.offset_top = 74
	hint_panel.add_theme_stylebox_override("panel", _style_box(Color("f7f1e3cc"), Color("c7b796"), 1, 6, 8, 3))
	root.add_child(hint_panel)
	var hint_lbl := Label.new()
	hint_lbl.text = "左键建/点农圃换种 · 右键拆/拖平移 · Q/E转 · P切2.5D/3D · I开库房 · Ctrl+Shift+F断粮"
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.add_theme_color_override("font_color", COL_INK_MUTED)
	hint_panel.add_child(hint_lbl)

	# --- 设计台、库房总账阁与事件弹窗层 ---
	desk_modal = DESK_SCRIPT.new()
	desk_modal.submitted.connect(_on_desk_submitted)
	desk_modal.rejected_ritual.connect(_on_desk_rejected)
	ui_layer.add_child(desk_modal)

	warehouse_modal = WAREHOUSE_SCRIPT.new()
	ui_layer.add_child(warehouse_modal)

	modal_host = Control.new()
	modal_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_host.visible = false
	modal_host.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_layer.add_child(modal_host)

	_refresh_drawer_tabs()


func _refresh_drawer_tabs() -> void:
	drawer_body_panel.visible = drawer_open
	drawer_toggle_btn.text = "收起" if drawer_open else "展开"
	tab_warehouse.visible = active_drawer_tab == "warehouse"
	tab_civilian.visible = active_drawer_tab == "civilian"
	tab_goals.visible = active_drawer_tab == "goals"
	for tid in drawer_tab_btns:
		var tb: Button = drawer_tab_btns[tid]
		var on := drawer_open and active_drawer_tab == String(tid)
		tb.add_theme_stylebox_override("normal", _style_box(COL_TEAL if on else COL_PAPER_DEEP, COL_TEAL if on else COL_BORDER, 1, 5, 8, 4))
		tb.add_theme_color_override("font_color", COL_IVORY if on else COL_INK)


func _rebuild_dock_cards() -> void:
	if dock_cards_row == null:
		return
	_clear_children(dock_cards_row)
	for b in BUILDINGS:
		if String(b["cat"]) != active_build_cat:
			continue
		var bid := String(b["id"])
		var locked := int(b["phase"]) > current_phase
		var is_sel := (not demolish_mode) and selected_build_id == bid
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(132, 68)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.disabled = locked
		btn.tooltip_text = String(b["desc"])

		var worker_txt := "%d匠" % int(b["workers"]) if int(b["workers"]) > 0 else "免匠"
		var line2 := "第%d阶解锁" % int(b["phase"]) if locked else "%d两 · %s" % [roundi(float(b["cost"])), worker_txt]
		var line3 := String(b["short"])
		btn.text = "%s\n%s\n%s" % [String(b["label"]), line2, line3]
		btn.add_theme_font_size_override("font_size", 12)
		if is_sel:
			btn.add_theme_stylebox_override("normal", _style_box(COL_TEAL, Color("d4a955"), 2, 7, 8, 5))
			btn.add_theme_color_override("font_color", COL_IVORY)
		else:
			btn.add_theme_stylebox_override("normal", _style_box(COL_PAPER_DEEP, COL_BORDER, 1, 7, 8, 5))
			btn.add_theme_color_override("font_color", COL_INK)

		btn.pressed.connect(func() -> void:
			demolish_mode = false
			selected_build_id = bid
			_rebuild_dock_cards()
			_refresh_all_ui()
		)
		dock_cards_row.add_child(btn)


func _refresh_all_ui() -> void:
	var era: Dictionary = ERAS[era_index]
	var cur_year := int(lerpf(float(era["year_start"]), float(era["year_end"]), clampf(era_elapsed / float(era["duration"]), 0.0, 1.0)))

	# ① 资源与人口条
	silver_val_lbl.text = "%d 两" % roundi(silver)
	silver_val_lbl.add_theme_color_override("font_color", COL_CINNABAR if silver < 0.0 else COL_INK)

	var net := _estimated_season_grain_prod() - _season_grain_need()
	var net_str := "+%d" % roundi(net) if net >= 0.0 else "%d" % roundi(net)
	grain_val_lbl.text = "%d 份 (%s)" % [roundi(grain), net_str]
	if grain_status == "famine":
		grain_pill_lbl.text = "断粮出逃"
		grain_pill_lbl.add_theme_color_override("font_color", COL_IVORY)
		grain_pill_panel.add_theme_stylebox_override("panel", _style_box(COL_CINNABAR, COL_CINNABAR, 1, 10, 8, 2))
	elif grain_status == "tight":
		grain_pill_lbl.text = "灶冷吃紧"
		grain_pill_lbl.add_theme_color_override("font_color", COL_IVORY)
		grain_pill_panel.add_theme_stylebox_override("panel", _style_box(Color("b87b22"), Color("966218"), 1, 10, 8, 2))
	else:
		grain_pill_lbl.text = "仓廪充盈"
		grain_pill_lbl.add_theme_color_override("font_color", COL_IVORY)
		grain_pill_panel.add_theme_stylebox_override("panel", _style_box(Color("3b754e"), Color("2e5e3e"), 1, 10, 8, 2))

	artisan_val_lbl.text = "%d / %d  ·  席%d" % [assigned_artisans, _effective_artisans(), artisan_capacity]
	var band := "上等" if court_exam >= 80.0 else ("称职" if court_exam >= 50.0 else "严督")
	exam_val_lbl.text = "%d (%s)" % [roundi(court_exam), band]
	exam_val_lbl.tooltip_text = _exam_buff_desc()
	exam_val_lbl.add_theme_color_override("font_color", Color("2d6e47") if court_exam >= 80.0 else (COL_CINNABAR if court_exam < 50.0 else COL_INK))

	# ② 时间流逝盘
	era_title_lbl.text = "%s · %d年 · 第%d季" % [String(era["short"]), cur_year, season_count]
	season_bar.value = clampf(season_timer / SEASON_SECONDS * 100.0, 0.0, 100.0)
	proj_btn.text = "2.5D" if is_ortho else "3D"
	for k in speed_btns:
		var ks := String(k)
		var sb: Button = speed_btns[k]
		var on: bool = (ks == "pause" and paused) or (not paused and ks == "1x" and time_speed == 1.0) or (not paused and ks == "2x" and time_speed == 2.0)
		sb.add_theme_stylebox_override("normal", _style_box(COL_TEAL if on else COL_PAPER_DEEP, COL_TEAL if on else COL_BORDER, 1, 5, 6, 3))
		sb.add_theme_color_override("font_color", COL_IVORY if on else COL_INK)
	for ei in range(era_jump_btns.size()):
		var eb := era_jump_btns[ei]
		var on := ei == era_index
		eb.add_theme_stylebox_override("normal", _style_box(COL_GOLD if on else COL_PAPER_DEEP, COL_GOLD if on else COL_BORDER, 1, 12, 4, 2))
		eb.add_theme_color_override("font_color", COL_IVORY if on else COL_INK)

	# ③ 朱批敕令条（支持官府双类型需求：布料敕令 + 成衣敕令）
	if court_fabric_btn:
		court_fabric_btn.text = "布料已交" if court_fabric_done else "布料敕令"
		court_fabric_btn.disabled = court_fabric_done
		court_fabric_btn.tooltip_text = String(court_fabric_order.get("desc", ""))
	var total_dur := float(court_order.get("duration", 270.0))
	var ratio := clampf(court_remaining / maxf(1.0, total_dur), 0.0, 1.0)
	court_bar.value = ratio * 100.0
	if court_done:
		court_title_lbl.text = "已落印交旨 · " + String(court_order.get("title", ""))
		court_action_btn.text = "成衣已交"
		court_action_btn.disabled = true
	elif court_failed:
		court_title_lbl.text = "本幕敕令已逾期 · " + String(court_order.get("title", ""))
		court_action_btn.text = "已逾期"
		court_action_btn.disabled = true
	else:
		court_title_lbl.text = "%s   [剩 %d 秒]" % [String(court_order.get("title", "")), roundi(court_remaining)]
		court_action_btn.text = "成衣交旨"
		court_action_btn.disabled = false
		var urgent := ratio <= 0.25
		var pulse_border := Color("d43928") if (urgent and int(Time.get_ticks_msec() / 350) % 2 == 0) else COL_CINNABAR
		court_panel.add_theme_stylebox_override("panel", _style_box(Color("fbf4e4f2"), pulse_border, 3 if urgent else 2, 8, 10, 7, true))

	# ④ 建筑坞分类高亮与提示
	for cid in cat_btns:
		var cb: Button = cat_btns[cid]
		var on := (not demolish_mode) and active_build_cat == String(cid)
		cb.add_theme_stylebox_override("normal", _style_box(COL_TEAL if on else COL_PAPER, COL_TEAL if on else COL_BORDER, 1, 6, 10, 4))
		cb.add_theme_color_override("font_color", COL_IVORY if on else COL_INK)
	demolish_tab_btn.add_theme_stylebox_override("normal", _style_box(COL_CINNABAR if demolish_mode else COL_PAPER, COL_CINNABAR if demolish_mode else COL_BORDER, 1, 6, 8, 4))
	demolish_tab_btn.add_theme_color_override("font_color", COL_IVORY if demolish_mode else COL_CINNABAR)

	if demolish_mode:
		dock_desc_lbl.text = "【拆除模式】点击任意普通建筑拆除并返还 50% 银两（官营织造署不可拆）"
	else:
		var cur_spec: Dictionary = building_specs_by_id.get(selected_build_id, {})
		dock_desc_lbl.text = "当前选中【%s】：%s" % [String(cur_spec.get("label", "")), String(cur_spec.get("desc", ""))]

	# ⑤ 右侧抽屉内容刷新
	var need := _season_grain_need()
	var next_sec := maxi(1, roundi(SEASON_SECONDS - season_timer))
	var grow_hint := "席位已满(建四合院扩席)" if artisans >= artisan_capacity else ("下季自动入籍 +1 匠！" if grain >= need * 1.5 else "备粮 ≥ %d 份可吸引新匠" % roundi(need * 1.5))
	grain_detail_lbl.text = "季耗口粮 %d 份 · 磨坊季产 %d 份 · %d秒后季结\n增员：%s  |  品质：%d分 · 出逃：%d人" % [
		roundi(need), roundi(_estimated_season_grain_prod()), next_sec, grow_hint, roundi(base_quality), total_desertions
	]
	market_grain_btn.text = "籴粮+2 · %d两" % roundi(float(era["grain_price"]) * 2.0)

	_refresh_warehouse_drawer_visual()

	_clear_children(civilian_box)
	# 顶部常驻：当前时令风尚与考成影响提示卡
	var tr_info := CivilianMarketEngine.get_trend(active_trend_id)
	var trend_panel := PanelContainer.new()
	trend_panel.add_theme_stylebox_override("panel", _style_box(Color("efe5cc"), COL_GOLD, 1, 6, 8, 5))
	var trend_lbl := Label.new()
	trend_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	trend_lbl.add_theme_font_size_override("font_size", 11)
	trend_lbl.add_theme_color_override("font_color", COL_INK)
	trend_lbl.text = "【风尚】%s\n%s\n【考成】%s" % [String(tr_info["name"]), String(tr_info["desc"]), _exam_buff_desc()]
	trend_panel.add_child(trend_lbl)
	civilian_box.add_child(trend_panel)

	for i in range(civilian_orders.size()):
		var ord := civilian_orders[i]
		var rem_sec := maxi(0, roundi(float(ord.get("remaining", float(ord.get("duration", 95.0))))))
		var fine_val := roundi(float(ord.get("penalty_silver", 10.0)))
		var aud_str := CivilianMarketEngine.format_audience_summary(ord)
		var cb := Button.new()
		cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cb.focus_mode = Control.FOCUS_NONE
		cb.add_theme_font_size_override("font_size", 12)
		var tag := "【急】" if bool(ord.get("urgent", false)) else ""
		cb.text = "%s%s  [剩%ds]\n  %s · 逾期罚%d两" % [tag, String(ord["title"]), rem_sec, aud_str, fine_val]
		if rem_sec <= 25 or bool(ord.get("urgent", false)):
			cb.add_theme_stylebox_override("normal", _style_box(Color("f7e4dd"), COL_CINNABAR, 1, 6, 8, 5))
			cb.add_theme_color_override("font_color", COL_CINNABAR)
		var idx := i
		cb.pressed.connect(func() -> void: _open_civilian_desk(idx))
		civilian_box.add_child(cb)

	var goal_lines: Array[String] = []
	match era_index:
		0:
			goal_lines.append("%s 建水车赋能磨坊/染坊" % ("✓" if era_goals_done.has("y1") else "○"))
			goal_lines.append("%s 仓廪充盈扩至≥5匠且零出逃" % ("✓" if era_goals_done.has("y2") else "○"))
			goal_lines.append("%s 零失误交付永乐官服敕令" % ("✓" if era_goals_done.has("y3") else "○"))
		1:
			goal_lines.append("%s 战时稳粮（本幕零匠人出逃）" % ("✓" if era_goals_done.has("j1") else "○"))
			goal_lines.append("%s 限期交付景泰军礼曳撒" % ("✓" if era_goals_done.has("j2") else "○"))
			goal_lines.append("%s 稳住朝廷考成 ≥ 60" % ("✓" if era_goals_done.has("j3") else "○"))
		2:
			goal_lines.append("%s 花楼双人满编织出织金袍料" % ("✓" if era_goals_done.has("w1") else "○"))
			goal_lines.append("%s 售出高溢价民间昏礼华服" % ("✓" if era_goals_done.has("w2") else "○"))
			goal_lines.append("%s 通过万历考成大典验收" % ("✓" if era_goals_done.has("w3") else "○"))
	goal_lbl.text = "\n".join(goal_lines)

	_clear_children(ability_box)
	var done_cnt := _current_era_goal_count()
	var abilities: Array = era["abilities"]
	var unlocked_in_era := 0
	for ab in abilities:
		if unlocked_abilities.has(String(ab["id"])):
			unlocked_in_era += 1
	for ab in abilities:
		var aid := String(ab["id"])
		var ab_btn := Button.new()
		ab_btn.focus_mode = Control.FOCUS_NONE
		ab_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_on := unlocked_abilities.has(aid)
		ab_btn.text = ("✓ " if is_on else "★ ") + String(ab["label"])
		ab_btn.tooltip_text = String(ab["desc"])
		ab_btn.disabled = is_on or unlocked_in_era >= done_cnt
		ab_btn.pressed.connect(func() -> void:
			unlocked_abilities[aid] = true
			_toast("免费点亮时代能力【%s】：%s" % [String(ab["label"]), String(ab["desc"])], COL_GOLD)
			_refresh_all_ui()
		)
		ability_box.add_child(ab_btn)


func _toast(msg: String, col: Color = COL_INK) -> void:
	if toast_lbl == null or toast_panel == null:
		return
	toast_lbl.text = msg
	toast_lbl.add_theme_color_override("font_color", col)
	toast_panel.visible = true
	toast_timer = 4.2


func _show_event_modal(title: String, body: String, actions: Array, border_col: Color) -> void:
	_clear_children(modal_host)
	modal_host.visible = true
	paused = true

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.11, 0.13, 0.12, 0.56)
	modal_host.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_host.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 0)
	panel.add_theme_stylebox_override("panel", _style_box(Color("f7f0e1"), border_col, 2, 10, 22, 18, true))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var tl := Label.new()
	tl.text = title
	tl.add_theme_font_override("font", font_serif)
	tl.add_theme_font_size_override("font_size", 21)
	tl.add_theme_color_override("font_color", border_col)
	vb.add_child(tl)

	var bl := Label.new()
	bl.text = body
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.add_theme_font_size_override("font_size", 14)
	bl.add_theme_color_override("font_color", COL_INK)
	vb.add_child(bl)

	var hb := VBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	vb.add_child(hb)

	for act in actions:
		var btn := Button.new()
		btn.text = String(act["label"])
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0, 38)
		btn.disabled = bool(act.get("disabled", false))
		btn.add_theme_color_override("font_color", COL_IVORY)
		btn.add_theme_stylebox_override("normal", _style_box(COL_TEAL, COL_TEAL, 1, 6, 12, 6))
		btn.add_theme_stylebox_override("hover", _style_box(COL_TEAL_LIGHT, COL_TEAL, 1, 6, 12, 6))
		var cb: Callable = act["cb"]
		btn.pressed.connect(func() -> void:
			modal_host.visible = false
			if not game_over:
				paused = false
			cb.call()
			_refresh_all_ui()
		)
		hb.add_child(btn)


func _clear_children(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()


# === 细分可视化库房（原料 / 五维布匹 / 补子冠饰 / 已制成衣柜） ===

func _init_subdivided_warehouse() -> void:
	fabric_stock.clear()
	garment_stock.clear()
	# 与初始 inv["plain_cloth"] == 1 严格同步，入库首匹棉·绢·素色
	if int(inv.get("plain_cloth", 0)) > 0:
		fabric_stock.append({
			"spec": FabricSpec.normalize({"material": "cotton", "weave": "juan", "jacquard": "none", "dye": "plain", "embroidery": "none"}),
			"qty": int(inv.get("plain_cloth", 1)),
			"quality": 65,
			"tier": "plain_cloth",
		})


func _fabric_spec_key(spec: Dictionary) -> String:
	var s := FabricSpec.normalize(spec)
	return "%s|%s|%s|%s|%s" % [s["material"], s["weave"], s["jacquard"], s["dye"], s["embroidery"]]


func _add_fabric_stock(spec: Dictionary, qty: int = 1, quality: int = 65, forced_tier: String = "") -> void:
	var s := FabricSpec.normalize(spec)
	var tier := forced_tier if not forced_tier.is_empty() else FabricSpec.to_inventory_fabric_id(s)
	inv[tier] = int(inv.get(tier, 0)) + qty
	var key := _fabric_spec_key(s)
	for rec in fabric_stock:
		if _fabric_spec_key(rec["spec"]) == key:
			rec["qty"] = int(rec["qty"]) + qty
			rec["quality"] = maxi(int(rec.get("quality", 60)), quality)
			return
	fabric_stock.append({
		"spec": s,
		"qty": qty,
		"quality": quality,
		"tier": tier,
	})


func _consume_fabric_stock(spec: Dictionary, fallback_tier: String) -> void:
	if not spec.is_empty():
		var key := _fabric_spec_key(spec)
		for i in range(fabric_stock.size()):
			var rec := fabric_stock[i]
			if _fabric_spec_key(rec["spec"]) == key and int(rec["qty"]) > 0:
				rec["qty"] = int(rec["qty"]) - 1
				if int(rec["qty"]) <= 0:
					fabric_stock.remove_at(i)
				return
	# 若未精确匹配，则按同料档先进先出扣减
	for i in range(fabric_stock.size()):
		var rec := fabric_stock[i]
		if String(rec.get("tier", "")) == fallback_tier and int(rec["qty"]) > 0:
			rec["qty"] = int(rec["qty"]) - 1
			if int(rec["qty"]) <= 0:
				fabric_stock.remove_at(i)
			return


func _get_costume_tex(rel_path: String) -> Texture2D:
	if rel_path.is_empty():
		return null
	if _ui_tex_cache.has(rel_path):
		return _ui_tex_cache[rel_path]
	var full := "res://assets/costumes/" + rel_path
	var tex: Texture2D = null
	if ResourceLoader.exists(full):
		tex = load(full) as Texture2D
	if tex == null and FileAccess.file_exists(full):
		var img := Image.load_from_file(ProjectSettings.globalize_path(full))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	_ui_tex_cache[rel_path] = tex
	return tex


func _make_mini_fabric_swatch(spec: Dictionary, sz: Vector2) -> ColorRect:
	var s := FabricSpec.normalize(spec)
	var m_info := FabricSpec.find_item(FabricSpec.MATERIALS, s["material"])
	var w_info := FabricSpec.find_item(FabricSpec.WEAVES, s["weave"])
	var j_info := FabricSpec.find_item(FabricSpec.JACQUARDS, s["jacquard"])
	var d_info := FabricSpec.find_item(FabricSpec.DYES, s["dye"])
	var e_info := FabricSpec.find_item(FabricSpec.EMBROIDERIES, s["embroidery"])
	var rect := ColorRect.new()
	rect.custom_minimum_size = sz
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = FABRIC_SHADER
	mat.set_shader_parameter("use_bolt_mask", 0.0)
	mat.set_shader_parameter("dye_fill", 1.0)
	mat.set_shader_parameter("weave_tex", _get_costume_tex(FabricSpec.weave_texture_rel_path(s)))
	mat.set_shader_parameter("jacquard_tex", _get_costume_tex("patterns/%s.png" % String(j_info["pattern_id"])))
	var emb_rel := String(e_info["file"])
	mat.set_shader_parameter("embroidery_tex", _get_costume_tex(emb_rel) if not emb_rel.is_empty() else _get_costume_tex("patterns/plain.png"))
	mat.set_shader_parameter("dye_color", d_info["color"])
	mat.set_shader_parameter("last_dye_color", d_info["color"])
	mat.set_shader_parameter("weave_repeat", 1.6)
	mat.set_shader_parameter("material_contrast", float(m_info["contrast"]))
	mat.set_shader_parameter("sheen_strength", clampf(float(m_info["sheen"]) + float(w_info["sheen_add"]), 0.05, 0.95))
	mat.set_shader_parameter("openwork_strength", float(w_info["openwork"]))
	mat.set_shader_parameter("gold_strength", float(w_info["gold"]))
	mat.set_shader_parameter("jacquard_scale", float(j_info["scale"]) * 0.42)
	mat.set_shader_parameter("jacquard_strength", float(j_info["strength"]))
	mat.set_shader_parameter("embroidery_scale", float(e_info["scale"]) * 0.48)
	mat.set_shader_parameter("embroidery_strength", float(e_info["strength"]))
	rect.material = mat
	return rect


func _open_warehouse_modal(initial_tab: String = "all") -> void:
	if warehouse_modal:
		warehouse_modal.call("open_warehouse", grain, inv, fabric_stock, garment_stock, current_phase, initial_tab)


func _refresh_warehouse_drawer_visual() -> void:
	var fab_total := 0
	for r in fabric_stock:
		fab_total += int(r.get("qty", 0))
	var orn_total := int(inv.get("badge", 0)) + int(inv.get("gold_badge", 0))

	for sid in inv_subtab_btns:
		var sb: Button = inv_subtab_btns[sid]
		var on := String(sid) == warehouse_subtab
		match String(sid):
			"raw": sb.text = "原料"
			"fabrics": sb.text = "布匹(%d)" % fab_total
			"ornaments": sb.text = "补饰(%d)" % orn_total
		sb.add_theme_stylebox_override("normal", _style_box(COL_TEAL if on else COL_PAPER_DEEP, COL_TEAL if on else COL_BORDER, 1, 4, 6, 3))
		sb.add_theme_color_override("font_color", COL_IVORY if on else COL_INK)

	_clear_children(inv_grid)
	_clear_children(inv_visual_box)

	if warehouse_subtab == "raw":
		inv_grid.visible = true
		inv_visual_box.visible = false
		var raw_keys: Array[String] = ["raw_grain", "cotton", "ramie"]
		if current_phase >= 2: raw_keys.append("plant_dye")
		if current_phase >= 3: raw_keys.append_array(["silkworm", "raw_silk"])
		if current_phase >= 4: raw_keys.append("gold_thread")
		for k in raw_keys:
			var qty := int(inv.get(k, 0))
			var pill := PanelContainer.new()
			pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pill.add_theme_stylebox_override("panel", _style_box(COL_PAPER_DEEP if qty > 0 else Color("ede7da"), COL_GOLD if qty > 0 else Color("cfc2a8"), 1, 5, 5, 4))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			pill.add_child(row)
			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(24, 24)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture = _get_costume_tex("warehouse_icons/%s.png" % k)
			ic.modulate = Color(1, 1, 1, 1.0 if qty > 0 else 0.45)
			row.add_child(ic)
			var pl := Label.new()
			pl.text = "%s  %d" % [String(RES_NAMES[k]), qty]
			pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pl.add_theme_font_size_override("font_size", 12)
			pl.add_theme_color_override("font_color", COL_INK if qty > 0 else COL_INK_MUTED)
			row.add_child(pl)
			inv_grid.add_child(pill)

	elif warehouse_subtab == "fabrics":
		inv_grid.visible = false
		inv_visual_box.visible = true
		var shown := 0
		for rec in fabric_stock:
			var qty := int(rec.get("qty", 0))
			if qty <= 0:
				continue
			if shown >= 5:
				break
			var spec: Dictionary = FabricSpec.normalize(rec["spec"])
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _style_box(COL_PAPER_DEEP, COL_GOLD, 1, 5, 6, 4))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 7)
			card.add_child(row)
			var sw := _make_mini_fabric_swatch(spec, Vector2(36, 26))
			row.add_child(sw)
			var lbl := Label.new()
			lbl.text = "%s·%s·%s" % [
				String(FabricSpec.find_item(FabricSpec.MATERIALS, spec["material"])["label"]),
				String(FabricSpec.find_item(FabricSpec.WEAVES, spec["weave"])["label"]),
				String(FabricSpec.find_item(FabricSpec.DYES, spec["dye"])["label"]),
			]
			if String(spec["jacquard"]) != "none":
				lbl.text += "·提花"
			if String(spec["embroidery"]) != "none":
				lbl.text += "·绣"
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", COL_INK)
			row.add_child(lbl)
			var ql := Label.new()
			ql.text = "×%d" % qty
			ql.add_theme_font_size_override("font_size", 13)
			ql.add_theme_color_override("font_color", COL_CINNABAR)
			row.add_child(ql)
			card.tooltip_text = FabricSpec.format_tags(spec)
			inv_visual_box.add_child(card)
			shown += 1
		if shown == 0:
			var emp := Label.new()
			emp.text = "暂无在库布匹，请开动织机坊或染坊。"
			emp.add_theme_font_size_override("font_size", 12)
			emp.add_theme_color_override("font_color", COL_INK_MUTED)
			inv_visual_box.add_child(emp)
		elif fabric_stock.size() > 5:
			var more := Button.new()
			more.text = "查看全部 %d 种细分布匹 →" % fabric_stock.size()
			more.focus_mode = Control.FOCUS_NONE
			more.add_theme_font_size_override("font_size", 11)
			more.pressed.connect(func() -> void: _open_warehouse_modal("fabrics"))
			inv_visual_box.add_child(more)

	else:
		inv_grid.visible = false
		inv_visual_box.visible = true
		for pair in [["badge", "文武官补", "badges/wen_kongque.png"], ["gold_badge", "一品织金仙鹤补", "badges/wen_he.png"]]:
			var k := String(pair[0])
			var qty := int(inv.get(k, 0))
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _style_box(COL_PAPER_DEEP, COL_GOLD if qty > 0 else Color("cfc2a8"), 1, 5, 6, 4))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			card.add_child(row)
			var tr := TextureRect.new()
			tr.custom_minimum_size = Vector2(28, 28)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture = _get_costume_tex(String(pair[2]))
			tr.modulate = Color(1, 1, 1, 1.0 if qty > 0 else 0.45)
			row.add_child(tr)
			var lbl := Label.new()
			lbl.text = String(pair[1])
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", COL_INK)
			row.add_child(lbl)
			var ql := Label.new()
			ql.text = "%d 枚" % qty
			ql.add_theme_font_size_override("font_size", 12)
			ql.add_theme_color_override("font_color", COL_CINNABAR if qty > 0 else COL_INK_MUTED)
			row.add_child(ql)
			inv_visual_box.add_child(card)
		var gbtn := Button.new()
		gbtn.text = "已交付成品衣柜：%d 件（点此全览）" % garment_stock.size()
		gbtn.focus_mode = Control.FOCUS_NONE
		gbtn.add_theme_font_size_override("font_size", 11)
		gbtn.pressed.connect(func() -> void: _open_warehouse_modal("garments"))
		inv_visual_box.add_child(gbtn)
