shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

#include "res://shaders/reference_wind.gdshaderinc"
#include "res://shaders/conifer_wind.gdshaderinc"

// scripts/endless/starling.gd, at rest in a glide. One pose per instance:
// beat (radians), stroke strength, launch progress, look or tail fan.
mat2 turn(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex() {
	float phase = INSTANCE_CUSTOM.x;
	float effort = INSTANCE_CUSTOM.y;
	float launch = INSTANCE_CUSTOM.z;
	float open = smoothstep(0.0,0.28,launch);
	float accent = INSTANCE_CUSTOM.w;
	float up = sin(phase);
	float recovery = smoothstep(-0.25,0.95,cos(phase)) * effort;
	float fold = 1.0-open;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	if (UV.x > 2.5) {
		float side = sign(p.x);
		p.x *= side;
		n.x *= side;
		// The primaries trail on the upstroke. The wrist bends down,
		// drawing the hand in behind the arm, then opens to push air.
		float hand = smoothstep(0.145,0.326,p.x);
		mat2 flex = turn(hand * (0.08 - 0.63*recovery - 0.24*cos(phase)*effort));
		mat2 sweep = turn(hand * (0.48*recovery + 0.08*effort*up));
		vec3 wrist = vec3(0.216,0.042,-0.068);
		p -= wrist;
		p.xy = flex * p.xy;
		p.xz = sweep * p.xz;
		n.xy = flex * n.xy;
		n.xz = sweep * n.xz;
		p += wrist;
		vec3 shoulder = vec3(0.045,0.02,-0.055);
		p -= shoulder;
		mat2 twist = turn(1.43*fold + open*(0.36*recovery - 0.14*effort*up));
		mat2 stroke = turn(open*(0.09 + effort*(0.94*up + 0.13)) + 0.02*fold);
		mat2 elbow = turn(1.57*fold + open*(0.26*recovery - 0.09*effort*up));
		p *= mix(vec3(0.71,0.62,0.335),vec3(1.0),open);
		p.yz = twist * p.yz;
		p.xy = stroke * p.xy;
		p.xz = elbow * p.xz;
		n.yz = twist * n.yz;
		n.xy = stroke * n.xy;
		n.xz = elbow * n.xz;
		p += shoulder + vec3(0.043-0.032*hand,0.018+0.025*hand,0.0)*fold;
		p.x *= side;
		n.x *= side;
	} else if (UV.x > 1.5) {
		float tip = smoothstep(0.11,0.31,p.z);
		p.x *= mix(0.52,0.75+0.75*accent,open);
		p.y += tip * (0.032*fold + open*(0.011*effort*sin(phase-0.8) - 0.037*accent));
	} else if (UV.x > 0.5) {
		float head = smoothstep(0.10,0.16,-p.z);
		mat2 glance = turn(head*fold*accent);
		mat2 level = turn(head*(-0.32*fold + 0.035*effort*up));
		p.z += 0.142;
		p.yz = level * p.yz;
		p.xz = glance * p.xz;
		n.yz = level * n.yz;
		n.xz = glance * n.xz;
		p.z -= 0.142;
	}
	if (launch < 1.0 && COLOR.z > 0.0) {
		// Reconstruct the trunk at the perch. Its yaw and width cancel
		// out at the centre line. Apply one rigid offset to the bird.
		float sc = COLOR.z;
		mat4 tree = mat4(vec4(sc,0,0,0),vec4(0,sc,0,0),vec4(0,0,sc,0),
			vec4(COLOR.x,MODEL_MATRIX[3].y-sc*COLOR.w,COLOR.y,1));
		float sheen;
		vec3 sway = sc * zs_conifer_offset_alive(vec3(0,COLOR.w,0),tree,zs_tree_alive > 0.0,sheen);
		p += inverse(mat3(MODEL_MATRIX)) * sway * (1.0-smoothstep(0.12,1.0,launch));
	}
	COLOR = vec4(UV.y,UV2,1.0);
	VERTEX = p;
	NORMAL = n;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.72;
	SPECULAR = 0.28;
	BACKLIGHT = COLOR.rgb * 0.40;
	// Like the pilot and fish, take the fill from the world's sky. The
	// edges of the flight feathers pick up a little of it as they turn.
	vec3 world_n = mat3(INV_VIEW_MATRIX) * NORMAL;
	vec3 hemi = mix(zs_hemi_ground, zs_hemi_sky, world_n.y * 0.5 + 0.5);
	float sky = dot(zs_hemi_sky, vec3(0.2126,0.7152,0.0722));
	float edge = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	EMISSION = zs_hemi_energy * (COLOR.rgb * (hemi + 2.5*sky*zs_daylight)
		+ mix(COLOR.rgb,vec3(0.66),0.4) * sky * edge * 0.6);
}
