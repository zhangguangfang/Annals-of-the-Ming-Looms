extends SceneTree

# 验收局内 Esc 暂停菜单、设置、随时存档与局内读档。

var game
var saves
var settings
var failed := false
const TEST_SAVE_DIR := "user://saves_pause_selftest"


func check(ok: bool, label: String) -> void:
	if ok:
		print("[PASS] ", label)
	else:
		failed = true
		printerr("[FAIL] ", label)


func send_key(target, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	target._unhandled_input(event)


func press_text(host: Node, caption: String) -> bool:
	for button in host.find_children("*", "Button", true, false):
		if button.text == caption and button.is_visible_in_tree() and not button.disabled:
			button.pressed.emit()
			return true
	return false


func push_key(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	root.push_input(event, true)


func click_control(control: Control) -> void:
	var center := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	root.push_input(motion, true)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = center
		event.global_position = center
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	saves = root.get_node("SaveManager")
	settings = root.get_node("Settings")
	var original_dir: String = saves.save_dir
	saves.save_dir = TEST_SAVE_DIR
	DirAccess.make_dir_recursive_absolute(TEST_SAVE_DIR)
	for slot in ["auto", "slot_1", "slot_2", "slot_3"]:
		saves.delete_slot(slot)
	game = load("res://scenes/Grid9x9Demo.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.prologue.finish()
	await process_frame
	game.paused = false
	game.time_speed = 1.0
	game.silver = 250.0
	game.grain = 48.0
	game.artisans = 4
	game.court_exam = 67.0
	game._refresh_all_ui()

	# 1. Esc 打开暂停菜单并冻结经营
	send_key(game, KEY_ESCAPE)
	await process_frame
	check(game.pause_menu != null and game.pause_menu.visible and game.paused, "Esc 打开暂停菜单并暂停游戏")
	check(game.pause_menu.page == "root" and bool(game._modal_blocking()), "暂停主页拦截地图与镜头操作")
	var root_labels: Array = []
	for button in game.pause_menu.find_children("*", "Button", true, false):
		if button.is_visible_in_tree():
			root_labels.append(String(button.text))
	check(root_labels.has("继续游戏") and root_labels.has("存档") and root_labels.has("读档") and root_labels.has("设置") and root_labels.has("退出游戏"), "暂停主页包含继续、存档、读档、设置、退出")
	var era_before: float = game.era_elapsed
	var timer_before: float = game.season_timer
	var court_before: float = game.court_remaining
	var silver_before: float = game.silver
	var grain_before: float = game.grain
	var season_before: int = game.season_count
	game._process(2.0)
	check(
		is_equal_approx(game.era_elapsed, era_before)
		and is_equal_approx(game.season_timer, timer_before)
		and is_equal_approx(game.court_remaining, court_before)
		and is_equal_approx(game.silver, silver_before)
		and is_equal_approx(game.grain, grain_before)
		and game.season_count == season_before,
		"暂停菜单打开期间时间、库银、粮食与交期全部冻结"
	)

	# 2. 设置页与 Esc 分层返回
	game.pause_menu._show_page("settings")
	await process_frame
	check(game.pause_menu.page == "settings" and game.pause_menu.visible and game.paused, "从暂停菜单进入设置仍保持暂停")
	var sliders: Array = game.pause_menu.find_children("*", "HSlider", true, false)
	var options: Array = game.pause_menu.find_children("*", "OptionButton", true, false)
	check(sliders.size() == 7 and options.size() == 4, "设置页提供声音、画面、镜头与游戏选项")
	var old_volume := float(settings.get_value("master_volume"))
	var old_scale := float(settings.get_value("ui_scale"))
	var volume_slider: HSlider = sliders[0]
	volume_slider.value = 55.0
	check(is_equal_approx(float(settings.get_value("master_volume")), 55.0), "设置页滑杆即时写入并生效")
	volume_slider.value = old_volume
	settings.set_value("ui_scale", 1.05)
	await process_frame
	check(is_equal_approx(float(settings.get_value("ui_scale")), 1.05) and is_equal_approx(root.content_scale_factor, 1.05), "暂停内调整界面缩放立即生效")
	settings.set_value("ui_scale", old_scale)
	await process_frame
	send_key(game, KEY_ESCAPE)
	check(game.pause_menu.page == "root" and game.pause_menu.visible and game.paused, "设置页按 Esc 返回暂停主页且不恢复计时")

	# 3. 暂停菜单存档
	game.pause_menu._show_page("save")
	await process_frame
	check(game.pause_menu.page == "save" and game.pause_menu.save_buttons.size() == 3 and game.pause_menu.save_buttons.has("slot_2"), "暂停菜单列出三个手动存档位")
	check(game.pause_menu.save_buttons.values().all(func(btn: Button) -> bool: return not btn.disabled), "正常经营时随时可存档")
	game.pause_menu.save_buttons["slot_2"].pressed.emit()
	await process_frame
	check(saves.slot_exists("slot_2") and not saves.slot_exists("slot_1"), "暂停菜单将进度写入指定档案")
	var payload: Dictionary = saves.load_slot("slot_2")
	var meta: Dictionary = payload.get("meta", {})
	check(
		not payload.is_empty()
		and int(meta.get("silver", 0)) == 250
		and int(meta.get("grain", 0)) == 48
		and int(meta.get("artisans", 0)) == 4
		and int(meta.get("court_exam", 0)) == 67
		and int(meta.get("grid_size", 0)) == 9,
		"存档记录当前四维资源与地图尺寸"
	)
	check(game.pause_menu._status_text.contains("已保存") and game.pause_menu.save_buttons["slot_2"].text == "覆盖", "保存后提示成功并更新为覆盖")
	send_key(game, KEY_ESCAPE)
	check(game.pause_menu.page == "root" and game.pause_menu.visible and game.paused, "存档页按 Esc 返回暂停主页")

	# 4. 局内读档
	game.pause_menu._show_page("load")
	await process_frame
	check(game.pause_menu.page == "load" and game.pause_menu.load_buttons.size() == 4, "读档页列出自动档与三个手动档")
	check(not game.pause_menu.load_buttons["slot_2"].disabled and game.pause_menu.load_buttons["slot_1"].disabled and game.pause_menu.load_buttons["auto"].disabled, "读档页启用已有档并禁用空档")
	var old_game = game
	game.silver = 777.0
	game.grain = 1.0
	game.artisans = 1
	game.pause_menu.load_buttons["slot_2"].pressed.emit()
	await scene_changed
	var loaded = current_scene
	loaded.set_process(false)
	await process_frame
	check(loaded != null and loaded != old_game and loaded.GRID_N == 9, "局内读档加载对应地图场景")
	check(
		not loaded.pause_menu.visible and not loaded.paused
		and is_equal_approx(loaded.silver, 250.0) and is_equal_approx(loaded.grain, 48.0)
		and loaded.artisans == 4 and is_equal_approx(loaded.court_exam, 67.0),
		"局内读档恢复资源并恢复正常计时"
	)
	loaded._refresh_all_ui()

	# 5. 关闭菜单恢复原先的暂停 / 倍速状态
	loaded.paused = false
	loaded.time_speed = 5.0
	var resume_era: float = loaded.era_elapsed
	send_key(loaded, KEY_ESCAPE)
	check(loaded.pause_menu.visible and loaded.paused, "再次按 Esc 打开暂停菜单")
	loaded._process(1.0)
	check(is_equal_approx(loaded.era_elapsed, resume_era), "五倍速下打开暂停菜单同样冻结时钟")
	send_key(loaded, KEY_ESCAPE)
	check(not loaded.pause_menu.visible and not loaded.paused and is_equal_approx(loaded.time_speed, 5.0), "Esc 关闭暂停菜单并恢复五倍速")
	loaded._process(0.4)
	check(loaded.era_elapsed > resume_era, "关闭暂停菜单后经营继续推进")
	loaded.paused = true
	loaded.time_speed = 1.0
	send_key(loaded, KEY_ESCAPE)
	send_key(loaded, KEY_ESCAPE)
	check(not loaded.pause_menu.visible and loaded.paused, "关闭暂停菜单会保留原先的手动暂停状态")
	loaded.paused = false

	# 5b. 真实输入路径：Esc 进入、鼠标点击存档/继续
	push_key(KEY_ESCAPE)
	await process_frame
	check(loaded.pause_menu.visible and loaded.paused, "真实 Esc 按键事件打开暂停菜单")
	var save_menu_btn: Button = null
	for button in loaded.pause_menu.find_children("*", "Button", true, false):
		if button.text == "存档" and button.is_visible_in_tree():
			save_menu_btn = button
			break
	check(save_menu_btn != null, "暂停主页存在可点击的存档按钮")
	if save_menu_btn != null:
		click_control(save_menu_btn)
	await process_frame
	check(loaded.pause_menu.page == "save" and loaded.pause_menu.visible, "鼠标点击存档按钮进入存档页")
	var back_btn: Button = null
	for button in loaded.pause_menu.find_children("*", "Button", true, false):
		if button.text == "返回" and button.is_visible_in_tree():
			back_btn = button
			break
	if back_btn != null:
		click_control(back_btn)
	await process_frame
	var resume_btn: Button = null
	for button in loaded.pause_menu.find_children("*", "Button", true, false):
		if button.text == "继续游戏" and button.is_visible_in_tree():
			resume_btn = button
			break
	if resume_btn != null:
		click_control(resume_btn)
	await process_frame
	check(not loaded.pause_menu.visible and not loaded.paused, "鼠标点击继续游戏返回沙盘")

	# 6. Esc 先关闭建造窗口，再打开暂停菜单
	loaded._set_build_open(true)
	send_key(loaded, KEY_ESCAPE)
	check(not loaded.build_window.visible and not loaded.pause_menu.visible and not loaded.paused, "有建造窗口时 Esc 先退出建造")
	send_key(loaded, KEY_ESCAPE)
	check(loaded.pause_menu.visible and loaded.paused, "再按 Esc 打开暂停菜单")
	send_key(loaded, KEY_ESCAPE)
	check(not loaded.pause_menu.visible and not loaded.paused, "关闭暂停菜单返回沙盘")

	# 7. 事件抉择期间可暂歇，但禁止带着未决事件存档
	loaded._show_event_modal(
		"暂停菜单测试事件",
		"未处理抉择前可以暂停查看设置，但不能把未决事件写入存档。",
		[{"label": "知道了", "cb": func() -> void: pass}],
		loaded.COL_GOLD
	)
	check(loaded.modal_host.visible and not loaded.paused, "事件弹窗出现且按原规则计时")
	send_key(loaded, KEY_ESCAPE)
	check(loaded.pause_menu.visible and loaded.paused, "事件抉择期间按 Esc 打开暂停菜单并暂停")
	loaded.pause_menu._show_page("save")
	await process_frame
	check(loaded.pause_menu.save_buttons["slot_1"].disabled and loaded.pause_menu.save_buttons["slot_3"].disabled and not String(loaded._save_block_reason()).is_empty(), "未决事件期间禁用存档并说明原因")
	send_key(loaded, KEY_ESCAPE)
	send_key(loaded, KEY_ESCAPE)
	check(not loaded.pause_menu.visible and not loaded.paused and loaded.modal_host.visible, "关闭暂停菜单后事件仍在且继续计时")
	check(press_text(loaded.modal_host, "知道了"), "可继续处理原事件")
	await process_frame
	check(not loaded.modal_host.visible, "事件处理完毕后弹窗收起")

	# 8. 演示档禁用存档
	loaded.demo_session = true
	loaded._open_pause_menu("save")
	await process_frame
	check(loaded.pause_menu.visible and loaded.pause_menu.save_buttons["slot_1"].disabled and String(loaded._save_block_reason()).contains("演示"), "演示档在暂停菜单中禁用存档")
	loaded._close_pause_menu()
	loaded.demo_session = false

	# 9. 退出确认页
	loaded._open_pause_menu("quit")
	await process_frame
	check(loaded.pause_menu.page == "quit" and loaded.pause_menu.visible and press_text(loaded.pause_menu, "取消") and loaded.pause_menu.page == "root", "退出游戏需二次确认且可取消")
	if loaded.pause_menu.quit_requested.is_connected(loaded._quit_from_pause):
		loaded.pause_menu.quit_requested.disconnect(loaded._quit_from_pause)
	var quit_hits := [0]
	loaded.pause_menu.quit_requested.connect(func() -> void: quit_hits[0] += 1)
	loaded.pause_menu._show_page("quit")
	await process_frame
	check(press_text(loaded.pause_menu, "确认退出") and int(quit_hits[0]) == 1, "确认退出触发退出信号")
	loaded._close_pause_menu()
	check(not loaded.pause_menu.visible and not loaded.paused, "取消退出后返回沙盘")

	loaded.sound.stop_all()
	loaded.queue_free()
	await process_frame
	for slot in ["auto", "slot_1", "slot_2", "slot_3"]:
		saves.delete_slot(slot)
	saves.save_dir = original_dir
	await create_timer(0.4).timeout
	quit(1 if failed else 0)
