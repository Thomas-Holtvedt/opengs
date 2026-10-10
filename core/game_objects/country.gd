extends Resource

class_name Country

enum Ideology { DEMOCRACY, COMMUNISM }

var tag: String
var base_name: String
var map_color: Color
var ideology: Ideology
var owned_provinces: Array[Province]
var capital: Province:
	set(value):
		if capital == value:
			return
		if capital != null:
			var old: ProvinceProperty = capital.find_property(ProvinceCapital)
			if old != null:
				capital.remove_property(old)
		capital = value
		if capital != null:
			capital.add_property(ProvinceCapital.new(capital, self))
var flag: Flag  #Data to be used with FlagDisplay
var text_flag: Texture2D # Small whole-flag texture for inline use in text (RichTextLabel, etc.)


func _init(country_tag: String) -> void:
	self.tag = country_tag
	self.flag = Flag.new()
	self.flag.id = country_tag


# Ownership bookkeeping, called by the Province.province_owner setter. The first province
# a country gains becomes its capital; losing the capital promotes the next owned one.
func add_owned(province: Province) -> void:
	owned_provinces.append(province)
	if capital == null:
		capital = province


func remove_owned(province: Province) -> void:
	owned_provinces.erase(province)
	if capital == province:
		capital = owned_provinces[0] if not owned_provinces.is_empty() else null
