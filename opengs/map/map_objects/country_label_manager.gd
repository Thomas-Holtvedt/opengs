extends Node3D
class_name CountryLabelManager

var country_label_scene: PackedScene = load("res://map/map_objects/country_label.tscn")
var country_label_font: Font #Custom font import, for modability
var country_label_font_color := Color(0.0, 0.0, 0.0, 1.0)

var country_labels: Dictionary[String, Node3D] = {}


@export var cluster_gap: int = 40

func destroy_label(country_tag: String) -> void:
	var country_node: Node3D = country_labels.get(country_tag)
	if country_node:
		country_labels.erase(country_tag)
		country_node.free()


func create_label(db: Database, country_tag: String, map: Map) -> void:
	
	var owned_provinces := db.get_country_owned_province_list(country_tag)
	if country_tag == "NNN" or owned_provinces.is_empty():
		return
	var country_node := Node3D.new()
	$Top.add_child(country_node)
	country_node.name = country_tag
	country_labels[country_tag] = country_node
	
	
	var country_name: String = db.get_country_base_name(country_tag)

	# Sort provinces into clusters
	var province_cluster_list: Array[Array] = [] #Sorted into clusters
	var unsorted_province_list: Array = owned_provinces.duplicate()
	
	while not unsorted_province_list.is_empty():
		var province_cluster: Array[String] = [unsorted_province_list.pop_back()]
		var next_province_index: int = 0
		
		while next_province_index < province_cluster.size():
			var province_id = province_cluster[next_province_index]
			var province_cluster_size: Rect2i = db.get_province_bounding_box(province_id)
			province_cluster_size = province_cluster_size.grow(cluster_gap)
			
			for i in range(unsorted_province_list.size() - 1, -1, -1):
				if province_cluster_size.intersects(db.get_province_bounding_box(unsorted_province_list[i])):
					province_cluster.append(unsorted_province_list.pop_at(i))
			next_province_index += 1
		province_cluster_list.append(province_cluster)
	


	# Create the labels per cluster
	for cluster: Array[String] in province_cluster_list:
		var c_label: CountryLabel = country_label_scene.instantiate()
		c_label.create(country_name, country_tag, cluster, map, db, country_label_font, country_label_font_color)
		country_node.add_child(c_label)

func update_font() ->void:
	for node in get_children():
		for country_node in node.get_children():
			for country_label in country_node.get_children():
				country_label.update_font(country_label_font, country_label_font_color)
	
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
