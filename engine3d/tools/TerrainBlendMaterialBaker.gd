@tool
extends RefCounted
class_name TerrainBlendMaterialBaker

const COMMIT_MODE_APPLY_SCENE_SURFACE := "apply_scene_surface"
const SELECTED_MESH_BAKER_SCRIPT: GDScript = preload("res://engine3d/tools/SelectedMeshTextureBaker.gd")
const DEFAULT_PREVIEW_TEMPLATE_SIZE := 512
const DEFAULT_ALBEDO := Color(1.0, 1.0, 1.0, 1.0)
const DEFAULT_NORMAL := Color(0.5, 0.5, 1.0, 1.0)
const DEFAULT_ORM := Color(1.0, 1.0, 0.0, 1.0)
const EPSILON := 0.000001


func create_default_options() -> Dictionary:
	return {
		"output_root": "res://assets/materials/baked",
		"fallback_texture_size": Vector2i(1024, 1024),
		"output_scale": 1,
	}


func bake_to_directory(host: Node, source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, target_node: Node3D, surface_index: int, output_directory: String, output_basename: String, fallback_texture_size: Vector2i, output_scale: int = 1, apply_baked_material_to_target: bool = true) -> Dictionary:
	var validation_error := _validate_inputs(host, source_material, target_node, surface_index, output_directory, output_basename, fallback_texture_size, output_scale)
	if not validation_error.is_empty():
		return {"ok": false, "error": validation_error}
	var preview_job := {
		"label": "%s surface %d" % [_describe_target_node(target_node), surface_index],
		"mesh_instance": target_node,
		"surface_index": surface_index,
		"source_material": source_material,
		"output_basename": output_basename,
		"options": {
			"output_root": output_directory,
			"fallback_texture_size": fallback_texture_size,
			"output_scale": output_scale,
			"commit_mode": COMMIT_MODE_APPLY_SCENE_SURFACE if apply_baked_material_to_target else "save_only",
		},
	}
	var preview := build_preview(preview_job)
	if not bool(preview.get("ok", false)):
		return {
			"ok": false,
			"error": "\n".join(preview.get("summary", {}).get("lines", PackedStringArray(["Terrain blend preview failed."]))),
		}
	var commit_summary := commit_preview(preview)
	if not bool(commit_summary.get("ok", false)):
		return {
			"ok": false,
			"error": "\n".join(commit_summary.get("lines", PackedStringArray(["Terrain blend commit failed."]))),
		}
	var prepared: Dictionary = preview.get("prepared_commit", {})
	var paths: Dictionary = prepared.get("paths", {})
	return {
		"ok": true,
		"albedo_path": str(paths.get("albedo", "")),
		"normal_path": str(paths.get("normal", "")),
		"orm_path": str(paths.get("orm", "")),
		"blend_path": str(paths.get("blend", "")),
		"material_path": str(paths.get("material", "")),
		"material": prepared.get("material", null),
		"texture_size": prepared.get("texture_size", fallback_texture_size),
	}


func build_preview(job: Dictionary, preview_overrides: Dictionary = {}) -> Dictionary:
	var config := _resolve_options(job.get("options", {}))
	for key in preview_overrides.keys():
		config[key] = preview_overrides[key]
	config["commit_mode"] = str(config.get("commit_mode", job.get("default_commit_mode", COMMIT_MODE_APPLY_SCENE_SURFACE)))

	var summary := _create_summary(str(job.get("label", "Terrain Blend Bake Preview")))
	var target_node: Node3D = job.get("mesh_instance", null)
	var surface_index: int = int(job.get("surface_index", -1))
	var source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial = job.get("source_material", null)
	var output_directory := str(config.get("output_root", job.get("output_root", ""))).strip_edges()
	var output_basename := str(job.get("output_basename", "")).strip_edges()
	if output_basename.is_empty():
		output_basename = _build_fallback_output_basename(target_node, surface_index, source_material)
	if source_material == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Source terrain blend material was null.")
		return {"ok": false, "summary": _finish_summary(summary)}
	if target_node == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Target node was null.")
		return {"ok": false, "summary": _finish_summary(summary)}
	var target_mesh: Mesh = _get_target_mesh(target_node)
	if target_mesh == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Target node has no mesh.")
		return {"ok": false, "summary": _finish_summary(summary)}
	if surface_index < 0 or surface_index >= target_mesh.get_surface_count():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Surface index %d is out of range for target mesh." % surface_index)
		return {"ok": false, "summary": _finish_summary(summary)}
	if output_directory.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Output directory is required.")
		return {"ok": false, "summary": _finish_summary(summary)}
	var shared_baker: SelectedMeshTextureBaker = SELECTED_MESH_BAKER_SCRIPT.new()
	var projection_mode: int = int(_get_param(source_material, "projection_mode", 0))
	var source_textures := _gather_source_textures(source_material)
	var external_target := _build_external_bake_target(target_node, surface_index, source_material, output_directory, output_basename)
	var external_preview := shared_baker.build_external_mesh_preview(external_target, {
		"output_root": output_directory,
		"fallback_texture_size": config.get("fallback_texture_size", Vector2i(1024, 1024)),
		"output_scale": int(config.get("output_scale", 1)),
		"unwrap_mode": "auto_atlas" if projection_mode == 0 else "box_axial",
		"edge_dilation_pixels": 8,
		"export_emission": false,
	})
	if not bool(external_preview.get("ok", false)):
		return {
			"ok": false,
			"summary": external_preview.get("summary", _finish_summary(summary)),
		}
	var prepared_surface: Dictionary = _extract_single_surface_preview(external_preview)
	if prepared_surface.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Shared bake pipeline returned no prepared surface preview.")
		return {"ok": false, "summary": _finish_summary(summary)}
	var albedo_image: Image = prepared_surface.get("albedo_image", null)
	var normal_image: Image = prepared_surface.get("normal_image", null)
	var orm_image: Image = prepared_surface.get("orm_image", null)
	var uv_template_image: Image = prepared_surface.get("uv_template_image", null)
	var bake_size := Vector2i.ZERO
	if albedo_image != null:
		bake_size = Vector2i(albedo_image.get_width(), albedo_image.get_height())
	var blend_build := _build_blend_preview_image(
		source_material,
		target_node.global_transform,
		prepared_surface.get("raster_source_arrays", []),
		prepared_surface.get("output_arrays", []),
		bake_size
	)
	if not bool(blend_build.get("ok", false)):
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % str(blend_build.get("error", "Failed to build terrain blend preview mask.")))
		return {"ok": false, "summary": _finish_summary(summary)}
	var blend_image: Image = blend_build.get("blend", null)
	var baked_standard_material: Material = prepared_surface.get("material", null)
	_attach_material_metadata(baked_standard_material, source_material, target_node, surface_index)
	var paths := _build_output_paths(output_directory, output_basename)
	var sample_preview := {
		"uv_template_image": uv_template_image,
		"albedo_image": albedo_image,
		"normal_image": normal_image,
		"orm_image": orm_image,
		"blend_image": blend_image,
		"paths": paths,
	}
	var preview_validation := shared_baker.validate_preview_images(
		sample_preview,
		PackedStringArray(["albedo_image", "normal_image", "orm_image", "blend_image"]),
		PackedStringArray(),
		PackedStringArray(["uv_template_image"])
	)
	if not bool(preview_validation.get("ok", false)):
		var preview_errors: PackedStringArray = preview_validation.get("errors", PackedStringArray())
		summary = shared_baker.build_validation_failure_summary(
			job,
			"channel_output",
			"channel_output",
			"; ".join(preview_errors),
			str(job.get("label", _describe_target_node(target_node)))
		)
		return {"ok": false, "summary": summary}
	summary["succeeded"] = 1
	_summary_append_line(summary, "[OK] Preview built for %s." % str(job.get("label", _describe_target_node(target_node))))
	_summary_append_line(summary, "Bake Size: %s" % str(bake_size))
	_summary_append_line(summary, "Output Root: %s" % output_directory)
	_summary_append_line(summary, "Output Scale: %dx" % int(config.get("output_scale", 1)))
	if source_textures.is_empty():
		_summary_append_warning(summary, "Source-texture inference fell back to the generic bake size.")
	match projection_mode:
		1:
			_summary_append_line(summary, "Projection Mode: Object-space triplanar snapshot")
		2:
			_summary_append_line(summary, "Projection Mode: World-space triplanar snapshot")
			_summary_append_warning(summary, "World-triplanar materials bake as a snapshot of their current placement.")
		_:
			_summary_append_line(summary, "Projection Mode: UV-space to new atlas snapshot")
	_summary_append_line(summary, "Unwrap Mode: %s" % ("Auto Atlas" if projection_mode == 0 else "Box Axial"))
	for warning in preview_validation.get("warnings", PackedStringArray()):
		_summary_append_warning(summary, str(warning))
	for warning_any in prepared_surface.get("warnings", PackedStringArray()):
		_summary_append_warning(summary, str(warning_any))

	return {
		"ok": true,
		"suspect": bool(preview_validation.get("suspect", false)) or bool(prepared_surface.get("suspect", false)),
		"settings": config,
		"summary": _finish_summary(summary),
		"sample_preview": sample_preview,
		"prepared_commit": {
			"job_kind": "terrain_blend_scene_surface",
			"label": str(job.get("label", "Terrain Blend Bake")),
			"target_node": target_node,
			"surface_index": surface_index,
			"source_material": source_material,
			"material": baked_standard_material,
			"albedo_image": albedo_image,
			"normal_image": normal_image,
			"orm_image": orm_image,
			"blend_image": blend_image,
			"uv_template_image": uv_template_image,
			"paths": paths,
			"texture_size": bake_size,
			"commit_mode": str(config.get("commit_mode", COMMIT_MODE_APPLY_SCENE_SURFACE)),
			"suspect": bool(preview_validation.get("suspect", false)) or bool(prepared_surface.get("suspect", false)),
		},
	}


func commit_preview(preview: Dictionary, undo_redo: EditorUndoRedoManager = null, editor_iface: EditorInterface = null) -> Dictionary:
	var summary := _create_summary("Terrain Blend Bake Commit")
	if not bool(preview.get("ok", false)):
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Cannot commit a failed terrain blend preview.")
		return _finish_summary(summary)
	if bool(preview.get("suspect", false)) or bool(preview.get("prepared_commit", {}).get("suspect", false)):
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Cannot commit suspect terrain blend preview outputs. Resolve the flagged channels and rebuild first.")
		return _finish_summary(summary)

	var prepared: Dictionary = preview.get("prepared_commit", {})
	var target_node: Node3D = prepared.get("target_node", null)
	var surface_index: int = int(prepared.get("surface_index", -1))
	var material: Material = prepared.get("material", null)
	var paths: Dictionary = prepared.get("paths", {})
	var output_directory := str(str(paths.get("material", "")).get_base_dir()).strip_edges()
	var dir_error := _ensure_output_directory(output_directory)
	if not dir_error.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % dir_error)
		return _finish_summary(summary)

	var save_errors := PackedStringArray()
	save_errors.append_array(_save_image(prepared.get("albedo_image", null), str(paths.get("albedo", ""))))
	save_errors.append_array(_save_image(prepared.get("normal_image", null), str(paths.get("normal", ""))))
	save_errors.append_array(_save_image(prepared.get("orm_image", null), str(paths.get("orm", ""))))
	save_errors.append_array(_save_image(prepared.get("blend_image", null), str(paths.get("blend", ""))))
	save_errors.append_array(_save_image(prepared.get("uv_template_image", null), str(paths.get("uv_template", ""))))
	var material_path := str(paths.get("material", ""))
	var material_save_error := ResourceSaver.save(material, material_path)
	if material_save_error != OK:
		save_errors.append("Failed to save baked material to %s: %s" % [material_path, error_string(material_save_error)])
	if not save_errors.is_empty():
		summary["failed"] = 1
		for save_error in save_errors:
			_summary_append_line(summary, "[FAIL] %s" % save_error)
		return _finish_summary(summary)

	for created_path_any in paths.values():
		var created_path := str(created_path_any).strip_edges()
		if not created_path.is_empty():
			_summary_append_created_path(summary, created_path)

	if target_node != null and material != null and str(prepared.get("commit_mode", COMMIT_MODE_APPLY_SCENE_SURFACE)) == COMMIT_MODE_APPLY_SCENE_SURFACE:
		_apply_baked_surface_material(target_node, surface_index, material, undo_redo)

	summary["succeeded"] = 1
	_summary_append_line(summary, "[OK] %s surface %d -> %s" % [_describe_target_node(target_node), surface_index, material_path])
	if editor_iface != null and editor_iface.get_resource_filesystem() != null:
		editor_iface.get_resource_filesystem().scan()
	return _finish_summary(summary)


func _build_external_bake_target(target_node: Node3D, surface_index: int, source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, output_directory: String, output_basename: String) -> Dictionary:
	var target_mesh: Mesh = _get_target_mesh(target_node)
	var source_arrays: Array = target_mesh.surface_get_arrays(surface_index)
	var source_primitive: int = target_mesh.surface_get_primitive_type(surface_index)
	var single_surface_mesh := ArrayMesh.new()
	single_surface_mesh.add_surface_from_arrays(source_primitive, source_arrays)
	single_surface_mesh.surface_set_material(0, source_material)
	single_surface_mesh.resource_local_to_scene = true
	var source_path := String(target_mesh.resource_path).strip_edges()
	return {
		"label": "%s surface %d" % [_describe_target_node(target_node), surface_index],
		"mesh": single_surface_mesh,
		"output_root": output_directory,
		"source_id": _sanitize_name(output_basename),
		"source_path": source_path,
		"source_extension": source_path.get_extension().to_lower(),
		"transform": target_node.global_transform,
		"node": null,
	}


func _extract_single_surface_preview(external_preview: Dictionary) -> Dictionary:
	var prepared: Dictionary = external_preview.get("prepared_commit", {})
	var surface_previews_any: Variant = prepared.get("surface_previews", [])
	if not (surface_previews_any is Array):
		return {}
	var surface_previews: Array = surface_previews_any as Array
	if surface_previews.is_empty():
		return {}
	var first_surface_any: Variant = surface_previews[0]
	if first_surface_any is Dictionary:
		return first_surface_any as Dictionary
	return {}


func _build_blend_preview_image(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, transform: Transform3D, raster_source_arrays: Array, output_arrays: Array, bake_size: Vector2i) -> Dictionary:
	if bake_size.x <= 0 or bake_size.y <= 0:
		return {"ok": false, "error": "Blend preview bake size was invalid."}
	if raster_source_arrays.is_empty() or output_arrays.is_empty():
		return {"ok": false, "error": "Blend preview requires rewritten raster source arrays and output arrays."}
	if raster_source_arrays.size() <= Mesh.ARRAY_VERTEX or not (raster_source_arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
		return {"ok": false, "error": "Blend preview raster source has no vertex array."}
	if output_arrays.size() <= Mesh.ARRAY_TEX_UV or not (output_arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array):
		return {"ok": false, "error": "Blend preview output arrays have no bake UVs."}
	var vertices: PackedVector3Array = raster_source_arrays[Mesh.ARRAY_VERTEX]
	var baked_uvs: PackedVector2Array = output_arrays[Mesh.ARRAY_TEX_UV]
	if vertices.is_empty() or baked_uvs.is_empty() or vertices.size() != baked_uvs.size():
		return {"ok": false, "error": "Blend preview vertex/bake UV arrays were empty or mismatched."}
	var normals := PackedVector3Array()
	if raster_source_arrays.size() > Mesh.ARRAY_NORMAL and raster_source_arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
		normals = raster_source_arrays[Mesh.ARRAY_NORMAL]
	var vertex_states: Array = []
	vertex_states.resize(vertices.size())
	for i in range(vertices.size()):
		var local_position: Vector3 = vertices[i]
		var local_normal := Vector3.UP
		if i < normals.size():
			local_normal = (normals[i] as Vector3).normalized()
		var world_position: Vector3 = transform * local_position
		var world_normal := (transform.basis * local_normal).normalized()
		vertex_states[i] = {
			"local_position": local_position,
			"world_position": world_position,
			"world_normal": world_normal,
			"bake_uv": baked_uvs[i],
		}
	var indices := PackedInt32Array()
	if output_arrays.size() > Mesh.ARRAY_INDEX and output_arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		indices = output_arrays[Mesh.ARRAY_INDEX]
	if indices.is_empty():
		indices.resize(vertices.size())
		for i in range(vertices.size()):
			indices[i] = i
	var blend_image := Image.create(bake_size.x, bake_size.y, false, Image.FORMAT_RGBA8)
	blend_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	for tri_start in range(0, indices.size(), 3):
		if tri_start + 2 >= indices.size():
			break
		var i0: int = indices[tri_start]
		var i1: int = indices[tri_start + 1]
		var i2: int = indices[tri_start + 2]
		if i0 < 0 or i1 < 0 or i2 < 0:
			continue
		if i0 >= vertex_states.size() or i1 >= vertex_states.size() or i2 >= vertex_states.size():
			continue
		_rasterize_blend_triangle(source_material, vertex_states[i0], vertex_states[i1], vertex_states[i2], bake_size, blend_image)
	return {"ok": true, "blend": blend_image}


func _rasterize_blend_triangle(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, v0: Dictionary, v1: Dictionary, v2: Dictionary, bake_size: Vector2i, blend_image: Image) -> void:
	var uv0: Vector2 = v0.get("bake_uv", Vector2.ZERO)
	var uv1: Vector2 = v1.get("bake_uv", Vector2.ZERO)
	var uv2: Vector2 = v2.get("bake_uv", Vector2.ZERO)
	var p0 := Vector2(uv0.x * float(bake_size.x - 1), uv0.y * float(bake_size.y - 1))
	var p1 := Vector2(uv1.x * float(bake_size.x - 1), uv1.y * float(bake_size.y - 1))
	var p2 := Vector2(uv2.x * float(bake_size.x - 1), uv2.y * float(bake_size.y - 1))
	var area := _edge_function(p0, p1, p2)
	if absf(area) <= EPSILON:
		return
	var min_x: int = maxi(0, int(floor(minf(p0.x, minf(p1.x, p2.x)))))
	var max_x: int = mini(bake_size.x - 1, int(ceil(maxf(p0.x, maxf(p1.x, p2.x)))))
	var min_y: int = maxi(0, int(floor(minf(p0.y, minf(p1.y, p2.y)))))
	var max_y: int = mini(bake_size.y - 1, int(ceil(maxf(p0.y, maxf(p1.y, p2.y)))))
	for py in range(min_y, max_y + 1):
		for px in range(min_x, max_x + 1):
			var sample_point := Vector2(float(px) + 0.5, float(py) + 0.5)
			var w0 := _edge_function(p1, p2, sample_point)
			var w1 := _edge_function(p2, p0, sample_point)
			var w2 := _edge_function(p0, p1, sample_point)
			var inside := (w0 >= -EPSILON and w1 >= -EPSILON and w2 >= -EPSILON) or (w0 <= EPSILON and w1 <= EPSILON and w2 <= EPSILON)
			if not inside:
				continue
			var bary := Vector3(w0 / area, w1 / area, w2 / area)
			var local_position: Vector3 = (v0.get("local_position", Vector3.ZERO) as Vector3) * bary.x + (v1.get("local_position", Vector3.ZERO) as Vector3) * bary.y + (v2.get("local_position", Vector3.ZERO) as Vector3) * bary.z
			var world_position: Vector3 = (v0.get("world_position", Vector3.ZERO) as Vector3) * bary.x + (v1.get("world_position", Vector3.ZERO) as Vector3) * bary.y + (v2.get("world_position", Vector3.ZERO) as Vector3) * bary.z
			var world_normal: Vector3 = ((v0.get("world_normal", Vector3.UP) as Vector3) * bary.x + (v1.get("world_normal", Vector3.UP) as Vector3) * bary.y + (v2.get("world_normal", Vector3.UP) as Vector3) * bary.z).normalized()
			var slope_factor := _slope_factor_from_normal(source_material, world_normal)
			var altitude_sample: float = local_position.y + _get_float_param(source_material, "altitude_world_offset", 0.0)
			if bool(_get_param(source_material, "use_world_altitude", true)):
				altitude_sample = world_position.y + _get_float_param(source_material, "altitude_world_offset", 0.0)
			var altitude_factor := _altitude_factor_from_height(source_material, altitude_sample)
			var blend := _compute_blend_factor(source_material, slope_factor, altitude_factor)
			var encoded := Color(blend, blend, blend, 1.0)
			blend_image.set_pixel(px, py, encoded)


func _rasterize_surface(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, target_node: Node3D, surface_arrays: Array, source_textures: Dictionary, bake_size: Vector2i) -> Dictionary:
	var vertices_variant: Variant = surface_arrays[Mesh.ARRAY_VERTEX]
	var normals_variant: Variant = surface_arrays[Mesh.ARRAY_NORMAL]
	var uvs_variant: Variant = surface_arrays[Mesh.ARRAY_TEX_UV]
	if not (vertices_variant is PackedVector3Array):
		return {"ok": false, "error": "Target surface has no vertex array."}
	if not (uvs_variant is PackedVector2Array):
		return {"ok": false, "error": "Target surface has no UV array."}

	var vertices: PackedVector3Array = vertices_variant
	var normals: PackedVector3Array = PackedVector3Array()
	if normals_variant is PackedVector3Array:
		normals = normals_variant
	var uvs: PackedVector2Array = uvs_variant
	if vertices.is_empty() or uvs.is_empty():
		return {"ok": false, "error": "Target surface has no vertices or UVs."}

	var world_basis: Basis = target_node.global_transform.basis
	var world_transform: Transform3D = target_node.global_transform
	var origin_y: float = target_node.global_transform.origin.y
	var shared_baker: SelectedMeshTextureBaker = SELECTED_MESH_BAKER_SCRIPT.new()

	var vertex_states: Array = []
	vertex_states.resize(vertices.size())
	for i in range(vertices.size()):
		var local_position: Vector3 = vertices[i]
		var world_normal: Vector3 = Vector3.UP
		if i < normals.size():
			world_normal = (world_basis * normals[i]).normalized()
		var slope_factor := _slope_factor_from_normal(source_material, world_normal)
		var altitude_sample: float = local_position.y + _get_float_param(source_material, "altitude_world_offset", 0.0)
		if bool(_get_param(source_material, "use_world_altitude", true)):
			altitude_sample += origin_y
		var altitude_factor := _altitude_factor_from_height(source_material, altitude_sample)
		var blend := _compute_blend_factor(source_material, slope_factor, altitude_factor)
		vertex_states[i] = {
			"local_position": local_position,
			"world_position": world_transform * local_position,
			"world_normal": world_normal,
			"source_uv": uvs[i],
			"output_uv": uvs[i],
			"blend": blend,
		}

	var albedo_image := Image.create(bake_size.x, bake_size.y, false, Image.FORMAT_RGBA8)
	var normal_image := Image.create(bake_size.x, bake_size.y, false, Image.FORMAT_RGBA8)
	var orm_image := Image.create(bake_size.x, bake_size.y, false, Image.FORMAT_RGBA8)
	var blend_image := Image.create(bake_size.x, bake_size.y, false, Image.FORMAT_RGBA8)
	albedo_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	normal_image.fill(Color(0.5, 0.5, 1.0, 0.0))
	orm_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	blend_image.fill(Color(0.0, 0.0, 0.0, 0.0))

	var coverage := PackedInt32Array()
	coverage.resize(bake_size.x * bake_size.y)
	var normal_scale_sum := PackedFloat32Array()
	normal_scale_sum.resize(bake_size.x * bake_size.y)

	var indices: PackedInt32Array = PackedInt32Array()
	var indices_variant: Variant = surface_arrays[Mesh.ARRAY_INDEX]
	if indices_variant is PackedInt32Array:
		indices = indices_variant
	if indices.is_empty():
		indices.resize(vertices.size())
		for i in range(vertices.size()):
			indices[i] = i

	for tri_start in range(0, indices.size(), 3):
		if tri_start + 2 >= indices.size():
			break
		var i0: int = indices[tri_start]
		var i1: int = indices[tri_start + 1]
		var i2: int = indices[tri_start + 2]
		if i0 < 0 or i1 < 0 or i2 < 0:
			continue
		if i0 >= vertex_states.size() or i1 >= vertex_states.size() or i2 >= vertex_states.size():
			continue
		_rasterize_triangle(source_material, vertex_states[i0], vertex_states[i1], vertex_states[i2], bake_size, albedo_image, normal_image, orm_image, blend_image, coverage, normal_scale_sum, shared_baker)

	var accumulated_normal_scale: float = 0.0
	var written_pixels: int = 0
	for value in normal_scale_sum:
		if value <= 0.0:
			continue
		accumulated_normal_scale += value
		written_pixels += 1
	var blended_normal_scale := 1.0
	if written_pixels > 0:
		blended_normal_scale = accumulated_normal_scale / float(written_pixels)

	return {
		"ok": true,
		"albedo": albedo_image,
		"normal": normal_image,
		"orm": orm_image,
		"blend": blend_image,
		"normal_scale": blended_normal_scale,
	}


func _rasterize_triangle(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, v0: Dictionary, v1: Dictionary, v2: Dictionary, bake_size: Vector2i, albedo_image: Image, normal_image: Image, orm_image: Image, blend_image: Image, coverage: PackedInt32Array, normal_scale_sum: PackedFloat32Array, shared_baker: SelectedMeshTextureBaker) -> void:
	var uv0: Vector2 = v0.get("output_uv", Vector2.ZERO)
	var uv1: Vector2 = v1.get("output_uv", Vector2.ZERO)
	var uv2: Vector2 = v2.get("output_uv", Vector2.ZERO)
	var p0 := Vector2(uv0.x * float(bake_size.x - 1), uv0.y * float(bake_size.y - 1))
	var p1 := Vector2(uv1.x * float(bake_size.x - 1), uv1.y * float(bake_size.y - 1))
	var p2 := Vector2(uv2.x * float(bake_size.x - 1), uv2.y * float(bake_size.y - 1))
	var area := _edge_function(p0, p1, p2)
	if absf(area) <= EPSILON:
		return
	var world_p0: Vector3 = v0.get("world_position", Vector3.ZERO)
	var world_p1: Vector3 = v1.get("world_position", Vector3.ZERO)
	var world_p2: Vector3 = v2.get("world_position", Vector3.ZERO)
	var fallback_normal := ((world_p1 - world_p0).cross(world_p2 - world_p0)).normalized()
	var source_basis: Dictionary = shared_baker.call(
		"_build_triangle_basis",
		world_p0,
		world_p1,
		world_p2,
		v0.get("source_uv", Vector2.ZERO),
		v1.get("source_uv", Vector2.ZERO),
		v2.get("source_uv", Vector2.ZERO),
		fallback_normal
	)
	var output_basis: Dictionary = shared_baker.call(
		"_build_triangle_basis",
		world_p0,
		world_p1,
		world_p2,
		uv0,
		uv1,
		uv2,
		fallback_normal
	)
	var min_x: int = maxi(0, int(floor(minf(p0.x, minf(p1.x, p2.x)))))
	var max_x: int = mini(bake_size.x - 1, int(ceil(maxf(p0.x, maxf(p1.x, p2.x)))))
	var min_y: int = maxi(0, int(floor(minf(p0.y, minf(p1.y, p2.y)))))
	var max_y: int = mini(bake_size.y - 1, int(ceil(maxf(p0.y, maxf(p1.y, p2.y)))))

	for py in range(min_y, max_y + 1):
		for px in range(min_x, max_x + 1):
			var sample_point := Vector2(float(px) + 0.5, float(py) + 0.5)
			var w0 := _edge_function(p1, p2, sample_point)
			var w1 := _edge_function(p2, p0, sample_point)
			var w2 := _edge_function(p0, p1, sample_point)
			var inside := (w0 >= -EPSILON and w1 >= -EPSILON and w2 >= -EPSILON) or (w0 <= EPSILON and w1 <= EPSILON and w2 <= EPSILON)
			if not inside:
				continue
			var bary := Vector3(w0 / area, w1 / area, w2 / area)
			var sample_state := {
				"local_position": (v0.get("local_position", Vector3.ZERO) as Vector3) * bary.x + (v1.get("local_position", Vector3.ZERO) as Vector3) * bary.y + (v2.get("local_position", Vector3.ZERO) as Vector3) * bary.z,
				"world_position": world_p0 * bary.x + world_p1 * bary.y + world_p2 * bary.z,
				"world_normal": ((v0.get("world_normal", Vector3.UP) as Vector3) * bary.x + (v1.get("world_normal", Vector3.UP) as Vector3) * bary.y + (v2.get("world_normal", Vector3.UP) as Vector3) * bary.z).normalized(),
				"source_uv": (v0.get("source_uv", Vector2.ZERO) as Vector2) * bary.x + (v1.get("source_uv", Vector2.ZERO) as Vector2) * bary.y + (v2.get("source_uv", Vector2.ZERO) as Vector2) * bary.z,
			}
			var blend := clampf(float(v0.get("blend", 0.0)) * bary.x + float(v1.get("blend", 0.0)) * bary.y + float(v2.get("blend", 0.0)) * bary.z, 0.0, 1.0)
			var sample_a: Dictionary = shared_baker.call("_sample_terrain_submaterial", source_material, "a", sample_state, source_basis)
			var sample_b: Dictionary = shared_baker.call("_sample_terrain_submaterial", source_material, "b", sample_state, source_basis)
			var albedo_a: Color = sample_a.get("albedo", DEFAULT_ALBEDO)
			var albedo_b: Color = sample_b.get("albedo", DEFAULT_ALBEDO)
			var orm_a: Color = sample_a.get("orm", DEFAULT_ORM)
			var orm_b: Color = sample_b.get("orm", DEFAULT_ORM)
			var world_normal_a: Vector3 = sample_a.get("world_normal", sample_state.get("world_normal", Vector3.UP))
			var world_normal_b: Vector3 = sample_b.get("world_normal", sample_state.get("world_normal", Vector3.UP))
			var final_albedo := _blend_albedo_mode(source_material, albedo_a, albedo_b, blend)
			var final_orm := orm_a.lerp(orm_b, blend)
			var mixed_world_normal := (world_normal_a.lerp(world_normal_b, blend)).normalized()
			var final_roughness := clampf(orm_a.g * (1.0 - blend) + orm_b.g * blend, 0.0, 1.0)
			var final_metallic := 0.0
			var output_roughness := final_roughness
			var normal_scale := lerpf(_get_float_param(source_material, "normal_scale_a", 1.0), _get_float_param(source_material, "normal_scale_b", 1.0), blend)
			var tangent_normal: Vector3 = shared_baker.call("_world_normal_to_tangent", mixed_world_normal, output_basis)
			var normal_encoded := Color(tangent_normal.x * 0.5 + 0.5, tangent_normal.y * 0.5 + 0.5, tangent_normal.z * 0.5 + 0.5, 1.0)
			var orm_encoded := Color(clampf(final_orm.r, 0.0, 1.0), output_roughness, final_metallic, 1.0)
			var blend_encoded := Color(blend, blend, blend, 1.0)
			albedo_image.set_pixel(px, py, Color(final_albedo.r, final_albedo.g, final_albedo.b, 1.0))
			normal_image.set_pixel(px, py, normal_encoded)
			orm_image.set_pixel(px, py, orm_encoded)
			blend_image.set_pixel(px, py, blend_encoded)
			var flat_index := py * bake_size.x + px
			coverage[flat_index] += 1
			normal_scale_sum[flat_index] = normal_scale


func _edge_function(a: Vector2, b: Vector2, c: Vector2) -> float:
	return (c.x - a.x) * (b.y - a.y) - (c.y - a.y) * (b.x - a.x)


func _compute_blend_factor(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, slope_factor: float, altitude_factor: float) -> float:
	var slope_influence := _get_float_param(source_material, "slope_influence", 1.0)
	var altitude_influence := _get_float_param(source_material, "altitude_influence", 0.0)
	var total_influence := maxf(slope_influence + altitude_influence, 0.0001)
	var blend := (slope_factor * slope_influence + altitude_factor * altitude_influence) / total_influence
	return clampf(blend + _get_float_param(source_material, "blend_bias", 0.0), 0.0, 1.0)


func _slope_factor_from_normal(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, world_normal: Vector3) -> float:
	var up_dot := clampf(absf(world_normal.normalized().y), 0.0, 1.0)
	var slope_degrees := rad_to_deg(acos(up_dot))
	var factor := smoothstep(_get_float_param(source_material, "slope_start_degrees", 25.0), _get_float_param(source_material, "slope_end_degrees", 55.0), slope_degrees)
	if bool(_get_param(source_material, "invert_slope", false)):
		return 1.0 - factor
	return factor


func _altitude_factor_from_height(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, height_value: float) -> float:
	var factor := smoothstep(_get_float_param(source_material, "altitude_start", 0.0), _get_float_param(source_material, "altitude_end", 10.0), height_value)
	if bool(_get_param(source_material, "invert_altitude", false)):
		return 1.0 - factor
	return factor


func _blend_albedo_mode(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, albedo_a: Color, albedo_b: Color, blend: float) -> Color:
	var mode: int = int(_get_param(source_material, "albedo_blend_mode", 0))
	var t := clampf(blend, 0.0, 1.0)
	match mode:
		1:
			return Color(
				clampf(albedo_a.r + albedo_b.r * t, 0.0, 1.0),
				clampf(albedo_a.g + albedo_b.g * t, 0.0, 1.0),
				clampf(albedo_a.b + albedo_b.b * t, 0.0, 1.0),
				clampf(lerpf(albedo_a.a, maxf(albedo_a.a, albedo_b.a), t), 0.0, 1.0)
			)
		2:
			return Color(
				clampf(albedo_a.r - albedo_b.r * t, 0.0, 1.0),
				clampf(albedo_a.g - albedo_b.g * t, 0.0, 1.0),
				clampf(albedo_a.b - albedo_b.b * t, 0.0, 1.0),
				clampf(lerpf(albedo_a.a, minf(albedo_a.a, 1.0 - albedo_b.a), t), 0.0, 1.0)
			)
		3:
			return Color(
				lerpf(albedo_a.r, albedo_a.r * albedo_b.r, t),
				lerpf(albedo_a.g, albedo_a.g * albedo_b.g, t),
				lerpf(albedo_a.b, albedo_a.b * albedo_b.b, t),
				lerpf(albedo_a.a, albedo_a.a * albedo_b.a, t)
			)
		4:
			var weight_a := (1.0 - t) * maxf(albedo_a.a, 0.0001)
			var weight_b := t * maxf(albedo_b.a, 0.0001)
			var total_weight := maxf(weight_a + weight_b, 0.0001)
			return Color(
				clampf((albedo_a.r * weight_a + albedo_b.r * weight_b) / total_weight, 0.0, 1.0),
				clampf((albedo_a.g * weight_a + albedo_b.g * weight_b) / total_weight, 0.0, 1.0),
				clampf((albedo_a.b * weight_a + albedo_b.b * weight_b) / total_weight, 0.0, 1.0),
				clampf(weight_a + weight_b, 0.0, 1.0)
			)
		_:
			return albedo_a.lerp(albedo_b, t)


func _sample_material_albedo(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, source_textures: Dictionary, suffix: String, base_uv: Vector2) -> Color:
	var uv := _apply_uv(source_material, base_uv, suffix)
	var texture_data: Dictionary = source_textures.get("albedo_texture_%s" % suffix, {})
	var color := _sample_texture_repeat(texture_data, uv, DEFAULT_ALBEDO)
	var tint := _get_color_param(source_material, "albedo_tint_%s" % suffix, Color.WHITE)
	return Color(color.r * tint.r, color.g * tint.g, color.b * tint.b, 1.0)


func _sample_material_normal(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, source_textures: Dictionary, suffix: String, base_uv: Vector2) -> Vector3:
	var uv := _apply_uv(source_material, base_uv, suffix)
	var texture_data: Dictionary = source_textures.get("normal_texture_%s" % suffix, {})
	var color := _sample_texture_repeat(texture_data, uv, DEFAULT_NORMAL)
	return Vector3(color.r * 2.0 - 1.0, color.g * 2.0 - 1.0, color.b * 2.0 - 1.0).normalized()


func _sample_material_orm(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, source_textures: Dictionary, suffix: String, base_uv: Vector2) -> Color:
	var uv := _apply_uv(source_material, base_uv, suffix)
	var texture_data: Dictionary = source_textures.get("orm_texture_%s" % suffix, {})
	return _sample_texture_repeat(texture_data, uv, DEFAULT_ORM)


func _apply_uv(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, base_uv: Vector2, suffix: String) -> Vector2:
	var scale_variant: Variant = _get_param(source_material, "uv_scale_%s" % suffix, Vector2.ONE)
	var offset_variant: Variant = _get_param(source_material, "uv_offset_%s" % suffix, Vector2.ZERO)
	var scale := Vector2.ONE
	var offset := Vector2.ZERO
	if scale_variant is Vector2:
		scale = scale_variant
	if offset_variant is Vector2:
		offset = offset_variant
	return base_uv * scale + offset


func _sample_texture_repeat(texture_data: Dictionary, uv: Vector2, default_color: Color) -> Color:
	if texture_data.is_empty():
		return default_color
	var image: Image = texture_data.get("image", null)
	if image == null or image.is_empty():
		return default_color
	var wrapped_u := wrapf(uv.x, 0.0, 1.0)
	var wrapped_v := wrapf(uv.y, 0.0, 1.0)
	var px := wrapped_u * float(maxi(image.get_width() - 1, 0))
	var py := wrapped_v * float(maxi(image.get_height() - 1, 0))
	return _sample_image_bilinear(image, px, py)


func _sample_image_bilinear(image: Image, px: float, py: float) -> Color:
	var width := image.get_width()
	var height := image.get_height()
	if width <= 0 or height <= 0:
		return Color.BLACK
	var x0 := clampi(int(floor(px)), 0, width - 1)
	var y0 := clampi(int(floor(py)), 0, height - 1)
	var x1 := clampi(x0 + 1, 0, width - 1)
	var y1 := clampi(y0 + 1, 0, height - 1)
	var tx := px - float(x0)
	var ty := py - float(y0)
	var c00 := image.get_pixel(x0, y0)
	var c10 := image.get_pixel(x1, y0)
	var c01 := image.get_pixel(x0, y1)
	var c11 := image.get_pixel(x1, y1)
	var top := c00.lerp(c10, tx)
	var bottom := c01.lerp(c11, tx)
	return top.lerp(bottom, ty)


func _gather_source_textures(source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial) -> Dictionary:
	var out := {}
	for name in ["albedo_texture_a", "albedo_texture_b", "normal_texture_a", "normal_texture_b", "orm_texture_a", "orm_texture_b"]:
		var value: Variant = _get_param(source_material, name, null)
		if value is Texture2D:
			var texture: Texture2D = value as Texture2D
			var image := _get_readable_texture_image(texture)
			if image != null and not image.is_empty():
				out[name] = {
					"texture": texture,
					"image": image,
				}
	return out


func _resolve_bake_size(source_textures: Dictionary, fallback_texture_size: Vector2i, output_scale: int) -> Vector2i:
	var width := maxi(fallback_texture_size.x, 1)
	var height := maxi(fallback_texture_size.y, 1)
	for texture_data_any: Variant in source_textures.values():
		if not (texture_data_any is Dictionary):
			continue
		var texture_data: Dictionary = texture_data_any
		var image: Image = texture_data.get("image", null)
		if image == null or image.is_empty():
			continue
		width = maxi(width, image.get_width())
		height = maxi(height, image.get_height())
	var scale := maxi(output_scale, 1)
	return Vector2i(width * scale, height * scale)


func _get_readable_texture_image(texture: Texture2D) -> Image:
	if texture == null:
		return null
	var image := texture.get_image()
	if image == null or image.is_empty():
		return null
	if image.is_compressed():
		var decompressed := image.duplicate()
		var err: int = decompressed.decompress()
		if err == OK:
			image = decompressed
		else:
			push_warning("TerrainBlendMaterialBaker: failed to decompress texture image for %s" % texture.resource_path)
	if image.is_compressed():
		return null
	if image.get_format() != Image.FORMAT_RGBA8:
		var converted := image.duplicate()
		converted.convert(Image.FORMAT_RGBA8)
		image = converted
	return image


func _get_param(material: ShaderMaterial, name: String, default_value: Variant) -> Variant:
	if material == null:
		return default_value
	var value: Variant = material.get_shader_parameter(name)
	if value == null:
		return default_value
	return value


func _get_float_param(material: ShaderMaterial, name: String, default_value: float) -> float:
	var value: Variant = _get_param(material, name, default_value)
	if value is float:
		return value
	if value is int:
		return float(value)
	return default_value


func _get_color_param(material: ShaderMaterial, name: String, default_value: Color) -> Color:
	var value: Variant = _get_param(material, name, default_value)
	if value is Color:
		return value
	return default_value


func _ensure_output_directory(output_directory: String) -> String:
	var absolute_path := ProjectSettings.globalize_path(output_directory)
	var dir_error := DirAccess.make_dir_recursive_absolute(absolute_path)
	if dir_error != OK:
		return "Failed to create output directory %s: %s" % [output_directory, error_string(dir_error)]
	return ""


func _save_image(image: Image, path: String) -> PackedStringArray:
	var errors := PackedStringArray()
	if image == null:
		errors.append("Image was null while saving %s" % path)
		return errors
	var save_error := image.save_png(ProjectSettings.globalize_path(path))
	if save_error != OK:
		errors.append("Failed to save %s: %s" % [path, error_string(save_error)])
	return errors


func _validate_inputs(host: Node, source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, target_node: Node3D, surface_index: int, output_directory: String, output_basename: String, fallback_texture_size: Vector2i, output_scale: int) -> String:
	if host == null or host.get_tree() == null:
		return "Bake host must be a live node in the scene tree."
	if source_material == null:
		return "Source material is required."
	if target_node == null:
		return "Target node is required."
	var target_mesh: Mesh = _get_target_mesh(target_node)
	if target_mesh == null:
		return "Target node has no mesh."
	if surface_index < 0 or surface_index >= target_mesh.get_surface_count():
		return "Surface index %d is out of range for target mesh." % surface_index
	var arrays: Array = target_mesh.surface_get_arrays(surface_index)
	var projection_mode: int = int(_get_param(source_material, "projection_mode", 0))
	if projection_mode == 0 and (arrays.size() <= Mesh.ARRAY_TEX_UV or arrays[Mesh.ARRAY_TEX_UV] == null):
		return "Target surface %d has no UVs. Bake requires a valid UV layout." % surface_index
	if fallback_texture_size.x <= 0 or fallback_texture_size.y <= 0:
		return "Fallback bake texture size must be positive."
	if output_scale not in [1, 2, 4]:
		return "Bake output scale must be 1, 2, or 4."
	if output_directory.strip_edges().is_empty():
		return "Output directory is required."
	if output_basename.strip_edges().is_empty():
		return "Output basename is required."
	return ""


func _get_target_mesh(target_node: Node3D) -> Mesh:
	if target_node == null:
		return null
	for property_data_any: Variant in target_node.get_property_list():
		if not (property_data_any is Dictionary):
			continue
		var property_data: Dictionary = property_data_any
		if str(property_data.get("name", "")) != "mesh":
			continue
		var mesh_any: Variant = target_node.get("mesh")
		if mesh_any is Mesh:
			return mesh_any as Mesh
		break
	return null


func _resolve_options(options: Dictionary) -> Dictionary:
	var resolved := create_default_options()
	for key in options.keys():
		resolved[key] = options[key]
	var scale := int(resolved.get("output_scale", 1))
	if scale not in [1, 2, 4]:
		resolved["output_scale"] = 1
	return resolved


func _build_output_paths(output_root: String, output_basename: String) -> Dictionary:
	return {
		"albedo": output_root.path_join("%s_albedo.png" % output_basename),
		"normal": output_root.path_join("%s_normal.png" % output_basename),
		"orm": output_root.path_join("%s_orm.png" % output_basename),
		"blend": output_root.path_join("%s_blend_mask.png" % output_basename),
		"uv_template": output_root.path_join("%s_uv_template.png" % output_basename),
		"material": output_root.path_join("%s.tres" % output_basename),
	}


func _attach_material_metadata(material: Material, source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial, target_node: Node3D, surface_index: int) -> void:
	if material == null:
		return
	material.set_meta("terrain_blend_source_material_path", source_material.resource_path)
	material.set_meta("terrain_blend_source_material_name", source_material.resource_name)
	material.set_meta("terrain_blend_source_mesh", _describe_target_node(target_node))
	material.set_meta("terrain_blend_source_surface_index", surface_index)


func _apply_baked_surface_material(target_node: Node3D, surface_index: int, baked_material: Material, undo_redo: EditorUndoRedoManager = null) -> void:
	if target_node == null or baked_material == null or not target_node.has_method("set_surface_override_material"):
		return
	if undo_redo == null:
		target_node.call("set_surface_override_material", surface_index, baked_material)
		return
	var previous_material: Material = null
	if target_node.has_method("get_surface_override_material"):
		var previous_any: Variant = target_node.call("get_surface_override_material", surface_index)
		if previous_any is Material:
			previous_material = previous_any as Material
	undo_redo.create_action("Densetsu: Bake Terrain Blend Material")
	undo_redo.add_do_method(target_node, "set_surface_override_material", surface_index, baked_material)
	undo_redo.add_undo_method(target_node, "set_surface_override_material", surface_index, previous_material)
	undo_redo.commit_action()


func _build_fallback_output_basename(target_node: Node3D, surface_index: int, source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial) -> String:
	var mesh_label := _sanitize_name(_describe_target_node(target_node))
	var material_label := "terrain_blend"
	if source_material != null:
		material_label = _sanitize_name(source_material.get_default_baked_basename())
	return "%s_surface_%d_%s" % [mesh_label, surface_index, material_label]


func _describe_target_node(target_node: Node3D) -> String:
	if target_node == null:
		return "<null>"
	var path := String(target_node.get_path())
	if not path.is_empty():
		return path
	return target_node.name


func _build_uv_template_image(surface_arrays: Array, size: int) -> Image:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.05, 0.05, 0.05, 1.0))
	if surface_arrays.size() <= Mesh.ARRAY_TEX_UV or not (surface_arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array):
		return image
	var uvs: PackedVector2Array = surface_arrays[Mesh.ARRAY_TEX_UV]
	var indices := PackedInt32Array()
	if surface_arrays.size() > Mesh.ARRAY_INDEX and surface_arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		indices = surface_arrays[Mesh.ARRAY_INDEX]
	if indices.is_empty():
		indices.resize(uvs.size())
		for uv_index in range(uvs.size()):
			indices[uv_index] = uv_index
	for tri_start in range(0, indices.size(), 3):
		if tri_start + 2 >= indices.size():
			break
		var i0 := indices[tri_start]
		var i1 := indices[tri_start + 1]
		var i2 := indices[tri_start + 2]
		if i0 < 0 or i1 < 0 or i2 < 0 or i0 >= uvs.size() or i1 >= uvs.size() or i2 >= uvs.size():
			continue
		var edge_color := _chart_color(tri_start / 3)
		var p0 := Vector2(uvs[i0].x * float(size - 1), uvs[i0].y * float(size - 1))
		var p1 := Vector2(uvs[i1].x * float(size - 1), uvs[i1].y * float(size - 1))
		var p2 := Vector2(uvs[i2].x * float(size - 1), uvs[i2].y * float(size - 1))
		_draw_line_on_image(image, p0, p1, edge_color)
		_draw_line_on_image(image, p1, p2, edge_color)
		_draw_line_on_image(image, p2, p0, edge_color)
	return image


func _chart_color(chart_index: int) -> Color:
	var palette := [
		Color(0.92, 0.38, 0.32, 1.0),
		Color(0.31, 0.73, 0.48, 1.0),
		Color(0.29, 0.58, 0.89, 1.0),
		Color(0.92, 0.73, 0.31, 1.0),
		Color(0.67, 0.44, 0.89, 1.0),
		Color(0.29, 0.82, 0.82, 1.0),
	]
	return palette[posmod(chart_index, palette.size())]


func _draw_line_on_image(image: Image, from_point: Vector2, to_point: Vector2, color: Color) -> void:
	var x0 := int(round(from_point.x))
	var y0 := int(round(from_point.y))
	var x1 := int(round(to_point.x))
	var y1 := int(round(to_point.y))
	var dx: int = abs(x1 - x0)
	var dy: int = -abs(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	while true:
		if x0 >= 0 and x0 < image.get_width() and y0 >= 0 and y0 < image.get_height():
			image.set_pixel(x0, y0, color)
		if x0 == x1 and y0 == y1:
			break
		var e2: int = err * 2
		if e2 >= dy:
			err += dy
			x0 += sx
		if e2 <= dx:
			err += dx
			y0 += sy


func _sanitize_name(value: String) -> String:
	var result := value.strip_edges()
	if result.is_empty():
		return "terrain_blend_material"
	for bad in PackedStringArray(["\\", "/", ":", "*", "?", "\"", "<", ">", "|", " "]):
		result = result.replace(bad, "_")
	while result.contains("__"):
		result = result.replace("__", "_")
	result = result.trim_prefix("_").trim_suffix("_")
	if result.is_empty():
		return "terrain_blend_material"
	return result


func _create_summary(label: String) -> Dictionary:
	return {
		"ok": false,
		"label": label,
		"lines": PackedStringArray([label]),
		"succeeded": 0,
		"failed": 0,
		"skipped": 0,
		"warnings": PackedStringArray(),
		"created_paths": PackedStringArray(),
	}


func _summary_append_line(summary: Dictionary, line: String) -> void:
	var lines: PackedStringArray = summary.get("lines", PackedStringArray())
	lines.append(line)
	summary["lines"] = lines


func _summary_append_warning(summary: Dictionary, warning: String) -> void:
	var warnings: PackedStringArray = summary.get("warnings", PackedStringArray())
	warnings.append(warning)
	summary["warnings"] = warnings
	_summary_append_line(summary, "[WARN] %s" % warning)


func _summary_append_created_path(summary: Dictionary, created_path: String) -> void:
	var created_paths: PackedStringArray = summary.get("created_paths", PackedStringArray())
	created_paths.append(created_path)
	summary["created_paths"] = created_paths


func _finish_summary(summary: Dictionary) -> Dictionary:
	summary["ok"] = int(summary.get("failed", 0)) <= 0 and int(summary.get("succeeded", 0)) > 0
	return summary
