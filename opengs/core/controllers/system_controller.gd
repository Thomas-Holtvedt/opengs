extends Node
class_name SystemController
# As of now used for all actions that does not directly control the camera

signal province_select_requested
signal escape_pressed

func _unhandled_input(event: InputEvent) -> void:
	
	if event.is_action_pressed("province_select"):
		province_select_requested.emit(event)
		
	if event.is_action_pressed("Exit"):
		escape_pressed.emit()
