extends Node3D
# F6 预览环境与十三境独立网格：1 仅天寿山河，2 仅十三境，3 同屏显示，空格启停环绕

var camera := Camera3D.new()
var spin := 0.0
var orbit := true
var mode := 2 # 默认先近看十三境独立网格

func _ready() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.22, 0.28, 0.35, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b6d0ea")
	env.ambient_light_energy = 0.55
	world.environment = env
	add_child(world)

	add_child(camera)
	camera.current = true
	camera.fov = 40.0
	camera.near = 0.5
	camera.far = 2000.0

	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.position = Vector3(-120, 140, 80)
	sun.light_color = Color("ffe6c4")
	sun.light_energy = 1.9
	sun.shadow_enabled = true
	sun.look_at(Vector3.ZERO)

	var fill := DirectionalLight3D.new()
	add_child(fill)
	fill.position = Vector3(80, 40, -100)
	fill.light_color = Color("a6ceff")
	fill.light_energy = 0.7
	fill.look_at(Vector3.ZERO)

	_apply_mode()

func _apply_mode() -> void:
	$Valley.visible = (mode == 1 or mode == 3)
	$Summits.visible = (mode == 2 or mode == 3)

func _process(dt: float) -> void:
	if orbit:
		spin += dt * 0.12
	var dist := 78.0 if mode == 2 else 260.0
	var high := 0.52 if mode == 2 else 0.42
	var dir := Vector3(sin(spin) * cos(high), sin(high), cos(spin) * cos(high))
	camera.position = dir * dist
	camera.look_at(Vector3(0.0, 4.0, 0.0))

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_SPACE: orbit = not orbit
		KEY_1:
			mode = 1
			_apply_mode()
		KEY_2:
			mode = 2
			_apply_mode()
		KEY_3:
			mode = 3
			_apply_mode()
