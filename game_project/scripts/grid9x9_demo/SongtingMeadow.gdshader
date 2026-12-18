shader_type spatial;
render_mode cull_disabled;

varying float terrain_height;

void vertex() {
	terrain_height = VERTEX.y;
}

void fragment() {
	// Zero is the buildable meadow. Retint the former bed below it as grass.
	float dry_bed = 1.0 - smoothstep(-0.012, 0.0, terrain_height);
	vec3 grass = vec3(0.23, 0.39, 0.10) * clamp(0.60 + COLOR.g, 0.8, 1.15);
	ALBEDO = mix(COLOR.rgb, grass, dry_bed);
	ROUGHNESS = 0.78;
}
