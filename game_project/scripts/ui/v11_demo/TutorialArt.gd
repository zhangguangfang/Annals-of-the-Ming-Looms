extends Control

## 掌柜教习的步骤插画：全部用 Godot 画布绘制，保持与宣纸 / 朱印界面一致的质感。

var art_id := "seal"
var display_font: Font = null

const INK := Color("#2f2419")
const INK_SOFT := Color("#6b5740")
const CINNABAR := Color("#a52d25")
const CINNABAR_DEEP := Color("#77211b")
const GOLD := Color("#c5a05b")
const GOLD_DEEP := Color("#8f6d36")
const PAPER := Color("#f8f1e1")
const PAPER_DEEP := Color("#ebddc0")
const TEAL := Color("#285248")
const TEAL_DEEP := Color("#1b3a34")
const GREEN_OK := Color("#2f6e4a")
const OUTLINE := Color("#4a3928")

var _scroll_texture: Texture2D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	if _scroll_texture == null and ResourceLoader.exists("res://Fuyue_City/Art/Model/Yunjian_scroll.png"):
		_scroll_texture = load("res://Fuyue_City/Art/Model/Yunjian_scroll.png") as Texture2D


func set_art(id: String) -> void:
	art_id = id
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 40.0 or h < 40.0:
		return
	match art_id:
		"scroll":
			_draw_scroll(w, h)
		"flow":
			_draw_flow(w, h)
		"robe":
			_draw_robe_step(w, h)
		"blind":
			_draw_blind(w, h)
		"receipt":
			_draw_receipt(w, h)
		"compendium":
			_draw_compendium(w, h)
		"people":
			_draw_people(w, h)
		_:
			_draw_final_seal(w, h)


# ---------------------------------------------------------------- 通用绘制

func _ui_font() -> Font:
	return display_font if display_font != null else ThemeDB.fallback_font


func _text(pos: Vector2, text: String, size_px: int, color: Color, width: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT, serif: bool = false) -> void:
	var font: Font = _ui_font() if serif else ThemeDB.fallback_font
	draw_string(font, pos, text, align, width, size_px, color)


func _box(rect: Rect2, fill: Color, border: Color, border_width: int = 1, radius: int = 6) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)


func _stroke(points: PackedVector2Array, color: Color, width: float = 1.5) -> void:
	if points.is_empty():
		return
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, color, width, true)


func _queue_mark(origin: Vector2, unit: float, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for item in pts:
		var v: Vector2 = item
		out.append(origin + v * unit)
	return out


func _stamp(center: Vector2, text: String, color: Color, box_size: Vector2, angle: float, font_size: int) -> void:
	draw_set_transform(center, angle, Vector2.ONE)
	var rect := Rect2(-box_size * 0.5, box_size)
	_box(rect, Color(color.r, color.g, color.b, 0.08), color, 2, 3)
	_box(rect.grow(-3.0), Color.TRANSPARENT, Color(color.r, color.g, color.b, 0.65), 1, 2)
	_text(Vector2(-box_size.x * 0.5, font_size * 0.36), text, font_size, color, box_size.x, HORIZONTAL_ALIGNMENT_CENTER, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_robe(origin: Vector2, unit: float, tint: Color, round_collar: bool = false, badge: bool = false, motif: bool = false, cloud_gold: bool = false) -> void:
	var sleeve_l := _queue_mark(origin, unit, [
		Vector2(-25, -59), Vector2(-53, -67), Vector2(-84, -37), Vector2(-78, 3),
		Vector2(-52, 25), Vector2(-29, 7)
	])
	var sleeve_r := _queue_mark(origin, unit, [
		Vector2(25, -59), Vector2(53, -67), Vector2(84, -37), Vector2(78, 3),
		Vector2(52, 25), Vector2(29, 7)
	])
	draw_colored_polygon(sleeve_l, tint.darkened(0.08))
	draw_colored_polygon(sleeve_r, tint.darkened(0.08))
	_stroke(sleeve_l, OUTLINE, 1.4 * unit)
	_stroke(sleeve_r, OUTLINE, 1.4 * unit)

	var body := _queue_mark(origin, unit, [
		Vector2(-28, -61), Vector2(28, -61), Vector2(34, 7), Vector2(52, 94),
		Vector2(0, 102), Vector2(-52, 94), Vector2(-34, 7)
	])
	draw_colored_polygon(body, tint)
	_stroke(body, OUTLINE, 1.4 * unit)

	if motif:
		var accent := Color("#efd486") if cloud_gold else tint.lightened(0.36)
		accent.a = 0.72 if cloud_gold else 0.55
		for i in 3:
			var row_y := 28.0 + float(i) * 22.0
			var left_arc := Vector2(origin.x - 23.0 * unit, origin.y + row_y * unit)
			var right_arc := Vector2(origin.x + 23.0 * unit, origin.y + row_y * unit)
			draw_arc(left_arc, 9.0 * unit, PI * 0.12, PI * 0.88, 12, accent, 1.5 * unit, true)
			draw_arc(right_arc, 9.0 * unit, PI * 0.12, PI * 0.88, 12, accent, 1.5 * unit, true)

	# 领口
	if round_collar:
		draw_arc(origin + Vector2(0.0, -52.0) * unit, 18.0 * unit, 0.0, TAU, 24, Color("#f1e5cc"), 6.0 * unit, true)
		draw_arc(origin + Vector2(0.0, -52.0) * unit, 18.0 * unit, 0.0, TAU, 24, OUTLINE, 1.0 * unit, true)
	else:
		var collar_l := _queue_mark(origin, unit, [
			Vector2(-23, -61), Vector2(-7, -53), Vector2(14, -16), Vector2(4, -6), Vector2(-21, -43)
		])
		var collar_r := _queue_mark(origin, unit, [
			Vector2(23, -61), Vector2(7, -53), Vector2(-14, -16), Vector2(-4, -6), Vector2(21, -43)
		])
		draw_colored_polygon(collar_l, Color("#f1e5cc"))
		draw_colored_polygon(collar_r, Color("#f1e5cc"))
		_stroke(collar_l, OUTLINE, 1.0 * unit)
		_stroke(collar_r, OUTLINE, 1.0 * unit)

	# 袖口与下摆镶边
	draw_line(origin + Vector2(-82, -2) * unit, origin + Vector2(-55, 14) * unit, GOLD, 2.6 * unit, true)
	draw_line(origin + Vector2(82, -2) * unit, origin + Vector2(55, 14) * unit, GOLD, 2.6 * unit, true)
	draw_line(origin + Vector2(-48, 88) * unit, origin + Vector2(48, 88) * unit, GOLD, 2.5 * unit, true)

	# 腰带
	draw_rect(Rect2(origin + Vector2(-39, -1) * unit, Vector2(78, 11) * unit), Color("#b28d54") if round_collar else tint.darkened(0.28))
	draw_rect(Rect2(origin + Vector2(-39, -1) * unit, Vector2(78, 11) * unit), OUTLINE, false, 1.0 * unit)

	# 胸补
	if badge:
		var badge_size := 34.0 * unit
		var brect := Rect2(origin + Vector2(-17, 22) * unit, Vector2(badge_size, badge_size))
		draw_rect(brect, Color("#ecd9b2"))
		draw_rect(brect, GOLD, false, 1.8 * unit)
		draw_circle(brect.get_center(), 5.6 * unit, Color("#b97943"))
		draw_arc(brect.get_center(), 10.5 * unit, 0.0, TAU, 18, Color("#8c5e31"), 1.2 * unit, true)

	# 衣架与颈部
	draw_line(origin + Vector2(-22, -73) * unit, origin + Vector2(22, -73) * unit, GOLD, 2.0 * unit, true)
	draw_circle(origin + Vector2(0, -86) * unit, 13.0 * unit, Color("#d9b99b"))
	draw_circle(origin + Vector2(0, -86) * unit, 13.0 * unit, OUTLINE, false, 1.2 * unit, true)


func _draw_bust(center: Vector2, scale_px: float, robe_color: Color, hat_kind: String) -> void:
	# 肩与衣身
	var shoulder := _queue_mark(center, scale_px, [
		Vector2(-42, 64), Vector2(-30, 30), Vector2(-13, 20), Vector2(13, 20),
		Vector2(30, 30), Vector2(42, 64)
	])
	draw_colored_polygon(shoulder, robe_color)
	_stroke(shoulder, OUTLINE, 1.3 * scale_px)
	draw_line(center + Vector2(-30, 32) * scale_px, center + Vector2(30, 32) * scale_px, Color(1, 1, 1, 0.18), 1.0 * scale_px)
	# 颈与头
	draw_rect(Rect2(center + Vector2(-7, 12) * scale_px, Vector2(14, 10) * scale_px), Color("#d6b08d"))
	draw_circle(center + Vector2(0, -4) * scale_px, 21.0 * scale_px, Color("#e2bd9b"))
	draw_circle(center + Vector2(0, -4) * scale_px, 21.0 * scale_px, OUTLINE, false, 1.2 * scale_px)
	draw_circle(center + Vector2(-7, -5) * scale_px, 1.8 * scale_px, OUTLINE)
	draw_circle(center + Vector2(7, -5) * scale_px, 1.8 * scale_px, OUTLINE)
	draw_arc(center + Vector2(0, 2) * scale_px, 7.0 * scale_px, PI * 0.18, PI * 0.82, 10, Color("#8c5e48"), 1.2 * scale_px, true)
	# 发际与冠帽
	draw_arc(center + Vector2(0, -6) * scale_px, 21.0 * scale_px, PI * 1.05, PI * 1.95, 16, Color("#2f2620"), 6.0 * scale_px, true)
	match hat_kind:
		"official":
			draw_rect(Rect2(center + Vector2(-19, -34) * scale_px, Vector2(38, 15) * scale_px), Color("#22262a"))
			draw_rect(Rect2(center + Vector2(-19, -34) * scale_px, Vector2(38, 15) * scale_px), Color("#0f1113"), false, 1.0 * scale_px)
			draw_rect(Rect2(center + Vector2(-45, -27) * scale_px, Vector2(22, 5) * scale_px), Color("#22262a"))
			draw_rect(Rect2(center + Vector2(23, -27) * scale_px, Vector2(22, 5) * scale_px), Color("#22262a"))
		"farmer":
			draw_colored_polygon(_queue_mark(center, scale_px, [
				Vector2(-39, -20), Vector2(0, -42), Vector2(39, -20), Vector2(0, -13)
			]), Color("#c7a25d"))
			_stroke(_queue_mark(center, scale_px, [
				Vector2(-39, -20), Vector2(0, -42), Vector2(39, -20), Vector2(0, -13)
			]), Color("#725a2f"), 1.2 * scale_px)
		_:
			draw_rect(Rect2(center + Vector2(-21, -35) * scale_px, Vector2(42, 22) * scale_px), Color("#35564c"))
			draw_rect(Rect2(center + Vector2(-21, -35) * scale_px, Vector2(42, 22) * scale_px), Color("#162d28"), false, 1.0 * scale_px)
			draw_line(center + Vector2(-12, -35) * scale_px, center + Vector2(-12, -13) * scale_px, Color(1, 1, 1, 0.20), 1.0 * scale_px)


# ---------------------------------------------------------------- 各步插画

func _draw_scroll(w: float, h: float) -> void:
	var top := 6.0
	var img_h := 208.0
	if _scroll_texture == null and ResourceLoader.exists("res://Fuyue_City/Art/Model/Yunjian_scroll.png"):
		_scroll_texture = load("res://Fuyue_City/Art/Model/Yunjian_scroll.png") as Texture2D
	if _scroll_texture != null:
		var tex_w := float(_scroll_texture.get_width())
		var tex_h := float(_scroll_texture.get_height())
		var src_w := tex_h * (w / img_h)
		var src_x := maxf(0.0, (tex_w - src_w) * 0.5)
		draw_texture_rect_region(_scroll_texture, Rect2(0, top, w, img_h), Rect2(src_x, 0, src_w, tex_h))
	else:
		_box(Rect2(0, top, w, img_h), Color("#d9d1b6"), GOLD, 1, 3)
	_box(Rect2(0, top, w, img_h), Color.TRANSPARENT, Color("#a9844b"), 2, 3)
	draw_rect(Rect2(2, top + img_h - 36, w - 4, 34), Color(0.10, 0.14, 0.12, 0.74))
	_text(Vector2(0, top + img_h - 12), "松汀 · 官营织造局", 16, Color("#fbf0d3"), w, HORIZONTAL_ALIGNMENT_CENTER, true)
	_stamp(Vector2(w - 37, top + 35), "接印", CINNABAR, Vector2(52, 32), -0.11, 14)
	_text(Vector2(0, top + img_h + 29), "永乐七年 · 一印在手，百工待兴", 13, INK_SOFT, w, HORIZONTAL_ALIGNMENT_CENTER, false)

	var metrics := [["银", "库银"], ["匠", "匠人"], ["考", "考成"], ["礼", "礼序"]]
	var gap := 6.0
	var card_w := (w - gap * 3.0) / 4.0
	var card_y := top + img_h + 44.0
	for i in metrics.size():
		var rect := Rect2(float(i) * (card_w + gap), card_y, card_w, 72.0)
		_box(rect, PAPER, Color("#c9a96c"), 1, 5)
		draw_circle(rect.get_center() + Vector2(0, -12), 17, Color("#f0e3c6"))
		draw_arc(rect.get_center() + Vector2(0, -12), 17, 0.0, TAU, 20, GOLD, 1.2, true)
		_text(Vector2(rect.position.x, rect.position.y + 27), String(metrics[i][0]), 16, CINNABAR_DEEP, card_w, HORIZONTAL_ALIGNMENT_CENTER, true)
		_text(Vector2(rect.position.x, rect.position.y + 58), String(metrics[i][1]), 11, INK_SOFT, card_w, HORIZONTAL_ALIGNMENT_CENTER, false)
	_text(Vector2(0, h - 16), "四维并举 · 才有后面八课", 12, GOLD_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, false)


func _draw_flow(w: float, h: float) -> void:
	_text(Vector2(0, 23), "备料 · 成布 · 成衣", 15, CINNABAR_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, true)
	var nodes := [
		["农圃", "棉 · 麻 · 染料", Color("#6d8659"), "田"],
		["织机坊", "纺纱织布", Color("#3d6b60"), "织"],
		["裁绣成衣坊", "裁衣 · 绣补", Color("#8c4a3e"), "裁"],
	]
	var y0 := 40.0
	var card_h := 72.0
	var gap := 26.0
	for i in nodes.size():
		var y := y0 + float(i) * (card_h + gap)
		var rect := Rect2(4, y, w - 8, card_h)
		_box(rect, PAPER, Color("#c9a96c"), 1, 7)
		var node_color: Color = nodes[i][2]
		draw_circle(Vector2(39, y + card_h * 0.5), 18, node_color)
		draw_arc(Vector2(39, y + card_h * 0.5), 18, 0.0, TAU, 24, GOLD, 1.4, true)
		_text(Vector2(21, y + card_h * 0.5 + 5), String(nodes[i][3]), 15, Color("#fbf2dc"), 36, HORIZONTAL_ALIGNMENT_CENTER, true)
		_text(Vector2(68, y + 31), String(nodes[i][0]), 17, INK, w - 76, HORIZONTAL_ALIGNMENT_LEFT, true)
		_text(Vector2(68, y + 54), String(nodes[i][1]), 12, INK_SOFT, w - 76, HORIZONTAL_ALIGNMENT_LEFT, false)
		if i < nodes.size() - 1:
			var ax := 39.0
			var ay := y + card_h + 3.0
			draw_line(Vector2(ax, ay), Vector2(ax, ay + 18), GOLD_DEEP, 2.0, true)
			draw_colored_polygon(PackedVector2Array([
				Vector2(ax - 5, ay + 14), Vector2(ax + 5, ay + 14), Vector2(ax, ay + 23)
			]), GOLD_DEEP)
	_box(Rect2(4, 324, w - 8, 34), Color("#efe2c6"), Color("#c9a96c"), 1, 5)
	_text(Vector2(4, 346), "先农圃、再织机、后裁绣，环环相扣", 12, INK_SOFT, w - 8, HORIZONTAL_ALIGNMENT_CENTER, false)


func _draw_robe_step(w: float, h: float) -> void:
	draw_circle(Vector2(w * 0.5, 148), 112, Color(0.85, 0.79, 0.64, 0.35))
	draw_arc(Vector2(w * 0.5, 148), 112, 0.0, TAU, 44, Color(0.72, 0.61, 0.42, 0.38), 1.0, true)
	_draw_robe(Vector2(w * 0.5, 80), 0.82, Color("#7b955f"), false, false, false)
	_stamp(Vector2(w - 38, 32), "样衣", CINNABAR, Vector2(48, 28), 0.10, 13)
	_text(Vector2(0, 187), "士人交领道袍", 17, INK, w, HORIZONTAL_ALIGNMENT_CENTER, true)
	_text(Vector2(0, 207), "练习单三项：形制 · 主色 · 冠饰", 12, INK_SOFT, w, HORIZONTAL_ALIGNMENT_CENTER, false)

	var colors := [
		["松花色", Color("#7b955f")],
		["绯红", Color("#a8342b")],
		["官青", Color("#315a78")],
	]
	var gap := 7.0
	var sw := (w - gap * 2.0) / 3.0
	for i in colors.size():
		var rect := Rect2(float(i) * (sw + gap), 222, sw, 58)
		var selected := i == 0
		_box(rect, PAPER, GOLD if selected else Color("#cdb68e"), 2 if selected else 1, 5)
		draw_rect(Rect2(rect.position.x + 9, rect.position.y + 9, sw - 18, 22), colors[i][1])
		draw_rect(Rect2(rect.position.x + 9, rect.position.y + 9, sw - 18, 22), Color(0.2, 0.16, 0.12, 0.28), false, 1.0)
		_text(Vector2(rect.position.x, rect.position.y + 48), String(colors[i][0]), 11, INK_SOFT if not selected else CINNABAR_DEEP, sw, HORIZONTAL_ALIGNMENT_CENTER, false)

	_box(Rect2(8, 296, w - 16, 32), Color("#234a42"), GOLD, 1, 5)
	_text(Vector2(8, 317), "四方平定巾 · 落印即入图鉴", 12, Color("#f6ecd4"), w - 16, HORIZONTAL_ALIGNMENT_CENTER, false)
	_text(Vector2(0, h - 20), "先看清订单，再挑形制、配色与冠饰", 12, GOLD_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, false)


func _draw_blind(w: float, h: float) -> void:
	_text(Vector2(0, 23), "对照官样 · 盲搭成衣", 15, CINNABAR_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, true)
	var gap := 9.0
	var card_w := (w - gap) * 0.5
	var card_y := 36.0
	var card_h := 184.0

	_box(Rect2(2, card_y, card_w, card_h), PAPER, Color("#b08a50"), 1, 6)
	draw_rect(Rect2(2, card_y, card_w, 26), Color("#e7d5b2"))
	_text(Vector2(2, card_y + 18), "礼部官样", 12, CINNABAR_DEEP, card_w, HORIZONTAL_ALIGNMENT_CENTER, true)
	_draw_robe(Vector2(2 + card_w * 0.5, card_y + 106), 0.58, Color("#315a78"), true, true, false)
	_text(Vector2(2, card_y + card_h - 10), "官青 · 白鹇补", 11, INK_SOFT, card_w, HORIZONTAL_ALIGNMENT_CENTER, false)

	var right_x := 2 + card_w + gap
	_box(Rect2(right_x, card_y, card_w, card_h), Color("#f3ead6"), Color("#b08a50"), 1, 6)
	draw_rect(Rect2(right_x, card_y, card_w, 26), Color("#e7d5b2"))
	_text(Vector2(right_x, card_y + 18), "自行搭配", 12, CINNABAR_DEEP, card_w, HORIZONTAL_ALIGNMENT_CENTER, true)
	# 待搭轮廓
	draw_circle(Vector2(right_x + card_w * 0.5, card_y + 105), 46, Color(0.80, 0.73, 0.58, 0.30))
	draw_arc(Vector2(right_x + card_w * 0.5, card_y + 105), 46, 0.0, TAU, 28, Color(0.68, 0.57, 0.38, 0.7), 1.4, true)
	_text(Vector2(right_x, card_y + 124), "？", 46, Color(0.62, 0.48, 0.28, 0.82), card_w, HORIZONTAL_ALIGNMENT_CENTER, true)
	_text(Vector2(right_x, card_y + card_h - 10), "交付前无提示", 11, CINNABAR, card_w, HORIZONTAL_ALIGNMENT_CENTER, false)

	# 中间的对照徽记
	var mid := Vector2(w * 0.5, card_y + 104)
	draw_circle(mid, 19, PAPER)
	draw_arc(mid, 19, 0.0, TAU, 24, GOLD, 2.0, true)
	_text(Vector2(mid.x - 19, mid.y + 5), "照", 15, CINNABAR_DEEP, 38, HORIZONTAL_ALIGNMENT_CENTER, true)

	var chips := ["形制", "袍色", "补子", "冠饰"]
	var chip_gap := 6.0
	var chip_w := (w - 8 - chip_gap * 3.0) / 4.0
	for i in chips.size():
		var rect := Rect2(4 + float(i) * (chip_w + chip_gap), 236, chip_w, 30)
		_box(rect, Color("#efe2c6"), Color("#c9a96c"), 1, 5)
		_text(Vector2(rect.position.x, rect.position.y + 20), String(chips[i]), 12, INK_SOFT, chip_w, HORIZONTAL_ALIGNMENT_CENTER, false)

	_box(Rect2(4, 282, w - 8, 40), Color("#f5e9d3"), Color("#b46a58"), 1, 5)
	_text(Vector2(4, 300), "交付后由礼部逐项验布", 13, CINNABAR_DEEP, w - 8, HORIZONTAL_ALIGNMENT_CENTER, true)
	_text(Vector2(4, 316), "官样上的每一处细节，都是线索", 11, INK_SOFT, w - 8, HORIZONTAL_ALIGNMENT_CENTER, false)
	_text(Vector2(0, h - 20), "看样 → 自行搭配 → 呈交礼部", 12, GOLD_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, false)


func _draw_receipt(w: float, h: float) -> void:
	var rect := Rect2(2, 8, w - 4, 246)
	_box(rect, PAPER, CINNABAR, 2, 6)
	_box(rect.grow(-6), Color.TRANSPARENT, Color(0.75, 0.65, 0.48, 0.5), 1, 4)
	_text(Vector2(16, 36), "礼部验布 · 朱批回执", 15, CINNABAR_DEEP, w - 100, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(Vector2(16, 54), "永乐朝会 · 五品文官服", 11, INK_SOFT, w - 100, HORIZONTAL_ALIGNMENT_LEFT, false)
	draw_line(Vector2(16, 63), Vector2(w - 16, 63), Color("#c8ae82"), 1.5)
	_stamp(Vector2(w - 52, 38), "核验驳回", CINNABAR, Vector2(74, 30), -0.10, 12)

	var rows := [
		[true, "衣冠形制", "吻合"],
		[true, "布料材质", "吻合"],
		[false, "染色袍色", "有差"],
		[true, "补子制式", "吻合"],
	]
	for i in rows.size():
		var y := 88.0 + float(i) * 28.0
		var ok := bool(rows[i][0])
		var color := GREEN_OK if ok else Color("#b02b24")
		_text(Vector2(18, y), "✓" if ok else "✗", 15, color, 20, HORIZONTAL_ALIGNMENT_CENTER, true)
		_text(Vector2(44, y), String(rows[i][1]), 14, INK, 92, HORIZONTAL_ALIGNMENT_LEFT, false)
		_text(Vector2(136, y), String(rows[i][2]), 14, color, 48, HORIZONTAL_ALIGNMENT_LEFT, true)
		if i < rows.size() - 1:
			draw_line(Vector2(44, y + 10), Vector2(w - 18, y + 10), Color(0.72, 0.64, 0.50, 0.28), 1.0)

	draw_line(Vector2(16, 190), Vector2(w - 16, 190), Color("#c8ae82"), 1.0)
	_text(Vector2(16, 210), "朱批：染色有差，请对照官样", 12, INK_SOFT, w - 32, HORIZONTAL_ALIGNMENT_LEFT, false)
	_text(Vector2(16, 228), "重调袍色后再呈交。", 12, INK_SOFT, w - 32, HORIZONTAL_ALIGNMENT_LEFT, false)

	_stamp(Vector2(w * 0.27, 286), "准予交旨", GREEN_OK, Vector2(94, 34), -0.05, 14)
	_text(Vector2(w * 0.27 - 48, 316), "通过 · 青印", 11, GREEN_OK, 96, HORIZONTAL_ALIGNMENT_CENTER, false)
	_stamp(Vector2(w * 0.73, 286), "核验驳回", CINNABAR, Vector2(88, 32), 0.05, 13)
	_text(Vector2(w * 0.73 - 48, 316), "驳回 · 朱印", 11, CINNABAR, 96, HORIZONTAL_ALIGNMENT_CENTER, false)
	_box(Rect2(4, 334, w - 8, 32), Color("#efe2c6"), Color("#c9a96c"), 1, 5)
	_text(Vector2(4, 355), "逐项打勾 / 打叉，一目了然", 12, INK_SOFT, w - 8, HORIZONTAL_ALIGNMENT_CENTER, false)
	_text(Vector2(0, h - 16), "交付前不剧透，交付后逐项见真章", 12, GOLD_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, false)


func _draw_compendium(w: float, h: float) -> void:
	var rect := Rect2(3, 10, w - 6, h - 96)
	_box(rect, PAPER, Color("#b08a50"), 1, 6)
	draw_rect(Rect2(3, 10, w - 6, 38), Color("#234a42"))
	draw_line(Vector2(3, 48), Vector2(w - 3, 48), GOLD, 1.5)
	_text(Vector2(3, 35), "大明衣冠图鉴", 17, Color("#f8eed4"), w - 6, HORIZONTAL_ALIGNMENT_CENTER, true)
	_stamp(Vector2(w - 34, 29), "入鉴", Color("#f5dda4"), Vector2(42, 22), 0.0, 11)

	_draw_robe(Vector2(w * 0.28, 136), 0.54, Color("#315a78"), true, true, true, false)
	_text(Vector2(0, 214), "官青 · 白鹇补", 11, INK_SOFT, w * 0.56, HORIZONTAL_ALIGNMENT_CENTER, false)

	var tx := w * 0.55
	var tw := w - tx - 12
	_text(Vector2(tx, 80), "五品文官", 14, INK, tw, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(Vector2(tx, 99), "圆领补服", 12, INK_SOFT, tw, HORIZONTAL_ALIGNMENT_LEFT, false)
	draw_line(Vector2(tx, 108), Vector2(w - 14, 108), Color(0.72, 0.64, 0.50, 0.45), 1.0)
	var lines := [
		["官样布料", "对照"],
		["验单留档", "✓ ✓ ✓ ✓"],
		["最高成交", "28.40 两"],
		["图鉴题名", "可自定义"],
	]
	for i in lines.size():
		var y := 128.0 + float(i) * 24.0
		_text(Vector2(tx, y), String(lines[i][0]), 11, INK_SOFT, 54, HORIZONTAL_ALIGNMENT_LEFT, false)
		_text(Vector2(tx + 54, y), String(lines[i][1]), 11, CINNABAR_DEEP if i < 3 else TEAL, tw - 54, HORIZONTAL_ALIGNMENT_LEFT, false)
	if h > 330.0:
		draw_line(Vector2(tx, 216), Vector2(w - 14, 216), Color(0.72, 0.64, 0.50, 0.45), 1.0)
		_text(Vector2(tx, 238), "每次新衣入鉴", 11, GOLD_DEEP, tw, HORIZONTAL_ALIGNMENT_LEFT, false)
		_text(Vector2(tx, 256), "皆可对照再挑战", 11, GOLD_DEEP, tw, HORIZONTAL_ALIGNMENT_LEFT, false)

	_box(Rect2(10, h - 72, w - 20, 36), Color("#234a42"), GOLD, 1, 6)
	_text(Vector2(10, h - 48), "对照官样再挑战  →", 14, Color("#f8eed4"), w - 20, HORIZONTAL_ALIGNMENT_CENTER, true)
	_text(Vector2(0, h - 16), "看样 → 织造 → 核验 → 入鉴 → 再挑战", 11, GOLD_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, false)


func _draw_people(w: float, h: float) -> void:
	_text(Vector2(0, 23), "城中烟火 · 悬停可见", 15, CINNABAR_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, true)
	draw_circle(Vector2(w * 0.5, 115), 94, Color(0.85, 0.79, 0.64, 0.28))
	_draw_bust(Vector2(w * 0.21, 112), 0.88, Color("#3f5e7a"), "official")
	_draw_bust(Vector2(w * 0.50, 116), 0.94, Color("#6d8659"), "farmer")
	_draw_bust(Vector2(w * 0.79, 112), 0.88, Color("#8a5b41"), "merchant")
	_text(Vector2(w * 0.21 - 36, 184), "官员", 11, INK_SOFT, 72, HORIZONTAL_ALIGNMENT_CENTER, false)
	_text(Vector2(w * 0.50 - 36, 188), "农夫", 11, INK_SOFT, 72, HORIZONTAL_ALIGNMENT_CENTER, false)
	_text(Vector2(w * 0.79 - 36, 184), "商贾", 11, INK_SOFT, 72, HORIZONTAL_ALIGNMENT_CENTER, false)

	var card := Rect2(6, 204, w - 12, 112)
	_box(card, PAPER, Color("#b08a50"), 1, 6)
	draw_circle(Vector2(card.position.x + 34, card.position.y + 36), 20, Color("#6d8659"))
	draw_arc(Vector2(card.position.x + 34, card.position.y + 36), 20, 0.0, TAU, 24, GOLD, 1.5, true)
	_text(Vector2(card.position.x + 14, card.position.y + 42), "匠", 16, Color("#f8eed4"), 40, HORIZONTAL_ALIGNMENT_CENTER, true)
	_text(Vector2(card.position.x + 64, card.position.y + 31), "周守仁 · 54 岁", 16, INK, w - 84, HORIZONTAL_ALIGNMENT_LEFT, true)
	_text(Vector2(card.position.x + 64, card.position.y + 52), "职业：老织工 · 织造匠首", 12, TEAL, w - 84, HORIZONTAL_ALIGNMENT_LEFT, false)
	draw_line(Vector2(card.position.x + 64, card.position.y + 62), Vector2(card.end.x - 12, card.position.y + 62), Color(0.72, 0.64, 0.50, 0.45), 1.0)
	_text(Vector2(card.position.x + 64, card.position.y + 80), "★ 二阶 · 降低高级丝料损耗", 12, CINNABAR_DEEP, w - 84, HORIZONTAL_ALIGNMENT_LEFT, false)
	_text(Vector2(card.position.x + 64, card.position.y + 99), "点击人物或信息框，可为其改名", 11, INK_SOFT, w - 84, HORIZONTAL_ALIGNMENT_LEFT, false)

	_text(Vector2(0, h - 36), "悬停人物：姓名 · 年龄 · 职业 / 官职", 12, GOLD_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, false)
	_text(Vector2(0, h - 16), "名匠堂可培养师徒、授予匠首职位", 12, GOLD_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, false)


func _draw_final_seal(w: float, h: float) -> void:
	_text(Vector2(0, 28), "大 明 织 造 录", 15, GOLD_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, true)
	var center := Vector2(w * 0.5, h * 0.5 - 18)
	# 印外金框与淡淡光晕
	draw_circle(center, 122, Color(0.85, 0.76, 0.54, 0.20))
	draw_arc(center, 122, 0.0, TAU, 52, Color(0.75, 0.62, 0.37, 0.46), 1.5, true)
	draw_arc(center, 134, 0.0, TAU, 52, Color(0.75, 0.62, 0.37, 0.22), 1.0, true)
	for i in 12:
		var ang := float(i) * TAU / 12.0
		var from := center + Vector2(cos(ang), sin(ang)) * 142.0
		var to := center + Vector2(cos(ang), sin(ang)) * (150.0 if i % 2 == 0 else 146.0)
		draw_line(from, to, Color(0.72, 0.56, 0.28, 0.50), 1.5, true)

	draw_set_transform(center, -0.025, Vector2.ONE)
	_box(Rect2(-86, -86, 172, 172), Color(0.62, 0.15, 0.12, 0.94), Color("#f0cf86"), 3, 8)
	_box(Rect2(-76, -76, 152, 152), Color.TRANSPARENT, Color(0.95, 0.85, 0.65, 0.78), 1.5, 4)
	draw_string(_ui_font(), Vector2(-76, -8), "接", HORIZONTAL_ALIGNMENT_CENTER, 152, 56, Color("#f9e9c6"))
	draw_string(_ui_font(), Vector2(-76, 54), "印", HORIZONTAL_ALIGNMENT_CENTER, 152, 56, Color("#f9e9c6"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	_text(Vector2(0, h - 62), "机杼不歇 · 衣冠常新", 17, CINNABAR_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, true)
	_text(Vector2(0, h - 34), "八课已毕，此后由大人自行接单经营", 12, INK_SOFT, w, HORIZONTAL_ALIGNMENT_CENTER, false)
	_text(Vector2(0, h - 14), "左侧「掌柜教习」可随时重看", 11, GOLD_DEEP, w, HORIZONTAL_ALIGNMENT_CENTER, false)
