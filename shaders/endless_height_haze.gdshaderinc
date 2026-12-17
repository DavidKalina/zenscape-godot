// The land's haze with a height term (scripts/endless/endless_look.gd, docs/
// design/endless-flight/spec-peak.md): the engine's depth fog, laid by the
// material instead (writing FOG replaces it), so ground standing high keeps
// its form from far off. The same distance curve and the same colour as the
// engine's (the horizon colour toward the eye's facing, a share of the sky
// behind each pixel, the sun's scatter), its amount scaled down by
// `haze_height.z` where the ground stands over `haze_height.x` m above the sea,
// reaching the full cut `haze_height.y` m higher. Strength 0 is the engine's
// own look again, only drawn here.
// Needs reference_sky_common and reference_display included, and `sea_y`.
#include "res://shaders/weather_bow.gdshaderinc"
global uniform vec4 zs_land_haze_depth;
uniform vec4 haze_height = vec4(350.0, 300.0, 0.6, 0.0);
global uniform vec3 zs_land_haze_light;
global uniform vec3 zs_land_haze_sun;
global uniform vec2 zs_land_haze_mix;
// How far the sky's share goes toward the air's pale blue-grey (scripts/
// endless/distance_read.gd `air`, AIR_HUE): the same pull as `haze_light` had.
global uniform float zs_land_haze_air;

vec4 zs_land_haze(vec3 view_pos, float ground_y, mat4 inv_view) {
	float t = smoothstep(zs_land_haze_depth.x, zs_land_haze_depth.y, length(view_pos));
	float amount = pow(t, zs_land_haze_depth.z) * zs_land_haze_depth.w;
	float up = smoothstep(haze_height.x, haze_height.x + haze_height.y, ground_y - sea_y + haze_height.w);
	amount *= 1.0 - up * haze_height.z;
	vec3 rd = normalize((inv_view * vec4(view_pos, 0.0)).xyz);
	vec3 dome = zsSkyBase(rd);
	dome *= 0.98 / max(max(max(dome.r, dome.g), dome.b), 0.98);
	vec3 behind = scene_linear_for_display(dome);
	behind = mix(behind, vec3(0.886, 1.013, 1.203) * dot(behind, vec3(0.2126, 0.7152, 0.0722)), zs_land_haze_air);
	vec3 col = mix(zs_land_haze_light, behind, zs_land_haze_mix.x);
	col += zs_land_haze_sun * pow(max(dot(rd, zs_sun_direction), 0.0), 8.0) * zs_land_haze_mix.y;
	// The rainbow in the air before far land (shaders/weather_bow.gdshaderinc):
	// laid in the haze's colour so the fog's blend leaves it whole on top.
	col += zs_bow_far(rd, length(view_pos), dome) / max(amount, 0.1);
	return vec4(col, amount);
}
