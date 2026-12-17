shader_type canvas_item;
// 《负岳》域雾消散：progress 0→1 时，雾从 center（归一化域心）向外由噪声撕裂、完全散尽
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec2 center = vec2(0.5, 0.5);
uniform float spread = 0.6;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
			mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (progress <= 0.0) {
		COLOR = tex;
	} else if (progress >= 1.0) {
		COLOR = vec4(tex.rgb, 0.0);
	} else {
		// 以 16:9 画幅做等比例坐标，保证径向消散为圆形
		vec2 p = vec2(UV.x * 1.7777778, UV.y);
		vec2 ctr = vec2(center.x * 1.7777778, center.y);
		float d = distance(p, ctr) / max(spread, 0.001);
		// 两层低频噪声：让雾不是规则圆环，而是被撕成云絮再散尽
		float n = vnoise(p * 5.0 + vec2(3.1, 7.7)) * 0.62 + vnoise(p * 13.0 + vec2(11.3, 2.4)) * 0.38;
		float key = d + (n - 0.5) * 0.42;
		float front = mix(-0.45, 1.35, progress);
		float vis = smoothstep(front, front + 0.30, key);
		COLOR = vec4(tex.rgb, tex.a * vis);
	}
}
