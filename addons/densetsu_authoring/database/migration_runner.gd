@tool
extends RefCounted

const MIGRATIONS_DIR := "res://addons/densetsu_authoring/database/migrations"


func ensure_schema(database_service: RefCounted) -> Dictionary:
	if database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "applied_versions": PackedStringArray()}
	if not database_service.call("execute", "CREATE TABLE IF NOT EXISTS schema_migrations (version TEXT PRIMARY KEY, applied_at TEXT NOT NULL);"):
		return {"ok": false, "error": String(database_service.call("get_last_error")), "applied_versions": PackedStringArray()}

	var existing_rows: Array = database_service.call("fetch_rows", "SELECT version FROM schema_migrations ORDER BY version ASC;")
	var existing_versions := {}
	for row in existing_rows:
		if row is Dictionary:
			existing_versions[String((row as Dictionary).get("version", ""))] = true

	var dir := DirAccess.open(MIGRATIONS_DIR)
	if dir == null:
		return {"ok": false, "error": "Migration directory is missing: %s" % MIGRATIONS_DIR, "applied_versions": PackedStringArray()}

	var files := PackedStringArray()
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if not dir.current_is_dir() and name.ends_with(".sql"):
			files.append(name)
		name = dir.get_next()
	dir.list_dir_end()
	files.sort()

	var applied_versions := PackedStringArray()
	for file_name in files:
		var version := file_name.trim_suffix(".sql")
		if existing_versions.has(version):
			continue
		var file_path := "%s/%s" % [MIGRATIONS_DIR, file_name]
		var sql := FileAccess.get_file_as_string(file_path)
		if sql.strip_edges().is_empty():
			return {"ok": false, "error": "Migration file is empty: %s" % file_path, "applied_versions": applied_versions}
		var migration_report := _execute_migration_sql(database_service, sql)
		if not bool(migration_report.get("ok", false)):
			return {"ok": false, "error": String(migration_report.get("error", "")), "applied_versions": applied_versions}
		if not database_service.call(
			"execute_with_bindings",
			"INSERT INTO schema_migrations(version, applied_at) VALUES(?, ?);",
			[version, str(Time.get_unix_time_from_system())]
		):
			return {"ok": false, "error": String(database_service.call("get_last_error")), "applied_versions": applied_versions}
		applied_versions.append(version)

	return {"ok": true, "error": "", "applied_versions": applied_versions}


func _execute_migration_sql(database_service: RefCounted, sql: String) -> Dictionary:
	for statement in _split_sql_statements(sql):
		if statement.strip_edges().is_empty():
			continue
		if _should_skip_add_column_statement(database_service, statement):
			continue
		if database_service.call("execute", statement):
			continue
		var error_text := String(database_service.call("get_last_error"))
		if _is_recoverable_duplicate_column(statement, error_text):
			continue
		return {"ok": false, "error": error_text}
	return {"ok": true, "error": ""}


func _is_recoverable_duplicate_column(statement: String, error_text: String) -> bool:
	var normalized_statement := statement.strip_edges().to_lower()
	var normalized_error := error_text.strip_edges().to_lower()
	var is_add_column := normalized_statement.begins_with("alter table") and normalized_statement.find(" add column ") != -1
	return is_add_column and normalized_error.find("duplicate column name") != -1


func _should_skip_add_column_statement(database_service: RefCounted, statement: String) -> bool:
	var parts := _extract_alter_table_add_column_parts(statement)
	if parts.is_empty():
		return false
	return _table_has_column(database_service, String(parts.get("table", "")), String(parts.get("column", "")))


func _extract_alter_table_add_column_parts(statement: String) -> Dictionary:
	var normalized := statement.strip_edges().replace("\r", " ").replace("\n", " ").replace("\t", " ")
	while normalized.find("  ") != -1:
		normalized = normalized.replace("  ", " ")
	var lowered := normalized.to_lower()
	if not lowered.begins_with("alter table "):
		return {}
	var pieces := lowered.split(" ", false)
	if pieces.size() < 5:
		return {}
	var add_index := pieces.find("add")
	if add_index < 0 or add_index + 2 >= pieces.size() or pieces[add_index + 1] != "column":
		return {}
	var table_name := String(pieces[2]).strip_edges().trim_prefix("\"").trim_suffix("\"")
	var column_name := String(pieces[add_index + 2]).strip_edges().trim_prefix("\"").trim_suffix("\"")
	if table_name.is_empty() or column_name.is_empty():
		return {}
	return {"table": table_name, "column": column_name}


func _table_has_column(database_service: RefCounted, table_name: String, column_name: String) -> bool:
	var normalized_table := table_name.strip_edges()
	var normalized_column := column_name.strip_edges().to_lower()
	if normalized_table.is_empty() or normalized_column.is_empty():
		return false
	var rows: Array = database_service.call("fetch_rows", "PRAGMA table_info(%s);" % normalized_table)
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		if String((row_any as Dictionary).get("name", "")).strip_edges().to_lower() == normalized_column:
			return true
	return false


func _split_sql_statements(sql: String) -> PackedStringArray:
	var statements := PackedStringArray()
	var current := ""
	var in_single_quote := false
	var index := 0
	while index < sql.length():
		var character := sql.substr(index, 1)
		if character == "'":
			current += character
			if in_single_quote and index + 1 < sql.length() and sql.substr(index + 1, 1) == "'":
				current += sql.substr(index + 1, 1)
				index += 2
				continue
			in_single_quote = not in_single_quote
		elif character == ";" and not in_single_quote:
			var statement := current.strip_edges()
			if not statement.is_empty():
				statements.append(statement)
			current = ""
		else:
			current += character
		index += 1
	var tail := current.strip_edges()
	if not tail.is_empty():
		statements.append(tail)
	return statements
