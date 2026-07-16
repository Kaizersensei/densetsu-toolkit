@tool
extends RefCounted

const COPY_PROPERTIES := [
	"unique_name_in_owner",
	"process_mode",
	"process_priority",
	"process_physics_priority",
	"process_thread_group",
	"process_thread_group_order",
	"process_thread_messages",
	"editor_description",
	"top_level",
	"transform",
	"visible",
	"visibility_parent",
	"material_override",
	"material_overlay",
	"transparency",
	"cast_shadow",
	"extra_cull_margin",
	"custom_aabb",
	"ignore_occlusion_culling",
	"gi_mode",
	"gi_lightmap_scale",
	"lod_bias",
	"sorting_offset",
	"sorting_use_aabb_center",
	"visibility_range_begin",
	"visibility_range_begin_margin",
	"visibility_range_end",
	"visibility_range_end_margin",
	"visibility_range_fade_mode",
	"layers",
]


func convert_selected_mesh_instances(editor_iface: EditorInterface, undo_redo: EditorUndoRedoManager) -> Dictionary:
	if editor_iface == null:
		return {"ok": false, "error": "EditorInterface unavailable."}
	if undo_redo == null:
		return {"ok": false, "error": "EditorUndoRedoManager unavailable."}

	var selected: Array[MeshInstance3D] = _get_selected_mesh_instances(editor_iface)
	if selected.is_empty():
		return {"ok": false, "error": "Select one or more MeshInstance3D nodes in the scene tree."}

	var converted_nodes: Array[CSGMesh3D] = []
	var skipped: int = 0

	undo_redo.create_action("Densetsu: Convert MeshInstance3D to CSGMesh3D")
	for source in selected:
		if source == null or source.mesh == null or source.get_parent() == null:
			skipped += 1
			continue
		var csg := create_csg_from_mesh_instance(source)
		if csg == null:
			skipped += 1
			continue
		_add_replace_operation(undo_redo, source, csg)
		converted_nodes.append(csg)
	undo_redo.commit_action()

	_select_nodes(editor_iface, converted_nodes)

	return {
		"ok": not converted_nodes.is_empty(),
		"converted": converted_nodes.size(),
		"skipped": skipped,
		"nodes": converted_nodes,
	}


func create_csg_from_mesh_instance(source: MeshInstance3D) -> CSGMesh3D:
	if source == null or source.mesh == null:
		return null

	var csg := CSGMesh3D.new()
	csg.name = source.name
	csg.mesh = _build_effective_mesh(source)
	_copy_properties(source, csg)
	_copy_metadata(source, csg)
	_copy_groups(source, csg)
	return csg


func _add_replace_operation(undo_redo: EditorUndoRedoManager, source: MeshInstance3D, csg: CSGMesh3D) -> void:
	var parent := source.get_parent()
	var index := source.get_index()
	var owner := source.owner
	var children: Array[Node] = source.get_children()
	var source_name := source.name
	var temporary_name := StringName("%s_CSG_pending" % source_name)
	csg.name = temporary_name

	undo_redo.add_do_method(parent, "add_child", csg)
	undo_redo.add_do_method(parent, "move_child", csg, index)
	undo_redo.add_do_property(csg, "owner", owner)
	for child in children:
		undo_redo.add_do_method(child, "reparent", csg, false)
	undo_redo.add_do_method(parent, "remove_child", source)
	undo_redo.add_do_property(csg, "name", source_name)

	undo_redo.add_undo_property(csg, "name", temporary_name)
	undo_redo.add_undo_method(parent, "add_child", source)
	undo_redo.add_undo_method(parent, "move_child", source, index)
	undo_redo.add_undo_property(source, "owner", owner)
	for child in children:
		undo_redo.add_undo_method(child, "reparent", source, false)
	undo_redo.add_undo_method(parent, "remove_child", csg)


func _build_effective_mesh(source: MeshInstance3D) -> Mesh:
	var mesh := source.mesh
	if mesh == null:
		return null
	if not _has_surface_overrides(source):
		return mesh
	if not mesh.has_method("surface_get_arrays") or not mesh.has_method("surface_get_primitive_type"):
		return _build_effective_primitive_mesh(source)

	var out := ArrayMesh.new()
	if mesh.has_method("get_blend_shape_count"):
		for shape_index in range(mesh.get_blend_shape_count()):
			out.add_blend_shape(mesh.get_blend_shape_name(shape_index))
		if _has_property(mesh, "blend_shape_mode") and _has_property(out, "blend_shape_mode"):
			out.blend_shape_mode = mesh.blend_shape_mode

	for surface_index in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(surface_index)
		if arrays.is_empty():
			continue
		var blend_shapes: Array = []
		if mesh.has_method("surface_get_blend_shape_arrays"):
			blend_shapes = mesh.surface_get_blend_shape_arrays(surface_index)
		var lods: Dictionary = {}
		if mesh.has_method("surface_get_lods"):
			lods = mesh.surface_get_lods(surface_index)
		var surface_format: int = 0
		if mesh.has_method("surface_get_format"):
			surface_format = mesh.surface_get_format(surface_index)
		out.add_surface_from_arrays(
			mesh.surface_get_primitive_type(surface_index),
			arrays,
			blend_shapes,
			lods,
			surface_format
		)
		var material := source.get_surface_override_material(surface_index)
		if material == null:
			material = mesh.surface_get_material(surface_index)
		if material != null:
			out.surface_set_material(out.get_surface_count() - 1, material)

	out.resource_name = "%s_csg_effective_mesh" % source.name
	return out


func _build_effective_primitive_mesh(source: MeshInstance3D) -> Mesh:
	var mesh := source.mesh
	if mesh == null:
		return null
	var mesh_copy := mesh.duplicate(true) as Mesh
	if mesh_copy == null:
		return mesh
	var material := source.get_surface_override_material(0)
	if material != null and _has_property(mesh_copy, "material"):
		mesh_copy.set("material", material)
	mesh_copy.resource_name = "%s_csg_effective_mesh" % source.name
	return mesh_copy


func _has_surface_overrides(source: MeshInstance3D) -> bool:
	var mesh := source.mesh
	if mesh == null:
		return false
	for surface_index in range(mesh.get_surface_count()):
		if source.get_surface_override_material(surface_index) != null:
			return true
	return false


func _has_property(object: Object, property_name: String) -> bool:
	for property_info in object.get_property_list():
		if str(property_info.get("name", "")) == property_name:
			return true
	return false


func _copy_properties(source: MeshInstance3D, target: CSGMesh3D) -> void:
	var target_properties := _property_name_set(target)
	for property_name in COPY_PROPERTIES:
		if not target_properties.has(property_name):
			continue
		target.set(property_name, source.get(property_name))


func _property_name_set(object: Object) -> Dictionary:
	var out: Dictionary = {}
	for property_info in object.get_property_list():
		var property_name := str(property_info.get("name", ""))
		if not property_name.is_empty():
			out[property_name] = true
	return out


func _copy_metadata(source: Node, target: Node) -> void:
	for key in source.get_meta_list():
		target.set_meta(key, source.get_meta(key))


func _copy_groups(source: Node, target: Node) -> void:
	for group_name in source.get_groups():
		target.add_to_group(group_name)


func _get_selected_mesh_instances(editor_iface: EditorInterface) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var selection := editor_iface.get_selection()
	if selection == null:
		return out
	var selected_nodes := selection.get_selected_nodes()
	var selected_set: Dictionary = {}
	for selected in selected_nodes:
		if selected is Node:
			selected_set[selected] = true
	for selected in selected_nodes:
		if not (selected is MeshInstance3D):
			continue
		var mesh_instance := selected as MeshInstance3D
		if _has_selected_ancestor(mesh_instance, selected_set):
			continue
		out.append(mesh_instance)
	return out


func _has_selected_ancestor(node: Node, selected_set: Dictionary) -> bool:
	var current := node.get_parent()
	while current != null:
		if selected_set.has(current):
			return true
		current = current.get_parent()
	return false


func _select_nodes(editor_iface: EditorInterface, nodes: Array[CSGMesh3D]) -> void:
	var selection := editor_iface.get_selection()
	if selection == null:
		return
	selection.clear()
	for node in nodes:
		if is_instance_valid(node):
			selection.add_node(node)
