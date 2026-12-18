#ifndef ZS_STONE_TILE_INC
#define ZS_STONE_TILE_INC
// The ruins' cut stone: a tile of coursed ashlar sculpted and baked in
// Blender (art/blender/ruin_stone/ruin_stone_build.py), laid over the kit's
// blocks in the piece's own frame (its stone stands still) from three sides,
// each face taking the side it most faces. It gives the face its joints,
// worn arrises, chips and spalls (the normal), its crevices' shade (the
// ambient occlusion, which darkens the colour and so the shade fill that no
// SSAO reaches), each stone its own tone and the mortar darker.
//   ruin_stone_normal  RGB the normal: x along u, y along v (the image's up)
//   ruin_stone_mask    R occlusion (1 open), G height, B the stone's tone (0 mortar)
// RuinKit Build.materials sets the maps; `stone_tile` 0 is the old stone
// (--ruin-stone=old).
uniform sampler2D stone_tile_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_tile_mask : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float stone_tile = 0.0;
// The tile's side in metres (the bake's TILE).
uniform float stone_tile_size = 2.4;
uniform float stone_tile_bump = 1.0;
uniform float stone_tile_ao = 0.85;
uniform float stone_tile_tone = 0.41;
uniform float stone_tile_mortar = 0.45;
varying vec3 stone_tile_n;

// Double Flight's tapered split, on both its modelled wedges and the
// projected courses. Fade to the uncut face as the split goes subpixel.
float fracture_shade(vec2 uv, float grain, float patch_noise) {
	float depth = 1.0 - uv.y;
	float line = uv.x - 0.5 + (grain - 0.5) * 0.045 + (patch_noise - 0.5) * 0.22;
	float px = max(fwidth(line), 0.001);
	float width = 0.014 * (1.0 - smoothstep(0.38, 1.0, depth));
	float cut = 1.0 - smoothstep(width - px * 0.5, width + px * 0.5, abs(line));
	float lip = 1.0 - smoothstep(width, width + px, abs(line - width));
	// A short secondary fracture splits off the main cut.
	float branch = line + (depth - 0.34) * 0.48 + (grain - 0.5) * 0.03;
	float fork = smoothstep(0.31, 0.37, depth) * (1.0 - smoothstep(0.47, 0.77, depth));
	cut = max(cut, 0.71 * fork * (1.0 - smoothstep(0.001, 0.006 + px, abs(branch))));
	return 1.0 + (0.19 * lip - 0.84 * cut) * min(1.0, 2.0 * width / px);
}

// The other kits have atlas UVs or no UVs. Locate the four mortar beds
// of the fine tile in the same projection as the normal and height maps.
// Start a few fractures at a bed and let them die inside that course.
float course_fracture(vec3 p, vec3 ln, float grain, float patch_noise) {
	vec3 n = abs(normalize(ln));
	float u = n.x > n.z ? p.z / stone_tile_size : p.x / stone_tile_size + 0.53;
	float y = p.y / stone_tile_size;
	float h = fract(y) * 2.4;
	// COURSES in art/blender/ruin_stone/ruin_stone_build.py.
	vec2 bed = h < 1.16 ? (h < 0.62 ? vec2(0.0, 0.62) : vec2(0.62, 0.54))
		: (h < 1.82 ? vec2(1.16, 0.66) : vec2(1.82, 0.58));
	float row = floor(y) + bed.x;
	float x = 2.5 * u + row * 2.17;
	vec3 key = fract(vec3(floor(x), row, floor(x) + row) * vec3(0.1031, 0.11369, 0.13787));
	key += dot(key, key.yzx + 19.19);
	vec3 r = fract((key.xxy + key.yzz) * key.zyx);
	float v = (h - bed.x) / bed.y;
	if (r.z < 0.5) v = 1.0 - v;
	float across = fract(x) - (r.y - 0.5) * 0.42 + (v - 0.5) * (r.z - 0.5) * 0.83;
	float fault = fracture_shade(vec2(across, v), grain, patch_noise);
	return mix(1.0, fault, step(0.62, r.x) * (1.0 - smoothstep(0.45, 0.8, n.y)));
}

// The three sides' samples blended; `p` and `ln` the point and normal in the
// piece's frame. Returns the normal's offset (piece frame, along the face)
// and darkens/tones `base`.
vec3 stone_tile_apply(inout vec3 base, vec3 p, vec3 ln) {
	vec3 an = normalize(ln);
	vec3 w = pow(abs(an), vec3(6.0));
	w /= (w.x + w.y + w.z);
	float k = 1.0 / stone_tile_size;
	// Each side: u along T, v (the image's up) along B; sampled at
	// (p.T, -p.B) so that the image's up runs along +B.
	const vec3 TX = vec3(0.0, 0.0, 1.0); const vec3 BX = vec3(0.0, 1.0, 0.0);
	const vec3 TY = vec3(1.0, 0.0, 0.0); const vec3 BY = vec3(0.0, 0.0, 1.0);
	const vec3 TZ = vec3(1.0, 0.0, 0.0); const vec3 BZ = vec3(0.0, 1.0, 0.0);
	vec2 ux = vec2(dot(p, TX), -dot(p, BX)) * k;
	vec2 uy = vec2(dot(p, TY), -dot(p, BY)) * k + vec2(0.37, 0.61);
	vec2 uz = vec2(dot(p, TZ), -dot(p, BZ)) * k + vec2(0.53, 0.0);
	vec3 off = vec3(0.0);
	vec3 m = vec3(0.0);
	if (w.x > 0.01) {
		vec2 t = texture(stone_tile_normal, ux).xy * 2.0 - 1.0;
		off += (t.x * TX + t.y * BX) * w.x;
		m += texture(stone_tile_mask, ux).rgb * w.x;
	}
	if (w.y > 0.01) {
		vec2 t = texture(stone_tile_normal, uy).xy * 2.0 - 1.0;
		off += (t.x * TY + t.y * BY) * w.y;
		m += texture(stone_tile_mask, uy).rgb * w.y;
	}
	if (w.z > 0.01) {
		vec2 t = texture(stone_tile_normal, uz).xy * 2.0 - 1.0;
		off += (t.x * TZ + t.y * BZ) * w.z;
		m += texture(stone_tile_mask, uz).rgb * w.z;
	}
	m /= max(1e-4, (w.x > 0.01 ? w.x : 0.0) + (w.y > 0.01 ? w.y : 0.0) + (w.z > 0.01 ? w.z : 0.0));
	float mortar = 1.0 - smoothstep(0.03, 0.12, m.b);
	base *= mix(1.0, m.r, stone_tile_ao * stone_tile);
	// Each stone its own tone (its bake 0.2..1, about 0.6 on the mean), the
	// mortar between them darker.
	float own = 1.0 + (m.b - 0.6) * stone_tile_tone * 2.0;
	base *= mix(1.0, mix(own, 1.0 - stone_tile_mortar, mortar), stone_tile);
	// The height bake separates pale chipped edges from the cooler bed.
	float exposed = smoothstep(0.18, 0.76, m.g);
	base *= mix(vec3(1.0), mix(vec3(0.84, 0.86, 0.88), vec3(1.15, 1.02, 0.86), exposed), stone_tile);
	return off * stone_tile_bump * stone_tile;
}
#endif
