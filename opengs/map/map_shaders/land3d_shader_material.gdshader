shader_type spatial;
render_mode cull_disabled; //unshaded

uniform sampler2D lookup_image : filter_nearest, repeat_enable;
uniform sampler2D normal_map_image: hint_normal, repeat_enable;
uniform sampler2D color_map_image_primary : filter_nearest, repeat_disable, source_color;
uniform sampler2D color_map_image_secondary : filter_nearest, repeat_disable, source_color;
uniform float tile_count = 1.0;

uniform vec2 map_size = vec2(5000.0, 2500.0);
uniform float stripe_width = 8.0;




void fragment() {
	vec2 lookup = texture(lookup_image, vec2(UV.x * tile_count, UV.y)).rg;
	ivec2 index = ivec2(int(lookup.r * 255.0 + 0.5), int(lookup.g * 255.0 + 0.5));
	vec3 color_map_texture_primary = texelFetch(color_map_image_primary, index, 0).rgb;
	vec3 color_map_texture_secondary = texelFetch(color_map_image_secondary, index, 0).rgb;
	vec3 normalmap_texture = texture(normal_map_image, vec2(UV.x * tile_count, UV.y)).rgb;
	
	// diagonal stripes
	vec2 map_uv = vec2(UV.x * tile_count, UV.y);
	float phase = dot(map_uv * map_size, vec2(1.0)) / stripe_width;
	float band = fwidth(phase) * 2.0;
	float stripe = smoothstep(0.5 - band, 0.5 + band, abs(fract(phase) * 2.0 - 1.0));
	
	ALBEDO = mix(color_map_texture_primary, color_map_texture_secondary, stripe);
	NORMAL_MAP = normalmap_texture;
}
