extends SceneTree

var failed := false

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr("[FAIL] ", message)
	else:
		print("[PASS] ", message)


func press_nth(host, caption: String, nth: int = 0) -> bool:
	var found := 0
	for b in host.find_children("*", "Button", true, false):
		if b.text == caption and b.is_visible_in_tree():
			if found == nth:
				b.pressed.emit()
				return true
			found += 1
	return false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var packed := load("res://scenes/Grid9x9Demo.tscn") as PackedScene
	var demo = packed.instantiate()
	root.add_child(demo)
	await process_frame
	demo.compendium.set_storage_path("user://ming_compendium_prologue_selftest.json")
	demo.compendium.clear_all(true)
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
	check(demo.compendium.entries.size() == 1 and String(demo.compendium.entries[0].get("form_id", "")) == "civil_round_collar", "序章成衣自动收入衣冠图鉴")
	desk._finish_receipt()
	lesson.action.pressed.emit()
	check(lesson.step == 8 and demo.production_queue.size() == 2, "礼部嘉奖后进入经营总览教学并生成两批演练单")
	check(demo.court_launcher.is_visible_in_tree(), "序章后半段保留敕令入口")
	check(demo.silver_val_lbl.is_visible_in_tree() and demo.calendar_year_lbl.is_visible_in_tree(), "序章后半段保留资源条与纪年卷轴")
	check(demo.build_launcher.is_visible_in_tree(), "序章后半段保留建造入口")
	check(demo.drawer_toggle_btn.is_visible_in_tree(), "序章后半段保留侧栏入口")
	demo.drawer_tab_btns["finance"].pressed.emit()
	check(demo.ledger_btn.is_visible_in_tree(), "侧栏财政页保留经营总览入口")
	demo.drawer_toggle_btn.pressed.emit()
	lesson.action.pressed.emit()
	await process_frame
	check(demo.economy_panel.visible and demo.economy_panel.tab == 0, "序章可翻开经营总览")
	demo.economy_panel.close()
	check(lesson.step == 9, "合卷后进入排产预测教学")
	lesson.action.pressed.emit()
	await process_frame
	check(demo.economy_panel.visible and demo.economy_panel.tab == 1, "排产预测教学打开排产调度页")
	var rows: Array = demo.economy.forecast()
	check(rows.size() == 2 and is_equal_approx(rows[0].eta, 6.0) and is_equal_approx(rows[1].eta, 12.0), "演练单预计交期含排队（6 秒 / 12 秒）")
	demo.economy_panel.close()
	check(lesson.step == 10, "看完预测进入置顶教学")
	lesson.action.pressed.emit()
	await process_frame
	check(press_nth(demo.economy_panel.body, "置顶", 0), "排产页提供置顶按钮")
	check(lesson.step == 11 and is_same(demo.production_queue[0], lesson.tutorial_jobs[1]), "置顶后乙批抢先且教学推进")
	demo.economy_panel.show_tab(1)
	await process_frame
	check(press_nth(demo.economy_panel.body, "撤单试算", 0), "排产页提供撤单试算")
	await process_frame
	check(press_nth(demo.economy_panel.body, "确认撤单", 0), "撤单试算后需确认")
	check(lesson.step == 12 and demo.production_queue.size() == 1, "置顶与撤单教学完成")
	demo.economy_panel.close()
	check(lesson.step == 12 and demo.court_launcher.is_visible_in_tree(), "收合总览后保持 HUD 进入终章")
	lesson.action.pressed.emit()
	check(demo.prologue == null and not demo.court_done and not demo.court_fabric_done and demo.production_queue.is_empty(), "接掌后保留两封正式敕令并清空演练单")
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
