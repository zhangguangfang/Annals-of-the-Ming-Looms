extends PanelContainer

# 与建造目录共用左侧空间。查看时不启用落地、拆除或扣银。
const INK := Color("30251e")
const SEAL := Color("882e23")
const JADE := Color("174e43")
const TIPS := {
	"office": "朝廷把敕令送到这里。对照官样定下用料、织法与纹饰，再安排各坊赶制。交旨有期限，开工前先查库存与匠额。",
	"grain_field": "稻谷晒干后入仓，每轮收原粮 2 份。原粮不能直接充作口粮，须配一座水力磨坊。沿河开田，收成更快。",
	"wheat_field": "麦粒脱壳后入仓，每轮收原粮 2 份，与田地共用粮仓。若仓里有麦而匠户缺粮，先查磨坊是否有人当值。",
	"mill": "须紧邻竣工河道。每轮将 2 份原粮磨成 3 份粮食。通水后，以磨坊为中心的 5×5 内田地和麦田增产 30%，多座不叠加。",
	"residence": "安置匠户的院落。竣工后可多容纳 2 名匠人。留足余粮，才会有新匠人入籍。普通民房不增加匠额。",
	"warehouse": "坊中存放原料、布匹与成衣的小仓，与各处官仓共用一本总账。接单前可在此核对存货，也可按 I 查账。",
	"official_granary": "收贮粮食与织造物资的官仓。与小仓共用库存，无须转运。查账时可细看布匹的材质、纹样和品质。",
	"cotton_field": "在普通田地上改种。每轮收 1 份棉花，供织作坊织素布。",
	"ramie_field": "剥取麻茎外皮，得纺线用的苎麻。每轮收 1 份，送入织作坊可织素布。棉料用尽后，仍可凭自种的麻维持生产。",
	"silkworm_house": "采桑叶饲蚕，每轮收蚕茧 1 份。茧须先送缫丝坊抽成生丝，才能织官袍、绣补子。",
	"mulberry_field": "采桑叶饲蚕，每轮收蚕茧 1 份。茧须先送缫丝坊抽成生丝，才能织官袍、绣补子。",
	"loom": "经纬交织，日常用 1 份棉或苎麻织 1 匹素布。三阶起，备齐生丝与染料各 1 份时优先织官袍料。四阶可升级为提花坊。",
	"embroidery_tailor": "依官样裁制绣饰。三阶起，每轮用生丝、染料各 1 份绣补子。四阶若有金线且织金补库存不足 2 件，再用 1 份金线绣织金补。",
	"dye_workshop": "汲水起缸，用 1 匹素布和 1 份草木染料染成 1 匹色布。无布可染或缺料时，染料不足 3 份会自行采萃。水口须接河道。",
	"silk_wash": "煮茧抽丝，每轮将蚕室送来的 1 份蚕茧制成 1 份生丝，供织作坊和裁缝成衣坊使用。临水煮练可提升品质。",
	"jacquard_loom": "挽花工与织手合力提经。每轮用生丝 2 份、染料 1 份织袍料。另有金线时再用 1 份，改织金锦。由织作坊升级而来。",
	"market_stalls": "商贾在此送来民间订单。每座市集增开 2 个民单名额。按客人所求定样排产，交货换取库银。",
	"silk_market": "商贾在此送来民间订单。每座市集增开 2 个民单名额。按客人所求定样排产，交货换取库银。",
	"wall": "相邻城墙和城门会自动拼接。可在直墙上直接加建城门。",
	"gate": "城门随墙线转向，门洞两侧可接石板道路，供行人出入。",
	"road": "石板路与邻近路段自动相接。接到桥头，行人便可沿路穿过河道。作坊之间的调料不耗路费。",
	"plain_canal": "与两类河道相通。隔岸可架桥，直岸可设码头。田地、磨坊紧贴河道便有活水之利，染坊还须将水口朝向河道。",
	"scenic_canal": "带有岸景的水道，可与素河道连通。引水至田畔可催熟庄稼，接入磨坊可加快磨粮，直河段上可架桥。",
	"bridge": "架在直河道上的通道，桥头自动接路。拆桥后仍保留下方河道。",
	"river_dock": "沿岸停船的埠头，占连续两格河面与同侧两格岸地。拆去码头可恢复原有水道。",
}
const DECOR := {
	"embroidery_workshop": "陈列绷架与花样的绣房。要绣官补或缝制成衣，请建裁缝成衣坊。",
	"forest": "松、樟、银杏与枫树搭配成林。只作景观，不占用匠人。",
	"rocks": "峰石、苔石与岸石错落成堆。只作景观，不占用匠人。",
	"blacksmith": "炉火与砧台点缀街市，适宜与手工作坊相邻。",
	"porcelain_workshop": "烧造瓷器的窑坊，可与摊位相邻布置一条市街。",
	"academy": "坊中读书讲学的院落，适合安置在河岸或静巷。",
	"gold_silver": "陈列金银细工的作坊，不生产织造所用的金线。",
}

var game
var cell: Vector2i
var bid: String
var title: Label
var image: TextureRect
var details: Label
var cost: Label
var status: Label
var action: Button
var scroll: ScrollContainer

func setup(owner_game, parent: Control) -> void:
	game = owner_game
	name = "BuildingInspector"
	hide()
	parent.add_child(self)
	set_anchors_preset(Control.PRESET_LEFT_WIDE)
	offset_left = 12
	offset_right = 412
	offset_top = 82
	offset_bottom = -14
	add_theme_stylebox_override("panel", game._build_paper_style(22))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	title = _label(head, "", 27, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cross: TextureButton = game._art_button(game._build_art("close", Rect2(246, 246, 1556, 1556)), Vector2(36, 36))
	cross.tooltip_text = "关闭详情（Esc）"
	cross.pressed.connect(close)
	head.add_child(cross)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	image = TextureRect.new()
	image.custom_minimum_size.y = 142
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	body.add_child(image)
	_label(body, "用途", 21, SEAL)
	details = _label(body, "", 19, INK)
	_label(body, "营建与用工", 21, SEAL)
	cost = _label(body, "", 19, INK)
	_label(body, "现况", 21, SEAL)
	status = _label(body, "", 19, JADE)
	var actions := HBoxContainer.new()
	column.add_child(actions)
	action = _button(actions, "", _activate)
	_button(actions, "建造目录", game._set_build_open.bind(true))


func _label(parent: Control, caption: String, px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_override("font", game.font_serif)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", 4)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label


func _button(parent: Control, caption: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", game.font_serif)
	btn.add_theme_font_size_override("font_size", 19)
	for state in ["normal", "hover", "pressed"]:
		btn.add_theme_stylebox_override(state, game._style_box(Color("286758") if state == "hover" else JADE, JADE, 1, 5, 6, 10))
		btn.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", Color("fff9e7"))
	btn.pressed.connect(callback)
	parent.add_child(btn)
	return btn


# 斜视时屋顶会投到后排地块。仅在查看模式下拾取最近的模型，
# 建造、拆除仍按地面格判定，以免误拆前排建筑。
func pick(screen_pos: Vector2, ground: Vector2i) -> Vector2i:
	var origin: Vector3 = game.camera.project_ray_origin(screen_pos)
	var dir: Vector3 = game.camera.project_ray_normal(screen_pos)
	var nearest := INF
	var result := ground
	for tile: Vector2i in game.occupied:
		var rec: Dictionary = game.occupied[tile]
		var model: Node3D
		if rec.has("dock"):
			if tile != rec.dock.origin:
				continue
			model = rec.dock.node
		elif tile == rec.origin and not game.NETWORKS.MODELS.has(rec.id):
			model = rec.node
		if not is_instance_valid(model) or not model.is_visible_in_tree():
			continue
		var label: Label3D = rec.get("label_node")
		if is_instance_valid(label) and label.is_visible_in_tree():
			var center: Vector2 = game.camera.unproject_position(label.global_position)
			var bounds := label.get_aabb().size
			var right: Vector2 = game.camera.unproject_position(label.global_position + game.camera.global_basis.x)
			var size := Vector2(bounds.x, bounds.y) * right.distance_to(center)
			if Rect2(center - size * 0.5, size).grow(3.0).has_point(screen_pos):
				return tile
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			if not mesh.is_visible_in_tree():
				continue
			var box: AABB = mesh.global_transform * mesh.get_aabb()
			var hit: Variant = box.intersects_ray(origin, dir)
			if hit == null:
				continue
			var distance := origin.distance_squared_to(hit)
			if distance < nearest:
				nearest = distance
				result = tile
	return result


func inspect(target: Vector2i) -> void:
	game._set_build_open(false)
	game._show_left_launchers(false)
	cell = target
	var rec: Dictionary = game.occupied[cell]
	bid = "river_dock" if rec.has("dock") else ("bridge" if rec.get("bridge", false) else rec.id)
	var spec: Dictionary = game.building_specs_by_id.get(bid, {})
	title.text = spec.get("label", rec.label)
	image.texture = game._building_thumbnail(bid)
	if bid == "office":
		cost.text = "开局已有 · 占地 2×2 格\n不占匠额，不可拆除。"
	else:
		var width := int(spec.get("width", 1))
		var price := "%d 两库银" % int(spec.cost) if spec.cost else "免银"
		if game.free_build and spec.cost:
			price += "（自由建造免银）"
		cost.text = "%s　%s\n占地 %d×%d 格 · %s" % [
			"升级" if bid == "jacquard_loom" else ("田地改种" if bid in game.FIELD_CROPS else "建造"), price, width, width,
			"需 %d 名匠人" % int(spec.workers) if spec.workers else "不占匠额"]
	if bid in game.Landmarks.IDS:
		details.text = spec.desc
	elif TIPS.has(bid):
		details.text = TIPS[bid]
	else:
		var intro: String = DECOR.get(bid, spec.desc)
		if spec.cat == "housing":
			intro = "寻常人家的居所，用来布置街巷。若要增添匠额，请建匠坊四合院。"
		details.text = intro + "仅作景观，不产出物资。"
	action.text = {"office": "查看敕令", "market_stalls": "查看民单", "silk_market": "查看民单", "warehouse": "查看库房总账", "official_granary": "查看库房总账"}.get(bid, "")
	scroll.scroll_vertical = 0
	show()
	refresh()


func refresh() -> void:
	if not visible:
		return
	if not game.occupied.has(cell):
		close()
		return
	var rec: Dictionary = game.occupied[cell]
	rec = rec.get("dock", rec)
	action.visible = not action.text.is_empty() and not rec.has("construction_remaining")
	if rec.has("construction_remaining"):
		status.text = "施工中 · %s　%d%%\n工期一年 · 余 %d 秒（常速）" % [rec.construction_stage, floori(100.0 * (1.0 - rec.construction_remaining / game._year_seconds())), ceili(rec.construction_remaining)]
		return
	var spec: Dictionary = game.building_specs_by_id.get(bid, {})
	var lines := PackedStringArray()
	if spec.get("workers", 0) > 0:
		lines.append("匠人已到岗" if rec.active else "缺匠停工 · 可在「匠人」页优先调度")
		lines.append("日常生产基础工时　%s 秒／轮" % str(spec.cycle))
	else:
		lines.append("已落成")
	if bid in game.Landmarks.IDS:
		lines.append("名胜生效中 · 拆除后失效")
	if bid == "mill" and game.active_landmarks.has("city_god"):
		lines.append("城隍庙赐福 · 每轮实产 4 份口粮")
	if bid in game.IRRIGATED_BUILDINGS:
		if game._has_water_bonus(cell):
			lines.append("活水接通 · " + {"mill": "磨粮提速 30%", "silk_wash": "生丝品质提升", "dye_workshop": "染布提速 25%，提升品质"}.get(bid, "生长提速 25%"))
		else:
			lines.append("未接活水 · 邻接河道可获加成")
	if bid in ["grain_field", "wheat_field"] and game._has_mill_bonus(cell):
		lines.append("水力磨坊 · 原粮增产 30%")
	status.text = "\n".join(lines)


func _activate() -> void:
	if not action.is_visible_in_tree():
		return
	close()
	match bid:
		"office": game._open_court_desk()
		"warehouse", "official_granary": game._open_warehouse_modal("all")
		"market_stalls", "silk_market": game._open_market_orders()


func close() -> void:
	if visible:
		hide()
		game._show_left_launchers(true)
