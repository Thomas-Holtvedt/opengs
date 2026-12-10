extends Resource
class_name LutGenerator

const SHADER_PATH: String = "res://map/map_shaders/lut.glsl"
const GROUP_SIZE: int = 8

static func build(province_image: Image, db: Database) -> Image:
	var width: int = province_image.get_width()
	var height: int = province_image.get_height()
	
	#var province_index_color: PackedInt32Array = db.get_province_list_packed()
	var pairs: Array[Vector2i] = []
	#for province_id: String in db.province_data.get_id_list():
	for province_id: String in db.get_province_list():
		var p_index: int = db.get_province_index(province_id)
		var p_color: int = CustomColor.gcolor_to_packed(db.get_province_color(province_id))
		#var p_index: int = db.province_data.id_to_index[province_id]
		#var p_color: int = db.province_data.get_color(province_id)
		pairs.append(Vector2i(p_color, p_index))
	pairs.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
	
	var province_index_color := PackedInt32Array()
	province_index_color.resize(pairs.size() * 2)
	for i: int in range(pairs.size()):
		province_index_color[i * 2] = pairs[i].x
		province_index_color[i * 2 + 1] = pairs[i].y
	
	var province_index_color_bytes: PackedByteArray = province_index_color.to_byte_array()

	
	var rd: RenderingDevice = RenderingServer.create_local_rendering_device()
	
	
	
	var shader: RID = rd.shader_create_from_spirv((load(SHADER_PATH) as RDShaderFile).get_spirv())
	var pipeline: RID = rd.compute_pipeline_create(shader)

	var src_format: RDTextureFormat = RDTextureFormat.new()
	src_format.width = width
	src_format.height = height
	src_format.format = RenderingDevice.DATA_FORMAT_R8G8B8A8_UINT
	src_format.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
	var src_tex: RID = rd.texture_create(src_format, RDTextureView.new(), [province_image.get_data()])
	var dst_format: RDTextureFormat = RDTextureFormat.new()
	dst_format.width = width
	dst_format.height = height
	dst_format.format = RenderingDevice.DATA_FORMAT_R8G8_UINT
	dst_format.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT \
			| RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	var dst_tex: RID = rd.texture_create(dst_format, RDTextureView.new(), [])
	var entry_buffer: RID = rd.storage_buffer_create(province_index_color_bytes.size(), province_index_color_bytes)
	
	# Per province (min_x, min_y, max_x, max_y). -1 packs to 0xFFFFFFFF, so the first pixel claims the mins.
	var initial_bounds := PackedInt32Array()
	for i: int in range(pairs.size()):
		initial_bounds.append_array([-1, -1, 0, 0])
	var bounds_bytes: PackedByteArray = initial_bounds.to_byte_array()
	var bounds_buffer: RID = rd.storage_buffer_create(bounds_bytes.size(), bounds_bytes)
	
	
	
	var uniform_set: RID = rd.uniform_set_create([
		_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, 0, src_tex),
		_uniform(RenderingDevice.UNIFORM_TYPE_IMAGE, 1, dst_tex),
		_uniform(RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, 2, entry_buffer),
		_uniform(RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, 3, bounds_buffer),
	], shader, 0)
	var push_constant: PackedInt32Array = PackedInt32Array([width, height, province_index_color.size() / 2, 0])
	var compute_list: int = rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(compute_list, pipeline)
	rd.compute_list_bind_uniform_set(compute_list, uniform_set, 0)
	rd.compute_list_set_push_constant(compute_list, push_constant.to_byte_array(), 16)
	rd.compute_list_dispatch(compute_list,
			ceili(float(width) / GROUP_SIZE), ceili(float(height) / GROUP_SIZE), 1)
	rd.compute_list_end()
	rd.submit()
	rd.sync()
	
	# Bounds Contains min_x, min_y, max_x aand max_y for all provinces
	var bounds: PackedInt32Array = rd.buffer_get_data(bounds_buffer).to_int32_array()
	var province_index = 0
	for province in db.get_province_list():
		var min_x = bounds[province_index]
		var min_y = bounds[province_index + 1]
		var max_x = bounds[province_index + 2]
		var max_y = bounds[province_index + 3]
		province_index += 4
		
		var has_bounds: bool = min_x != -1
		if has_bounds:
			var bounding_box = Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
			db.set_province_bounding_box(province, bounding_box)

	#for province_index: int in range(pairs.size()):
		#var i: int = province_index * 4
		#var has_pixels: bool = bounds[i] != -1
		#if has_pixels:
			#db.province_data._pixel_bounds[province_index] = Rect2i(
					#bounds[i], bounds[i + 1],
					#bounds[i + 2] - bounds[i] + 1,
					#bounds[i + 3] - bounds[i + 1] + 1)

	var lut: Image = Image.create_from_data(
			width, height, false, Image.FORMAT_RG8, rd.texture_get_data(dst_tex, 0))
	for rid: RID in [uniform_set, bounds_buffer, entry_buffer, dst_tex, src_tex, pipeline, shader]:
		rd.free_rid(rid)
	rd.free()
	return lut
	
	
static func _uniform(type: RenderingDevice.UniformType, binding: int, id: RID) -> RDUniform:
	var uniform: RDUniform = RDUniform.new()
	uniform.uniform_type = type
	uniform.binding = binding
	uniform.add_id(id)
	return uniform
