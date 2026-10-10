extends Node3D

class_name CountryLabel3D

# Paradox-style country labels. Owned provinces are clustered by proximity (mainland +
# near islands together, far-off holdings like a Greenland separately), and each cluster
# worth labelling gets its own curved text: a weighted-PCA axis with a gentle quadratic
# bend, trimmed against actual pixel ownership so it never runs into a neighbour, and a
# font size capped by the trimmed path length and the room around it. Wide countries
# spread their letters (tracking) instead of growing them; countries too small for their
# name fall back to the tag, then to no label at all.
#
# Pixels come in three classes: the country's OWN land, FREE space (water and unowned
# land — labels may overhang it, Paradox style: Greece's name runs across the Aegean),
# and FOREIGN land (other countries — labels stop for it almost immediately).

enum PixelClass { OWN, FREE, FOREIGN }

# Labels never fall back to tags or disappear for want of room: the name just shrinks,
# and this is the smallest it may get.
const MIN_FONT_SIZE: int = 4
const MAX_FONT_SIZE: int = 220
# Floor for the measured room around the path, so a razor-thin spot (or a thickness sample
# landing on a border crossing) can only shrink the label, never erase it.
const MIN_HALF_THICKNESS: float = 6.0
const MAX_SAGITTA_RATIO: float = 0.15
# Plane spans 500x250 world units mapped to a 5000x2500 lookup image,
# i.e. 1 pixel = 0.1 world units, centred on origin.
const PIXEL_TO_WORLD: float = 0.1
const PROVINCE_IMAGE_HALF_SIZE: Vector2 = Vector2(2500.0, 1250.0)
# Lift the text slightly so it doesn't z-fight the map plane.
const HEIGHT_OFFSET: float = 0.05

# Provinces whose pixel_bounds rectangles are within this gap of each other merge into one
# cluster; anything further apart is a separate landmass label-wise. Rect gaps stay tight
# for big irregular provinces, where bounding-circle radii would bridge whole neighbours
# (an Alaska reaching the US mainland across Canada). 40 splits a Norway from its Svalbard
# — whose weight dragged the whole label axis — while island chains hold together;
# verified against the real province image, where 40 vs 60 changes Norway alone.
const CLUSTER_GAP: float = 40.0
# A marched span below this fraction of the cluster's axis extent AND below the absolute
# cap means the fitted curve can't follow the landmass (an arc like a Japan): that cluster
# falls back to the spine path through its provinces. Both conditions matter: healthy
# countries measure 0.5+ of their extent, and a big country with far-flung peninsulas (a
# Mexico, whose Baja and Yucatan inflate the extent) can dip under the ratio while its
# marched path is still hundreds of pixels of perfectly good label room.
const ARC_SPAN_RATIO: float = 0.35
const ARC_SPAN_MAX: float = 150.0
# Spine fallback: bins along the axis, Laplacian relax passes, Chaikin passes, and how far
# the ends stretch toward the cluster's extreme provinces.
const SPINE_BINS: int = 8
const SPINE_RELAX_ITERATIONS: int = 4
const SPINE_SMOOTH_ITERATIONS: int = 2
const END_REACH_FACTOR: float = 0.6
# Secondary clusters need at least this many pixels of area to earn their own label.
const MIN_SECONDARY_CLUSTER_AREA: float = 4000.0
# Marching step, the widest FREE run (straits, fjords, unowned land) a label may cross,
# and the tiny FOREIGN run tolerated so a 1-2 pixel border wiggle doesn't cut a path.
const MARCH_STEP: float = 3.0
const FREE_GAP_MAX: float = 45.0
const FOREIGN_GAP_MAX: float = 6.0
# Pull trimmed path ends back in from where the march stopped.
const END_MARGIN: float = 10.0
# Fractions of the available room the text actually uses.
const WIDTH_FILL: float = 0.85
const HEIGHT_FILL: float = 2.0  # font size per pixel of half-thickness
# Letter spacing may grow up to this many em beyond natural advance on wide countries.
const MAX_TRACKING_EM: float = 1.2
# Residual slope allowed on top of the PCA axis; the axis already carries the direction.
const MAX_BEND_SLOPE: float = 0.35
const REFERENCE_FONT_SIZE: int = 64

@export var label_settings: LabelSettings

var country_name: String = ""

var _image: Image = null
var _db: Database = null
var _country: Country = null
var _class_cache: Dictionary[int, PixelClass] = {}


func setup(country: Country, province_image: Image, database: Database) -> void:
	name = country.tag
	country_name = country.base_name
	_image = province_image
	_db = database


func refresh(country: Country) -> void:
	country_name = country.base_name
	for child: Node in get_children():
		child.queue_free()
	if country.tag == "NNN" or _image == null or label_settings == null or label_settings.font == null:
		return
	# Ownership changed since the last refresh; cached pixel classes may be stale.
	_country = country
	_class_cache.clear()

	# Provinces need a placed center and measured pixels; area-less ones would also
	# zero the weighted centroid math.
	var placeable: Array[Province] = []
	for province: Province in country.owned_provinces:
		if province.center != Vector2i(0, 0) and province.pixel_bounds.has_area():
			placeable.append(province)
	if placeable.is_empty():
		return

	var clusters: Array[Array] = _cluster_provinces(placeable)
	clusters.sort_custom(
		func(a: Array, b: Array) -> bool: return _cluster_area(a) > _cluster_area(b)
	)
	# The capital marks the mainland: its cluster is the primary label even when a colonial
	# holding (a Greenland) out-sizes it. The rest stay area-sorted for the threshold below.
	if country.capital != null:
		for i in range(clusters.size()):
			if clusters[i].has(country.capital):
				clusters.insert(0, clusters.pop_at(i))
				break

	for i in range(clusters.size()):
		if i > 0 and _cluster_area(clusters[i]) < MIN_SECONDARY_CLUSTER_AREA:
			break
		_build_cluster_label(country, clusters[i])


# --- Clustering ---

# Union-find over the provinces: two provinces join a cluster when the gap between their
# pixel_bounds is at most CLUSTER_GAP, so chains of small islands link up into one
# mainland cluster while distant holdings stay separate.
func _cluster_provinces(provinces: Array[Province]) -> Array[Array]:
	var n: int = provinces.size()
	var parent: PackedInt32Array = PackedInt32Array()
	parent.resize(n)
	for i in range(n):
		parent[i] = i
	for i in range(n):
		var bounds: Rect2i = provinces[i].pixel_bounds
		for j in range(i + 1, n):
			if _rect_gap(bounds, provinces[j].pixel_bounds) <= CLUSTER_GAP:
				_union(parent, i, j)
	var by_root: Dictionary[int, Array] = {}
	for i in range(n):
		var root: int = _find(parent, i)
		if not by_root.has(root):
			by_root[root] = []
		by_root[root].append(provinces[i])
	var clusters: Array[Array] = []
	for cluster: Array in by_root.values():
		clusters.append(cluster)
	return clusters


static func _find(parent: PackedInt32Array, i: int) -> int:
	var root: int = i
	while parent[root] != root:
		root = parent[root]
	while parent[i] != root:
		var next: int = parent[i]
		parent[i] = root
		i = next
	return root


static func _union(parent: PackedInt32Array, a: int, b: int) -> void:
	parent[_find(parent, a)] = _find(parent, b)


# Shortest distance between two rectangles' edges; 0 when they touch or overlap.
static func _rect_gap(a: Rect2i, b: Rect2i) -> float:
	var dx: int = maxi(0, maxi(b.position.x - a.end.x, a.position.x - b.end.x))
	var dy: int = maxi(0, maxi(b.position.y - a.end.y, a.position.y - b.end.y))
	return Vector2(dx, dy).length()


static func _province_radius(province: Province) -> float:
	return maxf(province.pixel_bounds.size.x, province.pixel_bounds.size.y) * 0.5


static func _province_area(province: Province) -> float:
	return float(province.pixel_bounds.get_area())


static func _cluster_area(cluster: Array) -> float:
	var total: float = 0.0
	for province: Province in cluster:
		total += _province_area(province)
	return total


# --- Per-cluster label construction ---

func _build_cluster_label(country: Country, cluster: Array) -> void:
	var fitted: Array = _fit_path(country, cluster)
	var path: PackedVector2Array = fitted[0]
	var cluster_half_spread: float = fitted[1]
	if path.size() < 2:
		return
	var path_len: float = 0.0
	for i in range(path.size() - 1):
		path_len += path[i].distance_to(path[i + 1])
	if path_len < 4.0:
		return

	# Letter height is capped by the room around the path AND by the cluster's own spread
	# across its axis: an archipelago (a Japan) has open sea for room, but its name should
	# stay proportionate to the island chain, not balloon to the free-space limit.
	var half_thickness: float = minf(_measure_half_thickness(path), cluster_half_spread)
	half_thickness = maxf(half_thickness, MIN_HALF_THICKNESS)
	var font: Font = label_settings.font
	var font_size: int = _fit_font_size(font, country_name, path_len, half_thickness)
	if font_size <= 0:
		return
	_place_glyphs(country_name, font, font_size, path, path_len)


# Font size that fits the text inside the path length (width) and the room around the
# path (height), floored at MIN_FONT_SIZE — names shrink, they never vanish. Only an
# empty name yields 0.
func _fit_font_size(font: Font, text: String, path_len: float, half_thickness: float) -> int:
	var advance_ref: float = _total_advance(font, text, REFERENCE_FONT_SIZE)
	if advance_ref <= 0.0:
		return 0
	var by_width: int = int(float(REFERENCE_FONT_SIZE) * path_len * WIDTH_FILL / advance_ref)
	var by_height: int = int(half_thickness * HEIGHT_FILL)
	return clampi(mini(by_width, by_height), MIN_FONT_SIZE, MAX_FONT_SIZE)


static func _total_advance(font: Font, text: String, font_size: int) -> float:
	var total: float = 0.0
	for i in range(text.length()):
		total += font.get_char_size(text.unicode_at(i), font_size).x
	return total


func _place_glyphs(text: String, font: Font, font_size: int, path: PackedVector2Array, path_len: float) -> void:
	var curve: Curve3D = Curve3D.new()
	for p: Vector2 in path:
		curve.add_point(_pixel_to_world(p))
	var length_world: float = curve.get_baked_length()
	if length_world <= 0.0:
		return

	var widths: PackedFloat32Array = PackedFloat32Array()
	var total_width_world: float = 0.0
	for i in range(text.length()):
		var w_world: float = font.get_char_size(text.unicode_at(i), font_size).x * PIXEL_TO_WORLD
		widths.append(w_world)
		total_width_world += w_world

	# Spread letters into leftover room, Paradox style, but never past MAX_TRACKING_EM.
	var tracking: float = 0.0
	if text.length() > 1:
		var leftover: float = length_world * WIDTH_FILL - total_width_world
		var max_tracking: float = MAX_TRACKING_EM * float(font_size) * PIXEL_TO_WORLD
		tracking = clampf(leftover / float(text.length() - 1), 0.0, max_tracking)
	var laid_width: float = total_width_world + tracking * float(text.length() - 1)

	var offset: float = (length_world - laid_width) * 0.5
	for i in range(text.length()):
		var advance: float = widths[i]
		var glyph_offset: float = clampf(offset + advance * 0.5, 0.0, length_world)
		var pos: Vector3 = curve.sample_baked(glyph_offset)
		pos.y += HEIGHT_OFFSET

		var ahead: float = minf(glyph_offset + 0.01, length_world)
		var behind: float = maxf(glyph_offset - 0.01, 0.0)
		var tangent: Vector3 = curve.sample_baked(ahead) - curve.sample_baked(behind)
		if tangent.length_squared() < 1e-12:
			tangent = Vector3.RIGHT
		tangent = tangent.normalized()

		# Lay flat on XZ plane: local X follows the tangent, local Z is world up
		# so the text faces the camera looking down at the map.
		var local_x: Vector3 = tangent
		var local_z: Vector3 = Vector3.UP
		var local_y: Vector3 = local_z.cross(local_x).normalized()

		var glyph: Label3D = Label3D.new()
		glyph.text = text[i]
		glyph.font = font
		glyph.font_size = font_size
		glyph.outline_size = 0  # Label3D defaults to 12; 0 disables the outline.
		glyph.modulate = label_settings.font_color
		glyph.pixel_size = PIXEL_TO_WORLD
		glyph.shaded = false
		glyph.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		# Keep alpha_cut at its default (ALPHA_CUT_DISABLED): the opaque pre-pass mode
		# suppresses the Label3D outline, and these glyphs lie flat above the map with
		# nothing transparent to sort against.
		glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glyph.transform = Transform3D(Basis(local_x, local_y, local_z), pos)
		add_child(glyph)

		offset += advance + tracking


static func _pixel_to_world(p: Vector2) -> Vector3:
	return Vector3(
		(p.x - PROVINCE_IMAGE_HALF_SIZE.x) * PIXEL_TO_WORLD,
		0.0,
		(p.y - PROVINCE_IMAGE_HALF_SIZE.y) * PIXEL_TO_WORLD,
	)


# --- Path fitting (in lookup-image pixel space) ---

# Weighted-PCA axis through the cluster with a curvature-clamped quadratic bend, marched
# outward from the centroid in both directions and trimmed where it hits foreign land
# (free space up to FREE_GAP_MAX is crossed, so island chains and fjords don't cut it).
# Returns [PackedVector2Array points, float cluster_half_spread]; the spread is how far
# the cluster's land reaches from the fitted curve, used to bound the letter height.
func _fit_path(country: Country, cluster: Array) -> Array:
	var axis: Array = _cluster_axis(cluster)
	var centroid: Vector2 = axis[0]
	var dir: Vector2 = axis[1]
	var normal: Vector2 = Vector2(-dir.y, dir.x)

	# Cluster extent along the axis bounds the march so it can't run down a neighbour.
	var u_min: float = 0.0
	var u_max: float = 0.0
	for province: Province in cluster:
		var u: float = (Vector2(province.center) - centroid).dot(dir)
		var r: float = _province_radius(province)
		u_min = minf(u_min, u - r)
		u_max = maxf(u_max, u + r)

	# Bend v(u) over the axis frame. Only the CURVATURE is taken from the quadratic fit,
	# clamped like a sagitta limit; slope and offset are then refit given that curvature.
	# (Small clusters fit near-exact quadratics with wild coefficients — clamping c while
	# keeping its a and b strands the path on the wild line and loses the whole label.)
	var uv: PackedVector2Array = _cluster_uv(cluster, centroid, dir)
	var c: float = _fit_curvature(uv)
	var width: float = u_max - u_min
	if width > 0.0:
		var max_c: float = 4.0 * MAX_SAGITTA_RATIO / width
		c = clampf(c, -max_c, max_c)
	var ab: Vector2 = _fit_line_given_curvature(uv, c)
	if absf(ab.y) > MAX_BEND_SLOPE:
		ab.y = clampf(ab.y, -MAX_BEND_SLOPE, MAX_BEND_SLOPE)
		ab.x = _mean_offset_given(uv, ab.y, c)
	var coeffs: Vector3 = Vector3(ab.x, ab.y, c)

	var largest: Province = cluster[0]
	for province: Province in cluster:
		if _province_area(province) > _province_area(largest):
			largest = province

	# Crescent-shaped clusters can put the centroid outside the country; re-anchor the
	# curve through the largest province's center so the march starts on owned ground.
	var anchor_u: float = 0.0
	var at_zero: Vector2 = centroid + normal * coeffs.x
	if _class_at(at_zero) != PixelClass.OWN:
		var q: Vector2 = Vector2(largest.center) - centroid
		anchor_u = q.dot(dir)
		coeffs.x = q.dot(normal) - coeffs.y * anchor_u - coeffs.z * anchor_u * anchor_u

	# How far the cluster's land reaches from the fitted curve: the max residual plus that
	# province's own radius. This is the archipelago height bound.
	var half_spread: float = 0.0
	for k in range(uv.size()):
		var p: Vector2 = uv[k]
		var residual: float = absf(p.y - (coeffs.x + coeffs.y * p.x + coeffs.z * p.x * p.x))
		half_spread = maxf(half_spread, residual + _province_radius(cluster[k]))

	# GDScript lambdas capture by value, so coeffs must be final before this line.
	var sample: Callable = func(u: float) -> Vector2:
		return centroid + dir * u + normal * (coeffs.x + coeffs.y * u + coeffs.z * u * u)

	var u_hi: float = _march_limit(sample, anchor_u, u_max)
	var u_lo: float = _march_limit(sample, anchor_u, u_min)
	# A collapsed span means the quadratic can't follow this landmass (an island arc, a
	# bent coast): that cluster gets the spine path instead. Healthy clusters march 50%+
	# of their extent and never come through here.
	if u_hi - u_lo < (u_max - u_min) * ARC_SPAN_RATIO and u_hi - u_lo < ARC_SPAN_MAX:
		return _spine_path(cluster, centroid, dir, largest, u_min, u_max)
	# Proportional end margin, so short paths on small countries aren't eaten whole.
	var margin: float = minf(END_MARGIN, (u_hi - u_lo) * 0.1)
	u_hi -= margin
	u_lo += margin

	var points: PackedVector2Array = PackedVector2Array()
	var samples: int = 24
	for i in range(samples + 1):
		points.append(sample.call(lerpf(u_lo, u_hi, float(i) / float(samples))))
	return [points, half_spread]


# Fallback path for clusters the quadratic cannot serve: a smoothed polyline through the
# area-weighted centers of bins along the axis, which follows the landmass' actual bend.
# Returns the same [points, half_spread] pair as _fit_path, with the spread re-measured
# against the spine so archipelago letter height stays proportionate to the chain.
func _spine_path(cluster: Array, centroid: Vector2, dir: Vector2, largest: Province, u_min: float, u_max: float) -> Array:
	if u_max - u_min < 1.0:
		# Single province or a degenerate stack: a short straight run across the largest.
		var half_run: float = clampf(_province_radius(largest), 12.0, 60.0)
		var run_center: Vector2 = Vector2(largest.center)
		var run: PackedVector2Array = PackedVector2Array(
				[run_center - dir * half_run, run_center + dir * half_run])
		return [run, _spread_from(cluster, run)]

	# Area-weighted center of each occupied bin along the axis. u_min and u_max both map
	# into valid bins, so at least two bins are occupied.
	var bin_sum: Array[Vector2] = []
	var bin_weight: PackedFloat32Array = PackedFloat32Array()
	bin_sum.resize(SPINE_BINS)
	bin_weight.resize(SPINE_BINS)
	for i in range(SPINE_BINS):
		bin_sum[i] = Vector2.ZERO
	for province: Province in cluster:
		var u: float = (Vector2(province.center) - centroid).dot(dir)
		var t: float = clampf((u - u_min) / (u_max - u_min), 0.0, 1.0)
		var b: int = clampi(int(t * float(SPINE_BINS)), 0, SPINE_BINS - 1)
		var w: float = _province_area(province)
		bin_sum[b] += Vector2(province.center) * w
		bin_weight[b] += w
	var spine: PackedVector2Array = PackedVector2Array()
	for i in range(SPINE_BINS):
		if bin_weight[i] > 0.0:
			spine.append(bin_sum[i] / bin_weight[i])
	if spine.size() < 2:
		return _spine_path(cluster, centroid, dir, largest, 0.0, 0.0)

	# Stretch the ends toward the cluster's extreme provinces so their land carries text.
	var head: Vector2 = (spine[0] - spine[1]).normalized()
	var head_reach: float = (spine[0] - centroid).dot(dir) - u_min
	spine[0] += head * absf(head_reach) * END_REACH_FACTOR
	var tail: Vector2 = (spine[spine.size() - 1] - spine[spine.size() - 2]).normalized()
	var tail_reach: float = u_max - (spine[spine.size() - 1] - centroid).dot(dir)
	spine[spine.size() - 1] += tail * absf(tail_reach) * END_REACH_FACTOR

	# Relax (cancel bin zigzag), then Chaikin (round what remains).
	for _i in range(SPINE_RELAX_ITERATIONS):
		var relaxed: PackedVector2Array = spine.duplicate()
		for i in range(1, spine.size() - 1):
			relaxed[i] = (spine[i - 1] + spine[i] * 2.0 + spine[i + 1]) * 0.25
		spine = relaxed
	for _i in range(SPINE_SMOOTH_ITERATIONS):
		spine = _chaikin_pinned(spine)

	return [spine, _spread_from(cluster, spine)]


# Chaikin corner cutting with pinned endpoints.
static func _chaikin_pinned(pts: PackedVector2Array) -> PackedVector2Array:
	var n: int = pts.size()
	if n < 3:
		return pts
	var out: PackedVector2Array = PackedVector2Array()
	out.append(pts[0])
	for i in range(n - 1):
		out.append(pts[i] * 0.75 + pts[i + 1] * 0.25)
		out.append(pts[i] * 0.25 + pts[i + 1] * 0.75)
	out.append(pts[n - 1])
	return out


# How far the cluster's land reaches from the spine: the max over provinces of their
# center's distance to the polyline plus their own radius.
static func _spread_from(cluster: Array, spine: PackedVector2Array) -> float:
	var spread: float = 0.0
	for province: Province in cluster:
		var center: Vector2 = Vector2(province.center)
		var best: float = INF
		for i in range(spine.size() - 1):
			best = minf(best, _point_segment_distance(center, spine[i], spine[i + 1]))
		spread = maxf(spread, best + _province_radius(province))
	return spread


static func _point_segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var len2: float = ab.length_squared()
	if len2 < 0.000001:
		return p.distance_to(a)
	var t: float = clampf((p - a).dot(ab) / len2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


# Marches from start_u toward bound_u, returning the last u still on own land. Runs of
# FREE pixels up to FREE_GAP_MAX are crossed; FOREIGN land stops the march after at most
# FOREIGN_GAP_MAX (a border-wiggle allowance).
func _march_limit(sample: Callable, start_u: float, bound_u: float) -> float:
	var step: float = MARCH_STEP if bound_u >= start_u else -MARCH_STEP
	var last_inside: float = start_u
	var off_run: float = 0.0
	var foreign_run: float = 0.0
	var u: float = start_u
	while absf(u - start_u) <= absf(bound_u - start_u):
		var p: Vector2 = sample.call(u)
		match _class_at(p):
			PixelClass.OWN:
				last_inside = u
				off_run = 0.0
				foreign_run = 0.0
			PixelClass.FREE:
				off_run += MARCH_STEP
				foreign_run = 0.0
				if off_run > FREE_GAP_MAX:
					break
			PixelClass.FOREIGN:
				off_run += MARCH_STEP
				foreign_run += MARCH_STEP
				if foreign_run > FOREIGN_GAP_MAX or off_run > FREE_GAP_MAX:
					break
		u += step
	return last_inside


# Half the room available for letter height: the distance from the path to the nearest
# FOREIGN land, water and unowned space being fair game to overhang. Sampled over the
# middle stretch where the glyphs sit; the 2nd-smallest sample is used so a single tight
# spot (an isthmus, one border-hugging point) can't erase the whole label.
func _measure_half_thickness(path: PackedVector2Array) -> float:
	var values: PackedFloat32Array = PackedFloat32Array()
	var samples: int = 9
	for i in range(samples):
		var t: float = lerpf(0.15, 0.85, float(i) / float(samples - 1))
		var idx: float = t * float(path.size() - 1)
		var lo: int = int(idx)
		var hi: int = mini(lo + 1, path.size() - 1)
		var p: Vector2 = path[lo].lerp(path[hi], idx - float(lo))
		var tangent: Vector2 = (path[hi] - path[maxi(lo - 1, 0)]).normalized()
		var normal: Vector2 = Vector2(-tangent.y, tangent.x)
		values.append(minf(
			_march_thickness(p, normal),
			_march_thickness(p, -normal),
		))
	values.sort()
	return values[1] if values.size() > 1 else values[0]


func _march_thickness(from: Vector2, direction: Vector2) -> float:
	var max_reach: float = float(MAX_FONT_SIZE)
	var foreign_run: float = 0.0
	var d: float = 0.0
	while d <= max_reach:
		if _class_at(from + direction * d) == PixelClass.FOREIGN:
			foreign_run += MARCH_STEP
			if foreign_run > FOREIGN_GAP_MAX:
				return maxf(d - foreign_run, 0.0)
		else:
			foreign_run = 0.0
		d += MARCH_STEP
	return max_reach


# Weighted PCA of the cluster's centers: [centroid: Vector2, direction: Vector2]. The
# direction is flipped to read left-to-right (top-to-bottom for perfectly vertical shapes).
static func _cluster_axis(cluster: Array) -> Array:
	var total_weight: float = 0.0
	var centroid: Vector2 = Vector2.ZERO
	for province: Province in cluster:
		var w: float = _province_area(province)
		centroid += Vector2(province.center) * w
		total_weight += w
	centroid /= total_weight

	var sxx: float = 0.0
	var sxy: float = 0.0
	var syy: float = 0.0
	for province: Province in cluster:
		var w: float = _province_area(province)
		var q: Vector2 = Vector2(province.center) - centroid
		sxx += w * q.x * q.x
		sxy += w * q.x * q.y
		syy += w * q.y * q.y

	var dir: Vector2 = Vector2.RIGHT
	if cluster.size() > 1 and (absf(sxy) > 1e-6 or absf(sxx - syy) > 1e-6):
		var angle: float = 0.5 * atan2(2.0 * sxy, sxx - syy)
		dir = Vector2(cos(angle), sin(angle))
	if dir.x < 0.0 or (dir.x == 0.0 and dir.y < 0.0):
		dir = -dir
	return [centroid, dir]


# Cluster centers projected into the axis frame: x = along dir (u), y = across (v).
static func _cluster_uv(cluster: Array, centroid: Vector2, dir: Vector2) -> PackedVector2Array:
	var normal: Vector2 = Vector2(-dir.y, dir.x)
	var uv: PackedVector2Array = PackedVector2Array()
	for province: Province in cluster:
		var q: Vector2 = Vector2(province.center) - centroid
		uv.append(Vector2(q.dot(dir), q.dot(normal)))
	return uv


# Curvature c of the least-squares v = a + b*u + c*u^2. Only c is used — the matching a
# and b are discarded and refit after clamping (see _fit_path).
static func _fit_curvature(uv: PackedVector2Array) -> float:
	if uv.size() < 3:
		return 0.0
	var n: float = float(uv.size())
	var sx: float = 0.0
	var sx2: float = 0.0
	var sx3: float = 0.0
	var sx4: float = 0.0
	var sy: float = 0.0
	var sxy: float = 0.0
	var sx2y: float = 0.0
	for p: Vector2 in uv:
		var x2: float = p.x * p.x
		sx += p.x
		sx2 += x2
		sx3 += x2 * p.x
		sx4 += x2 * x2
		sy += p.y
		sxy += p.x * p.y
		sx2y += x2 * p.y
	# Cramer's rule on the 3x3 normal-equation matrix for v = a + b*u + c*u^2.
	var det: float = n * (sx2 * sx4 - sx3 * sx3) \
			- sx * (sx * sx4 - sx3 * sx2) \
			+ sx2 * (sx * sx3 - sx2 * sx2)
	if absf(det) < 1e-9:
		return 0.0
	var det_c: float = n * (sx2 * sx2y - sxy * sx3) \
			- sx * (sx * sx2y - sxy * sx2) \
			+ sy * (sx * sx3 - sx2 * sx2)
	return det_c / det


# Least-squares a and b of v - c*u^2 = a + b*u: the best line given a fixed curvature.
static func _fit_line_given_curvature(uv: PackedVector2Array, c: float) -> Vector2:
	var n: float = float(uv.size())
	if n < 1.0:
		return Vector2.ZERO
	var su: float = 0.0
	var su2: float = 0.0
	var sy: float = 0.0
	var suy: float = 0.0
	for p: Vector2 in uv:
		var y: float = p.y - c * p.x * p.x
		su += p.x
		su2 += p.x * p.x
		sy += y
		suy += p.x * y
	var denom: float = n * su2 - su * su
	if absf(denom) < 1e-9:
		return Vector2(sy / n, 0.0)
	var b: float = (n * suy - su * sy) / denom
	return Vector2((sy - b * su) / n, b)


# Best offset a given fixed slope and curvature (used after clamping the slope).
static func _mean_offset_given(uv: PackedVector2Array, b: float, c: float) -> float:
	var total: float = 0.0
	for p: Vector2 in uv:
		total += p.y - b * p.x - c * p.x * p.x
	return total / float(uv.size())


# --- Pixel classification ---

func _class_at(p: Vector2) -> PixelClass:
	var x: int = int(p.x)
	var y: int = int(p.y)
	if x < 0 or y < 0 or x >= _image.get_width() or y >= _image.get_height():
		return PixelClass.FOREIGN  # Off-map: stop marches at the edge.
	var color: Color = _image.get_pixel(x, y)
	var key: int = (roundi(color.r * 255.0) << 16) | (roundi(color.g * 255.0) << 8) | roundi(color.b * 255.0)
	if _class_cache.has(key):
		return _class_cache[key]
	var result: PixelClass = PixelClass.FREE
	var province: Province = _db.color_to_province.get(color)
	if province != null and province.type == Province.Type.LAND:
		var owner: Country = province.province_owner
		if owner == _country:
			result = PixelClass.OWN
		elif owner != null and owner.tag != "NNN":
			result = PixelClass.FOREIGN
	_class_cache[key] = result
	return result
