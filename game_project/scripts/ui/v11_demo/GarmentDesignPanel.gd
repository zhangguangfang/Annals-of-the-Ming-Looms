extends PanelContainer

## Standalone clothing design panel for the Ming Zhizao demo.
##
## The form and preview can be explored without game rules. Confirmation stays
## disabled until `res://data/ming_rules_reference_v11.json` supplies the required
## shape, dye, rank, accessory, and forbidden-motif tables described by v1.1.

signal design_confirmed(design: Dictionary)
signal preview_updated(design: Dictionary)
signal design_cancelled

@export_file("*.json") var rules_path := "res://data/ming_rules_reference_v11.json"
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
	{"id": "songhua", "name": "松花绿", "hex": "#8b9960", "forbidden": false},
	{"id": "su_bai", "name": "素白", "hex": "#e8dfc9", "forbidden": false},
	{"id": "fei_qiancao", "name": "茜绯", "hex": "#a63d35", "forbidden": false},
	{"id": "ouhe", "name": "藕荷", "hex": "#c8a7b8", "forbidden": false},
	{"id": "plain_white", "name": "素白", "hex": "#e8dfc9", "forbidden": false},
	{"id": "scarlet_feihong", "name": "绯红", "hex": "#9e2a22", "forbidden": false},
	{"id": "azure_qing", "name": "官青", "hex": "#223a52", "forbidden": false},
	{"id": "official_green", "name": "官绿", "hex": "#3b6b52", "forbidden": false},
	{"id": "deep_black_xuan", "name": "玄色", "hex": "#1f2024", "forbidden": false},
	{"id": "juchen", "name": "鞠尘（桑黄）", "hex": "#c9a96a", "forbidden": false}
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
	{"id": "sea_cliff", "name": "海水江崖纹", "forbidden": false},
	{"id": "small_lotus", "name": "小莲花纹", "forbidden": false}
]
const FORBIDDEN_COLOR_GROUPS := [["imperial_yellow", "明黄", "明黄色"]]
const FORBIDDEN_MOTIF_GROUPS := [["dragon", "dragon_motif", "five_clawed_dragon", "fiveclaweddragon", "五爪龙", "五爪龙纹", "龙纹"]]
const COLOR_ALIAS_GROUPS := [
	["songhua", "松花绿", "松花"],
	["su_bai", "plain", "plain_white", "素白", "素色", "素白色"],
	["fei_qiancao", "vermilion", "scarlet_feihong", "绯红", "茜绯", "茜草绯", "绯色"],
	["qing_liaolan", "official_blue", "azure_qing", "官青", "青蓼蓝", "蓼蓝"],
	["ouhe", "藕荷"],
	["xuan", "black", "deep_black_xuan", "玄", "玄色"],
	["juchen", "鞠尘", "鞠尘色", "鞠尘（桑黄）"]
]
const MATERIAL_ALIAS_GROUPS := [
	["cotton_plain", "cotton_cloth", "棉布", "素棉布"],
	["su_chou", "robe_fabric", "robe_silk", "官用袍料", "素绸", "生丝袍料"],
	["an_hua_ling", "brocade_robe_fabric", "暗花绫", "暗花袍料"],
	["gold_brocade_robe_fabric", "织金袍料"]
]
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
var has_sample_checks := false
var sample_check_keys: Array[String] = []
var order_pricing: Dictionary = {}
var order_preferences: Dictionary = {}
var order_catalog_options: Dictionary = {}
var order_catalog_checks: Dictionary = {}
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
var badge_catalog_entries: Array[Dictionary] = []
var headwear_entries: Array[String] = []
var headwear_catalog_entries: Array[Dictionary] = []
var order_headwear_entries: Array[Dictionary] = []
var headwear_ids_by_name: Dictionary = {}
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
var subtitle_label: Label
var official_ref_panel: PanelContainer
var official_ref_canvas: OfficialReferenceCanvas
var official_ref_title: Label
var official_ref_hint: Label
var status_label: Label
var rule_label: Label
var quality_label: Label
var quote_label: Label
var gold_thread_toggle: CheckBox
var confirm_button: Button


func _ready() -> void:
	custom_minimum_size = Vector2(880.0, 620.0)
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
	has_sample_checks = requirements.has("checks")
	sample_check_keys.assign(_normalize_check_names(requirements.get("checks", [])))
	order_pricing = requirements.get("pricing", {}).duplicate(true) if requirements.get("pricing", {}) is Dictionary else {}
	order_preferences = requirements.get("preferences", {}).duplicate(true) if requirements.get("preferences", {}) is Dictionary else {}
	current_era_index = clampi(int(requirements.get("era_index", 0)), 0, 2)
	gold_thread_available = has_gold_thread
	if is_instance_valid(gold_thread_toggle):
		gold_thread_toggle.disabled = not gold_thread_available
		if not gold_thread_available:
			gold_thread_toggle.button_pressed = false
	if is_instance_valid(shape_select):
		_rebuild_shape_options()
	if is_instance_valid(customer_select):
		var customer_id := str(requirements.get("customer", ""))
		if customer_id == "scholar":
			_select_item(customer_select, "士人冠礼/乡试")
			_select_item(role_select, "民间礼俗")
		elif customer_id in ["mingfu", "富户女眷"]:
			_select_item(customer_select, "富户女眷")
			_select_item(role_select, "民间礼俗")
	if is_instance_valid(order_select):
		var order_kind := str(requirements.get("type", requirements.get("order_type", "")))
		if order_kind == "official" or order_kind == "官府敕令":
			_select_item(order_select, "官府敕令")
		elif order_kind in ["tribute", "特贡订单", "特贡", "event"]:
			_select_item(order_select, "特贡订单")
		elif order_kind in ["practice", "civilian", "民间礼俗订单"]:
			_select_item(order_select, "民间礼俗订单")
	_refresh_design()


func _normalize_check_names(source: Variant) -> Array[String]:
	var result: Array[String] = []
	if source is Array:
		for item in source:
			var check_name := str(item.get("id", item.get("key", ""))) if item is Dictionary else str(item)
			if check_name != "" and not result.has(check_name):
				result.append(check_name)
	elif source is Dictionary:
		for key in source.keys():
			if bool(source[key]) and not result.has(str(key)):
				result.append(str(key))
	elif source is String and source != "":
		result.append(source)
	return result


## Set per-order choice pools and additional allowed-value checks.
## `options` accepts color_ids/colors, material_ids/materials (also fabric_ids),
## badge_ids/badges, and headwear_ids/headwear. `checks` may add whitelist keys
## and is intersected with `options` when both provide a pool. Required values
## stay visible as possible answers so the controller can grade attempts. Values
## may be IDs, labels, or records with id/name/label. Empty maps clear filtering.
func set_order_catalog_filters(options: Dictionary, checks: Dictionary = {}) -> void:
	order_catalog_options = options.duplicate(true)
	order_catalog_checks = checks.duplicate(true)
	order_headwear_entries.assign(_normalize_order_headwear(options.get("headwear", [])))
	for entry in order_headwear_entries:
		var entry_id := str(entry.get("id", ""))
		var entry_name := str(entry.get("name", entry_id))
		if entry_id != "":
			headwear_ids_by_name[entry_name] = entry_id
	_rebuild_order_catalog_options()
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
	var design := _collect_design()
	if _is_official_blind_mode():
		if not _can_submit_official_blind(design):
			return false
		design_confirmed.emit(design)
		if hide_after_confirm:
			visible = false
		return true
	var validation := _validate_design(design)
	if not bool(validation.valid):
		return false
	design_confirmed.emit(design)
	if hide_after_confirm:
		visible = false
	return true


func _is_official_blind_mode() -> bool:
	var order_kind := str(order_requirements.get("order_type", order_requirements.get("type", "")))
	return order_kind in ["official", "官府敕令"]


func _can_submit_official_blind(design: Dictionary) -> bool:
	if not rules_ready:
		return false
	if int(design.material_quantity) <= 0:
		return false
	if bool(design.color_forbidden) or bool(design.motif_forbidden):
		return false
	return true


func _resolve_official_reference_visual() -> Dictionary:
	var req_form := str(order_requirements.get("garment_form_id", order_requirements.get("shape_id", "")))
	var silhouette := "round"
	if req_form.contains("ye_sa") or req_form.contains("yesa"):
		silhouette = "yesa"
	elif req_form.contains("fat_jacket") or req_form.contains("padded"):
		silhouette = "short"
	elif req_form.contains("wedding") or req_form.contains("cape"):
		silhouette = "cape"
	elif req_form.contains("daily_attire"):
		silhouette = "skirt"
	elif req_form.contains("dao_robe") or req_form.contains("commoner"):
		silhouette = "robe"
	for entry in shape_entries:
		if str(entry.get("id", "")) == req_form:
			silhouette = str(entry.get("silhouette", silhouette))
			break
	var req_color_id := str(order_requirements.get("required_color_id", order_requirements.get("visual_color_id", order_requirements.get("color_id", "official_blue"))))
	var color_hex := "#315a78"
	for entry in color_entries:
		if _choice_values_equivalent("color", req_color_id, str(entry.get("id", ""))) or _choice_values_equivalent("color", req_color_id, str(entry.get("name", ""))):
			color_hex = str(entry.get("hex", color_hex))
			break
	var badge_side := _normalize_badge_side(str(order_requirements.get("required_badge_class", order_requirements.get("visual_badge_class", order_requirements.get("badge_class", "civil")))))
	var badge_name := str(order_requirements.get("visual_badge", ""))
	if badge_name.is_empty():
		badge_name = "文禽" if badge_side == "civil" else ("武兽" if badge_side == "military" else "")
	var motif_id := str(order_requirements.get("visual_motif_id", order_requirements.get("motif_id", "plain")))
	var gold_thread := bool(order_requirements.get("requires_gold_thread", false))
	return {
		"silhouette": silhouette,
		"color_hex": color_hex,
		"badge_side": badge_side,
		"badge_name": badge_name,
		"motif_id": motif_id,
		"gold_thread": gold_thread,
	}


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
	forbidden_color_keys.assign(_string_list(forbidden_color_source))
	forbidden_motif_keys.assign(_string_list(forbidden_motif_source))

	shape_entries.assign(_normalize_shapes(shape_source))
	color_entries.assign(_normalize_colors(dye_source))
	if reference.has("rank_colors") and reference.has("badge_catalog"):
		_build_rank_index_from_catalogs(reference.get("rank_colors", {}), reference.get("badge_catalog", {}))
		badge_entries.assign(_extract_catalog_badges(reference.get("badge_catalog", {})))
	else:
		_build_rank_index(ranks_source)
		badge_entries.assign(_extract_badges(ranks_source))
	headwear_entries.assign(_normalize_names(headwear_source))
	headwear_ids_by_name = _normalize_name_ids(headwear_source)
	belt_entries.assign(_normalize_names(belt_source))
	if belt_entries.is_empty():
		belt_entries.assign(_extract_belts(ranks_source))
	motif_entries.assign(_normalize_motifs(motif_source, forbidden_motif_keys))
	_mark_forbidden_colors(forbidden_color_keys)
	accessories_are_placeholders = headwear_entries.is_empty() or belt_entries.is_empty()
	if headwear_entries.is_empty():
		for fallback_headwear: String in FALLBACK_HEADWEAR:
			headwear_entries.append(fallback_headwear)
	_build_headwear_catalog_entries()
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
		shape_entries.clear()
		for shape in FALLBACK_SHAPES:
			shape_entries.append(shape.duplicate(true))
	if color_entries.size() < 4:
		color_entries.clear()
		for color in FALLBACK_COLORS:
			color_entries.append(color.duplicate(true))
	if badge_entries.is_empty():
		for fallback_badge: String in FALLBACK_BADGES:
			badge_entries.append(fallback_badge)
	if headwear_entries.is_empty():
		for fallback_headwear: String in FALLBACK_HEADWEAR:
			headwear_entries.append(fallback_headwear)
	if belt_entries.is_empty():
		for fallback_belt: String in FALLBACK_BELTS:
			belt_entries.append(fallback_belt)
	if motif_entries.is_empty():
		for motif in FALLBACK_MOTIFS:
			motif_entries.append(motif.duplicate(true))
	_add_sample_color_fallbacks()
	_add_sample_motif_fallback()
	var allowed_colors: Array[Dictionary] = []
	for color in color_entries:
		if not _is_forbidden_design_entry(color, forbidden_color_keys, "color"):
			allowed_colors.append(color)
	color_entries.assign(allowed_colors)
	var allowed_motifs: Array[Dictionary] = []
	for motif in motif_entries:
		if not _is_forbidden_design_entry(motif, forbidden_motif_keys, "motif"):
			allowed_motifs.append(motif)
	motif_entries.assign(allowed_motifs)
	_add_missing_shapes()
	_build_badge_catalog_entries()


func _add_sample_color_fallbacks() -> void:
	var additions: Array[Dictionary] = [
		{"id": "songhua", "name": "松花绿", "hex": "#8b9960", "forbidden": false},
		{"id": "su_bai", "name": "素白", "hex": "#e8dfc9", "forbidden": false},
		{"id": "fei_qiancao", "name": "茜绯", "hex": "#a63d35", "forbidden": false},
		{"id": "ouhe", "name": "藕荷", "hex": "#c8a7b8", "forbidden": false}
	]
	for addition in additions:
		var exists := false
		for entry in color_entries:
			if str(entry.get("id", "")) == str(addition.id) or str(entry.get("name", "")) == str(addition.name):
				exists = true
				break
		if not exists:
			color_entries.append(addition.duplicate(true))


func _add_sample_motif_fallback() -> void:
	for entry in motif_entries:
		if str(entry.get("id", "")) == "small_lotus" or str(entry.get("name", "")) == "小莲花纹":
			return
	motif_entries.append({"id": "small_lotus", "name": "小莲花纹", "forbidden": false})


func _build_badge_catalog_entries() -> void:
	badge_catalog_entries.clear()
	var seen: Dictionary = {}
	badge_catalog_entries.append({"id": "", "name": "无补", "badge_label": "无补", "badge_side": "none"})
	for rank in range(1, 10):
		var row: Dictionary = rank_rows.get(rank, {})
		for side in ["civil", "military"]:
			var label_key := "%s_badge" % side
			var id_key := "%s_badge_id" % side
			var labels := str(row.get(label_key, "")).split("/", false)
			for label_value in labels:
				var badge_label := label_value.strip_edges()
				if badge_label == "" or badge_label == "无补":
					continue
				var entry_id := str(row.get(id_key, ""))
				var key := "%s|%s|%s" % [side, entry_id, _design_token(badge_label)]
				if seen.has(key):
					continue
				seen[key] = true
				var side_label := "文禽" if side == "civil" else "武兽"
				badge_catalog_entries.append({
					"id": entry_id,
					"name": "%s（%s）" % [badge_label, side_label],
					"badge_label": badge_label,
					"badge_side": side
				})
	if badge_catalog_entries.size() > 1:
		return
	var fallback_civil := ["仙鹤", "锦鸡", "孔雀", "云雁", "白鹇", "鹭鸶", "鸂鶒", "黄鹂", "鹌鹑/练雀"]
	var fallback_military := ["狮子", "虎豹", "熊罴", "彪", "犀牛", "海马"]
	for label in fallback_civil:
		badge_catalog_entries.append({"id": "", "name": "%s（文禽）" % label, "badge_label": label, "badge_side": "civil"})
	for label in fallback_military:
		badge_catalog_entries.append({"id": "", "name": "%s（武兽）" % label, "badge_label": label, "badge_side": "military"})


func _build_headwear_catalog_entries() -> void:
	headwear_catalog_entries.clear()
	for headwear_name in headwear_entries:
		var headwear_id := str(headwear_ids_by_name.get(headwear_name, headwear_name))
		headwear_catalog_entries.append({"id": headwear_id, "name": headwear_name, "headwear_label": headwear_name})
	if headwear_catalog_entries.is_empty():
		headwear_catalog_entries.append({"id": "unspecified", "name": "未指定冠帽", "headwear_label": "未指定冠帽"})


func _normalize_order_headwear(source: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var values: Array = []
	if source is Array:
		values = source
	elif source is String:
		values = [source]
	elif source is Dictionary:
		if source.has("id") or source.has("name") or source.has("label") or source.has("display_name"):
			values = [source]
		else:
			for key in source.keys():
				var value: Variant = source[key]
				if value is Dictionary:
					values.append(value)
				elif bool(value):
					values.append(str(key))
	for value in values:
		var entry_id := str(value)
		var entry_name := _fallback_headwear_label(entry_id)
		if value is Dictionary:
			entry_id = str(value.get("id", value.get("key", value.get("name", ""))))
			entry_name = str(value.get("display_name", value.get("label", value.get("name", entry_id))))
		else:
			for catalog_entry in headwear_catalog_entries:
				if _choice_values_equivalent("headwear", entry_id, str(catalog_entry.get("id", ""))) or _choice_values_equivalent("headwear", entry_id, str(catalog_entry.get("name", ""))):
					entry_name = str(catalog_entry.get("name", entry_name))
					entry_id = str(catalog_entry.get("id", entry_id))
					break
		if entry_id == "" or entry_name == "":
			continue
		var duplicate_found := false
		for existing in result:
			if _choice_values_equivalent("headwear", entry_id, str(existing.get("id", ""))):
				duplicate_found = true
				break
		if duplicate_found:
			continue
		result.append({"id": entry_id, "name": entry_name, "headwear_label": entry_name})
	return result


func _fallback_headwear_label(headwear_id: String) -> String:
	match _design_token(headwear_id):
		"pingdingjin": return "四方平定巾"
		"wushamao": return "乌纱帽"
		"rujin": return "儒巾"
	return headwear_id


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
	header.add_theme_constant_override("separation", 12)
	var title_lbl := _label("衣冠画样 · 规范设计台", 21, INK)
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_lbl)
	var close_button := _button("收起", Color("#76593a"))
	close_button.custom_minimum_size = Vector2(84.0, 34.0)
	close_button.pressed.connect(close_panel)
	header.add_child(close_button)
	body.add_child(header)
	subtitle_label = _label("调整形制、正色、补子与冠带。合礼设计可用于民间礼俗订单或官府敕令。", 13, MUTED)
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	body.add_child(subtitle_label)

	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 16)
	main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(main_row)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 8)
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_row.add_child(left_col)

	official_ref_panel = PanelContainer.new()
	var ref_style := StyleBoxFlat.new()
	ref_style.bg_color = Color("#ede2c9")
	ref_style.border_color = Color("#a87b3c")
	ref_style.set_border_width_all(2)
	ref_style.set_corner_radius_all(6)
	ref_style.content_margin_left = 8.0
	ref_style.content_margin_right = 8.0
	ref_style.content_margin_top = 6.0
	ref_style.content_margin_bottom = 6.0
	official_ref_panel.add_theme_stylebox_override("panel", ref_style)
	var ref_box := VBoxContainer.new()
	ref_box.add_theme_constant_override("separation", 4)
	official_ref_panel.add_child(ref_box)
	var ref_head := HBoxContainer.new()
	official_ref_title = _label("敕令官样图", 14, Color("#6e2e26"))
	official_ref_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	ref_head.add_child(official_ref_title)
	var ref_spacer := Control.new()
	ref_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ref_head.add_child(ref_spacer)
	official_ref_hint = _label("依图自行搭配 · 交付前无提示", 11, MUTED)
	official_ref_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	ref_head.add_child(official_ref_hint)
	ref_box.add_child(ref_head)
	official_ref_canvas = OfficialReferenceCanvas.new()
	official_ref_canvas.custom_minimum_size = Vector2(316.0, 128.0)
	official_ref_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ref_box.add_child(official_ref_canvas)
	official_ref_panel.visible = false
	left_col.add_child(official_ref_panel)

	preview = GarmentCanvas.new()
	preview.custom_minimum_size = Vector2(340.0, 290.0)
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_child(preview)

	var options_scroll := ScrollContainer.new()
	options_scroll.custom_minimum_size = Vector2(390.0, 0.0)
	options_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_row.add_child(options_scroll)
	var options := VBoxContainer.new()
	options.add_theme_constant_override("separation", 5)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options_scroll.add_child(options)

	order_select = _option_row(options, "订单性质", ["民间礼俗订单", "官府敕令", "特贡订单"])
	customer_select = _option_row(options, "民间客群", ["百姓日用", "士人冠礼/乡试", "良家昏礼", "命妇礼服", "富户女眷"])
	role_select = _option_row(options, "穿着身份", ["民间礼俗", "文官", "武官", "京营将士", "命妇/昏礼", "御用"])
	shape_select = _option_row(options, "服装形制", _available_shape_entries())
	material_select = _option_row(options, "选用袍料", _filtered_material_entries())
	rank_select = _option_row(options, "官员品级", ["1 品", "2 品", "3 品", "4 品", "5 品", "6 品", "7 品", "8 品", "9 品"])
	color_select = _option_row(options, "草木正色", _filtered_color_entries())
	motif_select = _option_row(options, "衣料纹样", _motif_names())
	badge_select = _option_row(options, "补子纹样", _filtered_badge_entries())
	headwear_select = _option_row(options, "冠帽", _filtered_headwear_entries())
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
	gold_thread_toggle.set_pressed_no_signal(gold_thread_available and design.get("gold_thread", false))
	if design.has("material_id"):
		_select_item_by_metadata(material_select, "id", str(design.material_id))
	_select_item_by_metadata(shape_select, "id", str(design.get("shape_id", "")))
	_select_item_by_metadata(color_select, "id", str(design.get("color_id", "")))
	_select_item(rank_select, "%d 品" % int(design.get("rank", 9)))
	_select_item(role_select, str(design.get("identity", "民间礼俗")))
	_select_item(order_select, str(design.get("order_type", "民间礼俗订单")))
	_select_badge(str(design.get("badge_id", "")), str(design.get("badge", "无补")))
	_select_headwear(str(design.get("headwear_id", "")), str(design.get("headwear", "未指定冠帽")))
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
	var official_blind := _is_official_blind_mode()
	if is_instance_valid(official_ref_panel):
		official_ref_panel.visible = official_blind
	if official_blind and is_instance_valid(official_ref_canvas):
		official_ref_canvas.set_reference(_resolve_official_reference_visual())
	preview.custom_minimum_size = Vector2(340.0, 286.0) if official_blind else Vector2(340.0, 430.0)
	if is_instance_valid(subtitle_label):
		if official_blind:
			subtitle_label.text = "依左上角敕令官样图自行搭配配色与样式。交付前不提示是否合礼，呈交后由礼部核验。"
		else:
			subtitle_label.text = "调整形制、正色、补子与冠带。合礼设计可用于民间礼俗订单或官府敕令。"
	var is_civilian_order := str(design.order_type) == "民间礼俗订单" and not official_blind
	if is_instance_valid(customer_select) and is_instance_valid(customer_select.get_parent()):
		customer_select.get_parent().visible = is_civilian_order
	quote_label.visible = is_civilian_order
	if official_blind:
		var can_submit := _can_submit_official_blind(design)
		status_label.text = "敕令盲验中：交付前不提示是否符合标准，请对照左上角官样图自行搭配。" if can_submit else "缺少可用袍料或规则表未就绪，暂无法呈交。"
		status_label.add_theme_color_override("font_color", Color("#6a583f") if can_submit else Color("#984a3e"))
		if int(design.quality) >= 0:
			quality_label.text = "袍料品质：%d / 100" % int(design.quality)
		else:
			quality_label.text = "袍料品质：待产线验收"
		quality_label.add_theme_color_override("font_color", MUTED)
		rule_label.text = "呈交后由礼部核验；是否符合官方布料与形制要求将在交付后揭晓。"
		confirm_button.text = "呈交核验"
		confirm_button.disabled = not can_submit
		confirm_button.tooltip_text = "呈交当前画样给礼部核验（交付前不提示结果）" if can_submit else "须具备可用袍料且规则表已载入后方可呈交"
		preview_updated.emit(design)
		return
	var validation := _validate_design(design)
	status_label.text = str(validation.reason)
	status_label.add_theme_color_override("font_color", Color("#49634b") if validation.valid else Color("#984a3e"))
	if int(design.quality) >= 0:
		quality_label.text = "袍料品质：%d / 100" % int(design.quality)
		quality_label.add_theme_color_override("font_color", Color("#49634b") if int(design.quality) >= 70 else Color("#984a3e"))
	else:
		quality_label.text = "袍料品质：待产线验收"
		quality_label.add_theme_color_override("font_color", MUTED)
	if is_civilian_order and bool(design.quote_available):
		quote_label.text = _quote_description(design)
		if current_era_index > 0:
			var extra := 16 if current_era_index == 1 and design.gold_thread else 0
			var factor := 1.3 if order_requirements.get("partner", false) else 1.0
			if extra or factor > 1:
				quote_label.text = "原价 %.2f 两 × 商约 %.1f + 织金 %d 两，预计成交 %.2f 两" % [design.estimated_price, factor, extra, design.estimated_price * factor + extra]
	elif is_civilian_order:
		quote_label.text = "估价待接入本批袍料品质与料工值。"
	else:
		quote_label.text = "朝廷敕令按任务验收，不作民间交易估价。"
	rule_label.text = rules_message
	confirm_button.text = "确认画样"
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
	var badge_data := _selected_metadata(badge_select)
	var badge := str(badge_data.get("badge_label", _selected_text(badge_select).get_slice("（", 0)))
	var headwear_data := _selected_metadata(headwear_select)
	var headwear := str(headwear_data.get("headwear_label", headwear_data.get("name", _selected_text(headwear_select))))
	var headwear_id := str(headwear_data.get("id", headwear_ids_by_name.get(headwear, headwear)))
	var belt := _selected_text(belt_select)
	var customer := _selected_text(customer_select)
	var material_data := _selected_metadata(material_select)
	var selected_quality := int(material_data.get("quality", material_quality))
	if selected_quality >= 0:
		selected_quality = clampi(selected_quality, 0, 100)
	var fit_data := _order_customer_fit_data(customer, shape_data, color_data, material_data)
	var fit := float(fit_data.get("fit", 1.0))
	var quality_multiplier := _order_quality_multiplier(selected_quality)
	var base_value := float(order_pricing.get("base_price_liang", material_data.get("base_value", market_base_value)))
	var era_multiplier := float(order_pricing.get("era_trend", market_era_multiplier))
	var quote_available := base_value >= 0.0 and selected_quality >= 0
	var estimated_price := base_value * fit * quality_multiplier * era_multiplier if quote_available else 0.0
	var selected_rank := int(rank_text.get_slice(" ", 0))
	var rank_data: Dictionary = rank_rows.get(selected_rank, {})
	var badge_class := "civil" if role_name == "文官" else ("military" if role_name == "武官" else "")
	var badge_id_key := "civil_badge_id" if badge_class == "civil" else "military_badge_id"
	var badge_name_key := "civil_badge" if badge_class == "civil" else "military_badge"
	var badge_id := str(badge_data.get("id", ""))
	if badge_id == "" and str(rank_data.get(badge_name_key, "")) == badge:
		badge_id = str(rank_data.get(badge_id_key, ""))
	var selected_badge_side := str(badge_data.get("badge_side", "none"))
	var design := {
		"order_type": official_type,
		"identity": role_name,
		"customer": customer,
		"material_id": str(material_data.get("id", "")),
		"material_name": str(material_data.get("name", "")),
		"material_base_name": str(material_data.get("base_name", material_data.get("name", ""))),
		"material_quantity": int(material_data.get("quantity", 0)),
		"customer_fit": fit,
		"quality_multiplier": quality_multiplier,
		"era_fashion_multiplier": era_multiplier,
		"costume_fit": float(fit_data.get("costume", 1.0)),
		"color_fit": float(fit_data.get("color", 1.0)),
		"fabric_fit": float(fit_data.get("fabric", 1.0)),
		"quote_base_value": base_value,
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
		"badge_side": selected_badge_side,
		"rank": selected_rank,
		"headwear": headwear,
		"headwear_id": headwear_id,
		"belt": belt,
		"quality": selected_quality,
		"gold_thread": is_instance_valid(gold_thread_toggle) and gold_thread_toggle.button_pressed,
		"rules_ready": rules_ready,
		"sample_checks": sample_check_keys.duplicate()
	}
	design["sample_check_results"] = _evaluate_sample_check_results(design)
	return design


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


func _order_customer_fit_data(customer: String, shape_data: Dictionary, color_data: Dictionary, material_data: Dictionary) -> Dictionary:
	if order_pricing.is_empty():
		return {"fit": _customer_fit(customer, str(shape_data.get("id", ""))), "costume": 1.0, "color": 1.0, "fabric": 1.0}
	var costume_expected: Array = _choice_filter_values(order_preferences.get("costume", order_preferences.get("costumes", [])))
	if costume_expected.is_empty():
		var expected_form := _requirement_string(["costume_id", "required_form", "garment_form_id", "shape_id"])
		if expected_form != "":
			costume_expected.append(expected_form)
	var color_expected: Array = _choice_filter_values(order_preferences.get("colors", order_preferences.get("color", [])))
	var fabric_expected: Array = _choice_filter_values(order_preferences.get("fabric", order_preferences.get("fabrics", [])))
	var actual_form := str(shape_data.get("id", ""))
	var actual_color := str(color_data.get("id", ""))
	var actual_fabric := str(material_data.get("id", ""))
	var costume_factor := _pricing_factor("costume", _matches_any_form(actual_form, costume_expected), not costume_expected.is_empty())
	var color_factor := _pricing_factor("color", _matches_any_choice("color", actual_color, color_expected), not color_expected.is_empty())
	var fabric_factor := _pricing_factor("fabric", _matches_any_choice("material", actual_fabric, fabric_expected), not fabric_expected.is_empty())
	var raw_fit := costume_factor * color_factor * fabric_factor
	var fit_clamp: Array = order_pricing.get("fit_clamp", [0.6, 1.6])
	var minimum_fit := float(fit_clamp[0]) if fit_clamp.size() > 0 else 0.6
	var maximum_fit := float(fit_clamp[1]) if fit_clamp.size() > 1 else 1.6
	return {
		"fit": clampf(raw_fit, minimum_fit, maximum_fit),
		"raw_fit": raw_fit,
		"costume": costume_factor,
		"color": color_factor,
		"fabric": fabric_factor
	}


func _pricing_factor(dimension: String, matched: bool, has_preference: bool) -> float:
	if not has_preference:
		return 1.0
	var factor_group: Dictionary = order_pricing.get("fit_match" if matched else "fit_mismatch", {})
	return float(factor_group.get(dimension, 1.0))


func _matches_any_choice(kind: String, selected: String, expected_values: Array) -> bool:
	for expected in expected_values:
		if _choice_values_equivalent(kind, selected, expected):
			return true
	return false


func _matches_any_form(selected: String, expected_values: Array) -> bool:
	for expected in expected_values:
		if _shape_values_equivalent(selected, str(expected)):
			return true
	return false


func _shape_values_equivalent(left: String, right: String) -> bool:
	var groups := [
		["costume_yuanling_bufu", "civil_official_round_collar_robe", "official_round_collar"],
		["costume_daopao", "scholar_dao_robe", "scholar_robe"],
		["costume_yisao", "military_official_ye_sa", "military_yesa"],
		["costume_zhanpao", "military_fat_jacket", "military_padded_coat"],
		["costume_nvzi_changfu", "womens_daily_attire"],
		["costume_nvzi_lifu", "female_wedding_attire", "female_wedding_cape"]
	]
	var left_token := _design_token(left)
	var right_token := _design_token(right)
	if left_token == right_token:
		return true
	for group in groups:
		var normalized: Array[String] = []
		for alias in group:
			normalized.append(_design_token(str(alias)))
		if normalized.has(left_token) and normalized.has(right_token):
			return true
	return false


func _order_quality_multiplier(quality: int) -> float:
	if quality < 0:
		return 0.0
	if not order_pricing.is_empty() and str(order_pricing.get("quality_coef_formula", "")) == "0.75 + quality * 0.007":
		return 0.75 + float(quality) * 0.007
	return lerpf(0.8, 1.45, float(clampi(quality, 0, 100)) / 100.0)


func _sample_check_enabled(names: Array[String]) -> bool:
	for name in names:
		if sample_check_keys.has(name):
			return true
	return false


func _quote_description(design: Dictionary) -> String:
	if not order_pricing.is_empty():
		return "估价 %.2f × 形制 %.2f × 颜色 %.2f × 面料 %.2f → 契合 %.2f × 品质 %.3f × 风尚 %.2f = %.2f 两" % [
			float(design.get("quote_base_value", 0.0)),
			float(design.get("costume_fit", 1.0)),
			float(design.get("color_fit", 1.0)),
			float(design.get("fabric_fit", 1.0)),
			float(design.get("customer_fit", 1.0)),
			float(design.get("quality_multiplier", 1.0)),
			float(design.get("era_fashion_multiplier", 1.0)),
			float(design.get("estimated_price", 0.0))
		]
	return "民间参考估价：%.1f 两  ·  契合 %.2f" % [float(design.estimated_price), float(design.customer_fit)]


func _requirement_string(keys: Array[String]) -> String:
	for key in keys:
		if order_requirements.has(key):
			var value := str(order_requirements[key])
			if value != "":
				return value
	return ""


func _normalize_badge_side(value: String) -> String:
	var token := _design_token(value)
	for alias in ["civil", "civilian", "literary", "文官", "文禽", "禽"]:
		if token == _design_token(alias):
			return "civil"
	for alias in ["military", "martial", "武官", "武兽", "兽"]:
		if token == _design_token(alias):
			return "military"
	return token


func _evaluate_sample_check_results(design: Dictionary) -> Dictionary:
	var results: Dictionary = {}
	if not has_sample_checks:
		return results
	if _sample_check_enabled(["costume", "garment_form", "garment_form_id"]):
		var required_form := _requirement_string(["required_form", "garment_form_id", "shape_id", "form", "costume_id"])
		results["costume"] = required_form != "" and _shape_values_equivalent(str(design.get("shape_id", "")), required_form)
	if _sample_check_enabled(["main_color", "color", "color_id"]):
		var required_color := _requirement_string(["required_color", "required_color_id", "main_color", "color_id"])
		results["main_color"] = required_color != "" and _color_matches(required_color, str(design.get("color_id", "")))
	if _sample_check_enabled(["badge_side"]):
		var required_side := _requirement_string(["required_badge_side", "badge_side"])
		results["badge_side"] = required_side != "" and _normalize_badge_side(str(design.get("badge_side", ""))) == _normalize_badge_side(required_side)
	if _sample_check_enabled(["headwear"]):
		var required_headwear := _requirement_string(["required_headwear_id", "headwear_id", "headwear"])
		results["headwear"] = required_headwear != "" and _choice_values_equivalent("headwear", required_headwear, str(design.get("headwear_id", design.get("headwear", ""))))
	var minimum_quality := int(order_requirements.get("min_quality", order_requirements.get("minimum_quality", order_requirements.get("quality_min", -1))))
	if minimum_quality >= 0:
		results["quality_min"] = int(design.get("quality", -1)) >= minimum_quality
	return results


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
		entry["base_name"] = str(item.name)
		entry["name"] = "%s  ·  库存 %d 匹" % [str(item.name), quantity]
		material_entries.append(entry)
	if material_entries.is_empty():
		material_entries.append({"id": "", "name": "无可用袍料", "quality": -1, "quantity": 0, "base_value": -1.0})


func _rebuild_material_options() -> void:
	material_select.clear()
	var entries := _filtered_material_entries()
	for entry in entries:
		material_select.add_item(str(entry.name))
		material_select.set_item_metadata(material_select.item_count - 1, entry.duplicate(true))
	material_select.select(0)


func _rebuild_color_options() -> void:
	color_select.clear()
	for entry in _filtered_color_entries():
		color_select.add_item(str(entry.get("name", entry.get("id", ""))))
		color_select.set_item_metadata(color_select.item_count - 1, entry.duplicate(true))
	if color_select.item_count == 0:
		color_select.add_item("本单无可选颜色")
		color_select.set_item_metadata(0, {"id": "", "name": "本单无可选颜色", "hex": "#e8dfc9"})
	if color_select.item_count > 0:
		color_select.select(0)


func _rebuild_badge_options() -> void:
	badge_select.clear()
	for entry in _filtered_badge_entries():
		badge_select.add_item(str(entry.get("name", entry.get("badge_label", ""))))
		badge_select.set_item_metadata(badge_select.item_count - 1, entry.duplicate(true))
	if badge_select.item_count == 0:
		badge_select.add_item("本单无可选补子")
		badge_select.set_item_metadata(0, {"id": "", "name": "本单无可选补子", "badge_label": "", "badge_side": "none"})
	if badge_select.item_count > 0:
		badge_select.select(0)


func _rebuild_headwear_options() -> void:
	headwear_select.clear()
	for entry in _filtered_headwear_entries():
		headwear_select.add_item(str(entry.get("name", entry.get("id", ""))))
		headwear_select.set_item_metadata(headwear_select.item_count - 1, entry.duplicate(true))
	if headwear_select.item_count == 0:
		headwear_select.add_item("本单无可选冠帽")
		headwear_select.set_item_metadata(0, {"id": "", "name": "本单无可选冠帽", "headwear_label": "本单无可选冠帽"})
	if headwear_select.item_count > 0:
		headwear_select.select(0)


func _rebuild_order_catalog_options() -> void:
	if is_instance_valid(material_select):
		_rebuild_material_options()
	if is_instance_valid(color_select):
		_rebuild_color_options()
	if is_instance_valid(badge_select):
		_rebuild_badge_options()
	if is_instance_valid(headwear_select):
		_rebuild_headwear_options()


func _filtered_material_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for entry in _filter_dictionary_catalog(material_entries, "material"):
		entries.append(entry)
	if entries.is_empty():
		entries.append({"id": "", "name": "本单无可选袍料", "base_name": "", "quality": -1, "quantity": 0, "base_value": -1.0})
	return entries


func _filtered_color_entries() -> Array[Dictionary]:
	return _filter_dictionary_catalog(color_entries, "color")


func _filtered_badge_entries() -> Array[Dictionary]:
	return _filter_dictionary_catalog(badge_catalog_entries, "badge")


func _filtered_headwear_entries() -> Array[Dictionary]:
	var catalog := order_headwear_entries if not order_headwear_entries.is_empty() else headwear_catalog_entries
	return _filter_dictionary_catalog(catalog, "headwear")


func _filter_dictionary_catalog(source: Array[Dictionary], kind: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in source:
		if _order_catalog_value_allowed(kind, entry):
			result.append(entry)
	return result


func _filter_string_catalog(source: Array[String], kind: String) -> Array[String]:
	var result: Array[String] = []
	for entry in source:
		if _order_catalog_value_allowed(kind, entry):
			result.append(entry)
	return result


func _order_choice_keys(kind: String) -> Array[String]:
	match kind:
		"color":
			return ["color_ids", "colors", "allowed_color_ids", "allowed_colors"]
		"material":
			return ["material_ids", "materials", "fabric_ids", "fabrics", "cloth_ids", "cloths", "allowed_material_ids", "allowed_materials"]
		"badge":
			return ["badge_ids", "badges", "allowed_badge_ids", "allowed_badges", "badge_sides", "allowed_badge_sides"]
		"headwear":
			return ["headwear_ids", "headwear", "allowed_headwear_ids", "allowed_headwear"]
	return []


func _required_choice_keys(kind: String) -> Array[String]:
	match kind:
		"color": return ["required_color_id", "color_id", "required_color", "color"]
		"material": return ["required_material_id", "required_fabric_id", "material_id", "fabric_id", "required_material", "material", "fabric"]
		"badge": return ["required_badge_id", "badge_id", "required_badge", "badge", "required_badge_side", "badge_side"]
		"headwear": return ["required_headwear_id", "headwear_id", "required_headwear", "headwear"]
	return []


func _choice_filter_from_source(source: Dictionary, kind: String) -> Dictionary:
	var active := false
	var values: Array = []
	for key in _order_choice_keys(kind):
		if not source.has(key):
			continue
		var candidate: Array = _choice_filter_values(source[key])
		if not active:
			values = candidate.duplicate()
			active = true
		else:
			values = _intersect_choice_filter_values(values, candidate, kind)
	return {"active": active, "values": values}


func _order_catalog_filter(kind: String) -> Dictionary:
	var options_filter := _choice_filter_from_source(order_catalog_options, kind)
	var checks_filter := {"active": false, "values": []}
	checks_filter = _choice_filter_from_source(order_catalog_checks, kind)
	var active := bool(options_filter.active) or bool(checks_filter.active)
	var values: Array = []
	if bool(options_filter.active):
		values = options_filter.values.duplicate()
	if bool(checks_filter.active):
		if active and bool(options_filter.active):
			values = _intersect_choice_filter_values(values, checks_filter.values, kind)
		else:
			values = checks_filter.values.duplicate()
		active = true
	return {"active": active, "values": values}


func _choice_filter_values(source: Variant) -> Array:
	var values: Array = []
	if source is Array:
		for item in source:
			_append_choice_filter_item(values, item)
	elif source is String:
		values.append(str(source))
	elif source is Dictionary:
		var has_value_fields := false
		for key in ["id", "name", "display_name", "label", "key", "value", "side", "badge_side", "allowed", "values", "ids"]:
			if source.has(key):
				has_value_fields = true
				if key in ["allowed", "values", "ids"]:
					for item in _choice_filter_values(source[key]):
						values.append(item)
				else:
					values.append(str(source[key]))
		if not has_value_fields:
			for key in source.keys():
				if bool(source[key]):
					values.append(str(key))
	return values


func _append_choice_filter_item(values: Array, item: Variant) -> void:
	if item is Dictionary:
		for key in ["id", "name", "display_name", "label", "key", "value", "side", "badge_side"]:
			if item.has(key):
				values.append(str(item[key]))
	else:
		values.append(str(item))


func _intersect_choice_filter_values(left: Array, right: Array, kind: String) -> Array:
	var result: Array = []
	for value in left:
		for candidate in right:
			if _choice_values_equivalent(kind, value, candidate) and not result.has(value):
				result.append(value)
				break
	return result


func _order_catalog_value_allowed(kind: String, value: Variant) -> bool:
	var filter := _order_catalog_filter(kind)
	if not bool(filter.active):
		return true
	var tokens := _catalog_choice_tokens(value, kind)
	for allowed_value in filter.values:
		for token in tokens:
			if _choice_values_equivalent(kind, allowed_value, token):
				return true
	return false


func _catalog_choice_tokens(value: Variant, kind: String) -> Array:
	var tokens: Array = []
	if value is Dictionary:
		for key in ["id", "name", "display_name", "label", "key", "base_name", "headwear_label"]:
			if value.has(key):
				tokens.append(str(value[key]))
		if kind == "badge":
			for side_key in ["side", "badge_side"]:
				if value.has(side_key):
					tokens.append(str(value[side_key]))
	else:
		tokens.append(str(value))
	if kind == "badge":
		for rank_value in rank_rows.values():
			if rank_value is Dictionary:
				for badge_kind in ["civil", "military"]:
					var name_key := "%s_badge" % badge_kind
					var id_key := "%s_badge_id" % badge_kind
					if tokens.has(str(rank_value.get(name_key, ""))):
						tokens.append(str(rank_value.get(id_key, "")))
	if kind == "headwear":
		for token in tokens.duplicate():
			if headwear_ids_by_name.has(str(token)):
				tokens.append(str(headwear_ids_by_name[token]))
	return tokens


func _select_badge(badge_id: String, badge_label: String) -> void:
	for index in range(badge_select.item_count):
		var metadata: Variant = badge_select.get_item_metadata(index)
		if not metadata is Dictionary:
			continue
		var entry: Dictionary = metadata
		if badge_id != "" and str(entry.get("id", "")) == badge_id:
			badge_select.select(index)
			return
		if str(entry.get("badge_label", "")) == badge_label or str(entry.get("name", "")) == badge_label:
			badge_select.select(index)
			return


func _select_headwear(headwear_id: String, headwear_name: String) -> void:
	for index in range(headwear_select.item_count):
		var metadata: Variant = headwear_select.get_item_metadata(index)
		if not metadata is Dictionary:
			continue
		var entry: Dictionary = metadata
		if headwear_id != "" and str(entry.get("id", "")) == headwear_id:
			headwear_select.select(index)
			return
		if str(entry.get("headwear_label", entry.get("name", ""))) == headwear_name:
			headwear_select.select(index)
			return


func _headwear_is_available(headwear_id: String, headwear_name: String) -> bool:
	if not is_instance_valid(headwear_select):
		return false
	for index in range(headwear_select.item_count):
		var metadata: Variant = headwear_select.get_item_metadata(index)
		if not metadata is Dictionary:
			continue
		var entry: Dictionary = metadata
		var entry_id := str(entry.get("id", ""))
		var entry_name := str(entry.get("headwear_label", entry.get("display_name", entry.get("name", ""))))
		if headwear_id != "" and entry_id != "" and _choice_values_equivalent("headwear", headwear_id, entry_id):
			return true
		if headwear_name != "" and entry_name != "" and _choice_values_equivalent("headwear", headwear_name, entry_name):
			return true
	return false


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
	if not _order_catalog_value_allowed("color", {"id": str(design.color_id), "name": str(design.color_name)}):
		return {"valid": false, "reason": "订单核验：所选颜色不在本单允许范围内。"}
	if not _order_catalog_value_allowed("material", {"id": material_id, "name": str(design.material_name), "base_name": str(design.material_base_name)}):
		return {"valid": false, "reason": "订单核验：所选袍料不在本单允许范围内。"}
	if not _order_catalog_value_allowed("badge", {"id": str(design.badge_id), "name": str(design.badge), "badge_side": design.badge_side}):
		return {"valid": false, "reason": "订单核验：所选补子不在本单允许范围内。"}
	if not _order_catalog_value_allowed("headwear", str(design.headwear)):
		return {"valid": false, "reason": "订单核验：所选冠帽不在本单允许范围内。"}
	if bool(design.color_forbidden):
		return {"valid": false, "reason": "礼制核验：所选颜色标注为禁用色，不能落印。"}
	if bool(design.motif_forbidden):
		return {"valid": false, "reason": "礼制核验：所选纹样属于禁用纹样，不能落印。"}
	if has_sample_checks:
		if order_type == "官府敕令" and current_era_index > 0:
			var era_name := "弘治" if current_era_index == 1 else "万历"
			var required_form := str(order_requirements.get("garment_form_id", order_requirements.get("shape_id", "")))
			if required_form != "" and str(design.shape_id) != required_form:
				return {"valid": false, "reason": "%s官单的服装形制与敕令不符。" % era_name}
			var required_rank := int(order_requirements.get("rank", 0))
			if required_rank > 0 and int(design.rank) != required_rank:
				return {"valid": false, "reason": "%s官单须按敕令品级：%d 品。" % [era_name, required_rank]}
			var required_color := str(order_requirements.get("required_color_id", ""))
			if required_color != "" and not _color_matches(required_color, str(design.color_id)):
				return {"valid": false, "reason": "%s官单的袍色与敕令不符。" % era_name}
			var required_side := str(order_requirements.get("required_badge_class", ""))
			var badge := "tiger" if current_era_index == 1 else "crane"
			if (required_side != "" and design.badge_class != required_side) or design.badge_id != badge:
				return {"valid": false, "reason": "%s须%s。" % [era_name, "武官虎补" if current_era_index == 1 else "文官仙鹤补"]}
			var minimum_quality := int(order_requirements.get("minimum_quality", 0))
			if int(design.quality) < minimum_quality:
				return {"valid": false, "reason": "%s官单袍料品质须达 %d 分。" % [era_name, minimum_quality]}
			if current_era_index == 1 and material_id != "robe_fabric":
				return {"valid": false, "reason": "弘治官单须用普通袍料，锦缎与金线留作奢靡之戒。"}
			if current_era_index == 2:
				if material_id != "gold_brocade_robe_fabric" or not design.gold_thread:
					return {"valid": false, "reason": "御用朝服须用织金袍料并勾选金线。"}
				if not gold_thread_available:
					return {"valid": false, "reason": "库存没有金线，暂不能制作御用织金袍料。"}
		return {"valid": true, "reason": "确认后按本单要求验收。"}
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
	if not _headwear_is_available(str(design.headwear_id), str(design.headwear)):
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


func _normalize_name_ids(source: Variant) -> Dictionary:
	var result: Dictionary = {}
	if source is Array:
		for item in source:
			if item is Dictionary:
				var entry_id := str(item.get("id", item.get("key", item.get("name", ""))))
				var entry_name := str(item.get("name", item.get("label", entry_id)))
				if entry_name != "":
					result[entry_name] = entry_id
				if entry_id != "":
					result[entry_id] = entry_id
			else:
				result[str(item)] = str(item)
	elif source is Dictionary:
		for key in source.keys():
			var value: Variant = source[key]
			if value is Dictionary:
				var entry_id := str(value.get("id", key))
				var entry_name := str(value.get("name", value.get("label", entry_id)))
				if entry_name != "":
					result[entry_name] = entry_id
				if entry_id != "":
					result[entry_id] = entry_id
			else:
				result[str(value)] = str(key)
				result[str(key)] = str(key)
	return result


func _normalize_motifs(source: Variant, forbidden_source: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var forbidden: Array = _string_list(forbidden_source)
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
	var forbidden: Array[String] = []
	for key in _string_list(source):
		forbidden.append(key)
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


func _choice_values_equivalent(kind: String, left: Variant, right: Variant) -> bool:
	var left_tokens := _choice_alias_tokens(kind, str(left))
	var right_tokens := _choice_alias_tokens(kind, str(right))
	for left_token in left_tokens:
		if right_tokens.has(left_token):
			return true
	return false


func _choice_alias_tokens(kind: String, value: String) -> Array[String]:
	var token := _design_token(value)
	var result: Array[String] = [token]
	var groups: Array = []
	if kind == "color":
		groups = COLOR_ALIAS_GROUPS
	elif kind == "material":
		groups = MATERIAL_ALIAS_GROUPS
	elif kind in ["badge_side", "badge"]:
		groups = [["civil", "civilian", "literary", "文官", "文禽", "禽"], ["military", "martial", "武官", "武兽", "兽"]]
	if kind == "badge":
		if token.begins_with("wen"):
			for alias in ["civil", "civilian", "literary", "文官", "文禽", "禽"]:
				var alias_token := _design_token(alias)
				if not result.has(alias_token):
					result.append(alias_token)
		elif token.begins_with("wu"):
			for alias in ["military", "martial", "武官", "武兽", "兽"]:
				var alias_token := _design_token(alias)
				if not result.has(alias_token):
					result.append(alias_token)
	for group in groups:
		var normalized: Array[String] = []
		for alias in group:
			normalized.append(_design_token(str(alias)))
		if normalized.has(token):
			for alias_token in normalized:
				if not result.has(alias_token):
					result.append(alias_token)
	return result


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
	if _choice_values_equivalent("color", expected_id, selected_id):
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


class OfficialReferenceCanvas extends Control:
	var ref_data: Dictionary = {}
	const OUTLINE := Color("#3a2e23")
	const GOLD := Color("#b88d48")
	const CLOTH := Color("#efe5d2")

	func set_reference(data: Dictionary) -> void:
		ref_data = data.duplicate(true)
		queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 120.0 or h < 70.0 or ref_data.is_empty():
			return
		var col_hex := str(ref_data.get("color_hex", "#315a78"))
		var garment_color := Color.from_string(col_hex, Color("#315a78"))
		var silhouette := str(ref_data.get("silhouette", "round"))
		var badge_side := str(ref_data.get("badge_side", ""))
		var badge_name := str(ref_data.get("badge_name", ""))
		var motif_id := str(ref_data.get("motif_id", "plain"))
		var gold_thread := bool(ref_data.get("gold_thread", false))

		var gap := 10.0
		var half_w := (w - gap) * 0.5
		var left_box := Rect2(Vector2(0.0, 0.0), Vector2(half_w, h))
		var right_box := Rect2(Vector2(half_w + gap, 0.0), Vector2(half_w, h))

		# 左：官样整体形制缩略图（不含文字答案）
		draw_rect(left_box, Color("#f7f0e0"))
		draw_rect(left_box, Color("#beab88"), false, 1.2)
		var lcx := left_box.get_center().x
		var top := 10.0
		var shoulder := top + 16.0
		var waist := top + 60.0
		var hem := minf(h - 10.0, waist + (26.0 if silhouette == "short" else 48.0))
		var sleeve_w := 44.0
		var sleeve_d := 26.0
		var left_s := PackedVector2Array([
			Vector2(lcx - 14.0, shoulder), Vector2(lcx - sleeve_w, shoulder + 6.0),
			Vector2(lcx - sleeve_w + 5.0, shoulder + sleeve_d), Vector2(lcx - 16.0, shoulder + 18.0)
		])
		var right_s := PackedVector2Array([
			Vector2(lcx + 14.0, shoulder), Vector2(lcx + sleeve_w, shoulder + 6.0),
			Vector2(lcx + sleeve_w - 5.0, shoulder + sleeve_d), Vector2(lcx + 16.0, shoulder + 18.0)
		])
		draw_colored_polygon(left_s, garment_color.darkened(0.09))
		draw_colored_polygon(right_s, garment_color.darkened(0.09))
		_stroke_poly(left_s, OUTLINE, 1.1)
		_stroke_poly(right_s, OUTLINE, 1.1)
		var bottom_half := 26.0 if silhouette in ["yesa", "skirt", "cape"] else 21.0
		var body_p := PackedVector2Array([
			Vector2(lcx - 17.0, shoulder - 2.0), Vector2(lcx + 17.0, shoulder - 2.0),
			Vector2(lcx + 19.0, waist), Vector2(lcx + bottom_half, hem),
			Vector2(lcx - bottom_half, hem), Vector2(lcx - 19.0, waist)
		])
		draw_colored_polygon(body_p, garment_color)
		_stroke_poly(body_p, OUTLINE, 1.2)
		if silhouette == "round":
			draw_arc(Vector2(lcx, shoulder + 3.0), 8.0, 0.0, TAU, 18, CLOTH, 3.0, true)
			draw_arc(Vector2(lcx, shoulder + 3.0), 8.0, 0.0, TAU, 18, OUTLINE, 0.8, true)
		else:
			draw_line(Vector2(lcx - 9.0, shoulder - 1.0), Vector2(lcx + 7.0, shoulder + 19.0), CLOTH, 3.0, true)
			draw_line(Vector2(lcx + 9.0, shoulder - 1.0), Vector2(lcx - 7.0, shoulder + 19.0), CLOTH, 3.0, true)
		if silhouette == "yesa" or silhouette == "skirt":
			for i in [-2, -1, 1, 2]:
				draw_line(Vector2(lcx + i * 5.0, waist + 3.0), Vector2(lcx + i * 6.5, hem - 2.0), garment_color.darkened(0.25), 0.9, true)
		draw_rect(Rect2(lcx - 18.0, waist - 2.0, 36.0, 4.5), garment_color.darkened(0.26))
		if gold_thread:
			draw_line(Vector2(lcx - bottom_half + 2.0, hem - 5.0), Vector2(lcx + bottom_half - 2.0, hem - 5.0), Color("#e6c46a"), 1.8, true)
		if badge_side in ["civil", "military"] or (not badge_name.is_empty() and badge_name != "无补"):
			var bs := 16.0
			var brect := Rect2(Vector2(lcx - bs * 0.5, shoulder + 20.0), Vector2(bs, bs))
			draw_rect(brect, Color("#ebd8b2"))
			draw_rect(brect, GOLD, false, 1.3)
			_draw_badge_glyph(brect, badge_side)

		# 右：布料配色与织纹放大样块（不含文字答案）
		draw_rect(right_box, Color("#f7f0e0"))
		draw_rect(right_box, Color("#beab88"), false, 1.2)
		var swatch := right_box.grow(-8.0)
		draw_rect(swatch, garment_color)
		var warp := garment_color.lightened(0.18)
		warp.a = 0.42
		var weft := Color("#e6c46a") if gold_thread else garment_color.darkened(0.20)
		weft.a = 0.65 if gold_thread else 0.34
		for x in range(int(swatch.position.x) + 6, int(swatch.end.x), 8):
			draw_line(Vector2(x, swatch.position.y), Vector2(x, swatch.end.y), warp, 1.0)
		for y in range(int(swatch.position.y) + 6, int(swatch.end.y), 8):
			draw_line(Vector2(swatch.position.x, y), Vector2(swatch.end.x, y), weft, 1.1 if gold_thread else 1.0)
		if motif_id != "plain" and not motif_id.is_empty():
			var sc := swatch.get_center()
			var mc := Color("#f2d47e") if gold_thread else garment_color.lightened(0.42)
			mc.a = 0.72
			for k in 5:
				var ang := k * TAU / 5.0
				draw_circle(sc + Vector2(cos(ang), sin(ang)) * 10.0, 4.0, mc)
			draw_circle(sc, 3.5, GOLD)
		elif gold_thread:
			draw_rect(swatch.grow(-6.0), Color("#e6c46a"), false, 1.8)
		draw_rect(swatch, OUTLINE, false, 1.1)

	func _stroke_poly(pts: PackedVector2Array, col: Color, width: float) -> void:
		if pts.is_empty():
			return
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, col, width, true)

	func _draw_badge_glyph(rect: Rect2, badge_side: String) -> void:
		var c := rect.get_center()
		if badge_side == "civil":
			# 简化禽鸟翼影
			draw_circle(c + Vector2(0, -1.5), 2.5, Color("#8b5a2f"))
			draw_line(c + Vector2(-4.5, -2.5), c + Vector2(4.5, 1.5), Color("#5c3d22"), 1.3, true)
			draw_line(c + Vector2(0, 1.0), c + Vector2(0, 5.0), Color("#5c3d22"), 1.1, true)
		else:
			# 简化兽面轮廓
			draw_rect(Rect2(c - Vector2(3.5, 3.0), Vector2(7.0, 6.0)), Color("#7e3d28"))
			draw_circle(c + Vector2(-1.6, -1.0), 0.9, Color("#f2d47e"))
			draw_circle(c + Vector2(1.6, -1.0), 0.9, Color("#f2d47e"))

