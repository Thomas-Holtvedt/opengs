extends Node
class_name ControllerCoordinator
# Use to combine several controllers


signal province_selected

@onready var cc: CameraController = $CameraController
@onready var sc: SystemController = $SystemController


func _ready() -> void:
	sc.province_select_requested.connect(_on_province_select_requested)


func _on_province_select_requested(event: InputEvent):
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var raycast_result: Dictionary = cc.shoot_ray(mouse_pos)
	if not raycast_result.is_empty():
		var world_position := Vector3(raycast_result.position.x, raycast_result.position.y, raycast_result.position.z)
		province_selected.emit(world_position, event.shift_pressed)
