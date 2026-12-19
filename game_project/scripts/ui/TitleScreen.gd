extends Control

## 《大明织造录》主界面：案头手卷 + 三朝缓慢叠化 + 主菜单 / 设置 / 存档 / 史料。

const ERA_SHORT := ["永乐", "弘治", "万历"]
const ERA_MOTTO := ["礼乐初定", "务本崇俭", "礼奢宁俭"]
const ERA_PATHS := [
	"res://assets/title/era_yongle.webp",
	"res://assets/title/era_hongzhi.webp",
	"res://assets/title/era_wanli.webp",
]
const ERA_FALLBACKS := [
	"res://assets/events/era_yongle.png",
	"res://assets/events/era_hongzhi.png",
	"res://assets/events/era_wanli.png",
]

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
const ClothingEncyclopedia := preload("res://scripts/ui/ClothingEncyclopedia.gd")

const MENU_ITEMS := [
	["new", "新城　24×24"],
	["classic", "经典　9×9"],
	["volumes", "任务专卷"],
	["load", "读取存档"],
	["demo", "演示存档"],
	["credits", "史料与制作"],
	["settings", "设置"],
	["quit", "退出"],
]

var _new_grid := 24
var _font: Font
var _title_font: FontVariation
var _era_index := 0
var _era_rects: Array[TextureRect] = []
var _era_caption: Label
var _era_timer: Timer
var _scroll_root: Control
var _menu_buttons: Array[Button] = []
var _encyclopedia: ClothingEncyclopedia

var _modal_layer: Control
var _modal_panel: PanelContainer
var _modal_title: Label
var _modal_body: VBoxContainer
var _modal_footer: HBoxContainer
var _modal_kind := ""

var _intro_layer: Control
var _intro_rects: Array[TextureRect] = []
var _intro_title_group: Control
var _intro_title_tex: TextureRect
var _intro_title_shadow: TextureRect
var _intro_tagline: Label
var _intro_caption: Label
var _intro_fx: Control
var _ink_trail: Control
var _intro_seal: PanelContainer
var _intro_seal_label: Label
var _intro_skip: Button
var _intro_progress: ColorRect
var _intro_progress_tween: Tween
var _intro_active := false
var _intro_token := 0
var _intro_done := false
var _story: Control
var _story_active := false

var _fade_overlay: ColorRect
var _music_player: AudioStreamPlayer
var _sfx_players := {}
var _title_muted := false
var _brush_cursor_black: Texture2D
var _brush_cursor_white: Texture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = load("res://assets/fonts/MingKai.tres") as Font
	_title_font = FontVariation.new()
	_title_font.base_font = _font
	_title_font.variation_embolden = 1.1
	_brush_cursor_black = load("res://assets/ui/brush_cursor.png") as Texture2D
	_brush_cursor_white = load("res://assets/ui/brush_cursor_white.png") as Texture2D
	_set_brush_cursor(false)
	_build_backdrop()
	_build_scroll()
	_build_menu()
	_build_modal_layer()
	_build_intro()
	_build_fade_overlay()
	_setup_audio()
	_show_era_instant(0)
	_era_timer = Timer.new()
	_era_timer.wait_time = 14.0
	_era_timer.one_shot = false
	_era_timer.timeout.connect(_advance_era)
	add_child(_era_timer)
	_era_timer.start()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.8)


# ==============================================================================
# 样式与基础控件
# ==============================================================================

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
	var b := Button.new()
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", COL_IVORY if primary else COL_INK)
	b.add_theme_color_override("font_hover_color", COL_IVORY if primary else COL_TEAL)
	b.add_theme_color_override("font_pressed_color", COL_IVORY)
	b.add_theme_color_override("font_disabled_color", Color("8b8170"))
	var normal := _style(COL_TEAL if primary else COL_PAPER_DEEP, COL_GOLD if primary else COL_BORDER, 1, 5, 16, 8)
	var hover := _style(COL_TEAL_LIGHT if primary else Color("fff8e8"), COL_GOLD, 1, 5, 16, 8)
	var pressed := _style(COL_TEAL, COL_GOLD, 1, 5, 16, 8)
	var disabled := _style(Color("e6decb"), Color("cfc4ad"), 1, 5, 16, 8)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


# ==============================================================================
# 背景与手卷
# ==============================================================================

func _build_backdrop() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/ui/title_backdrop.gdshader") as Shader
	bg.material = mat
	add_child(bg)


func _build_scroll() -> void:
	_scroll_root = Control.new()
	_scroll_root.set_anchors_preset(Control.PRESET_CENTER)
	_scroll_root.offset_left = -700
	_scroll_root.offset_right = 700
	_scroll_root.offset_top = -404
	_scroll_root.offset_bottom = 404
	_scroll_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_scroll_root)

	var shadow := Panel.new()
	shadow.position = Vector2(-12, -10)
	shadow.size = Vector2(1424, 828)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.add_theme_stylebox_override("panel", _style(Color(0, 0, 0, 0.34), Color(0, 0, 0, 0), 0, 10, 0, 0, true))
	_scroll_root.add_child(shadow)

	var brocade := ShaderMaterial.new()
	brocade.shader = load("res://scripts/ui/title_brocade.gdshader") as Shader
	for y in [0.0, 782.0]:
		var mount := ColorRect.new()
		mount.position = Vector2(28, y)
		mount.size = Vector2(1344, 26)
		mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mount.material = brocade
		_scroll_root.add_child(mount)
	for y in [26.0, 782.0]:
		var line := ColorRect.new()
		line.position = Vector2(28, y - 0.8)
		line.size = Vector2(1344, 1.6)
		line.color = Color("c9a45c")
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_scroll_root.add_child(line)

	_make_roller(0.0)
	_make_roller(1372.0)

	var clip := Control.new()
	clip.name = "PaintingClip"
	clip.position = Vector2(28, 26)
	clip.size = Vector2(1344, 756)
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_root.add_child(clip)

	for i in 3:
		var rect := TextureRect.new()
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		rect.texture = _load_era_texture(i)
		rect.position = Vector2(-30, -17)
		rect.size = Vector2(1404, 790)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.modulate.a = 1.0 if i == 0 else 0.0
		clip.add_child(rect)
		_era_rects.append(rect)
		_start_painting_drift(rect)

	var grad := Gradient.new()
	grad.set_color(0, Color(0.045, 0.065, 0.065, 0.64))
	grad.set_color(1, Color(0.045, 0.065, 0.065, 0.0))
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.width = 256
	grad_tex.height = 8
	grad_tex.fill_from = Vector2(0.0, 0.5)
	grad_tex.fill_to = Vector2(1.0, 0.5)
	var veil := TextureRect.new()
	veil.texture = grad_tex
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.position = Vector2(28, 26)
	veil.size = Vector2(480, 756)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_root.add_child(veil)

	_era_caption = Label.new()
	_era_caption.position = Vector2(880, 702)
	_era_caption.size = Vector2(460, 44)
	_era_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_era_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_era_caption.add_theme_font_override("font", _title_font)
	_era_caption.add_theme_font_size_override("font_size", 24)
	_era_caption.add_theme_color_override("font_color", Color("fff4dd"))
	_era_caption.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.06, 0.88))
	_era_caption.add_theme_constant_override("outline_size", 9)
	_era_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_root.add_child(_era_caption)

	# 右侧引首题签
	var strip := PanelContainer.new()
	strip.position = Vector2(1184, 72)
	strip.size = Vector2(164, 636)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_stylebox_override("panel", _style(Color("f6eedbe8"), Color("b8955a"), 2, 4, 10, 14, true))
	_scroll_root.add_child(strip)
	var strip_box := VBoxContainer.new()
	strip_box.alignment = BoxContainer.ALIGNMENT_CENTER
	strip_box.add_theme_constant_override("separation", 6)
	strip.add_child(strip_box)
	var title_tex := TextureRect.new()
	title_tex.texture = load("res://assets/title/title_vertical.png") as Texture2D
	title_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_tex.custom_minimum_size = Vector2(130, 468)
	title_tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title_tex.modulate = COL_INK
	title_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip_box.add_child(title_tex)
	var seal := PanelContainer.new()
	seal.custom_minimum_size = Vector2(64, 64)
	seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	seal.add_theme_stylebox_override("panel", _style(COL_CINNABAR, Color("7c251c"), 1, 3, 2, 2))
	var seal_lbl := Label.new()
	seal_lbl.text = "松汀\n织造"
	seal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal_lbl.add_theme_font_override("font", _font)
	seal_lbl.add_theme_font_size_override("font_size", 17)
	seal_lbl.add_theme_constant_override("line_spacing", -2)
	seal_lbl.add_theme_color_override("font_color", COL_IVORY)
	seal.add_child(seal_lbl)
	strip_box.add_child(seal)
	var sub_lbl := Label.new()
	sub_lbl.text = "经纬成章\n衣冠载礼"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_override("font", _font)
	sub_lbl.add_theme_font_size_override("font_size", 19)
	sub_lbl.add_theme_constant_override("line_spacing", 2)
	sub_lbl.add_theme_color_override("font_color", COL_TEAL)
	strip_box.add_child(sub_lbl)

	# 案头题跋与版本
	var colophon := _label("岁办织造 · 匠籍在册 · 三朝衣冠", 16, Color("cdbb95"))
	colophon.position = Vector2(38, 862)
	add_child(colophon)
	var version := _label("大明织造录 · V4 PRO", 15, Color("a99a7d"))
	version.position = Vector2(1320, 862)
	version.size = Vector2(240, 24)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(version)

	var mute := _make_button("♪", 18)
	mute.position = Vector2(1518, 10)
	mute.size = Vector2(46, 36)
	mute.tooltip_text = "主界面音乐开关"
	mute.pressed.connect(_toggle_title_mute)
	add_child(mute)


func _make_roller(x: float) -> void:
	var body := Panel.new()
	body.position = Vector2(x, -8)
	body.size = Vector2(28, 824)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_theme_stylebox_override("panel", _style(Color("3a2317"), Color("1f130d"), 1, 4, 0, 0, true))
	_scroll_root.add_child(body)
	var hi := ColorRect.new()
	hi.position = Vector2(x + 7, 0)
	hi.size = Vector2(3, 808)
	hi.color = Color(0.78, 0.55, 0.32, 0.32)
	hi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_root.add_child(hi)
	for cap_y in [-12.0, 810.0]:
		var cap := Panel.new()
		cap.position = Vector2(x - 4, cap_y)
		cap.size = Vector2(36, 14)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cap.add_theme_stylebox_override("panel", _style(COL_GOLD, Color("6b4a21"), 1, 5, 0, 0, true))
		_scroll_root.add_child(cap)


func _start_painting_drift(rect: TextureRect) -> void:
	var base := rect.position
	var tw := rect.create_tween().set_loops()
	tw.tween_property(rect, "position", base + Vector2(-8, -3), 16.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(rect, "position", base + Vector2(8, 3), 16.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(rect, "position", base, 16.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _load_era_texture(index: int) -> Texture2D:
	if ResourceLoader.exists(ERA_PATHS[index]):
		var tex := load(ERA_PATHS[index]) as Texture2D
		if tex != null:
			return tex
	if ResourceLoader.exists(ERA_FALLBACKS[index]):
		return load(ERA_FALLBACKS[index]) as Texture2D
	return null


func _era_caption_text(index: int) -> String:
	return "%s · %s" % [ERA_SHORT[index], ERA_MOTTO[index]]


func _show_era_instant(index: int) -> void:
	_era_index = wrapi(index, 0, 3)
	for i in _era_rects.size():
		_era_rects[i].modulate.a = 1.0 if i == _era_index else 0.0
	if _era_caption != null:
		_era_caption.text = _era_caption_text(_era_index)
		_era_caption.modulate.a = 1.0


func _advance_era() -> void:
	if _intro_active or _modal_layer.visible or _intro_done or (_encyclopedia != null and _encyclopedia.visible):
		return
	var next := (_era_index + 1) % 3
	_transition_era(next)


func _transition_era(next: int) -> void:
	if next == _era_index:
		return
	var prev := _era_index
	_era_index = next
	_era_caption.text = _era_caption_text(next)
	_era_caption.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_era_rects[prev], "modulate:a", 0.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_era_rects[next], "modulate:a", 1.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var cap_tw := create_tween()
	cap_tw.tween_property(_era_caption, "modulate:a", 1.0, 1.2).set_delay(0.7)


# ==============================================================================
# 菜单
# ==============================================================================

func _build_menu() -> void:
	var seal := PanelContainer.new()
	seal.position = Vector2(148, 166)
	seal.size = Vector2(62, 62)
	seal.add_theme_stylebox_override("panel", _style(COL_CINNABAR, Color("7c251c"), 1, 3, 2, 2, true))
	var seal_lbl := Label.new()
	seal_lbl.text = "松\n汀"
	seal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal_lbl.add_theme_font_override("font", _font)
	seal_lbl.add_theme_font_size_override("font_size", 21)
	seal_lbl.add_theme_constant_override("line_spacing", -2)
	seal_lbl.add_theme_color_override("font_color", COL_IVORY)
	seal.add_child(seal_lbl)
	add_child(seal)

	var menu := VBoxContainer.new()
	menu.position = Vector2(148, 244)
	menu.size = Vector2(320, 0)
	menu.add_theme_constant_override("separation", 8)
	add_child(menu)
	for pair in MENU_ITEMS:
		var item_id := String(pair[0])
		var btn := Button.new()
		btn.text = "  " + String(pair[1])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(320, 55)
		btn.add_theme_font_override("font", _font)
		btn.add_theme_font_size_override("font_size", 27)
		btn.add_theme_color_override("font_color", COL_INK)
		btn.add_theme_color_override("font_hover_color", COL_TEAL)
		btn.add_theme_color_override("font_pressed_color", COL_IVORY)
		var normal := _style(Color("f6efdfe6"), COL_BORDER, 1, 4, 22, 10, true)
		var hover := _style(Color("fff8e8f4"), COL_GOLD_LIGHT, 2, 4, 22, 10, true)
		hover.border_width_left = 6
		var pressed := _style(COL_TEAL, COL_GOLD_LIGHT, 1, 4, 22, 10, true)
		btn.add_theme_stylebox_override("normal", normal)
		btn.add_theme_stylebox_override("hover", hover)
		btn.add_theme_stylebox_override("pressed", pressed)
		btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		btn.mouse_entered.connect(_play_hover)
		btn.pressed.connect(_on_menu_pressed.bind(item_id))
		menu.add_child(btn)
		_menu_buttons.append(btn)


func _play_hover() -> void:
	_play_sfx("page", 1.05)


func _set_brush_cursor(dark_background: bool) -> void:
	var tex := _brush_cursor_white if dark_background else _brush_cursor_black
	if tex == null:
		return
	Input.set_custom_mouse_cursor(tex, Input.CURSOR_ARROW, Vector2(10, 10))
	Input.set_custom_mouse_cursor(tex, Input.CURSOR_POINTING_HAND, Vector2(10, 10))


func _on_menu_pressed(item_id: String) -> void:
	if _intro_active:
		return
	_play_sfx("confirm")
	match item_id:
		"new", "classic":
			_new_grid = 24 if item_id == "new" else 9
			_play_intro_and_start_game()
		"load":
			_open_modal("load")
		"volumes":
			_open_modal("volumes")
		"demo":
			_open_modal("demo")
		"credits":
			_open_encyclopedia()
		"settings":
			_open_modal("settings")
		"quit":
			_quit_game()


func _quit_game() -> void:
	_go_to_scene("", true)


func _open_encyclopedia() -> void:
	if _encyclopedia == null:
		_encyclopedia = ClothingEncyclopedia.new()
		_encyclopedia.closed.connect(func() -> void:
			_encyclopedia.hide()
			_play_sfx("close", 1.05)
		)
		_encyclopedia.credits_requested.connect(func() -> void:
			_encyclopedia.hide()
			_open_modal("credits")
		)
		add_child(_encyclopedia)
	_encyclopedia.show()
	_play_sfx("open", 0.95)


# ==============================================================================
# 弹窗框架
# ==============================================================================

func _build_modal_layer() -> void:
	_modal_layer = Control.new()
	_modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.visible = false
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.z_index = 50
	add_child(_modal_layer)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.06, 0.06, 0.74)
	_modal_layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(center)
	_modal_panel = PanelContainer.new()
	_modal_panel.custom_minimum_size = Vector2(1040, 780)
	_modal_panel.add_theme_stylebox_override("panel", _style(COL_PAPER, COL_GOLD, 2, 8, 28, 22, true))
	center.add_child(_modal_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_modal_panel.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	box.add_child(header)
	_modal_title = Label.new()
	_modal_title.add_theme_font_override("font", _title_font)
	_modal_title.add_theme_font_size_override("font_size", 30)
	_modal_title.add_theme_color_override("font_color", COL_CINNABAR)
	_modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_modal_title)
	var close := _make_button("×", 24)
	close.custom_minimum_size = Vector2(44, 40)
	close.pressed.connect(_close_modal)
	header.add_child(close)
	var sep := ColorRect.new()
	sep.color = Color("c9b48c")
	sep.custom_minimum_size = Vector2(0, 1)
	box.add_child(sep)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_modal_body = VBoxContainer.new()
	_modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_body.add_theme_constant_override("separation", 12)
	scroll.add_child(_modal_body)
	_modal_footer = HBoxContainer.new()
	_modal_footer.alignment = BoxContainer.ALIGNMENT_END
	_modal_footer.add_theme_constant_override("separation", 10)
	box.add_child(_modal_footer)


func _open_modal(kind: String) -> void:
	_modal_kind = kind
	_clear_children(_modal_body)
	_clear_children(_modal_footer)
	match kind:
		"settings":
			_build_settings_modal()
		"load":
			_build_load_modal()
		"volumes":
			_build_volumes_modal()
		"demo":
			_build_demo_modal()
		"credits":
			_build_credits_modal()
	_modal_layer.visible = true
	_modal_layer.modulate.a = 0.0
	create_tween().tween_property(_modal_layer, "modulate:a", 1.0, 0.18)
	_play_sfx("open", 0.95)


func _close_modal() -> void:
	if not _modal_layer.visible:
		return
	if _modal_kind == "credits" and _encyclopedia != null:
		_encyclopedia.show()
	_modal_layer.visible = false
	_modal_kind = ""
	_clear_children(_modal_body)
	_clear_children(_modal_footer)
	_play_sfx("close", 1.05)


# ==============================================================================
# 设置页
# ==============================================================================

func _section_header(title: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := _label(title, 22, COL_TEAL, true)
	row.add_child(lbl)
	var line := ColorRect.new()
	line.color = Color("c9b48c")
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)
	_modal_body.add_child(row)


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
	_modal_body.add_child(row)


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
	_modal_body.add_child(row)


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
		_play_sfx("tap", 1.1 if on else 0.92)
	)
	row.add_child(toggle)
	_modal_body.add_child(row)


func _build_settings_modal() -> void:
	_modal_title.text = "系统设置"
	var tip := _label("修改即时生效并自动保存。", 16, COL_INK_MUTED)
	_modal_body.add_child(tip)

	_section_header("声音")
	_add_slider_row("主音量", "master_volume", 0.0, 100.0, 1.0, func(v: float) -> String: return "%d" % roundi(v))
	_add_slider_row("音乐音量", "music_volume", 0.0, 100.0, 1.0, func(v: float) -> String: return "%d" % roundi(v))
	_add_slider_row("音效音量", "sfx_volume", 0.0, 100.0, 1.0, func(v: float) -> String: return "%d" % roundi(v))

	_section_header("画面")
	var res_items: Array = []
	for r in Settings.RESOLUTIONS:
		res_items.append(String(r).replace("x", " × "))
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
		_open_modal("settings")
	)
	_modal_footer.add_child(reset_btn)
	var back_btn := _make_button("返回", 19, true)
	back_btn.pressed.connect(_close_modal)
	_modal_footer.add_child(back_btn)


# ==============================================================================
# 读取存档 / 演示存档 / 史料与制作
# ==============================================================================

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


func _build_load_modal() -> void:
	_modal_title.text = "读取存档"
	var tip := _label("自动存档在季结后写入；游戏中按 Esc 打开暂停菜单，可随时保存至三个手动存档位，也可在局内读档或继续从本页读取。", 16, COL_INK_MUTED)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body.add_child(tip)
	for meta in SaveManager.list_saves():
		var slot := String(meta.get("slot", ""))
		var exists := bool(meta.get("exists", false))
		var row_panel := PanelContainer.new()
		row_panel.add_theme_stylebox_override("panel", _style(COL_PAPER_DEEP, COL_BORDER, 1, 6, 16, 12))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row_panel.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		row.add_child(info)
		var slot_title := String(meta.get("label", slot))
		if exists:
			var side := int(meta.get("grid_size", 9))
			slot_title += "　%d×%d" % [side, side]
		var title := _label(slot_title, 22, COL_CINNABAR if slot == "auto" else COL_TEAL, true)
		info.add_child(title)
		var line := _label(_meta_line(meta), 18, COL_INK if exists else COL_INK_MUTED)
		info.add_child(line)
		if exists:
			var ts := _label("保存时间：" + String(meta.get("timestamp", "")), 14, COL_INK_MUTED)
			info.add_child(ts)
		var load_btn := _make_button("读取", 18, true)
		load_btn.custom_minimum_size = Vector2(92, 40)
		load_btn.disabled = not exists
		load_btn.pressed.connect(_on_load_slot.bind(slot))
		row.add_child(load_btn)
		var del_btn := _make_button("删除", 18)
		del_btn.custom_minimum_size = Vector2(92, 40)
		del_btn.disabled = not exists
		del_btn.pressed.connect(_on_delete_slot.bind(slot))
		row.add_child(del_btn)
		_modal_body.add_child(row_panel)
	var back_btn := _make_button("返回", 19, true)
	back_btn.pressed.connect(_close_modal)
	_modal_footer.add_child(back_btn)


func _on_load_slot(slot: String) -> void:
	var payload: Dictionary = SaveManager.load_slot(slot)
	if payload.is_empty():
		return
	_play_sfx("decree")
	_load_payload(payload, false)


func _on_delete_slot(slot: String) -> void:
	SaveManager.delete_slot(slot)
	_play_sfx("close")
	_open_modal("load")


func _build_volumes_modal() -> void:
	_modal_title.text = "任务专卷"
	for item in [
		["官局纪事", "跟随掌柜学织造，承接书生与女眷的民单。对照官样制衣，查验礼部回执，再从图鉴重试。三朝另有六项特贡。", "res://scenes/MingZhizaoDemo.tscn"],
		["五道敕令", "从两匹素棉布起步，依次完成祭礼正色、孔雀补服、京营战袍与织金朝服。逾期须领罚补办。", "res://scenes/Main.tscn"],
	]:
		var button := _make_button(item[0], 23, true)
		button.custom_minimum_size.y = 54
		button.pressed.connect(_go_to_scene.bind(item[2], false))
		_modal_body.add_child(button)
		var description := _label(item[1], 19, COL_INK)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_body.add_child(description)
	var note := _label("专卷独立开局，不保存城建进度。按 F2 返回标题，官局纪事中按 F1 重温教习。", 17, COL_INK_MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body.add_child(note)
	var back := _make_button("返回", 19, true)
	back.pressed.connect(_close_modal)
	_modal_footer.add_child(back)


func _build_demo_modal() -> void:
	_modal_title.text = "演示存档"
	var tip := _label("内置演示卷宗，载入不会覆盖你的正常存档。", 16, COL_INK_MUTED)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_body.add_child(tip)
	var demos: Array[Dictionary] = SaveManager.list_demo_saves()
	if demos.is_empty():
		_modal_body.add_child(_label("尚未生成演示存档。", 19, COL_INK_MUTED))
	else:
		for meta in demos:
			var demo_id := String(meta.get("demo_id", ""))
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _style(COL_PAPER_DEEP, COL_BORDER, 1, 6, 16, 12))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 16)
			card.add_child(row)
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_theme_constant_override("separation", 5)
			row.add_child(info)
			info.add_child(_label(String(meta.get("title", meta.get("era_name", demo_id))), 23, COL_CINNABAR, true))
			var desc := _label(String(meta.get("description", "演示卷宗")), 17, COL_INK)
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.add_child(desc)
			info.add_child(_label(_meta_line(meta), 16, COL_INK_MUTED))
			var load_btn := _make_button("载入演示", 18, true)
			load_btn.custom_minimum_size = Vector2(120, 42)
			load_btn.pressed.connect(_on_load_demo.bind(demo_id))
			row.add_child(load_btn)
			_modal_body.add_child(card)
	var back_btn := _make_button("返回", 19, true)
	back_btn.pressed.connect(_close_modal)
	_modal_footer.add_child(back_btn)


func _on_load_demo(demo_id: String) -> void:
	var payload: Dictionary = SaveManager.load_demo(demo_id)
	if payload.is_empty():
		return
	_play_sfx("decree")
	_load_payload(payload, true)


func _credits_section(title: String, body: String) -> void:
	_modal_body.add_child(_label(title, 22, COL_TEAL, true))
	var lbl := _label(body, 18, COL_INK)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_constant_override("line_spacing", 4)
	_modal_body.add_child(lbl)


func _build_credits_modal() -> void:
	_modal_title.text = "史料与制作"
	_credits_section("史料考据",
		"本作以明代官营织造与衣冠礼制为题材，参考《明史·舆服志》《大明会典》《明太祖实录》等文献，以及明代服饰与江南水乡图像资料。三幕纪年（永乐 1409、弘治 1488、万历 1573）与服饰形制尽量贴近史实；松汀织造局、沈廷仪、柳青禾等人物与具体剧情为艺术化虚构，不作史料原文引用。")
	_credits_section("制作团队",
		"韩炅伶 3D建模、UI设计、资产制作\n"
		+ "张云翼 故事策划、史实考据、UI制作\n"
		+ "欧阳辉 城市营建玩法设计、程序制作、UI设计\n"
		+ "唐文涵 礼制规则玩法设计、程序集成与验收、效果制作")
	_credits_section("素材与 AI 使用",
		"3D 建筑与场景资产、2D 事件插画与主视觉、分层服饰与纹样、程序合成配乐与拟音均已登记来源；AI 辅助承担初稿与草稿，由队员完成形制核查、取舍与实机装配。详见随包《02_选题依据与真实出处表》《03_素材来源与授权凭证清单》《04_AI使用与现场人工修改记录》。")
	_credits_section("版本",
		"《大明织造录》V4 PRO　·　Godot 4.7.2　·　2026 文脉新生 Hackathon\n三朝主视觉为本次现场新绘/新生成资产。")
	var back_btn := _make_button("返回百科", 19, true)
	back_btn.pressed.connect(_close_modal)
	_modal_footer.add_child(back_btn)


# ==============================================================================
# 入场动画与场景切换
# ==============================================================================

func _build_intro() -> void:
	_intro_layer = Control.new()
	_intro_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_layer.visible = false
	_intro_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_intro_layer.z_index = 100
	add_child(_intro_layer)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("070b0b")
	_intro_layer.add_child(bg)
	for i in 3:
		var rect := TextureRect.new()
		rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		rect.texture = _load_era_texture(i)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://scripts/ui/ink_reveal.gdshader") as Shader
		mat.set_shader_parameter("reveal", 0.0)
		mat.set_shader_parameter("seed", 1.3 + float(i) * 3.7)
		rect.material = mat
		rect.modulate.a = 1.0
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_intro_layer.add_child(rect)
		_intro_rects.append(rect)
	_intro_fx = load("res://scripts/ui/IntroFx.gd").new()
	_intro_layer.add_child(_intro_fx)
	_ink_trail = load("res://scripts/ui/InkTrail.gd").new()
	_intro_layer.add_child(_ink_trail)

	_intro_title_group = Control.new()
	_intro_title_group.set_anchors_preset(Control.PRESET_CENTER)
	_intro_title_group.offset_left = -520
	_intro_title_group.offset_right = 520
	_intro_title_group.offset_top = -170
	_intro_title_group.offset_bottom = 50
	_intro_title_group.pivot_offset = Vector2(520, 110)
	_intro_title_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_layer.add_child(_intro_title_group)
	for shadow in [true, false]:
		var tex := TextureRect.new()
		tex.texture = load("res://assets/title/title_horizontal.png") as Texture2D
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.position = Vector2(0, 7) if shadow else Vector2.ZERO
		tex.size = Vector2(1040, 220)
		tex.modulate = Color(0.025, 0.035, 0.035, 0.72) if shadow else Color("f7e6bc")
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_intro_title_group.add_child(tex)
		if shadow:
			_intro_title_shadow = tex
		else:
			_intro_title_tex = tex
	_intro_title_group.modulate.a = 0.0

	_intro_tagline = Label.new()
	_intro_tagline.text = "经纬成章 · 衣冠载礼"
	_intro_tagline.set_anchors_preset(Control.PRESET_CENTER)
	_intro_tagline.offset_left = -500
	_intro_tagline.offset_right = 500
	_intro_tagline.offset_top = 70
	_intro_tagline.offset_bottom = 130
	_intro_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_tagline.add_theme_font_override("font", _font)
	_intro_tagline.add_theme_font_size_override("font_size", 30)
	_intro_tagline.add_theme_color_override("font_color", Color("e8d6ad"))
	_intro_tagline.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.05, 0.9))
	_intro_tagline.add_theme_constant_override("outline_size", 9)
	_intro_tagline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_layer.add_child(_intro_tagline)

	_intro_caption = Label.new()
	_intro_caption.set_anchors_preset(Control.PRESET_CENTER)
	_intro_caption.offset_left = -640
	_intro_caption.offset_right = 640
	_intro_caption.offset_top = 250
	_intro_caption.offset_bottom = 320
	_intro_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_caption.add_theme_font_override("font", _title_font)
	_intro_caption.add_theme_font_size_override("font_size", 36)
	_intro_caption.add_theme_color_override("font_color", Color("fff4dd"))
	_intro_caption.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.05, 0.92))
	_intro_caption.add_theme_constant_override("outline_size", 12)
	_intro_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_layer.add_child(_intro_caption)

	_intro_seal = PanelContainer.new()
	_intro_seal.set_anchors_preset(Control.PRESET_CENTER)
	_intro_seal.offset_left = -78
	_intro_seal.offset_right = 78
	_intro_seal.offset_top = 60
	_intro_seal.offset_bottom = 216
	_intro_seal.pivot_offset = Vector2(78, 78)
	_intro_seal.rotation = deg_to_rad(-4.0)
	_intro_seal.add_theme_stylebox_override("panel", _style(COL_CINNABAR, Color("f2dfb0"), 2, 5, 4, 4, true))
	_intro_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_seal.modulate.a = 0.0
	_intro_layer.add_child(_intro_seal)
	_intro_seal_label = Label.new()
	_intro_seal_label.text = "开\n卷"
	_intro_seal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_seal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_intro_seal_label.add_theme_font_override("font", _title_font)
	_intro_seal_label.add_theme_font_size_override("font_size", 56)
	_intro_seal_label.add_theme_constant_override("line_spacing", -8)
	_intro_seal_label.add_theme_color_override("font_color", COL_IVORY)
	_intro_seal.add_child(_intro_seal_label)

	_intro_skip = _make_button("跳过入场 · 空格", 17)
	_intro_skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_intro_skip.offset_left = -220
	_intro_skip.offset_right = -40
	_intro_skip.offset_top = -68
	_intro_skip.offset_bottom = -28
	_intro_skip.pressed.connect(_skip_all_intro)
	_intro_layer.add_child(_intro_skip)
	_intro_progress = ColorRect.new()
	_intro_progress.anchor_left = 0.0
	_intro_progress.anchor_right = 0.0
	_intro_progress.anchor_top = 1.0
	_intro_progress.anchor_bottom = 1.0
	_intro_progress.offset_left = 0.0
	_intro_progress.offset_right = 0.0
	_intro_progress.offset_top = -4.0
	_intro_progress.offset_bottom = 0.0
	_intro_progress.color = COL_GOLD_LIGHT
	_intro_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_layer.add_child(_intro_progress)


func _build_fade_overlay() -> void:
	_fade_overlay = ColorRect.new()
	_fade_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_overlay.color = Color(0.02, 0.03, 0.03, 0.0)
	_fade_overlay.visible = false
	_fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_fade_overlay.z_index = 200
	add_child(_fade_overlay)


func _play_intro_and_start_game() -> void:
	_modal_layer.visible = false
	SaveManager.skip_prologue_first_page = false
	_intro_done = false
	_intro_active = true
	_intro_token += 1
	var token := _intro_token
	_intro_layer.visible = true
	_intro_layer.modulate.a = 1.0
	_intro_title_group.modulate.a = 0.0
	_intro_title_group.scale = Vector2(1.07, 1.07)
	_intro_tagline.modulate.a = 0.0
	_intro_caption.modulate.a = 0.0
	_intro_seal.modulate.a = 0.0
	_intro_seal.scale = Vector2(1.65, 1.65)
	_intro_seal.rotation = deg_to_rad(-9.0)
	for rect in _intro_rects:
		rect.modulate.a = 1.0
		var mat := rect.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("reveal", 0.0)
	_intro_fx.weave = 1.0
	_intro_fx.motes_alpha = 0.0
	_intro_fx.seal_burst = 0.0
	_intro_fx.seal_center = get_viewport_rect().size * 0.5 + Vector2(0, 138)
	_ink_trail.set_enabled(true)
	_ink_trail.set_dark_background(true)
	_set_brush_cursor(true)
	_intro_progress.offset_right = 0.0
	if _intro_progress_tween != null and _intro_progress_tween.is_valid():
		_intro_progress_tween.kill()
	_intro_progress_tween = create_tween()
	_intro_progress_tween.tween_property(_intro_progress, "offset_right", 1600.0, 10.4)
	_play_sfx("open")
	_run_intro(token)


func _run_intro(token: int) -> void:
	var tw0 := create_tween().set_parallel(true)
	tw0.tween_property(_intro_title_group, "modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw0.tween_property(_intro_title_group, "scale", Vector2.ONE, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw0.tween_property(_intro_tagline, "modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw0.tween_property(_intro_fx, "motes_alpha", 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw0.tween_property(_intro_fx, "weave", 0.0, 1.2).set_delay(0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(2.0).timeout
	if token != _intro_token or not _intro_active:
		return
	_intro_caption.text = "永乐 · 礼乐初定"
	_intro_caption.modulate.a = 0.0
	var mat0 := _intro_rects[0].material as ShaderMaterial
	var tw1 := create_tween().set_parallel(true)
	tw1.tween_property(_intro_title_group, "modulate:a", 0.0, 0.6)
	tw1.tween_property(_intro_tagline, "modulate:a", 0.0, 0.6)
	tw1.tween_property(mat0, "shader_parameter/reveal", 1.0, 1.6).from(0.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw1.tween_property(_intro_caption, "modulate:a", 1.0, 0.7)
	var ink_switch := create_tween()
	ink_switch.tween_interval(0.9)
	ink_switch.tween_callback(func() -> void:
		if token == _intro_token and _intro_active:
			_ink_trail.set_dark_background(false)
			_set_brush_cursor(false)
	)
	await get_tree().create_timer(2.4).timeout
	if token != _intro_token or not _intro_active:
		return
	_intro_caption.text = "弘治 · 务本崇俭"
	_intro_caption.modulate.a = 0.0
	var mat1 := _intro_rects[1].material as ShaderMaterial
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(_intro_rects[0], "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw2.tween_property(mat1, "shader_parameter/reveal", 1.0, 1.5).from(0.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw2.tween_property(_intro_caption, "modulate:a", 1.0, 0.7)
	await get_tree().create_timer(2.3).timeout
	if token != _intro_token or not _intro_active:
		return
	_intro_caption.text = "万历 · 礼奢宁俭"
	_intro_caption.modulate.a = 0.0
	var mat2 := _intro_rects[2].material as ShaderMaterial
	var tw3 := create_tween().set_parallel(true)
	tw3.tween_property(_intro_rects[1], "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw3.tween_property(mat2, "shader_parameter/reveal", 1.0, 1.5).from(0.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw3.tween_property(_intro_caption, "modulate:a", 1.0, 0.7)
	await get_tree().create_timer(2.1).timeout
	if token != _intro_token or not _intro_active:
		return
	_intro_caption.text = "岁办织造 · 衣冠载礼"
	_intro_caption.modulate.a = 0.0
	_intro_title_group.modulate.a = 0.0
	_intro_title_group.scale = Vector2(0.94, 0.94)
	var tw4 := create_tween().set_parallel(true)
	tw4.tween_property(_intro_title_group, "modulate:a", 0.94, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw4.tween_property(_intro_title_group, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw4.tween_property(_intro_caption, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw4.tween_property(_intro_seal, "modulate:a", 1.0, 0.2).set_delay(0.15)
	tw4.tween_property(_intro_seal, "scale", Vector2.ONE, 0.42).from(Vector2(1.65, 1.65)).set_delay(0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw4.tween_property(_intro_seal, "rotation", deg_to_rad(-4.0), 0.42).from(deg_to_rad(-9.0)).set_delay(0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw4.tween_property(_intro_fx, "seal_burst", 1.0, 1.0).from(0.0).set_delay(0.15)
	tw4.tween_callback(func() -> void: _play_sfx("decree", 0.92)).set_delay(0.15)
	await get_tree().create_timer(1.6).timeout
	if token != _intro_token or not _intro_active:
		return
	_finish_title_intro()


func _finish_title_intro() -> void:
	if _intro_done:
		return
	_intro_done = true
	_intro_active = false
	_intro_token += 1
	if _intro_progress_tween != null and _intro_progress_tween.is_valid():
		_intro_progress_tween.kill()
	if _ink_trail != null:
		_ink_trail.set_enabled(false)
	if _intro_fx != null:
		_intro_fx.seal_burst = 0.0
	_intro_layer.visible = false
	_start_story()


func _skip_all_intro() -> void:
	if _intro_done:
		return
	_intro_done = true
	_intro_active = false
	_intro_token += 1
	if _intro_progress_tween != null and _intro_progress_tween.is_valid():
		_intro_progress_tween.kill()
	if _ink_trail != null:
		_ink_trail.set_enabled(false)
	if _intro_fx != null:
		_intro_fx.seal_burst = 0.0
	_intro_layer.visible = false
	SaveManager.set_pending_load({}, false)
	SaveManager.skip_prologue_first_page = true
	_go_to_scene(SaveManager.scene_for_grid(_new_grid), false)


func _start_story() -> void:
	if _story_active:
		return
	_story_active = true
	_set_brush_cursor(false)
	if _music_player != null and _music_player.playing:
		create_tween().tween_property(_music_player, "volume_db", -19.5, 0.7)
	_story = load("res://scripts/ui/StoryIntro.gd").new()
	add_child(_story)
	_story.finished.connect(_on_story_finished)
	_story.start()


func _on_story_finished() -> void:
	if not _story_active:
		return
	_story_active = false
	if _story != null:
		_story.queue_free()
		_story = null
	if _music_player != null and _music_player.playing:
		create_tween().tween_property(_music_player, "volume_db", -28.0, 0.35)
	SaveManager.set_pending_load({}, false)
	SaveManager.skip_prologue_first_page = true
	_go_to_scene(SaveManager.scene_for_grid(_new_grid), false)


func _load_payload(payload: Dictionary, demo: bool) -> void:
	if payload.is_empty():
		return
	_modal_layer.visible = false
	SaveManager.skip_prologue_first_page = false
	SaveManager.set_pending_load(payload, demo)
	_go_to_scene(SaveManager.scene_for_grid(int(payload.get("state", {}).get("grid_size", 9))), false)


func _go_to_scene(path: String, quit: bool) -> void:
	if quit:
		Input.set_custom_mouse_cursor(null, Input.CURSOR_ARROW)
		Input.set_custom_mouse_cursor(null, Input.CURSOR_POINTING_HAND)
	else:
		_set_brush_cursor(false)
	_fade_overlay.visible = true
	_fade_overlay.color = Color(0.02, 0.03, 0.03, 0.0)
	var tw := create_tween()
	tw.tween_property(_fade_overlay, "color:a", 1.0, 0.35)
	tw.tween_callback(func() -> void:
		if quit or path.is_empty():
			get_tree().quit()
		else:
			get_tree().change_scene_to_file(path)
	)


func _unhandled_input(event: InputEvent) -> void:
	if _intro_active:
		if event is InputEventKey and event.pressed and not event.echo:
			_skip_all_intro()
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.pressed:
			_skip_all_intro()
			get_viewport().set_input_as_handled()
		return
	if _modal_layer.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_close_modal()
			get_viewport().set_input_as_handled()
		return


# ==============================================================================
# 音频
# ==============================================================================

func _setup_audio() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	_music_player.volume_db = -9.0
	var stream_path := "res://assets/audio/Cloudrise.ogg"
	if ResourceLoader.exists(stream_path):
		var stream := load(stream_path) as AudioStreamOggVorbis
		if stream != null:
			stream.loop = true
			_music_player.stream = stream
	add_child(_music_player)
	if _music_player.stream != null:
		_music_player.play()
	for key in ["page", "confirm", "decree", "tap", "open", "close", "cloth"]:
		var path := "res://assets/audio/foley/%s.wav" % key
		if ResourceLoader.exists(path):
			var p := AudioStreamPlayer.new()
			p.bus = "SFX"
			p.stream = load(path) as AudioStream
			p.volume_db = -8.0
			add_child(p)
			_sfx_players[key] = p


func _play_sfx(key: String, pitch: float = 1.0) -> void:
	if not _sfx_players.has(key):
		return
	var p: AudioStreamPlayer = _sfx_players[key]
	if p.stream == null:
		return
	p.pitch_scale = clampf(pitch, 0.6, 1.6)
	p.play()


func _toggle_title_mute() -> void:
	_title_muted = not _title_muted
	if _music_player != null:
		_music_player.stream_paused = _title_muted
	_play_sfx("tap")
