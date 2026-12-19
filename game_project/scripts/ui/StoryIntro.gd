extends Control

## 入场背景故事：五幕国风卡通动画分镜 + 四角色中文配音 + 舒缓节奏演出，
## 接在“开卷”之后、进入游戏之前。

signal finished

const COL_INK := Color("2b2019")
const COL_INK_SOFT := Color("59483b")
const COL_PAPER := Color("faf2e1")
const COL_PAPER_DEEP := Color("efe2c6")
const COL_CINNABAR := Color("a83b2d")
const COL_GOLD := Color("c89d54")
const COL_GOLD_BRIGHT := Color("e7c278")
const COL_TEAL := Color("24574e")
const COL_BORDER := Color("8d6e46")

const SCENE_ASSETS := [
	"res://assets/story/scene1_jiangnan.png",
	"res://assets/story/scene2_empty_bureau.png",
	"res://assets/story/scene3_steward_decree.png",
	"res://assets/story/scene4_three_artisans.png",
	"res://assets/story/scene5_to_office.png",
]

const PORTRAIT_ASSETS := {
	"official": "res://assets/story/portrait_official.png",
	"steward": "res://assets/story/portrait_steward.png",
	"artisan": "res://assets/story/portrait_artisan.png",
}

const SPEAKER_META := {
	"narrator": {
		"name": "松汀纪事",
		"tag_bg": Color("9f3729"),
		"tag_fg": Color("faf2e1"),
		"seal_text": "松\n汀",
		"accent": Color("b84a3c"),
	},
	"official": {
		"name": "松汀织造官（你）",
		"tag_bg": Color("24574e"),
		"tag_fg": Color("faf2e1"),
		"accent": Color("2d6d62"),
	},
	"steward": {
		"name": "老掌柜",
		"tag_bg": Color("6b4b32"),
		"tag_fg": Color("faf2e1"),
		"accent": Color("8f6440"),
	},
	"artisan": {
		"name": "绣娘",
		"tag_bg": Color("b37a32"),
		"tag_fg": Color("fff9ec"),
		"accent": Color("c98b3a"),
	},
}

# 五幕八句完整叙事脚本：每句对应真实中文配音、镜头运镜与舒适停顿
const SCRIPT_BEATS := [
	{
		"scene": 0,
		"chapter": "第一幕 · 丝船北上",
		"speaker": "narrator",
		"text": "永乐七年，江南松汀。朝廷营建北京，满载贡帛的丝船一艘艘往北去。",
		"voice": "res://assets/story/voice/v01_narrator_jiangnan.mp3",
		"fallback_sec": 7.6,
		"pre_pause": 0.45,
		"post_pause": 0.85,
		"cam_from_scale": 1.09,
		"cam_to_scale": 1.02,
		"cam_from_offset": Vector2(46, -24),
		"cam_to_offset": Vector2(-28, 18),
	},
	{
		"scene": 1,
		"chapter": "第二幕 · 空局寂然",
		"speaker": "narrator",
		"text": "你奉命重开织造局，进门却听不见一声机杼。",
		"voice": "res://assets/story/voice/v02_narrator_bureau.mp3",
		"fallback_sec": 4.7,
		"pre_pause": 0.45,
		"post_pause": 0.55,
		"cam_from_scale": 1.01,
		"cam_to_scale": 1.06,
		"cam_from_offset": Vector2(-14, 0),
		"cam_to_offset": Vector2(20, 8),
	},
	{
		"scene": 1,
		"chapter": "第二幕 · 空局寂然",
		"speaker": "official",
		"text": "「这织造局……怎会如此冷清？」",
		"voice": "res://assets/story/voice/v03_official_quiet.mp3",
		"fallback_sec": 3.6,
		"pre_pause": 0.15,
		"post_pause": 0.80,
		"cam_from_scale": 1.06,
		"cam_to_scale": 1.10,
		"cam_from_offset": Vector2(20, 8),
		"cam_to_offset": Vector2(44, 12),
	},
	{
		"scene": 2,
		"chapter": "第三幕 · 礼部急文",
		"speaker": "steward",
		"text": "「大人您可算来了！礼部刚下公文，三日后便要验看贡缎样品！」",
		"voice": "res://assets/story/voice/v04_steward_decree.mp3",
		"fallback_sec": 7.1,
		"pre_pause": 0.45,
		"post_pause": 0.85,
		"cam_from_scale": 1.01,
		"cam_to_scale": 1.07,
		"cam_from_offset": Vector2(-12, 6),
		"cam_to_offset": Vector2(-22, -6),
	},
	{
		"scene": 3,
		"chapter": "第四幕 · 仅余三匠",
		"speaker": "steward",
		"text": "「可如今工匠流散，局里只剩眼前这三名匠人了。」",
		"voice": "res://assets/story/voice/v05_steward_three.mp3",
		"fallback_sec": 5.5,
		"pre_pause": 0.40,
		"post_pause": 0.55,
		"cam_from_scale": 1.07,
		"cam_to_scale": 1.06,
		"cam_from_offset": Vector2(36, 4),
		"cam_to_offset": Vector2(-8, 4),
	},
	{
		"scene": 3,
		"chapter": "第四幕 · 同心立誓",
		"speaker": "artisan",
		"text": "「大人放心，只要丝料备齐、机杼重开，我们定能按期赶织出来！」",
		"voice": "res://assets/story/voice/v06_artisan_vow.mp3",
		"fallback_sec": 6.0,
		"pre_pause": 0.15,
		"post_pause": 0.85,
		"cam_from_scale": 1.06,
		"cam_to_scale": 1.08,
		"cam_from_offset": Vector2(-8, 4),
		"cam_to_offset": Vector2(-42, 8),
	},
	{
		"scene": 4,
		"chapter": "第五幕 · 移步织造署",
		"speaker": "official",
		"text": "「好。既有诸位同心，便从眼下起手。」",
		"voice": "res://assets/story/voice/v07_official_resolve.mp3",
		"fallback_sec": 4.8,
		"pre_pause": 0.45,
		"post_pause": 0.50,
		"cam_from_scale": 1.08,
		"cam_to_scale": 1.04,
		"cam_from_offset": Vector2(22, 8),
		"cam_to_offset": Vector2(4, 4),
	},
	{
		"scene": 4,
		"chapter": "第五幕 · 启程重振",
		"speaker": "steward",
		"text": "「大人，请随老朽去织造署看看。」",
		"voice": "res://assets/story/voice/v08_steward_lead.mp3",
		"fallback_sec": 4.0,
		"pre_pause": 0.15,
		"post_pause": 1.05,
		"cam_from_scale": 1.04,
		"cam_to_scale": 1.00,
		"cam_from_offset": Vector2(4, 4),
		"cam_to_offset": Vector2.ZERO,
	},
]


class AmbientMotes extends Control:
	var _motes: Array[Dictionary] = []
	var _time := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var rng := RandomNumberGenerator.new()
		rng.seed = 140907
		for i in 26:
			_motes.append({
				"x": rng.randf_range(0.0, 1.0),
				"y": rng.randf_range(0.0, 0.85),
				"r": rng.randf_range(1.6, 3.8),
				"vx": rng.randf_range(0.004, 0.012),
				"vy": rng.randf_range(-0.006, -0.0015),
				"phase": rng.randf_range(0.0, TAU),
				"alpha": rng.randf_range(0.14, 0.36),
			})

	func _process(delta: float) -> void:
		if not visible:
			return
		_time += delta
		for m in _motes:
			m["x"] = fposmod(float(m["x"]) + float(m["vx"]) * delta, 1.0)
			m["y"] = fposmod(float(m["y"]) + float(m["vy"]) * delta, 0.88)
		queue_redraw()

	func _draw() -> void:
		var sz := size
		if sz.x <= 1.0 or sz.y <= 1.0:
			return
		for m in _motes:
			var px := float(m["x"]) * sz.x
			var py := float(m["y"]) * sz.y + sin(_time * 1.1 + float(m["phase"])) * 6.0
			var pulse := 0.65 + 0.35 * sin(_time * 1.7 + float(m["phase"]))
			var col := Color(1.0, 0.94, 0.78, float(m["alpha"]) * pulse)
			draw_circle(Vector2(px, py), float(m["r"]), col)


var _font: Font
var _title_font: FontVariation
var _active := false
var _done := false
var _token := 0
var _beat_index := -1
var _current_scene_idx := -1
var _advance_requested := false
var _last_wait_skipped := false
var _last_advance_msec := 0

var _stage_clip: Control
var _scene_holders: Array[Control] = []
var _scene_textures: Array[TextureRect] = []
var _scene1_tags: Array[Control] = []
var _cam_tween: Tween
var _motes: AmbientMotes
var _ink_trail: Control

# 顶部与进度
var _chapter_panel: PanelContainer
var _chapter_label: Label
var _skip_btn: Button
var _progress_fill: ColorRect
var _progress_tween: Tween

# 底部国风对话卷轴
var _dialog_box: PanelContainer
var _avatar_frame: PanelContainer
var _avatar_tex: TextureRect
var _seal_badge: PanelContainer
var _seal_label: Label
var _speaker_pill: PanelContainer
var _speaker_label: Label
var _wave_bars: Array[ColorRect] = []
var _hint_label: Label
var _dialog_label: Label
var _text_tween: Tween

# 语音播放器与声波驱动
var _voice_player: AudioStreamPlayer
var _voice_streams := {}
var _portrait_textures := {}
var _speaking := false
var _wave_time := 0.0
var _total_est_duration := 48.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 150
	visible = false
	_font = load("res://assets/fonts/MingKai.tres") as Font
	_title_font = FontVariation.new()
	_title_font.base_font = _font
	_title_font.variation_embolden = 0.85
	_preload_assets()
	_build()


func _preload_assets() -> void:
	for k in PORTRAIT_ASSETS.keys():
		var path := String(PORTRAIT_ASSETS[k])
		if ResourceLoader.exists(path):
			_portrait_textures[k] = load(path) as Texture2D
	var total := 0.0
	for beat in SCRIPT_BEATS:
		var vpath := String(beat.get("voice", ""))
		var dur := float(beat.get("fallback_sec", 4.5))
		if not vpath.is_empty() and ResourceLoader.exists(vpath):
			var stream := load(vpath) as AudioStream
			if stream != null:
				_voice_streams[vpath] = stream
				var slen := stream.get_length()
				if slen > 0.3:
					dur = slen
		total += float(beat.get("pre_pause", 0.3)) + dur + float(beat.get("post_pause", 0.6))
	_total_est_duration = maxf(total, 12.0)


func _style(bg: Color, border: Color, bw: int = 2, radius: int = 12, pad_h: int = 18, pad_v: int = 10, shadow: bool = true) -> StyleBoxFlat:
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
		s.shadow_color = Color(0.08, 0.05, 0.03, 0.32)
		s.shadow_size = 14
		s.shadow_offset = Vector2(0, 6)
	return s


func _label(text: String, size: int, color: Color = COL_INK, use_title := false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", _title_font if use_title else _font)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _make_button(caption: String, font_size: int = 17) -> Button:
	var b := Button.new()
	b.text = caption
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", COL_INK)
	b.add_theme_color_override("font_hover_color", COL_CINNABAR)
	b.add_theme_color_override("font_pressed_color", COL_PAPER)
	b.add_theme_stylebox_override("normal", _style(Color(0.98, 0.95, 0.88, 0.92), COL_BORDER, 2, 10, 16, 8))
	b.add_theme_stylebox_override("hover", _style(Color(1.0, 0.98, 0.93, 0.98), COL_CINNABAR, 2, 10, 16, 8))
	b.add_theme_stylebox_override("pressed", _style(COL_CINNABAR, COL_INK, 2, 10, 16, 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


func _make_map_tag(text: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.98, 0.95, 0.88, 0.90), COL_BORDER, 2, 8, 14, 6))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	var dot := ColorRect.new()
	dot.custom_minimum_size = Vector2(9, 9)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.color = COL_CINNABAR
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dot)
	row.add_child(_label(text, 20, COL_INK, true))
	return panel


func _build() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("1e1813")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_stage_clip = Control.new()
	_stage_clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_clip.clip_contents = true
	_stage_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage_clip)

	for i in SCENE_ASSETS.size():
		var holder := Control.new()
		holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.visible = false
		holder.modulate.a = 0.0
		_stage_clip.add_child(holder)

		var tex := TextureRect.new()
		tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.pivot_offset = Vector2(800, 450)
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(SCENE_ASSETS[i]):
			tex.texture = load(SCENE_ASSETS[i]) as Texture2D
		holder.add_child(tex)

		# 第 1 幕：附着在画卷上的雅致地名签
		if i == 0:
			var tag_jn := _make_map_tag("江南 · 松汀")
			tag_jn.position = Vector2(92, 166)
			tex.add_child(tag_jn)
			var tag_bj := _make_map_tag("北京 · 营建中")
			tag_bj.position = Vector2(900, 96)
			tex.add_child(tag_bj)
			_scene1_tags = [tag_jn, tag_bj]

		# 第 5 幕：在门楣深青木匾处贴合金色楷书「织造署」
		if i == 4:
			var plaque := _label("织 造 署", 25, Color("f3d893"), true)
			plaque.position = Vector2(990, 240)
			plaque.size = Vector2(174, 46)
			plaque.pivot_offset = Vector2(87, 23)
			plaque.rotation_degrees = -5.6
			plaque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			plaque.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			plaque.add_theme_color_override("font_outline_color", Color(0.11, 0.14, 0.17, 0.85))
			plaque.add_theme_constant_override("outline_size", 4)
			tex.add_child(plaque)

		_scene_holders.append(holder)
		_scene_textures.append(tex)

	# 轻柔暖色尘光粒子层，增强国风动画氛围
	_motes = AmbientMotes.new()
	add_child(_motes)

	# 上下极淡的暗角托底，确保字幕和顶栏清晰读屏
	_build_vignette()

	# 笔锋墨痕（与全游戏一致）
	_ink_trail = load("res://scripts/ui/InkTrail.gd").new()
	add_child(_ink_trail)

	_build_top_bar()
	_build_dialog_box()
	_build_progress_bar()

	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "SFX"
	_voice_player.volume_db = 1.5
	add_child(_voice_player)


func _build_vignette() -> void:
	# 顶部淡暗角
	var top_grad := Gradient.new()
	top_grad.set_color(0, Color(0.08, 0.06, 0.04, 0.36))
	top_grad.set_color(1, Color(0.08, 0.06, 0.04, 0.0))
	var top_tex := GradientTexture2D.new()
	top_tex.gradient = top_grad
	top_tex.width = 8
	top_tex.height = 128
	top_tex.fill_from = Vector2(0.5, 0.0)
	top_tex.fill_to = Vector2(0.5, 1.0)
	var top_rect := TextureRect.new()
	top_rect.anchor_left = 0.0
	top_rect.anchor_right = 1.0
	top_rect.anchor_top = 0.0
	top_rect.anchor_bottom = 0.0
	top_rect.offset_bottom = 120.0
	top_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_rect.texture = top_tex
	top_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_rect)

	# 底部柔暗角，衬托宣纸对话栏
	var bot_grad := Gradient.new()
	bot_grad.set_color(0, Color(0.08, 0.06, 0.04, 0.0))
	bot_grad.set_color(1, Color(0.07, 0.05, 0.03, 0.52))
	var bot_tex := GradientTexture2D.new()
	bot_tex.gradient = bot_grad
	bot_tex.width = 8
	bot_tex.height = 160
	bot_tex.fill_from = Vector2(0.5, 0.0)
	bot_tex.fill_to = Vector2(0.5, 1.0)
	var bot_rect := TextureRect.new()
	bot_rect.anchor_left = 0.0
	bot_rect.anchor_right = 1.0
	bot_rect.anchor_top = 1.0
	bot_rect.anchor_bottom = 1.0
	bot_rect.offset_top = -230.0
	bot_rect.offset_bottom = 0.0
	bot_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bot_rect.texture = bot_tex
	bot_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bot_rect)


func _build_top_bar() -> void:
	_chapter_panel = PanelContainer.new()
	_chapter_panel.position = Vector2(36, 26)
	_chapter_panel.add_theme_stylebox_override("panel", _style(Color(0.98, 0.95, 0.88, 0.92), COL_BORDER, 2, 10, 16, 7))
	_chapter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chapter_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_chapter_panel.add_child(row)

	var seal := PanelContainer.new()
	seal.custom_minimum_size = Vector2(28, 28)
	seal.add_theme_stylebox_override("panel", _style(COL_CINNABAR, Color("7e2a1f"), 1, 5, 2, 1, false))
	var s_lbl := _label("序", 16, COL_PAPER, true)
	s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(s_lbl)
	row.add_child(seal)

	_chapter_label = _label("第一幕 · 丝船北上", 20, COL_INK, true)
	row.add_child(_chapter_label)

	_skip_btn = _make_button("跳过故事 · 空格", 17)
	_skip_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip_btn.offset_left = -224
	_skip_btn.offset_right = -36
	_skip_btn.offset_top = 26
	_skip_btn.offset_bottom = 68
	_skip_btn.pressed.connect(_finish_story)
	add_child(_skip_btn)


func _build_dialog_box() -> void:
	_dialog_box = PanelContainer.new()
	_dialog_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dialog_box.offset_left = -610
	_dialog_box.offset_right = 610
	_dialog_box.offset_top = -184
	_dialog_box.offset_bottom = -28
	_dialog_box.add_theme_stylebox_override("panel", _style(Color(0.98, 0.95, 0.88, 0.95), COL_BORDER, 3, 18, 22, 16))
	_dialog_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dialog_box)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 22)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_box.add_child(hbox)

	# 左侧说话人立绘 / 旁白朱印容器
	var left_slot := Control.new()
	left_slot.custom_minimum_size = Vector2(116, 116)
	left_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(left_slot)

	_avatar_frame = PanelContainer.new()
	_avatar_frame.position = Vector2.ZERO
	_avatar_frame.size = Vector2(116, 116)
	_avatar_frame.pivot_offset = Vector2(58, 58)
	_avatar_frame.clip_children = CanvasItem.CLIP_CHILDREN_DISABLED
	_avatar_frame.add_theme_stylebox_override("panel", _style(COL_PAPER_DEEP, COL_GOLD, 3, 14, 4, 4, false))
	_avatar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_slot.add_child(_avatar_frame)

	_avatar_tex = TextureRect.new()
	_avatar_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_avatar_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_avatar_tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_avatar_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_avatar_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_avatar_frame.add_child(_avatar_tex)

	_seal_badge = PanelContainer.new()
	_seal_badge.position = Vector2(14, 14)
	_seal_badge.size = Vector2(88, 88)
	_seal_badge.add_theme_stylebox_override("panel", _style(COL_CINNABAR, Color("842b1f"), 3, 12, 4, 4, false))
	_seal_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_slot.add_child(_seal_badge)

	_seal_label = _label("松\n汀", 28, COL_PAPER, true)
	_seal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_seal_label.add_theme_constant_override("line_spacing", -4)
	_seal_badge.add_child(_seal_label)

	# 右侧名牌 + 声波 + 正文字幕
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(header)

	_speaker_pill = PanelContainer.new()
	_speaker_pill.add_theme_stylebox_override("panel", _style(COL_CINNABAR, Color(0, 0, 0, 0), 0, 8, 12, 4, false))
	_speaker_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_speaker_pill)

	_speaker_label = _label("松汀纪事", 18, COL_PAPER, true)
	_speaker_pill.add_child(_speaker_label)

	# 声波律动指示器
	var wave_box := HBoxContainer.new()
	wave_box.add_theme_constant_override("separation", 4)
	wave_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wave_box.custom_minimum_size = Vector2(26, 20)
	wave_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(wave_box)
	_wave_bars.clear()
	for i in 4:
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(4, 6)
		bar.size_flags_vertical = Control.SIZE_SHRINK_END
		bar.color = COL_CINNABAR
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wave_box.add_child(bar)
		_wave_bars.append(bar)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(spacer)

	_hint_label = _label("左键下一句 · 空格跳过", 15, COL_INK_SOFT)
	_hint_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_hint_label)

	_dialog_label = _label("", 27, COL_INK)
	_dialog_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dialog_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialog_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dialog_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_label.add_theme_constant_override("line_spacing", 5)
	vbox.add_child(_dialog_label)


func _build_progress_bar() -> void:
	var track := ColorRect.new()
	track.anchor_left = 0.0
	track.anchor_right = 1.0
	track.anchor_top = 1.0
	track.anchor_bottom = 1.0
	track.offset_top = -5.0
	track.offset_bottom = 0.0
	track.color = Color(0.15, 0.11, 0.08, 0.45)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(track)

	_progress_fill = ColorRect.new()
	_progress_fill.anchor_left = 0.0
	_progress_fill.anchor_right = 0.0
	_progress_fill.anchor_top = 1.0
	_progress_fill.anchor_bottom = 1.0
	_progress_fill.offset_left = 0.0
	_progress_fill.offset_right = 0.0
	_progress_fill.offset_top = -5.0
	_progress_fill.offset_bottom = 0.0
	_progress_fill.color = COL_GOLD_BRIGHT
	_progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_progress_fill)


func _process(delta: float) -> void:
	if not _active:
		return
	_wave_time += delta
	for i in _wave_bars.size():
		var bar := _wave_bars[i]
		if _speaking:
			var h := 6.0 + 12.0 * absf(sin(_wave_time * (6.2 + float(i) * 1.4) + float(i) * 0.9))
			bar.custom_minimum_size.y = h
			bar.modulate.a = 0.95
		else:
			bar.custom_minimum_size.y = lerpf(bar.custom_minimum_size.y, 4.0, minf(delta * 10.0, 1.0))
			bar.modulate.a = 0.35
	if _avatar_frame.visible:
		var breath := 1.0 + (0.018 * sin(_wave_time * 4.5) if _speaking else 0.0)
		_avatar_frame.scale = Vector2(breath, breath)


func start() -> void:
	if _active or _done:
		return
	_active = true
	_done = false
	_token += 1
	_beat_index = -1
	_current_scene_idx = -1
	_advance_requested = false
	var token := _token
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	for holder in _scene_holders:
		holder.visible = false
		holder.modulate.a = 0.0
	_dialog_box.modulate.a = 0.0
	_chapter_panel.modulate.a = 0.0
	_ink_trail.set_dark_background(false)
	_ink_trail.set_enabled(true)
	_progress_fill.anchor_right = 0.0

	_play_sfx("page", 0.92)
	_run_story(token)


func _play_sfx(key: String, pitch: float = 1.0) -> void:
	if get_parent() != null and get_parent().has_method("_play_sfx"):
		get_parent().call("_play_sfx", key, pitch)


func _transition_scene(idx: int) -> void:
	if idx < 0 or idx >= _scene_holders.size():
		return
	var prev_idx := _current_scene_idx
	_current_scene_idx = idx
	var next_holder := _scene_holders[idx]
	next_holder.visible = true
	next_holder.modulate.a = 0.0
	# 把新幕提到最上层做柔和交叉叠化
	_stage_clip.move_child(next_holder, _stage_clip.get_child_count() - 1)
	var tw := create_tween()
	tw.tween_property(next_holder, "modulate:a", 1.0, 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if prev_idx >= 0 and prev_idx != idx:
		var prev_holder := _scene_holders[prev_idx]
		tw.tween_callback(func() -> void:
			if _current_scene_idx != prev_idx:
				prev_holder.visible = false
		)
	if idx == 0:
		for j in _scene1_tags.size():
			var t := _scene1_tags[j]
			t.modulate.a = 0.0
			create_tween().tween_property(t, "modulate:a", 1.0, 0.5).set_delay(0.45 + float(j) * 0.35)


func _animate_camera(scene_idx: int, from_scale: float, to_scale: float, from_off: Vector2, to_off: Vector2, dur: float) -> void:
	if scene_idx < 0 or scene_idx >= _scene_textures.size():
		return
	var tex := _scene_textures[scene_idx]
	var vp := get_viewport_rect().size
	if vp.x > 10.0 and vp.y > 10.0:
		tex.pivot_offset = vp * 0.5
	tex.scale = Vector2(from_scale, from_scale)
	tex.position = from_off
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	_cam_tween = create_tween().set_parallel(true)
	_cam_tween.tween_property(tex, "scale", Vector2(to_scale, to_scale), dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_property(tex, "position", to_off, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _apply_speaker_ui(speaker_id: String, chapter_text: String, line_text: String, type_dur: float) -> void:
	var meta: Dictionary = SPEAKER_META.get(speaker_id, SPEAKER_META["narrator"])
	_chapter_label.text = chapter_text
	if _chapter_panel.modulate.a < 0.99:
		create_tween().tween_property(_chapter_panel, "modulate:a", 1.0, 0.35)

	var tag_bg: Color = meta.get("tag_bg", COL_CINNABAR)
	var tag_fg: Color = meta.get("tag_fg", COL_PAPER)
	var accent: Color = meta.get("accent", COL_CINNABAR)
	_speaker_pill.add_theme_stylebox_override("panel", _style(tag_bg, Color(0, 0, 0, 0), 0, 8, 12, 4, false))
	_speaker_label.text = String(meta.get("name", "松汀纪事"))
	_speaker_label.add_theme_color_override("font_color", tag_fg)
	for bar in _wave_bars:
		bar.color = accent

	if speaker_id == "narrator" or not _portrait_textures.has(speaker_id):
		_avatar_frame.visible = false
		_seal_badge.visible = true
		_seal_label.text = String(meta.get("seal_text", "松\n汀"))
	else:
		_seal_badge.visible = false
		_avatar_frame.visible = true
		_avatar_tex.texture = _portrait_textures[speaker_id]
		_avatar_frame.add_theme_stylebox_override("panel", _style(COL_PAPER_DEEP, accent, 3, 14, 4, 4, false))

	if _dialog_box.modulate.a < 0.95:
		create_tween().tween_property(_dialog_box, "modulate:a", 1.0, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	_dialog_label.text = line_text
	_dialog_label.visible_ratio = 0.0
	if _text_tween != null and _text_tween.is_valid():
		_text_tween.kill()
	_text_tween = create_tween()
	_text_tween.tween_property(_dialog_label, "visible_ratio", 1.0, maxf(type_dur, 0.6)).set_trans(Tween.TRANS_LINEAR)


func _wait_or_advance(token: int, seconds: float) -> bool:
	_last_wait_skipped = false
	var remaining := seconds
	while remaining > 0.0:
		if token != _token or not _active:
			return false
		if _advance_requested:
			_advance_requested = false
			_last_wait_skipped = true
			return true
		var step := minf(remaining, 0.05)
		await get_tree().create_timer(step).timeout
		remaining -= step
	return token == _token and _active


func _run_story(token: int) -> void:
	var count := SCRIPT_BEATS.size()
	for i in count:
		if token != _token or not _active:
			return
		_beat_index = i
		_advance_requested = false
		var beat: Dictionary = SCRIPT_BEATS[i]
		var scene_idx := int(beat["scene"])
		var speaker_id := String(beat["speaker"])
		var chapter := String(beat["chapter"])
		var text := String(beat["text"])
		var vpath := String(beat["voice"])
		var pre_pause := float(beat["pre_pause"])
		var post_pause := float(beat["post_pause"])

		var stream: AudioStream = _voice_streams.get(vpath, null)
		var voice_dur := float(beat["fallback_sec"])
		if stream != null and stream.get_length() > 0.3:
			voice_dur = stream.get_length()
		var beat_total := pre_pause + voice_dur + post_pause

		# 更新底部进度条平滑推向本句结束位置
		if _progress_tween != null and _progress_tween.is_valid():
			_progress_tween.kill()
		var target_ratio := float(i + 1) / float(count)
		_progress_tween = create_tween()
		_progress_tween.tween_property(_progress_fill, "anchor_right", target_ratio, beat_total).set_trans(Tween.TRANS_LINEAR)

		var scene_changed := (scene_idx != _current_scene_idx)
		if scene_changed:
			_transition_scene(scene_idx)
			if i > 0:
				_play_sfx("page", 0.96 + float(scene_idx) * 0.02)

		_animate_camera(
			scene_idx,
			float(beat["cam_from_scale"]),
			float(beat["cam_to_scale"]),
			beat["cam_from_offset"],
			beat["cam_to_offset"],
			beat_total + 0.4
		)

		if pre_pause > 0.0:
			if not await _wait_or_advance(token, pre_pause):
				return

		# 显示字幕与角色头像，并播放对应角色配音
		_apply_speaker_ui(speaker_id, chapter, text, voice_dur * 0.88)
		_speaking = true
		if stream != null:
			_voice_player.stop()
			_voice_player.stream = stream
			_voice_player.play()

		var ok := await _wait_or_advance(token, voice_dur)
		_speaking = false
		if not ok:
			return
		# 若用户主动提前点击推进，停止当前语音并直接进入下一句
		if _last_wait_skipped:
			if _voice_player.playing:
				_voice_player.stop()
			_dialog_label.visible_ratio = 1.0
			continue

		_dialog_label.visible_ratio = 1.0
		if post_pause > 0.0:
			if not await _wait_or_advance(token, post_pause):
				return

	if token != _token or not _active:
		return
	_finish_story()


func _finish_story() -> void:
	if _done:
		return
	_done = true
	_active = false
	_speaking = false
	_token += 1
	if _voice_player != null and _voice_player.playing:
		_voice_player.stop()
	if _progress_tween != null and _progress_tween.is_valid():
		_progress_tween.kill()
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	if _text_tween != null and _text_tween.is_valid():
		_text_tween.kill()
	if _ink_trail != null:
		_ink_trail.set_enabled(false)
	visible = false
	finished.emit()


func _request_advance() -> void:
	if not _active:
		return
	var now := Time.get_ticks_msec()
	if now - _last_advance_msec < 180:
		return
	_last_advance_msec = now
	_advance_requested = true


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if _skip_btn != null and _skip_btn.is_visible_in_tree():
				var mouse_pos := get_global_mouse_position()
				if _skip_btn.get_global_rect().has_point(mouse_pos) or _skip_btn.get_global_rect().has_point(mb.position):
					return
			_request_advance()
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_finish_story()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: Key = event.keycode
		if k == KEY_SPACE or k == KEY_ESCAPE:
			_finish_story()
		else:
			_request_advance()
		get_viewport().set_input_as_handled()
