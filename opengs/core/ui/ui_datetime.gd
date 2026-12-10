extends PanelContainer
class_name UIDateTime

signal change_game_speed_requested

@onready var label_hour: Label = $HBC/Hour
@onready var label_day: Label = $HBC/Day
@onready var label_month: Label = $HBC/Month
@onready var label_year: Label = $HBC/Year

func set_datetime(datetime: Dictionary) -> void:
	label_hour.text = "%02d:00" % datetime["hour"]
	label_day.text = "%02d" % datetime["day"]
	label_month.text = "%02d" % datetime["month"]
	label_year.text = str(datetime["year"])


func _on_b_pause_button_up() -> void:
	change_game_speed_requested.emit(Simulation.GameSpeed.PAUSED)


func _on_b_normal_button_up() -> void:
	change_game_speed_requested.emit(Simulation.GameSpeed.NORMAL)


func _on_b_fast_button_up() -> void:
	change_game_speed_requested.emit(Simulation.GameSpeed.FAST)


func _on_b_max_button_up() -> void:
	change_game_speed_requested.emit(Simulation.GameSpeed.MAX)
