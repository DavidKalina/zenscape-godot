shader_type canvas_item;
render_mode unshaded, blend_disabled;

#define ZS_WIND_NEAR_ONLY
#include "res://shaders/reference_wind.gdshaderinc"
#include "res://shaders/grass_silver.gdshaderinc"
#include "res://shaders/grass_sheen.gdshaderinc"

// Ground coordinates of the first corner and span in metres. The eye's
// height above local ground approximates the footprint for wave filtering.
uniform vec3 wind_rect;
uniform vec3 wind_eye;

void fragment() {
	vec2 p = wind_rect.xy + UV * wind_rect.z;
	vec3 to_eye = wind_eye - vec3(p.x, 0.0, p.y);
	COLOR = vec4(zs_tuft_wind(p, to_eye, grass_swell.x), 1.0);
}
