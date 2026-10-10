extends Node3D
class_name CameraController

# Fired when the camera zoom crosses into another band (NEAR/MID/FAR); zoom is included so
# listeners can log or tune thresholds without reaching into the camera.
signal zoom_changed(zoom: float)

# Nodes
@onready var camera: Camera3D = $CameraSocket/Camera3D
@onready var camera_socket: Node3D = $CameraSocket

# Export vars
@export_category("Camera Motion Control")
@export var camera_can_process: bool = true
@export var camera_can_move: bool = true
@export var camera_can_zoom: bool = true
@export var camera_can_rotate_by_mouse_offset: bool = true
@export var camera_can_rotate_by_keys: bool = true
@export var camera_can_automatic_pan: bool = false

@export_category("Camera Move Settings")
@export var camera_move_acceleration_speed_factor: Vector3 = Vector3(0.5, 0.5, 0.5)
@export var camera_move_velocity_half_life: float = 0.15

@export var camera_position_min_bound: Vector3 = Vector3(-INF, -INF, -INF)
@export var camera_position_max_bound: Vector3 = Vector3(INF, INF, INF)

@export_category("Camera Automatic Pan Settings")
@export var camera_automatic_pan_acceleration_speed_factor: float = 0.5
@export var camera_automatic_pan_velocity_half_life: float = 0.06
@export_range(0, 32, 4) var camera_automatic_pan_margin: int = 16

@export_category("Camera Rotation Settings")
@export var camera_rotate_mouse_acceleration_speed_factor: Vector2 = Vector2(0.2, 0.2)
@export var camera_rotate_mouse_velocity_half_life: float = 0.00

@export var camera_rotate_keys_acceleration_speed_factor: Vector2 = Vector2(0.6, 0.6)
@export var camera_rotate_keys_velocity_half_life: float = 0.15

@export var camera_rotation_min_bound: Vector2 = Vector2(deg_to_rad(-90), -INF)
@export var camera_rotation_max_bound: Vector2 = Vector2(deg_to_rad(-15), INF)

@export_category("Camera Zoom Settings")
@export var camera_zoom_acceleration_speed_factor: float = 3.0
@export var camera_zoom_velocity_half_life: float = 0.15
@export var camera_zoom_min_bound: float = 5.0
@export var camera_zoom_max_bound: float = 1000.0


@export_category("Camera Projection Settings")
# Pitch the rig snaps to when leaving the globe for a flat projection. -90 degrees looks straight down.
@export var flat_default_pitch: float = deg_to_rad(-90)
# Latitude limit on the globe. Stops just short of the poles, where yaw stops meaning anything.
@export var sphere_max_latitude: float = deg_to_rad(89)


@export_category("Camera Move-To Settings")
@export var camera_move_to_speed: float = 200.0
@export var camera_move_to_transition: Tween.TransitionType = Tween.TRANS_SINE
@export var camera_move_to_ease: Tween.EaseType = Tween.EASE_OUT

# Internal vars
var _move_to_tween: Tween = null
var camera_move: MovementCalculator
var camera_automatic_pan: AutomaticPanCalculator
var camera_rotate_mouse: MouseRotationCalculator
var camera_rotate_keys: KeysRotationCalculator
var camera_zoom: ZoomCalculator
var camera_sphere_move: SphereMovementCalculator

# FLAT matches the rig pose authored in camera_controller.tscn (at the origin, looking straight down).
var current_projection: Map.ProjectionType = Map.ProjectionType.FLAT
# Size of one map tile. Longitude/latitude conversions and the REPEATING wrap are measured against it.
var map_tile_size: Vector2 = Vector2.ONE
# Radius of the globe. On the sphere the rig orbits the globe centre, so altitude = zoom - radius.
var sphere_radius: float = 0.0
var mesh_width: int


# Control Variables
class CameraTranslationCalculator extends PVACalculator: # Base class for camera movement and panning
	func get_value() -> Vector3:
		return host.position

	func set_value(val: Variant) -> void:
		host.position = val

	@warning_ignore("unused_parameter")
	func on_input_event(event: InputEvent) -> void:
		pass

	func update_velocity() -> void:
		# Share zoom-scaled translation behavior for movement and edge panning.
		var safe_altitude: float = maxf(host.get_altitude(), host.camera_zoom_min_bound)
		self.velocity += self.get_final_frame_acceleration() * self.acceleration_speed_factor * safe_altitude
		self.frame_acceleration = self.starting_value

# Camera Movement
class MovementCalculator extends CameraTranslationCalculator:
	func get_final_frame_acceleration() -> Vector3:
		if Input.is_action_pressed("camera_move_forward"): self.frame_acceleration -= host.transform.basis.z
		if Input.is_action_pressed("camera_move_backward"): self.frame_acceleration += host.transform.basis.z
		if Input.is_action_pressed("camera_move_right"): self.frame_acceleration += host.transform.basis.x
		if Input.is_action_pressed("camera_move_left"): self.frame_acceleration -= host.transform.basis.x
		self.frame_acceleration = self.frame_acceleration.normalized()
		return self.frame_acceleration


# Camera Movement on the globe: WASD orbits the rig around the globe centre instead of
# translating it, so yaw/pitch stay a direct encoding of longitude/latitude.
class SphereMovementCalculator extends PVACalculator:
	func get_value() -> Vector2:
		return Vector2(host.camera_socket.rotation.x, host.rotation.y)

	func set_value(val: Variant) -> void:
		host.camera_socket.rotation.x = val.x
		host.rotation.y = val.y

	@warning_ignore("unused_parameter")
	func on_input_event(event: InputEvent) -> void:
		pass

	func get_final_frame_acceleration() -> Vector2:
		# x is pitch (= -latitude), y is yaw (grows eastward).
		if Input.is_action_pressed("camera_move_forward"): self.frame_acceleration += Vector2(-1, 0)
		if Input.is_action_pressed("camera_move_backward"): self.frame_acceleration += Vector2(1, 0)
		if Input.is_action_pressed("camera_move_right"): self.frame_acceleration += Vector2(0, 1)
		if Input.is_action_pressed("camera_move_left"): self.frame_acceleration += Vector2(0, -1)
		self.frame_acceleration = self.frame_acceleration.normalized()
		return self.frame_acceleration

	func update_velocity() -> void:
		# Angular speed = planar speed / radius, so the ground slides past at the same
		# rate as on the flat map for the same altitude.
		var safe_altitude: float = maxf(host.get_altitude(), host.camera_zoom_min_bound)
		var altitude_to_angle: float = safe_altitude / maxf(host.sphere_radius, 0.001)
		self.velocity += self.get_final_frame_acceleration() * self.acceleration_speed_factor * altitude_to_angle
		self.frame_acceleration = self.starting_value




# Camera Panning by screen edges
class AutomaticPanCalculator extends CameraTranslationCalculator:
	func get_final_frame_acceleration() -> Vector3:
		var viewport_current: Viewport = host.get_viewport()
		var viewport_visible_rectangle: Rect2i = Rect2i(viewport_current.get_visible_rect())
		var viewport_size: Vector2i = viewport_visible_rectangle.size
		var current_mouse_position: Vector2 = viewport_current.get_mouse_position()
		var margin: float = host.camera_automatic_pan_margin

		if margin <= 0:
			return Vector3.ZERO

		var pan_direction: Vector2 = Vector2.ZERO
		if current_mouse_position.x < margin:
			pan_direction.x = -1
		elif current_mouse_position.x > viewport_size.x - margin:
			pan_direction.x = 1

		if current_mouse_position.y < margin:
			pan_direction.y = -1
		elif current_mouse_position.y > viewport_size.y - margin:
			pan_direction.y = 1

		return host.transform.basis.x * pan_direction.x + host.transform.basis.z * pan_direction.y




# Camera Rotation to Mouse Offsets on X and Y
class MouseRotationCalculator extends PVACalculator:
	# Null while the rotate button is up; the last sampled mouse position while held.
	var mouse_last_position: Variant = null

	func get_value() -> Vector2:
		return Vector2(host.camera_socket.rotation.x, host.rotation.y)

	func set_value(val: Variant) -> void:
		host.camera_socket.rotation.x = val.x
		host.rotation.y = val.y

	func on_input_event(event: InputEvent) -> void:
		if event.is_action_pressed("camera_rotate_mouse"):
			self.mouse_last_position = host.get_viewport().get_mouse_position()
		elif event.is_action_released("camera_rotate_mouse"):
			self.mouse_last_position = null

	func get_final_frame_acceleration() -> Vector2:
		if self.mouse_last_position == null:
			return Vector2.ZERO
		var mouse_offset: Vector2 = host.get_viewport().get_mouse_position()
		mouse_offset -= self.mouse_last_position
		self.mouse_last_position = host.get_viewport().get_mouse_position()
		self.frame_acceleration.x -= mouse_offset.y # This invertion is intentional
		self.frame_acceleration.y -= mouse_offset.x
		return self.frame_acceleration




# Camera Rotation to Keys on X and Y
class KeysRotationCalculator extends PVACalculator:
	func get_value() -> Vector2:
		return Vector2(host.camera_socket.rotation.x, host.rotation.y)

	func set_value(val: Variant) -> void:
		host.camera_socket.rotation.x = val.x
		host.rotation.y = val.y

	@warning_ignore("unused_parameter")
	func on_input_event(event: InputEvent) -> void:
		pass

	func get_final_frame_acceleration() -> Vector2:
		if Input.is_action_pressed("camera_rotate_right"):
			self.frame_acceleration += Vector2(0, 1)
		elif Input.is_action_pressed("camera_rotate_left"):
			self.frame_acceleration += Vector2(0, -1)
		if Input.is_action_pressed("camera_rotate_up"):
			self.frame_acceleration += Vector2(-1, 0)
		elif Input.is_action_pressed("camera_rotate_down"):
			self.frame_acceleration += Vector2(1, 0)
		return self.frame_acceleration




# Camera Zooming
class ZoomCalculator extends PVACalculator:
	func get_value() -> float:
		return host.camera.position.z

	func set_value(val: Variant) -> void:
		host.camera.position.z = val

	func on_input_event(event: InputEvent) -> void:
		if event.is_action_pressed("camera_zoom_in"):
			self.frame_acceleration -= 1

		elif  event.is_action_pressed("camera_zoom_out"):
			self.frame_acceleration += 1
		if event is InputEventMagnifyGesture:
			self.frame_acceleration += (1-event.factor)

	func get_final_frame_acceleration() -> float:
		return self.frame_acceleration

	func update_velocity() -> void:
		# Scale step by current altitude: closer = smaller increments, farther = larger.
		# On the globe the raw value is measured from the globe centre, so altitude is used.
		# An in-tick reduces z by fraction f = factor * half_life / ln(2); a symmetric
		# out-tick must therefore use multiplier 1/(1-f) so successive in+out cancel.
		var safe_altitude: float = maxf(host.get_altitude(), host.camera_zoom_min_bound)
		var accel: float = self.get_final_frame_acceleration()
		if accel > 0:
			var in_fraction: float = clampf(self.acceleration_speed_factor * self.velocity_half_life / log(2), 0.0, 0.95)
			accel /= (1.0 - in_fraction)
		self.velocity += accel * self.acceleration_speed_factor * safe_altitude
		self.frame_acceleration = self.starting_value




func _ready() -> void:
	camera_move = MovementCalculator.new(
		self,
		camera_move_acceleration_speed_factor,
		camera_move_velocity_half_life,
		camera_position_min_bound,
		camera_position_max_bound,
		Vector3.ZERO,
	)
	camera_automatic_pan = AutomaticPanCalculator.new(
		self,
		camera_automatic_pan_acceleration_speed_factor,
		camera_automatic_pan_velocity_half_life,
		camera_position_min_bound,
		camera_position_max_bound,
		Vector3.ZERO,
	)
	camera_rotate_mouse = MouseRotationCalculator.new(
		self,
		camera_rotate_mouse_acceleration_speed_factor,
		camera_rotate_mouse_velocity_half_life,
		camera_rotation_min_bound,
		camera_rotation_max_bound,
		Vector2.ZERO,
	)
	camera_rotate_keys = KeysRotationCalculator.new(
		self,
		camera_rotate_keys_acceleration_speed_factor,
		camera_rotate_keys_velocity_half_life,
		camera_rotation_min_bound,
		camera_rotation_max_bound,
		Vector2.ZERO,
	)
	camera_sphere_move = SphereMovementCalculator.new(
		self,
		Vector2(camera_move_acceleration_speed_factor.x, camera_move_acceleration_speed_factor.z),
		camera_move_velocity_half_life,
		camera_rotation_min_bound,
		camera_rotation_max_bound,
		Vector2.ZERO,
	)
	camera_zoom = ZoomCalculator.new(
		self,
		camera_zoom_acceleration_speed_factor,
		camera_zoom_velocity_half_life,
		camera_zoom_min_bound,
		camera_zoom_max_bound,
		0.0,
	)


func _process(delta: float) -> void:
	if not camera_can_process: return

	var text_focused: bool = _is_text_input_focused()
	var zoom_level = camera.position.z

	var is_on_sphere: bool = current_projection == Map.ProjectionType.SPHERE

	if camera_can_move and not text_focused:
		if is_on_sphere:
			camera_sphere_move.process(delta)
		else:
			camera_move.process(delta)
	if camera_can_zoom:
		camera_zoom.process(delta)
	if camera_can_rotate_by_mouse_offset:
		camera_rotate_mouse.process(delta)
	if camera_can_rotate_by_keys and not text_focused:
		camera_rotate_keys.process(delta)
	if camera_can_automatic_pan and not is_on_sphere:
		camera_automatic_pan.process(delta)
	if camera.position.z != zoom_level:
		zoom_changed.emit(get_altitude())
	_wrap_horizontally()


func _is_text_input_focused() -> bool:
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	return focus_owner is LineEdit or focus_owner is TextEdit


func _unhandled_input(event: InputEvent) -> void:
	if camera_can_move:
		camera_move.on_input_event(event)
	if camera_can_zoom:
		camera_zoom.on_input_event(event)
	if camera_can_rotate_by_mouse_offset:
		camera_rotate_mouse.on_input_event(event)
	if camera_can_rotate_by_keys:
		camera_rotate_keys.on_input_event(event)
	if camera_can_automatic_pan:
		camera_automatic_pan.on_input_event(event)


func shoot_ray(ray_target: Vector2) -> Dictionary:
	var ray_length: float = 2000.0
	var from: Vector3 = camera.project_ray_origin(ray_target)
	var to: Vector3 = from + camera.project_ray_normal(ray_target) * ray_length
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var ray_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
	ray_query.from = from
	ray_query.to = to
	var raycast_result: Dictionary = space.intersect_ray(ray_query)
	return raycast_result


func move_to_target(target: Vector2, multiplier: float = 1.0) -> void:
	if _move_to_tween != null and _move_to_tween.is_running():
		_move_to_tween.kill()
	var destination: Vector3 = Vector3(target.x, global_position.y, target.y)
	var distance: float = global_position.distance_to(destination)
	var speed: float = camera_move_to_speed * multiplier
	var duration: float = distance / speed if speed > 0.0 else 0.0
	_move_to_tween = create_tween()
	_move_to_tween.set_trans(camera_move_to_transition)
	_move_to_tween.set_ease(camera_move_to_ease)
	_move_to_tween.tween_property(self, "global_position", destination, duration)


# --- Projection -------------------------------------------------------------------------

# Switch projection while keeping the camera over the same place on the planet.
func set_projection(new_projection: Map.ProjectionType, tile_size: Vector2) -> void:
	# Read while the rig is still posed for the OLD projection.
	var focus_geo: Vector2 = _get_focus_geo()
	var altitude: float = get_altitude()

	var was_on_sphere: bool = current_projection == Map.ProjectionType.SPHERE
	var is_on_sphere: bool = new_projection == Map.ProjectionType.SPHERE
	current_projection = new_projection
	map_tile_size = tile_size
	sphere_radius = tile_size.x / TAU

	if is_on_sphere and not was_on_sphere:
		_enter_orbit_pose()
	elif was_on_sphere and not is_on_sphere:
		_enter_planar_pose()

	_apply_projection_limits()
	_stop_all_motion()

	_set_focus_geo(focus_geo)
	set_altitude(altitude)


# Height above the map surface, comparable across projections.
func get_altitude() -> float:
	return camera.position.z - _get_surface_distance()


func set_altitude(altitude: float) -> void:
	camera.position.z = camera_zoom._clamp_value(_get_surface_distance() + altitude)


# Longitude/latitude of the point the camera is centred on.
func _get_focus_geo() -> Vector2:
	if current_projection == Map.ProjectionType.SPHERE:
		var direction_to_camera: Vector3 = camera_socket.global_basis.z
		return CustomMath.sphere_point_to_geo(direction_to_camera)
	return CustomMath.plane_to_geo(Vector2(position.x, position.z), map_tile_size)


func _set_focus_geo(focus_geo: Vector2) -> void:
	if current_projection == Map.ProjectionType.SPHERE:
		var direction_to_camera: Vector3 = CustomMath.geo_to_sphere_point(focus_geo)
		rotation.y = atan2(direction_to_camera.x, direction_to_camera.z)
		camera_socket.rotation.x = clampf(-asin(direction_to_camera.y), -sphere_max_latitude, sphere_max_latitude)
		return
	var plane_position: Vector2 = CustomMath.geo_to_plane(focus_geo, map_tile_size)
	position.x = plane_position.x
	position.z = plane_position.y


func _get_surface_distance() -> float:
	return sphere_radius if current_projection == Map.ProjectionType.SPHERE else 0.0


func _enter_orbit_pose() -> void:
	# Orbit the globe centre: yaw and pitch become longitude and latitude.
	position = Vector3.ZERO


func _enter_planar_pose() -> void:
	position = Vector3.ZERO
	rotation.y = 0.0
	camera_socket.rotation.x = clampf(flat_default_pitch, camera_rotation_min_bound.x, camera_rotation_max_bound.x)


func _apply_projection_limits() -> void:
	if current_projection == Map.ProjectionType.SPHERE:
		# Pitch is latitude here, so allow (almost) pole to pole.
		_set_rotation_bounds(Vector2(-sphere_max_latitude, -INF), Vector2(sphere_max_latitude, INF))
		camera_zoom.min_bound = sphere_radius + camera_zoom_min_bound
		camera_zoom.max_bound = sphere_radius + camera_zoom_max_bound
	else:
		_set_rotation_bounds(camera_rotation_min_bound, camera_rotation_max_bound)
		camera_zoom.min_bound = camera_zoom_min_bound
		camera_zoom.max_bound = camera_zoom_max_bound


func _set_rotation_bounds(min_bound: Vector2, max_bound: Vector2) -> void:
	for rotation_calculator: PVACalculator in [camera_rotate_mouse, camera_rotate_keys, camera_sphere_move]:
		rotation_calculator.min_bound = min_bound
		rotation_calculator.max_bound = max_bound


func _stop_all_motion() -> void:
	if _move_to_tween != null and _move_to_tween.is_running():
		_move_to_tween.kill()
	camera_move.velocity = Vector3.ZERO
	camera_automatic_pan.velocity = Vector3.ZERO
	camera_rotate_mouse.velocity = Vector2.ZERO
	camera_rotate_keys.velocity = Vector2.ZERO
	camera_sphere_move.velocity = Vector2.ZERO
	camera_zoom.velocity = 0.0


# REPEATING shows three tiles; keep the rig on the centre one so it can pan forever.
func _wrap_horizontally() -> void:
	if current_projection != Map.ProjectionType.REPEATING: return
	var half_tile_width: float = map_tile_size.x / 2.0
	position.x = wrapf(position.x, -half_tile_width, half_tile_width)
