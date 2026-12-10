extends StaticBody3D
class_name Map


#Node References
@onready var map_mesh: MeshInstance3D = $MeshInstance3D
@onready var map_collision: CollisionShape3D = $CollisionShape3D
@onready var land3d_material: ShaderMaterial = load("res://map/map_shaders/land3d_shader_material.tres")
@onready var country_label_manager: CountryLabelManager = %CountryLabelManager


enum ProjectionType { SPHERE, FLAT, REPEATING }
enum MapModeType {POLITICAL, IDEOLOGY, PROVINCE, TERRITORY, TERRAIN}


# Private Vars
var map_modes: Dictionary[MapModeType, MapMode] = {}
var _selected_projection: ProjectionType = ProjectionType.FLAT
var _province_image: Image
var _normal_image: Image
var _province_image_offset: Vector2i
var _province_image_factor: int = 10 #times prov image bigger than mesh. 1m = 10px
var _province_image_width: int
var _province_image_height: int
var current_map_mode: MapModeType


func set_country_label_font(font: Font, color: Color = Color(0.0, 0.0, 0.0, 1.0), update: bool = false) -> void:
	country_label_manager.country_label_font = font
	country_label_manager.country_label_font_color = color
	if update:
		country_label_manager.update_font()


func create_all_country_labels(db: Database):
	for country: String in db.get_country_list():
		country_label_manager.destroy_label(country) #To reset labels if new game/ back to mm
		country_label_manager.create_label(db, country, self)
	country_label_manager.projection_orient_labels(self)

func update_country_label(tag: String, db: Database):
	country_label_manager.destroy_label(tag)
	country_label_manager.create_label(db, tag, self)
	country_label_manager.projection_orient_labels(self)

# Size of one map tile in world units. REPEATING lays three of these side by side.
func get_tile_size() -> Vector2:
	return Vector2(_province_image_width, _province_image_height) / float(_province_image_factor)

func get_projection() -> ProjectionType:
	return _selected_projection
	
func get_height() -> int:
	return _province_image_height
	
func get_width() -> int:
	return _province_image_width
	
func get_factor() -> int:
	return _province_image_factor
	
func get_center() -> Vector2:
	return Vector2(get_width(), get_height()) * 0.5

func set_projection(new_projection: ProjectionType) -> void:
	_selected_projection = new_projection
	country_label_manager.projection_orient_labels(self)
	

func set_province_image(province_image: Image) -> void:
	_province_image = province_image
	_province_image_width = _province_image.get_width()
	_province_image_height = _province_image.get_height()
	_province_image_offset = Vector2i(_province_image_width / 2, _province_image_height / 2)

func set_normal_image(normal_image: Image) -> void:
	_normal_image = normal_image

func build_mesh() -> void:
	var mesh = MapMeshGenerator.build_mesh(_selected_projection, Vector2(_province_image_width,_province_image_height),_province_image_factor)
	map_mesh.mesh = mesh
	map_mesh.mesh.material = land3d_material
	land3d_material.set_shader_parameter("tile_count", MapMeshGenerator.get_tile_count(_selected_projection))
	land3d_material.set_shader_parameter("map_size", Vector2(_province_image_width,_province_image_height))
	land3d_material.set_shader_parameter("normal_map_image", ImageTexture.create_from_image(_normal_image))
	var collision_shape = MapMeshGenerator.build_collision(_selected_projection, Vector2(_province_image_width,_province_image_height),_province_image_factor)
	map_collision.shape = collision_shape
	

func generate_map_textures(_db: Database) -> void:
	# Lookup texture
	var lut_image: Image = LutGenerator.build(_province_image, _db)
	land3d_material.set_shader_parameter("lookup_image", ImageTexture.create_from_image(lut_image))
	
	# Color Maps
	for map_mode_type in MapModeType:
		var mm := MapMode.new()
		mm.create_color_maps(_db, MapModeType[map_mode_type])
		map_modes[MapModeType[map_mode_type]] = mm

func update_map_modes(db: Database, province_id_list: Array[String]) -> void:
	for mm in map_modes.values():
		mm.update_color_maps(db, province_id_list)
	set_map_mode(current_map_mode)

	
func set_map_mode(_MapModeType) -> void:
	current_map_mode = _MapModeType
	var cmap_primary: Image = map_modes[_MapModeType].get_color_maps()[0]
	var cmap_secondary: Image = map_modes[_MapModeType].get_color_maps()[1]
	land3d_material.set_shader_parameter("color_map_image_primary", ImageTexture.create_from_image(cmap_primary))
	land3d_material.set_shader_parameter("color_map_image_secondary", ImageTexture.create_from_image(cmap_secondary))



# Converts a hit on the current map mesh to a position on the flat province image.
func world_to_map_position(world_position: Vector3) -> Vector2:
	var tile_size: Vector2 = get_tile_size()
	if _selected_projection == ProjectionType.SPHERE:
		return CustomMath.geo_to_plane(CustomMath.sphere_point_to_geo(world_position), tile_size)
	# Round-tripping through geo wraps REPEATING's side tiles onto the centre tile; a no-op on FLAT.
	var geo: Vector2 = CustomMath.plane_to_geo(Vector2(world_position.x, world_position.z), tile_size)
	return CustomMath.geo_to_plane(geo, tile_size)


func get_pixel_lookup_color(mouse_pos: Vector2) -> Color:
	return _province_image.get_pixel(
		int(mouse_pos.x * _province_image_factor) + _province_image_offset.x,
		int(mouse_pos.y * _province_image_factor) + _province_image_offset.y,
	)
