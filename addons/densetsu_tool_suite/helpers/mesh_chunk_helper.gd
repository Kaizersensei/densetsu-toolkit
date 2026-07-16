@tool
extends RefCounted

const ROOT_COPY_PROPERTIES := [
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
]

const CHUNK_RENDER_PROPERTIES := [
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


func build_chunk_plan_for_selection(editor_iface: EditorInterface, grid_size: int) -> Dictionary:
	if editor_iface == null:
		return {"ok": false, "error": "EditorInterface unavailable."}
	var resolved := _resolve_selected_target(editor_iface)
	if not bool(resolved.get("ok", false)):
		return resolved
	var source_node: MeshInstance3D = resolved.get("source_node", null)
	var source_mesh: Mesh = resolved.get("source_mesh", null)
	if source_node == null or source_mesh == null:
		return {"ok": false, "error": "Selected target has no mesh resource."}
	var clamped_grid := clampi(grid_size, 1, 64)
	var output_info := _resolve_output_batch_info(source_mesh)
	if not bool(output_info.get("ok", false)):
		return output_info
	return _build_chunk_plan(source_node, source_mesh, clamped_grid, output_info)


func commit_chunk_plan(plan: Dictionary, editor_iface: EditorInterface, undo_redo: EditorUndoRedoManager) -> Dictionary:
	if not bool(plan.get("ok", false)):
		return {"ok": false, "error": "Cannot commit an invalid chunk plan."}
	if editor_iface == null:
		return {"ok": false, "error": "EditorInterface unavailable."}
	if undo_redo == null:
		return {"ok": false, "error": "EditorUndoRedoManager unavailable."}
	var source_node: MeshInstance3D = plan.get("source_node", null)
	if source_node == null or not is_instance_valid(source_node):
		return {"ok": false, "error": "Selected source node is no longer valid."}
	var output_root_dir := str(plan.get("output_root_dir", "")).strip_edges()
	var batch_dir := str(plan.get("batch_dir", "")).strip_edges()
	if output_root_dir.is_empty() or batch_dir.is_empty():
		return {"ok": false, "error": "Chunk output paths are missing."}
	var root_error := _ensure_directory(output_root_dir)
	if not root_error.is_empty():
		return {"ok": false, "error": root_error}
	var batch_error := _ensure_directory(batch_dir)
	if not batch_error.is_empty():
		return {"ok": false, "error": batch_error}

	var chunk_entries: Array = plan.get("chunks", [])
	var saved_paths := PackedStringArray()
	for entry_any in chunk_entries:
		if not (entry_any is Dictionary):
			continue
		var entry: Dictionary = entry_any
		var chunk_mesh: ArrayMesh = entry.get("mesh", null)
		var chunk_path := str(entry.get("resource_path", "")).strip_edges()
		if chunk_mesh == null or chunk_path.is_empty():
			return {"ok": false, "error": "Chunk plan contains an incomplete chunk entry."}
		var save_error := ResourceSaver.save(chunk_mesh, chunk_path)
		if save_error != OK:
			return {"ok": false, "error": "Failed to save chunk mesh %s: %s" % [chunk_path, error_string(save_error)]}
		saved_paths.append(chunk_path)

	var generated_root := _build_generated_root(source_node, plan)
	if generated_root == null:
		return {"ok": false, "error": "Failed to build generated chunk root."}
	_add_replace_operation(undo_redo, source_node, generated_root)
	undo_redo.commit_action()
	_select_node(editor_iface, generated_root)

	return {
		"ok": true,
		"source_label": str(plan.get("source_label", "")),
		"grid_size": int(plan.get("grid_size", 1)),
		"total_possible_chunks": int(plan.get("total_possible_chunks", 0)),
		"non_empty_chunks": int(plan.get("non_empty_chunks", 0)),
		"triangle_count": int(plan.get("triangle_count", 0)),
		"batch_dir": batch_dir,
		"batch_name": str(plan.get("batch_name", "")),
		"saved_paths": saved_paths,
		"generated_root": generated_root,
	}


func _resolve_selected_target(editor_iface: EditorInterface) -> Dictionary:
	var selection := editor_iface.get_selection()
	if selection == null:
		return {"ok": false, "error": "Editor selection is unavailable."}
	var selected_nodes := selection.get_selected_nodes()
	if selected_nodes.is_empty():
		return {"ok": false, "error": "Select one mesh-bearing scene node first."}
	if selected_nodes.size() > 1:
		return {"ok": false, "error": "Select exactly one mesh-bearing scene node for chunking."}
	var selected := selected_nodes[0]
	if selected is MeshInstance3D:
		var mesh_instance := selected as MeshInstance3D
		if mesh_instance.mesh == null:
			return {"ok": false, "error": "Selected MeshInstance3D has no mesh resource."}
		return {
			"ok": true,
			"source_node": mesh_instance,
			"source_mesh": mesh_instance.mesh,
			"selected_node": selected,
		}
	if not (selected is Node3D):
		return {"ok": false, "error": "Select a MeshInstance3D or a Node3D that contains exactly one MeshInstance3D."}
	var mesh_nodes := _collect_mesh_descendants(selected)
	if mesh_nodes.is_empty():
		return {"ok": false, "error": "Selected Node3D does not contain a MeshInstance3D descendant."}
	if mesh_nodes.size() > 1:
		return {"ok": false, "error": "Selected Node3D contains multiple MeshInstance3D descendants. Select the mesh node directly for chunking."}
	var mesh_instance := mesh_nodes[0]
	if mesh_instance.mesh == null:
		return {"ok": false, "error": "Resolved MeshInstance3D has no mesh resource."}
	return {
		"ok": true,
		"source_node": mesh_instance,
		"source_mesh": mesh_instance.mesh,
		"selected_node": selected,
	}


func _collect_mesh_descendants(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root == null:
		return out
	for child in root.get_children():
		if child is MeshInstance3D:
			out.append(child as MeshInstance3D)
		out.append_array(_collect_mesh_descendants(child))
	return out


func _resolve_output_batch_info(source_mesh: Mesh) -> Dictionary:
	if source_mesh == null:
		return {"ok": false, "error": "Source mesh is missing."}
	var source_path := str(source_mesh.resource_path).strip_edges()
	if source_path.is_empty():
		return {"ok": false, "error": "Source mesh must come from a saved resource file. Built-in meshes are not supported by chunking v1."}
	if not source_path.begins_with("res://"):
		return {"ok": false, "error": "Source mesh path must live under res://. Got: %s" % source_path}
	var asset_dir := source_path.get_base_dir()
	var asset_base := source_path.get_file().get_basename()
	if asset_dir.is_empty() or asset_base.is_empty():
		return {"ok": false, "error": "Could not derive an asset-local output folder from %s." % source_path}
	var output_root_dir := asset_dir.path_join(asset_base)
	var batch_index := _next_batch_index(output_root_dir)
	var batch_name := "%03d" % batch_index
	var batch_dir := output_root_dir.path_join(batch_name)
	return {
		"ok": true,
		"source_path": source_path,
		"asset_dir": asset_dir,
		"asset_base": asset_base,
		"output_root_dir": output_root_dir,
		"batch_index": batch_index,
		"batch_name": batch_name,
		"batch_dir": batch_dir,
	}


func _next_batch_index(output_root_dir: String) -> int:
	var absolute_root := ProjectSettings.globalize_path(output_root_dir)
	if not DirAccess.dir_exists_absolute(absolute_root):
		return 1
	var dir := DirAccess.open(absolute_root)
	if dir == null:
		return 1
	var max_index := 0
	dir.list_dir_begin()
	while true:
		var name := dir.get_next()
		if name.is_empty():
			break
		if dir.current_is_dir():
			var parsed := int(name)
			if name == "%03d" % parsed and parsed > max_index:
				max_index = parsed
	dir.list_dir_end()
	return max_index + 1


func _build_chunk_plan(source_node: MeshInstance3D, source_mesh: Mesh, grid_size: int, output_info: Dictionary) -> Dictionary:
	var mesh_bounds := _compute_mesh_bounds(source_mesh)
	if not bool(mesh_bounds.get("ok", false)):
		return mesh_bounds
	var min_point: Vector3 = mesh_bounds.get("min", Vector3.ZERO)
	var max_point: Vector3 = mesh_bounds.get("max", Vector3.ZERO)
	var cell_size := _compute_cell_size(min_point, max_point, grid_size)
	var chunk_builders: Dictionary = {}
	var skipped_surfaces := 0
	var triangle_count := 0
	for surface_index in range(source_mesh.get_surface_count()):
		if source_mesh.surface_get_primitive_type(surface_index) != Mesh.PRIMITIVE_TRIANGLES:
			skipped_surfaces += 1
			continue
		var arrays: Array = source_mesh.surface_get_arrays(surface_index)
		if arrays.is_empty() or arrays.size() <= Mesh.ARRAY_VERTEX or not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices := _surface_indices(arrays, vertices.size())
		for tri_start in range(0, indices.size(), 3):
			if tri_start + 2 >= indices.size():
				break
			var i0 := indices[tri_start]
			var i1 := indices[tri_start + 1]
			var i2 := indices[tri_start + 2]
			if i0 < 0 or i1 < 0 or i2 < 0 or i0 >= vertices.size() or i1 >= vertices.size() or i2 >= vertices.size():
				continue
			var centroid := (vertices[i0] + vertices[i1] + vertices[i2]) / 3.0
			var chunk_coords := _chunk_coords_for_point(centroid, min_point, cell_size, grid_size)
			var chunk_key := "%d_%d_%d" % [chunk_coords.x, chunk_coords.y, chunk_coords.z]
			if not chunk_builders.has(chunk_key):
				chunk_builders[chunk_key] = {
					"coords": chunk_coords,
					"surfaces": {},
				}
			var chunk_entry: Dictionary = chunk_builders[chunk_key]
			var surface_builders: Dictionary = chunk_entry.get("surfaces", {})
			if not surface_builders.has(surface_index):
				surface_builders[surface_index] = _create_surface_builder()
			var builder: Dictionary = surface_builders[surface_index]
			_append_triangle_to_builder(builder, arrays, i0, i1, i2)
			surface_builders[surface_index] = builder
			chunk_entry["surfaces"] = surface_builders
			chunk_builders[chunk_key] = chunk_entry
			triangle_count += 1

	var chunk_entries: Array = []
	var asset_base := str(output_info.get("asset_base", "chunk"))
	var batch_dir := str(output_info.get("batch_dir", ""))
	for chunk_key in chunk_builders.keys():
		var chunk_entry: Dictionary = chunk_builders[chunk_key]
		var chunk_mesh := ArrayMesh.new()
		var surface_builders: Dictionary = chunk_entry.get("surfaces", {})
		var surface_keys := surface_builders.keys()
		surface_keys.sort()
		for surface_key_any in surface_keys:
			var surface_index := int(surface_key_any)
			var builder: Dictionary = surface_builders[surface_key_any]
			var built_arrays := _finalize_surface_builder(builder)
			var vertices_any: Variant = built_arrays[Mesh.ARRAY_VERTEX]
			if not (vertices_any is PackedVector3Array):
				continue
			var built_vertices: PackedVector3Array = vertices_any
			if built_vertices.is_empty():
				continue
			chunk_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, built_arrays)
			var material := _resolve_surface_material(source_node, source_mesh, surface_index)
			if material != null:
				chunk_mesh.surface_set_material(chunk_mesh.get_surface_count() - 1, material)
		if chunk_mesh.get_surface_count() <= 0:
			continue
		var coords: Vector3i = chunk_entry.get("coords", Vector3i.ZERO)
		var chunk_index := chunk_entries.size()
		var chunk_name := "chunk_%03d_%02d_%02d_%02d" % [chunk_index, coords.x, coords.y, coords.z]
		chunk_mesh.resource_name = chunk_name
		chunk_entries.append({
			"coords": coords,
			"chunk_name": chunk_name,
			"mesh": chunk_mesh,
			"resource_path": batch_dir.path_join("%s_%s.res" % [asset_base, chunk_name]),
		})

	if chunk_entries.is_empty():
		return {"ok": false, "error": "No non-empty triangle chunks were produced for the selected mesh."}

	var summary_lines := PackedStringArray()
	var source_label := _describe_node(source_node)
	summary_lines.append("Mesh Chunk Utility Preview")
	summary_lines.append("")
	summary_lines.append("Source Mesh: %s" % source_label)
	summary_lines.append("Source Resource: %s" % str(output_info.get("source_path", "")))
	summary_lines.append("Grid Size N: %d" % grid_size)
	summary_lines.append("Total Possible Chunks: %d" % (grid_size * grid_size * grid_size))
	summary_lines.append("Non-empty Chunks: %d" % chunk_entries.size())
	summary_lines.append("Triangle Count: %d" % triangle_count)
	summary_lines.append("Skipped Non-triangle Surfaces: %d" % skipped_surfaces)
	summary_lines.append("Destination Root: %s" % str(output_info.get("output_root_dir", "")))
	summary_lines.append("Selected Batch: %s" % str(output_info.get("batch_name", "")))
	summary_lines.append("Batch Directory: %s" % batch_dir)

	return {
		"ok": true,
		"source_node": source_node,
		"source_mesh": source_mesh,
		"source_label": source_label,
		"grid_size": grid_size,
		"total_possible_chunks": grid_size * grid_size * grid_size,
		"non_empty_chunks": chunk_entries.size(),
		"triangle_count": triangle_count,
		"skipped_surfaces": skipped_surfaces,
		"output_root_dir": str(output_info.get("output_root_dir", "")),
		"batch_name": str(output_info.get("batch_name", "")),
		"batch_dir": batch_dir,
		"chunks": chunk_entries,
		"summary_lines": summary_lines,
	}


func _compute_mesh_bounds(source_mesh: Mesh) -> Dictionary:
	var has_vertex := false
	var min_point := Vector3(INF, INF, INF)
	var max_point := Vector3(-INF, -INF, -INF)
	for surface_index in range(source_mesh.get_surface_count()):
		if source_mesh.surface_get_primitive_type(surface_index) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays: Array = source_mesh.surface_get_arrays(surface_index)
		if arrays.is_empty() or arrays.size() <= Mesh.ARRAY_VERTEX or not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for vertex in vertices:
			has_vertex = true
			min_point.x = minf(min_point.x, vertex.x)
			min_point.y = minf(min_point.y, vertex.y)
			min_point.z = minf(min_point.z, vertex.z)
			max_point.x = maxf(max_point.x, vertex.x)
			max_point.y = maxf(max_point.y, vertex.y)
			max_point.z = maxf(max_point.z, vertex.z)
	if not has_vertex:
		return {"ok": false, "error": "Source mesh has no triangle vertices to chunk."}
	return {
		"ok": true,
		"min": min_point,
		"max": max_point,
	}


func _compute_cell_size(min_point: Vector3, max_point: Vector3, grid_size: int) -> Vector3:
	var size := max_point - min_point
	var divisor := float(maxi(grid_size, 1))
	return Vector3(
		maxf(size.x / divisor, 0.0001),
		maxf(size.y / divisor, 0.0001),
		maxf(size.z / divisor, 0.0001)
	)


func _surface_indices(arrays: Array, vertex_count: int) -> PackedInt32Array:
	if arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return arrays[Mesh.ARRAY_INDEX]
	var indices := PackedInt32Array()
	indices.resize(vertex_count)
	for index in range(vertex_count):
		indices[index] = index
	return indices


func _chunk_coords_for_point(point: Vector3, min_point: Vector3, cell_size: Vector3, grid_size: int) -> Vector3i:
	var gx := clampi(int(floor((point.x - min_point.x) / cell_size.x)), 0, grid_size - 1)
	var gy := clampi(int(floor((point.y - min_point.y) / cell_size.y)), 0, grid_size - 1)
	var gz := clampi(int(floor((point.z - min_point.z) / cell_size.z)), 0, grid_size - 1)
	return Vector3i(gx, gy, gz)


func _create_surface_builder() -> Dictionary:
	return {
		"vertex": PackedVector3Array(),
		"normal": PackedVector3Array(),
		"tangent": PackedFloat32Array(),
		"color": PackedColorArray(),
		"uv": PackedVector2Array(),
		"uv2": PackedVector2Array(),
		"bones": PackedInt32Array(),
		"weights": PackedFloat32Array(),
	}


func _append_triangle_to_builder(builder: Dictionary, arrays: Array, i0: int, i1: int, i2: int) -> void:
	_append_vertex_to_builder(builder, arrays, i0)
	_append_vertex_to_builder(builder, arrays, i1)
	_append_vertex_to_builder(builder, arrays, i2)


func _append_vertex_to_builder(builder: Dictionary, arrays: Array, source_index: int) -> void:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var out_vertices: PackedVector3Array = builder.get("vertex", PackedVector3Array())
	out_vertices.append(vertices[source_index])
	builder["vertex"] = out_vertices

	if arrays.size() > Mesh.ARRAY_NORMAL and arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		if source_index < normals.size():
			var out_normals: PackedVector3Array = builder.get("normal", PackedVector3Array())
			out_normals.append(normals[source_index])
			builder["normal"] = out_normals

	if arrays.size() > Mesh.ARRAY_TANGENT and arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
		var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
		var tangent_offset := source_index * 4
		if tangent_offset + 3 < tangents.size():
			var out_tangents: PackedFloat32Array = builder.get("tangent", PackedFloat32Array())
			out_tangents.append(tangents[tangent_offset])
			out_tangents.append(tangents[tangent_offset + 1])
			out_tangents.append(tangents[tangent_offset + 2])
			out_tangents.append(tangents[tangent_offset + 3])
			builder["tangent"] = out_tangents

	if arrays.size() > Mesh.ARRAY_COLOR and arrays[Mesh.ARRAY_COLOR] is PackedColorArray:
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		if source_index < colors.size():
			var out_colors: PackedColorArray = builder.get("color", PackedColorArray())
			out_colors.append(colors[source_index])
			builder["color"] = out_colors

	if arrays.size() > Mesh.ARRAY_TEX_UV and arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		if source_index < uvs.size():
			var out_uvs: PackedVector2Array = builder.get("uv", PackedVector2Array())
			out_uvs.append(uvs[source_index])
			builder["uv"] = out_uvs

	if arrays.size() > Mesh.ARRAY_TEX_UV2 and arrays[Mesh.ARRAY_TEX_UV2] is PackedVector2Array:
		var uvs2: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		if source_index < uvs2.size():
			var out_uvs2: PackedVector2Array = builder.get("uv2", PackedVector2Array())
			out_uvs2.append(uvs2[source_index])
			builder["uv2"] = out_uvs2

	if arrays.size() > Mesh.ARRAY_BONES and arrays[Mesh.ARRAY_BONES] is PackedInt32Array:
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var bone_offset := source_index * 4
		if bone_offset + 3 < bones.size():
			var out_bones: PackedInt32Array = builder.get("bones", PackedInt32Array())
			out_bones.append(bones[bone_offset])
			out_bones.append(bones[bone_offset + 1])
			out_bones.append(bones[bone_offset + 2])
			out_bones.append(bones[bone_offset + 3])
			builder["bones"] = out_bones

	if arrays.size() > Mesh.ARRAY_WEIGHTS and arrays[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array:
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var weight_offset := source_index * 4
		if weight_offset + 3 < weights.size():
			var out_weights: PackedFloat32Array = builder.get("weights", PackedFloat32Array())
			out_weights.append(weights[weight_offset])
			out_weights.append(weights[weight_offset + 1])
			out_weights.append(weights[weight_offset + 2])
			out_weights.append(weights[weight_offset + 3])
			builder["weights"] = out_weights


func _finalize_surface_builder(builder: Dictionary) -> Array:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = builder.get("vertex", PackedVector3Array())
	var normals: PackedVector3Array = builder.get("normal", PackedVector3Array())
	if not normals.is_empty():
		arrays[Mesh.ARRAY_NORMAL] = normals
	var tangents: PackedFloat32Array = builder.get("tangent", PackedFloat32Array())
	if not tangents.is_empty():
		arrays[Mesh.ARRAY_TANGENT] = tangents
	var colors: PackedColorArray = builder.get("color", PackedColorArray())
	if not colors.is_empty():
		arrays[Mesh.ARRAY_COLOR] = colors
	var uvs: PackedVector2Array = builder.get("uv", PackedVector2Array())
	if not uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	var uvs2: PackedVector2Array = builder.get("uv2", PackedVector2Array())
	if not uvs2.is_empty():
		arrays[Mesh.ARRAY_TEX_UV2] = uvs2
	var bones: PackedInt32Array = builder.get("bones", PackedInt32Array())
	if not bones.is_empty():
		arrays[Mesh.ARRAY_BONES] = bones
	var weights: PackedFloat32Array = builder.get("weights", PackedFloat32Array())
	if not weights.is_empty():
		arrays[Mesh.ARRAY_WEIGHTS] = weights
	return arrays


func _resolve_surface_material(source_node: MeshInstance3D, source_mesh: Mesh, surface_index: int) -> Material:
	if source_node != null:
		var override_material := source_node.get_surface_override_material(surface_index)
		if override_material != null:
			return override_material
	if source_mesh != null and surface_index >= 0 and surface_index < source_mesh.get_surface_count():
		return source_mesh.surface_get_material(surface_index)
	return null


func _build_generated_root(source_node: MeshInstance3D, plan: Dictionary) -> Node3D:
	if source_node == null:
		return null
	var root := Node3D.new()
	root.name = "%s_chunks_pending" % source_node.name
	_copy_matching_properties(source_node, root, ROOT_COPY_PROPERTIES)
	_copy_metadata(source_node, root)
	_copy_groups(source_node, root)

	var chunk_entries: Array = plan.get("chunks", [])
	for entry_any in chunk_entries:
		if not (entry_any is Dictionary):
			continue
		var entry: Dictionary = entry_any
		var mesh: Mesh = entry.get("mesh", null)
		if mesh == null:
			continue
		var child := MeshInstance3D.new()
		child.name = str(entry.get("chunk_name", "chunk"))
		child.mesh = mesh
		child.transform = Transform3D.IDENTITY
		_copy_matching_properties(source_node, child, CHUNK_RENDER_PROPERTIES)
		if source_node.material_override != null:
			child.material_override = source_node.material_override
		if source_node.material_overlay != null:
			child.material_overlay = source_node.material_overlay
		root.add_child(child)
	return root


func _add_replace_operation(undo_redo: EditorUndoRedoManager, source: MeshInstance3D, generated_root: Node3D) -> void:
	var parent := source.get_parent()
	if parent == null:
		return
	var index := source.get_index()
	var owner := source.owner
	var children: Array[Node] = source.get_children()
	var source_name := source.name
	var temporary_name := StringName("%s_chunks_pending" % source_name)
	generated_root.name = temporary_name

	undo_redo.create_action("Densetsu: Chunk Selected Mesh")
	undo_redo.add_do_method(parent, "add_child", generated_root)
	undo_redo.add_do_method(parent, "move_child", generated_root, index)
	undo_redo.add_do_property(generated_root, "owner", owner)
	for chunk_child in generated_root.get_children():
		undo_redo.add_do_property(chunk_child, "owner", owner)
	for child in children:
		undo_redo.add_do_method(child, "reparent", generated_root, false)
	undo_redo.add_do_method(parent, "remove_child", source)
	undo_redo.add_do_property(generated_root, "name", source_name)

	undo_redo.add_undo_property(generated_root, "name", temporary_name)
	undo_redo.add_undo_method(parent, "add_child", source)
	undo_redo.add_undo_method(parent, "move_child", source, index)
	undo_redo.add_undo_property(source, "owner", owner)
	for child in children:
		undo_redo.add_undo_method(child, "reparent", source, false)
	undo_redo.add_undo_method(parent, "remove_child", generated_root)


func _copy_matching_properties(source: Object, target: Object, property_names: Array) -> void:
	var target_properties := _property_name_set(target)
	for property_name_any in property_names:
		var property_name := str(property_name_any)
		if not target_properties.has(property_name):
			continue
		target.set(property_name, source.get(property_name))


func _property_name_set(object: Object) -> Dictionary:
	var out: Dictionary = {}
	for property_info_any in object.get_property_list():
		if not (property_info_any is Dictionary):
			continue
		var property_info: Dictionary = property_info_any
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


func _select_node(editor_iface: EditorInterface, node: Node) -> void:
	var selection := editor_iface.get_selection()
	if selection == null:
		return
	selection.clear()
	if node != null and is_instance_valid(node):
		selection.add_node(node)


func _ensure_directory(path: String) -> String:
	var absolute_path := ProjectSettings.globalize_path(path)
	var dir_error := DirAccess.make_dir_recursive_absolute(absolute_path)
	if dir_error != OK:
		return "Failed to create directory %s: %s" % [path, error_string(dir_error)]
	return ""


func _describe_node(node: Node) -> String:
	if node == null:
		return "<null>"
	var node_path := str(node.get_path())
	if not node_path.is_empty():
		return node_path
	return node.name
