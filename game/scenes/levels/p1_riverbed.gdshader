shader_type spatial;
// River bed / bank beach for floor 1, round 2 (Joan: the rivers and the oasis read as a pale clay
// ribbon). Fully procedural pebbles (voronoi: each cell a rounded stone with its own tone) plus
// scattered larger stones, over wet gravel; wet and dark at the water, sandy-pebble beach on the
// bank, then a noisy dither edge so the bank melts into the ground instead of ending in a seam.
// Mesh vertex colour: R = lateral position (0 = at the water/centre, 1 = outer edge),
//                     G = 0 for the bed mesh, 1 for the bank-wedge mesh.
uniform sampler2D gravel_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform float pebble_scale = 5.5;
uniform float stone_scale = 0.95;

varying vec3 wpos;
varying float lat;
varying float mode;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lat = COLOR.r;
	mode = COLOR.g;
}

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
vec2 h22(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), u.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), u.x), u.y);
}
// Returns (height, id hash) of the nearest-cell pebble at p.
vec2 vor(vec2 p) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float best = 8.0;
	vec2 bid = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = h22(ip + g);
			float d = length(g + o - fp);
			if (d < best) { best = d; bid = ip + g; }
		}
	}
	float r = 0.38 + 0.2 * h21(bid + 3.7);
	float h = sqrt(max(1.0 - (best / r) * (best / r), 0.0));   // dome
	return vec2(h, h21(bid));
}
float height_at(vec2 p) {
	vec2 a = vor(p * pebble_scale);
	vec2 b = vor(p * stone_scale);
	float stone = step(0.62, b.y);
	return a.x * 0.12 + stone * b.x * 0.55;
}

void fragment() {
	vec2 p = wpos.xz;
	// Dithered outer edge of the bank wedge: melts into the ground.
	if (mode > 0.5) {
		float edge = lat + (vnoise(p * 2.6) - 0.5) * 0.7 + (vnoise(p * 9.0) - 0.5) * 0.25;
		if (edge > 0.86) {
			discard;
		}
	}
	vec2 a = vor(p * pebble_scale);
	vec2 b = vor(p * stone_scale);
	float stone = step(0.62, b.y);
	vec3 grav = texture(gravel_alb, p * 0.45).rgb * 0.7;
	// Pebble tones: grey / brown / ochre / greenish.
	vec3 pt = mix(vec3(0.22, 0.21, 0.20), vec3(0.36, 0.31, 0.23), a.y);
	pt = mix(pt, vec3(0.42, 0.40, 0.30), step(0.8, fract(a.y * 7.3)) * 0.7);
	pt *= 0.65 + 0.55 * a.x;
	vec3 st_c = texture(stone_alb, p * 0.35).rgb * (0.45 + 0.35 * b.y) * vec3(0.95, 0.93, 0.9);
	vec3 col = mix(grav * 0.55, pt, 0.72 * (0.4 + 0.6 * a.x));
	col = mix(col, st_c * (0.55 + 0.45 * b.x), stone * smoothstep(0.0, 0.25, b.x));
	float rough = 0.55;
	if (mode < 0.5) {
		// Bed: wet and dark, shinier toward the centre.
		col *= mix(0.62, 0.85, smoothstep(0.2, 1.0, lat));
		rough = mix(0.22, 0.5, smoothstep(0.1, 1.0, lat));
	} else {
		// Beach: from wet dark pebbles at the waterline to dry sandy gravel, then soil.
		vec3 sand = vec3(0.34, 0.29, 0.21);
		col = mix(col * 0.7, mix(col, sand, 0.45), smoothstep(0.05, 0.55, lat));
		col = mix(col, vec3(0.30, 0.25, 0.17), smoothstep(0.6, 0.9, lat) * 0.6);
		rough = mix(0.3, 0.9, smoothstep(0.0, 0.5, lat));
	}
	ALBEDO = col * (mode > 0.5 ? 0.72 : 1.0);
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	// Bump from the height field (finite differences in world space).
	float e = 0.04;
	float h0 = height_at(p);
	float hx = height_at(p + vec2(e, 0.0));
	float hz = height_at(p + vec2(0.0, e));
	vec3 nw = normalize(vec3(-(hx - h0) / e * 0.35, 1.0, -(hz - h0) / e * 0.35));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
