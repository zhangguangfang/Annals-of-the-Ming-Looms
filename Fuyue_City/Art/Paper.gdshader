shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;
uniform vec3 tint:source_color=vec3(.775,.694,.574);
uniform sampler2D handscroll : source_color, filter_linear_mipmap, repeat_disable;
uniform float midnight=0.;
varying vec2 xz;
void vertex(){
    xz=VERTEX.xz;
}
void fragment(){
    vec2 dist=max(abs(xz)-vec2(5.55),vec2(0.));
    float edge=smoothstep(.0,1.45,length(dist));
    float grain=fract(sin(dot(floor(xz*135.),vec2(75.23,33.33)))*5463.);
    float wide=length((SCREEN_UV-vec2(.5))*vec2(.91,1.));
    float tone=(.759+.241*edge)*(.994+.013*grain)*(1.026-.115*smoothstep(.13,.77,wide));
    vec2 uv=SCREEN_UV;
    float ratio=VIEWPORT_SIZE.x/max(1.,VIEWPORT_SIZE.y);
    uv.y*=clamp(3./ratio,1.54,2.55);
    vec3 art = texture(handscroll,uv).rgb;
    float fog = (1.0-smoothstep(.17,.84,uv.y))*.614;
    vec3 mountain=tint*(art*mix(vec3(.996,1.099,1.293),vec3(1.15,1.22,1.59),midnight));
    vec3 paper=mix(tint,mountain,fog)*tone;
    ALBEDO=paper*.38;
    EMISSION=paper*.693;
    ROUGHNESS=1.;
}
void light(){
    if (LIGHT_IS_DIRECTIONAL) {
        float umbra=1.-smoothstep(5.42,10.42,length(xz));
        DIFFUSE_LIGHT += LIGHT_COLOR * mix(1.,ATTENUATION,umbra) * max(dot(NORMAL,LIGHT),.0)/PI*.92;
    }
}
