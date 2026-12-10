extends PanelContainer
class_name UIMainMenu

signal request_game_mode
signal request_editor_mode
signal request_exit


func _on_b_play_button_up() -> void:
	request_game_mode.emit(Main.GameState.GAME)


func _on_b_editor_button_up() -> void:
	request_editor_mode.emit(Main.GameState.EDITOR)


func _on_b_exit_button_up() -> void:
	request_exit.emit()
