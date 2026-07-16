@tool
extends ShaderMaterial
class_name WindSkewAlphaCardShaderMaterial

const WIND_SKEW_SHADER := preload("res://shaders/wind_skew_alpha_card.gdshader")
var _default_albedo_texture: Texture2D = null
var _default_normal_texture: Texture2D = null
var _default_orm_texture: Texture2D = null
var _seasonal_color_gradient_ref: Gradient = null
var _seasonal_color_gradient: Gradient = null

@export_group("Seasonal Color")
@export var seasonal_color_gradient: Gradient:
	get:
		return _seasonal_color_gradient
	set(value):
		_assign_seasonal_color_gradient(value)


func _init() -> void:
	if shader == null:
		shader = WIND_SKEW_SHADER
	_ensure_default_textures()
	_ensure_seasonal_defaults()


func _assign_seasonal_color_gradient(value: Gradient) -> void:
	var gradient_changed := Callable(self, "_on_seasonal_color_gradient_changed")
	if _seasonal_color_gradient_ref != null and _seasonal_color_gradient_ref.changed.is_connected(gradient_changed):
		_seasonal_color_gradient_ref.changed.disconnect(gradient_changed)
	_seasonal_color_gradient = value
	_seasonal_color_gradient_ref = _seasonal_color_gradient
	if _seasonal_color_gradient_ref != null and not _seasonal_color_gradient_ref.changed.is_connected(gradient_changed):
		_seasonal_color_gradient_ref.changed.connect(gradient_changed)
	_apply_seasonal_color_gradient()
	emit_changed()


func _on_seasonal_color_gradient_changed() -> void:
	_apply_seasonal_color_gradient()
	emit_changed()


func _ensure_default_textures() -> void:
	if get_shader_parameter("albedo_texture") == null:
		set_shader_parameter("albedo_texture", _get_default_albedo_texture())
	if get_shader_parameter("normal_texture") == null:
		set_shader_parameter("normal_texture", _get_default_normal_texture())
	if get_shader_parameter("orm_texture") == null:
		set_shader_parameter("orm_texture", _get_default_orm_texture())
	for parameter_name in [
		"spring_overlay_texture",
		"summer_overlay_texture",
		"autumn_overlay_texture",
		"winter_overlay_texture",
	]:
		if get_shader_parameter(parameter_name) == null:
			set_shader_parameter(parameter_name, _get_default_albedo_texture())


func _ensure_seasonal_defaults() -> void:
	if seasonal_color_gradient == null:
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([
			Color(0.93, 1.0, 0.92, 1.0),
			Color(1.0, 1.0, 1.0, 1.0),
			Color(1.0, 0.84, 0.62, 1.0),
			Color(0.88, 0.92, 1.0, 1.0),
		])
		gradient.offsets = PackedFloat32Array([0.0, 0.33333334, 0.6666667, 1.0])
		_assign_seasonal_color_gradient(gradient)
	elif _seasonal_color_gradient_ref != seasonal_color_gradient:
		_assign_seasonal_color_gradient(seasonal_color_gradient)
	else:
		_apply_seasonal_color_gradient()


func _apply_seasonal_color_gradient() -> void:
	if seasonal_color_gradient == null:
		return
	set_shader_parameter("seasonal_color_enabled", true)
	set_shader_parameter("seasonal_color_spring", seasonal_color_gradient.sample(0.0))
	set_shader_parameter("seasonal_color_summer", seasonal_color_gradient.sample(0.33333334))
	set_shader_parameter("seasonal_color_autumn", seasonal_color_gradient.sample(0.6666667))
	set_shader_parameter("seasonal_color_winter", seasonal_color_gradient.sample(1.0))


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
