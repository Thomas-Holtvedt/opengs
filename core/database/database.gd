extends Node
class_name Database
# Holds all data stores. Follows SoA Pattern

var province_data := ProvinceData.new()
var territory_data := TerritoryData.new()
var country_data := CountryData.new()
var flag_data := FlagData.new()
var ideology_data := IdeologyData.new()
var terrain_data := TerrainData.new()

# Cross-store operations only. Anything that touches a single store is called
# on that store directly.
func set_province_owner(province_id: String, new_owner_tag: String) -> void:
	var old_owner_tag: String = province_data.get_owner(province_id)
	province_data.set_owner(province_id, new_owner_tag)
	country_data.add_owned_province(province_id, new_owner_tag)
	country_data.remove_owned_province(province_id, old_owner_tag)


func set_province_controller(province_id: String, new_controller_tag: String) -> void:
	var old_controller_tag: String = province_data.get_controller(province_id)
	province_data.set_controller(province_id, new_controller_tag)
	country_data.add_controlled_province(province_id, new_controller_tag)
	country_data.remove_controlled_province(province_id, old_controller_tag)


func set_province_territory(province_id: String, new_territory_id: String) -> void:
	var old_territory_id: String = province_data.get_territory(province_id)
	province_data.set_territory(province_id, new_territory_id)
	territory_data.add_owned_province(province_id, new_territory_id)
	territory_data.remove_owned_province(province_id, old_territory_id)


func set_country_capital(country_tag: String, capital: String) -> void:
	var capital_owner = province_data.get_owner(capital)
	if country_tag == capital_owner:
		var old_capital: String = country_data.get_capital(country_tag)
		province_data.set_capital(old_capital, false)
		country_data.set_capital(country_tag, capital)
		province_data.set_capital(capital, true)
		
	else:
		print("Province belongs to:" + capital_owner)


func set_country_ideology(country_tag: String, new_ideology: String) -> void:
	var ideology_index: int = ideology_data._get_index(new_ideology)
	if ideology_index != null:
		var country_index: int = country_data._get_index(country_tag)
		country_data._ideology[country_index] = new_ideology
