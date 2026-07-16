@tool
extends ShaderMaterial
class_name TreeTrunkSnowOverlayShaderMaterial

const TRUNK_SNOW_OVERLAY_SHADER := preload("res://assets/materials/templates/tree_trunk_snow_overlay.gdshader")
var _default_albedo_texture: Texture2D = null
var _default_normal_texture: Texture2D = null
var _default_orm_texture: Texture2D = null


func _init() -> void:
	if shader == null:
		shader = TRUNK_SNOW_OVERLAY_SHADER
	_ensure_default_textures()


func _ensure_default_textures() -> void:
	if get_shader_parameter("base_albedo_texture") == null:
		set_shader_parameter("base_albedo_texture", _get_default_albedo_texture())
	if get_shader_parameter("base_normal_texture") == null:
		set_shader_parameter("base_normal_texture", _get_default_normal_texture())
	if get_shader_parameter("base_orm_texture") == null:
		set_shader_parameter("base_orm_texture", _get_default_orm_texture())
	if get_shader_parameter("snow_albedo_texture") == null:
		set_shader_parameter("snow_albedo_texture", _get_default_albedo_texture())
	if get_shader_parameter("snow_normal_texture") == null:
		set_shader_parameter("snow_normal_texture", _get_default_normal_texture())
	if get_shader_parameter("snow_orm_texture") == null:
		set_shader_parameter("snow_orm_texture", _get_default_orm_texture())


func _get_default_albedo_texture() -> Texture2D:
	if _default_albedo_texture != null:
		return _default_albedo_texture
	var image := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 1.0, 1.0, 1.0))
	_default_albedo_texture = ImageTexture.create_from_image(image)
	return _default_albedo_texture


func _get_default_normal_texture() -> Texture2D:
	if _default_normal_texture != null:
		return _default_normal_texture
	var image := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.5, 0.5, 1.0, 1.0))
	_default_normal_texture = ImageTexture.create_from_image(image)
	return _default_normal_texture


func _get_default_orm_texture() -> Texture2D:
	if _default_orm_texture != null:
		return _default_orm_texture
	var image := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 0.6, 0.0, 1.0))
	_default_orm_texture = ImageTexture.create_from_image(image)
	return _default_orm_texture
