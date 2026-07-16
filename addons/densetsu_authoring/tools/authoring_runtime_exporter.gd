@tool
extends RefCounted

const ProjectRootsScript := preload("res://addons/densetsu_authoring/core/authoring_project_roots.gd")


func export_runtime_data(
	database_service: RefCounted,
	data_catalog_path: String = ProjectRootsScript.RUNTIME_DATA_CATALOG_PATH,
	record_export_path: String = ProjectRootsScript.RUNTIME_AUTHORING_RECORDS_PATH
) -> Dictionary:
	if database_service == null:
		return {
			"ok": false,
			"error": "Database service unavailable.",
			"data_catalog_path": data_catalog_path,
			"record_export_path": record_export_path,
		}
	var schema_report: Dictionary = database_service.call("ensure_schema")
	if not bool(schema_report.get("ok", false)):
		return {
			"ok": false,
			"error": String(schema_report.get("error", "Schema initialization failed.")),
			"data_catalog_path": data_catalog_path,
			"record_export_path": record_export_path,
		}
	var asset_repo: RefCounted = database_service.call("make_asset_repository")
	var entity_repo: RefCounted = database_service.call("make_entity_repository")
	var asset_rows: Array = asset_repo.call("list_assets", 100000, "", "")
	var entity_rows: Array = entity_repo.call("list_entities", 100000, "")
	var variant_rows: Array = entity_repo.call("list_variants", 100000, "", "")

	var categories: Dictionary = {}
	var valid_asset_count := 0
	for row_any in asset_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var asset_id := String(row.get("asset_id", "")).strip_edges()
		var path := String(row.get("path", "")).strip_edges()
		if asset_id.is_empty() or path.is_empty():
			continue
		var category := _category_from_asset_type(String(row.get("asset_type", "")))
		if not categories.has(category):
			categories[category] = {}
		var bucket: Dictionary = categories[category]
		bucket[asset_id] = path
		categories[category] = bucket
		valid_asset_count += 1

	var records: Dictionary = {}
	var entity_ids := PackedStringArray()
	var variant_ids := PackedStringArray()
	for row_any in entity_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var record_id := String(row.get("entity_id", "")).strip_edges()
		if record_id.is_empty():
			continue
		records[record_id] = entity_repo.call("resolve_record", record_id)
		entity_ids.append(record_id)
	for row_any in variant_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var record_id := String(row.get("variant_id", "")).strip_edges()
		if record_id.is_empty():
			continue
		records[record_id] = entity_repo.call("resolve_record", record_id)
		variant_ids.append(record_id)
	entity_ids.sort()
	variant_ids.sort()

	var generated_at := Time.get_datetime_string_from_system(false, true)
	var catalog_payload := {
		"version": 1,
		"generated_at": generated_at,
		"source": "densetsu_authoring",
		"categories": categories,
	}
	var record_payload := {
		"version": 1,
		"generated_at": generated_at,
		"source": "densetsu_authoring",
		"entity_ids": entity_ids,
		"variant_ids": variant_ids,
		"records": records,
	}
	var catalog_ok := _write_json_resource(data_catalog_path, catalog_payload)
	var records_ok := _write_json_resource(record_export_path, record_payload)
	return {
		"ok": catalog_ok and records_ok,
		"error": "" if catalog_ok and records_ok else "Failed to write one or more runtime export files.",
		"data_catalog_path": data_catalog_path,
		"record_export_path": record_export_path,
		"asset_count": valid_asset_count,
		"entity_count": entity_ids.size(),
		"variant_count": variant_ids.size(),
		"category_count": categories.size(),
	}


func _write_json_resource(resource_path: String, payload: Dictionary) -> bool:
	var global_path := ProjectSettings.globalize_path(resource_path)
	var dir_path := global_path.get_base_dir()
	var mkdir_err := DirAccess.make_dir_recursive_absolute(dir_path)
	if mkdir_err != OK and mkdir_err != ERR_ALREADY_EXISTS:
		return false
	var file := FileAccess.open(global_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func _category_from_asset_type(asset_type: String) -> String:
	match asset_type.strip_edges().to_lower():
		"scene":
			return "scenes"
		"texture":
			return "textures"
		"shader":
			return "shaders"
		"script":
			return "scripts"
		"material":
			return "materials"
		"mesh":
			return "meshes"
		"audio":
			return "audio"
		"animation":
			return "animations"
		"resource":
			return "resources"
		_:
			return "files"
