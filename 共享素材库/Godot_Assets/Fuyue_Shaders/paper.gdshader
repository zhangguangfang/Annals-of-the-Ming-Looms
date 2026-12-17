shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D paper:source_color,filter_linear_mipmap,repeat_disable;
uniform float wind=0.;
uniform float clock_s=0.;
uniform float light_up=1.;
uniform float temperature=0.;
void vertex(){
	float dist = max(.0,.515-UV.x);
	VERTEX.y+=wind*dist*(.094*sin(clock_s*4.23+UV.x*14.)+.047*cos(2.72*clock_s+UV.x*16.+UV.y*6.));
	VERTEX.x+=wind*dist*.031*cos(clock_s*6.72+UV.x*10.);
}
void fragment(){
	vec4 ink=texture(paper,UV);
	if(ink.a<.48)discard;
	vec3 c=ink.rgb*vec3(.784,.754,.834);
	float sun=smoothstep(.46,.73,UV.x)*.51;
	c+=ink.rgb*vec3(1.,.67,.42)*light_up*sun;
	c+=temperature*ink.rgb*vec3(.83,.88,.69)*light_up;
	ALBEDO=c;
}