extends Resource

class_name Country

enum Ideology { DEMOCRACY, COMMUNISM }

var tag: String
var base_name: String
var map_color: Color
var ideology: Ideology
var owned_provinces: Array[Province]
# The setter keeps a ProvinceCapital property attached to the capital province, so the map
# can draw the capital icon without knowing about countries.
var capital: Province:
	set(value):
		if capital == value:
			return
		if capital != null:
			var old: ProvinceProperty = capital.find_p