extends "res://scripts/grid9x9_demo/Grid9x9Demo.gd"

const LANDSCAPE := preload("res://assets/songting24/Landscape24.scn")

func _init() -> void:
	GRID_N = 24
	GRID_CENTER = (GRID_N - 1) * 0.5
	HALF_EXTENT = GRID_N * CELL_M * 0.5
	town_offset = Vector2i(7, 7)
	START_WAREHOUSE_CELL += town_offset
	for i in OFFICE_CELLS.size():
		OFFICE_CELLS[i] += town_offset
	max_zoom = 40.0
	cam_zoom = HOME_ZOOM


func _build_landscape() -> void:
	terrain_root.add_child(LANDSCAPE.instantiate())
	_add_songting_grid()
	camera.far = 96.0 * CELL_M
	for child in get_children():
		if child is DirectionalLight3D:
			child.directional_shadow_max_distance = 75.0 * CELL_M


func _update_camera() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var view_height := cam_zoom * CELL_M * maxf(1.0, viewport_size.y / maxf(viewport_size.x, 1.0))
	camera.rotation = Vector3(-PI * 0.5, 0.0, 0.0) if top_down else Vector3(-cam_pitch, cam_yaw, 0.0)
	var overview := smoothstep(HOME_ZOOM, 36.0, cam_zoom)
	var distance := lerpf(CAMERA_DISTANCE, cam_zoom * 1.65 * CELL_M, overview)
	camera.position = cam_target + camera.basis.z * distance
	if not top_down:
		# 拉远时给透视放大的近角留出空间，近景仍锁定选中的位置。
		var shift := overview * CELL_M * 3.4 * clampf(cos(cam_pitch) / cos(HOME_PITCH), 0.0, 1.0)
		camera.position += Vector3(sin(cam_yaw), 0, cos(cam_yaw)) * shift
	if top_down:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = view_height * lerpf(1.0, 0.84, overview)
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = rad_to_deg(2.0 * atan(view_height / (2.0 * distance)))


func _add_songting_grid() -> void:
	var material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float cells;
uniform vec4 ink : source_color;
void fragment() {
	vec2 p = UV * cells;
	vec2 pixel = max(fwidth(p), vec2(0.00001));
	vec2 d = abs(fract(p + 0.5) - 0.5);
	vec2 width = max(vec2(0.005), pixel * 0.28);
	vec2 line = 1.0 - smoothstep(width - pixel * 0.5, width + pixel * 0.5, d);
	ALBEDO = ink.rgb;
	ALPHA = max(line.x, line.y) * 0.62;
}
"""
	material.shader = shader
	material.set_shader_parameter("cells", float(GRID_N))
	material.set_shader_parameter("ink", Color("bfc8a2"))
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * GRID_N * CELL_M
	plane.material = material
	var grid := MeshInstance3D.new()
	grid.name = "BuildGrid"
	grid.position.y = 0.056
	grid.mesh = plane
	grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain_root.add_child(grid)
