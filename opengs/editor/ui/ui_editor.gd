extends TabBar
class_name UIEditor

@onready var province_editor = $ProvinceEditor
@onready var world_editor = $WorldEditor

func populate_buttons(db: Database, map: Map) -> void:
	province_editor.populate_buttons(db)
	world_editor.populate_buttons(db)
	world_editor.update(db, map) #No need to update this more than once 

func update_values(province_id: String, db: Database) -> void:
	province_editor.update(province_id, db)

	#If no tab open on province click, open the Province Tab
	if current_tab == -1:
		current_tab = 0

func _on_tab_changed(tab: int) -> void:
	match tab:
		-1:
			# Deselected and no tab open
			province_editor.hide()
			world_editor.hide()
		0:
			# Province Editor Tab
			province_editor.show()
			world_editor.hide()
		1:
			# World Editor Tab
			province_editor.hide()
			world_editor.show()
