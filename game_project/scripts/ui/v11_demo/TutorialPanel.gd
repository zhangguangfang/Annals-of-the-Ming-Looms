extends Control

## 居中显示的「老掌柜教习」：八课走完一遍「备料→成衣→盲样核验→入鉴→再挑战」。
## 支持跳过、上一步、下一步与键盘左右键 / Esc；结束后由 demo 恢复经营状态。

signal tutorial_finished(skipped: bool)

const TutorialArtScript := preload("res://scripts/ui/v11_demo/TutorialArt.gd")

const PAPER := Color("#f4ead6")
const PAPER_DEEP := Color("#e9d9b9")
const INK := Color("#2f2419")
const INK_SOFT := Color("#6b5740")
const CINNABAR := Color("#9e2a22")
const CINNABAR_DEEP := Color("#6f201a")
const GOLD := Color("#c8a35c")
const GOLD_DEEP := Color("#8a6937")
const GOLD_PALE := Color("#f1dca8")
const TEAL := Color("#234a42")
const TEAL_DEEP := Color("#17342f")
const IVORY := Color("#faf2df")

const STEPS := [
	{
		"chapter": "第一课 · 接印",
		"title": "初掌松汀织造局",
		"body": "永乐七年，你奉命接掌松汀织造局。库银一百八十两，匠人四名，河岸良田尚待开垦。\n别急着开织——先随老掌柜认清这门营生：备料、成衣、验布、入鉴，一步也省不得。",
		"points": [
			"织造之基：农圃出棉麻，织机成布，裁绣成衣",
			"经营之要：库银、匠人、考成、礼序，四维并举",
		],
		"note": "八课走完，便可自行接单经营；若已熟稔，随时可以跳过教学。",
		"art": "scroll",
	},
	{
		"chapter": "第二课 · 建坊备料",
		"title": "先备料，再开织",
		"body": "底部「建造与织造」栏选中作坊，再左键点空地落成；右键可拆，按 R 旋转。\n第一阶先建农圃与织机坊：农圃产棉麻，织机坊纺布；再建裁绣成衣坊，方能把布裁成衣。",
		"points": [
			"农圃 → 织机坊 → 裁绣成衣坊，三坊一线",
			"每座作坊都要占用匠人；席位不够时，先建匠户四合院",
		],
		"note": "水车与草木染坊在第二阶段开放，活水漂清还能提高产量与品质。",
		"art": "flow",
	},
	{
		"chapter": "第三课 · 试制道袍",
		"title": "开张第一单：试制道袍",
		"body": "先点右侧「练习单 · 试制道袍」，在设计台按订单选士人交领道袍、松花色与四方平定巾，再落印呈交。\n练习单不耗库存、不扣考成，是熟悉形制、配色与冠饰的最好机会。",
		"points": [
			"形制、主色、冠饰三项与订单相合，即可判卷通过",
			"样衣通过后自动收录入《大明衣冠图鉴》",
		],
		"note": "订单要求都写在设计台左侧，先看清再落印。",
		"art": "robe",
	},
	{
		"chapter": "第四课 · 朱批盲样",
		"title": "朱批岁造：看样盲搭",
		"body": "练习通过后，接受官府朱批敕令。设计台左上角会给出礼部官样图，但交付前不提示是否合礼。\n请照着官样自行搭配形制、袍色、补子与冠饰，再呈交礼部核验——眼力与细心，正是织造官的看家本事。",
		"points": [
			"左上角官样图：定形制、袍色、补子类别",
			"交付前零剧透，呈交后才由礼部逐项验布",
		],
		"note": "官样上的每一处细节都算数，别只看颜色。",
		"art": "blind",
	},
	{
		"chapter": "第五课 · 礼部验布",
		"title": "朱批回执：逐项验布",
		"body": "呈交之后，礼部以「朱批验单」逐项回复：衣冠形制、布料材质、染色袍色、补子制式与工料品质。\n吻合标 ✓，有差标 ✗。若被驳回，按朱批指出的问题返回调整再呈交，不损官样悬念。",
		"points": [
			"逐项打勾 / 打叉，一眼看清差距",
			"通过盖青印「准予交旨」，驳回盖朱印「核验驳回」",
		],
		"note": "看清每一项朱批，再改一处，往往一次便中。",
		"art": "receipt",
	},
	{
		"chapter": "第六课 · 衣冠图鉴",
		"title": "入鉴留名，对照再挑战",
		"body": "每制成一件新衣，都会自动收入《大明衣冠图鉴》，留下正面图、材质、织法、染色与制作年代。\n官造成衣还会显示官样布料对照、验单留档与最高成交纪录，并可「对照官样再挑战」，形成看样→织造→核验→入鉴→再挑战的闭环。",
		"points": [
			"官造成衣：官样对照 · 验单留档 · 高品纪录",
			"民单成衣可自定题名，与名匠堂一同经营衣冠声誉",
		],
		"note": "图鉴跨局留存，每次创新都会成为你的作品。",
		"art": "compendium",
	},
	{
		"chapter": "第七课 · 名匠与人物",
		"title": "城中烟火：名匠与居民",
		"body": "城内街市有官员、百姓、商贾、匠人来往。将鼠标停在人物身上，即可看到姓名、年龄与职业；点击人物还能为其改名。\n打开「名匠堂」，可培养名匠、授予匠首、结为师徒，让沈素娘、周守仁等老师傅为作坊带来实实在在的增益。",
		"points": [
			"人物悬停：姓名 · 年龄 · 职业 / 官职",
			"名匠堂：师徒传艺 · 匠首加成 · 时代荣休继承",
		],
		"note": "为人物改名后，信息卡与城中名牌会同步更新。",
		"art": "people",
	},
	{
		"chapter": "第八课 · 接掌官局",
		"title": "接印开织，三朝为局",
		"body": "此后可自由承接民间礼单与官府岁造，在永乐、景泰、万历三朝间续写织造局的门楣。\n经营中若想重看教学，点左侧「坊市经营」标题旁的「掌柜教习」即可随时重温。现在，请接印开织。",
		"points": [
			"Ctrl+Shift+1/2/3 可跳转三朝演示；空格 / 按钮可暂停",
			"民单先备布匹与裁绣坊；官单则看样盲搭、送礼部核验",
		],
		"note": "愿大人机杼不歇，衣冠常新。",
		"art": "seal",
	},
]

var _step := 0
var _is_open := false
var _serif_font: SystemFont
var _card: PanelContainer
var _backdrop: ColorRect
var _seal_box: PanelContainer
var _header_title: Label
var _header_subtitle: Label
var _step_counter: Label
var _kicker_label: Label
var _title_label: Label
var _body_label: Label
var _points_box: VBoxContainer
var _note_label: Label
var _art: Control
var _dots_row: HBoxContainer
var _progress_label: Label
var _prev_button: Button
var _next_button: Button
var _skip_button: Button
var _right_content: VBoxContainer
var _in_tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_fonts()
	_build_ui()
	visible = false
	set_process_input(true)


func _build_fonts() -> void:
	_serif_font = SystemFont.new()
	_serif_font.font_names = PackedStringArray([
		"Noto Serif CJK SC", "Source Han Serif SC", "Songti SC", "SimSun", "STSong", "Microsoft YaHei", "sans-serif"
	])
	_serif_font.font_weight = 600
	_serif_font.allow_system_fallback = true


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "TutorialDim"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.035, 0.048, 0.040, 0.74)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.name = "TutorialCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_card = PanelContainer.new()
	_card.name = "TutorialCard"
	_card.custom_minimum_size = Vector2(928.0, 604.0)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = PAPER
	card_style.border_color = GOLD
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(12)
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.52)
	card_style.shadow_size = 26
	card_style.shadow_offset = Vector2(0.0, 10.0)
	card_style.content_margin_left = 0.0
	card_style.content_margin_right = 0.0
	card_style.content_margin_top = 0.0
	card_style.content_margin_bottom = 0.0
	_card.add_theme_stylebox_override("panel", card_style)
	_card.resized.connect(func(): _card.pivot_offset = _card.size * 0.5)
	center.add_child(_card)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 0)
	root_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(root_box)

	# ---------------- 朱红卷首
	var header := PanelContainer.new()
	header.custom_minimum_size = Vector2(0.0, 82.0)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var header_style := StyleBoxFlat.new()
	header_style.bg_color = Color("#73221c")
	header_style.border_color = GOLD
	header_style.border_width_bottom = 2
	header_style.corner_radius_top_left = 10
	header_style.corner_radius_top_right = 10
	header_style.content_margin_left = 22.0
	header_style.content_margin_right = 18.0
	header_style.content_margin_top = 10.0
	header_style.content_margin_bottom = 10.0
	header.add_theme_stylebox_override("panel", header_style)
	root_box.add_child(header)

	var header_art := TextureRect.new()
	header_art.name = "HeaderCloudTexture"
	header_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	header_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	header_art.modulate = Color(1.0, 0.94, 0.82, 0.13)
	if ResourceLoader.exists("res://Fuyue_City/Art/Model/Yunjian_scroll.png"):
		header_art.texture = load("res://Fuyue_City/Art/Model/Yunjian_scroll.png") as Texture2D
	header.add_child(header_art)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 14)
	header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(header_row)

	_seal_box = PanelContainer.new()
	_seal_box.custom_minimum_size = Vector2(54.0, 58.0)
	_seal_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var seal_style := StyleBoxFlat.new()
	seal_style.bg_color = Color("#f7edda")
	seal_style.border_color = GOLD_PALE
	seal_style.set_border_width_all(2)
	seal_style.set_corner_radius_all(5)
	seal_style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	seal_style.shadow_size = 4
	seal_style.shadow_offset = Vector2(0.0, 2.0)
	seal_style.content_margin_left = 4.0
	seal_style.content_margin_right = 4.0
	seal_style.content_margin_top = 2.0
	seal_style.content_margin_bottom = 2.0
	_seal_box.add_theme_stylebox_override("panel", seal_style)
	header_row.add_child(_seal_box)

	var seal_label := _make_label(_seal_box, "掌\n柜", 18, CINNABAR_DEEP, true)
	seal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal_label.add_theme_font_override("font", _serif_font)
	seal_label.add_theme_constant_override("line_spacing", -4)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	title_col.add_theme_constant_override("separation", 1)
	title_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(title_col)
	_header_title = _make_label(title_col, "老掌柜教习 · 初掌织造", 24, GOLD_PALE, false)
	_header_title.add_theme_font_override("font", _serif_font)
	_header_subtitle = _make_label(title_col, "备料 · 成衣 · 盲样核验 · 衣冠入鉴", 12, Color("#e2c18a"), false)

	var counter_col := VBoxContainer.new()
	counter_col.alignment = BoxContainer.ALIGNMENT_CENTER
	counter_col.add_theme_constant_override("separation", 2)
	counter_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header_row.add_child(counter_col)
	_step_counter = _make_label(counter_col, "第 1 / 8 课", 15, Color("#f5dda4"), false)
	_step_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var key_hint := _make_label(counter_col, "← → 翻课 · Esc 跳过", 10, Color("#d9ba84"), false)
	key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_skip_button = _make_button("跳过教学", Color("#8f2a23"), Color("#d9b673"), Color("#f7e8c8"), 98.0, 34.0)
	_skip_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skip_button.tooltip_text = "退出教学，直接进入经营（Esc）"
	_skip_button.pressed.connect(skip_tutorial)
	header_row.add_child(_skip_button)

	# ---------------- 正文
	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 24)
	body_margin.add_theme_constant_override("margin_right", 22)
	body_margin.add_theme_constant_override("margin_top", 18)
	body_margin.add_theme_constant_override("margin_bottom", 14)
	root_box.add_child(body_margin)

	var body_row := HBoxContainer.new()
	body_row.add_theme_constant_override("separation", 24)
	body_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_margin.add_child(body_row)

	var art_frame := PanelContainer.new()
	art_frame.custom_minimum_size = Vector2(286.0, 404.0)
	art_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art_style := StyleBoxFlat.new()
	art_style.bg_color = Color("#f9f2e3")
	art_style.border_color = Color("#b99963")
	art_style.set_border_width_all(1)
	art_style.set_corner_radius_all(6)
	art_style.content_margin_left = 8.0
	art_style.content_margin_right = 8.0
	art_style.content_margin_top = 8.0
	art_style.content_margin_bottom = 8.0
	art_style.shadow_color = Color(0.25, 0.17, 0.08, 0.16)
	art_style.shadow_size = 5
	art_style.shadow_offset = Vector2(0.0, 2.0)
	art_frame.add_theme_stylebox_override("panel", art_style)
	body_row.add_child(art_frame)

	_art = TutorialArtScript.new()
	_art.name = "TutorialIllustration"
	_art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_art.set("display_font", _serif_font)
	art_frame.add_child(_art)

	_right_content = VBoxContainer.new()
	_right_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_content.add_theme_constant_override("separation", 8)
	_right_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_row.add_child(_right_content)

	var kicker_row := HBoxContainer.new()
	kicker_row.add_theme_constant_override("separation", 8)
	kicker_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_content.add_child(kicker_row)
	var kicker_mark := ColorRect.new()
	kicker_mark.color = CINNABAR
	kicker_mark.custom_minimum_size = Vector2(4.0, 18.0)
	kicker_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kicker_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kicker_row.add_child(kicker_mark)
	_kicker_label = _make_label(kicker_row, "", 14, CINNABAR_DEEP, false)
	_kicker_label.add_theme_font_override("font", _serif_font)

	_title_label = _make_label(_right_content, "", 31, INK, false)
	_title_label.add_theme_font_override("font", _serif_font)
	_title_label.autowrap_mode = TextServer.AUTOWRAP_OFF

	var rule := ColorRect.new()
	rule.color = Color(0.72, 0.61, 0.42, 0.55)
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_content.add_child(rule)

	_body_label = _make_label(_right_content, "", 17, Color("#3a2c20"), true)
	_body_label.add_theme_constant_override("line_spacing", 6)
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL

	_points_box = VBoxContainer.new()
	_points_box.add_theme_constant_override("separation", 8)
	_points_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_content.add_child(_points_box)

	_note_label = _make_label(null, "", 13, Color("#5d4933"), true)
	var note_panel := PanelContainer.new()
	note_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var note_style := StyleBoxFlat.new()
	note_style.bg_color = Color("#ead9b6")
	note_style.border_width_left = 3
	note_style.border_width_top = 1
	note_style.border_width_right = 1
	note_style.border_width_bottom = 1
	note_style.border_color = Color("#c7a36a")
	note_style.corner_radius_top_left = 4
	note_style.corner_radius_top_right = 4
	note_style.corner_radius_bottom_left = 4
	note_style.corner_radius_bottom_right = 4
	note_style.content_margin_left = 12.0
	note_style.content_margin_right = 10.0
	note_style.content_margin_top = 8.0
	note_style.content_margin_bottom = 8.0
	note_panel.add_theme_stylebox_override("panel", note_style)
	_right_content.add_child(note_panel)
	var note_row := HBoxContainer.new()
	note_row.add_theme_constant_override("separation", 8)
	note_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note_panel.add_child(note_row)
	var note_seal := _make_label(note_row, "掌柜", 12, CINNABAR_DEEP, false)
	note_seal.add_theme_font_override("font", _serif_font)
	note_seal.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_note_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note_row.add_child(_note_label)

	# ---------------- 页脚
	var footer_rule := ColorRect.new()
	footer_rule.color = Color(0.72, 0.61, 0.42, 0.45)
	footer_rule.custom_minimum_size = Vector2(0.0, 1.0)
	footer_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(footer_rule)

	var footer_margin := MarginContainer.new()
	footer_margin.add_theme_constant_override("margin_left", 24)
	footer_margin.add_theme_constant_override("margin_right", 22)
	footer_margin.add_theme_constant_override("margin_top", 11)
	footer_margin.add_theme_constant_override("margin_bottom", 11)
	root_box.add_child(footer_margin)

	var footer_row := HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 12)
	footer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	footer_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_margin.add_child(footer_row)

	_dots_row = HBoxContainer.new()
	_dots_row.add_theme_constant_override("separation", 6)
	_dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_row.add_child(_dots_row)

	_progress_label = _make_label(footer_row, "1 / 8", 12, INK_SOFT, false)
	_progress_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_row.add_child(spacer)

	var footer_hint := _make_label(footer_row, "教学期间经营暂歇，可随时跳过", 12, Color("#867052"), false)
	footer_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	_prev_button = _make_button("上一步", Color("#eadcbf"), Color("#b69862"), Color("#4b3a27"), 92.0, 40.0)
	_prev_button.pressed.connect(prev_step)
	footer_row.add_child(_prev_button)

	_next_button = _make_button("下一课 →", TEAL, GOLD, Color("#fbf1db"), 172.0, 40.0)
	_next_button.pressed.connect(next_step)
	footer_row.add_child(_next_button)

	# 金线内框与四角纹饰（覆盖在卡片之上，不拦截鼠标）
	var decor := CardDecor.new()
	decor.name = "CardOrnament"
	decor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(decor)


func _make_label(parent: Node, text: String, size_px: int, color: Color, wrap: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent != null:
		parent.add_child(label)
	return label


func _make_button(text: String, fill: Color, border: Color, font_color: Color, min_w: float, min_h: float) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(min_w, min_h)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", font_color)
	button.add_theme_color_override("font_hover_color", Color("#fff8e8"))
	button.add_theme_color_override("font_pressed_color", Color("#f4e6c6"))
	button.add_theme_color_override("font_disabled_color", Color(0.45, 0.38, 0.28, 0.62))
	var normal := StyleBoxFlat.new()
	normal.bg_color = fill
	normal.border_color = border
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	normal.content_margin_left = 12.0
	normal.content_margin_right = 12.0
	normal.content_margin_top = 6.0
	normal.content_margin_bottom = 6.0
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(0.12)
	hover.border_color = border.lightened(0.12)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = fill.darkened(0.12)
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(fill.r, fill.g, fill.b, 0.55)
	disabled.border_color = Color(border.r, border.g, border.b, 0.45)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return button


func open_tutorial(start_step: int = 0) -> void:
	_step = clampi(start_step, 0, STEPS.size() - 1)
	_is_open = true
	visible = true
	_refresh_step()
	_animate_in()


func is_open() -> bool:
	return _is_open and visible


func get_step() -> int:
	return _step


func get_step_count() -> int:
	return STEPS.size()


func get_card() -> Control:
	return _card


func next_step() -> void:
	if not is_open():
		return
	if _step >= STEPS.size() - 1:
		close_tutorial(false)
		return
	_step += 1
	_refresh_step()
	_animate_step()
	_play_soft_click()


func prev_step() -> void:
	if not is_open() or _step <= 0:
		return
	_step -= 1
	_refresh_step()
	_animate_step()
	_play_soft_click()


func skip_tutorial() -> void:
	if not is_open():
		return
	close_tutorial(true)


func close_tutorial(skipped: bool) -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	if _in_tween != null and _in_tween.is_valid():
		_in_tween.kill()
	tutorial_finished.emit(skipped)


func _refresh_step() -> void:
	var data: Dictionary = STEPS[_step]
	_step_counter.text = "第 %d / %d 课" % [_step + 1, STEPS.size()]
	_kicker_label.text = String(data.get("chapter", ""))
	_title_label.text = String(data.get("title", ""))
	_body_label.text = String(data.get("body", ""))
	_note_label.text = String(data.get("note", ""))
	_progress_label.text = "%d / %d" % [_step + 1, STEPS.size()]
	_art.call("set_art", String(data.get("art", "seal")))

	for child in _points_box.get_children():
		_points_box.remove_child(child)
		child.queue_free()
	for point_value in data.get("points", []):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_points_box.add_child(row)
		var bullet := _make_label(row, "◆", 11, CINNABAR, false)
		bullet.custom_minimum_size.x = 14.0
		bullet.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var point := _make_label(row, String(point_value), 14, Color("#443425"), true)
		point.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		point.add_theme_constant_override("line_spacing", 3)

	_build_dots()
	_prev_button.disabled = _step == 0
	_prev_button.visible = _step > 0
	var is_last := _step == STEPS.size() - 1
	_next_button.text = "接掌官局 · 开始经营" if is_last else "下一课 →"
	_next_button.custom_minimum_size.x = 196.0 if is_last else 172.0
	if is_last:
		_apply_button_colors(_next_button, CINNABAR, GOLD_PALE, Color("#fdf2dc"))
	else:
		_apply_button_colors(_next_button, TEAL, GOLD, Color("#fbf1db"))


func _apply_button_colors(button: Button, fill: Color, border: Color, font_color: Color) -> void:
	button.add_theme_color_override("font_color", font_color)
	var normal := button.get_theme_stylebox("normal") as StyleBoxFlat
	if normal == null:
		return
	normal.bg_color = fill
	normal.border_color = border
	var hover := button.get_theme_stylebox("hover") as StyleBoxFlat
	if hover != null:
		hover.bg_color = fill.lightened(0.10)
		hover.border_color = border.lightened(0.10)


func _build_dots() -> void:
	for child in _dots_row.get_children():
		_dots_row.remove_child(child)
		child.queue_free()
	for i in STEPS.size():
		var dot := Panel.new()
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(4)
		style.border_color = Color(0.58, 0.46, 0.28, 0.45)
		style.set_border_width_all(1)
		if i == _step:
			style.bg_color = CINNABAR
			style.border_color = CINNABAR_DEEP
			dot.custom_minimum_size = Vector2(28.0, 8.0)
		elif i < _step:
			style.bg_color = Color("#7d9a83")
			style.border_color = Color("#56725d")
			dot.custom_minimum_size = Vector2(10.0, 8.0)
		else:
			style.bg_color = Color("#d6c3a0")
			dot.custom_minimum_size = Vector2(10.0, 8.0)
		dot.add_theme_stylebox_override("panel", style)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_dots_row.add_child(dot)


func _animate_in() -> void:
	if _in_tween != null and _in_tween.is_valid():
		_in_tween.kill()
	_card.pivot_offset = _card.size * 0.5
	_card.scale = Vector2(0.965, 0.965)
	_card.modulate.a = 0.0
	_backdrop.modulate.a = 0.0
	_in_tween = create_tween()
	_in_tween.set_parallel(true)
	_in_tween.tween_property(_card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_in_tween.tween_property(_card, "modulate:a", 1.0, 0.18)
	_in_tween.tween_property(_backdrop, "modulate:a", 1.0, 0.20)


func _animate_step() -> void:
	if _in_tween != null and _in_tween.is_valid():
		_in_tween.kill()
	_right_content.modulate.a = 0.0
	_art.modulate.a = 0.0
	_in_tween = create_tween()
	_in_tween.set_parallel(true)
	_in_tween.tween_property(_right_content, "modulate:a", 1.0, 0.18)
	_in_tween.tween_property(_art, "modulate:a", 1.0, 0.22)


func _play_soft_click() -> void:
	# 不依赖音频资源；若父节点提供音效可扩展接入。
	pass


func _input(event: InputEvent) -> void:
	if not _is_open or not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := (event as InputEventKey).keycode
		match key:
			KEY_ESCAPE:
				skip_tutorial()
			KEY_LEFT:
				prev_step()
			KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				next_step()
			_:
				pass
		get_viewport().set_input_as_handled()


class CardDecor extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 100.0 or h < 100.0:
			return
		# 内层金线
		var inset := 7.0
		draw_rect(Rect2(inset, inset, w - inset * 2.0, h - inset * 2.0), Color(0.80, 0.67, 0.42, 0.34), false, 1.0)
		# 四角回纹折线
		var gold := Color(0.82, 0.70, 0.46, 0.78)
		var arm := 22.0
		var offset := 14.0
		for corner in [Vector2(offset, offset), Vector2(w - offset, offset), Vector2(offset, h - offset), Vector2(w - offset, h - offset)]:
			var sx := 1.0 if corner.x < w * 0.5 else -1.0
			var sy := 1.0 if corner.y < h * 0.5 else -1.0
			draw_line(corner, corner + Vector2(sx * arm, 0.0), gold, 1.6, true)
			draw_line(corner, corner + Vector2(0.0, sy * arm), gold, 1.6, true)
			draw_line(corner + Vector2(sx * 6.0, sy * 6.0), corner + Vector2(sx * (arm - 5.0), sy * 6.0), Color(0.82, 0.70, 0.46, 0.45), 1.0, true)
			draw_line(corner + Vector2(sx * 6.0, sy * 6.0), corner + Vector2(sx * 6.0, sy * (arm - 5.0)), Color(0.82, 0.70, 0.46, 0.45), 1.0, true)
