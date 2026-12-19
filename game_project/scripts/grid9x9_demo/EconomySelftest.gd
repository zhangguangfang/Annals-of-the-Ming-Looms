extends SceneTree

var errors := 0
var game
var panel
var book
var desk


func check(ok: bool, title: String) -> void:
	print("[PASS] " if ok else "[FAIL] ",title)
	if not ok:
		errors += 1


func _initialize() -> void:
	call_deferred("run")


func snap(tag: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless" and OS.get_environment("MING_LEDGER_SHOTS") != "":
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(800,450, Image.INTERPOLATE_LANCZOS)
		img.save_png(OS.get_environment("MING_LEDGER_SHOTS") + "/" + tag + ".png")


func press(host, caption: String) -> bool:
	for b in host.find_children("*","Button",true,false):
		if b.text == caption and b.is_visible_in_tree():
			b.pressed.emit()
			return true
	return false


func run() -> void:
	game = load("res://scenes/Grid9x9Demo.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	panel = game.economy_panel
	book = game.economy
	desk = game.desk_modal
	await snap("lesson")
	check(game.court_launcher.is_visible_in_tree() and game.build_launcher.is_visible_in_tree() and not game.dock_cards_row.is_visible_in_tree() and game.street.button.is_visible_in_tree(), "序章保留敕令、建造入口与总览")
	check(not game.drawer_open and game.drawer_tab_btns.size() == 6 and not game.map_toolbar.visible and not game.bureau.strip.visible, "序章侧栏默认收起并隐藏地图工具")
	game.drawer_tab_btns["warehouse"].pressed.emit()
	check(game.drawer_open and game.market_grain_btn.is_visible_in_tree(), "点击仓市页签展开侧栏")
	game.drawer_tab_btns["finance"].pressed.emit()
	game.court_launcher.pressed.emit()
	check(game.court_action_btn.is_visible_in_tree() and game.court_fabric_btn.is_visible_in_tree(), "敕令弹窗展示布料与衣物入口")
	game.court_overlay.hide()
	game.street.button.pressed.emit()
	check(panel.visible and game.paused, "教学中可查账")
	panel.close()
	game.prologue.finish()
	game.silver = 500.0
	game.artisans = 5
	game.artisan_capacity = 5
	game.grain = 2
	game._build_at(Vector2i(3, 4), "plain_canal")
	game._process_construction(game._year_seconds())
	for item in [[2,"grain_field"],[3,"mill"],[4,"loom"],[5,"embroidery_tailor"]]:
		check(game._build_at(Vector2i(item[0],3),item[1]),"营建 " + item[1])
	game._process_construction(game._year_seconds())
	check(is_equal_approx(game._estimated_season_grain_prod(), 11.7) and book.grain_forecast().short == 0, "通水磨坊周围粮田增产30%，季产和预测一致")
	game._demolish_at(Vector2i(3,4))
	check(game._estimated_season_grain_prod()==9 and game._season_grain_need()==10 and book.grain_forecast().short==3, "五人一田一磨每季缺一，存粮两份第三次季结不足")
	game.occupied[Vector2i(1,3)] = {"id":"plain_canal","origin":Vector2i(1,3)}
	check(is_equal_approx(game._shop_rate("grain_field"),1.25) and is_equal_approx(game._shop_rate("mill"),1.0), "排产速率计入活水加成")
	game.occupied.erase(Vector2i(1,3))
	var old: int = book.price("cotton")
	game._market_buy("cotton", 6)
	check(book.entries["市集采买"] == -old*6, "市集价格与支出一致")
	book.produced("raw_silk",10)
	book.close_season()
	check(book.price("cotton") > old and book.price("raw_silk") < 6 and book.previous.has("营建升级"), "供需反向调价，季账留存")
	game.current_phase = 3
	game.base_quality = 85.0
	game._add_fabric_stock(game.court_fabric_order.req_fabric_spec,5,72)
	game.inv.raw_silk = 4
	game.inv.plant_dye = 5
	game._open_court_fabric_desk()
	desk.apply_fabric_spec(game.court_fabric_order.req_fabric_spec)
	desk._submit_btn.pressed.emit()
	await snap("quote")
	check(press(game.modal_host.get_child(-1),"确认扣料并排产"),"确认首批")
	game._open_court_desk()
	desk._submit_btn.pressed.emit()
	check(press(game.modal_host.get_child(-1),"确认扣料并排产"),"确认第二批")
	if game.production_queue.size() != 2:
		quit(1)
		return
	var first: Dictionary = game.production_queue[0]
	var second: Dictionary = game.production_queue[1]
	var rows: Array = book.forecast()
	check(rows[0].eta == 14 and rows[1].eta == 74 and rows[1].pure == 60, "先织七匹，再织十二匹和裁绣，含排队 74 秒")
	game.unlocked_abilities["rush_shift"] = true
	check(book.forecast()[0].eta < 14 and is_equal_approx(game._shop_rate("loom"),1.3), "预计交期计入作坊提速")
	game.unlocked_abilities.erase("rush_shift")
	game.court_remaining = 65.0
	check("延期 9 秒" in book.timing(rows_for_second()), "延期预警包含前单")
	game._process_production(4.0)
	check(book.forecast()[0].eta == 10, "已做工时不重复计入")
	check(not game.street.button.disabled and game.street.button.text == game.street.STAGES[game.street.stage], "阶段牌仅显示当前阶段，缺粮时仍可查账")
	game.street.button.pressed.emit()
	await snap("overview")
	var overview_text := ""
	for lbl in panel.body.find_children("*","Label",true,false):
		overview_text += lbl.text + "\n"
	check("可维持 2 季" in overview_text and "自产约" in overview_text, "总览写明可维持季数与口粮自产对比")
	panel.show_tab(1)
	await snap("queue")
	check(press(panel.body,"置顶") and is_same(game.production_queue[0],second) and first.elapsed == 4 and book.forecast()[0].eta == 60, "置顶保留被抢占批次进度")
	check(book.forecast()[1].eta == 34, "织坊释放后与裁绣并行")
	panel.show_tab(2)
	await snap("shops")
	panel.show_tab(3)
	panel.close()
	game.occupied[Vector2i(4,3)].active = false
	check(is_inf(book.forecast()[0].eta),"停工不报虚假工期")
	game.occupied[Vector2i(4,3)].active = true
	var balance: float = game.silver
	var back: Dictionary = book.returns_for(first)
	book.cancel(first)
	book.cancel(first)
	check(back.cloth == 2 and game.inv.robe_fabric == 2 and game.silver == balance and game.production_queue.size()==1, "撤单按剩余工时部分返还，不能重复退款")
	game.court_exam = 90
	for i in 70:
		game._process_production(1.0)
	check(game.court_done and game.garment_stock[0].profit == game.garment_stock[0].payout - second.cost and book.orders.size()==2, "考成变动后按实际拨银记毛利")
	check(game.silver == balance + game.garment_stock[0].payout, "不重复收取库料与俸银")
	check(int(book.era_stats[0].court_delivered) == 1 and int(book.era_stats[0].cancelled) == 1 and book.orders[0].begins_with("[永乐]"), "交付账簿按永乐时代累计官单与撤单")
	game.era_index = 1
	book.record({"order": {"title": "弘治测试民单"}, "cost": 10, "estimated": 20, "result": {"is_court": false, "quality": 82.0, "selection": {"fabric": "colored_cloth", "gold": false, "fabric_spec": {"weave": "juan"}}}}, 30, "已交付")
	book.record({"order": {"title": "弘治贵料测试单"}, "cost": 20, "estimated": 30, "result": {"is_court": false, "quality": 88.0, "selection": {"fabric": "gold_brocade", "gold": true, "fabric_spec": {"weave": "jin"}}}}, 52, "已交付")
	check(int(book.era_stats[1].thrift) == 1 and int(book.era_stats[1].waste) == 1 and book.orders[0].contains("〔贵料〕") and book.orders[1].contains("〔节材优作〕"), "弘治交付账簿区分节材优作与贵料单")
	game.era_index = 0
	game.paused = true
	panel.open()
	panel.show_tab(3)
	var ledger_text := ""
	for lbl in panel.body.find_children("*","Label",true,false):
		ledger_text += lbl.text + "\n"
	check("永乐 · 礼乐初定" in ledger_text and "弘治 · 务本崇俭" in ledger_text and "万历 · 礼奢宁俭" in ledger_text and "节材优作 1 单" in ledger_text, "交付账簿展示三幕分时代汇总与前朝对照")
	await snap("history")
	panel.close()
	check(game.paused,"查账结束保留原暂停状态")
	game.sound.stop_all()
	await create_timer(0.3).timeout
	game.queue_free()
	await process_frame
	quit(1 if errors else 0)


func rows_for_second() -> Dictionary:
	return book.forecast()[1]
