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

func snap(tag: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless" and OS.get_environment("MING_STREET_SHOTS") != "":
		var dir := OS.get_environment("MING_STREET_SHOTS")
		DirAccess.make_dir_recursive_absolute(dir)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(dir + "/" + tag + ".png")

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
	await snap("00_origin")
	game._build_at(Vector2i(2,2),"loom")
	game._build_at(Vector2i(3,2),"embroidery_tailor")
	game._build_at(Vector2i(5,4),"market_stalls")
	for x in range(1,8):
		game._build_at(Vector2i(x,6),"plain_canal")
	for y in [3,4,5,7,8]:
		game._build_at(Vector2i(4,y),"road")
	game._process_construction(game._year_seconds())
	game._build_at(Vector2i(4,6),"bridge")
	game._process_construction(game._year_seconds())
	street.refresh()
	check(street.stage == 1,"作坊开业")
	var day_energy: float = game.sun_light.light_energy
	street.scenery.advance(24.0, game, street.stage)
	check(not street.scenery.is_night and street.scenery.night == 0.0 and is_equal_approx(game.sun_light.light_energy, day_energy) and game.day_night_btn.texture_normal == game.DAY_NIGHT_DAY_TEX, "默认白昼不随时间自动变化，显示白天轮盘")
	game.day_night_btn.pressed.emit()
	street.scenery.apply_lighting(1.0, game)
	var night_energy: float = game.sun_light.light_energy
	check(street.scenery.is_night and street.scenery.night == 1.0 and night_energy < 0.35 and game.day_night_btn.texture_normal == game.DAY_NIGHT_NIGHT_TEX, "点击轮盘切入黑夜并切换黑夜贴图")
	game.day_night_btn.pressed.emit()
	street.scenery.apply_lighting(1.0, game)
	check(not street.scenery.is_night and street.scenery.night == 0.0 and game.sun_light.light_energy > 0.75 and game.day_night_btn.texture_normal == game.DAY_NIGHT_DAY_TEX, "再次点击切回白天并恢复白天贴图")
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
	await snap("01_stage1")
	complete()
	if street.preferred == null:
		check(false,"民单未交付")
		quit(1)
		return
	var buyer = street.preferred
	check(buyer.role=="scholar" and buyer.outfit.dye=="deep_purple" and buyer.outfit.trim_dye=="green" and buyer.outfit.pattern=="cloud","主色、缘色与云纹")
	check(street.scenery.fixtures.has(Vector2i(5,4)) and not street.scenery.boats.is_empty(),"市集挂样和行船")
	await snap("02_fashion")
	street.toggle_view()
	await snap("03_follow_buyer")
	street.stop_view()
	street.tick(2.5)
	await snap("04_spread")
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
	street.refresh()
	await snap("05_stage2")
	game._open_court_desk()
	check(submit(),"官衣排产")
	complete()
	street.tick(0.1)
	var parade = street.tribute
	check(parade.active and parade.cells.has(Vector2i(4,6)) and street.stage==3,"皇家织造仪仗过桥")
	await snap("06_tribute_entry")
	street.toggle_view()
	await snap("07_tribute_follow")
	var marked := {}
	for i in range(900):
		var step := 1.0/30.0
		street.tick(step)
		if parade.active:
			var t: float = parade.phase - parade.duration
			if t >= 0.7 and not marked.has("pack"):
				marked["pack"] = true
				await snap("08_pack")
			if t >= 2.9 and not marked.has("scroll"):
				marked["scroll"] = true
				await snap("09_scroll")
			if t >= 9.9 and not marked.has("leave") and not parade.at_office:
				marked["leave"] = true
				await snap("10_leaving")
	check(not parade.active and parade.awarded and not street.following and street.scenery.fixtures.has(Vector2i(4,1)),"离城、赐匾、镜头复位")
	game.cam_target = Vector3(3.5,2.8,-14.2)
	game.cam_yaw = -0.18
	game.cam_pitch = 0.36
	game.cam_zoom = 2.3
	game._update_camera()
	await snap("11_plaque")
	game._reset_camera()
	await snap("12_plaque_wide")
	game._build_at(Vector2i(1,2),"market_stalls")
	game._build_at(Vector2i(6,3),"silk_market")
	game._process_construction(game._year_seconds())
	street.court_count = 2
	game.civilian_sold_count = 4
	street.refresh()
	game._set_night_mode(true, true)
	street.tick(24.0)
	check(street.stage==4 and street.scenery.boats.size()>=2 and street.scenery.fixtures.has(Vector2i(6,3)) and street.scenery.night == 1.0,"江南织造中心与绸缎市集灯饰")
	for i in range(32):
		street.tick(0.5)
	await snap("13_stage4_night")
	game.cam_target = Vector3(3.5,1.2,-3.0)
	game.cam_yaw = -0.35
	game.cam_pitch = 0.42
	game.cam_zoom = 4.2
	game._update_camera()
	await snap("14_night_market")
	var sample: Dictionary = game.compendium.official_samples_for(String(game.court_order.get("req_form", ""))).get("court_yongle", {})
	check(not sample.is_empty() and not sample.has("_batch_id"), "官服交付保存验样条件，不复用生产批次")
	if not sample.is_empty():
		var silver_before: float = game.silver
		var exam_before: float = game.court_exam
		var stock_before: Dictionary = game.inv.duplicate(true)
		game.bureau.open_archive(0)
		game.bureau._retry_official_sample(sample)
		desk = game.desk_modal
		check(desk.visible and desk._garment_blind, "衣冠图鉴可重开官样盲练")
		desk._on_submit_pressed()
		check(desk._eval_lbl.text.contains("试样未合"), "错误试样给出礼制反馈")
		desk._sel_badge_idx = 1
		desk.apply_fabric_spec(sample.req_fabric_spec)
		desk._on_submit_pressed()
		check(desk._receipt.visible, "正确复原官样可查看验牒")
		check(game.inv == stock_before and game.silver == silver_before and game.court_exam == exam_before and game.production_queue.is_empty(), "重试不扣料、不改考成和银两、不重复排产")
	game.sound.stop_all()
	await create_timer(0.3).timeout
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
