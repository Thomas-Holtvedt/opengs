#[compute]
#version 450

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

// Province bitmap, read as exact integers (no unorm float rounding).
layout(set = 0, binding = 0, rgba8ui) uniform readonly uimage2D src_tex;
// Lookup index split across two channels: r = low byte, g = high byte.
layout(set = 0, binding = 1, rg8ui) uniform writeonly uimage2D dst_tex;

// (packed_rgb, lookup_index) pairs, sorted ascending by packed_rgb.
layout(set = 0, binding = 2, std430) restrict readonly buffer Entries {
	uvec2 entries[];
};

// Per-province pixel bounds as (min_x, min_y, max_x, max_y), indexed by lookup_index.
// Must be pre-filled on the CPU with (0xFFFFFFFF, 0xFFFFFFFF, 0, 0).
layout(set = 0, binding = 3, std430) restrict buffer ProvinceBounds {
	uvec4 province_bounds[];
};

layout(push_constant, std430) uniform Params {
	int width;
	int height;
	int entry_count;
	int pad;
} params;

// Colors with no province resolve here; the color map paints this index magenta.
const uint UNKNOWN_INDEX = 65535u;

void grow_province_bounds(uint province_index, ivec2 pixel) {
	atomicMin(province_bounds[province_index].x, uint(pixel.x));
	atomicMin(province_bounds[province_index].y, uint(pixel.y));
	atomicMax(province_bounds[province_index].z, uint(pixel.x));
	atomicMax(province_bounds[province_index].w, uint(pixel.y));
}

void main() {
	ivec2 p = ivec2(gl_GlobalInvocationID.xy);
	if (p.x >= params.width || p.y >= params.height) {
		return;
	}

	uvec4 texel = imageLoad(src_tex, p);
	uint key = (texel.r << 16) | (texel.g << 8) | texel.b;

	uint lo = 0u;
	uint hi = uint(params.entry_count);
	uint found = UNKNOWN_INDEX;
	while (lo < hi) {
		uint mid = (lo + hi) >> 1u;
		uvec2 entry = entries[mid];
		if (entry.x == key) {
			found = entry.y;
			break;
		}
		if (entry.x < key) {
			lo = mid + 1u;
		} else {
			hi = mid;
		}
	}

	if (found != UNKNOWN_INDEX) {
		grow_province_bounds(found, p);
	}

	imageStore(dst_tex, p, uvec4(found & 0xFFu, (found >> 8u) & 0xFFu, 0u, 0u));
}