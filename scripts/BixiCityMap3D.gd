extends Node3D
class_name BixiCityMap3D
## 《负岳》第二张地图：神兽背上九宫格精细 3D 城建地图
## - 整合 3.6x 巨岳尺度动态呼吸赑屃（含 4K 石雕贴图与西方云雾中半隐半现威严龙首）
## - 九宫无缝过渡山背地形 + 四角神话奇观（天山天池、昆仑仙宫、不周山、流沙河）
## - 中央可随城邦繁荣度三阶动态拔高的通天【负岳】圣碑
## - 最大化突出精细 3D 营城建筑（白浮水车、云笺书院、鱼灯酒楼）：支持最大缩放直视室内书斋/酒肆宴席，最小缩放锁定约 1/3 九宫区域（并提供全景检视开关）
## - 三关神兽身下边缘远景实时切换（山下连绵草原 / 高空璀璨星空与火烧云 / 遍地黄沙大漠与雪山）

signal back_to_world_map_requested

const BAIFU_SCENE := preload("res://Fuyue_City/Baifu.tscn")
const YUNJIAN_SCENE := preload("res://Fuyue_City/Yunjian.tscn")
const YUDENG_SCENE := preload("res://Fuyue_City/Yudeng.tscn")

# 严格遵循 PDF 缩放约束：
# 最大缩放（DIST_MIN = 16.5m）：清晰看进 12m×12m 3D 建筑敞轩讲堂与二楼宴席内部！
# 最小常规游玩缩放（DIST_PLAY_MAX = 72.0m）：视野跨度约 64m，恰好全视约 1/3 个九格地图区域，绝不过小！
# 另设开发者/审图全景鸟瞰开关（DIST_PANORAMA = 188.0m）方便一键验收九宫全貌与三关边缘高低差。
const DIST_MIN := 16.0
const DIST_PLAY_MAX := 72.0
const DIST_PANORAMA := 195.0

var current_stage := 1
var stele_tier := 1
var night_mode := false
var panorama_unlocked := false
var selected_build_type := "Yunjian"

var camera: Camera3D
var cam_target := Vector3(0.0, 12.5, 22.0)
var cam_dist := 54.0
var cam_azimuth := deg_to_rad(28.0)
var cam_elevation := deg_to_rad(30.0)

var world_env: WorldEnvironment
var env: Environment
var sun_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var rim_light: DirectionalLight3D

var bixi_root: Node3D
var terrain_root: Node3D
var stele_root: Node3D
var stele_t1: Node3D
var stele_t2: Node3D
var stele_t3: Node3D

var outer_s1: Node3D
var outer_s2: Node3D
var outer_s3: Node3D

var zone_buildings: Dictionary = { "N": [], "S": [], "E": [], "W": [] }
var all_buildings: Array[Node3D] = []
var zone_locks: Dictionary = {} # "E", "W" 未解锁柔和云封节点
var open_plots: Array[Dictionary] = []
var plot_markers: Array[MeshInstance3D] = []

var hud_layer: CanvasLayer
var stage_label: Label
var zoom_label: Label
var stele_label: Label
var night_btn: Button
var pano_btn: Button
var build_btns: Dictionary = {}

var sfx_raise: AudioStreamPlayer
var sfx_build: AudioStreamPlayer


func _ready() -> void:
	_setup_audio()
	_setup_environment_and_lights()
	_setup_camera()
	_load_3d_map_layers()
	_populate_3d_buildings_and_plots()
	_build_hud()
	apply_stage(1)
	_focus_preset("min_third")


func _setup_audio() -> void:
	sfx_raise = AudioStreamPlayer.new()
	sfx_raise.stream = load("res://Fuyue_Audio/Raise.ogg")
	sfx_raise.volume_db = -4.0
	add_child(sfx_raise)

	sfx_build = AudioStreamPlayer.new()
	sfx_build.stream = load("res://Fuyue_Audio/Answer.ogg")
	sfx_build.volume_db = -5.0
	add_child(sfx_build)


func _setup_environment_and_lights() -> void:
	world_env = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 240.0
	sun_light.shadow_bias = 0.04
	sun_light.shadow_normal_bias = 1.4
	add_child(sun_light)
	sun_light.position = Vector3(-85.0, 115.0, 75.0)
	sun_light.look_at(Vector3.ZERO)

	fill_light = DirectionalLight3D.new()
	add_child(fill_light)
	fill_light.position = Vector3(70.0, 65.0, -90.0)
	fill_light.look_at(Vector3.ZERO)

	rim_light = DirectionalLight3D.new()
	add_child(rim_light)
	rim_light.position = Vector3(-120.0, 42.0, -40.0)
	rim_light.look_at(Vector3.ZERO)


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 38.0
	camera.near = 0.35
	camera.far = 1400.0
	camera.current = true
	add_child(camera)


func _ensure_vertex_colors_visible(root: Node) -> void:
	"""确保 Blender 导出的 COLOR_0 顶点色在 Godot GL Compatibility 渲染器中完整呈现"""
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if not mi or not mi.mesh:
			continue
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var has_vcol: bool = arrays.size() > Mesh.ARRAY_COLOR and arrays[Mesh.ARRAY_COLOR] != null and arrays[Mesh.ARRAY_COLOR].size() > 0
			if not has_vcol:
				continue
			var mat := mi.get_active_material(s)
			if mat is BaseMaterial3D:
				var dup := mat.duplicate() as BaseMaterial3D
				dup.vertex_color_use_as_albedo = true
				dup.vertex_color_is_srgb = true
				mi.set_surface_override_material(s, dup)


func _load_3d_map_layers() -> void:
	# 1. 3.6x 巨岳尺度呼吸神兽（含 4K 石雕纹理，隐藏平坦旧动甲，露出四周缘甲石鳞与西方威严龙首）
	var bixi_ps := load("res://Fuyue_EmptyShell/Bixi-Animated.glb") as PackedScene
	if bixi_ps:
		bixi_root = bixi_ps.instantiate() as Node3D
		bixi_root.name = "BixiColossalTitan"
		bixi_root.scale = Vector3(3.6, 3.6, 3.6)
		bixi_root.position = Vector3(0.0, -2.2, 0.0)
		add_child(bixi_root)
		for i in range(1, 14):
			var sc := bixi_root.find_child("Scute_%02d" % i, true, false) as Node3D
			if sc:
				sc.visible = false
		var anim := bixi_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if anim:
			var idle_key := "Idle-loop" if anim.has_animation("Idle-loop") else ("Idle" if anim.has_animation("Idle") else "")
			if idle_key != "":
				var dup_anim := anim.get_animation(idle_key).duplicate() as Animation
				dup_anim.loop_mode = Animation.LOOP_LINEAR
				var lib := AnimationLibrary.new()
				lib.add_animation(&"Breath", dup_anim)
				anim.add_animation_library(&"Map", lib)
				anim.speed_scale = 0.65
				anim.play(&"Map/Breath")

	# 2. 九宫无缝山背地形 + 街巷清渠石桥 + 四角神话奇观 + 西方龙首云障
	var ter_ps := load("res://exports/Fuyue_NineZones_Terrain_Wonders.glb") as PackedScene
	if ter_ps:
		terrain_root = ter_ps.instantiate() as Node3D
		terrain_root.name = "NineZonesTerrainAndWonders"
		add_child(terrain_root)
		_ensure_vertex_colors_visible(terrain_root)

	# 3. 中央三阶可生长通天【负岳】石碑
	var st_ps := load("res://exports/Fuyue_Central_Stele_Tiers.glb") as PackedScene
	if st_ps:
		stele_root = st_ps.instantiate() as Node3D
		stele_root.name = "CentralToweringStele"
		add_child(stele_root)
		_ensure_vertex_colors_visible(stele_root)
		stele_t1 = stele_root.find_child("Stele_Tier1_Core", true, false) as Node3D
		stele_t2 = stele_root.find_child("Stele_Tier2_Prosperity", true, false) as Node3D
		stele_t3 = stele_root.find_child("Stele_Tier3_HeavenCrown", true, false) as Node3D

	# 4. 三关神兽身下边缘远景世界
	var s1_ps := load("res://exports/Fuyue_Outer_Stage1_Grassland.glb") as PackedScene
	if s1_ps:
		outer_s1 = s1_ps.instantiate() as Node3D
		add_child(outer_s1)
		_ensure_vertex_colors_visible(outer_s1)

	var s2_ps := load("res://exports/Fuyue_Outer_Stage2_HighSky.glb") as PackedScene
	if s2_ps:
		outer_s2 = s2_ps.instantiate() as Node3D
		add_child(outer_s2)
		_ensure_vertex_colors_visible(outer_s2)

	var s3_ps := load("res://exports/Fuyue_Outer_Stage3_DesertSnow.glb") as PackedScene
	if s3_ps:
		outer_s3 = s3_ps.instantiate() as Node3D
		add_child(outer_s3)
		_ensure_vertex_colors_visible(outer_s3)

	# 5. 东区与西区未解锁时的柔和祥云薄雾封界（不立生硬高墙，解锁时云开雾散平滑过渡）
	zone_locks["E"] = _make_unlock_cloud_veil(Vector3(50.0, 13.5, 0.0), Color(0.96, 0.88, 0.72, 0.42))
	zone_locks["W"] = _make_unlock_cloud_veil(Vector3(-50.0, 13.5, 0.0), Color(0.88, 0.93, 0.98, 0.42))


func _make_unlock_cloud_veil(center: Vector3, tint: Color) -> Node3D:
	var holder := Node3D.new()
	holder.position = center
	add_child(holder)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = tint
	mat.roughness = 0.95
	mat.emission_enabled = true
	mat.emission = Color(tint.r, tint.g, tint.b) * 0.25
	var offsets := [
		Vector3(0, 0, 0), Vector3(-8, 1.2, -10), Vector3(9, 0.8, 10),
		Vector3(-7, 1.0, 11), Vector3(8, 1.4, -11)
	]
	for off in offsets:
		var mi := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 12.5
		sp.height = 6.2
		mi.mesh = sp
		mi.material_override = mat
		mi.position = off
		holder.add_child(mi)
	return holder


func _spawn_city_building(kind: String, pos_godot: Vector3, rot_y_deg: float, zone_key: String) -> Node3D:
	var ps: PackedScene = YUNJIAN_SCENE
	if kind == "Baifu":
		ps = BAIFU_SCENE
	elif kind == "Yudeng":
		ps = YUDENG_SCENE
	var inst := ps.instantiate() as Node3D
	inst.position = pos_godot
	inst.rotation.y = deg_to_rad(rot_y_deg)
	add_child(inst)
	inst.set_active(true)
	inst.set_inhabitants(true)
	if kind == "Yudeng":
		inst.set_festival(true)
	inst.set_illumination(0.95 if night_mode else 0.28, night_mode)
	zone_buildings[zone_key].append(inst)
	all_buildings.append(inst)
	return inst


func _populate_3d_buildings_and_plots() -> void:
	# Blender (x, y, z) -> Godot (x, z, -y)；+Z_godot 为南向主视角正面！
	# 1. 北区（第一关开放 · 白浮翠甸）：云笺书院 + 白浮水车
	_spawn_city_building("Yunjian", Vector3(-14.5, 11.12, -35.5), -12.0, "N")
	_spawn_city_building("Baifu", Vector3(14.5, 11.08, -35.2), 15.0, "N")

	# 2. 南区（第一关开放 · 昌平芳洲）：鱼灯酒楼（临水街）+ 白浮水车
	_spawn_city_building("Yudeng", Vector3(-14.5, 11.10, 34.8), 18.0, "S")
	_spawn_city_building("Baifu", Vector3(14.8, 11.08, 34.6), -22.0, "S")

	# 3. 东区（第二关解锁 · 鸣沙绿洲）：绿洲水车 + 沙洲鱼灯酒肆
	_spawn_city_building("Baifu", Vector3(48.0, 11.12, -13.2), -35.0, "E")
	_spawn_city_building("Yudeng", Vector3(48.0, 11.12, 13.5), -18.0, "E")

	# 4. 西区（第三关解锁 · 苍雪琼台）：雪松书院 + 暖灯瑞雪酒楼
	_spawn_city_building("Yunjian", Vector3(-48.0, 11.12, -13.5), 22.0, "W")
	_spawn_city_building("Yudeng", Vector3(-48.0, 11.12, 13.5), 28.0, "W")

	# 5. 可供玩家继续交互扩建的 6 处空置标准青石地块（点击按钮即可现场加盖 3D 建筑并推动石碑长高！）
	var raw_plots := [
		{ "zone": "N", "pos": Vector3(-28.0, 11.05, -21.5), "rot": 8.0, "built": false },
		{ "zone": "N", "pos": Vector3(28.0, 11.05, -21.5), "rot": -8.0, "built": false },
		{ "zone": "S", "pos": Vector3(-28.0, 11.05, 20.5), "rot": 12.0, "built": false },
		{ "zone": "S", "pos": Vector3(28.0, 11.05, 20.5), "rot": -12.0, "built": false },
		{ "zone": "E", "pos": Vector3(63.5, 11.12, 0.0), "rot": -25.0, "built": false },
		{ "zone": "W", "pos": Vector3(-63.5, 11.12, 0.0), "rot": 25.0, "built": false },
	]
	var marker_mat := StandardMaterial3D.new()
	marker_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	marker_mat.albedo_color = Color(0.95, 0.78, 0.36, 0.32)
	marker_mat.emission_enabled = true
	marker_mat.emission = Color(0.95, 0.74, 0.28) * 0.45

	for p in raw_plots:
		open_plots.append(p)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(10.6, 0.14, 10.6)
		mi.mesh = bm
		mi.material_override = marker_mat
		mi.position = (p["pos"] as Vector3) + Vector3(0, 0.12, 0)
		add_child(mi)
		plot_markers.append(mi)


func apply_stage(stage_id: int) -> void:
	current_stage = clampi(stage_id, 1, 4)
	var unlock_e := current_stage >= 2
	var unlock_w := current_stage >= 3

	if outer_s1:
		outer_s1.visible = (current_stage == 1 or current_stage == 4)
	if outer_s2:
		outer_s2.visible = (current_stage == 2)
	if outer_s3:
		outer_s3.visible = (current_stage == 3)

	if zone_locks.has("E"):
		zone_locks["E"].visible = not unlock_e
	if zone_locks.has("W"):
		zone_locks["W"].visible = not unlock_w

	for b in zone_buildings["E"]:
		b.visible = unlock_e
	for b in zone_buildings["W"]:
		b.visible = unlock_w

	for i in open_plots.size():
		var zk := String(open_plots[i]["zone"])
		var z_open := (zk in ["N", "S"]) or (zk == "E" and unlock_e) or (zk == "W" and unlock_w)
		plot_markers[i].visible = z_open and not bool(open_plots[i]["built"])

	# 石碑随关卡与繁荣度自动进阶高度
	var target_tier := mini(3, current_stage)
	set_stele_tier(target_tier, true)
	_update_stage_lighting()
	_refresh_hud()


func set_stele_tier(tier: int, animate_rise: bool = true) -> void:
	stele_tier = clampi(tier, 1, 3)
	if stele_t1:
		# 随着石碑晋升，主碑身亦有挺拔抬升感
		var lift_y: float = [0.0, 1.4, 3.0][stele_tier - 1]
		if animate_rise and is_inside_tree():
			create_tween().tween_property(stele_t1, "position:y", 12.45 + lift_y, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			stele_t1.position.y = 12.45 + lift_y

	if stele_t2:
		stele_t2.visible = stele_tier >= 2
		if stele_tier >= 2 and animate_rise and is_inside_tree():
			stele_t2.scale = Vector3(0.86, 0.65, 0.86)
			create_tween().tween_property(stele_t2, "scale", Vector3.ONE, 0.68).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if stele_t3:
		stele_t3.visible = stele_tier >= 3
		if stele_tier >= 3 and animate_rise and is_inside_tree():
			stele_t3.scale = Vector3(0.82, 0.55, 0.82)
			create_tween().tween_property(stele_t3, "scale", Vector3.ONE, 0.82).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refresh_hud()


func build_on_next_open_plot() -> void:
	var unlock_e := current_stage >= 2
	var unlock_w := current_stage >= 3
	for i in open_plots.size():
		var p: Dictionary = open_plots[i]
		if bool(p["built"]):
			continue
		var zk := String(p["zone"])
		var z_open := (zk in ["N", "S"]) or (zk == "E" and unlock_e) or (zk == "W" and unlock_w)
		if not z_open:
			continue
		p["built"] = true
		plot_markers[i].visible = false
		var b := _spawn_city_building(selected_build_type, p["pos"], float(p["rot"]), zk)
		b.scale = Vector3(0.2, 0.2, 0.2)
		create_tween().tween_property(b, "scale", Vector3.ONE, 0.52).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		sfx_build.play()
		# 平滑移镜欣赏新建的 3D 建筑建模细节！
		var tw := create_tween().set_parallel(true)
		tw.tween_property(self, "cam_target", (p["pos"] as Vector3) + Vector3(0, 2.8, 0), 0.65).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(self, "cam_dist", 26.0, 0.65).set_trans(Tween.TRANS_CUBIC)
		# 经营建设达标自动晋升中央通天石碑高度！
		var built_cnt := 0
		for item in open_plots:
			if bool(item["built"]):
				built_cnt += 1
		if built_cnt >= 2 and stele_tier < 2:
			sfx_raise.play()
			set_stele_tier(2, true)
		elif built_cnt >= 4 and stele_tier < 3:
			sfx_raise.play()
			set_stele_tier(3, true)
		_refresh_hud()
		return


func _update_stage_lighting() -> void:
	if night_mode:
		env.background_color = Color(0.07, 0.10, 0.18)
		env.ambient_light_color = Color("9cb8e2")
		env.ambient_light_energy = 0.52
		sun_light.light_color = Color("b6d0f2")
		sun_light.light_energy = 0.62
		fill_light.light_color = Color("7fa6d8")
		fill_light.light_energy = 0.28
		rim_light.light_color = Color("ffb066")
		rim_light.light_energy = 0.55
	else:
		match current_stage:
			1, 4: # 苍原春昼：清朗天青与温润暖阳，最衬青绿建筑飞檐
				env.background_color = Color(0.44, 0.58, 0.70)
				env.ambient_light_color = Color("cde0f2")
				env.ambient_light_energy = 0.62
				sun_light.light_color = Color("ffe6c4")
				sun_light.light_energy = 1.38
				fill_light.light_color = Color("a6ceff")
				fill_light.light_energy = 0.45
				rim_light.light_color = Color("ffd099")
				rim_light.light_energy = 0.42
			2: # 九霄星汉与火烧云：深邃星蓝天穹 + 绚烂晚霞金橘主光
				env.background_color = Color(0.09, 0.11, 0.23)
				env.ambient_light_color = Color("d8b4c8")
				env.ambient_light_energy = 0.56
				sun_light.light_color = Color("ffb06a")
				sun_light.light_energy = 1.45
				fill_light.light_color = Color("7c96e6")
				fill_light.light_energy = 0.48
				rim_light.light_color = Color("ff6e42")
				rim_light.light_energy = 0.88
			3: # 瀚海大漠与雪山：高远晴空金沙暖阳 + 雪峰清冷反光
				env.background_color = Color(0.68, 0.58, 0.44)
				env.ambient_light_color = Color("ecdcc8")
				env.ambient_light_energy = 0.62
				sun_light.light_color = Color("ffdfb0")
				sun_light.light_energy = 1.52
				fill_light.light_color = Color("bfd9f5")
				fill_light.light_energy = 0.46
				rim_light.light_color = Color("ffbe73")
				rim_light.light_energy = 0.55

	var illum := 1.15 if (night_mode or current_stage == 2) else 0.28
	var use_lamps := night_mode or (current_stage == 2)
	for b in all_buildings:
		if b.has_method("set_illumination"):
			b.call("set_illumination", illum, use_lamps)


func _focus_preset(preset: String) -> void:
	match preset:
		"yunjian_inside": # 最大缩放直视【云笺书院】讲堂内部画卷、先生与庭院书案！
			cam_target = Vector3(-14.5, 13.6, -35.5)
			cam_dist = 17.2
			cam_azimuth = deg_to_rad(22.0)
			cam_elevation = deg_to_rad(21.0)
		"yudeng_inside": # 最大缩放直视【鱼灯酒楼】二楼宴饮、摇摆锦鲤灯与临水河埠！
			cam_target = Vector3(-14.5, 14.8, 34.8)
			cam_dist = 17.8
			cam_azimuth = deg_to_rad(24.0)
			cam_elevation = deg_to_rad(19.5)
		"baifu_wheel": # 近景欣赏【白浮水车】旋转巨轮与飞沫清渠
			cam_target = Vector3(14.5, 13.5, -35.2)
			cam_dist = 18.5
			cam_azimuth = deg_to_rad(-28.0)
			cam_elevation = deg_to_rad(23.0)
		"min_third": # PDF 最小常规缩放：全视约三分之一个九格地图区域
			cam_target = Vector3(0.0, 13.2, 18.0)
			cam_dist = 68.0
			cam_azimuth = deg_to_rad(28.0)
			cam_elevation = deg_to_rad(32.0)
		"stele": # 仰观中央通天【负岳】圣碑与四方飞檐碑亭
			cam_target = Vector3(0.0, 24.0, 0.0)
			cam_dist = 56.0
			cam_azimuth = deg_to_rad(36.0)
			cam_elevation = deg_to_rad(22.0)
		"dragon_head": # 往地图最西建设：望龙台直面云雾中半隐半现的神兽威严龙首！
			cam_target = Vector3(-86.0, 16.5, 0.0)
			cam_dist = 66.0
			cam_azimuth = deg_to_rad(54.0)
			cam_elevation = deg_to_rad(20.0)
		"panorama": # 全景鸟瞰检视（验收九宫全貌、陡峭龟背与三关身下世界高低差）
			panorama_unlocked = true
			if pano_btn:
				pano_btn.button_pressed = true
			cam_target = Vector3(-6.0, 10.0, 0.0)
			cam_dist = 178.0
			cam_azimuth = deg_to_rad(34.0)
			cam_elevation = deg_to_rad(34.0)
	_update_camera_transform()


func _max_allowed_dist() -> float:
	return DIST_PANORAMA if panorama_unlocked else DIST_PLAY_MAX


func _update_camera_transform() -> void:
	cam_dist = clampf(cam_dist, DIST_MIN, _max_allowed_dist())
	# 当拉近到最大缩放查看建筑内部时，自动压低最小仰角允许平视探入敞轩室内！
	var min_elev := deg_to_rad(13.0) if cam_dist < 28.0 else deg_to_rad(18.0)
	cam_elevation = clampf(cam_elevation, min_elev, deg_to_rad(68.0))
	cam_target.x = clampf(cam_target.x, -96.0, 82.0)
	cam_target.z = clampf(cam_target.z, -56.0, 56.0)
	cam_target.y = clampf(cam_target.y, 8.0, 38.0)

	var dir := Vector3(
		sin(cam_azimuth) * cos(cam_elevation),
		sin(cam_elevation),
		cos(cam_azimuth) * cos(cam_elevation)
	)
	camera.position = cam_target + dir * cam_dist
	camera.look_at(cam_target)

	# 近景自动保证高精度室内人物细节，超远鸟瞰可平滑保持流畅
	var use_far_lod := cam_dist > 145.0
	for b in all_buildings:
		if b.has_method("set_town_detail"):
			b.call("set_town_detail", use_far_lod)

	if zoom_label:
		var ratio_txt := "建筑室内特写" if cam_dist <= 24.0 else ("街坊近景" if cam_dist <= 48.0 else ("约 1/3 九宫区域（最小常规缩放）" if cam_dist <= DIST_PLAY_MAX + 0.5 else "九宫全景审图模式"))
		zoom_label.text = "视距 %.0fm · %s" % [cam_dist, ratio_txt]


func _process(delta: float) -> void:
	# 键盘 WASD 平滑漫游拉动视角，Q/E 旋转观察地图不同侧面与建筑立面
	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move.x += 1.0

	var changed := false
	if move.length_squared() > 0.01:
		move = move.normalized()
		var fwd := Vector3(-sin(cam_azimuth), 0.0, -cos(cam_azimuth))
		var right := Vector3(cos(cam_azimuth), 0.0, -sin(cam_azimuth))
		var spd := clampf(cam_dist * 0.85, 18.0, 95.0) * delta
		cam_target += (right * move.x - fwd * move.y) * spd
		changed = true

	if Input.is_key_pressed(KEY_Q):
		cam_azimuth -= 1.15 * delta
		changed = true
	if Input.is_key_pressed(KEY_E):
		cam_azimuth += 1.15 * delta
		changed = true

	if changed:
		_update_camera_transform()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist /= 1.12
			_update_camera_transform()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist *= 1.12
			_update_camera_transform()
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			cam_azimuth = fposmod(cam_azimuth - event.relative.x * 0.0065, TAU)
			cam_elevation += event.relative.y * 0.0055
			_update_camera_transform()
		elif event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			var pan_scale := cam_dist * 0.0016
			var right := camera.global_transform.basis.x
			var up_flat := Vector3(-sin(cam_azimuth), 0.0, -cos(cam_azimuth))
			cam_target -= right * (event.relative.x * pan_scale)
			cam_target += up_flat * (event.relative.y * pan_scale)
			_update_camera_transform()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1: apply_stage(1)
			KEY_2: apply_stage(2)
			KEY_3: apply_stage(3)
			KEY_4: apply_stage(4)
			KEY_N:
				night_mode = not night_mode
				_update_stage_lighting()
				_refresh_hud()
			KEY_G:
				sfx_raise.play()
				set_stele_tier((stele_tier % 3) + 1, true)
			KEY_B:
				build_on_next_open_plot()


func _make_btn(txt: String, cb: Callable, accent := false) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 13)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.56, 0.19, 0.14, 0.92) if accent else Color(0.16, 0.18, 0.21, 0.88)
	sb.border_color = Color(0.90, 0.72, 0.38, 0.88) if accent else Color(0.62, 0.54, 0.38, 0.72)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	b.add_theme_stylebox_override("normal", sb)
	var hv := sb.duplicate() as StyleBoxFlat
	hv.bg_color = sb.bg_color.lightened(0.14)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_color_override("font_color", Color(0.97, 0.93, 0.84))
	b.pressed.connect(cb)
	return b


func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 5
	add_child(hud_layer)

	# 顶部状态与关卡/镜头快捷栏
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 18
	top_bar.offset_right = -18
	top_bar.offset_top = 14
	top_bar.offset_bottom = 66
	var t_sb := StyleBoxFlat.new()
	t_sb.bg_color = Color(0.11, 0.12, 0.14, 0.86)
	t_sb.border_color = Color(0.82, 0.66, 0.36, 0.85)
	t_sb.set_border_width_all(1)
	t_sb.set_corner_radius_all(10)
	t_sb.content_margin_left = 14
	t_sb.content_margin_right = 14
	t_sb.content_margin_top = 8
	t_sb.content_margin_bottom = 8
	top_bar.add_theme_stylebox_override("panel", t_sb)
	hud_layer.add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	top_bar.add_child(top_row)

	top_row.add_child(_make_btn("◀ 返回水墨大世界地图 (Tab)", func(): back_to_world_map_requested.emit(), true))

	stage_label = Label.new()
	stage_label.add_theme_font_size_override("font_size", 15)
	stage_label.add_theme_color_override("font_color", Color(1.0, 0.89, 0.64))
	stage_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(stage_label)

	zoom_label = Label.new()
	zoom_label.add_theme_font_size_override("font_size", 13)
	zoom_label.add_theme_color_override("font_color", Color(0.74, 0.90, 0.84))
	top_row.add_child(zoom_label)

	top_row.add_child(_make_btn("一关·草原", func(): apply_stage(1)))
	top_row.add_child(_make_btn("二关·星汉火烧云", func(): apply_stage(2)))
	top_row.add_child(_make_btn("三关·大漠雪山", func(): apply_stage(3)))
	top_row.add_child(_make_btn("自由经营", func(): apply_stage(4)))

	# 底部建筑亮点鉴赏与营城交互栏
	var bot_bar := PanelContainer.new()
	bot_bar.anchor_left = 0.0
	bot_bar.anchor_right = 1.0
	bot_bar.anchor_top = 1.0
	bot_bar.anchor_bottom = 1.0
	bot_bar.offset_left = 18
	bot_bar.offset_right = -18
	bot_bar.offset_top = -66
	bot_bar.offset_bottom = -14
	bot_bar.add_theme_stylebox_override("panel", t_sb)
	hud_layer.add_child(bot_bar)

	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 8)
	bot_bar.add_child(bot_row)

	bot_row.add_child(_make_btn("书院室内特写", func(): _focus_preset("yunjian_inside"), true))
	bot_row.add_child(_make_btn("酒楼宴席特写", func(): _focus_preset("yudeng_inside"), true))
	bot_row.add_child(_make_btn("水车动轮近景", func(): _focus_preset("baifu_wheel")))
	bot_row.add_child(_make_btn("1/3九宫标准视距", func():
		panorama_unlocked = false
		if pano_btn: pano_btn.button_pressed = false
		_focus_preset("min_third")
	))
	bot_row.add_child(_make_btn("西望威严龙首", func(): _focus_preset("dragon_head")))

	pano_btn = _make_btn("全景审图解锁", func():
		panorama_unlocked = not panorama_unlocked
		if panorama_unlocked:
			_focus_preset("panorama")
		else:
			_update_camera_transform()
	)
	pano_btn.toggle_mode = true
	bot_row.add_child(pano_btn)

	var sep := VSeparator.new()
	bot_row.add_child(sep)

	for pair in [["Yunjian", "选:云笺书院"], ["Yudeng", "选:鱼灯酒楼"], ["Baifu", "选:白浮水车"]]:
		var k: String = pair[0]
		var b := _make_btn(pair[1], func():
			selected_build_type = k
			_refresh_hud()
		)
		build_btns[k] = b
		bot_row.add_child(b)

	bot_row.add_child(_make_btn("＋扩建3D楼宇(B)", func(): build_on_next_open_plot(), true))
	bot_row.add_child(_make_btn("▲拔高通天石碑(G)", func():
		sfx_raise.play()
		set_stele_tier((stele_tier % 3) + 1, true)
	))
	night_btn = _make_btn("昼/夜灯火(N)", func():
		night_mode = not night_mode
		_update_stage_lighting()
		_refresh_hud()
	)
	bot_row.add_child(night_btn)

	stele_label = Label.new()
	stele_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stele_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stele_label.add_theme_font_size_override("font_size", 13)
	stele_label.add_theme_color_override("font_color", Color(0.95, 0.84, 0.56))
	bot_row.add_child(stele_label)


func _refresh_hud() -> void:
	if not stage_label:
		return
	var s_names := ["第一关·苍原初辟（南北草地开放 | 身下苍原）", "第二关·九霄星汉（东区沙洲解锁 | 星河火烧云）", "第三关·瀚海雪岳（西区雪原与龙首 | 身下大漠雪山）", "自由经营·九州同辉（九宫全开 | 通天圣境）"]
	stage_label.text = "  " + s_names[current_stage - 1]
	var t_names := ["一阶·初立古碑", "二阶·飞檐碑亭", "三阶·通天鎏金宝顶"]
	stele_label.text = "石碑：%s | 左拖旋转 右拖/WASD平移 滚轮缩放" % t_names[stele_tier - 1]
	for k in build_btns.keys():
		var btn: Button = build_btns[k]
		btn.modulate = Color(1.0, 0.92, 0.65) if k == selected_build_type else Color(0.82, 0.82, 0.82)


func set_map_active(on: bool) -> void:
	visible = on
	set_process(on)
	set_process_unhandled_input(on)
	if camera:
		camera.current = on
	if hud_layer:
		hud_layer.visible = on
