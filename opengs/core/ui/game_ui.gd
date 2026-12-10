extends CanvasLayer
class_name GameUI
# Manages the addition and removal of UI Components


var projection: UIProjection
var map_mode: UIMapMode
var datetime: UIDateTime
var province_info: UIProvinceInfo


var editor: UIEditor

###########EDITOR#################
func initiate_editor() -> void:
	var editor_scene: PackedScene	= load("res://editor/ui/ui_editor.tscn")
	editor = editor_scene.instantiate()
	self.add_child(editor)


func initiate_projection() -> void:
	var projection_scene: PackedScene = load("res://editor/ui/ui_projection.tscn")
	projection = projection_scene.instantiate()
	self.add_child(projection)
	
###########GAME#################
func initiate_datetime() -> void:
	var datetime_scene: PackedScene = load("res://core/ui/ui_datetime.tscn")
	datetime = datetime_scene.instantiate()
	self.add_child(datetime)


func initiate_province_info() -> void:
	var province_info_scene: PackedScene = load("res://game/ui/ui_province_info.tscn")
	province_info = province_info_scene.instantiate()
	self.add_child(province_info)


###########CORE/BOTH#################
func initiate_map_mode() -> void:
	var map_mode_scene: PackedScene = load("res://core/ui/ui_map_mode.tscn")
	map_mode = map_mode_scene.instantiate()
	self.add_child(map_mode)


func clear() -> void:
	for node in get_children():
		node.queue_free()
