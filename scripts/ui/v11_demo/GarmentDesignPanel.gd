extends PanelContainer

## Standalone clothing design panel for the Ming Zhizao demo.
##
## The form and preview can be explored without game rules. Confirmation stays
## disabled until `res://data/ming_rules_reference.json` supplies the required
## shape, dye, rank, accessory, and forbidden-motif tables described by v1.1.

signal design_confirmed(design: Dictionary)
signal preview_updated(design: Dictionary)
signal design_cancelled

@export_file("*.json") var rules_path := "res://data/ming_rules_reference.json"
@export var hide_after_confirm := true

const FALLBACK_SHAPES := [
	{"id": "common_robe", "name": "百姓素衣", "scope": "civilian", "silhouette": "robe"},
	{"id": "scholar_robe", "name": "士人交领道袍", "scope": "civilian", "silhouette": "robe"},
	{"id": "official_round_collar", "name": "文武圆领补服", "scope": "official", "silhouette": "round"},
	{"id": "military_yesa", "name": "武官曳撒", "scope": "military", "silhouette": "yesa"},
	{"id": "military_padded_coat", "name": "军用战袍胖袄", "scope": "military", "silhouette": "short"},
	{"id": "womens_daily_attire", "name": "女子日常长袄·马面裙", "scope": "civilian", "wearer_class": "commoner", "silhouette": "skirt", "unlock_phase": 1},
	{"id": "female_wedding_attire", "name": "女子昏礼吉服", "scope": "wedding", "wearer_class": "civilian_or_mingfu_by_order", "silhouette": "skirt", "unlock_phase": 1, "unlock_era_index": 2},
	{"id": "female_wedding_cape", "name": "昏礼大袖霞帔", "scope": "wedding", "wearer_class": "civilian_or_mingfu_by_order", "silhouette": "cape", "unlock_phase": 1, "unlock_era_index": 2}
]

const FALLBACK_COLORS := [
	{"id": "plain_white", "name": "素白", "hex": "#e8dfc9", "forbidden": false},
	{"id": "scarlet_feihong", "name": "绯红", "hex": "#9e2a22", "forbidden": false},
	{"id": "azure_qing", "name": "官青", "hex": "#223a52", "forbidden": false},
	{"id": "official_green", "name": "官绿", "hex": "#3b6b52", "forbidden": false},
	{"id": "deep_black_xuan", "name": "玄色", "hex": "#1f2024", "forbidden": false}
]

const FALLBACK_BADGES := [
	"无补", "仙鹤", "锦鸡", "孔雀", "云雁", "白鹇", "鹭鸶", "鸂鶒", "黄鹂", "鹌鹑/练雀",
	"狮子", "虎豹", "熊罴", "彪", "犀牛", "海马"
]
const FALLBACK_HEADWEAR := ["未指定冠帽"]
const FALLBACK_BELTS := ["素带", "玉带", "花犀带", "金钑花带", "素金带", "银钑花带", "素银带", "乌角带"]
const FALLBACK_MOTIFS := [
	{"id": "plain", "name": "素面", "forbidden": false},
	{"id": "cloud", "name": "云气纹", "forbidden": false},
	{"id": "branch_flower", "name": "缠枝花纹", "forbidden": false},
	{"id": "sea_cliff", "name": "海水江崖纹", "forbidden": false}
]
const FORBIDDEN_COLOR_GROUPS := [["imperial_yellow", "明黄", "明黄色"]]
const FORBIDDEN_MOTIF_GROUPS := [["dragon", "dragon_motif", "five_clawed_dragon", "fiveclaweddragon", "五爪龙", "五爪龙纹", "龙纹"]]
const MATERIAL_CATALOG := [
	{"id": "cotton_cloth", "name": "棉布", "phase": 1},
	{"id": "ramie_cloth", "name": "苎麻布", "phase": 1},
	{"id": "colored_cloth", "name": "草木染彩布", "phase": 2},
	{"id": "robe_fabric", "name": "官用袍料", "phase": 3},
	{"id": "brocade_robe_fabric", "name": "妆花袍料", "phase": 4},
	{"id": "gold_brocade_robe_fabric", "name": "织金袍料", "phase": 4}
]

const INK := Color("#33291f")
const PAPER := Color("#f1e8d5")
const MUTED := Color("#746752")
const OCHRE := Color("#b68b4d")

var rules_ready := false
var rules_message := ""
var accessories_are_placeholders := true
var reference: Dictionary = {}
var forbidden_color_keys: Array[String] = []
var forbidden_motif_keys: Array[String] = []
var order_requirements: Dictionary = {}
var material_quality := -1
var gold_thread_available := false
var market_base_value := -1.0
var market_era_multiplier := 1.0
var material_phase := 1
var current_era_index := 0
var material_inventory: Dictionary = {}
var material_entries: Array[Dictionary] = []
var shape_entries: Array[Dictionary] = []
var color_entries: Array[Dictionary] = []
var badge_entries: Array[String] = []
var headwear_entries: Array[String] = []
var belt_entries: Array[String] = []
var motif_entries: Array[Dictionary] = []
var rank_rows: Dictionary = {}

var shape_select: OptionButton
var color_select: OptionButton
var role_select: OptionButton
var order_select: OptionButton
var customer_select: OptionButton
var material_select: OptionButton
var rank_select: OptionButton
var badge_select: OptionButton
var headwear_select: OptionButton
var belt_select: OptionButton
var motif_select: OptionButton
var preview: GarmentCanvas
var status_label: Label
var rule_label: Label
var quality_label: Label
var quote_label: Label
var gold_thread_toggle: CheckBox
var confirm_button: Button


func _ready() -> void:
	custom_minimum_size = Vector2(820.0, 580.0)
	_load_reference()
	_build_catalogs()
	_build_ui()
	_apply_defaults()
	_refresh_design()
	visible = false


func open_panel(initial_design: Dictionary = {}) -> void:
	visible = true
	if not initial_design.is_empty():
		_apply_design(initial_design)
	_refresh_design()


func close_panel() -> void:
	visible = false
	design_cancelled.emit()


func get_design() -> Dictionary:
	return _collect_design()


## Pass the current order and available workshop output from the main game.
## Recognized requirement keys include garment_form_id, rank, required_color_id,
## required_badge_id, requires_gold_thread, and minimum_quality.
func set_order_context(requirements: Dictionary, has_gold_thread: bool = false) -> void:
	order_requirements = requirements.duplicate(true)
	current_era_index = clampi(int(requirements.get("era_index", 0)), 0, 2)
	gold_thread_available = has_gold_thread
	if is_instance_valid(gold_thread_toggle):
		gold_thread_toggle.disabled = not gold_thread_available
		if not gold_thread_available:
			gold_thread_toggle.button_pressed = false
	if is_instance_valid(shape_select):
		_rebuild_shape_options()
	_refresh_design()


## Inventory is keyed by intermediate product id. Only unlocked materials with
## stock are offered to the player, and the selected material supplies its quality.
func set_material_inventory(inventory: Dictionary, phase: int) -> void:
	material_inventory = inventory.duplicate(true)
	material_phase = clampi(phase, 1, 4)
	_build_material_entries()
	if is_instance_valid(material_select):
		_rebuild_material_options()
	if is_instance_valid(shape_select):
		_rebuild_shape_options()
	_refresh_design()


## The main simulation can replace the estimate inputs with the current stock value
## and era bonus. The panel applies the GDD's customer fit and quality factors.
func set_market_context(base_material_labor_value: float, era_fashion_multiplier: float = 1.0) -> void:
	market_base_value = base_material_labor_value
	market_era_multiplier = clampf(era_fashion_multiplier, 0.9, 1.3)
	_refresh_design()


func confirm_design() -> bool:
	_refresh_design()
	var validation := _validate_design(_collect_design())
	if not bool(validation.valid):
		return false
	design_confirmed.emit(_collect_design())
	if hide_after_confirm:
		visible = false
	return true


func _load_reference() -> void:
	rules_ready = false
	if not FileAccess.file_exists(rules_path):
		rules_message = "礼制规则表缺失，仅开放服饰画样预览。补齐 ming_rules_reference.json 后可校验并确认。"
		return
	var parser := JSON.new()
	var parse_error := parser.parse(FileAccess.get_file_as_string(rules_path))
	if parse_error != OK or not (parser.data is Dictionary):
		rules_message = "礼制规则表无法解析，仅开放服饰画样预览。"
		return
	reference = parser.data
	var shape_source: Variant = _first_value(reference, ["garment_forms", "garment_shapes", "shape_definitions", "forms"])
	var dye_source: Variant = _first_value(reference, ["colors", "dye_recipes"])
	var ranks_source: Variant = reference.get("rank_dress_code", [])
	var headwear_source: Variant = _first_value(reference, ["headwear_table", "headwear", "cap_table"])
	var belt_source: Variant = _first_value(reference, ["belt_table", "belts", "leather_belt_table"])
	var motif_source: Variant = _first_value(reference, ["motif_table", "patterns", "motifs"])
	var forbidden_designs: Dictionary = reference.get("forbidden_designs", {})
	var forbidden_color_source: Variant = _first_value(reference, ["forbidden_colors", "forbidden_color_ids"])
	var forbidden_motif_source: Variant = _first_value(reference, ["forbidden_motifs", "forbidden_patterns", "forbidden_pattern_ids"])
	if forbidden_color_source == null:
		forbidden_color_source = forbidden_designs.get("colors", [])
	if forbidden_motif_source == null:
		forbidden_motif_source = forbidden_designs.get("patterns", [])
	forbidden_color_keys = _string_list(forbidden_color_source)
	forbidden_motif_keys = _string_list(forbidden_motif_source)

	shape_entries = _normalize_shapes(shape_source)
	color_entries = _normalize_colors(dye_source)
	if reference.has("rank_colors") and reference.has("badge_catalog"):
		_build_rank_index_from_catalogs(reference.get("rank_colors", {}), reference.get("badge_catalog", {}))
		badge_entries = _extract_catalog_badges(reference.get("badge_catalog", {}))
	else:
		_build_rank_index(ranks_source)
		badge_entries = _extract_badges(ranks_source)
	headwear_entries = _normalize_names(headwear_source)
	belt_entries = _normalize_names(belt_source)
	if belt_entries.is_empty():
		belt_entries = _extract_belts(ranks_source)
	motif_entries = _normalize_motifs(motif_source, forbidden_motif_keys)
	_mark_forbidden_colors(forbidden_color_keys)
	accessories_are_placeholders = headwear_entries.is_empty() or belt_entries.is_empty()
	if headwear_entries.is_empty():
		for fallback_headwear: String in FALLBACK_HEADWEAR:
			headwear_entries.append(fallback_headwear)
	if belt_entries.is_empty():
		for fallback_belt: String in FALLBACK_BELTS:
			belt_entries.append(fallback_belt)

	var has_complete_rank_table := rank_rows.size() >= 9
	var has_forbidden_motifs := not forbidden_motif_keys.is_empty() or _has_forbidden_motif(motif_entries)
	var has_forbidden_colors := not forbidden_color_keys.is_empty() or _has_forbidden_color(color_entries)
	var has_badge_catalog := _catalog_has_complete_badges(reference.get("badge_catalog", {})) or _rank_rows_have_badges()
	var has_garment_forms := shape_entries.size() >= 5
	rules_ready = has_garment_forms and color_entries.size() >= 4 and has_complete_rank_table and has_badge_catalog and has_forbidden_motifs and has_forbidden_colors
	if rules_ready:
		rules_message = "礼制规则已载入。形制、品级袍色、文禽/武兽补子及禁用纹色参与核验。"
		if accessories_are_placeholders:
			rules_message += "冠帽与革带暂用展示选项。"
	else:
		rules_message = "礼制规则表条目不完整，画样可预览，确认按钮暂不可用。"


func _build_catalogs() -> void:
	_build_material_entries()
	if shape_entries.size() < 5:
		shape_entries = []
		for shape in FALLBACK_SHAPES:
			shape_entries.append(shape.duplicate(true))
	if color_entries.size() < 4:
		color_entries = []
		for color in FALLBACK_COLORS:
			color_entries.append(color.duplicate(true))
	if badge_entries.is_empty():
		for fallback_badge: Dictionary in FALLBACK_BADGES:
			badge_entries.append(fallback_badge.duplicate(true))
	if headwear_entries.is_empty():
		for fallback_headwear: String in FALLBACK_HEADWEAR:
			headwear_entries.append(fallback_headwear)
	if belt_entries.is_empty():
		for fallback_belt: String in FALLBACK_BELTS:
			belt_entries.append(fallback_belt)
	if motif_entries.is_empty():
		for motif in FALLBACK_MOTIFS:
			motif_entries.append(motif.duplicate(true))
	var allowed_colors: Array[Dictionary] = []
	for color in color_entries:
		if not _is_forbidden_design_entry(color, forbidden_color_keys, "color"):
			allowed_colors.append(color)
	color_entries = allowed_colors
	var allowed_motifs: Array[Dictionary] = []
	for motif in motif_entries:
		if not _is_forbidden_design_entry(motif, forbidden_motif_keys, "motif"):
			allowed_motifs.append(motif)
	motif_entries = allowed_motifs
	_add_missing_shapes()


func _build_ui() -> void:
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#f1e8d5")
	panel_style.border_color = Color("#9e7747")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	panel_style.content_margin_left = 14.0
	panel_style.content_margin_right = 14.0
	panel_style.content_margin_top = 12.0
	panel_style.content_margin_bottom = 12.0
	add_theme_stylebox_override("panel", panel_style)
	add_theme_color_override("font_color", INK)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	margin.add_child(body)

	var header := HBoxContainer.new()
	header.add_child(_label("衣冠画样 · 规范设计台", 21, INK))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close_button := _button("收起", Color("#76593a"))
	close_button.pressed.connect(close_panel)
	header.add_child(close_button)
	body.add_child(header)
	body.add_child(_label("调整形制、正色、补子与冠带。合礼设计可用于民间礼俗订单或官府敕令。", 13, MUTED))

	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 16)
	main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(main_row)

	preview = GarmentCanvas.new()
	preview.custom_minimum_size = Vector2(340.0, 430.0)
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_row.add_child(preview)

	var options_scroll := ScrollContainer.new()
	options_scroll.custom_minimum_size = Vector2(390.0, 0.0)
	options_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_row.add_child(options_scroll)
	var options := VBoxContainer.new()
	options.add_theme_constant_override("separation", 5)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_scroll.add_child(options)

	order_select = _option_row(options, "订单性质", ["民间礼俗订单", "官府敕令"])
	customer_select = _option_row(options, "民间客群", ["百姓日用", "士人冠礼/乡试", "良家昏礼", "命妇礼服"])
	role_select = _option_row(options, "穿着身份", ["民间礼俗", "文官", "武官", "京营将士", "命妇/昏礼"])
	shape_select = _option_row(options, "服装形制", _available_shape_entries())
	material_select = _option_row(options, "选用袍料", material_entries)
	rank_select = _option_row(options, "官员品级", ["1 品", "2 品", "3 品", "4 品", "5 品", "6 品", "7 品", "8 品", "9 品"])
	color_select = _option_row(options, "草木正色", _color_names())
	motif_select = _option_row(options, "衣料纹样", _motif_names())
	badge_select = _option_row(options, "补子纹样", badge_entries)
	headwear_select = _option_row(options, "冠帽", headwear_entries)
	belt_select = _option_row(options, "革带", belt_entries)

	status_label = _label("", 13, Color("#45634a"))
	status_label.custom_minimum_size.y = 42.0
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	options.add_child(status_label)
	quality_label = _label("袍料品质：%d / 100" % material_quality, 12, MUTED)
	options.add_child(quality_label)
	quote_label = _label("民间参考估价：", 13, Color("#835d24"))
	quote_label.custom_minimum_size.y = 36.0
	options.add_child(quote_label)
	gold_thread_toggle = CheckBox.new()
	gold_thread_toggle.text = "织金用线"
	gold_thread_toggle.disabled = not gold_thread_available
	gold_thread_toggle.add_theme_color_override("font_color", INK)
	gold_thread_toggle.toggled.connect(_on_gold_thread_toggled)
	options.add_child(gold_thread_toggle)
	rule_label = _label(rules_message, 11, MUTED)
	rule_label.custom_minimum_size.y = 52.0
	rule_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	options.add_child(rule_label)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)
	var cancel_button := _button("取消", Color("#716650"))
	cancel_button.pressed.connect(close_panel)
	footer.add_child(cancel_button)
	confirm_button = _button("确认画样", Color("#7f4d35"))
	confirm_button.pressed.connect(confirm_design)
	footer.add_child(confirm_button)
	body.add_child(footer)

	for option in [order_select, customer_select, role_select, shape_select, material_select, rank_select, color_select, motif_select, badge_select, headwear_select, belt_select]:
		option.item_selected.connect(_on_selection_changed)


func _apply_defaults() -> void:
	_select_item(order_select, "民间礼俗订单")
	_select_item(customer_select, "百姓日用")
	_select_item(role_select, "民间礼俗")
	_select_item_by_metadata(shape_select, "id", "commoner_plain_clothes")
	_select_item_by_metadata(color_select, "id", "plain")
	if material_select.item_count > 0:
		material_select.select(0)
	_select_item(rank_select, "9 品")
	_select_item(color_select, "素白")
	_select_item(motif_select, "素面")
	_select_item(badge_select, "无补")
	_select_item(headwear_select, "未指定冠帽")
	_select_item(belt_select, "素带")


func _apply_design(design: Dictionary) -> void:
	_select_item_by_metadata(shape_select, "id", str(design.get("shape_id", "")))
	_select_item_by_metadata(color_select, "id", str(design.get("color_id", "")))
	_select_item(rank_select, "%d 品" % int(design.get("rank", 9)))
	_select_item(role_select, str(design.get("identity", "民间礼俗")))
	_select_item(order_select, str(design.get("order_type", "民间礼俗订单")))
	_select_item(badge_select, str(design.get("badge", "无补")))
	_select_item(headwear_select, str(design.get("headwear", "未指定冠帽")))
	_select_item(belt_select, str(design.get("belt", "素带")))
	_select_item(motif_select, str(design.get("motif_id", "plain")))


func _on_selection_changed(_index: int) -> void:
	_refresh_design()


func _on_gold_thread_toggled(_pressed: bool) -> void:
	_refresh_design()


func _refresh_design() -> void:
	if not is_instance_valid(preview):
		return
	var design := _collect_design()
	preview.set_design(
		str(design.shape_name),
		Color.from_string(str(design.color_hex), Color("#e8dfc9")),
		str(design.badge),
		int(design.rank),
		str(design.motif_name),
		str(design.silhouette),
		bool(design.gold_thread)
	)
	var validation := _validate_design(design)
	status_label.text = str(validation.reason)
	status_label.add_theme_color_override("font_color", Color("#49634b") if validation.valid else Color("#984a3e"))
	if int(design.quality) >= 0:
		quality_label.text = "袍料品质：%d / 100" % int(design.quality)
		quality_label.add_theme_color_override("font_color", Color("#49634b") if int(design.quality) >= 70 else Color("#984a3e"))
	else:
		quality_label.text = "袍料品质：待产线验收"
		quality_label.add_theme_color_override("font_color", MUTED)
	var is_civilian_order := str(design.order_type) == "民间礼俗订单"
	if is_instance_valid(customer_select) and is_instance_valid(customer_select.get_parent()):
		customer_select.get_parent().visible = is_civilian_order
	quote_label.visible = is_civilian_order
	if is_civilian_order and bool(design.quote_available):
		quote_label.text = "民间参考估价：%.1f 两  ·  契合 %.2f" % [float(design.estimated_price), float(design.customer_fit)]
	elif is_civilian_order:
		quote_label.text = "估价待接入本批袍料品质与料工值。"
	else:
		quote_label.text = "朝廷敕令按任务验收，不作民间交易估价。"
	rule_label.text = rules_message
	confirm_button.disabled = not bool(validation.valid)
	confirm_button.tooltip_text = "规则数据完整且画样合礼后可确认" if not validation.valid else "确认当前服饰画样"
	preview_updated.emit(design)


func _collect_design() -> Dictionary:
	var shape_data := _selected_metadata(shape_select)
	var color_data := _selected_metadata(color_select)
	var motif_data := _selected_metadata(motif_select)
	var rank_text := rank_select.get_item_text(rank_select.selected) if rank_select and rank_select.selected >= 0 else "9 品"
	var role_name := _selected_text(role_select)
	var official_type := _selected_text(order_select)
	var badge := _selected_text(badge_select)
	var headwear := _selected_text(headwear_select)
	var belt := _selected_text(belt_select)
	var customer := _selected_text(customer_select)
	var fit := _customer_fit(customer, str(shape_data.get("id", "")))
	var material_data := _selected_metadata(material_select)
	var selected_quality := int(material_data.get("quality", material_quality))
	if selected_quality >= 0:
		selected_quality = clampi(selected_quality, 0, 100)
	var quality_multiplier := lerpf(0.8, 1.45, float(selected_quality) / 100.0) if selected_quality >= 0 else 0.0
	var base_value := float(material_data.get("base_value", market_base_value))
	var quote_available := base_value >= 0.0 and selected_quality >= 0
	var estimated_price := base_value * fit * quality_multiplier * market_era_multiplier if quote_available else 0.0
	var selected_rank := int(rank_text.get_slice(" ", 0))
	var rank_data: Dictionary = rank_rows.get(selected_rank, {})
	var badge_class := "civil" if role_name == "文官" else ("military" if role_name == "武官" else "")
	var badge_id_key := "civil_badge_id" if badge_class == "civil" else "military_badge_id"
	var badge_name_key := "civil_badge" if badge_class == "civil" else "military_badge"
	var badge_id := str(rank_data.get(badge_id_key, "")) if str(rank_data.get(badge_name_key, "")) == badge else ""
	return {
		"order_type": official_type,
		"identity": role_name,
		"customer": customer,
		"material_id": str(material_data.get("id", "")),
		"material_name": str(material_data.get("name", "")),
		"material_quantity": int(material_data.get("quantity", 0)),
		"customer_fit": fit,
		"quality_multiplier": quality_multiplier,
		"era_fashion_multiplier": market_era_multiplier,
		"estimated_price": estimated_price,
		"quote_available": quote_available,
		"shape_id": str(shape_data.get("id", "common_robe")),
		"form_id": str(shape_data.get("id", "common_robe")),
		"garment_form_id": str(shape_data.get("id", "common_robe")),
		"shape_name": str(shape_data.get("name", _selected_text(shape_select))),
		"silhouette": str(shape_data.get("silhouette", "robe")),
		"scope": str(shape_data.get("scope", "civilian")),
		"wearer_class": str(shape_data.get("wearer_class", "")),
		"color_id": str(color_data.get("id", "plain_white")),
		"color_name": str(color_data.get("name", _selected_text(color_select))),
		"color_hex": str(color_data.get("hex", "#e8dfc9")),
		"color_forbidden": bool(color_data.get("forbidden", false)),
		"motif_id": str(motif_data.get("id", "plain")),
		"motif_name": str(motif_data.get("name", _selected_text(motif_select))),
		"motif_forbidden": bool(motif_data.get("forbidden", false)),
		"badge": badge,
		"badge_class": badge_class,
		"badge_id": badge_id,
		"rank": selected_rank,
		"headwear": headwear,
		"belt": belt,
		"quality": selected_quality,
		"gold_thread": is_instance_valid(gold_thread_toggle) and gold_thread_toggle.button_pressed,
		"rules_ready": rules_ready
	}


func _customer_fit(customer: String, shape_id: String) -> float:
	match customer:
		"百姓日用":
			return 1.45 if shape_id == "commoner_plain_clothes" else 0.85
		"士人冠礼/乡试":
			return 1.55 if shape_id == "scholar_dao_robe" else 0.78
		"良家昏礼":
			return 1.6 if shape_id in ["female_wedding_attire", "female_wedding_cape"] else 0.74
		"命妇礼服":
			return 1.5 if shape_id in ["female_wedding_attire", "female_wedding_cape"] else 0.8
	return 1.0


func _is_silk_fabric(material_id: String) -> bool:
	return material_id in ["robe_fabric", "brocade_robe_fabric", "gold_brocade_robe_fabric"]


func _build_material_entries() -> void:
	material_entries.clear()
	for item in MATERIAL_CATALOG:
		var product_id := str(item.id)
		var inventory_value: Variant = material_inventory.get(product_id, {})
		var quantity := int(inventory_value.get("quantity", 0)) if inventory_value is Dictionary else int(inventory_value)
		if quantity <= 0 or int(item.phase) > material_phase:
			continue
		var entry: Dictionary = item.duplicate(true)
		entry["quantity"] = quantity
		entry["quality"] = int(inventory_value.get("quality", -1)) if inventory_value is Dictionary else -1
		entry["base_value"] = float(inventory_value.get("base_value", -1.0)) if inventory_value is Dictionary else -1.0
		entry["name"] = "%s  ·  库存 %d 匹" % [str(item.name), quantity]
		material_entries.append(entry)
	if material_entries.is_empty():
		material_entries.append({"id": "", "name": "无可用袍料", "quality": -1, "quantity": 0, "base_value": -1.0})


func _rebuild_material_options() -> void:
	material_select.clear()
	for entry in material_entries:
		material_select.add_item(str(entry.name))
		material_select.set_item_metadata(material_select.item_count - 1, entry.duplicate(true))
	material_select.select(0)


func _validate_design(design: Dictionary) -> Dictionary:
	if not rules_ready:
		return {"valid": false, "reason": "礼制核验：%s" % rules_message}
	if not _shape_is_available(str(design.shape_id)):
		return {"valid": false, "reason": "礼制核验：该服饰形制尚未随当前时代开放。"}
	var role := str(design.identity)
	var order_type := str(design.order_type)
	var material_id := str(design.material_id)
	if int(design.material_quantity) <= 0:
		return {"valid": false, "reason": "库存不足：没有可用于画样的布匹或袍料。"}
	if int(design.quality) < 0:
		return {"valid": false, "reason": "工艺核验：该批袍料尚未载入生产品质。"}
	if order_type == "官府敕令" and role == "民间礼俗":
		return {"valid": false, "reason": "礼制核验：官府敕令需指定文官、武官或京营将士身份。"}
	if role == "命妇/昏礼" and order_type == "官府敕令":
		return {"valid": false, "reason": "礼制核验：命妇与昏礼服饰通过对应礼俗定制单承制。"}
	if role in ["文官", "武官", "京营将士"] and order_type != "官府敕令":
		return {"valid": false, "reason": "礼制核验：官员与京营服饰须按敕令承制。"}
	if role == "民间礼俗" and str(design.wearer_class) not in ["commoner", "scholar", "civilian_or_mingfu_by_order"]:
		return {"valid": false, "reason": "礼制核验：民间订单须选择百姓素服或士人道袍形制。"}
	if role == "文官" and str(design.shape_id) != "civil_official_round_collar_robe":
		return {"valid": false, "reason": "礼制核验：文官敕令须选圆领补服。"}
	if role == "武官" and str(design.shape_id) != "military_official_ye_sa":
		return {"valid": false, "reason": "礼制核验：武官敕令须选武官曳撒。"}
	if role == "京营将士" and str(design.shape_id) != "military_fat_jacket":
		return {"valid": false, "reason": "礼制核验：京营军需须选军用胖袄或战袍。"}
	if role == "命妇/昏礼" and str(design.wearer_class) != "civilian_or_mingfu_by_order":
		return {"valid": false, "reason": "礼制核验：命妇/昏礼订单须选对应礼服形制。"}
	if role in ["文官", "武官", "命妇/昏礼"] and not _is_silk_fabric(material_id):
		return {"valid": false, "reason": "工艺核验：官服与昏礼华服须使用生丝织成的袍料。"}
	if role == "京营将士" and material_id not in ["cotton_cloth", "ramie_cloth", "colored_cloth"]:
		return {"valid": false, "reason": "工艺核验：京营军需须使用棉布、苎麻布或草木染彩布。"}
	if bool(design.color_forbidden):
		return {"valid": false, "reason": "礼制核验：所选颜色标注为禁用色，不能落印。"}
	if bool(design.motif_forbidden):
		return {"valid": false, "reason": "礼制核验：所选纹样属于禁用纹样，不能落印。"}
	if role in ["民间礼俗", "京营将士", "命妇/昏礼"] and str(design.badge) != "无补":
		return {"valid": false, "reason": "礼制核验：民间礼俗服不得使用官员补子。"}
	if role == "文官" or role == "武官":
		var row: Dictionary = rank_rows.get(int(design.rank), {})
		if row.is_empty():
			return {"valid": false, "reason": "礼制核验：缺少所选品级的冠服条目。"}
		var expected_color := str(row.get("robe_color", ""))
		if not _color_matches(expected_color, str(design.color_id)):
			return {"valid": false, "reason": "礼制核验：颜色不符合%d品冠服色制。" % int(design.rank)}
		var expected_badge := str(row.get("civil_badge" if role == "文官" else "military_badge", ""))
		if not _badge_matches(expected_badge, str(design.badge)):
			return {"valid": false, "reason": "礼制核验：补子与所选身份、品级不符。"}
		var expected_belt := str(row.get("belt", ""))
		if expected_belt != "" and str(design.belt) != expected_belt:
			return {"valid": false, "reason": "礼制核验：革带与所选品级不符。"}
	if not _name_in_list(str(design.headwear), headwear_entries):
		return {"valid": false, "reason": "礼制核验：冠帽不在已载入的规范目录中。"}
	if not _name_in_list(str(design.belt), belt_entries):
		return {"valid": false, "reason": "礼制核验：革带不在已载入的规范目录中。"}
	if not order_requirements.is_empty():
		var required_form := str(order_requirements.get("garment_form_id", order_requirements.get("shape_id", "")))
		if required_form != "" and str(design.shape_id) != required_form:
			return {"valid": false, "reason": "敕令核验：服装形制与本次交旨要求不符。"}
		var required_rank := int(order_requirements.get("rank", 0))
		if required_rank > 0 and int(design.rank) != required_rank:
			return {"valid": false, "reason": "敕令核验：官员品级与本次交旨要求不符。"}
		var required_color := str(order_requirements.get("required_color_id", ""))
		if required_color != "" and str(design.color_id) != required_color:
			return {"valid": false, "reason": "敕令核验：袍色与本次交旨要求不符。"}
		var required_badge_id := str(order_requirements.get("required_badge_id", ""))
		if required_badge_id != "":
			var expected_badge_id := str(rank_rows.get(int(design.rank), {}).get("civil_badge_id" if role == "文官" else "military_badge_id", ""))
			if expected_badge_id != required_badge_id:
				return {"valid": false, "reason": "敕令核验：补子与本次交旨要求不符。"}
		var minimum_quality := int(order_requirements.get("minimum_quality", 0))
		if int(design.quality) < minimum_quality:
			return {"valid": false, "reason": "敕令核验：袍料品质未达到 %d 分门槛。" % minimum_quality}
		if bool(order_requirements.get("requires_gold_thread", false)) and not bool(design.gold_thread):
			return {"valid": false, "reason": "敕令核验：本次御用画样必须使用金线。"}
		if bool(order_requirements.get("requires_gold_thread", false)) and not gold_thread_available:
			return {"valid": false, "reason": "敕令核验：库存没有金线，暂不能制作御用织金袍料。"}
		if bool(order_requirements.get("requires_gold_thread", false)) and material_id != "gold_brocade_robe_fabric":
			return {"valid": false, "reason": "敕令核验：御用订单须选织金袍料。"}
	return {"valid": true, "reason": "礼制核验：合礼，可确认画样。"}


func _option_row(parent: VBoxContainer, title: String, names: Array) -> OptionButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := _label(title, 13, INK)
	label.custom_minimum_size.x = 83.0
	row.add_child(label)
	var option := OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.custom_minimum_size.y = 30.0
	option.add_theme_font_size_override("font_size", 13)
	for entry in names:
		if entry is Dictionary:
			option.add_item(str(entry.get("name", entry.get("id", ""))))
			option.set_item_metadata(option.item_count - 1, entry.duplicate(true))
		else:
			option.add_item(str(entry))
			option.set_item_metadata(option.item_count - 1, str(entry))
	row.add_child(option)
	parent.add_child(row)
	return option


func _label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(text_value: String, fill: Color) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(104.0, 34.0)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", Color("#f4ecdc"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = fill
	normal.border_color = Color("#987a4f")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	normal.content_margin_left = 8.0
	normal.content_margin_right = 8.0
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(0.12)
	button.add_theme_stylebox_override("hover", hover)
	return button


func _shape_names() -> Array:
	return _available_shape_entries()


func _available_shape_entries() -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	for entry in shape_entries:
		if int(entry.get("unlock_phase", 1)) > material_phase:
			continue
		if _is_ceremonial_womens_attire(entry) and current_era_index < 2:
			continue
		if current_era_index < int(entry.get("unlock_era_index", 0)):
			continue
		available.append(entry)
	return available


func _is_ceremonial_womens_attire(entry: Dictionary) -> bool:
	var form_id := str(entry.get("id", ""))
	return str(entry.get("scope", "")) == "wedding" or form_id in ["female_wedding_attire", "female_wedding_cape"]


func _shape_is_available(form_id: String) -> bool:
	for entry in _available_shape_entries():
		if str(entry.get("id", "")) == form_id:
			return true
	return false


func _rebuild_shape_options() -> void:
	shape_select.clear()
	for entry in _available_shape_entries():
		shape_select.add_item(str(entry.get("name", entry.get("id", ""))))
		shape_select.set_item_metadata(shape_select.item_count - 1, entry.duplicate(true))
	if shape_select.item_count > 0:
		shape_select.select(0)


func _add_missing_shapes() -> void:
	var ids: Array[String] = []
	for entry in shape_entries:
		var form_id := str(entry.get("id", ""))
		ids.append(form_id)
		if form_id == "womens_daily_attire":
			entry["unlock_phase"] = 1
			entry["unlock_era_index"] = 0
		if form_id in ["civil_official_round_collar_robe", "military_official_ye_sa"]:
			entry["unlock_phase"] = max(3, int(entry.get("unlock_phase", 3)))
		elif form_id in ["military_fat_jacket"]:
			entry["unlock_phase"] = max(2, int(entry.get("unlock_phase", 2)))
		elif _is_ceremonial_womens_attire(entry):
			entry["unlock_phase"] = 1
			entry["unlock_era_index"] = 2
	if not ids.has("womens_daily_attire"):
		shape_entries.append({
			"id": "womens_daily_attire",
			"name": "女子日常长袄·马面裙",
			"scope": "civilian",
			"wearer_class": "commoner",
			"silhouette": "skirt",
			"unlock_phase": 1,
			"unlock_era_index": 0
		})
	if not ids.has("female_wedding_cape"):
		shape_entries.append({
			"id": "female_wedding_cape",
			"name": "昏礼大袖霞帔",
			"scope": "wedding",
			"wearer_class": "civilian_or_mingfu_by_order",
			"silhouette": "cape",
			"unlock_phase": 1,
			"unlock_era_index": 2
		})


func _color_names() -> Array:
	return color_entries


func _motif_names() -> Array:
	return motif_entries


func _selected_text(option: OptionButton) -> String:
	if not option or option.selected < 0:
		return ""
	return option.get_item_text(option.selected)


func _selected_metadata(option: OptionButton) -> Dictionary:
	if not option or option.selected < 0:
		return {}
	var value: Variant = option.get_item_metadata(option.selected)
	if value is Dictionary:
		return value
	return {"id": str(value), "name": option.get_item_text(option.selected)}


func _select_item(option: OptionButton, value: String) -> void:
	if not option:
		return
	for index in range(option.item_count):
		if option.get_item_text(index) == value:
			option.select(index)
			return
	if option.item_count > 0:
		option.select(0)


func _select_item_by_metadata(option: OptionButton, field: String, value: String) -> void:
	if value == "" or not option:
		return
	for index in range(option.item_count):
		var meta: Variant = option.get_item_metadata(index)
		if meta is Dictionary and str(meta.get(field, "")) == value:
			option.select(index)
			return


func _first_value(source: Dictionary, keys: Array[String]) -> Variant:
	for key in keys:
		if source.has(key):
			return source[key]
	return null


func _normalize_shapes(source: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var items: Array = []
	if source is Dictionary:
		for key in source.keys():
			var value: Variant = source[key]
			if value is Dictionary:
				var entry: Dictionary = value.duplicate(true)
				entry["id"] = str(entry.get("id", key))
				items.append(entry)
	elif source is Array:
		items = source
	else:
		return result
	for item in items:
		if item is Dictionary:
			var entry: Dictionary = item.duplicate(true)
			entry["id"] = str(entry.get("id", entry.get("key", entry.get("name", "shape_%d" % result.size()))))
			entry["name"] = str(entry.get("name", entry.get("label", entry.id)))
			var form_id := str(entry.id)
			var wearer_class := str(entry.get("wearer_class", ""))
			var default_scope := "civilian"
			var default_silhouette := "robe"
			if form_id.contains("official_round_collar"):
				default_scope = "official"
				default_silhouette = "round"
			elif form_id.contains("military_official") or form_id.contains("military_ye"):
				default_scope = "military"
				default_silhouette = "yesa"
			elif form_id.contains("military_fat"):
				default_scope = "military"
				default_silhouette = "short"
			elif form_id.contains("wedding"):
				default_scope = "wedding"
				default_silhouette = "skirt"
			entry["scope"] = str(entry.get("scope", default_scope))
			entry["wearer_class"] = wearer_class
			entry["silhouette"] = str(entry.get("silhouette", entry.get("shape", "robe")))
			if str(entry.silhouette) == "robe" and default_silhouette != "robe":
				entry["silhouette"] = default_silhouette
			result.append(entry)
		elif item is String:
			result.append({"id": item, "name": item, "scope": "civilian", "silhouette": "robe"})
	return result


func _normalize_colors(source: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var items: Array = []
	if source is Dictionary:
		for key in source.keys():
			var value: Variant = source[key]
			if value is Dictionary:
				var entry: Dictionary = value.duplicate(true)
				entry["id"] = str(entry.get("id", key))
				items.append(entry)
	elif source is Array:
		items = source
	else:
		return result
	for item in items:
		if item is Dictionary:
			var entry: Dictionary = item.duplicate(true)
			entry["id"] = str(entry.get("id", entry.get("key", entry.get("name", "color_%d" % result.size()))))
			entry["name"] = str(entry.get("name", entry.get("label", entry.id)))
			entry["hex"] = str(entry.get("hex", entry.get("color", "#e8dfc9")))
			entry["forbidden"] = bool(entry.get("forbidden", entry.get("forbidden_for_commoners", false)))
			result.append(entry)
	return result


func _normalize_names(source: Variant) -> Array[String]:
	var result: Array[String] = []
	if source is Array:
		for item in source:
			if item is Dictionary:
				result.append(str(item.get("name", item.get("label", item.get("id", "")))))
			else:
				result.append(str(item))
	elif source is Dictionary:
		for key in source.keys():
			var item: Variant = source[key]
			result.append(str(item.get("name", item.get("label", key)) if item is Dictionary else item))
	return result


func _normalize_motifs(source: Variant, forbidden_source: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var forbidden := _string_list(forbidden_source)
	if source is Array:
		for item in source:
			if item is Dictionary:
				var entry: Dictionary = item.duplicate(true)
				entry["id"] = str(entry.get("id", entry.get("key", entry.get("name", "motif_%d" % result.size()))))
				entry["name"] = str(entry.get("name", entry.get("label", entry.id)))
				entry["forbidden"] = _is_forbidden_design_entry(entry, forbidden, "motif")
				result.append(entry)
			elif item is String:
				var entry: Dictionary = {"id": item, "name": item}
				entry["forbidden"] = _is_forbidden_design_entry(entry, forbidden, "motif")
				result.append(entry)
	elif source is Dictionary:
		for key in source.keys():
			var value: Variant = source[key]
			var entry: Dictionary = value.duplicate(true) if value is Dictionary else {"label": str(value)}
			entry["id"] = str(entry.get("id", key))
			entry["name"] = str(entry.get("name", entry.get("label", key)))
			entry["forbidden"] = _is_forbidden_design_entry(entry, forbidden, "motif")
			result.append(entry)
	return result


func _build_rank_index(source: Variant) -> void:
	rank_rows.clear()
	if not (source is Array):
		return
	for item in source:
		if item is Dictionary and item.has("rank"):
			rank_rows[int(item.rank)] = item.duplicate(true)


func _build_rank_index_from_catalogs(rank_colors: Variant, badge_catalog: Variant) -> void:
	rank_rows.clear()
	if not (rank_colors is Dictionary and badge_catalog is Dictionary):
		return
	var civil_badges: Dictionary = badge_catalog.get("civil", {})
	var military_badges: Dictionary = badge_catalog.get("military", {})
	for rank_key in rank_colors.keys():
		var rank := int(rank_key)
		var civil: Dictionary = civil_badges.get(str(rank), {})
		var military: Dictionary = military_badges.get(str(rank), {})
		rank_rows[rank] = {
			"rank": rank,
			"robe_color": str(rank_colors[rank_key]),
			"civil_badge": str(civil.get("label", civil.get("id", ""))),
			"civil_badge_id": str(civil.get("id", "")),
			"military_badge": str(military.get("label", military.get("id", ""))),
			"military_badge_id": str(military.get("id", ""))
		}


func _catalog_has_complete_badges(source: Variant) -> bool:
	if not (source is Dictionary):
		return false
	for badge_group in ["civil", "military"]:
		var ranks: Variant = source.get(badge_group, {})
		if not (ranks is Dictionary) or ranks.size() < 9:
			return false
		for rank in range(1, 10):
			var entry: Variant = ranks.get(str(rank), {})
			if not (entry is Dictionary) or str(entry.get("id", "")) == "":
				return false
	return true


func _rank_rows_have_badges() -> bool:
	if rank_rows.size() < 9:
		return false
	for rank in range(1, 10):
		var row: Dictionary = rank_rows.get(rank, {})
		if str(row.get("civil_badge", "")) == "" or str(row.get("military_badge", "")) == "":
			return false
	return true


func _extract_badges(source: Variant) -> Array[String]:
	var values: Array[String] = ["无补"]
	if source is Array:
		for item in source:
			if item is Dictionary:
				for key in ["civil_badge", "military_badge"]:
					var badge_list := str(item.get(key, "")).split("/", false)
					for badge in badge_list:
						if badge.strip_edges() != "" and not values.has(badge.strip_edges()):
							values.append(badge.strip_edges())
	return values


func _extract_catalog_badges(source: Variant) -> Array[String]:
	var values: Array[String] = ["无补"]
	if not (source is Dictionary):
		return values
	for badge_group in ["civil", "military"]:
		var ranks: Variant = source.get(badge_group, {})
		if not (ranks is Dictionary):
			continue
		for rank_value in ranks.values():
			if rank_value is Dictionary:
				var label := str(rank_value.get("label", rank_value.get("id", "")))
				if label != "" and not values.has(label):
					values.append(label)
	return values


func _extract_belts(source: Variant) -> Array[String]:
	var values: Array[String] = []
	if source is Array:
		for item in source:
			if item is Dictionary:
				var belt := str(item.get("belt", ""))
				if belt != "" and not values.has(belt):
					values.append(belt)
	return values


func _mark_forbidden_colors(source: Variant) -> void:
	var forbidden: Array[String] = _string_list(source)
	for entry in color_entries:
		if _is_forbidden_design_entry(entry, forbidden, "color"):
			entry["forbidden"] = true


func _string_list(source: Variant) -> Array[String]:
	var result: Array[String] = []
	if source is Array:
		for item in source:
			result.append(str(item))
	elif source is String:
		result.append(str(source))
	elif source is Dictionary:
		for key in source.keys():
			if bool(source[key]):
				result.append(str(key))
	return result


func _design_token(value: String) -> String:
	return value.strip_edges().to_lower().replace("_", "").replace("-", "").replace(" ", "")


func _is_forbidden_design_entry(entry: Dictionary, forbidden_keys: Array[String], kind: String) -> bool:
	if bool(entry.get("forbidden", false)):
		return true
	var tokens: Array[String] = []
	for key in ["id", "name", "label", "key"]:
		var value := str(entry.get(key, ""))
		if value != "":
			tokens.append(_design_token(value))
	var groups: Array = FORBIDDEN_COLOR_GROUPS if kind == "color" else FORBIDDEN_MOTIF_GROUPS
	var normalized_groups: Array[Array] = []
	for group in groups:
		var normalized_group: Array[String] = []
		for alias in group:
			normalized_group.append(_design_token(str(alias)))
		normalized_groups.append(normalized_group)
	for normalized_group in normalized_groups:
		for token in tokens:
			if normalized_group.has(token):
				return true
	for raw_key in forbidden_keys:
		var blocked_token := _design_token(raw_key)
		if tokens.has(blocked_token):
			return true
		for normalized_group in normalized_groups:
			if normalized_group.has(blocked_token):
				for token in tokens:
					if normalized_group.has(token):
						return true
	return false


func _has_forbidden_color(entries: Array[Dictionary]) -> bool:
	for entry in entries:
		if bool(entry.get("forbidden", false)):
			return true
	return false


func _has_forbidden_motif(entries: Array[Dictionary]) -> bool:
	for entry in entries:
		if bool(entry.get("forbidden", false)):
			return true
	return false


func _color_matches(expected_id: String, selected_id: String) -> bool:
	if expected_id == selected_id:
		return true
	var row := _color_entry(expected_id)
	var picked := _color_entry(selected_id)
	if row.is_empty() or picked.is_empty():
		return false
	return str(row.get("name", "")) == str(picked.get("name", ""))


func _color_entry(id: String) -> Dictionary:
	for entry in color_entries:
		if str(entry.get("id", "")) == id:
			return entry
	return {}


func _badge_matches(expected: String, selected: String) -> bool:
	var allowed := expected.split("/", false)
	for name in allowed:
		if name.strip_edges() == selected:
			return true
	return false


func _name_in_list(name: String, entries: Array[String]) -> bool:
	return entries.has(name)


class GarmentCanvas extends Control:
	var shape_name := "百姓素衣"
	var garment_color := Color("#e8dfc9")
	var badge_name := "无补"
	var rank := 9
	var motif_name := "素面"
	var silhouette := "robe"
	var gold_thread := false
	const OUTLINE := Color("#3c3026")
	const GOLD := Color("#b58a4b")
	const CLOTH := Color("#eee4d1")

	func set_design(new_shape: String, new_color: Color, new_badge: String, new_rank: int, new_motif: String, new_silhouette: String, use_gold_thread: bool = false) -> void:
		shape_name = new_shape
		garment_color = new_color
		badge_name = new_badge
		rank = clampi(new_rank, 1, 9)
		motif_name = new_motif
		silhouette = new_silhouette
		gold_thread = use_gold_thread
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 100.0 or h < 160.0:
			return
		var unit := minf(w / 320.0, h / 410.0)
		var cx := w * 0.5
		var top := h * 0.06
		var shoulder := top + 78.0 * unit
		var waist := top + 202.0 * unit
		var short_coat := silhouette == "short" or shape_name.contains("胖袄")
		var skirted := silhouette == "skirt" or silhouette == "cape" or shape_name.contains("马面裙") or shape_name.contains("霞帔")
		var hem := minf(h * 0.86, waist + (84.0 if short_coat else 162.0) * unit)
		var paper := Color("#f7f0e2")
		draw_rect(Rect2(Vector2(w * 0.07, h * 0.025), Vector2(w * 0.86, h * 0.94)), paper)
		draw_rect(Rect2(Vector2(w * 0.07, h * 0.025), Vector2(w * 0.86, h * 0.94)), Color("#bdad8e"), false, 1.2)
		draw_line(Vector2(cx, top), Vector2(cx, top + 28.0 * unit), OUTLINE, 1.5 * unit, true)
		draw_circle(Vector2(cx, top + 48.0 * unit), 19.0 * unit, Color("#d6b397"))
		draw_circle(Vector2(cx, top + 48.0 * unit), 19.0 * unit, OUTLINE, false, 1.2 * unit, true)

		var sleeve_width := 116.0 if skirted else 105.0
		var sleeve_drop := 84.0 if skirted else 70.0
		var left_sleeve := _scaled_poly([
			Vector2(cx - 34.0, shoulder - 5.0), Vector2(cx - 57.0, shoulder - 22.0),
			Vector2(cx - sleeve_width, shoulder + 11.0), Vector2(cx - sleeve_width + 10.0, shoulder + sleeve_drop),
			Vector2(cx - 54.0, shoulder + 49.0), Vector2(cx - 30.0, waist - 10.0)
		], unit)
		var right_sleeve := _scaled_poly([
			Vector2(cx + 34.0, shoulder - 5.0), Vector2(cx + 57.0, shoulder - 22.0),
			Vector2(cx + sleeve_width, shoulder + 11.0), Vector2(cx + sleeve_width - 10.0, shoulder + sleeve_drop),
			Vector2(cx + 54.0, shoulder + 49.0), Vector2(cx + 30.0, waist - 10.0)
		], unit)
		draw_colored_polygon(left_sleeve, garment_color.darkened(0.10))
		draw_colored_polygon(right_sleeve, garment_color.darkened(0.10))
		_outline(left_sleeve, garment_color.lightened(0.22), unit)
		_outline(right_sleeve, garment_color.lightened(0.22), unit)

		var top_half := 49.0
		var bottom_half := 78.0 if skirted else 60.0
		var body := _scaled_poly([
			Vector2(cx - top_half, shoulder - 11.0), Vector2(cx + top_half, shoulder - 11.0),
			Vector2(cx + top_half + 8.0, waist), Vector2(cx + bottom_half, hem),
			Vector2(cx, hem + 8.0 * unit), Vector2(cx - bottom_half, hem),
			Vector2(cx - top_half - 8.0, waist)
		], unit)
		draw_colored_polygon(body, garment_color)
		_outline(body, OUTLINE, unit)

		var cuff_y := shoulder + sleeve_drop - 12.0 * unit
		draw_line(Vector2(cx - sleeve_width + 8.0 * unit, cuff_y), Vector2(cx - 52.0 * unit, cuff_y + 6.0 * unit), GOLD, 3.0 * unit, true)
		draw_line(Vector2(cx + 52.0 * unit, cuff_y + 6.0 * unit), Vector2(cx + sleeve_width - 8.0 * unit, cuff_y), GOLD, 3.0 * unit, true)
		draw_line(Vector2(cx - bottom_half + 3.0 * unit, hem - 5.0 * unit), Vector2(cx, hem + 2.0 * unit), GOLD, 2.5 * unit, true)
		draw_line(Vector2(cx, hem + 2.0 * unit), Vector2(cx + bottom_half - 3.0 * unit, hem - 5.0 * unit), GOLD, 2.5 * unit, true)
		if gold_thread:
			draw_line(Vector2(cx - bottom_half + 10.0 * unit, hem - 14.0 * unit), Vector2(cx + bottom_half - 10.0 * unit, hem - 14.0 * unit), Color("#d4af62"), 2.0 * unit, true)
			draw_circle(Vector2(cx, shoulder + 88.0 * unit), 3.0 * unit, Color("#e4c36d"))

		if silhouette == "round" or shape_name.contains("圆领"):
			draw_arc(Vector2(cx, shoulder + 6.0 * unit), 19.0 * unit, 0.0, TAU, 26, CLOTH, 7.0 * unit, true)
			draw_arc(Vector2(cx, shoulder + 6.0 * unit), 19.0 * unit, 0.0, TAU, 26, OUTLINE, 1.0 * unit, true)
		else:
			var collar_l := _scaled_poly([
				Vector2(cx - 26.0, shoulder - 13.0), Vector2(cx - 8.0, shoulder - 2.0),
				Vector2(cx + 17.0, shoulder + 44.0), Vector2(cx + 5.0, shoulder + 55.0),
				Vector2(cx - 25.0, shoulder + 10.0)
			], unit)
			var collar_r := _scaled_poly([
				Vector2(cx + 26.0, shoulder - 13.0), Vector2(cx + 8.0, shoulder - 2.0),
				Vector2(cx - 17.0, shoulder + 44.0), Vector2(cx - 5.0, shoulder + 55.0),
				Vector2(cx + 25.0, shoulder + 10.0)
			], unit)
			draw_colored_polygon(collar_l, CLOTH)
			draw_colored_polygon(collar_r, CLOTH)
			_outline(collar_l, OUTLINE, unit)
			_outline(collar_r, OUTLINE, unit)
		draw_line(Vector2(cx, shoulder + 22.0 * unit), Vector2(cx, hem - 9.0 * unit), GOLD, 1.7 * unit, true)

		var belt_color := Color("#c7ae7a") if skirted else garment_color.darkened(0.22)
		draw_rect(Rect2(cx - 49.0 * unit, waist - 3.0 * unit, 98.0 * unit, 11.0 * unit), belt_color)
		draw_rect(Rect2(cx - 49.0 * unit, waist - 3.0 * unit, 98.0 * unit, 11.0 * unit), OUTLINE, false, 0.9 * unit)
		draw_line(Vector2(cx + 25.0 * unit, waist + 7.0 * unit), Vector2(cx + 39.0 * unit, waist + 45.0 * unit), GOLD, 1.6 * unit, true)

		if badge_name != "无补" and badge_name != "":
			var badge_size := 34.0 * unit
			var badge := Rect2(Vector2(cx - badge_size * 0.5, shoulder + 61.0 * unit), Vector2(badge_size, badge_size))
			draw_rect(badge, Color("#ead9b3"))
			draw_rect(badge, GOLD, false, 1.6 * unit)
			_draw_emblem(badge, unit)
			draw_string(ThemeDB.fallback_font, Vector2(cx - 54.0 * unit, badge.end.y + 13.0 * unit), "%d品·%s" % [rank, badge_name], HORIZONTAL_ALIGNMENT_CENTER, 108.0 * unit, int(10.0 * unit), OUTLINE)
		_draw_motif(cx, waist, hem, unit)
		draw_string(ThemeDB.fallback_font, Vector2(w * 0.5 - w * 0.36, h * 0.955), shape_name, HORIZONTAL_ALIGNMENT_CENTER, w * 0.72, 12, INK)

	func _scaled_poly(points: Array[Vector2], unit: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for point in points:
			out.append(Vector2(size.x * 0.5 + (point.x - size.x * 0.5) * unit, point.y * unit))
		return out

	func _outline(points: PackedVector2Array, color: Color, unit: float) -> void:
		var closed := points.duplicate()
		if not closed.is_empty():
			closed.append(closed[0])
		draw_polyline(closed, color, 1.35 * unit, true)

	func _draw_emblem(rect: Rect2, unit: float) -> void:
		var c := rect.get_center()
		draw_circle(c, rect.size.x * 0.12, Color("#bd8250"))
		draw_line(Vector2(c.x, c.y + 3.0 * unit), Vector2(c.x, rect.end.y - 4.0 * unit), OUTLINE, 1.2 * unit, true)
		draw_line(Vector2(c.x, c.y + 8.0 * unit), Vector2(c.x - rect.size.x * 0.24, c.y + 3.0 * unit), OUTLINE, 1.1 * unit, true)
		draw_line(Vector2(c.x, c.y + 14.0 * unit), Vector2(c.x + rect.size.x * 0.23, c.y + 8.0 * unit), OUTLINE, 1.1 * unit, true)

	func _draw_motif(cx: float, waist: float, hem: float, unit: float) -> void:
		if motif_name == "素面" or motif_name.is_empty():
			return
		var ink := garment_color.lightened(0.31)
		ink.a = 0.42
		for index in range(5):
			var y := waist + (33.0 + index * 21.0) * unit
			if y > hem - 8.0 * unit:
				break
			draw_line(Vector2(cx - 27.0 * unit, y), Vector2(cx - 15.0 * unit, y - 7.0 * unit), ink, 1.4 * unit, true)
			draw_line(Vector2(cx + 15.0 * unit, y - 7.0 * unit), Vector2(cx + 27.0 * unit, y), ink, 1.4 * unit, true)
