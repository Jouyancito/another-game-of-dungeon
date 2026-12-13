shader_type spatial;
// P1 prairie ground. Vertex RGB = zone colour (lush near water, straw far from it, patches);
// vertex A = 1 - dirt amount (A=1 keeps pure grass, so meshes that never set it stay grass).
// Why a shader instead of StandardMaterial3D + MUL detail: one 4.5 m detail tile repeated over
// the whole 780 m map IS the "same blotches everywhere" Joan reported. Here three detail layers
// at unrelated scales/rotations break the repetition, plus world-space macro noise, dirt patches
// (A) and rock on slopes. Specular is cut: the old 0.6 roughness sheen read as plasticine.
uniform sampler2D detail_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rock_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_scale : hint_range(0.0, 1.0) = 0.6;
uniform float macro_strength : hint_range(0.0, 1.0) = 0.10;

// ── ZONE TEXTURE SLOTS (plug-in point for the textures authored in Blender via the motor) ──────
// Per-zone PBR sets: grass (default ground), dry (straw prairie), wet (damp bank/oasis ground),
// mud (bare soil), gravel (rock/slope). Zone weights per fragment:
//   wet  = UV2.x (0..1, from _wetness_at),  dry = UV2.y (0..1, from _dryness_at),
//   mud  = 1 - COLOR.a (dirt patches),      gravel = slope mask (rock_m below).
// Set `use_zone_textures = true` and assign the *_alb / *_nor / *_rgh samplers on the terrain
// ShaderMaterial in floor1_prairie.gd::_generate_terrain_mesh (set_shader_parameter). Albedo is
// multiplied by the zone colour in COLOR.rgb only when `tint_zone_textures` is on.
uniform bool use_zone_textures = false;
uniform bool tint_zone_textures = false;
uniform float zone_tile_m = 4.0;
uniform sampler2D grass_alb : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D grass_rgh : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D dry_alb : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D dry_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D dry_rgh : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D wet_alb : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D wet_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D wet_rgh : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_alb : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D mud_rgh : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D gravel_alb : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D gravel_nor : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D gravel_rgh : hint_default_white, filter_linear_mipmap, repeat_enable;

varying vec3 wpos;
varying vec3 wnrm;

vec3 s2l(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, vec3(lessThan(c, vec3(0.04045))));
}
float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), u.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = wpos.xz;
	mat2 r1 = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	mat2 r2 = mat2(vec2(0.28, 0.96), vec2(-0.96, 0.28));
	vec3 d1 = texture(detail_tex, p * 0.22).rgb;
	vec3 d2 = texture(detail_tex, r1 * p * 0.071 + vec2(0.37, 0.11)).rgb;
	vec3 d3 = texture(detail_tex, r2 * p * 0.0197 + vec2(0.71, 0.53)).rgb;
	vec3 detail = pow(d1, vec3(0.55)) * pow(d2, vec3(0.35)) * pow(d3, vec3(0.25));

	vec3 base = s2l(COLOR.rgb);
	// World-space macro variation: broad warm/cool patches + light/dark mottling.
	float m1 = vn(p * 0.0113 + 17.0);
	float m2 = vn(p * 0.037 + 3.0);
	float m3 = vn(p * 0.31);
	float macro = (m1 - 0.5) * 0.9 + (m2 - 0.5) * 0.6;
	base *= 1.0 + macro * macro_strength;
	base *= 0.94 + 0.12 * m3;

	float dirt = 1.0 - COLOR.a;
	float dirt_m = smoothstep(0.30, 0.55, dirt + (vn(p * 0.8) - 0.5) * 0.4);
	vec3 dirt_c = texture(dirt_tex, p * 0.31).rgb;
	dirt_c = mix(dirt_c, texture(dirt_tex, r1 * p * 0.083).rgb, 0.5);
	dirt_c = mix(vec3(dot(dirt_c, vec3(0.333))), dirt_c, 0.5) * vec3(0.95, 0.9, 0.82);

	float slope = 1.0 - clamp(wnrm.y, 0.0, 1.0);
	float rock_m = smoothstep(0.17, 0.30, slope + (vn(p * 0.27) - 0.5) * 0.08);
	vec3 rock_c = texture(rock_tex, p * 0.21).rgb * vec3(0.95, 0.92, 0.88);

	vec3 alb = base * detail;
	alb = mix(alb, dirt_c * 0.6, dirt_m * 0.6);
	alb = mix(alb, rock_c * 0.6, rock_m);
	ALBEDO = alb;
	ROUGHNESS = mix(mix(0.96, 0.88, dirt_m), 0.82, rock_m);
	SPECULAR = 0.12;

	vec3 n1 = texture(detail_nrm, p * 0.22).xyz;
	vec3 n2 = texture(detail_nrm, r1 * p * 0.9).xyz;
	vec3 nn = normalize((n1 * 2.0 - 1.0) + (n2 * 2.0 - 1.0) * 0.6);
	vec3 nr = texture(rock_nrm, p * 0.21).xyz * 2.0 - 1.0;
	vec3 nfinal = normalize(mix(nn, normalize(nr), rock_m));
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), nfinal * 0.5 + 0.5, normal_scale);

	// Wet ground: darker and glossier next to water (the oasis look, now along every river).
	float wetz = clamp(UV2.x, 0.0, 1.0);
	ALBEDO *= mix(1.0, 0.8, wetz);
	ROUGHNESS = mix(ROUGHNESS, 0.62, wetz * 0.8);

	if (use_zone_textures) {
		vec2 zp = wpos.xz / zone_tile_m;
		float w_wet = clamp(UV2.x, 0.0, 1.0);
		float w_dry = clamp(UV2.y, 0.0, 1.0) * (1.0 - w_wet);
		float w_mud = dirt_m;
		float w_gr = rock_m;
		float w_grass = max(1.0 - w_wet - w_dry, 0.0);
		float tot = w_wet + w_dry + w_grass + 0.0001;
		vec3 za = (texture(wet_alb, zp).rgb * w_wet + texture(dry_alb, zp).rgb * w_dry + texture(grass_alb, zp).rgb * w_grass) / tot;
		vec3 zn = (texture(wet_nor, zp).rgb * w_wet + texture(dry_nor, zp).rgb * w_dry + texture(grass_nor, zp).rgb * w_grass) / tot;
		float zr = (texture(wet_rgh, zp).r * w_wet + texture(dry_rgh, zp).r * w_dry + texture(grass_rgh, zp).r * w_grass) / tot;
		za = mix(za, texture(mud_alb, zp).rgb, w_mud);
		zn = mix(zn, texture(mud_nor, zp).rgb, w_mud);
		zr = mix(zr, texture(mud_rgh, zp).r, w_mud);
		za = mix(za, texture(gravel_alb, zp).rgb, w_gr);
		zn = mix(zn, texture(gravel_nor, zp).rgb, w_gr);
		zr = mix(zr, texture(gravel_rgh, zp).r, w_gr);
		ALBEDO = tint_zone_textures ? za * s2l(COLOR.rgb) * 2.0 : za;
		ROUGHNESS = zr;
		NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), zn, normal_scale);
	}
}
