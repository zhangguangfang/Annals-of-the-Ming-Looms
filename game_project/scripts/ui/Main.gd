extends Node3D

const GarmentPreview = preload("res://scripts/ui/GarmentPreview.gd")
const TILE := 10.0
const RIVER_ROW := 0
const WHEEL_CELL := Vector2i(-3, 0)
const COLORS := {
	"草地": Color("#687b55"),
	"河水": Color("#477b80"),
	"石桥": Color("#b7a88b"),
	"素白": Color("#e8dfc5"),
	"绯红": Color("#a93d35"),
	"官青": Color("#3e607a"),
	"官绿": Color("#4c765c"),
	"玄色": Color("#30343a"),
	"赭黄": Color("#b2874d")
}
const STATIONS := {
	"farm": {"name": "桑棉染料圃", "cost": 12.0, "workers": 1, "stage": 1, "color": Color("#76824c"), "desc": "选择棉、麻、染料或蚕茧原料"},
	"loom": {"name": "织机坊", "cost": 25.0, "workers": 1, "stage": 1, "color": Color("#9a7451"), "desc": "棉麻纺纱织布，蚕丝织袍料"},
	"dye": {"name": "草木染坊", "cost": 28.0, "workers": 1, "stage": 2, "color": Color("#a84b3e"), "desc": "草木染料入缸，水车覆盖可提升品质"},
	"silk": {"name": "练丝漂洗坊", "cost": 22.0, "workers": 1, "stage": 3, "color": Color("#c5a454"), "desc": "蚕茧煮练脱胶，制成生丝"},
	"tailor": {"name": "裁绣成衣坊", "cost": 30.0, "workers": 1, "stage": 3, "color": Color("#9a5960"), "desc": "为官服织绣品级补子"},
	"drawloom": {"name": "花楼提花坊", "cost": 60.0, "workers": 2, "stage": 4, "color": Color("#9b7845"), "desc": "双人协同织造妆花与织金袍料"},
	"house": {"name": "匠户院", "cost": 18.0, "workers": 0, "stage": 1, "color": Color("#887867"), "desc": "增加匠人总数 2 人"}
}
const TASKS := [
	{"title": "永乐 · 织局呈样敕令", "target": "素棉布 ×2 匹", "kind": "stock", "key": "cloth", "count": 2, "quality": 55, "seconds": 180.0, "act": 1, "stage": 1, "reward": 24.0, "penalty": 20.0, "score_penalty": 20, "event": "礼部申饬"},
	{"title": "永乐 · 祭礼正色敕令", "target": "正色彩布 ×1 匹", "kind": "stock", "key": "dyed_cloth", "count": 1, "quality": 65, "seconds": 180.0, "act": 1, "stage": 2, "reward": 30.0, "penalty": 25.0, "score_penalty": 20, "event": "礼部催办"},
	{"title": "永乐 · 三品朝会冠服", "target": "孔雀补服 ×1 套", "kind": "garment", "shape": "文武圆领官袍", "color": "绯红", "badge": "孔雀", "quality": 70, "seconds": 210.0, "act": 1, "stage": 3, "reward": 42.0, "penalty": 25.0, "score_penalty": 20, "event": "礼部申饬"},
	{"title": "弘治 · 京营军礼敕令", "target": "玄色战袍 ×1 件", "kind": "garment", "shape": "军用胖袄", "color": "玄色", "badge": "无纹", "quality": 65, "seconds": 210.0, "act": 2, "stage": 3, "reward": 38.0, "penalty": 35.0, "score_penalty": 30, "event": "京营误期 · 御史弹劾"},
	{"title": "万历 · 大典御用敕令", "target": "一品仙鹤织金朝服 ×1 套", "kind": "garment", "shape": "文武圆领官袍", "color": "绯红", "badge": "仙鹤", "quality": 80, "seconds": 240.0, "act": 3, "stage": 4, "reward": 60.0, "penalty": 50.0, "score_penalty": 35, "event": "考成法严惩 · 停职察看"}
]

var stock := {
	"silver": 80.0, "artisans": 3, "cotton": 6, "ramie": 4, "dye": 0,
	"cocoons": 0, "silk": 0, "gold_thread": 0, "yarn": 0, "cloth": 0,
	"dyed_cloth": 0, "robe_fabric": 0, "badges": 0
}
var performance := 65
var unlocked_stage := 1
var current_task := 0
var current_act := 1
var task_time_left := 0.0
var task_duration := 0.0
var task_complete := false
var task_failed := false
var ended := false
var last_quality := 60
var selected_build_type := ""
var selected_site := -1
var sites: Array[Dictionary] = []
var occupied: Dictionary = {}
var next_site_id := 0
var tick_clock := 0.0
var refresh_clock := 0.0
var alert_phase := 0.0
var design_open := false
var design_shape := "百姓素衣"
var design_color := "素白"
var design_badge := "无纹"
var design_rank := 9
var prepared_garment: Dictionary = {}
var civil_orders := 0
var log_lines: Array[String] = []

var camera: Camera3D
var hud: CanvasLayer
var root_control: Control
var top_stats: Label
var order_title: Label
var order_details: Label
var order_clock: Label
var order_progress: ProgressBar
var order_panel: PanelContainer
var order_button: Button
var era_label: Label
var site_title: Label
var site_details: Label
var run_button: Button
var crop_buttons: HBoxContainer
var build_hint: Label
var log_label: Label
var designer_panel: PanelContainer
var design_status: Label
var design_price: Label
var preview: Control
var design_action: Button
var event_popup: PanelContainer
var event_text: Label
var map_select_ring: MeshInstance3D


func _ready() -> void:
	_build_world()
	_build_hud()
	_begin_task(0)
	_log("织造局开张。先建织机坊，再点选作坊开机；地图中官河、水车、织造署与绸缎市集沿用团队既有建模素材。")
	_refresh_ui()


func _process(delta: float) -> void:
	if not ended and not task_complete and not task_failed:
		task_time_left = maxf(0.0, task_time_left - delta)
		if task_time_left <= 0.0:
			_fail_task()
	tick_clock += delta
	if tick_clock >= 7.0:
		tick_clock = 0.0
		_production_tick()
	refresh_clock += delta
	if refresh_clock >= 0.2:
		refresh_clock = 0.0
		_refresh_ui()
	alert_phase += delta * 4.0
	if order_panel and task_time_left <= task_duration * 0.25 and not task_complete and not task_failed:
		var style := order_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if style:
			style.bg_color = Color("#5a2825").lerp(Color("#87352d"), (sin(alert_phase) + 1.0) * 0.5)


func _unhandled_input(event: InputEvent) -> void:
	if design_open or ended:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select_world_at(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		camera.size = maxf(72.0, camera.size - 7.0)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		camera.size = minf(160.0, camera.size + 7.0)


func _build_world() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#6d8690")
	sky_mat.sky_horizon_color = Color("#d8c9a3")
	sky_mat.ground_bottom_color = Color("#394a48")
	sky_mat.ground_horizon_color = Color("#c4b48d")
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b6b09b")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -34.0, 0.0)
	sun.light_color = Color("#ffe0ad")
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	add_child(sun)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 116.0
	camera.position = Vector3(95.0, 115.0, 105.0)
	camera.look_at_from_position(camera.position, Vector3.ZERO, Vector3.UP)
	camera.current = true
	add_child(camera)

	_make_ground()
	_add_landmark("res://assets/models/Baifu_Waterwheel.glb", Vector3(-30.0, 0.0, 0.0), 0.84, "白浮水车 · 活水漂清", Vector2i(-3, 0))
	_add_landmark("res://assets/models/Yunjian_Office.glb", Vector3(0.0, 0.0, -20.0), 0.72, "织造署", Vector2i(0, -2))
	_add_landmark("res://assets/models/Yudeng_Market.glb", Vector3(30.0, 0.0, 30.0), 0.72, "绸缎市集", Vector2i(3, 3))
	_make_waterwheel_radius()


func _make_ground() -> void:
	for z in range(-4, 5):
		for x in range(-4, 5):
			var cell := Vector2i(x, z)
			var water: bool = z == RIVER_ROW and abs(x) != 2
			var bridge: bool = z == RIVER_ROW and abs(x) == 2
			var tile_color: Color = COLORS["河水"] if water else (COLORS["石桥"] if bridge else COLORS["草地"])
			var tile := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(TILE - 0.15, 0.34 if not water else 0.16, TILE - 0.15)
			tile.mesh = mesh
			tile.position = Vector3(x * TILE, -0.16 if not water else -0.24, z * TILE)
			tile.material_override = _material(tile_color, 0.88)
			add_child(tile)
			if bridge:
				_make_bridge_detail(Vector3(x * TILE, 0.03, 0.0))
			if not water:
				var body := StaticBody3D.new()
				body.position = Vector3(x * TILE, 0.02, z * TILE)
				var shape := CollisionShape3D.new()
				var box := BoxShape3D.new()
				box.size = Vector3(TILE - 0.2, 0.28, TILE - 0.2)
				shape.shape = box
				body.add_child(shape)
				body.set_meta("cell", cell)
				add_child(body)
			if z == RIVER_ROW:
				continue
			occupied[cell] = "landmark" if cell in [Vector2i(0, -2), Vector2i(3, 3)] else ""
			if cell == WHEEL_CELL:
				occupied[cell] = "landmark"

	# A quiet tree line frames the waterway and makes the small board read as a place.
	for x in [-4, -1, 1, 4]:
		for z in [-4, 4]:
			_add_tree(Vector3(x * TILE + 2.0, 0.0, z * TILE))
	for z in [-3, 3]:
		_add_tree(Vector3(-43.0, 0.0, z * TILE + 2.0))
		_add_tree(Vector3(43.0, 0.0, z * TILE - 2.0))


func _make_bridge_detail(center: Vector3) -> void:
	var bridge_root := Node3D.new()
	bridge_root.position = center
	add_child(bridge_root)
	for i in range(-3, 4):
		_add_box(bridge_root, Vector3(1.25, 0.2, 8.7), Color("#b59a72"), Vector3(i * 1.35, 0.2, 0.0))
	for side in [-1.0, 1.0]:
		_add_box(bridge_root, Vector3(0.3, 0.7, 9.0), Color("#7b6951"), Vector3(0.0, 0.55, side * 4.4))


func _add_tree(at: Vector3) -> void:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	_add_box(root, Vector3(0.55, 2.4, 0.55), Color("#67513a"), Vector3(0.0, 1.2, 0.0))
	var crown := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.65
	mesh.height = 3.2
	crown.mesh = mesh
	crown.position = Vector3(0.0, 3.1, 0.0)
	crown.material_override = _material(Color("#596947"), 0.9)
	root.add_child(crown)


func _add_landmark(path: String, at: Vector3, scale_value: float, caption: String, cell: Vector2i) -> void:
	var scene := load(path) as PackedScene
	if scene == null:
		push_warning("无法载入团队复用模型：" + path)
		return
	var model := scene.instantiate() as Node3D
	model.position = at
	model.scale = Vector3.ONE * scale_value
	add_child(model)
	occupied[cell] = "landmark"
	var title := Label3D.new()
	title.text = caption
	title.font_size = 38
	title.outline_size = 8
	title.modulate = Color("#f2e5c8")
	title.position = at + Vector3(0.0, 8.5, 0.0)
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(title)


func _make_waterwheel_radius() -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 18.0
	torus.outer_radius = 18.35
	ring.mesh = torus
	ring.position = Vector3(WHEEL_CELL.x * TILE, 0.025, WHEEL_CELL.y * TILE)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.48, 0.82, 0.79, 0.52)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	ring.material_override = material
	add_child(ring)
	map_select_ring = ring


func _material(color: Color, roughness: float = 0.8) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _add_box(parent: Node3D, size: Vector3, color: Color, at: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.material_override = _material(color)
	part.position = at
	part.rotation = rot
	parent.add_child(part)
	return part


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 10
	add_child(hud)
	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_PASS
	hud.add_child(root_control)

	var top := _panel(Vector2(20, 14), Vector2(1560, 58), Color("#252b29", 0.94))
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 22)
	_margin(top, 12)
	var top_box := top.get_child(0).get_child(0) as VBoxContainer
	top_box.add_child(top_row)
	top_stats = _label("银两 80  ·  棉花 6  ·  苎麻 4  ·  匠人 0/3  ·  考成 65", 17, Color("#f1e5cc"))
	top_row.add_child(top_stats)
	era_label = _label("永乐 · 第一幕", 17, Color("#d7bd78"))
	top_row.add_child(era_label)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(space)
	var speed_btn := _button("暂停 / 继续", 130)
	speed_btn.pressed.connect(_toggle_pause)
	top_row.add_child(speed_btn)
	var camera_btn := _button("重置视角", 100)
	camera_btn.pressed.connect(_reset_camera)
	top_row.add_child(camera_btn)

	order_panel = _panel(Vector2(20, 82), Vector2(420, 204), Color("#552a26", 0.96), Color("#c8955a"))
	var order_box := _content_box(order_panel)
	order_title = _label("朱批敕令", 19, Color("#ffe2ae"))
	order_box.add_child(order_title)
	order_details = _label("准备敕令…", 15, Color("#f5e9d5"))
	order_details.custom_minimum_size.y = 58
	order_box.add_child(order_details)
	order_clock = _label("剩余 03:00", 16, Color("#ffd7aa"))
	order_box.add_child(order_clock)
	order_progress = ProgressBar.new()
	order_progress.custom_minimum_size.y = 14
	order_progress.show_percentage = false
	order_box.add_child(order_progress)
	order_button = _button("验看交旨", 170)
	order_button.pressed.connect(_order_action)
	order_box.add_child(order_button)

	var build_panel := _panel(Vector2(20, 302), Vector2(246, 560), Color("#2d3330", 0.96))
	var build_box := _content_box(build_panel)
	build_box.add_child(_label("坊市营造", 19, Color("#e8d8b5")))
	build_hint = _label("选建筑后点击空地布置。每个开机作坊占用匠人。", 13, Color("#bbb9aa"))
	build_hint.custom_minimum_size.y = 42
	build_box.add_child(build_hint)
	for key in ["farm", "loom", "dye", "silk", "tailor", "drawloom", "house"]:
		var data: Dictionary = STATIONS[key]
		var btn := _button("%s  ·  %.0f 两" % [data.name, data.cost], 210)
		btn.pressed.connect(_select_build_type.bind(key))
		build_box.add_child(btn)
	var design_btn := _button("衣冠设计台", 210, Color("#785e40"))
	design_btn.pressed.connect(_open_designer)
	build_box.add_child(design_btn)
	var civilian_btn := _button("承接民间礼俗订单", 210, Color("#53634d"))
	civilian_btn.pressed.connect(_open_civilian_order)
	build_box.add_child(civilian_btn)

	var site_panel := _panel(Vector2(1260, 82), Vector2(320, 530), Color("#292f2c", 0.96))
	var site_box := _content_box(site_panel)
	site_box.add_child(_label("作坊与产线", 19, Color("#e8d8b5")))
	site_title = _label("尚未选中作坊", 16, Color("#f1e5cc"))
	site_box.add_child(site_title)
	site_details = _label("在地图上点击已建作坊，查看工序与开机状态。", 14, Color("#c8c2b2"))
	site_details.custom_minimum_size.y = 86
	site_box.add_child(site_details)
	crop_buttons = HBoxContainer.new()
	for crop in ["棉花", "苎麻", "染料", "蚕茧"]:
		var btn := _button(crop, 62)
		btn.pressed.connect(_set_crop.bind(crop))
		crop_buttons.add_child(btn)
	crop_buttons.visible = false
	site_box.add_child(crop_buttons)
	var site_row := HBoxContainer.new()
	var selection_btn := _button("切换开机 / 停机", 155)
	selection_btn.pressed.connect(_toggle_selected_site)
	site_row.add_child(selection_btn)
	run_button = _button("单批投料", 125, Color("#53634d"))
	run_button.pressed.connect(_run_one_batch)
	site_row.add_child(run_button)
	site_box.add_child(site_row)
	var rule_note := _label("活水漂清：距水车两格内，农圃产出 +25%，练丝/染布品质 +15。\n花楼提花：同时需要挽花工与织手两名匠人。", 13, Color("#a9c9bd"))
	rule_note.custom_minimum_size.y = 68
	site_box.add_child(rule_note)
	var progress_btn := _button("推进至下一道敕令", 270, Color("#745c3e"))
	progress_btn.pressed.connect(_accept_next_order)
	site_box.add_child(progress_btn)

	var log_panel := _panel(Vector2(284, 750), Vector2(944, 120), Color("#242a28", 0.92))
	var log_box := _content_box(log_panel)
	log_box.add_child(_label("织造局纪事", 15, Color("#d4bf8c")))
	log_label = _label("", 13, Color("#d4d4c9"))
	log_label.custom_minimum_size.y = 66
	log_box.add_child(log_label)

	_build_designer()
	_build_event_popup()


func _panel(at: Vector2, size: Vector2, color: Color, border: Color = Color("#675d49")) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = at
	panel.size = size
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", style)
	root_control.add_child(panel)
	return panel


func _margin(parent: Control, inset: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", inset)
	margin.add_theme_constant_override("margin_right", inset)
	margin.add_theme_constant_override("margin_top", inset)
	margin.add_theme_constant_override("margin_bottom", inset)
	parent.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 7)
	margin.add_child(box)
	return margin


func _content_box(panel: PanelContainer) -> VBoxContainer:
	var margin := _margin(panel, 2)
	return margin.get_child(0) as VBoxContainer


func _label(text_value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(text_value: String, min_width: float, fill: Color = Color("#424944")) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = Vector2(min_width, 36)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.add_theme_font_size_override("font_size", 14)
	var normal := StyleBoxFlat.new()
	normal.bg_color = fill
	normal.border_color = Color("#978665")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(0.13)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_color_override("font_color", Color("#f3ead7"))
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	return button


func _build_designer() -> void:
	designer_panel = _panel(Vector2(405, 126), Vector2(790, 600), Color("#ece3ce", 0.99), Color("#9d7546"))
	designer_panel.visible = false
	designer_panel.add_theme_color_override("font_color", Color("#332d25"))
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 9)
	designer_panel.add_child(outer)
	var header := HBoxContainer.new()
	header.add_child(_label("衣冠画样 · 设计台", 22, Color("#4d3b2b")))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var close_btn := _button("收起", 74, Color("#785e40"))
	close_btn.pressed.connect(_close_designer)
	header.add_child(close_btn)
	outer.add_child(header)
	outer.add_child(_label("选择形制、正色与纹样。官府敕令按礼制逐项核验，民间订单按礼俗契合和品质计价。", 14, Color("#5b5143")))
	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 20)
	outer.add_child(main_row)
	preview = GarmentPreview.new()
	preview.custom_minimum_size = Vector2(300, 390)
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.set_design(design_shape, COLORS[design_color], design_badge, design_rank)
	main_row.add_child(preview)
	var options := VBoxContainer.new()
	options.custom_minimum_size.x = 380
	options.add_theme_constant_override("separation", 6)
	main_row.add_child(options)
	options.add_child(_label("服装形制", 15, Color("#4d3b2b")))
	for shape in ["百姓素衣", "士人道袍", "文武圆领官袍", "军用胖袄", "昏礼吉服"]:
		var shape_btn := _button(shape, 310, Color("#74614a"))
		shape_btn.pressed.connect(_set_design_shape.bind(shape))
		options.add_child(shape_btn)
	options.add_child(_label("正色染样", 15, Color("#4d3b2b")))
	var swatches := HBoxContainer.new()
	for color_name in ["素白", "绯红", "官青", "官绿", "玄色"]:
		var swatch := _button(color_name, 64, COLORS[color_name])
		swatch.add_theme_color_override("font_color", Color.WHITE)
		swatch.pressed.connect(_set_design_color.bind(color_name))
		swatches.add_child(swatch)
	options.add_child(swatches)
	options.add_child(_label("补子与品级", 15, Color("#4d3b2b")))
	var badge_row := HBoxContainer.new()
	for badge in ["无纹", "仙鹤", "孔雀", "虎豹"]:
		var badge_btn := _button(badge, 72, Color("#8d714e"))
		badge_btn.pressed.connect(_set_design_badge.bind(badge))
		badge_row.add_child(badge_btn)
	options.add_child(badge_row)
	var rank_row := HBoxContainer.new()
	for rank in [1, 3, 5, 8, 9]:
		var rank_btn := _button("%d品" % rank, 56, Color("#68624e"))
		rank_btn.pressed.connect(_set_design_rank.bind(rank))
		rank_row.add_child(rank_btn)
	options.add_child(rank_row)
	design_status = _label("", 14, Color("#49624c"))
	design_status.custom_minimum_size.y = 44
	options.add_child(design_status)
	design_price = _label("民间估价：—", 16, Color("#795733"))
	options.add_child(design_price)
	design_action = _button("裁制所选样衣", 310, Color("#7f4d35"))
	design_action.pressed.connect(_craft_design)
	options.add_child(design_action)


func _build_event_popup() -> void:
	event_popup = _panel(Vector2(515, 244), Vector2(570, 340), Color("#2c312d", 0.99), Color("#c29b58"))
	event_popup.visible = false
	var box := _content_box(event_popup)
	box.add_child(_label("朝廷急报", 23, Color("#ead6a3")))
	event_text = _label("", 17, Color("#efe8d6"))
	event_text.custom_minimum_size.y = 170
	box.add_child(event_text)
	var close_btn := _button("谨受敕令", 200, Color("#79513d"))
	close_btn.pressed.connect(func(): event_popup.visible = false)
	box.add_child(close_btn)


func _begin_task(index: int) -> void:
	current_task = index
	if index >= TASKS.size():
		_ending()
		return
	var task: Dictionary = TASKS[index]
	current_act = int(task.act)
	unlocked_stage = maxi(unlocked_stage, int(task.stage))
	task_duration = float(task.seconds)
	task_time_left = task_duration
	task_complete = false
	task_failed = false
	prepared_garment.clear()
	var act_name: String = ["", "永乐", "弘治", "万历"][current_act]
	_announce("朱批敕令 · %s" % act_name, "%s\n限期：%s  ·  验看：品质 ≥ %d" % [task.target, _format_time(task_duration), task.quality])
	if current_act == 2:
		_era_event("弘治中兴 · 整饬武备", "京营校阅在即，朝廷颁下军礼敕令。军需转向棉麻战袍，按期交旨仍是第一要务。")
	elif current_act == 3:
		_era_event("万历维新 · 礼奢宁俭", "考成法严核织造，大典御用敕令期限明确。金线按订单开放，花楼提花需挽花工与织手双人协作。")
	elif index == 0:
		_era_event("永乐初定 · 礼乐肇兴", "先呈验素布样匹，熟悉农圃、纺织与官府验收。敕令置顶，逾期将受问责。")
	_log("接到新敕令：" + task.title)
	_refresh_ui()


func _announce(title: String, description: String) -> void:
	if event_popup == null:
		return
	event_text.text = title + "\n\n" + description
	event_popup.visible = true


func _era_event(title: String, body: String) -> void:
	if event_popup:
		event_text.text = title + "\n\n" + body
		event_popup.visible = true
	if era_label:
		era_label.text = ["", "永乐 · 第一幕", "弘治 · 第二幕", "万历 · 第三幕"][current_act]


func _select_build_type(key: String) -> void:
	var data: Dictionary = STATIONS[key]
	if int(data.stage) > unlocked_stage:
		_log("此作坊需第 %d 阶资源与技术开放。请先完成当前敕令。" % data.stage)
		return
	selected_build_type = key
	build_hint.text = "布置 %s · %.0f 两。点击任一空地。" % [data.name, data.cost]
	_log("已选营造：" + data.name + "。请在河岸空地点击落位。")


func _select_world_at(screen_pos: Vector2) -> void:
	var origin := camera.project_ray_origin(screen_pos)
	var direction := camera.project_ray_normal(screen_pos)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 300.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider := hit.collider as Node
	if collider.has_meta("site_id"):
		_select_site(int(collider.get_meta("site_id")))
		return
	if collider.has_meta("cell") and not selected_build_type.is_empty():
		_place_station(collider.get_meta("cell"))


func _place_station(cell: Vector2i) -> void:
	if cell.y == RIVER_ROW or occupied.get(cell, "") != "":
		_log("此处已有河道、桥梁或建筑，请另选空地。")
		return
	var data: Dictionary = STATIONS[selected_build_type]
	if float(stock.silver) < float(data.cost):
		_log("银两不足，暂不能营造 %s。" % data.name)
		return
	stock.silver -= float(data.cost)
	if selected_build_type == "house":
		stock.artisans += 2
		_create_station_node("house", cell, -1)
		occupied[cell] = "house"
		_log("匠户院落成，匠人总数增加 2 人。")
		selected_build_type = ""
		return
	var site_id := next_site_id
	next_site_id += 1
	var site := {"id": site_id, "type": selected_build_type, "cell": cell, "running": false, "timer": 0.0, "crop": "棉花", "quality": 60}
	sites.append(site)
	_create_station_node(selected_build_type, cell, site_id)
	occupied[cell] = selected_build_type
	selected_site = site_id
	_log("建成 %s。点击作坊后开机，匠人会派驻其中。" % data.name)
	selected_build_type = ""
	_refresh_ui()


func _create_station_node(key: String, cell: Vector2i, site_id: int) -> void:
	var root := Node3D.new()
	root.position = Vector3(cell.x * TILE, 0.0, cell.y * TILE)
	root.name = "Station_%s_%s" % [key, cell]
	add_child(root)
	var data: Dictionary = STATIONS[key]
	var color: Color = data.color
	_add_box(root, Vector3(8.4, 0.7, 8.4), Color("#9f9076"), Vector3(0.0, 0.33, 0.0))
	if key == "farm":
		for row in range(3):
			_add_box(root, Vector3(6.3, 0.15, 0.7), Color("#514938"), Vector3(0.0, 0.82, -2.3 + row * 2.1))
			for col in range(4):
				_add_box(root, Vector3(0.38, 0.95, 0.38), Color("#7d9d55"), Vector3(-2.5 + col * 1.65, 1.25, -2.3 + row * 2.1))
	else:
		_add_box(root, Vector3(6.2, 3.0, 5.8), color.darkened(0.22), Vector3(0.0, 2.1, 0.0))
		_add_box(root, Vector3(8.0, 0.32, 3.6), color.lightened(0.1), Vector3(0.0, 3.9, -1.3), Vector3(0.3, 0.0, 0.0))
		_add_box(root, Vector3(8.0, 0.32, 3.6), color, Vector3(0.0, 3.9, 1.3), Vector3(-0.3, 0.0, 0.0))
		_add_box(root, Vector3(0.9, 2.0, 0.15), Color("#e6d6b9"), Vector3(0.0, 1.5, -2.98))
		if key in ["dye", "silk", "tailor", "drawloom"]:
			_add_box(root, Vector3(1.1, 0.75, 1.1), Color("#6d5140"), Vector3(-2.0, 0.85, 2.4))
	var title := Label3D.new()
	title.text = data.name
	title.font_size = 32
	title.outline_size = 6
	title.modulate = Color("#f6ebd2")
	title.position = Vector3(0.0, 6.0, 0.0)
	title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(title)
	if site_id >= 0:
		var body := StaticBody3D.new()
		body.position = Vector3(cell.x * TILE, 2.4, cell.y * TILE)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(8.0, 5.0, 8.0)
		shape.shape = box
		body.add_child(shape)
		body.set_meta("site_id", site_id)
		add_child(body)


func _select_site(site_id: int) -> void:
	selected_site = site_id
	_refresh_site_panel()
	_log("已选中作坊，可单批投料或切换自动开机。")


func _selected_site_data() -> Dictionary:
	for site in sites:
		if int(site.id) == selected_site:
			return site
	return {}


func _toggle_selected_site() -> void:
	var site := _selected_site_data()
	if site.is_empty():
		return
	if not bool(site.running):
		var required := int(STATIONS[site.type].workers)
		if _assigned_workers() + required > int(stock.artisans):
			_log("匠人不足。建造匠户院可增加两名匠人。")
			return
		site.running = true
		_log("%s 开机，派驻匠人 %d 人。" % [STATIONS[site.type].name, STATIONS[site.type].workers])
	else:
		site.running = false
		_log("%s 停机，匠人已撤回。" % STATIONS[site.type].name)
	_refresh_site_panel()


func _run_one_batch() -> void:
	var site := _selected_site_data()
	if site.is_empty():
		return
	_process_site(site)
	_refresh_ui()


func _set_crop(crop_name: String) -> void:
	var site := _selected_site_data()
	if site.is_empty() or site.type != "farm":
		return
	var map := {"棉花": "cotton", "苎麻": "ramie", "染料": "dye", "蚕茧": "cocoons"}
	var chosen := String(map[crop_name])
	if chosen == "dye" and unlocked_stage < 2:
		_log("草木染料尚未开放。")
		return
	if chosen == "cocoons" and unlocked_stage < 3:
		_log("蚕茧养采尚未开放。")
		return
	site.crop = crop_name
	_log("农圃改种：" + crop_name)
	_refresh_site_panel()


func _assigned_workers() -> int:
	var total := 0
	for site in sites:
		if bool(site.running):
			total += int(STATIONS[site.type].workers)
	return total


func _production_tick() -> void:
	if ended:
		return
	for site in sites:
		if bool(site.running):
			_process_site(site)
	_refresh_ui()


func _process_site(site: Dictionary) -> void:
	var key: String = site.type
	var near_water := _near_water(site.cell)
	var bonus_quality := 15 if near_water else 0
	if key == "farm":
		var crop_map := {"棉花": "cotton", "苎麻": "ramie", "染料": "dye", "蚕茧": "cocoons"}
		var item: String = crop_map[site.crop]
		if item == "dye" and unlocked_stage < 2:
			return
		if item == "cocoons" and unlocked_stage < 3:
			return
		stock[item] = int(stock[item]) + 1
		_log("农圃收获 %s ×1%s。" % [site.crop, "（活水增产）" if near_water else ""])
	elif key == "loom":
		if unlocked_stage >= 3 and int(stock.silk) > 0 and int(stock.dye) > 0:
			stock.silk = int(stock.silk) - 1
			stock.dye = int(stock.dye) - 1
			stock.robe_fabric = int(stock.robe_fabric) + 1
			last_quality = clampi(65 + bonus_quality, 0, 100)
			_log("织机坊织成袍料 ×1，品质 %d。" % last_quality)
		elif int(stock.cotton) > 0 or int(stock.ramie) > 0:
			var fiber := "cotton" if int(stock.cotton) > 0 else "ramie"
			stock[fiber] = int(stock[fiber]) - 1
			stock.yarn = int(stock.yarn) + 1
			stock.cloth = int(stock.cloth) + 1
			last_quality = clampi(60 + bonus_quality, 0, 100)
			_log("织机坊完成纺纱与织布，布 ×1，品质 %d。" % last_quality)
		else:
			_log("织机坊缺棉花或苎麻。")
	elif key == "dye":
		if int(stock.cloth) <= 0 or int(stock.dye) <= 0:
			_log("染坊待料：需要素布 ×1、草木染料 ×1。")
			return
		stock.cloth = int(stock.cloth) - 1
		stock.dye = int(stock.dye) - 1
		stock.dyed_cloth = int(stock.dyed_cloth) + 1
		last_quality = clampi(60 + bonus_quality, 0, 100)
		_log("草木染坊完成正色染布，彩布 ×1，品质 %d。" % last_quality)
	elif key == "silk":
		if int(stock.cocoons) <= 0:
			_log("练丝坊待料：需要蚕茧 ×1。")
			return
		stock.cocoons = int(stock.cocoons) - 1
		stock.silk = int(stock.silk) + 1
		last_quality = clampi(60 + bonus_quality + 15, 0, 100)
		_log("蚕茧煮练漂洗，生丝 ×1，品质 %d。" % last_quality)
	elif key == "tailor":
		if unlocked_stage < 3:
			_log("裁绣坊待命，蚕丝补子配方尚未开放。")
			return
		if int(stock.silk) <= 0 or int(stock.dye) <= 0:
			_log("裁绣坊待料：需要生丝 ×1、染料 ×1。")
			return
		stock.silk = int(stock.silk) - 1
		stock.dye = int(stock.dye) - 1
		stock.badges = int(stock.badges) + 1
		_log("裁绣坊织绣补子 ×1。设计台可选文禽或武兽。")
	elif key == "drawloom":
		if int(stock.silk) < 2 or int(stock.dye) <= 0 or int(stock.gold_thread) <= 0:
			_log("花楼待料：需要生丝 ×2、染料 ×1、金线 ×1。")
			return
		stock.silk = int(stock.silk) - 2
		stock.dye = int(stock.dye) - 1
		stock.gold_thread = int(stock.gold_thread) - 1
		stock.robe_fabric = int(stock.robe_fabric) + 1
		last_quality = clampi(70 + bonus_quality + 15, 0, 100)
		_log("挽花工与织手协作，织成织金妆花袍料 ×1，品质 %d。" % last_quality)


func _near_water(cell: Vector2i) -> bool:
	return absi(cell.x - WHEEL_CELL.x) + absi(cell.y - WHEEL_CELL.y) <= 2


func _order_action() -> void:
	if task_failed:
		_reissue_task()
		return
	if task_complete:
		_accept_next_order()
		return
	var task: Dictionary = TASKS[current_task]
	if task.kind == "stock":
		var key: String = task.key
		if int(stock[key]) < int(task.count):
			_log("尚未备齐敕令物料：%s。" % task.target)
			return
		if last_quality < int(task.quality):
			_log("验看未过：品质 %d，敕令要求至少 %d。" % [last_quality, task.quality])
			return
		stock[key] = int(stock[key]) - int(task.count)
		_complete_task()
		return
	if prepared_garment.is_empty():
		_log("请先在衣冠设计台备制敕令指定形制、正色与补子。")
		return
	if prepared_garment.shape != task.shape or prepared_garment.color != task.color or prepared_garment.badge != task.badge:
		_log("礼制核验不符。敕令指定 %s · %s · %s。" % [task.shape, task.color, task.badge])
		performance = maxi(0, performance - 5)
		return
	if int(prepared_garment.quality) < int(task.quality):
		_log("成衣品质 %d 未达敕令门槛 %d。" % [prepared_garment.quality, task.quality])
		return
	prepared_garment.clear()
	_complete_task()


func _complete_task() -> void:
	var task: Dictionary = TASKS[current_task]
	task_complete = true
	var bonus := 1.15 if performance >= 80 else 1.0
	stock.silver = float(stock.silver) + float(task.reward) * bonus
	performance = clampi(performance + 12, 0, 100)
	_log("敕令如期交旨，拨银 %.0f 两，考成 +12。" % (task.reward * bonus))
	_announce("物勒工名 · 验看通过", "%s\n合礼、合色、品质达标。登记提督与匠户名号，敕令结案。" % task.target)
	_refresh_ui()


func _accept_next_order() -> void:
	if not task_complete:
		return
	if current_task + 1 >= TASKS.size():
		_ending()
		return
	_begin_task(current_task + 1)


func _fail_task() -> void:
	var task: Dictionary = TASKS[current_task]
	task_failed = true
	stock.silver = float(stock.silver) - float(task.penalty)
	performance = maxi(0, performance - int(task.score_penalty))
	for site in sites:
		site.running = false
	var title := String(task.event)
	_log("敕令逾期！触发【%s】：罚银 %.0f 两、考成 -%d、全作坊停机问责。" % [title, task.penalty, task.score_penalty])
	if performance <= 0 or (current_act == 3 and performance < 40):
		_ending(true)
		return
	_announce(title, "朝廷敕令逾期未完。罚银 %.0f 两，考成 -%d；全作坊停机 45 秒。可补办，但政绩已受重创。" % [task.penalty, task.score_penalty])
	_refresh_ui()


func _reissue_task() -> void:
	if ended:
		return
	task_failed = false
	task_complete = false
	task_duration = maxf(90.0, float(TASKS[current_task].seconds) * 0.65)
	task_time_left = task_duration
	_announce("补办敕令 · 严督", "问责已记入考成。请在宽限时限内补齐：%s。" % TASKS[current_task].target)
	_log("敕令补办，期限缩短，需尽快调度产线。")


func _ending(failed: bool = false) -> void:
	ended = true
	if failed:
		_announce("罢官去职 · 考成失期", "考成不足，未能完成大典御用敕令。织造局停办，任期结案。")
	else:
		var ending_name := "礼乐宗师 · 一代冠冕" if performance >= 80 else "循吏守正 · 考成合格"
		_announce("万历十年 · 御览结案", "%s\n最终考成 %d · 库银 %.0f 两\n本局衣冠画样已收录。" % [ending_name, performance, stock.silver])
	_log("三幕结案。")


func _toggle_pause() -> void:
	set_process(not is_processing())
	_log("时间%s。" % ("继续流转" if is_processing() else "暂停"))


func _reset_camera() -> void:
	camera.position = Vector3(95.0, 115.0, 105.0)
	camera.look_at(Vector3.ZERO, Vector3.UP)
	camera.size = 116.0


func _open_designer() -> void:
	design_open = true
	designer_panel.visible = true
	_refresh_designer()


func _open_civilian_order() -> void:
	civil_orders += 1
	if unlocked_stage < 2:
		design_shape = "百姓素衣"
		design_color = "素白"
	else:
		design_shape = "士人道袍"
		design_color = "官青"
	design_badge = "无纹"
	_open_designer()
	_log("坊市来单：请为 %s 定制合礼服饰。" % ["寻常百姓", "士人举子", "良家昏礼", "命妇嘉礼"][mini(civil_orders - 1, 3)])


func _close_designer() -> void:
	design_open = false
	designer_panel.visible = false


func _set_design_shape(value: String) -> void:
	design_shape = value
	_refresh_designer()


func _set_design_color(value: String) -> void:
	design_color = value
	_refresh_designer()


func _set_design_badge(value: String) -> void:
	design_badge = value
	_refresh_designer()


func _set_design_rank(value: int) -> void:
	design_rank = value
	_refresh_designer()


func _refresh_designer() -> void:
	if not is_instance_valid(preview):
		return
	preview.set_design(design_shape, COLORS[design_color], design_badge, design_rank)
	var legal := _design_is_legal()
	design_status.text = "礼制核验：合礼。" if legal else "礼制提示：此纹色与客群身份不合，请调整后再制。"
	design_status.modulate = Color("#426345") if legal else Color("#9b4338")
	var price := _estimate_civil_price()
	design_price.text = "民间估价：%.0f 两  ·  品质 %d" % [price, last_quality]
	design_action.text = "备制官府敕令成衣" if TASKS[current_task].kind == "garment" else "裁制民间礼俗成衣（耗布 ×1）"


func _design_is_legal() -> bool:
	if design_shape == "文武圆领官袍":
		if design_rank >= 8:
			return design_color == "官绿" and design_badge != "无纹"
		if design_rank >= 5:
			return design_color == "官青" and design_badge != "无纹"
		return design_color == "绯红" and design_badge != "无纹"
	if design_badge != "无纹" or design_color == "明黄":
		return false
	return true


func _estimate_civil_price() -> float:
	var base := 8.0
	if design_shape in ["士人道袍", "昏礼吉服"]:
		base = 14.0
	if design_color != "素白":
		base += 3.0
	if design_badge != "无纹":
		base += 1.0
	var quality_factor := clampf(float(last_quality) / 70.0, 0.8, 1.45)
	var fit := 1.2 if _design_is_legal() else 0.7
	return base * fit * quality_factor


func _craft_design() -> void:
	if not _design_is_legal():
		_log("礼法核验未通过，不能交付此设计。")
		return
	var order: Dictionary = TASKS[current_task]
	if order.kind == "garment":
		if unlocked_stage < 3 or int(stock.robe_fabric) <= 0:
			_log("官服待料：先练丝、织袍料，再到设计台落样。")
			return
		if order.badge != "无纹" and int(stock.badges) <= 0:
			_log("补子待料：请先开动裁绣坊。")
			return
		if order.stage >= 4 and int(stock.gold_thread) <= 0:
			stock.silver = float(stock.silver) - 12.0
			stock.gold_thread = int(stock.gold_thread) + 1
			_log("按万历敕令从官库采买金线，支银 12 两。")
		stock.robe_fabric = int(stock.robe_fabric) - 1
		if order.badge != "无纹":
			stock.badges = int(stock.badges) - 1
		if order.stage >= 4:
			stock.gold_thread = maxi(0, int(stock.gold_thread) - 1)
		var expected_quality := last_quality
		if order.stage >= 4:
			expected_quality = maxi(expected_quality, 82)
		prepared_garment = {"shape": design_shape, "color": design_color, "badge": design_badge, "rank": design_rank, "quality": expected_quality}
		_log("画样已裁制。请返回朱批敕令栏验看交旨。")
	else:
		if int(stock.cloth) <= 0 and int(stock.dyed_cloth) <= 0:
			_log("裁衣待料：织机坊先备布匹。")
			return
		if int(stock.dyed_cloth) > 0 and design_color != "素白":
			stock.dyed_cloth = int(stock.dyed_cloth) - 1
		else:
			stock.cloth = maxi(0, int(stock.cloth) - 1)
		var sale := _estimate_civil_price()
		stock.silver = float(stock.silver) + sale
		performance = clampi(performance + 1, 0, 100)
		_log("民间礼俗成衣交付，入账 %.0f 两。" % sale)
		_announce("坊市交货 · 合礼成交", "%s\n客群契合、正色合礼，民间成交 %.0f 两。" % [design_shape, sale])
	_refresh_ui()


func _refresh_site_panel() -> void:
	var site := _selected_site_data()
	if site.is_empty():
		site_title.text = "尚未选中作坊"
		site_details.text = "在地图上点击已建作坊，查看工序与开机状态。"
		crop_buttons.visible = false
		run_button.disabled = true
		return
	var data: Dictionary = STATIONS[site.type]
	site_title.text = data.name + (" · 运转中" if site.running else " · 停机")
	var cell: Vector2i = site.cell
	var coverage := "活水漂清覆盖" if _near_water(cell) else "未在水车覆盖范围"
	site_details.text = "%s\n%s\n匠人：%d  · 位置：(%d,%d)" % [data.desc, coverage, data.workers, cell.x, cell.y]
	crop_buttons.visible = site.type == "farm"
	run_button.disabled = site.type in ["farm", "house"]
	run_button.text = "单批投料"


func _refresh_ui() -> void:
	if not is_instance_valid(top_stats):
		return
	var assigned := _assigned_workers()
	var current_items := "棉花 %d · 苎麻 %d" % [stock.cotton, stock.ramie]
	if unlocked_stage >= 2:
		current_items += " · 染料 %d" % stock.dye
	if unlocked_stage >= 3:
		current_items += " · 蚕茧 %d · 生丝 %d · 袍料 %d · 补子 %d" % [stock.cocoons, stock.silk, stock.robe_fabric, stock.badges]
	if unlocked_stage >= 4:
		current_items += " · 金线 %d" % stock.gold_thread
	top_stats.text = "银两 %.0f  ·  %s  ·  匠人 %d/%d  ·  考成 %d" % [stock.silver, current_items, assigned, stock.artisans, performance]
	if current_act >= 1:
		era_label.text = ["", "永乐 · 第一幕", "弘治 · 第二幕", "万历 · 第三幕"][current_act]
	if current_task < TASKS.size():
		var task: Dictionary = TASKS[current_task]
		order_title.text = "朱批敕令 · %s" % ["永乐", "永乐", "永乐", "弘治", "万历"][current_task]
		order_details.text = "%s\n%s  ·  品质底线 %d" % [task.title, task.target, task.quality]
		order_clock.text = "期限 %s  ·  考成 %d" % [_format_time(task_time_left), performance]
		order_progress.value = (1.0 - task_time_left / maxf(task_duration, 1.0)) * 100.0
		if task_failed:
			order_button.text = "接受问责并补办"
		elif task_complete:
			order_button.text = "领下一道敕令" if current_task < TASKS.size() - 1 else "呈请御览结案"
		else:
			order_button.text = "验看交旨"
		order_button.disabled = ended
		for key in STATIONS:
			var buttons := get_tree().get_nodes_in_group("station_" + key)
			for button in buttons:
				button.disabled = int(STATIONS[key].stage) > unlocked_stage
	_refresh_site_panel()
	_refresh_designer()
	_refresh_log()


func _format_time(seconds: float) -> String:
	var safe := maxi(0, int(ceil(seconds)))
	return "%02d:%02d" % [safe / 60, safe % 60]


func _log(message: String) -> void:
	log_lines.push_front("%s  %s" % [_format_time(task_time_left), message])
	while log_lines.size() > 4:
		log_lines.pop_back()
	_refresh_log()


func _refresh_log() -> void:
	if is_instance_valid(log_label):
		log_label.text = "\n".join(log_lines)
