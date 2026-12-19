#[compute]
#version 450
// ENDLESS FLIGHT'S COPY of the isles' resolve (shaders/cloud_volume_resolve
// .glsl), compiled in its place by scripts/endless/endless_cloud_effect.gd.
// prev_lens.z = 0 runs the isles' resolve exactly (--cloud-grain=old);
// prev_lens.z = 1 (default) adds a 3x3 gaussian, depth-weighted spatial
// filter of the march, a mean +/- sigma clip of the history (not min/max),
// and lets the caller pass lower blends.
// The unified cloud volume's temporal resolve (scripts/cloud_volume_effect
// .gd), at the render's full size. The march (shaders/cloud_volume_march
// .glsl) takes one pixel per block (1x1, 2x2 or 3x3) each frame. Here
// each pixel takes last frame's resolved cloud, reprojected to where the
// cloud seen at it stood on screen then, and blends in this frame's: the
// pixel marched this frame strongly, the rest gently from the march
// upsampled round it (each of the four nearest samples weighted by how
// near its solid stands to this pixel's, so an island's edge stays crisp
// against the cloud behind it). The history is clamped to the march's
// neighbourhood so a moving eye or a rising tower never ghosts for long.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(set = 0, binding = 0, std430) restrict readonly buffer Params {
	mat4 camera;        // world from view, this frame
	mat4 prev_view;     // view from world, last frame
	vec4 lens;          // tan half fov x, y this frame; blend; history valid
	vec4 prev_lens;     // tan half fov x, y last frame, grain, block offset x
	vec4 eye;           // xyz this frame, w the block offset y
	vec4 planes;        // near, far, the marched pixel's blend, the march's scale
} P;

layout(set = 0, binding = 1) uniform sampler2D march_a;
layout(set = 0, binding = 2) uniform sampler2D march_b;
layout(set = 0, binding = 3) uniform sampler2D march_depth;
layout(set = 0, binding = 4) uniform sampler2D scene_depth;
layout(set = 0, binding = 5) uniform sampler2D history_a;
layout(set = 0, binding = 6) uniform sampler2D history_b;
layout(rgba16f, set = 0, binding = 7) uniform restrict writeonly image2D out_a;
layout(rgba16f, set = 0, binding = 8) uniform restrict writeonly image2D out_b;

// A march sample made safe: no NaN or infinity ever reaches the history
// (one would stay as a speck), and no light term past a sane ceiling.
vec4 safe(vec4 v, vec4 most) {
	bvec4 bad = bvec4(isnan(v.x) || isinf(v.x), isnan(v.y) || isinf(v.y), isnan(v.z) || isinf(v.z), isnan(v.w) || isinf(v.w));
	return clamp(mix(v, vec4(0.0), bad), vec4(0.0), most);
}
const vec4 MOST_A = vec4(4.0, 8.0, 2.0, 1.0);
const vec4 MOST_B = vec4(1.0, 1e5, 1.0, 64.0);

// An 8x8 group shares the same march samples. With the 1-texel border
// the footprint is at most 7x7 at half/third scale, 10x10 at full scale.
shared vec4 tile_a[100];
shared vec4 tile_b[100];
shared float tile_depth[100];
shared uint occupied;

void main() {
	ivec2 pixel = ivec2(gl_GlobalInvocationID.xy);
	ivec2 size = imageSize(out_a);
	int scale = max(int(P.planes.w), 1);
	// A 3x3 march can reuse the half-size textures. Never sample the
	// unused margin, which may still contain an earlier frame.
	ivec2 low = (size + scale - 1) / scale;
	ivec2 offset = ivec2(P.prev_lens.w, P.eye.w);
	bool smooth_on = P.prev_lens.z > 0.5;
	int side = scale == 1 ? 10 : 7;
	ivec2 first = ivec2(gl_WorkGroupID.xy) * 8;
	ivec2 origin = ivec2(floor(vec2(first - offset) / float(scale) + 0.5)) - 1;
	if (smooth_on) {
		if (gl_LocalInvocationIndex == 0u) occupied = 0u;
		barrier();
		for (int i = int(gl_LocalInvocationIndex); i < side * side; i += 64) {
			ivec2 q = clamp(origin + ivec2(i % side, i / side), ivec2(0), low - 1);
			tile_a[i] = safe(texelFetch(march_a, q, 0), MOST_A);
			tile_b[i] = safe(texelFetch(march_b, q, 0), MOST_B);
			tile_depth[i] = texelFetch(march_depth, q, 0).r;
			if (any(notEqual(tile_a[i], vec4(0.0))) || any(notEqual(tile_b[i], vec4(0.0))))
				atomicOr(occupied, 1u);
		}
		barrier();
	}
	// Even lanes past the screen edge must help fill the tile first.
	if (any(greaterThanEqual(pixel, size))) return;
	vec2 uv = (vec2(pixel) + 0.5) / vec2(size);
	vec3 view_dir = normalize(vec3((uv.x * 2.0 - 1.0) * P.lens.x, (1.0 - uv.y * 2.0) * P.lens.y, -1.0));
	float d = texelFetch(scene_depth, min(pixel, textureSize(scene_depth, 0) - 1), 0).r;
	float t_solid = 1e9;
	if (d > 0.0) {
		float z = P.planes.x * P.planes.y / (P.planes.x + d * (P.planes.y - P.planes.x));
		t_solid = z / max(-view_dir.z, 1e-4);
	}

	// Use one reconstruction per frame. Both produce the colour and
	// the bounds for the same history clamp below.
	vec2 lp = vec2(pixel - offset) / float(scale);
	int center = 0;
	vec4 a = vec4(0.0), b = vec4(0.0);
	vec4 lo_a, hi_a, lo_b, hi_b;
	float wsum = 0.0;
	if (smooth_on && occupied == 0u) {
		// All nine samples are zero. Keep the usual history reprojection.
		lo_a = hi_a = lo_b = hi_b = vec4(0.0);
	} else if (!smooth_on) {
		// Four nearest samples, weighted by distance and scene depth.
		ivec2 base = ivec2(floor(lp));
		vec2 f = lp - vec2(base);
		lo_a = lo_b = vec4(1e9);
		hi_a = hi_b = vec4(-1e9);
		for (int k = 0; k < 4; k++) {
			ivec2 o = ivec2(k & 1, k >> 1);
			ivec2 q = clamp(base + o, ivec2(0), low - 1);
			float bil = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y);
			float ld = texelFetch(march_depth, q, 0).r;
			float rel = abs(ld - t_solid) / max(min(ld, t_solid), 1.0);
			float near = exp(-rel * 8.0);
			float w = (bil + 0.02) * near + 1e-6;
			vec4 na = safe(texelFetch(march_a, q, 0), MOST_A);
			vec4 nb = safe(texelFetch(march_b, q, 0), MOST_B);
			a += na * w;
			b += nb * w;
			wsum += w;
			if (near > 0.3) {
				lo_a = min(lo_a, na); hi_a = max(hi_a, na);
				lo_b = min(lo_b, nb); hi_b = max(hi_b, nb);
			}
		}
		a /= wsum;
		b /= wsum;
		if (lo_b.x > hi_b.x) {
			lo_a = a; hi_a = a; lo_b = b; hi_b = b;
		}
	} else {
		// 3x3 of the march round the pixel's own spot, gaussian by distance
		// (sigma ~0.9 march pixel), kept off other solids by the depth match.
		ivec2 mid = ivec2(floor(lp + 0.5));
		ivec2 local_mid = mid - origin;
		center = local_mid.y * side + local_mid.x;
		vec4 m2_a = vec4(0.0), m2_b = vec4(0.0);
		for (int k = 0; k < 9; k++) {
			ivec2 o = ivec2(k % 3 - 1, k / 3 - 1);
			int index = center + o.y * side + o.x;
			vec2 dv = vec2(mid + o) - lp;
			float ld = tile_depth[index];
			float rel = abs(ld - t_solid) / max(min(ld, t_solid), 1.0);
			float near = exp(-rel * 8.0);
			float w = exp(-dot(dv, dv) / 1.6) * near + 1e-6;
			vec4 na = tile_a[index];
			vec4 nb = tile_b[index];
			a += na * w; b += nb * w; wsum += w;
			m2_a += na * na * w;
			m2_b += nb * nb * w;
		}
		a /= wsum; b /= wsum;
		vec4 sa = sqrt(max(m2_a / wsum - a * a, vec4(0.0)));
		vec4 sb = sqrt(max(m2_b / wsum - b * b, vec4(0.0)));
		lo_a = a - 1.5 * sa; hi_a = a + 1.5 * sa;
		lo_b = b - 1.5 * sb; hi_b = b + 1.5 * sb;
	}
	// Marched this frame: its own sample, exactly.
	bool marched = scale == 1 || all(equal(pixel % scale, offset));
	if (marched && smooth_on) {
		// Half its own, half the filtered neighbourhood.
		a = mix(tile_a[center], a, 0.5);
		b = mix(tile_b[center], b, 0.5);
	} else if (marched) {
		ivec2 q = min((pixel - offset) / scale, low - 1);
		a = safe(texelFetch(march_a, q, 0), MOST_A);
		b = safe(texelFetch(march_b, q, 0), MOST_B);
	}
	if (P.lens.w < 0.5) {
		imageStore(out_a, pixel, a);
		imageStore(out_b, pixel, b);
		return;
	}
	// Where the cloud seen here stood last frame: its mean distance along
	// the ray, else far off.
	vec3 rd = normalize(mat3(P.camera) * view_dir);
	float dist = b.x > 0.01 ? b.y / b.x : min(t_solid, 4000.0);
	vec4 v = P.prev_view * vec4(P.eye.xyz + rd * dist, 1.0);
	float blend = marched ? P.planes.z : P.lens.z;
	vec2 prev_uv = uv;
	if (v.z < -0.01) prev_uv = vec2(v.x / (-v.z) / P.prev_lens.x * 0.5 + 0.5, 0.5 - v.y / (-v.z) / P.prev_lens.y * 0.5);
	else blend = 1.0;
	if (any(lessThan(prev_uv, vec2(0.0))) || any(greaterThan(prev_uv, vec2(1.0)))) blend = 1.0;
	// The history may stray a little past the neighbourhood (the march is
	// coarse), never far.
	vec4 pad_a = (hi_a - lo_a) * (smooth_on ? 0.05 : 0.15) + 0.002;
	vec4 pad_b = (hi_b - lo_b) * (smooth_on ? 0.05 : 0.15) + 0.002;
	vec4 ha = clamp(textureLod(history_a, prev_uv, 0.0), lo_a - pad_a, hi_a + pad_a);
	vec4 hb = clamp(textureLod(history_b, prev_uv, 0.0), lo_b - pad_b, hi_b + pad_b);
	imageStore(out_a, pixel, max(mix(ha, a, blend), vec4(0.0)));
	imageStore(out_b, pixel, max(mix(hb, b, blend), vec4(0.0)));
}
