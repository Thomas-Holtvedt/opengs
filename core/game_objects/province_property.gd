extends Resource

class_name ProvinceProperty

# Base for composable per-province markers (capital, and later market cities, victory
# points, ...). A property is attached to exactly one province via Province.add_property /
# remove_property; subclasses override get_icon() to show up on the map at the province
# center (return null for invisible, purely mechanical properties).

var province: Province


func _init(target_province: Province) -> void:
	province = target_province


func get_icon() -> Texture2D:
	return null
