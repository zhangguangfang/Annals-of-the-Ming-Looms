shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
uniform sampler2D source_screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D terrain_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler3D cloud_field : repeat_enable, filter_linear;
uniform vec3 sunlight = vec3(-.4,.22,-.9);
uniform float clock_s=0.;
uniform float cue=0.;
uniform float ti=170.;
uniform float gallery=0.;
uniform float dawn=.8;
uniform float mist=1.;
uniform float break_cloud=0.;
uniform float veil_y=-13.;
uniform vec3 blast=vec3(-41.,-12.,0.);
uniform vec3 nostril=vec3(-60.,0.,4.);
uniform mat4 hull;
uniform float exhale=0.;
uniform float ripples=1.;
uniform vec2 flame_uv=vec2(-2.);
uniform vec2 eye_uv=vec2(-2.);
uniform float flame_power=0.;
uniform float eye_power=0.;
uniform float fade=1.;
uniform int steps=36;
uniform float aspect=1.7778;
uniform float grade=1.;
uniform float focus=0.;
uniform float aperture=0.;
uniform float warmth=0.;
float hash(vec2 p){
	vec3 m=fract(vec3(p.xyx)*vec3(.129,.331,.123));m+=dot(m,m.zyx+33.227);
	return fract((m.x+m.y)*m.z);
}
void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
}
vec3 sky(vec3 rd,float disc,float facing,vec3 sun){
	float h=max(rd.y,.012);
	float t=clamp(h*1.97,0.,1.);
	vec3 dusk=mix(vec3(.45,.458,.55),vec3(.13,.204,.314),t);
	vec3 azure=mix(vec3(.988,.676,.478),vec3(.113,.251,.426),pow(t,.89));
	vec3 c=mix(dusk,azure,dawn);
	float rim=clamp(.11+facing*.89,0.,1.);
	c+=rim*vec3(.28,.145,.042)*exp(-h*3.4);
	// High clouds use a second projection and a different wind speed.
	vec2 uv=rd.xz/max(rd.y+.04,.045)*.124+vec2(clock_s*.0011,0.);
	vec3 cm=vec3(uv.x,.267,uv.y*.92);
	float f=texture(cloud_field,cm).r*.59+texture(cloud_field,cm*2.83).g*.3+texture(cloud_field,cm*5.8).r*.11;
	float bank=smoothstep(.369,.614,f)*smoothstep(.0,.16,h);
	vec3 tint=mix(vec3(.41,.37,.471),vec3(.963,.582,.341),rim);
	vec3 shade=mix(tint,mix(vec3(.32,.328,.475),vec3(.56,.426,.46),dawn),smoothstep(.47,.79,f));
	shade+=vec3(.376,.211,.081)*(1.-smoothstep(.004,.072,abs(f-.456)))*rim;
	c=mix(c,shade,bank*.88);
	c+=vec3(1.,.55,.19)*(.615*exp(-disc*10.)+.28*exp(-disc*2.81))*(.7+.3*dawn);
	c+=vec3(1.,.93,.762)*(1.-smoothstep(.029,.031,disc));
	return c;
}
float density(vec3 p, float dis){
	vec3 l=p-blast;
	float radius=length(l.xz);
	float front=clamp((clock_s-11.76)*5.26,0.,57.);
	float wave=(radius-front)*.161;
	float displacement=break_cloud*exp(-wave*wave);
	float hollow=break_cloud*(1.-smoothstep(-14.,0.,radius-front));
	p.xz-=l.xz*(displacement*.114+hollow*.056);
	p.y+=5.85*hollow;
	vec3 wind=vec3(clock_s*.79,.0,-clock_s*.28);
	vec3 q=p-wind;
	float dn=texture(cloud_field,q*.0063).r;
	float b=texture(cloud_field,q*.022+vec3(.0,.22,.0)).r;
	float lvl=veil_y+dn*15.84-6.33+displacement*(5.2+6.*b);
	lvl-=smoothstep(38.6,49.,cue)*5.73*exp(-length((p.xz-vec2(-16.,11.))*vec2(.016,.033)));
	float body=clamp(.59+(lvl-p.y)*.149,0.,1.);
	float layer=smoothstep(0.,.65,body)*(.22+.33*body+.29*b+.21*dn);
	float cloud=layer-.491+.397*(b-.41)+.066*(texture(cloud_field,q*.048).a-.5);
	// Broken veils hang in the valleys above the denser bed.
	float wisp=(texture(cloud_field,q*vec3(.013,.066,.013)+.135).g-.545)*.63-abs(p.y-veil_y-7.-dn*4.)*.036;
	float smoke=0.;
	if(exhale>.001){
		vec3 axis=normalize(vec3(-.765,-.411,.53));
		vec3 dv=p-nostril;
		float s=dot(axis,dv);
		float r=length(dv-axis*s);
		float breath_w=.46+.315*max(.0,s);
		float falloff=1.-smoothstep(breath_w*.12,breath_w*1.24,r);
		float drift=ti>150.?cue-30.16:ti-.47;
		float pulse=exp(-pow(abs(s-4.88*drift)/4.3,2.));
		float vapor=texture(cloud_field,(p-axis*clock_s*4.3)*.036).r;
		smoke=falloff*smoothstep(-.6,.78,s)*(.047+.35*vapor)*exhale*pulse;
	}
	if(p.x>-24. && p.x<29. && p.y<4. && abs(p.z)>12.){
		vec3 local=(hull*vec4(p,1.)).xyz;
		vec3 lanes=abs(vec3(local.x)+vec3(14.21,-5.5,-18.39));
		float fall=min(min(lanes.x,lanes.y),lanes.z+.73);
		float bank=abs(local.z)-(23.92-.0092*local.x*local.x);
		vec3 water=vec3(local.x,local.y*.56+clock_s*4.32,local.z);
		float spray=texture(cloud_field,water*.03741).g;
		float froth=smoothstep(.28,.89,spray+.49*(b-.47))*.445;
		float width=1.86+smoothstep(2.,21.,-local.y)*5.54;
		float v=1.-smoothstep(0.,width,length(vec2(fall,bank)));
		smoke+=smoothstep(1.76,17.,-local.y)*v*froth*ripples;
	}
	return (max(cloud,wisp*.39+.00485)+smoke)*smoothstep(1.1,11.,dis);
}
void fragment(){
	vec2 uv=SCREEN_UV;
	float z=texture(terrain_depth,uv).r;
	vec4 point=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,z*2.-1.,1.);
	vec3 path=point.xyz/max(point.w,.0000001);
	vec3 rd=normalize(mat3(INV_VIEW_MATRIX)*path);
	vec3 ro=CAMERA_POSITION_WORLD;
	float dist=length(path);
	vec3 sun=normalize(sunlight);
	float disc=length(rd-sun);
	float front=max(dot(rd,sun),0.);
	float facing=pow(front,6.);
	vec3 c=texture(source_screen,uv).rgb;
	if(aperture>.0001 && dist>focus+.42){
		vec3 sum=c;
		float radius=aperture*(1.-exp(-.38*(dist-focus-.42)));
		for(int i=1;i<17;i++){
			float a=float(i)*2.399964;
			vec2 du=vec2(cos(a)/aspect,sin(a))*sqrt(float(i)*.0625)*radius;
			sum+=texture(source_screen,uv+du).rgb;
		}
		c=sum/17.;
	}
	vec3 skycol=sky(rd,disc,facing,sun);
	vec3 fog=mix(vec3(.504,.608,.76),vec3(.992,.711,.56),pow(front,3.4));
	fog=mix(fog*vec3(.68,.74,.838),fog,dawn);
	vec3 soft=mix(fog,skycol,.275);
	soft=mix(soft,vec3(.552,.60,.743),.24*smoothstep(107.,251.,dist)*(.63+.37*dawn));
	float d=max(0.,dist-3.);
	float atten=1.-exp(-d*(.00246+.00056*mist));
	c=mix(c,soft,atten);
	c=mix(c,skycol,smoothstep(166.,369.,dist)*.8);
	if(z<.0000001)c=skycol;
	float t0=0.;
	float t1=min(dist,212.);
	float low=veil_y-18.;
	float high=veil_y+20.75;
	if(abs(rd.y)>.0001){
		float aa=(low-ro.y)/rd.y, bb=(high-ro.y)/rd.y;
		t0=max(0.,min(aa,bb));
		t1=min(t1,max(aa,bb));
	}
	float trans=1.;
	vec3 total=vec3(0.);
	float rr=hash(floor(uv*VIEWPORT_SIZE));
	if(t1>t0 && gallery<.5){
		float ds=(t1-t0)/float(steps);
		float t=t0+ds*(.18+rr*.64);
		for(int i=0;i<steps;i++){
			vec3 p=ro+t*rd;
			float rho=density(p,t);
			if(rho>.0001){
				float ao=max(.0,density(p+sun*4.75,t));
				float amb=clamp(.35+(p.y-veil_y)*.039,0.,1.);
				float nd=clamp(.51+(rho-ao)*2.48-ao*.23,0.,1.);
				float amount=1.-exp(-rho*ds*.47*mist);
				vec3 blue=mix(vec3(.182,.253,.344),vec3(.644,.676,.783),amb);
				vec3 white=mix(vec3(.62,.618,.725),vec3(1.,.871,.746),dawn);
				vec3 cloud=mix(blue,white,nd*.74);
				vec3 loc=(hull*vec4(p,1.)).xyz;
				float shade=1.-smoothstep(.6,1.14,length((loc.xz+vec2(10.,-2.))*vec2(.022,.046)));
				cloud*=1.-.32*shade*smoothstep(5.,16.,-loc.y)*ripples;
				cloud+=vec3(1.,.556,.248)*(.14+.36*facing)*nd;
				cloud=mix(cloud,fog,clamp(t*.0037,.0,.77));
				total+=trans*cloud*amount;
				trans*=1.-amount;
				if(trans<.012)break;
			}
			t+=ds;
		}
	}
	c=c*trans+total;
	float halo=exp(-disc*4.4)*.274;
	c+=halo*vec3(1.,.49,.17);
	vec2 beam=normalize(rd.xy-sun.xy+vec2(.0001));
	float rays=texture(cloud_field,vec3(beam*1.9,.41+clock_s*.001)).r;
	c+=pow(max(.0,rays),2.5)*exp(-disc*3.7)*vec3(.217,.124,.069)*smoothstep(9.,51.,dist);
	c+=vec3(.112,.069,.024)*warmth*(1.-smoothstep(.0,.37,uv.x))*smoothstep(11.,65.,dist);
	float lantern=length((uv-flame_uv)*vec2(aspect,1.));
	c+=vec3(1.,.393,.075)*flame_power*(1.08*exp(-lantern*137.)+.43*exp(-lantern*31.));
	float eye=length((uv-eye_uv)*vec2(aspect,1.));
	c+=vec3(1.,.412,.041)*eye_power*(.26*exp(-eye*57.)+.111*exp(-eye*14.));
	if(gallery>.5){
		float grad=clamp(.94*uv.y+.32*uv.x,0.,1.);
		vec3 bg=mix(vec3(.286,.331,.381),vec3(.916,.84,.728),grad);
		c=z<.0000001?bg:texture(source_screen,uv).rgb;
	}
	float vig=smoothstep(.23,.81,length((uv-.5)*vec2(1.12,1.)));
	c=clamp((c-.39)*1.122+.397,vec3(.0),vec3(1.3));
	c=mix(c,c*vec3(.886,1.,1.079)+vec3(.018,.029,.053),.84*(1.-smoothstep(.01,.512,c.g)));
	c*=1.-vig*.185;
	c+=.012*(rr-.5);
	ALBEDO=mix(vec3(.031,.041,.065),c,fade);
	ALPHA=1.;
}