// --limestone=paint or natural. Both linear 2K tiles pack signed slope
// in RG, mineral tone in B and cavity visibility in A.
uniform int limestone_mode = 0;
uniform sampler2D limestone_tex : filter_linear_mipmap_anisotropic, repeat_enable;

vec2 limestone_sample(vec3 q, vec3 w, float lod, out vec3 relief) {
	vec4 xy = textureLod(limestone_tex, q.xy, lod);
	vec4 zy = textureLod(limestone_tex, q.zy + vec2(0.34,0.71), lod);
	vec4 xz = textureLod(limestone_tex, q.xz + vec2(0.71,0.11), lod);
	relief = (vec3(xy.rg * 2.0 - 1.0, 0.0) * w.z
		+ vec3(0.0, zy.gr * 2.0 - 1.0) * w.x
		+ vec3(xz.r * 2.0 - 1.0, 0.0, xz.g * 2.0 - 1.0) * w.y);
	return xy.ba * w.z + zy.ba * w.x + xz.ba * w.y;
}

void limestone_surface(vec3 p, vec3 n, float fp, float coverage, inout vec3 stone, inout vec3 lighting, inout float rough) {
	bool detailed = limestone_mode == 2;
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(0.001, dot(w, vec3(1.0)));
	// Warp only the long beds. Tight grain stays anchored on the surface.
	vec3 beds = p;
	beds.y += dot(p.xz, vec2(0.17,-0.075)) + 4.0 * er_tnoise(p / 33.0);
	beds.xz += 7.0 * er_tnoise(p / 48.0 + 1.3);
	float footprint = max(0.0001, fp) * 2048.0;
	vec3 broad_n, fine_n;
	vec2 broad = limestone_sample(beds / 69.0, w, log2(footprint / 69.0), broad_n);
	float size = detailed ? 9.5 : 16.0;
	vec2 fine = limestone_sample(p / size, w, log2(footprint / size), fine_n);
	float keep = 1.0 - smoothstep(0.15, 1.1, fp);
	float value = broad.x + (fine.x - 0.5) * keep * (detailed ? 0.81 : 0.50);
	float ao = broad.y * mix(1.0, fine.y, keep);
	float fade = 1.0 - smoothstep(2.0, 8.0, fp);
	vec3 tint;
	if (detailed) {
		// Cool blue-grey stone, with protected patches of lichen on shelves.
		tint = mix(vec3(0.32,0.41,0.48), vec3(1.45,1.43,1.31), smoothstep(0.11,0.86,value));
		float patchiness = er_tnoise(p / 6.0) * 0.64 + fine.x * 0.36;
		float moss = smoothstep(0.49,0.73,patchiness + (1.0-ao)*0.43) * smoothstep(0.04,0.65,n.y);
		tint = mix(tint, vec3(0.42,0.62,0.22) * (0.45 + fine.x), moss * 0.92);
		rough = mix(rough, mix(0.62,0.96,clamp(moss + 1.0 - value,0.0,1.0)), fade);
	} else {
		// Broad chalk highlights and warm ochre midtones.
		tint = mix(vec3(0.54,0.56,0.64), vec3(1.27,1.04,0.77), smoothstep(0.22,0.49,value));
		tint = mix(tint, vec3(1.74,1.59,1.29), smoothstep(0.54,0.72,value));
	}
	stone *= mix(vec3(1.0), tint * ao, fade);
	vec3 bump = broad_n * (detailed ? 0.89 : 0.62) + fine_n * keep * (detailed ? 0.78 : 0.39);
	lighting = normalize(lighting + (bump - n * dot(n,bump)) * coverage * fade);
}
