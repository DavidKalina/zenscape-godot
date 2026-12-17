// World-space shale for both CoastKit libraries. RG are signed slopes
// biased by 0.5, B is joint shading, A is iron and mineral staining.
uniform bool crag_weathering = false;
uniform bool crag_basalt = false;
uniform sampler2D crag_tex : filter_linear_mipmap, repeat_enable;

// Use the footprint measured before the cliff branch for both mips.
// Project the height gradient onto the face rather than assuming UV tangents.
vec2 crag_tile(vec3 p, vec3 w, float fp, float span, out vec3 gradient) {
	vec3 uv = p / span;
	float lod = max(0.0, log2(max(fp, 0.001) * float(textureSize(crag_tex, 0).x) / span));
	vec4 front = textureLod(crag_tex, uv.xy, lod);
	vec4 side = textureLod(crag_tex, uv.zy + vec2(0.39, 0.13), lod);
	vec4 top = textureLod(crag_tex, uv.xz, lod);
	gradient = vec3(front.rg * 2.0 - 1.0, 0.0) * w.z
		+ vec3(0.0, side.gr * 2.0 - 1.0) * w.x
		+ vec3(top.r * 2.0 - 1.0, 0.0, top.g * 2.0 - 1.0) * w.y;
	return front.ba * w.z + side.ba * w.x + top.ba * w.y;
}

// The Drums use a different bake in the same sampler. The tilt stretches
// the broken joints along the stacks. Project the same beds on loose rock.
uniform bool drums_bake = false;

vec3 drums_stone(vec3 p, vec3 n, float fp, vec4 shape, vec3 sun, out vec3 bumped) {
	vec3 q = p;
	q.xz -= vec2(0.145, -0.07) * q.y;
	q.y += dot(q.xz, vec2(-0.19, 0.13));
	vec3 w = n * n;
	w *= w;
	w /= dot(w, vec3(1.0));
	vec3 slope;
	vec2 bed = crag_tile(q, w, fp, 76.0, slope);
	float fine = er_keep(0.56, fp);
	if (fine > 0.0) {
		vec3 flake;
		vec2 coat = crag_tile(q + vec3(8.1, 2.7, -4.2), w, fp, 13.7, flake);
		slope += 0.37 * fine * flake;
		bed += 0.36 * fine * (coat - vec2(0.82, 0.48));
	}
	slope -= n * dot(slope, n);
	bumped = normalize(n + 0.29 * slope);

	// Keep broad blue-grey faces in shade. Let sharp convex flakes and
	// the lips of projecting shoulders pick up the warm key.
	vec3 wear = (shape.rgb * 2.0 - 1.0) * shape.a * rock_shape;
	float shoulder = dot(wear, vec3(0.52, 0.31, 0.17));
	float facing = dot(n, sun);
	float lit = smoothstep(-0.13, 0.54, facing);
	float chip = smoothstep(0.66, 0.92, bed.y + 0.16 * shoulder);
	float catch_sun = smoothstep(0.61, 0.97, facing + 0.18 * shoulder + 0.13 * dot(slope, sun));
	float rim = lit * max(catch_sun, max(chip, smoothstep(0.18, 0.64, bumped.y) * 0.74));
	vec3 basalt = mix(vec3(0.176, 0.208, 0.244), vec3(0.062, 0.076, 0.097), lit);
	vec3 stone = mix(basalt, vec3(0.47, 0.29, 0.145), rim);
	float relief = 0.64 + 0.72 * bed.y + 0.34 * shoulder;
	return stone * max(relief, 0.40) * mix(0.34, 1.12, clamp(bed.x, 0.0, 1.0));
}

void crag_weather(vec3 p, vec3 n, float fp, vec4 shape, float above_sea,
		float strength, inout vec3 stone, inout vec3 bumped) {
	// A single dip crosses neighbouring blocks. Let the beds wander and
	// fault over larger distances to break up the texture's repeat.
	float fold = er_tnoise(p / 35.0) - 0.5;
	float chip = er_tnoise(p / 3.6) - 0.5;
	vec3 q = p;
	q.xz += vec2(0.09, -0.14) * p.y + fold * 5.0;
	q.y += dot(p.xz, vec2(0.21, -0.12)) + fold * 6.0 + chip * 0.43;
	vec3 w = n * n;
	w *= w;
	w /= dot(w, vec3(1.0));
	vec3 gradient;
	vec2 coat = crag_tile(q, w, fp, 53.0, gradient);
	float value = coat.x - 0.475;
	float iron = coat.y;
	float fine = er_keep(1.3, fp);
	if (fine > 0.0) {
		vec3 small;
		vec2 flakes = crag_tile(q + vec3(3.7, 9.0, -8.0), w, fp, 9.7, small);
		gradient += small * (0.55 * fine);
		value += (flakes.x - 0.475) * 0.48 * fine;
		iron += (flakes.y - 0.5) * 0.52 * fine;
	}
	gradient -= n * dot(gradient, n);
	bumped = normalize(bumped + 0.58 * strength * gradient);

	// CUSTOM3 measures actual recesses and worn edges at 4, 14 and 40 m.
	// Summit-only bakes and unbaked surfaces have no valid shape.
	vec3 wear = (shape.rgb * 2.0 - 1.0) * shape.a * rock_shape;
	float sink = smoothstep(0.05, 0.62, dot(max(-wear, vec3(0.0)), vec3(0.95, 0.65, 0.4)));
	float lip = smoothstep(0.06, 0.55, wear.r + wear.g * 0.35);
	float stain = smoothstep(0.42, 0.79, iron + fold * 0.42);
	vec3 paint = mix(vec3(0.69, 0.77, 0.91), vec3(1.21, 1.03, 0.81), stain);
	paint *= mix(vec3(1.0), vec3(0.53, 0.60, 0.71), sink);
	paint *= clamp(1.0 + 1.53 * value + 0.23 * lip, 0.34, 1.74);

	// Olive lichen gathers on damp shelves above the reach of the waves.
	float moss = smoothstep(0.39, 0.72, n.y + chip * 0.45 + value * 0.37);
	moss *= smoothstep(0.50, 0.82, iron - fold * 0.46) * smoothstep(4.0, 10.0, above_sea);
	paint *= mix(vec3(1.0), vec3(0.83, 1.15, 0.52), moss);
	stone *= mix(vec3(1.0), paint, strength);
}

// Blue-black basalt with an iron-rich skin on the most exposed planes.
// Let the broad faces carry the light and pick out small broken edges.
vec3 crag_basalt_color(vec3 rock, vec3 n, vec3 detail, vec3 sun, float over, float drift) {
	float facing = dot(n, sun);
	float light = smoothstep(-0.06, 0.52, facing);
	float tilted = mix(n.y, detail.y, 0.32);
	float worn = smoothstep(0.27, 0.75, tilted + drift * 0.32);
	float edge = smoothstep(0.86, 1.03, facing + (detail.y - n.y) * 0.14 + 0.11 * drift);
	float ochre = max(0.72 * worn, edge) * light * smoothstep(1.0, 22.0, over);

	// Compress the contrast of the shale grain. Keep the existing sky
	// bounce separate so shaded planes stay readable under an arch.
	float value = max(dot(rock, vec3(0.24, 0.65, 0.11)), 0.0);
	vec3 body = mix(vec3(0.78, 0.83, 0.92), vec3(0.145, 0.22, 0.355), light);
	vec3 basalt = mix(vec3(value), rock, 0.26) * body;
	vec3 oxide = mix(vec3(value), rock, 0.42) * vec3(0.72, 0.61, 0.52);
	return mix(basalt, oxide, ochre) + vec3(0.005, 0.008, 0.014);
}

// Broad, leaning basalt planes. Run the strokes through the volume so the
// same mark wraps a corner and crosses from the headland onto its boulders.
vec3 painted_basalt(vec3 p, vec3 n, float fp, vec4 shape, vec3 sun, float over, out vec3 face) {
	float bend = er_tnoise(p / 27.0) - 0.5;
	vec3 q = p;
	q.xz += vec2(0.19, -0.12) * p.y + bend * 4.0;
	q.y += dot(p.xz, vec2(0.27, -0.16)) + bend * 5.0;
	float drag = (er_tnoise(q / vec3(2.7, 13.0, 2.7)) - 0.5) * er_keep(4.0, fp);
	vec3 block;
	float joint = er_cells((q + drag * 1.8) / vec3(17.0, 43.0, 17.0), block).y;
	float plane = er_keep(14.0, fp);
	face = er_tilt(n, block, 0.20 * plane);

	// Broken sweeps of the knife across the pillars, with a few shorter
	// marks on their upper edges. Keep the fine marks out of the normal.
	float brush = er_keep(4.0, fp);
	float bristle = (er_tnoise(q / vec3(4.5, 0.59, 4.5)) - 0.5) * er_keep(0.9, fp);
	vec3 stroke = vec3(0.5);
	float lip = 0.0;
	if (brush > 0.0) {
		q.y += 0.8 * drag + 0.32 * bristle;
		float seam = er_cells(q / vec3(15.0, 4.2, 15.0) + 8.0, stroke).y;
		float broken = smoothstep(0.58, 0.87, 0.34 * stroke.z + 0.33 + drag + 0.72 * bristle);
		lip = (1.0 - smoothstep(0.02, 0.20, seam)) * broken * er_keep(1.6, fp);
		face = er_tilt(face, stroke, 0.105 * brush);
	}
	vec3 relief = (shape.rgb * 2.0 - 1.0) * shape.a * rock_shape;
	float shoulder = dot(relief, vec3(0.35, 0.45, 0.20));
	float dark = (1.0 - smoothstep(0.01, 0.13, joint)) * smoothstep(0.42, 0.8, block.z + drag);
	float value = 1.0 + shoulder * 0.56 + plane * (0.40 * (block.x - 0.5) - 0.36 * dark)
			+ brush * (0.34 * (stroke.x - 0.5) + 0.26 * drag + 0.18 * bristle);

	// Blue-violet hollows and reflected sea colour at the foot. Reserve
	// honey for shelves that turn into the light. The live sky and key
	// still light the paint and cast shadows over it.
	float lit = smoothstep(-0.10, 0.46, dot(face, sun));
	float rim = smoothstep(0.10, 0.57, face.y + 0.36 * shoulder + 0.25 * brush * (stroke.y - 0.5) + 0.38 * lip);
	vec3 shade = mix(vec3(0.125, 0.124, 0.194), vec3(0.245, 0.295, 0.33),
		smoothstep(-0.33, 0.51, face.y + shoulder + 0.54 * drag + 0.45 * lip));
	shade *= mix(vec3(0.63, 1.03, 1.02), vec3(1.0), smoothstep(0.0, 34.0, over + 10.0 * bend));
	vec3 sunny = mix(vec3(0.070, 0.083, 0.117), vec3(0.266, 0.152, 0.084), rim);
	return mix(shade, sunny, lit) * max(0.35, value) * (1.0 + 0.32 * lip);
}
