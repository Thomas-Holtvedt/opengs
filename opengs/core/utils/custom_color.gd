extends RefCounted
class_name CustomColor


static func unpack_color(packed_color: int) -> Color:
	var r = (packed_color >> 16) & 0xFF
	var g = (packed_color >> 8) & 0xFF
	var b = packed_color & 0xFF
	return Color.from_rgba8(r, g ,b)


static func pack_color(r, g, b) -> int:
	return (r << 16 | g << 8 | b)


static func gcolor_to_packed(c: Color) -> int:
	return (int(c[0]*255) << 16 | int(c[1]*255) << 8 | int(c[2]*255))
