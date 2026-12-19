shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(0.075, 0.115, 0.12, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.028, 0.045, 0.05, 1.0);
uniform vec4 warm_glow : source_color = vec4(0.72, 0.47, 0.19, 1.0);
uniform vec4 cool_glow : source_color = vec4(0.07, 0.18, 0.2, 1.0);

void fragment() {
	vec2 uv = UV;
	vec3 col = mix(top_color.rgb, bottom_color.rgb, smoothstep(0.0, 1.0, uv.y));
	float d1 = distance(uv, vec2(0.12, 0.06));
	col += warm_glow.rgb * 0.30 * smoothstep(0.8, 0.0, d1);
	float d2 = distance(uv, vec2(0.9, 0.96));
	col += cool_glow.rgb * 0.45 * smoothstep(0.8, 0.0, d2);
	float vig = smoothstep(0.98, 0.26, distance(uv, vec2(0.5, 0.5)));
	col *= mix(0.42, 1.0, vig);
	float n = fract(sin(dot(floor(uv * vec2(1600.0, 900.0)), vec2(12.9898, 78.233))) * 43758.5453);
	col += (n - 0.5) * 0.018;
	COLOR = vec4(col, 1.0);
}
