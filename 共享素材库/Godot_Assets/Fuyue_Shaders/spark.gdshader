shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform vec3 fire=vec3(1.,.71,.29);
void fragment(){ALBEDO=fire*COLOR.rgb;}