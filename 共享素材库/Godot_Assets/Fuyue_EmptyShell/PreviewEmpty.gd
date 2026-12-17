extends Node3D
# F6 预览空甲版赑屃：空格停转，1 播放苏醒 Wake，2 播放呼吸待机 Idle

var camera := Camera3D.new()
var spin := 0.0
var orbit := true
var player: AnimationPlayer

func _ready() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.18, 0.24, 0.30, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("abc6e1")
	env.ambient_light_energy = 0.50
	world.environment = env
	add_child(world)

	add_child(camera)
	camera.current = true
	camera.fov = 36.0
	camera.near = 0.25
	camera.far = 500.0

	for i in 3:
		var light := DirectionalLight3D.new()
		add_child(light)
		light.position = [Vector3(-98, 67, 27), Vector3(19, 6, 39), Vector3(23, 34, -54)][i]
		light.light_color = [Color("ffe3bc"), Color("afdbff"), Color("ffb263")][i]
		light.light_energy = [2.14, 0.48, 1.48][i]
		light.shadow_enabled = i == 0
		light.directional_shadow_max_distance = 225.0
		light.shadow_bias = 0.27
		light.look_at(Vector3.ZERO)

	player = _find_player($BixiEmpty)
	if player and player.has_animation("Idle"):
		player.play("Idle")
	_frame()

func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_player(child)
		if found:
			return found
	return null

func _process(dt: float) -> void:
	if orbit:
		spin += dt * 0.08
	_frame()

func _frame() -> void:
	var angle := spin - 0.65
	var high := 0.42 + 0.24 * sin(spin * 2.0)
	var dir := Vector3(sin(angle) * cos(high), sin(high), cos(angle) * cos(high))
	var aim := Vector3(0.0, 6.0, 0.0)
	var dist := 135.0
	camera.position = aim + dir * dist
	camera.look_at(aim)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_SPACE:
			orbit = not orbit
		KEY_1:
			if player and player.has_animation("Wake"):
				player.play("Wake")
		KEY_2:
			if player and player.has_animation("Idle"):
				player.play("Idle")
