extends Control

const CompendiumSystem := preload("res://scripts/GarmentCompendiumSystem.gd")

signal entry_renamed(entry_key: String, new_name: String)
signal entry_name_reset(entry_key: String)
signal challenge_official_requested(entry_key: String)
signal panel_closed

var _stats_label: Label
var _filter_buttons: Dictionary = {}
var _current_filter := "all"
var _selected_key := ""
var _list_box: VBoxContainer
var _front_canvas: CompendiumFrontCanvas
var _detail_canvas: CompendiumDetailCanvas
var _empty_hint: Label
var _detail_root: Control
var _name_input: LineEdit
var _name_feedback: Label
var _craft_specs_label: Label
var _record_meta_label: Label
var _culture_label: Label
var _color_swatch: ColorRect
var _color_swatch_label: Label
var _official_card: PanelContainer
var _official_swatch: CompendiumOfficialSwatch
var _official_status_label: Label
var _official_record_label: Label
var _official_challenge_btn: Button
var _system_ref: CompendiumSystem


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.04, 0.06, 0.06, 0.72)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var window := _make_panel(center, Color(0.11, 0.15, 0.13, 0.98), Color("d9b672"), 2, 16)
	window.custom_minimum_size = Vector2(1140, 680)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 10)
	window.add_child(root_box)

	# 顶部栏
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root_box.add_child(header)
	var title := _make_label(header, "《大明衣冠图鉴》", 22, Color("f3d99d"))
	var subtitle := _make_label(header, "跨局传世藏录", 14, Color("c4ccb8"))
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_label = _make_label(header, "已收录 0 款 · 累计制衣 0 件", 14, Color("e6d8b3"))
	var close_btn := _make_button(header, "关闭 (ESC)", func(): close_panel(), 108, 32)
	close_btn.modulate = Color("f0dfc0")

	# 分类筛选栏
	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 8)
	root_box.add_child(filter_row)
	_make_label(filter_row, "馆藏分类：", 13, Color("d4c49c"))
	for item in [
		{"id": "all", "label": "全部衣冠"},
		{"id": "official", "label": "官服补服"},
		{"id": "civilian", "label": "民间常服"},
		{"id": "wedding", "label": "吉服霞帔"},
	]:
		var fid := String(item["id"])
		var btn := _make_button(filter_row, String(item["label"]), func(): _set_filter(fid), 96, 28)
		_filter_buttons[fid] = btn
	var persist_note := _make_label(filter_row, "每次制成新服饰自动收录 · 跨局永久保留", 12, Color("9fb09a"))
	persist_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	persist_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	# 主内容区：左目录 + 中画卷 + 右详情
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(body)

	# 左栏：目录
	var list_panel := _make_panel(body, Color(0.08, 0.12, 0.10, 0.95), Color("756241"), 1, 10)
	list_panel.custom_minimum_size = Vector2(276, 540)
	var list_scroll := ScrollContainer.new()
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(list_scroll)
	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 6)
	list_scroll.add_child(_list_box)

	# 右侧大容器（包含空态提示与详情区）
	var right_holder := PanelContainer.new()
	var holder_style := StyleBoxEmpty.new()
	right_holder.add_theme_stylebox_override("panel", holder_style)
	right_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(right_holder)

	_empty_hint = _make_label(right_holder, "图鉴尚待开卷。\n\n前往「衣冠设计台」完成练习单、民间礼单或官府敕令制成成衣后，\n服饰正面图、材质织法、染色纹样、制作工匠与历史文化将自动收录于此，\n并跨局永久留存。", 16, Color("c8cfb8"), true)
	_empty_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	_detail_root = HBoxContainer.new()
	(_detail_root as HBoxContainer).add_theme_constant_override("separation", 12)
	_detail_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_holder.add_child(_detail_root)

	# 中栏：正面图 + 细节放大特写
	var art_panel := _make_panel(_detail_root, Color(0.09, 0.13, 0.11, 0.96), Color("947b50"), 1, 10)
	art_panel.custom_minimum_size = Vector2(338, 540)
	var art_box := VBoxContainer.new()
	art_box.add_theme_constant_override("separation", 8)
	art_panel.add_child(art_box)
	_make_label(art_box, "正面形制图与工艺细节", 14, Color("ecd39b"))
	_front_canvas = CompendiumFrontCanvas.new()
	_front_canvas.custom_minimum_size = Vector2(314, 354)
	art_box.add_child(_front_canvas)
	_detail_canvas = CompendiumDetailCanvas.new()
	_detail_canvas.custom_minimum_size = Vector2(314, 134)
	art_box.add_child(_detail_canvas)

	# 右栏：自定义命名 + 工艺档案 + 历史文化介绍
	var info_panel := _make_panel(_detail_root, Color(0.09, 0.13, 0.11, 0.96), Color("947b50"), 1, 12)
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var info_scroll := ScrollContainer.new()
	info_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	info_panel.add_child(info_scroll)

	var info_box := VBoxContainer.new()
	info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_box.add_theme_constant_override("separation", 10)
	info_scroll.add_child(info_box)

	# 自定义名称行
	_make_label(info_box, "藏品自定义题名", 14, Color("f3d99d"))
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	info_box.add_child(name_row)
	_name_input = LineEdit.new()
	_name_input.max_length = CompendiumSystem.MAX_CUSTOM_NAME_LENGTH
	_name_input.placeholder_text = "输入自定义服饰名称（最多18字）"
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_input.custom_minimum_size = Vector2(210, 34)
	_name_input.add_theme_font_size_override("font_size", 15)
	_name_input.add_theme_color_override("font_color", Color("fff3d4"))
	_name_input.add_theme_color_override("font_placeholder_color", Color("8f9789"))
	var in_normal := StyleBoxFlat.new()
	in_normal.bg_color = Color("18221e")
	in_normal.border_color = Color("9b8054")
	in_normal.set_border_width_all(1)
	in_normal.set_corner_radius_all(5)
	in_normal.set_content_margin_all(6)
	var in_focus := in_normal.duplicate() as StyleBoxFlat
	in_focus.border_color = Color("f0ca7c")
	_name_input.add_theme_stylebox_override("normal", in_normal)
	_name_input.add_theme_stylebox_override("focus", in_focus)
	_name_input.text_submitted.connect(func(_t: String): _submit_rename())
	_name_input.gui_input.connect(func(event: InputEvent):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			close_panel()
			_name_input.accept_event()
	)
	name_row.add_child(_name_input)
	_make_button(name_row, "保存题名", func(): _submit_rename(), 86, 34)
	_make_button(name_row, "复原", func(): _reset_name(), 58, 34)
	_name_feedback = _make_label(info_box, "", 12, Color("d8e5b9"))
	_name_feedback.hide()

	# 工艺档案卡
	var craft_card := _make_panel(info_box, Color(0.12, 0.16, 0.14, 0.96), Color("705e40"), 1, 10)
	var craft_box := VBoxContainer.new()
	craft_box.add_theme_constant_override("separation", 6)
	craft_card.add_child(craft_box)
	_make_label(craft_box, "织造工艺档案", 14, Color("ecd39b"))
	var swatch_row := HBoxContainer.new()
	swatch_row.add_theme_constant_override("separation", 8)
	craft_box.add_child(swatch_row)
	_color_swatch = ColorRect.new()
	_color_swatch.custom_minimum_size = Vector2(22, 18)
	swatch_row.add_child(_color_swatch)
	_color_swatch_label = _make_label(swatch_row, "", 13, Color("efe4cb"), true)
	_color_swatch_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_craft_specs_label = _make_label(craft_box, "", 13, Color("e6decb"), true)

	# 制作与成交记录卡
	var record_card := _make_panel(info_box, Color(0.12, 0.16, 0.14, 0.96), Color("705e40"), 1, 10)
	var record_box := VBoxContainer.new()
	record_box.add_theme_constant_override("separation", 4)
	record_card.add_child(record_box)
	_make_label(record_box, "制衣典藏与价志", 14, Color("ecd39b"))
	_record_meta_label = _make_label(record_box, "", 13, Color("f0e2be"), true)

	# 官样布料对照与高品成交联动卡（仅官方敕令成衣显示）
	_official_card = _make_panel(info_box, Color(0.18, 0.13, 0.11, 0.96), Color("c48a54"), 1, 10)
	var off_box := VBoxContainer.new()
	off_box.add_theme_constant_override("separation", 6)
	_official_card.add_child(off_box)
	var off_head := HBoxContainer.new()
	off_head.add_theme_constant_override("separation", 8)
	off_box.add_child(off_head)
	var off_title := _make_label(off_head, "官造盲样对照 · 验单留档", 14, Color("f6d496"))
	off_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_official_challenge_btn = _make_button(off_head, "对照官样再挑战", func():
		if not _selected_key.is_empty():
			challenge_official_requested.emit(_selected_key)
	, 118, 28)
	_official_challenge_btn.modulate = Color("ffdca2")
	var off_row := HBoxContainer.new()
	off_row.add_theme_constant_override("separation", 10)
	off_box.add_child(off_row)
	_official_swatch = CompendiumOfficialSwatch.new()
	_official_swatch.custom_minimum_size = Vector2(92.0, 58.0)
	off_row.add_child(_official_swatch)
	var off_text_col := VBoxContainer.new()
	off_text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	off_text_col.add_theme_constant_override("separation", 3)
	off_row.add_child(off_text_col)
	_official_status_label = _make_label(off_text_col, "", 12, Color("f0e2c4"), true)
	_official_record_label = _make_label(off_text_col, "", 12, Color("d8c8a2"), true)
	_official_card.hide()

	# 历史文化介绍卡
	var culture_card := _make_panel(info_box, Color(0.15, 0.17, 0.14, 0.96), Color("8f764b"), 1, 10)
	var culture_box := VBoxContainer.new()
	culture_box.add_theme_constant_override("separation", 4)
	culture_card.add_child(culture_box)
	_make_label(culture_box, "明代衣冠史志与文化考据", 14, Color("f3d99d"))
	_culture_label = _make_label(culture_box, "", 13, Color("dfd8c5"), true)


func is_name_editing() -> bool:
	return visible and is_instance_valid(_name_input) and _name_input.has_focus()


func open_panel() -> void:
	visible = true
	if _name_feedback:
		_name_feedback.hide()


func close_panel() -> void:
	if not visible:
		return
	if is_instance_valid(_name_input) and _name_input.has_focus():
		_name_input.release_focus()
	visible = false
	panel_closed.emit()


func refresh_view(system: CompendiumSystem, prefer_key: String = "") -> void:
	_system_ref = system
	if system == null or not is_instance_valid(_list_box):
		return
	if not prefer_key.is_empty():
		_selected_key = prefer_key
	var best_price := system.record_highest_price()
	var price_str := "%.2f 两" % best_price if best_price > 0.0 else "暂无成交价"
	_stats_label.text = "已收录 %d 款 · 累计制衣 %d 件 · 最高成交 %s" % [system.entries.size(), system.total_crafted_count(), price_str]

	for fid in _filter_buttons:
		var btn: Button = _filter_buttons[fid]
		btn.modulate = Color("f6dca0") if String(fid) == _current_filter else Color.WHITE

	var items := system.get_entries(_current_filter)
	for child in _list_box.get_children():
		child.queue_free()

	if items.is_empty():
		_empty_hint.show()
		_detail_root.hide()
		_make_label(_list_box, "当前分类暂无藏品", 13, Color("9ca695"))
		return

	_empty_hint.hide()
	_detail_root.show()
	var selected_entry: Dictionary = {}
	for entry in items:
		if String(entry.get("key", "")) == _selected_key:
			selected_entry = entry
			break
	if selected_entry.is_empty():
		selected_entry = items[0]
		_selected_key = String(selected_entry.get("key", ""))

	for entry in items:
		_add_catalog_row(entry, String(entry.get("key", "")) == _selected_key)
	_show_entry_detail(selected_entry)


func _set_filter(filter_id: String) -> void:
	_current_filter = filter_id
	if _system_ref != null:
		refresh_view(_system_ref)


func _add_catalog_row(entry: Dictionary, is_selected: bool) -> void:
	var key := String(entry.get("key", ""))
	var row_panel := _make_panel(_list_box, Color(0.16, 0.22, 0.18, 0.96) if is_selected else Color(0.11, 0.15, 0.13, 0.94), Color("f0ca7c") if is_selected else Color("5c4f38"), 2 if is_selected else 1, 8)
	row_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	row_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row_panel.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			_selected_key = key
			if _system_ref != null:
				refresh_view(_system_ref, key)
	)
	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 8)
	row_panel.add_child(hbox)

	var swatch := ColorRect.new()
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.custom_minimum_size = Vector2(18, 42)
	swatch.color = Color(String(entry.get("color_hex", "#d8cfb8")))
	hbox.add_child(swatch)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 2)
	hbox.add_child(vbox)

	var name_lbl := _make_label(vbox, String(entry.get("custom_name", entry.get("default_name", "未命名"))), 14, Color("ffebbf") if is_selected else Color("e5dcc8"), true)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var price := float(entry.get("highest_price", 0.0))
	var price_tag := "最高 %.2f 两" % price if price > 0.0 else "试制样衣"
	var sub_lbl := _make_label(vbox, "%d年 · %s" % [int(entry.get("crafted_year", 1409)), price_tag], 11, Color("b8c4ac"))
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _show_entry_detail(entry: Dictionary) -> void:
	_front_canvas.set_entry(entry)
	_detail_canvas.set_entry(entry)
	_name_input.text = String(entry.get("custom_name", entry.get("default_name", "")))
	_color_swatch.color = Color(String(entry.get("color_hex", "#d8cfb8")))
	_color_swatch_label.text = "染色：%s（%s）" % [String(entry.get("color_name", "")), String(entry.get("dye_craft", ""))]

	var badge := String(entry.get("badge_name", "无补"))
	var motif_line := String(entry.get("motif_name", "素面无纹"))
	if badge != "无补" and not badge.is_empty():
		motif_line += " · %d品%s" % [int(entry.get("rank", 5)), badge]
	if bool(entry.get("gold_thread", false)):
		motif_line += " · 御用织金"
	var headwear := String(entry.get("headwear", ""))
	var specs: Array[String] = [
		"形制：%s" % String(entry.get("form_name", "")),
		"材质：%s" % String(entry.get("material_name", "")),
		"织法：%s" % String(entry.get("weave_name", "")),
		"纹样：%s" % motif_line,
	]
	if not headwear.is_empty():
		specs.append("冠帽配饰：%s" % headwear)
	_craft_specs_label.text = "\n".join(specs)

	var highest := float(entry.get("highest_price", 0.0))
	var highest_str := "%.2f 两白银" % highest if highest > 0.0 else "试制样衣（未入市计价）"
	var records: Array[String] = [
		"制作年代：%s（%d 年）" % [String(entry.get("era_label", "")), int(entry.get("crafted_year", 1409))],
		"制作工匠：%s" % String(entry.get("craftsman", "织造局匠户")),
		"历史最高成交价：%s" % highest_str,
		"累计制衣：%d 件  ·  最高品质：%d 分" % [int(entry.get("crafted_count", 1)), int(entry.get("best_quality", 60))],
	]
	_record_meta_label.text = "\n".join(records)
	var is_official := bool(entry.get("is_official_order", String(entry.get("category", "")) == "official"))
	if is_instance_valid(_official_card):
		_official_card.visible = is_official
		if is_official:
			var sample_data: Dictionary = entry.get("official_sample", {}) if entry.get("official_sample", {}) is Dictionary else {}
			if sample_data.is_empty():
				sample_data = {
					"color_hex": String(entry.get("color_hex", "#315a78")),
					"motif_id": String(entry.get("motif_id", "plain")),
					"gold_thread": bool(entry.get("gold_thread", false)),
					"badge_name": badge,
				}
			_official_swatch.set_sample(sample_data)
			var checks: Array = entry.get("official_checks", []) if entry.get("official_checks", []) is Array else []
			var check_tags: Array[String] = []
			for cval in checks:
				if cval is Dictionary:
					var cdict: Dictionary = cval
					check_tags.append("%s %s" % [String(cdict.get("label", "")), "✓" if bool(cdict.get("ok", false)) else "✗"])
			_official_status_label.text = "礼部验单：" + (" · ".join(check_tags) if not check_tags.is_empty() else "形制 ✓ · 袍色 ✓ · 补子 ✓")
			var grade_note := "高品典藏" if int(entry.get("best_quality", 0)) >= 80 else "合礼呈验"
			_official_record_label.text = "%s纪录：最高 %.2f 两 · 品质 %d 分" % [grade_note, highest, int(entry.get("best_quality", 60))]
	_culture_label.text = String(entry.get("culture_intro", ""))


func _submit_rename() -> void:
	if _selected_key.is_empty():
		return
	var cleaned := _name_input.text.strip_edges()
	if cleaned.is_empty():
		_name_feedback.text = "服饰自定义名称不能为空。"
		_name_feedback.add_theme_color_override("font_color", Color("f0a396"))
		_name_feedback.show()
		return
	entry_renamed.emit(_selected_key, cleaned)
	_name_feedback.text = "已保存题名「%s」并跨局收录。" % cleaned
	_name_feedback.add_theme_color_override("font_color", Color("d8e5b9"))
	_name_feedback.show()


func _reset_name() -> void:
	if _selected_key.is_empty():
		return
	entry_name_reset.emit(_selected_key)
	_name_feedback.text = "已恢复默认题名。"
	_name_feedback.add_theme_color_override("font_color", Color("d8e5b9"))
	_name_feedback.show()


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


func _make_button(parent: Control, text: String, action: Callable, min_w: int = 92, min_h: int = 30) -> Button:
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


class CompendiumFrontCanvas extends Control:
	var entry: Dictionary = {}
	const OUTLINE := Color("#3a2e23")
	const GOLD := Color("#b98d48")
	const CLOTH := Color("#efe5d3")

	func set_entry(new_entry: Dictionary) -> void:
		entry = new_entry.duplicate(true)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 100.0 or h < 160.0 or entry.is_empty():
			return
		var unit := minf(w / 300.0, h / 360.0)
		var cx := w * 0.5
		var garment_color := Color(String(entry.get("color_hex", "#d8cfb8")))
		var silhouette := String(entry.get("silhouette", "robe"))
		var badge_name := String(entry.get("badge_name", "无补"))
		var motif_name := String(entry.get("motif_name", "素面无纹"))
		var gold_thread := bool(entry.get("gold_thread", false))
		var rank := int(entry.get("rank", 9))

		# 宣纸卷轴底
		draw_rect(Rect2(Vector2(6, 4), Vector2(w - 12, h - 8)), Color("#f5edd9"))
		draw_rect(Rect2(Vector2(6, 4), Vector2(w - 12, h - 8)), Color("#b79e72"), false, 1.5)
		draw_rect(Rect2(Vector2(12, 10), Vector2(w - 24, h - 20)), Color("#d7c5a1"), false, 1.0)

		# 右上角朱印
		var seal := Rect2(Vector2(w - 46.0, 18.0), Vector2(26.0, 26.0))
		draw_rect(seal, Color("#a5372e"))
		draw_rect(seal, Color("#73211b"), false, 1.0)
		draw_string(ThemeDB.fallback_font, Vector2(seal.position.x + 2.0, seal.position.y + 18.0), "织", HORIZONTAL_ALIGNMENT_CENTER, 22.0, 14, Color("#f7ecd6"))

		var top := 22.0 * unit
		var shoulder := top + 66.0 * unit
		var waist := top + 174.0 * unit
		var short_coat := silhouette == "short"
		var skirted := silhouette in ["skirt", "cape"]
		var hem := minf(h - 46.0, waist + (76.0 if short_coat else 142.0) * unit)

		# 颈部与衣架示意
		draw_line(Vector2(cx - 24.0 * unit, top + 18.0 * unit), Vector2(cx + 24.0 * unit, top + 18.0 * unit), GOLD, 2.2 * unit, true)
		draw_circle(Vector2(cx, top + 40.0 * unit), 15.0 * unit, Color("#d9b99b"))
		draw_circle(Vector2(cx, top + 40.0 * unit), 15.0 * unit, OUTLINE, false, 1.2 * unit, true)

		# 广袖
		var sw := 104.0 if skirted else 94.0
		var sd := 76.0 if skirted else 64.0
		var left_sleeve := _poly(cx, [
			Vector2(-32, shoulder - 4), Vector2(-54, shoulder - 18),
			Vector2(-sw, shoulder + 10), Vector2(-sw + 10, shoulder + sd),
			Vector2(-50, shoulder + 46), Vector2(-28, waist - 8)
		], unit)
		var right_sleeve := _poly(cx, [
			Vector2(32, shoulder - 4), Vector2(54, shoulder - 18),
			Vector2(sw, shoulder + 10), Vector2(sw - 10, shoulder + sd),
			Vector2(50, shoulder + 46), Vector2(28, waist - 8)
		], unit)
		draw_colored_polygon(left_sleeve, garment_color.darkened(0.08))
		draw_colored_polygon(right_sleeve, garment_color.darkened(0.08))
		_stroke(left_sleeve, OUTLINE, unit)
		_stroke(right_sleeve, OUTLINE, unit)

		# 主衣身
		var top_half := 45.0
		var bottom_half := 72.0 if skirted else (64.0 if silhouette == "yesa" else 56.0)
		var body_poly := _poly(cx, [
			Vector2(-top_half, shoulder - 9), Vector2(top_half, shoulder - 9),
			Vector2(top_half + 6, waist), Vector2(bottom_half, hem),
			Vector2(0, hem + 6), Vector2(-bottom_half, hem),
			Vector2(-top_half - 6, waist)
		], unit)
		draw_colored_polygon(body_poly, garment_color)
		_stroke(body_poly, OUTLINE, unit)

		# 马面裙细褶 / 曳撒褶
		if skirted or silhouette == "yesa":
			var pleat_col := garment_color.darkened(0.24)
			for i in [-4, -3, -2, 2, 3, 4]:
				draw_line(Vector2(cx + i * 11.0 * unit, waist + 8.0 * unit), Vector2(cx + i * 14.0 * unit, hem - 4.0 * unit), pleat_col, 1.2 * unit, true)

		# 霞帔双带
		if silhouette == "cape":
			for side in [-1, 1]:
				var stole := _poly(cx, [
					Vector2(side * 16, shoulder - 8), Vector2(side * 28, shoulder - 6),
					Vector2(side * 26, hem - 20), Vector2(side * 14, hem - 10)
				], unit)
				draw_colored_polygon(stole, Color("#a72e2b"))
				_stroke(stole, GOLD, unit)
				draw_circle(Vector2(cx + side * 20.0 * unit, hem - 14.0 * unit), 4.5 * unit, Color("#e8c362"))

		# 袖口与下摆镶边
		var cuff_y := shoulder + sd - 10.0 * unit
		draw_line(Vector2(cx - (sw - 8) * unit, cuff_y), Vector2(cx - 48.0 * unit, cuff_y + 4.0 * unit), GOLD, 2.8 * unit, true)
		draw_line(Vector2(cx + 48.0 * unit, cuff_y + 4.0 * unit), Vector2(cx + (sw - 8) * unit, cuff_y), GOLD, 2.8 * unit, true)
		draw_line(Vector2(cx - (bottom_half - 4) * unit, hem - 4.0 * unit), Vector2(cx + (bottom_half - 4) * unit, hem - 4.0 * unit), GOLD, 2.4 * unit, true)
		if gold_thread:
			draw_line(Vector2(cx - (bottom_half - 8) * unit, hem - 12.0 * unit), Vector2(cx + (bottom_half - 8) * unit, hem - 12.0 * unit), Color("#e6c46a"), 2.0 * unit, true)

		# 领口
		if silhouette == "round":
			draw_arc(Vector2(cx, shoulder + 5.0 * unit), 17.0 * unit, 0.0, TAU, 24, CLOTH, 6.0 * unit, true)
			draw_arc(Vector2(cx, shoulder + 5.0 * unit), 17.0 * unit, 0.0, TAU, 24, OUTLINE, 1.0 * unit, true)
		else:
			var col_l := _poly(cx, [
				Vector2(-24, shoulder - 10), Vector2(-7, shoulder - 2),
				Vector2(15, shoulder + 38), Vector2(4, shoulder + 48), Vector2(-22, shoulder + 8)
			], unit)
			var col_r := _poly(cx, [
				Vector2(24, shoulder - 10), Vector2(7, shoulder - 2),
				Vector2(-15, shoulder + 38), Vector2(-4, shoulder + 48), Vector2(22, shoulder + 8)
			], unit)
			draw_colored_polygon(col_l, CLOTH)
			draw_colored_polygon(col_r, CLOTH)
			_stroke(col_l, OUTLINE, unit)
			_stroke(col_r, OUTLINE, unit)

		# 腰带
		var belt_col := Color("#c6a96e") if skirted else garment_color.darkened(0.26)
		draw_rect(Rect2(cx - 46.0 * unit, waist - 3.0 * unit, 92.0 * unit, 10.0 * unit), belt_col)
		draw_rect(Rect2(cx - 46.0 * unit, waist - 3.0 * unit, 92.0 * unit, 10.0 * unit), OUTLINE, false, 1.0 * unit)

		# 官服补子
		if badge_name != "无补" and not badge_name.is_empty():
			var bs := 34.0 * unit
			var brect := Rect2(Vector2(cx - bs * 0.5, shoulder + 50.0 * unit), Vector2(bs, bs))
			draw_rect(brect, Color("#eedcb5"))
			draw_rect(brect, GOLD, false, 1.8 * unit)
			var bc := brect.get_center()
			draw_circle(bc, bs * 0.16, Color("#b97843"))
			draw_arc(bc, bs * 0.30, 0.0, TAU, 16, Color("#8c5e31"), 1.2 * unit, true)
			draw_string(ThemeDB.fallback_font, Vector2(cx - 54.0 * unit, brect.end.y + 13.0 * unit), "%d品·%s" % [rank, badge_name], HORIZONTAL_ALIGNMENT_CENTER, 108.0 * unit, int(maxf(9.0, 10.0 * unit)), OUTLINE)

		# 纹样装饰
		if not motif_name.contains("素面"):
			var ink := Color("#ecd284") if gold_thread else garment_color.lightened(0.32)
			ink.a = 0.65 if gold_thread else 0.48
			for i in range(4):
				var y := waist + (26.0 + i * 24.0) * unit
				if y > hem - 16.0 * unit:
					break
				draw_arc(Vector2(cx - 22.0 * unit, y), 9.0 * unit, PI * 0.15, PI * 0.85, 10, ink, 1.5 * unit, true)
				draw_arc(Vector2(cx + 22.0 * unit, y), 9.0 * unit, PI * 0.15, PI * 0.85, 10, ink, 1.5 * unit, true)
				if motif_name.contains("莲") or motif_name.contains("花"):
					draw_circle(Vector2(cx, y - 2.0 * unit), 3.2 * unit, ink)

		# 底部题签
		var caption := String(entry.get("custom_name", entry.get("form_name", "")))
		draw_string(ThemeDB.fallback_font, Vector2(16.0, h - 16.0), caption, HORIZONTAL_ALIGNMENT_CENTER, w - 32.0, 13, OUTLINE)

	func _poly(cx: float, pts: Array, unit: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in pts:
			var v: Vector2 = p
			out.append(Vector2(cx + v.x * unit, v.y))
		return out

	func _stroke(pts: PackedVector2Array, col: Color, unit: float) -> void:
		if pts.is_empty():
			return
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, col, 1.3 * unit, true)


class CompendiumDetailCanvas extends Control:
	var entry: Dictionary = {}

	func set_entry(new_entry: Dictionary) -> void:
		entry = new_entry.duplicate(true)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 120.0 or h < 70.0 or entry.is_empty():
			return
		var gap := 10.0
		var box_w := (w - gap) * 0.5
		var left_rect := Rect2(Vector2(0, 0), Vector2(box_w, h))
		var right_rect := Rect2(Vector2(box_w + gap, 0), Vector2(box_w, h))
		var garment_color := Color(String(entry.get("color_hex", "#d8cfb8")))
		var gold_thread := bool(entry.get("gold_thread", false))
		var motif_name := String(entry.get("motif_name", "素面无纹"))
		var badge_name := String(entry.get("badge_name", "无补"))

		# 左镜：织法与染色纹样布片放大
		draw_rect(left_rect, Color("#f2ead8"))
		draw_rect(left_rect, Color("#b09464"), false, 1.4)
		var fabric_rect := Rect2(left_rect.position + Vector2(10, 22), Vector2(box_w - 20, h - 46))
		draw_rect(fabric_rect, garment_color)
		# 经纬织纹放大线
		var warp := garment_color.lightened(0.18)
		warp.a = 0.45
		var weft := Color("#e4be63") if gold_thread else garment_color.darkened(0.18)
		weft.a = 0.65 if gold_thread else 0.35
		for x in range(int(fabric_rect.position.x) + 6, int(fabric_rect.end.x), 8):
			draw_line(Vector2(x, fabric_rect.position.y), Vector2(x, fabric_rect.end.y), warp, 1.0)
		for y in range(int(fabric_rect.position.y) + 6, int(fabric_rect.end.y), 8):
			draw_line(Vector2(fabric_rect.position.x, y), Vector2(fabric_rect.end.x, y), weft, 1.1 if gold_thread else 1.0)
		if not motif_name.contains("素面"):
			var mc := fabric_rect.get_center()
			var accent := Color("#f2d47e") if gold_thread else garment_color.lightened(0.45)
			for k in 5:
				var ang := k * TAU / 5.0
				draw_circle(mc + Vector2(cos(ang), sin(ang)) * 12.0, 5.0, accent)
			draw_circle(mc, 4.5, Color("#d4a44e"))
		draw_rect(fabric_rect, Color("#49392a"), false, 1.0)
		draw_string(ThemeDB.fallback_font, Vector2(left_rect.position.x + 8, 16), "织法与纹样特写", HORIZONTAL_ALIGNMENT_LEFT, box_w - 16, 11, Color("#3a2e23"))
		draw_string(ThemeDB.fallback_font, Vector2(left_rect.position.x + 6, h - 7), String(entry.get("material_name", "")) + " · " + motif_name, HORIZONTAL_ALIGNMENT_CENTER, box_w - 12, 10, Color("#4b3d2e"))

		# 右镜：补子 / 领缘 / 织金工艺细节
		draw_rect(right_rect, Color("#f2ead8"))
		draw_rect(right_rect, Color("#b09464"), false, 1.4)
		var detail_rect := Rect2(right_rect.position + Vector2(10, 22), Vector2(box_w - 20, h - 46))
		if badge_name != "无补" and not badge_name.is_empty():
			draw_rect(detail_rect, Color("#243241"))
			var inner := detail_rect.grow(-6.0)
			draw_rect(inner, Color("#ecd8ad"))
			draw_rect(inner, Color("#c79647"), false, 2.0)
			var c := inner.get_center()
			draw_arc(c, minf(inner.size.x, inner.size.y) * 0.34, 0.0, TAU, 20, Color("#a16b35"), 1.6, true)
			draw_circle(c, 6.0, Color("#b6543d"))
			draw_string(ThemeDB.fallback_font, Vector2(right_rect.position.x + 8, 16), "补子绣工特写", HORIZONTAL_ALIGNMENT_LEFT, box_w - 16, 11, Color("#3a2e23"))
			draw_string(ThemeDB.fallback_font, Vector2(right_rect.position.x + 6, h - 7), "%d品 · %s" % [int(entry.get("rank", 5)), badge_name], HORIZONTAL_ALIGNMENT_CENTER, box_w - 12, 10, Color("#4b3d2e"))
		else:
			draw_rect(detail_rect, garment_color.darkened(0.08))
			draw_line(detail_rect.position + Vector2(10, 6), detail_rect.end - Vector2(10, 6), Color("#efe5d3"), 9.0, true)
			draw_line(detail_rect.position + Vector2(10, 6), detail_rect.end - Vector2(10, 6), Color("#c6984a"), 2.0, true)
			if gold_thread:
				draw_rect(detail_rect.grow(-4.0), Color("#e5c268"), false, 1.8)
			draw_string(ThemeDB.fallback_font, Vector2(right_rect.position.x + 8, 16), "领缘与绣边特写", HORIZONTAL_ALIGNMENT_LEFT, box_w - 16, 11, Color("#3a2e23"))
			var hw := String(entry.get("headwear", ""))
			var sub := "配" + hw if not hw.is_empty() else ("御用织金滚边" if gold_thread else "素雅滚边领缘")
			draw_string(ThemeDB.fallback_font, Vector2(right_rect.position.x + 6, h - 7), sub, HORIZONTAL_ALIGNMENT_CENTER, box_w - 12, 10, Color("#4b3d2e"))


class CompendiumOfficialSwatch extends Control:
	var sample: Dictionary = {}

	func set_sample(data: Dictionary) -> void:
		sample = data.duplicate(true)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 40.0 or h < 30.0:
			return
		var col := Color.from_string(String(sample.get("color_hex", "#315a78")), Color("#315a78"))
		var gold_thread := bool(sample.get("gold_thread", false))
		var motif_id := String(sample.get("motif_id", "plain"))
		var bg := Rect2(Vector2.ZERO, size)
		draw_rect(bg, Color("#f5edd9"))
		draw_rect(bg, Color("#b99252"), false, 1.5)
		var sw := bg.grow(-5.0)
		draw_rect(sw, col)
		var warp := col.lightened(0.18)
		warp.a = 0.42
		var weft := Color("#e6c46a") if gold_thread else col.darkened(0.20)
		weft.a = 0.65 if gold_thread else 0.34
		for x in range(int(sw.position.x) + 5, int(sw.end.x), 7):
			draw_line(Vector2(x, sw.position.y), Vector2(x, sw.end.y), warp, 1.0)
		for y in range(int(sw.position.y) + 5, int(sw.end.y), 7):
			draw_line(Vector2(sw.position.x, y), Vector2(sw.end.x, y), weft, 1.0)
		if motif_id != "plain" and not motif_id.is_empty():
			var c := sw.get_center()
			draw_circle(c, 5.5, Color("#f2d47e") if gold_thread else col.lightened(0.45))
		elif gold_thread:
			draw_rect(sw.grow(-4.0), Color("#e6c46a"), false, 1.4)
		draw_rect(sw, Color("#3a2e23"), false, 1.0)
