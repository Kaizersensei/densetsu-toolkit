@tool
extends RefCounted

var _database_service: RefCounted = null


func _init(database_service: RefCounted = null) -> void:
	_database_service = database_service


func count_assets() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "asset_registry"))


func list_assets(limit: int = 256, owner_domain_filter: String = "", asset_type_filter: String = "") -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var clauses := PackedStringArray()
	var bindings: Array = []
	var owner_domain := owner_domain_filter.strip_edges()
	var asset_type := asset_type_filter.strip_edges()
	if not owner_domain.is_empty():
		clauses.append("ar.owner_domain = ?")
		bindings.append(owner_domain)
	if not asset_type.is_empty():
		clauses.append("ar.asset_type = ?")
		bindings.append(asset_type)
	var sql := """
		SELECT
			ar.asset_id,
			ar.asset_type,
			ar.path,
			ar.import_status,
			ar.owner_domain,
			ar.license_status,
			ar.author,
			ar.notes,
			ar.checksum,
			ar.created_at,
			ar.updated_at,
			(SELECT COUNT(*) FROM entity_assets ea WHERE ea.asset_id = ar.asset_id) AS link_count
		FROM asset_registry ar
	""".strip_edges()
	if not clauses.is_empty():
		sql += "\nWHERE " + " AND ".join(clauses)
	sql += "\nORDER BY ar.owner_domain ASC, ar.asset_type ASC, ar.path ASC\nLIMIT ?;"
	bindings.append(safe_limit)
	return _database_service.call("fetch_rows_with_bindings", sql, bindings)


func get_asset(asset_id: String) -> Dictionary:
	if _database_service == null or asset_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			ar.asset_id,
			ar.asset_type,
			ar.path,
			ar.import_status,
			ar.owner_domain,
			ar.license_status,
			ar.author,
			ar.notes,
			ar.checksum,
			ar.created_at,
			ar.updated_at,
			(SELECT COUNT(*) FROM entity_assets ea WHERE ea.asset_id = ar.asset_id) AS link_count
		FROM asset_registry ar
		WHERE ar.asset_id = ?
		LIMIT 1;
		""".strip_edges(),
		[asset_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	var row: Dictionary = rows[0]
	row["links"] = list_asset_links(String(row.get("asset_id", "")))
	return row


func get_asset_by_path(path: String) -> Dictionary:
	if _database_service == null or path.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			ar.asset_id,
			ar.asset_type,
			ar.path,
			ar.import_status,
			ar.owner_domain,
			ar.license_status,
			ar.author,
			ar.notes,
			ar.checksum,
			ar.created_at,
			ar.updated_at,
			(SELECT COUNT(*) FROM entity_assets ea WHERE ea.asset_id = ar.asset_id) AS link_count
		FROM asset_registry ar
		WHERE ar.path = ?
		LIMIT 1;
		""".strip_edges(),
		[path.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func list_asset_links(asset_id: String) -> Array:
	if _database_service == null or asset_id.strip_edges().is_empty():
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	return _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			ea.entity_id,
			ea.asset_slot,
			ea.asset_id,
			ea.is_primary,
			ea.notes,
			e.domain,
			e.display_name
		FROM entity_assets ea
		LEFT JOIN entities e ON e.entity_id = ea.entity_id
		WHERE ea.asset_id = ?
		ORDER BY ea.entity_id ASC, ea.asset_slot ASC;
		""".strip_edges(),
		[asset_id.strip_edges()]
	)


func sync_asset_paths(
	paths: PackedStringArray,
	recursive_directories: bool = true,
	owner_domain_override: String = "",
	link_entity_id: String = "",
	link_asset_slot: String = "",
	mark_first_primary: bool = true
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "processed_count": 0, "linked_count": 0, "candidate_count": 0, "skipped_count": 0, "asset_ids": PackedStringArray()}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "processed_count": 0, "linked_count": 0, "candidate_count": 0, "skipped_count": 0, "asset_ids": PackedStringArray()}
	var entity_repo = _database_service.call("make_entity_repository")
	var normalized_entity_id := link_entity_id.strip_edges()
	var normalized_asset_slot := link_asset_slot.strip_edges()
	if not normalized_entity_id.is_empty() and entity_repo.call("get_entity", normalized_entity_id).is_empty():
		return {"ok": false, "error": "Entity not found for asset link: %s" % normalized_entity_id, "processed_count": 0, "linked_count": 0, "candidate_count": 0, "skipped_count": 0, "asset_ids": PackedStringArray()}
	var candidate_paths := _collect_candidate_paths(paths, recursive_directories)
	var processed_asset_ids := PackedStringArray()
	var processed_count := 0
	var skipped_count := 0
	var linked_count := 0
	var first_link_done := false
	var failures := PackedStringArray()
	for asset_path in candidate_paths:
		var normalized_path := asset_path.strip_edges()
		if normalized_path.is_empty():
			skipped_count += 1
			continue
		if not _is_supported_asset_path(normalized_path):
			skipped_count += 1
			continue
		var timestamp := str(Time.get_unix_time_from_system())
		var asset_type := _infer_asset_type(normalized_path)
		var owner_domain := owner_domain_override.strip_edges()
		if owner_domain.is_empty():
			owner_domain = _infer_owner_domain(normalized_path)
		var asset_id := _build_asset_id(normalized_path)
		if not bool(_database_service.call(
			"execute_with_bindings",
			"""
			INSERT INTO asset_registry(asset_id, asset_type, path, import_status, owner_domain, license_status, author, notes, checksum, created_at, updated_at)
			VALUES(?, ?, ?, ?, ?, '', '', '', '', ?, ?)
			ON CONFLICT(asset_id) DO UPDATE SET
				asset_type = excluded.asset_type,
				path = excluded.path,
				import_status = excluded.import_status,
				owner_domain = excluded.owner_domain,
				updated_at = excluded.updated_at;
			""".strip_edges(),
			[
				asset_id,
				asset_type,
				normalized_path,
				"valid" if _asset_path_exists(normalized_path) else "missing",
				owner_domain,
				timestamp,
				timestamp,
			]
		)):
			failures.append(normalized_path)
			continue
		processed_count += 1
		processed_asset_ids.append(asset_id)
		if not normalized_entity_id.is_empty() and not normalized_asset_slot.is_empty():
			var linked := bool(entity_repo.call(
				"link_entity_asset",
				normalized_entity_id,
				normalized_asset_slot,
				asset_id,
				mark_first_primary and not first_link_done
			))
			if linked:
				linked_count += 1
				first_link_done = true
	return {
		"ok": failures.is_empty(),
		"error": "" if failures.is_empty() else "Failed to register some asset paths.",
		"processed_count": processed_count,
		"linked_count": linked_count,
		"candidate_count": candidate_paths.size(),
		"skipped_count": skipped_count,
		"asset_ids": processed_asset_ids,
		"failed_paths": failures,
	}


func _collect_candidate_paths(paths: PackedStringArray, recursive_directories: bool) -> PackedStringArray:
	var output := PackedStringArray()
	var seen := {}
	for root_path in paths:
		_collect_candidate_path(root_path.strip_edges(), recursive_directories, output, seen)
	output.sort()
	return output


func _collect_candidate_path(path: String, recursive_directories: bool, output: PackedStringArray, seen: Dictionary) -> void:
	if path.is_empty() or seen.has(path):
		return
	seen[path] = true
	var global_path := ProjectSettings.globalize_path(path)
	if DirAccess.dir_exists_absolute(global_path):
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
				if recursive_directories:
					_collect_candidate_path(child_path, recursive_directories, output, seen)
			else:
				_collect_candidate_path(child_path, recursive_directories, output, seen)
			name = dir.get_next()
		dir.list_dir_end()
		return
	if not path.begins_with("res://"):
		return
	output.append(path)


func _is_supported_asset_path(path: String) -> bool:
	var lower_path := path.to_lower()
	if lower_path.ends_with(".import") or lower_path.ends_with(".uid"):
		return false
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)


func _infer_asset_type(path: String) -> String:
	if ResourceLoader.exists(path, "PackedScene"):
		return "scene"
	if ResourceLoader.exists(path, "Texture2D"):
		return "texture"
	if ResourceLoader.exists(path, "Shader"):
		return "shader"
	if ResourceLoader.exists(path, "Script"):
		return "script"
	if ResourceLoader.exists(path, "Material"):
		return "material"
	if ResourceLoader.exists(path, "Mesh"):
		return "mesh"
	if ResourceLoader.exists(path, "AudioStream"):
		return "audio"
	if ResourceLoader.exists(path, "Animation"):
		return "animation"
	var extension := path.get_extension().to_lower()
	if extension in ["png", "jpg", "jpeg", "webp", "bmp", "tga", "svg"]:
		return "texture"
	if extension in ["wav", "ogg", "mp3"]:
		return "audio"
	if extension in ["obj", "fbx", "glb", "gltf", "mesh"]:
		return "mesh"
	if extension in ["gdshader"]:
		return "shader"
	if extension in ["gd"]:
		return "script"
	if extension in ["tscn", "scn"]:
		return "scene"
	if extension in ["tres", "res"]:
		return "resource"
	return "file"


func _infer_owner_domain(path: String) -> String:
	var normalized := path.replace("\\", "/")
	var parts := normalized.trim_prefix("res://").split("/", false)
	if parts.is_empty():
		return "project"
	if parts.size() == 1:
		return String(parts[0]).to_lower()
	if String(parts[0]).to_lower() == "assets":
		return String(parts[1]).to_lower()
	return String(parts[0]).to_lower()


func _build_asset_id(path: String) -> String:
	return "asset_%s" % path.sha256_text().substr(0, 16)


func _asset_path_exists(path: String) -> bool:
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)
