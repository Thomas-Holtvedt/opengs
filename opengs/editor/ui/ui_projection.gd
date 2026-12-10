extends PanelContainer
class_name UIProjection

signal change_projection_requested(projection: Map.ProjectionType)


func _on_b_flat_button_up() -> void:
	change_projection_requested.emit(Map.ProjectionType.FLAT)


func _on_b_sphere_button_up() -> void:
	change_projection_requested.emit(Map.ProjectionType.SPHERE)


func _on_b_reapeating_button_up() -> void:
	change_projection_requested.emit(Map.ProjectionType.REPEATING)
