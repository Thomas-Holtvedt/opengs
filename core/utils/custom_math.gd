extends RefCounted
class_name CustomMath

# USed for conversions between map projections
# GEO is geographical location, x and y represented as longitude an latitude
static func sphere_point_to_geo(point_on_sphere: Vector3) -> Vector2:
	var direction := point_on_sphere.normalized()
	var longitude := atan2(-direction.x, -direction.z)
	var latitude := asin(direction.y)
	return Vector2(longitude, latitude)


static func geo_to_sphere_point(geo: Vector2) -> Vector3:
	var longitude := geo.x
	var latitude := geo.y
	var x := -cos(latitude) * sin(longitude)
	var y := sin(latitude)
	var z := -cos(latitude) * cos(longitude)
	return Vector3(x, y, z)


static func geo_to_plane(geo: Vector2, tile_size: Vector2) -> Vector2:
	var longitude := geo.x
	var latitude := geo.y
	var x := longitude / TAU * tile_size.x
	var y := -latitude / PI * tile_size.y
	return Vector2(x, y)


static func plane_to_geo(plane_position: Vector2, tile_size: Vector2) -> Vector2:
	var longitude := wrapf(plane_position.x / tile_size.x * TAU, -PI, PI)
	var latitude := -plane_position.y / tile_size.y * PI
	return Vector2(longitude, latitude)
