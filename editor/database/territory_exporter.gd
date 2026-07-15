extends Resource
class_name TerritoryExporter


func write_history(db: Database) -> void:
	var all_data: Dictionary = {}
	for territory: Territory in db.id_to_territory.values():
		if territory.provinces.is_empty():
			continue
		var province_ids: Array = []
		for province: Province in territory.provinces:
			province_ids.append(province.id)
		all_data[territory.id] = {"provinces": province_ids}
	var path: String = "res://data/history/territories/territories.json"
	var json_string: String = JSON.stringify(all_data, "\t")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(json_string)
	file.close()
