extends PanelContainer
class_name UIMapMode

signal change_map_mode_requested(mm: Map.MapModeType)


func _ready() -> void:
	$GridContainer/ButtonPolitical.button_up.connect(_on_button_political_button_up)
	$GridContainer/ButtonIdeology.button_up.connect(_on_button_ideology_button_up)
	$GridContainer/ButtonProvince.button_up.connect(_on_button_province_button_up)
	$GridContainer/ButtonTerritory.button_up.connect(_on_button_territory_button_up)
	$GridContainer/ButtonTerrain.button_up.connect(_on_button_terrain_button_up)


func _on_button_political_button_up() -> void:
	change_map_mode_requested.emit(Map.MapModeType.POLITICAL)


func _on_button_ideology_button_up() -> void:
	change_map_mode_requested.emit(Map.MapModeType.IDEOLOGY)


func _on_button_province_button_up() -> void:
	change_map_mode_requested.emit(Map.MapModeType.PROVINCE)


func _on_button_territory_button_up() -> void:
	change_map_mode_requested.emit(Map.MapModeType.TERRITORY)


func _on_button_terrain_button_up() -> void:
	change_map_mode_requested.emit(Map.MapModeType.TERRAIN)
