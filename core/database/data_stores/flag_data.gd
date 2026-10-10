extends Resource
class_name FlagData


var backgrounds: Dictionary[String, Texture2D] = {}
var icons: Dictionary[String, Texture2D] = {}
var icons_colored: Dictionary[String, Texture2D] = {}
var flags: Dictionary[String, Flag] = {}
var text_flags: Dictionary[String, ImageTexture]

func get_flag(tag: String) -> Flag:
	return flags[tag]
