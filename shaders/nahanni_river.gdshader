shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/reference_sky_common.gdshaderinc"
#include "res://shaders/reference_display.gdshaderinc"

// Metres across and along the current. UV2 carries the distance from
// the bank and the heading of the local channel.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D scene_map : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
varying vec3 river_pos;
varying float run;

void vertex() {
	float t = zs_flow_time;
	// Standing riffles on the descending reach and wind ripples below it.
	run = COLOR.r;
	float wave = sin(UV.y * 1.02 - t * 2.6 + sin(UV.x * 1.25)) * 0.035;
	wave += 0.025 * sin(UV.x * 1.2 + UV.y * 0.61 - t * 1.5);
	// Clear the coarse terrain triangles that span a bend. Taper the
	// lift at the banks so the current stays inside the gravel bars.
	float lift = 0.34 + 0.26 * smoothstep(45.0,250.0,distance(VERTEX,CAMERA_POSITION_WORLD));
	VERTEX.y += lift * smoothstep(0.0,3.0,UV2.x) + wave * run;
	river_pos = VERTEX;
}

// Trace upstream scenery in the opaque colour buffer. Ignore the water
// bed and let the sky take over where the reflected ray leaves the frame.
vec4 reflection(vec3 ray, mat4 clip_from_world, float distance_m) {
	float travel = 0.0;
	float stride = 0.68 + 0.012 * distance_m;
	for (int i = 0; i < 15; i++) {
		travel += stride;
		vec4 clip = clip_from_world * vec4(river_pos + ray * travel, 1.0);
		if (clip.w <= 0.0) break;
		vec3 ndc = clip.xyz / clip.w;
		vec2 at = ndc.xy * 0.5 + 0.5;
		vec2 edge = min(at, 1.0 - at);
		if (min(edge.x,edge.y) <= 0.0) break;
		if (textureLod(depth_map,at,0.0).r > ndc.z) {
			float lo = travel - stride;
			float hi = travel;
			for (int j = 0; j < 4; j++) {
				float mid = (lo + hi) * 0.5;
				vec4 h = clip_from_world * vec4(river_pos + ray * mid,1.0);
				vec3 q = h.xyz / h.w;
				if (textureLod(depth_map,q.xy*0.5+0.5,0.0).r > q.z) hi = mid;
				else lo = mid;
			}
			vec4 h = clip_from_world * vec4(river_pos + ray * hi,1.0);
			float keep = smoothstep(0.0,0.06,min(edge.x,edge.y)) * smoothstep(0.4,1.8,hi);
			return vec4(textureLod(scene_map,h.xy/h.w*0.5+0.5,0.0).rgb,keep);
		}
		stride *= 1.48;
	}
	return vec4(0.0);
}

void fragment() {
	vec3 to_eye = CAMERA_POSITION_WORLD - river_pos;
	float d = length(to_eye);
	float fade = smoothstep(0.3, 3.6, UV2.x) * COLOR.g;
	fade *= 1.0 - smoothstep(520.0, 900.0, d);
	// Feather intersections with terrain, especially on the descending reaches.
	vec4 scene = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.0-1.0,textureLod(depth_map,SCREEN_UV,0.0).r,1.0);
	float gap = VERTEX.z - scene.z / scene.w;
	fade *= smoothstep(0.0,0.27,gap);
	if (fade < 0.002) discard;
	vec3 eye = normalize(to_eye);
	float t = zs_flow_time;
	vec2 flow = vec2(sin(UV2.y), -cos(UV2.y));
	vec2 across = vec2(-flow.y,flow.x);
	// Two scales of stretched ripples, sheared round the margins.
	float meander = texture(grain,UV/vec2(95.0,183.0)).r - 0.5;
	vec2 p = UV - vec2(meander*1.45, t*2.45);
	float long_wave = texture(grain,p/vec2(24.0,104.0)).r - 0.5;
	vec2 small = vec2(p.x + long_wave*1.26, p.y - t*0.75);
	float cross_wave = texture(grain,small/vec2(6.4,13.0)).r - 0.5;
	float chop = texture(grain,small.yx/vec2(6.1,29.0)+vec2(t*0.26,0.0)).r - 0.5;
	vec2 slope = (across*(cross_wave*0.12+long_wave*0.06) + flow*(chop*0.14+cross_wave*0.07))*(0.52+run);
	vec3 normal = normalize(vec3(-slope.x,1.0,-slope.y));
	vec3 ray = reflect(-eye,normal);
	ray.y = max(0.025, abs(ray.y));
	float fresnel = 0.10 + 0.86 * pow(1.0 - clamp(dot(eye,normal),0.0,1.0),3.0);
	vec3 sky = scene_linear_for_display(clamp(zsSkyGradient(ray),vec3(0.0),vec3(0.96)));
	if (fresnel > 0.16 && d < 180.0) {
		vec4 hit = reflection(ray, PROJECTION_MATRIX * VIEW_MATRIX, d);
		sky = mix(sky,hit.rgb,hit.a * smoothstep(0.16,0.32,fresnel) * (1.0-smoothstep(80.0,180.0,d)));
	}
	vec3 bed = textureLod(scene_map, SCREEN_UV, 0.0).rgb;
	vec3 light = (zs_hemi_sky*zs_hemi_energy + zs_key_irradiance*max(zs_key_direction.y,0.0)*0.64) / PI;
	float deep = smoothstep(0.3, 9.0, UV2.x + 2.2*long_wave);
	vec3 body = mix(vec3(0.078,0.344,0.289),vec3(0.009,0.103,0.146),deep) * light;
	body = mix(bed,body*(1.0+0.32*long_wave+0.21*meander),0.64+0.26*deep);
	vec3 water = mix(body,sky,fresnel * (1.0 - 0.26 * run));
	// A broken tongue of foam over the shoals, pulled out downstream.
	float shoal = texture(grain,UV/vec2(63.0,210.0)).r;
	float lace = smoothstep(0.19,0.39,long_wave + 0.5*cross_wave + 0.28*chop);
	float ripple = texture(grain,small/vec2(4.2,5.3)).r;
	float broken = smoothstep(0.24,0.78, ripple + 0.54*chop);
	float foam = run * smoothstep(0.38,0.71,shoal) * lace * (0.22 + 0.78*broken);
	water += light * run * smoothstep(0.36,0.72,shoal)*vec3(0.026,0.079,0.072)*(0.5+ripple);
	water = mix(water,light*vec3(0.81,0.95,1.0),foam*0.78);
	float glint = smoothstep(0.997,1.0,dot(ray,zs_key_direction));
	ALBEDO = water + glint * zs_key_irradiance * 0.28;
	ALPHA = fade * 0.94;
}
