@tool
extends RefCounted

const EntityRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/entity_repository.gd")
const MaterialIndexServiceScript := preload("res://addons/densetsu_material_tracker/material_index_service.gd")
const ProjectRootsScript := preload("res://addons/densetsu_authoring/core/authoring_project_roots.gd")

var _database_service: RefCounted = null
var _material_index_service: RefCounted = MaterialIndexServiceScript.new()


func _init(database_service: RefCounted = null) -> void:
	_database_service = database_service


func count_material_profiles() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "material_profiles"))


func list_material_profiles(limit: int = 64, logic_family: String = "", logic_key: String = "", filter_text: String = "") -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var conditions := Array()
	var bindings := Array()
	if not logic_family.strip_edges().is_empty():
		conditions.append("logic_family = ?")
		bindings.append(logic_family.strip_edges())
	if not logic_key.strip_edges().is_empty():
		conditions.append("logic_key = ?")
		bindings.append(logic_key.strip_edges())
	var needle := filter_text.strip_edges().to_lower()
	if not needle.is_empty():
		conditions.append("(LOWER(display_name) LIKE ? OR LOWER(resource_path) LIKE ? OR LOWER(logic_label) LIKE ? OR LOWER(shader_path) LIKE ?)")
		var like_value := "%%%s%%" % needle
		bindings.append(like_value)
		bindings.append(like_value)
		bindings.append(like_value)
		bindings.append(like_value)
	var sql := "SELECT id, display_name, resource_path, class_name, is_builtin, last_usage_count, source_scene_path, notes, logic_family, logic_key, logic_label, shader_path FROM material_profiles"
	if not conditions.is_empty():
		sql += " WHERE %s" % " AND ".join(PackedStringArray(conditions))
	sql += " ORDER BY logic_label ASC, display_name ASC LIMIT %d;" % safe_limit
	return _database_service.call(
		"fetch_rows_with_bindings",
		sql,
		bindings
	)


func get_material_profile(profile_id: String) -> Dictionary:
	if _database_service == null:
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT id, display_name, resource_path, class_name, is_builtin, last_usage_count, source_scene_path, notes, logic_family, logic_key, logic_label, shader_path
		FROM material_profiles
		WHERE id = ?
		LIMIT 1;
		""".strip_edges(),
		[profile_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0] as Dictionary


func sync_project_material_profiles(root_paths: Array = ProjectRootsScript.MATERIAL_SCAN_ROOTS) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "processed_count": 0, "scanned_files": 0, "material_file_count": 0}
	var schema_report: Dictionary = _database_service.call("ensure_schema")
	if not bool(schema_report.get("ok", false)):
		return {
			"ok": false,
			"error": String(schema_report.get("error", "Schema initialization failed.")),
			"processed_count": 0,
			"scanned_files": 0,
			"material_file_count": 0,
		}
	var entity_repo := EntityRepositoryScript.new(_database_service)
	var files := _collect_material_resource_files(root_paths)
	var processed_count := 0
	var material_file_count := 0
	for file_path in files:
		var upsert_report := _upsert_material_profile_from_resource_path(file_path, entity_repo)
		if not bool(upsert_report.get("ok", false)):
			return {
				"ok": false,
				"error": String(upsert_report.get("error", _database_service.call("get_last_error"))),
				"processed_count": processed_count,
				"scanned_files": files.size(),
				"material_file_count": material_file_count,
			}
		if bool(upsert_report.get("processed", false)):
			processed_count += 1
			material_file_count += 1
	return {
		"ok": true,
		"error": "",
		"processed_count": processed_count,
		"scanned_files": files.size(),
		"material_file_count": material_file_count,
	}


func sync_material_profile_paths(paths: PackedStringArray, recursive_directories: bool = true) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "processed_count": 0, "candidate_count": 0}
	var schema_report: Dictionary = _database_service.call("ensure_schema")
	if not bool(schema_report.get("ok", false)):
		return {
			"ok": false,
			"error": String(schema_report.get("error", "Schema initialization failed.")),
			"processed_count": 0,
			"candidate_count": 0,
		}
	var entity_repo := EntityRepositoryScript.new(_database_service)
	var candidate_paths := _expand_material_source_paths(paths, recursive_directories)
	var processed_count := 0
	var skipped_count := 0
	var processed_profile_ids := PackedStringArray()
	var failed_paths := PackedStringArray()
	for resource_path in candidate_paths:
		var upsert_report := _upsert_material_profile_from_resource_path(resource_path, entity_repo)
		if not bool(upsert_report.get("ok", false)):
			failed_paths.append(resource_path)
			return {
				"ok": false,
				"error": String(upsert_report.get("error", _database_service.call("get_last_error"))),
				"processed_count": processed_count,
				"candidate_count": candidate_paths.size(),
				"skipped_count": skipped_count,
				"processed_profile_ids": processed_profile_ids,
				"failed_paths": failed_paths,
			}
		if bool(upsert_report.get("processed", false)):
			processed_count += 1
			processed_profile_ids.append(String(upsert_report.get("profile_id", resource_path)))
		else:
			skipped_count += 1
	return {
		"ok": true,
		"error": "",
		"processed_count": processed_count,
		"candidate_count": candidate_paths.size(),
		"skipped_count": skipped_count,
		"processed_profile_ids": processed_profile_ids,
		"failed_paths": failed_paths,
	}


func upsert_material_profile_from_path(resource_path: String) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "processed": false}
	var schema_report: Dictionary = _database_service.call("ensure_schema")
	if not bool(schema_report.get("ok", false)):
		return {
			"ok": false,
			"error": String(schema_report.get("error", "Schema initialization failed.")),
			"processed": false,
		}
	return _upsert_material_profile_from_resource_path(resource_path, EntityRepositoryScript.new(_database_service))


func upsert_scene_material_profiles(index: Dictionary) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "processed_count": 0, "skipped_builtin_count": 0}
	var schema_report: Dictionary = _database_service.call("ensure_schema")
	if not bool(schema_report.get("ok", false)):
		return {
			"ok": false,
			"error": String(schema_report.get("error", "Schema initialization failed.")),
			"processed_count": 0,
			"skipped_builtin_count": 0,
		}
	var materials: Array = index.get("materials", [])
	var scene_path := String(index.get("scene_path", ""))
	var entity_repo := EntityRepositoryScript.new(_database_service)
	var processed_count := 0
	var skipped_builtin_count := 0
	for entry_any in materials:
		if not (entry_any is Dictionary):
			continue
		var entry := entry_any as Dictionary
		if bool(entry.get("builtin", false)):
			skipped_builtin_count += 1
			continue
		var resource_path := String(entry.get("resource_path", ""))
		if resource_path.is_empty():
			continue
		if not _upsert_foundation_records(entity_repo, entry, scene_path):
			return {
				"ok": false,
				"error": String(_database_service.call("get_last_error")),
				"processed_count": processed_count,
				"skipped_builtin_count": skipped_builtin_count,
			}
		if not _upsert_material_profile_row(entry, scene_path, int(entry.get("usage_count", 0))):
			return {
				"ok": false,
				"error": String(_database_service.call("get_last_error")),
				"processed_count": processed_count,
				"skipped_builtin_count": skipped_builtin_count,
			}
		processed_count += 1
	return {
		"ok": true,
		"error": "",
		"processed_count": processed_count,
		"skipped_builtin_count": skipped_builtin_count,
	}


func _upsert_material_profile_row(entry: Dictionary, scene_path: String, usage_count: int) -> bool:
	var resource_path := String(entry.get("resource_path", ""))
	var logic_family := String(entry.get("logic_family", "other"))
	var logic_key := String(entry.get("logic_key", ""))
	var logic_label := String(entry.get("logic_label", entry.get("class_name", "")))
	var shader_path := String(entry.get("shader_path", ""))
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO material_profiles(id, display_name, notes, resource_path, class_name, is_builtin, last_usage_count, source_scene_path, logic_family, logic_key, logic_label, shader_path)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(id) DO UPDATE SET
			display_name = excluded.display_name,
			notes = excluded.notes,
			resource_path = excluded.resource_path,
			class_name = excluded.class_name,
			is_builtin = excluded.is_builtin,
			last_usage_count = excluded.last_usage_count,
			source_scene_path = excluded.source_scene_path,
			logic_family = excluded.logic_family,
			logic_key = excluded.logic_key,
			logic_label = excluded.logic_label,
			shader_path = excluded.shader_path;
		""".strip_edges(),
		[
			resource_path,
			String(entry.get("display_name", "")),
			"",
			resource_path,
			String(entry.get("class_name", "")),
			1 if bool(entry.get("builtin", false)) else 0,
			usage_count,
			scene_path,
			logic_family,
			logic_key,
			logic_label,
			shader_path,
		]
	))


func _upsert_foundation_records(entity_repo: RefCounted, entry: Dictionary, scene_path: String) -> bool:
	var resource_path := String(entry.get("resource_path", ""))
	if entity_repo == null or resource_path.is_empty():
		return false
	var entity_id := "material_profile::%s" % resource_path
	var asset_id := "asset::%s" % resource_path
	var display_name := String(entry.get("display_name", resource_path.get_file().get_basename()))
	var description := "Material profile discovered from %s" % scene_path if not scene_path.is_empty() else "Material profile discovered from scene indexing."
	if not bool(entity_repo.call("upsert_entity", entity_id, "material_profile", display_name, description, "active")):
		return false
	if not bool(entity_repo.call("upsert_asset", asset_id, "material_resource", resource_path, "material_profile", "valid")):
		return false
	if not bool(entity_repo.call("link_entity_asset", entity_id, "material_resource", asset_id, true)):
		return false
	return true


func _collect_material_resource_files(root_paths: Array) -> PackedStringArray:
	var output := PackedStringArray()
	var seen := {}
	for root_path in root_paths:
		_collect_material_resource_files_recursive(root_path, output, seen)
	output.sort()
	return output


func _collect_material_resource_files_recursive(path: String, output: PackedStringArray, seen: Dictionary) -> void:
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
			_collect_material_resource_files_recursive(child_path, output, seen)
		elif name.ends_with(".tres") or name.ends_with(".res"):
			output.append(child_path)
		name = dir.get_next()
	dir.list_dir_end()


func _expand_material_source_paths(paths: PackedStringArray, recursive_directories: bool) -> PackedStringArray:
	var output := PackedStringArray()
	var seen := {}
	for raw_path in paths:
		var resource_path := _normalize_resource_path(raw_path)
		if resource_path.is_empty():
			continue
		_collect_material_source_path(resource_path, output, seen, recursive_directories)
	output.sort()
	return output


func _collect_material_source_path(path: String, output: PackedStringArray, seen: Dictionary, recursive_directories: bool) -> void:
	if seen.has(path):
		return
	if _is_directory(path):
		if not recursive_directories:
			seen[path] = true
			return
		_collect_material_resource_files_recursive(path, output, seen)
		return
	seen[path] = true
	if _is_material_resource_path(path):
		output.append(path)


func _is_directory(path: String) -> bool:
	if path.is_empty():
		return false
	return DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path))


func _is_material_resource_path(path: String) -> bool:
	var lower_path := path.to_lower()
	return lower_path.ends_with(".tres") or lower_path.ends_with(".res")


func _normalize_resource_path(raw_path: String) -> String:
	var path := raw_path.strip_edges()
	if path.is_empty():
		return ""
	if path.begins_with("res://"):
		return path
	var localized := ProjectSettings.localize_path(path)
	if localized.begins_with("res://"):
		return localized
	return ""


func _upsert_material_profile_from_resource_path(resource_path: String, entity_repo: RefCounted) -> Dictionary:
	var normalized_path := _normalize_resource_path(resource_path)
	if normalized_path.is_empty() or not _is_material_resource_path(normalized_path):
		return {"ok": true, "processed": false, "reason": "unsupported_path", "profile_id": ""}
	var resource_any: Variant = load(normalized_path)
	if not (resource_any is Material):
		return {"ok": true, "processed": false, "reason": "not_material", "profile_id": ""}
	var material := resource_any as Material
	var entry := _material_index_service.call("describe_material", material) as Dictionary
	if entry.is_empty():
		return {"ok": true, "processed": false, "reason": "undescribed_material", "profile_id": ""}
	entry["display_name"] = String(entry.get("display_name", normalized_path.get_file()))
	entry["resource_path"] = normalized_path
	entry["builtin"] = false
	var existing := get_material_profile(normalized_path)
	var usage_count := int(existing.get("last_usage_count", 0))
	var source_scene_path := String(existing.get("source_scene_path", ""))
	if not _upsert_foundation_records(entity_repo, entry, source_scene_path):
		return {"ok": false, "error": String(_database_service.call("get_last_error")), "processed": false, "profile_id": normalized_path}
	if not _upsert_material_profile_row(entry, source_scene_path, usage_count):
		return {"ok": false, "error": String(_database_service.call("get_last_error")), "processed": false, "profile_id": normalized_path}
	return {"ok": true, "processed": true, "reason": "", "profile_id": normalized_path}
