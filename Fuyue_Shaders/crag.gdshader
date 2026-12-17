shader_type spatial;
render_mode cull_disabled, specular_disabled, fog_disabled;
uniform vec4 pigment:source_color;
uniform sampler3D rock_field:repeat_enable,filter_linear;
uniform float torch = 0.0;
uniform float motion_time = 0.;
uniform float town=0.;
uniform float brook=0.;
uniform float glyph=0.;
uniform float scale = 1.0;
uniform float plant = 0.0;
uniform float distant = 0.0;
varying vec3 coord;
varying vec3 up;
void vertex(){
	coord = VERTEX;
	up = normalize(mat3(MODEL_MATRIX)*NORMAL);
}
void fragment(){
	vec4 a=texture(rock_field,coord*scale*.078);
	vec4 b=texture(rock_field,coord*scale*.54);
	float slope = clamp(up.y,0.,1.);
	float grow = smoothstep(.44,.86,slope*.43+a.r*.34+b.g*.23)*(1.-plant);
	vec3 c=mix(pigment.rgb,vec3(.265,.31,.154),grow*.76)*(.65+.38*a.g+.19*b.a);
	c=mix(c,c*vec3(.466,.536,.617),distant*.84);
	float awake=smoothstep(-1.,.54,motion_time-35.25-.086*coord.x+.097*coord.z);
	float shine=.019*sin(motion_time*5.8+coord.x*5.7);
	float night=town*(1.-awake);
	c*=1.-.83*night*torch;
	c*=1.-.062*night;
	c*=1.-.194*(1.-smoothstep(.005,.038,a.b));
	vec3 glow=vec3(1.,.489,.089)*torch*(.979+shine)*(.072+.928*(1.-night));
	glow+=vec3(1.,.646,.219)*glyph*(.55+.38*smoothstep(33.11,34.34,motion_time));
	if(brook>.5){
		vec3 water=vec3(coord.x*1.15,coord.z,coord.y*.83+motion_time*1.43);
		float foam=texture(rock_field,water*.18).a+.27*texture(rock_field,water*.57).r;
		c=mix(vec3(.109,.276,.311),vec3(.329,.571,.628),smoothstep(.53,.977,foam));
		glow+=vec3(.98,.716,.481)*smoothstep(.772,1.,foam)*.21;
	}
	ALBEDO=c;
	EMISSION=c*mix(vec3(.097,.156,.22),vec3(.51,.57,.67),.27+.7*slope)+glow+town*c*vec3(.293,.225,.134)*(.36+.64*awake);
	ROUGHNESS=.9;
}
void light(){
	float k=smoothstep(-.18,1.,dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT+=ALBEDO*(.12+.88*k)*ATTENUATION*LIGHT_COLOR/PI;
}