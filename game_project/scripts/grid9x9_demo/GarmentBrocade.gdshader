shader_type canvas_item;

// 《大明织造录》明代工笔重彩 · 分层草木染与织金妆花流光着色器（Godot 4.7.2）
// mask_rgb: R=主衣身, G=领缘/下裙/膝襕, B=暗花提花区
// sheen_ao: R=柔和衣褶AO, G=丝绸褶峰高光, B=固定原彩保护区（紫檀衣架/素白中衣领/金属子母扣）

uniform sampler2D base_gray_tex : filter_linear_mipmap;
uniform sampler2D mask_rgb_tex : filter_linear_mipmap;
uniform sampler2D ink_lineart_tex : filter_linear_mipmap;
uniform sampler2D sheen_ao_tex : filter_linear_mipmap;
uniform sampler2D pattern_tex : filter_linear_mipmap, repeat_enable;

uniform vec4 main_color : source_color = vec4(0.635, 0.212, 0.180, 1.0);
uniform vec4 trim_color : source_color = vec4(0.227, 0.424, 0.310, 1.0);
uniform vec4 pattern_color : source_color = vec4(0.965, 0.925, 0.835, 1.0);

uniform float pattern_scale = 4.2;
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.44;
uniform float weave_contrast : hint_range(0.5, 1.6) = 1.0;
uniform float silk_sheen_strength : hint_range(0.0, 1.0) = 0.42;
uniform float gold_thread_strength : hint_range(0.0, 1.0) = 0.0;

// 礼部违制局部高亮
uniform float error_main : hint_range(0.0, 1.0) = 0.0;
uniform float error_trim : hint_range(0.0, 1.0) = 0.0;
uniform vec4 error_color : source_color = vec4(0.86, 0.18, 0.14, 1.0);

void fragment() {
	vec4 base = texture(base_gray_tex, UV);
	if (base.a < 0.015) {
		discard;
	}

	vec3 mask = texture(mask_rgb_tex, UV).rgb;
	vec3 aux = texture(sheen_ao_tex, UV).rgb;
	vec4 ink = texture(ink_lineart_tex, UV);

	float gray = clamp(mix(0.82, base.r, weave_contrast), 0.24, 1.04);
	float ao = mix(0.68, 1.0, aux.r);
	float sheen = aux.g * silk_sheen_strength;
	float protect_fixed = clamp(aux.b, 0.0, 1.0);

	// 1. 双区草木正色染制
	float w_r = mask.r;
	float w_g = mask.g;
	float w_total = w_r + w_g;
	vec3 dye = (w_total > 0.001)
		? (main_color.rgb * w_r + trim_color.rgb * w_g) / w_total
		: vec3(0.92, 0.88, 0.80);

	float luma = dot(dye, vec3(0.299, 0.587, 0.114));
	float dark_lift = smoothstep(0.30, 0.06, luma);

	// 基础丝绸明暗（保留工笔重彩柔润明度，玄黑不糊成死黑）
	vec3 col = dye * (gray * ao * 1.18) + vec3(0.032, 0.030, 0.034) * dark_lift * gray;
	vec3 sheen_tint = mix(vec3(1.0, 0.96, 0.88), dye + vec3(0.20), 0.36);
	col += sheen_tint * sheen * (0.28 + 0.48 * dark_lift);

	// 2. 明代传统暗花提花 + 织金妆花流光
	vec4 pat = texture(pattern_tex, UV * pattern_scale);
	float sweep = pow(max(0.0, 1.0 - abs(fract((UV.x * 0.65 + UV.y * 0.45) - TIME * 0.16) - 0.5) * 3.8), 2.4);
	float pat_amt = mask.b * pat.a * pattern_strength * (1.0 - protect_fixed);

	// 无金线时呈同色提花微亮；有金线时呈古赤金妆花并附带优雅流光
	vec3 tonal_pat = mix(dye * 1.32 + vec3(0.10, 0.09, 0.07), pattern_color.rgb * (0.72 + 0.34 * gray), 0.48);
	vec3 gold_pat = mix(vec3(0.86, 0.69, 0.31), vec3(1.0, 0.91, 0.60), clamp(0.35 + sweep * 0.65 + sheen * 0.4, 0.0, 1.0));
	vec3 pat_final = mix(tonal_pat, gold_pat * (0.74 + 0.34 * gray), gold_thread_strength);
	col = mix(col, pat_final, clamp(pat_amt * (1.0 + gold_thread_strength * 0.45), 0.0, 0.92));

	// 织金丝绸整体掠过的一抹柔和御光
	if (gold_thread_strength > 0.05) {
		col += vec3(0.96, 0.83, 0.48) * sweep * (0.04 + sheen * 0.16) * gold_thread_strength * (1.0 - protect_fixed);
	}

	// 3. 保护区（紫檀衣架、素白中衣领、金色子母扣）直出工笔重彩原色
	col = mix(col, base.rgb, protect_fixed);

	// 4. 轻盈工笔墨线层（暗色袍子上墨线稍提灰以保留层次）
	vec3 ink_rgb = mix(ink.rgb, vec3(0.24, 0.22, 0.20), dark_lift * 0.50);
	col = mix(col, ink_rgb, ink.a * 0.80 * (1.0 - protect_fixed * 0.88));

	// 5. 违制部位柔和红闪警示
	float pulse = 0.5 + 0.5 * sin(TIME * 4.5);
	float err = clamp(max(error_main * w_r, error_trim * w_g), 0.0, 1.0) * (1.0 - protect_fixed);
	col = mix(col, error_color.rgb, err * (0.24 + pulse * 0.30));

	COLOR = vec4(clamp(col, 0.0, 1.0), base.a);
}
