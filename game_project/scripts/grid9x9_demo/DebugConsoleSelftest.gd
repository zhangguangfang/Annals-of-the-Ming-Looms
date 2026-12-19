extends SceneTree

var game
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
	print("[PASS] " if ok else "[FAIL] ", message)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_input(event)

func _run() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	game = load("res://scenes/Grid9x9Demo.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.compendium.set_storage_path("user://debug_console_test.json", false)
	var panel = game.debug_console
	panel.launcher.pressed.emit()
	await process_frame
	check(panel.visible and panel.buttons.values().all(func(b): return b.disabled), "序章调试单不干扰教学")
	key(KEY_ESCAPE)
	game.prologue.finish()
	key(KEY_F10)
	var clock: float = game.court_remaining
	for i in 4:
		await process_frame
	check(panel.visible and game.court_remaining == clock, "控制台暂停计时")
	check(panel.buttons.size() == game.DESK_SCRIPT.FORMS.size(), "图鉴形制全部可选")
	check(panel.buttons.values().all(func(b): return not b.disabled and panel.get_global_rect().encloses(b.get_global_rect())), "所有订单按钮均在屏幕内")
	check(panel.get_global_rect().encloses(game.lock_resources_btn.get_global_rect()), "资源锁999按钮在屏幕内")
	game.lock_resources_btn.button_pressed = true
	check(game.lock_resources and game.silver == 999.0 and game.grain == 999.0 and game.inv.values().all(func(v): return int(v) == 999), "控制台开启资源锁999立即锁定库银口粮与全部物料")
	game.free_build_btn.button_pressed = false
	check(game._build_at(Vector2i(0, 6), "pagoda") and game.silver == 999.0, "开启资源锁999时高价建造后库银保持999")
	game._demolish_at(Vector2i(0, 6))
	game._settle_season()
	check(game.silver == 999.0 and game.grain == 999.0 and game.grain_status == "abundant" and game.inv.values().all(func(v): return int(v) == 999), "季结后所有资源仍锁定999")
	var saved: Dictionary = game.capture_save_state()
	game.lock_resources_btn.button_pressed = false
	game.silver = 120.0
	game.inv["cotton"] = 5
	game._apply_save_state(saved)
	await process_frame
	check(game.lock_resources and game.silver == 999.0 and game.inv["cotton"] == 999, "存读档保留资源锁999状态")
	game.lock_resources_btn.button_pressed = false
	game._build_at(Vector2i(0, 6), "grain_field")
	check(not game.lock_resources and game.silver == 989.0, "关闭资源锁999后资源恢复正常扣减")
	game._demolish_at(Vector2i(0, 6))
	game.free_build_btn.button_pressed = true
	check(game.free_build, "控制台开启自由建造")
	key(KEY_F10)
	check(not panel.visible, "快捷键关闭控制台")
	game.paused = true
	game.silver = 1000
	game.artisans = 4
	game.artisan_capacity = 4
	game._build_at(Vector2i(2, 2), "loom")
	game._build_at(Vector2i(3, 2), "embroidery_tailor")
	game._build_at(Vector2i(2, 3), "jacquard_loom")
	game._process_construction(game._year_seconds() + 0.1)
	var original: Dictionary = game.court_order.duplicate(true)
	var exam: float = game.court_exam
	game.court_remaining = 0
	game.court_failed = true
	for form in game.DESK_SCRIPT.FORMS:
		panel.open()
		panel.buttons[form.id].pressed.emit()
		var desk = game.desk_modal
		var report: Dictionary = desk._evaluate()
		check(not panel.visible and desk.visible and report.is_court and report.sel.form == form.id and report.ritual_errors.is_empty(), "%s 官样核验 %s" % [form.label, report.ritual_errors])
		desk._submit_btn.pressed.emit()
		if game.modal_host.visible:
			for btn in game.modal_host.get_child(-1).find_children("*", "Button", true, false):
				if btn.text == "确认扣料并排产":
					btn.pressed.emit()
					break
		if game.production_queue.size() != 1:
			check(false, "排产失败 " + form.id)
			break
		for tick in 15:
			game._process_production(1.0)
			if game.production_queue.is_empty():
				break
		check(game.production_queue.is_empty() and not game.compendium.find_entry_for_form(form.id).is_empty(), form.label + " 交付入鉴")
	check(game.court_order == original and not game.court_done and game.court_failed and not game.court_fabric_done and game.court_exam == exam, "独立交付，不改动主线敕令和考成")
	game.sound.stop_all()
	await create_timer(0.4).timeout
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
