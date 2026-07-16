@tool
extends SceneTree

const EXTRACTED_PREFIX := "res://assets/materials/extracted"


func _initialize() -> void:
	var args := OS.get_cmdline_args()
	var scene_paths: Array[String] = []
	var apply_changes := false
	var verbose := false
	var force_save := false
	for arg in args:
		if arg == "--apply":
			apply_changes = true
		elif arg == "--verbose":
			verbose = true
		elif arg == "--force-save":
			force_save = true
		elif _is_scene_path_arg(arg):
			scene_paths.append(arg)

	if scene_paths.is_empty():
		var env_scene_list := OS.get_environment("DENSETSU_SCENE_LIST")
		if not env_scene_list.is_empty():
			for item in env_scene_list.split(";", false):
				if _is_scene_path_arg(item):
					scene_paths.append(item)

	if OS.get_environment("DENSETSU_APPLY") == "1":
		apply_changes = true
	if OS.get_environment("DENSETSU_VERBOSE") == "1":
		verbose = true
	if OS.get_environment("DENSETSU_FORCE_SAVE") == "1":
		force_save = true

	if scene_paths.is_empty():
		push_error("No scene paths provided.")
		quit(1)
		return

	var had_failures := false
	for scene_path in scene_paths:
		var result := _process_scene(scene_path, apply_changes, verbose, force_save)
		if not result.success:
			had_failures = true

	quit(1 if had_failures else 0)


func _process_scene(scene_path: String, apply_changes: bool, verbose: bool, force_save: bool) -> Dictionary:
	var packed_scene: PackedScene = ResourceLoader.load(scene_path, "PackedScene") as PackedScene
	if packed_scene == null:
		push_error("Failed to load scene: %s" % scene_path)
		return {"success": false}

	var root: Node = packed_scene.instantiate()
	if root == null:
		push_error("Failed to instantiate scene: %s" % scene_path)
		return {"success": false}

	var counters := {
		"material_override": 0,
		"material_overlay": 0,
		"surface_override": 0,
		"mesh_surface_local": 0,
		"nodes_touched": 0,
	}
	_repair_node_recursive(root, counters, verbose)

	var total_changes := int(counters.material_override) + int(counters.material_overlay) + int(counters.surface_override) + int(counters.mesh_surface_local)
	print("%s :: changes=%d nodes=%d override=%d overlay=%d surface_override=%d local_mesh_surface=%d apply=%s" % [
		scene_path,
		total_changes,
		int(counters.nodes_touched),
		int(counters.material_override),
		int(counters.material_overlay),
		int(counters.surface_override),
		int(counters.mesh_surface_local),
		str(apply_changes),
	])

	if total_changes == 0:
		if not (apply_changes and force_save):
			root.queue_free()
			return {"success": true, "changed": false}

	if not apply_changes:
		root.queue_free()
		return {"success": true, "changed": true}

	var replacement := PackedScene.new()
	var pack_error := replacement.pack(root)
	if pack_error != OK:
		push_error("Failed to pack repaired scene %s: %s" % [scene_path, error_string(pack_error)])
		root.queue_free()
		return {"success": false}

	var save_error := ResourceSaver.save(replacement, scene_path)
	root.queue_free()
	if save_error != OK:
		push_error("Failed to save repaired scene %s: %s" % [scene_path, error_string(save_error)])
		return {"success": false}

	return {"success": true, "changed": true}


func _repair_node_recursive(node: Node, counters: Dictionary, verbose: bool) -> void:
	var touched := false
	var node_label := _describe_node(node)
	if node is GeometryInstance3D:
		var geometry := node as GeometryInstance3D
		if _is_extracted_material(geometry.material_override):
			if verbose:
				print("clear material_override :: %s" % node_label)
			geometry.material_override = null
			counters.material_override += 1
			touched = true
		if _is_extracted_material(geometry.material_overlay):
			if verbose:
				print("clear material_overlay :: %s" % node_label)
			geometry.material_overlay = null
			counters.material_overlay += 1
			touched = true

	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		var mesh := mesh_instance.mesh
		if mesh != null:
			var surface_count := mesh.get_surface_count()
			for surface_index in range(surface_count):
				var override_material := mesh_instance.get_surface_override_material(surface_index)
				if _is_extracted_material(override_material):
					if verbose:
						print("clear surface override :: %s :: surface=%d" % [node_label, surface_index])
					mesh_instance.set_surface_override_material(surface_index, null)
					counters.surface_override += 1
					touched = true
				if _is_local_scene_mesh(mesh) and _is_extracted_material(mesh.surface_get_material(surface_index)):
					if verbose:
						print("clear local mesh surface material :: %s :: surface=%d" % [node_label, surface_index])
					mesh.surface_set_material(surface_index, null)
					counters.mesh_surface_local += 1
					touched = true

	if touched:
		counters.nodes_touched += 1

	for child in node.get_children():
		_repair_node_recursive(child, counters, verbose)


func _is_extracted_material(material: Material) -> bool:
	if material == null:
		return false
	var path := material.resource_path
	return path.begins_with(EXTRACTED_PREFIX)


func _is_local_scene_mesh(mesh: Mesh) -> bool:
	if mesh == null:
		return false
	return mesh.resource_path.is_empty() or mesh.resource_path.begins_with("local://")


func _describe_node(node: Node) -> String:
	if node == null:
		return "<null>"
	if node.is_inside_tree():
		return str(node.get_path())
	return node.name


func _is_scene_path_arg(arg: String) -> bool:
	if not arg.begins_with("res://"):
		return false
	return arg.ends_with(".scn") or arg.ends_with(".tscn")
