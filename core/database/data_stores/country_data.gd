extends Resource
class_name CountryData
# Consider database friend class
# ONLY database should directly access the data in this class


# Data Arrays
## Definitions
var _tag: Array[String] = []

## history
var _color: Array[int] = []
var _provinces: Array[Array] = []
var _provinces_controlled: Array[Array] = []
var _base_name: Array[String] = []
var _capital: Array[String] = []
var _ideology: Array[String] = []


# Helpers
var tag_to_index: Dictionary[String, int] = {}

func _get_index(tag) -> int:
	if tag != "Temporary":
		return tag_to_index[tag]
	else:
		return -1


func add_record(tag: String) -> void:
	_tag.append(tag)
	var country_index: int = tag_to_index.size()
	tag_to_index[tag] = country_index
	_color.append(-1)
	_provinces.append([])
	_provinces_controlled.append([])
	_base_name.append("Temporary")
	_capital.append("Temporary")
	_ideology.append("Temporary")


func add_owned_province(province_id, country_tag) -> void:
	var index: int = _get_index(country_tag)
	if index < 0: # "Temporary"/unknown tag has no country slot
		return
	_provinces[index].append(province_id)


func remove_owned_province(province_id, country_tag) -> void:
	var index: int = _get_index(country_tag)
	if index < 0: # "Temporary"/unknown tag has no country slot
		return
	_provinces[index].erase(province_id)


func add_controlled_province(province_id, country_tag) -> void:
	var index: int = _get_index(country_tag)
	if index < 0: # "Temporary"/unknown tag has no country slot
		return
	_provinces_controlled[index].append(province_id)


func remove_controlled_province(province_id, country_tag) -> void:
	var index: int = _get_index(country_tag)
	if index < 0: # "Temporary"/unknown tag has no country slot
		return
	_provinces_controlled[index].erase(province_id)


func set_capital(country_tag, province_id) -> void:
	var index: int = _get_index(country_tag)
	_capital[index] = province_id


func get_capital(country_tag) -> String:
	var index: int = _get_index(country_tag)
	return _capital[index]

func get_map_color(country_tag: String) -> int:
	var index: int = _get_index(country_tag)
	return _color[index]

func get_ideology(country_tag: String) -> String:
	var index: int = _get_index(country_tag)
	return _ideology[index]

func set_map_color(country_tag: String, new_map_color: int) -> void:
	var index: int = _get_index(country_tag)
	_color[index] = new_map_color


func set_base_name(country_tag: String, base_name: String) -> void:
	var index: int = _get_index(country_tag)
	_base_name[index] = base_name

func get_base_name(country_tag: String) -> String:
	var index: int = _get_index(country_tag)
	return _base_name[index]

func get_tag_list() -> Array[String]:
	return _tag
	
func get_owned_province_list(country_tag: String) -> Array[String]:
	var index: int = _get_index(country_tag)
	return _provinces[index]
