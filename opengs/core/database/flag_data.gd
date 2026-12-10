extends Resource
class_name FlagData
# Holds flag components ( stencils, icons and assets that makes up a flag)
# And the flag data for each country, tells the flag display what components and colors the flag consist of


# Flag Components
var backgrounds: Dictionary[String, Texture2D] = {}
var icons: Dictionary[String, Texture2D] = {}
var icons_colored: Dictionary[String, Texture2D] = {}

# Flag Data
var flags: Dictionary[String, Flag] = {} # To be used with the FlagDisplay Object
var text_flags: Dictionary[String, ImageTexture] # To be used with Rich Text Label

# Getters
func get_flag(tag: String) -> Flag:
	return flags.get(tag, flags["NNN"])
	
func get_text_flag(tag: String) -> ImageTexture:
	return text_flags.get(tag, text_flags["NNN"])
