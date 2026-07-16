@tool
extends VBoxContainer

const MaterialIndexServiceScript := preload("res://addons/densetsu_material_tracker/material_index_service.gd")
const EXTERNAL_MESH_REPLACE_TOOLTIP := "When disabled, mesh surface materials on external mesh resources are indexed but not mutated."

var _editor_interface: EditorInterface
var _plugin: EditorPlugin
var _material_index_service: RefCounted = MaterialIndexServiceScript.new()
var _scene_root: Node
var _scene_root_id: int = 0
var _entries: Array = []
var _selected_entry: Dictionary = {}
var _status_label: Label
var _filter_edit: LineEdit
var _tree: Tree
var _refresh_button: Button
var _edit_button: Button
var _select_node_button: Button
var _replace_button: Button
var _auto_refresh_button: CheckBox
var _allow_external_mesh_mutation_button: CheckBox
var _show_builtin_only_button: CheckBox
var _show_external_only_button: CheckBox
var _replace_dialog: FileDialog
var _poll_timer: float = 0.0


func setup(editor_interface: EditorInterface, plugin: EditorPlugin) -> void:
	_editor_interface = editor_interface
	_plugin = plugin
	_build_ui()
	set_process(true)
	_refresh_index()


func _build_ui() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	var header := HBoxContainer.new()
	add_child(header)

	_refresh_button = Button.new()
	_refresh_button.text = "Refresh"
	_refresh_button.pressed.connect(_refresh_index)
	header.add_child(_refresh_button)

	_auto_refresh_button = CheckBox.new()
	_auto_refresh_button.text = "Auto"
	_auto_refresh_button.button_pressed = true
	_auto_refresh_button.tooltip_text = "Refresh automatically when the edited scene changes."
	header.add_child(_auto_refresh_button)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.text = "No scene indexed."
	header.add_child(_status_label)

	var filter_row := HBoxContainer.new()
	add_child(filter_row)

	_filter_edit = LineEdit.new()
	_filter_edit.placeholder_text = "Filter by material path, class, node path, or slot"
	_filter_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter_edit.text_changed.connect(_rebuild_tree)
	filter_row.add_child(_filter_edit)

	_show_builtin_only_button = CheckBox.new()
	_show_builtin_only_button.text = "Built-in"
	_show_builtin_only_button.toggled.connect(_rebuild_tree)
	filter_row.add_child(_show_builtin_only_button)

	_show_external_only_button = CheckBox.new()
	_show_external_only_button.text = "External"
	_show_external_only_button.toggled.connect(_rebuild_tree)
	filter_row.add_child(_show_external_only_button)

	var options_row := HBoxContainer.new()
	add_child(options_row)

	_allow_external_mesh_mutation_button = CheckBox.new()
	_allow_external_mesh_mutation_button.text = "Allow External Mesh Mutation"
	_allow_external_mesh_mutation_button.tooltip_text = EXTERNAL_MESH_REPLACE_TOOLTIP
	options_row.add_child(_allow_external_mesh_mutation_button)

	_tree = Tree.new()
	_tree.columns = 3
	_tree.hide_root = true
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree.set_column_title(0, "Material / Usage")
	_tree.set_column_title(1, "Type")
	_tree.set_column_title(2, "Count / Path")
	_tree.column_titles_visible = true
	_tree.item_selected.connect(_on_tree_item_selected)
	_tree.item_activated.connect(_on_tree_item_activated)
	add_child(_tree)

	var actions := HBoxContainer.new()
	add_child(actions)

	_edit_button = Button.new()
	_edit_button.text = "Edit Material"
	_edit_button.disabled = true
	_edit_button.pressed.connect(_edit_selected_material)
	actions.add_child(_edit_button)

	_select_node_button = Button.new()
	_select_node_button.text = "Select Usage Node"
	_select_node_button.disabled = true
	_select_node_button.pressed.connect(_select_selected_usage_node)
	actions.add_child(_select_node_button)

	_replace_button = Button.new()
	_replace_button.text = "Replace Material"
	_replace_button.disabled = true
	_replace_button.pressed.connect(_open_replace_dialog)
	actions.add_child(_replace_button)

	_replace_dialog = FileDialog.new()
	_replace_dialog.access = FileDialog.ACCESS_RESOURCES
	_replace_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_replace_dialog.filters = PackedStringArray(["*.tres ; Material Resource", "*.res ; Material Resource"])
	_replace_dialog.file_selected.connect(_replace_selected_material)
	add_child(_replace_dialog)


func _process(delta: float) -> void:
	if not _auto_refresh_button.button_pressed:
		return
	_poll_timer += delta
	if _poll_timer < 1.0:
		return
	_poll_timer = 0.0
	var root := _get_scene_root()
	var root_id := root.get_instance_id() if root != null else 0
	if root_id != _scene_root_id:
		_refresh_index()


func _get_scene_root() -> Node:
	if _editor_interface == null:
		return null
	return _editor_interface.get_edited_scene_root()


func _refresh_index() -> void:
	_scene_root = _get_scene_root()
	_scene_root_id = _scene_root.get_instance_id() if _scene_root != null else 0
	_entries.clear()
	_selected_entry.clear()
	if _scene_root == null:
		_status_label.text = "No edited scene open."
		_rebuild_tree()
		_update_action_state()
		return

	var index: Dictionary = _material_index_service.call("build_scene_material_index", _scene_root)
	_entries = index.get("materials", [])
	_status_label.text = "%d unique materials indexed in %s" % [int(index.get("unique_material_count", 0)), _scene_root.name]
	_rebuild_tree()
	_update_action_state()


func _rebuild_tree(_value: Variant = null) -> void:
	_tree.clear()
	var root_item := _tree.create_item()
	var filter_text := _filter_edit.text.strip_edges().to_lower()
	var show_builtin_only := _show_builtin_only_button.button_pressed
	var show_external_only := _show_external_only_button.button_pressed

	for entry in _entries:
		var builtin := bool(entry.get("builtin", false))
		if show_builtin_only and not builtin:
			continue
		if show_external_only and builtin:
			continue
		var usage_matches := []
		for usage in entry.get("usages", []):
			if _material_index_service.call("entry_or_usage_matches_filter", entry, usage, filter_text):
				usage_matches.append(usage)
		if usage_matches.is_empty() and not _material_index_service.call("entry_or_usage_matches_filter", entry, {}, filter_text):
			continue

		var material_item := _tree.create_item(root_item)
		material_item.set_text(0, entry.get("display_name", "Material"))
		material_item.set_text(1, entry.get("class_name", ""))
		material_item.set_text(2, "%d usages" % usage_matches.size())
		material_item.set_metadata(0, {"type": "material", "entry_key": entry.get("key", "")})
		material_item.set_tooltip_text(0, String(entry.get("resource_path", "")))

		for usage in usage_matches:
			var usage_item := _tree.create_item(material_item)
			usage_item.set_text(0, usage.get("label", "Usage"))
			usage_item.set_text(1, usage.get("slot_type", ""))
			usage_item.set_text(2, String(usage.get("node_path", "")))
			usage_item.set_metadata(0, {"type": "usage", "entry_key": entry.get("key", ""), "node_path": usage.get("node_path", NodePath()), "slot_type": usage.get("slot_type", ""), "surface_index": usage.get("surface_index", -1)})
			if usage.get("slot_type", "") == "mesh_surface" and not bool(usage.get("mesh_scene_safe", true)) and not _allow_external_mesh_mutation_button.button_pressed:
				usage_item.set_custom_color(1, Color(1.0, 0.8, 0.4))
				usage_item.set_tooltip_text(1, "External mesh surface. Enable external mesh mutation to replace it directly.")


func _on_tree_item_selected() -> void:
	var item := _tree.get_selected()
	_selected_entry.clear()
	if item != null:
		var metadata: Variant = item.get_metadata(0)
		if metadata is Dictionary:
			_selected_entry = metadata
	_update_action_state()


func _on_tree_item_activated() -> void:
	if _selected_entry.get("type", "") == "usage":
		_select_selected_usage_node()
	else:
		_edit_selected_material()


func _update_action_state() -> void:
	var has_selection := not _selected_entry.is_empty()
	var is_usage: bool = _selected_entry.get("type", "") == "usage"
	_edit_button.disabled = not has_selection
	_replace_button.disabled = not has_selection
	_select_node_button.disabled = not is_usage


func _find_entry_by_key(entry_key: String) -> Dictionary:
	for entry in _entries:
		if entry.get("key", "") == entry_key:
			return entry
	return {}


func _get_selected_material() -> Material:
	if _selected_entry.is_empty():
		return null
	var entry := _find_entry_by_key(String(_selected_entry.get("entry_key", "")))
	if entry.is_empty():
		return null
	return entry.get("material", null) as Material


func _edit_selected_material() -> void:
	var material := _get_selected_material()
	if material == null or _editor_interface == null:
		return
	_editor_interface.edit_resource(material)


func _select_selected_usage_node() -> void:
	if _scene_root == null or _selected_entry.get("type", "") != "usage":
		return
	var node := _scene_root.get_node_or_null(_selected_entry.get("node_path", NodePath("")))
	if node == null:
		return
	var selection := _editor_interface.get_selection()
	selection.clear()
	selection.add_node(node)


func _open_replace_dialog() -> void:
	if _get_selected_material() == null:
		return
	_replace_dialog.popup_centered_ratio(0.6)


func _replace_selected_material(resource_path: String) -> void:
	var replacement := load(resource_path)
	if not (replacement is Material):
		push_warning("Material Tracker: selected replacement is not a Material resource.")
		return
	var entry := _find_entry_by_key(String(_selected_entry.get("entry_key", "")))
	if entry.is_empty():
		return
	_apply_replacement(entry, replacement as Material)
	_refresh_index()


func _apply_replacement(entry: Dictionary, replacement: Material) -> void:
	if _scene_root == null or _plugin == null:
		return
	var undo_redo := _plugin.get_undo_redo()
	var usages: Array = entry.get("usages", [])
	var action_name := "Replace Scene Material: %s" % String(entry.get("display_name", "Material"))
	undo_redo.create_action(action_name)
	var applied_count := 0
	var skipped_external_mesh := 0

	for usage in usages:
		var node := _scene_root.get_node_or_null(usage.get("node_path", NodePath("")))
		if node == null:
			continue
		var slot_type := String(usage.get("slot_type", ""))
		var surface_index := int(usage.get("surface_index", -1))
		match slot_type:
			"material_override":
				var geometry_node := node as GeometryInstance3D
				if geometry_node != null:
					undo_redo.add_do_property(geometry_node, "material_override", replacement)
					undo_redo.add_undo_property(geometry_node, "material_override", geometry_node.material_override)
					applied_count += 1
			"material_overlay":
				var geometry_node := node as GeometryInstance3D
				if geometry_node != null:
					undo_redo.add_do_property(geometry_node, "material_overlay", replacement)
					undo_redo.add_undo_property(geometry_node, "material_overlay", geometry_node.material_overlay)
					applied_count += 1
			"surface_override":
				var mesh_node := node as MeshInstance3D
				if mesh_node != null:
					undo_redo.add_do_method(mesh_node, "set_surface_override_material", surface_index, replacement)
					undo_redo.add_undo_method(mesh_node, "set_surface_override_material", surface_index, mesh_node.get_surface_override_material(surface_index))
					applied_count += 1
			"mesh_surface":
				var mesh_node := node as MeshInstance3D
				if mesh_node == null or mesh_node.mesh == null:
					continue
				var mesh := mesh_node.mesh
				var mesh_scene_safe := bool(usage.get("mesh_scene_safe", true))
				if not mesh_scene_safe and not _allow_external_mesh_mutation_button.button_pressed:
					skipped_external_mesh += 1
					continue
				undo_redo.add_do_method(mesh, "surface_set_material", surface_index, replacement)
				undo_redo.add_undo_method(mesh, "surface_set_material", surface_index, mesh.surface_get_material(surface_index))
				applied_count += 1
			"csg_material":
				undo_redo.add_do_property(node, "material", replacement)
				undo_redo.add_undo_property(node, "material", node.get("material"))
				applied_count += 1

	if applied_count == 0:
		if skipped_external_mesh > 0:
			push_warning("Material Tracker: replacement skipped because the selected material is only used on external mesh resources. Enable external mesh mutation if that is intentional.")
		return
	undo_redo.commit_action()
	_status_label.text = "Replaced %d usage(s)%s" % [applied_count, " (%d external mesh usages skipped)" % skipped_external_mesh if skipped_external_mesh > 0 else ""]
