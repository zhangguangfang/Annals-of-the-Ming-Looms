extends Control

signal closed
signal credits_requested

const BOOK_TEXTURE := preload("res://assets/encyclopedia/open_book.png")
const ENTRIES_PATH := "res://data/encyclopedia/clothing_entries.json"
const BOOK_REGION := Rect2(122, 125, 2000, 1600)
const INK := Color("33291d")
const MUTED := Color("695743")
const TEAL := Color("284c47")
const TEAL_HOVER := Color("356159")
const PAPER := Color("f6edd9")
const GOLD := Color("b79d72")

var _entries: Array = []
var _filtered: Array[Dictionary] = []
var _entry: Dictionary
var _image_index := 0
var _category: OptionButton
var _search: LineEdit
var _count: Label
var _catalog: ItemList
var _details_scroll: ScrollContainer
var _details: VBoxContainer
var _empty: Label
var _heading: Label
var _era: Label
var _image: TextureRect
var _caption: Label
var _body: Label
var _gallery: HBoxContainer
var _gallery_count: Label
var _previous_image: Button
var _next_image: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 49
	theme = _book_theme()
	var shade := ColorRect.new()
	shade.color = Color(0.035, 0.047, 0.049, 0.85)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)

	var frame := AspectRatioContainer.new()
	frame.ratio = BOOK_REGION.size.aspect()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 20
	frame.offset_top = 18
	frame.offset_right = -20
	frame.offset_bottom = -18
	add_child(frame)

	var book := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = BOOK_TEXTURE
	atlas.region = BOOK_REGION
	book.texture = atlas
	book.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	book.stretch_mode = TextureRect.STRETCH_SCALE
	frame.add_child(book)
	_build_catalog(_page(book, 0.073, 0.461))
	_build_details(_page(book, 0.538, 0.926))
	_load_entries()
	_filter_entries()


func _page(book: Control, left: float, right: float) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.set_anchor(SIDE_LEFT, left)
	page.set_anchor(SIDE_TOP, 0.076)
	page.set_anchor(SIDE_RIGHT, right)
	page.set_anchor(SIDE_BOTTOM, 0.886)
	page.add_theme_constant_override("separation", 10)
	book.add_child(page)
	return page


func _build_catalog(page: VBoxContainer) -> void:
	page.add_child(_label("明代服饰百科", 34, TEAL))
	_search = LineEdit.new()
	_search.placeholder_text = "搜索服饰、纹样或工艺"
	_search.clear_button_enabled = true
	_search.custom_minimum_size.y = 38
	_search.text_changed.connect(func(_text: String) -> void: _filter_entries())
	page.add_child(_search)

	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 10)
	page.add_child(filters)
	_category = OptionButton.new()
	_category.add_item("全部条目")
	_category.select(0)
	_category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_category.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_category.item_selected.connect(func(_index: int) -> void: _filter_entries())
	filters.add_child(_category)
	_count = _label("", 17, MUTED)
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	filters.add_child(_count)
	_catalog = ItemList.new()
	_catalog.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_catalog.add_theme_constant_override("v_separation", 11)
	_catalog.add_theme_stylebox_override("panel", _style(Color("fbf4e49c"), GOLD, 8, 5))
	_catalog.item_selected.connect(_show_entry)
	page.add_child(_catalog)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	page.add_child(actions)
	var back := _button("返回开始屏幕")
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(func() -> void: closed.emit())
	actions.add_child(back)
	var credits := _button("史料与制作名单")
	credits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits.pressed.connect(func() -> void: credits_requested.emit())
	actions.add_child(credits)


func _build_details(page: VBoxContainer) -> void:
	_details_scroll = ScrollContainer.new()
	_details_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(_details_scroll)
	_details = VBoxContainer.new()
	_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details.add_theme_constant_override("separation", 8)
	_details_scroll.add_child(_details)
	_heading = _label("", 28, TEAL, true)
	_details.add_child(_heading)
	_era = _label("三朝之变", 17, Color("963b2a"))
	_details.add_child(_era)

	var mount := PanelContainer.new()
	mount.add_theme_stylebox_override("panel", _style(Color("e4d5b650"), GOLD, 8, 8))
	_image = TextureRect.new()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.custom_minimum_size.y = 232
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mount.add_child(_image)
	_details.add_child(mount)

	_gallery = HBoxContainer.new()
	_gallery.alignment = BoxContainer.ALIGNMENT_CENTER
	_gallery.add_theme_constant_override("separation", 12)
	_details.add_child(_gallery)
	_previous_image = _button("上一张", 16)
	_previous_image.pressed.connect(func() -> void: _show_image(_image_index - 1))
	_gallery.add_child(_previous_image)
	_gallery_count = _label("", 16, MUTED)
	_gallery_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_gallery.add_child(_gallery_count)
	_next_image = _button("下一张", 16)
	_next_image.pressed.connect(func() -> void: _show_image(_image_index + 1))
	_gallery.add_child(_next_image)
	_caption = _label("", 17, MUTED, true)
	_details.add_child(_caption)
	_body = _label("", 22, INK, true)
	_body.add_theme_constant_override("line_spacing", 6)
	_details.add_child(_body)

	_empty = _label("没有找到符合条件的条目。", 22, MUTED, true)
	_empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page.add_child(_empty)


func _load_entries() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(ENTRIES_PATH))
	if not data is Array:
		_empty.text = "暂时无法读取百科条目。"
		return
	_entries = data
	var categories: Array[String] = []
	for entry: Dictionary in _entries:
		var category: String = entry["category"]
		if category not in categories:
			categories.append(category)
			_category.add_item(category)


func _filter_entries() -> void:
	var selected_id: String = _entry.get("id", "")
	var selection := 0
	var query := _search.text.strip_edges().to_lower()
	var category := _category.get_item_text(_category.selected)
	_catalog.clear()
	_filtered.clear()
	for entry: Dictionary in _entries:
		if _category.selected > 0 and entry["category"] != category:
			continue
		var searchable := "%s %s %s %s" % [entry["title"], entry["body"], entry["caption"], entry["category"]]
		if not query.is_empty() and not searchable.to_lower().contains(query):
			continue
		if entry["id"] == selected_id:
			selection = _filtered.size()
		_filtered.append(entry)
		var row := _catalog.add_item(entry["title"])
		_catalog.set_item_tooltip(row, entry["title"])
	_count.text = "%d 条" % _filtered.size()
	_details_scroll.visible = not _filtered.is_empty()
	_empty.visible = _filtered.is_empty()
	if _filtered.is_empty():
		return
	_catalog.select(selection)
	_catalog.ensure_current_is_visible()
	_show_entry(selection)


func _show_entry(index: int) -> void:
	_entry = _filtered[index]
	_heading.text = _entry["title"]
	_era.visible = _entry["era_change"]
	_caption.text = _entry["caption"]
	_body.text = _entry["body"]
	_details_scroll.scroll_vertical = 0
	_show_image(0)


func _show_image(index: int) -> void:
	var paths: Array = _entry["images"]
	_image_index = index
	_image.texture = load(paths[index]) as Texture2D
	_gallery.visible = paths.size() > 1
	_gallery_count.text = "%d / %d" % [index + 1, paths.size()]
	_previous_image.disabled = index == 0
	_next_image.disabled = index == paths.size() - 1


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		closed.emit()


func _label(caption: String, font_size: int, color: Color, wrap := false) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(caption: String, font_size := 19) -> Button:
	var button := Button.new()
	button.text = caption
	button.add_theme_font_size_override("font_size", font_size)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button


func _book_theme() -> Theme:
	var book_theme := Theme.new()
	book_theme.default_font = preload("res://assets/fonts/MingKai.tres")
	book_theme.default_font_size = 21
	for type in [&"Button", &"OptionButton", &"LineEdit", &"ItemList", &"PopupMenu"]:
		book_theme.set_color("font_color", type, INK)
		book_theme.set_color("font_hover_color", type, TEAL)
		book_theme.set_color("font_pressed_color", type, TEAL)
		book_theme.set_color("font_focus_color", type, TEAL)
		book_theme.set_color("font_selected_color", type, Color("fff7e4"))
		book_theme.set_stylebox("focus", type, _style(Color.TRANSPARENT, TEAL, 0, 0))
	for type in [&"Button", &"OptionButton", &"LineEdit"]:
		book_theme.set_stylebox("normal", type, _style(PAPER, GOLD, 10, 5))
		book_theme.set_stylebox("hover", type, _style(Color("fff8e7"), GOLD, 10, 5))
		book_theme.set_stylebox("pressed", type, _style(Color("e1d3b6"), GOLD, 10, 5))
	book_theme.set_color("font_placeholder_color", "LineEdit", MUTED)
	book_theme.set_color("clear_button_color", "LineEdit", MUTED)
	book_theme.set_color("caret_color", "LineEdit", TEAL)
	book_theme.set_color("selection_color", "LineEdit", TEAL)
	book_theme.set_constant("modulate_arrow", "OptionButton", 1)
	book_theme.set_color("font_hovered_color", "ItemList", TEAL)
	book_theme.set_color("font_hovered_selected_color", "ItemList", Color("fff7e4"))
	book_theme.set_stylebox("hovered", "ItemList", _style(PAPER, Color.TRANSPARENT, 3, 0))
	var selected := _style(TEAL, TEAL, 3, 0)
	var hovered_selected := _style(TEAL_HOVER, TEAL_HOVER, 3, 0)
	book_theme.set_stylebox("selected", "ItemList", selected)
	book_theme.set_stylebox("selected_focus", "ItemList", selected)
	book_theme.set_stylebox("hovered_selected", "ItemList", hovered_selected)
	book_theme.set_stylebox("hovered_selected_focus", "ItemList", hovered_selected)
	book_theme.set_stylebox("panel", "PopupMenu", _style(PAPER, GOLD, 8, 5))
	book_theme.set_stylebox("hover", "PopupMenu", _style(Color("e1d3b6"), GOLD, 8, 5))
	book_theme.set_stylebox("scroll", "VScrollBar", _style(Color("e7dbc2"), Color.TRANSPARENT, 4, 0))
	book_theme.set_stylebox("grabber", "VScrollBar", _style(GOLD, Color.TRANSPARENT, 4, 0))
	book_theme.set_stylebox("grabber_highlight", "VScrollBar", _style(MUTED, Color.TRANSPARENT, 4, 0))
	book_theme.set_stylebox("grabber_pressed", "VScrollBar", _style(MUTED, Color.TRANSPARENT, 4, 0))
	return book_theme


func _style(fill: Color, border: Color, padding_x: int, padding_y: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = padding_x
	style.content_margin_right = padding_x
	style.content_margin_top = padding_y
	style.content_margin_bottom = padding_y
	return style
