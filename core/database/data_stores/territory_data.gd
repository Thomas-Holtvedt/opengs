extends Resource
class_name TerritoryData
# Consider database friend class
# ONLY database should directly access the data in this class


# Data Arrays
## Definitions
var _id: Array[String] = []
var _color: Array[int] = []

## history
var _provinces: Array[Array] = []

# Helpers
var id_to_index: Dictionary[String, int] = {}

func _get_index(id) -> int:
	if id != "Temporary":
		return id_to_index[id]
	else:
		return -1



func add_record(id, color) -> void:
	_id.append(id)
	_color.append(color)
	var territory_index: int = id_to_index.size()
	id_to_index[id] = territory_index
	_provinces.append([])


func add_owned_province(province_id, territory_id) -> void:
	var index: int = _get_index(territory_id)
	_provinces[index].append(province_id)


func remove_owned_province(province_id, territory_id) -> void:
	var index: int = _get_index(territory_id)
	_provinces[index].erase(province_id)
	
func get_color(territory_id: String) -> int:
	var index: int = _get_index(territory_id)
	return _color[index]


func get_id_list() -> Array[String]:
	return _id
