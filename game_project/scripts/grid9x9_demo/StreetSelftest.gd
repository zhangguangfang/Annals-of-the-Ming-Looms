extends SceneTree

var game
var street
var desk
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("[FAIL] ",label)
	else:
		print("[PASS] ",label)

func submit() -> bool:
	desk._submit_btn.pressed.emit()
	if game.modal_host.visible:
		for b in game.modal_host.get_child(-1).find_children("*","Button",true,false):
			if b.text == "确认扣料并排产":
				b.pressed.emit()
				return not game.production_queue.is_empty()
	return false

func prepare() -> void:
	game = load("res://scenes/Grid9x9Demo.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if game.prologue:
		game.prologue.finish()
	game.set_process(false)
	street = game.street
	desk = game.desk_modal
	game.era_elapsed = 125
	game._check_phase_progression()
	game.silver = 2000
	game.base_quality = 95.0
	game.artisans = 14
	game.artisan_capacity = 20
	game.paused = false
	game.modal_host.hide()
	street.tick(0.1)
	check(street.stage == 0,"草创")
	game._build_at(Vector2i(2,2),"loom")
	game._build_at(Vector2i(3,2),"embroidery_tailor")
	game._build_at(Vector2i(5,4),"silk_market")
	for x in range(1,8):
		game._build_at(Vector2i(x,6),"plain_canal")
	for y in [3,4,5,7,8]:
		game._build_at(Vector2i(4,y),"road")
	game._build_at(Vector2i(4,6),"bridge")
	street.refresh()
	check(street.stage == 1,"作坊开业")
	var order := {"kind":"civilian","title":"江南书生 · 诗会","desc":"深紫云纹道袍","pref_form":"scholar_dao_robe","pref_dye":"deep_purple","pref_fabric":"colored_cloth","pref_trim":"green","pref_pattern":"cloud","audience":[{"group":"scholar","count":5}],"remaining":110.0}
	game.civilian_orders.clear()
	game.civilian_orders.append(order)
	game._open_civilian_desk(0)
	check(submit(),"排产民衣")
	check(street.preferred==null and street.current.is_empty(),"未完工不换装")

func complete() -> void:
	for i in range(120):
		if game.production_queue.is_empty():
			return
		game._process_production(1.0)

func _run() -> void:
	await prepare()
	complete()
	if street.preferred == null:
		check(false,"民单未交付")
		quit(1)
		return
	var buyer = street.preferred
	check(buyer.role=="scholar" and buyer.outfit.dye=="deep_purple" and buyer.outfit.trim_dye=="green" and buyer.outfit.pattern=="cloud","主色、缘色与云纹")
	check(street.scenery.fixtures.has(Vector2i(5,4)) and not street.scenery.boats.is_empty(),"市集挂样和行船")
	street.tick(2.5)
	var first: Dictionary = game.civilian_orders[0]
	check(first.get("repeat_style",false) and first.pref_fabric_spec == street.current.fabric_spec,"原样追订")
	check(game.residents[12].outfit == buyer.outfit,"同城书生流行")
	var fee: Dictionary = game.BatchPlan.quote({"selection":buyer.outfit,"order":{"_dye_market":street.dye_market()},"mode":0,"is_fabric_order":false},[],{})
	check(fee.dye_fee>0,"同色染料涨价")
	game.season_count+=3
	check(street.dye_market().is_empty(),"换季回落")
	game._open_civilian_desk(0)
	check(submit(),"追订排产")
	complete()
	check(street.stage==2 and not game.civilian_orders.any(func(o):return o.get("repeat_style",false)),"商贸兴盛且追订不循环")
	game._open_court_desk()
	check(submit(),"官衣排产")
	complete()
	street.tick(0.1)
	var parade = street.tribute
	check(parade.active and parade.cells.has(Vector2i(4,6)) and street.stage==3,"皇家织造仪仗过桥")
	street.toggle_view()
	for i in range(900):
		street.tick(1.0/30.0)
	check(not parade.active and parade.awarded and not street.following and street.scenery.fixtures.has(Vector2i(4,1)),"离城、赐匾、镜头复位")
	game._build_at(Vector2i(1,2),"market_stalls")
	game._build_at(Vector2i(6,3),"market_stalls")
	street.court_count = 2
	game.civilian_sold_count = 4
	street.refresh()
	street.tick(24.0)
	check(street.stage==4 and street.scenery.boats.size()>=2,"江南织造中心")
	quit(1 if failed else 0)

