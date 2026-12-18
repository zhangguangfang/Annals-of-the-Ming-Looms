extends Control
class_name GarmentDeskModal

signal submitted(result: Dictionary)
signal rejected_ritual(reason: String, penalty_exam: float)
signal closed

const BROCADE_SHADER := preload("res://scripts/grid9x9_demo/GarmentBrocade.gdshader")
const COSTUME_ROOT := "res://assets/costumes/"

const FORMS := [
	{
		"id": "civil_round_collar",
		"costume_id": "costume_yuanling_bufu",
		"label": "文武圆领补服",
		"short": "圆领补服",
		"era_min": 0,
		"default_trim": "plain",
		"default_pattern": "cloud",
		"default_belt": "jinsahua_dai",
		"default_headwear": "wushamao",
		"has_xiapei": false,
		"allow_badge": true,
		"allow_belt": true,
		"collar_note": "圆领右衽暗扣，内露素白中衣交领护领，前胸整块无缝明代方补（绝非清代对开）。",
	},
	{
		"id": "scholar_dao_robe",
		"costume_id": "costume_daopao",
		"label": "士人交领道袍",
		"short": "交领道袍",
		"era_min": 0,
		"default_trim": "black",
		"default_pattern": "plain",
		"default_belt": "su_dai",
		"default_headwear": "pingdingjin",
		"has_xiapei": false,
		"allow_badge": false,
		"allow_belt": true,
		"collar_note": "正统交领右衽（小写 y 形，左襟压右襟），宽大广袖配素雅缘边，端方儒雅。",
	},
	{
		"id": "lady_daily",
		"costume_id": "costume_nvzi_changfu",
		"label": "立领长袄·马面裙",
		"short": "女子常服",
		"era_min": 0,
		"default_trim": "songhua",
		"default_pattern": "small_lotus",
		"default_belt": "none",
		"default_headwear": "none",
		"has_xiapei": false,
		"allow_badge": false,
		"allow_belt": false,
		"collar_note": "明代素白立领配双粒金属子母扣（绝非清代盘扣），大襟右衽琵琶袖，下配百褶马面裙。",
	},
	{
		"id": "military_yesa",
		"costume_id": "costume_yisao",
		"label": "武官曳撒",
		"short": "武官曳撒",
		"era_min": 1,
		"default_trim": "crimson",
		"default_pattern": "sea_cliff",
		"default_belt": "jinsahua_dai",
		"default_headwear": "wushamao",
		"has_xiapei": false,
		"allow_badge": true,
		"allow_belt": true,
		"collar_note": "上身交领右衽 y 形，下接细密马面褶裙、膝襕与裙襕；平直明代袖口，无马蹄袖。",
	},
	{
		"id": "military_padded",
		"costume_id": "costume_zhanpao",
		"label": "军用战袍胖袄",
		"short": "战袍胖袄",
		"era_min": 1,
		"default_trim": "crimson",
		"default_pattern": "plain",
		"default_belt": "wujiao_dai",
		"default_headwear": "none",
		"has_xiapei": false,
		"allow_badge": false,
		"allow_belt": true,
		"collar_note": "景泰战时短身絮棉菱格绗缝胖袄，交领右衽 y 形，平直袖口，便于骑射御寒。",
	},
	{
		"id": "lady_wedding",
		"costume_id": "costume_nvzi_lifu",
		"label": "大袖衫·凤冠霞帔",
		"short": "昏礼大袖",
		"era_min": 2,
		"default_trim": "green",
		"default_pattern": "branch_flower",
		"default_belt": "none",
		"default_headwear": "fengguan",
		"has_xiapei": true,
		"allow_badge": false,
		"allow_belt": false,
		"collar_note": "立领素白内袄（双金子母扣）与马面裙打底，外罩对襟阔大袖衫，加戴点翠凤冠与织金霞帔。",
	},
]

const FABRICS := [
	{"id": "plain_cloth", "label": "素棉麻布", "base_value": 14.0, "sheen": 0.14, "contrast": 1.12, "gold": 0.0},
	{"id": "colored_cloth", "label": "草木彩布", "base_value": 22.0, "sheen": 0.34, "contrast": 1.0, "gold": 0.0},
	{"id": "robe_fabric", "label": "官用袍料", "base_value": 34.0, "sheen": 0.50, "contrast": 1.0, "gold": 0.14},
	{"id": "gold_brocade", "label": "织金妆花袍料", "base_value": 64.0, "sheen": 0.68, "contrast": 1.04, "gold": 0.85},
]

const PATTERNS := [
	{"id": "plain", "label": "素面暗纹", "strength": 0.12, "scale": 4.0},
	{"id": "cloud", "label": "四合如意云", "strength": 0.46, "scale": 4.2},
	{"id": "small_lotus", "label": "缠枝宝相莲", "strength": 0.44, "scale": 4.2},
	{"id": "branch_flower", "label": "折枝四季花", "strength": 0.46, "scale": 3.8},
	{"id": "sea_cliff", "label": "海水江崖纹", "strength": 0.48, "scale": 4.4},
]

const DYES := [
	{"id": "plain", "label": "本色素白", "note": "庶民/素服本白", "color": Color("ebe3d0")},
	{"id": "crimson", "label": "茜草绯红", "note": "1–4品正色/昏礼", "color": Color("a6362e")},
	{"id": "blue", "label": "蓼蓝官青", "note": "5–7品正色/道袍", "color": Color("2e5874")},
	{"id": "green", "label": "槐蓝官绿", "note": "8–9品正色/裙襕", "color": Color("3a6c4f")},
	{"id": "songhua", "label": "松花雅绿", "note": "士人/闺阁雅色", "color": Color("98a66a")},
	{"id": "ouhe", "label": "藕荷淡紫", "note": "江南命妇/常服", "color": Color("c494a2")},
	{"id": "black", "label": "橡碗玄色", "note": "军袍/仪仗/缘边", "color": Color("2a2d34")},
	{"id": "chenxiang", "label": "沉香古褐", "note": "儒雅常服/军褐", "color": Color("76563e")},
]

const BADGES := [
	{"id": "none", "art": "", "label": "无补子", "sub": "民间/士人/军士", "inv_key": ""},
	{"id": "civil", "art": "wen_kongque", "label": "三品·翠青文禽", "sub": "文官补子", "inv_key": "badge"},
	{"id": "civil", "art": "wen_baixian", "label": "五品·素雅白鹇", "sub": "文官补子", "inv_key": "badge"},
	{"id": "military", "art": "wu_hubao", "label": "三四品·朱红虎豹", "sub": "武官补子", "inv_key": "badge"},
	{"id": "military", "art": "wu_qilin", "label": "公侯·玄金瑞兽", "sub": "武官补子", "inv_key": "badge"},
	{"id": "gold", "art": "wen_he", "label": "一品·织金仙鹤", "sub": "御用大典补子", "inv_key": "gold_badge"},
]

const BELTS := [
	{"id": "none", "label": "无带"},
	{"id": "su_dai", "label": "素丝绦"},
	{"id": "wujiao_dai", "label": "乌角带"},
	{"id": "yinsahua_dai", "label": "银钑花"},
	{"id": "jinsahua_dai", "label": "金钑花"},
	{"id": "huaxi_dai", "label": "花犀带"},
	{"id": "yu_dai", "label": "白玉带"},
]

const HEADWEARS := [
	{"id": "none", "label": "无冠"},
	{"id": "pingdingjin", "label": "平定巾"},
	{"id": "wushamao", "label": "乌纱帽"},
	{"id": "fengguan", "label": "点翠凤冠"},
]

# 宣纸宋韵配色常量
const COL_PAPER := Color("f6efe0")
const COL_CARD := Color("efe5ce")
const COL_CARD_ACTIVE := Color("214b44")
const COL_INK := Color("253632")
const COL_SUBINK := Color("59655f")
const COL_GOLD := Color("9c7c48")
const COL_BORDER := Color("c7b289")
const COL_CINNABAR := Color("9b2f24")

var _manifest: Dictionary = {}
var _tpl_meta_by_id: Dictionary = {}
var _tex_cache: Dictionary = {}

var _order: Dictionary = {}
var _inventory: Dictionary = {}
var _quality_score := 65.0
var _era_index := 0
var _civilian_bonus := 1.0

# 当前选中状态
var _sel_form_idx := 0
var _sel_fabric_idx := 0
var _sel_pattern_idx := 1
var _sel_main_dye_idx := 1
var _sel_trim_dye_idx := 0
var _sel_badge_idx := 0
var _sel_belt_idx := 0
var _sel_headwear_idx := 0
var _sel_xiapei := false
var _sel_gold := false
var _zoom_mode := false
var _zoom_focus := Vector2(0.5, 0.34)

# UI 节点
var _main_panel: PanelContainer
var _title_lbl: Label
var _req_lbl: Label
var _stage_clip: Control
var _stage_pivot: Control
var _garment_rect: TextureRect
var _garment_mat: ShaderMaterial
var _xiapei_rect: TextureRect
var _badge_rect: TextureRect
var _belt_rect: TextureRect
var _headwear_rect: TextureRect
var _seal_panel: PanelContainer
var _seal_lbl: Label
var _zoom_btn: Button
var _caption_title_lbl: Label
var _caption_note_lbl: Label

var _form_btns: Array[Button] = []
var _fabric_btns: Array[Button] = []
var _pattern_btns: Array[Button] = []
var _main_dye_btns: Array[Button] = []
var _trim_dye_btns: Array[Button] = []
var _badge_btns: Array[Button] = []
var _belt_btns: Array[Button] = []
var _headwear_btns: Array[Button] = []
var _xiapei_chk: CheckBox
var _gold_chk: CheckBox
var _dye_note_lbl: Label
var _eval_lbl: Label
var _submit_btn: Button


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_manifest()
	_build_ui()
	get_viewport().size_changed.connect(_fit_to_viewport)
	call_deferred("_fit_to_viewport")


func _fit_to_viewport() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp := get_viewport_rect().size
	if vp.x < 100.0 or vp.y < 100.0:
		vp = Vector2(1280, 760)
	size = vp
	if _main_panel != null:
		var pw := clampf(vp.x - 56.0, 980.0, 1260.0)
		var ph := clampf(vp.y - 40.0, 640.0, 760.0)
		_main_panel.custom_minimum_size = Vector2(pw, ph)
	call_deferred("_layout_stage")


func _load_manifest() -> void:
	var path := COSTUME_ROOT + "manifest.json"
	if not FileAccess.file_exists(path):
		return
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		_manifest = parsed
		for item in _manifest.get("templates", []):
			if item is Dictionary:
				_tpl_meta_by_id[String(item.get("costume_id", ""))] = item


func _get_tex(rel_path: String) -> Texture2D:
	if rel_path.is_empty():
		return null
	if _tex_cache.has(rel_path):
		return _tex_cache[rel_path]
	var full := COSTUME_ROOT + rel_path
	var tex: Texture2D = null
	if ResourceLoader.exists(full):
		tex = load(full) as Texture2D
	if tex == null and FileAccess.file_exists(full):
		var img := Image.load_from_file(ProjectSettings.globalize_path(full))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	_tex_cache[rel_path] = tex
	return tex


func _make_box(bg: Color, border: Color, bw: int = 1, radius: int = 5, pad_h: int = 8, pad_v: int = 5) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


func _style_chip_btn(btn: Button, selected: bool, disabled_flag: bool = false) -> void:
	btn.disabled = disabled_flag
	if disabled_flag:
		btn.add_theme_stylebox_override("normal", _make_box(Color("e6dfd0"), Color("cec3ad"), 1, 5, 8, 5))
		btn.add_theme_stylebox_override("disabled", _make_box(Color("e6dfd0"), Color("cec3ad"), 1, 5, 8, 5))
		btn.add_theme_color_override("font_color", Color("968e7e"))
		btn.add_theme_color_override("font_disabled_color", Color("968e7e"))
	elif selected:
		btn.add_theme_stylebox_override("normal", _make_box(COL_CARD_ACTIVE, Color("c9a252"), 2, 5, 8, 5))
		btn.add_theme_stylebox_override("hover", _make_box(Color("285b53"), Color("d8b262"), 2, 5, 8, 5))
		btn.add_theme_color_override("font_color", Color("faf2df"))
		btn.add_theme_color_override("font_hover_color", Color("ffffff"))
	else:
		btn.add_theme_stylebox_override("normal", _make_box(COL_CARD, COL_BORDER, 1, 5, 8, 5))
		btn.add_theme_stylebox_override("hover", _make_box(Color("e7dac0"), COL_GOLD, 1, 5, 8, 5))
		btn.add_theme_color_override("font_color", COL_INK)
		btn.add_theme_color_override("font_hover_color", Color("152320"))


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.08, 0.10, 0.09, 0.64)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1200, 730)
	_main_panel = panel
	var panel_sb := _make_box(COL_PAPER, COL_GOLD, 2, 10, 18, 14)
	panel_sb.shadow_color = Color(0.08, 0.07, 0.05, 0.38)
	panel_sb.shadow_size = 20
	panel.add_theme_stylebox_override("panel", panel_sb)
	center.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	panel.add_child(root_vbox)

	# === 顶部卷首栏 ===
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_vbox.add_child(top_bar)

	var chop := PanelContainer.new()
	chop.add_theme_stylebox_override("panel", _make_box(COL_CINNABAR, Color("6e1c14"), 1, 4, 8, 3))
	var chop_lbl := Label.new()
	chop_lbl.text = "织造画案"
	chop_lbl.add_theme_font_size_override("font_size", 14)
	chop_lbl.add_theme_color_override("font_color", Color("faf2e1"))
	chop.add_child(chop_lbl)
	top_bar.add_child(chop)

	_title_lbl = Label.new()
	_title_lbl.text = "【御前织造画案 · 物勒工名】"
	_title_lbl.add_theme_font_size_override("font_size", 21)
	_title_lbl.add_theme_color_override("font_color", COL_CINNABAR)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "收卷关闭 [Esc]"
	close_btn.add_theme_stylebox_override("normal", _make_box(Color("e6dac0"), COL_GOLD, 1, 5, 12, 6))
	close_btn.add_theme_stylebox_override("hover", _make_box(Color("dccaa7"), COL_CINNABAR, 1, 5, 12, 6))
	close_btn.add_theme_color_override("font_color", COL_INK)
	close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	top_bar.add_child(close_btn)

	# 诏令/客单需求卷条
	var req_box := PanelContainer.new()
	req_box.add_theme_stylebox_override("panel", _make_box(Color("ede3cb"), Color("c8b082"), 1, 6, 12, 7))
	root_vbox.add_child(req_box)
	_req_lbl = Label.new()
	_req_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_req_lbl.add_theme_font_size_override("font_size", 14)
	_req_lbl.add_theme_color_override("font_color", Color("3e4b45"))
	req_box.add_child(_req_lbl)

	# === 中央左右分栏 ===
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root_vbox.add_child(body)

	# --- 左侧：御览样衣画轴展陈台 ---
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(465, 0)
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 0.44
	left_col.add_theme_constant_override("separation", 8)
	body.add_child(left_col)

	var scroll_frame := PanelContainer.new()
	scroll_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_frame.add_theme_stylebox_override("panel", _make_box(Color("f0e6cf"), COL_GOLD, 2, 8, 10, 10))
	left_col.add_child(scroll_frame)

	var scroll_inner := VBoxContainer.new()
	scroll_inner.add_theme_constant_override("separation", 6)
	scroll_frame.add_child(scroll_inner)

	# 顶部紫檀画轴杆
	var top_rod := ColorRect.new()
	top_rod.custom_minimum_size = Vector2(0, 7)
	top_rod.color = Color("5c3d28")
	scroll_inner.add_child(top_rod)

	# 样衣渲染裁切容器（支持 1.95x 绣工放大镜）
	_stage_clip = Control.new()
	_stage_clip.custom_minimum_size = Vector2(430, 470)
	_stage_clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_clip.clip_contents = true
	_stage_clip.mouse_filter = Control.MOUSE_FILTER_PASS
	_stage_clip.gui_input.connect(_on_stage_gui_input)
	_stage_clip.resized.connect(_layout_stage)
	scroll_inner.add_child(_stage_clip)

	# 宣纸微暖底纹背景 + 古雅内框线
	var stage_bg := Panel.new()
	stage_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_bg.add_theme_stylebox_override("panel", _make_box(Color("f5edd9"), Color("d4c19a"), 1, 4, 0, 0))
	_stage_clip.add_child(stage_bg)

	# 768x960 虚拟画布容器（所有图层在统一 768x960 坐标系下精准锚定！）
	_stage_pivot = Control.new()
	_stage_pivot.size = Vector2(768, 960)
	_stage_pivot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_clip.add_child(_stage_pivot)

	_garment_rect = TextureRect.new()
	_garment_rect.position = Vector2.ZERO
	_garment_rect.size = Vector2(768, 960)
	_garment_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_garment_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_garment_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_garment_mat = ShaderMaterial.new()
	_garment_mat.shader = BROCADE_SHADER
	_garment_rect.material = _garment_mat
	_stage_pivot.add_child(_garment_rect)

	_xiapei_rect = TextureRect.new()
	_xiapei_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_xiapei_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_xiapei_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_pivot.add_child(_xiapei_rect)

	_badge_rect = TextureRect.new()
	_badge_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_badge_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_badge_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_pivot.add_child(_badge_rect)

	_belt_rect = TextureRect.new()
	_belt_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_belt_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_belt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_pivot.add_child(_belt_rect)

	_headwear_rect = TextureRect.new()
	_headwear_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_headwear_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_headwear_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_pivot.add_child(_headwear_rect)

	# 悬浮按钮：细观绣工 2x 放大镜
	_zoom_btn = Button.new()
	_zoom_btn.text = "细观绣工 2×"
	_zoom_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_zoom_btn.offset_left = -114
	_zoom_btn.offset_top = 8
	_zoom_btn.offset_right = -8
	_zoom_btn.offset_bottom = 36
	_zoom_btn.add_theme_font_size_override("font_size", 12)
	_style_chip_btn(_zoom_btn, false)
	_zoom_btn.pressed.connect(func() -> void:
		_zoom_mode = not _zoom_mode
		_zoom_focus = Vector2(0.5, 0.34)
		_zoom_btn.text = "恢复全景" if _zoom_mode else "细观绣工 2×"
		_style_chip_btn(_zoom_btn, _zoom_mode)
		_layout_stage()
	)
	_stage_clip.add_child(_zoom_btn)

	# 悬浮朱砂篆印「物勒工名」
	_seal_panel = PanelContainer.new()
	_seal_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_seal_panel.offset_left = -74
	_seal_panel.offset_top = -68
	_seal_panel.offset_right = -10
	_seal_panel.offset_bottom = -10
	_seal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal_panel.add_theme_stylebox_override("panel", _make_box(Color(0.65, 0.17, 0.14, 0.90), Color("f2d79c"), 2, 4, 6, 4))
	_seal_lbl = Label.new()
	_seal_lbl.text = "物勒\n工名"
	_seal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seal_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_seal_lbl.add_theme_font_size_override("font_size", 15)
	_seal_lbl.add_theme_color_override("font_color", Color("fcf3e0"))
	_seal_panel.add_child(_seal_lbl)
	_stage_clip.add_child(_seal_panel)

	# 底部紫檀画轴杆
	var bot_rod := ColorRect.new()
	bot_rod.custom_minimum_size = Vector2(0, 7)
	bot_rod.color = Color("5c3d28")
	scroll_inner.add_child(bot_rod)

	# 样衣铭牌与考据说明卡
	var cap_panel := PanelContainer.new()
	cap_panel.add_theme_stylebox_override("panel", _make_box(Color("ede2c8"), COL_BORDER, 1, 6, 10, 7))
	left_col.add_child(cap_panel)
	var cap_v := VBoxContainer.new()
	cap_v.add_theme_constant_override("separation", 3)
	cap_panel.add_child(cap_v)

	_caption_title_lbl = Label.new()
	_caption_title_lbl.add_theme_font_size_override("font_size", 14)
	_caption_title_lbl.add_theme_color_override("font_color", COL_CINNABAR)
	_caption_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap_v.add_child(_caption_title_lbl)

	_caption_note_lbl = Label.new()
	_caption_note_lbl.add_theme_font_size_override("font_size", 12)
	_caption_note_lbl.add_theme_color_override("font_color", COL_SUBINK)
	_caption_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap_v.add_child(_caption_note_lbl)

	# --- 右侧：图鉴式工艺画案 ---
	var right_col := VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(650, 0)
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.size_flags_stretch_ratio = 0.56
	right_col.add_theme_constant_override("separation", 7)
	body.add_child(right_col)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_col.add_child(scroll)

	var form_box := VBoxContainer.new()
	form_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_box.add_theme_constant_override("separation", 8)
	scroll.add_child(form_box)

	# 1. 形制 6 宫格
	_add_section_header(form_box, "一 · 择定明代形制", "恪守《大明会典》交领右衽、立领金属子母扣与整块方补规制")
	var form_grid := GridContainer.new()
	form_grid.columns = 3
	form_grid.add_theme_constant_override("h_separation", 6)
	form_grid.add_theme_constant_override("v_separation", 6)
	form_box.add_child(form_grid)
	for i in range(FORMS.size()):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 34)
		btn.add_theme_font_size_override("font_size", 13)
		btn.text = String(FORMS[i]["label"])
		var idx := i
		btn.pressed.connect(func() -> void: _select_form(idx))
		form_grid.add_child(btn)
		_form_btns.append(btn)

	# 2. 成料与暗花提花
	_add_section_header(form_box, "二 · 选用织料与传统暗花", "高阶袍料与提花暗纹可显丝绸流光并提升成衣品质")
	var fabric_grid := GridContainer.new()
	fabric_grid.columns = 2
	fabric_grid.add_theme_constant_override("h_separation", 6)
	fabric_grid.add_theme_constant_override("v_separation", 6)
	form_box.add_child(fabric_grid)
	for i in range(FABRICS.size()):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 32)
		btn.add_theme_font_size_override("font_size", 13)
		var idx := i
		btn.pressed.connect(func() -> void:
			_sel_fabric_idx = idx
			_refresh_state()
		)
		fabric_grid.add_child(btn)
		_fabric_btns.append(btn)

	var pat_row := HBoxContainer.new()
	pat_row.add_theme_constant_override("separation", 5)
	form_box.add_child(pat_row)
	for i in range(PATTERNS.size()):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 29)
		btn.add_theme_font_size_override("font_size", 12)
		btn.text = String(PATTERNS[i]["label"])
		var idx := i
		btn.pressed.connect(func() -> void:
			_sel_pattern_idx = idx
			_refresh_state()
		)
		pat_row.add_child(btn)
		_pattern_btns.append(btn)

	# 3. 草木正色双区点染（主衣身 + 领缘/下裙）
	_add_section_header(form_box, "三 · 草木正色双区点染", "上排染主衣身，下排点染领缘 / 马面裙 / 膝襕撞色")
	_main_dye_btns = _build_dye_swatch_row(form_box, "主身：", true)
	_trim_dye_btns = _build_dye_swatch_row(form_box, "缘裙：", false)
	_dye_note_lbl = Label.new()
	_dye_note_lbl.add_theme_font_size_override("font_size", 12)
	_dye_note_lbl.add_theme_color_override("font_color", COL_SUBINK)
	form_box.add_child(_dye_note_lbl)

	# 4. 补子绣工（带真实刺绣缩略图）
	_add_section_header(form_box, "四 · 胸背方补绣工", "文禽武兽整块无缝方补，庶民严禁僭越官补")
	var badge_grid := GridContainer.new()
	badge_grid.columns = 3
	badge_grid.add_theme_constant_override("h_separation", 6)
	badge_grid.add_theme_constant_override("v_separation", 6)
	form_box.add_child(badge_grid)
	for i in range(BADGES.size()):
		var bg: Dictionary = BADGES[i]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 42)
		btn.add_theme_font_size_override("font_size", 12)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.expand_icon = true
		var art := String(bg["art"])
		if not art.is_empty():
			var btex := _get_tex("badges/" + art + ".png")
			if btex != null:
				btn.icon = btex
		var idx := i
		btn.pressed.connect(func() -> void:
			_sel_badge_idx = idx
			_refresh_state()
		)
		badge_grid.add_child(btn)
		_badge_btns.append(btn)

	# 5. 品级革带、冠帽与织金线
	_add_section_header(form_box, "五 · 品级革带 · 冠戴霞帔 · 织金流光", "自由配搭玉带、乌纱、点翠凤冠与织入金线")
	var belt_row := HBoxContainer.new()
	belt_row.add_theme_constant_override("separation", 4)
	form_box.add_child(belt_row)
	var belt_cap := Label.new()
	belt_cap.text = "革带："
	belt_cap.add_theme_font_size_override("font_size", 12)
	belt_cap.add_theme_color_override("font_color", COL_INK)
	belt_row.add_child(belt_cap)
	for i in range(BELTS.size()):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 28)
		btn.add_theme_font_size_override("font_size", 12)
		btn.text = String(BELTS[i]["label"])
		var idx := i
		btn.pressed.connect(func() -> void:
			_sel_belt_idx = idx
			_refresh_state()
		)
		belt_row.add_child(btn)
		_belt_btns.append(btn)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 6)
	form_box.add_child(head_row)
	var head_cap := Label.new()
	head_cap.text = "冠帽："
	head_cap.add_theme_font_size_override("font_size", 12)
	head_cap.add_theme_color_override("font_color", COL_INK)
	head_row.add_child(head_cap)
	for i in range(HEADWEARS.size()):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 28)
		btn.add_theme_font_size_override("font_size", 12)
		btn.text = String(HEADWEARS[i]["label"])
		var idx := i
		btn.pressed.connect(func() -> void:
			_sel_headwear_idx = idx
			_refresh_state()
		)
		head_row.add_child(btn)
		_headwear_btns.append(btn)

	var extra_row := HBoxContainer.new()
	extra_row.add_theme_constant_override("separation", 14)
	form_box.add_child(extra_row)

	_gold_chk = CheckBox.new()
	_gold_chk.text = "织入御用金线（触发织金流光 · 大典/昏礼大增彩）"
	_gold_chk.add_theme_font_size_override("font_size", 13)
	_gold_chk.add_theme_color_override("font_color", Color("7d4f12"))
	_gold_chk.toggled.connect(func(v: bool) -> void:
		_sel_gold = v
		_refresh_state()
	)
	extra_row.add_child(_gold_chk)

	_xiapei_chk = CheckBox.new()
	_xiapei_chk.text = "披挂大红织金霞帔"
	_xiapei_chk.add_theme_font_size_override("font_size", 13)
	_xiapei_chk.add_theme_color_override("font_color", COL_CINNABAR)
	_xiapei_chk.toggled.connect(func(v: bool) -> void:
		_sel_xiapei = v
		_refresh_state()
	)
	extra_row.add_child(_xiapei_chk)

	# === 底部评定批注与朱印交付栏 ===
	var eval_panel := PanelContainer.new()
	eval_panel.add_theme_stylebox_override("panel", _make_box(Color("efe6d0"), COL_BORDER, 1, 6, 12, 8))
	right_col.add_child(eval_panel)
	_eval_lbl = Label.new()
	_eval_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_eval_lbl.custom_minimum_size = Vector2(0, 62)
	_eval_lbl.add_theme_font_size_override("font_size", 13)
	eval_panel.add_child(_eval_lbl)

	var btn_bar := HBoxContainer.new()
	btn_bar.alignment = BoxContainer.ALIGNMENT_END
	btn_bar.add_theme_constant_override("separation", 10)
	right_col.add_child(btn_bar)

	var reset_btn := Button.new()
	reset_btn.text = "按典制一键配色"
	reset_btn.custom_minimum_size = Vector2(140, 40)
	reset_btn.add_theme_font_size_override("font_size", 13)
	_style_chip_btn(reset_btn, false)
	reset_btn.pressed.connect(_apply_form_defaults)
	btn_bar.add_child(reset_btn)

	_submit_btn = Button.new()
	_submit_btn.text = "物勒工名 · 落印交付"
	_submit_btn.custom_minimum_size = Vector2(220, 40)
	_submit_btn.add_theme_font_size_override("font_size", 15)
	_submit_btn.add_theme_stylebox_override("normal", _make_box(COL_CINNABAR, Color("6b1812"), 2, 6, 14, 6))
	_submit_btn.add_theme_stylebox_override("hover", _make_box(Color("b6392c"), Color("e2b969"), 2, 6, 14, 6))
	_submit_btn.add_theme_stylebox_override("disabled", _make_box(Color("b9b09f"), Color("9d9483"), 1, 6, 14, 6))
	_submit_btn.add_theme_color_override("font_color", Color("fbf3e2"))
	_submit_btn.add_theme_color_override("font_disabled_color", Color("eee7d8"))
	_submit_btn.pressed.connect(_on_submit_pressed)
	btn_bar.add_child(_submit_btn)


func _add_section_header(parent: VBoxContainer, title: String, hint: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", COL_INK)
	row.add_child(lbl)
	var h_lbl := Label.new()
	h_lbl.text = hint
	h_lbl.add_theme_font_size_override("font_size", 11)
	h_lbl.add_theme_color_override("font_color", COL_SUBINK)
	h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(h_lbl)


func _build_dye_swatch_row(parent: VBoxContainer, caption: String, is_main: bool) -> Array[Button]:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	var cap := Label.new()
	cap.text = caption
	cap.custom_minimum_size = Vector2(44, 0)
	cap.add_theme_font_size_override("font_size", 12)
	cap.add_theme_color_override("font_color", COL_INK)
	row.add_child(cap)

	var out: Array[Button] = []
	for i in range(DYES.size()):
		var d: Dictionary = DYES[i]
		var col: Color = d["color"]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 30)
		btn.text = String(d["label"]).substr(2, 2) if String(d["label"]).length() >= 4 else String(d["label"])
		btn.tooltip_text = "%s（%s）" % [String(d["label"]), String(d["note"])]
		btn.add_theme_font_size_override("font_size", 12)
		var luma := col.r * 0.299 + col.g * 0.587 + col.b * 0.114
		var fg := Color("24201c") if luma > 0.55 else Color("faf3e3")
		btn.add_theme_color_override("font_color", fg)
		btn.add_theme_color_override("font_hover_color", fg)
		var idx := i
		btn.pressed.connect(func() -> void:
			if is_main:
				_sel_main_dye_idx = idx
			else:
				_sel_trim_dye_idx = idx
			_refresh_state()
		)
		row.add_child(btn)
		out.append(btn)
	return out


func _on_stage_gui_input(event: InputEvent) -> void:
	if _zoom_mode and event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _stage_clip.size.x > 1.0 and _stage_clip.size.y > 1.0:
			_zoom_focus = Vector2(
				clampf(mm.position.x / _stage_clip.size.x, 0.18, 0.82),
				clampf(mm.position.y / _stage_clip.size.y, 0.12, 0.88)
			)
			_layout_stage()


func _layout_stage() -> void:
	if _stage_clip == null or _stage_pivot == null:
		return
	var sz := _stage_clip.size
	if sz.x < 20.0 or sz.y < 20.0:
		return
	var base_scale := minf((sz.x - 16.0) / 768.0, (sz.y - 12.0) / 960.0)
	var final_scale := base_scale * (1.95 if _zoom_mode else 1.0)
	_stage_pivot.scale = Vector2(final_scale, final_scale)
	if _zoom_mode:
		var target := Vector2(768.0 * _zoom_focus.x, 960.0 * _zoom_focus.y) * final_scale
		_stage_pivot.position = sz * 0.5 - target
	else:
		_stage_pivot.position = (sz - Vector2(768.0, 960.0) * final_scale) * 0.5


func _find_index(arr: Array, key: String, val: String, fallback: int = 0) -> int:
	for i in range(arr.size()):
		if String(arr[i][key]) == val:
			return i
	return fallback


func _select_form(idx: int) -> void:
	_sel_form_idx = clampi(idx, 0, FORMS.size() - 1)
	var f: Dictionary = FORMS[_sel_form_idx]
	_sel_trim_dye_idx = _find_index(DYES, "id", String(f["default_trim"]), 0)
	_sel_pattern_idx = _find_index(PATTERNS, "id", String(f["default_pattern"]), 0)
	_sel_belt_idx = _find_index(BELTS, "id", String(f["default_belt"]), 0)
	_sel_headwear_idx = _find_index(HEADWEARS, "id", String(f["default_headwear"]), 0)
	_sel_xiapei = bool(f["has_xiapei"])
	if not bool(f["allow_badge"]):
		_sel_badge_idx = 0
	_xiapei_chk.set_pressed_no_signal(_sel_xiapei)
	_refresh_state()


func _apply_form_defaults() -> void:
	var f: Dictionary = FORMS[_sel_form_idx]
	var cid := String(f["costume_id"])
	var meta: Dictionary = _tpl_meta_by_id.get(cid, {})
	if meta.has("default_main"):
		_sel_main_dye_idx = _find_index(DYES, "id", String(meta["default_main"]), _sel_main_dye_idx)
	_sel_trim_dye_idx = _find_index(DYES, "id", String(f["default_trim"]), 0)
	_sel_pattern_idx = _find_index(PATTERNS, "id", String(f["default_pattern"]), 0)
	_sel_belt_idx = _find_index(BELTS, "id", String(f["default_belt"]), 0)
	_sel_headwear_idx = _find_index(HEADWEARS, "id", String(f["default_headwear"]), 0)
	_sel_xiapei = bool(f["has_xiapei"])
	_xiapei_chk.set_pressed_no_signal(_sel_xiapei)
	_refresh_state()


func open_for_order(order: Dictionary, inventory: Dictionary, quality_score: float, era_index: int, civilian_bonus: float = 1.0) -> void:
	_order = order.duplicate(true)
	_inventory = inventory.duplicate(true)
	_quality_score = quality_score
	_era_index = era_index
	_civilian_bonus = civilian_bonus
	_zoom_mode = false
	_zoom_btn.text = "细观绣工 2×"
	_style_chip_btn(_zoom_btn, false)

	var is_court := String(_order.get("kind", "civilian")) == "court"
	_title_lbl.text = "【朱批敕令验看 · 御前织造画案】" if is_court else "【民间礼俗定制 · 御前织造画案】"
	_req_lbl.text = String(_order.get("desc", ""))

	# 预选最契合当前订单的形制与配色，方便玩家直接欣赏并微调
	var default_form := String(_order.get("req_form", _order.get("pref_form", "scholar_dao_robe")))
	_sel_form_idx = _find_index(FORMS, "id", default_form, 0)
	var f: Dictionary = FORMS[_sel_form_idx]

	var default_dye := String(_order.get("req_dye", _order.get("pref_dye", "blue")))
	_sel_main_dye_idx = _find_index(DYES, "id", default_dye, 1)
	var default_trim := String(_order.get("pref_trim", String(f["default_trim"])))
	_sel_trim_dye_idx = _find_index(DYES, "id", default_trim, 0)
	var default_pat := String(_order.get("pref_pattern", String(f["default_pattern"])))
	_sel_pattern_idx = _find_index(PATTERNS, "id", default_pat, 0)

	# 预选库存有的最贴近成料
	var pref_fab := String(_order.get("pref_fabric", ""))
	if is_court:
		var req_f: Array = _order.get("req_fabrics", [])
		if not req_f.is_empty():
			pref_fab = String(req_f[0])
	_sel_fabric_idx = _find_index(FABRICS, "id", pref_fab, 0)

	# 补子、腰带、冠帽预选
	var req_b := String(_order.get("req_badge", "none"))
	_sel_badge_idx = 0
	if req_b == "civil":
		_sel_badge_idx = 1
	elif req_b == "military":
		_sel_badge_idx = 3
	elif req_b == "gold":
		_sel_badge_idx = 5

	_sel_belt_idx = _find_index(BELTS, "id", String(f["default_belt"]), 0)
	if req_b == "gold":
		_sel_belt_idx = _find_index(BELTS, "id", "yu_dai", _sel_belt_idx)
	_sel_headwear_idx = _find_index(HEADWEARS, "id", String(f["default_headwear"]), 0)
	_sel_xiapei = bool(f["has_xiapei"])
	_sel_gold = bool(_order.get("req_gold", false)) and int(_inventory.get("gold_thread", 0)) > 0

	_xiapei_chk.set_pressed_no_signal(_sel_xiapei)
	_gold_chk.set_pressed_no_signal(_sel_gold)
	_gold_chk.text = "织入御用金线（库存 %d 轴 · 流光加分）" % int(_inventory.get("gold_thread", 0))

	visible = true
	_fit_to_viewport()
	_refresh_state()
	call_deferred("_layout_stage")


func _current_selection() -> Dictionary:
	var f: Dictionary = FORMS[clampi(_sel_form_idx, 0, FORMS.size() - 1)]
	var fb: Dictionary = FABRICS[clampi(_sel_fabric_idx, 0, FABRICS.size() - 1)]
	var pat: Dictionary = PATTERNS[clampi(_sel_pattern_idx, 0, PATTERNS.size() - 1)]
	var md: Dictionary = DYES[clampi(_sel_main_dye_idx, 0, DYES.size() - 1)]
	var td: Dictionary = DYES[clampi(_sel_trim_dye_idx, 0, DYES.size() - 1)]
	var bg: Dictionary = BADGES[clampi(_sel_badge_idx, 0, BADGES.size() - 1)]
	var bt: Dictionary = BELTS[clampi(_sel_belt_idx, 0, BELTS.size() - 1)]
	var hw: Dictionary = HEADWEARS[clampi(_sel_headwear_idx, 0, HEADWEARS.size() - 1)]
	return {
		"form": String(f["id"]),
		"costume_id": String(f["costume_id"]),
		"form_label": String(f["label"]),
		"fabric": String(fb["id"]),
		"fabric_label": String(fb["label"]),
		"fabric_base": float(fb["base_value"]),
		"pattern": String(pat["id"]),
		"pattern_label": String(pat["label"]),
		"dye": String(md["id"]),
		"dye_label": String(md["label"]),
		"dye_color": md["color"],
		"trim_dye": String(td["id"]),
		"trim_label": String(td["label"]),
		"trim_color": td["color"],
		"badge": String(bg["id"]),
		"badge_art": String(bg["art"]),
		"badge_label": String(bg["label"]),
		"badge_inv_key": String(bg["inv_key"]),
		"belt": String(bt["id"]),
		"belt_label": String(bt["label"]),
		"headwear": String(hw["id"]),
		"headwear_label": String(hw["label"]),
		"xiapei": _sel_xiapei and bool(f["has_xiapei"]),
		"gold": _sel_gold,
	}


func _evaluate() -> Dictionary:
	var sel := _current_selection()
	var is_court := String(_order.get("kind", "civilian")) == "court"
	var fabric_qty := int(_inventory.get(String(sel["fabric"]), 0))
	var badge_key := String(sel["badge_inv_key"])
	var badge_qty := 999 if badge_key.is_empty() else int(_inventory.get(badge_key, 0))
	var gold_qty := int(_inventory.get("gold_thread", 0))

	var missing: Array[String] = []
	if fabric_qty < 1:
		missing.append("缺少所选成料")
	if not badge_key.is_empty() and badge_qty < 1:
		missing.append("缺少对应补子")
	if bool(sel["gold"]) and gold_qty < 1:
		missing.append("缺少金线")

	var eff_quality := _quality_score
	if String(sel["fabric"]) == "gold_brocade":
		eff_quality = minf(100.0, eff_quality + 15.0)
	elif String(sel["fabric"]) == "robe_fabric":
		eff_quality = minf(100.0, eff_quality + 6.0)
	if bool(sel["gold"]):
		eff_quality = minf(100.0, eff_quality + 8.0)
	if String(sel["pattern"]) != "plain":
		eff_quality = minf(100.0, eff_quality + 3.0)

	var err_main := false
	var err_trim := false

	if is_court:
		var errs: Array[String] = []
		if String(sel["form"]) != String(_order.get("req_form", "")):
			errs.append("形制不合《大明会典》敕令规制")
			err_main = true
		var req_fabrics: Array = _order.get("req_fabrics", [])
		if not req_fabrics.is_empty() and not (String(sel["fabric"]) in req_fabrics):
			errs.append("织料等级未达朝廷岁造要求")
			err_main = true
		if not String(_order.get("req_dye", "")).is_empty() and String(sel["dye"]) != String(_order.get("req_dye", "")):
			errs.append("品级正色不符（1-4品绯、5-7品青、8-9品绿）")
			err_main = true
		if String(sel["badge"]) != String(_order.get("req_badge", "none")):
			errs.append("文禽/武兽/织金补子错配或缺失")
			err_trim = true
		if bool(_order.get("req_gold", false)) and not bool(sel["gold"]) and String(sel["fabric"]) != "gold_brocade":
			errs.append("万历大典御用必须织入金线")
			err_main = true
		var q_min := float(_order.get("quality_min", 70.0))
		if eff_quality < q_min:
			errs.append("成布品质 %d 低于门槛 %d（建水车赋能练丝/染坊可提品）" % [roundi(eff_quality), roundi(q_min)])
		return {
			"is_court": true,
			"sel": sel,
			"missing": missing,
			"ritual_errors": errs,
			"error_main": err_main,
			"error_trim": err_trim,
			"effective_quality": eff_quality,
			"payout": float(_order.get("payout", 45.0)),
		}
	else:
		var ritual_block := ""
		var rank := String(_order.get("customer_rank", "commoner"))
		if rank == "commoner" and String(sel["badge"]) != "none":
			ritual_block = "《大明会典》载：庶民百姓禁用文武官补，于礼不合！请取消补子。"
			err_main = true
		elif rank == "lady" and String(sel["badge"]) != "none":
			ritual_block = "《大明会典》载：民间女子常服与昏礼吉服不可僭越配戴文武官补，请改选无补子。"
			err_main = true

		var fit := 0.85
		if String(sel["form"]) == String(_order.get("pref_form", "")):
			fit += 0.35
		if String(sel["dye"]) == String(_order.get("pref_dye", "")):
			fit += 0.25
		if String(sel["fabric"]) == String(_order.get("pref_fabric", "")):
			fit += 0.15
		if String(sel["pattern"]) != "plain":
			fit += 0.08
		if bool(sel["gold"]) and rank == "lady":
			fit += 0.20
		if bool(sel["xiapei"]) and String(sel["form"]) == "lady_wedding":
			fit += 0.12
		fit = clampf(fit, 0.72, 1.75)
		var q_mult := clampf(0.8 + (eff_quality - 50.0) * 0.013, 0.8, 1.48)
		var era_mult := 1.0 + float(_era_index) * 0.12
		var price := roundf(float(sel["fabric_base"]) * fit * q_mult * era_mult * _civilian_bonus)
		return {
			"is_court": false,
			"sel": sel,
			"missing": missing,
			"ritual_block": ritual_block,
			"error_main": err_main,
			"error_trim": err_trim,
			"effective_quality": eff_quality,
			"fit": fit,
			"q_mult": q_mult,
			"payout": price,
		}


func _refresh_state() -> void:
	var ev := _evaluate()
	var sel: Dictionary = ev["sel"]
	var f: Dictionary = FORMS[_sel_form_idx]
	var fb: Dictionary = FABRICS[_sel_fabric_idx]
	var pat: Dictionary = PATTERNS[_sel_pattern_idx]
	var md: Dictionary = DYES[_sel_main_dye_idx]
	var td: Dictionary = DYES[_sel_trim_dye_idx]

	# 1. 更新按钮高亮与可用态
	for i in range(FORMS.size()):
		var fi: Dictionary = FORMS[i]
		var unlocked := int(fi["era_min"]) <= _era_index or String(_order.get("req_form", "")) == String(fi["id"]) or String(_order.get("pref_form", "")) == String(fi["id"])
		var suffix := "" if unlocked else "（未解锁）"
		_form_btns[i].text = String(fi["label"]) + suffix
		_style_chip_btn(_form_btns[i], i == _sel_form_idx, not unlocked)

	for i in range(FABRICS.size()):
		var fbi: Dictionary = FABRICS[i]
		var qty := int(_inventory.get(String(fbi["id"]), 0))
		_fabric_btns[i].text = "%s（库 %d）" % [String(fbi["label"]), qty]
		_style_chip_btn(_fabric_btns[i], i == _sel_fabric_idx)

	for i in range(PATTERNS.size()):
		_style_chip_btn(_pattern_btns[i], i == _sel_pattern_idx)

	for i in range(DYES.size()):
		var col: Color = DYES[i]["color"]
		var main_sel := i == _sel_main_dye_idx
		var trim_sel := i == _sel_trim_dye_idx
		_main_dye_btns[i].add_theme_stylebox_override("normal", _make_box(col, Color("f6d478") if main_sel else Color("6e5d44"), 3 if main_sel else 1, 5, 4, 4))
		_main_dye_btns[i].add_theme_stylebox_override("hover", _make_box(col.lightened(0.08), Color("f6d478"), 2, 5, 4, 4))
		_trim_dye_btns[i].add_theme_stylebox_override("normal", _make_box(col, Color("f6d478") if trim_sel else Color("6e5d44"), 3 if trim_sel else 1, 5, 4, 4))
		_trim_dye_btns[i].add_theme_stylebox_override("hover", _make_box(col.lightened(0.08), Color("f6d478"), 2, 5, 4, 4))

	_dye_note_lbl.text = "主衣身：%s（%s）  |  领缘/下裙：%s（%s）" % [String(md["label"]), String(md["note"]), String(td["label"]), String(td["note"])]

	var allow_badge := bool(f["allow_badge"])
	for i in range(BADGES.size()):
		var bgi: Dictionary = BADGES[i]
		var key := String(bgi["inv_key"])
		var extra := "" if key.is_empty() else " ·库%d" % int(_inventory.get(key, 0))
		_badge_btns[i].text = String(bgi["label"]) + extra
		var dis := (not allow_badge) and i > 0
		_style_chip_btn(_badge_btns[i], i == _sel_badge_idx, dis)

	var allow_belt := bool(f["allow_belt"])
	for i in range(BELTS.size()):
		var dis := (not allow_belt) and i > 0
		_style_chip_btn(_belt_btns[i], i == _sel_belt_idx, dis)

	for i in range(HEADWEARS.size()):
		_style_chip_btn(_headwear_btns[i], i == _sel_headwear_idx)

	_xiapei_chk.visible = bool(f["has_xiapei"])

	# 2. 更新左侧御览样衣画轴与实时 Shader
	_update_garment_stage(sel, f, fb, pat, bool(ev["error_main"]), bool(ev["error_trim"]))

	# 3. 更新铭牌与考据说明
	var parts: Array[String] = [String(sel["dye_label"])]
	if String(sel["pattern"]) != "plain":
		parts.append(String(sel["pattern_label"]))
	if bool(sel["gold"]) or String(sel["fabric"]) == "gold_brocade":
		parts.append("织金妆花")
	var title_str := "%s · %s" % ["".join(parts), String(sel["form_label"])]
	if String(sel["badge"]) != "none":
		title_str += " · " + String(sel["badge_label"])
	if String(sel["belt"]) != "none" and allow_belt:
		title_str += " · " + String(sel["belt_label"])
	if bool(sel["xiapei"]):
		title_str += " · 织金霞帔"
	_caption_title_lbl.text = title_str
	_caption_note_lbl.text = "【考据规制】" + String(f["collar_note"])

	# 4. 更新评定批注与朱印状态
	var lines: Array[String] = []
	lines.append("预计成衣品质：%d 分  |  工艺：%s + %s" % [roundi(float(ev["effective_quality"])), String(sel["fabric_label"]), String(sel["pattern_label"])])
	var missing: Array = ev["missing"]
	if not missing.is_empty():
		lines.append("【库料不足】" + "、".join(missing))

	var ritual_ok := true
	if bool(ev["is_court"]):
		var errs: Array = ev["ritual_errors"]
		if errs.is_empty():
			lines.append("【礼部预核通过】合乎《大明会典》规制！落印可得补助银 %d 两，并大幅提升考成。" % roundi(float(ev["payout"])))
			_eval_lbl.add_theme_color_override("font_color", Color("1f5d3e"))
		else:
			ritual_ok = false
			lines.append("【朱批驳回风险】" + "；".join(errs))
			lines.append("（若强行违制提交，将被礼部驳回并扣除考成 -5！）")
			_eval_lbl.add_theme_color_override("font_color", COL_CINNABAR)
		_submit_btn.disabled = not missing.is_empty()
		_submit_btn.text = "物勒工名 · 落印交旨"
		_seal_lbl.text = "御造\n合礼" if ritual_ok else "违制\n待修"
	else:
		var block := String(ev.get("ritual_block", ""))
		if not block.is_empty():
			ritual_ok = false
			lines.append("【礼法教谕 · 禁止交付】" + block)
			_eval_lbl.add_theme_color_override("font_color", COL_CINNABAR)
			_submit_btn.disabled = true
			_seal_lbl.text = "于礼\n不合"
		else:
			lines.append("礼俗契合 ×%.2f | 品质倍率 ×%.2f  →  预计成交银两：%d 两" % [float(ev["fit"]), float(ev["q_mult"]), roundi(float(ev["payout"]))])
			_eval_lbl.add_theme_color_override("font_color", Color("7a4f14"))
			_submit_btn.disabled = not missing.is_empty()
			_seal_lbl.text = "物勒\n工名"
		_submit_btn.text = "裁绣落印 · 成交收银"

	_seal_panel.add_theme_stylebox_override("panel", _make_box(
		Color(0.64, 0.16, 0.13, 0.92) if ritual_ok else Color(0.45, 0.42, 0.38, 0.78),
		Color("f2d79c") if ritual_ok else Color("bfb7a6"),
		2, 4, 6, 4
	))
	_eval_lbl.text = "\n".join(lines)


func _update_garment_stage(sel: Dictionary, f: Dictionary, fb: Dictionary, pat: Dictionary, err_main: bool, err_trim: bool) -> void:
	var cid := String(sel["costume_id"])
	var meta: Dictionary = _tpl_meta_by_id.get(cid, {})

	var base_tex := _get_tex("templates/%s/base_gray.png" % cid)
	var mask_tex := _get_tex("templates/%s/mask_rgb.png" % cid)
	var ink_tex := _get_tex("templates/%s/ink_lineart.png" % cid)
	var sheen_tex := _get_tex("templates/%s/sheen_ao.png" % cid)
	var pat_tex := _get_tex("patterns/%s.png" % String(sel["pattern"]))

	_garment_rect.texture = base_tex
	_garment_mat.set_shader_parameter("base_gray_tex", base_tex)
	_garment_mat.set_shader_parameter("mask_rgb_tex", mask_tex)
	_garment_mat.set_shader_parameter("ink_lineart_tex", ink_tex)
	_garment_mat.set_shader_parameter("sheen_ao_tex", sheen_tex)
	_garment_mat.set_shader_parameter("pattern_tex", pat_tex)
	_garment_mat.set_shader_parameter("main_color", sel["dye_color"])
	_garment_mat.set_shader_parameter("trim_color", sel["trim_color"])
	_garment_mat.set_shader_parameter("pattern_scale", float(pat["scale"]))
	_garment_mat.set_shader_parameter("pattern_strength", float(pat["strength"]))
	_garment_mat.set_shader_parameter("weave_contrast", float(fb["contrast"]))
	_garment_mat.set_shader_parameter("silk_sheen_strength", float(fb["sheen"]))
	var gold_str := float(fb["gold"])
	if bool(sel["gold"]):
		gold_str = maxf(gold_str, 0.92)
	_garment_mat.set_shader_parameter("gold_thread_strength", gold_str)
	_garment_mat.set_shader_parameter("error_main", 1.0 if err_main else 0.0)
	_garment_mat.set_shader_parameter("error_trim", 1.0 if err_trim else 0.0)

	# 霞帔层
	if bool(sel["xiapei"]) and meta.get("xiapei_rect") != null:
		var xr: Array = meta["xiapei_rect"]
		_xiapei_rect.texture = _get_tex("accessories/xiapei.png")
		_xiapei_rect.position = Vector2(float(xr[0]), float(xr[1]))
		_xiapei_rect.size = Vector2(float(xr[2]), float(xr[3]))
		_xiapei_rect.visible = _xiapei_rect.texture != null
	else:
		_xiapei_rect.visible = false

	# 方补层
	var badge_art := String(sel["badge_art"])
	if not badge_art.is_empty() and bool(f["allow_badge"]) and meta.get("badge_center") != null:
		var bc: Array = meta["badge_center"]
		var bs := float(meta.get("badge_size", 116))
		_badge_rect.texture = _get_tex("badges/%s.png" % badge_art)
		_badge_rect.position = Vector2(float(bc[0]) - bs * 0.5, float(bc[1]) - bs * 0.5)
		_badge_rect.size = Vector2(bs, bs)
		_badge_rect.visible = _badge_rect.texture != null
	else:
		_badge_rect.visible = false

	# 革带层
	var belt_id := String(sel["belt"])
	if belt_id != "none" and bool(f["allow_belt"]) and meta.get("belt_center") != null:
		var bt_tex := _get_tex("belts/%s.png" % belt_id)
		if bt_tex != null:
			var lc: Array = meta["belt_center"]
			var bw := float(meta.get("belt_width", 230))
			var ratio := float(bt_tex.get_height()) / maxf(1.0, float(bt_tex.get_width()))
			var bh := bw * ratio
			_belt_rect.texture = bt_tex
			_belt_rect.position = Vector2(float(lc[0]) - bw * 0.5, float(lc[1]) - bh * 0.5)
			_belt_rect.size = Vector2(bw, bh)
			_belt_rect.visible = true
		else:
			_belt_rect.visible = false
	else:
		_belt_rect.visible = false

	# 冠帽层
	var hw_id := String(sel["headwear"])
	if hw_id != "none":
		var hw_tex := _get_tex("headwear/%s.png" % hw_id)
		if hw_tex != null:
			var hc: Array = meta.get("headwear_center", [384, 122])
			var target_w := 248.0 if hw_id == "fengguan" else (210.0 if hw_id == "wushamao" else 135.0)
			var th := target_w * float(hw_tex.get_height()) / maxf(1.0, float(hw_tex.get_width()))
			var y_pos := maxf(6.0, float(hc[1]) - th * 0.72)
			_headwear_rect.texture = hw_tex
			_headwear_rect.position = Vector2(float(hc[0]) - target_w * 0.5, y_pos)
			_headwear_rect.size = Vector2(target_w, th)
			_headwear_rect.visible = true
		else:
			_headwear_rect.visible = false
	else:
		_headwear_rect.visible = false


func _on_submit_pressed() -> void:
	var ev := _evaluate()
	var missing: Array = ev["missing"]
	if not missing.is_empty():
		return
	if bool(ev["is_court"]):
		var errs: Array = ev["ritual_errors"]
		if not errs.is_empty():
			rejected_ritual.emit("礼部驳回：" + errs[0], 5.0)
			return
	else:
		if not String(ev.get("ritual_block", "")).is_empty():
			return
	visible = false
	submitted.emit({
		"order": _order,
		"selection": ev["sel"],
		"payout": float(ev["payout"]),
		"quality": float(ev["effective_quality"]),
		"is_court": bool(ev["is_court"]),
	})
