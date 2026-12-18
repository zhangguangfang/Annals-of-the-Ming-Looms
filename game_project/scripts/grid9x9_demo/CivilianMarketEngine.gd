extends RefCounted
class_name CivilianMarketEngine

## 《大明织造录》民间批次市场与多阶层偏好博弈引擎（对接五维布料 FabricSpec）
## - 支持单一阶层与混合阶层批次（例如：10名书生 + 9名商贾 + 3名农夫）
## - 支持三类需求口吻（明确定制 / 风雅诗意 / 含糊看着办）
## - 依据材质(棉/麻/丝)、织法(绢/罗/锦)、提花、七色正色(含紫草深紫)、绣花、版型与金线逐群体定价
## - 体现阶层消费天花板（如丝锦卖给农夫卖不起价）、个体偏离与时代/地域风尚变动
## - 严格执行明代礼制红线：违制服饰无法成交

const FabricSpec := preload("res://scripts/grid9x9_demo/FabricSpec.gd")

const GROUP_PROFILES := {
	"farmer": {
		"label": "农夫",
		"forms": ["farmer_duanhe", "winter_cotton_ao", "artisan_workwear"],
		"dyes": ["brown", "black", "plain", "blue"],
		"materials": ["ramie", "cotton"],
		"weaves": ["juan"],
		"patterns": ["plain"],
		"wealth_mult": 0.76,
		"max_unit_budget": 17.0,
		"luxury_penalty": 0.40, # 昂贵丝绸/织锦卖给农夫卖不起价
		"gold_bonus": -0.25,
	},
	"artisan": {
		"label": "工匠",
		"forms": ["artisan_workwear", "farmer_duanhe", "winter_cotton_ao", "military_padded"],
		"dyes": ["black", "blue", "brown", "plain"],
		"materials": ["cotton", "ramie"],
		"weaves": ["juan"],
		"patterns": ["plain", "cloud"],
		"wealth_mult": 0.88,
		"max_unit_budget": 25.0,
		"luxury_penalty": 0.56,
		"gold_bonus": -0.15,
	},
	"scholar": {
		"label": "书生",
		"forms": ["scholar_dao_robe", "scholar_lanshan", "merchant_zhishen"],
		"dyes": ["blue", "green", "plain", "deep_purple"],
		"materials": ["cotton", "silk"],
		"weaves": ["juan", "luo"],
		"patterns": ["cloud", "small_lotus", "plain"],
		"wealth_mult": 1.14,
		"max_unit_budget": 48.0,
		"luxury_penalty": 0.94,
		"gold_bonus": 0.05,
	},
	"merchant": {
		"label": "商贾",
		"forms": ["merchant_zhishen", "scholar_dao_robe", "imperial_feiyu_robe", "winter_cotton_ao"],
		"dyes": ["blue", "deep_purple", "crimson", "brown", "black"],
		"materials": ["silk", "cotton"],
		"weaves": ["luo", "jin", "juan"],
		"patterns": ["cloud", "branch_flower", "sea_cliff"],
		"wealth_mult": 1.34,
		"max_unit_budget": 86.0,
		"luxury_penalty": 1.18, # 商贾财力雄厚，极愿为湖丝与织锦付高价
		"gold_bonus": 0.18,
	},
	"lady": {
		"label": "闺秀",
		"forms": ["common_aoqun", "lady_bijia_jifu", "lady_wedding"],
		"dyes": ["crimson", "deep_purple", "green", "blue"],
		"materials": ["silk", "cotton"],
		"weaves": ["luo", "jin", "juan"],
		"patterns": ["small_lotus", "branch_flower", "cloud"],
		"wealth_mult": 1.30,
		"max_unit_budget": 92.0,
		"luxury_penalty": 1.20,
		"gold_bonus": 0.24,
	},
	"military_kin": {
		"label": "军户",
		"forms": ["military_padded", "winter_cotton_ao", "military_yesa", "farmer_duanhe"],
		"dyes": ["black", "crimson", "brown", "blue"],
		"materials": ["cotton", "ramie", "silk"],
		"weaves": ["juan"],
		"patterns": ["plain", "sea_cliff"],
		"wealth_mult": 0.98,
		"max_unit_budget": 40.0,
		"luxury_penalty": 0.72,
		"gold_bonus": -0.05,
	},
}

const TRENDS := [
	{
		"id": "steady_market",
		"name": "岁时平和",
		"desc": "坊市尚简重实，各阶层循旧俗购衣。",
		"fav_forms": [],
		"fav_dyes": [],
		"fav_patterns": [],
		"luxury_mult": 1.0,
		"group_bonus": {},
	},
	{
		"id": "jiangnan_poetry",
		"name": "江南诗会 · 尚紫崇云",
		"desc": "文人雅集兴盛，书生与闺秀热捧紫草深紫、官青与如意云纹/莲纹（+25%）。",
		"fav_forms": ["scholar_dao_robe", "scholar_lanshan", "lady_bijia_jifu"],
		"fav_dyes": ["deep_purple", "blue", "green"],
		"fav_patterns": ["cloud", "small_lotus"],
		"luxury_mult": 1.08,
		"group_bonus": {"scholar": 1.25, "lady": 1.15},
	},
	{
		"id": "bitter_winter",
		"name": "北风骤寒 · 急需冬衣",
		"desc": "大雪提前降临，冬季棉袄与胖袄需求暴增（+35%），古褐与玄黑最俏销。",
		"fav_forms": ["winter_cotton_ao", "military_padded"],
		"fav_dyes": ["brown", "black", "crimson"],
		"fav_patterns": ["plain"],
		"luxury_mult": 0.92,
		"group_bonus": {"farmer": 1.25, "military_kin": 1.28, "artisan": 1.15},
	},
	{
		"id": "canal_merchants",
		"name": "漕运大通 · 徽商云集",
		"desc": "南北商帮汇集，商贾愿为湖丝织锦、深紫/绯红直身与过肩袍付高溢价（+26%）。",
		"fav_forms": ["merchant_zhishen", "imperial_feiyu_robe", "lady_bijia_jifu"],
		"fav_dyes": ["deep_purple", "crimson", "blue"],
		"fav_patterns": ["branch_flower", "sea_cliff", "cloud"],
		"luxury_mult": 1.18,
		"group_bonus": {"merchant": 1.26, "lady": 1.16},
	},
	{
		"id": "hongzhi_thrift",
		"name": "弘治新风 · 务本崇俭",
		"desc": "朝廷倡行节俭，坊间崇尚简朴耐穿，奢华丝锦溢价回落（-18%），军户与棉麻更受青睐。",
		"fav_forms": ["military_padded", "winter_cotton_ao", "farmer_duanhe", "military_yesa"],
		"fav_dyes": ["black", "brown", "plain"],
		"fav_patterns": ["plain", "sea_cliff"],
		"luxury_mult": 0.82,
		"group_bonus": {"military_kin": 1.22, "farmer": 1.12, "merchant": 0.90},
	},
]


static func get_trend(trend_id: String) -> Dictionary:
	for t in TRENDS:
		if String(t["id"]) == trend_id:
			return t
	return TRENDS[0]


static func format_audience_summary(order: Dictionary) -> String:
	var aud: Array = order.get("audience", [])
	if aud.is_empty():
		var qty := int(order.get("batch_qty", 4))
		var rk := String(order.get("customer_rank", "commoner"))
		var lbl := "闺秀" if rk == "lady" else "坊民"
		return "%d%s" % [qty, lbl]
	var parts: Array[String] = []
	var total := 0
	for item in aud:
		var gid := String(item.get("group", "farmer"))
		var cnt := int(item.get("count", 1))
		total += cnt
		var gname := String(GROUP_PROFILES.get(gid, {}).get("label", "坊民"))
		parts.append("%d%s" % [cnt, gname])
	return " · ".join(parts) + "（共%d领）" % total


static func total_batch_count(order: Dictionary) -> int:
	var aud: Array = order.get("audience", [])
	if aud.is_empty():
		return maxi(1, int(order.get("batch_qty", 4)))
	var total := 0
	for item in aud:
		total += maxi(0, int(item.get("count", 0)))
	return maxi(1, total)


static func _deterministic_deviation(seed_val: int, group_idx: int, form_id: String, dye_id: String) -> float:
	# 模拟同一阶层内的轻微个体偏离（-9% ~ +11%），同一单稳定可复现
	var h := int(abs(hash("%d|%d|%s|%s" % [seed_val, group_idx, form_id, dye_id]))) % 200
	return -0.09 + (float(h) / 199.0) * 0.20


static func evaluate_civilian_batch(
	order: Dictionary,
	sel: Dictionary,
	eff_quality: float,
	era_index: int,
	civilian_bonus: float,
	trend_id: String = "steady_market",
	exam_civil_mult: float = 1.0
) -> Dictionary:
	var form_id := String(sel.get("form", ""))
	var dye_id := FabricSpec.normalize_dye_id(String(sel.get("dye", "plain")))
	var fabric_id := String(sel.get("fabric", "plain_cloth"))
	var mat_id := String(sel.get("material", "cotton"))
	var weave_id := String(sel.get("weave", "juan"))
	var pattern_id := String(sel.get("pattern", "plain"))
	var emb_id := String(sel.get("embroidery", "none"))
	var badge_id := String(sel.get("badge", "none"))
	var hat_id := String(sel.get("headwear", "none"))
	var use_gold := bool(sel.get("gold", false))
	var use_xiapei := bool(sel.get("xiapei", false))

	# 1. 严守《大明会典》民间礼制红线
	var ritual_block := ""
	var rank := String(order.get("customer_rank", "commoner"))
	if badge_id != "none":
		ritual_block = "《大明会典》载：庶民、商贾与士人严禁僭越文武官补，违制服饰无人敢买！请取消补子。"
	elif hat_id == "wushamao" and form_id != "imperial_feiyu_robe":
		ritual_block = "《大明会典》载：乌纱帽为朝廷品官专戴，民间衣装不可私配官帽，请改选无冠或平定巾。"
	elif form_id == "civil_round_collar" and rank != "noble":
		ritual_block = "《大明会典》载：圆领补服属品官朝常服，民间不得擅自市售官服，请改换民礼衣式。"

	var trend := get_trend(trend_id)
	var fav_forms: Array = trend.get("fav_forms", [])
	var fav_dyes: Array = trend.get("fav_dyes", [])
	var fav_patterns: Array = trend.get("fav_patterns", [])
	var trend_lux := float(trend.get("luxury_mult", 1.0))
	var group_bonus_map: Dictionary = trend.get("group_bonus", {})

	var aud: Array = order.get("audience", [])
	if aud.is_empty():
		var default_g := "lady" if rank == "lady" else "scholar"
		var pf := String(order.get("pref_form", ""))
		if pf in ["farmer_duanhe", "winter_cotton_ao"]:
			default_g = "farmer"
		elif pf == "artisan_workwear":
			default_g = "artisan"
		elif pf == "merchant_zhishen":
			default_g = "merchant"
		elif pf == "military_padded":
			default_g = "military_kin"
		aud = [{"group": default_g, "count": int(order.get("batch_qty", 4))}]

	var base_val := float(sel.get("fabric_base", 18.0))
	var is_silk_lux := (mat_id == "silk") or (weave_id == "jin") or (fabric_id in ["robe_fabric", "gold_brocade"])
	var is_gold_brocade := (weave_id == "jin") or (fabric_id == "gold_brocade")
	var q_mult := clampf(0.80 + (eff_quality - 50.0) * 0.013, 0.78, 1.48)
	var era_mult := 1.0 + float(era_index) * 0.10
	var seed_val := int(order.get("order_seed", hash(String(order.get("title", "")))))
	var clarity := String(order.get("clarity", "clear")) # clear / poetic / vague
	var pref_dye := FabricSpec.normalize_dye_id(String(order.get("pref_dye", ""))) if order.has("pref_dye") else ""

	var total_people := 0
	var total_weighted_unit := 0.0
	var total_fit_accum := 0.0
	var breakdown: Array[Dictionary] = []

	for gi in range(aud.size()):
		var entry: Dictionary = aud[gi]
		var gid := String(entry.get("group", "farmer"))
		var cnt := maxi(1, int(entry.get("count", 1)))
		var prof: Dictionary = GROUP_PROFILES.get(gid, GROUP_PROFILES["farmer"])
		total_people += cnt

		var g_fit := 0.78
		if form_id in (prof["forms"] as Array):
			g_fit += 0.28
		if dye_id in (prof["dyes"] as Array):
			g_fit += 0.18
		if mat_id in (prof["materials"] as Array):
			g_fit += 0.14
		if weave_id in (prof["weaves"] as Array):
			g_fit += 0.08
		if pattern_id in (prof["patterns"] as Array):
			g_fit += 0.08
		if emb_id != "none":
			if gid in ["lady", "merchant"]:
				g_fit += 0.14
			elif gid == "scholar":
				g_fit += 0.05
			elif gid == "farmer":
				g_fit -= 0.10

		if not String(order.get("pref_form", "")).is_empty() and form_id == String(order.get("pref_form", "")):
			g_fit += 0.20 if clarity == "clear" else 0.14
		if not pref_dye.is_empty() and dye_id == pref_dye:
			g_fit += 0.15 if clarity == "clear" else 0.12
		if not String(order.get("pref_pattern", "")).is_empty() and pattern_id == String(order.get("pref_pattern", "")):
			g_fit += 0.08

		if use_gold:
			g_fit += float(prof["gold_bonus"])
		if use_xiapei and gid == "lady":
			g_fit += 0.14

		var trend_mult := float(group_bonus_map.get(gid, 1.0))
		if form_id in fav_forms:
			trend_mult *= 1.12
		if dye_id in fav_dyes:
			trend_mult *= 1.08
		if pattern_id in fav_patterns and pattern_id != "plain":
			trend_mult *= 1.06

		# 丝绸/织锦对不同阶层的消费适配与价格弹性
		var material_mult := 1.0
		if is_silk_lux:
			material_mult = float(prof["luxury_penalty"]) * trend_lux
			if is_gold_brocade and gid in ["farmer", "artisan"]:
				material_mult *= 0.70
		elif mat_id == "ramie" and gid in ["merchant", "lady"]:
			material_mult = 0.72 # 粗麻布在商贾/名门圈里卖不上价

		var dev := _deterministic_deviation(seed_val, gi, form_id, dye_id)
		g_fit = clampf(g_fit + dev, 0.45, 1.82)

		var raw_unit := base_val * float(prof["wealth_mult"]) * g_fit * material_mult * q_mult * trend_mult
		var cap := float(prof["max_unit_budget"]) * (1.0 + float(era_index) * 0.12) * clampf(trend_mult, 0.78, 1.48)
		var unit_price := minf(raw_unit, cap)

		var verdict := "尚可"
		if is_silk_lux and gid in ["farmer", "artisan"]:
			verdict = "丝贵压价"
		elif unit_price >= base_val * 1.12 and g_fit >= 1.16:
			verdict = "抢手高价"
		elif g_fit >= 1.04:
			verdict = "合意畅销"
		elif g_fit < 0.85 or unit_price < base_val * 0.65:
			verdict = "嫌弃低价"

		total_weighted_unit += unit_price * float(cnt)
		total_fit_accum += g_fit * float(cnt)
		breakdown.append({
			"group": gid,
			"label": String(prof["label"]),
			"count": cnt,
			"unit_price": unit_price,
			"fit": g_fit,
			"verdict": verdict,
		})

	var avg_unit := total_weighted_unit / float(maxi(1, total_people))
	var avg_fit := total_fit_accum / float(maxi(1, total_people))
	var scale_mult := clampf(0.68 + sqrt(float(total_people)) * 0.34, 0.90, 2.55)
	var final_payout := roundf(avg_unit * scale_mult * era_mult * civilian_bonus * exam_civil_mult)

	if not ritual_block.is_empty():
		final_payout = 0.0

	var summary_parts: Array[String] = []
	for b in breakdown:
		summary_parts.append("%s×%d·%s" % [String(b["label"]), int(b["count"]), String(b["verdict"])])

	return {
		"ritual_block": ritual_block,
		"payout": final_payout,
		"fit": avg_fit,
		"q_mult": q_mult,
		"total_people": total_people,
		"breakdown": breakdown,
		"breakdown_text": " | ".join(summary_parts),
		"trend_name": String(trend["name"]),
	}
