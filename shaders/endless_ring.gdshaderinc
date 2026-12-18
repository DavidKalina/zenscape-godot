// The endless grass's ring distance (scripts/endless/endless_grass.gd
// `ring_lead`): how far a point is from the eye for the carpet's rings,
// measured along the ground, led out ahead along the view.
//
// `ring_lead`.xy is the lead (world x, z): the view's level direction times
// k (< 1), so a ring R m out stands R(1+k) m ahead, R(1-k) m behind and
// R*sqrt(1-k*k) m to the side: a disc of radius R centred k*R ahead, as
// wide as the unled one (the same tufts in it). `.z` is the eye's height
// past which the rings close in (m over the ground past FLAT_UP, as a
// height over a disc: d = sqrt(R*R + z*z)), so from high up they shrink as
// a 3D distance would. `.w` 0: the plain 3D distance (the isles' rule).
uniform vec4 ring_lead = vec4(0.0);
// Spectator centre (xz), main eye (xz). Both preview lenses stay
// within 12 m of the spectator. Leave the main flight rings alone.
uniform vec4 ring_preview = vec4(0.0);

// The painted headlands and their grass share boundaries. Use actual viewing
// distance here so a turn doesn't expose the sparse ring over the mist.
uniform vec4 isles_wash[3];
uniform vec4 fold_bounds = vec4(0.0);
float isles_radius_sq(vec2 xz, vec4 ellipse) {
	vec2 offset = (xz - ellipse.xy) * ellipse.zw;
	return dot(offset, offset);
}

// Strand, Split, then the Fold and the outer ledges of the Ravine.
vec3 isles_headlands(vec2 xz) {
	if (isles_wash[0].z <= 0.0) return vec3(0.0);
	float strand = isles_radius_sq(xz, isles_wash[0]);
	float split = min(isles_radius_sq(xz, isles_wash[1]), isles_radius_sq(xz, isles_wash[2]));
	vec2 edge = min(xz - fold_bounds.xy, fold_bounds.zw - xz);
	float fold = smoothstep(0.0, 130.0, min(edge.x, edge.y));
	return vec3(1.0 - smoothstep(vec2(0.68), vec2(1.0), sqrt(vec2(strand, split))), fold);
}

float isles_coverage(vec3 masks) {
	return max(max(masks.x, masks.y), masks.z);
}

float isles_tuft_fade(float reach) {
	return smoothstep(85.0, 218.0, reach);
}

// Short grass on the exposed lip of the pass.
uniform bool far_side_turf = false;
float saddle_growth(vec2 point) {
	vec2 q = (point - vec2(8550.0,-148.0))/vec2(320.0,395.0);
	float grass = mix(0.28, 1.0, smoothstep(0.32,1.0,dot(q,q)));
	// Thin, wind-scoured turf near the exposed end of the landing run.
	return grass * mix(0.23,1.0,smoothstep(2.3,7.0,distance(point,vec2(8554.0,-302.0))));
}

// Portrait and flyby lenses render at 288 and 256 lines. Hand the small
// blades over to the far tufts sooner there, keeping the first 4 m intact.
// Ease back to the ordinary distance by the start of the outer fade so the
// patch keeps its full reach. The 512-line scrapbook lens uses full detail.
const float PREVIEW_FULL_HEIGHT = 512.0;

float endless_ring_d(vec3 eye, vec3 p, float view_height) {
	if (ring_preview.xy != ring_preview.zw && distance(eye.xz,ring_preview.xy) < 12.0 && distance(eye.xz,ring_preview.zw) > 0.01) {
		float d = distance(p.xz,ring_preview.xy);
		float scale = clamp(PREVIEW_FULL_HEIGHT / view_height, 1.0, 2.0);
		float extra = min((scale - 1.0) * max(0.0, d - 4.0), 0.75 * max(0.0, 35.0 - d));
		// Fade the distant tufts out by PREVIEW_RADIUS.
		return d + extra + 240.0 * smoothstep(35.0,56.0,d);
	}
	if (ring_lead.w <= 0.0) return distance(eye, p);
	vec2 q = p.xz - eye.xz;
	vec2 l = ring_lead.xy;
	float ll = min(dot(l, l), 0.81);
	float ql = dot(q, l);
	float r = (sqrt(ql * ql + (1.0 - ll) * dot(q, q)) - ql) / (1.0 - ll);
	return sqrt(r * r + ring_lead.z * ring_lead.z);
}
