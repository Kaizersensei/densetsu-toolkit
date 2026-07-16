@tool
extends RefCounted

const MeshObjHelperScript := preload("res://addons/densetsu_tool_suite/helpers/mesh_obj_helper.gd")

var SUPPORTED_EXTS: PackedStringArray = PackedStringArray([
	"obj",
	"glb",
	"gltf",
	"fbx",
	"dae",
	"tres",
	"res",
	"tscn",
	"scn",
])

var _mesh_obj_helper: RefCounted


func build_slice_plan_for_path(source_path: String, slice_counts: Vector3i, output_options: Dictionary = {}) -> Dictionary:
	var normalized_path := source_path.strip_edges()
	if normalized_path.is_empty():
		return {"ok": false, "error": "Select one mesh resource file first."}
	if _is_resource_dir(normalized_path):
		return {"ok": false, "error": "Full slicer preview accepts one mesh file at a time, not a folder."}
	if not _is_supported_path(normalized_path):
		return {"ok": false, "error": "Unsupported mesh file: %s" % normalized_path}
	var source_mesh: Mesh = _load_mesh_from_path(normalized_path)
	if source_mesh == null:
		return {"ok": false, "error": "Could not load a mesh from %s." % normalized_path}
	var counts := _sanitize_slice_counts(slice_counts)
	var output_info := _resolve_output_batch_info(normalized_path, output_options)
	if not bool(output_info.get("ok", false)):
		return output_info
	return _build_slice_plan(source_mesh, normalized_path, counts, output_info)


func commit_slice_plan(plan: Dictionary, editor_iface: EditorInterface = null) -> Dictionary:
	if not bool(plan.get("ok", false)):
		return {"ok": false, "error": "Cannot commit an invalid slice plan."}
	var output_root_dir := str(plan.get("output_root_dir", "")).strip_edges()
	var batch_dir := str(plan.get("batch_dir", "")).strip_edges()
	if output_root_dir.is_empty() or batch_dir.is_empty():
		return {"ok": false, "error": "Slice output paths are missing."}
	var root_error := _ensure_directory(output_root_dir)
	if not root_error.is_empty():
		return {"ok": false, "error": root_error}
	var batch_error := _ensure_directory(batch_dir)
	if not batch_error.is_empty():
		return {"ok": false, "error": batch_error}

	var slice_entries: Array = plan.get("slices", [])
	var saved_paths := PackedStringArray()
	for entry_any in slice_entries:
		if not (entry_any is Dictionary):
			continue
		var entry: Dictionary = entry_any
		var slice_mesh: ArrayMesh = entry.get("mesh", null)
		var slice_path := str(entry.get("resource_path", "")).strip_edges()
		if slice_mesh == null or slice_path.is_empty():
			return {"ok": false, "error": "Slice plan contains an incomplete slice entry."}
		var obj_helper := _get_mesh_obj_helper()
		if obj_helper == null:
			return {"ok": false, "error": "Mesh OBJ helper unavailable for slicer export."}
		var exported: bool = obj_helper.export_mesh_to_obj(slice_mesh, slice_path, str(entry.get("slice_name", slice_mesh.resource_name)))
		if not exported:
			return {"ok": false, "error": "Failed to export slice mesh OBJ %s." % slice_path}
		saved_paths.append(slice_path)
		_refresh_path(slice_path, editor_iface)
		var mtl_path := slice_path.get_base_dir().path_join(slice_path.get_file().get_basename() + ".mtl")
		if FileAccess.file_exists(mtl_path):
			saved_paths.append(mtl_path)
			_refresh_path(mtl_path, editor_iface)

	return {
		"ok": true,
		"source_path": str(plan.get("source_path", "")),
		"source_label": str(plan.get("source_label", "")),
		"slice_counts": plan.get("slice_counts", Vector3i.ONE),
		"total_possible_slices": int(plan.get("total_possible_slices", 0)),
		"non_empty_slices": int(plan.get("non_empty_slices", 0)),
		"triangle_count": int(plan.get("triangle_count", 0)),
		"batch_dir": batch_dir,
		"batch_name": str(plan.get("batch_name", "")),
		"saved_paths": saved_paths,
	}


func slice_mesh_paths(paths: PackedStringArray, slice_counts: Vector3i, editor_iface: EditorInterface = null) -> Dictionary:
	return slice_mesh_paths_with_options(paths, slice_counts, {}, editor_iface)


func slice_mesh_paths_with_options(paths: PackedStringArray, slice_counts: Vector3i, output_options: Dictionary = {}, editor_iface: EditorInterface = null) -> Dictionary:
	var files: PackedStringArray = _expand_paths(paths)
	var unique_files: PackedStringArray = PackedStringArray()
	var seen: Dictionary = {}
	for file_path in files:
		var normalized := file_path.strip_edges()
		if normalized.is_empty():
			continue
		if seen.has(normalized):
			continue
		seen[normalized] = true
		unique_files.append(normalized)

	var counts := _sanitize_slice_counts(slice_counts)
	var sliced: int = 0
	var failed: int = 0
	var skipped: int = 0
	var total_saved_slices: int = 0
	var saved_paths := PackedStringArray()
	var messages := PackedStringArray()

	for file_path in unique_files:
		if _is_resource_dir(file_path):
			skipped += 1
			continue
		if not _is_supported_path(file_path):
			skipped += 1
			continue
		var plan := build_slice_plan_for_path(file_path, counts, output_options)
		if not bool(plan.get("ok", false)):
			failed += 1
			messages.append("[FAIL] %s :: %s" % [file_path, str(plan.get("error", "Preview failed."))])
			continue
		var result := commit_slice_plan(plan, editor_iface)
		if not bool(result.get("ok", false)):
			failed += 1
			messages.append("[FAIL] %s :: %s" % [file_path, str(result.get("error", "Commit failed."))])
			continue
		sliced += 1
		total_saved_slices += int(result.get("non_empty_slices", 0))
		var result_saved_paths_any: Variant = result.get("saved_paths", PackedStringArray())
		if result_saved_paths_any is PackedStringArray:
			var result_saved_paths: PackedStringArray = result_saved_paths_any
			for saved_path in result_saved_paths:
				saved_paths.append(saved_path)
		messages.append("[OK] %s -> %d slice copies" % [file_path, int(result.get("non_empty_slices", 0))])

	return {
		"ok": failed == 0 and sliced > 0,
		"sliced_files": sliced,
		"failed": failed,
		"skipped": skipped,
		"total_saved_slices": total_saved_slices,
		"saved_paths": saved_paths,
		"messages": messages,
		"slice_counts": counts,
	}


func _build_slice_plan(source_mesh: Mesh, source_path: String, slice_counts: Vector3i, output_info: Dictionary) -> Dictionary:
	var mesh_bounds := _compute_mesh_bounds(source_mesh)
	if not bool(mesh_bounds.get("ok", false)):
		return mesh_bounds
	var min_point: Vector3 = mesh_bounds.get("min", Vector3.ZERO)
	var max_point: Vector3 = mesh_bounds.get("max", Vector3.ZERO)
	var cell_size := _compute_cell_size(min_point, max_point, slice_counts)
	var slice_builders: Dictionary = {}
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
			var slice_coords := _slice_coords_for_point(centroid, min_point, cell_size, slice_counts)
			var slice_key := "%d_%d_%d" % [slice_coords.x, slice_coords.y, slice_coords.z]
			if not slice_builders.has(slice_key):
				slice_builders[slice_key] = {
					"coords": slice_coords,
					"surfaces": {},
				}
			var slice_entry: Dictionary = slice_builders[slice_key]
			var surface_builders: Dictionary = slice_entry.get("surfaces", {})
			if not surface_builders.has(surface_index):
				surface_builders[surface_index] = _create_surface_builder()
			var builder: Dictionary = surface_builders[surface_index]
			_append_triangle_to_builder(builder, arrays, i0, i1, i2)
			surface_builders[surface_index] = builder
			slice_entry["surfaces"] = surface_builders
			slice_builders[slice_key] = slice_entry
			triangle_count += 1

	var slice_entries: Array = []
	var asset_base := str(output_info.get("asset_base", "slice"))
	var batch_dir := str(output_info.get("batch_dir", ""))
	var slice_keys: Array = slice_builders.keys()
	slice_keys.sort()
	for slice_key_any in slice_keys:
		var slice_key := str(slice_key_any)
		var slice_entry: Dictionary = slice_builders[slice_key]
		var slice_mesh := ArrayMesh.new()
		var surface_builders: Dictionary = slice_entry.get("surfaces", {})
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
			slice_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, built_arrays)
			var material := _resolve_surface_material(source_mesh, surface_index)
			if material != null:
				slice_mesh.surface_set_material(slice_mesh.get_surface_count() - 1, material)
		if slice_mesh.get_surface_count() <= 0:
			continue
		var coords: Vector3i = slice_entry.get("coords", Vector3i.ZERO)
		var slice_index := slice_entries.size()
		var slice_name := "slice_%03d_%02d_%02d_%02d" % [slice_index, coords.x, coords.y, coords.z]
		slice_mesh.resource_name = slice_name
		slice_entries.append({
			"coords": coords,
			"slice_name": slice_name,
			"mesh": slice_mesh,
			"resource_path": batch_dir.path_join("%s_%s.obj" % [asset_base, slice_name]),
		})

	if slice_entries.is_empty():
		return {"ok": false, "error": "No non-empty slices were produced for the selected mesh."}

	var source_label := source_path
	var summary_lines := PackedStringArray()
	summary_lines.append("Mesh Slice Utility Preview")
	summary_lines.append("")
	summary_lines.append("Source: %s" % source_label)
	summary_lines.append("Slice Counts: X=%d Y=%d Z=%d" % [slice_counts.x, slice_counts.y, slice_counts.z])
	summary_lines.append("Total Possible Slices: %d" % (slice_counts.x * slice_counts.y * slice_counts.z))
	summary_lines.append("Non-empty Slices: %d" % slice_entries.size())
	summary_lines.append("Triangle Count: %d" % triangle_count)
	summary_lines.append("Skipped Non-triangle Surfaces: %d" % skipped_surfaces)
	summary_lines.append("Output Format: OBJ (+ MTL when materials exist)")
	summary_lines.append("Destination Root: %s" % str(output_info.get("output_root_dir", "")))
	summary_lines.append("Selected Batch: %s" % str(output_info.get("batch_name", "")))
	summary_lines.append("Batch Directory: %s" % batch_dir)

	return {
		"ok": true,
		"source_path": source_path,
		"source_mesh": source_mesh,
		"source_label": source_label,
		"bounds_min": min_point,
		"bounds_max": max_point,
		"cell_size": cell_size,
		"slice_counts": slice_counts,
		"total_possible_slices": slice_counts.x * slice_counts.y * slice_counts.z,
		"non_empty_slices": slice_entries.size(),
		"triangle_count": triangle_count,
		"skipped_surfaces": skipped_surfaces,
		"output_root_dir": str(output_info.get("output_root_dir", "")),
		"batch_name": str(output_info.get("batch_name", "")),
		"batch_dir": batch_dir,
		"slices": slice_entries,
		"summary_lines": summary_lines,
	}


func _sanitize_slice_counts(slice_counts: Vector3i) -> Vector3i:
	return Vector3i(
		clampi(slice_counts.x, 1, 64),
		clampi(slice_counts.y, 1, 64),
		clampi(slice_counts.z, 1, 64)
	)


func _is_supported_path(path: String) -> bool:
	var ext := path.get_extension().to_lower()
	return SUPPORTED_EXTS.has(ext)


func _load_mesh_from_path(path: String) -> Mesh:
	var res: Resource = ResourceLoader.load(path)
	if res == null:
		return null
	if res is Mesh:
		return res as Mesh
	if res is PackedScene:
		var scene: PackedScene = res as PackedScene
		var inst: Node = scene.instantiate()
		var mesh: Mesh = _extract_mesh_from_node(inst)
		inst.free()
		return mesh
	return null


func _extract_mesh_from_node(root: Node) -> Mesh:
	if root == null:
		return null
	var direct: MeshInstance3D = root as MeshInstance3D
	if direct != null and direct.mesh != null:
		return direct.mesh
	var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	for node_obj in meshes:
		var mesh_instance: MeshInstance3D = node_obj as MeshInstance3D
		if mesh_instance != null and mesh_instance.mesh != null:
			return mesh_instance.mesh
	return null


func _resolve_output_batch_info(source_path: String, output_options: Dictionary = {}) -> Dictionary:
	if source_path.is_empty():
		return {"ok": false, "error": "Source mesh path is missing."}
	if not source_path.begins_with("res://"):
		return {"ok": false, "error": "Source path must live under res://. Got: %s" % source_path}
	var asset_dir := source_path.get_base_dir()
	var asset_base := source_path.get_file().get_basename()
	if asset_dir.is_empty() or asset_base.is_empty():
		return {"ok": false, "error": "Could not derive an output folder from %s." % source_path}
	var output_root_dir := asset_dir.path_join("_sliced_meshes").path_join(asset_base)
	var preferred_batch_name := str(output_options.get("preferred_batch_name", "")).strip_edges()
	var batch_index: int = 0
	var batch_name: String = ""
	if preferred_batch_name.is_empty():
		batch_index = _next_batch_index(output_root_dir)
		batch_name = "%03d" % batch_index
	else:
		if not _is_valid_fixed_batch_name(preferred_batch_name):
			return {"ok": false, "error": "Invalid preferred slice batch name: %s." % preferred_batch_name}
		batch_name = preferred_batch_name
		batch_index = int(preferred_batch_name)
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


func _is_valid_fixed_batch_name(value: String) -> bool:
	if value.length() != 3:
		return false
	for i in range(value.length()):
		var ch: String = value.substr(i, 1)
		if ch < "0" or ch > "9":
			return false
	return true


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
		return {"ok": false, "error": "Source mesh has no triangle vertices to slice."}
	return {
		"ok": true,
		"min": min_point,
		"max": max_point,
	}


func _compute_cell_size(min_point: Vector3, max_point: Vector3, slice_counts: Vector3i) -> Vector3:
	var size := max_point - min_point
	return Vector3(
		maxf(size.x / float(maxi(slice_counts.x, 1)), 0.0001),
		maxf(size.y / float(maxi(slice_counts.y, 1)), 0.0001),
		maxf(size.z / float(maxi(slice_counts.z, 1)), 0.0001)
	)


func _surface_indices(arrays: Array, vertex_count: int) -> PackedInt32Array:
	if arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return arrays[Mesh.ARRAY_INDEX]
	var indices := PackedInt32Array()
	indices.resize(vertex_count)
	for index in range(vertex_count):
		indices[index] = index
	return indices


func _slice_coords_for_point(point: Vector3, min_point: Vector3, cell_size: Vector3, slice_counts: Vector3i) -> Vector3i:
	var gx := clampi(int(floor((point.x - min_point.x) / cell_size.x)), 0, slice_counts.x - 1)
	var gy := clampi(int(floor((point.y - min_point.y) / cell_size.y)), 0, slice_counts.y - 1)
	var gz := clampi(int(floor((point.z - min_point.z) / cell_size.z)), 0, slice_counts.z - 1)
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


func _resolve_surface_material(source_mesh: Mesh, surface_index: int) -> Material:
	if source_mesh != null and surface_index >= 0 and surface_index < source_mesh.get_surface_count():
		return source_mesh.surface_get_material(surface_index)
	return null


func _expand_paths(paths: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for path in paths:
		if path.ends_with(".import") or path.ends_with(".uid"):
			continue
		if _is_resource_dir(path):
			_collect_resource_files_recursive(path, out)
		else:
			out.append(path)
	return out


func _is_resource_dir(path: String) -> bool:
	if path.is_empty():
		return false
	var abs_path: String = ProjectSettings.globalize_path(path)
	return DirAccess.dir_exists_absolute(abs_path)


func _collect_resource_files_recursive(dir_path: String, out: PackedStringArray) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var name: String = dir.get_next()
		if name.is_empty():
			break
		if name.begins_with("."):
			continue
		var full_path: String = dir_path.path_join(name)
		if dir.current_is_dir():
			_collect_resource_files_recursive(full_path, out)
		else:
			if full_path.ends_with(".import") or full_path.ends_with(".uid"):
				continue
			out.append(full_path)
	dir.list_dir_end()


func _refresh_path(path: String, editor_iface: EditorInterface) -> void:
	if editor_iface == null:
		return
	var fs: EditorFileSystem = editor_iface.get_resource_filesystem()
	if fs == null:
		return
	fs.update_file(path)


func _get_mesh_obj_helper() -> RefCounted:
	if _mesh_obj_helper == null:
		_mesh_obj_helper = MeshObjHelperScript.new()
	return _mesh_obj_helper


func _ensure_directory(path: String) -> String:
	var absolute_path := ProjectSettings.globalize_path(path)
	var dir_error := DirAccess.make_dir_recursive_absolute(absolute_path)
	if dir_error != OK:
		return "Failed to create directory %s: %s" % [path, error_string(dir_error)]
	return ""
