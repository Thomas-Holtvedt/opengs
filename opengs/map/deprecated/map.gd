extends StaticBody3D


#Node References
@onready var map_sprite: Sprite2D = $MeshInstance3D/SubViewport/Sprite2D
@onready var map_material_2d: ShaderMaterial = $MeshInstance3D/SubViewport/Sprite2D.material
@onready var map_mesh: MeshInstance3D = $MeshInstance3D


# Private Vars
var _province_image: Image
var _province_image_offset: Vector2i
var _province_image_factor: Vector2


func generate_map_textures(_db: Database) -> String:
	_province_image = map_sprite.texture.get_image()
	var _province_image_width := _province_image.get_width()
	var _province_image_height := _province_image.get_height()
	_province_image_offset = Vector2i(_province_image_width / 2, _province_image_height / 2)
	_province_image_factor = Vector2(_province_image_width / map_mesh.mesh.size.x, _province_image_height /map_mesh.mesh.size.y)
	var _province_image_data := _province_image.get_data()
	var _province_image_bytes_per_pixel := _province_image_data.size() / (_province_image_width * _province_image_height)
	var _province_image_bytes_per_row := _province_image_width * _province_image_bytes_per_pixel
	var cache = MapTextureCache.new(_province_image_data)
	
	if cache.is_existing:
		return("Loading Map from Cache")
	
	else:
		return("Generating Map")
		var lut_color_channels: int = 2 #LUT consists only of Red and Green
		var lut_pixels: int = _province_image_width * _province_image_height
		var lut_bytes: int = lut_pixels * lut_color_channels
		var lut_bytes_per_row: int = _province_image_width * lut_color_channels
		var lut_data: PackedByteArray = PackedByteArray()
		lut_data.resize(lut_bytes)
		
		var masks: Array[PackedByteArray] = []
		for layer: SdfLayer in layers:
			var mask: PackedByteArray = PackedByteArray()
			mask.resize(border_size)
			masks.append(mask)

		var color_key_to_lookup: Dictionary[int, Vector2i] = {}
		var color_map_r: int = 0
		var color_map_g: int = 0
		
	
	#for level: int in range(SDF_LEVEL_COUNT):
		#layers.append(SdfLayer.new(level))
	
	
	#texture_generator = MapTextureGenerator.new(_province_image, db)
	#texture_generator.create_map_textures()
	#texture_generator.set_map_textures(map_material_2d)


func get_pixel_lookup_color(mouse_pos: Vector2) -> Color:
	return _province_image.get_pixel(
		int(mouse_pos.x * _province_image_factor.x) + _province_image_offset.x,
		int(mouse_pos.y * _province_image_factor.y) + _province_image_offset.y,
	)

#enum State { NEAR, MID, FAR }
#
#const SELECTION_PULSE_HALF_PERIOD: float = 0.2
#const SELECTION_PULSE_MIN_OPACITY: float = 0.15
#


#@onready var map_material_3d: ShaderMaterial = $MeshInstance3D.mesh.material
#
## Border ribbons: traced chains extruded into real 3D geometry (not the fixed-res
## SubViewport), so they stay crisp at any zoom. One MapBorderRibbon layer per border level,
## each styled (brush/width/color/visibility) on its instance in map.tscn.
#@onready var border_ribbons: Node3D = %BorderRibbons3D
#@onready var country_borders: MapBorderRibbon = %CountryBorders
#@onready var territory_borders: MapBorderRibbon = %TerritoryBorders
#@onready var province_borders: MapBorderRibbon = %ProvinceBorders
#@onready var sea_territory_borders: MapBorderRibbon = %SeaTerritoryBorders
#@onready var sea_province_borders: MapBorderRibbon = %SeaProvinceBorders
## Selection highlights: green outlines the selected provinces, white their territories —
## the same semantics the old shader rings had, drawn as ribbons.
#@onready var selection_borders: MapBorderRibbon = %SelectionBorders
#@onready var selection_territory_borders: MapBorderRibbon = %SelectionTerritoryBorders
#
#@export var show_border_ribbons: bool = true
## When true, country ribbons also run along coastlines and lake shores; when false they only
## separate two land regions, Paradox style.
#@export var show_coastal_country_borders: bool = false
## Terrain relief at NEAR zoom: heightmap displacement (map plane + ribbon meshes) and the
## normal map switch on together when the camera crosses into the NEAR band.
#@export var near_height_scale: float = 3.0
#@export var near_normalmap_strength: float = 1.0
## RDP deviation threshold in source pixels; 0 disables simplification.
#@export var border_simplify_epsilon: float = 1.5
## Chaikin smoothing passes; 0 shows the raw staircase (for comparison).
#@export var border_smooth_iterations: int = 2
#
#var current_map_state: MapState = MapState.FAR
## Latest chain sets from the worker; the selection ribbon picks its polylines out of these,
## so the highlight is the exact same geometry as the layer ribbons, just retinted.
#var _border_chains: BorderChains = null
## Coalesce rebuilds: if ownership changes again while the worker runs, rebuild once more after.
#var _border_worker_busy: bool = false
#var _border_rebuild_pending: bool = false
#
#var db: Database
#var current_map_mode: MapMode
#var current_selection: Array[Province] = []
#var all_map_modes: Dictionary[int, MapMode]


#var _selection_pulse_tween: Tween = null
## Created in code (no scene edit needed); draws capital stars and future province markers.
#var _province_icons: ProvinceIcons3D = ProvinceIcons3D.new()
#
#
#func _ready() -> void:
	#add_child(_province_icons)
	## One shared CPU sampler of the terrain surface; ribbons drape their NEAR meshes with it.
	#var heightmap: Texture2D = map_material_3d.get_shader_parameter("heightmap_image")
	#var terrain: TerrainSampler = TerrainSampler.new(heightmap.get_image(), near_height_scale)
	#for ribbon: MapBorderRibbon in border_ribbons.get_children():
		#ribbon.set_terrain(terrain)
	#_apply_map_state()
#
#
## Single entry point for scene roots; builds every map resource that depends on the database.
#func initialize(database: Database) -> void:
	#db = database
	#create_map_textures()
	#create_map_modes()
	#create_country_labels()
	#_province_icons.setup(province_image_offset)
	#refresh_province_icons()
	#save_debug_previews()
	#refresh_border_ribbons()
#
#
#func set_map_state(state: MapState) -> void:
	#current_map_state = state
	#_apply_map_state()
#
#
#func _apply_map_state() -> void:
	#var height_active: bool = current_map_state == MapState.NEAR
	#map_material_3d.set_shader_parameter("height_scale", near_height_scale if height_active else 0.0)
	#map_material_3d.set_shader_parameter("normalmap_strength", near_normalmap_strength if height_active else 0.0)
	#for ribbon: MapBorderRibbon in border_ribbons.get_children():
		#ribbon.apply_map_state(current_map_state)
	#%CountryLabels3D.visible = not height_active
	#_province_icons.apply_map_state(current_map_state)
#

## Marks a province's pixels dirty on one SDF border level (country for ownership changes,
## territory / terrain for the matching edits); pass refresh = false to batch and refresh once.
#func update_sdf_borders(level: MapTextureGenerator.SdfLevel, province: Province, refresh: bool = true) -> void:
	#texture_generator.update_borders(level, _province_dirty_box(province), refresh)
#
#
## Rebuilds every ribbon layer from current ownership/territory data. The heavy full-map pass
## runs on a worker thread; overlapping requests coalesce so rapid edits don't pile up.
#func refresh_border_ribbons() -> void:
	#if not show_border_ribbons or texture_generator == null:
		#return
	#if _border_worker_busy:
		#_border_rebuild_pending = true
		#return
	#_border_worker_busy = true
	#WorkerThreadPool.add_task(_border_ribbon_worker)
#
#
#func _border_ribbon_worker() -> void:
	#var chains: BorderChains = texture_generator.build_border_chain_sets(
			#border_simplify_epsilon, border_smooth_iterations)
	#_apply_border_ribbons.call_deferred(chains)
#
#
## Main thread: hand each layer its chains; every layer folds them into one ArrayMesh.
#func _apply_border_ribbons(chains: BorderChains) -> void:
	#_border_worker_busy = false
	#_border_chains = chains
	#var country_chains: Array[PackedVector2Array] = chains.country.chains
	#if show_coastal_country_borders:
		#country_chains = country_chains + chains.coast.chains
	#country_borders.set_chains(country_chains)
	#territory_borders.set_chains(chains.territory.chains)
	#province_borders.set_chains(chains.province.chains)
	#sea_territory_borders.set_chains(chains.sea_territory.chains)
	#sea_province_borders.set_chains(chains.sea_province.chains)
	#_apply_selection_ribbon()
	#if _border_rebuild_pending:
		#_border_rebuild_pending = false
		#refresh_border_ribbons()
#
#
## Measured bounds grown by 1 so border flips on neighbouring provinces' pixels are captured.
## Empty for provinces not painted on the map (update_borders ignores empty boxes);
## grow(1) must not run on an empty rect, it would fabricate a 2x2 box around the origin.
#func _province_dirty_box(province: Province) -> Rect2i:
	#if not province.pixel_bounds.has_area():
		#return Rect2i()
	#return province.pixel_bounds.grow(1)
#
#
#func refresh_sdf(level: MapTextureGenerator.SdfLevel) -> void:
	#texture_generator.refresh_sdf(level)
	## Every owner-change path funnels through here, so this one hook keeps the ribbons fresh.
	#if level == MapTextureGenerator.SdfLevel.COUNTRY:
		#refresh_border_ribbons()
#
#

#
#
## Blinks the selection ribbons to draw the eye (e.g. after a jump-to-province).
#func pulse_selection(pulse_count: int = 3) -> void:
	#if _selection_pulse_tween != null and _selection_pulse_tween.is_running():
		#_selection_pulse_tween.kill()
	#var set_opacity: Callable = func(v: float) -> void:
		#selection_borders.set_opacity(v)
		#selection_territory_borders.set_opacity(v)
	#_selection_pulse_tween = create_tween()
	#_selection_pulse_tween.set_loops(pulse_count)
	#_selection_pulse_tween.tween_method(set_opacity, 1.0, SELECTION_PULSE_MIN_OPACITY, SELECTION_PULSE_HALF_PERIOD)
	#_selection_pulse_tween.tween_method(set_opacity, SELECTION_PULSE_MIN_OPACITY, 1.0, SELECTION_PULSE_HALF_PERIOD)
#
#
#func create_map_modes() -> void:
	#for map_mode: String in MapMode.Type:
		#all_map_modes[MapMode.Type[map_mode]] = MapMode.new(db.province_color_to_lookup, db.color_to_province, MapMode.Type[map_mode])
	#current_map_mode = all_map_modes[0]
	#update_map()
#
#
#const COUNTRY_LABEL_3D_SCENE: PackedScene = preload("res://map/country_label_3d.tscn")
#
#
#func create_country_labels() -> void:
	#for country: Country in db.get_country_list():
		#create_country_label(country)
#
#
#func create_country_label(country: Country) -> void:
	#var label_3d: CountryLabel3D = COUNTRY_LABEL_3D_SCENE.instantiate()
	#label_3d.setup(country, province_image, db)
	#%CountryLabels3D.add_child(label_3d)
	#label_3d.refresh(country)
#
#
#func rename_country_label(old_tag: String, new_tag: String) -> void:
	#if %CountryLabels3D.has_node(old_tag):
		#%CountryLabels3D.get_node(old_tag).name = new_tag
#
#
#func refresh_province_icons() -> void:
	#if db != null:
		#_province_icons.refresh(db)
#
#
#func update_country_label(country: Country) -> void:
	#if country != null:
		#var label_3d: CountryLabel3D = %CountryLabels3D.get_node(country.tag)
		#label_3d.refresh(country)
#
#
#func update_map() -> void:
	#map_material_2d.set_shader_parameter("color_map_image", current_map_mode)
	#map_material_2d.set_shader_parameter("region_sdf_image", texture_generator.sdf_texture(current_map_mode.sdf_level()))
	#map_material_2d.set_shader_parameter("apply_region_fade", true)
#
#
#func set_map_mode(map_mode: MapMode.Type) -> void:
	#current_map_mode = all_map_modes[map_mode]
	#update_map()
#
#
#func update_map_modes(province: Province, commit: bool = true) -> void:
	#for map_mode: MapMode in all_map_modes.values():
		#map_mode.update_province(province)
		#if commit:
			#map_mode.commit()
#
#
#func commit_map_modes() -> void:
	#for map_mode: MapMode in all_map_modes.values():
		#map_mode.commit()
#
#
#func highlight_province(province: Province) -> void:
	#highlight_provinces([province])
#
#
#func highlight_provinces(provinces: Array[Province]) -> void:
	#current_selection = provinces.duplicate()
	#_apply_selection_ribbon()
#
#
## Re-picks the selection chains, e.g. after the provinces' territory membership changed.
#func refresh_selection() -> void:
	#if not current_selection.is_empty():
		#_apply_selection_ribbon()
#
#
## Retints the already-traced chains outlining the selection; no tracing happens per click.
## Before the first worker result lands there is nothing to pick from — _apply_border_ribbons
## re-applies the selection once it does.
#func _apply_selection_ribbon() -> void:
	#if _border_chains == null:
		#return
	#if current_selection.is_empty():
		#selection_borders.clear_chains()
		#selection_territory_borders.clear_chains()
		#return
	#var province_keys: Dictionary[int, bool] = {}
	#var territory_keys: Dictionary[int, bool] = {}
	#for province: Province in current_selection:
		#province_keys[BorderChains.color_key(province.color)] = true
		#if province.territory != null:
			#for member: Province in province.territory.provinces:
				#territory_keys[BorderChains.color_key(member.color)] = true
	#selection_borders.set_chains(_border_chains.chains_flanking(province_keys))
	#selection_territory_borders.set_chains(_border_chains.chains_flanking(territory_keys))
#
#
#func clear_selection() -> void:
	#current_selection = []
	#selection_borders.clear_chains()
	#selection_territory_borders.clear_chains()
#
#
## Debug-only: dumps preview PNGs into res:// while running through the editor.
#func save_debug_previews() -> void:
	#if not OS.has_feature("editor"):
		#return
	#map_material_2d.get_shader_parameter("lookup_image").get_image().save_png("res://map/map_data/lut_preview.png")
	#texture_generator.sdf_texture(MapTextureGenerator.SdfLevel.COUNTRY).get_image().save_png("res://map/map_data/country_sdf_preview.png")
	#current_map_mode.get_image().save_png("res://map/map_data/cmap_preview.png")
