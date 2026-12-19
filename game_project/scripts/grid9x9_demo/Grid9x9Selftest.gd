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
	demo.get("prologue").finish()
	_assert_true(not demo.get("build_window").visible, "默认收起建造窗口")
	demo.get("build_launcher").pressed.emit()
	_assert_true(demo.get("build_window").visible, "建造按钮展开左侧窗口")
	demo.call("_set_build_open", false)
	_assert_true(not demo.get("hover_mesh").visible and not demo.get("demolish_mode"), "关闭窗口清除建造预览与拆除模式")
	demo.call("_set_build_open", true)
	await process_frame

	# ==========================================================================
	# Part A · 合作者 ADD 分支：松汀地图、镜头、旋转预览、道路河网桥梁码头、施工、官仓、自由建造与 30+ 建筑建模验收
	# ==========================================================================
	var specs: Dictionary = demo.get("building_specs_by_id")
	var categories := {
		"民生粮匠": "田地 种植麦田 种植棉田 种植麻田 蚕室 仓库 官仓 水力磨坊 桑园",
		"成布工艺": "打线堂 织作坊 缫丝坊 缂丝作 提花坊",
		"装饰工艺": "草木染坊 绣花房 裁缝成衣坊 金银作坊 画坊 裁缝铺 墨坊 永乐裁缝铺",
		"坊市景观": "市集摊位 大报恩寺琉璃塔 大观园 孔庙 城隍庙 树林 石头堆 绸缎市集 铁匠铺 瓷器作坊 云笺书院",
		"居民住房": "匠坊四合院 村宅 I型民房 L型民房",
		"道路河流": "石板道路 城墙 城门 素河道 景观河道 桥梁 码头",
	}
	var tabs: Dictionary = demo.get("cat_btns")
	_assert_true(tabs.size() == 6 and specs.size() == 44, "六类建造共44项")
	for cat in tabs:
		var labels := PackedStringArray()
		for spec in specs.values():
			if spec.cat == cat:
				labels.append(spec.label)
		_assert_true(categories.get(tabs[cat].text) == " ".join(labels), "建造清单 · " + tabs[cat].text)
	_assert_true(specs.values().all(func(spec: Dictionary) -> bool: return float(spec["cost"]) > 0.0), "全部 44 种建筑均有合理造价，不存在免费建造")
	var sorted_costs: Array = specs.values().map(func(spec: Dictionary) -> float: return float(spec["cost"]))
	sorted_costs.sort()
	var top3_min: float = float(sorted_costs[sorted_costs.size() - 3])
	_assert_true(float(specs.garden.cost) > float(specs.city_god.cost) and float(specs.city_god.cost) > float(specs.temple.cost) and float(specs.temple.cost) >= top3_min and float(specs.temple.cost) > float(specs.pagoda.cost), "大观园、城隍庙、孔庙稳居全建筑最贵前三")
	_assert_true(specs.embroidery_workshop.cost == 14 and specs.embroidery_workshop.workers == 0 and specs.embroidery_tailor.cost == 30 and specs.embroidery_tailor.workers == 1, "绣花房带合理造价且保留装饰属性，裁缝成衣坊保留造价与用工")
	_assert_true(not specs.has("waterwheel") and not specs.has("farm"), "建造栏已移除水车和桑棉染料田")
	_assert_true(float(demo.get("silver")) == 80.0 and float(demo.get("grain")) == 30.0 and int(demo.get("artisans")) == 3 and int(demo.get("artisan_capacity")) == 3, "GDD v2.1 初始四维数值正确 (80两/30粮/3匠/3席)")
	var landscape := demo.get_node("Terrain9x9/SongtingLandscape") as Node3D
	_assert_true(landscape.scene_file_path == "res://assets/songting/map.glb", "主场景加载松汀 3D 地形 map.glb")
	_assert_true(landscape.get_parent().get_child_count() == 3 and landscape.get_parent().has_node("MeadowPlants"), "开局地形仅包含原地形、草木和格线，无预置道路、桥或河道")
	for feature in ["Water", "Ripples"]:
		var mesh := landscape.find_child(feature, true, false) as MeshInstance3D
		_assert_true(is_instance_valid(mesh) and not mesh.visible, "开局隐藏原地形的 %s 水景层" % feature)
	var occupied_at_start: Dictionary = demo.get("occupied")
	_assert_true(occupied_at_start.size() == 5 and occupied_at_start.get(Vector2i(6, 1), {}).get("id") == "warehouse", "开局官署右侧有一座单格仓库")
	demo.call("_on_cell_clicked", Vector2i(6, 1))
	var inspector = demo.get("inspector")
	_assert_true(inspector.visible and inspector.bid == "warehouse" and not demo.get("build_window").visible, "点击仓库切换至左侧详情并退出建造")
	inspector.action.pressed.emit()
	_assert_true(demo.get("warehouse_modal").visible and demo.get("warehouse_modal").get("_active_tab") == "all" and not demo.get("inventory_modal").visible, "仓库详情可以打开库房总账全部总览")
	demo.get("warehouse_modal").hide()
	demo.call("_on_cell_clicked", Vector2i(4, 1))
	_assert_true(inspector.visible and inspector.bid == "office" and "不可拆除" in inspector.cost.text, "织造署标注初始建筑限制")
	demo.call("_on_cell_clicked", Vector2i(1, 4))
	_assert_true(not inspector.visible and not occupied_at_start.has(Vector2i(1, 4)), "点击空地关闭详情且不误建")
	demo.call("_set_build_open", true)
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

	_check_build_rotation(demo)
	_check_networks(demo)
	_check_free_build(demo)
	_check_housing_construction(demo)
	_check_granary(demo)
	_check_residents_and_anti_clipping(demo)
	demo.set("silver", 80.0)

	# 验证河道供水与良田、磨坊、四合院的正常建造与粮匠闭环
	_assert_true(bool(demo.call("_build_at", Vector2i(2, 3), "plain_canal")), "可在开局铺设供水河道")
	_assert_true(bool(demo.call("_build_at", Vector2i(2, 2), "grain_field")), "建成田地 (2,2)")
	_assert_true(not demo.get("occupied")[Vector2i(2, 2)].has("construction_remaining") and not demo.call("_has_water_bonus", Vector2i(2, 2)), "田地即成，河道施工期间尚不供水")
	_assert_true(not demo.call("_can_place", Vector2i(3,3), "mill").ok, "未通水的河道旁不可建磨坊")
	demo.call("_process_construction", demo.call("_year_seconds"))
	_assert_true(bool(demo.call("_build_at", Vector2i(3, 3), "mill")), "开工水力磨坊 (3,3)")
	_assert_true(not demo.call("_has_mill_bonus", Vector2i(2,2)), "施工中的磨坊不增产")
	_assert_true(demo.call("_staffed", "mill") == 0 and demo.call("_shop_rate", "mill") == 0, "施工中的磨坊不占匠人也不产粮")
	demo.call("_process_construction", demo.call("_year_seconds"))
	_assert_true(bool(demo.call("_has_water_bonus", Vector2i(2, 2))) and bool(demo.call("_has_water_bonus", Vector2i(3, 3))), "相邻河道为良田和磨坊提供活水")
	_assert_true(demo.call("_has_mill_bonus", Vector2i(1,1)) and demo.call("_has_mill_bonus", Vector2i(5,5)) and not demo.call("_has_mill_bonus", Vector2i(6,3)), "磨坊增产范围为含四角的5×5")
	_assert_true(bool(demo.call("_build_at", Vector2i(6, 3), "residence")), "匠坊四合院 (6,3) 开工")
	_assert_true(int(demo.get("artisan_capacity")) == 3, "施工中的四合院暂未增加匠人席位")
	demo.call("_on_cell_clicked", Vector2i(6, 3))
	_assert_true(inspector.visible and "施工中" in inspector.status.text, "匠户详情显示施工状态")
	demo.call("_process_construction", demo.call("_year_seconds"))
	inspector.refresh()
	_assert_true("已落成" in inspector.status.text, "完工后详情实时更新")
	var nameplate: Label3D = demo.get("occupied")[Vector2i(3, 3)].label_node
	_assert_true(inspector.pick(camera.unproject_position(nameplate.global_position), Vector2i(-1,-1)) == Vector2i(3,3), "点击悬空建筑名可选中对应地块")
	var mill_point: Vector2 = camera.unproject_position(demo.call("_cell_to_world", Vector2i(3, 3), 3.0))
	demo.call("_handle_world_click", mill_point, false)
	_assert_true(inspector.bid == "mill" and "原粮" in inspector.details.text and "18 两" in inspector.cost.text and "1 名匠人" in inspector.cost.text and "30%" in inspector.status.text, "点击磨坊模型查看产耗、造价、用工和活水加成")
	demo.call("_set_build_open", true)
	_assert_true(not inspector.visible and demo.get("build_window").visible, "切换建造目录自动关闭详情")
	_assert_true(int(demo.get("artisan_capacity")) == 5 and int(demo.get("artisans")) == 3, "四合院完工仅增加席位，未凭空变人")

	var before_grain: float = float(demo.get("grain"))
	demo.call("_process_production", 10.0)
	var after_grain: float = float(demo.get("grain"))
	_assert_true(after_grain > before_grain, "良田→磨坊生产闭环成功产出粮食 (%.1f -> %.1f)" % [before_grain, after_grain])

	demo.set("grain", 40.0)
	demo.call("_settle_season")
	_assert_true(int(demo.get("artisans")) > 3, "仓廪充盈且有四合院空席时，匠人自动入籍增员 (%d 人)" % int(demo.get("artisans")))

	var pre_famine_artisans: int = int(demo.get("artisans"))
	var pre_exam: float = float(demo.get("court_exam"))
	demo.set("grain", 0.0)
	demo.call("_settle_season")
	_assert_true(int(demo.get("artisans")) == pre_famine_artisans - 1 and int(demo.get("total_desertions")) == 1, "首次断粮触发 1 名匠人出逃")
	demo.set("grain", 0.0)
	demo.call("_settle_season")
	var modal_host: Control = demo.get("modal_host")
	_assert_true(int(demo.get("total_desertions")) == 2 and int(demo.get("strike_debuff_seasons")) == 1 and float(demo.get("court_exam")) == pre_exam - 15.0 and modal_host.visible, "连续断粮触发【匠户逃亡·罢工喧哗】恶性事件与考成惩罚")

	# ==========================================================================
	# Part B · 尚衣绘坊织造台：13 套明代服饰、紫草深紫五维布料两段式渲染、双敕令、细分库房与多阶层市场风尚验收
	# ==========================================================================
	modal_host.visible = false
	demo.set("paused", false)
	demo.set("court_exam", 65.0)
	demo.set("silver", 200.0)
	demo.set("grain", 50.0)
	demo.call("_on_cell_clicked", Vector2i(5, 2))
	inspector.action.pressed.emit()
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
		for layer in ["base_gray", "mask_rgb", "ink_lineart", "sheen_ao"]:
			var tex: Texture2D = mat.get_shader_parameter(layer + "_tex")
			ok = ok and tex != null and tex == desk.call("_get_tex", "templates/%s/%s.png" % [cid, layer])
		_assert_true(ok, "%s 形制与四层纹理一致" % cid)
		seen[cid] = true
	_assert_true(seen.size() == templates.size() and seen.size() >= 13, "全部 13 套明代衣样已完整接入")

	for tab in range(desk.get("_tabs").size()):
		desk.get("_tabs")[tab].pressed.emit()
		var pages: Array = desk.get("_pages")
		_assert_true(pages[tab].visible and pages.filter(func(page): return page.visible).size() == 1, "工序 %d 单页显示" % tab)

	# 等项目的 Settings 等自动加载节点就绪，再取场景脚本。
	var source = demo.get_script()
	for order in source.CIVILIAN_TEMPLATES:
		desk.call("open_for_order", order, {}, 75.0, int(order["era_min"]))
		var ev: Dictionary = desk.call("_evaluate")
		_assert_true(ev["sel"]["form"] == order["pref_form"] and desk.get("_submit_btn").disabled, "%s 正确载入且缺料不可交付" % order["title"])
		desk.get("_resolve").pressed.emit()
		_assert_true(desk.get("_page") == 0, "缺料引导打开第 0 页「布料」页")

	var FabricSpec := preload("res://scripts/grid9x9_demo/FabricSpec.gd")
	_assert_true(not bool(FabricSpec.validate({"material": "ramie", "weave": "luo", "jacquard": "none", "dye": "plain", "embroidery": "none"})["ok"]), "规则拦截：麻+罗不合法")
	_assert_true(not bool(FabricSpec.validate({"material": "ramie", "weave": "juan", "jacquard": "cloud", "dye": "plain", "embroidery": "none"})["ok"]), "规则拦截：麻+提花不合法")
	_assert_true(not bool(FabricSpec.validate({"material": "silk", "weave": "jin", "jacquard": "none", "dye": "crimson", "embroidery": "none"})["ok"]), "规则拦截：锦+无提花不合法")
	_assert_true(bool(FabricSpec.validate({"material": "silk", "weave": "jin", "jacquard": "sea_cliff", "dye": "deep_purple", "embroidery": "embroidered_cloud"})["ok"]), "规则放行：丝+锦+海水江崖纹+深紫+彩云绣合法")
	var has_deep_purple := FabricSpec.find_index(FabricSpec.DYES, "deep_purple", -1) >= 0
	var has_ouhe := FabricSpec.find_index(FabricSpec.DYES, "ouhe", -1) >= 0
	_assert_true(has_deep_purple and not has_ouhe, "7色体系已用紫草深紫替换藕荷淡紫")

	desk.call("open_for_order", source.ERAS[0]["court_order"], {"robe_fabric": 1, "gold_brocade": 1, "plain_cloth": 1, "colored_cloth": 1, "badge": 1, "gold_badge": 1, "gold_thread": 1}, 85.0, 0)
	_assert_true(int(desk.get("_page")) == 0, "打开设计台默认先进入第 0 页「布料定样」")
	var gmat: ShaderMaterial = desk.get("_garment_mat")
	_assert_true(float(gmat.get_shader_parameter("use_fabric_tex")) > 0.5 and gmat.get_shader_parameter("fabric_tex") != null, "两段式渲染管线生效：成衣Shader直接采样布料Viewport纹理")
	desk.call("_choose", "material", 1)
	var sel_ramie: Dictionary = desk.call("_current_selection")
	_assert_true(sel_ramie["material"] == "ramie" and sel_ramie["weave"] == "juan" and sel_ramie["jacquard"] == "none", "UI切至「麻」自动锁定「绢」与「无提花」")
	_assert_true(desk.get("_weave_btns")[1].disabled and desk.get("_weave_btns")[2].disabled and desk.get("_jacq_btns")[1].disabled, "选「麻」时UI正确禁用罗/锦与所有提花按钮")
	desk.call("_choose", "material", 2)
	desk.call("_choose", "weave", 2)
	var sel_jin: Dictionary = desk.call("_current_selection")
	_assert_true(sel_jin["weave"] == "jin" and sel_jin["jacquard"] != "none" and desk.get("_jacq_btns")[0].disabled, "选「锦」时自动配提花且UI禁用「无提花」按钮")

	for era in range(source.ERAS.size()):
		var cfab: Dictionary = source.ERAS[era]["court_fabric_order"]
		desk.call("open_for_order", cfab, {"plain_cloth": 1, "colored_cloth": 1, "robe_fabric": 1, "gold_brocade": 1, "gold_thread": 1}, 85.0, era)
		var ev_init: Dictionary = desk.call("_evaluate")
		_assert_true(bool(ev_init["is_fabric_order"]) and desk.get("_bolt_rect").visible and not desk.get("_garment_rect").visible, "%s 进入布料匹卷模式" % cfab["title"])
		_assert_true(desk.get("_req_fabric_card").visible and String(desk.get("_req_lbl").text).contains("依官样图") and not String(desk.get("_req_lbl").text).contains("品质　至少"), "%s 盲样模式显示左上角官样图且隐藏文字规格" % cfab["title"])
		_assert_true(String(desk.get("_submit_btn").text) == "呈交礼部核验" and String(desk.get("_seal_lbl").text) == "待呈\n官样" and not String(desk.get("_eval_lbl").text).contains("合礼"), "%s 交付前不提示是否符合标准" % cfab["title"])
		if era == 0:
			var rej_count := [0]
			var rej_cb := func(_msg: String, _pen: float): rej_count[0] += 1
			desk.rejected_ritual.connect(rej_cb)
			desk.call("_on_submit_pressed")
			desk.rejected_ritual.disconnect(rej_cb)
			_assert_true(rej_count[0] == 1 and String(desk.get("_eval_lbl").text).contains("礼部核验驳回") and String(desk.get("_seal_lbl").text) == "核验\n驳回", "盲样未搭配直接呈交时于交付阶段驳回并提示差异")
			desk.call("_open_sample_compare")
			_assert_true(desk.get("_sample_compare_sheet").visible and bool(desk.get("_sample_ref_mat").get_shader_parameter("closeup")) and bool(desk.get("_sample_cur_mat").get_shader_parameter("closeup")), "点击官样图弹出并排放大镜对比（双方启用近观织纹）")
			var lx_before := float(desk.get("_sample_ref_mat").get_shader_parameter("light_x"))
			desk.call("_process", 0.5)
			var lx_after := float(desk.get("_sample_ref_mat").get_shader_parameter("light_x"))
			_assert_true(absf(lx_after - lx_before) > 0.01 and is_equal_approx(lx_after, float(desk.get("_sample_cur_mat").get_shader_parameter("light_x"))), "放大镜支持同步光影斜扫辨识丝光与罗眼")
			desk.call("_open_sample_compare")
			_assert_true(not desk.get("_sample_compare_sheet").visible, "再次点击收起放大镜对比")
		desk.call("apply_fabric_spec", cfab["req_fabric_spec"])
		var ev_fab: Dictionary = desk.call("_evaluate")
		_assert_true(ev_fab["ritual_errors"].is_empty() and not desk.get("_submit_btn").disabled, "%s 依官样搭配合规后可呈交核验通过" % cfab["title"])
		desk.call("_choose", "main", 0 if cfab["req_fabric_spec"]["dye"] != "plain" else 1)
		_assert_true(not desk.call("_evaluate")["ritual_errors"].is_empty(), "%s 改错染色后交付核验会被拦截" % cfab["title"])

		var court: Dictionary = source.ERAS[era]["court_order"]
		desk.call("open_for_order", court, {"robe_fabric": 1, "gold_brocade": 1, "badge": 1, "gold_badge": 1, "gold_thread": 1}, 85.0, era)
		if era == 0:
			_assert_true(not desk.get("_garment_blind") and not desk.get("_req_fabric_card").visible and desk.get("_blind_toggle_btn").visible, "永乐官造成衣默认显示文字规格并保留盲样开关")
		else:
			_assert_true(desk.get("_garment_blind") and desk.get("_req_fabric_card").visible and String(desk.get("_req_lbl").text).contains("依官样图"), "%s 官造成衣默认开启阶梯盲样（官样图+隐去文字规格）" % court["title"])
			desk.call("_toggle_garment_blind")
			_assert_true(not desk.get("_garment_blind") and not desk.get("_req_fabric_card").visible, "%s 官造成衣可手动切回显示规格" % court["title"])
			desk.call("_toggle_garment_blind")
		_assert_true(desk.call("_evaluate")["ritual_errors"].is_empty() and not desk.get("_submit_btn").disabled, "%s 库料充足时可交付" % court["title"])
		if era == 0:
			desk.call("_choose", "badge", 2)
			_assert_true(not desk.call("_evaluate")["ritual_errors"].is_empty(), "三品文官误选白鹇被识别")

	var fitting = preload("res://scripts/grid9x9_demo/GarmentDeskModal.gd").new()
	demo.add_child(fitting)
	var receipts := []
	fitting.submitted.connect(func(result): receipts.append(result))
	var fitting_order: Dictionary = source.CIVILIAN_TEMPLATES[0]
	var fit_inv := {fitting_order["pref_fabric"]: 1}
	fitting.open_for_order(fitting_order, fit_inv, 70, 0)
	for color in [1, 4, 2]:
		fitting._main_dye_btns[color].pressed.emit()
	_assert_true(fitting._current_selection()["dye"] == "blue", "快速染色采用最后一次选择")
	_assert_true(not fitting._submit_btn.disabled, "落印前已备齐客帖所需布料")
	fitting._submit_btn.pressed.emit()
	fitting._submit_btn.pressed.emit()
	_assert_true(receipts.size() == 1 and fitting._receipt.visible, "落印动画期间重复点击只交付一次")
	fitting._finish_receipt()
	fitting.open_for_order(fitting_order, fit_inv, 70, 0)
	_assert_true(fitting.visible and not fitting._receipt.visible and not fitting._motion.has("receipt"), "跳过落印后可立即重新开单")
	fitting.free()
	desk.visible = false

	# ==========================================================================
	# Part C · 松汀多格建筑、全套新作坊建模、染坊水口与五维布匹生产联动验收
	# ==========================================================================
	demo.call("_enter_era", 2, false)
	_assert_true(int(demo.get("era_index")) == 2 and int(demo.get("current_phase")) == 4, "成功跳转万历第三幕并解锁第 4 阶工艺")
	_assert_true(bool(demo.call("_build_at", Vector2i(6, 5), "loom")), "建成 1 级织作坊 (6,5)")
	demo.call("_process_construction", demo.call("_year_seconds"))
	_assert_true(bool(demo.call("_upgrade_to_jacquard", Vector2i(6, 5))), "成功升级为 2 级花楼提花坊")
	_assert_true(demo.call("_staffed", "jacquard_loom") == 0 and demo.call("_year_seconds") == 42.0, "万历改建提花坊需一年，竣工前不能排产")
	_assert_true(bool(demo.call("_build_at", Vector2i(7, 5), "embroidery_tailor")), "建成裁缝成衣坊")
	# 前面的断粮测试留下了信誉惩罚，先检查惩罚有效，再单独验证常态名额。
	_assert_true(demo.get("market_penalty_seasons") == 1 and demo.get("civilian_orders").size() == 1, "断粮信誉惩罚保底一笔民单")
	demo.set("market_penalty_seasons", 0)
	demo.call("_refresh_civilian_orders")
	var original_slots: int = demo.get("civilian_orders").size()
	_assert_true(bool(demo.call("_build_at", Vector2i(7, 6), "market_stalls")), "建成市集摊位")

	demo.call("_process_construction", demo.call("_year_seconds"))
	_assert_true(original_slots == 2 and demo.get("civilian_orders").size() == original_slots + 2, "摊位落成后增加两个民单名额")
	demo.set("market_penalty_seasons", 1)
	demo.call("_refresh_civilian_orders")
	_assert_true(demo.get("civilian_orders").size() == 2, "摊位合并后仍受信誉惩罚扣除两笔民单")
	demo.call("_on_cell_clicked", Vector2i(7, 6))
	_assert_true(inspector.visible and inspector.bid == "market_stalls" and inspector.action.visible, "点击市集摊位显示介绍与民单入口")
	inspector.action.pressed.emit()
	_assert_true(demo.get("market_overlay").visible and not inspector.visible, "市集详情可打开民单并收起详情")
	demo.get("market_overlay").hide()
	var buildings: Node3D = demo.get("buildings_root")
	_assert_true(buildings.get_node("B_grain_field_2_2").get_child(0).scene_file_path.ends_with("grain_field_1x1.glb"), "田地加载松汀新地块模型")
	_assert_true(buildings.get_node("WeavingOffice2x2").get_child(0).scene_file_path.ends_with("yamen_2x2.glb"), "官营织造署加载 2×2 衙署模型")
	_assert_true(buildings.get_node("B_mill_3_3").get_child(0).scene_file_path.ends_with("mill_workshop_1x1.glb"), "水力磨坊加载带动画模型")
	demo.set("silver", 800.0)
	var starting_silver: float = demo.get("silver")
	for entry in [["official_granary", Vector2i(7, 0), 2], ["temple", Vector2i(0, 6), 3]]:
		var id: String = entry[0]
		var anchor: Vector2i = entry[1]
		var width: int = entry[2]
		var last := anchor + Vector2i.ONE * (width - 1)
		_assert_true(not bool(demo.call("_can_place", Vector2i(8, 8), id)["ok"]), "%s 拒绝越界占地" % id)
		_assert_true(bool(demo.call("_build_at", anchor, id)), "%s 建成" % id)
		var occupied_chk: Dictionary = demo.get("occupied")
		var cells: Array[Vector2i] = demo.call("_footprint", anchor, width)
		_assert_true(cells.all(func(cell: Vector2i) -> bool: return occupied_chk.get(cell, {}).get("origin") == anchor), "%s 占用完整 %d×%d 地基" % [id, width, width])
		_assert_true(not bool(demo.call("_can_place", last, "village_house")["ok"]), "多格建筑边角不能叠建")
		demo.call("_demolish_at", last)
		_assert_true(cells.all(func(cell: Vector2i) -> bool: return not occupied_chk.has(cell)), "从边角拆除时释放全部占地")
	_assert_true(float(demo.get("silver")) == starting_silver - 226, "官仓(32两)与孔庙(420两)拆除均仅退还一半实付造价")

	demo.set("silver", 400.0)
	var outlet_cell := Vector2i(1, 3)
	_assert_true(bool(demo.call("_build_at", outlet_cell, "plain_canal")), "建造染坊前先铺设水口旁的河道")
	demo.call("_process_construction", demo.call("_year_seconds"))
	for entry in [
		["dye_workshop", Vector2i(0, 1), "dye_workshop_2x2.glb"],
		["silk_wash", Vector2i(6, 7), "silk_reeling_yard_1x1.glb"],
		["embroidery_workshop", Vector2i(5, 6), "embroidery_workshop_1x1.glb"],
		["gold_silver", Vector2i(5, 7), "gold_silver_workshop_1x1.glb"],
		["painter", Vector2i(5, 8), "painter_workshop_1x1.glb"],
		["ramie_field", Vector2i(6, 8), "ramie_field_1x1.glb"],
		["silkworm_house", Vector2i(8, 7), "spinning_hall_1x1.glb"],
		["spinning_hall", Vector2i(8, 8), "spinning_hall_1x1.glb"],
		["loom", Vector2i(3, 8), "weaving_hall_1x1.glb"],
		["wheat_field", Vector2i(4, 8), "wheat_field_1x1.glb"],
		["cotton_field", Vector2i(0, 8), "mulberry_field_1x1.glb"],
		["kesi_workshop", Vector2i(1, 8), "kesi_workshop_1x1.glb"],
	]:
		var cell: Vector2i = entry[1]
		if entry[0] in ["wheat_field", "cotton_field", "ramie_field"]:
			_assert_true(not demo.call("_can_place", cell, entry[0]).ok, "不得直接在空地种植 %s" % entry[0])
			_assert_true(demo.call("_build_at", cell, "grain_field"), "开垦普通田地")
		_assert_true(bool(demo.call("_build_at", cell, entry[0])), "新建筑可建造 %s" % entry[0])
		var node := buildings.get_node_or_null("B_%s_%d_%d" % [entry[0], cell.x, cell.y])
		_assert_true(is_instance_valid(node) and node.get_child(0).scene_file_path.ends_with(entry[2]), "实例加载模型 %s" % entry[2])
	demo.call("_process_construction", demo.call("_year_seconds"))
	_assert_true(buildings.get_node("B_embroidery_tailor_7_5").get_child(0).scene_file_path.ends_with("tailor_shop_1x1.glb"), "裁缝成衣坊使用原成衣坊模型")
	_assert_true(buildings.get_node("B_jacquard_loom_6_5").get_child(0).scene_file_path.ends_with("jacquard_loom_1x1.glb"), "升级提花坊加载新提花机坊模型")

	demo.set("artisans", 20)
	demo.set("grain_status", "abundant")
	demo.set("strike_debuff_seasons", 0)
	demo.call("_recalc_building_staffing")
	var stock_inv: Dictionary = demo.get("inv")
	_assert_true(buildings.get_node("B_cotton_field_0_8").find_child("CottonBolls", true, false) != null and buildings.get_node("B_silkworm_house_8_7").find_child("Cocoons", true, false) != null, "棉田和蚕室分别加载棉桃、蚕架与蚕茧")
	var prior_cotton := int(stock_inv["cotton"])
	demo.call("_produce_cycle", "cotton_field", false)
	_assert_true(int(stock_inv.cotton) == prior_cotton + 1, "棉田采收棉花入库")
	var prior_ramie := int(stock_inv["ramie"])
	var prior_silkworm := int(stock_inv["silkworm"])
	demo.call("_process_production", 6.0)
	_assert_true(int(stock_inv["ramie"]) > prior_ramie and int(stock_inv["silkworm"]) > prior_silkworm, "麻田和蚕室分别产出苎麻、蚕茧")
	var prior_wheat := int(stock_inv["raw_grain"])
	demo.call("_produce_cycle", "wheat_field", false)
	_assert_true(int(stock_inv["raw_grain"]) == prior_wheat + 2, "麦田产出的原粮可供磨坊使用")
	demo.call("_demolish_at", Vector2i(2, 3))
	_assert_true(not bool(demo.call("_can_place", Vector2i(1, 2), "road")["ok"]), "道路不能覆盖 2×2 染坊非锚点格")
	var occupied: Dictionary = demo.get("occupied")
	_assert_true(occupied[outlet_cell]["network_layout"] == Vector2i(1, 0), "河道自动朝北接通草木染坊")
	_assert_true(bool(demo.call("_has_water_bonus", Vector2i(0, 1))), "染坊接通水口后获得活水加成")
	demo.call("_demolish_at", Vector2i(1, 2))
	_assert_true(occupied[outlet_cell]["network_layout"].x == 0, "拆除染坊后，河道闭合成独立水池")

	# ==========================================================================
	# Part D · 五维细分库房、多阶层市场博弈、风尚弹性溢价、考成正负 Buff 与民单逾期违约验收
	# ==========================================================================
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
	_assert_true(float(demo.get("silver")) == pre_fine_silver, "未承接普通客帖过期不收违约金")
	demo.call("_inject_urgent_civilian_order", source.CIVILIAN_TEMPLATES[0])
	demo.call("_process_civilian_timers", 200.0)
	_assert_true(float(demo.get("silver")) < pre_fine_silver and int(demo.get("civilian_overdue_count")) > pre_overdue, "民间批次订单逾期自动扣除违约罚款并记录误期")

	demo.get("sound").stop_all()
	await create_timer(0.3).timeout
	demo.free()
	await process_frame
	if failed:
		quit(1)
	else:
		print("=== ALL v1 MERGED SONGTING + GARMENT + RESIDENT CHECKS PASSED ===")
		quit(0)


func _check_residents_and_anti_clipping(demo: Node3D) -> void:
	var Resident := preload("res://scripts/grid9x9_demo/SongtingResident.gd")
	var actors: Array = demo.get("residents")
	var roles := {}
	for a in actors:
		roles[a.role] = true
	_assert_true(actors.size() >= 8 and roles.size() == 8, "松汀新地图成功部署全部 8 大职业立体明代小人 (%d 人)" % actors.size())

	# 铺设一条横跨南北直河道与景观廊桥的立体路网 + 多格建筑，跑 400 步模拟验证 0 穿模、0 落水、贴合桥拱
	demo.call("_build_at", Vector2i(3, 5), "scenic_canal")
	demo.call("_build_at", Vector2i(3, 6), "scenic_canal")
	demo.call("_build_at", Vector2i(3, 7), "plain_canal")
	demo.call("_process_construction", demo.call("_year_seconds"))
	demo.call("_build_at", Vector2i(3, 6), "bridge")
	demo.call("_process_construction", demo.call("_year_seconds"))
	demo.call("_build_at", Vector2i(2, 6), "road")
	demo.call("_build_at", Vector2i(4, 6), "road")
	demo.call("_build_at", Vector2i(4, 5), "road")
	demo.call("_build_at", Vector2i(7, 0), "official_granary") # 2×2 官仓测试动态驱离

	# 验证桥向护栏锁：南北河道上的东西桥 (3,6) 允许从 (2,6)/(4,6) 上桥，严禁从无桥河面或南北桥栏翻越
	var occupied: Dictionary = demo.get("occupied")
	_assert_true(Resident.can_step_between(Vector2i(2, 6), Vector2i(3, 6), occupied) and Resident.can_step_between(Vector2i(4, 6), Vector2i(3, 6), occupied), "小人可沿东西桥头正常走上跨河廊桥")
	_assert_true(not Resident.can_step_between(Vector2i(3, 6), Vector2i(3, 5), occupied) and not Resident.can_step_between(Vector2i(2, 5), Vector2i(3, 5), occupied), "小人严禁从桥栏侧面跳河或踏入无桥河道")
	var bridge_center := Resident.cell_to_world_xz(Vector2i(3, 6))
	var road_center := Resident.cell_to_world_xz(Vector2i(2, 6))
	_assert_true(Resident.sample_ground_y(bridge_center, occupied) > 1.05 and is_equal_approx(Resident.sample_ground_y(road_center, occupied), 0.35), "小人脚底高度精确贴合石板路 (0.35m) 与廊桥拱顶 (>1.05m) 零陷地穿模")

	var zero_clip := true
	for _step in range(360):
		for a in actors:
			a.advance(0.1, occupied, actors)
			var c: Vector2i = Resident.world_to_cell(a.position)
			if not Resident.is_walkable_cell(c, occupied):
				zero_clip = false
	_assert_true(zero_clip, "360 步连续动态巡路期间全员 0 穿入建筑、0 踏入无桥河道")

	# 验证在某个小人当前所在格直接盖一栋民房时，小人 0 帧自动脱困不埋入墙体
	var test_actor = actors[0]
	var build_cell: Vector2i = test_actor.current_cell
	if occupied.has(build_cell):
		build_cell = Vector2i(0, 0)
		test_actor.place_on_cell(build_cell, occupied)
	demo.call("_build_at", build_cell, "village_house")
	_assert_true(test_actor.current_cell != build_cell and Resident.is_walkable_cell(test_actor.current_cell, occupied), "玩家在小人脚下新建房屋时，小人自动平移至相邻可行走格零穿模")
	demo.call("_demolish_at", build_cell)

	# 验证点击小人打开改名框、只读年龄与官职保护、本地持久化存档
	var orig_path := String(demo.get("resident_names_path"))
	var test_path := "user://songting_resident_names_selftest.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	demo.set("resident_names_path", test_path)
	var orig_name := String(test_actor.display_name)
	var orig_age := int(test_actor.age)
	var orig_job := String(test_actor.job)
	demo.call("_open_resident_editor", test_actor)
	var editor: Control = demo.get("resident_editor")
	var name_input: LineEdit = demo.get("resident_name_input")
	_assert_true(editor.visible and demo.get("editing_resident") == test_actor, "点击小人正常弹出姓名修改面板")
	test_actor.age = 99
	test_actor.job = "篡改测试"
	_assert_true(int(test_actor.age) == orig_age and String(test_actor.job) == orig_job, "小人年龄与职业受只读保护不可篡改")
	name_input.text = "  沈云舟  "
	_assert_true(bool(demo.call("_confirm_resident_rename")) and String(test_actor.display_name) == "沈云舟", "自定义姓名成功保存并更新名片")
	test_actor.reset_name()
	demo.call("_load_resident_names")
	_assert_true(String(test_actor.display_name) == "沈云舟", "自定义姓名支持从持久化配置恢复")
	test_actor.reset_name()
	_assert_true(String(test_actor.display_name) == orig_name, "小人支持一键恢复原名")
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	demo.set("resident_names_path", orig_path)

	# 清理临时路河与书院，还原干净初始沙盘供后续测试继续
	for c in [Vector2i(7, 0), Vector2i(2, 6), Vector2i(4, 6), Vector2i(4, 5), Vector2i(3, 6), Vector2i(3, 6), Vector2i(3, 5), Vector2i(3, 7)]:
		demo.call("_demolish_at", c)


func _check_build_rotation(demo: Node3D) -> void:
	var occupied: Dictionary = demo.get("occupied")
	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.pressed = true
	demo.call("_set_top_down", true)
	demo.set("selected_build_id", "village_house")
	demo.call("_unhandled_input", key)
	_assert_true(demo.get("top_down") and demo.get("build_turn") == 1, "按 R 顺时针转向并保持当前镜头")

	var home := Vector2i(2, 5)
	demo.call("_update_placement_cursor", home)
	var preview_root: Node3D = demo.get("hover_model_root")
	var preview: Node3D = demo.get("hover_model")
	var preview_mesh := preview.find_children("*", "MeshInstance3D", true, false).front() as GeometryInstance3D
	_assert_true(preview_root.visible and is_equal_approx(preview_root.rotation.y, -PI * 0.5), "建造预览随所选方向旋转")
	_assert_true(preview.scene_file_path.ends_with("village_house_1x1.glb") and preview_mesh.transparency > 0.0, "建造预览使用半透明的实际民居模型")
	demo.call("_update_placement_cursor", home + Vector2i.RIGHT)
	_assert_true(demo.get("hover_model") == preview, "移动预览位置时复用同一模型")
	demo.call("_on_cell_clicked", home)
	var site: Node3D = occupied[home]["node"]
	_assert_true(is_equal_approx(site.rotation.y, -PI * 0.5), "施工模型按所选方向放置")
	demo.call("_process_construction", demo.call("_year_seconds"))
	var finished: Node3D = occupied[home]["node"]
	_assert_true(is_equal_approx(finished.rotation.y, -PI * 0.5), "民居完工保留朝向")
	demo.call("_demolish_at", home)

	demo.set("free_build", true)
	demo.set("selected_build_id", "dye_workshop")
	var side := home + Vector2i(-1, 1)
	var former_outlet := home + Vector2i(1, 2)
	demo.call("_build_at", former_outlet, "plain_canal")
	demo.call("_process_construction", demo.call("_year_seconds"))
	_assert_true(not bool(demo.call("_can_place", home, "dye_workshop")["ok"]), "河道只贴到染坊背面或墙边时不得开工")
	demo.call("_build_at", side, "plain_canal")
	_assert_true(not demo.call("_can_place", home, "dye_workshop").ok, "未通水时不可建染坊")
	demo.call("_process_construction", demo.call("_year_seconds"))
	demo.call("_on_cell_clicked", home)
	var workshop: Node3D = occupied[home]["node"]
	_assert_true(is_equal_approx(workshop.rotation.y, -PI * 0.5) and occupied[home + Vector2i.ONE] == occupied[home], "染坊绕地基中心旋转，仍占用原有 2×2 格")
	_assert_true(occupied[side]["network_layout"] == Vector2i(1, 1) and occupied[former_outlet]["network_layout"].x == 0, "染坊出水口随模型旋转并连接正确河段")
	demo.call("_build_at", side + Vector2i.UP, "scenic_canal")
	_assert_true(occupied[side]["network_layout"].x == 6, "染坊水口旁的河道自动形成弯道")
	demo.call("_build_at", side + Vector2i.DOWN, "plain_canal")
	_assert_true(occupied[side]["network_layout"].x == 14, "增加河道后水口旁自动形成三岔")
	demo.call("_build_at", side + Vector2i.LEFT, "plain_canal")
	_assert_true(occupied[side]["network_layout"].x == 15, "四边接通时水口旁自动形成十字河口")
	demo.call("_demolish_at", side)
	_assert_true(not bool(demo.call("_has_water_bonus", home)), "拆除接口河道后，贴墙河道不提供活水")
	for cell: Vector2i in [home, former_outlet, side + Vector2i.UP, side + Vector2i.DOWN, side + Vector2i.LEFT]:
		demo.call("_demolish_at", cell)
	demo.set("free_build", false)

	demo.set("selected_build_id", "road")
	demo.call("_unhandled_input", key)
	_assert_true(demo.get("build_turn") == 1, "自动拼接道路保持由连接关系决定朝向")
	demo.set("selected_build_id", "grain_field")
	for _turn in 3:
		demo.call("_unhandled_input", key)
	_assert_true(demo.get("build_turn") == 0, "连续旋转四次回到初始朝向")
	demo.call("_reset_camera")


func _check_networks(demo: Node3D) -> void:
	demo.set("silver", 500.0)
	var center := Vector2i(1, 1)
	var occupied: Dictionary = demo.get("occupied")
	var categories: Dictionary = demo.get("cat_btns")
	categories["networks"].pressed.emit()
	demo.call("_process_construction", demo.call("_year_seconds"))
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
	_check_river_dock(demo)
	_assert_true(occupied.size() == 5 and float(demo.get("silver")) < 500.0, "铺设和拆除路河桥码头正常扣银返半并保留官署与开局仓库")
	demo.set("silver", 80.0)
	categories["livelihood"].pressed.emit()


func _check_bridges(demo: Node3D, center: Vector2i) -> void:
	var occupied: Dictionary = demo.get("occupied")
	var north := center + Vector2i.UP
	var south := center + Vector2i.DOWN
	var east := center + Vector2i.RIGHT
	var west := center + Vector2i.LEFT
	var cards: VBoxContainer = demo.get("dock_cards_row")
	for card: Button in cards.get_children():
		if not card.is_queued_for_deletion() and card.get_meta("building_id") == "bridge":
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
	demo.call("_process_construction", demo.call("_year_seconds"))
	var before_bridge_silver: float = float(demo.get("silver"))
	demo.call("_on_cell_clicked", center)
	_assert_true(is_equal_approx(float(demo.get("silver")), before_bridge_silver - 12.0), "架桥扣除 12 两库银")
	_assert_true(occupied[center]["network_scene"].resource_path.ends_with("canal_plain_bridge_1x1.glb"), "南北直河道使用素河道桥梁")
	_assert_true(occupied[center]["network_layout"] == Vector2i(5, 0) and occupied[north]["network_layout"] == Vector2i(1, 2), "架桥后素河道与景观河道仍互通")
	demo.call("_build_at", west, "road")
	_assert_true(occupied[east]["network_layout"] == Vector2i(1, 3) and occupied[west]["network_layout"] == Vector2i(1, 1), "架桥前后的道路均可接上东西桥头")
	_assert_true(not bool(demo.call("_build_at", center, "bridge")), "同一河段只能架一座桥")
	var before_demolish_bridge: float = float(demo.get("silver"))
	demo.call("_demolish_at", center)
	_assert_true(is_equal_approx(float(demo.get("silver")), before_demolish_bridge + 6.0), "拆桥返还一半实付造价 6 两")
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
	demo.call("_process_construction", demo.call("_year_seconds"))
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


func _check_river_dock(demo: Node3D) -> void:
	var occupied: Dictionary = demo.get("occupied")
	var first := Vector2i(2, 5)
	var second := first + Vector2i.DOWN
	var downstream := second + Vector2i.DOWN
	var bank := first + Vector2i.RIGHT
	var opposite := first + Vector2i.LEFT
	_assert_true(not bool(demo.call("_build_at", first, "river_dock")), "空地不能建造码头")
	demo.call("_build_at", first, "plain_canal")
	_assert_true(not bool(demo.call("_build_at", first, "river_dock")), "单格河道无法承载两格水面的码头")
	demo.call("_build_at", second, "scenic_canal")
	demo.call("_build_at", downstream, "plain_canal")
	demo.call("_process_construction", demo.call("_year_seconds"))
	demo.call("_build_at", second, "bridge")
	_assert_true(occupied[second].get("bridge", false) and not bool(demo.call("_build_at", first, "river_dock")), "另一格河道有桥时也不能建码头")
	demo.call("_demolish_at", second)
	var cards: VBoxContainer = demo.get("dock_cards_row")
	for card: Button in cards.get_children():
		if not card.is_queued_for_deletion() and card.get_meta("building_id") == "river_dock":
			card.pressed.emit()
			break
	_assert_true(demo.get("selected_build_id") == "river_dock", "道路河流菜单可选择码头")
	var before_dock_silver: float = float(demo.get("silver"))
	demo.call("_on_cell_clicked", first)
	var dock: Dictionary = occupied[first].get("dock", {})
	_assert_true(not dock.is_empty() and is_equal_approx(float(demo.get("silver")), before_dock_silver - 24.0), "点击已有无桥河道可建造码头并扣银 24 两")
	if dock.is_empty():
		return
	var dock_node: Node3D = dock["node"]
	var model: Node = dock_node.get_child(0)
	_assert_true(model.scene_file_path.ends_with("dock_2x2.glb") and occupied[bank + Vector2i.DOWN]["dock"] == dock, "码头模型占用两格河道和同侧两格岸地")
	_assert_true(occupied[first]["id"] == "plain_canal" and occupied[second]["id"] == "scenic_canal", "码头下的两种河道保留原有类型")
	_assert_true(occupied[downstream]["network_layout"] == Vector2i(1, 0), "下游河段保持与码头连通")
	_assert_true(not bool(demo.call("_build_at", second, "bridge")), "码头占用的河道不能架桥")
	demo.call("_build_at", opposite, "plain_canal")
	_assert_true(occupied[opposite]["network_layout"].x == 0, "码头侧边新增河道保持闭合")
	demo.call("_on_cell_clicked", second)
	_assert_true(demo.get("inspector").bid == "river_dock", "点击码头水面优先展示码头说明")
	demo.call("_set_build_open", true)
	var before_demolish_dock: float = float(demo.get("silver"))
	demo.call("_demolish_at", bank + Vector2i.DOWN)
	_assert_true(is_equal_approx(float(demo.get("silver")), before_demolish_dock + 12.0), "拆除码头返还一半实付造价 12 两")
	_assert_true(not occupied[first].has("dock") and not occupied.has(bank) and occupied[opposite]["network_layout"] == Vector2i(1, 1), "从岸地拆码头后恢复河道拼接并释放岸地")
	for cell: Vector2i in [first, second, downstream, opposite]:
		demo.call("_demolish_at", cell)

	demo.call("_build_at", first, "plain_canal")
	demo.call("_build_at", bank, "plain_canal")
	demo.call("_process_construction", demo.call("_year_seconds"))
	_assert_true(bool(demo.call("_build_at", first, "river_dock")), "码头也可沿东西向河道建造")
	var rotated: Node3D = occupied[first]["dock"]["node"]
	_assert_true(is_equal_approx(rotated.rotation.y, -PI * 0.5), "东西向码头旋转九十度并对齐水面")
	demo.call("_demolish_at", first)
	demo.set("hover_cell", first)
	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.pressed = true
	demo.call("_unhandled_input", key)
	demo.call("_on_cell_clicked", first)
	var other_bank: Dictionary = occupied[first]["dock"]
	_assert_true(other_bank["turn"] == 3 and occupied[first + Vector2i.UP]["dock"] == other_bank, "按 R 将码头切到河道另一侧的空岸")
	demo.call("_demolish_at", first)
	demo.call("_demolish_at", first)
	demo.call("_demolish_at", bank)


func _check_housing_construction(demo: Node3D) -> void:
	var cell := Vector2i(1, 6)
	var occupied: Dictionary = demo.get("occupied")
	for house: String in ["village_house", "house_i", "house_l"]:
		_assert_true(bool(demo.call("_build_at", cell, house)), "%s 开工" % house)
		var site: Node3D = occupied[cell]["node"]
		_assert_true(site.has_node("ConstructionSite") and not occupied[cell].active, "开工显示动态脚手架，暂不投产")
		demo.call("_process_construction", 2.0)
		_assert_true(occupied[cell]["node"] == site and not bool(demo.call("_can_place", cell, house)["ok"]), "施工占地且会持续一段时间")
		demo.call("_process_construction", float(demo.call("_year_seconds")) - 2.1)
		_assert_true(occupied[cell].has("construction_remaining") and occupied[cell].construction_stage == "落架", "满一年前仍处于落架阶段")
		demo.call("_process_construction", 0.1)
		_assert_true(not occupied[cell].has("construction_remaining") and site.has_node("Inauguration"), "一年届满落架并庆成")
		var finished: Node = occupied[cell]["node"]
		var finished_model: Node = finished.get_child(0)
		_assert_true(finished_model.scene_file_path.ends_with("%s_1x1.glb" % house), "完工切换到对应民居模型")
		demo.call("_demolish_at", cell)
	demo.call("_build_at", cell, "village_house")
	demo.call("_demolish_at", cell)
	demo.call("_process_construction", 10.0)
	_assert_true(not occupied.has(cell), "拆除施工中的民居会取消施工")


func _check_granary(demo: Node3D) -> void:
	var occupied: Dictionary = demo.get("occupied")
	var stock: Dictionary = demo.get("inv")
	var old_grain := int(stock.get("raw_grain", 0))
	var cell := Vector2i(6, 5)
	var corner := cell + Vector2i.ONE
	var panel: Control = demo.get("warehouse_modal")
	_assert_true(not panel.visible, "库存窗口默认关闭")
	_assert_true(not bool(demo.call("_can_place", Vector2i(8, 8), "official_granary")["ok"]), "官仓不能超出地图边界")
	_assert_true(bool(demo.call("_build_at", cell, "official_granary")), "可以建造官仓")
	var warehouse: Node = occupied[cell]["node"]
	var model: Node = warehouse.get_child(0)
	_assert_true(model.scene_file_path.ends_with("official_granary_2x2.glb") and occupied[corner] == occupied[cell], "官仓使用 2×2 模型且占用完整地基")
	demo.call("_process_construction", demo.call("_year_seconds"))
	stock["raw_grain"] = 17
	demo.call("_on_cell_clicked", corner)
	var inspector = demo.get("inspector")
	_assert_true(inspector.visible and inspector.bid == "official_granary" and "2×2" in inspector.cost.text, "点击官仓边角显示整座建筑的占地")
	inspector.action.pressed.emit()
	_assert_true(panel.visible and panel.get("_active_tab") == "all" and bool(demo.call("_camera_input_blocked")), "官仓详情可打开库房总账全部总览")
	_assert_true(panel.get("_inv")["raw_grain"] == 17 and not demo.get("inventory_modal").visible, "总账显示当前库存，跳过简版窗口")
	panel.hide()
	_assert_true(not bool(demo.call("_camera_input_blocked")), "关闭总账恢复地图操作")
	stock["raw_grain"] = old_grain
	demo.call("_set_build_open", true)
	demo.call("_demolish_at", corner)
	_assert_true(not occupied.has(cell) and not occupied.has(corner), "从官仓边角拆除后释放全部地块")


func _check_free_build(demo: Node3D) -> void:
	var btn: Button = demo.get("free_build_btn")
	var categories: Dictionary = demo.get("cat_btns")
	var status_panel: VBoxContainer = demo.get("dock_cards_row")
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
		if b_id in ["bridge", "river_dock", "dye_workshop", "mill", "wheat_field", "cotton_field", "ramie_field"]:
			_assert_true(not bool(demo.call("_can_place", Vector2i(6, 6), b_id)["ok"]), "自由建造仍须遵守 %s 的选址条件" % b_id)
		else:
			var anchor := Vector2i.ONE * (9 - int(specs[b_id].get("width", 1)))
			_assert_true(bool(demo.call("_can_place", anchor, b_id)["ok"]), "自由建造可放置 %s" % b_id)
	var field := Vector2i(0, 5)
	for crop in ["wheat_field", "cotton_field", "ramie_field"]:
		demo.call("_build_at", field, "grain_field")
		demo.set("selected_build_id", crop)
		demo.call("_on_cell_clicked", field)
		_assert_true(demo.get("occupied")[field].id == crop and not demo.call("_can_place", field, crop).ok, "点击普通田地改种且不能叠种 " + crop)
		demo.call("_demolish_at", field)
	_assert_true(bool(demo.call("_build_at", home, "jacquard_loom")), "提花坊可在第一幕直接放置于空地")
	_assert_true(bool(demo.call("_build_at", other, "loom")), "赤字时也可免费建造织作坊")
	_assert_true(not demo.call("_upgrade_to_jacquard", other), "施工期间不可重复升级")
	demo.call("_process_construction", demo.call("_year_seconds"))
	_assert_true(bool(demo.call("_upgrade_to_jacquard", other)), "自由建造可免费升级已有织作坊")
	_assert_true(not bool(demo.call("_can_place", home, "residence")["ok"]) and not bool(demo.call("_can_place", Vector2i(8, 8), "temple")["ok"]), "自由建造遵守占地和地图边界")
	btn.button_pressed = false
	_assert_true(not bool(demo.call("_can_place", Vector2i(5, 5), "silk_wash")["ok"]), "关闭自由建造恢复阶段门槛")
	demo.call("_demolish_at", home)
	demo.call("_demolish_at", other)
	_assert_true(is_equal_approx(float(demo.get("silver")), -5.0), "自由建造与拆除不会扣银或凭空返还银两")
	demo.set("silver", 80.0)
	categories["livelihood"].pressed.emit()
