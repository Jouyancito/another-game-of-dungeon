shader_type spatial;
render_mode unshaded, cull_disabled;
// Far-LOD tree billboard baked from the REAL tree mesh (see scripts/p1_tree_impostor.gd). Y-locked
// to the camera; dither-fades in over [fade_begin, fade_end] while the real mesh fades out.
// Instance colour = small per-tree tone variation.
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float fade_begin = 100.0;
uniform float fade_end = 130.0;
uniform float tone = 0.92;

varying float dist;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	vec3 pos = MODEL_MATRIX[3].xyz;
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 to_cam = INV_VIEW_MATRIX[3].xyz - pos;
	dist = length(to_cam);
	to_cam.y = 0.0;
	to_cam = normalize(to_cam);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to_cam));
	vec3 world = pos + right * VERTEX.x * sc.x + vec3(0.0, 1.0, 0.0) * VERTEX.y * sc.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	vec4 t = texture(tex, UV);
	float fade = smoothstep(fade_begin, fade_end, dist);
	if (t.a < 0.5 || h21(FRAGCOORD.xy) > fade) {
		discard;
	}
	ALBEDO = t.rgb * COLOR.rgb * tone;
}
