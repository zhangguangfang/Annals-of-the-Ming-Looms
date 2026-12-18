extends Control
class_name GarmentDeskModal

signal submitted(result: Dictionary)
signal rejected_ritual(reason: String, penalty_exam: float)
signal closed

class RobePreviewCanvas extends Control:
	var form_id := "civil_round_collar"
	var dye_color := Color("a9352c")
	var trim_color := Color("24262b")
	var badge_type := "none"
	var use_gold := false

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var cx := w * 0.5
		# 宣纸卷轴底框
		draw_rect(Rect2(Vector2.ZERO, size), Color("efe5cc"), true)
		draw_rect(Rect2(Vector2(6, 6), size - Vector2(12, 12)), Color("9e7d47"), false, 2.0)
		draw_rect(Rect2(Vector2(12, 12), size - Vector2(24, 24)), Color("d6c39c"), false, 1.0)

		# 背景暗云纹装饰圆
		draw_circle(Vector2(cx, h * 0.44), minf(w, h) * 0.34, Color(0.84, 0.77, 0.62, 0.45))

		# 根据形制绘制明代礼服轮廓
		var top_y := h * 0.14
		var bot_y := h * 0.88
		var shoulder_w := w * 0.23
		var sleeve_w := w * 0.42
		var hem_w := w * 0.29

		match form_id:
			"scholar_dao_robe":
				hem_w = w * 0.27
				sleeve_w = w * 0.40
			"military_yesa":
				hem_w = w * 0.34
				sleeve_w = w * 0.36
			"military_padded":
				hem_w = w * 0.26
				sleeve_w = w * 0.34
				bot_y = h * 0.80
			"lady_wedding":
				hem_w = w * 0.37
				sleeve_w = w * 0.44
			_:
				pass

		var body_pts := PackedVector2Array([
			Vector2(cx - shoulder_w * 0.42, top_y),
			Vector2(cx + shoulder_w * 0.42, top_y),
			Vector2(cx + shoulder_w, top_y + h * 0.05),
			Vector2(cx + sleeve_w, top_y + h * 0.22),
			Vector2(cx + sleeve_w * 0.92, top_y + h * 0.42),
			Vector2(cx + shoulder_w * 0.86, top_y + h * 0.34),
			Vector2(cx + hem_w, bot_y),
			Vector2(cx - hem_w, bot_y),
			Vector2(cx - shoulder_w * 0.86, top_y + h * 0.34),
			Vector2(cx - sleeve_w * 0.92, top_y + h * 0.42),
			Vector2(cx - sleeve_w, top_y + h * 0.22),
			Vector2(cx - shoulder_w, top_y + h * 0.05),
		])
		draw_colored_polygon(body_pts, dye_color)
		draw_polyline(body_pts + PackedVector2Array([body_pts[0]]), Color("352b20"), 2.4, true)

		# 织金暗花斜纹（若使用金线）
		if use_gold:
			var gold_col := Color(0.96, 0.82, 0.38, 0.55)
			for i in range(5):
				var y := lerpf(top_y + h * 0.16, bot_y - h * 0.08, float(i) / 4.0)
				draw_line(Vector2(cx - hem_w * 0.65, y), Vector2(cx + hem_w * 0.65, y), gold_col, 1.5)
				draw_circle(Vector2(cx - hem_w * 0.38, y), 3.0, gold_col)
				draw_circle(Vector2(cx + hem_w * 0.38, y), 3.0, gold_col)

		# 领型与缘边差异
		if form_id == "civil_round_collar":
			# 盘领（圆领）白护领 + 玉带
			draw_arc(Vector2(cx, top_y + h * 0.04), shoulder_w * 0.38, 0.15, PI - 0.15, 20, Color("f6f1e4"), 5.5)
			draw_rect(Rect2(Vector2(cx - shoulder_w * 0.85, top_y + h * 0.43), Vector2(shoulder_w * 1.7, 10.0)), Color("d6b462"), true)
			draw_rect(Rect2(Vector2(cx - shoulder_w * 0.85, top_y + h * 0.43), Vector2(shoulder_w * 1.7, 10.0)), Color("4a381d"), false, 1.5)
		elif form_id == "scholar_dao_robe":
			# 交领右衽 + 丝绦
			draw_line(Vector2(cx - shoulder_w * 0.35, top_y), Vector2(cx + shoulder_w * 0.45, top_y + h * 0.24), trim_color, 5.5)
			draw_line(Vector2(cx + shoulder_w * 0.35, top_y), Vector2(cx - shoulder_w * 0.10, top_y + h * 0.14), trim_color, 5.5)
			draw_line(Vector2(cx - shoulder_w * 0.82, top_y + h * 0.44), Vector2(cx + shoulder_w * 0.82, top_y + h * 0.44), Color("e6d7b0"), 4.0)
		elif form_id == "military_yesa":
			# 曳撒交领 + 腰间褶裥
			draw_line(Vector2(cx - shoulder_w * 0.35, top_y), Vector2(cx + shoulder_w * 0.42, top_y + h * 0.22), Color("d5b261"), 5.0)
			var waist_y := top_y + h * 0.42
			draw_line(Vector2(cx - shoulder_w * 0.88, waist_y), Vector2(cx + shoulder_w * 0.88, waist_y), Color("d5b261"), 6.0)
			for i in range(-4, 5):
				var px := cx + float(i) * (hem_w * 0.18)
				draw_line(Vector2(px * 0.9 + cx * 0.1, waist_y + 4.0), Vector2(px, bot_y - 4.0), Color(0.15, 0.12, 0.1, 0.35), 1.5)
		elif form_id == "military_padded":
			# 军用胖袄立领对襟 + 铜扣
			draw_line(Vector2(cx, top_y + 4.0), Vector2(cx, bot_y), Color("2b2722"), 3.0)
			for i in range(4):
				var ky := top_y + h * (0.10 + float(i) * 0.12)
				draw_circle(Vector2(cx, ky), 3.6, Color("d4aa54"))
		elif form_id == "lady_wedding":
			# 立领大袖 + 马面裙门 + 霞帔
			var skirt_y := top_y + h * 0.46
			draw_rect(Rect2(Vector2(cx - hem_w * 0.32, skirt_y), Vector2(hem_w * 0.64, bot_y - skirt_y)), Color("9e2c26"), true)
			draw_rect(Rect2(Vector2(cx - hem_w * 0.32, skirt_y), Vector2(hem_w * 0.64, bot_y - skirt_y)), Color("e6c260"), false, 2.5)
			# 霞帔双带
			draw_line(Vector2(cx - shoulder_w * 0.28, top_y + 4.0), Vector2(cx - hem_w * 0.20, bot_y - 12.0), Color("e6c260"), 6.0)
			draw_line(Vector2(cx + shoulder_w * 0.28, top_y + 4.0), Vector2(cx + hem_w * 0.20, bot_y - 12.0), Color("e6c260"), 6.0)

		# 胸前补子
		if badge_type != "none":
			var bsize := Vector2(w * 0.22, w * 0.22)
			var brect := Rect2(Vector2(cx - bsize.x * 0.5, top_y + h * 0.17), bsize)
			var badge_bg := Color("c79b3b") if badge_type == "gold" else (Color("244a62") if badge_type == "civil" else Color("6c2724"))
			draw_rect(brect, badge_bg, true)
			draw_rect(brect, Color("f5d87e"), false, 2.5)
			var emblem_col := Color("fff2bd") if badge_type != "gold" else Color("a8241d")
			if badge_type == "civil" or badge_type == "gold":
				# 禽鸟翼形意象
				draw_arc(brect.get_center(), bsize.x * 0.28, PI * 1.1, PI * 1.9, 12, emblem_col, 3.0)
				draw_circle(brect.get_center() + Vector2(0, -4), 4.0, emblem_col)
			else:
				# 武兽方盾意象
				draw_rect(Rect2(brect.get_center() - Vector2(9, 7), Vector2(18, 14)), emblem_col, false, 2.5)
				draw_circle(brect.get_center(), 3.5, emblem_col)


const FORMS := [
	{"id": "civil_round_collar", "label": "文武圆领补服", "era_min": 0},
	{"id": "scholar_dao_robe", "label": "士人交领道袍", "era_min": 0},
	{"id": "military_yesa", "label": "武官曳撒", "era_min": 1},
	{"id": "military_padded", "label": "军用战袍胖袄", "era_min": 1},
	{"id": "lady_wedding", "label": "立领长袄·昏礼大袖霞帔", "era_min": 2},
]

const FABRICS := [
	{"id": "plain_cloth", "label": "素棉麻布", "base_value": 14.0},
	{"id": "colored_cloth", "label": "草木彩布", "base_value": 22.0},
	{"id": "robe_fabric", "label": "基础官用袍料", "base_value": 34.0},
	{"id": "gold_brocade", "label": "花楼织金妆花袍料", "base_value": 64.0},
]

const DYES := [
	{"id": "plain", "label": "本色素白（庶民/素服）", "color": Color("dfd5bd")},
	{"id": "crimson", "label": "茜草绯红（1–4品/昏礼）", "color": Color("a8322c")},
	{"id": "blue", "label": "蓼蓝官青（5–7品/道袍）", "color": Color("2e5874")},
	{"id": "green", "label": "槐蓝官绿（8–9品）", "color": Color("3f6e4c")},
	{"id": "black", "label": "橡碗玄色（军袍/仪仗）", "color": Color("2c2f34")},
]

const BADGES := [
	{"id": "none", "label": "无补子（民间/士人/军士）", "inv_key": ""},
	{"id": "civil", "label": "文禽补子（孔雀/白鹇等）", "inv_key": "badge"},
	{"id": "military", "label": "武兽补子（虎豹/麒麟等）", "inv_key": "badge"},
	{"id": "gold", "label": "御用一品织金仙鹤补子", "inv_key": "gold_badge"},
]

var _order: Dictionary = {}
var _inventory: Dictionary = {}
var _quality_score := 65.0
var _era_index := 0
var _civilian_bonus := 1.0

var _title_lbl: Label
var _req_lbl: Label
var _preview: RobePreviewCanvas
var _form_opt: OptionButton
var _fabric_opt: OptionButton
var _dye_opt: OptionButton
var _badge_opt: OptionButton
var _gold_chk: CheckBox
var _eval_lbl: Label
var _submit_btn: Button


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.11, 0.13, 0.12, 0.56)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 540)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f6efe0")
	style.border_color = Color("9c7c48")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	var t := Theme.new()
	t.set_color("font_color", "Label", Color("253632"))
	t.set_color("font_color", "CheckBox", Color("253632"))
	t.set_color("font_color", "OptionButton", Color("253632"))
	t.set_color("font_color", "Button", Color("f9f2e3"))
	var btn_n := StyleBoxFlat.new()
	btn_n.bg_color = Color("214b44")
	btn_n.border_color = Color("193933")
	btn_n.set_border_width_all(1)
	btn_n.set_corner_radius_all(5)
	btn_n.set_content_margin_all(8)
	t.set_stylebox("normal", "Button", btn_n)
	var btn_h := btn_n.duplicate() as StyleBoxFlat
	btn_h.bg_color = Color("2b6057")
	t.set_stylebox("hover", "Button", btn_h)
	var btn_d := btn_n.duplicate() as StyleBoxFlat
	btn_d.bg_color = Color("b7afa0")
	btn_d.border_color = Color("9e9585")
	t.set_stylebox("disabled", "Button", btn_d)
	var opt_n := StyleBoxFlat.new()
	opt_n.bg_color = Color("ede3cd")
	opt_n.border_color = Color("b79f74")
	opt_n.set_border_width_all(1)
	opt_n.set_corner_radius_all(5)
	opt_n.set_content_margin_all(6)
	t.set_stylebox("normal", "OptionButton", opt_n)
	t.set_stylebox("hover", "OptionButton", opt_n)
	panel.theme = t
	center.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	panel.add_child(root_vbox)

	var top_bar := HBoxContainer.new()
	root_vbox.add_child(top_bar)
	_title_lbl = Label.new()
	_title_lbl.text = "【自主服装设计台 · 物勒工名】"
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", Color("8f2e22"))
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "关闭 [Esc]"
	close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	top_bar.add_child(close_btn)

	_req_lbl = Label.new()
	_req_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_req_lbl.add_theme_color_override("font_color", Color("4c5b55"))
	root_vbox.add_child(_req_lbl)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	root_vbox.add_child(body)

	_preview = RobePreviewCanvas.new()
	_preview.custom_minimum_size = Vector2(280, 340)
	body.add_child(_preview)

	var form_box := VBoxContainer.new()
	form_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_box.add_theme_constant_override("separation", 10)
	body.add_child(form_box)

	_form_opt = _add_row_option(form_box, "1. 礼服形制：")
	_fabric_opt = _add_row_option(form_box, "2. 选用成料：")
	_dye_opt = _add_row_option(form_box, "3. 草木正色：")
	_badge_opt = _add_row_option(form_box, "4. 胸背补子：")

	_gold_chk = CheckBox.new()
	_gold_chk.text = "5. 织入御用金线（消耗 1 轴金线，大典/高端昏礼加分）"
	_gold_chk.toggled.connect(func(_v: bool) -> void: _refresh_state())
	form_box.add_child(_gold_chk)

	_eval_lbl = Label.new()
	_eval_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_eval_lbl.custom_minimum_size = Vector2(0, 110)
	_eval_lbl.add_theme_color_override("font_color", Color("e8dcb8"))
	form_box.add_child(_eval_lbl)

	var btn_bar := HBoxContainer.new()
	btn_bar.alignment = BoxContainer.ALIGNMENT_END
	btn_bar.add_theme_constant_override("separation", 12)
	root_vbox.add_child(btn_bar)

	_submit_btn = Button.new()
	_submit_btn.text = "物勒工名 · 落印交付"
	_submit_btn.custom_minimum_size = Vector2(210, 40)
	_submit_btn.pressed.connect(_on_submit_pressed)
	btn_bar.add_child(_submit_btn)


func _add_row_option(parent: VBoxContainer, caption: String) -> OptionButton:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := Label.new()
	lbl.text = caption
	lbl.custom_minimum_size = Vector2(115, 0)
	row.add_child(lbl)
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt.item_selected.connect(func(_i: int) -> void: _refresh_state())
	row.add_child(opt)
	return opt


func open_for_order(order: Dictionary, inventory: Dictionary, quality_score: float, era_index: int, civilian_bonus: float = 1.0) -> void:
	_order = order.duplicate(true)
	_inventory = inventory.duplicate(true)
	_quality_score = quality_score
	_era_index = era_index
	_civilian_bonus = civilian_bonus

	var is_court := String(_order.get("kind", "civilian")) == "court"
	_title_lbl.text = "【朱批敕令验看 · 物勒工名】" if is_court else "【民间礼俗定制 · 自主设计台】"
	_req_lbl.text = String(_order.get("desc", ""))

	_form_opt.clear()
	for i in range(FORMS.size()):
		var f: Dictionary = FORMS[i]
		var unlocked := int(f["era_min"]) <= _era_index or String(_order.get("req_form", "")) == String(f["id"])
		var suffix := "" if unlocked else "（未解锁）"
		_form_opt.add_item(String(f["label"]) + suffix, i)
		_form_opt.set_item_disabled(i, not unlocked)

	_fabric_opt.clear()
	for i in range(FABRICS.size()):
		var fb: Dictionary = FABRICS[i]
		var qty := int(_inventory.get(String(fb["id"]), 0))
		_fabric_opt.add_item("%s（库存 %d）" % [String(fb["label"]), qty], i)

	_dye_opt.clear()
	for i in range(DYES.size()):
		_dye_opt.add_item(String(DYES[i]["label"]), i)

	_badge_opt.clear()
	for i in range(BADGES.size()):
		var bg: Dictionary = BADGES[i]
		var key := String(bg["inv_key"])
		var extra := "" if key.is_empty() else "（库存 %d）" % int(_inventory.get(key, 0))
		_badge_opt.add_item(String(bg["label"]) + extra, i)

	# 默认预选最接近合理的项，方便玩家直接调优
	var default_form := String(_order.get("req_form", _order.get("pref_form", "scholar_dao_robe")))
	for i in range(FORMS.size()):
		if String(FORMS[i]["id"]) == default_form and not _form_opt.is_item_disabled(i):
			_form_opt.select(i)
			break
	var default_dye := String(_order.get("pref_dye", "blue"))
	for i in range(DYES.size()):
		if String(DYES[i]["id"]) == default_dye:
			_dye_opt.select(i)
			break
	_badge_opt.select(0)
	_gold_chk.button_pressed = false
	_gold_chk.text = "5. 织入御用金线（当前金线库存：%d 轴）" % int(_inventory.get("gold_thread", 0))

	visible = true
	_refresh_state()


func _current_selection() -> Dictionary:
	var f_idx := clampi(_form_opt.selected, 0, FORMS.size() - 1)
	var fb_idx := clampi(_fabric_opt.selected, 0, FABRICS.size() - 1)
	var d_idx := clampi(_dye_opt.selected, 0, DYES.size() - 1)
	var b_idx := clampi(_badge_opt.selected, 0, BADGES.size() - 1)
	return {
		"form": String(FORMS[f_idx]["id"]),
		"form_label": String(FORMS[f_idx]["label"]),
		"fabric": String(FABRICS[fb_idx]["id"]),
		"fabric_base": float(FABRICS[fb_idx]["base_value"]),
		"dye": String(DYES[d_idx]["id"]),
		"dye_color": DYES[d_idx]["color"],
		"badge": String(BADGES[b_idx]["id"]),
		"badge_inv_key": String(BADGES[b_idx]["inv_key"]),
		"gold": _gold_chk.button_pressed,
	}


func _evaluate() -> Dictionary:
	var sel := _current_selection()
	var is_court := String(_order.get("kind", "civilian")) == "court"
	var fabric_qty := int(_inventory.get(String(sel["fabric"]), 0))
	var badge_key := String(sel["badge_inv_key"])
	var badge_qty := 999 if badge_key.is_empty() else int(_inventory.get(badge_key, 0))
	var gold_qty := int(_inventory.get("gold_thread", 0))

	var missing: Array[String] = []
	if fabric_qty < 1:
		missing.append("缺少所选成料")
	if not badge_key.is_empty() and badge_qty < 1:
		missing.append("缺少对应补子")
	if bool(sel["gold"]) and gold_qty < 1:
		missing.append("缺少金线")

	var eff_quality := _quality_score
	if String(sel["fabric"]) == "gold_brocade":
		eff_quality = minf(100.0, eff_quality + 15.0)
	elif String(sel["fabric"]) == "robe_fabric":
		eff_quality = minf(100.0, eff_quality + 6.0)
	if bool(sel["gold"]):
		eff_quality = minf(100.0, eff_quality + 8.0)

	if is_court:
		var errs: Array[String] = []
		if String(sel["form"]) != String(_order.get("req_form", "")):
			errs.append("形制不合《大明会典》敕令规制")
		var req_fabrics: Array = _order.get("req_fabrics", [])
		if not req_fabrics.is_empty() and not (String(sel["fabric"]) in req_fabrics):
			errs.append("织料等级未达朝廷岁造要求")
		if not String(_order.get("req_dye", "")).is_empty() and String(sel["dye"]) != String(_order.get("req_dye", "")):
			errs.append("品级正色不符（1-4品绯、5-7品青、8-9品绿）")
		if String(sel["badge"]) != String(_order.get("req_badge", "none")):
			errs.append("文禽/武兽/织金补子错配或缺失")
		if bool(_order.get("req_gold", false)) and not bool(sel["gold"]) and String(sel["fabric"]) != "gold_brocade":
			errs.append("万历大典御用必须织入金线")
		var q_min := float(_order.get("quality_min", 70.0))
		if eff_quality < q_min:
			errs.append("成布品质 %d 低于门槛 %d（建水车赋能练丝/染坊可提品）" % [roundi(eff_quality), roundi(q_min)])
		return {
			"is_court": true,
			"sel": sel,
			"missing": missing,
			"ritual_errors": errs,
			"effective_quality": eff_quality,
			"payout": float(_order.get("payout", 45.0)),
		}
	else:
		# 民间订单礼教底线：庶民/士人不可越制使用官补
		var ritual_block := ""
		if String(_order.get("customer_rank", "commoner")) == "commoner" and String(sel["badge"]) != "none":
			ritual_block = "《大明会典》载：庶民百姓禁用文武官补，于礼不合！请取消补子。"
		elif String(_order.get("customer_rank", "commoner")) == "lady" and String(sel["badge"]) == "military":
			ritual_block = "《大明会典》载：民间昏礼吉服不可错配武兽官补，请改选无补或合礼规制。"

		var fit := 0.85
		if String(sel["form"]) == String(_order.get("pref_form", "")):
			fit += 0.35
		if String(sel["dye"]) == String(_order.get("pref_dye", "")):
			fit += 0.25
		if String(sel["fabric"]) == String(_order.get("pref_fabric", "")):
			fit += 0.15
		if bool(sel["gold"]) and String(_order.get("customer_rank", "")) == "lady":
			fit += 0.2
		fit = clampf(fit, 0.7, 1.6)
		var q_mult := clampf(0.8 + (eff_quality - 50.0) * 0.013, 0.8, 1.45)
		var era_mult := 1.0 + float(_era_index) * 0.12
		var price := roundf(float(sel["fabric_base"]) * fit * q_mult * era_mult * _civilian_bonus)
		return {
			"is_court": false,
			"sel": sel,
			"missing": missing,
			"ritual_block": ritual_block,
			"effective_quality": eff_quality,
			"fit": fit,
			"q_mult": q_mult,
			"payout": price,
		}


func _refresh_state() -> void:
	var ev := _evaluate()
	var sel: Dictionary = ev["sel"]
	_preview.form_id = String(sel["form"])
	_preview.dye_color = sel["dye_color"]
	_preview.badge_type = String(sel["badge"])
	_preview.use_gold = bool(sel["gold"]) or String(sel["fabric"]) == "gold_brocade"
	_preview.queue_redraw()

	var lines: Array[String] = []
	lines.append("预计成衣品质：%d 分" % roundi(float(ev["effective_quality"])))
	var missing: Array = ev["missing"]
	if not missing.is_empty():
		lines.append("【库料不足】" + "、".join(missing))

	if bool(ev["is_court"]):
		var errs: Array = ev["ritual_errors"]
		if errs.is_empty():
			lines.append("【礼部预核通过】合乎《大明会典》规制！落印可得补助银 %d 两，并大幅提升考成。" % roundi(float(ev["payout"])))
			_eval_lbl.add_theme_color_override("font_color", Color("236342"))
		else:
			lines.append("【朱批驳回风险】" + "；".join(errs))
			lines.append("（若强行违制提交，将被礼部驳回并扣除考成 -5！）")
			_eval_lbl.add_theme_color_override("font_color", Color("a82e24"))
		_submit_btn.disabled = not missing.is_empty()
		_submit_btn.text = "物勒工名 · 落印交旨"
	else:
		var block := String(ev.get("ritual_block", ""))
		if not block.is_empty():
			lines.append("【礼法教谕 · 禁止交付】" + block)
			_eval_lbl.add_theme_color_override("font_color", Color("a82e24"))
			_submit_btn.disabled = true
		else:
			lines.append("礼俗契合 ×%.2f | 品质倍率 ×%.2f" % [float(ev["fit"]), float(ev["q_mult"])])
			lines.append("【民间浮动估价】预计成交银两：%d 两" % roundi(float(ev["payout"])))
			_eval_lbl.add_theme_color_override("font_color", Color("8a5d1c"))
			_submit_btn.disabled = not missing.is_empty()
		_submit_btn.text = "裁绣落印 · 成交收银"

	_eval_lbl.text = "\n".join(lines)


func _on_submit_pressed() -> void:
	var ev := _evaluate()
	var missing: Array = ev["missing"]
	if not missing.is_empty():
		return
	if bool(ev["is_court"]):
		var errs: Array = ev["ritual_errors"]
		if not errs.is_empty():
			rejected_ritual.emit("礼部驳回：" + errs[0], 5.0)
			return
	else:
		if not String(ev.get("ritual_block", "")).is_empty():
			return
	visible = false
	submitted.emit({
		"order": _order,
		"selection": ev["sel"],
		"payout": float(ev["payout"]),
		"quality": float(ev["effective_quality"]),
		"is_court": bool(ev["is_court"]),
	})
