@tool
extends RefCounted
class_name KitbashCompositeBaker

const SELECTED_MESH_BAKER_SCRIPT: GDScript = preload("res://engine3d/tools/SelectedMeshTextureBaker.gd")
const OBJ_EXPORTER_SCRIPT: GDScript = preload("res://addons/densetsu_geometry_obj_export/scene_geometry_obj_exporter.gd")
const BLENDER_SCRIPT_PATH := "res://scripts/kitbash_bake_composite.py"

const PREVIEW_MODE := "preview"
const FINAL_MODE := "final"
const SMOKE_MODE := "smoke"

const SUMMARY_LABEL := "Kitbash Composite Bake"
const DEFAULT_OUTPUT_ROOT := "res://assets/3d-baked/kitbash_composites"
const DEFAULT_PREVIEW_ATLAS_SIZE := 1024
const DEFAULT_FINAL_ATLAS_SIZE := 2048
const DEFAULT_PADDING := 12
const DEFAULT_BAKE_MARGIN := 12
const DEFAULT_ALPHA_THRESHOLD := 0.5
const DEBUG_LOG_FILENAME := "kitbash_bake_debug.log"

const OUTPUT_GLB := "glb"
const OUTPUT_OBJ := "obj"
const OUTPUT_MTL := "mtl"
const OUTPUT_ALBEDO := "albedo"
const OUTPUT_ALPHA := "alpha"
const OUTPUT_NORMAL := "normal"
const OUTPUT_AO := "ao"
const OUTPUT_ROUGHNESS := "roughness"
const OUTPUT_METALLIC := "metallic"
const OUTPUT_ORM := "orm"
const OUTPUT_EMISSION := "emission"
const OUTPUT_MATERIAL_ID := "material_id"
const OUTPUT_UV_TEMPLATE := "uv_template"
const OUTPUT_RUNTIME_MATERIAL := "runtime_material"
const OUTPUT_PREFAB := "prefab"


func create_default_options() -> Dictionary:
	return {
		"blender_exe": "",
		"armorpaint_exe": "",
		"output_root": DEFAULT_OUTPUT_ROOT,
		"preview_atlas_size": DEFAULT_PREVIEW_ATLAS_SIZE,
		"final_atlas_size": DEFAULT_FINAL_ATLAS_SIZE,
		"unwrap_padding": DEFAULT_PADDING,
		"bake_margin": DEFAULT_BAKE_MARGIN,
		"packing_algorithm": "xatlas",
		"collapse_shared_materials": true,
		"preserve_material_groups": true,
		"export_emission": true,
		"generate_trimesh_collision": true,
		"instantiate_baked_prefab": true,
	}


func analyze_selected_root(host: Node, root: Node3D, options: Dictionary) -> Dictionary:
	var config := _resolve_options(options)
	var summary := _create_summary("Kitbash Composite Analysis")
	if root == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] No selected Node3D root was provided.")
		return {"ok": false, "jobs": [], "summary": _finish_summary(summary)}
	var blender_exe := str(config.get("blender_exe", "")).strip_edges()
	if blender_exe.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Blender executable is not configured.")
		return {"ok": false, "jobs": [], "summary": _finish_summary(summary)}
	if not FileAccess.file_exists(blender_exe):
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Blender executable was not found: %s" % blender_exe)
		return {"ok": false, "jobs": [], "summary": _finish_summary(summary)}
	var blender_script_abs := ProjectSettings.globalize_path(BLENDER_SCRIPT_PATH)
	if not FileAccess.file_exists(blender_script_abs):
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Blender bake script is missing: %s" % BLENDER_SCRIPT_PATH)
		return {"ok": false, "jobs": [], "summary": _finish_summary(summary)}
	var export_items := _collect_export_items(root)
	if export_items.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] No bakeable descendant geometry was found under %s." % _describe_node(root))
		return {"ok": false, "jobs": [], "summary": _finish_summary(summary)}

	var surface_check := _analyze_export_items(root, export_items)
	_merge_summary(summary, surface_check.get("summary", {}))
	if not bool(surface_check.get("ok", false)):
		return {"ok": false, "jobs": [], "summary": _finish_summary(summary)}

	var scene_path := _resolve_scene_path(root)
	var scene_name := scene_path.get_file().get_basename() if not scene_path.is_empty() else "unsaved_scene"
	var root_name := _sanitize_name(root.name if not root.name.is_empty() else "kitbash_root")
	var output_root := str(config.get("output_root", DEFAULT_OUTPUT_ROOT)).path_join(_sanitize_name(scene_name)).path_join(root_name)
	var job := {
		"job_kind": "kitbash_scene_root",
		"label": _describe_node(root),
		"root": root,
		"root_name": root_name,
		"scene_name": scene_name,
		"scene_path": scene_path,
		"output_root": output_root,
		"options": config.duplicate(true),
		"analysis_snapshot": surface_check.get("snapshot", {}),
	}
	summary["succeeded"] = int(summary.get("succeeded", 0)) + 1
	_summary_append_line(summary, "[OK] %s -> %d exportable objects" % [job["label"], export_items.size()])
	return {"ok": true, "jobs": [job], "summary": _finish_summary(summary)}


func build_preview(job: Dictionary, preview_overrides: Dictionary = {}) -> Dictionary:
	var prepared_preview := prepare_preview_job(job, preview_overrides)
	if not bool(prepared_preview.get("ok", false)):
		return {
			"ok": false,
			"summary": prepared_preview.get("summary", _build_failure_summary(job, "Failed to prepare kitbash preview.")),
		}
	var launch: Dictionary = prepared_preview.get("launch", {})
	while bool(launch.get("ok", false)) and OS.is_process_running(int(launch.get("pid", -1))):
		OS.delay_msec(100)
	var run_result := poll_pipeline(launch)
	return finalize_preview_launch(prepared_preview, run_result)


func start_prepare_preview_job(job: Dictionary, preview_overrides: Dictionary = {}) -> Dictionary:
	var config := _resolve_options(job.get("options", {}))
	for key in preview_overrides.keys():
		config[key] = preview_overrides[key]
	var paths := _resolve_prepare_job_paths(job, config)
	var summary := _create_summary(str(job.get("label", "Kitbash Composite Preview")))
	var log_path := str(paths.get("job_dir", "")).path_join(DEBUG_LOG_FILENAME)
	var log_reset_error := _reset_debug_log(log_path, "Kitbash Composite Preview")
	if not log_reset_error.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % log_reset_error)
		return {"ok": false, "summary": _finish_summary(summary)}
	_log_debug_message(log_path, "START", "Preview preparation started for %s" % str(job.get("label", "")))
	var state := {
		"job": job,
		"settings": config,
		"summary": summary,
		"log_path": log_path,
		"paths": paths,
		"root": job.get("root", null),
		"source_root_transform": Transform3D.IDENTITY,
		"inverse_root_transform": Transform3D.IDENTITY,
		"selected_mesh_baker": SELECTED_MESH_BAKER_SCRIPT.new(),
		"export_items": [],
		"prepared_items": [],
		"manifest_items": [],
		"warnings": PackedStringArray(),
		"alpha_mode": "opaque",
		"alpha_threshold": DEFAULT_ALPHA_THRESHOLD,
		"double_sided": false,
		"item_index": 0,
		"step_index": 0,
		"step_names": PackedStringArray([
			"ensure_directories",
			"collect_geometry",
			"analyze_materials",
			"prepare_materials",
			"build_manifest",
			"export_snapshot",
			"launch_blender",
		]),
	}
	return {
		"ok": true,
		"state": state,
		"log_path": log_path,
		"progress": _make_prepare_progress("Queued Godot preparation", 0.0, "queued"),
	}


func poll_prepare_preview_job(state: Dictionary) -> Dictionary:
	if state.is_empty():
		return {
			"done": true,
			"ok": false,
			"summary": _build_failure_summary({}, "Preview preparation state was empty."),
			"progress": _make_prepare_progress("Preparation state was empty", 100.0, "failed", true),
		}
	var step_names_any: Variant = state.get("step_names", PackedStringArray())
	var step_names: PackedStringArray = step_names_any if step_names_any is PackedStringArray else PackedStringArray()
	var step_index := int(state.get("step_index", 0))
	if step_index < 0 or step_index >= step_names.size():
		return {
			"done": true,
			"ok": false,
			"summary": _build_failure_summary(state.get("job", {}), "Preview preparation entered an invalid step state."),
			"progress": _make_prepare_progress("Preparation entered an invalid step state", 100.0, "failed", true),
		}
	var step_name := str(step_names[step_index])
	match step_name:
		"ensure_directories":
			return _prepare_step_ensure_directories(state)
		"collect_geometry":
			return _prepare_step_collect_geometry(state)
		"analyze_materials":
			return _prepare_step_analyze_materials(state)
		"prepare_materials":
			return _prepare_step_prepare_materials(state)
		"build_manifest":
			return _prepare_step_build_manifest(state)
		"export_snapshot":
			return _prepare_step_export_snapshot(state)
		"launch_blender":
			return _prepare_step_launch_blender(state)
	return {
		"done": true,
		"ok": false,
		"summary": _build_failure_summary(state.get("job", {}), "Unknown preview preparation step %s." % step_name),
		"progress": _make_prepare_progress("Unknown preparation step %s" % step_name, 100.0, step_name, true),
	}


func prepare_preview_job(job: Dictionary, preview_overrides: Dictionary = {}) -> Dictionary:
	var start_result := start_prepare_preview_job(job, preview_overrides)
	if not bool(start_result.get("ok", false)):
		return {
			"ok": false,
			"summary": start_result.get("summary", _build_failure_summary(job, "Failed to start kitbash preview preparation.")),
		}
	var state: Dictionary = start_result.get("state", {})
	while true:
		var poll_result := poll_prepare_preview_job(state)
		if bool(poll_result.get("done", false)):
			if not bool(poll_result.get("ok", false)):
				return {
					"ok": false,
					"summary": poll_result.get("summary", _build_failure_summary(job, "Failed to prepare kitbash preview.")),
				}
			return poll_result.get("prepared_preview", {})
		state = poll_result.get("state", state)
	return {
		"ok": false,
		"summary": _build_failure_summary(job, "Preview preparation exited unexpectedly."),
	}


func finalize_preview_launch(prepared_preview: Dictionary, run_result: Dictionary) -> Dictionary:
	if not bool(run_result.get("done", false)):
		return {
			"ok": false,
			"summary": _build_failure_summary(prepared_preview.get("prepared_commit", {}).get("job", {}), "Blender preview is still running."),
		}
	if not bool(run_result.get("ok", false)):
		return {
			"ok": false,
			"summary": run_result.get("summary", _build_failure_summary(prepared_preview.get("prepared_commit", {}).get("job", {}), "Blender preview failed.")),
		}
	var sample_preview := _load_sample_preview(run_result.get("output_paths", {}))
	var shared_baker: SelectedMeshTextureBaker = SELECTED_MESH_BAKER_SCRIPT.new()
	var preview_validation := shared_baker.validate_preview_images(
		sample_preview,
		PackedStringArray(["albedo_image", "normal_image", "orm_image", "material_id_image"]),
		PackedStringArray(["emission_image"]),
		PackedStringArray(["uv_template_image"])
	)
	if not bool(preview_validation.get("ok", false)):
		var preview_errors: PackedStringArray = preview_validation.get("errors", PackedStringArray())
		return {
			"ok": false,
			"summary": shared_baker.build_validation_failure_summary(
				prepared_preview.get("prepared_commit", {}).get("job", {}),
				"channel_output",
				"channel_output",
				"; ".join(preview_errors),
				str(prepared_preview.get("prepared_commit", {}).get("label", "")),
				str(prepared_preview.get("log_path", ""))
			),
		}
	var prepared_commit: Dictionary = prepared_preview.get("prepared_commit", {}).duplicate(true)
	var preview_glb_path := str(run_result.get("output_paths", {}).get(OUTPUT_GLB, "")).strip_edges()
	sample_preview["source_mesh"] = prepared_commit.get("source_preview_mesh", null)
	sample_preview["baked_mesh"] = _load_single_mesh_from_scene_asset(preview_glb_path, null)
	var summary := _create_summary(str(prepared_preview.get("prepared_commit", {}).get("label", "Kitbash Composite Preview")))
	_merge_summary(summary, prepared_preview.get("summary", {}))
	_merge_summary(summary, run_result.get("summary", {}))
	prepared_commit["preview_output_paths"] = run_result.get("output_paths", {})
	prepared_commit["suspect"] = bool(preview_validation.get("suspect", false))
	for warning in preview_validation.get("warnings", PackedStringArray()):
		_summary_append_warning(summary, str(warning))
	return {
		"ok": true,
		"suspect": bool(preview_validation.get("suspect", false)),
		"settings": prepared_preview.get("settings", {}),
		"summary": _finish_summary(summary),
		"sample_preview": sample_preview,
		"prepared_commit": prepared_commit,
		"log_path": str(prepared_preview.get("log_path", "")),
	}


func commit_preview(preview: Dictionary, undo_redo: EditorUndoRedoManager = null, editor_iface: EditorInterface = null) -> Dictionary:
	var summary := _create_summary("Kitbash Composite Commit")
	if not bool(preview.get("ok", false)):
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Cannot commit a failed preview.")
		return _finish_summary(summary)
	if bool(preview.get("suspect", false)) or bool(preview.get("prepared_commit", {}).get("suspect", false)):
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Cannot commit suspect preview outputs. Resolve the flagged channels and rebuild first.")
		return _finish_summary(summary)
	var commit_start := start_commit_job(preview)
	if not bool(commit_start.get("ok", false)):
		_merge_summary(summary, commit_start.get("summary", {}))
		return _finish_summary(summary)
	if bool(commit_start.get("done", false)):
		var immediate_result := finalize_commit_job(commit_start.get("prepared", {}), commit_start.get("run_result", {}), editor_iface, undo_redo)
		_merge_summary(summary, immediate_result)
		return _finish_summary(summary)
	var launch: Dictionary = commit_start.get("launch", {})
	while bool(launch.get("ok", false)) and OS.is_process_running(int(launch.get("pid", -1))):
		OS.delay_msec(100)
	var run_result := poll_pipeline(launch)
	var final_result := finalize_commit_job(commit_start.get("prepared", {}), run_result, editor_iface, undo_redo)
	_merge_summary(summary, final_result)
	return _finish_summary(summary)


func start_commit_job(preview: Dictionary) -> Dictionary:
	if not bool(preview.get("ok", false)):
		return {"ok": false, "summary": _build_failure_summary({}, "Cannot commit a failed preview.")}
	var prepared: Dictionary = preview.get("prepared_commit", {})
	var config: Dictionary = prepared.get("settings", {})
	var final_size := maxi(int(config.get("final_atlas_size", DEFAULT_FINAL_ATLAS_SIZE)), 64)
	var preview_size := maxi(int(config.get("preview_atlas_size", DEFAULT_PREVIEW_ATLAS_SIZE)), 64)
	var manifest_base: Dictionary = prepared.get("manifest_base", {})
	if final_size == preview_size:
		var copied := _copy_preview_outputs_to_final(manifest_base, prepared.get("preview_output_paths", {}))
		return {
			"ok": bool(copied.get("ok", false)),
			"done": true,
			"prepared": prepared,
			"run_result": copied,
			"summary": copied.get("summary", {}),
		}
	var launch := launch_pipeline(prepared, config, FINAL_MODE, final_size)
	return {
		"ok": bool(launch.get("ok", false)),
		"done": false,
		"prepared": prepared,
		"launch": launch,
		"summary": launch.get("summary", {}),
	}


func finalize_commit_job(prepared: Dictionary, run_result: Dictionary, editor_iface: EditorInterface = null, undo_redo: EditorUndoRedoManager = null) -> Dictionary:
	var summary := _create_summary("Kitbash Composite Commit")
	if not bool(run_result.get("ok", false)):
		_merge_summary(summary, run_result.get("summary", {}))
		return _finish_summary(summary)
	_merge_summary(summary, run_result.get("summary", {}))
	var import_summary := import_result(prepared, run_result, editor_iface, undo_redo)
	_merge_summary(summary, import_summary)
	return _finish_summary(summary)


func import_result(prepared: Dictionary, run_result: Dictionary, editor_iface: EditorInterface = null, _undo_redo: EditorUndoRedoManager = null) -> Dictionary:
	var summary := _create_summary("Kitbash Composite Import")
	var output_paths: Dictionary = run_result.get("output_paths", {})
	var glb_path := str(output_paths.get(OUTPUT_GLB, "")).strip_edges()
	var runtime_material_path := str(output_paths.get(OUTPUT_RUNTIME_MATERIAL, "")).strip_edges()
	var prefab_path := str(output_paths.get(OUTPUT_PREFAB, "")).strip_edges()
	var render_mesh := _load_single_mesh_from_scene_asset(glb_path, editor_iface)
	if render_mesh == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Failed to load imported GLB mesh from %s." % glb_path)
		return _finish_summary(summary)

	var runtime_material := _build_runtime_material(output_paths, prepared)
	var material_save_error := ResourceSaver.save(runtime_material, runtime_material_path)
	if material_save_error != OK:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Failed to save runtime material %s: %s" % [runtime_material_path, error_string(material_save_error)])
		return _finish_summary(summary)
	_summary_append_created_path(summary, runtime_material_path)

	var prefab_root := Node3D.new()
	var source_root: Node3D = prepared.get("source_root", null)
	var root_name := str(prepared.get("job", {}).get("root_name", "kitbash"))
	prefab_root.name = "%s_baked" % root_name
	var render_node := MeshInstance3D.new()
	render_node.name = "MeshInstance3D"
	var render_mesh_output: Mesh = render_mesh
	if render_mesh != null and render_mesh.has_method("duplicate"):
		var duplicate_any: Variant = render_mesh.call("duplicate")
		if duplicate_any is Mesh:
			render_mesh_output = duplicate_any as Mesh
	if bool(prepared.get("settings", {}).get("preserve_material_groups", true)) and render_mesh_output != null:
		for surface_index in range(render_mesh_output.get_surface_count()):
			render_mesh_output.surface_set_material(surface_index, runtime_material)
	else:
		render_node.material_override = runtime_material
	render_node.mesh = render_mesh_output
	prefab_root.add_child(render_node)
	_assign_owner_recursive(render_node, prefab_root)
	if bool(prepared.get("settings", {}).get("generate_trimesh_collision", true)):
		var collider_shape := render_mesh.create_trimesh_shape()
		if collider_shape != null:
			var body := StaticBody3D.new()
			body.name = "StaticBody3D"
			var collision := CollisionShape3D.new()
			collision.name = "CollisionShape3D"
			collision.shape = collider_shape
			body.add_child(collision)
			prefab_root.add_child(body)
			_assign_owner_recursive(body, prefab_root)
	var packed := PackedScene.new()
	var pack_error := packed.pack(prefab_root)
	prefab_root.free()
	if pack_error != OK:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Failed to pack baked prefab scene: %s" % error_string(pack_error))
		return _finish_summary(summary)
	var prefab_save_error := ResourceSaver.save(packed, prefab_path)
	if prefab_save_error != OK:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Failed to save baked prefab scene %s: %s" % [prefab_path, error_string(prefab_save_error)])
		return _finish_summary(summary)
	_summary_append_created_path(summary, prefab_path)

	if editor_iface != null:
		_request_import_refresh(editor_iface, glb_path)
		_request_import_refresh(editor_iface, prefab_path)
		_request_import_refresh(editor_iface, runtime_material_path)

	if bool(prepared.get("settings", {}).get("instantiate_baked_prefab", true)):
		var inst_result := _instantiate_baked_prefab(prefab_path, source_root, editor_iface)
		_merge_summary(summary, inst_result)

	summary["succeeded"] = int(summary.get("succeeded", 0)) + 1
	for key in output_paths.keys():
		var path := str(output_paths[key])
		if not path.is_empty():
			_summary_append_created_path(summary, path)
	return _finish_summary(summary)


func _resolve_prepare_job_paths(job: Dictionary, config: Dictionary) -> Dictionary:
	var output_root := str(config.get("output_root", job.get("output_root", ""))).strip_edges()
	var root_name := str(job.get("root_name", "kitbash"))
	var base_name := _sanitize_name(root_name)
	var job_dir := output_root.path_join("job")
	var cache_dir := job_dir.path_join("material_cache")
	var preview_dir := job_dir.path_join("preview_cache")
	var final_dir := output_root.path_join("final")
	return {
		"output_root": output_root,
		"job_dir": job_dir,
		"cache_dir": cache_dir,
		"preview_dir": preview_dir,
		"final_dir": final_dir,
		"base_name": base_name,
	}


func _prepare_step_ensure_directories(state: Dictionary) -> Dictionary:
	var summary: Dictionary = state.get("summary", {})
	var paths: Dictionary = state.get("paths", {})
	var log_path := str(state.get("log_path", ""))
	for path in [str(paths.get("job_dir", "")), str(paths.get("cache_dir", "")), str(paths.get("preview_dir", "")), str(paths.get("final_dir", ""))]:
		var dir_error := _ensure_directory(path)
		if not dir_error.is_empty():
			return _fail_prepare_state(state, dir_error, "ensure_directories", 5.0)
		_summary_append_created_path(summary, path)
	_log_debug_message(log_path, "STEP OK", "Created job directories")
	return _advance_prepare_state(state, "Directories ready", 5.0)


func _prepare_step_collect_geometry(state: Dictionary) -> Dictionary:
	var root: Node3D = state.get("root", null)
	if root == null:
		return _fail_prepare_state(state, "Source root is missing.", "collect_geometry", 10.0)
	var export_items := _collect_export_items(root)
	if export_items.is_empty():
		return _fail_prepare_state(state, "No descendant geometry was found for preview.", "collect_geometry", 10.0)
	state["export_items"] = export_items
	state["source_root_transform"] = root.global_transform
	state["inverse_root_transform"] = root.global_transform.affine_inverse()
	state["source_preview_mesh"] = _build_source_preview_mesh(export_items, state["inverse_root_transform"])
	_log_debug_message(str(state.get("log_path", "")), "STEP OK", "Collected %d export items" % export_items.size())
	return _advance_prepare_state(state, "Collected %d geometry items" % export_items.size(), 14.0)


func _prepare_step_analyze_materials(state: Dictionary) -> Dictionary:
	var root: Node3D = state.get("root", null)
	var export_items: Array = state.get("export_items", [])
	var analysis_result := _analyze_export_items(root, export_items)
	_merge_summary(state["summary"], analysis_result.get("summary", {}))
	if not bool(analysis_result.get("ok", false)):
		return _fail_prepare_state(state, "Source material analysis failed.", "analyze_materials", 22.0)
	state["analysis_result"] = analysis_result
	_log_debug_message(str(state.get("log_path", "")), "STEP OK", "Validated %d supported surfaces" % int(analysis_result.get("snapshot", {}).get("supported_surfaces", 0)))
	return _advance_prepare_state(state, "Validated source materials", 24.0)


func _prepare_step_prepare_materials(state: Dictionary) -> Dictionary:
	var export_items: Array = state.get("export_items", [])
	var item_index := int(state.get("item_index", 0))
	if item_index >= export_items.size():
		_log_debug_message(str(state.get("log_path", "")), "STEP OK", "Prepared material descriptors for %d items" % export_items.size())
		return _advance_prepare_state(state, "Prepared source material descriptors", 72.0)
	var export_item: Dictionary = export_items[item_index].duplicate(true)
	var inverse_root_transform: Transform3D = state.get("inverse_root_transform", Transform3D.IDENTITY)
	var item_world_transform: Transform3D = export_item.get("transform", Transform3D.IDENTITY)
	export_item["world_transform"] = item_world_transform
	export_item["transform"] = inverse_root_transform * item_world_transform
	_log_debug_message(str(state.get("log_path", "")), "STEP", "Preparing item %d/%d: %s" % [item_index + 1, export_items.size(), str(export_item.get("name", ""))])
	var shared_material_cache: Dictionary = state.get("shared_material_cache", {
		"descriptor_by_key": {},
		"group_index_by_key": {},
		"next_group_index": 0,
	})
	var prepared_item_result := _prepare_export_item(state.get("selected_mesh_baker", null), export_item, str(state.get("paths", {}).get("cache_dir", "")), state.get("settings", {}), shared_material_cache)
	_merge_summary(state["summary"], prepared_item_result.get("summary", {}))
	if not bool(prepared_item_result.get("ok", false)):
		return _fail_prepare_state(state, "Failed to prepare %s." % str(export_item.get("name", "")), "prepare_materials", _prepare_materials_percent(item_index + 1, export_items.size()))
	var prepared_items: Array = state.get("prepared_items", [])
	var manifest_items: Array = state.get("manifest_items", [])
	prepared_items.append(prepared_item_result.get("prepared_item", {}))
	manifest_items.append(prepared_item_result.get("manifest_item", {}))
	state["prepared_items"] = prepared_items
	state["manifest_items"] = manifest_items
	if bool(prepared_item_result.get("double_sided", false)):
		state["double_sided"] = true
	state["alpha_mode"] = _merge_alpha_mode(str(state.get("alpha_mode", "opaque")), str(prepared_item_result.get("alpha_mode", "opaque")))
	state["alpha_threshold"] = maxf(float(state.get("alpha_threshold", DEFAULT_ALPHA_THRESHOLD)), float(prepared_item_result.get("alpha_threshold", DEFAULT_ALPHA_THRESHOLD)))
	var warnings: PackedStringArray = state.get("warnings", PackedStringArray())
	for warning_any in prepared_item_result.get("warnings", PackedStringArray()):
		var warning := str(warning_any)
		if warnings.has(warning):
			continue
		warnings.append(warning)
		_summary_append_warning(state["summary"], warning)
	state["warnings"] = warnings
	state["item_index"] = item_index + 1
	state["shared_material_cache"] = shared_material_cache
	return {
		"done": false,
		"ok": true,
		"state": state,
		"progress": _make_prepare_progress("Prepared %d/%d items" % [item_index + 1, export_items.size()], _prepare_materials_percent(item_index + 1, export_items.size()), "prepare_materials"),
	}


func _prepare_step_build_manifest(state: Dictionary) -> Dictionary:
	var paths: Dictionary = state.get("paths", {})
	var manifest_base := _build_manifest_base(
		state.get("job", {}),
		state.get("settings", {}),
		str(paths.get("base_name", "kitbash")),
		str(paths.get("cache_dir", "")),
		str(paths.get("preview_dir", "")),
		str(paths.get("final_dir", "")),
		state.get("manifest_items", []),
		str(state.get("alpha_mode", "opaque")),
		float(state.get("alpha_threshold", DEFAULT_ALPHA_THRESHOLD)),
		bool(state.get("double_sided", false))
	)
	state["manifest_base"] = manifest_base
	var manifest_path := str(paths.get("job_dir", "")).path_join("%s_job_manifest.json" % str(paths.get("base_name", "kitbash")))
	var manifest_error := _write_manifest(manifest_path, manifest_base)
	if not manifest_error.is_empty():
		return _fail_prepare_state(state, manifest_error, "build_manifest", 80.0)
	state["manifest_path"] = manifest_path
	_summary_append_created_path(state["summary"], manifest_path)
	_log_debug_message(str(state.get("log_path", "")), "STEP OK", "Wrote preview manifest")
	return _advance_prepare_state(state, "Wrote preview manifest", 82.0)


func _prepare_step_export_snapshot(state: Dictionary) -> Dictionary:
	var manifest_base: Dictionary = state.get("manifest_base", {})
	var snapshot_obj_path := str(manifest_base.get("snapshot_obj_path", ""))
	var exporter: RefCounted = OBJ_EXPORTER_SCRIPT.new()
	var export_result: Dictionary = exporter.export_mesh_items_to_obj(state.get("prepared_items", []), snapshot_obj_path, {
		"include_mesh_instances": true,
		"include_csg": true,
		"include_multimesh": true,
		"apply_world_transform": true,
		"flip_v_texcoord": true,
		"enforce_outward_winding": true,
		"manifold_only": false,
		"remove_enclosed_faces": false,
	})
	if not bool(export_result.get("ok", false)):
		return _fail_prepare_state(state, str(export_result.get("error", "Failed to export kitbash snapshot OBJ.")), "export_snapshot", 90.0)
	_summary_append_created_path(state["summary"], snapshot_obj_path)
	_summary_append_created_path(state["summary"], str(export_result.get("mtl_path", "")))
	state["export_result"] = export_result
	_log_debug_message(str(state.get("log_path", "")), "STEP OK", "Exported snapshot OBJ with %d prepared items" % int(state.get("prepared_items", []).size()))
	return _advance_prepare_state(state, "Exported snapshot OBJ", 90.0)


func _prepare_step_launch_blender(state: Dictionary) -> Dictionary:
	var prepared := {
		"ok": true,
		"summary": state.get("summary", {}),
		"source_root": state.get("root", null),
		"source_root_transform": state.get("source_root_transform", Transform3D.IDENTITY),
		"output_root": str(state.get("paths", {}).get("output_root", "")),
		"job_dir": str(state.get("paths", {}).get("job_dir", "")),
		"prepared_items": state.get("prepared_items", []),
		"manifest_base": state.get("manifest_base", {}),
		"alpha_mode": str(state.get("alpha_mode", "opaque")),
		"alpha_threshold": float(state.get("alpha_threshold", DEFAULT_ALPHA_THRESHOLD)),
		"double_sided": bool(state.get("double_sided", false)),
		"warnings": state.get("warnings", PackedStringArray()),
		"log_path": str(state.get("log_path", "")),
		"source_preview_mesh": state.get("source_preview_mesh", null),
	}
	var config: Dictionary = state.get("settings", {})
	var preview_size := maxi(int(config.get("preview_atlas_size", DEFAULT_PREVIEW_ATLAS_SIZE)), 64)
	var launch := launch_pipeline(prepared, config, PREVIEW_MODE, preview_size)
	if not bool(launch.get("ok", false)):
		return _fail_prepare_state(state, "Failed to launch Blender preview.", "launch_blender", 100.0, launch.get("summary", {}))
	var prepared_commit := {
		"job_kind": str(state.get("job", {}).get("job_kind", "kitbash_scene_root")),
		"job": state.get("job", {}),
		"label": str(state.get("job", {}).get("label", "")),
		"settings": config.duplicate(true),
		"source_root": prepared.get("source_root", null),
		"source_root_transform": prepared.get("source_root_transform", Transform3D.IDENTITY),
		"output_root": str(prepared.get("output_root", state.get("job", {}).get("output_root", ""))),
		"job_dir": str(prepared.get("job_dir", "")),
		"preview_output_paths": launch.get("output_paths", {}),
		"prepared_items": prepared.get("prepared_items", []),
		"manifest_base": prepared.get("manifest_base", {}),
		"alpha_mode": str(prepared.get("alpha_mode", "opaque")),
		"alpha_threshold": float(prepared.get("alpha_threshold", DEFAULT_ALPHA_THRESHOLD)),
		"double_sided": bool(prepared.get("double_sided", false)),
		"warnings": prepared.get("warnings", PackedStringArray()),
		"log_path": str(state.get("log_path", "")),
		"source_preview_mesh": prepared.get("source_preview_mesh", null),
	}
	_log_debug_message(str(state.get("log_path", "")), "STEP OK", "Launched Blender preview process")
	return {
		"done": true,
		"ok": true,
		"prepared_preview": {
			"ok": true,
			"settings": config,
			"summary": _finish_summary(state.get("summary", {})),
			"prepared_commit": prepared_commit,
			"launch": launch,
			"log_path": str(state.get("log_path", "")),
		},
		"progress": _make_prepare_progress("Launched Blender preview", 100.0, "launch_blender"),
	}


func _advance_prepare_state(state: Dictionary, message: String, percent: float) -> Dictionary:
	_summary_append_line(state["summary"], "[OK] %s" % message)
	state["step_index"] = int(state.get("step_index", 0)) + 1
	return {
		"done": false,
		"ok": true,
		"state": state,
		"progress": _make_prepare_progress(message, percent, _current_prepare_step_name(state)),
	}


func _fail_prepare_state(state: Dictionary, message: String, step_name: String, percent: float, extra_summary: Dictionary = {}) -> Dictionary:
	var summary: Dictionary = state.get("summary", {})
	if not extra_summary.is_empty():
		_merge_summary(summary, extra_summary)
	_set_failure_context(summary, "export_snapshot" if step_name == "export_snapshot" else "external_pipeline", step_name, message, str(state.get("job", {}).get("label", "")), str(state.get("log_path", "")))
	_log_debug_message(str(state.get("log_path", "")), "STEP FAIL", "%s: %s" % [step_name, message])
	return {
		"done": true,
		"ok": false,
		"summary": _finish_summary(summary),
		"progress": _make_prepare_progress(message, percent, step_name, true),
	}


func _current_prepare_step_name(state: Dictionary) -> String:
	var step_names_any: Variant = state.get("step_names", PackedStringArray())
	var step_names: PackedStringArray = step_names_any if step_names_any is PackedStringArray else PackedStringArray()
	var step_index := int(state.get("step_index", 0))
	if step_index >= 0 and step_index < step_names.size():
		return str(step_names[step_index])
	return "prepare_preview"


func _prepare_materials_percent(done_count: int, total_count: int) -> float:
	if total_count <= 0:
		return 72.0
	return lerpf(28.0, 72.0, clampf(float(done_count) / float(total_count), 0.0, 1.0))


func _make_prepare_progress(message: String, percent: float, stage: String, done: bool = false) -> Dictionary:
	return {
		"message": message,
		"percent": percent,
		"stage": stage,
		"done": done,
	}


func open_in_armorpaint(commit_summary: Dictionary, armorpaint_exe: String) -> Dictionary:
	var summary := _create_summary("ArmorPaint Handoff")
	var exe := armorpaint_exe.strip_edges()
	if exe.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] ArmorPaint executable is not configured.")
		return _finish_summary(summary)
	if not FileAccess.file_exists(exe):
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] ArmorPaint executable was not found: %s" % exe)
		return _finish_summary(summary)
	var created_paths_any: Variant = commit_summary.get("created_paths", PackedStringArray())
	var obj_path := ""
	if created_paths_any is PackedStringArray:
		for path in (created_paths_any as PackedStringArray):
			if str(path).to_lower().ends_with(".obj"):
				obj_path = str(path)
				break
	if obj_path.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] No baked OBJ artifact was found in the commit summary.")
		return _finish_summary(summary)
	var pid := OS.create_process(exe, PackedStringArray([ProjectSettings.globalize_path(obj_path)]))
	if pid <= 0:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Failed to launch ArmorPaint.")
		return _finish_summary(summary)
	summary["succeeded"] = 1
	_summary_append_line(summary, "[OK] Launched ArmorPaint for %s" % obj_path)
	return _finish_summary(summary)


func _prepare_job(job: Dictionary, config: Dictionary) -> Dictionary:
	var summary := _create_summary(str(job.get("label", "Kitbash Composite Job")))
	var root: Node3D = job.get("root", null)
	if root == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Source root is missing.")
		return {"ok": false, "summary": _finish_summary(summary)}
	var export_items := _collect_export_items(root)
	if export_items.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] No descendant geometry was found for preview.")
		return {"ok": false, "summary": _finish_summary(summary)}
	var analysis_result := _analyze_export_items(root, export_items)
	_merge_summary(summary, analysis_result.get("summary", {}))
	if not bool(analysis_result.get("ok", false)):
		return {"ok": false, "summary": _finish_summary(summary)}

	var output_root := str(config.get("output_root", job.get("output_root", ""))).strip_edges()
	var job_dir := output_root.path_join("job")
	var cache_dir := job_dir.path_join("material_cache")
	var preview_dir := job_dir.path_join("preview_cache")
	var final_dir := output_root.path_join("final")
	for path in [job_dir, cache_dir, preview_dir, final_dir]:
		var dir_error := _ensure_directory(path)
		if not dir_error.is_empty():
			summary["failed"] = 1
			_summary_append_line(summary, "[FAIL] %s" % dir_error)
			return {"ok": false, "summary": _finish_summary(summary)}

	var source_root_transform := root.global_transform
	var inverse_root_transform := source_root_transform.affine_inverse()
	var selected_mesh_baker: SelectedMeshTextureBaker = SELECTED_MESH_BAKER_SCRIPT.new()
	var prepared_items: Array = []
	var manifest_items: Array = []
	var alpha_mode := "opaque"
	var alpha_threshold := DEFAULT_ALPHA_THRESHOLD
	var double_sided := false
	var warnings := PackedStringArray()
	var shared_material_cache := {
		"descriptor_by_key": {},
		"group_index_by_key": {},
		"next_group_index": 0,
	}
	for item_any in export_items:
		var export_item: Dictionary = item_any
		var item_world_transform: Transform3D = export_item.get("transform", Transform3D.IDENTITY)
		export_item["world_transform"] = item_world_transform
		export_item["transform"] = inverse_root_transform * item_world_transform
		var prepared_item_result := _prepare_export_item(selected_mesh_baker, export_item, cache_dir, config, shared_material_cache)
		_merge_summary(summary, prepared_item_result.get("summary", {}))
		if not bool(prepared_item_result.get("ok", false)):
			return {"ok": false, "summary": _finish_summary(summary)}
		prepared_items.append(prepared_item_result.get("prepared_item", {}))
		manifest_items.append(prepared_item_result.get("manifest_item", {}))
		if bool(prepared_item_result.get("double_sided", false)):
			double_sided = true
		alpha_mode = _merge_alpha_mode(alpha_mode, str(prepared_item_result.get("alpha_mode", "opaque")))
		alpha_threshold = maxf(alpha_threshold, float(prepared_item_result.get("alpha_threshold", DEFAULT_ALPHA_THRESHOLD)))
		for warning_any in prepared_item_result.get("warnings", PackedStringArray()):
			var warning := str(warning_any)
			if warnings.has(warning):
				continue
			warnings.append(warning)
			_summary_append_warning(summary, warning)

	var root_name := str(job.get("root_name", "kitbash"))
	var base_name := _sanitize_name(root_name)
	var manifest_base := _build_manifest_base(job, config, base_name, cache_dir, preview_dir, final_dir, manifest_items, alpha_mode, alpha_threshold, double_sided)
	var manifest_path := job_dir.path_join("%s_job_manifest.json" % base_name)
	var manifest_error := _write_manifest(manifest_path, manifest_base)
	if not manifest_error.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % manifest_error)
		return {"ok": false, "summary": _finish_summary(summary)}
	_summary_append_created_path(summary, manifest_path)
	var snapshot_obj_path := str(manifest_base.get("snapshot_obj_path", ""))
	var exporter: RefCounted = OBJ_EXPORTER_SCRIPT.new()
	var export_result: Dictionary = exporter.export_mesh_items_to_obj(prepared_items, snapshot_obj_path, {
		"include_mesh_instances": true,
		"include_csg": true,
		"include_multimesh": true,
		"apply_world_transform": true,
		"flip_v_texcoord": true,
		"enforce_outward_winding": true,
		"manifold_only": false,
		"remove_enclosed_faces": false,
	})
	if not bool(export_result.get("ok", false)):
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % str(export_result.get("error", "Failed to export kitbash snapshot OBJ.")))
		return {"ok": false, "summary": _finish_summary(summary)}
	_summary_append_created_path(summary, snapshot_obj_path)
	_summary_append_created_path(summary, str(export_result.get("mtl_path", "")))
	return {
		"ok": true,
		"summary": _finish_summary(summary),
		"source_root": root,
		"source_root_transform": source_root_transform,
		"output_root": output_root,
		"job_dir": job_dir,
		"prepared_items": prepared_items,
		"source_preview_mesh": _build_source_preview_mesh(export_items, inverse_root_transform),
		"manifest_base": manifest_base,
		"alpha_mode": alpha_mode,
		"alpha_threshold": alpha_threshold,
		"double_sided": double_sided,
		"warnings": warnings,
	}


func _build_manifest_base(job: Dictionary, config: Dictionary, base_name: String, cache_dir: String, preview_dir: String, final_dir: String, manifest_items: Array, alpha_mode: String, alpha_threshold: float, double_sided: bool) -> Dictionary:
	var scene_path := str(job.get("scene_path", "")).strip_edges()
	var output_paths := {
		OUTPUT_GLB: final_dir.path_join("%s_baked.glb" % base_name),
		OUTPUT_OBJ: final_dir.path_join("%s_baked.obj" % base_name),
		OUTPUT_MTL: final_dir.path_join("%s_baked.mtl" % base_name),
		OUTPUT_ALBEDO: final_dir.path_join("%s_albedo.png" % base_name),
		OUTPUT_ALPHA: final_dir.path_join("%s_alpha.png" % base_name),
		OUTPUT_NORMAL: final_dir.path_join("%s_normal.png" % base_name),
		OUTPUT_AO: final_dir.path_join("%s_ao.png" % base_name),
		OUTPUT_ROUGHNESS: final_dir.path_join("%s_roughness.png" % base_name),
		OUTPUT_METALLIC: final_dir.path_join("%s_metallic.png" % base_name),
		OUTPUT_ORM: final_dir.path_join("%s_orm.png" % base_name),
		OUTPUT_EMISSION: final_dir.path_join("%s_emission.png" % base_name),
		OUTPUT_MATERIAL_ID: final_dir.path_join("%s_material_id.png" % base_name),
		OUTPUT_UV_TEMPLATE: final_dir.path_join("%s_uv_template.png" % base_name),
		OUTPUT_RUNTIME_MATERIAL: final_dir.path_join("%s_runtime_material.tres" % base_name),
		OUTPUT_PREFAB: final_dir.path_join("%s_prefab.tscn" % base_name),
	}
	var preview_outputs := {}
	for key_any in output_paths.keys():
		var key := str(key_any)
		var preview_name := str(output_paths[key]).get_file()
		preview_outputs[key] = preview_dir.path_join(preview_name)
	var manifest := {
		"job_name": base_name,
		"source_scene_path": scene_path,
		"source_root_name": str(job.get("root_name", base_name)),
		"snapshot_obj_path": preview_dir.get_base_dir().path_join("%s_snapshot.obj" % base_name),
		"material_cache_dir": cache_dir,
		"preview_output_dir": preview_dir,
		"final_output_dir": final_dir,
		"preview_output_paths": preview_outputs,
		"final_output_paths": output_paths,
		"atlas_padding": int(config.get("unwrap_padding", DEFAULT_PADDING)),
		"bake_margin": int(config.get("bake_margin", DEFAULT_BAKE_MARGIN)),
		"packing_algorithm": str(config.get("packing_algorithm", "xatlas")),
		"collapse_shared_materials": bool(config.get("collapse_shared_materials", true)),
		"preserve_material_groups": bool(config.get("preserve_material_groups", true)),
		"export_emission": bool(config.get("export_emission", true)),
		"alpha_mode": alpha_mode,
		"alpha_threshold": alpha_threshold,
		"double_sided": double_sided,
		"objects": manifest_items,
	}
	manifest["snapshot_obj_path"] = preview_dir.get_base_dir().path_join("%s_snapshot.obj" % base_name)
	return manifest


func _prepare_export_item(selected_mesh_baker: SelectedMeshTextureBaker, export_item: Dictionary, cache_dir: String, config: Dictionary, shared_material_cache: Dictionary = {}) -> Dictionary:
	if _export_item_can_passthrough(selected_mesh_baker, export_item):
		return _prepare_passthrough_export_item(selected_mesh_baker, export_item, cache_dir, config, shared_material_cache)
	var flatten_cache_key := ""
	if bool(config.get("collapse_shared_materials", true)):
		var flattened_item_by_key: Dictionary = shared_material_cache.get("flattened_item_by_key", {})
		flatten_cache_key = _flatten_export_item_cache_key(selected_mesh_baker, export_item)
		if not flatten_cache_key.is_empty() and flattened_item_by_key.has(flatten_cache_key):
			return _reuse_flattened_export_item(flattened_item_by_key[flatten_cache_key], export_item)
	var flattened_result := _flatten_export_item(selected_mesh_baker, export_item, cache_dir, config)
	if bool(config.get("collapse_shared_materials", true)) and bool(flattened_result.get("ok", false)) and not flatten_cache_key.is_empty():
		var flattened_item_by_key: Dictionary = shared_material_cache.get("flattened_item_by_key", {})
		var cache_entry := {
			"prepared_item": flattened_result.get("prepared_item", {}).duplicate(true),
			"manifest_item": flattened_result.get("manifest_item", {}).duplicate(true),
			"alpha_mode": flattened_result.get("alpha_mode", "opaque"),
			"alpha_threshold": flattened_result.get("alpha_threshold", DEFAULT_ALPHA_THRESHOLD),
			"double_sided": flattened_result.get("double_sided", false),
			"warnings": flattened_result.get("warnings", PackedStringArray()),
		}
		flattened_item_by_key[flatten_cache_key] = cache_entry
		shared_material_cache["flattened_item_by_key"] = flattened_item_by_key
	return flattened_result


func _export_item_can_passthrough(selected_mesh_baker: SelectedMeshTextureBaker, export_item: Dictionary) -> bool:
	var mesh: Mesh = export_item.get("mesh", null)
	if mesh == null:
		return false
	for surface_index in range(mesh.get_surface_count()):
		var material := _resolve_export_surface_material(export_item, mesh, surface_index)
		var analysis: Dictionary = selected_mesh_baker._analyze_material(material)
		if not _analysis_can_passthrough(analysis):
			return false
	return mesh.get_surface_count() > 0


func _analysis_can_passthrough(analysis: Dictionary) -> bool:
	if not bool(analysis.get("supported", false)):
		return false
	if str(analysis.get("family", "")) != "pbr":
		return false
	var layers: Array = analysis.get("layers", [])
	if layers.size() != 1:
		return false
	var layer: Dictionary = layers[0]
	if str(layer.get("kind", "")) != "pbr":
		return false
	if str(layer.get("projection_mode", "uv")) != "uv":
		return false
	if bool(layer.get("use_vertex_color_as_albedo", false)):
		return false
	return true


func _analysis_passthrough_blockers(analysis: Dictionary) -> PackedStringArray:
	var blockers := PackedStringArray()
	if not bool(analysis.get("supported", false)):
		blockers.append(str(analysis.get("reason", "unsupported material")))
		return blockers
	if str(analysis.get("family", "")) != "pbr":
		blockers.append("material family %s requires bake flattening" % str(analysis.get("family", "")))
		return blockers
	var layers: Array = analysis.get("layers", [])
	if layers.size() != 1:
		blockers.append("next_pass or multi-layer material chain")
		return blockers
	var layer: Dictionary = layers[0]
	if str(layer.get("kind", "")) != "pbr":
		blockers.append("non-PBR layer kind %s" % str(layer.get("kind", "")))
	if str(layer.get("projection_mode", "uv")) != "uv":
		blockers.append("projection mode %s" % str(layer.get("projection_mode", "uv")))
	if bool(layer.get("use_vertex_color_as_albedo", false)):
		blockers.append("vertex-color albedo")
	return blockers


func _prepare_passthrough_export_item(selected_mesh_baker: SelectedMeshTextureBaker, export_item: Dictionary, cache_dir: String, config: Dictionary, shared_material_cache: Dictionary) -> Dictionary:
	var summary := _create_summary(str(export_item.get("name", "Kitbash Item")))
	var mesh: Mesh = export_item.get("mesh", null)
	if mesh == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Export item %s has no mesh." % str(export_item.get("name", "")))
		return {"ok": false, "summary": _finish_summary(summary)}
	var item_name := _sanitize_name(str(export_item.get("name", "kitbash_item")))
	var item_cache_dir := cache_dir.path_join(item_name)
	var dir_error := _ensure_directory(item_cache_dir)
	if not dir_error.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % dir_error)
		return {"ok": false, "summary": _finish_summary(summary)}
	var surface_descriptors: Array = []
	var warnings := PackedStringArray()
	var alpha_mode := "opaque"
	var alpha_threshold := DEFAULT_ALPHA_THRESHOLD
	var double_sided := false
	_summary_append_line(summary, "[OK] %s -> direct Blender material descriptor path." % item_name)
	for surface_index in range(mesh.get_surface_count()):
		var material := _resolve_export_surface_material(export_item, mesh, surface_index)
		var analysis: Dictionary = selected_mesh_baker._analyze_material(material)
		if not _analysis_can_passthrough(analysis):
			summary["failed"] = 1
			_summary_append_line(summary, "[FAIL] %s surface %d requires baking before Blender export." % [item_name, surface_index])
			return {"ok": false, "summary": _finish_summary(summary)}
		var descriptor_result := _build_passthrough_surface_descriptor(selected_mesh_baker, analysis, material, cache_dir, item_cache_dir, item_name, surface_index, config, shared_material_cache)
		_merge_summary(summary, descriptor_result.get("summary", {}))
		if not bool(descriptor_result.get("ok", false)):
			return {"ok": false, "summary": _finish_summary(summary)}
		surface_descriptors.append(descriptor_result.get("descriptor", {}))
		var surface_alpha_mode := str(descriptor_result.get("alpha_mode", "opaque"))
		alpha_mode = _merge_alpha_mode(alpha_mode, surface_alpha_mode)
		alpha_threshold = maxf(alpha_threshold, float(descriptor_result.get("alpha_threshold", DEFAULT_ALPHA_THRESHOLD)))
		if bool(descriptor_result.get("double_sided", false)):
			double_sided = true
		for warning_any in analysis.get("warnings", PackedStringArray()):
			var warning := str(warning_any)
			if warnings.has(warning):
				continue
			warnings.append(warning)
	_summary_append_line(summary, "[OK] Prepared direct material descriptors for %s -> %d surfaces" % [item_name, surface_descriptors.size()])
	var prepared_item := export_item.duplicate(true)
	prepared_item["name"] = item_name
	var manifest_item := {
		"object_name": item_name,
		"source_kind": str(export_item.get("source_kind", "mesh_instance")),
		"surface_descriptors": surface_descriptors,
	}
	return {
		"ok": true,
		"summary": _finish_summary(summary),
		"prepared_item": prepared_item,
		"manifest_item": manifest_item,
		"alpha_mode": alpha_mode,
		"alpha_threshold": alpha_threshold,
		"double_sided": double_sided,
		"warnings": warnings,
	}


func _build_passthrough_surface_descriptor(selected_mesh_baker: SelectedMeshTextureBaker, analysis: Dictionary, material: Material, cache_dir: String, _item_cache_dir: String, item_name: String, surface_index: int, _config: Dictionary, shared_material_cache: Dictionary) -> Dictionary:
	var summary := _create_summary("%s surface %d" % [item_name, surface_index])
	var layers: Array = analysis.get("layers", [])
	if layers.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Missing source layer analysis.")
		return {"ok": false, "summary": _finish_summary(summary)}
	var layer: Dictionary = layers[0]
	var collapse_shared_materials := bool(_config.get("collapse_shared_materials", true))
	var descriptor_cache_key := _passthrough_material_group_key(material, analysis) if collapse_shared_materials else "unique:%s:%d:%s" % [item_name, surface_index, _passthrough_material_group_key(material, analysis)]
	var descriptor_result := _ensure_passthrough_group_descriptor(selected_mesh_baker, analysis, material, cache_dir, _item_cache_dir, item_name, surface_index, shared_material_cache, descriptor_cache_key)
	_merge_summary(summary, descriptor_result.get("summary", {}))
	if not bool(descriptor_result.get("ok", false)):
		return {"ok": false, "summary": _finish_summary(summary)}
	var descriptor: Dictionary = descriptor_result.get("descriptor", {}).duplicate(true)
	descriptor["surface_index"] = surface_index
	descriptor["slot_index"] = surface_index
	return {
		"ok": true,
		"summary": _finish_summary(summary),
		"descriptor": descriptor,
		"alpha_mode": descriptor.get("alpha_mode", "opaque"),
		"alpha_threshold": descriptor.get("alpha_threshold", DEFAULT_ALPHA_THRESHOLD),
		"double_sided": descriptor.get("double_sided", false),
	}


func _flatten_export_item(selected_mesh_baker: SelectedMeshTextureBaker, export_item: Dictionary, cache_dir: String, config: Dictionary) -> Dictionary:
	var summary := _create_summary(str(export_item.get("name", "Kitbash Item")))
	var mesh: Mesh = export_item.get("mesh", null)
	if mesh == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Export item %s has no mesh." % str(export_item.get("name", "")))
		return {"ok": false, "summary": _finish_summary(summary)}
	var transform: Transform3D = export_item.get("world_transform", export_item.get("transform", Transform3D.IDENTITY))
	var source_node: Node3D = export_item.get("source_node", null)
	var item_name := _sanitize_name(str(export_item.get("name", "kitbash_item")))
	var target := {
		"label": item_name,
		"mesh": mesh,
		"output_root": cache_dir.path_join(item_name),
		"source_id": item_name,
		"source_path": "",
		"source_extension": "",
		"transform": transform,
		"node": source_node,
	}
	var blocker_notes := PackedStringArray()
	for surface_index in range(mesh.get_surface_count()):
		var analysis: Dictionary = selected_mesh_baker._analyze_material(_resolve_export_surface_material(export_item, mesh, surface_index))
		for blocker in _analysis_passthrough_blockers(analysis):
			if blocker_notes.has(str(blocker)):
				continue
			blocker_notes.append(str(blocker))
	if not blocker_notes.is_empty():
		_summary_append_warning(summary, "%s -> flattening required because %s" % [item_name, "; ".join(blocker_notes)])
	_summary_append_line(summary, "[OK] %s -> running selected-mesh preflatten path." % item_name)
	var preview := selected_mesh_baker.build_external_mesh_preview(target, {
		"fallback_texture_size": Vector2i(maxi(int(config.get("final_atlas_size", DEFAULT_FINAL_ATLAS_SIZE)), 64), maxi(int(config.get("final_atlas_size", DEFAULT_FINAL_ATLAS_SIZE)), 64)),
		"output_scale": 1,
		"unwrap_padding": int(config.get("unwrap_padding", DEFAULT_PADDING)),
		"edge_dilation_pixels": int(config.get("bake_margin", DEFAULT_BAKE_MARGIN)),
		"export_emission": bool(config.get("export_emission", true)),
		"unwrap_mode": "auto_atlas",
	})
	if not bool(preview.get("ok", false)):
		_merge_summary(summary, preview.get("summary", {}))
		return {"ok": false, "summary": _finish_summary(summary)}
	var prepared_commit: Dictionary = preview.get("prepared_commit", {})
	var rewritten_surface_arrays: Dictionary = prepared_commit.get("rewritten_surface_arrays", {})
	var source_mesh: Mesh = prepared_commit.get("source_mesh", null)
	var final_surface_materials: Array = []
	final_surface_materials.resize(source_mesh.get_surface_count() if source_mesh != null else 0)
	var surface_descriptors: Array = []
	var warnings := PackedStringArray()
	var alpha_mode := "opaque"
	var alpha_threshold := DEFAULT_ALPHA_THRESHOLD
	var double_sided := false
	var surface_previews: Array = prepared_commit.get("surface_previews", [])
	for surface_preview_any in surface_previews:
		var surface_preview: Dictionary = surface_preview_any
		var bundle := selected_mesh_baker.save_surface_preview_bundle(surface_preview, target["output_root"])
		_merge_summary(summary, bundle)
		if not bool(bundle.get("ok", false)):
			return {"ok": false, "summary": _finish_summary(summary)}
		var surface_index := int(surface_preview.get("surface_index", -1))
		if surface_index >= 0 and surface_index < final_surface_materials.size():
			final_surface_materials[surface_index] = bundle.get("material", null)
		var analysis: Dictionary = surface_preview.get("analysis", {})
		var surface_alpha_mode := _resolve_surface_alpha_mode(analysis, surface_preview)
		alpha_mode = _merge_alpha_mode(alpha_mode, surface_alpha_mode)
		alpha_threshold = maxf(alpha_threshold, _resolve_surface_alpha_threshold(analysis))
		if _analysis_is_double_sided(analysis):
			double_sided = true
		for warning_any in surface_preview.get("warnings", PackedStringArray()):
			var warning := str(warning_any)
			if warnings.has(warning):
				continue
			warnings.append(warning)
		surface_descriptors.append({
			"surface_index": surface_index,
			"slot_index": surface_descriptors.size(),
			"material_name": _sanitize_name(str(surface_preview.get("basename", "surface_%d" % surface_index))),
			"albedo_path": str(surface_preview.get("paths", {}).get("albedo", "")),
			"normal_path": str(surface_preview.get("paths", {}).get("normal", "")),
			"orm_path": str(surface_preview.get("paths", {}).get("orm", "")),
			"emission_path": str(surface_preview.get("paths", {}).get("emission", "")),
			"alpha_mode": surface_alpha_mode,
			"alpha_threshold": _resolve_surface_alpha_threshold(analysis),
			"double_sided": _analysis_is_double_sided(analysis),
			"material_id_color": _material_id_color(surface_descriptors.size()),
		})
	var output_mesh := selected_mesh_baker._build_output_mesh_from_surface_arrays(source_mesh, final_surface_materials, rewritten_surface_arrays, false)
	if output_mesh == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Failed to build flattened output mesh for %s." % item_name)
		return {"ok": false, "summary": _finish_summary(summary)}
	var prepared_item := export_item.duplicate(true)
	prepared_item["mesh"] = output_mesh
	prepared_item["name"] = item_name
	prepared_item["material_override"] = null
	prepared_item["surface_overrides"] = []
	var manifest_item := {
		"object_name": item_name,
		"source_kind": str(export_item.get("source_kind", "mesh_instance")),
		"surface_descriptors": surface_descriptors,
	}
	summary["succeeded"] = int(summary.get("succeeded", 0)) + 1
	_summary_append_line(summary, "[OK] Flattened %s -> %d baked surfaces" % [item_name, surface_descriptors.size()])
	return {
		"ok": true,
		"summary": _finish_summary(summary),
		"prepared_item": prepared_item,
		"manifest_item": manifest_item,
		"alpha_mode": alpha_mode,
		"alpha_threshold": alpha_threshold,
		"double_sided": double_sided,
		"warnings": warnings,
	}


func _reuse_flattened_export_item(cached_result: Dictionary, export_item: Dictionary) -> Dictionary:
	var summary := _create_summary(str(export_item.get("name", "Kitbash Item")))
	var prepared_item: Dictionary = cached_result.get("prepared_item", {}).duplicate(true)
	var manifest_item: Dictionary = cached_result.get("manifest_item", {}).duplicate(true)
	prepared_item["name"] = export_item.get("name", prepared_item.get("name", "kitbash_item"))
	prepared_item["transform"] = export_item.get("transform", Transform3D.IDENTITY)
	prepared_item["world_transform"] = export_item.get("world_transform", export_item.get("transform", Transform3D.IDENTITY))
	prepared_item["source_node"] = export_item.get("source_node", prepared_item.get("source_node", null))
	manifest_item["object_name"] = str(export_item.get("name", manifest_item.get("object_name", "kitbash_item")))
	summary["succeeded"] = 1
	_summary_append_line(summary, "[OK] Reused shared flattened material group for %s" % str(export_item.get("name", "")))
	return {
		"ok": true,
		"summary": _finish_summary(summary),
		"prepared_item": prepared_item,
		"manifest_item": manifest_item,
		"alpha_mode": str(cached_result.get("alpha_mode", "opaque")),
		"alpha_threshold": float(cached_result.get("alpha_threshold", DEFAULT_ALPHA_THRESHOLD)),
		"double_sided": bool(cached_result.get("double_sided", false)),
		"warnings": cached_result.get("warnings", PackedStringArray()),
	}


func _flatten_export_item_cache_key(selected_mesh_baker: SelectedMeshTextureBaker, export_item: Dictionary) -> String:
	var mesh: Mesh = export_item.get("mesh", null)
	if mesh == null:
		return ""
	var key_parts := PackedStringArray()
	if not mesh.resource_path.is_empty():
		key_parts.append("mesh_path=%s" % mesh.resource_path)
	else:
		key_parts.append("mesh_id=%d" % mesh.get_instance_id())
	key_parts.append("surface_count=%d" % mesh.get_surface_count())
	for surface_index in range(mesh.get_surface_count()):
		var material := _resolve_export_surface_material(export_item, mesh, surface_index)
		var analysis: Dictionary = selected_mesh_baker._analyze_material(material)
		key_parts.append(_passthrough_material_group_key(material, analysis))
	return "flatten:%s" % "|".join(key_parts)


func _ensure_passthrough_group_descriptor(selected_mesh_baker: SelectedMeshTextureBaker, analysis: Dictionary, material: Material, cache_dir: String, _item_cache_dir: String, item_name: String, surface_index: int, shared_material_cache: Dictionary, descriptor_cache_key: String = "") -> Dictionary:
	var summary := _create_summary("%s surface %d shared group" % [item_name, surface_index])
	var layers: Array = analysis.get("layers", [])
	if layers.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Missing source layer analysis for shared group.")
		return {"ok": false, "summary": _finish_summary(summary)}
	var layer: Dictionary = layers[0]
	var group_key := descriptor_cache_key if not descriptor_cache_key.is_empty() else _passthrough_material_group_key(material, analysis)
	var descriptor_by_key: Dictionary = shared_material_cache.get("descriptor_by_key", {})
	var group_index_by_key: Dictionary = shared_material_cache.get("group_index_by_key", {})
	if descriptor_by_key.has(group_key):
		var reused_descriptor: Dictionary = descriptor_by_key[group_key]
		_summary_append_line(summary, "[OK] Reused shared material group %s" % str(reused_descriptor.get("material_name", "group")))
		return {
			"ok": true,
			"summary": _finish_summary(summary),
			"descriptor": reused_descriptor.duplicate(true),
		}
	var group_index := int(group_index_by_key.get(group_key, int(shared_material_cache.get("next_group_index", 0))))
	group_index_by_key[group_key] = group_index
	shared_material_cache["next_group_index"] = group_index + 1
	var group_base_name := _sanitize_name("%s_group_%d" % [str(selected_mesh_baker._build_output_material_name(analysis)), group_index])
	var group_slug := "%s_%s" % [group_base_name, str(abs(hash(group_key)))]
	var shared_root := cache_dir.path_join("_shared_materials")
	var shared_root_error := _ensure_directory(shared_root)
	if not shared_root_error.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % shared_root_error)
		return {"ok": false, "summary": _finish_summary(summary)}
	var group_dir := shared_root.path_join(group_slug)
	var group_dir_error := _ensure_directory(group_dir)
	if not group_dir_error.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % group_dir_error)
		return {"ok": false, "summary": _finish_summary(summary)}
	var albedo_image := _build_passthrough_albedo_image(layer)
	var albedo_path := group_dir.path_join("%s_albedo.png" % group_slug)
	var albedo_save_error := _save_image_file(albedo_image, albedo_path)
	if not albedo_save_error.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % albedo_save_error)
		return {"ok": false, "summary": _finish_summary(summary)}
	_summary_append_created_path(summary, albedo_path)
	var normal_path := ""
	var normal_image := _duplicate_texture_image(layer.get("normal_texture", {}))
	if normal_image != null and not normal_image.is_empty():
		normal_path = group_dir.path_join("%s_normal.png" % group_slug)
		var normal_save_error := _save_image_file(normal_image, normal_path)
		if not normal_save_error.is_empty():
			summary["failed"] = 1
			_summary_append_line(summary, "[FAIL] %s" % normal_save_error)
			return {"ok": false, "summary": _finish_summary(summary)}
		_summary_append_created_path(summary, normal_path)
	var orm_image := _build_passthrough_orm_image(layer)
	var orm_path := group_dir.path_join("%s_orm.png" % group_slug)
	var orm_save_error := _save_image_file(orm_image, orm_path)
	if not orm_save_error.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % orm_save_error)
		return {"ok": false, "summary": _finish_summary(summary)}
	_summary_append_created_path(summary, orm_path)
	var emission_path := ""
	var emission_image := _build_passthrough_emission_image(layer)
	if emission_image != null and not emission_image.is_empty():
		emission_path = group_dir.path_join("%s_emission.png" % group_slug)
		var emission_save_error := _save_image_file(emission_image, emission_path)
		if not emission_save_error.is_empty():
			summary["failed"] = 1
			_summary_append_line(summary, "[FAIL] %s" % emission_save_error)
			return {"ok": false, "summary": _finish_summary(summary)}
		_summary_append_created_path(summary, emission_path)
	var uv_scale: Vector3 = layer.get("uv_scale", Vector3.ONE)
	var uv_offset: Vector3 = layer.get("uv_offset", Vector3.ZERO)
	var descriptor := {
		"material_group_key": group_key,
		"material_group_index": group_index,
		"material_name": group_base_name,
		"albedo_path": albedo_path,
		"uv_scale": [float(uv_scale.x), float(uv_scale.y)],
		"uv_offset": [float(uv_offset.x), float(uv_offset.y)],
		"use_texture_repeat": bool(layer.get("use_texture_repeat", true)),
		"normal_path": normal_path,
		"normal_scale": float(layer.get("normal_scale", 1.0)),
		"orm_path": orm_path,
		"emission_path": emission_path,
		"alpha_mode": _resolve_surface_alpha_mode(analysis, {"albedo_image": albedo_image}),
		"alpha_threshold": _resolve_surface_alpha_threshold(analysis),
		"double_sided": _analysis_is_double_sided(analysis),
		"material_id_color": _material_id_color(group_index),
	}
	descriptor_by_key[group_key] = descriptor.duplicate(true)
	shared_material_cache["descriptor_by_key"] = descriptor_by_key
	shared_material_cache["group_index_by_key"] = group_index_by_key
	_summary_append_line(summary, "[OK] Created shared material group %s" % group_base_name)
	return {
		"ok": true,
		"summary": _finish_summary(summary),
		"descriptor": descriptor,
	}


func _passthrough_material_group_key(material: Material, analysis: Dictionary) -> String:
	if material != null and not material.resource_path.is_empty():
		return "path:%s" % material.resource_path
	var layers: Array = analysis.get("layers", [])
	var layer: Dictionary = layers[0] if not layers.is_empty() else {}
	var signature := {
		"family": str(analysis.get("family", "")),
		"projection_mode": str(layer.get("projection_mode", "uv")),
		"albedo_color": _color_to_signature_array(layer.get("albedo_color", Color.WHITE)),
		"emission_color": _color_to_signature_array(layer.get("emission_color", Color.BLACK)),
		"roughness": float(layer.get("roughness", 1.0)),
		"metallic": float(layer.get("metallic", 0.0)),
		"ao": float(layer.get("ao", 1.0)),
		"normal_scale": float(layer.get("normal_scale", 1.0)),
		"uv_scale": _vector3_to_signature_array(layer.get("uv_scale", Vector3.ONE)),
		"uv_offset": _vector3_to_signature_array(layer.get("uv_offset", Vector3.ZERO)),
		"use_texture_repeat": bool(layer.get("use_texture_repeat", true)),
		"albedo_texture": _texture_data_signature(layer.get("albedo_texture", {})),
		"normal_texture": _texture_data_signature(layer.get("normal_texture", {})),
		"orm_texture": _texture_data_signature(layer.get("orm_texture", {})),
		"ao_texture": _texture_data_signature(layer.get("ao_texture", {})),
		"roughness_texture": _texture_data_signature(layer.get("roughness_texture", {})),
		"metallic_texture": _texture_data_signature(layer.get("metallic_texture", {})),
		"emission_texture": _texture_data_signature(layer.get("emission_texture", {})),
	}
	return "sig:%s" % JSON.stringify(signature)


func _texture_data_signature(texture_data: Dictionary) -> String:
	if texture_data.is_empty():
		return ""
	var texture: Texture2D = texture_data.get("texture", null)
	if texture != null and not texture.resource_path.is_empty():
		return texture.resource_path
	if texture != null:
		return "texid:%s" % str(texture.get_instance_id())
	var image: Image = texture_data.get("image", null)
	if image != null and not image.is_empty():
		return "img:%dx%d:%d" % [image.get_width(), image.get_height(), int(image.get_format())]
	return ""


func _color_to_signature_array(color_value: Variant) -> Array:
	var color: Color = color_value if color_value is Color else Color.WHITE
	return [snappedf(color.r, 0.0001), snappedf(color.g, 0.0001), snappedf(color.b, 0.0001), snappedf(color.a, 0.0001)]


func _vector3_to_signature_array(value: Variant) -> Array:
	var vector: Vector3 = value if value is Vector3 else Vector3.ZERO
	return [snappedf(vector.x, 0.0001), snappedf(vector.y, 0.0001), snappedf(vector.z, 0.0001)]


func _build_passthrough_albedo_image(layer: Dictionary) -> Image:
	var source := _duplicate_texture_image(layer.get("albedo_texture", {}))
	var color: Color = layer.get("albedo_color", Color.WHITE)
	if source == null or source.is_empty():
		return _solid_color_image(color)
	var output := source.duplicate()
	for y in range(output.get_height()):
		for x in range(output.get_width()):
			var pixel: Color = output.get_pixel(x, y)
			output.set_pixel(x, y, Color(pixel.r * color.r, pixel.g * color.g, pixel.b * color.b, pixel.a * color.a))
	return output


func _build_passthrough_emission_image(layer: Dictionary) -> Image:
	if not bool(layer.get("emission_enabled", false)):
		return null
	var color: Color = layer.get("emission_color", Color.BLACK)
	var source := _duplicate_texture_image(layer.get("emission_texture", {}))
	if source == null or source.is_empty():
		if color.r <= 0.0 and color.g <= 0.0 and color.b <= 0.0:
			return null
		return _solid_color_image(Color(color.r, color.g, color.b, 1.0))
	var output := source.duplicate()
	for y in range(output.get_height()):
		for x in range(output.get_width()):
			var pixel: Color = output.get_pixel(x, y)
			output.set_pixel(x, y, Color(pixel.r * color.r, pixel.g * color.g, pixel.b * color.b, pixel.a))
	return output


func _build_passthrough_orm_image(layer: Dictionary) -> Image:
	var width := 4
	var height := 4
	for texture_key in ["orm_texture", "ao_texture", "roughness_texture", "metallic_texture"]:
		var image := _duplicate_texture_image(layer.get(texture_key, {}))
		if image == null or image.is_empty():
			continue
		width = maxi(width, image.get_width())
		height = maxi(height, image.get_height())
	var orm_source := _resized_texture_image(layer.get("orm_texture", {}), width, height)
	var ao_source := _resized_texture_image(layer.get("ao_texture", {}), width, height)
	var roughness_source := _resized_texture_image(layer.get("roughness_texture", {}), width, height)
	var metallic_source := _resized_texture_image(layer.get("metallic_texture", {}), width, height)
	var orm := Image.create(width, height, false, Image.FORMAT_RGBA8)
	for y in range(height):
		for x in range(width):
			var ao := clampf(float(layer.get("ao", 1.0)), 0.0, 1.0)
			var roughness := clampf(float(layer.get("roughness", 1.0)), 0.0, 1.0)
			var metallic := clampf(float(layer.get("metallic", 0.0)), 0.0, 1.0)
			if orm_source != null:
				var orm_pixel: Color = orm_source.get_pixel(x, y)
				ao *= orm_pixel.r
				roughness *= orm_pixel.g
				metallic *= orm_pixel.b
			if ao_source != null:
				ao *= _channel_value(ao_source.get_pixel(x, y), int(layer.get("ao_texture_channel", BaseMaterial3D.TEXTURE_CHANNEL_RED)))
			if roughness_source != null:
				roughness *= _channel_value(roughness_source.get_pixel(x, y), int(layer.get("roughness_texture_channel", BaseMaterial3D.TEXTURE_CHANNEL_GREEN)))
			if metallic_source != null:
				metallic *= _channel_value(metallic_source.get_pixel(x, y), int(layer.get("metallic_texture_channel", BaseMaterial3D.TEXTURE_CHANNEL_BLUE)))
			orm.set_pixel(x, y, Color(clampf(ao, 0.0, 1.0), clampf(roughness, 0.0, 1.0), clampf(metallic, 0.0, 1.0), 1.0))
	return orm


func _duplicate_texture_image(texture_data: Dictionary) -> Image:
	var image: Image = texture_data.get("image", null)
	if image == null or image.is_empty():
		return null
	var copy := image.duplicate()
	if copy.get_format() != Image.FORMAT_RGBA8:
		copy.convert(Image.FORMAT_RGBA8)
	return copy


func _resized_texture_image(texture_data: Dictionary, width: int, height: int) -> Image:
	var image := _duplicate_texture_image(texture_data)
	if image == null or image.is_empty():
		return null
	if image.get_width() != width or image.get_height() != height:
		image.resize(width, height, Image.INTERPOLATE_BILINEAR)
	return image


func _solid_color_image(color: Color, size: int = 4) -> Image:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return image


func _channel_value(pixel: Color, channel: int) -> float:
	match channel:
		BaseMaterial3D.TEXTURE_CHANNEL_RED:
			return pixel.r
		BaseMaterial3D.TEXTURE_CHANNEL_GREEN:
			return pixel.g
		BaseMaterial3D.TEXTURE_CHANNEL_BLUE:
			return pixel.b
		BaseMaterial3D.TEXTURE_CHANNEL_ALPHA:
			return pixel.a
		BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE:
			return (pixel.r + pixel.g + pixel.b) / 3.0
	return pixel.r


func _run_blender_pipeline(prepared: Dictionary, config: Dictionary, mode: String, atlas_size: int) -> Dictionary:
	var launch := launch_pipeline(prepared, config, mode, atlas_size)
	if not bool(launch.get("ok", false)):
		return launch
	while OS.is_process_running(int(launch.get("pid", -1))):
		OS.delay_msec(100)
	return poll_pipeline(launch)


func launch_pipeline(prepared: Dictionary, config: Dictionary, mode: String, atlas_size: int) -> Dictionary:
	var summary := _create_summary("Blender %s" % mode.capitalize())
	var manifest: Dictionary = prepared.get("manifest_base", {}).duplicate(true)
	var log_path := str(prepared.get("log_path", ""))
	manifest["mode"] = mode
	manifest["atlas_size"] = atlas_size
	manifest["preview_output_paths"] = manifest.get("preview_output_paths", {})
	manifest["final_output_paths"] = manifest.get("final_output_paths", {})
	manifest["job_log_path"] = log_path
	var progress_path := str(prepared.get("job_dir", "")).path_join("blender_%s_progress.json" % mode)
	_clear_progress_state(progress_path)
	manifest["progress_path"] = progress_path
	var manifest_path := str(prepared.get("job_dir", "")).path_join("blender_%s_manifest.json" % mode)
	var manifest_error := _write_manifest(manifest_path, manifest)
	if not manifest_error.is_empty():
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] %s" % manifest_error)
		_log_debug_message(log_path, "STEP FAIL", "Failed to write Blender manifest: %s" % manifest_error)
		return {"ok": false, "summary": _finish_summary(summary)}
	var blender_exe := str(config.get("blender_exe", "")).strip_edges()
	var script_path := ProjectSettings.globalize_path(BLENDER_SCRIPT_PATH)
	var args := PackedStringArray([
		"--background",
		"--factory-startup",
		"--python", script_path,
		"--",
		"--manifest", ProjectSettings.globalize_path(manifest_path),
		"--mode", mode,
	])
	var pid := OS.create_process(blender_exe, args)
	if pid <= 0:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Failed to launch Blender.")
		_log_debug_message(log_path, "STEP FAIL", "Failed to launch Blender %s process" % mode)
		return {"ok": false, "summary": _finish_summary(summary)}
	var output_paths: Dictionary = manifest.get("preview_output_paths", {}) if mode == PREVIEW_MODE else manifest.get("final_output_paths", {})
	_summary_append_line(summary, "[OK] Launched Blender PID %d for %s." % [pid, mode])
	_log_debug_message(log_path, "STEP OK", "Launched Blender PID %d for %s" % [pid, mode])
	return {
		"ok": true,
		"summary": _finish_summary(summary),
		"pid": pid,
		"mode": mode,
		"manifest_path": manifest_path,
		"progress_path": progress_path,
		"log_path": log_path,
		"required_output_keys": _required_output_keys_for_mode(mode, manifest),
		"output_paths": output_paths,
	}


func poll_pipeline(launch: Dictionary) -> Dictionary:
	if not bool(launch.get("ok", false)):
		return {
			"done": true,
			"ok": false,
			"summary": launch.get("summary", _build_failure_summary({}, "Blender launch failed.")),
			"progress": launch.get("progress", {}),
			"output_paths": launch.get("output_paths", {}),
		}
	var progress := _read_progress_state(str(launch.get("progress_path", "")))
	var pid := int(launch.get("pid", -1))
	if pid > 0 and OS.is_process_running(pid):
		return {
			"done": false,
			"ok": false,
			"summary": launch.get("summary", {}),
			"progress": progress,
			"output_paths": launch.get("output_paths", {}),
		}
	var summary := _create_summary("Blender %s" % String(launch.get("mode", PREVIEW_MODE)).capitalize())
	_merge_summary(summary, launch.get("summary", {}))
	if not progress.is_empty():
		var progress_message := str(progress.get("message", "")).strip_edges()
		if not progress_message.is_empty():
			_summary_append_line(summary, "[INFO] %s" % progress_message)
		var progress_error := str(progress.get("error", "")).strip_edges()
		if not progress_error.is_empty():
			summary["failed"] = int(summary.get("failed", 0)) + 1
			_summary_append_line(summary, "[FAIL] %s" % progress_error)
	var output_paths: Dictionary = launch.get("output_paths", {})
	for key_any in output_paths.keys():
		var path := str(output_paths[key_any])
		if not path.is_empty() and _path_exists(path):
			_summary_append_created_path(summary, path)
	var required_keys_any: Variant = launch.get("required_output_keys", PackedStringArray())
	var required_keys: PackedStringArray = required_keys_any if required_keys_any is PackedStringArray else PackedStringArray()
	var missing := PackedStringArray()
	for key in required_keys:
		var required_path := str(output_paths.get(key, ""))
		if required_path.is_empty() or not _path_exists(required_path):
			missing.append(key)
	if not missing.is_empty():
		summary["failed"] = int(summary.get("failed", 0)) + missing.size()
		_summary_append_line(summary, "[FAIL] Blender completed but expected outputs are missing: %s" % ", ".join(missing))
		_summary_append_line(summary, "[FAIL] Inspect the Blender console for the underlying bake error.")
	return {
		"done": true,
		"ok": missing.is_empty(),
		"summary": _finish_summary(summary),
		"progress": progress,
		"output_paths": output_paths,
	}


func _required_output_keys_for_mode(mode: String, manifest: Dictionary) -> PackedStringArray:
	var required := PackedStringArray([OUTPUT_ALBEDO, OUTPUT_NORMAL, OUTPUT_ORM, OUTPUT_MATERIAL_ID, OUTPUT_UV_TEMPLATE])
	if bool(manifest.get("export_emission", true)):
		required.append(OUTPUT_EMISSION)
	if mode == FINAL_MODE or mode == PREVIEW_MODE:
		required.append(OUTPUT_GLB)
		required.append(OUTPUT_OBJ)
	return required


func _copy_preview_outputs_to_final(manifest_base: Dictionary, preview_output_paths: Dictionary) -> Dictionary:
	var summary := _create_summary("Preview Artifact Reuse")
	var final_output_paths: Dictionary = manifest_base.get("final_output_paths", {})
	for key_any in final_output_paths.keys():
		var key := str(key_any)
		var source_path := str(preview_output_paths.get(key, ""))
		var destination_path := str(final_output_paths.get(key, ""))
		if source_path.is_empty() or destination_path.is_empty() or not _path_exists(source_path):
			continue
		var copy_error := _copy_file(source_path, destination_path)
		if not copy_error.is_empty():
			summary["failed"] = 1
			_summary_append_line(summary, "[FAIL] %s" % copy_error)
			return {"ok": false, "summary": _finish_summary(summary)}
		_summary_append_created_path(summary, destination_path)
	return {
		"ok": true,
		"summary": _finish_summary(summary),
		"output_paths": final_output_paths,
	}


func _load_sample_preview(output_paths: Dictionary) -> Dictionary:
	return {
		"uv_template_image": _load_image(str(output_paths.get(OUTPUT_UV_TEMPLATE, ""))),
		"albedo_image": _load_image(str(output_paths.get(OUTPUT_ALBEDO, ""))),
		"normal_image": _load_image(str(output_paths.get(OUTPUT_NORMAL, ""))),
		"orm_image": _load_image(str(output_paths.get(OUTPUT_ORM, ""))),
		"material_id_image": _load_image(str(output_paths.get(OUTPUT_MATERIAL_ID, ""))),
		"emission_image": _load_image(str(output_paths.get(OUTPUT_EMISSION, ""))),
		"paths": output_paths.duplicate(true),
	}


func _build_runtime_material(output_paths: Dictionary, prepared: Dictionary) -> ORMMaterial3D:
	var material := ORMMaterial3D.new()
	material.resource_name = "%s_runtime_material" % str(prepared.get("job", {}).get("root_name", "kitbash"))
	material.albedo_texture = _load_texture(str(output_paths.get(OUTPUT_ALBEDO, "")))
	material.orm_texture = _load_texture(str(output_paths.get(OUTPUT_ORM, "")))
	material.normal_enabled = true
	material.normal_texture = _load_texture(str(output_paths.get(OUTPUT_NORMAL, "")))
	material.normal_scale = 1.0
	var emission_path := str(output_paths.get(OUTPUT_EMISSION, ""))
	if not emission_path.is_empty() and _path_exists(emission_path):
		material.emission_enabled = true
		material.emission = Color.WHITE
		material.emission_texture = _load_texture(emission_path)
	var alpha_mode := str(prepared.get("alpha_mode", "opaque"))
	var alpha_threshold := float(prepared.get("alpha_threshold", DEFAULT_ALPHA_THRESHOLD))
	match alpha_mode:
		"alpha":
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
			material.alpha_scissor_threshold = alpha_threshold
		"alpha_scissor":
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			material.alpha_scissor_threshold = alpha_threshold
		_:
			material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	if bool(prepared.get("double_sided", false)):
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _instantiate_baked_prefab(prefab_path: String, source_root: Node3D, editor_iface: EditorInterface) -> Dictionary:
	var summary := _create_summary("Scene Instantiation")
	if source_root == null or source_root.get_parent() == null:
		summary["skipped"] = 1
		_summary_append_line(summary, "[SKIP] Source root is unavailable for scene instantiation.")
		return _finish_summary(summary)
	var packed: PackedScene = load(prefab_path)
	if packed == null:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Failed to load baked prefab scene %s." % prefab_path)
		return _finish_summary(summary)
	var instance := packed.instantiate()
	if not (instance is Node3D):
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] Baked prefab scene did not instantiate to a Node3D.")
		if instance != null:
			instance.free()
		return _finish_summary(summary)
	var node := instance as Node3D
	node.name = "%s_Baked" % source_root.name
	node.transform = source_root.transform
	source_root.get_parent().add_child(node)
	if source_root.owner != null:
		_assign_owner_recursive(node, source_root.owner)
	if editor_iface != null:
		var selection := editor_iface.get_selection()
		if selection != null:
			selection.clear()
			selection.add_node(node)
	summary["succeeded"] = 1
	_summary_append_line(summary, "[OK] Instantiated baked prefab beside %s." % source_root.name)
	return _finish_summary(summary)


func _request_import_refresh(editor_iface: EditorInterface, resource_path: String) -> void:
	if editor_iface == null or resource_path.is_empty():
		return
	var fs: EditorFileSystem = editor_iface.get_resource_filesystem()
	if fs == null:
		return
	if fs.has_method("update_file"):
		fs.update_file(resource_path)
	if fs.has_method("reimport_files"):
		fs.reimport_files(PackedStringArray([resource_path]))


func _load_single_mesh_from_scene_asset(scene_path: String, editor_iface: EditorInterface) -> Mesh:
	if scene_path.is_empty():
		return null
	_request_import_refresh(editor_iface, scene_path)
	var packed: PackedScene = load(scene_path)
	if packed == null:
		return null
	var instance := packed.instantiate()
	if instance == null:
		return null
	var mesh_node := _find_first_mesh_instance(instance)
	var mesh := mesh_node.mesh if mesh_node != null else null
	instance.free()
	return mesh


func _find_first_mesh_instance(root: Node) -> MeshInstance3D:
	if root == null:
		return null
	if root is MeshInstance3D:
		return root as MeshInstance3D
	for child in root.get_children():
		if child is Node:
			var found := _find_first_mesh_instance(child as Node)
			if found != null:
				return found
	return null


func _collect_export_items(root: Node3D) -> Array:
	var exporter: RefCounted = OBJ_EXPORTER_SCRIPT.new()
	var items: Array = exporter.collect_node_geometry_items([root], {
		"include_mesh_instances": true,
		"include_csg": true,
		"include_multimesh": true,
		"apply_world_transform": true,
	})
	return _ensure_unique_item_names(items)


func _build_source_preview_mesh(export_items: Array, inverse_root_transform: Transform3D) -> Mesh:
	var preview_mesh := ArrayMesh.new()
	for item_any in export_items:
		var item: Dictionary = item_any
		var mesh: Mesh = item.get("mesh", null)
		if mesh == null:
			continue
		var world_transform: Transform3D = item.get("transform", Transform3D.IDENTITY)
		var local_transform := inverse_root_transform * world_transform
		var normal_basis := local_transform.basis
		for surface_index in range(mesh.get_surface_count()):
			var arrays: Array = mesh.surface_get_arrays(surface_index).duplicate(true)
			if arrays.is_empty():
				continue
			if arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				for vertex_index in range(vertices.size()):
					vertices[vertex_index] = local_transform * vertices[vertex_index]
				arrays[Mesh.ARRAY_VERTEX] = vertices
			if arrays.size() > Mesh.ARRAY_NORMAL and arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				for normal_index in range(normals.size()):
					normals[normal_index] = (normal_basis * normals[normal_index]).normalized()
				arrays[Mesh.ARRAY_NORMAL] = normals
			preview_mesh.add_surface_from_arrays(mesh.surface_get_primitive_type(surface_index), arrays, mesh.surface_get_blend_shape_arrays(surface_index))
			var preview_surface := preview_mesh.get_surface_count() - 1
			if preview_surface >= 0:
				var surface_material := _resolve_export_surface_material(item, mesh, surface_index)
				if surface_material != null:
					preview_mesh.surface_set_material(preview_surface, surface_material)
	if preview_mesh.get_surface_count() <= 0:
		return null
	return preview_mesh


func _ensure_unique_item_names(items: Array) -> Array:
	var used := {}
	for index in range(items.size()):
		var item: Dictionary = items[index]
		var base_name := _sanitize_name(str(item.get("name", "kitbash_item")))
		if base_name.is_empty():
			base_name = "kitbash_item"
		var unique_name := base_name
		var suffix := 2
		while used.has(unique_name):
			unique_name = "%s_%d" % [base_name, suffix]
			suffix += 1
		used[unique_name] = true
		item["name"] = unique_name
		items[index] = item
	return items


func _analyze_export_items(root: Node3D, export_items: Array) -> Dictionary:
	var summary := _create_summary("Source Geometry")
	var selected_mesh_baker: SelectedMeshTextureBaker = SELECTED_MESH_BAKER_SCRIPT.new()
	var supported_surfaces := 0
	var mesh_count := 0
	var csg_count := 0
	var multimesh_count := 0
	var unsupported_count := 0
	for item_any in export_items:
		var item: Dictionary = item_any
		var mesh: Mesh = item.get("mesh", null)
		if mesh == null:
			continue
		match str(item.get("source_kind", "mesh_instance")):
			"csg":
				csg_count += 1
			"multimesh_instance":
				multimesh_count += 1
			_:
				mesh_count += 1
		var source_node: Node3D = item.get("source_node", null)
		if selected_mesh_baker._node_uses_skinning(source_node):
			unsupported_count += 1
			_summary_append_line(summary, "[FAIL] %s -> skinned or animated targets are out of scope." % str(item.get("name", "")))
			continue
		for surface_index in range(mesh.get_surface_count()):
			var material := _resolve_export_surface_material(item, mesh, surface_index)
			var analysis: Dictionary = selected_mesh_baker._analyze_material(material)
			if not bool(analysis.get("supported", false)):
				unsupported_count += 1
				_summary_append_line(summary, "[FAIL] %s surface %d -> %s" % [str(item.get("name", "")), surface_index, str(analysis.get("reason", "Unsupported material"))])
				continue
			supported_surfaces += 1
			for warning_any in analysis.get("warnings", PackedStringArray()):
				_summary_append_warning(summary, str(warning_any))
			var alpha_mode := _resolve_surface_alpha_mode(analysis, {})
			if alpha_mode == "alpha":
				_summary_append_warning(summary, "%s surface %d uses alpha blending and will be reduced to a single alpha-hash/scissor-compatible material." % [str(item.get("name", "")), surface_index])
	if supported_surfaces <= 0:
		summary["failed"] = 1
		_summary_append_line(summary, "[FAIL] No supported render surfaces were found under %s." % _describe_node(root))
		return {"ok": false, "summary": _finish_summary(summary)}
	if unsupported_count > 0:
		summary["failed"] = unsupported_count
		_summary_append_line(summary, "[FAIL] Unsupported surfaces must be resolved before the Blender composite bake can run.")
		return {"ok": false, "summary": _finish_summary(summary)}
	summary["succeeded"] = supported_surfaces
	_summary_append_line(summary, "Geometry: Mesh=%d CSG=%d MultiMesh=%d SupportedSurfaces=%d" % [mesh_count, csg_count, multimesh_count, supported_surfaces])
	return {
		"ok": true,
		"summary": _finish_summary(summary),
		"snapshot": {
			"mesh_count": mesh_count,
			"csg_count": csg_count,
			"multimesh_count": multimesh_count,
			"supported_surfaces": supported_surfaces,
		},
	}


func _resolve_export_surface_material(item: Dictionary, mesh: Mesh, surface_index: int) -> Material:
	var material_override: Variant = item.get("material_override", null)
	if material_override is Material:
		return material_override as Material
	var surface_overrides_any: Variant = item.get("surface_overrides", [])
	if surface_overrides_any is Array:
		var surface_overrides: Array = surface_overrides_any
		if surface_index >= 0 and surface_index < surface_overrides.size():
			var override_material: Variant = surface_overrides[surface_index]
			if override_material is Material:
				return override_material as Material
	if mesh != null:
		return mesh.surface_get_material(surface_index)
	return null


func _resolve_surface_alpha_mode(analysis: Dictionary, surface_preview: Dictionary) -> String:
	for layer_any in analysis.get("layers", []):
		var layer: Dictionary = layer_any
		var transparency := int(layer.get("transparency", BaseMaterial3D.TRANSPARENCY_DISABLED))
		if transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
			return "alpha"
		if transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			return "alpha_scissor"
	var albedo: Image = surface_preview.get("albedo_image", null)
	if albedo != null and not albedo.is_empty() and albedo.detect_alpha() != Image.ALPHA_NONE:
		return "alpha_scissor"
	return "opaque"


func _resolve_surface_alpha_threshold(analysis: Dictionary) -> float:
	var threshold := DEFAULT_ALPHA_THRESHOLD
	for layer_any in analysis.get("layers", []):
		var layer: Dictionary = layer_any
		threshold = maxf(threshold, float(layer.get("alpha_scissor_threshold", DEFAULT_ALPHA_THRESHOLD)))
	return threshold


func _analysis_is_double_sided(analysis: Dictionary) -> bool:
	var render_source: BaseMaterial3D = analysis.get("render_state_source", null)
	if render_source != null and render_source.cull_mode == BaseMaterial3D.CULL_DISABLED:
		return true
	for layer_any in analysis.get("layers", []):
		var layer: Dictionary = layer_any
		var material: Material = layer.get("material", null)
		if material is BaseMaterial3D and (material as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED:
			return true
	return false


func _merge_alpha_mode(current: String, incoming: String) -> String:
	if current == "alpha" or incoming == "alpha":
		return "alpha"
	if current == "alpha_scissor" or incoming == "alpha_scissor":
		return "alpha_scissor"
	return "opaque"


func _material_id_color(index: int) -> Array:
	var hue := fposmod(float(index) * 0.1618, 1.0)
	var color := Color.from_hsv(hue, 0.75, 1.0)
	return [color.r, color.g, color.b]


func _resolve_scene_path(node: Node) -> String:
	if node == null or not node.is_inside_tree():
		return ""
	var tree := node.get_tree()
	if tree == null:
		return ""
	var edited_root := tree.edited_scene_root
	if edited_root != null:
		return String(edited_root.scene_file_path).strip_edges()
	var current_scene := tree.current_scene
	if current_scene != null:
		return String(current_scene.scene_file_path).strip_edges()
	return ""


func _describe_node(node: Node) -> String:
	if node == null:
		return "<null>"
	if node.is_inside_tree():
		var tree := node.get_tree()
		if tree != null and tree.edited_scene_root != null and tree.edited_scene_root.is_ancestor_of(node):
			return String(tree.edited_scene_root.get_path_to(node))
	return node.name if not node.name.is_empty() else node.get_class()


func _write_manifest(path: String, manifest: Dictionary) -> String:
	var dir_error := _ensure_directory(path.get_base_dir())
	if not dir_error.is_empty():
		return dir_error
	var normalized := _manifest_with_absolute_paths(manifest)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return "Failed to open manifest path %s for writing." % path
	file.store_string(JSON.stringify(normalized, "\t"))
	file.close()
	return ""


func _manifest_with_absolute_paths(manifest: Dictionary) -> Dictionary:
	var normalized := manifest.duplicate(true)
	_normalize_paths_recursive(normalized)
	return normalized


func _normalize_paths_recursive(value: Variant) -> Variant:
	if value is Dictionary:
		var dict: Dictionary = value
		for key_any in dict.keys():
			dict[key_any] = _normalize_paths_recursive(dict[key_any])
		return dict
	if value is Array:
		var arr: Array = value
		for index in range(arr.size()):
			arr[index] = _normalize_paths_recursive(arr[index])
		return arr
	if value is PackedStringArray:
		var strings: PackedStringArray = value
		for index in range(strings.size()):
			strings[index] = _normalize_path_for_manifest(strings[index])
		return strings
	if value is String:
		return _normalize_path_for_manifest(value)
	return value


func _normalize_path_for_manifest(text: String) -> String:
	var stripped := text.strip_edges()
	if stripped.begins_with("res://"):
		return ProjectSettings.globalize_path(stripped)
	return stripped


func _save_image_file(image: Image, path: String) -> String:
	if image == null or image.is_empty():
		return "Image was empty while saving %s." % path
	var dir_error := _ensure_directory(path.get_base_dir())
	if not dir_error.is_empty():
		return dir_error
	var save_error := image.save_png(ProjectSettings.globalize_path(path))
	if save_error != OK:
		return "Failed to save %s: %s" % [path, error_string(save_error)]
	return ""


func _load_image(path: String) -> Image:
	if path.is_empty() or not _path_exists(path):
		return null
	var image := Image.new()
	if image.load(ProjectSettings.globalize_path(path)) != OK:
		return null
	return image


func _load_texture(path: String) -> Texture2D:
	var image := _load_image(path)
	if image == null or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)


func _clear_progress_state(path: String) -> void:
	if path.is_empty():
		return
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)


func _read_progress_state(path: String) -> Dictionary:
	if path.is_empty():
		return {}
	var abs_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs_path):
		return {}
	var file := FileAccess.open(abs_path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	if text.strip_edges().is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}


func _copy_file(source_path: String, destination_path: String) -> String:
	var dir_error := _ensure_directory(destination_path.get_base_dir())
	if not dir_error.is_empty():
		return dir_error
	var source_abs := ProjectSettings.globalize_path(source_path)
	var destination_abs := ProjectSettings.globalize_path(destination_path)
	if not FileAccess.file_exists(source_abs):
		return "Copy source is missing: %s" % source_path
	var copy_error := DirAccess.copy_absolute(source_abs, destination_abs)
	if copy_error != OK:
		return "Failed to copy %s -> %s: %s" % [source_path, destination_path, error_string(copy_error)]
	return ""


func _ensure_directory(path: String) -> String:
	if path.is_empty():
		return "Output directory is empty."
	var dir_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	if dir_error != OK:
		return "Failed to create output directory %s: %s" % [path, error_string(dir_error)]
	return ""


func _path_exists(path: String) -> bool:
	if path.is_empty():
		return false
	return FileAccess.file_exists(ProjectSettings.globalize_path(path)) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path))


func _assign_owner_recursive(node: Node, owner: Node) -> void:
	if node == null or owner == null:
		return
	node.owner = owner
	for child in node.get_children():
		_assign_owner_recursive(child, owner)


func _resolve_options(options: Dictionary) -> Dictionary:
	var resolved := create_default_options()
	for key in options.keys():
		resolved[key] = options[key]
	resolved["preview_atlas_size"] = maxi(int(resolved.get("preview_atlas_size", DEFAULT_PREVIEW_ATLAS_SIZE)), 64)
	resolved["final_atlas_size"] = maxi(int(resolved.get("final_atlas_size", DEFAULT_FINAL_ATLAS_SIZE)), 64)
	resolved["unwrap_padding"] = maxi(int(resolved.get("unwrap_padding", DEFAULT_PADDING)), 0)
	resolved["bake_margin"] = maxi(int(resolved.get("bake_margin", DEFAULT_BAKE_MARGIN)), 0)
	return resolved


func _sanitize_name(value: String) -> String:
	var clean := value.strip_edges()
	if clean.is_empty():
		return "kitbash"
	for bad in PackedStringArray(["\\", "/", ":", "*", "?", "\"", "<", ">", "|", " "]):
		clean = clean.replace(bad, "_")
	while clean.contains("__"):
		clean = clean.replace("__", "_")
	clean = clean.trim_prefix("_").trim_suffix("_")
	if clean.is_empty():
		return "kitbash"
	if clean.length() > 96:
		var suffix := str(abs(hash(clean)))
		var head_len: int = maxi(8, 96 - suffix.length() - 1)
		clean = "%s_%s" % [clean.left(head_len), suffix]
	return clean


func _build_failure_summary(context: Dictionary, message: String) -> Dictionary:
	var summary := _create_summary(str(context.get("label", SUMMARY_LABEL)))
	_set_failure_context(summary, "external_pipeline", "external_pipeline", message, str(context.get("label", "")))
	return _finish_summary(summary)


func _set_failure_context(summary: Dictionary, failure_code: String, failure_stage: String, error_text: String, source_label: String = "", debug_log_path: String = "") -> void:
	summary["failed"] = int(summary.get("failed", 0)) + 1
	summary["failure_code"] = failure_code
	summary["failure_stage"] = failure_stage
	summary["error_text"] = error_text
	summary["source_target_label"] = source_label
	if not debug_log_path.is_empty():
		summary["debug_log_path"] = debug_log_path
	_summary_append_line(summary, "[FAIL][%s/%s] %s" % [failure_code, failure_stage, error_text])
	if not source_label.is_empty():
		_summary_append_line(summary, "Source Target: %s" % source_label)
	if not debug_log_path.is_empty():
		_summary_append_line(summary, "Debug Log: %s" % debug_log_path)


func _reset_debug_log(path: String, title: String) -> String:
	var dir_error := _ensure_directory(path.get_base_dir())
	if not dir_error.is_empty():
		return dir_error
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return "Failed to open debug log %s for writing." % path
	file.store_string("== %s ==\n" % title)
	file.store_string("[%s] %s\n" % [_debug_timestamp(), "Log initialized"])
	file.close()
	return ""


func _log_debug_message(path: String, level: String, message: String) -> void:
	var line := "[%s] [%s] %s" % [_debug_timestamp(), level, message]
	print("[KitbashCompositeBaker] %s" % line)
	if path.is_empty():
		return
	var file := FileAccess.open(path, FileAccess.READ_WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_string(line + "\n")
	file.close()


func _debug_timestamp() -> String:
	return str(Time.get_unix_time_from_system())


func _create_summary(label: String) -> Dictionary:
	return {
		"ok": true,
		"label": label,
		"lines": PackedStringArray([label]),
		"succeeded": 0,
		"failed": 0,
		"skipped": 0,
		"created_paths": PackedStringArray(),
	}


func _summary_append_line(summary: Dictionary, line: String) -> void:
	var lines_any: Variant = summary.get("lines", PackedStringArray())
	var lines := lines_any as PackedStringArray if lines_any is PackedStringArray else PackedStringArray()
	lines.append(line)
	summary["lines"] = lines


func _summary_append_warning(summary: Dictionary, line: String) -> void:
	_summary_append_line(summary, "[WARN] %s" % line)


func _summary_append_created_path(summary: Dictionary, path: String) -> void:
	if path.is_empty():
		return
	var created_any: Variant = summary.get("created_paths", PackedStringArray())
	var created := created_any as PackedStringArray if created_any is PackedStringArray else PackedStringArray()
	if not created.has(path):
		created.append(path)
	summary["created_paths"] = created


func _merge_summary(summary: Dictionary, other: Dictionary) -> void:
	if other.is_empty():
		return
	summary["succeeded"] = int(summary.get("succeeded", 0)) + int(other.get("succeeded", 0))
	summary["failed"] = int(summary.get("failed", 0)) + int(other.get("failed", 0))
	summary["skipped"] = int(summary.get("skipped", 0)) + int(other.get("skipped", 0))
	var lines_any: Variant = other.get("lines", PackedStringArray())
	if lines_any is PackedStringArray:
		for line in lines_any as PackedStringArray:
			if str(line) == str(other.get("label", "")):
				continue
			_summary_append_line(summary, str(line))
	var created_any: Variant = other.get("created_paths", PackedStringArray())
	if created_any is PackedStringArray:
		for path in created_any as PackedStringArray:
			_summary_append_created_path(summary, str(path))


func _finish_summary(summary: Dictionary) -> Dictionary:
	summary["ok"] = int(summary.get("failed", 0)) <= 0
	return summary
