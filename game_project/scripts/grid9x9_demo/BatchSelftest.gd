extends SceneTree

var game
var desk
var failed := false
var submissions: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("[FAIL] ", label)
	else:
		print("[PASS] ", label)


func _confirm() -> bool:
	if not game.modal_host.visible:
		return false
	for button in game.modal_host.get_child(-1).find_children("*", "Button", true, false):
		if button.text == "确认扣料并排产":
			button.pressed.emit()
			return true
	return false


func _submit(fabric: bool, mode: int = 0) -> bool:
	if fabric:
		game._open_court_fabric_desk()
		desk.apply_fabric_spec(game.court_fabric_order.req_fabric_spec)
	else:
		game._open_court_desk()
	for i in mode:
		desk._resolve.pressed.emit()
	desk._submit_btn.pressed.emit()
	return _confirm()


func _run() -> void:
	game = load("res://scenes/Grid9x9Demo.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if game.get("prologue"):
		game.prologue.finish()
	game.set_process(false)
	desk = game.desk_modal
	desk.submitted.connect(func(result): submissions.append(result))
	game.era_elapsed = 120.0
	game._check_phase_progression()
	game._check_phase_progression()
	_check(game.silver == 210.0, "跨越两次解锁只拨付一次启动资金")
	_check(not _submit(true) and game.silver == 210.0, "未建织作坊不能下单，不扣银")
	game.modal_host.hide()
	game.paused = false
	_check(game._build_at(Vector2i(2, 2), "loom") and game._build_at(Vector2i(3, 2), "embroidery_tailor"), "建造织作坊和裁绣成衣坊")
	game._process_construction(game._year_seconds())
	var blue: Dictionary = game.court_fabric_order.req_fabric_spec
	var red: Dictionary = game.court_order.req_fabric_spec
	game._add_fabric_stock(blue, 3)
	game._add_fabric_stock(red, 2)
	game.inv.badge = 2
	game.inv.raw_silk = 1
	var balance: float = game.silver
	if not _submit(true):
		printerr("[FAIL] 未能排产首单")
		quit(1)
		return
	var first: Dictionary = game.production_queue[0]
	_check(first.ready == 3 and first.weave == 9 and first.cost == 21 and game.inv.raw_silk == 0, "12 匹用库存 3 匹，补织 9 匹，原料抵扣正确")
	_check(game.inv.robe_fabric == 2 and game.BatchPlan.count_exact(game.fabric_stock, red) == 2, "同档异色布料保持不变")
	game._start_batch(submissions.back())
	_check(game.production_queue.size() == 1 and game.silver == balance - 21 and not game.court_fabric_done, "重复确认不扣料，未完工不结算")
	_check(_submit(false, 1), "精工提升品质并排产永乐成衣")
	if game.production_queue.size() != 2:
		quit(1)
		return
	_check(game.inv.badge == 0 and game.production_queue[1].sew == 10 and game.inv.robe_fabric == 0, "成衣逐件消耗补子和布，缺口按样补制")
	game.occupied[Vector2i(2, 2)].active = false
	game._process_production(3.0)
	_check(first.elapsed == 0.0, "停工不推进")
	game.occupied[Vector2i(2, 2)].active = true
	game._process_production(18.0)
	_check(game.court_fabric_done and not game.court_done and game.production_queue[0].elapsed == 0, "同坊排队，布料先完成并交付")
	for i in 90:
		game._process_production(1.0)
	_check(game.court_done and game.production_queue.is_empty() and game.garment_stock.size() == 2 and game.garment_stock[0].qty == 12, "织造转裁绣，足量交付并归档")
	game._enter_era(1, false)
	game.base_quality = 85.0
	game.silver = 600.0
	_check(game.ERAS[1].id == "hongzhi" and game.ERAS[1].year_start == 1488 and game.ERAS[1].year_end == 1505, "弘治纪年及换幕")
	_check(_submit(true, 2) and game.production_queue[0].fee == 6, "弘治赈济麻布 18 匹赶工收费")
	_check(_submit(false), "弘治校阅虎豹曳撒核验")
	for i in 120:
		game._process_production(1.0)
	_check(game.court_done and game.court_fabric_done, "弘治双敕令完成")
	game._open_civilian_desk(0)
	desk._submit_btn.pressed.emit()
	_check(_confirm(), "民间样衣定样排产")
	if not game.production_queue.is_empty():
		var job: Dictionary = game.production_queue[0]
		_check(job.qty == game.CivilianMarketEngine.total_batch_count(job.order), "按民间客群总人数投产")
		game._inject_urgent_civilian_order(game.CIVILIAN_TEMPLATES[0])
		for i in 150:
			game._process_production(1.0)
		_check(game.civilian_sold_count == 1 and game.civilian_orders[0].urgent, "插入急单不误删其他客帖")
	game._enter_era(2, false)
	_check(game._upgrade_to_jacquard(Vector2i(2, 2)), "万历提花坊就绪")
	game._process_construction(game._year_seconds())
	_check(_submit(true) and _submit(false), "万历御锦与织金金补可补购排产")
	for i in 150:
		game._process_production(1.0)
	_check(game.court_done and game.court_fabric_done, "万历双敕令完成")
	game._enter_era(2, false)
	game.silver = 0.0
	var before: Dictionary = game.inv.duplicate()
	_check(not _submit(true) and game.inv == before and game.production_queue.is_empty(), "余额不足不扣库存")
	game.silver = 500.0
	game.modal_host.hide()
	game.paused = false
	_check(_submit(true), "新批次排产")
	game._enter_era(1, false)
	_check(game.production_queue.is_empty() and not game.court_fabric_done, "换幕撤销过期官单")
	game._add_fabric_stock(game.court_fabric_order.req_fabric_spec, 18)
	_check(_submit(true) and game.production_queue[0].ready == 18, "全现货走验布，不需另织")
	game._process_production(5.0)
	_check(game.court_fabric_done and game.production_queue.is_empty(), "验布完成自动交付")
	game._add_fabric_stock(game.court_order.req_fabric_spec, 16)
	game.court_remaining = 0.1
	_check(_submit(false), "临期批次确认")
	game._process_production(80.0)
	game._process_court_timer(80.0)
	_check(game.court_failed and not game.court_done and game.production_queue.is_empty(), "过期停产且不发放货款")
	game.sound.stop_all()
	await create_timer(0.3).timeout
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
