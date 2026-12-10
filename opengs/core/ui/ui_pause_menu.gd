extends PanelContainer
class_name PauseMenu

signal continue_play_requested
signal settings_menu_requested
signal main_menu_requested
signal quit_requested


func _on_b_continue_button_up() -> void:
	continue_play_requested.emit()


func _on_b_settings_button_up() -> void:
	settings_menu_requested.emit()


func _on_b_main_menu_button_up() -> void:
	main_menu_requested.emit()


func _on_b_quit_button_up() -> void:
	quit_requested.emit()
