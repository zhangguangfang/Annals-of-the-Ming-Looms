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
		"shape_id": "scholar_dao_robe",
		"color_id": "songhua",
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
