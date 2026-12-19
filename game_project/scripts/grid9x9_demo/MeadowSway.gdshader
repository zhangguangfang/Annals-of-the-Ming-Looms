shader_type spatial;
render_mode cull_disabled;

uniform sampler2D clearings : filter_nearest, repeat_disable;
varying vec3 pigment;

void vertex() {
	vec3 pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// 用投影宽度同时适配透视与俯视。草叶先收起，花穗保留为小片亮色。
	vec4 origin = PROJECTION_MATRIX * MODELVIEW_MATRIX[3];
	float scale = abs(PROJECTION_MATRIX[1][1] / origin.w);
	float close = smoothstep(.023, .064, scale);
	float detail = mix(sqrt(close), .64 + .36 * close, INSTANCE_CUSTOM.w);
	VERTEX *= detail;
	float height = max(VERTEX.y, 0.0);
	float wave = sin(dot(pos.xz, vec2(.73, .52)) - TIME * 1.7);
	float gust = sin(dot(pos.xz, vec2(.35, -.45)) - TIME * 1.23);
	VERTEX.xz += (transpose(mat3(MODEL_MATRIX)) * vec3(1.,0.,.45)).xz
	              * (.13 + wave * .185 + gust * .11) * height * height;
	if (textureLod(clearings, INSTANCE_CUSTOM.xy, 0.0).r > .5) {
		VERTEX = vec3(0.0);
	}
	vec3 leaves = COLOR.rgb * vec3(1.08, 1.06, 1.0) + vec3(.018, .038, .012);
	pigment = mix(leaves, COLOR.rgb, smoothstep(.52, .86, COLOR.r)) * INSTANCE_CUSTOM.z;
	pigment = mix(vec3(.19,.37,.102), pigment, mix(.39,.96,close) + INSTANCE_CUSTOM.w * .04);
}

void fragment() {
	// 叶面两侧都朝上取光，避免背光面在远处碎成黑点。
	NORMAL = VIEW_MATRIX[1].xyz;
	ALBEDO = pigment;
	ROUGHNESS = .92;
}
