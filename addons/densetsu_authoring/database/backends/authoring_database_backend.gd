@tool
extends RefCounted


func get_backend_name() -> String:
	return "Unavailable"


func is_available() -> bool:
	return false


func open_database(_path: String, _read_only: bool = false) -> bool:
	return false


func close_database() -> void:
	pass


func query(_sql: String) -> bool:
	return false


func query_with_bindings(_sql: String, _bindings: Array) -> bool:
	return false


func get_query_result() -> Array:
	return []


func get_last_error() -> String:
	return "No database backend available."


func get_last_insert_rowid() -> int:
	return 0
