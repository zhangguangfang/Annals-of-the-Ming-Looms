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
	root.add_child(demo)
	await process_frame

	# 1. 验证初始状态与 3D 建筑套件加载
	var kit_nodes: Dictionary = demo.get("kit_nodes")
	_assert_true(kit_nodes.has("Kit_Yamen") and kit_nodes.has("Kit_Granary") and kit_nodes.has("Kit_Farm"), "3D 建筑套件加载成功 (%d 个套件)" % kit_nodes.size())
	_assert_true(float(demo.get("silver")) == 80.0 and float(demo.get("grain")) == 30.0 and int(demo.get("artisans")) == 3 and int(demo.get("artisan_capacity")) == 3, "GDD v2.1 初始四维数值正确 (80两/30粮/3匠/3席)")

	# 2. 验证水车临河限制与活水范围
	var bad_water: Dictionary = demo.call("_can_place", Vector2i(0, 0), "waterwheel")
	_assert_true(not bool(bad_water["ok"]), "非河岸地块正确禁止建造白浮活水车")
	_assert_true(bool(demo.call("_build_at", Vector2i(2, 3), "waterwheel")), "河岸 (2,3) 成功建成白浮活水车")

	# 3. 验证稻麦良田 + 水力磨坊 + 四合院建造与活水加成
	_assert_true(bool(demo.call("_build_at", Vector2i(2, 2), "grain_field")), "建成稻麦良田 (2,2)")
	_assert_true(bool(demo.call("_build_at", Vector2i(3, 3), "mill")), "建成水力磨坊 (3,3)")
	_assert_true(bool(demo.call("_has_water_bonus", Vector2i(2, 2))) and bool(demo.call("_has_water_bonus", Vector2i(3, 3))), "良田与磨坊均正确享受白浮活水加成")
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

	# 7. 验证设计台打开 + 三幕跳转 + 万历双人花楼升级 + 永乐裁缝铺/鱼灯市集实模
	modal_host.visible = false
	demo.set("paused", false)
	demo.set("silver", 200.0)
	demo.set("grain", 50.0)
	demo.call("_open_court_desk")
	var desk: Control = demo.get("desk_modal")
	_assert_true(desk.visible, "服装设计台正常打开")
	# 检验 6 套明代工笔样衣分层贴图与着色器加载完整
	var all_loaded := true
	for fi in range(6):
		desk.call("_select_form", fi)
		var g_rect: TextureRect = desk.get("_garment_rect")
		if g_rect == null or g_rect.texture == null:
			all_loaded = false
	_assert_true(all_loaded, "6 套明代工笔重彩样衣分层贴图与流光着色器全部加载成功")
	desk.visible = false

	demo.call("_enter_era", 2, false)
	_assert_true(int(demo.get("era_index")) == 2 and int(demo.get("current_phase")) == 4, "成功跳转万历第三幕并解锁第 4 阶工艺")
	_assert_true(bool(demo.call("_build_at", Vector2i(6, 5), "loom")), "建成 1 级织机坊 (6,5)")
	_assert_true(bool(demo.call("_upgrade_to_jacquard", Vector2i(6, 5))), "成功升级为 2 级花楼提花坊")
	_assert_true(bool(demo.call("_build_at", Vector2i(7, 5), "embroidery_tailor")), "建成裁绣成衣坊 (永乐裁缝铺 3D 实模)")
	_assert_true(bool(demo.call("_build_at", Vector2i(7, 6), "silk_market")), "建成绸缎市集 (鱼灯楼阁 3D 实模)")

	demo.free()
	await process_frame
	if failed:
		quit(1)
	else:
		print("=== ALL 9x9 GDD v2.1 DEMO CHECKS PASSED ===")
		quit(0)
