extends Node

# 序章只走一次生产示范，避免读对白或试色期间无限积粮。
const Fabric := preload("res://scripts/grid9x9_demo/FabricSpec.gd")
const BUILDS := ["grain_field", "mill", "residence", "loom"]
const SITES := [Vector2i(3, 5), Vector2i(3, 4), Vector2i(5, 4), Vector2i(5, 3)]
const HEADINGS := ["初掌织造", "开垦良田", "磨谷为粮", "安置匠户", "重开织作坊", "第一匹绯绢", "三品文官服", "礼部嘉奖",
	"经营总览", "排产预测", "置顶急单", "撤单试算", "接掌官局"]
const FINAL_STEP := 12
const WORDS := [
	"永乐七年，江南松汀。大人，旧局只剩三名匠人，三日后礼部就来验绢。\n滚轮缩放，WASD 移动。先点金框里的织造署，看看咱们的家底。",
	"八十两库银，三十份口粮。咱们先让匠人吃饱。\n点击金框或任一空地，花 10 两开田。田里收的是原粮。",
	"稻谷得磨过才能下锅。花 18 两建磨坊，咱们试磨一回。\n两份原粮磨出三份口粮。往后再引水来，还能磨得更快。",
	"这一磨，粮仓多了三份口粮。可这三名匠人，两名已在忙粮食。\n花 18 两安置匠户，落成后多两个席位。粮足才有人来投。",
	"最后一名匠人，正好能开机。花 25 两重开织作坊。\n礼部预拨了一份生丝，不必等桑树长成，今日就能上机。",
	"先看五样，丝、绢、云纹、绯色、无绣。掌柜已穿好经线。\n请在布样上选「绯」，织好这一匹，咱们就能裁袍。",
	"礼部验过绯绢了。用刚织的这一匹裁圆领袍，配上文官的禽补。\n请在「冠饰」选孔雀补。领缘可自行配色，满意了再落印。",
	"礼部来牒：「绢色端正，孔雀如生。」赏银 80 两，首件官服已收入成衣柜。\n正式接掌前，老掌柜再带你熟一熟经营总览、排产预测与撤单置顶。",
	"翻开【经营总览】：本季收支看库银粮仓，排产调度看交期利润，工坊与行情看效率市价，交付账簿看预计与实际盈亏。\n顶部资源条与敕令条始终保留，可随时对照。",
	"排产调度里有两批演练岁造单，同用织作坊。\n预计交期会把前方排队的工时一起算进去：后一批要等前一批织完，才轮到它上机。看完合卷，咱们再调顺序。",
	"内府急用乙批，可眼下甲批占着织作坊。\n请打开排产调度，点乙批的「置顶」：乙批抢先用坊，甲批已经做下的进度不会丢。",
	"若急单实在做不了，别硬撑：先在排产调度点「撤单试算」，看清能退回多少工料、要赔多少，再点「确认撤单」。\n序章演练单不计正式库银；正式官单撤单后仍须按期重排。",
	"账本看过了，急单也调过、撤过了。\n往后每季先看预警与排产预测，再决定扩产、采买与接单。接掌松汀织造局吧！"
]
const ACTIONS := ["拜会织造署", "在金框开田", "在金框建磨坊", "在金框安家", "在金框开坊", "入绘坊 · 染绢", "入绘坊 · 制衣",
	"接掌官局", "翻开经营总览", "查看排产预测", "去排产调度置顶", "去试算撤单", "接掌官局"]
const CHAPTERS := [1, 2, 2, 3, 3, 4, 5, 6, 6, 6, 7, 7, 7]

var game
var step := 0
var site: Vector2i
var panel := PanelContainer.new()
var heading := Label.new()
var words := Label.new()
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

func start(host) -> void:
	game = host
	game.hud_root.add_child(panel)
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.position = Vector2(14, 226)
	panel.custom_minimum_size = Vector2(310, 0)
	panel.add_theme_stylebox_override("panel", game._style_box(game.COL_PAPER, game.COL_GOLD, 2, 9, 22, 14, true))
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	row.add_child(game._make_seal("掌\n柜", game.COL_CINNABAR, Vector2(48, 65), 20))
	var text := VBoxContainer.new()
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 9)
	row.add_child(text)
	heading.add_theme_font_override("font", game.font_serif)
	heading.add_theme_font_size_override("font_size", 17)
	heading.add_theme_color_override("font_color", game.COL_CINNABAR)
	text.add_child(heading)
	words.add_theme_font_size_override("font_size", 16)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(words)
	var buttons := VBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	row.add_child(buttons)
	action.custom_minimum_size = Vector2(185, 52)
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
	_show_step()

func _show_step() -> void:
	heading.text = "%s  %d / 7  ·  敕令暂缓" % [HEADINGS[step], CHAPTERS[step]]
	words.text = WORDS[step]
	action.text = ACTIONS[step]
	skip.visible = step < FINAL_STEP
	outline.visible = step < 5
	if step >= 5:
		return
	site = game.OFFICE_CELLS.front()
	if step > 0:
		game.selected_build_id = BUILDS[step - 1]
		site = SITES[step - 1]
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

func click(cell: Vector2i) -> void:
	if step == 0:
		if not cell in game.OFFICE_CELLS:
			return
	elif step <= 4:
		if not game._build_at(cell, BUILDS[step - 1]):
			return
		if step == 2:
			game._produce_cycle("grain_field", false)
			game._produce_cycle("mill", false)
		if step == 3:
			game._process_construction(game.HOUSE_CONSTRUCTION_SECONDS)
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
	if step >= 7:
		game._record_history("序章 · 出师掌局", "老掌柜倾囊相授，首件孔雀圆领补服入库，受命接掌松汀织造局。")
	_cleanup_tutorial_jobs()
	if game.economy_panel.visible:
		game.economy_panel.close()
	panel.hide()
	panel.queue_free()
	outline.queue_free()
	game.prologue = null
	game._reset_camera()
	if step >= 7:
		game.active_build_cat = "weaving"
		game.selected_build_id = "embroidery_tailor"
	else:
		game._select_first_available_building()
	game._rebuild_dock_cards()
	game._refresh_all_ui()
	game._refresh_hover(true)
	queue_free()
