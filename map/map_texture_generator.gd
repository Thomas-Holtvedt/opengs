
class_name MapTextureGenerator

# Border levels an SDF is built for; every map mode fades along exactly one of these
# (POLITICAL and IDEOLOGY share COUNTRY — see MapMode.sdf_level).
enum SdfLevel { COUNTRY, TERRITORY, PROVINCE, TERRAIN }
const SDF_LEVEL_COUNT: int = 4

const NEIGHBOR_OFFSETS: Array[Vector2i] = [
	Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)
]
# Max SDF distance any shader uniform reads (region_fade_* etc). Bounded refreshes pad
# their dirty rect by this, so it must stay >= the largest such uniform value.
const SDF_AFFECT_RANGE: int = 128


# One SDF pipeline per border level.
# border_image exists only so cold gen can write the L8 mask into the disk cache; the shader
# never samples it, so it is never uploaded as a texture. The SDF image is kept so partial
# JFA results can be blitted in before re-uploading. border_bytes is the raw L8 mask; byte
# writes are ~50x faster than Image.set_pixel in GDScript, and only this layer's own worker
# mutates them. dirty_box accumulates mask mutations awaiting refresh (no area = nothing
# pending); worker_busy is true while a task is in flight, and regions arriving meanwhile
# accumulate in pending_box and run as a follow-up task.
class SdfLayer:
	var level: int
	var border_image: Image
	var border_bytes: PackedByteArray
	var sdf_image: Image
	var sdf_texture: ImageTexture
	var dirty_box: Rect2i
	var worker_busy: bool = false
	var pending_box: Rect2i

	func _init(p_level: int) -> void:
		level = p_level


# Region-identity memo for one mask pass. Never persisted: ownership, territory membership
# and terrain can all change between passes, so each pass interns fresh ids.
class RegionIdMemo:
	# Packed RGB -> per-level region ids (Vector4i indexed by SdfLevel); -1 = no region.
	var ids: Dictionary[int, Vector4i] = {}
	var country_ids: Dictionary[Country, int] = {}
	var territory_ids: Dictionary[Territory, int] = {}


var lookup_texture: ImageTexture
var layers: Array[SdfLayer] = []

# Injected once; workers only read provinces/ownership from it, never mutate.
var db: Database

var province_image: Image
var width: int
var height: int
var src_data: PackedByteArray
var bpp: int
var src_stride: int

var cache: MapTextureCache


func _init(p_province_image: Image, p_db: Database) -> void:
	province_image = p_province_image
	db = p_db
	width = province_image.get_width()
	height = province_image.get_height()
	src_data = province_image.get_data()
	@warning_ignore("integer_division")
	bpp = src_data.size() / (width * height)
	src_stride = width * bpp
	for level: int in range(SDF_LEVEL_COUNT):
		layers.append(SdfLayer.new(level))
	cache = MapTextureCache.new(src_data)


func sdf_texture(level: SdfLevel) -> ImageTexture:
	return layers[level].sdf_texture


func create_map_textures() -> void:
	if cache.available:
		print("Loading Map from cache - Start")
		_load_from_cache()
		print("Loading Map from cache - End")
	else:
		print("Generating Map - Start")
		_generate()
		print("Generating Map - End")


func _load_from_cache() -> void:
	lookup_texture = ImageTexture.create_from_image(cache.load_lookup())
	for layer: SdfLayer in layers:
		layer.border_image = cache.load_border(layer.level)
		layer.border_bytes = layer.border_image.get_data()
		layer.sdf_image = cache.load_sdf(layer.level)
		layer.sdf_texture = ImageTexture.create_from_image(layer.sdf_image)
	cache.load_color_map(db)
	_apply_province_bounds(cache.load_province_bounds())


# Keys are packed RGB province colors ((r << 16) | (g << 8) | b).
func _apply_province_bounds(province_bounds: Dictionary) -> void:
	for key: int in province_bounds:
		var color: Color = Color(
				((key >> 16) & 0xFF) / 255.0, ((key >> 8) & 0xFF) / 255.0, (key & 0xFF) / 255.0)
		var province: Province = db.color_to_province.get(color)
		if province != null:
			province.pixel_bounds = province_bounds[key]


func _generate() -> void:
	var lut_size: int = width * height * 2
	var lut_stride: int = width * 2
	var border_size: int = width * height

	var lut_data: PackedByteArray = PackedByteArray()
	lut_data.resize(lut_size)
	var masks: Array[PackedByteArray] = []
	for layer: SdfLayer in layers:
		var mask: PackedByteArray = PackedByteArray()
		mask.resize(border_size)
		masks.append(mask)

	var color_key_to_lookup: Dictionary[int, Vector2i] = {}
	var color_map_r: int = 0
	var color_map_g: int = 0
	var region_memo: RegionIdMemo = RegionIdMemo.new()

	# Per-province pixel bounds, accumulated per lookup index (lookup.y * 256 + lookup.x).
	# Packed arrays instead of a Dictionary keep the per-pixel cost to compares.
	var bounds_min_x: PackedInt32Array = PackedInt32Array()
	bounds_min_x.resize(65536)
	bounds_min_x.fill(width)
	var bounds_min_y: PackedInt32Array = PackedInt32Array()
	bounds_min_y.resize(65536)
	bounds_min_y.fill(height)
	var bounds_max_x: PackedInt32Array = PackedInt32Array()
	bounds_max_x.resize(65536)
	bounds_max_x.fill(-1)
	var bounds_max_y: PackedInt32Array = PackedInt32Array()
	bounds_max_y.resize(65536)
	bounds_max_y.fill(-1)

	for y in range(height):
		for x in range(width):
			var src_idx: int = y * src_stride + x * bpp
			var lut_idx: int = y * lut_stride + x * 2
			var border_idx: int = y * width + x
			var r: int = src_data[src_idx]
			var g: int = src_data[src_idx + 1]
			var b: int = src_data[src_idx + 2]
			var key: int = (r << 16) | (g << 8) | b

			if not color_key_to_lookup.has(key):
				color_key_to_lookup[key] = Vector2i(color_map_r, color_map_g)
				db.province_color_to_lookup[Color(r / 255.0, g / 255.0, b / 255.0)] = Color(color_map_r / 255.0, color_map_g / 255.0, 0.0)
				color_map_r += 1
				if color_map_r == 256:
					color_map_r = 0
					color_map_g += 1

			var lookup: Vector2i = color_key_to_lookup[key]
			lut_data[lut_idx] = lookup.x
			lut_data[lut_idx + 1] = lookup.y

			var bounds_idx: int = lookup.y * 256 + lookup.x
			if x < bounds_min_x[bounds_idx]:
				bounds_min_x[bounds_idx] = x
			if x > bounds_max_x[bounds_idx]:
				bounds_max_x[bounds_idx] = x
			if y < bounds_min_y[bounds_idx]:
				bounds_min_y[bounds_idx] = y
			if y > bounds_max_y[bounds_idx]:
				bounds_max_y[bounds_idx] = y

			var ids: Vector4i = _region_ids(r, g, b, region_memo)
			var border_flags: int = _border_flags(x, y, src_idx, ids, region_memo)
			for level: int in range(SDF_LEVEL_COUNT):
				masks[level][border_idx] = 0 if (border_flags >> level) & 1 else 255

	var lut_image: Image = Image.create_from_data(width, height, false, Image.FORMAT_RG8, lut_data)
	lookup_texture = ImageTexture.create_from_image(lut_image)
	for layer: SdfLayer in layers:
		layer.border_bytes = masks[layer.level]
		layer.border_image = Image.create_from_data(width, height, false, Image.FORMAT_L8, masks[layer.level])
		print("  %s SDF (GPU JFA) - Start" % SdfLevel.keys()[layer.level].capitalize())
		layer.sdf_image = MapTextureSDF.build_sdf(masks[layer.level], width, height)
		print("  %s SDF (GPU JFA) - End" % SdfLevel.keys()[layer.level].capitalize())
		layer.sdf_texture = ImageTexture.create_from_image(layer.sdf_image)

	var province_bounds: Dictionary[int, Rect2i] = {}
	for key: int in color_key_to_lookup:
		var lookup: Vector2i = color_key_to_lookup[key]
		var bounds_idx: int = lookup.y * 256 + lookup.x
		if bounds_max_x[bounds_idx] < 0:
			continue
		province_bounds[key] = Rect2i(
				bounds_min_x[bounds_idx], bounds_min_y[bounds_idx],
				bounds_max_x[bounds_idx] - bounds_min_x[bounds_idx] + 1,
				bounds_max_y[bounds_idx] - bounds_min_y[bounds_idx] + 1)
	_apply_province_bounds(province_bounds)

	cache.save(lut_image, _border_images(), _sdf_images(), province_bounds, db)


func _border_images() -> Array[Image]:
	var images: Array[Image] = []
	for layer: SdfLayer in layers:
		images.append(layer.border_image)
	return images


func _sdf_images() -> Array[Image]:
	var images: Array[Image] = []
	for layer: SdfLayer in layers:
		images.append(layer.sdf_image)
	return images


# Only tracks the dirty region; the mask rewrite happens on the layer's worker task.
func update_borders(level: SdfLevel, box: Rect2i, refresh: bool = true) -> void:
	var layer: SdfLayer = layers[level]
	var clamped: Rect2i = box.intersection(Rect2i(0, 0, width, height))
	if not clamped.has_area():
		return
	layer.dirty_box = clamped if not layer.dirty_box.has_area() else layer.dirty_box.merge(clamped)
	if refresh:
		refresh_sdf(level)


# Hands the accumulated dirty region to a worker task and returns immediately; the visible
# fade band updates once the deferred apply runs on a later main-thread frame.
func refresh_sdf(level: SdfLevel) -> void:
	var layer: SdfLayer = layers[level]
	if not layer.dirty_box.has_area():
		return
	var dirty_box: Rect2i = layer.dirty_box
	layer.dirty_box = Rect2i()

	if layer.worker_busy:
		layer.pending_box = layer.pending_box.merge(dirty_box) if layer.pending_box.has_area() else dirty_box
		return

	_start_sdf_worker(layer, dirty_box)


func _start_sdf_worker(layer: SdfLayer, dirty_box: Rect2i) -> void:
	layer.worker_busy = true
	WorkerThreadPool.add_task(_sdf_worker_run.bind(layer, dirty_box))


# Worker thread: rewrites the layer's mask bytes for the dirty region, then defers the GPU
# work back to the main thread. The JFA must NOT run here; Godot restricts a RenderingDevice
# to the thread that created it, and MapTextureSDF's is created on the main thread.
# Concurrency: a layer's border_bytes are only read by main after its own task finishes
# (call_deferred); src_data and db.color_to_province are immutable after init; region data
# can change mid-task, but the next refresh reconciles that.
func _sdf_worker_run(layer: SdfLayer, dirty_box: Rect2i) -> void:
	var x_min: int = dirty_box.position.x
	var x_max: int = dirty_box.position.x + dirty_box.size.x - 1
	var y_min: int = dirty_box.position.y
	var y_max: int = dirty_box.position.y + dirty_box.size.y - 1
	var region_memo: RegionIdMemo = RegionIdMemo.new()

	for y in range(y_min, y_max + 1):
		var row: int = y * width
		for x in range(x_min, x_max + 1):
			var src_idx: int = y * src_stride + x * bpp
			var ids: Vector4i = _region_ids(src_data[src_idx], src_data[src_idx + 1], src_data[src_idx + 2], region_memo)
			var border_flags: int = _border_flags(x, y, src_idx, ids, region_memo)
			layer.border_bytes[row + x] = 0 if (border_flags >> layer.level) & 1 else 255

	_sdf_apply.call_deferred(layer, dirty_box)


# Main thread (deferred from the worker): GPU JFA on the dirty crop, blit, texture upload.
func _sdf_apply(layer: SdfLayer, dirty_box: Rect2i) -> void:
	_refresh_sdf_bounded(layer.sdf_image, layer.sdf_texture, layer.border_bytes, dirty_box)

	layer.worker_busy = false
	if layer.pending_box.has_area():
		var next_box: Rect2i = layer.pending_box
		layer.pending_box = Rect2i()
		_start_sdf_worker(layer, next_box)


# JFA on the smallest crop containing every affected pixel (dirty_box + SDF_AFFECT_RANGE),
# padded by another SDF_AFFECT_RANGE so the JFA sees every border those pixels could reach.
func _refresh_sdf_bounded(target_image: Image, target_texture: ImageTexture, border_bytes: PackedByteArray, dirty_box: Rect2i) -> void:
	var image_bounds: Rect2i = Rect2i(0, 0, width, height)
	var affected: Rect2i = dirty_box.grow(SDF_AFFECT_RANGE).intersection(image_bounds)
	var crop: Rect2i = affected.grow(SDF_AFFECT_RANGE).intersection(image_bounds)
	var crop_data: PackedByteArray = MapTextureSDF.build_sdf_region(border_bytes, width, height, crop)
	var crop_image: Image = Image.create_from_data(crop.size.x, crop.size.y, false, Image.FORMAT_RGBA8, crop_data)
	var local_affected: Rect2i = Rect2i(affected.position - crop.position, affected.size)
	target_image.blit_rect(crop_image, local_affected, affected.position)
	target_texture.update(target_image)


# Bitmask (1 << SdfLevel) of levels this pixel is a border of. Every mask is one-sided:
# only pixels inside a region are marked, so the SDF's RG offset always points at a pixel
# carrying the region's color — map2d.gdshader relies on this to bleed region color outwards.
func _border_flags(x: int, y: int, src_idx: int, ids: Vector4i, memo: RegionIdMemo) -> int:
	var flags: int = 0
	for offset in NEIGHBOR_OFFSETS:
		var nx: int = x + offset.x
		var ny: int = y + offset.y
		if nx < 0 or nx >= width or ny < 0 or ny >= height:
			continue
		var ni: int = src_idx + offset.x * bpp + offset.y * src_stride
		var neighbor_ids: Vector4i = _region_ids(src_data[ni], src_data[ni + 1], src_data[ni + 2], memo)
		for level: int in range(SDF_LEVEL_COUNT):
			if ids[level] != -1 and neighbor_ids[level] != ids[level]:
				flags |= 1 << level
	return flags


# Memoized per packed-RGB key, avoiding a Color allocation and dict lookups per pixel.
# COUNTRY follows ownership (unowned = -1, matching the shader's black "unowned" test);
# the land-only levels give each land province its territory id, its own unique id, and
# its terrain value respectively, so water always sits on the unmarked side.
func _region_ids(r: int, g: int, b: int, memo: RegionIdMemo) -> Vector4i:
	var key: int = (r << 16) | (g << 8) | b
	if memo.ids.has(key):
		return memo.ids[key]
	var province: Province = db.color_to_province.get(Color(r / 255.0, g / 255.0, b / 255.0))
	var ids: Vector4i = Vector4i(-1, -1, -1, -1)
	if province != null:
		if province.province_owner != null:
			ids[SdfLevel.COUNTRY] = _intern_id(memo.country_ids, province.province_owner)
		if province.type == Province.Type.LAND:
			if province.territory != null:
				ids[SdfLevel.TERRITORY] = _intern_id(memo.territory_ids, province.territory)
			ids[SdfLevel.PROVINCE] = memo.ids.size()
			ids[SdfLevel.TERRAIN] = province.terrain
	memo.ids[key] = ids
	return ids


func _intern_id(pool: Dictionary, key: Variant) -> int:
	if not pool.has(key):
		pool[key] = pool.size()
	return pool[key]


# Per-pixel identity grids for every border level, interned in one pass over the province
# image. province_water is indexed by province id (lakes and oceans count as water) and
# drives the land/sea split of the traced chains.
class BorderIdGrids:
	var province_ids: PackedInt32Array = PackedInt32Array()
	var territory_ids: PackedInt32Array = PackedInt32Array()
	var country_ids: PackedInt32Array = PackedInt32Array()
	var province_water: PackedByteArray = PackedByteArray()


# Traces every border level into ribbon-ready polylines. Levels are hierarchical, Paradox
# style: the country trace sees every ownership crack; territory chains are suppressed where
# the country also changes; province chains where the territory or country changes. Chains
# flanked by a water province land in the sea_* sets. Pure reads, safe on a worker task.
func build_border_chain_sets(simplify_epsilon: float = 0.0, smooth_iterations: int = 0) -> BorderChains:
	var grids: BorderIdGrids = _build_border_id_grids()
	var tracer: MapBorderTracer = MapBorderTracer.new()
	var out: BorderChains = BorderChains.new()

	# Country chains flanked by water (coastlines, lake shores) go to the coast set, which
	# the country ribbon shows only when Map.show_coastal_country_borders is on.
	_collect_chains(tracer.trace(grids.country_ids, width, height),
			grids, out.country, out.coast, simplify_epsilon, smooth_iterations)
	_collect_chains(tracer.trace(grids.territory_ids, width, height, [grids.country_ids]),
			grids, out.territory, out.sea_territory, simplify_epsilon, smooth_iterations)
	_collect_chains(tracer.trace(grids.province_ids, width, height, [grids.territory_ids, grids.country_ids]),
			grids, out.province, out.sea_province, simplify_epsilon, smooth_iterations)

	return out


# Splits raw chains into the land/sea set by their flanking provinces, records the flanking
# identity colors, and simplifies+smooths each chain on the way in.
#
# A raw chain from the tracer only ends at a JUNCTION of its own trace level (country,
# territory, or province). At the country and territory levels that's much coarser than a
# province: a single country-level chain can legitimately run past dozens of different
# member provinces on each side without ever crossing a country-level junction. Since
# chains_flanking() and the selection highlight test a chain's ONE recorded flank pair
# against a set of specific provinces, a chain whose flank changes partway through would get
# pulled in wholesale by a selection that only actually borders its near end — the "border
# extends further than it should" artifact. Chains are therefore cut at every point their
# flanking province pair changes.
#
# Cutting BEFORE postprocessing ruins line quality, though: flank changes arrive every few
# lattice steps, RDP keeps piece endpoints, and Chaikin pins them, so every raw staircase
# corner at a cut survives to the screen as a jag. Instead the cuts are carried through
# postprocessing as ANCHORS: RDP runs per piece (anchors are its fixed endpoints), Chaikin
# runs over the whole chain with anchors tracked to their smoothed positions
# (MapBorderTracer.smooth_anchored), and the chain is only split at the very end. The
# geometry is identical to smoothing the unsplit chain, adjacent pieces share their cut
# vertex exactly, and every emitted piece has one flank pair valid along its whole length.
func _collect_chains(raw: Array[PackedVector2Array], grids: BorderIdGrids, land_set: BorderChains.ChainSet, sea_set: BorderChains.ChainSet, simplify_epsilon: float, smooth_iterations: int) -> void:
	for chain: PackedVector2Array in raw:
		if chain.size() < 2:
			continue
		for piece: Array in _split_and_postprocess(chain, grids, simplify_epsilon, smooth_iterations):
			var points: PackedVector2Array = piece[0]
			var flank_px: Vector2i = piece[1]
			var target: BorderChains.ChainSet = sea_set if _flank_touches_water(flank_px, grids) else land_set
			target.append(points, _flank_color_keys(flank_px))


# Postprocesses one raw chain as a single polyline and splits it at every flank change.
# Returns [PackedVector2Array points, Vector2i flank_px] pairs; flank_px is the pixel-index
# flank of the piece's first raw edge, valid for every edge in it by construction. Flank
# sampling must run on the RAW chain: simplify/smooth move points off the lattice.
func _split_and_postprocess(chain: PackedVector2Array, grids: BorderIdGrids, simplify_epsilon: float, smooth_iterations: int) -> Array[Array]:
	var n: int = chain.size()
	var edge_count: int = n - 1
	var closed: bool = chain[0].is_equal_approx(chain[n - 1])

	# Flanking province pair per lattice edge; cut at each point index where it changes. The
	# pair must be compared UNORDERED: _chain_flank_pixels reports (above, below) pixels for
	# horizontal edges and (left, right) for vertical ones, so along a diagonal staircase
	# between the same two provinces the ordered pair flips at every step — ordered
	# comparison would cut every lattice edge into its own piece. Selection doesn't care
	# about order either (chains_flanking tests has(x) != has(y)).
	var edge_flanks: Array[Vector2i] = []
	edge_flanks.resize(edge_count)
	var cuts: PackedInt32Array = PackedInt32Array()
	var first_pair: Vector2i = Vector2i.ZERO
	var prev_pair: Vector2i = Vector2i.ZERO
	for e in range(edge_count):
		var flank_px: Vector2i = _chain_flank_pixels(chain, e)
		edge_flanks[e] = flank_px
		var pa: int = grids.province_ids[flank_px.x]
		var pb: int = grids.province_ids[flank_px.y]
		var pair: Vector2i = Vector2i(mini(pa, pb), maxi(pa, pb))
		if e == 0:
			first_pair = pair
		elif pair != prev_pair:
			cuts.append(e)
		prev_pair = pair

	var out: Array[Array] = []
	if closed and prev_pair != first_pair:
		cuts.insert(0, 0)  # the flank also changes across the loop's wrap point
	if cuts.is_empty():
		out.append([_postprocess_chain(chain, simplify_epsilon, smooth_iterations), edge_flanks[0]])
		return out
	if closed:
		return _postprocess_ring_pieces(chain, edge_flanks, cuts, simplify_epsilon, smooth_iterations)
	return _postprocess_open_pieces(chain, edge_flanks, cuts, simplify_epsilon, smooth_iterations)


func _postprocess_open_pieces(chain: PackedVector2Array, edge_flanks: Array[Vector2i], cuts: PackedInt32Array, simplify_epsilon: float, smooth_iterations: int) -> Array[Array]:
	# Piece j spans raw point indices [bounds[j], bounds[j + 1]].
	var bounds: PackedInt32Array = PackedInt32Array([0])
	bounds.append_array(cuts)
	bounds.append(chain.size() - 1)
	# RDP each piece between its anchors, re-concatenate, track anchor indices.
	var pts: PackedVector2Array = PackedVector2Array()
	var anchors: PackedInt32Array = PackedInt32Array()
	for j in range(bounds.size() - 1):
		var sub: PackedVector2Array = chain.slice(bounds[j], bounds[j + 1] + 1)
		if simplify_epsilon > 0.0:
			sub = MapBorderTracer.simplify(sub, simplify_epsilon)
		if j == 0:
			pts.append_array(sub)
		else:
			anchors.append(pts.size() - 1)
			pts.append_array(sub.slice(1))
	var smoothed: Array = MapBorderTracer.smooth_anchored(pts, anchors, smooth_iterations, false)
	var spts: PackedVector2Array = smoothed[0]
	var sanc: PackedInt32Array = smoothed[1]
	var out: Array[Array] = []
	var start: int = 0
	for j in range(sanc.size()):
		out.append([spts.slice(start, sanc[j] + 1), edge_flanks[bounds[j]]])
		start = sanc[j]
	out.append([spts.slice(start), edge_flanks[bounds[sanc.size()]]])
	return out


func _postprocess_ring_pieces(chain: PackedVector2Array, edge_flanks: Array[Vector2i], cuts: PackedInt32Array, simplify_epsilon: float, smooth_iterations: int) -> Array[Array]:
	# The ring has m distinct points (the raw chain duplicates the first as its last). Piece
	# j runs cyclically from point cuts[j] to cuts[j + 1], the last wrapping back to cuts[0].
	var m: int = chain.size() - 1
	var bounds: PackedInt32Array = PackedInt32Array()
	bounds.append_array(cuts)
	bounds.append(cuts[0] + m)
	var pts: PackedVector2Array = PackedVector2Array()
	var anchors: PackedInt32Array = PackedInt32Array()
	for j in range(bounds.size() - 1):
		var sub: PackedVector2Array = PackedVector2Array()
		for k in range(bounds[j], bounds[j + 1] + 1):
			sub.append(chain[k % m])
		if simplify_epsilon > 0.0:
			sub = MapBorderTracer.simplify(sub, simplify_epsilon)
		anchors.append(pts.size())
		pts.append_array(sub.slice(0, sub.size() - 1))  # ring carries no duplicated point
	var smoothed: Array = MapBorderTracer.smooth_anchored(pts, anchors, smooth_iterations, true)
	var spts: PackedVector2Array = smoothed[0]
	var sanc: PackedInt32Array = smoothed[1]
	var out: Array[Array] = []
	for j in range(sanc.size()):
		var a: int = sanc[j]
		var b: int = sanc[(j + 1) % sanc.size()]
		var piece: PackedVector2Array
		if b > a:
			piece = spts.slice(a, b + 1)
		else:
			piece = spts.slice(a)
			piece.append_array(spts.slice(0, b + 1))
		out.append([piece, edge_flanks[bounds[j] % m]])
	return out


func _build_border_id_grids() -> BorderIdGrids:
	var grids: BorderIdGrids = BorderIdGrids.new()
	grids.province_ids.resize(width * height)
	grids.territory_ids.resize(width * height)
	grids.country_ids.resize(width * height)
	# Packed RGB -> (province id, territory id, country id), memoized per province color.
	# -1 = no territory / unowned; every distinct color gets its own province id.
	var key_to_ids: Dictionary[int, Vector3i] = {}
	var territory_to_id: Dictionary[Territory, int] = {}
	var country_to_id: Dictionary[Country, int] = {}
	var next_province_id: int = 0
	for y in range(height):
		var srow: int = y * src_stride
		var orow: int = y * width
		for x in range(width):
			var si: int = srow + x * bpp
			var r: int = src_data[si]
			var g: int = src_data[si + 1]
			var b: int = src_data[si + 2]
			var rgb: int = (r << 16) | (g << 8) | b
			var ids: Vector3i
			if key_to_ids.has(rgb):
				ids = key_to_ids[rgb]
			else:
				var province: Province = db.color_to_province.get(Color(r / 255.0, g / 255.0, b / 255.0))
				var territory_id: int = -1
				var country_id: int = -1
				var is_water: bool = false
				if province != null:
					is_water = province.type != Province.Type.LAND
					if province.territory != null:
						if not territory_to_id.has(province.territory):
							territory_to_id[province.territory] = territory_to_id.size()
						territory_id = territory_to_id[province.territory]
					if province.province_owner != null:
						if not country_to_id.has(province.province_owner):
							country_to_id[province.province_owner] = country_to_id.size()
						country_id = country_to_id[province.province_owner]
				ids = Vector3i(next_province_id, territory_id, country_id)
				grids.province_water.append(1 if is_water else 0)
				next_province_id += 1
				key_to_ids[rgb] = ids
			var i: int = orow + x
			grids.province_ids[i] = ids.x
			grids.territory_ids[i] = ids.y
			grids.country_ids[i] = ids.z
	return grids


# The two pixels flanking a chain's lattice edge at edge_index (between chain[edge_index]
# and chain[edge_index + 1]) identify the regions it separates. Cracks only exist between two
# in-image pixels, so both indices are always valid. Must run on RAW chains: simplify/smooth
# move points off the lattice.
func _chain_flank_pixels(chain: PackedVector2Array, edge_index: int = 0) -> Vector2i:
	var p0: Vector2 = chain[edge_index]
	var p1: Vector2 = chain[edge_index + 1]
	if int(p0.y) == int(p1.y):
		# Horizontal edge at lattice row y separates the pixels above and below it.
		var x: int = mini(int(p0.x), int(p1.x))
		var y: int = int(p0.y)
		return Vector2i((y - 1) * width + x, y * width + x)
	# Vertical edge at lattice column x separates the pixels left and right of it.
	var vy: int = mini(int(p0.y), int(p1.y))
	var vx: int = int(p0.x)
	return Vector2i(vy * width + (vx - 1), vy * width + vx)


func _flank_touches_water(flank_px: Vector2i, grids: BorderIdGrids) -> bool:
	return grids.province_water[grids.province_ids[flank_px.x]] != 0 \
			or grids.province_water[grids.province_ids[flank_px.y]] != 0


func _flank_color_keys(flank_px: Vector2i) -> Vector2i:
	return Vector2i(_pixel_color_key(flank_px.x), _pixel_color_key(flank_px.y))


func _pixel_color_key(pixel_index: int) -> int:
	@warning_ignore("integer_division")
	var y: int = pixel_index / width
	var x: int = pixel_index % width
	var si: int = y * src_stride + x * bpp
	return (src_data[si] << 16) | (src_data[si + 1] << 8) | src_data[si + 2]


func _postprocess_chain(chain: PackedVector2Array, simplify_epsilon: float, smooth_iterations: int) -> PackedVector2Array:
	var closed: bool = chain.size() >= 2 and chain[0].is_equal_approx(chain[chain.size() - 1])
	var c: PackedVector2Array = chain
	# RDP needs a non-degenerate baseline, so only simplify open chains; loops go straight
	# to smoothing (they're small enclaves, extra points are cheap).
	if simplify_epsilon > 0.0 and not closed:
		c = MapBorderTracer.simplify(c, simplify_epsilon)
	if smooth_iterations > 0:
		c = MapBorderTracer.smooth(c, smooth_iterations, closed)
	return c


# Binds the static textures; Map.update_map re-binds region_sdf_image per map mode.
func set_map_textures(shader_material: ShaderMaterial) -> void:
	shader_material.set_shader_parameter("lookup_image", lookup_texture)
	shader_material.set_shader_parameter("region_sdf_image", sdf_texture(SdfLevel.COUNTRY))
