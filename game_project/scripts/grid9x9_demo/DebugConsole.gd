extends ColorRect

var game
var launcher := Button.new()
var orders := {}
var buttons := {}
var hint: Label


func setup(host) -> void:
	game = host
	launcher.text = "调试控制台"
	launcher.tooltip_text = "自由建造、资源锁 999、官府图鉴订单  ·  F10"
	launcher.focus_mode = Control.FOCUS_NONE
	launcher.pressed.connect(open)
	game.hud_root.add_child(launcher)
	launcher.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	launcher.offset_left = -708
	launcher.offset_right = -566
	launcher.offset_top = 34
	launcher.offset_bottom = 76

	hide()
	theme = game.hud_root.theme
	color = Color(0.06, 0.12, 0.11, 0.55)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", game._build_paper_style(30))
	center.add_child(sheet)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	sheet.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	_label(header, "调试控制台", 27, game.COL_INK)
	var cross: TextureButton = game._art_button(game._build_art("close", Rect2(246, 246, 1556, 1556)), Vector2(40, 40))
	cross.tooltip_text = "关闭  ·  Esc / F10"
	cross.pressed.connect(hide)
	header.add_child(cross)
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation", 12)
	column.add_child(options)
	var toggle: Button = game.free_build_btn
	toggle.custom_minimum_size = Vector2(168, 44)
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.toggle_mode = true
	toggle.tooltip_text = "免建造费用，跳过时代限制，保留占地和河道要求。"
	toggle.toggled.connect(game._set_free_build)
	toggle.add_theme_color_override("font_pressed_color", game.COL_IVORY)
	options.add_child(toggle)
	_label(options, "免费用/跳时代，保留选址要求。", 15, game.COL_INK_MUTED)
	var lock_btn: Button = game.lock_resources_btn
	lock_btn.custom_minimum_size = Vector2(176, 44)
	lock_btn.focus_mode = Control.FOCUS_NONE
	lock_btn.toggle_mode = true
	lock_btn.tooltip_text = "持续锁定库银、口粮与全部库房物料为 999，关闭后恢复正常增减。"
	lock_btn.toggled.connect(game._set_lock_resources)
	lock_btn.add_theme_color_override("font_pressed_color", game.COL_IVORY)
	options.add_child(lock_btn)
	_label(options, "库银、口粮与全部物料锁定 999。", 15, game.COL_INK_MUTED)
	column.add_child(HSeparator.new())
	_label(column, "官府调试单  ·  衣冠图鉴", 22, game.COL_TEAL)
	hint = _label(column, "", 16, game.COL_INK)
	for category in ["official", "civilian", "wedding"]:
		_label(column, game.compendium.CATEGORY_LABELS[category], 18, game.COL_CINNABAR)
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 8)
		column.add_child(grid)
		for form in game.DESK_SCRIPT.FORMS:
			if game.compendium.category_for(form.id) != category:
				continue
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(208, 52)
			btn.focus_mode = Control.FOCUS_NONE
			btn.add_theme_font_size_override("font_size", 16)
			btn.pressed.connect(_issue.bind(form))
			grid.add_child(btn)
			buttons[form.id] = btn
	column.add_child(HSeparator.new())
	_label(column, "实扣工料，交付后入鉴。调试单不替代本朝敕令，换朝时取消未完成的调试单。", 15, game.COL_INK_MUTED)


func _label(parent: Control, caption: String, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", game.font_serif)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", ink)
	parent.add_child(label)
	return label


func open() -> void:
	if game.game_over or game._modal_blocking():
		return
	game._close_resident_editor()
	game.free_build_btn.set_pressed_no_signal(game.free_build)
	game.free_build_btn.text = "自由建造 · 开" if game.free_build else "自由建造 · 关"
	game.lock_resources_btn.set_pressed_no_signal(game.lock_resources)
	game.lock_resources_btn.text = "资源锁999 · 开" if game.lock_resources else "资源锁999 · 关"
	hint.text = "选择形制，调出一件官造成衣。点击在制订单可查看进度。"
	if game.prologue:
		hint.text = "完成或跳过序章后即可调出官府订单。"
	elif game.interlude_date > 0:
		hint.text = "进入下一朝代后即可调出官府订单。"
	for form in game.DESK_SCRIPT.FORMS:
		var btn: Button = buttons[form.id]
		var busy: bool = orders.has(form.id) and not game._job_for(orders[form.id]).is_empty()
		btn.text = form.label + (" · 在制" if busy else "")
		btn.disabled = game.prologue != null or game.interlude_date > 0
		btn.tooltip_text = "已收录" if not game.compendium.find_entry_for_form(form.id).is_empty() else "未收录"
	show()
	move_to_front()


func _issue(form: Dictionary) -> void:
	if not visible or game.prologue or game.interlude_date > 0:
		return
	if not orders.has(form.id):
		orders[form.id] = _make_order(form)
	hide()
	game._open_batch_desk(orders[form.id])


func _make_order(form: Dictionary) -> Dictionary:
	# 优先取三朝已有的官样，其他形制沿用对应客帖的五维布料。
	var sample := {}
	for era in game.ERAS:
		if era.court_order.req_form == form.id:
			sample = era.court_order
			break
	if sample.is_empty():
		for template in game.CIVILIAN_TEMPLATES:
			if template.pref_form == form.id:
				sample = template
				break
	var spec: Dictionary = game.FabricSpec.spec_from_order(sample)
	var badge: String = sample.get("req_badge", "none")
	var badge_text: String = {"civil": "配文官补", "military": "配武官补"}.get(badge, "不配补子")
	var gold: bool = spec.weave == "jin"
	return {
		"id": "debug_" + form.id, "debug_order": true, "kind": "court", "order_type": "garment",
		"title": "官府调试 · " + form.label,
		"desc": "依样制一件%s，%s%s，品质不低于 60。\n%s" % [
			form.label, badge_text, "，加织金线" if gold else "", game.FabricSpec.format_tags(spec)],
		"req_form": form.id, "req_form_category": form.category, "req_badge": badge,
		"req_fabric_spec": spec, "req_dye": spec.dye, "req_gold": gold,
		"batch_qty": 1, "quality_min": 60.0, "payout": 12.0,
	}


func end_era() -> void:
	for order in orders.values():
		game._cancel_batch(order)
	orders.clear()
