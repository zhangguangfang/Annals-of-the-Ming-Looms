extends Node3D
class_name MingZhizaoDemo

const SPEC_FILE := "res://data/grid_map_spec.json"
const CONFIG_FILE := "res://data/ming_config.json"
const RULES_FILE := "res://data/ming_rules_reference_v11.json"
const ORDER_SAMPLES_FILE := "res://data/order_samples_v1.json"
const KIT_FILE := "res://exports/Fuyue_GridCity_BuildingKit.glb"
const GARMENT_PANEL_FILE := "res://scripts/ui/v11_demo/GarmentDesignPanel.gd"
const TILE_MATERIAL := preload("res://Fuyue_City/Art/Paper.gdshader")

const GRID_N := 24
const CELL_M := 7.0
const BUILD_Y := 11.18
const MAP_HALF := GRID_N * CELL_M * 0.5
const WATER_ROW := 12
const BRIDGE_COLS := [5, 11, 12, 18]
const OFFICE_CELLS := [Vector2i(11, 2), Vector2i(12, 2), Vector2i(11, 3), Vector2i(12, 3)]

const ERA_DATA := [
	{"id": "yongle", "label": "永乐 · 礼制重建", "year": 1409, "duration": 360.0, "seconds_per_year": 24.0, "quality": 70.0, "tint": Color(0.82, 0.91, 0.78)},
	{"id": "hongzhi", "label": "弘治 · 务本崇俭", "year": 1488, "duration": 360.0, "seconds_per_year": 20.0, "quality": 75.0, "tint": Color(0.94, 0.78, 0.58)},
	{"id": "wanli", "label": "万历 · 奢华与财政", "year": 1573, "duration": 420.0, "seconds_per_year": 46.6667, "quality": 80.0, "tint": Color(0.98, 0.80, 0.48)},
]

const RESOURCE_NAMES := {
	"grain": "粮食", "cotton": "棉花", "ramie": "苎麻", "plant_dye": "草木染料", "silkworm_cocoons": "蚕茧", "gold_thread": "金线",
	"cotton_yarn": "棉纱", "ramie_yarn": "麻纱", "cotton_cloth": "棉布", "ramie_cloth": "苎麻布", "colored_cloth": "草木染彩布",
	"raw_silk": "生丝", "robe_fabric": "袍料", "robe_fabric_official_blue": "官青袍料", "official_blue": "官青", "official_green": "官绿", "qing_liaolan": "官青", "fei_qiancao": "绯红", "vermilion": "绯红", "juchen": "鞠尘", "plain": "素色", "xuan": "玄色", "black": "玄色", "badge": "官补", "gold_badge": "织金补", "brocade_robe_fabric": "妆花袍料", "gold_brocade_robe_fabric": "织金袍料", "garment": "待交成衣", "colored_gauze": "彩丝罗"
}

const BUILDING_ALIASES := {
	"waterwheel": ["waterwheel", "baifu"], "residence": ["residence", "artisan_courtyard"],
	"farm": ["farm", "raw_material_farm"], "silk_wash": ["silk_wash", "silk_refining_workshop"],
	"dye_workshop": ["dye_workshop", "plant_dye_workshop"], "loom": ["loom", "loom_workshop"],
	"jacquard_loom": ["jacquard_loom", "flower_loom_upgrade"],
	"embroidery_tailor": ["embroidery_tailor", "garment_workshop"], "silk_market": ["silk_market", "market"]
}

var spec: Dictionary = {}
var config: Dictionary = {}
var rules: Dictionary = {}
var order_samples: Dictionary = {}
var practice_order: Dictionary = {}
var first_official_sample: Dictionary = {}
var womens_sample: Dictionary = {}
var first_civilian_sample: Dictionary = {}
var grid_size := GRID_N
var cell_size := CELL_M
var build_y := BUILD_Y
var building_types: Dictionary = {}
var palette_order: Array = []
var occupied: Dictionary = {}
var kit_templates: Dictionary = {}
var kit_library: Node3D
var water_glow_root: Node3D
var building_root: Node3D
var terrain_root: Node3D
var camera: Camera3D
var world_environment: WorldEnvironment
var sun: DirectionalLight3D
var hover_mark: MeshInstance3D
var selected_type := "farm"
var selected_rotation := 0
var mouse_pan := false
var last_mouse := Vector2.ZERO
var camera_target := Vector3(0.0, BUILD_Y + 2.0, -28.0)
var camera_distance := 46.0
var camera_pitch := 0.64
var camera_yaw := 0.0

var silver := 180.0
var artisans := 4
var assigned_artisans := 0
var court_performance := 65.0
var ritual_reputation := 0.0
var warehouse: Dictionary = {}
var era_index := 0
var era_elapsed := 0.0
var year_progress := 0.0
var run_elapsed := 0.0
var time_speed := 1.0
var paused := false
var ledger := preload("res://scripts/EraLedger.gd").new()
var chronicle := preload("res://scripts/EraChronicle.gd").new()
var ledger_button: Button
var event_button: Button
var event_dialog: ColorRect
var event_board_overlay: ColorRect
var event_queue: Array = []
var current_event: Dictionary = {}
var event_design_context: Dictionary = {}
var transition_target := -1
var transition_legacy := ""
var transition_legacy_timer := 0.0
var preview_banner: PanelContainer
var preview_banner_label: Label
var preview_text: Label
var flood_dialog: ColorRect
var flood_choice := ""
var flood_legacy := ""
var current_phase := 1
var debuff_time := 0.0
var total_courtyards := 0
var civilian_order_index := 0
var selected_farm_crop := "cotton"
var civilian_design: Dictionary = {}
var garment_job_remaining := -1.0
var garment_job_route := ""
var garment_job_order: Dictionary = {}
var garment_job_design: Dictionary = {}
var garment_job_material := ""
var design_route := "civilian"
var official_remaining := 360.0
var official_accepted := false
var official_failed := false
var official_complete := false
var practice_complete := false
var civilian_order_accepted := false
var sample_civilian_complete := false
var urgent_beep_played := false
var active_official_order: Dictionary = {}
var active_civilian_order: Dictionary = {}
var last_notice := ""
var notice_timer := 0.0
var quality_current := 60.0

var ui_layer: CanvasLayer
var header_metrics: Label
var era_text: Label
var clock_text: Label
var phase_text: Label
var warehouse_text: Label
var task_text: Label
var task_progress: ProgressBar
var task_panel: PanelContainer
var status_text: Label
var selection_text: Label
var order_text: Label
var build_buttons: Dictionary = {}
var practice_order_button: Button
var official_order_button: Button
var civilian_order_button: Button
var main_panel: Control
var design_panel: Control
var design_panel_script: Script
var notice_label: Label
var notice_panel: PanelContainer
var urgency_tween: Tween
var urgent_sound: AudioStreamPlayer
const Resident := preload("res://scripts/MingResident.gd")
const MasterSystemScript := preload("res://scripts/MasterCraftsmanSystem.gd")
const MasterPanelScript := preload("res://scripts/ui/v11_demo/MasterCraftsmanPanel.gd")
const CompendiumSystemScript := preload("res://scripts/GarmentCompendiumSystem.gd")
const CompendiumPanelScript := preload("res://scripts/ui/v11_demo/GarmentCompendiumPanel.gd")
const OfficialReceiptScript := preload("res://scripts/ui/v11_demo/OfficialReceiptPanel.gd")
const TutorialPanelScript := preload("res://scripts/ui/v11_demo/TutorialPanel.gd")
const DEFAULT_RESIDENT_NAMES_FILE := "user://ming_chronicle_resident_names.json"
var resident_names_path := DEFAULT_RESIDENT_NAMES_FILE
var residents: Array[Resident] = []
var master_system: MasterSystemScript
var master_panel: MasterPanelScript
var master_panel_button: Button
var compendium_system: CompendiumSystemScript
var compendium_panel: CompendiumPanelScript
var compendium_button: Button
var official_receipt_panel: OfficialReceiptScript
var last_official_receipt: Dictionary = {}
var tutorial_panel: TutorialPanelScript
var tutorial_button: Button
var _opening_pending := true
var _tutorial_was_paused := false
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
var resident_master_button: Button


func _ready() -> void:
	_load_data()
	_init_economy()
	compendium_system = CompendiumSystemScript.new()
	_build_world()
	_build_ui()
	_add_residents()
	_set_era(0, false)
	_update_water_glow()
	_update_hud()
	_update_camera()
	_open_tutorial()


func set_compendium_storage_path(path: String) -> void:
	if compendium_system != null:
		compendium_system.set_storage_path(path, true)
		_refresh_compendium_panel()
		_update_hud()


func _add_residents() -> void:
	residents = [
		Resident.new("official", "沈廷仪", 43, "工部侍郎", -1.65, 4, 1),
		Resident.new("farmer", "陆阿福", 29, "棉农", -4.95, 8, 1),
		Resident.new("merchant", "陆怀商", 46, "商行掌柜", 1.65, 7, 1),
		Resident.new("weaver", "周守仁", 54, "老织工", 4.95, 6, 1),
		Resident.new("scholar", "谢知远", 23, "书生", -4.95, 5, 1),
		Resident.new("woman", "吴蕙娘", 34, "卖花娘", 4.95, 9, 1),
		Resident.new("courtesan", "苏月棠", 26, "歌妓", -1.65, 9, 1),
		Resident.new("porter", "何顺", 31, "脚夫", 1.65, 10, 1),
		Resident.new("weaver", "沈素娘", 36, "苏州绣娘", -4.95, 14, 1, true),
		Resident.new("merchant", "方万和", 48, "布商", -1.65, 17, -1, true),
		Resident.new("official", "许文修", 51, "工部尚书", 1.65, 20, -1, true),
		Resident.new("farmer", "顾清和", 49, "染坊师傅", 4.95, 22, -1, true),
		Resident.new("scholar", "罗景明", 28, "书生", 1.65, 13, 1, true),
		Resident.new("woman", "董素秋", 42, "果贩", 4.95, 16, -1, true),
		Resident.new("courtesan", "温玉笙", 29, "乐妓", -4.95, 19, 1, true),
		Resident.new("porter", "石长庚", 39, "挑夫", -1.65, 21, -1, true),
	]
	for person in residents:
		add_child(person)
		person.position = _cell_to_world(Vector2i(11, person.row), build_y + 0.08)
		person.position.x = person.lane
		person.destination = person.position
		person.task_completed.connect(_on_resident_task_completed)
	_load_resident_names()
	master_system = MasterSystemScript.new()
	_sync_resident_master_visuals()
	resident_card = _panel(main_panel, Color("202e29"), Color("e4bc74"))
	resident_card.mouse_filter = Control.MOUSE_FILTER_STOP
	resident_card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	resident_card.gui_input.connect(_on_resident_card_gui_input)
	resident_card.mouse_entered.connect(func():
		var card_style := resident_card.get_theme_stylebox("panel") as StyleBoxFlat
		if card_style:
			card_style.border_color = Color("ffdf92")
			card_style.set_border_width_all(2)
	)
	resident_card.mouse_exited.connect(func():
		var card_style := resident_card.get_theme_stylebox("panel") as StyleBoxFlat
		if card_style:
			card_style.border_color = Color("e4bc74")
			card_style.set_border_width_all(1)
	)
	var card_box := VBoxContainer.new()
	card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_box.add_theme_constant_override("separation", 4)
	resident_card.add_child(card_box)
	resident_text = _label(card_box, "", 18, Color("ffebbf"))
	resident_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	resident_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resident_hint = _label(card_box, "点击人物或此框可修改姓名", 12, Color("b9c8a9"))
	resident_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	resident_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resident_card.hide()
	_build_resident_editor()


func _build_resident_editor() -> void:
	resident_editor = _panel(main_panel, Color(0.11, 0.16, 0.14, 0.98), Color("f0ca7c"))
	var panel_style := resident_editor.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	panel_style.set_border_width_all(2)
	panel_style.set_content_margin_all(12)
	resident_editor.add_theme_stylebox_override("panel", panel_style)
	resident_editor.custom_minimum_size = Vector2(288, 0)
	resident_editor.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	resident_editor.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	box.add_child(header)
	var title := _label(header, "修改人物姓名", 16, Color("f3d99d"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close_btn := _button(header, "×", _close_resident_editor, true)
	close_btn.custom_minimum_size = Vector2(30, 26)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	box.add_child(name_row)
	var name_label := _label(name_row, "姓名", 14, Color("eadfca"))
	name_label.custom_minimum_size.x = 38
	resident_name_input = LineEdit.new()
	resident_name_input.max_length = Resident.MAX_NAME_LENGTH
	resident_name_input.placeholder_text = "输入自定义姓名（最多%d字）" % Resident.MAX_NAME_LENGTH
	resident_name_input.select_all_on_focus = true
	resident_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resident_name_input.custom_minimum_size = Vector2(180, 34)
	resident_name_input.add_theme_font_size_override("font_size", 16)
	resident_name_input.add_theme_color_override("font_color", Color("fff3d4"))
	resident_name_input.add_theme_color_override("font_placeholder_color", Color("8f9789"))
	resident_name_input.add_theme_color_override("caret_color", Color("f3d99d"))
	var input_normal := StyleBoxFlat.new()
	input_normal.bg_color = Color("18221e")
	input_normal.border_color = Color("9b8054")
	input_normal.set_border_width_all(1)
	input_normal.set_corner_radius_all(5)
	input_normal.set_content_margin_all(6)
	var input_focus := input_normal.duplicate() as StyleBoxFlat
	input_focus.bg_color = Color("1f2d27")
	input_focus.border_color = Color("f0ca7c")
	resident_name_input.add_theme_stylebox_override("normal", input_normal)
	resident_name_input.add_theme_stylebox_override("focus", input_focus)
	resident_name_input.text_submitted.connect(func(_text: String): _confirm_resident_rename())
	resident_name_input.gui_input.connect(func(event: InputEvent):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_close_resident_editor()
			resident_name_input.accept_event()
	)
	resident_name_input.text_changed.connect(func(_text: String):
		if resident_error_label:
			resident_error_label.hide()
	)
	name_row.add_child(resident_name_input)

	resident_error_label = _label(box, "", 12, Color("f0a396"))
	resident_error_label.hide()

	var locked_card := _panel(box, Color(0.08, 0.12, 0.10, 0.92), Color("5f543e"))
	var locked_box := VBoxContainer.new()
	locked_box.add_theme_constant_override("separation", 3)
	locked_card.add_child(locked_box)
	resident_locked_meta = _label(locked_box, "", 14, Color("dcd2ba"))
	_label(locked_box, "职业与年龄由身份固定，不可修改", 12, Color("99a896"))

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	box.add_child(actions)
	var save_btn := _button(actions, "保存", func(): _confirm_resident_rename(), true)
	save_btn.custom_minimum_size = Vector2(78, 32)
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resident_reset_button = _button(actions, "恢复原名", _reset_editing_resident_name, true)
	resident_reset_button.custom_minimum_size = Vector2(88, 32)
	var cancel_btn := _button(actions, "取消", _close_resident_editor, true)
	cancel_btn.custom_minimum_size = Vector2(68, 32)
	resident_master_button = _button(box, "进入名匠堂（培养 · 师徒 · 匠首）", func():
		_close_resident_editor()
		_open_master_panel()
	)
	resident_master_button.hide()
	resident_editor.hide()


func _on_resident_card_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if hovered_resident != null:
			_open_resident_editor(hovered_resident)
			resident_card.accept_event()


func _open_resident_editor(person: Resident) -> void:
	if person == null or not is_instance_valid(resident_editor):
		return
	if design_panel and design_panel.visible:
		return
	if master_panel and master_panel.visible:
		return
	if compendium_panel and compendium_panel.visible:
		return
	editing_resident = person
	hovered_resident = person
	if resident_card:
		resident_card.hide()
	if hover_mark:
		hover_mark.hide()
	resident_name_input.text = person.display_name
	resident_locked_meta.text = "年龄：%d 岁\n%s：%s" % [person.age, person.job_title_label(), person.job]
	if not person.activity_text.is_empty():
		resident_locked_meta.text += "\n当前动态：%s" % person.activity_text
	if resident_master_button:
		var is_special := master_system != null and (not master_system.find_master_by_resident(person.resident_id).is_empty() or not master_system.find_mentor_of_resident(person.resident_id).is_empty())
		resident_master_button.visible = is_special
	resident_reset_button.disabled = not person.has_custom_name()
	resident_error_label.hide()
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
	_sync_resident_master_visuals()
	_refresh_master_panel()
	var updated_name := target.display_name
	_close_resident_editor()
	if resident_text and hovered_resident == target:
		resident_text.text = target.hover_summary()
	if updated_name != old_name:
		_show_notice("已将「%s」改名为「%s」（职业与年龄保持不变）。" % [old_name, updated_name], Color("f1ddb0"))
	return true


func _reset_editing_resident_name() -> void:
	if editing_resident == null:
		return
	var prev := editing_resident.display_name
	editing_resident.reset_name()
	_save_resident_names()
	_sync_resident_master_visuals()
	_refresh_master_panel()
	resident_name_input.text = editing_resident.display_name
	resident_reset_button.disabled = true
	resident_error_label.hide()
	resident_name_input.grab_focus()
	resident_name_input.select_all()
	if prev != editing_resident.display_name:
		_show_notice("已恢复原名「%s」。" % editing_resident.display_name, Color("d9e9c2"))


func _on_resident_task_completed(person: Node3D, building_type: String, task_label: String) -> void:
	if master_system == null or person == null:
		return
	master_system.record_resident_work(str(person.resident_id), building_type, task_label)
	_sync_resident_master_visuals()
	if master_panel and master_panel.visible:
		_refresh_master_panel()


func _sync_resident_master_visuals() -> void:
	if master_system == null:
		return
	for person in residents:
		var master := master_system.find_master_by_resident(person.resident_id)
		var is_master := not master.is_empty()
		var is_chief := is_master and not String(master.get("chief_post", "")).is_empty()
		var badge := master_system.resident_badge_text(person.resident_id, residents)
		person.set_master_highlight(is_master, is_chief, badge)


func _open_master_panel() -> void:
	_close_resident_editor()
	if is_instance_valid(compendium_panel) and compendium_panel.visible:
		compendium_panel.close_panel()
	if design_panel and design_panel.visible and design_panel.has_method("close_panel"):
		design_panel.call("close_panel")
	if not is_instance_valid(master_panel):
		return
	_refresh_master_panel()
	master_panel.open_panel()


func _open_compendium_panel(prefer_key: String = "") -> void:
	_close_resident_editor()
	if is_instance_valid(master_panel) and master_panel.visible:
		master_panel.close_panel()
	if design_panel and design_panel.visible and design_panel.has_method("close_panel"):
		design_panel.call("close_panel")
	if not is_instance_valid(compendium_panel) or compendium_system == null:
		return
	compendium_panel.refresh_view(compendium_system, prefer_key)
	compendium_panel.open_panel()


func _refresh_compendium_panel(prefer_key: String = "") -> void:
	if is_instance_valid(compendium_panel) and compendium_system != null:
		compendium_panel.refresh_view(compendium_system, prefer_key)


func _open_tutorial() -> void:
	if not is_instance_valid(tutorial_panel) or tutorial_panel.is_open():
		return
	_close_resident_editor()
	hovered_resident = null
	if resident_card:
		resident_card.hide()
	if hover_mark:
		hover_mark.hide()
	_tutorial_was_paused = paused
	paused = true
	tutorial_panel.open_tutorial()
	_update_hud()


func _on_tutorial_finished(skipped: bool) -> void:
	paused = _tutorial_was_paused
	if _opening_pending:
		_opening_pending = false
		_open_arrival_card(0, true)
	if skipped:
		_show_notice("教学已跳过；可点左侧「掌柜教习」或按 F1 随时重看。", Color("e6d6ae"))
	elif not paused:
		_show_notice("接印开局：可随时重看掌柜教习，愿大人机杼不歇。", Color("f1dba0"))
	_update_hud()


func _on_compendium_entry_renamed(entry_key: String, new_name: String) -> void:
	if compendium_system == null:
		return
	var res: Dictionary = compendium_system.rename_entry(entry_key, new_name)
	if not bool(res.get("ok", false)):
		_show_notice(String(res.get("reason", "命名保存失败。")), Color("e4b0a2"))
		return
	_refresh_compendium_panel(entry_key)
	_show_notice("《大明衣冠图鉴》已将藏品题名为「%s」。" % String(res.get("name", new_name)), Color("f1ddb0"))


func _on_compendium_entry_name_reset(entry_key: String) -> void:
	if compendium_system == null:
		return
	var res: Dictionary = compendium_system.reset_entry_name(entry_key)
	if bool(res.get("ok", false)):
		_refresh_compendium_panel(entry_key)


func _on_compendium_challenge_official(_entry_key: String) -> void:
	if is_instance_valid(compendium_panel) and compendium_panel.visible:
		compendium_panel.close_panel()
	if official_complete or official_failed:
		# 允许从图鉴再次打开官造盲样进行欣赏与比对重练
		design_route = "official"
		_open_design_panel(_official_design_seed(), active_official_order)
		_show_notice("已对照《大明衣冠图鉴》重开官造盲样工作台。", Color("f1ddb0"))
		return
	_open_office_panel()


func _current_craftsman_signature() -> String:
	if master_system == null:
		return "织造局匠户"
	var chiefs: Array[String] = []
	for item in master_system.masters:
		var post := String(item.get("chief_post", ""))
		if not post.is_empty():
			var post_label := String(MasterSystemScript.CHIEF_POSTS.get(post, {}).get("label", "匠首"))
			var mname := master_system.resident_display_name(String(item["resident_id"]), residents, String(item["fallback_name"]))
			chiefs.append("%s %s" % [post_label, mname])
	if not chiefs.is_empty():
		return " · ".join(chiefs)
	var core: Array[String] = []
	for item in master_system.masters:
		var spec := String(item.get("specialty", ""))
		if spec in ["embroidery", "weaving"]:
			core.append(master_system.resident_display_name(String(item["resident_id"]), residents, String(item["fallback_name"])))
	return "织造局匠户（%s协理）" % "、".join(core) if not core.is_empty() else "织造局匠户"


func _record_to_compendium(design: Dictionary, route: String, material_id: String, price: float, order_title: String = "", rank: int = 9, extra_meta: Dictionary = {}) -> Dictionary:
	if compendium_system == null:
		return {}
	var ctx := {
		"material_id": material_id,
		"price": price,
		"quality": float(design.get("quality", quality_current)),
		"era_label": String(_current_era().get("label", "永乐 · 礼乐初定")),
		"year": _current_year(),
		"craftsman": _current_craftsman_signature(),
		"route": route,
		"order_title": order_title,
		"rank": rank,
		"is_official_order": route == "official",
	}
	for k in extra_meta:
		ctx[k] = extra_meta[k]
	var rec: Dictionary = compendium_system.record_garment(design, ctx)
	if is_instance_valid(compendium_panel) and compendium_panel.visible:
		var entry: Dictionary = rec.get("entry", {})
		_refresh_compendium_panel(String(entry.get("key", "")))
	return rec


func _refresh_master_panel() -> void:
	if is_instance_valid(master_panel) and master_system != null:
		master_panel.refresh_view(master_system, residents, silver, String(_current_era().get("label", "")))


func _on_master_train_requested(master_id: String) -> void:
	if master_system == null:
		return
	var res := master_system.train_master(master_id, silver, residents)
	if not bool(res.get("ok", false)):
		_show_notice(String(res.get("reason", "无法培养名匠。")), Color("e4b0a2"))
		return
	silver -= float(res.get("cost", 0.0))
	_sync_resident_master_visuals()
	_refresh_master_panel()
	_update_hud()
	_show_notice(String(res.get("message", "名匠技艺精进。")), Color("f3db98"))


func _on_master_chief_toggled(master_id: String, post_id: String) -> void:
	if master_system == null:
		return
	var res := master_system.set_chief_post(master_id, post_id, residents)
	if not bool(res.get("ok", false)):
		_show_notice(String(res.get("reason", "匠首任免失败。")), Color("e4b0a2"))
		return
	_sync_resident_master_visuals()
	_refresh_master_panel()
	_update_hud()
	_show_notice(String(res.get("message", "匠首职位已调整。")), Color("f1ddb0"))


func _on_master_apprentice_selected(master_id: String, apprentice_resident_id: String) -> void:
	if master_system == null:
		return
	var res := master_system.assign_apprentice(master_id, apprentice_resident_id, residents)
	if not bool(res.get("ok", false)):
		_show_notice(String(res.get("reason", "师徒安排失败。")), Color("e4b0a2"))
		_refresh_master_panel()
		return
	_sync_resident_master_visuals()
	_refresh_master_panel()
	_show_notice(String(res.get("message", "师徒关系已更新。")), Color("d9e9c2"))


func _focus_resident_by_id(resident_id: String) -> void:
	if is_instance_valid(master_panel):
		master_panel.close_panel()
	for person in residents:
		if person.resident_id == resident_id:
			camera_target = Vector3(person.position.x, build_y + 1.5, person.position.z)
			camera_distance = 22.0
			_update_camera()
			_show_notice("寻访「%s」：%s" % [person.display_name, person.activity_text], Color("f1ddb0"))
			return


func _load_resident_names() -> void:
	if resident_names_path.is_empty() or not FileAccess.file_exists(resident_names_path):
		return
	var saved := _read_json(resident_names_path)
	if saved.is_empty():
		return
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
		push_warning("无法保存人物姓名配置：" + resident_names_path)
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
	var world_anchor := person.position + Vector3.UP * 1.7
	var pos: Vector2
	if camera.is_position_behind(world_anchor):
		pos = (view_size - popup.size) * 0.5
	else:
		var screen := camera.unproject_position(world_anchor)
		pos = screen + Vector2(18, -28)
		if pos.x > limit.x:
			pos.x = screen.x - popup.size.x - 18
	popup.position = pos.clamp(min_pos, limit)


func _cursor_in_resident_bridge(mouse: Vector2, person: Resident) -> bool:
	if not camera or person == null or not resident_card or not resident_card.visible:
		return false
	var world_anchor := person.position + Vector3.UP * 1.7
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
	var bridge := Rect2(Vector2(bridge_left, minf(screen.y - 28.0, card_rect.position.y)), Vector2(maxf(0.0, bridge_right - bridge_left), maxf(card_rect.end.y, screen.y + 28.0) - minf(screen.y - 28.0, card_rect.position.y)))
	return bridge.has_point(mouse)


func _pick_resident(mouse: Vector2) -> Resident:
	var origin := camera.project_ray_origin(mouse)
	var ray := camera.project_ray_normal(mouse)
	var nearest: Resident
	var distance := INF
	for person in residents:
		var hit := person.hit_distance(origin, ray)
		if hit < distance:
			nearest = person
			distance = hit
	return nearest


func _load_data() -> void:
	spec = _read_json(SPEC_FILE)
	config = _read_json(CONFIG_FILE)
	rules = _read_json(RULES_FILE)
	order_samples = _read_json(ORDER_SAMPLES_FILE)
	if not chronicle.load_data():
		push_warning(chronicle.load_error)
	for sample in order_samples.get("orders", []):
		if not sample is Dictionary:
			continue
		match String(sample.get("id", "")):
			"ord_practice_daopao_01": practice_order = sample.duplicate(true)
			"ord_official_first_01": first_official_sample = sample.duplicate(true)
			"ord_civil_nvzi_01": womens_sample = sample.duplicate(true)
			"ord_civil_scholar_01": first_civilian_sample = sample.duplicate(true)
	var grid: Dictionary = spec.get("grid", {})
	grid_size = int(grid.get("size", GRID_N))
	cell_size = float(grid.get("cell_m", CELL_M))
	build_y = float(grid.get("build_y", BUILD_Y))
	building_types = spec.get("building_types", {})
	palette_order = spec.get("palette_order", [])
	if palette_order.is_empty():
		palette_order = ["waterwheel", "residence", "farm", "silk_wash", "dye_workshop", "loom", "jacquard_loom", "embroidery_tailor", "silk_market"]
	if rules.is_empty():
		push_warning("冠服规则表缺失，设计台只能预览，不允许落印。")


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("缺少配置文件：" + path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed as Dictionary if parsed is Dictionary else {}


func _init_economy() -> void:
	var start: Dictionary = config.get("starting_state", {})
	silver = float(start.get("silver_taels", 180))
	artisans = int(start.get("artisan_pool", 4))
	court_performance = float(config.get("metrics", {}).get("court_performance", {}).get("initial", 65))
	warehouse = {
		"grain": 2, "cotton": 0, "ramie": 0, "plant_dye": 0, "silkworm_cocoons": 0, "gold_thread": 0,
		"cotton_yarn": 0, "ramie_yarn": 0, "cotton_cloth": 0, "ramie_cloth": 0, "colored_cloth": 0,
		"raw_silk": 0, "robe_fabric": 0, "robe_fabric_color_batches": {"official_blue": 0}, "badge": 0, "gold_badge": 0, "brocade_robe_fabric": 0, "gold_brocade_robe_fabric": 0, "garment": 0,
		"colored_gauze": 0
	}
	active_civilian_order = _runtime_civilian_order(womens_sample if era_index > 0 else first_civilian_sample)
	_set_official_order(0)


func _build_world() -> void:
	building_root = Node3D.new()
	building_root.name = "WeavingWorkshops"
	add_child(building_root)
	water_glow_root = Node3D.new()
	water_glow_root.name = "ActiveWaterClearance"
	add_child(water_glow_root)
	_setup_environment()
	_setup_camera()
	_build_terrain()
	_load_kit()
	_place_office()
	_create_hover_marker()
	_create_urgent_sound()


func _setup_environment() -> void:
	world_environment = WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("bfc4ad")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("d9d6c2")
	environment.ambient_light_energy = 0.68
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	world_environment.environment = environment
	add_child(world_environment)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -32, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.name = "ManagementCamera"
	camera.fov = 58.0
	camera.near = 0.1
	camera.far = 1600.0
	camera.current = true
	add_child(camera)


func _build_terrain() -> void:
	terrain_root = Node3D.new()
	terrain_root.name = "MingZhizao_24x24_Terrain"
	add_child(terrain_root)
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(grid_size * cell_size + 3.0, 0.76, grid_size * cell_size + 3.0)
	var base := MeshInstance3D.new()
	base.mesh = base_mesh
	base.position = Vector3(0, build_y - 0.42, 0)
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color("49493d")
	base_mat.roughness = 0.96
	base.material_override = base_mat
	terrain_root.add_child(base)

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for gx in range(grid_size):
		for gy in range(grid_size):
			var cell := Vector2i(gx, gy)
			var kind := _cell_kind(cell)
			var color := _cell_color(kind, gx, gy)
			var center := _cell_to_world(cell, build_y + 0.015)
			var half := cell_size * 0.5
			var base_index := vertices.size()
			vertices.append_array(PackedVector3Array([
				Vector3(center.x - half, center.y, center.z - half),
				Vector3(center.x + half, center.y, center.z - half),
				Vector3(center.x + half, center.y, center.z + half),
				Vector3(center.x - half, center.y, center.z + half),
			]))
			normals.append_array(PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]))
			colors.append_array(PackedColorArray([color, color, color, color]))
			indices.append_array(PackedInt32Array([base_index, base_index + 1, base_index + 2, base_index, base_index + 2, base_index + 3]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("c3c3c3")
	ground_material.vertex_color_use_as_albedo = true
	ground_material.vertex_color_is_srgb = true
	ground_material.roughness = 0.9
	mesh.surface_set_material(0, ground_material)
	var tiles := MeshInstance3D.new()
	tiles.name = "CellTypes"
	tiles.mesh = mesh
	terrain_root.add_child(tiles)
	_add_grid_lines()
	_add_boundary()
	_add_water_glints()


func _add_grid_lines() -> void:
	var line_mesh := BoxMesh.new()
	line_mesh.size = Vector3(0.035, 0.035, grid_size * cell_size)
	var line_material := StandardMaterial3D.new()
	line_material.albedo_color = Color(0.17, 0.22, 0.20, 0.46)
	line_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var vertical := MultiMesh.new()
	vertical.transform_format = MultiMesh.TRANSFORM_3D
	vertical.mesh = line_mesh
	vertical.instance_count = grid_size + 1
	for i in range(grid_size + 1):
		var x := -MAP_HALF + float(i) * cell_size
		vertical.set_instance_transform(i, Transform3D(Basis(), Vector3(x, build_y + 0.047, 0)))
	var v_instance := MultiMeshInstance3D.new()
	v_instance.multimesh = vertical
	v_instance.material_override = line_material
	terrain_root.add_child(v_instance)
	var horizontal_mesh := BoxMesh.new()
	horizontal_mesh.size = Vector3(grid_size * cell_size, 0.035, 0.035)
	var horizontal := MultiMesh.new()
	horizontal.transform_format = MultiMesh.TRANSFORM_3D
	horizontal.mesh = horizontal_mesh
	horizontal.instance_count = grid_size + 1
	for i in range(grid_size + 1):
		var z := -MAP_HALF + float(i) * cell_size
		horizontal.set_instance_transform(i, Transform3D(Basis(), Vector3(0, build_y + 0.047, z)))
	var h_instance := MultiMeshInstance3D.new()
	h_instance.multimesh = horizontal
	h_instance.material_override = line_material
	terrain_root.add_child(h_instance)


func _add_boundary() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("aa8453")
	material.roughness = 0.7
	for values in [Vector3(0, build_y + 0.16, -MAP_HALF), Vector3(0, build_y + 0.16, MAP_HALF), Vector3(-MAP_HALF, build_y + 0.16, 0), Vector3(MAP_HALF, build_y + 0.16, 0)]:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(grid_size * cell_size, 0.18, 0.32) if values.x == 0 else Vector3(0.32, 0.18, grid_size * cell_size)
		bar.mesh = box
		bar.position = values
		bar.material_override = material
		terrain_root.add_child(bar)


func _add_water_glints() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.94, 0.89, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(34):
		var gx := (i * 7 + 2) % grid_size
		if gx in BRIDGE_COLS:
			continue
		var glint := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.7 + float(i % 4) * 0.35, 0.025, 0.045)
		glint.mesh = box
		glint.position = _cell_to_world(Vector2i(gx, WATER_ROW), build_y + 0.06) + Vector3(0, 0.06, float((i % 3) - 1) * 1.3)
		glint.material_override = mat
		terrain_root.add_child(glint)


func _cell_color(kind: String, gx: int, gy: int) -> Color:
	match kind:
		"river": return Color(0.31, 0.57, 0.53) if gx % 2 == 0 else Color(0.34, 0.60, 0.55)
		"bridge": return Color(0.68, 0.64, 0.53)
		"office": return Color(0.76, 0.69, 0.53) if (gx + gy) % 2 == 0 else Color(0.73, 0.65, 0.49)
		"road": return Color(0.66, 0.63, 0.53) if gy % 2 == 0 else Color(0.63, 0.60, 0.51)
		_: return Color(0.48, 0.56, 0.42) if (gx + gy) % 2 == 0 else Color(0.46, 0.54, 0.41)


func _cell_kind(cell: Vector2i) -> String:
	if cell.y == WATER_ROW and cell.x in BRIDGE_COLS:
		return "bridge"
	if cell.y == WATER_ROW:
		return "river"
	if cell in OFFICE_CELLS:
		return "office"
	if cell.x == 11 or cell.x == 12:
		return "road"
	return "buildable"


func _load_kit() -> void:
	var packed := load(KIT_FILE) as PackedScene
	if packed == null:
		push_warning("未能读取建筑套件，将使用程序占位模型。")
		return
	kit_library = packed.instantiate() as Node3D
	kit_library.name = "ReusableBuildingKitLibrary"
	kit_library.visible = false
	add_child(kit_library)
	for type_id in building_types:
		var model_name := str(building_types[type_id].get("kit_node", ""))
		if model_name.is_empty():
			continue
		var template := kit_library.find_child(model_name, true, false) as Node3D
		if template:
			kit_templates[type_id] = template


func _place_office() -> void:
	var info := {"type": "office", "label": "官营织造署", "footprint": Vector2i(2, 2), "initial": true, "crop": "cotton", "progress": 0.0}
	occupied[Vector2i(11, 2)] = info
	occupied[Vector2i(12, 2)] = info
	occupied[Vector2i(11, 3)] = info
	occupied[Vector2i(12, 3)] = info
	var template := kit_library.find_child("Kit_Yamen", true, false) as Node3D if kit_library else null
	var node := template.duplicate() as Node3D if template else _make_placeholder("office", Color("a33e35"), 2)
	node.name = "WeavingOffice"
	node.position = Vector3(0.0, build_y + 0.04, (2.5 - 11.5) * cell_size)
	node.scale = Vector3.ONE
	building_root.add_child(node)
	_add_building_label(node, "官营织造署", 10.0)
	for cell in OFFICE_CELLS:
		var record: Dictionary = occupied[cell]
		record["node"] = node
		occupied[cell] = record


func _create_hover_marker() -> void:
	hover_mark = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(cell_size - 0.18, cell_size - 0.18)
	hover_mark.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.76, 0.87, 0.55, 0.28)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = true
	hover_mark.material_override = mat
	hover_mark.visible = false
	add_child(hover_mark)


func _create_urgent_sound() -> void:
	urgent_sound = AudioStreamPlayer.new()
	urgent_sound.volume_db = -9.0
	add_child(urgent_sound)
	var candidate := "res://Fuyue_Audio/Drum.ogg"
	if ResourceLoader.exists(candidate):
		urgent_sound.stream = load(candidate)
		add_child(urgent_sound)


func _make_placeholder(type_id: String, tint: Color, footprint: int = 1) -> Node3D:
	var root := Node3D.new()
	var size := float(footprint) * cell_size * 0.72
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size, 2.3, size * 0.82)
	body.mesh = box
	body.position.y = 1.3
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = tint
	body.material_override = body_mat
	root.add_child(body)
	var roof := MeshInstance3D.new()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(size * 1.08, 1.2, size)
	roof.mesh = roof_mesh
	roof.position.y = 3.0
	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = Color("45483f")
	roof.material_override = roof_mat
	root.add_child(roof)
	return root


func _add_building_label(parent: Node3D, text: String, height: float = 5.0) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = Vector3(0, height, 0)
	label.font_size = 32
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Color("fff0d0")
	label.outline_modulate = Color("453d2e")
	label.outline_size = 8
	parent.add_child(label)


func _cell_to_world(cell: Vector2i, y: float = BUILD_Y) -> Vector3:
	return Vector3((float(cell.x) - float(grid_size - 1) * 0.5) * cell_size, y, (float(cell.y) - float(grid_size - 1) * 0.5) * cell_size)


func _world_to_cell(point: Vector3) -> Vector2i:
	return Vector2i(floori((point.x + MAP_HALF) / cell_size), floori((point.z + MAP_HALF) / cell_size))


func _current_era() -> Dictionary:
	return ERA_DATA[era_index]


func _current_year() -> int:
	var era: Dictionary = _current_era()
	var seconds_per_year := float(era["seconds_per_year"])
	return int(era["year"]) + mini(int(era_elapsed / seconds_per_year), 14 if era_index == 0 else (17 if era_index == 1 else 9))


func _phase_for_clock() -> int:
	if era_index >= 2:
		return 4
	if era_index == 1:
		return 3
	if era_elapsed >= 210.0:
		return 3
	if era_elapsed >= 90.0:
		return 2
	return 1


func _set_era(index: int, show_event: bool = true) -> void:
	era_index = clampi(index, 0, ERA_DATA.size() - 1)
	var tint: Color = ERA_DATA[era_index]["tint"]
	sun.light_color = tint
	if world_environment and world_environment.environment:
		world_environment.environment.background_color = Color(0.57, 0.61, 0.54).lerp(tint, 0.34)
	_set_official_order(era_index)
	current_phase = _phase_for_clock()
	event_design_context.clear()
	if is_instance_valid(preview_banner):
		preview_banner.visible = false
	if is_instance_valid(design_panel):
		design_panel.visible = false
	if era_index > 0 or show_event:
		sample_civilian_complete = false
		civilian_order_accepted = false
		active_civilian_order = _runtime_civilian_order(womens_sample if era_index > 0 else first_civilian_sample)
		active_civilian_order.get_or_add("options", {})
		if era_index == 1:
			active_civilian_order["options"]["fabrics"] = ["cotton_cloth", "ramie_cloth", "colored_cloth", "robe_fabric"]
		elif era_index == 2:
			active_civilian_order["options"]["fabrics"] = ["cotton_cloth", "robe_fabric", "brocade_robe_fabric", "gold_brocade_robe_fabric"]
	var legacy_events: Array[String] = []
	if master_system != null and era_index > 0:
		legacy_events = master_system.handle_era_transition(era_index, String(ERA_DATA[era_index]["label"]), residents)
		_sync_resident_master_visuals()
		_refresh_master_panel()
	if show_event:
		var events := ["重建三坊，安置匠户，试制道袍。", "弘治节用考核 · 每 90 秒拨粮 2 份，账簿可查节材奖惩。", "万历岁造 · 每 120 秒征银 30 两，可在账簿竞售织金锦。"]
		_show_notice(" · ".join([events[era_index]] + legacy_events), Color("eed89e"))
		_update_water_glow()
	_update_hud()


func _runtime_civilian_order(sample: Dictionary) -> Dictionary:
	if sample.is_empty():
		return {"name": "江南书生 · 春游道袍", "form": "scholar_dao_robe", "payout": 6.0, "identity": "commoner"}
	var runtime := sample.duplicate(true)
	runtime["name"] = String(sample.get("title", "江南书生 · 春游道袍"))
	runtime["form"] = _map_sample_costume(String(sample.get("costume_id", "costume_daopao")))
	runtime["payout"] = float(sample.get("pricing", {}).get("base_price_liang", 6.0))
	runtime["identity"] = "commoner"
	runtime["sample_order"] = true
	return runtime


func _runtime_official_order(sample: Dictionary) -> Dictionary:
	var runtime := sample.duplicate(true)
	runtime["name"] = String(sample.get("title", "永乐朝会 · 五品文官服"))
	runtime["form"] = _map_sample_costume(String(sample.get("costume_id", "costume_yuanling_bufu")))
	runtime["rank"] = 5
	runtime["color"] = String(sample.get("requirements", {}).get("main_color", "qing_liaolan"))
	runtime["badge_class"] = String(sample.get("requirements", {}).get("badge_side", "civil"))
	runtime["badge"] = "文禽边类"
	runtime["quality"] = float(sample.get("quality_min", 60))
	runtime["payout"] = float(sample.get("economy", {}).get("payout_liang", 8.4))
	runtime["exam_pass"] = float(sample.get("economy", {}).get("exam_pass", 6))
	runtime["exam_reject"] = float(sample.get("economy", {}).get("exam_reject", -3))
	runtime["fine"] = 25.0
	runtime["penalty"] = 20.0
	runtime["duration"] = 360.0
	runtime["sample_order"] = true
	return runtime


func _map_sample_costume(costume_id: String) -> String:
	match costume_id:
		"costume_daopao": return "scholar_dao_robe"
		"costume_yuanling_bufu": return "civil_official_round_collar_robe"
		"costume_yisao": return "military_official_ye_sa"
		"costume_zhanpao": return "military_fat_jacket"
		"costume_nvzi_changfu": return "womens_daily_attire"
		"costume_nvzi_lifu": return "female_wedding_attire"
	return costume_id


func _set_official_order(order_index: int) -> void:
	if order_index == 0 and not first_official_sample.is_empty():
		active_official_order = _runtime_official_order(first_official_sample)
		active_official_order["duration"] = 360.0
		official_remaining = float(active_official_order["duration"])
		official_accepted = false
		official_failed = false
		official_complete = false
		urgent_beep_played = false
		return
	var orders := [
		{"name": "永乐朝会 · 三品文官圆领补服", "form": "civil_official_round_collar_robe", "rank": 3, "color": "vermilion", "badge_class": "civil", "badge": "peacock", "quality": 70, "fine": 25, "penalty": 20, "duration": 360.0},
		{"name": "弘治赈务 · 四品武官曳撒", "form": "military_official_ye_sa", "rank": 4, "color": "fei_qiancao", "badge_class": "military", "badge": "tiger", "checks": ["costume", "main_color", "badge_side", "rank"], "quality": 75, "fine": 35, "penalty": 30, "duration": 360.0},
		{"name": "万历大典 · 一品仙鹤织金朝服", "form": "civil_official_round_collar_robe", "rank": 1, "color": "fei_qiancao", "badge_class": "civil", "badge": "crane", "quality": 80, "fine": 50, "penalty": 35, "duration": 420.0, "gold": true},
	]
	active_official_order = orders[order_index]
	official_remaining = float(active_official_order["duration"])
	official_accepted = false
	official_failed = false
	official_complete = false
	urgent_beep_played = false


func _unhandled_input(event: InputEvent) -> void:
	if _is_modal_open():
		return
	if is_instance_valid(tutorial_panel) and tutorial_panel.is_open():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		_open_tutorial()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if editing_resident != null:
			if event.keycode == KEY_ESCAPE:
				_close_resident_editor()
				get_viewport().set_input_as_handled()
				return
			if resident_name_input and resident_name_input.has_focus():
				return
		if is_instance_valid(compendium_panel) and compendium_panel.visible:
			if event.keycode == KEY_ESCAPE:
				compendium_panel.close_panel()
				get_viewport().set_input_as_handled()
				return
			if compendium_panel.is_name_editing():
				return
		if is_instance_valid(official_receipt_panel) and official_receipt_panel.visible and event.keycode == KEY_ESCAPE:
			official_receipt_panel.close_receipt()
			get_viewport().set_input_as_handled()
			return
		if event.ctrl_pressed and event.shift_pressed and event.keycode in [KEY_1, KEY_2, KEY_3]:
			_jump_era(event.keycode - KEY_1)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_SPACE:
			paused = not paused
			_update_hud()
		elif event.keycode == KEY_R:
			selected_rotation = posmod(selected_rotation + 1, 4)
			_show_notice("朝向已旋转 %d°" % (selected_rotation * 90), Color("dfd2af"))
		elif event.keycode == KEY_B:
			_show_notice("点选下方作坊，再点击空地建造；右键拆除。", Color("dfd2af"))
		elif event.keycode == KEY_ESCAPE and master_panel and master_panel.visible:
			master_panel.close_panel()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and design_panel and design_panel.visible:
			if design_panel.has_method("close_panel"):
				design_panel.call("close_panel")
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			mouse_pan = event.pressed
			last_mouse = event.position
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			camera_distance = maxf(8.0, camera_distance * 0.9)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			camera_distance = minf(320.0, camera_distance * 1.1)
			_update_camera()
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_handle_world_click(event.position, false)
		elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			_handle_world_click(event.position, true)
	elif event is InputEventMouseMotion:
		if mouse_pan:
			var delta: Vector2 = event.position - last_mouse
			camera_target.x = clampf(camera_target.x - delta.x * camera_distance * 0.0015, -84.0, 84.0)
			camera_target.z = clampf(camera_target.z - delta.y * camera_distance * 0.0015, -84.0, 84.0)
			last_mouse = event.position
			_update_camera()


func _process(delta: float) -> void:
	_update_hover()
	if paused or _is_modal_open():
		return
	var game_delta := delta * time_speed
	for person in residents:
		if person != hovered_resident and person != editing_resident:
			person.advance(game_delta, occupied, cell_size, residents)
	run_elapsed += game_delta
	era_elapsed += game_delta
	debuff_time = maxf(0.0, debuff_time - game_delta)
	transition_legacy_timer = maxf(0.0, transition_legacy_timer - game_delta)
	_process_yearly_payroll(game_delta)
	_process_production(game_delta)
	_process_garment_queue(game_delta)
	_process_official_timer(game_delta)
	ledger.tick(self)
	chronicle.tick(self)
	var phase_now := maxi(_phase_for_clock(), 3 if official_accepted or official_complete else 1)
	if phase_now != current_phase:
		current_phase = phase_now
		_update_water_glow()
		if current_phase == 2:
			_show_notice("草木染料开放：可建水车与染坊。", Color("d3bb82"))
		elif current_phase == 3:
			_show_notice("蚕茧、生丝与官服补子开放。", Color("d3bb82"))
		elif current_phase == 4:
			_show_notice("万历御用金线与花楼提花开放。", Color("d3bb82"))
	if era_index == 2 and era_elapsed >= 15.0 and not flood_choice.is_empty() and flood_legacy.is_empty():
		_apply_flood_legacy()
	if era_elapsed >= float(_current_era()["duration"]):
		_handle_era_end()
		_tick_notice(delta)
		_update_hud()
		return
	if _tick_story_events():
		_tick_notice(delta)
		_update_hud()
		return
	_tick_notice(delta)
	_update_hud()


func _tick_notice(delta: float) -> void:
	if notice_timer > 0.0:
		notice_timer -= delta
		notice_panel.visible = notice_timer > 0.0


func _is_modal_open() -> bool:
	return is_instance_valid(ledger.overlay) or is_instance_valid(event_dialog) or is_instance_valid(event_board_overlay) or is_instance_valid(flood_dialog)


func _tick_story_events() -> bool:
	var remaining := float(_current_era()["duration"]) - era_elapsed
	if chronicle.preview_due(era_index, remaining):
		chronicle.mark_warned(era_index)
		_queue_preview_card(era_index + 1)
		var next_preview: Dictionary = chronicle.era_preview(era_index + 1)
		_show_notice("时代预告 · %s 将于约 %d 秒后启幕" % [str(next_preview.get("label", "")), ceili(maxf(0.0, remaining))], Color("f3d78c"), 6.0)
	for event in chronicle.due_events(era_index, era_elapsed):
		var event_id := str((event as Dictionary).get("id", ""))
		chronicle.reserve_event(event_id)
		event_queue.append({"kind": "era_event", "event": event, "target_era": era_index})
	if not is_instance_valid(event_dialog) and not event_queue.is_empty():
		_show_next_queued_event()
		return true
	return false


func _handle_era_end() -> void:
	era_elapsed = float(_current_era()["duration"])
	if era_index >= ERA_DATA.size() - 1:
		_end_run()
		return
	if official_accepted and not official_complete:
		_fail_official_order()
	chronicle.close_orders_for_era(self, era_index)
	event_queue.clear()
	transition_target = era_index + 1
	var inter: Array = chronicle.interludes_after(era_index)
	for event in inter:
		event_queue.append({"kind": "interlude", "event": event, "target_era": transition_target})
	if is_instance_valid(preview_banner):
		preview_banner.visible = false
	if event_queue.is_empty():
		_enter_next_era()
	else:
		_show_next_queued_event()


func _enter_next_era() -> void:
	if transition_target < 0 or transition_target >= ERA_DATA.size():
		return
	var next_index := transition_target
	transition_target = -1
	event_queue.clear()
	_clear_garment_job("event")
	era_elapsed = 0.0
	year_progress = 0.0
	_set_era(next_index)
	var pending_text := chronicle.apply_pending_next_era(self, next_index)
	var legacy_notes := chronicle.legacy_for_era(next_index)
	transition_legacy = legacy_notes
	if pending_text != "":
		transition_legacy = (transition_legacy + "\n" if transition_legacy != "" else "") + "前朝余波：" + pending_text
	transition_legacy_timer = 60.0
	if is_instance_valid(preview_banner):
		preview_banner.visible = false
	_open_arrival_card(next_index, false)
	_update_hud()


func _clear_garment_job(route: String = "") -> void:
	if route != "" and garment_job_route != route:
		return
	garment_job_remaining = -1.0
	garment_job_route = ""
	garment_job_order.clear()
	garment_job_design.clear()
	garment_job_material = ""


func _cancel_event_job(order_id: String, stage_id: String) -> void:
	if garment_job_route != "event":
		return
	if str(garment_job_order.get("order_id", "")) != order_id:
		return
	if stage_id != "" and str(garment_job_order.get("stage_id", "")) != stage_id:
		return
	_clear_garment_job("event")
	_show_notice("特贡订单中止，在制裁绣作废。", Color("e4b0a2"))


func _show_next_queued_event() -> void:
	if is_instance_valid(event_dialog):
		return
	if event_queue.is_empty():
		return
	var entry: Dictionary = event_queue.pop_front()
	_open_event_card(str(entry.get("kind", "era_event")), entry.get("event", {}) as Dictionary, int(entry.get("target_era", era_index)))


func _queue_preview_card(next_index: int) -> void:
	var preview: Dictionary = chronicle.era_preview(next_index)
	if preview.is_empty():
		return
	var remaining := maxi(0, ceili(float(_current_era()["duration"]) - era_elapsed))
	var event := {
		"id": "era_preview_%d" % next_index,
		"tier": "时代预告",
		"title": "时代预告 · %s" % str(preview.get("label", "")),
		"subtitle": "约 %d 秒后启幕 · %s" % [remaining, str(preview.get("years", ""))],
		"image": str(preview.get("image", "")),
		"story": "%s\n\n【订单特征】%s\n【服饰特征】%s\n\n%s" % [str(preview.get("warning_detail", "")), str(preview.get("order_trait", "")), str(preview.get("garment_trait", "")), _feature_bullets(preview)],
		"source": "",
		"options": [{"id": "ack", "label": "整备以待", "hint": "预览不改变状态；倒计时将在你合上此卷后继续。"}],
	}
	event_queue.append({"kind": "preview", "event": event, "target_era": next_index})


func _open_arrival_card(era: int, initial: bool) -> void:
	var preview: Dictionary = chronicle.era_preview(era)
	if preview.is_empty():
		return
	var story := "%s\n\n【订单特征】%s\n【服饰特征】%s\n\n%s" % [str(preview.get("description", "")), str(preview.get("order_trait", "")), str(preview.get("garment_trait", "")), _feature_bullets(preview)]
	var option_label := "启幕 · 进入%s" % str(preview.get("label", "")).get_slice(" · ", 0)
	if initial:
		option_label = "开卷 · 入%s织造局" % str(preview.get("label", "")).get_slice(" · ", 0)
	var event := {
		"id": "era_arrival_%d" % era,
		"tier": "开卷" if initial else "时代启幕",
		"title": str(preview.get("label", "")),
		"subtitle": "%s · %s" % [str(preview.get("years", "")), str(preview.get("motto", ""))],
		"image": str(preview.get("image", "")),
		"story": story,
		"source": "《明代三朝官府订购服饰设定集》与既有 v1.1 经营规则。",
		"options": [{"id": "enter", "label": option_label, "hint": "时间将继续流逝；左下「事件订单」可随时查看特贡与事件簿。"}],
	}
	_open_event_card("arrival", event, era)


func _feature_bullets(preview: Dictionary) -> String:
	var lines: Array[String] = []
	for feature in preview.get("features", []):
		lines.append("· " + str(feature))
	return "\n".join(lines)


# ---------------------------------------------------------------------------
# 事件卡（参考历史策略游戏：一张图 + 描述 + 选项；默认暂停时间）
# ---------------------------------------------------------------------------

func _open_event_card(kind: String, event: Dictionary, target_era: int = -1) -> void:
	_close_event_dialog()
	if not is_instance_valid(ui_layer):
		return
	current_event = {"kind": kind, "event": event, "target_era": target_era}
	event_dialog = ColorRect.new()
	event_dialog.color = Color(0.02, 0.03, 0.03, 0.72)
	ui_layer.add_child(event_dialog)
	event_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	event_dialog.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame := PanelContainer.new()
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color("18242c")
	frame_style.border_color = Color("c6a25c")
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(6)
	frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	frame_style.shadow_size = 18
	frame_style.content_margin_left = 14
	frame_style.content_margin_right = 14
	frame_style.content_margin_top = 12
	frame_style.content_margin_bottom = 12
	frame.add_theme_stylebox_override("panel", frame_style)
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(frame)

	var box := VBoxContainer.new()
	frame.add_child(box)
	box.custom_minimum_size.x = 760
	box.add_theme_constant_override("separation", 8)

	# 顶部标题栏（深蓝灰烫金底条，对齐历史策略事件卡）
	var header_bar := PanelContainer.new()
	var header_style := StyleBoxFlat.new()
	header_style.bg_color = Color("21313b")
	header_style.border_color = Color("9f8249")
	header_style.set_border_width_all(1)
	header_style.set_corner_radius_all(4)
	header_style.content_margin_left = 14
	header_style.content_margin_right = 14
	header_style.content_margin_top = 7
	header_style.content_margin_bottom = 7
	header_bar.add_theme_stylebox_override("panel", header_style)
	box.add_child(header_bar)

	var header_col := VBoxContainer.new()
	header_col.add_theme_constant_override("separation", 2)
	header_bar.add_child(header_col)

	var top_row := HBoxContainer.new()
	header_col.add_child(top_row)
	var tier_label := _label(top_row, str(event.get("tier", "事件")), 13, Color("e3bf72"))
	tier_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var subtitle_label := _label(top_row, str(event.get("subtitle", "")), 12, Color("b9c2c6"))
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var title_label := _label(header_col, str(event.get("title", "")), 25, Color("f5dfa6"))
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# 插画框
	var image_frame := PanelContainer.new()
	var img_style := StyleBoxFlat.new()
	img_style.bg_color = Color("0d1215")
	img_style.border_color = Color("a6884f")
	img_style.set_border_width_all(2)
	img_style.set_corner_radius_all(3)
	img_style.set_content_margin_all(2)
	image_frame.add_theme_stylebox_override("panel", img_style)
	box.add_child(image_frame)

	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2(736, 240)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.clip_contents = true
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var image_path := str(event.get("image", ""))
	if image_path != "" and ResourceLoader.exists(image_path):
		var texture := load(image_path) as Texture2D
		if texture:
			picture.texture = texture
	image_frame.add_child(picture)

	# 宣纸正文框（米黄底纹 + 深墨文字）
	var paper := PanelContainer.new()
	var paper_style := StyleBoxFlat.new()
	paper_style.bg_color = Color("efe3c6")
	paper_style.border_color = Color("8c7142")
	paper_style.set_border_width_all(1)
	paper_style.set_corner_radius_all(3)
	paper_style.content_margin_left = 18
	paper_style.content_margin_right = 18
	paper_style.content_margin_top = 12
	paper_style.content_margin_bottom = 12
	paper.add_theme_stylebox_override("panel", paper_style)
	box.add_child(paper)

	var paper_box := VBoxContainer.new()
	paper_box.add_theme_constant_override("separation", 6)
	paper.add_child(paper_box)

	var story_scroll := ScrollContainer.new()
	story_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	story_scroll.custom_minimum_size = Vector2(720, 128)
	paper_box.add_child(story_scroll)

	var story_label := _label(story_scroll, str(event.get("story", "")), 15, Color("2b2015"))
	story_label.custom_minimum_size.x = 700
	story_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var source_text := str(event.get("source", ""))
	if source_text != "":
		var source_label := _label(paper_box, "史料依据：" + source_text, 11, Color("665339"))
		source_label.custom_minimum_size.x = 720

	# 选项区
	var option_box := VBoxContainer.new()
	option_box.add_theme_constant_override("separation", 6)
	box.add_child(option_box)
	for option in event.get("options", []):
		if option is Dictionary:
			_event_option_button(option_box, option as Dictionary)

	var footer_panel := PanelContainer.new()
	var footer_style := StyleBoxFlat.new()
	footer_style.bg_color = Color("131c22")
	footer_style.border_color = Color("5e4f34")
	footer_style.set_border_width_all(1)
	footer_style.set_corner_radius_all(3)
	footer_style.content_margin_left = 10
	footer_style.content_margin_right = 10
	footer_style.content_margin_top = 4
	footer_style.content_margin_bottom = 4
	footer_panel.add_theme_stylebox_override("panel", footer_style)
	box.add_child(footer_panel)
	var footer := _label(footer_panel, "已暂停 · 请作出抉择以继续经营", 12, Color("e3c882"))
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_update_hud()


func _event_option_button(parent: Control, option: Dictionary) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(736, 52)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color("f4ead2"))
	button.add_theme_color_override("font_hover_color", Color("fff7df"))
	button.add_theme_color_override("font_disabled_color", Color("8f8a7d"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("263944")
	normal.border_color = Color("8c7448")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("36505e")
	hover.border_color = Color("e0bc6c")
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("466371")
	pressed.border_color = Color("f3d78c")
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color("1b2429")
	disabled.border_color = Color("4a453c")
	button.add_theme_stylebox_override("disabled", disabled)
	var hint := str(option.get("hint", ""))
	if option.has("require_silver") and float(silver) + 0.001 < float(option.require_silver):
		button.disabled = true
		hint += "（库银不足，需 %d 两）" % roundi(float(option.require_silver))
	button.text = "%s\n%s" % [str(option.get("label", "")), hint] if hint != "" else str(option.get("label", ""))
	button.tooltip_text = hint
	button.pressed.connect(_on_event_option.bind(option))
	parent.add_child(button)
	return button


func _close_event_dialog() -> void:
	if is_instance_valid(event_dialog):
		event_dialog.visible = false
		event_dialog.queue_free()
	event_dialog = null
	current_event = {}


func _open_event_board() -> void:
	_close_event_board()
	if not is_instance_valid(ui_layer):
		return
	event_board_overlay = ColorRect.new()
	event_board_overlay.color = Color(0.025, 0.035, 0.035, 0.78)
	ui_layer.add_child(event_board_overlay)
	event_board_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	event_board_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := _panel(center, Color("1a262c"), Color("c6a25c"))
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var outer := VBoxContainer.new()
	outer.custom_minimum_size = Vector2(760, 480)
	outer.add_theme_constant_override("separation", 10)
	card.add_child(outer)
	var top := HBoxContainer.new()
	outer.add_child(top)
	var heading := _label(top, "局志 · 特贡订单簿", 22, Color("f3d78c"))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var state_label := _label(top, "已暂停 · 查簿期间不走时", 12, Color("c4b79b"))
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(740, 390)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	# 前朝遗事
	var legacy := chronicle.legacy_for_era(era_index)
	if legacy != "":
		var legacy_panel := _panel(list, Color("263033"), Color("8d754a"))
		var legacy_box := VBoxContainer.new()
		legacy_box.add_theme_constant_override("separation", 4)
		legacy_panel.add_child(legacy_box)
		_label(legacy_box, "前朝遗事", 16, Color("f0d28b"))
		_label(legacy_box, legacy, 14, Color("e6decb"))

	# 特贡订单列表
	_label(list, "特贡订单", 17, Color("e8ca82"))
	if chronicle.order_state.is_empty():
		_label(list, "当前尚未开启特贡订单。随时代推进将触发历史突发事件。", 14, Color("bfc6c4"))
	else:
		for order_id_var in chronicle.order_state.keys():
			var order_id := str(order_id_var)
			var order_def: Dictionary = chronicle.order_def(order_id)
			var status := chronicle.order_status(order_id)
			var status_cn := str({"active": "进行中", "completed": "已完成", "failed": "已中止"}.get(status, status))
			var order_panel := _panel(list, Color("202c31"), Color("9d824d") if status == "active" else Color("58605f"))
			var obox := VBoxContainer.new()
			obox.add_theme_constant_override("separation", 6)
			order_panel.add_child(obox)
			_label(obox, "%s  ·  %s" % [str(order_def.get("title", order_id)), status_cn], 16, Color("f3d78c") if status == "active" else Color("bfc2b8"))
			_label(obox, str(order_def.get("summary", "")), 13, Color("d8d1bf"))
			for stage_id_var in chronicle.included_stage_ids(order_id):
				var stage_id := str(stage_id_var)
				var stage_def: Dictionary = chronicle.stage_def(order_id, stage_id)
				var stage_info: Dictionary = chronicle.stage_state(order_id, stage_id)
				var s_status := str(stage_info.get("status", ""))
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 8)
				obox.add_child(row)
				var detail := "%s  [%s]\n要求：%s\n回报：%s" % [
					str(stage_def.get("name", stage_id)),
					chronicle.stage_deadline_text(self, stage_id, order_id),
					chronicle.stage_requirements_text(self, stage_def),
					chronicle.stage_reward_text(stage_def),
				]
				var info_label := _label(row, detail, 13, Color("efe7d5") if s_status == "active" else Color("a8aea8"))
				info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if s_status == "active":
					var mode := str(stage_def.get("mode", "stock"))
					if mode == "stock":
						var check := chronicle.can_deliver_stock(self, stage_def)
						var btn := _button(row, "交付布匹", _deliver_event_stage.bind(order_id, stage_id, "stock"), true)
						btn.disabled = not bool(check.ok)
						btn.tooltip_text = str(check.reason)
					elif mode == "craft":
						var check := chronicle.can_deliver_craft(self, stage_def)
						var btn := _button(row, "采办备成", _deliver_event_stage.bind(order_id, stage_id, "craft"), true)
						btn.disabled = not bool(check.ok)
						btn.tooltip_text = str(check.reason)
					else:
						var btn := _button(row, "画样制衣", _open_event_design.bind(order_id, stage_id), true)
						btn.disabled = garment_job_remaining >= 0.0

	# 已解锁图鉴/建筑
	if not chronicle.achievements.is_empty():
		_label(list, "已解锁图鉴与图样", 17, Color("e8ca82"))
		var lines: Array[String] = []
		for key in chronicle.achievements.keys():
			lines.append("· " + chronicle.unlock_name(str(key)))
		_label(list, "\n".join(lines), 14, Color("d9e6c3"))

	# 局志事件记录
	_label(list, "局志纪要", 17, Color("e8ca82"))
	if chronicle.log.is_empty():
		_label(list, "尚无事件记录。", 13, Color("a9b0ae"))
	else:
		var log_lines: Array[String] = []
		for i in range(chronicle.log.size() - 1, -1, -1):
			var entry: Dictionary = chronicle.log[i]
			var era_idx := clampi(int(entry.get("era", 0)), 0, ERA_DATA.size() - 1)
			var era_tag := str(ERA_DATA[era_idx]["label"]).get_slice(" · ", 0)
			log_lines.append("[%s] %s" % [era_tag, str(entry.get("text", ""))])
		_label(list, "\n".join(log_lines), 13, Color("d7d0be"))

	_button(outer, "合上局志", _close_event_board)


func _close_event_board() -> void:
	if is_instance_valid(event_board_overlay):
		event_board_overlay.visible = false
		event_board_overlay.queue_free()
	event_board_overlay = null


func _deliver_event_stage(order_id: String, stage_id: String, mode: String) -> void:
	var ok := chronicle.deliver_craft_stage(self, order_id, stage_id) if mode == "craft" else chronicle.deliver_stock_stage(self, order_id, stage_id)
	if ok:
		_open_event_board()
	_update_hud()


func _open_event_design(order_id: String, stage_id: String) -> void:
	var stage: Dictionary = chronicle.stage_def(order_id, stage_id)
	if stage.is_empty():
		return
	var design_req: Dictionary = stage.get("design", {})
	_close_event_board()
	event_design_context = {"order_id": order_id, "stage_id": stage_id, "stage": stage.duplicate(true)}
	design_route = "event"
	var seed := {
		"shape_id": str(design_req.get("shape_id", "civil_official_round_collar_robe")),
		"garment_form_id": str(design_req.get("shape_id", "civil_official_round_collar_robe")),
		"identity": str(design_req.get("identity", "文官")),
		"order_type": "特贡订单",
		"color_id": str(design_req.get("color_id", "official_blue")),
		"rank": int(design_req.get("rank", 9)),
		"badge_class": str(design_req.get("badge_class", "")),
		"badge_id": str(design_req.get("badge_id", "")),
		"badge": str(design_req.get("badge", "无补")),
		"headwear_id": str(design_req.get("headwear_id", "wushamao")),
		"headwear": str(design_req.get("headwear", "乌纱帽")),
		"material_id": str(design_req.get("material_id", "robe_fabric")),
		"gold_thread": bool(design_req.get("gold_thread", false)),
	}
	var order_wrapper := {
		"name": str(stage.get("name", stage_id)),
		"form": str(design_req.get("shape_id", "")),
		"color": str(design_req.get("color_id", "")),
		"rank": int(design_req.get("rank", 0)),
		"badge_class": str(design_req.get("badge_class", "")),
		"badge": str(design_req.get("badge_id", "")),
		"gold": bool(design_req.get("gold_thread", false)),
		"quality_min": float(design_req.get("min_quality", 0.0)),
		"checks": ["costume", "main_color", "badge_side", "rank"],
	}
	_open_design_panel(seed, order_wrapper)


func _on_event_option(option: Dictionary) -> void:
	if current_event.is_empty():
		return
	var kind := str(current_event.get("kind", ""))
	var event: Dictionary = current_event.get("event", {})
	var target_era := int(current_event.get("target_era", era_index))
	var option_id := str(option.get("id", ""))
	var event_id := str(event.get("id", ""))
	if kind == "era_event" or kind == "interlude":
		if kind == "interlude":
			target_era = transition_target if transition_target >= 0 else era_index
		if option.has("flood_choice"):
			flood_choice = str(option.flood_choice)
			flood_legacy = ""
		var summary := chronicle.apply_option(self, option, target_era)
		chronicle.mark_fired(event_id, option_id)
		var log_line := "%s：%s" % [str(event.get("title", "事件")), str(option.get("label", ""))]
		if summary != "":
			log_line += "（%s）" % summary
		chronicle.add_log(era_index, log_line)
		_close_event_dialog()
		if kind == "interlude":
			_show_next_queued_event()
			if not is_instance_valid(event_dialog):
				_enter_next_era()
		else:
			if option.has("flood_choice"):
				_show_notice("松汀水患已记入局志，后世将承其影响。", Color("f3d78c"))
			elif summary != "":
				_show_notice(summary, Color("f3d78c"))
			_show_next_queued_event()
		_update_hud()
		return
	# preview / arrival：只是时代提示，不改变数值。
	if kind == "arrival" and option_id == "enter":
		chronicle.add_log(era_index, "时代启幕：%s" % str(event.get("title", "")))
	_close_event_dialog()
	_show_next_queued_event()
	_update_hud()


func _apply_flood_legacy() -> void:
	match flood_choice:
		"court":
			debuff_time = maxf(debuff_time, 25.0)
			flood_legacy = "弘治时织户外迁，招工减产 25 秒"
		"people":
			artisans += 2
			flood_legacy = "受赈织户后人入局，匠人 +2"
		"buy":
			warehouse["cotton_cloth"] = int(warehouse.get("cotton_cloth", 0)) + 6
			flood_legacy = "义仓回馈，棉布 +6"
		"guild":
			silver -= 22.0
			flood_legacy = "依旧契向商行让利，库银 −22 两"
	_show_notice(flood_legacy, Color("f3d78c"))


func _process_yearly_payroll(game_delta: float) -> void:
	var era: Dictionary = _current_era()
	var seconds_per_year := float(era["seconds_per_year"])
	year_progress += game_delta
	while year_progress >= seconds_per_year:
		year_progress -= seconds_per_year
		var wage := 1.5 * float(artisans)
		# 弘治覆盖十八年，补贴后全章净支出仍相当于八年匠俸。
		if era_index == 1:
			wage *= 8.0 / 18.0
		silver -= wage
		if silver < 0.0:
			_show_notice("岁俸已发，库银暂亏 %s 两。" % _silver_text(silver), Color("ecb572"))
		else:
			_show_notice("年终发放匠户岁俸：-%s 两。" % _silver_text(wage), Color("d7c89f"))


func _process_production(game_delta: float) -> void:
	var workers_available := artisans
	for cell in _all_building_cells():
		var record: Dictionary = occupied[cell]
		var type_id := String(record.get("type", ""))
		if type_id == "office":
			continue
		var required := _artisans_for(type_id)
		if required > workers_available:
			continue
		workers_available -= required
		var cycle := _production_seconds(type_id)
		if cycle <= 0.0:
			continue
		var adjusted := cycle
		if debuff_time > 0.0:
			adjusted *= 1.5
		if type_id == "farm" and _has_water_bonus(cell):
			adjusted /= 1.25
		elif type_id == "dye_workshop" and _has_water_bonus(cell):
			adjusted *= 0.8
		record["progress"] = float(record.get("progress", 0.0)) + game_delta
		if float(record["progress"]) >= adjusted:
			record["progress"] = fmod(float(record["progress"]), adjusted)
			_produce_for(type_id, record, cell)
		occupied[cell] = record


func _produce_for(type_id: String, record: Dictionary, cell: Vector2i) -> void:
	match type_id:
		"farm":
			var crop := String(record.get("crop", "cotton"))
			if crop == "plant_dye" and current_phase < 2:
				crop = "cotton"
			if crop == "silkworm_cocoons" and current_phase < 3:
				crop = "cotton"
			warehouse[crop] = int(warehouse.get(crop, 0)) + 1
		"loom":
			if int(warehouse.get("cotton", 0)) > 0:
				warehouse["cotton"] = int(warehouse["cotton"]) - 1
				warehouse["cotton_yarn"] = int(warehouse.get("cotton_yarn", 0)) + 1
				warehouse["cotton_yarn"] = int(warehouse["cotton_yarn"]) - 1
				warehouse["cotton_cloth"] = int(warehouse.get("cotton_cloth", 0)) + 1
			elif int(warehouse.get("ramie", 0)) > 0:
				warehouse["ramie"] = int(warehouse["ramie"]) - 1
				warehouse["ramie_yarn"] = int(warehouse.get("ramie_yarn", 0)) + 1
				warehouse["ramie_yarn"] = int(warehouse["ramie_yarn"]) - 1
				warehouse["ramie_cloth"] = int(warehouse.get("ramie_cloth", 0)) + 1
			elif current_phase >= 3 and warehouse.raw_silk > 0 and warehouse.plant_dye > 0 and (warehouse.badge > 0 or warehouse.raw_silk >= 2):
				var saved_silk := master_system != null and master_system.roll_silk_saved()
				if not saved_silk:
					warehouse["raw_silk"] = int(warehouse["raw_silk"]) - 1
				warehouse["plant_dye"] = int(warehouse["plant_dye"]) - 1
				warehouse["robe_fabric"] = int(warehouse.get("robe_fabric", 0)) + 1
				var dyed_batches: Dictionary = warehouse.get("robe_fabric_color_batches", {"qing_liaolan": 0})
				var dye_extra := 1 if (master_system != null and master_system.roll_special_dye_bonus()) else 0
				var batch_color := "official_blue" if era_index == 0 else "fei_qiancao"
				dyed_batches[batch_color] = int(dyed_batches.get(batch_color, 0)) + 1 + dye_extra
				warehouse["robe_fabric_color_batches"] = dyed_batches
		"silk_wash":
			if int(warehouse.get("silkworm_cocoons", 0)) > 0 and current_phase >= 3:
				warehouse["silkworm_cocoons"] = int(warehouse["silkworm_cocoons"]) - 1
				warehouse["raw_silk"] = int(warehouse.get("raw_silk", 0)) + 1
				quality_current = minf(100.0, quality_current + (15.0 if _has_water_bonus(cell) else 0.0))
		"dye_workshop":
			var input_key := "cotton_cloth" if int(warehouse.get("cotton_cloth", 0)) > 0 else "ramie_cloth"
			if int(warehouse.get("plant_dye", 0)) > 0 and int(warehouse.get(input_key, 0)) > 0:
				warehouse[input_key] = int(warehouse[input_key]) - 1
				warehouse["plant_dye"] = int(warehouse["plant_dye"]) - 1
				var special_dye := master_system != null and master_system.roll_special_dye_bonus()
				warehouse["colored_cloth"] = int(warehouse.get("colored_cloth", 0)) + (2 if special_dye else 1)
				quality_current = minf(100.0, quality_current + (15.0 if _has_water_bonus(cell) else 0.0) + (5.0 if special_dye else 0.0))
		"embroidery_tailor":
			if current_phase >= 3 and warehouse.badge < 2 and warehouse.raw_silk > 0 and warehouse.plant_dye > 0:
				warehouse["raw_silk"] -= 1
				warehouse["plant_dye"] -= 1
				if current_phase >= 4 and warehouse.badge >= 1 and warehouse.gold_thread >= 3 and warehouse.gold_badge < 2:
					warehouse["gold_thread"] = int(warehouse["gold_thread"]) - 1
					warehouse["gold_badge"] = int(warehouse.get("gold_badge", 0)) + 1
				else:
					warehouse["badge"] = int(warehouse.get("badge", 0)) + 1
				if master_system != null and master_system.embroidery_quality_bonus() > 0.0:
					quality_current = minf(100.0, quality_current + master_system.embroidery_quality_bonus() * 0.4)
		"jacquard_loom":
			if warehouse.raw_silk >= 2 and warehouse.plant_dye > 0 and (warehouse.badge > 0 or warehouse.raw_silk >= 3):
				var silk_cost := 1 if (master_system != null and master_system.roll_silk_saved()) else 2
				warehouse["raw_silk"] = int(warehouse["raw_silk"]) - silk_cost
				warehouse["plant_dye"] = int(warehouse["plant_dye"]) - 1
				if warehouse.gold_thread > 0 and (warehouse.gold_brocade_robe_fabric == 0 or warehouse.gold_thread > 1 or official_complete):
					warehouse["gold_thread"] = int(warehouse["gold_thread"]) - 1
					warehouse["gold_brocade_robe_fabric"] = int(warehouse.get("gold_brocade_robe_fabric", 0)) + 1
				else:
					warehouse["brocade_robe_fabric"] = int(warehouse.get("brocade_robe_fabric", 0)) + 1
				quality_current = minf(100.0, quality_current + 10.0)
		"gauze_loom":
			if warehouse.raw_silk >= 1 and warehouse.plant_dye >= 1:
				warehouse["raw_silk"] = int(warehouse["raw_silk"]) - 1
				warehouse["plant_dye"] = int(warehouse["plant_dye"]) - 1
				warehouse["colored_gauze"] = int(warehouse.get("colored_gauze", 0)) + 1
				quality_current = minf(100.0, quality_current + (10.0 if _has_water_bonus(cell) else 5.0))
		"waterwheel", "residence", "silk_market":
			pass


func _process_garment_queue(game_delta: float) -> void:
	if garment_job_remaining < 0.0:
		return
	garment_job_remaining -= game_delta * (0.5 if debuff_time > 0.0 else 1.0)
	if garment_job_remaining > 0.0:
		return
	var completed_route := garment_job_route
	var completed_order := garment_job_order.duplicate(true)
	var completed_design := garment_job_design.duplicate(true)
	var completed_material := garment_job_material
	garment_job_remaining = -1.0
	garment_job_route = ""
	garment_job_order.clear()
	garment_job_design.clear()
	garment_job_material = ""
	warehouse["garment"] = int(warehouse.get("garment", 0)) + 1
	if completed_route == "official":
		_complete_official_order(completed_order, completed_design)
		ledger.record_delivery(self, completed_design, completed_material, false)
	elif completed_route == "event":
		chronicle.complete_design_stage(self, str(completed_order.get("order_id", "")), str(completed_order.get("stage_id", "")))
		event_design_context.clear()
	else:
		_deliver_civilian_order(completed_order, completed_design, completed_material)


func _complete_official_order(order: Dictionary, design: Dictionary) -> void:
	official_complete = true
	official_accepted = false
	var finished_quality := float(design.get("quality", quality_current))
	var required_quality := float(order.get("quality_min", order.get("quality", 70)))
	var verified_checks: Array = order.get("_verified_checks", []) if order.get("_verified_checks", []) is Array else []
	var official_extra := {
		"is_official_order": true,
		"official_checks": verified_checks,
		"official_sample": {
			"color_hex": String(design.get("color_hex", "#315a78")),
			"motif_id": String(design.get("motif_id", "plain")),
			"gold_thread": bool(design.get("gold_thread", false)),
			"badge_name": String(design.get("badge", "无补")),
			"badge_side": String(design.get("badge_side", design.get("badge_class", "civil"))),
		}
	}
	if bool(order.get("sample_order", false)):
		var exam_gain := float(order.get("exam_pass", 6))
		var payout := float(order.get("payout", 8.4))
		court_performance = minf(100.0, court_performance + exam_gain)
		ritual_reputation += float(order.get("prestige", 0))
		silver += payout
		var rec := _record_to_compendium(design, "official", String(design.get("material_id", "robe_fabric")), payout, String(order.get("name", "")), int(order.get("rank", 5)), official_extra)
		var book_tip := " 已载入《大明衣冠图鉴》！" if bool(rec.get("is_new", false)) else ""
		_show_notice("物勒工名 · 落印交旨。拨银 %.2f 两，考成 +%d。%s" % [payout, int(exam_gain), book_tip], Color("f3db98"))
		_update_hud()
		return
	var performance_bonus := 15.0 if finished_quality >= required_quality + 10.0 else 10.0
	court_performance = minf(100.0, court_performance + performance_bonus)
	ritual_reputation += 10.0
	var std_payout := float(order.get("payout", 18.0))
	silver += std_payout
	var rec2 := _record_to_compendium(design, "official", String(design.get("material_id", "robe_fabric")), std_payout, String(order.get("name", "")), int(order.get("rank", 3)), official_extra)
	var book_tip2 := " 已载入《大明衣冠图鉴》！" if bool(rec2.get("is_new", false)) else ""
	_show_notice("物勒工名 · 落印交旨。考成 +%d，礼序声望 +10。%s" % [int(performance_bonus), book_tip2], Color("f3db98"))
	_update_hud()


func _process_official_timer(game_delta: float) -> void:
	if not official_accepted or official_complete or official_failed:
		return
	official_remaining = maxf(0.0, official_remaining - game_delta)
	if official_remaining <= 0.0:
		_fail_official_order()
	elif official_remaining <= float(active_official_order.get("duration", 360.0)) * 0.25 and not urgent_beep_played:
		urgent_beep_played = true
		if urgent_sound and urgent_sound.stream:
			urgent_sound.play()
		_show_notice("敕令将逾期，立即赶制并送验！", Color("fff0cf"))


func _end_run() -> void:
	paused = true
	var ending := "礼乐宗师 · 一代冠冕" if court_performance >= 80.0 and silver >= 0.0 else ("循吏守正 · 考成合格" if court_performance > 0.0 else "考成失期 · 罢官去职")
	var completed_orders := 0
	for order_id in chronicle.order_state.keys():
		if chronicle.order_status(str(order_id)) == "completed":
			completed_orders += 1
	_show_notice("万历十年总评 · %s  ·  特贡完成 %d 项 · 图鉴解锁 %d 项" % [ending, completed_orders, chronicle.achievements.size()], Color("f3d78c"), 8.0)


func _jump_era(index: int) -> void:
	var target := clampi(index, 0, 2)
	if target == era_index:
		_close_event_dialog()
		_close_event_board()
		event_queue.clear()
		return
	# 跳幕不追缴岁俸，旧官单不能结算成新朝敕令。
	_close_event_dialog()
	_close_event_board()
	event_queue.clear()
	transition_target = -1
	transition_legacy = ""
	transition_legacy_timer = 0.0
	chronicle.close_orders_for_era(self, era_index)
	_clear_garment_job("official")
	_clear_garment_job("event")
	era_elapsed = 0.0
	year_progress = 0.0
	_set_era(target)
	current_phase = maxi(_phase_for_clock(), 3 if official_accepted or official_complete else 1)
	_update_water_glow()
	if is_instance_valid(preview_banner):
		preview_banner.visible = false
	_show_notice("演示跳至 %s；库银、建筑与仓库均已保留。" % String(_current_era()["label"]), Color("f3d78c"))


func _has_water_bonus(cell: Vector2i) -> bool:
	for water_cell in _all_building_cells():
		if String((occupied[water_cell] as Dictionary).get("type", "")) != "waterwheel":
			continue
		if absi(cell.x - water_cell.x) + absi(cell.y - water_cell.y) <= 2:
			return true
	return false


func _update_water_glow() -> void:
	if not is_instance_valid(water_glow_root):
		return
	for child in water_glow_root.get_children():
		child.queue_free()
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_color = Color(0.55, 0.86, 0.78, 0.25)
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.no_depth_test = true
	for cell in _all_building_cells():
		var type_id := String((occupied[cell] as Dictionary).get("type", ""))
		if type_id not in ["farm", "silk_wash", "dye_workshop"] or not _has_water_bonus(cell):
			continue
		var glow := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(cell_size - 0.25, cell_size - 0.25)
		glow.mesh = plane
		glow.position = _cell_to_world(cell, build_y + 0.115)
		glow.material_override = glow_mat
		water_glow_root.add_child(glow)


func _all_building_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for value in occupied.keys():
		var cell: Vector2i = value
		if cell not in cells and String((occupied[cell] as Dictionary).get("type", "")) != "office":
			cells.append(cell)
	return cells


func _artisans_for(type_id: String) -> int:
	if type_id == "residence":
		return 0
	var info: Dictionary = building_types.get(type_id, {})
	return int(info.get("artisans", info.get("labor", 0)))


func _production_seconds(type_id: String) -> float:
	var info: Dictionary = building_types.get(type_id, {})
	var raw: Variant = info.get("production_seconds", info.get("production_cycle_seconds", 0.0))
	if raw == null:
		return 0.0
	return float(raw)


func _building_aliases(type_id: String) -> Array:
	return BUILDING_ALIASES.get(type_id, [type_id])


func _canonical_type(type_id: String) -> String:
	if type_id in ["waterwheel", "residence", "farm", "silk_wash", "dye_workshop", "loom", "gauze_loom", "jacquard_loom", "embroidery_tailor", "silk_market"]:
		return type_id
	for canonical in BUILDING_ALIASES:
		if type_id in BUILDING_ALIASES[canonical]:
			return String(canonical)
	return type_id


func _build_cost(type_id: String) -> float:
	var id := _canonical_type(type_id)
	var info: Dictionary = building_types.get(id, {})
	return float(info.get("cost", info.get("cost_taels", 0.0)))


func _unlock_phase(type_id: String) -> int:
	var id := _canonical_type(type_id)
	var info: Dictionary = building_types.get(id, {})
	return int(info.get("unlock_phase", 1))


func _handle_world_click(screen_position: Vector2, remove: bool) -> void:
	var picked := _pick_resident(screen_position)
	if editing_resident != null:
		if not remove and picked != null:
			_open_resident_editor(picked)
		else:
			_close_resident_editor()
		return
	if picked != null:
		if not remove:
			_open_resident_editor(picked)
		return
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var hit: Variant = Plane(Vector3.UP, build_y).intersects_ray(origin, direction)
	if hit == null or typeof(hit) != TYPE_VECTOR3:
		return
	var cell := _world_to_cell(hit)
	if cell.x < 0 or cell.x >= grid_size or cell.y < 0 or cell.y >= grid_size:
		return
	if remove:
		_remove_building(cell)
		return
	if occupied.has(cell):
		var record: Dictionary = occupied[cell]
		if String(record.get("type", "")) == "office":
			_open_office_panel()
		elif selected_type == "jacquard_loom" and String(record.get("type", "")) == "loom":
			_upgrade_loom(cell)
		else:
			_select_existing(cell)
		return
	if selected_type == "jacquard_loom":
		_notify_build_error("花楼提花坊须在已有织机坊上升级。")
		return
	_try_build(cell, selected_type)


func _try_build(cell: Vector2i, type_id: String) -> void:
	var kind := _cell_kind(cell)
	if kind != "buildable":
		_notify_build_error("此处是%s，不能建造。" % {"river": "活水官河", "bridge": "石桥", "office": "官营织造署", "road": "中央官道"}.get(kind, "固定地块"))
		return
	if type_id == "waterwheel" and not (cell.y == 11 or cell.y == 13):
		_notify_build_error("白浮水车须建在河岸（gy=11 或 13）。")
		return
	if _unlock_phase(type_id) > current_phase:
		_notify_build_error("此作坊尚未开放。当前工艺阶段%d。" % current_phase)
		return
	var info: Dictionary = building_types.get(type_id, {})
	var event_gate := str(info.get("event_gate", ""))
	if event_gate != "" and not chronicle.is_order_unlocked(event_gate):
		_notify_build_error("此作坊须在对应历史事件领旨后方可建造。")
		return
	var cost := _build_cost(type_id)
	var worker_count := _artisans_for(type_id)
	if silver < cost:
		_notify_build_error("库银不足，需 %s 两。" % _silver_text(cost))
		return
	if assigned_artisans + worker_count > artisans:
		_notify_build_error("匠人不足，需先建匠户四合院或调整作坊。")
		return
	silver -= cost
	assigned_artisans += worker_count
	if type_id == "residence":
		artisans += 2
		total_courtyards += 1
	var record := {"type": type_id, "cell": cell, "crop": selected_farm_crop, "progress": 0.0, "rot": selected_rotation, "node": null}
	occupied[cell] = record
	var node := _spawn_building(cell, type_id, selected_rotation)
	if node:
		record["node"] = node
		occupied[cell] = record
	if type_id == "waterwheel":
		_update_water_glow()
	_notify_build_error("建成：%s。" % String(info.get("label", type_id)), false)
	_update_hud()


func _upgrade_loom(cell: Vector2i) -> void:
	if not occupied.has(cell) or String(occupied[cell].get("type", "")) != "loom":
		_notify_build_error("花楼提花坊须选择已建织机坊。")
		return
	if current_phase < 4:
		_notify_build_error("花楼提花工艺尚未开放。")
		return
	if silver < _build_cost("jacquard_loom"):
		_notify_build_error("升级需 %s 两。" % _silver_text(_build_cost("jacquard_loom")))
		return
	if assigned_artisans + 1 > artisans:
		_notify_build_error("花楼提花机须配挽花工与织手两人。")
		return
	silver -= _build_cost("jacquard_loom")
	assigned_artisans += 1
	var record: Dictionary = occupied[cell]
	record["type"] = "jacquard_loom"
	record["progress"] = 0.0
	occupied[cell] = record
	var old_node: Node3D = record.get("node")
	if old_node:
		old_node.queue_free()
	var node := _spawn_building(cell, "jacquard_loom", int(record.get("rot", 0)))
	record["node"] = node
	occupied[cell] = record
	_notify_build_error("花楼提花坊已升级，挽花工与织手协作。", false)
	_update_hud()


func _spawn_building(cell: Vector2i, type_id: String, rotation_step: int) -> Node3D:
	var template: Node3D = kit_templates.get(type_id) as Node3D
	var canonical := _canonical_type(type_id)
	if template == null:
		for alias in _building_aliases(canonical):
			if kit_templates.has(alias):
				template = kit_templates[alias] as Node3D
				break
	var tint := Color("b88958")
	if canonical == "farm": tint = Color("668050")
	if canonical == "waterwheel": tint = Color("527f84")
	if canonical == "dye_workshop": tint = Color("9a5249")
	if canonical == "silk_wash": tint = Color("d5c08b")
	if canonical == "embroidery_tailor": tint = Color("8d5247")
	if canonical == "silk_market": tint = Color("bf9958")
	var node: Node3D
	if canonical == "waterwheel":
		var baifu_scene := load("res://Fuyue_City/Baifu.tscn") as PackedScene
		if baifu_scene:
			node = baifu_scene.instantiate() as Node3D
			if node:
				node.set("town_detail", true)
				node.set("dynamic_lights", false)
	if node == null:
		node = template.duplicate() as Node3D if template else _make_placeholder(type_id, tint)
	node.name = "Workshop_%s_%d_%d" % [type_id, cell.x, cell.y]
	building_root.add_child(node)
	node.position = _cell_to_world(cell, build_y + 0.055)
	node.rotation.y = deg_to_rad(float(rotation_step * 90))
	node.scale = Vector3(0.5, 0.5, 0.5)
	if node.has_method("set_active") and canonical == "waterwheel":
		node.call("set_active", true)
	if node.has_method("set_town_detail"):
		node.call("set_town_detail", canonical == "waterwheel")
	_add_building_label(node, String(building_types.get(canonical, {}).get("label", type_id)), 5.2)
	return node


func _remove_building(cell: Vector2i) -> void:
	if not occupied.has(cell):
		return
	var record: Dictionary = occupied[cell]
	var type_id := String(record.get("type", ""))
	if type_id == "office":
		_show_notice("官营织造署不可拆除。", Color("e5cb9c"))
		return
	if type_id == "jacquard_loom":
		assigned_artisans = maxi(0, assigned_artisans - 2)
	else:
		assigned_artisans = maxi(0, assigned_artisans - _artisans_for(type_id))
	if type_id == "residence":
		artisans = maxi(4, artisans - 2)
		total_courtyards = maxi(0, total_courtyards - 1)
	var node: Node3D = record.get("node")
	if node:
		node.queue_free()
	occupied.erase(cell)
	if type_id == "waterwheel":
		_update_water_glow()
	_show_notice("已拆除作坊。", Color("d8ceb5"))
	_update_hud()


func _select_existing(cell: Vector2i) -> void:
	var record: Dictionary = occupied[cell]
	var type_id := String(record.get("type", ""))
	if selected_type == "jacquard_loom" and type_id == "loom":
		_upgrade_loom(cell)
		return
	if type_id == "farm":
		var crops := ["cotton", "ramie", "grain"]
		if current_phase >= 2: crops.append("plant_dye")
		if current_phase >= 3: crops.append("silkworm_cocoons")
		var idx := crops.find(String(record.get("crop", "cotton")))
		record["crop"] = crops[(idx + 1) % crops.size()]
		occupied[cell] = record
		_show_notice("农圃改种：%s" % _resource_name(String(record["crop"])), Color("e5d5a9"))
	else:
		_show_notice("%s · 点击可切换配方/查看状态。" % String(building_types.get(type_id, {}).get("label", type_id)), Color("e5d5a9"))
	selection_text.text = _selection_description(cell, record)


func _can_build_on_cell(cell: Vector2i) -> Dictionary:
	if cell.x < 0 or cell.x >= grid_size or cell.y < 0 or cell.y >= grid_size:
		return {"ok": false, "reason": "超出网格范围"}
	var kind := _cell_kind(cell)
	if kind != "buildable":
		return {"ok": false, "reason": String(spec.get("categories", {}).get(kind, {}).get("label", kind))}
	if occupied.has(cell):
		return {"ok": false, "reason": "已有建筑"}
	return {"ok": true, "reason": ""}


func _notify_build_error(message: String, is_error: bool = true) -> void:
	_show_notice(message, Color("e4b0a2") if is_error else Color("e4dfc0"))


func _open_office_panel() -> void:
	if not official_accepted and not _accept_official_order():
		return
	design_route = "official"
	_open_design_panel(_official_design_seed(), active_official_order)


func _accept_official_order() -> bool:
	if official_complete or official_failed:
		_show_notice("本幕敕令已结案。", Color("e4b0a2"))
		return false
	if era_index == 0 and not practice_complete:
		_show_notice("先完成永乐练习单，再接受正式岁造敕令。", Color("e4b0a2"))
		return false
	official_accepted = true
	official_remaining = minf(official_remaining, float(_current_era().duration) - era_elapsed)
	if bool(active_official_order.get("sample_order", false)):
		current_phase = maxi(current_phase, 3)
		_update_water_glow()
	_show_notice("朱批敕令已接。限期计时开始，逾期将罚银并重扣考成。", Color("f0d79a"))
	_update_hud()
	return true


func _open_practice_order() -> void:
	if practice_complete:
		_show_notice("练习单已完成，可以接受正式官府岁造。", Color("d7cfab"))
		return
	design_route = "practice"
	var default_form := "commoner_plain_clothes"
	_open_design_panel({
		"shape_id": default_form,
		"form_id": default_form,
		"garment_form_id": default_form,
		"color_id": "fei_qiancao",
		"pattern_id": "plain",
		"badge_class": "",
		"badge": "无补",
		"headwear": "乌纱帽",
		"rank": 9,
		"identity": "民间礼俗",
		"order_type": "民间礼俗订单"
	}, practice_order)


func _open_civilian_design() -> void:
	if not civilian_order_accepted and not _accept_civilian_order():
		return
	design_route = "civilian"
	var order := active_civilian_order
	var form := String(order.get("form", "scholar_dao_robe"))
	_open_design_panel({
		"garment_form_id": form, "form_id": form, "shape_id": form, "form": form,
		"color_id": "xuan", "pattern_id": "plain", "badge_class": "", "badge": "无补",
		"rank": 9, "identity": "民间礼俗", "order_type": "民间礼俗订单"
	}, order)


func _accept_civilian_order() -> bool:
	if sample_civilian_complete:
		_show_notice("本样本民单已完工。", Color("e4b0a2"))
		return false
	civilian_order_accepted = true
	_show_notice("已承接民间礼俗定制，可自主择料配色，裁绣完工后按契合度结算。", Color("d7cfab"))
	return true


func _identity_for_order(order: Dictionary) -> String:
	match String(order.get("identity", "")):
		"commoner": return "民间礼俗"
		"wedding": return "命妇/昏礼"
		"military": return "京营将士"
		"official_military": return "武官"
		"official_civil": return "文官"
		_: return "民间礼俗"


func _badge_label_for_order(order: Dictionary) -> String:
	var badge_class := String(order.get("badge_class", "civil"))
	var rank := str(int(order.get("rank", 3)))
	var badge_catalog: Dictionary = rules.get("badge_catalog", {})
	var class_catalog: Dictionary = badge_catalog.get(badge_class, {})
	var badge_record: Dictionary = class_catalog.get(rank, {})
	return String(badge_record.get("label", order.get("badge", "")))


func _official_design_seed() -> Dictionary:
	var order := active_official_order
	if era_index > 0:
		return {
			"shape_id": order.form, "color_id": order.color, "rank": order.rank,
			"badge_id": order.badge, "badge": _badge_label_for_order(order),
			"identity": "武官" if era_index == 1 else "文官", "order_type": "官府敕令",
			"material_id": "gold_brocade_robe_fabric" if era_index == 2 else "robe_fabric",
			"gold_thread": era_index == 2
		}
	return {
		"garment_form_id": "commoner_plain_clothes",
		"form_id": "commoner_plain_clothes",
		"shape_id": "commoner_plain_clothes",
		"form": "commoner_plain_clothes",
		"color_id": "fei_qiancao",
		"pattern_id": "plain", "badge_class": "military",
		"badge_id": "wu_01", "badge": "武兽样一",
		"rank": int(order.get("rank", 5)), "quality": quality_current,
		"identity": "文官",
		"order_type": "官府敕令", "gold_thread": false
	}


func _open_design_panel(design: Dictionary, order: Dictionary = {}) -> void:
	_close_resident_editor()
	if is_instance_valid(master_panel) and master_panel.visible:
		master_panel.close_panel()
	if is_instance_valid(compendium_panel) and compendium_panel.visible:
		compendium_panel.close_panel()
	if design_panel == null:
		_notify_build_error("衣冠设计台尚未准备完成。")
		return
	if design_panel.has_method("open_panel"):
		if design_panel.has_method("set_material_inventory"):
			design_panel.call("set_material_inventory", _panel_material_inventory(design_route), current_phase)
		if design_panel.has_method("set_market_context"):
			var pricing: Dictionary = order.get("pricing", {})
			design_panel.call("set_market_context", float(pricing.get("base_price_liang", order.get("payout", 6.0))), float(pricing.get("era_trend", 1.05)))
		if design_panel.has_method("set_order_catalog_filters"):
			design_panel.call("set_order_catalog_filters", _panel_order_options(order.get("options", {})), {})
		if design_panel.has_method("set_order_context"):
			design_panel.call("set_order_context", _design_order_requirements(order), int(warehouse.get("gold_thread", 0)) > 0)
		design_panel.call("open_panel", design)


func _panel_material_inventory(route: String = "") -> Dictionary:
	var material_ids := ["cotton_cloth", "ramie_cloth", "colored_cloth", "robe_fabric", "brocade_robe_fabric", "gold_brocade_robe_fabric"]
	var result: Dictionary = {}
	for material_id in material_ids:
		result[material_id] = {
			"quantity": int(warehouse.get(material_id, 0)),
			"quality": roundi(quality_current),
			"base_value": 10.0 if material_id in ["cotton_cloth", "ramie_cloth", "colored_cloth"] else 20.0
		}
	if route == "practice":
		result["cotton_cloth"]["quantity"] = 1
	return result


func _design_order_requirements(order: Dictionary) -> Dictionary:
	var checks: Array = order.get("checks", ["costume", "main_color", "badge_side"])
	var requirements: Dictionary = order.get("requirements", {})
	return {
		"order_type": design_route,
		"garment_form_id": _map_sample_costume(String(order.get("costume_id", ""))) if order.has("costume_id") else String(order.get("form", "")),
		"rank": int(order.get("rank", 0)) if "rank" in checks else 0,
		"visual_rank": int(order.get("rank", 5)),
		"required_color_id": String(requirements.get("main_color", order.get("color", ""))) if "main_color" in checks else "",
		"required_badge_class": String(requirements.get("badge_side", order.get("badge_class", ""))) if "badge_side" in checks else "",
		"visual_badge_class": String(requirements.get("badge_side", order.get("badge_class", ""))),
		"visual_badge": String(order.get("badge", "")),
		"visual_motif_id": String(requirements.get("motif_id", order.get("motif_id", "plain"))),
		"required_headwear_id": String(requirements.get("headwear", "")) if "headwear" in checks else "",
		"checks": checks,
		"pricing": order.get("pricing", {}),
		"preferences": order.get("preferences", {}),
		"customer": order.get("customer", ""),
		"requires_gold_thread": bool(order.get("gold", false)),
		"minimum_quality": float(order.get("quality_min", order.get("quality", 0))),
		"partner": ledger.partner, "era_index": era_index
	}


func _panel_order_options(source: Variant) -> Dictionary:
	var result: Dictionary = source.duplicate(true) if source is Dictionary else {}
	if result.has("fabrics"):
		var mapped: Array = []
		for item in result["fabrics"]:
			var token := String(item)
			match token:
				"cotton_plain": mapped.append("cotton_cloth")
				"su_chou", "robe_silk": mapped.append("robe_fabric")
				"an_hua_ling": mapped.append("brocade_robe_fabric")
				_: mapped.append(token)
		result["fabrics"] = mapped
	return result


func _on_design_confirmed(design: Dictionary) -> void:
	if design_route == "practice":
		_process_practice_design(design)
	elif design_route == "official":
		_process_official_design(design)
	elif design_route == "event":
		_process_event_design(design)
	else:
		_process_civilian_design(design)


func _process_event_design(design: Dictionary) -> void:
	if event_design_context.is_empty():
		_show_notice("当前没有待制特贡画样。", Color("e4b0a2"))
		return
	if garment_job_remaining >= 0.0:
		_show_notice("裁绣坊正在赶制上一件衣服，请稍候。", Color("e4b0a2"))
		return
	if not _has_workshop("embroidery_tailor"):
		_show_notice("须先建裁绣成衣坊。", Color("e4b0a2"))
		return
	var order_id := str(event_design_context.get("order_id", ""))
	var stage_id := str(event_design_context.get("stage_id", ""))
	var stage: Dictionary = chronicle.stage_def(order_id, stage_id)
	var stage_info: Dictionary = chronicle.stage_state(order_id, stage_id)
	if stage.is_empty() or str(stage_info.get("status", "")) != "active":
		event_design_context.clear()
		_show_notice("该特贡阶段已结束或未开启。", Color("e4b0a2"))
		return
	var req: Dictionary = stage.get("design", {})
	var reject_effects: Dictionary = stage.get("reject_effects", {})
	var reject_reason := str(stage.get("reject_reason", "画样与特贡仪注不符。"))
	var expected_form := str(req.get("shape_id", ""))
	var actual_form := str(design.get("garment_form_id", design.get("shape_id", "")))
	if expected_form != "" and actual_form != expected_form:
		chronicle.apply_effects(self, reject_effects)
		_show_notice("驳回：" + reject_reason, Color("e4b0a2"), 4.5)
		_update_hud()
		return
	var expected_rank := int(req.get("rank", 0))
	if expected_rank > 0 and int(design.get("rank", 0)) != expected_rank:
		chronicle.apply_effects(self, reject_effects)
		_show_notice("驳回：" + reject_reason, Color("e4b0a2"), 4.5)
		_update_hud()
		return
	var expected_color := str(req.get("color_id", ""))
	if expected_color != "" and not _sample_color_matches(design, expected_color):
		chronicle.apply_effects(self, reject_effects)
		_show_notice("驳回：" + reject_reason, Color("e4b0a2"), 4.5)
		_update_hud()
		return
	var expected_badge_class := str(req.get("badge_class", ""))
	var expected_badge_id := str(req.get("badge_id", ""))
	if expected_badge_class != "" and str(design.get("badge_side", design.get("badge_class", ""))) != expected_badge_class:
		chronicle.apply_effects(self, reject_effects)
		_show_notice("驳回：" + str(stage.get("badge_reason", reject_reason)), Color("e4b0a2"), 4.5)
		_update_hud()
		return
	if expected_badge_id != "" and str(design.get("badge_id", "")) != expected_badge_id:
		chronicle.apply_effects(self, reject_effects)
		_show_notice("驳回：" + str(stage.get("badge_reason", reject_reason)), Color("e4b0a2"), 4.5)
		_update_hud()
		return
	var expected_headwear := str(req.get("headwear_id", ""))
	if expected_headwear != "" and not _sample_headwear_matches(design, expected_headwear):
		chronicle.apply_effects(self, reject_effects)
		_show_notice("驳回：" + reject_reason, Color("e4b0a2"), 4.5)
		_update_hud()
		return
	var fabric := str(design.get("material_id", "robe_fabric"))
	if fabric in ["su_chou", "robe_silk"]:
		fabric = "robe_fabric"
	var expected_material := str(req.get("material_id", ""))
	if expected_material != "" and fabric != expected_material:
		chronicle.apply_effects(self, reject_effects)
		_show_notice("驳回：" + reject_reason, Color("e4b0a2"), 4.5)
		_update_hud()
		return
	if bool(req.get("gold_thread", false)) and not bool(design.get("gold_thread", false)):
		chronicle.apply_effects(self, reject_effects)
		_show_notice("驳回：" + reject_reason, Color("e4b0a2"), 4.5)
		_update_hud()
		return
	var min_quality := float(req.get("min_quality", 0.0))
	if float(design.get("quality", quality_current)) < min_quality:
		_show_notice("品质不足：当前 %d，特贡要求 ≥%d。" % [roundi(float(design.get("quality", quality_current))), int(min_quality)], Color("e4b0a2"))
		return
	var needs_badge := bool(req.get("requires_badge_stock", false))
	if int(warehouse.get(fabric, 0)) <= 0:
		_show_notice("缺少%s，请先织造或备料。" % _resource_name(fabric), Color("e4b0a2"))
		return
	if needs_badge and int(warehouse.get("badge", 0)) <= 0:
		_show_notice("缺少官补，请先在裁绣坊绣制补子。", Color("e4b0a2"))
		return
	if not _consume_fabric(design, fabric):
		return
	if needs_badge:
		warehouse["badge"] = maxi(0, int(warehouse.get("badge", 0)) - 1)
	garment_job_route = "event"
	garment_job_order = {"order_id": order_id, "stage_id": stage_id}
	garment_job_design = design.duplicate(true)
	garment_job_material = fabric
	garment_job_remaining = _production_seconds("embroidery_tailor")
	_show_notice("特贡画样核验通过，送入裁绣坊赶制。", Color("f3db98"))
	_update_hud()


func _process_practice_design(design: Dictionary) -> void:
	if practice_complete:
		return
	var checks: Array = practice_order.get("checks", ["costume", "main_color", "headwear"])
	var requirements: Dictionary = practice_order.get("requirements", {})
	var expected_form := _map_sample_costume(String(practice_order.get("costume_id", "costume_daopao")))
	var actual_form := String(design.get("garment_form_id", design.get("shape_id", "")))
	if "costume" in checks and actual_form != expected_form:
		_show_notice("练习判卷未过：请按订单改为士人交领道袍。未影响经营数值。", Color("e4b0a2"))
		return
	if "main_color" in checks and not _sample_color_matches(design, String(requirements.get("main_color", "songhua"))):
		_show_notice("练习判卷未过：订单要求松花色。未影响经营数值。", Color("e4b0a2"))
		return
	if "headwear" in checks and not _sample_headwear_matches(design, String(requirements.get("headwear", "pingdingjin"))):
		_show_notice("练习判卷未过：订单要求四方平定巾。未影响经营数值。", Color("e4b0a2"))
		return
	practice_complete = true
	var rec := _record_to_compendium(design, "practice", String(design.get("material_id", "cotton_cloth")), 0.0, String(practice_order.get("title", "试制样衣 · 士人道袍")))
	var book_tip := " 并收录入《大明衣冠图鉴》。" if bool(rec.get("is_new", false)) else ""
	_show_notice("练习单判卷通过。库存、库银、考成与声望均未变化。现在可接受永乐岁造敕令。%s" % book_tip, Color("d9e9c2"))
	_update_hud()


func _sample_color_matches(design: Dictionary, sample_color: String) -> bool:
	var aliases := {
		"songhua": ["songhua", "松花绿", "松花"],
		"su_bai": ["su_bai", "plain", "plain_white", "素白", "素色"],
		"fei_qiancao": ["fei_qiancao", "vermilion", "scarlet_feihong", "茜绯", "绯红"],
		"qing_liaolan": ["qing_liaolan", "official_blue", "azure_qing", "官青", "青蓼蓝"],
		"official_blue": ["qing_liaolan", "official_blue", "azure_qing", "官青", "青蓼蓝"],
		"official_green": ["official_green", "官绿"],
		"juchen": ["juchen", "鞠尘", "鞠尘色", "鞠尘（桑黄）"],
		"ouhe": ["ouhe", "藕荷"],
		"xuan": ["xuan", "black", "deep_black_xuan", "玄色", "玄"]
	}
	var accepted: Array = aliases.get(sample_color, [sample_color])
	var selected := [String(design.get("color_id", "")), String(design.get("color_name", ""))]
	for value in accepted:
		if selected.has(String(value)):
			return true
	return false


func _sample_headwear_matches(design: Dictionary, sample_headwear: String) -> bool:
	var name := String(design.get("headwear", ""))
	if sample_headwear == "pingdingjin":
		return name in ["pingdingjin", "平定巾", "四方平定巾"]
	if sample_headwear == "wushamao":
		return name in ["wushamao", "乌纱帽"]
	return name == sample_headwear


func _consume_fabric(design: Dictionary, fabric: String, batch: String = "") -> bool:
	var gold := bool(design.get("gold_thread", false))
	if gold and warehouse.gold_thread < 1:
		_show_notice("缺少金线，请先采买。")
		return false
	if fabric == "robe_fabric":
		var batches: Dictionary = warehouse.robe_fabric_color_batches
		if batch.is_empty():
			batch = "official_blue" if batches.get("official_blue", 0) > 0 else "fei_qiancao"
		# 官单在进入这里之前已经核对过对应颜色批次；民单用袍料时，
		# 若仓库里没有带批次的染色记录（例如旧库存或测试直接放入的袍料），
		# 仍按普通袍料扣减，不阻塞民间制衣。
		if int(batches.get(batch, 0)) > 0:
			batches[batch] = int(batches[batch]) - 1
	if gold:
		warehouse.gold_thread -= 1
	warehouse[fabric] -= 1
	return true


func _process_civilian_design(design: Dictionary) -> void:
	if not civilian_order_accepted or sample_civilian_complete:
		_show_notice("当前没有可制作的民间订单。", Color("e4b0a2"))
		return
	if garment_job_remaining >= 0.0:
		_show_notice("裁绣坊正在赶制上一件衣服，请稍候。", Color("e4b0a2"))
		return
	if not _has_workshop("embroidery_tailor"):
		_show_notice("须先建裁绣成衣坊。", Color("e4b0a2"))
		return
	var fabric_key := String(design.get("material_id", ""))
	if fabric_key == "su_chou" or fabric_key == "robe_silk":
		fabric_key = "robe_fabric"
	elif fabric_key == "cotton_plain":
		fabric_key = "cotton_cloth"
	if fabric_key == "dyed_cloth":
		fabric_key = "colored_cloth"
	if fabric_key.is_empty():
		fabric_key = "cotton_cloth" if int(warehouse.get("cotton_cloth", 0)) > 0 else "ramie_cloth"
	if int(warehouse.get(fabric_key, 0)) <= 0:
		_show_notice("暂无可裁布匹。请先建农圃与织机坊。", Color("e4b0a2"))
		return
	var rush := era_index == 1 and not ledger.careful_cut and fabric_key in ["cotton_cloth", "ramie_cloth", "colored_cloth"]
	if rush and warehouse[fabric_key] < 2:
		_show_notice("赶工须同类布两匹，可在账簿切回套裁。")
		return
	if not _consume_fabric(design, fabric_key):
		return
	garment_job_route = "civilian"
	garment_job_order = active_civilian_order.duplicate(true)
	garment_job_order["era"] = era_index
	garment_job_design = design.duplicate(true)
	garment_job_material = fabric_key
	garment_job_remaining = _production_seconds("embroidery_tailor")
	if rush:
		warehouse[fabric_key] -= 1
		garment_job_design["pieces_used"] = 2
		garment_job_remaining *= 0.5
	_show_notice("画样已送裁绣坊，完成后再结算银两。", Color("d7cfab"))
	_update_hud()


func _evaluate_official_checks(order: Dictionary, design: Dictionary, design_quality: float) -> Dictionary:
	var checks: Array = order.get("checks", ["costume", "main_color", "badge_side"])
	var requirements: Dictionary = order.get("requirements", {})
	var expected_form := _map_sample_costume(String(order.get("costume_id", ""))) if order.has("costume_id") else String(order.get("form", ""))
	var actual_form := String(design.get("garment_form_id", design.get("form", "")))
	var expected_color := String(requirements.get("main_color", order.get("color", "")))
	var expected_side := String(requirements.get("badge_side", order.get("badge_class", "civil")))
	var actual_side := String(design.get("badge_side", design.get("badge_class", "")))
	var required_quality := float(order.get("quality_min", order.get("quality", 70)))
	var fabric_raw := String(design.get("material_id", "robe_fabric"))
	if fabric_raw == "su_chou" or fabric_raw == "robe_silk":
		fabric_raw = "robe_fabric"
	var fabric_ok := fabric_raw in ["robe_fabric", "brocade_robe_fabric", "gold_brocade_robe_fabric"]
	var form_ok := (not ("costume" in checks)) or actual_form == expected_form
	var color_ok := (not ("main_color" in checks)) or _sample_color_matches(design, expected_color)
	var badge_ok := (not ("badge_side" in checks)) or actual_side == expected_side
	var quality_ok := design_quality >= required_quality

	var items: Array[Dictionary] = [
		{"label": "衣冠形制", "short": "形制", "ok": form_ok, "status": "吻合" if form_ok else "有差", "detail": _form_name({"form": actual_form}) if form_ok else "敕令要求「%s」" % _form_name({"form": expected_form})},
		{"label": "布料材质", "short": "面料", "ok": fabric_ok, "status": "吻合" if fabric_ok else "有差", "detail": _resource_name(fabric_raw) if fabric_ok else "官服须用生丝袍料"},
		{"label": "染色袍色", "short": "染色", "ok": color_ok, "status": "吻合" if color_ok else "有差", "detail": String(design.get("color_name", _resource_name(expected_color))) if color_ok else "应配「%s」" % _resource_name(expected_color)},
		{"label": "补子制式", "short": "补子", "ok": badge_ok, "status": "吻合" if badge_ok else "有差", "detail": ("文禽补" if actual_side == "civil" else ("武兽补" if actual_side == "military" else "无补")) if badge_ok else ("当用文禽补" if expected_side == "civil" else "当用武兽补")},
		{"label": "工料品质", "short": "品质", "ok": quality_ok, "status": "达标" if quality_ok else "不足", "detail": "%d 分（要求 ≥%d）" % [roundi(design_quality), int(required_quality)]},
	]
	var highlights: Array[String] = []
	for it in items:
		if String(it["short"]) != "品质":
			highlights.append("%s%s" % [String(it["short"]), String(it["status"])])
	return {
		"items": items,
		"form_ok": form_ok,
		"color_ok": color_ok,
		"badge_ok": badge_ok,
		"quality_ok": quality_ok,
		"fabric_ok": fabric_ok,
		"expected_form": expected_form,
		"summary": " · ".join(highlights),
	}


func _show_official_receipt(order: Dictionary, report: Dictionary, passed: bool, effect_text: String, allow_retry: bool = true) -> void:
	last_official_receipt = {
		"passed": passed,
		"stamp_text": "准予交旨" if passed else "核验驳回",
		"subtitle": "%s  ·  %s（%d 年）" % [String(order.get("name", "官府敕令")), String(_current_era().get("label", "")), _current_year()],
		"summary": String(report.get("summary", "")),
		"checks": report.get("items", []),
		"effect_text": effect_text,
		"allow_retry": allow_retry,
	}
	if is_instance_valid(official_receipt_panel):
		official_receipt_panel.show_receipt(last_official_receipt)


func _process_official_design(design: Dictionary) -> void:
	if garment_job_remaining >= 0.0:
		_show_notice("裁绣坊正在赶制上一件衣服，请稍候。", Color("e4b0a2"))
		return
	if not official_accepted:
		_show_notice("先接受朱批敕令，正式限期才会开始。", Color("e4b0a2"))
		return
	if official_complete or official_failed:
		_show_notice("当前敕令已结案。", Color("e4b0a2"))
		return
	var order := active_official_order
	var embroidery_bonus := master_system.embroidery_quality_bonus() if master_system != null else 0.0
	var design_quality := minf(100.0, float(design.get("quality", quality_current)) + embroidery_bonus)
	var report := _evaluate_official_checks(order, design, design_quality)
	if not bool(report["form_ok"]):
		court_performance = maxf(0.0, court_performance + float(order.get("exam_reject", -3)))
		_show_notice("礼部核验未过：形制与敕令不符。请改作%s。" % _form_name({"form": String(report["expected_form"])}), Color("e4b0a2"))
		_show_official_receipt(order, report, false, "朱批：形制不符，考成 %d。请对照官样图调整后再呈交。" % int(order.get("exam_reject", -3)), true)
		_update_hud()
		return
	if not bool(report["color_ok"]):
		court_performance = maxf(0.0, court_performance + float(order.get("exam_reject", -3)))
		_show_notice("礼部驳回：袍色应为%s，考成 −3。" % _resource_name(String(order.get("color", ""))), Color("e4b0a2"))
		_show_official_receipt(order, report, false, "朱批：染色有差，考成 %d。请对照官样图调换袍色后再呈交。" % int(order.get("exam_reject", -3)), true)
		_update_hud()
		return
	if not bool(report["badge_ok"]):
		court_performance = maxf(0.0, court_performance + float(order.get("exam_reject", -3)))
		_show_notice("礼部驳回：请按敕令选文禽或武兽补子，考成 −3。", Color("e4b0a2"))
		_show_official_receipt(order, report, false, "朱批：补子制式不符，考成 %d。请更换对应补子后再呈交。" % int(order.get("exam_reject", -3)), true)
		_update_hud()
		return
	if era_index > 0 and int(design.get("rank", 0)) != int(order.get("rank", 0)):
		_show_notice("礼部驳回：请按敕令所列品级制衣。", Color("e4b0a2"))
		return
	if era_index > 0 and String(design.get("badge_id", "")) != order.badge:
		_show_notice("敕令须用%d品%s补。" % [order.rank, _badge_label_for_order(order)])
		return
	var required_quality := float(order.get("quality_min", order.get("quality", 70)))
	if not bool(report["quality_ok"]):
		_show_notice("品质不足：当前 %d，敕令要求 ≥%d。" % [roundi(design_quality), int(order.get("quality", 70))], Color("e4b0a2"))
		_show_official_receipt(order, report, false, "朱批：工料品质暂未达标（要求 ≥%d 分），本次不扣考成。" % int(required_quality), true)
		return
	var fabric := String(design.get("material_id", "robe_fabric"))
	if fabric == "su_chou": fabric = "robe_fabric"
	if fabric == "robe_silk": fabric = "robe_fabric"
	if era_index == 2 and (fabric != "gold_brocade_robe_fabric" or not design.get("gold_thread", false)):
		_show_notice("御用朝服须选织金袍料并勾选金线。")
		return
	if era_index < 2 and fabric != "robe_fabric":
		_show_notice("官服请选普通袍料。")
		return
	var color_id := String(design.get("color_id", ""))
	var dyed_batches: Dictionary = warehouse.get("robe_fabric_color_batches", {})
	if _sample_color_matches(design, "fei_qiancao"):
		color_id = "fei_qiancao"
	elif _sample_color_matches(design, "qing_liaolan"):
		color_id = "official_blue"
	if fabric == "robe_fabric" and int(dyed_batches.get(color_id, 0)) <= 0:
		_show_notice("仓库没有%s袍料批次。请先用练丝与染色工序备料。" % _resource_name(color_id), Color("e4b0a2"))
		return
	if int(warehouse.get(fabric, 0)) <= 0 or int(warehouse.get("badge", 0)) <= 0:
		_show_notice("官单需袍料与对应补子，请配置练丝、织机与裁绣产线。", Color("e4b0a2"))
		return
	if not _consume_fabric(design, fabric, color_id):
		return
	warehouse["badge"] -= 1
	garment_job_route = "official"
	garment_job_order = order.duplicate(true)
	garment_job_order["_verified_checks"] = report["items"]
	garment_job_design = design.duplicate(true)
	garment_job_design["quality"] = design_quality
	garment_job_material = fabric
	garment_job_remaining = _production_seconds("embroidery_tailor")
	_show_notice("礼制核验通过，样衣送裁绣坊。成衣后方可落印交旨。", Color("f3db98"))
	_show_official_receipt(order, report, true, "朱批：各项吻合，样衣已送裁绣坊赶制；成衣后自动落印拨银并收录《大明衣冠图鉴》。", false)
	_update_hud()


func _deliver_civilian_order(order: Dictionary, design: Dictionary, material_id: String) -> void:
	var pricing: Dictionary = order.get("pricing", {})
	var preferences: Dictionary = order.get("preferences", {})
	var price: float
	var prestige_gain := 2.0
	var embroidery_bonus := master_system.embroidery_quality_bonus() if master_system != null else 0.0
	var quality := minf(100.0, float(design.get("quality", quality_current)) + embroidery_bonus)
	if bool(order.get("sample_order", false)):
		var costume_fit := float(pricing.get("fit_match", {}).get("costume", 1.25)) if String(design.get("shape_id", "")) == String(order.get("form", "")) else 1.0
		var color_fit := float(pricing.get("fit_mismatch", {}).get("color", 0.85))
		if _sample_color_in(String(design.get("color_id", "")), preferences.get("colors", [])):
			color_fit = float(pricing.get("fit_match", {}).get("color", 1.15))
		var expected_fabric := String(preferences.get("fabric", "su_chou"))
		var selected_fabric := "su_chou" if material_id in ["robe_fabric", "su_chou", "robe_silk"] else ("cotton_plain" if material_id in ["cotton_cloth", "cotton_plain"] else material_id)
		var fabric_fit := float(pricing.get("fit_mismatch", {}).get("fabric", 0.90))
		if _sample_material_matches(selected_fabric, expected_fabric):
			fabric_fit = float(pricing.get("fit_match", {}).get("fabric", 1.10))
		var bounds: Array = pricing.get("fit_clamp", [0.6, 1.6])
		var fit := clampf(costume_fit * color_fit * fabric_fit, float(bounds[0]), float(bounds[1]))
		var quality_factor := 0.75 + quality * 0.007
		var fashion := float(pricing.get("era_trend", 1.05))
		price = snappedf(float(pricing.get("base_price_liang", 6.0)) * fit * quality_factor * fashion, 0.01)
		var prestige_rule: Dictionary = pricing.get("prestige_rule", {})
		prestige_gain = float(prestige_rule.get("prestige", 3)) if quality >= float(prestige_rule.get("quality_gte", 75)) else 0.0
		sample_civilian_complete = era_index == 0
		civilian_order_accepted = false
	else:
		var quality_factor := float(design.get("quality_multiplier", clampf(quality / 70.0, 0.8, 1.45)))
		var fit := float(design.get("customer_fit", 1.2))
		var fashion := float(design.get("era_fashion_multiplier", [1.0, 1.08, 1.15][era_index]))
		price = float(design.get("estimated_price", float(order.get("payout", 36.0)) * fit * quality_factor * fashion))
	var commerce_mult := master_system.civilian_revenue_multiplier() if master_system != null else 1.0
	if commerce_mult > 1.0:
		price = snappedf(price * commerce_mult, 0.01)
	if order.get("era", era_index) == era_index:
		if ledger.partner and era_index > 0:
			price *= 1.3
		if era_index == 1 and design.get("gold_thread", false):
			price += 16
		ledger.record_delivery(self, design, material_id, true)
	silver += price
	ritual_reputation += prestige_gain
	civilian_order_index += 1
	var rec := _record_to_compendium(design, "civilian", material_id, price, String(order.get("name", "")))
	var bonus_tag := "（含名匠增益）" if (embroidery_bonus > 0.0 or commerce_mult > 1.0) else ""
	var book_tag := " · 新收录《大明衣冠图鉴》" if bool(rec.get("is_new", false)) else ""
	_show_notice("民单成交：%s +%.2f 两%s%s%s。" % [_resource_name(material_id), price, "，礼序声望 +%d" % int(prestige_gain) if prestige_gain > 0.0 else "", bonus_tag, book_tag], Color("f1ddb0"))
	var next_orders := [
		{"name": "士人冠礼 · 交领道袍", "form": "scholar_dao_robe", "payout": 43.0, "identity": "scholar"},
		{"name": "百姓四时 · 素布衣", "form": "commoner_plain_clothes", "payout": 31.0, "identity": "commoner"},
		{"name": "良家昏礼 · 亲迎吉服", "form": "female_wedding_attire", "payout": 54.0, "identity": "wedding"},
	]
	if era_index == 0 and order.get("id", "") == "ord_civil_scholar_01":
		sample_civilian_complete = false
		active_civilian_order = _runtime_civilian_order(womens_sample)
	elif era_index == 0:
		active_civilian_order = {} if bool(order.get("sample_order", false)) else next_orders[civilian_order_index % next_orders.size()]
	_update_hud()


func _sample_color_in(color_id: String, options: Array) -> bool:
	for option in options:
		if _sample_color_matches({"color_id": color_id, "color_name": ""}, String(option)):
			return true
	return false


func _sample_material_matches(selected: String, expected: String) -> bool:
	if selected == expected:
		return true
	return selected in ["su_chou", "robe_fabric", "robe_silk"] and expected in ["su_chou", "robe_fabric", "robe_silk"]


func _fail_official_order() -> void:
	if official_failed or official_complete:
		return
	official_failed = true
	official_accepted = false
	var penalty := float(active_official_order.get("penalty", 20))
	var fine := float(active_official_order.get("fine", 25))
	court_performance = maxf(0.0, court_performance - penalty)
	silver -= fine
	if garment_job_route == "official":
		garment_job_remaining = -1.0
		garment_job_route = ""
		garment_job_order.clear()
		garment_job_design.clear()
		garment_job_material = ""
	if era_index == 0:
		debuff_time = 60.0
	elif era_index == 1:
		debuff_time = 45.0
		artisans = maxi(1, artisans - 1)
		assigned_artisans = mini(assigned_artisans, artisans)
	else:
		if court_performance < 40.0:
			_end_run()
	_show_notice("官府敕令逾期！罚银 -%d 两，考成 -%d。问责已启动。" % [int(fine), int(penalty)], Color("fff0cb"))
	_update_hud()


func _has_workshop(type_id: String) -> bool:
	for cell in _all_building_cells():
		if String((occupied[cell] as Dictionary).get("type", "")) == _canonical_type(type_id):
			return true
	return false


func _open_market() -> void:
	var item := "cotton"
	if current_phase >= 4:
		item = "gold_thread"
	elif current_phase >= 3:
		item = "silkworm_cocoons"
	elif current_phase >= 2:
		item = "plant_dye"
	var prices := {"cotton": 2.0, "ramie": 2.0, "plant_dye": 3.0, "silkworm_cocoons": 5.0, "gold_thread": 9.0 if ledger.partner else 12.0}
	if silver < prices[item]:
		_show_notice("库银不足，不能采买。", Color("e4b0a2"))
		return
	silver -= prices[item]
	warehouse[item] = int(warehouse.get(item, 0)) + 1
	_show_notice("采买%s：-%s 两。" % [_resource_name(item), _silver_text(prices[item])], Color("d9c89c"))
	_update_hud()


func _form_name(design: Dictionary) -> String:
	var form := String(design.get("garment_form_id", design.get("form", "")))
	return String(rules.get("garment_forms", {}).get(form, {}).get("label", form))


func _resource_name(id: String) -> String:
	return String(RESOURCE_NAMES.get(id, id))


func _silver_text(value: float) -> String:
	return str(roundi(value))


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 20
	add_child(ui_layer)
	main_panel = Control.new()
	main_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(main_panel)
	_build_header()
	_build_task_panel()
	_build_left_panel()
	_build_right_panel()
	_build_toolbar()
	_build_notice()
	_build_preview_banner()
	var panel_script: Script = load(GARMENT_PANEL_FILE) as Script if ResourceLoader.exists(GARMENT_PANEL_FILE) else null
	if panel_script:
		design_panel_script = panel_script
		design_panel = panel_script.new() as Control
		design_panel.name = "GarmentDesignPanel"
		design_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		design_panel.offset_left = -450.0
		design_panel.offset_top = -340.0
		design_panel.offset_right = 450.0
		design_panel.offset_bottom = 340.0
		design_panel.visible = false
		ui_layer.add_child(design_panel)
		if design_panel.has_signal("design_confirmed"):
			design_panel.connect("design_confirmed", _on_design_confirmed)
	else:
		_show_notice("衣冠设计台资源仍在整理，请稍候。", Color("e4b0a2"))
	master_panel = MasterPanelScript.new()
	master_panel.name = "MasterCraftsmanPanel"
	master_panel.visible = false
	ui_layer.add_child(master_panel)
	master_panel.train_requested.connect(_on_master_train_requested)
	master_panel.chief_toggled.connect(_on_master_chief_toggled)
	master_panel.apprentice_selected.connect(_on_master_apprentice_selected)
	master_panel.focus_resident_requested.connect(_focus_resident_by_id)
	compendium_panel = CompendiumPanelScript.new()
	compendium_panel.name = "GarmentCompendiumPanel"
	compendium_panel.visible = false
	ui_layer.add_child(compendium_panel)
	compendium_panel.entry_renamed.connect(_on_compendium_entry_renamed)
	compendium_panel.entry_name_reset.connect(_on_compendium_entry_name_reset)
	compendium_panel.challenge_official_requested.connect(_on_compendium_challenge_official)
	official_receipt_panel = OfficialReceiptScript.new()
	official_receipt_panel.name = "OfficialReceiptPanel"
	official_receipt_panel.visible = false
	ui_layer.add_child(official_receipt_panel)
	official_receipt_panel.retry_requested.connect(func(): _open_office_panel())
	tutorial_panel = TutorialPanelScript.new()
	tutorial_panel.name = "TutorialPanel"
	tutorial_panel.visible = false
	ui_layer.add_child(tutorial_panel)
	tutorial_panel.tutorial_finished.connect(_on_tutorial_finished)


func _panel(parent: Control, fill: Color = Color(0.12, 0.16, 0.14, 0.94), edge: Color = Color(0.67, 0.53, 0.32)) -> PanelContainer:
	var result := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	result.add_theme_stylebox_override("panel", style)
	parent.add_child(result)
	return result


func _label(parent: Control, text: String, size: int = 16, color: Color = Color("eadfca")) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, action: Callable, compact: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(96 if compact else 112, 34)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color("f1e7cf"))
	button.add_theme_color_override("font_hover_color", Color("fff4d7"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("29352e")
	normal.border_color = Color("776344")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	normal.set_content_margin_all(5)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("405046")
	button.add_theme_stylebox_override("hover", hover)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _build_header() -> void:
	var card := _panel(main_panel, Color(0.11, 0.15, 0.13, 0.97), Color("c6a76e"))
	card.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	card.offset_left = 18
	card.offset_right = -18
	card.offset_top = 12
	card.offset_bottom = 72
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	card.add_child(row)
	var title := _label(row, "大明织造录", 25, Color("f3d99d"))
	title.custom_minimum_size.x = 170
	var subtitle := _label(row, "官营织造 · 礼乐文明", 15, Color("c8c3aa"))
	subtitle.custom_minimum_size.x = 205
	era_text = _label(row, "永乐·礼制重建", 17, Color("e4d1a2"))
	era_text.custom_minimum_size.x = 220
	clock_text = _label(row, "1409 年 · 1×", 17, Color("efe5d0"))
	clock_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_metrics = _label(row, "库银 180 两  ·  匠人 0/4  ·  考成 65  ·  礼序 0", 16, Color("f0e7d7"))
	header_metrics.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header_metrics.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _build_task_panel() -> void:
	task_panel = _panel(main_panel, Color(0.36, 0.12, 0.11, 0.97), Color("d9b46d"))
	task_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	task_panel.offset_left = 322
	task_panel.offset_right = -322
	task_panel.offset_top = 82
	task_panel.offset_bottom = 143
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	task_panel.add_child(row)
	var icon := _label(row, "敕令", 18, Color("fff0c2"))
	icon.custom_minimum_size.x = 70
	task_text = _label(row, "", 15, Color("fff1da"))
	task_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	task_progress = ProgressBar.new()
	task_progress.custom_minimum_size = Vector2(170, 14)
	task_progress.show_percentage = false
	row.add_child(task_progress)
	var button := _button(row, "敕令核验", func(): _open_office_panel(), true)
	button.custom_minimum_size.x = 96


func _build_left_panel() -> void:
	var card := _panel(main_panel, Color(0.12, 0.16, 0.14, 0.96), Color("9b8054"))
	card.anchor_left = 0.0
	card.anchor_top = 0.0
	card.anchor_right = 0.0
	card.anchor_bottom = 1.0
	card.offset_left = 18
	card.offset_top = 154
	card.offset_right = 296
	card.offset_bottom = -142
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	box.add_child(title_row)
	var panel_title := _label(title_row, "坊市经营", 19, Color("edd49b"))
	panel_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tutorial_button = _button(title_row, "掌柜教习", func(): _open_tutorial(), true)
	tutorial_button.custom_minimum_size = Vector2(86, 26)
	tutorial_button.add_theme_font_size_override("font_size", 12)
	tutorial_button.tooltip_text = "重看新手教学（F1）"
	phase_text = _label(box, "工艺阶段：第一阶 · 棉麻", 14, Color("b9c8a9"))
	status_text = _label(box, "建造农圃、织机坊与裁绣坊，完成首件民服。", 13, Color("ded8c6"))
	_label(box, "仓库", 16, Color("dfc68f"))
	warehouse_text = _label(box, "", 13, Color("e8e1d1"))
	warehouse_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var divider := HSeparator.new()
	box.add_child(divider)
	_button(box, "衣冠设计台", func(): _open_civilian_design())
	master_panel_button = _button(box, "名匠堂 · 师徒与匠首", func(): _open_master_panel())
	master_panel_button.modulate = Color("f6e3b3")
	compendium_button = _button(box, "大明衣冠图鉴", func(): _open_compendium_panel())
	compendium_button.modulate = Color("e8dfbe")
	_button(box, "采买当前阶段原料", func(): _open_market())
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 4)
	box.add_child(controls)
	_button(controls, "暂停 / 继续", func(): paused = not paused; _update_hud(), true)
	_button(controls, "1×", func(): time_speed = 1.0; paused = false; _update_hud(), true)
	_button(controls, "2×", func(): time_speed = 2.0; paused = false; _update_hud(), true)
	ledger_button = _button(box, "经营账簿", func(): ledger.open(self))
	event_button = _button(box, "局志 · 事件订单", func(): _open_event_board())
	var views := HBoxContainer.new()
	box.add_child(views)
	_button(views, "织造署", _focus_office, true)
	_button(views, "全图俯览", _focus_overview, true)


func _build_right_panel() -> void:
	var card := _panel(main_panel, Color(0.12, 0.16, 0.14, 0.96), Color("9b8054"))
	card.anchor_left = 1.0
	card.anchor_top = 0.0
	card.anchor_right = 1.0
	card.anchor_bottom = 1.0
	card.offset_left = -304
	card.offset_top = 154
	card.offset_right = -18
	card.offset_bottom = -142
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	_label(box, "礼单与作坊", 19, Color("edd49b"))
	order_text = _label(box, "", 14, Color("e8e1d1"))
	selection_text = _label(box, "点击作坊查看运行状态。", 13, Color("bfc5b0"))
	selection_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	practice_order_button = _button(box, "练习单 · 试制道袍", func(): _open_practice_order())
	official_order_button = _button(box, "接受朱批岁造敕令", func(): _open_office_panel())
	civilian_order_button = _button(box, "承接书生道袍民单", func(): _open_civilian_design())
	_label(box, "操作", 15, Color("d1bb89"))
	_label(box, "左键落建造 · 右键拆除\n点击人物或信息框可改名\n中键拖动镜头 · 滚轮缩放\nR 旋转建筑 · Ctrl+Shift+1/2/3 跳幕", 12, Color("c7c8b9"))


func _build_toolbar() -> void:
	var card := _panel(main_panel, Color(0.10, 0.14, 0.13, 0.97), Color("a88b5d"))
	card.anchor_left = 0.5
	card.anchor_top = 1.0
	card.anchor_right = 0.5
	card.anchor_bottom = 1.0
	card.offset_left = -535
	card.offset_top = -132
	card.offset_right = 535
	card.offset_bottom = -18
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 3)
	card.add_child(outer)
	var heading := _label(outer, "建造与织造 · 选中作坊后点击空地", 13, Color("dfca9f"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	outer.add_child(row)
	for type_id_value in palette_order:
		var type_id := String(type_id_value)
		if not building_types.has(type_id):
			continue
		var info: Dictionary = building_types[type_id]
		var label := String(info.get("label", type_id))
		var cost := int(info.get("cost", info.get("cost_taels", 0)))
		var text := "%s\n%d两" % [label, cost]
		var button := _button(row, text, func(): _select_build_type(type_id), true)
		button.custom_minimum_size = Vector2(98, 54)
		button.tooltip_text = "%s · %d 两 · %d 匠人" % [label, cost, _artisans_for(type_id)]
		build_buttons[type_id] = button


func _build_notice() -> void:
	notice_panel = _panel(main_panel, Color(0.14, 0.18, 0.15, 0.96), Color("b89b67"))
	notice_panel.anchor_left = 0.5
	notice_panel.anchor_top = 0.0
	notice_panel.anchor_right = 0.5
	notice_panel.anchor_bottom = 0.0
	notice_panel.offset_left = -258
	notice_panel.offset_top = 153
	notice_panel.offset_right = 258
	notice_panel.offset_bottom = 197
	notice_label = _label(notice_panel, "", 16, Color("eee2c9"))
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_panel.visible = false


func _build_preview_banner() -> void:
	preview_banner = _panel(main_panel, Color(0.15, 0.21, 0.25, 0.95), Color("c6a25c"))
	preview_banner.anchor_left = 0.5
	preview_banner.anchor_top = 0.0
	preview_banner.anchor_right = 0.5
	preview_banner.anchor_bottom = 0.0
	preview_banner.offset_left = -290
	preview_banner.offset_top = 204
	preview_banner.offset_right = 290
	preview_banner.offset_bottom = 248
	preview_banner_label = _label(preview_banner, "", 13, Color("f3dfa8"))
	preview_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_banner.visible = false


func _select_build_type(type_id: String) -> void:
	selected_type = type_id
	for key in build_buttons:
		var button: Button = build_buttons[key]
		button.modulate = Color("f3dda6") if String(key) == type_id else Color.WHITE
	_show_notice("选中%s。左键点击可建地块。R 可旋转。" % String(building_types.get(type_id, {}).get("label", type_id)), Color("e3d4ad"))


func _focus_office() -> void:
	camera_target = Vector3(0, build_y + 2.0, (2.5 - 11.5) * cell_size + 14.0)
	camera_distance = 18.0
	_update_camera()


func _focus_overview() -> void:
	camera_target = Vector3(0.0, build_y, 0.0)
	camera_distance = 240.0
	camera_pitch = deg_to_rad(56.0)
	_update_camera()


func _update_camera() -> void:
	if not camera:
		return
	var horizontal := cos(camera_pitch) * camera_distance
	var vertical := sin(camera_pitch) * camera_distance
	var offset := Vector3(sin(camera_yaw) * horizontal, vertical, cos(camera_yaw) * horizontal)
	camera.position = camera_target + offset
	camera.look_at(camera_target, Vector3.UP)


func _update_hover() -> void:
	if not camera or not hover_mark:
		return
	if is_instance_valid(tutorial_panel) and tutorial_panel.is_open():
		hovered_resident = null
		if resident_card:
			resident_card.hide()
		hover_mark.hide()
		return
	if editing_resident != null:
		hovered_resident = editing_resident
		if resident_card:
			resident_card.hide()
		hover_mark.hide()
		_position_resident_popup(resident_editor, editing_resident)
		return
	var mouse := get_viewport().get_mouse_position()
	var hovered_ui := get_viewport().gui_get_hovered_control()
	var on_resident_card := hovered_ui != null and resident_card != null and (hovered_ui == resident_card or resident_card.is_ancestor_of(hovered_ui))
	var previous := hovered_resident
	hovered_resident = null
	var modal_open := (design_panel and design_panel.visible) or (master_panel and master_panel.visible) or (compendium_panel and compendium_panel.visible) or (official_receipt_panel and official_receipt_panel.visible) or (tutorial_panel and tutorial_panel.is_open())
	if not mouse_pan and not modal_open:
		if hovered_ui == null:
			var picked := _pick_resident(mouse)
			if picked != null:
				hovered_resident = picked
			elif previous != null and _cursor_in_resident_bridge(mouse, previous):
				hovered_resident = previous
		elif on_resident_card and previous != null:
			hovered_resident = previous
	resident_card.visible = hovered_resident != null
	if hovered_resident:
		hover_mark.hide()
		resident_text.text = hovered_resident.hover_summary()
		_position_resident_popup(resident_card, hovered_resident)
		return
	var origin := camera.project_ray_origin(mouse)
	var direction := camera.project_ray_normal(mouse)
	var hit: Variant = Plane(Vector3.UP, build_y + 0.05).intersects_ray(origin, direction)
	if hit == null or typeof(hit) != TYPE_VECTOR3:
		hover_mark.visible = false
		return
	var cell := _world_to_cell(hit)
	if cell.x < 0 or cell.x >= grid_size or cell.y < 0 or cell.y >= grid_size:
		hover_mark.visible = false
		return
	hover_mark.position = _cell_to_world(cell, build_y + 0.09)
	hover_mark.visible = true


func _show_notice(message: String, color: Color = Color("eee2c9"), duration: float = 3.4) -> void:
	last_notice = message
	if not notice_label:
		return
	notice_label.text = message
	notice_label.add_theme_color_override("font_color", color)
	notice_timer = duration
	notice_panel.visible = true


func _selection_description(cell: Vector2i, record: Dictionary) -> String:
	var type_id := String(record.get("type", ""))
	var label := String(building_types.get(type_id, {}).get("label", record.get("label", type_id)))
	var progress := float(record.get("progress", 0.0))
	var crop := String(record.get("crop", ""))
	var lines := [label, "格 (%d,%d) · 已派匠人 %d" % [cell.x, cell.y, _artisans_for(type_id)]]
	if not crop.is_empty():
		lines.append("当前作物：%s" % _resource_name(crop))
	if _has_water_bonus(cell):
		lines.append("活水漂清已生效 · 产速 +25% / 品质 +15")
	lines.append("工序进度：%d%%" % int(progress / maxf(_production_seconds(type_id), 1.0) * 100.0))
	return "\n".join(lines)


func _warehouse_string() -> String:
	var ids := ["grain", "cotton", "ramie"]
	if era_index == 1: ids.append("gold_thread")
	if current_phase >= 2: ids.append("plant_dye")
	if current_phase >= 3: ids.append_array(["silkworm_cocoons", "raw_silk", "robe_fabric", "robe_fabric_official_blue", "badge"])
	if chronicle.is_order_unlocked("yongle_colored_gauze") or int(warehouse.get("colored_gauze", 0)) > 0:
		ids.append("colored_gauze")
	if current_phase >= 4: ids.append_array(["gold_thread", "brocade_robe_fabric", "gold_brocade_robe_fabric", "gold_badge"])
	ids.append_array(["cotton_cloth", "ramie_cloth", "colored_cloth", "garment"])
	var lines: Array[String] = []
	for id in ids:
		if id == "robe_fabric_official_blue":
			var color_id := "official_blue" if era_index == 0 else "fei_qiancao"
			var batches: Dictionary = warehouse.get("robe_fabric_color_batches", {})
			lines.append("%s袍料  %d" % [_resource_name(color_id), int(batches.get(color_id, 0))])
		else:
			lines.append("%s  %d" % [_resource_name(id), int(warehouse.get(id, 0))])
	return "　 ·  ".join(lines)


func _update_hud() -> void:
	if not is_instance_valid(ui_layer):
		return
	var era: Dictionary = _current_era()
	var year := _current_year()
	era_text.text = String(era["label"])
	var time_paused := paused or _is_modal_open()
	clock_text.text = "%d 年 · %s · %s" % [year, ("事件暂停" if is_instance_valid(event_dialog) else "暂停") if time_paused else ("2×" if time_speed > 1.0 else "1×"), "%02d:%02d" % [int((float(era["duration"]) - era_elapsed) / 60.0), int(fmod(float(era["duration"]) - era_elapsed, 60.0))]]
	header_metrics.text = "库银 %s 两  ·  匠人 %d/%d  ·  考成 %d  ·  礼序 %d" % [_silver_text(silver), assigned_artisans, artisans, roundi(court_performance), roundi(ritual_reputation)]
	phase_text.text = "工艺阶段：%s" % ["第一阶 · 棉麻", "第二阶 · 草木染", "第三阶 · 蚕茧生丝", "第四阶 · 金线花楼"][current_phase - 1]
	ledger_button.text = "账簿 · " + ledger.summary(self)
	if is_instance_valid(event_button):
		var active_count: int = chronicle.active_order_count()
		event_button.text = "局志 · 事件订单（%d）" % active_count if active_count > 0 else "局志 · 事件订单"
	if is_instance_valid(preview_banner):
		if transition_legacy_timer > 0.0 and transition_legacy != "":
			preview_banner_label.text = transition_legacy.replace("\n", " · ")
			preview_banner.visible = true
		elif era_index < ERA_DATA.size() - 1 and chronicle.warned_eras.has(era_index):
			var next_preview: Dictionary = chronicle.era_preview(era_index + 1)
			var rem := maxi(0, ceili(float(era["duration"]) - era_elapsed))
			preview_banner_label.text = "预告：%s 将于 %d 秒后启幕" % [str(next_preview.get("label", "")), rem]
			preview_banner.visible = true
		else:
			preview_banner.visible = false
	warehouse_text.text = _warehouse_string()
	var civilian_order := active_civilian_order
	var official_order := active_official_order
	var civilian_state := "已完工" if sample_civilian_complete else ("待承接" if not civilian_order_accepted else "裁绣中" if garment_job_route == "civilian" else "已承接")
	var civilian_price := float(civilian_order.get("pricing", {}).get("base_price_liang", civilian_order.get("payout", 0.0)))
	var official_state := "已结案" if official_complete else ("已逾期，问责中" if official_failed else ("限期 " + _remaining_clock() if official_accepted else "待承接 · 接单后启计"))
	order_text.text = "民间礼单\n%s\n基价 %.1f 两 · %s\n\n官府敕令\n%s\n%s" % [String(civilian_order.get("name", "本幕民间订单已结")), civilian_price, civilian_state, String(official_order.get("name", _current_official_name())), official_state]
	if era_index == 0:
		task_text.text = "%s  ·  请依工作台左上角官样图自行搭配（交付后礼部核验）  ·  %s" % [String(official_order.get("name", "官府敕令")), official_state]
	else:
		var extra_requirement := "／织金袍料＋金线" if era_index == 2 else ""
		task_text.text = "%s  ·  要求：%s／%s／%s／品质≥%d%s  ·  %s" % [String(official_order.get("name", "官府敕令")), _form_name({"form": official_order.get("form", "")}), _resource_name(String(official_order.get("color", "qing_liaolan"))), ("虎补" if era_index == 1 else ("仙鹤补" if era_index == 2 else "文禽补")), int(official_order.get("quality_min", official_order.get("quality", 70))), extra_requirement, official_state]
	var max_time := float(official_order.get("duration", 360.0))
	task_progress.value = 100.0 * official_remaining / maxf(max_time, 1.0) if official_accepted else 100.0
	if official_accepted and official_remaining <= max_time * 0.25 and not official_complete:
		var pulse := 0.82 + 0.18 * (0.5 + 0.5 * sin(run_elapsed * 6.5))
		task_panel.modulate = Color(1.0, pulse, pulse)
	else:
		task_panel.modulate = Color.WHITE
	var remaining_worker := artisans - assigned_artisans
	if era_index == 0:
		status_text.text = "余匠 %d · 点农圃改种，点账簿查目标" % remaining_worker
	elif era_index == 1:
		status_text.text = "余匠 %d · %s\n%s" % [remaining_worker, ledger.audit_note, ledger.ration_note]
	else:
		status_text.text = "余匠 %d · %s" % [remaining_worker, ledger.tax_note]
	if era_index == 2 and not flood_legacy.is_empty() and era_elapsed < 45.0:
		status_text.text = "剩余匠人 %d · 弘治遗事\n%s" % [remaining_worker, flood_legacy]
	if is_instance_valid(practice_order_button):
		practice_order_button.disabled = practice_complete
		practice_order_button.text = "练习单 · 已通过" if practice_complete else "练习单 · 试制道袍"
	if is_instance_valid(official_order_button):
		official_order_button.disabled = official_complete or official_failed
		official_order_button.text = "打开官单设计台" if official_accepted else "接受朱批岁造敕令"
	if is_instance_valid(civilian_order_button):
		civilian_order_button.disabled = sample_civilian_complete
		var garment := "女子常服" if civilian_order.get("id", "") == "ord_civil_nvzi_01" else "书生道袍"
		civilian_order_button.text = "本幕民单 · 已完工" if sample_civilian_complete else ("继续民单画样" if civilian_order_accepted else "承接%s民单" % garment)
	if is_instance_valid(compendium_button) and compendium_system != null:
		var count := compendium_system.entries.size()
		compendium_button.text = "大明衣冠图鉴（%d）" % count if count > 0 else "大明衣冠图鉴"
	for type_id in build_buttons:
		var info: Dictionary = building_types[type_id]
		var level := int(info.get("unlock_phase", 1))
		var event_gate := str(info.get("event_gate", ""))
		var locked_by_event := event_gate != "" and not chronicle.is_order_unlocked(event_gate)
		build_buttons[type_id].disabled = level > current_phase or locked_by_event or (String(type_id) == "jacquard_loom" and current_phase < 4)
		if String(type_id) == selected_type:
			build_buttons[type_id].modulate = Color("f3dda6")


func _current_official_name() -> String:
	var names := ["永乐朝会 · 三品文官圆领补服", "弘治赈务 · 四品武官曳撒", "万历大典 · 一品仙鹤织金朝服"]
	return names[era_index]


func _remaining_clock() -> String:
	var seconds := maxi(0, int(official_remaining))
	return "%02d:%02d" % [seconds / 60, seconds % 60]


func run_grid_selftest() -> void:
	var counts := {"river": 0, "bridge": 0, "office": 0, "road": 0, "buildable": 0}
	for gx in range(grid_size):
		for gy in range(grid_size):
			counts[_cell_kind(Vector2i(gx, gy))] += 1
	var passed: bool = grid_size == 24 and is_equal_approx(cell_size, 7.0) and counts["river"] == 20 and counts["bridge"] == 4 and counts["office"] == 4 and counts["road"] == 42 and counts["buildable"] == 506 and silver == 180.0 and artisans == 4
	print("[MING_GRID_SELFTEST] %s · 24×24 / 7m · %s" % ["PASS" if passed else "FAIL", str(counts)])
	get_tree().quit(0 if passed else 2)
