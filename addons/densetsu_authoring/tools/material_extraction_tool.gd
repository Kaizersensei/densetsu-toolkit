@tool
extends RefCounted

const ProjectRootsScript := preload("res://addons/densetsu_authoring/core/authoring_project_roots.gd")
const MaterialProfileRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/material_profile_repository.gd")


func extract_materials_from_scene_roots(
	scene_roots: Array = ProjectRootsScript.SCENE_SOURCE_ROOTS,
	output_root: String = ProjectRootsScript.DESIGNATED_MATERIAL_ROOT,
	database_service: RefCounted = null,
	sync_to_database: bool = false
) -> Dictionary:
	var state := create_extraction_job(scene_roots, output_root, database_service, sync_to_database)
	while bool(state.get("has_more", false)):
		process_extraction_job_step(state)
	finish_extraction_job(state)
	return state.get("report", {})


func create_extraction_job(
	scene_roots: Array = ProjectRootsScript.SCENE_SOURCE_ROOTS,
	output_root: String = ProjectRootsScript.DESIGNATED_MATERIAL_ROOT,
	database_service: RefCounted = null,
	sync_to_database: bool = false
) -> Dictionary:
	var report := {
		"ok": true,
		"error": "",
		"processed_scene_count": 0,
		"updated_scene_count": 0,
		"saved_material_count": 0,
		"reused_existing_count": 0,
		"failed_scene_count": 0,
		"failed_material_count": 0,
		"scene_paths": PackedStringArray(),
		"material_paths": PackedStringArray(),
		"failures": PackedStringArray(),
	}
	return {
		"output_root": output_root,
		"saved_by_key": {},
		"saved_paths": {},
		"report": report,
		"scene_roots": scene_roots,
		"database_service": database_service,
		"sync_to_database": sync_to_database,
		"scene_files": _collect_scene_files(scene_roots),
		"scene_index": 0,
		"has_more": true,
		"db_sync_done": false,
	}


func process_extraction_job_step(state: Dictionary) -> Dictionary:
	if not bool(state.get("has_more", false)):
		return state
	var scene_files: PackedStringArray = state.get("scene_files", PackedStringArray())
	var scene_index := int(state.get("scene_index", 0))
	if scene_index >= scene_files.size():
		state["has_more"] = false
		return state
	_process_scene(scene_files[scene_index], state)
	state["scene_index"] = scene_index + 1
	if int(state.get("scene_index", 0)) >= scene_files.size():
		state["has_more"] = false
	return state


func finish_extraction_job(state: Dictionary) -> Dictionary:
	if bool(state.get("db_sync_done", false)):
		return state.get("report", {})
	var database_service: RefCounted = state.get("database_service", null)
	var sync_to_database := bool(state.get("sync_to_database", false))
	var report: Dictionary = state.get("report", {})
	if database_service != null and sync_to_database:
		var repo := MaterialProfileRepositoryScript.new(database_service)
		var sync_report: Dictionary = repo.call("sync_project_material_profiles", ProjectRootsScript.MATERIAL_SCAN_ROOTS)
		report["db_sync_ok"] = bool(sync_report.get("ok", false))
		report["db_sync_report"] = sync_report
		if not bool(sync_report.get("ok", false)) and bool(report.get("ok", true)):
			report["ok"] = false
			report["error"] = String(sync_report.get("error", "Material DB sync failed."))
	else:
		report["db_sync_ok"] = false
	state["db_sync_done"] = true
	return report


func _collect_scene_files(root_paths: Array) -> PackedStringArray:
	var output := PackedStringArray()
	var seen := {}
	for root_path in root_paths:
		_collect_scene_files_recursive(root_path, output, seen)
	output.sort()
	return output


func _collect_scene_files_recursive(path: String, output: PackedStringArray, seen: Dictionary) -> void:
	if seen.has(path):
		return
	seen[path] = true
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.begins_with("."):
			name = dir.get_next()
			continue
		var child_path := path.path_join(name)
		if dir.current_is_dir():
			_collect_scene_files_recursive(child_path, output, seen)
		elif name.ends_with(".tscn") or name.ends_with(".scn"):
			output.append(child_path)
		name = dir.get_next()
	dir.list_dir_end()


func _process_scene(scene_path: String, state: Dictionary) -> void:
	var report: Dictionary = state.get("report", {})
	report["processed_scene_count"] = int(report.get("processed_scene_count", 0)) + 1
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		_register_failure(report, "Failed to load PackedScene: %s" % scene_path, true, false)
		return
	var root := packed.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	if root == null:
		_register_failure(report, "Failed to instantiate PackedScene: %s" % scene_path, true, false)
		return
	_extract_node_materials(root, root, scene_path, String(state.get("output_root", ProjectRootsScript.DESIGNATED_MATERIAL_ROOT)), state)


func _extract_node_materials(scene_root: Node, node: Node, scene_path: String, output_root: String, state: Dictionary) -> bool:
	var found_any := false
	if node is GeometryInstance3D:
		var geometry_node := node as GeometryInstance3D
		found_any = _externalize_material(geometry_node.material_override, scene_root, node, scene_path, output_root, "material_override", state) or found_any
		found_any = _externalize_material(geometry_node.material_overlay, scene_root, node, scene_path, output_root, "material_overlay", state) or found_any
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		var has_global_override := mesh_node.material_override != null
		if mesh_node.mesh != null:
			for surface_index in range(mesh_node.mesh.get_surface_count()):
				var override_material := mesh_node.get_surface_override_material(surface_index)
				if override_material != null:
					found_any = _externalize_material(override_material, scene_root, node, scene_path, output_root, "surface_override_%d" % surface_index, state) or found_any
					continue
				if has_global_override:
					continue
				var surface_material := mesh_node.mesh.surface_get_material(surface_index)
				found_any = _externalize_material(surface_material, scene_root, node, scene_path, output_root, "mesh_surface_%d" % surface_index, state) or found_any
	if node is CSGShape3D:
		var material_any: Variant = node.get("material")
		if material_any is Material:
			found_any = _externalize_material(material_any as Material, scene_root, node, scene_path, output_root, "csg_material", state) or found_any
	for child_any in node.get_children():
		if child_any is Node and _extract_node_materials(scene_root, child_any as Node, scene_path, output_root, state):
			found_any = true
	return found_any


func _externalize_material(
	material: Material,
	scene_root: Node,
	node: Node,
	scene_path: String,
	output_root: String,
	slot_label: String,
	state: Dictionary
) -> bool:
	if material == null:
		return false
	var resource_path := String(material.resource_path).strip_edges()
	if resource_path.begins_with("res://assets/materials/"):
		var report: Dictionary = state.get("report", {})
		report["reused_existing_count"] = int(report.get("reused_existing_count", 0)) + 1
		return true
	var material_key := _material_cache_key(material, scene_root, node, scene_path, slot_label)
	var saved_by_key: Dictionary = state.get("saved_by_key", {})
	if saved_by_key.has(material_key):
		return true
	var target_path := _build_material_output_path(material, scene_root, node, scene_path, output_root, slot_label, state)
	var dir_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target_path.get_base_dir()))
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		_register_failure(state.get("report", {}), "Failed to create material directory: %s (err=%d)" % [target_path.get_base_dir(), dir_error], false, true)
		return false
	var extracted := material.duplicate(true) as Material
	if extracted == null:
		_register_failure(state.get("report", {}), "Failed to duplicate material for extraction: %s :: %s" % [scene_path, slot_label], false, true)
		return false
	extracted.resource_local_to_scene = false
	extracted.take_over_path(target_path)
	var save_error := ResourceSaver.save(extracted, target_path)
	if save_error != OK:
		_register_failure(state.get("report", {}), "Failed to save extracted material: %s (err=%d)" % [target_path, save_error], false, true)
		return false
	saved_by_key[material_key] = target_path
	state["saved_by_key"] = saved_by_key
	var report: Dictionary = state.get("report", {})
	report["saved_material_count"] = int(report.get("saved_material_count", 0)) + 1
	var material_paths: PackedStringArray = report.get("material_paths", PackedStringArray())
	material_paths.append(target_path)
	report["material_paths"] = material_paths
	return true


func _material_cache_key(material: Material, _scene_root: Node, _node: Node, _scene_path: String, _slot_label: String) -> String:
	var resource_path := String(material.resource_path).strip_edges()
	if not resource_path.is_empty():
		return "path:%s" % resource_path
	return "builtin:%s" % _build_resource_signature(material)


func _build_material_output_dir(output_root: String, scene_root: Node, node: Node, scene_path: String) -> String:
	var scene_name := _sanitize_fs_segment(scene_path.get_file().get_basename())
	var top_owner_name := _sanitize_fs_segment(_resolve_top_owner_name(scene_root, node))
	return output_root.path_join(scene_name).path_join(top_owner_name).path_join("materials")


func _build_material_output_path(
	material: Material,
	scene_root: Node,
	node: Node,
	scene_path: String,
	output_root: String,
	slot_label: String,
	state: Dictionary
) -> String:
	var scene_output_dir := _build_material_output_dir(output_root, scene_root, node, scene_path)
	var base_name := ""
	var resource_path := String(material.resource_path).strip_edges()
	if not resource_path.is_empty():
		base_name = _sanitize_fs_segment(resource_path.get_file().get_basename())
	else:
		var top_owner_name := _sanitize_fs_segment(_resolve_top_owner_name(scene_root, node))
		var leaf_node_name := _sanitize_fs_segment(node.name if node != null else top_owner_name)
		if leaf_node_name == top_owner_name:
			base_name = _sanitize_fs_segment("%s %s" % [top_owner_name, slot_label])
		else:
			base_name = _sanitize_fs_segment("%s %s %s" % [top_owner_name, leaf_node_name, slot_label])
	if base_name.is_empty():
		base_name = "material"
	var candidate := scene_output_dir.path_join("%s.tres" % base_name)
	var saved_paths: Dictionary = state.get("saved_paths", {})
	var suffix := 2
	while (FileAccess.file_exists(candidate) and not saved_paths.has(candidate)) or saved_paths.has(candidate):
		candidate = scene_output_dir.path_join("%s_%d.tres" % [base_name, suffix])
		suffix += 1
	saved_paths[candidate] = true
	state["saved_paths"] = saved_paths
	return candidate


func _resolve_top_owner_name(scene_root: Node, node: Node) -> String:
	if node == null:
		return scene_root.name if scene_root != null else "scene"
	if scene_root == null or node == scene_root:
		return node.name
	var relative_path := String(scene_root.get_path_to(node)).strip_edges()
	if relative_path.is_empty() or relative_path == ".":
		return scene_root.name
	var path_parts := relative_path.split("/", false)
	if path_parts.is_empty():
		return scene_root.name
	return String(path_parts[0])


func _sanitize_fs_segment(value: String) -> String:
	var output := value.strip_edges()
	for token in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|"]:
		output = output.replace(token, "_")
	while output.contains("  "):
		output = output.replace("  ", " ")
	while output.contains("__"):
		output = output.replace("__", "_")
	output = output.trim_prefix(".").trim_suffix(".")
	output = output.trim_prefix(" ").trim_suffix(" ")
	if output.is_empty():
		return "material"
	return output


func _build_resource_signature(resource: Resource) -> String:
	return var_to_str(_canonicalize_resource(resource, {}))


func _canonicalize_resource(resource: Resource, seen: Dictionary) -> Dictionary:
	if resource == null:
		return {"resource": "<null>"}
	var resource_path := String(resource.resource_path).strip_edges()
	if not resource_path.is_empty():
		return {"resource_path": resource_path}
	var instance_id := resource.get_instance_id()
	if seen.has(instance_id):
		return {"resource_ref": instance_id}
	seen[instance_id] = true
	var property_names: Array[String] = []
	for property_any in resource.get_property_list():
		if not (property_any is Dictionary):
			continue
		var property_info := property_any as Dictionary
		var usage := int(property_info.get("usage", 0))
		if (usage & PROPERTY_USAGE_STORAGE) == 0:
			continue
		var property_name := String(property_info.get("name", ""))
		if property_name in ["resource_path", "resource_local_to_scene", "resource_name"]:
			continue
		property_names.append(property_name)
	property_names.sort()
	var properties := {}
	for property_name in property_names:
		properties[property_name] = _canonicalize_variant(resource.get(property_name), seen)
	return {
		"resource_class": resource.get_class(),
		"properties": properties,
	}


func _canonicalize_variant(value: Variant, seen: Dictionary) -> Variant:
	match typeof(value):
		TYPE_OBJECT:
			if value is Resource:
				return _canonicalize_resource(value as Resource, seen)
			return str(value)
		TYPE_ARRAY:
			var output: Array = []
			for item in value as Array:
				output.append(_canonicalize_variant(item, seen))
			return output
		TYPE_DICTIONARY:
			var dict_value := value as Dictionary
			var sorted_keys: Array = dict_value.keys()
			sorted_keys.sort()
			var output := {}
			for key in sorted_keys:
				output[str(key)] = _canonicalize_variant(dict_value[key], seen)
			return output
		_:
			return value


func _register_failure(report: Dictionary, message: String, scene_failure: bool, material_failure: bool) -> void:
	report["ok"] = false
	if String(report.get("error", "")).is_empty():
		report["error"] = message
	var failures: PackedStringArray = report.get("failures", PackedStringArray())
	failures.append(message)
	report["failures"] = failures
	if scene_failure:
		report["failed_scene_count"] = int(report.get("failed_scene_count", 0)) + 1
	if material_failure:
		report["failed_material_count"] = int(report.get("failed_material_count", 0)) + 1
