extends DataImportBridge
class_name Importer

# Inherits from C++ GDExtension class
# See docs for GDExtension functions

# Should maybe serve as Saver/loader in addition to init load?

# Definition Data
const TERRAIN_DEFINITION_PATH: String = "res://data/definitions/terrain_types.json"
const IDEOLOGY_DEFINITION_PATH: String = "res://data/definitions/ideologies.json"
const COUNTRY_DEFINITION_PATH: String = "res://data/definitions/countries.txt"
const PROVINCE_DEFINITION_PATH: String = "res://data/definitions/provinces.txt"
const TERRITORY_DEFINITION_PATH: String = "res://data/definitions/territories.txt"

# History Data
const COUNTRY_HISTORY_PATH: String = "res://data/history/countries/"
const PROVINCE_HISTORY_PATH: String = "res://data/history/provinces/provinces.json"
const TERRITORY_HISTORY_PATH: String = "res://data/history/territories/territories.json"
const FLAG_HISTORY_PATH: String = "res://data/history/flags/"

# Flag Assets
const FLAG_BACKGROUNDS_PATH: String = "res://assets/flags/backgrounds/"
const FLAG_ICONS_PATH: String = "res://assets/flags/icons/"
const FLAG_ICONS_COLORED_PATH: String = "res://assets/flags/icons_colored/"

# Map Assets
const PROVINCE_IMAGE_PATH: String = "res://data/map/provinces.png"
const NORMAL_IMAGE_PATH: String = "res://data/map/normal.png"
const MAP_CONFIG_PATH: String = "res://data/map/map_config.json"
const FONTS_PATH: String = "res://assets/fonts/"


func import_definition_data() -> void:
	print("--Calling GDExtension Definition Imports--")
	import_terrain_definitions(TERRAIN_DEFINITION_PATH)
	import_ideology_definitions(IDEOLOGY_DEFINITION_PATH)
	import_country_definitions(COUNTRY_DEFINITION_PATH)
	import_province_definitions(PROVINCE_DEFINITION_PATH)
	import_territory_definitions(TERRITORY_DEFINITION_PATH)


func import_history_data(db: Database) -> void:
	print("--Calling GDExtension History Imports--")
	import_country_history(COUNTRY_HISTORY_PATH)
	import_province_history(PROVINCE_HISTORY_PATH)
	import_territory_history(TERRITORY_HISTORY_PATH)
	print("--Godot History Imports--")
	import_flag_history(db)


func import_assets(db: Database, map: Map) -> void:
	print("--Calling GDExtension Asset Imports--")
	print("--Godot Asset Imports--")
	import_flag_components(db)
	import_map_fonts(db)
	import_province_image(map)
	import_normal_image(map)
	import_map_config(map,db)
	
	
	
func import_flag_history(db: Database) -> void:
	var files: Dictionary[String, String] = BaseImporter.import_folder_content(FLAG_HISTORY_PATH, ".json")
	for tag: String in files:
		var data: Dictionary = BaseImporter.read_json(files[tag])
		var flag: Flag = Flag.new()
		flag.id = tag
		BaseImporter.set_matching_fields(flag, data)
		if data.has("background_color_1"):
			var c: Array = data["background_color_1"]
			flag.background_color_1 =  Color8(c[0],c[1],c[2])
		if data.has("background_color_2"):
			var c: Array = data["background_color_2"]
			flag.background_color_2 =  Color8(c[0],c[1],c[2])
		if data.has("background_color_3"):
			var c: Array = data["background_color_3"]
			flag.background_color_3 =  Color8(c[0],c[1],c[2])
		if data.has("icon_1_color"):
			var c: Array = data["icon_1_color"]
			flag.icon_1_color =  Color8(c[0],c[1],c[2])
		if data.has("icon_2_color"):
			var c: Array = data["icon_2_color"]
			flag.icon_2_color =  Color8(c[0],c[1],c[2])
		if data.has("icon_1_offset"):
			var v: Array = data["icon_1_offset"]
			flag.icon_1_offset =  Vector2(v[0], v[1])
		if data.has("icon_2_offset"):
			var v: Array = data["icon_2_offset"]
			flag.icon_2_offset =  Vector2(v[0], v[1])
		if data.has("icon_colored_offset"):
			var v: Array = data["icon_colored_offset"]
			flag.icon_colored_offset =  Vector2(v[0], v[1])
		
		if data.has("canton_background_color_1"):
			var c: Array = data["canton_background_color_1"]
			flag.canton_background_color_1 =  Color8(c[0],c[1],c[2])
		if data.has("canton_background_color_2"):
			var c: Array = data["canton_background_color_2"]
			flag.canton_background_color_2 =  Color8(c[0],c[1],c[2])
		if data.has("canton_background_color_3"):
			var c: Array = data["canton_background_color_3"]
			flag.canton_background_color_3 =  Color8(c[0],c[1],c[2])
		if data.has("canton_icon_1_color"):
			var c: Array = data["canton_icon_1_color"]
			flag.canton_icon_1_color =  Color8(c[0],c[1],c[2])
		if data.has("canton_icon_2_color"):
			var c: Array = data["canton_icon_2_color"]
			flag.canton_icon_2_color =  Color8(c[0],c[1],c[2])
		if data.has("canton_icon_1_offset"):
			var v: Array = data["canton_icon_1_offset"]
			flag.canton_icon_1_offset =  Vector2(v[0], v[1])
		if data.has("canton_icon_2_offset"):
			var v: Array = data["canton_icon_2_offset"]
			flag.canton_icon_2_offset =  Vector2(v[0], v[1])
		if data.has("canton_icon_colored_offset"):
			var v: Array = data["canton_icon_colored_offset"]
			flag.canton_icon_colored_offset =  Vector2(v[0], v[1])
		if data.has("canton_size"):
			var v: Array = data["canton_size"]
			flag.canton_size =  Vector2(v[0], v[1])
		
		db.flag_data.flags[tag] = flag
	
	# Do a check in the end to see if all countries have flag files, otherwise create one
	for tag in db.get_country_list():
		if tag not in db.flag_data.flags.keys():
			var flag: Flag = Flag.new()
			db.flag_data.flags[tag] = flag
			print("flag not set for %s, creating default" %[tag])

	print("Flag History Imported")


func import_flag_components(db: Database) -> void:
	var flag_backgrounds: Dictionary[String, String] = BaseImporter.import_folder_content(FLAG_BACKGROUNDS_PATH, ".png")
	for flag_background_name: String in flag_backgrounds.keys():
		var flag_background_path: String = flag_backgrounds[flag_background_name]
		var texture := load(flag_background_path) as CompressedTexture2D
		db.flag_data.backgrounds[flag_background_name] = texture
	
	var flag_icons: Dictionary[String, String] = BaseImporter.import_folder_content(FLAG_ICONS_PATH, ".png")
	for flag_icon_name: String in flag_icons.keys():
		var flag_icon_path: String = flag_icons[flag_icon_name]
		var texture := load(flag_icon_path) as CompressedTexture2D
		db.flag_data.icons[flag_icon_name] = texture
		
	var flag_icons_colored: Dictionary[String, String] = BaseImporter.import_folder_content(FLAG_ICONS_COLORED_PATH, ".png")
	for flag_icon_name: String in flag_icons_colored.keys():
		var flag_icon_path: String = flag_icons_colored[flag_icon_name]
		var texture := load(flag_icon_path) as CompressedTexture2D
		db.flag_data.icons_colored[flag_icon_name] = texture
	print("Flag Components Imported")


func import_map_fonts(db: Database) -> void:
	var fonts: Dictionary[String, String] = BaseImporter.import_folder_content(FONTS_PATH, ".ttf")	
	
	for font in fonts.keys():
		var font_file := FontFile.new()
		font_file.load_dynamic_font(fonts[font])
		font_file.multichannel_signed_distance_field = true
		font_file.msdf_size = 64
		db.font_list[font] = font_file
	print("Fonts Imported")	


func import_province_image(map: Map) -> void:
	var province_image: Image = BaseImporter.read_image(PROVINCE_IMAGE_PATH)
	map.set_province_image(province_image)


func import_normal_image(map: Map) -> void:
	var normal_image: Image = BaseImporter.read_image(NORMAL_IMAGE_PATH)
	map.set_normal_image(normal_image)


func import_map_config(map: Map, db: Database) -> void:
	var data: Dictionary = BaseImporter.read_json(MAP_CONFIG_PATH)
	if data.has("map_projection"):
			match data["map_projection"]:
				"SPHERE":
					map.set_projection(Map.ProjectionType.SPHERE)
				"FLAT":
					map.set_projection(Map.ProjectionType.FLAT)
				_:
					push_warning("Unknown projection, defaults to flat")
	if data.has("font_country_label"):
		db.world_settings["font_country_label"]	= data["font_country_label"]
		#map.set_country_label_font(db.font_list[data["font_country_label"]])
