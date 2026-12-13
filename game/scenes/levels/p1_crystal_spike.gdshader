shader_type spatial;
render_mode cull_back;
// Ceiling / ground crystal (one shared material, round 3: pale blue-white like the vault). Round 2: sharper facets, more saturated, not washed out. Facet normals
// come from screen derivatives, so even the low-poly LOD mesh shows crisp flat faces; each face gets
// its own brightness from a hash of its normal. Instance colour = hue; far LOD uses the same shader
// with `detailed = false` (no rim/specular work, fewer texture-like effects).
uniform bool detailed = true;
uniform float glow = 0.30;
uniform float sat_push = 0.0;
varying float tip;

float h13(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	tip = UV.y;
}

void fragment() {
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float face = 0.35 + 1.1 * h13(floor(fn * 5.0 + 7.0));
	float rim = pow(1.0 - clamp(abs(dot(fn, normalize(VIEW))), 0.0, 1.0), 2.0);
	vec3 c = COLOR.rgb;
	// Keep saturation: push the channels apart instead of adding white.
	float m = max(c.r, max(c.g, c.b));
	c = mix(c, clamp((c - vec3(m * 0.35)) / (m * 0.65 + 0.001), 0.0, 1.0) * m, sat_push);
	ALBEDO = c * 0.7;
	float e = glow * face * (0.55 + 0.6 * tip) + (detailed ? rim * 0.45 : 0.15);
	EMISSION = c * e;
	NORMAL = fn;
	ROUGHNESS = detailed ? 0.08 : 0.5;
	SPECULAR = detailed ? 1.0 : 0.3;
}
