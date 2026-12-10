extends Node3D
class_name CameraController


signal zoom_changed(altitude: float)

@onready var socket: Node3D = $CameraSocket
@onready var camera: Camera3D = $CameraSocket/Camera3D

@export_group("Toggles")
@export var can_move := true
@export var can_zoom := true
@export var can_rotate := true
@export var can_edge_pan := false

@export_group("Speed")
## Screen-heights per second. 1.0 = crosses the visible map in one second.
@export var pan_speed := 1.0
@export var key_rotate_degrees_per_second := 90.0
@export var mouse_rotate_degrees_per_pixel := 0.3
## Each wheel tick moves this fraction closer.
@export_range(0.01, 0.5) var zoom_step := 0.15
@export var edge_pan_margin_pixels := 16

@export_group("Feel")
## Seconds to close half the gap to the target. 0 = instant. Does NOT affect speed.
@export var smoothing_half_life := 0.1

@export_group("Limits")
@export var altitude_min := 5.0
@export var altitude_max := 1000.0
@export var pitch_min_degrees := -90.0
@export var pitch_max_degrees := -15.0
@export var flat_default_pitch_degrees := -90.0
@export var sphere_max_latitude_degrees := 89.0

@export_group("Move To")
@export var move_to_speed := 200.0
@export var move_to_transition := Tween.TRANS_SINE
@export var move_to_ease := Tween.EASE_OUT

var target_position: Vector3
var target_rotation: Vector2   # x = pitch, y = yaw
var target_altitude: float

var current_projection := Map.ProjectionType.FLAT
var map_tile_size := Vector2.ONE
var sphere_radius := 0.0
var _move_to_tween: Tween


func _ready() -> void:
	target_position = position
	target_rotation = Vector2(socket.rotation.x, rotation.y)
	target_altitude = get_altitude()


func _process(delta: float) -> void:
	var ground_speed := pan_speed * get_altitude() * delta
	if not _is_typing():
		if can_move: _pan(_key_direction() * ground_speed)
		if can_rotate: target_rotation += _key_rotation() * deg_to_rad(key_rotate_degrees_per_second) * delta
	if can_edge_pan and not _is_on_sphere(): _pan(_edge_direction() * ground_speed)
	_clamp_targets()
	_glide_toward_targets(delta)
	_wrap_horizontally()


func _unhandled_input(event: InputEvent) -> void:
	if can_zoom:
		if event.is_action_pressed("camera_zoom_in"): _zoom_by(1.0 - zoom_step)
		elif event.is_action_pressed("camera_zoom_out"): _zoom_by(1.0 / (1.0 - zoom_step))
		elif event is InputEventMagnifyGesture: _zoom_by(1.0 / event.factor)
	if can_rotate and event is InputEventMouseMotion and Input.is_action_pressed("camera_rotate_mouse"):
		target_rotation -= Vector2(event.relative.y, event.relative.x) * deg_to_rad(mouse_rotate_degrees_per_pixel)


# --- Public -----------------------------------------------------------------------------

func shoot_ray(screen_position: Vector2) -> Dictionary:
	var from := camera.project_ray_origin(screen_position)
	var to := from + camera.project_ray_normal(screen_position) * 2000.0
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))


func move_to_target(target: Vector2, multiplier: float = 1.0) -> void:
	_kill_move_to_tween()
	var destination := Vector3(target.x, target_position.y, target.y)
	var duration := target_position.distance_to(destination) / (move_to_speed * multiplier)
	_move_to_tween = create_tween().set_trans(move_to_transition).set_ease(move_to_ease)
	_move_to_tween.tween_property(self, "target_position", destination, duration)


# Switch projection while keeping the camera over the same place on the planet.
func set_projection(new_projection: Map.ProjectionType, tile_size: Vector2) -> void:
	var focus_geo := _get_focus_geo()
	var altitude := get_altitude()
	var was_on_sphere := _is_on_sphere()

	current_projection = new_projection
	map_tile_size = tile_size
	sphere_radius = tile_size.x / TAU

	if _is_on_sphere() != was_on_sphere:
		target_position = Vector3.ZERO
		target_rotation = Vector2(deg_to_rad(flat_default_pitch_degrees), 0.0)

	_kill_move_to_tween()
	_set_focus_geo(focus_geo)
	target_altitude = altitude
	_clamp_targets()
	_snap_to_targets()


# Height above the map surface, comparable across projections.
func get_altitude() -> float:
	return camera.position.z - _surface_distance()


func set_altitude(altitude: float) -> void:
	target_altitude = clampf(altitude, altitude_min, altitude_max)


# --- Movement ---------------------------------------------------------------------------

func _pan(offset: Vector2) -> void:
	if _is_on_sphere():
		target_rotation += Vector2(offset.y, offset.x) / maxf(sphere_radius, 0.001)   # pitch = lat, yaw = lon
	else:
		target_position += basis.x * offset.x + basis.z * offset.y


func _zoom_by(multiplier: float) -> void:
	target_altitude = clampf(target_altitude * multiplier, altitude_min, altitude_max)


func _clamp_targets() -> void:
	if _is_on_sphere():
		var max_latitude := deg_to_rad(sphere_max_latitude_degrees)
		target_rotation.x = clampf(target_rotation.x, -max_latitude, max_latitude)
	else:
		target_rotation.x = clampf(target_rotation.x, deg_to_rad(pitch_min_degrees), deg_to_rad(pitch_max_degrees))
	target_altitude = clampf(target_altitude, altitude_min, altitude_max)


func _glide_toward_targets(delta: float) -> void:
	var weight := 1.0 if smoothing_half_life <= 0.0 else 1.0 - pow(0.5, delta / smoothing_half_life)
	var rotation_weight := 1.0 if Input.is_action_pressed("camera_rotate_mouse") else weight
	var previous_zoom := camera.position.z
	position = position.lerp(target_position, weight)
	socket.rotation.x = lerpf(socket.rotation.x, target_rotation.x, rotation_weight)
	rotation.y = lerpf(rotation.y, target_rotation.y, rotation_weight)
	camera.position.z = lerpf(camera.position.z, _surface_distance() + target_altitude, weight)
	if camera.position.z != previous_zoom: zoom_changed.emit(get_altitude())


func _snap_to_targets() -> void:
	position = target_position
	socket.rotation.x = target_rotation.x
	rotation.y = target_rotation.y
	camera.position.z = _surface_distance() + target_altitude


# REPEATING shows three tiles; keep the rig on the centre one so it can pan forever.
func _wrap_horizontally() -> void:
	if current_projection != Map.ProjectionType.REPEATING: return
	var half_tile_width := map_tile_size.x / 2.0
	var wrapped_x := wrapf(position.x, -half_tile_width, half_tile_width)
	target_position.x += wrapped_x - position.x
	position.x = wrapped_x


# --- Input helpers ----------------------------------------------------------------------

func _key_direction() -> Vector2:
	return Input.get_vector("camera_move_left", "camera_move_right", "camera_move_forward", "camera_move_backward")


func _key_rotation() -> Vector2:
	return Vector2(
		Input.get_axis("camera_rotate_up", "camera_rotate_down"),
		Input.get_axis("camera_rotate_left", "camera_rotate_right"))


func _edge_direction() -> Vector2:
	var mouse := get_viewport().get_mouse_position()
	var screen := get_viewport().get_visible_rect().size
	return Vector2(_edge_axis(mouse.x, screen.x), _edge_axis(mouse.y, screen.y))


func _edge_axis(mouse_coordinate: float, screen_length: float) -> float:
	if mouse_coordinate < edge_pan_margin_pixels: return -1.0
	if mouse_coordinate > screen_length - edge_pan_margin_pixels: return 1.0
	return 0.0


func _is_typing() -> bool:
	var focus_owner := get_viewport().gui_get_focus_owner()
	return focus_owner is LineEdit or focus_owner is TextEdit


# --- Projection helpers -----------------------------------------------------------------

func _is_on_sphere() -> bool:
	return current_projection == Map.ProjectionType.SPHERE


func _surface_distance() -> float:
	return sphere_radius if _is_on_sphere() else 0.0


func _get_focus_geo() -> Vector2:
	if _is_on_sphere():
		return CustomMath.sphere_point_to_geo(socket.global_basis.z)
	return CustomMath.plane_to_geo(Vector2(position.x, position.z), map_tile_size)


func _set_focus_geo(focus_geo: Vector2) -> void:
	if _is_on_sphere():
		var direction_to_camera := CustomMath.geo_to_sphere_point(focus_geo)
		target_rotation = Vector2(-asin(direction_to_camera.y), atan2(direction_to_camera.x, direction_to_camera.z))
		return
	var plane_position := CustomMath.geo_to_plane(focus_geo, map_tile_size)
	target_position.x = plane_position.x
	target_position.z = plane_position.y


func _kill_move_to_tween() -> void:
	if _move_to_tween and _move_to_tween.is_running(): _move_to_tween.kill()
