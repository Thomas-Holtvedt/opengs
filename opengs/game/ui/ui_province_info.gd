extends PanelContainer
class_name UIProvinceInfo

@onready var id_label: Label = $VB/GridContainer/LabelProvinceID
@onready var color_picker: ColorPickerButton = $VB/GridContainer/ColorPickerProvinceColor
@onready var owner_label: RichTextLabel = $VB/GridContainer/LabelOwner
@onready var controller_label: RichTextLabel = $VB/GridContainer/LabelController
@onready var territory_label: Label = $VB/GridContainer/LabelTerritory
@onready var center_label: Label = $VB/GridContainer/LabelPosition
@onready var terrain_label: Label = $VB/GridContainer/LabelTerrain
@onready var flag: FlagDisplay = $VB/FlagDisplay

func update(province_id: String, province_color: Color, owner_text_flag: Texture2D, owner_flag: Flag, db: Database,
controller_text_flag: Texture2D, province_terrain: String, province_territory: String, province_center: Vector2) -> void:
	id_label.text = province_id
	color_picker.color = province_color
	
	owner_label.clear()
	owner_label.add_image(owner_text_flag)
	controller_label.clear()
	controller_label.add_image(controller_text_flag)
	
	flag.database = db
	flag.apply_flag(owner_flag)
	
	terrain_label.text = province_terrain
	
	territory_label.text = province_territory
	
	center_label.text = str(province_center)
