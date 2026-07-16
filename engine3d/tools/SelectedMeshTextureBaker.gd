@tool
extends RefCounted
class_name SelectedMeshTextureBaker

const TERRAIN_BLEND_SHADER_PATH := "res://assets/materials/templates/terrain_slope_altitude_two_material.gdshader"
const TERRAIN_BLEND_SHADER := preload(TERRAIN_BLEND_SHADER_PATH)
const TERRAIN_BLEND_WRAPPER_SCRIPT := preload("res://assets/materials/templates/TerrainSlopeAltitudeTwoMaterialShaderMaterial.gd")
const UV_UNWRAPPER_SCRIPT := preload("res://engine3d/tools/SelectedMeshUvUnwrapper.gd")

const DEFAULT_ALBEDO := Color(1.0, 1.0, 1.0, 1.0)
const DEFAULT_NORMAL := Vector3(0.0, 0.0, 1.0)
const DEFAULT_NORMAL_COLOR := Color(0.5, 0.5, 1.0, 1.0)
const DEFAULT_ORM := Color(1.0, 1.0, 0.0, 1.0)
const EPSILON := 0.000001
const UV_MODE_KEEP_EXISTING := "keep_existing_uv1"
const UV_MODE_BOX_AXIAL := "box_axial"
const UV_MODE_AUTO_ATLAS := "auto_atlas"
const COMMIT_MODE_SCENE_LOCAL := "scene_local"
const COMMIT_MODE_OBJ_OVERWRITE := "obj_overwrite"
const COMMIT_MODE_OBJ_VARIANT := "obj_variant"
const COMMIT_MODE_MESH_OVERWRITE := "mesh_overwrite"
const COMMIT_MODE_MESH_VARIANT := "mesh_variant"
const COMMIT_MODE_SCENE_VARIANT := "scene_variant"
const DEFAULT_PREVIEW_TEMPLATE_SIZE := 512
const SUPPORTED_SCENE_EXTENSIONS := ["tscn", "scn", "glb", "gltf", "fbx", "dae", "obj"]
const SUPPORTED_MESH_EXTENSIONS := ["tres", "res"]
const META_SOURCE_PATH := "selected_mesh_bake_source_path"
const META_SOURCE_NODE := "selected_mesh_bake_source_node"
const META_SOURCE_SURFACE := "selected_mesh_bake_source_surface_index"
const META_SOURCE_MATERIAL_PATH := "selected_mesh_bake_source_material_path"
const META_SOURCE_MATERIAL_NAME := "selected_mesh_bake_source_material_name"
const META_PROJECTION_MODE := "selected_mesh_bake_projection_mode"
const META_WORLD_TRIPLANAR_SNAPSHOT := "selected_mesh_bake_world_triplanar_snapshot"

var _texture_image_cache: Dictionary = {}


func create_default_options() -> Dictionary:
	return {
		"scene_output_root": "res://assets/materials/baked_selected",
		"filesystem_output_mode": "sibling_folder",
		"fallback_texture_size": Vector2i(1024, 1024),
		"output_scale": 1,
		"unwrap_padding": 4,
		"edge_dilation_pixels": 8,
		"export_emission": true,
	}


func analyze_scene_nodes(host: Node, target_nodes: Array[Node3D], options: Dictionary) -> Dictionary:
	var config := _resolve_options(options)
	var summary := _create_summary("Scene Selection Analysis")
	var edited_root: Node = _try_get_edited_scene_root(host)
	var unique_nodes := _filter_nodes_to_scene_root(_dedupe_nodes(target_nodes), edited_root)
	if unique_nodes.is_empty():
		_summary_append_line(summary, "[WARN] No selected mesh-compatible scene nodes were provided.")
		return {"ok": false, "jobs": [], "summary": _finish_summary(summary)}

	var scene_root_name := "unsaved_scene"
	var iface_any: Variant = _try_get_editor_interface(host)
	if iface_any is Object and iface_any.has_method("get_edited_scene_root"):
		var scene_root_any: Variant = iface_any.call("get_edited_scene_root")
		if scene_root_any is Node:
			var scene_root: Node = scene_root_any as Node
			var scene_path := String(scene_root.scene_file_path).strip_edges()
			scene_root_name = scene_path.get_file().get_basename() if not scene_path.is_empty() else scene_root.name

	var jobs: Array = []
	for node in unique_nodes:
		var analysis := _analyze_scene_node_job(node, scene_root_name, config)
		if bool(analysis.get("ok", false)):
			jobs.append(analysis.get("job", {}))
			summary["succeeded"] = int(summary.get("succeeded", 0)) + 1
			_summary_append_line(summary, "[OK] %s" % str(analysis.get("label", _describe_node(node))))
		else:
			_merge_summary(summary, analysis.get("summary", {}))
	return {"ok": not jobs.is_empty(), "jobs": jobs, "summary": _finish_summary(summary)}


func analyze_filesystem_paths(selected_paths: PackedStringArray, options: Dictionary) -> Dictionary:
	var config := _resolve_options(options)
	var summary := _create_summary("FileSystem Selection Analysis")
	var jobs: Array = []
	if selected_paths.is_empty():
		_summary_append_line(summary, "[WARN] No FileSystem assets were selected.")
		return {"ok": false, "jobs": [], "summary": _finish_summary(summary)}

	for raw_path in selected_paths:
		var path := String(raw_path).strip_edges()
		if path.is_empty():
			continue
		var analysis := _analyze_filesystem_job(path, config)
		if bool(analysis.get("ok", false)):
			jobs.append(analysis.get("job", {}))
			summary["succeeded"] = int(summary.get("succeeded", 0)) + 1
			_summary_append_line(summary, "[OK] %s" % path)
		else:
			_merge_summary(summary, analysis.get("summary", {}))
	return {"ok": not jobs.is_empty(), "jobs": jobs, "summary": _finish_summary(summary)}


func build_preview(job: Dictionary, preview_overrides: Dictionary = {}) -> Dictionary:
	var config: Dictionary = _resolve_options(job.get("options", {}))
	for key in preview_overrides.keys():
		config[key] = preview_overrides[key]
	config["commit_mode"] = str(config.get("commit_mode", job.get("default_commit_mode", COMMIT_MODE_SCENE_LOCAL)))
	config["unwrap_mode"] = str(config.get("unwrap_mode", job.get("default_unwrap_mode", UV_MODE_AUTO_ATLAS)))
	var uv_unwrapper: SelectedMeshUvUnwrapper = UV_UNWRAPPER_SCRIPT.new()
	if config["unwrap_mode"] == UV_MODE_AUTO_ATLAS and (uv_unwrapper == null or not uv_unwrapper.is_available()):
		return {
			"ok": false,
			"summary": _build_preview_error_summary(job, "Native UV unwrap extension is not loaded."),
		}

	var kind := str(job.get("job_kind", ""))
	match kind:
		"scene_node", "mesh_resource":
			return _build_mesh_job_preview(job, config, uv_unwrapper)
		"scene_asset":
			return _build_scene_asset_preview(job, config, uv_unwrapper)
	return {
		"ok": false,
		"summary": _build_preview_error_summary(job, "Unsupported preview job kind: %s" % kind),
	}


func build_external_mesh_preview(target: Dictionary, preview_overrides: Dictionary = {}) -> Dictionary:
	var config: Dictionary = _resolve_options(preview_overrides)
	config["commit_mode"] = COMMIT_MODE_SCENE_LOCAL
	var uv_unwrapper: SelectedMeshUvUnwrapper = UV_UNWRAPPER_SCRIPT.new()
	if str(config.get("unwrap_mode", UV_MODE_AUTO_ATLAS)) == UV_MODE_AUTO_ATLAS and (uv_unwrapper == null or not uv_unwrapper.is_available()):
		return {
			"ok": false,
			"summary": _build_preview_error_summary(target, "Native UV unwrap extension is not loaded."),
		}
	var mesh: Mesh = target.get("mesh", null)
	if mesh == null:
		return {"ok": false, "summary": _build_preview_error_summary(target, "Target mesh was null.")}
	var job := {
		"job_kind": "mesh_resource",
		"label": str(target.get("label", "External Mesh")),
		"source_path": str(target.get("source_path", "")),
		"source_extension": str(target.get("source_extension", "")),
		"output_root": str(target.get("output_root", "")),
		"default_commit_mode": COMMIT_MODE_SCENE_LOCAL,
		"default_unwrap_mode": str(config.get("unwrap_mode", _determine_default_unwrap_mode(mesh, target.get("node", null), target.get("transform", Transform3D.IDENTITY)))),
	}
	var target_preview := _build_mesh_target_preview(target, job, config, uv_unwrapper)
	if not bool(target_preview.get("ok", false)):
		return {"ok": false, "summary": target_preview.get("summary", _build_preview_error_summary(job, "Preview build failed."))}
	return {
		"ok": true,
		"settings": config,
		"summary": target_preview.get("summary", {}),
		"sample_preview": target_preview.get("sample_preview", {}),
		"prepared_commit": target_preview.get("prepared_commit", {}),
	}


func commit_preview(preview: Dictionary, undo_redo: EditorUndoRedoManager = null, editor_iface: EditorInterface = null) -> Dictionary:
	var summary := _create_summary("Selected Mesh Texture Bake Commit")
	if not bool(preview.get("ok", false)):
		_summary_append_line(summary, "[FAIL] Cannot commit a failed preview.")
		summary["failed"] = 1
		return _finish_summary(summary)
	if bool(preview.get("suspect", false)) or bool(preview.get("prepared_commit", {}).get("suspect", false)):
		_summary_append_line(summary, "[FAIL] Cannot commit suspect preview outputs. Rebuild the preview after resolving the flagged channels.")
		summary["failed"] = 1
		return _finish_summary(summary)
	var prepared: Dictionary = preview.get("prepared_commit", {})
	var kind := str(prepared.get("job_kind", ""))
	var result := {}
	match kind:
		"scene_node", "mesh_resource":
			result = _commit_mesh_preview(prepared, undo_redo, editor_iface)
		"scene_asset":
			result = _commit_scene_asset_preview(prepared)
		_:
			result = {"ok": false, "failed": 1, "lines": PackedStringArray(["[FAIL] Unsupported commit job kind: %s" % kind])}
	_merge_summary(summary, result)
	return _finish_summary(summary)


func save_surface_preview_bundle(surface_preview: Dictionary, output_root: String = "") -> Dictionary:
	return _commit_surface_preview(surface_preview, output_root)


func bake_scene_nodes(host: Node, target_nodes: Array[Node3D], options: Dictionary, undo_redo: EditorUndoRedoManager = null, action_name: String = "Densetsu: Bake Selected Static PBR Meshes") -> Dictionary:
	var analysis := analyze_scene_nodes(host, target_nodes, options)
	var summary := _create_summary("Scene Selection")
	for line in analysis.get("summary", {}).get("lines", PackedStringArray()):
		_summary_append_line(summary, str(line))
	var jobs: Array = analysis.get("jobs", [])
	if jobs.is_empty():
		return _finish_summary(summary)
	var editor_iface: EditorInterface = null
	var editor_iface_any: Variant = _try_get_editor_interface(host)
	if editor_iface_any is EditorInterface:
		editor_iface = editor_iface_any as EditorInterface
	if undo_redo != null:
		undo_redo.create_action(action_name)
	for job in jobs:
		var preview := build_preview(job, {})
		if not bool(preview.get("ok", false)):
			_merge_summary(summary, preview.get("summary", {}))
			continue
		var commit_result := commit_preview(preview, undo_redo, editor_iface)
		_merge_summary(summary, commit_result)
	if undo_redo != null:
		undo_redo.commit_action()
	return _finish_summary(summary)


func _try_get_editor_interface(host: Node) -> Variant:
	if host == null or not host.has_method("get_editor_interface"):
		return null
	return host.call("get_editor_interface")


func _try_get_edited_scene_root(host: Node) -> Node:
	var iface_any: Variant = _try_get_editor_interface(host)
	if iface_any is Object and iface_any.has_method("get_edited_scene_root"):
		var root_any: Variant = iface_any.call("get_edited_scene_root")
		if root_any is Node:
			return root_any as Node
	return null


func bake_filesystem_paths(selected_paths: PackedStringArray, options: Dictionary) -> Dictionary:
	var analysis := analyze_filesystem_paths(selected_paths, options)
	var summary := _create_summary("FileSystem Selection")
	for line in analysis.get("summary", {}).get("lines", PackedStringArray()):
		_summary_append_line(summary, str(line))
	var jobs: Array = analysis.get("jobs", [])
	for job in jobs:
		var preview := build_preview(job, {})
		if not bool(preview.get("ok", false)):
			_merge_summary(summary, preview.get("summary", {}))
			continue
		var commit_result := commit_preview(preview, null, null)
		_merge_summary(summary, commit_result)
	return _finish_summary(summary)


func _build_preview_error_summary(job: Dictionary, message: String) -> Dictionary:
	var summary := _create_summary(str(job.get("label", "Selected Mesh Texture Bake Preview")))
	summary["failed"] = 1
	_summary_append_line(summary, "[FAIL] %s" % message)
	return _finish_summary(summary)


func build_validation_failure_summary(context: Dictionary, failure_code: String, stage: String, message: String, source_label: String = "", debug_log_path: String = "") -> Dictionary:
	var summary := _create_summary(str(context.get("label", "Selected Mesh Texture Bake Preview")))
	summary["failed"] = 1
	summary["failure_code"] = failure_code
	summary["failure_stage"] = stage
	summary["error_text"] = message
	summary["source_target_label"] = source_label if not source_label.is_empty() else str(context.get("label", ""))
	if not debug_log_path.is_empty():
		summary["debug_log_path"] = debug_log_path
	_summary_append_line(summary, "[FAIL][%s/%s] %s" % [failure_code, stage, message])
	if not source_label.is_empty():
		_summary_append_line(summary, "Source Target: %s" % source_label)
	if not debug_log_path.is_empty():
		_summary_append_line(summary, "Debug Log: %s" % debug_log_path)
	return _finish_summary(summary)


func validate_preview_images(sample_preview: Dictionary, required_keys: PackedStringArray, optional_keys: PackedStringArray = PackedStringArray(), allow_uniform_keys: PackedStringArray = PackedStringArray()) -> Dictionary:
	var errors := PackedStringArray()
	var warnings := PackedStringArray()
	var stats := {}
	var suspect := false
	var all_keys := PackedStringArray()
	for key in required_keys:
		if not all_keys.has(key):
			all_keys.append(key)
	for key in optional_keys:
		if not all_keys.has(key):
			all_keys.append(key)
	for key in all_keys:
		var image: Image = sample_preview.get(key, null)
		if image == null or image.is_empty():
			if required_keys.has(key):
				errors.append("%s image is missing or empty." % _preview_channel_label(key))
			continue
		var inspection := _inspect_preview_image(image)
		stats[key] = inspection
		if not bool(inspection.get("ok", false)):
			errors.append("%s image is invalid." % _preview_channel_label(key))
			continue
		if bool(inspection.get("empty", false)):
			errors.append("%s image contains no meaningful pixel content." % _preview_channel_label(key))
			continue
		if bool(inspection.get("uniform", false)) and not allow_uniform_keys.has(key):
			suspect = true
			warnings.append("%s image is uniform and should be reviewed before commit." % _preview_channel_label(key))
	return {
		"ok": errors.is_empty(),
		"suspect": suspect,
		"errors": errors,
		"warnings": warnings,
		"stats": stats,
	}


func _preview_channel_label(key: String) -> String:
	match key:
		"uv_template_image":
			return "UV Template"
		"albedo_image":
			return "Albedo"
		"normal_image":
			return "Normal"
		"orm_image":
			return "ORM"
		"emission_image":
			return "Emission"
		"blend_image":
			return "Blend"
		"material_id_image":
			return "Material ID"
	return key


func _inspect_preview_image(image: Image) -> Dictionary:
	if image == null or image.is_empty():
		return {"ok": false, "empty": true, "uniform": false}
	var width := image.get_width()
	var height := image.get_height()
	if width <= 0 or height <= 0:
		return {"ok": false, "empty": true, "uniform": false}
	var min_sample := Color(1.0, 1.0, 1.0, 1.0)
	var max_sample := Color(0.0, 0.0, 0.0, 0.0)
	var non_empty_samples := 0
	var total_pixels := width * height
	var coarse_divisor := sqrt(float(maxi(total_pixels, 1)) / 1024.0)
	var stride_x := maxi(int(floor(coarse_divisor)), 1)
	var stride_y := maxi(int(floor(coarse_divisor)), 1)
	var coarse_scan := _scan_preview_image_samples(image, stride_x, stride_y, min_sample, max_sample, non_empty_samples)
	min_sample = coarse_scan.get("min_sample", min_sample)
	max_sample = coarse_scan.get("max_sample", max_sample)
	non_empty_samples = int(coarse_scan.get("non_empty_samples", non_empty_samples))
	if non_empty_samples <= 0:
		var dense_divisor := sqrt(float(maxi(total_pixels, 1)) / 16384.0)
		var dense_stride_x := maxi(int(floor(dense_divisor)), 1)
		var dense_stride_y := maxi(int(floor(dense_divisor)), 1)
		var dense_scan := _scan_preview_image_samples(image, dense_stride_x, dense_stride_y, min_sample, max_sample, non_empty_samples)
		min_sample = dense_scan.get("min_sample", min_sample)
		max_sample = dense_scan.get("max_sample", max_sample)
		non_empty_samples = int(dense_scan.get("non_empty_samples", non_empty_samples))
	var uniform := absf(max_sample.r - min_sample.r) <= 0.001 \
		and absf(max_sample.g - min_sample.g) <= 0.001 \
		and absf(max_sample.b - min_sample.b) <= 0.001 \
		and absf(max_sample.a - min_sample.a) <= 0.001
	return {
		"ok": true,
		"width": width,
		"height": height,
		"uniform": uniform,
		"empty": non_empty_samples <= 0,
		"non_empty_samples": non_empty_samples,
		"min_sample": min_sample,
		"max_sample": max_sample,
	}


func _scan_preview_image_samples(image: Image, stride_x: int, stride_y: int, seed_min: Color, seed_max: Color, seed_non_empty_samples: int) -> Dictionary:
	var min_sample := seed_min
	var max_sample := seed_max
	var non_empty_samples := seed_non_empty_samples
	var width := image.get_width()
	var height := image.get_height()
	var sampled_positions := {}
	for y in range(0, height, stride_y):
		for x in range(0, width, stride_x):
			var key := Vector2i(x, y)
			if sampled_positions.has(key):
				continue
			var sample := image.get_pixel(x, y)
			min_sample.r = minf(min_sample.r, sample.r)
			min_sample.g = minf(min_sample.g, sample.g)
			min_sample.b = minf(min_sample.b, sample.b)
			min_sample.a = minf(min_sample.a, sample.a)
			max_sample.r = maxf(max_sample.r, sample.r)
			max_sample.g = maxf(max_sample.g, sample.g)
			max_sample.b = maxf(max_sample.b, sample.b)
			max_sample.a = maxf(max_sample.a, sample.a)
			sampled_positions[key] = _preview_sample_has_meaning(sample)
	var anchors := [
		Vector2i(0, 0),
		Vector2i(width - 1, 0),
		Vector2i(0, height - 1),
		Vector2i(width - 1, height - 1),
		Vector2i(int(width / 2), int(height / 2)),
	]
	for anchor_any in anchors:
		var anchor: Vector2i = anchor_any
		if sampled_positions.has(anchor):
			continue
		var sample := image.get_pixel(anchor.x, anchor.y)
		min_sample.r = minf(min_sample.r, sample.r)
		min_sample.g = minf(min_sample.g, sample.g)
		min_sample.b = minf(min_sample.b, sample.b)
		min_sample.a = minf(min_sample.a, sample.a)
		max_sample.r = maxf(max_sample.r, sample.r)
		max_sample.g = maxf(max_sample.g, sample.g)
		max_sample.b = maxf(max_sample.b, sample.b)
		max_sample.a = maxf(max_sample.a, sample.a)
		sampled_positions[anchor] = _preview_sample_has_meaning(sample)
	for key in sampled_positions.keys():
		if bool(sampled_positions[key]):
			non_empty_samples += 1
	return {
		"min_sample": min_sample,
		"max_sample": max_sample,
		"non_empty_samples": non_empty_samples,
	}


func _preview_sample_has_meaning(sample: Color) -> bool:
	return sample.a > 0.01 or maxf(sample.r, maxf(sample.g, sample.b)) > 0.01


func _analyze_scene_node_job(node: Node3D, scene_root_name: String, config: Dictionary) -> Dictionary:
	var summary := _create_summary(_describe_node(node))
	if node == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Scene node was null.")
		return {"ok": false, "summary": _finish_summary(summary)}
	if _node_uses_skinning(node):
		summary["skipped"] = 1
		_summary_append_line(summary, "[SKIP] %s -> skinned or skeleton-driven targets are intentionally out of scope." % _describe_node(node))
		return {"ok": false, "summary": _finish_summary(summary)}
	var mesh := _get_target_mesh(node)
	if mesh == null:
		summary["skipped"] = 1
		_summary_append_line(summary, "[SKIP] %s -> no mesh property found." % _describe_node(node))
		return {"ok": false, "summary": _finish_summary(summary)}
	var source_path := _extract_source_asset_path(String(mesh.resource_path))
	var source_extension := source_path.get_extension().to_lower()
	var output_root := String(config.get("scene_output_root", "res://assets/materials/baked_selected")).path_join(_sanitize_name(scene_root_name)).path_join(_sanitize_name(_describe_node(node)))
	var job := {
		"job_kind": "scene_node",
		"label": _describe_node(node),
		"node": node,
		"mesh": mesh,
		"transform": _compute_effective_global_transform(node),
		"source_path": source_path,
		"source_extension": source_extension,
		"output_root": output_root,
		"options": config.duplicate(true),
		"scene_root_name": scene_root_name,
		"allowed_commit_modes": _resolve_allowed_commit_modes(source_path, true),
	}
	job["default_commit_mode"] = _resolve_default_commit_mode(job.get("allowed_commit_modes", []))
	job["default_unwrap_mode"] = _determine_default_unwrap_mode(mesh, node, job.get("transform", Transform3D.IDENTITY))
	job["has_uv2"] = _mesh_has_any_uv2(mesh)
	return {"ok": true, "job": job, "label": job["label"]}


func _analyze_filesystem_job(path: String, config: Dictionary) -> Dictionary:
	var summary := _create_summary(path)
	if _is_resource_directory(path):
		summary["skipped"] = 1
		_summary_append_line(summary, "[SKIP] %s -> folder selection is not supported. Select explicit files only." % path)
		return {"ok": false, "summary": _finish_summary(summary)}
	var resource: Resource = load(path)
	if resource == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s -> could not load resource." % path)
		return {"ok": false, "summary": _finish_summary(summary)}
	var source_extension := _extract_source_asset_path(path).get_extension().to_lower()
	if resource is Mesh:
		var mesh: Mesh = resource as Mesh
		var base_name := path.get_file().get_basename()
		var job := {
			"job_kind": "mesh_resource",
			"label": path,
			"mesh": mesh,
			"node": null,
			"transform": Transform3D.IDENTITY,
			"source_path": path,
			"source_extension": source_extension,
			"output_root": path.get_base_dir().path_join("%s_baked" % _sanitize_name(base_name)),
			"options": config.duplicate(true),
			"allowed_commit_modes": _resolve_allowed_commit_modes(path, false),
		}
		job["default_commit_mode"] = _resolve_default_commit_mode(job.get("allowed_commit_modes", []))
		job["default_unwrap_mode"] = _determine_default_unwrap_mode(mesh, null, Transform3D.IDENTITY)
		job["has_uv2"] = _mesh_has_any_uv2(mesh)
		return {"ok": true, "job": job}
	if resource is PackedScene or source_extension in SUPPORTED_SCENE_EXTENSIONS:
		var packed_scene: PackedScene = resource as PackedScene
		if packed_scene == null:
			summary["failed"] = 1
			_summary_append_line(summary, "[FAIL] %s -> expected a PackedScene-compatible asset." % path)
			return {"ok": false, "summary": _finish_summary(summary)}
		var default_unwrap_mode := UV_MODE_AUTO_ATLAS
		var instance: Node = packed_scene.instantiate()
		if instance != null:
			var target_nodes: Array[Node3D] = []
			_collect_mesh_targets_recursive(instance, target_nodes)
			if target_nodes.is_empty():
				summary["skipped"] = 1
				_summary_append_line(summary, "[SKIP] %s -> no mesh-compatible nodes found in selected asset." % path)
				instance.free()
				return {"ok": false, "summary": _finish_summary(summary)}
			default_unwrap_mode = _determine_default_unwrap_mode(_get_target_mesh(target_nodes[0]), target_nodes[0], _compute_effective_global_transform(target_nodes[0]))
			instance.free()
		var base_name := path.get_file().get_basename()
		var job := {
			"job_kind": "scene_asset",
			"label": path,
			"source_path": path,
			"source_extension": source_extension,
			"output_root": path.get_base_dir().path_join("%s_baked" % _sanitize_name(base_name)),
			"options": config.duplicate(true),
			"allowed_commit_modes": [COMMIT_MODE_SCENE_VARIANT],
			"default_commit_mode": COMMIT_MODE_SCENE_VARIANT,
			"default_unwrap_mode": default_unwrap_mode,
			"has_uv2": false,
		}
		return {"ok": true, "job": job}
	summary["skipped"] = 1
	_summary_append_line(summary, "[SKIP] %s -> unsupported resource type %s." % [path, resource.get_class()])
	return {"ok": false, "summary": _finish_summary(summary)}


func _build_mesh_job_preview(job: Dictionary, config: Dictionary, uv_unwrapper: SelectedMeshUvUnwrapper) -> Dictionary:
	var label := str(job.get("label", "Selected Mesh"))
	var mesh: Mesh = job.get("mesh", null)
	var node: Node3D = job.get("node", null)
	if node != null:
		mesh = _get_target_mesh(node)
	if mesh == null:
		return {"ok": false, "summary": _build_preview_error_summary(job, "Target mesh was null.")}
	var target := {
		"label": label,
		"mesh": mesh,
		"output_root": _resolve_preview_output_root(job, config),
		"source_id": _build_compact_source_id(str(job.get("source_path", "")), node, label),
		"source_path": str(job.get("source_path", "")),
		"transform": job.get("transform", Transform3D.IDENTITY),
		"node": node,
	}
	var target_preview := _build_mesh_target_preview(target, job, config, uv_unwrapper)
	if not bool(target_preview.get("ok", false)):
		return {"ok": false, "summary": target_preview.get("summary", _build_preview_error_summary(job, "Preview build failed."))}
	return {
		"ok": true,
		"job": job,
		"settings": config,
		"summary": target_preview.get("summary", {}),
		"suspect": bool(target_preview.get("suspect", false)),
		"sample_preview": target_preview.get("sample_preview", {}),
		"prepared_commit": target_preview.get("prepared_commit", {}),
	}


func _build_scene_asset_preview(job: Dictionary, config: Dictionary, uv_unwrapper: SelectedMeshUvUnwrapper) -> Dictionary:
	var summary := _create_summary(str(job.get("label", "Scene Asset Preview")))
	var source_path := str(job.get("source_path", "")).strip_edges()
	var packed_scene: PackedScene = load(source_path)
	if packed_scene == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s -> failed to reload source PackedScene." % source_path)
		return {"ok": false, "summary": _finish_summary(summary)}
	var instance: Node = packed_scene.instantiate()
	if instance == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s -> failed to instantiate scene for preview." % source_path)
		return {"ok": false, "summary": _finish_summary(summary)}
	var target_nodes: Array[Node3D] = []
	_collect_mesh_targets_recursive(instance, target_nodes)
	if target_nodes.is_empty():
		instance.free()
		summary["skipped"] = 1
		_summary_append_line(summary, "[SKIP] %s -> no mesh-compatible nodes found in selected asset." % source_path)
		return {"ok": false, "summary": _finish_summary(summary)}
	var target_previews: Array = []
	var sample_preview := {}
	var preview_suspect := false
	for target_node in target_nodes:
		var mesh := _get_target_mesh(target_node)
		if mesh == null:
			continue
		var target := {
			"label": "%s::%s" % [source_path, _describe_node(target_node)],
			"mesh": mesh,
			"output_root": _resolve_preview_output_root(job, config),
			"source_id": _build_compact_source_id(source_path, target_node),
			"source_path": source_path,
			"transform": _compute_effective_global_transform(target_node),
			"node": target_node,
		}
		var target_job := job.duplicate(true)
		target_job["target_node_path"] = str(instance.get_path_to(target_node))
		var target_preview := _build_mesh_target_preview(target, target_job, config, uv_unwrapper)
		_merge_summary(summary, target_preview.get("summary", {}))
		if bool(target_preview.get("ok", false)):
			target_previews.append(target_preview.get("prepared_commit", {}))
			preview_suspect = preview_suspect or bool(target_preview.get("suspect", false))
			if sample_preview.is_empty():
				sample_preview = target_preview.get("sample_preview", {})
	instance.free()
	if target_previews.is_empty():
		return {"ok": false, "summary": _finish_summary(summary)}
	if preview_suspect:
		summary["suspect"] = true
		_summary_append_warning(summary, "One or more baked surfaces produced suspect output images. Commit will stay blocked until the preview is rebuilt cleanly.")
	var prepared_commit := {
		"job_kind": "scene_asset",
		"label": job.get("label", source_path),
		"source_path": source_path,
		"output_root": _resolve_preview_output_root(job, config),
		"settings": config.duplicate(true),
		"target_previews": target_previews,
		"suspect": preview_suspect,
	}
	return {
		"ok": true,
		"job": job,
		"settings": config,
		"summary": _finish_summary(summary),
		"suspect": preview_suspect,
		"sample_preview": sample_preview,
		"prepared_commit": prepared_commit,
	}


func _build_mesh_target_preview(target: Dictionary, job: Dictionary, config: Dictionary, uv_unwrapper: SelectedMeshUvUnwrapper) -> Dictionary:
	var summary := _create_summary(str(target.get("label", "target")))
	var mesh: Mesh = target.get("mesh", null)
	if mesh == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s -> mesh was null." % str(target.get("label", "")))
		return {"ok": false, "summary": _finish_summary(summary)}
	var scene_node: Node3D = target.get("node", null)
	if _node_uses_skinning(scene_node):
		summary["skipped"] = 1
		_summary_append_line(summary, "[SKIP] %s -> skinned or skeleton-driven targets are intentionally out of scope." % str(target.get("label", "")))
		return {"ok": false, "summary": _finish_summary(summary)}

	var transform: Transform3D = target.get("transform", Transform3D.IDENTITY)
	var surface_infos := _gather_surface_infos(mesh, scene_node, transform)
	var supported_infos: Array = []
	var output_materials: Array = []
	var rewritten_surface_arrays: Dictionary = {}
	output_materials.resize(mesh.get_surface_count())
	var commit_mode := str(config.get("commit_mode", job.get("default_commit_mode", COMMIT_MODE_SCENE_LOCAL)))
	var unwrap_mode := str(config.get("unwrap_mode", job.get("default_unwrap_mode", UV_MODE_AUTO_ATLAS)))
	var surface_previews: Array = []
	var sample_preview := {}
	var preview_suspect := false
	for surface_info in surface_infos:
		var material: Material = surface_info.get("material", null)
		var analysis := _analyze_material(material)
		surface_info["analysis"] = analysis
		output_materials[int(surface_info.get("surface_index", -1))] = material
		if bool(analysis.get("supported", false)):
			supported_infos.append(surface_info)
		else:
			summary["skipped"] = int(summary.get("skipped", 0)) + 1
			_summary_append_line(summary, "[SKIP] %s surface %d -> %s" % [
				str(target.get("label", "")),
				int(surface_info.get("surface_index", -1)),
				str(analysis.get("reason", "Unsupported material")),
			])

	if supported_infos.is_empty():
		return {"ok": false, "summary": _finish_summary(summary)}

	if scene_node != null and commit_mode in [COMMIT_MODE_OBJ_OVERWRITE, COMMIT_MODE_MESH_OVERWRITE]:
		_summary_append_warning(summary, "Overwrite commit will update the source asset. Future references to that asset will inherit the baked UV1 and geometry after reload.")

	if commit_mode in [COMMIT_MODE_OBJ_OVERWRITE, COMMIT_MODE_OBJ_VARIANT] and _mesh_has_any_uv2(mesh):
		_summary_append_warning(summary, "OBJ output cannot preserve UV2. Only UV1 is authoritative in the OBJ asset; lightmap UVs must be regenerated or preserved through a Godot-side derivative.")

	for surface_info in supported_infos:
		var surface_index: int = int(surface_info.get("surface_index", -1))
		var original_arrays: Array = mesh.surface_get_arrays(surface_index)
		var rewrite := _prepare_surface_rewrite(original_arrays, mesh.surface_get_primitive_type(surface_index), surface_info, unwrap_mode, config, uv_unwrapper)
		if not bool(rewrite.get("ok", false)):
			summary["failed"] = int(summary.get("failed", 0)) + 1
			_summary_append_line(summary, "[FAIL] %s surface %d -> %s" % [str(target.get("label", "")), surface_index, str(rewrite.get("error", "UV rewrite failed"))])
			continue
		var bake_basename := _build_bake_basename(str(target.get("source_id", target.get("label", ""))), surface_index, surface_info.get("material", null))
		var surface_preview := _build_surface_preview(surface_info, rewrite, _resolve_preview_output_root(job, config), bake_basename, str(target.get("source_path", "")), config)
		if not bool(surface_preview.get("ok", false)):
			summary["failed"] = int(summary.get("failed", 0)) + 1
			_summary_append_line(summary, "[FAIL] %s surface %d -> %s" % [str(target.get("label", "")), surface_index, str(surface_preview.get("error", "Bake preview failed"))])
			continue
		summary["succeeded"] = int(summary.get("succeeded", 0)) + 1
		rewritten_surface_arrays[surface_index] = rewrite.get("output_arrays", original_arrays)
		output_materials[surface_index] = surface_preview.get("material", output_materials[surface_index])
		for warning in surface_preview.get("warnings", PackedStringArray()):
			_summary_append_warning(summary, str(warning))
		_summary_append_line(summary, "[OK] %s surface %d -> preview ready" % [str(target.get("label", "")), surface_index])
		var stored_preview := surface_preview.duplicate(true)
		stored_preview["surface_index"] = surface_index
		surface_previews.append(stored_preview)
		preview_suspect = preview_suspect or bool(surface_preview.get("suspect", false))
		if sample_preview.is_empty():
			sample_preview = surface_preview.get("sample_preview", {})

	if int(summary.get("succeeded", 0)) <= 0:
		return {"ok": false, "summary": _finish_summary(summary)}

	var output_mesh := _build_output_mesh_from_surface_arrays(mesh, output_materials, rewritten_surface_arrays, commit_mode == COMMIT_MODE_SCENE_LOCAL)
	if output_mesh == null:
		summary["failed"] = int(summary.get("failed", 0)) + 1
		_summary_append_line(summary, "[FAIL] %s -> failed to build preview output mesh." % str(target.get("label", "")))
		return {"ok": false, "summary": _finish_summary(summary)}
	_attach_mesh_metadata(output_mesh, str(target.get("source_path", "")), scene_node, surface_infos)
	if preview_suspect:
		summary["suspect"] = true
		_summary_append_warning(summary, "One or more baked surfaces produced suspect output images. Commit will stay blocked until the preview is rebuilt cleanly.")
	var prepared_commit := {
		"job_kind": str(job.get("job_kind", "mesh_resource")),
		"label": target.get("label", job.get("label", "")),
		"job": job,
		"settings": config.duplicate(true),
		"source_mesh": mesh,
		"source_path": str(target.get("source_path", "")),
		"source_extension": str(job.get("source_extension", "")),
		"output_root": _resolve_preview_output_root(job, config),
		"output_mesh": output_mesh,
		"surface_materials": output_materials,
		"surface_previews": surface_previews,
		"rewritten_surface_arrays": rewritten_surface_arrays,
		"node": scene_node,
		"scene_change": _build_scene_change(scene_node, output_mesh, output_materials) if scene_node != null else {},
		"suspect": preview_suspect,
	}
	if job.has("target_node_path"):
		prepared_commit["target_node_path"] = job.get("target_node_path")
	return {
		"ok": true,
		"summary": _finish_summary(summary),
		"suspect": preview_suspect,
		"sample_preview": sample_preview,
		"prepared_commit": prepared_commit,
	}


func _resolve_allowed_commit_modes(source_path: String, is_scene_job: bool) -> Array:
	var normalized := _extract_source_asset_path(source_path)
	var ext := normalized.get_extension().to_lower()
	if ext == "obj":
		return [COMMIT_MODE_OBJ_VARIANT, COMMIT_MODE_OBJ_OVERWRITE, COMMIT_MODE_SCENE_LOCAL] if is_scene_job else [COMMIT_MODE_OBJ_VARIANT, COMMIT_MODE_OBJ_OVERWRITE]
	if ext in SUPPORTED_MESH_EXTENSIONS:
		return [COMMIT_MODE_MESH_VARIANT, COMMIT_MODE_MESH_OVERWRITE, COMMIT_MODE_SCENE_LOCAL] if is_scene_job else [COMMIT_MODE_MESH_VARIANT, COMMIT_MODE_MESH_OVERWRITE]
	if ext in SUPPORTED_SCENE_EXTENSIONS or normalized.find("::") >= 0:
		return [COMMIT_MODE_SCENE_LOCAL] if is_scene_job else [COMMIT_MODE_SCENE_VARIANT]
	return [COMMIT_MODE_SCENE_LOCAL] if is_scene_job else [COMMIT_MODE_MESH_VARIANT]


func _resolve_default_commit_mode(allowed_modes: Array) -> String:
	for preferred in [COMMIT_MODE_OBJ_VARIANT, COMMIT_MODE_MESH_VARIANT, COMMIT_MODE_SCENE_VARIANT, COMMIT_MODE_SCENE_LOCAL]:
		if allowed_modes.has(preferred):
			return preferred
	return str(allowed_modes[0]) if not allowed_modes.is_empty() else COMMIT_MODE_SCENE_LOCAL


func _resolve_preview_output_root(job: Dictionary, config: Dictionary) -> String:
	var override_root := str(config.get("output_root", "")).strip_edges()
	if not override_root.is_empty():
		return override_root
	var commit_mode := str(config.get("commit_mode", job.get("default_commit_mode", COMMIT_MODE_SCENE_LOCAL))).strip_edges()
	var source_path := _extract_source_asset_path(str(job.get("source_path", ""))).strip_edges()
	if commit_mode == COMMIT_MODE_SCENE_LOCAL or source_path.is_empty():
		return str(job.get("output_root", "")).strip_edges()
	var source_basename := _sanitize_name(source_path.get_file().get_basename())
	return source_path.get_base_dir().path_join("%s_baked" % source_basename)


func _determine_default_unwrap_mode(mesh: Mesh, node: Node3D, transform: Transform3D) -> String:
	if mesh == null:
		return UV_MODE_AUTO_ATLAS
	var any_supported := false
	var any_triplanar := false
	var all_supported_have_uv1 := true
	for surface_index in range(mesh.get_surface_count()):
		var material := _resolve_active_surface_material(node, mesh, surface_index)
		var analysis := _analyze_material(material)
		if not bool(analysis.get("supported", false)):
			continue
		any_supported = true
		if _analysis_uses_triplanar(analysis):
			any_triplanar = true
		if not _surface_has_valid_uv1(mesh.surface_get_arrays(surface_index), mesh.surface_get_primitive_type(surface_index)):
			all_supported_have_uv1 = false
	if any_triplanar:
		return UV_MODE_BOX_AXIAL
	if any_supported and all_supported_have_uv1:
		return UV_MODE_KEEP_EXISTING
	return UV_MODE_AUTO_ATLAS


func _analysis_uses_triplanar(analysis: Dictionary) -> bool:
	for layer in analysis.get("layers", []):
		var projection_mode := str(layer.get("projection_mode", "uv"))
		if projection_mode == "object_triplanar" or projection_mode == "world_triplanar":
			return true
	return false


func _mesh_has_any_uv2(mesh: Mesh) -> bool:
	if mesh == null:
		return false
	for surface_index in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(surface_index)
		if arrays.size() <= Mesh.ARRAY_TEX_UV2:
			continue
		if arrays[Mesh.ARRAY_TEX_UV2] is PackedVector2Array and not (arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).is_empty():
			return true
	return false


func _surface_has_valid_uv1(surface_arrays: Array, primitive_type: int) -> bool:
	if surface_arrays.size() <= Mesh.ARRAY_TEX_UV:
		return false
	if not (surface_arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array):
		return false
	var uvs: PackedVector2Array = surface_arrays[Mesh.ARRAY_TEX_UV]
	if surface_arrays.size() <= Mesh.ARRAY_VERTEX or not (surface_arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
		return false
	var vertices: PackedVector3Array = surface_arrays[Mesh.ARRAY_VERTEX]
	if uvs.is_empty() or uvs.size() != vertices.size():
		return false
	var triangles := _surface_triangle_indices(surface_arrays, primitive_type, vertices.size())
	if triangles.is_empty():
		return false
	for tri_start in range(0, triangles.size(), 3):
		if tri_start + 2 >= triangles.size():
			break
		var i0 := triangles[tri_start]
		var i1 := triangles[tri_start + 1]
		var i2 := triangles[tri_start + 2]
		if i0 < 0 or i1 < 0 or i2 < 0 or i0 >= uvs.size() or i1 >= uvs.size() or i2 >= uvs.size():
			continue
		var area := absf(_edge_function(uvs[i0], uvs[i1], uvs[i2]))
		if area > EPSILON:
			return true
	return false


func _surface_triangle_indices(surface_arrays: Array, primitive_type: int, vertex_count: int) -> PackedInt32Array:
	var indices := PackedInt32Array()
	if primitive_type != Mesh.PRIMITIVE_TRIANGLES:
		return indices
	if surface_arrays.size() > Mesh.ARRAY_INDEX and surface_arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return surface_arrays[Mesh.ARRAY_INDEX]
	indices.resize(vertex_count)
	for i in range(vertex_count):
		indices[i] = i
	return indices


func _prepare_surface_rewrite(original_arrays: Array, primitive_type: int, surface_info: Dictionary, unwrap_mode: String, config: Dictionary, uv_unwrapper: SelectedMeshUvUnwrapper) -> Dictionary:
	match unwrap_mode:
		UV_MODE_KEEP_EXISTING:
			if not _surface_has_valid_uv1(original_arrays, primitive_type):
				return {"ok": false, "error": "keep_existing_uv1 requires a valid authored UV1 on every baked surface."}
			return {
				"ok": true,
				"output_arrays": original_arrays.duplicate(true),
				"raster_source_arrays": original_arrays.duplicate(true),
				"metadata": {
					"chart_indices": PackedInt32Array(),
					"atlas_indices": PackedInt32Array(),
				},
			}
		UV_MODE_BOX_AXIAL:
			return _unwrap_surface_arrays_box_axial(original_arrays, primitive_type, config)
		_:
			if uv_unwrapper == null or not uv_unwrapper.is_available():
				return {"ok": false, "error": "Native xatlas unwrap extension is not loaded."}
			var fallback_size: Vector2i = config.get("fallback_texture_size", Vector2i(1024, 1024))
			var output_scale := maxi(int(config.get("output_scale", 1)), 1)
			var resolution := maxi(maxi(fallback_size.x, fallback_size.y) * output_scale, 64)
			var padding := maxi(int(config.get("unwrap_padding", 4)), 0)
			var unwrap_result := uv_unwrapper.unwrap_surface_arrays_with_metadata(original_arrays, primitive_type, resolution, padding, 0.0)
			if not bool(unwrap_result.get("ok", false)):
				return {"ok": false, "error": str(unwrap_result.get("error", "xatlas unwrap failed."))}
			var surface_arrays_any: Variant = unwrap_result.get("surface_arrays", [])
			var output_arrays: Array = unwrap_result.get("arrays", [])
			if surface_arrays_any is Array and not (surface_arrays_any as Array).is_empty():
				output_arrays = (surface_arrays_any as Array)[0]
			var metadata: Dictionary = {}
			var surface_metadata_any: Variant = unwrap_result.get("surface_metadata", [])
			if surface_metadata_any is Array and not (surface_metadata_any as Array).is_empty():
				var first_metadata: Variant = (surface_metadata_any as Array)[0]
				if first_metadata is Dictionary:
					metadata = first_metadata as Dictionary
			var raster_source_arrays := _build_raster_source_arrays_from_xatlas(original_arrays, output_arrays, metadata)
			if raster_source_arrays.is_empty():
				return {"ok": false, "error": "Failed to build duplicated raster source arrays from xatlas output."}
			return {
				"ok": true,
				"output_arrays": output_arrays,
				"raster_source_arrays": raster_source_arrays,
				"metadata": metadata,
			}


func _build_raster_source_arrays_from_xatlas(original_arrays: Array, output_arrays: Array, metadata: Dictionary) -> Array:
	if not metadata.has("xrefs"):
		return []
	var xrefs_any: Variant = metadata.get("xrefs", PackedInt32Array())
	if not (xrefs_any is PackedInt32Array):
		return []
	var xrefs: PackedInt32Array = xrefs_any as PackedInt32Array
	if xrefs.is_empty():
		return []
	if original_arrays.size() <= Mesh.ARRAY_TEX_UV or not (original_arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array):
		return []
	var source_uvs: PackedVector2Array = original_arrays[Mesh.ARRAY_TEX_UV]
	var mapped_uvs := PackedVector2Array()
	mapped_uvs.resize(xrefs.size())
	for i in range(xrefs.size()):
		var xref := xrefs[i]
		if xref >= 0 and xref < source_uvs.size():
			mapped_uvs[i] = source_uvs[xref]
		else:
			mapped_uvs[i] = Vector2.ZERO
	var raster_source_arrays: Array = output_arrays.duplicate(true)
	if raster_source_arrays.size() < Mesh.ARRAY_MAX:
		raster_source_arrays.resize(Mesh.ARRAY_MAX)
	raster_source_arrays[Mesh.ARRAY_TEX_UV] = mapped_uvs
	return raster_source_arrays


func _build_surface_preview(surface_info: Dictionary, rewrite: Dictionary, output_root: String, basename: String, source_path: String, config: Dictionary) -> Dictionary:
	var analysis: Dictionary = surface_info.get("analysis", {})
	var output_arrays: Array = rewrite.get("output_arrays", [])
	var raster_source_arrays: Array = rewrite.get("raster_source_arrays", [])
	var bake_size := _resolve_bake_size(analysis, config.get("fallback_texture_size", Vector2i(1024, 1024)), int(config.get("output_scale", 1)))
	var rasterized := _rasterize_surface(surface_info, raster_source_arrays, output_arrays, analysis, bake_size, bool(config.get("export_emission", true)))
	if not bool(rasterized.get("ok", false)):
		return rasterized
	var albedo_image: Image = rasterized.get("albedo", null)
	var normal_image: Image = rasterized.get("normal", null)
	var orm_image: Image = rasterized.get("orm", null)
	var emission_image: Image = rasterized.get("emission", null)
	var dilation_pixels := maxi(int(config.get("edge_dilation_pixels", 0)), 0)
	if dilation_pixels > 0:
		_dilate_image_edges(albedo_image, dilation_pixels)
		_dilate_image_edges(normal_image, dilation_pixels, DEFAULT_NORMAL_COLOR)
		_dilate_image_edges(orm_image, dilation_pixels, DEFAULT_ORM)
		if emission_image != null:
			_dilate_image_edges(emission_image, dilation_pixels, Color(0.0, 0.0, 0.0, 0.0))
	var baked_material := _create_baked_material(analysis, albedo_image, normal_image, orm_image, emission_image)
	_attach_material_metadata(
		baked_material,
		analysis,
		source_path,
		str(surface_info.get("label", "")),
		int(surface_info.get("surface_index", -1))
	)
	var uv_template := _build_uv_template_image(output_arrays, rewrite.get("metadata", {}), DEFAULT_PREVIEW_TEMPLATE_SIZE)
	var surface_paths := _build_surface_output_paths(output_root, basename, emission_image != null)
	var sample_preview := {
		"uv_template_image": uv_template,
		"albedo_image": albedo_image,
		"normal_image": normal_image,
		"orm_image": orm_image,
		"emission_image": emission_image,
		"paths": surface_paths,
	}
	var validation := validate_preview_images(
		sample_preview,
		PackedStringArray(["albedo_image", "normal_image", "orm_image"]),
		PackedStringArray(["emission_image"]),
		PackedStringArray(["uv_template_image"])
	)
	if not bool(validation.get("ok", false)):
		var validation_errors: PackedStringArray = validation.get("errors", PackedStringArray())
		return {
			"ok": false,
			"error": "; ".join(validation_errors),
			"summary": build_validation_failure_summary(
				{"label": str(surface_info.get("label", basename))},
				"channel_output",
				"channel_output",
				"; ".join(validation_errors),
				"%s surface %d" % [str(surface_info.get("label", "")), int(surface_info.get("surface_index", -1))]
			),
		}
	var combined_warnings := PackedStringArray()
	for warning_any in analysis.get("warnings", PackedStringArray()):
		combined_warnings.append(str(warning_any))
	for validation_warning in validation.get("warnings", PackedStringArray()):
		combined_warnings.append(str(validation_warning))
	return {
		"ok": true,
		"material": baked_material,
		"albedo_image": albedo_image,
		"normal_image": normal_image,
		"orm_image": orm_image,
		"emission_image": emission_image,
		"uv_template_image": uv_template,
		"warnings": combined_warnings,
		"output_arrays": output_arrays,
		"raster_source_arrays": raster_source_arrays,
		"metadata": rewrite.get("metadata", {}),
		"paths": surface_paths,
		"basename": basename,
		"analysis": analysis,
		"source_path": source_path,
		"label": str(surface_info.get("label", "")),
		"suspect": bool(validation.get("suspect", false)),
		"validation": validation,
		"sample_preview": sample_preview,
	}


func _build_surface_output_paths(output_root: String, basename: String, include_emission: bool) -> Dictionary:
	var paths := {
		"albedo": output_root.path_join("%s_albedo.png" % basename),
		"normal": output_root.path_join("%s_normal.png" % basename),
		"orm": output_root.path_join("%s_orm.png" % basename),
		"material": output_root.path_join("%s.tres" % basename),
		"uv_template": output_root.path_join("%s_uv_template.png" % basename),
	}
	if include_emission:
		paths["emission"] = output_root.path_join("%s_emission.png" % basename)
	return paths


func _build_output_mesh_from_surface_arrays(source_mesh: Mesh, surface_materials: Array, rewritten_arrays: Dictionary, resource_local_to_scene: bool) -> ArrayMesh:
	var output_mesh := ArrayMesh.new()
	for surface_index in range(source_mesh.get_surface_count()):
		var arrays: Array = rewritten_arrays.get(surface_index, source_mesh.surface_get_arrays(surface_index))
		output_mesh.add_surface_from_arrays(source_mesh.surface_get_primitive_type(surface_index), arrays)
		if surface_index < surface_materials.size():
			var material: Material = surface_materials[surface_index]
			output_mesh.surface_set_material(surface_index, material)
	output_mesh.resource_local_to_scene = resource_local_to_scene
	output_mesh.regen_normal_maps()
	return output_mesh
func _bake_scene_node_target(node: Node3D, output_root: String, config: Dictionary, uv_unwrapper: SelectedMeshUvUnwrapper) -> Dictionary:
	var summary := _create_summary(_describe_node(node))
	if node == null:
		_summary_append_line(summary, "[FAIL] <null> scene node.")
		summary["failed"] = int(summary.get("failed", 0)) + 1
		return _finish_summary(summary)
	if _node_uses_skinning(node):
		_summary_append_line(summary, "[SKIP] %s -> skinned or skeleton-driven targets are intentionally out of scope." % _describe_node(node))
		summary["skipped"] = int(summary.get("skipped", 0)) + 1
		return _finish_summary(summary)
	var mesh := _get_target_mesh(node)
	if mesh == null:
		_summary_append_line(summary, "[SKIP] %s -> no mesh property found." % _describe_node(node))
		summary["skipped"] = int(summary.get("skipped", 0)) + 1
		return _finish_summary(summary)

	var transform := _compute_effective_global_transform(node)
	var node_result := _bake_mesh_target({
		"label": _describe_node(node),
		"mesh": mesh,
		"output_root": output_root,
		"source_id": _build_compact_source_id("", node),
		"source_path": "",
		"transform": transform,
		"node": node,
	}, config, uv_unwrapper)
	_merge_summary(summary, node_result)
	if bool(node_result.get("ok", false)):
		var output_mesh: ArrayMesh = node_result.get("mesh", null)
		var output_materials: Array = node_result.get("surface_materials", [])
		if output_mesh != null:
			summary["node_change"] = _build_scene_change(node, output_mesh, output_materials)
	return _finish_summary(summary)


func _bake_filesystem_mesh_resource(mesh: Mesh, source_path: String, config: Dictionary, uv_unwrapper: SelectedMeshUvUnwrapper) -> Dictionary:
	var base_name := source_path.get_file().get_basename()
	var output_root := source_path.get_base_dir().path_join("%s_baked" % _sanitize_name(base_name))
	var result := _bake_mesh_target({
		"label": source_path,
		"mesh": mesh,
		"output_root": output_root,
		"source_id": _build_compact_source_id(source_path, null, source_path),
		"source_path": source_path,
		"transform": Transform3D.IDENTITY,
		"node": null,
	}, config, uv_unwrapper)
	if not bool(result.get("ok", false)):
		return result

	var output_mesh: ArrayMesh = result.get("mesh", null)
	if output_mesh == null:
		result["ok"] = false
		result["failed"] = int(result.get("failed", 0)) + 1
		_summary_append_line(result, "[FAIL] %s -> baked mesh resource was null." % source_path)
		return result

	var mesh_path := output_root.path_join("%s_baked_mesh.tres" % _sanitize_name(base_name))
	_ensure_output_directory(output_root)
	var save_error := ResourceSaver.save(output_mesh, mesh_path)
	if save_error != OK:
		result["ok"] = false
		result["failed"] = int(result.get("failed", 0)) + 1
		_summary_append_line(result, "[FAIL] %s -> failed to save baked mesh: %s" % [source_path, error_string(save_error)])
		return result
	_summary_append_created_path(result, mesh_path)
	_summary_append_line(result, "[OK] Baked mesh resource: %s" % mesh_path)
	return result


func _bake_filesystem_packed_scene(scene: PackedScene, source_path: String, config: Dictionary, uv_unwrapper: SelectedMeshUvUnwrapper) -> Dictionary:
	var summary := _create_summary(source_path)
	var instance: Node = scene.instantiate()
	if instance == null:
		summary["failed"] = int(summary.get("failed", 0)) + 1
		_summary_append_line(summary, "[FAIL] %s -> failed to instantiate scene." % source_path)
		return _finish_summary(summary)
	var target_nodes: Array[Node3D] = []
	_collect_mesh_targets_recursive(instance, target_nodes)
	if target_nodes.is_empty():
		summary["skipped"] = int(summary.get("skipped", 0)) + 1
		_summary_append_line(summary, "[SKIP] %s -> no mesh-compatible nodes found in selected asset." % source_path)
		instance.free()
		return _finish_summary(summary)

	var base_name := source_path.get_file().get_basename()
	var output_root := source_path.get_base_dir().path_join("%s_baked" % _sanitize_name(base_name))
	var changed_nodes := 0
	for node in target_nodes:
		var transform := _compute_effective_global_transform(node)
		var mesh := _get_target_mesh(node)
		if mesh == null:
			continue
		var target_result := _bake_mesh_target({
			"label": "%s::%s" % [source_path, _describe_node(node)],
			"mesh": mesh,
			"output_root": output_root,
			"source_id": _build_compact_source_id(source_path, node),
			"source_path": source_path,
			"transform": transform,
			"node": node,
		}, config, uv_unwrapper)
		_merge_summary(summary, target_result)
		if bool(target_result.get("ok", false)):
			var output_mesh: ArrayMesh = target_result.get("mesh", null)
			var output_materials: Array = target_result.get("surface_materials", [])
			if output_mesh != null:
				_apply_scene_change_direct(_build_scene_change(node, output_mesh, output_materials))
				changed_nodes += 1

	if changed_nodes <= 0:
		instance.free()
		_summary_append_line(summary, "No scene derivative was written.")
		return _finish_summary(summary)

	var baked_scene := PackedScene.new()
	var pack_error := baked_scene.pack(instance)
	if pack_error != OK:
		instance.free()
		summary["failed"] = int(summary.get("failed", 0)) + 1
		_summary_append_line(summary, "[FAIL] %s -> failed to pack baked scene: %s" % [source_path, error_string(pack_error)])
		return _finish_summary(summary)

	_ensure_output_directory(output_root)
	var baked_scene_path := source_path.get_base_dir().path_join("%s_baked.tscn" % _sanitize_name(base_name))
	var save_error := ResourceSaver.save(baked_scene, baked_scene_path)
	instance.free()
	if save_error != OK:
		summary["failed"] = int(summary.get("failed", 0)) + 1
		_summary_append_line(summary, "[FAIL] %s -> failed to save baked scene: %s" % [source_path, error_string(save_error)])
		return _finish_summary(summary)
	_summary_append_created_path(summary, baked_scene_path)
	_summary_append_line(summary, "[OK] Baked scene asset: %s" % baked_scene_path)
	return _finish_summary(summary)


func _bake_mesh_target(target: Dictionary, config: Dictionary, uv_unwrapper: SelectedMeshUvUnwrapper) -> Dictionary:
	var summary := _create_summary(str(target.get("label", "target")))
	var mesh: Mesh = target.get("mesh", null)
	if mesh == null:
		summary["failed"] = int(summary.get("failed", 0)) + 1
		_summary_append_line(summary, "[FAIL] %s -> mesh was null." % str(target.get("label", "")))
		return _finish_summary(summary)
	if mesh.get_surface_count() <= 0:
		summary["skipped"] = int(summary.get("skipped", 0)) + 1
		_summary_append_line(summary, "[SKIP] %s -> mesh has no surfaces." % str(target.get("label", "")))
		return _finish_summary(summary)

	var scene_node: Node3D = target.get("node", null)
	if _node_uses_skinning(scene_node):
		summary["skipped"] = int(summary.get("skipped", 0)) + 1
		_summary_append_line(summary, "[SKIP] %s -> skinned or skeleton-driven targets are intentionally out of scope." % str(target.get("label", "")))
		return _finish_summary(summary)
	var transform: Transform3D = target.get("transform", Transform3D.IDENTITY)
	var surface_infos := _gather_surface_infos(mesh, scene_node, transform)
	var supported_infos: Array = []
	var output_materials: Array = []
	output_materials.resize(mesh.get_surface_count())
	for surface_info in surface_infos:
		var material: Material = surface_info.get("material", null)
		var analysis := _analyze_material(material)
		surface_info["analysis"] = analysis
		output_materials[int(surface_info.get("surface_index", -1))] = material
		if bool(analysis.get("supported", false)):
			supported_infos.append(surface_info)
		else:
			summary["skipped"] = int(summary.get("skipped", 0)) + 1
			_summary_append_line(summary, "[SKIP] %s surface %d -> %s" % [
				str(target.get("label", "")),
				int(surface_info.get("surface_index", -1)),
				str(analysis.get("reason", "Unsupported material")),
			])

	if supported_infos.is_empty():
		return _finish_summary(summary)

	var unwrap_build := _build_unwrap_mesh_for_surfaces(mesh, supported_infos, config, uv_unwrapper)
	if not bool(unwrap_build.get("ok", false)):
		summary["failed"] = int(summary.get("failed", 0)) + supported_infos.size()
		_summary_append_line(summary, "[FAIL] %s -> %s" % [str(target.get("label", "")), str(unwrap_build.get("error", "UV unwrap failed"))])
		return _finish_summary(summary)

	var unwrapped_mesh: ArrayMesh = unwrap_build.get("mesh", null)
	var rewritten_arrays: Dictionary = {}
	var output_root := str(target.get("output_root", "")).strip_edges()
	var source_path := str(target.get("source_path", "")).strip_edges()
	var source_id := str(target.get("source_id", "")).strip_edges()
	for supported_surface_idx in range(supported_infos.size()):
		var surface_info: Dictionary = supported_infos[supported_surface_idx]
		var surface_index: int = int(surface_info.get("surface_index", -1))
		var original_arrays: Array = mesh.surface_get_arrays(surface_index)
		var baked_arrays: Array = unwrapped_mesh.surface_get_arrays(supported_surface_idx)
		var bake_basename := _build_bake_basename(source_id, surface_index, surface_info.get("material", null))
		var bake_result := _bake_surface_to_files(surface_info, original_arrays, baked_arrays, output_root, bake_basename, source_path, config)
		if bool(bake_result.get("ok", false)):
			summary["succeeded"] = int(summary.get("succeeded", 0)) + 1
			output_materials[surface_index] = bake_result.get("material", output_materials[surface_index])
			rewritten_arrays[surface_index] = _replace_uv1_preserve_uv2(original_arrays, baked_arrays)
			for path in bake_result.get("created_paths", []):
				_summary_append_created_path(summary, str(path))
			for warning in bake_result.get("warnings", []):
				_summary_append_warning(summary, str(warning))
			_summary_append_line(summary, "[OK] %s surface %d -> %s" % [str(target.get("label", "")), surface_index, str(bake_result.get("material_path", ""))])
		else:
			summary["failed"] = int(summary.get("failed", 0)) + 1
			_summary_append_line(summary, "[FAIL] %s surface %d -> %s" % [str(target.get("label", "")), surface_index, str(bake_result.get("error", "Bake failed"))])

	if int(summary.get("succeeded", 0)) <= 0:
		return _finish_summary(summary)

	var output_mesh := _build_output_mesh(mesh, output_materials, rewritten_arrays)
	if output_mesh == null:
		summary["failed"] = int(summary.get("failed", 0)) + 1
		_summary_append_line(summary, "[FAIL] %s -> failed to build output mesh." % str(target.get("label", "")))
		return _finish_summary(summary)

	_attach_mesh_metadata(output_mesh, source_path, scene_node, surface_infos)
	summary["ok"] = true
	summary["mesh"] = output_mesh
	summary["surface_materials"] = output_materials
	return _finish_summary(summary)


func _gather_surface_infos(mesh: Mesh, node: Node3D, transform: Transform3D) -> Array:
	var infos: Array = []
	for surface_index in range(mesh.get_surface_count()):
		var material := _resolve_active_surface_material(node, mesh, surface_index)
		infos.append({
			"surface_index": surface_index,
			"material": material,
			"transform": transform,
			"label": _describe_node(node) if node != null else mesh.resource_path,
		})
	return infos


func _build_unwrap_mesh_for_surfaces(mesh: Mesh, surface_infos: Array, config: Dictionary, uv_unwrapper: SelectedMeshUvUnwrapper) -> Dictionary:
	var unwrap_mesh := ArrayMesh.new()
	for surface_info in surface_infos:
		var surface_index: int = int(surface_info.get("surface_index", -1))
		var arrays := mesh.surface_get_arrays(surface_index)
		unwrap_mesh.add_surface_from_arrays(mesh.surface_get_primitive_type(surface_index), arrays)
	var fallback_size: Vector2i = config.get("fallback_texture_size", Vector2i(1024, 1024))
	var padding: int = maxi(int(config.get("unwrap_padding", 4)), 0)
	var max_dimension := maxi(maxi(fallback_size.x, fallback_size.y), 64)
	var usable_dimension := maxi(max_dimension - padding * 2, 16)
	var texel_size := 1.0 / float(usable_dimension)
	var unwrapped_mesh := uv_unwrapper.unwrap_mesh_uv1_preserve_uv2(unwrap_mesh, texel_size)
	if unwrapped_mesh == null:
		return {"ok": false, "error": "Native unwrap returned null."}
	if unwrapped_mesh.get_surface_count() != surface_infos.size():
		return {"ok": false, "error": "Native unwrap returned an unexpected surface count."}
	return {"ok": true, "mesh": unwrapped_mesh}


func _build_output_mesh(source_mesh: Mesh, surface_materials: Array, rewritten_arrays: Dictionary) -> ArrayMesh:
	var output_mesh := ArrayMesh.new()
	for surface_index in range(source_mesh.get_surface_count()):
		var arrays: Array = rewritten_arrays.get(surface_index, source_mesh.surface_get_arrays(surface_index))
		output_mesh.add_surface_from_arrays(source_mesh.surface_get_primitive_type(surface_index), arrays)
		if surface_index < surface_materials.size():
			var material: Material = surface_materials[surface_index]
			output_mesh.surface_set_material(surface_index, material)
	output_mesh.resource_local_to_scene = true
	output_mesh.regen_normal_maps()
	return output_mesh


func _commit_mesh_preview(prepared: Dictionary, undo_redo: EditorUndoRedoManager, editor_iface: EditorInterface) -> Dictionary:
	var summary := _create_summary(str(prepared.get("label", "Selected Mesh Texture Bake")))
	var settings: Dictionary = prepared.get("settings", {})
	var surface_previews: Array = prepared.get("surface_previews", [])
	var output_root := str(prepared.get("output_root", "")).strip_edges()
	var commit_mode := str(settings.get("commit_mode", COMMIT_MODE_SCENE_LOCAL))
	var source_path := str(prepared.get("source_path", "")).strip_edges()
	var source_mesh: Mesh = prepared.get("source_mesh", null)
	var final_surface_materials: Array = []
	final_surface_materials.resize(source_mesh.get_surface_count() if source_mesh != null else 0)
	var obj_material_descriptors: Array = []
	obj_material_descriptors.resize(final_surface_materials.size())
	for surface_preview_any in surface_previews:
		var surface_preview: Dictionary = surface_preview_any
		var commit_surface_result := _commit_surface_preview(surface_preview, output_root)
		if not bool(commit_surface_result.get("ok", false)):
			_merge_summary(summary, commit_surface_result)
			continue
		var surface_index: int = int(surface_preview.get("surface_index", -1))
		if surface_index >= 0 and surface_index < final_surface_materials.size():
			final_surface_materials[surface_index] = commit_surface_result.get("material", null)
			obj_material_descriptors[surface_index] = commit_surface_result.get("obj_material_descriptor", {})
		_merge_summary(summary, commit_surface_result)
	if int(summary.get("failed", 0)) > 0:
		return _finish_summary(summary)
	var rewritten_surface_arrays: Dictionary = prepared.get("rewritten_surface_arrays", {})
	var final_mesh := _build_output_mesh_from_surface_arrays(source_mesh, final_surface_materials, rewritten_surface_arrays, commit_mode == COMMIT_MODE_SCENE_LOCAL)
	_attach_mesh_metadata(final_mesh, source_path, prepared.get("node", null), _gather_surface_infos(source_mesh, prepared.get("node", null), prepared.get("job", {}).get("transform", Transform3D.IDENTITY)))
	match commit_mode:
		COMMIT_MODE_SCENE_LOCAL:
			var scene_change := _build_scene_change(prepared.get("node", null), final_mesh, final_surface_materials)
			_apply_prepared_scene_change(scene_change, undo_redo)
		COMMIT_MODE_MESH_OVERWRITE:
			_commit_mesh_resource(final_mesh, source_path, prepared.get("node", null), summary, undo_redo)
		COMMIT_MODE_MESH_VARIANT:
			var mesh_variant_path := output_root.path_join("%s_baked_mesh.tres" % _sanitize_name(_extract_source_asset_path(source_path).get_file().get_basename()))
			_commit_mesh_resource(final_mesh, mesh_variant_path, prepared.get("node", null), summary, undo_redo)
		COMMIT_MODE_OBJ_OVERWRITE, COMMIT_MODE_OBJ_VARIANT:
			var obj_path := source_path if commit_mode == COMMIT_MODE_OBJ_OVERWRITE else output_root.path_join("%s_baked.obj" % _sanitize_name(_extract_source_asset_path(source_path).get_file().get_basename()))
			var obj_result := _commit_obj_mesh(final_mesh, obj_path, obj_material_descriptors, str(prepared.get("label", "SelectedMesh")))
			_merge_summary(summary, obj_result)
			if bool(obj_result.get("ok", false)):
				_try_repoint_scene_node_to_obj(prepared.get("node", null), final_mesh, final_surface_materials, obj_path, undo_redo, editor_iface, summary)
		_:
			summary["failed"] = int(summary.get("failed", 0)) + 1
			_summary_append_line(summary, "[FAIL] Unsupported commit mode %s." % commit_mode)
	return _finish_summary(summary)


func _commit_scene_asset_preview(prepared: Dictionary) -> Dictionary:
	var summary := _create_summary(str(prepared.get("label", "Selected Scene Asset Texture Bake")))
	var source_path := str(prepared.get("source_path", "")).strip_edges()
	var packed_scene: PackedScene = load(source_path)
	if packed_scene == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s -> failed to reload scene asset." % source_path)
		return _finish_summary(summary)
	var instance: Node = packed_scene.instantiate()
	if instance == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s -> failed to instantiate scene asset." % source_path)
		return _finish_summary(summary)
	var output_root := str(prepared.get("output_root", "")).strip_edges()
	for target_preview_any in prepared.get("target_previews", []):
		var target_preview: Dictionary = target_preview_any
		var target_summary := _create_summary(str(target_preview.get("label", "Scene Asset Target")))
		var target_surface_previews: Array = target_preview.get("surface_previews", [])
		var source_mesh: Mesh = target_preview.get("source_mesh", null)
		var final_surface_materials: Array = []
		final_surface_materials.resize(source_mesh.get_surface_count() if source_mesh != null else 0)
		for surface_preview_any in target_surface_previews:
			var surface_preview: Dictionary = surface_preview_any
			var commit_surface_result := _commit_surface_preview(surface_preview, output_root)
			_merge_summary(target_summary, commit_surface_result)
			if bool(commit_surface_result.get("ok", false)):
				var surface_index: int = int(surface_preview.get("surface_index", -1))
				if surface_index >= 0 and surface_index < final_surface_materials.size():
					final_surface_materials[surface_index] = commit_surface_result.get("material", null)
		if int(target_summary.get("failed", 0)) > 0:
			_merge_summary(summary, target_summary)
			continue
		var final_mesh := _build_output_mesh_from_surface_arrays(source_mesh, final_surface_materials, target_preview.get("rewritten_surface_arrays", {}), false)
		var node_path := NodePath(str(target_preview.get("target_node_path", "")))
		var target_node := instance.get_node_or_null(node_path) as Node3D
		if target_node == null:
			target_summary["failed"] = int(target_summary.get("failed", 0)) + 1
			_summary_append_line(target_summary, "[FAIL] Missing target node path in scene variant: %s" % str(node_path))
			_merge_summary(summary, target_summary)
			continue
		_apply_scene_change_direct(_build_scene_change(target_node, final_mesh, final_surface_materials))
		target_summary["succeeded"] = int(target_summary.get("succeeded", 0)) + 1
		_summary_append_line(target_summary, "[OK] Applied baked mesh to %s" % str(node_path))
		_merge_summary(summary, target_summary)
	if int(summary.get("failed", 0)) > 0:
		instance.free()
		return _finish_summary(summary)
	var baked_scene := PackedScene.new()
	var pack_error := baked_scene.pack(instance)
	instance.free()
	if pack_error != OK:
		summary["failed"] = int(summary.get("failed", 0)) + 1
		_summary_append_line(summary, "[FAIL] %s -> failed to pack scene variant: %s" % [source_path, error_string(pack_error)])
		return _finish_summary(summary)
	var baked_scene_path := _extract_source_asset_path(source_path).get_base_dir().path_join("%s_baked.tscn" % _sanitize_name(_extract_source_asset_path(source_path).get_file().get_basename()))
	var save_error := ResourceSaver.save(baked_scene, baked_scene_path)
	if save_error != OK:
		summary["failed"] = int(summary.get("failed", 0)) + 1
		_summary_append_line(summary, "[FAIL] %s -> failed to save scene variant: %s" % [baked_scene_path, error_string(save_error)])
		return _finish_summary(summary)
	summary["succeeded"] = int(summary.get("succeeded", 0)) + 1
	_summary_append_created_path(summary, baked_scene_path)
	_summary_append_line(summary, "[OK] Baked scene asset: %s" % baked_scene_path)
	return _finish_summary(summary)


func _commit_surface_preview(surface_preview: Dictionary, output_root: String) -> Dictionary:
	var summary := _create_summary("Surface Commit")
	var paths: Dictionary = _resolve_commit_surface_paths(surface_preview, output_root)
	var resolved_root := output_root if not output_root.is_empty() else String(paths.get("albedo", "")).get_base_dir()
	var dir_error := _ensure_output_directory(resolved_root)
	if not dir_error.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % dir_error)
		return _finish_summary(summary)
	var albedo_path := str(paths.get("albedo", ""))
	var normal_path := str(paths.get("normal", ""))
	var orm_path := str(paths.get("orm", ""))
	var material_path := str(paths.get("material", ""))
	var uv_template_path := str(paths.get("uv_template", ""))
	var emission_path := str(paths.get("emission", ""))
	var save_errors := PackedStringArray()
	save_errors.append_array(_save_image(surface_preview.get("albedo_image", null), albedo_path))
	save_errors.append_array(_save_image(surface_preview.get("normal_image", null), normal_path))
	save_errors.append_array(_save_image(surface_preview.get("orm_image", null), orm_path))
	save_errors.append_array(_save_image(surface_preview.get("uv_template_image", null), uv_template_path))
	if not emission_path.is_empty() and surface_preview.get("emission_image", null) != null:
		save_errors.append_array(_save_image(surface_preview.get("emission_image", null), emission_path))
	if not save_errors.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % "\n".join(save_errors))
		return _finish_summary(summary)
	var analysis: Dictionary = surface_preview.get("analysis", {})
	var material := _create_saved_baked_material(analysis, albedo_path, normal_path, orm_path, emission_path)
	_attach_material_metadata(
		material,
		analysis,
		str(surface_preview.get("source_path", "")),
		str(surface_preview.get("label", "")),
		int(surface_preview.get("surface_index", -1))
	)
	var material_save_error := ResourceSaver.save(material, material_path)
	if material_save_error != OK:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Failed to save baked material to %s: %s" % [material_path, error_string(material_save_error)])
		return _finish_summary(summary)
	summary["succeeded"] = 1
	for created_path in [albedo_path, normal_path, orm_path, uv_template_path, material_path]:
		if not created_path.is_empty():
			_summary_append_created_path(summary, created_path)
	if not emission_path.is_empty() and surface_preview.get("emission_image", null) != null:
		_summary_append_created_path(summary, emission_path)
	var descriptor := {
		"map_kd": albedo_path,
		"map_bump": normal_path,
		"map_ks": orm_path,
		"map_ke": emission_path,
	}
	return {
		"ok": true,
		"succeeded": 1,
		"created_paths": summary.get("created_paths", PackedStringArray()),
		"material": material,
		"obj_material_descriptor": descriptor,
	}


func _resolve_commit_surface_paths(surface_preview: Dictionary, output_root: String) -> Dictionary:
	var stored_paths: Dictionary = surface_preview.get("paths", {})
	var resolved_root := output_root.strip_edges()
	if resolved_root.is_empty():
		resolved_root = String(stored_paths.get("albedo", "")).get_base_dir()
	var basename := _sanitize_name(str(surface_preview.get("basename", "")).strip_edges())
	if basename.is_empty():
		basename = _sanitize_name(String(stored_paths.get("material", "")).get_file().get_basename())
	if basename.is_empty():
		var analysis: Dictionary = surface_preview.get("analysis", {})
		basename = _build_bake_basename(
			_build_compact_source_id(str(surface_preview.get("source_path", "")), null, str(surface_preview.get("label", ""))),
			int(surface_preview.get("surface_index", -1)),
			analysis.get("source_material", null)
		)
	var include_emission := surface_preview.get("emission_image", null) != null or not str(stored_paths.get("emission", "")).is_empty()
	return _build_surface_output_paths(resolved_root, basename, include_emission)


func _create_saved_baked_material(analysis: Dictionary, albedo_path: String, normal_path: String, orm_path: String, emission_path: String) -> StandardMaterial3D:
	var baked := StandardMaterial3D.new()
	var render_source: BaseMaterial3D = analysis.get("render_state_source", null)
	if render_source != null:
		_copy_render_state(baked, render_source)
	baked.resource_name = _build_output_material_name(analysis)
	baked.albedo_color = Color.WHITE
	baked.albedo_texture = _load_saved_texture_2d(albedo_path)
	baked.normal_enabled = true
	baked.normal_texture = _load_saved_texture_2d(normal_path)
	baked.normal_scale = 1.0
	baked.orm_texture = _load_saved_texture_2d(orm_path)
	baked.uv1_scale = Vector3.ONE
	baked.uv1_offset = Vector3.ZERO
	baked.uv1_triplanar = false
	baked.uv1_world_triplanar = false
	baked.next_pass = null
	if not emission_path.is_empty():
		baked.emission_enabled = true
		baked.emission_texture = _load_saved_texture_2d(emission_path)
		baked.emission = Color.WHITE
	return baked


func _load_saved_texture_2d(path: String) -> Texture2D:
	if path.is_empty():
		return null
	var image := Image.new()
	var load_error := image.load(ProjectSettings.globalize_path(path))
	if load_error != OK:
		return null
	var texture := ImageTexture.create_from_image(image)
	texture.resource_name = path.get_file().get_basename()
	return texture


func _commit_mesh_resource(final_mesh: ArrayMesh, mesh_path: String, node: Node3D, summary: Dictionary, undo_redo: EditorUndoRedoManager) -> void:
	var dir_error := _ensure_output_directory(mesh_path.get_base_dir())
	if not dir_error.is_empty():
		summary["failed"] = int(summary.get("failed", 0)) + 1
		_summary_append_line(summary, "[FAIL] %s" % dir_error)
		return
	var save_error := ResourceSaver.save(final_mesh, mesh_path)
	if save_error != OK:
		summary["failed"] = int(summary.get("failed", 0)) + 1
		_summary_append_line(summary, "[FAIL] Failed to save mesh resource %s: %s" % [mesh_path, error_string(save_error)])
		return
	summary["succeeded"] = int(summary.get("succeeded", 0)) + 1
	_summary_append_created_path(summary, mesh_path)
	_summary_append_line(summary, "[OK] Baked mesh resource: %s" % mesh_path)
	if node != null:
		var scene_materials := _surface_materials_from_mesh(final_mesh) if final_mesh.get_surface_count() > 0 else []
		var scene_change := _build_scene_change(node, final_mesh, scene_materials)
		_apply_prepared_scene_change(scene_change, undo_redo)


func _commit_obj_mesh(final_mesh: ArrayMesh, obj_path: String, material_descriptors: Array, object_name: String) -> Dictionary:
	var summary := _create_summary("OBJ Commit")
	var helper_script: GDScript = load("res://addons/densetsu_tool_suite/helpers/mesh_obj_helper.gd")
	if helper_script == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Mesh OBJ helper script is unavailable.")
		return _finish_summary(summary)
	var helper: RefCounted = helper_script.new()
	if helper == null or not helper.has_method("export_mesh_to_obj_with_material_descriptors"):
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Mesh OBJ helper is missing bake-oriented export support.")
		return _finish_summary(summary)
	var ok: bool = bool(helper.call("export_mesh_to_obj_with_material_descriptors", final_mesh, obj_path, object_name, material_descriptors))
	if not ok:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Failed to export OBJ: %s" % obj_path)
		return _finish_summary(summary)
	summary["succeeded"] = 1
	_summary_append_created_path(summary, obj_path)
	var mtl_path := obj_path.get_base_dir().path_join("%s.mtl" % obj_path.get_file().get_basename())
	if FileAccess.file_exists(ProjectSettings.globalize_path(mtl_path)):
		_summary_append_created_path(summary, mtl_path)
	_summary_append_line(summary, "[OK] Baked OBJ asset: %s" % obj_path)
	return _finish_summary(summary)


func _apply_prepared_scene_change(change: Dictionary, undo_redo: EditorUndoRedoManager) -> void:
	if undo_redo != null:
		_apply_scene_change_to_undo(change, undo_redo)
	else:
		_apply_scene_change_direct(change)


func _try_repoint_scene_node_to_obj(node: Node3D, fallback_mesh: ArrayMesh, surface_materials: Array, obj_path: String, undo_redo: EditorUndoRedoManager, editor_iface: EditorInterface, summary: Dictionary) -> void:
	if node == null:
		return
	if editor_iface != null:
		var fs: EditorFileSystem = editor_iface.get_resource_filesystem()
		if fs != null:
			if fs.has_method("update_file"):
				fs.update_file(obj_path)
			var mtl_path := obj_path.get_base_dir().path_join("%s.mtl" % obj_path.get_file().get_basename())
			if fs.has_method("update_file") and FileAccess.file_exists(ProjectSettings.globalize_path(mtl_path)):
				fs.update_file(mtl_path)
			if fs.has_method("reimport_files"):
				var reimport_paths := PackedStringArray([obj_path])
				if FileAccess.file_exists(ProjectSettings.globalize_path(mtl_path)):
					reimport_paths.append(mtl_path)
				fs.reimport_files(reimport_paths)
	var loaded_mesh: Mesh = load(obj_path)
	if loaded_mesh != null:
		var applied_mesh: ArrayMesh = loaded_mesh as ArrayMesh if loaded_mesh is ArrayMesh else fallback_mesh
		_apply_prepared_scene_change(_build_scene_change(node, applied_mesh, surface_materials), undo_redo)
		_summary_append_line(summary, "[OK] Repointed selected scene node to %s" % obj_path)
		return
	_apply_prepared_scene_change(_build_scene_change(node, fallback_mesh, surface_materials), undo_redo)
	_summary_append_warning(summary, "OBJ export completed, but Godot did not reload the imported mesh immediately. The selected scene node is using the preview mesh until the asset refresh completes.")


func _surface_materials_from_mesh(mesh: Mesh) -> Array:
	var materials: Array = []
	if mesh == null:
		return materials
	materials.resize(mesh.get_surface_count())
	for surface_index in range(mesh.get_surface_count()):
		materials[surface_index] = mesh.surface_get_material(surface_index)
	return materials


func _extract_source_asset_path(path: String) -> String:
	var normalized := path.strip_edges().replace("\\", "/")
	if normalized.find("::") >= 0:
		normalized = normalized.split("::", false, 1)[0]
	return normalized


func _unwrap_surface_arrays_box_axial(original_arrays: Array, primitive_type: int, config: Dictionary) -> Dictionary:
	if primitive_type != Mesh.PRIMITIVE_TRIANGLES:
		return {"ok": false, "error": "box_axial currently supports triangle surfaces only."}
	if original_arrays.size() <= Mesh.ARRAY_VERTEX or not (original_arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
		return {"ok": false, "error": "Surface has no vertex array."}
	var vertices: PackedVector3Array = original_arrays[Mesh.ARRAY_VERTEX]
	if vertices.is_empty():
		return {"ok": false, "error": "Surface has no vertices."}
	var normals := PackedVector3Array()
	if original_arrays.size() > Mesh.ARRAY_NORMAL and original_arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
		normals = original_arrays[Mesh.ARRAY_NORMAL]
	var source_uvs := PackedVector2Array()
	if original_arrays.size() > Mesh.ARRAY_TEX_UV and original_arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
		source_uvs = original_arrays[Mesh.ARRAY_TEX_UV]
	var source_uv2 := PackedVector2Array()
	if original_arrays.size() > Mesh.ARRAY_TEX_UV2 and original_arrays[Mesh.ARRAY_TEX_UV2] is PackedVector2Array:
		source_uv2 = original_arrays[Mesh.ARRAY_TEX_UV2]
	var source_colors := PackedColorArray()
	if original_arrays.size() > Mesh.ARRAY_COLOR and original_arrays[Mesh.ARRAY_COLOR] is PackedColorArray:
		source_colors = original_arrays[Mesh.ARRAY_COLOR]
	var triangles := _surface_triangle_indices(original_arrays, primitive_type, vertices.size())
	if triangles.is_empty():
		return {"ok": false, "error": "Surface has no triangle indices."}

	var face_infos: Array = []
	var vertex_to_faces: Dictionary = {}
	for tri_start in range(0, triangles.size(), 3):
		if tri_start + 2 >= triangles.size():
			break
		var i0 := triangles[tri_start]
		var i1 := triangles[tri_start + 1]
		var i2 := triangles[tri_start + 2]
		if i0 < 0 or i1 < 0 or i2 < 0 or i0 >= vertices.size() or i1 >= vertices.size() or i2 >= vertices.size():
			continue
		var face_normal := (vertices[i1] - vertices[i0]).cross(vertices[i2] - vertices[i0]).normalized()
		var bucket := _box_axial_bucket_for_normal(face_normal)
		var face_index := face_infos.size()
		var raw_vertices := PackedInt32Array([i0, i1, i2])
		face_infos.append({
			"face_index": face_index,
			"bucket": bucket,
			"indices": raw_vertices,
			"face_normal": face_normal,
		})
		for vertex_index in raw_vertices:
			var face_list: Array = vertex_to_faces.get(vertex_index, [])
			face_list.append(face_index)
			vertex_to_faces[vertex_index] = face_list
	if face_infos.is_empty():
		return {"ok": false, "error": "Surface did not yield any valid triangles."}

	var component_by_face: Dictionary = {}
	var bucket_components: Dictionary = {}
	var next_component_id := 0
	for face_info_any in face_infos:
		var face_info: Dictionary = face_info_any
		var face_index: int = int(face_info.get("face_index", -1))
		if component_by_face.has(face_index):
			continue
		var bucket: int = int(face_info.get("bucket", 0))
		var component_faces: Array = []
		var stack: Array[int] = [face_index]
		component_by_face[face_index] = next_component_id
		while not stack.is_empty():
			var current_face_index: int = int(stack.pop_back())
			component_faces.append(current_face_index)
			var current_face: Dictionary = face_infos[current_face_index]
			for vertex_index in current_face.get("indices", PackedInt32Array()):
				for neighbor_face_any in vertex_to_faces.get(vertex_index, []):
					var neighbor_face_index := int(neighbor_face_any)
					if component_by_face.has(neighbor_face_index):
						continue
					var neighbor_face: Dictionary = face_infos[neighbor_face_index]
					if int(neighbor_face.get("bucket", -1)) != bucket:
						continue
					component_by_face[neighbor_face_index] = next_component_id
					stack.append(neighbor_face_index)
		var component_list: Array = bucket_components.get(bucket, [])
		component_list.append({
			"component_id": next_component_id,
			"bucket": bucket,
			"faces": component_faces,
		})
		bucket_components[bucket] = component_list
		next_component_id += 1

	var component_layouts: Dictionary = {}
	var resolution := maxi(maxi(int(config.get("fallback_texture_size", Vector2i(1024, 1024)).x), int(config.get("fallback_texture_size", Vector2i(1024, 1024)).y)) * maxi(int(config.get("output_scale", 1)), 1), 64)
	var pad_unit := clampf(float(maxi(int(config.get("unwrap_padding", 4)), 1)) / float(maxi(resolution, 64)), 0.0025, 0.08)
	for bucket_any in bucket_components.keys():
		var bucket: int = int(bucket_any)
		var components: Array = bucket_components[bucket]
		var measured_components: Array = []
		var max_width := 0.0001
		var total_height := 0.0
		for component_any in components:
			var component: Dictionary = component_any
			var raw_uv_by_vertex: Dictionary = {}
			var min_uv := Vector2(INF, INF)
			var max_uv := Vector2(-INF, -INF)
			for face_index_any in component.get("faces", []):
				var face_index := int(face_index_any)
				var face_info: Dictionary = face_infos[face_index]
				for vertex_index_any in face_info.get("indices", PackedInt32Array()):
					var vertex_index := int(vertex_index_any)
					if raw_uv_by_vertex.has(vertex_index):
						continue
					var projected_uv := _box_axial_project_vertex(vertices[vertex_index], bucket)
					raw_uv_by_vertex[vertex_index] = projected_uv
					min_uv.x = minf(min_uv.x, projected_uv.x)
					min_uv.y = minf(min_uv.y, projected_uv.y)
					max_uv.x = maxf(max_uv.x, projected_uv.x)
					max_uv.y = maxf(max_uv.y, projected_uv.y)
			var size_uv := Vector2(maxf(max_uv.x - min_uv.x, 0.0001), maxf(max_uv.y - min_uv.y, 0.0001))
			max_width = maxf(max_width, size_uv.x)
			total_height += size_uv.y
			measured_components.append({
				"component_id": component.get("component_id", -1),
				"bucket": bucket,
				"raw_uv_by_vertex": raw_uv_by_vertex,
				"min_uv": min_uv,
				"size_uv": size_uv,
				"faces": component.get("faces", []),
			})
		total_height += pad_unit * max(0, measured_components.size() - 1)
		var scale := minf((1.0 - pad_unit * 2.0) / max_width, (1.0 - pad_unit * 2.0) / maxf(total_height, 0.0001))
		var cursor_y := pad_unit
		measured_components.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.get("component_id", 0)) < int(b.get("component_id", 0))
		)
		for measured_any in measured_components:
			var measured: Dictionary = measured_any
			component_layouts[int(measured.get("component_id", -1))] = {
				"bucket": bucket,
				"cell_origin": _box_axial_cell_origin(bucket),
				"cell_size": _box_axial_cell_size(),
				"raw_uv_by_vertex": measured.get("raw_uv_by_vertex", {}),
				"min_uv": measured.get("min_uv", Vector2.ZERO),
				"size_uv": measured.get("size_uv", Vector2.ONE),
				"scale": scale,
				"offset": Vector2(pad_unit, cursor_y),
			}
			cursor_y += float((measured.get("size_uv", Vector2.ONE) as Vector2).y) * scale + pad_unit
	var out_vertices := PackedVector3Array()
	var out_normals := PackedVector3Array()
	var out_output_uv := PackedVector2Array()
	var out_raster_uv := PackedVector2Array()
	var out_uv2 := PackedVector2Array()
	var out_colors := PackedColorArray()
	var out_indices := PackedInt32Array()
	var out_chart_indices := PackedInt32Array()
	var out_xrefs := PackedInt32Array()
	var vertex_remap: Dictionary = {}
	for face_info_any in face_infos:
		var face_info: Dictionary = face_info_any
		var component_id := int(component_by_face.get(int(face_info.get("face_index", -1)), -1))
		var layout: Dictionary = component_layouts.get(component_id, {})
		var raw_uv_by_vertex: Dictionary = layout.get("raw_uv_by_vertex", {})
		for vertex_index_any in face_info.get("indices", PackedInt32Array()):
			var vertex_index := int(vertex_index_any)
			var remap_key := "%d:%d" % [component_id, vertex_index]
			if not vertex_remap.has(remap_key):
				var local_uv: Vector2 = raw_uv_by_vertex.get(vertex_index, Vector2.ZERO) - (layout.get("min_uv", Vector2.ZERO) as Vector2)
				var cell_origin: Vector2 = layout.get("cell_origin", Vector2.ZERO)
				var cell_size: Vector2 = layout.get("cell_size", Vector2.ONE)
				var packed_local := (layout.get("offset", Vector2.ZERO) as Vector2) + local_uv * float(layout.get("scale", 1.0))
				var baked_uv := cell_origin + Vector2(packed_local.x * cell_size.x, packed_local.y * cell_size.y)
				var new_index := out_vertices.size()
				vertex_remap[remap_key] = new_index
				out_vertices.append(vertices[vertex_index])
				if not normals.is_empty() and vertex_index < normals.size():
					out_normals.append(normals[vertex_index])
				if not source_uvs.is_empty() and vertex_index < source_uvs.size():
					out_raster_uv.append(source_uvs[vertex_index])
				else:
					out_raster_uv.append(Vector2.ZERO)
				out_output_uv.append(baked_uv)
				if not source_uv2.is_empty() and vertex_index < source_uv2.size():
					out_uv2.append(source_uv2[vertex_index])
				if not source_colors.is_empty() and vertex_index < source_colors.size():
					out_colors.append(source_colors[vertex_index])
				out_chart_indices.append(component_id)
				out_xrefs.append(vertex_index)
			out_indices.append(int(vertex_remap[remap_key]))
	var output_arrays := []
	output_arrays.resize(Mesh.ARRAY_MAX)
	output_arrays[Mesh.ARRAY_VERTEX] = out_vertices
	output_arrays[Mesh.ARRAY_TEX_UV] = out_output_uv
	output_arrays[Mesh.ARRAY_INDEX] = out_indices
	if not out_normals.is_empty():
		output_arrays[Mesh.ARRAY_NORMAL] = out_normals
	if not out_uv2.is_empty():
		output_arrays[Mesh.ARRAY_TEX_UV2] = out_uv2
	if not out_colors.is_empty():
		output_arrays[Mesh.ARRAY_COLOR] = out_colors
	var raster_source_arrays := output_arrays.duplicate(true)
	raster_source_arrays[Mesh.ARRAY_TEX_UV] = out_raster_uv
	return {
		"ok": true,
		"output_arrays": output_arrays,
		"raster_source_arrays": raster_source_arrays,
		"metadata": {
			"chart_indices": out_chart_indices,
			"atlas_indices": PackedInt32Array(),
			"xrefs": out_xrefs,
		},
	}


func _box_axial_bucket_for_normal(normal: Vector3) -> int:
	var abs_normal := Vector3(absf(normal.x), absf(normal.y), absf(normal.z))
	if abs_normal.x >= abs_normal.y and abs_normal.x >= abs_normal.z:
		return 0 if normal.x >= 0.0 else 3
	if abs_normal.y >= abs_normal.x and abs_normal.y >= abs_normal.z:
		return 1 if normal.y >= 0.0 else 4
	return 2 if normal.z >= 0.0 else 5


func _box_axial_project_vertex(vertex: Vector3, bucket: int) -> Vector2:
	match bucket:
		0:
			return Vector2(-vertex.z, vertex.y)
		1:
			return Vector2(vertex.x, -vertex.z)
		2:
			return Vector2(vertex.x, vertex.y)
		3:
			return Vector2(vertex.z, vertex.y)
		4:
			return Vector2(vertex.x, vertex.z)
		5:
			return Vector2(-vertex.x, vertex.y)
	return Vector2(vertex.x, vertex.z)


func _box_axial_cell_origin(bucket: int) -> Vector2:
	return Vector2(float(bucket % 3) / 3.0, float(bucket / 3) / 2.0)


func _box_axial_cell_size() -> Vector2:
	return Vector2(1.0 / 3.0, 1.0 / 2.0)


func _build_uv_template_image(surface_arrays: Array, metadata: Dictionary, size: int) -> Image:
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
		for i in range(uvs.size()):
			indices[i] = i
	var chart_indices := PackedInt32Array()
	if metadata.get("chart_indices", null) is PackedInt32Array:
		chart_indices = metadata.get("chart_indices", PackedInt32Array())
	for tri_start in range(0, indices.size(), 3):
		if tri_start + 2 >= indices.size():
			break
		var i0 := indices[tri_start]
		var i1 := indices[tri_start + 1]
		var i2 := indices[tri_start + 2]
		if i0 < 0 or i1 < 0 or i2 < 0 or i0 >= uvs.size() or i1 >= uvs.size() or i2 >= uvs.size():
			continue
		var chart_index := 0
		if not chart_indices.is_empty() and i0 < chart_indices.size():
			chart_index = chart_indices[i0]
		var edge_color := _chart_color(chart_index)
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

func _bake_surface_to_files(surface_info: Dictionary, original_arrays: Array, baked_arrays: Array, output_root: String, basename: String, source_path: String, config: Dictionary) -> Dictionary:
	var analysis: Dictionary = surface_info.get("analysis", {})
	var bake_size := _resolve_bake_size(analysis, config.get("fallback_texture_size", Vector2i(1024, 1024)), int(config.get("output_scale", 1)))
	var rasterized := _rasterize_surface(surface_info, original_arrays, baked_arrays, analysis, bake_size, bool(config.get("export_emission", true)))
	if not bool(rasterized.get("ok", false)):
		return rasterized

	var dir_error := _ensure_output_directory(output_root)
	if not dir_error.is_empty():
		return {"ok": false, "error": dir_error}

	var albedo_image: Image = rasterized.get("albedo", null)
	var normal_image: Image = rasterized.get("normal", null)
	var orm_image: Image = rasterized.get("orm", null)
	var emission_image: Image = rasterized.get("emission", null)
	var dilation_pixels := maxi(int(config.get("edge_dilation_pixels", 0)), 0)
	if dilation_pixels > 0:
		_dilate_image_edges(albedo_image, dilation_pixels)
		_dilate_image_edges(normal_image, dilation_pixels, DEFAULT_NORMAL_COLOR)
		_dilate_image_edges(orm_image, dilation_pixels, DEFAULT_ORM)
		if emission_image != null:
			_dilate_image_edges(emission_image, dilation_pixels, Color(0.0, 0.0, 0.0, 0.0))

	var created_paths: Array[String] = []
	var albedo_path := output_root.path_join("%s_albedo.png" % basename)
	var normal_path := output_root.path_join("%s_normal.png" % basename)
	var orm_path := output_root.path_join("%s_orm.png" % basename)
	var material_path := output_root.path_join("%s.tres" % basename)
	var save_errors := PackedStringArray()
	save_errors.append_array(_save_image(albedo_image, albedo_path))
	save_errors.append_array(_save_image(normal_image, normal_path))
	save_errors.append_array(_save_image(orm_image, orm_path))
	created_paths.append(albedo_path)
	created_paths.append(normal_path)
	created_paths.append(orm_path)
	var emission_path := ""
	if emission_image != null:
		emission_path = output_root.path_join("%s_emission.png" % basename)
		save_errors.append_array(_save_image(emission_image, emission_path))
		created_paths.append(emission_path)

	var baked_material := _create_baked_material(analysis, albedo_image, normal_image, orm_image, emission_image)
	_attach_material_metadata(
		baked_material,
		analysis,
		source_path,
		str(surface_info.get("label", "")),
		int(surface_info.get("surface_index", -1))
	)
	var material_save_error := ResourceSaver.save(baked_material, material_path)
	if material_save_error != OK:
		save_errors.append("Failed to save baked material to %s: %s" % [material_path, error_string(material_save_error)])
	else:
		created_paths.append(material_path)

	if not save_errors.is_empty():
		return {
			"ok": false,
			"error": "\n".join(save_errors),
			"created_paths": created_paths,
		}

	return {
		"ok": true,
		"material": baked_material,
		"material_path": material_path,
		"created_paths": created_paths,
		"warnings": analysis.get("warnings", PackedStringArray()),
	}


func _rasterize_surface(surface_info: Dictionary, original_arrays: Array, baked_arrays: Array, analysis: Dictionary, bake_size: Vector2i, include_emission: bool) -> Dictionary:
	var source_vertices_variant: Variant = original_arrays[Mesh.ARRAY_VERTEX]
	var source_uv_variant: Variant = original_arrays[Mesh.ARRAY_TEX_UV]
	var source_normals_variant: Variant = original_arrays[Mesh.ARRAY_NORMAL]
	var source_colors_variant: Variant = original_arrays[Mesh.ARRAY_COLOR]
	var baked_uv_variant: Variant = baked_arrays[Mesh.ARRAY_TEX_UV]
	if not (source_vertices_variant is PackedVector3Array):
		return {"ok": false, "error": "Target surface has no vertex array."}
	if not (source_uv_variant is PackedVector2Array):
		return {"ok": false, "error": "Target surface has no source UV1 array."}
	if not (baked_uv_variant is PackedVector2Array):
		return {"ok": false, "error": "Unwrapped surface has no baked UV1 array."}

	var vertices: PackedVector3Array = source_vertices_variant
	var source_uvs: PackedVector2Array = source_uv_variant
	var baked_uvs: PackedVector2Array = baked_uv_variant
	var normals: PackedVector3Array = PackedVector3Array()
	if source_normals_variant is PackedVector3Array:
		normals = source_normals_variant
	var colors: PackedColorArray = PackedColorArray()
	if source_colors_variant is PackedColorArray:
		colors = source_colors_variant
	if vertices.is_empty() or source_uvs.is_empty() or baked_uvs.is_empty():
		return {"ok": false, "error": "Target surface is missing vertices or UV data."}

	var transform: Transform3D = surface_info.get("transform", Transform3D.IDENTITY)
	var vertex_states: Array = []
	vertex_states.resize(vertices.size())
	for i in range(vertices.size()):
		var local_position: Vector3 = vertices[i]
		var world_position := transform * local_position
		var local_normal := Vector3.UP
		if i < normals.size():
			local_normal = normals[i].normalized()
		var world_normal := (transform.basis * local_normal).normalized()
		var color := Color.WHITE
		if i < colors.size():
			color = colors[i]
		vertex_states[i] = {
			"local_position": local_position,
			"world_position": world_position,
			"local_normal": local_normal,
			"world_normal": world_normal,
			"source_uv": source_uvs[i],
			"bake_uv": baked_uvs[i],
			"color": color,
		}

	var albedo_image := Image.create(bake_size.x, bake_size.y, false, Image.FORMAT_RGBA8)
	var normal_image := Image.create(bake_size.x, bake_size.y, false, Image.FORMAT_RGBA8)
	var orm_image := Image.create(bake_size.x, bake_size.y, false, Image.FORMAT_RGBA8)
	var emission_image: Image = null
	albedo_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	normal_image.fill(Color(0.5, 0.5, 1.0, 0.0))
	orm_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	if include_emission:
		emission_image = Image.create(bake_size.x, bake_size.y, false, Image.FORMAT_RGBA8)
		emission_image.fill(Color(0.0, 0.0, 0.0, 0.0))

	var coverage := PackedByteArray()
	coverage.resize(bake_size.x * bake_size.y)
	var indices: PackedInt32Array = PackedInt32Array()
	var indices_variant: Variant = original_arrays[Mesh.ARRAY_INDEX]
	if indices_variant is PackedInt32Array:
		indices = indices_variant
	if indices.is_empty():
		indices.resize(vertices.size())
		for i in range(vertices.size()):
			indices[i] = i

	for tri_start in range(0, indices.size(), 3):
		if tri_start + 2 >= indices.size():
			break
		var i0 := indices[tri_start]
		var i1 := indices[tri_start + 1]
		var i2 := indices[tri_start + 2]
		if i0 < 0 or i1 < 0 or i2 < 0:
			continue
		if i0 >= vertex_states.size() or i1 >= vertex_states.size() or i2 >= vertex_states.size():
			continue
		_rasterize_triangle(vertex_states[i0], vertex_states[i1], vertex_states[i2], analysis, bake_size, albedo_image, normal_image, orm_image, emission_image, coverage)

	return {
		"ok": true,
		"albedo": albedo_image,
		"normal": normal_image,
		"orm": orm_image,
		"emission": emission_image,
	}


func _rasterize_triangle(v0: Dictionary, v1: Dictionary, v2: Dictionary, analysis: Dictionary, bake_size: Vector2i, albedo_image: Image, normal_image: Image, orm_image: Image, emission_image: Image, coverage: PackedByteArray) -> void:
	var uv0: Vector2 = v0.get("bake_uv", Vector2.ZERO)
	var uv1: Vector2 = v1.get("bake_uv", Vector2.ZERO)
	var uv2: Vector2 = v2.get("bake_uv", Vector2.ZERO)
	var p0 := Vector2(uv0.x * float(bake_size.x - 1), uv0.y * float(bake_size.y - 1))
	var p1 := Vector2(uv1.x * float(bake_size.x - 1), uv1.y * float(bake_size.y - 1))
	var p2 := Vector2(uv2.x * float(bake_size.x - 1), uv2.y * float(bake_size.y - 1))
	var area := _edge_function(p0, p1, p2)
	if absf(area) <= EPSILON:
		return

	var world_p0: Vector3 = v0.get("world_position", Vector3.ZERO)
	var world_p1: Vector3 = v1.get("world_position", Vector3.ZERO)
	var world_p2: Vector3 = v2.get("world_position", Vector3.ZERO)
	var source_basis := _build_triangle_basis(world_p0, world_p1, world_p2, v0.get("source_uv", Vector2.ZERO), v1.get("source_uv", Vector2.ZERO), v2.get("source_uv", Vector2.ZERO), ((world_p1 - world_p0).cross(world_p2 - world_p0)).normalized())
	var output_basis := _build_triangle_basis(world_p0, world_p1, world_p2, uv0, uv1, uv2, ((world_p1 - world_p0).cross(world_p2 - world_p0)).normalized())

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
				"vertex_color": (v0.get("color", Color.WHITE) as Color).lerp(v1.get("color", Color.WHITE) as Color, bary.y).lerp(v2.get("color", Color.WHITE) as Color, bary.z),
			}
			var shaded := _sample_material_analysis(analysis, sample_state, source_basis)
			if not bool(shaded.get("ok", false)):
				continue
			var output_tangent_normal := _world_normal_to_tangent(shaded.get("world_normal", Vector3.UP), output_basis)
			var tangent_normal_color := Color(output_tangent_normal.x * 0.5 + 0.5, output_tangent_normal.y * 0.5 + 0.5, output_tangent_normal.z * 0.5 + 0.5, 1.0)
			var albedo: Color = shaded.get("albedo", Color.WHITE)
			var orm: Color = shaded.get("orm", DEFAULT_ORM)
			var emission: Color = shaded.get("emission", Color(0.0, 0.0, 0.0, 1.0))
			albedo_image.set_pixel(px, py, albedo)
			normal_image.set_pixel(px, py, tangent_normal_color)
			orm_image.set_pixel(px, py, orm)
			if emission_image != null:
				emission_image.set_pixel(px, py, emission)
			coverage[py * bake_size.x + px] = 1


func _sample_material_analysis(analysis: Dictionary, sample_state: Dictionary, source_basis: Dictionary) -> Dictionary:
	var layers: Array = analysis.get("layers", [])
	if layers.is_empty():
		return {"ok": false}
	var accum_albedo := Color(0.0, 0.0, 0.0, 0.0)
	var accum_orm := DEFAULT_ORM
	var accum_emission := Color(0.0, 0.0, 0.0, 1.0)
	var accum_world_normal: Vector3 = sample_state.get("world_normal", Vector3.UP)
	var initialized := false
	for layer in layers:
		var sampled := _sample_layer(layer, sample_state, source_basis)
		if not bool(sampled.get("ok", false)):
			continue
		var sampled_albedo: Color = sampled.get("albedo", Color.WHITE)
		var sampled_orm: Color = sampled.get("orm", DEFAULT_ORM)
		var sampled_emission: Color = sampled.get("emission", Color(0.0, 0.0, 0.0, 1.0))
		var sampled_world_normal: Vector3 = sampled.get("world_normal", sample_state.get("world_normal", Vector3.UP))
		if not initialized:
			accum_albedo = sampled_albedo
			accum_orm = sampled_orm
			accum_emission = sampled_emission
			accum_world_normal = sampled_world_normal
			initialized = true
			continue
		var alpha: float = clampf(float(sampled.get("alpha", 1.0)), 0.0, 1.0)
		var blend_mode: int = int(sampled.get("blend_mode", BaseMaterial3D.BLEND_MODE_MIX))
		match blend_mode:
			BaseMaterial3D.BLEND_MODE_ADD:
				accum_albedo = Color(
					clampf(accum_albedo.r + sampled_albedo.r * alpha, 0.0, 1.0),
					clampf(accum_albedo.g + sampled_albedo.g * alpha, 0.0, 1.0),
					clampf(accum_albedo.b + sampled_albedo.b * alpha, 0.0, 1.0),
					clampf(accum_albedo.a + sampled_albedo.a * alpha, 0.0, 1.0)
				)
				accum_orm = accum_orm.lerp(sampled_orm, alpha)
				accum_emission = Color(
					accum_emission.r + sampled_emission.r * alpha,
					accum_emission.g + sampled_emission.g * alpha,
					accum_emission.b + sampled_emission.b * alpha,
					1.0
				)
			BaseMaterial3D.BLEND_MODE_MUL:
				accum_albedo = Color(
					accum_albedo.r * lerpf(1.0, sampled_albedo.r, alpha),
					accum_albedo.g * lerpf(1.0, sampled_albedo.g, alpha),
					accum_albedo.b * lerpf(1.0, sampled_albedo.b, alpha),
					clampf(accum_albedo.a, sampled_albedo.a, 1.0)
				)
				accum_orm = accum_orm.lerp(sampled_orm, alpha)
				accum_emission = accum_emission.lerp(sampled_emission, alpha)
			_:
				accum_albedo = accum_albedo.lerp(sampled_albedo, alpha)
				accum_orm = accum_orm.lerp(sampled_orm, alpha)
				accum_emission = accum_emission.lerp(sampled_emission, alpha)
		accum_world_normal = (accum_world_normal.lerp(sampled_world_normal, alpha)).normalized()

	if not initialized:
		return {"ok": false}
	return {
		"ok": true,
		"albedo": accum_albedo,
		"orm": accum_orm,
		"emission": accum_emission,
		"world_normal": accum_world_normal.normalized(),
	}


func _sample_layer(layer: Dictionary, sample_state: Dictionary, source_basis: Dictionary) -> Dictionary:
	match str(layer.get("kind", "")):
		"terrain":
			return _sample_terrain_layer(layer, sample_state, source_basis)
		"pbr":
			return _sample_pbr_layer(layer, sample_state, source_basis)
	return {"ok": false}


func _sample_terrain_layer(layer: Dictionary, sample_state: Dictionary, source_basis: Dictionary) -> Dictionary:
	var material: ShaderMaterial = layer.get("material", null)
	if material == null:
		return {"ok": false}
	var world_normal: Vector3 = sample_state.get("world_normal", Vector3.UP)
	var local_position: Vector3 = sample_state.get("local_position", Vector3.ZERO)
	var world_position: Vector3 = sample_state.get("world_position", Vector3.ZERO)
	var source_uv: Vector2 = sample_state.get("source_uv", Vector2.ZERO)
	var slope_factor := _terrain_slope_factor_from_normal(material, world_normal)
	var altitude_sample: float = local_position.y + _get_float_param(material, "altitude_world_offset", 0.0)
	if bool(_get_param(material, "use_world_altitude", true)):
		altitude_sample = world_position.y + _get_float_param(material, "altitude_world_offset", 0.0)
	var altitude_factor := _terrain_altitude_factor(material, altitude_sample)
	var blend := _terrain_blend_factor(material, slope_factor, altitude_factor)

	var sample_a := _sample_terrain_submaterial(material, "a", sample_state, source_basis)
	var sample_b := _sample_terrain_submaterial(material, "b", sample_state, source_basis)
	var albedo_a: Color = sample_a.get("albedo", Color.WHITE)
	var albedo_b: Color = sample_b.get("albedo", Color.WHITE)
	var orm_a: Color = sample_a.get("orm", DEFAULT_ORM)
	var orm_b: Color = sample_b.get("orm", DEFAULT_ORM)
	var world_normal_a: Vector3 = sample_a.get("world_normal", world_normal)
	var world_normal_b: Vector3 = sample_b.get("world_normal", world_normal)
	var albedo: Color = _terrain_blend_albedo(material, albedo_a, albedo_b, blend)
	var orm: Color = orm_a.lerp(orm_b, blend)
	var world_normal_value: Vector3 = world_normal_a.lerp(world_normal_b, blend).normalized()
	var emission := Color(0.0, 0.0, 0.0, 1.0)
	return {
		"ok": true,
		"albedo": albedo,
		"orm": orm,
		"emission": emission,
		"world_normal": world_normal_value,
		"alpha": albedo.a,
		"blend_mode": BaseMaterial3D.BLEND_MODE_MIX,
	}


func _terrain_blend_albedo(material: ShaderMaterial, albedo_a: Color, albedo_b: Color, blend: float) -> Color:
	var mode: int = int(_get_param(material, "albedo_blend_mode", 0))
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


func _sample_pbr_layer(layer: Dictionary, sample_state: Dictionary, source_basis: Dictionary) -> Dictionary:
	var source_material: BaseMaterial3D = layer.get("material", null)
	if source_material == null:
		return {"ok": false}
	var albedo_sample := _sample_pbr_color(layer, sample_state)
	var orm_sample := _sample_pbr_orm(layer, sample_state)
	var world_normal := _sample_pbr_world_normal(layer, sample_state, source_basis)
	var emission := _sample_pbr_emission(layer, sample_state)
	if bool(layer.get("use_vertex_color_as_albedo", false)):
		var vertex_color: Color = sample_state.get("vertex_color", Color.WHITE)
		albedo_sample = Color(
			albedo_sample.r * vertex_color.r,
			albedo_sample.g * vertex_color.g,
			albedo_sample.b * vertex_color.b,
			albedo_sample.a * vertex_color.a
		)
	var alpha := 1.0
	var transparency := int(layer.get("transparency", BaseMaterial3D.TRANSPARENCY_DISABLED))
	if transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		alpha = clampf(albedo_sample.a, 0.0, 1.0)
		if transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and alpha < float(layer.get("alpha_scissor_threshold", 0.5)):
			alpha = 0.0
	return {
		"ok": true,
		"albedo": albedo_sample,
		"orm": orm_sample,
		"emission": emission,
		"world_normal": world_normal,
		"alpha": alpha,
		"blend_mode": int(layer.get("blend_mode", BaseMaterial3D.BLEND_MODE_MIX)),
	}


func _sample_pbr_color(layer: Dictionary, sample_state: Dictionary) -> Color:
	var tint: Color = layer.get("albedo_color", Color.WHITE)
	var texture_color := _sample_projected_color(layer.get("albedo_texture", {}), sample_state, layer, DEFAULT_ALBEDO)
	return Color(texture_color.r * tint.r, texture_color.g * tint.g, texture_color.b * tint.b, texture_color.a * tint.a)


func _sample_pbr_orm(layer: Dictionary, sample_state: Dictionary) -> Color:
	var orm_texture: Dictionary = layer.get("orm_texture", {})
	if not orm_texture.is_empty():
		var orm_value := _sample_projected_color(orm_texture, sample_state, layer, DEFAULT_ORM)
		return Color(orm_value.r, orm_value.g, orm_value.b, 1.0)
	var ao: float = float(layer.get("ao", 1.0))
	var roughness: float = float(layer.get("roughness", 1.0))
	var metallic: float = float(layer.get("metallic", 0.0))
	if layer.get("ao_texture", {}).size() > 0:
		ao = _sample_projected_channel(layer.get("ao_texture", {}), sample_state, layer, int(layer.get("ao_texture_channel", BaseMaterial3D.TEXTURE_CHANNEL_RED)), float(ao))
	if layer.get("roughness_texture", {}).size() > 0:
		roughness = float(roughness) * _sample_projected_channel(layer.get("roughness_texture", {}), sample_state, layer, int(layer.get("roughness_texture_channel", BaseMaterial3D.TEXTURE_CHANNEL_GREEN)), 1.0)
	if layer.get("metallic_texture", {}).size() > 0:
		metallic = float(metallic) * _sample_projected_channel(layer.get("metallic_texture", {}), sample_state, layer, int(layer.get("metallic_texture_channel", BaseMaterial3D.TEXTURE_CHANNEL_BLUE)), 1.0)
	return Color(clampf(float(ao), 0.0, 1.0), clampf(float(roughness), 0.0, 1.0), clampf(float(metallic), 0.0, 1.0), 1.0)


func _sample_pbr_world_normal(layer: Dictionary, sample_state: Dictionary, source_basis: Dictionary) -> Vector3:
	var world_normal: Vector3 = sample_state.get("world_normal", Vector3.UP)
	var texture_data: Dictionary = layer.get("normal_texture", {})
	if texture_data.is_empty():
		return world_normal
	var projection_mode := str(layer.get("projection_mode", "uv"))
	var normal_scale := float(layer.get("normal_scale", 1.0))
	if projection_mode == "uv":
		var tangent_normal := _sample_projected_normal(texture_data, sample_state, layer, DEFAULT_NORMAL, normal_scale)
		return _tangent_to_world(tangent_normal, source_basis)
	return _sample_projected_world_normal(texture_data, sample_state, layer, world_normal, normal_scale)


func _sample_pbr_emission(layer: Dictionary, sample_state: Dictionary) -> Color:
	if not bool(layer.get("emission_enabled", false)):
		return Color(0.0, 0.0, 0.0, 1.0)
	var emission_color: Color = layer.get("emission_color", Color.WHITE)
	var texture_data: Dictionary = layer.get("emission_texture", {})
	var sampled := Color.WHITE
	if not texture_data.is_empty():
		sampled = _sample_projected_color(texture_data, sample_state, layer, Color.WHITE)
	return Color(
		sampled.r * emission_color.r,
		sampled.g * emission_color.g,
		sampled.b * emission_color.b,
		1.0
	)


func _sample_terrain_submaterial(material: ShaderMaterial, suffix: String, sample_state: Dictionary, source_basis: Dictionary) -> Dictionary:
	var projection_mode: int = int(_get_param(material, "projection_mode", 0))
	var base_layer := {
		"projection_mode": "uv",
		"uv_scale": Vector3((_get_param(material, "uv_scale_%s" % suffix, Vector2.ONE) as Vector2).x, (_get_param(material, "uv_scale_%s" % suffix, Vector2.ONE) as Vector2).y, 1.0),
		"uv_offset": Vector3((_get_param(material, "uv_offset_%s" % suffix, Vector2.ZERO) as Vector2).x, (_get_param(material, "uv_offset_%s" % suffix, Vector2.ZERO) as Vector2).y, 0.0),
		"triplanar_sharpness": float(_get_param(material, "triplanar_sharpness", 6.0)),
		"triplanar_world_offset": _get_param(material, "triplanar_world_offset", Vector3.ZERO),
		"triplanar_object_offset": _get_param(material, "triplanar_object_offset", Vector3.ZERO),
		"uv1_scale": _get_param(material, "triplanar_scale_%s" % suffix, Vector3.ONE),
		"uv1_offset": _get_param(material, "triplanar_offset_%s" % suffix, Vector3.ZERO),
	}
	if projection_mode == 1:
		base_layer["projection_mode"] = "object_triplanar"
	elif projection_mode == 2:
		base_layer["projection_mode"] = "world_triplanar"

	var albedo_texture: Dictionary = _texture_to_data(_get_param(material, "albedo_texture_%s" % suffix, null))
	var normal_texture: Dictionary = _texture_to_data(_get_param(material, "normal_texture_%s" % suffix, null))
	var orm_texture: Dictionary = _texture_to_data(_get_param(material, "orm_texture_%s" % suffix, null))
	var albedo := _sample_projected_color(albedo_texture, sample_state, base_layer, DEFAULT_ALBEDO)
	var albedo_tint: Color = _get_param(material, "albedo_tint_%s" % suffix, Color.WHITE)
	albedo = Color(albedo.r * albedo_tint.r, albedo.g * albedo_tint.g, albedo.b * albedo_tint.b, albedo.a * albedo_tint.a)
	var orm := _sample_projected_color(orm_texture, sample_state, base_layer, DEFAULT_ORM)
	var normal_scale := float(_get_param(material, "normal_scale_%s" % suffix, 1.0))
	var world_normal: Vector3 = sample_state.get("world_normal", Vector3.UP)
	if str(base_layer.get("projection_mode", "uv")) == "uv":
		var tangent_normal := _sample_projected_normal(normal_texture, sample_state, base_layer, DEFAULT_NORMAL, normal_scale)
		world_normal = _tangent_to_world(tangent_normal, source_basis)
	else:
		world_normal = _sample_projected_world_normal(normal_texture, sample_state, base_layer, world_normal, normal_scale)
	var roughness := clampf(orm.g * float(_get_param(material, "roughness_multiplier_%s" % suffix, 1.0)), 0.0, 1.0)
	var metallic := clampf(orm.b * float(_get_param(material, "metallic_multiplier_%s" % suffix, 1.0)), 0.0, 1.0)
	return {
		"albedo": Color(albedo.r, albedo.g, albedo.b, albedo.a),
		"orm": Color(clampf(orm.r, 0.0, 1.0), roughness, metallic, 1.0),
		"world_normal": world_normal.normalized(),
	}


func _sample_projected_color(texture_data: Dictionary, sample_state: Dictionary, layer: Dictionary, default_color: Color) -> Color:
	if texture_data.is_empty():
		return default_color
	var projection_mode := str(layer.get("projection_mode", "uv"))
	if projection_mode == "uv":
		var uv := _project_uv(sample_state.get("source_uv", Vector2.ZERO), layer)
		return _sample_texture_repeat(texture_data, uv, default_color)
	return _sample_triplanar_color(texture_data, sample_state, layer, default_color)


func _sample_projected_channel(texture_data: Dictionary, sample_state: Dictionary, layer: Dictionary, channel: int, default_value: float) -> float:
	return _extract_texture_channel(_sample_projected_color(texture_data, sample_state, layer, Color(default_value, default_value, default_value, default_value)), channel)


func _sample_projected_normal(texture_data: Dictionary, sample_state: Dictionary, layer: Dictionary, default_normal: Vector3, normal_scale: float) -> Vector3:
	if texture_data.is_empty():
		return default_normal
	var sampled_color := _sample_projected_color(texture_data, sample_state, layer, DEFAULT_NORMAL_COLOR)
	var tangent_normal := Vector3(sampled_color.r * 2.0 - 1.0, sampled_color.g * 2.0 - 1.0, sampled_color.b * 2.0 - 1.0).normalized()
	tangent_normal.x *= normal_scale
	tangent_normal.y *= normal_scale
	return tangent_normal.normalized()


func _sample_projected_world_normal(texture_data: Dictionary, sample_state: Dictionary, layer: Dictionary, base_world_normal: Vector3, normal_scale: float) -> Vector3:
	if texture_data.is_empty():
		return base_world_normal.normalized()
	var projection_mode := str(layer.get("projection_mode", "uv"))
	if projection_mode == "uv":
		return base_world_normal.normalized()
	var sample_pos := _get_triplanar_sample_position(sample_state, layer)
	var weights := _triplanar_weights(base_world_normal, float(layer.get("triplanar_sharpness", 6.0)))
	var axis_scale := _coerce_vector3(layer.get("uv1_scale", Vector3.ONE), Vector3.ONE)
	var axis_offset := _coerce_vector3(layer.get("uv1_offset", Vector3.ZERO), Vector3.ZERO)
	var p := sample_pos * axis_scale + axis_offset
	var map_x := _decode_normal_map(_sample_texture_repeat(texture_data, Vector2(p.z, p.y), DEFAULT_NORMAL_COLOR))
	var map_y := _decode_normal_map(_sample_texture_repeat(texture_data, Vector2(p.x, p.z), DEFAULT_NORMAL_COLOR))
	var map_z := _decode_normal_map(_sample_texture_repeat(texture_data, Vector2(p.x, p.y), DEFAULT_NORMAL_COLOR))
	map_x.x *= normal_scale
	map_x.y *= normal_scale
	map_y.x *= normal_scale
	map_y.y *= normal_scale
	map_z.x *= normal_scale
	map_z.y *= normal_scale
	var sign_x := -1.0 if base_world_normal.x < 0.0 else 1.0
	var sign_y := -1.0 if base_world_normal.y < 0.0 else 1.0
	var sign_z := -1.0 if base_world_normal.z < 0.0 else 1.0
	var world_x := Vector3(map_x.z * sign_x, map_x.y, map_x.x).normalized()
	var world_y := Vector3(map_y.x, map_y.z * sign_y, map_y.y).normalized()
	var world_z := Vector3(map_z.x, map_z.y, map_z.z * sign_z).normalized()
	var combined := (world_x * weights.x + world_y * weights.y + world_z * weights.z)
	if combined.length_squared() <= EPSILON:
		return base_world_normal.normalized()
	return combined.normalized()


func _sample_triplanar_color(texture_data: Dictionary, sample_state: Dictionary, layer: Dictionary, default_color: Color) -> Color:
	var sample_pos := _get_triplanar_sample_position(sample_state, layer)
	var axis_scale := _coerce_vector3(layer.get("uv1_scale", Vector3.ONE), Vector3.ONE)
	var axis_offset := _coerce_vector3(layer.get("uv1_offset", Vector3.ZERO), Vector3.ZERO)
	var weights := _triplanar_weights(sample_state.get("world_normal", Vector3.UP), float(layer.get("triplanar_sharpness", 6.0)))
	var p := sample_pos * axis_scale + axis_offset
	var sample_x := _sample_texture_repeat(texture_data, Vector2(p.z, p.y), default_color)
	var sample_y := _sample_texture_repeat(texture_data, Vector2(p.x, p.z), default_color)
	var sample_z := _sample_texture_repeat(texture_data, Vector2(p.x, p.y), default_color)
	return Color(
		sample_x.r * weights.x + sample_y.r * weights.y + sample_z.r * weights.z,
		sample_x.g * weights.x + sample_y.g * weights.y + sample_z.g * weights.z,
		sample_x.b * weights.x + sample_y.b * weights.y + sample_z.b * weights.z,
		sample_x.a * weights.x + sample_y.a * weights.y + sample_z.a * weights.z
	)


func _project_uv(base_uv: Vector2, layer: Dictionary) -> Vector2:
	var uv_scale := _coerce_vector3(layer.get("uv_scale", layer.get("uv1_scale", Vector3.ONE)), Vector3.ONE)
	var uv_offset := _coerce_vector3(layer.get("uv_offset", layer.get("uv1_offset", Vector3.ZERO)), Vector3.ZERO)
	return Vector2(base_uv.x * uv_scale.x + uv_offset.x, base_uv.y * uv_scale.y + uv_offset.y)


func _get_triplanar_sample_position(sample_state: Dictionary, layer: Dictionary) -> Vector3:
	var projection_mode := str(layer.get("projection_mode", "uv"))
	if projection_mode == "world_triplanar":
		return sample_state.get("world_position", Vector3.ZERO) + _coerce_vector3(layer.get("triplanar_world_offset", Vector3.ZERO), Vector3.ZERO)
	return sample_state.get("local_position", Vector3.ZERO) + _coerce_vector3(layer.get("triplanar_object_offset", Vector3.ZERO), Vector3.ZERO)


func _analyze_material(material: Material) -> Dictionary:
	if material == null:
		return {"supported": false, "reason": "No active material was resolved."}
	var warnings := PackedStringArray()
	var terrain_material := _resolve_terrain_blend_material(material)
	if terrain_material != null:
		if bool(_get_param(terrain_material, "environment_response_enabled", false)):
			return {"supported": false, "reason": "Terrain material uses dynamic environment response and is intentionally skipped."}
		var layers: Array = [{"kind": "terrain", "material": terrain_material}]
		var overlay_result := _append_base_material_next_passes(material.next_pass, layers, warnings)
		if not bool(overlay_result.get("ok", true)):
			return {"supported": false, "reason": overlay_result.get("reason", "Unsupported terrain next_pass chain.")}
		var terrain_world_triplanar_snapshot := _analysis_uses_world_triplanar(layers)
		if terrain_world_triplanar_snapshot:
			warnings.append("World-triplanar terrain material was baked as a snapshot of its current placement.")
		return {
			"supported": true,
			"family": "terrain",
			"layers": layers,
			"render_state_source": null,
			"source_material": material,
			"warnings": warnings,
			"world_triplanar_snapshot": terrain_world_triplanar_snapshot,
		}
	if material is ShaderMaterial:
		return {"supported": false, "reason": _unsupported_shader_reason(material as ShaderMaterial)}
	if not (material is BaseMaterial3D):
		return {"supported": false, "reason": "Unsupported material type %s." % material.get_class()}
	var layers: Array = []
	var current: Material = material
	var root_source: BaseMaterial3D = material as BaseMaterial3D
	while current != null:
		if not (current is BaseMaterial3D):
			return {"supported": false, "reason": "next_pass chain includes non-BaseMaterial3D material %s." % current.get_class()}
		layers.append(_describe_base_material(current as BaseMaterial3D))
		current = (current as BaseMaterial3D).next_pass
	var pbr_world_triplanar_snapshot := _analysis_uses_world_triplanar(layers)
	if pbr_world_triplanar_snapshot:
		warnings.append("World-triplanar material was baked as a snapshot of its current placement.")
	return {
		"supported": true,
		"family": "pbr",
		"layers": layers,
		"render_state_source": root_source,
		"source_material": material,
		"warnings": warnings,
		"world_triplanar_snapshot": pbr_world_triplanar_snapshot,
	}


func _append_base_material_next_passes(next_pass: Material, layers: Array, warnings: PackedStringArray) -> Dictionary:
	var current := next_pass
	while current != null:
		if not (current is BaseMaterial3D):
			return {"ok": false, "reason": "next_pass chain includes unsupported %s." % current.get_class()}
		layers.append(_describe_base_material(current as BaseMaterial3D))
		current = (current as BaseMaterial3D).next_pass
	return {"ok": true}


func _describe_base_material(material: BaseMaterial3D) -> Dictionary:
	var texture_repeat_enabled := true
	if material.has_method("get_flag"):
		texture_repeat_enabled = material.get_flag(BaseMaterial3D.FLAG_USE_TEXTURE_REPEAT)
	var world_triplanar := false
	var triplanar := false
	if material.has_method("get_flag"):
		world_triplanar = material.get_flag(BaseMaterial3D.FLAG_UV1_USE_WORLD_TRIPLANAR)
		triplanar = material.get_flag(BaseMaterial3D.FLAG_UV1_USE_TRIPLANAR)
	elif _has_property(material, "uv1_world_triplanar") and _has_property(material, "uv1_triplanar"):
		world_triplanar = bool(material.get("uv1_world_triplanar"))
		triplanar = bool(material.get("uv1_triplanar"))
	var projection_mode := "uv"
	if triplanar:
		projection_mode = "world_triplanar" if world_triplanar else "object_triplanar"
	return {
		"kind": "pbr",
		"material": material,
		"projection_mode": projection_mode,
		"albedo_color": material.albedo_color,
		"albedo_texture": _texture_to_data(material.albedo_texture),
		"normal_texture": _texture_to_data(material.normal_texture),
		"normal_scale": material.normal_scale,
		"orm_texture": _texture_to_data(material.orm_texture),
		"roughness": material.roughness,
		"metallic": material.metallic,
		"ao": 1.0,
		"ao_texture": _texture_to_data(material.ao_texture if _has_property(material, "ao_texture") else null),
		"ao_texture_channel": int(material.get("ao_texture_channel")) if _has_property(material, "ao_texture_channel") else BaseMaterial3D.TEXTURE_CHANNEL_RED,
		"roughness_texture": _texture_to_data(material.roughness_texture if _has_property(material, "roughness_texture") else null),
		"roughness_texture_channel": int(material.get("roughness_texture_channel")) if _has_property(material, "roughness_texture_channel") else BaseMaterial3D.TEXTURE_CHANNEL_GREEN,
		"metallic_texture": _texture_to_data(material.metallic_texture if _has_property(material, "metallic_texture") else null),
		"metallic_texture_channel": int(material.get("metallic_texture_channel")) if _has_property(material, "metallic_texture_channel") else BaseMaterial3D.TEXTURE_CHANNEL_BLUE,
		"emission_enabled": material.emission_enabled if _has_property(material, "emission_enabled") else material.get_feature(BaseMaterial3D.FEATURE_EMISSION),
		"emission_color": material.emission * (material.emission_energy_multiplier if _has_property(material, "emission_energy_multiplier") else 1.0),
		"emission_texture": _texture_to_data(material.emission_texture if _has_property(material, "emission_texture") else null),
		"uv_scale": material.uv1_scale,
		"uv_offset": material.uv1_offset,
		"uv1_scale": material.uv1_scale,
		"uv1_offset": material.uv1_offset,
		"triplanar_sharpness": material.uv1_triplanar_sharpness if _has_property(material, "uv1_triplanar_sharpness") else 6.0,
		"triplanar_world_offset": Vector3.ZERO,
		"triplanar_object_offset": Vector3.ZERO,
		"transparency": material.transparency,
		"alpha_scissor_threshold": material.alpha_scissor_threshold if _has_property(material, "alpha_scissor_threshold") else 0.5,
		"blend_mode": material.blend_mode if _has_property(material, "blend_mode") else BaseMaterial3D.BLEND_MODE_MIX,
		"use_vertex_color_as_albedo": bool(material.get("vertex_color_use_as_albedo")) if _has_property(material, "vertex_color_use_as_albedo") else material.get_flag(BaseMaterial3D.FLAG_ALBEDO_FROM_VERTEX_COLOR),
		"use_texture_repeat": texture_repeat_enabled,
	}


func _resolve_bake_size(analysis: Dictionary, fallback_texture_size: Vector2i, output_scale: int) -> Vector2i:
	var width := maxi(fallback_texture_size.x, 1)
	var height := maxi(fallback_texture_size.y, 1)
	for layer in analysis.get("layers", []):
		for texture_key in ["albedo_texture", "normal_texture", "orm_texture", "emission_texture", "ao_texture", "roughness_texture", "metallic_texture"]:
			var texture_data: Dictionary = layer.get(texture_key, {})
			var image: Image = texture_data.get("image", null)
			if image == null or image.is_empty():
				continue
			width = maxi(width, image.get_width())
			height = maxi(height, image.get_height())
	for layer in analysis.get("layers", []):
		if str(layer.get("kind", "")) != "terrain":
			continue
		for suffix in ["a", "b"]:
			for texture_name in ["albedo_texture_%s" % suffix, "normal_texture_%s" % suffix, "orm_texture_%s" % suffix]:
				var texture_data: Dictionary = _texture_to_data(_get_param(layer.get("material", null), texture_name, null))
				var image: Image = texture_data.get("image", null)
				if image == null or image.is_empty():
					continue
				width = maxi(width, image.get_width())
				height = maxi(height, image.get_height())
	var scale := maxi(output_scale, 1)
	return Vector2i(width * scale, height * scale)


func _create_baked_material(analysis: Dictionary, albedo_image: Image, normal_image: Image, orm_image: Image, emission_image: Image) -> StandardMaterial3D:
	var baked := StandardMaterial3D.new()
	var render_source: BaseMaterial3D = analysis.get("render_state_source", null)
	if render_source != null:
		_copy_render_state(baked, render_source)
	baked.resource_name = _build_output_material_name(analysis)
	baked.albedo_color = Color.WHITE
	baked.albedo_texture = ImageTexture.create_from_image(albedo_image)
	baked.normal_enabled = true
	baked.normal_texture = ImageTexture.create_from_image(normal_image)
	baked.normal_scale = 1.0
	baked.orm_texture = ImageTexture.create_from_image(orm_image)
	baked.uv1_scale = Vector3.ONE
	baked.uv1_offset = Vector3.ZERO
	baked.uv1_triplanar = false
	baked.uv1_world_triplanar = false
	baked.next_pass = null
	if emission_image != null:
		baked.emission_enabled = true
		baked.emission_texture = ImageTexture.create_from_image(emission_image)
		baked.emission = Color.WHITE
	return baked


func _copy_render_state(target: BaseMaterial3D, source: BaseMaterial3D) -> void:
	for property_name in [
		"transparency",
		"alpha_scissor_threshold",
		"blend_mode",
		"cull_mode",
		"depth_draw_mode",
		"shading_mode",
		"billboard_mode",
		"render_priority",
		"disable_receive_shadows",
		"no_depth_test"
	]:
		if _has_property(source, property_name) and _has_property(target, property_name):
			target.set(property_name, source.get(property_name))
	if _has_property(source, "alpha_antialiasing") and _has_property(target, "alpha_antialiasing"):
		target.alpha_antialiasing = source.alpha_antialiasing
	if _has_property(source, "alpha_antialiasing_edge") and _has_property(target, "alpha_antialiasing_edge"):
		target.alpha_antialiasing_edge = source.alpha_antialiasing_edge


func _attach_material_metadata(material: Material, analysis: Dictionary, source_path: String, source_node_label: String, surface_index: int) -> void:
	if material == null:
		return
	var source_material: Material = analysis.get("source_material", null)
	material.set_meta(META_SOURCE_PATH, source_path)
	material.set_meta(META_SOURCE_NODE, source_node_label)
	material.set_meta(META_SOURCE_SURFACE, surface_index)
	material.set_meta(META_SOURCE_MATERIAL_PATH, String(source_material.resource_path) if source_material != null else "")
	material.set_meta(META_SOURCE_MATERIAL_NAME, _resolve_material_name(source_material))
	material.set_meta(META_PROJECTION_MODE, _resolve_primary_projection_mode(analysis))
	material.set_meta(META_WORLD_TRIPLANAR_SNAPSHOT, bool(analysis.get("world_triplanar_snapshot", false)))


func _attach_mesh_metadata(mesh: Mesh, source_path: String, source_node: Node3D, surface_infos: Array) -> void:
	if mesh == null:
		return
	mesh.set_meta(META_SOURCE_PATH, source_path)
	mesh.set_meta(META_SOURCE_NODE, _describe_node(source_node))
	for surface_info in surface_infos:
		var surface_index: int = int(surface_info.get("surface_index", -1))
		var analysis: Dictionary = surface_info.get("analysis", {})
		var source_material: Material = surface_info.get("material", null)
		mesh.set_meta("%s_%d" % [META_SOURCE_SURFACE, surface_index], surface_index)
		mesh.set_meta("%s_%d" % [META_SOURCE_MATERIAL_PATH, surface_index], String(source_material.resource_path) if source_material != null else "")
		mesh.set_meta("%s_%d" % [META_SOURCE_MATERIAL_NAME, surface_index], _resolve_material_name(source_material))
		mesh.set_meta("%s_%d" % [META_PROJECTION_MODE, surface_index], _resolve_primary_projection_mode(analysis))
		mesh.set_meta("%s_%d" % [META_WORLD_TRIPLANAR_SNAPSHOT, surface_index], bool(analysis.get("world_triplanar_snapshot", false)))


func _replace_uv1_preserve_uv2(source_arrays: Array, baked_arrays: Array) -> Array:
	var out: Array = source_arrays.duplicate(true)
	if out.size() < Mesh.ARRAY_MAX:
		out.resize(Mesh.ARRAY_MAX)
	var baked_uv_variant: Variant = baked_arrays[Mesh.ARRAY_TEX_UV]
	if baked_uv_variant is PackedVector2Array:
		out[Mesh.ARRAY_TEX_UV] = baked_uv_variant
	return out


func _build_scene_change(node: Node3D, output_mesh: ArrayMesh, output_materials: Array) -> Dictionary:
	var old_surface_materials: Array = []
	if _has_property(node, "surface_materials"):
		var existing_surface_materials: Variant = node.get("surface_materials")
		if existing_surface_materials is Array:
			old_surface_materials = (existing_surface_materials as Array).duplicate(true)
	var old_surface_overrides: Array = []
	if node.has_method("get_surface_override_material"):
		var source_mesh := _get_target_mesh(node)
		var surface_count := source_mesh.get_surface_count() if source_mesh != null else output_materials.size()
		for surface_index in range(surface_count):
			old_surface_overrides.append(node.call("get_surface_override_material", surface_index))
	return {
		"node": node,
		"old_mesh": _get_target_mesh(node),
		"new_mesh": output_mesh,
		"old_material_override": node.get("material_override") if _has_property(node, "material_override") else null,
		"new_material_override": null,
		"old_surface_materials": old_surface_materials,
		"new_surface_materials": output_materials.duplicate(true),
		"old_surface_overrides": old_surface_overrides,
	}


func _apply_scene_change_to_undo(change: Dictionary, undo_redo: EditorUndoRedoManager) -> void:
	var node: Node3D = change.get("node", null)
	if node == null:
		return
	if _has_property(node, "mesh"):
		undo_redo.add_do_property(node, "mesh", change.get("new_mesh", null))
		undo_redo.add_undo_property(node, "mesh", change.get("old_mesh", null))
	if _has_property(node, "material_override"):
		undo_redo.add_do_property(node, "material_override", change.get("new_material_override", null))
		undo_redo.add_undo_property(node, "material_override", change.get("old_material_override", null))
	if _has_property(node, "surface_materials"):
		undo_redo.add_do_property(node, "surface_materials", change.get("new_surface_materials", []))
		undo_redo.add_undo_property(node, "surface_materials", change.get("old_surface_materials", []))
	elif node.has_method("set_surface_override_material"):
		var new_surface_materials: Array = change.get("new_surface_materials", [])
		var old_surface_overrides: Array = change.get("old_surface_overrides", [])
		for surface_index in range(new_surface_materials.size()):
			undo_redo.add_do_method(node, "set_surface_override_material", surface_index, new_surface_materials[surface_index])
			var old_override: Variant = old_surface_overrides[surface_index] if surface_index < old_surface_overrides.size() else null
			undo_redo.add_undo_method(node, "set_surface_override_material", surface_index, old_override)


func _apply_scene_change_direct(change: Dictionary) -> void:
	var node: Node3D = change.get("node", null)
	if node == null:
		return
	if _has_property(node, "mesh"):
		node.set("mesh", change.get("new_mesh", null))
	if _has_property(node, "material_override"):
		node.set("material_override", change.get("new_material_override", null))
	if _has_property(node, "surface_materials"):
		node.set("surface_materials", change.get("new_surface_materials", []))
	elif node.has_method("set_surface_override_material"):
		var new_surface_materials: Array = change.get("new_surface_materials", [])
		for surface_index in range(new_surface_materials.size()):
			node.call("set_surface_override_material", surface_index, new_surface_materials[surface_index])


func _resolve_active_surface_material(node: Node3D, mesh: Mesh, surface_index: int) -> Material:
	if node != null and node.has_method("get_active_material"):
		var active_material: Variant = node.call("get_active_material", surface_index)
		if active_material is Material:
			return active_material as Material
	if node != null and _has_property(node, "material_override"):
		var material_override: Variant = node.get("material_override")
		if material_override is Material:
			return material_override as Material
	if node != null and _has_property(node, "surface_materials"):
		var surface_materials_any: Variant = node.get("surface_materials")
		if surface_materials_any is Array:
			var surface_materials: Array = surface_materials_any
			if surface_index >= 0 and surface_index < surface_materials.size():
				var surface_mat: Variant = surface_materials[surface_index]
				if surface_mat is Material:
					return surface_mat as Material
	if node != null and node.has_method("get_surface_override_material"):
		var surface_override: Variant = node.call("get_surface_override_material", surface_index)
		if surface_override is Material:
			return surface_override as Material
	if mesh != null:
		return mesh.surface_get_material(surface_index)
	return null


func _resolve_terrain_blend_material(material: Material) -> ShaderMaterial:
	if material == null:
		return null
	if material is TerrainSlopeAltitudeTwoMaterialShaderMaterial:
		return material
	if not (material is ShaderMaterial):
		return null
	var shader_material: ShaderMaterial = material as ShaderMaterial
	if shader_material.shader == TERRAIN_BLEND_SHADER:
		return _wrap_plain_terrain_blend_material(shader_material)
	var shader_path := String(shader_material.shader.resource_path).strip_edges() if shader_material.shader != null else ""
	if shader_path == TERRAIN_BLEND_SHADER_PATH:
		return _wrap_plain_terrain_blend_material(shader_material)
	return null


func _wrap_plain_terrain_blend_material(source_material: ShaderMaterial) -> ShaderMaterial:
	if source_material == null:
		return null
	var wrapped: ShaderMaterial = TERRAIN_BLEND_WRAPPER_SCRIPT.new()
	wrapped.shader = TERRAIN_BLEND_SHADER
	for uniform_data_any in TERRAIN_BLEND_SHADER.get_shader_uniform_list():
		if not (uniform_data_any is Dictionary):
			continue
		var uniform_data: Dictionary = uniform_data_any
		var uniform_name := str(uniform_data.get("name", ""))
		if uniform_name.is_empty():
			continue
		wrapped.set_shader_parameter(uniform_name, source_material.get_shader_parameter(uniform_name))
	wrapped.resource_name = source_material.resource_name
	wrapped.next_pass = source_material.next_pass
	return wrapped


func _unsupported_shader_reason(material: ShaderMaterial) -> String:
	if material == null:
		return "Unsupported ShaderMaterial."
	var shader_class_name: String = material.get_class()
	if shader_class_name == "EnvironmentBlend4WayShaderMaterial":
		return "EnvironmentBlend4Way materials are intentionally skipped."
	var shader_path := String(material.shader.resource_path).to_lower() if material.shader != null else ""
	if shader_path.find("water") >= 0 or shader_path.find("dfw") >= 0:
		return "Dynamic water/DFW shader materials are intentionally skipped."
	return "Custom ShaderMaterial %s is not supported by the selected-mesh baker." % shader_class_name


func _analysis_uses_world_triplanar(layers: Array) -> bool:
	for layer in layers:
		if str(layer.get("projection_mode", "")) == "world_triplanar":
			return true
	return false


func _resolve_primary_projection_mode(analysis: Dictionary) -> String:
	for layer in analysis.get("layers", []):
		var projection_mode := str(layer.get("projection_mode", ""))
		if not projection_mode.is_empty():
			return projection_mode
	return "uv"


func _build_output_material_name(analysis: Dictionary) -> String:
	var source_material: Material = analysis.get("source_material", null)
	var base_name := _resolve_material_name(source_material)
	return "%s_baked_standard" % _sanitize_name(base_name)


func _build_bake_basename(source_id: String, surface_index: int, material: Material) -> String:
	return _sanitize_name("%s_surface_%d_%s" % [source_id, surface_index, _resolve_material_name(material)])


func _resolve_material_name(material: Material) -> String:
	if material == null:
		return "material"
	var resource_name := String(material.resource_name).strip_edges()
	if not resource_name.is_empty():
		return resource_name
	var resource_path := String(material.resource_path).strip_edges()
	if not resource_path.is_empty():
		return resource_path.get_file().get_basename()
	return material.get_class()


func _describe_node(node: Node) -> String:
	if node == null:
		return "<null>"
	var relative_path := _get_preferred_relative_node_path(node)
	if not relative_path.is_empty():
		return relative_path
	return node.name if not node.name.is_empty() else node.get_class()


func _build_compact_source_id(source_path: String, node: Node, fallback_label: String = "") -> String:
	var parts: PackedStringArray = PackedStringArray()
	var trimmed_source_path := source_path.strip_edges()
	if not trimmed_source_path.is_empty():
		parts.append(trimmed_source_path.get_file().get_basename())
	var node_label := _compact_node_label(_describe_node(node).strip_edges(), node)
	if not node_label.is_empty() and node_label != "<null>":
		parts.append(node_label)
	if parts.is_empty():
		var fallback := _compact_node_label(fallback_label.strip_edges(), node)
		if not fallback.is_empty():
			parts.append(fallback)
	if parts.is_empty():
		return "selected_mesh"
	return "_".join(parts)


func _compact_node_label(label: String, node: Node = null) -> String:
	var compact := label.strip_edges()
	if compact.is_empty():
		return ""
	compact = compact.replace("\\", "/")
	if compact.contains("@Editor") or compact.begins_with("/root/") or compact.begins_with("root/") or compact.begins_with("_root_"):
		return node.name.strip_edges() if node != null and not node.name.strip_edges().is_empty() else "selected_mesh"
	var raw_segments := compact.split("/", false)
	var segments: PackedStringArray = PackedStringArray()
	for raw_segment in raw_segments:
		var segment := String(raw_segment).strip_edges()
		if segment.is_empty() or segment == ".":
			continue
		segments.append(segment)
	if segments.is_empty():
		return node.name.strip_edges() if node != null and not node.name.strip_edges().is_empty() else compact
	var keep_from := maxi(segments.size() - 3, 0)
	var kept: PackedStringArray = PackedStringArray()
	for index in range(keep_from, segments.size()):
		kept.append(segments[index])
	return "_".join(kept)


func _get_preferred_relative_node_path(node: Node) -> String:
	if node == null:
		return ""
	if node.is_inside_tree():
		var tree: SceneTree = node.get_tree()
		if tree != null:
			var edited_root: Node = tree.edited_scene_root
			if _is_node_under_root(node, edited_root):
				return edited_root.name if node == edited_root else String(edited_root.get_path_to(node))
			var current_scene: Node = tree.current_scene
			if current_scene != edited_root and _is_node_under_root(node, current_scene):
				return current_scene.name if node == current_scene else String(current_scene.get_path_to(node))
	if node.owner != null and node.owner != node and node.owner.is_ancestor_of(node):
		return String(node.owner.get_path_to(node))
	return node.name if not node.name.is_empty() else ""


func _compute_effective_global_transform(node: Node3D) -> Transform3D:
	if node == null:
		return Transform3D.IDENTITY
	var current: Node = node
	var transform := Transform3D.IDENTITY
	var stack: Array[Transform3D] = []
	while current != null:
		if current is Node3D:
			stack.push_front((current as Node3D).transform)
		current = current.get_parent()
	for item in stack:
		transform = transform * item
	return transform


func _collect_mesh_targets_recursive(node: Node, out: Array[Node3D]) -> void:
	if node is Node3D and _get_target_mesh(node as Node3D) != null:
		out.append(node as Node3D)
	for child in node.get_children():
		_collect_mesh_targets_recursive(child, out)


func _get_target_mesh(node: Node3D) -> Mesh:
	if node == null:
		return null
	for property_data_any in node.get_property_list():
		if not (property_data_any is Dictionary):
			continue
		var property_data: Dictionary = property_data_any
		if str(property_data.get("name", "")) != "mesh":
			continue
		var mesh_any: Variant = node.get("mesh")
		if mesh_any is Mesh:
			return mesh_any as Mesh
		break
	return null


func _node_uses_skinning(node: Node3D) -> bool:
	if node == null:
		return false
	if _has_property(node, "skin"):
		var skin_any: Variant = node.get("skin")
		if skin_any is Skin:
			return true
	if _has_property(node, "skeleton_path"):
		var skeleton_path_any: Variant = node.get("skeleton_path")
		if skeleton_path_any is NodePath and not (skeleton_path_any as NodePath).is_empty():
			return true
	if _has_property(node, "skeleton"):
		var skeleton_any: Variant = node.get("skeleton")
		if skeleton_any is NodePath and not (skeleton_any as NodePath).is_empty():
			return true
	return false


func _dedupe_nodes(nodes: Array[Node3D]) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var seen: Dictionary = {}
	for node in nodes:
		if node == null:
			continue
		var key := str(node.get_instance_id())
		if seen.has(key):
			continue
		seen[key] = true
		out.append(node)
	return out


func _filter_nodes_to_scene_root(nodes: Array[Node3D], scene_root: Node) -> Array[Node3D]:
	if scene_root == null:
		return nodes
	var filtered: Array[Node3D] = []
	for node in nodes:
		if _is_node_under_root(node, scene_root):
			filtered.append(node)
	return filtered


func _is_node_under_root(node: Node, root: Node) -> bool:
	if node == null or root == null:
		return false
	return node == root or root.is_ancestor_of(node)


func _texture_to_data(texture: Texture2D) -> Dictionary:
	if texture == null:
		return {}
	var cache_key := str(texture.get_instance_id())
	if _texture_image_cache.has(cache_key):
		return _texture_image_cache[cache_key]
	var image := texture.get_image()
	if image == null or image.is_empty():
		return {}
	if image.is_compressed():
		var decompressed := image.duplicate()
		var decompress_error: int = decompressed.decompress()
		if decompress_error == OK:
			image = decompressed
	if image.is_compressed():
		return {}
	if image.get_format() != Image.FORMAT_RGBA8:
		var converted := image.duplicate()
		converted.convert(Image.FORMAT_RGBA8)
		image = converted
	var data := {"texture": texture, "image": image}
	_texture_image_cache[cache_key] = data
	return data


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
	return c00.lerp(c10, tx).lerp(c01.lerp(c11, tx), ty)


func _build_triangle_basis(p0: Vector3, p1: Vector3, p2: Vector3, uv0: Vector2, uv1: Vector2, uv2: Vector2, fallback_normal: Vector3) -> Dictionary:
	var edge1 := p1 - p0
	var edge2 := p2 - p0
	var delta_uv1 := uv1 - uv0
	var delta_uv2 := uv2 - uv0
	var geometric_normal := edge1.cross(edge2).normalized()
	if geometric_normal.length_squared() <= EPSILON:
		geometric_normal = fallback_normal.normalized()
	var determinant := delta_uv1.x * delta_uv2.y - delta_uv1.y * delta_uv2.x
	if absf(determinant) <= EPSILON:
		return _fallback_basis(geometric_normal)
	var inv_det := 1.0 / determinant
	var tangent := (edge1 * delta_uv2.y - edge2 * delta_uv1.y) * inv_det
	var bitangent_raw := (edge2 * delta_uv1.x - edge1 * delta_uv2.x) * inv_det
	tangent = (tangent - geometric_normal * tangent.dot(geometric_normal)).normalized()
	if tangent.length_squared() <= EPSILON:
		return _fallback_basis(geometric_normal)
	var bitangent := geometric_normal.cross(tangent).normalized()
	if bitangent.dot(bitangent_raw) < 0.0:
		bitangent = -bitangent
	return {
		"tangent": tangent,
		"bitangent": bitangent,
		"normal": geometric_normal,
	}


func _fallback_basis(normal: Vector3) -> Dictionary:
	var safe_normal := normal.normalized()
	if safe_normal.length_squared() <= EPSILON:
		safe_normal = Vector3.UP
	var tangent := safe_normal.cross(Vector3.FORWARD)
	if tangent.length_squared() <= EPSILON:
		tangent = safe_normal.cross(Vector3.RIGHT)
	tangent = tangent.normalized()
	var bitangent := safe_normal.cross(tangent).normalized()
	return {"tangent": tangent, "bitangent": bitangent, "normal": safe_normal}


func _tangent_to_world(tangent_normal: Vector3, basis: Dictionary) -> Vector3:
	var tangent: Vector3 = basis.get("tangent", Vector3.RIGHT)
	var bitangent: Vector3 = basis.get("bitangent", Vector3.FORWARD)
	var normal: Vector3 = basis.get("normal", Vector3.UP)
	return (tangent * tangent_normal.x + bitangent * tangent_normal.y + normal * tangent_normal.z).normalized()


func _world_normal_to_tangent(world_normal: Vector3, basis: Dictionary) -> Vector3:
	var tangent: Vector3 = basis.get("tangent", Vector3.RIGHT)
	var bitangent: Vector3 = basis.get("bitangent", Vector3.FORWARD)
	var normal: Vector3 = basis.get("normal", Vector3.UP)
	return Vector3(world_normal.dot(tangent), world_normal.dot(bitangent), world_normal.dot(normal)).normalized()


func _decode_normal_map(color: Color) -> Vector3:
	return Vector3(color.r * 2.0 - 1.0, color.g * 2.0 - 1.0, color.b * 2.0 - 1.0).normalized()


func _triplanar_weights(normal: Vector3, sharpness: float) -> Vector3:
	var safe_normal := normal.normalized()
	if safe_normal.length_squared() <= EPSILON:
		safe_normal = Vector3.UP
	var weights := Vector3(pow(absf(safe_normal.x), maxf(sharpness, 1.0)), pow(absf(safe_normal.y), maxf(sharpness, 1.0)), pow(absf(safe_normal.z), maxf(sharpness, 1.0)))
	var total := maxf(weights.x + weights.y + weights.z, 0.0001)
	return weights / total


func _terrain_slope_factor_from_normal(material: ShaderMaterial, world_normal: Vector3) -> float:
	var up_dot := clampf(absf(world_normal.normalized().y), 0.0, 1.0)
	var slope_degrees := rad_to_deg(acos(up_dot))
	var factor := smoothstep(_get_float_param(material, "slope_start_degrees", 25.0), _get_float_param(material, "slope_end_degrees", 55.0), slope_degrees)
	if bool(_get_param(material, "invert_slope", false)):
		return 1.0 - factor
	return factor


func _terrain_altitude_factor(material: ShaderMaterial, height_value: float) -> float:
	var factor := smoothstep(_get_float_param(material, "altitude_start", 0.0), _get_float_param(material, "altitude_end", 10.0), height_value)
	if bool(_get_param(material, "invert_altitude", false)):
		return 1.0 - factor
	return factor


func _terrain_blend_factor(material: ShaderMaterial, slope_factor: float, altitude_factor: float) -> float:
	var slope_influence := _get_float_param(material, "slope_influence", 1.0)
	var altitude_influence := _get_float_param(material, "altitude_influence", 0.0)
	var total_influence := maxf(slope_influence + altitude_influence, 0.0001)
	return clampf((slope_factor * slope_influence + altitude_factor * altitude_influence) / total_influence + _get_float_param(material, "blend_bias", 0.0), 0.0, 1.0)


func _extract_texture_channel(color: Color, channel: int) -> float:
	match channel:
		BaseMaterial3D.TEXTURE_CHANNEL_RED:
			return color.r
		BaseMaterial3D.TEXTURE_CHANNEL_GREEN:
			return color.g
		BaseMaterial3D.TEXTURE_CHANNEL_BLUE:
			return color.b
		BaseMaterial3D.TEXTURE_CHANNEL_ALPHA:
			return color.a
		BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE:
			return (color.r + color.g + color.b) / 3.0
	return color.r


func _coerce_vector3(value: Variant, default_value: Vector3) -> Vector3:
	if value is Vector3:
		return value as Vector3
	if value is Vector2:
		var v2: Vector2 = value as Vector2
		return Vector3(v2.x, v2.y, default_value.z)
	return default_value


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


func _has_property(source: Object, property_name: String) -> bool:
	if source == null:
		return false
	for prop_any in source.get_property_list():
		if not (prop_any is Dictionary):
			continue
		var prop: Dictionary = prop_any
		if str(prop.get("name", "")) == property_name:
			return true
	return false


func _ensure_output_directory(output_directory: String) -> String:
	if output_directory.strip_edges().is_empty():
		return "Output directory is empty."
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


func _dilate_image_edges(image: Image, iterations: int, fallback_color: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	if image == null or image.is_empty() or iterations <= 0:
		return
	var width := image.get_width()
	var height := image.get_height()
	for _i in range(iterations):
		var snapshot := image.duplicate()
		for y in range(height):
			for x in range(width):
				var color: Color = snapshot.get_pixel(x, y)
				if color.a > 0.001:
					continue
				var accum := Color(0.0, 0.0, 0.0, 0.0)
				var hits := 0
				for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var nx: int = x + offset.x
					var ny: int = y + offset.y
					if nx < 0 or ny < 0 or nx >= width or ny >= height:
						continue
					var neighbor: Color = snapshot.get_pixel(nx, ny)
					if neighbor.a <= 0.001:
						continue
					accum += neighbor
					hits += 1
				if hits > 0:
					var filled := accum / float(hits)
					filled.a = 1.0
					image.set_pixel(x, y, filled)
				elif fallback_color.a > 0.0:
					image.set_pixel(x, y, fallback_color)


func _sanitize_name(value: String) -> String:
	var result := value.strip_edges()
	if result.is_empty():
		return "baked_surface"
	for bad in PackedStringArray(["\\", "/", ":", "*", "?", "\"", "<", ">", "|", " "]):
		result = result.replace(bad, "_")
	while result.contains("__"):
		result = result.replace("__", "_")
	result = result.trim_prefix("_").trim_suffix("_")
	if result.is_empty():
		return "baked_surface"
	var max_len := 96
	if result.length() > max_len:
		var suffix := str(abs(hash(result)))
		var head_len := max_len - suffix.length() - 1
		if head_len < 8:
			head_len = 8
		result = "%s_%s" % [result.left(head_len), suffix]
	return result


func _is_resource_directory(path: String) -> bool:
	if path.ends_with("/"):
		return true
	var absolute_path := ProjectSettings.globalize_path(path)
	return DirAccess.dir_exists_absolute(absolute_path)


func _resolve_options(options: Dictionary) -> Dictionary:
	var resolved := create_default_options()
	for key in options.keys():
		resolved[key] = options[key]
	var scale := int(resolved.get("output_scale", 1))
	if scale not in [1, 2, 4]:
		resolved["output_scale"] = 1
	return resolved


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


func _merge_summary(summary: Dictionary, child: Dictionary) -> void:
	if child.is_empty():
		return
	summary["succeeded"] = int(summary.get("succeeded", 0)) + int(child.get("succeeded", 0))
	summary["failed"] = int(summary.get("failed", 0)) + int(child.get("failed", 0))
	summary["skipped"] = int(summary.get("skipped", 0)) + int(child.get("skipped", 0))
	for line in child.get("lines", PackedStringArray()):
		_summary_append_line(summary, str(line))
	for warning in child.get("warnings", PackedStringArray()):
		_summary_append_warning(summary, str(warning))
	for created_path in child.get("created_paths", PackedStringArray()):
		_summary_append_created_path(summary, str(created_path))


func _finish_summary(summary: Dictionary) -> Dictionary:
	summary["ok"] = int(summary.get("succeeded", 0)) > 0 and int(summary.get("failed", 0)) <= 0
	_summary_append_line(summary, "")
	_summary_append_line(summary, "Succeeded: %d" % int(summary.get("succeeded", 0)))
	_summary_append_line(summary, "Skipped: %d" % int(summary.get("skipped", 0)))
	_summary_append_line(summary, "Failed: %d" % int(summary.get("failed", 0)))
	return summary


func _edge_function(a: Vector2, b: Vector2, c: Vector2) -> float:
	return (c.x - a.x) * (b.y - a.y) - (c.y - a.y) * (b.x - a.x)
