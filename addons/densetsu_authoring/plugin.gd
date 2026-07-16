@tool
extends EditorPlugin

const WorkspaceScript := preload("res://addons/densetsu_authoring/ui/authoring_workspace.gd")
const SceneBridgeScript := preload("res://addons/densetsu_authoring/ui/authoring_scene_bridge.gd")
const ContextScript := preload("res://addons/densetsu_authoring/core/authoring_context.gd")
const DatabaseServiceScript := preload("res://addons/densetsu_authoring/database/authoring_database_service.gd")

const META_AUTHORING_PLUGIN := &"densetsu_authoring_plugin"

var _ctx_plugin: EditorContextMenuPlugin = null
var _workspace: Control = null
var _scene_bridge: Control = null
var _context: RefCounted = null
var _database_service: RefCounted = null
var _selection: EditorSelection = null
var _current_main_screen: String = ""
var _terrain_procgen_menu: MenuButton = null


class _AuthoringContextMenuPlugin:
	extends EditorContextMenuPlugin

	var _owner: EditorPlugin = null

	func _init(owner: EditorPlugin) -> void:
		_owner = owner

	func _popup_menu(paths: PackedStringArray) -> void:
		if _owner == null:
			return
		if _owner.call("_context_paths_have_asset_candidates", paths):
			add_context_menu_item("Authoring/Overview/Add Selected To Asset Registry", Callable(_owner, "_on_add_assets_from_context"))
		if _owner.call("_context_paths_have_material_candidates", paths):
			add_context_menu_item("Authoring/Materials/Add Selected To DB", Callable(_owner, "_on_add_materials_from_context"))


func _enter_tree() -> void:
	_context = ContextScript.new()
	_database_service = DatabaseServiceScript.new()
	_workspace = WorkspaceScript.new()
	_scene_bridge = SceneBridgeScript.new()
	_workspace.name = "Authoring"
	if _workspace.has_method("setup"):
		_workspace.call("setup", get_editor_interface(), _context, _database_service)
	if _scene_bridge.has_method("setup"):
		_scene_bridge.call("setup", get_editor_interface(), _context, _database_service)
	EditorInterface.get_editor_main_screen().add_child(_workspace)
	EditorInterface.get_base_control().set_meta(META_AUTHORING_PLUGIN, self)
	_workspace.visible = false
	_scene_bridge.name = "Authoring Scene Bridge"
	add_control_to_dock(DOCK_SLOT_LEFT_BL, _scene_bridge)
	_scene_bridge.visible = false
	_terrain_procgen_menu = MenuButton.new()
	_terrain_procgen_menu.text = "Terrain Procgen"
	var popup := _terrain_procgen_menu.get_popup()
	popup.add_item("Open Procgen Dock", 0)
	popup.add_item("Edit Biome Field", 1)
	popup.add_item("Edit Topology Field", 2)
	popup.id_pressed.connect(_on_terrain_procgen_menu_id_pressed)
	add_control_to_container(CONTAINER_SPATIAL_EDITOR_MENU, _terrain_procgen_menu)
	_terrain_procgen_menu.visible = false
	_ctx_plugin = _AuthoringContextMenuPlugin.new(self)
	add_context_menu_plugin(EditorContextMenuPlugin.CONTEXT_SLOT_FILESYSTEM, _ctx_plugin)
	scene_changed.connect(_on_scene_changed)
	main_screen_changed.connect(_on_main_screen_changed)
	if _context != null and _context.has_signal("changed") and not _context.changed.is_connected(_on_context_changed):
		_context.changed.connect(_on_context_changed)
	_selection = get_editor_interface().get_selection()
	if _selection != null and not _selection.selection_changed.is_connected(_on_selection_changed):
		_selection.selection_changed.connect(_on_selection_changed)
	_detect_initial_main_screen()
	_refresh_context()
	_apply_scene_bindings("plugin enter")


func _exit_tree() -> void:
	if scene_changed.is_connected(_on_scene_changed):
		scene_changed.disconnect(_on_scene_changed)
	if main_screen_changed.is_connected(_on_main_screen_changed):
		main_screen_changed.disconnect(_on_main_screen_changed)
	if _context != null and _context.has_signal("changed") and _context.changed.is_connected(_on_context_changed):
		_context.changed.disconnect(_on_context_changed)
	if _selection != null and _selection.selection_changed.is_connected(_on_selection_changed):
		_selection.selection_changed.disconnect(_on_selection_changed)
	if _database_service != null and _database_service.has_method("close_connection"):
		_database_service.call("close_connection")
	if EditorInterface.get_base_control().has_meta(META_AUTHORING_PLUGIN) and EditorInterface.get_base_control().get_meta(META_AUTHORING_PLUGIN) == self:
		EditorInterface.get_base_control().remove_meta(META_AUTHORING_PLUGIN)
	if _ctx_plugin != null:
		remove_context_menu_plugin(_ctx_plugin)
		_ctx_plugin = null
	if _terrain_procgen_menu != null:
		remove_control_from_container(CONTAINER_SPATIAL_EDITOR_MENU, _terrain_procgen_menu)
		_terrain_procgen_menu.free()
		_terrain_procgen_menu = null
	if _scene_bridge != null:
		remove_control_from_docks(_scene_bridge)
		_scene_bridge.free()
		_scene_bridge = null
	if _workspace != null:
		_workspace.free()
		_workspace = null
	_database_service = null
	_context = null
	_selection = null
	_current_main_screen = ""


func _has_main_screen() -> bool:
	return true


func _get_plugin_name() -> String:
	return "Authoring"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_base_control().get_theme_icon(&"Node", &"EditorIcons")


func _make_visible(visible: bool) -> void:
	if _workspace == null:
		return
	_workspace.visible = visible
	if visible:
		_refresh_context()
		_apply_scene_bindings("workspace shown")
		if _workspace.has_method("on_workspace_shown"):
			_workspace.call("on_workspace_shown")


func _on_scene_changed(_scene_root: Node) -> void:
	_refresh_context()
	_apply_scene_bindings("scene changed")


func _on_selection_changed() -> void:
	if _context != null and _context.has_method("refresh_selection_from_editor"):
		_context.call("refresh_selection_from_editor", get_editor_interface())
		_refresh_scene_bridge_visibility()
		return
	_refresh_context()


func _on_main_screen_changed(screen_name: String) -> void:
	_current_main_screen = screen_name
	if _context != null and _context.has_method("set_active_editor_screen"):
		_context.call("set_active_editor_screen", screen_name)
	_refresh_scene_bridge_visibility()


func _on_context_changed(_snapshot: Dictionary) -> void:
	_refresh_scene_bridge_visibility()


func _forward_3d_gui_input(camera: Camera3D, event: InputEvent) -> int:
	if _context == null or not (_context is Object):
		return AFTER_GUI_INPUT_PASS
	if not (event is InputEventMouseButton):
		return AFTER_GUI_INPUT_PASS
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return AFTER_GUI_INPUT_PASS
	if camera == null:
		return AFTER_GUI_INPUT_PASS
	var world := camera.get_world_3d()
	if world == null:
		return AFTER_GUI_INPUT_PASS
	var snapshot := _context.call("as_dictionary") if _context.has_method("as_dictionary") else {}
	var active_terrain_path := _active_terrain_path_from_snapshot(snapshot)
	if active_terrain_path.is_empty():
		return AFTER_GUI_INPUT_PASS
	var origin := camera.project_ray_origin(mouse_event.position)
	var direction := camera.project_ray_normal(mouse_event.position)
	if not origin.is_finite() or not direction.is_finite():
		return AFTER_GUI_INPUT_PASS
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 100000.0)
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		if _context.has_method("clear_scene_pick"):
			_context.call("clear_scene_pick")
		return AFTER_GUI_INPUT_PASS
	var collider_any: Variant = hit.get("collider", null)
	if not (collider_any is Node):
		if _context.has_method("clear_scene_pick"):
			_context.call("clear_scene_pick")
		return AFTER_GUI_INPUT_PASS
	var terrain_node := _resolve_terrain3d_owner(collider_any as Node)
	if terrain_node == null:
		if _context.has_method("clear_scene_pick"):
			_context.call("clear_scene_pick")
		return AFTER_GUI_INPUT_PASS
	var scene_root := get_editor_interface().get_edited_scene_root()
	if scene_root == null or not scene_root.is_ancestor_of(terrain_node):
		if _context.has_method("clear_scene_pick"):
			_context.call("clear_scene_pick")
		return AFTER_GUI_INPUT_PASS
	var clicked_terrain_path := String(scene_root.get_path_to(terrain_node))
	if clicked_terrain_path != active_terrain_path:
		if _context.has_method("clear_scene_pick"):
			_context.call("clear_scene_pick")
		return AFTER_GUI_INPUT_PASS
	var position_any: Variant = hit.get("position", Vector3(INF, INF, INF))
	if not (position_any is Vector3) or not (position_any as Vector3).is_finite():
		if _context.has_method("clear_scene_pick"):
			_context.call("clear_scene_pick")
		return AFTER_GUI_INPUT_PASS
	if _context.has_method("record_scene_pick"):
		_context.call("record_scene_pick", terrain_node, position_any as Vector3, clicked_terrain_path)
	return AFTER_GUI_INPUT_PASS


func _refresh_context() -> void:
	if _context == null or not _context.has_method("refresh_from_editor"):
		return
	_context.call("refresh_from_editor", get_editor_interface())
	_refresh_scene_bridge_visibility()


func _apply_scene_bindings(reason: String) -> void:
	if _workspace == null or not _workspace.has_method("apply_scene_bindings_to_open_scene"):
		return
	_workspace.call("apply_scene_bindings_to_open_scene", reason)


func _refresh_scene_bridge_visibility() -> void:
	if _scene_bridge == null or _context == null or not _context.has_method("as_dictionary"):
		return
	var snapshot: Dictionary = _context.call("as_dictionary")
	var has_terrain_context := not String(snapshot.get("selected_terrain_target_path", "")).strip_edges().is_empty()
	if not has_terrain_context:
		has_terrain_context = not String(snapshot.get("primary_terrain_target_path", "")).strip_edges().is_empty()
	_scene_bridge.visible = bool(snapshot.get("scene_view_required", false)) or has_terrain_context
	if _terrain_procgen_menu != null:
		_terrain_procgen_menu.visible = has_terrain_context


func _detect_initial_main_screen() -> void:
	var main_screen_parent := EditorInterface.get_editor_main_screen()
	if main_screen_parent == null:
		return
	for child in main_screen_parent.get_children():
		if child is Control and child.visible:
			_current_main_screen = String(child.get_class()).get_basename()
			break
	if _context != null and _context.has_method("set_active_editor_screen"):
		_context.call("set_active_editor_screen", _current_main_screen)


func _on_add_materials_from_context(paths: PackedStringArray = PackedStringArray()) -> void:
	if _workspace != null and _workspace.has_method("intake_material_paths"):
		_workspace.call("intake_material_paths", paths, true)


func _on_add_assets_from_context(paths: PackedStringArray = PackedStringArray()) -> void:
	if _workspace != null and _workspace.has_method("intake_asset_paths"):
		_workspace.call("intake_asset_paths", paths, true)


func focus_terrain_authoring_target(terrain_path: String) -> void:
	var normalized_path := terrain_path.strip_edges()
	if normalized_path.is_empty():
		return
	if get_editor_interface().has_method("set_main_screen_editor"):
		get_editor_interface().call("set_main_screen_editor", "Authoring")
	_make_visible(true)
	_refresh_context()
	if _workspace != null and _workspace.has_method("focus_terrain_target"):
		_workspace.call("focus_terrain_target", normalized_path)


func _on_terrain_procgen_menu_id_pressed(id: int) -> void:
	if _context == null or not _context.has_method("as_dictionary"):
		return
	var snapshot: Dictionary = _context.call("as_dictionary")
	var terrain_path := String(snapshot.get("selected_terrain_target_path", "")).strip_edges()
	if terrain_path.is_empty():
		terrain_path = String(snapshot.get("primary_terrain_target_path", "")).strip_edges()
	if terrain_path.is_empty():
		return
	_refresh_context()
	if _scene_bridge == null:
		return
	match id:
		1:
			if _scene_bridge.has_method("open_field_editor"):
				_scene_bridge.call("open_field_editor", "biome")
		2:
			if _scene_bridge.has_method("open_field_editor"):
				_scene_bridge.call("open_field_editor", "topology")
		_:
			pass


func _context_paths_have_material_candidates(paths: PackedStringArray) -> bool:
	for raw_path in paths:
		var path := _normalize_resource_path(raw_path)
		if path.is_empty():
			continue
		var lower_path := path.to_lower()
		if lower_path.ends_with(".tres") or lower_path.ends_with(".res"):
			return true
		if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)):
			return true
	return false


func _context_paths_have_asset_candidates(paths: PackedStringArray) -> bool:
	for raw_path in paths:
		var path := _normalize_resource_path(raw_path)
		if path.is_empty():
			continue
		var lower_path := path.to_lower()
		if lower_path.ends_with(".import") or lower_path.ends_with(".uid"):
			continue
		if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)):
			return true
		if FileAccess.file_exists(path) or ResourceLoader.exists(path):
			return true
	return false


func _normalize_resource_path(raw_path: String) -> String:
	var path := raw_path.strip_edges()
	if path.is_empty():
		return ""
	if path.begins_with("res://"):
		return path
	var localized := ProjectSettings.localize_path(path)
	if localized.begins_with("res://"):
		return localized
	return ""


func _active_terrain_path_from_snapshot(snapshot: Dictionary) -> String:
	var selected_path := String(snapshot.get("selected_terrain_target_path", "")).strip_edges()
	if not selected_path.is_empty():
		return selected_path
	return String(snapshot.get("primary_terrain_target_path", "")).strip_edges()


func _resolve_terrain3d_owner(node: Node) -> Node3D:
	var current: Node = node
	while current != null:
		if current is Node3D and (current.get_class() == "Terrain3D" or current.is_class("Terrain3D")):
			return current as Node3D
		current = current.get_parent()
	return null
