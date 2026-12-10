#extends Node3D
#
#class_name ProvinceIcons3D
#
## Renders every ProvinceProperty that exposes an icon as a flat sprite at its province's
## center, Paradox style (capital stars etc.). Rebuilt wholesale on refresh: the icon count
## is tiny (one per capital and the like), so no incremental bookkeeping is worth having.
#
## Same mapping as CountryLabel3D: 1 lookup-image pixel = 0.1 world units, origin centred.
#const PIXEL_TO_WORLD: float = 0.1
## Lifted slightly above the country label glyphs (0.05) so icons never z-fight them.
#const HEIGHT_OFFSET: float = 0.06
## Icon height in world units; width follows the texture's aspect ratio.
#const ICON_WORLD_SIZE: float = 1.0
#
## States that show the icons: capitals read best up close; FAR keeps the map clean.
#var visible_states: Array[Map.MapState] = [Map.MapState.NEAR, Map.MapState.MID]
#
#var _image_offset: Vector2i
#
#
#func setup(image_offset: Vector2i) -> void:
	#_image_offset = image_offset
#
#
#func apply_map_state(state: Map.MapState) -> void:
	#visible = state in visible_states
#
#
#func refresh(db: Database) -> void:
	#for child: Node in get_children():
		#child.queue_free()
	#for province: Province in db.id_to_province.values():
		#for property: ProvinceProperty in province.properties:
			#var icon: Texture2D = property.get_icon()
			#if icon == null or province.center == Vector2i(0, 0):
				#continue
			#add_child(_make_sprite(icon, province.center))
#
#
#func _make_sprite(icon: Texture2D, center: Vector2i) -> Sprite3D:
	#var sprite: Sprite3D = Sprite3D.new()
	#sprite.texture = icon
	#sprite.pixel_size = ICON_WORLD_SIZE / float(icon.get_height())
	#sprite.shaded = false
	#sprite.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	## Lie flat on the XZ plane, facing the camera looking down at the map.
	#sprite.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	#sprite.position = Vector3(
		#(center.x - _image_offset.x) * PIXEL_TO_WORLD,
		#HEIGHT_OFFSET,
		#(center.y - _image_offset.y) * PIXEL_TO_WORLD,
	#)
	#return sprite
