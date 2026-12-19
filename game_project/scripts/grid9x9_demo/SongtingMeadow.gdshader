shader_type spatial;
render_mode cull_disabled;

varying float terrain_height;
varying vec2 ground;

void vertex() {
	terrain_height = VERTEX.y;
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float wash(vec2 p) {
	vec2 i = floor(p);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), t.x),
	           mix(hash(i + vec2(0, 1)), hash(i + 1.0), t.x), t.y);
}

void fragment() {
	// 沿用外圈坡地的顶点色，原河床仍覆草。
	float bed = 1.0 - smoothstep(-0.012, 0.0, terrain_height);
	vec3 bank = mix(COLOR.rgb, vec3(.23,.39,.10) * clamp(.6 + COLOR.g, .8, 1.15), bed);
	vec2 p = mat2(vec2(.8, .6), vec2(-.6, .8)) * ground;
	float broad = wash(p * vec2(.085,.112) + 19.6);
	float medium = wash(ground * .38 + broad);
	float flecks = wash(p * vec2(2.7, 4.6));
	// 远景以成片的草色为主，近看才显出细碎的笔触。
	float near_view = 1.0 - smoothstep(0.035, 0.14, length(fwidth(ground)));
	float v = .62 * broad + .26 * medium + .12 * mix(.5, flecks, near_view);
	vec3 lawn = mix(vec3(.082,.254,.106), vec3(.183,.37,.099), smoothstep(.18,.55,v));
	lawn = mix(lawn, vec3(.348,.477,.115), smoothstep(.49,.85,v));
	lawn *= 1.0 + .13 * (flecks - .5) * near_view;
	float edge = smoothstep(30.7,32.5,max(abs(ground.x),abs(ground.y)));
	ALBEDO = mix(lawn, bank, edge);
	ROUGHNESS = .91;
}
