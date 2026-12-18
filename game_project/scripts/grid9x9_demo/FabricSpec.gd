extends RefCounted
class_name FabricSpec

## 《大明织造录》五维布料标签体系与硬性约束规则库
## 严格顺序：材质 → 织法 → 提花 → 染色 → 绣花
## 硬性规则：
## 1. 材质为「麻 (ramie)」时，织法只能为「绢 (juan)」，提花只能为「无 (none)」
## 2. 织法为「锦 (jin)」时，提花不能为「无 (none)」

const MATERIALS := [
	{"id": "cotton", "label": "棉", "full": "棉料", "desc": "柔软哑光，棉纤细密耐穿", "sheen": 0.14, "contrast": 1.06, "base_value": 14.0},
	{"id": "ramie", "label": "麻", "full": "苎麻", "desc": "粗犷竹节挺括（仅限绢织、无提花）", "sheen": 0.08, "contrast": 1.24, "base_value": 13.0},
	{"id": "silk", "label": "丝", "full": "湖丝", "desc": "熟练柔润，丝光典雅，官服上品", "sheen": 0.54, "contrast": 0.98, "base_value": 30.0},
]

const WEAVES := [
	{"id": "juan", "label": "绢", "full": "平纹绢", "desc": "经纬匀净，素雅平实", "sheen_add": 0.04, "openwork": 0.0, "gold": 0.0, "value_mult": 1.0},
	{"id": "luo", "label": "罗", "full": "绞经罗", "desc": "明代透孔纱罗，轻盈透气现孔眼", "sheen_add": 0.10, "openwork": 0.88, "gold": 0.05, "value_mult": 1.28},
	{"id": "jin", "label": "锦", "full": "织花锦", "desc": "重纬提花织锦（必配提花纹样）", "sheen_add": 0.22, "openwork": 0.0, "gold": 0.62, "value_mult": 1.75},
]

const JACQUARDS := [
	{"id": "none", "label": "无", "full": "无提花（素面）", "pattern_id": "plain", "strength": 0.0, "scale": 4.0},
	{"id": "cloud", "label": "四合如意云", "full": "四合如意云提花", "pattern_id": "cloud", "strength": 0.46, "scale": 4.2},
	{"id": "small_lotus", "label": "缠枝宝相莲", "full": "缠枝宝相莲提花", "pattern_id": "small_lotus", "strength": 0.44, "scale": 4.2},
	{"id": "branch_flower", "label": "折枝四季花", "full": "折枝四季花提花", "pattern_id": "branch_flower", "strength": 0.46, "scale": 3.8},
	{"id": "sea_cliff", "label": "海水江崖纹", "full": "海水江崖提花", "pattern_id": "sea_cliff", "strength": 0.50, "scale": 4.4},
]

# 严格 7 色：素色（无色）、绯、青、绿、玄、深紫（替换原藕荷淡紫）、褐色
const DYES := [
	{"id": "plain", "label": "素色", "full": "素色（无色）", "note": "本色素白，未施染色", "color": Color("ebe3d0")},
	{"id": "crimson", "label": "绯", "full": "茜草绯红", "note": "1–4品正色 / 昏礼吉服", "color": Color("a6362e")},
	{"id": "blue", "label": "青", "full": "蓼蓝官青", "note": "5–7品正色 / 士人道袍", "color": Color("2e5874")},
	{"id": "green", "label": "绿", "full": "槐蓝官绿", "note": "8–9品正色 / 雅致裙襕", "color": Color("3a6c4f")},
	{"id": "black", "label": "玄", "full": "橡碗玄黑", "note": "军袍仪仗 / 沉稳缘边", "color": Color("2a2d34")},
	{"id": "deep_purple", "label": "深紫", "full": "紫草深紫", "note": "明代深沉绛紫，端庄贵气", "color": Color("4a2648")},
	{"id": "brown", "label": "褐色", "full": "沉香古褐", "note": "民间常服 / 农工耐污古褐", "color": Color("76563e")},
]

const EMBROIDERIES := [
	{"id": "none", "label": "无", "full": "无绣花", "file": "", "strength": 0.0, "scale": 3.2, "value_add": 0.0},
	{"id": "embroidered_cloud", "label": "彩云绣", "full": "五彩祥云绣", "file": "embroideries/embroidered_cloud.png", "strength": 0.92, "scale": 3.2, "value_add": 8.0},
	{"id": "embroidered_peony", "label": "折枝牡丹绣", "full": "工笔牡丹绣", "file": "embroideries/embroidered_peony.png", "strength": 0.94, "scale": 3.0, "value_add": 10.0},
	{"id": "embroidered_lotus", "label": "缠枝莲绣", "full": "金碧缠枝莲绣", "file": "embroideries/embroidered_lotus.png", "strength": 0.92, "scale": 3.2, "value_add": 10.0},
	{"id": "embroidered_crane", "label": "仙鹤祥瑞绣", "full": "金线仙鹤祥瑞绣", "file": "embroideries/embroidered_crane.png", "strength": 0.96, "scale": 2.9, "value_add": 16.0},
]

# 成衣三大版型分组（长袍 / 短衣 / 裙子）
const FORM_CATEGORIES := [
	{"id": "all", "label": "全部"},
	{"id": "robe", "label": "长袍"},
	{"id": "short_jacket", "label": "短衣"},
	{"id": "skirt_set", "label": "裙子"},
]

const FORM_TO_CATEGORY := {
	"civil_round_collar": "robe",
	"scholar_dao_robe": "robe",
	"scholar_lanshan": "robe",
	"merchant_zhishen": "robe",
	"military_yesa": "robe",
	"imperial_feiyu_robe": "robe",
	"farmer_duanhe": "short_jacket",
	"artisan_workwear": "short_jacket",
	"military_padded": "short_jacket",
	"winter_cotton_ao": "short_jacket",
	"common_aoqun": "skirt_set",
	"lady_bijia_jifu": "skirt_set",
	"lady_wedding": "skirt_set",
}

const LEGACY_DYE_MAP := {
	"plain": "plain",
	"crimson": "crimson",
	"blue": "blue",
	"green": "green",
	"songhua": "green",
	"black": "black",
	"ouhe": "deep_purple",
	"deep_purple": "deep_purple",
	"chenxiang": "brown",
	"brown": "brown",
}


static func default_spec() -> Dictionary:
	return {
		"material": "cotton",
		"weave": "juan",
		"jacquard": "none",
		"dye": "plain",
		"embroidery": "none",
	}


static func normalize_dye_id(dye_id: String) -> String:
	return String(LEGACY_DYE_MAP.get(dye_id, "plain"))


static func find_item(arr: Array, item_id: String) -> Dictionary:
	for item in arr:
		if String(item["id"]) == item_id:
			return item
	return arr[0]


static func find_index(arr: Array, item_id: String, fallback: int = 0) -> int:
	for i in range(arr.size()):
		if String(arr[i]["id"]) == item_id:
			return i
	return fallback


static func is_weave_allowed(material_id: String, weave_id: String) -> bool:
	if material_id == "ramie":
		return weave_id == "juan"
	return weave_id in ["juan", "luo", "jin"]


static func is_jacquard_allowed(material_id: String, weave_id: String, jacquard_id: String) -> bool:
	if material_id == "ramie":
		return jacquard_id == "none"
	if weave_id == "jin":
		return jacquard_id != "none"
	return true


static func validate(spec: Dictionary) -> Dictionary:
	var mat := String(spec.get("material", "cotton"))
	var wv := String(spec.get("weave", "juan"))
	var jq := String(spec.get("jacquard", "none"))
	var dye := normalize_dye_id(String(spec.get("dye", "plain")))
	var emb := String(spec.get("embroidery", "none"))

	if find_index(MATERIALS, mat, -1) < 0:
		return {"ok": false, "reason": "未知材质：%s" % mat}
	if find_index(WEAVES, wv, -1) < 0:
		return {"ok": false, "reason": "未知织法：%s" % wv}
	if find_index(JACQUARDS, jq, -1) < 0:
		return {"ok": false, "reason": "未知提花：%s" % jq}
	if find_index(DYES, dye, -1) < 0:
		return {"ok": false, "reason": "未知染色：%s" % dye}
	if find_index(EMBROIDERIES, emb, -1) < 0:
		return {"ok": false, "reason": "未知绣花：%s" % emb}

	if mat == "ramie":
		if wv != "juan":
			return {"ok": false, "reason": "材质为「麻」时，织法只能为「绢」"}
		if jq != "none":
			return {"ok": false, "reason": "材质为「麻」时，提花只能为「无」"}
	if wv == "jin" and jq == "none":
		return {"ok": false, "reason": "织法为「锦」时，提花不能为「无」"}
	return {"ok": true, "reason": "合乎织造规制"}


static func normalize(spec: Dictionary) -> Dictionary:
	var out := default_spec()
	var mat := String(spec.get("material", "cotton"))
	if find_index(MATERIALS, mat, -1) < 0:
		mat = "cotton"
	var wv := String(spec.get("weave", "juan"))
	if find_index(WEAVES, wv, -1) < 0:
		wv = "juan"
	var jq := String(spec.get("jacquard", "none"))
	if jq == "plain":
		jq = "none"
	if find_index(JACQUARDS, jq, -1) < 0:
		jq = "none"
	var dye := normalize_dye_id(String(spec.get("dye", "plain")))
	var emb := String(spec.get("embroidery", "none"))
	if find_index(EMBROIDERIES, emb, -1) < 0:
		emb = "none"

	# 强制执行两条硬约束
	if mat == "ramie":
		wv = "juan"
		jq = "none"
	elif wv == "jin" and jq == "none":
		jq = "cloud"

	out["material"] = mat
	out["weave"] = wv
	out["jacquard"] = jq
	out["dye"] = dye
	out["embroidery"] = emb
	return out


static func weave_texture_rel_path(spec: Dictionary) -> String:
	var s := normalize(spec)
	return "fabrics/%s_%s.png" % [s["material"], s["weave"]]


static func format_tags(spec: Dictionary) -> String:
	var s := normalize(spec)
	return "%s · %s · 提花:%s · %s · 绣:%s" % [
		String(find_item(MATERIALS, s["material"])["label"]),
		String(find_item(WEAVES, s["weave"])["label"]),
		String(find_item(JACQUARDS, s["jacquard"])["label"]),
		String(find_item(DYES, s["dye"])["label"]),
		String(find_item(EMBROIDERIES, s["embroidery"])["label"]),
	]


static func format_multiline(spec: Dictionary) -> String:
	var s := normalize(spec)
	return "材质　%s\n织法　%s\n提花　%s\n染色　%s\n绣花　%s" % [
		String(find_item(MATERIALS, s["material"])["label"]),
		String(find_item(WEAVES, s["weave"])["label"]),
		String(find_item(JACQUARDS, s["jacquard"])["label"]),
		String(find_item(DYES, s["dye"])["full"]),
		String(find_item(EMBROIDERIES, s["embroidery"])["label"]),
	]


static func to_inventory_fabric_id(spec: Dictionary) -> String:
	var s := normalize(spec)
	var mat := String(s["material"])
	var wv := String(s["weave"])
	if mat == "silk":
		return "gold_brocade" if wv == "jin" else "robe_fabric"
	if wv == "juan":
		return "plain_cloth"
	return "colored_cloth"


static func inventory_fabric_label(inv_id: String) -> String:
	match inv_id:
		"plain_cloth": return "素棉麻布"
		"colored_cloth": return "草木彩布"
		"robe_fabric": return "官用袍料"
		"gold_brocade": return "织金妆花袍料"
		_: return "织料"


static func spec_from_order(order: Dictionary) -> Dictionary:
	if order.has("req_fabric_spec") and order["req_fabric_spec"] is Dictionary:
		return normalize(order["req_fabric_spec"])
	if order.has("pref_fabric_spec") and order["pref_fabric_spec"] is Dictionary:
		return normalize(order["pref_fabric_spec"])

	# 从旧订单字段自动推导合法的五维布料方案
	var fab_id := String(order.get("pref_fabric", ""))
	if String(order.get("kind", "")) == "court":
		var req_f: Array = order.get("req_fabrics", [])
		if not req_f.is_empty():
			fab_id = String(req_f[0])
	var pat := String(order.get("pref_pattern", "plain"))
	var jq := "none" if (pat.is_empty() or pat == "plain") else pat
	var dye := normalize_dye_id(String(order.get("req_dye", order.get("pref_dye", "plain"))))
	var mat := "cotton"
	var wv := "juan"
	var emb := "none"

	match fab_id:
		"plain_cloth":
			mat = "ramie" if String(order.get("pref_form", "")) == "farmer_duanhe" else "cotton"
			wv = "juan"
			jq = "none"
		"colored_cloth":
			mat = "cotton"
			wv = "luo"
		"robe_fabric":
			mat = "silk"
			wv = "juan" if jq == "none" else "luo"
		"gold_brocade":
			mat = "silk"
			wv = "jin"
			if jq == "none":
				jq = "cloud"
			emb = "embroidered_crane"
		_:
			mat = "cotton"
			wv = "juan"

	return normalize({
		"material": mat,
		"weave": wv,
		"jacquard": jq,
		"dye": dye,
		"embroidery": emb,
	})


static func base_value(spec: Dictionary) -> float:
	var s := normalize(spec)
	var m := find_item(MATERIALS, s["material"])
	var w := find_item(WEAVES, s["weave"])
	var e := find_item(EMBROIDERIES, s["embroidery"])
	var jq_bonus := 4.0 if String(s["jacquard"]) != "none" else 0.0
	var dye_bonus := 3.0 if String(s["dye"]) != "plain" else 0.0
	return roundf(float(m["base_value"]) * float(w["value_mult"]) + jq_bonus + dye_bonus + float(e["value_add"]))


static func quality_bonus(spec: Dictionary) -> float:
	var s := normalize(spec)
	var bonus := 0.0
	if String(s["material"]) == "silk":
		bonus += 6.0
	if String(s["weave"]) == "luo":
		bonus += 4.0
	elif String(s["weave"]) == "jin":
		bonus += 12.0
	if String(s["jacquard"]) != "none":
		bonus += 3.0
	if String(s["embroidery"]) != "none":
		bonus += 5.0
	return bonus


static func form_category(form_id: String) -> String:
	return String(FORM_TO_CATEGORY.get(form_id, "robe"))


static func form_category_label(cat_id: String) -> String:
	return String(find_item(FORM_CATEGORIES, cat_id)["label"])
