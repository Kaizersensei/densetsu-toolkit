@tool
extends RefCounted

var _database_service: RefCounted = null


func _init(database_service: RefCounted = null) -> void:
	_database_service = database_service


func count_entities() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "entities"))


func count_assets() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "asset_registry"))


func count_variants() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "record_variants"))


func list_entities(limit: int = 32, domain_filter: String = "") -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var normalized_domain := domain_filter.strip_edges()
	if normalized_domain.is_empty():
		return _database_service.call(
			"fetch_rows_with_bindings",
			"""
			SELECT
				e.entity_id,
				e.domain,
				e.display_name,
				e.description,
				e.status,
				e.created_at,
				e.updated_at,
				(SELECT COUNT(*) FROM record_variants rv WHERE rv.base_record_id = e.entity_id) AS variant_count,
				(SELECT COUNT(*) FROM entity_assets ea WHERE ea.entity_id = e.entity_id) AS asset_count
			FROM entities e
			ORDER BY e.updated_at DESC, e.display_name ASC
			LIMIT ?;
			""".strip_edges(),
			[safe_limit]
		)
	return _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			e.entity_id,
			e.domain,
			e.display_name,
			e.description,
			e.status,
			e.created_at,
			e.updated_at,
			(SELECT COUNT(*) FROM record_variants rv WHERE rv.base_record_id = e.entity_id) AS variant_count,
			(SELECT COUNT(*) FROM entity_assets ea WHERE ea.entity_id = e.entity_id) AS asset_count
		FROM entities e
		WHERE e.domain = ?
		ORDER BY e.updated_at DESC, e.display_name ASC
		LIMIT ?;
		""".strip_edges(),
		[normalized_domain, safe_limit]
	)


func get_entity(entity_id: String) -> Dictionary:
	if _database_service == null or entity_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			e.entity_id,
			e.domain,
			e.display_name,
			e.description,
			e.status,
			e.created_at,
			e.updated_at,
			(SELECT COUNT(*) FROM record_variants rv WHERE rv.base_record_id = e.entity_id) AS variant_count,
			(SELECT COUNT(*) FROM entity_assets ea WHERE ea.entity_id = e.entity_id) AS asset_count
		FROM entities e
		WHERE e.entity_id = ?
		LIMIT 1;
		""".strip_edges(),
		[entity_id]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func list_entity_assets(entity_id: String) -> Array:
	if _database_service == null or entity_id.strip_edges().is_empty():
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
			ar.asset_type,
			ar.path,
			ar.import_status,
			ar.owner_domain
		FROM entity_assets ea
		INNER JOIN asset_registry ar ON ar.asset_id = ea.asset_id
		WHERE ea.entity_id = ?
		ORDER BY ea.asset_slot ASC, ar.path ASC;
		""".strip_edges(),
		[entity_id]
	)


func upsert_entity(entity_id: String, domain: String, display_name: String, description: String = "", status: String = "draft") -> bool:
	if _database_service == null or entity_id.is_empty():
		return false
	var timestamp := str(Time.get_unix_time_from_system())
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO entities(entity_id, domain, display_name, description, status, created_at, updated_at)
		VALUES(?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(entity_id) DO UPDATE SET
			domain = excluded.domain,
			display_name = excluded.display_name,
			description = excluded.description,
			status = excluded.status,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[entity_id, domain, display_name, description, status, timestamp, timestamp]
	))


func upsert_asset(asset_id: String, asset_type: String, path: String, owner_domain: String, import_status: String = "valid") -> bool:
	if _database_service == null or asset_id.is_empty() or path.is_empty():
		return false
	var timestamp := str(Time.get_unix_time_from_system())
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO asset_registry(asset_id, asset_type, path, import_status, owner_domain, created_at, updated_at)
		VALUES(?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(asset_id) DO UPDATE SET
			asset_type = excluded.asset_type,
			path = excluded.path,
			import_status = excluded.import_status,
			owner_domain = excluded.owner_domain,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[asset_id, asset_type, path, import_status, owner_domain, timestamp, timestamp]
	))


func link_entity_asset(entity_id: String, asset_slot: String, asset_id: String, is_primary: bool = false) -> bool:
	if _database_service == null or entity_id.is_empty() or asset_slot.is_empty() or asset_id.is_empty():
		return false
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO entity_assets(entity_id, asset_slot, asset_id, is_primary, notes)
		VALUES(?, ?, ?, ?, '')
		ON CONFLICT(entity_id, asset_slot, asset_id) DO UPDATE SET
			is_primary = excluded.is_primary;
		""".strip_edges(),
		[entity_id, asset_slot, asset_id, 1 if is_primary else 0]
	))


func list_variants(limit: int = 32, domain_filter: String = "", base_record_id: String = "") -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var normalized_domain := domain_filter.strip_edges()
	var normalized_base := base_record_id.strip_edges()
	var sql := """
		SELECT
			rv.variant_id,
			rv.base_record_id,
			rv.domain,
			rv.variant_key,
			rv.display_name,
			rv.status,
			rv.priority,
			rv.created_at,
			rv.updated_at,
			e.display_name AS base_display_name,
			(SELECT COUNT(*) FROM record_variant_overrides ro WHERE ro.variant_id = rv.variant_id) AS override_count
		FROM record_variants rv
		LEFT JOIN entities e ON e.entity_id = rv.base_record_id
	""".strip_edges()
	var bindings: Array = []
	var clauses := PackedStringArray()
	if not normalized_domain.is_empty():
		clauses.append("rv.domain = ?")
		bindings.append(normalized_domain)
	if not normalized_base.is_empty():
		clauses.append("rv.base_record_id = ?")
		bindings.append(normalized_base)
	if not clauses.is_empty():
		sql += "\nWHERE " + " AND ".join(clauses)
	sql += "\nORDER BY rv.updated_at DESC, rv.display_name ASC\nLIMIT ?;"
	bindings.append(safe_limit)
	return _database_service.call("fetch_rows_with_bindings", sql, bindings)


func get_variant(variant_id: String) -> Dictionary:
	if _database_service == null or variant_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			rv.variant_id,
			rv.base_record_id,
			rv.domain,
			rv.variant_key,
			rv.display_name,
			rv.status,
			rv.priority,
			rv.created_at,
			rv.updated_at,
			e.display_name AS base_display_name,
			(SELECT COUNT(*) FROM record_variant_overrides ro WHERE ro.variant_id = rv.variant_id) AS override_count
		FROM record_variants rv
		LEFT JOIN entities e ON e.entity_id = rv.base_record_id
		WHERE rv.variant_id = ?
		LIMIT 1;
		""".strip_edges(),
		[variant_id]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_variant(base_record_id: String, variant_key: String, display_name: String, status: String = "draft", priority: int = 0) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "variant_id": ""}
	var normalized_base := base_record_id.strip_edges()
	var normalized_key := variant_key.strip_edges()
	if normalized_base.is_empty() or normalized_key.is_empty():
		return {"ok": false, "error": "Base record and variant key are required.", "variant_id": ""}
	var base_row := get_entity(normalized_base)
	if base_row.is_empty():
		return {"ok": false, "error": "Base record not found: %s" % normalized_base, "variant_id": ""}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "variant_id": ""}
	var variant_id := _build_variant_id(normalized_base, normalized_key)
	var timestamp := str(Time.get_unix_time_from_system())
	var success := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO record_variants(variant_id, base_record_id, domain, variant_key, display_name, status, priority, created_at, updated_at)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(variant_id) DO UPDATE SET
			base_record_id = excluded.base_record_id,
			domain = excluded.domain,
			variant_key = excluded.variant_key,
			display_name = excluded.display_name,
			status = excluded.status,
			priority = excluded.priority,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			variant_id,
			normalized_base,
			String(base_row.get("domain", "")),
			normalized_key,
			display_name.strip_edges(),
			status.strip_edges(),
			priority,
			timestamp,
			timestamp,
		]
	))
	return {
		"ok": success,
		"error": "" if success else String(_database_service.call("get_last_error")),
		"variant_id": variant_id,
	}


func list_variant_overrides(variant_id: String) -> Array:
	if _database_service == null or variant_id.strip_edges().is_empty():
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	return _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			override_id,
			variant_id,
			field_path,
			value_type,
			value_text,
			value_number,
			value_bool,
			value_json,
			asset_ref_id,
			target_record_id
		FROM record_variant_overrides
		WHERE variant_id = ?
		ORDER BY field_path ASC;
		""".strip_edges(),
		[variant_id]
	)


func upsert_variant_override(variant_id: String, field_path: String, value: Variant, asset_ref_id: String = "", target_record_id: String = "") -> bool:
	if _database_service == null or variant_id.strip_edges().is_empty() or field_path.strip_edges().is_empty():
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	var serialized := _serialize_override_value(value)
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO record_variant_overrides(
			override_id,
			variant_id,
			field_path,
			value_type,
			value_text,
			value_number,
			value_bool,
			value_json,
			asset_ref_id,
			target_record_id
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(override_id) DO UPDATE SET
			field_path = excluded.field_path,
			value_type = excluded.value_type,
			value_text = excluded.value_text,
			value_number = excluded.value_number,
			value_bool = excluded.value_bool,
			value_json = excluded.value_json,
			asset_ref_id = excluded.asset_ref_id,
			target_record_id = excluded.target_record_id;
		""".strip_edges(),
		[
			_build_override_id(variant_id, field_path),
			variant_id.strip_edges(),
			field_path.strip_edges(),
			String(serialized.get("value_type", "text")),
			String(serialized.get("value_text", "")),
			serialized.get("value_number", null),
			serialized.get("value_bool", null),
			String(serialized.get("value_json", "")),
			asset_ref_id.strip_edges(),
			target_record_id.strip_edges(),
		]
	))


func clear_variant_override(variant_id: String, field_path: String) -> bool:
	if _database_service == null or variant_id.strip_edges().is_empty() or field_path.strip_edges().is_empty():
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	return bool(_database_service.call(
		"execute_with_bindings",
		"DELETE FROM record_variant_overrides WHERE override_id = ?;",
		[_build_override_id(variant_id, field_path)]
	))


func resolve_record(record_id: String) -> Dictionary:
	var normalized_id := record_id.strip_edges()
	if normalized_id.is_empty():
		return {"ok": false, "error": "Record id is required.", "record_kind": "", "resolved": {}, "base": {}, "variant": {}, "overrides": [], "assets": []}
	var base_row := get_entity(normalized_id)
	if not base_row.is_empty():
		return {
			"ok": true,
			"error": "",
			"record_kind": "entity",
			"resolved": base_row.duplicate(true),
			"base": base_row.duplicate(true),
			"variant": {},
			"overrides": [],
			"assets": list_entity_assets(normalized_id),
		}
	var variant_row := get_variant(normalized_id)
	if variant_row.is_empty():
		return {"ok": false, "error": "Record not found: %s" % normalized_id, "record_kind": "", "resolved": {}, "base": {}, "variant": {}, "overrides": [], "assets": []}
	var base_record := get_entity(String(variant_row.get("base_record_id", "")))
	if base_record.is_empty():
		return {"ok": false, "error": "Variant base record is missing: %s" % String(variant_row.get("base_record_id", "")), "record_kind": "variant", "resolved": {}, "base": {}, "variant": variant_row.duplicate(true), "overrides": [], "assets": []}
	var resolved := base_record.duplicate(true)
	resolved["entity_id"] = String(variant_row.get("variant_id", ""))
	resolved["base_record_id"] = String(variant_row.get("base_record_id", ""))
	resolved["variant_key"] = String(variant_row.get("variant_key", ""))
	resolved["display_name"] = String(variant_row.get("display_name", base_record.get("display_name", "")))
	resolved["status"] = String(variant_row.get("status", base_record.get("status", "")))
	resolved["priority"] = int(variant_row.get("priority", 0))
	var overrides := list_variant_overrides(normalized_id)
	for row_any in overrides:
		if row_any is Dictionary:
			var row := row_any as Dictionary
			_assign_field_path(resolved, String(row.get("field_path", "")), _coerce_override_value(row))
	return {
		"ok": true,
		"error": "",
		"record_kind": "variant",
		"resolved": resolved,
		"base": base_record.duplicate(true),
		"variant": variant_row.duplicate(true),
		"overrides": overrides,
		"assets": list_entity_assets(String(variant_row.get("base_record_id", ""))),
	}


func _build_variant_id(base_record_id: String, variant_key: String) -> String:
	return "%s::variant::%s" % [base_record_id.strip_edges(), variant_key.strip_edges()]


func _build_override_id(variant_id: String, field_path: String) -> String:
	return "%s::override::%s" % [variant_id.strip_edges(), field_path.strip_edges()]


func _serialize_override_value(value: Variant) -> Dictionary:
	var output := {
		"value_type": "text",
		"value_text": "",
		"value_number": null,
		"value_bool": null,
		"value_json": "",
	}
	match typeof(value):
		TYPE_BOOL:
			output["value_type"] = "bool"
			output["value_bool"] = 1 if bool(value) else 0
		TYPE_INT, TYPE_FLOAT:
			output["value_type"] = "number"
			output["value_number"] = float(value)
		TYPE_ARRAY, TYPE_DICTIONARY:
			output["value_type"] = "json"
			output["value_json"] = JSON.stringify(value)
		TYPE_NIL:
			output["value_type"] = "text"
			output["value_text"] = ""
		_:
			output["value_type"] = "text"
			output["value_text"] = str(value)
	return output


func _coerce_override_value(row: Dictionary) -> Variant:
	var value_type := String(row.get("value_type", "text"))
	match value_type:
		"bool":
			return bool(int(row.get("value_bool", 0)))
		"number":
			return row.get("value_number", 0.0)
		"json":
			var json_text := String(row.get("value_json", ""))
			var parsed: Variant = JSON.parse_string(json_text)
			return parsed if parsed != null else json_text
		_:
			return String(row.get("value_text", ""))


func _assign_field_path(target: Dictionary, field_path: String, value: Variant) -> void:
	var normalized_path := field_path.strip_edges()
	if normalized_path.is_empty():
		return
	var parts := normalized_path.split(".")
	var cursor: Dictionary = target
	for index in range(parts.size()):
		var key := String(parts[index]).strip_edges()
		if key.is_empty():
			return
		if index == parts.size() - 1:
			cursor[key] = value
			return
		var next_value: Variant = cursor.get(key, {})
		if not (next_value is Dictionary):
			next_value = {}
		var nested := (next_value as Dictionary).duplicate(true)
		cursor[key] = nested
		cursor = nested
