// Wind-combed fans, baked by tools/bake_isles_sward.py. Each mip averages
// towards neutral grey. Reuse the ground's gradients at grazing angles.
global uniform bool zs_painted_turf;
uniform bool isles_sward = false;
uniform sampler2D isles_strokes : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool isles_breeze_on = false;
uniform vec2 isles_mini_fade = vec2(0.0);
uniform sampler3D isles_breeze : filter_linear, repeat_enable;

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
