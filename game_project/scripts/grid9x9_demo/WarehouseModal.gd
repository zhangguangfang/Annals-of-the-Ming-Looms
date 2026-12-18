extends Control
class_name WarehouseModal

signal closed

const FABRIC_SHADER := preload("res://scripts/grid9x9_demo/FabricSwatch.gdshader")
const FabricSpec := preload("res://scripts/grid9x9_demo/FabricSpec.gd")
const LANDSCAPE := preload("res://assets/costumes/shanshui.png")
const COSTUME_ROOT := "res://assets/costumes/"

const COL_PAPER := Color("f6efe0")
const COL_CARD := Color("efe5ce")
const COL_TEAL := Color("214b44")
const COL_INK := Color("253632")
const COL_SUBINK := Color("59655f")
const COL_GOLD := Color("9c7c48")
const COL_BORDER := Color("c7b289")
const COL_CINNABAR := Color("9b2f24")

const PANEL_SIZE := Vector2(1380, 780)

const RAW_META := [
	{"id": "grain_food", "label": "精米口粮", "icon": "warehouse_icons/grain_food.png", "unit": "份", "use": "每季发放匠人口粮（2份/人）", "is_grain": true},
	{"id": "raw_grain", "label": "稻麦原粮", "icon": "warehouse_icons/raw_grain.png", "unit": "份", "use": "送入水力磨坊碾磨为精米口粮"},
	{"id": "cotton", "label": "雪白棉花", "icon": "warehouse_icons/cotton.png", "unit": "捆", "use": "织机坊织棉绢/棉罗/棉锦"},
	{"id": "ramie", "label": "青翠苎麻", "icon": "warehouse_icons/ramie.png", "unit": "捆", "use": "织机坊织平纹麻布（仅限绢、无提花）"},
	{"id": "plant_dye", "label": "草木染料", "icon": "warehouse_icons/plant_dye.png", "unit": "瓮", "use": "染坊草木点染正色与深紫"},
	{"id": "silkworm", "label": "桑蚕玉茧", "icon": "warehouse_icons/silkworm.png", "unit": "筐", "use": "练丝漂洗坊脱胶得熟练生丝"},
	{"id": "raw_silk", "label": "熟练生丝", "icon": "warehouse_icons/raw_silk.png", "unit": "绞", "use": "织造官用丝绢/丝罗/丝锦与补子"},
	{"id": "gold_thread", "label": "赤金线轴", "icon": "warehouse_icons/gold_thread.png", "unit": "轴", "use": "花楼织金锦与一品御用仙鹤补"},
]

const ORNAMENT_META := [
	{"id": "badge_civil", "inv_key": "badge", "label": "文官禽补（孔雀 / 白鹇）", "art": "wen_kongque", "use": "三品至五品文官圆领补服专用"},
	{"id": "badge_military", "inv_key": "badge", "label": "武官兽补（虎豹 / 麒麟）", "art": "wu_hubao", "use": "军礼武官曳撒与仪仗补服专用"},
	{"id": "badge_gold", "inv_key": "gold_badge", "label": "一品御用织金仙鹤补", "art": "wen_he", "use": "万历大典一品朝服专用（须配金线）"},
]

const BADGE_CELLS := {
	"wen_kongque": Vector2i(0, 0), "wen_baixian": Vector2i(1, 0),
	"wu_qilin": Vector2i(0, 1), "wu_hubao": Vector2i(1, 1),
}

const SECTION_TABS := [
	{"id": "all", "label": "全部总览"},
	{"id": "raw", "label": "粮农原料库"},
	{"id": "fabrics", "label": "五维布匹库"},
	{"id": "ornaments", "label": "补子冠饰库"},
	{"id": "garments", "label": "已制成衣柜"},
]

var _tex_cache: Dictionary = {}
var _serif := SystemFont.new()
var _body_font := FontVariation.new()

var _book: Control
var _tab_btns: Dictionary = {}
var _mat_filter_btns: Dictionary = {}
var _mat_filter_row: HBoxContainer
var _scroll: ScrollContainer
var _content_vbox: VBoxContainer
var _summary_lbl: Label

var _active_tab := "all"
var _mat_filter := "all"

# 最新数据快照
var _grain_val := 30.0
var _inv: Dictionary = {}
var _fabric_stock: Array[Dictionary] = []
var _garment_stock: Array[Dictionary] = []
var _phase := 1


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	get_viewport().size_changed.connect(_fit_to_viewport)
	call_deferred("_fit_to_viewport")


func _fit_to_viewport() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _book != null:
		var ratio := minf(size.x / PANEL_SIZE.x, size.y / PANEL_SIZE.y) * 0.94
		_book.scale = Vector2.ONE * ratio
		_book.position = (size - PANEL_SIZE * ratio) * 0.5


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


func _box(bg: Color, border: Color, bw: int = 1, radius: int = 6, pad_h: int = 10, pad_v: int = 8) -> StyleBoxFlat:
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


func _style_btn(b: Button, active: bool) -> void:
	var bg := COL_TEAL if active else Color("faf5e8")
	var fg := COL_PAPER if active else COL_INK
	b.add_theme_stylebox_override("normal", _box(bg, COL_TEAL if active else COL_BORDER, 1, 5, 12, 6))
	b.add_theme_stylebox_override("hover", _box(COL_TEAL.lightened(0.10), COL_GOLD, 1, 5, 12, 6))
	b.add_theme_stylebox_override("pressed", _box(COL_TEAL.darkened(0.08), COL_GOLD, 1, 5, 12, 6))
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", COL_PAPER)
	b.add_theme_color_override("font_pressed_color", COL_PAPER)


func _make_fabric_swatch_rect(fspec: Dictionary, w: float, h: float) -> ColorRect:
	var s := FabricSpec.normalize(fspec)
	var m_info := FabricSpec.find_item(FabricSpec.MATERIALS, s["material"])
	var w_info := FabricSpec.find_item(FabricSpec.WEAVES, s["weave"])
	var j_info := FabricSpec.find_item(FabricSpec.JACQUARDS, s["jacquard"])
	var d_info := FabricSpec.find_item(FabricSpec.DYES, s["dye"])
	var e_info := FabricSpec.find_item(FabricSpec.EMBROIDERIES, s["embroidery"])

	var rect := ColorRect.new()
	rect.custom_minimum_size = Vector2(w, h)
	rect.mouse_filter = MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = FABRIC_SHADER
	mat.set_shader_parameter("use_bolt_mask", 0.0)
	mat.set_shader_parameter("dye_fill", 1.0)
	mat.set_shader_parameter("weave_tex", _get_tex(FabricSpec.weave_texture_rel_path(s)))
	mat.set_shader_parameter("jacquard_tex", _get_tex("patterns/%s.png" % String(j_info["pattern_id"])))
	var emb_rel := String(e_info["file"])
	mat.set_shader_parameter("embroidery_tex", _get_tex(emb_rel) if not emb_rel.is_empty() else _get_tex("patterns/plain.png"))
	mat.set_shader_parameter("dye_color", d_info["color"])
	mat.set_shader_parameter("last_dye_color", d_info["color"])
	mat.set_shader_parameter("weave_repeat", 2.0 if String(s["material"]) == "ramie" else 2.4)
	mat.set_shader_parameter("material_contrast", float(m_info["contrast"]))
	mat.set_shader_parameter("sheen_strength", clampf(float(m_info["sheen"]) + float(w_info["sheen_add"]), 0.05, 0.95))
	mat.set_shader_parameter("openwork_strength", float(w_info["openwork"]))
	mat.set_shader_parameter("gold_strength", float(w_info["gold"]))
	mat.set_shader_parameter("jacquard_scale", float(j_info["scale"]) * 0.48)
	mat.set_shader_parameter("jacquard_strength", float(j_info["strength"]))
	mat.set_shader_parameter("embroidery_scale", float(e_info["scale"]) * 0.56)
	mat.set_shader_parameter("embroidery_strength", float(e_info["strength"]))
	rect.material = mat
	return rect


func _build_ui() -> void:
	_body_font.base_font = preload("res://assets/fonts/NotoSansSC-VF.ttf")
	_body_font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): 500}
	_serif.font_names = PackedStringArray(["KaiTi", "STKaiti", "SimSun", "Noto Serif CJK SC"])

	var backdrop := ColorRect.new()
	backdrop.color = Color("0e1918db")
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(backdrop)

	_book = Control.new()
	_book.size = PANEL_SIZE
	add_child(_book)
	_book.draw.connect(_draw_book)

	var title := Label.new()
	title.text = "官局库房总账阁   ·   可视化分库清单"
	title.position = Vector2(36, 14)
	title.size = Vector2(720, 48)
	title.add_theme_font_override("font", _serif)
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", COL_PAPER)
	_book.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "收账   Esc / I"
	close_btn.focus_mode = FOCUS_NONE
	close_btn.position = Vector2(PANEL_SIZE.x - 166, 18)
	close_btn.size = Vector2(138, 40)
	close_btn.add_theme_font_override("font", _body_font)
	close_btn.add_theme_font_size_override("font_size", 16)
	_style_btn(close_btn, false)
	close_btn.pressed.connect(func():
		hide()
		closed.emit()
	)
	_book.add_child(close_btn)

	# 分库页签栏
	var tab_row := HBoxContainer.new()
	tab_row.position = Vector2(32, 92)
	tab_row.size = Vector2(900, 42)
	tab_row.add_theme_constant_override("separation", 10)
	_book.add_child(tab_row)
	for td in SECTION_TABS:
		var tid := String(td["id"])
		var b := Button.new()
		b.text = String(td["label"])
		b.focus_mode = FOCUS_NONE
		b.add_theme_font_override("font", _body_font)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func():
			_active_tab = tid
			_rebuild_content()
		)
		tab_row.add_child(b)
		_tab_btns[tid] = b

	# 材质快捷筛选栏（布匹视图与总览可用）
	_mat_filter_row = HBoxContainer.new()
	_mat_filter_row.position = Vector2(960, 96)
	_mat_filter_row.size = Vector2(388, 36)
	_mat_filter_row.alignment = BoxContainer.ALIGNMENT_END
	_mat_filter_row.add_theme_constant_override("separation", 6)
	_book.add_child(_mat_filter_row)
	var flbl := Label.new()
	flbl.text = "布匹筛选："
	flbl.add_theme_font_override("font", _body_font)
	flbl.add_theme_font_size_override("font_size", 15)
	flbl.add_theme_color_override("font_color", COL_SUBINK)
	_mat_filter_row.add_child(flbl)
	for pair in [["all", "全部"], ["cotton", "棉"], ["ramie", "麻"], ["silk", "丝"]]:
		var fid := String(pair[0])
		var fb := Button.new()
		fb.text = String(pair[1])
		fb.focus_mode = FOCUS_NONE
		fb.add_theme_font_override("font", _body_font)
		fb.add_theme_font_size_override("font_size", 15)
		fb.pressed.connect(func():
			_mat_filter = fid
			_rebuild_content()
		)
		_mat_filter_row.add_child(fb)
		_mat_filter_btns[fid] = fb

	# 主体可滚动内容区
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(32, 148)
	_scroll.size = Vector2(PANEL_SIZE.x - 64, PANEL_SIZE.y - 214)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_book.add_child(_scroll)

	_content_vbox = VBoxContainer.new()
	_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vbox.custom_minimum_size = Vector2(PANEL_SIZE.x - 84, 0)
	_content_vbox.add_theme_constant_override("separation", 18)
	_scroll.add_child(_content_vbox)

	# 底部仓容总览栏
	_summary_lbl = Label.new()
	_summary_lbl.position = Vector2(36, PANEL_SIZE.y - 52)
	_summary_lbl.size = Vector2(PANEL_SIZE.x - 72, 36)
	_summary_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_summary_lbl.add_theme_font_override("font", _body_font)
	_summary_lbl.add_theme_font_size_override("font_size", 16)
	_summary_lbl.add_theme_color_override("font_color", COL_INK)
	_book.add_child(_summary_lbl)


func _draw_book() -> void:
	var c := _book
	c.draw_rect(Rect2(Vector2.ZERO, PANEL_SIZE), Color("f5ecd7"))
	c.draw_rect(Rect2(0, 0, PANEL_SIZE.x, 76), COL_TEAL)
	c.draw_texture_rect_region(LANDSCAPE, Rect2(10, 76, PANEL_SIZE.x - 20, PANEL_SIZE.y - 86), Rect2(Vector2(LANDSCAPE.get_size()) * 0.25, Vector2(LANDSCAPE.get_size()) * 0.50), Color(1, 1, 1, 0.10))
	var gold := Color("b5985e")
	c.draw_rect(Rect2(8, 8, PANEL_SIZE.x - 16, PANEL_SIZE.y - 16), gold, false, 1.5)
	c.draw_line(Vector2(24, 142), Vector2(PANEL_SIZE.x - 24, 142), COL_BORDER, 1.0)
	c.draw_line(Vector2(24, PANEL_SIZE.y - 58), Vector2(PANEL_SIZE.x - 24, PANEL_SIZE.y - 58), gold, 1.2)


func open_warehouse(grain_val: float, inv: Dictionary, fabric_stock: Array[Dictionary], garment_stock: Array[Dictionary], phase: int, initial_tab: String = "all") -> void:
	_grain_val = grain_val
	_inv = inv.duplicate(true)
	_fabric_stock = fabric_stock.duplicate(true)
	_garment_stock = garment_stock.duplicate(true)
	_phase = phase
	_active_tab = initial_tab
	_rebuild_content()
	visible = true
	_fit_to_viewport()


func _add_section_header(title_txt: String, sub_txt: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(5, 24)
	bar.color = COL_CINNABAR
	row.add_child(bar)
	var t := Label.new()
	t.text = title_txt
	t.add_theme_font_override("font", _serif)
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", COL_INK)
	row.add_child(t)
	var s := Label.new()
	s.text = sub_txt
	s.add_theme_font_override("font", _body_font)
	s.add_theme_font_size_override("font_size", 14)
	s.add_theme_color_override("font_color", COL_SUBINK)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	_content_vbox.add_child(row)


func _build_raw_section() -> void:
	_add_section_header("一 · 粮农原料库", "开局粮农与各阶丝染原料实存")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_content_vbox.add_child(grid)

	for meta in RAW_META:
		var qty := roundi(_grain_val) if bool(meta.get("is_grain", false)) else int(_inv.get(String(meta["id"]), 0))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_bg := Color("faf5e8") if qty > 0 else Color("ece5d5")
		card.add_theme_stylebox_override("panel", _box(card_bg, COL_GOLD if qty > 0 else COL_BORDER, 1, 8, 10, 8))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		card.add_child(hbox)

		var icon_rect := TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(58, 58)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture = _get_tex(String(meta["icon"]))
		icon_rect.modulate = Color(1, 1, 1, 1.0 if qty > 0 else 0.48)
		hbox.add_child(icon_rect)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 3)
		hbox.add_child(vb)

		var top_r := HBoxContainer.new()
		vb.add_child(top_r)
		var name_l := Label.new()
		name_l.text = String(meta["label"])
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.add_theme_font_override("font", _body_font)
		name_l.add_theme_font_size_override("font_size", 16)
		name_l.add_theme_color_override("font_color", COL_INK)
		top_r.add_child(name_l)

		var qty_l := Label.new()
		qty_l.text = "%d %s" % [qty, String(meta["unit"])]
		qty_l.add_theme_font_override("font", _serif)
		qty_l.add_theme_font_size_override("font_size", 18)
		qty_l.add_theme_color_override("font_color", COL_CINNABAR if qty > 0 else COL_SUBINK)
		top_r.add_child(qty_l)

		var desc_l := Label.new()
		desc_l.text = String(meta["use"])
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.add_theme_font_override("font", _body_font)
		desc_l.add_theme_font_size_override("font_size", 12)
		desc_l.add_theme_color_override("font_color", COL_SUBINK)
		vb.add_child(desc_l)

		grid.add_child(card)


func _build_fabrics_section() -> void:
	var shown: Array[Dictionary] = []
	for rec in _fabric_stock:
		if int(rec.get("qty", 0)) <= 0:
			continue
		var spec: Dictionary = rec.get("spec", FabricSpec.default_spec())
		if _mat_filter != "all" and String(spec.get("material", "")) != _mat_filter:
			continue
		shown.append(rec)

	_add_section_header("二 · 五维布匹库", "按「材质 → 织法 → 提花 → 染色 → 绣花」细分建档，实时呈现实物匹样（当前 %d 种）" % shown.size())

	if shown.is_empty():
		var empty := Label.new()
		empty.text = "当前筛选下暂无在库布匹。建造织机坊、草木染坊或花楼提花坊即可自动织造对应五维布料入库。"
		empty.add_theme_font_override("font", _body_font)
		empty.add_theme_font_size_override("font_size", 15)
		empty.add_theme_color_override("font_color", COL_SUBINK)
		_content_vbox.add_child(empty)
		return

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_content_vbox.add_child(grid)

	for rec in shown:
		var spec: Dictionary = FabricSpec.normalize(rec.get("spec", FabricSpec.default_spec()))
		var qty := int(rec.get("qty", 0))
		var qual := int(rec.get("quality", 65))
		var tier := String(rec.get("tier", FabricSpec.to_inventory_fabric_id(spec)))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _box(Color("faf5e8"), COL_GOLD, 1, 8, 10, 8))

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)

		# 实时布料样片视框 + 右上角数量徽章
		var sw_frame := PanelContainer.new()
		sw_frame.add_theme_stylebox_override("panel", _box(Color("e6dac0"), COL_GOLD, 1, 4, 3, 3))
		var sw_holder := Control.new()
		sw_holder.custom_minimum_size = Vector2(268, 92)
		sw_frame.add_child(sw_holder)

		var swatch := _make_fabric_swatch_rect(spec, 268, 92)
		swatch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sw_holder.add_child(swatch)

		var badge_pill := PanelContainer.new()
		badge_pill.position = Vector2(186, 6)
		badge_pill.add_theme_stylebox_override("panel", _box(Color(0.61, 0.18, 0.14, 0.92), Color("f2d79c"), 1, 4, 8, 2))
		var bp_lbl := Label.new()
		bp_lbl.text = "×%d 匹" % qty
		bp_lbl.add_theme_font_override("font", _serif)
		bp_lbl.add_theme_font_size_override("font_size", 15)
		bp_lbl.add_theme_color_override("font_color", COL_PAPER)
		badge_pill.add_child(bp_lbl)
		sw_holder.add_child(badge_pill)

		vb.add_child(sw_frame)

		# 五维顺序标签
		var tag_l := Label.new()
		tag_l.text = FabricSpec.format_tags(spec)
		tag_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tag_l.add_theme_font_override("font", _body_font)
		tag_l.add_theme_font_size_override("font_size", 14)
		tag_l.add_theme_color_override("font_color", COL_INK)
		vb.add_child(tag_l)

		# 料档与品质
		var foot := HBoxContainer.new()
		vb.add_child(foot)
		var tier_l := Label.new()
		tier_l.text = "料档：" + FabricSpec.inventory_fabric_label(tier)
		tier_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tier_l.add_theme_font_override("font", _body_font)
		tier_l.add_theme_font_size_override("font_size", 12)
		tier_l.add_theme_color_override("font_color", COL_TEAL)
		foot.add_child(tier_l)

		var q_l := Label.new()
		q_l.text = "品质 %d" % qual
		q_l.add_theme_font_override("font", _body_font)
		q_l.add_theme_font_size_override("font_size", 12)
		q_l.add_theme_color_override("font_color", COL_SUBINK)
		foot.add_child(q_l)

		grid.add_child(card)


func _build_ornaments_section() -> void:
	_add_section_header("三 · 补子冠饰库", "裁绣成衣坊织绣之明代整方文禽武兽补子")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	_content_vbox.add_child(grid)

	for om in ORNAMENT_META:
		var qty := int(_inv.get(String(om["inv_key"]), 0))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _box(Color("faf5e8") if qty > 0 else Color("ece5d5"), COL_GOLD if qty > 0 else COL_BORDER, 1, 8, 12, 10))
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		card.add_child(hbox)

		var tex_r := TextureRect.new()
		tex_r.custom_minimum_size = Vector2(76, 76)
		tex_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_r.texture = _badge_texture(String(om["art"]))
		tex_r.modulate = Color(1, 1, 1, 1.0 if qty > 0 else 0.45)
		hbox.add_child(tex_r)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 4)
		hbox.add_child(vb)

		var nl := Label.new()
		nl.text = String(om["label"])
		nl.add_theme_font_override("font", _body_font)
		nl.add_theme_font_size_override("font_size", 16)
		nl.add_theme_color_override("font_color", COL_INK)
		vb.add_child(nl)

		var ql := Label.new()
		ql.text = "在库 %d 枚" % qty
		ql.add_theme_font_override("font", _serif)
		ql.add_theme_font_size_override("font_size", 18)
		ql.add_theme_color_override("font_color", COL_CINNABAR if qty > 0 else COL_SUBINK)
		vb.add_child(ql)

		var ul := Label.new()
		ul.text = String(om["use"])
		ul.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ul.add_theme_font_override("font", _body_font)
		ul.add_theme_font_size_override("font_size", 12)
		ul.add_theme_color_override("font_color", COL_SUBINK)
		vb.add_child(ul)

		grid.add_child(card)


func _build_garments_section() -> void:
	_add_section_header("四 · 已制成衣柜与交付图录", "本局已落印交付之官造匹料、官造成衣与民间定制（共 %d 批）" % _garment_stock.size())
	if _garment_stock.is_empty():
		var empty := Label.new()
		empty.text = "尚未落印交付任何官造匹料或成衣。前往顶部敕令或右侧民单完成首笔落印后，成品样图将自动归档陈列于此。"
		empty.add_theme_font_override("font", _body_font)
		empty.add_theme_font_size_override("font_size", 15)
		empty.add_theme_color_override("font_color", COL_SUBINK)
		_content_vbox.add_child(empty)
		return

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	_content_vbox.add_child(grid)

	for g in _garment_stock:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _box(Color("faf5e8"), COL_GOLD, 1, 8, 10, 8))
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		card.add_child(hbox)

		var is_fab := String(g.get("order_type", "garment")) == "fabric"
		if is_fab:
			var sw := _make_fabric_swatch_rect(g.get("fabric_spec", FabricSpec.default_spec()), 72, 86)
			hbox.add_child(sw)
		else:
			var cid := String(g.get("costume_id", "costume_daopao"))
			var tr := TextureRect.new()
			tr.custom_minimum_size = Vector2(72, 86)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture = _get_tex("templates/%s/preview_default.png" % cid)
			hbox.add_child(tr)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 3)
		hbox.add_child(vb)

		var tl := Label.new()
		tl.text = String(g.get("title", "成品"))
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.add_theme_font_override("font", _body_font)
		tl.add_theme_font_size_override("font_size", 15)
		tl.add_theme_color_override("font_color", COL_INK)
		vb.add_child(tl)

		var ftags := Label.new()
		ftags.text = String(g.get("fabric_tags", ""))
		ftags.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ftags.add_theme_font_override("font", _body_font)
		ftags.add_theme_font_size_override("font_size", 12)
		ftags.add_theme_color_override("font_color", COL_TEAL)
		vb.add_child(ftags)

		var pl := Label.new()
		pl.text = "%d%s · 品%d · %d两" % [int(g.get("qty", 1)), "匹" if is_fab else "件", int(g.get("quality", 70)), int(g.get("payout", 0))]
		pl.tooltip_text = "排产支出 %d 两（补料与赶工）" % int(g.get("cost", 0))
		pl.add_theme_font_override("font", _body_font)
		pl.add_theme_font_size_override("font_size", 13)
		pl.add_theme_color_override("font_color", COL_CINNABAR)
		vb.add_child(pl)

		grid.add_child(card)


func _rebuild_content() -> void:
	for ch in _content_vbox.get_children():
		ch.queue_free()

	# 统计各分库总数
	var raw_total := roundi(_grain_val)
	for m in RAW_META:
		if not bool(m.get("is_grain", false)):
			raw_total += int(_inv.get(String(m["id"]), 0))
	var fab_bolts := 0
	var fab_kinds := 0
	for r in _fabric_stock:
		var q := int(r.get("qty", 0))
		if q > 0:
			fab_bolts += q
			fab_kinds += 1
	var orn_total := int(_inv.get("badge", 0)) + int(_inv.get("gold_badge", 0))

	for td in SECTION_TABS:
		var tid := String(td["id"])
		var b: Button = _tab_btns[tid]
		var lbl := String(td["label"])
		match tid:
			"raw": lbl += " (%d)" % raw_total
			"fabrics": lbl += " (%d种/%d匹)" % [fab_kinds, fab_bolts]
			"ornaments": lbl += " (%d)" % orn_total
			"garments": lbl += " (%d)" % _garment_stock.size()
		b.text = lbl
		_style_btn(b, tid == _active_tab)

	_mat_filter_row.visible = _active_tab in ["all", "fabrics"]
	for fid in _mat_filter_btns:
		_style_btn(_mat_filter_btns[fid], String(fid) == _mat_filter)

	if _active_tab == "all" or _active_tab == "raw":
		_build_raw_section()
	if _active_tab == "all" or _active_tab == "fabrics":
		_build_fabrics_section()
	if _active_tab == "all" or _active_tab == "ornaments":
		_build_ornaments_section()
	if _active_tab == "all" or _active_tab == "garments":
		_build_garments_section()

	_summary_lbl.text = "仓容总览：粮农原料 %d 件   ｜   五维细分布匹 %d 种共 %d 匹（素布 %d · 彩布 %d · 袍料 %d · 织金锦 %d）   ｜   在库补子 %d 枚   ｜   已交付成品 %d 件" % [
		raw_total, fab_kinds, fab_bolts,
		int(_inv.get("plain_cloth", 0)), int(_inv.get("colored_cloth", 0)),
		int(_inv.get("robe_fabric", 0)), int(_inv.get("gold_brocade", 0)),
		orn_total, _garment_stock.size(),
	]
