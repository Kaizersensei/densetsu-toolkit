@tool
extends RefCounted

signal changed(snapshot)

const WATERWAYS_RIVER_MANAGER_SCRIPT_PATH := "res://addons/waterways_net/RiverManager.gd"

var active_module: String = "Overview"
var active_editor_screen: String = ""
var active_scene_name: String = ""
var active_scene_path: String = ""
var active_scene_root_path: String = ""
var terrain_target_count: int = 0
var primary_terrain_target_path: String = ""
var selected_terrain_target_path: String = ""
var river_manager_count: int = 0
var primary_river_manager_path: String = ""
var selected_node_count: int = 0
var scene_view_required: bool = false
var scene_interaction_mode: String = "none"
var allow_editor_selection: bool = false
var allow_node_transforms: bool = false
var picked_node_name: String = ""
var picked_node_path: String = ""
var picked_node_class: String = ""
var picked_terrain_target_path: String = ""
var picked_world_position: Vector3 = Vector3(INF, INF, INF)
var available_tools: Dictionary = {}


func refresh_from_editor(editor_interface: EditorInterface) -> Dictionary:
	_clear_scene_snapshot()
	available_tools = _build_tool_availability()
	if editor_interface == null:
		var empty_snapshot := as_dictionary()
		changed.emit(empty_snapshot)
		return empty_snapshot

	var scene_root := editor_interface.get_edited_scene_root()
	if scene_root != null:
		active_scene_name = scene_root.name
		active_scene_path = scene_root.scene_file_path
		active_scene_root_path = str(scene_root.get_path())
		var nodes: Array[Node] = []
		_collect_nodes(scene_root, nodes)
		for node in nodes:
			if _is_terrain3d_node(node):
				terrain_target_count += 1
				if primary_terrain_target_path.is_empty():
					primary_terrain_target_path = str(scene_root.get_path_to(node))
			if _is_waterways_river_manager(node):
				river_manager_count += 1
				if primary_river_manager_path.is_empty():
					primary_river_manager_path = str(scene_root.get_path_to(node))

	var selection := editor_interface.get_selection()
	if selection != null:
		var selected_nodes := selection.get_selected_nodes()
		selected_node_count = selected_nodes.size()
		if scene_root != null:
			for selected_node_any in selected_nodes:
				if selected_node_any is Node and _is_terrain3d_node(selected_node_any as Node):
					selected_terrain_target_path = str(scene_root.get_path_to(selected_node_any as Node))
					primary_terrain_target_path = selected_terrain_target_path
					break

	var snapshot := as_dictionary()
	changed.emit(snapshot)
	return snapshot


func refresh_selection_from_editor(editor_interface: EditorInterface) -> Dictionary:
	var prev_selected_node_count := selected_node_count
	var prev_selected_terrain_target_path := selected_terrain_target_path
	var prev_primary_terrain_target_path := primary_terrain_target_path
	if editor_interface == null:
		selected_node_count = 0
		selected_terrain_target_path = ""
		var empty_snapshot := as_dictionary()
		if prev_selected_node_count != selected_node_count or prev_selected_terrain_target_path != selected_terrain_target_path:
			changed.emit(empty_snapshot)
		return empty_snapshot
	var scene_root := editor_interface.get_edited_scene_root()
	selected_node_count = 0
	selected_terrain_target_path = ""
	var selection := editor_interface.get_selection()
	if selection != null:
		var selected_nodes := selection.get_selected_nodes()
		selected_node_count = selected_nodes.size()
		if scene_root != null:
			for selected_node_any in selected_nodes:
				if selected_node_any is Node and _is_terrain3d_node(selected_node_any as Node):
					selected_terrain_target_path = str(scene_root.get_path_to(selected_node_any as Node))
					primary_terrain_target_path = selected_terrain_target_path
					break
	var snapshot := as_dictionary()
	if prev_selected_node_count != selected_node_count \
	or prev_selected_terrain_target_path != selected_terrain_target_path \
	or prev_primary_terrain_target_path != primary_terrain_target_path:
		changed.emit(snapshot)
	return snapshot


func set_active_module(module_name: String) -> void:
	var normalized := module_name.strip_edges()
	if normalized.is_empty():
		normalized = "Overview"
	if active_module == normalized:
		return
	active_module = normalized
	changed.emit(as_dictionary())


func set_active_editor_screen(screen_name: String) -> void:
	var normalized := screen_name.strip_edges()
	if active_editor_screen == normalized:
		return
	active_editor_screen = normalized
	changed.emit(as_dictionary())


func set_scene_interaction_policy(policy: Dictionary) -> void:
	var next_requires_scene_view := bool(policy.get("requires_scene_view", false))
	var next_mode := String(policy.get("interaction_mode", "none"))
	var next_allow_selection := bool(policy.get("allow_editor_selection", false))
	var next_allow_transforms := bool(policy.get("allow_node_transforms", false))
	var changed_any := false
	if scene_view_required != next_requires_scene_view:
		scene_view_required = next_requires_scene_view
		changed_any = true
	if scene_interaction_mode != next_mode:
		scene_interaction_mode = next_mode
		changed_any = true
	if allow_editor_selection != next_allow_selection:
		allow_editor_selection = next_allow_selection
		changed_any = true
	if allow_node_transforms != next_allow_transforms:
		allow_node_transforms = next_allow_transforms
		changed_any = true
	if changed_any:
		changed.emit(as_dictionary())


func record_scene_pick(node: Node, world_position: Variant = null, terrain_target_path: String = "") -> void:
	if node == null:
		clear_scene_pick()
		return
	picked_node_name = node.name
	picked_node_class = node.get_class()
	if node.is_inside_tree():
		picked_node_path = str(node.get_path())
	else:
		picked_node_path = ""
	picked_terrain_target_path = terrain_target_path.strip_edges()
	if world_position is Vector3 and (world_position as Vector3).is_finite():
		picked_world_position = world_position as Vector3
	else:
		picked_world_position = Vector3(INF, INF, INF)
	changed.emit(as_dictionary())


func clear_scene_pick() -> void:
	if picked_node_name.is_empty() and picked_node_path.is_empty() and picked_node_class.is_empty() and picked_terrain_target_path.is_empty() and not picked_world_position.is_finite():
		return
	picked_node_name = ""
	picked_node_path = ""
	picked_node_class = ""
	picked_terrain_target_path = ""
	picked_world_position = Vector3(INF, INF, INF)
	changed.emit(as_dictionary())


func as_dictionary() -> Dictionary:
	return {
		"active_module": active_module,
		"active_editor_screen": active_editor_screen,
		"active_scene_name": active_scene_name,
		"active_scene_path": active_scene_path,
		"active_scene_root_path": active_scene_root_path,
		"terrain_target_count": terrain_target_count,
		"primary_terrain_target_path": primary_terrain_target_path,
		"selected_terrain_target_path": selected_terrain_target_path,
		"river_manager_count": river_manager_count,
		"primary_river_manager_path": primary_river_manager_path,
		"selected_node_count": selected_node_count,
		"scene_view_required": scene_view_required,
		"scene_interaction_mode": scene_interaction_mode,
		"allow_editor_selection": allow_editor_selection,
		"allow_node_transforms": allow_node_transforms,
		"picked_node_name": picked_node_name,
		"picked_node_path": picked_node_path,
		"picked_node_class": picked_node_class,
		"picked_terrain_target_path": picked_terrain_target_path,
		"picked_world_position": picked_world_position,
		"available_tools": available_tools.duplicate(true),
	}


func _clear_scene_snapshot() -> void:
	active_scene_name = ""
	active_scene_path = ""
	active_scene_root_path = ""
	terrain_target_count = 0
	primary_terrain_target_path = ""
	selected_terrain_target_path = ""
	river_manager_count = 0
	primary_river_manager_path = ""
	selected_node_count = 0


func _collect_nodes(node: Node, out: Array[Node]) -> void:
	out.append(node)
	for child_any in node.get_children():
		if child_any is Node:
			_collect_nodes(child_any as Node, out)


func _is_terrain3d_node(node: Node) -> bool:
	return node != null and (node.get_class() == "Terrain3D" or node.is_class("Terrain3D"))


func _is_waterways_river_manager(node: Node) -> bool:
	var script: Variant = node.get_script()
	return script is Script and String((script as Script).resource_path) == WATERWAYS_RIVER_MANAGER_SCRIPT_PATH


func _build_tool_availability() -> Dictionary:
	return {
		"terrain3d": ResourceLoader.exists("res://addons/terrain_3d/plugin.cfg"),
		"waterways": ResourceLoader.exists("res://addons/waterways_net/plugin.cfg"),
		"foliage": ResourceLoader.exists("res://addons/densetsu_foliage/plugin.cfg"),
		"autocliff": ResourceLoader.exists("res://addons/densetsu_autocliff/plugin.cfg"),
		"material_tracker": ResourceLoader.exists("res://addons/densetsu_material_tracker/plugin.cfg"),
		"tree_authoring": ResourceLoader.exists("res://addons/densetsu_tree_authoring/plugin.cfg"),
		"procedural_textures": ResourceLoader.exists("res://addons/procedural_textures/plugin.cfg"),
		"sqlite_backend": ResourceLoader.exists("res://addons/godot-sqlite/gdsqlite.gdextension"),
	}
