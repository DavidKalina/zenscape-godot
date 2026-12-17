// Extra daylight for the open-air kit and bridges. The upper hemisphere
// follows the sky. Downturned faces see the surface below in the day's
// light. Keep some fill on sunward faces too, where a beam may cast shade.
global uniform float zs_structure_bounce;
global uniform float zs_daylight;
#include "res://shaders/water_bounce.gdshaderinc"

vec3 zs_structure_light(vec3 n, float sunward, vec3 below) {
	float sky = 0.62 + 0.38 * n.y;
	float ground = 0.46 * (1.0 - n.y);
	float day = smoothstep(0.0, 0.5, zs_daylight);
	float gain = zs_structure_bounce * day * (1.0 - 0.72 * sunward) * zs_hemi_energy / PI;
	return gain * (zs_hemi_sky * sky + below * zs_cloud_sun * ground);
}
