shader_type spatial;
render_mode cull_back;
// Tower wall, round 3 (Joan; canon crystal_ceiling_prairie_key.png): pale grey-white rock with long
// VERTICAL streaks that catches and bounces the light of the crystal vault. World-space, keyed on
// the angle around the tower + world height, so segments never show seams and it needs no UVs.
uniform vec3 rock_light : source_color = vec3(0.80, 0.83, 0.86);
uniform vec3 rock_dark : source_color = vec3(0.46, 0.50, 0.57);
uniform float bounce = 0.38;

float h21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), u.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), u.x), u.y);
}

varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float u = atan(wpos.z, wpos.x) * 260.0;   // ~arc length along the wall (m)
	float v = wpos.y;
	// Long vertical streaks: noise stretched ~25x along height, 2 octaves + fine grain.
	float s1 = vn(vec2(u * 0.55, v * 0.02));
	float s2 = vn(vec2(u * 1.7 + 9.0, v * 0.05));
	float grain = vn(vec2(u * 4.0, v * 0.6));
	float t = clamp(0.55 * s1 + 0.35 * s2 + 0.10 * grain, 0.0, 1.0);
	// Wide soft bands (dark vertical crevices) from a slower, sharper term.
	float crack = smoothstep(0.62, 0.8, vn(vec2(u * 0.9 + 31.0, v * 0.012)));
	vec3 col = mix(rock_dark, rock_light, t);
	col = mix(col, rock_dark * 0.85, crack * 0.5);
	ALBEDO = col;
	ROUGHNESS = 0.9;
	// Bounce: the wall receives the vault's light and gives it back (reads luminous, not stone-dark).
	EMISSION = col * bounce;
}
