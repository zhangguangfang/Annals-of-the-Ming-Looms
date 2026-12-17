shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform float cycles=0.;
uniform float tint=1.;
void vertex(){
	float p=abs(VERTEX.z);
	float beat=.48+.52*smoothstep(-.47,.27,cos(cycles*.233));
	float dy=(cos(cycles-.49*p)*beat*.99+.065)*p;
	dy-=max(.0,p-.609)*.626*sin(cycles-.35);
	VERTEX.y+=dy*.739;
	VERTEX.z*=1.-.272*dy*dy;
	VERTEX.x+=.065*dy;
}
void fragment(){
	ALBEDO=COLOR.rgb*tint;
}