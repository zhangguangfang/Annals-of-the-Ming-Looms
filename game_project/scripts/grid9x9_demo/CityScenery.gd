extends Node3D

const Resident := preload("res://scripts/grid9x9_demo/SongtingResident.gd")
const Networks := preload("res://scripts/grid9x9_demo/SongtingNetworks.gd")
const RED := Color("a0251b")
const GOLD := Color("ecb653")
const WOOD := Color("673b29")
var fixtures := {}
var boats := {}
var clock := 0.0
var sun: DirectionalLight3D
var environment: Environment
var last_light := -1.0
var night := 0.0
var is_night := false


static func paint(color: Color, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	return mat


static func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = paint(color)
	parent.add_child(node)
	return node


static func lantern(parent: Node3D,pos: Vector3) -> void:
	var globe := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.height = 0.65
	mesh.radius = 0.27
	mesh.radial_segments = 10
	mesh.rings = 6
	globe.mesh = mesh
	globe.position = pos
	globe.material_override = paint(Color("f24015"),1.4)
	parent.add_child(globe)
	for side in [-1,1]:
		box(parent,pos+Vector3.UP*0.31*side,Vector3(0.25,0.07,0.25),GOLD)
	box(parent,pos-Vector3.UP*0.47,Vector3(0.05,0.29,0.05),GOLD)


static func market(root: Node3D, cloth: Material, level: int) -> void:
	root.position = Vector3(0,0,3.08)
	for side in [-1,1]:
		box(root,Vector3(2.42*side,1.32,0),Vector3(0.11,2.64,0.11),WOOD)
		if level >= 2:
			lantern(root,Vector3(2.1*side,2.13,0.18))
	box(root,Vector3(0,2.56,0),Vector3(5.27,0.13,0.13),WOOD)
	for i in range(-1,2):
		var panel := box(root,Vector3(i*1.04,1.60,0.1),Vector3(0.98,1.94,0.052),Color("b66b32"))
		if cloth:
			panel.material_override = cloth
		panel.rotation.x = -0.07
		box(root,Vector3(i*1.04,0.68,0.20),Vector3(0.99,0.045,0.05),GOLD)
	if level >= 4:
		var light := OmniLight3D.new()
		light.name = "NightLamp"
		light.position = Vector3(0,2.9,1.15)
		light.light_color = Color("ffb459")
		light.omni_range = 6.0
		light.light_energy = 0.25
		root.add_child(light)


static func arch(root: Node3D, game) -> void:
	root.position = Vector3(0,0,6.87)
	for side in [-1,1]:
		box(root,Vector3(2.26*side,1.75,0),Vector3(0.24,3.5,0.24),RED)
		box(root,Vector3(2.26*side,0.25,0),Vector3(0.54,0.5,0.54),Color("857e69"))
		lantern(root,Vector3(1.98*side,2.58,0.28))
	box(root,Vector3(0,3.12,0),Vector3(5.45,0.28,0.38),RED)
	box(root,Vector3(0,3.48,0),Vector3(5.94,0.17,0.88),Color("224540"))
	box(root,Vector3(0,3.08,0.27),Vector3(2.72,0.85,0.15),GOLD)
	box(root,Vector3(0,3.08,0.36),Vector3(2.6,0.73,0.08),Color("12332c"))
	var text := Label3D.new()
	text.font = game.LABEL_3D_FONT
	text.text = "御 赐 织 造"
	text.font_size = 62
	text.pixel_size = 0.007
	text.modulate = GOLD
	text.position = Vector3(0,3.1,0.42)
	root.add_child(text)


func boat(cell: Vector2i,axis: Vector3) -> void:
	var hull := Node3D.new()
	add_child(hull)
	hull.rotation.y = atan2(axis.x,axis.z)
	box(hull,Vector3.ZERO,Vector3(0.96,0.28,2.4),WOOD)
	for side in [-1,1]:
		box(hull,Vector3(0,0.12,1.31*side),Vector3(0.79,0.25,0.62),WOOD).rotation.x = -side*0.32
		box(hull,Vector3(0.4*side,0.42,0),Vector3(0.09,0.74,1.28),Color("8a5735"))
	box(hull,Vector3(0,0.8,0),Vector3(1.1,0.12,1.55),Color("315d59"))
	box(hull,Vector3(0,0.33,0.96),Vector3(0.6,0.4,0.5),Color("bd8038"))
	boats[cell] = {"hull":hull,"axis":axis}


func sync(game, level: int, cloth: Material, awarded: bool) -> void:
	var active := {}
	var water := {}
	var limit := [0,1,2,3,6][level] as int
	for cell in game.occupied:
		var rec: Dictionary = game.occupied[cell]
		if rec.has("construction_remaining"):
			continue
		if Networks.is_canal(rec.id) and not rec.has("dock") and not rec.get("bridge",false) and water.size() < limit:
			var layout := Networks.layout_at(game.occupied,cell,rec.id)
			if layout.x == Networks.STRAIGHT:
				var axis := Vector3.BACK if layout.y%2==0 else Vector3.RIGHT
				water[cell] = true
				if boats.has(cell) and boats[cell].axis != axis:
					boats[cell].hull.queue_free()
					boats.erase(cell)
				if not boats.has(cell):
					boat(cell,axis)
		if rec.origin != cell or not is_instance_valid(rec.get("node")):
			continue
		var office: bool = rec.id == "office"
		if not ((office and awarded) or (rec.id in ["market_stalls", "silk_market"] and (level >= 2 or cloth))):
			continue
		active[cell] = true
		var key := [rec.node,level,cloth]
		if fixtures.has(cell) and fixtures[cell].key == key:
			continue
		remove_fixture(cell)
		var root := Node3D.new()
		rec.node.add_child(root)
		if office:
			arch(root,game)
		else:
			market(root,cloth,level)
			var lamp := root.get_node_or_null("NightLamp") as OmniLight3D
			if lamp != null:
				lamp.light_energy = lerpf(0.25, 2.4, night)
		fixtures[cell] = {"key":key,"root":root}
	for cell in fixtures.keys():
		if not active.has(cell):
			remove_fixture(cell)
	for cell in boats.keys():
		if not water.has(cell):
			boats[cell].hull.queue_free()
			boats.erase(cell)


func remove_fixture(cell: Vector2i) -> void:
	if fixtures.has(cell) and is_instance_valid(fixtures[cell].root):
		fixtures[cell].root.queue_free()
	fixtures.erase(cell)


func set_night(enabled: bool, game = null, immediate := false) -> void:
	is_night = enabled
	if immediate:
		night = 1.0 if enabled else 0.0
		last_light = -1.0
	if game != null:
		apply_lighting(0.0, game)


func apply_lighting(real_dt: float, game) -> void:
	var target := 1.0 if is_night else 0.0
	if real_dt > 0.0:
		night = move_toward(night, target, real_dt * 1.6)
	if not sun:
		sun = game.sun_light if game.sun_light != null else game.find_children("*","DirectionalLight3D",false,false).front()
		environment = game.world_env.environment if game.world_env != null else game.camera.get_world_3d().environment
	if sun == null or environment == null:
		return
	if absf(night - last_light) > 0.002:
		last_light = night
		sun.light_energy = lerpf(0.82, 0.23, night)
		sun.light_color = Color("fff4df").lerp(Color("9faad7"), night)
		environment.ambient_light_color = Color("edece4").lerp(Color("8994ac"), night)
		environment.background_color = Color("435354").lerp(Color("172338"), night)
		for f in fixtures.values():
			var root_node: Node3D = f.get("root")
			if is_instance_valid(root_node):
				var lamp := root_node.get_node_or_null("NightLamp") as OmniLight3D
				if lamp != null:
					lamp.light_energy = lerpf(0.25, 2.4, night)


func advance(dt: float, game, _level: int) -> void:
	clock += dt
	for cell in boats:
		var b: Dictionary = boats[cell]
		var phase := clock*0.53 + float(cell.x+cell.y)
		b.hull.position = game._cell_to_world(cell) + b.axis*(1.74*sin(phase)) + Vector3.UP*(0.19+0.04*sin(phase*5.0))
	apply_lighting(0.0, game)
