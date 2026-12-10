extends Control
class_name LoadingScreen


func set_task_text(text: String) -> void:
	$LTask.text = text
	print(text)
	
# Game entry point
# Loading screen while the map is created and data loads on a seperate thread

#const APP_ROOT_SCENE_PATH: String = "res://core/app_root.tscn"
#
#var scene_load_progress: Array[float] = []
#var scene_load_status: ResourceLoader.ThreadLoadStatus
#
#
#func _ready() -> void:
	#ResourceLoader.load_threaded_request(APP_ROOT_SCENE_PATH)
#
#
#func _process(_delta: float) -> void:
	#scene_load_status = ResourceLoader.load_threaded_get_status(APP_ROOT_SCENE_PATH, scene_load_progress)
	#$LPercentage.text = get_percentage(scene_load_progress[0])
	#if scene_load_status == ResourceLoader.THREAD_LOAD_LOADED:
		#var new_scene: PackedScene = ResourceLoader.load_threaded_get(APP_ROOT_SCENE_PATH)
		#get_tree().change_scene_to_packed(new_scene)
#
#
#func get_percentage(number: float) -> String:
	#return str(floor(number*100))+"%"
