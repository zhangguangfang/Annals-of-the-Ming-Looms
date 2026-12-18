// 共用布面参数。经纬以纱线间距为单位，缩小时平滑过渡到平均覆盖率。
uniform float ramie = 0.0;
uniform float silk = 0.0;
uniform float openwork_strength = 0.0;
uniform float light_x = 0.42;

float yarn_hash(vec2 v) {
	vec3 q = fract(v.xyx * vec3(0.1031, 0.11369, 0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

// x 为纱线明暗，y 为绞经孔隙。粗麻用长短不一的竹节，丝线以平滑光泽为主。
vec2 cloth_grain(vec2 p) {
	vec2 footprint = fwidth(p);
	float detail = 1.0 - smoothstep(0.27, 0.56, max(footprint.x, footprint.y));
	p.x += 0.24 * openwork_strength * sin(p.y * 3.14159);
	p += (0.05 + 0.065*ramie) * sin(p.yx * 0.7 + sin(p*0.31));
	vec2 line = cos(p * 6.283185);
	float over = cos(3.14159*p.x) * cos(3.14159*p.y);
	float thread = 0.31 * (line.x + line.y) + 0.26 * over;
	vec2 cell = floor(p + 0.5);
	float nap = yarn_hash(cell) - 0.5;
	float slub = 0.0;
	if (ramie > 0.0) {
		vec2 lane = floor(p.yx + 0.5);
		vec2 offset = fract(lane * 0.61803) * 19.0;
		vec2 knot = (p + offset) / vec2(9.0, 16.0);
		float weft = yarn_hash(vec2(floor(knot.x), lane.x));
		float warp = yarn_hash(vec2(lane.y, floor(knot.y)));
		vec2 taper = sin(fract(knot) * 3.14159);
		slub = dot(pow(vec2(weft, warp),vec2(4.0)) - 0.20, taper) * 0.36;
	}
	float grain = (thread * (0.28 + 0.06*ramie) + nap * 0.24) * detail + slub;
	float hole = smoothstep(-0.48,0.89,-line.x) * smoothstep(-0.40,1.0,-line.y);
	return vec2(grain * (1.0 - 0.76*silk), openwork_strength * mix(0.20,hole,detail));
}

float cloth_light(vec2 uv) {
	float d = uv.x + 0.22 * (uv.y - 0.5) - light_x;
	return exp(-d*d*14.0);
}

vec3 spun_gold(float light, float strand) {
	vec3 metal = mix(vec3(0.69,0.39,0.11), vec3(1.0,0.81,0.38), smoothstep(0.0,0.74,light));
	return mix(metal, vec3(1.0,0.97,0.77), smoothstep(0.68,1.14,light + strand*0.12));
}
