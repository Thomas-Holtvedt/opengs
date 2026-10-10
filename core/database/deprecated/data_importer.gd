extends Resource
class_name DataImporter

var _province_importer: ProvinceImporter = ProvinceImporter.new()
var _territory_importer: TerritoryImporter = TerritoryImporter.new()
var _country_importer: CountryImporter = CountryImporter.new()
var _flag_importer: FlagImporter = FlagImporter.new()
var _map_importer: MapImporter = MapImporter.new()


func import_definitions(db: Database) -> void:
	_province_importer.import_definition(db)
	_territory_importer.import_definition(db)
	_country_importer.import_definition(db)


func import_histories(db: Database) -> void:
	_province_importer.import_history(db)
	_territory_importer.import_history(db)
	_country_importer.import_history(db)


func import_flags(db: Database) -> void:
	_flag_importer.import_components(db)
	_flag_importer.import_history(db)

func import_map_data(map: Map) -> void:
	_map_importer.import_province_image(map)
	_map_importer.import_config(map)
