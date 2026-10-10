extends Resource

class_name Territory

var id: String
var color: Color
var provinces: Array[Province]

func _init(territory_id: String, territory_color: Color = Color.BLACK) -> void:
	self.id = territory_id
	self.color = territory_color
