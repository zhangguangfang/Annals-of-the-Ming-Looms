extends Control

## 入场动画中的墨痕尾光：跟随鼠标留下逐渐晕散的墨点与淡金微光。

var enabled := false
var dark_background := false
var ink_texture: Texture2D
var points: Array[Dictionary] = []
var last_mouse := Vector2.ZERO
var has_last := false
var max_age := 0.9
var max_points := 120


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	ink_texture = load("res://assets/ui/ink_trail.png") as Texture2D
	visible = false


func set_enabled(value: bool) -> void:
	enabled = value
	visible = value
	if not value:
		points.clear()
		has_last = false
		queue_redraw()


func set_dark_background(value: bool) -> void:
	dark_background = value
	queue_redraw()


func _ink_color(alpha: float) -> Color:
	if dark_background:
		return Color(0.97, 0.94, 0.86, alpha)
	return Color(0.02, 0.024, 0.024, alpha)


func _process(delta: float) -> void:
	if not enabled:
		return
	var mouse := get_viewport().get_mouse_position()
	if not has_last:
		last_mouse = mouse
		has_last = true
	elif mouse.distance_to(last_mouse) > 0.8:
		var dist := mouse.distance_to(last_mouse)
		var steps := clampi(int(ceil(dist / 6.0)), 1, 16)
		for i in range(steps):
			var t := float(i + 1) / float(steps)
			var pos := last_mouse.lerp(mouse, t)
			points.append({
				"pos": pos,
				"age": 0.0,
				"size": clampf(7.0 + dist * 0.20, 8.0, 17.0),
				"seed": fmod(pos.x * 0.013 + pos.y * 0.021, 1.0),
			})
		last_mouse = mouse
	for p in points:
		p["age"] = float(p["age"]) + delta
	while not points.is_empty() and float(points[0]["age"]) > max_age:
		points.pop_front()
	if points.size() > max_points:
		points = points.slice(points.size() - max_points)
	queue_redraw()


func _draw() -> void:
	if not enabled or ink_texture == null:
		return
	# 先画一条细而渐淡的墨线，保持笔意连贯。
	for i in range(1, points.size()):
		var a: Dictionary = points[i - 1]
		var b: Dictionary = points[i]
		var life_a := clampf(1.0 - float(a["age"]) / max_age, 0.0, 1.0)
		var life_b := clampf(1.0 - float(b["age"]) / max_age, 0.0, 1.0)
		var life := minf(life_a, life_b)
		if life <= 0.0:
			continue
		var width := 1.0 + 2.4 * life
		draw_line(a["pos"], b["pos"], _ink_color(0.50 * life), width, true)
	for p in points:
		var age := float(p["age"])
		var life := clampf(1.0 - age / max_age, 0.0, 1.0)
		if life <= 0.0:
			continue
		var base := float(p["size"])
		var wobble := 1.0 + 0.08 * sin(age * 9.0 + float(p["seed"]) * TAU)
		var size := base * (0.45 + 0.55 * life) * wobble
		var pos: Vector2 = p["pos"]
		var rect := Rect2(pos - Vector2(size, size) * 0.5, Vector2(size, size))
		var alpha := life * (0.35 + 0.45 * life)
		draw_texture_rect(ink_texture, rect, false, _ink_color(alpha))
	if has_last and enabled:
		var mouse := get_viewport().get_mouse_position()
		var tip_size := 10.0
		draw_texture_rect(ink_texture, Rect2(mouse - Vector2(tip_size, tip_size) * 0.5, Vector2(tip_size, tip_size)), false, _ink_color(0.28))
