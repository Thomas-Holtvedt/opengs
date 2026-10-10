extends Node
class_name GameState
# Use when combining different game objects, ex. controller + map

@onready var controllers: ControllerCoordinator = $ControllerCoordinator
@onready var map: Map = $Map
@onready var db: Database = $Database


var selected_provinces: Array[Province] = []


func _ready() -> void:
	controllers.province_selected.connect(_on_province_selected)


func _on_province_selected(world_position: Vector3, is_multiple_selected: bool) -> void:
	var pcolor: Color = map.get_pixel_lookup_color(map.world_to_map_position(world_position))
	var pid: String = db.province_data.get_id_from_color(CustomColor.gcolor_to_packed(pcolor))
	print(pid)


func set_projection(new_projection: Map.ProjectionType) -> void:
	map.set_projection(new_projection)
	map.build_mesh()
	controllers.cc.set_projection(new_projection, map.get_tile_size())
