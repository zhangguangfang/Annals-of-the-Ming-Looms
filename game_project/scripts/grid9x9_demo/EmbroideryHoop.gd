extends Control

const STITCH := preload("res://scripts/grid9x9_demo/BadgeStitch.gdshader")
const CENTER := Vector2(320,290)
const SIDE := 320.0
const GOLD := Color("eac980")
var _art := TextureRect.new()
var _material := ShaderMaterial.new()
var _caption := Label.new()
var _playback: Tween
var _name := ""
var _progress := 0.0
var _foreground := Control.new()

func _ready() -> void:
	hide()
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.mouse_filter = MOUSE_FILTER_IGNORE
	_art.size = Vector2.ONE * SIDE
	_art.position = CENTER - _art.size / 2
	_material.shader = STITCH
	_art.material = _material
	add_child(_art)
	_foreground.mouse_filter = MOUSE_FILTER_IGNORE
	_foreground.size = size
	_foreground.draw.connect(_draw_needle)
	add_child(_foreground)
	_caption.position = Vector2(105,550)
	_caption.size = Vector2(430,48)
	_caption.mouse_filter = MOUSE_FILTER_IGNORE
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_color_override("font_color",Color("fff1d3"))
	_caption.add_theme_font_size_override("font_size",19)
	add_child(_caption)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		stop()

func stop() -> void:
	if _playback:
		_playback.kill()
		_playback = null
	hide()

func play(badge: TextureRect, title: String) -> void:
	stop()
	if not badge.visible or badge.texture == null:
		return
	_name = title
	_art.texture = badge.texture
	var region := Vector4(0,0,1,1)
	if badge.texture is AtlasTexture:
		var sprite := badge.texture as AtlasTexture
		var uv := sprite.region.position / sprite.atlas.get_size()
		var span := sprite.region.size / sprite.atlas.get_size()
		region = Vector4(uv.x,uv.y,span.x,span.y)
	_material.set_shader_parameter("region",region)
	scale = Vector2.ONE
	position = Vector2.ZERO
	pivot_offset = CENTER
	var dest := get_global_transform().affine_inverse() * (badge.get_global_transform() * (badge.size / 2))
	var ratio := badge.get_global_transform().get_scale().x / get_global_transform().get_scale().x
	_step(0.0)
	show()
	_playback = create_tween()
	_playback.tween_property(self,"modulate:a",1.0,0.14).from(0.0)
	_playback.tween_method(_step,0.0,1.0,1.90)
	_playback.tween_interval(0.20)
	_playback.tween_property(self,"scale",Vector2.ONE * ratio * badge.size.x / SIDE,0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_playback.parallel().tween_property(self,"position",dest-CENTER,0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_playback.parallel().tween_property(self,"modulate:a",0.0,0.16).set_delay(0.16)
	_playback.tween_callback(hide)

func _step(value: float) -> void:
	_progress = value
	_material.set_shader_parameter("progress",value)
	var phase := "描样" if value < 0.21 else ("铺绣" if value < 0.81 else "收针")
	_caption.text = "%s   ·   %s      轻点跳过" % [_name,phase]
	queue_redraw()
	_foreground.queue_redraw()

func _draw() -> void:
	draw_circle(CENTER+Vector2(0,6),249,Color("25181058"),true,-1,true)
	draw_circle(CENTER,248,Color("553424"),true,-1,true)
	draw_circle(CENTER,244,Color("91603a"),true,-1,true)
	draw_circle(CENTER,232,Color("e4d3aa"),true,-1,true)
	for radius in [234,241,246]:
		draw_arc(CENTER,radius,0,TAU,200,GOLD,1.5,true)
	for i in range(88):
		var angle := i*TAU/88
		draw_arc(CENTER,225,angle,angle+0.042,6,Color("b08858"),1.8,true)
	draw_rect(Rect2(105,550,430,48),Color("273934"))
	draw_rect(Rect2(109,554,422,40),GOLD,false,1)

func _draw_needle() -> void:
	# 进针处与染线波前同步，金线回弯落到绷圈右下方。
	if _progress > 0.245 and _progress < 0.795:
		var u := 0.50 + 0.35*sin(_progress*27.0)
		var v := (_progress-0.21)*1.94 - 0.09 - 0.034*sin(u*9)
		var point := CENTER + SIDE*(Vector2(u,v)-Vector2.ONE*0.5)
		var eye := point + Vector2(39,-42+6*sin(_progress*130))
		var path := PackedVector2Array()
		for i in range(33):
			path.append(eye.bezier_interpolate(eye+Vector2(86,-54),Vector2(493,382),Vector2(529,415),i/32.0))
		_foreground.draw_polyline(path,Color("8b4527"),3,true)
		_foreground.draw_polyline(path,GOLD,1.5,true)
		_foreground.draw_line(eye,point,Color("614526"),4,true)
		_foreground.draw_line(eye,point,Color("fffbdb"),2,true)
		_foreground.draw_circle(eye,3.5,GOLD)
