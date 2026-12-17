shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float running : hint_range(0.0,1.0) = 1.0;
uniform float activity = 0.;
uniform float glow = 0.;
uniform float seconds = 0.;
uniform float wet = 0.;
uniform float breeze = 0.;
varying vec2 world_xz;
varying float height;

void vertex(){
    world_xz = VERTEX.xz;
    height = VERTEX.y;
    float f = dot(VERTEX.xz,vec2(.31,.63));
    float wind = (sin(1.4 * seconds+f)+.4*sin(2.03 * seconds+VERTEX.z*1.72));
    VERTEX.x += breeze * wind * smoothstep(.4, 4.,height) * .05;
    VERTEX.z += breeze * wind * .026 * smoothstep(.8, 5.,height);
    VERTEX.y += activity * (.012 * sin(f*5.+1.7*seconds) + .006*sin(8.*VERTEX.z+2.*seconds));
}

void fragment(){
    float field = round(UV2.x*8.);
    float radiance = clamp(UV2.y*6.,0.,6.);
    vec2 st=UV;
    vec3 grain_data=texture(grain,st).rgb;
    float value=grain_data.g;
    float rough=.71;
    float metal=0.;
    if(field==2.){ value=grain_data.r; rough=.62; }
    if(field==3.){ value=mix(grain_data.g,.54,.65); rough=.8; }
    if(field==4.){ rough=.82; }
    if(field==5.){ rough=.42; metal=.36; }
    if(field==6.){ rough=.59; value=mix(.5,grain_data.g,.78); }
    vec3 base=COLOR.rgb;
    if (OUTPUT_IS_SRGB) {base=pow(max(base,vec3(0.0)),vec3(1./2.2));}
    vec3 col=base*clamp(1.+(value-.52)*.387,.807,1.193);
    if(field==1.){
        vec2 coord=world_xz*.254;
        float a=texture(grain,coord+vec2(.019,-.12)*seconds).b;
        float b=texture(grain,coord.yx*.75+vec2(-.063,.029)*seconds).b;
        float foam=smoothstep(.765,.944,(a+b)*.50);
        col=base*(.85+.23*a+.16*b)+vec3(.21,.29,.28)*foam;
        rough=.254;metal=.132;
    }
    if(wet>.1 && field==4. && height<.34){rough=.36;col*=.78;}
    if(!FRONT_FACING){NORMAL=-NORMAL;}
    ALBEDO=col*mix(.882,.538,smoothstep(1.13,3.62,radiance));
    ROUGHNESS=clamp(rough+.18*(value-.5),.12,1.);
    METALLIC=metal;
    float flicker = .975+.018*sin(2.36*seconds+world_xz.x)+.012*sin(4.21*seconds+world_xz.y);
    float front=abs(dot(NORMAL,VIEW));
    float falloff=mix(1.,.617+.588*front,smoothstep(1.21,3.21,radiance));
    vec3 silk=base*mix(vec3(1.),vec3(1.08,.766,.646),smoothstep(.8,2.6,radiance));
    EMISSION=silk*(min(2.33,radiance)*falloff*flicker*(.136+glow*.441)*(.085+.915*running));
}

void light(){
    float ndl = max(dot(NORMAL,LIGHT),0.);
    float wrap = max((dot(NORMAL,LIGHT)+.18)/1.18,0.);
    vec3 diffuse = mix(ALBEDO,vec3(.775),.868) * LIGHT_COLOR * ATTENUATION / PI;
    DIFFUSE_LIGHT += diffuse * mix(ndl,wrap,.23) * (1.-METALLIC*.38);
    vec3 H = normalize(VIEW + LIGHT);
    float ndh = clamp(dot(H,NORMAL),0.,1.);
    float nh = mix(83.,8.,ROUGHNESS);
    float spec = pow(ndh,nh) * (.018 + METALLIC*.064);
    SPECULAR_LIGHT += LIGHT_COLOR * ATTENUATION * spec * ndl * mix(vec3(.96),ALBEDO,METALLIC);
}
