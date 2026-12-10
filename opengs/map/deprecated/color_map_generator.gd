extends Resource
class_name ColorMapGenerator

const SIZE: int = 256
const UNMAPPED_COLOR: Color = Color.MAGENTA
const WATER_COLOR: Color = Color("1b3b5a")


func build(db: Database) -> Image:
	var color_map: Image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	color_map.fill(UNMAPPED_COLOR)
	
	for province_id: String in db.province_data.get_id_list():
		var map_color: Color
		if db.province_data.is_land(province_id):
			var owner: String = db.province_data.get_owner(province_id)
			map_color = CustomColor.unpack_color(db.country_data.get_map_color(owner))
		else:
			map_color = WATER_COLOR
		@warning_ignore("integer_division")
		color_map.set_pixel(
		db.province_data.get_index(province_id) % SIZE,
		db.province_data.get_index(province_id) / SIZE,
		map_color)
	return color_map
		
