shader_type canvas_item;

// 将原补纹的局部明度梯度映到墨线，再按平行短针的长度铺色。
uniform vec4 region = vec4(0.0,0.0,1.0,1.0);
uniform float progress : hint_range(0.0, 1.0) = 1.0;
varying float opacity;
void vertex() {
	opacity = COLOR.a;
}

void fragment() {
	vec2 local = (UV - region.xy) / region.zw;
	vec4 art = texture(TEXTURE,UV);
	vec3 dx = texture(TEXTURE,UV + vec2(TEXTURE_PIXEL_SIZE.x,0.0)).rgb - art.rgb;
	vec3 dy = texture(TEXTURE,UV + vec2(0.0,TEXTURE_PIXEL_SIZE.y)).rgb - art.rgb;
	float ink = smoothstep(0.055,0.53,length(dx)+length(dy));
	vec2 px = local / TEXTURE_PIXEL_SIZE;
	float flax = 0.025*sin(2.3*px.y)*sin(2.6*px.x);
	vec3 linen = vec3(0.87,0.78,0.60) + flax;
	float outline = smoothstep(local.y-0.08,local.y+0.08,progress*4.8);
	vec3 ground = mix(linen, vec3(0.34,0.20,0.10),ink*(0.16+0.84*outline));

	// 相邻丝线错开，已绣部分带有短暂的丝线反光。
	float angle = mix(-0.55,0.65,art.r);
	vec2 stitch = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*px;
	float strand = floor(stitch.x/2.4);
	float offset = fract(sin(strand*0.35)*78.238);
	float line = 0.5+0.5*cos(stitch.x*2.618);
	float pos = local.y + 0.034*sin(9.0*local.x) + 0.045*offset;
	float lead = (progress-0.21)*1.94-0.07;
	float fill = smoothstep(pos-0.008,pos+0.008,lead);
	float edge = 1.0-smoothstep(0.004,0.046,abs(lead-pos));
	vec3 thread = art.rgb*(0.90+0.18*line) + vec3(1.0,0.83,0.42)*edge*line;
	vec3 result = mix(ground,thread,fill);
	float sweep = 1.0-smoothstep(0.01,0.14,abs(local.x*0.7+local.y*0.3 - (progress-0.8)*6.4));
	result = mix(result,art.rgb,smoothstep(0.81,0.98,progress));
	result += vec3(1.0,0.83,0.48)*sweep*(0.07+ink*0.32);
	COLOR = vec4(result,art.a*opacity);
}
