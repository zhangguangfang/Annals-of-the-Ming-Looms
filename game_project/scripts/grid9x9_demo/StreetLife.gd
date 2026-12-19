extends Node3D

const Resident := preload("res://scripts/grid9x9_demo/SongtingResident.gd")
const Cloth := preload("res://scripts/grid9x9_demo/StreetCloth.gdshader")
const Tribute := preload("res://scripts/grid9x9_demo/Tribute.gd")
const Scenery := preload("res://scripts/grid9x9_demo/CityScenery.gd")
const STAGES := ["草创时期","初具规模","商贸兴盛","皇家织造","江南织造中心"]
const ROLES := {"scholar":"scholar","farmer":"farmer","merchant":"merchant","lady":"woman","artisan":"weaver","military_kin":"porter"}
const PATRONS := {"scholar":"书生","farmer":"农户","merchant":"商贾","lady":"闺秀","artisan":"匠户","military_kin":"军户"}

var game
var stage := 0
var court_count := 0
var button: Button
var preferred: Resident
var current := {}
var fever := 0
var expires := 0
var elapsed := 0.0
var spread: Array[Resident] = []
var spread_in := 0.0
var tribute := Tribute.new()
var scenery := Scenery.new()
var following := false
var camera_angle := 0.0
var camera_anchor := Vector3.ZERO
var view_changed := false


func setup(owner_game, hud: Control) -> void:
	game = owner_game
	add_child(scenery)
	tribute.map_side = game.GRID_N
	tribute.office = game.OFFICE_CELLS[0]
	add_child(tribute)
	button = Button.new()
	# 资源底图上下有透明留白，对齐可见边框。
	button.position = Vector2(590, 13)
	button.custom_minimum_size = Vector2(158, 58)
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font",game.font_serif)
	button.add_theme_font_size_override("font_size",18)
	button.add_theme_color_override("font_color",game.COL_INK)
	button.add_theme_color_override("font_hover_color",game.COL_TEAL)
	button.add_theme_color_override("font_pressed_color",game.COL_IVORY)
	button.add_theme_stylebox_override("normal",game._style_box(game.COL_PAPER,Color("bb936a"),1,8,6,3))
	button.add_theme_stylebox_override("hover",game._style_box(game.COL_IVORY,game.COL_GOLD,1,8,6,3))
	button.add_theme_stylebox_override("pressed",game._style_box(game.COL_TEAL,game.COL_GOLD,1,8,6,3))
	button.pressed.connect(game.economy_panel.open)
	button.gui_input.connect(_on_stage_input)
	hud.add_child(button)
	update_button()


func materials_for(sel: Dictionary) -> Array:
	var cloth := ShaderMaterial.new()
	cloth.shader = Cloth
	cloth.set_shader_parameter("dye",sel.dye_color)
	cloth.set_shader_parameter("trim",sel.trim_color)
	cloth.set_shader_parameter("motif",game._get_costume_tex("patterns/%s.png" % sel.pattern))
	cloth.set_shader_parameter("pattern",0.0 if sel.pattern == "plain" else 1.0)
	cloth.set_shader_parameter("lustre",1.0 if sel.material == "silk" else 0.15)
	cloth.set_shader_parameter("gold",1.0 if sel.gold or sel.weave == "jin" else 0.0)
	var trim := StandardMaterial3D.new()
	trim.albedo_color = sel.trim_color
	return [cloth,trim]


func deliver(job: Dictionary) -> void:
	var result: Dictionary = job.result
	if result.is_fabric_order:
		return
	var sel: Dictionary = result.selection.duplicate(true)
	var mats := materials_for(sel)
	if result.is_court:
		court_count += 1
		tribute.enqueue(sel, mats)
	else:
		var groups: Array = job.order.get("audience",[])
		var audience := {}
		var lead := "scholar"
		for entry in groups:
			if not ROLES.has(entry.group):
				continue
			audience[entry.group] = int(entry.count)
			if int(entry.count) > int(audience.get(lead,0)) or not audience.has(lead):
				lead = entry.group
		if audience.is_empty():
			audience[lead] = 1
		fever = mini(3,fever+1) if current.get("dye","") == sel.dye and expires > game.season_count else 1
		expires = game.season_count + 3
		current = sel
		spread.clear()
		for group in [lead] + audience.keys():
			for person in game.residents:
				if person.role == ROLES[group] and not spread.has(person) and audience[group] > 0:
					spread.append(person)
					audience[group] -= 1
		if not spread.is_empty():
			preferred = spread.pop_front()
			preferred.wear_design(sel,mats[0],mats[1])
			preferred.show()
			spread_in = 2.4
		# 接续单只占刚刚腾出的一个名额，不向下递归。
		if not job.order.get("repeat_style",false):
			for existing in game.civilian_orders:
				if existing.get("repeat_style",false):
					lead = ""
			if not lead.is_empty():
				game.civilian_orders.append(repeat_order(lead,sel))
	refresh()


func repeat_order(group: String, sel: Dictionary) -> Dictionary:
	return {
		"kind":"civilian","repeat_style":true,"title":PATRONS[group]+"追订 · "+sel.dye_label,
		"desc":"街上见了这身%s，想照样再裁。%s，配%s缘，仍用%s。" % [sel.form_label,sel.dye_label,sel.trim_label,sel.pattern_label],
		"pref_form":sel.form,"pref_dye":sel.dye,"pref_trim":sel.trim_dye,"pref_pattern":sel.pattern,
		"pref_fabric":sel.fabric,"pref_fabric_spec":sel.fabric_spec.duplicate(true),"pref_gold":sel.gold,
		"customer_rank":"lady" if group=="lady" else "commoner","clarity":"clear",
		"duration":110.0,"remaining":110.0,"penalty_silver":10.0,
		"audience":[{"group":group,"count":3+fever}],"order_seed":game.civilian_sold_count*103
	}


func dye_market() -> Dictionary:
	if current.is_empty() or current.dye == "plain" or game.season_count >= expires:
		return {}
	return {current.dye:fever}


func _update_stage() -> void:
	var shops := 0
	for cell in game.occupied:
		var rec: Dictionary = game.occupied[cell]
		if rec.origin == cell and not rec.has("construction_remaining") and rec.id not in ["office","road","plain_canal","scenic_canal"]:
			shops += 1
	var sales: int = game.civilian_sold_count
	var level := 0
	if shops >= 2 or sales > 0:
		level = 1
	if shops >= 5 or sales >= 2:
		level = 2
	if court_count > 0:
		level = 3
	if court_count >= 2 and sales >= 4 and shops >= 5:
		level = 4
	stage = maxi(stage,level)


func refresh() -> void:
	_update_stage()
	var show_people := bool(Settings.get_value("show_street_people"))
	for person in game.residents:
		if person == game.editing_resident:
			continue
		person.visible = show_people and (not person.outfit.is_empty() or (not person.alternate and person.role in ["weaver","scholar","farmer","woman"]) or stage >= (3 if person.role == "official" else (2 if person.alternate else 1)))
	var cloth: Material = preferred.robe.material_override if preferred != null else null
	scenery.sync(game,stage,cloth,tribute.awarded)
	update_button()


func _on_stage_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		button.accept_event()
		toggle_view()


func update_button() -> void:
	button.text = STAGES[stage]
	var tip := "左键打开经营总览"
	var target := ""
	if tribute.active:
		target = tribute.caption
	elif preferred:
		target = preferred.display_name + " · " + current.dye_label
	if not target.is_empty():
		tip += "\n右键回城" if following else "\n右键近观 · " + target
	if preferred:
		tip += "\n%s穿上了你裁的%s，%s。" % [preferred.display_name,current.form_label,current.pattern_label]
		if not dye_market().is_empty():
			tip += "\n%s走俏，排产补购同色染料每份加 %d 两，余 %d 季。" % [current.dye_label,fever,expires-game.season_count]
	button.tooltip_text = tip


func tick(dt: float) -> void:
	button.visible = not game.game_over and not game._modal_blocking()
	if game.prologue and button.visible:
		var previous_stage := stage
		_update_stage()
		if previous_stage != stage:
			update_button()
	if game.prologue or game.game_over:
		if following:
			stop_view()
		return
	if not button.visible:
		return
	if dt > 0.0:
		var was_active := tribute.active
		var label := tribute.caption
		tribute.advance(dt,game.occupied)
		if was_active != tribute.active or label != tribute.caption:
			if following and not tribute.active:
				stop_view()
			refresh()
		elapsed -= dt
		if elapsed <= 0.0:
			elapsed = 0.85
			refresh()
		scenery.advance(dt,game,stage)
		if not spread.is_empty():
			spread_in -= dt
			if spread_in <= 0.0:
				var next: Resident = spread.pop_front()
				next.wear_design(current,preferred.robe.material_override,preferred.border.material_override)
				next.show()
				spread_in = 2.4
	if following:
		if view_changed and not game.camera.position.is_equal_approx(camera_anchor):
			following = false
			update_button()
		else:
			focus(dt)


func toggle_view() -> void:
	if following:
		stop_view()
	elif tribute.active or preferred:
		following = true
		view_changed = false
		focus(0.0)
		update_button()


func stop_view() -> void:
	following = false
	game._update_camera()
	update_button()


func focus(dt: float) -> void:
	var actor: Node3D = tribute.lead if tribute.active else preferred
	if not is_instance_valid(actor):
		stop_view()
		return
	var angle := actor.rotation.y + 0.32
	if tribute.active:
		angle = 0.45 if tribute.at_office else actor.rotation.y + 0.86
	camera_angle = lerp_angle(camera_angle,angle, minf(1.0,dt*3.8)) if view_changed else angle
	var center := actor.global_position + Vector3.UP*0.52
	var offset := Vector3(0,1.0,2.65)
	if tribute.active:
		center = tribute.focus_point()
		offset = Vector3(0,2.55,6.3)
	var camera: Camera3D = game.camera
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 36.0
	camera_anchor = center + offset.rotated(Vector3.UP,camera_angle)
	camera.position = camera_anchor
	camera.look_at(center)
	view_changed = true
