shader_type spatial;
// Painted boards, posts and fittings along the coast.
global uniform float zs_hemi_energy;
global uniform float zs_daylight;
global uniform vec3 zs_cloud_sun;
global uniform vec3 zs_key_direction;
#include "res://shaders/water_bounce.gdshaderinc"

void fragment() {
	vec3 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.9;
	EMISSION = COLOR.rgb * 0.28 + zs_water_light(p, n, COLOR.rgb, length(VERTEX), -1.0) * 0.64;
}
