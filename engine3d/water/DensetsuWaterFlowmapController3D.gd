@tool
extends Node3D
class_name DensetsuWaterFlowmapController3D

const SurfaceControllerScript = preload("res://engine3d/water/DensetsuWaterSurfaceController3D.gd")
const DefaultFoamNoiseTexture = preload("res://assets/materials/waterways/foam_noise.png")

var _target_surface_controller_path: NodePath
@export var target_surface_controller_path: NodePath:
	get:
		return _target_surface_controller_path
	set(value):
		_target_surface_controller_path = value
		_queue_auto_apply()

var _auto_apply_in_editor: bool = true
@export var auto_apply_in_editor: bool:
	get:
		return _auto_apply_in_editor
	set(value):
		_auto_apply_in_editor = value

@export_group("Maps")
var _foam_noise_texture: Texture2D
@export var foam_noise_texture: Texture2D:
	get:
		return _foam_noise_texture
	set(value):
		_foam_noise_texture = value
		_queue_auto_apply()

var _flowmap_texture: Texture2D
@export var flowmap_texture: Texture2D:
	get:
		return _flowmap_texture
	set(value):
		_flowmap_texture = value
		_queue_auto_apply()

var _distance_texture: Texture2D
@export var distance_texture: Texture2D:
	get:
		return _distance_texture
	set(value):
		_distance_texture = value
		_queue_auto_apply()

var _valid_flowmap: bool = true
@export var valid_flowmap: bool:
	get:
		return _valid_flowmap
	set(value):
		_valid_flowmap = value
		_queue_auto_apply()

var _uv2_sides: int = 2
@export_range(1, 16, 1) var uv2_sides: int:
	get:
		return _uv2_sides
	set(value):
		_uv2_sides = max(1, value)
		_queue_auto_apply()

@export_group("Actions")
var _apply_now_state: bool = false
@export var apply_now: bool:
	set(value):
		_apply_now_state = value
		if value:
			_apply_to_target()
			_apply_now_state = false
	get:
		return _apply_now_state

var _auto_apply_queued: bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		call_deferred("_apply_to_target")
	else:
		_apply_to_target()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if _target_surface_controller_path.is_empty():
		warnings.append("Set target_surface_controller_path to a DensetsuWaterSurfaceController3D node.")
	elif _resolve_surface_controller() == null:
		warnings.append("target_surface_controller_path must point to a DensetsuWaterSurfaceController3D node.")
	if _valid_flowmap and _flowmap_texture == null:
		warnings.append("Assign flowmap_texture or disable valid_flowmap.")
	if _valid_flowmap and _distance_texture == null:
		warnings.append("Assign distance_texture or disable valid_flowmap.")
	return warnings


func _queue_auto_apply() -> void:
	if Engine.is_editor_hint() and not _auto_apply_in_editor:
		return
	if not is_inside_tree():
		return
	if _auto_apply_queued:
		return
	_auto_apply_queued = true
	call_deferred("_deferred_auto_apply")


func _deferred_auto_apply() -> void:
	_auto_apply_queued = false
	_apply_to_target()


func _resolve_surface_controller() -> Node:
	if _target_surface_controller_path.is_empty():
		return null
	var node := get_node_or_null(_target_surface_controller_path)
	if node != null and node.get_script() == SurfaceControllerScript:
		return node
	return null


func _apply_to_target() -> void:
	var controller: Node = _resolve_surface_controller()
	if controller == null:
		return

	var mat: ShaderMaterial = controller.get_effective_material()
	if mat == null:
		return

	var foam_noise := _foam_noise_texture
	if foam_noise == null:
		foam_noise = DefaultFoamNoiseTexture
	if foam_noise != null:
		mat.set_shader_parameter("i_texture_foam_noise", foam_noise)
	if _flowmap_texture != null:
		mat.set_shader_parameter("i_flowmap", _flowmap_texture)
	if _distance_texture != null:
		mat.set_shader_parameter("i_distmap", _distance_texture)
	mat.set_shader_parameter("i_valid_flowmap", _valid_flowmap)
	mat.set_shader_parameter("i_uv2_sides", _uv2_sides)
	controller.apply_material_now = true
