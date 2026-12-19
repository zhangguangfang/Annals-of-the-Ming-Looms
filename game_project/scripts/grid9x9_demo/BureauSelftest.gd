extends SceneTree

var game
var bureau
var failed := false
var clock := 0.0


func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		printerr("[FAIL] ", label)
	else:
		print("[PASS] ", label)


func readable_buttons(host: Control) -> bool:
	var buttons := host.find_children("*", "Button", true, false)
	for btn: Button in buttons:
		for state in ["normal", "hover", "pressed", "disabled"]:
			var bg := btn.get_theme_stylebox(state) as StyleBoxFlat
			if bg == null:
				return false
			var key := "font_color" if state == "normal" else "font_%s_color" % state
			var fg := btn.get_theme_color(key)
			var ink := fg.srgb_to_linear().get_luminance()
			var paper := bg.bg_color.srgb_to_linear().get_luminance()
			if (maxf(ink, paper) + 0.05) / (minf(ink, paper) + 0.05) < 4.5:
				return false
	return not buttons.is_empty()


func snap(tag: String) -> void:
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless" and OS.get_environment("MING_BUREAU_SHOTS") != "":
		var dir := OS.get_environment("MING_BUREAU_SHOTS")
		DirAccess.make_dir_recursive_absolute(dir)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(dir + "/" + tag + ".png")


func click_control(control: Control) -> bool:
	var center := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	root.push_input(motion, true)
	if root.gui_get_hovered_control() != control:
		return false
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = center
		event.global_position = center
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	return true


func press(host, caption: String) -> bool:
	for b in host.find_children("*", "Button", true, false):
		if b.text == caption and b.is_visible_in_tree():
			b.pressed.emit()
			return true
	return false


func press_starts(host, prefix: String) -> bool:
	for b in host.find_children("*", "Button", true, false):
		if String(b.text).begins_with(prefix) and b.is_visible_in_tree() and not b.disabled:
			b.pressed.emit()
			return true
	return false


func send_key(keycode: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.pressed = true
	game._unhandled_input(ev)


func _initialize() -> void:
	call_deferred("run")


func check_film(era: int, skip: bool) -> void:
	var film = game.era_film
	check(film != null and film.chapter == era - 1, "进入元年播放对应短卷")
	if film == null:
		return
	var food: float = game.grain
	var deadline: float = game.court_remaining
	game._process(10.0)
	film._process(1.0)
	check(game.paused and game.era_elapsed == 0 and game.grain == food and game.court_remaining == deadline, "短卷期间时间、粮食与交期冻结")
	check(game.sound.music_era == era and game.sound.film_music != null and game.sound.film_music.playing and game.sound.night_player.volume_linear == 0 and not game.sound.play("confirm"), "短卷只播放本朝配乐")
	if skip:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		root.push_input(click, true)
		film._process(0.2)
	else:
		film._process(3.7)
		check(game.era_film == film, "短卷未被经营倍速加快")
		film._process(0.11)
	check(game.era_film == null and game.sound.film_music == null and game.paused and game.modal_host.visible, "观毕或跳过后仍需领命")


func run() -> void:
	game = load("res://scenes/Grid9x9Demo.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.compendium.set_storage_path("user://ming_compendium_bureau_selftest.json")
	game.compendium.clear_all(true)
	bureau = game.bureau
	clock = game.court_remaining
	check(bureau != null and not game.drawer_open and game.drawer_tab_btns.size() == 6, "侧栏默认收起，含仓市/财政/排产/民单/匠人/时代六页")
	check(not bureau.strip.visible and not game.map_toolbar.visible, "序章期间隐藏预警与地图工具")
	await snap("00_prologue")
	game.prologue.skip.pressed.emit()
	await snap("01_main_collapsed")
	await process_frame
	check(game.map_toolbar.visible and bureau.layers.buttons.size() == 5, "出师后显示五类地图模式")
	var book: Button = bureau.archive_button
	var build_rect: Rect2 = game.build_launcher.get_global_rect()
	check(book.is_visible_in_tree() and book.global_position.x == build_rect.position.x and book.global_position.y > build_rect.end.y, "百科典藏位于建造正下方并左对齐")
	book.mouse_entered.emit()
	await create_timer(0.25).timeout
	check(bureau.archive_paper.position.x == 0 and book.size.x == build_rect.size.x, "悬停展开百科典藏纸框，整条可点击")
	book.mouse_exited.emit()
	await create_timer(0.2).timeout
	check(book.size.x == book.size.y and bureau.archive_paper.position.x == -bureau.archive_paper.size.x, "移出后收起典藏文字和点击区域")
	var modes: Array = bureau.layers.buttons
	var last_rect: Rect2 = modes.back().get_global_rect()
	var margin: Vector2 = game.hud_root.size - last_rect.end
	check(margin.x >= 0 and margin.x < 32 and margin.y >= 0 and margin.y < 32, "地图按钮靠右下角排列")
	check(modes.all(func(b): return b.text.is_empty() and b.get_child(0) is TextureRect and b.get_child(0).texture != null), "五个模式按钮仅使用图标")
	check(modes[0].get_child(0).texture.atlas.resource_path.ends_with("/map.png") and modes[0].button_pressed, "正常模式默认选中地图图标")
	check(not bureau.strip.visible and not bureau.alert.visible, "无危机时隐藏顶部预警栏")
	check(game.sound.streams_loaded >= 2 and game.sound.day_player.stream != null and game.sound.night_player.stream != null, "昼夜音轨已加载")
	game.sound.set_manual_night(1.0)
	check(game.sound.night_player.volume_db > game.sound.day_player.volume_db, "夜间音景切到夜曲")
	game.sound.set_manual_night(0.0)
	check(game.sound.day_player.volume_db > game.sound.night_player.volume_db, "白昼音景切回日曲")
	check(game.sound.play("confirm") and game.sound.last_sfx == "confirm", "确认音效可播放")
	game.sound.toggle_mute()
	check(not game.sound.play("confirm"), "静音后停止音效")
	game.sound.toggle_mute()

	# 侧栏六页签
	game.drawer_tab_btns["warehouse"].pressed.emit()
	check(game.drawer_open and game.tab_warehouse.visible and game.market_grain_btn.is_visible_in_tree(), "仓市页：展开侧栏并显示应急采买")
	game.drawer_tab_btns["finance"].pressed.emit()
	await process_frame
	check(bureau.panels["finance"].visible and game.street.button.is_visible_in_tree(), "财政页显示本季收支，阶段牌可打开经营总览")
	var finance_text := ""
	for lbl in bureau.lists["finance"].find_children("*", "Label", true, false):
		finance_text += lbl.text + "\n"
	check("库银" in bureau.panels["finance"].get_child(0).text and ("下次发薪" in finance_text or "本季净额" in finance_text or finance_text.strip_edges().is_empty()), "财政页写明库银与发薪/净额")
	await snap("02_sidebar_finance")
	game.drawer_tab_btns["queue"].pressed.emit()
	await process_frame
	check(bureau.panels["queue"].visible and "在制" in bureau.panels["queue"].get_child(0).text, "排产页：显示在制队列")
	game.drawer_tab_btns["civilian"].pressed.emit()
	check(game.tab_civilian.visible, "民单页：切回民间订单")
	game.drawer_tab_btns["workers"].pressed.emit()
	await process_frame
	check(bureau.panels["workers"].visible and "在籍" in bureau.panels["workers"].get_child(0).text, "匠人页：显示在籍、空闲与征调")
	var worker_entries := {}
	for b in bureau.panels["workers"].find_children("*", "Button", true, false):
		worker_entries[b.text] = true
	check(worker_entries.has("名匠列传") and worker_entries.has("衣冠图鉴"), "匠人页接入衣冠图鉴与名匠列传入口")
	game.drawer_tab_btns["goals"].pressed.emit()
	var has_history_entry := false
	for b in game.tab_goals.find_children("*", "Button", true, false):
		if b.text == "历史事件":
			has_history_entry = true
	check(game.tab_goals.visible and has_history_entry, "时代页：时代目标与历史事件入口")

	# 建造四座作坊，铜钱充足
	game.silver = 500.0
	game.artisans = 3
	game.artisan_capacity = 5
	game._build_at(Vector2i(3, 4), "plain_canal")
	game._process_construction(game._year_seconds())
	for item in [[2, "grain_field"], [3, "mill"], [4, "loom"], [5, "embroidery_tailor"]]:
		game._build_at(Vector2i(item[0], 3), item[1])
	game._process_construction(game._year_seconds())
	bureau.summarize()
	check(bureau.strip.get_children() == [bureau.alert], "建成生产建筑后顶部仅保留预警控件")
	game.drawer_tab_btns["workers"].pressed.emit()
	await process_frame
	check(bureau.lists["workers"].get_child_count() >= 5, "匠人页列出各作坊用工")
	await snap("03_sidebar_workers_priority")

	# 优先派工
	var mill_cell := Vector2i(3, 3)
	var loom_cell := Vector2i(4, 3)
	game.artisans = 2
	bureau._prioritize(loom_cell)
	check(game.staff_first == loom_cell and bool(game.occupied[loom_cell].active) and not bool(game.occupied[mill_cell].active), "优先派工可抢占其他作坊工匠")
	check(bureau.layers.mode == 3, "优先派工自动切到人口模式查看分配")
	bureau._prioritize(loom_cell)
	check(game.staff_first == game.OUTSIDE and bool(game.occupied[mill_cell].active), "再次点击恢复自动排班")
	await snap("03b_staffing")
	var mill_point: Vector2 = bureau.layers.staffing_tags[mill_cell].get_center()
	var loom_point: Vector2 = bureau.layers.staffing_tags[loom_cell].get_center()
	game._handle_world_click(loom_point, false)
	check(not game.inspector.visible and not game.occupied[loom_cell].active, "劳动力视图不弹出详情，无空闲匠人时不抢工")
	game._handle_world_click(mill_point, true)
	check(not game.occupied[mill_cell].active and game._recalc_assigned_artisans() == 1, "右键撤回一名匠人且保留建筑")
	game._handle_world_click(loom_point, false)
	game._recalc_building_staffing()
	check(game.occupied[loom_cell].active and not game.occupied[mill_cell].active and game.assigned_artisans == 2, "左键增派一人，重排后保留手动调配")
	for cell in [mill_cell, loom_cell]:
		bureau._prioritize(cell)
		bureau._prioritize(cell)
	game.artisans = 3
	game._recalc_building_staffing()
	bureau.layers.select(0)

	# 警报：缺粮 / 欠薪 / 敕令临期 / 停工
	game.grain = 0.0
	game.artisans = 5
	game.artisan_capacity = 5
	game.season_timer = game.SEASON_SECONDS - 1.0
	bureau.summarize()
	check(bureau.alert.visible and bureau.alert.text.begins_with("口粮缺") and bureau.alert_tab == "warehouse", "缺粮预警指向仓市")
	await snap("02b_alert_grain")
	game.grain = 30.0
	game.artisans = 3
	game.silver = 0.0
	bureau.summarize()
	check(bureau.alert.visible and "库银不足发薪" in bureau.alert.text and bureau.alert_tab == "finance", "欠薪预警指向财政")
	game.silver = 500.0
	game.season_timer = 0.0
	game.court_remaining = 25.0
	bureau.summarize()
	check(bureau.alert.visible and "敕令临期" in bureau.alert.text and bureau.alert_tab == "queue", "敕令临期预警指向排产")
	game.court_remaining = clock
	bureau.summarize()
	check(not bureau.alert.visible, "无预警时隐藏警报条")
	var fake := {"order": {"title": "停工演武"}, "stages": [{"shop": "embroidery_tailor", "qty": 1, "seconds": 8.0}], "elapsed": 0.0, "result": {"is_fabric_order": false}, "qty": 1, "cost": 0}
	game.production_queue.append(fake)
	bureau.summarize()
	check(bureau.alert.visible and "停工" in bureau.alert.text and bureau.alert_tab == "workers", "停工预警指向匠人")
	game.production_queue.clear()

	# 真实排产并交付一单官造布料，验证顶部进度、历史事件与图鉴
	game.current_phase = 3
	game.base_quality = 85.0
	game._add_fabric_stock(game.court_fabric_order.req_fabric_spec, 5, 72)
	game.inv.raw_silk = 4
	game.inv.plant_dye = 5
	game._open_court_fabric_desk()
	game.desk_modal.apply_fabric_spec(game.court_fabric_order.req_fabric_spec)
	game.desk_modal._submit_btn.pressed.emit()
	check(press(game.modal_host.get_child(-1), "确认扣料并排产"), "官造布料可确认排产")
	bureau.summarize()
	check(game.production_queue.size() == 1 and bureau.strip.get_children() == [bureau.alert], "排产后不再显示顶部生产进度")
	game.drawer_tab_btns["queue"].pressed.emit()
	await snap("04_sidebar_queue")
	check(bureau.panels["queue"].get_child(0).text.begins_with("在制 1 批"), "侧栏排产页显示在制批次")
	for i in 200:
		if game.production_queue.is_empty():
			break
		game._process_production(1.0)
	check(game.court_fabric_done and bureau.history.any(func(h): return String(h.title).contains("官造布料")), "交付官造布料写入历史事件")
	check(bureau.history.any(func(h): return String(h.title).contains("永乐七年")), "开局即收录纪事开篇")

	# 地图模式
	game.paused = false
	game._refresh_drawer_tabs()
	modes[1].pressed.emit()
	await process_frame
	bureau.layers._process(0.0)
	var label_hidden := not (game.occupied[Vector2i(2, 3)].label_node as Label3D).visible
	check(bureau.layers.mode == 1 and bureau.layers.visible and label_hidden, "生产模式遮挡三维标签并可绘制")
	await snap("05_map_production")
	modes[2].pressed.emit()
	game.occupied[Vector2i(2, 2)] = {"id": "plain_canal", "origin": Vector2i(2, 2)}
	bureau.layers._process(0.0)
	await process_frame
	await process_frame
	check(("受益 2 处" in bureau.layers.legend.text), "水利模式标出受益的田地与临河磨坊")
	await snap("06_map_water")
	game.occupied.erase(Vector2i(2, 2))
	modes[3].pressed.emit()
	await process_frame
	check(("派工" in bureau.layers.legend.text) and ("在岗" in bureau.layers.legend.text), "人口模式图例标明派工与在岗")
	await snap("07_map_population")
	modes[4].pressed.emit()
	await process_frame
	check(("点击顾客或气泡查看订单" in bureau.layers.legend.text) and ("成交" in bureau.layers.legend.text), "商业模式提示点击顾客或气泡")
	await snap("08_map_commerce")
	check(modes[4].button_pressed and modes[4].get_global_rect() == last_rect, "切换地图模式时高亮跟随，图例不挤动按钮")
	var bubbles: Array = bureau.layers.order_bubbles
	check(not bubbles.is_empty(), "有民单的顾客显示订单气泡")
	if not bubbles.is_empty():
		var bubble = bubbles[0]
		var target: Dictionary = bubble.order
		check(target.audience.any(func(entry): return game.street.ROLES[entry.group] == bubble.customer.role), "气泡显示在匹配客群的居民头顶")
		var customer_pos: Vector2 = game.camera.unproject_position(bubble.customer.to_global(Vector3(0, 2.14, 0)))
		game._handle_world_click(customer_pos, false)
		check(game.desk_modal.visible and game.desk_modal._order.title == target.title and not game.resident_editor.visible and not game.resident_card.visible, "点击顾客直接打开对应民单，不显示改名界面")
		game.desk_modal.hide()
		game.civilian_orders.reverse()
		bubble.pressed.emit()
		check(game.desk_modal.visible and game.desk_modal._order.title == target.title, "民单顺序变化后点击气泡仍打开原订单")
		game.desk_modal.hide()
		game.civilian_orders.reverse()
	send_key(KEY_M)
	await process_frame
	bureau.layers._process(0.0)
	check(bureau.layers.mode == 0 and not bureau.layers.visible and (game.occupied[Vector2i(2, 3)].label_node as Label3D).visible, "M 键回到正常模式并恢复三维标签")
	send_key(KEY_M)
	await process_frame
	check(bureau.layers.mode == 1 and modes[1].button_pressed, "M 键循环切换地图模式并更新高亮")
	modes[0].pressed.emit()

	# 官造成衣交付，自动收入图鉴
	game.current_phase = 3
	game.base_quality = 85.0
	game.artisans = 5
	game.artisan_capacity = 5
	game._recalc_building_staffing()
	game.inv["badge"] = 12
	game.inv["gold_thread"] = 12
	game._add_fabric_stock(game.court_order.req_fabric_spec, 12, 80)
	await process_frame
	game._open_court_desk()
	game.desk_modal._submit_btn.pressed.emit()
	check(press(game.modal_host, "确认扣料并排产"), "官造成衣可确认排产")
	await process_frame
	for i in 300:
		if game.production_queue.is_empty():
			break
		game._process_production(1.0)
	check(game.court_done and game.compendium.entries.size() == 1, "官造成衣交付并自动收入衣冠图鉴")

	# 典藏（第三层）
	book.pressed.emit()
	await process_frame
	check(bureau.archive.visible and game.paused and bureau.index.item_count == game.DESK_SCRIPT.FORMS.size() and bureau.art.texture != null, "衣冠图鉴列出全部服饰并显示图样")
	var collected_idx := -1
	var masked := 0
	for j in bureau._page_forms.size():
		if String(bureau._page_forms[j].id) == "civil_round_collar":
			collected_idx = j
			continue
		bureau._read_entry(j)
		var shade: TextureRect = bureau.locked_garment
		if shade.is_visible_in_tree() and shade.texture != null and shade.texture.get_size() == bureau.art.texture.get_size() and shade.self_modulate == Color(0, 0, 0, 0.72):
			masked += 1
	check(masked == bureau._page_forms.size() - 1, "所有未收录服饰均叠加同尺寸的半透明黑色轮廓")
	bureau.index.select(collected_idx)
	bureau._read_entry(collected_idx)
	check(not bureau.locked_garment.visible, "切回已收录服饰时恢复原色")
	check(collected_idx >= 0 and bureau.detail.text.contains("材质") and bureau.detail.text.contains("累计"), "图鉴藏品展示五维物料与成交记录")
	check(bureau.title.text.contains("圆领补服") and "永乐" in bureau.detail.text, "图鉴藏品记录形制与年代")
	bureau.rename_input.text = "御赐孔雀圆领袍"
	check(press(bureau.archive_controls, "保存名") and String(game.compendium.find_entry_for_form("civil_round_collar").get("custom_name", "")) == "御赐孔雀圆领袍", "图鉴藏品可改名并保存")
	check(bureau.index.get_item_text(collected_idx).contains("御赐孔雀圆领袍"), "改名后图鉴列表同步")
	check(press(bureau.archive_controls, "恢复原名") and not bureau.index.get_item_text(collected_idx).contains("御赐孔雀圆领袍"), "图鉴藏品可恢复原名")
	bureau._set_compendium_filter("official")
	check(bureau._page_forms.size() == 4, "图鉴可按官服筛选")
	bureau._set_compendium_filter("all")
	await snap("09_archive_costume")
	bureau.open_archive(1)
	bureau.open_archive(2)
	bureau.open_archive(0)
	check(is_instance_valid(bureau.rename_input) and bureau.rename_input.is_inside_tree(), "往返切换典藏页签后改名输入框不被误释放")
	bureau.open_archive(1)
	await process_frame
	check(bureau.index.item_count == 4 and bureau.title.text.length() > 0, "名匠列传列出四位在册名匠")
	check(bureau.detail.text.contains("专长") and bureau.detail.text.contains("名匠加成"), "名匠列传展示专长、技艺与全坊加成")
	bureau.index.select(1)
	bureau._read_entry(1)
	var weaving: Dictionary = game.masters.get_master("master_weaving")
	var silver_before: float = game.silver
	check(press_starts(bureau.archive_controls, "培养"), "名匠列传提供培养按钮")
	check(int(weaving.skill_level) == 2 and is_equal_approx(game.silver, silver_before - 16.0) and is_equal_approx(float(game.economy.entries.get("名匠培养", 0.0)), -16.0), "培养名匠扣银升阶并记入经营账簿")
	check(press_starts(bureau.archive_controls, "授职"), "名匠列传提供授职按钮")
	check(String(weaving.chief_post) == "weaving_chief" and game.masters.silk_save_chance() > 0.0 and game.masters.summary_line().contains("丝料节耗"), "授职织造匠首后节耗加成生效")
	check(press_starts(bureau.archive_controls, "卸任") and String(weaving.chief_post).is_empty(), "可卸任匠首")
	check(press_starts(bureau.archive_controls, "择徒"), "名匠列传提供择徒按钮")
	check(not String(weaving.apprentice_resident_id).is_empty() and int(weaving.apprentice_progress) >= 20, "择徒后建立师徒关系")
	bureau.index.select(3)
	bureau._read_entry(3)
	check(press_starts(bureau.archive_controls, "授职"), "可授予商行总管")
	var fake_job := {"result": {"is_court": false, "payout": 100.0, "order": {"title": "测试民单"}}, "cost": 0}
	check(String(game.masters.get_master("master_commerce").chief_post) == "commerce_chief" and game.economy.revenue(fake_job) > 100, "商行总管提升民单收益并计入排产预测")
	await snap("10_archive_artisans")
	bureau.open_archive(2)
	await process_frame
	check(bureau.index.item_count == bureau.history.size() and bureau.index.item_count > 1, "历史事件按时间收录多则纪事")
	check(bureau.history_banner.visible and bureau.history_banner.texture != null, "历史事件右侧展示对应插画")
	await snap("11_archive_history")
	bureau._set_history_filter("dossier")
	await process_frame
	check(bureau.index.item_count == 14 and bureau.history_banner.visible and bureau.history_banner.texture != null, "三朝史料收录三幕总览、七则事件与四则过场")
	bureau.index.select(10)
	bureau._read_entry(10)
	check(bureau.detail.text.contains("历史抉择") and bureau.archive_status.text.contains("出处："), "三朝史料展示史料正文、抉择与出处")
	await snap("12_archive_dossier")
	bureau._set_history_filter("log")
	send_key(KEY_ESCAPE)
	check(not bureau.archive.visible and not game.paused, "Esc 收卷并恢复计时")
	check(not bool(game._modal_blocking()), "收卷后恢复地图操作")

	# 关键节点事件弹窗图文与抉择校验
	var hist_before: int = bureau.history.size()
	var silk_before: int = int(game.inv.get("raw_silk", 0))
	game._trigger_curated_era_event("yongle_zhenghe", false)
	await process_frame
	var modal_banners: Array = game.modal_host.find_children("*", "TextureRect", true, false)
	check(game.modal_host.visible and not modal_banners.is_empty() and modal_banners[0].texture != null, "历史事件弹窗显示顶部横幅插画")
	await snap("13_event_modal")
	check(readable_buttons(game.modal_host), "历史抉择按钮常态、悬停、按下与禁用的文字对比度均达到 4.5:1")
	check(press_starts(game.modal_host, "领旨织造彩丝罗"), "历史事件弹窗呈现可选抉择")
	await process_frame
	check(int(game.inv.get("raw_silk", 0)) == silk_before + 2 and bureau.history.size() == hist_before + 1, "事件抉择生效并写入局志纪事")
	check(String(bureau.history[0].get("banner", "")).contains("yongle_zhenghe"), "事件纪事保留对应插画标识")
	game.paused = false

	# 街市名匠光环、动态差事、改名联动与快捷互动
	var weaver_actor = null
	for p in game.residents:
		if String(p.resident_id) == "weaver_0":
			weaver_actor = p
			break
	check(weaver_actor != null and weaver_actor.master_ring != null and weaver_actor.master_ring.visible and weaver_actor.is_master_actor, "在册名匠脚下显示光环标记")
	weaver_actor.active_building_type = "loom"
	weaver_actor._update_stop_activity("loom")
	check(weaver_actor.carrying == "织成布匹" and weaver_actor.cargo_prop.visible and weaver_actor.hover_summary().contains("携织成布匹"), "居民劳作后携带货包并显示实时动态")
	var exp_before := int(game.masters.get_master("master_weaving").get("field_exp", 0))
	weaver_actor._complete_work_cycle()
	check(int(weaver_actor.completed_tasks) == 1 and int(game.masters.get_master("master_weaving").get("field_exp", 0)) == exp_before + 1, "居民完成差事自动累加名匠历练")
	game._open_resident_editor(weaver_actor)
	check(game.resident_master_card.visible and game.resident_master_actions.get_child_count() >= 3, "点击名匠弹出快捷互动卡与列传入口")
	var old_weaver_name := String(weaver_actor.display_name)
	game.resident_name_input.text = "柳巧云"
	check(game._confirm_resident_rename() and String(game.masters.resident_display_name("weaver_0", game.residents)) == "柳巧云", "名匠改名实时同步名匠体系")
	check(press_starts(game.resident_master_actions, "名匠列传") == false, "保存改名后关闭编辑浮层")
	bureau.open_archive_master("weaver_0")
	check(bureau.archive.visible and bureau.page == 1 and bureau.title.text.contains("柳巧云"), "快捷入口直达对应名匠列传并显示新姓名")
	bureau.close_archive()
	weaver_actor.rename(old_weaver_name)
	game._sync_master_visuals()

	# 从永乐末季实走纪年，不能直接调用事件弹窗绕开时钟。
	game.set_process(false)
	game.era_elapsed = game.ERAS[0].duration - 0.1
	game.season_timer = 0.0
	game.court_done = true
	game.speed_seal.pressed.emit()
	game.fast_forward.pressed.emit()
	check(game.time_speed == 50.0 and game.fast_mark.visible and game.fast_forward.get_global_rect().end.x < game.speed_seal.get_global_rect().position.x, "纸笔在印章左侧，点击叠显 50 倍")
	game.fast_forward.pressed.emit()
	check(game.time_speed == 5.0 and not game.fast_mark.visible, "再点纸笔恢复原有五倍速")
	game.fast_forward.pressed.emit()
	game._process(0.004)
	check(game._current_year() == 1425 and game.era_title_lbl.text == "洪熙", "永乐结束后先进入洪熙")
	var old_grain: float = game.grain
	game._process(24.25 * game.INTERLUDE_SECONDS_PER_YEAR / 50.0)
	check(game._current_year() == 1449 and not game.paused and not game.triggered_events.has("interlude_tumu_crisis"), "正统十四年入秋前不触发")
	game._process(2.0)
	check(game.era_index == 0 and game.paused and game.era_title_lbl.text == "正统" and game.calendar_year_lbl.text == "1449年" and game.calendar_season_lbl.text == "秋", "五十倍速跨年停在正统十四年秋")
	game._process(30.0)
	check(game._current_year() == 1449 and game.grain == old_grain, "决议期间不走时、不扣粮")
	await process_frame
	await process_frame
	var choices: Array = game.modal_host.find_children("*", "Button", true, false)
	check(choices.size() == 4 and choices.all(func(b: Button): return b.text.contains("\n") and b.tooltip_text.is_empty()), "土木堡之变四项得失直接显示，悬停不遮挡相邻选项")
	check(root.get_visible_rect().encloses(choices.back().get_global_rect()), "第四项决议完整显示")
	await snap("14_tumu_1449")
	check(press_starts(game.modal_host, "倾局供应朝廷"), "正统年间裁决军衣去向")
	check(not game.paused and game.time_speed == 50.0, "土木堡决议后恢复五十倍速")
	check(bureau.history[0].subtitle.contains("1449年"), "土木堡局志保留事发年份")
	game._process(2.0)
	check_film(1, false)
	check(game.era_index == 1 and game._current_year() == 1488 and press_starts(game.modal_host, "遵旨领命"), "决议后走完过渡才进入弘治元年")
	await process_frame
	check(not game.modal_host.visible and bureau.history.filter(func(rec): return rec.title == "土木堡之变").size() == 1, "弘治开局不再补弹土木堡")
	game.time_speed = 1.0
	game.era_elapsed = 39.9
	game._process(0.2)
	check(game.hongzhi_refugee_triggered and game._current_year() == 1490 and game.modal_host.visible, "弘治三年独立触发松汀水患")
	var before_flood: float = game.era_elapsed
	game._process(0.1)
	check(not game.paused and game.era_elapsed > before_flood, "水患弹窗不暂停")
	await snap("15_hongzhi_1490")
	# 重新开局，走玩家主动换朝入口。
	game.queue_free()
	await process_frame
	game = load("res://scenes/Grid9x9Demo.tscn").instantiate()
	root.add_child(game)
	game.prologue.finish()
	game._ask_next_era()
	game._confirm_next_era()
	check(game._current_year() == 1449 and press_starts(game.modal_host, "优先救济百姓"), "提前换朝也停在土木堡")
	game._process(0.1)
	check_film(1, true)
	check(game.era_index == 1 and press_starts(game.modal_host, "遵旨领命"), "手动快进裁决后进入弘治")
	game._ask_next_era()
	game._confirm_next_era()
	check(game._current_year() == 1537 and game.era_title_lbl.text == "嘉靖" and not game.paused, "飞鱼服之辨发生在嘉靖十六年且不暂停")
	check(press_starts(game.modal_host, "谨守服制"), "嘉靖抉择可在换朝前处理")
	game._process(0.1)
	check(game.era_index == 2 and game._current_year() == 1573, "嘉靖抉择后才进入万历")
	check_film(2, false)
	check(press_starts(game.modal_host, "遵旨领命"), "万历领命后继续经营")
	var saved: Dictionary = game.capture_save_state()
	game._apply_save_state(saved)
	check(game.era_index == 2 and game.era_film == null, "读取万历存档不重播短卷")
	game.queue_free()
	await process_frame
	game = load("res://scenes/Grid9x9Demo.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.compendium.set_storage_path("user://ming_compendium_bureau_selftest.json")
	bureau = game.bureau
	game.fast_forward.pressed.emit()
	check(game.prologue == null and game.time_speed == 50.0, "纸笔直接跳过序章")
	check(game.paused and game.collected_order_notified, "已入鉴圆领补服敕令暂停五十倍速")
	game._open_court_desk()
	var desk = game.desk_modal
	await process_frame
	var help_rect: Rect2 = desk._archive_help.get_global_rect()
	check(desk._archive_help.is_visible_in_tree() and desk._stage_clip.get_global_rect().encloses(help_rect) and help_rect.end.y < desk._seal_panel.get_global_rect().position.y, "绿色问号完整显示在衣样印章上方")
	bureau.compendium_filter = "civilian"
	var collected: Dictionary = game.compendium.find_entry_for_form("civil_round_collar")
	game.compendium.rename_entry(collected.key, "御赐孔雀圆领袍")
	await snap("16_garment_help")
	check(click_control(desk._archive_help), "鼠标点击命中绿色问号，未被预览层遮挡")
	await snap("17_garment_archive")
	check(bureau.archive.visible and not desk.visible and bureau.title.text == "御赐孔雀圆领袍", "穿过分类筛选直达已改名的对应衣样")
	var escape := InputEventKey.new()
	escape.pressed = true
	escape.keycode = KEY_ESCAPE
	game._unhandled_input(escape)
	check(desk.visible and not bureau.archive.visible and game.paused, "Esc 返回制衣并保留原暂停状态")
	desk._select_form(1)
	desk._zoom_btn.pressed.emit()
	var selection: Dictionary = desk._evaluate().sel.duplicate(true)
	desk._archive_help.pressed.emit()
	check(bureau._page_forms[bureau.index.get_selected_items()[0]].id == selection.form, "切换衣样后问号指向当前预览")
	await process_frame
	for btn in bureau.archive.find_children("*", "Button", true, false):
		if btn.text.begins_with("合卷"):
			check(click_control(btn), "鼠标点击合卷按钮")
			break
	check(desk.visible and desk._zoom_mode and desk._evaluate().sel == selection, "关闭典藏保留改样及放大状态")
	desk.hide()
	bureau.open_archive(0)
	bureau.close_archive()
	check(not desk.visible, "独立打开百科后不回制衣")
	game._open_court_fabric_desk()
	check(not desk._archive_help.visible, "纯布料单隐藏衣样问号")
	desk.hide()
	game.fast_forward.pressed.emit()
	game.grain = 0.0
	game.silver = 0.0
	game.court_exam = 0.0
	game.inv.cotton = 0
	game.court_remaining = 0.1
	game.civilian_orders[0].urgent = true
	game.civilian_orders[0].remaining = 0.1
	game.season_timer = game.SEASON_SECONDS - 0.1
	game._process(0.01)
	check(not game.paused and game.era_elapsed > 0, "同一敕令恢复后不重复暂停")
	check(game.grain >= 9999 and game.silver >= 9999 and game.court_exam == 100 and game.inv.cotton >= 999 and game.grain_status == "abundant", "跨季保持粮银、原料与考成充足")
	check(not game.game_over and not game.court_failed and game.civilian_overdue_count == 0, "保护敕令和急单不逾期")
	game._enter_era(1, false)
	check(not game.paused, "未收录的曳撒敕令不暂停")
	game._enter_era(2, false)
	check(game.paused, "新朝再次要求同款衣样时重新暂停一次")
	game.fast_forward.pressed.emit()
	game.fast_forward.pressed.emit()
	game.grain = 15.0
	var remaining: float = game.court_remaining
	game._process(0.1)
	check(game.time_speed == 1.0 and game.grain == 15.0 and game.court_remaining < remaining, "退出快进后恢复正常库存和倒计时")
	game.sound.stop_all()
	await create_timer(0.3).timeout
	game.queue_free()
	await process_frame
	quit(1 if failed else 0)
