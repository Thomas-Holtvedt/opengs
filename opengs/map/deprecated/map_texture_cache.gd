extends Resource
class_name MapTextureCache


const CACHE_DIR: String = "user://map_cache"
const LOOKUP_FILE: String = "lookup_texture.png"
const COLOR_MAP_FILE: String = "province_color_to_lookup.data"
const COUNTRY_SDF_FILE: String = "country_sdf_texture.png"

var cache_id: String
var is_existing: bool

func _init(src_data: PackedByteArray) -> void:
	cache_id = Marshalls.raw_to_base64(src_data).md5_text()
	is_existing = FileAccess.file_exists(_cache_path(LOOKUP_FILE)) \
			and FileAccess.file_exists(_cache_path(COLOR_MAP_FILE)) \
			and FileAccess.file_exists(_cache_path(COUNTRY_SDF_FILE))


func _cache_path(filename: String) -> String:
	return "{dir}/{id}/{file}".format({"dir": CACHE_DIR, "id": cache_id, "file": filename})

#
## Bump whenever the generated content changes for the same source image (mask semantics,
## SDF encoding, downsampling, ...) so stale caches regenerate instead of being loaded.
#const CACHE_VERSION: int = 7
#
## Indexed by MapTextureGenerator.SdfLevel; one border mask + SDF file pair per level.
#const SDF_LEVEL_NAMES: Array[String] = ["country", "territory", "province", "terrain"]
#const BORDER_FILE: String = "%s_border_texture.png"


#const PROVINCE_BOUNDS_FILE: String = "province_bounds.data"
#

#
#

#
#
#func load_lookup() -> Image:
	#return _load_image(LOOKUP_FILE, Image.FORMAT_RG8)
#
#
#func load_border(level: int) -> Image:
	#return _load_image(BORDER_FILE % SDF_LEVEL_NAMES[level], Image.FORMAT_L8)
#
#
#func load_sdf(level: int) -> Image:
	#return _load_image(SDF_FILE % SDF_LEVEL_NAMES[level], Image.FORMAT_RGBA8)
#
#
#func load_color_map(db: Database) -> void:
	#var file: FileAccess = FileAccess.open(_cache_path(COLOR_MAP_FILE), FileAccess.READ)
	#if file == null:
		#push_error("Failed to open: " + _cache_path(COLOR_MAP_FILE))
		#return
	#db.province_color_to_lookup = str_to_var(file.get_as_text())
	#file.close()
#
#
## Packed-RGB province color -> exact pixel bounds, measured during generation. Returns an
## empty Dictionary when the file is missing or unreadable.
#func load_province_bounds() -> Dictionary:
	#var file: FileAccess = FileAccess.open(_cache_path(PROVINCE_BOUNDS_FILE), FileAccess.READ)
	#if file == null:
		#push_error("Failed to open: " + _cache_path(PROVINCE_BOUNDS_FILE))
		#return {}
	#var bounds: Dictionary = str_to_var(file.get_as_text())
	#file.close()
	#return bounds
#
#
#func save(lookup_image: Image, border_images: Array[Image], sdf_images: Array[Image], province_bounds: Dictionary, db: Database) -> void:
	#DirAccess.make_dir_recursive_absolute(CACHE_DIR + "/" + cache_id)
	#lookup_image.save_png(_cache_path(LOOKUP_FILE))
	#for level: int in range(SDF_LEVEL_NAMES.size()):
		#border_images[level].save_png(_cache_path(BORDER_FILE % SDF_LEVEL_NAMES[level]))
		#sdf_images[level].save_png(_cache_path(SDF_FILE % SDF_LEVEL_NAMES[level]))
	#var bounds_file: FileAccess = FileAccess.open(_cache_path(PROVINCE_BOUNDS_FILE), FileAccess.WRITE)
	#if bounds_file == null:
		#push_error("Failed to open: " + _cache_path(PROVINCE_BOUNDS_FILE))
	#else:
		#bounds_file.store_string(var_to_str(province_bounds))
		#bounds_file.close()
	#var file: FileAccess = FileAccess.open(_cache_path(COLOR_MAP_FILE), FileAccess.WRITE)
	#if file == null:
		#push_error("Failed to open: " + _cache_path(COLOR_MAP_FILE))
		#return
	#file.store_string(var_to_str(db.province_color_to_lookup))
	#file.close()
#
#
#func _load_image(file: String, format: Image.Format) -> Image:
	#var img: Image = Image.load_from_file(_cache_path(file))
	#img.convert(format)
	#return img
#
#
	#for level_name: String in SDF_LEVEL_NAMES:
		#available = available \
				#and FileAccess.file_exists(_cache_path(BORDER_FILE % level_name)) \
				#and FileAccess.file_exists(_cache_path(SDF_FILE % level_name))
