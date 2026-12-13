shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
// Crystal vault, round 3 (Joan, 2026-11-28; canon: crystal_ceiling_prairie_key.png).
// The "sky" IS a mass of pale blue faceted crystal that glows: dense small flat facets with soft
// per-facet brightness, bright facet edges and sparse glints. No smooth sky, no clouds, no
// fracture lines, no saturated stained-glass cells. Hierarchy of the 18F: a brighter WHITE core
// near `core_xz` (reads as the sun) fading out to pale blue (reads as sky) around it.
uniform vec3 base_col : source_color = vec3(0.40, 0.64, 0.93);
uniform vec3 core_col : source_color = vec3(0.97, 0.99, 1.0);
uniform vec2 core_xz = vec2(0.0, 0.0);
uniform float core_radius = 95.0;
uniform float brightness = 1.0;
uniform float facet_size = 6.5;

vec2 h22(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

// Voronoi facets: returns x = per-facet random, y = distance to the facet edge (0 at the edge),
// z = second random (glint / tilt).
vec3 facets(vec2 p) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float d1 = 8.0, d2 = 8.0;
	vec2 id1 = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = h22(ip + g);
			vec2 r = g + o - fp;
			float d = dot(r, r);
			if (d < d1) { d2 = d1; d1 = d; id1 = ip + g; }
			else if (d < d2) { d2 = d; }
		}
	}
	vec2 hh = h22(id1 + 11.7);
	return vec3(hh.x, sqrt(d2) - sqrt(d1), hh.y);
}

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = wp.xz;
	vec3 big = facets(p / facet_size);
	vec3 fine = facets(p / (facet_size * 0.22) + 3.1);
	// Dense small facets carry the crystal read (like the dense flecks of the key image); the big
	// facets only modulate gently, so no stained-glass cells and no visible seams.
	float tone = 0.90 + 0.10 * big.x + 0.40 * (fine.x - 0.5);
	vec3 col = base_col * tone;
	// A fraction of the small facets catch the light and go near-white (sparkle mass).
	float lit = smoothstep(0.72, 0.95, fine.x);
	col = mix(col, vec3(0.80, 0.92, 1.0), 0.45 * lit);
	// Very faint facet edge light.
	col = mix(col, vec3(0.85, 0.94, 1.0), 0.10 * (1.0 - smoothstep(0.0, 0.06, fine.y)));
	// Sparse glints that twinkle.
	float tw = step(0.985, fine.z) * (0.5 + 0.5 * sin(TIME * (1.2 + 2.0 * fine.x) + fine.z * 40.0));
	col += tw * vec3(0.35, 0.42, 0.48);
	// White core ("sun") fading into the blue sky; kept below pure white so detail survives.
	float dc = length(p - core_xz) / core_radius;
	float core = 1.0 - smoothstep(0.0, 1.0, dc);
	core *= core;
	col = mix(col, core_col * (0.92 + 0.22 * fine.x), core * 0.85);
	ALBEDO = col * brightness;
}
