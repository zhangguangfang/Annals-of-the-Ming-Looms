extends Node
## 《负岳》双地图总控场景
## 大世界 2D 水墨选关地图 <-> 神兽背上九宫里坊 1×1 网格 3D 城建小地图
## 支持命令行：--autotest（实机截图自检）、--grid-selftest（网格规则自检）

const GRID_CITY_SCRIPT := preload("res://scripts/BixiGridCityMap3D.gd")

var world_map_ui: CanvasLayer
var world_map: WorldMap2D
var grid_city_map: BixiGridCityMap3D
var fade_rect: ColorRect
var bgm_player: AudioStreamPlayer
var in_3d_mode := false


func _ready() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.stream = load("res://Fuyue_Audio/Cloudrise.ogg")
	bgm_player.volume_db = -8.0
	bgm_player.autoplay = true
	add_child(bgm_player)

	grid_city_map = GRID_CITY_SCRIPT.new() as BixiGridCityMap3D
	grid_city_map.name = "BixiGridCityMap3D"
	add_child(grid_city_map)
	grid_city_map.back_to_world_map_requested.connect(_switch_to_world_map)

	world_map_ui = CanvasLayer.new()
	world_map_ui.layer = 10
	add_child(world_map_ui)

	world_map = WorldMap2D.new()
	world_map.name = "WorldMap2D"
	world_map_ui.add_child(world_map)
	world_map.enter_stage_requested.connect(_enter_3d_stage)

	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 30
	add_child(fade_layer)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.08, 0.08, 0.09, 0.0)
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade_rect)

	# 默认展示第一张水墨大世界选关地图
	grid_city_map.set_map_active(false)
	world_map_ui.visible = true

	var args := OS.get_cmdline_user_args()
	if "--grid-selftest" in args:
		_run_grid_selftest.call_deferred()
	elif "--autotest" in args:
		_run_automated_capture.call_deferred()


func _enter_3d_stage(stage_id: int) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.24)
	await tw.finished
	world_map_ui.visible = false
	grid_city_map.set_map_active(true)
	grid_city_map.night_mode = false
	grid_city_map.apply_stage(stage_id)
	if stage_id == 3:
		grid_city_map._focus_preset("dragon_head")
	else:
		grid_city_map._focus_preset("min_third")
	in_3d_mode = true
	create_tween().tween_property(fade_rect, "color:a", 0.0, 0.28)


func _switch_to_world_map() -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.22)
	await tw.finished
	grid_city_map.set_map_active(false)
	world_map.reload_progress()   # 3D 城邦中通关后回到大地图：对应区域迷雾永久消失
	world_map_ui.visible = true
	in_3d_mode = false
	create_tween().tween_property(fade_rect, "color:a", 0.0, 0.25)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		if in_3d_mode:
			_switch_to_world_map()
		else:
			_enter_3d_stage(world_map.current_stage)


func _save_viewport(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(path)


func _run_grid_selftest() -> void:
	var ok := grid_city_map._run_selftest(true)
	print("GRID_SELFTEST_OK" if ok else "GRID_SELFTEST_FAILED")
	get_tree().quit(0 if ok else 2)


func _run_automated_capture() -> void:
	# ---------- 第一张地图：2D 水墨大世界（沿用已交付成果，仅回归确认未受影响） ----------
	await get_tree().create_timer(0.8).timeout
	await _save_viewport("res://renders/Grid_Live_00_WorldMap2D.png")

	world_map.select_and_jump_to(2, false)
	await get_tree().create_timer(0.42).timeout
	await _save_viewport("res://renders/Grid_Live_00b_WorldMapJump.png")
	await get_tree().create_timer(0.75).timeout

	# ---------- 第二张地图：九宫里坊 1×1 网格小地图 ----------
	world_map_ui.visible = false
	grid_city_map.set_map_active(true)
	grid_city_map.night_mode = false
	grid_city_map.apply_stage(1, true)
	grid_city_map._update_stage_lighting()

	# 1) 第一关最小常规视距（全视约 1/3 九宫，格线、建筑 1×1 对齐、可建金框清晰）
	grid_city_map._focus_preset("min_third")
	await get_tree().create_timer(0.50).timeout
	await _save_viewport("res://renders/Grid_Live_01_Stage1_MinThird.png")

	# 2) 网格俯览（第一关：东、西街区仍被祥云封界）
	grid_city_map._focus_preset("grid_top")
	await get_tree().create_timer(0.45).timeout
	await _save_viewport("res://renders/Grid_Live_02_GridTop_Stage1_LockedEW.png")

	# 3) 最大缩放：看进云笺书院讲堂内部（北区格心 1×1 建筑）
	grid_city_map._focus_preset("yunjian_inside")
	await get_tree().create_timer(0.38).timeout
	await _save_viewport("res://renders/Grid_Live_03_Yunjian_Interior.png")

	# 4) 第二关 + 夜间：看进鱼灯酒楼一二层宴席与锦鲤花灯
	grid_city_map.apply_stage(2, true)
	grid_city_map.night_mode = true
	grid_city_map._update_stage_lighting()
	grid_city_map._focus_preset("yudeng_inside")
	await get_tree().create_timer(0.45).timeout
	await _save_viewport("res://renders/Grid_Live_04_Yudeng_NightInterior.png")

	# 5) 第二关白天：高空星河与西端云中龙首、望龙台
	grid_city_map.night_mode = false
	grid_city_map.apply_stage(2, true)
	grid_city_map._update_stage_lighting()
	grid_city_map._focus_preset("dragon_head")
	await get_tree().create_timer(0.50).timeout
	await _save_viewport("res://renders/Grid_Live_05_WestDragonHead_Stage2.png")

	# 6) 第三关 + 网格俯览：东西街区全部解锁、三阶通天圣碑、大漠雪山身下世界
	grid_city_map.night_mode = false
	grid_city_map.apply_stage(3, true)
	grid_city_map._update_stage_lighting()
	grid_city_map._focus_preset("grid_top")
	await get_tree().create_timer(0.55).timeout
	await _save_viewport("res://renders/Grid_Live_06_Stage3_GridTop_FullUnlocked.png")

	# 7) 第三关最小常规视距：全解锁九宫街坊与通天圣碑近景
	grid_city_map._focus_preset("min_third")
	await get_tree().create_timer(0.45).timeout
	await _save_viewport("res://renders/Grid_Live_07_Stage3_MinThird.png")

	print("GODOT_GRID_AUTOTEST_COMPLETE")
	get_tree().quit(0)
