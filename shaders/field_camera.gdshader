shader_type spatial;

// The mesh uses part-local centimetres. Vertex alpha distinguishes
// leather, oiled wood, metal fittings and glass, in that order.
float fleck(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float grain(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(uv));
	return mix(mix(fleck(i), fleck(i + vec2(1,0)), f.x),
	           mix(fleck(i + vec2(0,1)), fleck(i + vec2(1,1)), f.x), f.y) - 0.5;
}

void fragment() {
	vec3 tint = COLOR.rgb;
	float pixel = max(fwidth(UV.x), fwidth(UV.y));
	float patches = grain(UV * 0.12) * (1.0 - smoothstep(3.0, 9.0, pixel));
	float fine = grain(UV * 1.64) * (1.0 - smoothstep(0.3, 0.9, pixel));
	float worn = smoothstep(0.18, 0.58, patches + fine * 0.76);
	float glow = 0.16;
	ROUGHNESS = 0.78;
	METALLIC = 0.0;
	if (COLOR.a > 0.9) {
		// Coated convex glass. A cool sky gradient, glancing reflection
		// and a pale broken arc move within the dark lip as the eye turns.
		vec2 p = UV2;
		float r = length(p);
		vec2 reflected = p + vec2(0.32,-0.24) * VIEW.xy;
		float sky = smoothstep(-0.05,0.8,reflected.y - 0.36 * reflected.x);
		float arc = smoothstep(0.55,0.84,r) * smoothstep(0.2,0.85,p.x - p.y);
		tint = mix(vec3(0.006,0.013,0.025),tint,smoothstep(0.4,0.96,r));
		tint += vec3(0.11,0.28,0.38) * sky + vec3(0.02,0.2,0.23) * arc;
		vec2 spot = reflected + vec2(0.35,-0.42);
		spot.y += 0.50 * spot.x;
		tint += vec3(0.85,0.98,1.0) * (1.0 - smoothstep(0.05,0.27,length(spot*vec2(0.74,1.8))));
		tint *= 1.0 - 0.93 * smoothstep(0.78,0.98,r);
		ROUGHNESS = 0.24;
		glow = 0.58;
	} else {
		tint *= 1.0 + 0.46 * patches + 0.48 * fine;
		if (COLOR.a > 0.5) {
			tint = mix(tint,vec3(0.047,0.103,0.091),worn * 0.67);
			ROUGHNESS = 0.36 + 0.41 * worn;
			METALLIC = 0.44;
		} else {
			if (COLOR.a > 0.2) {
				float streak = grain(UV * vec2(1.1,0.07) + patches * 0.4);
				tint *= 1.0 + 0.64 * streak * (1.0 - smoothstep(0.4,1.4,pixel));
			}
			tint = mix(tint,vec3(0.39,0.21,0.086),worn * 0.28);
		}
	}
	ALBEDO = tint;
	EMISSION = tint * glow;
}
