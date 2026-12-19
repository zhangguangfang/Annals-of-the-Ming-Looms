extends Control

const MasterSystem := preload("res://scripts/MasterCraftsmanSystem.gd")

signal train_requested(master_id: String)
signal chief_toggled(master_id: String, post_id: String)
signal apprentice_selected(master_id: String, resident_id: String)
signal focus_resident_requested(resident_id: String)
signal panel_closed

var _summary_label: Label
var _silver_label: Label
var _cards_grid: GridContainer
var _chronicle_label: Label
var _retired_label: Label
var _suppress_signals := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.05, 0.08, 0.07, 0.68)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var window := _make_panel(center, Color(0.11, 0.15, 0.13, 0.98), Color("d9b672"), 2, 16)
	window.custom_minimum_size = Vector2(1080, 680)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 10)
	window.add_child(root_box)

	# 标题栏
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	root_box.add_child(header)
	var title := _make_label(header, "织造局 · 名匠堂", 22, Color("f3d99d"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_silver_label = _make_label(header, "库银 180 两", 15, Color("e6d8b3"))
	var close_btn := _make_button(header, "关闭 (ESC)", func(): close_panel(), 108, 32)
	close_btn.modulate = Color("f0dfc0")

	# 全城加成总览
	var summary_card := _make_panel(root_box, Color(0.08, 0.12, 0.10, 0.94), Color("7f6a46"), 1, 10)
	var summary_box := VBoxContainer.new()
	summary_box.add_theme_constant_override("separation", 3)
	summary_card.add_child(summary_box)
	_summary_label = _make_label(summary_box, "", 15, Color("f5e4b7"), true)
	_make_label(summary_box, "提示：培养名匠、授予匠首职位或结为师徒后激活对应经营加成；时代更替时老匠荣休，亲传弟子将继承技艺与匠首之位。", 12, Color("b4c2aa"), true)

	# 名匠卡片网格
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1040, 405)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_box.add_child(scroll)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 2
	_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("h_separation", 12)
	_cards_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_cards_grid)

	# 底部传承志
	var footer := _make_panel(root_box, Color(0.08, 0.11, 0.10, 0.94), Color("6e5d3f"), 1, 10)
	footer.custom_minimum_size = Vector2(0, 114)
	var footer_box := VBoxContainer.new()
	footer_box.add_theme_constant_override("separation", 4)
	footer.add_child(footer_box)
	var footer_head := HBoxContainer.new()
	footer_box.add_child(footer_head)
	var log_title := _make_label(footer_head, "织造局传承志", 14, Color("e8cf96"))
	log_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_retired_label = _make_label(footer_head, "荣休名匠：0 位", 12, Color("b7c0a8"))
	_chronicle_label = _make_label(footer_box, "", 12, Color("dcd6c4"), true)


func open_panel() -> void:
	visible = true


func close_panel() -> void:
	if not visible:
		return
	visible = false
	panel_closed.emit()


func refresh_view(system: MasterSystem, residents: Array, silver: float, era_label: String) -> void:
	if system == null or not is_instance_valid(_cards_grid):
		return
	_suppress_signals = true
	_silver_label.text = "%s  ·  库银 %d 两" % [era_label, roundi(silver)]
	_summary_label.text = "全城名匠加成（在任匠首 %d/4）：%s" % [system.active_chief_count(), system.summary_line()]

	for child in _cards_grid.get_children():
		child.queue_free()

	for item in system.masters:
		_build_master_card(system, item, residents, silver)

	_retired_label.text = "荣休名匠：%d 位" % system.retired_masters.size()
	var lines: Array[String] = []
	for i in mini(4, system.chronicles.size()):
		lines.append("• " + system.chronicles[i])
	_chronicle_label.text = "\n".join(lines)
	_suppress_signals = false


func _build_master_card(system: MasterSystem, item: Dictionary, residents: Array, silver: float) -> void:
	var master_id := String(item["id"])
	var rid := String(item["resident_id"])
	var person: Node = _find_resident(residents, rid)
	var display_name := str(person.display_name) if person else String(item["fallback_name"])
	var age_val := int(person.age) if person else 40
	var level := int(item["skill_level"])
	var post := String(item.get("chief_post", ""))
	var preferred_post := String(item.get("preferred_post", ""))
	var post_label := String(MasterSystem.CHIEF_POSTS.get(preferred_post, {}).get("label", "匠首"))
	var is_chief := not post.is_empty()
	var edge := Color("f0c975") if is_chief else Color("8b754f")

	var card := _make_panel(_cards_grid, Color(0.13, 0.18, 0.15, 0.96), edge, 2 if is_chief else 1, 12)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)

	# 顶部信息行
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)
	var badge := "★ " if is_chief else ""
	var name_lbl := _make_label(top, "%s%s（%s · %d岁）" % [badge, display_name, String(item["title"]), age_val], 16, Color("ffebbf"))
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var gen_lbl := _make_label(top, "第%d代" % int(item.get("generation", 1)), 12, Color("b9c8a9"))
	gen_lbl.custom_minimum_size.x = 40
	_make_button(top, "寻访", func(): focus_resident_requested.emit(rid), 58, 26)

	# 技艺与效果
	var level_text := String(MasterSystem.LEVEL_TITLES[clampi(level - 1, 0, MasterSystem.LEVEL_TITLES.size() - 1)])
	var effect_text := _master_effect_summary(system, item)
	_make_label(box, "技艺：%s  |  特长：%s" % [level_text, String(item["specialty_label"])], 13, Color("eadfca"))
	_make_label(box, effect_text, 12, Color("d8e5b9") if system.effective_power(item) > 0.0 else Color("a8b1a0"))

	# 当前生活轨迹
	var activity := str(person.activity_text) if person and not str(person.activity_text).is_empty() else "巡行官道候命"
	if person and not str(person.carrying).is_empty():
		activity += "（携%s）" % str(person.carrying)
	_make_label(box, "城中动态：%s" % activity, 12, Color("c4ccb8"))

	# 培养与授匠首操作
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	box.add_child(action_row)
	var cost := system.train_cost(master_id)
	var train_text := "已达五阶国手" if level >= MasterSystem.MAX_SKILL_LEVEL else "培养研习（%d两）" % roundi(cost)
	var train_btn := _make_button(action_row, train_text, func(): train_requested.emit(master_id), 146, 30)
	train_btn.disabled = level >= MasterSystem.MAX_SKILL_LEVEL or silver < cost
	train_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var chief_text := "卸任%s" % String(MasterSystem.CHIEF_POSTS[post]["label"]) if is_chief else "授予%s" % post_label
	var next_post := "" if is_chief else preferred_post
	var chief_btn := _make_button(action_row, chief_text, func(): chief_toggled.emit(master_id, next_post), 146, 30)
	chief_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if is_chief:
		chief_btn.modulate = Color("f7dfa1")

	# 师徒传承行
	var mentor_row := HBoxContainer.new()
	mentor_row.add_theme_constant_override("separation", 8)
	box.add_child(mentor_row)
	var mentor_lbl := _make_label(mentor_row, "亲传弟子", 13, Color("dfca9f"))
	mentor_lbl.custom_minimum_size.x = 60

	var option := OptionButton.new()
	option.focus_mode = Control.FOCUS_NONE
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.custom_minimum_size = Vector2(150, 28)
	option.add_theme_font_size_override("font_size", 13)
	option.add_item("暂未收徒")
	option.set_item_metadata(0, "")
	var current_apprentice := String(item.get("apprentice_resident_id", ""))
	var selected_idx := 0
	var candidates := system.eligible_apprentices(master_id, residents)
	for candidate in candidates:
		var cid := str(candidate.resident_id)
		var idx := option.item_count
		option.add_item("%s（%s · %d岁）" % [str(candidate.display_name), str(candidate.job), int(candidate.age)])
		option.set_item_metadata(idx, cid)
		if cid == current_apprentice:
			selected_idx = idx
	option.select(selected_idx)
	option.item_selected.connect(func(index: int):
		if _suppress_signals:
			return
		var chosen_id := str(option.get_item_metadata(index))
		apprentice_selected.emit(master_id, chosen_id)
	)
	mentor_row.add_child(option)

	var progress_val := int(item.get("apprentice_progress", 0))
	var progress_lbl := _make_label(mentor_row, "传艺 %d%%" % progress_val if not current_apprentice.is_empty() else "待立师徒", 12, Color("d8e5b9") if not current_apprentice.is_empty() else Color("98a293"))
	progress_lbl.custom_minimum_size.x = 68


func _master_effect_summary(system: MasterSystem, item: Dictionary) -> String:
	var power := system.effective_power(item)
	if power <= 0.0:
		return "当前状态：待培养、收徒或授予匠首后激活专长加成"
	match String(item.get("specialty", "")):
		"embroidery":
			return "当前生效：刺绣与成衣品质 +%.1f" % snappedf(power * 8.0, 0.5)
		"weaving":
			return "当前生效：高级丝料节耗省料率 %d%%" % roundi(clampf(power * 0.28, 0.0, 0.45) * 100.0)
		"dyeing":
			return "当前生效：特殊染色 / 官青精染增产率 %d%%" % roundi(clampf(power * 0.32, 0.0, 0.50) * 100.0)
		"commerce":
			return "当前生效：民间订单结算收益 +%d%%" % roundi(clampf(power * 0.14, 0.0, 0.25) * 100.0)
	return "当前生效：技艺协理"


func _find_resident(residents: Array, rid: String) -> Node:
	for person in residents:
		if str(person.resident_id) == rid:
			return person
	return null


func _make_panel(parent: Control, fill: Color, edge: Color, border_width: int = 1, pad: int = 10) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(pad)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel


func _make_label(parent: Control, text: String, size: int, color: Color, wrap: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	parent.add_child(lbl)
	return lbl


func _make_button(parent: Control, text: String, action: Callable, min_w: int = 96, min_h: int = 30) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(min_w, min_h)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color("f1e7cf"))
	btn.add_theme_color_override("font_hover_color", Color("fff4d7"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("29352e")
	normal.border_color = Color("7c6747")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	normal.set_content_margin_all(4)
	btn.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("405046")
	btn.add_theme_stylebox_override("hover", hover)
	btn.pressed.connect(action)
	parent.add_child(btn)
	return btn
