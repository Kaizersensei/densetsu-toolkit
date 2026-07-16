@tool
extends RefCounted

var _database_service: RefCounted = null


func _init(database_service: RefCounted = null) -> void:
	_database_service = database_service


func count_scene_bindings() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "scene_bindings"))


func list_scene_bindings(limit: int = 256, scene_path: String = "", binding_kind: String = "") -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var clauses := PackedStringArray()
	var bindings: Array = []
	var normalized_scene_path := scene_path.strip_edges()
	var normalized_kind := binding_kind.strip_edges()
	if not normalized_scene_path.is_empty():
		clauses.append("scene_path = ?")
		bindings.append(normalized_scene_path)
	if not normalized_kind.is_empty():
		clauses.append("binding_kind = ?")
		bindings.append(normalized_kind)
	var sql := """
		SELECT
			binding_id,
			scene_path,
			node_path,
			binding_kind,
			binding_key,
			property_path,
			source_record_id,
			source_asset_id,
			resource_path,
			status,
			notes,
			created_at,
			updated_at
		FROM scene_bindings
	""".strip_edges()
	if not clauses.is_empty():
		sql += "\nWHERE " + " AND ".join(clauses)
	sql += "\nORDER BY scene_path ASC, node_path ASC, binding_kind ASC, binding_key ASC\nLIMIT ?;"
	bindings.append(safe_limit)
	return _database_service.call("fetch_rows_with_bindings", sql, bindings)


func list_scene_bindings_for_scene(scene_path: String) -> Array:
	return list_scene_bindings(4096, scene_path, "")


func get_scene_binding(scene_path: String, node_path: String, binding_kind: String, binding_key: String) -> Dictionary:
	if _database_service == null:
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var binding_id := _build_binding_id(scene_path, node_path, binding_kind, binding_key)
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			binding_id,
			scene_path,
			node_path,
			binding_kind,
			binding_key,
			property_path,
			source_record_id,
			source_asset_id,
			resource_path,
			status,
			notes,
			created_at,
			updated_at
		FROM scene_bindings
		WHERE binding_id = ?
		LIMIT 1;
		""".strip_edges(),
		[binding_id]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_scene_binding(
	scene_path: String,
	node_path: String,
	binding_kind: String,
	binding_key: String,
	property_path: String,
	source_record_id: String = "",
	source_asset_id: String = "",
	resource_path: String = "",
	status: String = "active",
	notes: String = ""
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "binding_id": ""}
	var normalized_scene_path := scene_path.strip_edges()
	var normalized_node_path := node_path.strip_edges()
	var normalized_kind := binding_kind.strip_edges()
	var normalized_key := binding_key.strip_edges()
	var normalized_property := property_path.strip_edges()
	if normalized_scene_path.is_empty() or normalized_node_path.is_empty() or normalized_kind.is_empty() or normalized_key.is_empty():
		return {"ok": false, "error": "Scene path, node path, binding kind, and binding key are required.", "binding_id": ""}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "binding_id": ""}
	var timestamp := str(Time.get_unix_time_from_system())
	var binding_id := _build_binding_id(normalized_scene_path, normalized_node_path, normalized_kind, normalized_key)
	var ok := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO scene_bindings(
			binding_id,
			scene_path,
			node_path,
			binding_kind,
			binding_key,
			property_path,
			source_record_id,
			source_asset_id,
			resource_path,
			status,
			notes,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(binding_id) DO UPDATE SET
			scene_path = excluded.scene_path,
			node_path = excluded.node_path,
			binding_kind = excluded.binding_kind,
			binding_key = excluded.binding_key,
			property_path = excluded.property_path,
			source_record_id = excluded.source_record_id,
			source_asset_id = excluded.source_asset_id,
			resource_path = excluded.resource_path,
			status = excluded.status,
			notes = excluded.notes,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			binding_id,
			normalized_scene_path,
			normalized_node_path,
			normalized_kind,
			normalized_key,
			normalized_property,
			source_record_id.strip_edges(),
			source_asset_id.strip_edges(),
			resource_path.strip_edges(),
			status.strip_edges(),
			notes,
			timestamp,
			timestamp,
		]
	))
	return {
		"ok": ok,
		"error": "" if ok else String(_database_service.call("get_last_error")),
		"binding_id": binding_id,
	}


func clear_scene_binding(scene_path: String, node_path: String, binding_kind: String, binding_key: String) -> bool:
	if _database_service == null:
		return false
	var binding_id := _build_binding_id(scene_path, node_path, binding_kind, binding_key)
	if binding_id.is_empty():
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	return bool(_database_service.call(
		"execute_with_bindings",
		"DELETE FROM scene_bindings WHERE binding_id = ?;",
		[binding_id]
	))


func apply_bindings_to_scene(scene_root: Node) -> Dictionary:
	var report := {
		"ok": false,
		"error": "",
		"scene_path": "",
		"binding_count": 0,
		"applied_count": 0,
		"skipped_count": 0,
		"missing_node_paths": PackedStringArray(),
		"missing_resource_paths": PackedStringArray(),
		"invalid_bindings": PackedStringArray(),
	}
	if _database_service == null:
		report.error = "Database service unavailable."
		return report
	if scene_root == null:
		report.ok = true
		return report
	var scene_path := String(scene_root.scene_file_path).strip_edges()
	report.scene_path = scene_path
	if scene_path.is_empty():
		report.ok = true
		return report
	var schema_report: Dictionary = _database_service.call("ensure_schema")
	if not bool(schema_report.get("ok", false)):
		report.error = String(schema_report.get("error", "Schema initialization failed."))
		return report
	var rows := list_scene_bindings_for_scene(scene_path)
	report.binding_count = rows.size()
	var resource_cache: Dictionary = {}
	for row_any in rows:
		if not (row_any is Dictionary):
			report.skipped_count += 1
			continue
		var row := row_any as Dictionary
		var node_path_text := String(row.get("node_path", "")).strip_edges()
		var binding_kind := String(row.get("binding_kind", "")).strip_edges()
		var property_path := String(row.get("property_path", "")).strip_edges()
		var resource_path := String(row.get("resource_path", "")).strip_edges()
		if node_path_text.begins_with("/"):
			var invalid_paths: PackedStringArray = report.get("invalid_bindings", PackedStringArray())
			var invalid_label := "%s -> absolute node path" % node_path_text
			if not invalid_paths.has(invalid_label):
				invalid_paths.append(invalid_label)
				report.invalid_bindings = invalid_paths
			report.skipped_count += 1
			continue
		var target := _resolve_relative_node(scene_root, node_path_text)
		if target == null:
			var missing_nodes: PackedStringArray = report.get("missing_node_paths", PackedStringArray())
			if not missing_nodes.has(node_path_text):
				missing_nodes.append(node_path_text)
				report.missing_node_paths = missing_nodes
			report.skipped_count += 1
			continue
		var resource: Variant = null
		if not resource_path.is_empty():
			if not resource_cache.has(resource_path):
				resource_cache[resource_path] = load(resource_path)
			resource = resource_cache.get(resource_path)
			if resource == null:
				var missing_paths: PackedStringArray = report.get("missing_resource_paths", PackedStringArray())
				if not missing_paths.has(resource_path):
					missing_paths.append(resource_path)
					report.missing_resource_paths = missing_paths
				report.skipped_count += 1
				continue
		var applied := false
		match binding_kind:
			"material_override":
				if target is GeometryInstance3D and resource is Material:
					(target as GeometryInstance3D).material_override = resource as Material
					applied = true
			"property_ref":
				if property_path.is_empty():
					applied = false
				elif resource == null:
					target.set(property_path, null)
					applied = true
				else:
					target.set(property_path, resource)
					applied = true
			_:
				applied = false
		if applied:
			report.applied_count += 1
		else:
			var invalid: PackedStringArray = report.get("invalid_bindings", PackedStringArray())
			var label := "%s -> %s [%s]" % [node_path_text, binding_kind, property_path]
			if not invalid.has(label):
				invalid.append(label)
				report.invalid_bindings = invalid
			report.skipped_count += 1
	report.ok = true
	return report


func _resolve_relative_node(scene_root: Node, node_path_text: String) -> Node:
	if scene_root == null:
		return null
	var normalized := node_path_text.strip_edges()
	if normalized.is_empty() or normalized == ".":
		return scene_root
	if normalized.begins_with("/"):
		return null
	var current: Node = scene_root
	for segment in normalized.split("/", false):
		if segment.is_empty() or segment == ".":
			continue
		current = current.get_node_or_null(NodePath(segment))
		if current == null:
			return null
	return current


func _build_binding_id(scene_path: String, node_path: String, binding_kind: String, binding_key: String) -> String:
	var normalized_scene_path := scene_path.strip_edges()
	var normalized_node_path := node_path.strip_edges()
	var normalized_kind := binding_kind.strip_edges()
	var normalized_key := binding_key.strip_edges()
	if normalized_scene_path.is_empty() or normalized_node_path.is_empty() or normalized_kind.is_empty() or normalized_key.is_empty():
		return ""
	return "%s::%s::%s::%s" % [normalized_scene_path, normalized_node_path, normalized_kind, normalized_key]
