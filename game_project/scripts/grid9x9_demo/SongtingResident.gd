extends Node3D
class_name SongtingResident

## 松汀 9×9 动态沙盘立体明代市井人物（融合自 MingResident.gd，适配动态路网、双款拱桥与多格建筑零穿模寻路）

const NETWORKS := preload("res://scripts/grid9x9_demo/SongtingNetworks.gd")

const INK := "272333"
const GOLD := "ffbf50"
const SKIN := "ffc18a"
const PAPER := "fff0cd"

const COATS := {
	"official": ["c62232", "992137"],
	"farmer": ["346ba1", "826136"],
	"merchant": ["893669", "a45023"],
	"weaver": ["108578", "3579a4"],
	"scholar": ["35578c", "467468"],
	"woman": ["da693e", "7c5079"],
	"courtesan": ["c32b67", "683887"],
	"porter": ["825037", "436059"],
}

# 完整映射合作者 ADD 分支的全部新建筑 ID
const JOBS := {
	"official": ["office", "official_granary", "academy", "temple"],
	"farmer": ["grain_field", "wheat_field", "ramie_field", "mulberry_field", "mill"],
	"merchant": ["silk_market", "market_stalls", "river_dock", "official_granary", "tailor_v2", "gold_silver"],
	"weaver": ["loom", "jacquard_loom", "embroidery_tailor", "dye_workshop", "silk_wash", "spinning_hall", "embroidery_workshop", "kesi_workshop", "yongle_tailor"],
	"scholar": ["academy", "temple", "residence", "painter", "ink_workshop"],
	"woman": ["silk_market", "market_stalls", "residence", "village_house", "house_i", "house_l", "embroidery_workshop"],
	"courtesan": ["silk_market", "academy", "residence", "painter"],
	"porter": ["mill", "official_granary", "river_dock", "silk_market", "blacksmith", "porcelain_workshop"],
}

const MODEL_SCALE := 0.33
const CLEARANCE := 1.18
const LANE_OFFSET := 0.38
const BRIDGE_LANE_OFFSET := 0.24
const WORK_OFFSET := 1.12
const MAX_NAME_LENGTH := 12
const GRID_N := 9
const CELL_M := 7.0
const GRID_CENTER := (GRID_N - 1) * 0.5
const HALF_EXTENT := GRID_N * CELL_M * 0.5

var alternate := false
var resident_id := ""
var default_name := ""
var display_name := ""
var profile := ""
var role := "scholar"
var _age := 25
var _job := "坊民"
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

var current_cell := Vector2i(4, 4)
var target_cell := Vector2i(4, 4)
var prev_cell := Vector2i(-1, -1)
var move_dir := Vector2i.DOWN
var waypoints: Array[Vector3] = []
var speed := 1.85
var rest := 0.0
var working := false
var work_neighbor := Vector2i(-1, -1)
var phase := 0.0
var wait_timer := 0.0
var rng := RandomNumberGenerator.new()

# 临时事件行者（良匠入籍 / 断粮出逃）模式
var transient := false
var transient_goal := Vector2i(-1, -1)
var transient_finished := false

var body := Node3D.new()
var hands := Node3D.new()
var feet: Array[Node3D] = []
var materials := {}
var parts: Array[MeshInstance3D] = []
var outfit := {}
var coat_parts: Array[MeshInstance3D] = []
var trim_parts: Array[MeshInstance3D] = []
var robe: MeshInstance3D
var border: MeshInstance3D


func _init(
	kind: String = "scholar",
	full_name: String = "谢知远",
	initial_age: int = 23,
	initial_job: String = "书生",
	start_cell: Vector2i = Vector2i(4, 4),
	initial_dir: Vector2i = Vector2i.DOWN,
	second: bool = false
) -> void:
	role = kind if COATS.has(kind) else "scholar"
	alternate = second
	resident_id = "%s_%d" % [role, int(second)]
	default_name = full_name
	display_name = full_name
	name = full_name
	_age = initial_age
	_job = initial_job
	_identity_locked = true
	_refresh_profile()
	current_cell = start_cell
	target_cell = start_cell
	move_dir = initial_dir if initial_dir != Vector2i.ZERO else Vector2i.DOWN
	rng.seed = int(abs(hash("%s|%d|%d" % [resident_id, start_cell.x, start_cell.y]))) + 17
	speed = 1.65 + float(_age % 7) * 0.09
	scale = Vector3.ONE * MODEL_SCALE
	_model()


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
	if not outfit.is_empty():
		profile += "\n%s · %s\n%s · %s" % [outfit.dye_label, outfit.form_label, outfit.trim_label + "缘", outfit.pattern_label]


func wear_design(selection: Dictionary, cloth: Material, facing: Material) -> void:
	outfit = selection
	for part in coat_parts:
		part.material_override = cloth
	for part in trim_parts:
		part.material_override = facing
	var short_coat: bool = selection.form_category == "short_jacket"
	var skirt: bool = selection.form_category == "skirt_set"
	var hem := 0.73 if short_coat else (0.26 if skirt else 0.34)
	var shape := robe.mesh as CylinderMesh
	shape.bottom_radius = 0.67 if skirt else (0.53 if short_coat else 0.59)
	shape.height = 1.72 - hem
	robe.position.y = (1.72 + hem) * 0.5
	border.position.y = hem
	border.scale = Vector3(shape.bottom_radius / 0.58, 1, shape.bottom_radius / 0.58)
	_refresh_profile()


# === 3D 多部件立体明代人物建模（原汁原味保留 8 类 × 2 款造型） ===

func _part(parent: Node3D, mesh: PrimitiveMesh, color: String, pos: Vector3, tilt := 0.0) -> MeshInstance3D:
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 0.88
		materials[color] = mat
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = materials[color]
	part.position = pos
	part.rotation.z = tilt
	parent.add_child(part)
	parts.append(part)
	return part


func _ball(parent: Node3D, color: String, pos: Vector3, sz: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 7
	_part(parent, mesh, color, pos).scale = sz


func _box(parent: Node3D, color: String, pos: Vector3, sz: Vector3, tilt := 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = sz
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
		_box(leg, "524756", Vector3(0, -0.34, 0), Vector3(0.29, 0.68, 0.31))
		_ball(leg, INK, Vector3(0, -0.62, 0.09), Vector3(0.37, 0.32, 0.58))
		_ball(hands, coat, Vector3(side * 0.53, -0.25, 0.12), Vector3(0.45, 0.79, 0.54))
		coat_parts.append(parts.back())
		_ball(hands, trim, Vector3(side * 0.53, -0.48, 0.24), Vector3(0.42, 0.22, 0.47))
		trim_parts.append(parts.back())
		_ball(hands, SKIN, Vector3(side * 0.52, -0.53, 0.42), Vector3.ONE * 0.29)
	_round(body, coat, (1.72 + hem) * 0.5, 1.72 - hem, 0.58, 0.41)
	robe = parts.back()
	coat_parts.append(robe)
	_round(body, trim, hem, 0.075, 0.59, 0.58)
	border = parts.back()
	trim_parts.append(border)
	_round(body, INK, 1.02, 0.16, 0.54, 0.53)
	_box(body, GOLD, Vector3(0, 1.02, 0.54), Vector3(0.23, 0.14, 0.05))
	for side in [-1, 1]:
		_box(body, PAPER, Vector3(side * 0.15, 1.53, 0.41), Vector3(0.1, 0.47, 0.07), side * -0.74)
		trim_parts.append(parts.back())
	_ball(body, SKIN, Vector3(0, 2.14, 0), Vector3(1.34, 1.19, 1.24))
	_ball(body, INK, Vector3(0, 2.34, -0.12), Vector3(1.4, 1.12, 1.21))
	for side in [-1, 1]:
		_ball(body, SKIN, Vector3(side * 0.65, 2.08, 0), Vector3(0.23, 0.32, 0.19))
		_ball(body, INK, Vector3(side * 0.24, 2.15, 0.58), Vector3(0.105, 0.19, 0.075))
		_ball(body, "ee896b", Vector3(side * 0.39, 2.01, 0.48), Vector3(0.18, 0.085, 0.08))
	_box(body, "6b382f", Vector3(0, 1.94, 0.58), Vector3(0.14, 0.045, 0.04))
	match role:
		"official":
			_round(body, INK, 2.71, 0.57, 0.72, 0.59)
			_round(body, "39364a", 3.03, 0.21, 0.51, 0.45)
			for side in [-1, 1]:
				_box(body, INK, Vector3(side * 0.98, 2.57, 0), Vector3(0.78, 0.14, 0.29), side * 0.14)
			_box(body, GOLD, Vector3(0, 1.31, 0.5), Vector3(0.48, 0.4, 0.05))
			_box(body, "203856", Vector3(0, 1.31, 0.54), Vector3(0.39, 0.32, 0.05))
			_box(body, PAPER, Vector3(0, 1.31, 0.58), Vector3(0.19, 0.19, 0.03), PI * 0.25)
			if alternate:
				_ball(body, "675856", Vector3(0, 1.7, 0.53), Vector3(0.44, 0.58, 0.23))
				for side in [-1, 1]:
					_box(body, "675856", Vector3(side * 0.16, 1.94, 0.59), Vector3(0.33, 0.08, 0.06), -side * 0.26)
			else:
				_ball(body, INK, Vector3(0, 1.77, 0.47), Vector3(0.28, 0.43, 0.23))
		"farmer":
			if alternate:
				_head_wrap("c8a673")
				_bundle("aec953")
				return
			_round(body, "824420", 2.59, 0.08, 0.95, 0.96)
			_round(body, "cb8b36", 2.88, 0.51, 0.97, 0.09)
			_box(hands, "8c512f", Vector3(0.65, -0.37, 0.55), Vector3(0.09, 1.83, 0.09), -0.3)
			_box(hands, "485163", Vector3(1.05, 0.47, 0.55), Vector3(0.51, 0.28, 0.14), -0.3)
		"merchant":
			_round(body, "542744", 2.49, 0.2, 0.71, 0.69)
			_ball(body, GOLD, Vector3(0, 2.5, 0.69), Vector3.ONE * 0.21)
			_ball(body, GOLD, Vector3(0, 2.91, -0.1), Vector3.ONE * 0.2)
			if alternate:
				_box(hands, "512722", Vector3(0, -0.44, 0.68), Vector3(1.04, 0.59, 0.1))
				for i in range(-2, 3):
					_box(hands, GOLD, Vector3(i * 0.17, -0.44, 0.74), Vector3(0.03, 0.49, 0.04))
					for j in [0, 1, 2]:
						_ball(hands, "ee9d4c", Vector3(i * 0.17, -0.62 + j * 0.13 + 0.08 * (i % 2), 0.77), Vector3(0.14, 0.11, 0.1))
				return
			_box(hands, "47241e", Vector3(0, -0.43, 0.61), Vector3(0.9, 0.55, 0.13))
			_box(hands, PAPER, Vector3(-0.22, -0.43, 0.69), Vector3(0.18, 0.41, 0.025))
			_box(hands, GOLD, Vector3(0.33, -0.43, 0.69), Vector3(0.05, 0.55, 0.025))
		"weaver":
			if alternate:
				_hair_buns()
				_ball(hands, "a04f22", Vector3(0, -0.39, 0.72), Vector3(0.93, 0.93, 0.1))
				_ball(hands, PAPER, Vector3(0, -0.39, 0.74), Vector3(0.8, 0.8, 0.12))
				_flower(hands, Vector3(0, -0.39, 0.82), "ce4558")
				return
			_ball(body, INK, Vector3(0, 2.98, -0.14), Vector3(0.64, 0.57, 0.65))
			_box(body, GOLD, Vector3(0, 2.86, 0), Vector3(1.15, 0.07, 0.08), 0.23)
			_ball(body, "eb4941", Vector3(0.5, 2.96, 0), Vector3.ONE * 0.27)
			_box(hands, "ff8467", Vector3(0, -0.51, 0.63), Vector3(0.88, 0.22, 0.38))
			_box(hands, PAPER, Vector3(0, -0.29, 0.63), Vector3(0.8, 0.2, 0.37))
			_box(hands, GOLD, Vector3(0, -0.4, 0.64), Vector3(0.13, 0.46, 0.39))
		"scholar":
			if alternate:
				_head_wrap("284147")
				_box(body, "814029", Vector3(0, 1.46, -0.78), Vector3(1.15, 1.48, 0.55))
				for i in [-1, 0, 1]:
					_ball(body, PAPER, Vector3(i * 0.33, 2.24, -0.84), Vector3(0.28, 0.74, 0.28))
			else:
				_round(body, INK, 2.53, 0.21, 0.72, 0.68)
				_box(body, "23304c", Vector3(0, 2.85, 0), Vector3(1.12, 0.64, 0.96))
				_box(body, "507b9f", Vector3(0, 3.15, 0), Vector3(1.18, 0.09, 1.01))
			for side in [-1, 1]:
				_box(hands, "1e3556", Vector3(side * 0.27, -0.4, 0.65), Vector3(0.56, 0.62, 0.13), side * 0.14)
				_box(hands, PAPER, Vector3(side * 0.27, -0.4, 0.73), Vector3(0.49, 0.54, 0.04), side * 0.14)
		"woman":
			if alternate:
				_head_wrap("823e55")
			else:
				_hair_buns()
				_flower(body, Vector3(-0.52, 2.76, 0.32), "fff1cf")
			_box(hands, "a26532", Vector3(0, -0.59, 0.66), Vector3(1.06, 0.42, 0.54))
			_box(hands, "edb860", Vector3(0, -0.41, 0.66), Vector3(1.15, 0.09, 0.62))
			for i in [-1, 0, 1]:
				var pos := Vector3(i * 0.32, -0.31 + absf(i) * 0.05, 0.76)
				if alternate:
					_ball(hands, "ef6827", pos, Vector3.ONE * 0.32)
				else:
					_flower(hands, pos, "ff7188" if i else PAPER)
		"courtesan":
			_round(body, "842d5a" if not alternate else "324a75", 0.65, 0.5, 0.65, 0.57)
			_ball(body, INK, Vector3(0, 2.99, -0.12), Vector3(0.87, 0.87, 0.72))
			_box(body, GOLD, Vector3(0, 2.97, 0), Vector3(1.52, 0.06, 0.07), -0.19)
			_flower(body, Vector3(0.51, 2.83, 0.3), "fa607e" if alternate else PAPER)
			for i in [0, 1, 2]:
				_ball(body, GOLD, Vector3(0.75, 2.72 - i * 0.13, 0.12), Vector3.ONE * 0.11)
			if alternate:
				_box(hands, "693624", Vector3(0.43, 0.07, 0.78), Vector3(0.19, 1.32, 0.16), -0.52)
				_ball(hands, "bd682d", Vector3(0.05, -0.55, 0.76), Vector3(0.92, 1.05, 0.39))
				_ball(hands, "ffcf81", Vector3(0.05, -0.55, 0.85), Vector3(0.8, 0.95, 0.26))
				for i in [-1, 0, 1]:
					_box(hands, INK, Vector3(0.2 + i * 0.058, -0.31, 0.99), Vector3(0.019, 0.97, 0.02), -0.52)
			else:
				_box(hands, GOLD, Vector3(0.48, -0.41, 0.66), Vector3(0.06, 0.75, 0.07), -0.3)
				_ball(hands, GOLD, Vector3(0.62, -0.02, 0.68), Vector3(0.85, 0.85, 0.09))
				_ball(hands, PAPER, Vector3(0.62, -0.02, 0.7), Vector3(0.77, 0.77, 0.09))
				_flower(hands, Vector3(0.62, -0.02, 0.76), "dc5576")
		"porter":
			_head_wrap("e6c187" if alternate else "97502d")
			if alternate:
				_box(body, "754329", Vector3(0, 1.67, -0.48), Vector3(2.42, 0.1, 0.1))
				for side in [-1, 1]:
					_box(body, GOLD, Vector3(side * 1.04, 1.18, -0.48), Vector3(0.055, 0.97, 0.055))
					_ball(body, "b6783d", Vector3(side * 1.04, 0.73, -0.48), Vector3(0.66, 0.68, 0.66))
			else:
				_bundle("ba8057")


func _head_wrap(color: String) -> void:
	_round(body, color, 2.55, 0.23, 0.72, 0.69)
	_ball(body, INK, Vector3(0, 2.91, -0.1), Vector3(0.61, 0.47, 0.52))
	_box(body, color, Vector3(-0.56, 2.43, -0.38), Vector3(0.21, 0.77, 0.14), -0.56)


func _hair_buns() -> void:
	for side in [-1, 1]:
		_ball(body, INK, Vector3(side * 0.51, 2.79, -0.03), Vector3.ONE * 0.61)


func _flower(parent: Node3D, pos: Vector3, color: String) -> void:
	for i in 5:
		var angle := i * TAU / 5.0
		_ball(parent, color, pos + Vector3(cos(angle), sin(angle), 0) * 0.105, Vector3.ONE * 0.18)
	_ball(parent, GOLD, pos + Vector3.BACK * 0.08, Vector3.ONE * 0.14)


func _bundle(color: String) -> void:
	_ball(body, color, Vector3(0, 1.37, -0.75), Vector3(1.35, 1.41, 0.95))
	for side in [-1, 1]:
		_box(body, "58351f", Vector3(side * 0.32, 1.37, -0.77), Vector3(0.09, 1.28, 0.88))


# === 松汀 9×9 动态沙盘零穿模导航、桥梁拱高贴合与避让系统 ===

static func cell_to_world_xz(cell: Vector2i) -> Vector3:
	return Vector3((float(cell.x) - GRID_CENTER) * CELL_M, 0.0, (float(cell.y) - GRID_CENTER) * CELL_M)


static func world_to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(floori((pos.x + HALF_EXTENT) / CELL_M), floori((pos.z + HALF_EXTENT) / CELL_M))


static func in_grid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < GRID_N and cell.y >= 0 and cell.y < GRID_N


static func is_walkable_cell(cell: Vector2i, occupied: Dictionary) -> bool:
	if not in_grid(cell):
		return false
	if not occupied.has(cell):
		return true
	var rec: Dictionary = occupied[cell]
	if rec.has("dock") or rec.has("construction_remaining"):
		return false
	var kind := String(rec.get("id", ""))
	if kind == "road":
		return true
	if NETWORKS.is_canal(kind):
		return bool(rec.get("bridge", false))
	return false


static func bridge_travel_axis(cell: Vector2i, occupied: Dictionary) -> Vector2i:
	# 返回桥梁允许通行的轴向：Vector2i(1,0) 表示东西通行，Vector2i(0,1) 表示南北通行；非桥梁返回 ZERO
	var rec: Dictionary = occupied.get(cell, {})
	var kind := String(rec.get("id", ""))
	if not NETWORKS.is_canal(kind) or not bool(rec.get("bridge", false)):
		return Vector2i.ZERO
	var canal_layout := NETWORKS.layout_at(occupied, cell, kind)
	if canal_layout.x != NETWORKS.STRAIGHT:
		return Vector2i.ZERO
	# canal_layout.y % 2 == 0 时河道南北流向，桥面东西通行；反之河道东西流向，桥面南北通行
	return Vector2i(1, 0) if (canal_layout.y % 2 == 0) else Vector2i(0, 1)


static func can_step_between(from_cell: Vector2i, to_cell: Vector2i, occupied: Dictionary) -> bool:
	if not is_walkable_cell(from_cell, occupied) or not is_walkable_cell(to_cell, occupied):
		return false
	var step := to_cell - from_cell
	if absi(step.x) + absi(step.y) != 1:
		return false
	var axis_from := bridge_travel_axis(from_cell, occupied)
	if axis_from != Vector2i.ZERO and ((axis_from.x == 0 and step.x != 0) or (axis_from.y == 0 and step.y != 0)):
		return false
	var axis_to := bridge_travel_axis(to_cell, occupied)
	if axis_to != Vector2i.ZERO and ((axis_to.x == 0 and step.x != 0) or (axis_to.y == 0 and step.y != 0)):
		return false
	return true


static func sample_ground_y(pos: Vector3, occupied: Dictionary) -> float:
	var cell := world_to_cell(pos)
	if not in_grid(cell) or not occupied.has(cell):
		return 0.06
	var rec: Dictionary = occupied[cell]
	var kind := String(rec.get("id", ""))
	var center := cell_to_world_xz(cell)
	var local := pos - center
	if kind == "road":
		# 道路踏面实测 0.32m + root 0.02m = 0.34m；若邻格是草甸则在边缘 0.65m 平滑过渡
		var edge_x := (CELL_M * 0.5) - absf(local.x)
		var edge_z := (CELL_M * 0.5) - absf(local.z)
		var y_val := 0.35
		if edge_x < 0.65:
			var nx_cell := cell + (Vector2i.RIGHT if local.x > 0.0 else Vector2i.LEFT)
			if not occupied.has(nx_cell):
				y_val = lerpf(0.06, 0.35, clampf(edge_x / 0.65, 0.0, 1.0))
		if edge_z < 0.65:
			var nz_cell := cell + (Vector2i.DOWN if local.z > 0.0 else Vector2i.UP)
			if not occupied.has(nz_cell):
				y_val = minf(y_val, lerpf(0.06, 0.35, clampf(edge_z / 0.65, 0.0, 1.0)))
		return y_val
	if NETWORKS.is_canal(kind) and bool(rec.get("bridge", false)):
		var axis := bridge_travel_axis(cell, occupied)
		var along := absf(local.x) if axis.x != 0 else absf(local.z)
		var peak := 1.16 if kind == "scenic_canal" else 1.08
		if along >= 2.45:
			return 0.36
		var u := clampf(along / 2.45, 0.0, 1.0)
		return 0.36 + (peak - 0.36) * 0.5 * (1.0 + cos(u * PI))
	return 0.06


static func _lane_right_vec(dir: Vector2i, on_bridge: bool = false) -> Vector3:
	# 前进方向 (dir.x, 0, dir.y) 在右手坐标系下的右侧偏移向量为 (-dir.y, 0, dir.x)
	var amt := BRIDGE_LANE_OFFSET if on_bridge else LANE_OFFSET
	return Vector3(-float(dir.y), 0.0, float(dir.x)) * amt


func place_on_cell(cell: Vector2i, occupied: Dictionary) -> void:
	current_cell = cell
	target_cell = cell
	prev_cell = Vector2i(-1, -1)
	working = false
	rest = 0.0
	waypoints.clear()
	var on_b := bridge_travel_axis(cell, occupied) != Vector2i.ZERO
	var p := cell_to_world_xz(cell) + _lane_right_vec(move_dir, on_b)
	p.y = sample_ground_y(p, occupied)
	position = p
	rotation.y = atan2(float(move_dir.x), float(move_dir.y))


func ensure_not_trapped(occupied: Dictionary) -> void:
	# 当玩家在脚下或目标格建房、挖河、拆桥时，立即将小人安全撤至最近可行走格，杜绝穿模！
	var cur_actual := world_to_cell(position)
	var bad_cur := not is_walkable_cell(current_cell, occupied) or not is_walkable_cell(cur_actual, occupied)
	var bad_target := (target_cell != current_cell) and not can_step_between(current_cell, target_cell, occupied)
	if not bad_cur and not bad_target:
		return
	var seed_cell := current_cell if in_grid(current_cell) else Vector2i(4, 4)
	var safe := find_nearest_walkable(seed_cell, occupied)
	# 选一个合法的初始朝向
	for d: Vector2i in NETWORKS.DIRECTIONS:
		if can_step_between(safe, safe + d, occupied):
			move_dir = d
			break
	place_on_cell(safe, occupied)


static func find_nearest_walkable(start: Vector2i, occupied: Dictionary) -> Vector2i:
	if is_walkable_cell(start, occupied):
		return start
	var queue: Array[Vector2i] = [start]
	var visited := {start: true}
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d: Vector2i in NETWORKS.DIRECTIONS:
			var nb := c + d
			if not in_grid(nb) or visited.has(nb):
				continue
			visited[nb] = true
			if is_walkable_cell(nb, occupied):
				return nb
			queue.append(nb)
	return Vector2i(0, 0)


static func bfs_next_step(start: Vector2i, goal: Vector2i, occupied: Dictionary) -> Vector2i:
	if start == goal:
		return start
	var queue: Array[Vector2i] = [start]
	var parent := {start: start}
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == goal:
			break
		for d: Vector2i in NETWORKS.DIRECTIONS:
			var nb := c + d
			if parent.has(nb) or not can_step_between(c, nb, occupied):
				continue
			parent[nb] = c
			queue.append(nb)
	if not parent.has(goal):
		return start
	var cur := goal
	while parent[cur] != start and parent[cur] != cur:
		cur = parent[cur]
	return cur


func _find_adjacent_work_dir(cell: Vector2i, occupied: Dictionary, others: Array) -> Vector2i:
	# 桥梁上不驻足劳作，避免堵塞桥面
	if bridge_travel_axis(cell, occupied) != Vector2i.ZERO:
		return Vector2i.ZERO
	var job_ids: Array = JOBS.get(role, [])
	for d: Vector2i in NETWORKS.DIRECTIONS:
		var nb := cell + d
		if not occupied.has(nb):
			continue
		var rec: Dictionary = occupied[nb]
		if rec.has("construction_remaining"):
			continue
		if String(rec.get("id", "")) in job_ids:
			var spot := cell_to_world_xz(cell) + Vector3(float(d.x), 0.0, float(d.y)) * WORK_OFFSET
			var taken := false
			for o in others:
				if o != self and is_instance_valid(o):
					var op: Vector3 = (o as Node3D).position
					if Vector2(op.x, op.z).distance_to(Vector2(spot.x, spot.z)) < CLEARANCE:
						taken = true
						break
			if not taken:
				return d
	return Vector2i.ZERO


func _has_adjacent_job(cell: Vector2i, occupied: Dictionary) -> bool:
	var job_ids: Array = JOBS.get(role, [])
	for d: Vector2i in NETWORKS.DIRECTIONS:
		var rec: Dictionary = occupied.get(cell + d, {})
		if not rec.has("construction_remaining") and String(rec.get("id", "")) in job_ids:
			return true
	return false


func _choose_next_cell(occupied: Dictionary) -> Vector2i:
	if transient and transient_goal != Vector2i(-1, -1):
		if current_cell == transient_goal:
			transient_finished = true
			return current_cell
		var step_cell := bfs_next_step(current_cell, transient_goal, occupied)
		if step_cell != current_cell:
			return step_cell
		transient_finished = true
		return current_cell

	var candidates: Array[Vector2i] = []
	var weights: Array[float] = []
	for d: Vector2i in NETWORKS.DIRECTIONS:
		var nb := current_cell + d
		if not can_step_between(current_cell, nb, occupied):
			continue
		var w := 1.0
		var rec: Dictionary = occupied.get(nb, {})
		var kind := String(rec.get("id", ""))
		# 强烈偏好玩家铺设的石板路与桥梁，形成鲜活街市人流！
		if kind == "road" or bool(rec.get("bridge", false)):
			w += 4.5
		if _has_adjacent_job(nb, occupied):
			w += 2.2
		if d == move_dir:
			w += 1.4
		if nb == prev_cell:
			w *= 0.14
		candidates.append(nb)
		weights.append(w)

	if candidates.is_empty():
		return current_cell
	if candidates.size() == 1:
		return candidates[0]

	var total_w := 0.0
	for w in weights:
		total_w += w
	var pick := rng.randf() * total_w
	var acc := 0.0
	for i in range(candidates.size()):
		acc += weights[i]
		if pick <= acc:
			return candidates[i]
	return candidates.back()


func _blocked_ahead(next_pos: Vector3, others: Array) -> bool:
	var my_xz := Vector2(position.x, position.z)
	var dst_xz := Vector2(next_pos.x, next_pos.z)
	var seg := dst_xz - my_xz
	var seg_len := seg.length()
	if seg_len < 0.001:
		return false
	var fwd := seg / seg_len
	for other in others:
		if other == self or not is_instance_valid(other):
			continue
		var other_node := other as Node3D
		var o_xz := Vector2(other_node.position.x, other_node.position.z)
		var diff := o_xz - my_xz
		var dist := diff.length()
		if dist < CLEARANCE and fwd.dot(diff.normalized()) > 0.32:
			return true
	return false


func _plan_next_leg(occupied: Dictionary, others: Array) -> void:
	# 1. 若非临时小人且刚抵达新格，有机会在相邻本职建筑前驻足劳作
	if not transient and prev_cell != current_cell and rng.randf() < 0.48:
		var wdir := _find_adjacent_work_dir(current_cell, occupied, others)
		if wdir != Vector2i.ZERO:
			work_neighbor = current_cell + wdir
			var spot := cell_to_world_xz(current_cell) + Vector3(float(wdir.x), 0.0, float(wdir.y)) * WORK_OFFSET
			spot.y = sample_ground_y(spot, occupied)
			waypoints = [spot]
			target_cell = current_cell
			prev_cell = current_cell
			working = true
			rest = 3.6
			return

	# 2. 选择下一可行走格，生成正交车道轨迹点（绝不斜切墙角！）
	var next_c := _choose_next_cell(occupied)
	if next_c == current_cell:
		rest = 1.0
		return
	var new_dir := next_c - current_cell
	var cur_bridge := bridge_travel_axis(current_cell, occupied) != Vector2i.ZERO
	var nxt_bridge := bridge_travel_axis(next_c, occupied) != Vector2i.ZERO
	var start_wp := cell_to_world_xz(current_cell) + _lane_right_vec(new_dir, cur_bridge or nxt_bridge)
	start_wp.y = sample_ground_y(start_wp, occupied)
	var end_wp := cell_to_world_xz(next_c) + _lane_right_vec(new_dir, nxt_bridge)
	end_wp.y = sample_ground_y(end_wp, occupied)

	waypoints.clear()
	if Vector2(position.x, position.z).distance_to(Vector2(start_wp.x, start_wp.z)) > 0.15:
		waypoints.append(start_wp)
	waypoints.append(end_wp)
	prev_cell = current_cell
	target_cell = next_c
	move_dir = new_dir


func advance(delta: float, occupied: Dictionary, others: Array = []) -> void:
	ensure_not_trapped(occupied)
	if transient and transient_finished:
		return

	# 若正在赶往劳作点，走完最后一步后进入原地劳作姿态
	if waypoints.is_empty() and rest > 0.0:
		rest = maxf(0.0, rest - delta)
		if working:
			# 若玩家中途拆除了该建筑，立刻收工继续巡路
			var rec: Dictionary = occupied.get(work_neighbor, {})
			if rec.is_empty() or not (String(rec.get("id", "")) in (JOBS.get(role, []) as Array)):
				rest = 0.0
				working = false
			else:
				var face_dir := work_neighbor - current_cell
				rotation.y = lerp_angle(rotation.y, atan2(float(face_dir.x), float(face_dir.y)), minf(1.0, delta * 8.0))
		phase += delta * 4.2
		hands.rotation.x = 0.22 * sin(phase) if working else 0.0
		body.rotation.x = 0.045 * (1.0 + sin(phase)) if working else 0.0
		body.position.y = 0.0
		feet[0].rotation.x = 0.0
		feet[1].rotation.x = 0.0
		if rest <= 0.0:
			working = false
			work_neighbor = Vector2i(-1, -1)
		return

	if waypoints.is_empty():
		_plan_next_leg(occupied, others)
		if waypoints.is_empty():
			return

	var wp: Vector3 = waypoints[0]
	if _blocked_ahead(wp, others):
		wait_timer += delta
		body.position.y = 0.0
		feet[0].rotation.x = 0.0
		feet[1].rotation.x = 0.0
		hands.rotation.x = 0.0
		if wait_timer > 1.6 and not working:
			# 长时间对峙则换个方向让路
			wait_timer = 0.0
			waypoints.clear()
			target_cell = current_cell
		return
	wait_timer = 0.0

	var cur_xz := Vector2(position.x, position.z)
	var dst_xz := Vector2(wp.x, wp.z)
	var diff_xz := dst_xz - cur_xz
	var dist_xz := diff_xz.length()
	if dist_xz > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(diff_xz.x, diff_xz.y), minf(1.0, delta * 7.5))
	var step_len := speed * delta
	var new_xz := cur_xz.move_toward(dst_xz, step_len)
	var new_pos := Vector3(new_xz.x, 0.0, new_xz.y)
	new_pos.y = sample_ground_y(new_pos, occupied)
	position = new_pos

	if new_xz.distance_to(dst_xz) <= 0.02:
		waypoints.pop_front()
		if waypoints.is_empty() and not working:
			current_cell = target_cell

	phase += delta * speed * 5.2
	body.rotation.x = 0.0
	body.position.y = absf(sin(phase)) * 0.065
	feet[0].rotation.x = sin(phase) * (0.50 if role in ["farmer", "porter"] else 0.32)
	feet[1].rotation.x = -feet[0].rotation.x
	hands.rotation.x = sin(phase) * 0.09


func hit_distance(origin: Vector3, ray: Vector3) -> float:
	if not visible:
		return INF
	var local_origin := to_local(origin)
	var local_ray := global_basis.inverse() * ray
	var bounds := AABB(Vector3(-1.6, 0.0, -1.6), Vector3(3.2, 3.6, 3.2))
	if bounds.intersects_ray(local_origin, local_ray) == null:
		return INF
	var distance := INF
	for part in parts:
		var inverse := part.global_transform.affine_inverse()
		var hit: Variant = part.get_aabb().intersects_ray(inverse * origin, inverse.basis * ray)
		if hit != null:
			distance = minf(distance, origin.distance_to(part.to_global(hit)))
	return distance
