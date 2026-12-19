extends Node

## 存档管理：自动存档、手动槽位与内置演示存档。
## 游戏状态由 Grid9x9Demo.capture_save_state()/apply_save_state() 负责。

const SAVE_DIR := "user://saves"
const DEMO_DIR := "res://data/demo_saves"
const SLOT_ORDER := ["auto", "slot_1", "slot_2", "slot_3"]
const SLOT_LABELS := {"auto": "自动存档", "slot_1": "存档一", "slot_2": "存档二", "slot_3": "存档三"}
const SCHEMA_VERSION := 1

var pending_load: Dictionary = {}
var pending_demo: bool = false
var skip_prologue_first_page := false
var last_save_message := ""
# 默认写入 user://saves；自测可指向独立的临时目录，避免触碰玩家存档。
var save_dir := SAVE_DIR


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(save_dir)


func _slot_path(slot: String) -> String:
	return "%s/%s.json" % [save_dir, slot]


func save_game(game, slot: String = "auto", meta: Dictionary = {}) -> Dictionary:
	if game == null or not game.has_method("capture_save_state") or game.demo_session:
		return {}
	DirAccess.make_dir_recursive_absolute(save_dir)
	var state: Dictionary = game.capture_save_state()
	var payload := {
		"schema": SCHEMA_VERSION,
		"meta": _build_meta(game, state, slot, meta),
		"state": _encode(state),
	}
	var path := _slot_path(slot)
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		last_save_message = "无法写入存档：" + path
		return {}
	var written := file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	var ok := written and file.get_error() == OK
	file.close()
	if not ok or DirAccess.rename_absolute(temp, path) != OK:
		DirAccess.remove_absolute(temp)
		last_save_message = "保存失败，原有进度未改变。"
		return {}
	last_save_message = "已保存至「%s」" % String(SLOT_LABELS.get(slot, slot))
	return payload


func _build_meta(game, state: Dictionary, slot: String, extra: Dictionary) -> Dictionary:
	var meta := {
		"slot": slot,
		"grid_size": int(state.get("grid_size", 9)),
		"label": String(SLOT_LABELS.get(slot, slot)),
		"era_index": int(state.get("era_index", 0)),
		"era_short": String(game.ERAS[int(state.get("era_index", 0))].short) if game != null else "永乐",
		"era_name": String(game.ERAS[int(state.get("era_index", 0))].name) if game != null else "",
		"year": int(state.get("year", 1409)),
		"season": String(state.get("season_name", "春")),
		"season_count": int(state.get("season_count", 1)),
		"silver": int(round(float(state.get("silver", 0.0)))),
		"grain": int(round(float(state.get("grain", 0.0)))),
		"artisans": int(state.get("artisans", 0)),
		"court_exam": int(round(float(state.get("court_exam", 0.0)))),
		"timestamp": Time.get_datetime_string_from_system(false, true),
		"unix": int(Time.get_unix_time_from_system()),
	}
	for key in extra.keys():
		meta[key] = extra[key]
	return meta


func read_payload(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		var payload := parsed as Dictionary
		var state = payload.get("state")
		if not state is Dictionary or state.is_empty() or not payload.get("meta") is Dictionary:
			return {}
		if int(state.get("grid_size", 9)) not in [9, 24] or int(payload.get("schema", 1)) != SCHEMA_VERSION:
			return {}
		payload["state"] = _decode(state)
		return payload
	return {}


func _encode(value: Variant) -> Variant:
	if value is Color:
		var c := value as Color
		return {"__type": "Color", "v": [c.r, c.g, c.b, c.a]}
	if value is Vector2i:
		var v := value as Vector2i
		return {"__type": "Vector2i", "v": [v.x, v.y]}
	if value is Vector2:
		var v := value as Vector2
		return {"__type": "Vector2", "v": [v.x, v.y]}
	if value is Vector3:
		var v := value as Vector3
		return {"__type": "Vector3", "v": [v.x, v.y, v.z]}
	if value is Dictionary:
		var out := {}
		for key in value.keys():
			out[String(key)] = _encode(value[key])
		return out
	if value is Array:
		var out := []
		for item in value:
			out.append(_encode(item))
		return out
	return value


func _decode(value: Variant) -> Variant:
	if value is Dictionary:
		var dict := value as Dictionary
		if dict.has("__type") and dict.has("v"):
			var arr: Array = dict["v"]
			match String(dict["__type"]):
				"Color":
					if arr.size() >= 4:
						return Color(float(arr[0]), float(arr[1]), float(arr[2]), float(arr[3]))
				"Vector2i":
					if arr.size() >= 2:
						return Vector2i(int(arr[0]), int(arr[1]))
				"Vector2":
					if arr.size() >= 2:
						return Vector2(float(arr[0]), float(arr[1]))
				"Vector3":
					if arr.size() >= 3:
						return Vector3(float(arr[0]), float(arr[1]), float(arr[2]))
		var out := {}
		for key in dict.keys():
			out[key] = _decode(dict[key])
		return out
	if value is Array:
		var out := []
		for item in value:
			out.append(_decode(item))
		return out
	return value


func load_slot(slot: String) -> Dictionary:
	return read_payload(_slot_path(slot))


func slot_exists(slot: String) -> bool:
	return FileAccess.file_exists(_slot_path(slot))


func delete_slot(slot: String) -> void:
	if slot_exists(slot):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_slot_path(slot)))


func list_saves() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in SLOT_ORDER:
		var path := _slot_path(slot)
		var payload := read_payload(path)
		var meta: Dictionary = payload.get("meta", {})
		if meta.is_empty():
			meta = {"slot": slot, "label": String(SLOT_LABELS.get(slot, slot))}
		meta["slot"] = slot
		meta["label"] = String(SLOT_LABELS.get(slot, slot))
		meta["exists"] = not payload.is_empty()
		result.append(meta)
	return result


func list_demo_saves() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var dir := DirAccess.open(DEMO_DIR)
	if dir == null:
		return result
	var names: Array[String] = []
	for file_name in dir.get_files():
		if file_name.ends_with(".json"):
			names.append(file_name)
	names.sort()
	for file_name in names:
		var payload := read_payload("%s/%s" % [DEMO_DIR, file_name])
		if payload.is_empty():
			continue
		var meta: Dictionary = payload.get("meta", {})
		meta["demo_id"] = file_name.get_basename()
		meta["exists"] = true
		result.append(meta)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("era_index", 0)) < int(b.get("era_index", 0))
	)
	return result


func load_demo(demo_id: String) -> Dictionary:
	return read_payload("%s/%s.json" % [DEMO_DIR, demo_id])


func set_pending_load(payload: Dictionary, demo := false) -> void:
	pending_load = payload.duplicate(true)
	pending_demo = demo


func consume_pending_load() -> Dictionary:
	var payload := pending_load
	pending_load = {}
	pending_demo = false
	return payload


func has_pending_load() -> bool:
	return not pending_load.is_empty()


func write_demo_payload(demo_id: String, payload: Dictionary) -> bool:
	var dir_path := ProjectSettings.globalize_path(DEMO_DIR)
	DirAccess.make_dir_recursive_absolute(dir_path)
	var path := "%s/%s.json" % [DEMO_DIR, demo_id]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true

func scene_for_grid(side: int) -> String:
	return "res://scenes/Grid24x24.tscn" if side == 24 else "res://scenes/Grid9x9Demo.tscn"
