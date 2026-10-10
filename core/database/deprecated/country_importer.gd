extends BaseImporter
class_name CountryImporter

const COUNTRY_DEFINITION_PATH: String = "res://data/definitions/countries.txt"
const COUNTRY_HISTORY_PATH: String = "res://data/history/countries/"

func import_definition(db: Database) -> void:
	for line: String in read_lines(COUNTRY_DEFINITION_PATH):
		var fields: PackedStringArray = line.split(";")
		if fields.size() < 1: #Skip incomplete rows
			continue
		var country: Country = Country.new(fields[0])
		db.set_country(country)

func import_history(db: Database) -> void:
	for country: Country in db.get_country_list():
		var data: Dictionary = read_json(COUNTRY_HISTORY_PATH + country.tag + ".json")
		if data.is_empty():
			continue
		set_matching_fields(country, data)

		if data.has("map_color"):
			var c: Array = data["map_color"]
			if c.size() >= 3:
				country.map_color = Color(c[0], c[1], c[2])
			else:
				push_warning("Invalid map_color for country %s, expected 3 components, got %d" % [country.tag, c.size()])

		if data.has("ideology"):
			match data["ideology"]:
				"DEMOCRACY":
					country.ideology = Country.Ideology.DEMOCRACY
				"COMMUNISM":
					country.ideology = Country.Ideology.COMMUNISM
				_:
					push_warning("Unknown ideology '%s' for country %s" % [data["ideology"], country.tag])
					
		if data.has("capital"):
			var capital: Province = db.get_province(data.get("capital"))
			if capital != null and capital.province_owner == country:
				country.capital = capital
			else:
				push_warning("Capital '%s' of country %s is missing or not owned" % [data["capital"], country.tag])
