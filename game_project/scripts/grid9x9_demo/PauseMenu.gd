extends Control

## 局内暂停菜单：继续、存档、读档、设置与退出。
## 暂停状态由 Grid9x9Demo._open_pause_menu() / _close_pause_menu() 管理。

signal resume_requested
signal quit_requested

const COL_INK := Color("1c1b18")
const COL_INK_MUTED := Color("4a4438")
const COL_PAPER := Color("f7f1e3f2")
const COL_PAPER_DEEP := Color("ece2cd")
const COL_TEAL := Color("1f4d45")
const COL_TEAL_LIGHT := Color("2c645a")
const COL_CINNABAR := Color("9e3427")
const COL_GOLD := Color("b08a4f")
const COL_GOLD_LIGHT := Color("d7b878")
const COL_BORDER := Color("b9a47c")
const COL_IVORY := Color("faf4e6")
const MANUAL_SLOTS := ["slot_1", "slot_2", "slot_3"]

var game
var page := "root"
var save_buttons: Dictionary = {}
var load_buttons: Dictionary = {}
var _font: Font
var _title_font: FontVariation
var _panel: PanelContainer
var _title_lbl: Label
var _body: VBoxContainer
var _footer: HBoxContainer
var _scroll: ScrollContainer
var _status_text := ""
var _status_error := false


func setup(host) -> void:
	game = host
	name = "PauseMenu"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = load("res://assets/fonts/MingKai.tres") as Font
	_title_font = FontVariation.new()
	_title_font.base_font = _font
	_title_font.variation_embolden = 1.1
	_build_frame()
	hide()


func open(start_page: String = "root") -> void:
	page = start_page
	_status_text = ""
	_status_error = false
	show()
	_rebuild()
	_scroll.scroll_vertical = 0
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.14)


func close() -> void:
	hide()
	save_buttons.clear()
	load_buttons.clear()
	_status_text = ""
	_status_error = false
	_clear_children(_body)
	_clear_children(_footer)


func back() -> bool:
	if page == "root":
		return false
	_show_page("root")
	return true


func _show_page(next_page: String) -> void:
	page = next_page
	_status_text = ""
	_status_error = false
	_rebuild()
	_scroll.scroll_vertical = 0


func _build_frame() -> void:
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.06, 0.06, 0.68)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _style(COL_PAPER, COL_GOLD, 2, 9, 28, 22, true))
	center.add_child(_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_panel.add_child(box)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	box.add_child(header)
	var seal := PanelContainer.new()
	seal.add_theme_stylebox_override("panel", _style(COL_CINNABAR, Color("7c251c"), 1, 3, 7, 3))
	var seal_lbl := Label.new()
	seal_lbl.text = "暂"
	seal_lbl.add_theme_font_override("font", _title_font)
	seal_lbl.add_theme_font_size_override("font_size", 20)
	seal_lbl.add_theme_color_override("font_color", COL_IVORY)
	seal.add_child(seal_lbl)
	header.add_child(seal)
	_title_lbl = Label.new()
	_title_lbl.add_theme_font_override("font", _title_font)
	_title_lbl.add_theme_font_size_override("font_size", 31)
	_title_lbl.add_theme_color_override("font_color", COL_CINNABAR)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title_lbl)
	var close_btn := _make_button("×", 24)
	close_btn.custom_minimum_size = Vector2(44, 40)
	close_btn.tooltip_text = "继续游戏"
	close_btn.pressed.connect(func() -> void: resume_requested.emit())
	header.add_child(close_btn)

	var sep := ColorRect.new()
	sep.color = Color("c9b48c")
	sep.custom_minimum_size = Vector2(0, 1)
	box.add_child(sep)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)

	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	_scroll.add_child(_body)

	_footer = HBoxContainer.new()
	_footer.alignment = BoxContainer.ALIGNMENT_END
	_footer.add_theme_constant_override("separation", 10)
	box.add_child(_footer)


func _rebuild() -> void:
	save_buttons.clear()
	load_buttons.clear()
	_clear_children(_body)
	_clear_children(_footer)
	_panel.custom_minimum_size = Vector2(620, 0)
	match page:
		"save":
			_build_save()
		"load":
			_build_load()
		"settings":
			_build_settings()
		"quit":
			_build_quit()
		_:
			page = "root"
			_build_root()


# ==============================================================================
# 暂停主页
# ==============================================================================

func _build_root() -> void:
	_panel.custom_minimum_size = Vector2(680, 650)
	_title_lbl.text = "暂停"
	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", _style(COL_PAPER_DEEP, COL_BORDER, 1, 6, 16, 12))
	var info_box := VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 5)
	info.add_child(info_box)
	info_box.add_child(_label("当前局面", 19, COL_TEAL, true))
	var state_lbl := _label(_state_line(), 18, COL_INK)
	state_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_box.add_child(state_lbl)
	var hint := "Esc 继续游戏 · 游戏计时已暂停"
	if game != null and bool(game.demo_session):
		hint += " · 演示档不可写入存档"
	info_box.add_child(_label(hint, 15, COL_INK_MUTED))
	_body.add_child(info)

	_body.add_child(_menu_button("继续游戏", func() -> void: resume_requested.emit(), true))
	_body.add_child(_menu_button("存档", func() -> void: _show_page("save")))
	_body.add_child(_menu_button("读档", func() -> void: _show_page("load")))
	_body.add_child(_menu_button("设置", func() -> void: _show_page("settings")))
	_body.add_child(_menu_button("退出游戏", func() -> void: _show_page("quit")))
	var tip := _label("存档可随时写入任一档案；读档将替换当前未保存的进度。", 15, COL_INK_MUTED)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(tip)


func _menu_button(caption: String, cb: Callable, primary := false) -> Button:
	var btn := _make_button(caption, 25, primary)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(0, 56)
	btn.pressed.connect(cb)
	return btn


func _state_line() -> String:
	if game == null:
		return ""
	var era_index := clampi(int(game.era_index), 0, game.ERAS.size() - 1)
	var era_short := String(game.ERAS[era_index].get("short", ""))
	var year := int(game._current_year())
	var season: String = ["春", "夏", "秋", "冬"][(int(game.season_count) - 1) % 4]
	return "%s · %d年%s　｜　库银 %d 两 · 粮食 %d · 匠人 %d · 考成 %d" % [
		era_short, year, season,
		roundi(float(game.silver)), roundi(float(game.grain)),
		int(game.artisans), roundi(float(game.court_exam)),
	]


# ==============================================================================
# 存档 / 读档
# ==============================================================================

func _saves_by_slot() -> Dictionary:
	var result := {}
	for meta in SaveManager.list_saves():
		result[String(meta.get("slot", ""))] = meta
	return result


func _meta_line(meta: Dictionary) -> String:
	if not bool(meta.get("exists", false)):
		return "空卷 · 尚无记录"
	var era_short := String(meta.get("era_short", "永乐"))
	var year := int(meta.get("year", 1409))
	var season := String(meta.get("season", "春"))
	return "%s · %d年 %s　｜　库银 %d · 粮 %d · 匠 %d · 考成 %d" % [
		era_short, year, season,
		int(meta.get("silver", 0)), int(meta.get("grain", 0)),
		int(meta.get("artisans", 0)), int(meta.get("court_exam", 0)),
	]


func _build_save() -> void:
	_panel.custom_minimum_size = Vector2(940, 640)
	_title_lbl.text = "存档"
	_add_status()
	var tip := _label("将当前经营进度写入任一档案，已有档案会被覆盖；自动存档由系统在季结时写入。", 16, COL_INK_MUTED)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(tip)
	var block := _save_block_reason()
	if not block.is_empty():
		_body.add_child(_notice(block, true))
	var metas := _saves_by_slot()
	for slot in MANUAL_SLOTS:
		var meta: Dictionary = metas.get(slot, {})
		var exists := bool(meta.get("exists", false))
		var slot_name := String(SaveManager.SLOT_LABELS.get(slot, slot))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style(COL_PAPER_DEEP, COL_BORDER, 1, 6, 16, 11))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		row.add_child(info)
		var heading := slot_name
		if exists:
			var side := int(meta.get("grid_size", 9))
			heading += "　%d×%d" % [side, side]
		info.add_child(_label(heading, 22, COL_TEAL, true))
		info.add_child(_label(_meta_line(meta), 18, COL_INK if exists else COL_INK_MUTED))
		if exists:
			info.add_child(_label("保存时间：" + String(meta.get("timestamp", "")), 14, COL_INK_MUTED))
		var save_btn := _make_button("覆盖" if exists else "保存", 18, not exists)
		save_btn.custom_minimum_size = Vector2(104, 42)
		save_btn.disabled = not block.is_empty()
		save_btn.pressed.connect(_on_save_pressed.bind(slot))
		row.add_child(save_btn)
		save_buttons[slot] = save_btn
		_body.add_child(card)
	_add_back_footer()


func _build_load() -> void:
	_panel.custom_minimum_size = Vector2(940, 720)
	_title_lbl.text = "读档"
	_add_status()
	var tip := _label("读取已有存档继续经营；当前未保存的进度会被替换。演示存档请在主界面「演示存档」读取。", 16, COL_INK_MUTED)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(tip)
	for meta in SaveManager.list_saves():
		var slot := String(meta.get("slot", ""))
		var exists := bool(meta.get("exists", false))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style(COL_PAPER_DEEP, COL_BORDER, 1, 6, 16, 11))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		row.add_child(info)
		var slot_name := String(meta.get("label", slot))
		if exists:
			var side := int(meta.get("grid_size", 9))
			slot_name += "　%d×%d" % [side, side]
		info.add_child(_label(slot_name, 22, COL_CINNABAR if slot == "auto" else COL_TEAL, true))
		info.add_child(_label(_meta_line(meta), 18, COL_INK if exists else COL_INK_MUTED))
		if exists:
			info.add_child(_label("保存时间：" + String(meta.get("timestamp", "")), 14, COL_INK_MUTED))
		var load_btn := _make_button("读取", 18, true)
		load_btn.custom_minimum_size = Vector2(104, 42)
		load_btn.disabled = not exists
		load_btn.pressed.connect(_on_load_pressed.bind(slot))
		row.add_child(load_btn)
		load_buttons[slot] = load_btn
		_body.add_child(card)
	_add_back_footer()


func _add_back_footer() -> void:
	var back_btn := _make_button("返回", 19, true)
	back_btn.pressed.connect(func() -> void: _show_page("root"))
	_footer.add_child(back_btn)


func _on_save_pressed(slot: String) -> void:
	if game == null or not game.has_method("_save_to_slot"):
		return
	var payload: Dictionary = game._save_to_slot(slot)
	if payload.is_empty():
		var block := _save_block_reason()
		_status_text = block if not block.is_empty() else "保存失败：无法写入存档。"
		_status_error = true
	else:
		_status_text = "已保存至「%s」。" % String(SaveManager.SLOT_LABELS.get(slot, slot))
		_status_error = false
	_rebuild()
	_scroll.scroll_vertical = 0


func _on_load_pressed(slot: String) -> void:
	var payload: Dictionary = SaveManager.load_slot(slot)
	if payload.is_empty():
		_status_text = "无法读取「%s」：存档损坏或不存在。" % String(SaveManager.SLOT_LABELS.get(slot, slot))
		_status_error = true
		_rebuild()
		return
	if game != null and game.has_method("_load_from_pause_menu"):
		game._load_from_pause_menu(payload)


func _save_block_reason() -> String:
	if game != null and game.has_method("_save_block_reason"):
		return String(game._save_block_reason())
	return ""


# ==============================================================================
# 设置
# ==============================================================================

func _build_settings() -> void:
	_panel.custom_minimum_size = Vector2(980, 760)
	_title_lbl.text = "设置"
	_add_status()
	var tip := _label("修改即时生效并自动保存，返回暂停菜单后继续生效。", 16, COL_INK_MUTED)
	_body.add_child(tip)

	_section_header("声音")
	_add_slider_row("主音量", "master_volume", 0.0, 100.0, 1.0, func(v: float) -> String: return "%d" % roundi(v))
	_add_slider_row("音乐音量", "music_volume", 0.0, 100.0, 1.0, func(v: float) -> String: return "%d" % roundi(v))
	_add_slider_row("音效音量", "sfx_volume", 0.0, 100.0, 1.0, func(v: float) -> String: return "%d" % roundi(v))

	_section_header("画面")
	var res_items: Array = []
	for resolution in Settings.RESOLUTIONS:
		res_items.append(String(resolution).replace("x", " × "))
	var res_idx := Settings.RESOLUTIONS.find(String(Settings.get_value("resolution")))
	_add_option_row("分辨率", res_items, res_idx, func(idx: int) -> void:
		Settings.set_value("resolution", Settings.RESOLUTIONS[idx])
	)
	var win_idx := Settings.WINDOW_MODES.find(String(Settings.get_value("window_mode")))
	_add_option_row("窗口模式", ["窗口", "全屏", "无边框窗口"], win_idx, func(idx: int) -> void:
		Settings.set_value("window_mode", Settings.WINDOW_MODES[idx])
	)
	_add_slider_row("UI 缩放", "ui_scale", 0.85, 1.1, 0.05, func(v: float) -> String: return "%d%%" % roundi(v * 100.0))
	_add_option_row("画质预设", Settings.QUALITY_NAMES, int(Settings.get_value("quality_preset")), func(idx: int) -> void:
		Settings.set_value("quality_preset", idx)
	)

	_section_header("镜头")
	_add_slider_row("镜头范围上限", "camera_max_zoom", 14.0, 40.0, 0.5, func(v: float) -> String: return "%.1f" % v)
	_add_slider_row("镜头移动速度", "camera_move_speed", 0.4, 2.2, 0.05, func(v: float) -> String: return "%.2f×" % v)
	_add_slider_row("镜头旋转速度", "camera_rotate_speed", 0.4, 2.2, 0.05, func(v: float) -> String: return "%.2f×" % v)
	_add_toggle_row("反向缩放", "invert_zoom")
	_add_toggle_row("边缘滚动", "edge_scroll")

	_section_header("游戏与界面")
	_add_option_row("自动存档间隔", Settings.AUTO_SAVE_NAMES, int(Settings.get_value("auto_save_interval")), func(idx: int) -> void:
		Settings.set_value("auto_save_interval", idx)
	)
	_add_toggle_row("显示水利加成数值", "show_water_bonus")
	_add_toggle_row("光标显示建筑名", "show_building_names")
	_add_toggle_row("显示街市行人", "show_street_people")
	_add_toggle_row("建造卷轴展开动画", "build_scroll_anim")
	_add_toggle_row("操作提示常显", "show_hint_panel")

	var reset_btn := _make_button("恢复默认", 19)
	reset_btn.pressed.connect(func() -> void:
		Settings.reset_defaults()
		_status_text = "已恢复默认设置。"
		_status_error = false
		_rebuild()
	)
	_footer.add_child(reset_btn)
	var back_btn := _make_button("返回", 19, true)
	back_btn.pressed.connect(func() -> void: _show_page("root"))
	_footer.add_child(back_btn)


func _section_header(title: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_label(title, 22, COL_TEAL, true))
	var line := ColorRect.new()
	line.color = Color("c9b48c")
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)
	_body.add_child(row)


func _slider_grabber(fill: Color, ring: Color) -> ImageTexture:
	var size := 20
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size * 0.5, size * 0.5)
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(center)
			if d <= size * 0.5 - 0.5:
				img.set_pixel(x, y, ring if d > size * 0.5 - 2.4 else fill)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


func _style_slider(slider: HSlider) -> void:
	var track := _style(Color("d8c9a8"), COL_BORDER, 1, 3, 0, 0)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var fill := _style(COL_TEAL_LIGHT, COL_TEAL, 0, 3, 0, 0)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	var fill_hi := _style(COL_GOLD, COL_GOLD, 0, 3, 0, 0)
	fill_hi.content_margin_top = 3
	fill_hi.content_margin_bottom = 3
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hi)
	var grabber := _slider_grabber(COL_CINNABAR, COL_IVORY)
	slider.add_theme_icon_override("grabber", grabber)
	slider.add_theme_icon_override("grabber_highlight", grabber)
	slider.add_theme_icon_override("grabber_disabled", grabber)


func _add_slider_row(label_text: String, key: String, minv: float, maxv: float, step: float, fmt: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var lbl := _label(label_text, 19, COL_INK)
	lbl.custom_minimum_size = Vector2(210, 34)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = minv
	slider.max_value = maxv
	slider.step = step
	slider.value = float(Settings.get_value(key))
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(0, 30)
	_style_slider(slider)
	row.add_child(slider)
	var value_lbl := _label(String(fmt.call(slider.value)), 18, COL_TEAL)
	value_lbl.custom_minimum_size = Vector2(96, 34)
	value_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value_lbl)
	slider.value_changed.connect(func(v: float) -> void:
		value_lbl.text = String(fmt.call(v))
		Settings.set_value(key, v)
	)
	_body.add_child(row)


func _add_option_row(label_text: String, items: Array, selected: int, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var lbl := _label(label_text, 19, COL_INK)
	lbl.custom_minimum_size = Vector2(210, 38)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)
	var opt := OptionButton.new()
	opt.focus_mode = Control.FOCUS_NONE
	opt.custom_minimum_size = Vector2(260, 38)
	opt.add_theme_font_override("font", _font)
	opt.add_theme_font_size_override("font_size", 18)
	opt.add_theme_color_override("font_color", COL_INK)
	opt.add_theme_color_override("font_hover_color", COL_TEAL)
	opt.add_theme_color_override("font_pressed_color", COL_TEAL)
	opt.add_theme_stylebox_override("normal", _style(COL_PAPER_DEEP, COL_BORDER, 1, 5, 12, 6))
	opt.add_theme_stylebox_override("hover", _style(Color("fff8e8"), COL_GOLD, 1, 5, 12, 6))
	opt.add_theme_stylebox_override("pressed", _style(Color("fff8e8"), COL_GOLD, 1, 5, 12, 6))
	opt.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for item in items:
		opt.add_item(String(item))
	opt.select(clampi(selected, 0, maxi(0, items.size() - 1)))
	opt.item_selected.connect(func(idx: int) -> void: on_change.call(idx))
	row.add_child(opt)
	_body.add_child(row)


func _style_toggle(btn: Button, on: bool) -> void:
	btn.text = "开" if on else "关"
	btn.add_theme_color_override("font_color", COL_IVORY if on else COL_INK_MUTED)
	btn.add_theme_color_override("font_hover_color", COL_IVORY if on else COL_TEAL)
	btn.add_theme_color_override("font_pressed_color", COL_IVORY)
	btn.add_theme_stylebox_override("normal", _style(COL_TEAL if on else Color("e6dcc6"), COL_GOLD if on else COL_BORDER, 1, 5, 12, 4))
	btn.add_theme_stylebox_override("hover", _style(COL_TEAL_LIGHT if on else Color("fff8e8"), COL_GOLD, 1, 5, 12, 4))
	btn.add_theme_stylebox_override("pressed", _style(COL_TEAL if on else COL_PAPER_DEEP, COL_GOLD, 1, 5, 12, 4))


func _add_toggle_row(label_text: String, key: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var lbl := _label(label_text, 19, COL_INK)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)
	var toggle := Button.new()
	toggle.toggle_mode = true
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	toggle.custom_minimum_size = Vector2(76, 34)
	toggle.add_theme_font_override("font", _font)
	toggle.add_theme_font_size_override("font_size", 17)
	toggle.set_pressed_no_signal(bool(Settings.get_value(key)))
	_style_toggle(toggle, toggle.button_pressed)
	toggle.toggled.connect(func(on: bool) -> void:
		_style_toggle(toggle, on)
		Settings.set_value(key, on)
		_play_sfx("page", 1.1 if on else 0.92)
	)
	row.add_child(toggle)
	_body.add_child(row)


# ==============================================================================
# 退出确认
# ==============================================================================

func _build_quit() -> void:
	_panel.custom_minimum_size = Vector2(580, 340)
	_title_lbl.text = "退出游戏"
	_body.add_child(_notice("确定要退出《大明织造录》吗？未保存的进度将会丢失。", true))
	var tip := _label("可先返回暂停页，将当前进度保存至任一档案后再退出。", 17, COL_INK_MUTED)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(tip)
	var cancel_btn := _make_button("取消", 19, true)
	cancel_btn.pressed.connect(func() -> void: _show_page("root"))
	_footer.add_child(cancel_btn)
	var quit_btn := _make_button("确认退出", 19)
	quit_btn.add_theme_color_override("font_color", COL_CINNABAR)
	quit_btn.pressed.connect(func() -> void: quit_requested.emit())
	_footer.add_child(quit_btn)


# ==============================================================================
# 基础控件
# ==============================================================================

func _add_status() -> void:
	if _status_text.is_empty():
		return
	var card := PanelContainer.new()
	var bg := Color("f7e4dd") if _status_error else Color("e3efe8")
	var border := COL_CINNABAR if _status_error else COL_TEAL
	card.add_theme_stylebox_override("panel", _style(bg, border, 1, 5, 12, 8))
	var lbl := _label(_status_text, 17, border)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(lbl)
	_body.add_child(card)


func _notice(text: String, warning: bool = false) -> PanelContainer:
	var card := PanelContainer.new()
	var bg := Color("f7e4dd") if warning else Color("e3efe8")
	var border := COL_CINNABAR if warning else COL_TEAL
	card.add_theme_stylebox_override("panel", _style(bg, border, 1, 5, 12, 8))
	var lbl := _label(text, 17, border)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(lbl)
	return card


func _style(bg: Color, border: Color, bw: int = 1, radius: int = 5, pad_h: int = 14, pad_v: int = 8, shadow: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	if shadow:
		s.shadow_color = Color(0.02, 0.02, 0.02, 0.45)
		s.shadow_size = 10
		s.shadow_offset = Vector2(0, 4)
	return s


func _label(text: String, font_size: int, color: Color = COL_INK, use_title_font: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", _title_font if use_title_font else _font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _make_button(caption: String, font_size: int = 20, primary: bool = false) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", _font)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", COL_IVORY if primary else COL_INK)
	btn.add_theme_color_override("font_hover_color", COL_IVORY if primary else COL_TEAL)
	btn.add_theme_color_override("font_pressed_color", COL_IVORY)
	btn.add_theme_color_override("font_disabled_color", Color("8b8170"))
	btn.add_theme_stylebox_override("normal", _style(COL_TEAL if primary else COL_PAPER_DEEP, COL_GOLD if primary else COL_BORDER, 1, 5, 16, 8))
	btn.add_theme_stylebox_override("hover", _style(COL_TEAL_LIGHT if primary else Color("fff8e8"), COL_GOLD, 1, 5, 16, 8))
	btn.add_theme_stylebox_override("pressed", _style(COL_TEAL, COL_GOLD, 1, 5, 16, 8))
	btn.add_theme_stylebox_override("disabled", _style(Color("e6decb"), Color("cfc4ad"), 1, 5, 16, 8))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return btn


func _play_sfx(key: String, pitch: float = 1.0) -> void:
	if game == null:
		return
	var sound = game.get("sound")
	if sound != null and sound.has_method("play"):
		sound.play(key, pitch)


func _clear_children(node: Node) -> void:
	if node == null:
		return
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
