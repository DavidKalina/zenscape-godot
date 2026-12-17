// UV in beam-local metres. UV2 holds the timber_bridge.gd material kind
// plus a per-piece seed, and the half-width of the face or rope radius.
shader_type spatial;
render_mode diffuse_lambert;

global uniform vec3 zs_hemi_sky;
global uniform vec3 zs_hemi_ground;
global uniform float zs_hemi_energy;
global uniform vec3 zs_cloud_sun;
global uniform vec3 zs_key_direction;
#include "res://shaders/look_fill.gdshaderinc"
#include "res://shaders/structure_bounce.gdshaderinc"

// The deck runs along local X. Inward faces of the posts pick up the
// planks' warm colour, outward faces the cooler light from the banks.
varying float deck_view;
varying vec3 timber_world;
void vertex() {
	timber_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	deck_view = clamp(0.4 - 0.13 * VERTEX.z * NORMAL.z - 0.4 * NORMAL.y, 0.0, 1.0);
}

float hash2(vec2 q) {
	q = fract(q * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
	return fract(q.x * q.y);
}

float grain(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1,0)), f.x),
			mix(hash2(i + vec2(0,1)), hash2(i + vec2(1)), f.x), f.y);
}

void fragment() {
	float kind = floor(UV2.x + 0.001);
	float seed = fract(UV2.x) * 23.0;
	vec3 base = COLOR.rgb;
	float roughness = 0.9;
	vec2 pixel = fwidth(UV);
	float close_up = 1.0 - smoothstep(0.025, 0.12, max(pixel.x,pixel.y));
	if (kind < 2.5) {
		vec2 p = UV + seed;
		float wash = grain(p * vec2(0.55, 4.5));
		p.y += 0.065 * wash;
		float streak = grain(p * vec2(1.7, 28.0));
		float ring = kind > 1.5 ? length(UV)*92.0 + 3.0*wash : p.y*99.0 + streak*2.5;
		base *= 0.63 + 0.48*wash + 0.26*streak;
		base *= 1.0 + close_up*(0.13*sin(ring)-0.38*smoothstep(0.76,0.91,streak));
		if (kind > 1.5) {
			base *= 0.73;
		} else {
			float edge = UV2.y - abs(UV.y);
			base *= 1.0 + close_up*(0.63*(1.0-smoothstep(0.0,0.024,edge)) - 0.38*(1.0-smoothstep(0.02,0.085,edge)));
			float x = abs(UV.x);
			if (kind > 0.5) {
				// The walked strip fades into sheltered wood under the rails.
				// Vertex alpha carries each plank's exposure at the posts.
				float margin = smoothstep(2.3,4.75,x + 0.55*(wash-0.5));
				base *= mix(vec3(1.05,1.16,1.34),vec3(0.64,0.57,0.51)*COLOR.a,margin);
				float d = length(vec2(min(abs(x-4.46),abs(x-1.57)),abs(UV.y)-0.117));
				base = mix(base, vec3(0.045,0.029,0.017),close_up*(1.0-smoothstep(0.024,0.047,d)));
			} else {
				// Contact under the lashings and where the braces meet the posts.
				float joint = abs(x - COLOR.a*8.0);
				base *= 0.48 + 0.52*smoothstep(0.0,UV2.y*2.0,joint);
			}
		}
	} else if (kind < 3.5) {
		float twist = UV.x * 4.6 / UV2.y + UV.y * 3.0 * TAU;
		float strands = 1.0 - smoothstep(1.0,4.0,fwidth(twist));
		base *= 0.9 + strands * (0.28*sin(twist) - 0.085*cos(twist*2.0));
	} else if (kind < 4.5) {
		METALLIC = 0.52;
		roughness = 0.46;
	} else if (kind < 5.5) {
		EMISSION = base * 3.2;
	} else {
		base *= 0.73 + 0.38*grain(UV*4.0+seed);
	}
	ALBEDO = base;
	ROUGHNESS = roughness;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 sky = mix(zs_hemi_ground, zs_hemi_sky, n.y * 0.5 + 0.5) * zs_hemi_energy / PI;
	float sun = clamp(dot(n, zs_key_direction), 0.0, 1.0);
	EMISSION += base * (sky + zs_look_bounce_light(n) + zs_look_fill_light(1.0 - 0.75 * sun));
	if (kind < 4.5 || kind > 5.5) {
		vec3 below = mix(zs_hemi_ground * 2.8, vec3(0.38, 0.21, 0.11), deck_view);
		// Let blue skylight show through on dark oak. Use the grained,
		// joint-shaded colour so the lashings keep their contact shadows.
		float value = dot(base, vec3(0.2126, 0.7152, 0.0722));
		vec3 diffuse = mix(base, vec3(value), 0.42);
		// The lintel's underside sees a narrow strip of deck. Keep its
		// shadow deeper than the open faces, even on a bright afternoon.
		float strength = kind < 2.5 ? 7.5 : 4.5;
		strength *= 1.0 - 0.4 * max(-n.y, 0.0);
		EMISSION += diffuse * strength * zs_structure_light(n, sun, below);
		EMISSION += zs_water_light(timber_world, n, base, length(VERTEX), -1.0);
	}
}
