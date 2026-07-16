@tool
extends ShaderMaterial
class_name TreeTrunkWindSkewShaderMaterial

const TRUNK_WIND_SHADER := preload("res://shaders/wind/tree_trunk_wind_skew.gdshader")
var _default_albedo_texture: Texture2D = null
var _default_normal_texture: Texture2D = null


func _init() -> void:
	if shader == null:
		shader = TRUNK_WIND_SHADER
	_ensure_default_textures()


func _ensure_default_textures() -> void:
	if get_shader_parameter("albedo_tex") == null:
		set_shader_parameter("albedo_tex", _get_default_albedo_texture())
	if get_shader_parameter("normal_tex") == null:
		set_shader_parameter("normal_tex", _get_default_normal_texture())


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
