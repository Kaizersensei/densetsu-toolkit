@tool
extends EditorPlugin

const DockScript = preload("res://addons/densetsu_material_tracker/material_tracker_dock.gd")

var _dock: Control


func _enter_tree() -> void:
	_dock = DockScript.new()
	_dock.name = "Material Tracker"
	if _dock.has_method("setup"):
		_dock.call("setup", get_editor_interface(), self)
	add_control_to_dock(DOCK_SLOT_RIGHT_BL, _dock)


func _exit_tree() -> void:
	if _dock != null:
		remove_control_from_docks(_dock)
		_dock.queue_free()
		_dock = null
