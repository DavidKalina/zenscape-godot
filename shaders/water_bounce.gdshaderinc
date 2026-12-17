// Reflected daylight on rock, timber and masonry above the sea. The same
// depth texture that colours the sea gives us the seabed in world metres.
global uniform float zs_water_bounce;
global uniform sampler2D zs_bounce_seabed : filter_linear, repeat_disable;
global uniform vec4 zs_bounce_rect; // corner XZ, side (zero while unavailable), sea level
#ifndef ZS_REFERENCE_GLOBALS
global uniform float zs_flow_time;
#endif
#include "res://shaders/cloud_volume_shadow.gdshaderinc"

// Where the wave fronts meet, sunlight gathers in broken, moving arcs.
// Project in world space to keep them continuous across the rock joints.
float zs_wave_focus(vec2 xz, float height, float t) {
	vec2 q = xz + height * zs_key_direction.xz * 0.65;
	vec3 phase = vec3(dot(q, vec2(0.94, 0.21)), dot(q, vec2(-0.38, 1.16)), dot(q, vec2(-0.71, -0.64)));
	phase += vec3(1.42, -1.64, 1.11) * height + vec3(-0.68, 0.46, 0.32) * t;
	vec3 swell = sin(phase + 0.93 * sin(phase.zxy * 0.71));
	vec3 chop = sin(phase.zxy * 1.56 + swell.yzx * 1.47 + t * 0.32);
	float fold = dot(swell, vec3(0.46, 0.39, 0.31)) + dot(chop, vec3(0.22, 0.27, 0.14));
	return (1.0 - smoothstep(0.015, 0.29, abs(fold))) * (0.57 + 0.43 * swell.z);
}

vec3 zs_water_light(vec3 p, vec3 n, vec3 paint, float range_m, float shade) {
	float h = p.y - zs_bounce_rect.w;
	float down = max(-n.y, 0.0);
	float reach = 44.0 + 90.0 * down;
	if (zs_water_bounce <= 0.0 || zs_bounce_rect.z <= 0.0 || zs_daylight <= 0.0 ||
			h < -1.5 || h >= reach || n.y >= 0.6 || range_m >= 640.0) return vec3(0.0);

	// On a wall, look a little way out across the water. Beneath an arch
	// look straight down. Two distances soften the map's 8 m shoreline.
	vec2 uv = (p.xz - zs_bounce_rect.xy) / zs_bounce_rect.z;
	vec2 edge = min(uv, 1.0 - uv);
	float coverage = smoothstep(0.008, 0.05, min(edge.x, edge.y));
	if (coverage <= 0.0) return vec3(0.0);
	vec2 offset = n.xz / zs_bounce_rect.z;
	float near_depth = zs_bounce_rect.w - textureLod(zs_bounce_seabed, uv + offset * 6.0, 0.0).r;
	float far_depth = zs_bounce_rect.w - textureLod(zs_bounce_seabed, uv + offset * 18.0, 0.0).r;
	float water = mix(smoothstep(0.0, 1.2, near_depth), smoothstep(0.0, 2.4, far_depth), 0.42);
	if (water <= 0.0) return vec3(0.0);

	// Steep faces see a strip of water. Downturned faces see much more of
	// it. Keep the broad colour in shade as the sharp reflections recede.
	if (shade < 0.0) shade = zs_cloud_volume_shade(vec3(p.x, zs_bounce_rect.w, p.z));
	float exposure = (1.0 - smoothstep(0.05, 0.6, n.y)) * smoothstep(-1.5, 0.35, h);
	exposure *= exp2(-h / (12.0 + 26.0 * down)) * (1.0 - smoothstep(0.57 * reach, reach, h));
	exposure *= coverage * water * (1.0 - smoothstep(320.0, 640.0, range_m));
	float deep = smoothstep(2.0, 21.0, 0.5 * (max(near_depth, 0.0) + max(far_depth, 0.0)));
	vec3 tint = mix(vec3(0.085, 0.81, 0.89), vec3(0.065, 0.58, 0.88), deep);
	vec3 light = tint * (1.0 - 0.68 * shade);
	if (range_m < 135.0 && h < 23.0) {
		float focus = zs_wave_focus(p.xz, h, zs_flow_time);
		focus *= (1.0 - smoothstep(48.0, 135.0, range_m)) * (1.0 - smoothstep(3.0, 23.0, h));
		float sun = smoothstep(0.03, 0.43, zs_key_direction.y) * (1.0 - shade);
		light += mix(tint, vec3(1.0), 0.38) * zs_cloud_sun * focus * sun * 1.36;
	}
	float value = dot(paint, vec3(0.2126, 0.7152, 0.0722));
	return mix(paint, vec3(value), 0.68) * light * exposure * zs_water_bounce * zs_daylight * zs_hemi_energy * 1.65;
}
