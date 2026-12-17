extends Node3D
# Optional F6 viewer. Bixi.tscn itself neither moves the camera nor accepts input.
var camera := Camera3D.new()
var spin := 0.0
var orbit := true
var outline = preload("Contour.gd").new()

func _ready() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	var deck := CanvasLayer.new()
	deck.layer = -10
	add_child(deck)
	var backdrop := ColorRect.new()
	deck.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := ShaderMaterial.new()
	ink.shader = Shader.new()
	ink.shader.code = """
shader_type canvas_item;
render_mode unshaded;
void fragment(){
	vec2 p = UV;
	float light = smoothstep(-0.2, 1.13, p.y+0.23*p.x);
	vec3 color = mix(vec3(0.18,0.235,0.289),vec3(1.0,0.88,0.686),light);
	color += vec3(0.138,0.083,0.02)*exp(-2.94*length(p-vec2(0.84,0.41)));
	color *= 1.-0.23*smoothstep(0.24,0.82,length((p-0.5)*vec2(0.96,1.13)));
	color += (fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711,.005837))))-0.5)/163.0;
	COLOR=vec4(color,1.0);
}
"""
	backdrop.material = ink
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("abc6e1")
	env.ambient_light_energy = 0.44
	world.environment = env
	add_child(world)
	add_child(camera)
	camera.current = true
	camera.fov = 34.2
	camera.near = 0.25
	camera.far = 420.0
	# Cover the full travel of every site even when the opening is a different clip.
	for i in range(1,14):
		var site: Node3D = $Bixi.get_site(i)
		var area: AABB = site.get_aabb()
		for k in 8:
			var pt: Vector3 = $Bixi.get_anchor(i).position + area.get_endpoint(k)
			outline.points.append(pt + Vector3.UP * 1.17)
	for i in 3:
		var light := DirectionalLight3D.new()
		add_child(light)
		light.position = [Vector3(-98,67,27), Vector3(19,6,39), Vector3(23,34,-54)][i]
		light.light_color = [Color("ffe3bc"), Color("afdbff"), Color("ffb263")][i]
		light.light_energy = [2.14, 0.48, 1.48][i]
		light.shadow_enabled = i == 0
		light.directional_shadow_max_distance = 225.0
		light.shadow_bias = 0.27
		light.look_at(Vector3.ZERO)
	_frame()

func _process(dt: float) -> void:
	if orbit:
		spin += dt * 0.064
	_frame()

func _frame() -> void:
	var angle := spin - 0.63
	var high := 0.48 + 0.37 * sin(spin * 2.0 + 0.22)
	var size := get_viewport().get_visible_rect().size
	var dir := Vector3(sin(angle) * cos(high), sin(high), cos(angle) * cos(high))
	var carrier: Node3D = $Bixi/TitanMotion
	var fit = outline.frame(carrier.global_basis, dir, maxf(0.01, size.aspect()))
	var aim: Vector3 = carrier.global_position + fit[0]
	var span: float = fit[1] * 1.055
	camera.far = maxf(400.0, span + 110.0)
	camera.position = aim + span * dir
	camera.look_at(aim)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_SPACE: orbit = not orbit
		KEY_1: $Bixi.play_wake()
		KEY_2: $Bixi.play_idle()
		KEY_3: $Bixi.play_thirteen()
		KEY_T: $Bixi.landscapes_visible = not $Bixi.landscapes_visible
		KEY_G: $Bixi.set_lift(7, 0.0 if $Bixi.get_lift(7) > 0.5 else 1.0)
		KEY_R: $Bixi.level_all()
