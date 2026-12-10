extends SimulationBridge
class_name Simulation

# Inherits from C++ GDExtension class
# See docs for GDExtension functions

signal date_changed(date_time: Dictionary)

enum GameSpeed 
{
	PAUSED = 0,
	NORMAL = 1,
	FAST   = 3,
	MAX    = 10
}

@export_category("Game Start Date")
@export_range(-4000, 4000) var start_year_: int = 0
@export_range(1, 12) var start_month_: int = 1
@export_range(1, 31) var start_day_: int = 1
@export_range(0, 23) var start_hour_: int = 0

@export_category("Game Settings")
@export var game_speed: GameSpeed = GameSpeed.PAUSED

var tick_counter: float = 0.0

func _ready() -> void:
	reset_date()

func _process(delta: float) -> void:
	if game_speed == GameSpeed.PAUSED:
		return
	tick_counter += delta * game_speed
	if tick_counter >= 1.0:
		tick_counter -= 1.0
		advance_hour()
		date_changed.emit(get_date())

func reset_date() -> void:
	set_date(start_year_,start_month_,start_day_,start_hour_)
