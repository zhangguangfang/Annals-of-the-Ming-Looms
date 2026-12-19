extends Control

signal closed

var game
var ledger
var body := VBoxContainer.new()
var nav := HBoxContainer.new()
var tip: Label
var tab := 0
var confirming: Dictionary = {}
var was_paused := false
var scroll := ScrollContainer.new()
const TABS := ["本季收支", "排产调度", "工坊与行情", "交付账簿"]


func setup(host) -> void:
	game = host
	ledger = game.economy
	name = "经营总览"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("112720ac")
	add_child(bg)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -525
	panel.offset_right = 525
	panel.offset_top = -330
	panel.offset_bottom = 330
	panel.add_theme_stylebox_override("panel", game._style_box(game.COL_PAPER, game.COL_GOLD, 2, 10, 26, 20, true))
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 12)
	box.add_child(title)
	title.add_child(game._make_seal("松\n汀", game.COL_CINNABAR, Vector2(36, 46), 15))
	_label(title, "织造局经营总览", 25, game.COL_TEAL)
	tip = _label(title, "", 14)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_button(title, "返回沙盘  Esc", close)
	box.add_child(nav)
	nav.add_theme_constant_override("separation", 8)
	for i in TABS.size():
		_button(nav, TABS[i], show_tab.bind(i)).size_flags_horizontal = SIZE_EXPAND_FILL
	box.add_child(HSeparator.new())
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	hide()


func _label(parent, message: String, px := 16, ink := Color("47372d")) -> Label:
	var lbl := Label.new()
	lbl.text = message
	lbl.size_flags_horizontal = SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", px)
	lbl.add_theme_color_override("font_color", ink)
	parent.add_child(lbl)
	return lbl


func _button(parent, caption: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(96, 38)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_stylebox_override("normal", game._style_box(game.COL_PAPER_DEEP, game.COL_BORDER, 1, 6, 12, 6))
	b.add_theme_stylebox_override("hover", game._style_box(game.COL_IVORY, game.COL_GOLD, 1, 6, 12, 6))
	b.add_theme_stylebox_override("pressed", game._style_box(game.COL_TEAL, game.COL_TEAL, 1, 6, 12, 6))
	b.add_theme_color_override("font_color", game.COL_INK)
	b.add_theme_color_override("font_hover_color", game.COL_TEAL)
	b.add_theme_color_override("font_pressed_color", game.COL_IVORY)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _card(parent, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", game._style_box(Color("f1e8d2"), Color("d2bd93"), 1, 7, 15, 11))
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	_label(col, title, 19, game.COL_TEAL)
	return col


func open() -> void:
	if visible or game._modal_blocking() or game.game_over:
		return
	was_paused = game.paused
	game.paused = true
	show()
	if game.sound != null:
		game.sound.play("open")
	show_tab(0)


func close() -> void:
	var was_visible := visible
	hide()
	confirming = {}
	game.paused = was_paused
	game._refresh_all_ui()
	if was_visible:
		if game.sound != null:
			game.sound.play("confirm", 0.9)
		closed.emit()


func show_tab(i: int) -> void:
	tab = i
	confirming = {}
	scroll.scroll_vertical = 0
	_render()


func _render() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	for i in nav.get_child_count():
		var active := i == tab
		var b := nav.get_child(i)
		b.add_theme_stylebox_override("normal", game._style_box(game.COL_TEAL if active else game.COL_PAPER_DEEP, game.COL_GOLD if active else game.COL_BORDER, 1, 6, 12, 6))
		b.add_theme_stylebox_override("hover", game._style_box(game.COL_TEAL if active else game.COL_IVORY, game.COL_GOLD, 1, 6, 12, 6))
		b.add_theme_color_override("font_color", game.COL_IVORY if active else game.COL_INK)
		b.add_theme_color_override("font_hover_color", game.COL_IVORY if active else game.COL_TEAL)
	tip.text = "第 %d 季   ·   库银 %d 两   ·   查账暂停中" % [game.season_count, roundi(game.silver)]
	if game.prologue != null and game.prologue.has_method("panel_hint"):
		var hint := String(game.prologue.panel_hint())
		if not hint.is_empty():
			tip.text += "   ·   " + hint
	match tab:
		0: _overview()
		1: _queue()
		2: _shops()
		3:
			_delivery_ledger()


func _delivery_ledger() -> void:
	_label(body, "分时代独立汇总（纯统计不重复扣银/扣考成）· 现金毛利按实收减补购、赶工及违约金计算。", 14)
	var era_row := HBoxContainer.new()
	era_row.add_theme_constant_override("separation", 10)
	body.add_child(era_row)
	var era_titles := ["永乐 · 礼乐初定", "弘治 · 务本崇俭", "万历 · 礼奢宁俭"]
	var founding: Dictionary = ledger.has_founding_workshops()
	var founding_count := int(founding.farm) + int(founding.mill) + int(founding.loom) + int(founding.tailor)
	var hongzhi_stat: Dictionary = ledger.era_stats[1]
	for i in 3:
		var stat: Dictionary = ledger.era_stats[i]
		var is_cur := i == int(game.era_index)
		var card := _card(era_row, era_titles[i] + (" 〔当前〕" if is_cur else ""))
		if is_cur:
			var panel := card.get_parent() as PanelContainer
			panel.add_theme_stylebox_override("panel", game._style_box(Color("f5eedc"), game.COL_GOLD, 2, 7, 15, 11))
		_label(card, "官单 %d  ·  民单 %d  ·  撤单 %d" % [int(stat.court_delivered), int(stat.civilian_sold), int(stat.cancelled)], 15).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var avg_q: int = ledger.era_avg_quality(i)
		_label(card, "累计毛利 %+d 两  ·  均/高品 %d/%d" % [int(stat.profit), avg_q, int(stat.best_quality)], 15, game.COL_CINNABAR if int(stat.profit) < 0 else game.COL_TEAL).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		match i:
			0:
				var f_lbl := "四坊齐备（农/磨/织/绣）" if founding_count == 4 else "复工进度 %d/4（农·磨·织·绣）" % founding_count
				_label(card, f_lbl, 14).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			1:
				_label(card, "节材优作 %d 单  ·  贵料 %d 单" % [int(stat.thrift), int(stat.waste)], 14, game.COL_CINNABAR if int(stat.waste) >= 2 else game.COL_INK).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_label(card, "考核批注：%s" % String(stat.audit_note), 13).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			2:
				_label(card, "高价民单 %d 单（≥45 两）" % int(stat.luxury_sold), 14).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				_label(card, "织金锦 %d · 金线 %d  ｜  前朝节材 %d / 贵料 %d" % [int(game.inv.get("gold_brocade", 0)), int(game.inv.get("gold_thread", 0)), int(hongzhi_stat.thrift), int(hongzhi_stat.waste)], 13).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(body, "最近 50 批交付与撤单明细", 17, game.COL_TEAL)
	if ledger.orders.is_empty():
		_label(body, "尚无正式订单结算。请从布料敕令、成衣敕令或民单定样排产。")
	for entry in ledger.orders:
		_label(body, entry)


func _overview() -> void:
	var grain: Dictionary = ledger.grain_forecast()
	var rows: Array = ledger.forecast()
	var balance := 0
	var pending := 0
	var warnings: Array[String] = []
	for value in ledger.entries.values():
		balance += roundi(value)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var job: Dictionary = game.production_queue[i]
		if row.eta > row.due:
			warnings.append(job.order.title + " · " + ledger.timing(row))
		elif row.eta <= game.SEASON_SECONDS - game.season_timer:
			pending += ledger.revenue(job)
	var wage := int(game.artisans) * 2
	var net := balance + pending - wage
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	body.add_child(top)
	var cash := _card(top, "预计本季净收支   %+d 两" % net)
	_label(cash, "已记 %+d  ·  待收 %d  ·  待发俸银 %d" % [balance,pending,wage], 15)
	_label(cash, "季末预计库银 %d 两" % (roundi(game.silver)+pending-wage))
	var keep := "12 季以上" if grain.short == 0 else "%d 季" % maxi(0, grain.short - 1)
	var food := _card(top, "存粮 %d 份   ·   季耗 %d   ·   可维持 %s" % [game.grain, game._season_grain_need(), keep])
	_label(food, "下一季结后预计余粮 %d 份" % grain.first)
	var deficit: float = float(game._estimated_season_grain_prod()) - game._season_grain_need()
	_label(food, "常态每季净产 %+.1f 份" % deficit, 16, game.COL_CINNABAR if deficit < 0 else game.COL_TEAL)
	var self_cost := _food_cost_per_unit()
	if self_cost > 0.0:
		_label(food, "自产约 %.2f 两/份  ·  市购 %d 两/份" % [self_cost, ledger.price("grain")], 14)
	var staff := _card(top, "在籍 %d / %d   ·   闲置 %d" % [game.artisans,game.artisan_capacity,game._recalc_assigned_artisans()])
	var counts := workshop_counts()
	_label(staff, "生产建筑开工率 %s" % counts)
	_label(staff, "在制 %d 批   ·   预计误期 %d 批" % [rows.size(),warnings.size()])
	if grain.short > 0:
		warnings.push_front("预计第 %d 次季结缺粮，建议先补粮或增设田磨。" % grain.short)
	elif deficit < 0:
		warnings.push_front("现有人手下粮食长期亏空，未来 12 季储粮尚足。")
	if warnings.is_empty():
		warnings.append("按当前人手与产速，未来 12 季粮食够用，未发现排产误期。")
	for w in warnings:
		_label(body, w, 16, game.COL_CINNABAR if grain.short or deficit < 0 or "延期" in w or "停工" in w else game.COL_TEAL)
	var books := HBoxContainer.new()
	books.add_theme_constant_override("separation", 10)
	body.add_child(books)
	for sign_value in [1,-1]:
		var col := _card(books, ("收入" if sign_value == 1 else "支出") + "   ·   本季实记 / 上季（两）")
		var keys: Dictionary = ledger.previous.duplicate()
		keys.merge(ledger.entries, true)
		var totals := [0,0]
		for key in keys:
			var now := maxi(0, sign_value * int(ledger.entries.get(key,0)))
			var old := maxi(0, sign_value * int(ledger.previous.get(key,0)))
			if now + old > 0:
				_label(col, "%s      %d  /  %d" % [key, now, old])
			totals[0] += now
			totals[1] += old
		_label(col,"合计      %d  /  %d" % totals,17,game.COL_TEAL)
	_label(body,"预测按当前人手、产速与考成估算，待收只含本季预计按时交付的订单。未计未来招工、事件及新增交易。",14)


func _queue() -> void:
	_label(body,"同坊依序开工，不同作坊可同时生产。置顶会抢先使用同类作坊，原单进度保留。",16)
	var rows: Array = ledger.forecast()
	if rows.is_empty():
		_label(body, "当前没有排产。打开敕令或民单，定样后确认扣料即可。")
	for i in rows.size():
		var job: Dictionary = game.production_queue[i]
		var col := _card(body,"%d   %s   ·   %s" % [i+1,job.order.title,game._job_status(job)])
		_label(col,ledger.timing(rows[i]) + "   ·   剩余 %d 秒" % ceili(rows[i].due),16, game.COL_CINNABAR if rows[i].eta > rows[i].due else game.COL_TEAL)
		_label(col,"实付 %d 两   ·   全外购需 %d 两   ·   预计现金毛利 %+d 两" % [job.cost,job.full_cost,ledger.revenue(job)-job.cost])
		var bar := HBoxContainer.new()
		col.add_child(bar)
		if is_same(confirming,job):
			var back: Dictionary = ledger.returns_for(job)
			var terms := "官单仍须按期重排" if job.result.is_court else "解除民单赔付 %d 两" % ceili(float(job.order.get("penalty_silver",10))*0.5)
			var desc := _label(col,"返还同款布 %d 匹，原料 %s。%s。" % [back.cloth,game._materials_text(back.items),terms])
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_button(bar,"确认撤单",func(): ledger.cancel(job); show_tab(1))
			_button(bar,"继续生产",show_tab.bind(1))
		else:
			if i > 0:
				_button(bar,"置顶",func(): ledger.prioritize(job); show_tab(1))
			_button(bar,"撤单试算",func(): confirming = job; _render())
	_label(body,"撤单按剩余工时比例返还 80% 未用工料，各项向下取整。补购和赶工不退银，逾期自动停产不返料。",14)


func workshop_counts() -> String:
	var active := 0
	var total := 0
	for cell in game.occupied:
		var rec: Dictionary = game.occupied[cell]
		if rec.origin == cell and game.building_specs_by_id.get(rec.id,{}).get("cycle",0) > 0:
			total += 1
			if rec.active:
				active += 1
	return "%d%%（%d/%d 已配工）" % [roundi(100.0*active/total),active,total] if total else "暂无作坊"


func _food_cost_per_unit() -> float:
	var prod := float(game._estimated_season_grain_prod())
	if prod <= 0.0:
		return -1.0
	var wage := 0.0
	for cell in game.occupied:
		var rec: Dictionary = game.occupied[cell]
		if cell != rec.origin or not rec.get("active", false) or rec.id not in ["grain_field","wheat_field","mill"]:
			continue
		wage += 2.0 * float(game.building_specs_by_id[rec.id].workers)
	return wage / prod


func _shops() -> void:
	var prices := _card(body,"市集单价 · 两 / 份")
	var parts := PackedStringArray()
	for key in ledger.BASE:
		parts.append("%s %d" % [game.RES_NAMES[key] if key != "grain" else "口粮", ledger.price(key)])
	_label(prices,"    ｜    ".join(parts))
	_label(prices,"每季按采购量和本地产出调价。时兴染色另计。下列自产成本按正常运转的直接工钱估算，不含上游原料。",14)
	var self_cost := _food_cost_per_unit()
	if self_cost > 0.0:
		_label(prices,"当前口粮自产约 %.2f 两/份（田磨直接工钱） · 市购 %d 两/份" % [self_cost, ledger.price("grain")],16,game.COL_TEAL)
	for cell in game.occupied:
		var rec: Dictionary = game.occupied[cell]
		if cell != rec.origin:
			continue
		var spec: Dictionary = game.building_specs_by_id.get(rec.id,{})
		if spec.get("cycle",0) <= 0:
			continue
		var speed := float(game._shop_speed(rec.id, game._has_water_bonus(cell), cell))
		var reason := _reason(rec)
		var cost: float = 2.0 * spec.workers * spec.cycle / (game.SEASON_SECONDS * speed)
		var info := "效率 %d%%   ·   每轮 %.1f 秒   ·   工钱 %.2f 两/轮" % [roundi(speed*100),spec.cycle/speed,cost]
		if reason.begins_with("缺"):
			info = "效率 0%   ·   等待复工"
		_label(body,"%s (%d,%d)     %s     %s" % [spec.label,cell.x+1,cell.y+1,info,reason],16, game.COL_CINNABAR if reason.begins_with("缺") else game.COL_INK)


func _reason(rec: Dictionary) -> String:
	if not rec.active:
		return "缺工匠"
	for job in game.production_queue:
		if job.stages[0].shop == rec.id:
			return "订单生产"
	var inv: Dictionary = game.inv
	match rec.id:
		"mill":
			if inv.raw_grain < 2: return "缺原粮"
		"silk_wash":
			if inv.silkworm < 1: return "缺蚕茧"
		"dye_workshop":
			if inv.plain_cloth == 0 and inv.plant_dye >= 3: return "缺素布，染料已满"
		"loom":
			if inv.cotton + inv.ramie == 0 and (game.current_phase < 3 or inv.raw_silk * inv.plant_dye == 0): return "缺棉麻或丝染料"
		"embroidery_tailor","jacquard_loom":
			if game.current_phase < 3: return "缺三阶工艺，可接订单"
			if inv.raw_silk < (2 if rec.id == "jacquard_loom" else 1): return "缺生丝"
			if inv.plant_dye == 0: return "缺染料"
	return "日常生产"
