extends Resource
class_name ProvinceData
# Consider database friend class
# ONLY database should directly access the data in this class

enum Type { LAND, LAKE, OCEAN }


# Data Arrays
## Definitions
var _id: Array[String] = []
var _color: Array[int] = []
var _type: Array[int] = []
var _terrain: Array[String] = []
var _center: Array[Vector2] = []
## history
var _owner_tag: Array[String] = []
var _controller_tag: Array[String] = []
var _territory: Array[String] = []
var _is_capital: Array[bool] = []
## Calcualted
var _pixel_bounds: Array[Rect2i] = []

# Helpers
var id_to_index: Dictionary[String, int] = {}
var color_to_id: Dictionary[int, String] = {}

func _get_index(id) -> int:
	if id != "Temporary":
		return id_to_index[id]
	else:
		return -1

# Functions

func get_id_from_color(color: int) -> String:
	if color_to_id.has(color):
		return color_to_id[color]
	else:
		return ""

func add_record(id, type, color: int, center, terrain:String) -> void:
	# All variables must be filled, otherwise the index wont match
	_id.append(id)
	_type.append(type)
	_color.append(color)
	_center.append(center)
	_terrain.append(terrain)
	var province_index: int = id_to_index.size()
	id_to_index[id] = province_index
	color_to_id[color] = id
	_owner_tag.append("Temporary")
	_controller_tag.append("Temporary")
	_territory.append("Temporary")
	_pixel_bounds.append(Rect2i(0, 0, 0, 0))
	_is_capital.append(false)

	
	
func set_owner(province_id: String, owner_tag: String) -> void:
	var index: int = _get_index(province_id)
	_owner_tag[index] = owner_tag

func set_controller(province_id: String, controller_tag: String) -> void:
	var index: int = _get_index(province_id)
	_controller_tag[index] = controller_tag
	
func set_capital(province_id: String, is_capital: bool) -> void:
	var index: int = _get_index(province_id)
	_is_capital[index] = is_capital

func get_owner(province_id: String) -> String:
	var index: int = _get_index(province_id)
	return _owner_tag[index]

func get_controller(province_id: String) -> String:
	var index: int = _get_index(province_id)
	return _controller_tag[index]

func set_territory(province_id: String, territory_id: String) -> void:
	var index: int = _get_index(province_id)
	_territory[index] = territory_id

func get_territory(province_id: String) -> String:
	var index: int = _get_index(province_id)
	return _territory[index]
	
func get_pixel_bounds(province_id: String) -> Rect2i:
	var index: int = _get_index(province_id)
	return _pixel_bounds[index]

func get_color(province_id: String) -> int:
	var index: int = _get_index(province_id)
	return _color[index]

func get_terrain(province_id: String) -> String:
	var index: int = _get_index(province_id)
	return _terrain[index]

func get_index(province_id: String) -> int:
	var index: int = _get_index(province_id)
	return index

func is_land(province_id: String) -> bool:
	return _type[_get_index(province_id)] == Type.LAND

func is_lake(province_id: String) -> bool:
	return _type[_get_index(province_id)] == Type.LAKE

func is_ocean(province_id: String) -> bool:
	return _type[_get_index(province_id)] == Type.OCEAN

func get_id_list() -> Array[String]:
	return _id

func get_center(province_id: String) -> Vector2:
	var index: int = _get_index(province_id)
	return _center[index]
