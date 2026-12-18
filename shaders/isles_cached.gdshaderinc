// Western Isles dry streamed tiles. The texture holds unlit pigment.
// Keep the brushwork that depends on view, wind and sun here in flight.
uniform sampler2DArray land_pages : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec4 paint_page; // XZ origin, reciprocal extent, layer

void fragment() {
	vec3 p = world_position;
	vec3 n = normalize(world_normal);
	if (!FRONT_FACING) n = -n;
	vec2 dx = dFdx(p.xz);
	vec2 dy = dFdy(p.xz);
	float fp = er_footprint(p);
	float reach = length(VERTEX);
	float over = p.y - sea_y;
	vec2 uv = (p.xz - paint_page.xy) * paint_page.z;
	// Match the inset of the mesh in the painter. Each edge samples
	// just inside its own tile, even at the corners of a coarser mip.
	float inset = 0.49 / float(textureSize(land_pages, 0).x);
	uv = uv * (1.0 - 2.0 * inset) + inset;
	vec3 albedo = texture(land_pages, vec3(uv, paint_page.w)).rgb;
	vec3 lit_n = n;
	vec3 glow = vec3(0.0);
	float wide = ep_fade(p.xz + vec2(5.0, 211.0), 70.0, fp);
	float mid = ep_fade(p.xz + vec2(133.0, 41.0), 19.0, fp);
	vec3 headlands = isles_headlands(p.xz);
	float area = isles_coverage(headlands) * smoothstep(0.5, 6.0, over);
	vec3 plane = cross(dFdx(p), dFdy(p));
	plane *= inversesqrt(max(dot(plane, plane), 1e-14));
	if (dot(plane, n) < 0.0) plane = -plane;
	float bank = area * smoothstep(0.28, 0.56, plane.y);
	float slope = mix(min(n.y, plane.y), n.y, bank);
	float rocky = 0.0;
	if (slope < 0.9) {
		float bed = dot(p, vec3(0.19, 1.0, -0.09)) + 3.5 * er_tnoise(p / 26.0);
		float ledge = zs_tnoise(vec2(p.x + 0.42 * p.z, bed) / vec2(26.0, 4.6)) - 0.5;
		float fine = zs_fade(p.xz + vec2(17.0, 3.0), 5.5, fp);
		rocky = 1.0 - smoothstep(0.44, 0.70, slope + 0.20 * ledge + 0.06 * mid + 0.10 * fine);
	}
	float turf = (1.0 - rocky) * smoothstep(beach - 0.5, beach + 0.8, over);
	// Follow the higher dune edge in the baked colour. Wind sheen on
	// the bare landing strip looks like a second water surface.
	float dune_bay = strand_weight(p.xz);
	turf *= mix(1.0, smoothstep(3.15, 4.55, over), dune_bay);
	// The colour page resolves the big sweeps of sand. Bring back a
	// little wind-combed grain for the last few metres of a low pass.
	if (dune_bay > 0.0 && over < 4.55 && over > -0.6 && fp < 1.8) {
		float dry = smoothstep(-0.6, 0.6, over) * (1.0 - smoothstep(3.15, 4.55, over));
		vec2 drift = vec2(p.x + 0.32 * p.z + mid * 3.0, p.z);
		float shell = zs_fade(drift * vec2(2.1, 0.58), 3.0, fp * 2.1);
		float grit = zs_fade(p.xz, 0.36, fp);
		albedo *= 1.0 + dry * dune_bay * (0.19 * shell + 0.23 * grit);
	}
	if (turf > 0.0) {
		// Tiles built on either side of a change in hour must agree.
		vec2 to_sun = zs_sun_direction.xz / max(length(zs_sun_direction.xz), 0.001);
		float facing = clamp(dot(n.xz, to_sun) * 2.5, -1.0, 1.0) * smoothstep(-0.05, 0.2, zs_sun_direction.y);
		albedo *= mix(vec3(1.0), facing > 0.0 ? zs_warm(vec3(1.10, 1.05, 0.86), paint_follow) : zs_cool(vec3(0.90, 0.95, 1.02), paint_follow), abs(facing) * 0.5);
		float breeze = smoothstep(isles_mini_fade.x, max(isles_mini_fade.y, isles_mini_fade.x + 1.0), reach)
			* (1.0 - smoothstep(1050.0, 1650.0, reach)) * (1.0 - smoothstep(3.0, 9.0, fp));
		float gust = 0.0;
		if (breeze > 0.0) {
			vec2 wind = zs_wind_here(p.xz);
			breeze *= smoothstep(0.0, 0.7, zs_wind_plant_local_here(wind));
			gust = zs_sheen_field_here(p.xz, fp, grass_swell.x, wind);
			// Reuse the same gust for the silvery undersides and the
			// travelling light band, so these keep moving across the map.
			albedo = zs_silver_paint(albedo, zs_swell_silver(gust), turf * breeze, 0.8);
			albedo *= mix(vec3(1.0), zs_sheen_tone(gust * grass_swell.z, p.xz, CAMERA_POSITION_WORLD, reach, zs_key_irradiance), turf * breeze);
		}
		albedo = mix(albedo, isles_grass(albedo, p.xz, dx, dy, reach, gust, wide, mid, breeze), turf);
		albedo = zs_react_paint(albedo, p.xz, CAMERA_POSITION_WORLD.xz - p.xz, turf * ZS_SILVER_REACT_PALE);
	}
	// Keep the cliff relief in 3D. On the steepest faces a single map
	// texel spans many vertical metres, sometimes the whole rock wall.
	if (rocky > 0.002) {
		vec3 face;
		vec3 stone = split_cliff(p, n, fp, zs_sun_direction, face);
		crag_weather(p, n, fp, land_shape, over, 1.0, stone, face);
		float lee = 1.0 - smoothstep(-0.25, 0.48, dot(face, zs_sun_direction));
		glow = stone * zs_hemi_sky * zs_hemi_energy / PI * vec3(0.56, 0.80, 1.06) * lee;
		lit_n = normalize(mix(n, face, rocky));
		stone = crag_basalt_color(hued(stone, rock_hue) * rock_tint, n, lit_n, zs_sun_direction, over, mid);
		float wet = 1.0 - smoothstep(0.7, 4.5, over + mid * 2.4);
		albedo = mix(albedo, stone * (1.0 - 0.31 * wet), rocky * smoothstep(-2.0, 1.0, over));
	}
	float headland = max(headlands.x * smoothstep(0.5, 6.0, over),
		max(0.40 * headlands.y, headlands.z) * smoothstep(-3.0, 0.0, over));
	headland *= smoothstep(105.0, 425.0, reach) * mix(1.0, 0.36 + 0.82 * smoothstep(315.0, 1360.0, reach), headlands.z);
	float far_paint = smoothstep(155.0, 880.0, reach);
	if (area * far_paint > 0.0) {
		float bluff = (1.0 - smoothstep(190.0, 260.0, distance(p.xz, vec2(1830.0, 2350.0)))) * rocky * headlands.z;
		if (bluff > 0.0) isles_bluff(p, n, fp, over, reach, bluff * area * far_paint * 0.16, albedo, lit_n, glow);
		isles_headland(p, n, zs_sun_direction, fp, over, wide, rocky, far_paint,
			area * far_paint * (1.0 - bluff) * mix(0.38, 0.12, rocky), headlands.z, albedo, lit_n);
	}
	albedo = zs_flight_tint(albedo);
	float soak = zs_weather.w * smoothstep(-0.5, 0.1, over);
	if (soak > 0.0) albedo = mix(albedo, mix(vec3(luma(albedo)), albedo, ZS_SOAK_RICH) * mix(ZS_SOAK_DARK.x, ZS_SOAK_DARK.y, rocky), soak);
	float shade = zs_cloud_volume_shade(p);
	vec2 horizon = zs_horizon_light(p, reach);
	float sun = (1.0 - shade * cloud_shade) * horizon.x;
	ALBEDO = albedo * sun;
	NORMAL = normalize((VIEW_MATRIX * vec4(lit_n, 0.0)).xyz);
	float damp = max(soak, smoothstep(-0.5, 0.0, over) * (1.0 - smoothstep(0.0, 0.7, over)) * (1.0 - 0.52 * dune_bay));
	ROUGHNESS = mix(mix(0.92, 0.82, rocky), 0.42, damp);
	SPECULAR = mix(mix(0.25, 0.35, rocky), 0.45, damp) * sun;
	land_specular_share = 1.0;
	vec3 hemi = mix(zs_hemi_ground, zs_hemi_sky, n.y * 0.5 + 0.5) * zs_hemi_energy / PI;
	EMISSION = albedo * hemi * (0.85 + 0.15 * n.y) * horizon.y * (1.0 - 0.2 * shade) + glow * rocky;
	if (rocky > 0.0) EMISSION += zs_water_light(p, n, albedo, reach, shade) * rocky;
	vec4 haze = zs_land_haze(VERTEX, p.y, INV_VIEW_MATRIX);
	if (headland > 0.0) {
		float broad = ep_fade(p.xz + vec2(71.0, 13.0), 260.0, fp);
		float mist = 1.0 - smoothstep(4.0, 93.0 + 115.0 * headlands.z, over + 36.0 * broad + 12.0 * wide);
		float air = headland * smoothstep(-0.08, 0.16, zs_sun_direction.y) * (0.14 + 0.36 * mist) * (1.0 - haze.a);
		vec3 wash = mix(haze.rgb, scene_linear_for_display(vec3(0.42, 0.54, 0.70)), 0.68);
		haze.a += air;
		haze.rgb = mix(haze.rgb, wash, air / max(haze.a, 0.001));
	}
	FOG = haze;
}
