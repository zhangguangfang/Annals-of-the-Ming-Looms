extends Node3D
class_name BixiGridCityMap3D
## 《负岳》第二张地图（小地图）—— 九宫里坊 1×1 网格版
## 规则：
##   - 11×11 正交网格，格宽 14m，格心落位；普通建筑严格占 1×1 格、只能 90° 旋转。
##   - 南北 3×3 街区第一关开放；东区第二关开放；西区第三关开放；中央 3×3 为圣碑，四角 3×3 为神话遗迹。
##   - 鼠标左键点空地块建造，右键点建筑拆除；R 旋转所选朝向；B 快速建造；F 切换可建格高亮。
##   - 保留 PDF 的缩放、室内特写、望龙台、三关身下远景、石碑三阶成长与昼夜灯火。

signal back_to_world_map_requested
signal building_changed(total_built: int, tier: int)

const SPEC_PATH := "res://data/grid_map_spec.json"
const TERRAIN_GLB := "res://exports/Fuyue_GridCity_Terrain.glb"
const BUILDING_KIT_GLB := "res://exports/Fuyue_GridCity_BuildingKit.glb"
const STELE_GLB := "res://exports/Fuyue_Central_Stele_Tiers.glb"
const OUTER_S1_GLB := "res://exports/Fuyue_Outer_Stage1_Grassland.glb"
const OUTER_S2_GLB := "res://exports/Fuyue_Outer_Stage2_HighSky.glb"
const OUTER_S3_GLB := "res://exports/Fuyue_Outer_Stage3_DesertSnow.glb"
const BIXI_GLB := "res://Fuyue_EmptyShell/Bixi-Animated.glb"

const LANDMARK_SCENES := {
	"yunjian": preload("res://Fuyue_City/Yunjian.tscn"),
	"yudeng": preload("res://Fuyue_City/Yudeng.tscn"),
	"baifu": preload("res://Fuyue_City/Baifu.tscn"),
}

# 缩放约束：最大看进建筑室内；最小常规只全视约 1/3 九宫区域（8×4.5 格左右）；全景/网格俯览为审图模式
const DIST_MIN := 15.5
const DIST_PLAY_MAX := 92.0
const DIST_PANORAMA := 270.0
const BIXI_SCALE := 4.6
const BIXI_Y := -2.8
const STAR_CELL_SIZE := 14.0

var spec: Dictionary = {}
var grid_n := 11
var cell_m := 14.0
var build_y := 11.18
var center_y := 12.45
var se_pool_y := 10.98
var grid_half := 77.0
var zones: Dictionary = {}
var fixed_blocks: Dictionary = {}
var building_types: Dictionary = {}
var palette_order: Array = []
var initial_buildings: Array = []
var tier2_at := 9
var tier3_at := 17
var cell_block: Dictionary = {}       # Vector2i -> "road" / "center" / "NW"... / "N" "S" "E" "W"
var cell_zone: Dictionary = {}        # Vector2i -> "N" "S" "E" "W"（固定地块为空串）
var occupied: Dictionary = {}         # Vector2i -> {type,node,rot,zone,height,initial}
var building_nodes: Array[Node3D] = []
var kit_templates: Dictionary = {}    # "Kit_Residence" -> Node3D 模板
var landmark_preset_cells: Dictionary = {} # "yunjian" -> Vector2i（初始布局里位于北区的样板格）

var current_stage := 1
var stele_tier := 1
var night_mode := false
var panorama_unlocked := false
var selected_build_type := "yunjian"
var selected_rot := 0
var show_frames := true

var hover_cell := Vector2i(-1, -1)
var hover_hit_building := false
var _last_hover_text := ""

var camera: Camera3D
var cam_target := Vector3(0.0, 13.2, 16.0)
var cam_dist := 92.0
var cam_azimuth := deg_to_rad(28.0)
var cam_elevation := deg_to_rad(32.0)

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
var kit_library: Node3D

var zone_locks: Dictionary = {}       # "E"/"W" -> Node3D
var buildable_frames: Dictionary = {} # Vector2i -> Node3D
var frame_mat: StandardMaterial3D
var hover_overlay: MeshInstance3D
var hover_mat: StandardMaterial3D

# 鼠标输入状态（区分“点击建造/拆除”和“拖动旋转/平移镜头”）
var lmb_down := false
var rmb_down := false
var lmb_drag := false
var rmb_drag := false
var lmb_press_pos := Vector2.ZERO
var rmb_press_pos := Vector2.ZERO
var _process_moved_keys := false

# HUD
var hud_layer: CanvasLayer
var stage_label: Label
var stats_label: Label
var zoom_label: Label
var cell_info_label: Label
var palette_sel_label: Label
var night_btn: Button
var pano_btn: Button
var frame_btn: Button
var palette_btns: Dictionary = {}
var notice_panel: PanelContainer
var notice_label: Label
var notice_tween: Tween

var sfx_raise: AudioStreamPlayer
var sfx_build: AudioStreamPlayer
var sfx_remove: AudioStreamPlayer


func _ready() -> void:
	_load_spec()
	_setup_audio()
	_setup_environment_and_lights()
	_setup_camera()
	_load_building_kit()
	_load_3d_map_layers()
	_build_plot_frames()
	_setup_hover_overlay()
	_populate_initial_buildings()
	_build_hud()
	set_stele_tier(1, false)
	apply_stage(1, true)
	_focus_preset("min_third")


# ==============================================================================
# 0. 规格数据加载与格子分类
# ==============================================================================
func _load_spec() -> void:
	var f := FileAccess.open(SPEC_PATH, FileAccess.READ)
	if f == null:
		push_error("无法读取网格规格：" + SPEC_PATH)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("grid_map_spec.json 格式错误")
		return
	spec = parsed as Dictionary
	var g: Dictionary = spec.get("grid", {})
	grid_n = int(g.get("size", 11))
	cell_m = float(g.get("cell_m", 14.0))
	build_y = float(g.get("build_y", 11.18))
	center_y = float(g.get("center_terrace_y", 12.45))
	se_pool_y = float(g.get("se_pool_y", 10.98))
	grid_half = float(grid_n) * cell_m * 0.5
	zones = spec.get("zones", {})
	fixed_blocks = spec.get("fixed_blocks", {})
	building_types = spec.get("building_types", {})
	palette_order = spec.get("palette_order", [])
	initial_buildings = spec.get("initial_buildings", [])
	var st: Dictionary = spec.get("stele", {})
	tier2_at = int(st.get("tier2_at_built", 9))
	tier3_at = int(st.get("tier3_at_built", 17))

	cell_block.clear()
	cell_zone.clear()
	for gx in grid_n:
		for gy in grid_n:
			cell_block[Vector2i(gx, gy)] = "road"
			cell_zone[Vector2i(gx, gy)] = ""
	for zk in zones.keys():
		var z: Dictionary = zones[zk]
		for gx in range(int(z["cols"][0]), int(z["cols"][1]) + 1):
			for gy in range(int(z["rows"][0]), int(z["rows"][1]) + 1):
				cell_block[Vector2i(gx, gy)] = String(zk)
				cell_zone[Vector2i(gx, gy)] = String(zk)
	for bk in fixed_blocks.keys():
		var fb: Dictionary = fixed_blocks[bk]
		for gx in range(int(fb["cols"][0]), int(fb["cols"][1]) + 1):
			for gy in range(int(fb["rows"][0]), int(fb["rows"][1]) + 1):
				cell_block[Vector2i(gx, gy)] = String(bk)
				cell_zone[Vector2i(gx, gy)] = ""
	# 记录每个地标在北区/南区的展示格，供室内特写镜头使用
	landmark_preset_cells.clear()
	for item in initial_buildings:
		var typ := String(item.get("type", ""))
		var c := Vector2i(int(item.get("gx", 0)), int(item.get("gy", 0)))
		var zk := String(cell_zone.get(c, ""))
		if typ in LANDMARK_SCENES.keys():
			if not landmark_preset_cells.has(typ):
				landmark_preset_cells[typ] = c
			if (typ == "yunjian" and zk == "N") or (typ == "yudeng" and zk == "S") or (typ == "baifu" and zk == "N"):
				landmark_preset_cells[typ] = c


func _in_grid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < grid_n and cell.y >= 0 and cell.y < grid_n


func _cell_to_world(cell: Vector2i, y: float) -> Vector3:
	return Vector3((float(cell.x) - 5.0) * cell_m, y, (float(cell.y) - 5.0) * cell_m)


func _cell_center_xz(cell: Vector2i) -> Vector2:
	return Vector2((float(cell.x) - 5.0) * cell_m, (float(cell.y) - 5.0) * cell_m)


func _block_of(cell: Vector2i) -> String:
	return String(cell_block.get(cell, "road"))


func _zone_of(cell: Vector2i) -> String:
	return String(cell_zone.get(cell, ""))


func _surface_y_of(cell: Vector2i) -> float:
	var b := _block_of(cell)
	if b == "center":
		return center_y
	if b == "SE":
		return se_pool_y
	return build_y


func _zone_unlocked(zk: String) -> bool:
	if not zones.has(zk):
		return false
	return current_stage >= int((zones[zk] as Dictionary).get("unlock_stage", 1))


func _total_buildable() -> int:
	var n := 0
	for c in cell_zone.keys():
		if String(cell_zone[c]) != "":
			n += 1
	return n


func _unlocked_empty_count() -> int:
	var n := 0
	for c in cell_zone.keys():
		var zk := String(cell_zone[c])
		if zk != "" and _zone_unlocked(zk) and not occupied.has(c):
			n += 1
	return n


func _unlocked_buildable_count() -> int:
	var n := 0
	for c in cell_zone.keys():
		var zk := String(cell_zone[c])
		if zk != "" and _zone_unlocked(zk):
			n += 1
	return n


func _built_count_unlocked() -> int:
	var n := 0
	for c in occupied.keys():
		if _zone_unlocked(String((occupied[c] as Dictionary).get("zone", ""))):
			n += 1
	return n


func _cell_fixed_name(cell: Vector2i) -> String:
	var b := _block_of(cell)
	if b == "road":
		return "街巷道路格"
	if fixed_blocks.has(b):
		return String((fixed_blocks[b] as Dictionary).get("short", b))
	return "固定地块"


func _cell_status_text(cell: Vector2i, hit_building: bool = false) -> String:
	if not _in_grid(cell):
		return "未指向地块"
	var b := _block_of(cell)
	if occupied.has(cell):
		var it: Dictionary = occupied[cell]
		var info: Dictionary = building_types.get(String(it["type"]), {})
		return "格(%d,%d) · %s · 已建【%s】" % [cell.x, cell.y, _zone_or_fixed_label(cell), String(info.get("label", it["type"]))]
	if b == "road":
		return "格(%d,%d) · 道路 · 不可建造" % [cell.x, cell.y]
	if cell_zone.has(cell) and String(cell_zone[cell]) != "":
		var zk := String(cell_zone[cell])
		if not _zone_unlocked(zk):
			var need := int((zones[zk] as Dictionary).get("unlock_stage", 1))
			return "格(%d,%d) · %s · 第%d关解锁" % [cell.x, cell.y, String((zones[zk] as Dictionary).get("short", zk)), need]
		return "格(%d,%d) · %s · 空地 1×1（可建）" % [cell.x, cell.y, String((zones[zk] as Dictionary).get("short", zk))]
	return "格(%d,%d) · %s · 固定不可建" % [cell.x, cell.y, _cell_fixed_name(cell)]


func _zone_or_fixed_label(cell: Vector2i) -> String:
	var b := _block_of(cell)
	if zones.has(b):
		return String((zones[b] as Dictionary).get("short", b))
	if fixed_blocks.has(b):
		return String((fixed_blocks[b] as Dictionary).get("short", b))
	return "道路"


# ==============================================================================
# 1. 音频、环境、灯光、相机
# ==============================================================================
func _setup_audio() -> void:
	sfx_raise = AudioStreamPlayer.new()
	sfx_raise.stream = load("res://Fuyue_Audio/Raise.ogg")
	sfx_raise.volume_db = -4.0
	add_child(sfx_raise)

	sfx_build = AudioStreamPlayer.new()
	sfx_build.stream = load("res://Fuyue_Audio/Answer.ogg")
	sfx_build.volume_db = -5.0
	add_child(sfx_build)

	sfx_remove = AudioStreamPlayer.new()
	sfx_remove.stream = load("res://Fuyue_Audio/Settle.ogg")
	sfx_remove.volume_db = -7.0
	add_child(sfx_remove)


func _setup_environment_and_lights() -> void:
	world_env = WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 0.92
	env.tonemap_white = 1.0
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 340.0
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun_light.shadow_bias = 0.05
	sun_light.shadow_normal_bias = 1.6
	add_child(sun_light)
	sun_light.position = Vector3(-120.0, 160.0, 110.0)
	sun_light.look_at(Vector3.ZERO)

	fill_light = DirectionalLight3D.new()
	add_child(fill_light)
	fill_light.position = Vector3(95.0, 85.0, -120.0)
	fill_light.look_at(Vector3.ZERO)
	fill_light.shadow_enabled = false

	rim_light = DirectionalLight3D.new()
	add_child(rim_light)
	rim_light.position = Vector3(-170.0, 58.0, -55.0)
	rim_light.look_at(Vector3.ZERO)
	rim_light.shadow_enabled = false


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 38.0
	camera.near = 0.35
	camera.far = 1600.0
	camera.current = true
	add_child(camera)


func _ensure_vertex_colors_visible(root: Node) -> void:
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
				# glTF COLOR_0 已为线性色，保持线性参与光照；Terrain 顶点色不再二次提亮
				dup.vertex_color_is_srgb = false
				mi.set_surface_override_material(s, dup)


func _load_building_kit() -> void:
	var ps := load(BUILDING_KIT_GLB) as PackedScene
	if ps == null:
		push_error("无法加载 1×1 建筑套件：" + BUILDING_KIT_GLB)
		return
	kit_library = ps.instantiate() as Node3D
	kit_library.name = "GridBuildingKitLibrary"
	kit_library.visible = false
	add_child(kit_library)
	for typ in building_types.keys():
		var info: Dictionary = building_types[typ]
		if String(info.get("source", "")) != "kit":
			continue
		var node_name := String(info.get("kit_node", ""))
		var tpl := kit_library.find_child(node_name, true, false) as Node3D
		if tpl == null:
			push_warning("建筑套件缺少节点：%s" % node_name)
			continue
		kit_templates[node_name] = tpl


func _load_3d_map_layers() -> void:
	# 1. 4.6x 巨岳尺度呼吸神兽（保留 Idle 动画，隐藏平坦旧动甲）
	var bixi_ps := load(BIXI_GLB) as PackedScene
	if bixi_ps:
		bixi_root = bixi_ps.instantiate() as Node3D
		bixi_root.name = "BixiColossalTitan"
		bixi_root.scale = Vector3(BIXI_SCALE, BIXI_SCALE, BIXI_SCALE)
		bixi_root.position = Vector3(0.0, BIXI_Y, 0.0)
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

	# 2. 网格高原、11×11 地块、圣坛、四角奇观、望龙台与街坊固定设施
	var ter_ps := load(TERRAIN_GLB) as PackedScene
	if ter_ps:
		terrain_root = ter_ps.instantiate() as Node3D
		terrain_root.name = "GridCityTerrainAndWonders"
		add_child(terrain_root)
		_ensure_vertex_colors_visible(terrain_root)
		_fix_soft_mist_materials(terrain_root)
	else:
		push_error("无法加载网格地形：" + TERRAIN_GLB)

	# 3. 中央三阶可生长通天【负岳】石碑（沿用原模块）
	var st_ps := load(STELE_GLB) as PackedScene
	if st_ps:
		stele_root = st_ps.instantiate() as Node3D
		stele_root.name = "CentralToweringStele"
		add_child(stele_root)
		_ensure_vertex_colors_visible(stele_root)
		stele_t1 = stele_root.find_child("Stele_Tier1_Core", true, false) as Node3D
		stele_t2 = stele_root.find_child("Stele_Tier2_Prosperity", true, false) as Node3D
		stele_t3 = stele_root.find_child("Stele_Tier3_HeavenCrown", true, false) as Node3D

	# 4. 三关神兽身下边缘远景世界
	var s1_ps := load(OUTER_S1_GLB) as PackedScene
	if s1_ps:
		outer_s1 = s1_ps.instantiate() as Node3D
		add_child(outer_s1)
		_ensure_vertex_colors_visible(outer_s1)
	var s2_ps := load(OUTER_S2_GLB) as PackedScene
	if s2_ps:
		outer_s2 = s2_ps.instantiate() as Node3D
		add_child(outer_s2)
		_ensure_vertex_colors_visible(outer_s2)
	var s3_ps := load(OUTER_S3_GLB) as PackedScene
	if s3_ps:
		outer_s3 = s3_ps.instantiate() as Node3D
		add_child(outer_s3)
		_ensure_vertex_colors_visible(outer_s3)

	# 5. 东、西街区未解锁时的祥云封界（仅遮罩，不立生硬高墙）
	zone_locks["E"] = _make_zone_veil(Vector3(56.0, 17.0, 0.0), Color(0.96, 0.86, 0.68, 0.36))
	zone_locks["W"] = _make_zone_veil(Vector3(-56.0, 17.0, 0.0), Color(0.86, 0.92, 0.98, 0.36))


func _fix_soft_mist_materials(root: Node) -> void:
	# 让西端龙首云障保持轻薄半透明（glTF 导入的透明材质在 Compatibility 下需显式开启 ALPHA）
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if not mi or not mi.mesh:
			continue
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			if mat is BaseMaterial3D and String(mat.resource_name).find("DragonMist") >= 0:
				var dup := mat.duplicate() as BaseMaterial3D
				dup.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				dup.albedo_color = Color(0.86, 0.90, 0.93, 0.20)
				dup.emission_enabled = true
				dup.emission = Color(0.78, 0.85, 0.92)
				dup.emission_energy_multiplier = 0.10
				dup.roughness = 0.95
				mi.set_surface_override_material(s, dup)


func _make_zone_veil(center: Vector3, tint: Color) -> Node3D:
	var holder := Node3D.new()
	holder.position = center
	add_child(holder)
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = tint
	mat.roughness = 0.95
	mat.emission_enabled = true
	mat.emission = Color(tint.r, tint.g, tint.b) * 0.30
	var mat2 := mat.duplicate() as StandardMaterial3D
	mat2.albedo_color = Color(tint.r * 1.04, tint.g * 1.02, tint.b, tint.a * 0.72)
	var offsets := [
		Vector3(0, 0, 0), Vector3(-13, 1.8, -10), Vector3(13, 1.2, 10),
		Vector3(-10, 1.6, 11), Vector3(11, 2.0, -11), Vector3(0, 2.8, -3)
	]
	for i in offsets.size():
		var mi := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 13.8
		sp.height = 6.4
		mi.mesh = sp
		mi.material_override = mat if i % 2 == 0 else mat2
		mi.position = offsets[i]
		mi.scale = Vector3(1.05, 0.58, 1.05)
		holder.add_child(mi)
	return holder


# ==============================================================================
# 2. 可建格高亮框与鼠标悬停提示
# ==============================================================================
func _build_plot_frames() -> void:
	frame_mat = StandardMaterial3D.new()
	frame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	frame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	frame_mat.albedo_color = Color(1.0, 0.83, 0.40, 0.62)
	frame_mat.no_depth_test = false
	for cell in cell_zone.keys():
		if String(cell_zone[cell]) == "":
			continue
		var holder := Node3D.new()
		holder.name = "PlotFrame_%02d_%02d" % [cell.x, cell.y]
		holder.position = _cell_to_world(cell, _surface_y_of(cell) + 0.028)
		add_child(holder)
		# 四边细金框：严格勾出 1×1 格边界，建筑落位后自动隐藏
		var strips := [
			[Vector3(0, 0, -6.38), Vector3(12.9, 0.035, 0.18)],
			[Vector3(0, 0, 6.38), Vector3(12.9, 0.035, 0.18)],
			[Vector3(-6.38, 0, 0), Vector3(0.18, 0.035, 12.9)],
			[Vector3(6.38, 0, 0), Vector3(0.18, 0.035, 12.9)],
		]
		for s in strips:
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = s[1]
			mi.mesh = bm
			mi.material_override = frame_mat
			mi.position = s[0]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(mi)
		buildable_frames[cell] = holder
	_refresh_all_frames()


func _refresh_all_frames() -> void:
	for cell in buildable_frames.keys():
		_update_plot_frame(cell as Vector2i)


func _update_plot_frame(cell: Vector2i) -> void:
	if not buildable_frames.has(cell):
		return
	var zk := _zone_of(cell)
	var show_it := show_frames and zk != "" and _zone_unlocked(zk) and not occupied.has(cell)
	(buildable_frames[cell] as Node3D).visible = show_it


func _setup_hover_overlay() -> void:
	hover_overlay = MeshInstance3D.new()
	hover_overlay.name = "GridCellHover"
	var bm := BoxMesh.new()
	bm.size = Vector3(13.25, 0.045, 13.25)
	hover_overlay.mesh = bm
	hover_mat = StandardMaterial3D.new()
	hover_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hover_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hover_mat.albedo_color = Color(0.45, 1.0, 0.65, 0.30)
	hover_overlay.material_override = hover_mat
	hover_overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hover_overlay.visible = false
	add_child(hover_overlay)


func _get_hover_style(cell: Vector2i, hit_building: bool) -> Color:
	if hit_building or occupied.has(cell):
		return Color(1.0, 0.80, 0.36, 0.34)
	var zk := _zone_of(cell)
	if zk == "":
		return Color(0.78, 0.84, 0.88, 0.26)
	if not _zone_unlocked(zk):
		return Color(1.0, 0.48, 0.28, 0.30)
	return Color(0.42, 1.0, 0.64, 0.30)


func _clear_hover() -> void:
	hover_cell = Vector2i(-1, -1)
	hover_hit_building = false
	if hover_overlay:
		hover_overlay.visible = false
	var txt := "指向：—（鼠标移到网格地块上）"
	if cell_info_label and cell_info_label.text != txt:
		cell_info_label.text = txt
	_last_hover_text = txt


func _update_hover_from_screen(screen_pos: Vector2) -> void:
	if camera == null:
		return
	var pick := _pick_cell(screen_pos)
	if bool(pick.get("valid", false)):
		var cell: Vector2i = pick["cell"]
		var hit_b := bool(pick.get("hit_building", false))
		hover_cell = cell
		hover_hit_building = hit_b
		var sy := _surface_y_of(cell)
		hover_overlay.position = _cell_to_world(cell, sy + 0.045)
		hover_mat.albedo_color = _get_hover_style(cell, hit_b)
		hover_overlay.visible = true
		var txt := _cell_status_text(cell, hit_b)
		if txt != _last_hover_text:
			_last_hover_text = txt
			if cell_info_label:
				cell_info_label.text = txt
	else:
		_clear_hover()


# ==============================================================================
# 3. 射线拾取：地面三高度层 + 建筑 AABB
# ==============================================================================
func _ray_plane_t(origin: Vector3, dir: Vector3, plane_y: float) -> float:
	if absf(dir.y) < 1e-6:
		return -1.0
	var t := (plane_y - origin.y) / dir.y
	return t if t > 0.0 else -1.0


func _ray_box_t(origin: Vector3, dir: Vector3, bmin: Vector3, bmax: Vector3) -> float:
	var tmin := -INF
	var tmax := INF
	var o := [origin.x, origin.y, origin.z]
	var d := [dir.x, dir.y, dir.z]
	var mn := [bmin.x, bmin.y, bmin.z]
	var mx := [bmax.x, bmax.y, bmax.z]
	for axis in 3:
		var oa: float = o[axis]
		var da: float = d[axis]
		if absf(da) < 1e-7:
			if oa < float(mn[axis]) or oa > float(mx[axis]):
				return -1.0
		else:
			var t1 := (float(mn[axis]) - oa) / da
			var t2 := (float(mx[axis]) - oa) / da
			if t1 > t2:
				var tmp := t1
				t1 = t2
				t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return -1.0
	if tmax < 0.0:
		return -1.0
	return tmin if tmin > 0.0 else tmax


func _world_xz_to_cell(x: float, z: float) -> Vector2i:
	return Vector2i(floori((x + grid_half) / cell_m), floori((z + grid_half) / cell_m))


func _pick_cell(screen_pos: Vector2) -> Dictionary:
	var result := {"valid": false, "cell": Vector2i(-1, -1), "hit_building": false}
	if camera == null:
		return result
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	var best_t := INF
	var best_cell := Vector2i(-1, -1)
	var hit_building := false

	# 1) 先测所有已建建筑的轴对齐包围盒（高 = 建筑高度）
	for item_cell in occupied.keys():
		var cell: Vector2i = item_cell
		var it: Dictionary = occupied[cell]
		var c2 := _cell_center_xz(cell)
		var top := build_y + float(it["height"])
		var bmin := Vector3(c2.x - 6.98, build_y - 0.25, c2.y - 6.98)
		var bmax := Vector3(c2.x + 6.98, top, c2.y + 6.98)
		var t := _ray_box_t(origin, dir, bmin, bmax)
		if t > 0.0 and t < best_t:
			best_t = t
			best_cell = cell
			hit_building = true

	# 2) 中央圣坛高台（12.45m）
	var tc := _ray_plane_t(origin, dir, center_y)
	if tc > 0.0 and tc < best_t:
		var pc := origin + dir * tc
		var cc := _world_xz_to_cell(pc.x, pc.z)
		if _in_grid(cc) and _block_of(cc) == "center":
			best_t = tc
			best_cell = cc
			hit_building = false

	# 3) 东南流沙河池面（10.98m）
	var ts := _ray_plane_t(origin, dir, se_pool_y)
	if ts > 0.0 and ts < best_t:
		var pse := origin + dir * ts
		var cse := _world_xz_to_cell(pse.x, pse.z)
		if _in_grid(cse) and _block_of(cse) == "SE":
			best_t = ts
			best_cell = cse
			hit_building = false

	# 4) 普通网格面（11.18m）；圣坛与流沙河池已在高位单独处理
	var tg := _ray_plane_t(origin, dir, build_y)
	if tg > 0.0 and tg < best_t:
		var pg := origin + dir * tg
		var cg := _world_xz_to_cell(pg.x, pg.z)
		if _in_grid(cg):
			var blk := _block_of(cg)
			if blk != "center" and blk != "SE":
				best_t = tg
				best_cell = cg
				hit_building = false

	if best_cell.x >= 0:
		result["valid"] = true
		result["cell"] = best_cell
		result["hit_building"] = hit_building
	return result


# ==============================================================================
# 4. 建筑生成、拆除、石碑成长
# ==============================================================================
func _illum_value() -> float:
	return 1.15 if (night_mode or current_stage == 2) else 0.28


func _use_lamps_flag() -> bool:
	return night_mode or current_stage == 2


func _spawn_building(cell: Vector2i, typ: String, rot: int, animate: bool = false, initial: bool = false) -> Node3D:
	if not building_types.has(typ):
		push_error("未知建筑类型：" + typ)
		return null
	if occupied.has(cell):
		return null
	var info: Dictionary = building_types[typ]
	var node: Node3D = null
	if String(info["source"]) == "landmark":
		var ps: PackedScene = LANDMARK_SCENES.get(typ, null)
		if ps == null:
			push_error("缺少地标场景：" + typ)
			return null
		node = ps.instantiate() as Node3D
		add_child(node)
		if node.has_method("set_active"):
			node.call("set_active", true)
		if node.has_method("set_inhabitants"):
			node.call("set_inhabitants", true)
		if typ == "yudeng" and node.has_method("set_festival"):
			node.call("set_festival", true)
		if node.has_method("set_illumination"):
			node.call("set_illumination", _illum_value(), _use_lamps_flag())
		if node.has_method("set_town_detail"):
			node.call("set_town_detail", cam_dist > 150.0 and not initial)
	else:
		var kit_node := String(info.get("kit_node", ""))
		var tpl := kit_templates.get(kit_node, null) as Node3D
		if tpl == null:
			push_error("缺少 1×1 建筑套件模板：" + kit_node)
			return null
		node = tpl.duplicate() as Node3D
		node.name = "GridBldg_%s_%d_%d" % [typ, cell.x, cell.y]
		add_child(node)
	node.position = _cell_to_world(cell, build_y)
	node.rotation = Vector3(0.0, deg_to_rad(90.0 * float(posmod(rot, 4))), 0.0)
	node.scale = Vector3.ONE
	node.set_meta("grid_cell", cell)
	node.set_meta("building_type", typ)
	node.set_meta("grid_footprint", Vector2i(1, 1))
	var zk := _zone_of(cell)
	occupied[cell] = {
		"type": typ,
		"node": node,
		"rot": posmod(rot, 4),
		"zone": zk,
		"height": float(info.get("height_m", 10.0)),
		"initial": initial,
	}
	building_nodes.append(node)
	node.visible = _zone_unlocked(zk)
	_update_plot_frame(cell)
	if animate:
		node.scale = Vector3(0.04, 0.04, 0.04)
		var tw := create_tween()
		tw.tween_property(node, "scale", Vector3.ONE, 0.50).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return node


func _populate_initial_buildings() -> void:
	for item in initial_buildings:
		var cell := Vector2i(int(item.get("gx", 0)), int(item.get("gy", 0)))
		var typ := String(item.get("type", ""))
		var rot := int(item.get("rot", 0))
		if not _in_grid(cell) or _zone_of(cell) == "":
			push_error("初始建筑位于非可建格：%s" % str(item))
			continue
		_spawn_building(cell, typ, rot, false, true)
	print("[GRID] 初始建筑 %d 座，可建地块 %d 个" % [occupied.size(), _total_buildable()])


func _can_build_on_cell(cell: Vector2i) -> Dictionary:
	if not _in_grid(cell):
		return {"ok": false, "reason": "超出网格范围"}
	if occupied.has(cell):
		return {"ok": false, "reason": "occupied"}
	var zk := _zone_of(cell)
	if zk == "":
		return {"ok": false, "reason": "fixed:" + _cell_fixed_name(cell)}
	if not _zone_unlocked(zk):
		var need := int((zones[zk] as Dictionary).get("unlock_stage", 1))
		return {"ok": false, "reason": "locked:%s:%d" % [String((zones[zk] as Dictionary).get("short", zk)), need]}
	if not building_types.has(selected_build_type) and selected_build_type != "":
		return {"ok": false, "reason": "building_type"}
	return {"ok": true, "reason": ""}


func _notify_build_refusal(cell: Vector2i, res: Dictionary) -> void:
	var reason := String(res.get("reason", ""))
	if reason == "occupied":
		_notify("格 (%d,%d) 已有建筑；右键点击可拆除" % [cell.x, cell.y])
	elif reason.begins_with("locked:"):
		var parts := reason.split(":")
		_notify("%s尚未解锁（第 %s 关开放）" % [parts[1], parts[2]])
	elif reason.begins_with("fixed:"):
		_notify("%s为固定地块，不能建造普通建筑" % reason.substr(6))
	else:
		_notify("此格不可建造")


func _build_on_cell(cell: Vector2i, typ: String, rot: int) -> Node3D:
	var prev_type := selected_build_type
	selected_build_type = typ
	var res := _can_build_on_cell(cell)
	selected_build_type = prev_type
	if not bool(res.get("ok", false)):
		_notify_build_refusal(cell, res)
		return null
	var node := _spawn_building(cell, typ, rot, true, false)
	if node == null:
		return null
	var info: Dictionary = building_types.get(typ, {})
	if sfx_build:
		sfx_build.play()
	_notify("建成：%s · 格 (%d,%d) · 占 1×1" % [String(info.get("label", typ)), cell.x, cell.y])
	_sync_stele(true)
	_refresh_hud()
	building_changed.emit(occupied.size(), stele_tier)
	return node


func _demolish_cell(cell: Vector2i) -> bool:
	if not occupied.has(cell):
		return false
	var it: Dictionary = occupied[cell]
	var node: Node3D = it["node"]
	var info: Dictionary = building_types.get(String(it["type"]), {})
	occupied.erase(cell)
	building_nodes.erase(node)
	if is_instance_valid(node):
		node.queue_free()
	if sfx_remove:
		sfx_remove.play()
	_update_plot_frame(cell)
	_notify("已拆除：%s · 格 (%d,%d) 恢复可建" % [String(info.get("label", it["type"])), cell.x, cell.y])
	_sync_stele(true)
	_refresh_hud()
	building_changed.emit(occupied.size(), stele_tier)
	return true


func _find_next_empty_cell() -> Vector2i:
	for gy in grid_n:
		for gx in grid_n:
			var cell := Vector2i(gx, gy)
			if _zone_of(cell) != "" and _zone_unlocked(_zone_of(cell)) and not occupied.has(cell):
				return cell
	return Vector2i(-1, -1)


func _tier_from_built() -> int:
	# 只统计已解锁街区内的已建建筑；未解锁街区被祥云封界，不计入当前城邦繁荣度
	var n := _built_count_unlocked()
	if n >= tier3_at:
		return 3
	if n >= tier2_at:
		return 2
	return 1


func _sync_stele(animate_rise: bool = true) -> void:
	var target := maxi(_tier_from_built(), mini(3, current_stage))
	if target != stele_tier:
		set_stele_tier(target, animate_rise)
	else:
		_refresh_hud()


func set_stele_tier(tier: int, animate_rise: bool = true) -> void:
	stele_tier = clampi(tier, 1, 3)
	if stele_t1:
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


# ==============================================================================
# 5. 关卡切换、昼夜与镜头
# ==============================================================================
func apply_stage(stage_id: int, silent: bool = false) -> void:
	current_stage = clampi(stage_id, 1, 4)
	if outer_s1:
		outer_s1.visible = (current_stage == 1 or current_stage == 4)
	if outer_s2:
		outer_s2.visible = (current_stage == 2)
	if outer_s3:
		outer_s3.visible = (current_stage == 3)

	# 东区（第二关）与西区（第三关）的祥云锁界
	for zk in ["E", "W"]:
		if zone_locks.has(zk):
			(zone_locks[zk] as Node3D).visible = not _zone_unlocked(zk)

	# 已建建筑按街区开放状态显示 / 收起
	for item_cell in occupied.keys():
		var cell: Vector2i = item_cell
		var it: Dictionary = occupied[cell]
		var node: Node3D = it["node"]
		if not is_instance_valid(node):
			continue
		var should_show := _zone_unlocked(String(it["zone"]))
		if should_show and not node.visible and not silent:
			node.visible = true
			node.scale = Vector3(0.78, 0.35, 0.78)
			create_tween().tween_property(node, "scale", Vector3.ONE, 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			node.visible = should_show
			if should_show and silent:
				node.scale = Vector3.ONE

	_refresh_all_frames()
	_sync_stele(not silent)
	_update_stage_lighting()
	if stage_label:
		_refresh_hud()
		if not silent:
			var s_names := ["第一关 · 苍原初辟｜南北街区开放", "第二关 · 九霄星汉｜东区解锁", "第三关 · 瀚海雪岳｜西区解锁", "自由经营 · 九州同辉｜四区全开"]
			_notify("已切换：%s" % s_names[current_stage - 1])


func _update_stage_lighting() -> void:
	if env == null:
		return
	if night_mode:
		env.background_color = Color(0.030, 0.050, 0.105)
		env.ambient_light_color = Color("8fa8d8")
		env.ambient_light_energy = 0.30
		sun_light.light_color = Color("a8c2ee")
		sun_light.light_energy = 0.34
		fill_light.light_color = Color("6387c4")
		fill_light.light_energy = 0.18
		rim_light.light_color = Color("ffb066")
		rim_light.light_energy = 0.50
	else:
		match current_stage:
			1, 4:  # 苍原春昼
				env.background_color = Color(0.40, 0.54, 0.68)
				env.ambient_light_color = Color("cde0f2")
				env.ambient_light_energy = 0.34
				sun_light.light_color = Color("ffe6c4")
				sun_light.light_energy = 1.05
				fill_light.light_color = Color("a6ceff")
				fill_light.light_energy = 0.26
				rim_light.light_color = Color("ffd099")
				rim_light.light_energy = 0.22
			2:  # 九霄星汉与火烧云
				env.background_color = Color(0.060, 0.080, 0.17)
				env.ambient_light_color = Color("d8b4c8")
				env.ambient_light_energy = 0.32
				sun_light.light_color = Color("ffb06a")
				sun_light.light_energy = 1.08
				fill_light.light_color = Color("7c96e6")
				fill_light.light_energy = 0.28
				rim_light.light_color = Color("ff6e42")
				rim_light.light_energy = 0.55
			3:  # 瀚海大漠与雪山
				env.background_color = Color(0.62, 0.53, 0.40)
				env.ambient_light_color = Color("ecdcc8")
				env.ambient_light_energy = 0.36
				sun_light.light_color = Color("ffdfb0")
				sun_light.light_energy = 1.12
				fill_light.light_color = Color("bfd9f5")
				fill_light.light_energy = 0.26
				rim_light.light_color = Color("ffbe73")
				rim_light.light_energy = 0.30
	var illum := _illum_value()
	var lamps := _use_lamps_flag()
	for node in building_nodes:
		if is_instance_valid(node) and node.has_method("set_illumination"):
			node.call("set_illumination", illum, lamps)


func _preset_cell_world(typ: String, fallback: Vector2i) -> Vector3:
	var cell: Vector2i = landmark_preset_cells.get(typ, fallback)
	return _cell_to_world(cell, build_y)


func _focus_preset(preset: String) -> void:
	match preset:
		"yunjian_inside":
			var w := _preset_cell_world("yunjian", Vector2i(6, 2))
			cam_target = w + Vector3(0.0, 3.3, 0.0)
			cam_dist = 18.4
			cam_azimuth = deg_to_rad(20.0)
			cam_elevation = deg_to_rad(20.5)
		"yudeng_inside":
			var w := _preset_cell_world("yudeng", Vector2i(4, 10))
			cam_target = w + Vector3(0.0, 4.0, 0.0)
			cam_dist = 19.2
			cam_azimuth = deg_to_rad(22.0)
			cam_elevation = deg_to_rad(19.0)
		"baifu_wheel":
			var w := _preset_cell_world("baifu", Vector2i(4, 2))
			cam_target = w + Vector3(0.0, 3.6, 0.0)
			cam_dist = 19.0
			cam_azimuth = deg_to_rad(-25.0)
			cam_elevation = deg_to_rad(22.0)
		"min_third":
			panorama_unlocked = false
			if pano_btn:
				pano_btn.button_pressed = false
			cam_target = Vector3(0.0, 13.2, 16.0)
			cam_dist = DIST_PLAY_MAX
			cam_azimuth = deg_to_rad(28.0)
			cam_elevation = deg_to_rad(32.0)
		"stele":
			cam_target = Vector3(0.0, 23.0, 0.0)
			cam_dist = 68.0
			cam_azimuth = deg_to_rad(34.0)
			cam_elevation = deg_to_rad(23.0)
		"dragon_head":
			cam_target = Vector3(-104.0, 13.0, 0.0)
			cam_dist = 112.0
			cam_azimuth = deg_to_rad(48.0)
			cam_elevation = deg_to_rad(15.0)
		"panorama":
			panorama_unlocked = true
			if pano_btn:
				pano_btn.button_pressed = true
			cam_target = Vector3(-8.0, 8.0, 0.0)
			cam_dist = 248.0
			cam_azimuth = deg_to_rad(34.0)
			cam_elevation = deg_to_rad(36.0)
		"grid_top":
			panorama_unlocked = true
			if pano_btn:
				pano_btn.button_pressed = true
			cam_target = Vector3(0.0, 8.0, 0.0)
			cam_dist = 228.0
			cam_azimuth = deg_to_rad(0.0)
			cam_elevation = deg_to_rad(56.0)
	_update_camera_transform()


func _max_allowed_dist() -> float:
	return DIST_PANORAMA if panorama_unlocked else DIST_PLAY_MAX


func _update_camera_transform() -> void:
	cam_dist = clampf(cam_dist, DIST_MIN, _max_allowed_dist())
	var min_elev := deg_to_rad(12.0) if cam_dist < 28.0 else deg_to_rad(17.0)
	cam_elevation = clampf(cam_elevation, min_elev, deg_to_rad(72.0))
	cam_target.x = clampf(cam_target.x, -112.0, 100.0)
	cam_target.z = clampf(cam_target.z, -100.0, 100.0)
	cam_target.y = clampf(cam_target.y, 8.0, 42.0)

	var dir := Vector3(
		sin(cam_azimuth) * cos(cam_elevation),
		sin(cam_elevation),
		cos(cam_azimuth) * cos(cam_elevation)
	)
	camera.position = cam_target + dir * cam_dist
	camera.look_at(cam_target)

	var use_far_lod := cam_dist > 150.0
	for node in building_nodes:
		if is_instance_valid(node) and node.has_method("set_town_detail"):
			node.call("set_town_detail", use_far_lod)

	if zoom_label:
		var ratio_txt := "建筑室内特写" if cam_dist <= 26.0 else ("街坊近景" if cam_dist <= 52.0 else ("最小常规 · 全视约 1/3 九宫" if cam_dist <= DIST_PLAY_MAX + 0.5 else ("网格俯览" if cam_azimuth < 0.25 else "全景审图")))
		zoom_label.text = "视距 %.0fm · %s" % [cam_dist, ratio_txt]


func _on_pano_toggled() -> void:
	panorama_unlocked = pano_btn.button_pressed
	if panorama_unlocked:
		_focus_preset("panorama")
	else:
		cam_dist = minf(cam_dist, DIST_PLAY_MAX)
		_update_camera_transform()


func _rotate_selected() -> void:
	selected_rot = (selected_rot + 1) % 4
	_refresh_hud()
	_notify("建造朝向：%d°（只允许 90° 正交旋转）" % (selected_rot * 90))


func _on_night_button() -> void:
	night_mode = not night_mode
	_update_stage_lighting()
	_refresh_hud()
	_notify("昼夜灯火：%s" % ("夜 · 华灯初上" if night_mode else "昼 · 山河明朗"))


func _on_stele_raise_button() -> void:
	if sfx_raise:
		sfx_raise.play()
	set_stele_tier((stele_tier % 3) + 1, true)
	_notify("石碑演示晋升：%s" % ["一阶·初立古碑", "二阶·飞檐碑亭", "三阶·通天宝顶"][stele_tier - 1])


func _select_build_type(typ: String) -> void:
	if not building_types.has(typ):
		return
	selected_build_type = typ
	_refresh_hud()


func _toggle_frames() -> void:
	show_frames = not show_frames
	_refresh_all_frames()
	_refresh_hud()
	_notify("可建格高亮：%s" % ("开启" if show_frames else "关闭"))


# ==============================================================================
# 6. 输入处理
# ==============================================================================
func _process(delta: float) -> void:
	if camera == null or not visible:
		return
	# WASD / 方向键平移，Q / E 旋转镜头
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
		var spd := clampf(cam_dist * 0.85, 18.0, 110.0) * delta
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

	# 每帧更新悬停格，鼠标在 HUD 面板上时隐藏
	if not lmb_drag and not rmb_drag and not lmb_down and not rmb_down:
		var hovered: Control = get_viewport().gui_get_hovered_control()
		if hovered != null:
			_clear_hover()
		else:
			_update_hover_from_screen(get_viewport().get_mouse_position())
	elif (lmb_drag or rmb_drag) and hover_overlay:
		hover_overlay.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			cam_dist /= 1.12
			_update_camera_transform()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			cam_dist *= 1.12
			_update_camera_transform()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				lmb_down = true
				lmb_drag = false
				lmb_press_pos = mb.position
			else:
				if lmb_down and not lmb_drag:
					_handle_left_click(mb.position)
				lmb_down = false
				lmb_drag = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				rmb_down = true
				rmb_drag = false
				rmb_press_pos = mb.position
			else:
				if rmb_down and not rmb_drag:
					_handle_right_click(mb.position)
				rmb_down = false
				rmb_drag = false
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if lmb_down and (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			if lmb_press_pos.distance_to(mm.position) > 5.0:
				lmb_drag = true
			if lmb_drag:
				cam_azimuth = fposmod(cam_azimuth - mm.relative.x * 0.0065, TAU)
				cam_elevation += mm.relative.y * 0.0055
				_update_camera_transform()
		elif rmb_down and (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			if rmb_press_pos.distance_to(mm.position) > 5.0:
				rmb_drag = true
			if rmb_drag:
				_pan_camera(mm.relative)
		elif (mm.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE)) != 0:
			_pan_camera(mm.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_1: apply_stage(1)
			KEY_2: apply_stage(2)
			KEY_3: apply_stage(3)
			KEY_4: apply_stage(4)
			KEY_N: _on_night_button()
			KEY_G: _on_stele_raise_button()
			KEY_B:
				_auto_build()
			KEY_R:
				_rotate_selected()
			KEY_F:
				_toggle_frames()
			KEY_V:
				_focus_preset("grid_top")


func _pan_camera(relative: Vector2) -> void:
	var pan_scale := cam_dist * 0.0016
	var right := camera.global_transform.basis.x
	var up_flat := Vector3(-sin(cam_azimuth), 0.0, -cos(cam_azimuth))
	cam_target -= right * (relative.x * pan_scale)
	cam_target += up_flat * (relative.y * pan_scale)
	_update_camera_transform()


func _handle_left_click(pos: Vector2) -> void:
	var pick := _pick_cell(pos)
	if not bool(pick.get("valid", false)):
		return
	var cell: Vector2i = pick["cell"]
	if bool(pick.get("hit_building", false)) or occupied.has(cell):
		_notify("格 (%d,%d) 已有建筑；右键点击可拆除" % [cell.x, cell.y])
		return
	var res := _can_build_on_cell(cell)
	if not bool(res.get("ok", false)):
		_notify_build_refusal(cell, res)
		return
	_build_on_cell(cell, selected_build_type, selected_rot)


func _handle_right_click(pos: Vector2) -> void:
	var pick := _pick_cell(pos)
	if bool(pick.get("valid", false)) and bool(pick.get("hit_building", false)):
		_demolish_cell(pick["cell"] as Vector2i)
	elif bool(pick.get("valid", false)):
		var cell: Vector2i = pick["cell"]
		if not occupied.has(cell) and _zone_of(cell) != "":
			_notify("格 (%d,%d) 为空地，无需拆除" % [cell.x, cell.y])


func _auto_build() -> void:
	var cell := _find_next_empty_cell()
	if cell.x < 0:
		_notify("当前已解锁街区没有空余 1×1 地块")
		return
	var node := _build_on_cell(cell, selected_build_type, selected_rot)
	if node:
		cam_target = _cell_to_world(cell, build_y) + Vector3(0.0, 3.0, 0.0)
		cam_dist = clampf(cam_dist, 34.0, 52.0)
		_update_camera_transform()


# ==============================================================================
# 7. HUD 界面
# ==============================================================================
func _panel_style(bg: Color, border: Color, radius: int = 10, margin: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin - 2
	sb.content_margin_bottom = margin - 2
	return sb


func _make_btn(txt: String, cb: Callable, accent: bool = false, min_w: float = 0.0, font_size: int = 13) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", font_size)
	if min_w > 0.0:
		b.custom_minimum_size = Vector2(min_w, 0.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.48, 0.16, 0.12, 0.92) if accent else Color(0.12, 0.14, 0.17, 0.90)
	sb.border_color = Color(0.90, 0.72, 0.38, 0.90) if accent else Color(0.55, 0.48, 0.34, 0.72)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	b.add_theme_stylebox_override("normal", sb)
	var hv := sb.duplicate() as StyleBoxFlat
	hv.bg_color = sb.bg_color.lightened(0.16)
	hv.border_color = Color(0.95, 0.82, 0.50, 0.95)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	var dis := sb.duplicate() as StyleBoxFlat
	dis.bg_color = Color(0.16, 0.13, 0.12, 0.80)
	b.add_theme_stylebox_override("disabled", dis)
	b.add_theme_color_override("font_color", Color(0.96, 0.92, 0.83))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.86))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.93, 0.72))
	b.pressed.connect(cb)
	return b


func _make_label(txt: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 5
	hud_layer.name = "GridCityHUD"
	add_child(hud_layer)

	var top_style := _panel_style(Color(0.075, 0.085, 0.10, 0.90), Color(0.82, 0.66, 0.36, 0.86), 10, 12)
	var panel_style := _panel_style(Color(0.075, 0.085, 0.10, 0.88), Color(0.70, 0.57, 0.34, 0.80), 10, 10)

	# ---------------- 顶栏 ----------------
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 14
	top_bar.offset_right = -14
	top_bar.offset_top = 12
	top_bar.offset_bottom = 70
	top_bar.add_theme_stylebox_override("panel", top_style)
	hud_layer.add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 9)
	top_bar.add_child(top_row)
	top_row.add_child(_make_btn("◀ 水墨大世界 (Tab)", func(): back_to_world_map_requested.emit(), true, 0.0, 13))

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 1)
	stage_label = _make_label("", 15, Color(1.0, 0.89, 0.64))
	stats_label = _make_label("", 12, Color(0.74, 0.86, 0.80))
	title_box.add_child(stage_label)
	title_box.add_child(stats_label)
	top_row.add_child(title_box)

	zoom_label = _make_label("", 12, Color(0.72, 0.88, 0.84))
	zoom_label.custom_minimum_size = Vector2(168, 0)
	zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	zoom_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(zoom_label)

	for pair in [["① 苍原", 1], ["② 星汉", 2], ["③ 瀚雪", 3], ["④ 自由", 4]]:
		var sid: int = pair[1]
		top_row.add_child(_make_btn(pair[0], func(): apply_stage(sid), false, 68.0, 12))

	night_btn = _make_btn("昼夜 N", _on_night_button, false, 70.0, 12)
	top_row.add_child(night_btn)

	# ---------------- 左侧营建面板 ----------------
	var left_panel := PanelContainer.new()
	left_panel.anchor_left = 0.0
	left_panel.anchor_top = 0.0
	left_panel.anchor_right = 0.0
	left_panel.anchor_bottom = 0.0
	left_panel.offset_left = 14
	left_panel.offset_top = 80
	left_panel.offset_right = 14 + 254
	left_panel.offset_bottom = 80 + 478
	left_panel.add_theme_stylebox_override("panel", panel_style)
	hud_layer.add_child(left_panel)

	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 6)
	left_panel.add_child(left_col)
	left_col.add_child(_make_label("营  建  ·  1×1 地  块", 14, Color(1.0, 0.89, 0.64)))
	left_col.add_child(_make_label("普通建筑一律占 1 格，格心落位，90° 朝向", 11, Color(0.70, 0.76, 0.76)))
	cell_info_label = _make_label("指向：—（鼠标移到网格地块上）", 12, Color(0.92, 0.88, 0.72))
	cell_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cell_info_label.custom_minimum_size = Vector2(230, 34)
	left_col.add_child(cell_info_label)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	left_col.add_child(grid)
	for typ in palette_order:
		if not building_types.has(typ):
			continue
		var info: Dictionary = building_types[typ]
		var label := "%s\n1×1 · %s" % [String(info.get("label", typ)), String(info.get("category", ""))]
		var ktyp := String(typ)
		var b := _make_btn(label, func(): _select_build_type(ktyp), false, 112.0, 12)
		b.custom_minimum_size = Vector2(112, 42)
		b.toggle_mode = true
		b.tooltip_text = "%s｜占地 1×1 格｜%s" % [String(info.get("label", typ)), String(info.get("category", ""))]
		palette_btns[ktyp] = b
		grid.add_child(b)

	palette_sel_label = _make_label("", 12, Color(0.96, 0.84, 0.56))
	palette_sel_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	palette_sel_label.custom_minimum_size = Vector2(230, 34)
	left_col.add_child(palette_sel_label)
	var hint_a := _make_label("左键：点空地块建造\n右键：点建筑拆除\n左键拖动旋转 · 右键/中键拖动平移 · 滚轮缩放", 11, Color(0.68, 0.74, 0.75))
	left_col.add_child(hint_a)

	# ---------------- 底栏 ----------------
	var bot_bar := PanelContainer.new()
	bot_bar.anchor_left = 0.0
	bot_bar.anchor_right = 1.0
	bot_bar.anchor_top = 1.0
	bot_bar.anchor_bottom = 1.0
	bot_bar.offset_left = 14
	bot_bar.offset_right = -14
	bot_bar.offset_top = -64
	bot_bar.offset_bottom = -12
	bot_bar.add_theme_stylebox_override("panel", top_style)
	hud_layer.add_child(bot_bar)

	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 7)
	bot_bar.add_child(bot_row)
	bot_row.add_child(_make_btn("书院特写", func(): _focus_preset("yunjian_inside"), true, 0.0, 12))
	bot_row.add_child(_make_btn("酒楼宴席", func(): _focus_preset("yudeng_inside"), true, 0.0, 12))
	bot_row.add_child(_make_btn("水车动轮", func(): _focus_preset("baifu_wheel"), false, 0.0, 12))
	bot_row.add_child(_make_btn("1/3 九宫", func(): _focus_preset("min_third"), false, 0.0, 12))
	bot_row.add_child(_make_btn("望龙台", func(): _focus_preset("dragon_head"), false, 0.0, 12))
	bot_row.add_child(_make_btn("网格俯览", func(): _focus_preset("grid_top"), false, 0.0, 12))

	pano_btn = _make_btn("全景审图", func(): _on_pano_toggled(), false, 0.0, 12)
	pano_btn.toggle_mode = true
	bot_row.add_child(pano_btn)

	var sep := VSeparator.new()
	bot_row.add_child(sep)

	bot_row.add_child(_make_btn("＋快速建造 B", func(): _auto_build(), true, 0.0, 12))
	bot_row.add_child(_make_btn("▲石碑晋升 G", _on_stele_raise_button, false, 0.0, 12))
	bot_row.add_child(_make_btn("⟳ 朝向 R", func(): _rotate_selected(), false, 0.0, 12))
	frame_btn = _make_btn("可建格 F", func(): _toggle_frames(), false, 0.0, 12)
	frame_btn.toggle_mode = true
	frame_btn.button_pressed = true
	bot_row.add_child(frame_btn)

	var tip := _make_label("①格 1×1  ②轴对齐  ③点空建造 · 右键拆除", 12, Color(0.86, 0.80, 0.62))
	tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bot_row.add_child(tip)

	# ---------------- 顶部临时提示条 ----------------
	notice_panel = PanelContainer.new()
	notice_panel.anchor_left = 0.5
	notice_panel.anchor_right = 0.5
	notice_panel.anchor_top = 0.0
	notice_panel.anchor_bottom = 0.0
	notice_panel.offset_left = -250
	notice_panel.offset_right = 250
	notice_panel.offset_top = 80
	notice_panel.offset_bottom = 116
	notice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var n_style := _panel_style(Color(0.08, 0.07, 0.06, 0.92), Color(0.92, 0.74, 0.38, 0.92), 9, 8)
	notice_panel.add_theme_stylebox_override("panel", n_style)
	notice_label = _make_label("", 13, Color(1.0, 0.90, 0.66))
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_panel.add_child(notice_label)
	notice_panel.modulate.a = 0.0
	hud_layer.add_child(notice_panel)

	_refresh_hud()


func _notify(txt: String) -> void:
	if notice_panel == null:
		return
	notice_label.text = txt
	notice_panel.modulate.a = 1.0
	if notice_tween and notice_tween.is_valid():
		notice_tween.kill()
	notice_tween = create_tween()
	notice_tween.tween_interval(1.45)
	notice_tween.tween_property(notice_panel, "modulate:a", 0.0, 0.42)


func _refresh_hud() -> void:
	if stage_label == null:
		return
	var s_names := ["第一关 · 苍原初辟｜南北街区开放", "第二关 · 九霄星汉｜东区解锁", "第三关 · 瀚海雪岳｜西区解锁", "自由经营 · 九州同辉｜四区全开"]
	stage_label.text = s_names[current_stage - 1]
	var t_names := ["一阶·初立古碑", "二阶·飞檐碑亭", "三阶·通天宝顶"]
	var total_buildable := _total_buildable()
	stats_label.text = "已建 %d/%d · 可建空格 %d · 全图 %d/%d · 圣碑 %s" % [_built_count_unlocked(), _unlocked_buildable_count(), _unlocked_empty_count(), occupied.size(), total_buildable, t_names[stele_tier - 1]]
	var info: Dictionary = building_types.get(selected_build_type, {})
	palette_sel_label.text = "当前选择：%s（%s）\n朝向 %d° · 占地 1×1 · 格心落位" % [String(info.get("label", selected_build_type)), String(info.get("category", "")), selected_rot * 90]
	for typ in palette_btns.keys():
		var b: Button = palette_btns[typ]
		b.button_pressed = (String(typ) == selected_build_type)
		b.modulate = Color(1.0, 0.95, 0.72) if String(typ) == selected_build_type else Color(0.86, 0.86, 0.86)
	if night_btn:
		night_btn.modulate = Color(1.0, 0.86, 0.62) if night_mode else Color(0.88, 0.90, 0.92)
	if frame_btn:
		frame_btn.button_pressed = show_frames
		frame_btn.modulate = Color(1.0, 0.93, 0.72) if show_frames else Color(0.82, 0.82, 0.82)
	if pano_btn:
		pano_btn.button_pressed = panorama_unlocked
	_update_camera_transform()


# ==============================================================================
# 8. 自检（供命令行 --grid-selftest 与开发验收使用）
# ==============================================================================
func _node_local_ground_aabb(node: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if not mi or not mi.mesh:
			continue
		var box := mi.global_transform * mi.mesh.get_aabb()
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result


func _cell_center_from_node(node: Node3D) -> Vector3:
	if node.has_meta("grid_cell"):
		return _cell_to_world(node.get_meta("grid_cell") as Vector2i, build_y)
	return Vector3.ZERO


func _run_selftest(verbose: bool = true) -> bool:
	var errors: Array[String] = []
	var checks := 0

	# 1) 规格统计
	checks += 1
	if grid_n != 11 or not is_equal_approx(cell_m, 14.0):
		errors.append("规格应为 11×11 / 14m，实际 %dx%d / %.2fm" % [grid_n, grid_n, cell_m])
	var count_by_block := {}
	for c in cell_block.keys():
		var b := String(cell_block[c])
		count_by_block[b] = int(count_by_block.get(b, 0)) + 1
	checks += 1
	for zk in ["N", "S", "E", "W"]:
		if int(count_by_block.get(zk, 0)) != 9:
			errors.append("%s 街区格数应为 9，实际 %d" % [zk, int(count_by_block.get(zk, 0))])
	checks += 1
	if int(count_by_block.get("road", 0)) != 40:
		errors.append("道路格应为 40，实际 %d" % int(count_by_block.get("road", 0)))
	checks += 1
	if int(count_by_block.get("center", 0)) != 9:
		errors.append("中央圣坛格应为 9，实际 %d" % int(count_by_block.get("center", 0)))
	checks += 1
	for bk in ["NW", "NE", "SW", "SE"]:
		if int(count_by_block.get(bk, 0)) != 9:
			errors.append("%s 奇观格应为 9，实际 %d" % [bk, int(count_by_block.get(bk, 0))])
	checks += 1
	if _total_buildable() != 36:
		errors.append("可建 1×1 地块应为 36，实际 %d" % _total_buildable())

	# 2) 初始建筑合法性：16 座、无重叠、全在可建格、落于格心、90° 朝向
	var initial_count := 0
	var initial_cells := {}
	for item in initial_buildings:
		initial_count += 1
		var c := Vector2i(int(item["gx"]), int(item["gy"]))
		if _zone_of(c) == "":
			errors.append("初始建筑位于非可建格：%s" % str(item))
		if initial_cells.has(c):
			errors.append("初始建筑重叠：%s" % str(c))
		initial_cells[c] = true
	checks += 1
	if initial_count < 16 or occupied.size() != initial_count:
		errors.append("初始建筑数量应与 spec 一致且不少于 16 座，实际 spec=%d / occupied=%d" % [initial_count, occupied.size()])
	for item_cell in occupied.keys():
		var cell: Vector2i = item_cell
		var it: Dictionary = occupied[cell]
		var node: Node3D = it["node"]
		if not is_instance_valid(node):
			errors.append("建筑节点无效：%s" % str(cell))
			continue
		var cw := _cell_to_world(cell, build_y)
		checks += 1
		if node.position.distance_to(cw) > 0.001:
			errors.append("建筑未落在格心 %s：pos=%s vs %s" % [str(cell), str(node.position), str(cw)])
		checks += 1
		var rstep := node.rotation.y / (PI * 0.5)
		if absf(rstep - roundf(rstep)) > 0.001:
			errors.append("建筑未轴对齐（非 90° 倍数）%s：rot=%.4f" % [str(cell), node.rotation.y])
		checks += 1
		if node.scale.distance_to(Vector3.ONE) > 0.02:
			errors.append("建筑 scale 非 1：%s -> %s" % [str(cell), str(node.scale)])
		# 1×1 套件外轮廓不得越出 14m 格（允许 7.0m 半格，屋顶/旗帜可小幅探出但基座必须在内）
		var info: Dictionary = building_types.get(String(it["type"]), {})
		if String(info.get("source", "")) == "kit":
			var wb := _node_local_ground_aabb(node)
			checks += 1
			if wb.position.x < cw.x - 7.05 or wb.end.x > cw.x + 7.05 or wb.position.z < cw.z - 7.05 or wb.end.z > cw.z + 7.05:
				errors.append("1×1 套件越出 14m 格范围 %s：x[%.2f,%.2f] z[%.2f,%.2f]" % [str(cell), wb.position.x - cw.x, wb.end.x - cw.x, wb.position.z - cw.z, wb.end.z - cw.z])

	# 2.5) 三关开放度与圣碑成长：只统计已解锁街区内的建筑
	var old_stage := current_stage
	apply_stage(1, true)
	checks += 1
	if _built_count_unlocked() != 12 or stele_tier != 1:
		errors.append("第一关应开放 12 座、圣碑一阶；实际 built=%d tier=%d" % [_built_count_unlocked(), stele_tier])
	apply_stage(2, true)
	checks += 1
	if _built_count_unlocked() != 18 or stele_tier != 2:
		errors.append("第二关应开放 18 座、圣碑二阶；实际 built=%d tier=%d" % [_built_count_unlocked(), stele_tier])
	apply_stage(3, true)
	checks += 1
	if _built_count_unlocked() != 24 or stele_tier != 3:
		errors.append("第三关应开放 24 座、圣碑三阶；实际 built=%d tier=%d" % [_built_count_unlocked(), stele_tier])
	apply_stage(1, true)

	# 3) 禁建规则：占用格 / 道路 / 圣坛 / 奇观 / 未解锁东区
	var road_cell := Vector2i(3, 5)
	var center_cell := Vector2i(5, 5)
	var corner_cell := Vector2i(0, 0)
	var occupied_cell: Vector2i = occupied.keys()[0]
	for c in [road_cell, center_cell, corner_cell, occupied_cell]:
		checks += 1
		var r := _can_build_on_cell(c)
		if bool(r.get("ok", false)):
			errors.append("禁建格错误允许建造：%s" % str(c))
	# 东区第一关闭锁
	var e_cells: Array[Vector2i] = []
	for c in cell_zone.keys():
		if String(cell_zone[c]) == "E" and not occupied.has(c):
			e_cells.append(c)
	e_cells.sort_custom(func(a, b): return a.y * 100 + a.x < b.y * 100 + b.x)
	checks += 1
	if e_cells.size() < 2:
		errors.append("东区初始空格应至少保留 2 格供建造自检，实际 %d" % e_cells.size())
	apply_stage(1, true)
	checks += 1
	if bool(_can_build_on_cell(e_cells[0]).get("ok", false)):
		errors.append("第一关时东区空格不应可建")
	checks += 1
	if _build_on_cell(e_cells[0], "residence", 0) != null:
		errors.append("第一关锁定格竟然建造成功")
	checks += 1
	if occupied.has(e_cells[0]):
		errors.append("锁定格被占用")

	# 4) 第二关解锁东区后，在空格上实际建造两座 1×1 建筑并检查格心/朝向/占地
	apply_stage(2, true)
	var before_count := occupied.size()
	checks += 1
	if not bool(_can_build_on_cell(e_cells[0]).get("ok", false)):
		errors.append("第二关东区空格仍不可建：%s" % str(_can_build_on_cell(e_cells[0])))
	var node1 := _build_on_cell(e_cells[0], "residence", 1)
	checks += 1
	if node1 == null or not occupied.has(e_cells[0]):
		errors.append("合法空格建造失败")
	else:
		var cw1 := _cell_to_world(e_cells[0], build_y)
		checks += 1
		if node1.position.distance_to(cw1) > 0.001:
			errors.append("新建筑未落在格心")
		checks += 1
		if absf(node1.rotation.y - PI * 0.5) > 0.001:
			errors.append("R 旋转 90° 未生效：%.4f" % node1.rotation.y)
		checks += 1
		if occupied.size() != before_count + 1:
			errors.append("建造后占用数量错误")
		checks += 1
		if _build_on_cell(e_cells[0], "shop", 0) != null:
			errors.append("同一格重复建造竟然成功")
		checks += 1
		if (buildable_frames[e_cells[0]] as Node3D).visible:
			errors.append("建筑落位后可建格金框未隐藏")
	checks += 1
	if _build_on_cell(e_cells[1], "residence", 0) == null:
		errors.append("相邻空格建造失败")
	else:
		checks += 1
		var diff: Vector2 = _cell_center_xz(e_cells[0]) - _cell_center_xz(e_cells[1])
		if absf(absf(diff.x) - cell_m) > 0.001 and absf(absf(diff.y) - cell_m) > 0.001:
			errors.append("相邻 1×1 格中心间距不是 14m：%s" % str(diff))

	# 5) 格坐标 ↔ 世界坐标往返与 1×1 邻格间距（覆盖全部 121 格）
	for gx in grid_n:
		for gy in grid_n:
			var c := Vector2i(gx, gy)
			var w := _cell_to_world(c, build_y)
			var back := _world_xz_to_cell(w.x, w.z)
			checks += 1
			if back != c:
				errors.append("格↔世界坐标往返失败：%s -> %s" % [str(c), str(back)])
	checks += 1
	if (_cell_center_xz(Vector2i(0, 0)) - _cell_center_xz(Vector2i(1, 0))).length() != cell_m:
		errors.append("相邻格中心间距应为 14m")

	# 6) 拆除释放格并恢复金框
	if occupied.has(e_cells[0]):
		checks += 1
		if not _demolish_cell(e_cells[0]):
			errors.append("拆除已建建筑失败")
		checks += 1
		if occupied.has(e_cells[0]):
			errors.append("拆除后仍占用格")
		checks += 1
		if not (buildable_frames[e_cells[0]] as Node3D).visible:
			errors.append("拆除后可建格金框未恢复")
	if occupied.has(e_cells[1]):
		_demolish_cell(e_cells[1])
	checks += 1
	if occupied.size() != before_count:
		errors.append("自检清理后占用数量未还原：%d vs %d" % [occupied.size(), before_count])

	# 7) 恢复现场
	apply_stage(old_stage, true)
	_focus_preset("min_third" if old_stage == 1 else "min_third")
	_refresh_hud()

	if verbose:
		if errors.is_empty():
			print("[GRID_SELFTEST] PASS  checks=%d  occupied=%d  buildable=%d  (11×11 / 14m / 36 可建格 / 1×1)" % [checks, occupied.size(), _total_buildable()])
		else:
			print("[GRID_SELFTEST] FAIL  checks=%d  errors=%d" % [checks, errors.size()])
			for e in errors:
				print("  - " + e)
	return errors.is_empty()


func _run_selftest_or_quit() -> void:
	var ok := _run_selftest(true)
	if not ok:
		print("GRID_SELFTEST_FAILED")
		get_tree().quit(2)
	else:
		print("GRID_SELFTEST_OK")
		get_tree().quit(0)


# ==============================================================================
# 9. 显隐控制（供主场景切换）
# ==============================================================================
func set_map_active(on: bool) -> void:
	visible = on
	set_process(on)
	set_process_unhandled_input(on)
	if not on:
		lmb_down = false
		rmb_down = false
		lmb_drag = false
		rmb_drag = false
		_clear_hover()
	if camera:
		camera.current = on
	if hud_layer:
		hud_layer.visible = on
