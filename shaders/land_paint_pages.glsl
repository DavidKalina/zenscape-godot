#[compute]
#version 450
// Pack the viewport's 4 x 4 tiles into independent layers. One workgroup
// produces an 8 x 8 block and its next three mips, entirely in linear light.
layout(local_size_x = 8, local_size_y = 8) in;
layout(set=0, binding=0) uniform sampler2D paint;
layout(set=0, binding=1, rgba16f) uniform restrict writeonly image2DArray level0;
layout(set=0, binding=2, rgba16f) uniform restrict writeonly image2DArray level1;
layout(set=0, binding=3, rgba16f) uniform restrict writeonly image2DArray level2;
layout(set=0, binding=4, rgba16f) uniform restrict writeonly image2DArray level3;
layout(push_constant, std430) uniform Batch { int layers[16]; };
shared vec4 block[64];

void main() {
	int tile = int(gl_WorkGroupID.z);
	int layer = layers[tile];
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	ivec2 origin = ivec2(tile % 4, tile / 4) * imageSize(level0).xy;
	// The viewport's unshaded output has gone through display encoding.
	vec3 c = texelFetch(paint, origin + p, 0).rgb;
	c = mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThanEqual(c, vec3(0.04045)));
	int i = int(gl_LocalInvocationIndex);
	block[i] = vec4(c, 1.0);
	imageStore(level0, ivec3(p, layer), block[i]);
	for (int step = 1; step <= 4; step *= 2) {
		barrier();
		if (p.x % (2*step) != 0 || p.y % (2*step) != 0) continue;
		// Only the top left invocation writes. Other groups of four
		// have disjoint source pixels, even while reading this mip.
		block[i] = 0.25 * (block[i] + block[i+step] + block[i+8*step] + block[i+9*step]);
		ivec3 at = ivec3(p / (2*step), layer);
		if (step == 1) imageStore(level1, at, block[i]);
		if (step == 2) imageStore(level2, at, block[i]);
		if (step == 4) imageStore(level3, at, block[i]);
	}
}
