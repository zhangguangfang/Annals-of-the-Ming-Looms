extends MultiMeshInstance3D

# 奠基时光点沿地基向内汇聚，竣工时从檐角向上散开。整场仪式只用一个批次。
var kind: String
var finished: bool
var radius: float
var roof: float


static func play(root: Node3D, spec: Dictionary, complete: bool) -> void:
	var effect := new()
	effect.name = "LandmarkFinish" if complete else "LandmarkStart"
	effect.kind = spec.id
	effect.finished = complete
	effect.radius = spec.width * 3.5
	effect.roof = root.get_node("ConstructionSite").height
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(effect)
	effect._begin(spec.color)


func _begin(tint: Color) -> void:
	var silk := StandardMaterial3D.new()
	silk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	silk.vertex_color_use_as_albedo = true
	var jewel := SphereMesh.new()
	jewel.radial_segments = 6
	jewel.rings = 3
	jewel.material = silk
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = jewel
	multimesh.instance_count = 112 if finished else 64
	for i in multimesh.instance_count:
		multimesh.set_instance_color(i, tint.lerp(Color("fff4be"), (i % 5) * 0.21))
	_animate(0.0)
	var tween := create_tween()
	tween.tween_method(_animate, 0.0, 1.0, 2.55 if finished else 1.35)
	tween.tween_callback(queue_free)


func _animate(t: float) -> void:
	for i in multimesh.instance_count:
		var u := clampf((t - 0.025 * (i % 7)) / 0.85, 0.0, 1.0)
		var phase := TAU * i / multimesh.instance_count
		var a := phase + (u if finished else -u)
		var dist := radius * (0.55 + 0.55*u if finished else 1.2 - 0.62*u)
		var y := 0.35 + (roof * 0.86 if finished else 0.0)
		var size := Vector3(0.24, 0.36, 0.24)
		var tilt := 0.0
		match kind:
			"pagoda": # 两股檐铃光绕塔而上
				a = PI * (i % 2) + phase * 2.0 + u * TAU
				dist *= 0.72
				y = 0.4 + (phase / TAU * 0.62 + u * 0.62) * (roof if finished else 5.0)
			"garden": # 花雨翻飞
				y += sin(PI*u) * (4.0 + i % 6) + sin(phase*7.0)
				dist *= 0.45 + 0.13*(i % 6)
				tilt = phase + 7.0*u
				size = Vector3(0.4, 0.32, 0.09)
			"temple": # 杏坛金光分列
				a = snappedf(phase, PI / 8.0)
				y += u * (3.0 + i % 7)
				size = Vector3(0.19, 0.66, 0.19)
			"city_god": # 鼓点激起两轮穗火
				dist *= 1.0 if i % 2 == 0 else 0.73
				y += sin(PI*u) * (3.0 if i % 2 == 0 else 6.0)
				tilt = u * PI
				size = Vector3(0.24, 0.57, 0.24)
		var basis := Basis(Vector3.UP, -a).rotated(Vector3.BACK, tilt)
		var pos := Vector3(cos(a)*dist, y, sin(a)*dist)
		multimesh.set_instance_transform(i, Transform3D(basis.scaled_local(size * sin(PI*u)), pos))
