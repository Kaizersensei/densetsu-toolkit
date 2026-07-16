@tool
extends ShaderMaterial
class_name TerrainSlopeAltitudeTwoMaterialShaderMaterial

const TERRAIN_SHADER := preload("res://assets/materials/templates/terrain_slope_altitude_two_material.gdshader")
const DEFAULT_BAKED_MATERIAL_NAME_SUFFIX := "_baked_standard"

@export var auto_apply_source_materials: bool = true

@export var material_source_a: Material:
	get:
		return _material_source_a
	set(value):
		_material_source_a = value
		_queue_apply_from_sources()

@export var material_source_b: Material:
	get:
		return _material_source_b
	set(value):
		_material_source_b = value
		_queue_apply_from_sources()

@export var apply_source_materials_now: bool = false:
	get:
		return false
	set(value):
		if value:
			apply_source_materials()

var _material_source_a: Material
var _material_source_b: Material


func _init() -> void:
	if shader == null:
		shader = TERRAIN_SHADER


func _queue_apply_from_sources() -> void:
	if not auto_apply_source_materials:
		return
	if Engine.is_editor_hint():
		call_deferred("apply_source_materials")
	else:
		apply_source_materials()


func apply_source_materials() -> void:
	if shader == null:
		shader = TERRAIN_SHADER
	_apply_source_material(_material_source_a, "a")
	_apply_source_material(_material_source_b, "b")


func copy_shader_parameters_to(target_material: ShaderMaterial) -> void:
	if target_material == null:
		return
	var copied := 0
	for uniform_name_any: Variant in _get_shader_uniform_names():
		var uniform_name := str(uniform_name_any)
		target_material.set_shader_parameter(uniform_name, get_shader_parameter(uniform_name))
		copied += 1
	if copied == 0:
		push_warning("TerrainSlopeAltitudeTwoMaterialShaderMaterial: no shader parameters were copied to bake material.")


func create_baked_standard_material(albedo_image: Image, normal_image: Image, orm_image: Image, normal_scale: float = 1.0) -> StandardMaterial3D:
	var baked_material := StandardMaterial3D.new()
	baked_material.resource_name = "%s%s" % [_get_base_resource_name(), DEFAULT_BAKED_MATERIAL_NAME_SUFFIX]
	if albedo_image != null:
		baked_material.albedo_texture = ImageTexture.create_from_image(albedo_image)
	if normal_image != null:
		baked_material.normal_enabled = true
		baked_material.normal_texture = ImageTexture.create_from_image(normal_image)
		baked_material.normal_scale = normal_scale
	if orm_image != null:
		baked_material.orm_texture = ImageTexture.create_from_image(orm_image)
	return baked_material


func get_default_baked_basename() -> String:
	return _sanitize_filename("%s%s" % [_get_base_resource_name(), DEFAULT_BAKED_MATERIAL_NAME_SUFFIX])


func _apply_source_material(source: Material, suffix: String) -> void:
	if source == null:
		return
	_copy_texture_if_present(source, "albedo_texture", "albedo_texture_%s" % suffix)
	_copy_color_if_present(source, "albedo_color", "albedo_tint_%s" % suffix)
	_copy_texture_if_present(source, "normal_texture", "normal_texture_%s" % suffix)
	_copy_float_if_present(source, "normal_scale", "normal_scale_%s" % suffix)
	_copy_texture_if_present(source, "orm_texture", "orm_texture_%s" % suffix)
	_copy_float_if_present(source, "roughness", "roughness_multiplier_%s" % suffix)
	_copy_float_if_present(source, "metallic", "metallic_multiplier_%s" % suffix)
	_copy_uv2_if_present(source, "uv1_scale", "uv_scale_%s" % suffix)
	_copy_uv2_if_present(source, "uv1_offset", "uv_offset_%s" % suffix)


func _copy_texture_if_present(source: Material, property_name: String, shader_param: String) -> void:
	if not _has_property(source, property_name):
		return
	var texture_value: Variant = source.get(property_name)
	if texture_value is Texture2D:
		set_shader_parameter(shader_param, texture_value)


func _copy_color_if_present(source: Material, property_name: String, shader_param: String) -> void:
	if not _has_property(source, property_name):
		return
	var color_value: Variant = source.get(property_name)
	if color_value is Color:
		set_shader_parameter(shader_param, color_value)


func _copy_float_if_present(source: Material, property_name: String, shader_param: String) -> void:
	if not _has_property(source, property_name):
		return
	var float_value: Variant = source.get(property_name)
	if float_value is float:
		set_shader_parameter(shader_param, float_value)
	elif float_value is int:
		set_shader_parameter(shader_param, float(float_value))


func _copy_uv2_if_present(source: Material, property_name: String, shader_param: String) -> void:
	if not _has_property(source, property_name):
		return
	var uv_value: Variant = source.get(property_name)
	if uv_value is Vector3:
		var uv3: Vector3 = uv_value as Vector3
		set_shader_parameter(shader_param, Vector2(uv3.x, uv3.y))
	elif uv_value is Vector2:
		set_shader_parameter(shader_param, uv_value)


func _has_property(source: Object, property_name: String) -> bool:
	for prop_any: Variant in source.get_property_list():
		if not (prop_any is Dictionary):
			continue
		var prop: Dictionary = prop_any as Dictionary
		if str(prop.get("name", "")) == property_name:
			return true
	return false


func _get_shader_uniform_names() -> PackedStringArray:
	var names := PackedStringArray()
	if shader == null:
		return names
	var shader_list: Array[Dictionary] = shader.get_shader_uniform_list()
	for shader_uniform: Dictionary in shader_list:
		var uniform_name := str(shader_uniform.get("name", ""))
		if uniform_name.is_empty():
			continue
		names.append(uniform_name)
	return names


func _get_base_resource_name() -> String:
	var resource_name_value := resource_name.strip_edges()
	if not resource_name_value.is_empty():
		return resource_name_value
	var path_value := resource_path.strip_edges()
	if not path_value.is_empty():
		return path_value.get_file().get_basename()
	return "terrain_blend_material"


func _sanitize_filename(value: String) -> String:
	var result := value.strip_edges()
	if result.is_empty():
		return "terrain_blend_material"
	for bad in PackedStringArray(["\\", "/", ":", "*", "?", "\"", "<", ">", "|", " "]):
		result = result.replace(bad, "_")
	return result
