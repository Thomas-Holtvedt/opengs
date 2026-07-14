shader_type canvas_item;

uniform sampler2D lookup_image: source_color, filter_nearest;
uniform sampler2D color_map_image: source_color, filter_nearest;
uniform sampler2D country_sdf_image: filter_linear;
uniform bool apply_country_fade = false;
// How far the band fades into the country's own territory.
uniform float country_fade_inwards: hint_range(0.0, 128.0) = 48.0;
// How far the shadow fades into unowned area (ocean / no-owner pixels).
uniform float country_fade_outwards: hint_range(0.0, 128.0) = 48.0;
// How far the nearest country's color bleeds outwards to anti-alias the coastline. The
// owner color is fetched via the SDF's RG offset, which always lands on an owned pixel
// (the country border mask is one-sided).
uniform float country_color_fade_outwards: hint_range(0.0, 128.0) = 3.0;
// Baseline opacity of the owner color over the whole country interior.
uniform float country_fill_strength: hint_range(0.0, 1.0) = 0.3;
// B-channel scalar distance = dist / SDF_DIST_MAX pixels. Read this, NOT length(offset):
// linear filtering of opposing offsets cancels to ~zero on the medial axis, which reads as
// "on a border" and paints a bright line down big country interiors.
// Must match DIST_NORM_MAX in jfa_encode.glsl.
const float SDF_DIST_MAX = 128.0;

// Convert integer pixel coordinates to texel-center UV for pixel-perfect sampling
vec2 cm_uv(int px, int py, ivec2 cm_size) {
	return (vec2(float(px), float(py)) + 0.5) / vec2(cm_size);
}

// Extract integer lookup coordinates from a lookup texture sample
ivec2 lut_coords(vec3 lut_sample) {
	return ivec2(int(lut_sample.r * 255.0 + 0.5), int(lut_sample.g * 255.0 + 0.5));
}


void fragment() {
	// Variables
	float checkers_width = 10.0;
	float texture_width = float(textureSize(lookup_image, 0).x);
	float texture_height = float(textureSize(lookup_image, 0).y);
	int checkers_pattern = int(mod(floor(UV.x * texture_width / checkers_width) + floor(UV.y * texture_height / checkers_width), 2.0));

	// Color map dimensions and layer offset (height = 2 * num_rows: primary + secondary)
	ivec2 cm_size = textureSize(color_map_image, 0);
	int num_rows = cm_size.y / 2;

	// Textures
	vec3 lookup_texture = texture(lookup_image, UV).rgb;

	// Integer lookup coordinates for pixel-perfect color map sampling
	ivec2 lut = lut_coords(lookup_texture);

	vec4 map_mode_primary = texture(color_map_image, cm_uv(lut.x, lut.y, cm_size));
	vec4 map_mode_secondary = texture(color_map_image, cm_uv(lut.x, lut.y + num_rows, cm_size));

	// Set checkers
	vec4 final_color = mix(map_mode_primary, map_mode_secondary, float(checkers_pattern));

	// Province/territory/country border lines are 3D ribbon geometry (MapBorderRibbon), not
	// drawn here; this shader only handles fills, the country fade and the selection rings.

	// Country fade: owner color is opaque at the border, fades inwards to a baseline fill,
	// and bleeds a short distance outwards; beyond the bleed a shadow fades into unowned area.
	float final_alpha = 1.0;
	if (apply_country_fade) {
		float country_dist = texture(country_sdf_image, UV).b * SDF_DIST_MAX;
		bool is_owned = length(map_mode_primary.rgb) > 0.01;
		if (is_owned) {
			float band_alpha = country_fade_inwards <= 0.0 ? 0.0 : 1.0 - smoothstep(0.0, country_fade_inwards, country_dist);
			final_alpha = max(band_alpha, country_fill_strength);
		} else {
			float shadow_alpha = country_fade_outwards <= 0.0 ? 0.0 : 1.0 - smoothstep(0.0, country_fade_outwards, country_dist);
			float bleed_alpha = country_color_fade_outwards <= 0.0 ? 0.0 : 1.0 - smoothstep(0.0, country_color_fade_outwards, country_dist);
			// Source-over. The rgb must stay straight-alpha (NOT pre-scaled by bleed_alpha):
			// the SubViewport multiplies rgb by alpha when compositing, and pre-scaling
			// darkens the bleed quadratically into a black fringe.
			final_alpha = bleed_alpha + shadow_alpha * (1.0 - bleed_alpha);
			if (bleed_alpha > 0.0) {
				// Follow the unfiltered SDF offset to the nearest owned pixel for its color.
				ivec2 sdf_size = textureSize(country_sdf_image, 0);
				ivec2 px = ivec2(UV * vec2(sdf_size));
				vec2 owner_offset = texelFetch(country_sdf_image, px, 0).rg * 255.0 - 128.0;
				vec2 owner_uv = (vec2(px) + owner_offset + 0.5) / vec2(sdf_size);
				ivec2 owner_lut = lut_coords(texture(lookup_image, owner_uv).rgb);
				vec3 owner_color = texture(color_map_image, cm_uv(owner_lut.x, owner_lut.y, cm_size)).rgb;
				float shadow_part = shadow_alpha * (1.0 - bleed_alpha);
				final_color.rgb = (owner_color * bleed_alpha + final_color.rgb * shadow_part) / final_alpha;
			}
		}
	}

	// Selection highlights are ribbon geometry (MapBorderRibbon): green around the selected
	// provinces, white around their territories.
	COLOR = vec4(final_color.rgb, final_alpha);
}
