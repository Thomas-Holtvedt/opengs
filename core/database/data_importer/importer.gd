extends Resource
class_name Importer

const PROVINCE_DEFINITION_PATH: String = "res://data/definitions/provinces.txt"
const TERRITORY_DEFINITION_PATH: String = "res://data/definitions/territories.txt"
const COUNTRY_DEFINITION_PATH: String = "res://data/definitions/countries.txt"
const TERRAIN_DEFINITION_PATH: String = "res://data/definitions/terrains.json"
const IDEOLOGY_DEFINITION_PATH: String = "res://data/definitions/ideologies.json"


const PROVINCE_HISTORY_PATH: String = "res://data/history/provinces/provinces.json"
const TERRITORY_HISTORY_PATH: String = "res://data/history/territories/territories.json"
const COUNTRY_HISTORY_PATH: String = "res://data/history/countries/"

const FLAG_BACKGROUNDS_PATH: String = "res://assets/flags/backgrounds/"
const FLAG_ICONS_PATH: String = "res://assets/flags/icons/"
const FLAG_ICONS_COLORED_PATH: String = "res://assets/flags/icons_colored/"
const FLAG_HISTORY_PATH: String = "res://data/history/flags/"

const DEFAULT_PROVINCE_OWNER_TAG: String = "NNN"
const DELIMETER: String = ";"

const PROVINCE_IMAGE_PATH: String = "res://data/map/provinces.png"
const NORMAL_IMAGE_PATH: String = "res://data/map/normal.png"
const MAP_CONFIG_PATH: String = "res://data/map/map_config.json"

const FONT_MAP_COUNTRY_PATH: String = "res://assets/fonts/country_label_font.ttf"


static func import_map_fonts(map: Map) -> void:
	var country_label_font := FontFile.new()
	country_label_font.load_dynamic_font(FONT_MAP_COUNTRY_PATH)  # .ttf, .otf, .woff, .woff2
	country_label_font.multichannel_signed_distance_field = true
	country_label_font.msdf_size = 64
	map.country_label_manager.country_label_font = country_label_font

static func import_ideology_definition(db: Database) -> void:
	var data: Dictionary = BaseImporter.read_json(IDEOLOGY_DEFINITION_PATH)
	for id: String in data:
		var base_name: String = data[id]["base_name"]
		var c: Array = data[id]["map_color"]
		var packed_color: int = (int(c[0]) << 16) | (int(c[1]) << 8) | int(c[2])
		db.ideology_data.add_record(id, base_name, packed_color)

static func import_terrain_definition(db: Database) -> void:
	var data: Dictionary = BaseImporter.read_json(TERRAIN_DEFINITION_PATH)
	for id: String in data:
		var base_name: String = data[id]["base_name"]
		var c: Array = data[id]["map_color"]
		var packed_color: int = (int(c[0]) << 16) | (int(c[1]) << 8) | int(c[2])
		db.terrain_data.add_record(id, base_name, packed_color)


static func import_province_definition(db: Database) -> void:
	for line: String in BaseImporter.read_lines(PROVINCE_DEFINITION_PATH):
		var fields: PackedStringArray = line.split(DELIMETER)
		if fields.size() < 8: #Skip incomplete rows
			continue

		db.province_data.add_record(
			fields[0],
			Province.Type[fields[1].to_upper()],
			(fields[2].to_int() << 16) | (fields[3].to_int() << 8) | fields[4].to_int(),
			Vector2i(fields[5].to_int(), fields[6].to_int()),
			fields[7].to_upper()
		)


static func import_territory_definition(db: Database) -> void:
	for line: String in BaseImporter.read_lines(TERRITORY_DEFINITION_PATH):
		var fields: PackedStringArray = line.split(DELIMETER)
		if fields.size() < 7: #Skip incomplete rows
			continue
		
		db.territory_data.add_record(
			fields[0],
			(fields[2].to_int() << 16) | (fields[3].to_int() << 8) | fields[4].to_int()
		)


static func import_country_definition(db: Database) -> void:
	for line: String in BaseImporter.read_lines(COUNTRY_DEFINITION_PATH):
		var fields: PackedStringArray = line.split(DELIMETER)
		if fields.size() < 1: #Skip incomplete rows
			continue
		
		db.country_data.add_record(fields[0])


static func import_province_history(db: Database) -> void:
	var all_province_history: Dictionary = BaseImporter.read_json(PROVINCE_HISTORY_PATH)
	for province_id: String in db.province_data.get_id_list():
		var province_history: Variant = all_province_history.get(province_id) # Return either dict or null
		if province_history != null:
			var owner_tag: String = province_history.get("province_owner","")
			db.set_province_owner(province_id, owner_tag)
			var controller_tag: String = province_history.get("province_controller","")
			db.set_province_controller(province_id, controller_tag)


static func import_territory_history(db: Database) -> void:
	var all_territory_history: Dictionary = BaseImporter.read_json(TERRITORY_HISTORY_PATH)
	for territory_id: String in db.territory_data.get_id_list():
		var territory_history: Variant = all_territory_history.get(territory_id) # Return either dict or null
		if territory_history != null:
			var provinces: Array = territory_history.get("provinces",[])
			for province_id: String in provinces:
				db.set_province_territory(province_id, territory_id)


static func import_country_history(db: Database) -> void:
	for country_tag: String in db.country_data.get_tag_list():
		var data: Dictionary = BaseImporter.read_json(COUNTRY_HISTORY_PATH + country_tag + ".json")

		if data.has("map_color"):
			var c: Array = data["map_color"]
			var packed_color: int = (int(c[0]) << 16) | (int(c[1]) << 8) | int(c[2])
			db.country_data.set_map_color(country_tag, packed_color)

		if data.has("ideology"):
			var ideology: String = data.get("ideology")
			db.set_country_ideology(country_tag, ideology)

		if data.has("capital"):
			var capital: String = data.get("capital")
			db.set_country_capital(country_tag, capital)
		
		if data.has("base_name"):
			var base_name: String = data.get("base_name")
			db.country_data.set_base_name(country_tag, base_name)


static func control_provinces(db: Database) -> void:
	for index in db.province_data.id_to_index.values():
		if db.province_data._territory[index] == "Temporary":
			print("Not assigned to territory")
		if db.province_data._owner_tag[index] == "Temporary" and db.province_data._type[index] == ProvinceData.Type.LAND:
			print("No Owner of: " + db.province_data._id[index] + ", Assigning default owner" )
			db.set_province_owner(db.province_data._id[index], DEFAULT_PROVINCE_OWNER_TAG)
		if db.province_data._controller_tag[index] == "Temporary" and db.province_data._type[index] == ProvinceData.Type.LAND:
			print("No Controller of: " + db.province_data._id[index] + ", Assigning default owner")
			db.set_province_controller(db.province_data._id[index], DEFAULT_PROVINCE_OWNER_TAG)

static func control_territories(db: Database) -> void:
	pass

static func control_countries(db: Database) -> void:
	for index in db.country_data.tag_to_index.values():
		if db.country_data._base_name[index] == "Temporary":
			print("No Name")
		if db.country_data._capital[index] == "Temporary":
			if db.country_data._provinces[index].size() > 0:
				print("No Capital set for: " + db.country_data._tag[index] + ". Setting: " + db.country_data._provinces[index][0])
				db.set_country_capital(db.country_data._tag[index], db.country_data._provinces[index][0])
		if db.country_data._ideology[index] == "Temporary":
			print("No ideology")
			db.set_country_ideology(db.country_data._tag[index],db.ideology_data._id[0])


# Flags
static func import_flag_components(db: Database) -> void:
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
		



static func import_flag_history(db: Database) -> void:
	var files: Dictionary[String, String] = BaseImporter.import_folder_content(FLAG_HISTORY_PATH, ".json")
	for tag: String in files:
		var data: Dictionary = BaseImporter.read_json(files[tag])
		var flag: Flag = Flag.new()
		flag.id = tag
		BaseImporter.set_matching_fields(flag, data)
		if data.has("background_color_1"):
			var c: Array = data["background_color_1"]
			flag.background_color_1 =  Color(c[0],c[1],c[2])
		if data.has("background_color_2"):
			var c: Array = data["background_color_2"]
			flag.background_color_2 =  Color(c[0],c[1],c[2])
		if data.has("background_color_3"):
			var c: Array = data["background_color_3"]
			flag.background_color_3 =  Color(c[0],c[1],c[2])
		if data.has("icon_1_color"):
			var c: Array = data["icon_1_color"]
			flag.icon_1_color =  Color(c[0],c[1],c[2])
		if data.has("icon_2_color"):
			var c: Array = data["icon_2_color"]
			flag.icon_2_color =  Color(c[0],c[1],c[2])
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
			flag.canton_background_color_1 =  Color(c[0],c[1],c[2])
		if data.has("canton_background_color_2"):
			var c: Array = data["canton_background_color_2"]
			flag.canton_background_color_2 =  Color(c[0],c[1],c[2])
		if data.has("canton_background_color_3"):
			var c: Array = data["canton_background_color_3"]
			flag.canton_background_color_3 =  Color(c[0],c[1],c[2])
		if data.has("canton_icon_1_color"):
			var c: Array = data["canton_icon_1_color"]
			flag.canton_icon_1_color =  Color(c[0],c[1],c[2])
		if data.has("canton_icon_2_color"):
			var c: Array = data["canton_icon_2_color"]
			flag.canton_icon_2_color =  Color(c[0],c[1],c[2])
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
		
static func add_missing_flags(db: Database) -> void:
	for tag in db.country_data.get_tag_list():
		if tag not in db.flag_data.flags.keys():
			var flag: Flag = Flag.new()
			db.flag_data.flags[tag] = flag

static func import_province_image(map: Map) -> void:
	var province_image: Image = BaseImporter.read_image(PROVINCE_IMAGE_PATH)
	map.set_province_image(province_image)
	
static func import_normal_image(map: Map) -> void:
	var normal_image: Image = BaseImporter.read_image(NORMAL_IMAGE_PATH)
	map.set_normal_image(normal_image)


static func import_config(map: Map) -> void:
	var data: Dictionary = BaseImporter.read_json(MAP_CONFIG_PATH)
	if data.has("map_projection"):
			match data["map_projection"]:
				"SPHERE":
					map.set_projection(Map.ProjectionType.SPHERE)
				"FLAT":
					map.set_projection(Map.ProjectionType.FLAT)
				_:
					push_warning("Unknown projection, defaults to flat")
