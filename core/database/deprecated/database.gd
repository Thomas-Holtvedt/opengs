extends Node
class_name Database2

# Data Containers
# Recommend to not access these directly, use methods instead.
var tag_to_country: Dictionary[String, Country] = {}
var color_to_province: Dictionary[Color, Province] = {}
var id_to_province: Dictionary[String, Province] = {}
var id_to_territory: Dictionary[String, Territory] = {}
var id_to_flag: Dictionary[String, Flag] = {}

# Flag Components
var flag_backgrounds: Dictionary[String, CompressedTexture2D] = {}
var flag_icons: Dictionary[String, CompressedTexture2D] = {}
var flag_icons_colored: Dictionary[String, CompressedTexture2D] = {}

# Helper variables
var province_color_to_lookup: Dictionary[Color, Color] = {}

# Helper methods
# Consider to static from a another class
func _flatten_vector_array(vector_array: Array[Vector2i]) -> PackedInt32Array:
	var flat := PackedInt32Array()
	flat.resize(vector_array.size() * 2)
	for i: int in range(vector_array.size()):
		flat[i * 2] = vector_array[i].x
		flat[i * 2 + 1] = vector_array[i].y
	return flat
	
func _pack_color(color: Color) -> int:
	return (roundi(color.r * 255.0) << 16) | (roundi(color.g * 255.0) << 8) | roundi(color.b * 255.0)


# Methods
func get_country(tag: String) -> Country:
	return tag_to_country.get(tag)
	
func get_country_list() -> Array[Country]:
	return tag_to_country.values()
	
func set_country(country: Country) -> void:
	tag_to_country[country.tag] = country


func get_province(key: Variant) -> Province: ## Will return a province from either color or id
	if key is Color:
		return color_to_province.get(key)
	elif key is String:
		return id_to_province.get(key)
	return null

func get_province_list(filter_function: Callable = Callable()) -> Array[Province]:
	if filter_function.is_valid():
		return id_to_province.values().filter(filter_function)
	return id_to_province.values() 

func set_province(province: Province) -> void:
	if not id_to_province.has(province.id):
		province.lookup_index = id_to_province.size()
		id_to_province[province.id] = province
		color_to_province[province.color] = province
	else:
		print("Province already exist in db")
	

func get_province_list_packed() -> PackedInt32Array:
	var pairs: Array[Vector2i] = []
	for province: Province in get_province_list():
		
		pairs.append(Vector2i(_pack_color(province.color), province.lookup_index))
	pairs.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)

	return _flatten_vector_array(pairs)
	
	
