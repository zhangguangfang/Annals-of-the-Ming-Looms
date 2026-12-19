extends Control

## 元年短卷。坐标以原画为准，印题单独排版，不随镜头放大。
signal finished
signal mute_requested

const LENGTH := 4.8
const ART := [
	preload("res://assets/story/eras/hongzhi.png"),
	preload("res://assets/story/eras/wanli.png"),
]
const TITLES := ["弘治中兴", "万历新政"]
const DATES := ["弘治元年  ·  1488", "万历元年  ·  1573"]
const POLICY := ["躬行节俭，劝农桑，赈饥民", "张居正推行考成法，限期核事"]
const PAPER := Color("faecd2")
const RED := Color("a23322")
const GOLD := Color("b9843d")
const INK := Color("302822")
const FRAME := Vector2(1672, 941)
const KAI := preload("res://assets/fonts/MingKai.tres")

var chapter: int
var elapsed := 0.0
var leaving := false


func _init(era: int) -> void:
	chapter = era - 1
	name = "EraTransition"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _input(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F8:
			mute_requested.emit()
		elif event.keycode == KEY_SPACE or event.keycode == KEY_ESCAPE:
			_skip()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_skip()
	elif event is InputEventScreenTouch and event.pressed:
		_skip()


func _skip() -> void:
	if elapsed > 0.25:
		leaving = true


func _process(delta: float) -> void:
	elapsed += delta
	if leaving:
		modulate.a = maxf(0.0, modulate.a - delta / 0.18)
	else:
		modulate.a = 1.0 - smoothstep(LENGTH - 0.28, LENGTH, elapsed)
	if elapsed >= LENGTH or modulate.a <= 0.0:
		set_process(false)
		set_process_input(false)
		finished.emit()
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := elapsed
	var fit := minf(size.x / FRAME.x, size.y / FRAME.y)
	var margin := (size - FRAME * fit) * 0.5
	# 从渡船或考成簿拉远，先快后缓，给题字留出三秒。
	var pull := pow(maxf(0.0, 1.0 - t / LENGTH), 2.6)
	var focus := Vector2(530, 700) if chapter == 0 else Vector2(1020, 739)
	var zoom := fit * (1.0 + pull * (0.47 if chapter == 0 else 0.64))
	draw_set_transform(margin + focus * (fit - zoom), 0, Vector2.ONE * zoom)
	draw_texture_rect(ART[chapter], Rect2(Vector2.ZERO, FRAME), false)
	if chapter == 0:
		_river(t)
	else:
		_register(t)
	_motes(t)
	draw_set_transform(margin, 0, Vector2.ONE * fit)
	_inscription(t)
	# 纸面自中轴向两侧展开，收卷时留白，再淡回领命页。
	var cover := maxf(1.0 - smoothstep(0.0, 0.62, t), smoothstep(4.15, 4.56, t))
	var edge := FRAME.x * 0.5 * cover
	for side in [0, 1]:
		var x := edge if side == 0 else FRAME.x - edge
		var start := -margin.x / fit if side == 0 else x
		draw_rect(Rect2(start, 0, edge + margin.x / fit, FRAME.y), PAPER)
		if cover > 0.0 and cover < 1.0:
			draw_line(Vector2(x, 0), Vector2(x, FRAME.y), Color(GOLD, sin(cover * PI)), 4)
	draw_set_transform(Vector2.ZERO)
	if margin.y > 0:
		draw_rect(Rect2(0, 0, size.x, margin.y), PAPER)
		draw_rect(Rect2(0, size.y - margin.y, size.x, margin.y), PAPER)


func _inscription(t: float) -> void:
	var show := smoothstep(0.52, 1.0, t) * (1.0 - smoothstep(3.94, 4.3, t))
	var accent := Color("205147") if chapter == 0 else Color("702920")
	var pos := Vector2(114, 94)
	draw_string(KAI, pos, DATES[chapter], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(RED, show))
	var line := smoothstep(0.6, 1.38, t)
	var start := KAI.get_string_size(DATES[chapter], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 24
	draw_line(pos + Vector2(start, -10), pos + Vector2(lerpf(start, 428, line), -10), Color(GOLD, show), 2)
	for i in 4:
		var k := smoothstep(0.64 + 0.13 * i, 1.08 + 0.13 * i, t)
		draw_string(KAI, pos + Vector2(-7 + i * 113, 110 + (1.0 - k) * 16),
			TITLES[chapter][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 104, Color(accent, show * k))
	draw_string(KAI, pos + Vector2(0, 172), POLICY[chapter],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(INK, show * smoothstep(1.16, 1.68, t)))
	var seal := smoothstep(1.5, 1.69, t)
	var p := pos + Vector2(474, 26 - 24 * (1.0 - seal))
	draw_rect(Rect2(p, Vector2(44, 81)), Color(RED, show * seal))
	draw_rect(Rect2(p + Vector2(3, 3), Vector2(38, 75)), Color(PAPER, show * seal), false, 1.4)
	for i in 2:
		draw_string(KAI, p + Vector2(6, 35 + 34 * i), "大明"[i], HORIZONTAL_ALIGNMENT_LEFT,
			-1, 32, Color(PAPER, show * seal))


func _river(t: float) -> void:
	# 溪面碎光沿水道排列。雁群振翅与滑翔交错。
	for i in 72:
		var y := 494.0 + fmod(i * 65.37, 439.0)
		var x := maxf(157.0, 684.0 - (y - 494.0) * 2.12) + sin(i * 43.1) * (y - 450) * 0.25
		var a := pow(maxf(0.0, sin(t * 4.1 + i * 1.7)), 3.0)
		var w := (y - 401) * 0.057 * a
		draw_line(Vector2(x - w, y), Vector2(x + w, y), Color(1, 0.97, 0.78, a * 0.86), 2.1, true)
	for i in 7:
		var back := absf(3.0 - i)
		var p := Vector2(640 + t * 131 - back * 45, 208 - 24 * t + 17 * (i - 3) + 4 * sin(t * 3 + i))
		var span := 8.0 + 2.0 * sin(5.0 * i)
		var wing := sin(t * 11.0 + i * 1.2) * 6.0 - 2.0
		for side in [-1, 1]:
			var tip := p + Vector2(side * span, wing)
			var elbow := p + Vector2(side * span * 0.46, wing * 0.62 - 2.1)
			draw_polyline(PackedVector2Array([p, elbow, tip]), Color("695142"), 1.8, true)


func _register(t: float) -> void:
	# 朱笔逐项勾稽，沿簿册左侧一列，与已有右列呼应。
	for i in 4:
		var p := Vector2(893 + i * 15.4, 721 + i * 22.5)
		var bend := p + Vector2(8, 5)
		var u := clampf((t - 0.54 - i * 0.536) / 0.2, 0, 1)
		if u > 0.0:
			draw_line(p, p.lerp(bend, minf(1, u * 3)), RED, 2.8, true)
		if u > 0.33:
			draw_line(bend, bend.lerp(p + Vector2(7, -10), (u - 0.33) / 0.67), RED, 2.2, true)
	for p in [Vector2(1355, 635), Vector2(1011, 572), Vector2(1190, 79), Vector2(1536, 150)]:
		var a := pow(maxf(0.0, sin(t * 2.5 + p.x)), 8.0)
		for v in [Vector2(22, 0), Vector2(0, 13)]:
			draw_line(p - v * a, p + v * a, Color(1.0, 0.94, 0.68, a), 2, true)
		draw_circle(p, 4.0 * a, Color(1, 1, 0.87, a))


func _motes(t: float) -> void:
	for i in 56:
		var x := fmod(91.36 * i + t * (17 + i % 11) + 10 * sin(i + t), 1700.0)
		var y := fposmod(223.75 * i - t * (13 + i % 26), 954.0)
		var a := (0.5 + 0.5 * sin(i * 15.4 + 3 * t)) * smoothstep(245, 530, y)
		draw_circle(Vector2(x, y), 0.9 + 0.8 * (i % 4), Color(1, 0.93, 0.64, a * 0.76), true, -1, true)
