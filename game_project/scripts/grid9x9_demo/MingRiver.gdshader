shader_type spatial;

uniform vec3 water_deep : source_color = vec3(0.20, 0.39, 0.39);
uniform vec3 water_shallow : source_color = vec3(0.28, 0.48, 0.46);
uniform vec3 foam_col : source_color = vec3(0.68, 0.77, 0.72);

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(234.12, 567.89));
	p += dot(p, p + 31.41);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = world_pos.xz;
	float t = TIME * 0.42;
	float wave1 = vnoise(vec2(wp.x * 0.45 - t * 1.1, wp.y * 1.4 + sin(wp.x * 0.3 + t) * 0.35));
	float wave2 = vnoise(vec2(wp.x * 1.1 - t * 1.8, wp.y * 2.6));
	float bank = smoothstep(2.1, 3.35, abs(wp.y));

	vec3 col = mix(water_deep, water_shallow, wave1 * 0.65 + bank * 0.45);
	float ripple = smoothstep(0.70, 0.88, wave1 * 0.55 + wave2 * 0.45);
	col = mix(col, foam_col, ripple * 0.24 + bank * 0.14);

	ALBEDO = col;
	ROUGHNESS = 0.58;
	SPECULAR = 0.15;
}
