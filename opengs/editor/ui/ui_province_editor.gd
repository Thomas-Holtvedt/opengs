extends PanelContainer
class_name UIProvinceEditor

signal province_territory_change_requested
signal province_owner_change_requested
signal province_controller_change_requested
signal province_territory_owner_change_requested
signal province_territory_controller_change_requested

@onready var label_province_id: Label = %LProvinceID
@onready var button_province_territory: OptionButton = %OBTerritoryID
@onready var button_province_owner: OptionButton = %OBProvinceOwner
@onready var button_province_controller: OptionButton = %OBProvinceController
@onready var button_province_territory_owner: OptionButton = %OBProvinceTerritoryOwner
@onready var button_province_territory_controller: OptionButton = %OBProvinceTerritoryController

var country_index_dict: Dictionary[String, int]
var territory_index_dict: Dictionary[String, int]

var is_controller_owner: bool = false

func update(pid: String, db: Database) -> void:
	
	label_province_id.text = pid
	button_province_territory.select(territory_index_dict.get(db.get_province_territory(pid)))
	button_province_owner.select(country_index_dict.get(db.get_province_owner(pid)))
	button_province_controller.select(country_index_dict.get(db.get_province_controller(pid)))
	button_province_territory_owner.select(-1)
	button_province_territory_controller.select(-1)


func populate_buttons(db: Database) -> void:
	var country_index = 0
	for tag: String in db.get_country_list():
		button_province_owner.add_item(tag)
		button_province_controller.add_item(tag)
		button_province_territory_owner.add_item(tag)
		button_province_territory_controller.add_item(tag)
		country_index_dict[tag] = country_index
		country_index += 1
		
	var territory_index = 0
	for tid: String in db.get_territory_list():
		button_province_territory.add_item(tid)
		territory_index_dict[tid] = territory_index
		territory_index += 1


func _on_ob_territory_id_item_selected(index: int) -> void:
	var id = button_province_territory.get_item_text(index)
	province_territory_change_requested.emit(id)


func _on_ob_province_owner_item_selected(index: int) -> void:
	var tag = button_province_owner.get_item_text(index)
	province_owner_change_requested.emit(tag)
	if is_controller_owner:
		province_controller_change_requested.emit(tag)


func _on_ob_province_controller_item_selected(index: int) -> void:
	var tag = button_province_controller.get_item_text(index)
	province_controller_change_requested.emit(tag)


func _on_ob_province_territory_owner_item_selected(index: int) -> void:
	var tag = button_province_territory_owner.get_item_text(index)
	province_territory_owner_change_requested.emit(tag)
	if is_controller_owner:
		province_territory_controller_change_requested.emit(tag)

func _on_ob_province_territory_controller_item_selected(index: int) -> void:
	var tag = button_province_territory_controller.get_item_text(index)
	province_territory_controller_change_requested.emit(tag)


func _on_cb_controller_owner_toggled(toggled_on: bool) -> void:
	if toggled_on:
		button_province_controller.disabled = true
		button_province_territory_controller.disabled = true
		is_controller_owner = true
	else:
		button_province_controller.disabled = false
		button_province_territory_controller.disabled = false
		is_controller_owner = false
