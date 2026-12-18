shader_type canvas_item;

// 实物样片：经纬、缎面折光、叠色暗纹。尺寸取自控件的逻辑像素。
uniform vec2 dimensions;
uniform vec4 tint : source_color;
uniform sampler2D motif : repeat_enable, filter_linear_mipmap;
uniform float lustre = 0.3;
uniform float gold = 0.0;
uniform float print_strength = 0.0;
uniform float highlight = 0.0;
uniform float weave = 1.0;

void fragment() {
	vec2 px = UV * dimensions;
	float diagonal = UV.x + 0.25*UV.y;
	float roll = sin(diagonal*11.0 + 0.22*sin(6.0*UV.y));
	float thread = sin(px.x*2.6*weave) * cos(px.y*2.4*weave);
	float fibre = sin(px.y*1.2 + 0.3*sin(px.x*0.2)) + cos(px.x*2.05);
	vec3 silk = tint.rgb * (0.95 + roll*(0.035 + 0.15*lustre) + (0.065*thread+0.022*fibre)*(1.1-lustre));
	float light = pow(max(0.0,roll),4.0)*lustre;
	silk += vec3(1.0,0.97,0.8)*(light*0.18 + 0.04*highlight);
	float pattern = texture(motif,px / 70.0).a * print_strength;
	float pale = smoothstep(0.56,0.74,dot(tint.rgb,vec3(0.30,0.59,0.11)));
	vec3 yarn = mix(vec3(1.0,0.94,0.77),vec3(0.93,0.68,0.28),gold);
	yarn = mix(yarn,vec3(0.43,0.27,0.13),pale);
	silk = mix(silk,yarn*(0.90+light*0.3),pattern);
	float hem = min(px.x,dimensions.x-px.x);
	if (hem > 3.0 && hem < 4.2) silk = mix(silk,vec3(1.0,0.92,0.72),0.42);
	COLOR = vec4(silk,COLOR.a);
}
