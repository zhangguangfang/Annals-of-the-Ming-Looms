shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 dye : source_color;
uniform vec4 trim : source_color;
uniform sampler2D motif : filter_linear_mipmap, repeat_enable;
uniform float pattern = 0.0;
uniform float lustre = 0.0;
uniform float gold = 0.0;

void fragment() {
	vec2 p = UV * vec2(3.0, 1.55);
	float area = texture(motif, p).a * pattern;
	float hem = smoothstep(0.89, 0.905, UV.y);
	float stripe = smoothstep(0.844,0.851,UV.y) * (1.0-smoothstep(0.861,0.868,UV.y));
	vec3 yarn = mix(mix(dye.rgb,vec3(1.0,0.85,0.54),0.48),vec3(0.95,0.57,0.13),gold);
	vec3 cloth = mix(dye.rgb, yarn, area*0.88);
	ALBEDO = mix(cloth,trim.rgb,hem + stripe*0.75);
	ROUGHNESS = 0.91 - 0.44*lustre - 0.26*area*gold;
	METALLIC = 0.42*area*gold;
}
