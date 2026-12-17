shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler3D field:repeat_enable,filter_linear;
uniform float t=0.;
uniform float spill=0.;
uniform float phase=0.;
uniform float wide=1.;
uniform float flow=1.;
uniform vec2 outwards=vec2(.0,1.);
varying float velocity;
void vertex(){
	float u=UV.x-.5;
	float a=UV.y;
	float v=a*6.31;
	float n=sin(t*1.17-v*.81+phase);
	float x=u*wide*(1.+a*1.49)+a*.65*n+.094*sqrt(a)*cos(43.*u+phase+v*1.43-t*1.26);
	float pace=1.46+.147*sin(phase)+spill*.21;
	float push=pace*v-.094*v*v+.409*sin(phase*6.+t*.39)*a*a;
	float drop=.943*v*v+(1.-cos(v*.66))*.24;
	float ripple=sin(u*16.+phase+a*3.)*.14+sin(32.*u-t*2.+v*5.)*.048;
	velocity=(v-.35*ripple);
	vec2 dir=normalize(outwards);
	vec2 displacement=dir*(push+ripple+v*.17*n+.41*a*sin(phase+v*1.32-t*1.44))+vec2(dir.y,-dir.x)*x;
	VERTEX=vec3(displacement.x,-drop+.04*sin(25.*u+phase-v),displacement.y);
}
void fragment(){
	float v=velocity-t*flow*1.23;
	vec4 n=texture(field,vec3(UV.x*.68+phase,.164*v,phase));
	vec4 a=texture(field,vec3(UV.x*3.1,.176*v,phase+.050));
	float u=abs(UV.x-.5)*2.;
	float torn=.4*n.a+.38*n.g+.22*a.r;
	float foam=smoothstep(.52,.79,torn)+(1.-smoothstep(.02,.26,UV.y))*.11;
	float pulse=sin(v*14.2+n.g*.52+phase);
	float front=(1.-u*u)*.37+.044*spill-.53*UV.y;
	if(torn+front<.338+.05*pulse)discard;
	vec3 color=mix(vec3(.243,.416,.46),vec3(.736,.815,.789),.44*n.g+.285*a.a+.15*pulse+foam*.59);
	color+=vec3(.235,.18,.12)*smoothstep(.59,.88,a.r);
	ALBEDO=mix(color,vec3(.723,.761,.829),smoothstep(.28,.84,UV.y));
}