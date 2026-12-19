extends Node

# 序章只走一次生产示范，避免读对白或试色期间无限积粮。
const Fabric := preload("res://scripts/grid9x9_demo/FabricSpec.gd")
const BUILDS := ["grain_field", "mill", "residence", "loom"]
const SITES := [Vector2i(3, 5), Vector2i(3, 4), Vector2i(5, 4), Vector2i(5, 3)]
const HEADINGS := ["松汀来牒", "开垦良田", "磨谷为粮", "安置匠户", "重开织作坊", "第一匹绯绢", "三品文官服", "礼部嘉奖",
	"经营总览", "排产预测", "置顶急单", "撤单试算", "接掌官局"]
const FINAL_STEP := 12
const WORDS := [
	"永乐七年，江南松汀。朝廷营建北京，江南的丝船也一艘艘往北去。你奉命重开织造局，进门却听不见一声机杼。\n老掌柜捧来公文。「三日后礼部验样，局里只剩三名匠人。大人，请随我去织造署看看。」",
	"库银八十两，口粮三十份。你问织机在哪儿，掌柜却推窗指向荒田。\n「人吃饱了，梭子才跑得动。先拨十两银，派一人下田。点金框，或另挑块空地。」",
	"谷穗沉甸甸的，灶上却还冷着。掌柜捻开一粒谷子，吹掉掌心的糠。\n「原粮得磨过才能下锅。拨十八两建水力磨坊。一年工期，咱们快看一遍。落成后请一人来磨第一斗。」",
	"饭香飘出院墙，门外来了两户问工的人家。田里一人，磨坊一人，余下一人还要看织机。\n「拨十八两，起一座匠坊四合院。屋子先留好，等季末发过粮，再迎新人。」",
	"掌柜从箱底取出一把旧梭，梭柄磨得发亮。「当年松汀的绢，隔着一层还读得出字。」\n拨二十五两，请最后一名匠人重开织作坊。礼部预拨了试样用的生丝，今日就能上机。",
	"经线已经穿好。掌柜抖开官样，窗下浮出一朵朵如意云。\n「丝作料，织成绢，提云纹，染绯色，布面不加绣。请在布样上选『绯』，再交样。」",
	"绯绢刚下机，掌柜便递来一方孔雀补。「文官衣上绣禽，武官绣兽。这位是三品文官，胸前当用孔雀。」\n用刚织的绢裁圆领袍，在「冠饰」选孔雀补。领缘由你配色，满意再落印。",
	"驿使送回批牒。「绢色端正，孔雀如生。」八十两赏银入账，第一件补服也收进了成衣柜。\n你刚要收印，掌柜又抱来一摞账本。「一件做得好，十二件能按时交吗？」",
	"掌柜将两张练手的单子夹进账簿。「先算养得起几个人，再算接得下几匹绢。」\n翻开「经营总览」，看本季收支与预警。工坊与行情能查效率、市价，交付账簿可核对盈亏。看完请合卷。",
	"甲、乙两批各三匹绢，同用一座织作坊。你算每批六秒，掌柜却在乙批旁写了十二。\n「一台机子，哪能同时织两匹？去『排产调度』看预计交期，算上等机的工夫，再合卷。」",
	"门外马蹄声急，内府催取乙批。织机上的甲批才起了个头。\n「请到排产调度，点后一单的『置顶』，让乙批先织。甲批做过的工夫会留下，回头接着做。」",
	"又有一张停织的手令送进来。掌柜按住账页。「拆了经线，有些料可就收不回来了。」\n点「撤单试算」，看清退料与赔付，再点「确认撤单」。演练不扣库银，正式官单撤下后还须按期重排。",
	"暮色里，巷子那头终于响起了机杼声。掌柜把旧梭留在案上，向你拱了拱手。\n「接印后，两封敕令就要开计了。趁匠户来投，先备裁缝成衣坊。往后松汀的灯火，就托给大人了。」"
]
# 札记随剧情翻页，也可自行前后翻阅。翻页不改变实操进度。
const NOTES := [
	["织造署", "朝廷每年定额征织，称为「岁造」。接掌后点织造署查看敕令，按期交付可提高朝廷考成。现在用滚轮缩放，WASD 移动，点金框拜会。"],
	["田与粮", "田地和麦田每轮各产 2 份原粮。每名匠人每季领 2 份口粮、2 两工钱。断粮会有人出走，单有谷子还养不活匠人。"],
	["水与磨", "水力磨坊每轮把 2 份原粮磨成 3 份口粮。磨坊须紧邻河道，通水提速 30%，周围 5×5 的田地和麦田增产 30%。田地临水另快 25%。"],
	["匠籍", "匠坊四合院落成增加 2 个席位。季末发粮后，余粮够再吃一季半，才有新匠入籍。村宅、民房只作街景，不增加席位。"],
	["棉麻与素布", "织作坊用 1 份棉花或苎麻织 1 匹素布，可裁常服。先建田地，再点击田地改种麦田、棉田或麻田。正式排产缺原料时，可花库银补购。"],
	["染坊与彩布", "永乐开局 45 秒后可建草木染坊。沿河留出四格，按 R 让水口朝河。空闲时染坊采制染料，有了素布和染料便能染出彩布。"],
	["蚕丝与补子", "开局 120 秒后，蚕室产蚕茧，缫丝坊把茧制成生丝。生丝配染料，送织作坊成袍料，送裁缝成衣坊绣补子。成衣也在这里缝制。"],
	["仓库与官仓", "接掌后可建一格的仓库或四格的官仓。两处共用库存，点建筑再选「查看库房总账」，就能盘点原料、布匹和成衣。"],
	["民单与库银", "市集摊位每座多容 2 笔民单。接掌后点市集「查看民单」，交货赚银，拿来发工钱、起新坊、补原料。"],
	["工期与用料", "排产先用花色相符的现布。普通绢每 3 匹合用一份丝料，染色另需染料。相同的料，赶工能省时间，却要添银、减品质。"],
	["金线与提花", "万历时可领内府金线，也可在排产时补购。把织作坊升为提花坊，挽花工与织手两人合织金锦。裁缝成衣坊还可用金线绣织金补。"],
	["先看人手", "撤单前先查工坊，缺人时添一座空坊也无用。给匠户留足口粮，等季末招来新人。接掌后点已建房舍，可在左侧查看用途与建造花费。"],
	["永乐双敕令", "岁造交官青云纹丝绢，朝会交绯红孔雀补服，各 12 件。两单颜色不同。先看敕令备料，第三阶开放后再排丝织单。空格可暂停。"]
]
const ACTIONS := ["拜会织造署", "在金框开田", "在金框建磨坊", "在金框安家", "在金框开坊", "入绘坊 · 染绢", "入绘坊 · 制衣",
	"随掌柜查账", "翻开经营总览", "查看排产预测", "去排产调度置顶", "去试算撤单", "接掌官局"]

var game
var step := 0
var site: Vector2i
var panel := PanelContainer.new()
var heading := Label.new()
var words := Label.new()
var banner := TextureRect.new()
var note_title := Label.new()
var note := Label.new()
var note_page := 0
var prev_note := Button.new()
var next_note := Button.new()
var action := Button.new()
var skip := Button.new()
var outline := Node3D.new()
var marker: Label3D
var bars: Array[MeshInstance3D] = []
var rescued := false
var woven := {}
var supplies := {"raw_silk": 1, "badge": 1}
var tutorial_jobs: Array[Dictionary] = []
var _panel_for_step := -1

func start(host, skip_first := false) -> void:
	game = host
	game.build_hint.hide()
	game.hud_root.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = Vector2(14, 188)
	panel.custom_minimum_size = Vector2(414, 0)
	panel.minimum_size_changed.connect(panel.reset_size)
	panel.add_theme_stylebox_override("panel", game._style_box(game.COL_PAPER, game.COL_GOLD, 2, 9, 22, 14, true))
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	row.add_child(header)
	header.add_child(game._make_seal("掌柜", game.COL_CINNABAR, Vector2(56, 36), 20))
	heading.add_theme_font_override("font", game.font_serif)
	heading.add_theme_font_size_override("font_size", 23)
	heading.add_theme_color_override("font_color", game.COL_CINNABAR)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var paused_notice := Label.new()
	paused_notice.text = "敕令暂缓"
	paused_notice.add_theme_color_override("font_color", game.COL_TEAL)
	header.add_child(paused_notice)
	banner.texture = preload("res://assets/events/era_yongle.png")
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	banner.custom_minimum_size.y = 108
	row.add_child(banner)
	words.add_theme_font_size_override("font_size", 19)
	words.add_theme_color_override("font_color", game.COL_INK)
	words.add_theme_constant_override("line_spacing", 3)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(words)
	_build_notes(row)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	row.add_child(buttons)
	action.custom_minimum_size = Vector2(185, 52)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action.add_theme_font_size_override("font_size", 20)
	action.add_theme_stylebox_override("normal", game._style_box(game.COL_TEAL, game.COL_GOLD))
	action.add_theme_color_override("font_color", game.COL_IVORY)
	action.pressed.connect(advance)
	buttons.add_child(action)
	skip.text = "跳过序章"
	skip.pressed.connect(finish)
	buttons.add_child(skip)
	game.economy.prioritized.connect(_on_prioritized)
	game.economy.cancelled.connect(_on_cancelled)
	game.economy_panel.closed.connect(_on_panel_closed)
	game.cam_zoom = 10.8
	game._update_camera()
	game.add_child(outline)
	marker = game._attach_3d_label(outline, "", 0.0, Color("ffe099"))
	marker.pixel_size = 0.061
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffe29a")
	mat.no_depth_test = true
	for i in 4:
		var bar := MeshInstance3D.new()
		bar.mesh = BoxMesh.new()
		bar.material_override = mat
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		outline.add_child(bar)
		bars.append(bar)
	if skip_first:
		step = 1
	_show_step()

func _build_notes(row: VBoxContainer) -> void:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", game._style_box(game.COL_PAPER_DEEP, game.COL_BORDER, 1, 5, 10, 9))
	row.add_child(frame)
	var body := VBoxContainer.new()
	frame.add_child(body)
	var nav := HBoxContainer.new()
	body.add_child(nav)
	nav.add_child(prev_note)
	nav.add_child(note_title)
	nav.add_child(next_note)
	prev_note.text = "上页"
	next_note.text = "下页"
	prev_note.pressed.connect(func(): _show_note(note_page - 1))
	next_note.pressed.connect(func(): _show_note(note_page + 1))
	note_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_title.add_theme_font_size_override("font_size", 18)
	note_title.add_theme_color_override("font_color", game.COL_TEAL)
	note.add_theme_font_size_override("font_size", 17)
	note.add_theme_color_override("font_color", game.COL_INK)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(note)

func _show_note(page: int) -> void:
	note_page = posmod(page, NOTES.size())
	note_title.text = "札记 · %s  %d/%d" % [NOTES[note_page][0], note_page + 1, NOTES.size()]
	note.text = NOTES[note_page][1]

func _show_step() -> void:
	banner.visible = step == 0
	heading.text = "%s  %d/%d" % [HEADINGS[step], step + 1, FINAL_STEP + 1]
	words.text = WORDS[step]
	_show_note(step)
	action.text = ACTIONS[step]
	skip.visible = step < FINAL_STEP
	outline.visible = step < 5
	if step >= 5:
		return
	site = game.OFFICE_CELLS.front()
	if step > 0:
		game.selected_build_id = BUILDS[step - 1]
		site = SITES[step - 1] + game.town_offset
		while game.occupied.has(site):
			site.x = (site.x + 1) % game.GRID_N
	marker.position.y = 11.5 if step == 0 else 5.4
	marker.text = ("织造署" if step == 0 else String(game.building_specs_by_id[game.selected_build_id].label)) + "\n▼"
	var side: float = game.CELL_M * (2 if step == 0 else 1)
	outline.position = game._cell_to_world(site, 0.25)
	if step == 0:
		outline.position += Vector3(1, 0, 1) * game.CELL_M * 0.5
	for i in 4:
		var bar := bars[i]
		bar.rotation.y = i * PI / 2
		bar.position = bar.basis.z * side * 0.5
		bar.scale = Vector3(side + 0.26, 0.18, 0.46)
	game._refresh_hover(true)

# 序章压缩演示一整年的工程，阅读与营建都不消耗正式敕令时限。
const DEMO_YEAR := 2.5
var site_time := 0.0

func advance_site(delta: float) -> void:
	if site_time <= 0.0:
		return
	var elapsed := minf(site_time, delta)
	site_time -= elapsed
	game._process_construction(elapsed * game._year_seconds() / DEMO_YEAR)
	if site_time > 0.0:
		return
	if step == 2:
		game._produce_cycle("grain_field", false)
		game._produce_cycle("mill", false)
	action.disabled = false
	game._refresh_all_ui()
	step += 1
	_show_step()


func click(cell: Vector2i) -> void:
	if site_time > 0.0:
		return
	if step == 0:
		if not cell in game.OFFICE_CELLS:
			return
	elif step <= 4:
		if not game._build_at(cell, BUILDS[step - 1]):
			return
		if game.occupied[cell].has("construction_remaining"):
			site_time = DEMO_YEAR
			action.disabled = true
			action.text = "营建一年 · 加速演示"
			outline.hide()
			return
		game._refresh_all_ui()
	else:
		return
	step += 1
	_show_step()

func advance() -> void:
	if step < 5:
		click(site)
	elif step < 7:
		open_desk()
	elif step == 7:
		_begin_economy_lesson()
	elif step == 8:
		_open_ledger(0)
	elif step == 9:
		_open_ledger(1)
	elif step == 10:
		_open_ledger(1)
	elif step == 11:
		_open_ledger(1)
	else:
		finish()


func _begin_economy_lesson() -> void:
	step = 8
	_spawn_tutorial_jobs()
	game.sound.play("confirm")
	_show_step()


func _spawn_tutorial_jobs() -> void:
	if not tutorial_jobs.is_empty():
		return
	var titles := ["礼部岁造 · 云纹绯绢（甲批）", "内府急用 · 云纹绯绢（乙批）"]
	var spec: Dictionary = Fabric.normalize({"material": "silk", "weave": "juan", "jacquard": "cloud", "dye": "crimson", "embroidery": "none"})
	for title in titles:
		var order: Dictionary = {"title": title, "kind": "court", "order_type": "fabric", "batch_qty": 3, "remaining": 999.0}
		var sel: Dictionary = {"order_type": "fabric", "fabric_spec": spec, "badge_inv_key": "", "gold": false, "form": "", "form_label": "官造匹料"}
		var result: Dictionary = {"order": order, "selection": sel, "is_court": true, "is_fabric_order": true, "payout": 45.0, "quality": 80.0, "mode": 0}
		var plan: Dictionary = game.economy.quote(result)
		plan.order = order
		plan["tutorial"] = true
		game.production_queue.append(plan)
		tutorial_jobs.append(plan)


func _open_ledger(tab: int) -> void:
	_panel_for_step = step
	game.economy_panel.open()
	game.economy_panel.show_tab(tab)


func panel_hint() -> String:
	match step:
		8: return "序章 · 读完收支与预警后合卷"
		9: return "序章 · 看两批订单的含排队交期后合卷"
		10: return "序章 · 请点后一单的「置顶」"
		11: return "序章 · 点「撤单试算」再「确认撤单」"
	return ""


func _on_panel_closed() -> void:
	if _panel_for_step != step:
		return
	_panel_for_step = -1
	if step == 8:
		step = 9
		_show_step()
	elif step == 9:
		step = 10
		_show_step()
	else:
		_show_step()


func _on_prioritized(job: Dictionary) -> void:
	if step == 10 and bool(job.get("tutorial", false)):
		step = 11
		game.sound.play("confirm", 1.1)
		_show_step()


func _on_cancelled(job: Dictionary) -> void:
	if step == 11 and bool(job.get("tutorial", false)):
		step = FINAL_STEP
		game.sound.play("confirm", 0.9)
		_show_step()


func _cleanup_tutorial_jobs() -> void:
	for job in tutorial_jobs:
		game.production_queue.erase(job)
	tutorial_jobs.clear()

func open_desk() -> void:
	var fabric := step == 5
	var order: Dictionary = (game.court_fabric_order if fabric else game.court_order).duplicate(true)
	order.erase("_batch_id")
	order["lesson"] = true
	order["title"] = "初掌织造 · " + ("云纹绯绢" if fabric else "孔雀圆领补服")
	order["batch_qty"] = 1
	order["payout"] = 0 if fabric else 80
	order["req_fabric_spec"] = game.court_order.req_fabric_spec.duplicate() if fabric else woven.duplicate()
	# 官拨生丝只在本单折算成一匹可试染的坯绢，不混入正式仓账。
	var stock := supplies.duplicate()
	if fabric:
		stock["robe_fabric"] = stock.raw_silk
	game.desk_modal.open_for_order(order, stock, 75.0, 0)
	game.desk_modal.begin_lesson(fabric)

func submitted(result: Dictionary) -> void:
	if step == 5:
		woven = result.selection.fabric_spec.duplicate()
		supplies.raw_silk -= 1
		supplies["robe_fabric"] = 1
	elif step == 6:
		supplies.robe_fabric -= 1
		supplies.badge -= 1
		game.economy.post("序章赏银", result.payout)
		game._refresh_all_ui()
	else:
		return
	step += 1
	_show_step()

func finish() -> void:
	advance_site(site_time)
	if step >= 7:
		game._record_history("序章 · 出师掌局", "老掌柜倾囊相授，首件孔雀圆领补服入库，受命接掌松汀织造局。")
	_cleanup_tutorial_jobs()
	if game.economy_panel.visible:
		game.economy_panel.close()
	panel.hide()
	panel.queue_free()
	outline.queue_free()
	game.prologue = null
	game.build_hint.visible = not game.build_window.visible and bool(Settings.get_value("show_hint_panel"))
	game._reset_camera()
	if step >= 7:
		game.active_build_cat = "crafts"
		game.selected_build_id = "embroidery_tailor"
	else:
		game._select_first_available_building()
	game._rebuild_dock_cards()
	game._refresh_all_ui()
	game._refresh_hover(true)
	queue_free()
