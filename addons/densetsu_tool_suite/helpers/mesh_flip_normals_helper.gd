@tool
extends RefCounted

const SKIP_EXTS := ["import", "uid"]


func flip_normals_for_selected_models(paths: PackedStringArray, editor_iface: EditorInterface = null) -> Dictionary:
	var files: PackedStringArray = _expand_paths(paths)
	var written_paths: PackedStringArray = PackedStringArray()
	var skipped_paths: PackedStringArray = PackedStringArray()
	var failed_paths: PackedStringArray = PackedStringArray()
	var details: PackedStringArray = PackedStringArray()

	for path_text: String in files:
		var ext: String = path_text.get_extension().to_lower()
		if SKIP_EXTS.has(ext):
			continue
		var resource: Resource = ResourceLoader.load(path_text)
		if resource == null:
			failed_paths.append(path_text)
			details.append("%s :: failed to load resource" % path_text)
			continue
		if resource is Mesh:
			var mesh_result: Dictionary = _flip_mesh_resource_to_copy(resource as Mesh, path_text)
			if bool(mesh_result.get("ok", false)):
				var output_path: String = str(mesh_result.get("output_path", ""))
				if not output_path.is_empty():
					written_paths.append(output_path)
					_refresh_path(output_path, editor_iface)
				details.append("%s :: mesh -> %s" % [path_text, output_path])
			else:
				failed_paths.append(path_text)
				details.append("%s :: %s" % [path_text, str(mesh_result.get("error", "mesh flip failed"))])
			continue
		if resource is PackedScene:
			var scene_result: Dictionary = _flip_scene_resource_to_copy(resource as PackedScene, path_text)
			if bool(scene_result.get("ok", false)):
				var output_scene_path: String = str(scene_result.get("output_path", ""))
				if not output_scene_path.is_empty():
					written_paths.append(output_scene_path)
					_refresh_path(output_scene_path, editor_iface)
				details.append("%s :: scene -> %s" % [path_text, output_scene_path])
			else:
				failed_paths.append(path_text)
				details.append("%s :: %s" % [path_text, str(scene_result.get("error", "scene flip failed"))])
			continue
		skipped_paths.append(path_text)
		details.append("%s :: unsupported resource type %s" % [path_text, resource.get_class()])

	return {
		"ok": failed_paths.is_empty() and not written_paths.is_empty(),
		"written_count": written_paths.size(),
		"skipped_count": skipped_paths.size(),
		"failed_count": failed_paths.size(),
		"written_paths": written_paths,
		"skipped_paths": skipped_paths,
		"failed_paths": failed_paths,
		"details": details,
	}


func _flip_mesh_resource_to_copy(mesh: Mesh, source_path: String) -> Dictionary:
	var flipped_mesh: Mesh = _build_flipped_mesh(mesh)
	if flipped_mesh == null:
		return {"ok": false, "error": "mesh could not be flipped"}
	var output_path: String = source_path.get_base_dir().path_join(source_path.get_file().get_basename() + "_flipped_normals.tres")
	_ensure_output_dir(output_path)
	var save_err: int = ResourceSaver.save(flipped_mesh, output_path)
	if save_err != OK:
		return {"ok": false, "error": "failed to save mesh copy (%d)" % save_err}
	return {"ok": true, "output_path": output_path}


func _flip_scene_resource_to_copy(scene: PackedScene, source_path: String) -> Dictionary:
	var root: Node = scene.instantiate()
	if root == null:
		return {"ok": false, "error": "failed to instantiate scene"}
	var mesh_nodes: Array[MeshInstance3D] = _collect_mesh_instances(root)
	if mesh_nodes.is_empty():
		root.free()
		return {"ok": false, "error": "scene has no MeshInstance3D nodes"}
	var cache: Dictionary = {}
	var changed_count: int = 0
	for mesh_node: MeshInstance3D in mesh_nodes:
		if mesh_node.mesh == null:
			continue
		var cache_key: int = mesh_node.mesh.get_instance_id()
		var flipped_mesh: Mesh = cache.get(cache_key, null)
		if flipped_mesh == null:
			flipped_mesh = _build_flipped_mesh(mesh_node.mesh)
			if flipped_mesh == null:
				continue
			cache[cache_key] = flipped_mesh
		mesh_node.mesh = flipped_mesh
		changed_count += 1
	if changed_count <= 0:
		root.free()
		return {"ok": false, "error": "scene meshes could not be flipped"}
	_set_scene_owner_recursive(root, root)
	var packed := PackedScene.new()
	var pack_err: int = packed.pack(root)
	root.free()
	if pack_err != OK:
		return {"ok": false, "error": "failed to repack scene (%d)" % pack_err}
	var output_path: String = source_path.get_base_dir().path_join(source_path.get_file().get_basename() + "_flipped_normals.tscn")
	_ensure_output_dir(output_path)
	var save_err: int = ResourceSaver.save(packed, output_path)
	if save_err != OK:
		return {"ok": false, "error": "failed to save scene copy (%d)" % save_err}
	return {"ok": true, "output_path": output_path}


func _build_flipped_mesh(mesh: Mesh) -> Mesh:
	if mesh == null:
		return null
	var output := ArrayMesh.new()
	for surface_index: int in range(mesh.get_surface_count()):
		var primitive: int = mesh.surface_get_primitive_type(surface_index)
		if primitive != Mesh.PRIMITIVE_TRIANGLES:
			return null
		var arrays: Array = mesh.surface_get_arrays(surface_index)
		if arrays.is_empty():
			continue
		var flipped_arrays: Array = _flip_surface_arrays(arrays)
		output.add_surface_from_arrays(primitive, flipped_arrays)
		var material: Material = mesh.surface_get_material(surface_index)
		if material != null:
			output.surface_set_material(output.get_surface_count() - 1, material)
	return output


func _flip_surface_arrays(arrays: Array) -> Array:
	var out: Array = arrays.duplicate(true)
	var vertex_count: int = _packed_vector3_size(out[Mesh.ARRAY_VERTEX])
	if vertex_count <= 0:
		return out
	_flip_normals_array(out)
	_flip_tangents_array(out)
	var indices: PackedInt32Array = _as_packed_int32_array(out[Mesh.ARRAY_INDEX])
	if not indices.is_empty():
		for tri_index: int in range(0, indices.size() - 2, 3):
			var tmp: int = indices[tri_index + 1]
			indices[tri_index + 1] = indices[tri_index + 2]
			indices[tri_index + 2] = tmp
		out[Mesh.ARRAY_INDEX] = indices
		return out
	for tri_start: int in range(0, vertex_count - 2, 3):
		_swap_triangle_vertex_data(out, vertex_count, tri_start + 1, tri_start + 2)
	return out


func _flip_normals_array(arrays: Array) -> void:
	var normals: PackedVector3Array = _as_packed_vector3_array(arrays[Mesh.ARRAY_NORMAL])
	if normals.is_empty():
		return
	for index: int in range(normals.size()):
		normals[index] = -normals[index]
	arrays[Mesh.ARRAY_NORMAL] = normals


func _flip_tangents_array(arrays: Array) -> void:
	var tangents: PackedFloat32Array = _as_packed_float32_array(arrays[Mesh.ARRAY_TANGENT])
	if tangents.is_empty():
		return
	for tangent_index: int in range(0, tangents.size() - 3, 4):
		tangents[tangent_index] = -tangents[tangent_index]
		tangents[tangent_index + 1] = -tangents[tangent_index + 1]
		tangents[tangent_index + 2] = -tangents[tangent_index + 2]
		tangents[tangent_index + 3] = -tangents[tangent_index + 3]
	arrays[Mesh.ARRAY_TANGENT] = tangents


func _swap_triangle_vertex_data(arrays: Array, vertex_count: int, a: int, b: int) -> void:
	_swap_vector3_slot(arrays, Mesh.ARRAY_VERTEX, a, b)
	_swap_vector3_slot(arrays, Mesh.ARRAY_NORMAL, a, b)
	_swap_color_slot(arrays, Mesh.ARRAY_COLOR, a, b)
	_swap_vector2_slot(arrays, Mesh.ARRAY_TEX_UV, a, b)
	_swap_vector2_slot(arrays, Mesh.ARRAY_TEX_UV2, a, b)
	_swap_tangent_slot(arrays, a, b)
	_swap_int_stride_slot(arrays, Mesh.ARRAY_BONES, vertex_count, a, b)
	_swap_float_stride_slot(arrays, Mesh.ARRAY_WEIGHTS, vertex_count, a, b)


func _swap_vector3_slot(arrays: Array, slot: int, a: int, b: int) -> void:
	var values: PackedVector3Array = _as_packed_vector3_array(arrays[slot])
	if values.size() <= maxi(a, b):
		return
	var tmp: Vector3 = values[a]
	values[a] = values[b]
	values[b] = tmp
	arrays[slot] = values


func _swap_vector2_slot(arrays: Array, slot: int, a: int, b: int) -> void:
	var values: PackedVector2Array = _as_packed_vector2_array(arrays[slot])
	if values.size() <= maxi(a, b):
		return
	var tmp: Vector2 = values[a]
	values[a] = values[b]
	values[b] = tmp
	arrays[slot] = values


func _swap_color_slot(arrays: Array, slot: int, a: int, b: int) -> void:
	var values: PackedColorArray = _as_packed_color_array(arrays[slot])
	if values.size() <= maxi(a, b):
		return
	var tmp: Color = values[a]
	values[a] = values[b]
	values[b] = tmp
	arrays[slot] = values


func _swap_tangent_slot(arrays: Array, a: int, b: int) -> void:
	var values: PackedFloat32Array = _as_packed_float32_array(arrays[Mesh.ARRAY_TANGENT])
	if values.size() < (maxi(a, b) + 1) * 4:
		return
	for offset: int in range(4):
		var index_a: int = a * 4 + offset
		var index_b: int = b * 4 + offset
		var tmp: float = values[index_a]
		values[index_a] = values[index_b]
		values[index_b] = tmp
	arrays[Mesh.ARRAY_TANGENT] = values


func _swap_int_stride_slot(arrays: Array, slot: int, vertex_count: int, a: int, b: int) -> void:
	var values: PackedInt32Array = _as_packed_int32_array(arrays[slot])
	if values.is_empty() or vertex_count <= 0:
		return
	var stride: int = values.size() / vertex_count
	if stride <= 0 or values.size() < (maxi(a, b) + 1) * stride:
		return
	for offset: int in range(stride):
		var index_a: int = a * stride + offset
		var index_b: int = b * stride + offset
		var tmp: int = values[index_a]
		values[index_a] = values[index_b]
		values[index_b] = tmp
	arrays[slot] = values


func _swap_float_stride_slot(arrays: Array, slot: int, vertex_count: int, a: int, b: int) -> void:
	var values: PackedFloat32Array = _as_packed_float32_array(arrays[slot])
	if values.is_empty() or vertex_count <= 0:
		return
	var stride: int = values.size() / vertex_count
	if stride <= 0 or values.size() < (maxi(a, b) + 1) * stride:
		return
	for offset: int in range(stride):
		var index_a: int = a * stride + offset
		var index_b: int = b * stride + offset
		var tmp: float = values[index_a]
		values[index_a] = values[index_b]
		values[index_b] = tmp
	arrays[slot] = values


func _collect_mesh_instances(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		out.append(root as MeshInstance3D)
	for child_any: Variant in root.get_children():
		var child: Node = child_any as Node
		if child == null:
			continue
		out.append_array(_collect_mesh_instances(child))
	return out


func _set_scene_owner_recursive(node: Node, owner: Node) -> void:
	for child_any: Variant in node.get_children():
		var child: Node = child_any as Node
		if child == null:
			continue
		child.owner = owner
		_set_scene_owner_recursive(child, owner)


func _expand_paths(paths: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for path_text: String in paths:
		if path_text.ends_with(".import") or path_text.ends_with(".uid"):
			continue
		if _is_dir(path_text):
			_collect_files_recursive(path_text, out)
		else:
			out.append(path_text)
	return out


func _is_dir(path_text: String) -> bool:
	if path_text.is_empty():
		return false
	return DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path_text))


func _collect_files_recursive(dir_path: String, out: PackedStringArray) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var name: String = dir.get_next()
		if name.is_empty():
			break
		if name == "." or name == ".." or name.begins_with("."):
			continue
		var child_path: String = dir_path.path_join(name)
		if dir.current_is_dir():
			_collect_files_recursive(child_path, out)
		else:
			out.append(child_path)
	dir.list_dir_end()


func _refresh_path(path_text: String, editor_iface: EditorInterface) -> void:
	if editor_iface == null:
		return
	var fs: EditorFileSystem = editor_iface.get_resource_filesystem()
	if fs == null:
		return
	fs.update_file(path_text)


func _ensure_output_dir(path_text: String) -> void:
	var base_dir: String = path_text.get_base_dir()
	if base_dir.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base_dir))


func _packed_vector3_size(value: Variant) -> int:
	if value is PackedVector3Array:
		return (value as PackedVector3Array).size()
	return 0


func _as_packed_vector3_array(value: Variant) -> PackedVector3Array:
	if value is PackedVector3Array:
		return value as PackedVector3Array
	return PackedVector3Array()


func _as_packed_vector2_array(value: Variant) -> PackedVector2Array:
	if value is PackedVector2Array:
		return value as PackedVector2Array
	return PackedVector2Array()


func _as_packed_color_array(value: Variant) -> PackedColorArray:
	if value is PackedColorArray:
		return value as PackedColorArray
	return PackedColorArray()


func _as_packed_int32_array(value: Variant) -> PackedInt32Array:
	if value is PackedInt32Array:
		return value as PackedInt32Array
	return PackedInt32Array()


func _as_packed_float32_array(value: Variant) -> PackedFloat32Array:
	if value is PackedFloat32Array:
		return value as PackedFloat32Array
	return PackedFloat32Array()
