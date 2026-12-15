// Endless flight defaults on unless --no-terrain-materials is set. The turf and both blade distances share the same
// damp hollows and straw patches, sampled at the plant root in metres.
uniform bool terrain_trial = false;

float trial_field(vec2 q) {
	vec2 cell = floor(q);
	vec2 t = smoothstep(vec2(0.0), vec2(1.0), fract(q));
	vec4 h = mod(cell.x + cell.y * 59.0 + vec4(0.0, 1.0, 59.0, 60.0), 4093.0);
	h = fract(h * 0.1031);
	h *= h + 33.33;
	h = fract(h * (h + h));
	return mix(mix(h.x, h.y, t.x), mix(h.z, h.w, t.x), t.y);
}

vec3 trial_turf(vec2 p) {
	vec2 q = vec2(p.x + 0.48*p.y, p.y - 0.48*p.x);
	float patchiness = trial_field(q / vec2(34.0, 18.0)) * 0.58
		+ trial_field(q / vec2(10.0, 6.0)) * 0.28 + trial_field(q / 2.6) * 0.14;
	vec3 green = mix(vec3(0.48, 0.77, 0.91), vec3(1.0), smoothstep(0.24, 0.53, patchiness));
	return mix(green, vec3(1.62, 1.16, 0.64), smoothstep(0.51, 0.78, patchiness));
}
