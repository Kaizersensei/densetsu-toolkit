@tool
extends Node3D
class_name DensetsuWaterSurfaceController3D

var _target_mesh_path: NodePath
@export var target_mesh_path: NodePath:
	get:
		return _target_mesh_path
	set(value):
		_target_mesh_path = value
		_queue_auto_apply()

var _apply_to_all_mesh_children: bool = false
@export var apply_to_all_mesh_children: bool:
	get:
		return _apply_to_all_mesh_children
	set(value):
		_apply_to_all_mesh_children = value
		_queue_auto_apply()

var _material_preset: ShaderMaterial
@export var material_preset: ShaderMaterial:
	get:
		return _material_preset
	set(value):
		_material_preset = value
		if _material_preset != null and (_local_material == null or _rebuild_local_material_when_preset_changes):
			_rebuild_local_material()
		update_configuration_warnings()
		_queue_auto_apply()

var _local_material: ShaderMaterial
@export var local_material: ShaderMaterial:
	get:
		return _local_material
	set(value):
		_local_material = value
		_queue_auto_apply()

var _use_material_override: bool = true
@export var use_material_override: bool:
	get:
		return _use_material_override
	set(value):
		_use_material_override = value
		_queue_auto_apply()

var _surface_index: int = -1
@export var surface_index: int:
	get:
		return _surface_index
	set(value):
		_surface_index = value
		_queue_auto_apply()

var _duplicate_preset_for_local_material: bool = true
@export var duplicate_preset_for_local_material: bool:
	get:
		return _duplicate_preset_for_local_material
	set(value):
		_duplicate_preset_for_local_material = value

var _rebuild_local_material_when_preset_changes: bool = true
@export var rebuild_local_material_when_preset_changes: bool:
	get:
		return _rebuild_local_material_when_preset_changes
	set(value):
		_rebuild_local_material_when_preset_changes = value

var _auto_apply_in_editor: bool = true
@export var auto_apply_in_editor: bool:
	get:
		return _auto_apply_in_editor
	set(value):
		_auto_apply_in_editor = value

@export_group("Flow")
var _flow_fallback_direction: Vector2 = Vector2(1.0, 0.0)
@export var flow_fallback_direction: Vector2:
	get:
		return _flow_fallback_direction
	set(value):
		_flow_fallback_direction = value
		_queue_auto_apply()

var _flow_fallback_strength: float = 0.35
@export_range(0.0, 2.0, 0.01) var flow_fallback_strength: float:
	get:
		return _flow_fallback_strength
	set(value):
		_flow_fallback_strength = value
		_queue_auto_apply()

var _flow_fallback_distance: float = 0.0
@export_range(0.0, 2.0, 0.01) var flow_fallback_distance: float:
	get:
		return _flow_fallback_distance
	set(value):
		_flow_fallback_distance = value
		_queue_auto_apply()

var _flow_fallback_pressure: float = 0.0
@export_range(0.0, 2.0, 0.01) var flow_fallback_pressure: float:
	get:
		return _flow_fallback_pressure
	set(value):
		_flow_fallback_pressure = value
		_queue_auto_apply()

var _flow_fallback_foam: float = 0.0
@export_range(0.0, 1.0, 0.01) var flow_fallback_foam: float:
	get:
		return _flow_fallback_foam
	set(value):
		_flow_fallback_foam = value
		_queue_auto_apply()

@export_group("Actions")
var _rebuild_local_material_now_state: bool = false
@export var rebuild_local_material_now: bool:
	set(value):
		_rebuild_local_material_now_state = value
		if value:
			_rebuild_local_material()
			_apply_material_to_targets()
			_rebuild_local_material_now_state = false
	get:
		return _rebuild_local_material_now_state

var _apply_material_now_state: bool = false
@export var apply_material_now: bool:
	set(value):
		_apply_material_now_state = value
		if value:
			_apply_material_to_targets()
			_apply_material_now_state = false
	get:
		return _apply_material_now_state

var _auto_apply_queued: bool = false


func _ready() -> void:
	if Engine.is_editor_hint():
		call_deferred("_apply_material_to_targets")
	else:
		_apply_material_to_targets()


func _get_configuration_warnings() -> PackedStringArray:
	var warnings := PackedStringArray()
	if _material_preset == null and _local_material == null:
		warnings.append("Assign a material preset or local material.")
	if not _apply_to_all_mesh_children and _target_mesh_path.is_empty():
		warnings.append("Set target_mesh_path or enable apply_to_all_mesh_children.")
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
	_apply_material_to_targets()


func _rebuild_local_material() -> void:
	if _material_preset == null:
		return
	_local_material = _material_preset.duplicate(_duplicate_preset_for_local_material) as ShaderMaterial
	_apply_runtime_uniforms()


func _resolve_target_meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if _apply_to_all_mesh_children:
		_collect_mesh_children(self, out)
		return out

	if _target_mesh_path.is_empty():
		return out

	var node := get_node_or_null(_target_mesh_path)
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	return out


func _collect_mesh_children(node: Node, out: Array[MeshInstance3D]) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			out.append(child as MeshInstance3D)
		_collect_mesh_children(child, out)


func _ensure_material() -> ShaderMaterial:
	if _local_material == null and _material_preset != null:
		_rebuild_local_material()
	if _local_material != null:
		_apply_runtime_uniforms()
	return _local_material


func get_effective_material() -> ShaderMaterial:
	return _ensure_material()


func _apply_runtime_uniforms() -> void:
	if _local_material == null:
		return
	_local_material.set_shader_parameter("flow_fallback_direction", _flow_fallback_direction)
	_local_material.set_shader_parameter("flow_fallback_strength", _flow_fallback_strength)
	_local_material.set_shader_parameter("flow_fallback_distance", _flow_fallback_distance)
	_local_material.set_shader_parameter("flow_fallback_pressure", _flow_fallback_pressure)
	_local_material.set_shader_parameter("flow_fallback_foam", _flow_fallback_foam)


func _apply_material_to_targets() -> void:
	var mat := _ensure_material()
	if mat == null:
		return

	for mesh_instance in _resolve_target_meshes():
		if _use_material_override:
			mesh_instance.material_override = mat
			continue

		var surface_count := mesh_instance.mesh.get_surface_count() if mesh_instance.mesh != null else 0
		if surface_count == 0:
			continue
		if _surface_index >= 0 and _surface_index < surface_count:
			mesh_instance.set_surface_override_material(_surface_index, mat)
			continue
		for i in range(surface_count):
			mesh_instance.set_surface_override_material(i, mat)
