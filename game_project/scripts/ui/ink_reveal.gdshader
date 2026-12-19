shader_type canvas_item;

uniform float reveal : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * noise(p);
		p *= 2.0;
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float n = fbm(UV * vec2(5.5, 3.2) + vec2(seed, seed * 0.73));
	float edge = n * 0.86 + (1.0 - UV.y) * 0.14;
	float r = reveal * 1.1;
	float mask = 1.0 - smoothstep(r - 0.14, r + 0.08, edge);
	float rim = smoothstep(r - 0.12, r - 0.02, edge) * (1.0 - smoothstep(r - 0.02, r + 0.08, edge));
	vec3 col = mix(c.rgb, c.rgb * 0.32, rim * 0.35);
	COLOR = vec4(col, c.a * mask);
}
