shader_type canvas_item;

// 《大明织造录》v1.1 平铺样衣分层草木染与暗花着色器（Godot 4.7.2）
// 分区 Mask 约定：R = 主衣身，G = 领缘/护领/下裙/膝襕，B = 暗花提花区（可与 R/G 重叠）
// 配套贴图尺寸：768x960；sheen_ao 通道：R=AO阴影，G=丝绸光泽，B=中衣白领/金属扣保护区

uniform sampler2D base_gray_tex : filter_linear_mipmap;
uniform sampler2D mask_rgb_tex : filter_linear_mipmap;
uniform sampler2D ink_lineart_tex : filter_linear_mipmap;
uniform sampler2D sheen_ao_tex : filter_linear_mipmap;
uniform sampler2D pattern_tex : filter_linear_mipmap, repeat_enable;

uniform vec4 main_color : source_color = vec4(0.184, 0.357, 0.451, 1.0);   // 菘蓝青默认
uniform vec4 trim_color : source_color = vec4(0.176, 0.243, 0.314, 1.0);   // 领缘/下裙默认
uniform vec4 pattern_color : source_color = vec4(0.953, 0.914, 0.820, 1.0);

uniform float pattern_scale = 5.5;
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.42;
uniform float weave_contrast : hint_range(0.0, 2.0) = 1.0;
uniform float silk_sheen_strength : hint_range(0.0, 1.0) = 0.35;
uniform float gold_thread_strength : hint_range(0.0, 1.0) = 0.0;

// 报错高亮（仅用于设计台指明错误部位，不含任何自动改错逻辑）
uniform float error_main : hint_range(0.0, 1.0) = 0.0;
uniform float error_trim : hint_range(0.0, 1.0) = 0.0;
uniform vec4 error_color : source_color = vec4(0.84, 0.16, 0.14, 1.0);
uniform float pulse_strength : hint_range(0.0, 1.0) = 0.35;

void fragment() {
	vec4 base = texture(base_gray_tex, UV);
	if (base.a < 0.01) {
		discard;
	}

	vec3 mask = texture(mask_rgb_tex, UV).rgb;
	vec3 aux = texture(sheen_ao_tex, UV).rgb;
	vec4 ink = texture(ink_lineart_tex, UV);

	float gray = clamp(mix(0.86, base.r, weave_contrast), 0.18, 1.0);
	float ao = mix(0.68, 1.0, aux.r);
	float sheen = aux.g * silk_sheen_strength;
	float protect_fixed = aux.b;

	float w_r = mask.r;
	float w_g = mask.g;
	float w_sum = max(w_r + w_g, 1.0);
	vec3 dye = mix(vec3(0.94, 0.91, 0.85), (main_color.rgb * w_r + trim_color.rgb * w_g) / w_sum, clamp(w_r + w_g, 0.0, 1.0));
	dye = mix(dye, base.rgb, protect_fixed * 0.88);

	float luma = dot(dye, vec3(0.299, 0.587, 0.114));
	float dark_lift = smoothstep(0.32, 0.08, luma);
	vec3 col = dye * (gray * ao * 1.12);
	col += mix(vec3(1.0, 0.97, 0.92), dye + vec3(0.18), 0.35) * sheen * (0.28 + 0.52 * dark_lift);

	vec4 pat = texture(pattern_tex, UV * pattern_scale);
	float pat_amt = mask.b * pat.a * pattern_strength * (1.0 - protect_fixed);
	vec3 pat_tint = mix(pattern_color.rgb, vec3(0.87, 0.72, 0.34), gold_thread_strength);
	col = mix(col, mix(col, pat_tint * (0.72 + 0.35 * gray), 0.82), pat_amt);

	vec3 ink_rgb = mix(ink.rgb, vec3(0.32, 0.30, 0.28), dark_lift * 0.55);
	col = mix(col, ink_rgb, ink.a * 0.92);

	float pulse = 0.5 + 0.5 * sin(TIME * 4.2);
	float err = clamp(max(error_main * w_r, error_trim * w_g), 0.0, 1.0);
	col = mix(col, error_color.rgb, err * (0.28 + pulse * pulse_strength));

	COLOR = vec4(clamp(col, 0.0, 1.0), base.a);
}
