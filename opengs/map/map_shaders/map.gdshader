shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D lookup_image : filter_nearest, repeat_disable;
uniform sampler2D color_map_image : filter_nearest, repeat_disable;

void fragment() {
	vec2 lookup = texture(lookup_image, UV).rg;
	ivec2 index = ivec2(int(lookup.r * 255.0 + 0.5), int(lookup.g * 255.0 + 0.5));
	ALBEDO = texelFetch(color_map_image, index, 0).rgb;
}
