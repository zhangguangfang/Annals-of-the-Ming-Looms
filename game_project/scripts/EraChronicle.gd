extends RefCounted

## 三朝历史事件、特贡订单与时代过场的数据/状态管理器。
## 只负责规则与账目状态；事件卡与订单簿的绘制由 MingZhizaoDemo 负责。

const DEFAULT_DATA_FILE := "res://data/era_events.json"
const WARN_LEAD_SECONDS := 60.0

var data: Dictionary = {}
var events_by_id: Dictionary = {}
var interludes_by_id: Dictionary = {}
var orders_by_id: Dictionary = {}
var fired_events: Dictionary = {}
var queued_events: Dictionary = {}
var order_state: Dictionary = {}
var flags: Dictionary = {}
var achievements: Dictionary = {}
var legacy_by_era: Dictionary = {}
var warned_eras: Dictionary = {}
var next_era_debuff := 0.0
var pending_next_era_effects: Array = []
var log: Array[Dictionary] = []
var load_error := ""


func load_data(path: String = DEFAULT_DATA_FILE) -> bool:
	load_error = ""
	data = {}
	events_by_id.clear()
	interludes_by_id.clear()
	orders_by_id.clear()
	if not FileAccess.file_exists(path):
		load_error = "缺少事件数据：" + path
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		load_error = "事件数据无法解析：" + path
		return false
	data = parsed as Dictionary
	for item in data.get("events", []):
		if item is Dictionary:
			events_by_id[str(item.get("id", ""))] = item
	for item in data.get("interludes", []):
		if item is Dictionary:
			interludes_by_id[str(item.get("id", ""))] = item
	for item in data.get("orders", []):
		if item is Dictionary:
			orders_by_id[str(item.get("id", ""))] = item
	return true


func era_preview(index: int) -> Dictionary:
	var previews: Dictionary = data.get("era_previews", {})
	var value: Variant = previews.get(str(index), previews.get(index, {}))
	return value as Dictionary if value is Dictionary else {}


func event_def(event_id: String) -> Dictionary:
	return events_by_id.get(event_id, {}) as Dictionary


func interlude_def(event_id: String) -> Dictionary:
	return interludes_by_id.get(event_id, {}) as Dictionary


func order_def(order_id: String) -> Dictionary:
	return orders_by_id.get(order_id, {}) as Dictionary


func events_for_era(era_index: int) -> Array:
	var result: Array = []
	for item in data.get("events", []):
		if item is Dictionary and int(item.get("era", -1)) == era_index:
			result.append(item)
	result.sort_custom(func(a, b): return float(a.get("trigger_elapsed", 0.0)) < float(b.get("trigger_elapsed", 0.0)))
	return result


func due_events(era_index: int, elapsed: float) -> Array:
	var result: Array = []
	for item in events_for_era(era_index):
		var event_id := str(item.get("id", ""))
		if event_id == "" or fired_events.has(event_id) or queued_events.has(event_id):
			continue
		if elapsed >= float(item.get("trigger_elapsed", 0.0)):
			result.append(item)
	return result


func interludes_after(era_index: int) -> Array:
	var result: Array = []
	for item in data.get("interludes", []):
		if item is Dictionary and int(item.get("after_era", -1)) == era_index:
			var event_id := str(item.get("id", ""))
			if event_id != "" and not fired_events.has(event_id):
				result.append(item)
	result.sort_custom(func(a, b): return int(a.get("order", 0)) < int(b.get("order", 0)))
	return result


func preview_due(era_index: int, remaining: float) -> bool:
	return era_index < 2 and remaining <= WARN_LEAD_SECONDS and not warned_eras.has(era_index)


func mark_warned(era_index: int) -> void:
	warned_eras[era_index] = true


func is_fired(event_id: String) -> bool:
	return fired_events.has(event_id)


func mark_fired(event_id: String, option_id: String) -> void:
	queued_events.erase(event_id)
	fired_events[event_id] = option_id


func reserve_event(event_id: String) -> void:
	queued_events[event_id] = true


func add_log(era_index: int, text: String) -> void:
	log.append({"era": era_index, "text": text})
	while log.size() > 24:
		log.pop_front()


func has_flag(flag: String) -> bool:
	return bool(flags.get(flag, false))


func set_flag(flag: String) -> void:
	flags[flag] = true


func add_legacy(era_index: int, text: String) -> void:
	if text.strip_edges() == "":
		return
	var current: Variant = legacy_by_era.get(era_index, [])
	var notes: Array = current if current is Array else []
	if not notes.has(text):
		notes.append(text)
	legacy_by_era[era_index] = notes


func legacy_for_era(era_index: int) -> String:
	var value: Variant = legacy_by_era.get(era_index, [])
	if value is Array:
		var lines: Array[String] = []
		for note in value:
			lines.append(str(note))
		return "\n".join(lines)
	return str(value)


# ---------------------------------------------------------------------------
# 特贡订单
# ---------------------------------------------------------------------------

func activate_order(d, order_id: String, stage_filter: Array = []) -> bool:
	var def := order_def(order_id)
	if def.is_empty():
		return false
	if order_state.has(order_id):
		var existing: Dictionary = order_state[order_id]
		if str(existing.get("status", "")) == "active" or str(existing.get("status", "")) == "completed":
			return false
	var included: Array = []
	for stage in def.get("stages", []):
		if not (stage is Dictionary):
			continue
		if not stage_filter.is_empty() and not stage_filter.has(str(stage.get("id", ""))):
			continue
		included.append(stage)
	if included.is_empty():
		return false
	var state := {
		"order_id": order_id,
		"status": "active",
		"included": [],
		"stages": {},
		"activated_era": int(d.era_index),
	}
	for stage in included:
		var stage_id := str(stage.get("id", ""))
		state["included"].append(stage_id)
		var prereqs: Array = stage.get("prerequisites", [])
		var ready := prereqs.is_empty()
		state["stages"][stage_id] = {
			"status": "active" if ready else "locked",
			"deadline_at": float(d.era_elapsed) + float(stage.get("deadline", 0.0)) if ready and float(stage.get("deadline", 0.0)) > 0.0 else 0.0,
			"activated_at": float(d.era_elapsed) if ready else -1.0,
		}
	order_state[order_id] = state
	add_log(int(d.era_index), "开启特贡：%s" % str(def.get("title", order_id)))
	if d and d.has_method("_show_notice"):
		d._show_notice("特贡订单开启：%s。点「事件订单」查看要求。" % str(def.get("title", order_id)), Color("f3d78c"))
	# 嘉靖旧事：若此前已暗习飞鱼纹样，万历飞鱼订单的第一批匹料直接入档。
	if order_id == "wanli_feiyu" and has_flag("feiyu_pattern"):
		var boluo_state: Variant = state["stages"].get("boluo", {})
		if boluo_state is Dictionary and str((boluo_state as Dictionary).get("status", "")) == "active":
			add_log(int(d.era_index), "嘉靖旧事：花楼已有飞鱼纹成稿，飞鱼纹妆花罗匹料直接入档。")
			complete_stage(d, order_id, "boluo", true)
	return true


func has_order(order_id: String) -> bool:
	return order_state.has(order_id)


func is_order_active(order_id: String) -> bool:
	if not order_state.has(order_id):
		return false
	return str((order_state[order_id] as Dictionary).get("status", "")) == "active"


func is_order_unlocked(order_id: String) -> bool:
	if not order_state.has(order_id):
		return false
	var status := str((order_state[order_id] as Dictionary).get("status", ""))
	return status == "active" or status == "completed"


func order_status(order_id: String) -> String:
	if not order_state.has(order_id):
		return "none"
	return str((order_state[order_id] as Dictionary).get("status", "none"))


func stage_state(order_id: String, stage_id: String) -> Dictionary:
	if not order_state.has(order_id):
		return {}
	var stages: Dictionary = (order_state[order_id] as Dictionary).get("stages", {})
	return stages.get(stage_id, {}) as Dictionary


func stage_def(order_id: String, stage_id: String) -> Dictionary:
	for stage in order_def(order_id).get("stages", []):
		if stage is Dictionary and str(stage.get("id", "")) == stage_id:
			return stage as Dictionary
	return {}


func included_stage_ids(order_id: String) -> Array:
	if not order_state.has(order_id):
		return []
	return (order_state[order_id] as Dictionary).get("included", []) as Array


func active_stage_entries() -> Array:
	var result: Array = []
	for order_id in order_state.keys():
		var state: Dictionary = order_state[order_id]
		if str(state.get("status", "")) != "active":
			continue
		for stage_id in state.get("included", []):
			var info: Dictionary = (state.get("stages", {}) as Dictionary).get(stage_id, {})
			if str(info.get("status", "")) == "active":
				result.append({
					"order_id": str(order_id),
					"order": order_def(str(order_id)),
					"stage_id": str(stage_id),
					"stage": stage_def(str(order_id), str(stage_id)),
					"state": info,
				})
	return result


func active_orders() -> Array:
	var result: Array = []
	for order_id in order_state.keys():
		var state: Dictionary = order_state[order_id]
		if str(state.get("status", "")) == "active":
			result.append(order_def(str(order_id)))
	return result


func active_order_count() -> int:
	return active_orders().size()


func active_orders_summary() -> String:
	var active := active_orders()
	if active.is_empty():
		return "暂无进行中的特贡订单"
	var parts: Array[String] = []
	for def in active:
		var order_id := str(def.get("id", ""))
		var state: Dictionary = order_state.get(order_id, {})
		var done := 0
		var total: int = (state.get("included", []) as Array).size()
		for stage_id in state.get("included", []):
			var info: Dictionary = (state.get("stages", {}) as Dictionary).get(stage_id, {})
			if str(info.get("status", "")) == "completed":
				done += 1
		parts.append("%s %d/%d" % [str(def.get("title", order_id)), done, total])
	return "特贡：" + " · ".join(parts)


# ---------------------------------------------------------------------------
# 阶段完成 / 失败 / 期限
# ---------------------------------------------------------------------------

func complete_stage(d, order_id: String, stage_id: String, silent: bool = false) -> bool:
	if not order_state.has(order_id):
		return false
	var state: Dictionary = order_state[order_id]
	var stages: Dictionary = state.get("stages", {})
	if not stages.has(stage_id):
		return false
	var info: Dictionary = stages[stage_id]
	if str(info.get("status", "")) != "active":
		return false
	var stage := stage_def(order_id, stage_id)
	info["status"] = "completed"
	info["deadline_at"] = 0.0
	stages[stage_id] = info
	state["stages"] = stages
	order_state[order_id] = state
	var reward: Dictionary = stage.get("reward", {})
	var summary := apply_effects(d, reward)
	add_log(int(d.era_index), "特贡完成：%s%s" % [str(stage.get("name", stage_id)), "（%s）" % summary if summary != "" else ""])
	if not silent and d and d.has_method("_show_notice"):
		d._show_notice("特贡完成：%s%s" % [str(stage.get("name", stage_id)), "。" + summary if summary != "" else "。"], Color("f3db98"))
	for unlock in stage.get("unlocks", []):
		achievements[str(unlock)] = true
	# 解锁后续阶段
	for next_id in state.get("included", []):
		if str(next_id) == stage_id:
			continue
		var next_info: Dictionary = stages.get(next_id, {})
		if str(next_info.get("status", "")) != "locked":
			continue
		var next_def := stage_def(order_id, str(next_id))
		var prereqs: Array = next_def.get("prerequisites", [])
		var all_done := true
		for prereq in prereqs:
			var prereq_info: Dictionary = stages.get(str(prereq), {})
			if str(prereq_info.get("status", "")) != "completed":
				all_done = false
				break
		if all_done:
			next_info["status"] = "active"
			next_info["activated_at"] = float(d.era_elapsed)
			next_info["deadline_at"] = float(d.era_elapsed) + float(next_def.get("deadline", 0.0)) if float(next_def.get("deadline", 0.0)) > 0.0 else 0.0
			stages[next_id] = next_info
			state["stages"] = stages
			order_state[order_id] = state
			add_log(int(d.era_index), "特贡新阶段：%s" % str(next_def.get("name", next_id)))
			if d and d.has_method("_show_notice"):
				d._show_notice("特贡新阶段开启：%s" % str(next_def.get("name", next_id)), Color("f3d78c"))
	_refresh_order_status(d, order_id)
	return true


func fail_stage(d, order_id: String, stage_id: String, reason: String, silent_effects: bool = false) -> bool:
	if not order_state.has(order_id):
		return false
	var state: Dictionary = order_state[order_id]
	var stages: Dictionary = state.get("stages", {})
	if not stages.has(stage_id):
		return false
	var info: Dictionary = stages[stage_id]
	if str(info.get("status", "")) != "active":
		return false
	var stage := stage_def(order_id, stage_id)
	info["status"] = "failed"
	info["deadline_at"] = 0.0
	info["fail_reason"] = reason
	stages[stage_id] = info
	state["stages"] = stages
	order_state[order_id] = state
	if d and d.has_method("_cancel_event_job"):
		d._cancel_event_job(order_id, stage_id)
	var summary := ""
	if not silent_effects:
		var fail_effects: Dictionary = stage.get("fail_effects", {})
		if fail_effects.is_empty():
			fail_effects = order_def(order_id).get("fail_effects", {})
		summary = apply_effects(d, fail_effects)
	add_log(int(d.era_index), "特贡失败：%s（%s）%s" % [str(stage.get("name", stage_id)), reason, "，" + summary if summary != "" else ""])
	if d and d.has_method("_show_notice"):
		d._show_notice("特贡失败：%s（%s）%s" % [str(stage.get("name", stage_id)), reason, "。" + summary if summary != "" else "。"], Color("e4b0a2"))
	# 未开启的后续阶段随之前失败而中止。
	for next_id in state.get("included", []):
		var next_info: Dictionary = stages.get(next_id, {})
		if str(next_info.get("status", "")) == "locked":
			next_info["status"] = "failed"
			next_info["fail_reason"] = "前序阶段未成"
			stages[next_id] = next_info
	state["stages"] = stages
	order_state[order_id] = state
	_refresh_order_status(d, order_id)
	return true


func _refresh_order_status(d, order_id: String) -> void:
	if not order_state.has(order_id):
		return
	var state: Dictionary = order_state[order_id]
	if str(state.get("status", "")) != "active":
		return
	var stages: Dictionary = state.get("stages", {})
	var has_active := false
	var has_locked := false
	var has_failed := false
	for stage_id in state.get("included", []):
		var info: Dictionary = stages.get(stage_id, {})
		match str(info.get("status", "")):
			"active":
				has_active = true
			"locked":
				has_locked = true
			"failed":
				has_failed = true
	if has_active:
		return
	if has_locked:
		# 没有活跃阶段却仍有锁定阶段，说明前序失败，直接收束。
		for stage_id in state.get("included", []):
			var info: Dictionary = stages.get(stage_id, {})
			if str(info.get("status", "")) == "locked":
				info["status"] = "failed"
				info["fail_reason"] = "前序阶段未成"
				stages[stage_id] = info
		state["stages"] = stages
		has_failed = true
	var def := order_def(order_id)
	if has_failed:
		state["status"] = "failed"
		order_state[order_id] = state
		add_log(int(d.era_index), "特贡中止：%s" % str(def.get("title", order_id)))
		return
	state["status"] = "completed"
	order_state[order_id] = state
	add_log(int(d.era_index), "特贡全部完成：%s" % str(def.get("title", order_id)))
	var unlock_id := str(def.get("completion_unlock", ""))
	if unlock_id != "":
		var all_stages_completed := true
		if bool(def.get("requires_all_stages_for_unlock", false)):
			for stage in def.get("stages", []):
				var sid := str((stage as Dictionary).get("id", ""))
				var info: Dictionary = stages.get(sid, {})
				if str(info.get("status", "")) != "completed":
					all_stages_completed = false
					break
		if all_stages_completed:
			achievements[unlock_id] = true
			var unlock_effects: Dictionary = def.get("unlock_effects", {})
			var unlock_summary := apply_effects(d, unlock_effects)
			add_log(int(d.era_index), "解锁：%s%s" % [unlock_name(unlock_id), "（%s）" % unlock_summary if unlock_summary != "" else ""])
			if d and d.has_method("_show_notice"):
				d._show_notice("解锁%s！%s" % [unlock_name(unlock_id), "。" + unlock_summary if unlock_summary != "" else "。"], Color("f3d78c"))


func unlock_name(unlock_id: String) -> String:
	match unlock_id:
		"legendary_weaving_office":
			return "传奇建筑图样 · 织造府"
		"treasure_fleet_atlas":
			return "赏赐图鉴 · 锦绮纱罗绫绢"
		"juyi_atlas":
			return "鞠衣纹样图鉴"
	return unlock_id


func tick(d) -> Array:
	var failures: Array = []
	for order_id in order_state.keys():
		var state: Dictionary = order_state[order_id]
		if str(state.get("status", "")) != "active":
			continue
		var stages: Dictionary = state.get("stages", {})
		for stage_id in state.get("included", []):
			var info: Dictionary = stages[stage_id]
			if str(info.get("status", "")) != "active":
				continue
			var deadline_at := float(info.get("deadline_at", 0.0))
			if deadline_at > 0.0 and float(d.era_elapsed) >= deadline_at:
				failures.append({"order_id": str(order_id), "stage_id": str(stage_id)})
				fail_stage(d, str(order_id), str(stage_id), "逾期")
	return failures


func close_orders_for_era(d, era_index: int) -> int:
	var closed := 0
	for order_id in order_state.keys():
		var state: Dictionary = order_state[order_id]
		if str(state.get("status", "")) != "active":
			continue
		var def := order_def(str(order_id))
		if int(def.get("era", -1)) != era_index:
			continue
		var stages: Dictionary = state.get("stages", {})
		for stage_id in state.get("included", []):
			var info: Dictionary = stages[stage_id]
			if str(info.get("status", "")) == "active":
				info["status"] = "failed"
				info["fail_reason"] = "时代更迭"
				info["deadline_at"] = 0.0
				if d and d.has_method("_cancel_event_job"):
					d._cancel_event_job(str(order_id), str(stage_id))
			elif str(info.get("status", "")) == "locked":
				info["status"] = "failed"
				info["fail_reason"] = "时代更迭"
			stages[stage_id] = info
		state["stages"] = stages
		state["status"] = "failed"
		order_state[order_id] = state
		add_log(era_index, "时代更迭，特贡中止：%s" % str(def.get("title", order_id)))
		closed += 1
	if closed > 0 and d and d.has_method("_show_notice"):
		d._show_notice("时代更迭：%d 项未竟特贡随前朝中止。" % closed, Color("e4b0a2"))
	return closed


# ---------------------------------------------------------------------------
# 效果与选项
# ---------------------------------------------------------------------------

func apply_effects(d, effects: Dictionary, _reason: String = "") -> String:
	var parts: Array[String] = []
	if effects.has("silver"):
		var delta := float(effects.silver)
		d.silver += delta
		parts.append("库银 %s%d 两" % ["+" if delta >= 0.0 else "", roundi(delta)])
	if effects.has("court"):
		var before := float(d.court_performance)
		d.court_performance = clampf(before + float(effects.court), 0.0, 100.0)
		var applied := roundi(float(d.court_performance) - before)
		if applied != 0:
			parts.append("考成 %s%d" % ["+" if applied >= 0 else "", applied])
	if effects.has("prestige"):
		var before_prestige := float(d.ritual_reputation)
		d.ritual_reputation = maxf(0.0, before_prestige + float(effects.prestige))
		var applied_prestige := roundi(float(d.ritual_reputation) - before_prestige)
		if applied_prestige != 0:
			parts.append("礼序 %s%d" % ["+" if applied_prestige >= 0 else "", applied_prestige])
	if effects.has("artisans"):
		var before_artisans := int(d.artisans)
		d.artisans = maxi(1, before_artisans + int(effects.artisans))
		d.assigned_artisans = mini(int(d.assigned_artisans), int(d.artisans))
		var applied_artisans := int(d.artisans) - before_artisans
		if applied_artisans != 0:
			parts.append("匠人 %s%d" % ["+" if applied_artisans >= 0 else "", applied_artisans])
	if effects.has("debuff"):
		var seconds := float(effects.debuff)
		d.debuff_time = maxf(float(d.debuff_time), seconds)
		if seconds > 0.0:
			parts.append("匠人疲劳 %d 秒" % roundi(seconds))
	if effects.has("debuff_next_era"):
		var seconds_next := float(effects.debuff_next_era)
		next_era_debuff = maxf(next_era_debuff, seconds_next)
		if seconds_next > 0.0:
			parts.append("入下朝后匠人疲劳 %d 秒" % roundi(seconds_next))
	if effects.has("warehouse"):
		var stock: Dictionary = d.warehouse
		var changes: Dictionary = effects.warehouse
		for item_id in changes.keys():
			var key := str(item_id)
			var delta_item := int(changes[item_id])
			var before_item := int(stock.get(key, 0))
			stock[key] = maxi(0, before_item + delta_item)
			var applied_item := int(stock[key]) - before_item
			if applied_item != 0:
				parts.append("%s %s%d" % [str(d._resource_name(key)), "+" if applied_item >= 0 else "", applied_item])
	for flag in effects.get("flags", []):
		set_flag(str(flag))
	for unlock in effects.get("achievements", []):
		achievements[str(unlock)] = true
	return "、".join(parts)


func apply_option(d, option: Dictionary, target_era: int) -> String:
	var summary := ""
	if option.has("effects") and option.effects is Dictionary:
		summary = apply_effects(d, option.effects as Dictionary)
	if option.has("next_era_effects") and option.next_era_effects is Dictionary:
		pending_next_era_effects.append((option.next_era_effects as Dictionary).duplicate(true))
	if option.has("activate_order"):
		var stages: Array = option.get("stages", []) if option.get("stages", []) is Array else []
		activate_order(d, str(option.activate_order), stages)
	if option.has("legacy"):
		add_legacy(target_era, str(option.legacy))
	return summary


func apply_pending_next_era(d, era_index: int) -> String:
	var parts: Array[String] = []
	if next_era_debuff > 0.0:
		d.debuff_time = maxf(float(d.debuff_time), next_era_debuff)
		parts.append("匠人疲劳 %d 秒" % roundi(next_era_debuff))
		next_era_debuff = 0.0
	for effects in pending_next_era_effects:
		if effects is Dictionary:
			var text := apply_effects(d, effects as Dictionary)
			if text != "":
				parts.append(text)
	pending_next_era_effects.clear()
	if not parts.is_empty():
		add_log(era_index, "前朝余波：%s" % "、".join(parts))
	return "、".join(parts)


# ---------------------------------------------------------------------------
# 文本摘要
# ---------------------------------------------------------------------------

func effect_summary(effects: Dictionary) -> String:
	var parts: Array[String] = []
	if effects.has("silver"):
		parts.append("库银 %s%d 两" % ["+" if float(effects.silver) >= 0.0 else "", roundi(float(effects.silver))])
	if effects.has("court"):
		parts.append("考成 %s%d" % ["+" if float(effects.court) >= 0.0 else "", roundi(float(effects.court))])
	if effects.has("prestige"):
		parts.append("礼序 %s%d" % ["+" if float(effects.prestige) >= 0.0 else "", roundi(float(effects.prestige))])
	if effects.has("artisans"):
		parts.append("匠人 %s%d" % ["+" if int(effects.artisans) >= 0 else "", int(effects.artisans)])
	if effects.has("debuff"):
		parts.append("匠人疲劳 %d 秒" % roundi(float(effects.debuff)))
	if effects.has("debuff_next_era"):
		parts.append("入下朝后匠人疲劳 %d 秒" % roundi(float(effects.debuff_next_era)))
	if effects.has("warehouse"):
		for item_id in effects.warehouse.keys():
			parts.append("%s %+d" % [str(item_id), int(effects.warehouse[item_id])])
	return "、".join(parts)


func stage_requirements_text(d, stage: Dictionary) -> String:
	var mode := str(stage.get("mode", "stock"))
	var parts: Array[String] = []
	if mode == "stock":
		var requires: Dictionary = stage.get("requires", {})
		for item_id in requires.keys():
			parts.append("%s ×%d（库存 %d）" % [str(d._resource_name(str(item_id))), int(requires[item_id]), int(d.warehouse.get(str(item_id), 0))])
		if float(stage.get("min_quality", 0.0)) > 0.0:
			parts.append("品质 ≥%d（当前 %d）" % [int(stage.min_quality), roundi(float(d.quality_current))])
	elif mode == "craft":
		var cost: Dictionary = stage.get("cost", {})
		if cost.has("silver"):
			parts.append("库银 %d 两（现有 %d）" % [roundi(float(cost.silver)), roundi(float(d.silver))])
		if cost.has("gold_thread"):
			parts.append("金线 ×%d（库存 %d）" % [int(cost.gold_thread), int(d.warehouse.get("gold_thread", 0))])
		if cost.has("raw_silk"):
			parts.append("生丝 ×%d（库存 %d）" % [int(cost.raw_silk), int(d.warehouse.get("raw_silk", 0))])
	else:
		var design: Dictionary = stage.get("design", {})
		if design.has("shape_id"):
			parts.append("形制：%s" % str(d.call("_form_name", {"form": str(design.shape_id)})))
		if design.has("identity"):
			parts.append("身份：%s" % str(design.identity))
		if design.has("rank") and int(design.rank) > 0:
			parts.append("%d 品" % int(design.rank))
		if design.has("color_id"):
			parts.append("颜色：%s" % str(d._resource_name(str(design.color_id))))
		if design.has("badge"):
			parts.append("补子：%s" % str(design.badge))
		if design.has("headwear"):
			parts.append("冠帽：%s" % str(design.headwear))
		if design.has("material_id"):
			parts.append("袍料：%s" % str(d._resource_name(str(design.material_id))))
		if bool(design.get("gold_thread", false)):
			parts.append("须织金线")
		if float(design.get("min_quality", 0.0)) > 0.0:
			parts.append("品质 ≥%d（当前 %d）" % [int(design.min_quality), roundi(float(d.quality_current))])
	return "；".join(parts)


func stage_reward_text(stage: Dictionary) -> String:
	return effect_summary(stage.get("reward", {}))


func can_deliver_stock(d, stage: Dictionary) -> Dictionary:
	var requires: Dictionary = stage.get("requires", {})
	var missing: Array[String] = []
	for item_id in requires.keys():
		var key := str(item_id)
		var need := int(requires[item_id])
		var have := int(d.warehouse.get(key, 0))
		if have < need:
			missing.append("%s 需 %d（现有 %d）" % [str(d._resource_name(key)), need, have])
	var min_quality := float(stage.get("min_quality", 0.0))
	if min_quality > 0.0 and float(d.quality_current) < min_quality:
		missing.append("品质需 ≥%d（当前 %d）" % [int(min_quality), roundi(float(d.quality_current))])
	if not missing.is_empty():
		return {"ok": false, "reason": "尚不能交付：" + "；".join(missing)}
	return {"ok": true, "reason": ""}


func deliver_stock_stage(d, order_id: String, stage_id: String) -> bool:
	var stage := stage_def(order_id, stage_id)
	if stage.is_empty():
		return false
	var info := stage_state(order_id, stage_id)
	if str(info.get("status", "")) != "active":
		return false
	var check := can_deliver_stock(d, stage)
	if not bool(check.ok):
		if d and d.has_method("_show_notice"):
			d._show_notice(str(check.reason), Color("e4b0a2"))
		return false
	var requires: Dictionary = stage.get("requires", {})
	for item_id in requires.keys():
		var key := str(item_id)
		d.warehouse[key] = maxi(0, int(d.warehouse.get(key, 0)) - int(requires[item_id]))
	return complete_stage(d, order_id, stage_id)


func can_deliver_craft(d, stage: Dictionary) -> Dictionary:
	var cost: Dictionary = stage.get("cost", {})
	var missing: Array[String] = []
	if cost.has("silver") and float(d.silver) < float(cost.silver):
		missing.append("库银需 %d（现有 %d）" % [roundi(float(cost.silver)), roundi(float(d.silver))])
	if cost.has("gold_thread") and int(d.warehouse.get("gold_thread", 0)) < int(cost.gold_thread):
		missing.append("金线需 %d（现有 %d）" % [int(cost.gold_thread), int(d.warehouse.get("gold_thread", 0))])
	if cost.has("raw_silk") and int(d.warehouse.get("raw_silk", 0)) < int(cost.raw_silk):
		missing.append("生丝需 %d（现有 %d）" % [int(cost.raw_silk), int(d.warehouse.get("raw_silk", 0))])
	if not missing.is_empty():
		return {"ok": false, "reason": "尚不能备办：" + "；".join(missing)}
	return {"ok": true, "reason": ""}


func deliver_craft_stage(d, order_id: String, stage_id: String) -> bool:
	var stage := stage_def(order_id, stage_id)
	if stage.is_empty():
		return false
	var info := stage_state(order_id, stage_id)
	if str(info.get("status", "")) != "active":
		return false
	var check := can_deliver_craft(d, stage)
	if not bool(check.ok):
		if d and d.has_method("_show_notice"):
			d._show_notice(str(check.reason), Color("e4b0a2"))
		return false
	var cost: Dictionary = stage.get("cost", {})
	if cost.has("silver"):
		d.silver -= float(cost.silver)
	if cost.has("gold_thread"):
		d.warehouse["gold_thread"] = maxi(0, int(d.warehouse.get("gold_thread", 0)) - int(cost.gold_thread))
	if cost.has("raw_silk"):
		d.warehouse["raw_silk"] = maxi(0, int(d.warehouse.get("raw_silk", 0)) - int(cost.raw_silk))
	return complete_stage(d, order_id, stage_id)


func complete_design_stage(d, order_id: String, stage_id: String) -> bool:
	return complete_stage(d, order_id, stage_id)


func stage_deadline_text(d, stage_id: String, order_id: String) -> String:
	var info := stage_state(order_id, stage_id)
	if info.is_empty():
		return ""
	var status := str(info.get("status", ""))
	if status == "completed":
		return "已完成"
	if status == "failed":
		return "失败：%s" % str(info.get("fail_reason", "未成"))
	if status == "locked":
		return "待前序完成"
	var deadline_at := float(info.get("deadline_at", 0.0))
	if deadline_at <= 0.0:
		return "进行中"
	var remaining := maxf(0.0, deadline_at - float(d.era_elapsed))
	return "剩余 %d 秒" % ceili(remaining)
