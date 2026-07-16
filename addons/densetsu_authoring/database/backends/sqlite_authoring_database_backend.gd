@tool
extends "res://addons/densetsu_authoring/database/backends/authoring_database_backend.gd"

const SQLITE_ADDON_PLUGIN_PATH := "res://addons/godot-sqlite/plugin.cfg"
const SQLITE_EXTENSION_PATH := "res://addons/godot-sqlite/gdsqlite.gdextension"

var _sqlite: Object = null
var _last_error: String = ""


func get_backend_name() -> String:
	return "godot-sqlite"


func is_available() -> bool:
	return FileAccess.file_exists(SQLITE_ADDON_PLUGIN_PATH) and FileAccess.file_exists(SQLITE_EXTENSION_PATH) and ClassDB.class_exists("SQLite")


func open_database(path: String, read_only: bool = false) -> bool:
	close_database()
	if not is_available():
		_last_error = "godot-sqlite is not installed or did not register the SQLite class."
		return false
	var sqlite_any: Variant = ClassDB.instantiate("SQLite")
	if sqlite_any == null:
		_last_error = "Failed to instantiate SQLite backend."
		return false
	_sqlite = sqlite_any
	_sqlite.set("path", path)
	_sqlite.set("verbosity_level", 0)
	_sqlite.set("foreign_keys", true)
	_sqlite.set("read_only", read_only)
	var success := bool(_sqlite.call("open_db"))
	if not success:
		_last_error = _read_error_message()
		close_database()
		return false
	_last_error = ""
	return true


func close_database() -> void:
	if _sqlite != null and _sqlite.has_method("close_db"):
		_sqlite.call("close_db")
	_sqlite = null


func query(sql: String) -> bool:
	if _sqlite == null:
		_last_error = "SQLite connection is not open."
		return false
	var success := bool(_sqlite.call("query", sql))
	if not success:
		_last_error = _read_error_message()
	return success


func query_with_bindings(sql: String, bindings: Array) -> bool:
	if _sqlite == null:
		_last_error = "SQLite connection is not open."
		return false
	var success := bool(_sqlite.call("query_with_bindings", sql, bindings))
	if not success:
		_last_error = _read_error_message()
	return success


func get_query_result() -> Array:
	if _sqlite == null:
		return []
	var rows_any: Variant = _sqlite.get("query_result")
	return rows_any if rows_any is Array else []


func get_last_error() -> String:
	return _last_error


func get_last_insert_rowid() -> int:
	if _sqlite == null:
		return 0
	return int(_sqlite.get("last_insert_rowid"))


func _read_error_message() -> String:
	if _sqlite == null:
		return "SQLite connection is not open."
	return String(_sqlite.get("error_message"))
