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
	var templates: Dictionary = desk.get("_tpl_meta_by_id")
	var seen := {}
	for fi in range(desk.get("_form_btns").size()):
		desk.call("_select_form", fi)
		var sel: Dictionary = desk.call("_current_selection")
		var cid: String = sel["costume_id"]
		var mat: ShaderMaterial = desk.get("_garment_mat")
		var ok: bool = templates.has(cid) and templates[cid]["form_id"] == sel["form"] and not seen.has(cid)
		for layer in ["base_gray","mask_rgb","ink_lineart","sheen_ao"]:
			var tex: Texture2D = mat.get_shader_parameter(layer + "_tex")
			ok = ok and tex != null and tex == desk.call("_get_tex","templates/%s/%s.png" % [cid,layer])
		_assert_true(ok, "%s 形制与四层纹理一致" % cid)
		seen[cid] = true
	_assert_true(seen.size() == templates.size(), "全部衣样已接入")
	for tab in range(desk.get("_tabs").size()):
		desk.get("_tabs")[tab].pressed.emit()
		var pages: Array = desk.get("_pages")
		_assert_true(pages[tab].visible and pages.filter(func(page): return page.visible).size() == 1, "工序 %d 单页显示" % tab)
	var source := preload("res://scripts/grid9x9_demo/Grid9x9Demo.gd")
	for order in source.CIVILIAN_TEMPLATES:
		desk.call("open_for_order",order,{},75.0,int(order["era_min"]))
		var ev: Dictionary = desk.call("_evaluate")
		_assert_true(ev["sel"]["form"] == order["pref_form"] and desk.get("_submit_btn").disabled, "%s 正确载入且缺料不可交付" % order["title"])
		desk.get("_resolve").pressed.emit()
		_assert_true(desk.get("_page") == 0, "缺料引导打开第 0 页「布料」页")

	# 7B. 验证五维布料规则硬性约束（麻→仅绢+无提花；锦→提花≠无）与深紫替换
	var FabricSpec := preload("res://scripts/grid9x9_demo/FabricSpec.gd")
	_assert_true(not bool(FabricSpec.validate({"material":"ramie","weave":"luo","jacquard":"none","dye":"plain","embroidery":"none"})["ok"]), "规则拦截：麻+罗不合法")
	_assert_true(not bool(FabricSpec.validate({"material":"ramie","weave":"juan","jacquard":"cloud","dye":"plain","embroidery":"none"})["ok"]), "规则拦截：麻+提花不合法")
	_assert_true(not bool(FabricSpec.validate({"material":"silk","weave":"jin","jacquard":"none","dye":"crimson","embroidery":"none"})["ok"]), "规则拦截：锦+无提花不合法")
	_assert_true(bool(FabricSpec.validate({"material":"silk","weave":"jin","jacquard":"sea_cliff","dye":"deep_purple","embroidery":"embroidered_cloud"})["ok"]), "规则放行：丝+锦+海水江崖纹+深紫+彩云绣合法")
	var has_deep_purple := FabricSpec.find_index(FabricSpec.DYES, "deep_purple", -1) >= 0
	var has_ouhe := FabricSpec.find_index(FabricSpec.DYES, "ouhe", -1) >= 0
	_assert_true(has_deep_purple and not has_ouhe, "7色体系已用紫草深紫替换藕荷淡紫")

	# 7C. 验证设计台布料前置、UI联动禁用与两段式布料→成衣渲染管线
	desk.call("open_for_order", source.ERAS[0]["court_order"], {"robe_fabric":1,"gold_brocade":1,"plain_cloth":1,"colored_cloth":1,"badge":1,"gold_badge":1,"gold_thread":1}, 85.0, 0)
	_assert_true(int(desk.get("_page")) == 0, "打开设计台默认先进入第 0 页「布料定样」")
	var gmat: ShaderMaterial = desk.get("_garment_mat")
	_assert_true(float(gmat.get_shader_parameter("use_fabric_tex")) > 0.5 and gmat.get_shader_parameter("fabric_tex") != null, "两段式渲染管线生效：成衣Shader直接采样布料Viewport纹理")
	desk.call("_choose", "material", 1) # 选麻
	var sel_ramie: Dictionary = desk.call("_current_selection")
	_assert_true(sel_ramie["material"] == "ramie" and sel_ramie["weave"] == "juan" and sel_ramie["jacquard"] == "none", "UI切至「麻」自动锁定「绢」与「无提花」")
	_assert_true(desk.get("_weave_btns")[1].disabled and desk.get("_weave_btns")[2].disabled and desk.get("_jacq_btns")[1].disabled, "选「麻」时UI正确禁用罗/锦与所有提花按钮")
	desk.call("_choose", "material", 2) # 选丝
	desk.call("_choose", "weave", 2)    # 选锦
	var sel_jin: Dictionary = desk.call("_current_selection")
	_assert_true(sel_jin["weave"] == "jin" and sel_jin["jacquard"] != "none" and desk.get("_jacq_btns")[0].disabled, "选「锦」时自动配提花且UI禁用「无提花」按钮")

	# 7D. 验证官府双类型敕令（三幕布料敕令 + 三幕成衣敕令）
	for era in range(source.ERAS.size()):
		var cfab: Dictionary = source.ERAS[era]["court_fabric_order"]
		desk.call("open_for_order", cfab, {"plain_cloth":1,"colored_cloth":1,"robe_fabric":1,"gold_brocade":1,"gold_thread":1}, 85.0, era)
		var ev_fab: Dictionary = desk.call("_evaluate")
		_assert_true(bool(ev_fab["is_fabric_order"]) and desk.get("_bolt_rect").visible and not desk.get("_garment_rect").visible, "%s 进入布料匹卷模式" % cfab["title"])
		_assert_true(ev_fab["ritual_errors"].is_empty() and not desk.get("_submit_btn").disabled, "%s 合规布料可落印交旨" % cfab["title"])
		# 故意改错染色检查驳回
		desk.call("_choose", "main", 0 if cfab["req_fabric_spec"]["dye"] != "plain" else 1)
		_assert_true(not desk.call("_evaluate")["ritual_errors"].is_empty(), "%s 改错染色后被礼部识别拦截" % cfab["title"])

		var court: Dictionary = source.ERAS[era]["court_order"]
		desk.call("open_for_order",court,{"robe_fabric":1,"gold_brocade":1,"badge":1,"gold_badge":1,"gold_thread":1},85.0,era)
		_assert_true(desk.call("_evaluate")["ritual_errors"].is_empty() and not desk.get("_submit_btn").disabled, "%s 库料充足时可交付" % court["title"])
		if era == 0:
			desk.call("_choose","badge",2)
			_assert_true(not desk.call("_evaluate")["ritual_errors"].is_empty(), "三品文官误选白鹇被识别")
	# 独立验收动画交互，避免影响外层经营库存
	var fitting = preload("res://scripts/grid9x9_demo/GarmentDeskModal.gd").new()
	root.add_child(fitting)
	var receipts := []
	fitting.submitted.connect(func(result): receipts.append(result))
	var fitting_order: Dictionary = source.CIVILIAN_TEMPLATES[0]
	var inventory := {fitting_order["pref_fabric"]:1}
	fitting.open_for_order(fitting_order,inventory,70,0)
	for color in [1,4,2]:
		fitting._main_dye_btns[color].pressed.emit()
	_assert_true(fitting._current_selection()["dye"] == "blue", "快速染色采用最后一次选择")
	_assert_true(not fitting._submit_btn.disabled, "落印前已备齐客帖所需布料")
	fitting._submit_btn.pressed.emit()
	fitting._submit_btn.pressed.emit()
	_assert_true(receipts.size() == 1 and fitting._receipt.visible, "落印动画期间重复点击只交付一次")
	fitting._finish_receipt()
	fitting.open_for_order(fitting_order,inventory,70,0)
	_assert_true(fitting.visible and not fitting._receipt.visible and not fitting._motion.has("receipt"), "跳过落印后可立即重新开单")
	fitting.free()
	desk.visible = false

	demo.call("_enter_era", 2, false)
	_assert_true(int(demo.get("era_index")) == 2 and int(demo.get("current_phase")) == 4, "成功跳转万历第三幕并解锁第 4 阶工艺")
	_assert_true(bool(demo.call("_build_at", Vector2i(6, 5), "loom")), "建成 1 级织机坊 (6,5)")
	_assert_true(bool(demo.call("_upgrade_to_jacquard", Vector2i(6, 5))), "成功升级为 2 级花楼提花坊")
	_assert_true(bool(demo.call("_build_at", Vector2i(7, 5), "embroidery_tailor")), "建成裁绣成衣坊 (永乐裁缝铺 3D 实模)")
	_assert_true(bool(demo.call("_build_at", Vector2i(7, 6), "silk_market")), "建成绸缎市集 (鱼灯楼阁 3D 实模)")

	# 8. 验证可视化细分库房（原料 / 五维布匹 / 补子冠饰 / 已制成衣柜）
	demo.call("_add_fabric_stock", {"material": "ramie", "weave": "juan", "jacquard": "none", "dye": "brown", "embroidery": "none"}, 2, 72, "plain_cloth")
	demo.call("_add_fabric_stock", {"material": "silk", "weave": "jin", "jacquard": "sea_cliff", "dye": "deep_purple", "embroidery": "embroidered_cloud"}, 1, 90, "gold_brocade")
	var fstock: Array = demo.get("fabric_stock")
	_assert_true(fstock.size() >= 3, "五维布匹库按材质/织法/提花/染色/绣花细分建档 (%d 种)" % fstock.size())
	demo.set("warehouse_subtab", "fabrics")
	demo.call("_refresh_all_ui")
	_assert_true(demo.get("inv_visual_box").get_child_count() >= 3, "右侧仓市「布匹」分签渲染出可视化布样卡片")
	demo.call("_open_warehouse_modal", "all")
	var wh: Control = demo.get("warehouse_modal")
	_assert_true(wh != null and wh.visible, "官局库房总账阁可视化弹窗正常打开")
	wh.visible = false

	# 9. 验证混合阶层批次博弈、丝绸对农民折价、风尚影响、礼制拦截、民单逾期罚款与考成正负 Buff
	var MarketEngine := preload("res://scripts/grid9x9_demo/CivilianMarketEngine.gd")
	var lux_sel := {
		"form": "merchant_zhishen", "dye": "deep_purple", "fabric": "gold_brocade",
		"material": "silk", "weave": "jin", "pattern": "cloud", "embroidery": "embroidered_cloud",
		"badge": "none", "headwear": "none", "gold": true, "xiapei": false, "fabric_base": 64.0,
	}
	var farmer_batch := {"title": "农户团", "customer_rank": "commoner", "audience": [{"group": "farmer", "count": 10}], "order_seed": 11}
	var merchant_batch := {"title": "商贾团", "customer_rank": "commoner", "audience": [{"group": "merchant", "count": 10}], "order_seed": 11}
	var r_farm: Dictionary = MarketEngine.evaluate_civilian_batch(farmer_batch, lux_sel, 85.0, 1, 1.0, "steady_market", 1.0)
	var r_merch: Dictionary = MarketEngine.evaluate_civilian_batch(merchant_batch, lux_sel, 85.0, 1, 1.0, "steady_market", 1.0)
	_assert_true(float(r_merch["payout"]) > float(r_farm["payout"]) * 2.0 and String(r_farm["breakdown_text"]).contains("丝贵压价"), "昂贵丝锦卖给农夫大幅压价 (%d两) 而卖给商贾高价 (%d两)" % [roundi(float(r_farm["payout"])), roundi(float(r_merch["payout"]))])

	var mixed_order: Dictionary = source.CIVILIAN_TEMPLATES[0]
	var r_mix_ok: Dictionary = MarketEngine.evaluate_civilian_batch(mixed_order, lux_sel, 85.0, 0, 1.0, "steady_market", 1.0)
	_assert_true(int(r_mix_ok["total_people"]) == 22 and (r_mix_ok["breakdown"] as Array).size() == 3, "混合阶层批次（10书生·9商贾·3农夫）分群评估生效")
	var bad_ritual_sel := lux_sel.duplicate(true)
	bad_ritual_sel["badge"] = "civil"
	var r_mix_bad: Dictionary = MarketEngine.evaluate_civilian_batch(mixed_order, bad_ritual_sel, 85.0, 0, 1.0, "steady_market", 1.0)
	_assert_true(not String(r_mix_bad["ritual_block"]).is_empty() and float(r_mix_bad["payout"]) == 0.0, "民间批次违制配官补被礼制拦截且无法成交")

	var scholar_sel := {
		"form": "scholar_dao_robe", "dye": "deep_purple", "fabric": "colored_cloth",
		"material": "cotton", "weave": "juan", "pattern": "cloud", "embroidery": "none",
		"badge": "none", "headwear": "pingdingjin", "gold": false, "xiapei": false, "fabric_base": 24.0,
	}
	var scholar_batch := {"title": "诗社书生", "customer_rank": "commoner", "audience": [{"group": "scholar", "count": 8}], "order_seed": 23}
	# 平日风尚下高品质衣料按阶层预算上限封顶；追捧风尚时预算随热情弹性上浮，高低品质均可享显著溢价。
	var capped_steady: Dictionary = MarketEngine.evaluate_civilian_batch(scholar_batch, scholar_sel, 80.0, 0, 1.0, "steady_market", 1.0)
	_assert_true(is_equal_approx(float(capped_steady["breakdown"][0]["unit_price"]), float(MarketEngine.GROUP_PROFILES["scholar"]["max_unit_budget"])), "steady_market 高品质道袍按书生平日预算封顶")
	var p_steady_hi := float(capped_steady["payout"])
	var p_poetry_hi := float(MarketEngine.evaluate_civilian_batch(scholar_batch, scholar_sel, 80.0, 0, 1.0, "jiangnan_poetry", 1.0)["payout"])
	_assert_true(p_poetry_hi > p_steady_hi * 1.2, "「江南诗会·尚紫崇云」风尚突破平日上限提升高品质深紫道袍售价 (%.0f -> %.0f两)" % [p_steady_hi, p_poetry_hi])
	var p_steady := float(MarketEngine.evaluate_civilian_batch(scholar_batch, scholar_sel, 60.0, 0, 1.0, "steady_market", 1.0)["payout"])
	var p_poetry := float(MarketEngine.evaluate_civilian_batch(scholar_batch, scholar_sel, 60.0, 0, 1.0, "jiangnan_poetry", 1.0)["payout"])
	_assert_true(p_poetry > p_steady, "「江南诗会·尚紫崇云」风尚显著提升紫草深紫道袍售价 (%.0f -> %.0f两)" % [p_steady, p_poetry])

	demo.set("court_exam", 86.0)
	_assert_true(float(demo.call("_exam_speed_mult")) > 1.0 and float(demo.call("_exam_court_payout_mult")) > 1.0 and float(demo.call("_exam_civil_payout_mult")) > 1.0, "高考成(≥80)触发正面产速/拨银/民价 Buff")
	demo.set("court_exam", 38.0)
	_assert_true(float(demo.call("_exam_speed_mult")) < 1.0 and float(demo.call("_exam_court_payout_mult")) < 1.0 and float(demo.call("_exam_civil_payout_mult")) < 1.0, "低考成(<50)触发负面产速/拨银/民价 Debuff")

	var pre_fine_silver := float(demo.get("silver"))
	var pre_overdue := int(demo.get("civilian_overdue_count"))
	demo.call("_process_civilian_timers", 200.0)
	_assert_true(float(demo.get("silver")) < pre_fine_silver and int(demo.get("civilian_overdue_count")) > pre_overdue, "民间批次订单逾期自动扣除违约罚款并记录误期")

	demo.free()
	await process_frame
	if failed:
		quit(1)
	else:
		print("=== ALL 9x9 GDD v2.1 DEMO CHECKS PASSED ===")
		quit(0)
