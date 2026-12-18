extends Control

## Lightweight paper-doll preview for the wardrobe design panel.
## The silhouette is deliberately graphic so that color and rank details remain
## readable at the demo window size without external image assets.

var shape_name: String = "圆领官袍"
var garment_color: Color = Color("#a9433d")
var badge_name: String = "仙鹤"
var rank: int = 3

const INK := Color("#30241f")
const GOLD := Color("#d8b873")
const LINEN := Color("#eee2c9")
const SHADOW := Color("#342923")


func set_design(new_shape_name: String, new_garment_color: Color, new_badge_name: String, new_rank: int) -> void:
	shape_name = new_shape_name
	garment_color = new_garment_color
	badge_name = new_badge_name
	rank = clampi(new_rank, 1, 9)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 80.0 or h < 120.0:
		return

	var unit := minf(w / 290.0, h / 390.0)
	var center_x := w * 0.5
	var top := h * 0.07
	var head_w := 21.0 * unit
	var shoulder_y := top + 87.0 * unit
	var waist_y := top + 214.0 * unit
	var hem_y := minf(h * 0.91, top + 368.0 * unit)
	var is_short := shape_name.contains("胖袄") or shape_name.contains("战袍")
	var is_woman := shape_name.contains("昏礼") or shape_name.contains("马面")
	var body_end := waist_y + (70.0 if is_short else 147.0) * unit
	body_end = minf(body_end, hem_y)

	# Soft paper backing and a hanging line give the preview a catalogue feel.
	draw_rect(Rect2(Vector2(w * 0.12, h * 0.035), Vector2(w * 0.76, h * 0.93)), Color("#f4ecda"))
	draw_rect(Rect2(Vector2(w * 0.12, h * 0.035), Vector2(w * 0.76, h * 0.93)), Color("#b5a482"), false, 1.0 * unit)
	draw_line(Vector2(center_x, top + 3.0 * unit), Vector2(center_x, top + 32.0 * unit), INK, 2.0 * unit, true)

	# Head, neck, and inner garment.
	draw_circle(Vector2(center_x, top + 58.0 * unit), head_w, Color("#d5b49a"))
	draw_circle(Vector2(center_x, top + 58.0 * unit), head_w, INK, false, 1.5 * unit, true)
	draw_rect(Rect2(center_x - 10.0 * unit, top + 75.0 * unit, 20.0 * unit, 26.0 * unit), Color("#d5b49a"))
	draw_colored_polygon(_poly([
		Vector2(center_x - 61.0, shoulder_y), Vector2(center_x - 35.0, shoulder_y - 16.0),
		Vector2(center_x + 35.0, shoulder_y - 16.0), Vector2(center_x + 61.0, shoulder_y),
		Vector2(center_x + 47.0, waist_y), Vector2(center_x - 47.0, waist_y)
	], unit), LINEN)

	# Sleeves sit behind the body and angle down from the shoulder.
	var sleeve_span := 117.0 if is_woman else 104.0
	var sleeve_drop := 81.0 if is_woman else 72.0
	var left_sleeve := _poly([
		Vector2(center_x - 38.0, shoulder_y - 8.0), Vector2(center_x - 62.0, shoulder_y - 20.0),
		Vector2(center_x - sleeve_span, shoulder_y + 16.0), Vector2(center_x - sleeve_span + 10.0, shoulder_y + sleeve_drop),
		Vector2(center_x - 56.0, shoulder_y + 56.0), Vector2(center_x - 34.0, waist_y - 10.0)
	], unit)
	var right_sleeve := _poly([
		Vector2(center_x + 38.0, shoulder_y - 8.0), Vector2(center_x + 62.0, shoulder_y - 20.0),
		Vector2(center_x + sleeve_span, shoulder_y + 16.0), Vector2(center_x + sleeve_span - 10.0, shoulder_y + sleeve_drop),
		Vector2(center_x + 56.0, shoulder_y + 56.0), Vector2(center_x + 34.0, waist_y - 10.0)
	], unit)
	draw_colored_polygon(left_sleeve, garment_color.darkened(0.09))
	draw_colored_polygon(right_sleeve, garment_color.darkened(0.09))
	_draw_outline(left_sleeve, garment_color.lightened(0.25), unit)
	_draw_outline(right_sleeve, garment_color.lightened(0.25), unit)

	# Main body. Women’s ceremonial dress uses a broad skirt, while jackets end
	# above the knee to make the selected style visible at a glance.
	var body_half_top := 53.0 if is_woman else 48.0
	var body_half_bottom := 74.0 if is_woman else 61.0
	var body := _poly([
		Vector2(center_x - body_half_top, shoulder_y - 8.0),
		Vector2(center_x + body_half_top, shoulder_y - 8.0),
		Vector2(center_x + body_half_top + 8.0, waist_y),
		Vector2(center_x + body_half_bottom, body_end),
		Vector2(center_x, body_end + 8.0 * unit),
		Vector2(center_x - body_half_bottom, body_end),
		Vector2(center_x - body_half_top - 8.0, waist_y)
	], unit)
	draw_colored_polygon(body, garment_color)
	_draw_outline(body, INK, unit)

	# Cuffs, hem, and narrow edging.
	var cuff_y := shoulder_y + sleeve_drop - 13.0 * unit
	draw_line(Vector2(center_x - sleeve_span + 8.0 * unit, cuff_y), Vector2(center_x - 54.0 * unit, cuff_y + 7.0 * unit), GOLD, 4.0 * unit, true)
	draw_line(Vector2(center_x + 54.0 * unit, cuff_y + 7.0 * unit), Vector2(center_x + sleeve_span - 8.0 * unit, cuff_y), GOLD, 4.0 * unit, true)
	draw_line(Vector2(center_x - body_half_bottom + 3.0 * unit, body_end - 5.0 * unit), Vector2(center_x, body_end + 2.0 * unit), GOLD, 3.0 * unit, true)
	draw_line(Vector2(center_x, body_end + 2.0 * unit), Vector2(center_x + body_half_bottom - 3.0 * unit, body_end - 5.0 * unit), GOLD, 3.0 * unit, true)

	# Cross collar and center placket.
	var collar_left := _poly([
		Vector2(center_x - 27.0, shoulder_y - 13.0), Vector2(center_x - 9.0, shoulder_y - 2.0),
		Vector2(center_x + 18.0, shoulder_y + 50.0), Vector2(center_x + 5.0, shoulder_y + 59.0),
		Vector2(center_x - 25.0, shoulder_y + 12.0)
	], unit)
	var collar_right := _poly([
		Vector2(center_x + 27.0, shoulder_y - 13.0), Vector2(center_x + 9.0, shoulder_y - 2.0),
		Vector2(center_x - 18.0, shoulder_y + 50.0), Vector2(center_x - 5.0, shoulder_y + 59.0),
		Vector2(center_x + 25.0, shoulder_y + 12.0)
	], unit)
	if shape_name.contains("圆领"):
		draw_arc(Vector2(center_x, shoulder_y + 2.0 * unit), 20.0 * unit, 0.0, TAU, 28, LINEN, 8.0 * unit, true)
		draw_arc(Vector2(center_x, shoulder_y + 2.0 * unit), 20.0 * unit, 0.0, TAU, 28, INK, 1.4 * unit, true)
	else:
		draw_colored_polygon(collar_left, LINEN)
		draw_colored_polygon(collar_right, LINEN)
		_draw_outline(collar_left, INK, unit)
		_draw_outline(collar_right, INK, unit)
	draw_line(Vector2(center_x, shoulder_y + 28.0 * unit), Vector2(center_x, body_end - 8.0 * unit), GOLD, 2.0 * unit, true)

	# Waist sash and hanging ties.
	var belt_color := Color("#d5bd83") if is_woman else garment_color.darkened(0.2)
	draw_rect(Rect2(center_x - 48.0 * unit, waist_y - 4.0 * unit, 96.0 * unit, 12.0 * unit), belt_color)
	draw_rect(Rect2(center_x - 48.0 * unit, waist_y - 4.0 * unit, 96.0 * unit, 12.0 * unit), INK, false, 1.0 * unit)
	draw_line(Vector2(center_x + 30.0 * unit, waist_y + 8.0 * unit), Vector2(center_x + 43.0 * unit, waist_y + 52.0 * unit), GOLD, 2.0 * unit, true)
	draw_line(Vector2(center_x + 42.0 * unit, waist_y + 10.0 * unit), Vector2(center_x + 57.0 * unit, waist_y + 46.0 * unit), GOLD, 2.0 * unit, true)

	# Rank badge is shown only for official clothing. The embroidered motif is a
	# simple emblem, keeping the focus on the selected badge and rank.
	if shape_name.contains("官袍") or shape_name.contains("曳撒") or shape_name.contains("官服"):
		var badge_size := 34.0 * unit
		var badge_rect := Rect2(Vector2(center_x - badge_size * 0.5, shoulder_y + 67.0 * unit), Vector2(badge_size, badge_size))
		draw_rect(badge_rect, Color("#ead9b3"))
		draw_rect(badge_rect, GOLD, false, 2.0 * unit)
		_draw_badge_motif(badge_rect, unit)
		var caption := "%d品 · %s" % [rank, badge_name]
		draw_string(ThemeDB.fallback_font, Vector2(center_x - 58.0 * unit, badge_rect.end.y + 16.0 * unit), caption, HORIZONTAL_ALIGNMENT_CENTER, 116.0 * unit, int(11.0 * unit), INK)

	# Small repeat marks suggest woven damask without implying a real restricted
	# emblem. Their low contrast keeps the silhouette readable.
	var pattern_color := garment_color.lightened(0.32)
	pattern_color.a = 0.38
	for i in range(4):
		var py := waist_y + (40.0 + 19.0 * i) * unit
		if py < body_end - 13.0 * unit:
			draw_line(Vector2(center_x - 25.0 * unit, py), Vector2(center_x - 15.0 * unit, py - 6.0 * unit), pattern_color, 1.5 * unit, true)
			draw_line(Vector2(center_x + 15.0 * unit, py - 6.0 * unit), Vector2(center_x + 25.0 * unit, py), pattern_color, 1.5 * unit, true)

	var label_size := int(clampf(12.0 * unit, 9.0, 14.0))
	draw_string(ThemeDB.fallback_font, Vector2(w * 0.5, h * 0.965), shape_name, HORIZONTAL_ALIGNMENT_CENTER, w * 0.68, label_size, SHADOW)


func _poly(points: Array[Vector2], unit: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		result.append(Vector2(size.x * 0.5 + (point.x - size.x * 0.5) * unit, point.y * unit))
	return result


func _draw_outline(points: PackedVector2Array, color: Color, unit: float) -> void:
	var closed := points.duplicate()
	if not closed.is_empty():
		closed.append(closed[0])
	draw_polyline(closed, color, 1.5 * unit, true)


func _draw_badge_motif(rect: Rect2, unit: float) -> void:
	var c := rect.get_center()
	draw_circle(c, rect.size.x * 0.13, Color("#bd8450"))
	draw_line(Vector2(c.x, c.y + rect.size.y * 0.12), Vector2(c.x, rect.position.y + rect.size.y * 0.86), INK, 1.3 * unit, true)
	draw_line(Vector2(c.x, c.y + rect.size.y * 0.32), Vector2(c.x - rect.size.x * 0.22, c.y + rect.size.y * 0.2), INK, 1.2 * unit, true)
	draw_line(Vector2(c.x, c.y + rect.size.y * 0.44), Vector2(c.x + rect.size.x * 0.22, c.y + rect.size.y * 0.31), INK, 1.2 * unit, true)
