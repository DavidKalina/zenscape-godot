shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/reference_globals.gdshaderinc"

// The fall frame starts at the pool under the lip, +Z away from the rock.
// Airborne streaks separate from the main volume and blow outward at impact.
uniform float drop_m;
uniform float lip_half;
uniform float front;
varying flat float veil;
varying flat float opacity;
varying vec2 mist_uv;

void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	veil = step(0.74,s.w);
	float life = mix(sqrt(2.0*drop_m/9.81), 3.8+s.z*2.0, veil);
	float age = fract(zs_flow_time / life + s.x);
	float sec = age * life;
	float side = s.y < 0.5 ? -1.0 : 1.0;
	vec2 q = UV * 2.0 - 1.0;
	// Water peels from the two rough shoulders of the lip in thin fans.
	float lane = mix(0.48,0.84,smoothstep(0.32,0.58,s.z));
	float x = side * lip_half * (lane + (fract(s.y*2.0)-0.5)*0.23);
	vec3 p = vec3(x + side*age*(s.w*5.0+1.0),drop_m-4.905*sec*sec,front+sec*(0.68+0.74*s.z));
	vec2 radius = vec2(0.18+0.46*s.z,1.5+sec*(0.86+s.w));
	float alpha = 0.68 * smoothstep(0.0,0.11,age) * (1.0-smoothstep(0.59,1.0,age));
	if (veil > 0.5) {
		p = vec3((s.y-0.5)*lip_half*1.94 + side*sec,1.0+sec*(1.65+1.7*s.z),front+4.5+sec*(1.9+s.y));
		radius = vec2(3.4+sec*1.95,3.0+sec*1.65);
		alpha = 0.30 * smoothstep(0.0,0.22,age) * (1.0-smoothstep(0.24,1.0,age));
	}
	// Scale the short gorge plume and the narrow meadow fall to their pools.
	float scale = clamp(min(lip_half / 14.0, drop_m / 80.0), 0.45, 1.0);
	radius *= scale;
	p.z = front + (p.z-front)*scale;
	if (veil > 0.5) p.y *= scale;
	vec3 center = (MODEL_MATRIX * vec4(p,1.0)).xyz;
	float d = distance(CAMERA_POSITION_WORLD,center);
	opacity = alpha * smoothstep(3.0,16.0,d) * (1.0-smoothstep(270.0,550.0,d));
	mist_uv = UV*4.0 + vec2(s.x*21.0,age*1.7+s.z*17.0);
	vec3 pos = center + INV_VIEW_MATRIX[0].xyz*q.x*radius.x - INV_VIEW_MATRIX[1].xyz*q.y*radius.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos,1.0);
}

float spray_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	vec4 k = fract((dot(i,vec2(1.0,57.0)) + vec4(0.0,1.0,57.0,58.0))*0.1031);
	k = fract(k * (k+33.33) * (k+k));
	return mix(mix(k.x,k.y,f.x),mix(k.z,k.w,f.x),f.y);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a = 1.0-smoothstep(0.0,1.0,dot(q,q));
	float scatter = spray_noise(mist_uv)*0.7 + spray_noise(mist_uv*2.35)*0.3;
	ALBEDO = vec3(0.81,0.94,1.0) * (zs_hemi_sky*zs_hemi_energy*1.4 + zs_key_irradiance*0.88) / PI;
	ALPHA = opacity*a*mix(0.47+scatter,scatter,veil);
}
