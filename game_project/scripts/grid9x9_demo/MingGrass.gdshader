shader_type spatial;
render_mode specular_disabled;

uniform vec3 grass_a : source_color = vec3(0.37, 0.50, 0.31);
uniform vec3 grass_b : source_color = vec3(0.42, 0.55, 0.34);
uniform vec3 moss_tint : source_color = vec3(0.32, 0.43, 0.27);
uniform vec3 soil_edge : source_color = vec3(0.45, 0.48, 0.34);
uniform float cell_size = 7.0;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p *= 2.07;
		amp *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	// 柔和棋盘草地分区（极克制，保留格感但不生硬）
	vec2 cell_idx = floor((wp + vec2(cell_size * 4.5)) / cell_size);
	float checker = mod(cell_idx.x + cell_idx.y, 2.0);
	vec3 base_col = mix(grass_a, grass_b, checker * 0.55);

	// 手绘青草层次与细腻笔触草叶纹理
	float macro = fbm(wp * 0.14);
	float tuft = fbm(wp * 1.15 + vec2(macro * 1.6));
	float blade = vnoise(wp * vec2(5.5, 9.0));

	vec3 col = mix(base_col, moss_tint, smoothstep(0.35, 0.78, macro) * 0.42);
	col = mix(col, grass_b * 1.12, smoothstep(0.52, 0.85, tuft) * 0.35);
	col *= 0.94 + 0.11 * blade;

	// 柔和地块边缘浅青线（融入草地，不再像现代网格）
	vec2 cell_uv = fract((wp + vec2(cell_size * 4.5)) / cell_size);
	float edge_d = min(min(cell_uv.x, 1.0 - cell_uv.x), min(cell_uv.y, 1.0 - cell_uv.y));
	float border_mask = 1.0 - smoothstep(0.012, 0.045, edge_d);
	col = mix(col, soil_edge, border_mask * 0.32);

	ALBEDO = col;
	ROUGHNESS = 0.95;
}
