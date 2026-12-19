extends SceneTree

const SITES := {"pagoda": Vector2i(4, 3), "garden": Vector2i(0, 4), "temple": Vector2i(0, 0), "city_god": Vector2i(6, 5)}
var game
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	print("[PASS] " if ok else "[FAIL] ", game.GRID_N, " · ", label)
	if not ok:
		failures += 1


func dismiss() -> void:
	for b in game.modal_host.find_children("*", "Button", true, false):
		if b.text == "同贺落成":
			b.pressed.emit()
			return
	check(false, "名胜事件可确认")


func run() -> void:
	for scene in ["Grid9x9Demo", "Grid24x24"]:
		game = load("res://scenes/%s.tscn" % scene).instantiate()
		root.add_child(game)
		await process_frame
		game.set_process(false)
		if game.prologue:
			game.prologue.finish()
		game.modal_host.hide()
		game.sound.set_muted(false)
		await exercise()
		game.queue_free()
		await process_frame
	quit(1 if failures else 0)


func exercise() -> void:
	var offset: Vector2i = game.town_offset
	var year: float = game._year_seconds()
	var book = game.economy
	var order := {"result": {"payout": 80.0, "is_court": false}}
	var court := {"result": {"payout": 80.0, "is_court": true}}
	game.silver = 80
	game.grain = 10
	game.court_exam = 60
	check(not game._build_at(SITES.pagoda + offset, "pagoda"), "开局银两不足")
	game.silver = 2000
	for bid in SITES:
		var tile: Vector2i = SITES[bid] + offset
		var spec: Dictionary = game.building_specs_by_id[bid]
		check(game._build_at(tile, bid), spec.label + " 落位")
		if not game.occupied.has(tile):
			return
		var site: Node3D = game.occupied[tile].node
		check(site.has_node("LandmarkStart") and game.sound.last_sfx == bid + "_start", spec.label + " 开工音画")
		check(game._can_place(tile, bid).reason.contains("限建"), "在建限一座")
		check(game.occupied[tile + Vector2i.ONE * (int(spec.width)-1)].node == site, "完整占地")
		check(site.get_child(0).scene_file_path.ends_with(".glb"), "实装模型")
	check(game.silver == 300 and game.active_landmarks.is_empty() and book.revenue(order) == 80 and game._mill_output() == 3, "造价与施工期无加成")
	game._process_construction(year * 0.5)
	var saves = root.get_node("SaveManager")
	var slot := "landmarks_test_" + str(OS.get_process_id())
	check(not saves.save_game(game, slot).is_empty(), "写入施工中存档")
	var midway: Dictionary = saves.load_slot(slot).state
	saves.delete_slot(slot)
	game._apply_save_state(midway)
	await process_frame
	check(game.active_landmarks.is_empty() and is_equal_approx(game.occupied[SITES.temple + offset].construction_remaining, year * 0.5), "读档保留半程施工")
	game._process_construction(year * 0.5)
	check(game.active_landmarks.size() == 4 and game.silver == 420 and game.grain == 70 and game.court_exam == 68, "四座首建贺礼各一次")
	check(game.modal_host.visible and game.queued_events.size() == 3, "同帧落成事件依次呈现")
	for bid in SITES:
		var spec: Dictionary = game.building_specs_by_id[bid]
		var site: Node3D = game.occupied[SITES[bid] + offset].node
		check(site.has_node("LandmarkFinish") and game.sound.sfx_players[bid + "_finish"].stream.get_length() > 1.0, spec.label + " 竣工音画")
		check(game.bureau.history.any(func(row): return row.title == spec.label + "名胜建成"), spec.label + " 名胜建成入志")
		dismiss()
	check(not game.modal_host.visible, "落成事件全部确认")
	check(book.revenue(order) == 100 and book.revenue(court) == 80, "园中溢价仅作用于民衣")
	game.inv.raw_grain = 2
	game._produce_cycle("mill", false)
	check(game.inv.raw_grain == 0 and game.grain == 74 and book.supply.grain == 4, "磨粮增产及市场供给")
	game.era_elapsed = year - 0.1
	game._process(0.2)
	check(game.court_exam == 71, "经营跨年考成 +3")
	check(not saves.save_game(game, slot).is_empty(), "写入落成后存档")
	var saved: Dictionary = saves.load_slot(slot).state
	saves.delete_slot(slot)
	game._apply_save_state(saved)
	await process_frame
	game._process(0.2)
	check(game.court_exam == 71 and game.grain == 74 and game.active_landmarks.size() == 4 and not game.modal_host.visible, "读档不重复跨年与落成")
	check_sales_and_food(offset)
	game._apply_save_state(saved)
	await process_frame
	game.court_exam = 99
	game._settle_temple_years(year * 2)
	check(game.court_exam == 100, "考成上限")
	game.grain = 0
	game.total_desertions = 2
	var before: int = game.artisans
	for i in 100:
		seed(i)
		if randf() < game.Landmarks.RETENTION:
			seed(i)
			break
	game._settle_season()
	check(game.artisans == before and game.total_desertions == 2 and game.strike_debuff_seasons == 0 and game.grain_status == "famine", "琉璃塔留匠，仍断粮，不重复结算既往出逃")
	for bid in SITES:
		game._demolish_at(SITES[bid] + offset + Vector2i.ONE)
	check(game.active_landmarks.is_empty() and book.revenue(order) == 80 and game._mill_output() == 3, "拆除停止收益")
	var balance: float = game.silver
	game._build_at(SITES.garden + offset, "garden")
	game._process_construction(year)
	check(game.silver == balance - 560 and book.revenue(order) == 100, "重建复效，不重复发银")
	dismiss()
	saved.triggered_events.clear()
	saved.buildings = saved.buildings.filter(func(row): return row.id == "temple")
	saved.buildings[0].paid_cost = 0.0
	game._apply_save_state(saved)
	await process_frame
	check(game.active_landmarks.size() == 1 and game.active_landmarks.has("temple") and game.silver == saved.silver, "旧档免费孔庙保留，不补扣银两或补发奖励")


func check_sales_and_food(offset: Vector2i) -> void:
	game.current_phase = 3
	game.base_quality = 95.0
	game.artisans = 8
	game.artisan_capacity = 8
	game._build_at(offset + Vector2i(4, 7), "plain_canal")
	game._process_construction(game._year_seconds())
	for row in [[4, 6, "mill"], [5, 6, "grain_field"], [6, 3, "loom"], [7, 3, "embroidery_tailor"]]:
		check(game._build_at(offset + Vector2i(row[0], row[1]), row[2]), "名胜邻坊 · " + row[2])
	game._process_construction(game._year_seconds())
	game.season_timer = 0
	game.inv.raw_grain = 20
	var forecast: Dictionary = game.economy.grain_forecast()
	check(is_equal_approx(game._estimated_season_grain_prod(), 15.6) and forecast.first == game.grain + 12 - game._season_grain_need(), "口粮季产和下一季预测计入城隍庙")
	game.civilian_orders.clear()
	game.civilian_orders.append({"kind": "civilian", "title": "园中试衣", "pref_form": "scholar_dao_robe",
		"pref_dye": "deep_purple", "pref_fabric": "colored_cloth", "pref_trim": "green", "pref_pattern": "cloud",
		"audience": [{"group": "scholar", "count": 5}], "remaining": 110.0})
	game._open_civilian_desk(0)
	var desk = game.desk_modal
	var expected := roundi(desk._evaluate().payout * 1.25)
	check(desk._price.text == "估价  %d 两" % expected, "大观园试衣估价")
	desk._submit_btn.pressed.emit()
	for b in game.modal_host.find_children("*", "Button", true, false):
		if b.text == "确认扣料并排产":
			b.pressed.emit()
			break
	check(not game.production_queue.is_empty(), "民衣排产")
	var balance: float = game.silver
	for i in 120:
		if game.production_queue.is_empty():
			break
		game._process_production(1.0)
	check(game.silver == balance + expected and game.garment_stock[0].payout == expected and game.economy.entries["民间销售"] == expected, "大观园交付、衣柜与账簿一次入账")
