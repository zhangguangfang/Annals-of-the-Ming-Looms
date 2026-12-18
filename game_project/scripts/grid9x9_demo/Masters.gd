extends RefCounted
class_name MasterCraftsmanSystem

const MAX_SKILL_LEVEL := 5
const LEVEL_TITLES := ["一阶·初成", "二阶·熟手", "三阶·名手", "四阶·宗师", "五阶·国手"]

const CHIEF_POSTS := {
	"embroidery_chief": {"label": "绣坊匠首", "specialty": "embroidery", "desc": "掌裁绣与补子纹样，提升刺绣品质"},
	"weaving_chief": {"label": "织造匠首", "specialty": "weaving", "desc": "掌织机与花楼提花，降低高级丝料损耗"},
	"dyeing_chief": {"label": "染坊匠首", "specialty": "dyeing", "desc": "掌草木染缸与官青袍料，提升特殊染色成功率"},
	"commerce_chief": {"label": "商行总管", "specialty": "commerce", "desc": "掌绸缎庄与民间礼单，提高民间订单收益"},
}

const INITIAL_MASTERS := [
	{
		"id": "master_embroidery",
		"resident_id": "weaver_1",
		"fallback_name": "顾兰娘",
		"title": "苏州绣娘",
		"specialty": "embroidery",
		"specialty_label": "提高刺绣品质",
		"preferred_post": "embroidery_chief",
		"retire_era": 2,
		"successor_title": "姑苏新秀绣娘",
	},
	{
		"id": "master_weaving",
		"resident_id": "weaver_0",
		"fallback_name": "柳青禾",
		"title": "织机名手",
		"specialty": "weaving",
		"specialty_label": "降低高级丝料损耗",
		"preferred_post": "weaving_chief",
		"retire_era": 1,
		"successor_title": "传艺织机匠",
	},
	{
		"id": "master_dyeing",
		"resident_id": "farmer_1",
		"fallback_name": "陈大有",
		"title": "染坊师傅",
		"specialty": "dyeing",
		"specialty_label": "提升特殊染色成功率",
		"preferred_post": "dyeing_chief",
		"retire_era": 1,
		"successor_title": "传艺草木染师",
	},
	{
		"id": "master_commerce",
		"resident_id": "merchant_0",
		"fallback_name": "周承裕",
		"title": "绸商行东",
		"specialty": "commerce",
		"specialty_label": "提高民间订单收益",
		"preferred_post": "commerce_chief",
		"retire_era": 2,
		"successor_title": "新任绸缎行掌柜",
	},
]

var masters: Array[Dictionary] = []
var retired_masters: Array[Dictionary] = []
var chronicles: Array[String] = []
var last_era_processed := 0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	reset()


func reset() -> void:
	masters.clear()
	retired_masters.clear()
	chronicles.clear()
	last_era_processed = 0
	for template in INITIAL_MASTERS:
		var item: Dictionary = template.duplicate(true)
		item["skill_level"] = 1
		item["field_exp"] = 0
		item["chief_post"] = ""
		item["apprentice_resident_id"] = ""
		item["apprentice_progress"] = 0
		item["generation"] = 1
		item["lineage"] = [String(template["fallback_name"])]
		masters.append(item)
	_log("永乐设局，顾兰娘、柳青禾、陈大有、周承裕四位名匠入册听用。")


func set_deterministic_seed(seed_value: int) -> void:
	_rng.seed = seed_value


func get_master(master_id: String) -> Dictionary:
	for item in masters:
		if String(item["id"]) == master_id:
			return item
	return {}


func find_master_by_resident(resident_id: String) -> Dictionary:
	for item in masters:
		if String(item["resident_id"]) == resident_id:
			return item
	return {}


func find_mentor_of_resident(resident_id: String) -> Dictionary:
	for item in masters:
		if String(item.get("apprentice_resident_id", "")) == resident_id:
			return item
	return {}


func resident_display_name(resident_id: String, residents: Array, fallback: String = "") -> String:
	for person in residents:
		if str(person.resident_id) == resident_id:
			return str(person.display_name)
	return fallback


func eligible_apprentices(master_id: String, residents: Array) -> Array:
	var result: Array = []
	var current_master := get_master(master_id)
	var current_apprentice := String(current_master.get("apprentice_resident_id", ""))
	for person in residents:
		var rid := str(person.resident_id)
		if rid == current_apprentice:
			result.append(person)
			continue
		if not find_master_by_resident(rid).is_empty():
			continue
		if not find_mentor_of_resident(rid).is_empty():
			continue
		if str(person.role) == "official":
			continue
		result.append(person)
	return result


func train_cost(master_id: String) -> float:
	var item := get_master(master_id)
	if item.is_empty():
		return 0.0
	return 10.0 + float(int(item["skill_level"])) * 6.0


func train_master(master_id: String, available_silver: float, residents: Array) -> Dictionary:
	var idx := _master_index(master_id)
	if idx < 0:
		return {"ok": false, "reason": "未找到该名匠。"}
	var item: Dictionary = masters[idx]
	var level := int(item["skill_level"])
	if level >= MAX_SKILL_LEVEL:
		return {"ok": false, "reason": "该名匠已达五阶国手，技艺臻于化境。"}
	var cost := train_cost(master_id)
	if available_silver < cost:
		return {"ok": false, "reason": "库银不足，研习需 %d 两。" % roundi(cost)}
	item["skill_level"] = level + 1
	var mentor_name := resident_display_name(String(item["resident_id"]), residents, String(item["fallback_name"]))
	var apprentice_id := String(item.get("apprentice_resident_id", ""))
	var extra := ""
	if not apprentice_id.is_empty():
		item["apprentice_progress"] = mini(100, int(item.get("apprentice_progress", 0)) + 35)
		var apprentice_name := resident_display_name(apprentice_id, residents, apprentice_id)
		extra = "，弟子「%s」传艺进度升至 %d%%" % [apprentice_name, int(item["apprentice_progress"])]
	masters[idx] = item
	var msg := "培养「%s」精进至%s%s。" % [mentor_name, LEVEL_TITLES[level], extra]
	_log(msg)
	return {"ok": true, "cost": cost, "message": msg, "level": level + 1}


func assign_apprentice(master_id: String, apprentice_resident_id: String, residents: Array) -> Dictionary:
	var idx := _master_index(master_id)
	if idx < 0:
		return {"ok": false, "reason": "未找到该名匠。"}
	var item: Dictionary = masters[idx]
	if apprentice_resident_id.is_empty():
		var prev_id := String(item.get("apprentice_resident_id", ""))
		item["apprentice_resident_id"] = ""
		item["apprentice_progress"] = 0
		masters[idx] = item
		if not prev_id.is_empty():
			var mentor_name := resident_display_name(String(item["resident_id"]), residents, String(item["fallback_name"]))
			var prev_name := resident_display_name(prev_id, residents, prev_id)
			var clear_msg := "「%s」暂解与「%s」的师徒之约。" % [mentor_name, prev_name]
			_log(clear_msg)
			return {"ok": true, "message": clear_msg}
		return {"ok": true, "message": "当前未安排弟子。"}
	if not find_master_by_resident(apprentice_resident_id).is_empty():
		return {"ok": false, "reason": "在任核心名匠不能再拜师为徒。"}
	var existing_mentor := find_mentor_of_resident(apprentice_resident_id)
	if not existing_mentor.is_empty() and String(existing_mentor["id"]) != master_id:
		return {"ok": false, "reason": "该居民已拜入其他名匠门下。"}
	var found := false
	for person in residents:
		if str(person.resident_id) == apprentice_resident_id:
			if str(person.role) == "official":
				return {"ok": false, "reason": "朝廷官员不便拜入坊市匠户门下。"}
			found = true
			break
	if not found:
		return {"ok": false, "reason": "城中未找到该居民。"}
	if String(item.get("apprentice_resident_id", "")) == apprentice_resident_id:
		return {"ok": true, "message": "师徒关系未变。"}
	item["apprentice_resident_id"] = apprentice_resident_id
	item["apprentice_progress"] = 20
	masters[idx] = item
	var mentor_name := resident_display_name(String(item["resident_id"]), residents, String(item["fallback_name"]))
	var apprentice_name := resident_display_name(apprentice_resident_id, residents, apprentice_resident_id)
	var msg := "「%s」正式拜「%s」为师，习得「%s」之艺。" % [apprentice_name, mentor_name, String(item["specialty_label"])]
	_log(msg)
	return {"ok": true, "message": msg}


func set_chief_post(master_id: String, post_id: String, residents: Array) -> Dictionary:
	var idx := _master_index(master_id)
	if idx < 0:
		return {"ok": false, "reason": "未找到该名匠。"}
	var item: Dictionary = masters[idx]
	var mentor_name := resident_display_name(String(item["resident_id"]), residents, String(item["fallback_name"]))
	if post_id.is_empty():
		var old_post := String(item.get("chief_post", ""))
		item["chief_post"] = ""
		masters[idx] = item
		if not old_post.is_empty():
			var old_label := String(CHIEF_POSTS.get(old_post, {}).get("label", old_post))
			var msg := "「%s」卸任%s一职。" % [mentor_name, old_label]
			_log(msg)
			return {"ok": true, "message": msg}
		return {"ok": true, "message": "未担任匠首。"}
	if not CHIEF_POSTS.has(post_id):
		return {"ok": false, "reason": "未知匠首职位。"}
	for other_i in masters.size():
		if other_i != idx and String(masters[other_i].get("chief_post", "")) == post_id:
			masters[other_i]["chief_post"] = ""
	item["chief_post"] = post_id
	masters[idx] = item
	var post_label := String(CHIEF_POSTS[post_id]["label"])
	var msg := "授予「%s」【%s】职位，率领作坊精进工艺！" % [mentor_name, post_label]
	_log(msg)
	return {"ok": true, "message": msg}


func record_resident_work(resident_id: String, _building_type: String, _task_label: String) -> void:
	for i in masters.size():
		var item: Dictionary = masters[i]
		if String(item["resident_id"]) == resident_id:
			item["field_exp"] = int(item.get("field_exp", 0)) + 1
			if not String(item.get("apprentice_resident_id", "")).is_empty() and int(item["field_exp"]) % 2 == 0:
				item["apprentice_progress"] = mini(100, int(item.get("apprentice_progress", 0)) + 12)
			masters[i] = item
			return
		if String(item.get("apprentice_resident_id", "")) == resident_id:
			item["apprentice_progress"] = mini(100, int(item.get("apprentice_progress", 0)) + 15)
			masters[i] = item
			return


func handle_era_transition(era_index: int, era_label: String, residents: Array) -> Array[String]:
	var events: Array[String] = []
	if era_index <= last_era_processed:
		return events
	for step_era in range(last_era_processed + 1, era_index + 1):
		for i in masters.size():
			var item: Dictionary = masters[i]
			if int(item.get("retire_era", 99)) <= step_era:
				var event_msg := _retire_master_at_index(i, step_era, era_label, residents)
				if not event_msg.is_empty():
					events.append(event_msg)
	last_era_processed = era_index
	return events


func retire_master_now(master_id: String, era_label: String, residents: Array) -> Dictionary:
	var idx := _master_index(master_id)
	if idx < 0:
		return {"ok": false, "reason": "未找到该名匠。"}
	var msg := _retire_master_at_index(idx, last_era_processed + 1, era_label, residents)
	return {"ok": true, "message": msg}


func _retire_master_at_index(idx: int, target_era: int, era_label: String, residents: Array) -> String:
	var item: Dictionary = masters[idx]
	var old_rid := String(item["resident_id"])
	var old_name := resident_display_name(old_rid, residents, String(item["fallback_name"]))
	var old_level := int(item["skill_level"])
	var old_post := String(item.get("chief_post", ""))
	var apprentice_id := String(item.get("apprentice_resident_id", ""))
	var progress := int(item.get("apprentice_progress", 0))
	var lineage: Array = item.get("lineage", []).duplicate()

	var retired_record := {
		"name": old_name,
		"title": String(item["title"]),
		"specialty_label": String(item["specialty_label"]),
		"skill_level": old_level,
		"era": era_label,
		"successor": "",
	}

	var event_msg := ""
	if not apprentice_id.is_empty():
		var successor_name := resident_display_name(apprentice_id, residents, apprentice_id)
		var inherited_level := maxi(1, old_level if progress >= 80 else old_level - 1)
		item["resident_id"] = apprentice_id
		item["fallback_name"] = successor_name
		item["title"] = String(item.get("successor_title", item["title"]))
		item["skill_level"] = inherited_level
		item["field_exp"] = 0
		item["apprentice_resident_id"] = ""
		item["apprentice_progress"] = 0
		item["generation"] = int(item.get("generation", 1)) + 1
		item["retire_era"] = target_era + 2
		lineage.append(successor_name)
		item["lineage"] = lineage
		retired_record["successor"] = successor_name
		var post_note := ""
		if not old_post.is_empty():
			post_note = "并接任【%s】" % String(CHIEF_POSTS.get(old_post, {}).get("label", old_post))
		event_msg = "%s：名匠「%s」荣休，弟子「%s」继承「%s」（%s）%s！" % [era_label, old_name, successor_name, String(item["specialty_label"]), LEVEL_TITLES[inherited_level - 1], post_note]
	else:
		# 没有弟子时，由新秀补入（降至一阶，原匠首空缺）
		item["skill_level"] = 1
		item["field_exp"] = 0
		item["chief_post"] = ""
		item["apprentice_resident_id"] = ""
		item["apprentice_progress"] = 0
		item["generation"] = int(item.get("generation", 1)) + 1
		item["retire_era"] = target_era + 2
		item["title"] = String(item.get("successor_title", item["title"]))
		retired_record["successor"] = "（无亲传弟子·手札留存）"
		event_msg = "%s：名匠「%s」荣休留札，因未立弟子，技艺暂归初阶待重振。" % [era_label, old_name]

	masters[idx] = item
	retired_masters.append(retired_record)
	_log(event_msg)
	return event_msg


func effective_power(item: Dictionary) -> float:
	var level := int(item.get("skill_level", 1))
	var post := String(item.get("chief_post", ""))
	var has_apprentice := not String(item.get("apprentice_resident_id", "")).is_empty()
	if level <= 1 and post.is_empty() and not has_apprentice:
		return 0.0
	var base := 0.35 + float(level - 1) * 0.20
	var post_factor := 0.55
	if not post.is_empty():
		var matched := String(CHIEF_POSTS.get(post, {}).get("specialty", "")) == String(item.get("specialty", ""))
		post_factor = 1.35 if matched else 0.65
	var synergy := 0.0
	if has_apprentice:
		synergy = 0.25 if int(item.get("apprentice_progress", 0)) >= 100 else 0.15
	return base * post_factor + synergy


func embroidery_quality_bonus() -> float:
	var power := _specialty_power("embroidery")
	return snappedf(power * 8.0, 0.5)


func silk_save_chance() -> float:
	var power := _specialty_power("weaving")
	return clampf(power * 0.28, 0.0, 0.45)


func special_dye_bonus_chance() -> float:
	var power := _specialty_power("dyeing")
	return clampf(power * 0.32, 0.0, 0.50)


func civilian_revenue_multiplier() -> float:
	var power := _specialty_power("commerce")
	return 1.0 + clampf(power * 0.14, 0.0, 0.25)


func roll_silk_saved() -> bool:
	var chance := silk_save_chance()
	return chance > 0.0 and _rng.randf() < chance


func roll_special_dye_bonus() -> bool:
	var chance := special_dye_bonus_chance()
	return chance > 0.0 and _rng.randf() < chance


func active_chief_count() -> int:
	var count := 0
	for item in masters:
		if not String(item.get("chief_post", "")).is_empty():
			count += 1
	return count


func summary_line() -> String:
	var parts: Array[String] = []
	var emb := embroidery_quality_bonus()
	var silk := roundi(silk_save_chance() * 100.0)
	var dye := roundi(special_dye_bonus_chance() * 100.0)
	var com := roundi((civilian_revenue_multiplier() - 1.0) * 100.0)
	parts.append("刺绣品质 +%.1f" % emb)
	parts.append("丝料节耗 %d%%" % silk)
	parts.append("精染增产 %d%%" % dye)
	parts.append("民单收益 +%d%%" % com)
	return "  ·  ".join(parts)


func resident_badge_text(resident_id: String, residents: Array) -> String:
	var master := find_master_by_resident(resident_id)
	if not master.is_empty():
		var level_idx := clampi(int(master["skill_level"]) - 1, 0, LEVEL_TITLES.size() - 1)
		var post := String(master.get("chief_post", ""))
		var post_tag := "【%s】" % String(CHIEF_POSTS[post]["label"]) if CHIEF_POSTS.has(post) else "【在册名匠】"
		var line := "★ %s %s · %s" % [post_tag, LEVEL_TITLES[level_idx], String(master["specialty_label"])]
		var apprentice_id := String(master.get("apprentice_resident_id", ""))
		if not apprentice_id.is_empty():
			var app_name := resident_display_name(apprentice_id, residents, apprentice_id)
			line += "\n弟子：%s（传艺 %d%%）" % [app_name, int(master.get("apprentice_progress", 0))]
		return line
	var mentor := find_mentor_of_resident(resident_id)
	if not mentor.is_empty():
		var mentor_name := resident_display_name(String(mentor["resident_id"]), residents, String(mentor["fallback_name"]))
		return "师承：%s（%s · 传艺 %d%%）" % [mentor_name, String(mentor["specialty_label"]), int(mentor.get("apprentice_progress", 0))]
	return ""


func _specialty_power(specialty: String) -> float:
	var total := 0.0
	for item in masters:
		if String(item.get("specialty", "")) == specialty:
			total += effective_power(item)
	return total


func _master_index(master_id: String) -> int:
	for i in masters.size():
		if String(masters[i]["id"]) == master_id:
			return i
	return -1


func _log(text: String) -> void:
	chronicles.push_front(text)
	if chronicles.size() > 18:
		chronicles.resize(18)
