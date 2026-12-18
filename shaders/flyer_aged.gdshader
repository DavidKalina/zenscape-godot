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
#include "res://shaders/folk_surface.gdshaderinc"
