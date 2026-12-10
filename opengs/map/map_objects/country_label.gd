extends Node3D
class_name CountryLabel

# Constants
const MIN_FONT_SIZE: int = 4
const MAX_FONT_SIZE: int = 64
const LINE_FILL: float = 0.85
const MAX_LETTER_SPACING_EM: float = 1.2
const HEIGHT_OFFSET: float = 0.01
const MAX_BEND: float = 0.15  # bulge as a fraction of spine length
const PROBE_STEP: float = 4.0  # Check at every x pixel when adjusting spine
const MAX_GAP_FRACTION: float = 0.15 # Allow gap ocean

# Member vars
var label_spine := Curve2D.new()
var glyph_distances := PackedFloat32Array()

func update_font(font: Font, color: Color) -> void:
	for glyph in get_children():
		glyph.font = font
		glyph.modulate = color
		

func create(text: String, country_tag: String, province_list: Array[String], map: Map, db: Database, font:Font ,font_color: Color) -> void:
	var centers := PackedVector2Array()
	var weights := PackedFloat32Array()
	for province_id: String in province_list:
		centers.append(db.get_province_center(province_id))
		weights.append(db.get_province_bounding_box(province_id).get_area())
		
	# Find the center
	var weighted_sum := Vector2.ZERO
	var total_weight: float = 0.0
	for i in centers.size():
		weighted_sum += centers[i] * weights[i]
		total_weight += weights[i]
	var centroid: Vector2 = weighted_sum / total_weight
	
	# Find direction
	var spread_xx: float = 0.0
	var spread_yy: float = 0.0
	var spread_xy: float = 0.0
	for i in centers.size():
		var offset: Vector2 = centers[i] - centroid
		spread_xx += weights[i] * offset.x * offset.x
		spread_yy += weights[i] * offset.y * offset.y
		spread_xy += weights[i] * offset.x * offset.y

	var angle: float = 0.5 * atan2(2.0 * spread_xy, spread_xx - spread_yy)
	var true_direction := Vector2.from_angle(angle)
	var direction: Vector2 = true_direction if true_direction.x >= 0.0 else -true_direction
	
	# Create the spine
	# Currently straight line, will expand later to do curved
	var start: float = 0.0
	var end: float = 0.0
	for province_id: String in province_list:
		var bounds: Rect2i = db.get_province_bounding_box(province_id)
		var distance_along_axis: float = (db.get_province_center(province_id) - centroid).dot(direction)
		var radius: float = maxf(bounds.size.x, bounds.size.y) * 0.5
		start = minf(start, distance_along_axis - radius)
		end = maxf(end, distance_along_axis + radius)
	var normal := Vector2(-direction.y, direction.x)
	var axis_middle: float = (start + end) * 0.5
	var middle_third_reach: float = (end - start) / 6.0

	var bulge_sum: float = 0.0
	var bulge_weight: float = 0.0
	for i in centers.size():
		var offset: Vector2 = centers[i] - centroid
		if absf(offset.dot(direction) - axis_middle) < middle_third_reach:
			bulge_sum += offset.dot(normal) * weights[i]
			bulge_weight += weights[i]

	var max_bulge: float = (end - start) * MAX_BEND
	var bulge: float = clampf(bulge_sum / bulge_weight, -max_bulge, max_bulge) if bulge_weight > 0.0 else 0.0
	
	var spine_start: Vector2 = centroid + direction * start
	var spine_end: Vector2 = centroid + direction * end
	var control: Vector2 = centroid + direction * axis_middle + normal * bulge * 2.0

	label_spine.add_point(spine_start, Vector2.ZERO, (control - spine_start) * 2.0 / 3.0)
	label_spine.add_point(spine_end, (control - spine_end) * 2.0 / 3.0)
	
	
	# Trim spine so it doesnt overlap other countries + too much ocean
	var max_gap: float = label_spine.get_baked_length() * MAX_GAP_FRACTION
	var last_passable: float = 0.0
	var owned_run := Vector2.ZERO
	var run_start: float = 0.0
	var probe_distance: float = 0.0
	while probe_distance <= label_spine.get_baked_length():
		var probe_point: Vector2 = label_spine.sample_baked(probe_distance)
		var probe_flat_point: Vector2 = (probe_point - map.get_center()) / map.get_factor()
		var pcolor: Color = map.get_pixel_lookup_color(probe_flat_point)
		#var probed_province: String = db.province_color_to_id.get(pcolor, "")
		var probed_province: String = db.get_province_id(pcolor)
		
		var is_our_land: bool = probed_province != "" and db.get_province_owner(probed_province) == country_tag
		var is_passable: bool = is_our_land or (probed_province != "" and db.get_province_type(probed_province) == "lake")
		var is_ocean: bool = probed_province != "" and db.get_province_type(probed_province) == "ocean"
		if is_passable:
			if probe_distance - last_passable > max_gap:
				run_start = probe_distance
			last_passable = probe_distance
			if probe_distance - run_start > owned_run.y - owned_run.x:
				owned_run = Vector2(run_start, probe_distance)
		elif not is_ocean:
			last_passable = -INF
		probe_distance += PROBE_STEP
	var owned_length: float = owned_run.y - owned_run.x
	
	
	# Calculate Label settings
	var usable_length: float = owned_length * LINE_FILL

	var width_at_reference: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, MAX_FONT_SIZE).x
	var font_size: int = clampi(int(MAX_FONT_SIZE * usable_length / width_at_reference), MIN_FONT_SIZE, MAX_FONT_SIZE)

	var glyph_widths := PackedFloat32Array()
	var text_width: float = 0.0
	for character: String in text:
		var glyph_width: float = font.get_char_size(character.unicode_at(0), font_size).x
		glyph_widths.append(glyph_width)
		text_width += glyph_width

	var letter_spacing: float = 0.0
	if text.length() > 1:
		var leftover_room: float = (usable_length - text_width) / (text.length() - 1)
		letter_spacing = clampf(leftover_room, 0.0, MAX_LETTER_SPACING_EM * font_size)
	var laid_out_width: float = text_width + letter_spacing * (text.length() - 1)

	var distance: float = owned_run.x + (owned_length - laid_out_width) * 0.5
	
	
	# Place glyphs(Letters)
	for i in text.length():
		glyph_distances.append(distance + glyph_widths[i] * 0.5)
		add_child(_new_glyph(text[i], font, font_size, font_color))
		distance += glyph_widths[i] + letter_spacing



#PROJECTION CHANGE
func projection_orient(map: Map) -> void:
	var tile_size: Vector2 = map.get_tile_size()
	var globe_radius: float = tile_size.x / TAU

	for i in glyph_distances.size():
		var spine_sample: Transform2D = label_spine.sample_baked_with_rotation(glyph_distances[i])
		var image_point: Vector2 = spine_sample.origin
		var spine_direction: Vector2 = spine_sample.x
		var glyph: Label3D = get_child(i)
		var flat_point: Vector2 = (image_point - map.get_center()) / map.get_factor()
		
		var text_up := Vector2(spine_direction.y, -spine_direction.x)  # image y points down

		var east: Vector3
		var north: Vector3
		var pos: Vector3
		var local_z: Vector3
		var glyph_scale: float = 1.0
		match map.get_projection():
			Map.ProjectionType.FLAT, Map.ProjectionType.REPEATING:
				pos = Vector3(flat_point.x, 0.0, flat_point.y)
				local_z = Vector3.UP
				east = Vector3.RIGHT
				north = Vector3.FORWARD
			Map.ProjectionType.SPHERE:
				var geo: Vector2 = CustomMath.plane_to_geo(flat_point, tile_size)
				pos = CustomMath.geo_to_sphere_point(geo) * globe_radius
				local_z = pos.normalized()
				north = local_z.cross(Vector3.UP.cross(local_z)).normalized()
				east = north.cross(local_z)
				glyph_scale = cos(geo.y)
		var local_x: Vector3 = (east * spine_direction.x - north * spine_direction.y) * glyph_scale
		var local_y: Vector3 = (east * text_up.x - north * text_up.y) * glyph_scale

		glyph.pixel_size = 1.0 / map.get_factor()
		glyph.transform = Transform3D(Basis(local_x, local_y, local_z), pos + local_z * HEIGHT_OFFSET)



func _new_glyph(character: String, font: Font, font_size: int, font_color: Color) -> Label3D:
	var glyph := Label3D.new()
	glyph.text = character
	glyph.font = font
	glyph.font_size = font_size
	glyph.outline_size = 0
	glyph.modulate = font_color
	glyph.shaded = false
	glyph.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	return glyph
