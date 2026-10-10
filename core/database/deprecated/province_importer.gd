extends BaseImporter
class_name ProvinceImporter

const PROVINCE_DEFINITION_PATH: String = "res://data/definitions/provinces.txt"
const PROVINCE_HISTORY_PATH: String = "res://data/history/provinces/provinces.json"
const DEFAULT_OWNER_TAG: String = "NNN"

func import_definition(db: Database) -> void:
	for line: String in read_lines(PROVINCE_DEFINITION_PATH):
		var fields: PackedStringArray = line.split(";")
		if fields.size() < 8: #Skip incomplete rows
			continue
		var province: Province = Province.new(
			fields[0],
			Province.Type[fields[1].to_upper()],
			Color(fields[2].to_float()/255, fields[3].to_float()/255, fields[4].to_float()/255),
			Vector2i(fields[5].to_int(), fields[6].to_int()),
			Province.Terrain[fields[7].to_upper()]
		)
		db.set_province(province)

func import_history(db: Database) -> void:
	var all_province_history: Dictionary = read_json(PROVINCE_HISTORY_PATH)
	for province: Province in db.get_province_list(Province.is_land): #Only land provinces will have history data
		var province_history: Dictionary = all_province_history.get(province.id)
		if province_history:
			set_matching_fields(province, province_history)
			var owner_tag: String = province_history.get("province_owner","")
			province.province_owner = db.get_country(owner_tag)
			if province.province_owner == null:
				push_warning("Unknown province_owner '%s' for province %s, falling back to Default" % [owner_tag, province.id])
				province.province_owner = db.get_country(DEFAULT_OWNER_TAG)

			var controller_tag: String = province_history.get("province_controller","")
			province.province_controller = db.get_country(controller_tag)
			if province.province_controller == null:
				push_warning("Unknown province_controller '%s' for province %s, falling back to Default" % [controller_tag, province.id])
				province.province_controller = db.get_country(DEFAULT_OWNER_TAG)
