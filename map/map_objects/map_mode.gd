extends Node
class_name MapMode

const SIZE: int = 256
const UNMAPPED_COLOR: Color = Color.MAGENTA
const WATER_COLOR: Color = Color("1b3b5a")

var color_map_primary := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
var color_map_secondary := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)


#Create
func create_color_maps(db: Database, mmt: Map.MapModeType) -> void:
	color_map_primary.fill(UNMAPPED_COLOR)
	color_map_secondary.fill(UNMAPPED_COLOR)
	
	for province_id: String in db.province_data.get_id_list():
		var map_color_primary: Color
		var map_color_secondary: Color
		
		match mmt:
			Map.MapModeType.POLITICAL:
				if db.province_data.is_land(province_id):
					var p_owner: String = db.province_data.get_owner(province_id)
					map_color_primary = CustomColor.unpack_color(db.country_data.get_map_color(p_owner))
					var p_controller: String = db.province_data.get_controller(province_id)
					map_color_secondary = CustomColor.unpack_color(db.country_data.get_map_color(p_controller))
				else:
					map_color_primary = WATER_COLOR
					map_color_secondary = WATER_COLOR
			Map.MapModeType.IDEOLOGY:
				if db.province_data.is_land(province_id):
					var p_owner: String = db.province_data.get_owner(province_id)
					var owner_ideology: String = db.country_data.get_ideology(p_owner)
					map_color_primary = CustomColor.unpack_color(db.ideology_data.get_map_color(owner_ideology))
					var p_controller: String = db.province_data.get_controller(province_id)
					var controller_ideology: String = db.country_data.get_ideology(p_controller)
					map_color_secondary = CustomColor.unpack_color(db.ideology_data.get_map_color(controller_ideology))
				else:
					map_color_primary = WATER_COLOR
					map_color_secondary = WATER_COLOR
			Map.MapModeType.TERRAIN:
				var p_terrain: String = db.province_data.get_terrain(province_id)
				map_color_primary = CustomColor.unpack_color(db.terrain_data.get_map_color(p_terrain)) 
				map_color_secondary = map_color_primary
				
			Map.MapModeType.PROVINCE:
				var p_color: Color = CustomColor.unpack_color(db.province_data.get_color(province_id))
				map_color_primary = p_color
				map_color_secondary = p_color
			Map.MapModeType.TERRITORY:
				var p_territory: String = db.province_data.get_territory(province_id)
				var t_color: Color = CustomColor.unpack_color(db.territory_data.get_color(p_territory))
				map_color_primary = t_color
				map_color_secondary = t_color
		
		
		@warning_ignore("integer_division")
		color_map_primary.set_pixel(
		db.province_data.get_index(province_id) % SIZE,
		db.province_data.get_index(province_id) / SIZE,
		map_color_primary)
		color_map_secondary.set_pixel(
		db.province_data.get_index(province_id) % SIZE,
		db.province_data.get_index(province_id) / SIZE,
		map_color_secondary)

#Mutate
func update_color_maps() -> void:
	pass

#return
func get_color_maps() -> Array[Image]:
	return [color_map_primary, color_map_secondary]
