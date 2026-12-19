extends RefCounted

# 松汀地块以 1 米为一格，主场景统一缩放。相同部件合批显示。
static func _batch(root: Node3D, title: String, mesh: PrimitiveMesh, color: Color, parts: Array[Transform3D]) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mesh.material = mat
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.mesh = mesh
	group.instance_count = parts.size()
	for i in parts.size():
		group.set_instance_transform(i, parts[i])
	var node := MultiMeshInstance3D.new()
	node.name = title
	node.multimesh = group
	root.add_child(node)


static func _ovals() -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 4
	return mesh


static func add_cotton(root: Node3D) -> void:
	# 在原田垄的 25 个种植位上布置开裂的三瓣棉桃。
	var bolls: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	for x in range(-2, 3):
		for z in range(-2, 3):
			var base := Vector3(x / 6.0, 0.0, z / 6.0)
			var angle := rng.randf_range(0.0, TAU)
			for side in [-1, 1]:
				var center: Vector3 = base + Vector3(cos(angle), 0, sin(angle)) * (0.034 * side)
				center.y = rng.randf_range(0.174, 0.203)
				for i in 3:
					var theta := angle + i * TAU / 3.0
					var pos: Vector3 = center + Vector3(cos(theta), 0.4 if i == 0 else 0.0, sin(theta)) * 0.014
					bolls.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.041), pos))
	_batch(root, "CottonBolls", _ovals(), Color("fff7dc"), bolls)


static func make_silkworm_house(root: Node3D) -> void:
	# 保留打线堂的瓦顶、竹篱和院墙，纺车与线架换成木架、桑叶和蚕茧。
	for part in root.find_children("*", "MeshInstance3D", true, false):
		if part.name not in ["Bamboo", "BambooFence", "Courtyard", "Foundation", "GableTrim", "IndigoValance", "Lantern", "OpenHall", "Roof"]:
			part.hide()
	var timber: Array[Transform3D] = []
	var trays: Array[Transform3D] = []
	var leaves: Array[Transform3D] = []
	var cocoons: Array[Transform3D] = []
	for x in [-0.20, 0.20]:
		for dx in [-0.15, 0.15]:
			for z in [0.085, 0.33]:
				timber.append(Transform3D(Basis.from_scale(Vector3(0.019, 0.28, 0.019)), Vector3(x + dx, 0.14, z)))
		for y in [0.055, 0.145, 0.235]:
			var center: Vector3 = Vector3(x, y, 0.21)
			trays.append(Transform3D(Basis.from_scale(Vector3(0.34, 0.021, 0.27)), center))
			leaves.append(Transform3D(Basis.from_scale(Vector3(0.31, 0.008, 0.24)), center + Vector3.UP * 0.014))
			for i in range(-2, 3):
				for j in range(-1, 2):
					var pos: Vector3 = center + Vector3(i * 0.056, 0.035, j * 0.07)
					cocoons.append(Transform3D(Basis.from_scale(Vector3(0.036, 0.037, 0.053)), pos))
	_batch(root, "Rack", BoxMesh.new(), Color("794828"), timber)
	_batch(root, "BambooTrays", BoxMesh.new(), Color("ce9651"), trays)
	_batch(root, "MulberryLeaves", BoxMesh.new(), Color("68813a"), leaves)
	_batch(root, "Cocoons", _ovals(), Color("fff3cf"), cocoons)
