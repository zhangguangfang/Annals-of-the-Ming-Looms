extends Node

const Layers := preload("res://scripts/grid9x9_demo/CityLayers.gd")
var layers := Layers.new()
var game
var toolbar: VBoxContainer
var archive_button: Button
var archive_paper := Panel.new()
var archive_motion: Tween
const ARCHIVE_ICON_SIZE := 52.0
const ARCHIVE_PAPER_WIDTH := 152.0
var strip := HBoxContainer.new()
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
var locked_garment := TextureRect.new()
var title := Label.new()
var detail := RichTextLabel.new()
var nav: Array[Button] = []
var last_refresh := 0.0
var archive_controls := HFlowContainer.new()
var rename_input := LineEdit.new()
var archive_status := Label.new()
var compendium_filter := "all"
var return_to_desk := false
var history_filter := "log"
var history_banner := TextureRect.new()
var history_meta := Label.new()
var _history_banner_cache := {}
var _era_json_cache: Dictionary = {}
var _era_json_loaded := false
var _era_dossier_cache: Array[Dictionary] = []
var _era_dossier_loaded := false
var _page_forms: Array = []
var _page_masters: Array = []
const HISTORY_LIMIT := 80
const EVENT_BANNER_DIR := "res://assets/events/"

func _button(parent: Control, caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = caption
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _drawer_button(parent: Control, caption: String, action: Callable) -> Button:
	var b := _button(parent, caption, action)
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 18)
	return b


func setup(host, stack: VBoxContainer, bar: VBoxContainer) -> void:
	game = host
	toolbar = bar
	game.hud_root.add_child(layers)
	game.hud_root.move_child(layers, 0)
	layers.setup(host, toolbar)
	_build_archive_launcher()
	game.notice_stack.add_child(strip)
	game.notice_stack.move_child(strip, 0)
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
		heading.add_theme_font_size_override("font_size", 20)
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(heading)
		panels[key] = box
		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation", 8)
		box.add_child(rows)
		lists[key] = rows
		if key == "finance":
			_drawer_button(box, "打开经营总览", game.economy_panel.open)
			_drawer_button(box, "保存当前进度", game._manual_save)
		if key == "workers":
			_drawer_button(box, "名匠列传", open_archive.bind(1))
			_drawer_button(box, "衣冠图鉴", open_archive.bind(0))
		if key == "queue":
			_drawer_button(box, "查看生产地图", layers.select.bind(1))
			_drawer_button(box, "排产调度", _dispatch)
	_drawer_button(game.tab_goals, "历史事件", open_archive.bind(2))
	_build_archive()

func _build_archive_launcher() -> void:
	archive_button = _button(game.hud_root, "", open_archive.bind(0))
	archive_button.accessibility_name = "百科典藏"
	archive_button.position = game.build_launcher.position + Vector2(0, game.build_launcher.size.y + 10)
	archive_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed"]:
		archive_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	archive_button.size = Vector2.ONE * ARCHIVE_ICON_SIZE
	archive_button.hide()

	# 从书册圆心向右裁切，让纸框和题字一起从图标背后滑出。
	var mask := Control.new()
	mask.position = Vector2(ARCHIVE_ICON_SIZE / 2, 5)
	mask.size = Vector2(ARCHIVE_PAPER_WIDTH, ARCHIVE_ICON_SIZE - 10)
	mask.clip_contents = true
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	archive_button.add_child(mask)
	var paper: StyleBoxTexture = game._build_paper_style(0)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		paper.set_texture_margin(side, 16)
	archive_paper.add_theme_stylebox_override("panel", paper)
	archive_paper.size = mask.size
	archive_paper.position.x = -ARCHIVE_PAPER_WIDTH
	archive_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.add_child(archive_paper)
	var caption := Label.new()
	caption.text = "百科典藏"
	caption.add_theme_font_override("font", game.font_serif)
	caption.add_theme_font_size_override("font_size", game.HUD_ACTION_FONT_SIZE)
	caption.add_theme_color_override("font_color", game.COL_INK)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	archive_paper.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption.offset_left = ARCHIVE_ICON_SIZE / 2

	var icon := TextureRect.new()
	var art_region := Rect2(40, 40, 432, 432)
	var book := game._build_art("archive", art_region) as AtlasTexture
	if book.atlas != null:
		# 未生成导入缓存时，原图比 512 像素的导入纹理大四倍。
		var ratio := book.atlas.get_width() / 512.0
		book.region = Rect2(art_region.position * ratio, art_region.size * ratio)
	icon.texture = book
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = archive_button.size
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	archive_button.add_child(icon)
	archive_button.mouse_entered.connect(_slide_archive.bind(true))
	archive_button.mouse_exited.connect(_slide_archive.bind(false))
	archive_button.hidden.connect(_slide_archive.bind(false))
	game.build_launcher.visibility_changed.connect(_sync_archive_launcher)
	toolbar.visibility_changed.connect(_sync_archive_launcher)
	archive.visibility_changed.connect(_sync_archive_launcher)

func _sync_archive_launcher() -> void:
	archive_button.visible = toolbar.visible and game.build_launcher.visible and not archive.visible
	game._sync_day_night_btn()

func _slide_archive(expand: bool) -> void:
	if archive_motion != null and archive_motion.is_valid():
		archive_motion.kill()
	if not archive_button.is_visible_in_tree():
		_set_archive_slide(-ARCHIVE_PAPER_WIDTH)
		return
	archive_motion = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	archive_motion.tween_method(_set_archive_slide, archive_paper.position.x,
		0.0 if expand else -ARCHIVE_PAPER_WIDTH, 0.18 if expand else 0.14)

func _set_archive_slide(x: float) -> void:
	archive_paper.position.x = x
	archive_button.size.x = maxf(ARCHIVE_ICON_SIZE, ARCHIVE_ICON_SIZE / 2 + ARCHIVE_PAPER_WIDTH + x)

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
	strip.visible = active and not viewing and alert.visible
	if not active or game.court_order.is_empty():
		return
	last_refresh -= delta
	if last_refresh > 0: return
	last_refresh = 0.2
	summarize()
	if game.drawer_open: _refresh_details()

func record_history(entry_title: String, body: String, meta: Dictionary = {}) -> void:
	var rec := {"title": entry_title, "body": body}
	if not meta.is_empty():
		for k in ["banner", "image", "subtitle", "source", "tier"]:
			if meta.has(k):
				rec[k] = String(meta[k])
	history.push_front(rec)
	if history.size() > HISTORY_LIMIT:
		history.resize(HISTORY_LIMIT)

func summarize() -> void:
	var season := ceili(game.SEASON_SECONDS - game.season_timer)
	var seconds := ceili(game.ERAS[game.era_index].duration - game.era_elapsed)
	var garment := not bool(game.court_done or game.court_failed)
	if garment: seconds = mini(seconds, ceili(game.court_remaining))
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
	elif warning.is_empty():
		for job in game.production_queue:
			if game._staffed(job.stages[0].shop) == 0:
				warning = game._shop_name(job.stages[0].shop) + "停工"
				alert_tab = "workers"
				break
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
			captions.append("人口视图中，左键派工，右键撤回。点击下列作坊优先派工，再点恢复自动排班。")
			for cell in game.occupied:
				var rec: Dictionary = game.occupied[cell]
				if rec.origin != cell: continue
				var n := int(game.building_specs_by_id.get(rec.id,{}).get("workers",0))
				if n == 0: continue
				var mark := "★ " if cell == game.staff_first else ("手动 " if rec.has("staff_target") else "")
				captions.append("%s%s  (%d,%d)　%d/%d" % [mark,rec.label,cell.x+1,cell.y+1,rec.get("staff_count", 0),n])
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
				b.custom_minimum_size.y = 48
				b.add_theme_font_size_override("font_size", 18)
				rows.add_child(b)
			else:
				var lbl := Label.new()
				lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				lbl.add_theme_font_size_override("font_size", 18)
				lbl.add_theme_constant_override("line_spacing", 2)
				rows.add_child(lbl)
		var row = rows.get_child(i)
		row.text = captions[i]
		if i >= offset:
			for c in row.pressed.get_connections(): row.pressed.disconnect(c.callable)
			row.pressed.connect(callbacks[i-offset])
	while rows.get_child_count() > captions.size(): _remove_last(rows)
	game._fit_drawer_scroll()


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
	game.occupied[cell].erase("staff_target")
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
	# 预览图含纸色背景，用同尺寸的衣料底图透明通道限定遮罩轮廓。
	art.add_child(locked_garment)
	locked_garment.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	locked_garment.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	locked_garment.stretch_mode = art.stretch_mode
	locked_garment.self_modulate = Color(0, 0, 0, 0.72)
	locked_garment.mouse_filter = Control.MOUSE_FILTER_IGNORE
	locked_garment.hide()
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.add_theme_constant_override("separation",14)
	row.add_child(copy)
	title.add_theme_font_override("font",game.font_serif)
	title.add_theme_font_size_override("font_size",28)
	title.add_theme_color_override("font_color",game.COL_CINNABAR)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(title)
	history_meta.add_theme_font_size_override("font_size", 14)
	history_meta.add_theme_color_override("font_color", game.COL_TEAL)
	history_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	history_meta.visible = false
	copy.add_child(history_meta)
	history_banner.custom_minimum_size = Vector2(0, 220)
	history_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	history_banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	history_banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	history_banner.visible = false
	copy.add_child(history_banner)
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_color_override("default_color",game.COL_INK)
	detail.add_theme_font_size_override("normal_font_size",19)
	detail.add_theme_constant_override("line_separation",8)
	copy.add_child(detail)
	archive_status.add_theme_font_size_override("font_size",14)
	archive_status.add_theme_color_override("font_color",game.COL_INK_MUTED)
	archive_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(archive_status)
	archive_controls.add_theme_constant_override("h_separation",8)
	archive_controls.add_theme_constant_override("v_separation",8)
	copy.add_child(archive_controls)
	rename_input.placeholder_text = "为藏品取个雅名（最多 18 字）"
	rename_input.max_length = 18
	rename_input.custom_minimum_size = Vector2(210, 34)
	rename_input.add_theme_font_size_override("font_size",16)
	rename_input.add_theme_stylebox_override("normal", game._style_box(game.COL_PAPER_DEEP, game.COL_BORDER, 1, 5, 10, 4))
	rename_input.add_theme_stylebox_override("focus", game._style_box(game.COL_IVORY, game.COL_GOLD, 1, 5, 10, 4))
	rename_input.add_theme_color_override("font_color", game.COL_INK)
	rename_input.add_theme_color_override("font_placeholder_color", game.COL_INK_MUTED)
	rename_input.add_theme_color_override("caret_color", game.COL_TEAL)

func open_archive(section: int) -> void:
	if game.prologue or game.game_over:
		return
	if not archive.visible:
		archive_was_paused = game.paused
		game.paused = true
	page = section
	_restyle_nav()
	_populate_index()
	archive.show()
	if index.item_count:
		index.select(0)
		index.ensure_current_is_visible()
	_read_entry(0)
	game.sound.play("open")


func open_desk_form(form_id: String) -> void:
	if game.prologue or game.game_over or not game.desk_modal.visible:
		return
	compendium_filter = "all"
	open_archive(0)
	for i in _page_forms.size():
		if _page_forms[i].id == form_id:
			index.select(i)
			index.ensure_current_is_visible()
			_read_entry(i)
			return_to_desk = true
			game.desk_modal.hide()
			return
	close_archive()


func open_archive_master(resident_id: String) -> void:
	open_archive(1)
	if not archive.visible:
		return
	for i in _page_masters.size():
		if String(_page_masters[i].get("resident_id", "")) == resident_id:
			index.select(i)
			index.ensure_current_is_visible()
			_read_entry(i)
			return


func _restyle_nav() -> void:
	for i in nav.size():
		nav[i].add_theme_color_override("font_color", game.COL_CINNABAR if page == i else game.COL_INK)
		nav[i].add_theme_stylebox_override("normal", game._style_box(game.COL_IVORY if page == i else game.COL_PAPER_DEEP, game.COL_GOLD if page == i else game.COL_BORDER))


func close_archive() -> void:
	if not archive.visible:
		return
	archive.hide()
	game.paused = archive_was_paused
	if return_to_desk:
		return_to_desk = false
		game.desk_modal.show()
	game.sound.play("confirm", 0.9)
	game._refresh_all_ui()


func _populate_index() -> void:
	index.clear()
	_page_forms.clear()
	_page_masters.clear()
	match page:
		0:
			for form in game.DESK_SCRIPT.FORMS:
				if compendium_filter != "all" and game.compendium.category_for(String(form.id)) != compendium_filter:
					continue
				_page_forms.append(form)
				var entry: Dictionary = game.compendium.find_entry_for_form(String(form.id))
				if entry.is_empty():
					index.add_item("未收录　·　" + String(form.label))
				else:
					index.add_item("✓ %s　×%d" % [String(entry.get("custom_name", entry.get("default_name", form.label))), int(entry.get("crafted_count", 1))])
		1:
			for item in game.masters.masters:
				_page_masters.append(item)
				var mname: String = game.masters.resident_display_name(String(item["resident_id"]), game.residents, String(item.get("fallback_name", "")))
				var level_idx := clampi(int(item.get("skill_level", 1)) - 1, 0, game.masters.LEVEL_TITLES.size() - 1)
				var post := String(item.get("chief_post", ""))
				var post_tag := "【%s】" % String(game.masters.CHIEF_POSTS[post]["label"]) if game.masters.CHIEF_POSTS.has(post) else ""
				index.add_item("★ %s%s　·　%s" % [post_tag, mname, game.masters.LEVEL_TITLES[level_idx]])
		2:
			if history_filter == "dossier":
				for entry in _era_dossiers():
					index.add_item(String(entry.get("list_label", entry.get("title", ""))))
			else:
				for entry in history:
					index.add_item(entry.title)


func _refresh_archive() -> void:
	if not archive.visible:
		return
	var keep := index.get_selected_items()
	var selected := keep[0] if keep.size() > 0 else 0
	_populate_index()
	if index.item_count > 0:
		selected = clampi(selected, 0, index.item_count - 1)
		index.select(selected)
		index.ensure_current_is_visible()
		_read_entry(selected)
	elif page == 0:
		_title_default()


func _title_default() -> void:
	art.visible = false
	title.text = "衣冠图鉴"
	detail.text = "当前筛选下尚无藏品。交付对应形制成衣后会自动收录。"
	_clear_controls()
	_add_filter_controls()


func _clear_controls() -> void:
	for child in archive_controls.get_children():
		archive_controls.remove_child(child)
		if child != rename_input:
			child.queue_free()


func _exit_tree() -> void:
	if is_instance_valid(rename_input) and rename_input.get_parent() == null:
		rename_input.queue_free()


func _add_filter_controls() -> void:
	for category in ["all", "official", "civilian", "wedding"]:
		var count: int = game.compendium.get_entries(category).size()
		var caption := "%s %d" % [String(game.compendium.CATEGORY_LABELS.get(category, category)), count]
		if category == compendium_filter:
			caption = "【%s】" % caption
		var b := _button(archive_controls, caption, _set_compendium_filter.bind(category))
		b.custom_minimum_size = Vector2(0, 32)
		b.add_theme_font_size_override("font_size", 15)
		if category == compendium_filter:
			b.add_theme_stylebox_override("normal", game._style_box(game.COL_TEAL, game.COL_GOLD))
			b.add_theme_color_override("font_color", game.COL_IVORY)


func _set_compendium_filter(category: String) -> void:
	compendium_filter = category
	_refresh_archive()


func _read_entry(i: int) -> void:
	_clear_controls()
	archive_status.text = ""
	art.visible = page == 0
	locked_garment.hide()
	history_banner.visible = false
	history_meta.visible = false
	history_meta.text = ""
	detail.scroll_to_line(0)
	match page:
		0:
			_add_filter_controls()
			if i < 0 or i >= _page_forms.size():
				_title_default()
				return
			var form: Dictionary = _page_forms[i]
			var entry: Dictionary = game.compendium.find_entry_for_form(String(form.id))
			art.visible = true
			art.texture = game._get_costume_tex("templates/%s/preview_default.png" % form.costume_id)
			if entry.is_empty():
				locked_garment.texture = game._get_costume_tex("templates/%s/base_gray.png" % form.costume_id)
				locked_garment.show()
				title.text = String(form.label)
				detail.text = "尚未收录\n\n%s\n\n%s\n\n收录方式：交付一件该形制成衣后自动入鉴，并记录五维物料、染色工艺、名匠与成交价。" % [String(form.collar_note), game.compendium.culture_for(String(form.id))]
				archive_status.text = "图鉴共收录 %d 类 / %d 件" % [game.compendium.entries.size(), game.compendium.total_crafted_count()]
				return
			title.text = String(entry.get("custom_name", entry.get("default_name", form.label)))
			var lines := PackedStringArray()
			lines.append("形制　%s　·　%s" % [String(entry.get("form_name", form.label)), _category_label(String(entry.get("category", "civilian")))])
			lines.append("材质　%s　｜　织法　%s" % [String(entry.get("material_name", "")), String(entry.get("weave_name", ""))])
			lines.append("染色　%s　｜　纹样　%s" % [String(entry.get("color_name", "")), String(entry.get("motif_name", "素面无纹"))])
			lines.append("绣花　%s　｜　补子　%s　｜　金线　%s" % [String(entry.get("embroidery_name", "无绣")), String(entry.get("badge_name", "无补")), "有" if bool(entry.get("gold_thread", false)) else "无"])
			if not String(entry.get("equipment", "")).is_empty():
				lines.append("冠带　%s" % String(entry.get("equipment", "")))
			lines.append("年代　%s　｜　%s 年　｜　匠人　%s" % [String(entry.get("last_era_label", entry.get("era_label", ""))), str(int(entry.get("last_crafted_year", entry.get("crafted_year", 0)))), String(entry.get("last_craftsman", entry.get("craftsman", "")))])
			lines.append("藏品　最高品质 %d　｜　历史最高成交 %d 两　｜　累计 %d 件" % [int(entry.get("best_quality", 0)), roundi(float(entry.get("highest_price", 0.0))), int(entry.get("crafted_count", 1))])
			for sample: Dictionary in game.compendium.official_samples_for(String(form.id)).values():
				lines.append("礼部验牒　%s　·　核验通过，品质 ≥ %d" % [sample.get("title", "官造"), int(sample.get("quality_min", 65))])
				if not return_to_desk and not game.prologue:
					_button(archive_controls, "重试" + String(sample.get("title", "官样")).left(2) + "官样", _retry_official_sample.bind(sample)).tooltip_text = "仅供练习，免耗料，不计考成。"
			detail.text = "\n".join(lines) + "\n\n" + String(entry.get("culture_intro", ""))
			if not is_instance_valid(rename_input):
				rename_input = LineEdit.new()
				rename_input.max_length = 18
				rename_input.custom_minimum_size = Vector2(210, 34)
				rename_input.add_theme_font_size_override("font_size", 16)
				rename_input.add_theme_stylebox_override("normal", game._style_box(game.COL_PAPER_DEEP, game.COL_BORDER, 1, 5, 10, 4))
				rename_input.add_theme_stylebox_override("focus", game._style_box(game.COL_IVORY, game.COL_GOLD, 1, 5, 10, 4))
				rename_input.add_theme_color_override("font_color", game.COL_INK)
				rename_input.add_theme_color_override("font_placeholder_color", game.COL_INK_MUTED)
				rename_input.add_theme_color_override("caret_color", game.COL_TEAL)
			rename_input.text = String(entry.get("custom_name", entry.get("default_name", "")))
			rename_input.placeholder_text = String(entry.get("default_name", "藏品名"))
			archive_controls.add_child(rename_input)
			_button(archive_controls, "保存名", _rename_current).custom_minimum_size = Vector2(0, 34)
			_button(archive_controls, "恢复原名", _reset_current_name).custom_minimum_size = Vector2(0, 34)
			archive_status.text = "图鉴共收录 %d 类 / %d 件　·　历史最高成交 %d 两" % [game.compendium.entries.size(), game.compendium.total_crafted_count(), roundi(game.compendium.record_highest_price())]
		1:
			if i < 0 or i >= _page_masters.size():
				return
			var item: Dictionary = _page_masters[i]
			var mname: String = game.masters.resident_display_name(String(item["resident_id"]), game.residents, String(item.get("fallback_name", "")))
			var level_idx := clampi(int(item.get("skill_level", 1)) - 1, 0, game.masters.LEVEL_TITLES.size() - 1)
			var post := String(item.get("chief_post", ""))
			var post_label := String(game.masters.CHIEF_POSTS[post]["label"]) if game.masters.CHIEF_POSTS.has(post) else "未授"
			var apprentice_id := String(item.get("apprentice_resident_id", ""))
			var apprentice_name: String = game.masters.resident_display_name(apprentice_id, game.residents, apprentice_id) if not apprentice_id.is_empty() else "未择徒"
			title.text = mname + "　·　" + String(item.get("title", "名匠"))
			var lines := PackedStringArray()
			lines.append("专长　%s　｜　技艺　%s（%d / %d）　｜　历练 %d" % [String(item.get("specialty_label", "")), game.masters.LEVEL_TITLES[level_idx], int(item.get("skill_level", 1)), game.masters.MAX_SKILL_LEVEL, int(item.get("field_exp", 0))])
			lines.append("匠首　%s　｜　弟子　%s%s" % [post_label, apprentice_name, ("（传艺 %d%%）" % int(item.get("apprentice_progress", 0))) if not apprentice_id.is_empty() else ""])
			lines.append("传艺世家　%s" % " → ".join(item.get("lineage", [mname])))
			lines.append("")
			lines.append("名匠加成　%s" % game.masters.summary_line())
			lines.append("")
			lines.append("名匠手札")
			for line in game.masters.chronicles.slice(0, 4):
				lines.append("· " + String(line))
			if not game.masters.retired_masters.is_empty():
				var last_retired: Dictionary = game.masters.retired_masters.back()
				lines.append("")
				lines.append("荣休记录　%s（%s）→ 继任：%s" % [String(last_retired.get("name", "")), String(last_retired.get("era", "")), String(last_retired.get("successor", ""))])
			detail.text = "\n".join(lines)
			_build_master_controls(item)
			archive_status.text = "名匠培养与授职消耗库银并记入经营账簿；交付订单可推进名匠历练与弟子传艺。"
		2:
			_add_history_filter_controls()
			if history_filter == "dossier":
				var dossiers := _era_dossiers()
				if dossiers.is_empty():
					title.text = "三朝史料"
					detail.text = "未读取到史料数据文件（res://data/era_events.json）。"
					return
				var item: Dictionary = dossiers[clampi(i, 0, dossiers.size() - 1)]
				title.text = String(item.get("title", "三朝史料"))
				var dmeta := String(item.get("meta", ""))
				if not dmeta.is_empty():
					history_meta.text = dmeta
					history_meta.visible = true
				detail.text = String(item.get("body", ""))
				_show_history_banner(String(item.get("banner", "era_yongle.png")))
				archive_status.text = String(item.get("status", "史料摘自《大明会典》《明史·舆服志》"))
				return
			if history.is_empty():
				title.text = "松汀纪事"
				detail.text = "尚无事件。时代更替、交付、撤单与名匠荣休会收录在此。"
				return
			var entry: Dictionary = history[clampi(i, 0, history.size() - 1)]
			title.text = String(entry.get("title", "松汀纪事"))
			var meta_parts := PackedStringArray()
			if not String(entry.get("tier", "")).is_empty():
				meta_parts.append(String(entry.get("tier", "")))
			if not String(entry.get("subtitle", "")).is_empty():
				meta_parts.append(String(entry.get("subtitle", "")))
			if not meta_parts.is_empty():
				history_meta.text = "　｜　".join(meta_parts)
				history_meta.visible = true
			detail.text = String(entry.get("body", ""))
			var explicit_banner := String(entry.get("banner", entry.get("image", "")))
			var chosen_banner := explicit_banner if not explicit_banner.is_empty() else _pick_history_banner(String(entry.get("title", "")), String(entry.get("body", "")))
			_show_history_banner(chosen_banner)
			var src := String(entry.get("source", ""))
			if not src.is_empty():
				archive_status.text = "出处：" + src + "　·　本局共 %d 则纪事" % history.size()
			else:
				archive_status.text = "本局共收录 %d 则纪事　·　可切至「三朝史料」查阅永乐、弘治、万历典故与出处。" % history.size()


func _add_history_filter_controls() -> void:
	var options := [
		{"id": "log", "label": "本局纪事 %d" % history.size()},
		{"id": "dossier", "label": "三朝史料 %d" % _era_dossiers().size()},
	]
	for opt in options:
		var fid := String(opt["id"])
		var caption := String(opt["label"])
		if fid == history_filter:
			caption = "【%s】" % caption
		var b := _button(archive_controls, caption, _set_history_filter.bind(fid))
		b.custom_minimum_size = Vector2(0, 32)
		b.add_theme_font_size_override("font_size", 15)
		if fid == history_filter:
			b.add_theme_stylebox_override("normal", game._style_box(game.COL_TEAL, game.COL_GOLD))
			b.add_theme_color_override("font_color", game.COL_IVORY)


func _set_history_filter(mode_id: String) -> void:
	history_filter = mode_id
	_populate_index()
	if index.item_count > 0:
		index.select(0)
		index.ensure_current_is_visible()
	_read_entry(0)


func _pick_history_banner(entry_title: String, entry_body: String) -> String:
	var text := entry_title + " " + entry_body
	for pair in [
		["土木堡", "tumu_crisis.png"],
		["郑和", "yongle_zhenghe.png"],
		["彩丝罗", "yongle_zhenghe.png"],
		["军需", "yongle_military.png"],
		["四色绵布", "yongle_military.png"],
		["鸳鸯战袄", "yongle_military.png"],
		["天顺", "tianshun_extra.png"],
		["低品", "hongzhi_low_rank.png"],
		["练鹊", "hongzhi_low_rank.png"],
		["团领衫", "hongzhi_low_rank.png"],
		["宁靖", "hongzhi_ningwang.png"],
		["褶折裙", "hongzhi_ningwang.png"],
		["鞠衣", "hongzhi_ningwang.png"],
		["正德", "zhengde_extra.png"],
		["漕运", "zhengde_extra.png"],
		["嘉靖", "jiajing_feiyu.png"],
		["类蟒", "jiajing_feiyu.png"],
		["飞鱼", "wanli_feiyu.png"],
		["大婚", "wanli_big_ceremony.png"],
		["衮服", "wanli_big_ceremony.png"],
		["龙袍", "wanli_big_ceremony.png"],
		["凤冠", "wanli_big_ceremony.png"],
		["终局", "wanli_imperial.png"],
		["御览", "wanli_imperial.png"],
		["巡察", "hongzhi_palace.png"],
		["礼部嘉奖", "hongzhi_palace.png"],
		["御赐嘉许", "hongzhi_palace.png"],
		["申饬", "hongzhi_palace.png"],
		["罚俸", "hongzhi_palace.png"],
		["水患", "hongzhi_flood.png"],
		["流民", "hongzhi_flood.png"],
		["仁政", "hongzhi_flood.png"],
		["赈济", "hongzhi_flood.png"],
		["万历", "era_wanli.png"],
		["弘治", "era_hongzhi.png"],
		["永乐", "era_yongle.png"],
		["初掌", "era_yongle.png"],
	]:
		if String(pair[0]) in text:
			return String(pair[1])
	var era_idx := int(game.era_index) if game != null else 0
	return ["era_yongle.png", "era_hongzhi.png", "era_wanli.png"][clampi(era_idx, 0, 2)]


func get_event_banner_tex(filename_or_path: String) -> Texture2D:
	if filename_or_path.is_empty():
		return null
	var path := filename_or_path if filename_or_path.begins_with("res://") else (EVENT_BANNER_DIR + filename_or_path)
	if _history_banner_cache.has(path):
		return _history_banner_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null and FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	_history_banner_cache[path] = tex
	return tex


func _show_history_banner(filename: String) -> void:
	var tex := get_event_banner_tex(filename)
	if tex != null:
		history_banner.texture = tex
		history_banner.visible = true
	else:
		history_banner.visible = false


func _load_era_json() -> Dictionary:
	if _era_json_loaded:
		return _era_json_cache
	_era_json_loaded = true
	var path := "res://data/era_events.json"
	if not FileAccess.file_exists(path):
		return _era_json_cache
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _era_json_cache
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_era_json_cache = (parsed as Dictionary).duplicate(true)
	return _era_json_cache


func era_preview_def(era_idx: int) -> Dictionary:
	var data := _load_era_json()
	var previews: Variant = data.get("era_previews", {})
	if previews is Dictionary:
		var val: Variant = (previews as Dictionary).get(str(era_idx), (previews as Dictionary).get(era_idx, {}))
		if val is Dictionary:
			return (val as Dictionary).duplicate(true)
	return {}


func era_event_def(event_id: String) -> Dictionary:
	for raw in _load_era_json().get("events", []):
		if raw is Dictionary and String(raw.get("id", "")) == event_id:
			return (raw as Dictionary).duplicate(true)
	return {}


func era_interlude_def(interlude_id: String) -> Dictionary:
	for raw in _load_era_json().get("interludes", []):
		if raw is Dictionary and String(raw.get("id", "")) == interlude_id:
			return (raw as Dictionary).duplicate(true)
	return {}


func _era_dossiers() -> Array[Dictionary]:
	if _era_dossier_loaded:
		return _era_dossier_cache
	_era_dossier_loaded = true
	var parsed := _load_era_json()
	if parsed.is_empty():
		return _era_dossier_cache
	var previews: Dictionary = parsed.get("era_previews", {})
	var era_banners := {"0": "era_yongle.png", "1": "era_hongzhi.png", "2": "era_wanli.png"}
	for key in ["0", "1", "2"]:
		if not previews.has(key):
			continue
		var p: Dictionary = previews[key]
		var lines := PackedStringArray()
		lines.append(String(p.get("description", "")))
		var feats: Array = p.get("features", [])
		if not feats.is_empty():
			lines.append("")
			lines.append("本朝要目：")
			for f in feats:
				lines.append("· " + String(f))
		var otrait := String(p.get("order_trait", ""))
		if not otrait.is_empty():
			lines.append("")
			lines.append("订单风貌：" + otrait)
		var gtrait := String(p.get("garment_trait", ""))
		if not gtrait.is_empty():
			lines.append("服制要点：" + gtrait)
		_era_dossier_cache.append({
			"list_label": "【时代】" + String(p.get("label", key)),
			"title": String(p.get("label", key)),
			"meta": "%s　｜　%s" % [String(p.get("years", "")), String(p.get("motto", ""))],
			"body": "\n".join(lines),
			"banner": String(p.get("image", era_banners.get(key, "era_yongle.png"))),
			"status": "三朝时代总览　·　据《明代三朝官府订购服饰设定集》整理",
		})
	for section in [["events", ""], ["interludes", "过场"]]:
		for raw in parsed.get(section[0], []):
			if not (raw is Dictionary):
				continue
			var ev: Dictionary = raw
			var eid := String(ev.get("id", ""))
			var sub := String(ev.get("subtitle", ""))
			var tier := String(ev.get("tier", "事件"))
			var tag := String(section[1]) if not String(section[1]).is_empty() else tier.substr(0, 2)
			var lines := PackedStringArray()
			lines.append(String(ev.get("story", "")))
			var opts: Array = ev.get("options", [])
			if not opts.is_empty():
				lines.append("")
				lines.append("历史抉择：")
				for opt in opts:
					if opt is Dictionary:
						var hint := String(opt.get("hint", ""))
						lines.append("· %s%s" % [String(opt.get("label", "")), ("（%s）" % hint) if not hint.is_empty() else ""])
			var src := String(ev.get("source", ""))
			_era_dossier_cache.append({
				"list_label": "【%s】%s" % [tag, String(ev.get("title", eid))],
				"title": String(ev.get("title", eid)),
				"meta": ("%s　｜　%s" % [tier, sub]) if not sub.is_empty() else tier,
				"body": "\n".join(lines),
				"banner": String(ev.get("image", "yongle_zhenghe.png")),
				"status": ("出处：" + src) if not src.is_empty() else "明代织造史料参考",
			})
	return _era_dossier_cache


func _category_label(cat: String) -> String:
	return String(game.compendium.CATEGORY_LABELS.get(cat, "民服"))


func _retry_official_sample(sample: Dictionary) -> void:
	if return_to_desk or game.prologue:
		return
	close_archive()
	game.desk_modal.open_sample_practice(sample)


func _rename_current() -> void:
	var picked := index.get_selected_items()
	if picked.is_empty() or picked[0] < 0 or picked[0] >= _page_forms.size():
		return
	var form: Dictionary = _page_forms[picked[0]]
	var entry: Dictionary = game.compendium.find_entry_for_form(String(form.id))
	if entry.is_empty():
		return
	var res: Dictionary = game.compendium.rename_entry(String(entry.get("key", "")), rename_input.text)
	if bool(res.get("ok", false)):
		game.sound.play("confirm")
		game._toast("图鉴藏品已改名：" + String(res.get("name", "")), game.COL_TEAL)
		_refresh_archive()
	else:
		archive_status.text = String(res.get("reason", "无法改名。"))
		game.sound.play("reject", 0.9)


func _reset_current_name() -> void:
	var picked := index.get_selected_items()
	if picked.is_empty() or picked[0] < 0 or picked[0] >= _page_forms.size():
		return
	var form: Dictionary = _page_forms[picked[0]]
	var entry: Dictionary = game.compendium.find_entry_for_form(String(form.id))
	if entry.is_empty():
		return
	var res: Dictionary = game.compendium.reset_entry_name(String(entry.get("key", "")))
	if bool(res.get("ok", false)):
		game.sound.play("confirm", 0.9)
		_refresh_archive()


func _build_master_controls(item: Dictionary) -> void:
	var mid := String(item.get("id", ""))
	var level := int(item.get("skill_level", 1))
	var cost: float = game.masters.train_cost(mid)
	var train_btn := _button(archive_controls, ("培养 · %s 两" % roundi(cost)) if level < game.masters.MAX_SKILL_LEVEL else "已达五阶国手", _train_master.bind(mid))
	train_btn.custom_minimum_size = Vector2(0, 34)
	train_btn.disabled = level >= game.masters.MAX_SKILL_LEVEL or game.silver < cost
	var post := String(item.get("chief_post", ""))
	var preferred := String(item.get("preferred_post", ""))
	var preferred_label := String(game.masters.CHIEF_POSTS.get(preferred, {}).get("label", "匠首"))
	var chief_action := func() -> void: _toggle_chief(mid, preferred if post.is_empty() else "")
	var chief_btn := _button(archive_controls, ("卸任 · " + String(game.masters.CHIEF_POSTS.get(post, {}).get("label", "匠首"))) if not post.is_empty() else ("授职 · " + preferred_label), chief_action)
	chief_btn.custom_minimum_size = Vector2(0, 34)
	var apprentice_id := String(item.get("apprentice_resident_id", ""))
	var apprentice_name: String = game.masters.resident_display_name(apprentice_id, game.residents, "未定") if not apprentice_id.is_empty() else "未定"
	var apprentice_btn := _button(archive_controls, "择徒 · " + apprentice_name, _cycle_apprentice.bind(mid))
	apprentice_btn.custom_minimum_size = Vector2(0, 34)
	var locate_btn := _button(archive_controls, "寻访本人", _focus_master.bind(String(item.get("resident_id", ""))))
	locate_btn.custom_minimum_size = Vector2(0, 34)


func _train_master(mid: String) -> void:
	var res: Dictionary = game.masters.train_master(mid, game.silver, game.residents)
	if not bool(res.get("ok", false)):
		archive_status.text = String(res.get("reason", "无法培养。"))
		game.sound.play("reject", 0.9)
		return
	game.economy.post("名匠培养", -float(res.get("cost", 0.0)))
	game.sound.play("confirm")
	game._toast(String(res.get("message", "名匠技艺精进。")), game.COL_GOLD)
	game._record_history("名匠培养", String(res.get("message", "")))
	game._sync_master_visuals()
	_refresh_archive()


func _toggle_chief(mid: String, post_id: String) -> void:
	var res: Dictionary = game.masters.set_chief_post(mid, post_id, game.residents)
	if not bool(res.get("ok", false)):
		archive_status.text = String(res.get("reason", "授职失败。"))
		game.sound.play("reject", 0.9)
		return
	game.sound.play("confirm")
	var msg := String(res.get("message", ""))
	game._toast(msg, game.COL_GOLD)
	game._record_history("名匠授职", msg)
	game._sync_master_visuals()
	_refresh_archive()


func _cycle_apprentice(mid: String) -> void:
	var item: Dictionary = game.masters.get_master(mid)
	if item.is_empty():
		return
	var options: Array[String] = [""]
	for person in game.masters.eligible_apprentices(mid, game.residents):
		options.append(String(person.resident_id))
	var current := String(item.get("apprentice_resident_id", ""))
	var pos := options.find(current)
	var next := options[(pos + 1) % options.size()] if pos >= 0 else options[0]
	var res: Dictionary = game.masters.assign_apprentice(mid, next, game.residents)
	if not bool(res.get("ok", false)):
		archive_status.text = String(res.get("reason", "择徒失败。"))
		game.sound.play("reject", 0.9)
		return
	game.sound.play("confirm")
	var msg := String(res.get("message", ""))
	game._toast(msg, game.COL_TEAL)
	if not next.is_empty():
		game._record_history("名匠收徒", msg)
	game._sync_master_visuals()
	_refresh_archive()


func _focus_master(resident_id: String) -> void:
	for person in game.residents:
		if String(person.resident_id) == resident_id:
			close_archive()
			game.cam_target = game._cell_to_world(person.current_cell, game.CAMERA_FOCUS_HEIGHT)
			game.cam_zoom = 7.0
			game._update_camera()
			game._toast("寻访名匠 · " + String(person.display_name), game.COL_GOLD)
			return
