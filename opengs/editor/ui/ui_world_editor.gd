extends PanelContainer
class_name UIWorldEditor

signal change_projection_requested(projection: Map.ProjectionType)
signal change_country_label_font_requested
signal change_country_label_font_color_requested

@onready var button_country_label_font = %OBCountryLabelFont
@onready var color_country_label_font = %CPBCountryLabelFont


var font_index_dict: Dictionary[String, int]



func populate_buttons(db: Database) -> void:
	var font_index = 0
	for font: String in db.font_list.keys():
		button_country_label_font.add_item(font)
		font_index_dict[font] = font_index
		font_index += 1

func update(db: Database, map: Map) -> void:
	var font_name: String = map.country_label_manager.country_label_font
	print(font_name)
	button_country_label_font.select(font_index_dict[font_name])
	


func _on_b_flat_button_up() -> void:
	change_projection_requested.emit(Map.ProjectionType.FLAT)


func _on_b_sphere_button_up() -> void:
	change_projection_requested.emit(Map.ProjectionType.SPHERE)


func _on_b_reapeating_button_up() -> void:
	change_projection_requested.emit(Map.ProjectionType.REPEATING)


func _on_ob_country_label_font_item_selected(index: int) -> void:
	var id = button_country_label_font.get_item_text(index)
	change_country_label_font_requested.emit(id)


func _on_cpb_country_label_font_color_changed(color: Color) -> void:
	var id = button_country_label_font.get_item_text(button_country_label_font.selected)
	change_country_label_font_color_requested.emit(id, color)
