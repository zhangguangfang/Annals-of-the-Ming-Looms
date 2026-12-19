extends Control

## 入场动画国风动效层：金尘浮光、经线落机、织梭往来、朱印落定飞溅。

var time := 0.0
var weave := 0.0
var motes_alpha := 0.0
var seal_burst := 0.0
var seal_center := Vector2.ZERO
var _motes: Array[Dictionary] = []
var _drops: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261219
	for i in 64:
		_motes.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"r": rng.randf_range(0.8, 2.5),
			"speed": rng.randf_range(0.006, 0.024),
			"phase": rng.randf_range(0.0, TAU),
			"sway": rng.randf_range(0.004, 0.018),
			"warm": rng.randf() < 0.62,
		})
	for i in 34:
		_drops.append({
			"angle": rng.randf_range(0.0, TAU),
			"dist": rng.randf_range(0.45, 1.0),
			"r": rng.randf_range(1.6, 6.5),
			"red": rng.randf() < 0.72,
		})


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	var view := size if size.x > 1.0 else get_viewport_rect().size
	if view.x <= 1.0:
		return
	if motes_alpha > 0.001:
		for m in _motes:
			var y := fposmod(float(m["y"]) - time * float(m["speed"]), 1.0)
			var x := fposmod(float(m["x"]) + sin(time * 0.32 + float(m["phase"])) * float(m["sway"]), 1.0)
			var pos := Vector2(x * view.x, y * view.y)
			var twinkle := 0.55 + 0.45 * sin(time * 1.5 + float(m["phase"]))
			var color := Color(0.97, 0.83, 0.55, 0.30 * motes_alpha * twinkle) if bool(m["warm"]) else Color(0.92, 0.92, 0.84, 0.20 * motes_alpha * twinkle)
			draw_circle(pos, float(m["r"]), color)
	if weave > 0.001:
		_draw_weave(view, clampf(weave, 0.0, 1.0))
	if seal_burst > 0.001:
		_draw_seal_burst(view, clampf(seal_burst, 0.0, 1.0))


func _draw_weave(view: Vector2, a: float) -> void:
	var cx := view.x * 0.5
	var cy := view.y * 0.5
	var span := minf(view.x * 0.68, 1080.0)
	var top := view.y * 0.12
	var bottom := view.y * 0.88
	var count := 46
	for i in count:
		var x := cx - span * 0.5 + span * float(i) / float(count - 1)
		var wave := sin(time * 1.7 + i * 0.62) * 3.2
		var strong := i % 7 == 0
		var alpha := (0.20 if strong else 0.10) * a * (0.75 + 0.25 * sin(time * 2.1 + i * 0.4))
		var col := Color(0.93, 0.78, 0.46, alpha) if strong else Color(0.88, 0.84, 0.72, alpha)
		draw_line(Vector2(x + wave, top), Vector2(x + wave, bottom), col, 1.4 if strong else 1.0, true)
	# 正在织成的两道光带
	for offset in [-70.0, 70.0]:
		draw_line(Vector2(cx - span * 0.5, cy + offset), Vector2(cx + span * 0.5, cy + offset), Color(0.95, 0.79, 0.45, 0.16 * a), 2.0, true)
	# 织梭
	var shuttle_x := lerpf(cx - span * 0.46, cx + span * 0.46, 0.5 + 0.5 * sin(time * 1.15))
	var shuttle_y := cy + 6.0 * sin(time * 2.3)
	var glow_r := 26.0
	draw_circle(Vector2(shuttle_x, shuttle_y), glow_r, Color(0.98, 0.80, 0.42, 0.10 * a))
	var body := PackedVector2Array([
		Vector2(shuttle_x - 24, shuttle_y),
		Vector2(shuttle_x - 8, shuttle_y - 7),
		Vector2(shuttle_x + 22, shuttle_y - 3),
		Vector2(shuttle_x + 24, shuttle_y),
		Vector2(shuttle_x + 22, shuttle_y + 3),
		Vector2(shuttle_x - 8, shuttle_y + 7),
	])
	draw_colored_polygon(body, Color(0.48, 0.27, 0.13, 0.88 * a))
	draw_line(Vector2(shuttle_x - 16, shuttle_y - 2), Vector2(shuttle_x + 16, shuttle_y - 1), Color(0.86, 0.64, 0.32, 0.65 * a), 1.6, true)
	draw_line(Vector2(cx - span * 0.46, cy), Vector2(shuttle_x, shuttle_y), Color(0.96, 0.80, 0.44, 0.26 * a), 2.2, true)


func _draw_seal_burst(view: Vector2, t: float) -> void:
	var center := seal_center if seal_center != Vector2.ZERO else Vector2(view.x * 0.5, view.y * 0.56)
	var ease_t := sqrt(t)
	var fade := 1.0 - t
	for d in _drops:
		var ang := float(d["angle"])
		var dist := float(d["dist"]) * 150.0 * ease_t
		var pos := center + Vector2(cos(ang), sin(ang)) * dist
		var radius := float(d["r"]) * (0.55 + 0.55 * ease_t)
		var col := Color(0.62, 0.17, 0.13, 0.42 * fade) if bool(d["red"]) else Color(0.07, 0.08, 0.08, 0.36 * fade)
		draw_circle(pos, radius, col)
