extends Node3D
class_name Main

# OPEN GRAND STRATEGY
# Created by Thomas Holtvedt (AKA Good Solution Interactive) and licenced under the MIT Licence (See the licence for details).
# Credits are appreciated but not necessary as stated per licence.

# Main class manages the overall game state
# Bootstrapping of core and game state components, including Application UI
# Will also handle signals that touch application layer

# General concepts:
# Signal up, node down. Nodes know all children but not parents or siblings.
# No globals
# Most of data and simulation is done in C++ and gdextension, see docs for details


enum GameState {MENU, GAME, EDITOR}


# Node references
@onready var importer: Importer = $Importer
@onready var game_coordinator: GameCoordinator = $GameCoordinator
@onready var db: Database = $GameCoordinator/Database
@onready var map: Map = $GameCoordinator/Map
@onready var sim: Simulation = $GameCoordinator/Simulation
@onready var text_flag_generator: TextFlagGenerator = $Utilities/TextFlagGenerator


@onready var game_ui: GameUI = $GameCoordinator/GameUI
@onready var app_ui: AppUI = $AppUI


func _ready() -> void:
	app_ui.initiate_loading_screen()
	importer.import_definition_data()
	importer.import_assets(db, map)

	app_ui.initiate_pause_menu()
	app_ui.pause_menu.continue_play_requested.connect(on_continue_play_requested)
	app_ui.pause_menu.main_menu_requested.connect(on_main_menu_requested)
	app_ui.pause_menu.quit_requested.connect(_on_quit_requested)
	app_ui.pause_menu.settings_menu_requested.connect(on_settings_menu_requested)

	set_game_state(GameState.MENU)

func set_game_state(new_state: GameState) -> void:
	game_ui.clear()
	app_ui.initiate_loading_screen()
	
	match new_state:
		GameState.MENU:
			print("Starting MENU")
			sim.reset_date()
			importer.import_history_data(db)
			await text_flag_generator.create_all_text_flags(db)
			game_coordinator.initiate_map()
			
			app_ui.initiate_main_menu()
			app_ui.main_menu.request_game_mode.connect(set_game_state)
			app_ui.main_menu.request_editor_mode.connect(set_game_state)
			app_ui.main_menu.request_exit.connect(_on_quit_requested)
			game_coordinator.controllers.sc.escape_pressed.connect(_on_system_controller_escape_pressed)
			
		GameState.GAME:
			print("Starting GAME")
			game_coordinator.initiate_game()
			app_ui.remove_main_menu_screen()

		GameState.EDITOR:
			print("Starting EDITOR")
			game_coordinator.initiate_editor()
			app_ui.remove_main_menu_screen()
			
	game_coordinator.current_game_state = new_state
	app_ui.remove_loading_screen()
	
	
# Called from UI
func on_continue_play_requested() -> void:
	game_coordinator.unpause_game()
	app_ui.close_pause_menu()

func on_main_menu_requested() -> void:
	set_game_state(GameState.MENU)
	game_coordinator.is_paused = false
	app_ui.close_pause_menu()

func on_settings_menu_requested() -> void:
	print("Settings not implemented")
	app_ui.close_pause_menu()

func _on_quit_requested() -> void:
	get_tree().quit()


# Called from Controller key input
func _on_system_controller_escape_pressed() -> void:
	match game_coordinator.current_game_state:
		GameState.MENU:
			_on_quit_requested()
		GameState.GAME:
			if game_coordinator.is_paused:
				game_coordinator.unpause_game()
				app_ui.close_pause_menu()
			else:
				game_coordinator.pause_game()
				app_ui.open_pause_menu()

		GameState.EDITOR:
			if game_coordinator.is_paused:
				game_coordinator.unpause_game()
				app_ui.close_pause_menu()
			else:
				game_coordinator.pause_game()
				app_ui.open_pause_menu()
