extends Control

const MODES := ["正常", "生产", "水利", "人口", "商业"]
const GOLD := Color("ffdf90")
const JADE := Color("8bf2ce")
const RED := Color("ffad93")
const WATER := Color("72dcff")
var game
var mode := 0
var buttons: Array[Button] = []
var legend := Label.new()
var tags: Array[Rect2] = []
var font: Font
var hover_label: Label3D
var labels_hidden := false

func setup(host, toolbar: VBoxContainer) -> void:
	game = host
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	font = get_theme_default_font()
	var row := HBoxContainer.new()
	toolbar.add_child(row)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 5)
	for i in MODES.size():
		var b := Button.new()
		b.text = MODES[i]
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size.x = 58
		b.tooltip_text = MODES[i] + "模式  ·  M 循环切换"
		b.pressed.connect(select.bind(i))
		row.add_child(b)
		buttons.append(b)
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legend.add_theme_font_size_override("font_size", 13)
	legend.add_theme_color_override("font_color", Color("fff6e2"))
	legend.add_theme_color_override("font_outline_color", Color("1c2c2a"))
	legend.add_theme_constant_override("outline_size", 5)
	toolbar.add_child(legend)
	select(0)

func cycle() -> void:
	select((mode + 1) % MODES.size())

func select(index: int) -> void:
	mode = index
	for i in buttons.size():
		var b := buttons[i]
		b.add_theme_stylebox_override("normal", game._style_box(game.COL_TEAL if i == mode else Color("fbf4e4ee"), game.COL_GOLD if i == mode else game.COL_BORDER, 1, 5, 6, 5, true))
		b.add_theme_stylebox_override("hover", game._style_box(game.COL_TEAL_LIGHT if i == mode else game.COL_PAPER_DEEP, game.COL_TEAL, 1, 5, 6, 5, true))
		b.add_theme_color_override("font_color", game.COL_IVORY if i == mode else game.COL_INK)
	legend.visible = mode != 0
	queue_redraw()

func _process(_delta: float) -> void:
	var blocked: bool = game.prologue != null or game._modal_blocking() or game.street.following
	var rec: Dictionary = game.occupied.get(game.hover_cell, {})
	var next: Label3D = null if blocked or mode != 0 or not bool(Settings.get_value("show_building_names")) else rec.get("label_node")
	if is_instance_valid(hover_label) and hover_label != next:
		hover_label.hide()
	hover_label = next
	if is_instance_valid(next):
		next.show()
	_toggle_world_labels(mode != 0)
	visible = not blocked and mode != 0
	if visible:
		queue_redraw()

func _toggle_world_labels(hide_them: bool) -> void:
	if hide_them:
		for cell in game.occupied:
			var rec: Dictionary = game.occupied[cell]
			if rec.origin != cell: continue
			var lbl: Label3D = rec.get("label_node")
			if is_instance_valid(lbl):
				lbl.visible = false
		labels_hidden = true
	elif labels_hidden:
		for cell in game.occupied:
			var rec: Dictionary = game.occupied[cell]
			if rec.origin != cell: continue
			var lbl: Label3D = rec.get("label_node")
			if is_instance_valid(lbl):
				lbl.visible = true
		labels_hidden = false

func production(rec: Dictionary) -> String:
	var id := String(rec.id)
	if rec.has("construction_remaining"):
		return "施工 %d秒" % ceili(rec.construction_remaining)
	if not rec.get("active", true):
		return "缺匠"
	for job in game.production_queue:
		var stage: Dictionary = job.stages[0]
		if stage.shop == id:
			return "%d/%d" % [floori(job.elapsed / stage.seconds), stage.qty]
	var cycle := float(game.building_specs_by_id.get(id, {}).get("cycle", 0))
	if cycle <= 0:
		return ""
	var stock: Dictionary = game.inv
	match id:
		"mill":
			if stock.raw_grain < 2: return "缺原粮"
		"silk_wash":
			if stock.silkworm < 1: return "缺蚕茧"
		"dye_workshop":
			if stock.plain_cloth < 1 and stock.plant_dye >= 3: return "缺素布"
		"loom":
			if stock.cotton + stock.ramie == 0 and (game.current_phase < 3 or stock.raw_silk == 0 or stock.plant_dye == 0):
				return "缺织料"
		"embroidery_tailor", "jacquard_loom":
			if game.current_phase < 3: return "待三阶"
			if stock.raw_silk < (2 if id == "jacquard_loom" else 1): return "缺生丝"
			if stock.plant_dye < 1: return "缺染料"
	return "%d%%" % floori(100.0 * float(rec.progress) / cycle)

func _project(cell: Vector2i) -> Vector2:
	return game.camera.unproject_position(game._cell_to_world(cell, 0.18))

func _tile(cell: Vector2i, color: Color) -> void:
	var center: Vector3 = game._cell_to_world(cell, 0.17)
	var poly := PackedVector2Array()
	for d in [Vector3(-1,0,-1),Vector3(1,0,-1),Vector3(1,0,1),Vector3(-1,0,1)]:
		var point: Vector3 = center + d * game.CELL_M * 0.47
		if game.camera.is_position_behind(point): return
		poly.append(game.camera.unproject_position(point))
	draw_colored_polygon(poly, Color(color, 0.36))
	poly.append(poly[0])
	draw_polyline(poly, color, 1.8, true)

func _tag(pos: Vector2, caption: String, color: Color) -> void:
	var w := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 14
	var box := Rect2(pos - Vector2(w / 2, 12), Vector2(w, 24))
	for lift in [0, -28, 28, -56, 56, -84, 84]:
		var candidate := Rect2(box.position + Vector2(0, lift), box.size)
		var clash := false
		for other in tags:
			if candidate.intersects(other):
				clash = true
				break
		if not clash:
			box = candidate
			break
	tags.append(box)
	draw_rect(box, Color("172f31ed"))
	draw_rect(box, color, false, 1.5)
	draw_string(font, box.position + Vector2(7,17), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)

func _draw() -> void:
	if not visible or mode == 0: return
	tags.clear()
	if mode == 2:
		for x in game.GRID_N:
			for y in game.GRID_N:
				var cell := Vector2i(x,y)
				var rec: Dictionary = game.occupied.get(cell,{})
				if game.NETWORKS.is_canal(rec.get("id","")):
					_tile(cell, Color("248af0"))
				elif rec.is_empty():
					var irrigated: bool = game._has_water_bonus(cell)
					var boosted: bool = game._has_mill_bonus(cell)
					if irrigated or boosted:
						_tile(cell, JADE if irrigated and boosted else (GOLD if boosted else WATER))
	var running := 0
	var waiting := 0
	var beneficiaries := 0
	var visitors := 0
	for cell in game.occupied:
		var rec: Dictionary = game.occupied[cell]
		if rec.origin != cell: continue
		var id := String(rec.id)
		var spec: Dictionary = game.building_specs_by_id.get(id,{})
		var pos := _project(cell)
		match mode:
			1:
				var status := production(rec)
				if status.is_empty(): continue
				var stopped := status.begins_with("缺") or status.begins_with("待")
				if stopped: waiting += 1
				else: running += 1
				_tag(pos, status, RED if stopped else JADE)
			2:
				if id in game.IRRIGATED_BUILDINGS:
					var wet: bool = game._has_water_bonus(cell)
					var boosted: bool = id in ["grain_field", "wheat_field"] and game._has_mill_bonus(cell)
					if wet or boosted: beneficiaries += 1
					if not bool(Settings.get_value("show_water_bonus")):
						continue
					if boosted:
						_tag(pos, "灌溉 · 粮+30%" if wet else "粮+30%", GOLD)
					else:
						_tag(pos, "受益" if wet else "未接水", JADE if wet else RED)
			3:
				var need := int(spec.get("workers",0))
				if id == "residence":
					_tag(pos, "施工中" if rec.has("construction_remaining") else "席位 +2", GOLD)
				elif need > 0:
					_tag(pos, "%d/%d" % [need if rec.active else 0, need], JADE if rec.active else RED)
			4:
				if id == "market_stalls":
					_tag(pos, "市集 +2单", GOLD)
	if mode == 4:
		for person in game.residents:
			if not person.visible or not person.role in game.street.ROLES.values(): continue
			visitors += 1
			var pos: Vector2 = game.camera.unproject_position(person.global_position)
			draw_circle(pos, 14, Color(GOLD, 0.28))
			draw_circle(pos, 5, GOLD)
			draw_arc(pos, 11, 0, TAU, 24, GOLD, 1.5, true)
	legend.text = ["", "运转 %d　停工 %d　·　批次件数 / 日常进度" % [running, waiting],
		"浅蓝灌溉　金色增粮　青绿兼得　受益 %d 处" % beneficiaries,
		"派工 %d / %d　住宅 %d / %d　·　在岗 / 需求" % [game.assigned_artisans, game._effective_artisans(), game.artisans, game.artisan_capacity],
		"%s　·　金点为潜在顾客 %d 人　成交 %d 单" % [game.street.STAGES[game.street.stage],visitors,game.civilian_sold_count]][mode]
