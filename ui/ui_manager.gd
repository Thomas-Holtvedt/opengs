extends Control
class_name UIManager
# Manages the addition and removal of UI components
var ui_projection: UIProjection
var ui_map_mode: UIMapMode


func initiate_ui_projection() -> void:
	var ui_projection_scene: PackedScene = load("res://editor/ui/ui_projection.tscn")
	ui_projection = ui_projection_scene.instantiate()
	self.add_child(ui_projection)
	

func initiate_ui_map_mode() -> void:
	var ui_map_mode_scene: PackedScene = load("res://core/ui/ui_map_mode.tscn")
	ui_map_mode = ui_map_mode_scene.instantiate()
	self.add_child(ui_map_mode)
