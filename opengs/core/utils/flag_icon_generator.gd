extends SubViewport
class_name TextFlagGenerator

# Renders small textures for inline use in text (RichTextLabel, etc.).
# Slow startup, would be nice to get this one faster

@onready var flag: FlagDisplay = $FlagDisplay

func create_all_text_flags(db: Database) -> void:
	flag.database = db
	for country_tag: String in db.get_country_list():
		var country_flag: Flag = db.flag_data.get_flag(country_tag)
		db.flag_data.text_flags[country_tag] = await create_text_flag(country_flag)


func create_text_flag(input_flag: Flag) -> ImageTexture:
	if flag == null:
		flag = get_node_or_null("FlagDisplay")
	if flag == null:
		push_error("TextFlagGenerator: add the generator to the scene tree before calling create_text_flag().")
		return null
	flag.apply_flag(input_flag)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var flag_image: Image = get_texture().get_image()
	flag_image.resize(23, 15)
	return ImageTexture.create_from_image(flag_image)
