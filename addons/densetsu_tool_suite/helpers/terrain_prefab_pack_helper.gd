@tool
extends RefCounted

const TERRAIN_PREFAB_ROOT := "res://assets/Prefabs/!TerrainSystem"
const SIZE_PREFIX_SMALL := "0small"
const SIZE_PREFIX_MEDIUM := "1medium"
const SIZE_PREFIX_LARGE := "2large"
const SIZE_PREFIX_HUGE := "3huge"

const ROOT_COPY_PROPERTIES := [
	"unique_name_in_owner",
	"process_mode",
	"process_priority",
	"process_physics_priority",
	"process_thread_group",
	"process_thread_group_order",
	"process_thread_messages",
	"editor_description",
	"visible",
]

const MESH_COPY_PROPERTIES := [
	"visible",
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

const COLLISION_COPY_PROPERTIES := [
	"collision_layer",
	"collision_mask",
	"collision_priority",
	"disable_mode",
	"input_ray_pickable",
]


func pack_selected_nodes(editor_iface: EditorInterface, undo_redo: EditorUndoRedoManager, category_path: String) -> Dictionary:
	if editor_iface == null:
		return {"ok": false, "error": "EditorInterface unavailable."}
	if undo_redo == null:
		return {"ok": false, "error": "EditorUndoRedoManager unavailable."}
	var normalized_category := _normalize_category_path(category_path)
	if normalized_category.is_empty():
		return {"ok": false, "error": "Category path is missing."}

	var selection := editor_iface.get_selection()
	if selection == null:
		return {"ok": false, "error": "Editor selection is unavailable."}
	var selected_nodes: Array[Node] = selection.get_selected_nodes()
	if selected_nodes.is_empty():
		return {"ok": false, "error": "Select one or more scene nodes to pack."}

	var plans: Array = []
	var failures: PackedStringArray = PackedStringArray()
	for selected_any in selected_nodes:
		var resolved := _resolve_selected_target(selected_any)
		if not bool(resolved.get("ok", false)):
			failures.append(str(resolved.get("error", "Failed to resolve selection.")))
			continue
		var plan := _build_pack_plan(resolved, normalized_category)
		if not bool(plan.get("ok", false)):
			failures.append(str(plan.get("error", "Failed to build terrain prefab pack plan.")))
			continue
		plans.append(plan)

	if plans.is_empty():
		return {
			"ok": false,
			"error": "No valid scene nodes were resolved for terrain prefab packing.",
			"failures": failures,
		}

	for plan_any in plans:
		var plan: Dictionary = plan_any
		var output_dir := str(plan.get("output_dir", "")).strip_edges()
		if output_dir.is_empty():
			return {"ok": false, "error": "Pack plan is missing an output directory.", "failures": failures}
		var ensure_error := _ensure_directory(output_dir)
		if not ensure_error.is_empty():
			return {"ok": false, "error": ensure_error, "failures": failures}

	for plan_any in plans:
		var plan: Dictionary = plan_any
		var packed_scene: PackedScene = plan.get("packed_scene", null)
		var output_path := str(plan.get("output_path", "")).strip_edges()
		if packed_scene == null or output_path.is_empty():
			return {"ok": false, "error": "Pack plan is incomplete and cannot be saved.", "failures": failures}
		var save_error := ResourceSaver.save(packed_scene, output_path)
		if save_error != OK:
			return {
				"ok": false,
				"error": "Failed to save terrain prefab %s: %s" % [output_path, error_string(save_error)],
				"failures": failures,
			}

	var created_instances: Array[Node3D] = []
	undo_redo.create_action("Densetsu: Pack Terrain Prefabs")
	for plan_any in plans:
		var plan: Dictionary = plan_any
		var source_root: Node3D = plan.get("source_root", null)
		if source_root == null or not is_instance_valid(source_root):
			failures.append("Source node disappeared before replacement.")
			continue
		var output_path := str(plan.get("output_path", "")).strip_edges()
		var packed_res_any: Variant = ResourceLoader.load(output_path)
		if not (packed_res_any is PackedScene):
			failures.append("Saved packed scene could not be reloaded: %s" % output_path)
			continue
		var packed_res: PackedScene = packed_res_any
		var instance_any: Variant = packed_res.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		if not (instance_any is Node3D):
			failures.append("Saved packed scene did not instantiate to Node3D: %s" % output_path)
			continue
		var instance: Node3D = instance_any
		instance.name = source_root.name
		instance.transform = source_root.transform
		_copy_matching_properties(source_root, instance, ROOT_COPY_PROPERTIES)
		_copy_groups(source_root, instance)
		_copy_metadata(source_root, instance)
		_add_replace_operation(undo_redo, source_root, instance)
		created_instances.append(instance)
	undo_redo.commit_action()
	if not created_instances.is_empty() and editor_iface.has_method("mark_scene_as_unsaved"):
		editor_iface.call("mark_scene_as_unsaved")
	_select_nodes(editor_iface, created_instances)

	return {
		"ok": not created_instances.is_empty(),
		"packed": created_instances.size(),
		"failed": failures.size(),
		"failures": failures,
		"paths": _saved_paths_from_plans(plans),
	}


func _normalize_category_path(category_path: String) -> String:
	var normalized := category_path.strip_edges().trim_prefix("res://").trim_prefix("/").trim_suffix("/")
	if normalized.is_empty():
		return ""
	if normalized.begins_with(TERRAIN_PREFAB_ROOT.trim_prefix("res://").trim_prefix("/")):
		return "res://%s" % normalized
	return TERRAIN_PREFAB_ROOT.path_join(normalized)


func _resolve_selected_target(selected_any: Variant) -> Dictionary:
	if not (selected_any is Node3D):
		return {"ok": false, "error": "Selection must be a Node3D or MeshInstance3D."}
	var source_root: Node3D = _resolve_repack_root(selected_any as Node3D)
	var mesh_nodes := _collect_mesh_descendants(source_root)
	if source_root is MeshInstance3D:
		mesh_nodes = [source_root]
	if mesh_nodes.is_empty():
		return {"ok": false, "error": "Node `%s` does not contain a MeshInstance3D." % source_root.name}
	if mesh_nodes.size() > 1:
		return {"ok": false, "error": "Node `%s` contains multiple MeshInstance3D descendants. Select a single mesh-bearing node." % source_root.name}
	var mesh_node: MeshInstance3D = mesh_nodes[0]
	if mesh_node.mesh == null:
		return {"ok": false, "error": "Mesh node `%s` has no mesh resource." % mesh_node.name}
	if _has_disallowed_descendants(source_root, mesh_node):
		return {"ok": false, "error": "Node `%s` contains extra descendants that this first terrain packer slice will not preserve. Select a simpler wrapper or the mesh node directly." % source_root.name}
	return {
		"ok": true,
		"source_root": source_root,
		"mesh_node": mesh_node,
		"mesh": mesh_node.mesh,
	}


func _resolve_repack_root(selected_node: Node3D) -> Node3D:
	if selected_node == null:
		return null
	var structural_wrapper := _find_structural_wrapper(selected_node)
	if structural_wrapper != null:
		return structural_wrapper
	var cursor: Node = selected_node
	while cursor != null:
		if cursor is Node3D and _is_existing_terrain_prefab_root(cursor):
			return cursor as Node3D
		cursor = cursor.get_parent()
	return selected_node


func _find_structural_wrapper(selected_node: Node3D) -> Node3D:
	var cursor: Node = selected_node.get_parent()
	while cursor != null:
		if _looks_like_packed_terrain_wrapper(cursor, selected_node):
			return cursor as Node3D
		cursor = cursor.get_parent()
	return null


func _is_existing_terrain_prefab_root(node: Node) -> bool:
	if not (node is Node3D):
		return false
	if node.get_parent() == null:
		return false
	var scene_path := str(node.scene_file_path).strip_edges()
	if scene_path.is_empty():
		return false
	if not scene_path.begins_with(TERRAIN_PREFAB_ROOT):
		return false
	return true


func _looks_like_packed_terrain_wrapper(node: Node, selected_node: Node3D) -> bool:
	if not (node is StaticBody3D):
		return false
	if selected_node == null or not node.is_ancestor_of(selected_node):
		return false
	var mesh_children := 0
	for child in node.get_children():
		if child is MeshInstance3D:
			mesh_children += 1
			continue
		if child is CollisionShape3D or child is CollisionPolygon3D:
			continue
		return false
	return mesh_children == 1


func _collect_mesh_descendants(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root == null:
		return out
	for child in root.get_children():
		if child is MeshInstance3D:
			out.append(child as MeshInstance3D)
		out.append_array(_collect_mesh_descendants(child))
	return out


func _has_disallowed_descendants(source_root: Node3D, mesh_node: MeshInstance3D) -> bool:
	var allowed: Dictionary = {}
	var cursor: Node = mesh_node
	while cursor != null:
		allowed[cursor] = true
		if cursor == source_root:
			break
		cursor = cursor.get_parent()
	if cursor != source_root:
		return true
	return _scan_for_disallowed_descendants(source_root, allowed)


func _scan_for_disallowed_descendants(node: Node, allowed: Dictionary) -> bool:
	for child in node.get_children():
		if allowed.has(child):
			if _scan_for_disallowed_descendants(child, allowed):
				return true
			continue
		if child is CollisionShape3D or child is CollisionPolygon3D:
			continue
		return true
	return false


func _build_pack_plan(resolved: Dictionary, category_path: String) -> Dictionary:
	var source_root: Node3D = resolved.get("source_root", null)
	var mesh_node: MeshInstance3D = resolved.get("mesh_node", null)
	var source_mesh: Mesh = resolved.get("mesh", null)
	if source_root == null or mesh_node == null or source_mesh == null:
		return {"ok": false, "error": "Resolved selection is incomplete."}

	var mesh_name := _sanitize_file_stem(mesh_node.name)
	if mesh_name.is_empty():
		mesh_name = "terrain_prefab"
	var longest_axis := _measure_longest_axis_meters(source_root, mesh_node)
	var size_prefix := _size_prefix_for_length(longest_axis)
	var file_stem := "%s_%s" % [size_prefix, mesh_name]
	var output_dir := category_path
	var output_path := _next_output_path(output_dir, file_stem, "scn")

	var root := StaticBody3D.new()
	root.name = source_root.name
	_copy_matching_properties(source_root, root, ROOT_COPY_PROPERTIES)
	if source_root is CollisionObject3D:
		_copy_matching_properties(source_root, root, COLLISION_COPY_PROPERTIES)
	_copy_groups(source_root, root)
	_copy_metadata(source_root, root)

	var child := MeshInstance3D.new()
	child.name = _packed_mesh_child_name(source_root, mesh_node, source_mesh)
	child.mesh = source_mesh
	child.transform = source_root.global_transform.affine_inverse() * mesh_node.global_transform
	_copy_matching_properties(mesh_node, child, MESH_COPY_PROPERTIES)
	_copy_surface_overrides(mesh_node, source_mesh, child)
	_copy_groups(mesh_node, child)
	_copy_metadata(mesh_node, child)
	root.add_child(child)
	child.owner = root

	var packed_scene := PackedScene.new()
	var pack_error := packed_scene.pack(root)
	root.free()
	if pack_error != OK:
		return {"ok": false, "error": "Failed to pack terrain prefab scene for `%s`: %s" % [mesh_node.name, error_string(pack_error)]}

	return {
		"ok": true,
		"source_root": source_root,
		"mesh_node": mesh_node,
		"output_dir": output_dir,
		"output_path": output_path,
		"packed_scene": packed_scene,
		"size_prefix": size_prefix,
		"longest_axis_m": longest_axis,
	}


func _packed_mesh_child_name(source_root: Node3D, mesh_node: MeshInstance3D, source_mesh: Mesh) -> String:
	var preferred := mesh_node.name.strip_edges()
	if preferred.is_empty():
		preferred = "Mesh"
	if source_root != null and preferred != source_root.name:
		return preferred
	var resource_name := ""
	if source_mesh != null:
		resource_name = source_mesh.resource_name.strip_edges()
		if resource_name.is_empty():
			resource_name = source_mesh.resource_path.get_file().get_basename().strip_edges()
	if not resource_name.is_empty() and (source_root == null or resource_name != source_root.name):
		return resource_name
	return "%s_mesh" % preferred


func _measure_longest_axis_meters(source_root: Node3D, mesh_node: MeshInstance3D) -> float:
	var collision_bounds := _combined_collision_aabb(source_root)
	if _aabb_has_volume(collision_bounds):
		return maxf(collision_bounds.size.x, maxf(collision_bounds.size.y, collision_bounds.size.z))
	var mesh_bounds := _mesh_world_aabb(mesh_node)
	if _aabb_has_volume(mesh_bounds):
		return maxf(mesh_bounds.size.x, maxf(mesh_bounds.size.y, mesh_bounds.size.z))
	return 0.0


func _combined_collision_aabb(source_root: Node3D) -> AABB:
	var found := false
	var combined := AABB()
	for node_any in source_root.find_children("*", "CollisionShape3D", true, false):
		var collision_shape: CollisionShape3D = node_any as CollisionShape3D
		if collision_shape == null or collision_shape.shape == null:
			continue
		var debug_mesh: Mesh = collision_shape.shape.get_debug_mesh()
		if debug_mesh == null:
			continue
		var world_box := _transform_aabb(debug_mesh.get_aabb(), collision_shape.global_transform)
		if not found:
			combined = world_box
			found = true
		else:
			combined = combined.merge(world_box)
	return combined if found else AABB()


func _mesh_world_aabb(mesh_node: MeshInstance3D) -> AABB:
	if mesh_node == null or mesh_node.mesh == null:
		return AABB()
	return _transform_aabb(mesh_node.mesh.get_aabb(), mesh_node.global_transform)


func _transform_aabb(local_aabb: AABB, xf: Transform3D) -> AABB:
	var corners := [
		local_aabb.position,
		local_aabb.position + Vector3(local_aabb.size.x, 0.0, 0.0),
		local_aabb.position + Vector3(0.0, local_aabb.size.y, 0.0),
		local_aabb.position + Vector3(0.0, 0.0, local_aabb.size.z),
		local_aabb.position + Vector3(local_aabb.size.x, local_aabb.size.y, 0.0),
		local_aabb.position + Vector3(local_aabb.size.x, 0.0, local_aabb.size.z),
		local_aabb.position + Vector3(0.0, local_aabb.size.y, local_aabb.size.z),
		local_aabb.position + local_aabb.size,
	]
	var first_corner: Vector3 = xf * corners[0]
	var min_point := first_corner
	var max_point := first_corner
	for i in range(1, corners.size()):
		var world_point: Vector3 = xf * corners[i]
		min_point = min_point.min(world_point)
		max_point = max_point.max(world_point)
	return AABB(min_point, max_point - min_point)


func _aabb_has_volume(box: AABB) -> bool:
	return box.size.x > 0.0 or box.size.y > 0.0 or box.size.z > 0.0


func _size_prefix_for_length(longest_axis_m: float) -> String:
	if longest_axis_m < 3.0:
		return SIZE_PREFIX_SMALL
	if longest_axis_m < 10.0:
		return SIZE_PREFIX_MEDIUM
	if longest_axis_m < 25.0:
		return SIZE_PREFIX_LARGE
	return SIZE_PREFIX_HUGE


func _sanitize_file_stem(name: String) -> String:
	var trimmed := name.strip_edges()
	if trimmed.is_empty():
		return ""
	var out := ""
	for i in range(trimmed.length()):
		var ch := trimmed.substr(i, 1)
		var code := ch.unicode_at(0)
		var is_alpha := (code >= 65 and code <= 90) or (code >= 97 and code <= 122)
		var is_digit := code >= 48 and code <= 57
		if is_alpha or is_digit:
			out += ch
		elif ch == "_" or ch == "-":
			out += ch
		else:
			out += "_"
	while out.find("__") != -1:
		out = out.replace("__", "_")
	return out.strip_edges().trim_prefix("_").trim_suffix("_").to_lower()


func _next_output_path(output_dir: String, file_stem: String, extension: String) -> String:
	var candidate := output_dir.path_join("%s.%s" % [file_stem, extension])
	if not FileAccess.file_exists(candidate) and not ResourceLoader.exists(candidate):
		return candidate
	var suffix := 1
	while true:
		candidate = output_dir.path_join("%s_%03d.%s" % [file_stem, suffix, extension])
		if not FileAccess.file_exists(candidate) and not ResourceLoader.exists(candidate):
			return candidate
		suffix += 1
	return candidate


func _ensure_directory(res_dir: String) -> String:
	if res_dir.is_empty():
		return "Output directory is empty."
	var absolute_dir := ProjectSettings.globalize_path(res_dir)
	var make_error := DirAccess.make_dir_recursive_absolute(absolute_dir)
	if make_error != OK and not DirAccess.dir_exists_absolute(absolute_dir):
		return "Failed to create output directory %s: %s" % [res_dir, error_string(make_error)]
	return ""


func _copy_matching_properties(source: Object, target: Object, property_names: Array) -> void:
	var target_properties := _property_name_set(target)
	for property_name_any in property_names:
		var property_name := str(property_name_any)
		if not target_properties.has(property_name):
			continue
		target.set(property_name, source.get(property_name))


func _property_name_set(object: Object) -> Dictionary:
	var names: Dictionary = {}
	if object == null:
		return names
	for property_info_any in object.get_property_list():
		if not (property_info_any is Dictionary):
			continue
		var property_info: Dictionary = property_info_any
		var property_name := StringName(property_info.get("name", ""))
		if property_name.is_empty():
			continue
		names[String(property_name)] = true
	return names


func _copy_surface_overrides(source: MeshInstance3D, mesh: Mesh, target: MeshInstance3D) -> void:
	if source == null or mesh == null or target == null:
		return
	for surface_index in range(mesh.get_surface_count()):
		var override_material := source.get_surface_override_material(surface_index)
		if override_material != null:
			target.set_surface_override_material(surface_index, override_material)


func _copy_groups(source: Node, target: Node) -> void:
	if source == null or target == null:
		return
	for group_name in source.get_groups():
		target.add_to_group(StringName(group_name), true)


func _copy_metadata(source: Object, target: Object) -> void:
	if source == null or target == null:
		return
	for meta_name in source.get_meta_list():
		target.set_meta(meta_name, source.get_meta(meta_name))


func _add_replace_operation(undo_redo: EditorUndoRedoManager, source: Node3D, replacement: Node3D) -> void:
	var parent := source.get_parent()
	if parent == null:
		return
	var index := source.get_index()
	var owner := source.owner
	var temporary_name := StringName("%s_prefab_pending" % source.name)
	replacement.name = temporary_name

	undo_redo.add_do_method(parent, "add_child", replacement)
	undo_redo.add_do_method(parent, "move_child", replacement, index)
	undo_redo.add_do_method(self, "_assign_owner_recursive", replacement, owner)
	undo_redo.add_do_method(parent, "remove_child", source)
	undo_redo.add_do_property(replacement, "name", source.name)

	undo_redo.add_undo_property(replacement, "name", temporary_name)
	undo_redo.add_undo_method(parent, "add_child", source)
	undo_redo.add_undo_method(parent, "move_child", source, index)
	undo_redo.add_undo_method(self, "_assign_owner_recursive", source, owner)
	undo_redo.add_undo_method(parent, "remove_child", replacement)


func _assign_owner_recursive(node: Node, owner: Node) -> void:
	if node == null:
		return
	node.owner = owner
	for child in node.get_children():
		_assign_owner_recursive(child, owner)


func _select_nodes(editor_iface: EditorInterface, nodes: Array[Node3D]) -> void:
	if editor_iface == null:
		return
	var selection := editor_iface.get_selection()
	if selection == null:
		return
	selection.clear()
	for node in nodes:
		if node != null and is_instance_valid(node):
			selection.add_node(node)


func _saved_paths_from_plans(plans: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for plan_any in plans:
		if not (plan_any is Dictionary):
			continue
		var plan: Dictionary = plan_any
		var output_path := str(plan.get("output_path", "")).strip_edges()
		if not output_path.is_empty():
			out.append(output_path)
	return out
