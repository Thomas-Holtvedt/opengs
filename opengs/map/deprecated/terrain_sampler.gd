extends RefCounted
class_name TerrainSampler

# CPU-side mirror of the terrain displacement in map3d.gdshader. Heights are sampled at the
# terrain plane's vertex grid and bilinearly interpolated, so a displaced ribbon vertex lands
# on the surface the plane actually shows — not on finer heightmap detail the plane never
# displays. Heights are clamped at sea level so sea ribbons ride the water, not the seafloor.
# Built once by Map and shared read-only by every MapBorderRibbon.

# 0x87 / 0xFF — sea level reference: #878787 maps to elevation 0. Must match map3d.gdshader.
const SEA_LEVEL: float = 0.52941176
# Vertex spacing of the terrain plane: 500/2000 (PlaneMesh subdivide 1999x999 in map.tscn).
const PLANE_GRID_PITCH: float = 0.25
# Plane spans 500x250 world units centred on origin.
const WORLD_HALF: Vector2 = Vector2(250.0, 125.0)

var _heights: PackedFloat32Array
var _width: int
var _height: int
var _scale: float
# Memoized plane-grid corner heights; border meshes revisit the same grid cells constantly.
var _grid_memo: Dictionary[int, float] = {}


func _init(heightmap: Image, height_scale: float) -> void:
	var img: Image = heightmap.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RF)
	_heights = img.get_data().to_float32_array()
	_width = img.get_width()
	_height = img.get_height()
	_scale = height_scale


# World-space y of the displaced terrain surface at map-plane coordinates xz.
func height_at(xz: Vector2) -> float:
	var local: Vector2 = (xz + WORLD_HALF) / PLANE_GRID_PITCH
	var cx: int = int(floor(local.x))
	var cy: int = int(floor(local.y))
	var fx: float = clampf(local.x - float(cx), 0.0, 1.0)
	var fy: float = clampf(local.y - float(cy), 0.0, 1.0)
	var top: float = lerpf(_grid_height(cx, cy), _grid_height(cx + 1, cy), fx)
	var bottom: float = lerpf(_grid_height(cx, cy + 1), _grid_height(cx + 1, cy + 1), fx)
	return (lerpf(top, bottom, fy) - SEA_LEVEL) * _scale


func _grid_height(cx: int, cy: int) -> float:
	var key: int = cy * 4096 + cx
	if _grid_memo.has(key):
		return _grid_memo[key]
	var uv: Vector2 = Vector2(cx, cy) * PLANE_GRID_PITCH / (WORLD_HALF * 2.0)
	var value: float = maxf(_bilinear(uv), SEA_LEVEL)
	_grid_memo[key] = value
	return value


func _bilinear(uv: Vector2) -> float:
	var px: float = clampf(uv.x * float(_width) - 0.5, 0.0, float(_width) - 1.001)
	var py: float = clampf(uv.y * float(_height) - 0.5, 0.0, float(_height) - 1.001)
	var x0: int = int(px)
	var y0: int = int(py)
	var x1: int = mini(x0 + 1, _width - 1)
	var y1: int = mini(y0 + 1, _height - 1)
	var fx: float = px - float(x0)
	var fy: float = py - float(y0)
	var top: float = lerpf(_heights[y0 * _width + x0], _heights[y0 * _width + x1], fx)
	var bottom: float = lerpf(_heights[y1 * _width + x0], _heights[y1 * _width + x1], fx)
	return lerpf(top, bottom, fy)
