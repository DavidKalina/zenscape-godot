shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;

#include "res://shaders/reference_globals.gdshaderinc"
uniform vec4 pose;
uniform float reach;

mat2 turn(float a) {
	float c = cos(a);
	float s = sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}

void vertex() {
	float phase = pose.x;
	float effort = pose.y;
	float open = pose.z;
	float accent = pose.w;
	float up = sin(phase);
	float recovery = smoothstep(-0.25,0.95,cos(phase)) * effort;
	float fold = 1.0-open;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	if (UV.x > 3.5) {
		vec2 hip = vec2(-0.042,0.036);
		mat2 kick = turn(mix(-1.55,0.0,reach));
		p.yz = hip + kick*(p.yz-hip);
		n.yz = kick*n.yz;
	} else if (UV.x > 2.5) {
		float side = sign(p.x);
		p.x *= side;
		n.x *= side;
		// The primaries trail on the upstroke. The wrist bends down,
		// drawing the hand in behind the arm, then opens to push air.
		float hand = smoothstep(0.20,0.44,p.x);
		mat2 flex = turn(hand * (-0.28 - 0.63*recovery - 0.24*cos(phase)*effort));
		mat2 sweep = turn(hand * (0.48*recovery + 0.08*effort*up));
		vec3 wrist = vec3(0.294,0.042,-0.068);
		p -= wrist;
		p.xy = flex * p.xy;
		p.xz = sweep * p.xz;
		n.xy = flex * n.xy;
		n.xz = sweep * n.xz;
		p += wrist;
		vec3 shoulder = vec3(0.045,0.02,-0.055);
		p -= shoulder;
		mat2 twist = turn(0.58*fold + open*(0.36*recovery - 0.14*effort*up));
		mat2 stroke = turn(open*(0.23 + effort*(0.94*up + 0.13)) + 0.02*fold);
		mat2 elbow = turn(1.1*fold + open*(0.26*recovery - 0.09*effort*up));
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
