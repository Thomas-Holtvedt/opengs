extends ProvinceProperty

class_name ProvinceCapital

# Marks a province as the capital of a country. Attached and detached exclusively by the
# Country.capital setter, so it always mirrors that field.

const ICON: Texture2D = preload("res://assets/icons/capital.png")

var country: Country


func _init(target_province: Province, owning_country: Country) -> void:
	super(target_province)
	country = owning_country


func get_icon() -> Texture2D:
	return ICON
