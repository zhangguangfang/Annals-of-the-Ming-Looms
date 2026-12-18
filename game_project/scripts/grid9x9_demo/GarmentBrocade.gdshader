shader_type canvas_item;
#include "ClothSurface.gdshaderinc"

// 《大明织造录》明代工笔重彩 · 分层草木染与织金妆花流光着色器（Godot 4.7.2）
// mask_rgb: R=主衣身, G=领缘/下裙/膝襕, B=暗花提花区
// sheen_ao: R=柔和衣褶AO, G=丝绸褶峰高光, B=固定原彩保护区（紫檀衣架/素白中衣领/金属子母扣）

uniform sampler2D base_gray_tex : filter_linear_mipmap;
uniform sampler2D mask_rgb_tex : filter_linear_mipmap;
uniform sampler2D ink_lineart_tex : filter_linear_mipmap;
uniform sampler2D sheen_ao_tex : filter_linear_mipmap;
uniform sampler2D pattern_tex : filter_linear_mipmap, repeat_enable;
// 两段式布料→成衣管线：直接采样第一段 SubViewport 生成的五维布料成品纹理
uniform sampler2D fabric_tex : filter_linear_mipmap, repeat_enable;
uniform float use_fabric_tex : hint_range(0.0, 1.0) = 0.0;
uniform float fabric_tile_scale = 2.0;

uniform vec4 main_color : source_color = vec4(0.635, 0.212, 0.180, 1.0);
uniform vec4 trim_color : source_color = vec4(0.227, 0.424, 0.310, 1.0);
uniform vec4 pattern_color : source_color = vec4(0.965, 0.925, 0.835, 1.0);

uniform vec4 last_main : source_color;
uniform vec4 last_trim : source_color;
uniform float dye_fill = 1.0;
uniform float glint = 1.0;
uniform float pattern_scale = 4.2;
uniform float pattern_strength : hint_range(0.0, 1.0) = 0.44;
uniform float weave_contrast : hint_range(0.5, 1.6) = 1.0;
uniform float silk_sheen_strength : hint_range(0.0, 1.0) = 0.42;
uniform float gold_thread_strength : hint_range(0.0, 1.0) = 0.0;

// 礼部违制局部高亮
uniform float error_main : hint_range(0.0, 1.0) = 0.0;
uniform float error_trim : hint_range(0.0, 1.0) = 0.0;
uniform vec4 error_color : source_color = vec4(0.86, 0.18, 0.14, 1.0);

varying float fade;

void vertex() {
	fade = COLOR.a;
}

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

	// 1. 双区草木正色染制（或两段式直接裁用第一段生成的五维布料图片！）
	float w_r = mask.r;
	float w_g = mask.g;
	float w_total = w_r + w_g;
	// 从衣摆向上浸染，沿褶皱偏移染液边界
	float boundary = 1.0 - UV.y + 0.022*sin(16.0*UV.x) + 0.045*(base.r-0.5);
	float dyed = smoothstep(boundary-0.12,boundary+0.12,dye_fill*1.4-0.2);
	vec3 body = mix(last_main.rgb,main_color.rgb,dyed);
	vec3 edging = mix(last_trim.rgb,trim_color.rgb,dyed);
	vec2 cloth_uv = UV * vec2(1.0,1.25);
	// 让织纹随衣褶轻轻弯折，避免花纹像平贴的纸片。
	cloth_uv.x += (base.r - 0.75)*0.012;
	vec2 grain = cloth_grain(cloth_uv * mix(160.0,119.0,max(ramie,openwork_strength)));
	vec3 fabric_sample = texture(fabric_tex, cloth_uv * fabric_tile_scale).rgb;
	vec3 body_source = mix(body, mix(last_main.rgb, fabric_sample, dyed), use_fabric_tex);
	vec3 dye = (w_total > 0.001)
		? (body_source * w_r + edging * w_g) / w_total
		: vec3(0.92, 0.88, 0.80);

	float luma = dot(dye, vec3(0.299, 0.587, 0.114));
	float dark_lift = 1.0 - smoothstep(0.06, 0.30, luma);

	// 基础丝绸明暗（保留工笔重彩柔润明度，玄黑不糊成死黑）
	vec3 col = dye * (gray * ao * 1.18) + vec3(0.032, 0.030, 0.034) * dark_lift * gray;
	vec3 sheen_tint = mix(vec3(1.0, 0.96, 0.88), dye + vec3(0.20), 0.36);
	float light = cloth_light(UV);
	float ridge = smoothstep(0.66,0.97,base.r) * ao;
	col += sheen_tint * sheen * (0.18 + 0.38 * dark_lift) * (0.72 + light);
	col *= 1.0 + grain.x * w_r;
	col += sheen_tint * silk * w_r * light * (0.035 + 0.17*ridge) * (1.0-0.75*luma);

	// 2. 明代传统暗花提花 + 织金妆花流光（两段式布料图已含提花与绣花，仅叠加织金流光及非两段式提花）
	vec4 pat = texture(pattern_tex, mix(UV*pattern_scale,cloth_uv*fabric_tile_scale*2.0,use_fabric_tex));
	float pat_amt = pat.a * pattern_strength * (1.0 - protect_fixed);

	// 无金线时呈同色提花微亮；有金线时呈古赤金妆花并附带优雅流光
	vec3 tonal_pat = mix(dye * 1.32 + vec3(0.10, 0.09, 0.07), pattern_color.rgb * (0.72 + 0.34 * gray), 0.48);
	vec3 gold_pat = spun_gold(0.16 + 0.66*light + 0.30*ridge,sin(cloth_uv.y*1206.36));
	vec3 pat_final = mix(tonal_pat, gold_pat * (0.74 + 0.34 * gray), gold_thread_strength);
	col = mix(col, pat_final, pat_amt * mask.b * (1.0 - use_fabric_tex));

	// 光沿金线走，暗部保留古金色。
	col = mix(col, gold_pat*(0.56+0.5*gray), clamp(2.1*pat_amt*gold_thread_strength*w_r*dyed*use_fabric_tex,0.0,1.0));

	// 仅在更换工艺、落印时扫过绣面，保持线稿清晰。
	float spec = max(0.0,1.0 - abs(UV.x*0.75 + UV.y*0.25 - (glint*1.4-0.2))*5.0);
	col += spec*spec * vec3(1.0,0.93,0.68) * (0.045 + 0.22*pat_amt + 0.16*sheen);

	// 3. 保护区（紫檀衣架、素白中衣领、金色子母扣）直出工笔重彩原色
	col = mix(col, base.rgb, protect_fixed);

	// 4. 轻盈工笔墨线层（暗色袍子上墨线稍提灰以保留层次）
	vec3 ink_rgb = mix(ink.rgb, vec3(0.24, 0.22, 0.20), dark_lift * 0.50);
	col = mix(col, ink_rgb, ink.a * 0.80 * (1.0 - protect_fixed * 0.88));

	// 5. 违制部位柔和红闪警示
	float pulse = 0.5 + 0.5 * sin(TIME * 4.5);
	float err = clamp(max(error_main * w_r, error_trim * w_g), 0.0, 1.0) * (1.0 - protect_fixed);
	col = mix(col, error_color.rgb, err * (0.24 + pulse * 0.30));

	float pore = (openwork_strength*0.078 + grain.y*0.38) * w_r * (1.0-ink.a) * (1.0-protect_fixed);
	pore *= (1.0 - pat_amt*1.8) * smoothstep(0.28,0.76,gray);
	COLOR = vec4(clamp(col, 0.0, 1.0), base.a*fade*(1.0-pore));
}
