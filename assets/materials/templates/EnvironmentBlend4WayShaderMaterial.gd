@tool
extends ShaderMaterial
class_name EnvironmentBlend4WayShaderMaterial

const ENVIRONMENT_SHADER := preload("res://assets/materials/templates/environment_blend_4way.gdshader")
const CONTROL_MAP_SCRIPT := preload("res://engine3d/environment/EnvironmentControlMap3D.gd")

@export var auto_apply_control_map: bool = true

@export var control_map_source: Resource:
	get:
		return _control_map_source
	set(value):
		_control_map_source = value
		_queue_apply_control_map()

@export var apply_control_map_now: bool = false:
	get:
		return false
	set(value):
		if value:
			apply_control_map()

var _control_map_source: Resource


func _init() -> void:
	if shader == null:
		shader = ENVIRONMENT_SHADER


func _queue_apply_control_map() -> void:
	if not auto_apply_control_map:
		return
	if Engine.is_editor_hint():
		call_deferred("apply_control_map")
	else:
		apply_control_map()


func apply_control_map() -> void:
	if shader == null:
		shader = ENVIRONMENT_SHADER
	if _control_map_source == null:
		return
	if _control_map_source.has_method("apply_to_material"):
		_control_map_source.call("apply_to_material", self)
