extends SceneTree

# Exercise player entry points and the real JSON codec with a private test slot.
const TITLE := "res://scenes/TitleScreen.tscn"
var failed := false
var saves


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, message: String) -> void:
	failed = failed or not ok
	print("[PASS] " if ok else "[FAIL] ", message)


func shot(tag: String) -> void:
	var dir := OS.get_environment("MING_V4_SHOTS")
	if dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(800, 450, Image.INTERPOLATE_LANCZOS)
	image.save_png(dir.path_join(tag + ".png"))


func run() -> void:
	saves = root.get_node("SaveManager")
	check(ProjectSettings.get_setting("application/run/main_scene") == TITLE, "F5 从主菜单开始")
	for side in [24, 9]:
		change_scene_to_file(TITLE)
		await scene_changed
		var title = current_scene
		await process_frame
		if side == 24:
			await shot("title")
			for tab in ["settings", "demo", "load"]:
				title._on_menu_pressed(tab)
				await process_frame
				check(title._modal_layer.visible, "主菜单 " + tab)
				title._close_modal()
			title._on_menu_pressed("credits")
			await process_frame
			var book: Control = title._encyclopedia
			check(book != null and book.visible and book._catalog.item_count == 74, "主菜单史料与制作打开服饰百科")
			if book != null:
				book.credits_requested.emit()
				check(title._modal_layer.visible and not book.visible, "百科打开制作名单")
				title._close_modal()
				check(book.visible and not title._modal_layer.visible, "制作名单返回百科")
				book.closed.emit()
		title._on_menu_pressed("new" if side == 24 else "classic")
		await process_frame
		if side == 24:
			title._finish_title_intro()
			await process_frame
			check(title._story_active, "进入配音开场")
			title._story._finish_story()
		else:
			title._skip_all_intro()
		await scene_changed
		var game = current_scene
		game.set_process(false)
		check(game.GRID_N == side and game.prologue != null and game.prologue.step == 1, "开场衔接教学 %d" % side)
		check(game.prologue.site == Vector2i(3, 5) + game.town_offset, "教学位置跟随地图")
		game.prologue.finish()
		await process_frame
		await shot("city%d" % side)
		if side == 24:
			await exercise_city(game)
	var demos: Array = saves.list_demo_saves()
	check(demos.size() == 3, "三个演示档均可用")
	for meta in demos:
		var payload: Dictionary = saves.load_demo(meta.demo_id)
		change_scene_to_file(TITLE)
		await scene_changed
		current_scene._load_payload(payload, true)
		await scene_changed
		var game = current_scene
		game.set_process(false)
		check(game.demo_session and game.GRID_N == 9 and game.era_index == int(meta.era_index) and game.prologue == null, "旧档进入对应朝代 " + meta.era_short)
		check(game.occupied.values().any(func(rec): return rec.id == "silk_market"), "保留绸缎市集")
		check(saves.save_game(game, "v4_selftest").is_empty(), "演示不会写入正常进度")
		game._process(0.1)
		game.sound.stop_all()
		await process_frame
	current_scene.queue_free()
	await process_frame
	await create_timer(0.5).timeout
	quit(1 if failed else 0)


func exercise_city(game) -> void:
	game._set_free_build(true)
	game._set_build_open(true)
	var wall := Vector2i(20, 20)
	game.selected_build_id = "wall"
	for x in [-1, 0, 1]:
		game._on_cell_clicked(wall + Vector2i(x, 0))
	game.selected_build_id = "gate"
	game._on_cell_clicked(wall)
	check(game.occupied[wall].id == "gate", "点选直墙改建城门")
	var field := Vector2i(22, 21)
	for kind in ["grain_field", "cotton_field"]:
		game.selected_build_id = kind
		game._on_cell_clicked(field)
	check(game.occupied[field].id == "cotton_field", "远端改种棉田")
	game._set_build_open(false)
	game._adjust_staffing(field, -1)
	var tree := Vector2i(23, 23)
	game.next_nature["forest"] = 2
	game._build_at(tree, "forest")
	check(game.meadow_plants.clearings.get_pixelv(tree).r == 1.0, "最远角草木遮罩")
	game._build_at(Vector2i(17, 20), "silk_market")
	game._build_at(Vector2i(17, 21), "market_stalls")
	game._process_construction(game._year_seconds())
	check(game.civilian_orders.size() == 6, "两个市集各增加两单")
	game.cam_zoom = 36.0
	game._update_camera()
	await process_frame
	await shot("overview")
	if OS.get_environment("MING_V4_SHOTS") != "":
		game.set_process(true)
		for i in 60:
			await process_frame
		var start := Time.get_ticks_usec()
		for i in 180:
			await process_frame
		print("24x24 FPS (180 frames): ", 180000000.0 / (Time.get_ticks_usec() - start))
		game.set_process(false)
	game.previous_speed = 5.0
	var slot := "v4_selftest_" + str(OS.get_process_id())
	check(not saves.save_game(game, slot).is_empty(), "写入独立测试档")
	game.silver = 123.0
	check(not saves.save_game(game, slot).is_empty(), "再次写入已有档")
	var payload: Dictionary = saves.load_slot(slot)
	saves.delete_slot(slot)
	if payload.is_empty():
		check(false, "存档可读取")
		return
	change_scene_to_file(TITLE)
	await scene_changed
	current_scene._load_payload(payload, false)
	await scene_changed
	var loaded = current_scene
	loaded.set_process(false)
	check(loaded.GRID_N == 24 and loaded.silver == 123.0 and loaded.previous_speed == 5.0, "读档自动选择新城、还原进度")
	check(loaded.occupied[tree].style == 2 and loaded.occupied[wall].id == "gate", "还原景观样式和城门")
	check(loaded.occupied[field].staff_target == 0 and not loaded.occupied[field].active, "还原手动派工")
	loaded._demolish_at(tree)
	check(loaded.meadow_plants.clearings.get_pixelv(tree).r == 0.0, "拆除恢复远端植被")
	loaded.sound.stop_all()
