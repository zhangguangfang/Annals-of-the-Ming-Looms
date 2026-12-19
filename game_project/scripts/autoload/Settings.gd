extends Node

## 全局设置：音量、画面、镜头与界面选项。
## 主界面设置页与游戏内共用，写入 user://settings.cfg。

signal changed

const CONFIG_PATH := "user://settings.cfg"
const RESOLUTIONS := ["1280x720", "1440x810", "1600x900", "1920x1080", "2560x1440"]
const WINDOW_MODES := ["window", "fullscreen", "borderless"]
const QUALITY_NAMES := ["精致", "均衡", "流畅"]
const AUTO_SAVE_NAMES := ["关闭", "每季", "每年", "每三年"]

const DEFAULTS := {
	"master_volume": 80.0,
	"music_volume": 100.0,
	"sfx_volume": 100.0,
	"resolution": "1440x810",
	"window_mode": "window",
	"ui_scale": 1.0,
	"quality_preset": 1,
	"camera_max_zoom": 40.0,
	"camera_move_speed": 1.0,
	"camera_rotate_speed": 1.0,
	"invert_zoom": false,
	"edge_scroll": false,
	"auto_save_interval": 1,
	"show_water_bonus": true,
	"show_building_names": true,
	"show_street_people": true,
	"build_scroll_anim": true,
	"show_hint_panel": true,
}

var data: Dictionary = {}
var _applying := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	load_settings()
	apply_audio()
	call_deferred("apply_display", false)
	call_deferred("apply_ui_scale")


func _ensure_audio_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func load_settings() -> void:
	data = DEFAULTS.duplicate(true)
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		for key in DEFAULTS.keys():
			if cfg.has_section_key("settings", key):
				data[key] = cfg.get_value("settings", key)
	# 防止旧配置或手改配置出现非法值。
	if not RESOLUTIONS.has(String(data.get("resolution", "1440x810"))):
		data["resolution"] = "1440x810"
	if not WINDOW_MODES.has(String(data.get("window_mode", "window"))):
		data["window_mode"] = "window"
	data["quality_preset"] = clampi(int(data.get("quality_preset", 1)), 0, 2)
	data["auto_save_interval"] = clampi(int(data.get("auto_save_interval", 1)), 0, 3)
	data["ui_scale"] = clampf(float(data.get("ui_scale", 1.0)), 0.85, 1.1)
	data["camera_max_zoom"] = clampf(float(data.get("camera_max_zoom", 40.0)), 14.0, 40.0)
	data["camera_move_speed"] = clampf(float(data.get("camera_move_speed", 1.0)), 0.4, 2.2)
	data["camera_rotate_speed"] = clampf(float(data.get("camera_rotate_speed", 1.0)), 0.4, 2.2)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for key in DEFAULTS.keys():
		cfg.set_value("settings", key, data.get(key, DEFAULTS[key]))
	cfg.save(CONFIG_PATH)


func get_value(key: String) -> Variant:
	return data.get(key, DEFAULTS.get(key))


func set_value(key: String, value: Variant, apply := true) -> void:
	if not DEFAULTS.has(key):
		return
	if data.get(key) == value:
		return
	data[key] = value
	save_settings()
	if apply:
		_apply_key(key)
	changed.emit()


func reset_defaults() -> void:
	data = DEFAULTS.duplicate(true)
	save_settings()
	apply_audio()
	apply_display(true)
	apply_ui_scale()
	changed.emit()


func _apply_key(key: String) -> void:
	match key:
		"master_volume", "music_volume", "sfx_volume":
			apply_audio()
		"resolution", "window_mode":
			apply_display(true)
		"ui_scale":
			apply_ui_scale()
		"quality_preset":
			pass


func apply_audio() -> void:
	var master := clampf(float(data.get("master_volume", 80.0)), 0.0, 100.0)
	var music := clampf(float(data.get("music_volume", 100.0)), 0.0, 100.0)
	var sfx := clampf(float(data.get("sfx_volume", 100.0)), 0.0, 100.0)
	_set_bus_volume("Master", master)
	_set_bus_volume("Music", music)
	_set_bus_volume("SFX", sfx)


func _set_bus_volume(bus_name: String, percent: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, percent <= 0.01)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(percent / 100.0, 0.0001)))


func apply_display(force := true) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not force:
		for arg in OS.get_cmdline_args():
			if String(arg).begins_with("--resolution") or String(arg) == "--fullscreen" or String(arg) == "--windowed":
				return
	var parts := String(data.get("resolution", "1440x810")).split("x")
	if parts.size() == 2:
		var size := Vector2i(int(parts[0]), int(parts[1]))
		if size.x > 0 and size.y > 0:
			DisplayServer.window_set_size(size)
	var mode := String(data.get("window_mode", "window"))
	match mode:
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		"borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)


func apply_ui_scale() -> void:
	if _applying:
		return
	_applying = true
	var win := get_window()
	if win != null:
		win.content_scale_factor = clampf(float(data.get("ui_scale", 1.0)), 0.85, 1.1)
	_applying = false


func resolution_label() -> String:
	return String(data.get("resolution", "1440x810")).replace("x", " × ")


func window_mode_label() -> String:
	return {"window": "窗口", "fullscreen": "全屏", "borderless": "无边框窗口"}.get(String(data.get("window_mode", "window")), "窗口")


func quality_label() -> String:
	return QUALITY_NAMES[clampi(int(data.get("quality_preset", 1)), 0, 2)]


func auto_save_label() -> String:
	return AUTO_SAVE_NAMES[clampi(int(data.get("auto_save_interval", 1)), 0, 3)]
