shader_type spatial;
render_mode specular_disabled;
global uniform vec3 zs_hemi_sky;
global uniform float zs_hemi_energy;
uniform sampler2D baked_colour : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D baked_normal : filter_linear_mipmap_anisotropic, repeat_disable;
#include "res://shaders/stone_tile.gdshaderinc"
varying vec3 local;

void vertex() {
	local = VERTEX;
	stone_tile_n = NORMAL;
}

void fragment() {
	vec3 stone = texture(baked_colour, UV).rgb;
	vec3 facet = texture(baked_normal, UV).xyz * 2.0 - 1.0;
	vec3 face = normalize(MODEL_NORMAL_MATRIX * facet);
	NORMAL = normalize((VIEW_MATRIX * vec4(face, 0.0)).xyz);
	// Let the painted light group the baked blocks into planes.
	float value = dot(stone, vec3(0.36, 0.52, 0.12));
	float tone = smoothstep(0.005, 0.16, value);
	tone += 0.10 * face.y;
	vec3 pigment = mix(vec3(0.082,0.062,0.061), vec3(0.53,0.42,0.33), tone);
	vec3 blocks = vec3(1.0);
	vec3 bevel = stone_tile_apply(blocks,local,stone_tile_n);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * bevel,0.0)).xyz);
	ALBEDO = pigment * blocks;
	ROUGHNESS = 1.0;
	EMISSION = vec3(0.48,0.37,0.61) * (0.74 + tone) * blocks * zs_hemi_sky * zs_hemi_energy;
}

void light() {
	float cosine = dot(NORMAL, LIGHT);
	float wash = 0.34 * smoothstep(-0.04,0.08,cosine)
			+ 0.31 * smoothstep(0.24,0.34,cosine)
			+ 0.35 * smoothstep(0.69,0.8,cosine);
	DIFFUSE_LIGHT += ATTENUATION * LIGHT_COLOR * wash / PI;
}
