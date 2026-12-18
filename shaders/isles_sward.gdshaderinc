// Wind-combed fans, baked by tools/bake_isles_sward.py. Each mip averages
// towards neutral grey. Reuse the ground's gradients at grazing angles.
global uniform bool zs_painted_turf;
uniform bool isles_sward = false;
uniform sampler2D isles_strokes : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool isles_breeze_on = false;
uniform vec2 isles_mini_fade = vec2(0.0);
uniform sampler3D isles_breeze : filter_linear, repeat_enable;

// The Fold's western bluff faces south and east. Lay strokes around the
// corner so they keep their width as the plane flies along the channel.
void isles_bluff(vec3 p, vec3 n, float fp, float over, float reach, float weight,
		inout vec3 colour, inout vec3 detail, inout vec3 bounce) {
	vec2 q = vec2(p.x - 0.82 * p.z, over);
	float fold = er_tnoise(p / vec3(70.0, 105.0, 70.0)) - 0.5;
	q += vec2(over * 0.16 + 21.0 * fold, q.x * 0.22 + 14.0 * fold);
	// Let the fine broken edges resolve after the broad cuts. Filter only
	// the pigment at distance, keeping the outline and the gate sharp.
	float close = 1.0 - smoothstep(65.0, 395.0, reach);
	float lod = log2(max(fp, 0.001) * float(textureSize(isles_cliffs, 0).x) / 485.0);
	vec3 block = textureLod(isles_cliffs, q / vec2(485.0, 442.0), lod + 1.1 * (1.0 - close)).rgb;
	vec3 chip = textureLod(isles_cliffs, vec2(-q.x, q.y) / 142.0, lod + 2.4).rgb;
	vec3 dab = block - 0.5 + (chip - 0.5) * (0.13 + 0.42 * close);
	vec3 plane = normalize(vec3(n.x, 0.10, n.z) + vec3(dab.r, dab.g, -dab.r) * 0.52);
	float light = smoothstep(-0.22, 0.72, dot(plane, zs_sun_direction) + 0.46 * fold);
	float high = smoothstep(30.0, 210.0, over + 46.0 * dab.b + 85.0 * fold);
	vec3 slate = mix(vec3(0.055, 0.076, 0.142), vec3(0.22, 0.164, 0.17), light);
	slate = mix(slate, vec3(0.38, 0.266, 0.157), high * light * smoothstep(-0.1, 0.28, dab.g));
	slate = mix(slate, vec3(0.058, 0.09, 0.132), (1.0 - high) * 0.48);
	slate *= 1.0 + 0.90 * dab.b;
	colour = mix(colour, slate, weight * (0.98 - 0.20 * close));
	detail = normalize(mix(detail, plane, weight * (0.95 - 0.24 * close)));
	vec3 sky = zs_hemi_sky * zs_hemi_energy / PI;
	bounce = mix(bounce, sky * slate * vec3(0.68, 0.97, 1.26), weight * 0.86);
}

// Sweep the tapered meadow strokes along the contours of the ridge.
// Keep the more angular marks for the exposed rock below it.
void isles_headland(vec3 p, vec3 n, vec3 sun, float fp, float height, float drift,
		float rock, float far_paint, float weight, float fold, inout vec3 colour, inout vec3 detail) {
	vec2 q = vec2(p.x + 0.37 * p.z, height - 0.32 * p.z + 0.09 * p.x + 7.0 * drift);
	float footprint = max(fp, 0.001);
	float rock_lod = log2(footprint * float(textureSize(isles_cliffs, 0).x) / 218.0);
	vec4 down = textureLod(isles_cliffs, q / 218.0, rock_lod + 1.25 * weight);
	vec2 sweep = vec2(q.x, height - 0.18 * p.z + 9.0 * drift);
	float brush_lod = log2(footprint * float(textureSize(isles_strokes, 0).x) / 245.0);
	float broad = textureLod(isles_strokes, sweep / vec2(1020.0, 282.0), brush_lod + 0.15).r - 0.5;
	float ends = textureLod(isles_strokes, vec2(-sweep.x, sweep.y) / vec2(550.0, 168.0), brush_lod + 0.75).r - 0.5;
	float shoulder = smoothstep(0.31, 0.64, n.y + drift * 0.30 + (down.g - 0.5) * 0.31 + broad * 0.22);
	// Resolve the broad strokes into individual shelves as the joints appear.
	shoulder = mix(1.0 - rock, shoulder, 0.25 * far_paint);
	float facet = mix(down.b - 0.5, broad * 0.76 + ends * 0.39, shoulder);
	// Break the light into broad pools with a narrow, ragged sunlit edge.
	// A single stroke can cross the boundary between the two colours.
	float bank = zs_tnoise((p.xz + vec2(height * 0.70, -height)) / vec2(132.0, 74.0)) - 0.5;
	float exposure = dot(n, sun);
	// Catch the sun on the Fold's low grassy promontories below the tall fins.
	float high = smoothstep(16.0, 94.0, height + 36.0 * drift + 25.0 * fold * shoulder);
	float sunlit = 0.49 * high + 0.45 * exposure + 0.50 * bank + 0.20 * drift;
	float stroke = sunlit + 0.40 * facet;
	float light = smoothstep(0.38, 0.58, stroke);
	float gold = smoothstep(0.66, 0.84, stroke);
	float edge = smoothstep(0.12, 0.30, ends + 0.56 * broad) * smoothstep(0.37, 0.64, sunlit);

	vec3 turf = mix(vec3(0.016, 0.075, 0.072), vec3(0.073, 0.217, 0.065), light);
	turf = mix(turf, vec3(0.338, 0.405, 0.085), gold);
	turf += vec3(0.24, 0.155, 0.053) * edge;
	vec3 slate = mix(vec3(0.035, 0.048, 0.118), vec3(0.152, 0.116, 0.146), light);
	// Warm stone peeking through cooler sea-facing folds.
	float ledge = smoothstep(0.54, 0.75, down.g + 0.24 * exposure) * high;
	slate = mix(slate, vec3(0.295, 0.193, 0.138), ledge * 0.72);
	vec3 wash = mix(slate, turf, shoulder);
	// Let a little blue-green sea light climb into the shaded hollows.
	float bounce = 1.0 - smoothstep(8.0, 53.0, height + 33.0 * drift - 28.0 * broad);
	wash += vec3(0.015, 0.067, 0.055) * bounce * (1.0 - light);
	wash *= 1.0 + 0.86 * facet;
	colour = mix(colour, wash, 0.96 * weight);
	// Group the western ridge's thin horizontal ledges into broad upright faces.
	vec3 painted_normal = n;
	painted_normal.y *= 1.0 - fold * (1.0 - shoulder) * 0.74;
	detail = normalize(mix(detail, painted_normal, 0.87 * weight * far_paint));
}

float isles_grain(vec2 p, vec2 dx, vec2 dy, mat2 frame, float size) {
	return textureGrad(isles_strokes, frame * p / size, frame * dx / size, frame * dy / size).r - 0.502;
}

vec3 isles_grass(vec3 g, vec2 p, vec2 dx, vec2 dy, float dist, float gust, float wide, float mid, float breeze) {
	// Fixed roots. The changing lean only catches more light on the tips.
	// Bend the grain around the existing patches to break up repeated fans.
	vec2 q = p + vec2(wide * 8.0 + mid * 2.0, mid * 3.0 - wide * 5.0);
	if (zs_painted_turf) {
		// Load a broad stroke with the colour of the patch. Keep scattered
		// bright ends in the gusts. Both scales stay planted in world space.
		mat2 rake = mat2(vec2(0.41, 0.0), vec2(0.0, 1.0)) * zs_lawn_turn(-0.46);
		float body = isles_grain(q, dx, dy, rake, 210.0);
		float tips = isles_grain(q, dx, dy, rake, 61.0);
		float light = smoothstep(0.04, 0.31, tips + 0.46 * body + 0.12 * gust);
		float wash = smoothstep(-0.14, 0.16, body + 0.18 * mid);
		vec3 colour = mix(vec3(0.75, 0.86, 0.91), vec3(1.12, 1.03, 0.62), wash);
		colour += vec3(0.37, 0.25, 0.09) * light;
		if (isles_breeze_on && breeze > 0.0) {
			// The 32 frames from bake_isles_breeze.py are the depth slices.
			// Interpolate through them on the plants' clock. Keep XY fixed.
			vec3 uvw = vec3(zs_lawn_turn(-0.46) * q / 256.0, zs_gust_distance / 32.0);
			float stroke = textureLod(isles_breeze, uvw, 0.0).r - 0.502;
			// Keep the hollows green. Catch a little extra sun on the
			// existing pale tips where a gust passes through.
			colour += breeze * (stroke * vec3(1.48, 0.97, 0.26)
					+ max(stroke, 0.0) * light * vec3(0.91, 0.84, 0.57));
		}
		return g * colour;
	}
	float blade = isles_grain(q, dx, dy, zs_lawn_turn(2.68), 46.0);
	float clump = isles_grain(q, dx, dy, zs_lawn_turn(3.03), 142.0);
	float sweep = isles_grain(q, dx, dy, zs_lawn_turn(2.52), 341.0);
	float grain = mix(blade, clump, smoothstep(45.0, 195.0, dist));
	grain = mix(grain, sweep, smoothstep(155.0, 530.0, dist));
	// Once sweep becomes the main grain, ease out its extra accent.
	// Keep the wind cue visible across the valley.
	float far_field = smoothstep(220.0, 720.0, dist);
	float value = grain * (1.37 - 0.23 * far_field + 0.30 * gust)
			+ 0.27 * (1.0 - far_field) * sweep;
	return g * max(vec3(0.24), vec3(0.82, 0.91, 0.69) + value * vec3(1.16, 0.88, 0.48));
}
