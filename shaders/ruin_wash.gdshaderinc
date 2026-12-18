// The Western Isles' headland mist, in scene light. Zero outside the isles.
global uniform vec4 zs_ruin_wash;

// Keep stone and hanging ivy in the same air. Scale both contributions
// before the ordinary depth fog, leaving coverage and the opening intact.
void ruin_air(float reach, inout vec3 base, inout vec3 glow) {
	float veil = zs_ruin_wash.w * smoothstep(105.0, 425.0, reach)
		* (0.14 + 0.26 * smoothstep(315.0, 1360.0, reach));
	base *= 1.0 - veil;
	glow = mix(glow, zs_ruin_wash.rgb, veil);
}
