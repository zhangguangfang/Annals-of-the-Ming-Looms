extends RefCounted

## 《大明衣冠图鉴》数据层：记录本局/跨局交付过的成衣藏品。
## 只保存形制、五维物料、染织工艺与成交记录；界面由 BureauInfo 典藏页统一呈现。

const DEFAULT_STORAGE_PATH := "user://ming_compendium.json"
const MAX_CUSTOM_NAME_LENGTH := 18

const CATEGORY_LABELS := {
	"all": "全部",
	"official": "官服",
	"civilian": "民服",
	"wedding": "吉服",
}

const FORM_CULTURE := {
	"civil_round_collar": {
		"category": "official",
		"culture": "明代文武百官常朝公服以圆领大袖袍为制，胸背缀方形补子以别品秩。《大明会典》定一至四品绯、五至七品青、八至九品绿，文官绣仙鹤、锦鸡、白鹇等文禽，武官绣狮虎熊罴等武兽，衣冠即礼序。",
	},
	"scholar_dao_robe": {
		"category": "civilian",
		"culture": "道袍乃明代士大夫与生员最具代表性的常服，宽袖右衽、两侧暗摆相掩，常配四方平定巾与丝绦。其形制端庄舒朗，既合儒雅仪度，又显江南文风。",
	},
	"military_yesa": {
		"category": "official",
		"culture": "曳撒为明代极具特色的交领分裁袍服，下摆前后马面细褶、两侧留衩，便于骑射与仪卫巡行。武官配狮虎豹熊等武兽补子，兼得礼容威仪与行动之便。",
	},
	"military_padded": {
		"category": "official",
		"culture": "胖袄为明代京营与边镇将士常用护身战袍，多层絮棉绗缝，外覆厚实棉布或丝帛，兼顾御寒与缓冲箭矢，弘治以来军礼岁造尤重其工料结实。",
	},
	"lady_wedding": {
		"category": "wedding",
		"culture": "明代良家昏礼准许摄盛，新妇可着大袖衫、配霞帔与马面长裙。霞帔长垂胸前、缀以金坠与缠枝花纹，融宫廷命妇仪范于民间佳期，是明代礼俗华彩之冠。",
	},
	"farmer_duanhe": {
		"category": "civilian",
		"culture": "短褐为明代农家与力作者日常所着的短身粗布衣，交领窄袖、束腰耐劳，便于耕作行走。明初重农桑、倡节俭，棉麻素布短褐正是江南坊市最朴实的底色。",
	},
	"common_aoqun": {
		"category": "civilian",
		"culture": "明代女子常服盛行长袄配马面裙。马面裙前后光面、两侧打细褶，行走间端庄灵动；配以藕荷、松花等清雅草木色与小莲花纹，尽显明代闺阁婉约风致。",
	},
	"merchant_zhishen": {
		"category": "civilian",
		"culture": "直身为明代商贾与士人日常所着的长身交领袍，宽袖束带、线条简净。江南丝绸与棉布贸易兴盛后，绸商多以沉稳青、褐、玄色直身示人以信。",
	},
	"artisan_workwear": {
		"category": "civilian",
		"culture": "匠衣为明代作坊工匠劳作时所着，窄袖挽口、腰系护衣围裙，便于操机、染色与搬运。官营织造局中织工、染工、绣工各依工序身着耐脏耐磨的实用短衣。",
	},
	"winter_cotton_ao": {
		"category": "civilian",
		"culture": "明代民间过冬以絮棉交领长袄配宽厚棉裤为常，滚厚暖绒缘边以御风寒。北方棉纺普及后，棉袄成为上至官宦下至农工都离不开的冬日常服。",
	},
	"scholar_lanshan": {
		"category": "civilian",
		"culture": "襕衫为明代生员、举人科举礼服：圆领右衽宽袖，下摆缀横襕以别于常服。士子着襕衫赴试、谒圣，青蓝素雅之间自有一段文脉风流。",
	},
	"lady_bijia_jifu": {
		"category": "wedding",
		"culture": "比甲为明代女子对襟无袖长罩衣，配金属小对扣，内穿交领长袄与百褶马面裙。命妇吉服多以织金、缠枝莲、小莲花等华纹装饰，端丽而不失礼度。",
	},
	"imperial_feiyu_robe": {
		"category": "official",
		"culture": "过肩通袖袍为明代功臣特赐之服，交领右衽配四合如意云肩与通袖膝襕，织金妆花、海水江崖，规格高于常制。一袭过肩赐服，既是殊荣，也是礼制与工艺的巅峰。",
	},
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
				entries.append((raw as Dictionary).duplicate(true))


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


func category_for(form_id: String) -> String:
	var meta: Dictionary = FORM_CULTURE.get(form_id, {})
	return String(meta.get("category", "civilian"))


func culture_for(form_id: String, fallback: String = "") -> String:
	if FORM_CULTURE.has(form_id):
		return String(FORM_CULTURE[form_id].get("culture", fallback))
	return fallback


func record_delivery(selection: Dictionary, ctx: Dictionary) -> Dictionary:
	var form_id := String(selection.get("form", "")).strip_edges()
	if form_id.is_empty() or String(selection.get("order_type", "garment")) != "garment":
		return {}
	var fspec: Dictionary = selection.get("fabric_spec", {})
	var material_id := String(fspec.get("material", "cotton"))
	var weave_id := String(fspec.get("weave", "juan"))
	var jacquard_id := String(fspec.get("jacquard", "none"))
	var dye_id := String(fspec.get("dye", "plain"))
	var embroidery_id := String(fspec.get("embroidery", "none"))
	var gold_thread := bool(selection.get("gold", false)) or weave_id == "jin"
	var badge_name := String(selection.get("badge_label", "无补子"))
	if badge_name in ["", "无补子", "无补"]:
		badge_name = "无补"

	var category := String(ctx.get("category", category_for(form_id)))
	var form_name := String(ctx.get("form_label", selection.get("form_label", form_id)))
	var material_name := String(ctx.get("material_name", material_id))
	var weave_name := String(ctx.get("weave_name", weave_id))
	var color_name := String(ctx.get("color_name", selection.get("dye_label", dye_id)))
	var dye_craft := String(ctx.get("dye_craft", color_name))
	var motif_name := String(ctx.get("motif_name", selection.get("pattern_label", "素面无纹")))
	var embroidery_name := String(ctx.get("embroidery_name", "无绣"))
	var era_label := String(ctx.get("era_label", "永乐"))
	var crafted_year := int(ctx.get("year", 1409))
	var craftsman := String(ctx.get("craftsman", "织造局匠户"))
	var price := snappedf(maxf(0.0, float(ctx.get("price", 0.0))), 0.01)
	var quality := roundi(clampf(float(ctx.get("quality", 60.0)), 0.0, 100.0))
	var route := String(ctx.get("route", "civilian"))
	var order_title := String(ctx.get("order_title", ""))
	var equipment := String(ctx.get("equipment", ""))
	var key := "%s|%s|%s|%s|%s|%s|%s|%s" % [
		form_id, material_id, weave_id, jacquard_id, dye_id, embroidery_id, badge_name, "gold" if gold_thread else "plain"
	]
	var default_title := _make_default_title(color_name, motif_name, badge_name, form_name, gold_thread)
	var culture_intro := _compose_culture_intro(form_id, material_name, weave_name, motif_name, dye_craft, embroidery_name, badge_name, gold_thread, form_name, equipment)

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
			existing["last_route"] = route
			existing["last_order_title"] = order_title
			if String(existing.get("craftsman", "")).is_empty():
				existing["craftsman"] = craftsman
			if ctx.has("official_sample"):
				existing["official_sample"] = ctx.official_sample
			entries[i] = existing
			save_to_disk()
			return {"is_new": false, "new_high_price": new_record_price, "entry": existing.duplicate(true)}

	var entry := {
		"key": key,
		"default_name": default_title,
		"custom_name": default_title,
		"form_id": form_id,
		"form_name": form_name,
		"category": category,
		"material_id": material_id,
		"material_name": material_name,
		"weave_id": weave_id,
		"weave_name": weave_name,
		"jacquard_id": jacquard_id,
		"jacquard_name": String(ctx.get("jacquard_name", "无提花" if jacquard_id == "none" else jacquard_id)),
		"dye_id": dye_id,
		"color_name": color_name,
		"dye_craft": dye_craft,
		"motif_name": motif_name,
		"embroidery_id": embroidery_id,
		"embroidery_name": embroidery_name,
		"badge_name": badge_name,
		"gold_thread": gold_thread,
		"equipment": equipment,
		"era_label": era_label,
		"crafted_year": crafted_year,
		"last_era_label": era_label,
		"last_crafted_year": crafted_year,
		"last_craftsman": craftsman,
		"craftsman": craftsman,
		"culture_intro": culture_intro,
		"highest_price": price,
		"best_quality": quality,
		"crafted_count": 1,
		"route": route,
		"last_route": route,
		"order_title": order_title,
		"last_order_title": order_title,
	}
	if ctx.has("official_sample"):
		entry["official_sample"] = ctx.official_sample
	entries.push_front(entry)
	save_to_disk()
	return {"is_new": true, "new_high_price": price > 0.0, "entry": entry.duplicate(true)}


func rename_entry(entry_key: String, raw_name: String) -> Dictionary:
	var cleaned := raw_name.replace("\r", " ").replace("\n", " ").replace("\t", " ").strip_edges()
	if cleaned.length() > MAX_CUSTOM_NAME_LENGTH:
		cleaned = cleaned.substr(0, MAX_CUSTOM_NAME_LENGTH).strip_edges()
	if cleaned.is_empty():
		return {"ok": false, "reason": "藏品名称不能为空。"}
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
	if category_filter.is_empty() or category_filter == "all":
		return entries
	var filtered: Array[Dictionary] = []
	for item in entries:
		if String(item.get("category", "civilian")) == category_filter:
			filtered.append(item)
	return filtered


func find_entry_for_form(form_id: String) -> Dictionary:
	for item in entries:
		if String(item.get("form_id", "")) == form_id:
			return item
	return {}


func official_samples_for(form_id: String) -> Dictionary:
	var samples := {}
	for entry in entries:
		if entry.get("form_id") == form_id and entry.get("official_sample") is Dictionary:
			var sample: Dictionary = entry.official_sample
			samples.get_or_add(String(sample.get("id", "")), sample.duplicate(true))
	return samples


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


func _make_default_title(color_name: String, motif_name: String, badge_name: String, form_name: String, gold_thread: bool) -> String:
	var short_color := color_name.split("（")[0]
	var accent := ""
	if gold_thread:
		accent = "织金"
	elif badge_name != "无补" and not badge_name.is_empty():
		accent = badge_name.replace("补子", "补")
	elif motif_name != "素面无纹" and not motif_name.is_empty() and motif_name != "无":
		accent = motif_name
	return "%s%s%s" % [short_color, accent, form_name]


func _compose_culture_intro(form_id: String, material_name: String, weave_name: String, motif_name: String, dye_craft: String, embroidery_name: String, badge_name: String, gold_thread: bool, form_name: String, equipment: String) -> String:
	var base := culture_for(form_id, "%s为明代织造局依礼度裁制之冠服，兼具实用与礼仪之美。" % form_name)
	var craft := "此件以%s为材，%s，%s" % [material_name, weave_name, dye_craft]
	if motif_name != "素面无纹" and not motif_name.is_empty() and motif_name != "无":
		craft += "，织%s" % motif_name
	if embroidery_name not in ["", "无", "无绣花", "无绣"]:
		craft += "，施%s" % embroidery_name
	if gold_thread:
		craft += "，间以御用织金丝线提亮纹饰"
	if badge_name != "无补" and not badge_name.is_empty():
		craft += "，胸背所缀「%s」暗合明代品秩礼法" % badge_name
	if not equipment.is_empty():
		craft += "，配%s" % equipment
	craft += "。"
	return base + "\n\n" + craft
