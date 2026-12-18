extends SceneTree

var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("[FAIL] ", message)
	else:
		print("[PASS] ", message)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var packed := load("res://scenes/Grid9x9Demo.tscn") as PackedScene
	var demo = packed.instantiate()
	root.add_child(demo)
	await process_frame
	var lesson = demo.prologue
	var clock: float = demo.court_remaining
	demo._process(360.0)
	check(demo.court_remaining == clock and demo.era_elapsed == 0 and demo.season_timer == 0, "读对白不消耗正式时间")
	for i in 5:
		var pixel: Vector2 = demo.camera.unproject_position(demo._cell_to_world(lesson.site))
		demo._handle_world_click(pixel, false)
		check(lesson.step == i + 1, "点选金框 %d" % i)
	check(demo.silver == 9 and demo.grain == 33 and demo.artisan_capacity == 5, "建造支出、磨粮、入籍席位")
	lesson.action.pressed.emit()
	var desk = demo.desk_modal
	check(desk.visible and desk._current_selection().dye == "plain", "打开素绢，等待玩家染色")
	var exam: float = demo.court_exam
	desk._submit_btn.pressed.emit()
	check(lesson.rescued and demo.court_exam == exam and lesson.step == 5, "首次交错，掌柜救场")
	desk.hide()
	lesson.action.pressed.emit()
	desk._fabric_dye_btns[desk._find_index(desk.DYES, "id", "crimson")].pressed.emit()
	desk._submit_btn.pressed.emit()
	check(lesson.step == 6 and lesson.supplies.raw_silk == 0, "绯绢织成")
	desk._finish_receipt()
	lesson.action.pressed.emit()
	check(desk._page == 4 and desk._current_selection().badge == "none", "留给玩家亲选补子")
	desk._badge_btns[1].pressed.emit()
	desk._submit_btn.pressed.emit()
	check(lesson.step == 7 and demo.silver == 89 and demo.garment_stock.size() == 1, "嘉奖与成衣归档")
	desk._finish_receipt()
	lesson.action.pressed.emit()
	check(demo.prologue == null and not demo.court_done and not demo.court_fabric_done, "两封正式敕令保留")
	demo._process(1.0)
	check(demo.court_remaining < clock, "正式计时恢复")
	demo._locate_material("robe_fabric")
	check(demo.cam_zoom == 7, "缺料定位已有织作坊")
	demo.base_quality = 85
	demo._open_court_desk()
	desk._submit_btn.pressed.emit()
	var located := false
	for button in demo.modal_host.find_children("*", "Button", true, false):
		if button.text.begins_with("缺补子"):
			button.pressed.emit()
			located = true
			break
	check(located and not demo.modal_host.visible, "正式排产单可点击缺少的补子")
	check(demo.selected_build_id == "embroidery_tailor", "缺补子引导新建裁绣成衣坊")
	demo.free()
	demo = packed.instantiate()
	root.add_child(demo)
	demo.prologue.skip.pressed.emit()
	check(demo.prologue == null and demo.silver == 80 and demo.grain == 30 and demo.artisans == 3, "跳过保留原始开局")
	demo.free()
	quit(1 if failed else 0)
