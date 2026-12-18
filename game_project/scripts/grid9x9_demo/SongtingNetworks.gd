extends RefCounted

# The exported connector meshes use north (-Z) as the first edge.
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const STRAIGHT := 5
# The dye workshop's exported socket opens south from the southeast tile.
const DYE_CANAL_SOCKET := Vector2i(1, 1)
const DYE_CANAL_OUTWARD := Vector2i.DOWN
const MODELS := {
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
const OPEN_FIELDS := ["grain_field", "ramie_field", "mulberry_field"]


static func is_canal(kind: String) -> bool:
	return BRIDGE_MODELS.has(kind)


static func layout_at(occupied: Dictionary, cell: Vector2i, kind: String) -> Vector2i:
	var edges := 0
	for i in DIRECTIONS.size():
		var step: Vector2i = DIRECTIONS[i]
		var neighbor_cell := cell + step
		var neighbor: Dictionary = occupied.get(neighbor_cell, {})
		var neighbor_kind := String(neighbor.get("id", ""))
		var joins := _joins_road(occupied, neighbor_cell, neighbor, i) if kind == "road" else _joins_canal(neighbor, neighbor_cell, step)
		if neighbor_kind == kind or joins:
			edges |= 1 << i

	for turns in 4:
		if MODELS[kind].has(edges):
			return Vector2i(edges, turns)
		edges = (edges >> 1) | ((edges & 1) << 3)
	return Vector2i.ZERO


static func _joins_road(occupied: Dictionary, cell: Vector2i, neighbor: Dictionary, edge: int) -> bool:
	if not neighbor.get("bridge", false):
		return false
	var canal_layout := layout_at(occupied, cell, neighbor["id"])
	# The bridge approaches run east-west when the canal runs north-south.
	return canal_layout.x == STRAIGHT and edge % 2 != canal_layout.y % 2


static func _joins_canal(neighbor: Dictionary, neighbor_cell: Vector2i, step: Vector2i) -> bool:
	match String(neighbor.get("id", "")):
		"plain_canal", "scenic_canal":
			return true
		"dye_workshop":
			var anchor: Vector2i = neighbor["origin"]
			return step == -DYE_CANAL_OUTWARD and neighbor_cell == anchor + DYE_CANAL_SOCKET
	return false


static func model_at(occupied: Dictionary, cell: Vector2i, kind: String, layout: Vector2i) -> PackedScene:
	if layout.x == STRAIGHT and occupied[cell].get("bridge", false):
		return BRIDGE_MODELS[kind]
	if kind == "road" and layout.x == 1:
		for step: Vector2i in DIRECTIONS:
			var neighbor: Dictionary = occupied.get(cell + step, {})
			var neighbor_kind := String(neighbor.get("id", ""))
			if not neighbor_kind.is_empty() and not MODELS.has(neighbor_kind) and neighbor_kind not in OPEN_FIELDS:
				return ROAD_SCREENWALL
	return MODELS[kind][layout.x]
