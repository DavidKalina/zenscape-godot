shader_type spatial;
render_mode cull_disabled, unshaded, depth_prepass_alpha;
#include "res://shaders/reference_globals.gdshaderinc"

#include "res://shaders/nahanni_surge.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 rocks[12];
varying vec3 world;
varying vec4 hydraulic;
varying vec2 drift;

float bell(float d) { return exp(-d*d); }

void vertex() {
	float t = zs_flow_time;
	float x = UV.x;
	float s = UV.y;
	float edge = smoothstep(0.15,1.8,UV2.x)*smoothstep(0.0,0.6,UV2.y)
		*smoothstep(0.0,8.0,s)*(1.0-smoothstep(60.0,72.0,s));
	// Net current past each obstruction, a bow cushion on its upstream
	// face, and two diverging tongues of aerated water in its lee.
	float wake = 0.0;
	float pillow = 0.0;
	float bend = 0.0;
	float breaker = 0.0;
	float lee = 0.0;
	for (int i=0; i<12; i++) {
		vec3 d = vec3(UV-rocks[i].xy,rocks[i].z);
		float r = d.z;
		float aft = max(0.0,d.y);
		float side = abs(d.x)-r*0.83-aft*0.20;
		float fan = smoothstep(-r,0.0,d.y)*exp(-aft*0.145);
		float surge = rapid_surge(rocks[i].y,t);
		float shoulder = bell((abs(d.x)-r*0.87)/0.86);
		float lip = d.y+r*0.48-0.48*surge-0.29*side;
		breaker += shoulder*bell(lip/0.74)*(0.28+0.68*surge);
		lee += bell(d.x/(r*0.78))*bell((d.y-r*0.83)/1.6);
		wake += fan*(bell(side/0.78)+0.44*bell(d.x/r));
		pillow += 0.54*bell((d.y+r*0.76+0.16*abs(d.x))/0.96)*bell(d.x/(r*1.24));
		bend += d.x*bell(d.x/(1.6*r))*bell(d.y/3.8)*0.63;
	}
	// Steeper upstream faces, long turbulent backs. Water moves through
	// these trains while the main crests stay over the same bed features.
	float q = x-bend;
	float chute = 0.5+0.5*sin(q*0.92+0.27*s+sin(s*0.53));
	// Offset the crest spacing over broad submerged ledges, leaving
	// quieter gaps between trains in the deeper tongues.
	float ledge = sin(0.48*s+1.35*sin(q*0.54))+0.63*sin(0.67*q-0.32*s);
	float phase = s*1.24 + ledge*1.24 + 1.18*sin(0.53*q+0.17*s) + 0.62*sin(q*1.22-s*0.42)
		+ 0.36*sin(2.7*t-s*1.6+q);
	float wave = pow(0.5+0.5*cos(phase+0.26*sin(phase)),1.6);
	float boil = textureLod(grain,vec2(q,s-4.8*t)/13.0,1.8).r;
	float active_flow = (0.31+0.66*chute)*(0.76+0.29*smoothstep(-1.3,0.6,ledge))+0.52*min(wake,1.0);
	// Fold the top of the wave downstream as a surge spills over it.
	float spill = smoothstep(0.41,0.95,wave)*active_flow;
	float roll = 0.5+0.5*sin(4.3*t+0.81*q-1.14*s+boil*2.0);
	float cap = wave*active_flow + pillow + wake*0.28 + breaker;
	float rise = 0.15+pillow+active_flow*(0.91*wave+0.22*boil)+wake*0.19;
	rise += (boil-0.5)*(0.10+0.27*cap);
	rise += breaker*(0.64+0.38*boil)+spill*(0.30*roll-0.13);
	VERTEX.y += edge*rise;
	VERTEX.z -= edge*(0.23*spill*(0.52+roll)+0.21*breaker);
	world = VERTEX;
	hydraulic = vec4(edge,cap,wake,lee);
	drift = vec2(q,s+0.44*sin(x*0.79+s*0.36));
}

void fragment() {
	float t = zs_flow_time;
	vec2 flow = drift-vec2(0.0,t*5.3);
	vec2 swirl = vec2(texture(grain,flow/vec2(11.0,16.0)).r,texture(grain,flow/13.0+0.46).r)-0.5;
	vec2 p = flow + swirl*vec2(0.55,0.95);
	float a = texture(grain,p/vec2(4.1,12.5)).r;
	float b = texture(grain,(p+vec2(0.14*t,-0.86*t))/vec2(2.1,3.8)).r;
	float c = texture(grain,(p+vec2(-0.12*t,0.75*t))/vec2(0.69,1.25)).r;
	float churn = a*0.49 + b*0.34 + c*0.17;
	float crest = hydraulic.y;
	float wake = hydraulic.z;
	float froth = 0.79*crest+0.32*wake-0.28*hydraulic.w;
	float fringe = 1.0-smoothstep(0.01,0.09,abs(a+b*0.32-0.67));
	float foam = smoothstep(0.59,0.83,churn+froth*0.35+fringe*0.10);
	float bubbles = texture(grain,p/vec2(0.32,0.48)).r;
	foam *= 0.70+0.30*smoothstep(0.19,0.68,0.57*c+0.43*bubbles);
	vec3 normal = normalize(cross(dFdx(world),dFdy(world)));
	if (normal.y<0.0) normal = -normal;
	normal.xz += vec2(a-0.5,b-0.5)*0.42;
	normal = normalize(normal);
	vec3 eye = normalize(CAMERA_POSITION_WORLD-world);
	float fres = pow(1.0-clamp(dot(eye,normal),0.0,1.0),3.0);
	vec3 sky = zs_hemi_sky*zs_hemi_energy/PI;
	vec3 light = sky*1.35 + zs_key_irradiance/PI*(0.39+0.61*max(0.0,dot(normal,zs_key_direction)));
	vec3 body = mix(vec3(0.026,0.128,0.132),vec3(0.13,0.39,0.36),clamp(0.12+0.78*crest+0.44*wake+(a-0.5)*0.52,0.0,1.0));
	vec3 water = body*light + sky*(0.06+0.61*fres);
	water += zs_key_irradiance*pow(max(0.0,dot(reflect(-eye,normal),zs_key_direction)),140.0)*0.32;
	vec3 white = vec3(0.83,0.94,0.98)*light*(0.31+0.31*b+0.21*c+0.17*bubbles);
	float shade = 1.0-0.29*clamp(hydraulic.w,0.0,1.0);
	ALBEDO = mix(water,white,foam)*shade;
	ALPHA = hydraulic.x * (0.78+0.22*smoothstep(0.45,0.84,foam)) * (1.0-smoothstep(300.0,750.0,distance(world,CAMERA_POSITION_WORLD)));
}
