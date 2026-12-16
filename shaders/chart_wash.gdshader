shader_type canvas_item;
render_mode unshaded;

// The survey channels are linear data. The paint colours, like the rest
// of the journal, are mixed on the canvas in display space.
uniform sampler2D height_water_forest : repeat_disable, filter_linear_mipmap;
uniform sampler2D detail : repeat_disable, filter_linear;
uniform bool engraved;
uniform bool ocean;
uniform bool bare_peaks;
uniform vec2 origin;
uniform vec2 span;
uniform float metres;

const vec3 PAPER = vec3(0.978,0.938,0.812);
const vec3 INK = vec3(0.247,0.203,0.134);

float fleck(vec2 p) {
	vec3 a = fract(p.xyx*vec3(0.1031,0.1030,0.0973));
	a += dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}

float pool(vec2 p) {
	vec2 i = floor(p);
	vec2 t = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(fleck(i),fleck(i+vec2(1,0)),t.x),
		mix(fleck(i+vec2(0,1)),fleck(i+1.),t.x),t.y)-0.5;
}

float stroke(float d, float radius) {
	return 1.0-smoothstep(radius-0.5,radius+0.5,abs(d));
}

float contour(float h, float interval) {
	float step_m = max(0.01,fwidth(h));
	float d = abs(fract(h/interval+0.5)-0.5)*interval/step_m;
	return stroke(d,0.55)*(1.0-smoothstep(0.15,0.33,step_m/interval));
}

vec3 hills(float h, vec2 slope, float wood, float stain, float pigment) {
	// Light catches the north-west faces. Wash slate into the shadows
	// and leave the lit edge mostly free of pigment.
	float light = dot(normalize(vec3(slope,0.87)),vec3(0.54,0.48,0.69))-0.69;
	float tint = h+stain*42.0;
	vec3 land = mix(vec3(0.84,0.79,0.45),vec3(0.54,0.677,0.39),smoothstep(-0.24,0.24,stain));
	land = mix(land,vec3(0.80,0.612,0.35),smoothstep(74.0,320.0,tint));
	land = mix(land,vec3(0.627,0.505,0.427),smoothstep(300.0,660.0,tint));
	if (!bare_peaks) land = mix(land,PAPER,smoothstep(700.0,1100.0,tint));
	land = mix(land,vec3(0.115,0.375,0.31),0.86*smoothstep(0.01,0.91,wood));
	land = mix(land,vec3(0.957,0.815,0.524),1.0-smoothstep(4.,16.,h+pigment*4.));
	land = mix(land,vec3(0.14,0.237,0.24),clamp(-light,0.0,0.65));
	land = mix(land,PAPER,max(0.0,light)*1.47);
	float pen = contour(h,50.0)*0.26 + contour(h,250.0)*0.28;
	land = mix(land,INK,pen*smoothstep(6.,15.,h)*(0.82+pigment));
	return land;
}

void fragment() {
	vec2 uv = origin+UV*span;
	float pixel = dFdx(uv.x);
	// Work in the sheet's coordinates, including the water past the
	// printed area. All four sizes of wash travel with the drawing.
	vec2 dims = vec2(textureSize(height_water_forest,0));
	vec2 aspect = dims/dims.y;
	vec2 p = uv*aspect*720.;
	vec2 drift = vec2(pool(p*0.009),pool(p*0.011+18.));
	vec2 grain = vec2(pool(p*0.38),pool(p*0.46+17.));
	vec2 daub = p+drift*52.+grain*2.2;
	float wet = pool(daub*vec2(0.009,0.016));
	float dry = pool(daub*vec2(0.026,0.059));
	float salt = pool(daub*0.121);
	float pigment = salt*0.5+grain.x*0.5+dry*0.48;
	float stain = wet*0.6+dry*0.5+pigment*0.41;
	// The edge of each dried wash is a little darker than its centre.
	float bloom = smoothstep(0.06,0.09,stain)-0.64*smoothstep(0.09,0.15,stain);
	float tooth = fleck(floor(p*7.0))-0.5;

	float res = dims.y;
	vec2 here = uv+(grain*0.85+salt*0.28)/(1700.*aspect);
	vec4 map = textureLod(height_water_forest,here,0.0);
	vec4 near = textureLod(height_water_forest,here,max(0.,log2(res/305.)));
	float bay = textureLod(height_water_forest,here,max(0.,log2(res/132.))).g;
	vec2 tide_uv = here+(drift*0.003+pigment*0.004)/aspect;
	float shelf = textureLod(height_water_forest,tide_uv,max(0.,log2(res/36.))).g;
	float offshore = textureLod(height_water_forest,tide_uv,max(0.,log2(res/12.))).g;

	// Central differences in ground metres. Screen derivatives of a
	// bilinear height map leave a grid of flat facets at flight scale.
	vec2 dx = vec2(1.0/dims.x,0.0);
	vec2 dy = vec2(0.0,1.0/dims.y);
	float west = textureLod(height_water_forest,here-dx,0.).r;
	float east = textureLod(height_water_forest,here+dx,0.).r;
	float north = textureLod(height_water_forest,here-dy,0.).r;
	float south = textureLod(height_water_forest,here+dy,0.).r;
	vec2 slope = vec2(east-west,south-north)*dims.x/(2.0*metres);
	float h = mix(map.r,0.25*(west+east+north+south),0.34);
	vec3 land = hills(h,slope,mix(map.b,near.b,0.65),stain,pigment);

	// The high-resolution Nahanni engraving carries tiny streams,
	// copses and scree lines below the survey grid's spacing.
	if (engraved) {
		vec3 rgb = texture(detail,uv).rgb;
		land = mix(land,rgb,smoothstep(1.0,5.0,1.0/(pixel*720.))*0.52);
		float stream = smoothstep(0.0,0.085,rgb.b-rgb.g);
		map.g = mix(map.g,stream,0.9);
	}

	// One consistent continuation across both margins. Fade all
	// clamped samples to deep water before they can streak sideways.
	float side = abs(uv.x-0.5)-0.5;
	if (aspect.x > 1.0) side = max(side,abs(uv.y-0.5)-0.5);
	float margin = smoothstep(0.,0.017,side);
	float depth = smoothstep(0.,180.,-map.r);
	float shallow = clamp((1.-bay)*1.55+(1.-shelf)*1.02+(1.-offshore)*0.62+(1.-depth)*0.22,0.,1.);
	float bleed = shallow*(1.-margin)+stain*0.15;
	vec3 sea = mix(vec3(0.275,0.543,0.61),vec3(0.388,0.728,0.681),smoothstep(0.025,0.55,bleed));
	sea = mix(sea,vec3(0.69,0.842,0.754),smoothstep(0.44,0.98,bleed));
	sea += stain*vec3(0.13,0.10,0.075) + drift.y*vec3(0.065,0.056,0.021);
	sea += pool(daub*0.0037)*vec3(0.075,0.11,0.087);
	// Undyed paper between the ink coast and the receding tide marks.
	float coast = mix(map.g-0.5,0.5,margin);
	float bank = coast/max(0.005,fwidth(coast));
	float foam = (1.0-smoothstep(0.5,2.6,bank))*smoothstep(0.05,0.22,shallow);
	float tide = stroke((bleed-0.60)/max(0.02,fwidth(bleed)),0.77);
	sea = mix(sea,PAPER,clamp(foam*0.92+tide*(0.52+pigment),0.,1.));
	vec3 wash = mix(land,sea,smoothstep(-0.7,0.7,bank));
	wash = mix(wash,INK,stroke(bank,0.70)*(0.78+pigment*0.5));
	// Narrow inland channels get a single blue brush, no foamy double
	// keyline. Feather between adjacent samples of the same stream.
	float thin = (1.-smoothstep(0.14,0.42,bay))*(1.-margin);
	float channel = smoothstep(0.036,0.64,engraved ? mix(map.g,near.g,0.56) : mix(map.a,near.a,0.56));
	wash = mix(wash,mix(land,vec3(0.215,0.54,0.56),channel),thin);
	wash += pigment*0.054+tooth*0.037-bloom*0.033;
	// An inland sheet ends in dry paper, an ocean continues to the frame.
	float end = ocean ? 0.0 : smoothstep(-0.015,0.002,side+pigment*0.018);
	vec2 border = min(UV,1.-UV);
	float edge = min(border.x,border.y);
	float dry_brush = 1.-smoothstep(-0.03,0.055,edge+stain*0.065+grain.x*0.013);
	float paper = (0.072+0.42*dry_brush+0.036*salt);
	wash = mix(wash,PAPER,clamp(paper+end,0.,1.));
	COLOR.rgb = wash;
}
