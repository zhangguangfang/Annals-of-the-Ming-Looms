extends SceneTree

var failed := false

func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("[FAIL] ", msg)
		failed = true
	else:
		print("[PASS] ", msg)

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var packed := load("res://scenes/Grid9x9Demo.tscn") as PackedScene
	if packed == null:
		printerr("[FAIL] 无法加载 res://scenes/Grid9x9Demo.tscn")
		quit(1)
		return
	var demo: Node3D = packed.instantiate()
	if not demo.has_method("_build_at"):
		printerr("[FAIL] 主场景未能加载游戏脚本")
		demo.free()
		quit(1)
		return
	root.add_child(demo)
	await process_frame

	# 1. 验证初始建造栏和资源。
	var specs: Dictionary = demo.get("building_specs_by_id")
	_assert_true(not specs.has("waterwheel") and not specs.has("farm"), "建造栏已移除水车和桑棉染料田")
	_assert_true(float(demo.get("silver")) == 80.0 and float(demo.get("grain")) == 30.0 and int(demo.get("artisans")) == 3 and int(demo.get("artisan_capacity")) == 3, "GDD v2.1 初始四维数值正确 (80两/30粮/3匠/3席)")
	var landscape := demo.get_node("Terrain9x9/SongtingLandscape") as Node3D
	_assert_true(landscape.scene_file_path == "res://assets/songting/map.glb", "主场景加载旧 demo 的松汀地形")
	_assert_true(landscape.get_parent().get_child_count() == 2, "开局地形仅包含原地形和格线，无预置道路、桥或河道")
	for feature in ["Water", "Ripples"]:
		var mesh := landscape.find_child(feature, true, false) as MeshInstance3D
		_assert_true(is_instance_valid(mesh) and not mesh.visible, "开局隐藏原地形的 %s 水景层" % feature)
	var occupied_at_start: Dictionary = demo.get("occupied")
	_assert_true(occupied_at_start.size() == 4, "开局仅有 2×2 官营织造署占地")
	for cell in [Vector2i(1, 4), Vector2i(2, 4), Vector2i(4, 7)]:
		_assert_true(bool(demo.call("_can_place", cell, "grain_field")["ok"]), "原道路、桥和河道格 %s 可建造" % cell)
	var camera: Camera3D = demo.get("camera")
	_assert_true(camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "初始镜头为松汀透视视角")
	for overhead in [false, true]:
		demo.call("_set_top_down", overhead)
		var cell := Vector2i(6, 3)
		var screen := camera.unproject_position(demo.call("_cell_to_world", cell))
		_assert_true(demo.call("_raycast_cell", screen) == cell, "透视或正北俯视下的建造坐标正确")
	_assert_true(camera.projection == Camera3D.PROJECTION_ORTHOGONAL and is_zero_approx(camera.rotation.y), "俯视镜头朝正北")
	demo.call("_reset_camera")
	_assert_true(camera.projection == Camera3D.PROJECTION_PERSPECTIVE and is_equal_approx(camera.rotation.y, PI / 4.0), "复位恢复初始透视朝向")
	_check_networks(demo)
	_check_free_build(demo)

	# 2. 验证河道供水与良田、磨坊、四合院的正常建造。
	_assert_true(bool(demo.call("_build_at", Vector2i(2, 3), "plain_canal")), "可在开局铺设供水河道")
	_assert_true(bool(demo.call("_build_at", Vector2i(2, 2), "grain_field")), "建成稻麦良田 (2,2)")
	_assert_true(bool(demo.call("_build_at", Vector2i(3, 3), "mill")), "建成水力磨坊 (3,3)")
	_assert_true(bool(demo.call("_has_water_bonus", Vector2i(2, 2))) and bool(demo.call("_has_water_bonus", Vector2i(3, 3))), "相邻河道为良田和磨坊提供活水")
	_assert_true(bool(demo.call("_build_at", Vector2i(6, 3), "residence")), "建成匠户四合院 (6,3)，席位增至 5")
	_assert_true(int(demo.get("artisan_capacity")) == 5 and int(demo.get("artisans")) == 3, "四合院仅增加席位，未凭空变人")

	# 4. 验证产粮周期运转
	var before_grain: float = float(demo.get("grain"))
	demo.call("_process_production", 10.0)
	var after_grain: float = float(demo.get("grain"))
	_assert_true(after_grain > before_grain, "良田→磨坊生产闭环成功产出粮食 (%.1f -> %.1f)" % [before_grain, after_grain])

	# 5. 验证余粮充盈自然入籍增员
	demo.set("grain", 40.0)
	demo.call("_settle_season")
	_assert_true(int(demo.get("artisans")) > 3, "仓廪充盈且有四合院空席时，匠人自动入籍增员 (%d 人)" % int(demo.get("artisans")))

	# 6. 验证断粮导致匠人出逃 -> 连续断粮触发恶性事件弹窗
	var pre_famine_artisans: int = int(demo.get("artisans"))
	var pre_exam: float = float(demo.get("court_exam"))
	demo.set("grain", 0.0)
	demo.call("_settle_season")
	_assert_true(int(demo.get("artisans")) == pre_famine_artisans - 1 and int(demo.get("total_desertions")) == 1, "首次断粮触发 1 名匠人出逃")
	demo.set("grain", 0.0)
	demo.call("_settle_season")
	var modal_host: Control = demo.get("modal_host")
	_assert_true(int(demo.get("total_desertions")) == 2 and int(demo.get("strike_debuff_seasons")) == 1 and float(demo.get("court_exam")) == pre_exam - 15.0 and modal_host.visible, "连续断粮触发【匠户逃亡·罢工喧哗】恶性事件与考成惩罚")

	# 7. 验证设计台打开、三幕跳转、双人花楼升级与裁缝铺、鱼灯市集建造。
	modal_host.visible = false
	demo.set("paused", false)
	demo.set("silver", 200.0)
	demo.set("grain", 50.0)
	demo.call("_open_court_desk")
	var desk: Control = demo.get("desk_modal")
	_assert_true(desk.visible, "服装设计台正常打开")
	desk.visible = false

	demo.call("_enter_era", 2, false)
	_assert_true(int(demo.get("era_index")) == 2 and int(demo.get("current_phase")) == 4, "成功跳转万历第三幕并解锁第 4 阶工艺")
	_assert_true(bool(demo.call("_build_at", Vector2i(6, 5), "loom")), "建成 1 级织作坊 (6,5)")
	_assert_true(bool(demo.call("_upgrade_to_jacquard", Vector2i(6, 5))), "成功升级为 2 级花楼提花坊")
	_assert_true(bool(demo.call("_build_at", Vector2i(7, 5), "embroidery_tailor")), "建成裁绣成衣坊")
	_assert_true(bool(demo.call("_build_at", Vector2i(7, 6), "silk_market")), "建成绸缎市集 (鱼灯楼阁 3D 实模)")

	# 8. 验证旧模型与多格建筑的占地和拆除
	var buildings: Node3D = demo.get("buildings_root")
	_assert_true(buildings.get_node("B_grain_field_2_2").get_child(0).scene_file_path.ends_with("grain_field_1x1.glb"), "稻麦良田使用 Downloads 的新地块模型")
	_assert_true(buildings.get_node("WeavingOffice2x2").get_child(0).scene_file_path.ends_with("yamen_2x2.glb"), "官营织造署使用旧版 2×2 衙署")
	_assert_true(buildings.get_node("B_mill_3_3").get_child(0).scene_file_path.ends_with("mill_workshop_1x1.glb"), "水力磨坊使用旧版带动画模型")
	var starting_silver: float = demo.get("silver")
	for entry in [["academy", Vector2i(7, 0), 2], ["temple", Vector2i(0, 6), 3]]:
		var id: String = entry[0]
		var anchor: Vector2i = entry[1]
		var width: int = entry[2]
		var last := anchor + Vector2i.ONE * (width - 1)
		_assert_true(not bool(demo.call("_can_place", Vector2i(8, 8), id)["ok"]), "%s 拒绝越界占地" % id)
		_assert_true(bool(demo.call("_build_at", anchor, id)), "%s 建成" % id)
		var occupied: Dictionary = demo.get("occupied")
		var cells: Array[Vector2i] = demo.call("_footprint", anchor, width)
		_assert_true(cells.all(func(cell: Vector2i) -> bool: return occupied.get(cell, {}).get("origin") == anchor), "%s 占用完整 %d×%d 地基" % [id, width, width])
		_assert_true(not bool(demo.call("_can_place", last, "village_house")["ok"]), "多格建筑边角不能叠建")
		demo.call("_demolish_at", last)
		_assert_true(cells.all(func(cell: Vector2i) -> bool: return not occupied.has(cell)), "从边角拆除时释放全部占地")
	_assert_true(float(demo.get("silver")) == starting_silver, "景观建筑建造与拆除不改变库银")

	# 9. 验证新建筑模型、独立作物产出和染坊水口。
	demo.set("silver", 200.0)
	for entry in [
		["dye_workshop", Vector2i(0, 1), "dye_workshop_2x2.glb"],
		["silk_wash", Vector2i(6, 7), "silk_reeling_yard_1x1.glb"],
		["tailor_v2", Vector2i(5, 6), "tailor_shop_1x1_v2.glb"],
		["gold_silver", Vector2i(5, 7), "gold_silver_workshop_1x1.glb"],
		["painter", Vector2i(5, 8), "painter_workshop_1x1.glb"],
		["ramie_field", Vector2i(6, 8), "ramie_field_1x1.glb"],
		["mulberry_field", Vector2i(8, 7), "mulberry_field_1x1.glb"],
		["spinning_hall", Vector2i(8, 8), "spinning_hall_1x1.glb"],
		["loom", Vector2i(3, 8), "weaving_hall_1x1.glb"],
	]:
		var cell: Vector2i = entry[1]
		_assert_true(bool(demo.call("_build_at", cell, entry[0])), "新建筑可建造 %s" % entry[0])
		var node := buildings.get_node_or_null("B_%s_%d_%d" % [entry[0], cell.x, cell.y])
		_assert_true(is_instance_valid(node) and node.get_child(0).scene_file_path.ends_with(entry[2]), "实例加载模型 %s" % entry[2])
	_assert_true(buildings.get_node("B_embroidery_tailor_7_5").get_child(0).scene_file_path.ends_with("tailor_shop_1x1.glb"), "裁绣成衣坊使用新裁缝铺模型")
	_assert_true(buildings.get_node("B_jacquard_loom_6_5").get_child(0).scene_file_path.ends_with("jacquard_loom_1x1.glb"), "升级提花坊加载 Downloads 的新模型")
	demo.set("artisans", 20)
	demo.set("grain_status", "abundant")
	demo.set("strike_debuff_seasons", 0)
	demo.call("_recalc_building_staffing")
	var inventory: Dictionary = demo.get("inv")
	var prior_ramie := int(inventory["ramie"])
	var prior_silkworm := int(inventory["silkworm"])
	demo.call("_process_production", 6.0)
	_assert_true(int(inventory["ramie"]) > prior_ramie and int(inventory["silkworm"]) > prior_silkworm, "苎麻田和桑园分别产出苎麻、蚕茧")
	demo.call("_demolish_at", Vector2i(2, 3))
	_assert_true(not bool(demo.call("_can_place", Vector2i(1, 2), "road")["ok"]), "道路不能覆盖 2×2 染坊非锚点格")
	var outlet_cell := Vector2i(1, 3)
	var occupied: Dictionary = demo.get("occupied")
	_assert_true(bool(demo.call("_build_at", outlet_cell, "plain_canal")), "可在草木染坊出水口旁放置河道")
	_assert_true(occupied[outlet_cell]["network_layout"] == Vector2i(1, 0), "河道自动朝北接通草木染坊")
	_assert_true(bool(demo.call("_has_water_bonus", Vector2i(0, 1))), "2×2 染坊的地基边角接触河道即可获得加成")
	demo.call("_demolish_at", Vector2i(1, 2))
	_assert_true(occupied[outlet_cell]["network_layout"].x == 0, "拆除染坊后，河道闭合成独立水池")

	demo.free()
	await process_frame
	if failed:
		quit(1)
	else:
		print("=== ALL 9x9 GDD v2.1 DEMO CHECKS PASSED ===")
		quit(0)


func _check_networks(demo: Node3D) -> void:
	var center := Vector2i(1, 1)
	var occupied: Dictionary = demo.get("occupied")
	var categories: Dictionary = demo.get("cat_btns")
	categories["networks"].pressed.emit()
	demo.call("_on_cell_clicked", center)
	_assert_true(occupied[center]["id"] == "road" and occupied[center]["network_layout"].x == 0, "道路河流菜单可铺设独立道路")
	demo.call("_on_cell_clicked", center + Vector2i.UP)
	_assert_true(occupied[center]["network_scene"].resource_path.ends_with("road_end_1x1.glb"), "空旷尽头使用无影壁模型")
	demo.call("_build_at", center + Vector2i.RIGHT, "village_house")
	_assert_true(occupied[center]["network_scene"].resource_path.ends_with("road_end_screenwall_1x1.glb"), "尽头侧面建成房屋后切换有影壁模型")
	demo.call("_demolish_at", center + Vector2i.RIGHT)
	_assert_true(occupied[center]["network_scene"].resource_path.ends_with("road_end_1x1.glb"), "拆除相邻房屋后恢复无影壁模型")
	demo.call("_demolish_at", center + Vector2i.UP)
	for step in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		demo.call("_on_cell_clicked", center + step)
	_assert_true(occupied[center]["network_layout"].x == 15, "四个方向相邻时拼成十字路口")
	demo.call("_demolish_at", center + Vector2i.UP)
	_assert_true(occupied[center]["network_layout"] == Vector2i(14, 0), "拆掉北侧路段后更新为三岔口")
	demo.call("_demolish_at", center + Vector2i.LEFT)
	_assert_true(occupied[center]["network_layout"] == Vector2i(6, 0), "拆掉西侧路段后更新为东南转角")
	for cell in [center, center + Vector2i.RIGHT, center + Vector2i.DOWN]:
		demo.call("_demolish_at", cell)

	_assert_true(bool(demo.call("_build_at", center, "scenic_canal")), "可放置景观河道")
	_assert_true(bool(demo.call("_build_at", center + Vector2i.RIGHT, "plain_canal")), "可放置素河道")
	_assert_true(bool(demo.call("_build_at", center + Vector2i.UP, "road")), "河道旁可铺设道路")
	_assert_true(occupied[center]["network_layout"] == Vector2i(1, 1), "两种河道互相拼接，且不与道路相连")
	_assert_true(occupied[center + Vector2i.UP]["network_layout"].x == 0, "道路不向河道开口")
	demo.call("_demolish_at", center + Vector2i.RIGHT)
	_assert_true(occupied[center]["network_layout"].x == 0, "拆掉相邻河段后恢复独立水池")
	for cell in [center, center + Vector2i.UP]:
		demo.call("_demolish_at", cell)
	_check_bridges(demo, center)
	_assert_true(occupied.size() == 4 and is_equal_approx(float(demo.get("silver")), 80.0), "铺设和拆除路河无需库银，地块全部释放")
	categories["livelihood"].pressed.emit()


func _check_bridges(demo: Node3D, center: Vector2i) -> void:
	var occupied: Dictionary = demo.get("occupied")
	var north := center + Vector2i.UP
	var south := center + Vector2i.DOWN
	var east := center + Vector2i.RIGHT
	var west := center + Vector2i.LEFT
	var cards: HBoxContainer = demo.get("dock_cards_row")
	for card: Button in cards.get_children():
		if not card.is_queued_for_deletion() and card.text.begins_with("桥梁\n"):
			card.pressed.emit()
			break
	_assert_true(demo.get("selected_build_id") == "bridge", "道路河流菜单可选择桥梁")
	_assert_true(not bool(demo.call("_build_at", center, "bridge")), "空地不能架桥")
	demo.call("_build_at", center, "plain_canal")
	_assert_true(not bool(demo.call("_build_at", center, "bridge")), "独立水池不能架桥")
	demo.call("_build_at", north, "scenic_canal")
	_assert_true(not bool(demo.call("_build_at", center, "bridge")), "河道端头不能架桥")
	demo.call("_build_at", east, "plain_canal")
	_assert_true(not bool(demo.call("_build_at", center, "bridge")), "河道转角不能架桥")
	demo.call("_demolish_at", east)
	demo.call("_build_at", south, "plain_canal")
	demo.call("_build_at", east, "road")
	demo.call("_on_cell_clicked", center)
	_assert_true(occupied[center]["network_scene"].resource_path.ends_with("canal_plain_bridge_1x1.glb"), "南北直河道使用素河道桥梁")
	_assert_true(occupied[center]["network_layout"] == Vector2i(5, 0) and occupied[north]["network_layout"] == Vector2i(1, 2), "架桥后素河道与景观河道仍互通")
	demo.call("_build_at", west, "road")
	_assert_true(occupied[east]["network_layout"] == Vector2i(1, 3) and occupied[west]["network_layout"] == Vector2i(1, 1), "架桥前后的道路均可接上东西桥头")
	_assert_true(not bool(demo.call("_build_at", center, "bridge")), "同一河段只能架一座桥")
	demo.call("_demolish_at", center)
	_assert_true(occupied[center]["network_scene"].resource_path.ends_with("canal_plain_straight_1x1.glb"), "拆桥后保留原河道")
	_assert_true(occupied[east]["network_layout"].x == 0 and occupied[west]["network_layout"].x == 0, "拆桥后两岸道路收回开口")
	demo.call("_build_at", center, "bridge")
	demo.call("_demolish_at", north)
	_assert_true(not occupied[center].get("bridge", false) and occupied[east]["network_layout"].x == 0, "直河道失去一端时拆桥并刷新道路")
	for cell in [center, south, east, west]:
		demo.call("_demolish_at", cell)

	demo.call("_build_at", center, "scenic_canal")
	demo.call("_build_at", east, "plain_canal")
	demo.call("_build_at", west, "scenic_canal")
	demo.call("_build_at", north, "road")
	demo.call("_on_cell_clicked", center)
	var tile: Node3D = occupied[center]["node"]
	var model := tile.get_child(0) as Node3D
	_assert_true(occupied[center]["network_scene"].resource_path.ends_with("canal_bridge_1x1.glb") and is_equal_approx(model.rotation.y, -PI * 0.5), "东西直河道使用旋转后的景观桥梁")
	_assert_true(occupied[north]["network_layout"] == Vector2i(1, 2), "东西河道上的桥可接南北道路")
	demo.call("_build_at", south, "plain_canal")
	_assert_true(not occupied[center].get("bridge", false) and occupied[north]["network_layout"].x == 0, "河道变为三岔口时拆桥并刷新道路")
	_assert_true(not bool(demo.call("_build_at", center, "bridge")), "三岔河道不能架桥")
	demo.call("_demolish_at", north)
	demo.call("_build_at", north, "plain_canal")
	_assert_true(not bool(demo.call("_build_at", center, "bridge")), "十字河道不能架桥")
	for cell in [center, north, south, east, west]:
		demo.call("_demolish_at", cell)


func _check_free_build(demo: Node3D) -> void:
	var btn: Button = demo.get("free_build_btn")
	var categories: Dictionary = demo.get("cat_btns")
	var status_panel: HBoxContainer = demo.get("dock_cards_row")
	var home := Vector2i(6, 5)
	var other := Vector2i(7, 5)
	categories["weaving"].pressed.emit()
	var cards := status_panel.get_children()
	_assert_true(cards.any(func(card: Button) -> bool: return card.disabled), "普通模式有未解锁作坊")
	demo.set("silver", -5.0)
	_assert_true(not bool(demo.call("_build_at", home, "loom")), "普通模式下库银赤字会阻止建造")
	btn.button_pressed = true
	var active_cards := status_panel.get_children().filter(func(card: Node) -> bool: return not card.is_queued_for_deletion())
	_assert_true(not active_cards.is_empty() and active_cards.all(func(card: Button) -> bool: return not card.disabled), "自由建造按钮开启后，未解锁作坊均可选择")
	var specs: Dictionary = demo.get("building_specs_by_id")
	for b_id in specs:
		if b_id == "bridge":
			_assert_true(not bool(demo.call("_can_place", Vector2i(6, 6), b_id)["ok"]), "自由建造仍须在直河道架桥")
		else:
			_assert_true(bool(demo.call("_can_place", Vector2i(6, 6), b_id)["ok"]), "自由建造可放置 %s" % b_id)
	_assert_true(bool(demo.call("_build_at", home, "jacquard_loom")), "提花坊可在第一幕直接放置于空地")
	_assert_true(bool(demo.call("_build_at", other, "loom")), "赤字时也可免费建造织作坊")
	_assert_true(bool(demo.call("_upgrade_to_jacquard", other)), "自由建造可免费升级已有织作坊")
	_assert_true(not bool(demo.call("_can_place", home, "residence")["ok"]) and not bool(demo.call("_can_place", Vector2i(8, 8), "temple")["ok"]), "自由建造遵守占地和地图边界")
	btn.button_pressed = false
	_assert_true(not bool(demo.call("_can_place", Vector2i(5, 5), "silk_wash")["ok"]), "关闭自由建造恢复阶段门槛")
	demo.call("_demolish_at", home)
	demo.call("_demolish_at", other)
	_assert_true(is_equal_approx(float(demo.get("silver")), -5.0), "自由建造与拆除不会扣银或凭空返还银两")
	demo.set("silver", 80.0)
	categories["livelihood"].pressed.emit()
