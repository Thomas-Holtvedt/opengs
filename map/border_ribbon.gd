extends MeshInstance3D
class_name MapBorderRibbon

# One border layer: takes traced boundary chains (map-pixel lattice coordinates) and extrudes
# them into a single flat ArrayMesh floating just above the map plane. Brush, width, tint and
# per-map-state visibility are configured per instance in map.tscn, so layer styling lives in
# the scene instead of Map code.

# Plane spans 500x250 world units over the 5000x2500 lookup image (1 px = 0.1 units), centred
# on origin. Mirrors CountryLabel3D.
const PIXEL_TO_WORLD: float = 0.1
const IMAGE_HALF: Vector2 = Vector2(2500.0, 1250.0)

# Brush painted along the ribbon; alpha carries the stroke shape. Leave null to use a
# generated soft-edged stroke.
@export var brush: Texture2D = null
# Ribbon width in world units (1.0 ≈ 10 source pixels).
@export var ribbon_width: float = 0.5
# Tint multiplied over the brush; white shows the brush art unchanged.
@export var ribbon_color: Color = Color.WHITE
# World-space length of one brush tile along the ribbon.
@export var brush_length: float = 3.0
# The provided .dds border strips are wider than tall: the length runs along U and the width
# profile along V. Disable for brushes authored the other way around.
@export var brush_along_u: bool = true
# When true, the brush contributes only its alpha (the stroke shape) and ribbon_color
# supplies the paint. Needed for tinted highlights: the border art's RGB is dark, so a
# straight multiply would swallow any tint.
@export var colorize_brush: bool = false
# Lift above the map plane; staggered per layer so overlapping ribbons don't z-fight.
@export var ribbon_height: float = 0.06
@export var visible_far: bool = true
@export var visible_mid: bool = true
@export var visible_near: bool = true
# Hue-cycles chains so segments split at junctions read distinct.
@export var debug_hue: bool = false


func _ready() -> void:
	position = Vector3(0.0, ribbon_height, 0.0)
	material_override = _build_material()


func apply_map_state(state: Map.MapState) -> void:
	match state:
		Map.MapState.NEAR:
			visible = visible_near
		Map.MapState.MID:
			visible = visible_mid
		Map.MapState.FAR:
			visible = visible_far


func set_chains(chains: Array[PackedVector2Array]) -> void:
	mesh = _build_ribbon_mesh(chains)


func clear_chains() -> void:
	mesh = null


# Fades the whole layer without touching the mesh (used by the selection pulse).
func set_opacity(opacity: float) -> void:
	var mat: StandardMaterial3D = material_override as StandardMaterial3D
	mat.albedo_color = Color(1.0, 1.0, 1.0, opacity)


func _build_material() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _resolve_brush()
	var tile: float = 1.0 / maxf(brush_length, 0.001)
	mat.uv1_scale = Vector3(tile, 1.0, 1.0) if brush_along_u else Vector3(1.0, tile, 1.0)
	return mat


func _resolve_brush() -> Texture2D:
	if brush == null:
		return _make_default_brush()
	if not colorize_brush:
		return brush
	# White-RGB copy of the brush: keeps the stroke's alpha shape, lets ribbon_color paint it.
	var img: Image = brush.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, img.get_pixel(x, y).a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# Fallback brush: soft-edged white stroke with a seamless ripple along the length axis,
# generated in whichever orientation brush_along_u asks for.
func _make_default_brush() -> ImageTexture:
	var w: int = 64 if brush_along_u else 32
	var h: int = 32 if brush_along_u else 64
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var along: float = float(x) / float(w) if brush_along_u else float(y) / float(h)
			var across: float = (float(y) + 0.5) / float(h) if brush_along_u else (float(x) + 0.5) / float(w)
			var length_var: float = 0.85 + 0.15 * sin(along * TAU)  # period = length -> tiles seamlessly
			var edge_dist: float = absf(across - 0.5) * 2.0  # 0 at centre, 1 at either edge
			var core: float = 1.0 - smoothstep(0.55, 1.0, edge_dist)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(core * length_var, 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _pixel_to_xz(p: Vector2) -> Vector2:
	return (p - IMAGE_HALF) * PIXEL_TO_WORLD


# Extrudes each smoothed chain into a flat ribbon (constant world width) in the XZ plane, all
# merged into one ArrayMesh — a single draw call and a cheap swap on rebuild.
func _build_ribbon_mesh(chains: Array[PackedVector2Array]) -> ArrayMesh:
	var verts: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()
	var half: float = ribbon_width * 0.5
	var chain_index: int = 0
	for chain: PackedVector2Array in chains:
		var n: int = chain.size()
		if n < 2:
			chain_index += 1
			continue
		var xz: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in chain:
			xz.append(_pixel_to_xz(p))
		var color: Color = Color.from_hsv(fmod(float(chain_index) * 0.13, 1.0), 0.85, 1.0) if debug_hue else ribbon_color
		var base: int = verts.size()
		var run_len: float = 0.0
		for i in range(n):
			var nrm: Vector2
			if i == 0:
				nrm = _edge_normal(xz[0], xz[1])
			elif i == n - 1:
				nrm = _edge_normal(xz[n - 2], xz[n - 1])
			else:
				# Miter = averaged adjacent edge normals (no 1/cos correction; borders are thin
				# so the slight width dip at sharp corners is invisible).
				nrm = _edge_normal(xz[i - 1], xz[i]) + _edge_normal(xz[i], xz[i + 1])
				if nrm.length() < 0.0001:
					nrm = _edge_normal(xz[i], xz[i + 1])
				nrm = nrm.normalized()
			if i > 0:
				run_len += xz[i].distance_to(xz[i - 1])
			var left: Vector2 = xz[i] + nrm * half
			var right: Vector2 = xz[i] - nrm * half
			verts.append(Vector3(left.x, 0.0, left.y))
			verts.append(Vector3(right.x, 0.0, right.y))
			normals.append(Vector3.UP)
			normals.append(Vector3.UP)
			if brush_along_u:
				uvs.append(Vector2(run_len, 0.0))
				uvs.append(Vector2(run_len, 1.0))
			else:
				uvs.append(Vector2(0.0, run_len))
				uvs.append(Vector2(1.0, run_len))
			colors.append(color)
			colors.append(color)
		for i in range(n - 1):
			var v: int = base + i * 2
			indices.append(v)
			indices.append(v + 1)
			indices.append(v + 2)
			indices.append(v + 1)
			indices.append(v + 3)
			indices.append(v + 2)
		chain_index += 1
	if verts.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var array_mesh: ArrayMesh = ArrayMesh.new()
	array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return array_mesh


# Unit normal (in XZ) of the segment a->b, pointing to its left.
func _edge_normal(a: Vector2, b: Vector2) -> Vector2:
	var dir: Vector2 = (b - a).normalized()
	return Vector2(-dir.y, dir.x)
