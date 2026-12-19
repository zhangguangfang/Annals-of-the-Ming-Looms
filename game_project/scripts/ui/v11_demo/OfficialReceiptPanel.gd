extends Control

signal dismissed
signal retry_requested

var _title_label: Label
var _subtitle_label: Label
var _summary_label: Label
var _items_box: VBoxContainer
var _stamp_panel: PanelContainer
var _stamp_label: Label
var _effect_label: Label
var _retry_btn: Button
var _close_btn: Button
var _is_passed := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	visible = false


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.05, 0.06, 0.06, 0.62)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# 宣纸朱边框公文回执单
	var card := PanelContainer.new()
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("#f6eedc")
	card_style.border_color = Color("#9b3328")
	card_style.set_border_width_all(3)
	card_style.set_corner_radius_all(8)
	card_style.content_margin_left = 20.0
	card_style.content_margin_right = 20.0
	card_style.content_margin_top = 18.0
	card_style.content_margin_bottom = 16.0
	card.add_theme_stylebox_override("panel", card_style)
	card.custom_minimum_size = Vector2(540.0, 0.0)
	center.add_child(card)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 10)
	card.add_child(root_box)

	# 顶部标题 + 朱批印章
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	root_box.add_child(top_row)

	var head_col := VBoxContainer.new()
	head_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_col.add_theme_constant_override("separation", 4)
	top_row.add_child(head_col)

	_title_label = _make_label(head_col, "礼部验布 · 朱批回执", 22, Color("#7f221b"))
	_subtitle_label = _make_label(head_col, "", 13, Color("#6b5944"))

	# 右上角倾斜朱红方印
	var stamp_holder := Control.new()
	stamp_holder.custom_minimum_size = Vector2(118.0, 72.0)
	top_row.add_child(stamp_holder)

	_stamp_panel = PanelContainer.new()
	_stamp_panel.position = Vector2(4.0, 8.0)
	_stamp_panel.rotation_degrees = -8.0
	_stamp_panel.pivot_offset = Vector2(54.0, 28.0)
	_stamp_panel.custom_minimum_size = Vector2(108.0, 56.0)
	var st_style := StyleBoxFlat.new()
	st_style.bg_color = Color(0.75, 0.16, 0.14, 0.10)
	st_style.border_color = Color("#b52822")
	st_style.set_border_width_all(3)
	st_style.set_corner_radius_all(4)
	st_style.set_content_margin_all(6)
	_stamp_panel.add_theme_stylebox_override("panel", st_style)
	_stamp_label = _make_label(_stamp_panel, "核验驳回", 18, Color("#b52822"))
	_stamp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp_holder.add_child(_stamp_panel)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0.0, 2.0)
	rule.color = Color("#c8ae82")
	root_box.add_child(rule)

	_summary_label = _make_label(root_box, "", 15, Color("#3a2b1d"), true)

	# 逐项核验清单
	var list_card := PanelContainer.new()
	var list_style := StyleBoxFlat.new()
	list_style.bg_color = Color("#ede1c7")
	list_style.border_color = Color("#b79b6f")
	list_style.set_border_width_all(1)
	list_style.set_corner_radius_all(6)
	list_style.set_content_margin_all(12)
	list_card.add_theme_stylebox_override("panel", list_style)
	root_box.add_child(list_card)

	_items_box = VBoxContainer.new()
	_items_box.add_theme_constant_override("separation", 6)
	list_card.add_child(_items_box)

	_effect_label = _make_label(root_box, "", 13, Color("#6e5332"), true)

	# 底部按钮
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 10)
	footer.alignment = BoxContainer.ALIGNMENT_END
	root_box.add_child(footer)

	_retry_btn = _make_button(footer, "返回调整再呈交", Color("#7c4734"), 138.0)
	_retry_btn.pressed.connect(func():
		visible = false
		retry_requested.emit()
	)
	_close_btn = _make_button(footer, "收执回执", Color("#3b5244"), 108.0)
	_close_btn.pressed.connect(func(): close_receipt())


func show_receipt(data: Dictionary) -> void:
	_is_passed = bool(data.get("passed", false))
	_subtitle_label.text = String(data.get("subtitle", ""))
	_summary_label.text = String(data.get("summary", ""))
	_effect_label.text = String(data.get("effect_text", ""))

	var stamp_text := String(data.get("stamp_text", "准予交旨" if _is_passed else "核验驳回"))
	_stamp_label.text = stamp_text
	var stamp_col := Color("#2a6f47") if _is_passed else Color("#b52822")
	var st_style := _stamp_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if st_style:
		st_style.border_color = stamp_col
		st_style.bg_color = Color(stamp_col.r, stamp_col.g, stamp_col.b, 0.11)
	_stamp_label.add_theme_color_override("font_color", stamp_col)

	for child in _items_box.get_children():
		child.queue_free()
	var checks: Array = data.get("checks", [])
	for item_value in checks:
		if not item_value is Dictionary:
			continue
		var item: Dictionary = item_value
		var ok := bool(item.get("ok", false))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_items_box.add_child(row)

		var mark := _make_label(row, "✓" if ok else "✗", 16, Color("#2a6f47") if ok else Color("#b52822"))
		mark.custom_minimum_size.x = 22.0
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

		var lbl := _make_label(row, String(item.get("label", "")), 14, Color("#3a2b1d"))
		lbl.custom_minimum_size.x = 76.0

		var state := _make_label(row, String(item.get("status", "吻合" if ok else "有差")), 14, Color("#2a6f47") if ok else Color("#a12822"))
		state.custom_minimum_size.x = 64.0

		var detail := _make_label(row, String(item.get("detail", "")), 13, Color("#6b5944"), true)
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_retry_btn.visible = not _is_passed and bool(data.get("allow_retry", true))
	visible = true

	# 简短的盖章落下动画
	_stamp_panel.scale = Vector2(1.45, 1.45)
	_stamp_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_stamp_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_stamp_panel, "modulate:a", 1.0, 0.16)


func close_receipt() -> void:
	if not visible:
		return
	visible = false
	dismissed.emit()


func _make_label(parent: Node, text: String, size: int, color: Color, wrap: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	parent.add_child(lbl)
	return lbl


func _make_button(parent: Node, text: String, fill: Color, min_w: float) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(min_w, 34.0)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color("#f7efe0"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = fill
	normal.border_color = Color("#b59663")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	normal.content_margin_left = 10.0
	normal.content_margin_right = 10.0
	btn.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(0.12)
	btn.add_theme_stylebox_override("hover", hover)
	parent.add_child(btn)
	return btn
