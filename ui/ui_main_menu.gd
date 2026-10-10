extends CanvasLayer

class_name MainMenu

signal request_game_mode
signal request_editor_mode


func _on_b_play_button_up() -> void:
	request_game_mode.emit()


func _on_b_editor_button_up() -> void:
	request_editor_mode.emit()
