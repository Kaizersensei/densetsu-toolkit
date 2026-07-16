@tool
extends RefCounted

const SQLiteBackendScript := preload("res://addons/densetsu_authoring/database/backends/sqlite_authoring_database_backend.gd")
const MigrationRunnerScript := preload("res://addons/densetsu_authoring/database/migration_runner.gd")
const AssetRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/asset_repository.gd")
const BiomeRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/biome_repository.gd")
const EntityRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/entity_repository.gd")
const MaterialProfileRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/material_profile_repository.gd")
const SceneBindingRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/scene_binding_repository.gd")

const DEFAULT_DATABASE_PATH := "res://data/authoring/densetsu_authoring.db"

var database_path: String = DEFAULT_DATABASE_PATH
var read_only: bool = false

var _backend: RefCounted = SQLiteBackendScript.new()
var _migration_runner: RefCounted = MigrationRunnerScript.new()
var _connected: bool = false
var _last_error: String = ""
var _last_migration_report: Dictionary = {}


func get_backend_name() -> String:
	return _backend.call("get_backend_name") if _backend != null and _backend.has_method("get_backend_name") else "Unknown"


func is_backend_available() -> bool:
	return _backend != null and _backend.has_method("is_available") and bool(_backend.call("is_available"))


func get_last_error() -> String:
	if not _last_error.is_empty():
		return _last_error
	if _backend != null and _backend.has_method("get_last_error"):
		return String(_backend.call("get_last_error"))
	return ""


func get_last_migration_report() -> Dictionary:
	return _last_migration_report.duplicate(true)


func database_file_exists() -> bool:
	return FileAccess.file_exists(database_path)


func ensure_connected() -> bool:
	if _connected:
		return true
	if not is_backend_available():
		_last_error = "godot-sqlite backend is not installed in res://addons/godot-sqlite."
		return false
	if not read_only and not _ensure_parent_directory():
		return false
	if not _backend.call("open_database", database_path, read_only):
		_connected = false
		_last_error = get_last_error()
		return false
	_connected = true
	_last_error = ""
	return true


func close_connection() -> void:
	if _backend != null and _backend.has_method("close_database"):
		_backend.call("close_database")
	_connected = false


func refresh_status() -> Dictionary:
	return {
		"backend_name": get_backend_name(),
		"backend_available": is_backend_available(),
		"database_path": database_path,
		"database_exists": database_file_exists(),
		"connected": _connected,
		"schema_ready": _connected and _table_exists("schema_migrations"),
		"last_error": get_last_error(),
		"last_migration_report": get_last_migration_report(),
	}


func ensure_schema() -> Dictionary:
	if not ensure_connected():
		_last_migration_report = {
			"ok": false,
			"error": get_last_error(),
			"applied_versions": PackedStringArray(),
		}
		return get_last_migration_report()
	_last_migration_report = _migration_runner.call("ensure_schema", self)
	if not bool(_last_migration_report.get("ok", false)):
		_last_error = String(_last_migration_report.get("error", "Unknown schema error."))
	else:
		_last_error = ""
	return get_last_migration_report()


func execute(sql: String) -> bool:
	if not ensure_connected():
		return false
	var success := bool(_backend.call("query", sql))
	if not success:
		_last_error = get_last_error()
	return success


func execute_with_bindings(sql: String, bindings: Array) -> bool:
	if not ensure_connected():
		return false
	var success := bool(_backend.call("query_with_bindings", sql, bindings))
	if not success:
		_last_error = get_last_error()
	return success


func fetch_rows(sql: String) -> Array:
	if not execute(sql):
		return []
	return _coerce_rows(_backend.call("get_query_result"))


func fetch_rows_with_bindings(sql: String, bindings: Array) -> Array:
	if not execute_with_bindings(sql, bindings):
		return []
	return _coerce_rows(_backend.call("get_query_result"))


func count_rows(table_name: String) -> int:
	var safe_name := table_name.strip_edges()
	if safe_name.is_empty():
		return 0
	var rows := fetch_rows("SELECT COUNT(*) AS row_count FROM %s;" % safe_name)
	if rows.is_empty():
		return 0
	return int(rows[0].get("row_count", 0))


func make_biome_repository() -> RefCounted:
	return BiomeRepositoryScript.new(self)


func make_asset_repository() -> RefCounted:
	return AssetRepositoryScript.new(self)


func make_entity_repository() -> RefCounted:
	return EntityRepositoryScript.new(self)


func make_material_profile_repository() -> RefCounted:
	return MaterialProfileRepositoryScript.new(self)


func make_scene_binding_repository() -> RefCounted:
	return SceneBindingRepositoryScript.new(self)


func _ensure_parent_directory() -> bool:
	var global_path := ProjectSettings.globalize_path(database_path)
	var parent_dir := global_path.get_base_dir()
	var err := DirAccess.make_dir_recursive_absolute(parent_dir)
	if err != OK and err != ERR_ALREADY_EXISTS:
		_last_error = "Failed to create authoring database directory: %s (err=%d)" % [parent_dir, err]
		return false
	return true


func _table_exists(table_name: String) -> bool:
	if not _connected:
		return false
	var rows := fetch_rows_with_bindings(
		"SELECT name FROM sqlite_master WHERE type = 'table' AND name = ? LIMIT 1;",
		[table_name]
	)
	return not rows.is_empty()


func _coerce_rows(rows_any: Variant) -> Array:
	var output: Array = []
	if rows_any is Array:
		for row_any in rows_any:
			if row_any is Dictionary:
				output.append((row_any as Dictionary).duplicate(true))
	return output
