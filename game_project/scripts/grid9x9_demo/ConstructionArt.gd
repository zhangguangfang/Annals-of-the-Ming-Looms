extends RefCounted

# 模型多为合并的 GLB，不能按节点分离墙与屋瓦。按世界高度裁切实体，
# 让原有的台基、梁架和屋面依次显露。竣工时原样归还每个表面的材质。
const CUTAWAY := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 pigment : source_color = vec4(1.0);
uniform sampler2D paint : source_color, hint_default_white;
uniform float course;
varying float elevation;
void vertex() {
	elevation = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	if (elevation > course) discard;
	ALBEDO = pigment.rgb * COLOR.rgb * texture(paint, UV).rgb;
	ROUGHNESS = 0.86;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
"""

static func start(root: Node3D, bid: String, width: int) -> void:
	var site := Site.new()
	site.name = "ConstructionSite"
	root.add_child(site)
	site.prepare(bid, width)
	site.advance(0.0)


static func progress(root: Node3D, ratio: float) -> void:
	var site := root.get_node_or_null("ConstructionSite") as Site
	if site:
		site.advance(clampf(ratio, 0.0, 1.0))


static func cancel(root: Node3D) -> void:
	var site := root.get_node_or_null("ConstructionSite") as Site
	if site:
		site.restore()
		root.remove_child(site)
		site.queue_free()


static func finish(root: Node3D) -> void:
	var site := root.get_node_or_null("ConstructionSite") as Site
	if site:
		site.inaugurate()


class Site extends Node3D:
	const FIR := Color("b87c40")
	const BEAM := Color("784326")
	const BINDING := Color("e4bb73")
	const RED := Color("c13923")
	const JADE := Color("236f66")
	const HOMES := ["residence", "house_i", "house_l", "village_house"]
	const WATER := ["plain_canal", "scenic_canal", "river_dock", "bridge"]

	static var timber: BoxMesh
	static var clip: Shader
	var radius: float
	var height: float
	var source: Node3D
	var originals: Dictionary = {}
	var cut_materials: Array[ShaderMaterial] = []
	var staging: MultiMeshInstance3D
	var frame: MultiMeshInstance3D
	var rig: MultiMeshInstance3D
	var bundle: MultiMeshInstance3D
	var rope: MultiMeshInstance3D
	var worker: MultiMeshInstance3D
	var hammer: MultiMeshInstance3D
	var aquatic: bool
	var house: bool
	var accent: Color
	var pieces: Array[Transform3D] = []
	var paints: Array[Color] = []


	func prepare(bid: String, width: int) -> void:
		if not timber:
			timber = BoxMesh.new()
			var wood := StandardMaterial3D.new()
			wood.vertex_color_use_as_albedo = true
			timber.material = wood
			clip = Shader.new()
			clip.code = CUTAWAY
		radius = width * 3.5 - 0.4
		aquatic = bid in WATER
		house = bid in HOMES
		accent = JADE if aquatic else (Color("ba6b23") if house else RED)
		_bind_model()
		_build_scaffold(width)
		_build_rig()
		_build_carpenter()


	func _bind_model() -> void:
		originals.clear()
		cut_materials.clear()
		source = get_parent().get_child(0) as Node3D
		height = 0.35
		if source == self or source == null:
			return
		var coatings := {}
		var parts := source.find_children("*", "MeshInstance3D", true, false)
		if source is MeshInstance3D:
			parts.append(source)
		for part: MeshInstance3D in parts:
			if not part.mesh:
				continue
			var bounds := part.global_transform * part.get_aabb()
			height = maxf(height, bounds.end.y - global_position.y)
			var surfaces := []
			for idx in part.mesh.get_surface_count():
				var material := part.get_active_material(idx) as StandardMaterial3D
				surfaces.append(part.get_surface_override_material(idx))
				if not coatings.has(material):
					var cut := ShaderMaterial.new()
					cut.shader = clip
					if material:
						cut.set_shader_parameter("pigment", material.albedo_color)
						if material.albedo_texture:
							cut.set_shader_parameter("paint", material.albedo_texture)
					coatings[material] = cut
					cut_materials.append(cut)
				part.set_surface_override_material(idx, coatings[material])
			originals[part] = surfaces


	# 将同一组木构合批，支架和绳结不各自占用 draw call。
	func _piece(pos: Vector3, size: Vector3, color: Color, angle := 0.0) -> void:
		pieces.append(Transform3D(Basis(Vector3.BACK, angle).scaled_local(size), pos))
		paints.append(color)


	func _batch() -> MultiMeshInstance3D:
		var node := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = timber
		mm.instance_count = pieces.size()
		for i in pieces.size():
			mm.set_instance_transform(i, pieces[i])
			mm.set_instance_color(i, paints[i])
		pieces.clear()
		paints.clear()
		node.multimesh = mm
		add_child(node)
		return node


	func _build_scaffold(width: int) -> void:
		var h := 1.05 if aquatic else maxf(2.0, height * 0.72)
		var segments := width * 2
		var span := 2.0 * radius / segments
		for side in [-1, 1]:
			var z: float = side * radius
			for i in range(segments + 1):
				var x := -radius + i * span
				_piece(Vector3(x, h/2, z), Vector3(0.14, h, 0.14), FIR)
				_piece(Vector3(x, h-0.17, z), Vector3(0.2, 0.18, 0.2), BINDING)
				if i < segments:
					var rise := minf(h*0.82, 3.0)
					_piece(Vector3(x+span/2, h*0.5, z), Vector3(Vector2(span, rise).length(), 0.09, 0.08), BEAM, atan2(rise, span) * (-1 if i%2 else 1))
			_piece(Vector3(0, h-0.2, z), Vector3(radius*2+0.4, 0.15, 0.16), BEAM)
			_piece(Vector3(z, h-0.2, 0), Vector3(0.15, 0.15, radius*2+0.4), BEAM)
			_piece(Vector3(0, 0.24, z), Vector3(radius*2, 0.14, 0.15), FIR)
		frame = _batch()
		if aquatic:
			# 两岸木桩和可拆踏板，给河心留出水面。
			for side in [-1, 1]:
				for z in [-0.75, 0.0, 0.75]:
					_piece(Vector3(side*radius*0.68, 0.48, z*radius), Vector3(0.24, 0.96, 0.24), BEAM)
				_piece(Vector3(side*radius*0.68, 0.88, 0), Vector3(0.6, 0.14, 1.76*radius), FIR)
		elif house:
			# 宅院木作先立前后两榀人字架，再安脊檩。
			for z in [-0.59*radius, 0.59*radius]:
				for side in [-1, 1]:
					_piece(Vector3(side*radius*0.65, 0.48*h, z), Vector3(0.19, 0.96*h, 0.19), BEAM)
					_piece(Vector3(side*radius*0.32, h+0.4, z), Vector3(radius*0.83, 0.17, 0.19), FIR, -side*0.46)
			_piece(Vector3(0, h+0.85, 0), Vector3(0.22, 0.22, 1.42*radius), BEAM)
		else:
			# 作坊备料，按层错缝码放砖石、木料。
			for row in 3:
				_piece(Vector3(radius*0.5, 0.34+row*0.23, 0), Vector3(0.64, 0.2, 3.1), FIR if row!=1 else BEAM)
				for col in 4:
					var x := -radius*0.5+(col-1.5)*0.6+(row%2)*0.2
					_piece(Vector3(x, 0.34+row*0.21, -radius*0.6), Vector3(0.56, 0.19, 0.52), Color("928274"))
		staging = _batch()


	func _build_rig() -> void:
		var lift := 2.3 if aquatic else height + 0.25
		_piece(Vector3(0, lift/2, 0), Vector3(0.2, lift, 0.2), BEAM)
		_piece(Vector3(0.84, lift-0.2, 0), Vector3(2.52, 0.19, 0.18), FIR)
		_piece(Vector3(0.62, lift-0.82, 0), Vector3(1.76, 0.12, 0.15), BEAM, PI/4)
		_piece(Vector3(1.86, lift-0.21, 0), Vector3(0.22, 0.33, 0.24), BINDING)
		_piece(Vector3(-0.29, lift-0.6, 0), Vector3(0.36, 0.72, 0.12), accent)
		rig = _batch()
		rig.position = Vector3(-radius+0.23, 0.0, radius-0.5)
		_piece(Vector3(0, -0.5, 0), Vector3(0.055, 1, 0.055), BINDING)
		rope = _batch()
		rope.position = rig.position + Vector3(1.86, lift-0.2, 0)
		if house:
			_piece(Vector3.ZERO, Vector3(2.84, 0.25, 0.24), FIR)
			_piece(Vector3(0, -0.14, 0), Vector3(0.27, 0.55, 0.3), RED)
		elif aquatic:
			_piece(Vector3.ZERO, Vector3(0.88, 0.44, 0.57), Color("938373"))
		else:
			_piece(Vector3.ZERO, Vector3(1.2, 0.69, 0.65), FIR)
			for x in [-0.38, 0.38]:
				_piece(Vector3(x, 0, 0), Vector3(0.13, 0.76, 0.72), BEAM)
		bundle = _batch()


	func _build_carpenter() -> void:
		_piece(Vector3(0, -0.08, 0), Vector3(2.52, 0.16, 0.64), FIR)
		for x in [-0.14, 0.14]:
			_piece(Vector3(x, 0.2, 0), Vector3(0.17, 0.43, 0.24), Color("34434b"))
		_piece(Vector3(0, 0.58, 0), Vector3(0.5, 0.56, 0.36), accent)
		_piece(Vector3(0, 0.92, 0), Vector3(0.35, 0.33, 0.34), Color("e6ae79"))
		_piece(Vector3(0, 1.1, 0), Vector3(0.69, 0.09, 0.63), BINDING)
		_piece(Vector3(0, 1.2, 0), Vector3(0.4, 0.14, 0.38), FIR)
		worker = _batch()
		_piece(Vector3(0.18, 0, 0), Vector3(0.42, 0.18, 0.18), accent)
		_piece(Vector3(0.58, 0, 0), Vector3(0.45, 0.09, 0.1), BEAM)
		_piece(Vector3(0.76, 0, 0), Vector3(0.23, 0.38, 0.25), Color("485254"))
		hammer = _batch()


	func advance(t: float) -> void:
		# 河道接壤时游戏会更换连接模型，施工进度仍连续。
		if not is_instance_valid(source) or source != get_parent().get_child(0):
			_bind_model()
		var top := lerpf(minf(0.19, height*0.13), height+0.05, smoothstep(0.06, 0.99, t))
		for material in cut_materials:
			material.set_shader_parameter("course", global_position.y+top)
		frame.scale.y = 0.15 + 0.85 * smoothstep(0.0, 0.25, t)
		frame.visible = t < 0.96
		staging.visible = t < (0.74 if house else (0.84 if aquatic else 0.38))
		if house:
			staging.scale.y = 0.12 + 0.88*smoothstep(0.09, 0.54, t)
		var cycle := t * (9 if aquatic else (4 if house else 6))
		var load_phase := fmod(cycle, 1.0)
		var travel := smoothstep(0.0, 0.72, load_phase)*(1.0-smoothstep(0.8, 1.0, load_phase))
		var raised := travel * minf(rope.position.y-0.54, top+0.76)
		bundle.position = rope.position
		bundle.position.y = 0.64 + raised
		bundle.rotation.z = sin(cycle*TAU)*0.12
		rope.scale.y = maxf(0.04, rope.position.y-bundle.position.y)
		bundle.visible = load_phase < 0.8 and t < 0.92
		rope.visible = t < 0.92
		rig.visible = t < 0.92
		var deck := clampf(top-0.25, 0.35, 0.95 if aquatic else height*0.69)
		worker.position = Vector3(radius-1.3, deck, radius-0.23)
		hammer.position = worker.position + Vector3(0.14, 0.73, 0)
		hammer.rotation.z = lerpf(-0.78, 1.18, absf(sin(t * PI * (26 if aquatic else 36))))
		worker.visible = t < 0.96
		hammer.visible = worker.visible


	func restore() -> void:
		for part in originals:
			if not is_instance_valid(part):
				continue
			var materials: Array = originals[part]
			for idx in materials.size():
				part.set_surface_override_material(idx, materials[idx])
		cut_materials.clear()
		originals.clear()


	func inaugurate() -> void:
		restore()
		for accessory in get_children():
			accessory.hide()
			accessory.queue_free()
		name = "Inauguration"
		# 上梁撒彩：从屋脊向四周抛出红、金纸片，随重力翻落。
		for i in 36:
			_piece(Vector3.ZERO, Vector3.ONE, [RED, BINDING, Color("ffd455")][i%3])
		var confetti := _batch()
		confetti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tween := create_tween()
		tween.tween_method(_scatter.bind(confetti.multimesh), 0.0, 1.0, 1.35)
		tween.tween_callback(queue_free)


	func _scatter(t: float, mm: MultiMesh) -> void:
		for i in mm.instance_count:
			var a := i*2.4
			var dist := radius * (0.18 + t * (0.95 + 0.12 * (i%4)))
			var y := height*0.89 + (6.8 + (i%5)*0.8)*t - 11.4*t*t
			var pos := Vector3(cos(a)*dist, y, sin(a)*dist)
			var size := Vector3(0.19, 0.36, 0.05)*(1.0-smoothstep(0.55, 1.0, t))
			var basis := Basis(Vector3.UP, a+t*8).rotated(Vector3.RIGHT, a+t*14)
			mm.set_instance_transform(i, Transform3D(basis.scaled_local(size), pos))
