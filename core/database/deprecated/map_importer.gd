extends BaseImporter
class_name MapImporter


const PROVINCE_IMAGE_PATH: String = "res://data/map/provinces.png"
const MAP_CONFIG_PATH: String = "res://data/map/map_config.json"


func import_province_image(map: Map) -> void:
	var province_image: Image = read_image(PROVINCE_IMAGE_PATH)
	map.set_province_image(province_image)


func import_config(map: Map) -> void:
	var data: Dictionary = read_json(MAP_CONFIG_PATH)
	if data.has("map_projection"):
			match data["map_projection"]:
				"SPHERE":
					map.set_projection(Map.ProjectionType.SPHERE)
				"FLAT":
					map.set_projection(Map.ProjectionType.FLAT)
				_:
					push_warning("Unknown projection, defaults to flat")
