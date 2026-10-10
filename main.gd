extends Node3D
class_name Main


# Node references
@onready var db: Database = $GameState/Database
@onready var map: Map = $GameState/Map
@onready var text_flag_generator: TextFlagGenerator = $Utilities/TextFlagGenerator
@onready var loading_screen: LoadingScreen = $LoadingScreen
@onready var ui_manager: Control = $UIManager
@onready var game_state: GameState = $GameState


func _ready() -> void:
	#Data Imports
	loading_screen.set_task_text("Importing definition data")
	Importer.import_terrain_definition(db)
	Importer.import_province_definition(db)
	Importer.import_territory_definition(db)
	Importer.import_country_definition(db)
	Importer.import_ideology_definition(db)
	
	loading_screen.set_task_text("Importing history data")
	Importer.import_province_history(db)
	Importer.import_territory_history(db)
	Importer.import_country_history(db)
	
	loading_screen.set_task_text("Data quality control")
	Importer.control_provinces(db)
	Importer.control_territories(db)
	Importer.control_countries(db)
	
	loading_screen.set_task_text("Importing flag data")
	Importer.import_flag_components(db)
	Importer.import_flag_history(db)
	Importer.add_missing_flags(db)
	
	loading_screen.set_task_text("processing flags")
	await text_flag_generator.create_all_text_flags(db)
	
	loading_screen.set_task_text("Importing map data")
	Importer.import_province_image(map)
	Importer.import_normal_image(map)
	Importer.import_config(map)
	Importer.import_map_fonts(map)

	loading_screen.set_task_text("Constructing Map")
	map.generate_map_textures(db)
	map.set_map_mode(map.MapModeType.POLITICAL)
	game_state.set_projection(map.get_projection())
	
	loading_screen.set_task_text("Creating Map Labels")
	map.create_all_country_labels(db)
	
	loading_screen.set_task_text("Setting up UI")
	ui_manager.initiate_ui_projection()
	ui_manager.initiate_ui_map_mode()
	
	loading_screen.set_task_text("Connecting UI Signals")
	_connect_ui_signals()
	
	
	loading_screen.hide()


func _connect_ui_signals() -> void:
	ui_manager.ui_projection.change_projection_requested.connect(_on_ui_projection_change_projection_requested)
	ui_manager.ui_map_mode.change_map_mode_requested.connect(_on_ui_change_map_mode_requested)


func _on_ui_projection_change_projection_requested(new_projection: Map.ProjectionType) -> void:
	game_state.set_projection(new_projection)	


func _on_ui_change_map_mode_requested(new_map_mode: Map.MapModeType) -> void:
	map.set_map_mode(new_map_mode)
