extends CanvasLayer
class_name AppUI
# Manages the addition and removal of UI Screens
# This includes settings, menus, loading screens etc.
# Basically UI on the application layer and not game layer


var main_menu: UIMainMenu
var loading_screen: LoadingScreen
var pause_menu: PauseMenu


# Main Menu Functions
func initiate_main_menu() -> void:
	var main_menu_scene: PackedScene = load("res://core/ui/ui_main_menu.tscn")
	main_menu = main_menu_scene.instantiate()
	self.add_child(main_menu)

func remove_main_menu_screen() -> void:
	if main_menu != null:
		main_menu.queue_free()


# Loading Screen Functions
func initiate_loading_screen() -> void:
	if loading_screen == null:
		var loading_screen_scene: PackedScene = load("res://core/ui/ui_loading_screen.tscn")
		loading_screen = loading_screen_scene.instantiate()
		self.add_child(loading_screen)
		loading_screen.set_task_text("Loading Game")

func remove_loading_screen() -> void:
	if loading_screen != null:
		loading_screen.queue_free()


# Pause Menu Functions
func initiate_pause_menu() -> void:
	var pause_menu_scene: PackedScene = load("res://core/ui/ui_pause_menu.tscn")
	pause_menu = pause_menu_scene.instantiate()
	pause_menu.hide()
	self.add_child(pause_menu)

func open_pause_menu() -> void:
	pause_menu.show()

func close_pause_menu() -> void:
	pause_menu.hide()

# General
func clear() -> void:
	for node in get_children():
		node.queue_free()
