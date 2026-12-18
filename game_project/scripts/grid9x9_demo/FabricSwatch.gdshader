shader_type canvas_item;
#include "ClothSurface.gdshaderinc"
uniform bool closeup = false;
uniform bool tile = false;

// 《大明织造录》五维布料实时生成着色器（第一段：材质 → 织法 → 提花 → 染色 → 绣花）
// 既用于在 SubViewport 中实时生成布料纹理（供成衣模板直接采样），
// 也可启用 use_bolt_mask 直接在尚衣绘坊展台呈现官府「布料敕令」展开匹卷。

uniform sampler2D weave_tex : filter_linear_mipmap, repeat_enable;      // R=纤维高度, G=丝光, B=罗眼镂空
uniform sampler2D jacquard_tex : filter_linear_mipmap, repeat_enable;   // 提花暗纹 RGBA
uniform sampler2D embroidery_tex : filter_linear_mipmap, repeat_enable; // 彩丝绣花 RGBA
uniform sampler2D bolt_mask_tex : filter_linear_mipmap;                 // R=匹面, G=垂褶阴影, B=金丝布边, A=遮罩

uniform vec4 dye_color : source_color = vec4(0.922, 0.890, 0.816, 1.0);
uniform vec4 last_dye_color : source_color = vec4(0.922, 0.890, 0.816, 1.0);
uniform float dye_fill : hint_range(0.0, 1.0) = 1.0;

uniform float weave_repeat = 2.6;
uniform float material_contrast : hint_range(0.6, 1.6) = 1.05;
uniform float sheen_strength : hint_range(0.0, 1.0) = 0.25;
uniform float gold_strength : hint_range(0.0, 1.0) = 0.0;

uniform float jacquard_scale = 2.1;
uniform float jacquard_strength : hint_range(0.0, 1.0) = 0.0;

uniform float embroidery_scale = 2.0;
uniform float embroidery_strength : hint_range(0.0, 1.0) = 0.0;

uniform float use_bolt_mask = 0.0;
uniform float glint = 1.0;
uniform float error_highlight : hint_range(0.0, 1.0) = 0.0;
uniform vec4 error_color : source_color = vec4(0.86, 0.18, 0.14, 1.0);

void fragment() {
	float mask_a = 1.0;
	float bolt_shade = 1.0;
	float selvedge = 0.0;
	vec2 sample_uv = UV;

	if (use_bolt_mask > 0.5) {
		vec4 bm = texture(bolt_mask_tex, UV);
		if (bm.a < 0.02) {
			discard;
		}
		mask_a = bm.a;
		bolt_shade = mix(0.62, 1.04, bm.g);
		selvedge = bm.b;
		sample_uv = vec2((UV.x - 0.17) * 1.52, (UV.y - 0.13) * 1.38);
	}

	// 展样用布面坐标挤压经线。裁衣用的平铺图不烘焙固定光源与垂褶。
	float phase = (UV.x + 0.18 * UV.y + 0.043 * sin(4.6*UV.y + 2.1*UV.x)) * 15.0;
	phase += 0.45*cos(6.2*UV.x-3.4*UV.y);
	phase += 0.72 * sin(phase * 0.63 - 1.8);
	float ridge = 0.5 + 0.5 * cos(phase);
	float light = cloth_light(UV);
	if (closeup) {
		sample_uv = (UV + vec2(0.019*sin(phase),0.017*cos(phase))) * vec2(0.86,0.675);
		bolt_shade = 0.71 + 0.34*ridge + 0.062*sin(phase*1.95);
	}
	// 1. 材质 × 织法肌理（R=高度, G=丝光, B=罗眼镂空）
	vec4 mw = texture(weave_tex, sample_uv * weave_repeat);
	float weave_h = mw.r;
	float sheen_m = mw.g;
	vec2 grain = vec2(0.0);
	if (closeup || use_bolt_mask > 0.5) {
		float density = mix(148.0, 103.0, max(ramie,openwork_strength));
		grain = cloth_grain(sample_uv * density * (closeup ? 1.0 : 1.4));
	}

	// 2. 草木染色（从下向上浸染动效）
	float boundary = 1.0 - UV.y + 0.022 * sin(14.0 * UV.x) + 0.04 * (weave_h - 0.5);
	float dyed = smoothstep(boundary - 0.12, boundary + 0.12, dye_fill * 1.4 - 0.2);
	vec3 dye = mix(last_dye_color.rgb, dye_color.rgb, dyed);

	float luma = dot(dye, vec3(0.299, 0.587, 0.114));
	float dark_lift = 1.0 - smoothstep(0.06, 0.30, luma);

	float shade = 0.97 + (weave_h - 0.5) * (tile ? 0.085 : 0.17) * material_contrast + grain.x;
	if (closeup) {
		// 细纤维顺着经纬延伸，垂褶的挤压会改变丝束的疏密。
		vec2 strand = sample_uv * 420.0;
		float fuzz = yarn_hash(floor(strand * vec2(1.0,0.075))) + yarn_hash(floor(strand * vec2(0.09,1.0))) - 1.0;
		shade += fuzz * (0.22 - 0.15*silk);
	}
	vec3 col = dye * shade + vec3(0.025, 0.023, 0.028) * dark_lift;

	// 斜向缎面/丝光折光
	float roll = 0.5 + 0.5*cos(phase + 0.82 - light_x);
	float spec_val = tile ? 0.0 : pow(roll, 3.4) * (0.32 + sheen_m) * sheen_strength * (0.46 + light);
	vec3 sheen_tint = mix(vec3(1.0, 0.96, 0.88), clamp(dye + vec3(0.20), 0.0, 1.0), 0.36);
	col += sheen_tint * spec_val * (0.28 + 0.38 * dark_lift);

	// 纱眼透出下层，提花与绣线在孔眼处仍保持实色。
	float pore = tile ? 0.0 : openwork_strength * (0.055 + 0.08*mw.b) + 0.50*grain.y;

	// 3. 提花暗纹（织在布底的同色提花或织锦赤金）
	if (jacquard_strength > 0.01) {
		vec4 jq = texture(jacquard_tex, sample_uv * jacquard_scale);
		float jq_amt = jq.a * jacquard_strength;
		pore *= 1.0 - jq.a;
		vec3 tonal = mix(clamp(dye * 1.32 + vec3(0.11, 0.10, 0.08), 0.0, 1.0), vec3(0.74, 0.69, 0.58), smoothstep(0.68, 0.86, luma));
		float shine = tile ? 0.53 : 0.13 + 0.48*light + 0.55*roll;
		float strand = sin(sample_uv.y * 753.98);
		vec3 gold_col = spun_gold(shine, strand) * (0.96 + 0.10*strand);
		vec3 jq_col = mix(tonal, gold_col, gold_strength);
		col = mix(col, jq_col, clamp(jq_amt * (1.0 + gold_strength * 1.45), 0.0, 1.0));
	}
	if (gold_strength > 0.8 && jacquard_strength < 0.01) {
		// 素地加金时仅显细纬，不凭空添加提花。
		float pick = 0.5 + 0.5*cos(sample_uv.y * 301.593);
		col = mix(col,spun_gold(tile ? 0.55 : light,0.0),0.43*pow(pick,9.0));
	}

	// 4. 绣花层（覆于布面之上的工笔彩丝刺绣）
	if (embroidery_strength > 0.01) {
		vec4 emb = texture(embroidery_tex, sample_uv * embroidery_scale);
		float ea = emb.a * embroidery_strength;
		pore *= 1.0 - ea;
		col = mix(col, emb.rgb, clamp(ea * 0.96, 0.0, 0.96));
	}
	if (closeup) {
		float edge = min(UV.x,1.0-UV.x);
		float hem = 1.0 - smoothstep(0.022,0.025,edge);
		float line = 1.0 - smoothstep(0.001,0.003,abs(edge-0.015));
		col = mix(col,dye*(0.78 + grain.x),hem*0.88);
		col = mix(col,mix(dye*1.45,spun_gold(0.4+light,0.0),gold_strength),line);
		col *= bolt_shade;
		pore *= 1.0-hem;
	}

	// 匹卷展示时的垂褶影调与官验金丝布边
	if (use_bolt_mask > 0.5) {
		col *= bolt_shade;
		if (selvedge > 0.2) {
			col = mix(col, vec3(0.92, 0.78, 0.44), selvedge * 0.75);
		}
		float gl = max(0.0, 1.0 - abs(UV.x * 0.75 + UV.y * 0.25 - (glint * 1.4 - 0.2)) * 5.0);
		col += gl * gl * vec3(1.0, 0.93, 0.68) * (0.06 + 0.18 * sheen_strength);

		if (error_highlight > 0.01) {
			float pulse = 0.5 + 0.5 * sin(TIME * 4.5);
			col = mix(col, error_color.rgb, error_highlight * (0.20 + pulse * 0.26));
		}
	}

	COLOR = vec4(clamp(col, 0.0, 1.0), mask_a * COLOR.a * (1.0-clamp(pore,0.0,0.94)));
}
