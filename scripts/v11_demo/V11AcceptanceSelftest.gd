extends SceneTree

## Run with:
## godot --headless --path <project> --script res://scripts/v11_demo/V11AcceptanceSelftest.gd
## This test creates a disposable copy of the demo scene. All mutations stay in
## that temporary scene and are discarded when the SceneTree exits.

const DEMO_SCENE_PATH := "res://scenes/MingZhizaoDemo.tscn"
const DESIGN_PANEL_PATH := "res://scripts/ui/v11_demo/GarmentDesignPanel.gd"
const ORDER_SAMPLE_PATHS := [
	"res://data/order_samples_v1.json",
	"res://docs/order_samples_v1.json",
]

var _assertion_count := 0
var _failure_messages: Array[String] = []
var _skip_messages: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed_scene := load(DEMO_SCENE_PATH) as PackedScene
	if packed_scene == null:
		_expect(false, "demo 场景可加载")
		_finish()
		return

	var disposable_scene := packed_scene.instantiate()
	root.add_child(disposable_scene)
	await process_frame
	await process_frame

	var demo := disposable_scene.get_node_or_null("MingZhizaoDemo")
	if demo == null:
		_expect(false, "demo 场景实例已就绪")
		_finish(disposable_scene)
		return
	_expect(true, "demo 场景实例已就绪")

	_test_map_spec(demo)
	_test_fixed_cell_rejections(demo)
	_test_start_and_build_loop(demo)
	_test_practice_order(demo)
	_test_waterwheel_range_and_removal(demo)
	_test_production_and_civilian_delivery(demo)
	_test_official_rejection_and_delivery(demo)
	_test_payroll_formula(demo)
	_test_era_jump_preserves_state(demo)
	_test_loaded_scene_has_no_stage_flow(disposable_scene)
	await _test_order_sample_catalogs()
	await _test_three_era_economy()
	await _test_event_system_and_tribute()

	_finish(disposable_scene)


func _test_map_spec(demo: Node) -> void:
	var grid_size := int(demo.get("grid_size"))
	var cell_size := float(demo.get("cell_size"))
	var counts := {"river": 0, "bridge": 0, "office": 0, "road": 0, "buildable": 0}
	var total_cells := 0
	for gx in range(grid_size):
		for gy in range(grid_size):
			total_cells += 1
			var kind := str(demo.call("_cell_kind", Vector2i(gx, gy)))
			if counts.has(kind):
				counts[kind] = int(counts[kind]) + 1
	_expect(grid_size == 24 and is_equal_approx(cell_size, 7.0), "网格规格为 24×24 / 7.0m")
	_expect(counts["river"] == 20, "河流格为 20")
	_expect(counts["bridge"] == 4, "桥格为 4")
	_expect(counts["office"] == 4, "织造署格为 4")
	_expect(counts["road"] == 42, "官道格为 42")
	_expect(counts["buildable"] == 506 and total_cells == 576, "可建格为 506 且总格数为 576")


func _test_fixed_cell_rejections(demo: Node) -> void:
	var occupied: Dictionary = demo.get("occupied")
	var before_count := occupied.size()
	var before_silver := float(demo.get("silver"))
	var cases := [
		{"cell": Vector2i(0, 12), "label": "活水官河"},
		{"cell": Vector2i(5, 12), "label": "石桥"},
		{"cell": Vector2i(11, 2), "label": "官营织造署"},
		{"cell": Vector2i(11, 0), "label": "中央官道"},
	]
	for item in cases:
		demo.call("_try_build", item.cell, "farm")
		var notice := str(demo.get("last_notice"))
		var cell_result: Dictionary = demo.call("_can_build_on_cell", item.cell)
		_expect(not bool(cell_result.get("ok", true)), "%s 格被拒建" % item.label)
		_expect(notice.contains(str(item.label)) and not notice.contains("第N关解锁"), "%s 拒建提示说明地块原因" % item.label)
	_expect(occupied.size() == before_count and is_equal_approx(float(demo.get("silver")), before_silver), "固定地块拒建不改建筑或库银")


func _test_start_and_build_loop(demo: Node) -> void:
	var initial_silver := float(demo.get("silver"))
	var initial_artisans := int(demo.get("artisans"))
	_expect(is_equal_approx(initial_silver, 180.0), "开局库银为 180 两")
	_expect(initial_artisans == 4, "开局匠人池为 4 人")
	var types := ["farm", "loom", "embroidery_tailor"]
	var cells := [Vector2i(0, 9), Vector2i(1, 9), Vector2i(2, 9)]
	var expected_costs := [12.0, 25.0, 30.0]
	var total_cost := 0.0
	var expected_balance := initial_silver
	for index in range(types.size()):
		var building_type := str(types[index])
		var cell: Vector2i = cells[index]
		var cost := float(demo.call("_build_cost", building_type))
		_expect(is_equal_approx(cost, float(expected_costs[index])), "%s 建造费用与 v1.1 配置一致" % building_type)
		total_cost += cost
		expected_balance -= cost
		demo.call("_try_build", cell, building_type)
		var occupied: Dictionary = demo.get("occupied")
		_expect(occupied.has(cell), "%s 可在可建格落成" % building_type)
		_expect(is_equal_approx(float(demo.get("silver")), expected_balance), "%s 正确扣除建造费用" % building_type)
	_expect(is_equal_approx(total_cost, 67.0) and initial_silver >= total_cost, "农圃、织机坊、裁绣坊合计 67 两且开局银两足够")
	_expect(int(demo.get("assigned_artisans")) == 3, "三座生产作坊各占用一名匠人")


func _test_waterwheel_range_and_removal(demo: Node) -> void:
	var prior_phase := int(demo.get("current_phase"))
	var prior_silver := float(demo.get("silver"))
	demo.set("current_phase", 2)
	var illegal_cell := Vector2i(0, 10)
	demo.call("_try_build", illegal_cell, "waterwheel")
	var occupied: Dictionary = demo.get("occupied")
	_expect(not occupied.has(illegal_cell), "水车不能建在 gy=10")
	_expect(str(demo.get("last_notice")).contains("gy=11") or str(demo.get("last_notice")).contains("gy=13"), "非法水车位置显示河岸要求")

	var farm_cell := Vector2i(0, 9)
	var wheel_cell := Vector2i(0, 11)
	var second_wheel_cell := Vector2i(4, 13)
	var farther_cell := Vector2i(3, 11)
	demo.call("_try_build", wheel_cell, "waterwheel")
	occupied = demo.get("occupied")
	_expect(occupied.has(wheel_cell) and [11, 13].has(wheel_cell.y), "水车可建于指定河岸行")
	demo.call("_try_build", second_wheel_cell, "waterwheel")
	_expect(occupied.has(second_wheel_cell) and [11, 13].has(second_wheel_cell.y), "第二处水车可建于另一条指定河岸行")
	_expect(bool(demo.call("_has_water_bonus", farm_cell)), "曼哈顿距离 2 的农圃获得活水加成")
	_expect(not bool(demo.call("_has_water_bonus", farther_cell)), "曼哈顿距离 3 的地块不获活水加成")
	demo.call("_remove_building", wheel_cell)
	demo.call("_remove_building", second_wheel_cell)
	_expect(not bool(demo.call("_has_water_bonus", farm_cell)), "拆除水车后邻近地块加成失效")
	demo.set("silver", prior_silver)
	demo.set("current_phase", prior_phase)


func _test_production_and_civilian_delivery(demo: Node) -> void:
	var warehouse: Dictionary = demo.get("warehouse")
	warehouse["robe_fabric"] = 1
	var before_silver := float(demo.get("silver"))
	var before_index := int(demo.get("civilian_order_index"))
	var design := {
		"material_id": "robe_fabric",
		"shape_id": "womens_daily_attire",
		"color_id": "ouhe",
		"motif_id": "small_lotus",
		"quality": 78,
	}
	demo.set("civilian_order_accepted", true)
	demo.call("_process_civilian_design", design)
	_expect(float(demo.get("garment_job_remaining")) >= 0.0, "民单设计进入裁绣工序")
	_expect(int(warehouse.get("robe_fabric", 0)) == 0, "民单落印后消耗一匹布料")
	demo.call("_process_garment_queue", 8.1)
	_expect(int(demo.get("civilian_order_index")) == before_index + 1, "裁绣完成后民单结算")
	_expect(is_equal_approx(float(demo.get("silver")), before_silver + 12.91), "样本民单按完整偏好与品质公式入账 12.91 两")
	_expect(int(demo.get("ritual_reputation")) == 3, "样本民单品质达 75 后声望增加 3")
	_expect(int(warehouse.get("garment", 0)) >= 1, "裁绣坊生产出成衣")
	var stock_before := int(warehouse.get("cotton_cloth", 0))
	demo.call("_process_production", 8.1)
	_expect(int(warehouse.get("cotton", 0)) >= 1 or int(warehouse.get("cotton_cloth", 0)) >= stock_before, "农圃与织机坊持续生产布料")


func _test_practice_order(demo: Node) -> void:
	var silver := float(demo.get("silver"))
	var performance := float(demo.get("court_performance"))
	var reputation := float(demo.get("ritual_reputation"))
	var warehouse_before: Dictionary = (demo.get("warehouse") as Dictionary).duplicate(true)
	var wrong := {"garment_form_id": "commoner_plain_clothes", "color_id": "fei_qiancao", "headwear": "乌纱帽"}
	demo.call("_process_practice_design", wrong)
	_expect(not bool(demo.get("practice_complete")), "练习单错误选择无法通过")
	_expect(is_equal_approx(float(demo.get("silver")), silver) and is_equal_approx(float(demo.get("court_performance")), performance) and is_equal_approx(float(demo.get("ritual_reputation")), reputation), "练习单不改变库银、考成与声望")
	_expect((demo.get("warehouse") as Dictionary) == warehouse_before and float(demo.get("garment_job_remaining")) < 0.0, "练习单不耗库存、不排产")
	var correct := {"garment_form_id": "scholar_dao_robe", "color_id": "songhua", "headwear": "四方平定巾"}
	demo.call("_process_practice_design", correct)
	_expect(bool(demo.get("practice_complete")), "练习单按样本的道袍、松花、平定巾判卷通过")
	_expect(is_equal_approx(float(demo.get("silver")), silver) and is_equal_approx(float(demo.get("court_performance")), performance) and is_equal_approx(float(demo.get("ritual_reputation")), reputation), "练习单通过仍不改变经营数值")


func _test_official_rejection_and_delivery(demo: Node) -> void:
	var prior_phase := int(demo.get("current_phase"))
	var prior_performance := float(demo.get("court_performance"))
	demo.set("current_phase", 3)
	var order: Dictionary = demo.get("active_official_order")
	var good_design: Dictionary = demo.call("_official_design_seed")
	good_design["garment_form_id"] = "civil_official_round_collar_robe"
	good_design["shape_id"] = "civil_official_round_collar_robe"
	good_design["color_id"] = "official_blue"
	good_design["badge_class"] = "civil"
	good_design["badge_side"] = "civil"
	good_design["material_id"] = "robe_fabric"
	good_design["quality"] = maxf(float(order.get("quality_min", 60)), 60.0)
	var wrong_design := good_design.duplicate(true)
	wrong_design["garment_form_id"] = "scholar_dao_robe"
	var warehouse: Dictionary = demo.get("warehouse")
	warehouse["robe_fabric"] = maxi(1, int(warehouse.get("robe_fabric", 0)))
	var dyed_batches: Dictionary = warehouse.get("robe_fabric_color_batches", {})
	dyed_batches["official_blue"] = 0
	warehouse["robe_fabric_color_batches"] = dyed_batches
	warehouse["badge"] = maxi(1, int(warehouse.get("badge", 0)))
	demo.set("practice_complete", true)
	demo.call("_accept_official_order")
	var balance_before_rejection := float(demo.get("silver"))
	var performance_before_rejection := float(demo.get("court_performance"))
	demo.call("_process_official_design", wrong_design)
	_expect(float(demo.get("garment_job_remaining")) < 0.0, "官单错误形制未进入裁绣工序")
	_expect(str(demo.get("last_notice")).contains("形制"), "官单驳回提示指出形制问题")
	_expect(is_equal_approx(float(demo.get("silver")), balance_before_rejection), "官单驳回前不发放交旨银两")
	_expect(is_equal_approx(float(demo.get("court_performance")), performance_before_rejection - 3.0), "首张正式官单驳回考成 -3")
	var wrong_color_design := good_design.duplicate(true)
	wrong_color_design["color_id"] = "vermilion"
	var performance_before_color_rejection := float(demo.get("court_performance"))
	demo.call("_process_official_design", wrong_color_design)
	_expect(float(demo.get("garment_job_remaining")) < 0.0, "官单错色未进入裁绣工序")
	_expect(is_equal_approx(float(demo.get("court_performance")), performance_before_color_rejection - 3.0), "官单错色驳回考成 -3")
	var silver_before_missing_batch := float(demo.get("silver"))
	var performance_before_missing_batch := float(demo.get("court_performance"))
	demo.call("_process_official_design", good_design)
	_expect(float(demo.get("garment_job_remaining")) < 0.0, "缺少官青袍料批次时不能落印排产")
	_expect(is_equal_approx(float(demo.get("silver")), silver_before_missing_batch) and is_equal_approx(float(demo.get("court_performance")), performance_before_missing_batch), "袍料批次不足提示不扣款也不扣考成")
	dyed_batches["official_blue"] = 1
	warehouse["robe_fabric_color_batches"] = dyed_batches
	demo.call("_process_official_design", good_design)
	_expect(float(demo.get("garment_job_remaining")) >= 0.0, "修正形制后官单进入裁绣工序")
	demo.call("_process_garment_queue", 8.1)
	_expect(bool(demo.get("official_complete")), "官单成衣制作完成后落印交旨")
	_expect(is_equal_approx(float(demo.get("court_performance")), prior_performance), "两次驳回 -6 后正式官单完成 +6")
	_expect(is_equal_approx(float(demo.get("silver")), balance_before_rejection + 8.4), "正式官单完工后才拨银 8.4")
	_expect(int(dyed_batches.get("official_blue", 0)) == 0, "交旨消耗一批官青袍料")
	demo.set("current_phase", prior_phase)


func _test_payroll_formula(demo: Node) -> void:
	var previous_silver := float(demo.get("silver"))
	var previous_progress := float(demo.get("year_progress"))
	var artisans := int(demo.get("artisans"))
	var seconds_per_year := float(demo.call("_current_era").get("seconds_per_year", 0.0))
	demo.set("silver", 100.0)
	demo.set("year_progress", 0.0)
	demo.call("_process_yearly_payroll", seconds_per_year)
	var expected := 100.0 - 1.5 * float(artisans)
	_expect(is_equal_approx(float(demo.get("silver")), expected), "年终岁俸按 1.5 × 匠人池结算")
	demo.set("silver", previous_silver)
	demo.set("year_progress", previous_progress)


func _test_era_jump_preserves_state(demo: Node) -> void:
	var before_occupied_source: Dictionary = demo.get("occupied")
	var before_warehouse_source: Dictionary = demo.get("warehouse")
	var before_occupied: Dictionary = before_occupied_source.duplicate(true)
	var before_warehouse: Dictionary = before_warehouse_source.duplicate(true)
	var before_building_signature := _building_signature(before_occupied)
	var before_silver := float(demo.get("silver"))
	var before_performance := float(demo.get("court_performance"))
	var before_reputation := float(demo.get("ritual_reputation"))
	var artisans := int(demo.get("artisans"))
	var sun: DirectionalLight3D = demo.get("sun")
	var before_light := sun.light_color if sun else Color.BLACK
	demo.set("silver", 100.0)
	demo.set("year_progress", 23.9)
	demo.call("_jump_era", 2)
	var era: Dictionary = demo.call("_current_era")
	var occupied_after: Dictionary = demo.get("occupied")
	var warehouse_after: Dictionary = demo.get("warehouse")
	var after_light := sun.light_color if sun else before_light
	_expect(int(demo.get("era_index")) == 2 and str(era.get("id", "")) == "wanli", "演示跳幕切换到万历规则")
	_expect(_building_signature(occupied_after) == before_building_signature, "跳幕保留全部建筑及其地块")
	_expect(warehouse_after == before_warehouse, "跳幕保留仓库库存")
	_expect(int(demo.get("artisans")) == artisans, "跳幕保留匠人池")
	_expect(is_equal_approx(float(demo.get("silver")), 100.0), "跳幕不扣除被跳过年份的岁俸")
	_expect(is_equal_approx(float(demo.get("court_performance")), before_performance) and is_equal_approx(float(demo.get("ritual_reputation")), before_reputation), "跳幕保留考成与礼序声望")
	_expect(int(demo.get("current_phase")) == 4 and float(demo.get("year_progress")) < 1.0 and after_light != before_light, "跳幕切换万历阶段与天光并清零岁俸进度")
	_expect(before_occupied.size() > 0 and before_silver != 100.0, "跳幕测试前保存了可比较的经营状态")


func _building_signature(occupied: Dictionary) -> Dictionary:
	var signature := {}
	for cell_value in occupied:
		var cell: Vector2i = cell_value
		var record: Dictionary = occupied[cell]
		signature["%d,%d" % [cell.x, cell.y]] = str(record.get("type", ""))
	return signature


func _test_loaded_scene_has_no_stage_flow(scene: Node) -> void:
	var stale_tokens := ["apply_stage", "unlock_stage", "stage_cleared", "current_stage"]
	var offenders: Array[String] = []
	_collect_stage_flow_references(scene, stale_tokens, offenders)
	_expect(offenders.is_empty(), "已加载场景脚本不包含旧 stage 主流程引用%s" % ("" if offenders.is_empty() else "：" + ", ".join(offenders)))
	_expect(scene.get_node_or_null("WorldMap2D") == null, "已加载场景不实例化旧选关地图")


func _collect_stage_flow_references(node: Node, tokens: Array, offenders: Array[String]) -> void:
	var script_resource: Variant = node.get_script()
	if script_resource is Script:
		var source := str(script_resource.get("source_code"))
		for token in tokens:
			if source.contains(str(token)):
				offenders.append("%s:%s" % [str(node.get_path()), str(token)])
				break
	for child in node.get_children():
		_collect_stage_flow_references(child, tokens, offenders)


func _test_order_sample_catalogs() -> void:
	var sample_path := ""
	for candidate in ORDER_SAMPLE_PATHS:
		if FileAccess.file_exists(str(candidate)):
			sample_path = str(candidate)
			break
	if sample_path.is_empty():
		_skip("订单样本接入：没有找到 order_samples_v1.json")
		return

	var samples: Variant = JSON.parse_string(FileAccess.get_file_as_string(sample_path))
	if not (samples is Dictionary):
		_expect(false, "订单样本 JSON 可解析")
		return
	_expect(true, "订单样本 JSON 可解析")
	var orders_by_type: Dictionary = {}
	for item in samples.get("orders", []):
		if item is Dictionary:
			orders_by_type[str(item.get("type", ""))] = item
	for order_type in ["practice", "official", "civilian"]:
		_expect(orders_by_type.has(order_type), "样本包含 %s 订单" % order_type)
	if not orders_by_type.has("practice") or not orders_by_type.has("official") or not orders_by_type.has("civilian"):
		return

	var panel_script := load(DESIGN_PANEL_PATH) as Script
	if panel_script == null:
		_expect(false, "衣冠设计台过滤接口脚本可加载")
		return
	var panel := panel_script.new() as Control
	if panel == null:
		_expect(false, "衣冠设计台可实例化用于订单选项校验")
		return
	root.add_child(panel)
	await process_frame
	if not panel.has_method("set_order_catalog_filters") or not panel.has_method("_order_catalog_value_allowed"):
		_expect(false, "衣冠设计台具有逐单选项过滤 API")
		panel.queue_free()
		return
	_expect(true, "衣冠设计台具有逐单选项过滤 API")
	var all_materials := {
		"cotton_cloth": {"quantity": 1, "quality": 80, "base_value": 10.0},
		"ramie_cloth": {"quantity": 1, "quality": 80, "base_value": 10.0},
		"colored_cloth": {"quantity": 1, "quality": 80, "base_value": 10.0},
		"robe_fabric": {"quantity": 1, "quality": 80, "base_value": 20.0},
		"brocade_robe_fabric": {"quantity": 1, "quality": 90, "base_value": 30.0},
		"gold_brocade_robe_fabric": {"quantity": 1, "quality": 95, "base_value": 40.0},
	}
	panel.call("set_material_inventory", all_materials, 4)
	for order_type in ["practice", "official", "civilian"]:
		var order: Dictionary = orders_by_type[order_type]
		var options: Dictionary = order.get("options", {})
		var checks: Dictionary = {}
		var sample_checks: Array = order.get("checks", [])
		var requirements: Dictionary = order.get("requirements", {})
		if sample_checks.has("main_color"):
			checks["required_color_id"] = str(requirements.get("main_color", ""))
		if sample_checks.has("badge_id"):
			checks["required_badge_id"] = str(requirements.get("badge_id", ""))
		if sample_checks.has("headwear"):
			checks["required_headwear_id"] = str(requirements.get("headwear", ""))
		panel.call("set_order_catalog_filters", options, {})
		_expect_order_option_values(panel, order_type, options)
	panel.call("set_order_catalog_filters", {}, {})
	panel.queue_free()


func _test_three_era_economy() -> void:
	var packed_scene := load(DEMO_SCENE_PATH) as PackedScene
	if packed_scene == null:
		_expect(false, "三朝经营测试可加载 demo 场景")
		return
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var demo := scene.get_node_or_null("MingZhizaoDemo")
	if demo == null:
		_expect(false, "三朝经营测试场景实例已就绪")
		scene.queue_free()
		return
	demo.set_process(false)
	_test_era_yongle_founding(demo)
	_test_era_hongzhi_assessment(demo)
	_test_era_hongzhi_trade_and_audit(demo)
	_test_era_wanli_finance(demo)
	_test_era_panel_orders(demo)
	scene.queue_free()


func _test_era_yongle_founding(demo: Node) -> void:
	var ledger: Variant = demo.get("ledger")
	var era: Dictionary = demo.call("_current_era")
	_expect(int(demo.get("era_index")) == 0 and str(era.get("id", "")) == "yongle" and not bool(ledger.get("founded")), "永乐开局为礼制重建且三坊尚未复工")
	for item in [[Vector2i(0, 9), "farm"], [Vector2i(1, 9), "loom"], [Vector2i(2, 9), "embroidery_tailor"]]:
		demo.call("_try_build", item[0], item[1])
	_expect(bool(demo.call("_has_workshop", "farm")) and bool(demo.call("_has_workshop", "loom")) and bool(demo.call("_has_workshop", "embroidery_tailor")), "永乐可在可建格建成农圃、织机坊与裁绣坊")
	_expect(is_equal_approx(float(demo.call("_production_seconds", "farm")), 8.0) and is_equal_approx(float(demo.call("_production_seconds", "loom")), 12.0) and is_equal_approx(float(demo.call("_production_seconds", "embroidery_tailor")), 8.0), "作坊生产周期按规格取 8/12/8 秒")
	var silver_before := float(demo.get("silver"))
	var artisans_before := int(demo.get("artisans"))
	var grain_before := int((demo.get("warehouse") as Dictionary).get("grain", 0))
	ledger.call("tick", demo)
	_expect(not bool(ledger.get("founded")) and is_equal_approx(float(demo.get("silver")), silver_before), "永乐未出布时三坊复工不结算")
	var warehouse: Dictionary = demo.get("warehouse")
	warehouse["cotton_cloth"] = int(warehouse.get("cotton_cloth", 0)) + 1
	ledger.call("tick", demo)
	_expect(bool(ledger.get("founded")) and int(warehouse.get("grain", 0)) == grain_before - 2, "永乐备齐三坊与一匹布后拨粮 2 份复工")
	_expect(int(demo.get("artisans")) == artisans_before + 1 and is_equal_approx(float(demo.get("silver")), silver_before + 24.0), "永乐三坊复工招匠 1 名并获拨银 24 两")
	ledger.call("tick", demo)
	_expect(is_equal_approx(float(demo.get("silver")), silver_before + 24.0) and int(demo.get("artisans")) == artisans_before + 1, "永乐三坊复工奖励只结算一次")
	_expect(str(ledger.call("summary", demo)).contains("礼制重建") and str(ledger.call("details", demo)).contains("三坊"), "永乐账簿写明三坊复工目标")


func _test_era_hongzhi_assessment(demo: Node) -> void:
	var ledger: Variant = demo.get("ledger")
	demo.call("_jump_era", 1)
	var era: Dictionary = demo.call("_current_era")
	_expect(int(demo.get("era_index")) == 1 and str(era.get("id", "")) == "hongzhi" and int(demo.get("current_phase")) == 3, "跳幕进入弘治·务本崇俭并开放丝染阶段")
	var order: Dictionary = demo.get("active_official_order")
	_expect(str(order.get("form", "")) == "military_official_ye_sa" and int(order.get("rank", 0)) == 4 and str(order.get("badge", "")) == "tiger" and str(order.get("color", "")) == "fei_qiancao", "弘治官单为四品绯色武官曳撒虎补")
	_expect(not bool(order.get("gold", false)) and is_equal_approx(float(era.get("seconds_per_year", 0.0)), 20.0), "弘治官单不要求金线且每 20 秒一年")
	var seed_design: Dictionary = demo.call("_official_design_seed")
	_expect(str(seed_design.get("material_id", "")) == "robe_fabric" and not bool(seed_design.get("gold_thread", false)), "弘治官单画样种子用普通袍料且不勾金线")
	_expect(int(demo.call("_current_year")) == 1488, "弘治纪年自 1488 年起")

	ledger.set("reviews", 0)
	ledger.set("support", 0)
	demo.set("era_elapsed", 0.0)
	var warehouse: Dictionary = demo.get("warehouse")
	warehouse["grain"] = 5
	demo.set("court_performance", 65.0)
	demo.set("artisans", 5)
	ledger.call("tick", demo)
	_expect(int(ledger.get("reviews")) == 0 and int(warehouse.get("grain", 0)) == 5, "弘治未满 90 秒不查粮")
	demo.set("era_elapsed", 185.0)
	ledger.call("tick", demo)
	_expect(int(ledger.get("reviews")) == 2 and int(ledger.get("support")) == 2, "弘治第 90、180 秒各查粮一次并记民心")
	_expect(int(warehouse.get("grain", 0)) == 1 and is_equal_approx(float(demo.get("court_performance")), 71.0), "弘治两次足粮拨粮 4 份并加考成 6")
	_expect(int(demo.get("artisans")) == 6, "弘治民心达 2 时乡民荐匠 1 名")
	warehouse["grain"] = 0
	demo.set("era_elapsed", 270.0)
	ledger.call("tick", demo)
	_expect(int(ledger.get("reviews")) == 3 and int(ledger.get("support")) == 2 and is_equal_approx(float(demo.get("court_performance")), 67.0), "弘治缺粮查粮扣考成 4 且不加民心")
	demo.set("era_elapsed", 400.0)
	ledger.call("tick", demo)
	_expect(int(ledger.get("reviews")) == 4 and is_equal_approx(float(demo.get("court_performance")), 63.0), "弘治四次查粮后不再结算")
	var details := str(ledger.call("details", demo))
	_expect(details.contains("查粮 4/4") and details.contains("套裁") and details.contains("赶工"), "弘治账簿写明查粮进度与套裁/赶工规则")
	_expect(str(ledger.call("summary", demo)).contains("节用考核"), "弘治账簿摘要显示节用考核")


func _test_era_hongzhi_trade_and_audit(demo: Node) -> void:
	var ledger: Variant = demo.get("ledger")
	demo.set("era_elapsed", 0.0)
	demo.set("court_performance", 70.0)
	ledger.set("thrift", 0)
	ledger.set("waste", 0)
	ledger.set("sales", 0)
	ledger.set("partner", false)
	ledger.set("audit_note", "")
	var thrifty := {"quality": 80, "gold_thread": false, "pieces_used": 1}
	ledger.call("record_delivery", demo, thrifty, "cotton_cloth", false)
	_expect(int(ledger.get("thrift")) == 1 and is_equal_approx(float(demo.get("court_performance")), 74.0) and str(ledger.get("audit_note")).contains("节材优作"), "弘治节材优作加考成 4")
	ledger.call("record_delivery", demo, {"quality": 70, "gold_thread": false, "pieces_used": 1}, "ramie_cloth", false)
	_expect(int(ledger.get("thrift")) == 1 and is_equal_approx(float(demo.get("court_performance")), 74.0) and str(ledger.get("audit_note")).contains("品质不足 75"), "弘治品质不足 75 不获节用奖")
	ledger.call("record_delivery", demo, {"quality": 85, "gold_thread": false, "pieces_used": 2}, "cotton_cloth", false)
	_expect(int(ledger.get("thrift")) == 1 and is_equal_approx(float(demo.get("court_performance")), 74.0) and str(ledger.get("audit_note")).contains("赶工多用一匹"), "弘治赶工多用一匹不获节用奖")
	var gold_order := {"quality": 85, "gold_thread": true, "pieces_used": 1}
	ledger.call("record_delivery", demo, gold_order, "cotton_cloth", false)
	_expect(int(ledger.get("waste")) == 1 and is_equal_approx(float(demo.get("court_performance")), 74.0), "弘治首单贵料只记档不扣考成")
	ledger.call("record_delivery", demo, {"quality": 85, "gold_thread": false, "pieces_used": 1}, "brocade_robe_fabric", false)
	_expect(int(ledger.get("waste")) == 2 and is_equal_approx(float(demo.get("court_performance")), 69.0) and str(ledger.get("audit_note")).contains("御史质疑"), "弘治贵料第二单起扣考成 5")
	ledger.call("record_delivery", demo, gold_order, "robe_fabric", true)
	_expect(int(ledger.get("waste")) == 3 and is_equal_approx(float(demo.get("court_performance")), 64.0), "弘治民单用丝袍料也记贵料")
	ledger.call("record_delivery", demo, thrifty, "colored_cloth", false)
	ledger.call("record_delivery", demo, thrifty, "colored_cloth", false)
	_expect(int(ledger.get("thrift")) == 3 and is_equal_approx(float(demo.get("court_performance")), 72.0), "弘治节材奖励最多累计三单")
	ledger.call("record_delivery", demo, thrifty, "colored_cloth", false)
	_expect(int(ledger.get("thrift")) == 3 and is_equal_approx(float(demo.get("court_performance")), 72.0) and str(ledger.get("audit_note")).contains("节用奖励已满"), "弘治节材三单后不再加考成")

	ledger.set("thrift", 0)
	ledger.set("waste", 0)
	ledger.set("sales", 0)
	ledger.set("partner", false)
	ledger.set("careful_cut", true)
	demo.set("court_performance", 70.0)
	demo.set("silver", 100.0)
	demo.set("era_elapsed", 0.0)
	demo.set("quality_current", 80.0)
	demo.set("sample_civilian_complete", false)
	demo.set("civilian_order_accepted", true)
	demo.set("garment_job_remaining", -1.0)
	demo.set("garment_job_route", "")
	var warehouse: Dictionary = demo.get("warehouse")
	warehouse["cotton_cloth"] = 4
	warehouse["gold_thread"] = 2
	warehouse["robe_fabric"] = 0
	warehouse["robe_fabric_color_batches"] = {"fei_qiancao": 0, "official_blue": 0}
	var design_one := {"material_id": "cotton_cloth", "shape_id": "womens_daily_attire", "color_id": "ouhe", "motif_id": "small_lotus", "quality": 78}
	var silver_before := float(demo.get("silver"))
	demo.call("_process_civilian_design", design_one)
	_expect(float(demo.get("garment_job_remaining")) > 7.9 and int(warehouse.get("cotton_cloth", 0)) == 3 and int(ledger.get("sales")) == 0, "弘治民单落印先扣一匹套裁布且完工前不结算")
	demo.call("_process_garment_queue", 8.1)
	_expect(int(ledger.get("sales")) == 1 and int(ledger.get("thrift")) == 1 and is_equal_approx(float(demo.get("court_performance")), 74.0), "弘治民单完工后记商单并获节材加考成")
	_expect(is_equal_approx(float(demo.get("silver")), silver_before + _expected_sample_civilian_price(78.0, 0.9)), "弘治棉布民单按品质与契合结算 10.56 两")
	_expect(not bool(demo.get("sample_civilian_complete")) and not bool(demo.get("civilian_order_accepted")), "弘治民单完工后可再次承接")
	_expect(bool(demo.call("_accept_civilian_order")), "弘治民单可重复承接")
	var design_two := {"material_id": "cotton_cloth", "shape_id": "womens_daily_attire", "color_id": "ouhe", "motif_id": "small_lotus", "quality": 80, "gold_thread": true}
	silver_before = float(demo.get("silver"))
	demo.call("_process_civilian_design", design_two)
	_expect(float(demo.get("garment_job_remaining")) > 7.9 and int(warehouse.get("cotton_cloth", 0)) == 2 and int(warehouse.get("gold_thread", 0)) == 1, "弘治织金民单扣棉布一匹与金线一轴")
	demo.call("_process_garment_queue", 8.1)
	_expect(int(ledger.get("sales")) == 2 and int(ledger.get("waste")) == 1, "弘治第二笔民单记商单与贵料")
	_expect(is_equal_approx(float(demo.get("silver")), silver_before + _expected_sample_civilian_price(80.0, 0.9) + 16.0), "弘治加金线民单加价 16 两")
	_expect(str(ledger.get("audit_note")).contains("商人邀约已到"), "弘治交满两笔民单触发商人邀约")
	ledger.call("trade", demo, "partner")
	_expect(not bool(ledger.get("partner")), "未建绸缎市集不能与商行签约")
	demo.call("_try_build", Vector2i(3, 9), "silk_market")
	_expect(bool(demo.call("_has_workshop", "silk_market")), "弘治可建绸缎市集")
	ledger.call("trade", demo, "partner")
	_expect(bool(ledger.get("partner")), "交满两笔民单并建绸缎市集后可签约")
	var gold_before := int(warehouse.get("gold_thread", 0))
	var silver_before_gold := float(demo.get("silver"))
	ledger.call("trade", demo, "gold")
	_expect(int(warehouse.get("gold_thread", 0)) == gold_before + 1 and is_equal_approx(float(demo.get("silver")), silver_before_gold - 9.0), "签约后账簿购金线每轴 9 两")
	_expect(bool(demo.call("_accept_civilian_order")), "签约后弘治民单仍可承接")
	var design_three := {"material_id": "cotton_cloth", "shape_id": "womens_daily_attire", "color_id": "ouhe", "motif_id": "small_lotus", "quality": 80, "gold_thread": true}
	silver_before = float(demo.get("silver"))
	demo.call("_process_civilian_design", design_three)
	demo.call("_process_garment_queue", 8.1)
	_expect(int(ledger.get("sales")) == 3 and is_equal_approx(float(demo.get("silver")), silver_before + _expected_sample_civilian_price(80.0, 0.9) * 1.3 + 16.0), "签约后弘治民单加价三成并仍加织金 16 两")
	_expect(int(ledger.get("waste")) == 2, "弘治第三笔金线民单继续记贵料")
	ledger.set("careful_cut", false)
	warehouse["cotton_cloth"] = 1
	_expect(bool(demo.call("_accept_civilian_order")), "弘治赶工测试可承接民单")
	demo.call("_process_civilian_design", {"material_id": "cotton_cloth", "shape_id": "womens_daily_attire", "color_id": "ouhe", "motif_id": "small_lotus", "quality": 80})
	_expect(float(demo.get("garment_job_remaining")) < 0.0 and int(warehouse.get("cotton_cloth", 0)) == 1, "弘治赶工须同类布两匹且不足时不落印")
	warehouse["cotton_cloth"] = 2
	demo.call("_process_civilian_design", {"material_id": "cotton_cloth", "shape_id": "womens_daily_attire", "color_id": "ouhe", "motif_id": "small_lotus", "quality": 80})
	_expect(float(demo.get("garment_job_remaining")) > 3.9 and float(demo.get("garment_job_remaining")) < 4.1 and int(warehouse.get("cotton_cloth", 0)) == 0, "弘治赶工用两匹布且工时减半")
	demo.call("_process_garment_queue", 4.1)
	_expect(int(ledger.get("sales")) == 4 and str(ledger.get("audit_note")).contains("赶工多用一匹"), "弘治赶工完工后计商单但不获节用奖")
	ledger.set("careful_cut", true)


func _test_era_wanli_finance(demo: Node) -> void:
	var ledger: Variant = demo.get("ledger")
	demo.call("_jump_era", 2)
	var era: Dictionary = demo.call("_current_era")
	_expect(int(demo.get("era_index")) == 2 and str(era.get("id", "")) == "wanli" and int(demo.get("current_phase")) == 4, "跳幕进入万历·奢华与财政并开放金线花楼")
	_expect(str(ledger.call("summary", demo)).contains("岁造") and str(ledger.call("summary", demo)).contains("竞售"), "万历账簿摘要显示岁造与竞售进度")
	var seed_design: Dictionary = demo.call("_official_design_seed")
	_expect(str(seed_design.get("shape_id", "")) == "civil_official_round_collar_robe" and str(seed_design.get("color_id", "")) == "fei_qiancao" and str(seed_design.get("badge_id", "")) == "crane" and str(seed_design.get("material_id", "")) == "gold_brocade_robe_fabric" and bool(seed_design.get("gold_thread", false)), "万历官单画样种子为一品仙鹤织金朝服并勾金线")
	ledger.set("dues", 0)
	ledger.set("wins", 0)
	ledger.set("bid_sold", false)
	ledger.set("thrift", 0)
	ledger.set("waste", 0)
	ledger.set("sales", 0)
	demo.set("era_elapsed", 0.0)
	demo.set("silver", 100.0)
	demo.set("court_performance", 70.0)
	ledger.call("tick", demo)
	_expect(int(ledger.get("dues")) == 0 and is_equal_approx(float(demo.get("silver")), 100.0), "万历未满 120 秒不征岁造")
	demo.set("era_elapsed", 125.0)
	ledger.call("tick", demo)
	_expect(int(ledger.get("dues")) == 1 and is_equal_approx(float(demo.get("silver")), 70.0) and is_equal_approx(float(demo.get("court_performance")), 70.0), "万历第 120 秒征岁造银 30 两")
	demo.set("era_elapsed", 250.0)
	ledger.call("tick", demo)
	_expect(int(ledger.get("dues")) == 2 and is_equal_approx(float(demo.get("silver")), 40.0), "万历第 240 秒再征岁造银 30 两")
	ledger.set("dues", 2)
	demo.set("era_elapsed", 365.0)
	demo.set("silver", 10.0)
	ledger.call("tick", demo)
	_expect(int(ledger.get("dues")) == 3 and float(demo.get("silver")) < 0.0 and is_equal_approx(float(demo.get("court_performance")), 64.0) and str(ledger.get("tax_note")).contains("亏空扣考成 6"), "万历岁造亏空扣考成 6")
	demo.set("era_elapsed", 600.0)
	ledger.call("tick", demo)
	_expect(int(ledger.get("dues")) == 3, "万历三笔岁造缴清后不再征银")

	ledger.set("dues", 1)
	ledger.set("wins", 0)
	ledger.set("bid_sold", false)
	ledger.set("partner", false)
	demo.set("era_elapsed", 130.0)
	demo.set("quality_current", 80.0)
	demo.set("silver", 50.0)
	var warehouse: Dictionary = demo.get("warehouse")
	warehouse["gold_brocade_robe_fabric"] = 2
	warehouse["brocade_robe_fabric"] = 1
	ledger.call("trade", demo, "bid")
	_expect(int(ledger.get("wins")) == 1 and bool(ledger.get("bid_sold")) and is_equal_approx(float(demo.get("silver")), 94.0) and int(warehouse.get("gold_brocade_robe_fabric", 0)) == 1, "万历竞售织金锦按本轮出价 44 两成交")
	var silver_after_bid := float(demo.get("silver"))
	ledger.call("trade", demo, "bid")
	_expect(int(ledger.get("wins")) == 1 and is_equal_approx(float(demo.get("silver")), silver_after_bid), "万历每轮限售一匹织金锦")
	var brocade_before := int(warehouse.get("brocade_robe_fabric", 0))
	ledger.call("trade", demo, "brocade")
	_expect(int(warehouse.get("brocade_robe_fabric", 0)) == brocade_before - 1 and is_equal_approx(float(demo.get("silver")), silver_after_bid + 18.0), "万历妆花锦可售 18 两")
	ledger.set("dues", 1)
	demo.set("silver", 100.0)
	demo.set("era_elapsed", 245.0)
	ledger.call("tick", demo)
	_expect(int(ledger.get("dues")) == 2 and not bool(ledger.get("bid_sold")), "万历缴下一笔岁造后竞售换轮")
	demo.set("quality_current", 84.0)
	silver_after_bid = float(demo.get("silver"))
	ledger.call("trade", demo, "bid")
	_expect(int(ledger.get("wins")) == 1 and is_equal_approx(float(demo.get("silver")), silver_after_bid), "万历品质未达本轮门槛不能竞售")
	demo.set("quality_current", 85.0)
	ledger.call("trade", demo, "bid")
	_expect(int(ledger.get("wins")) == 2 and bool(ledger.get("bid_sold")) and is_equal_approx(float(demo.get("silver")), silver_after_bid + 52.0) and int(warehouse.get("gold_brocade_robe_fabric", 0)) == 0, "万历第二轮以 52 两竞售织金锦")
	ledger.set("sales", 0)
	ledger.set("thrift", 0)
	ledger.set("waste", 0)
	ledger.call("record_delivery", demo, {"quality": 90, "gold_thread": false, "pieces_used": 1}, "cotton_cloth", true)
	_expect(int(ledger.get("sales")) == 0 and int(ledger.get("thrift")) == 0 and int(ledger.get("waste")) == 0, "万历不再套用弘治节用考核")


func _test_era_panel_orders(demo: Node) -> void:
	var ledger: Variant = demo.get("ledger")
	demo.set("era_elapsed", 0.0)
	demo.set("current_phase", 4)
	demo.set("official_accepted", false)
	demo.set("official_complete", false)
	demo.set("official_failed", false)
	demo.set("garment_job_remaining", -1.0)
	demo.set("garment_job_route", "")
	demo.set("quality_current", 80.0)
	demo.set("silver", 100.0)
	demo.set("court_performance", 65.0)
	demo.set("ritual_reputation", 0.0)
	var warehouse: Dictionary = demo.get("warehouse")
	warehouse["gold_thread"] = 1
	warehouse["gold_brocade_robe_fabric"] = 1
	warehouse["badge"] = 1
	warehouse["garment"] = 0
	demo.call("_open_office_panel")
	var panel: Control = demo.get("design_panel")
	_expect(bool(demo.get("official_accepted")) and is_instance_valid(panel) and panel.visible, "万历官单可从织造署接令并打开设计台")
	var accepted := bool(panel.call("confirm_design")) if is_instance_valid(panel) else false
	_expect(accepted and str(demo.get("garment_job_route")) == "official", "万历官单默认画样（织金袍料＋金线）可确认落印")
	_expect(int(warehouse.get("gold_thread", 0)) == 0 and int(warehouse.get("gold_brocade_robe_fabric", 0)) == 0 and int(warehouse.get("badge", 0)) == 0, "万历官单落印扣除织金袍料、官补与金线各一")
	demo.call("_process_garment_queue", 8.1)
	_expect(bool(demo.get("official_complete")) and is_equal_approx(float(demo.get("court_performance")), 75.0) and is_equal_approx(float(demo.get("silver")), 118.0), "万历官单完工交旨加考成 10 并拨银 18 两")
	_expect(int(warehouse.get("garment", 0)) >= 1, "万历官单成衣入库")

	demo.call("_jump_era", 1)
	demo.set("era_elapsed", 0.0)
	demo.set("official_accepted", false)
	demo.set("official_complete", false)
	demo.set("official_failed", false)
	demo.set("garment_job_remaining", -1.0)
	demo.set("garment_job_route", "")
	demo.set("quality_current", 75.0)
	demo.set("silver", 100.0)
	demo.set("court_performance", 65.0)
	demo.set("ritual_reputation", 0.0)
	warehouse = demo.get("warehouse")
	warehouse["robe_fabric"] = 1
	warehouse["robe_fabric_color_batches"] = {"official_blue": 0, "fei_qiancao": 1}
	warehouse["badge"] = 1
	warehouse["gold_thread"] = 0
	ledger.set("thrift", 0)
	ledger.set("waste", 0)
	demo.call("_open_office_panel")
	panel = demo.get("design_panel")
	_expect(bool(demo.get("official_accepted")) and is_instance_valid(panel) and panel.visible, "弘治官单可从织造署接令并打开设计台")
	accepted = bool(panel.call("confirm_design")) if is_instance_valid(panel) else false
	_expect(accepted and str(demo.get("garment_job_route")) == "official", "弘治官单默认画样（武官曳撒＋普通袍料）可确认落印")
	_expect(int(warehouse.get("robe_fabric", 0)) == 0 and int((warehouse.get("robe_fabric_color_batches", {}) as Dictionary).get("fei_qiancao", 0)) == 0 and int(warehouse.get("badge", 0)) == 0, "弘治官单落印扣除绯色袍料与官补")
	demo.call("_process_garment_queue", 8.1)
	_expect(bool(demo.get("official_complete")) and is_equal_approx(float(demo.get("court_performance")), 79.0) and is_equal_approx(float(demo.get("silver")), 118.0), "弘治官单完工交旨加考成 10 与节材 4、拨银 18 两")
	_expect(int(ledger.get("thrift")) == 1, "弘治官单完工同时计入节用考核")

	demo.set("sample_civilian_complete", false)
	demo.set("civilian_order_accepted", false)
	demo.set("garment_job_remaining", -1.0)
	demo.set("garment_job_route", "")
	demo.set("quality_current", 80.0)
	warehouse["cotton_cloth"] = 1
	warehouse["gold_thread"] = 1
	ledger.set("thrift", 0)
	ledger.set("waste", 0)
	ledger.set("sales", 0)
	ledger.set("partner", false)
	demo.call("_open_civilian_design")
	panel = demo.get("design_panel")
	_expect(is_instance_valid(panel) and panel.visible, "弘治民单可从设计台打开画样")
	if is_instance_valid(panel):
		panel.call("_select_item_by_metadata", panel.get("material_select"), "id", "cotton_cloth")
		var gold_toggle: CheckBox = panel.get("gold_thread_toggle")
		gold_toggle.set_pressed_no_signal(true)
		accepted = bool(panel.call("confirm_design"))
		_expect(accepted and float(demo.get("garment_job_remaining")) > 7.9, "弘治民单设计台可勾选金线并落印")
		_expect(int(warehouse.get("cotton_cloth", 0)) == 0 and int(warehouse.get("gold_thread", 0)) == 0, "弘治金线民单落印扣除棉布与金线")
		demo.call("_process_garment_queue", 8.1)
		_expect(int(ledger.get("sales")) == 1 and int(ledger.get("waste")) == 1, "设计台交付的弘治金线民单计入商单与贵料")


func _test_event_system_and_tribute() -> void:
	var packed_scene := load(DEMO_SCENE_PATH) as PackedScene
	var scene := packed_scene.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var demo := scene.get_node_or_null("MingZhizaoDemo")
	if demo == null:
		_expect(false, "事件测试 demo 实例已就绪")
		scene.queue_free()
		return

	var chronicle: Variant = demo.get("chronicle")
	var data: Dictionary = chronicle.get("data")
	_expect((data.get("era_previews", {}) as Dictionary).size() == 3, "事件数据包含三朝预告")
	_expect((data.get("events", []) as Array).size() == 7, "事件数据包含七项朝代事件")
	_expect((data.get("interludes", []) as Array).size() == 4, "事件数据包含四项时代过渡事件")
	_expect((data.get("orders", []) as Array).size() == 6, "事件数据包含六项特贡订单")

	# 所有事件配图均已导入且可加载为 Texture2D
	var all_images_ok := true
	var checked_paths: Dictionary = {}
	for preview in (data.get("era_previews", {}) as Dictionary).values():
		var img_path := str((preview as Dictionary).get("image", ""))
		if img_path != "" and not checked_paths.has(img_path):
			checked_paths[img_path] = true
			if not (ResourceLoader.exists(img_path) and load(img_path) is Texture2D):
				all_images_ok = false
	for key in ["events", "interludes", "orders"]:
		for item in data.get(key, []):
			var img_path := str((item as Dictionary).get("image", ""))
			if img_path != "" and not checked_paths.has(img_path):
				checked_paths[img_path] = true
				if not (ResourceLoader.exists(img_path) and load(img_path) is Texture2D):
					all_images_ok = false
	_expect(all_images_ok and checked_paths.size() >= 10, "全部事件与预告插画均可作为 Texture2D 加载（共 %d 张）" % checked_paths.size())

	# 开卷事件卡默认弹出并暂停游戏时间
	_expect(is_instance_valid(demo.get("event_dialog")), "开局弹出永乐开卷事件卡")
	_expect(bool(demo.call("_is_modal_open")), "事件弹窗打开时处于模态暂停状态")
	var elapsed_before := float(demo.get("era_elapsed"))
	demo.call("_process", 1.0)
	_expect(is_equal_approx(float(demo.get("era_elapsed")), elapsed_before), "事件弹窗期间时间保持暂停不走时")
	demo.call("_on_event_option", {"id": "enter", "label": "开卷"})
	await process_frame
	_expect(not is_instance_valid(demo.get("event_dialog")) and not bool(demo.call("_is_modal_open")), "做出选择后关闭事件弹窗并解除暂停")

	# 时代预告条在剩余 ≤60 秒时自动入队并暂停
	demo.set("era_elapsed", 305.0)
	var triggered := bool(demo.call("_tick_story_events"))
	_expect(triggered and is_instance_valid(demo.get("event_dialog")), "时代结束前 60 秒触发下一时代预告卡并暂停")
	demo.call("_close_event_dialog")
	await process_frame
	demo.set("event_queue", [])

	# 永乐郑和彩丝罗事件解锁织罗机与图鉴
	demo.set("current_phase", 3)
	demo.call("_try_build", Vector2i(3, 9), "gauze_loom")
	_expect(not (demo.get("occupied") as Dictionary).has(Vector2i(3, 9)), "领旨前不可建造织罗机")
	var zhenghe: Dictionary = chronicle.call("event_def", "yongle_zhenghe")
	demo.call("_open_event_card", "era_event", zhenghe, 0)
	demo.call("_on_event_option", (zhenghe.get("options", []) as Array)[0])
	await process_frame
	_expect(bool(chronicle.call("is_order_unlocked", "yongle_colored_gauze")), "领旨后开启郑和彩丝罗特贡")
	demo.call("_try_build", Vector2i(3, 9), "gauze_loom")
	_expect((demo.get("occupied") as Dictionary).has(Vector2i(3, 9)), "领旨后可建造织罗机")
	var warehouse: Dictionary = demo.get("warehouse")
	warehouse["raw_silk"] = 2
	warehouse["plant_dye"] = 2
	demo.call("_produce_for", "gauze_loom", {}, Vector2i(3, 9))
	_expect(int(warehouse.get("colored_gauze", 0)) == 1, "织罗机消耗生丝与染料产出彩丝罗")
	warehouse["colored_gauze"] = 3
	demo.set("quality_current", 70.0)
	_expect(bool(chronicle.call("deliver_stock_stage", demo, "yongle_colored_gauze", "gauze_three")), "彩丝罗特贡可交付完成")
	_expect(bool((chronicle.get("achievements") as Dictionary).has("treasure_fleet_atlas")), "交付彩丝罗后解锁郑和赏赐图鉴")

	# 土木堡之变：库银不足禁用按钮 + 联合商贾延续人情 + 优先救济跨朝加匠人
	var tumu: Dictionary = chronicle.call("interlude_def", "tumu_crisis")
	demo.set("silver", 10.0)
	demo.call("_open_event_card", "interlude", tumu, 1)
	var buy_option := {}
	for opt in tumu.get("options", []):
		if str((opt as Dictionary).get("id", "")) == "buy":
			buy_option = opt
	var test_btn: Button = demo.call("_event_option_button", demo.get("event_dialog"), buy_option)
	_expect(test_btn.disabled and test_btn.text.contains("库银不足"), "土木堡之变库银不足时禁用自掏库银选项")
	demo.call("_close_event_dialog")
	await process_frame
	demo.set("silver", 100.0)
	demo.set("transition_target", 1)
	var artisans_before := int(demo.get("artisans"))
	demo.call("_open_event_card", "interlude", tumu, 1)
	var people_opt: Dictionary = (tumu.get("options", []) as Array)[1]
	var guild_opt: Dictionary = (tumu.get("options", []) as Array)[3]
	chronicle.call("apply_option", demo, guild_opt, 1)
	demo.call("_on_event_option", people_opt)
	await process_frame
	_expect(bool(chronicle.call("has_flag", "partner_credit")), "联合商贾选项记录跨朝商行人情")
	_expect(int(demo.get("artisans")) == artisans_before + 2 and int(demo.get("era_index")) == 1, "优先救济跨朝入弘治后受赈织户后人入局匠人 +2")
	demo.call("_close_event_dialog")
	await process_frame

	# 弘治：有商行人情且建绸缎市集后可径行签约
	var ledger: Variant = demo.get("ledger")
	ledger.set("partner", false)
	ledger.set("sales", 0)
	demo.set("silver", 100.0)
	demo.call("_try_build", Vector2i(4, 9), "silk_market")
	ledger.call("trade", demo, "partner")
	_expect(bool(ledger.get("partner")), "凭前朝商行人情建绸缎市集后可径行签约")

	# 弘治松汀水患弹窗选项记录
	var flood: Dictionary = chronicle.call("event_def", "hongzhi_flood")
	demo.call("_open_event_card", "era_event", flood, 1)
	demo.call("_on_event_option", (flood.get("options", []) as Array)[0])
	await process_frame
	_expect(str(demo.get("flood_choice")) == "court", "松汀水患弹窗决策记入 flood_choice")

	# 弘治低品朝服特贡设计台判卷（错色僭越驳回 + 正确配比排产完工）
	demo.set("silver", 120.0)
	demo.call("_try_build", Vector2i(5, 9), "embroidery_tailor")
	chronicle.call("activate_order", demo, "hongzhi_low_rank")
	demo.call("_open_event_design", "hongzhi_low_rank", "low_rank_set")
	var court_before := float(demo.get("court_performance"))
	var prestige_before := float(demo.get("ritual_reputation"))
	warehouse["robe_fabric"] = 1
	warehouse["badge"] = 1
	demo.set("quality_current", 80.0)
	demo.call("_process_event_design", {
		"garment_form_id": "civil_official_round_collar_robe",
		"rank": 9,
		"color_id": "fei_qiancao",
		"badge_side": "civil",
		"badge_id": "paradise_flycatcher",
		"headwear": "乌纱帽",
		"material_id": "robe_fabric",
		"gold_thread": false,
		"quality": 80,
	})
	_expect(float(demo.get("court_performance")) < court_before and float(demo.get("ritual_reputation")) < prestige_before, "低品朝服错色被判僭越并扣考成与礼序")
	demo.call("_process_event_design", {
		"garment_form_id": "civil_official_round_collar_robe",
		"rank": 9,
		"color_id": "official_green",
		"badge_side": "civil",
		"badge_id": "paradise_flycatcher",
		"headwear": "乌纱帽",
		"material_id": "robe_fabric",
		"gold_thread": false,
		"quality": 80,
	})
	_expect(str(demo.get("garment_job_route")) == "event" and float(demo.get("garment_job_remaining")) > 0.0, "低品朝服正确画样进入特贡裁绣排产")
	demo.call("_process_garment_queue", 8.5)
	_expect(str(chronicle.call("order_status", "hongzhi_low_rank")) == "active", "水患匠人疲劳期间 8.5 秒尚未完成特贡裁绣")
	demo.call("_process_garment_queue", 8.5)
	_expect(str(chronicle.call("order_status", "hongzhi_low_rank")) == "completed", "低品朝服裁绣完工后结算特贡订单")

	# 局志订单簿打开/关闭且暂停状态正确
	demo.call("_open_event_board")
	await process_frame
	_expect(is_instance_valid(demo.get("event_board_overlay")) and bool(demo.call("_is_modal_open")), "局志特贡订单簿可正常打开并暂停时间")
	demo.call("_close_event_board")
	await process_frame
	_expect(not is_instance_valid(demo.get("event_board_overlay")), "局志特贡订单簿可正常关闭")

	# 万历大婚三件并行全部完成解锁传奇建筑图样「织造府」
	demo.call("_jump_era", 2)
	chronicle.call("activate_order", demo, "wanli_imperial")
	chronicle.call("complete_stage", demo, "wanli_imperial", "gunfu", true)
	chronicle.call("complete_stage", demo, "wanli_imperial", "dragon", true)
	_expect(not (chronicle.get("achievements") as Dictionary).has("legendary_weaving_office"), "万历大婚未集齐三件时不解锁织造府")
	demo.set("silver", 120.0)
	warehouse["gold_thread"] = 3
	_expect(bool(chronicle.call("deliver_craft_stage", demo, "wanli_imperial", "phoenix")), "凤冠采办可扣银与金线完成")
	_expect(bool((chronicle.get("achievements") as Dictionary).has("legendary_weaving_office")), "万历大婚三件集齐解锁传奇建筑图样织造府")

	scene.queue_free()


func _expected_sample_civilian_price(quality: float, fabric_factor: float, era_trend: float = 1.05) -> float:
	var fit := clampf(1.25 * 1.15 * fabric_factor, 0.6, 1.6)
	var quality_factor := 0.75 + quality * 0.007
	return snappedf(6.0 * fit * quality_factor * era_trend, 0.01)


func _expect_order_option_values(panel: Control, order_type: String, options: Dictionary) -> void:
	var dimensions := [
		{"key": "colors", "kind": "color"},
		{"key": "fabrics", "kind": "material"},
		{"key": "badges", "kind": "badge"},
		{"key": "headwear", "kind": "headwear"},
	]
	for dimension in dimensions:
		var values: Array = options.get(str(dimension.key), [])
		if values.is_empty():
			continue
		var all_allowed := true
		for value in values:
			if not bool(panel.call("_order_catalog_value_allowed", str(dimension.kind), value)):
				all_allowed = false
				break
		_expect(all_allowed, "%s 订单 %s 选项均可由设计台筛选器识别" % [order_type, str(dimension.key)])


func _expect(condition: bool, description: String) -> void:
	_assertion_count += 1
	if condition:
		print("[V11 SELFTEST] PASS · %s" % description)
	else:
		_failure_messages.append(description)
		push_error("[V11 SELFTEST] FAIL · %s" % description)


func _skip(description: String) -> void:
	_skip_messages.append(description)
	print("[V11 SELFTEST] SKIP · %s" % description)


func _finish(scene: Node = null) -> void:
	if is_instance_valid(scene):
		scene.queue_free()
	var passed := _assertion_count - _failure_messages.size()
	print("[V11 SELFTEST] SUMMARY · %d passed · %d failed · %d skipped" % [passed, _failure_messages.size(), _skip_messages.size()])
	if not _failure_messages.is_empty():
		quit(1)
	else:
		quit(0)
