extends RefCounted

const DEFAULT_STORAGE_PATH := "user://ming_garment_compendium.json"
const MAX_CUSTOM_NAME_LENGTH := 18

const FORM_INFO := {
	"civil_official_round_collar_robe": {
		"name": "文官圆领补服",
		"category": "official",
		"silhouette": "round",
		"culture": "明代文武百官常朝公服以圆领大袖袍为制，胸背缀方形补子以别品秩。《大明会典》定一至四品绯、五至七品青、八至九品绿，文官绣仙鹤、锦鸡、白鹇等文禽，寓清雅守正之意。"
	},
	"official_round_collar": {
		"name": "文武圆领补服",
		"category": "official",
		"silhouette": "round",
		"culture": "明代文武百官常朝公服以圆领大袖袍为制，胸背缀方形补子以别品秩。《明史·舆服志》载百官衣色与禽兽补子皆依品定制，衣冠即礼序。"
	},
	"military_official_ye_sa": {
		"name": "武官曳撒",
		"category": "official",
		"silhouette": "yesa",
		"culture": "曳撒为明代极具特色的交领分裁袍服，下摆前后马面细褶、两侧留衩，便于骑射与仪卫巡行。武官配狮子、虎豹、熊罴等武兽补子，兼得礼容威仪与行动之便。"
	},
	"military_yesa": {
		"name": "武官曳撒",
		"category": "official",
		"silhouette": "yesa",
		"culture": "曳撒融汉式交领与骑射褶裙之长，为明代武官与侍卫常服之要制，配武兽补子以彰勇毅。"
	},
	"military_fat_jacket": {
		"name": "军用胖袄战袍",
		"category": "official",
		"silhouette": "short",
		"culture": "胖袄为明代京营与边镇将士常用护身战袍，多层絮棉绗缝，外覆厚实棉布或丝帛，兼顾御寒与缓冲箭矢，景泰以来军礼岁造尤重其工料结实。"
	},
	"military_padded_coat": {
		"name": "军用胖袄战袍",
		"category": "official",
		"silhouette": "short",
		"culture": "明代军士战袍以实用耐寒为要，短身宽袖便于执械操演，外罩袍面染以明辨部伍之色。"
	},
	"scholar_dao_robe": {
		"name": "士人交领道袍",
		"category": "civilian",
		"silhouette": "robe",
		"culture": "道袍乃明代士大夫与生员最具代表性的常服，宽袖右衽、两侧暗摆相掩，常配四方平定巾与丝绦。其形制端庄舒朗，既合儒雅仪度，又显江南文风。"
	},
	"scholar_robe": {
		"name": "士人交领道袍",
		"category": "civilian",
		"silhouette": "robe",
		"culture": "明代士人交领道袍以松花、素白、青蓝等雅色为尚，配平定巾出席诗会讲学，是明人风雅日常的缩影。"
	},
	"commoner_plain_clothes": {
		"name": "百姓素布衣",
		"category": "civilian",
		"silhouette": "robe",
		"culture": "明初重农桑、倡节俭，百姓常服以棉麻素布为主，剪裁利落耐劳。随着江南松江棉布与苏杭丝业兴盛，民间衣料日趋细腻，草木染色渐成坊市风尚。"
	},
	"common_robe": {
		"name": "百姓素衣",
		"category": "civilian",
		"silhouette": "robe",
		"culture": "明代庶民常服崇尚朴素耐穿，多以棉麻平纹织就，配素色或草木浅染，体现江南坊市务实生活美学。"
	},
	"womens_daily_attire": {
		"name": "女子立领长袄·马面裙",
		"category": "civilian",
		"silhouette": "skirt",
		"culture": "明代女子常服盛行长袄配马面裙。马面裙前后光面、两侧打细褶，行走间端庄灵动；配以藕荷、松花等清雅草木色与小莲花纹，尽显明代闺阁婉约风致。"
	},
	"female_wedding_attire": {
		"name": "女子昏礼吉服·霞帔",
		"category": "wedding",
		"silhouette": "cape",
		"culture": "明代良家昏礼准许摄盛，新妇可着大袖衫、配霞帔与马面长裙。霞帔长垂胸前、缀以金坠与缠枝花纹，融宫廷命妇仪范于民间佳期，是明代礼俗华彩之冠。"
	},
	"female_wedding_cape": {
		"name": "昏礼大袖霞帔",
		"category": "wedding",
		"silhouette": "cape",
		"culture": "霞帔源于宋而盛于明，细长双带披肩而下，织金绣彩、纹饰繁丽，为明代命妇礼服与民间昏礼不可或缺之华章。"
	},
}

const MATERIAL_INFO := {
	"cotton_cloth": {"name": "棉布", "weave": "平纹松江棉织法"},
	"cotton_plain": {"name": "棉麻布", "weave": "平纹棉麻手织法"},
	"ramie_cloth": {"name": "苎麻布", "weave": "平纹夏布麻织法"},
	"colored_cloth": {"name": "草木染彩布", "weave": "草木浸染平纹织法"},
	"robe_fabric": {"name": "生丝袍料", "weave": "熟丝素绸平纹织法"},
	"su_chou": {"name": "素绸", "weave": "熟丝素绸平纹织法"},
	"robe_silk": {"name": "生丝袍料", "weave": "练丝素绸织法"},
	"brocade_robe_fabric": {"name": "妆花袍料", "weave": "花楼通经断纬妆花织法"},
	"an_hua_ling": {"name": "暗花绫", "weave": "斜纹花楼暗花提花法"},
	"gold_brocade_robe_fabric": {"name": "织金袍料", "weave": "花楼扁金纬织金锦法"},
}

const COLOR_INFO := {
	"songhua": {"name": "松花绿", "hex": "#8b9960", "dye": "槐米套蓼蓝草木染"},
	"su_bai": {"name": "素白", "hex": "#e8dfc9", "dye": "练丝漂白本色"},
	"plain": {"name": "素色", "hex": "#d8cfb8", "dye": "原纱漂清本色"},
	"plain_white": {"name": "素白", "hex": "#e8dfc9", "dye": "练丝漂白本色"},
	"fei_qiancao": {"name": "茜绯", "hex": "#a63d35", "dye": "茜草根媒染正绯"},
	"vermilion": {"name": "绯红", "hex": "#a63d35", "dye": "茜草红花套染正绯"},
	"scarlet_feihong": {"name": "绯红", "hex": "#9e2a22", "dye": "茜草红花正绯染"},
	"qing_liaolan": {"name": "官青（青蓼蓝）", "hex": "#315a78", "dye": "青蓼蓝靛多次复染"},
	"official_blue": {"name": "官青", "hex": "#315a78", "dye": "蓼蓝靛青正色染"},
	"azure_qing": {"name": "官青", "hex": "#223a52", "dye": "蓼蓝靛青正色染"},
	"official_green": {"name": "官绿", "hex": "#42694b", "dye": "蓝靛套黄檗草木染"},
	"ouhe": {"name": "藕荷", "hex": "#c8a7b8", "dye": "苏木淡染藕荷色"},
	"xuan": {"name": "玄色", "hex": "#292a2a", "dye": "五倍子皂矾重染玄色"},
	"black": {"name": "玄色", "hex": "#292a2a", "dye": "五倍子皂矾重染玄色"},
	"deep_black_xuan": {"name": "玄色", "hex": "#1f2024", "dye": "五倍子重染玄黑"},
}

const MOTIF_INFO := {
	"plain": "素面无纹",
	"cloud": "云气纹",
	"branch_flower": "缠枝花纹",
	"sea_cliff": "海水江崖纹",
	"small_lotus": "小莲花纹",
}

var storage_path := DEFAULT_STORAGE_PATH
var entries: Array[Dictionary] = []


func _init(path: String = DEFAULT_STORAGE_PATH) -> void:
	storage_path = path
	load_from_disk()


func set_storage_path(path: String, reload: bool = true) -> void:
	storage_path = path
	entries.clear()
	if reload:
		load_from_disk()


func clear_all(save_now: bool = false) -> void:
	entries.clear()
	if save_now:
		save_to_disk()


func load_from_disk() -> void:
	entries.clear()
	if storage_path.is_empty() or not FileAccess.file_exists(storage_path):
		return
	var file := FileAccess.open(storage_path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and parsed.get("entries") is Array:
		for raw in parsed["entries"]:
			if raw is Dictionary:
				entries.append(raw.duplicate(true))


func save_to_disk() -> void:
	if storage_path.is_empty():
		return
	var payload := {
		"schema_version": 1,
		"title": "大明衣冠图鉴",
		"entries": entries,
	}
	var file := FileAccess.open(storage_path, FileAccess.WRITE)
	if file == null:
		push_warning("无法保存《大明衣冠图鉴》：" + storage_path)
		return
	file.store_string(JSON.stringify(payload, "\t"))


func record_garment(design: Dictionary, context: Dictionary) -> Dictionary:
	var form_id := _resolve_form_id(design)
	var form_meta: Dictionary = FORM_INFO.get(form_id, {
		"name": String(design.get("shape_name", design.get("form_name", form_id))),
		"category": "civilian",
		"silhouette": "robe",
		"culture": "明代织造局精工裁制之冠服，依礼度配色选料，兼具实用与礼仪之美。"
	})
	var form_name := String(form_meta["name"])
	var category := String(form_meta.get("category", "civilian"))
	var silhouette := String(form_meta.get("silhouette", "robe"))

	var material_id := _resolve_material_id(design, context)
	var mat_meta: Dictionary = MATERIAL_INFO.get(material_id, {"name": material_id, "weave": "传统手工织法"})
	var gold_thread := bool(design.get("gold_thread", false)) or material_id == "gold_brocade_robe_fabric"
	var material_name := String(mat_meta["name"])
	var weave_name := String(mat_meta["weave"])
	if gold_thread and not weave_name.contains("金"):
		weave_name += " · 织金勾边"

	var color_id := _resolve_color_id(design)
	var col_meta: Dictionary = COLOR_INFO.get(color_id, {
		"name": String(design.get("color_name", color_id if not color_id.is_empty() else "素色")),
		"hex": String(design.get("color_hex", "#d8cfb8")),
		"dye": "传统草木染"
	})
	var color_name := String(col_meta["name"])
	var color_hex := String(col_meta["hex"])
	var dye_craft := String(col_meta.get("dye", "草木染"))

	var motif_id := _resolve_motif_id(design)
	var motif_name := String(MOTIF_INFO.get(motif_id, String(design.get("motif_name", "素面无纹"))))
	var badge_name := _resolve_badge_name(design, category)
	var rank := clampi(int(design.get("rank", context.get("rank", 9))), 1, 9)
	var headwear := String(design.get("headwear", ""))
	if headwear == "pingdingjin":
		headwear = "四方平定巾"
	elif headwear == "wushamao":
		headwear = "乌纱帽"

	var era_label := String(context.get("era_label", "永乐 · 礼乐初定"))
	var crafted_year := int(context.get("year", 1409))
	var craftsman := String(context.get("craftsman", "织造局匠户"))
	var price := snappedf(maxf(0.0, float(context.get("price", 0.0))), 0.01)
	var quality := roundi(clampf(float(design.get("quality", context.get("quality", 60.0))), 0.0, 100.0))
	var route := String(context.get("route", "civilian"))
	var order_title := String(context.get("order_title", ""))
	var is_official_order := bool(context.get("is_official_order", route == "official"))
	var official_checks: Array = context.get("official_checks", []).duplicate(true) if context.get("official_checks", []) is Array else []
	var official_sample: Dictionary = context.get("official_sample", {}).duplicate(true) if context.get("official_sample", {}) is Dictionary else {}
	if is_official_order and official_sample.is_empty():
		official_sample = {
			"silhouette": silhouette,
			"color_hex": color_hex,
			"badge_side": String(design.get("badge_side", design.get("badge_class", "civil"))),
			"badge_name": badge_name,
			"motif_id": motif_id,
			"gold_thread": gold_thread,
		}

	var badge_key := badge_name if badge_name != "无补" else "none"
	var key := "%s|%s|%s|%s|%s|%s" % [form_id, material_id, color_id, motif_id, badge_key, "gold" if gold_thread else "plain"]
	var default_title := _make_default_title(color_name, motif_name, badge_name, form_name, gold_thread)
	var culture_intro := _compose_culture_intro(String(form_meta["culture"]), weave_name, dye_craft, badge_name, gold_thread)

	for i in entries.size():
		if String(entries[i].get("key", "")) == key:
			var existing: Dictionary = entries[i]
			existing["crafted_count"] = int(existing.get("crafted_count", 1)) + 1
			existing["best_quality"] = maxi(int(existing.get("best_quality", 0)), quality)
			var prev_price := float(existing.get("highest_price", 0.0))
			var new_record_price := price > prev_price
			if new_record_price:
				existing["highest_price"] = price
			existing["last_era_label"] = era_label
			existing["last_crafted_year"] = crafted_year
			existing["last_craftsman"] = craftsman
			if String(existing.get("craftsman", "")).is_empty():
				existing["craftsman"] = craftsman
			if is_official_order:
				existing["is_official_order"] = true
				if not official_checks.is_empty():
					existing["official_checks"] = official_checks
				if not official_sample.is_empty():
					existing["official_sample"] = official_sample
			entries[i] = existing
			save_to_disk()
			return {
				"is_new": false,
				"new_high_price": new_record_price,
				"entry": existing.duplicate(true),
			}

	var entry := {
		"key": key,
		"default_name": default_title,
		"custom_name": default_title,
		"form_id": form_id,
		"form_name": form_name,
		"category": category,
		"silhouette": silhouette,
		"material_id": material_id,
		"material_name": material_name,
		"weave_name": weave_name,
		"color_id": color_id,
		"color_name": color_name,
		"color_hex": color_hex,
		"dye_craft": dye_craft,
		"motif_id": motif_id,
		"motif_name": motif_name,
		"badge_name": badge_name,
		"rank": rank,
		"headwear": headwear,
		"gold_thread": gold_thread,
		"era_label": era_label,
		"crafted_year": crafted_year,
		"craftsman": craftsman,
		"culture_intro": culture_intro,
		"highest_price": price,
		"best_quality": quality,
		"crafted_count": 1,
		"route": route,
		"order_title": order_title,
		"is_official_order": is_official_order,
		"official_checks": official_checks,
		"official_sample": official_sample,
	}
	entries.push_front(entry)
	save_to_disk()
	return {
		"is_new": true,
		"new_high_price": price > 0.0,
		"entry": entry.duplicate(true),
	}


func rename_entry(entry_key: String, raw_name: String) -> Dictionary:
	var cleaned := raw_name.replace("\r", " ").replace("\n", " ").replace("\t", " ").strip_edges()
	if cleaned.length() > MAX_CUSTOM_NAME_LENGTH:
		cleaned = cleaned.substr(0, MAX_CUSTOM_NAME_LENGTH).strip_edges()
	if cleaned.is_empty():
		return {"ok": false, "reason": "服饰名称不能为空。"}
	for i in entries.size():
		if String(entries[i].get("key", "")) == entry_key:
			entries[i]["custom_name"] = cleaned
			save_to_disk()
			return {"ok": true, "name": cleaned, "entry": entries[i].duplicate(true)}
	return {"ok": false, "reason": "未找到该图鉴藏品。"}


func reset_entry_name(entry_key: String) -> Dictionary:
	for i in entries.size():
		if String(entries[i].get("key", "")) == entry_key:
			var fallback := String(entries[i].get("default_name", ""))
			entries[i]["custom_name"] = fallback
			save_to_disk()
			return {"ok": true, "name": fallback, "entry": entries[i].duplicate(true)}
	return {"ok": false, "reason": "未找到该图鉴藏品。"}


func get_entries(category_filter: String = "all") -> Array[Dictionary]:
	if category_filter == "all" or category_filter.is_empty():
		return entries
	var filtered: Array[Dictionary] = []
	for item in entries:
		if String(item.get("category", "civilian")) == category_filter:
			filtered.append(item)
	return filtered


func total_crafted_count() -> int:
	var total := 0
	for item in entries:
		total += int(item.get("crafted_count", 1))
	return total


func record_highest_price() -> float:
	var best := 0.0
	for item in entries:
		best = maxf(best, float(item.get("highest_price", 0.0)))
	return best


func _resolve_form_id(design: Dictionary) -> String:
	for field in ["garment_form_id", "shape_id", "form_id", "form"]:
		var val := String(design.get(field, "")).strip_edges()
		if not val.is_empty():
			return val
	return "commoner_plain_clothes"


func _resolve_material_id(design: Dictionary, context: Dictionary) -> String:
	var val := String(context.get("material_id", design.get("material_id", ""))).strip_edges()
	if val.is_empty():
		return "cotton_cloth"
	return val


func _resolve_color_id(design: Dictionary) -> String:
	var raw := String(design.get("color_id", "")).strip_edges()
	if raw.is_empty():
		var cname := String(design.get("color_name", "")).strip_edges()
		for cid in COLOR_INFO:
			if String(COLOR_INFO[cid]["name"]) == cname:
				return String(cid)
		return "su_bai"
	return raw


func _resolve_motif_id(design: Dictionary) -> String:
	for field in ["motif_id", "pattern_id"]:
		var val := String(design.get(field, "")).strip_edges()
		if not val.is_empty():
			return val
	return "plain"


func _resolve_badge_name(design: Dictionary, category: String) -> String:
	if category != "official":
		return "无补"
	var raw := String(design.get("badge", "")).strip_edges()
	if not raw.is_empty() and raw != "无补":
		return raw
	var side := String(design.get("badge_side", design.get("badge_class", "")))
	if side == "civil":
		return "文禽补"
	if side == "military":
		return "武兽补"
	return "无补"


func _make_default_title(color_name: String, motif_name: String, badge_name: String, form_name: String, gold_thread: bool) -> String:
	var short_color := color_name.split("（")[0]
	var accent := ""
	if gold_thread:
		accent = "织金"
	elif badge_name != "无补" and not badge_name.is_empty():
		accent = badge_name
	elif motif_name != "素面无纹" and not motif_name.is_empty():
		accent = motif_name
	return "%s%s%s" % [short_color, accent, form_name]


func _compose_culture_intro(base_culture: String, weave_name: String, dye_craft: String, badge_name: String, gold_thread: bool) -> String:
	var notes: Array[String] = [base_culture]
	var craft_note := "此件采用%s与%s精工制就" % [weave_name, dye_craft]
	if gold_thread:
		craft_note += "，间以御用织金丝线提亮纹饰"
	if badge_name != "无补" and not badge_name.is_empty():
		craft_note += "，胸背所缀「%s」暗合明代品秩礼法" % badge_name
	craft_note += "。"
	notes.append(craft_note)
	return "\n".join(notes)
