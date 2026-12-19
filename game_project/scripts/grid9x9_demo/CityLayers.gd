extends Control

const MODES := ["正常", "生产", "水利", "人口", "商业"]
const MODE_ICONS := [
	preload("res://assets/songting/ui/map_modes/map.png"),
	preload("res://assets/songting/ui/map_modes/production.png"),
	preload("res://assets/songting/ui/map_modes/water.png"),
	preload("res://assets/songting/ui/map_modes/population.png"),
	preload("res://assets/songting/ui/map_modes/commerce.png"),
]
# 各原图的透明留白不同，按 2048 像素画布上的实际图案取景。
const ICON_REGIONS := [
	Rect2(290, 386, 1468, 1066), Rect2(266, 410, 1554, 1338),
	Rect2(200, 318, 1680, 1414), Rect2(348, 496, 1360, 1200),
	Rect2(240, 342, 1590, 1426),
]
const GOLD := Color("ffdf90")
const JADE := Color("8bf2ce")
const RED := Color("ffad93")
const WATER := Color("72dcff")
const MAP_VEIL := Color(1.0, 1.0, 1.0, 0.4)
const THOUGHT_ART := preload("res://assets/songting/ui/map_modes/thought.png")
const ORDER_ART := preload("res://assets/songting/ui/map_modes/order.png")

class OrderBubble extends TextureButton:
	var order: Dictionary
	var customer: Node3D

var order_bubbles: Array[OrderBubble] = []
var _customers: Array = []
var _orders: Array = []
var _thought := AtlasTexture.new()
var _scroll := AtlasTexture.new()
var game
var mode := 0
var buttons: Array[Button] = []
var legend := Label.new()
var tags: Array[Rect2] = []
var staffing_tags: Dictionary = {}
var font: Font
var hover_label: Label3D
var labels_hidden := false

func setup(host, toolbar: VBoxContainer) -> void:
	game = host
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	font = get_theme_default_font()
	_thought.atlas = THOUGHT_ART
	_thought.region = Rect2(50, 30, 412, 334)
	_scroll.atlas = ORDER_ART
	_scroll.region = Rect2(69, 88, 369, 340)
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.mouse_filter = MOUSE_FILTER_IGNORE
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legend.add_theme_font_size_override("font_size", 18)
	legend.add_theme_color_override("font_color", Color("fff6e2"))
	legend.add_theme_color_override("font_outline_color", Color("1c2c2a"))
	legend.add_theme_constant_override("outline_size", 5)
	toolbar.add_child(legend)
	var row := HBoxContainer.new()
	toolbar.add_child(row)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	var normal := _frame(Color.WHITE)
	var hover := _frame(Color("ffe7b9"))
	var selected := _frame(Color("a2ddcc"))
	for i in MODES.size():
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(86, 76)
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.tooltip_text = MODES[i] + "模式  ·  M 循环切换"
		b.add_theme_stylebox_override("normal", normal)
		b.add_theme_stylebox_override("hover", hover)
		b.add_theme_stylebox_override("pressed", selected)
		b.add_theme_stylebox_override("hover_pressed", selected)
		b.pressed.connect(select.bind(i))
		row.add_child(b)
		buttons.append(b)
		var art := AtlasTexture.new()
		art.atlas = MODE_ICONS[i]
		var scale_factor := art.atlas.get_width() / 2048.0
		var region: Rect2 = ICON_REGIONS[i]
		art.region = Rect2(region.position * scale_factor, region.size * scale_factor)
		art.filter_clip = true
		var icon := TextureRect.new()
		icon.texture = art
		icon.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(3, 0)
		icon.size = Vector2(80, 70)
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(icon)
	select(0)

func _frame(tint: Color) -> StyleBoxTexture:
	var paper: StyleBoxTexture = game._build_paper_style(0)
	paper.modulate_color = tint
	# 图标上沿仍在按钮热区内，纸框从下方开始绘制。
	paper.expand_margin_top = -16
	return paper

func cycle() -> void:
	select((mode + 1) % MODES.size())

func select(index: int) -> void:
	mode = index
	staffing_tags.clear()
	if mode in [3, 4]:
		game._close_resident_editor()
		game.hovered_resident = null
		game.resident_card.hide()
	if mode == 3:
		game.inspector.close()
		if game.build_window.visible:
			game._set_build_open(false)
	if mode != 4:
		for bubble in order_bubbles:
			bubble.hide()
	for i in buttons.size():
		buttons[i].set_pressed_no_signal(i == mode)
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
	if visible and mode == 4:
		_update_order_bubbles()
	if visible:
		queue_redraw()

func _orders_changed() -> bool:
	if _orders.size() != game.civilian_orders.size():
		return true
	for i in _orders.size():
		if not is_same(_orders[i], game.civilian_orders[i]):
			return true
	return false

func _rebuild_order_bubbles() -> void:
	for bubble in order_bubbles:
		bubble.hide()
		bubble.queue_free()
	order_bubbles.clear()
	_orders = game.civilian_orders.duplicate()
	# 客帖只记录客群。先给单一客群分配代表，合单优先选还没有订单的居民。
	var pending := _orders.duplicate()
	pending.sort_custom(func(a, b): return a.audience.size() < b.audience.size())
	var load_by_person := {}
	for order in pending:
		var customer: Node3D = null
		for group in order.audience:
			var role: String = game.street.ROLES.get(group.group, "")
			for person in _customers:
				if person.role != role:
					continue
				if customer == null or load_by_person.get(person, 0) < load_by_person.get(customer, 0):
					customer = person
		if customer == null:
			continue
		load_by_person[customer] = load_by_person.get(customer, 0) + 1
		var bubble := OrderBubble.new()
		bubble.order = order
		bubble.customer = customer
		bubble.ignore_texture_size = true
		bubble.stretch_mode = TextureButton.STRETCH_SCALE
		bubble.texture_normal = _thought
		bubble.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		bubble.size = Vector2(68, 55)
		bubble.focus_mode = FOCUS_NONE
		bubble.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		bubble.tooltip_text = order.title
		bubble.pressed.connect(_open_order.bind(order))
		var icon := TextureRect.new()
		icon.texture = _scroll
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size = Vector2(38, 35)
		icon.position = Vector2(15, 6)
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		bubble.add_child(icon)
		add_child(bubble)
		order_bubbles.append(bubble)

func _update_order_bubbles() -> void:
	var people: Array = game.residents.filter(func(p): return p.is_visible_in_tree())
	if _customers != people or _orders_changed():
		_customers = people
		_rebuild_order_bubbles()
	var occupied: Array[Rect2] = []
	for bubble in order_bubbles:
		var head := bubble.customer.global_position + Vector3.UP * 1.15
		bubble.visible = game.camera.is_position_in_frustum(head)
		if not bubble.visible:
			continue
		var anchor: Vector2 = game.camera.unproject_position(head)
		_place_bubble(bubble, anchor, occupied)

func _place_bubble(bubble: OrderBubble, anchor: Vector2, occupied: Array[Rect2]) -> void:
	# 先尝试头顶两侧，再往上错开。只翻转云朵，订单上的字始终正向。
	var bounds := Rect2(Vector2.ZERO, size)
	var step := bubble.size.y + 3
	for row in range(occupied.size() + 1):
		var y := maxf(0, anchor.y - (row + 1) * step)
		for left in [false, true]:
			var x := anchor.x - (bubble.size.x - 5 if left else 5.0)
			var box := Rect2(Vector2(x, y).round(), bubble.size)
			if not bounds.encloses(box) or occupied.any(func(other): return box.intersects(other)):
				continue
			bubble.flip_h = left
			bubble.position = box.position
			occupied.append(box)
			return
	# 镜头顶缘没有向上展开的空间时，沿屏幕上方寻找空位。
	for col in range(1, occupied.size() + 2):
		for side in [-1, 1]:
			var x: float = anchor.x + side * col * (bubble.size.x + 3) - bubble.size.x / 2
			var box := Rect2(Vector2(x, 0).round(), bubble.size)
			if bounds.encloses(box) and not occupied.any(func(other): return box.intersects(other)):
				bubble.flip_h = side < 0
				bubble.position = box.position
				occupied.append(box)
				return
	bubble.hide()

func open_customer_order(person: Node3D) -> void:
	# 同一人有多单时，点人打开第一张，其他订单仍可逐个点击气泡。
	for bubble in order_bubbles:
		if bubble.customer == person:
			_open_order(bubble.order)
			return

func _open_order(order: Dictionary) -> void:
	if mode != 4 or game._modal_blocking() or game.prologue or game.game_over:
		return
	# 插入急单或客帖过期时下标会变化，只打开原来的订单。
	for i in game.civilian_orders.size():
		if is_same(game.civilian_orders[i], order) and order.remaining > 0:
			if game.build_window.visible:
				game._set_build_open(false)
			game._open_civilian_desk(i)
			return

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

func staffing_cell_at(point: Vector2) -> Vector2i:
	for cell in staffing_tags:
		if staffing_tags[cell].has_point(point):
			return cell
	return game.OUTSIDE

func _tag(pos: Vector2, caption: String, color: Color) -> Rect2:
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
	return box

func _draw() -> void:
	if not visible or mode == 0: return
	# 先淡化地图，再绘制水利范围、建筑标注和客流标记。
	draw_rect(Rect2(Vector2.ZERO, size), MAP_VEIL)
	tags.clear()
	staffing_tags.clear()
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
	if mode == 4:
		for bubble in order_bubbles:
			if bubble.visible:
				tags.append(bubble.get_rect())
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
					if rec.has("construction_remaining"):
						_tag(pos, "施工中", GOLD)
					else:
						var count := int(rec.get("staff_count", 0))
						staffing_tags[cell] = _tag(pos, "%d/%d" % [count, need], JADE if rec.active else RED)
			4:
				if id in ["market_stalls", "silk_market"]:
					_tag(pos, "市集 +2单", GOLD)
	legend.text = ["", "运转 %d　停工 %d　·　批次件数 / 日常进度" % [running, waiting],
		"浅蓝灌溉　金色增粮　青绿兼得　受益 %d 处" % beneficiaries,
		"派工 %d / %d　空闲 %d　住宅 %d / %d\n在岗 / 需求　·　左键增派一人　右键撤回一人" % [game.assigned_artisans, game._effective_artisans(), game._recalc_assigned_artisans(), game.artisans, game.artisan_capacity],
		"%s　·　点击顾客或气泡查看订单　·　成交 %d 单" % [game.street.STAGES[game.street.stage],game.civilian_sold_count]][mode]
