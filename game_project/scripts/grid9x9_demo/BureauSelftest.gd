extends SceneTree

var game
var bureau
var failed := false
var clock := 0.0


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("[FAIL] ", label)
	else:
		print("[PASS] ", label)


func snap(tag: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless" and OS.get_environment("MING_BUREAU_SHOTS") != "":
		var dir := OS.get_environment("MING_BUREAU_SHOTS")
		DirAccess.make_dir_recursive_absolute(dir)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(dir + "/" + tag + ".png")


func press(host, caption: String) -> bool:
	for b in host.find_children("*", "Button", true, false):
		if b.text == caption and b.is_visible_in_tree():
			b.pressed.emit()
			return true
	return false


func send_key(keycode: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.pressed = true
	game._unhandled_input(ev)


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	game = load("res://scenes/Grid9x9Demo.tscn").instantiate()
	root.add_child(game)
	await process_frame
	bureau = game.bureau
	clock = game.court_remaining
	check(bureau != null and not game.drawer_open and game.drawer_tab_btns.size() == 6, "侧栏默认收起，含仓市/财政/排产/民单/匠人/时代六页")
	check(not bureau.strip.visible and not game.map_toolbar.visible, "序章期间隐藏生产进度与地图工具")
	await snap("00_prologue")
	game.prologue.skip.pressed.emit()
	await snap("01_main_collapsed")
	await process_frame
	check(bureau.strip.visible and game.map_toolbar.visible and bureau.layers.buttons.size() == 5, "出师后显示进度条与五类地图模式")
	check(not bureau.alert.visible and bureau.progress.text.begins_with("生产"), "无危机时只显示生产进度")

	# 侧栏六页签
	game.drawer_tab_btns["warehouse"].pressed.emit()
	check(game.drawer_open and game.tab_warehouse.visible and game.market_grain_btn.is_visible_in_tree(), "仓市页：展开侧栏并显示应急采买")
	game.drawer_tab_btns["finance"].pressed.emit()
	await process_frame
	check(bureau.panels["finance"].visible and game.ledger_btn.is_visible_in_tree(), "财政页：显示本季收支并接入经营总览")
	var finance_text := ""
	for lbl in bureau.lists["finance"].find_children("*", "Label", true, false):
		finance_text += lbl.text + "\n"
	check("库银" in bureau.panels["finance"].get_child(0).text and ("下次发薪" in finance_text or "本季净额" in finance_text or finance_text.strip_edges().is_empty()), "财政页写明库银与发薪/净额")
	await snap("02_sidebar_finance")
	game.drawer_tab_btns["queue"].pressed.emit()
	await process_frame
	check(bureau.panels["queue"].visible and "在制" in bureau.panels["queue"].get_child(0).text, "排产页：显示在制队列")
	game.drawer_tab_btns["civilian"].pressed.emit()
	check(game.tab_civilian.visible, "民单页：切回民间订单")
	game.drawer_tab_btns["workers"].pressed.emit()
	await process_frame
	check(bureau.panels["workers"].visible and "在籍" in bureau.panels["workers"].get_child(0).text, "匠人页：显示在籍、空闲与征调")
	game.drawer_tab_btns["goals"].pressed.emit()
	var has_history_entry := false
	for b in game.tab_goals.find_children("*", "Button", true, false):
		if b.text == "历史事件":
			has_history_entry = true
	check(game.tab_goals.visible and has_history_entry, "时代页：时代目标与历史事件入口")

	# 建造四座作坊，铜钱充足
	game.silver = 500.0
	game.artisans = 3
	game.artisan_capacity = 5
	for item in [[2, "grain_field"], [3, "mill"], [4, "loom"], [5, "embroidery_tailor"]]:
		game._build_at(Vector2i(item[0], 3), item[1])
	bureau.summarize()
	check(bureau.progress.text.contains("缺"), "进度条优先提示停工/缺匠作坊")
	game.drawer_tab_btns["workers"].pressed.emit()
	await process_frame
	check(bureau.lists["workers"].get_child_count() >= 5, "匠人页列出各作坊用工")
	await snap("03_sidebar_workers_priority")

	# 优先派工
	var mill_cell := Vector2i(3, 3)
	var loom_cell := Vector2i(4, 3)
	game.artisans = 2
	bureau._prioritize(loom_cell)
	check(game.staff_first == loom_cell and bool(game.occupied[loom_cell].active) and not bool(game.occupied[mill_cell].active), "优先派工可抢占其他作坊工匠")
	check(bureau.layers.mode == 3, "优先派工自动切到人口模式查看分配")
	bureau._prioritize(loom_cell)
	check(game.staff_first == game.OUTSIDE and bool(game.occupied[mill_cell].active), "再次点击恢复自动排班")
	game.artisans = 3
	game._recalc_building_staffing()
	bureau.layers.select(0)

	# 警报：缺粮 / 欠薪 / 敕令临期 / 停工
	game.grain = 0.0
	game.artisans = 5
	game.artisan_capacity = 5
	game.season_timer = game.SEASON_SECONDS - 1.0
	bureau.summarize()
	check(bureau.alert.visible and bureau.alert.text.begins_with("口粮缺") and bureau.alert_tab == "warehouse", "缺粮预警指向仓市")
	await snap("02b_alert_grain")
	game.grain = 30.0
	game.artisans = 3
	game.silver = 0.0
	bureau.summarize()
	check(bureau.alert.visible and "库银不足发薪" in bureau.alert.text and bureau.alert_tab == "finance", "欠薪预警指向财政")
	game.silver = 500.0
	game.season_timer = 0.0
	game.court_remaining = 25.0
	bureau.summarize()
	check(bureau.alert.visible and "敕令临期" in bureau.alert.text and bureau.alert_tab == "queue", "敕令临期预警指向排产")
	game.court_remaining = clock
	bureau.summarize()
	check(not bureau.alert.visible, "无预警时隐藏警报条")
	var fake := {"order": {"title": "停工演武"}, "stages": [{"shop": "embroidery_tailor", "qty": 1, "seconds": 8.0}], "elapsed": 0.0, "result": {"is_fabric_order": false}, "qty": 1, "cost": 0}
	game.production_queue.append(fake)
	bureau.summarize()
	check(bureau.alert.visible and "停工" in bureau.alert.text and bureau.alert_tab == "workers", "停工预警指向匠人")
	game.production_queue.clear()

	# 真实排产并交付一单官造布料，验证顶部进度、历史事件与图鉴
	game.current_phase = 3
	game.base_quality = 85.0
	game._add_fabric_stock(game.court_fabric_order.req_fabric_spec, 5, 72)
	game.inv.raw_silk = 4
	game.inv.plant_dye = 5
	game._open_court_fabric_desk()
	game.desk_modal._submit_btn.pressed.emit()
	check(press(game.modal_host.get_child(-1), "确认扣料并排产"), "官造布料可确认排产")
	bureau.summarize()
	check(game.production_queue.size() == 1 and bureau.progress.text.begins_with("生产   1 批"), "顶部进度条显示在制批次")
	game.drawer_tab_btns["queue"].pressed.emit()
	await snap("04_sidebar_queue")
	for i in 200:
		if game.production_queue.is_empty():
			break
		game._process_production(1.0)
	check(game.court_fabric_done and bureau.history.any(func(h): return String(h.title).contains("官造布料")), "交付官造布料写入历史事件")
	check(bureau.history.any(func(h): return String(h.title).contains("永乐七年")), "开局即收录纪事开篇")

	# 地图模式
	game.paused = false
	game._refresh_drawer_tabs()
	bureau.layers.select(1)
	await process_frame
	bureau.layers._process(0.0)
	var label_hidden := not (game.occupied[Vector2i(2, 3)].label_node as Label3D).visible
	check(bureau.layers.mode == 1 and bureau.layers.visible and label_hidden, "生产模式遮挡三维标签并可绘制")
	await snap("05_map_production")
	bureau.layers.select(2)
	game.occupied[Vector2i(2, 2)] = {"id": "plain_canal", "origin": Vector2i(2, 2)}
	bureau.layers._process(0.0)
	await process_frame
	await process_frame
	check(("受益 1 处" in bureau.layers.legend.text), "水利模式标出河道影响范围与受益建筑")
	await snap("06_map_water")
	game.occupied.erase(Vector2i(2, 2))
	bureau.layers.select(3)
	await process_frame
	check(("派工" in bureau.layers.legend.text) and ("在岗" in bureau.layers.legend.text), "人口模式图例标明派工与在岗")
	await snap("07_map_population")
	bureau.layers.select(4)
	await process_frame
	check(("潜在顾客" in bureau.layers.legend.text) and ("成交" in bureau.layers.legend.text), "商业模式图例区分潜在顾客与成交")
	await snap("08_map_commerce")
	send_key(KEY_M)
	await process_frame
	bureau.layers._process(0.0)
	check(bureau.layers.mode == 0 and not bureau.layers.visible and (game.occupied[Vector2i(2, 3)].label_node as Label3D).visible, "M 键回到正常模式并恢复三维标签")
	send_key(KEY_M)
	await process_frame
	check(bureau.layers.mode == 1, "M 键循环切换地图模式")
	bureau.layers.select(0)

	# 典藏（第三层）
	bureau.open_archive(0)
	await process_frame
	check(bureau.archive.visible and game.paused and bureau.index.item_count == game.DESK_SCRIPT.FORMS.size() and bureau.art.texture != null, "衣冠图鉴列出全部服饰并显示图样")
	await snap("09_archive_costume")
	bureau.open_archive(1)
	await process_frame
	check(bureau.index.item_count == 2 and bureau.title.text.length() > 0, "名匠列传列出坊中织匠绣工")
	await snap("10_archive_artisans")
	bureau.open_archive(2)
	await process_frame
	check(bureau.index.item_count == bureau.history.size() and bureau.index.item_count > 1, "历史事件按时间收录多则纪事")
	await snap("11_archive_history")
	send_key(KEY_ESCAPE)
	check(not bureau.archive.visible and not game.paused, "Esc 收卷并恢复计时")
	check(not bool(game._modal_blocking()), "收卷后恢复地图操作")

	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
