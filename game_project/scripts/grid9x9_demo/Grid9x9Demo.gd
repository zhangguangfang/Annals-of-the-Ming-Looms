extends Node3D
class_name Grid9x9Demo

const SONGTING_MAP := preload("res://assets/songting/map.glb")
const WAREHOUSE_PATH := "res://assets/songting/warehouse_1x1.glb"
const STORAGE_IDS := ["warehouse", "official_granary"]
var START_WAREHOUSE_CELL := Vector2i(6, 1)
const DAY_NIGHT_DAY_TEX := preload("res://assets/songting/ui/resources/day_night_day.png")
const DAY_NIGHT_NIGHT_TEX := preload("res://assets/songting/ui/resources/day_night_night.png")
const SONGTING_MEADOW := preload("res://scripts/grid9x9_demo/SongtingMeadow.gdshader")
const NETWORKS := preload("res://scripts/grid9x9_demo/SongtingNetworks.gd")
const ConstructionArt := preload("res://scripts/grid9x9_demo/ConstructionArt.gd")
const LandmarkArt := preload("res://scripts/grid9x9_demo/LandmarkArt.gd")
const Landmarks := preload("res://scripts/grid9x9_demo/Landmarks.gd")
const FIELD_CROPS := ["wheat_field", "cotton_field", "ramie_field"]
const INSTANT_BUILDS := ["road", "grain_field", "silkworm_house", "mulberry_field", "wall", "gate", "forest", "rocks"] + FIELD_CROPS
const MILL_RADIUS := 2
const MILL_BONUS := 1.30
const FarmArt := preload("res://scripts/grid9x9_demo/FarmArt.gd")
const NATURE := {
	"forest": [preload("res://assets/songting/forest_1.scn"), preload("res://assets/songting/forest_2.scn"), preload("res://assets/songting/forest_3.scn")],
	"rocks": [preload("res://assets/songting/rocks_1.scn"), preload("res://assets/songting/rocks_2.scn"), preload("res://assets/songting/rocks_3.scn")],
}
var next_nature := {}

const YUDENG_SCENE := "res://Fuyue_City/Yudeng.tscn"
const YONGLE_TAILOR_GLB := "res://Fuyue_City/Art/Model/Yongle_Tailor_Shop_Town.glb"
const SONGTING_MODELS := {
	"mulberry_field": preload("res://assets/songting/mulberry_field_1x1.glb"),
	"tailor_v2": preload("res://assets/songting/tailor_shop_1x1_v2.glb"),
	"ink_workshop": preload("res://assets/songting/ink_workshop_1x1.glb"),
	"blacksmith": preload("res://assets/songting/blacksmith_1x1.glb"),
	"porcelain_workshop": preload("res://assets/songting/porcelain_workshop_1x1.glb"),
	"academy": preload("res://assets/songting/yunjian_academy_2x2.glb"),
	"office": preload("res://assets/songting/yamen_2x2.glb"),
	"residence": preload("res://assets/songting/courtyard_house_1x1.glb"),
	"mill": preload("res://assets/songting/mill_workshop_1x1.glb"),
	"grain_field": preload("res://assets/songting/grain_field_1x1.glb"),
	"wheat_field": preload("res://assets/songting/wheat_field_1x1.glb"),
	"ramie_field": preload("res://assets/songting/ramie_field_1x1.glb"),
	"cotton_field": preload("res://assets/songting/mulberry_field_1x1.glb"),
	"silkworm_house": preload("res://assets/songting/spinning_hall_1x1.glb"),
	"loom": preload("res://assets/songting/weaving_hall_1x1.glb"),
	"jacquard_loom": preload("res://assets/songting/jacquard_loom_1x1.glb"),
	"spinning_hall": preload("res://assets/songting/spinning_hall_1x1.glb"),
	"dye_workshop": preload("res://assets/songting/dye_workshop_2x2.glb"),
	"silk_wash": preload("res://assets/songting/silk_reeling_yard_1x1.glb"),
	"gold_silver": preload("res://assets/songting/gold_silver_workshop_1x1.glb"),
	"embroidery_workshop": preload("res://assets/songting/embroidery_workshop_1x1.glb"),
	"embroidery_tailor": preload("res://assets/songting/tailor_shop_1x1.glb"),
	"kesi_workshop": preload("res://assets/songting/kesi_workshop_1x1.glb"),
	"painter": preload("res://assets/songting/painter_workshop_1x1.glb"),
	"village_house": preload("res://assets/songting/village_house_1x1.glb"),
	"house_i": preload("res://assets/songting/house_i_1x1.glb"),
	"house_l": preload("res://assets/songting/house_l_1x1.glb"),
	"market_stalls": preload("res://assets/songting/market_1x1.glb"),
	"official_granary": preload("res://assets/songting/official_granary_2x2.glb"),
	"river_dock": preload("res://assets/songting/dock_2x2.glb"),
	"pagoda": preload("res://assets/songting/baoen_pagoda_2x2.glb"),
	"garden": preload("res://assets/songting/daguanyuan_4x4.glb"),
	"city_god": preload("res://assets/songting/city_god_temple_3x3.glb"),
	"temple": preload("res://assets/songting/confucian_temple_3x3.glb"),
}

const DESK_SCRIPT := preload("res://scripts/grid9x9_demo/GarmentDeskModal.gd")
const CivilianMarketEngine := preload("res://scripts/grid9x9_demo/CivilianMarketEngine.gd")
const WAREHOUSE_SCRIPT := preload("res://scripts/grid9x9_demo/WarehouseModal.gd")
const FABRIC_SHADER := preload("res://scripts/grid9x9_demo/FabricSwatch.gdshader")
const FabricSpec := preload("res://scripts/grid9x9_demo/FabricSpec.gd")
const Resident := preload("res://scripts/grid9x9_demo/SongtingResident.gd")
const LABEL_3D_FONT := preload("res://assets/fonts/MingKai.tres")
const DEFAULT_RESIDENT_NAMES_FILE := "user://ming_resident_names.json"

var GRID_N := 9
var town_offset := Vector2i.ZERO
var max_zoom := 19.0
const CELL_M := Resident.CELL_M
var GRID_CENTER := (GRID_N - 1) * 0.5
var HALF_EXTENT := GRID_N * CELL_M * 0.5
var OFFICE_CELLS := [Vector2i(4, 1), Vector2i(5, 1), Vector2i(4, 2), Vector2i(5, 2)]
const IRRIGATED_BUILDINGS := ["grain_field", "wheat_field", "cotton_field", "ramie_field", "silkworm_house", "mulberry_field", "mill", "dye_workshop", "silk_wash"]
const SEASON_SECONDS := 18.0
const RESOURCE_MONTH_SECONDS := SEASON_SECONDS / 3.0
const RESOURCE_FRAME_PATH := "res://assets/songting/ui/resources/Gemini_Generated_Image_4f57ef77ce8a0efc.png"
const CAMERA_FOCUS_HEIGHT := 0.16 * CELL_M
const CAMERA_DISTANCE := 19.0 * CELL_M
const HOME_YAW := PI / 4.0
const HOME_PITCH := 0.78
var HOME_ZOOM := 16.5
const MIN_CAMERA_PITCH := asin((1.65 * CELL_M - CAMERA_FOCUS_HEIGHT) / CAMERA_DISTANCE)
const MAX_CAMERA_PITCH := deg_to_rad(82.0)
const OUTSIDE := Vector2i(-99, -99)

# === 宣纸宋韵配色体系 ===
const COL_PAPER := Color("f7f1e3ec")
const COL_PAPER_DEEP := Color("ece2cd")
const COL_INK := Color("1c2b28")
const COL_INK_MUTED := Color("33443e")
const COL_TEAL := Color("1f4d45")
const COL_TEAL_LIGHT := Color("2c645a")
const COL_CINNABAR := Color("9e3427")
const COL_GOLD := Color("79521c")
const COL_BORDER := Color("b9a47c")
const COL_IVORY := Color("faf4e6")

const ERAS := [
	{
		"id": "yongle", "name": "第一幕 · 永乐盛世 · 礼乐初定", "short": "永乐",
		"year_start": 1409, "year_end": 1424, "duration": 360.0,
		"grain_price": 3.0,
		"court_fabric_order": {
			"kind": "court", "order_type": "fabric", "id": "court_fabric_yongle",
			"title": "永乐岁造 · 官青云纹丝绢",
			"desc": "【官府布料敕令】按「材质→织法→提花→染色→绣花」织造：丝 · 绢 · 四合如意云 · 青 · 无，品质 ≥ 65！",
			"req_fabric_spec": {"material": "silk", "weave": "juan", "jacquard": "cloud", "dye": "blue", "embroidery": "none"},
			"batch_qty": 12, "quality_min": 65.0, "payout": 55.0, "exam_gain": 8.0,
		},
		"court_order": {
			"kind": "court", "order_type": "garment", "id": "court_yongle",
			"title": "永乐朝会 · 三品文官绯红孔雀圆领补服",
			"desc": "【官府成衣敕令】布料：丝·绢·四合如意云·绯·无；版型：长袍·文武圆领补服；配孔雀补，品质 ≥ 70！",
			"req_fabric_spec": {"material": "silk", "weave": "juan", "jacquard": "cloud", "dye": "crimson", "embroidery": "none"},
			"req_form_category": "robe",
			"req_form": "civil_round_collar", "req_fabrics": ["robe_fabric", "gold_brocade"],
			"req_dye": "crimson", "req_badge": "civil", "req_gold": false, "quality_min": 70.0,
			"batch_qty": 12, "duration": 270.0, "payout": 115.0, "exam_gain": 15.0,
			"fail_title": "【礼部申饬 · 永乐岁造误期】",
			"fail_silver": 25.0, "fail_exam": 20.0, "fail_debuff_seasons": 1, "fail_conscript": false,
		},
		"abilities": [
			{"id": "baifu_flow", "label": "白浮清流", "desc": "磨坊与漂染产速 +20%"},
			{"id": "libu_praise", "label": "礼部嘉许", "desc": "朝廷官服补助银 +20%"},
		],
	},
	{
		"id": "hongzhi", "name": "第二幕 · 弘治中兴 · 务本崇俭", "short": "弘治",
		"year_start": 1488, "year_end": 1505, "duration": 360.0,
		"grain_price": 3.0,
		"court_fabric_order": {
			"kind": "court", "order_type": "fabric", "id": "court_fabric_hongzhi",
			"title": "弘治赈济 · 古褐平纹麻布",
			"desc": "【官府布料敕令】赈济灾户，征耐用麻布！须按规制：麻 · 绢 · 无提花 · 褐色 · 无绣花（麻仅限绢织无提花），品质 ≥ 60！",
			"req_fabric_spec": {"material": "ramie", "weave": "juan", "jacquard": "none", "dye": "brown", "embroidery": "none"},
			"batch_qty": 18, "quality_min": 60.0, "payout": 65.0, "exam_gain": 10.0,
		},
		"court_order": {
			"kind": "court", "order_type": "garment", "id": "court_hongzhi",
			"title": "弘治校阅 · 武官玄色虎豹曳撒",
			"desc": "【官府成衣敕令】布料：丝·罗·海水江崖纹·玄·无；版型：长袍·武官曳撒；配虎豹补，品质 ≥ 75！",
			"req_fabric_spec": {"material": "silk", "weave": "luo", "jacquard": "sea_cliff", "dye": "black", "embroidery": "none"},
			"req_form_category": "robe",
			"req_form": "military_yesa", "req_fabrics": ["robe_fabric", "gold_brocade"],
			"req_dye": "black", "req_badge": "military", "req_gold": false, "quality_min": 75.0,
			"batch_qty": 16, "duration": 240.0, "payout": 140.0, "exam_gain": 15.0,
			"fail_title": "【校阅误期 · 御史弹劾】",
			"fail_silver": 35.0, "fail_exam": 30.0, "fail_debuff_seasons": 1, "fail_conscript": true,
		},
		"abilities": [
			{"id": "rush_shift", "label": "急造班次", "desc": "棉田、麻田、蚕室与织作坊产速 +30%"},
			{"id": "military_farm", "label": "劝农稳粮", "desc": "良田磨坊产粮 +25%，品质 +8"},
		],
	},
	{
		"id": "wanli", "name": "第三幕 · 万历维新 · 礼奢宁俭", "short": "万历",
		"year_start": 1573, "year_end": 1582, "duration": 420.0,
		"grain_price": 4.0,
		"court_fabric_order": {
			"kind": "court", "order_type": "fabric", "id": "court_fabric_wanli",
			"title": "万历内府 · 深紫江崖彩云锦",
			"desc": "【官府布料敕令】内府岁造紫草深紫御锦！须按规制：丝 · 锦 · 海水江崖纹 · 深紫 · 彩云绣（锦必配提花），品质 ≥ 78！",
			"req_fabric_spec": {"material": "silk", "weave": "jin", "jacquard": "sea_cliff", "dye": "deep_purple", "embroidery": "embroidered_cloud"},
			"batch_qty": 15, "quality_min": 78.0, "payout": 110.0, "exam_gain": 12.0,
		},
		"court_order": {
			"kind": "court", "order_type": "garment", "id": "court_wanli",
			"title": "万历大典 · 一品仙鹤织金妆花朝服",
			"desc": "【官府成衣敕令】布料：丝·锦·四合如意云·绯·仙鹤祥瑞绣；版型：长袍·圆领补服；织入金线配仙鹤补，品质 ≥ 80！",
			"req_fabric_spec": {"material": "silk", "weave": "jin", "jacquard": "cloud", "dye": "crimson", "embroidery": "embroidered_crane"},
			"req_form_category": "robe",
			"req_form": "civil_round_collar", "req_fabrics": ["gold_brocade"],
			"req_dye": "crimson", "req_badge": "gold", "req_gold": true, "quality_min": 80.0,
			"batch_qty": 10, "duration": 300.0, "payout": 210.0, "exam_gain": 20.0,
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
	{"id": "grain_field", "cat": "livelihood", "label": "田地", "short": "产原粮 · 灌田+25%", "cost": 10.0, "workers": 1, "phase": 1, "cycle": 6.0, "badge": Color("c79432"), "desc": "每轮产2份原粮。建成后可原地改种麦田、棉田或麻田。"},
	{"id": "wheat_field", "cat": "livelihood", "label": "种植麦田", "short": "田地改种 · 灌田+25%", "cost": 4.0, "workers": 1, "phase": 1, "cycle": 6.0, "badge": Color("c79432"), "desc": "点击普通田地改种，每轮产2份原粮。沿河灌溉提速25%。"},
	{"id": "cotton_field", "cat": "livelihood", "label": "种植棉田", "short": "田地改种 · 灌田+25%", "cost": 6.0, "workers": 1, "phase": 1, "cycle": 6.0, "badge": Color("759363"), "desc": "点击普通田地改种，每轮产1份棉花。沿河灌溉提速25%。"},
	{"id": "ramie_field", "cat": "livelihood", "label": "种植麻田", "short": "田地改种 · 灌田+25%", "cost": 6.0, "workers": 1, "phase": 1, "cycle": 6.0, "badge": Color("5f854d"), "desc": "点击普通田地改种，每轮产1份苎麻。沿河灌溉提速25%。"},
	{"id": "silkworm_house", "cat": "livelihood", "label": "蚕室", "short": "养蚕 · 产蚕茧", "cost": 14.0, "workers": 1, "phase": 3, "cycle": 6.0, "badge": Color("58855c"), "desc": "利用桑叶养蚕，收获蚕茧，供缫丝坊生产生丝。"},
	{"id": "warehouse", "cat": "livelihood", "label": "仓库", "short": "1×1 · 查看库存", "cost": 12.0, "workers": 0, "phase": 1, "width": 1, "desc": "点击仓库查看库存物资，与官仓共用库存。"},
	{"id": "official_granary", "cat": "livelihood", "label": "官仓", "short": "2×2 · 查看库存", "cost": 32.0, "workers": 0, "phase": 1, "width": 2, "desc": "建成后点击官仓，查看坊市库存物资。"},
	{"id": "mill", "cat": "livelihood", "label": "水力磨坊", "short": "须临河 · 5×5增粮30%", "cost": 18.0, "workers": 1, "phase": 1, "cycle": 6.0, "badge": Color("a66b38"), "desc": "须紧邻已竣工的河道。每轮将2原粮磨成3口粮，通水提速30%，并使周围5×5内田地和麦田增产30%，不叠加。"},
	{"id": "spinning_hall", "cat": "weaving", "label": "打线堂", "short": "1×1 · 装饰", "cost": 12.0, "workers": 0, "phase": 1, "desc": "可摆放纺线作坊模型。"},
	{"id": "loom", "cat": "weaving", "label": "织作坊", "short": "织素布 / 官袍料", "cost": 25.0, "workers": 1, "phase": 1, "cycle": 7.5, "badge": Color("7d6247"), "desc": "1阶棉麻织素布；3阶生丝+染料织基础官用袍料。"},
	{"id": "silk_wash", "cat": "weaving", "label": "缫丝坊", "short": "蚕茧→生丝 · +15品", "cost": 24.0, "workers": 1, "phase": 3, "cycle": 7.0, "badge": Color("477685"), "desc": "第3阶解锁：煮练蚕茧脱胶得优质生丝，官服与补子源头。"},
	{"id": "kesi_workshop", "cat": "weaving", "label": "缂丝作", "short": "1×1 · 装饰", "cost": 16.0, "workers": 0, "phase": 1, "desc": "陈列缂丝织机、梭子与丝线的工艺作坊。"},
	{"id": "jacquard_loom", "cat": "weaving", "label": "提花坊", "short": "2级双人 · 织金袍料", "cost": 65.0, "workers": 2, "phase": 4, "cycle": 9.0, "badge": Color("b8882e"), "desc": "第4阶解锁：点击已建织作坊升级，强制需双人协同织金。"},
	{"id": "dye_workshop", "cat": "crafts", "label": "草木染坊", "width": 2, "short": "2×2 · 沿河建造", "cost": 30.0, "workers": 1, "phase": 2, "cycle": 7.0, "badge": Color("8e3d42"), "desc": "按 R 旋转，使水口对准已竣工的河道。活水使染布提速25%，并提升品质。"},
	{"id": "embroidery_workshop", "cat": "crafts", "label": "绣花房", "short": "1×1 · 装饰", "cost": 14.0, "workers": 0, "phase": 1, "desc": "设有绷架和花样的刺绣工艺陈设。"},
	{"id": "embroidery_tailor", "cat": "crafts", "label": "裁缝成衣坊", "short": "绣官补 / 织金补", "cost": 30.0, "workers": 1, "phase": 1, "cycle": 8.0, "badge": Color("9b453b"), "desc": "承接成衣排产。3阶用生丝和染料绣补子，4阶可加金线绣织金补。"},
	{"id": "gold_silver", "cat": "crafts", "label": "金银作坊", "short": "1×1 · 装饰", "cost": 18.0, "workers": 0, "phase": 1, "desc": "金银细工主题景观。"},
	{"id": "painter", "cat": "crafts", "label": "画坊", "short": "1×1 · 装饰", "cost": 15.0, "workers": 0, "phase": 1, "desc": "丹青与装裱主题景观。"},
	{"id": "market_stalls", "cat": "landmark", "label": "市集摊位", "short": "点击市集接民单 · 民单+2", "cost": 26.0, "workers": 0, "phase": 1, "cycle": 0.0, "badge": Color("b54932"), "desc": "建成后点击市集摊位查看民单，每座市集增加两个订单名额。"},
	Landmarks.PAGODA, Landmarks.GARDEN, Landmarks.TEMPLE, Landmarks.CITY_GOD,
	{"id": "residence", "cat": "housing", "label": "匠坊四合院", "short": "+2匠席 · 粮足入籍", "cost": 18.0, "workers": 0, "phase": 1, "cycle": 0.0, "badge": Color("547562"), "desc": "增加2个匠人席位上限，余粮充盈时自动吸引良匠投奔。"},
	{"id": "village_house", "cat": "housing", "label": "村宅", "short": "1×1 · 装饰", "cost": 8.0, "workers": 0, "phase": 1, "width": 1, "desc": "坊市装饰，占 1 格。"},
	{"id": "house_i", "cat": "housing", "label": "I型民房", "short": "1×1 · 装饰", "cost": 10.0, "workers": 0, "phase": 1, "width": 1, "desc": "坊市装饰，占 1 格。"},
	{"id": "house_l", "cat": "housing", "label": "L型民房", "short": "1×1 · 装饰", "cost": 12.0, "workers": 0, "phase": 1, "width": 1, "desc": "坊市装饰，占 1 格。"},
	{"id": "forest", "cat": "landmark", "label": "树林", "short": "1×1 · 随机三式", "cost": 4.0, "workers": 0, "phase": 1, "desc": "在空地栽植一片树林，三种树丛随机出现。"},
	{"id": "rocks", "cat": "landmark", "label": "石头堆", "short": "1×1 · 随机三式", "cost": 4.0, "workers": 0, "phase": 1, "desc": "在空地叠放一组山石，三种石景随机出现。"},
	{"id": "mulberry_field", "cat": "livelihood", "label": "桑园", "short": "养蚕 · 产蚕茧", "cost": 14.0, "workers": 1, "phase": 3, "cycle": 6.0, "badge": Color("58855c"), "desc": "利用桑叶养蚕，收获蚕茧，供缫丝院生产生丝。"},
	{"id": "silk_market", "cat": "landmark", "label": "绸缎市集", "short": "点击市集接民单 · 民单+2", "cost": 26.0, "workers": 0, "phase": 1, "cycle": 0.0, "badge": Color("b54932"), "desc": "建成后点击绸缎市集查看民单，每座市集增加两个订单名额。"},
	{"id": "blacksmith", "cat": "landmark", "label": "铁匠铺", "short": "1×1 · 装饰", "cost": 14.0, "workers": 0, "phase": 1, "width": 1, "desc": "坊市装饰，占 1 格。"},
	{"id": "porcelain_workshop", "cat": "landmark", "label": "瓷器作坊", "short": "1×1 · 装饰", "cost": 16.0, "workers": 0, "phase": 1, "width": 1, "desc": "坊市装饰，占 1 格。"},
	{"id": "academy", "cat": "landmark", "label": "云笺书院", "short": "2×2 · 装饰", "cost": 42.0, "workers": 0, "phase": 1, "width": 2, "desc": "坊市装饰，占 4 格。"},
	{"id": "tailor_v2", "cat": "crafts", "label": "裁缝铺", "short": "1×1 · 装饰", "cost": 12.0, "workers": 0, "phase": 1, "desc": "挂衣与布匹陈设。"},
	{"id": "ink_workshop", "cat": "crafts", "label": "墨坊", "short": "1×1 · 装饰", "cost": 12.0, "workers": 0, "phase": 1, "desc": "制墨作坊主题景观。"},
	{"id": "yongle_tailor", "cat": "crafts", "label": "永乐裁缝铺", "short": "1×1 · 装饰", "cost": 14.0, "workers": 0, "phase": 1, "desc": "永乐款裁缝铺景观。"},
	{"id": "road", "cat": "networks", "label": "石板道路", "short": "1×1 · 自动拼接", "cost": 2.0, "workers": 0, "phase": 1, "desc": "点击空地铺路，道路自动与相邻路段拼接。"},
	{"id": "wall", "cat": "networks", "label": "城墙", "short": "1×1 · 自动衔接", "cost": 6.0, "workers": 0, "phase": 1, "desc": "沿相邻格铺设城墙，墙端、转角和交汇处自动拼接。"},
	{"id": "gate", "cat": "networks", "label": "城门", "short": "1×1 · 顺墙开门", "cost": 14.0, "workers": 0, "phase": 1, "desc": "在空地或直墙上建城门。自动顺墙转向，门洞可接道路。"},
	{"id": "plain_canal", "cat": "networks", "label": "素河道", "short": "1×1 · 两类河道互通", "cost": 3.0, "workers": 0, "phase": 1, "desc": "点击空地开挖素河道，可接素河道或景观河道。"},
	{"id": "scenic_canal", "cat": "networks", "label": "景观河道", "short": "1×1 · 两类河道互通", "cost": 6.0, "workers": 0, "phase": 1, "desc": "点击空地开挖带河岸装饰的景观河道，可接素河道。"},
	{"id": "bridge", "cat": "networks", "label": "桥梁", "short": "1×1 · 仅架于直河道", "cost": 12.0, "workers": 0, "phase": 1, "desc": "点击已有的素河道或景观河道直段架桥，桥头自动与道路拼接。"},
	{"id": "river_dock", "cat": "networks", "label": "码头", "short": "2×2 · 两格河道", "cost": 24.0, "workers": 0, "phase": 1, "width": 2, "desc": "点击无桥的河道建造。码头沿河铺设，占两格连续河道和同侧两格空岸地。"},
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
const INVENTORY_PHASES := {
	"raw_grain": 1, "cotton": 1, "ramie": 1, "plain_cloth": 1,
	"plant_dye": 2, "colored_cloth": 2,
	"silkworm": 3, "raw_silk": 3, "robe_fabric": 3, "badge": 3,
	"gold_thread": 4, "gold_brocade": 4, "gold_badge": 4,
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

# 五维细分布匹库存 & 已完成成衣柜
var fabric_stock: Array[Dictionary] = []
var garment_stock: Array[Dictionary] = []
var warehouse_subtab := "raw" # raw | fabrics | ornaments
var _ui_tex_cache: Dictionary = {}

var era_index := 0
var era_elapsed := 0.0
# 两幕之间只走纪年，不额外结算生产、工食或敕令。
const INTERLUDE_SECONDS_PER_YEAR := 0.2
const INTERLUDE_REIGNS := [
	[1567, "隆庆"], [1522, "嘉靖"], [1506, "正德"],
	[1465, "成化"], [1457, "天顺"], [1450, "景泰"],
	[1436, "正统"], [1426, "宣德"], [1425, "洪熙"],
]
const INTERLUDES := [
	{"id": "tumu_crisis", "date": 1449.5},
	{"id": "jiajing_feiyu", "date": 1537.0},
]
var interlude_date := 0.0
var interlude_fast := false
var interlude_clock: Button
var flood_time: float
var season_timer := 0.0
var resource_month_timer := 0.0
var resource_month_opening := Vector4i.ZERO
var season_count := 1
var current_phase := 1
var paused := false
var time_speed := 1.0
var game_over := false

# 粮匠联动与恶性事件追踪
var grain_status := "abundant" # abundant | tight | famine
var consecutive_famine_seasons := 0
var total_desertions := 0
var active_landmarks := {}
var era_desertions := 0
var strike_debuff_seasons := 0
var order_fail_debuff_seasons := 0
var conscripted_artisans := 0
var conscript_seasons := 0
var hongzhi_refugee_triggered := false
var market_penalty_seasons := 0

# 订单、风尚、历史急单与时代目标
var court_order: Dictionary = {}
var court_fabric_order: Dictionary = {}
var court_fabric_done := false
var court_remaining := 270.0
var court_done := false
var court_failed := false
var court_urgent_played := false
var collected_order_notified := false
const BatchPlan := preload("res://scripts/grid9x9_demo/BatchPlan.gd")
var production_queue: Array[Dictionary] = []
var batch_serial := 0
var funded_phase := 1
var wanli_funded := false
var civilian_orders: Array[Dictionary] = []
var civilian_sold_count := 0
var civilian_overdue_count := 0
var wanli_luxury_sold := 0
var active_trend_id := "steady_market"
var trend_seasons_left := 2
var triggered_events: Dictionary = {}
var era_flags: Dictionary = {}
var hongzhi_flood_choice := ""
var crafted_gallery: Array[String] = []
var unlocked_abilities: Dictionary = {}
var era_goals_done: Dictionary = {}

# 沙盘与 3D 对象
var occupied: Dictionary = {}
var building_specs_by_id: Dictionary = {}
var selected_build_id := "grain_field"
var build_turn := 0
var active_build_cat := "livelihood"
var active_drawer_tab := "warehouse"
var drawer_open := false
var demolish_mode := false
var free_build := false
var lock_resources := false
var hover_cell := Vector2i(-1, -1)

var terrain_root: Node3D
var meadow_plants := preload("res://scripts/grid9x9_demo/MeadowPlants.gd").new()
var buildings_root: Node3D
var walker_root: Node3D
var resident_root: Node3D
var mill_animations: Array[Dictionary] = []
var walkers: Array[Dictionary] = []
var hover_mesh: MeshInstance3D
var hover_model_root: Node3D
var hover_model: Node3D
var hover_model_id := ""

# 市井百态立体明代小人与自定义改名持久化
var resident_names_path := DEFAULT_RESIDENT_NAMES_FILE
var residents: Array[Resident] = []
var resident_card: PanelContainer
var resident_text: Label
var resident_hint: Label
var hovered_resident: Resident
var editing_resident: Resident
var resident_editor: PanelContainer
var resident_name_input: LineEdit
var resident_locked_meta: Label
var resident_error_label: Label
var resident_reset_button: Button
var resident_master_card: PanelContainer
var resident_master_label: Label
var resident_master_actions: HFlowContainer

# 镜头参数（松汀透视/正北俯视双模式）
var camera: Camera3D
var top_down := false
var cam_target := Vector3(0.0, CAMERA_FOCUS_HEIGHT, 0.0)
var cam_yaw := HOME_YAW
var cam_pitch := HOME_PITCH
var cam_zoom := HOME_ZOOM
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var demo_session := false
var auto_save_last_season := -1
var dragging_orbit := false
var drag_start := Vector2.ZERO

# UI 字体与节点
const HUD_ACTION_FONT_SIZE := 23
const DRAWER_WIDTH := 452.0
const DRAWER_WRAP_WIDTH := 392.0
const DRAWER_TAB_FONT_SIZE := 18
const DRAWER_TITLE_FONT_SIZE := 20
const DRAWER_BODY_FONT_SIZE := 17
const DRAWER_BUTTON_FONT_SIZE := 17
var font_serif := LABEL_3D_FONT
var ui_layer: CanvasLayer
var hud_root: Control
var street := preload("res://scripts/grid9x9_demo/StreetLife.gd").new()
var silver_val_lbl: Label
var grain_val_lbl: Label
var artisan_val_lbl: Label
var exam_val_lbl: Label
var resource_delta_labels: Array[Label] = []
var era_title_lbl: Label
var calendar_year_lbl: Label
var calendar_season_lbl: Label
var era_forward: TextureButton
var era_prompt: ColorRect
var era_question: Label
var speed_upright: Array[Texture2D] = []
var speed_seal: TextureButton
var fast_forward: TextureButton
var fast_mark: TextureRect
var previous_speed := 1.0
var queued_events: Array[Callable] = []
var active_event: Callable
var shown_speed := -1
var free_build_btn := Button.new()
var lock_resources_btn := Button.new()
var debug_console := preload("res://scripts/grid9x9_demo/DebugConsole.gd").new()
var court_overlay: ColorRect
var court_launcher: Button
var court_dates: Array[Label] = []
var court_page: Control
var court_page_key := ""
var court_font := FontVariation.new()
var court_fabric_btn: Button
var court_action_btn: Button
var cat_btns: Dictionary = {}
var dock_cards_row: VBoxContainer
var inspector := preload("res://scripts/grid9x9_demo/BuildingInspector.gd").new()
var build_window: PanelContainer
var build_launcher: TextureButton
var day_night_btn: TextureButton
var build_scroll: ScrollContainer
var build_hint: PanelContainer
var hint_expanded := true
var hint_motion: Tween
var build_paper: Texture2D
var event_scroll_paper: Texture2D
var build_thumbnails := {}
var lesson_build_id := ""
var lesson_build_cat := ""
var dock_desc_lbl: Label
var demolish_tab_btn: Button
var drawer_body_panel: PanelContainer
var drawer_scroll: ScrollContainer
var drawer_slide: Control
var drawer_motion: Tween
var drawer_target_open := true
var drawer_toggle_btn: Button
var drawer_tab_btns: Dictionary = {}
var tab_warehouse: VBoxContainer
var tab_civilian: VBoxContainer
var market_overlay: ColorRect
var tab_goals: VBoxContainer
var grain_detail_lbl: Label
var inv_grid: GridContainer
var inv_visual_box: VBoxContainer
var inv_subtab_btns: Dictionary = {}
var inventory_modal: Control
var warehouse_scene: PackedScene
var inventory_labels: Dictionary = {}
var market_grain_btn: Button
var civilian_box: VBoxContainer
var market_civilian_box: VBoxContainer
var goal_lbl: Label
var ability_box: HBoxContainer
var notice_stack: VBoxContainer
var toast_panel: PanelContainer
var toast_lbl: Label
var toast_timer := 0.0
var modal_host: Control
var desk_modal: Control
var warehouse_modal: Control
var pause_menu: Control
var pause_was_paused := false


var prologue: Node
var bureau := preload("res://scripts/grid9x9_demo/BureauInfo.gd").new()
var drawer_stack: VBoxContainer
var map_toolbar: VBoxContainer
var staff_first := OUTSIDE
var economy := preload("res://scripts/grid9x9_demo/Economy.gd").new(self)
var economy_panel := preload("res://scripts/grid9x9_demo/EconomyPanel.gd").new()
var compendium := preload("res://scripts/grid9x9_demo/Compendium.gd").new()
var masters := preload("res://scripts/grid9x9_demo/Masters.gd").new()
var sound := preload("res://scripts/grid9x9_demo/Soundscape.gd").new()
const EraTransition := preload("res://scripts/grid9x9_demo/EraTransition.gd")
const PauseMenuScript := preload("res://scripts/grid9x9_demo/PauseMenu.gd")
var era_film: EraTransition
var market_buttons := {}

func _apply_brush_cursor() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tex := load("res://assets/ui/brush_cursor.png") as Texture2D
	if tex == null:
		return
	Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, Vector2(10, 10))
	Input.set_custom_mouse_cursor(tex, Input.CURSOR_POINTING_HAND, Vector2(10, 10))


func _ready() -> void:
	_apply_brush_cursor()
	for b in BUILDINGS:
		building_specs_by_id[String(b["id"])] = b
	_init_subdivided_warehouse()
	resource_month_opening = _hud_resource_totals()
	_setup_lighting()
	_setup_camera()
	_build_terrain()
	_place_weaving_office()
	warehouse_scene = _load_warehouse_scene()
	_register_building(START_WAREHOUSE_CELL, "warehouse", 0, 0.0, true)
	_create_hover_cursor()
	_build_ui()
	_add_residents()
	add_child(street)
	street.setup(self, hud_root)
	add_child(sound)
	sound.setup(self)
	_enter_era(0, false)
	_rebuild_dock_cards()
	_refresh_all_ui()
	_update_camera()
	Settings.changed.connect(_on_settings_changed)
	_apply_graphics_settings()
	_apply_ui_settings()
	demo_session = SaveManager.pending_demo
	var pending := SaveManager.consume_pending_load()
	if not pending.is_empty():
		SaveManager.skip_prologue_first_page = false
		_apply_save_state(pending.get("state", pending))
		return
	prologue = preload("res://scripts/grid9x9_demo/Prologue.gd").new()
	add_child(prologue)
	prologue.start(self, SaveManager.skip_prologue_first_page)
	SaveManager.skip_prologue_first_page = false


func _setup_lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("435354")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("edece4")
	env.ambient_light_energy = 0.53
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.15 * CELL_M
	env.ssao_intensity = 1.5
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.73
	env.adjustment_contrast = 0.98
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -30.0, 0.0)
	sun.light_energy = 0.82
	sun.light_color = Color("fff4df")
	sun.shadow_enabled = true
	sun.shadow_bias = 0.025
	sun.shadow_normal_bias = 0.35
	sun.directional_shadow_max_distance = 28.0 * CELL_M
	add_child(sun)
	sun_light = sun


func _on_settings_changed() -> void:
	_apply_graphics_settings()
	_apply_ui_settings()
	if camera != null:
		cam_zoom = minf(cam_zoom, minf(max_zoom, float(Settings.get_value("camera_max_zoom"))))
		_update_camera()


func _apply_graphics_settings() -> void:
	var preset := clampi(int(Settings.get_value("quality_preset")), 0, 2)
	if world_env != null and world_env.environment != null:
		world_env.environment.ssao_enabled = preset <= 1
	if sun_light != null:
		sun_light.shadow_enabled = preset <= 1
	var vp := get_viewport()
	if vp != null:
		vp.msaa_3d = Viewport.MSAA_2X if preset == 0 else Viewport.MSAA_DISABLED
		vp.scaling_3d_scale = 0.85 if preset == 2 else 1.0


func _apply_ui_settings() -> void:
	if build_hint != null:
		build_hint.visible = bool(Settings.get_value("show_hint_panel")) and prologue == null and not build_window.visible
	if not bool(Settings.get_value("show_street_people")):
		for person in residents:
			if is_instance_valid(person):
				person.visible = false
	elif street != null and street.game != null:
		street.refresh()


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.name = "SongtingCamera"
	camera.near = 0.03 * CELL_M
	camera.far = 50.0 * CELL_M
	camera.current = true
	add_child(camera)
	get_viewport().size_changed.connect(_update_camera)
	get_window().focus_exited.connect(_end_camera_drag.bind(false))


func _update_camera() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var view_height := cam_zoom * CELL_M * maxf(1.0, viewport_size.y / maxf(viewport_size.x, 1.0))
	camera.rotation = Vector3(-PI * 0.5, 0.0, 0.0) if top_down else Vector3(-cam_pitch, cam_yaw, 0.0)
	camera.position = cam_target + camera.basis.z * CAMERA_DISTANCE
	if top_down:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = view_height
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = rad_to_deg(2.0 * atan(view_height / (2.0 * CAMERA_DISTANCE)))


func _set_top_down(enabled: bool) -> void:
	top_down = enabled
	_update_camera()


func _reset_camera() -> void:
	cam_target = Vector3(0.0, CAMERA_FOCUS_HEIGHT, 0.0)
	cam_yaw = HOME_YAW
	cam_pitch = HOME_PITCH
	cam_zoom = minf(HOME_ZOOM, minf(max_zoom, float(Settings.get_value("camera_max_zoom"))))
	_set_top_down(false)


func _cell_to_world(cell: Vector2i, y: float = 0.0) -> Vector3:
	return Vector3((float(cell.x) - GRID_CENTER) * CELL_M, y, (float(cell.y) - GRID_CENTER) * CELL_M)


func _world_to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(floori((pos.x + HALF_EXTENT) / CELL_M), floori((pos.z + HALF_EXTENT) / CELL_M))


func _in_grid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < GRID_N and cell.y >= 0 and cell.y < GRID_N


func _build_terrain() -> void:
	terrain_root = Node3D.new()
	terrain_root.name = "Terrain%dx%d" % [GRID_N, GRID_N]
	add_child(terrain_root)
	buildings_root = Node3D.new()
	buildings_root.name = "Buildings"
	add_child(buildings_root)
	resident_root = Node3D.new()
	resident_root.name = "SongtingResidents"
	add_child(resident_root)
	walker_root = Node3D.new()
	walker_root.name = "ArtisanWalkers"
	add_child(walker_root)

	_build_landscape()
	meadow_plants.name = "MeadowPlants"
	terrain_root.add_child(meadow_plants)
	meadow_plants.plant(GRID_N, CELL_M)


func _build_landscape() -> void:
	var map := SONGTING_MAP.instantiate() as Node3D
	map.name = "SongtingLandscape"
	map.scale = Vector3(GRID_N / 3.0, 1.0, GRID_N / 3.0) * CELL_M
	terrain_root.add_child(map)
	_enable_vertex_colors(map)
	for mesh: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
		var part_name := String(mesh.name)
		if part_name.begins_with("Grid_") or part_name in ["Water", "Ripples"]:
			mesh.hide()
		elif part_name == "Terrain":
			var meadow := ShaderMaterial.new()
			meadow.shader = SONGTING_MEADOW
			mesh.material_override = meadow
	_add_songting_grid()


func _add_songting_grid() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = Color("bfc8a2")
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	var line_half_width := 0.009 * CELL_M
	for i in range(GRID_N + 1):
		var line := clampf(i * CELL_M - HALF_EXTENT, -HALF_EXTENT + line_half_width, HALF_EXTENT - line_half_width)
		for horizontal in [false, true]:
			for corner: Vector2 in [
				Vector2(-HALF_EXTENT, line - line_half_width), Vector2(HALF_EXTENT, line - line_half_width),
				Vector2(HALF_EXTENT, line + line_half_width), Vector2(-HALF_EXTENT, line - line_half_width),
				Vector2(HALF_EXTENT, line + line_half_width), Vector2(-HALF_EXTENT, line + line_half_width),
			]:
				mesh.surface_add_vertex(Vector3(corner.x, 0.056, corner.y) if horizontal else Vector3(corner.y, 0.056, corner.x))
	mesh.surface_end()
	var grid := MeshInstance3D.new()
	grid.name = "BuildGrid"
	grid.mesh = mesh
	grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain_root.add_child(grid)


func _enable_vertex_colors(model: Node3D) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			if material:
				material.vertex_color_use_as_albedo = true


func _instantiate_songting(scene: PackedScene, parent: Node3D, scale_in_cells: float = 0.98) -> Node3D:
	var model := scene.instantiate() as Node3D
	_enable_vertex_colors(model)
	var model_scale := 0.85 if scene == SONGTING_MODELS["residence"] else scale_in_cells
	model.scale = Vector3.ONE * CELL_M * model_scale
	parent.add_child(model)
	return model


func _refresh_network_tile(cell: Vector2i) -> void:
	var rec: Dictionary = occupied.get(cell, {})
	var kind := String(rec.get("id", ""))
	if not NETWORKS.MODELS.has(kind):
		return
	var layout := NETWORKS.layout_at(occupied, cell, kind)
	var scene := NETWORKS.model_at(occupied, cell, kind, layout)
	if rec.get("network_scene") == scene and rec.get("network_layout") == layout:
		return
	var root: Node3D = rec["node"]
	if root.get_child_count() > 0:
		var previous := root.get_child(0)
		if rec.has("construction_remaining"):
			root.get_node("ConstructionSite").restore()
		root.remove_child(previous)
		previous.queue_free()
	var model := _instantiate_songting(scene, root, 1.0)
	root.move_child(model, 0)
	model.rotation.y = -layout.y * PI * 0.5
	rec["network_layout"] = layout
	rec["network_scene"] = scene
	if rec.has("construction_remaining"):
		_update_site(rec)


func _refresh_networks(cells: Array[Vector2i]) -> void:
	meadow_plants.sync(occupied)
	var affected := {}
	for cell in cells:
		affected[cell] = true
		for step: Vector2i in NETWORKS.DIRECTIONS:
			affected[cell + step] = true
	for cell: Vector2i in affected.keys():
		var rec: Dictionary = occupied.get(cell, {})
		if rec.get("id") == "gate":
			for step: Vector2i in NETWORKS.DIRECTIONS:
				affected[cell + step] = true
		if rec.get("bridge", false) and NETWORKS.layout_at(occupied, cell, rec["id"]).x != NETWORKS.STRAIGHT:
			var auto_refund := roundf(float(rec.get("bridge_paid_cost", 0.0)) * 0.5)
			rec.erase("bridge_paid_cost")
			if auto_refund > 0.0:
				economy.post("拆建回收", auto_refund)
			_cancel_bridge_site(rec)
			rec.erase("bridge")
			for step: Vector2i in NETWORKS.DIRECTIONS:
				affected[cell + step] = true
	for cell: Vector2i in affected:
		_refresh_network_tile(cell)
	_relocate_trapped_residents()


func _model_label_height(model: Node3D, label_parent: Node3D) -> float:
	var to_local := label_parent.global_transform.affine_inverse()
	var height := 0.0
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var bounds := (to_local * part.global_transform) * part.get_aabb()
		height = maxf(height, bounds.end.y)
	return height + 0.6


func _place_weaving_office() -> void:
	var rec := {"id": "office", "label": "官营织造署", "origin": OFFICE_CELLS[0], "node": null, "label_node": null}
	var root := Node3D.new()
	root.name = "WeavingOffice2x2"
	var center := (_cell_to_world(OFFICE_CELLS.front()) + _cell_to_world(OFFICE_CELLS.back())) * 0.5
	root.position = Vector3(center.x, 0.08, center.z)
	buildings_root.add_child(root)

	var model := _instantiate_songting(SONGTING_MODELS["office"], root)

	rec["node"] = root
	rec["label_node"] = _attach_3d_label(root, "官营织造署", _model_label_height(model, root), Color("fff3d4"))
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

	hover_model_root = Node3D.new()
	hover_model_root.name = "BuildingPreview"
	hover_model_root.position.y = -0.11
	hover_model_root.process_mode = Node.PROCESS_MODE_DISABLED
	hover_model_root.hide()
	hover_mesh.add_child(hover_model_root)


func _attach_3d_label(parent: Node3D, text: String, height: float, color: Color = Color("faf2dc")) -> Label3D:
	var lbl := Label3D.new()
	lbl.font = LABEL_3D_FONT
	lbl.text = text
	lbl.position = Vector3(0.0, height, 0.0)
	lbl.font_size = 34
	lbl.pixel_size = 0.016
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.modulate = color
	lbl.outline_modulate = Color("101b19")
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


func _spawn_building_visual(cell: Vector2i, b_id: String, turn: int = 0) -> Dictionary:
	var root := Node3D.new()
	root.name = "B_%s_%d_%d" % [b_id, cell.x, cell.y]
	var spec: Dictionary = building_specs_by_id[b_id]
	var width := int(spec.get("width", 1))
	var far_cell := cell + Vector2i.ONE * (width - 1)
	root.position = (_cell_to_world(cell, 0.02) + _cell_to_world(far_cell, 0.02)) * 0.5
	root.rotation.y = 0.0 if b_id == "gate" else -turn * PI * 0.5
	buildings_root.add_child(root)
	if NETWORKS.MODELS.has(b_id):
		return {"node": root, "label_node": null}
	var model := _add_building_model(b_id, root)
	if NATURE.has(b_id):
		var style: int = next_nature[b_id]
		next_nature.erase(b_id)
		if hover_model_id == b_id:
			hover_model_id = ""
		return {"node": root, "label_node": null, "style": style}
	var label_h := 6.0
	if SONGTING_MODELS.has(b_id) or b_id == "warehouse":
		label_h = _model_label_height(model, root)
	if b_id == "mill":
		var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if player and not player.get_animation_list().is_empty():
			var clip := player.get_animation_list()[0]
			player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			player.play(clip)
			mill_animations.append({"player": player, "cell": cell})

	var lbl := _attach_3d_label(root, String(spec.get("label", b_id)), label_h)
	return {"node": root, "label_node": lbl}


func _load_warehouse_scene() -> PackedScene:
	if ResourceLoader.exists(WAREHOUSE_PATH):
		return ResourceLoader.load(WAREHOUSE_PATH) as PackedScene
	# 直接运行未完成编辑器导入的项目时，从原始 GLB 构建场景。
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(WAREHOUSE_PATH, state) != OK:
		return null
	var model := document.generate_scene(state)
	if model == null:
		return null
	var scene := PackedScene.new()
	var result := scene.pack(model)
	model.free()
	return scene if result == OK else null


func _add_building_model(b_id: String, root: Node3D) -> Node3D:
	if b_id == "gate":
		return _instantiate_songting(NETWORKS.MODELS.gate[NETWORKS.STRAIGHT], root, 1.0)
	if NATURE.has(b_id):
		if not next_nature.has(b_id):
			next_nature[b_id] = randi_range(0, NATURE[b_id].size() - 1)
		return _instantiate_songting(NATURE[b_id][next_nature[b_id]], root)
	if b_id == "warehouse" and warehouse_scene != null:
		return _instantiate_songting(warehouse_scene, root)
	if SONGTING_MODELS.has(b_id):
		var scale_in_cells := 1.0 if b_id in ["dye_workshop", "river_dock"] else 0.98
		var instance := _instantiate_songting(SONGTING_MODELS[b_id], root, scale_in_cells)
		if b_id == "cotton_field":
			FarmArt.add_cotton(instance)
		elif b_id == "silkworm_house":
			FarmArt.make_silkworm_house(instance)
		return instance

	var model: Node3D = null
	match b_id:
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
		"yongle_tailor":
			var ps := load(YONGLE_TAILOR_GLB) as PackedScene
			if ps:
				model = ps.instantiate() as Node3D
				model.scale = Vector3.ONE * 1.02
				root.add_child(model)

	if model == null:
		model = _make_fallback_box(Color("9d7750"))
		root.add_child(model)
	return model


# === 市井百态立体明代小人（适配松汀 动态沙盘零穿模巡路与姓名自定义） ===

func _add_residents() -> void:
	residents = [
		Resident.new("official", "沈廷仪", 43, "工部侍郎", Vector2i(4, 3), Vector2i.RIGHT, false),
		Resident.new("weaver", "柳青禾", 24, "织工", Vector2i(5, 3), Vector2i.DOWN, false),
		Resident.new("weaver", "顾兰娘", 32, "绣工", Vector2i(6, 2), Vector2i.DOWN, true),
		Resident.new("merchant", "周承裕", 36, "绸商", Vector2i(3, 4), Vector2i.DOWN, false),
		Resident.new("scholar", "谢知远", 23, "书生", Vector2i(5, 5), Vector2i.LEFT, false),
		Resident.new("farmer", "陆阿福", 29, "棉农", Vector2i(2, 4), Vector2i.RIGHT, false),
		Resident.new("woman", "吴蕙娘", 34, "卖花娘", Vector2i(4, 6), Vector2i.UP, false),
		Resident.new("courtesan", "苏月棠", 26, "歌妓", Vector2i(6, 4), Vector2i.LEFT, false),
		Resident.new("porter", "何顺", 31, "脚夫", Vector2i(3, 2), Vector2i.DOWN, false),
		Resident.new("merchant", "方万和", 48, "布商", Vector2i(4, 7), Vector2i.UP, true),
		Resident.new("farmer", "陈大有", 38, "麻农", Vector2i(1, 5), Vector2i.RIGHT, true),
		Resident.new("porter", "石长庚", 39, "挑夫", Vector2i(7, 4), Vector2i.LEFT, true),
		Resident.new("scholar", "陆文澜", 21, "游学士子", Vector2i(4, 5), Vector2i.RIGHT, true),
		Resident.new("woman", "许晚晴", 25, "绸庄掌柜", Vector2i(6, 5), Vector2i.LEFT, true),
	]
	for person in residents:
		resident_root.add_child(person)
		person.map_side = GRID_N
		person.place_on_cell(person.current_cell + town_offset, occupied)
		person.task_completed.connect(_on_resident_task_completed)
	_load_resident_names()
	_sync_master_visuals()
	_build_resident_ui()


func _build_resident_ui() -> void:
	resident_card = PanelContainer.new()
	resident_card.add_theme_stylebox_override("panel", _style_box(Color("202e29f2"), Color("e4bc74"), 1, 7, 10, 8, true))
	resident_card.mouse_filter = Control.MOUSE_FILTER_STOP
	resident_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resident_card.gui_input.connect(_on_resident_card_gui_input)
	hud_root.add_child(resident_card)

	var card_box := VBoxContainer.new()
	card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_box.add_theme_constant_override("separation", 3)
	resident_card.add_child(card_box)

	resident_text = Label.new()
	resident_text.add_theme_font_size_override("font_size", 15)
	resident_text.add_theme_color_override("font_color", Color("ffebbf"))
	resident_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_box.add_child(resident_text)

	resident_hint = Label.new()
	resident_hint.text = "点击人物或此框可修改姓名"
	resident_hint.add_theme_font_size_override("font_size", 11)
	resident_hint.add_theme_color_override("font_color", Color("b9c8a9"))
	resident_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_box.add_child(resident_hint)
	resident_card.hide()

	resident_editor = PanelContainer.new()
	resident_editor.add_theme_stylebox_override("panel", _style_box(Color(0.11, 0.16, 0.14, 0.98), Color("f0ca7c"), 2, 8, 12, 12, true))
	resident_editor.custom_minimum_size = Vector2(288, 0)
	resident_editor.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_root.add_child(resident_editor)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	resident_editor.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	var title := Label.new()
	title.text = "修改人物姓名"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color("f3d99d"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "×"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(30, 26)
	close_btn.pressed.connect(_close_resident_editor)
	header.add_child(close_btn)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	box.add_child(name_row)
	var name_lbl := Label.new()
	name_lbl.text = "姓名"
	name_lbl.custom_minimum_size.x = 38
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color("eadfca"))
	name_row.add_child(name_lbl)

	resident_name_input = LineEdit.new()
	resident_name_input.max_length = Resident.MAX_NAME_LENGTH
	resident_name_input.placeholder_text = "输入自定义姓名（最多%d字）" % Resident.MAX_NAME_LENGTH
	resident_name_input.select_all_on_focus = true
	resident_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resident_name_input.custom_minimum_size = Vector2(180, 34)
	resident_name_input.add_theme_font_size_override("font_size", 15)
	resident_name_input.add_theme_color_override("font_color", Color("fff3d4"))
	resident_name_input.add_theme_color_override("font_placeholder_color", Color("8f9789"))
	resident_name_input.add_theme_color_override("caret_color", Color("f3d99d"))
	resident_name_input.add_theme_stylebox_override("normal", _style_box(Color("18221e"), Color("9b8054"), 1, 5, 6, 6))
	resident_name_input.add_theme_stylebox_override("focus", _style_box(Color("1f2d27"), Color("f0ca7c"), 1, 5, 6, 6))
	resident_name_input.text_submitted.connect(func(_t: String) -> void: _confirm_resident_rename())
	resident_name_input.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
			_close_resident_editor()
			resident_name_input.accept_event()
	)
	resident_name_input.text_changed.connect(func(_t: String) -> void:
		if resident_error_label:
			resident_error_label.hide()
	)
	name_row.add_child(resident_name_input)

	resident_error_label = Label.new()
	resident_error_label.add_theme_font_size_override("font_size", 12)
	resident_error_label.add_theme_color_override("font_color", Color("f0a396"))
	resident_error_label.hide()
	box.add_child(resident_error_label)

	var locked_card := PanelContainer.new()
	locked_card.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.12, 0.10, 0.92), Color("5f543e"), 1, 5, 8, 6))
	box.add_child(locked_card)
	var locked_box := VBoxContainer.new()
	locked_box.add_theme_constant_override("separation", 3)
	locked_card.add_child(locked_box)
	resident_locked_meta = Label.new()
	resident_locked_meta.add_theme_font_size_override("font_size", 13)
	resident_locked_meta.add_theme_color_override("font_color", Color("dcd2ba"))
	locked_box.add_child(resident_locked_meta)
	var lock_note := Label.new()
	lock_note.text = "职业与年龄由身份固定，不可修改"
	lock_note.add_theme_font_size_override("font_size", 11)
	lock_note.add_theme_color_override("font_color", Color("99a896"))
	locked_box.add_child(lock_note)

	resident_master_card = PanelContainer.new()
	resident_master_card.add_theme_stylebox_override("panel", _style_box(Color(0.14, 0.20, 0.16, 0.94), Color("b89756"), 1, 5, 8, 7))
	box.add_child(resident_master_card)
	var master_box := VBoxContainer.new()
	master_box.add_theme_constant_override("separation", 6)
	resident_master_card.add_child(master_box)
	resident_master_label = Label.new()
	resident_master_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resident_master_label.add_theme_font_size_override("font_size", 12)
	resident_master_label.add_theme_color_override("font_color", Color("f4df9e"))
	master_box.add_child(resident_master_label)
	resident_master_actions = HFlowContainer.new()
	resident_master_actions.add_theme_constant_override("h_separation", 6)
	resident_master_actions.add_theme_constant_override("v_separation", 6)
	master_box.add_child(resident_master_actions)
	resident_master_card.hide()

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	box.add_child(actions)
	var save_btn := Button.new()
	save_btn.text = "保存"
	save_btn.focus_mode = Control.FOCUS_NONE
	save_btn.custom_minimum_size = Vector2(78, 32)
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.pressed.connect(func() -> void: _confirm_resident_rename())
	actions.add_child(save_btn)

	resident_reset_button = Button.new()
	resident_reset_button.text = "恢复原名"
	resident_reset_button.focus_mode = Control.FOCUS_NONE
	resident_reset_button.custom_minimum_size = Vector2(88, 32)
	resident_reset_button.pressed.connect(_reset_editing_resident_name)
	actions.add_child(resident_reset_button)

	var cancel_btn := Button.new()
	cancel_btn.text = "取消"
	cancel_btn.focus_mode = Control.FOCUS_NONE
	cancel_btn.custom_minimum_size = Vector2(68, 32)
	cancel_btn.pressed.connect(_close_resident_editor)
	actions.add_child(cancel_btn)
	resident_editor.hide()


func _relocate_trapped_residents() -> void:
	for person in residents:
		if is_instance_valid(person):
			person.ensure_not_trapped(occupied)
	for w in walkers:
		var actor: Resident = w.get("actor")
		if is_instance_valid(actor):
			actor.ensure_not_trapped(occupied)


func _pick_resident(mouse: Vector2) -> Resident:
	if camera == null:
		return null
	var origin := camera.project_ray_origin(mouse)
	var ray := camera.project_ray_normal(mouse)
	var nearest: Resident = null
	var distance := INF
	for person in residents:
		if not is_instance_valid(person):
			continue
		var hit := person.hit_distance(origin, ray)
		if hit < distance:
			nearest = person
			distance = hit
	return nearest


func _on_resident_card_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if hovered_resident != null:
			_open_resident_editor(hovered_resident)
			resident_card.accept_event()


func _open_resident_editor(person: Resident) -> void:
	if person == null or not is_instance_valid(resident_editor) or _modal_blocking():
		return
	sound.play("person")
	editing_resident = person
	hovered_resident = person
	if resident_card:
		resident_card.hide()
	if hover_mesh:
		hover_mesh.hide()
	resident_name_input.text = person.display_name
	resident_locked_meta.text = "年龄：%d 岁\n%s：%s" % [person.age, person.job_title_label(), person.job]
	resident_reset_button.disabled = not person.has_custom_name()
	resident_error_label.hide()
	_refresh_resident_master_card(person)
	resident_editor.show()
	_position_resident_popup(resident_editor, person)
	resident_name_input.grab_focus()
	resident_name_input.select_all()


func _close_resident_editor() -> void:
	editing_resident = null
	if resident_name_input and resident_name_input.has_focus():
		resident_name_input.release_focus()
	if resident_editor:
		resident_editor.hide()
	if resident_error_label:
		resident_error_label.hide()


func _confirm_resident_rename() -> bool:
	if editing_resident == null:
		return false
	var target := editing_resident
	var old_name := target.display_name
	if not target.rename(resident_name_input.text):
		resident_error_label.text = "姓名不能为空，请输入至少 1 个字。"
		resident_error_label.show()
		_position_resident_popup(resident_editor, target)
		resident_name_input.grab_focus()
		return false
	_save_resident_names()
	_sync_master_visuals()
	var updated_name := target.display_name
	var is_master := masters != null and not masters.find_master_by_resident(target.resident_id).is_empty()
	_close_resident_editor()
	if resident_text and hovered_resident == target:
		resident_text.text = target.hover_summary()
	if bureau != null and bureau.archive.visible and bureau.page == 1:
		bureau._refresh_archive()
	if updated_name != old_name:
		var extra := "，名匠列传与署名已同步" if is_master else "（职业与年龄保持不变）"
		_toast("已将「%s」改名为「%s」%s。" % [old_name, updated_name, extra], COL_GOLD)
	return true


func _reset_editing_resident_name() -> void:
	if editing_resident == null:
		return
	var prev := editing_resident.display_name
	editing_resident.reset_name()
	_save_resident_names()
	_sync_master_visuals()
	resident_name_input.text = editing_resident.display_name
	resident_reset_button.disabled = true
	resident_error_label.hide()
	_refresh_resident_master_card(editing_resident)
	if bureau != null and bureau.archive.visible and bureau.page == 1:
		bureau._refresh_archive()
	resident_name_input.grab_focus()
	resident_name_input.select_all()
	if prev != editing_resident.display_name:
		_toast("已恢复原名「%s」。" % editing_resident.display_name, COL_TEAL)


func _on_resident_task_completed(person: Node3D, building_type: String, task_label: String) -> void:
	if masters == null or person == null:
		return
	masters.record_resident_work(String(person.resident_id), building_type, task_label)
	_sync_master_visuals()


func _sync_master_visuals() -> void:
	if masters == null:
		return
	for person in residents:
		if not is_instance_valid(person):
			continue
		var rid := String(person.resident_id)
		var master: Dictionary = masters.find_master_by_resident(rid)
		var mentor: Dictionary = masters.find_mentor_of_resident(rid)
		var badge: String = masters.resident_badge_text(rid, residents)
		var is_master := not master.is_empty()
		var is_chief := is_master and not String(master.get("chief_post", "")).is_empty()
		var is_apprentice := not mentor.is_empty()
		person.set_master_highlight(is_master, is_chief, badge, is_apprentice)


func _refresh_resident_master_card(person: Resident) -> void:
	if not is_instance_valid(resident_master_card) or masters == null or person == null:
		return
	for child in resident_master_actions.get_children():
		resident_master_actions.remove_child(child)
		child.queue_free()
	var rid := String(person.resident_id)
	var master: Dictionary = masters.find_master_by_resident(rid)
	var mentor: Dictionary = masters.find_mentor_of_resident(rid)
	if master.is_empty() and mentor.is_empty():
		resident_master_card.hide()
		return
	resident_master_label.text = masters.resident_badge_text(rid, residents)
	if not master.is_empty():
		var mid := String(master.get("id", ""))
		var level := int(master.get("skill_level", 1))
		var cost: float = masters.train_cost(mid)
		var train_btn := Button.new()
		train_btn.text = ("培养 · %d 两" % roundi(cost)) if level < masters.MAX_SKILL_LEVEL else "已达国手"
		train_btn.focus_mode = Control.FOCUS_NONE
		train_btn.disabled = level >= masters.MAX_SKILL_LEVEL or silver < cost
		train_btn.pressed.connect(func() -> void:
			if bureau != null:
				bureau._train_master(mid)
				_refresh_resident_master_card(person)
				_position_resident_popup(resident_editor, person)
		)
		resident_master_actions.add_child(train_btn)
		var post := String(master.get("chief_post", ""))
		var preferred := String(master.get("preferred_post", ""))
		var chief_btn := Button.new()
		chief_btn.text = ("卸任 · " + String(masters.CHIEF_POSTS.get(post, {}).get("label", "匠首"))) if not post.is_empty() else ("授职 · " + String(masters.CHIEF_POSTS.get(preferred, {}).get("label", "匠首")))
		chief_btn.focus_mode = Control.FOCUS_NONE
		chief_btn.pressed.connect(func() -> void:
			if bureau != null:
				bureau._toggle_chief(mid, preferred if post.is_empty() else "")
				_refresh_resident_master_card(person)
				_position_resident_popup(resident_editor, person)
		)
		resident_master_actions.add_child(chief_btn)
		var archive_btn := Button.new()
		archive_btn.text = "名匠列传"
		archive_btn.focus_mode = Control.FOCUS_NONE
		archive_btn.pressed.connect(func() -> void:
			_close_resident_editor()
			if bureau != null:
				bureau.open_archive_master(rid)
		)
		resident_master_actions.add_child(archive_btn)
	else:
		var mentor_rid := String(mentor.get("resident_id", ""))
		var mentor_btn := Button.new()
		mentor_btn.text = "查看恩师列传"
		mentor_btn.focus_mode = Control.FOCUS_NONE
		mentor_btn.pressed.connect(func() -> void:
			_close_resident_editor()
			if bureau != null:
				bureau.open_archive_master(mentor_rid)
		)
		resident_master_actions.add_child(mentor_btn)
	resident_master_card.show()


func _load_resident_names() -> void:
	if resident_names_path.is_empty() or not FileAccess.file_exists(resident_names_path):
		return
	var text := FileAccess.get_file_as_string(resident_names_path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var saved: Dictionary = parsed
	for person in residents:
		if saved.has(person.resident_id):
			person.rename(String(saved[person.resident_id]))


func _save_resident_names() -> void:
	if resident_names_path.is_empty():
		return
	var saved: Dictionary = {}
	for person in residents:
		if person.has_custom_name():
			saved[person.resident_id] = person.display_name
	var file := FileAccess.open(resident_names_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(saved, "\t"))


func _position_resident_popup(popup: Control, person: Resident) -> void:
	if not camera or not is_instance_valid(popup) or person == null:
		return
	popup.reset_size()
	var view_size := get_viewport().get_visible_rect().size
	var min_pos := Vector2(8.0, 82.0)
	var bottom_margin := 142.0 if popup == resident_editor else 8.0
	var limit := Vector2(maxf(min_pos.x, view_size.x - popup.size.x - 8.0), maxf(min_pos.y, view_size.y - popup.size.y - bottom_margin))
	var world_anchor := person.position + Vector3.UP * 1.15
	var pos: Vector2
	if camera.is_position_behind(world_anchor):
		pos = (view_size - popup.size) * 0.5
	else:
		var screen := camera.unproject_position(world_anchor)
		pos = screen + Vector2(16, -24)
		if pos.x > limit.x:
			pos.x = screen.x - popup.size.x - 16
	popup.position = pos.clamp(min_pos, limit)


func _cursor_in_resident_bridge(mouse: Vector2, person: Resident) -> bool:
	if not camera or person == null or not resident_card or not resident_card.visible:
		return false
	var world_anchor := person.position + Vector3.UP * 1.15
	if camera.is_position_behind(world_anchor):
		return false
	var screen := camera.unproject_position(world_anchor)
	var card_rect := resident_card.get_rect()
	var bridge_left := minf(screen.x, card_rect.position.x)
	var bridge_right := maxf(screen.x, card_rect.end.x)
	if card_rect.position.x >= screen.x:
		bridge_right = card_rect.position.x
	else:
		bridge_left = card_rect.end.x
	var bridge := Rect2(
		Vector2(bridge_left, minf(screen.y - 24.0, card_rect.position.y)),
		Vector2(maxf(0.0, bridge_right - bridge_left), maxf(card_rect.end.y, screen.y + 24.0) - minf(screen.y - 24.0, card_rect.position.y))
	)
	return bridge.has_point(mouse)


# === 帧更新与输入交互 ===

func _process(delta: float) -> void:
	if era_film != null:
		sound.recompute_night(delta)
		return
	if debug_console.visible:
		return
	if time_speed == 50.0 and not game_over:
		_supply_fast_forward()
		_pause_for_collected_order()
	if lock_resources and not game_over:
		_apply_resource_lock()
	_sync_speed_button()
	_handle_keyboard_pan(delta)
	_refresh_hover()
	_animate_world(delta)
	var reading := court_overlay.visible or market_overlay.visible or era_prompt.visible
	street.tick(0.0 if paused or reading else delta * time_speed)
	street.scenery.apply_lighting(delta, self)
	sound.recompute_night(delta)

	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and toast_panel:
			toast_panel.visible = false

	if prologue and not paused and not reading and not _modal_blocking():
		prologue.advance_site(delta)
	if prologue or paused or game_over or desk_modal.visible or economy_panel.visible or reading:
		return

	var dt := delta * time_speed
	if interlude_date > 0.0:
		_advance_interlude(dt)
		return
	if era_elapsed >= float(ERAS[era_index].duration) and era_index + 1 < ERAS.size():
		_begin_interlude(false)
		return
	resource_month_timer += dt
	if resource_month_timer >= RESOURCE_MONTH_SECONDS:
		resource_month_timer = fmod(resource_month_timer, RESOURCE_MONTH_SECONDS)
		resource_month_opening = _hud_resource_totals()
	season_timer += dt

	_process_production(dt)
	_settle_temple_years(dt)
	_process_construction(dt)
	era_elapsed += dt
	_process_court_timer(dt)
	_process_civilian_timers(dt)
	_check_phase_progression()
	_check_era_goals()

	if season_timer >= SEASON_SECONDS:
		season_timer -= SEASON_SECONDS
		_settle_season()

	var era: Dictionary = ERAS[era_index]
	if era_index == 1 and not hongzhi_refugee_triggered and era_elapsed >= flood_time and not modal_host.visible:
		hongzhi_refugee_triggered = true
		_trigger_hongzhi_refugee_event()
	if era_elapsed >= float(era["duration"]) and not game_over:
		if era_index < ERAS.size() - 1:
			_begin_interlude(false)
			return
		_finish_game("万历十年御览总评")

	_refresh_all_ui()


func _handle_keyboard_pan(delta: float) -> void:
	if not get_window().has_focus() or _camera_input_blocked():
		return
	var turn := int(Input.is_physical_key_pressed(KEY_E)) - int(Input.is_physical_key_pressed(KEY_Q))
	var movement := Vector2(
		int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		int(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	)
	if turn != 0:
		if top_down:
			_set_top_down(false)
		cam_yaw = wrapf(cam_yaw + turn * delta * 1.7 * float(Settings.get_value("camera_rotate_speed")), 0.0, TAU)
	if bool(Settings.get_value("edge_scroll")) and not _modal_blocking():
		var viewport_size := get_viewport().get_visible_rect().size
		var mouse := get_viewport().get_mouse_position()
		if mouse.x >= 0.0 and mouse.y >= 0.0 and mouse.x <= viewport_size.x and mouse.y <= viewport_size.y:
			var edge := 18.0
			if mouse.x <= edge:
				movement.x -= 1.0
			elif mouse.x >= viewport_size.x - edge:
				movement.x += 1.0
			if mouse.y <= edge:
				movement.y -= 1.0
			elif mouse.y >= viewport_size.y - edge:
				movement.y += 1.0
	if movement != Vector2.ZERO:
		var speed := clampf(cam_zoom * 0.35, 0.65, 5.5) * CELL_M * float(Settings.get_value("camera_move_speed"))
		var direction := Vector3(movement.x, 0.0, movement.y).normalized()
		var displacement := direction.rotated(Vector3.UP, 0.0 if top_down else cam_yaw) * speed * delta
		cam_target.x = clampf(cam_target.x + displacement.x, -HALF_EXTENT, HALF_EXTENT)
		cam_target.z = clampf(cam_target.z + displacement.z, -HALF_EXTENT, HALF_EXTENT)
	if turn != 0 or movement != Vector2.ZERO:
		_update_camera()


func _modal_blocking() -> bool:
	return (
		debug_console.visible
		or (pause_menu and pause_menu.visible)
		or (desk_modal and desk_modal.visible)
		or (court_overlay and court_overlay.visible)
		or (era_prompt and era_prompt.visible)
		or (market_overlay and market_overlay.visible)
		or economy_panel.visible
		or (modal_host and modal_host.visible)
		or (inventory_modal and inventory_modal.visible)
		or (warehouse_modal and warehouse_modal.visible)
		or (bureau != null and bureau.archive.visible)
	)


func _camera_input_blocked() -> bool:
	return _modal_blocking() or editing_resident != null


func _animate_world(delta: float) -> void:
	var active_mills: Array[Dictionary] = []
	for item in mill_animations:
		var player: AnimationPlayer = item["player"]
		if not is_instance_valid(player):
			continue
		var cell: Vector2i = item["cell"]
		var running := not paused and not game_over and bool(occupied.get(cell, {}).get("active", false))
		player.speed_scale = time_speed * (1.3 if _has_water_bonus(cell) else 1.0) if running else 0.0
		active_mills.append(item)
	mill_animations = active_mills

	var sim_dt := 0.0 if (paused or game_over) else delta * time_speed
	if sim_dt > 0.0:
		var all_actors: Array = []
		for person in residents:
			if person.visible:
				all_actors.append(person)
		all_actors.append_array(street.tribute.actors)
		for w in walkers:
			var wa: Resident = w.get("actor")
			if is_instance_valid(wa):
				all_actors.append(wa)

		for person in residents:
			if not is_instance_valid(person):
				continue
			if person.visible and person != hovered_resident and person != editing_resident:
				person.advance(sim_dt, occupied, all_actors)

		var alive_walkers: Array[Dictionary] = []
		for w in walkers:
			var actor: Resident = w.get("actor")
			if not is_instance_valid(actor):
				continue
			w["elapsed"] = float(w.get("elapsed", 0.0)) + sim_dt
			actor.advance(sim_dt, occupied, all_actors)
			if actor.transient_finished or float(w["elapsed"]) >= maxf(16.0, GRID_N * CELL_M / actor.speed):
				actor.queue_free()
			else:
				alive_walkers.append(w)
		walkers = alive_walkers


func _end_camera_drag(restore_pointer: bool) -> void:
	if not dragging_orbit:
		return
	dragging_orbit = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if restore_pointer:
		get_viewport().warp_mouse(drag_start)


func _input(event: InputEvent) -> void:
	if not dragging_orbit:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE and not event.pressed:
		_end_camera_drag(true)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if not (event.button_mask & MOUSE_BUTTON_MASK_MIDDLE):
			_end_camera_drag(true)
			return
		if top_down:
			_set_top_down(false)
		var viewport_size := get_viewport().get_visible_rect().size
		cam_yaw = wrapf(cam_yaw - event.relative.x * TAU / maxf(viewport_size.x, 720.0), 0.0, TAU)
		cam_pitch = clampf(cam_pitch + event.relative.y * PI / maxf(viewport_size.y, 600.0), MIN_CAMERA_PITCH, MAX_CAMERA_PITCH)
		_update_camera()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if pause_menu != null and pause_menu.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			if pause_menu.page == "root":
				_close_pause_menu()
			else:
				pause_menu.back()
				if sound != null:
					sound.play("confirm", 0.9)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10:
		if debug_console.visible:
			debug_console.hide()
		else:
			debug_console.open()
		return
	if debug_console.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			debug_console.hide()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		var muted := sound.toggle_mute()
		_toast("音景已静音（F8 恢复）" if muted else "音景已开启", COL_INK)
		return
	if bureau != null and bureau.archive.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			bureau.close_archive()
		return
	if era_prompt.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			era_prompt.hide()
		return
	if market_overlay.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			market_overlay.hide()
		return
	if court_overlay.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			court_overlay.hide()
		return
	if economy_panel.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			economy_panel.close()
		return
	if desk_modal and desk_modal.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			desk_modal.visible = false
		return
	if warehouse_modal and warehouse_modal.visible:
		if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.keycode == KEY_I):
			warehouse_modal.visible = false
		return
	if inventory_modal and inventory_modal.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			inventory_modal.hide()
		return
	if editing_resident != null:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_close_resident_editor()
			return
		if event is InputEventMouseButton and event.pressed:
			var mb_ed := event as InputEventMouseButton
			if mb_ed.button_index == MOUSE_BUTTON_LEFT:
				var picked_ed := _pick_resident(mb_ed.position)
				if picked_ed != null:
					_open_resident_editor(picked_ed)
				else:
					_close_resident_editor()
				return
			elif mb_ed.button_index == MOUSE_BUTTON_RIGHT:
				_close_resident_editor()
				return
	if modal_host.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_open_pause_menu()
			get_viewport().set_input_as_handled()
			return
		if active_event.is_valid() and not game_over:
			if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
				paused = not paused
				_sync_speed_button()
			return
	if _modal_blocking() or dragging_orbit:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_ESCAPE and inspector.visible:
			inspector.close()
			return
		if ke.keycode == KEY_ESCAPE and build_window.visible:
			_set_build_open(false)
			return
		if ke.keycode == KEY_ESCAPE:
			_open_pause_menu()
			get_viewport().set_input_as_handled()
			return
		if prologue and ke.keycode not in [KEY_V, KEY_P, KEY_R]:
			return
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
			KEY_V, KEY_P:
				_set_top_down(not top_down)
			KEY_R:
				_rotate_selected_building()
			KEY_I:
				_open_warehouse_modal("all")
			KEY_M:
				bureau.layers.cycle()

	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_MIDDLE:
				if mb.shift_pressed:
					drag_start = mb.position
					dragging_orbit = true
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
					_refresh_hover()
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				var factor := 0.9 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.9
				if bool(Settings.get_value("invert_zoom")):
					factor = 1.0 / factor
				cam_zoom = clampf(cam_zoom * factor, 1.1, minf(max_zoom, float(Settings.get_value("camera_max_zoom"))))
				_update_camera()
			MOUSE_BUTTON_LEFT:
				_handle_world_click(mb.position, false)
			MOUSE_BUTTON_RIGHT:
				_handle_world_click(mb.position, true)


func _handle_world_click(screen_pos: Vector2, is_right_click: bool) -> void:
	if prologue:
		if build_window.visible:
			_toast("序章中仅可浏览，关闭建造窗口后继续教学")
			return
		if not is_right_click:
			var target := _raycast_cell(screen_pos)
			if occupied.get(target, {}).get("id", "") in STORAGE_IDS:
				_open_warehouse_modal("all")
				return
			prologue.click(target)
		return
	if bureau.layers.mode == 3:
		var workplace: Vector2i = bureau.layers.staffing_cell_at(screen_pos)
		if workplace == OUTSIDE:
			workplace = inspector.pick(screen_pos, _raycast_cell(screen_pos))
		_on_cell_clicked(workplace, is_right_click)
		return
	if editing_resident != null:
		if not is_right_click:
			var picked_open := _pick_resident(screen_pos)
			if picked_open != null:
				_open_resident_editor(picked_open)
				return
		_close_resident_editor()
		return

	if not is_right_click and (not demolish_mode or bureau.layers.mode == 4):
		var picked := _pick_resident(screen_pos)
		if picked != null:
			if bureau.layers.mode == 4:
				bureau.layers.open_customer_order(picked)
			else:
				_open_resident_editor(picked)
			return

	var cell := _raycast_cell(screen_pos)
	if not is_right_click and not build_window.visible:
		cell = inspector.pick(screen_pos, cell)
	if _in_grid(cell):
		if not is_right_click:
			_on_cell_clicked(cell)
		elif build_window.visible:
			_demolish_at(cell)
		_refresh_hover(true)


func _raycast_cell(screen_pos: Vector2) -> Vector2i:
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return Vector2i(-1, -1)
	var t := -origin.y / dir.y
	if t < 0.0:
		return Vector2i(-1, -1)
	return _world_to_cell(origin + dir * t)


func _refresh_hover(force: bool = false) -> void:
	if editing_resident != null:
		hovered_resident = editing_resident
		if resident_card:
			resident_card.hide()
		if hover_mesh:
			hover_mesh.hide()
		_position_resident_popup(resident_editor, editing_resident)
		return

	var cell := OUTSIDE
	var pointer := get_viewport().get_mouse_position()
	var hovered_ui := get_viewport().gui_get_hovered_control()
	var on_resident_card := hovered_ui != null and resident_card != null and (hovered_ui == resident_card or resident_card.is_ancestor_of(hovered_ui))
	var previous_resident := hovered_resident
	hovered_resident = null

	var can_probe := not dragging_orbit and not _modal_blocking() and get_window().has_focus() and get_viewport().get_visible_rect().has_point(pointer)
	if can_probe and not demolish_mode and not prologue and bureau.layers.mode not in [3, 4]:
		if hovered_ui == null:
			var picked := _pick_resident(pointer)
			if picked != null:
				hovered_resident = picked
			elif previous_resident != null and _cursor_in_resident_bridge(pointer, previous_resident):
				hovered_resident = previous_resident
		elif on_resident_card and previous_resident != null:
			hovered_resident = previous_resident

	if resident_card:
		resident_card.visible = hovered_resident != null
	if hovered_resident != null:
		hover_cell = OUTSIDE
		if hover_mesh:
			hover_mesh.hide()
		resident_text.text = hovered_resident.hover_summary()
		if resident_hint:
			resident_hint.text = "点击人物可改名 · 快捷互动名匠" if (hovered_resident.is_master_actor or hovered_resident.is_apprentice_actor) else "点击人物或此框可修改姓名"
		_position_resident_popup(resident_card, hovered_resident)
		return

	if can_probe and hovered_ui == null and (not prologue or prologue.step in [1, 2, 3, 4]):
		cell = _raycast_cell(pointer)
	if cell == hover_cell and not force:
		return
	hover_cell = cell
	_update_placement_cursor(cell)


func _update_placement_cursor(cell: Vector2i) -> void:
	var placement_active := build_window.visible
	if prologue != null:
		placement_active = not build_window.visible and prologue.step in [1, 2, 3, 4]
	hover_mesh.visible = _in_grid(cell) and placement_active
	if not hover_mesh.visible:
		hover_model_root.hide()
		return

	var check := {} if demolish_mode else _can_place(cell, selected_build_id)
	var anchor: Vector2i = check.get("origin", cell)
	var width := int(building_specs_by_id.get(selected_build_id, {}).get("width", 1))
	if demolish_mode:
		var rec: Dictionary = occupied.get(cell, {})
		anchor = rec.get("origin", cell)
		width = 2 if rec.get("id") == "office" else int(building_specs_by_id.get(rec.get("id"), {}).get("width", 1))
		if rec.has("dock"):
			anchor = rec["dock"]["origin"]
			width = 2
	var far_cell := anchor + Vector2i.ONE * (width - 1)
	hover_mesh.position = (_cell_to_world(anchor, 0.13) + _cell_to_world(far_cell, 0.13)) * 0.5
	(hover_mesh.mesh as PlaneMesh).size = Vector2.ONE * (CELL_M * width - 0.25)

	var mat := hover_mesh.material_override as StandardMaterial3D
	if demolish_mode:
		hover_model_root.hide()
		mat.albedo_color = Color(0.82, 0.25, 0.20, 0.45)
		return
	var valid := bool(check["ok"])
	hover_model_root.visible = (valid or bool(check.get("show_preview", false))) and _has_manual_build_direction(selected_build_id)
	if hover_model_root.visible:
		_update_building_preview(int(check.get("turn", build_turn)))
	mat.albedo_color = Color(0.86, 0.89, 0.56, 0.42) if valid else Color(0.82, 0.28, 0.22, 0.42)


func _update_building_preview(turn: int) -> void:
	if hover_model_id != selected_build_id:
		if is_instance_valid(hover_model):
			hover_model_root.remove_child(hover_model)
			hover_model.queue_free()
		hover_model = _add_building_model(selected_build_id, hover_model_root)
		hover_model_id = selected_build_id
		for part: GeometryInstance3D in hover_model.find_children("*", "GeometryInstance3D", true, false):
			part.transparency = 0.55
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		for light: Light3D in hover_model.find_children("*", "Light3D", true, false):
			light.hide()
	hover_model_root.rotation.y = -turn * PI * 0.5


func _has_manual_build_direction(b_id: String) -> bool:
	return b_id == "gate" or (b_id != "bridge" and not NETWORKS.MODELS.has(b_id))


func _rotate_selected_building() -> void:
	if not build_window.visible and not (prologue != null and prologue.step in [1, 2, 3, 4]):
		return
	if demolish_mode or not _has_manual_build_direction(selected_build_id):
		return
	var turn := build_turn
	if selected_build_id == "river_dock":
		turn = int(_dock_placement(hover_cell).get("turn", turn))
	build_turn = (turn + 1) % 4
	_refresh_hover(true)


# === 建造、升级、拆除与点击交互 ===

func _can_place(cell: Vector2i, b_id: String) -> Dictionary:
	if not _in_grid(cell):
		return {"ok": false, "reason": "超出 %d×%d 坊市边界" % [GRID_N, GRID_N]}
	var spec: Dictionary = building_specs_by_id.get(b_id, {})
	if spec.is_empty():
		return {"ok": false, "reason": "未知建筑"}
	if b_id in Landmarks.IDS:
		for tile in occupied:
			if occupied[tile].id == b_id:
				return {"ok": false, "reason": "每城限建一座%s（含在建）" % spec.label}
	if not _building_unlocked(spec):
		return {"ok": false, "reason": "第 %d 阶工艺尚未解锁" % int(spec["phase"])}
	if b_id in FIELD_CROPS:
		if occupied.get(cell, {}).get("id") != "grain_field":
			return {"ok": false, "reason": "请先建普通田地，再点击田地%s" % spec.label}
		return {"ok": true, "reason": ""}
	if b_id == "river_dock":
		return _dock_placement(cell)
	if b_id in ["wall","gate"]:
		if not NETWORKS.wall_fits(occupied, cell, b_id):
			return {"ok": false, "reason": "城门只能接直墙，转角或交汇处请用城墙。"}
		if b_id == "gate" and occupied.get(cell, {}).get("id", "wall") == "wall":
			return {"ok": true, "reason": "", "turn": NETWORKS.gate_turn(occupied, cell, build_turn)}
	if b_id == "bridge":
		var rec: Dictionary = occupied.get(cell, {})
		var kind := String(rec.get("id", ""))
		if rec.has("construction_remaining"):
			return {"ok": false, "reason": "请待河道竣工后架桥"}
		if rec.has("dock"):
			return {"ok": false, "reason": "码头占用的地块不能架桥"}
		if not NETWORKS.is_canal(kind) or NETWORKS.layout_at(occupied, cell, kind).x != NETWORKS.STRAIGHT:
			return {"ok": false, "reason": "桥梁只能建在已有的直河道上"}
		if rec.get("bridge", false):
			return {"ok": false, "reason": "这段河道已有桥梁"}
		return {"ok": true, "reason": ""}
	if b_id == "jacquard_loom":
		if occupied.has(cell) and String(occupied[cell]["id"]) == "loom":
			if occupied[cell].has("construction_remaining"):
				return {"ok": false, "reason": "请待织作坊竣工后再升级"}
			return {"ok": true, "reason": "", "turn": int(occupied[cell].get("turn", 0))}
		if not free_build:
			return {"ok": false, "reason": "请点击已建成的「织作坊」进行升级"}
	for tile in _footprint(cell, int(spec.get("width", 1))):
		if not _in_grid(tile):
			return {"ok": false, "reason": "建筑占地超出 %d×%d 坊市边界" % [GRID_N, GRID_N]}
		if occupied.has(tile):
			return {"ok": false, "reason": "地块已被建筑、道路或河道占用"}
	if b_id == "mill" and not _has_water_bonus(cell):
		# 实验地图没有天然河道，只允许序章金框中的示范磨坊例外。增产仍须通水。
		if prologue != null and prologue.step == 2 and cell == prologue.site:
			return {"ok": true, "reason": ""}
		return {"ok": false, "reason": "水力磨坊须紧邻已竣工的河道（上下左右）", "show_preview": true}
	if b_id == "dye_workshop" and not NETWORKS.dye_has_canal(occupied, cell, build_turn, true):
		return {"ok": false, "reason": "按 R 调整染坊朝向，使水口接上已竣工的河道", "show_preview": true}
	return {"ok": true, "reason": ""}


func _dock_placement(cell: Vector2i) -> Dictionary:
	var target: Dictionary = occupied.get(cell, {})
	if not NETWORKS.is_canal(String(target.get("id", ""))):
		return {"ok": false, "reason": "请点击已有河道来建造码头"}
	if target.has("construction_remaining"):
		return {"ok": false, "reason": "请待河道竣工后修筑码头"}
	if target.get("bridge", false) or target.has("dock"):
		return {"ok": false, "reason": "这格河道已有桥梁或码头"}

	var target_edges := NETWORKS.canal_edges_at(occupied, cell)
	for offset in NETWORKS.DIRECTIONS.size():
		var turn := (build_turn + offset) % NETWORKS.DIRECTIONS.size()
		var flow: Vector2i = NETWORKS.DIRECTIONS[(turn + 2) % 4]
		var bank: Vector2i = NETWORKS.DIRECTIONS[(turn + 1) % 4]
		var mask: int = NETWORKS.STRAIGHT << (turn % 2)
		if (target_edges & ~mask) != 0:
			continue
		for neighbor_cell: Vector2i in [cell + flow, cell - flow]:
			var neighbor: Dictionary = occupied.get(neighbor_cell, {})
			if not NETWORKS.is_canal(String(neighbor.get("id", ""))) or neighbor.get("bridge", false) or neighbor.has("dock") or neighbor.has("construction_remaining"):
				continue
			if (NETWORKS.canal_edges_at(occupied, neighbor_cell) & ~mask) != 0:
				continue
			var first_bank := cell + bank
			var second_bank := neighbor_cell + bank
			if not _in_grid(first_bank) or not _in_grid(second_bank) or occupied.has(first_bank) or occupied.has(second_bank):
				continue
			var origin := cell.min(neighbor_cell).min(first_bank).min(second_bank)
			return {
				"ok": true, "reason": "", "origin": origin, "turn": turn, "canal_mask": mask,
				"water_cells": [cell, neighbor_cell], "bank_cells": [first_bank, second_bank],
			}
	return {"ok": false, "reason": "码头需要两格相连的无桥河道和同侧两格空岸地"}


func _building_unlocked(spec: Dictionary) -> bool:
	return free_build or int(spec["phase"]) <= current_phase


func _footprint(anchor: Vector2i, width: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in width:
		for y in width:
			cells.append(anchor + Vector2i(x, y))
	return cells


func _on_cell_clicked(cell: Vector2i, is_right_click := false) -> void:
	if bureau.layers.mode == 3:
		_adjust_staffing(cell, -1 if is_right_click else 1)
		return
	if build_window.visible and demolish_mode:
		_demolish_at(cell)
		return
	if build_window.visible and (selected_build_id in FIELD_CROPS or selected_build_id == "gate"):
		_build_at(cell, selected_build_id)
		return
	if occupied.has(cell):
		var rec: Dictionary = occupied[cell]
		var rec_id := String(rec["id"])
		if build_window.visible and selected_build_id in ["bridge", "river_dock"] and NETWORKS.is_canal(rec_id) and not rec.has("dock") and not rec.get("bridge", false):
			_build_at(cell, selected_build_id)
			return
		if build_window.visible and selected_build_id == "jacquard_loom" and rec_id == "loom":
			_upgrade_to_jacquard(cell)
			return
		inspector.inspect(cell)
		sound.play_building(inspector.bid)
		return
	if build_window.visible:
		_build_at(cell, selected_build_id)
	else:
		inspector.close()


func _build_at(cell: Vector2i, b_id: String) -> bool:
	if not free_build and silver < 0.0:
		_toast("【库银亏空】赤字期间禁止新建建筑，请先售卖民间成衣回血！", COL_CINNABAR)
		return false
	var check := _can_place(cell, b_id)
	if not bool(check["ok"]):
		_toast(String(check["reason"]), COL_CINNABAR)
		return false
	if b_id == "jacquard_loom" and occupied.has(cell):
		return _upgrade_to_jacquard(cell)

	var spec: Dictionary = building_specs_by_id[b_id]
	var cost := 0.0 if free_build else float(spec["cost"])
	var req_workers := int(spec["workers"])
	if not free_build and silver < cost:
		_toast("库银不足！建造【%s】需要 %d 两。" % [String(spec["label"]), roundi(cost)], COL_CINNABAR)
		return false

	economy.post("营建升级", -cost)
	if b_id == "river_dock":
		_place_river_dock(check, cost)
		_refresh_all_ui()
		return true
	if b_id == "bridge":
		occupied[cell]["bridge"] = true
		occupied[cell]["bridge_paid_cost"] = cost
		_refresh_networks([cell])
		_start_construction(occupied[cell], "bridge")
		var bridge_msg := "【桥梁】动工，一年后通行。"
		if cost > 0.0:
			bridge_msg += " 支出 %d 两。" % roundi(cost)
		_toast(bridge_msg, COL_INK)
		_refresh_all_ui()
		return true

	var under_construction := b_id not in INSTANT_BUILDS
	var turn := int(check.get("turn", build_turn)) if _has_manual_build_direction(b_id) else 0
	var paid := cost
	if b_id == "gate" and occupied.has(cell):
		paid += float(occupied[cell].get("paid_cost", 0.0))
		occupied[cell].node.queue_free()
		occupied.erase(cell)
	if b_id in FIELD_CROPS:
		var field: Dictionary = occupied[cell]
		paid += float(field.paid_cost)
		field.node.hide()
		field.node.queue_free()
	_register_building(cell, b_id, turn, paid)
	var msg := ("【%s】开始施工，一年后落成。" if under_construction else "建成【%s】。") % String(spec["label"])
	if b_id in FIELD_CROPS:
		msg = "已%s。" % spec.label
	if cost > 0.0:
		msg += " 支出 %d 两。" % roundi(cost)
	if req_workers > 0 and _recalc_assigned_artisans() < req_workers:
		msg += "（空闲匠人不足，粮足扩编后自动上岗）"
	_toast(msg, COL_INK)
	if not under_construction:
		sound.play_building(b_id)

	_recalc_building_staffing()
	_refresh_all_ui()
	return true


func _register_building(cell: Vector2i, b_id: String, turn: int, cost: float, existing := false) -> void:
	var spec: Dictionary = building_specs_by_id[b_id]
	var vis := _spawn_building_visual(cell, b_id, turn)
	var rec := {
		"id": b_id, "label": String(spec["label"]), "origin": cell,
		"turn": turn,
		"progress": 0.0,
		"paid_cost": cost,
		"node": vis["node"], "label_node": vis["label_node"],
		"active": true,
	}
	if vis.has("style"):
		rec["style"] = vis.style
	var cells := _footprint(cell, int(spec.get("width", 1)))
	for tile in cells:
		occupied[tile] = rec
	_refresh_networks(cells)
	if not existing and b_id not in INSTANT_BUILDS:
		_start_construction(rec, b_id)


func _place_river_dock(dock: Dictionary, cost: float = 0.0) -> void:
	var visual := _spawn_building_visual(dock["origin"], "river_dock", int(dock["turn"]))
	var dock_node: Node3D = visual["node"]
	dock["node"] = dock_node
	dock["paid_cost"] = cost
	for cell: Vector2i in dock["water_cells"]:
		var canal: Dictionary = occupied[cell]
		canal["dock"] = dock
		(canal["node"] as Node3D).hide()

	var bank_record := {"id": "river_dock", "label": "码头", "origin": dock["origin"], "node": dock_node, "dock": dock}
	for cell: Vector2i in dock["bank_cells"]:
		occupied[cell] = bank_record
	_refresh_networks(_footprint(dock["origin"], 2))
	dock["label_node"] = visual.label_node
	_start_construction(dock, "river_dock")
	var msg := "【码头】开工，一年后落成。"
	if cost > 0.0:
		msg += " 支出 %d 两。" % roundi(cost)
	_toast(msg, COL_INK)


func _remove_river_dock(dock: Dictionary) -> void:
	var refund := roundf(float(dock.get("paid_cost", 0.0)) * 0.5)
	if refund > 0.0:
		economy.post("拆建回收", refund)
	var dock_node: Node3D = dock["node"]
	dock_node.hide()
	dock_node.queue_free()
	for cell: Vector2i in dock["water_cells"]:
		var canal: Dictionary = occupied[cell]
		canal.erase("dock")
		(canal["node"] as Node3D).show()
	for cell: Vector2i in dock["bank_cells"]:
		occupied.erase(cell)
	_refresh_networks(_footprint(dock["origin"], 2))
	var msg := "已拆除【码头】，恢复原有河道。"
	if refund > 0.0:
		msg += " 返银 %d 两。" % roundi(refund)
	_toast(msg, COL_INK)
	_refresh_all_ui()


func _mill_output() -> int:
	return Landmarks.MILL_OUTPUT if active_landmarks.has("city_god") else 3


func _settle_temple_years(dt: float) -> void:
	# 只计可经营的年份。直接用存档中的朝代时钟判定跨年，换朝快进不补发。
	if not active_landmarks.has("temple") or court_exam >= 100.0:
		return
	var until := minf(era_elapsed + dt, float(ERAS[era_index].duration))
	var years := floori(until / _year_seconds()) - floori(era_elapsed / _year_seconds())
	if years > 0:
		var gain := minf(100.0 - court_exam, years * Landmarks.EXAM_PER_YEAR)
		court_exam += gain
		_record_history("孔庙 · 岁末释奠", "织造局供奉祭服，考成 +%d（现为 %d）。" % [gain, court_exam])
		_toast("孔庙岁末释奠 · 考成 +%d" % gain, COL_GOLD)


func _year_seconds() -> float:
	var era: Dictionary = ERAS[era_index]
	return float(era.duration) / (era.year_end - era.year_start + 1)


func _start_construction(rec: Dictionary, bid: String) -> void:
	var spec: Dictionary = building_specs_by_id[bid]
	rec.erase("staff_target")
	rec.staff_count = 0
	rec.active = false
	rec.construction_id = bid
	rec.construction_remaining = _year_seconds()
	if not is_instance_valid(rec.get("label_node")):
		rec.label_node = _attach_3d_label(rec.node, "", 3.6)
	ConstructionArt.start(rec.node, bid, int(spec.get("width", 1)))
	_update_site(rec)
	if bid in Landmarks.IDS:
		LandmarkArt.play(rec.node, spec, false)
		sound.play(bid + "_start")
	else:
		sound.play("build")


func _update_site(rec: Dictionary) -> void:
	var ratio := clampf(1.0 - float(rec.construction_remaining) / _year_seconds(), 0.0, 1.0)
	ConstructionArt.progress(rec.node, ratio)
	var stage := 0 if ratio < 0.25 else (1 if ratio < 0.65 else (2 if ratio < 0.96 else 3))
	var names := ["奠基", "架梁", "覆瓦", "落架"]
	var spec: Dictionary = building_specs_by_id[rec.construction_id]
	if spec.cat == "networks":
		names = ["夯基", "垒砌", "修整", "收工"]
	rec.construction_stage = names[stage]
	rec.label_node.text = "%s · %s %d%%" % [spec.label, names[stage], floori(ratio * 100)]
	rec.label_node.modulate = Color("ffe6a9")


func _clear_site(rec: Dictionary) -> void:
	rec.erase("construction_remaining")
	rec.erase("construction_stage")
	rec.erase("construction_id")
	rec.active = true
	if NETWORKS.is_canal(rec.get("id", "")):
		rec.label_node.queue_free()
		rec.label_node = null


func _cancel_bridge_site(rec: Dictionary) -> void:
	if rec.has("construction_remaining"):
		ConstructionArt.cancel(rec.node)
		_clear_site(rec)


func _process_construction(dt: float) -> void:
	var completed := PackedStringArray()
	var new_market := false
	var wonders: Array[String] = []
	var networks: Array[Vector2i] = []
	for cell: Vector2i in occupied:
		var tile: Dictionary = occupied[cell]
		# 码头横跨岸地与原河道，四格共用同一工程。
		var rec: Dictionary = tile.get("dock", tile)
		if cell != rec.origin or not rec.has("construction_remaining"):
			continue
		rec.construction_remaining -= dt
		if rec.construction_remaining > 0.00001:
			_update_site(rec)
			continue
		var bid := String(rec.construction_id)
		if bid in Landmarks.IDS:
			wonders.append(bid)
			LandmarkArt.play(rec.node, building_specs_by_id[bid], true)
		ConstructionArt.finish(rec.node)
		_clear_site(rec)
		var label := String(building_specs_by_id[bid].label)
		if bid == "residence":
			artisan_capacity += 2
			label += "（匠席 +2）"
		elif bid in ["market_stalls", "silk_market"]:
			new_market = true
		elif bid == "river_dock":
			rec.label_node.text = label
			rec.label_node.modulate = COL_IVORY
		elif bid == "bridge":
			networks.append(cell)
		completed.append(label)
	if completed.is_empty():
		return
	if not networks.is_empty():
		_refresh_networks(networks)
	_recalc_building_staffing()
	if new_market:
		_refresh_civilian_orders()
	if wonders.is_empty():
		sound.play("complete")
	for bid in wonders:
		sound.play(bid + "_finish")
		Landmarks.celebrate(self, building_specs_by_id[bid])
	_toast("落成 · " + "、".join(completed) if completed.size() <= 4 else "%d 处工程落成" % completed.size(), COL_TEAL)


func _upgrade_to_jacquard(cell: Vector2i) -> bool:
	if not occupied.has(cell) or String(occupied[cell]["id"]) != "loom":
		_toast("请点击已建的织作坊进行花楼升级。", COL_CINNABAR)
		return false
	if occupied[cell].has("construction_remaining"):
		_toast("请待织作坊竣工后再升级。", COL_CINNABAR)
		return false
	var spec: Dictionary = building_specs_by_id["jacquard_loom"]
	if not _building_unlocked(spec):
		_toast("第 4 阶（万历）方可升级花楼提花坊！", COL_CINNABAR)
		return false
	var cost := 0.0 if free_build else float(spec["cost"])
	if not free_build and silver < cost:
		_toast("升级提花坊需要 %d 两库银。" % roundi(cost), COL_CINNABAR)
		return false
	economy.post("营建升级", -cost)
	var old_node: Node3D = occupied[cell].get("node")
	if is_instance_valid(old_node):
		old_node.queue_free()
	var vis := _spawn_building_visual(cell, "jacquard_loom", int(occupied[cell].get("turn", 0)))
	occupied[cell]["id"] = "jacquard_loom"
	occupied[cell]["label"] = spec["label"]
	if cost > 0.0:
		occupied[cell]["paid_cost"] = float(occupied[cell].get("paid_cost", 0.0)) + cost
	occupied[cell]["progress"] = 0.0
	occupied[cell]["node"] = vis["node"]
	occupied[cell]["label_node"] = vis["label_node"]
	_start_construction(occupied[cell], "jacquard_loom")
	_recalc_building_staffing()
	_toast("【花楼提花坊】改建中，一年后需挽花工与织手协同。", COL_GOLD)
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
	sound.play("demolish")
	if rec.has("dock"):
		_remove_river_dock(rec["dock"])
		return
	if rec.erase("bridge"):
		var bridge_refund := roundf(float(rec.get("bridge_paid_cost", 0.0)) * 0.5)
		rec.erase("bridge_paid_cost")
		if bridge_refund > 0.0:
			economy.post("拆建回收", bridge_refund)
		_cancel_bridge_site(rec)
		_refresh_networks([cell])
		var bridge_msg := "已拆除【桥梁】，恢复直河道。"
		if bridge_refund > 0.0:
			bridge_msg += " 返银 %d 两。" % roundi(bridge_refund)
		_toast(bridge_msg, COL_INK)
		_refresh_all_ui()
		return
	var spec: Dictionary = building_specs_by_id.get(b_id, {})
	var refund := roundf(float(rec.get("paid_cost", 0.0)) * 0.5)
	economy.post("拆建回收", refund)
	if b_id == "residence" and not rec.has("construction_remaining"):
		artisan_capacity = maxi(3, artisan_capacity - 2)
		artisans = mini(artisans, artisan_capacity)
	var node: Node3D = rec.get("node")
	if is_instance_valid(node):
		node.queue_free()
	var cells := _footprint(rec["origin"], int(spec.get("width", 1)))
	if staff_first != OUTSIDE and staff_first in cells:
		staff_first = OUTSIDE
	for tile in cells:
		occupied.erase(tile)
	_refresh_networks(cells)
	_recalc_building_staffing()
	if b_id in ["market_stalls", "silk_market"]:
		_refresh_civilian_orders()
	var message := "已拆除【%s】。" % String(rec["label"])
	if refund > 0.0:
		message += " 返银 %d 两。" % roundi(refund)
	_toast(message, COL_INK)
	_refresh_all_ui()


func _has_water_bonus(cell: Vector2i) -> bool:
	var target: Dictionary = occupied.get(cell, {})
	var origin: Vector2i = target.get("origin", cell)
	if target.get("id") == "dye_workshop":
		return NETWORKS.dye_has_canal(occupied, origin, int(target.get("turn", 0)), true)
	var spec: Dictionary = building_specs_by_id.get(target.get("id", ""), {})
	for tile in _footprint(origin, int(spec.get("width", 1))):
		for step: Vector2i in NETWORKS.DIRECTIONS:
			var neighbor: Dictionary = occupied.get(tile + step, {})
			if NETWORKS.is_canal(String(neighbor.get("id", ""))) and neighbor.get("construction_id") not in ["plain_canal", "scenic_canal"]:
				return true
	return false


# === 匠人排班、考成赏罚与生产循环 ===

func _effective_artisans() -> int:
	if time_speed == 50.0:
		return maxi(99, artisans)
	return maxi(0, artisans - conscripted_artisans)


func _recalc_assigned_artisans() -> int:
	return _effective_artisans() - assigned_artisans


func _adjust_staffing(cell: Vector2i, change: int) -> void:
	if not occupied.has(cell) or game_over:
		return
	var rec: Dictionary = occupied[cell]
	var need := int(building_specs_by_id.get(rec.id, {}).get("workers", 0))
	if need == 0:
		_toast("此处无需派工。")
		return
	if rec.has("construction_remaining"):
		_toast("请等建筑落成后再派工。")
		return
	var count := int(rec.get("staff_count", 0))
	if count + change < 0 or count + change > need:
		_toast("此处已满员。" if change > 0 else "此处没有在岗匠人。")
		return
	if change > 0 and _recalc_assigned_artisans() < change:
		_toast("没有空闲匠人，请先右键点击其他作坊撤回匠人。", COL_CINNABAR)
		return
	# 只调动指定建筑，撤回的人留在空闲池，供下一次点击派出。
	if staff_first == rec.origin:
		staff_first = OUTSIDE
	rec.staff_target = count + change
	rec.staff_count = rec.staff_target
	rec.active = rec.staff_count == need
	assigned_artisans += change
	_update_building_label(rec.origin, rec)
	_refresh_all_ui()
	bureau.refresh_tabs()
	bureau.layers.queue_redraw()


func _recalc_building_staffing() -> void:
	active_landmarks.clear()
	var avail := _effective_artisans()
	assigned_artisans = 0
	var ordered: Array[Vector2i] = []
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if String(rec["id"]) == "office" or cell != rec["origin"] or rec.has("construction_remaining"):
			continue
		ordered.append(cell)
	ordered.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if occupied[a].has("staff_target") != occupied[b].has("staff_target"):
			return occupied[a].has("staff_target")
		return _staff_priority(String(occupied[a]["id"])) < _staff_priority(String(occupied[b]["id"]))
	)
	if staff_first != OUTSIDE and ordered.has(staff_first):
		ordered.erase(staff_first)
		ordered.push_front(staff_first)
	for cell in ordered:
		var rec: Dictionary = occupied[cell]
		var b_id := String(rec["id"])
		var spec: Dictionary = building_specs_by_id.get(b_id, {})
		var req := int(spec.get("workers", 0))
		# 自动排班只开满员作坊。手动排班可为双人提花坊保留一个工位。
		var count := req if avail >= req else 0
		if rec.has("staff_target"):
			count = mini(avail, int(rec.staff_target))
		rec.staff_count = count
		rec.active = count == req
		if b_id in Landmarks.IDS:
			active_landmarks[b_id] = true
		avail -= count
		assigned_artisans += count
		_update_building_label(cell, rec)


func _staff_priority(b_id: String) -> int:
	match b_id:
		"grain_field", "wheat_field": return 1
		"mill": return 2
		"cotton_field", "ramie_field", "silkworm_house", "mulberry_field": return 3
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
	if b_id in ["grain_field", "wheat_field"] and _has_mill_bonus(cell):
		title += " · 粮+30%"
	if not bool(rec.get("active", true)):
		lbl.text = "%s [缺匠]" % title
		lbl.modulate = Color("ffb3a6")
		return
	if b_id in IRRIGATED_BUILDINGS and _has_water_bonus(cell):
		lbl.text = "%s · 活水" % title
		lbl.modulate = Color("ccf5ee")
	else:
		lbl.text = title
		lbl.modulate = Color("faf2dc")


func _exam_speed_mult() -> float:
	if court_exam >= 80.0:
		return 1.15
	elif court_exam < 50.0:
		return 0.85
	return 1.0


func _exam_court_payout_mult() -> float:
	if court_exam >= 80.0:
		return 1.20
	elif court_exam < 50.0:
		return 0.90
	return 1.0


func _exam_civil_payout_mult() -> float:
	if court_exam >= 80.0:
		return 1.10
	elif court_exam < 50.0:
		return 0.88
	return 1.0


func _exam_buff_desc() -> String:
	if court_exam >= 80.0:
		return "上等嘉许：产速+15% · 官银+20% · 民价+10%"
	elif court_exam < 50.0:
		return "吏部严饬：产速-15% · 官银-10% · 民价-12%"
	return "循例称职：产速与官民银价平正"


func _global_speed_mult() -> float:
	var mult := _exam_speed_mult()
	if silver < 0.0: mult *= 0.70
	if grain_status == "tight": mult *= 0.85
	elif grain_status == "famine": mult *= 0.70
	if strike_debuff_seasons > 0: mult *= 0.50
	if order_fail_debuff_seasons > 0: mult *= 0.80
	return mult


# 方形范围含四角。磨坊竣工通水后生效，多个磨坊覆盖同一块田只计一次。
func _has_mill_bonus(cell: Vector2i) -> bool:
	for x in range(cell.x - MILL_RADIUS, cell.x + MILL_RADIUS + 1):
		for y in range(cell.y - MILL_RADIUS, cell.y + MILL_RADIUS + 1):
			var pos := Vector2i(x, y)
			var mill: Dictionary = occupied.get(pos, {})
			if mill.get("id") == "mill" and not mill.has("construction_remaining") and _has_water_bonus(pos):
				return true
	return false


func _shop_speed(b_id: String, has_water: bool, cell: Vector2i) -> float:
	var local_mult := _global_speed_mult()
	match b_id:
		"grain_field", "wheat_field":
			if _has_mill_bonus(cell): local_mult *= MILL_BONUS
			if has_water: local_mult *= 1.25
			if unlocked_abilities.has("military_farm"): local_mult *= 1.25
		"mill":
			if has_water: local_mult *= 1.30
			if unlocked_abilities.has("baifu_flow"): local_mult *= 1.20
			if unlocked_abilities.has("military_farm"): local_mult *= 1.25
		"cotton_field", "ramie_field", "silkworm_house", "mulberry_field":
			if has_water: local_mult *= 1.25
			if unlocked_abilities.has("rush_shift"): local_mult *= 1.30
		"dye_workshop":
			if has_water: local_mult *= 1.25
			if unlocked_abilities.has("baifu_flow"): local_mult *= 1.20
		"silk_wash":
			if unlocked_abilities.has("baifu_flow"): local_mult *= 1.20
		"loom":
			if unlocked_abilities.has("rush_shift"): local_mult *= 1.30
	return local_mult


func _shop_rate(shop: String) -> float:
	if shop == "office":
		return _global_speed_mult()
	var rate := 0.0
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if rec.origin != cell or rec.id != shop or not rec.get("active", false):
			continue
		var b_id := String(rec.id)
		rate += _shop_speed(b_id, b_id in IRRIGATED_BUILDINGS and _has_water_bonus(cell), cell)
	return rate


func _process_production(dt: float) -> void:
	var global_mult := _global_speed_mult()
	_work_batch("office", dt, global_mult)
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		var b_id := String(rec["id"])
		if b_id == "office" or cell != rec["origin"] or not bool(rec.get("active", true)):
			continue
		var spec: Dictionary = building_specs_by_id.get(b_id, {})
		var cycle := float(spec.get("cycle", 0.0))
		if cycle <= 0.0:
			continue
		var has_water := b_id in IRRIGATED_BUILDINGS and _has_water_bonus(cell)
		var local_mult := _shop_speed(b_id, has_water, cell)

		if _work_batch(b_id, dt, local_mult):
			continue
		rec["progress"] = float(rec["progress"]) + dt * local_mult
		if float(rec["progress"]) >= cycle:
			rec["progress"] = fmod(float(rec["progress"]), cycle)
			_produce_cycle(b_id, has_water)
	if lock_resources:
		_apply_resource_lock()


func _produce_cycle(b_id: String, has_water: bool) -> void:
	match b_id:
		"grain_field", "wheat_field":
			inv["raw_grain"] = int(inv["raw_grain"]) + 2
		"mill":
			if int(inv["raw_grain"]) >= 2:
				inv["raw_grain"] = int(inv["raw_grain"]) - 2
				var output := _mill_output()
				grain += output
				economy.produced("grain", output)
		"cotton_field":
			inv["cotton"] = int(inv["cotton"]) + 1
			economy.produced("cotton")
		"ramie_field":
			inv["ramie"] = int(inv["ramie"]) + 1
			economy.produced("ramie")
		"silkworm_house", "mulberry_field":
			inv["silkworm"] = int(inv["silkworm"]) + 1
			economy.produced("silkworm")
		"silk_wash":
			if int(inv["silkworm"]) >= 1:
				inv["silkworm"] = int(inv["silkworm"]) - 1
				inv["raw_silk"] = int(inv["raw_silk"]) + 1
				economy.produced("raw_silk")
				base_quality = maxf(base_quality, minf(100.0, 60.0 + 15.0 + (15.0 if has_water else 0.0)))
		"dye_workshop":
			if int(inv["plain_cloth"]) >= 1 and int(inv["plant_dye"]) >= 1:
				inv["plant_dye"] = int(inv["plant_dye"]) - 1
				_consume_fabric_stock({}, "plain_cloth")
				var dye_cycle: String = ["blue", "green", "brown", "crimson", "deep_purple"][season_count % 5]
				var jq_cycle: String = ["none", "cloud", "small_lotus"][season_count % 3]
				_add_fabric_stock({"material": "cotton", "weave": "luo", "jacquard": jq_cycle, "dye": dye_cycle, "embroidery": "none"}, 1, roundi(base_quality + (15.0 if has_water else 0.0)), "colored_cloth")
				if has_water:
					base_quality = maxf(base_quality, 75.0)
			elif int(inv["plant_dye"]) < 3:
				# 沿河染坊空闲时自动采萃草木染料，保障织染主线自给自足不卡死
				inv["plant_dye"] = int(inv["plant_dye"]) + 1
				economy.produced("plant_dye")
				if has_water:
					base_quality = maxf(base_quality, 72.0)
		"loom":
			if current_phase >= 3 and int(inv["raw_silk"]) >= 1 and int(inv["plant_dye"]) >= 1:
				inv["raw_silk"] = int(inv["raw_silk"]) - 1
				inv["plant_dye"] = int(inv["plant_dye"]) - 1
				var silk_spec := {"material": "silk", "weave": "luo" if era_index == 1 else "juan", "jacquard": "sea_cliff" if era_index == 1 else "cloud", "dye": "black" if era_index == 1 else ("crimson" if season_count % 2 == 0 else "blue"), "embroidery": "none"}
				_add_fabric_stock(silk_spec, 1, roundi(base_quality + 6.0), "robe_fabric")
			elif int(inv["cotton"]) >= 1:
				inv["cotton"] = int(inv["cotton"]) - 1
				_add_fabric_stock({"material": "cotton", "weave": "juan", "jacquard": "none", "dye": "plain", "embroidery": "none"}, 1, roundi(base_quality), "plain_cloth")
			elif int(inv["ramie"]) >= 1:
				inv["ramie"] = int(inv["ramie"]) - 1
				_add_fabric_stock({"material": "ramie", "weave": "juan", "jacquard": "none", "dye": "brown" if era_index == 1 else "plain", "embroidery": "none"}, 1, roundi(base_quality), "plain_cloth")
		"jacquard_loom":
			if int(inv["raw_silk"]) >= 2 and int(inv["plant_dye"]) >= 1:
				inv["raw_silk"] = int(inv["raw_silk"]) - 2
				inv["plant_dye"] = int(inv["plant_dye"]) - 1
				var bonus := 10.0 + (15.0 if unlocked_abilities.has("kaocheng_craft") else 0.0)
				base_quality = minf(100.0, maxf(base_quality, 75.0 + bonus))
				if int(inv["gold_thread"]) >= 1:
					inv["gold_thread"] = int(inv["gold_thread"]) - 1
					var jin_spec := {"material": "silk", "weave": "jin", "jacquard": "sea_cliff" if season_count % 2 == 0 else "cloud", "dye": "deep_purple" if season_count % 2 == 0 else "crimson", "embroidery": "embroidered_cloud" if season_count % 2 == 0 else "embroidered_crane"}
					_add_fabric_stock(jin_spec, 1, roundi(base_quality), "gold_brocade")
				else:
					_add_fabric_stock({"material": "silk", "weave": "luo", "jacquard": "branch_flower", "dye": "deep_purple", "embroidery": "embroidered_peony"}, 1, roundi(base_quality), "robe_fabric")
		"embroidery_tailor":
			if current_phase >= 3 and int(inv["raw_silk"]) >= 1 and int(inv["plant_dye"]) >= 1:
				inv["raw_silk"] = int(inv["raw_silk"]) - 1
				inv["plant_dye"] = int(inv["plant_dye"]) - 1
				if current_phase >= 4 and int(inv["gold_thread"]) >= 1 and int(inv["gold_badge"]) < 2:
					inv["gold_thread"] = int(inv["gold_thread"]) - 1
					inv["gold_badge"] = int(inv["gold_badge"]) + 1
				else:
					inv["badge"] = int(inv["badge"]) + 1


# === 核心季结：粮匠联动、风尚轮转与历史急单事件 ===

func _season_grain_need() -> float:
	return float(artisans) * 2.0


func _estimated_season_grain_prod() -> float:
	var fields := 0.0
	var mills := 0.0
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if cell != rec["origin"] or not bool(rec.get("active", true)):
			continue
		if rec.id not in ["grain_field", "wheat_field", "mill"]:
			continue
		var has_w := _has_water_bonus(cell)
		if String(rec["id"]) in ["grain_field", "wheat_field"]:
			fields += 6.0 * _shop_speed(rec.id, has_w, cell)
		elif String(rec["id"]) == "mill":
			mills += 9.0 * _shop_speed(rec.id, has_w, cell)
	return minf(fields * 1.5, mills) * _mill_output() / 3.0


func _settle_season() -> void:
	season_count += 1
	sound.play("settle")
	if strike_debuff_seasons > 0: strike_debuff_seasons -= 1
	if order_fail_debuff_seasons > 0: order_fail_debuff_seasons -= 1
	if market_penalty_seasons > 0: market_penalty_seasons -= 1
	if conscript_seasons > 0:
		conscript_seasons -= 1
		if conscript_seasons == 0:
			conscripted_artisans = 0

	var wage := float(artisans) * 2.0
	economy.post("匠人俸银", -wage)
	economy.close_season()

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
				_record_history("仓廪充盈 · 良匠入籍", "第 %d 季季结，余粮充足，%d 名良匠入籍投奔（%d/%d）。" % [season_count, gain, artisans, artisan_capacity])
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
		var retained := artisans > 0 and active_landmarks.has("pagoda") and randf() < Landmarks.RETENTION
		if retained:
			_toast("琉璃塔檐铃 · 匠人愿留一季，仍需速筹口粮！", COL_GOLD)
			_record_history("琉璃塔 · 匠心留城", "第 %d 季断粮，塔下善会挽留了 1 名工匠。" % season_count)
		elif artisans > 0:
			artisans -= 1
			total_desertions += 1
			era_desertions += 1
			_spawn_walker(false, "断粮出逃 -1")
			_toast("【断粮危机 · 匠人出逃】官局无粮发饷，1 名匠人连夜出逃！（剩余 %d 人）" % artisans, COL_CINNABAR)
			_record_history("断粮危机 · 匠人出逃", "第 %d 季季结无粮可发，1 名匠人连夜出逃（剩余 %d 人）。" % [season_count, artisans])

		if artisans <= 0:
			_recalc_building_staffing()
			_finish_game("【匠散局空 · 罢官去职】\n长期断粮导致在籍匠户逃亡殆尽，官营织造局彻底停摆，朝廷下旨革职查办！")
			return

		if consecutive_famine_seasons >= 2 or (not retained and total_desertions >= 2 and total_desertions % 2 == 0):
			strike_debuff_seasons = 1
			market_penalty_seasons = 1
			court_exam = maxf(0.0, court_exam - 15.0)
			_show_event_modal(
				"【恶性事件 · 匠户逃亡与罢工喧哗】",
				"因官局持续断粮、匠户接连出逃，余下匠人停机请愿喧哗，引来工部与巡城御史稽查问责！\n\n" +
				"• 全作坊罢工怠工：下季产速 -50%\n" +
				"• 御史参奏失职：考成 -15（当前 %d）\n" % roundi(court_exam) +
				"• 坊市信誉受损：下季民间礼仪订单槽位 -2\n\n" +
				"建议立即打开右侧【仓市】应急籴粮，或增建【田地 + 水力磨坊】稳住粮仓！",
				[{"label": "急筹粮饷，安抚匠户", "cb": func() -> void: pass}],
				COL_CINNABAR,
				{"banner": "era_yongle.png", "tier": "突发危机", "subtitle": "第 %d 季 · 粮荒激变" % season_count}
			)
			if court_exam <= 0.0:
				_finish_game("【考成失期 · 罢官去职】\n粮荒激变匠户导致御史连番弹劾，考成归零，革职查办！")
				return
			_record_history("匠户罢工 · 御史问责", "第 %d 季连番断粮激起匠户罢工，下季产速 -50%%，官局信誉受损。" % season_count)

	# 时令风尚每两季自动演变
	trend_seasons_left -= 1
	if trend_seasons_left <= 0:
		_rotate_market_trend()

	if not modal_host.visible and grain_status != "famine":
		_maybe_trigger_historical_event()

	_recalc_building_staffing()
	if lock_resources:
		_apply_resource_lock()
	_refresh_civilian_orders()
	_maybe_autosave()


func _maybe_autosave() -> void:
	if demo_session or prologue != null or game_over or interlude_date > 0.0:
		return
	var interval := int(Settings.get_value("auto_save_interval"))
	if interval <= 0:
		return
	var due := false
	match interval:
		1:
			due = true
		2:
			due = (season_count - 1) % 4 == 0
		3:
			due = (season_count - 1) % 12 == 0
	if not due or auto_save_last_season == season_count:
		return
	auto_save_last_season = season_count
	SaveManager.save_game(self, "auto")


func _open_pause_menu(start_page: String = "root") -> void:
	if pause_menu == null or pause_menu.visible:
		return
	_end_camera_drag(false)
	_close_resident_editor()
	pause_was_paused = paused
	paused = true
	pause_menu.open(start_page)
	_sync_speed_button()
	if sound != null:
		sound.play("open")


func _close_pause_menu() -> void:
	if pause_menu == null or not pause_menu.visible:
		return
	pause_menu.close()
	paused = pause_was_paused
	_sync_speed_button()
	_refresh_all_ui()
	if sound != null:
		sound.play("confirm", 0.9)


func _quit_from_pause() -> void:
	if pause_menu != null:
		pause_menu.close()
	Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
	Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	get_tree().quit()


func _save_block_reason() -> String:
	if demo_session:
		return "演示档仅可试玩，不能写入正常存档。"
	if era_film != null:
		return "时代短卷播放期间暂不能存档。"
	if interlude_date > 0.0:
		return "换朝过渡期间暂不能存档。"
	if game_over:
		return "本局已结案，请重新开局或读取存档。"
	if modal_host != null and modal_host.visible:
		return "当前尚有未决事件，请先处理后再存档。"
	return ""


func _save_to_slot(slot: String) -> Dictionary:
	var reason := _save_block_reason()
	if not reason.is_empty():
		SaveManager.last_save_message = reason
		_toast(reason, COL_CINNABAR)
		return {}
	var payload := SaveManager.save_game(self, slot)
	if payload.is_empty():
		var failure := String(SaveManager.last_save_message)
		_toast(failure if not failure.is_empty() else "保存失败：无法写入存档。", COL_CINNABAR)
	else:
		_toast(String(SaveManager.last_save_message) + "。", COL_TEAL)
	return payload


func _load_from_pause_menu(payload: Dictionary) -> void:
	if payload.is_empty():
		return
	SaveManager.skip_prologue_first_page = false
	SaveManager.set_pending_load(payload, false)
	pause_was_paused = false
	if pause_menu != null:
		pause_menu.close()
	_end_camera_drag(false)
	if sound != null:
		sound.play("decree")
	var state: Dictionary = payload.get("state", {})
	var grid_size := int(state.get("grid_size", 9))
	get_tree().call_deferred("change_scene_to_file", SaveManager.scene_for_grid(grid_size))


func _manual_save() -> void:
	_save_to_slot("slot_1")


func _save_cell(cell: Vector2i) -> Array:
	return [cell.x, cell.y]


func _load_cell(value: Variant) -> Vector2i:
	if value is Array and value.size() >= 2:
		return Vector2i(int(value[0]), int(value[1]))
	return Vector2i(-99, -99)


func capture_save_state() -> Dictionary:
	var buildings: Array = []
	var seen := {}
	var docks: Array = []
	var dock_seen := {}
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if rec.has("dock"):
			var dock: Dictionary = rec["dock"]
			var dkey := _save_cell(dock.get("origin", Vector2i(-99, -99)))
			var dkey_str := "%d,%d" % [dkey[0], dkey[1]]
			if not dock_seen.has(dkey_str):
				dock_seen[dkey_str] = true
				var dock_item := {
					"origin": dkey,
					"turn": int(dock.get("turn", 0)),
					"water_cells": [],
					"bank_cells": [],
					"active": bool(dock.get("active", true)),
					"progress": float(dock.get("progress", 0.0)),
					"paid_cost": float(dock.get("paid_cost", 0.0)),
				}
				for wc in dock.get("water_cells", []):
					dock_item["water_cells"].append(_save_cell(wc))
				for bc in dock.get("bank_cells", []):
					dock_item["bank_cells"].append(_save_cell(bc))
				if dock.has("construction_remaining"):
					dock_item["construction_remaining"] = float(dock["construction_remaining"])
					dock_item["construction_id"] = String(dock.get("construction_id", "river_dock"))
					dock_item["construction_stage"] = String(dock.get("construction_stage", ""))
				docks.append(dock_item)
		if cell != rec.get("origin", cell):
			continue
		var bid := String(rec.get("id", ""))
		if bid.is_empty() or bid == "office":
			continue
		if bid == "river_dock" and rec.has("dock"):
			continue
		var key := _save_cell(rec.get("origin", cell))
		var key_str := "%d,%d" % [key[0], key[1]]
		if seen.has(key_str):
			continue
		seen[key_str] = true
		var item := {
			"id": bid,
			"origin": key,
			"turn": int(rec.get("turn", 0)),
			"paid_cost": float(rec.get("paid_cost", 0.0)),
			"progress": float(rec.get("progress", 0.0)),
			"active": bool(rec.get("active", true)),
			"bridge": bool(rec.get("bridge", false)),
			"bridge_paid_cost": float(rec.get("bridge_paid_cost", 0.0)),
		}
		if rec.has("construction_remaining"):
			item["construction_remaining"] = float(rec["construction_remaining"])
			item["construction_id"] = String(rec.get("construction_id", bid))
			item["construction_stage"] = String(rec.get("construction_stage", ""))
		for field in ["staff_target", "style"]:
			if rec.has(field):
				item[field] = rec[field]
		buildings.append(item)

	var season_name: String = ["春", "夏", "秋", "冬"][(season_count - 1) % 4]
	var state := {
		"version": 1,
		"grid_size": GRID_N,
		"year": _current_year(),
		"season_name": season_name,
		"silver": silver, "grain": grain, "artisans": artisans,
		"artisan_capacity": artisan_capacity, "assigned_artisans": assigned_artisans,
		"court_exam": court_exam, "base_quality": base_quality,
		"inv": inv.duplicate(true),
		"fabric_stock": fabric_stock.duplicate(true),
		"garment_stock": garment_stock.duplicate(true),
		"era_index": era_index, "era_elapsed": era_elapsed,
		"interlude_date": interlude_date,
		"flood_time": flood_time,
		"season_timer": season_timer,
		"resource_month_timer": resource_month_timer,
		"resource_month_opening": [resource_month_opening.x, resource_month_opening.y, resource_month_opening.z, resource_month_opening.w],
		"season_count": season_count, "current_phase": current_phase,
		"time_speed": time_speed, "game_over": game_over,
		"previous_speed": previous_speed, "collected_order_notified": collected_order_notified,
		"debug_orders": debug_console.orders.duplicate(true),
		"grain_status": grain_status,
		"consecutive_famine_seasons": consecutive_famine_seasons,
		"total_desertions": total_desertions, "era_desertions": era_desertions,
		"strike_debuff_seasons": strike_debuff_seasons,
		"order_fail_debuff_seasons": order_fail_debuff_seasons,
		"conscripted_artisans": conscripted_artisans, "conscript_seasons": conscript_seasons,
		"hongzhi_refugee_triggered": hongzhi_refugee_triggered,
		"market_penalty_seasons": market_penalty_seasons,
		"court_order": court_order.duplicate(true),
		"court_fabric_order": court_fabric_order.duplicate(true),
		"court_fabric_done": court_fabric_done, "court_remaining": court_remaining,
		"court_done": court_done, "court_failed": court_failed,
		"court_urgent_played": court_urgent_played,
		"production_queue": production_queue.duplicate(true),
		"batch_serial": batch_serial, "funded_phase": funded_phase,
		"wanli_funded": wanli_funded,
		"civilian_orders": civilian_orders.duplicate(true),
		"civilian_sold_count": civilian_sold_count,
		"civilian_overdue_count": civilian_overdue_count,
		"wanli_luxury_sold": wanli_luxury_sold,
		"active_trend_id": active_trend_id, "trend_seasons_left": trend_seasons_left,
		"triggered_events": triggered_events.duplicate(true),
		"era_flags": era_flags.duplicate(true),
		"hongzhi_flood_choice": hongzhi_flood_choice,
		"crafted_gallery": crafted_gallery.duplicate(),
		"unlocked_abilities": unlocked_abilities.duplicate(true),
		"era_goals_done": era_goals_done.duplicate(true),
		"staff_first": _save_cell(staff_first),
		"free_build": free_build,
		"lock_resources": lock_resources,
		"is_night": street.scenery.is_night if street != null and street.scenery != null else false,
		"buildings": buildings, "docks": docks,
		"bureau_history": bureau.history.duplicate(true) if bureau != null else [],
		"masters": {
			"masters": masters.masters.duplicate(true),
			"retired_masters": masters.retired_masters.duplicate(true),
			"chronicles": masters.chronicles.duplicate(),
			"last_era_processed": masters.last_era_processed,
		},
		"economy": {
			"entries": economy.entries.duplicate(true),
			"previous": economy.previous.duplicate(true),
			"demand": economy.demand.duplicate(true),
			"supply": economy.supply.duplicate(true),
			"pressure": economy.pressure.duplicate(true),
			"orders": economy.orders.duplicate(),
			"era_stats": economy.era_stats.duplicate(true),
		},
		"street": {
			"stage": street.stage,
			"court_count": street.court_count,
			"fever": street.fever,
			"expires": street.expires,
			"elapsed": street.elapsed,
			"current": street.current.duplicate(true),
			"tribute_awarded": street.tribute.awarded,
		},
		"cam_target": cam_target, "cam_yaw": cam_yaw, "cam_pitch": cam_pitch, "cam_zoom": cam_zoom,
		"top_down": top_down,
	}
	return state


func _apply_save_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	prologue = null
	interlude_date = 0.0
	interlude_fast = false
	era_index = clampi(int(state.get("era_index", 0)), 0, ERAS.size() - 1)
	era_elapsed = float(state.get("era_elapsed", 0.0))
	flood_time = float(state.get("flood_time", 40.0))
	season_timer = float(state.get("season_timer", 0.0))
	resource_month_timer = float(state.get("resource_month_timer", 0.0))
	var rmo: Array = state.get("resource_month_opening", [0, 0, 0, 0])
	if rmo.size() >= 4:
		resource_month_opening = Vector4i(int(rmo[0]), int(rmo[1]), int(rmo[2]), int(rmo[3]))
	season_count = int(state.get("season_count", 1))
	current_phase = int(state.get("current_phase", 1))
	time_speed = float(state.get("time_speed", 1.0))
	previous_speed = float(state.get("previous_speed", 1.0))
	collected_order_notified = bool(state.get("collected_order_notified", false))
	debug_console.orders = state.get("debug_orders", {}).duplicate(true)
	paused = false
	game_over = bool(state.get("game_over", false))
	silver = float(state.get("silver", 80.0))
	grain = float(state.get("grain", 30.0))
	artisans = int(state.get("artisans", 3))
	artisan_capacity = int(state.get("artisan_capacity", 3))
	assigned_artisans = int(state.get("assigned_artisans", 0))
	court_exam = float(state.get("court_exam", 65.0))
	base_quality = float(state.get("base_quality", 60.0))
	for key in inv:
		inv[key] = 0
	var saved_inv: Dictionary = state.get("inv", {})
	for key in saved_inv.keys():
		inv[String(key)] = int(saved_inv[key])
	fabric_stock.clear()
	for rec in state.get("fabric_stock", []):
		if rec is Dictionary:
			var item: Dictionary = (rec as Dictionary).duplicate(true)
			item["qty"] = int(item.get("qty", 0))
			item["quality"] = int(item.get("quality", 65))
			fabric_stock.append(item)
	garment_stock.clear()
	for rec in state.get("garment_stock", []):
		if rec is Dictionary:
			garment_stock.append((rec as Dictionary).duplicate(true))
	grain_status = String(state.get("grain_status", "abundant"))
	consecutive_famine_seasons = int(state.get("consecutive_famine_seasons", 0))
	total_desertions = int(state.get("total_desertions", 0))
	era_desertions = int(state.get("era_desertions", 0))
	strike_debuff_seasons = int(state.get("strike_debuff_seasons", 0))
	order_fail_debuff_seasons = int(state.get("order_fail_debuff_seasons", 0))
	conscripted_artisans = int(state.get("conscripted_artisans", 0))
	conscript_seasons = int(state.get("conscript_seasons", 0))
	hongzhi_refugee_triggered = bool(state.get("hongzhi_refugee_triggered", false))
	market_penalty_seasons = int(state.get("market_penalty_seasons", 0))
	court_order = (state.get("court_order", {}) as Dictionary).duplicate(true)
	court_fabric_order = (state.get("court_fabric_order", {}) as Dictionary).duplicate(true)
	court_fabric_done = bool(state.get("court_fabric_done", false))
	court_remaining = float(state.get("court_remaining", 270.0))
	court_done = bool(state.get("court_done", false))
	court_failed = bool(state.get("court_failed", false))
	court_urgent_played = bool(state.get("court_urgent_played", false))
	production_queue.clear()
	for job in state.get("production_queue", []):
		if job is Dictionary:
			production_queue.append((job as Dictionary).duplicate(true))
	batch_serial = int(state.get("batch_serial", 0))
	funded_phase = int(state.get("funded_phase", 1))
	wanli_funded = bool(state.get("wanli_funded", false))
	civilian_orders.clear()
	for ord in state.get("civilian_orders", []):
		if ord is Dictionary:
			civilian_orders.append((ord as Dictionary).duplicate(true))
	civilian_sold_count = int(state.get("civilian_sold_count", 0))
	civilian_overdue_count = int(state.get("civilian_overdue_count", 0))
	wanli_luxury_sold = int(state.get("wanli_luxury_sold", 0))
	active_trend_id = String(state.get("active_trend_id", "steady_market"))
	trend_seasons_left = int(state.get("trend_seasons_left", 2))
	triggered_events = (state.get("triggered_events", {}) as Dictionary).duplicate(true)
	era_flags = (state.get("era_flags", {}) as Dictionary).duplicate(true)
	hongzhi_flood_choice = String(state.get("hongzhi_flood_choice", ""))
	crafted_gallery.clear()
	for line in state.get("crafted_gallery", []):
		crafted_gallery.append(String(line))
	unlocked_abilities = (state.get("unlocked_abilities", {}) as Dictionary).duplicate(true)
	era_goals_done = (state.get("era_goals_done", {}) as Dictionary).duplicate(true)
	staff_first = _load_cell(state.get("staff_first", [-99, -99]))
	free_build = bool(state.get("free_build", false))
	free_build_btn.set_pressed_no_signal(free_build)
	lock_resources = bool(state.get("lock_resources", false))
	lock_resources_btn.set_pressed_no_signal(lock_resources)
	if lock_resources:
		_apply_resource_lock()
	_set_night_mode(bool(state.get("is_night", false)), true)

	var saved_masters: Dictionary = state.get("masters", {})
	masters.masters.clear()
	for item in saved_masters.get("masters", []):
		if item is Dictionary:
			masters.masters.append((item as Dictionary).duplicate(true))
	masters.retired_masters.clear()
	for item in saved_masters.get("retired_masters", []):
		if item is Dictionary:
			masters.retired_masters.append((item as Dictionary).duplicate(true))
	masters.chronicles.clear()
	for line in saved_masters.get("chronicles", []):
		masters.chronicles.append(String(line))
	masters.last_era_processed = int(saved_masters.get("last_era_processed", 0))

	var saved_economy: Dictionary = state.get("economy", {})
	economy.entries = (saved_economy.get("entries", {}) as Dictionary).duplicate(true)
	economy.previous = (saved_economy.get("previous", {}) as Dictionary).duplicate(true)
	economy.demand = (saved_economy.get("demand", {}) as Dictionary).duplicate(true)
	economy.supply = (saved_economy.get("supply", {}) as Dictionary).duplicate(true)
	economy.pressure = (saved_economy.get("pressure", {}) as Dictionary).duplicate(true)
	economy.orders.clear()
	for line in saved_economy.get("orders", []):
		economy.orders.append(String(line))
	economy.era_stats.clear()
	for item in saved_economy.get("era_stats", []):
		if item is Dictionary:
			economy.era_stats.append((item as Dictionary).duplicate(true))
	while economy.era_stats.size() < 3:
		economy.era_stats.append({"delivered": 0, "court_delivered": 0, "civilian_sold": 0, "cancelled": 0, "revenue": 0, "profit": 0, "best_quality": 0, "quality_sum": 0, "thrift": 0, "waste": 0, "luxury_sold": 0, "audit_note": "待交单"})

	var saved_street: Dictionary = state.get("street", {})
	street.stage = int(saved_street.get("stage", 0))
	street.court_count = int(saved_street.get("court_count", 0))
	street.fever = int(saved_street.get("fever", 0))
	street.expires = int(saved_street.get("expires", 0))
	street.elapsed = float(saved_street.get("elapsed", 0.0))
	street.current = (saved_street.get("current", {}) as Dictionary).duplicate(true)
	street.spread.clear()
	street.preferred = null
	street.tribute.awarded = bool(saved_street.get("tribute_awarded", false))

	if bureau != null:
		bureau.history.clear()
		for item in state.get("bureau_history", []):
			if item is Dictionary:
				bureau.history.append((item as Dictionary).duplicate(true))

	_rebuild_buildings_from_save(state.get("buildings", []), state.get("docks", []))
	sound.set_era(era_index)
	if bool(state.get("top_down", false)):
		top_down = true
	else:
		top_down = false
	cam_target = state.get("cam_target", Vector3(0.0, CAMERA_FOCUS_HEIGHT, 0.0))
	cam_yaw = float(state.get("cam_yaw", HOME_YAW))
	cam_pitch = float(state.get("cam_pitch", HOME_PITCH))
	cam_zoom = clampf(float(state.get("cam_zoom", HOME_ZOOM)), 1.1, minf(max_zoom, float(Settings.get_value("camera_max_zoom"))))
	_update_camera()
	auto_save_last_season = -1
	_sync_master_visuals()
	_recalc_building_staffing()
	_rebuild_dock_cards()
	_apply_ui_settings()
	_refresh_all_ui()


func _rebuild_buildings_from_save(buildings: Array, docks: Array) -> void:
	for child in buildings_root.get_children():
		child.queue_free()
	for child in walker_root.get_children():
		child.queue_free()
	occupied.clear()
	mill_animations.clear()
	walkers.clear()
	_place_weaving_office()
	for raw in buildings:
		if not (raw is Dictionary):
			continue
		var item: Dictionary = raw
		var bid := String(item.get("id", ""))
		if bid.is_empty() or bid == "office" or not building_specs_by_id.has(bid):
			continue
		var origin := _load_cell(item.get("origin", []))
		if not _in_grid(origin):
			continue
		var spec: Dictionary = building_specs_by_id[bid]
		var turn := int(item.get("turn", 0))
		if NATURE.has(bid):
			next_nature[bid] = clampi(int(item.get("style", 0)), 0, NATURE[bid].size() - 1)
		var vis := _spawn_building_visual(origin, bid, turn)
		var rec := {
			"id": bid, "label": String(spec["label"]), "origin": origin,
			"turn": turn, "progress": float(item.get("progress", 0.0)),
			"paid_cost": float(item.get("paid_cost", 0.0)),
			"node": vis["node"], "label_node": vis["label_node"],
			"active": bool(item.get("active", true)),
		}
		if vis.has("style"):
			rec.style = vis.style
		if item.has("staff_target"):
			rec.staff_target = clampi(int(item.staff_target), 0, int(spec.workers))
		if bool(item.get("bridge", false)):
			rec["bridge"] = true
			rec["bridge_paid_cost"] = float(item.get("bridge_paid_cost", 0.0))
		if item.has("construction_remaining"):
			rec["active"] = false
			rec["construction_id"] = String(item.get("construction_id", bid))
			rec["construction_remaining"] = float(item["construction_remaining"])
			rec["construction_stage"] = String(item.get("construction_stage", ""))
			ConstructionArt.start(rec["node"], String(rec["construction_id"]), int(spec.get("width", 1)))
		for tile in _footprint(origin, int(spec.get("width", 1))):
			occupied[tile] = rec
		if rec.has("construction_remaining") and not NETWORKS.MODELS.has(bid):
			_update_site(rec)
	for raw in docks:
		if raw is Dictionary:
			_restore_dock_from_save(raw)
	var all_cells: Array[Vector2i] = []
	for cell in occupied.keys():
		all_cells.append(cell)
	_refresh_networks(all_cells)
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if rec.has("dock"):
			var cnode: Node3D = rec.get("node")
			if is_instance_valid(cnode):
				cnode.hide()
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if String(rec.get("id", "")) == "river_dock" and rec.has("dock"):
			var dock: Dictionary = rec["dock"]
			if dock.has("construction_remaining"):
				_update_site(dock)
			break
	_relocate_trapped_residents()
	if street != null and street.game != null:
		street.refresh()


func _restore_dock_from_save(item: Dictionary) -> void:
	var origin := _load_cell(item.get("origin", []))
	if not _in_grid(origin):
		return
	var turn := int(item.get("turn", 0))
	var vis := _spawn_building_visual(origin, "river_dock", turn)
	var dock := {
		"origin": origin, "turn": turn,
		"water_cells": [], "bank_cells": [],
		"node": vis["node"], "label_node": vis["label_node"],
		"paid_cost": float(item.get("paid_cost", 0.0)),
		"progress": float(item.get("progress", 0.0)),
		"active": bool(item.get("active", true)),
	}
	for raw in item.get("water_cells", []):
		var cell := _load_cell(raw)
		if occupied.has(cell):
			var canal: Dictionary = occupied[cell]
			canal["dock"] = dock
			var cnode: Node3D = canal.get("node")
			if is_instance_valid(cnode):
				cnode.hide()
			dock["water_cells"].append(cell)
	for raw in item.get("bank_cells", []):
		dock["bank_cells"].append(_load_cell(raw))
	var bank_record := {"id": "river_dock", "label": "码头", "origin": origin, "node": vis["node"], "dock": dock}
	for cell in dock["bank_cells"]:
		occupied[cell] = bank_record
	if item.has("construction_remaining"):
		dock["active"] = false
		dock["construction_id"] = String(item.get("construction_id", "river_dock"))
		dock["construction_remaining"] = float(item["construction_remaining"])
		dock["construction_stage"] = String(item.get("construction_stage", ""))
		ConstructionArt.start(dock["node"], "river_dock", 2)
		_update_site(dock)


func _rotate_market_trend() -> void:
	var pool: Array[String] = ["jiangnan_poetry", "bitter_winter", "canal_merchants"]
	if era_index == 1:
		pool = ["hongzhi_thrift", "bitter_winter", "canal_merchants"]
	elif era_index == 2:
		pool = ["canal_merchants", "jiangnan_poetry", "bitter_winter"]
	var next_id := pool[(season_count + era_index) % pool.size()]
	active_trend_id = next_id
	trend_seasons_left = 2
	var tr := CivilianMarketEngine.get_trend(active_trend_id)
	_toast("【风尚更易】%s：%s" % [String(tr["name"]), String(tr["desc"])], COL_GOLD)


func _maybe_trigger_historical_event() -> void:
	if era_index == 0 and season_count >= 2 and era_elapsed >= 25.0 and not triggered_events.has("snow_urgent"):
		triggered_events["snow_urgent"] = true
		_trigger_snow_urgent_event()
	elif era_index == 0 and season_count >= 3 and era_elapsed >= 45.0 and not triggered_events.has("yongle_military"):
		triggered_events["yongle_military"] = true
		_trigger_curated_era_event("yongle_military")
	elif era_index == 0 and season_count >= 4 and era_elapsed >= 60.0 and not triggered_events.has("purple_dye_shortage"):
		triggered_events["purple_dye_shortage"] = true
		_trigger_purple_dye_event()
	elif era_index == 0 and season_count >= 5 and era_elapsed >= 125.0 and not triggered_events.has("yongle_zhenghe"):
		triggered_events["yongle_zhenghe"] = true
		_trigger_curated_era_event("yongle_zhenghe")
	elif era_index == 1 and season_count >= 3 and era_elapsed >= 35.0 and not triggered_events.has("huishang_mixed_urgent"):
		triggered_events["huishang_mixed_urgent"] = true
		_trigger_huishang_urgent_event()
	elif era_index == 1 and era_elapsed >= 80.0 and not triggered_events.has("hongzhi_low_rank"):
		triggered_events["hongzhi_low_rank"] = true
		_trigger_curated_era_event("hongzhi_low_rank")
	elif era_index == 1 and era_elapsed >= 150.0 and not triggered_events.has("hongzhi_ningwang"):
		triggered_events["hongzhi_ningwang"] = true
		_trigger_curated_era_event("hongzhi_ningwang")
	elif era_index == 2 and era_elapsed >= 55.0 and not triggered_events.has("wanli_feiyu"):
		triggered_events["wanli_feiyu"] = true
		_trigger_curated_era_event("wanli_feiyu")
	elif era_index == 2 and era_elapsed >= 135.0 and not triggered_events.has("wanli_imperial"):
		triggered_events["wanli_imperial"] = true
		_trigger_curated_era_event("wanli_imperial")
	elif season_count >= 5 and era_elapsed >= 75.0 and not triggered_events.has("libu_inspection"):
		triggered_events["libu_inspection"] = true
		_trigger_libu_inspection_event()


func _trigger_curated_era_event(event_id: String, is_interlude: bool = false) -> void:
	if bureau == null:
		return
	var def: Dictionary = bureau.era_interlude_def(event_id) if is_interlude else bureau.era_event_def(event_id)
	if def.is_empty():
		return
	var ev_title := String(def.get("title", event_id))
	var ev_sub := String(def.get("subtitle", ""))
	if is_interlude:
		ev_sub = "%d年 · %s" % [_current_year(), ev_sub]
	var ev_tier := String(def.get("tier", "历史事件"))
	var ev_story := String(def.get("story", ""))
	var ev_source := String(def.get("source", ""))
	var ev_img := String(def.get("image", ""))
	var meta := {"banner": ev_img, "tier": ev_tier, "subtitle": ev_sub, "source": ev_source}
	var actions: Array = []
	for raw_opt in def.get("options", []):
		if not (raw_opt is Dictionary):
			continue
		var opt: Dictionary = raw_opt
		var opt_id := String(opt.get("id", ""))
		var opt_label := String(opt.get("label", "确认"))
		var opt_hint := _curated_option_hint(event_id, opt_id, String(opt.get("hint", "")))
		var req_silver := float(opt.get("require_silver", 0.0))
		actions.append({
			"label": opt_label,
			"hint": opt_hint,
			"disabled": req_silver > 0.0 and silver < req_silver,
			"cb": func() -> void: _apply_curated_event_choice(event_id, opt, ev_title, ev_story, meta),
		})
	if actions.is_empty():
		actions.append({"label": "知悉并录档", "cb": func() -> void: _record_history(ev_title, ev_story, meta)})
	_show_event_modal(ev_title, ev_story, actions, COL_GOLD if not is_interlude else COL_CINNABAR, meta, event_id == "tumu_crisis")


func _curated_option_hint(event_id: String, opt_id: String, fallback: String) -> String:
	var table := {
		"yongle_military|accept": "棉花 +2、染料 +2、考成 +4，并接下军需绵布急单（限时 95 秒）",
		"yongle_military|decline": "考成 −3，暂缓军需急单",
		"yongle_zhenghe|accept": "获拨生丝 +2、染料 +1，考成 +5",
		"yongle_zhenghe|decline": "考成 −2，婉辞此次派织",
		"hongzhi_flood|court": "考成 +12，下季产速暂缓；入万历后织户外迁",
		"hongzhi_flood|people": "粮 −8、考成 −8；入万历后受赈织户后人入局（匠人 +2）",
		"hongzhi_flood|buy": "库银 −24、考成 +5；入万历后义仓回馈（棉布 +6）",
		"hongzhi_flood|guild": "库银 +15 周转；入万历后须让利偿还 22 两",
		"hongzhi_low_rank|accept": "补子 +1、考成 +5，并接下九品文官团领衫特贡",
		"hongzhi_low_rank|decline": "考成 +2，暂缓补造",
		"hongzhi_ningwang|accept": "袍料 +1、基础品质 +3、考成 +6",
		"hongzhi_ningwang|decline": "暂辞王府礼服，无额外奖惩",
		"wanli_feiyu|accept": "已习飞鱼纹样则赏银 +24、考成 +6，否则拨金线 +2",
		"wanli_feiyu|decline": "谨守钦赐，暂不接织",
		"wanli_imperial|all": "金线 +4、品质 +4、考成 +8，并接下大婚过肩赐袍急单",
		"wanli_imperial|dragon_only": "金线 +2、考成 +3",
		"wanli_imperial|decline": "考成 +2，专供岁造",
		"tumu_crisis|all_in": "库银 +35、考成 +8",
		"tumu_crisis|people": "考成 −6、粮 +10、匠人席位 +1",
		"tumu_crisis|buy": "库银 −30、考成 +5",
		"tumu_crisis|guild": "库银 +15、考成 +2，记下商行人情",
		"jiajing_feiyu|strict": "考成 +2，谨守服制",
		"jiajing_feiyu|study": "库银 −10；入万历后飞鱼匹料直接入档（赏银 +24）",
		"jiajing_feiyu|bribe": "库银 −15、考成 +2",
	}
	return String(table.get(event_id + "|" + opt_id, fallback))


func _apply_curated_event_choice(event_id: String, opt: Dictionary, ev_title: String, ev_story: String, meta: Dictionary) -> void:
	var opt_id := String(opt.get("id", ""))
	var effects: Dictionary = opt.get("effects", {})
	var silver_delta := float(effects.get("silver", 0.0))
	if silver_delta != 0.0:
		economy.post("历史事件" if silver_delta > 0.0 else "事件支出", silver_delta)
	var court_delta := float(effects.get("court", 0.0))
	if court_delta != 0.0:
		court_exam = clampf(court_exam + court_delta, 0.0, 100.0)
	var wh: Dictionary = effects.get("warehouse", {})
	if wh.has("grain"):
		grain += float(wh["grain"]) * 5.0
	for fl in effects.get("flags", []):
		era_flags[String(fl)] = true
	if opt.has("flood_choice"):
		hongzhi_flood_choice = String(opt["flood_choice"])
		if hongzhi_flood_choice == "court":
			order_fail_debuff_seasons = maxi(order_fail_debuff_seasons, 1)
		elif hongzhi_flood_choice == "people" and grain >= 8.0:
			grain -= 8.0
	var summary := String(opt.get("label", ""))
	match event_id:
		"yongle_military":
			if opt_id == "accept":
				inv["cotton"] = int(inv.get("cotton", 0)) + 2
				inv["plant_dye"] = int(inv.get("plant_dye", 0)) + 2
				court_exam = minf(100.0, court_exam + 4.0)
				_inject_urgent_civilian_order({
					"title": "【敕】军需四色绵布",
					"desc": "北边急催红紫青黄四色绵布与鸳鸯战袄料，切记布色分明、耐穿结实。",
					"customer_rank": "commoner",
					"clarity": "clear",
					"audience": [{"group": "military_kin", "count": 10}, {"group": "farmer", "count": 4}],
					"duration": 95.0,
					"penalty_silver": 14.0,
					"pref_form": "military_padded",
					"pref_fabric": "colored_cloth",
					"pref_dye": "crimson",
					"pref_trim": "blue",
					"pref_pattern": "plain",
					"era_min": 0,
				})
				_toast("已接军需急单：拨付棉花 +2、染料 +2，考成 +4！", COL_TEAL)
		"yongle_zhenghe":
			if opt_id == "accept":
				inv["raw_silk"] = int(inv.get("raw_silk", 0)) + 2
				inv["plant_dye"] = int(inv.get("plant_dye", 0)) + 1
				court_exam = minf(100.0, court_exam + 5.0)
				_toast("领旨织造彩丝罗：拨生丝 +2、染料 +1，考成 +5！", COL_GOLD)
		"hongzhi_low_rank":
			if opt_id == "accept":
				inv["badge"] = int(inv.get("badge", 0)) + 1
				court_exam = minf(100.0, court_exam + 5.0)
				_inject_urgent_civilian_order({
					"title": "【特贡】低品文官团领衫",
					"desc": "依《明史·舆服志》为九品文官补造官绿团领衫，配乌纱帽与练鹊补，切莫僭越。",
					"customer_rank": "commoner",
					"clarity": "clear",
					"audience": [{"group": "scholar", "count": 6}],
					"duration": 105.0,
					"penalty_silver": 16.0,
					"pref_form": "civil_round_collar",
					"pref_fabric": "robe_fabric",
					"pref_dye": "green",
					"pref_trim": "black",
					"pref_pattern": "plain",
					"era_min": 1,
				})
				_toast("按制承办低品官服：补子 +1，考成 +5！", COL_TEAL)
		"hongzhi_ningwang":
			if opt_id == "accept":
				inv["robe_fabric"] = int(inv.get("robe_fabric", 0)) + 1
				base_quality = minf(100.0, base_quality + 3.0)
				court_exam = minf(100.0, court_exam + 6.0)
				_toast("承接宁靖王府礼服：袍料 +1、基础品质 +3、考成 +6！", COL_GOLD)
		"wanli_feiyu":
			if opt_id == "accept":
				if era_flags.has("feiyu_pattern"):
					economy.post("嘉靖旧稿节工", 24.0)
					court_exam = minf(100.0, court_exam + 6.0)
					_toast("花楼已有嘉靖飞鱼成稿，匹料直接入档，赏银 +24 两！", COL_GOLD)
				else:
					inv["gold_thread"] = int(inv.get("gold_thread", 0)) + 2
					_toast("领内府飞鱼赐服单：拨金线 +2，谨防类蟒僭越！", COL_GOLD)
		"wanli_imperial":
			if opt_id == "all":
				inv["gold_thread"] = int(inv.get("gold_thread", 0)) + 4
				base_quality = minf(100.0, base_quality + 4.0)
				court_exam = minf(100.0, court_exam + 8.0)
				_inject_urgent_civilian_order({
					"title": "【御用】万历大婚 · 过肩赐袍",
					"desc": "帝后大婚吉期迫近，内府急催织金妆花过肩袍料，以海水江崖与金线为尚。",
					"customer_rank": "commoner",
					"clarity": "clear",
					"audience": [{"group": "merchant", "count": 5}, {"group": "scholar", "count": 4}],
					"duration": 115.0,
					"penalty_silver": 22.0,
					"pref_form": "imperial_feiyu_robe",
					"pref_fabric": "gold_brocade",
					"pref_dye": "crimson",
					"pref_trim": "blue",
					"pref_pattern": "sea_cliff",
					"era_min": 2,
				})
				_toast("三件并办：拨金线 +4、品质 +4、考成 +8！", COL_GOLD)
			elif opt_id == "dragon_only":
				inv["gold_thread"] = int(inv.get("gold_thread", 0)) + 2
				court_exam = minf(100.0, court_exam + 3.0)
				_toast("量力接下龙袍一项：拨金线 +2，考成 +3。", COL_TEAL)
		"tumu_crisis":
			if opt_id == "people":
				artisan_capacity += 1
			_toast("土木堡之变抉择已录局志：" + summary, COL_GOLD)
		"jiajing_feiyu":
			if opt_id == "study":
				_toast("花楼已密习飞鱼纹样，入万历后飞鱼匹料可直接入档！", COL_GOLD)
			else:
				_toast("飞鱼服之辨抉择已录局志：" + summary, COL_TEAL)
	var body := "%s\n\n抉择：%s" % [ev_story, summary]
	if not String(opt.get("hint", "")).is_empty():
		body += "（%s）" % String(opt.get("hint", ""))
	_record_history(ev_title, body, meta)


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
		_toast("已承接【飞雪救急】冬衣急单，请点击市集摊位或右侧【民单】裁制交付！", COL_CINNABAR)
		_record_history("飞雪救急 · 承制冬衣", "京畿早雪，承接 12 农户与 8 军户的冬袄急单，限时 78 秒。")
	var decline_winter := func() -> void:
		court_exam = maxf(0.0, court_exam - 4.0)
		_toast("已婉拒飞雪急单，考成 -4。", COL_GOLD)
		_record_history("飞雪救急 · 婉拒冬衣", "京畿早雪，因产能吃紧婉拒冬衣急单，考成 -4。")
	_show_event_modal(
		"【天象骤变 · 飞雪急制冬衣】",
		"京畿忽降早雪，寒风刺骨！里巷老户与戍边军属急凑 20 领冬衣急单，愿付高价但催交极紧：\n\n" +
		"• 客群：12 农夫 · 8 军户（切忌拿昂贵丝绸充数）\n" +
		"• 当前风尚转为「北风骤寒 · 急需冬衣」（棉袄/胖袄 +35%）",
		[
			{"label": "接下紧急冬衣批单（限时 78 秒，逾期罚 20 两）", "cb": accept_winter},
			{"label": "量力婉拒（免违约风险，但考成 -4）", "cb": decline_winter},
		],
		COL_TEAL,
		{"banner": "era_yongle.png", "tier": "时令急单", "subtitle": "京畿早雪 · 军民冬衣"}
	)


func _trigger_purple_dye_event() -> void:
	var buy_dye := func() -> void:
		economy.post("事件采办", -16.0)
		active_trend_id = "jiangnan_poetry"
		trend_seasons_left = 2
		inv["plant_dye"] = int(inv["plant_dye"]) + 2
		_toast("抢购紫草成功！获染料 +2，坊间盛行「尚紫崇云」风尚！", COL_GOLD)
		_record_history("江南紫草歉收 · 抢购紫草", "花银 16 两抢购染料 +2，坊间盛行尚紫崇云 2 季。")
	var save_silver := func() -> void:
		active_trend_id = "steady_market"
		trend_seasons_left = 1
		_toast("稳健保本，坊间风尚趋于平实。", COL_INK)
		_record_history("江南紫草歉收 · 稳健保本", "未随紫草涨价抢购，坊间风尚趋于平实。")
	_show_event_modal(
		"【江南紫草歉收 · 染坊风尚抉择】",
		"今年江南紫草减产，市面紫草深紫染料紧俏；恰逢秦淮诗会开幕，文人与名门争相求购深紫雅服：",
		[
			{"label": "重金从徽商抢购紫草（-16 两 → 尚紫崇云风尚 2 季，书生/闺秀溢价 +25%）", "disabled": silver < 16.0, "cb": buy_dye},
			{"label": "顺势简朴保本（不花银两，维持岁时平和）", "cb": save_silver},
		],
		COL_GOLD,
		{"banner": "era_yongle.png", "tier": "风尚抉择", "subtitle": "紫草歉收 · 尚紫崇云"}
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
		_record_history("漕运大通 · 承制混合急单", "承接 10 书生、9 商贾、3 农夫混合急单，限时 85 秒。")
	var decline_batch := func() -> void:
		_toast("已婉拒码头急单，按部就班经营。", COL_INK)
		_record_history("漕运大通 · 婉拒码头急单", "船期催急，本局专注常规经营，未接混合急单。")
	_show_event_modal(
		"【漕运大通 · 徽商书生联合急单】",
		"南北漕船刚抵码头，十位赴考书生、九位徽州大贾与三名随行农夫凑了一批混合急单，点名让本局看着办：",
		[
			{"label": "承接混合急单（10书生·9商贾·3农夫，限时 85 秒，逾期罚 18 两）", "cb": accept_batch},
			{"label": "专注常规经营（婉拒急单）", "cb": decline_batch},
		],
		COL_GOLD,
		{"banner": "zhengde_extra.png", "tier": "商贸急单", "subtitle": "漕运码头 · 徽商书生"}
	)


func _trigger_libu_inspection_event() -> void:
	if court_exam >= 75.0:
		var reward := func() -> void:
			economy.post("官府嘉奖", 35.0)
			court_exam = minf(100.0, court_exam + 6.0)
			_toast("礼部嘉许！获赏银 +35 两，考成 +6！", COL_TEAL)
			_record_history("礼部巡察 · 御赐嘉许", "礼部侍郎微服访查，赞本局衣冠合制，赏银 35 两、考成 +6。")
		_show_event_modal(
			"【礼部微服巡察 · 御赐嘉许】",
			"礼部侍郎微服访查京师织造，见本局考成高居 %d 分，衣冠严守《大明会典》，特奏请嘉奖：\n\n• 恩赏库银 +35 两\n• 考成 +6" % roundi(court_exam),
			[{"label": "叩谢天恩", "cb": reward}],
			COL_TEAL,
			{"banner": "hongzhi_palace.png", "tier": "朝廷巡察", "subtitle": "礼部微服访查"}
		)
	elif court_exam < 55.0:
		var penalize := func() -> void:
			economy.post("事件罚银", -15.0)
			_toast("礼部申饬，罚银 -15 两，请尽快完成官造提振考成！", COL_CINNABAR)
			_record_history("礼部巡察 · 申饬罚俸", "御史暗访察得考成偏低，罚没库银 15 两。")
		_show_event_modal(
			"【礼部微服巡察 · 申饬罚俸】",
			"御史暗访织造局，察觉本局考成偏低（%d 分），督造松懈，当即罚俸以儆效尤：\n\n• 罚没库银 -15 两" % roundi(court_exam),
			[{"label": "领罚整肃", "cb": penalize}],
			COL_CINNABAR,
			{"banner": "hongzhi_palace.png", "tier": "朝廷巡察", "subtitle": "御史暗访问责"}
		)
	else:
		var encourage := func() -> void:
			base_quality = minf(100.0, base_quality + 4.0)
			_toast("礼部例查勉励，成布基础品质 +4！", COL_GOLD)
			_record_history("礼部巡察 · 例查勉励", "御史检视账册样衣，评曰循例称职，成布基础品质 +4。")
		_show_event_modal(
			"【礼部例行巡查 · 劝勉勤勉】",
			"巡察御史检视织造账册与样衣，评曰循例称职（考成 %d 分），勉励本局严守礼制、保质增产。" % roundi(court_exam),
			[{"label": "谨记训勉（品质 +4）", "cb": encourage}],
			COL_GOLD,
			{"banner": "hongzhi_palace.png", "tier": "朝廷巡察", "subtitle": "例行检视账册"}
		)


func _spawn_walker(incoming: bool, caption: String) -> void:
	var south_gate := Resident.find_nearest_walkable(Vector2i(OFFICE_CELLS[0].x, GRID_N - 1), occupied, GRID_N)
	var plaza := Resident.find_nearest_walkable(OFFICE_CELLS[0] + Vector2i(0, 2), occupied, GRID_N)
	var start_c := south_gate if incoming else plaza
	var goal_c := plaza if incoming else south_gate
	var role_id := "weaver" if incoming else "porter"
	var actor := Resident.new(role_id, caption, 27, "新入籍匠户" if incoming else "出逃匠户", start_c, Vector2i.UP if incoming else Vector2i.DOWN, not incoming)
	actor.map_side = GRID_N
	actor.transient = true
	actor.transient_goal = goal_c
	actor.speed = 2.4
	walker_root.add_child(actor)
	actor.place_on_cell(start_c, occupied)
	_attach_3d_label(actor, caption, 3.6, Color("d2ffd0") if incoming else Color("ffb6ab"))
	walkers.append({"actor": actor, "elapsed": 0.0})


# === 时代更替、双敕令与民间多阶层订单 ===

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
		var grant := 0
		while funded_phase < target:
			funded_phase += 1
			grant += 50 if funded_phase == 2 else 80
		economy.post("工料拨款", grant)
		_rebuild_dock_cards()
		_toast("解锁第 %d 阶工艺，拨付工料银 %d 两。可在敕令中定样排产。" % [current_phase, grant], COL_GOLD)


func _begin_interlude(fast: bool) -> void:
	interlude_date = float(ERAS[era_index].year_end + 1)
	interlude_fast = fast
	paused = false
	_advance_interlude(0.0)


func _advance_interlude(dt: float) -> void:
	var event: Dictionary = INTERLUDES[era_index]
	var key := "interlude_" + String(event.id)
	var pending := not triggered_events.has(key)
	var stop := float(event.date) if pending else float(ERAS[era_index + 1].year_start)
	# 快进和长帧也要在事件当季触发，只有土木堡会暂停。
	var previous_date := interlude_date
	interlude_date = stop if interlude_fast else minf(stop, interlude_date + dt / INTERLUDE_SECONDS_PER_YEAR)
	_process_construction((interlude_date - previous_date) * _year_seconds())
	if interlude_date >= stop:
		if interlude_clock != null:
			modal_host.hide()
			_clear_children(modal_host)
			interlude_clock = null
		if pending:
			triggered_events[key] = true
			_refresh_all_ui()
			_trigger_curated_era_event(event.id, true)
		else:
			_enter_era(era_index + 1, true)
		return
	if interlude_clock == null and modal_host.visible:
		_refresh_calendar()
		return
	if interlude_clock == null:
		_clear_children(modal_host)
		var center := CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		modal_host.add_child(center)
		interlude_clock = Button.new()
		interlude_clock.custom_minimum_size = Vector2(440, 110)
		interlude_clock.add_theme_font_size_override("font_size", 24)
		interlude_clock.pressed.connect(func(): interlude_fast = true)
		center.add_child(interlude_clock)
		modal_host.show()
	_refresh_calendar()
	interlude_clock.text = "岁月流转　%s · %d年\n点击快进至下一纪事" % [era_title_lbl.text, _current_year()]


func _enter_era(idx: int, show_popup: bool) -> void:
	var play_film := show_popup and idx in [1, 2] and idx != era_index
	interlude_date = 0.0
	debug_console.end_era()
	_cancel_batch(court_order)
	_cancel_batch(court_fabric_order)
	era_index = clampi(idx, 0, ERAS.size() - 1)
	sound.set_era(era_index)
	era_elapsed = 0.0
	era_desertions = 0
	if era_index == 1:
		flood_time = float(bureau.era_event_def("hongzhi_flood").get("trigger_elapsed", 40.0))
	var era: Dictionary = ERAS[era_index]
	current_phase = 1 if era_index == 0 else (3 if era_index == 1 else 4)
	if era_index == 2:
		base_quality = maxf(base_quality, 68.0)
		if not wanli_funded:
			wanli_funded = true
			inv.gold_thread += 15
		if not hongzhi_flood_choice.is_empty():
			var fc := hongzhi_flood_choice
			hongzhi_flood_choice = ""
			match fc:
				"court":
					order_fail_debuff_seasons = maxi(order_fail_debuff_seasons, 1)
					_record_history("弘治遗事 · 织户外迁", "当年水患优先官服，入万历后织户外迁，下季工效暂缓。", {"banner": "hongzhi_flood.png", "tier": "前朝遗事"})
				"people":
					artisan_capacity += 2
					artisans += 2
					_record_history("弘治遗事 · 故人入局", "当年先济灾户，入万历后受赈织户后人入局，匠人 +2。", {"banner": "hongzhi_flood.png", "tier": "前朝遗事"})
				"buy":
					inv["plain_cloth"] = int(inv.get("plain_cloth", 0)) + 6
					_record_history("弘治遗事 · 义仓回馈", "当年出银购衣，入万历后义仓回馈，棉布 +6。", {"banner": "hongzhi_flood.png", "tier": "前朝遗事"})
				"guild":
					economy.post("商行旧欠", -22.0)
					_record_history("弘治遗事 · 偿还商行", "当年商行代办水患周转，入万历后让利偿还 22 两。", {"banner": "hongzhi_flood.png", "tier": "前朝遗事"})

	court_order = (era["court_order"] as Dictionary).duplicate(true)
	court_fabric_order = (era["court_fabric_order"] as Dictionary).duplicate(true)
	court_fabric_done = false
	var time_mult := 1.10 if court_exam >= 80.0 else (0.85 if court_exam < 50.0 else 1.0)
	court_remaining = float(court_order["duration"]) * time_mult
	court_done = false
	court_failed = false
	court_urgent_played = false
	collected_order_notified = false
	_pause_for_collected_order()
	active_trend_id = "jiangnan_poetry" if era_index == 0 else ("hongzhi_thrift" if era_index == 1 else "canal_merchants")
	trend_seasons_left = 2
	_refresh_civilian_orders()
	if masters != null and era_index > 0:
		for msg in masters.handle_era_transition(era_index, String(era["short"]), residents):
			_toast(msg, COL_GOLD)
			_record_history("名匠传承 · " + String(era["short"]), msg)
		_sync_master_visuals()
	_rebuild_dock_cards()

	if show_popup:
		var pv: Dictionary = bureau.era_preview_def(era_index) if bureau != null else {}
		var msg := ""
		var era_banner: String = ["era_yongle.png", "era_hongzhi.png", "era_wanli.png"][era_index]
		var era_meta := {
			"banner": String(pv.get("image", era_banner)),
			"tier": "时代更替",
			"subtitle": ("%s　｜　%s" % [String(pv.get("years", "")), String(pv.get("motto", ""))]) if not pv.is_empty() else String(era["short"]),
			"source": "据《明史·舆服志》《大明会典》与《明代三朝官府订购服饰设定集》整理",
		}
		if not pv.is_empty():
			var parts := PackedStringArray()
			parts.append(String(pv.get("description", "")))
			if not String(pv.get("order_trait", "")).is_empty():
				parts.append("订单风貌：" + String(pv.get("order_trait", "")))
			if not String(pv.get("garment_trait", "")).is_empty():
				parts.append("衣冠特征：" + String(pv.get("garment_trait", "")))
			msg = "\n\n".join(parts)
		else:
			match era_index:
				0:
					msg = "迁都北平，重定汉官衣冠礼制。先开河道建【田地 + 水力磨坊】稳住粮仓，再起【匠坊四合院】扩充人手，备战永乐双敕令！"
				1:
					msg = "【弘治中兴 · 务本崇俭】\n江南水患，朝廷命织古褐麻布赈济灾户，另备玄色虎豹曳撒供校阅。请兼顾农桑与岁造。"
				2:
					msg = "【张居正考成法 · 大典御用】\n内府拨金线 15 份。解锁第 4 阶「金线」与「2级花楼提花坊（双人协同）」，质量门槛升至 80 分！善用民间华服高溢价赚银养匠，完成深紫御锦与一品织金朝服！"
		_show_event_modal("时代更替 · " + String(era["name"]), msg, [{"label": "遵旨领命", "cb": func():
			if era_film != null:
				era_film.queue_free()
				_finish_era_film()
		}], COL_GOLD, era_meta, true)
		_record_history("时代更替 · " + String(era["name"]), msg, era_meta)
		if play_film:
			_end_camera_drag(true)
			era_film = EraTransition.new(era_index)
			era_film.mute_requested.connect(sound.toggle_mute)
			era_film.finished.connect(_finish_era_film)
			ui_layer.add_child(era_film)
			sound.begin_film(era_index)
	elif bureau != null and bureau.history.is_empty():
		_record_history("永乐七年 · 初掌织造", "受命督理松汀官营织造局，旧局只余三名匠人。", {"banner": "era_yongle.png", "tier": "开局纪事", "subtitle": "永乐七年 · 1409"})

	_refresh_all_ui()


func _finish_era_film() -> void:
	sound.end_film()
	era_film = null


func _process_court_timer(dt: float) -> void:
	if court_done or court_failed or time_speed == 50.0:
		return
	court_remaining = maxf(0.0, court_remaining - dt)
	var total := float(court_order.get("duration", 270.0))
	if court_remaining <= total * 0.25 and not court_urgent_played:
		court_urgent_played = true
		_toast("【急报】朝廷朱批敕令剩余不足 25%，速至尚衣绘坊落印交旨！", COL_CINNABAR)
	if court_remaining <= 0.0:
		_trigger_court_failure()


func _trigger_court_failure() -> void:
	sound.play("reject", 0.8)
	_cancel_batch(court_order, roundi(court_order.get("fail_silver", 25.0)))
	court_failed = true
	var fine := float(court_order.get("fail_silver", 25.0))
	var exam_loss := float(court_order.get("fail_exam", 20.0))
	economy.post("误期罚银", -fine)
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
		COL_CINNABAR,
		{"banner": "hongzhi_low_rank.png", "tier": "敕令问责", "subtitle": String(court_order.get("title", ""))}
	)
	_record_history("敕令逾期 · " + String(court_order.get("title", "")),
		"罚银 %d 两，考成 -%d（余 %d）。%s" % [roundi(fine), roundi(exam_loss), roundi(court_exam), extra.strip_edges()])
	if court_exam <= 0.0 or (era_index == 2 and court_exam < 40.0):
		_finish_game("【考成失期 · 罢官去职】\n朝廷敕令误期且考成跌破红线，朝廷下旨革去织造督理之职！")


func _trigger_hongzhi_refugee_event() -> void:
	if bureau != null and not bureau.era_event_def("hongzhi_flood").is_empty():
		_trigger_curated_era_event("hongzhi_flood", false)
		return
	_show_event_modal(
		"【弘治仁政抉择 · 流民求活】",
		"邻县河水漫堤，受灾织户携家眷来到松汀求助。\n若开仓赈济，可得宝贵人手，但此后每季口粮消耗也将大增：",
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
		COL_GOLD,
		{"banner": "hongzhi_flood.png", "tier": "突发灾异", "subtitle": "弘治三年 · 河水漫过织户街巷"}
	)


func _on_refugee_accept() -> void:
	grain -= 15.0
	economy.post("安置织户", -10.0)
	artisan_capacity += 2
	artisans += 2
	court_exam = minf(100.0, court_exam + 10.0)
	_spawn_walker(true, "流民入局 +2")
	_recalc_building_staffing()
	_toast("以工代赈！收容 2 名流民匠人，考成 +10，请务必保障磨坊供粮！", COL_TEAL)
	_record_history("弘治仁政 · 开仓赈济", "开仓赈济流民织户，得匠人 +2、席位 +2，考成 +10。")
	_refresh_all_ui()


func _on_refugee_refuse() -> void:
	court_exam = maxf(0.0, court_exam - 5.0)
	_toast("已闭仓自保，考成 -5。", COL_GOLD)
	_record_history("弘治仁政 · 闭仓自保", "邻县流民求活，因存粮吃紧闭仓自保，考成 -5。")
	_refresh_all_ui()


func _process_civilian_timers(dt: float) -> void:
	if civilian_orders.is_empty():
		return
	var expired_indices: Array[int] = []
	for i in range(civilian_orders.size()):
		var ord: Dictionary = civilian_orders[i]
		if time_speed == 50.0 and (ord.get("urgent", false) or not _job_for(ord).is_empty()):
			continue
		var rem := float(ord.get("remaining", float(ord.get("duration", 95.0)))) - dt
		ord["remaining"] = rem
		if rem <= 20.0 and (ord.get("urgent", false) or not _job_for(ord).is_empty()) and not bool(ord.get("_urgent_notified", false)):
			ord["_urgent_notified"] = true
			_toast("【民单临期】「%s」仅剩不足 20 秒，逾期将赔付违约银！" % String(ord["title"]), Color("9c5d18"))
		if rem <= 0.0:
			expired_indices.append(i)
	if not expired_indices.is_empty():
		expired_indices.reverse()
		for idx in expired_indices:
			var lost_ord: Dictionary = civilian_orders[idx]
			if not bool(lost_ord.get("urgent", false)) and _job_for(lost_ord).is_empty():
				civilian_orders.remove_at(idx)
				continue
			_cancel_batch(lost_ord, roundi(lost_ord.get("penalty_silver", 10.0)))
			var fine := float(lost_ord.get("penalty_silver", 10.0))
			economy.post("误期罚银", -fine)
			civilian_overdue_count += 1
			court_exam = maxf(0.0, court_exam - 2.0)
			civilian_orders.remove_at(idx)
			_toast("【民单逾期违约】「%s」误期！赔付违约金 -%d 两，考成 -2。" % [String(lost_ord["title"]), roundi(fine)], COL_CINNABAR)
		_refresh_civilian_orders()


func _refresh_civilian_orders() -> void:
	var slots := 2
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if cell == rec["origin"] and String(rec["id"]) in ["market_stalls", "silk_market"] and not rec.has("construction_remaining"):
			slots += 2
	if market_penalty_seasons > 0:
		slots = maxi(1, slots - 2)
	var eligible: Array[Dictionary] = []
	for tpl in CIVILIAN_TEMPLATES:
		if int(tpl["era_min"]) <= era_index:
			eligible.append(tpl)
	while civilian_orders.size() > slots and not civilian_orders.back().get("urgent", false) and _job_for(civilian_orders.back()).is_empty():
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
		_toast("本幕官府布料敕令已验讫落印！", COL_TEAL)
		return
	_open_batch_desk(court_fabric_order)


func _open_court_desk() -> void:
	if court_done:
		_toast("本幕朝廷敕令已圆满落印交旨！", COL_TEAL)
		return
	if court_failed:
		_toast("本幕敕令已逾期受罚，请推进至下幕。", COL_CINNABAR)
		return
	_open_batch_desk(court_order)


func _open_civilian_desk(order_idx: int) -> void:
	if order_idx < 0 or order_idx >= civilian_orders.size():
		return
	market_overlay.hide()
	var civ_bonus := 1.25 if unlocked_abilities.has("official_civil") else 1.0
	_open_batch_desk(civilian_orders[order_idx], civ_bonus)


func _job_for(order: Dictionary) -> Dictionary:
	for job in production_queue:
		if is_same(job.order, order):
			return job
	return {}


func _open_batch_desk(order: Dictionary, bonus: float = 1.0) -> void:
	if prologue:
		_toast("正式订单在序章完成后开放。")
		return
	var job := _job_for(order)
	if not job.is_empty():
		_show_event_modal(String(order.title), _job_status(job) + "\n" + _plan_text(job),
			[{"label": "继续生产", "cb": func(): pass}], COL_TEAL)
		return
	batch_serial += 1
	order["_batch_id"] = batch_serial
	var draft := order.duplicate(true)
	draft["_dye_market"] = street.dye_market()
	draft["_sale_multiplier"] = economy.civilian_multiplier()
	draft["trend_id"] = active_trend_id
	draft["exam_civil_mult"] = _exam_civil_payout_mult()
	if lock_resources:
		_apply_resource_lock()
	var stock := inv.duplicate()
	stock["_stock"] = fabric_stock
	var quality := base_quality + (8.0 if unlocked_abilities.has("military_farm") else 0.0)
	desk_modal.call("open_for_order", draft, stock, minf(100.0, quality), era_index, bonus)


func _live_order(result: Dictionary) -> Dictionary:
	var serial := int(result.order.get("_batch_id", -1))
	if serial < 0 or game_over:
		return {}
	var orders: Array = civilian_orders.duplicate()
	orders.append_array(debug_console.orders.values())
	if not court_done and not court_failed:
		orders.append(court_order)
	if not court_fabric_done:
		orders.append(court_fabric_order)
	for order in orders:
		if int(order.get("_batch_id", -1)) == serial and _job_for(order).is_empty():
			return order
	return {}


func _staffed(shop: String) -> int:
	if shop == "office":
		return 1
	var count := 0
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if rec.origin == cell and rec.id == shop and rec.get("active", false):
			count += 1
	return count


func _shop_name(shop: String) -> String:
	return "织造署验布" if shop == "office" else String(building_specs_by_id[shop].label)


func _blocker(plan: Dictionary) -> String:
	var spec: Dictionary = plan.result.selection.fabric_spec
	var debug_order := bool(plan.result.order.get("debug_order", false))
	if not debug_order and spec.material == "silk" and current_phase < 3:
		return "生丝工艺待第三阶开放（永乐开局后 120 秒）"
	if not debug_order and (spec.weave == "jin" or plan.result.selection.gold) and current_phase < 4:
		return "织金工艺待万历开放"
	for stage in plan.stages:
		if _staffed(stage.shop) == 0:
			return "请建造并配足工匠：" + _shop_name(stage.shop)
	if plan.cost > 0 and silver < plan.cost:
		return "库银不足，还缺 %d 两" % ceili(plan.cost - silver)
	return ""


func _materials_text(items: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in items:
		parts.append("%s×%d" % [RES_NAMES[key], items[key]])
	return "无" if parts.is_empty() else "、".join(parts)


func _plan_text(plan: Dictionary) -> String:
	var result: Dictionary = plan.result
	var route := PackedStringArray()
	var position := production_queue.find(plan)
	var row: Dictionary = economy.forecast(plan).back() if position < 0 else economy.forecast()[position]
	for stage in plan.stages:
		route.append(_shop_name(stage.shop))
	var unit := "匹" if result.is_fabric_order else "件"
	return ("%s · %d%s · 品质 %d\n%s\n" +
		"同款现货 %d 匹，另织 %d 匹，另绣 %d 枚补子\n" +
		"库料：%s\n补购：%s%s\n" +
		"支出 %d 两（含赶工 %d 两） · 预计收入 %d 两\n" +
		"全外购 %d 两 · 库料省 %d 两 · 预计现金毛利 %+d 两\n%s\n%s") % [
		BatchPlan.MODES[result.mode], plan.qty, unit, roundi(result.quality), result.selection.fabric_tags,
		plan.ready, plan.weave, plan.sew, _materials_text(plan.take), _materials_text(plan.buy),
		"（含时兴染料加价 %d 两）" % plan.dye_fee if plan.dye_fee > 0 else "",
		plan.cost, plan.fee, economy.revenue(plan), plan.full_cost, plan.full_cost - plan.cost,
		economy.revenue(plan) - plan.cost, " → ".join(route), economy.timing(row)]


func _locate_material(key: String) -> void:
	if prologue:
		prologue.open_desk()
		desk_modal._eval_lbl.text = "老掌柜已找回官拨料样，请按来样再试。"
		return
	desk_modal.hide()
	if key == "gold_thread":
		drawer_open = true
		active_drawer_tab = "warehouse"
		_refresh_drawer_tabs()
		_toast("仓市可购入" + String(RES_NAMES[key]) + "，也可在排产时补购。")
		return
	var bid: String = {
		"plain_cloth": "loom", "robe_fabric": "loom", "colored_cloth": "dye_workshop",
		"badge": "embroidery_tailor", "gold_badge": "embroidery_tailor", "gold_brocade": "jacquard_loom",
		"raw_silk": "silk_wash", "plant_dye": "dye_workshop", "ramie": "ramie_field", "cotton": "cotton_field", "silkworm": "silkworm_house"
	}[key]
	var spec: Dictionary = building_specs_by_id[bid]
	var tip := String(spec.label) + " · " + String(spec.desc)
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if rec.id == bid:
			cam_target = _cell_to_world(rec.origin, CAMERA_FOCUS_HEIGHT)
			cam_zoom = 7.0
			_update_camera()
			_toast(tip)
			return
	active_build_cat = spec.cat
	demolish_mode = false
	if _building_unlocked(spec):
		selected_build_id = bid
	else:
		_select_first_available_building()
		tip = "第 %d 阶解锁 · " % spec.phase + tip
	_rebuild_dock_cards()
	_refresh_all_ui()
	_refresh_hover(true)
	_toast(tip)


func _on_desk_submitted(result: Dictionary) -> void:
	if prologue:
		if prologue.step == 6:
			_archive_delivery(result)
			_record_compendium(result, {}, roundi(result.get("payout", 0.0)))
		prologue.submitted(result)
		return
	var order := _live_order(result)
	if order.is_empty():
		return
	var plan := economy.quote(result)
	var issue := _blocker(plan)
	var actions := []
	if issue.is_empty():
		actions.append({"label": "确认扣料并排产", "cb": func(): _start_batch(result)})
	if plan.weave > 0:
		var tier := "gold_brocade" if result.selection.fabric_spec.weave == "jin" else "robe_fabric"
		actions.append({"label": "待织 %d 匹　·　定位织坊" % plan.weave, "cb": _locate_material.bind(tier)})
	if plan.sew > 0:
		actions.append({"label": "缺补子 × %d　·　定位裁缝成衣坊" % plan.sew, "cb": _locate_material.bind("badge")})
	for key in plan.buy:
		actions.append({"label": "缺%s × %d　·　定位来源" % [RES_NAMES[key], plan.buy[key]], "cb": _locate_material.bind(key)})
	actions.append({"label": "暂不排产", "cb": func(): pass})
	var limit := economy.limit(plan)
	var note := "剩余 %d 秒，确认即扣料，完工自动交付。误期不退工料。" % ceili(limit)
	if not production_queue.is_empty():
		note += " 当前在制 %d 批。" % production_queue.size()
	_show_event_modal("排产核算 · " + String(order.title), _plan_text(plan) + "\n" + note + "\n" + issue, actions, COL_TEAL)


func _start_batch(result: Dictionary) -> void:
	var order := _live_order(result)
	if order.is_empty():
		return
	var plan := economy.quote(result)
	var bonus_note := _apply_master_batch_bonus(plan)
	if not _blocker(plan).is_empty():
		return
	plan.order = order
	plan.stock_quality = 0
	for rec in fabric_stock:
		if rec.spec == result.selection.fabric_spec:
			plan.stock_quality = rec.quality
			break
	for i in range(plan.ready):
		_consume_fabric_stock(result.selection.fabric_spec, "")
	for key in plan.take:
		inv[key] -= plan.take[key]
	economy.post("排产补料", -int(plan.cost - plan.fee))
	economy.post("赶工工钱", -int(plan.fee))
	economy.bought(plan.buy)
	if lock_resources:
		_apply_resource_lock()
	production_queue.append(plan)
	_toast("已排产 · " + _job_status(plan) + ("　" + bonus_note if not bonus_note.is_empty() else ""), COL_TEAL)


func _job_status(job: Dictionary) -> String:
	var stage: Dictionary = job.stages[0]
	var shop := String(stage.shop)
	if _staffed(shop) == 0:
		return "停工 · 请恢复" + _shop_name(shop) + "人手"
	for other in production_queue:
		if is_same(other, job):
			break
		if other.stages[0].shop == shop:
			return _shop_name(shop) + "排队中"
	return "%s %d/%d" % [_shop_name(shop), floori(job.elapsed / stage.seconds), stage.qty]


func _cancel_batch(order: Dictionary, fine := 0) -> void:
	var job := _job_for(order)
	if not job.is_empty():
		economy.record(job, -fine, "到期停产")
		production_queue.erase(job)


# Each staffed building contributes its own work time to the oldest
# matching stage. The same time cannot also produce idle stock.
func _work_batch(shop: String, dt: float, speed: float) -> bool:
	for job in production_queue:
		var stage: Dictionary = job.stages[0]
		if stage.shop != shop:
			continue
		var limit := economy.limit(job)
		job.elapsed += clampf(limit, 0.0, dt) * speed
		if job.elapsed >= stage.qty * stage.seconds:
			job.done += stage.qty * stage.seconds
			job.stages.pop_front()
			job.elapsed = 0.0
			if job.stages.is_empty():
				production_queue.erase(job)
				_deliver_batch(job)
		return true
	return false


func _deliver_batch(job: Dictionary) -> void:
	var result: Dictionary = job.result
	var sel: Dictionary = result.selection
	var payout := float(result["payout"])
	var qual := float(result["quality"])
	_archive_delivery(result, job)
	var debug_order := bool(job.order.get("debug_order", false))
	if debug_order:
		var payment := economy.revenue(job)
		economy.post("官府交付", payment)
		garment_stock[0].payout = payment
		debug_console.orders.erase(sel.form)
		_toast("官府调试单交付 · %s" % sel.form_label, COL_GOLD)
	elif bool(result["is_court"]) and bool(result.get("is_fabric_order", false)):
		court_fabric_done = true
		var mult := _exam_court_payout_mult()
		if unlocked_abilities.has("libu_praise"): mult += 0.20
		var final_silver := roundf(payout * mult)
		economy.post("官府交付", final_silver)
		garment_stock[0].payout = roundi(final_silver)
		var exam_gain := float(court_fabric_order.get("exam_gain", 10.0))
		court_exam = minf(100.0, court_exam + exam_gain)
		crafted_gallery.append("【官造布料】%s（%s，品质 %d）" % [String(court_fabric_order["title"]), String(sel.get("fabric_tags", "")), roundi(qual)])
		_toast("官府验布落印！拨银 +%d 两，考成 +%d！" % [roundi(final_silver), roundi(exam_gain)], COL_GOLD)
	elif bool(result["is_court"]):
		court_done = true
		var mult := _exam_court_payout_mult()
		if unlocked_abilities.has("libu_praise"): mult += 0.20
		var final_silver := roundf(payout * mult)
		economy.post("官府交付", final_silver)
		garment_stock[0].payout = roundi(final_silver)
		var exam_gain := float(court_order.get("exam_gain", 15.0)) + (5.0 if qual >= float(court_order.get("quality_min", 70.0)) + 10.0 else 0.0)
		court_exam = minf(100.0, court_exam + exam_gain)
		crafted_gallery.append("【官造成衣】%s（品质 %d）" % [String(court_order["title"]), roundi(qual)])
		_toast("物勒工名 · 落印交旨！拨银 +%d 两，考成 +%d！" % [roundi(final_silver), roundi(exam_gain)], COL_GOLD)
	else:
		var final_payout := economy.revenue(job)
		economy.post("民间销售", final_payout)
		garment_stock[0].payout = roundi(final_payout)
		civilian_sold_count += 1
		if era_index == 2 and final_payout >= 45.0:
			wanli_luxury_sold += 1
		crafted_gallery.append("【民礼】%s·%s（售 %d 两）" % [String(sel.get("dye_label", "")), String(sel["form_label"]), roundi(final_payout)])
		civilian_orders.erase(job.order)
		_toast("民间礼服成交！获利银 +%d 两（品质 %d）。" % [roundi(final_payout), roundi(qual)], COL_TEAL)

	economy.record(job, garment_stock[0].payout, "已交付")
	garment_stock[0]["profit"] = garment_stock[0].payout - job.cost
	if bool(result["is_court"]):
		var fabric_done := bool(result.get("is_fabric_order", false))
		var done_title := String(job.order.get("title", ""))
		_record_history(("官造布料 · " if fabric_done else "官造成衣 · ") + done_title,
			"品质 %d，拨银 %d 两，本批利润 %+d 两。%s" % [roundi(qual), int(garment_stock[0].payout), int(garment_stock[0].profit), "已登入库房匹料。" if fabric_done else "已录成衣柜。"])
	else:
		_record_history("民礼成交 · " + String(sel.get("form_label", "")),
			"%s，售得 %d 两，品质 %d，本批利润 %+d 两。" % [String(sel.get("fabric_tags", "")), int(garment_stock[0].payout), roundi(qual), int(garment_stock[0].profit)])
	if not debug_order:
		street.deliver(job)
		_advance_masters(result)
	_record_compendium(result, job, int(garment_stock[0].payout))
	sound.play("deliver")
	if not result.is_court:
		_refresh_civilian_orders()

	_check_era_goals()
	_refresh_all_ui()


func _archive_delivery(result: Dictionary, job: Dictionary = {}) -> void:
	var sel: Dictionary = result.selection
	garment_stock.push_front({
		"qty": job.get("qty", 1), "cost": job.get("cost", 0), "mode": result.get("mode", 0),
		"order_type": String(sel.get("order_type", "garment")),
		"title": String((result.get("order", {}) as Dictionary).get("title", sel.get("form_label", "成品"))),
		"costume_id": String(sel.get("costume_id", "costume_daopao")),
		"fabric_spec": (sel.get("fabric_spec", FabricSpec.default_spec()) as Dictionary).duplicate(true),
		"fabric_tags": String(sel.get("fabric_tags", "")),
		"quality": roundi(result.quality),
		"payout": roundi(result.payout),
	})


func _current_year() -> int:
	if interlude_date > 0.0:
		return floori(interlude_date)
	var era: Dictionary = ERAS[era_index]
	var years := int(era["year_end"]) - int(era["year_start"]) + 1
	return int(era["year_start"]) + mini(years - 1, floori(years * era_elapsed / float(era["duration"])))


func _craftsman_signature() -> String:
	if masters == null or masters.masters.is_empty():
		return "织造局匠户"
	var names := PackedStringArray()
	for item in masters.masters:
		if not String(item.get("chief_post", "")).is_empty():
			names.append(masters.resident_display_name(String(item["resident_id"]), residents, String(item.get("fallback_name", ""))))
	if names.is_empty():
		for item in masters.masters:
			if String(item.get("specialty", "")) in ["embroidery", "weaving"]:
				names.append(masters.resident_display_name(String(item["resident_id"]), residents, String(item.get("fallback_name", ""))))
	return "织造局匠户" + (" · " + "、".join(names) if not names.is_empty() else "")


func _equipment_text(sel: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in ["trim_label", "belt_label", "headwear_label"]:
		var value := String(sel.get(key, ""))
		if not value.is_empty() and not value.begins_with("无"):
			parts.append(value)
	if bool(sel.get("xiapei", false)):
		parts.append("霞帔")
	return "、".join(parts)


func _compendium_context(result: Dictionary, actual_payout: int) -> Dictionary:
	var sel: Dictionary = result.get("selection", {})
	var fspec: Dictionary = sel.get("fabric_spec", FabricSpec.default_spec())
	var era: Dictionary = ERAS[era_index]
	var parts := String(era.get("name", "")).split(" · ")
	var era_label := ("%s · %s" % [parts[1], parts[2]]) if parts.size() >= 3 else String(era.get("short", "永乐"))
	var material_name := String(FabricSpec.find_item(FabricSpec.MATERIALS, String(fspec.get("material", "cotton"))).get("label", fspec.get("material", "棉")))
	var weave_name := String(FabricSpec.find_item(FabricSpec.WEAVES, String(fspec.get("weave", "juan"))).get("label", fspec.get("weave", "绢")))
	var jacquard_name := String(FabricSpec.find_item(FabricSpec.JACQUARDS, String(fspec.get("jacquard", "none"))).get("label", "无提花"))
	var embroidery_name := String(FabricSpec.find_item(FabricSpec.EMBROIDERIES, String(fspec.get("embroidery", "none"))).get("label", "无绣"))
	if jacquard_name != "无" and jacquard_name != "无提花":
		weave_name += " · " + jacquard_name
	var color_name := String(sel.get("dye_label", sel.get("dye", "素色")))
	return {
		"form_label": String(sel.get("form_label", "")),
		"category": compendium.category_for(String(sel.get("form", ""))),
		"material_name": material_name,
		"weave_name": weave_name,
		"jacquard_name": jacquard_name,
		"color_name": color_name,
		"dye_craft": "草木浸染（%s）" % color_name,
		"motif_name": String(sel.get("pattern_label", "素面无纹")),
		"embroidery_name": embroidery_name,
		"equipment": _equipment_text(sel),
		"era_label": era_label,
		"year": _current_year(),
		"craftsman": _craftsman_signature(),
		"price": float(actual_payout),
		"quality": float(result.get("quality", 60.0)),
		"route": "court" if bool(result.get("is_court", false)) else "civilian",
		"order_title": String((result.get("order", {}) as Dictionary).get("title", "")),
	}


func _record_compendium(result: Dictionary, job: Dictionary, actual_payout: int) -> void:
	if compendium == null:
		return
	var sel: Dictionary = result.get("selection", {})
	var context := _compendium_context(result, actual_payout)
	var order: Dictionary = job.get("order", result.get("order", {}))
	if result.get("is_court", false) and not order.get("debug_order", false) and not order.get("lesson", false) and order.has("req_form"):
		# 只留验样条件，去掉批次号、时限、报酬和行情。
		var sample := {"kind": "court", "order_type": "garment", "era": era_index}
		for key in order:
			if String(key).begins_with("req_") or key in ["id", "title", "desc", "quality_min"]:
				sample[key] = order[key]
		context["official_sample"] = sample.duplicate(true)
	var rec: Dictionary = compendium.record_delivery(sel, context)
	if rec.is_empty():
		return
	var entry: Dictionary = rec.get("entry", {})
	if bool(rec.get("is_new", false)):
		_toast("《大明衣冠图鉴》新收录 · " + String(entry.get("custom_name", entry.get("default_name", ""))), COL_GOLD)
	if bureau != null and bureau.archive.visible and bureau.page == 0:
		bureau._refresh_archive()


func _apply_master_batch_bonus(plan: Dictionary) -> String:
	if masters == null:
		return ""
	var notes := PackedStringArray()
	var sel: Dictionary = plan.result.get("selection", {})
	var spec: Dictionary = sel.get("fabric_spec", {})
	var quality_bonus := float(masters.embroidery_quality_bonus())
	if quality_bonus > 0.0:
		notes.append("绣坊名匠 +%.0f 品质" % quality_bonus)
	if String(spec.get("dye", "plain")) != "plain" and bool(masters.roll_special_dye_bonus()):
		quality_bonus += 4.0
		notes.append("染坊名匠 +4 品质")
	if quality_bonus > 0.0:
		plan.result["quality"] = minf(100.0, float(plan.result.get("quality", 0.0)) + quality_bonus)
	if bool(masters.roll_silk_saved()):
		var saved := false
		if int(plan.buy.get("raw_silk", 0)) > 0:
			plan.buy["raw_silk"] = int(plan.buy["raw_silk"]) - 1
			if int(plan.buy["raw_silk"]) <= 0:
				plan.buy.erase("raw_silk")
			var price := int(economy.price("raw_silk"))
			plan.cost = int(plan.cost) - price
			plan.full_cost = maxi(0, int(plan.full_cost) - price)
			saved = true
		elif int(plan.take.get("raw_silk", 0)) > 0:
			plan.take["raw_silk"] = int(plan.take["raw_silk"]) - 1
			if int(plan.take["raw_silk"]) <= 0:
				plan.take.erase("raw_silk")
			saved = true
		if saved:
			plan.estimated = economy.revenue(plan) - int(plan.cost)
			notes.append("织造名匠节耗生丝 1 份")
	return " · ".join(notes)


func _advance_masters(result: Dictionary) -> void:
	if masters == null:
		return
	var sel: Dictionary = result.get("selection", {})
	var spec: Dictionary = sel.get("fabric_spec", {})
	for item in masters.masters:
		var spec_id := String(item.get("specialty", ""))
		var active := spec_id in ["embroidery", "weaving"]
		if spec_id == "dyeing" and String(spec.get("dye", "plain")) != "plain":
			active = true
		if spec_id == "commerce" and not bool(result.get("is_court", false)):
			active = true
		if active:
			masters.record_resident_work(String(item.get("resident_id", "")), "", "")
	_sync_master_visuals()


func _on_desk_rejected(reason: String, penalty_exam: float) -> void:
	if desk_modal._order.get("debug_order", false):
		_toast(reason + "（调试单不扣考成）", COL_CINNABAR)
		return
	if prologue:
		if not prologue.rescued:
			prologue.rescued = true
			desk_modal._apply_form_defaults()
			desk_modal._eval_lbl.text = "老掌柜已按来样改好，未扣考成。请再落印。"
		else:
			desk_modal._eval_lbl.text = reason + "，可改样重试。"
		return
	court_exam = maxf(0.0, court_exam - penalty_exam)
	sound.play("reject", 0.85)
	_toast("%s（考成 -%d）" % [reason, roundi(penalty_exam)], COL_CINNABAR)
	_refresh_all_ui()


func _check_era_goals() -> void:
	var has_water_boosted := false
	var has_full_jacquard := false
	for cell in occupied:
		var rec: Dictionary = occupied[cell]
		if cell != rec["origin"] or rec.has("construction_remaining"): continue
		var b_id := String(rec["id"])
		if b_id in ["mill", "dye_workshop", "grain_field", "wheat_field"] and _has_water_bonus(cell):
			has_water_boosted = true
		if b_id == "jacquard_loom" and bool(rec.get("active", false)):
			has_full_jacquard = true

	match era_index:
		0:
			if has_water_boosted: era_goals_done["y1"] = true
			if artisans >= 5 and era_desertions == 0: era_goals_done["y2"] = true
			if court_done: era_goals_done["y3"] = true
		1:
			if era_desertions == 0 and era_elapsed >= SEASON_SECONDS * 2: era_goals_done["j1"] = true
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


func _market_buy(res_key: String, amount: int = 1) -> void:
	if prologue:
		_toast("序章使用官拨原料，出师后可采买。")
		return
	var price := economy.price(res_key) * amount
	if silver < price:
		_toast("库银不足 %d 两，无法采买！" % roundi(price), COL_CINNABAR)
		return
	economy.post("市集采买", -price)
	economy.bought({res_key:amount})
	if res_key == "grain":
		grain += float(amount)
		if grain >= _season_grain_need():
			grain_status = "abundant" if grain >= _season_grain_need() * 1.5 else "tight"
		_toast("市集应急籴粮 +%d 份（-%d 两）！" % [amount, roundi(price)], COL_TEAL)
	else:
		inv[res_key] = int(inv.get(res_key, 0)) + amount
		_toast("市集急购【%s】+%d（-%d 两）。" % [String(RES_NAMES.get(res_key, res_key)), amount, roundi(price)], COL_TEAL)
	sound.play("confirm", 1.15)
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
	_record_history("终局 · " + ending, reason, {"banner": "wanli_imperial.png", "tier": "终局结案"})
	_show_event_modal(
		"终局结案 · " + ending,
		"%s\n\n最终考成：%d 分 | 结余库银：%d 两 | 在籍匠人：%d 人 | 累计出逃：%d 人\n\n《大明衣冠礼制图录》留档：\n%s" % [
			reason, roundi(court_exam), roundi(silver), artisans, total_desertions, gallery_text
		],
		[{"label": "重开一局", "cb": func() -> void: get_tree().reload_current_scene()}],
		COL_GOLD,
		{"banner": "wanli_imperial.png", "tier": "终局结案", "subtitle": "大明织造录 · 考成定论"}
	)


# ==============================================================================
# === 全新明代宣纸宋韵 UI 体系（松汀资源图标 + 官府双敕令 + 五维库房 + 多阶层民单） ===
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


func _make_stat_block(parent: Control, slot: int, title: String, texture: Texture2D, region: Rect2) -> Label:
	var block := Control.new()
	# 底图圆心在面板的 x = 48、185、322、459。
	block.position = Vector2(25 + slot * 137, 19)
	block.size = Vector2(126, 46)
	block.tooltip_text = title
	block.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(block)

	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = region
	atlas.filter_clip = true
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture = atlas
	icon.position = Vector2(-2, -2)
	icon.size = Vector2(50, 50)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(icon)

	var numbers := Control.new()
	numbers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(numbers)
	var number_font := FontVariation.new()
	number_font.base_font = block.get_theme_font("font", "Label")
	number_font.variation_embolden = 0.7
	var val := Label.new()
	val.add_theme_font_override("font", number_font)
	val.add_theme_font_size_override("font_size", 18)
	val.add_theme_color_override("font_color", COL_INK)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val.mouse_filter = Control.MOUSE_FILTER_IGNORE
	numbers.add_child(val)

	var change := Label.new()
	change.add_theme_font_override("font", number_font)
	change.add_theme_font_size_override("font_size", 12)
	change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	change.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	change.mouse_filter = Control.MOUSE_FILTER_IGNORE
	numbers.add_child(change)
	resource_delta_labels.append(change)
	return val


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "HUDLayer"
	add_child(ui_layer)

	var root := Control.new()
	hud_root = root
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.set_color("font_color", "Label", COL_INK)
	theme.set_color("font_color", "TooltipLabel", COL_IVORY)
	theme.set_font_size("font_size", "TooltipLabel", 17)
	theme.set_stylebox("panel", "TooltipPanel", _style_box(Color("142e29"), COL_BORDER, 1, 5, 12, 8))
	theme.set_color("font_color", "Button", COL_INK)
	theme.set_color("font_hover_color", "Button", COL_IVORY)
	theme.set_color("font_pressed_color", "Button", COL_IVORY)
	theme.set_color("font_disabled_color", "Button", Color("574f44"))
	theme.set_stylebox("normal", "Button", _style_box(COL_PAPER_DEEP, COL_BORDER, 1, 5, 10, 5))
	theme.set_stylebox("hover", "Button", _style_box(COL_TEAL_LIGHT, COL_TEAL, 1, 5, 10, 5))
	theme.set_stylebox("pressed", "Button", _style_box(COL_TEAL, COL_TEAL, 1, 5, 10, 5))
	theme.set_stylebox("disabled", "Button", _style_box(Color("e6decb"), Color("cfc4ad"), 1, 5, 10, 5))
	root.theme = theme
	ui_layer.add_child(root)
	root.resized.connect(_fit_drawer_scroll)

	# ① 左上角 · 核心资源与人口栏
	var res_panel := TextureRect.new()
	res_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	res_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if ResourceLoader.exists(RESOURCE_FRAME_PATH):
		res_panel.texture = ResourceLoader.load(RESOURCE_FRAME_PATH) as Texture2D
	elif FileAccess.file_exists(RESOURCE_FRAME_PATH):
		var frame_image := Image.load_from_file(RESOURCE_FRAME_PATH)
		if frame_image != null:
			res_panel.texture = ImageTexture.create_from_image(frame_image)
	res_panel.position = Vector2(0, 0)
	res_panel.size = Vector2(590, 84)
	res_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(res_panel)

	silver_val_lbl = _make_stat_block(
		res_panel, 0, "库银", preload("res://assets/songting/ui/resources/silver.png"), Rect2(52, 54, 152, 152)
	)
	grain_val_lbl = _make_stat_block(
		res_panel, 1, "粮食", preload("res://assets/songting/ui/resources/grain.png"), Rect2(52, 60, 152, 152)
	)
	artisan_val_lbl = _make_stat_block(
		res_panel, 2, "匠人", preload("res://assets/songting/ui/resources/artisans.png"), Rect2(57, 54, 148, 148)
	)
	exam_val_lbl = _make_stat_block(
		res_panel, 3, "朝廷考成", preload("res://assets/songting/ui/resources/court_exam.png"), Rect2(34, 47, 164, 164)
	)

	# 右上角 · 自由建造、推进时代和纪年卷轴
	var calendar := TextureRect.new()
	calendar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# 使用完整卷轴，按原图内框坐标定位文字，保留两端流苏。
	calendar.texture = _build_art("calendar", Rect2(0, 0, 3686, 1024))
	calendar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	calendar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(calendar)
	calendar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	calendar.offset_left = -470
	calendar.offset_right = -2
	calendar.offset_top = -10
	calendar.offset_bottom = 120
	court_font.base_font = font_serif
	court_font.variation_embolden = 0.85
	var calendar_font := FontVariation.new()
	calendar_font.base_font = font_serif
	calendar_font.variation_embolden = 0.15
	era_title_lbl = _calendar_field(calendar, 209, 619, calendar_font)
	calendar_year_lbl = _calendar_field(calendar, 657, 1391, calendar_font)
	calendar_season_lbl = _calendar_field(calendar, 1429, 1839, calendar_font)

	var upright := _build_art("time_17", Rect2(0, 0, 3456, 1152)) as AtlasTexture
	for i in 3:
		var stamp := AtlasTexture.new()
		stamp.atlas = upright.atlas
		stamp.region = Rect2(248 + i * 1152, 97, 656, 976)
		stamp.filter_clip = true
		speed_upright.append(stamp)
	speed_seal = _art_button(speed_upright[1], Vector2(76, 113))
	root.add_child(speed_seal)
	speed_seal.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	speed_seal.offset_left = -108
	speed_seal.offset_right = -32
	speed_seal.offset_top = 106
	speed_seal.offset_bottom = 219
	speed_seal.pressed.connect(_cycle_speed)
	fast_forward = _art_button(_build_art("time_27", Rect2(180, 256, 1700, 1520)), Vector2(120, 107))
	root.add_child(fast_forward)
	fast_forward.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fast_forward.offset_left = -236
	fast_forward.offset_right = -116
	fast_forward.offset_top = 109
	fast_forward.offset_bottom = 216
	fast_forward.pressed.connect(_toggle_fast_forward)
	fast_mark = TextureRect.new()
	fast_mark.texture = _build_art("time_28", Rect2(144, 490, 1680, 1100))
	fast_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fast_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fast_mark.position = Vector2(6, 21)
	fast_mark.size = Vector2(94, 62)
	fast_forward.add_child(fast_mark)
	_sync_speed_button()

	era_forward = _art_button(_build_art("time_9", Rect2(222, 232, 1604, 1604)), Vector2(72, 72))
	root.add_child(era_forward)
	era_forward.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	era_forward.offset_left = -550
	era_forward.offset_right = -478
	era_forward.offset_top = 19
	era_forward.offset_bottom = 91
	era_forward.pressed.connect(_ask_next_era)




	# ④ 右侧可折叠抽屉（仓市 / 财政 / 排产 / 民单 / 匠人 / 时代 六页签，默认收起）
	drawer_slide = Control.new()
	root.add_child(drawer_slide)
	drawer_slide.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	drawer_slide.offset_left = -DRAWER_WIDTH
	drawer_slide.offset_right = 0
	drawer_slide.offset_top = 228
	drawer_slide.offset_bottom = 272
	drawer_slide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var drawer_wrap := VBoxContainer.new()
	drawer_wrap.position = Vector2(46, 0)
	drawer_wrap.size = Vector2(DRAWER_WRAP_WIDTH, 0)
	drawer_wrap.add_theme_constant_override("separation", 8)
	drawer_slide.add_child(drawer_wrap)

	var drawer_bar := PanelContainer.new()
	drawer_bar.add_theme_stylebox_override("panel", _style_box(COL_PAPER, COL_BORDER, 1, 7, 8, 6, true))
	drawer_wrap.add_child(drawer_bar)

	var d_tabs := HBoxContainer.new()
	d_tabs.add_theme_constant_override("separation", 6)
	drawer_bar.add_child(d_tabs)

	for pair in [["warehouse", "仓市"], ["finance", "财政"], ["queue", "排产"], ["civilian", "民单"], ["workers", "匠人"], ["goals", "时代"]]:
		var tid := String(pair[0])
		var tb := Button.new()
		tb.text = String(pair[1])
		tb.focus_mode = Control.FOCUS_NONE
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size.y = 42
		tb.add_theme_font_size_override("font_size", DRAWER_TAB_FONT_SIZE)
		tb.add_theme_stylebox_override("normal", _style_box(COL_PAPER_DEEP, COL_BORDER, 1, 5, 6, 6))
		tb.add_theme_stylebox_override("hover", _style_box(COL_TEAL_LIGHT, COL_TEAL, 1, 5, 6, 6))
		tb.add_theme_stylebox_override("pressed", _style_box(COL_TEAL, COL_TEAL, 1, 5, 6, 6))
		tb.pressed.connect(func() -> void:
			active_drawer_tab = tid
			drawer_open = true
			_refresh_drawer_tabs()
		)
		d_tabs.add_child(tb)
		drawer_tab_btns[tid] = tb

	drawer_toggle_btn = Button.new()
	drawer_toggle_btn.size = Vector2(40, 46)
	drawer_toggle_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	drawer_toggle_btn.draw.connect(_draw_drawer_arrow)
	drawer_toggle_btn.add_theme_stylebox_override("normal", _style_box(COL_PAPER, COL_BORDER, 1, 7, 0, 0, true))
	drawer_toggle_btn.focus_mode = Control.FOCUS_NONE
	drawer_toggle_btn.add_theme_font_size_override("font_size", DRAWER_TAB_FONT_SIZE)
	drawer_toggle_btn.add_theme_stylebox_override("normal", _style_box(COL_PAPER_DEEP, COL_BORDER, 1, 5, 6, 6))
	drawer_toggle_btn.add_theme_stylebox_override("hover", _style_box(COL_TEAL_LIGHT, COL_TEAL, 1, 5, 6, 6))
	drawer_toggle_btn.pressed.connect(func() -> void:
		drawer_open = not drawer_open
		_refresh_drawer_tabs()
	)
	drawer_slide.add_child(drawer_toggle_btn)

	drawer_body_panel = PanelContainer.new()
	drawer_body_panel.add_theme_stylebox_override("panel", _style_box(COL_PAPER, COL_BORDER, 1, 8, 16, 14, true))
	drawer_wrap.add_child(drawer_body_panel)

	drawer_scroll = ScrollContainer.new()
	drawer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	drawer_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drawer_body_panel.add_child(drawer_scroll)

	drawer_stack = VBoxContainer.new()
	drawer_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drawer_stack.minimum_size_changed.connect(_fit_drawer_scroll)
	drawer_scroll.add_child(drawer_stack)

	# --- 抽屉页 1：仓市（粮食明细 + 五维可视化库房 + 应急采买） ---
	tab_warehouse = VBoxContainer.new()
	tab_warehouse.add_theme_constant_override("separation", 10)
	drawer_stack.add_child(tab_warehouse)

	grain_detail_lbl = Label.new()
	grain_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grain_detail_lbl.add_theme_font_size_override("font_size", DRAWER_BODY_FONT_SIZE)
	grain_detail_lbl.add_theme_constant_override("line_spacing", 3)
	grain_detail_lbl.add_theme_color_override("font_color", COL_INK_MUTED)
	tab_warehouse.add_child(grain_detail_lbl)

	var inv_head := HBoxContainer.new()
	inv_head.add_theme_constant_override("separation", 8)
	tab_warehouse.add_child(inv_head)

	var inv_title := Label.new()
	inv_title.text = "细分库房"
	inv_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_title.add_theme_font_override("font", font_serif)
	inv_title.add_theme_font_size_override("font_size", DRAWER_TITLE_FONT_SIZE)
	inv_head.add_child(inv_title)

	var full_wh_btn := Button.new()
	full_wh_btn.text = "库房全览 [I]"
	full_wh_btn.focus_mode = Control.FOCUS_NONE
	full_wh_btn.custom_minimum_size.y = 34
	full_wh_btn.add_theme_font_size_override("font_size", 16)
	full_wh_btn.add_theme_color_override("font_color", COL_IVORY)
	full_wh_btn.add_theme_stylebox_override("normal", _style_box(COL_TEAL, Color("163933"), 1, 4, 10, 4))
	full_wh_btn.add_theme_stylebox_override("hover", _style_box(COL_TEAL_LIGHT, Color("163933"), 1, 4, 10, 4))
	full_wh_btn.pressed.connect(func() -> void: _open_warehouse_modal("all"))
	inv_head.add_child(full_wh_btn)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 6)
	tab_warehouse.add_child(sub_row)
	for sp in [["raw", "原料"], ["fabrics", "布匹"], ["ornaments", "补饰"]]:
		var sid := String(sp[0])
		var sb := Button.new()
		sb.text = String(sp[1])
		sb.focus_mode = Control.FOCUS_NONE
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size.y = 38
		sb.add_theme_font_size_override("font_size", DRAWER_BUTTON_FONT_SIZE)
		sb.pressed.connect(func() -> void:
			warehouse_subtab = sid
			_refresh_all_ui()
		)
		sub_row.add_child(sb)
		inv_subtab_btns[sid] = sb

	inv_grid = GridContainer.new()
	inv_grid.columns = 2
	inv_grid.add_theme_constant_override("h_separation", 8)
	inv_grid.add_theme_constant_override("v_separation", 7)
	tab_warehouse.add_child(inv_grid)

	inv_visual_box = VBoxContainer.new()
	inv_visual_box.add_theme_constant_override("separation", 7)
	tab_warehouse.add_child(inv_visual_box)

	var mkt_title := Label.new()
	mkt_title.text = "市集应急采买"
	mkt_title.add_theme_font_override("font", font_serif)
	mkt_title.add_theme_font_size_override("font_size", DRAWER_TITLE_FONT_SIZE)
	tab_warehouse.add_child(mkt_title)

	var m_grid := GridContainer.new()
	m_grid.columns = 2
	m_grid.add_theme_constant_override("h_separation", 8)
	m_grid.add_theme_constant_override("v_separation", 7)
	tab_warehouse.add_child(m_grid)

	market_grain_btn = Button.new()
	market_grain_btn.focus_mode = Control.FOCUS_NONE
	market_grain_btn.custom_minimum_size.y = 38
	market_grain_btn.add_theme_font_size_override("font_size", DRAWER_BUTTON_FONT_SIZE)
	market_grain_btn.pressed.connect(_market_buy.bind("grain",2))
	m_grid.add_child(market_grain_btn)
	for res_key in ["cotton","plant_dye","silkworm","gold_thread","raw_silk","ramie"]:
		var mb := Button.new()
		mb.focus_mode = Control.FOCUS_NONE
		mb.custom_minimum_size.y = 38
		mb.add_theme_font_size_override("font_size", DRAWER_BUTTON_FONT_SIZE)
		mb.pressed.connect(_market_buy.bind(res_key, 1 if res_key == "gold_thread" else 2))
		m_grid.add_child(mb)
		market_buttons[res_key] = mb

	# --- 侧栏页：民单（时令风尚 + 考成赏罚 + 限时多阶层批次） ---
	tab_civilian = VBoxContainer.new()
	tab_civilian.add_theme_constant_override("separation", 10)
	drawer_stack.add_child(tab_civilian)

	var civ_tip := Label.new()
	civ_tip.text = "定样排产即接单，也可点击城内市集摊位接单。"
	civ_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	civ_tip.add_theme_font_size_override("font_size", DRAWER_BODY_FONT_SIZE)
	civ_tip.add_theme_constant_override("line_spacing", 3)
	civ_tip.add_theme_color_override("font_color", COL_INK_MUTED)
	tab_civilian.add_child(civ_tip)

	civilian_box = VBoxContainer.new()
	civilian_box.add_theme_constant_override("separation", 8)
	tab_civilian.add_child(civilian_box)

	# --- 侧栏页 6：时代（目标 / 能力 / 历史事件） ---
	tab_goals = VBoxContainer.new()
	tab_goals.add_theme_constant_override("separation", 10)
	drawer_stack.add_child(tab_goals)

	var g_title := Label.new()
	g_title.text = "本幕时代目标（每成 1 项可免费点亮能力）"
	g_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g_title.add_theme_font_size_override("font_size", DRAWER_BODY_FONT_SIZE)
	g_title.add_theme_constant_override("line_spacing", 3)
	g_title.add_theme_color_override("font_color", COL_INK_MUTED)
	tab_goals.add_child(g_title)

	goal_lbl = Label.new()
	goal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_lbl.add_theme_font_size_override("font_size", 18)
	goal_lbl.add_theme_constant_override("line_spacing", 4)
	tab_goals.add_child(goal_lbl)

	ability_box = HBoxContainer.new()
	ability_box.add_theme_constant_override("separation", 8)
	tab_goals.add_child(ability_box)

	build_paper = _build_art("txtui", Rect2(166, 291, 2164, 1080))
	build_launcher = _art_button(_build_art("build", Rect2(214, 153, 3018, 848)), Vector2(178, 50))
	build_launcher.position = Vector2(14, 116)
	root.add_child(build_launcher)
	var caption := Label.new()
	caption.text = "建造"
	caption.position = Vector2(48, 0)
	caption.size = Vector2(118, 50)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font", font_serif)
	caption.add_theme_font_size_override("font_size", HUD_ACTION_FONT_SIZE)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_launcher.add_child(caption)
	build_launcher.pressed.connect(_set_build_open.bind(true))

	day_night_btn = _art_button(DAY_NIGHT_DAY_TEX, Vector2(56, 56))
	day_night_btn.position = Vector2(14, 240)
	day_night_btn.accessibility_name = "昼夜切换"
	day_night_btn.pressed.connect(_toggle_day_night)
	root.add_child(day_night_btn)
	_sync_day_night_btn()

	build_window = PanelContainer.new()
	build_window.hide()
	root.add_child(build_window)
	build_window.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	build_window.offset_left = 12
	build_window.offset_right = 412
	build_window.offset_top = 82
	build_window.offset_bottom = -14
	build_window.add_theme_stylebox_override("panel", _build_paper_style(16))
	var dock_outer := VBoxContainer.new()
	dock_outer.add_theme_constant_override("separation", 7)
	build_window.add_child(dock_outer)
	var head := HBoxContainer.new()
	dock_outer.add_child(head)
	var heading := Label.new()
	heading.text = "建造"
	heading.add_theme_font_override("font", font_serif)
	heading.add_theme_font_size_override("font_size", 21)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(heading)
	var close := _art_button(_build_art("close", Rect2(246, 246, 1556, 1556)), Vector2(34, 34))
	close.tooltip_text = "关闭并退出建造"
	close.pressed.connect(_set_build_open.bind(false))
	head.add_child(close)
	var cat_row := GridContainer.new()
	cat_row.columns = 3
	dock_outer.add_child(cat_row)

	for pair in [["livelihood", "民生粮匠"], ["weaving", "成布工艺"], ["crafts", "装饰工艺"], ["landmark", "坊市景观"], ["housing", "居民住房"], ["networks", "道路河流"]]:
		var cid := String(pair[0])
		var cb := Button.new()
		cb.text = String(pair[1])
		cb.focus_mode = Control.FOCUS_NONE
		cb.custom_minimum_size = Vector2(78, 28)
		cb.add_theme_font_size_override("font_size", 15)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.pressed.connect(func() -> void:
			demolish_mode = false
			active_build_cat = cid
			build_scroll.scroll_vertical = 0
			_select_first_available_building()
			_rebuild_dock_cards()
			_refresh_all_ui()
		)
		cat_row.add_child(cb)
		cat_btns[cid] = cb

	demolish_tab_btn = Button.new()
	demolish_tab_btn.text = "× 拆除"
	demolish_tab_btn.focus_mode = Control.FOCUS_NONE
	demolish_tab_btn.custom_minimum_size = Vector2(70, 28)
	demolish_tab_btn.pressed.connect(func() -> void:
		demolish_mode = not demolish_mode
		_rebuild_dock_cards()
		_refresh_all_ui()
	)
	head.add_child(demolish_tab_btn)
	head.move_child(demolish_tab_btn, close.get_index())

	dock_desc_lbl = Label.new()
	dock_desc_lbl.add_theme_font_size_override("font_size", 16)
	dock_desc_lbl.add_theme_color_override("font_color", COL_INK_MUTED)
	dock_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dock_outer.add_child(dock_desc_lbl)
	build_scroll = ScrollContainer.new()
	build_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	build_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock_outer.add_child(build_scroll)
	dock_cards_row = VBoxContainer.new()
	dock_cards_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock_cards_row.add_theme_constant_override("separation", 6)
	build_scroll.add_child(dock_cards_row)

	# 顶部操作区下方。预警与临时提示自动纵向排布，长文案可向下扩展。
	notice_stack = VBoxContainer.new()
	root.add_child(notice_stack)
	notice_stack.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notice_stack.offset_left = -310
	notice_stack.offset_right = 310
	notice_stack.offset_top = 184
	notice_stack.offset_bottom = 184
	notice_stack.add_theme_constant_override("separation", 14)
	notice_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE

	toast_panel = PanelContainer.new()
	toast_panel.custom_minimum_size.y = 56
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.visible = false
	toast_panel.add_theme_stylebox_override("panel", _style_box(Color("fbf5e7f5"), COL_GOLD, 2, 8, 14, 12, true))
	notice_stack.add_child(toast_panel)
	toast_lbl = Label.new()
	toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_lbl.add_theme_font_size_override("font_size", 14)
	toast_panel.add_child(toast_lbl)

	# --- 左上微操作指引 ---
	var hint_panel := PanelContainer.new()
	build_hint = hint_panel
	hint_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint_panel.offset_left = 14
	hint_panel.offset_right = 14
	hint_panel.offset_top = -14
	hint_panel.offset_bottom = -14
	hint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_theme_stylebox_override("panel", _style_box(Color("f7f1e3cc"), Color("c7b796"), 1, 6, 16, 11))
	root.add_child(hint_panel)
	var hint_lbl := Label.new()
	hint_lbl.text = "\n".join([
		"镜头　WASD 或方向键移动，滚轮缩放，Q / E 旋转视角",
		"视角　按住 Shift 和鼠标中键拖动环视，V 切换正北俯视",
		"建造　点击「建造」选择建筑，按 R 转向，左键放置",
		"拆除　建造时右键点击目标拆除，按 Esc 退出建造",
		"交互　点击建筑查看详情，点击人物改名，按 I 查看库房全览",
		"订单　点击市集摊位或绸缎市集接民单，点击「敕令」查看朝廷要求",
		"时间　空格暂停或继续，印章切换暂停、1 倍和 5 倍，纸笔开关 50 倍速",
		"快捷　M 循环五类地图模式，F8 静音/开启昼夜音景",
	])
	hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_lbl.add_theme_font_size_override("font_size", 17)
	hint_lbl.add_theme_constant_override("line_spacing", 4)
	hint_lbl.add_theme_color_override("font_color", COL_INK_MUTED)
	hint_panel.add_child(hint_lbl)
	# 箭头跟随提示框右边缘，收起时仍留在屏幕内。
	var hint_edge := Control.new()
	hint_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_child(hint_edge)
	var hint_toggle := Button.new()
	hint_edge.add_child(hint_toggle)
	hint_toggle.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	hint_toggle.offset_left = 22
	hint_toggle.offset_right = 58
	hint_toggle.offset_top = -20
	hint_toggle.offset_bottom = 20
	hint_toggle.focus_mode = Control.FOCUS_NONE
	hint_toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hint_toggle.tooltip_text = "收起操作提示"
	hint_toggle.add_theme_stylebox_override("normal", _style_box(COL_PAPER, COL_BORDER, 1, 7, 0, 0, true))
	hint_toggle.draw.connect(func() -> void:
		var center := hint_toggle.size * 0.5
		var dx := -6.0 if hint_expanded else 6.0
		hint_toggle.draw_colored_polygon(PackedVector2Array([
			center + Vector2(-dx, -9), center + Vector2(dx, 0), center + Vector2(-dx, 9)
		]), COL_IVORY if hint_toggle.is_pressed() else COL_TEAL)
	)
	hint_toggle.pressed.connect(func() -> void:
		hint_expanded = not hint_expanded
		hint_toggle.tooltip_text = "收起操作提示" if hint_expanded else "展开操作提示"
		hint_toggle.queue_redraw()
		if hint_motion != null and hint_motion.is_valid():
			hint_motion.kill()
		hint_motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		hint_motion.tween_property(hint_panel, "position:x", 14.0 if hint_expanded else -hint_panel.size.x, 0.22)
	)

	inspector.setup(self, root)
	_make_court_ui(root)
	_make_market_ui(root)
	_make_era_prompt(root)
	_build_inventory_modal(root)

	# 右下角地图模式，图例展开时向上增长，按钮保持原位。
	map_toolbar = VBoxContainer.new()
	root.add_child(map_toolbar)
	map_toolbar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	map_toolbar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	map_toolbar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	map_toolbar.position -= Vector2(18, 16)
	map_toolbar.alignment = BoxContainer.ALIGNMENT_END
	map_toolbar.add_theme_constant_override("separation", 6)
	map_toolbar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# --- 尚衣绘坊织造台、可视化库房总账阁与事件弹窗层 ---
	desk_modal = DESK_SCRIPT.new()
	desk_modal.locate_material.connect(_locate_material)
	desk_modal.archive_requested.connect(bureau.open_desk_form)
	desk_modal.submitted.connect(_on_desk_submitted)
	desk_modal.rejected_ritual.connect(_on_desk_rejected)
	ui_layer.add_child(desk_modal)

	warehouse_modal = WAREHOUSE_SCRIPT.new()
	ui_layer.add_child(warehouse_modal)

	modal_host = Control.new()
	modal_host.theme = theme
	modal_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_host.visible = false
	modal_host.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_layer.add_child(modal_host)
	ui_layer.add_child(economy_panel)
	economy_panel.setup(self)

	add_child(bureau)
	bureau.setup(self, drawer_stack, map_toolbar)
	ui_layer.add_child(debug_console)
	debug_console.setup(self)
	pause_menu = PauseMenuScript.new()
	ui_layer.add_child(pause_menu)
	pause_menu.setup(self)
	pause_menu.resume_requested.connect(_close_pause_menu)
	pause_menu.quit_requested.connect(_quit_from_pause)

	_refresh_drawer_tabs()


func _build_inventory_modal(parent: Control) -> void:
	inventory_modal = Control.new()
	inventory_modal.name = "InventoryModal"
	inventory_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	inventory_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	inventory_modal.hide()
	parent.add_child(inventory_modal)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.11, 0.13, 0.12, 0.42)
	inventory_modal.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	inventory_modal.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 460
	panel.add_theme_stylebox_override("panel", _style_box(COL_PAPER, COL_BORDER, 2, 10, 20, 16, true))
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)

	var header := HBoxContainer.new()
	content.add_child(header)
	var title := Label.new()
	title.text = "仓库 · 库存物资"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", font_serif)
	title.add_theme_font_size_override("font_size", 21)
	header.add_child(title)
	var close := Button.new()
	close.name = "CloseInventory"
	close.text = "×"
	close.tooltip_text = "关闭"
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(34, 34)
	close.add_theme_font_size_override("font_size", 21)
	close.add_theme_color_override("font_color", COL_IVORY)
	close.add_theme_stylebox_override("normal", _style_box(COL_CINNABAR, COL_CINNABAR, 1, 5, 1, 1))
	close.add_theme_stylebox_override("hover", _style_box(COL_CINNABAR.lightened(0.16), COL_CINNABAR, 1, 5, 1, 1))
	close.add_theme_stylebox_override("pressed", _style_box(COL_CINNABAR.darkened(0.15), COL_CINNABAR, 1, 5, 1, 1))
	close.pressed.connect(inventory_modal.hide)
	header.add_child(close)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	content.add_child(grid)
	for key: String in INVENTORY_PHASES:
		var pill := PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pill.add_theme_stylebox_override("panel", _style_box(COL_PAPER_DEEP, COL_BORDER, 1, 5, 8, 6))
		grid.add_child(pill)
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 15)
		pill.add_child(label)
		inventory_labels[key] = label

	var open_detail_btn := Button.new()
	open_detail_btn.text = "打开五维细分布匹与成衣总账阁 [I]"
	open_detail_btn.focus_mode = Control.FOCUS_NONE
	open_detail_btn.pressed.connect(func() -> void:
		inventory_modal.hide()
		_open_warehouse_modal("all")
	)
	content.add_child(open_detail_btn)


func _open_inventory() -> void:
	_refresh_inventory()
	inventory_modal.show()


func _refresh_inventory() -> void:
	for key: String in inventory_labels:
		var label: Label = inventory_labels[key]
		label.get_parent_control().visible = current_phase >= int(INVENTORY_PHASES[key])
		label.text = "%s %d" % [String(RES_NAMES[key]), int(inv.get(key, 0))]


func _draw_drawer_arrow() -> void:
	var center := drawer_toggle_btn.size * 0.5
	var dx := 7.0 if drawer_open else -7.0
	drawer_toggle_btn.draw_colored_polygon(PackedVector2Array([
		center + Vector2(-dx, -11), center + Vector2(dx, 0), center + Vector2(-dx, 11)
	]), COL_IVORY if drawer_toggle_btn.is_pressed() else COL_TEAL)


func _refresh_drawer_tabs() -> void:
	drawer_toggle_btn.tooltip_text = "收起侧栏" if drawer_open else "展开侧栏"
	if drawer_target_open != drawer_open:
		drawer_target_open = drawer_open
		drawer_toggle_btn.queue_redraw()
		if drawer_motion != null and drawer_motion.is_valid():
			drawer_motion.kill()
		drawer_motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		drawer_motion.tween_property(drawer_slide, "offset_left", -DRAWER_WIDTH if drawer_open else -42.0, 0.22)
	tab_warehouse.visible = active_drawer_tab == "warehouse"
	tab_civilian.visible = active_drawer_tab == "civilian"
	tab_goals.visible = active_drawer_tab == "goals"
	for tid in drawer_tab_btns:
		var tb: Button = drawer_tab_btns[tid]
		var on := drawer_open and active_drawer_tab == String(tid)
		tb.add_theme_stylebox_override("normal", _style_box(COL_TEAL if on else COL_PAPER_DEEP, COL_TEAL if on else COL_BORDER, 1, 5, 6, 6))
		tb.add_theme_color_override("font_color", COL_IVORY if on else COL_INK)
	if bureau != null:
		bureau.refresh_tabs()
	_fit_drawer_scroll()


func _fit_drawer_scroll() -> void:
	if drawer_scroll == null or drawer_stack == null or drawer_slide == null or hud_root == null:
		return
	var max_body := maxf(220.0, hud_root.size.y - drawer_slide.offset_top - 112.0)
	var target := minf(drawer_stack.get_combined_minimum_size().y, max_body)
	if not is_equal_approx(drawer_scroll.custom_minimum_size.y, target):
		drawer_scroll.custom_minimum_size.y = target


func _set_free_build(enabled: bool) -> void:
	free_build = enabled
	free_build_btn.set_pressed_no_signal(enabled)
	free_build_btn.text = "自由建造 · 开" if enabled else "自由建造 · 关"
	if not enabled and not _building_unlocked(building_specs_by_id[selected_build_id]):
		_select_first_available_building()
	_rebuild_dock_cards()
	_refresh_all_ui()
	_refresh_hover(true)


func _apply_resource_lock() -> void:
	if not lock_resources:
		return
	silver = 999.0
	grain = 999.0
	grain_status = "abundant"
	consecutive_famine_seasons = 0
	for key in inv:
		inv[key] = 999


func _set_lock_resources(enabled: bool) -> void:
	lock_resources = enabled
	lock_resources_btn.set_pressed_no_signal(enabled)
	lock_resources_btn.text = "资源锁999 · 开" if enabled else "资源锁999 · 关"
	if enabled:
		_apply_resource_lock()
	_refresh_all_ui()
	if inventory_modal and inventory_modal.visible:
		_refresh_inventory()


func _select_first_available_building() -> void:
	for b in BUILDINGS:
		if String(b["cat"]) == active_build_cat and _building_unlocked(b):
			selected_build_id = String(b["id"])
			build_turn = 0
			return


func _calendar_field(frame: Control, left_edge: int, right_edge: int, face: Font) -> Label:
	var field := Label.new()
	frame.add_child(field)
	# 以 2048 × 569 参考图的三个框为锚点，随卷轴等比定位。
	field.anchor_left = left_edge / 2048.0
	field.anchor_right = right_edge / 2048.0
	field.anchor_top = 165.0 / 569.0
	field.anchor_bottom = 406.0 / 569.0
	field.offset_left = 0
	field.offset_right = 0
	field.offset_top = 0
	field.offset_bottom = 0
	field.grow_horizontal = Control.GROW_DIRECTION_BOTH
	field.grow_vertical = Control.GROW_DIRECTION_BOTH
	field.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	field.add_theme_font_override("font", face)
	field.add_theme_font_size_override("font_size", 26)
	field.add_theme_color_override("font_color", COL_INK)
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return field


func _supply_fast_forward() -> void:
	silver = maxf(silver, 9999.0)
	grain = maxf(grain, 9999.0)
	court_exam = 100.0
	grain_status = "abundant"
	consecutive_famine_seasons = 0
	artisans = maxi(artisans, artisan_capacity)
	for key in inv:
		inv[key] = maxi(999, int(inv[key]))


func _pause_for_collected_order() -> void:
	if collected_order_notified or paused or time_speed != 50.0 or prologue or interlude_date > 0.0:
		return
	if court_done or court_failed or compendium.entries.is_empty():
		return
	var entry: Dictionary = compendium.find_entry_for_form(String(court_order.get("req_form", "")))
	if entry.is_empty():
		return
	collected_order_notified = true
	paused = true
	_toast("敕令衣样已入图鉴，已暂停。按空格继续 50 倍速。", COL_TEAL)
	_sync_speed_button()


func _toggle_fast_forward() -> void:
	if game_over or _modal_blocking():
		return
	if time_speed == 50.0 and not paused:
		time_speed = previous_speed
	else:
		if prologue:
			prologue.finish()
		if time_speed != 50.0:
			previous_speed = time_speed
		time_speed = 50.0
		_supply_fast_forward()
	paused = false
	_pause_for_collected_order()
	_recalc_building_staffing()
	_refresh_all_ui()


func _cycle_speed() -> void:
	_select_speed(1 if paused else (2 if time_speed == 1.0 else 0))


func _select_speed(state: int) -> void:
	if game_over or _modal_blocking():
		return
	var was_fast := time_speed == 50.0
	paused = state == 0
	if not paused:
		time_speed = 5.0 if state == 2 else 1.0
		if was_fast:
			_recalc_building_staffing()
	_sync_speed_button()


func _sync_speed_button() -> void:
	var state := 0 if paused else (3 if time_speed == 50.0 else (2 if time_speed == 5.0 else 1))
	if state == shown_speed:
		return
	shown_speed = state
	fast_mark.visible = state == 3
	fast_forward.tooltip_text = "恢复 %d 倍速" % int(previous_speed) if state == 3 else "开启 50 倍速 · 跳过序章、资源充裕、免逾期"
	speed_seal.texture_normal = speed_upright[0 if state == 3 else state]
	speed_seal.tooltip_text = ["已暂停 · 点击恢复 1 倍", "1 倍速 · 点击切换至 5 倍", "5 倍速 · 点击暂停", "50 倍速 · 点击暂停"][state]


func _build_art(filename: String, region: Rect2) -> Texture2D:
	var folder := "resources" if filename == "calendar" or filename.begins_with("time_") else "build"
	var path := "res://assets/songting/ui/%s/%s.png" % [folder, filename]
	var source: Texture2D
	if ResourceLoader.exists(path):
		source = ResourceLoader.load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var raw := Image.load_from_file(path)
		if raw != null:
			raw.generate_mipmaps()
			source = ImageTexture.create_from_image(raw)
	if filename in ["txtui", "event_scroll"] and source != null:
		var paper_image := source.get_image()
		if paper_image.is_compressed():
			paper_image.decompress()
		paper_image = paper_image.get_region(Rect2i(region))
		var paper_size := Vector2i(740, 466) if filename == "event_scroll" else Vector2i(432, 216)
		paper_image.resize(paper_size.x, paper_size.y, Image.INTERPOLATE_LANCZOS)
		paper_image.generate_mipmaps()
		return ImageTexture.create_from_image(paper_image)
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = region
	atlas.filter_clip = true
	return atlas


func _art_button(art: Texture2D, dimensions: Vector2) -> TextureButton:
	var button := TextureButton.new()
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.texture_normal = art
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.custom_minimum_size = dimensions
	button.size = dimensions
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.mouse_entered.connect(func() -> void: button.modulate = Color(1.06, 1.04, 0.94))
	button.mouse_exited.connect(func() -> void: button.modulate = Color.WHITE)
	return button


func _build_paper_style(inset: int) -> StyleBoxTexture:
	var paper := StyleBoxTexture.new()
	paper.texture = build_paper
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		paper.set_texture_margin(side, 32)
		paper.set_content_margin(side, inset)
	paper.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	paper.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return paper


func _event_scroll_style() -> StyleBoxTexture:
	if event_scroll_paper == null:
		event_scroll_paper = _build_art("event_scroll", Rect2(40, 230, 2110, 1330))
	var paper := StyleBoxTexture.new()
	paper.texture = event_scroll_paper
	# 保留两端卷轴与系绳，正文区域随事件内容拉伸。
	paper.set_texture_margin(SIDE_LEFT, 88)
	paper.set_texture_margin(SIDE_RIGHT, 50)
	paper.set_texture_margin(SIDE_TOP, 48)
	paper.set_texture_margin(SIDE_BOTTOM, 48)
	paper.set_content_margin(SIDE_LEFT, 106)
	paper.set_content_margin(SIDE_RIGHT, 66)
	paper.set_content_margin(SIDE_TOP, 58)
	paper.set_content_margin(SIDE_BOTTOM, 58)
	paper.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	paper.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return paper


func _show_left_launchers(enabled: bool) -> void:
	build_launcher.visible = enabled
	court_launcher.visible = enabled
	build_hint.visible = enabled and prologue == null and bool(Settings.get_value("show_hint_panel"))
	_sync_day_night_btn()


func _toggle_day_night() -> void:
	if street == null or street.scenery == null:
		return
	_set_night_mode(not street.scenery.is_night, false)


func _set_night_mode(enabled: bool, immediate := false) -> void:
	if street != null and street.scenery != null:
		street.scenery.set_night(enabled, self, immediate)
	_sync_day_night_btn()


func _sync_day_night_btn() -> void:
	if day_night_btn == null:
		return
	var dark := street != null and street.scenery != null and street.scenery.is_night
	day_night_btn.texture_normal = DAY_NIGHT_NIGHT_TEX if dark else DAY_NIGHT_DAY_TEX
	day_night_btn.tooltip_text = "切换昼夜 · 当前：黑夜（点击切换为白天）" if dark else "切换昼夜 · 当前：白天（点击切换为黑夜）"
	day_night_btn.visible = build_launcher.visible and prologue == null and (bureau == null or not bureau.archive.visible)


func _set_build_open(opened: bool) -> void:
	if opened:
		if bureau.layers.mode == 3:
			bureau.layers.select(0)
		inspector.close()
	if build_window.visible == opened:
		return
	if prologue != null:
		prologue.panel.visible = not opened
		if opened:
			lesson_build_id = selected_build_id
			lesson_build_cat = active_build_cat
			active_build_cat = building_specs_by_id[selected_build_id]["cat"]
		else:
			selected_build_id = lesson_build_id
			active_build_cat = lesson_build_cat
	demolish_tab_btn.disabled = prologue != null and opened
	build_window.visible = opened
	if opened and bool(Settings.get_value("build_scroll_anim")):
		build_window.modulate.a = 0.0
		var open_tween := create_tween()
		open_tween.tween_property(build_window, "modulate:a", 1.0, 0.22)
	else:
		build_window.modulate.a = 1.0
	_show_left_launchers(not opened)
	demolish_mode = false
	build_turn = 0
	if opened:
		_rebuild_dock_cards()
	else:
		hover_mesh.hide()
		hover_model_root.hide()
	_refresh_all_ui()
	_refresh_hover(true)
	_apply_ui_settings()


func _building_thumbnail(bid: String) -> Texture2D:
	if build_thumbnails.has(bid):
		return build_thumbnails[bid]
	var view := SubViewport.new()
	view.size = Vector2i(224, 192)
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	var stage := Node3D.new()
	view.add_child(stage)
	if NETWORKS.MODELS.has(bid):
		_instantiate_songting(NETWORKS.MODELS[bid][NETWORKS.STRAIGHT], stage)
	elif bid == "bridge":
		_instantiate_songting(NETWORKS.BRIDGE_MODELS["plain_canal"], stage)
	else:
		_add_building_model(bid, stage)
	var lens := Camera3D.new()
	lens.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(lens)
	lens.position = Vector3(1, 0.92, 1.35).normalized() * 60.0
	lens.look_at(Vector3.ZERO)
	var bounds := AABB()
	var first := true
	for part: MeshInstance3D in stage.find_children("*", "MeshInstance3D", true, false):
		var box := (lens.global_transform.affine_inverse() * part.global_transform) * part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	lens.size = maxf(0.5, maxf(bounds.size.y, bounds.size.x * 192.0 / 224.0) * 1.05)
	var center := bounds.get_center()
	lens.translate_object_local(Vector3(center.x, center.y, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -32, 0)
	sun.light_energy = 1.15
	view.add_child(sun)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff7e9")
	env.ambient_light_energy = 0.8
	lens.environment = env
	var thumb := view.get_texture()
	build_thumbnails[bid] = thumb
	# 保留首次渲染的纹理，释放预览模型。
	RenderingServer.frame_post_draw.connect(stage.queue_free, CONNECT_ONE_SHOT)
	return thumb


func _fill_build_card(btn: Button, bid: String, title: String, cost: String, detail: String, selected: bool, affordable := true) -> void:
	var normal := _build_paper_style(0)
	normal.modulate_color = Color("c6e6d8") if selected else Color.WHITE
	var over := _build_paper_style(0)
	over.modulate_color = Color("ffe7b9")
	for state in ["normal", "disabled", "pressed"]:
		btn.add_theme_stylebox_override(state, normal)
	btn.add_theme_stylebox_override("hover", over)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	btn.set_meta("building_id", bid)
	var row := HBoxContainer.new()
	btn.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -12
	row.offset_top = 9
	row.offset_bottom = -9
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = Vector2(92, 78)
	art.texture = _building_thumbnail(bid)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(art)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	for item in [[title, 20, COL_INK], [cost, 16, COL_CINNABAR if (btn.disabled or not affordable) else COL_TEAL], [detail, 15, COL_INK_MUTED]]:
		var label := Label.new()
		label.text = item[0]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", item[1])
		label.add_theme_color_override("font_color", item[2])
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_child(label)
	if btn.disabled:
		art.modulate = Color(0.7, 0.7, 0.7, 0.8)
	row.minimum_size_changed.connect(func() -> void:
		btn.custom_minimum_size.y = maxf(96, row.get_combined_minimum_size().y + 18)
	)


func _rebuild_dock_cards() -> void:
	if dock_cards_row == null or not build_window.visible:
		return
	_clear_children(dock_cards_row)
	for b in BUILDINGS:
		if String(b["cat"]) != active_build_cat:
			continue
		var bid := String(b["id"])
		var locked := not _building_unlocked(b)
		var is_sel := (not demolish_mode) and selected_build_id == bid
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0, 96)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.disabled = locked
		btn.tooltip_text = String(b["desc"])

		var worker_txt := "%d匠" % int(b["workers"]) if int(b["workers"]) > 0 else "免匠"
		var line2 := "第%d阶解锁" % int(b["phase"]) if locked else "%d两 · %s" % [roundi(float(b["cost"])), worker_txt]
		if free_build:
			line2 = "免费建造"
			if bid == "jacquard_loom":
				btn.tooltip_text = "可直接放置在空地，也可升级已有织作坊。"
		var affordable := free_build or silver >= float(b["cost"])
		line2 += " · 即成" if bid in INSTANT_BUILDS else " · 一年"
		_fill_build_card(btn, bid, String(b["label"]), line2, String(b["short"]), is_sel, affordable)

		btn.pressed.connect(func() -> void:
			demolish_mode = false
			if selected_build_id != bid:
				build_turn = 0
			selected_build_id = bid
			_rebuild_dock_cards()
			_refresh_all_ui()
		)
		dock_cards_row.add_child(btn)


func _make_era_prompt(root: Control) -> void:
	era_prompt = ColorRect.new()
	era_prompt.color = Color(0.10, 0.075, 0.04, 0.38)
	era_prompt.set_anchors_preset(Control.PRESET_FULL_RECT)
	era_prompt.mouse_filter = Control.MOUSE_FILTER_STOP
	era_prompt.hide()
	root.add_child(era_prompt)
	var sheet := PanelContainer.new()
	era_prompt.add_child(sheet)
	sheet.set_anchors_preset(Control.PRESET_CENTER)
	sheet.offset_left = -250
	sheet.offset_right = 250
	sheet.offset_top = -126
	sheet.offset_bottom = 126
	sheet.add_theme_stylebox_override("panel", _style_box(COL_PAPER, COL_BORDER, 1, 8, 24, 24, true))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	sheet.add_child(column)
	era_question = Label.new()
	era_question.add_theme_font_override("font", font_serif)
	era_question.add_theme_font_size_override("font_size", HUD_ACTION_FONT_SIZE)
	era_question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	era_question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	era_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	era_question.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(era_question)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 104)
	column.add_child(actions)
	var yes := _art_button(_build_art("confirm", Rect2(246, 246, 1556, 1556)), Vector2(62, 62))
	var no := _art_button(_build_art("close", Rect2(246, 246, 1556, 1556)), Vector2(62, 62))
	yes.tooltip_text = "确认进入下一时代"
	no.tooltip_text = "留在当前时代"
	actions.add_child(yes)
	actions.add_child(no)
	yes.pressed.connect(_confirm_next_era)
	no.pressed.connect(era_prompt.hide)


func _ask_next_era() -> void:
	if game_over or _modal_blocking() or era_index + 1 >= ERAS.size():
		return
	era_question.text = "是否快进至%s？途中将停在历史抉择。\n本朝未完成的敕令排产将取消。" % ERAS[era_index + 1]["short"]
	if prologue != null:
		era_question.text += "\n同时将结束序章教学。"
	era_prompt.move_to_front()
	era_prompt.show()


func _confirm_next_era() -> void:
	if not era_prompt.visible or game_over or era_index + 1 >= ERAS.size():
		return
	era_prompt.hide()
	if build_window.visible:
		_set_build_open(false)
	if prologue != null:
		prologue.finish()
	_begin_interlude(true)


func _make_market_ui(root: Control) -> void:
	market_overlay = ColorRect.new()
	market_overlay.color = Color(0.10, 0.075, 0.04, 0.36)
	market_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	market_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	market_overlay.hide()
	root.add_child(market_overlay)
	var sheet := PanelContainer.new()
	market_overlay.add_child(sheet)
	sheet.set_anchors_preset(Control.PRESET_CENTER)
	sheet.offset_left = -286
	sheet.offset_right = 286
	sheet.offset_top = -248
	sheet.offset_bottom = 248
	sheet.add_theme_stylebox_override("panel", _build_paper_style(24))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	sheet.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var title := Label.new()
	title.text = "市集摊位 · 民单"
	title.add_theme_font_override("font", court_font)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", COL_CINNABAR)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := _art_button(_build_art("close", Rect2(246, 246, 1556, 1556)), Vector2(38, 38))
	close.pressed.connect(market_overlay.hide)
	header.add_child(close)
	var tip := Label.new()
	tip.text = "定样排产即接单，未接普通客帖到期免罚。"
	tip.add_theme_font_size_override("font_size", DRAWER_BODY_FONT_SIZE)
	tip.add_theme_color_override("font_color", COL_INK_MUTED)
	column.add_child(tip)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	market_civilian_box = VBoxContainer.new()
	market_civilian_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	market_civilian_box.add_theme_constant_override("separation", 8)
	scroll.add_child(market_civilian_box)


func _open_market_orders() -> void:
	if build_window.visible:
		_set_build_open(false)
	_refresh_civilian_buttons()
	market_overlay.move_to_front()
	market_overlay.show()


# Keep buttons alive between mouse down and mouse up while timers advance.
func _refresh_civilian_buttons() -> void:
	_sync_civilian_box(civilian_box)
	if market_civilian_box != null:
		_sync_civilian_box(market_civilian_box)


func _sync_civilian_box(box: VBoxContainer) -> void:
	if box.get_child_count() == 0:
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", _style_box(Color("efe5cc"), COL_GOLD, 1, 6, 10, 8))
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", DRAWER_BODY_FONT_SIZE)
		label.add_theme_constant_override("line_spacing", 3)
		label.add_theme_color_override("font_color", COL_INK)
		panel.add_child(label)
		box.add_child(panel)
	var trend := CivilianMarketEngine.get_trend(active_trend_id)
	var info := box.get_child(0).get_child(0) as Label
	info.text = "【风尚】%s\n%s\n【考成】%s" % [trend.name, trend.desc, _exam_buff_desc()]
	while box.get_child_count() > civilian_orders.size() + 1:
		var last := box.get_child(-1)
		box.remove_child(last)
		last.queue_free()
	for i in range(civilian_orders.size()):
		if box.get_child_count() == i + 1:
			var button := Button.new()
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.focus_mode = Control.FOCUS_NONE
			button.add_theme_font_size_override("font_size", 18)
			button.custom_minimum_size.y = 82
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			button.pressed.connect(_open_civilian_desk.bind(i))
			box.add_child(button)
		var cb := box.get_child(i + 1) as Button
		var ord := civilian_orders[i]
		var rem_sec := maxi(0, ceili(ord.remaining))
		var urgent := bool(ord.get("urgent", false))
		var job := _job_for(ord)
		var status := _job_status(job) if not job.is_empty() else CivilianMarketEngine.format_audience_summary(ord)
		var terms := "逾期罚%d两" % roundi(ord.get("penalty_silver", 10.0)) if not job.is_empty() or urgent else "待接"
		cb.text = "%s%s  [剩%ds]\n  %s · %s" % ["【急】" if urgent else "", ord.title, rem_sec, status, terms]
		var warning := urgent or (rem_sec <= 25 and not job.is_empty())
		if warning != cb.has_theme_stylebox_override("normal"):
			if warning:
				cb.add_theme_stylebox_override("normal", _style_box(Color("f7e4dd"), COL_CINNABAR, 1, 6, 10, 8))
				cb.add_theme_color_override("font_color", COL_CINNABAR)
			else:
				cb.remove_theme_stylebox_override("normal")
				cb.remove_theme_color_override("font_color")


func _hud_resource_totals() -> Vector4i:
	return Vector4i(roundi(silver), roundi(grain), _effective_artisans() if time_speed == 50.0 else artisans, roundi(court_exam))


func _make_court_ui(root: Control) -> void:
	court_launcher = Button.new()
	court_launcher.flat = true
	court_launcher.focus_mode = Control.FOCUS_NONE
	court_launcher.position = Vector2(202, 116)
	court_launcher.size = Vector2(156, 50)
	court_launcher.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	court_launcher.tooltip_text = "查看朝廷敕令"
	root.add_child(court_launcher)
	for state in ["normal", "hover", "pressed"]:
		court_launcher.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var strip := TextureRect.new()
	strip.texture = _build_art("edict_deadline", Rect2(447, 215, 2562, 722))
	strip.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	strip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	strip.position = Vector2(32, 4)
	strip.size = Vector2(124, 42)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	court_launcher.add_child(strip)
	var seal := TextureRect.new()
	seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	seal.texture = _build_art("edict", Rect2(78, 194, 1892, 1644))
	seal.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	seal.size = Vector2(62, 54)
	seal.position = Vector2(0, -2)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	court_launcher.add_child(seal)
	var countdown := HBoxContainer.new()
	countdown.position = Vector2(58, 0)
	countdown.size = Vector2(92, 50)
	countdown.alignment = BoxContainer.ALIGNMENT_CENTER
	countdown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	countdown.add_theme_constant_override("separation", 2)
	court_launcher.add_child(countdown)
	for part in ["余", "", "季"]:
		var piece := Label.new()
		piece.text = part
		piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
		piece.add_theme_font_override("font", font_serif)
		piece.add_theme_font_size_override("font_size", HUD_ACTION_FONT_SIZE)
		countdown.add_child(piece)
		court_dates.append(piece)

	court_overlay = ColorRect.new()
	court_overlay.color = Color(0.10, 0.075, 0.04, 0.36)
	court_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	court_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	court_overlay.hide()
	root.add_child(court_overlay)
	court_launcher.pressed.connect(func() -> void:
		court_overlay.move_to_front()
		court_overlay.show()
	)
	var sheet := Control.new()
	court_overlay.add_child(sheet)
	sheet.set_anchors_preset(Control.PRESET_CENTER)
	sheet.offset_left = -400
	sheet.offset_right = 400
	sheet.offset_top = -260
	sheet.offset_bottom = 260
	var scroll := TextureRect.new()
	scroll.texture = _build_art("court_scroll", Rect2(44, 70, 2470, 1396))
	scroll.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scroll.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	scroll.size = Vector2(800, 452)
	sheet.add_child(scroll)
	court_page = Control.new()
	court_page.size = scroll.size
	scroll.add_child(court_page)
	var cross := _art_button(_build_art("close", Rect2(246, 246, 1556, 1556)), Vector2(44, 44))
	cross.position = Vector2(737, 20)
	sheet.add_child(cross)
	cross.pressed.connect(court_overlay.hide)
	var actions := HBoxContainer.new()
	actions.position = Vector2(80, 466)
	actions.size = Vector2(640, 52)
	actions.add_theme_constant_override("separation", 176)
	sheet.add_child(actions)
	court_fabric_btn = Button.new()
	court_action_btn = Button.new()
	for btn: Button in [court_fabric_btn, court_action_btn]:
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size.y = 48
		btn.add_theme_font_size_override("font_size", 21)
		btn.add_theme_font_override("font", court_font)
		btn.add_theme_stylebox_override("normal", _build_paper_style(6))
		btn.add_theme_stylebox_override("disabled", _build_paper_style(6))
		btn.add_theme_color_override("font_color", COL_TEAL if btn == court_fabric_btn else COL_CINNABAR)
		actions.add_child(btn)
		btn.pressed.connect(court_overlay.hide)
	court_fabric_btn.pressed.connect(_open_court_fabric_desk)
	court_action_btn.pressed.connect(_open_court_desk)


func _court_numeral(value: int) -> String:
	var digits := "零一二三四五六七八九"
	if value < 0 or value >= 100:
		return str(value)
	if value < 10:
		return digits.substr(value, 1)
	var tens := floori(value / 10.0)
	return ("" if tens == 1 else digits.substr(tens, 1)) + "十" + ("" if value % 10 == 0 else digits.substr(value % 10, 1))


func _court_column(content: String, cx: int, top: int, pts: int, ink: Color) -> void:
	# 逐字居中，保持汉字直立，避免字体行距改变竖排位置。
	var pitch := mini(pts + 5, floori(284.0 / maxi(1, content.length())))
	for i in content.length():
		var glyph := Label.new()
		glyph.text = content.substr(i, 1)
		glyph.position = Vector2(cx - 20, top + pitch * i - 20)
		glyph.size = Vector2(40, 40)
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.add_theme_font_override("font", court_font)
		glyph.add_theme_font_size_override("font_size", pts)
		glyph.add_theme_color_override("font_color", ink)
		court_page.add_child(glyph)


func _write_court_scroll(deadline: String) -> void:
	var page_key := "%d/%s" % [era_index, deadline]
	if court_page_key == page_key:
		return
	court_page_key = page_key
	_clear_children(court_page)
	var stories := [
		["永乐朝会", "朝会将至", "礼部命松汀织造署", "备岁造丝绢", "赶制文官朝服"],
		["弘治赈济", "灾民亟待赈济", "武官校阅亦已定期", "朝廷命松汀织造署", "分头备办"],
		["万历大典", "内府征调御锦", "适逢朝廷大典", "命松汀织造署", "赶制一品朝服"]
	]
	var story: Array = stories[era_index]
	_court_column(story[0], 685, 110, 30, COL_CINNABAR)
	for i in range(1, 5):
		_court_column(story[i], 674 - i * 40, 106, 22, COL_INK)
	_court_column(deadline, 474, 212, 20, COL_CINNABAR)
	for x in [260, 445]:
		var rule := ColorRect.new()
		rule.position = Vector2(x, 88)
		rule.size = Vector2(1, 276)
		rule.color = Color("ac7a4280")
		court_page.add_child(rule)
	for i in 2:
		var order: Dictionary = court_fabric_order if i == 0 else court_order
		var x_pos := 225 + 185 * i
		var name_text := String(order.title).get_slice(" · ", 1)
		var qty := _court_numeral(int(order.batch_qty)) + ("匹" if i == 0 else "件")
		_court_column("布料" if i == 0 else "衣物", x_pos, 108, 24, COL_CINNABAR)
		_court_column("依官样图织造" if i == 0 else name_text, x_pos - 42, 106, 21, COL_INK)
		_court_column(qty, x_pos - 81, 106, 21, COL_INK)
		_court_column("呈交礼部核验" if i == 0 else ("品质不低于" + _court_numeral(int(order.quality_min))), x_pos - 120, 106, 20, COL_INK)


func _refresh_court_ui() -> void:
	var seasons := ceili(court_remaining / SEASON_SECONDS)
	var ended := court_done or court_failed
	court_dates[0].visible = not ended
	court_dates[2].visible = not ended
	court_dates[1].text = ("已交旨" if court_done else "已逾期") if ended else str(seasons)
	court_dates[1].add_theme_color_override("font_color", COL_CINNABAR if court_failed or (not ended and seasons < 4) else COL_INK)
	_write_court_scroll(court_dates[1].text if ended else "余" + _court_numeral(seasons) + "季")
	court_fabric_btn.text = "布料已交" if court_fabric_done else "布料敕令"
	court_fabric_btn.disabled = court_fabric_done
	court_fabric_btn.tooltip_text = String(court_fabric_order.get("desc", ""))
	court_action_btn.text = ("衣物已交" if court_done else "已逾期") if ended else "衣物敕令"
	court_action_btn.disabled = ended
	court_action_btn.tooltip_text = String(court_order.get("desc", ""))

	for pair in [[court_fabric_order, court_fabric_btn], [court_order, court_action_btn]]:
		var job := _job_for(pair[0])
		if not job.is_empty():
			var stage: Dictionary = job.stages[0]
			var status := _job_status(job)
			var label := "布料敕令" if job.result.is_fabric_order else "衣物敕令"
			pair[1].text = label + (" · 停工" if status.begins_with("停工") else (" · 排队" if status.ends_with("排队中") else " %d/%d" % [floori(job.elapsed / stage.seconds), stage.qty]))
			pair[1].tooltip_text = status + " · 点击查看排产单"


func _refresh_calendar() -> void:
	var year := _current_year()
	var reign := String(ERAS[era_index].short)
	var season := (season_count - 1) % 4
	if interlude_date > 0.0:
		season = floori((interlude_date - year) * 4.0)
		for period in INTERLUDE_REIGNS:
			if year >= period[0]:
				reign = period[1]
				break
	era_title_lbl.text = reign
	calendar_year_lbl.text = "%d年" % year
	calendar_season_lbl.text = ["春", "夏", "秋", "冬"][season]


func _refresh_all_ui() -> void:
	if time_speed == 50.0 and not game_over:
		_supply_fast_forward()
	if lock_resources and not game_over:
		_apply_resource_lock()
	_sync_day_night_btn()
	inspector.refresh()
	var era: Dictionary = ERAS[era_index]
	# ① 资源与人口条
	var totals := _hud_resource_totals()
	var monthly_delta := totals - resource_month_opening
	var values: Array[Label] = [silver_val_lbl, grain_val_lbl, artisan_val_lbl, exam_val_lbl]
	for i in resource_delta_labels.size():
		var value := values[i]
		var change: Label = resource_delta_labels[i]
		var amount: int = monthly_delta[i]
		var total_text := str(totals[i])
		var delta_text := ("+%d" % amount) if amount > 0 else str(amount)
		if value.text != total_text or change.text != delta_text:
			value.text = total_text
			change.text = delta_text
			value.reset_size()
			change.reset_size()
			# 收支跟随总量末位，整组居中，长数字一起缩放。
			change.position = Vector2(value.size.x + 4, (value.size.y - change.size.y) * 0.5 + 5)
			var numbers := value.get_parent() as Control
			var span := change.position.x + change.size.x
			var fit := minf(1.0, 74.0 / span)
			numbers.scale = Vector2.ONE * fit
			numbers.position = Vector2(84 - span * fit * 0.5, 22 - value.size.y * fit * 0.5)
		var change_color := COL_INK_MUTED
		if amount > 0:
			change_color = Color("2d6e47")
		elif amount < 0:
			change_color = COL_CINNABAR
		change.add_theme_color_override("font_color", change_color)
	silver_val_lbl.add_theme_color_override("font_color", COL_CINNABAR if silver < 0.0 else COL_INK)

	var net := _estimated_season_grain_prod() - _season_grain_need()
	var net_str := "+%d" % roundi(net) if net >= 0.0 else "%d" % roundi(net)
	var grain_summary := "仓廪充盈"
	var grain_color := COL_INK
	match grain_status:
		"famine":
			grain_summary = "断粮危机"
			grain_color = COL_CINNABAR
		"tight":
			grain_summary = "灶冷吃紧"
			grain_color = Color("966218")
	grain_val_lbl.add_theme_color_override("font_color", grain_color)
	grain_val_lbl.get_parent_control().tooltip_text = "粮食 · %s\n本季预计净变化 %s" % [grain_summary, net_str]

	artisan_val_lbl.text = str(totals.z)
	artisan_val_lbl.get_parent_control().tooltip_text = "在籍匠人 %d\n已派工 %d / 可用 %d · 席位 %d" % [
		artisans, assigned_artisans, _effective_artisans(), artisan_capacity,
	]
	if time_speed == 50.0:
		artisan_val_lbl.get_parent_control().tooltip_text = "快进临时增援 · 已派工 %d / 可用 %d" % [assigned_artisans, _effective_artisans()]
	var band := "上等" if court_exam >= 80.0 else ("称职" if court_exam >= 50.0 else "严督")
	exam_val_lbl.text = str(totals.w)
	exam_val_lbl.get_parent_control().tooltip_text = "朝廷考成 · %s\n%s" % [band, _exam_buff_desc()]
	exam_val_lbl.add_theme_color_override("font_color", Color("2d6e47") if court_exam >= 80.0 else (COL_CINNABAR if court_exam < 50.0 else COL_INK))

	# ② 时间流逝盘
	_refresh_calendar()
	_sync_speed_button()
	era_forward.disabled = game_over or era_index + 1 >= ERAS.size()
	era_forward.self_modulate = Color(1, 1, 1, 0.45) if era_forward.disabled else Color.WHITE
	era_forward.tooltip_text = "已是最后一个时代" if era_forward.disabled else "进入%s" % ERAS[era_index + 1]["short"]

	_refresh_court_ui()

	# ④ 建筑坞分类高亮与提示
	for cid in cat_btns:
		var cb: Button = cat_btns[cid]
		var on := (not demolish_mode) and active_build_cat == String(cid)
		cb.add_theme_stylebox_override("normal", _style_box(COL_TEAL if on else COL_PAPER, COL_TEAL if on else COL_BORDER, 1, 6, 8, 4))
		cb.add_theme_color_override("font_color", COL_IVORY if on else COL_INK)
	demolish_tab_btn.add_theme_stylebox_override("normal", _style_box(COL_CINNABAR if demolish_mode else COL_PAPER, COL_CINNABAR if demolish_mode else COL_BORDER, 1, 6, 8, 4))
	demolish_tab_btn.add_theme_color_override("font_color", COL_IVORY if demolish_mode else COL_CINNABAR)

	if prologue != null and build_window.visible:
		dock_desc_lbl.text = "序章中仅可浏览，关闭窗口后继续教学"
	elif demolish_mode:
		dock_desc_lbl.text = "点击拆除建筑或路段 · 返还 50% 实付造价"
	else:
		var cur_spec: Dictionary = building_specs_by_id.get(selected_build_id, {})
		dock_desc_lbl.text = "当前选中【%s】：%s" % [String(cur_spec.get("label", "")), String(cur_spec.get("desc", ""))]

	# ⑤ 右侧侧栏内容刷新
	var need := _season_grain_need()
	var next_sec := maxi(1, roundi(SEASON_SECONDS - season_timer))
	var grow_hint := "席位已满(建四合院扩席)" if artisans >= artisan_capacity else ("下季自动入籍 +1 匠！" if grain >= need * 1.5 else "备粮 ≥ %d 份可吸引新匠" % roundi(need * 1.5))
	grain_detail_lbl.text = "季耗口粮 %d 份 · 磨坊季产 %d 份 · %d秒后季结\n增员：%s  |  品质：%d分 · 出逃：%d人" % [
		roundi(need), roundi(_estimated_season_grain_prod()), next_sec, grow_hint, roundi(base_quality), total_desertions
	]
	market_grain_btn.text = "籴粮+2 · %d两" % (economy.price("grain") * 2)
	for key in market_buttons:
		var qty := 1 if key == "gold_thread" else 2
		market_buttons[key].text = "%s+%d · %d两" % [RES_NAMES[key],qty,economy.price(key)*qty]

	if inventory_modal and inventory_modal.visible:
		_refresh_inventory()
	_refresh_warehouse_drawer_visual()

	_refresh_civilian_buttons()

	var goal_lines: Array[String] = []
	match era_index:
		0:
			goal_lines.append("%s 修河道润泽田地或作坊" % ("✓" if era_goals_done.has("y1") else "○"))
			goal_lines.append("%s 仓廪充盈扩至≥5匠且零出逃" % ("✓" if era_goals_done.has("y2") else "○"))
			goal_lines.append("%s 零失误交付永乐官服敕令" % ("✓" if era_goals_done.has("y3") else "○"))
		1:
			goal_lines.append("%s 安民稳粮（前两季零出逃）" % ("✓" if era_goals_done.has("j1") else "○"))
			goal_lines.append("%s 限期交付弘治校阅曳撒" % ("✓" if era_goals_done.has("j2") else "○"))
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
		ab_btn.custom_minimum_size.y = 42
		ab_btn.add_theme_font_size_override("font_size", DRAWER_BUTTON_FONT_SIZE)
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
	_fit_drawer_scroll()


func _toast(msg: String, col: Color = COL_INK) -> void:
	if toast_lbl == null or toast_panel == null:
		return
	toast_lbl.text = msg
	toast_lbl.add_theme_color_override("font_color", col)
	toast_panel.visible = true
	toast_timer = 4.2


func _record_history(entry_title: String, body: String, meta: Dictionary = {}) -> void:
	if bureau != null:
		bureau.record_history(entry_title, body, meta)


func _show_event_modal(title: String, body: String, actions: Array, border_col: Color, meta: Dictionary = {}, pause_clock := false) -> void:
	var present := _show_event_modal.bind(title, body, actions, border_col, meta)
	if game_over:
		queued_events.clear()
	elif modal_host.visible and not pause_clock:
		queued_events.append(present)
		return
	elif modal_host.visible and active_event.is_valid():
		# 土木堡优先，先前未处理的普通事件在决议后恢复。
		queued_events.push_front(active_event)
	active_event = Callable() if pause_clock or game_over else present
	var was_paused := paused
	if pause_clock:
		paused = true
	if inventory_modal:
		inventory_modal.hide()
	_close_resident_editor()
	_clear_children(modal_host)
	modal_host.visible = true

	var banner_tex: Texture2D = null
	var banner_key := String(meta.get("banner", meta.get("image", "")))
	if not banner_key.is_empty() and bureau != null:
		banner_tex = bureau.get_event_banner_tex(banner_key)

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.11, 0.13, 0.12, 0.15 if meta.has("landmark") else 0.56)
	modal_host.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	if meta.has("landmark"):
		center.anchor_top = 0.52
	modal_host.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(840 if banner_tex != null else 720, 0)
	panel.add_theme_stylebox_override("panel", _event_scroll_style())
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10 if banner_tex != null else 14)
	panel.add_child(vb)

	if banner_tex != null:
		var banner_frame := PanelContainer.new()
		banner_frame.add_theme_stylebox_override("panel", _style_box(Color("1c1914"), COL_GOLD, 1, 6, 2, 2, false))
		var banner := TextureRect.new()
		banner.texture = banner_tex
		banner.custom_minimum_size = Vector2(0, 212)
		banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		banner_frame.add_child(banner)
		vb.add_child(banner_frame)

	if meta.has("landmark"):
		var spread := HBoxContainer.new()
		spread.add_theme_constant_override("separation", 16)
		panel.remove_child(vb)
		panel.add_child(spread)
		var portrait := TextureRect.new()
		portrait.texture = _building_thumbnail(meta.landmark)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size.x = 172
		spread.add_child(portrait)
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spread.add_child(vb)

	var tl := Label.new()
	tl.text = title
	tl.add_theme_font_override("font", font_serif)
	tl.add_theme_font_size_override("font_size", 26)
	tl.add_theme_color_override("font_color", COL_CINNABAR)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(tl)

	var meta_parts := PackedStringArray()
	if not String(meta.get("tier", "")).is_empty():
		meta_parts.append(String(meta.get("tier", "")))
	if not String(meta.get("subtitle", "")).is_empty():
		meta_parts.append(String(meta.get("subtitle", "")))
	if not meta_parts.is_empty():
		var ml := Label.new()
		ml.text = "　｜　".join(meta_parts)
		ml.add_theme_font_size_override("font_size", 17)
		ml.add_theme_color_override("font_color", COL_TEAL)
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(ml)

	var bl := Label.new()
	bl.text = body
	bl.add_theme_constant_override("line_spacing", 4)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bl.add_theme_font_size_override("font_size", 18)
	bl.add_theme_color_override("font_color", COL_INK)
	if body.length() > 160 or body.count("\n") >= 6:
		var sc := ScrollContainer.new()
		sc.custom_minimum_size = Vector2(0, 155)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(bl)
		vb.add_child(sc)
	else:
		vb.add_child(bl)

	var src := String(meta.get("source", ""))
	if not src.is_empty():
		var sl := Label.new()
		sl.text = "出处：" + src
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.add_theme_font_size_override("font_size", 15)
		sl.add_theme_color_override("font_color", COL_INK_MUTED)
		vb.add_child(sl)

	var hb := VBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	vb.add_child(hb)

	for act in actions:
		var btn := Button.new()
		var base_label := String(act["label"])
		var hint := String(act.get("hint", ""))
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# 让玩家在落定前直接比较各项得失，禁用的选项也可阅读。
		btn.text = base_label if hint.is_empty() else "%s\n%s" % [base_label, hint]
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0, 36 if actions.size() >= 3 else 38)
		btn.disabled = bool(act.get("disabled", false))
		btn.add_theme_color_override("font_color", COL_IVORY)
		btn.add_theme_font_size_override("font_size", 17)
		btn.add_theme_stylebox_override("normal", _style_box(COL_TEAL, COL_TEAL, 1, 6, 12, 5))
		btn.add_theme_stylebox_override("hover", _style_box(COL_TEAL_LIGHT, COL_TEAL, 1, 6, 12, 5))
		var cb: Callable = act["cb"]
		btn.pressed.connect(func() -> void:
			modal_host.visible = false
			active_event = Callable()
			if pause_clock and not game_over:
				paused = was_paused
			cb.call()
			if not modal_host.visible and not queued_events.is_empty():
				queued_events.pop_front().call()
			_refresh_all_ui()
		)
		hb.add_child(btn)


func _clear_children(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


# ==============================================================================
# === 五维细分布匹库存与可视化库房总账阁 ===
# ==============================================================================

func _init_subdivided_warehouse() -> void:
	fabric_stock.clear()
	garment_stock.clear()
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
				inv[rec.tier] -= 1
				rec["qty"] = int(rec["qty"]) - 1
				if int(rec["qty"]) <= 0:
					fabric_stock.remove_at(i)
				return
	for i in range(fabric_stock.size()):
		var rec := fabric_stock[i]
		if spec.is_empty() and String(rec.get("tier", "")) == fallback_tier and int(rec["qty"]) > 0:
			inv[rec.tier] -= 1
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
		sb.add_theme_stylebox_override("normal", _style_box(COL_TEAL if on else COL_PAPER_DEEP, COL_TEAL if on else COL_BORDER, 1, 4, 8, 5))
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
			pill.add_theme_stylebox_override("panel", _style_box(COL_PAPER_DEEP if qty > 0 else Color("ede7da"), COL_GOLD if qty > 0 else Color("cfc2a8"), 1, 5, 8, 6))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			pill.add_child(row)
			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(30, 30)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture = _get_costume_tex("warehouse_icons/%s.png" % k)
			ic.modulate = Color(1, 1, 1, 1.0 if qty > 0 else 0.45)
			row.add_child(ic)
			var pl := Label.new()
			pl.text = "%s  %d" % [String(RES_NAMES[k]), qty]
			pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pl.add_theme_font_size_override("font_size", DRAWER_BODY_FONT_SIZE)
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
			card.add_theme_stylebox_override("panel", _style_box(COL_PAPER_DEEP, COL_GOLD, 1, 5, 8, 6))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			card.add_child(row)
			var sw := _make_mini_fabric_swatch(spec, Vector2(44, 32))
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
			lbl.add_theme_font_size_override("font_size", 16)
			lbl.add_theme_color_override("font_color", COL_INK)
			row.add_child(lbl)
			var ql := Label.new()
			ql.text = "×%d" % qty
			ql.add_theme_font_size_override("font_size", DRAWER_BODY_FONT_SIZE)
			ql.add_theme_color_override("font_color", COL_CINNABAR)
			row.add_child(ql)
			card.tooltip_text = FabricSpec.format_tags(spec)
			inv_visual_box.add_child(card)
			shown += 1
		if shown == 0:
			var emp := Label.new()
			emp.text = "暂无在库布匹，请开动织作坊或染坊。"
			emp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			emp.add_theme_font_size_override("font_size", DRAWER_BODY_FONT_SIZE)
			emp.add_theme_color_override("font_color", COL_INK_MUTED)
			inv_visual_box.add_child(emp)
		elif fabric_stock.size() > 5:
			var more := Button.new()
			more.text = "查看全部 %d 种细分布匹 →" % fabric_stock.size()
			more.focus_mode = Control.FOCUS_NONE
			more.custom_minimum_size.y = 38
			more.add_theme_font_size_override("font_size", 16)
			more.pressed.connect(func() -> void: _open_warehouse_modal("fabrics"))
			inv_visual_box.add_child(more)

	else:
		inv_grid.visible = false
		inv_visual_box.visible = true
		for pair in [["badge", "文武官补", "badges/wen_kongque.png"], ["gold_badge", "一品织金仙鹤补", "badges/wen_he.png"]]:
			var k := String(pair[0])
			var qty := int(inv.get(k, 0))
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _style_box(COL_PAPER_DEEP, COL_GOLD if qty > 0 else Color("cfc2a8"), 1, 5, 8, 6))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			card.add_child(row)
			var tr := TextureRect.new()
			tr.custom_minimum_size = Vector2(36, 36)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture = _get_costume_tex(String(pair[2]))
			tr.modulate = Color(1, 1, 1, 1.0 if qty > 0 else 0.45)
			row.add_child(tr)
			var lbl := Label.new()
			lbl.text = String(pair[1])
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.add_theme_font_size_override("font_size", DRAWER_BODY_FONT_SIZE)
			lbl.add_theme_color_override("font_color", COL_INK)
			row.add_child(lbl)
			var ql := Label.new()
			ql.text = "%d 枚" % qty
			ql.add_theme_font_size_override("font_size", DRAWER_BODY_FONT_SIZE)
			ql.add_theme_color_override("font_color", COL_CINNABAR if qty > 0 else COL_INK_MUTED)
			row.add_child(ql)
			inv_visual_box.add_child(card)
		var gbtn := Button.new()
		gbtn.text = "已交付成品衣柜：%d 件（点此全览）" % garment_stock.size()
		gbtn.focus_mode = Control.FOCUS_NONE
		gbtn.custom_minimum_size.y = 38
		gbtn.add_theme_font_size_override("font_size", 16)
		gbtn.pressed.connect(func() -> void: _open_warehouse_modal("garments"))
		inv_visual_box.add_child(gbtn)
