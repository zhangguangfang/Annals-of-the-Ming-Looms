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
	var compendium_test_path := "user://ming_garment_compendium_selftest.json"
	if FileAccess.file_exists(compendium_test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(compendium_test_path))
	demo.call("set_compendium_storage_path", compendium_test_path)

	_test_tutorial(demo)
	_test_map_spec(demo)
	_test_residents(demo)
	_test_resident_rename(demo)
	_test_fixed_cell_rejections(demo)
	_test_start_and_build_loop(demo)
	_test_practice_order(demo)
	_test_waterwheel_range_and_removal(demo)
	_test_production_and_civilian_delivery(demo)
	_test_official_rejection_and_delivery(demo)
	_test_official_blind_reference_ui(demo)
	_test_payroll_formula(demo)
	_test_era_jump_preserves_state(demo)
	_test_resident_routines_and_masters(demo)
	_test_garment_compendium(demo, compendium_test_path)
	_test_loaded_scene_has_no_stage_flow(disposable_scene)
	await _test_order_sample_catalogs()
	if FileAccess.file_exists(compendium_test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(compendium_test_path))
	await _test_three_era_economy()
	await _test_event_system_and_tribute()

	_finish(disposable_scene)


func _test_tutorial(demo: Node) -> void:
	var panel: Control = demo.get("tutorial_panel") as Control
	_expect(panel != null and panel.visible and bool(panel.call("is_open")), "开局自动显示掌柜教习")
	_expect(bool(demo.get("paused")), "教学期间经营自动暂歇")
	var card: Control = panel.call("get_card") as Control
	var view_rect: Rect2 = demo.get_viewport().get_visible_rect()
	var card_rect: Rect2 = card.get_global_rect()
	_expect(absf(card_rect.get_center().x - view_rect.get_center().x) <= 2.0 and absf(card_rect.get_center().y - view_rect.get_center().y) <= 2.0, "教学卡片位于屏幕正中央")
	var total := int(panel.call("get_step_count"))
	_expect(total >= 6, "掌柜教习覆盖备料、成衣、盲样核验与入鉴")
	var skip_btn: Button = panel.get("_skip_button") as Button
	_expect(skip_btn != null and skip_btn.visible and skip_btn.text.contains("跳过"), "教学页提供明显的跳过按钮")
	var prev_btn: Button = panel.get("_prev_button") as Button
	var next_btn: Button = panel.get("_next_button") as Button
	_expect(prev_btn != null and next_btn != null and next_btn.visible, "教学提供上一步与下一步操作")
	_expect(not prev_btn.visible, "第一课不显示上一步按钮")
	for i in range(1, total):
		panel.call("next_step")
		_expect(int(panel.call("get_step")) == i, "教学可翻至第 %d 课" % (i + 1))
	_expect(next_btn.text.contains("接掌官局") or next_btn.text.contains("开始经营"), "最后一课按钮引导接掌官局")
	panel.call("next_step")
	_expect(not panel.visible and not bool(panel.call("is_open")) and not bool(demo.get("paused")), "走完教学后关闭卡片并恢复经营")
	demo.call("_open_tutorial")
	_expect(panel.visible and bool(demo.get("paused")), "可重新打开掌柜教习")
	panel.call("skip_tutorial")
	_expect(not panel.visible and not bool(demo.get("paused")), "跳过教学立即关闭并恢复经营")
	var tutorial_btn: Button = demo.get("tutorial_button") as Button
	_expect(tutorial_btn != null and is_instance_valid(tutorial_btn) and tutorial_btn.text.contains("掌柜教习"), "左侧栏保留重看教学入口")


func _test_residents(demo: Node) -> void:
	var camera: Camera3D = demo.camera
	var actors: Array = demo.residents
	var roles := {}
	var on_road := true
	var can_pick := true
	var variants := {}
	for actor in actors:
		variants[[actor.role,actor.alternate]] = true
		if actor.row < 12:
			var screen := camera.unproject_position(actor.position + Vector3.UP * 1.6)
			can_pick = can_pick and demo._pick_resident(screen) == actor
			roles[actor.role] = true
	_expect(roles.size() == 8 and can_pick, "初始视角可拾取八类人物")
	_expect(variants.size() == 16, "每类人物有两款造型")

	var sites := {}
	var jobs := ["residence", "silk_market", "farm", "loom"]
	for y in range(4,24):
		if y != 12:
			sites[Vector2i(10 if y % 2 else 13, y)] = {"type": jobs[y % 4]}
	var separated := true
	var working := false
	var travelled := {}
	for tick in 1800:
		for i in actors.size():
			var actor = actors[i]
			# Hold one resident still, then remove all roadside workplaces mid-trip.
			if tick == 900 and i == 0:
				sites.clear()
			if i != 2 or tick > 300:
				actor.advance(0.2, sites, demo.cell_size, actors)
			if tick > 1200 and actor.row == actor.last:
				travelled[actor.name] = true
			working = working or (actor.working and actor.role != "official")
			var cell: Vector2i = demo._world_to_cell(actor.position)
			if demo._cell_kind(cell) not in ["road", "bridge"] or absf(actor.position.x) > 5.16:
				on_road = false
			for j in i:
				if actor.position.distance_to(actors[j].position) < actor.CLEARANCE:
					separated = false
	_expect(on_road, "人物往返不离开官道或石桥")
	_expect(working and separated, "靠边工作、交叉换道和悬停期间保持安全间距")
	_expect(travelled.size() == actors.size(), "解除悬停和拆除建筑后全员可继续巡路")

	var farmer := preload("res://scripts/MingResident.gd").new("farmer", "测试", 29, "棉农", -4.9, 8, 1)
	farmer.position = demo._cell_to_world(Vector2i(11, 8))
	farmer.position.x = farmer.lane
	farmer.destination = farmer.position
	sites = {Vector2i(13, 9): {"type": "farm"}}
	for i in 150:
		farmer.advance(0.1, sites, demo.cell_size)
		if farmer.working:
			break
	_expect(farmer.working and farmer.position.x > 5, "棉农走到对侧农田旁工作")
	var before := farmer.position
	for i in 3:
		farmer.advance(0.1, {}, demo.cell_size)
	_expect(not farmer.working and farmer.position != before, "农田拆除后恢复行走")
	farmer.free()


func _test_resident_rename(demo: Node) -> void:
	var original_path := str(demo.get("resident_names_path"))
	var test_path := "user://ming_resident_names_selftest.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	demo.set("resident_names_path", test_path)

	var actors: Array = demo.residents
	var target = actors[0]
	var original_name := str(target.display_name)
	var original_age := int(target.age)
	var original_job := str(target.job)
	var original_node_name := str(target.name)

	# 通过点击人物打开改名框，以及通过点击悬停信息框打开改名框。
	var screen: Vector2 = demo.camera.unproject_position(target.position + Vector3.UP * 1.6)
	demo.call("_handle_world_click", screen, false)
	var editor: Control = demo.get("resident_editor")
	var name_input: LineEdit = demo.get("resident_name_input")
	var locked_meta: Label = demo.get("resident_locked_meta")
	_expect(demo.get("editing_resident") == target and editor.visible, "左键点击人物可打开改名框")
	_expect(_count_line_edits(editor) == 1, "改名框仅允许编辑姓名，不提供职业或年龄输入框")
	_expect(locked_meta.text.contains(str(original_age)) and locked_meta.text.contains(original_job), "改名框只读展示人物年龄与职业/官职")

	# 关闭后再测点击悬停信息框打开改名框。
	demo.call("_close_resident_editor")
	demo.set("hovered_resident", target)
	var card_click := InputEventMouseButton.new()
	card_click.button_index = MOUSE_BUTTON_LEFT
	card_click.pressed = true
	demo.call("_on_resident_card_gui_input", card_click)
	_expect(demo.get("editing_resident") == target and editor.visible, "左键点击角色信息框也可打开改名框")

	# 尝试修改年龄与职业应被锁定拒绝。
	target.age = 99
	target.job = "测试官职"
	_expect(int(target.age) == original_age and str(target.job) == original_job, "人物年龄与职业受只读保护不可修改")

	# 空白名字应被拒绝。
	name_input.text = "   \n\t  "
	var blank_ok := bool(demo.call("_confirm_resident_rename"))
	_expect(not blank_ok and str(target.display_name) == original_name and editor.visible, "空白姓名被拒绝并保持改名框打开")

	# 正常改名为自定义朋友名字，并校验职业年龄不变。
	name_input.text = "  林小满  "
	var rename_ok := bool(demo.call("_confirm_resident_rename"))
	_expect(rename_ok and not editor.visible, "合法自定义姓名可保存并关闭改名框")
	_expect(str(target.display_name) == "林小满" and str(target.profile).contains("林小满"), "改名后人物姓名与信息卡文本同步更新")
	_expect(int(target.age) == original_age and str(target.job) == original_job and str(target.profile).contains("%d 岁" % original_age) and str(target.profile).contains(original_job), "改名后职业与年龄严格保持不变")
	_expect(str(target.name) == original_node_name, "改名不污染内部节点名称")

	# 验证持久化保存与重新载入。
	target.reset_name()
	_expect(str(target.display_name) == original_name, "人物支持恢复初始原名")
	demo.call("_load_resident_names")
	_expect(str(target.display_name) == "林小满" and int(target.age) == original_age and str(target.job) == original_job, "自定义姓名可从本地持久化恢复且职业年龄不变")

	# 改名框打开时点击空地只关闭弹窗，不误建建筑或扣银。
	var silver_before := float(demo.get("silver"))
	var occupied_before := (demo.get("occupied") as Dictionary).size()
	demo.call("_open_resident_editor", target)
	var empty_world: Vector3 = demo.call("_cell_to_world", Vector2i(8, 8))
	var empty_screen: Vector2 = demo.camera.unproject_position(empty_world)
	demo.call("_handle_world_click", empty_screen, false)
	_expect(demo.get("editing_resident") == null and not editor.visible, "改名框打开时点击空地会关闭改名框")
	_expect(is_equal_approx(float(demo.get("silver")), silver_before) and (demo.get("occupied") as Dictionary).size() == occupied_before, "关闭改名框的空地点击不误建建筑或扣银")

	# 清理测试状态与临时存档。
	demo.call("_open_resident_editor", target)
	demo.call("_reset_editing_resident_name")
	demo.call("_close_resident_editor")
	_expect(str(target.display_name) == original_name, "通过恢复原名按钮可还原默认姓名")
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	demo.set("resident_names_path", original_path)


func _count_line_edits(node: Node) -> int:
	var count := 1 if node is LineEdit or node is TextEdit else 0
	for child in node.get_children():
		count += _count_line_edits(child)
	return count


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
	_expect(demo.get("active_civilian_order").get("id") == "ord_civil_nvzi_01" and demo.call("_accept_civilian_order"), "书生道袍完工后可承接女眷常服")
	warehouse["robe_fabric"] = 1
	design["shape_id"] = "womens_daily_attire"
	design["color_id"] = "ouhe"
	demo.call("_process_civilian_design", design)
	demo.call("_process_garment_queue", 8.1)
	_expect(int(demo.get("civilian_order_index")) == before_index + 2, "立领长袄与马面裙独立完成结算")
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


func _test_official_blind_reference_ui(demo: Node) -> void:
	var panel: Control = demo.get("design_panel")
	_expect(panel != null, "衣冠设计台实例存在")
	if panel == null:
		return
	var prior_phase := int(demo.get("current_phase"))
	var prior_practice := bool(demo.get("practice_complete"))
	var prior_accepted := bool(demo.get("official_accepted"))
	var prior_complete := bool(demo.get("official_complete"))
	var prior_route := str(demo.get("design_route"))
	var warehouse: Dictionary = demo.get("warehouse")
	var prior_robe := int(warehouse.get("robe_fabric", 0))

	# 顶部敕令栏不剧透具体形制、颜色与补子答案
	demo.call("_update_hud")
	var banner_text := str(demo.get("task_text").text)
	_expect(not banner_text.contains("文禽补") and not banner_text.contains("官青") and not banner_text.contains("圆领补服"), "顶部敕令栏不剧透官方布料与形制答案")

	# 打开官方敕令设计台：应显示左上角官样图，且交付前不提示是否合礼
	demo.set("current_phase", 3)
	demo.set("practice_complete", true)
	demo.set("official_complete", false)
	demo.set("official_accepted", true)
	warehouse["robe_fabric"] = maxi(1, prior_robe)
	demo.call("_open_office_panel")

	var ref_panel: Control = panel.get("official_ref_panel")
	var status_label: Label = panel.get("status_label")
	var rule_label: Label = panel.get("rule_label")
	var confirm_btn: Button = panel.get("confirm_button")
	_expect(ref_panel != null and ref_panel.visible, "官方敕令工作台左上角显示要求的官样图")
	_expect(not status_label.text.contains("不符") and not status_label.text.contains("合礼，可确认") and not status_label.text.contains("官青") and not status_label.text.contains("文禽"), "官方敕令交付前状态栏不提示是否符合标准")
	_expect(not rule_label.text.contains("品级袍色") and not rule_label.text.contains("文禽/武兽"), "官方敕令交付前规则栏不泄密核验细则")
	_expect(not confirm_btn.disabled and confirm_btn.text == "呈交核验", "官方敕令未匹配时也允许呈交核验（交付前不知是否达标）")

	# 打开民间订单：不启用盲验官样图，保留原有按钮文案
	panel.call("close_panel")
	demo.set("design_route", "civilian")
	demo.call("_open_design_panel", {"shape_id": "womens_daily_attire", "color_id": "ouhe", "identity": "民间礼俗", "order_type": "民间礼俗订单"}, demo.get("active_civilian_order"))
	_expect(not ref_panel.visible and confirm_btn.text == "确认画样", "民间订单不受官方盲验改动影响")
	panel.call("close_panel")

	# 呈交错误染色官样 -> 触发朱批验单盖章回执（核验驳回）
	var receipt_panel: Control = demo.get("official_receipt_panel")
	var prior_perf := float(demo.get("court_performance"))
	demo.call("_process_official_design", {
		"garment_form_id": "civil_official_round_collar_robe",
		"color_id": "vermilion",
		"badge_side": "civil",
		"material_id": "robe_fabric",
		"quality": 75.0,
	})
	var receipt: Dictionary = demo.get("last_official_receipt")
	_expect(receipt_panel != null and receipt_panel.visible and str(receipt.get("stamp_text", "")) == "核验驳回", "盲样驳回弹出朱批验单盖章回执")
	_expect(str(receipt.get("summary", "")).contains("染色有差") and str(receipt.get("summary", "")).contains("面料吻合"), "朱批验单逐项汇总显示面料吻合与染色有差")
	receipt_panel.call("close_receipt")
	demo.set("court_performance", prior_perf)

	warehouse["robe_fabric"] = prior_robe
	demo.set("design_route", prior_route)
	demo.set("official_complete", prior_complete)
	demo.set("official_accepted", prior_accepted)
	demo.set("practice_complete", prior_practice)
	demo.set("current_phase", prior_phase)
	demo.call("_update_hud")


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


func _test_resident_routines_and_masters(demo: Node) -> void:
	var actors: Array = demo.residents
	var kinds := {}
	var has_activity := true
	for actor in actors:
		kinds[actor.routine_kind()] = true
		has_activity = has_activity and not str(actor.activity_text).is_empty()
	_expect(kinds.has_all(["farmer", "weaver", "embroiderer", "merchant", "official", "scholar", "porter", "dyer"]), "居民涵盖农夫、织工、绣娘、商贾、官员、书生、脚夫与染坊师傅生活轨迹")
	_expect(has_activity, "全员居民具备实时日常行为动态")

	var ms = demo.get("master_system")
	_expect(ms != null and ms.masters.size() == 4, "织造局引入四位有名字的核心名匠")
	ms.reset()
	demo.call("_sync_resident_master_visuals")
	_expect(is_equal_approx(ms.embroidery_quality_bonus(), 0.0) and is_equal_approx(ms.civilian_revenue_multiplier(), 1.0), "核心名匠初始未培养授职时不扰动基础开局数值")

	# 培养、师徒、匠首任命与经营加成
	demo.set("silver", 300.0)
	var before_silver := float(demo.get("silver"))
	demo.call("_on_master_apprentice_selected", "master_weaving", "farmer_0")
	demo.call("_on_master_train_requested", "master_weaving")
	demo.call("_on_master_train_requested", "master_weaving")
	demo.call("_on_master_chief_toggled", "master_weaving", "weaving_chief")
	demo.call("_on_master_chief_toggled", "master_embroidery", "embroidery_chief")
	demo.call("_on_master_chief_toggled", "master_dyeing", "dyeing_chief")
	demo.call("_on_master_chief_toggled", "master_commerce", "commerce_chief")
	var weaving_master: Dictionary = ms.get_master("master_weaving")
	_expect(int(weaving_master["skill_level"]) == 3 and float(demo.get("silver")) < before_silver, "培养名匠可扣除库银提升技艺阶位")
	_expect(String(weaving_master["apprentice_resident_id"]) == "farmer_0" and int(weaving_master["apprentice_progress"]) >= 80, "培养师父可同步提升亲传弟子传艺进度")
	_expect(ms.active_chief_count() == 4, "可为四位核心名匠授予四大匠首职位")
	_expect(ms.embroidery_quality_bonus() > 0.0 and ms.silk_save_chance() > 0.0 and ms.special_dye_bonus_chance() > 0.0 and ms.civilian_revenue_multiplier() > 1.0, "名匠培养与匠首任命后四项经营专长加成全面生效")

	# 居民工作完成推进师徒历练
	var before_exp := int(ms.get_master("master_embroidery").get("field_exp", 0))
	demo.call("_on_resident_task_completed", actors[8], "embroidery_tailor", "在绣坊制作官补与刺绣")
	_expect(int(ms.get_master("master_embroidery").get("field_exp", 0)) == before_exp + 1, "居民完成城内作坊差事会推进名匠历练")

	# 名匠堂面板打开与刷新
	demo.call("_open_master_panel")
	var panel: Control = demo.get("master_panel")
	_expect(panel != null and panel.visible, "名匠堂面板可正常打开并展示名匠、师徒与匠首信息")
	panel.call("close_panel")

	# 时代更替：老匠退休，亲传弟子继承技艺与匠首职位
	var legacy: Array = ms.handle_era_transition(1, "弘治 · 务本崇俭", actors)
	demo.call("_sync_resident_master_visuals")
	var inherited: Dictionary = ms.get_master("master_weaving")
	_expect(not legacy.is_empty() and ms.retired_masters.size() >= 1, "时代更替触发老匠荣休事件并载入传承志")
	_expect(String(inherited["resident_id"]) == "farmer_0" and int(inherited["skill_level"]) == 3 and String(inherited["chief_post"]) == "weaving_chief", "老织工荣休后亲传弟子完整继承高阶技艺并接任织造匠首")
	var apprentice_actor = actors[1] # farmer_0 陆阿福
	_expect(apprentice_actor.master_ring.visible and str(apprentice_actor.master_badge_text).contains("织造匠首"), "弟子继任后在城中自动点亮名匠光环与匠首徽记")


func _test_garment_compendium(demo: Node, storage_path: String) -> void:
	var comp = demo.get("compendium_system")
	_expect(comp != null and comp.entries.size() >= 3, "练习单、民间礼单与官府敕令制成新服饰后均自动收录《大明衣冠图鉴》")

	# 核查收录信息完整度（材质、织法、染色、纹样、年代、工匠、文化介绍、最高价、自定义名）
	var civilian_entry: Dictionary = {}
	for item in comp.entries:
		if String(item.get("form_id", "")) == "womens_daily_attire":
			civilian_entry = item
			break
	_expect(not civilian_entry.is_empty(), "图鉴已收录女子立领长袄·马面裙")
	var fields_ok := not String(civilian_entry.get("material_name", "")).is_empty() \
		and not String(civilian_entry.get("weave_name", "")).is_empty() \
		and not String(civilian_entry.get("color_name", "")).is_empty() \
		and not String(civilian_entry.get("motif_name", "")).is_empty() \
		and not String(civilian_entry.get("era_label", "")).is_empty() \
		and not String(civilian_entry.get("craftsman", "")).is_empty() \
		and not String(civilian_entry.get("culture_intro", "")).is_empty() \
		and is_equal_approx(float(civilian_entry.get("highest_price", 0.0)), 12.91)
	_expect(fields_ok, "图鉴藏品完整记录材质、织法、染色、纹样、年代、工匠、文化介绍与历史最高成交价")

	# 玩家自定义藏品名称并验证同款更高价刷新时保留自定义名称
	var entry_key := String(civilian_entry.get("key", ""))
	demo.call("_on_compendium_entry_renamed", entry_key, "春水莲华长袄")
	var higher_rec: Dictionary = comp.record_garment({
		"material_id": "robe_fabric",
		"shape_id": "womens_daily_attire",
		"color_id": "ouhe",
		"motif_id": "small_lotus",
		"quality": 92,
	}, {
		"material_id": "robe_fabric",
		"price": 24.50,
		"era_label": "万历 · 礼奢宁俭",
		"year": 1573,
		"craftsman": "绣坊匠首 沈素娘",
		"route": "civilian",
	})
	var updated: Dictionary = higher_rec.get("entry", {})
	_expect(not bool(higher_rec.get("is_new", true)) and bool(higher_rec.get("new_high_price", false)), "同款服饰再次高价成交时自动刷新历史最高成交价")
	_expect(is_equal_approx(float(updated.get("highest_price", 0.0)), 24.50) and String(updated.get("custom_name", "")) == "春水莲华长袄" and int(updated.get("crafted_count", 0)) == 2, "刷新最高成交价时保留玩家自定义名称并累计件数")

	# 跨局重新载入持久化校验
	var reloaded = preload("res://scripts/GarmentCompendiumSystem.gd").new(storage_path)
	var persisted_ok := false
	for item in reloaded.entries:
		if String(item.get("key", "")) == entry_key:
			persisted_ok = String(item.get("custom_name", "")) == "春水莲华长袄" and is_equal_approx(float(item.get("highest_price", 0.0)), 24.50)
			break
	_expect(reloaded.entries.size() == comp.entries.size() and persisted_ok, "《大明衣冠图鉴》支持跨局持久化保存与重新载入")

	# 打开并关闭图鉴界面
	demo.call("_open_compendium_panel", entry_key)
	var panel: Control = demo.get("compendium_panel")
	_expect(panel != null and panel.visible, "《大明衣冠图鉴》面板可正常打开展示正面图、细节与文化考据")
	panel.call("close_panel")

	# 官造盲样联动：查验图鉴中官方成衣的官样对照卡与“对照官样再挑战”闭环
	var official_key := ""
	for item in comp.entries:
		if bool(item.get("is_official_order", false)):
			official_key = String(item.get("key", ""))
			break
	_expect(not official_key.is_empty(), "官府敕令成衣在图鉴中标记官造盲样属性")
	demo.call("_open_compendium_panel", official_key)
	var off_card: Control = panel.get("_official_card")
	_expect(off_card != null and off_card.visible, "图鉴官方成衣显示官样布料对照与验单留档卡片")
	demo.call("_on_compendium_challenge_official", official_key)
	var design_panel: Control = demo.get("design_panel")
	_expect(not panel.visible and design_panel != null and design_panel.visible, "从图鉴点击对照官样再挑战可直达官造盲样工作台")
	design_panel.call("close_panel")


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

	demo.get("tutorial_panel").call("skip_tutorial")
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
