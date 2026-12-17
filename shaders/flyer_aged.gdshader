shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
#define ZS_FOLK_VERTEX_COLOR
#define ZS_SHELTER_BOUNCE
#define ZS_NIGHT_STONE
#define ZS_STONE_WEATHER
#define ZS_STONE_TILE
#define ZS_AGED_STONE
#define ZS_FRACTURE_UV
uniform float shelter_fill = 4.5;
uniform vec3 shelter_tint : source_color = vec3(1.0, 0.82, 0.6);
// Fracture coordinates are set only on selected blocks in flyer_fine.py.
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

#include "res://shaders/folk_surface.gdshaderinc"
