shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform bool line = false;
uniform vec2 wind = vec2(1.0,0.0);
global uniform float zs_daylight;
varying vec3 view_position;
varying float fold;

void vertex() {
	vec2 across = vec2(-wind.y,wind.x);
	float free = line ? UV.y : UV.x;
	float lateral = line ? UV.x : UV.y;
	float location = line ? VERTEX.x : UV2.x*4.0;
	float phase = 8.6*free + 1.4*lateral - TIME*5.2 - 0.44*location;
	float gust = 0.77 + 0.23*sin(phase*0.41+location*0.8);
	fold = sin(phase) + 0.26*sin(phase*2.4+TIME*1.2);
	if (line) {
		// Only the top hem is sewn to the cable. Lift the tip as it blows out.
		float pull = gust*(0.58 + 0.19*sin(TIME*4.0+location*0.7+2.0*free));
		VERTEX.xz += free*(wind*2.9*pull + across*0.29*fold);
		VERTEX.y += free*(1.7*pull*pull+0.12*fold);
	} else {
		VERTEX.xz += across*free*gust*1.45*fold;
		VERTEX.y += free*(0.76*cos(phase*0.77)+0.39*sin(phase*1.9)-0.4);
		VERTEX.xz -= wind*free*abs(fold)*0.42;
	}
	view_position = (MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz;
}

// The swallow is printed through both faces, independent of the forked cut.
float wedge(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 ab = b-a;
	vec2 bc = c-b;
	vec2 ca = a-c;
	float x = dot(p-a,vec2(-ab.y,ab.x));
	float y = dot(p-b,vec2(-bc.y,bc.x));
	float z = dot(p-c,vec2(-ca.y,ca.x));
	return max(min(min(x,y),z),-max(max(x,y),z));
}

void fragment() {
	vec3 cloth = COLOR.rgb;
	vec3 flax = vec3(1.0,0.86,0.56);
	if (!line) {
		vec2 p = (UV-vec2(0.294,0.51))*vec2(3.33,1.0);
		float bird = 0.12-length(p*vec2(0.38,1.0));
		bird = max(bird,0.092-length(p-vec2(0.21,-0.06)));
		bird = max(bird,wedge(p,vec2(0.21,-0.12),vec2(0.41,-0.06),vec2(0.22,0.0)));
		vec2 q = vec2(p.x,abs(p.y));
		bird = max(bird,wedge(q,vec2(-0.14,0.03),vec2(-0.30,0.42),vec2(0.13,0.06)));
		bird = max(bird,wedge(q,vec2(-0.04,0.045),vec2(-0.57,0.24),vec2(-0.23,0.0)));
		float aa = max(fwidth(bird),0.001);
		cloth = mix(cloth,flax,smoothstep(-aa,aa,bird));
		cloth = mix(cloth,flax,1.0-smoothstep(0.024,0.027,UV.x));
	}
	float edge = line ? min(UV.x,1.0-UV.x) : min(UV.y,1.0-UV.y);
	cloth *= 0.88+0.12*smoothstep(0.018,0.025,edge)+0.095*fold;
	vec3 n = cross(dFdx(view_position),dFdy(view_position));
	if (dot(n,n)>1e-16) NORMAL = normalize(n)*sign(dot(n,VIEW));
	ALBEDO = cloth;
	ROUGHNESS = 0.98;
	EMISSION = cloth*(0.09+0.31*zs_daylight);
}
