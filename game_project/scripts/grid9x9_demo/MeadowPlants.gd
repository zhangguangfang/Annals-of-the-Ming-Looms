extends Node3D

# 一个地块只占遮罩的一个像素，施工和拆除时不重新散布草木。
const HERBS := preload("res://assets/songting/meadow_grasses.glb")
const SWAY := preload("res://scripts/grid9x9_demo/MeadowSway.gdshader")

var clearings: Image
var mask: ImageTexture


func plant(side: int, cell_size: float) -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	clearings = Image.create_empty(side, side, false, Image.FORMAT_R8)
	mask = ImageTexture.create_from_image(clearings)
	var material := ShaderMaterial.new()
	material.shader = SWAY
	material.set_shader_parameter("clearings", mask)
	var herbs := HERBS.instantiate()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1409
	var patches := FastNoiseLite.new()
	patches.seed = 1424
	patches.frequency = 0.28
	patches.fractal_octaves = 2
	var counts := {"Rush": 212, "Clover": 48, "Daisy": 4, "GoldenSeed": 5}
	for species: String in counts:
		var source := herbs.find_child(species, true, false) as MeshInstance3D
		var flowers: bool = species in ["Daisy", "GoldenSeed"]
		var count: int = counts[species]
		var samples: Array[Transform3D] = []
		var data: Array[Color] = []
		for x in side:
			for z in side:
				var uv := (Vector2(x, z) + Vector2.ONE * 0.5) / side
				var center := (uv - Vector2.ONE * 0.5) * side * cell_size
				for i in count:
					var point := center + Vector2(rng.randf() - 0.5, rng.randf() - 0.5) * (cell_size - 0.65)
					var density := patches.get_noise_2dv(point)
					if flowers and density < 0.16:
						continue
					if rng.randf() > 0.46 + density * 1.45:
						continue
					var scale_factor := rng.randf_range(0.48, 1.05) + density * 0.27
					var tint := rng.randf_range(0.83, 1.17)
					if flowers:
						scale_factor = rng.randf_range(0.68, 1.04)
						tint = 1.15
					var rotation_y := Basis(Vector3.UP, rng.randf() * TAU)
					samples.append(Transform3D(rotation_y.scaled(Vector3.ONE * scale_factor), Vector3(point.x, 0.006, point.y)))
					data.append(Color(uv.x, uv.y, tint, 1.0 if flowers else 0.0))
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = source.mesh
		batch.instance_count = samples.size()
		for i in samples.size():
			batch.set_instance_transform(i, samples[i])
			batch.set_instance_custom_data(i, data[i])
		var stand := MultiMeshInstance3D.new()
		stand.name = species
		stand.multimesh = batch
		stand.material_override = material
		stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(stand)
	herbs.free()


func sync(occupied: Dictionary) -> void:
	clearings.fill(Color.BLACK)
	for tile: Vector2i in occupied:
		clearings.set_pixelv(tile, Color.WHITE)
	mask.update(clearings)
