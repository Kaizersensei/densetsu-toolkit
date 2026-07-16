@tool
extends SceneTree

const DEFAULT_PROJECTION_MODE: int = 2

var _visited: Dictionary = {}
var _rewritten_materials: int = 0
var _rewritten_contexts: PackedStringArray = PackedStringArray()


func _init() -> void:
	var cfg: Dictionary = _parse_args(OS.get_cmdline_user_args())
	var code: int = _run(cfg)
	quit(code)


func _parse_args(args: PackedStringArray) -> Dictionary:
	var scene_path: String = ""
	var old_shader_path: String = ""
	var new_shader_path: String = ""
	var output_scene_path: String = ""
	var projection_mode: int = DEFAULT_PROJECTION_MODE
	var allow_inplace: bool = false

	for arg: String in args:
		if arg.begins_with("--scene="):
			scene_path = arg.substr("--scene=".length()).strip_edges()
			continue
		if arg.begins_with("--old-shader="):
			old_shader_path = arg.substr("--old-shader=".length()).strip_edges()
			continue
		if arg.begins_with("--new-shader="):
			new_shader_path = arg.substr("--new-shader=".length()).strip_edges()
			continue
		if arg.begins_with("--output-scene="):
			output_scene_path = arg.substr("--output-scene=".length()).strip_edges()
			continue
		if arg.begins_with("--projection-mode="):
			projection_mode = int(arg.substr("--projection-mode=".length()).strip_edges())
			continue
		if arg == "--allow-inplace":
			allow_inplace = true
			continue

	return {
		"scene_path": scene_path,
		"old_shader_path": old_shader_path,
		"new_shader_path": new_shader_path,
		"output_scene_path": output_scene_path,
		"projection_mode": projection_mode,
		"allow_inplace": allow_inplace,
	}


func _run(cfg: Dictionary) -> int:
	var scene_path: String = str(cfg.get("scene_path", ""))
	var old_shader_path: String = str(cfg.get("old_shader_path", ""))
	var new_shader_path: String = str(cfg.get("new_shader_path", ""))
	var output_scene_path: String = str(cfg.get("output_scene_path", ""))
	var projection_mode: int = int(cfg.get("projection_mode", DEFAULT_PROJECTION_MODE))
	var allow_inplace: bool = bool(cfg.get("allow_inplace", false))

	if scene_path.is_empty() or old_shader_path.is_empty() or new_shader_path.is_empty():
		push_error("RepairSceneShaderReferences: --scene, --old-shader, and --new-shader are required.")
		return 1
	if not FileAccess.file_exists(scene_path):
		push_error("RepairSceneShaderReferences: scene not found: %s" % scene_path)
		return 1
	if not ResourceLoader.exists(new_shader_path):
		push_error("RepairSceneShaderReferences: new shader not loadable: %s" % new_shader_path)
		return 1

	if output_scene_path.is_empty():
		output_scene_path = "res://out/%s_shader_repaired.tscn" % scene_path.get_file().get_basename()
	if output_scene_path == scene_path and not allow_inplace:
		push_error("RepairSceneShaderReferences: refusing in-place overwrite without --allow-inplace.")
		return 1

	var packed: PackedScene = ResourceLoader.load(scene_path) as PackedScene
	if packed == null:
		push_error("RepairSceneShaderReferences: failed to load scene: %s" % scene_path)
		return 2

	var new_shader: Shader = ResourceLoader.load(new_shader_path) as Shader
	if new_shader == null:
		push_error("RepairSceneShaderReferences: failed to load shader: %s" % new_shader_path)
		return 2

	var root: Node = packed.instantiate(PackedScene.GEN_EDIT_STATE_DISABLED)
	if root == null:
		push_error("RepairSceneShaderReferences: failed to instantiate scene: %s" % scene_path)
		return 2

	_walk_object(root, old_shader_path, new_shader, projection_mode, root.name)

	var repaired: PackedScene = PackedScene.new()
	var pack_error: Error = repaired.pack(root)
	if pack_error != OK:
		push_error("RepairSceneShaderReferences: pack failed: %s" % error_string(pack_error))
		return 3

	var save_error: Error = ResourceSaver.save(repaired, output_scene_path)
	if save_error != OK:
		push_error("RepairSceneShaderReferences: save failed: %s -> %s" % [output_scene_path, error_string(save_error)])
		return 4

	root.free()
	root = null
	packed = null
	repaired = null
	new_shader = null

	print("RepairSceneShaderReferences: scene=%s rewritten_materials=%d output=%s" % [
		scene_path,
		_rewritten_materials,
		output_scene_path,
	])
	for context: String in _rewritten_contexts:
		print("  rewritten :: %s" % context)
	return 0


func _walk_object(obj: Object, old_shader_path: String, new_shader: Shader, projection_mode: int, context: String) -> void:
	if obj == null:
		return
	var id: int = obj.get_instance_id()
	if _visited.has(id):
		return
	_visited[id] = true

	if obj is ShaderMaterial:
		_rewrite_shader_material(obj as ShaderMaterial, old_shader_path, new_shader, projection_mode, context)

	if obj is MeshInstance3D:
		var mesh_instance: MeshInstance3D = obj as MeshInstance3D
		if mesh_instance.mesh != null:
			_walk_mesh_materials(mesh_instance.mesh, old_shader_path, new_shader, projection_mode, "%s.mesh" % context)

	if obj is Node:
		var node_obj: Node = obj as Node
		for child: Node in node_obj.get_children():
			_walk_object(child, old_shader_path, new_shader, projection_mode, "%s/%s" % [context, child.name])

	for prop_info: Dictionary in obj.get_property_list():
		var usage: int = int(prop_info.get("usage", 0))
		if usage & PROPERTY_USAGE_STORAGE == 0:
			continue
		var prop_name: String = str(prop_info.get("name", ""))
		if prop_name.is_empty():
			continue
		if prop_name == "script":
			continue
		if obj is MeshInstance3D and prop_name == "mesh":
			continue
		var value: Variant = obj.get(prop_name)
		_walk_variant(value, old_shader_path, new_shader, projection_mode, "%s.%s" % [context, prop_name])


func _walk_variant(value: Variant, old_shader_path: String, new_shader: Shader, projection_mode: int, context: String) -> void:
	if value is Object:
		_walk_object(value as Object, old_shader_path, new_shader, projection_mode, context)
		return
	if value is Array:
		var arr: Array = value
		for i: int in range(arr.size()):
			_walk_variant(arr[i], old_shader_path, new_shader, projection_mode, "%s[%d]" % [context, i])
		return
	if value is Dictionary:
		var dict: Dictionary = value
		for key: Variant in dict.keys():
			_walk_variant(dict[key], old_shader_path, new_shader, projection_mode, "%s[%s]" % [context, str(key)])


func _walk_mesh_materials(mesh: Mesh, old_shader_path: String, new_shader: Shader, projection_mode: int, context: String) -> void:
	for surface_index: int in range(mesh.get_surface_count()):
		var material: Material = mesh.surface_get_material(surface_index)
		if material == null:
			continue
		_walk_variant(material, old_shader_path, new_shader, projection_mode, "%s.surface[%d]" % [context, surface_index])


func _rewrite_shader_material(material: ShaderMaterial, old_shader_path: String, new_shader: Shader, projection_mode: int, context: String) -> void:
	var shader: Shader = material.shader
	if shader == null:
		return
	if shader.resource_path != old_shader_path:
		return

	material.shader = new_shader
	material.set_shader_parameter("projection_mode", projection_mode)
	_rewritten_materials += 1
	if not _rewritten_contexts.has(context):
		_rewritten_contexts.append(context)
