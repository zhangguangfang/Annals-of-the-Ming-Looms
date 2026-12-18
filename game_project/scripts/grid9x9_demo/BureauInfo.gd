extends Node

const Layers := preload("res://scripts/grid9x9_demo/CityLayers.gd")
var layers := Layers.new()
var game
var toolbar: VBoxContainer
var strip := HBoxContainer.new()
var progress := Button.new()
var alert := Button.new()
var alert_tab := ""
var panels := {}
var lists := {}
var history: Array[Dictionary] = []
var archive_was_paused := false
var archive := ColorRect.new()
var page := 0
var index := ItemList.new()
var art := TextureRect.new()
var title := Label.new()
var detail := RichTextLabel.new()
var nav: Array[Button] = []
var last_refresh := 0.0
const HISTORY_LIMIT := 80

func _button(parent: Control, caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = caption
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func setup(host, stack: VBoxContainer, bar: VBoxContainer) -> void:
	game = host
	toolbar = bar
	game.hud_root.add_child(layers)
	game.hud_root.move_child(layers, 0)
	layers.setup(host, toolbar)
	_button(toolbar.get_child(0), "典藏", open_archive.bind(0)).tooltip_text = "衣冠图鉴、名匠列传、历史事件"
	game.hud_root.add_child(strip)
	strip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	strip.offset_left = -296
	strip.offset_right = 296
	strip.offset_top = 130
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 6)
	progress.focus_mode = Control.FOCUS_NONE
	progress.custom_minimum_size = Vector2(300, 34)
	progress.pressed.connect(show_tab.bind("queue"))
	progress.add_theme_font_size_override("font_size", 13)
	progress.add_theme_color_override("font_color", game.COL_INK)
	progress.add_theme_stylebox_override("normal", game._style_box(Color("fbf4e4ee"), game.COL_BORDER, 1, 6, 12, 5, true))
	progress.add_theme_stylebox_override("hover", game._style_box(game.COL_TEAL_LIGHT, game.COL_TEAL, 1, 6, 12, 5, true))
	progress.add_theme_stylebox_override("pressed", game._style_box(game.COL_TEAL, game.COL_TEAL, 1, 6, 12, 5, true))
	strip.add_child(progress)
	alert.focus_mode = Control.FOCUS_NONE
	alert.pressed.connect(func(): show_tab(alert_tab))
	alert.add_theme_font_size_override("font_size", 13)
	alert.add_theme_color_override("font_color", game.COL_CINNABAR)
	alert.add_theme_color_override("font_hover_color", game.COL_CINNABAR)
	alert.add_theme_color_override("font_pressed_color", game.COL_CINNABAR)
	alert.add_theme_stylebox_override("normal", game._style_box(Color("f7e4ddf2"), game.COL_CINNABAR, 2, 6, 12, 5, true))
	alert.add_theme_stylebox_override("hover", game._style_box(Color("f2d7cd"), game.COL_CINNABAR, 2, 6, 12, 5, true))
	alert.add_theme_stylebox_override("pressed", game._style_box(Color("ecc6ba"), game.COL_CINNABAR, 2, 6, 12, 5, true))
	alert.visible = false
	strip.add_child(alert)
	strip.visible = false
	toolbar.visible = false
	for key in ["finance", "queue", "workers"]:
		var box := VBoxContainer.new()
		stack.add_child(box)
		box.add_theme_constant_override("separation", 10)
		var heading := Label.new()
		heading.add_theme_color_override("font_color", game.COL_TEAL)
		heading.add_theme_font_size_override("font_size", 17)
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(heading)
		panels[key] = box
		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation", 6)
		box.add_child(rows)
		lists[key] = rows
		if key == "finance":
			box.add_child(game.ledger_btn)
		if key == "workers":
			_button(box, "名匠列传", open_archive.bind(1))
		if key == "queue":
			_button(box, "查看生产地图", layers.select.bind(1))
			_button(box, "排产调度", _dispatch)
	_button(game.tab_goals, "历史事件", open_archive.bind(2))
	_build_archive()

func _dispatch() -> void:
	game.economy_panel.open()
	game.economy_panel.show_tab(1)

func show_tab(key: String) -> void:
	game.active_drawer_tab = key
	game.drawer_open = true
	game._refresh_drawer_tabs()

func refresh_tabs() -> void:
	for key in panels:
		panels[key].visible = key == game.active_drawer_tab
	if game.drawer_open:
		_refresh_details()

func _process(delta: float) -> void:
	if game == null:
		return
	var active: bool = not game.prologue and not game.game_over
	var viewing: bool = game.street != null and game.street.following
	toolbar.visible = active and not viewing
	strip.visible = active and not viewing
	if not active or game.court_order.is_empty():
		return
	last_refresh -= delta
	if last_refresh > 0: return
	last_refresh = 0.2
	summarize()
	if game.drawer_open: _refresh_details()

func record_history(entry_title: String, body: String) -> void:
	history.push_front({"title": entry_title, "body": body})
	if history.size() > HISTORY_LIMIT:
		history.resize(HISTORY_LIMIT)

func summarize() -> void:
	var season := ceili(game.SEASON_SECONDS - game.season_timer)
	var seconds := ceili(game.ERAS[game.era_index].duration - game.era_elapsed)
	var garment := not bool(game.court_done or game.court_failed)
	if garment: seconds = mini(seconds, ceili(game.court_remaining))
	var total: int = game.production_queue.size()
	var status := "暂无排产"
	var stopped := ""
	if total:
		status = "%d 批  ·  %s" % [total, game._job_status(game.production_queue[0])]
		for job in game.production_queue:
			if game._staffed(job.stages[0].shop) == 0:
				stopped = game._shop_name(job.stages[0].shop)
				break
	else:
		var top := -1.0
		var idle := ""
		for cell in game.occupied:
			var rec: Dictionary = game.occupied[cell]
			if cell != rec.origin: continue
			var cycle := float(game.building_specs_by_id.get(rec.id, {}).get("cycle",0))
			if cycle <= 0: continue
			var state := layers.production(rec)
			if state.begins_with("缺") or state.begins_with("待") or state.begins_with("施工"):
				if idle.is_empty(): idle = rec.label + " · " + state
			elif float(rec.progress) / cycle > top:
				top = float(rec.progress) / cycle
				status = rec.label + "  " + state
		if not idle.is_empty():
			status = idle
	progress.text = "生产   " + status
	alert_tab = "goals"
	var warning := ""
	var soonest := 31
	if (garment or not game.court_fabric_done) and seconds <= 30:
		warning = "敕令临期 · %d 秒" % seconds
		soonest = seconds
		alert_tab = "queue"
	for order in game.civilian_orders:
		if not order.get("urgent",false) and game._job_for(order).is_empty(): continue
		var left := ceili(order.remaining)
		if left <= 20 and left < soonest:
			warning = "民单临期 · %d 秒" % left
			soonest = left
			alert_tab = "civilian"
	if season <= soonest and game.economy.grain_forecast().first < 0:
		warning = "口粮缺 %d 份 · %d 秒后季结" % [ceili(-game.economy.grain_forecast().first),season]
		alert_tab = "warehouse"
	elif season <= soonest and game.silver < 2 * game.artisans:
		warning = "库银不足发薪 · %d 秒" % season
		alert_tab = "finance"
	elif warning.is_empty() and not stopped.is_empty():
		warning = stopped + "停工"
		alert_tab = "workers"
	alert.visible = not warning.is_empty()
	alert.text = warning

func _refresh_details() -> void:
	var key: String = game.active_drawer_tab
	if not panels.has(key): return
	var heading: Label = panels[key].get_child(0)
	var captions: Array[String] = []
	var callbacks: Array[Callable] = []
	match key:
		"finance":
			heading.text = "库银  %d 两   ·   本季收支" % roundi(game.silver)
			var net := 0.0
			var lines := PackedStringArray()
			for category in game.economy.entries:
				var value := float(game.economy.entries[category])
				if value != 0:
					lines.append("%s　%+d 两" % [category,value])
					net += value
			lines.append("本季净额　%+d 两\n\n下次发薪　%d 两\n发薪后预计余银　%d 两\n（按当前匠数，未计其他收支）" % [net, game.artisans*2, game.silver-game.artisans*2])
			captions.append("\n".join(lines))
		"queue":
			heading.text = "在制 %d 批   ·   按排产顺序" % game.production_queue.size()
			for job in game.production_queue:
				captions.append("%s\n%s" % [job.order.title, game._job_status(job)])
				callbacks.append(_job_detail.bind(job.order))
			if captions.is_empty():
				captions.append("尚未排产。可从官府敕令或民间订单开始定样。")
			for cell in game.occupied:
				var rec: Dictionary = game.occupied[cell]
				if rec.origin != cell: continue
				var status := layers.production(rec)
				if status.is_empty() or status.contains("/"): continue
				captions.append("%s　%s" % [rec.label,status])
				callbacks.append(_focus.bind(cell))
		"workers":
			heading.text = "在籍 %d / %d　空闲 %d　征调 %d" % [game.artisans, game.artisan_capacity, game._recalc_assigned_artisans(), game.conscripted_artisans]
			captions.append("点击一处优先派工，再点恢复自动排班。优先派工可能导致其他作坊停工。")
			for cell in game.occupied:
				var rec: Dictionary = game.occupied[cell]
				if rec.origin != cell: continue
				var n := int(game.building_specs_by_id.get(rec.id,{}).get("workers",0))
				if n == 0: continue
				captions.append("%s%s  (%d,%d)　%d/%d" % ["★ " if cell == game.staff_first else "",rec.label,cell.x+1,cell.y+1,n if rec.active else 0,n])
				callbacks.append(_prioritize.bind(cell))
	var rows: VBoxContainer = lists[key]
	var offset := captions.size() - callbacks.size()
	for i in captions.size():
		if rows.get_child_count() <= i or (rows.get_child(i) is Button) != (i >= offset):
			while rows.get_child_count() > i: _remove_last(rows)
			if i >= offset:
				var b := Button.new()
				b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				b.focus_mode = Control.FOCUS_NONE
				b.custom_minimum_size.y = 38
				rows.add_child(b)
			else:
				var lbl := Label.new()
				lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				rows.add_child(lbl)
		var row = rows.get_child(i)
		row.text = captions[i]
		if i >= offset:
			for c in row.pressed.get_connections(): row.pressed.disconnect(c.callable)
			row.pressed.connect(callbacks[i-offset])
	while rows.get_child_count() > captions.size(): _remove_last(rows)

func _remove_last(rows: VBoxContainer) -> void:
	var child := rows.get_child(-1)
	rows.remove_child(child)
	child.queue_free()

func _job_detail(order: Dictionary) -> void:
	if not game._job_for(order).is_empty(): game._open_batch_desk(order)

func _focus(cell: Vector2i) -> void:
	game.cam_target = game._cell_to_world(cell, game.CAMERA_FOCUS_HEIGHT)
	game._update_camera()
	layers.select(1)

func _prioritize(cell: Vector2i) -> void:
	game.staff_first = game.OUTSIDE if game.staff_first == cell else cell
	game._recalc_building_staffing()
	layers.select(3)
	_refresh_details()

func _build_archive() -> void:
	game.ui_layer.add_child(archive)
	archive.hide()
	archive.theme = game.hud_root.theme
	archive.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	archive.color = Color("122423ce")
	var frame := PanelContainer.new()
	archive.add_child(frame)
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.offset_left = -548
	frame.offset_right = 548
	frame.offset_top = -322
	frame.offset_bottom = 322
	frame.add_theme_stylebox_override("panel", game._style_box(game.COL_PAPER,game.COL_GOLD,2,10,30,26,true))
	var box := VBoxContainer.new()
	frame.add_child(box)
	box.add_theme_constant_override("separation",18)
	var bar := HBoxContainer.new()
	box.add_child(bar)
	bar.add_theme_constant_override("separation",12)
	bar.add_child(game._make_seal("松\n汀",game.COL_CINNABAR,Vector2(40,50),16))
	for caption in ["衣冠图鉴","名匠列传","历史事件"]:
		var b := _button(bar,caption,open_archive.bind(nav.size()))
		b.add_theme_font_size_override("font_size",20)
		b.add_theme_font_override("font",game.font_serif)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav.append(b)
	_button(bar,"合卷  Esc",close_archive)
	box.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation",26)
	box.add_child(row)
	index.custom_minimum_size.x = 250
	index.add_theme_constant_override("v_separation",10)
	index.add_theme_color_override("font_color",game.COL_INK)
	index.add_theme_color_override("font_selected_color",game.COL_IVORY)
	index.add_theme_stylebox_override("panel",game._style_box(game.COL_PAPER_DEEP,game.COL_BORDER))
	index.add_theme_stylebox_override("selected",game._style_box(game.COL_TEAL,game.COL_TEAL))
	index.add_theme_stylebox_override("selected_focus",game._style_box(game.COL_TEAL,game.COL_TEAL))
	index.item_selected.connect(_read_entry)
	row.add_child(index)
	art.custom_minimum_size.x = 370
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(art)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation",22)
	row.add_child(copy)
	title.add_theme_font_override("font",game.font_serif)
	title.add_theme_font_size_override("font_size",28)
	title.add_theme_color_override("font_color",game.COL_CINNABAR)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(title)
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_color_override("default_color",game.COL_INK)
	detail.add_theme_font_size_override("normal_font_size",19)
	detail.add_theme_constant_override("line_separation",8)
	copy.add_child(detail)

func open_archive(section: int) -> void:
	if game.prologue or game.game_over:
		return
	if not archive.visible:
		archive_was_paused = game.paused
		game.paused = true
	page = section
	for i in nav.size():
		nav[i].add_theme_color_override("font_color",game.COL_CINNABAR if page == i else game.COL_INK)
		nav[i].add_theme_stylebox_override("normal",game._style_box(game.COL_IVORY if page == i else game.COL_PAPER_DEEP,game.COL_GOLD if page == i else game.COL_BORDER))
	index.clear()
	match page:
		0:
			for form in game.DESK_SCRIPT.FORMS: index.add_item(form.label)
		1:
			for person in game.residents:
				if person.role == "weaver": index.add_item(person.display_name + "　·　" + person.job)
		2:
			for entry in history: index.add_item(entry.title)
	archive.show()
	if index.item_count:
		index.select(0)
		index.ensure_current_is_visible()
	_read_entry(0)

func close_archive() -> void:
	if not archive.visible:
		return
	archive.hide()
	game.paused = archive_was_paused
	game._refresh_all_ui()

func _read_entry(i: int) -> void:
	art.visible = page == 0
	detail.scroll_to_line(0)
	match page:
		0:
			if i < 0 or i >= game.DESK_SCRIPT.FORMS.size():
				return
			var form: Dictionary = game.DESK_SCRIPT.FORMS[i]
			art.texture = game._get_costume_tex("templates/%s/preview_default.png" % form.costume_id)
			title.text = form.label
			var count := 0
			var best := 0
			for entry in game.garment_stock:
				if entry.costume_id == form.costume_id and entry.order_type == "garment":
					count += int(entry.get("qty",1))
					best = maxi(best,entry.quality)
			detail.text = "%s起可用\n\n%s\n\n%s\n\n%s" % [game.ERAS[form.era_min].short, form.collar_note,
				"可配胸补" if form.allow_badge else "不配胸补",
				"本局已交付 %d 件　最高品质 %d" % [count,best] if count else "本局尚未交付"]
		1:
			var people: Array = game.residents.filter(func(person): return person.role == "weaver")
			if i < 0 or i >= people.size():
				return
			var person = people[i]
			title.text = person.display_name
			var craft := "织作坊把棉麻织成素布。待生丝工艺开通，备足生丝和染料，还能织出官袍用料。" if person.job == "织工" else "裁绣成衣坊承接成衣工序。文官用禽补，武官用兽补，配错补子会被礼部退回。"
			var extra := "本局尚未着用自制成衣。" if person.outfit.is_empty() else "本局着用：%s · %s · %s缘 · %s。" % [person.outfit.dye_label, person.outfit.form_label, person.outfit.trim_label, person.outfit.pattern_label]
			detail.text = person.profile + "\n\n传习手记\n" + craft + "\n\n" + extra + "\n\n坊中人物按本局姓名记载。作坊用工请查「匠人」分栏。"
		2:
			if history.is_empty():
				title.text = "松汀纪事"
				detail.text = "尚无事件。时代更替和已发生的史事会收录在此。"
				return
			var entry: Dictionary = history[clampi(i, 0, history.size() - 1)]
			title.text = String(entry.title)
			detail.text = String(entry.body)
