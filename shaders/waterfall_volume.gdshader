shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, depth_draw_always, blend_mix;
// A waterfall as a thick body (study: studies/waterfall_study.tscn), marched
// inside a box by an ordinary spatial shader. It is a fluid, not a cloud: the
// body is solid and its front is one continuous surface (opaque, a hard
// silhouette), pushed out by a height over the plain front:
// - surges: fronts of denser water across the fall, in soft-shouldered
//   pieces several metres wide, each a blunt head trailing a tail that thins
//   upward; a front lags in broad curves and leads in points (chevrons
//   pointing down). They are carried down with the water, are born and die
//   partway down, and two layers at different speeds overtake each other.
//   Heads are the whitest; between surges the water is a little darker and
//   its streaks show more, so pulses read as bands travelling down;
// - veils: a broad slow bulge and lag across the face;
// - packets: small surges a metre or so wide on those, falling faster, the
//   face falling away below each over a long run (no ledge, no round lumps);
// - a few short gaps, mostly toward the foot and the sides.
// The streaking and the aerated roughness are shading only (a detail height
// that bends the normal, and the tone), not carved geometry: short streaks
// of three widths and a fine streaked grain, so the face reads as broken
// falling water, not as long combed lines. The fine parts fade with distance
// so they never alias into hatching.
// The whole is a plume, not a sheet: the middle stands out past the sides at
// the lip (a rounded column), it is thrown out from the wall as it falls and
// widens toward the foot. Spray rides on it: a soft skin of billows over the
// solid body, falling slower than the water, that feathers the silhouette and
// fills between the lobes, and a cloud thrown up at the foot. The spray is
// gathered along the same march (its optical depth), drawn over the surface
// hit, or on its own where the ray misses the body.
// Over the lip the water is smooth and glassy and turns white within a few
// metres. The sides fray into lumps, more toward the foot. At the foot it
// explodes into a low, wide churn with a broken top and lobes thrown out and
// up, whose white runs on into the pool's foam
// (shaders/waterfall_pool.gdshader).
//
// The field is close to a distance (the front is a height over a plane, its
// slopes gentle), so the march steps by it and lands in a few steps; only in
// the churn, whose pieces are thin, does it keep to short steps.
//
// (Spray alone writes the depth of where it begins: a transparent thing drawn
// after the fall and behind its spray is cut by it, so draw the fall last.)
// Depth: the hit is written to DEPTH and depth-tested by the hardware, so rock
// in front hides it and later transparent things sort against it. It draws in
// the transparent pass: one march per pixel, and the inside-the-water alpha
// works. It is not in the opaque depth texture, so effects that read that
// (a cloud composite, fog) do not see it. As an opaque material (drop
// blend_mix and ALPHA) it is marched twice, in the depth prepass and again in
// the colour pass, and the colour pass only draws where its depth matches the
// prepass's; the two compiled passes differ in the last bits, so scattered
// pixels fail and stay dark. Snapping the hit distance (t) to 5 cm before
// writing DEPTH makes them agree (tried, no dots); it also casts a shadow then.
//
// Inside the water (the plane flying through) the march starts in the body:
// the stretch of water ahead of the eye is a dense medium (alpha from its
// length), over whatever surface lies past it.
//
// Fall space: x across the fall (centred), y up from the pool (0 at the
// foot), z out from the wall (0 at the wall face). The mesh is a box of
// `box_size` whose back face is `box_z0` out from the wall (negative: back in
// the rock, hidden, so the water can come over the wall top), so its centre is
// at (0, box_size.y/2, box_z0 + box_size.z/2) from the node's origin; the
// node's origin is the wall face at the foot.

uniform sampler2D opaque_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 box_size = vec3(42.0, 43.0, 16.0);
uniform float box_z0 = -6.0;
// The wall's top (m up from the foot): below it the water keeps `wall_gap`
// off the wall face; above it the water runs back over the top.
uniform float wall_top = 40.0;
uniform float wall_gap = 0.3;
// Half the width of the fall at the lip (m), the water's top over the lip (m
// up from the foot), the front of the falling water at the lip (m out from
// the wall).
uniform float half_width = 11.5;
// Half width and crown height above the pool of a passage behind the sheet.
uniform vec2 cave_opening = vec2(0.0);
uniform float lip_y = 41.2;
uniform float front_z = 4.0;
// How much wider each side is at the foot than at the lip (m).
uniform float spread : hint_range(0.0, 8.0) = 4.5;
// How far the sides wander in and out as the water falls (m).
uniform float edge_wobble : hint_range(0.0, 3.0) = 0.9;
// How uneven the lip is: the front bulges in tongues and the top dips (m).
uniform float lip_unevenness : hint_range(0.0, 2.0) = 1.0;
// The lip in channels: how much the water crosses the lip as a main chute and
// thinner threads beside it, with rock between (1), rather than one even sheet
// across the width (0: the old look; every other channel uniform then does
// nothing). Where the water is thin it is a veil that holes, frays and turns
// to spray as it falls; the thick parts stay heavy white columns to the foot.
uniform float channels : hint_range(0.0, 1.0) = 1.0;
// The main chute: its middle (-1..1 of half_width, from the left side to the
// right) and its half width (share of half_width).
uniform float chute_x : hint_range(-1.0, 1.0) = -0.22;
uniform float chute_width : hint_range(0.05, 1.0) = 0.32;
// The threads beside the chute: how thick the thickest is (0..1, the chute is
// 1), how far apart they are (m), and how many places along the lip have none.
uniform float threads : hint_range(0.0, 1.0) = 0.5;
uniform float thread_spacing : hint_range(1.0, 10.0) = 3.4;
uniform float thread_gaps : hint_range(0.0, 1.0) = 0.3;
// Which threads: any number gives another lip (a fall placed in the world sets
// its own).
uniform float lip_seed = 0.0;
// How fast thin water comes apart into spray as it falls (0 never: every
// thread reaches the foot).
uniform float veil_fade : hint_range(0.0, 3.0) = 1.3;
// How far (m) the water's top over the lip sits lower in the chute than over
// the threads (the rock edge is notched where the chute crosses it); the
// threads' tops round down toward their sides by most of that too.
uniform float lip_notch : hint_range(0.0, 4.0) = 1.6;
// How far the front leans out from the lip to the foot (m).
uniform float throw_out : hint_range(0.0, 8.0) = 3.0;
// How far the middle of the fall stands out past its sides at the lip (m): a
// rounded column, not a flat sheet. It flattens out toward the foot.
uniform float plume_round : hint_range(0.0, 6.0) = 2.2;
// Radius (m) of the curve where the water bends over the lip.
uniform float curve_radius : hint_range(0.5, 6.0) = 2.2;
// How deep the body is behind its front (m).
uniform float thickness : hint_range(0.5, 8.0) = 5.0;
// Surges: how wide a piece of a surge front is (m), how far apart the fronts
// come down (m), how far out a full surge bulges (m), and how far a front lags
// behind its leading points (in piece widths: the chevrons).
uniform float surge_width : hint_range(1.0, 12.0) = 6.0;
uniform float surge_spacing : hint_range(3.0, 30.0) = 11.0;
uniform float surge_bulge : hint_range(0.0, 3.0) = 1.4;
uniform float surge_chevron : hint_range(0.0, 3.0) = 0.8;
// The broad bulge and lag across the face (m).
uniform float veil_bulge : hint_range(0.0, 3.0) = 0.5;
// Packets on the surges: how far they stand out (m) and how wide one is (m).
uniform float clump_bulge : hint_range(0.0, 1.0) = 0.3;
uniform float packet_width : hint_range(0.5, 4.0) = 1.5;
// Metres per second the water falls at the lip.
uniform float fall_speed : hint_range(0.0, 30.0) = 11.0;
// How much faster it falls at the foot (pattern speed x (1 + fall_accel)).
uniform float fall_accel : hint_range(0.0, 4.0) = 1.6;
// How fast the shapes change as they fall.
uniform float churn_rate : hint_range(0.0, 3.0) = 0.9;
// How much the water comes apart toward the foot and the sides (short gaps).
uniform float breakup : hint_range(0.0, 1.0) = 0.35;
// How far (m) the sides fray in and out in lumps at the foot (less at the lip).
uniform float edge_break : hint_range(0.0, 4.0) = 1.4;
// Metres over the lip that the water stays smooth and glassy before it whitens.
uniform float lip_glass : hint_range(0.0, 8.0) = 3.0;
// Streaks along the fall and the aerated roughness, in the shading only.
uniform float streaks : hint_range(0.0, 1.0) = 0.5;
uniform float aeration : hint_range(0.0, 1.0) = 0.5;
// Height (m) of the churn mound at the foot.
uniform float churn_height : hint_range(0.0, 8.0) = 2.4;
// How far the churn mound pushes out past the front (m).
uniform float churn_reach : hint_range(0.0, 6.0) = 3.2;
// How many of the lobes thrown out of the churn fly (0 none, 1 every throw), and
// how fast they leave it upward (m/s; a lobe rises speed^2/20 m).
uniform float jets : hint_range(0.0, 1.0) = 0.8;
uniform float jet_speed : hint_range(0.0, 10.0) = 6.0;
// White to pale blue-grey: how far down the shading goes.
uniform float shade_range : hint_range(0.0, 1.0) = 0.85;
// How much the brightness flickers down the fall.
uniform float flicker : hint_range(0.0, 1.0) = 0.5;
// March: the shortest step (m) near the eye (grows past lod_distance; the
// steps are otherwise sized by the field), the most steps a ray takes.
uniform float step_len : hint_range(0.02, 1.0) = 0.1;
uniform float lod_distance = 35.0;
uniform int steps : hint_range(8, 128) = 64;
// Spray carried with the fall: a soft skin over the solid body that feathers
// its edges and fills between its lobes (0 none: the hard body alone), and
// how far out from the body it reaches at the foot (m; less toward the lip).
uniform float mist : hint_range(0.0, 2.0) = 0.55;
uniform float mist_reach : hint_range(0.2, 8.0) = 3.2;
// The cloud of spray thrown up at the foot (0 none), how high it stands
// against the fall (m) and how far out over the pool it rolls (m).
uniform float base_mist : hint_range(0.0, 3.0) = 1.3;
uniform float base_mist_height : hint_range(1.0, 30.0) = 19.0;
uniform float base_mist_reach : hint_range(1.0, 25.0) = 16.0;
// How far the cloud spreads past each side of the fall's foot (m).
uniform float base_mist_side : hint_range(1.0, 15.0) = 8.0;
// Inside the water: how opaque each metre of water ahead of the eye is.
uniform float inside_density : hint_range(0.1, 10.0) = 1.4;
// World direction toward the sun.
uniform vec3 sun_dir = vec3(0.3, 0.7, 0.65);
uniform vec3 white_color : source_color = vec3(0.98, 0.99, 1.0);
uniform vec3 shade_color : source_color = vec3(0.50, 0.63, 0.76);
// The smooth water over the lip, before it whitens.
uniform vec3 glass_color : source_color = vec3(0.17, 0.31, 0.38);
// How much further out the wall stands at the foot than at its top (m): a face
// that leans back (the flight's alcove). 0 a plumb wall (the study).
uniform float wall_lean = 0.0;
// The light: 0 the study's own (sun_dir, the tone white at full light); 1
// the world's (the flight: its key light, the sun or the moon, and its sky
// fill, from the shader globals celestial.gd publishes), so the fall follows
// the day and is dark at dusk and at night. The tone is the study's, taken
// as lit by the world's reference light (key REF_KEY, fill REF_FILL, near
// its hues REF_SUN_HUE, REF_FILL_HUE); the world's light now against that
// scales it. `world_gain` scales it all.
uniform float world_light = 0.0;
uniform float world_gain = 1.0;
global uniform vec3 zs_key_direction;
global uniform vec3 zs_key_irradiance;
global uniform vec3 zs_hemi_sky;
global uniform float zs_hemi_energy;

varying vec3 v_local;
varying vec3 v_cam;

// World direction toward the key light.
vec3 key_dir() {
	if (world_light > 0.5 && dot(zs_key_direction, zs_key_direction) > 1e-6) return normalize(zs_key_direction);
	return normalize(sun_dir);
}

// The key's irradiance and the fill's (zs_hemi_sky x zs_hemi_energy), luma,
// at the reference light, their hues there and how much of those hues the
// tone already holds (the rest of the light's colour shows on the water).
const float REF_KEY = 3.3;
const float REF_FILL = 0.146;
const vec3 REF_SUN_HUE = vec3(1.432, 0.927, 0.454);
const vec3 REF_FILL_HUE = vec3(0.801, 1.025, 1.336);
const float REF_HUE_HELD = 0.6;

// The world's key light and sky fill, each as a fraction of the reference's
// whole light (key and fill together: about 1 at the reference).
vec3 key_rel() {
	return zs_key_irradiance / mix(vec3(1.0), REF_SUN_HUE, REF_HUE_HELD) / (REF_KEY + REF_FILL);
}
vec3 fill_rel() {
	return zs_hemi_sky * zs_hemi_energy / mix(vec3(1.0), REF_FILL_HUE, REF_HUE_HELD) / (REF_KEY + REF_FILL);
}
// The world's light on the tone: the key's light (scattered through the
// water, so a face turned from it still takes most of it) more on the faces
// `sunk` (0..1) turned to it, and the fill. 1 in the study, whose light is in
// the tone.
vec3 world_lit(float sunk) {
	if (world_light < 0.5) return vec3(1.0);
	return (key_rel() * (0.55 + 0.65 * clamp(sunk, 0.0, 1.0)) + fill_rel()) * world_gain;
}

vec3 box_centre() {
	return vec3(0.0, box_size.y * 0.5, box_z0 + box_size.z * 0.5);
}

void vertex() {
	v_local = VERTEX + box_centre();
	v_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz + box_centre();
}

float h31(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1, 0, 0)), f.x),
			mix(h31(i + vec3(0, 1, 0)), h31(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h31(i + vec3(0, 0, 1)), h31(i + vec3(1, 0, 1)), f.x),
			mix(h31(i + vec3(0, 1, 1)), h31(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float h21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Cheaper value noise where a pattern needs only two dimensions, or one.
float vn2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float vn1(float x) {
	float i = floor(x);
	float f = fract(x);
	return mix(h21(vec2(i, 0.5)), h21(vec2(i + 1.0, 0.5)), f * f * (3.0 - 2.0 * f));
}

// Distance along the fall warped so patterns stretch (and speed up) toward
// the bottom.
float warp_by(float d, float a) {
	float k = a / max(front_z + lip_y, 1.0);
	return log(1.0 + k * d) / max(k, 0.0001);
}
float warp(float d) {
	float k = fall_accel / max(front_z + lip_y, 1.0);
	return log(1.0 + k * d) / max(k, 0.0001);
}

// The lip's unevenness at x: -0.5..0.5, fixed in place.
float lip_var(float x) {
	return 0.3 * sin(x * 0.31 + 1.7) + 0.14 * sin(x * 0.83 + 0.4) + 0.06 * sin(x * 2.1 + 2.2);
}

// The chute's broad weight at x (1 in its middle, falling off smoothly past
// its sides): what stands out as the rounded column and sits in the notch.
float chute_w(float x) {
	float u = (x - chute_x * half_width) / max(chute_width * half_width * 1.4, 0.3);
	return exp(-u * u);
}

// Below this the water of a channel is gone (its share of the chute's).
const float CH_THIN = 0.06;

// Channels across the lip (two at once): middles c, half widths w (lip
// metres), how thick at the lip a0 (the chute 1). Their thickness k down the
// fall is a0 less what has turned to spray (thin water goes first). Adds to
// the most water at xl now (m), to the spray of what has come apart (sp: it
// falls on a while in the channel's place, then thins out too), and to the
// distance (lip metres) inside the nearest channel's edge (ep, negative
// outside). The edge is where a channel is CH_THIN thick; one about gone has
// its edge pulled in past its middle, so it leaves no sliver.
void channels_at(float xl, float k, vec2 c, vec2 w, vec2 a0, inout float m, inout float sp, inout float ep) {
	vec2 a = a0 - k * veil_fade * (1.0 - a0);
	vec2 d = abs(xl - c);
	vec2 u = d / max(w, vec2(0.05));
	vec2 sh = max(1.0 - u * u, 0.0);
	vec2 ms = a * sh;
	m = max(m, max(ms.x, ms.y));
	// (The spray spreads wider than the thread was, and soft at its sides, or
	// a ray across it took too few steps in it and showed it in contours.)
	vec2 u2 = d / max(w * 2.5, vec2(0.5));
	vec2 sh2 = max(1.0 - u2 * u2, 0.0);
	vec2 sps = sh2 * sh2 * clamp(a0 - max(a, 0.0), 0.0, 1.0) * clamp(1.0 + a / 0.25, 0.0, 1.0);
	sp = max(sp, max(sps.x, sps.y));
	// (Once gone it drops well out of the distance, or rays through the spray
	// it left crept along at the shortest step.)
	vec2 we = w * sqrt(max(1.0 - CH_THIN / max(a, vec2(1e-3)), 0.0))
		- (1.0 - smoothstep(CH_THIN, CH_THIN + 0.08, a)) * (0.4 + 30.0 * max(CH_THIN - a, 0.0));
	vec2 es = we - d;
	ep = max(ep, max(es.x, es.y));
}

// The two thread places nearest xl along the lip (one place every
// thread_spacing): their threads' middles c, half widths w and thicknesses
// a0 at the lip (0: none there). A thread from any other place has its edge
// at least 0.35 spacings off.
void threads_near(float xl, out vec2 c, out vec2 w, out vec2 a0) {
	float S = thread_spacing;
	float fx = xl / S;
	float j = floor(fx);
	vec2 jj = vec2(j, fract(fx) < 0.5 ? j - 1.0 : j + 1.0);
	float sd = lip_seed * 7.13 + 0.5;
	// (One hash a place, split.)
	vec2 r1 = vec2(h21(vec2(jj.x, sd)), h21(vec2(jj.y, sd)));
	vec2 r2 = fract(r1 * 13.71);
	vec2 r3 = fract(r1 * 71.37);
	vec2 r4 = fract(r1 * 157.13);
	c = (jj + 0.5 + (r1 - 0.5) * 0.5) * S;
	w = S * (0.16 + 0.24 * r2);
	// Thinner away from the chute and toward the sides of the lip, none past
	// them, so the fall tapers out to its sides instead of ending in a wall.
	float cx = chute_x * half_width;
	vec2 env = (1.0 - smoothstep(vec2(half_width * 0.45), half_width - w * 0.5, abs(c)))
		* (1.0 - 0.55 * smoothstep(0.0, half_width * 0.9, abs(c - cx) - chute_width * half_width));
	// Where the threads are and how thick runs in stretches along the lip
	// (a few thick together, a run of thin ones, a bare stretch), not
	// thread by thread, so any seed gives a lip that reads.
	vec2 g = clamp(0.5 + 0.3 * sin(c * 0.23 + lip_seed * 1.7) + 0.2 * sin(c * 0.61 + lip_seed * 4.3) + 0.15 * (r4 - 0.5), 0.0, 1.0);
	a0 = threads * env * (0.35 + 0.65 * mix(r3, g, 0.6)) * smoothstep(thread_gaps - 0.1, thread_gaps + 0.1, g);
}

// How much water crosses the lip at x (0..1, the chute's middle 1): the
// profile at the lip alone, for the shape of the water's top.
float lip_mass(float x) {
	float m = 0.0;
	float sp = 0.0;
	float ep = -1e3;
	vec2 c, w, a0;
	threads_near(x, c, w, a0);
	channels_at(x, 0.0, c, w, a0, m, sp, ep);
	float u = (x - chute_x * half_width) / max(chute_width * half_width, 0.05);
	return max(m, 1.0 - u * u);
}
// The lip's profile at x, k down the fall: how much water (m, 0..1: 1 the
// chute's middle), the spray of thin water come apart (sp), and how far
// inside the water's side (e, m: negative outside, between channels). `hw` is the fall's
// half width here (it widens toward the foot: the channels spread with it),
// `e_sheet` the even sheet's own distance to its side, which channels < 1
// mixes back in. `u` the carried distance, so the channels sway with the water.
void lip_profile(float x, float k, float hw, float u, float e_sheet, out float m, out float sp, out float e) {
	float sc = hw / max(half_width, 0.1);
	float xl = x / sc;
	// The channels wander as they fall and the chute swells and narrows, more
	// toward the foot, as the water comes down in surges (carried with it).
	float wn = vn1(u * 0.045 + TIME * churn_rate * 0.05 + lip_seed * 2.3) - 0.5;
	// (And each part of the lip flutters on its own a little.)
	xl += edge_wobble * k * (1.6 * wn + 1.2 * (vn1(xl * 0.35 + u * 0.07 + lip_seed) - 0.5));
	sp = 0.0;
	float ep;
	float cb = 1.0 + (0.15 + 0.35 * k) * wn * 2.0;
	float cwid = max(chute_width * half_width * cb, 0.05);
	float dc = abs(xl - chute_x * half_width);
	float uc = dc / cwid;
	m = max(1.0 - uc * uc, 0.0);
	ep = cwid * 0.9695 - dc;
	// Threads: the two places nearest (any further thread's edge is at least
	// 0.35 spacings off, so the distance is kept to that). Well inside the
	// chute they add nothing (it is thicker than any thread, and the distance
	// kept is the chute's, short of the true one), so they are not worked out.
	if (uc > 0.6) {
		vec2 c, w, a0;
		threads_near(xl, c, w, a0);
		channels_at(xl, k, c, w, a0, m, sp, ep);
		ep = max(ep, -0.35 * thread_spacing);
	}
	// The even sheet, mixed back in as channels goes to 0.
	float as0 = 1.0 - channels;
	float as = as0 - k * veil_fade * (1.0 - as0);
	float cl = clamp(e_sheet, 0.0, 1.0);
	m = max(m, as * cl);
	float es = e_sheet - 30.0 * (1.0 - smoothstep(CH_THIN, CH_THIN + 0.1, as));
	e = max(ep * sc, es);
}

// The water's own frame at a point: s metres along the flow from where it
// leaves the wall, q metres out from the front surface (0 on it, negative
// inside), k how far down the fall (0 at the lip, 1 at the foot). `cs` the
// chute's weight there (chute_w), `drop` how far (m) the top over the lip is
// let down there (the threads' tops are rounded: lower toward their sides).
// Horizontal over the lip, a quarter circle, then down, leaning out.
void flow(vec3 P, float lv, float cs, float drop, out float s, out float q, out float k) {
	// Uneven only outward and upward, so the lip's rock never shows.
	float xr = clamp(P.x / max(half_width, 0.1), -1.0, 1.0);
	// The column stands out most where the chute is.
	float rnd = plume_round * mix(1.0 - xr * xr, cs, channels);
	float fz = front_z + (lv + 0.5) * lip_unevenness * 0.8 + rnd;
	// The top sits lower in the chute's notch.
	float ly = lip_y + (lv + 0.5) * lip_unevenness * 0.5 - channels * lip_notch * cs;
	float yc = ly - curve_radius;
	float zc = fz - curve_radius;
	k = 0.0;
	if (P.y <= yc) {
		float d = yc - P.y;
		k = clamp(d / max(yc, 1.0), 0.0, 1.0);
		s = curve_radius * 1.5707963 + d;
		q = P.z - fz - throw_out * (1.0 - (1.0 - k) * (1.0 - k)) + rnd * k * k;
	} else if (P.z <= zc) {
		s = P.z - zc;
		q = P.y - ly + drop;
	} else {
		vec2 d = vec2(P.z - zc, P.y - yc);
		q = length(d) - curve_radius + drop * smoothstep(yc, ly, P.y);
		s = curve_radius * (1.5707963 - atan(d.y, d.x));
	}
}

// One layer of surges: fronts of denser water across the fall, one every
// `per` metres of the carried distance `u`. A front is not straight: it lags
// behind in broad curves and leads in sharp points (chevrons pointing down).
// Along a front the surge comes in pieces about `w` wide, each with soft
// shoulders. Behind its head a surge trails a tail that thins upward; below
// the head the face drops back. Each piece is born and dies somewhere along
// the fall (`s`). 0..1; `head` is how much of that is the head.
float surge_layer(float x, float u, float s, float w, float per, float seed, out float head) {
	float Ev = TIME * churn_rate;
	float ln = vn2(vec2(x * 0.55 / w + seed, Ev * 0.06 + seed * 0.3));
	float pn = vn2(vec2(x * 1.3 / w + seed * 2.0, Ev * 0.08 + seed + 1.0));
	float lag = surge_chevron * w * (abs(2.0 * ln - 1.0) + 0.7 * (1.0 - pn))
		+ 0.9 * vn2(vec2(x * 1.1 + seed, Ev * 0.25 + 2.0));
	float y = (u + lag) / per + seed * 0.37;
	float cyc = floor(y);
	float ph = fract(y);
	// The pieces along this front.
	float an = vn1(x / w + cyc * 13.71 + seed * 5.0);
	float amp = smoothstep(0.3, 0.6, an) * smoothstep(0.2, 0.55, pn);
	// Born at s0, gone by s0 + len (the pieces of a front differ a little).
	float bn = vn1(x * 0.06 + cyc * 5.1 + seed * 3.0 + 40.0);
	float s0 = bn * 40.0 - 16.0;
	float len = 18.0 + 24.0 * h31(vec3(cyc, seed, 4.0));
	float life = smoothstep(s0, s0 + 4.0, s) * (1.0 - smoothstep(s0 + len - 6.0, s0 + len, s));
	// No ledge under a head: the face falls away below it over a long run.
	float along = smoothstep(0.0, 0.7, ph);
	float hd = 1.0 - smoothstep(0.6, 1.0, ph);
	float g = amp * life;
	head = g * smoothstep(0.4, 0.7, ph) * hd;
	return g * along * sqrt(along) * hd;
}

// How far the front stands out (m) at a point of the fall: surges, veils,
// clumps and gaps. `sh` the surge heads (0..1), `gp` the gaps (0..1), `dens`
// how much surge water is there (0 between surges).
float body_h(float x, float s, float sw, float k, float e, float q, float m, bool full, out float sh, out float gp, out float dens) {
	float T = TIME * fall_speed;
	float Ev = TIME * churn_rate;
	float u = sw - T;
	// Lanes wander, so they do not run in straight columns.
	float xw = x + 2.4 * (vn2(vec2(x * 0.09, u * 0.03 + Ev * 0.05)) - 0.5);
	float h1, h2;
	// Surges stretch less toward the foot than the rest (they stay pulses).
	float ss = s < 0.0 ? s : warp_by(s, fall_accel * 0.35);
	float Ts = T * (1.0 + fall_accel * 0.2);
	float l1 = surge_layer(xw, ss - Ts, s, surge_width, surge_spacing, 0.0, h1);
	// A second, faster layer of narrower surges overtakes the first.
	float l2 = surge_layer(xw + 1.9, ss - Ts * 1.25, s, surge_width * 0.7, surge_spacing * 0.75, 13.0, h2);
	sh = max(h1, h2 * 0.8);
	dens = clamp(l1 + 0.75 * l2, 0.0, 1.0);
	// Broad veils: the face bulges and lags as a whole.
	float veil = vn2(vec2(x * 0.1 + 5.0, (ss - Ts * 0.9) * 0.075 + Ev * 0.05)) - 0.5;
	// Smooth over the lip; the forms grow in over the first metres.
	float grow = smoothstep(0.5, lip_glass + 4.0, s);
	gp = 0.0;
	float hc = grow * (surge_bulge * (l1 + 0.75 * l2) + veil_bulge * veil * 2.0);
	// The most the clumps add; well clear of that, they need no working out.
	float clmax = grow * clump_bulge * 2.0;
	if (!full || hc + clmax - q < -0.3) {
		return hc + (full ? clmax : 0.0);
	}
	// Packets: small surges a metre or so wide, falling faster than the big
	// ones, each with a sharp underside and a short tail (not round lumps).
	float h3;
	float l3 = surge_layer(xw + 7.3, ss - Ts * 1.45, s, packet_width, packet_width * 3.0, 29.0, h3);
	sh = max(sh, h3 * 0.7);
	float cl = l3 * 1.6 + (vn2(vec2(xw * 1.7 + 8.0, (ss - Ts * 1.15) * 0.7 + Ev * 0.4)) - 0.5) * 0.5;
	// Short gaps, mostly low and by the sides, and in thin water (the veils of
	// the channels' threads and edges) all the way: there they go through.
	float thin = channels * (1.0 - clamp(m, 0.0, 1.0));
	float gw = max(breakup * max(smoothstep(0.3, 1.0, k), 1.0 - smoothstep(0.0, 4.0, e)), thin * smoothstep(0.0, 6.0, s));
	if (gw > 0.02) {
		float gn = vnoise(vec3(xw * 0.55 + 9.0, (ss - Ts * 1.15) * 0.3, Ev * 0.35 + 4.0)) * 0.75
			+ vn2(vec2(x * 2.1, (ss - Ts * 1.2) * 1.1 + Ev * 0.5)) * 0.25;
		gp = smoothstep(0.6, 0.85, gn) * gw;
	}
	return hc + grow * clump_bulge * cl * (0.6 + 0.4 * (l1 + l2)) - gp * (0.9 + 1.8 * thin);
}

// Lobes of water thrown from the impact: one per cell along the foot, each
// a short streak flying a ballistic arc out and up, thinning as it goes,
// then launched again (a cell sits some throws out). A point looks at its
// own cell and the nearer neighbour. Positive inside one.
float jet_field(vec3 P, float zf) {
	float best = -10.0;
	float cwid = 1.0;
	float fx = P.x / cwid;
	float ci = floor(fx);
	float side = fx - ci < 0.5 ? -1.0 : 1.0;
	for (int o = 0; o < 2; o++) {
		float c = ci + float(o) * side;
		float r0 = h31(vec3(c, 3.1, 7.7));
		float vy0 = jet_speed * (0.65 + 0.35 * r0);
		float per = 2.0 * vy0 / 9.8 + 0.1;
		float tt = TIME / per + r0 * 7.0;
		float cyc = floor(tt);
		float r2 = h31(vec3(c, cyc, 1.3));
		float r3 = fract(r2 * 7.31 + r0 * 3.7);
		if (r3 > jets) continue;
		float age = fract(tt) * per;
		float vy = vy0 * (0.75 + 0.5 * r2);
		vec3 o0 = vec3((c + 0.15 + 0.7 * r2) * cwid, churn_height * 0.6, zf - 0.4 + 1.2 * r3);
		vec3 v0 = vec3((r3 - 0.5) * 0.7, vy, 1.2 + 2.8 * fract(r2 * 3.17));
		vec3 pos = o0 + v0 * age - vec3(0.0, 4.9 * age * age, 0.0);
		vec3 vel = v0 - vec3(0.0, 9.8 * age, 0.0);
		vec3 pa = P - pos + vel * 0.2;
		vec3 ba = vel * 0.2;
		float hh = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-4), 0.0, 1.0);
		float life = age / per;
		float rad = (0.11 + 0.1 * r2) * (1.0 - 0.5 * life) * smoothstep(0.0, 0.08, life) * (0.45 + 0.55 * hh);
		best = max(best, rad - length(pa - ba * hh));
	}
	// Ragged, not round.
	if (best > -0.2) {
		best += (vnoise(P * 6.0 + vec3(0.0, -TIME * 7.0, TIME * 2.0)) - 0.5) * 0.12;
	}
	return best;
}

// The most the front stands out past q = 0 (m).
float h_max() {
	return surge_bulge * 1.75 + veil_bulge + clump_bulge * 2.5 + 0.1;
}

// Positive inside the water; about the distance to the surface (it may
// overstate it a little on steep lumps). `full` adds what the shadow tap does
// without: the packets and the churn (whose envelope is not a solid: in the
// tap it drew a thin dark line on the fall along the envelope's top).
// `ex` how far inside the water's sides (m, negative between and past them).
float field_i(vec3 P, bool full, out vec4 info, out vec4 mq, out float ex) {
	info = vec4(0.0, 0.0, 0.0, 1.0);
	float ax = abs(P.x);
	float lv = lip_var(P.x);
	float s, q, k;
	float cs = chute_w(P.x);
	// Over the lip the top follows the rock: notched for the chute, rounded
	// over each thread (only worked out up there, where it shows).
	float drop = 0.0;
	if (channels > 0.0 && P.y > lip_y - curve_radius - lip_notch - 0.5) {
		drop = channels * lip_notch * 0.6 * (1.0 - smoothstep(0.0, 0.45, lip_mass(P.x)));
	}
	flow(P, lv, cs, drop, s, q, k);
	float sw = s < 0.0 ? s : warp(s);
	float T = TIME * fall_speed;
	float Ev = TIME * churn_rate;
	float u = sw - T;

	// The sides: width grows toward the foot and wanders as the water falls,
	// and frays in lumps, more toward the foot (only worked out near a side).
	float side = P.x < 0.0 ? 0.0 : 17.0;
	float hw = half_width + spread * pow(k, 1.4);
	float hw0 = hw;
	float fr = edge_break * (0.2 + 0.8 * k) * smoothstep(0.0, 4.0, s);
	if (ax > half_width - edge_wobble * 1.3 - fr - 0.5) {
		hw += (vnoise(vec3(side, u * 0.16, Ev * 0.3)) - 0.5) * 2.0 * edge_wobble * (0.3 + k);
		float fn = vnoise(vec3(P.x * 0.55 + side, u * 0.2, q * 0.6 + Ev * 0.5));
		hw += (fn - 0.5) * 2.0 * fr;
	}
	float e = hw - ax;
	// The channels: how much water (m, 1 the chute's middle, and m0 at the
	// lip), and its sides, between the channels too, frayed like the outer ones.
	float m = 1.0;
	float sp = 0.0;
	// (Not worked out well in front of the water or behind it, where the
	// front or the back is nearer than any side, unless the churn is there.)
	float hm = h_max();
	if (channels > 0.0 && ((q < hm + 2.0 && q > -thickness - 1.0) || P.y < churn_height * 1.9 + 3.0)) {
		float ep;
		lip_profile(P.x, k, hw0, u, e, m, sp, ep);
		if (abs(ep) < fr + 1.5) {
			ep += (vn1(P.x * 0.55 + q * 0.4 + u * 0.2 + Ev * 0.5 + 3.0) - 0.5) * 2.0 * (fr * 0.6 + 0.3);
		}
		// (Kept short of the true distance: the sway, the flutter and the
		// fray tilt it, and a ray stepping by it overshot thin threads seen
		// from the side, which then showed in terraces.)
		e = min(e, ep * 0.6);
	}
	// Thin water is a thin veil, back to front.
	float thk = thickness * mix(1.0, clamp(m * 1.6, 0.06, 1.0), channels);

	// For the spray: how far inside a smooth sheath round the body (m, negative
	// outside it), and how far down the fall.
	// (Over the face it is thinner than at the sides: the water shows through.)
	// Behind the body it ends too, so the space behind the fall is clear.
	mq = vec4(min(min((hm * 0.6 - q) * 1.8, e + 0.3), q + thickness + 0.5), k, 0.0, m);
	// Where thin water has come apart, its spray falls on in its place.
	if (sp > 0.0) {
		float vb = clamp(1.0 + min((hm * 0.6 - q) * 1.2, q + thk + 1.5) * 0.5, 0.0, 1.0);
		mq.z = sp * vb * smoothstep(0.03, 0.2, k);
	}
	float v;
	if (q > hm) {
		// In the air in front of the water. (Biased, so the march steps into
		// the band the front can be in instead of creeping up to its edge.)
		v = hm - q - 0.4;
	} else if (q < -2.5) {
		// Deep in the body.
		v = 2.0;
	} else {
		float sh, gp, dn;
		float hb = body_h(P.x, s, sw, k, e, q, m, full, sh, gp, dn);
		v = hb - q;
		info = vec4(hb, sh, gp, dn);
	}
	v = min(v, e + 0.2);
	v = min(v, thk + q);
	// Off the wall face below its top; over the top the water comes from
	// behind (the river above).
	v = min(v, P.z - (P.y > wall_top ? box_z0 - 50.0 : wall_gap + wall_lean * (1.0 - clamp(P.y / max(wall_top, 1.0), 0.0, 1.0))));
	v = min(v, P.y + 0.05);

	// The churn at the foot: a low, wide body of water exploding on impact.
	// A core that keeps re-forming, a broken top of crisp pieces rising and
	// pushed out, and lobes thrown out and up that fall back.
	if (full && P.y < churn_height * 1.9 + 3.0) {
		float zf = front_z + (lv + 0.5) * lip_unevenness * 0.8 + throw_out;
		// Out from the impact (0 a little behind the front, 1 the outer edge);
		// the edge wanders, so it does not meet the pool in a line.
		float ro = (P.z - zf + 1.2) / max(churn_reach + 1.2, 0.1);
		ro += 0.12 * sin(P.x * 1.3 + TIME * 1.9) + 0.08 * sin(P.x * 3.7 - TIME * 2.6);
		float cw = clamp(e + 1.0, 0.0, 1.0);
		float rr = clamp(ro, 0.0, 1.0);
		float hmd = churn_height * cw * (1.0 - rr) * (1.0 - rr) * mix(1.0, 0.3 + 0.7 * clamp(m, 0.0, 1.0), channels);
		float top = hmd * 1.55 + 0.05;
		float mv = min((ro + 0.2) * 2.0, (1.05 - ro) * 2.0);
		if (P.y > top || mv < v) {
			// Kept clear of zero: the envelope's top is not a surface, and a
			// ray skimming it at tiny steps ran out of them (a dotted dark
			// line on the fall along the top of the churn).
			mv = min(mv, (top - P.y) * 0.6 - 0.2);
		} else {
			// Pieces rising fast at the impact, pushed out as they go.
			// Ridged, so the pieces are thin sheets and crests, not lumps.
			vec3 cp = vec3(P.x * 1.5, P.y * 0.85 - TIME * 3.2, P.z * 1.5 - TIME * 1.8);
			float c1 = vnoise(cp);
			float c2 = vnoise(cp * 2.3 + vec3(3.0, -TIME * 2.0, 1.0));
			float n = (1.0 - abs(c1 * 2.0 - 1.0)) * 0.65 + c2 * 0.35;
			// The core is solid to about half the height; above it the noise
			// has to clear a bar that rises, so the top comes apart in pieces.
			float h01 = clamp((P.y - hmd * 0.45) / max(hmd * 1.1, 0.05), 0.0, 1.0);
			float pv = (n - (0.42 + 0.4 * h01)) * 0.7;
			mv = min(mv, max(pv, (hmd * (0.35 + 0.3 * c1) - P.y) * 0.6));
			mv = min(mv, (top - P.y) * 0.6);
		}
		v = max(v, mv);
		// Lobes thrown out and up from the impact, falling back.
		// (Not in the shadow taps: too small to matter there.)
		float jtop = churn_height * 0.6 + jet_speed * jet_speed * 0.08 + 0.4;
		if (jets > 0.0 && P.y < jtop && ro > -0.3 && ro < 1.4 && cw > 0.1 && v < 0.0) {
			float jf = jet_field(P, zf);
			v = max(v, min(jf, cw - 0.1));
		}
	}
	ex = e;
	return v;
}

float field(vec3 P, bool full) {
	vec4 info;
	vec4 mq;
	float ex;
	return field_i(P, full, info, mq, ex);
}

// Spray: its density (per metre) at a point. A soft skin round the body, in
// billows falling slower than the water, thicker toward the foot; and a
// cloud thrown up at the foot, rolling up and out over the pool, round and
// heaviest under the chute; and the spray of thin water that came apart
// (mq.z). `coarse` the longest step (m) where the cloud is, so the march does
// not step over it (0 elsewhere).
float mist_at(vec3 P, vec4 mq, out float coarse, out float tone) {
	coarse = 0.0;
	tone = 0.1;
	float reach = mist_reach * (0.12 + 0.88 * mq.y);
	// None over the lip and the water above it: the spray comes off the fall.
	float band = mist > 0.0 ? clamp(1.0 + mq.x / reach, 0.0, 1.0) * smoothstep(0.02, 0.2, mq.y) : 0.0;
	float zf = front_z + throw_out;
	float bx = clamp((half_width + spread + base_mist_side - abs(P.x)) / (base_mist_side + 1.0), 0.0, 1.0);
	// With channels, where the water lands: a dome under the chute, and a low
	// thin blanket under the threads beside it. It stands as high and rolls as
	// far out as there is water above it, so it is round, not a box.
	float hwf = half_width + spread;
	float cu = (P.x - chute_x * hwf) / (chute_width * hwf + base_mist_side * 0.55);
	float wx = max(1.0 - cu * cu, threads * 0.45 * clamp((hwf + base_mist_side * 0.3 - abs(P.x)) / (base_mist_side * 0.3 + 1.0), 0.0, 1.0));
	wx = clamp(wx, 0.0, 1.0);
	float rs = mix(1.0, 0.35 + 0.65 * sqrt(wx), channels);
	float bz = 1.0 - smoothstep(0.0, base_mist_reach * rs, P.z - zf - churn_reach * 0.5);
	// None behind the fall: the space between it and the wall stays clear.
	float bback = smoothstep(zf - thickness - 0.5, zf - thickness + 2.0, P.z);
	float bh = base_mist_height * (0.3 + 0.7 * bz) * rs;
	float by = 1.0 - clamp(P.y / max(bh, 0.1), 0.0, 1.0);
	float base = base_mist > 0.0 ? by * by * bz * bz * mix(bx, wx, channels) * bback : 0.0;
	// Short steps anywhere in the cloud's box (not only where it is thick, or
	// its thin rim shows the steps as rings).
	// (With channels the box follows the dome: as high and as far out as the
	// cloud can be over this x, and only where there is cloud across.)
	bool inb = base_mist > 0.0 && P.y < base_mist_height * rs + 0.8 && abs(P.x) < half_width + spread + base_mist_side + 0.8
		&& P.z < zf + churn_reach * 0.5 + base_mist_reach * rs + 0.8 && (channels < 1.0 || wx > 0.0);
	// (Longer where it is only the thin blanket under the threads.)
	coarse = inb ? 0.8 / mix(1.0, max(sqrt(wx), 0.5), channels) : 0.0;
	if (band <= 0.0 && base <= 0.0 && mq.z <= 0.0) return 0.0;
	float n2 = vnoise(vec3(P.x * 0.8 + 5.0, P.y * 0.55 + TIME * fall_speed * 0.22, P.z * 0.8));
	float d = 0.0;
	if (band > 0.0) {
		float n1 = vnoise(vec3(P.x * 0.3, P.y * 0.2 + TIME * fall_speed * 0.11, P.z * 0.3 + TIME * 0.1));
		// (Thinner round the threads than round the chute. Not narrower: a
		// narrow skin showed the steps through it in contours.)
		float sk = mix(1.0, 0.12 + 0.88 * chute_w(P.x), channels);
		d += mist * band * band * smoothstep(0.3, 0.7, n1 * 0.65 + n2 * 0.35) * 1.2 * sk;
	}
	if (mq.z > 0.0) {
		// Finer and streakier than the skin: the veil's water falling apart.
		float n4 = vn2(vec2(P.x * 0.9 + P.z * 0.5, P.y * 0.3 + TIME * fall_speed * 0.15));
		d += mist * mq.z * smoothstep(0.3, 0.7, n4 * 0.6 + n2 * 0.4) * 1.5;
	}
	if (base > 0.0) {
		// Big separate billows, not an even fog.
		float n3 = vnoise(vec3(P.x * 0.15, P.y * 0.2 - TIME * 0.6, P.z * 0.15 - TIME * 0.9));
		float bn = n3 * 0.75 + n2 * 0.25;
		float bd = base_mist * base * smoothstep(0.42, 0.72, bn) * 1.8;
		// Shaded like a cloud: the hearts of the billows and its low parts
		// are in shadow, their tops and edges white.
		float bt = 0.12 + 0.5 * smoothstep(0.6, 0.9, bn) + 0.25 * by * by;
		tone = (tone * d + bt * bd) / max(d + bd, 1e-4);
		d += bd;
	}
	return d;
}

// The surface's fine relief, for the shading only: streaks along the fall
// (varied width, uneven spacing, short, carried down and changing) and the
// rough, aerated grain. `xw` is x with the streaks' uneven spacing in it
// (streak_x). The height (about 0..1) bends the light; `tex` is the middle
// streaks (x), the middle and fine ones faded with distance (y) and the
// grain (z), for the tone.
float streak_x(float x, float sw) {
	return x + 0.9 * vn2(vec2(x * 0.35, (sw - TIME * fall_speed) * 0.05 + TIME * churn_rate * 0.1));
}

float detail(float xw, float x, float sw, float q, float dist, out vec3 tex) {
	float T = TIME * fall_speed;
	float Ev = TIME * churn_rate;
	float b = vn2(vec2(xw * 4.3 + 3.0, (sw - T * 1.15) * 0.85 + Ev * 0.6));
	float f = vn2(vec2(xw * 11.0 + 5.0, (sw - T * 1.2) * 2.0 + Ev * 1.0));
	float c = vn2(vec2(xw * 15.0 + 7.0, (sw - T * 1.3) * 2.6 + Ev * 1.5 + q * 3.0));
	// Far off the fine parts fade to their mean (no shimmer, no hatching).
	float wf = 1.0 - smoothstep(12.0, 30.0, dist);
	float wb = 1.0 - smoothstep(25.0, 60.0, dist);
	tex.x = b;
	f = mix(0.5, f, wf);
	c = mix(0.5, c, wf);
	b = mix(0.5, b, wb);
	tex.yz = vec2(b * 0.5 + f * 0.5, c);
	// The relief that bends the light is the fine part only (the broad
	// streaks are tone): no drapes.
	return (b * 0.4 + f * 0.6) * streaks * 0.6 + c * aeration * 0.5;
}

float ign(vec2 p) {
	return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
}

// Where a ray (in fall space) is inside box [lo, hi]: (t0, t1), t1 < t0 if never.
vec2 slab(vec3 ro, vec3 inv, vec3 lo, vec3 hi) {
	vec3 ta = (lo - ro) * inv;
	vec3 tb = (hi - ro) * inv;
	vec3 tmn = min(ta, tb);
	vec3 tmx = max(ta, tb);
	return vec2(max(max(tmn.x, tmn.y), max(tmn.z, 0.0)), min(min(tmx.x, tmx.y), tmx.z));
}

void fragment() {
	vec3 ro = v_cam;
	vec3 rd = normalize(v_local - v_cam);
	vec3 inv = 1.0 / (rd + vec3(1e-6));
	float hx = box_size.x * 0.5;
	// Two tighter boxes the water can be in: the falling column, and the
	// churn at the foot. March only their hull along the ray.
	float mr = mist > 0.0 ? mist_reach : 0.0;
	float colw = half_width + spread + edge_wobble * 1.3 + edge_break + 0.5 + mr;
	float colz = front_z + lip_unevenness * 0.8 + throw_out + plume_round + h_max() + 0.2 + mr;
	float topy = lip_y + lip_unevenness * 0.5 + h_max() + 0.2;
	vec2 ia = slab(ro, inv, vec3(-colw, 0.0, wall_gap), vec3(colw, topy, colz));
	vec2 ic = slab(ro, inv, vec3(-colw, wall_top - 0.5, box_z0), vec3(colw, topy, colz));
	float chw = half_width + spread + edge_wobble * 1.3 + 1.0;
	float chz = front_z + lip_unevenness * 0.8 + throw_out + churn_reach + 0.6;
	float chy = churn_height * 1.9 + 3.0;
	// Below this the churn's pieces and the thrown lobes can be.
	float jtop = max(churn_height * 1.6, churn_height * 0.6 + jet_speed * jet_speed * 0.08 + 0.4);
	vec2 ib = slab(ro, inv, vec3(-chw, 0.0, wall_gap), vec3(chw, chy, chz));
	vec2 ab = slab(ro, inv, vec3(-hx, 0.0, box_z0), vec3(hx, box_size.y, box_z0 + box_size.z));
	float t0 = 1e9;
	float t1 = -1.0;
	if (ia.y > ia.x) { t0 = ia.x; t1 = ia.y; }
	if (ib.y > ib.x) { t0 = min(t0, ib.x); t1 = max(t1, ib.y); }
	if (ic.y > ic.x) { t0 = min(t0, ic.x); t1 = max(t1, ic.y); }
	if (base_mist > 0.0) {
		vec2 im = slab(ro, inv, vec3(-(half_width + spread + base_mist_side), 0.0, wall_gap),
			vec3(half_width + spread + base_mist_side, base_mist_height, front_z + throw_out + churn_reach * 0.5 + base_mist_reach));
		if (im.y > im.x) { t0 = min(t0, im.x); t1 = max(t1, im.y); }
	}
	t0 = max(t0, ab.x);
	t1 = min(t1, ab.y);
	if (t1 <= t0) discard;

	// Custom DEPTH is only known after the march. Skip the whole ray when
	// opaque rock is in front of even the nearest possible spray. Leave
	// two metres of slack at edges and keep the full march from inside.
	float depth = textureLod(opaque_depth, SCREEN_UV, 0.0).r;
	if (t0 > 0.0 && depth > 0.0) {
		vec4 solid = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
		vec4 entry = VIEW_MATRIX * (MODEL_MATRIX * vec4(ro + rd * t0 - box_centre(), 1.0));
		if (solid.w > 0.0 && entry.z < solid.z / solid.w - 2.0) discard;
	}

	// Inside the water: the stretch ahead of the eye is a dense medium.
	float inside = 0.0;
	float lin = 0.0;
	if (t0 <= 0.0 && field(ro, true) > 0.0) {
		float ti = 0.0;
		float tl = 0.0;
		bool out_w = false;
		for (int i = 0; i < 24; i++) {
			tl = ti;
			ti += 0.25;
			if (ti >= t1) break;
			if (field(ro + rd * ti, true) <= 0.0) {
				out_w = true;
				break;
			}
		}
		// Settle on the way out, so the length (and the alpha) is smooth.
		if (out_w) {
			for (int j = 0; j < 5; j++) {
				float tm = 0.5 * (tl + ti);
				if (field(ro + rd * tm, true) > 0.0) tl = tm; else ti = tm;
			}
		}
		lin = ti;
		inside = 1.0 - exp(-lin * inside_density);
		t0 = ti;
	}

	// Step by the field (about a distance), never shorter than the footprint
	// step, and in the churn (thin pieces, not a distance) never longer than
	// a short fixed one.
	float smin = step_len * max(1.0, t0 / max(lod_distance, 1.0));
	// (With spray on, the start is spread over a spray step, or its coarse
	// steps show as bands along the box the march enters by.)
	bool do_mist = mist > 0.0 || base_mist > 0.0;
	float t = t0 + (do_mist ? max(smin, 0.8) : smin) * ign(FRAGCOORD.xy);
	float tp = t0;
	bool hit = false;
	// The spray passed through on the way: its optical depth, and where it began.
	float macc = 0.0;
	float mtone = 0.0;
	float tmist = -1.0;
	for (int i = 0; i < 128; i++) {
		if (i >= steps || t > t1 || macc > 5.0) break;
		vec3 ps = ro + rd * t;
		vec4 inf;
		vec4 mq;
		float ex;
		float v = field_i(ps, true, inf, mq, ex);
		if (v > 0.0) {
			hit = true;
			break;
		}
		float lo = step_len * max(1.0, t / max(lod_distance, 1.0));
		float st = max(-v * 0.8, lo);

		// (Only over the churn itself: the spray's cloud runs far out past it.)
		// (Not between the channels, where no churn stands: no water above.)
		if (ps.y < jtop && ps.z < chz + 0.5 && abs(ps.x) < chw && ex > -1.5) {
			st = min(st, max(lo * 2.0, v < -0.4 ? 0.3 : 0.2));
			// Near a churn piece: look between the last two samples, so thin
			// pieces at grazing angles are not stepped over.
			if (v > -0.15 && ps.y < churn_height * 1.6 && i > 0) {
				float h = (t - tp) / 3.0;
				for (int j = 1; j < 3; j++) {
					float tm = tp + h * float(j);
					if (field(ro + rd * tm, true) > 0.0) {
						t = tm;
						hit = true;
						break;
					}
				}
				if (hit) break;
			}
		}
		// The spray over this step (after the step is settled).
		if (do_mist) {
			float coarse;
			float tn;
			float md = mist_at(ps, mq, coarse, tn);
			if (coarse > 0.0) st = min(st, coarse);
			// (Through the skin the steps lengthen gradually above the cloud's
			// box: cut off at its top, the long steps above took a different
			// share of the skin than the short ones in it, a line across the
			// fall there.)
			else if (mq.z > 0.0 || mq.x > -mist_reach * (0.12 + 0.88 * mq.y)) st = min(st, 0.8 + 0.3 * max(ps.y - base_mist_height, 0.0));
			if (md > 0.0) {
				if (tmist < 0.0) tmist = t;
				// What is nearer the eye counts for more of the colour.
				float w = md * min(st, t1 - t);
				mtone += tn * w * exp(-macc);
				macc += w;
			}
		}
		tp = t;
		t += st;
	}
	float am = 1.0 - exp(-macc);
	if (!hit && inside <= 0.0 && am < 0.01) discard;

	vec3 col = white_color;
	float tw = (!hit && inside <= 0.0) ? max(tmist, 0.0) : lin;
	if (hit) {
		// Settle on the surface between the last miss and the first hit.
		for (int j = 0; j < 2; j++) {
			float tm = 0.5 * (tp + t);
			if (field(ro + rd * tm, true) > 0.0) t = tm; else tp = tm;
		}
		vec3 p = ro + rd * t;
		tw = t;

		// Normal from the field's gradient (the big forms).
		float ge = 0.1;
		vec4 info;
		vec4 mq0;
		float ex0;
		float v0 = field_i(p, true, info, mq0, ex0);
		vec3 g = vec3(field(p + vec3(ge, 0, 0), true) - v0, field(p + vec3(0, ge, 0), true) - v0, field(p + vec3(0, 0, ge), true) - v0);
		vec3 n = -normalize(g + vec3(1e-5));

		float s, q, k;
		flow(p, lip_var(p.x), chute_w(p.x), 0.0, s, q, k);
		float sw = s < 0.0 ? s : warp(s);
		float hb = info.x;
		float sh = info.y;
		float gp = info.z;
		float dens = info.w;

		// The fine relief bends the normal: across the fall and down the flow.
		// Around the body: across the front, then back along a flank (so the
		// flanks are streaked down the fall too, not across).
		float xd = p.x + sign(p.x) * max(-q, 0.0) * smoothstep(half_width - 4.0, half_width, abs(p.x));
		vec3 tx0, tx1;
		float xw = streak_x(xd, sw);
		float d0 = detail(xw, xd, sw, q, t, tx0);
		// The streak tone: broad streaks and the middle ones, at any distance.
		float st0 = vn2(vec2(xw * 1.7, (sw - TIME * fall_speed * 1.1) * 0.38 + TIME * churn_rate * 0.3)) * 0.6 + tx0.x * 0.4;
		float fs0 = tx0.y;
		float ae0 = tx0.z;
		float dd = 0.06;
		float dx = detail(xw + dd, xd + dd, sw, q, t, tx1) - d0;
		float ds = detail(xw, xd, sw + dd, q, t, tx1) - d0;
		vec3 tf = cross(vec3(1.0, 0.0, 0.0), n);
		tf = dot(tf, tf) < 0.01 ? vec3(0.0, -1.0, 0.0) : normalize(tf);
		vec3 tx = cross(n, tf);
		// Less on the churn (its own shape carries it) and over the glassy lip.
		float churn_w = max(smoothstep(0.1, 0.6, q - hb) * (1.0 - smoothstep(churn_height * 0.6, churn_height * 1.3, p.y)),
			1.0 - smoothstep(0.1, 0.6, p.y));
		float glass = 1.0 - smoothstep(lip_glass * 0.4, lip_glass + 1.5, s + (st0 - 0.5) * 3.0);
		float bend = 2.6 * (1.0 - churn_w) * (1.0 - 0.4 * glass);
		n = normalize(n - (tx * dx + tf * ds) / dd * bend * 0.12);

		vec3 nw = normalize(mat3(MODEL_MATRIX) * n);
		vec3 L = key_dir();
		vec3 Lf = normalize(transpose(mat3(MODEL_MATRIX)) * L);

		// Shadow: do the lobes and the lip's curve block the sun? One tap
		// of the coarse field.
		float occ = 0.0;
		vec3 so = p + n * 0.15;
		occ += 2.0 * smoothstep(-0.3, 0.3, field(so + Lf * 1.2, false));
		float sun = clamp(dot(nw, L) * 0.8 + 0.22, 0.0, 1.0) * (1.0 - 0.2 * occ);
		float sky = 0.5 + 0.5 * nw.y;
		float lit = clamp(sun * 0.8 + sky * 0.25, 0.0, 1.0);

		float T = TIME * fall_speed;
		float Ev = TIME * churn_rate;
		// Low, soft contrast: mostly the light on the big forms; darker only
		// in the gaps and deep between lobes; surge heads whiter; a broken
		// grain of aerated water; streaks a little lighter and darker.
		float fl = vnoise(vec3(p.x * 0.25, (sw - T * 1.2) * 0.12, Ev * 0.6));
		float shade = (1.0 - lit) * 1.0;
		// Between the lobes the water lies back and darker.
		shade += (1.0 - smoothstep(-0.2, surge_bulge * 0.8, hb)) * 0.12;
		shade += gp * 0.2 + clamp(-hb, 0.0, 1.5) * 0.12;
		// Between surges the water is thinner: a little darker, its streaks
		// show more. Surge heads are the whitest.
		shade += (1.0 - dens) * 0.16 - sh * 0.22;
		// Thin dark streaks of varied width, short and broken; broad streaks
		// only as a gentle tone.
		float far = smoothstep(15.0, 50.0, t);
		float dk = smoothstep(0.6, 0.72, mix(fs0, st0, far)) * mix(smoothstep(0.3, 0.6, st0), 1.0, far);
		shade += dk * streaks * (mix(0.38, 0.5, far) - 0.22 * dens) + (st0 - 0.5) * streaks * mix(0.25, 0.9, smoothstep(15.0, 60.0, t));
		float cr = 1.0 - abs(2.0 * ae0 - 1.0);
		shade += smoothstep(0.7, 0.85, ae0) * aeration * 0.13 - cr * cr * cr * aeration * 0.1;
		shade += (0.5 - fl) * flicker * 0.3;
		// Thin water (the threads, the chute's edges) is a veil: greyer, the
		// rock's shadow coming through it.
		shade += channels * (1.0 - clamp(mq0.w, 0.0, 1.0)) * 0.15;
		shade = max(shade, 0.0) * 0.9;
		// The churn: whiter than the fall, no fall streaks, shaded only by its
		// own shape; where it meets the pool it is the foam's white.
		float cs = (1.0 - lit) * 1.1 * smoothstep(0.1, 0.7, p.y);
		shade = mix(shade, cs, churn_w);
		shade = clamp(shade * shade_range, 0.0, 1.0);
		col = mix(white_color, shade_color, shade) * world_lit(sun * 0.8);

		// Over the lip: smooth, glassy water reflecting the sky, whitening as
		// it starts to fall.
		if (glass > 0.0) {
			vec3 vd = normalize(mat3(MODEL_MATRIX) * rd);
			vec3 rf = reflect(vd, nw);
			float fres = 0.15 + 0.85 * pow(1.0 - clamp(dot(-vd, nw), 0.0, 1.0), 4.0);
			vec3 skyc = mix(vec3(0.7, 0.8, 0.9), vec3(0.45, 0.62, 0.88), clamp(rf.y, 0.0, 1.0));
			vec3 spec = vec3(1.0);
			if (world_light > 0.5) {
				// The world's sky (its fill's colour) and its key light.
				skyc *= world_lit(1.0);
				spec = key_rel() * (REF_KEY + REF_FILL) / REF_KEY * world_gain;
			}
			vec3 gc = mix(glass_color * (0.75 + 0.35 * lit) * world_lit(sun * 0.8), skyc, fres) * (0.88 + 0.24 * st0);
			gc += spec * pow(clamp(dot(rf, L), 0.0, 1.0), 40.0) * 0.6;
			col = mix(col, gc, glass * (1.0 - churn_w));
		}
	}
	// The spray in front of it.
	float mt = macc > 0.0 ? mtone / max(1.0 - exp(-macc), 1e-3) : 0.1;
	// (Spray scatters: lit from all round, the key light half on.)
	vec3 mc = mix(white_color, shade_color, clamp(mt, 0.0, 0.6)) * world_lit(0.55);
	col = hit ? mix(col, mc, am) : mc;
	// The water between the eye and the surface, when the eye is in it, and
	// the front right at the eye when it is in the band at the front: there a
	// surface a hand's width away would fill the screen with one flat shade,
	// so close hits fade into the whiteout by their distance.
	float es, eq, ek;
	flow(ro, lip_var(ro.x), chute_w(ro.x), 0.0, es, eq, ek);
	float eband = (1.0 - smoothstep(-0.2, 1.0, eq)) * step(abs(ro.x), half_width + spread + 1.0) * step(0.0, ro.y) * step(ro.y, lip_y);
	float wclose = hit ? eband * (1.0 - smoothstep(0.4, 3.5, tw)) : 0.0;
	if (inside > 0.0 || wclose > 0.0) {
		// Falling streaks on the whiteout, darker where the water ahead is thin.
		// (rd is in fall space: around the vertical, and up.)
		float az = atan(rd.x, rd.z) * 12.0;
		float wn = vnoise(vec3(az, rd.y * 2.0 + TIME * 4.0, 0.5));
		float wf = vnoise(vec3(az * 3.5, rd.y * 4.0 + TIME * 7.0, 1.5));
		vec3 ic = mix(white_color, shade_color, 0.1 + 0.3 * wn + 0.2 * smoothstep(0.55, 0.8, wf)) * world_lit(0.5);
		col = hit ? mix(col, ic, max(inside, wclose)) : ic;
	}
	ALBEDO = col;
	ALPHA = hit ? 1.0 : 1.0 - (1.0 - inside) * (1.0 - am);
	// Let the shadow of the mouth show through the lower strands. Keep
	// the froth opaque at the pool and the whiteout on the way through.
	if (cave_opening.x > 0.0 && inside <= 0.0) {
		vec3 veil = ro + rd * tw;
		float strand = vnoise(vec3(veil.x * 1.65, veil.y * 0.25 + TIME * 3.2, 1.4));
		vec2 arch = vec2(veil.x, max(0.0, veil.y - cave_opening.y * 0.45) / 0.55);
		float rim = length(arch / cave_opening) + 0.32 * (strand - 0.5);
		float thin = (1.0 - smoothstep(0.68, 1.26, rim)) * smoothstep(0.3, 3.8, veil.y);
		ALPHA *= 1.0 - thin * (0.52 + 0.38 * strand) * smoothstep(2.0, 8.0, tw);
	}

	vec3 wp = (MODEL_MATRIX * vec4(ro + rd * max(tw, 0.15) - box_centre(), 1.0)).xyz;
	vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(wp, 1.0));
	DEPTH = clip.z / clip.w;
}
