extends Node3D

# Each resident patrols a stretch of the two-column road, including its bridge.
const INK := "272333"
const GOLD := "ffbf50"
const SKIN := "ffc18a"
const PAPER := "fff0cd"
const COATS := {
	"official": ["c62232", "992137"], "farmer": ["346ba1", "826136"],
	"merchant": ["893669", "a45023"], "weaver": ["108578", "3579a4"],
	"scholar": ["35578c", "467468"], "woman": ["da693e", "7c5079"],
	"courtesan": ["c32b67", "683887"], "porter": ["825037", "436059"],
}
const JOBS := {
	"official": ["office", "loom", "embroidery_tailor", "silk_market"],
	"farmer": ["residence", "farm", "waterwheel", "silk_wash", "loom"],
	"dyer": ["farm", "dye_workshop", "waterwheel", "loom"],
	"merchant": ["silk_market", "residence", "embroidery_tailor"],
	"weaver": ["loom", "jacquard_loom", "embroidery_tailor", "silk_market"],
	"embroiderer": ["embroidery_tailor", "silk_market", "residence"],
	"scholar": ["silk_market", "residence"],
	"woman": ["silk_market", "residence"],
	"courtesan": ["residence", "silk_market"],
	"porter": ["waterwheel", "farm", "silk_wash", "dye_workshop", "loom", "jacquard_loom", "embroidery_tailor", "silk_market"],
}
const CARGO_COLORS := {
	"新收棉麻": "efe7cf",
	"织成布匹": "4c98b5",
	"绣制官补": "d96858",
	"精染彩布": "2e947f",
	"采购绸缎": "c97a96",
	"新购衣冠": "5c82b8",
	"作坊物料": "b8864b",
	"官署文书": "d8b263",
}
signal task_completed(resident: Node3D, building_type: String, task_label: String)
enum Route { ROAD, APPROACH, RETURN, DEPART }
const CLEARANCE := 3.2 # Two swept silhouettes, including hat wings and tools.
const MAX_NAME_LENGTH := 12
var route := Route.ROAD
var alternate: bool
var resident_id: String
var default_name: String
var display_name: String
var profile: String
var role: String
var _age: int
var _job: String
var _identity_locked := false
var age: int:
	get:
		return _age
	set(value):
		if not _identity_locked:
			_age = value
var job: String:
	get:
		return _job
	set(value):
		if not _identity_locked:
			_job = value
var lane: float
var row: int
var first: int
var last: int
var direction: int
var speed: float
var rest := 0.0
var working := false
var phase := 0.0
var destination: Vector3
var routine_stage := 0
var carrying := ""
var activity_text := ""
var active_building_type := ""
var completed_tasks := 0
var master_badge_text := ""
var body := Node3D.new()
var hands := Node3D.new()
var feet: Array[Node3D] = []
var materials := {}
var parts: Array[MeshInstance3D] = []
var cargo_prop: MeshInstance3D
var cargo_material: StandardMaterial3D
var master_ring: MeshInstance3D
var master_ring_material: StandardMaterial3D


func _init(kind: String, full_name: String, initial_age: int, initial_job: String, track: float, start: int, step: int, second := false) -> void:
	role = kind
	alternate = second
	resident_id = "%s_%d" % [kind, int(second)]
	default_name = full_name
	display_name = full_name
	name = full_name
	_age = initial_age
	_job = initial_job
	_identity_locked = true
	_refresh_profile()
	lane = track
	row = start
	var span := 4 if start < 12 else 6
	first = start - start % span
	last = first + span - 1
	direction = step
	speed = 1.25 + _age % 7 * 0.09
	_model()
	_build_runtime_props()
	_refresh_travel_activity()


func routine_kind() -> String:
	if role == "farmer" and (alternate and _job.contains("染")):
		return "dyer"
	if role == "weaver" and alternate:
		return "embroiderer"
	return role


func set_master_highlight(is_master: bool, is_chief: bool = false, badge_text: String = "") -> void:
	master_badge_text = badge_text
	if master_ring:
		master_ring.visible = is_master
	if master_ring_material:
		master_ring_material.albedo_color = Color(1.0, 0.84, 0.36, 0.72) if is_chief else Color(0.92, 0.78, 0.44, 0.44)
	_refresh_profile()


func hover_summary() -> String:
	var lines: Array[String] = [profile]
	if not master_badge_text.is_empty():
		lines.append(master_badge_text)
	if not activity_text.is_empty():
		var line := "动态：%s" % activity_text
		if not carrying.is_empty():
			line += "（携%s）" % carrying
		lines.append(line)
	if completed_tasks > 0:
		lines.append("已成差事：%d 趟" % completed_tasks)
	return "\n".join(lines)


func _build_runtime_props() -> void:
	cargo_prop = MeshInstance3D.new()
	var cargo_mesh := BoxMesh.new()
	cargo_mesh.size = Vector3(0.46, 0.30, 0.36)
	cargo_prop.mesh = cargo_mesh
	cargo_prop.position = Vector3(0.0, -0.34, 0.76)
	cargo_material = StandardMaterial3D.new()
	cargo_material.albedo_color = Color("b8864b")
	cargo_material.roughness = 0.85
	cargo_prop.material_override = cargo_material
	cargo_prop.visible = false
	hands.add_child(cargo_prop)

	master_ring = MeshInstance3D.new()
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 0.68
	ring_mesh.bottom_radius = 0.72
	ring_mesh.height = 0.03
	ring_mesh.radial_segments = 24
	master_ring.mesh = ring_mesh
	master_ring.position = Vector3(0.0, 0.03, 0.0)
	master_ring_material = StandardMaterial3D.new()
	master_ring_material.albedo_color = Color(0.92, 0.78, 0.44, 0.44)
	master_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	master_ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	master_ring.material_override = master_ring_material
	master_ring.visible = false
	add_child(master_ring)


func _set_cargo(item_name: String) -> void:
	carrying = item_name
	if cargo_prop:
		cargo_prop.visible = not carrying.is_empty()
		if cargo_prop.visible and cargo_material:
			cargo_material.albedo_color = Color(String(CARGO_COLORS.get(carrying, "b8864b")))


func job_title_label() -> String:
	return "官职" if role == "official" else "职业"


func sanitize_name(raw_name: String) -> String:
	var cleaned := raw_name.replace("\r", " ").replace("\n", " ").replace("\t", " ").strip_edges()
	if cleaned.length() > MAX_NAME_LENGTH:
		cleaned = cleaned.substr(0, MAX_NAME_LENGTH).strip_edges()
	return cleaned


func rename(new_name: String) -> bool:
	var cleaned := sanitize_name(new_name)
	if cleaned.is_empty():
		return false
	display_name = cleaned
	_refresh_profile()
	return true


func reset_name() -> void:
	display_name = default_name
	_refresh_profile()


func has_custom_name() -> bool:
	return display_name != default_name


func _refresh_profile() -> void:
	profile = "%s　%d 岁\n%s  %s" % [display_name, _age, job_title_label(), _job]


func _part(parent: Node3D, mesh: PrimitiveMesh, color: String, pos: Vector3, tilt := 0.0) -> MeshInstance3D:
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 0.9
		materials[color] = mat
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = materials[color]
	part.position = pos
	part.rotation.z = tilt
	parent.add_child(part)
	parts.append(part)
	return part


func _ball(parent: Node3D, color: String, pos: Vector3, size: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 7
	_part(parent, mesh, color, pos).scale = size


func _box(parent: Node3D, color: String, pos: Vector3, size: Vector3, tilt := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_part(parent, mesh, color, pos, tilt)


func _round(parent: Node3D, color: String, y: float, height: float, bottom: float, top: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 16
	mesh.height = height
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	_part(parent, mesh, color, Vector3.UP * y)


func _model() -> void:
	var coat: String = COATS[role][int(alternate)]
	var trim := PAPER if role in ["farmer", "weaver", "scholar", "porter"] else GOLD
	var hem := 0.69 if role in ["farmer", "porter"] else 0.39
	add_child(body)
	body.add_child(hands)
	hands.position.y = 1.54
	for side in [-1, 1]:
		var leg := Node3D.new()
		add_child(leg)
		feet.append(leg)
		leg.position = Vector3(side * 0.22, 0.79, 0)
		_box(leg, "524756", Vector3(0,-0.34,0), Vector3(0.29,0.68,0.31))
		_ball(leg, INK, Vector3(0,-0.62,0.09), Vector3(0.37,0.32,0.58))
		_ball(hands, coat, Vector3(side*0.53,-0.25,0.12), Vector3(0.45,0.79,0.54))
		_ball(hands, trim, Vector3(side*0.53,-0.48,0.24), Vector3(0.42,0.22,0.47))
		_ball(hands, SKIN, Vector3(side*0.52,-0.53,0.42), Vector3.ONE*0.29)
	_round(body, coat, (1.72+hem)/2, 1.72-hem, 0.58, 0.41)
	_round(body, trim, hem, 0.075, 0.59, 0.58)
	_round(body, INK, 1.02, 0.16, 0.54, 0.53)
	_box(body, GOLD, Vector3(0,1.02,0.54), Vector3(0.23,0.14,0.05))
	for side in [-1,1]:
		_box(body, PAPER, Vector3(side*0.15,1.53,0.41), Vector3(0.1,0.47,0.07), side*-0.74)
	_ball(body, SKIN, Vector3(0,2.14,0), Vector3(1.34,1.19,1.24))
	_ball(body, INK, Vector3(0,2.34,-0.12), Vector3(1.4,1.12,1.21))
	for side in [-1,1]:
		_ball(body, SKIN, Vector3(side*0.65,2.08,0), Vector3(0.23,0.32,0.19))
		_ball(body, INK, Vector3(side*0.24,2.15,0.58), Vector3(0.105,0.19,0.075))
		_ball(body, "ee896b", Vector3(side*0.39,2.01,0.48), Vector3(0.18,0.085,0.08))
	_box(body, "6b382f", Vector3(0,1.94,0.58), Vector3(0.14,0.045,0.04))
	match role:
		"official":
			_round(body, INK, 2.71, 0.57, 0.72, 0.59)
			_round(body, "39364a", 3.03, 0.21, 0.51, 0.45)
			for side in [-1,1]:
				_box(body, INK, Vector3(side*0.98,2.57,0), Vector3(0.78,0.14,0.29), side*0.14)
			_box(body, GOLD, Vector3(0,1.31,0.5), Vector3(0.48,0.4,0.05))
			_box(body, "203856", Vector3(0,1.31,0.54), Vector3(0.39,0.32,0.05))
			_box(body, PAPER, Vector3(0,1.31,0.58), Vector3(0.19,0.19,0.03), PI/4)
			if alternate:
				_ball(body, "675856", Vector3(0,1.7,0.53), Vector3(0.44,0.58,0.23))
				for side in [-1,1]:
					_box(body, "675856", Vector3(side*0.16,1.94,0.59), Vector3(0.33,0.08,0.06), -side*0.26)
			else:
				_ball(body, INK, Vector3(0,1.77,0.47), Vector3(0.28,0.43,0.23))
		"farmer":
			if alternate:
				_head_wrap("c8a673")
				_bundle("aec953")
				return
			_round(body, "824420", 2.59, 0.08, 0.95, 0.96)
			_round(body, "cb8b36", 2.88, 0.51, 0.97, 0.09)
			_box(hands, "8c512f", Vector3(0.65,-0.37,0.55), Vector3(0.09,1.83,0.09), -0.3)
			_box(hands, "485163", Vector3(1.05,0.47,0.55), Vector3(0.51,0.28,0.14), -0.3)
		"merchant":
			_round(body, "542744", 2.49, 0.2, 0.71, 0.69)
			_ball(body, GOLD, Vector3(0,2.5,0.69), Vector3.ONE*0.21)
			_ball(body, GOLD, Vector3(0,2.91,-0.1), Vector3.ONE*0.2)
			if alternate:
				_box(hands, "512722", Vector3(0,-0.44,0.68), Vector3(1.04,0.59,0.1))
				for i in range(-2,3):
					_box(hands, GOLD, Vector3(i*0.17,-0.44,0.74), Vector3(0.03,0.49,0.04))
					for j in [0,1,2]:
						_ball(hands, "ee9d4c", Vector3(i*0.17,-0.62+j*0.13+0.08*(i%2),0.77), Vector3(0.14,0.11,0.1))
				return
			_box(hands, "47241e", Vector3(0,-0.43,0.61), Vector3(0.9,0.55,0.13))
			_box(hands, PAPER, Vector3(-0.22,-0.43,0.69), Vector3(0.18,0.41,0.025))
			_box(hands, GOLD, Vector3(0.33,-0.43,0.69), Vector3(0.05,0.55,0.025))
		"weaver":
			if alternate:
				_hair_buns()
				_ball(hands, "a04f22", Vector3(0,-0.39,0.72), Vector3(0.93,0.93,0.1))
				_ball(hands, PAPER, Vector3(0,-0.39,0.74), Vector3(0.8,0.8,0.12))
				_flower(hands, Vector3(0,-0.39,0.82), "ce4558")
				return
			_ball(body, INK, Vector3(0,2.98,-0.14), Vector3(0.64,0.57,0.65))
			_box(body, GOLD, Vector3(0,2.86,0), Vector3(1.15,0.07,0.08), 0.23)
			_ball(body, "eb4941", Vector3(0.5,2.96,0), Vector3.ONE*0.27)
			_box(hands, "ff8467", Vector3(0,-0.51,0.63), Vector3(0.88,0.22,0.38))
			_box(hands, PAPER, Vector3(0,-0.29,0.63), Vector3(0.8,0.2,0.37))
			_box(hands, GOLD, Vector3(0,-0.4,0.64), Vector3(0.13,0.46,0.39))
		"scholar":
			if alternate:
				_head_wrap("284147")
				_box(body, "814029", Vector3(0,1.46,-0.78), Vector3(1.15,1.48,0.55))
				for i in [-1,0,1]:
					_ball(body, PAPER, Vector3(i*0.33,2.24,-0.84), Vector3(0.28,0.74,0.28))
			else:
				_round(body, INK, 2.53, 0.21, 0.72, 0.68)
				_box(body, "23304c", Vector3(0,2.85,0), Vector3(1.12,0.64,0.96))
				_box(body, "507b9f", Vector3(0,3.15,0), Vector3(1.18,0.09,1.01))
			for side in [-1,1]:
				_box(hands, "1e3556", Vector3(side*0.27,-0.4,0.65), Vector3(0.56,0.62,0.13), side*0.14)
				_box(hands, PAPER, Vector3(side*0.27,-0.4,0.73), Vector3(0.49,0.54,0.04), side*0.14)
		"woman":
			if alternate:
				_head_wrap("823e55")
			else:
				_hair_buns()
				_flower(body, Vector3(-0.52,2.76,0.32), "fff1cf")
			_box(hands, "a26532", Vector3(0,-0.59,0.66), Vector3(1.06,0.42,0.54))
			_box(hands, "edb860", Vector3(0,-0.41,0.66), Vector3(1.15,0.09,0.62))
			for i in [-1,0,1]:
				var pos := Vector3(i*0.32,-0.31+absf(i)*0.05,0.76)
				if alternate:
					_ball(hands, "ef6827", pos, Vector3.ONE*0.32)
				else:
					_flower(hands, pos, "ff7188" if i else PAPER)
		"courtesan":
			_round(body, "842d5a" if not alternate else "324a75", 0.65, 0.5, 0.65, 0.57)
			_ball(body, INK, Vector3(0,2.99,-0.12), Vector3(0.87,0.87,0.72))
			_box(body, GOLD, Vector3(0,2.97,0), Vector3(1.52,0.06,0.07), -0.19)
			_flower(body, Vector3(0.51,2.83,0.3), "fa607e" if alternate else PAPER)
			for i in [0,1,2]:
				_ball(body, GOLD, Vector3(0.75,2.72-i*0.13,0.12), Vector3.ONE*0.11)
			if alternate:
				# Pear-shaped lute with a short fretted neck.
				_box(hands, "693624", Vector3(0.43,0.07,0.78), Vector3(0.19,1.32,0.16), -0.52)
				_ball(hands, "bd682d", Vector3(0.05,-0.55,0.76), Vector3(0.92,1.05,0.39))
				_ball(hands, "ffcf81", Vector3(0.05,-0.55,0.85), Vector3(0.8,0.95,0.26))
				for i in [-1,0,1]:
					_box(hands, INK, Vector3(0.2+i*0.058,-0.31,0.99), Vector3(0.019,0.97,0.02), -0.52)
			else:
				_box(hands, GOLD, Vector3(0.48,-0.41,0.66), Vector3(0.06,0.75,0.07), -0.3)
				_ball(hands, GOLD, Vector3(0.62,-0.02,0.68), Vector3(0.85,0.85,0.09))
				_ball(hands, PAPER, Vector3(0.62,-0.02,0.7), Vector3(0.77,0.77,0.09))
				_flower(hands, Vector3(0.62,-0.02,0.76), "dc5576")
		"porter":
			_head_wrap("e6c187" if alternate else "97502d")
			if alternate:
				_box(body, "754329", Vector3(0,1.67,-0.48), Vector3(2.42,0.1,0.1))
				for side in [-1,1]:
					_box(body, GOLD, Vector3(side*1.04,1.18,-0.48), Vector3(0.055,0.97,0.055))
					_ball(body, "b6783d", Vector3(side*1.04,0.73,-0.48), Vector3(0.66,0.68,0.66))
			else:
				_bundle("ba8057")


func _head_wrap(color: String) -> void:
	_round(body, color, 2.55, 0.23, 0.72, 0.69)
	_ball(body, INK, Vector3(0,2.91,-0.1), Vector3(0.61,0.47,0.52))
	_box(body, color, Vector3(-0.56,2.43,-0.38), Vector3(0.21,0.77,0.14), -0.56)


func _hair_buns() -> void:
	for side in [-1,1]:
		_ball(body, INK, Vector3(side*0.51,2.79,-0.03), Vector3.ONE*0.61)


func _flower(parent: Node3D, pos: Vector3, color: String) -> void:
	for i in 5:
		var angle := i*TAU/5
		_ball(parent, color, pos + Vector3(cos(angle),sin(angle),0)*0.105, Vector3.ONE*0.18)
	_ball(parent, GOLD, pos + Vector3.BACK*0.08, Vector3.ONE*0.14)


func _bundle(color: String) -> void:
	_ball(body, color, Vector3(0,1.37,-0.75), Vector3(1.35,1.41,0.95))
	for side in [-1,1]:
		_box(body, "58351f", Vector3(side*0.32,1.37,-0.77), Vector3(0.09,1.28,0.88))


func _work_side(occupied: Dictionary, at_row: int) -> float:
	var allowed: Array = JOBS.get(routine_kind(), JOBS.get(role, []))
	for side in [signf(lane), -signf(lane)]:
		var cell := Vector2i(10 if side < 0 else 13, at_row)
		if occupied.get(cell, {}).get("type", "") in allowed:
			return side
	return 0.0


func _work_building_type(occupied: Dictionary, at_row: int) -> String:
	var allowed: Array = JOBS.get(routine_kind(), JOBS.get(role, []))
	if role == "official" and at_row == 4:
		return "office"
	var side := signf(position.x) if absf(position.x) > 5.0 else _work_side(occupied, at_row)
	if side == 0.0:
		return ""
	var cell := Vector2i(10 if side < 0 else 13, at_row)
	var btype := String(occupied.get(cell, {}).get("type", ""))
	return btype if btype in allowed else ""


func _at_work(occupied: Dictionary) -> bool:
	if role == "official":
		return row == 4 or (absf(position.x) > 5.0 and _work_side(occupied, row) == signf(position.x))
	return absf(position.x) > 5.0 and _work_side(occupied, row) == signf(position.x)


# Reserve the whole trip to the roadside until the resident rejoins their lane.
# Every segment is axis-aligned. Checking before departure also covers large time steps.
func _path_clear(target: Vector3, others: Array) -> bool:
	var path := Rect2(Vector2(position.x, position.z), Vector2.ZERO)
	path = path.expand(Vector2(target.x, target.z)).grow(CLEARANCE)
	for other in others:
		if other == self or other.first != first:
			continue
		var start := Vector2(other.position.x, other.position.z)
		if other.route == Route.APPROACH:
			start.x = other.lane
		var end := Vector2(other.destination.x, other.destination.z)
		if path.intersects(Rect2(start, end - start).abs(), true):
			return false
	return true


func _pause_at_stop(at_work: bool, building_type: String = "") -> void:
	working = at_work
	active_building_type = building_type if working else ""
	rest = 5.0 if working else 2.0
	rotation.y = signf(position.x) * (1.3 if working else -0.55)
	if working and role == "official" and row == 4:
		rotation.y = PI
	body.position.y = 0
	feet[0].rotation.x = 0
	feet[1].rotation.x = 0
	_update_stop_activity(working, active_building_type)


func _update_stop_activity(at_work: bool, building_type: String) -> void:
	var kind := routine_kind()
	if at_work:
		match kind:
			"farmer":
				match building_type:
					"residence":
						activity_text = "于住宅备好农具出发"
						_set_cargo("")
					"farm":
						activity_text = "在农田耕作收获棉麻"
						_set_cargo("新收棉麻")
					_:
						activity_text = "将收获棉麻送抵磨坊作坊"
						_set_cargo("")
			"dyer":
				match building_type:
					"farm":
						activity_text = "于染料圃采选草木料"
						_set_cargo("作坊物料")
					"dye_workshop":
						activity_text = "在染坊调配缸色漂染"
						_set_cargo("精染彩布")
					_:
						activity_text = "送呈精染彩布至作坊"
						_set_cargo("")
			"weaver":
				if building_type in ["loom", "jacquard_loom"]:
					activity_text = "在织作坊上机织造布匹"
					_set_cargo("织成布匹")
				else:
					activity_text = "搬运织成布匹交付作坊"
					_set_cargo("")
			"embroiderer":
				if building_type == "embroidery_tailor":
					activity_text = "在绣坊制作官补与刺绣"
					_set_cargo("绣制官补")
				elif building_type == "silk_market":
					activity_text = "向绸缎庄送交绣品样衣"
					_set_cargo("")
				else:
					activity_text = "回宅院整理绣线花样"
					_set_cargo("")
			"merchant":
				if building_type == "silk_market":
					activity_text = "在绸缎庄验货采购绸缎"
					_set_cargo("采购绸缎")
				elif building_type == "embroidery_tailor":
					activity_text = "向裁绣坊洽谈成衣采办"
					_set_cargo("采购绸缎")
				else:
					activity_text = "在坊市客舍核对商账"
					_set_cargo("")
			"official":
				if building_type == "office":
					activity_text = "在织造署巡视并验收订单"
					_set_cargo("官署文书")
				else:
					activity_text = "巡查坊市作坊核验工料"
					_set_cargo("官署文书")
			"scholar":
				if building_type == "silk_market":
					activity_text = "在街市绸缎庄选购服饰"
					_set_cargo("新购衣冠")
				else:
					activity_text = "于雅苑宅院参加文人诗会"
					_set_cargo("")
			"porter":
				if building_type in ["waterwheel", "farm"]:
					activity_text = "自河岸作坊装货启运"
					_set_cargo("作坊物料")
				else:
					activity_text = "向作坊与仓库搬运货物"
					_set_cargo("")
			"woman":
				activity_text = "在市集采买花果杂货" if building_type == "silk_market" else "归家打理庭院家务"
			"courtesan":
				activity_text = "于市集雅座抚琴清唱" if building_type == "silk_market" else "在雅院排练丝竹新曲"
		return
	# 非作坊端点停驻（河桥码头 / 官署仓库 / 街市游览 / 诗会）
	match kind:
		"merchant":
			if row >= 11 and row <= 13:
				activity_text = "自官河码头入城整装"
				_set_cargo("")
			else:
				activity_text = "沿街访市打听绸缎行情"
		"porter":
			if row >= 11 and row <= 13:
				activity_text = "在官河码头装卸船货"
				_set_cargo("作坊物料")
			elif row <= 6:
				activity_text = "于官署仓库点验入库"
				_set_cargo("")
			else:
				activity_text = "候命往返作坊转运货物"
		"scholar":
			if row >= 11 and row <= 13:
				activity_text = "临河石桥吟咏参加诗会"
			else:
				activity_text = "漫步坊市游览街市风物"
		"official":
			activity_text = "巡视官道秩序与坊市商情"
		"farmer":
			activity_text = "自宅院整装准备下田" if carrying.is_empty() else "肩挑棉麻赴磨坊作坊"
		"dyer":
			activity_text = "巡看官河水质筹备染缸"
		"weaver":
			activity_text = "理丝整杼候机织造"
		"embroiderer":
			activity_text = "摹绘古纹筹备补子绣样"
		"woman":
			activity_text = "街畔叫卖鲜花时果"
		"courtesan":
			activity_text = "临街赏景赴雅集献艺"


func _refresh_travel_activity() -> void:
	var kind := routine_kind()
	match kind:
		"farmer":
			activity_text = "运送棉麻前往磨坊作坊" if not carrying.is_empty() else "从住宅前往农田耕作"
		"dyer":
			activity_text = "护送精染彩布赴织作坊" if not carrying.is_empty() else "前往草木染坊调色漂染"
		"weaver":
			activity_text = "搬运布匹送往裁绣与市集" if not carrying.is_empty() else "前往织作坊上机织造"
		"embroiderer":
			activity_text = "携绣制官补送验交付" if not carrying.is_empty() else "前往绣坊制作补子与刺绣"
		"merchant":
			activity_text = "携采购绸缎返码头运销" if not carrying.is_empty() else "自码头入城前往绸缎庄采购"
		"official":
			activity_text = "前往织造署巡视与验收订单" if direction < 0 else "沿坊市巡查作坊工期"
		"scholar":
			activity_text = "携新购服饰赴文人诗会" if not carrying.is_empty() else "游览街市寻访衣冠诗会"
		"porter":
			activity_text = "在码头、仓库与作坊间运货" if not carrying.is_empty() else "往码头与仓库提运货物"
		"woman":
			activity_text = "穿行街坊售卖鲜花果蔬"
		"courtesan":
			activity_text = "行经官道赴雅集清歌"


func _complete_work_cycle() -> void:
	var done_building := active_building_type
	var done_label := activity_text
	active_building_type = ""
	routine_stage += 1
	if not done_building.is_empty():
		completed_tasks += 1
		task_completed.emit(self, done_building, done_label)
	_refresh_travel_activity()


func _plan(occupied: Dictionary, spacing: float, others: Array) -> void:
	if route == Route.APPROACH:
		route = Route.RETURN
		destination.x = lane
		if _at_work(occupied):
			_pause_at_stop(true, _work_building_type(occupied, row))
		return
	if route == Route.ROAD:
		if row == first or row == last:
			direction = 1 if row == first else -1
		var side := _work_side(occupied, row)
		if side:
			var stop := Vector3(side * (spacing - 1.85), position.y, position.z)
			if _path_clear(stop, others):
				route = Route.APPROACH
				destination = stop
				return
		route = Route.DEPART
		if row == first or row == last:
			var at_work_here := _at_work(occupied)
			_pause_at_stop(at_work_here, _work_building_type(occupied, row) if at_work_here else "")
			return
	var next := position + Vector3.BACK * direction * spacing
	if _path_clear(next, others):
		route = Route.ROAD
		destination = next
		_refresh_travel_activity()


func advance(delta: float, occupied: Dictionary, spacing: float, others: Array = []) -> void:
	if rest > 0:
		rest = maxf(0, rest - delta)
		if working and not _at_work(occupied):
			rest = 0
			active_building_type = ""
		phase += delta * 4
		hands.rotation.x = 0.21 * sin(phase) if working else 0.0
		body.rotation.x = 0.04 * (1 + sin(phase)) if working else 0.0
		if rest == 0:
			var was_working := working
			working = false
			if was_working:
				_complete_work_cycle()
			else:
				_refresh_travel_activity()
		return
	if position == destination:
		_plan(occupied, spacing, others)
		if position == destination:
			return
	var move := destination - position
	rotation.y = lerp_angle(rotation.y, atan2(move.x, move.z), minf(1, delta * 6))
	position = position.move_toward(destination, speed * delta)
	if position == destination and route == Route.ROAD:
		row += direction
	phase += delta * speed * 4.8
	body.rotation.x = 0
	body.position.y = absf(sin(phase)) * 0.065
	feet[0].rotation.x = sin(phase) * (0.5 if role in ["farmer", "porter"] else 0.32)
	feet[1].rotation.x = -feet[0].rotation.x
	hands.rotation.x = sin(phase) * 0.09



func hit_distance(origin: Vector3, ray: Vector3) -> float:
	var local_origin := to_local(origin)
	var local_ray := global_basis.inverse() * ray
	var bounds := AABB(Vector3(-1.6,0,-1.6), Vector3(3.2,3.6,3.2))
	if bounds.intersects_ray(local_origin, local_ray) == null:
		return INF
	# Include carried objects without treating empty space beside the head as a hit.
	var distance := INF
	for part in parts:
		var inverse := part.global_transform.affine_inverse()
		var hit: Variant = part.get_aabb().intersects_ray(inverse * origin, inverse.basis * ray)
		if hit != null:
			distance = minf(distance, origin.distance_to(part.to_global(hit)))
	return distance
