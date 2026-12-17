shader_type spatial;
render_mode cull_disabled, specular_disabled, fog_disabled;
uniform sampler3D stone:repeat_enable,filter_linear;
uniform float channel=0.;
uniform float opening=1.;
uniform float height=8.;
uniform float lit=0.;
uniform float hover=0.;
uniform float following=0.;
uniform float time_s=0.;
varying vec3 local;
varying vec3 world_normal;
void vertex(){
	local=VERTEX;
	world_normal=normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment(){
	vec3 n=normalize(world_normal);
	float up=clamp(.44+.58*n.y,0.,1.);
	vec4 fleck=texture(stone,local*.18);
	vec4 grain=texture(stone,local*.91);
	vec3 ink=max(vec3(.0),pow(max(COLOR.rgb,vec3(.00001)),vec3(.456))*1.028-.029);
	float step_line=0.;
	if(opening<.9999){
		float path=.39*length(local.xz)*.167+.54*clamp((local.y+.35)/(height+.35),0.,1.);
		float border=1.21*opening-.086-path-.072*fleck.g-.032*grain.r;
		if(border<0.)discard;
		step_line=(1.-smoothstep(.0,.092,border))*(1.-smoothstep(.89,1.,opening));
	}
	vec3 pigment=ink;
	pigment*=.791+.244*fleck.g+.155*grain.r;
	pigment*=.835+.165*smoothstep(.005,.028,fleck.b);
	float gold=smoothstep(.071,.32,pigment.r-pigment.b);
	float coast=1.-smoothstep(.14,.62,local.y);
	float turn=hover*.57+following;
	vec3 glow=vec3(.0);
	if(channel>.5 && channel<1.5){
		float flame=.967+.059*sin(time_s*4.79+local.x*6.21)+lit*.366;
		pigment=vec3(.95,.53,.126);
		glow=vec3(.99,.461,.067)*(.55+.23*turn)*flame;
	}
	if(channel>1.5 && channel<2.5){
		float light=texture(stone,local*.38+vec3(-time_s*.14,.1,0.)).g;
		float pool=texture(stone,local*.095+vec3(-time_s*.05,0.,0.)).r;
		pigment=mix(vec3(.12,.43,.45),vec3(.41,.87,.85),pool*.64+.35*light);
		glow+=vec3(.68,.79,.85)*smoothstep(.74,1.,light)*(.39+.6*lit);
	}
	if(channel>2.5){
		pigment=vec3(1.,.68,.25);
		glow+=vec3(1.,.51,.08)*(.47+.46*lit);
	}
	vec3 bounce=mix(vec3(.36,.37,.413),vec3(.646,.693,.727),up);
	bounce+=vec3(.14,.062,.02)*turn;
	glow+=vec3(.317,.148,.029)*turn*coast*(1.08+.31*sin(time_s*3.73+local.z));
	glow+=vec3(.213,.086,.021)*gold*(.47+lit*.38);
	ALBEDO=pigment;
	EMISSION=pigment*bounce+glow+vec3(1.,.574,.126)*step_line*(.795+.69*grain.r);
	ROUGHNESS=channel==2.?.29:.827;
}
void light(){
	float light=max(0.,dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT+=ALBEDO*(.063+.937*light)*ATTENUATION*LIGHT_COLOR/PI;
}