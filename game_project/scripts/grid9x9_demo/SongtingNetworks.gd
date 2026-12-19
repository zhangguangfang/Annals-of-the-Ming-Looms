extends RefCounted

# The exported connector meshes use north (-Z) as the first edge.
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const STRAIGHT := 5
# The dye workshop's exported socket opens south from the southeast tile.
const DYE_CANAL_SOCKET := Vector2i(1, 1)
const DYE_CANAL_OUTWARD := Vector2i.DOWN
const MODELS := {
	"wall": {
		0: preload("res://assets/songting/wall_straight.scn"),
		1: preload("res://assets/songting/wall_end.scn"),
		STRAIGHT: preload("res://assets/songting/wall_straight.scn"),
		6: preload("res://assets/songting/wall_corner.scn"),
		14: preload("res://assets/songting/wall_tee.scn"),
		15: preload("res://assets/songting/wall_cross.scn"),
	},
	"gate": {STRAIGHT: preload("res://assets/songting/wall_gate.scn")},
	"road": {
		0: preload("res://assets/songting/road_pad_1x1.glb"),
		1: preload("res://assets/songting/road_end_1x1.glb"),
		STRAIGHT: preload("res://assets/songting/road_straight_1x1.glb"),
		6: preload("res://assets/songting/road_corner_1x1.glb"),
		14: preload("res://assets/songting/road_tjunction_1x1.glb"),
		15: preload("res://assets/songting/road_cross_1x1.glb"),
	},
	"plain_canal": {
		0: preload("res://assets/songting/canal_plain_pool_1x1.glb"),
		1: preload("res://assets/songting/canal_plain_end_1x1.glb"),
		STRAIGHT: preload("res://assets/songting/canal_plain_straight_1x1.glb"),
		6: preload("res://assets/songting/canal_plain_corner_1x1.glb"),
		14: preload("res://assets/songting/canal_plain_tjunction_1x1.glb"),
		15: preload("res://assets/songting/canal_plain_cross_1x1.glb"),
	},
	"scenic_canal": {
		0: preload("res://assets/songting/canal_pool_1x1.glb"),
		1: preload("res://assets/songting/canal_end_1x1.glb"),
		STRAIGHT: preload("res://assets/songting/canal_straight_1x1.glb"),
		6: preload("res://assets/songting/canal_corner_1x1.glb"),
		14: preload("res://assets/songting/canal_tjunction_1x1.glb"),
		15: preload("res://assets/songting/canal_cross_1x1.glb"),
	},
}
const BRIDGE_MODELS := {
	"plain_canal": preload("res://assets/songting/canal_plain_bridge_1x1.glb"),
	"scenic_canal": preload("res://assets/songting/canal_bridge_1x1.glb"),
}
const ROAD_SCREENWALL := preload("res://assets/songting/road_end_screenwall_1x1.glb")
const OPEN_FIELDS := ["grain_field", "wheat_field", "ramie_field", "mulberry_field"]


static func is_canal(kind: String) -> bool:
	return BRIDGE_MODELS.has(kind)


static func _dye_socket_offset(turn: int) -> Vector2i:
	var socket := DYE_CANAL_SOCKET
	for _quarter_turn in turn:
		socket = Vector2i(1 - socket.y, socket.x)
	return socket


static func _dye_socket_edge(turn: int) -> int:
	return (DIRECTIONS.find(DYE_CANAL_OUTWARD) + turn) % DIRECTIONS.size()


static func dye_has_canal(occupied: Dictionary, anchor: Vector2i, turn: int, require_water := false) -> bool:
	var edge := _dye_socket_edge(turn)
	var direction: Vector2i = DIRECTIONS[edge]
	var cell := anchor + _dye_socket_offset(turn) + direction
	var canal: Dictionary = occupied.get(cell, {})
	if require_water and canal.get("construction_id") in ["plain_canal", "scenic_canal"]:
		return false
	return is_canal(String(canal.get("id", ""))) and _joins_canal(canal, cell, direction, edge)


static func gate_turn(occupied: Dictionary, cell: Vector2i, fallback: int) -> int:
	var road_axis := -1
	for i in 4:
		var neighbor: Dictionary = occupied.get(cell + DIRECTIONS[i], {})
		if neighbor.get("id") in ["wall", "gate"]:
			return i % 2 + (fallback & 2)
		if neighbor.get("id") == "road":
			road_axis = (i+1) % 2
	return fallback if road_axis < 0 else road_axis + (fallback & 2)


static func wall_fits(occupied: Dictionary, cell: Vector2i, kind: String) -> bool:
	var axis := -1
	for i in 4:
		var other: Vector2i = cell + DIRECTIONS[i]
		var neighbor: Dictionary = occupied.get(other, {})
		if kind == "gate" and neighbor.get("id") in ["wall", "gate"]:
			if axis != -1 and axis != i % 2:
				return false
			axis = i % 2
		if neighbor.get("id") == "gate":
			for j in [(i+1)%4,(i+3)%4]:
				if occupied.get(other + DIRECTIONS[j], {}).get("id") in ["wall", "gate"]:
					return false
	return true


static func layout_at(occupied: Dictionary, cell: Vector2i, kind: String) -> Vector2i:
	if kind == "gate":
		return Vector2i(STRAIGHT, gate_turn(occupied, cell, occupied[cell].turn))
	var edges := canal_edges_at(occupied, cell) if is_canal(kind) else 0
	if kind == "wall":
		for i in 4:
			if occupied.get(cell + DIRECTIONS[i], {}).get("id") in ["wall","gate"]:
				edges |= 1 << i
	if kind == "road":
		for i in DIRECTIONS.size():
			var step: Vector2i = DIRECTIONS[i]
			var neighbor_cell := cell + step
			var neighbor: Dictionary = occupied.get(neighbor_cell, {})
			if neighbor.get("id") == "road" or _joins_road(occupied, neighbor_cell, neighbor, i):
				edges |= 1 << i

	for turns in 4:
		if MODELS[kind].has(edges):
			return Vector2i(edges, turns)
		edges = (edges >> 1) | ((edges & 1) << 3)
	return Vector2i.ZERO


static func canal_edges_at(occupied: Dictionary, cell: Vector2i) -> int:
	var dock: Dictionary = occupied.get(cell, {}).get("dock", {})
	var openings := int(dock.get("canal_mask", 15))
	var edges := 0
	for i in DIRECTIONS.size():
		if (openings & (1 << i)) == 0:
			continue
		var step: Vector2i = DIRECTIONS[i]
		var neighbor_cell := cell + step
		var neighbor: Dictionary = occupied.get(neighbor_cell, {})
		if _joins_canal(neighbor, neighbor_cell, step, i):
			edges |= 1 << i
	return edges


static func _joins_road(occupied: Dictionary, cell: Vector2i, neighbor: Dictionary, edge: int) -> bool:
	if neighbor.get("id") == "gate":
		return gate_turn(occupied, cell, neighbor.turn) % 2 != edge % 2
	if not neighbor.get("bridge", false):
		return false
	var canal_layout := layout_at(occupied, cell, neighbor["id"])
	# The bridge approaches run east-west when the canal runs north-south.
	return canal_layout.x == STRAIGHT and edge % 2 != canal_layout.y % 2


static func _joins_canal(neighbor: Dictionary, neighbor_cell: Vector2i, step: Vector2i, edge: int) -> bool:
	match String(neighbor.get("id", "")):
		"plain_canal", "scenic_canal":
			var dock: Dictionary = neighbor.get("dock", {})
			var entry := (edge + 2) % DIRECTIONS.size()
			return (int(dock.get("canal_mask", 15)) & (1 << entry)) != 0
		"dye_workshop":
			var anchor: Vector2i = neighbor["origin"]
			var turn := int(neighbor.get("turn", 0))
			var outward: Vector2i = DIRECTIONS[_dye_socket_edge(turn)]
			return step == -outward and neighbor_cell == anchor + _dye_socket_offset(turn)
	return false


static func model_at(occupied: Dictionary, cell: Vector2i, kind: String, layout: Vector2i) -> PackedScene:
	if layout.x == STRAIGHT and occupied[cell].get("bridge", false):
		return BRIDGE_MODELS[kind]
	if kind == "road" and layout.x == 1:
		if occupied.get(cell + DIRECTIONS[layout.y], {}).get("id") == "gate":
			return MODELS.road[1]
		for step: Vector2i in DIRECTIONS:
			var neighbor: Dictionary = occupied.get(cell + step, {})
			var neighbor_kind := String(neighbor.get("id", ""))
			if not neighbor_kind.is_empty() and not MODELS.has(neighbor_kind) and neighbor_kind not in OPEN_FIELDS:
				return ROAD_SCREENWALL
	return MODELS[kind][layout.x]
