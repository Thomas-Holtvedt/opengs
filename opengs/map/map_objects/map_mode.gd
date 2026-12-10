extends Node
class_name MapMode

const SIZE: int = 256
const UNMAPPED_COLOR: Color = Color.MAGENTA
const WATER_COLOR: Color = Color("1b3b5a")

var color_map_primary := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
var color_map_secondary := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)

var map_mode_type: Map.MapModeType


#Create
func create_color_maps(db: Database, mmt: Map.MapModeType) -> void:
	color_map_primary.fill(UNMAPPED_COLOR)
	color_map_secondary.fill(UNMAPPED_COLOR)
	map_mode_type = mmt
	
	for province_id: String in db.get_province_list():
		var map_color_primary: Color
		var map_color_secondary: Color
		var province_type: String = db.get_province_type(province_id)
		match mmt:
			Map.MapModeType.POLITICAL:
				if province_type == "land":
					var p_owner: String = db.get_province_owner(province_id)
					map_color_primary = db.get_country_color(p_owner)
					var p_controller: String = db.get_province_controller(province_id)
					map_color_secondary =  db.get_country_color(p_controller)
				else:
					map_color_primary = WATER_COLOR
					map_color_secondary = WATER_COLOR
			Map.MapModeType.IDEOLOGY:
				if province_type == "land":
					var p_owner: String = db.get_province_owner(province_id)
					var owner_ideology: String = db.get_country_ideology(p_owner)
					map_color_primary = db.get_ideology_color(owner_ideology)
					var p_controller: String = db.get_province_controller(province_id)
					var controller_ideology: String = db.get_country_ideology(p_controller)
					map_color_secondary = db.get_ideology_color(controller_ideology)
				else:
					map_color_primary = WATER_COLOR
					map_color_secondary = WATER_COLOR
			Map.MapModeType.TERRAIN:
				var p_terrain: String = db.get_province_terrain(province_id)
				map_color_primary = db.get_terrain_color(p_terrain)
				map_color_secondary = map_color_primary
				
			Map.MapModeType.PROVINCE:
				var p_color: Color = db.get_province_color(province_id)
				map_color_primary = p_color
				map_color_secondary = p_color
			Map.MapModeType.TERRITORY:
				var territory_id: String = db.get_province_territory(province_id)
				var t_color: Color = db.get_territory_color(territory_id)
				map_color_primary = t_color
				map_color_secondary = t_color
		
		
		@warning_ignore("integer_division")
		color_map_primary.set_pixel(
		db.get_province_index(province_id) % SIZE,
		db.get_province_index(province_id) / SIZE,
		map_color_primary)
		color_map_secondary.set_pixel(
		db.get_province_index(province_id) % SIZE,
		db.get_province_index(province_id) / SIZE,
		map_color_secondary)

#Mutate
func update_color_maps(db: Database, province_list: Array[String]) -> void:
	for province_id: String in province_list:
		var map_color_primary: Color
		var map_color_secondary: Color
		var province_type: String = db.get_province_type(province_id)
		match self.map_mode_type:
			Map.MapModeType.POLITICAL:
				if province_type == "land":
					var p_owner: String = db.get_province_owner(province_id)
					map_color_primary = db.get_country_color(p_owner)
					var p_controller: String = db.get_province_controller(province_id)
					map_color_secondary =  db.get_country_color(p_controller)
				else:
					map_color_primary = WATER_COLOR
					map_color_secondary = WATER_COLOR
			Map.MapModeType.IDEOLOGY:
				if province_type == "land":
					var p_owner: String = db.get_province_owner(province_id)
					var owner_ideology: String = db.get_country_ideology(p_owner)
					map_color_primary = db.get_ideology_color(owner_ideology)
					var p_controller: String = db.get_province_controller(province_id)
					var controller_ideology: String = db.get_country_ideology(p_controller)
					map_color_secondary = db.get_ideology_color(controller_ideology)
				else:
					map_color_primary = WATER_COLOR
					map_color_secondary = WATER_COLOR
			Map.MapModeType.TERRAIN:
				var p_terrain: String = db.get_province_terrain(province_id)
				map_color_primary = db.get_terrain_color(p_terrain)
				map_color_secondary = map_color_primary
				
			Map.MapModeType.PROVINCE:
				var p_color: Color = db.get_province_color(province_id)
				map_color_primary = p_color
				map_color_secondary = p_color
			Map.MapModeType.TERRITORY:
				var territory_id: String = db.get_province_territory(province_id)
				var t_color: Color = db.get_territory_color(territory_id)
				map_color_primary = t_color
				map_color_secondary = t_color
		
		
		@warning_ignore("integer_division")
		color_map_primary.set_pixel(
		db.get_province_index(province_id) % SIZE,
		db.get_province_index(province_id) / SIZE,
		map_color_primary)
		color_map_secondary.set_pixel(
		db.get_province_index(province_id) % SIZE,
		db.get_province_index(province_id) / SIZE,
		map_color_secondary)

#return
func get_color_maps() -> Array[Image]:
	return [color_map_primary, color_map_secondary]
