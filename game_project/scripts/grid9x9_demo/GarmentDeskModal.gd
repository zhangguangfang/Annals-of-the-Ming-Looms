extends Control
class_name GarmentDeskModal

signal submitted(result: Dictionary)
signal rejected_ritual(reason: String, penalty_exam: float)
signal closed
signal locate_material(key: String)
signal archive_requested(form_id: String)

const BROCADE_SHADER := preload("res://scripts/grid9x9_demo/GarmentBrocade.gdshader")
const FABRIC_SHADER := preload("res://scripts/grid9x9_demo/FabricSwatch.gdshader")
const FabricSpec := preload("res://scripts/grid9x9_demo/FabricSpec.gd")
const CivilianMarketEngine := preload("res://scripts/grid9x9_demo/CivilianMarketEngine.gd")
const CustomerLetter := preload("res://scripts/grid9x9_demo/CustomerLetter.gd")
const LANDSCAPE := preload("res://assets/costumes/shanshui.png")
const SILK_SAMPLE := preload("res://scripts/grid9x9_demo/SilkSample.gdshader")
const COSTUME_ROOT := "res://assets/costumes/"

const FORMS := [
	{
		"id": "civil_round_collar",
		"costume_id": "costume_yuanling_bufu",
		"category": "robe",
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
		"collar_note": "长袍 · 圆领右衽暗扣，内露素白中衣交领护领，前胸整块无缝明代方补。",
	},
	{
		"id": "scholar_dao_robe",
		"costume_id": "costume_daopao",
		"category": "robe",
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
		"collar_note": "长袍 · 正统交领右衽（小写 y 形），宽大广袖配素雅缘边，端方儒雅。",
	},
	{
		"id": "military_yesa",
		"costume_id": "costume_yisao",
		"category": "robe",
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
		"collar_note": "长袍 · 上身交领右衽，下接细密马面褶裙、膝襕与裙襕；平直明代袖口。",
	},
	{
		"id": "military_padded",
		"costume_id": "costume_zhanpao",
		"category": "short_jacket",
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
		"collar_note": "短衣 · 弘治年间短身絮棉菱格绗缝胖袄，交领右衽，便于骑射御寒。",
	},
	{
		"id": "lady_wedding",
		"costume_id": "costume_nvzi_lifu",
		"category": "skirt_set",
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
		"collar_note": "裙子 · 立领素白内袄与马面裙打底，外罩对襟阔大袖衫，配点翠凤冠霞帔。",
	},
	{
		"costume_id": "costume_duanhe",
		"category": "short_jacket",
		"default_trim": "black",
		"default_pattern": "plain",
		"default_belt": "none",
		"default_headwear": "none",
		"has_xiapei": false,
		"era_min": 0,
		"collar_note": "短衣 · 粗布交领，窄袖束腰，衣裤缀补。",
		"id": "farmer_duanhe",
		"short": "农户短褐",
		"label": "农户短褐",
		"allow_badge": false,
		"allow_belt": false,
		"allow_hat": false,
	},
	{
		"costume_id": "costume_aoqun",
		"category": "skirt_set",
		"default_trim": "brown",
		"default_pattern": "plain",
		"default_belt": "none",
		"default_headwear": "none",
		"has_xiapei": false,
		"era_min": 0,
		"collar_note": "裙子 · 交领短袄，下配素色百褶裙。",
		"id": "common_aoqun",
		"short": "民间袄裙",
		"label": "民间袄裙",
		"allow_badge": false,
		"allow_belt": false,
		"allow_hat": false,
	},
	{
		"costume_id": "costume_zhishen",
		"category": "robe",
		"default_trim": "brown",
		"default_pattern": "plain",
		"default_belt": "none",
		"default_headwear": "none",
		"has_xiapei": false,
		"era_min": 0,
		"collar_note": "长袍 · 交领长身，宽袖束带，绸面素净。",
		"id": "merchant_zhishen",
		"short": "商贾直身",
		"label": "商贾直身",
		"allow_badge": false,
		"allow_belt": false,
		"allow_hat": false,
	},
	{
		"costume_id": "costume_gongjiang",
		"category": "short_jacket",
		"default_trim": "brown",
		"default_pattern": "plain",
		"default_belt": "none",
		"default_headwear": "none",
		"has_xiapei": false,
		"era_min": 0,
		"collar_note": "短衣 · 窄袖挽口，腰系护衣围裙。",
		"id": "artisan_workwear",
		"short": "作坊匠衣",
		"label": "作坊匠衣",
		"allow_badge": false,
		"allow_belt": false,
		"allow_hat": false,
	},
	{
		"costume_id": "costume_dongmianao",
		"category": "short_jacket",
		"default_trim": "black",
		"default_pattern": "plain",
		"default_belt": "none",
		"default_headwear": "none",
		"has_xiapei": false,
		"era_min": 0,
		"collar_note": "短衣 · 明代民间过冬絮棉交领长袄，滚厚暖绒缘边，配宽厚棉裤。",
		"id": "winter_cotton_ao",
		"short": "冬季棉袄",
		"label": "冬季棉袄",
		"allow_badge": false,
		"allow_belt": false,
		"allow_hat": false,
	},
	{
		"costume_id": "costume_lanshan",
		"category": "robe",
		"default_trim": "black",
		"default_pattern": "cloud",
		"default_belt": "su_dai",
		"default_headwear": "pingdingjin",
		"has_xiapei": false,
		"era_min": 0,
		"collar_note": "长袍 · 明代生员举人科举礼服：圆领右衽宽袖，黑缘横襕。",
		"id": "scholar_lanshan",
		"short": "举人襕衫",
		"label": "举人襕衫",
		"allow_badge": false,
		"allow_belt": true,
		"allow_hat": true,
	},
	{
		"costume_id": "costume_bijia_jifu",
		"category": "skirt_set",
		"default_trim": "green",
		"default_pattern": "small_lotus",
		"default_belt": "none",
		"default_headwear": "none",
		"has_xiapei": false,
		"era_min": 1,
		"collar_note": "裙子 · 对襟无袖长比甲配金属小对扣，内穿交领长袄与百褶马面裙。",
		"id": "lady_bijia_jifu",
		"short": "命妇比甲",
		"label": "命妇比甲吉服",
		"allow_badge": false,
		"allow_belt": false,
		"allow_hat": false,
	},
	{
		"costume_id": "costume_cifu_feiyu",
		"category": "robe",
		"default_trim": "blue",
		"default_pattern": "sea_cliff",
		"default_belt": "yu_dai",
		"default_headwear": "wushamao",
		"has_xiapei": false,
		"era_min": 2,
		"collar_note": "长袍 · 功臣特赐高规格过肩袍：交领右衽配四合如意云肩与通袖膝襕。",
		"id": "imperial_feiyu_robe",
		"short": "过肩赐服",
		"label": "过肩通袖赐服",
		"allow_badge": false,
		"allow_belt": true,
		"allow_hat": true,
	},
]

const FABRICS := [
	{"id": "plain_cloth", "label": "素棉麻布", "base_value": 14.0, "sheen": 0.14, "contrast": 1.12, "gold": 0.0},
	{"id": "colored_cloth", "label": "草木彩布", "base_value": 22.0, "sheen": 0.34, "contrast": 1.0, "gold": 0.0},
	{"id": "robe_fabric", "label": "官用袍料", "base_value": 34.0, "sheen": 0.50, "contrast": 1.0, "gold": 0.14},
	{"id": "gold_brocade", "label": "织金妆花袍料", "base_value": 64.0, "sheen": 0.68, "contrast": 1.04, "gold": 0.85},
]

const PATTERNS := [
	{"id": "plain", "label": "无提花", "strength": 0.0, "scale": 4.0},
	{"id": "cloud", "label": "四合如意云", "strength": 0.46, "scale": 4.2},
	{"id": "small_lotus", "label": "缠枝宝相莲", "strength": 0.44, "scale": 4.2},
	{"id": "branch_flower", "label": "折枝四季花", "strength": 0.46, "scale": 3.8},
	{"id": "sea_cliff", "label": "海水江崖纹", "strength": 0.48, "scale": 4.4},
]

# 严格 7 色：素色、绯、青、绿、玄、深紫（替换藕荷淡紫）、褐色
const DYES := [
	{"id": "plain", "label": "素色", "full": "素色（无色）", "note": "本色素白，未施草木染", "color": Color("ebe3d0")},
	{"id": "crimson", "label": "绯", "full": "茜草绯红", "note": "1–4品正色 / 昏礼吉服", "color": Color("a6362e")},
	{"id": "blue", "label": "青", "full": "蓼蓝官青", "note": "5–7品正色 / 士人道袍", "color": Color("2e5874")},
	{"id": "green", "label": "绿", "full": "槐蓝官绿", "note": "8–9品正色 / 雅致裙襕", "color": Color("3a6c4f")},
	{"id": "black", "label": "玄", "full": "橡碗玄黑", "note": "军袍仪仗 / 沉稳缘边", "color": Color("2a2d34")},
	{"id": "deep_purple", "label": "深紫", "full": "紫草深紫", "note": "明代深沉绛紫，端庄贵气", "color": Color("4a2648")},
	{"id": "brown", "label": "褐色", "full": "沉香古褐", "note": "民间常服 / 农工耐污古褐", "color": Color("76563e")},
]

const BADGES := [
	{"id": "none", "art": "", "label": "无补子", "sub": "民间/士人/军士", "inv_key": ""},
	{"id": "civil", "art": "wen_kongque", "label": "三品·孔雀", "sub": "文官补子", "inv_key": "badge"},
	{"id": "civil", "art": "wen_baixian", "label": "五品·素雅白鹇", "sub": "文官补子", "inv_key": "badge"},
	{"id": "military", "art": "wu_hubao", "label": "三四品·朱红虎豹", "sub": "武官补子", "inv_key": "badge"},
	{"id": "military", "art": "wu_qilin", "label": "公侯·麒麟", "sub": "武官补子", "inv_key": "badge"},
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

const BOOK_SIZE := Vector2(1500, 840)
# 在所有其他工艺之前，先进行「布料」五维定样（材质→织法→提花→染色→绣花）！
const TAB_NAMES := ["布料", "版型", "缘色", "纹绣", "冠饰"]

const BADGE_CELLS := {
	"wen_kongque": Vector2i(0, 0), "wen_baixian": Vector2i(1, 0),
	"wu_qilin": Vector2i(0, 1), "wu_hubao": Vector2i(1, 1),
}

var _manifest: Dictionary = {}
var _tpl_meta_by_id: Dictionary = {}
var _tex_cache: Dictionary = {}

var _order: Dictionary = {}
const BatchPlan := preload("res://scripts/grid9x9_demo/BatchPlan.gd")
var _batch := false
var _mode := 0
var _inventory: Dictionary = {}
var _quality_score := 65.0
var _era_index := 0
var _civilian_bonus := 1.0
var _is_fabric_order := false

# === 五维布料选中状态（严格顺序：材质 → 织法 → 提花 → 染色 → 绣花） ===
var _sel_material_idx := 0
var _sel_weave_idx := 0
var _sel_jacquard_idx := 0
var _sel_main_dye_idx := 0
var _sel_embroidery_idx := 0

# === 成衣工艺选中状态 ===
var _sel_form_cat := "all"
var _sel_form_idx := 0
var _sel_trim_dye_idx := 0
var _sel_badge_idx := 0
var _sel_belt_idx := 0
var _sel_headwear_idx := 0
var _sel_xiapei := false
var _sel_gold := false
var _zoom_mode := false
var _zoom_focus := Vector2(0.5, 0.34)

# 两段式布料 SubViewport（第一段生成布料纹理，直接供第二段成衣 Shader 采样！）
var _fabric_vp: SubViewport
var _fabric_vp_rect: ColorRect
var _fabric_vp_mat: ShaderMaterial

# UI 节点
var _book: Control
var _accent := COL_CARD_ACTIVE
var _pages: Array[Control] = []
var _tabs: Array[Button] = []
var _page := 0
var _has_accessories := true
var _resolve: Button
var _price: Label
var _quality: Label
var _heading: Label
var _client: Label
var _note: Label
var _body_font := preload("res://assets/fonts/MingKai.tres")
var _serif := _body_font

var _title_lbl: Label
var _req_lbl: Label
var _req_fabric_card: PanelContainer
var _req_fabric_swatch: ColorRect
var _req_fabric_mat: ShaderMaterial
var _req_tip_lbl: Label
var _blind_toggle_btn: Button
var _garment_blind := false
var _blind_rejected_msg := ""
var _blind_last_checked_sig := ""
var _stage_clip: Control
var _stage_pivot: Control
var _garment_rect: TextureRect
var _garment_mat: ShaderMaterial
var _bolt_rect: ColorRect
var _bolt_mat: ShaderMaterial
var _bolt_frame_rect: TextureRect
var _xiapei_rect: TextureRect
var _badge_rect: TextureRect
var _belt_rect: TextureRect
var _headwear_rect: TextureRect
var _fabric_preview_box: Button
var _cloth_sheet := Panel.new()
var _cloth_mat := ShaderMaterial.new()
var _cloth_name: Label
var _cloth_note: Label
var _sample_compare_sheet := Panel.new()
var _sample_ref_mat := ShaderMaterial.new()
var _sample_cur_mat := ShaderMaterial.new()
var _sample_light_lbl: Label
var _sample_auto_btn: Button
var _sample_auto_light := true
var _sample_light_phase := 0.0
var _seal_panel: PanelContainer
var _archive_help := TextureButton.new()
var _seal_lbl: Label
var _zoom_btn: Button
var _caption_title_lbl: Label
var _caption_note_lbl: Label

# 五维布料控件（第 0 页：布料前置定样）
var _mat_btns: Array[Button] = []
var _weave_btns: Array[Button] = []
var _jacq_btns: Array[Button] = []
var _fabric_dye_btns: Array[Button] = []
var _emb_btns: Array[Button] = []
var _fabric_rule_lbl: Label
var _fabric_stock_lbl: Label
var _gold_chk: CheckBox

# 版型与其余工艺控件
var _form_cat_btns: Array[Button] = []
var _form_btns: Array[Button] = []
var _form_canvas: Control
var _form_scroll: ScrollContainer
var _main_dye_btns: Array[Button] = []
var _trim_dye_btns: Array[Button] = []
var _pattern_btns: Array[Button] = []
var _emb_detail_btns: Array[Button] = []
var _badge_btns: Array[Button] = []
var _belt_btns: Array[Button] = []
var _headwear_btns: Array[Button] = []
var _xiapei_chk: CheckBox
var _dye_note_lbl: Label
var _eval_lbl: Label
var _submit_btn: Button

var _motion := {}
var _hoop := preload("res://scripts/grid9x9_demo/EmbroideryHoop.gd").new()
var _receipt: Control
var _receipt_art: Control
var _letter_title: Label
var _letter_quote: Label
var _letter_amount: Label
var _letter_detail: Label
var _receipt_text: Label
var _stamp: PanelContainer
var _stamp_text: Label
var _pattern_swatches: Array[ShaderMaterial] = []


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_manifest()
	_build_fabric_viewport()
	_build_ui()
	get_viewport().size_changed.connect(_fit_to_viewport)
	call_deferred("_fit_to_viewport")


func _fit_to_viewport() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _book != null:
		var ratio := minf(size.x / BOOK_SIZE.x, size.y / BOOK_SIZE.y) * 0.975
		_book.scale = Vector2.ONE * ratio
		_book.position = (size - BOOK_SIZE * ratio) / 2.0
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


func _build_fabric_viewport() -> void:
	# 第一段布料生成器：在 512x512 SubViewport 中实时合成当前五维布料图片
	_fabric_vp = SubViewport.new()
	_fabric_vp.size = Vector2i(512, 512)
	_fabric_vp.transparent_bg = false
	_fabric_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_fabric_vp.disable_3d = true
	add_child(_fabric_vp)

	_fabric_vp_rect = ColorRect.new()
	_fabric_vp_rect.position = Vector2.ZERO
	_fabric_vp_rect.size = Vector2(512, 512)
	_fabric_vp_mat = ShaderMaterial.new()
	_fabric_vp_mat.shader = FABRIC_SHADER
	_fabric_vp_mat.set_shader_parameter("tile", true)
	_fabric_vp_mat.set_shader_parameter("use_bolt_mask", 0.0)
	_fabric_vp_mat.set_shader_parameter("dye_fill", 1.0)
	_fabric_vp_rect.material = _fabric_vp_mat
	_fabric_vp.add_child(_fabric_vp_rect)


func _badge_texture(art: String) -> Texture2D:
	if not BADGE_CELLS.has(art):
		return _get_tex("badges/%s.png" % art)
	var key := "embroidered/" + art
	if not _tex_cache.has(key):
		var atlas := _get_tex("badges/embroidered_atlas.png")
		if atlas == null:
			return null
		var sprite := AtlasTexture.new()
		sprite.atlas = atlas
		sprite.region = Rect2(Vector2(BADGE_CELLS[art]) * atlas.get_size() * 0.5, atlas.get_size() * 0.5)
		sprite.filter_clip = true
		_tex_cache[key] = sprite
	return _tex_cache[key]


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


func _put(parent: Control, node: Control, x: float, y: float, w: float, h: float) -> void:
	parent.add_child(node)
	node.position = Vector2(x, y)
	node.size = Vector2(w, h)


func _label(parent: Control, txt: String, r: Rect2, px: int, col: Color, display := false) -> Label:
	var l := Label.new()
	l.text = txt
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_font_override("font", _serif if display else _body_font)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	_put(parent, l, r.position.x, r.position.y, r.size.x, r.size.y)
	return l


func _button(parent: Control, txt: String, r: Rect2, action: Callable, px := 18) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_override("font", _body_font)
	b.focus_mode = FOCUS_NONE
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", px)
	b.pressed.connect(action)
	_style_chip_btn(b, false)
	_put(parent, b, r.position.x, r.position.y, r.size.x, r.size.y)
	return b


func _style_chip_btn(b: Button, selected: bool, locked := false) -> void:
	b.disabled = locked
	var fg := COL_PAPER if selected else COL_INK
	var bg := _accent if selected else Color("faf5e8")
	b.add_theme_stylebox_override("normal", _make_box(bg, _accent if selected else COL_BORDER, 1, 2, 6, 3))
	b.add_theme_stylebox_override("hover", _make_box(_accent.lightened(0.08), COL_GOLD, 1, 2, 6, 3))
	b.add_theme_stylebox_override("pressed", _make_box(_accent.darkened(0.12), COL_GOLD, 1, 2, 6, 3))
	b.add_theme_stylebox_override("disabled", _make_box(Color("e8e1d3"), Color("d4c9b6"), 1, 2, 6, 3))
	if b.has_meta("sample_h"):
		for state in ["normal", "pressed", "hover", "disabled"]:
			b.get_theme_stylebox(state).content_margin_top = b.get_meta("sample_h") + 6
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", COL_PAPER)
	b.add_theme_color_override("font_pressed_color", COL_PAPER)
	b.add_theme_color_override("font_disabled_color", Color("574f44"))


func _tab_locked(idx: int) -> bool:
	if _is_fabric_order and idx in [1, 4]:
		return true
	if idx == 4 and not _has_accessories:
		return true
	return false


func _switch_page(idx: int) -> void:
	if _tab_locked(idx):
		idx = 0
	if _page != idx:
		_pages[_page].modulate.a = 1.0
		_pages[_page].position.y = 232
	if visible and _page != idx:
		var page := _pages[idx]
		var t := _animate("page").set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(page, "position:y", 232.0, 0.18).from(242.0)
		t.tween_property(page, "modulate:a", 1.0, 0.18).from(0.45)
	if idx != _page:
		_cloth_sheet.hide()
		_sample_compare_sheet.hide()
		_hoop.stop()
		if idx == 4 and visible and not _is_fabric_order:
			_preview_badge()
	_page = idx
	for i in range(_pages.size()):
		_pages[i].visible = i == idx
		_style_chip_btn(_tabs[i], i == idx, _tab_locked(i))
	_heading.text = ["一 · 布料定样", "二 · 裁定版型", "三 · 草木点染", "四 · 提花与绣花", "五 · 冠带与补子"][idx]


func _animate(key: String) -> Tween:
	if _motion.has(key):
		_motion[key].kill()
	var t := create_tween()
	_motion[key] = t
	return t


func _sweep(key: String, duration: float) -> void:
	var parameter := "shader_parameter/" + key
	if _is_fabric_order:
		_bolt_mat.set(parameter, 0.0)
		_animate(key).tween_property(_bolt_mat, parameter, 1.0, duration)
	else:
		_garment_mat.set(parameter, 0.0)
		_animate(key).tween_property(_garment_mat, parameter, 1.0, duration)


func _show_garment() -> void:
	var t := _animate("wear").set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(_stage_pivot, "modulate:a", 1.0, 0.26).from(0.42)
	_sweep("glint", 0.48)


func _sample(b: Button, group: String, idx: int, item: Dictionary) -> void:
	var strip := ColorRect.new()
	var strip_h := b.size.y - 36
	_put(b, strip, 5, 5, b.size.x - 10, strip_h)
	strip.mouse_filter = MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	strip.material = mat
	mat.shader = SILK_SAMPLE
	mat.set_shader_parameter("dimensions", strip.size)
	match group:
		"pattern":
			mat.set_shader_parameter("motif", _get_tex("patterns/%s.png" % item["id"]))
			mat.set_shader_parameter("print_strength", 0.16 if idx == 0 else 0.86)
			_pattern_swatches.append(mat)
		_:
			mat.set_shader_parameter("tint", item["color"])
	b.mouse_entered.connect(func(): mat.set_shader_parameter("highlight", 1.0))
	b.mouse_exited.connect(func(): mat.set_shader_parameter("highlight", 0.0))
	b.set_meta("sample_h", strip_h)
	_style_chip_btn(b, false)


func _draw_receipt() -> void:
	var paper := Rect2(264, 183, 972, 474)
	_receipt.draw_rect(Rect2(0, 0, 1500, 840), Color("101a1baf"))
	_receipt.draw_rect(Rect2(271, 192, 972, 474), Color("100c0866"))
	_receipt.draw_rect(paper, Color("faf1db"))
	_receipt.draw_texture_rect(LANDSCAPE, Rect2(276, 195, 313, 450), false, Color(1, 1, 1, 0.62))
	_receipt.draw_rect(paper.grow(-8), COL_GOLD, false, 2)
	_receipt.draw_rect(paper.grow(-12), COL_BORDER, false, 1)
	_receipt.draw_line(Vector2(589, 196), Vector2(589, 644), COL_GOLD, 2)
	for y in [283, 462]:
		_receipt.draw_line(Vector2(628, y), Vector2(1179, y), COL_BORDER)
	_receipt.draw_arc(Vector2(432, 400), 139, 0, TAU, 144, Color("af873fba"), 1.5, true)


func _build_receipt() -> void:
	_receipt = Control.new()
	_put(_book, _receipt, 0, 0, 1500, 840)
	_receipt.hide()
	_receipt.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_receipt.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_receipt.accept_event()
			_finish_receipt()
	)
	_receipt.draw.connect(_draw_receipt)
	_receipt_art = Control.new()
	_receipt_art.mouse_filter = MOUSE_FILTER_IGNORE
	_put(_receipt, _receipt_art, 283, 212, 768, 960)
	_receipt_art.scale = Vector2.ONE * 0.388
	_receipt_text = _label(_receipt, "", Rect2(282, 585, 300, 44), 22, COL_INK, true)
	_receipt_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_letter_title = _label(_receipt, "", Rect2(626, 211, 567, 60), 30, COL_INK, true)
	_letter_quote = _label(_receipt, "", Rect2(629, 289, 548, 163), 23, COL_INK, true)
	_letter_quote.add_theme_constant_override("line_spacing", 8)
	_letter_amount = _label(_receipt, "", Rect2(627, 478, 410, 57), 32, COL_CINNABAR, true)
	_letter_detail = _label(_receipt, "", Rect2(630, 535, 429, 39), 18, COL_SUBINK)
	_label(_receipt, "轻点收笺", Rect2(629, 590, 200, 36), 17, Color("7e643b"))
	_stamp = PanelContainer.new()
	_put(_receipt, _stamp, 1064, 489, 121, 121)
	_stamp.mouse_filter = MOUSE_FILTER_IGNORE
	_stamp.pivot_offset = Vector2(60, 60)
	_stamp.rotation = -0.10
	_stamp.add_theme_stylebox_override("panel", _make_box(Color("a32f1e"), Color("802218"), 3, 8, 6, 2))
	_stamp.draw.connect(func():
		_stamp.draw_rect(Rect2(6, 6, 109, 109), Color("f4c6a6"), false, 1.65)
	)
	_stamp_text = Label.new()
	_stamp_text.mouse_filter = MOUSE_FILTER_IGNORE
	_stamp_text.add_theme_font_override("font", _serif)
	_stamp_text.add_theme_font_size_override("font_size", 46)
	_stamp_text.add_theme_color_override("font_color", Color("ffefd1"))
	_stamp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp.add_child(_stamp_text)


func _finish_receipt() -> void:
	_receipt.hide()
	hide()


func _preference(options: Array, key: String) -> String:
	var val := String(_order.get("pref_" + key, ""))
	if key == "dye":
		val = FabricSpec.normalize_dye_id(val)
	var idx := _find_index(options, "id", val, -1)
	return String(options[idx]["label"]) if idx >= 0 else ""


func _show_receipt(ev: Dictionary) -> void:
	var court := bool(ev["is_court"])
	var is_fab := bool(ev["is_fabric_order"])
	var sel: Dictionary = ev["sel"]
	for key in ["dye_fill", "glint"]:
		if _motion.has(key):
			_motion[key].kill()
		_garment_mat.set_shader_parameter(key, 1.0)
		_bolt_mat.set_shader_parameter(key, 1.0)
	for old in _receipt_art.get_children():
		_receipt_art.remove_child(old)
		old.queue_free()
	for layer in _stage_pivot.get_children():
		if (layer is TextureRect or layer is ColorRect) and layer.visible:
			var copy := layer.duplicate(0) as Control
			copy.material = layer.material
			_receipt_art.add_child(copy)
	_receipt_text.text = _caption_title_lbl.text
	_letter_title.add_theme_color_override("font_color", _accent)
	var quality := roundi(ev["effective_quality"])
	if court and is_fab:
		_letter_title.text = "礼部验布牒   ·   " + String(_order.get("title", "官府布料敕令")).get_slice("·", 0).strip_edges()
		_letter_quote.text = "官造匹料【%s】已验讫：材质、织法、提花、染色与绣花俱合敕令，准予入库。" % String(sel["fabric_tags"])
		_letter_amount.text = "奉旨验布"
		_letter_detail.text = "布料品质  %d    /    %s" % [quality, String(sel["fabric_label"])]
	elif court:
		_letter_title.text = "礼部验牒   ·   " + String(_order.get("title", "朝廷敕令")).get_slice("·", 0).strip_edges()
		_letter_quote.text = "%s，裁用【%s】。布料、版型与礼制章纹俱合来样，准予入库。" % [sel["form_label"], sel["fabric_tags"]]
		_letter_amount.text = "奉旨验收"
		_letter_detail.text = "成衣品质  %d    /    %s" % [quality, sel["badge_label"]]
	else:
		var customer := String(_order.get("title", "坊间客人")).get_slice("·", 0).strip_edges()
		_letter_title.text = customer + "   ·   回笺"
		_letter_quote.text = CustomerLetter.compose(_order, ev["matches"], {
			"form": _preference(FORMS, "form"), "dye": _preference(DYES, "dye"),
			"fabric": _preference(FABRICS, "fabric"), "pattern": _preference(PATTERNS, "pattern")
		}, ev["breakdown"])
		_letter_amount.text = "成交  %d 两" % roundi(ev["payout"] * float(_order.get("_sale_multiplier", 1.0)))
		_letter_detail.text = "客意契合 ×%.2f    /    成衣品质 %d" % [ev["fit"], quality]
	_stamp_text.text = "奉旨\n验收" if court else "银货\n两讫"
	_receipt.show()
	_stamp.scale = Vector2.ONE * 1.65
	_stamp.modulate.a = 0
	var t := _animate("receipt")
	t.tween_property(_receipt, "modulate:a", 1.0, 0.17).from(0.0)
	t.tween_property(_stamp, "scale", Vector2.ONE * 0.94, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_stamp, "modulate:a", 1.0, 0.14)
	t.tween_property(_stamp, "scale", Vector2.ONE, 0.08)
	t.tween_interval(4.7)
	t.tween_property(_receipt, "modulate:a", 0.0, 0.15)
	t.tween_callback(_finish_receipt)


func _preview_badge() -> void:
	_hoop.play(_badge_rect, BADGES[_sel_badge_idx]["label"])


func _enforce_fabric_constraints() -> void:
	var spec := FabricSpec.normalize({
		"material": String(FabricSpec.MATERIALS[_sel_material_idx]["id"]),
		"weave": String(FabricSpec.WEAVES[_sel_weave_idx]["id"]),
		"jacquard": String(FabricSpec.JACQUARDS[_sel_jacquard_idx]["id"]),
		"dye": String(DYES[_sel_main_dye_idx]["id"]),
		"embroidery": String(FabricSpec.EMBROIDERIES[_sel_embroidery_idx]["id"]),
	})
	_sel_material_idx = FabricSpec.find_index(FabricSpec.MATERIALS, spec["material"], 0)
	_sel_weave_idx = FabricSpec.find_index(FabricSpec.WEAVES, spec["weave"], 0)
	_sel_jacquard_idx = FabricSpec.find_index(FabricSpec.JACQUARDS, spec["jacquard"], 0)
	_sel_main_dye_idx = FabricSpec.find_index(DYES, spec["dye"], 0)
	_sel_embroidery_idx = FabricSpec.find_index(FabricSpec.EMBROIDERIES, spec["embroidery"], 0)


func _choose(group: String, idx: int) -> void:
	var last_main: Color = DYES[_sel_main_dye_idx]["color"]
	var last_trim: Color = DYES[_sel_trim_dye_idx]["color"]
	match group:
		"material":
			_sel_material_idx = clampi(idx, 0, FabricSpec.MATERIALS.size() - 1)
			_enforce_fabric_constraints()
		"weave":
			var mat_id := String(FabricSpec.MATERIALS[_sel_material_idx]["id"])
			var wv_id := String(FabricSpec.WEAVES[clampi(idx, 0, FabricSpec.WEAVES.size() - 1)]["id"])
			if not FabricSpec.is_weave_allowed(mat_id, wv_id):
				return
			_sel_weave_idx = clampi(idx, 0, FabricSpec.WEAVES.size() - 1)
			_enforce_fabric_constraints()
		"jacquard", "pattern":
			var mat_id := String(FabricSpec.MATERIALS[_sel_material_idx]["id"])
			var wv_id := String(FabricSpec.WEAVES[_sel_weave_idx]["id"])
			var jq_id := String(FabricSpec.JACQUARDS[clampi(idx, 0, FabricSpec.JACQUARDS.size() - 1)]["id"])
			if not FabricSpec.is_jacquard_allowed(mat_id, wv_id, jq_id):
				return
			_sel_jacquard_idx = clampi(idx, 0, FabricSpec.JACQUARDS.size() - 1)
		"embroidery":
			_sel_embroidery_idx = clampi(idx, 0, FabricSpec.EMBROIDERIES.size() - 1)
		"form_cat":
			_sel_form_cat = String(FabricSpec.FORM_CATEGORIES[clampi(idx, 0, FabricSpec.FORM_CATEGORIES.size() - 1)]["id"])
			_relayout_form_buttons()
			_refresh_state()
			return
		"form":
			_select_form(idx)
			_show_garment()
			return
		"badge":
			_sel_badge_idx = idx
		"belt":
			_sel_belt_idx = idx
		"hat":
			_sel_headwear_idx = idx
		"main":
			_sel_main_dye_idx = clampi(idx, 0, DYES.size() - 1)
		"trim":
			_sel_trim_dye_idx = clampi(idx, 0, DYES.size() - 1)
	_refresh_state()
	if group == "badge" and not _is_fabric_order:
		_preview_badge()
	elif group in ["main", "trim"]:
		_garment_mat.set_shader_parameter("last_main", last_main)
		_garment_mat.set_shader_parameter("last_trim", last_trim)
		_bolt_mat.set_shader_parameter("last_dye_color", last_main)
		_sweep("dye_fill", 0.42)
	elif group in ["material", "weave", "jacquard", "pattern", "embroidery"]:
		_sweep("glint", 0.50)


func _relayout_form_buttons() -> void:
	if _form_canvas == null or _form_btns.is_empty():
		return
	var columns := 3
	var total_w := 446.0
	var w := (total_w + 10.0) / columns - 10.0
	var h := 136.0
	var visible_idx := 0
	for i in range(FORMS.size()):
		var f: Dictionary = FORMS[i]
		var show_it := (_sel_form_cat == "all") or (String(f.get("category", "robe")) == _sel_form_cat)
		_form_btns[i].visible = show_it
		if show_it:
			var col := visible_idx % columns
			var row := int(floorf(float(visible_idx) / float(columns)))
			_form_btns[i].position = Vector2(col * (w + 10.0), row * (h + 10.0))
			_form_btns[i].size = Vector2(w, h)
			visible_idx += 1
	var rows := maxi(1, ceili(float(visible_idx) / float(columns)))
	_form_canvas.custom_minimum_size = Vector2(total_w, float(rows) * (h + 10.0))


func _tiles(page: int, group: String, data: Array, columns: int, y: int, h: int, px := 18) -> Array[Button]:
	var out: Array[Button] = []
	var host: Control = _pages[page]
	var total_w := 460.0
	if group == "form":
		var sc := ScrollContainer.new()
		_form_scroll = sc
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_put(_pages[page], sc, 0, y, 460, 480 - y)
		var canvas := Control.new()
		_form_canvas = canvas
		total_w = 446.0
		sc.add_child(canvas)
		host = canvas
		y = 0
	var w := (total_w + 10.0) / columns - 10.0
	for i in range(data.size()):
		var item: Dictionary = data[i]
		var txt := String(item["label"])
		var icon := ""
		match group:
			"form":
				txt = String(item["short"])
				icon = "templates/%s/preview_default.png" % item["costume_id"]
			"badge":
				if i > 0:
					icon = String(item["art"])
			"hat":
				if i > 0:
					icon = "headwear/%s.png" % item["id"]
			"emb_detail":
				if i > 0:
					icon = String(item["file"])
		var r := Rect2((i % columns) * (w + 10.0), y + floorf(float(i) / columns) * (h + 10.0), w, h)
		var b := _button(host, txt, r, _choose.bind("embroidery" if group == "emb_detail" else group, i), px)
		if icon != "":
			b.icon = _badge_texture(icon) if group == "badge" else _get_tex(icon)
			b.add_theme_constant_override("icon_max_width", mini(h - 12, 68))
			b.add_theme_constant_override("h_separation", 8)
		if group == "form":
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			b.add_theme_constant_override("v_separation", 2)
			b.add_theme_constant_override("icon_max_width", 74)
		if group in ["main", "trim", "pattern"]:
			b.tooltip_text = String(item.get("full", item["label"]))
			_sample(b, group, i, item)
		out.append(b)
	if group == "form":
		_relayout_form_buttons()
	return out


func _build_fabric_first_page() -> void:
	# 第 0 页「一 · 布料定样」：严格按 材质 → 织法 → 提花 → 染色 → 绣花 顺序排列！
	var p: Control = _pages[0]

	# 1. 材质（棉 / 麻 / 丝）
	_label(p, "1. 材质", Rect2(0, 0, 86, 32), 17, COL_SUBINK)
	for i in range(FabricSpec.MATERIALS.size()):
		var m: Dictionary = FabricSpec.MATERIALS[i]
		var b := _button(p, String(m["label"]), Rect2(92 + i * 124, 0, 118, 36), _choose.bind("material", i), 17)
		b.tooltip_text = String(m["desc"])
		_mat_btns.append(b)

	# 2. 织法（绢 / 罗 / 锦）
	_label(p, "2. 织法", Rect2(0, 46, 86, 32), 17, COL_SUBINK)
	for i in range(FabricSpec.WEAVES.size()):
		var wv: Dictionary = FabricSpec.WEAVES[i]
		var b := _button(p, String(wv["label"]), Rect2(92 + i * 124, 46, 118, 36), _choose.bind("weave", i), 17)
		b.tooltip_text = String(wv["desc"])
		_weave_btns.append(b)

	# 3. 提花（无 / 四合如意云 / 缠枝宝相莲 / 折枝四季花 / 海水江崖纹）
	_label(p, "3. 提花", Rect2(0, 92, 460, 26), 17, COL_SUBINK)
	var jq_coords := [
		Rect2(0, 120, 82, 34),
		Rect2(90, 120, 180, 34),
		Rect2(278, 120, 182, 34),
		Rect2(0, 160, 225, 34),
		Rect2(235, 160, 225, 34),
	]
	for i in range(FabricSpec.JACQUARDS.size()):
		var jq: Dictionary = FabricSpec.JACQUARDS[i]
		var b := _button(p, String(jq["label"]), jq_coords[i], _choose.bind("jacquard", i), 15)
		b.tooltip_text = String(jq["full"])
		_jacq_btns.append(b)

	# 4. 染色（素色 / 绯 / 青 / 绿 / 玄 / 深紫 / 褐色 — 共 7 色，含色标）
	_label(p, "4. 染色", Rect2(0, 202, 460, 26), 17, COL_SUBINK)
	for i in range(DYES.size()):
		var dy: Dictionary = DYES[i]
		var col := i % 4
		var row := i / 4
		var bw := 108.0 if row == 0 else 146.0
		var bx := col * (bw + 9.0)
		var by := 230.0 + row * 40.0
		var b := _button(p, "  " + String(dy["label"]), Rect2(bx, by, bw, 34), _choose.bind("main", i), 15)
		b.tooltip_text = "%s：%s" % [String(dy["full"]), String(dy["note"])]
		# 左侧内嵌色块圆点
		var dot := ColorRect.new()
		dot.color = dy["color"]
		dot.mouse_filter = MOUSE_FILTER_IGNORE
		_put(b, dot, 8, 9, 14, 16)
		_fabric_dye_btns.append(b)

	# 5. 绣花（无 / 彩云绣 / 折枝牡丹绣 / 缠枝莲绣 / 仙鹤祥瑞绣）
	_label(p, "5. 绣花", Rect2(0, 316, 460, 26), 17, COL_SUBINK)
	var emb_coords := [
		Rect2(0, 344, 78, 34),
		Rect2(86, 344, 182, 34),
		Rect2(276, 344, 184, 34),
		Rect2(0, 384, 225, 34),
		Rect2(235, 384, 225, 34),
	]
	for i in range(FabricSpec.EMBROIDERIES.size()):
		var em: Dictionary = FabricSpec.EMBROIDERIES[i]
		var b := _button(p, String(em["label"]), emb_coords[i], _choose.bind("embroidery", i), 15)
		b.tooltip_text = String(em["full"])
		_emb_btns.append(b)

	# 约束与库存提示 + 金线开关
	_fabric_rule_lbl = _label(p, "", Rect2(0, 424, 460, 24), 14, COL_CINNABAR)
	_fabric_stock_lbl = _label(p, "", Rect2(0, 448, 255, 34), 15, COL_SUBINK)
	_gold_chk = CheckBox.new()
	_gold_chk.add_theme_font_size_override("font_size", 15)
	_gold_chk.add_theme_color_override("font_color", COL_INK)
	_gold_chk.add_theme_color_override("font_pressed_color", COL_INK)
	_gold_chk.add_theme_color_override("font_hover_color", COL_INK)
	_gold_chk.add_theme_color_override("font_hover_pressed_color", COL_INK)
	_gold_chk.add_theme_font_override("font", _body_font)
	_gold_chk.toggled.connect(func(v: bool):
		_sel_gold = v
		_sweep("glint", 0.54)
		_refresh_state()
	)
	_put(p, _gold_chk, 258, 448, 202, 34)


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color("101c1be3")
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	_book = Control.new()
	_book.size = BOOK_SIZE
	add_child(_book)
	_book.draw.connect(_draw_book)

	_title_lbl = _label(_book, "", Rect2(42, 12, 460, 60), 32, COL_PAPER, true)
	_label(_book, "大 明 织 造 录", Rect2(646, 20, 208, 44), 21, Color("e4c997"), true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(_book, "收卷   Esc", Rect2(1328, 21, 132, 40), func():
		hide()
		closed.emit()
	, 17)

	_note = _label(_book, "", Rect2(56, 100, 246, 30), 17, COL_GOLD)
	_client = _label(_book, "", Rect2(56, 132, 252, 86), 21, COL_INK, true)
	_client.add_theme_constant_override("line_spacing", 4)
	_req_lbl = _label(_book, "", Rect2(56, 232, 245, 290), 18, COL_INK)
	_req_lbl.mouse_filter = MOUSE_FILTER_PASS
	_req_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_req_lbl.add_theme_constant_override("line_spacing", 6)

	_req_fabric_card = PanelContainer.new()
	_req_fabric_card.add_theme_stylebox_override("panel", _make_box(Color("efe3c9"), Color("a87b3c"), 2, 6, 8, 6))
	_req_fabric_card.mouse_filter = MOUSE_FILTER_STOP
	_req_fabric_card.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_req_fabric_card.tooltip_text = "点击放大官样，与当前自配并排斜光对比"
	_req_fabric_card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_req_fabric_card.accept_event()
			_open_sample_compare()
	)
	_put(_book, _req_fabric_card, 56, 222, 246, 178)
	var ref_box := VBoxContainer.new()
	ref_box.mouse_filter = MOUSE_FILTER_IGNORE
	ref_box.add_theme_constant_override("separation", 4)
	_req_fabric_card.add_child(ref_box)
	var ref_head := HBoxContainer.new()
	ref_head.mouse_filter = MOUSE_FILTER_IGNORE
	ref_box.add_child(ref_head)
	var ref_title := Label.new()
	ref_title.text = "敕令官样图"
	ref_title.add_theme_font_override("font", _serif)
	ref_title.add_theme_font_size_override("font_size", 16)
	ref_title.add_theme_color_override("font_color", COL_CINNABAR)
	ref_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ref_title.mouse_filter = MOUSE_FILTER_IGNORE
	ref_head.add_child(ref_title)
	_req_tip_lbl = Label.new()
	_req_tip_lbl.text = "点图放大验布"
	_req_tip_lbl.add_theme_font_size_override("font_size", 12)
	_req_tip_lbl.add_theme_color_override("font_color", COL_SUBINK)
	_req_tip_lbl.mouse_filter = MOUSE_FILTER_IGNORE
	ref_head.add_child(_req_tip_lbl)
	var ref_frame := PanelContainer.new()
	ref_frame.add_theme_stylebox_override("panel", _make_box(Color("241e19"), Color("b99457"), 1, 4, 2, 2))
	ref_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ref_frame.mouse_filter = MOUSE_FILTER_IGNORE
	ref_box.add_child(ref_frame)
	_req_fabric_swatch = ColorRect.new()
	_req_fabric_swatch.custom_minimum_size = Vector2(224, 128)
	_req_fabric_swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_req_fabric_swatch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_req_fabric_swatch.mouse_filter = MOUSE_FILTER_IGNORE
	_req_fabric_mat = ShaderMaterial.new()
	_req_fabric_mat.shader = FABRIC_SHADER
	_req_fabric_mat.set_shader_parameter("use_bolt_mask", 0.0)
	_req_fabric_mat.set_shader_parameter("dye_fill", 1.0)
	_req_fabric_swatch.material = _req_fabric_mat
	ref_frame.add_child(_req_fabric_swatch)
	_req_fabric_card.visible = false

	_blind_toggle_btn = _button(_book, "盲样试炼", Rect2(214, 98, 88, 28), _toggle_garment_blind, 13)
	_blind_toggle_btn.tooltip_text = "官造成衣可在「官样图盲验」与「文字规格」之间切换"
	_blind_toggle_btn.visible = false

	_caption_title_lbl = _label(_book, "", Rect2(56, 540, 246, 42), 23, COL_INK, true)
	_caption_note_lbl = _label(_book, "", Rect2(56, 584, 246, 132), 15, COL_SUBINK)
	_caption_note_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_caption_note_lbl.add_theme_constant_override("line_spacing", 4)

	# 中央展台画轴
	_stage_clip = Control.new()
	_put(_book, _stage_clip, 316, 99, 640, 620)
	_stage_clip.clip_contents = true
	_stage_clip.gui_input.connect(_on_stage_gui_input)
	_stage_clip.resized.connect(_layout_stage)

	_stage_pivot = Control.new()
	_stage_pivot.size = Vector2(768, 960)
	_stage_pivot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_clip.add_child(_stage_pivot)

	# A. 官府「布料需求」展开布匹卷轴层
	_bolt_rect = ColorRect.new()
	_bolt_rect.position = Vector2.ZERO
	_bolt_rect.size = Vector2(768, 960)
	_bolt_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bolt_mat = ShaderMaterial.new()
	_bolt_mat.shader = FABRIC_SHADER
	_bolt_mat.set_shader_parameter("use_bolt_mask", 1.0)
	_bolt_mat.set_shader_parameter("bolt_mask_tex", _get_tex("fabrics/bolt_mask.png"))
	_bolt_rect.material = _bolt_mat
	_bolt_rect.visible = false
	_stage_pivot.add_child(_bolt_rect)

	_bolt_frame_rect = TextureRect.new()
	_bolt_frame_rect.position = Vector2.ZERO
	_bolt_frame_rect.size = Vector2(768, 960)
	_bolt_frame_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bolt_frame_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_bolt_frame_rect.texture = _get_tex("fabrics/bolt_frame.png")
	_bolt_frame_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bolt_frame_rect.visible = false
	_stage_pivot.add_child(_bolt_frame_rect)

	# B. 「成衣需求」两段式成衣渲染层（直接采样 _fabric_vp 生成的布料图片！）
	_garment_rect = TextureRect.new()
	_garment_rect.position = Vector2.ZERO
	_garment_rect.size = Vector2(768, 960)
	_garment_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_garment_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_garment_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_garment_mat = ShaderMaterial.new()
	_garment_mat.shader = BROCADE_SHADER
	_garment_mat.set_shader_parameter("fabric_tex", _fabric_vp.get_texture())
	_garment_mat.set_shader_parameter("use_fabric_tex", 1.0)
	_garment_mat.set_shader_parameter("fabric_tile_scale", 2.0)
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

	_fabric_preview_box = _button(_stage_clip, "展开布样", Rect2(10,10,112,130), _open_cloth, 16)
	_fabric_preview_box.set_meta("sample_h", 96)
	var swatch := TextureRect.new()
	swatch.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	swatch.texture = _fabric_vp.get_texture()
	swatch.mouse_filter = MOUSE_FILTER_IGNORE
	_put(_fabric_preview_box, swatch, 6, 6, 100, 94)

	# 悬浮按钮：细观织纹 2x 放大镜
	_zoom_btn = Button.new()
	_zoom_btn.text = "细观织纹 2×"
	_zoom_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_zoom_btn.offset_left = -132
	_zoom_btn.offset_top = 8
	_zoom_btn.offset_right = -8
	_zoom_btn.offset_bottom = 46
	_zoom_btn.add_theme_font_size_override("font_size", 16)
	_style_chip_btn(_zoom_btn, false)
	_zoom_btn.pressed.connect(func() -> void:
		_zoom_mode = not _zoom_mode
		_zoom_focus = Vector2(0.5, 0.38)
		_zoom_btn.text = "恢复全景" if _zoom_mode else "细观织纹 2×"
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
	_archive_help.texture_normal = preload("res://assets/songting/ui/build/garment_help.png")
	_archive_help.ignore_texture_size = true
	_archive_help.stretch_mode = TextureButton.STRETCH_SCALE
	_archive_help.focus_mode = Control.FOCUS_NONE
	_archive_help.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_archive_help.tooltip_text = "在百科典藏中查看当前衣样"
	_archive_help.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_archive_help.offset_left = -66
	_archive_help.offset_right = -18
	_archive_help.offset_top = -124
	_archive_help.offset_bottom = -76
	_archive_help.pressed.connect(func(): archive_requested.emit(String(FORMS[_sel_form_idx].id)))
	_stage_clip.add_child(_archive_help)

	# 右侧 5 页工艺面板（第 0 页就是布料前置选择！）
	for i in range(TAB_NAMES.size()):
		_tabs.append(_button(_book, TAB_NAMES[i], Rect2(1006 + i * 94, 108, 84, 46), _switch_page.bind(i), 18))
		var p := Control.new()
		_put(_book, p, 1006, 232, 460, 488)
		_pages.append(p)
	_heading = _label(_book, "", Rect2(1006, 168, 286, 52), 27, COL_INK, true)
	_button(_book, "重置样衣", Rect2(1334, 176, 132, 38), _apply_form_defaults, 17)

	# Page 0: 布料五维前置页（材质 → 织法 → 提花 → 染色 → 绣花）
	_build_fabric_first_page()

	# Page 1: 版型页（顶部「全部 / 长袍 / 短衣 / 裙子」大类筛选 + 13 套明代服饰）
	for ci in range(FabricSpec.FORM_CATEGORIES.size()):
		var cat: Dictionary = FabricSpec.FORM_CATEGORIES[ci]
		var cb := _button(_pages[1], String(cat["label"]), Rect2(ci * 116, 0, 108, 34), _choose.bind("form_cat", ci), 16)
		_form_cat_btns.append(cb)
	_form_btns = _tiles(1, "form", FORMS, 3, 44, 136, 16)

	# Page 2: 缘色页（7 色衣身染色 + 7 色领缘/下裳配色，与第 0 页染色双向同步）
	_label(_pages[2], "布料染色（7 色，含紫草深紫）", Rect2(0, 0, 460, 32), 18, COL_SUBINK)
	_main_dye_btns = _tiles(2, "main", DYES, 4, 36, 76, 16)
	_label(_pages[2], "成衣领缘与下裳配色", Rect2(0, 214, 460, 32), 18, COL_SUBINK)
	_trim_dye_btns = _tiles(2, "trim", DYES, 4, 250, 76, 16)
	_dye_note_lbl = _label(_pages[2], "", Rect2(0, 426, 460, 44), 17, COL_SUBINK)

	# Page 3: 纹绣细览页（提花暗纹大样 + 彩丝绣花大样，与第 0 页双向同步）
	_label(_pages[3], "织底提花暗纹（麻限无 · 锦必选）", Rect2(0, 0, 460, 28), 17, COL_SUBINK)
	_pattern_btns = _tiles(3, "pattern", PATTERNS, 3, 32, 82, 15)
	_label(_pages[3], "覆面彩丝绣花", Rect2(0, 224, 460, 28), 17, COL_SUBINK)
	_emb_detail_btns = _tiles(3, "emb_detail", FabricSpec.EMBROIDERIES, 2, 256, 62, 15)

	# Page 4: 冠饰页（腰带 / 冠帽 / 霞帔 / 胸前补子）
	_label(_pages[4], "腰带", Rect2(0, 0, 100, 34), 18, COL_SUBINK)
	_belt_btns = _tiles(4, "belt", BELTS, 4, 38, 39, 16)
	_label(_pages[4], "冠帽", Rect2(0, 132, 100, 34), 18, COL_SUBINK)
	_headwear_btns = _tiles(4, "hat", HEADWEARS, 2, 170, 45, 17)
	_xiapei_chk = CheckBox.new()
	_xiapei_chk.add_theme_font_override("font", _body_font)
	_xiapei_chk.text = "佩戴霞帔"
	_xiapei_chk.add_theme_color_override("font_color", COL_INK)
	_xiapei_chk.add_theme_color_override("font_pressed_color", COL_INK)
	_xiapei_chk.add_theme_color_override("font_hover_color", COL_INK)
	_xiapei_chk.add_theme_color_override("font_hover_pressed_color", COL_INK)
	_xiapei_chk.toggled.connect(func(v: bool):
		_sel_xiapei = v
		_refresh_state()
	)
	_put(_pages[4], _xiapei_chk, 245, 126, 215, 42)
	_label(_pages[4], "胸前补子", Rect2(0, 272, 360, 34), 18, COL_SUBINK)
	_badge_btns = _tiles(4, "badge", BADGES, 2, 310, 44, 16)

	# 底部评估与落印栏
	_quality = _label(_book, "", Rect2(50, 752, 172, 56), 24, COL_INK, true)
	_price = _label(_book, "", Rect2(246, 752, 222, 56), 25, COL_CINNABAR, true)
	_eval_lbl = _label(_book, "", Rect2(484, 743, 712, 74), 18, COL_INK)
	_resolve = _button(_book, "", Rect2(1010, 757, 174, 48), func():
		if _batch:
			_mode = (_mode + 1) % BatchPlan.MODES.size()
			_refresh_state()
		else:
			locate_material.emit(_resolve.get_meta("material"))
	)
	_submit_btn = _button(_book, "落印", Rect2(1215, 749, 249, 64), _on_submit_pressed, 25)
	_submit_btn.add_theme_font_override("font", _serif)
	_build_cloth_sheet()
	_build_sample_compare_sheet()
	_put(_stage_clip, _hoop, 0, 0, 640, 620)
	_build_receipt()
	_switch_page(0)


func _draw_book() -> void:
	var c := _book
	c.draw_rect(Rect2(Vector2.ZERO, BOOK_SIZE), Color("f5ecd7"))
	c.draw_rect(Rect2(975, 82, 525, 650), Color("faf6eb"))
	c.draw_rect(Rect2(0, 0, 1500, 82), _accent)
	for x in range(12, 1470, 34):
		for y in [24, 58]:
			var o := Vector2(x, y)
			var path := PackedVector2Array([o, o + Vector2(17, -16), o + Vector2(34, 0), o + Vector2(17, 16), o])
			c.draw_polyline(path, Color("e1c79216"), 1.2, true)
			c.draw_arc(o + Vector2(17, 0), 5, 0, TAU, 16, Color("e1c79216"), 1.0, true)
	for region in [Rect2(10, 82, 310, 650), Rect2(975, 82, 516, 650), Rect2(10, 733, 1480, 98)]:
		c.draw_texture_rect_region(LANDSCAPE, region, Rect2(Vector2(LANDSCAPE.get_size()) * 0.31, Vector2(LANDSCAPE.get_size()) * 0.32), Color(1, 1, 1, 0.13))

	var gold := Color("b5985e")
	for y in [7, 75, 732, 832]:
		c.draw_line(Vector2(8, y), Vector2(1492, y), gold, 1)
	for x in [8, 1492]:
		c.draw_line(Vector2(x, 7), Vector2(x, 832), gold, 1)
	for x in [320, 975]:
		c.draw_line(Vector2(x, 108), Vector2(x, 705), Color("cdb990"), 1)
	for y in [224, 530]:
		c.draw_line(Vector2(55, y), Vector2(289, y), gold, 1)
	c.draw_line(Vector2(222, 760), Vector2(222, 801), gold, 1)

	c.draw_texture_rect(LANDSCAPE, Rect2(320, 82, 655, 650), false, Color(1, 1, 1, 0.87))
	var center := Vector2(646, 403)
	c.draw_circle(center, 278, Color("fff9e540"))
	for radius in [273, 278]:
		c.draw_arc(center, radius, 0, TAU, 240, Color("ac803b99"), 1.1, true)
	for x in [320, 971]:
		c.draw_rect(Rect2(x, 82, 4, 650), Color("916e4099"))
		c.draw_line(Vector2(x + 2, 82), Vector2(x + 2, 732), Color("efcf86"))
	for x in [346, 946]:
		for y in [104, 709]:
			var angle := Vector2(signf(645 - x), signf(404 - y))
			var origin := Vector2(x, y)
			var last := origin + Vector2(34 * angle.x, 0)
			for corner in [Vector2.ZERO, Vector2(0, 34), Vector2(0, 16), Vector2(16, 16), Vector2(16, 0)]:
				var point: Vector2 = origin + corner * angle
				c.draw_line(last, point, Color("956328"), 1.6, true)
				last = point
	for x in [585, 915]:
		var o := Vector2(x, 41)
		for i in range(8):
			var d := Vector2.RIGHT.rotated(i * PI / 4)
			c.draw_arc(o + d * 8, 6, 0, TAU, 24, Color("e4c997"), 1, true)
		c.draw_circle(o, 3, Color("e4c997"))


func _build_cloth_sheet() -> void:
	# 保留右侧选料操作，布样随当前工艺即时更新。
	_put(_stage_clip, _cloth_sheet, 12, 12, 616, 596)
	_cloth_sheet.add_theme_stylebox_override("panel", _make_box(Color("fbf2dc"), COL_GOLD, 2, 2))
	_cloth_sheet.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_cloth_sheet.hide()
	_cloth_name = _label(_cloth_sheet, "", Rect2(26, 10, 430, 48), 27, COL_INK, true)
	_button(_cloth_sheet, "收起布样", Rect2(480, 16, 114, 36), _cloth_sheet.hide, 16)
	var cloth := ColorRect.new()
	_cloth_mat.shader = FABRIC_SHADER
	_cloth_mat.set_shader_parameter("closeup", true)
	cloth.material = _cloth_mat
	cloth.mouse_filter = MOUSE_FILTER_IGNORE
	_put(_cloth_sheet, cloth, 22, 66, 572, 448)
	_cloth_note = _label(_cloth_sheet, "", Rect2(22, 522, 572, 36), 21, COL_INK, true)
	_cloth_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := _label(_cloth_sheet, "左右移光   ·   轻点收起", Rect2(22, 556, 572, 28), 15, COL_SUBINK)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cloth_sheet.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseMotion:
			_set_cloth_light((event.position.x - 22.0) / 572.0)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_cloth_sheet.accept_event()
			_cloth_sheet.hide()
	)


func _open_cloth() -> void:
	_hoop.stop()
	_sample_compare_sheet.hide()
	_cloth_sheet.show()
	var t := _animate("cloth").set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_cloth_sheet, "modulate:a", 1.0, 0.18).from(0.0)
	t.tween_property(_cloth_sheet, "position:y", 12.0, 0.22).from(0.0)


func _build_sample_compare_sheet() -> void:
	_put(_stage_clip, _sample_compare_sheet, 12, 12, 616, 596)
	_sample_compare_sheet.add_theme_stylebox_override("panel", _make_box(Color("fbf2dc"), COL_GOLD, 2, 4))
	_sample_compare_sheet.mouse_filter = MOUSE_FILTER_STOP
	_sample_compare_sheet.hide()

	var heading := _label(_sample_compare_sheet, "官样放大镜  ·  并排斜光验布", Rect2(24, 12, 340, 40), 23, COL_CINNABAR, true)
	heading.mouse_filter = MOUSE_FILTER_IGNORE
	_sample_auto_btn = _button(_sample_compare_sheet, "自动斜光", Rect2(372, 16, 102, 34), func() -> void:
		_sample_auto_light = not _sample_auto_light
		_style_chip_btn(_sample_auto_btn, _sample_auto_light)
		_sample_auto_btn.text = "自动斜光" if _sample_auto_light else "手控角度"
	, 14)
	_style_chip_btn(_sample_auto_btn, true)
	_button(_sample_compare_sheet, "收起对比", Rect2(484, 16, 108, 34), _sample_compare_sheet.hide, 15)

	var left_lbl := _label(_sample_compare_sheet, "敕令官样（原样）", Rect2(22, 62, 280, 28), 16, COL_CINNABAR, true)
	left_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var right_lbl := _label(_sample_compare_sheet, "当前自配（对照）", Rect2(314, 62, 280, 28), 16, COL_CARD_ACTIVE, true)
	right_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	for side in 2:
		var x := 22.0 if side == 0 else 314.0
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", _make_box(Color("241e19"), COL_CINNABAR if side == 0 else COL_CARD_ACTIVE, 2, 4, 3, 3))
		frame.mouse_filter = MOUSE_FILTER_IGNORE
		_put(_sample_compare_sheet, frame, x, 94, 280, 396)
		var rect := ColorRect.new()
		rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rect.mouse_filter = MOUSE_FILTER_IGNORE
		var mat := _sample_ref_mat if side == 0 else _sample_cur_mat
		mat.shader = FABRIC_SHADER
		mat.set_shader_parameter("closeup", true)
		mat.set_shader_parameter("use_bolt_mask", 0.0)
		mat.set_shader_parameter("dye_fill", 1.0)
		rect.material = mat
		frame.add_child(rect)

	var tips := _label(_sample_compare_sheet, "辨识要诀：斜光下丝光随褶流转，棉面柔和少光，麻具竹节挺括；\n罗眼绞经透光见孔，绢面经纬平密，重纬织锦自带暗花与金辉。", Rect2(22, 502, 572, 52), 14, COL_INK)
	tips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tips.add_theme_constant_override("line_spacing", 4)
	_sample_light_lbl = _label(_sample_compare_sheet, "左右移动鼠标可手控光源倾角  ·  右侧选料实时更新对照", Rect2(22, 558, 572, 26), 13, COL_SUBINK)
	_sample_light_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_sample_compare_sheet.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_sample_auto_light = false
			if _sample_auto_btn != null:
				_style_chip_btn(_sample_auto_btn, false)
				_sample_auto_btn.text = "手控角度"
			_set_cloth_light((event.position.x - 22.0) / 572.0)
	)


func _open_sample_compare() -> void:
	if not _is_blind_visual():
		return
	if _sample_compare_sheet.visible:
		_sample_compare_sheet.hide()
		return
	_hoop.stop()
	_cloth_sheet.hide()
	_sample_auto_light = true
	if _sample_auto_btn != null:
		_style_chip_btn(_sample_auto_btn, true)
		_sample_auto_btn.text = "自动斜光"
	_sync_sample_compare_mats()
	_sample_compare_sheet.show()
	var t := _animate("sample_cmp").set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_sample_compare_sheet, "modulate:a", 1.0, 0.18).from(0.0)
	t.tween_property(_sample_compare_sheet, "position:y", 12.0, 0.22).from(4.0)


func _sync_sample_compare_mats() -> void:
	var fspec := _current_fabric_spec()
	var target_spec: Dictionary = FabricSpec.normalize(_order.get("req_fabric_spec", FabricSpec.spec_from_order(_order)))
	_sync_fabric_shader(_sample_ref_mat, target_spec, bool(_order.get("req_gold", false)), false)
	_sample_ref_mat.set_shader_parameter("closeup", true)
	_sample_ref_mat.set_shader_parameter("use_bolt_mask", 0.0)
	_sample_ref_mat.set_shader_parameter("dye_fill", 1.0)
	_sync_fabric_shader(_sample_cur_mat, fspec, _sel_gold, false)
	_sample_cur_mat.set_shader_parameter("closeup", true)
	_sample_cur_mat.set_shader_parameter("use_bolt_mask", 0.0)
	_sample_cur_mat.set_shader_parameter("dye_fill", 1.0)


func _process(delta: float) -> void:
	if not visible or not _sample_compare_sheet.visible or not _sample_auto_light:
		return
	_sample_light_phase += delta * 1.45
	_set_cloth_light(0.5 + 0.44 * sin(_sample_light_phase))


func _set_cloth_light(x: float) -> void:
	var light := clampf(x, 0.0, 1.0)
	_cloth_mat.set_shader_parameter("light_x", light)
	_garment_mat.set_shader_parameter("light_x", light)
	_bolt_mat.set_shader_parameter("light_x", light)
	_sample_ref_mat.set_shader_parameter("light_x", light)
	_sample_cur_mat.set_shader_parameter("light_x", light)


func _on_stage_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_cloth_light(event.position.x / _stage_clip.size.x)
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
	_hoop.stop()
	_sel_form_idx = clampi(idx, 0, FORMS.size() - 1)
	var f: Dictionary = FORMS[_sel_form_idx]
	_sel_trim_dye_idx = _find_index(DYES, "id", FabricSpec.normalize_dye_id(String(f["default_trim"])), 0)
	_sel_belt_idx = _find_index(BELTS, "id", String(f["default_belt"]), 0)
	_sel_headwear_idx = _find_index(HEADWEARS, "id", String(f["default_headwear"]), 0)
	_sel_xiapei = bool(f["has_xiapei"])
	if not bool(f["allow_badge"]):
		_sel_badge_idx = 0
	_xiapei_chk.set_pressed_no_signal(_sel_xiapei)
	_refresh_state()


func _apply_form_defaults() -> void:
	var page := _page
	open_for_order(_order, _inventory, _quality_score, _era_index, _civilian_bonus)
	_switch_page(0 if _tab_locked(page) else page)


func open_sample_practice(sample: Dictionary) -> void:
	var order := sample.duplicate(true)
	order["_practice"] = true
	open_for_order(order, {"gold_thread": 1}, 100.0, int(order.get("era", 0)))
	_garment_blind = true
	_sel_badge_idx = 0
	_archive_help.hide()
	_title_lbl.text = "官样重试  ·  免耗料"
	apply_fabric_spec(FabricSpec.default_spec())


func open_for_order(order: Dictionary, inventory: Dictionary, quality_score: float, era_index: int, civilian_bonus: float = 1.0) -> void:
	for t in _motion.values():
		t.kill()
	_motion.clear()
	_hoop.stop()
	_cloth_sheet.hide()
	_sample_compare_sheet.hide()
	_set_cloth_light(0.42)
	_receipt.hide()
	for page in _pages:
		page.position.y = 232
		page.modulate.a = 1
	_garment_mat.set_shader_parameter("dye_fill", 1.0)
	_bolt_mat.set_shader_parameter("dye_fill", 1.0)

	_order = order.duplicate(true)
	_batch = _order.has("_batch_id")
	_mode = 0
	_inventory = inventory.duplicate(true)
	_quality_score = quality_score
	_era_index = era_index
	_civilian_bonus = civilian_bonus
	_zoom_mode = false
	_zoom_btn.text = "细观织纹 2×"

	var is_court := String(_order.get("kind", "civilian")) == "court"
	_is_fabric_order = String(_order.get("order_type", "garment")) == "fabric"
	_archive_help.visible = not _is_fabric_order and not _order.get("lesson", false) and archive_requested.has_connections()
	_garment_blind = is_court and not _is_fabric_order and not bool(_order.get("lesson", false)) and _era_index >= 1
	_blind_rejected_msg = ""
	_blind_last_checked_sig = ""
	_accent = Color("812f25") if is_court else Color("184d48")
	_book.queue_redraw()

	if is_court and _is_fabric_order:
		_title_lbl.text = "尚衣绘坊  ·  官造布料"
		_note.text = "官 府 布 料 敕 令"
	elif is_court:
		_title_lbl.text = "尚衣绘坊  ·  官造成衣"
		_note.text = "官 府 成 衣 敕 令"
	else:
		_title_lbl.text = "尚衣绘坊  ·  民造定制"
		_note.text = "坊 间 来 帖"
	_note.add_theme_color_override("font_color", _accent)

	var title := String(_order.get("title", "织造委托"))
	var blind_open := _is_court_fabric_blind()
	if blind_open:
		_client.text = title.get_slice(" · ", 0) + "\n敕令布样"
	else:
		_client.text = title.replace(" · ", "\n")
	if is_court:
		_req_lbl.text = String(_order.get("desc", ""))
	else:
		var desc_lines: Array[String] = [String(_order.get("desc", ""))]
		var aud_str := CivilianMarketEngine.format_audience_summary(_order)
		desc_lines.append("【客群】" + aud_str)
		if _order.has("remaining"):
			desc_lines.append("【限期】剩 %d 秒 · 逾期罚 %d 两" % [roundi(float(_order.get("remaining", 90.0))), roundi(float(_order.get("penalty_silver", 10.0)))])
		var tid := String(_order.get("trend_id", "steady_market"))
		if tid != "steady_market":
			var tr := CivilianMarketEngine.get_trend(tid)
			desc_lines.append("【风尚】" + String(tr["name"]))
		_req_lbl.text = "\n".join(desc_lines)
	_req_lbl.tooltip_text = _req_lbl.text

	# 1. 官方布料盲样模式从素棉底样起步，玩家需对照左上角官样图自行搭配；其余订单维持预填
	var fspec := FabricSpec.default_spec() if _is_court_fabric_blind() else FabricSpec.spec_from_order(_order)
	_sel_material_idx = FabricSpec.find_index(FabricSpec.MATERIALS, fspec["material"], 0)
	_sel_weave_idx = FabricSpec.find_index(FabricSpec.WEAVES, fspec["weave"], 0)
	_sel_jacquard_idx = FabricSpec.find_index(FabricSpec.JACQUARDS, fspec["jacquard"], 0)
	_sel_main_dye_idx = FabricSpec.find_index(DYES, fspec["dye"], 0)
	_sel_embroidery_idx = FabricSpec.find_index(FabricSpec.EMBROIDERIES, fspec["embroidery"], 0)
	_enforce_fabric_constraints()

	# 2. 成衣版型与配饰预选
	_sel_form_cat = "all"
	_relayout_form_buttons()
	var default_form := String(_order.get("req_form", _order.get("pref_form", "scholar_dao_robe")))
	_sel_form_idx = _find_index(FORMS, "id", default_form, 0)
	if _form_scroll and not _is_fabric_order:
		_form_scroll.call_deferred("ensure_control_visible", _form_btns[_sel_form_idx])
	var f: Dictionary = FORMS[_sel_form_idx]

	var default_trim := FabricSpec.normalize_dye_id(String(_order.get("pref_trim", String(f["default_trim"]))))
	_sel_trim_dye_idx = _find_index(DYES, "id", default_trim, 0)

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
	_sel_gold = bool(_order.get("req_gold", _order.get("pref_gold", false))) and (_batch or int(_inventory.get("gold_thread", 0)) > 0)

	_xiapei_chk.set_pressed_no_signal(_sel_xiapei)
	_gold_chk.set_pressed_no_signal(_sel_gold)
	_gold_chk.text = "加织金线（库 %d）" % int(_inventory.get("gold_thread", 0))

	# 打开时始终先落在第 0 页「布料定样」（在所有其他工艺之前！）
	_switch_page(0)
	_style_chip_btn(_zoom_btn, false)
	visible = true
	_show_garment()
	_fit_to_viewport()
	_refresh_state()
	call_deferred("_layout_stage")


func _is_court_fabric_blind() -> bool:
	return String(_order.get("kind", "civilian")) == "court" and _is_fabric_order and not bool(_order.get("lesson", false))


func _is_court_garment_order() -> bool:
	return String(_order.get("kind", "civilian")) == "court" and not _is_fabric_order and not bool(_order.get("lesson", false))


func _is_blind_visual() -> bool:
	return _is_court_fabric_blind() or (_is_court_garment_order() and _garment_blind)


func _toggle_garment_blind() -> void:
	if not _is_court_garment_order():
		return
	_garment_blind = not _garment_blind
	if not _garment_blind:
		_sample_compare_sheet.hide()
	_refresh_state()


func apply_fabric_spec(spec: Dictionary) -> void:
	var norm := FabricSpec.normalize(spec)
	_sel_material_idx = FabricSpec.find_index(FabricSpec.MATERIALS, norm["material"], 0)
	_sel_weave_idx = FabricSpec.find_index(FabricSpec.WEAVES, norm["weave"], 0)
	_sel_jacquard_idx = FabricSpec.find_index(FabricSpec.JACQUARDS, norm["jacquard"], 0)
	_sel_main_dye_idx = FabricSpec.find_index(DYES, norm["dye"], 0)
	_sel_embroidery_idx = FabricSpec.find_index(FabricSpec.EMBROIDERIES, norm["embroidery"], 0)
	_enforce_fabric_constraints()
	_refresh_state()


func begin_lesson(fabric: bool) -> void:
	if fabric:
		_sel_main_dye_idx = _find_index(DYES, "id", "plain", 0)
	else:
		_sel_badge_idx = 0
	_refresh_state()
	_switch_page(0 if fabric else 4)


func _current_fabric_spec() -> Dictionary:
	return FabricSpec.normalize({
		"material": String(FabricSpec.MATERIALS[clampi(_sel_material_idx, 0, FabricSpec.MATERIALS.size() - 1)]["id"]),
		"weave": String(FabricSpec.WEAVES[clampi(_sel_weave_idx, 0, FabricSpec.WEAVES.size() - 1)]["id"]),
		"jacquard": String(FabricSpec.JACQUARDS[clampi(_sel_jacquard_idx, 0, FabricSpec.JACQUARDS.size() - 1)]["id"]),
		"dye": String(DYES[clampi(_sel_main_dye_idx, 0, DYES.size() - 1)]["id"]),
		"embroidery": String(FabricSpec.EMBROIDERIES[clampi(_sel_embroidery_idx, 0, FabricSpec.EMBROIDERIES.size() - 1)]["id"]),
	})


func _current_selection() -> Dictionary:
	var fspec := _current_fabric_spec()
	var inv_fab := FabricSpec.to_inventory_fabric_id(fspec)
	var pat_id := "plain" if String(fspec["jacquard"]) == "none" else String(fspec["jacquard"])
	var f: Dictionary = FORMS[clampi(_sel_form_idx, 0, FORMS.size() - 1)]
	var md: Dictionary = DYES[clampi(_sel_main_dye_idx, 0, DYES.size() - 1)]
	var td: Dictionary = DYES[clampi(_sel_trim_dye_idx, 0, DYES.size() - 1)]
	var bg: Dictionary = BADGES[clampi(_sel_badge_idx, 0, BADGES.size() - 1)]
	var bt: Dictionary = BELTS[clampi(_sel_belt_idx, 0, BELTS.size() - 1)]
	var hw: Dictionary = HEADWEARS[clampi(_sel_headwear_idx, 0, HEADWEARS.size() - 1)]
	var pat_item := FabricSpec.find_item(PATTERNS, pat_id)

	return {
		"order_type": "fabric" if _is_fabric_order else "garment",
		"fabric_spec": fspec,
		"fabric_tags": FabricSpec.format_tags(fspec),
		"material": String(fspec["material"]),
		"weave": String(fspec["weave"]),
		"jacquard": String(fspec["jacquard"]),
		"embroidery": String(fspec["embroidery"]),
		"form": "" if _is_fabric_order else String(f["id"]),
		"form_category": "" if _is_fabric_order else String(f.get("category", "robe")),
		"costume_id": "" if _is_fabric_order else String(f["costume_id"]),
		"form_label": "官造匹料" if _is_fabric_order else String(f["label"]),
		"fabric": inv_fab,
		"fabric_label": FabricSpec.inventory_fabric_label(inv_fab),
		"fabric_base": FabricSpec.base_value(fspec),
		"pattern": pat_id,
		"pattern_label": String(pat_item["label"]),
		"dye": String(md["id"]),
		"dye_label": String(md["full"]),
		"dye_color": md["color"],
		"trim_dye": String(td["id"]),
		"trim_label": String(td["full"]),
		"trim_color": td["color"],
		"badge": "none" if _is_fabric_order else String(bg["id"]),
		"badge_art": "" if _is_fabric_order else String(bg["art"]),
		"badge_label": "无补子" if _is_fabric_order else String(bg["label"]),
		"badge_inv_key": "" if _is_fabric_order else String(bg["inv_key"]),
		"belt": "none" if _is_fabric_order else String(bt["id"]),
		"belt_label": "无带" if _is_fabric_order else String(bt["label"]),
		"headwear": "none" if _is_fabric_order else String(hw["id"]),
		"headwear_label": "无冠" if _is_fabric_order else String(hw["label"]),
		"xiapei": (not _is_fabric_order) and _sel_xiapei and bool(f["has_xiapei"]),
		"gold": _sel_gold,
	}


func _check_fabric_spec_requirements(sel: Dictionary, req_spec: Dictionary) -> Array[String]:
	var errs: Array[String] = []
	var cur: Dictionary = sel["fabric_spec"]
	if req_spec.has("material") and String(cur["material"]) != String(req_spec["material"]):
		errs.append("材质不符：官府要求「%s」" % String(FabricSpec.find_item(FabricSpec.MATERIALS, String(req_spec["material"]))["label"]))
	if req_spec.has("weave") and String(cur["weave"]) != String(req_spec["weave"]):
		errs.append("织法不符：官府要求「%s」" % String(FabricSpec.find_item(FabricSpec.WEAVES, String(req_spec["weave"]))["label"]))
	if req_spec.has("jacquard") and String(cur["jacquard"]) != String(req_spec["jacquard"]):
		errs.append("提花不符：官府要求「%s」" % String(FabricSpec.find_item(FabricSpec.JACQUARDS, String(req_spec["jacquard"]))["label"]))
	if req_spec.has("dye") and String(cur["dye"]) != FabricSpec.normalize_dye_id(String(req_spec["dye"])):
		errs.append("染色不符：官府要求「%s」" % String(FabricSpec.find_item(DYES, FabricSpec.normalize_dye_id(String(req_spec["dye"])))["full"]))
	if req_spec.has("embroidery") and String(cur["embroidery"]) != String(req_spec["embroidery"]):
		errs.append("绣花不符：官府要求「%s」" % String(FabricSpec.find_item(FabricSpec.EMBROIDERIES, String(req_spec["embroidery"]))["label"]))
	return errs


func _evaluate() -> Dictionary:
	var sel := _current_selection()
	var fspec: Dictionary = sel["fabric_spec"]
	var is_court := String(_order.get("kind", "civilian")) == "court"

	var fabric_key := String(sel["fabric"])
	var fabric_qty := int(_inventory.get(fabric_key, 0))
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

	if _batch or _order.get("_practice", false):
		# The plan prices any shortfall before the player commits.
		missing.clear()
	var eff_quality := minf(100.0, _quality_score + float(BatchPlan.QUALITY[_mode]) + FabricSpec.quality_bonus(fspec) + (8.0 if bool(sel["gold"]) else 0.0))

	var err_main := false
	var err_trim := false

	var spec_valid := FabricSpec.validate(fspec)

	if is_court:
		var errs: Array[String] = []
		if not bool(spec_valid["ok"]):
			errs.append(String(spec_valid["reason"]))
			err_main = true

		if _order.has("req_fabric_spec") and _order["req_fabric_spec"] is Dictionary:
			var f_errs := _check_fabric_spec_requirements(sel, _order["req_fabric_spec"])
			for fe in f_errs:
				errs.append(fe)
				err_main = true

		if not _is_fabric_order:
			var req_cat := String(_order.get("req_form_category", ""))
			if not req_cat.is_empty() and String(sel["form_category"]) != req_cat:
				errs.append("版型大类不符：官府要求「%s」" % FabricSpec.form_category_label(req_cat))
				err_main = true
			if not String(_order.get("req_form", "")).is_empty() and String(sel["form"]) != String(_order.get("req_form", "")):
				errs.append("形制不合《大明会典》敕令规制")
				err_main = true
			var req_fabrics: Array = _order.get("req_fabrics", [])
			if not req_fabrics.is_empty() and not (String(sel["fabric"]) in req_fabrics):
				errs.append("织料等级未达朝廷岁造要求")
				err_main = true
			if not String(_order.get("req_dye", "")).is_empty() and String(sel["dye"]) != FabricSpec.normalize_dye_id(String(_order.get("req_dye", ""))):
				errs.append("品级正色不符（1-4品绯、5-7品青、8-9品绿）")
				err_main = true
			if _order.get("id") == "court_yongle" and sel["badge_art"] != "wen_kongque":
				errs.append("三品文官须用孔雀补")
				err_trim = true
			elif _order.get("id") == "court_hongzhi" and sel["badge_art"] != "wu_hubao":
				errs.append("本单须用虎豹补")
				err_trim = true
			elif String(sel["badge"]) != String(_order.get("req_badge", "none")):
				errs.append("文禽/武兽/织金补子错配或缺失")
				err_trim = true
			if bool(_order.get("req_gold", false)) and not bool(sel["gold"]) and String(sel["fabric"]) != "gold_brocade":
				errs.append("万历大典御用必须织入金线")
				err_main = true

		var q_min := float(_order.get("quality_min", 65.0))
		if eff_quality < q_min:
			errs.append("成布品质 %d 低于门槛 %d（建水车赋能练丝/染坊可提品）" % [roundi(eff_quality), roundi(q_min)])
		return {
			"is_court": true,
			"is_fabric_order": _is_fabric_order,
			"sel": sel,
			"missing": missing,
			"ritual_errors": errs,
			"error_main": err_main,
			"error_trim": err_trim,
			"effective_quality": eff_quality,
			"payout": float(_order.get("payout", 45.0)),
		}
	else:
		var norm_order := _order.duplicate(true)
		if norm_order.has("pref_dye"):
			norm_order["pref_dye"] = FabricSpec.normalize_dye_id(String(norm_order["pref_dye"]))
		var match_flags := CustomerLetter.matches(norm_order, sel)
		var trend_id := String(_order.get("trend_id", "steady_market"))
		var exam_civ_mult := float(_order.get("exam_civil_mult", 1.0))
		var mkt := CivilianMarketEngine.evaluate_civilian_batch(
			norm_order, sel, eff_quality, _era_index, _civilian_bonus, trend_id, exam_civ_mult
		)
		var ritual_block := String(mkt["ritual_block"])
		if not ritual_block.is_empty():
			err_main = true
		return {
			"is_court": false,
			"is_fabric_order": false,
			"sel": sel,
			"missing": missing,
			"ritual_block": ritual_block,
			"error_main": err_main,
			"error_trim": err_trim,
			"effective_quality": eff_quality,
			"fit": float(mkt["fit"]),
			"matches": match_flags,
			"q_mult": float(mkt["q_mult"]),
			"payout": float(mkt["payout"]),
			"breakdown": mkt["breakdown"],
			"breakdown_text": String(mkt["breakdown_text"]),
			"total_people": int(mkt["total_people"]),
		}


func _sync_fabric_shader(mat: ShaderMaterial, fspec: Dictionary, is_gold: bool, err_flag: bool) -> void:
	var m_info := FabricSpec.find_item(FabricSpec.MATERIALS, fspec["material"])
	var w_info := FabricSpec.find_item(FabricSpec.WEAVES, fspec["weave"])
	var j_info := FabricSpec.find_item(FabricSpec.JACQUARDS, fspec["jacquard"])
	var d_info := FabricSpec.find_item(DYES, fspec["dye"])
	var e_info := FabricSpec.find_item(FabricSpec.EMBROIDERIES, fspec["embroidery"])

	var weave_tex := _get_tex(FabricSpec.weave_texture_rel_path(fspec))
	var jq_tex := _get_tex("patterns/%s.png" % String(j_info["pattern_id"]))
	var emb_rel := String(e_info["file"])
	var emb_tex := _get_tex(emb_rel) if not emb_rel.is_empty() else _get_tex("patterns/plain.png")

	var tiled := mat == _fabric_vp_mat
	mat.set_shader_parameter("ramie", float(fspec["material"] == "ramie"))
	mat.set_shader_parameter("silk", float(fspec["material"] == "silk"))
	mat.set_shader_parameter("weave_tex", weave_tex)
	mat.set_shader_parameter("jacquard_tex", jq_tex)
	mat.set_shader_parameter("embroidery_tex", emb_tex)
	mat.set_shader_parameter("dye_color", d_info["color"])
	mat.set_shader_parameter("weave_repeat", 1.0 if (mat == _cloth_mat or mat == _sample_ref_mat or mat == _sample_cur_mat) else (1.7 if mat == _req_fabric_mat else 2.0))
	mat.set_shader_parameter("material_contrast", float(m_info["contrast"]))
	mat.set_shader_parameter("sheen_strength", clampf(float(m_info["sheen"]) + float(w_info["sheen_add"]), 0.05, 0.95))
	mat.set_shader_parameter("openwork_strength", float(w_info["openwork"]))
	var gold_str := float(w_info["gold"])
	if is_gold:
		gold_str = maxf(gold_str, 0.90)
	mat.set_shader_parameter("gold_strength", gold_str)
	mat.set_shader_parameter("jacquard_scale", 2.0 if tiled else float(j_info["scale"]) * 0.52)
	mat.set_shader_parameter("jacquard_strength", float(j_info["strength"]))
	mat.set_shader_parameter("embroidery_scale", 2.0 if tiled else float(e_info["scale"]) * 0.62)
	mat.set_shader_parameter("embroidery_strength", float(e_info["strength"]))
	mat.set_shader_parameter("error_highlight", 1.0 if err_flag else 0.0)


func _refresh_state() -> void:
	_enforce_fabric_constraints()
	var ev := _evaluate()
	var sel: Dictionary = ev["sel"]
	var fspec: Dictionary = sel["fabric_spec"]
	var mat_id := String(fspec["material"])
	var wv_id := String(fspec["weave"])
	var f: Dictionary = FORMS[_sel_form_idx]
	var md: Dictionary = DYES[_sel_main_dye_idx]
	var td: Dictionary = DYES[_sel_trim_dye_idx]
	var j_info := FabricSpec.find_item(FabricSpec.JACQUARDS, fspec["jacquard"])

	# 1. 更新第 0 页「布料五维前置」按钮状态与硬性约束禁用态
	for i in range(FabricSpec.MATERIALS.size()):
		_style_chip_btn(_mat_btns[i], i == _sel_material_idx)

	for i in range(FabricSpec.WEAVES.size()):
		var wid := String(FabricSpec.WEAVES[i]["id"])
		var allowed := FabricSpec.is_weave_allowed(mat_id, wid)
		_weave_btns[i].tooltip_text = String(FabricSpec.WEAVES[i]["desc"]) if allowed else "规则限制：材质为「麻」时，织法只能为「绢」"
		_style_chip_btn(_weave_btns[i], i == _sel_weave_idx, not allowed)

	for i in range(FabricSpec.JACQUARDS.size()):
		var jid := String(FabricSpec.JACQUARDS[i]["id"])
		var allowed := FabricSpec.is_jacquard_allowed(mat_id, wv_id, jid)
		var tip := String(FabricSpec.JACQUARDS[i]["full"])
		if not allowed:
			tip = "规则限制：材质为「麻」时提花只能为「无」" if mat_id == "ramie" else "规则限制：织法为「锦」时提花不能为「无」"
		_jacq_btns[i].tooltip_text = tip
		_style_chip_btn(_jacq_btns[i], i == _sel_jacquard_idx, not allowed)
		_pattern_btns[i].tooltip_text = tip
		_style_chip_btn(_pattern_btns[i], i == _sel_jacquard_idx, not allowed)
		var swatch := _pattern_swatches[i]
		swatch.set_shader_parameter("tint", md["color"])
		swatch.set_shader_parameter("gold", 1.0 if (_sel_gold or wv_id == "jin") else 0.0)
		swatch.set_shader_parameter("lustre", float(FabricSpec.find_item(FabricSpec.MATERIALS, mat_id)["sheen"]))

	for i in range(DYES.size()):
		_style_chip_btn(_fabric_dye_btns[i], i == _sel_main_dye_idx)
		_style_chip_btn(_main_dye_btns[i], i == _sel_main_dye_idx)
		_style_chip_btn(_trim_dye_btns[i], i == _sel_trim_dye_idx, _is_fabric_order)

	for i in range(FabricSpec.EMBROIDERIES.size()):
		_style_chip_btn(_emb_btns[i], i == _sel_embroidery_idx)
		_style_chip_btn(_emb_detail_btns[i], i == _sel_embroidery_idx)

	if mat_id == "ramie":
		_fabric_rule_lbl.text = "织造规制：选「麻」时，织法锁定「绢」、提花锁定「无」"
	elif wv_id == "jin":
		_fabric_rule_lbl.text = "织造规制：选「锦」时，提花不可为「无」（已自动配纹）"
	else:
		_fabric_rule_lbl.text = "顺序标签：" + String(sel["fabric_tags"])

	var inv_key := String(sel["fabric"])
	_fabric_stock_lbl.text = "消耗料档：%s（库 %d 匹）" % [String(sel["fabric_label"]), int(_inventory.get(inv_key, 0))]

	# 2. 更新版型大类与 13 套版型按钮
	for ci in range(FabricSpec.FORM_CATEGORIES.size()):
		var cid := String(FabricSpec.FORM_CATEGORIES[ci]["id"])
		_style_chip_btn(_form_cat_btns[ci], cid == _sel_form_cat, _is_fabric_order)

	for i in range(FORMS.size()):
		var fi: Dictionary = FORMS[i]
		var unlocked := int(fi["era_min"]) <= _era_index or String(_order.get("req_form", "")) == String(fi["id"]) or String(_order.get("pref_form", "")) == String(fi["id"])
		var suffix := "" if unlocked else " · 锁"
		_form_btns[i].tooltip_text = "%s（%s）" % [String(fi["label"]), FabricSpec.form_category_label(String(fi.get("category", "robe")))] if unlocked else ["永乐", "弘治", "万历"][int(fi["era_min"])] + "时开放"
		_form_btns[i].text = String(fi["short"]) + suffix
		_style_chip_btn(_form_btns[i], i == _sel_form_idx, _is_fabric_order or (not unlocked))

	_dye_note_lbl.text = "布料：%s   /   领缘：%s" % [md["full"], td["full"]]

	_has_accessories = (not _is_fabric_order) and (bool(f.get("allow_hat", true)) or bool(f["allow_badge"]) or bool(f["allow_belt"]) or bool(f["has_xiapei"]))
	_tabs[1].tooltip_text = "官府布料敕令无需裁定成衣版型" if _is_fabric_order else ""
	_tabs[4].tooltip_text = "官府布料敕令无需冠带补子" if _is_fabric_order else ("" if _has_accessories else "此衣式不另配冠带")
	for ti in range(_tabs.size()):
		_style_chip_btn(_tabs[ti], _page == ti, _tab_locked(ti))

	var allow_badge := (not _is_fabric_order) and bool(f["allow_badge"])
	for i in range(BADGES.size()):
		var bgi: Dictionary = BADGES[i]
		var key := String(bgi["inv_key"])
		var extra := "" if key.is_empty() else " ·库%d" % int(_inventory.get(key, 0))
		_badge_btns[i].text = String(bgi["label"]).get_slice("·", 1) + extra if i > 0 else "无补子"
		_badge_btns[i].tooltip_text = bgi["label"]
		var dis := (not allow_badge) and i > 0
		_style_chip_btn(_badge_btns[i], i == _sel_badge_idx, dis)

	var allow_belt := (not _is_fabric_order) and bool(f["allow_belt"])
	for i in range(BELTS.size()):
		_style_chip_btn(_belt_btns[i], i == _sel_belt_idx, (not allow_belt) and i > 0)

	for i in range(HEADWEARS.size()):
		_style_chip_btn(_headwear_btns[i], i == _sel_headwear_idx, _is_fabric_order or (i > 0 and not f.get("allow_hat", true)))

	_xiapei_chk.visible = (not _is_fabric_order) and bool(f["has_xiapei"])

	# 3. 第一段实时生成布料图片（SubViewport），并同步到布料匹卷 & 第二段成衣渲染！
	_sync_fabric_shader(_fabric_vp_mat, fspec, _sel_gold, false)
	_fabric_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_sync_fabric_shader(_cloth_mat, fspec, _sel_gold, false)
	_style_chip_btn(_fabric_preview_box, false)
	var fibre := FabricSpec.find_item(FabricSpec.MATERIALS, mat_id)
	var weave := FabricSpec.find_item(FabricSpec.WEAVES, wv_id)
	_cloth_name.text = "%s  ·  %s  ·  %s" % [fibre["full"], weave["full"], md["label"]]
	var hand := {"cotton":"棉纱细密，柔和少光", "ramie":"竹节疏密相间，布面挺括", "silk":"丝光随褶，明暗相生"}
	var structure := {"juan":"经纬相间", "luo":"绞经成眼，隔纱见底", "jin":"重纬显花，纹理丰厚"}
	_cloth_note.text = hand[mat_id] + "    ·    " + structure[wv_id]
	var blind := _is_court_fabric_blind()
	var blind_visual := _is_blind_visual()
	var current_sig := JSON.stringify(fspec)
	if blind and current_sig != _blind_last_checked_sig:
		_blind_rejected_msg = ""
	_sync_fabric_shader(_bolt_mat, fspec, _sel_gold, (false if blind else bool(ev["error_main"])))
	_update_stage(sel, f, j_info, (false if blind else bool(ev["error_main"])), (false if blind else bool(ev["error_trim"])))
	if _blind_toggle_btn != null:
		_blind_toggle_btn.visible = _is_court_garment_order()
		_blind_toggle_btn.text = "显示规格" if _garment_blind else "盲样试炼"
		_style_chip_btn(_blind_toggle_btn, _garment_blind)
	if _req_fabric_card != null:
		_req_fabric_card.visible = blind_visual
		if blind_visual:
			var target_spec: Dictionary = FabricSpec.normalize(_order.get("req_fabric_spec", FabricSpec.spec_from_order(_order)))
			_sync_fabric_shader(_req_fabric_mat, target_spec, bool(_order.get("req_gold", false)), false)
			_req_fabric_mat.set_shader_parameter("use_bolt_mask", 0.0)
			_req_fabric_mat.set_shader_parameter("dye_fill", 1.0)
			if _req_tip_lbl != null:
				_req_tip_lbl.text = "点图放大验布"
			_req_lbl.position = Vector2(56, 410)
			_req_lbl.size = Vector2(246, 120)
			_req_lbl.add_theme_font_size_override("font_size", 15)
		else:
			_req_lbl.position = Vector2(56, 232)
			_req_lbl.size = Vector2(245, 290)
			_req_lbl.add_theme_font_size_override("font_size", 18)
	if _sample_compare_sheet.visible:
		_sync_sample_compare_mats()

	# 4. 左侧说明、要求清单与底栏状态
	if _is_fabric_order:
		_caption_title_lbl.text = "官造匹料实样"
		_caption_note_lbl.text = FabricSpec.format_multiline(fspec)
		_caption_title_lbl.tooltip_text = String(sel["fabric_tags"])
	else:
		_caption_title_lbl.text = "%s（%s）" % [String(f["short"]), FabricSpec.form_category_label(String(f.get("category", "robe")))]
		_caption_note_lbl.text = "%s\n领缘：%s" % [FabricSpec.format_multiline(fspec), td["full"]]
		_caption_title_lbl.mouse_filter = MOUSE_FILTER_PASS
		_caption_title_lbl.tooltip_text = f["collar_note"]

	_quality.text = "品质  %d" % roundi(ev["effective_quality"])
	var court := bool(ev["is_court"])
	var mult := 1.0 if court else float(_order.get("_sale_multiplier", 1.0))
	_price.text = "%s  %d 两" % ["拨银" if court else "估价", roundi(ev["payout"] * mult)]

	var missing: Array = ev["missing"]
	var errors: Array = ev.get("ritual_errors", [])
	var issue := String(ev.get("ritual_block", ""))
	if not errors.is_empty():
		issue = String(errors[0]) + "，强交扣 5 考成"
	if not missing.is_empty():
		issue = "、".join(missing).replace("所选成料", sel["fabric_label"]).replace("对应补子", sel["badge_label"])
	_resolve.visible = not missing.is_empty()
	if _resolve.visible:
		var key := String(sel.fabric) if missing.has("缺少所选成料") else (String(sel.badge_inv_key) if missing.has("缺少对应补子") else "gold_thread")
		_resolve.set_meta("material", key)
		_resolve.text = "找回官拨料" if _order.get("lesson", false) else "定位" + str({
			"plain_cloth": "素布", "colored_cloth": "彩布", "robe_fabric": "袍料", "gold_brocade": "织金锦",
			"badge": "补子", "gold_badge": "金补", "gold_thread": "金线"
		}[key])
	if _batch:
		_resolve.visible = true
		_resolve.text = BatchPlan.MODES[_mode] + " ↻"
		_resolve.tooltip_text = "点击切换工法。精工品质 +6、工时 +40%。赶工品质 -5、工时 -35%，每三件加付一两。"
	else:
		_resolve.tooltip_text = ""
	_eval_lbl.size.x = 508 if _resolve.visible else 712

	if court:
		var qty_n := int(_order.get("batch_qty", 12))
		if blind:
			_req_lbl.text = "【官府定量 · %d 匹】\n依官样图自配材质、织法、\n提花、染色与绣花。\n呈交后由礼部核验。" % qty_n
		elif _garment_blind and _is_court_garment_order():
			var badge_g: String = {"civil": "孔雀补", "military": "虎豹补", "gold": "织金仙鹤补"}.get(_order.get("req_badge", ""), "无")
			var shape_g: Dictionary = FORMS[_find_index(FORMS, "id", String(_order.get("req_form", "")))]
			_req_lbl.text = "【官府定量 · %d 领】\n依官样图辨识布料并配齐形制。\n版型 %s · %s\n品质 ≥ %d" % [
				qty_n, String(shape_g["short"]), badge_g, int(_order.get("quality_min", 70)),
			]
		elif _is_fabric_order:
			var req_spec: Dictionary = _order.get("req_fabric_spec", fspec)
			_req_lbl.text = "【官府定量 · %d 匹】\n%s\n品质　至少 %d 分" % [qty_n, FabricSpec.format_multiline(req_spec), int(_order.get("quality_min", 65))]
		else:
			var req_spec: Dictionary = FabricSpec.spec_from_order(_order)
			var badge: String = {"civil": "孔雀补", "military": "虎豹补", "gold": "织金仙鹤补"}.get(_order.get("req_badge", ""), "无")
			var shape_item: Dictionary = FORMS[_find_index(FORMS, "id", String(_order.get("req_form", "")))]
			var cat_lbl := FabricSpec.form_category_label(String(shape_item.get("category", "robe")))
			_req_lbl.text = "【官府定量 · %d 领】\n%s\n版型　%s · %s\n补子　%s  |  品质 ≥ %d" % [
				qty_n,
				FabricSpec.format_multiline(req_spec),
				cat_lbl,
				String(shape_item["short"]),
				badge,
				int(_order.get("quality_min", 70)),
			]
	_req_lbl.tooltip_text = _req_lbl.text
	var civ_ok_msg := String(ev.get("breakdown_text", ""))
	if civ_ok_msg.is_empty():
		civ_ok_msg = "布料与版型齐备，可交付客人"
	if blind:
		if not missing.is_empty():
			_eval_lbl.text = issue
		elif not _blind_rejected_msg.is_empty():
			_eval_lbl.text = _blind_rejected_msg
		else:
			_eval_lbl.text = "依左上角官样图自配，呈交后由礼部核验"
	else:
		_eval_lbl.text = issue if issue != "" else ("核验合礼，可落印交旨" if court else civ_ok_msg)
	if _order.get("lesson", false):
		_price.text = "官拨生丝  1 份" if _is_fabric_order else "赏银  80 两"
		if not errors.is_empty() and missing.is_empty():
			if _is_fabric_order and String(errors[0]).begins_with("染色"):
				_eval_lbl.text = "老掌柜 · 第四行点「绯」，看素绢如何上色。"
			elif not _is_fabric_order and String(errors[0]).contains("孔雀"):
				_eval_lbl.text = "老掌柜 · 在「冠饰」里选孔雀，给袍子缀上胸补。"
			else:
				_eval_lbl.text = "老掌柜 · " + String(errors[0])
			issue = ""
	_eval_lbl.tooltip_text = _eval_lbl.text
	var show_err_color := (issue != "" and not blind) or (blind and (not missing.is_empty() or not _blind_rejected_msg.is_empty()))
	_eval_lbl.add_theme_color_override("font_color", COL_CINNABAR if show_err_color else COL_CARD_ACTIVE)
	if blind:
		_submit_btn.text = "呈交礼部核验"
	else:
		_submit_btn.text = ("仍要交旨" if not errors.is_empty() else "落印交旨") if court else "落印成交"
	if _batch:
		if blind:
			_submit_btn.text = "呈交礼部核验"
		else:
			_submit_btn.text = "仍要呈样" if not errors.is_empty() else "定样 · 核算用料"
			if issue.is_empty() and court:
				_eval_lbl.text = "样式合礼，确认排产后扣料，完工自动交付"
		_fabric_stock_lbl.text = "同款现货 %d 匹 · 本单需 %d 匹" % [BatchPlan.count_exact(_inventory["_stock"], fspec), CivilianMarketEngine.total_batch_count(_order)]
	if _order.get("_practice", false):
		_submit_btn.text = "核验练习"
		_eval_lbl.text = "对照官样复原衣冠，练习不扣考成、不计收益。"
	if _order.get("lesson", false):
		_submit_btn.text = "请掌柜验样" if not errors.is_empty() else ("织成首匹" if _is_fabric_order else "落印交付")
	_style_chip_btn(_submit_btn, true, not missing.is_empty() or (not court and issue != ""))
	if blind:
		_seal_lbl.text = "核验\n驳回" if not _blind_rejected_msg.is_empty() else "待呈\n官样"
	else:
		_seal_lbl.text = ("待修\n布样" if _is_fabric_order else "待修\n衣样") if issue != "" or not errors.is_empty() else ("御造\n合礼" if court else "物勒\n工名")


func _update_stage(sel: Dictionary, f: Dictionary, j_info: Dictionary, err_main: bool, err_trim: bool) -> void:
	if _is_fabric_order:
		_bolt_rect.visible = true
		_bolt_frame_rect.visible = true
		_garment_rect.visible = false
		_xiapei_rect.visible = false
		_badge_rect.visible = false
		_belt_rect.visible = false
		_headwear_rect.visible = false
		return

	_bolt_rect.visible = false
	_bolt_frame_rect.visible = false
	_garment_rect.visible = true

	var cid := String(sel["costume_id"])
	var meta: Dictionary = _tpl_meta_by_id.get(cid, {})
	var fspec: Dictionary = sel["fabric_spec"]
	var m_info := FabricSpec.find_item(FabricSpec.MATERIALS, fspec["material"])
	var w_info := FabricSpec.find_item(FabricSpec.WEAVES, fspec["weave"])

	var base_tex := _get_tex("templates/%s/base_gray.png" % cid)
	var mask_tex := _get_tex("templates/%s/mask_rgb.png" % cid)
	var ink_tex := _get_tex("templates/%s/ink_lineart.png" % cid)
	var sheen_tex := _get_tex("templates/%s/sheen_ao.png" % cid)
	var pat_tex := _get_tex("patterns/%s.png" % String(j_info["pattern_id"]))

	_garment_rect.texture = base_tex
	_garment_mat.set_shader_parameter("base_gray_tex", base_tex)
	_garment_mat.set_shader_parameter("mask_rgb_tex", mask_tex)
	_garment_mat.set_shader_parameter("ink_lineart_tex", ink_tex)
	_garment_mat.set_shader_parameter("sheen_ao_tex", sheen_tex)
	_garment_mat.set_shader_parameter("pattern_tex", pat_tex)
	# 第二段核心：直接传入第一段 SubViewport 生成的五维布料图片纹理！
	_garment_mat.set_shader_parameter("fabric_tex", _fabric_vp.get_texture())
	_garment_mat.set_shader_parameter("use_fabric_tex", 1.0)
	_garment_mat.set_shader_parameter("fabric_tile_scale", 2.0)

	_garment_mat.set_shader_parameter("main_color", sel["dye_color"])
	_garment_mat.set_shader_parameter("trim_color", sel["trim_color"])
	_garment_mat.set_shader_parameter("pattern_scale", float(j_info["scale"]))
	_garment_mat.set_shader_parameter("pattern_strength", float(j_info["strength"]))
	_garment_mat.set_shader_parameter("ramie", float(fspec["material"] == "ramie"))
	_garment_mat.set_shader_parameter("silk", float(fspec["material"] == "silk"))
	_garment_mat.set_shader_parameter("openwork_strength", float(w_info["openwork"]))
	_garment_mat.set_shader_parameter("weave_contrast", float(m_info["contrast"]))
	_garment_mat.set_shader_parameter("silk_sheen_strength", clampf(float(m_info["sheen"]) + float(w_info["sheen_add"]), 0.08, 0.85))
	var gold_str := float(w_info["gold"])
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
		_badge_rect.texture = _badge_texture(badge_art)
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
	if not visible or _receipt.visible:
		return
	var ev := _evaluate()
	if _order.get("_practice", false):
		var errors: Array = ev["ritual_errors"]
		if not errors.is_empty():
			_eval_lbl.text = "试样未合 · " + String(errors[0])
			_eval_lbl.add_theme_color_override("font_color", COL_CINNABAR)
		else:
			_show_receipt(ev)
			_letter_amount.text = "试样合礼"
			_letter_detail.text = "此为复原练习，不计入正式交付。"
		return
	var missing: Array = ev["missing"]
	if not missing.is_empty():
		return
	if bool(ev["is_court"]):
		var errs: Array = ev["ritual_errors"]
		if not errs.is_empty():
			if _is_court_fabric_blind():
				_blind_last_checked_sig = JSON.stringify((ev["sel"] as Dictionary).get("fabric_spec", {}))
				_blind_rejected_msg = "礼部核验驳回：" + String(errs[0]) + "（请对照官样重调）"
				_refresh_state()
			rejected_ritual.emit("礼部驳回：" + errs[0], 5.0)
			return
		_blind_rejected_msg = ""
		_blind_last_checked_sig = ""
	else:
		if not String(ev.get("ritual_block", "")).is_empty():
			return
	_hoop.stop()
	_cloth_sheet.hide()
	_sample_compare_sheet.hide()
	if _batch:
		hide()
	else:
		_show_receipt(ev)
	submitted.emit({
		"mode": _mode,
		"order": _order,
		"selection": ev["sel"],
		"payout": float(ev["payout"]),
		"quality": float(ev["effective_quality"]),
		"is_court": bool(ev["is_court"]),
		"is_fabric_order": bool(ev["is_fabric_order"]),
	})
