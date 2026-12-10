extends Node
class_name GameCoordinator
# Use when combining different game objects, ex. controller + map
# Also serves as eventbus between the underlying nodes

@onready var controllers: ControllerCoordinator = $ControllerCoordinator
@onready var map: Map = $Map
@onready var db: Database = $Database
@onready var ui: GameUI = $GameUI
@onready var sim: Simulation = $Simulation

var selected_provinces: Array[String] = []
var current_game_state: Main.GameState

var is_paused: bool = false
var pre_pause_speed: Simulation.GameSpeed

## Initiators
func _ready() -> void:
	controllers.province_selected.connect(_on_province_selected)

func initiate_map() -> void:
	map.generate_map_textures(db)
	map.set_map_mode(map.MapModeType.POLITICAL)
	set_projection(map.get_projection())
	map.create_all_country_labels(db)
	
func initiate_editor() -> void:
	ui.initiate_editor()
	ui.editor.populate_buttons(db, map)
	ui.initiate_map_mode()
	
	# Connect all editor ui signals
	ui.map_mode.change_map_mode_requested.connect(map.set_map_mode)
	
	ui.editor.province_editor.province_territory_change_requested.connect(_on_province_territory_change_requested)
	ui.editor.province_editor.province_owner_change_requested.connect(_on_province_owner_change_requested)
	ui.editor.province_editor.province_controller_change_requested.connect(_on_province_controller_change_requested)
	ui.editor.province_editor.province_territory_owner_change_requested.connect(_on_province_territory_owner_change_requested)
	ui.editor.province_editor.province_territory_controller_change_requested.connect(_on_province_territory_controller_change_requested)
	ui.editor.world_editor.change_projection_requested.connect(set_projection)
	ui.editor.world_editor.change_country_label_font_requested.connect(set_country_label_font)
	ui.editor.world_editor.change_country_label_font_color_requested.connect(set_country_label_font)
	

func initiate_game() -> void:
	
	ui.initiate_projection()
			
	ui.initiate_map_mode()
	ui.map_mode.change_map_mode_requested.connect(_on_change_map_mode_requested)
	
	ui.initiate_datetime() 
	ui.datetime.change_game_speed_requested.connect(_on_change_game_speed_requested)
	sim.date_changed.connect(_on_datetime_changed)
	ui.datetime.set_datetime(sim.get_date())
	sim.game_speed = sim.GameSpeed.NORMAL
	
	ui.initiate_province_info()


func _on_province_selected(world_position: Vector3, is_multiple_selected: bool) -> void:
	var pcolor: Color = map.get_pixel_lookup_color(map.world_to_map_position(world_position))
	var pid: String = db.get_province_id(pcolor)
	var powner: String = db.get_province_owner(pid)
	var pcontroller: String = db.get_province_controller(pid)
	var owner_text_flag: Texture2D = db.flag_data.get_text_flag(powner)
	var owner_flag: Flag = db.flag_data.get_flag(powner)
	var controller_text_flag: Texture2D = db.flag_data.get_text_flag(pcontroller)
	var pterrain: String = db.get_province_terrain(pid)
	var pterritory: String = db.get_province_territory(pid)
	var pcenter: Vector2 = db.get_province_center(pid)
	
	if not is_multiple_selected:
		selected_provinces.clear()
	selected_provinces.append(pid)

	
	match current_game_state:
		Main.GameState.MENU:
			pass
		Main.GameState.GAME:
			ui.province_info.update(pid, pcolor, owner_text_flag, owner_flag, db,controller_text_flag, pterrain, pterritory, pcenter)
		Main.GameState.EDITOR:
			ui.editor.update_values(pid, db)




func _on_province_territory_change_requested(new_territory_id: String) -> void:
	# Storing Territories in dict and not array for easy unique.
	var affected_territories: Dictionary[String, bool] = {}
	for province_id: String in selected_provinces:
		affected_territories[db.get_province_territory(province_id)] = true
		db.set_province_territory(province_id, new_territory_id)
		affected_territories[db.get_province_territory(province_id)] = true
		
	# UPDATE MAP MODE
	map.update_map_modes(db,selected_provinces)
	

func _on_province_owner_change_requested(new_owner: String) -> void:
	# Storing countries in dict and not array for easy unique.
	# Need to remake labels and paint for countries who gain or lose province
	var affected_countries: Dictionary[String, bool] = {}
	for province_id: String in selected_provinces:
		affected_countries[db.get_province_owner(province_id)] = true
		db.set_province_owner(province_id, new_owner)
		affected_countries[db.get_province_owner(province_id)] = true
		
	# UPDATE MAP MODE
	map.update_map_modes(db,selected_provinces)
	
	for tag: String in affected_countries:
		map.update_country_label(tag, db)


func _on_province_controller_change_requested(new_controller: String) -> void:
	for province_id: String in selected_provinces:
		db.set_province_controller(province_id, new_controller)
	map.update_map_modes(db,selected_provinces)


func _on_province_territory_owner_change_requested(new_owner: String) -> void:
	var affected_territories: Dictionary[String, bool] = {}
	var affected_countries: Dictionary[String, bool] = {}
	var affected_provinces: Array[String] = []
	for province_id in selected_provinces:
		var territory_id = db.get_province_territory(province_id)
		affected_territories[territory_id] = true
	for territory in affected_territories.keys():
		for province in db.get_territory_owned_province_list(territory):
			if db.get_province_type(province) == "land":
				affected_provinces.append(province)
				affected_countries[db.get_province_owner(province)] = true
				db.set_province_owner(province, new_owner)
				affected_countries[db.get_province_owner(province)] = true
	# UPDATE MAP MODE
	map.update_map_modes(db,affected_provinces)

	for tag: String in affected_countries:
		map.update_country_label(tag, db)


func _on_province_territory_controller_change_requested(new_controller: String) -> void:
	var affected_territories: Dictionary[String, bool] = {}
	var affected_provinces: Array[String] = []
	for province_id in selected_provinces:
		var territory_id = db.get_province_territory(province_id)
		affected_territories[territory_id] = true
	for territory in affected_territories.keys():
		for province in db.get_territory_owned_province_list(territory):
			if db.get_province_type(province) == "land":
				affected_provinces.append(province)
				db.set_province_controller(province, new_controller)
	# UPDATE MAP MODE
	map.update_map_modes(db,affected_provinces)


func set_projection(new_projection: Map.ProjectionType) -> void:
	map.set_projection(new_projection)
	map.build_mesh()
	controllers.cc.set_projection(new_projection, map.get_tile_size())

func _on_change_map_mode_requested(new_map_mode: Map.MapModeType) -> void:
	map.set_map_mode(new_map_mode)

func _on_change_game_speed_requested(new_speed: Simulation.GameSpeed) -> void:
	sim.game_speed = new_speed

func _on_datetime_changed(new_datetime: Dictionary) -> void:
	ui.datetime.set_datetime(new_datetime)


func pause_game() -> void:
	pre_pause_speed = sim.game_speed
	sim.game_speed = sim.GameSpeed.PAUSED
	is_paused = true
	
	
func unpause_game() -> void:
	sim.game_speed = pre_pause_speed
	is_paused = false
	
	
func set_country_label_font(font: String, font_color: Color = Color("000000ff")) -> void:
	var font_file: FontFile = db.font_list[font]
	map.set_country_label_font(font_file, font_color, true)
	
