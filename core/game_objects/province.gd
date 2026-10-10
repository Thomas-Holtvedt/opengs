extends Resource

class_name Province

enum Type { LAND, LAKE, OCEAN }
enum Terrain { FOREST, HILLS, MOUNTAIN, PLAINS, URBAN, JUNGLE, MARSH, DESERT, DEEP_OCEAN, SHALLOW_SEA, FJORDS, LAKES }

static func is_land(p: Province) -> bool:
	return p.type == Type.LAND

static func is_ocean(p: Province) -> bool:
	return p.type == Type.OCEAN

var id: String
var color: Color
var type: Type
var terrain: Terrain
var center: Vector2i
var pixel_bounds: Rect2i
## Position in the color map, assigned by Database.set_province in import order.
var lookup_index: int = -1
var properties: Array[ProvinceProperty] = []


var territory: Territory:
	set(value):
		if territory != null:
			territory.provinces.erase(self)
		territory = value
		if territory != null:
			territory.provinces.append(self)

var province_owner: Country:
	set(value):
		if province_owner != null:
			province_owner.remove_owned(self)
		province_owner = value
		if province_owner != null:
			province_owner.add_owned(self)

var province_controller: Country


func _init(province_id: String, province_type: Type, province_color: Color, province_center: Vector2i, province_terrain: Terrain) -> void:
	self.id = province_id
	self.color = province_color
	self.center = province_center
	self.type = province_type
	self.terrain = province_terrain


func add_property(property: ProvinceProperty) -> void:
	properties.append(property)


func remove_property(property: ProvinceProperty) -> void:
	properties.erase(property)


func find_property(type: Script) -> ProvinceProperty:
	for property: ProvinceProperty in properties:
		if is_instance_of(property, type):
			return property
	return null
