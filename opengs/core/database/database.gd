extends DataBridge
class_name Database

# Inherits from C++ GDExtension class
# See docs for GDExtension functions

# Additional Data Stores/Datatables
var flag_data := FlagData.new()

var font_list: Dictionary[String, FontFile] = {}

var world_settings: Dictionary[String, String] = {}
