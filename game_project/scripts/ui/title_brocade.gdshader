shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.16, 0.26, 0.24, 1.0);
uniform vec4 thread_color : source_color = vec4(0.78, 0.61, 0.34, 0.30);
uniform float weave_scale = 20.0;

void fragment() {
	vec2 uv = UV * vec2(weave_scale, weave_scale * 0.45);
	float weave = step(0.5, fract((uv.x + uv.y) * 0.5));
	float fine = sin((uv.x - uv.y) * 6.28318) * 0.5 + 0.5;
	vec3 col = base_color.rgb;
	col = mix(col, col * 0.78, weave * 0.32);
	col += thread_color.rgb * fine * thread_color.a;
	float edge = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.82, UV.y);
	col *= mix(0.72, 1.0, edge);
	COLOR = vec4(col, 1.0);
}
