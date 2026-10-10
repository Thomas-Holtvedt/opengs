extends Node3D
class_name CountryLabelManager

var country_label_scene: PackedScene = load("res://map/map_objects/country_label.tscn")
var country_label_font: Font #Custom font import, for modability
var country_label_font_color := Color(0.0, 0.0, 0.0, 1.0)

@export var cluster_gap: int = 40 


func create_label(db: Database, country_tag: String, map: Map) -> void:
	if country_tag == "NNN": #Skip NNN
		return
	var parent = Node3D.new()
	parent.name = country_tag
	$Top.add_child(parent)
	var owned_provinces: Array = db.country_data.get_owned_province_list(country_tag)
	var country_name: String = db.country_data.get_base_name(country_tag)

	# Sort provinces into clusters
	var province_cluster_list: Array[Array] = []
	var unsorted_province_list: Array = owned_provinces.duplicate()

	while not unsorted_province_list.is_empty():
		var cluster: Array[String] = [unsorted_province_list.pop_back()]
		var next_to_expand: int = 0
		while next_to_expand < cluster.size():
			var reach: Rect2i = db.province_data.get_pixel_bounds(cluster[next_to_expand]).grow(cluster_gap)
			for i in range(unsorted_province_list.size() - 1, -1, -1):
				if reach.intersects(db.province_data.get_pixel_bounds(unsorted_province_list[i])):
					cluster.append(unsorted_province_list.pop_at(i))
			next_to_expand += 1
		province_cluster_list.append(cluster)

	# Create the labels per cluster
	for cluster: Array[String] in province_cluster_list:
		var c_label: CountryLabel = country_label_scene.instantiate()
		c_label.create(country_name, country_tag, cluster, map, db, country_label_font, country_label_font_color)
		parent.add_child(c_label)






func projection_orient_labels(map: Map) -> void:
	# To be used when changing projection
	for country_label_parent_node: Node3D in $Top.get_children():
		for country_label: CountryLabel in country_label_parent_node.get_children():
			country_label.projection_orient(map)
	
	for copy_name: String in ["CopyL", "CopyR"]:
		var old_copy: Node = get_node_or_null(copy_name)
		if old_copy != null:
			old_copy.free()
	
	if map.get_projection() == Map.ProjectionType.REPEATING:
		var copyL: Node3D = $Top.duplicate()
		var copyR: Node3D = $Top.duplicate()
		copyR.name = "CopyR"
		add_child(copyR)
		copyL.name = "CopyL"
		add_child(copyL)
		copyL.position.x -= (map.get_width() / map.get_factor())
		copyR.position.x += (map.get_width() / map.get_factor())
	
	
