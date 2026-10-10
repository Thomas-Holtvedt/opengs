extends RefCounted
class_name MapMeshGenerator


static func build_collision(map_projection: Map.ProjectionType, province_image_size: Vector2, factor: int) -> Shape3D:
	var tiles: int = 1 
	var shape: Shape3D
	match map_projection:
		Map.ProjectionType.SPHERE:
			tiles = 1
			shape = SphereShape3D.new()
			shape.radius = (province_image_size.x / factor) / (2*PI)
		Map.ProjectionType.FLAT:
			tiles = 1
			shape = BoxShape3D.new()
			shape.size = Vector3(province_image_size.x/factor, 0.5, province_image_size.y/factor)
		Map.ProjectionType.REPEATING:
			tiles = 3
			shape = BoxShape3D.new()
			shape.size = Vector3(province_image_size.x/factor * tiles, 0.5, province_image_size.y/factor)
	return shape


static func build_mesh(map_projection: Map.ProjectionType, province_image_size: Vector2, factor: int) -> Mesh:
	var tiles: int = 1 
	var mesh: Mesh
	match map_projection:
		Map.ProjectionType.SPHERE:
			tiles = 1
			mesh = SphereMesh.new()
			mesh.radius = (province_image_size.x / factor) / (2*PI)
			mesh.height = mesh.radius*2
		Map.ProjectionType.FLAT:
			tiles = 1
			mesh = PlaneMesh.new()
			mesh.size = Vector2(province_image_size.x/factor, province_image_size.y/factor)
		Map.ProjectionType.REPEATING:
			tiles = 3
			mesh = PlaneMesh.new()
			mesh.size = Vector2(province_image_size.x/factor * tiles, province_image_size.y/factor)
	return mesh


static func get_tile_count(map_projection: Map.ProjectionType) -> int:
	var tiles: int = 1 
	match map_projection:
		Map.ProjectionType.SPHERE:
			tiles = 1
		Map.ProjectionType.FLAT:
			tiles = 1
		Map.ProjectionType.REPEATING:
			tiles = 3
	return tiles
