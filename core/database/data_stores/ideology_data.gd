extends Resource
class_name IdeologyData

var _id: Array[String] = []
var _base_name: Array[String] = []
var _color: Array[int] = []


# Helpers
var id_to_index: Dictionary[String, int] = {}

func _get_index(id) -> int:
	if id != "Temporary":
		return id_to_index[id]
	else:
		return -1


func add_record(id: String, base_name: String, color: int) -> void:
	_id.append(id)
	var ideology_index: int = id_to_index.size()
	id_to_index[id] = ideology_index
	_color.append(color)
	_base_name.append(base_name)

func get_map_color(id: String) -> int:
	var index: int = _get_index(id)
	return _color[index]
