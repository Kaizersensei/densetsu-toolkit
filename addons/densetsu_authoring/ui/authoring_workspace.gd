@tool
extends Control

const MaterialIndexServiceScript := preload("res://addons/densetsu_material_tracker/material_index_service.gd")
const ProjectRootsScript := preload("res://addons/densetsu_authoring/core/authoring_project_roots.gd")
const MaterialExtractionToolScript := preload("res://addons/densetsu_authoring/tools/material_extraction_tool.gd")
const TerrainBiomeLinkBridgeScript := preload("res://addons/densetsu_authoring/tools/terrain_biome_link_bridge.gd")
const Terrain3DMaterialProfileCodecScript := preload("res://addons/densetsu_authoring/tools/terrain3d_material_profile_codec.gd")
const AuthoringRuntimeExporterScript := preload("res://addons/densetsu_authoring/tools/authoring_runtime_exporter.gd")
const AssetRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/asset_repository.gd")
const BiomeRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/biome_repository.gd")
const EntityRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/entity_repository.gd")
const MaterialProfileRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/material_profile_repository.gd")
const SceneBindingRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/scene_binding_repository.gd")

const MODULE_ORDER := ["Overview", "Database", "Biome", "Terrain", "Vegetation", "Rocks", "Water", "Materials", "Compile"]
const FORM_PANEL_MIN_WIDTH := 336
const DETAIL_PANEL_MIN_WIDTH := 280
const TERRAIN_CONTROLS_MIN_WIDTH := 320
const PREVIEW_PANEL_MIN_WIDTH := 360
const NOTES_INPUT_MIN_HEIGHT := 64
const DETAIL_SUMMARY_MIN_HEIGHT := 128
const SCATTER_PARAMETER_MIN_WIDTH := 440

const MODULE_DESCRIPTIONS := {
	"Overview": "Workspace shell, shared authoring context, and the first generic entity/variant catalog flow. Existing docks remain usable in this slice.",
	"Database": "Database controls, registry workflows, authoring context, and runtime export surfaces.",
	"Biome": "Biome bases define substrate rules. Composite biomes turn those bases into authored environment recipes for terrain generation.",
	"Terrain": "Semantic surfaces, Terrain3D families, variants, and biome mappings decide what each terrain slot means and which materials it resolves to.",
	"Vegetation": "Vegetation orchestration shell for tree authoring, foliage, and Autocliff context.",
	"Rocks": "Rock, stone, and cliff scatter-family orchestration shell for SemSurf-limited terrain dressing.",
	"Water": "Waterways-aware river and water-system orchestration shell.",
	"Materials": "First migration target. Shared indexing now feeds both the legacy dock and the Authoring workspace, with manual DB intake for curated external material profiles.",
	"Compile": "Validation and compile entrypoint shell. Full compilers are not migrated in this slice.",
}

const MODULE_SCENE_POLICIES := {
	"Overview": {
		"requires_scene_view": false,
		"interaction_mode": "none",
		"allow_editor_selection": false,
		"allow_node_transforms": false,
	},
	"Biome": {
		"requires_scene_view": false,
		"interaction_mode": "none",
		"allow_editor_selection": false,
		"allow_node_transforms": false,
	},
	"Database": {
		"requires_scene_view": false,
		"interaction_mode": "none",
		"allow_editor_selection": false,
		"allow_node_transforms": false,
	},
	"Terrain": {
		"requires_scene_view": true,
		"interaction_mode": "camera_only",
		"allow_editor_selection": false,
		"allow_node_transforms": false,
	},
	"Vegetation": {
		"requires_scene_view": true,
		"interaction_mode": "camera_pick",
		"allow_editor_selection": false,
		"allow_node_transforms": false,
	},
	"Rocks": {
		"requires_scene_view": true,
		"interaction_mode": "camera_pick",
		"allow_editor_selection": false,
		"allow_node_transforms": false,
	},
	"Water": {
		"requires_scene_view": true,
		"interaction_mode": "camera_pick",
		"allow_editor_selection": false,
		"allow_node_transforms": false,
	},
	"Materials": {
		"requires_scene_view": true,
		"interaction_mode": "camera_pick",
		"allow_editor_selection": false,
		"allow_node_transforms": false,
	},
	"Compile": {
		"requires_scene_view": false,
		"interaction_mode": "none",
		"allow_editor_selection": false,
		"allow_node_transforms": false,
	},
}


class MaterialIntakeDropZone:
	extends PanelContainer

	signal resources_dropped(paths: PackedStringArray)

	var _message_label: Label = null

	func _init() -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 72)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_bottom", 10)
		add_child(margin)

		_message_label = Label.new()
		_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_message_label.text = "Drop material files or folders here to add them to the DB manually."
		margin.add_child(_message_label)

	func set_message(message: String) -> void:
		if _message_label != null:
			_message_label.text = message

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return not _extract_resource_paths(data).is_empty()

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		var paths := _extract_resource_paths(data)
		if paths.is_empty():
			return
		resources_dropped.emit(paths)

	func _extract_resource_paths(data: Variant) -> PackedStringArray:
		var output := PackedStringArray()
		if typeof(data) == TYPE_DICTIONARY:
			var dict_data := data as Dictionary
			var files_any: Variant = dict_data.get("files", PackedStringArray())
			if files_any is PackedStringArray:
				for raw_path in files_any:
					_try_append_path(output, String(raw_path))
			elif files_any is Array:
				for raw_path_any in files_any:
					_try_append_path(output, String(raw_path_any))
		elif data is PackedStringArray:
			for raw_path in (data as PackedStringArray):
				_try_append_path(output, String(raw_path))
		elif data is Array:
			for raw_path_any in (data as Array):
				_try_append_path(output, String(raw_path_any))
		return output

	func _try_append_path(output: PackedStringArray, raw_path: String) -> void:
		var path := raw_path.strip_edges()
		if path.is_empty():
			return
		if not path.begins_with("res://"):
			path = ProjectSettings.localize_path(path)
		if path.is_empty() or not path.begins_with("res://"):
			return
		var lower_path := path.to_lower()
		if lower_path.ends_with(".tres") or lower_path.ends_with(".res") or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)):
			output.append(path)

var _editor_interface: EditorInterface = null
var _context: RefCounted = null
var _database_service: RefCounted = null
var _material_index_service: RefCounted = MaterialIndexServiceScript.new()
var _material_extraction_tool: RefCounted = MaterialExtractionToolScript.new()
var _runtime_exporter: RefCounted = AuthoringRuntimeExporterScript.new()

var _module_title_label: Label = null
var _module_description_label: Label = null
var _module_content_text: TextEdit = null
var _overview_catalog_panel: Control = null
var _database_panel: Control = null
var _biome_panel: Control = null
var _terrain_panel: Control = null
var _materials_panel: Control = null
var _scatter_family_panel: Control = null
var _overview_forms_tabs: TabContainer = null
var _database_tabs: TabContainer = null
var _biome_tabs: TabContainer = null
var _database_workspace_tab: Control = null
var _database_status_tab: Control = null
var _database_context_tab: Control = null
var _database_actions_tab: Control = null
var _entity_id_input: LineEdit = null
var _entity_domain_input: LineEdit = null
var _entity_name_input: LineEdit = null
var _entity_status_option: OptionButton = null
var _entity_description_input: TextEdit = null
var _variant_base_option: OptionButton = null
var _variant_key_input: LineEdit = null
var _variant_name_input: LineEdit = null
var _variant_status_option: OptionButton = null
var _variant_priority_input: SpinBox = null
var _variant_description_input: TextEdit = null
var _asset_link_entity_option: OptionButton = null
var _asset_link_slot_input: LineEdit = null
var _asset_owner_domain_option: OptionButton = null
var _asset_recursive_check: CheckBox = null
var _asset_primary_check: CheckBox = null
var _catalog_domain_filter_input: LineEdit = null
var _navigation_tree: Tree = null
var _catalog_preview_text: TextEdit = null
var _catalog_preview_texture: TextureRect = null
var _catalog_preview_status_label: Label = null
var _catalog_preview_scene_container: SubViewportContainer = null
var _catalog_preview_scene_viewport: SubViewport = null
var _catalog_preview_scene_root: Node3D = null
var _catalog_preview_scene_anchor: Node3D = null
var _catalog_preview_scene_camera: Camera3D = null
var _catalog_preview_scene_light: DirectionalLight3D = null
var _material_detail_text: TextEdit = null
var _material_preview_texture: TextureRect = null
var _material_preview_status_label: Label = null
var _material_target_status_label: Label = null
var _material_intake_drop_zone: MaterialIntakeDropZone = null
var _context_text: TextEdit = null
var _db_status_text: TextEdit = null
var _database_workspace_text: TextEdit = null
var _database_bindings_text: TextEdit = null
var _report_text: TextEdit = null
var _initialize_db_button: Button = null
var _refresh_db_button: Button = null
var _refresh_context_button: Button = null
var _refresh_materials_button: Button = null
var _sync_materials_button: Button = null
var _import_selected_assets_button: Button = null
var _import_selected_materials_button: Button = null
var _extract_project_materials_button: Button = null
var _export_runtime_data_button: Button = null
var _assign_selected_material_button: Button = null
var _edit_selected_material_button: Button = null
var _clear_selected_material_binding_button: Button = null
var _database_bindings_tab: Control = null
var _active_module: String = "Overview"
var _selected_entity_id: String = ""
var _selected_variant_id: String = ""
var _selected_asset_id: String = ""
var _selected_material_profile_id: String = ""
var _navigation_selection_kind: String = "module"
var _navigation_selection_id: String = "Overview"
var _suppress_navigation_selection: bool = false
var _navigation_expanded_state: Dictionary = {}
var _material_extraction_job: Dictionary = {}
var _material_extraction_running: bool = false
var _catalog_preview_mode: String = "none"
var _suppress_persistent_form_writes: bool = false
var _biome_base_id_input: LineEdit = null
var _biome_base_name_input: LineEdit = null
var _biome_base_temperature_option: OptionButton = null
var _biome_base_moisture_option: OptionButton = null
var _biome_base_density_option: OptionButton = null
var _biome_base_substrate_option: OptionButton = null
var _biome_base_surface_family_option: OptionButton = null
var _biome_base_allowed_slots_list: ItemList = null
var _biome_base_environment_list: ItemList = null
var _biome_base_status_option: OptionButton = null
var _biome_base_topology_option: OptionButton = null
var _biome_base_grass_check: CheckBox = null
var _biome_base_rocks_check: CheckBox = null
var _biome_base_notes_input: TextEdit = null
var _biome_base_detail_text: TextEdit = null
var _composite_biome_id_input: LineEdit = null
var _composite_biome_name_input: LineEdit = null
var _composite_biome_blend_policy_option: OptionButton = null
var _composite_biome_environment_option: OptionButton = null
var _composite_biome_status_option: OptionButton = null
var _composite_biome_notes_input: TextEdit = null
var _composite_member_base_option: OptionButton = null
var _composite_member_role_option: OptionButton = null
var _composite_member_weight_input: SpinBox = null
var _composite_member_priority_input: SpinBox = null
var _composite_member_notes_input: LineEdit = null
var _composite_detail_text: TextEdit = null
var _environment_profile_id_input: LineEdit = null
var _environment_profile_name_input: LineEdit = null
var _environment_profile_temperature_option: OptionButton = null
var _environment_profile_humidity_option: OptionButton = null
var _environment_profile_resolver_tags_list: ItemList = null
var _environment_profile_status_option: OptionButton = null
var _environment_profile_notes_input: TextEdit = null
var _environment_profile_detail_text: TextEdit = null
var _terrain_tabs: TabContainer = null
var _terrain_target_mode_panel: Control = null
var _surface_profile_mode_panel: Control = null
var _terrain_surface_editor_tabs: TabContainer = null
var _terrain_target_option: OptionButton = null
var _terrain_biome_profile_option: OptionButton = null
var _terrain_surface_set_id_input: LineEdit = null
var _terrain_surface_set_name_input: LineEdit = null
var _terrain_slot_list: ItemList = null
var _terrain_slot_index_input: SpinBox = null
var _terrain_surface_profile_option: OptionButton = null
var _terrain_binding_notes_input: LineEdit = null
var _terrain_binding_detail_text: TextEdit = null
var _terrain_target_status_label: Label = null
var _surface_profile_id_input: LineEdit = null
var _surface_profile_key_input: LineEdit = null
var _surface_profile_name_input: LineEdit = null
var _surface_profile_material_option: OptionButton = null
var _surface_profile_surface_family_option: OptionButton = null
var _surface_profile_category_option: OptionButton = null
var _surface_profile_topology_option: OptionButton = null
var _surface_profile_grass_check: CheckBox = null
var _surface_profile_rocks_check: CheckBox = null
var _surface_profile_reserved_check: CheckBox = null
var _surface_profile_active_check: CheckBox = null
var _surface_profile_notes_input: TextEdit = null
var _surface_profile_detail_text: TextEdit = null
var _surface_family_id_input: LineEdit = null
var _surface_family_name_input: LineEdit = null
var _surface_family_semantic_option: OptionButton = null
var _surface_family_shader_family_option: OptionButton = null
var _surface_family_overlay_slot_option: OptionButton = null
var _surface_family_role_option: OptionButton = null
var _surface_family_state_option: OptionButton = null
var _surface_family_temperature_option: OptionButton = null
var _surface_family_logical_family_option: OptionButton = null
var _surface_family_status_option: OptionButton = null
var _surface_family_visual_defaults_input: TextEdit = null
var _surface_family_notes_input: TextEdit = null
var _surface_family_detail_text: TextEdit = null
var _surface_variant_id_input: LineEdit = null
var _surface_variant_name_input: LineEdit = null
var _surface_variant_family_option: OptionButton = null
var _surface_variant_material_option: OptionButton = null
var _surface_variant_default_check: CheckBox = null
var _surface_variant_tags_list: ItemList = null
var _surface_variant_status_option: OptionButton = null
var _surface_variant_notes_input: TextEdit = null
var _surface_variant_detail_text: TextEdit = null
var _surface_mapping_id_input: LineEdit = null
var _surface_mapping_semantic_option: OptionButton = null
var _surface_mapping_family_option: OptionButton = null
var _surface_mapping_composite_option: OptionButton = null
var _surface_mapping_biome_base_option: OptionButton = null
var _surface_mapping_role_option: OptionButton = null
var _surface_mapping_state_option: OptionButton = null
var _surface_mapping_weight_input: SpinBox = null
var _surface_mapping_status_option: OptionButton = null
var _surface_mapping_notes_input: TextEdit = null
var _surface_mapping_detail_text: TextEdit = null
var _surface_detail_id_input: LineEdit = null
var _surface_detail_name_input: LineEdit = null
var _surface_detail_placement_mode_option: OptionButton = null
var _surface_detail_palette_category_option: OptionButton = null
var _surface_detail_semantic_option: OptionButton = null
var _surface_detail_family_option: OptionButton = null
var _surface_detail_state_option: OptionButton = null
var _surface_detail_source_kind_option: OptionButton = null
var _surface_detail_mesh_resource_picker: EditorResourcePicker = null
var _surface_detail_mesh_path_input: LineEdit = null
var _surface_detail_material_resource_picker: EditorResourcePicker = null
var _surface_detail_material_path_input: LineEdit = null
var _surface_detail_density_input: SpinBox = null
var _surface_detail_spacing_input: SpinBox = null
var _surface_detail_cell_width_input: SpinBox = null
var _surface_detail_grid_width_input: SpinBox = null
var _surface_detail_scale_min_input: SpinBox = null
var _surface_detail_scale_max_input: SpinBox = null
var _surface_detail_align_to_normal_check: CheckBox = null
var _surface_detail_wind_enabled_check: CheckBox = null
var _surface_detail_wind_strength_input: SpinBox = null
var _surface_detail_wind_scale_input: SpinBox = null
var _surface_detail_wind_distance_input: SpinBox = null
var _surface_detail_fade_start_input: SpinBox = null
var _surface_detail_fade_end_input: SpinBox = null
var _surface_detail_lod_bias_input: SpinBox = null
var _surface_detail_status_option: OptionButton = null
var _surface_detail_notes_input: TextEdit = null
var _surface_detail_detail_text: TextEdit = null
var _default_terrain_profile_synced: bool = false
var _scatter_family_title_label: Label = null
var _scatter_family_id_input: LineEdit = null
var _scatter_family_key_input: LineEdit = null
var _scatter_family_name_input: LineEdit = null
var _scatter_family_associated_surface_option: OptionButton = null
var _scatter_family_limit_surfaces_list: ItemList = null
var _scatter_family_auto_check: CheckBox = null
var _scatter_family_seed_input: SpinBox = null
var _scatter_family_lod_option: OptionButton = null
var _scatter_family_status_option: OptionButton = null
var _scatter_family_notes_input: TextEdit = null
var _scatter_family_detail_text: TextEdit = null
var _scatter_family_sheet: Control = null
var _scatter_mesh_sheet: Control = null
var _scatter_parameter_scroll: ScrollContainer = null
var _scatter_family_domain: String = "vegetation"
var _scatter_mesh_option: OptionButton = null
var _scatter_mesh_id_input: LineEdit = null
var _scatter_mesh_name_input: LineEdit = null
var _scatter_mesh_scene_path_input: LineEdit = null
var _scatter_mesh_scene_resource_picker: EditorResourcePicker = null
var _scatter_mesh_associated_surface_option: OptionButton = null
var _scatter_mesh_limit_surfaces_list: ItemList = null
var _scatter_mesh_allowed_surfaces_list: ItemList = null
var _scatter_mesh_blocked_surfaces_list: ItemList = null
var _scatter_mesh_auto_check: CheckBox = null
var _scatter_mesh_seed_input: SpinBox = null
var _scatter_mesh_density_input: SpinBox = null
var _scatter_mesh_min_scale_input: SpinBox = null
var _scatter_mesh_max_scale_input: SpinBox = null
var _scatter_mesh_horizontal_jitter_input: SpinBox = null
var _scatter_mesh_vertical_jitter_input: SpinBox = null
var _scatter_mesh_pitch_jitter_input: SpinBox = null
var _scatter_mesh_yaw_jitter_input: SpinBox = null
var _scatter_mesh_roll_jitter_input: SpinBox = null
var _scatter_mesh_slope_min_input: SpinBox = null
var _scatter_mesh_slope_max_input: SpinBox = null
var _scatter_mesh_height_min_input: SpinBox = null
var _scatter_mesh_height_max_input: SpinBox = null
var _scatter_mesh_lod_option: OptionButton = null
var _scatter_mesh_status_option: OptionButton = null
var _scatter_mesh_notes_input: TextEdit = null
var _selected_scatter_mesh_profile_id: String = ""
var _selected_biome_base_id: String = ""
var _selected_composite_biome_id: String = ""
var _selected_environment_profile_id: String = ""
var _selected_terrain_target_path: String = ""
var _selected_surface_profile_id: String = ""
var _selected_surface_family_id: String = ""
var _selected_surface_variant_id: String = ""
var _selected_surface_mapping_id: String = ""
var _selected_surface_detail_profile_id: String = ""
var _selected_vegetation_family_id: String = ""
var _selected_rock_family_id: String = ""


func setup(editor_interface: EditorInterface, context: RefCounted, database_service: RefCounted) -> void:
	_editor_interface = editor_interface
	_context = context
	_database_service = database_service
	_build_ui()
	_initialize_fixed_authoring_options()
	_wire_persistent_biome_and_terrain_forms()
	set_process(true)
	if _context != null and _context.has_signal("changed") and not _context.changed.is_connected(_on_context_changed):
		_context.changed.connect(_on_context_changed)
	refresh_workspace()


func _process(_delta: float) -> void:
	if not _material_extraction_running:
		return
	if _material_extraction_job.is_empty():
		_finish_material_extraction_job()
		return
	_material_extraction_tool.call("process_extraction_job_step", _material_extraction_job)
	var report: Dictionary = _material_extraction_job.get("report", {})
	var processed_scene_count := int(report.get("processed_scene_count", 0))
	var scene_files_any: Variant = _material_extraction_job.get("scene_files", PackedStringArray())
	var scene_total: int = scene_files_any.size() if scene_files_any is PackedStringArray else 0
	if processed_scene_count == 1 or processed_scene_count % 10 == 0 or not bool(_material_extraction_job.get("has_more", false)):
		_append_report(
			"Material extraction progress: %d / %d scenes, %d updated, %d materials externalized." %
			[
				processed_scene_count,
				scene_total,
				int(report.get("updated_scene_count", 0)),
				int(report.get("saved_material_count", 0)),
			]
		)
	if not bool(_material_extraction_job.get("has_more", false)):
		_finish_material_extraction_job()


func on_workspace_shown() -> void:
	refresh_workspace()


func refresh_workspace() -> void:
	_refresh_db_status()
	_refresh_context_view()
	_refresh_catalog_views()
	_refresh_module_view()


func _wire_persistent_biome_and_terrain_forms() -> void:
	for line_edit in [
		_biome_base_id_input,
		_biome_base_name_input,
		_composite_biome_id_input,
		_composite_biome_name_input,
		_composite_member_notes_input,
		_environment_profile_id_input,
		_environment_profile_name_input,
		_surface_profile_id_input,
		_surface_profile_key_input,
		_surface_profile_name_input,
		_surface_family_id_input,
		_surface_family_name_input,
		_surface_variant_id_input,
		_surface_variant_name_input,
		_surface_mapping_id_input,
		_surface_detail_id_input,
		_surface_detail_name_input,
		_surface_detail_mesh_path_input,
		_surface_detail_material_path_input,
	]:
		_connect_line_edit_persist(line_edit, "_persist_active_biome_or_terrain_form")
	for text_edit in [
		_biome_base_notes_input,
		_composite_biome_notes_input,
		_environment_profile_notes_input,
		_surface_profile_notes_input,
		_surface_family_notes_input,
		_surface_family_visual_defaults_input,
		_surface_variant_notes_input,
		_surface_mapping_notes_input,
		_surface_detail_notes_input,
	]:
		_connect_text_edit_persist(text_edit, "_persist_active_biome_or_terrain_form")
	for option in [
		_biome_base_temperature_option,
		_biome_base_moisture_option,
		_biome_base_density_option,
		_biome_base_substrate_option,
		_biome_base_surface_family_option,
		_biome_base_topology_option,
		_biome_base_status_option,
		_composite_biome_blend_policy_option,
		_composite_biome_environment_option,
		_composite_biome_status_option,
		_composite_member_base_option,
		_composite_member_role_option,
		_environment_profile_temperature_option,
		_environment_profile_humidity_option,
		_environment_profile_status_option,
		_surface_profile_category_option,
		_surface_profile_material_option,
		_surface_profile_surface_family_option,
		_surface_profile_topology_option,
		_surface_family_semantic_option,
		_surface_family_shader_family_option,
		_surface_family_overlay_slot_option,
		_surface_family_role_option,
		_surface_family_state_option,
		_surface_family_temperature_option,
		_surface_family_logical_family_option,
		_surface_family_status_option,
		_surface_variant_family_option,
		_surface_variant_material_option,
		_surface_variant_status_option,
		_surface_mapping_semantic_option,
		_surface_mapping_family_option,
		_surface_mapping_composite_option,
		_surface_mapping_biome_base_option,
		_surface_mapping_role_option,
		_surface_mapping_state_option,
		_surface_mapping_status_option,
		_surface_detail_placement_mode_option,
		_surface_detail_palette_category_option,
		_surface_detail_semantic_option,
		_surface_detail_family_option,
		_surface_detail_state_option,
		_surface_detail_source_kind_option,
		_surface_detail_status_option,
	]:
		_connect_option_persist(option, "_persist_active_biome_or_terrain_form")
	for check_box in [
		_biome_base_grass_check,
		_biome_base_rocks_check,
		_surface_profile_grass_check,
		_surface_profile_rocks_check,
		_surface_profile_reserved_check,
		_surface_profile_active_check,
		_surface_variant_default_check,
		_surface_detail_align_to_normal_check,
		_surface_detail_wind_enabled_check,
	]:
		_connect_check_persist(check_box, "_persist_active_biome_or_terrain_form")
	for spin_box in [
		_composite_member_weight_input,
		_composite_member_priority_input,
		_surface_mapping_weight_input,
		_surface_detail_density_input,
		_surface_detail_spacing_input,
		_surface_detail_cell_width_input,
		_surface_detail_grid_width_input,
		_surface_detail_scale_min_input,
		_surface_detail_scale_max_input,
		_surface_detail_wind_strength_input,
		_surface_detail_wind_scale_input,
		_surface_detail_wind_distance_input,
		_surface_detail_fade_start_input,
		_surface_detail_fade_end_input,
		_surface_detail_lod_bias_input,
	]:
		_connect_spin_persist(spin_box, "_persist_active_biome_or_terrain_form")
	for item_list in [
		_biome_base_allowed_slots_list,
		_biome_base_environment_list,
		_environment_profile_resolver_tags_list,
		_surface_variant_tags_list,
	]:
		_connect_item_list_persist(item_list, "_persist_active_biome_or_terrain_form")
	_connect_option_persist(_terrain_surface_profile_option, "_persist_active_terrain_slot_binding_form")
	_connect_line_edit_persist(_terrain_binding_notes_input, "_persist_active_terrain_slot_binding_form")


func _connect_line_edit_persist(line_edit: LineEdit, method_name: String) -> void:
	if line_edit == null:
		return
	line_edit.focus_exited.connect(func() -> void:
		call(method_name)
	)
	line_edit.text_submitted.connect(func(_text: String) -> void:
		call(method_name)
	)


func _connect_text_edit_persist(text_edit: TextEdit, method_name: String) -> void:
	if text_edit == null:
		return
	text_edit.focus_exited.connect(func() -> void:
		call(method_name)
	)


func _connect_option_persist(option: OptionButton, method_name: String) -> void:
	if option == null:
		return
	option.item_selected.connect(func(_index: int) -> void:
		call(method_name)
	)


func _connect_check_persist(check_box: BaseButton, method_name: String) -> void:
	if check_box == null:
		return
	check_box.toggled.connect(func(_pressed: bool) -> void:
		call(method_name)
	)


func _connect_spin_persist(spin_box: SpinBox, method_name: String) -> void:
	if spin_box == null:
		return
	spin_box.value_changed.connect(func(_value: float) -> void:
		call(method_name)
	)


func _connect_item_list_persist(item_list: ItemList, method_name: String) -> void:
	if item_list == null:
		return
	item_list.multi_selected.connect(func(_index: int, _selected: bool) -> void:
		call(method_name)
	)


func _persist_active_biome_or_terrain_form() -> void:
	if _suppress_persistent_form_writes or _database_service == null:
		return
	match _active_module:
		"Biome":
			match _biome_tabs.current_tab if _biome_tabs != null else 0:
				0:
					_save_biome_base_pressed(true)
					_refresh_biome_resource_preview()
				1:
					_save_composite_biome_pressed(true)
					_save_composite_member_pressed(true)
					_refresh_composite_biome_resource_preview()
				2:
					_save_environment_profile_pressed(true)
					_refresh_environment_profile_resource_preview()
		"Terrain":
			if _terrain_surface_editor_tabs == null:
				return
			match _terrain_surface_editor_tabs.current_tab:
				0:
					_save_surface_profile_pressed(true)
					_refresh_surface_profile_resource_preview()
				1:
					_save_surface_family_pressed(true)
					_refresh_surface_family_resource_preview()
				2:
					_save_surface_variant_pressed(true)
					_refresh_surface_variant_resource_preview()
				3:
					_save_surface_mapping_pressed(true)
					_refresh_surface_mapping_resource_preview()
				4:
					_save_surface_detail_profile_pressed(true)
					_refresh_surface_detail_resource_preview()


func _build_ui() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	var root := VBoxContainer.new()
	root.set_anchors_preset(PRESET_FULL_RECT)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(root)

	var top_split := HSplitContainer.new()
	top_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(top_split)

	var left_panel := VBoxContainer.new()
	left_panel.custom_minimum_size = Vector2(260, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_split.add_child(left_panel)

	var nav_label := Label.new()
	nav_label.text = "Authoring"
	left_panel.add_child(nav_label)

	_catalog_domain_filter_input = LineEdit.new()
	_catalog_domain_filter_input.placeholder_text = "Filter records, assets, and material library"
	_catalog_domain_filter_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalog_domain_filter_input.text_submitted.connect(_on_catalog_filter_submitted)
	left_panel.add_child(_catalog_domain_filter_input)

	_navigation_tree = Tree.new()
	_navigation_tree.columns = 1
	_navigation_tree.hide_root = true
	_navigation_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_navigation_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_navigation_tree.item_selected.connect(_on_navigation_tree_selected)
	left_panel.add_child(_navigation_tree)

	var center_panel := VBoxContainer.new()
	center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_split.add_child(center_panel)

	_module_title_label = Label.new()
	_module_title_label.text = _active_module
	_module_title_label.add_theme_font_size_override("font_size", 18)
	center_panel.add_child(_module_title_label)

	_module_description_label = Label.new()
	_module_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center_panel.add_child(_module_description_label)

	_module_content_text = TextEdit.new()
	_module_content_text.editable = false
	_module_content_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_module_content_text.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	_module_content_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	center_panel.add_child(_module_content_text)

	_overview_catalog_panel = _build_overview_catalog_panel()
	_overview_catalog_panel.visible = false
	center_panel.add_child(_overview_catalog_panel)

	_database_panel = _build_database_panel()
	_database_panel.visible = false
	center_panel.add_child(_database_panel)

	_biome_panel = _build_biome_panel()
	_biome_panel.visible = false
	center_panel.add_child(_biome_panel)

	_terrain_panel = _build_terrain_panel()
	_terrain_panel.visible = false
	center_panel.add_child(_terrain_panel)

	_materials_panel = _build_materials_panel()
	_materials_panel.visible = false
	center_panel.add_child(_materials_panel)

	_scatter_family_panel = _build_scatter_family_panel()
	_scatter_family_panel.visible = false
	center_panel.add_child(_scatter_family_panel)

	var report_label := Label.new()
	report_label.text = "Reports"
	root.add_child(report_label)

	_report_text = TextEdit.new()
	_report_text.editable = false
	_report_text.custom_minimum_size = Vector2(0, 140)
	root.add_child(_report_text)

	_set_active_module(_active_module)


func _set_active_module(module_name: String, update_navigation_selection: bool = true) -> void:
	if update_navigation_selection:
		_navigation_selection_kind = "module"
		_navigation_selection_id = module_name
	if module_name == _active_module:
		_sync_navigation_tree_selection()
		_apply_scene_policy_for_active_module()
		_refresh_module_view()
		return
	_active_module = module_name
	if _context != null and _context.has_method("set_active_module"):
		_context.call("set_active_module", module_name)
	_sync_navigation_tree_selection()
	_apply_scene_policy_for_active_module()
	_refresh_module_view()


func _refresh_context_pressed() -> void:
	if _context != null and _context.has_method("refresh_from_editor"):
		_context.call("refresh_from_editor", _editor_interface)
	else:
		_refresh_context_view()


func _refresh_materials_pressed() -> void:
	_refresh_catalog_views()
	_refresh_module_view()


func _initialize_database_pressed() -> void:
	if _database_service == null:
		return
	var report: Dictionary = _database_service.call("ensure_schema")
	_refresh_db_status()
	if bool(report.get("ok", false)):
		var sync_report := _ensure_default_terrain_profile_synced(true)
		if not bool(sync_report.get("ok", false)):
			_append_report("Default Terrain3D baseline sync failed: %s" % String(sync_report.get("error", "Unknown error.")))
		_append_report("Database schema ready. Applied migrations: %s" % ", ".join(PackedStringArray(report.get("applied_versions", PackedStringArray()))))
	else:
		_append_report("Database initialization failed: %s" % String(report.get("error", "Unknown error.")))
	_refresh_module_view()


func _apply_current_scene_bindings_pressed() -> void:
	if _database_service == null:
		return
	var status: Dictionary = _database_service.call("refresh_status")
	if not bool(status.get("schema_ready", false)):
		_append_report("Scene binding apply skipped: initialize the authoring database first.")
		return
	var scene_root := _editor_interface.get_edited_scene_root() if _editor_interface != null else null
	if scene_root == null:
		_append_report("Scene binding apply skipped: no scene is currently open.")
		return
	apply_scene_bindings_to_open_scene("manual refresh")


func _refresh_db_status() -> void:
	if _db_status_text == null:
		return
	if _database_service == null:
		_db_status_text.text = "Database service unavailable."
		if _initialize_db_button != null:
			_initialize_db_button.disabled = true
		if _sync_materials_button != null:
			_sync_materials_button.disabled = true
		if _import_selected_assets_button != null:
			_import_selected_assets_button.disabled = true
		if _import_selected_materials_button != null:
			_import_selected_materials_button.disabled = true
		if _extract_project_materials_button != null:
			_extract_project_materials_button.disabled = true
		if _export_runtime_data_button != null:
			_export_runtime_data_button.disabled = true
		return
	var status: Dictionary = _database_service.call("refresh_status")
	var lines := PackedStringArray()
	lines.append("Backend: %s" % String(status.get("backend_name", "Unknown")))
	lines.append("Available: %s" % str(status.get("backend_available", false)))
	lines.append("Path: %s" % String(status.get("database_path", "")))
	lines.append("Exists: %s" % str(status.get("database_exists", false)))
	lines.append("Connected: %s" % str(status.get("connected", false)))
	lines.append("Schema ready: %s" % str(status.get("schema_ready", false)))
	var last_report: Dictionary = status.get("last_migration_report", {})
	if not last_report.is_empty():
		lines.append("Last migration ok: %s" % str(last_report.get("ok", false)))
		var applied: PackedStringArray = last_report.get("applied_versions", PackedStringArray())
		if not applied.is_empty():
			lines.append("Applied: %s" % ", ".join(applied))
	var last_error := String(status.get("last_error", ""))
	if not last_error.is_empty():
		lines.append("")
		lines.append("Error: %s" % last_error)
	if bool(status.get("schema_ready", false)):
		var asset_repo := AssetRepositoryScript.new(_database_service)
		var biome_repo := BiomeRepositoryScript.new(_database_service)
		var entity_repo := EntityRepositoryScript.new(_database_service)
		var binding_repo := SceneBindingRepositoryScript.new(_database_service)
		lines.append("")
		lines.append("Biome bases: %d" % int(biome_repo.call("count_biome_bases")))
		lines.append("Composite biomes: %d" % int(biome_repo.call("count_composite_biomes")))
		lines.append("Surface profiles: %d" % int(biome_repo.call("count_terrain_surface_profiles")))
		lines.append("Topology profiles: %d" % int(biome_repo.call("count_topology_profiles")))
		lines.append("Entities: %d" % int(entity_repo.call("count_entities")))
		lines.append("Assets: %d" % int(asset_repo.call("count_assets")))
		lines.append("Variants: %d" % int(entity_repo.call("count_variants")))
		lines.append("Scene bindings: %d" % int(binding_repo.call("count_scene_bindings")))
	_db_status_text.text = "\n".join(lines)
	if _initialize_db_button != null:
		_initialize_db_button.disabled = not bool(status.get("backend_available", false))
	if _sync_materials_button != null:
		_sync_materials_button.disabled = not bool(status.get("schema_ready", false))
	if _import_selected_assets_button != null:
		_import_selected_assets_button.disabled = not bool(status.get("schema_ready", false))
	if _import_selected_materials_button != null:
		_import_selected_materials_button.disabled = not bool(status.get("schema_ready", false))
	if _extract_project_materials_button != null:
		_extract_project_materials_button.disabled = false
	if _export_runtime_data_button != null:
		_export_runtime_data_button.disabled = not bool(status.get("schema_ready", false))
	if _material_extraction_running:
		if _import_selected_assets_button != null:
			_import_selected_assets_button.disabled = true
		if _import_selected_materials_button != null:
			_import_selected_materials_button.disabled = true
		if _extract_project_materials_button != null:
			_extract_project_materials_button.disabled = true
	_refresh_scene_bindings_view()


func _refresh_context_view() -> void:
	if _context_text == null:
		return
	var snapshot := _context.call("as_dictionary") if _context != null and _context.has_method("as_dictionary") else {}
	var tools: Dictionary = snapshot.get("available_tools", {})
	var lines := PackedStringArray()
	lines.append("Editor Screen: %s" % String(snapshot.get("active_editor_screen", "")))
	lines.append("Scene: %s" % String(snapshot.get("active_scene_name", "<none>")))
	lines.append("Scene Path: %s" % String(snapshot.get("active_scene_path", "")))
	lines.append("Selected Nodes: %d" % int(snapshot.get("selected_node_count", 0)))
	lines.append("Terrain Targets: %d" % int(snapshot.get("terrain_target_count", 0)))
	lines.append("Primary Terrain: %s" % String(snapshot.get("primary_terrain_target_path", "")))
	lines.append("River Managers: %d" % int(snapshot.get("river_manager_count", 0)))
	lines.append("Primary River: %s" % String(snapshot.get("primary_river_manager_path", "")))
	lines.append("")
	lines.append("Scene View Policy:")
	lines.append("- required: %s" % str(bool(snapshot.get("scene_view_required", false))))
	lines.append("- interaction: %s" % String(snapshot.get("scene_interaction_mode", "none")))
	lines.append("- editor selection: %s" % str(bool(snapshot.get("allow_editor_selection", false))))
	lines.append("- node transforms: %s" % str(bool(snapshot.get("allow_node_transforms", false))))
	lines.append("")
	lines.append("Tool Availability:")
	for key in ["terrain3d", "waterways", "foliage", "autocliff", "material_tracker", "tree_authoring", "procedural_textures", "sqlite_backend"]:
		lines.append("- %s: %s" % [key, str(bool(tools.get(key, false)))])
	_context_text.text = "\n".join(lines)


func _refresh_scene_bindings_view() -> void:
	if _database_bindings_text == null:
		return
	if _database_service == null:
		_database_bindings_text.text = "Database service unavailable."
		return
	var status: Dictionary = _database_service.call("refresh_status")
	if not bool(status.get("schema_ready", false)):
		_database_bindings_text.text = "Initialize the authoring database to inspect scene bindings."
		return
	var binding_repo := SceneBindingRepositoryScript.new(_database_service)
	var scene_root := _editor_interface.get_edited_scene_root() if _editor_interface != null else null
	var current_scene_path := String(scene_root.scene_file_path).strip_edges() if scene_root != null else ""
	var lines := PackedStringArray()
	lines.append("Current scene: %s" % ("<none>" if current_scene_path.is_empty() else current_scene_path))
	lines.append("Total bindings: %d" % int(binding_repo.call("count_scene_bindings")))
	var current_rows: Array = binding_repo.call("list_scene_bindings_for_scene", current_scene_path) if not current_scene_path.is_empty() else []
	lines.append("Current scene bindings: %d" % current_rows.size())
	lines.append("")
	if current_rows.is_empty():
		lines.append("No DB scene bindings stored for the currently open scene.")
	else:
		for row_any in current_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var node_path := String(row.get("node_path", ""))
			var binding_kind := String(row.get("binding_kind", ""))
			var binding_key := String(row.get("binding_key", ""))
			var resource_path := String(row.get("resource_path", ""))
			var source_record_id := String(row.get("source_record_id", ""))
			var status_text := String(row.get("status", ""))
			lines.append("- %s" % node_path)
			lines.append("  %s / %s" % [binding_kind, binding_key])
			if not source_record_id.is_empty():
				lines.append("  record: %s" % source_record_id)
			if not resource_path.is_empty():
				lines.append("  resource: %s" % resource_path)
			lines.append("  status: %s" % status_text)
			lines.append("")
	_database_bindings_text.text = "\n".join(lines)


func _refresh_module_view() -> void:
	if _module_title_label == null or _module_description_label == null:
		return
	_module_title_label.text = _active_module
	_module_description_label.text = String(MODULE_DESCRIPTIONS.get(_active_module, ""))
	if _overview_catalog_panel != null:
		_overview_catalog_panel.visible = _active_module == "Overview"
	if _database_panel != null:
		_database_panel.visible = _active_module == "Database"
	if _biome_panel != null:
		_biome_panel.visible = _active_module == "Biome"
	if _terrain_panel != null:
		_terrain_panel.visible = _active_module == "Terrain"
	if _materials_panel != null:
		_materials_panel.visible = _active_module == "Materials"
	if _scatter_family_panel != null:
		_scatter_family_panel.visible = _active_module in ["Vegetation", "Rocks"]
	if _module_content_text == null:
		return
	_module_content_text.visible = not (_active_module in ["Overview", "Database", "Biome", "Terrain", "Materials", "Vegetation", "Rocks"])
	match _active_module:
		"Overview":
			_module_content_text.text = _build_overview()
		"Materials":
			_module_content_text.text = _build_materials_view()
			_refresh_materials_panel()
		"Database":
			_module_content_text.text = _build_overview()
			if _database_workspace_text != null:
				_database_workspace_text.text = _build_overview()
			_refresh_scene_bindings_view()
			if _navigation_selection_kind == "database_tab":
				_select_database_tab(_navigation_selection_id)
			else:
				_select_database_tab("workspace")
		"Water":
			_module_content_text.text = _build_water_view()
		"Terrain":
			_module_content_text.text = _build_terrain_view()
			_refresh_terrain_panel()
		"Vegetation":
			_module_content_text.text = _build_vegetation_view()
			_refresh_scatter_family_panel("vegetation")
		"Rocks":
			_module_content_text.text = _build_rocks_view()
			_refresh_scatter_family_panel("rocks")
		"Biome":
			_module_content_text.text = _build_biome_view()
			_refresh_biome_panel()
		"Compile":
			_module_content_text.text = _build_compile_view()
		_:
			_module_content_text.text = _build_overview()


func _sync_materials_pressed() -> void:
	if _database_service == null:
		return
	var scene_root := _editor_interface.get_edited_scene_root() if _editor_interface != null else null
	if scene_root == null:
		_append_report("Material sync skipped: no edited scene is open.")
		return
	var status: Dictionary = _database_service.call("refresh_status")
	if not bool(status.get("schema_ready", false)):
		_append_report("Material sync skipped: authoring database schema is not ready.")
		return
	var index: Dictionary = _material_index_service.call("build_scene_material_index", scene_root)
	var repo := MaterialProfileRepositoryScript.new(_database_service)
	var report: Dictionary = repo.call("upsert_scene_material_profiles", index)
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_module_view()
	if bool(report.get("ok", false)):
		_append_report(
			"Material sync complete for %s: %d external profiles written, %d built-in materials skipped." %
			[
				String(index.get("scene_name", scene_root.name)),
				int(report.get("processed_count", 0)),
				int(report.get("skipped_builtin_count", 0)),
			]
		)
	else:
		_append_report("Material sync failed: %s" % String(report.get("error", "Unknown error.")))


func _import_selected_materials_pressed() -> void:
	var selection := _get_filesystem_selection()
	if selection.is_empty():
		_append_report("Material intake skipped: select material files or folders in the FileSystem dock first.")
		return
	intake_material_paths(selection)


func _import_selected_assets_pressed() -> void:
	var selection := _get_filesystem_selection()
	if selection.is_empty():
		_append_report("Asset intake skipped: select files or folders in the FileSystem dock first.")
		return
	intake_asset_paths(selection, _asset_recursive_check.button_pressed if _asset_recursive_check != null else true)


func intake_asset_paths(paths: PackedStringArray, recursive_directories: bool = true) -> Dictionary:
	if _database_service == null:
		var unavailable := {"ok": false, "error": "Database service unavailable.", "processed_count": 0}
		_append_report("Asset intake skipped: database service unavailable.")
		return unavailable
	var status: Dictionary = _database_service.call("refresh_status")
	if not bool(status.get("schema_ready", false)):
		var schema_missing := {"ok": false, "error": "Authoring database schema is not ready.", "processed_count": 0}
		_append_report("Asset intake skipped: authoring database schema is not ready.")
		return schema_missing
	var repo := AssetRepositoryScript.new(_database_service)
	var link_entity_id := _option_button_selected_metadata(_asset_link_entity_option)
	var link_asset_slot := _asset_link_slot_input.text.strip_edges() if _asset_link_slot_input != null else ""
	var owner_domain_override := _option_button_selected_metadata(_asset_owner_domain_option)
	var mark_primary := _asset_primary_check.button_pressed if _asset_primary_check != null else true
	var report: Dictionary = repo.call(
		"sync_asset_paths",
		paths,
		recursive_directories,
		owner_domain_override,
		link_entity_id,
		link_asset_slot,
		mark_primary
	)
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_module_view()
	if bool(report.get("ok", false)):
		var processed_asset_ids_any: Variant = report.get("asset_ids", PackedStringArray())
		if processed_asset_ids_any is PackedStringArray:
			var processed_asset_ids: PackedStringArray = processed_asset_ids_any
			if not processed_asset_ids.is_empty():
				_focus_asset_if_available(processed_asset_ids)
		_set_active_module("Overview", false)
		_append_report(
			"Asset intake complete: %d registered, %d linked, %d skipped, %d candidate paths." %
			[
				int(report.get("processed_count", 0)),
				int(report.get("linked_count", 0)),
				int(report.get("skipped_count", 0)),
				int(report.get("candidate_count", 0)),
			]
		)
	else:
		_append_report("Asset intake failed: %s" % String(report.get("error", "Unknown error.")))
	return report


func intake_material_paths(paths: PackedStringArray, recursive_directories: bool = true) -> Dictionary:
	if _database_service == null:
		var unavailable := {"ok": false, "error": "Database service unavailable.", "processed_count": 0}
		_append_report("Material intake skipped: database service unavailable.")
		return unavailable
	var status: Dictionary = _database_service.call("refresh_status")
	if not bool(status.get("schema_ready", false)):
		var schema_missing := {"ok": false, "error": "Authoring database schema is not ready.", "processed_count": 0}
		_append_report("Material intake skipped: authoring database schema is not ready.")
		return schema_missing
	var repo := MaterialProfileRepositoryScript.new(_database_service)
	var report: Dictionary = repo.call("sync_material_profile_paths", paths, recursive_directories)
	_refresh_db_status()
	_refresh_catalog_views()
	if bool(report.get("ok", false)):
		var processed_profile_ids_any: Variant = report.get("processed_profile_ids", PackedStringArray())
		if processed_profile_ids_any is PackedStringArray:
			_focus_material_profile_if_available(processed_profile_ids_any)
		_set_active_module("Materials", false)
		_refresh_module_view()
		_append_report(
			"Material intake complete: %d imported, %d skipped, %d candidate paths." %
			[
				int(report.get("processed_count", 0)),
				int(report.get("skipped_count", 0)),
				int(report.get("candidate_count", 0)),
			]
		)
	else:
		_refresh_module_view()
		_append_report("Material intake failed: %s" % String(report.get("error", "Unknown error.")))
	return report


func _extract_project_materials_pressed() -> void:
	if _material_extraction_running:
		_append_report("Material extraction is already running.")
		return
	_material_extraction_job = _material_extraction_tool.call(
		"create_extraction_job",
		ProjectRootsScript.SCENE_SOURCE_ROOTS,
		ProjectRootsScript.DESIGNATED_MATERIAL_ROOT,
		null,
		false
	)
	_material_extraction_running = true
	_set_material_extraction_controls_enabled(false)
	var scene_files_any: Variant = _material_extraction_job.get("scene_files", PackedStringArray())
	var scene_total: int = scene_files_any.size() if scene_files_any is PackedStringArray else 0
	_append_report(
		"Material extraction started for %d scenes from %s into %s." %
		[
			scene_total,
			", ".join(PackedStringArray(ProjectRootsScript.SCENE_SOURCE_ROOTS)),
			ProjectRootsScript.DESIGNATED_MATERIAL_ROOT,
		]
	)


func _export_runtime_data_pressed() -> void:
	if _database_service == null:
		_append_report("Runtime export skipped: database service unavailable.")
		return
	var status: Dictionary = _database_service.call("refresh_status")
	if not bool(status.get("schema_ready", false)):
		_append_report("Runtime export skipped: authoring database schema is not ready.")
		return
	var report: Dictionary = _runtime_exporter.call("export_runtime_data", _database_service)
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_module_view()
	if bool(report.get("ok", false)):
		_append_report(
			"Runtime export complete: %d assets, %d entities, %d variants -> %s and %s." %
			[
				int(report.get("asset_count", 0)),
				int(report.get("entity_count", 0)),
				int(report.get("variant_count", 0)),
				String(report.get("data_catalog_path", "")),
				String(report.get("record_export_path", "")),
			]
		)
		if _editor_interface != null and _editor_interface.get_resource_filesystem() != null:
			_editor_interface.get_resource_filesystem().scan()
	else:
		_append_report("Runtime export failed: %s" % String(report.get("error", "Unknown error.")))


func _build_overview() -> String:
	var snapshot := _context.call("as_dictionary") if _context != null and _context.has_method("as_dictionary") else {}
	var lines := PackedStringArray([
		"First slice status:",
		"- Authoring workspace shell is live.",
		"- Project-owned database adapter and migration runner are wired.",
		"- Database foundations now follow the taxonomy-first direction from docs/db-structure.md.",
		"- Generic entity and variant records can now be authored directly from this workspace shell.",
		"- Project files can now be registered into the shared asset registry without making the filesystem itself the authority layer.",
		"- Existing docks remain authoritative for their workflows in this phase.",
		"- Materials now shares its scene index backend with the legacy Material Tracker dock.",
		"- External material profiles can be added into the authoring database manually from the workspace.",
		"- Runtime-facing JSON export now writes from the authoring DB into data/runtime without rewriting runtime services.",
		"- Scene-view policy scaffolding is in place for modules that need the real 3D editor.",
		"",
		"Active scene: %s" % String(snapshot.get("active_scene_name", "<none>")),
		"Terrain targets detected: %d" % int(snapshot.get("terrain_target_count", 0)),
		"River managers detected: %d" % int(snapshot.get("river_manager_count", 0)),
	])
	var status: Dictionary = _database_service.call("refresh_status") if _database_service != null else {}
	if bool(status.get("schema_ready", false)):
		var entity_repo := EntityRepositoryScript.new(_database_service)
		var binding_repo := SceneBindingRepositoryScript.new(_database_service)
		lines.append("")
		lines.append("Foundation tables:")
		lines.append("- Entities: %d" % int(entity_repo.call("count_entities")))
		lines.append("- Assets: %d" % int(entity_repo.call("count_assets")))
		lines.append("- Variants: %d" % int(entity_repo.call("count_variants")))
		lines.append("- Scene bindings: %d" % int(binding_repo.call("count_scene_bindings")))
		lines.append("")
		lines.append("Runtime export targets:")
		lines.append("- Catalog: %s" % ProjectRootsScript.RUNTIME_DATA_CATALOG_PATH)
		lines.append("- Records: %s" % ProjectRootsScript.RUNTIME_AUTHORING_RECORDS_PATH)
	return "\n".join(lines)


func _build_biome_view() -> String:
	var status: Dictionary = _database_service.call("refresh_status") if _database_service != null else {}
	var schema_ready := bool(status.get("schema_ready", false))
	var lines := PackedStringArray()
	lines.append("Biome taxonomy scaffold.")
	lines.append("Database authoritative path: %s" % String(status.get("database_path", "")))
	lines.append("Schema ready: %s" % str(schema_ready))
	if schema_ready:
		var repo := BiomeRepositoryScript.new(_database_service)
		lines.append("Legacy biome rows: %d" % int(repo.call("count_biomes")))
		lines.append("Biome bases: %d" % int(repo.call("count_biome_bases")))
		lines.append("Composite biomes: %d" % int(repo.call("count_composite_biomes")))
		lines.append("Environment profiles: %d" % int(repo.call("count_environment_profiles")))
		lines.append("Topology profiles: %d" % int(repo.call("count_topology_profiles")))
		lines.append("Surface profiles: %d" % int(repo.call("count_terrain_surface_profiles")))
		lines.append("Terrain3D material profiles: %d" % int(repo.call("count_terrain3d_material_profiles")))
		lines.append("Terrain3D biome profiles: %d" % int(repo.call("count_terrain3d_biome_profiles")))
		lines.append("Surface spawn rules: %d" % int(repo.call("count_biome_surface_spawn_rules")))
		lines.append("Vegetation families: %d" % int(repo.call("count_vegetation_families")))
		lines.append("Rock families: %d" % int(repo.call("count_rock_families")))
		lines.append("Scatter LOD profiles: %d" % int(repo.call("count_scatter_lod_profiles")))
		lines.append("Scatter rules: %d" % int(repo.call("count_scatter_rules")))
		lines.append("")
		lines.append("Structural split:")
		lines.append("- biome bases own generalized terrain vocabulary: substrate, climate, and density axes")
		lines.append("- composite biomes own recipe-level blending/environment policy")
		lines.append("- vegetation and rock families own SemSurf-limited scatter defaults")
		lines.append("- grass is a separate surface-driven system; bush, tree, rock, and cliff scatter is persistent authoring output")
		lines.append("- legacy biomes remain migration-source rows only")
	else:
		lines.append("Initialize the database before biome taxonomy records are migrated into the workspace.")
	lines.append("")
	lines.append("Loose biome authoring is still not migrated into editable forms in this slice.")
	return "\n".join(lines)


func _build_terrain_view() -> String:
	var snapshot := _context.call("as_dictionary") if _context != null and _context.has_method("as_dictionary") else {}
	var lines := PackedStringArray([
		"Terrain semantics scaffold.",
		"Terrain targets detected: %d" % int(snapshot.get("terrain_target_count", 0)),
		"Primary terrain target: %s" % String(snapshot.get("primary_terrain_target_path", "")),
		"Scene interaction: %s" % String(snapshot.get("scene_interaction_mode", "none")),
		"",
		"Terrain3D remains the authoritative terrain substrate.",
		"Use the 3D editor for camera-only terrain inspection in this phase.",
		"Terrain3D Biome Setup now seeds the static semantic surface order automatically.",
		"Users finish Terrain3D texture/material authoring in the Terrain3D dock; the DB carries coarse floors, overlay relationships, and remembered terrain meaning.",
	])
	var status: Dictionary = _database_service.call("refresh_status") if _database_service != null else {}
	if bool(status.get("schema_ready", false)):
		var repo := BiomeRepositoryScript.new(_database_service)
		var rows: Array = repo.call("list_terrain_surface_profiles", 32, true)
		lines.append("")
		lines.append("Reserved semantic slot contract:")
		for row_any in rows:
			if row_any is Dictionary:
				var row := row_any as Dictionary
				lines.append("- %s | %s | reserved=%s | active=%s" % [
					String(row.get("semantic_slot_key", "")),
					String(row.get("display_name", "")),
					str(bool(row.get("is_reserved", false))),
					str(bool(row.get("is_active", false))),
				])
	else:
		lines.append("")
		lines.append("Initialize the database to seed the standardized semantic slot contract.")
	return "\n".join(lines)


func _build_vegetation_view() -> String:
	var snapshot := _context.call("as_dictionary") if _context != null and _context.has_method("as_dictionary") else {}
	var tools: Dictionary = snapshot.get("available_tools", {})
	var lines := PackedStringArray([
		"Vegetation families and scatter defaults.",
		"Tree Authoring available: %s" % str(bool(tools.get("tree_authoring", false))),
		"Foliage available: %s" % str(bool(tools.get("foliage", false))),
		"Autocliff available: %s" % str(bool(tools.get("autocliff", false))),
		"Scene interaction: %s" % String(snapshot.get("scene_interaction_mode", "none")),
		"",
		"Composite scene meshes will be assigned to families in the next editing pass.",
	])
	var status: Dictionary = _database_service.call("refresh_status") if _database_service != null else {}
	if bool(status.get("schema_ready", false)):
		var repo := BiomeRepositoryScript.new(_database_service)
		lines.append("")
		lines.append("Vegetation families:")
		var vegetation_rows: Array = repo.call("list_vegetation_families", 64)
		for row_any in vegetation_rows:
			if row_any is Dictionary:
				var row := row_any as Dictionary
				lines.append("- %s | SemSurf=%s | limit=%s | seed=%d | lod=%s" % [
					String(row.get("display_name", row.get("family_key", ""))),
					_csv_text_from_json_array(String(row.get("associated_semantic_surfaces_json", "[]"))),
					_csv_text_from_json_array(String(row.get("limit_semantic_surfaces_json", "[]"))),
					int(row.get("deterministic_seed", 0)),
					String(row.get("default_lod_profile_id", "")),
				])
				if _navigation_selection_kind == "vegetation_family" and String(row.get("vegetation_family_id", "")) == _selected_vegetation_family_id:
					lines.append("")
					lines.append(_build_scatter_family_detail_text(row, "vegetation"))
		lines.append("")
		lines.append("Scatter mesh profiles: %d" % int(repo.call("count_scatter_mesh_profiles", "vegetation")))
		lines.append("Scatter rules: %d" % int(repo.call("count_scatter_rules", "vegetation")))
	else:
		lines.append("")
		lines.append("Initialize the database to seed vegetation and rock scatter families.")
	return "\n".join(lines)


func _build_rocks_view() -> String:
	var snapshot := _context.call("as_dictionary") if _context != null and _context.has_method("as_dictionary") else {}
	var tools: Dictionary = snapshot.get("available_tools", {})
	var lines := PackedStringArray([
		"Rock families and scatter defaults.",
		"Autocliff available: %s" % str(bool(tools.get("autocliff", false))),
		"Scene interaction: %s" % String(snapshot.get("scene_interaction_mode", "none")),
		"",
		"Composite scene meshes will be assigned to rock families in the next editing pass.",
	])
	var status: Dictionary = _database_service.call("refresh_status") if _database_service != null else {}
	if bool(status.get("schema_ready", false)):
		var repo := BiomeRepositoryScript.new(_database_service)
		lines.append("")
		lines.append("Rock families:")
		var rock_rows: Array = repo.call("list_rock_families", 64)
		for row_any in rock_rows:
			if row_any is Dictionary:
				var row := row_any as Dictionary
				lines.append("- %s | SemSurf=%s | limit=%s | seed=%d | lod=%s" % [
					String(row.get("display_name", row.get("family_key", ""))),
					_csv_text_from_json_array(String(row.get("associated_semantic_surfaces_json", "[]"))),
					_csv_text_from_json_array(String(row.get("limit_semantic_surfaces_json", "[]"))),
					int(row.get("deterministic_seed", 0)),
					String(row.get("default_lod_profile_id", "")),
				])
				if _navigation_selection_kind == "rock_family" and String(row.get("rock_family_id", "")) == _selected_rock_family_id:
					lines.append("")
					lines.append(_build_scatter_family_detail_text(row, "rocks"))
		lines.append("")
		lines.append("Scatter mesh profiles: %d" % int(repo.call("count_scatter_mesh_profiles", "rocks")))
		lines.append("Scatter rules: %d" % int(repo.call("count_scatter_rules", "rocks")))
	else:
		lines.append("")
		lines.append("Initialize the database to seed rock scatter families.")
	return "\n".join(lines)


func _build_water_view() -> String:
	var snapshot := _context.call("as_dictionary") if _context != null and _context.has_method("as_dictionary") else {}
	var tools: Dictionary = snapshot.get("available_tools", {})
	return "\n".join([
		"Water module scaffold.",
		"Waterways available: %s" % str(bool(tools.get("waterways", false))),
		"River managers detected: %d" % int(snapshot.get("river_manager_count", 0)),
		"Primary river manager: %s" % String(snapshot.get("primary_river_manager_path", "")),
		"Scene interaction: %s" % String(snapshot.get("scene_interaction_mode", "none")),
		"",
		"Waterways remains the live spline/river authoring sidecar in this slice.",
		"The scene bridge prepares camera inspection and future river picking without enabling transforms.",
	])


func _build_materials_view() -> String:
	var scene_root := _editor_interface.get_edited_scene_root() if _editor_interface != null else null
	var summary: Dictionary = _material_index_service.call("build_scene_material_index", scene_root)
	var status: Dictionary = _database_service.call("refresh_status") if _database_service != null else {}
	var lines := PackedStringArray()
	lines.append("Materials migration foothold.")
	lines.append("Project-wide material indexing now uses canonical content roots, with scene assignment as an application tool.")
	lines.append("Authoring can assign indexed database materials directly to selected scene nodes.")
	lines.append("Scene indexing still shares the same backend as the legacy Material Tracker dock.")
	lines.append("")
	lines.append("Canonical roots:")
	lines.append("- assets: %s" % ProjectRootsScript.ASSET_ROOT)
	lines.append("- maps: %s" % ProjectRootsScript.MAP_ROOT)
	lines.append("- shader pool: %s" % ProjectRootsScript.SHADER_ROOT)
	lines.append("- designated material folder: %s" % ProjectRootsScript.DESIGNATED_MATERIAL_ROOT)
	lines.append("")
	lines.append("Unique materials: %d" % int(summary.get("unique_material_count", 0)))
	lines.append("Total instances: %d" % int(summary.get("usage_count", 0)))
	lines.append("Built-in unique: %d" % int(summary.get("builtin_material_count", 0)))
	lines.append("External unique: %d" % int(summary.get("external_material_count", 0)))
	lines.append("Scene interaction: %s" % String((_context.call("as_dictionary") if _context != null and _context.has_method("as_dictionary") else {}).get("scene_interaction_mode", "none")))
	if bool(status.get("schema_ready", false)):
		var repo := MaterialProfileRepositoryScript.new(_database_service)
		var binding_repo := SceneBindingRepositoryScript.new(_database_service)
		lines.append("Material profiles in DB: %d" % int(repo.call("count_material_profiles")))
		lines.append("Scene bindings in DB: %d" % int(binding_repo.call("count_scene_bindings")))
		var profile_rows: Array = repo.call("list_material_profiles", 512)
		var logic_counts: Dictionary = {}
		for row_any in profile_rows:
			if row_any is Dictionary:
				var row := row_any as Dictionary
				var logic_label := String(row.get("logic_label", row.get("class_name", "Other")))
				logic_counts[logic_label] = int(logic_counts.get(logic_label, 0)) + 1
		var entity_repo := EntityRepositoryScript.new(_database_service)
		lines.append("Registered entities: %d" % int(entity_repo.call("count_entities")))
		lines.append("Registered assets: %d" % int(entity_repo.call("count_assets")))
		lines.append("")
		lines.append("Material logic groups:")
		var logic_labels := PackedStringArray()
		for logic_label_any in logic_counts.keys():
			logic_labels.append(String(logic_label_any))
		logic_labels.sort()
		for logic_label in logic_labels:
			lines.append("- %s | %d material(s)" % [logic_label, int(logic_counts.get(logic_label, 0))])
	else:
		lines.append("Material profile tables not initialized yet.")
	lines.append("")
	var selected_targets := _get_selected_scene_material_targets()
	lines.append("Assignable selected nodes: %d" % selected_targets.size())
	lines.append("Extraction source roots: %s" % ", ".join(PackedStringArray(ProjectRootsScript.SCENE_SOURCE_ROOTS)))
	if _navigation_selection_kind == "material_profile" and not _selected_material_profile_id.is_empty():
		lines.append("Selected DB material: %s" % _selected_material_profile_id)
	elif _navigation_selection_kind == "material_logic_group":
		lines.append("Selected logic group: %s" % _navigation_selection_id)
	lines.append("")
	lines.append("Scene materials:")
	var material_rows: Array = summary.get("materials", [])
	var max_rows := mini(material_rows.size(), 12)
	for index in range(max_rows):
		var entry: Dictionary = material_rows[index]
		var source_kind := "built-in" if bool(entry.get("builtin", false)) else "external"
		lines.append("- %s | %s | %s instance(s)" % [String(entry.get("display_name", "")), source_kind, str(entry.get("usage_count", 0))])
	if bool(status.get("schema_ready", false)):
		lines.append("")
		lines.append("Stored material profiles:")
		var repo := MaterialProfileRepositoryScript.new(_database_service)
		var profile_rows: Array = repo.call("list_material_profiles", 12)
		for row in profile_rows:
			if row is Dictionary:
				var row_dict := row as Dictionary
				lines.append(
					"- %s | %s | %s usage(s) | %s" %
					[
						String(row_dict.get("display_name", "")),
						String(row_dict.get("logic_label", row_dict.get("class_name", ""))),
						str(int(row_dict.get("last_usage_count", 0))),
						String(row_dict.get("resource_path", "")),
					]
				)
	return "\n".join(lines)


func _build_compile_view() -> String:
	var status: Dictionary = _database_service.call("refresh_status") if _database_service != null else {}
	var lines := PackedStringArray([
		"Compile scaffold.",
		"Database schema ready: %s" % str(bool(status.get("schema_ready", false))),
		"Runtime data root: %s" % ProjectRootsScript.RUNTIME_DATA_ROOT,
		"Data catalog target: %s" % ProjectRootsScript.RUNTIME_DATA_CATALOG_PATH,
		"Authoring records target: %s" % ProjectRootsScript.RUNTIME_AUTHORING_RECORDS_PATH,
	])
	if bool(status.get("schema_ready", false)):
		var asset_repo := AssetRepositoryScript.new(_database_service)
		var entity_repo := EntityRepositoryScript.new(_database_service)
		var binding_repo := SceneBindingRepositoryScript.new(_database_service)
		lines.append("")
		lines.append("Current DB counts:")
		lines.append("- Assets: %d" % int(asset_repo.call("count_assets")))
		lines.append("- Entities: %d" % int(entity_repo.call("count_entities")))
		lines.append("- Variants: %d" % int(entity_repo.call("count_variants")))
		lines.append("- Scene bindings: %d" % int(binding_repo.call("count_scene_bindings")))
		lines.append("")
		lines.append("Use `Export Runtime Data` to emit runtime-facing JSON from the current authoring DB snapshot.")
	else:
		lines.append("")
		lines.append("Initialize the database before exporting runtime-facing data.")
	return "\n".join(lines)


func _build_overview_catalog_panel() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 420)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(root)

	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = FORM_PANEL_MIN_WIDTH
	root.add_child(split)

	var forms_panel := VBoxContainer.new()
	forms_panel.custom_minimum_size = Vector2(FORM_PANEL_MIN_WIDTH, 0)
	forms_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(forms_panel)

	_overview_forms_tabs = TabContainer.new()
	_overview_forms_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_overview_forms_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	forms_panel.add_child(_overview_forms_tabs)

	var entity_panel := VBoxContainer.new()
	entity_panel.name = "Base"
	entity_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_overview_forms_tabs.add_child(entity_panel)

	var entity_label := Label.new()
	entity_label.text = "Base Entities"
	entity_panel.add_child(entity_label)

	_entity_id_input = LineEdit.new()
	_entity_id_input.placeholder_text = "entity_id"
	entity_panel.add_child(_entity_id_input)

	_entity_domain_input = LineEdit.new()
	_entity_domain_input.placeholder_text = "domain"
	entity_panel.add_child(_entity_domain_input)

	_entity_name_input = LineEdit.new()
	_entity_name_input.placeholder_text = "display name"
	entity_panel.add_child(_entity_name_input)

	_entity_status_option = OptionButton.new()
	_entity_status_option.add_item("Draft")
	_entity_status_option.set_item_metadata(0, "draft")
	entity_panel.add_child(_entity_status_option)

	_entity_description_input = TextEdit.new()
	_entity_description_input.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	entity_panel.add_child(_entity_description_input)

	var entity_button_row := HBoxContainer.new()
	entity_panel.add_child(entity_button_row)

	var save_entity_button := Button.new()
	save_entity_button.text = "Save Base Entity"
	save_entity_button.pressed.connect(_save_entity_pressed)
	entity_button_row.add_child(save_entity_button)

	var clear_entity_button := Button.new()
	clear_entity_button.text = "Clear"
	clear_entity_button.pressed.connect(_clear_entity_form)
	entity_button_row.add_child(clear_entity_button)

	var variant_panel := VBoxContainer.new()
	variant_panel.name = "Variant"
	variant_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_overview_forms_tabs.add_child(variant_panel)

	var variant_label := Label.new()
	variant_label.text = "Record Variants"
	variant_panel.add_child(variant_label)

	_variant_base_option = OptionButton.new()
	_variant_base_option.add_item("Base Record")
	_variant_base_option.set_item_metadata(0, "")
	variant_panel.add_child(_variant_base_option)

	_variant_key_input = LineEdit.new()
	_variant_key_input.placeholder_text = "variant_key"
	variant_panel.add_child(_variant_key_input)

	_variant_name_input = LineEdit.new()
	_variant_name_input.placeholder_text = "variant display name"
	variant_panel.add_child(_variant_name_input)

	_variant_status_option = OptionButton.new()
	_variant_status_option.add_item("Draft")
	_variant_status_option.set_item_metadata(0, "draft")
	variant_panel.add_child(_variant_status_option)

	_variant_priority_input = SpinBox.new()
	_variant_priority_input.min_value = 0
	_variant_priority_input.max_value = 9999
	_variant_priority_input.step = 1
	_variant_priority_input.prefix = "Priority "
	variant_panel.add_child(_variant_priority_input)

	_variant_description_input = TextEdit.new()
	_variant_description_input.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	variant_panel.add_child(_variant_description_input)

	var variant_button_row := HBoxContainer.new()
	variant_panel.add_child(variant_button_row)

	var use_selected_base_button := Button.new()
	use_selected_base_button.text = "Use Selected Base"
	use_selected_base_button.pressed.connect(_use_selected_base_pressed)
	variant_button_row.add_child(use_selected_base_button)

	var save_variant_button := Button.new()
	save_variant_button.text = "Save Variant"
	save_variant_button.pressed.connect(_save_variant_pressed)
	variant_button_row.add_child(save_variant_button)

	var clear_variant_button := Button.new()
	clear_variant_button.text = "Clear"
	clear_variant_button.pressed.connect(_clear_variant_form)
	variant_button_row.add_child(clear_variant_button)

	var asset_panel := VBoxContainer.new()
	asset_panel.name = "Assets"
	asset_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_overview_forms_tabs.add_child(asset_panel)

	var asset_label := Label.new()
	asset_label.text = "Asset Registry Intake"
	asset_panel.add_child(asset_label)

	_asset_link_entity_option = OptionButton.new()
	_asset_link_entity_option.add_item("Linked Entity")
	_asset_link_entity_option.set_item_metadata(0, "")
	asset_panel.add_child(_asset_link_entity_option)

	_asset_link_slot_input = LineEdit.new()
	_asset_link_slot_input.placeholder_text = "optional asset_slot"
	asset_panel.add_child(_asset_link_slot_input)

	_asset_owner_domain_option = OptionButton.new()
	_asset_owner_domain_option.add_item("Owner Domain Override")
	_asset_owner_domain_option.set_item_metadata(0, "")
	asset_panel.add_child(_asset_owner_domain_option)

	_asset_recursive_check = CheckBox.new()
	_asset_recursive_check.text = "Recurse selected folders"
	_asset_recursive_check.button_pressed = true
	asset_panel.add_child(_asset_recursive_check)

	_asset_primary_check = CheckBox.new()
	_asset_primary_check.text = "Mark first linked asset as primary"
	_asset_primary_check.button_pressed = true
	asset_panel.add_child(_asset_primary_check)

	var asset_button_row := HBoxContainer.new()
	asset_panel.add_child(asset_button_row)

	var asset_use_selected_base_button := Button.new()
	asset_use_selected_base_button.text = "Use Selected Base"
	asset_use_selected_base_button.pressed.connect(_use_selected_base_for_asset_pressed)
	asset_button_row.add_child(asset_use_selected_base_button)

	var asset_add_selection_button := Button.new()
	asset_add_selection_button.text = "Add FileSystem Selection"
	asset_add_selection_button.pressed.connect(_import_selected_assets_pressed)
	asset_button_row.add_child(asset_add_selection_button)

	var preview_panel := VBoxContainer.new()
	preview_panel.custom_minimum_size = Vector2(PREVIEW_PANEL_MIN_WIDTH, 0)
	preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(preview_panel)

	var preview_label := Label.new()
	preview_label.text = "Selected Preview"
	preview_panel.add_child(preview_label)

	_catalog_preview_status_label = Label.new()
	_catalog_preview_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_panel.add_child(_catalog_preview_status_label)

	_catalog_preview_texture = TextureRect.new()
	_catalog_preview_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_catalog_preview_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_catalog_preview_texture.custom_minimum_size = Vector2(0, 180)
	_catalog_preview_texture.visible = false
	preview_panel.add_child(_catalog_preview_texture)

	_catalog_preview_scene_container = SubViewportContainer.new()
	_catalog_preview_scene_container.stretch = true
	_catalog_preview_scene_container.custom_minimum_size = Vector2(0, 220)
	_catalog_preview_scene_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalog_preview_scene_container.visible = false
	preview_panel.add_child(_catalog_preview_scene_container)

	_catalog_preview_scene_viewport = SubViewport.new()
	_catalog_preview_scene_viewport.disable_3d = false
	_catalog_preview_scene_viewport.gui_disable_input = true
	_catalog_preview_scene_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_catalog_preview_scene_viewport.size = Vector2i(640, 360)
	_catalog_preview_scene_viewport.transparent_bg = true
	_catalog_preview_scene_container.add_child(_catalog_preview_scene_viewport)

	_catalog_preview_scene_root = Node3D.new()
	_catalog_preview_scene_viewport.add_child(_catalog_preview_scene_root)

	_catalog_preview_scene_anchor = Node3D.new()
	_catalog_preview_scene_root.add_child(_catalog_preview_scene_anchor)

	_catalog_preview_scene_camera = Camera3D.new()
	_catalog_preview_scene_camera.look_at_from_position(Vector3(0.0, 0.6, 3.0), Vector3.ZERO, Vector3.UP)
	_catalog_preview_scene_root.add_child(_catalog_preview_scene_camera)

	_catalog_preview_scene_light = DirectionalLight3D.new()
	_catalog_preview_scene_light.rotation_degrees = Vector3(-38.0, -30.0, 0.0)
	_catalog_preview_scene_light.light_energy = 2.2
	_catalog_preview_scene_root.add_child(_catalog_preview_scene_light)

	_catalog_preview_text = TextEdit.new()
	_catalog_preview_text.editable = false
	_catalog_preview_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_catalog_preview_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_panel.add_child(_catalog_preview_text)

	return panel


func _build_database_panel() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 420)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(root)

	_database_tabs = TabContainer.new()
	_database_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_database_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_database_tabs)

	var workspace_tab := VBoxContainer.new()
	workspace_tab.name = "Workspace"
	workspace_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	workspace_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_database_tabs.add_child(workspace_tab)
	_database_workspace_tab = workspace_tab

	_database_workspace_text = TextEdit.new()
	_database_workspace_text.editable = false
	_database_workspace_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_database_workspace_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	workspace_tab.add_child(_database_workspace_text)

	var status_tab := VBoxContainer.new()
	status_tab.name = "Database"
	status_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_database_tabs.add_child(status_tab)
	_database_status_tab = status_tab

	_db_status_text = TextEdit.new()
	_db_status_text.editable = false
	_db_status_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_db_status_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	status_tab.add_child(_db_status_text)

	var context_tab := VBoxContainer.new()
	context_tab.name = "Context"
	context_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	context_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_database_tabs.add_child(context_tab)
	_database_context_tab = context_tab

	_context_text = TextEdit.new()
	_context_text.editable = false
	_context_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_context_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	context_tab.add_child(_context_text)

	var bindings_tab := VBoxContainer.new()
	bindings_tab.name = "Bindings"
	bindings_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bindings_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_database_tabs.add_child(bindings_tab)
	_database_bindings_tab = bindings_tab

	var bindings_hint := Label.new()
	bindings_hint.text = "Scene bindings"
	bindings_hint.tooltip_text = "Inspect DB-backed scene bindings. These are applied to the open scene session and remain explicit by scene path and node path."
	bindings_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bindings_tab.add_child(bindings_hint)

	_database_bindings_text = TextEdit.new()
	_database_bindings_text.editable = false
	_database_bindings_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_database_bindings_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bindings_tab.add_child(_database_bindings_text)

	var actions_tab := VBoxContainer.new()
	actions_tab.name = "Actions"
	actions_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_database_tabs.add_child(actions_tab)
	_database_actions_tab = actions_tab

	var action_hint := Label.new()
	action_hint.text = "DB actions"
	action_hint.tooltip_text = "Keep database and asset-registry operations here. Workflow modules consume the resulting records."
	action_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	actions_tab.add_child(action_hint)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions_tab.add_child(grid)

	_refresh_context_button = Button.new()
	_refresh_context_button.text = "Refresh Context"
	_refresh_context_button.pressed.connect(_refresh_context_pressed)
	grid.add_child(_refresh_context_button)

	_refresh_db_button = Button.new()
	_refresh_db_button.text = "Refresh DB Status"
	_refresh_db_button.pressed.connect(_refresh_db_status)
	grid.add_child(_refresh_db_button)

	var apply_scene_bindings_button := Button.new()
	apply_scene_bindings_button.text = "Apply Current Scene Bindings"
	apply_scene_bindings_button.pressed.connect(_apply_current_scene_bindings_pressed)
	grid.add_child(apply_scene_bindings_button)

	_initialize_db_button = Button.new()
	_initialize_db_button.text = "Initialize Database"
	_initialize_db_button.pressed.connect(_initialize_database_pressed)
	grid.add_child(_initialize_db_button)

	_export_runtime_data_button = Button.new()
	_export_runtime_data_button.text = "Export Runtime Data"
	_export_runtime_data_button.pressed.connect(_export_runtime_data_pressed)
	grid.add_child(_export_runtime_data_button)

	_refresh_materials_button = Button.new()
	_refresh_materials_button.text = "Refresh Materials"
	_refresh_materials_button.pressed.connect(_refresh_materials_pressed)
	grid.add_child(_refresh_materials_button)

	_sync_materials_button = Button.new()
	_sync_materials_button.text = "Sync Scene Materials"
	_sync_materials_button.pressed.connect(_sync_materials_pressed)
	grid.add_child(_sync_materials_button)

	_import_selected_assets_button = Button.new()
	_import_selected_assets_button.text = "Add Assets To Registry"
	_import_selected_assets_button.pressed.connect(_import_selected_assets_pressed)
	grid.add_child(_import_selected_assets_button)

	_import_selected_materials_button = Button.new()
	_import_selected_materials_button.text = "Add Materials To DB"
	_import_selected_materials_button.pressed.connect(_import_selected_materials_pressed)
	grid.add_child(_import_selected_materials_button)

	_extract_project_materials_button = Button.new()
	_extract_project_materials_button.text = "Extract Scene Materials"
	_extract_project_materials_button.pressed.connect(_extract_project_materials_pressed)
	grid.add_child(_extract_project_materials_button)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	actions_tab.add_child(spacer)

	return panel


func _build_biome_panel() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 420)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(root)

	var hint := Label.new()
	hint.text = "Biome bases define substrate behavior. Composite biomes combine those bases into terrain-generation recipes. Environment profiles provide reusable climate context."
	hint.tooltip_text = "Biome bases define substrate behavior. Composite biomes combine those bases into terrain-generation recipes. Environment profiles provide reusable climate context."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(hint)

	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = FORM_PANEL_MIN_WIDTH
	root.add_child(split)

	var forms_panel := VBoxContainer.new()
	forms_panel.custom_minimum_size = Vector2(FORM_PANEL_MIN_WIDTH, 0)
	forms_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(forms_panel)

	_biome_tabs = TabContainer.new()
	_biome_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_biome_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	forms_panel.add_child(_biome_tabs)

	var base_scroll := ScrollContainer.new()
	base_scroll.name = "Bases"
	base_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_biome_tabs.add_child(base_scroll)

	var base_panel := VBoxContainer.new()
	base_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	base_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_scroll.add_child(base_panel)

	var base_label := Label.new()
	base_label.text = "Biome Bases"
	base_panel.add_child(base_label)

	_biome_base_id_input = LineEdit.new()
	_biome_base_id_input.placeholder_text = "biome_base_id"
	base_panel.add_child(_biome_base_id_input)

	_biome_base_name_input = LineEdit.new()
	_biome_base_name_input.placeholder_text = "display name"
	base_panel.add_child(_biome_base_name_input)

	_biome_base_temperature_option = OptionButton.new()
	_biome_base_temperature_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_panel.add_child(_biome_base_temperature_option)

	_biome_base_moisture_option = OptionButton.new()
	_biome_base_moisture_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_panel.add_child(_biome_base_moisture_option)

	_biome_base_density_option = OptionButton.new()
	_biome_base_density_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_panel.add_child(_biome_base_density_option)

	_biome_base_substrate_option = OptionButton.new()
	_biome_base_substrate_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_panel.add_child(_biome_base_substrate_option)

	_biome_base_surface_family_option = OptionButton.new()
	_biome_base_surface_family_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_panel.add_child(_biome_base_surface_family_option)

	_biome_base_allowed_slots_list = _create_semantic_surface_check_list()
	base_panel.add_child(_biome_base_allowed_slots_list)

	_biome_base_environment_list = _create_metadata_check_list()
	_biome_base_environment_list.custom_minimum_size = Vector2(0, 120)
	base_panel.add_child(_biome_base_environment_list)

	_biome_base_topology_option = OptionButton.new()
	_biome_base_topology_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_panel.add_child(_biome_base_topology_option)

	_biome_base_grass_check = CheckBox.new()
	_biome_base_grass_check.text = "Allows grass filler"
	base_panel.add_child(_biome_base_grass_check)

	_biome_base_rocks_check = CheckBox.new()
	_biome_base_rocks_check.text = "Allows simple rocks"
	base_panel.add_child(_biome_base_rocks_check)

	_biome_base_status_option = OptionButton.new()
	_biome_base_status_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	base_panel.add_child(_biome_base_status_option)

	_biome_base_notes_input = TextEdit.new()
	_biome_base_notes_input.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	base_panel.add_child(_biome_base_notes_input)

	var base_actions := HBoxContainer.new()
	base_panel.add_child(base_actions)

	var clone_base_button := Button.new()
	clone_base_button.text = "Clone"
	clone_base_button.pressed.connect(_clone_selected_biome_base_pressed)
	base_actions.add_child(clone_base_button)

	var seed_base_button := Button.new()
	seed_base_button.text = "Use Core Slots"
	seed_base_button.pressed.connect(_seed_biome_base_core_slots_pressed)
	base_actions.add_child(seed_base_button)

	var clear_base_button := Button.new()
	clear_base_button.text = "Clear"
	clear_base_button.pressed.connect(_clear_biome_base_form)
	base_actions.add_child(clear_base_button)

	var composite_scroll := ScrollContainer.new()
	composite_scroll.name = "Composites"
	composite_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	composite_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_biome_tabs.add_child(composite_scroll)

	var composite_panel := VBoxContainer.new()
	composite_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	composite_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	composite_scroll.add_child(composite_panel)

	var composite_label := Label.new()
	composite_label.text = "Composite Biomes"
	composite_panel.add_child(composite_label)

	_composite_biome_id_input = LineEdit.new()
	_composite_biome_id_input.placeholder_text = "composite_biome_id"
	composite_panel.add_child(_composite_biome_id_input)

	_composite_biome_name_input = LineEdit.new()
	_composite_biome_name_input.placeholder_text = "display name"
	composite_panel.add_child(_composite_biome_name_input)

	_composite_biome_blend_policy_option = OptionButton.new()
	_composite_biome_blend_policy_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	composite_panel.add_child(_composite_biome_blend_policy_option)

	_composite_biome_environment_option = OptionButton.new()
	_composite_biome_environment_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	composite_panel.add_child(_composite_biome_environment_option)

	_composite_biome_status_option = OptionButton.new()
	_composite_biome_status_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	composite_panel.add_child(_composite_biome_status_option)

	_composite_biome_notes_input = TextEdit.new()
	_composite_biome_notes_input.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	composite_panel.add_child(_composite_biome_notes_input)

	var composite_actions := HBoxContainer.new()
	composite_panel.add_child(composite_actions)

	var clone_composite_button := Button.new()
	clone_composite_button.text = "Clone"
	clone_composite_button.pressed.connect(_clone_selected_composite_biome_pressed)
	composite_actions.add_child(clone_composite_button)

	var clear_composite_button := Button.new()
	clear_composite_button.text = "Clear"
	clear_composite_button.pressed.connect(_clear_composite_biome_form)
	composite_actions.add_child(clear_composite_button)

	var member_label := Label.new()
	member_label.text = "Composite Members"
	composite_panel.add_child(member_label)

	_composite_member_base_option = OptionButton.new()
	_composite_member_base_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	composite_panel.add_child(_composite_member_base_option)

	_composite_member_role_option = OptionButton.new()
	_composite_member_role_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	composite_panel.add_child(_composite_member_role_option)

	_composite_member_weight_input = SpinBox.new()
	_composite_member_weight_input.min_value = 0.0
	_composite_member_weight_input.max_value = 1000.0
	_composite_member_weight_input.step = 0.1
	_composite_member_weight_input.value = 1.0
	_composite_member_weight_input.prefix = "Weight "
	composite_panel.add_child(_composite_member_weight_input)

	_composite_member_priority_input = SpinBox.new()
	_composite_member_priority_input.min_value = -9999
	_composite_member_priority_input.max_value = 9999
	_composite_member_priority_input.step = 1
	_composite_member_priority_input.prefix = "Priority "
	composite_panel.add_child(_composite_member_priority_input)

	_composite_member_notes_input = LineEdit.new()
	_composite_member_notes_input.placeholder_text = "member notes"
	composite_panel.add_child(_composite_member_notes_input)

	var member_actions := HBoxContainer.new()
	composite_panel.add_child(member_actions)

	var use_selected_base_button := Button.new()
	use_selected_base_button.text = "Use Selected Base"
	use_selected_base_button.pressed.connect(_use_selected_biome_base_for_member_pressed)
	member_actions.add_child(use_selected_base_button)

	var remove_member_button := Button.new()
	remove_member_button.text = "Remove Member"
	remove_member_button.pressed.connect(_remove_composite_member_pressed)
	member_actions.add_child(remove_member_button)

	var environment_scroll := ScrollContainer.new()
	environment_scroll.name = "Environments"
	environment_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	environment_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_biome_tabs.add_child(environment_scroll)

	var environment_panel := VBoxContainer.new()
	environment_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	environment_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	environment_scroll.add_child(environment_panel)

	var environment_label := Label.new()
	environment_label.text = "Environment Profiles"
	environment_panel.add_child(environment_label)

	_environment_profile_id_input = LineEdit.new()
	_environment_profile_id_input.placeholder_text = "environment_profile_id"
	environment_panel.add_child(_environment_profile_id_input)

	_environment_profile_name_input = LineEdit.new()
	_environment_profile_name_input.placeholder_text = "display name"
	environment_panel.add_child(_environment_profile_name_input)

	_environment_profile_temperature_option = OptionButton.new()
	_environment_profile_temperature_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	environment_panel.add_child(_environment_profile_temperature_option)

	_environment_profile_humidity_option = OptionButton.new()
	_environment_profile_humidity_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	environment_panel.add_child(_environment_profile_humidity_option)

	_environment_profile_resolver_tags_list = _create_metadata_check_list()
	_environment_profile_resolver_tags_list.custom_minimum_size = Vector2(0, 96)
	environment_panel.add_child(_environment_profile_resolver_tags_list)

	_environment_profile_status_option = OptionButton.new()
	_environment_profile_status_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	environment_panel.add_child(_environment_profile_status_option)

	_environment_profile_notes_input = TextEdit.new()
	_environment_profile_notes_input.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	environment_panel.add_child(_environment_profile_notes_input)

	var environment_actions := HBoxContainer.new()
	environment_panel.add_child(environment_actions)

	var clone_environment_button := Button.new()
	clone_environment_button.text = "Clone"
	clone_environment_button.pressed.connect(_clone_selected_environment_profile_pressed)
	environment_actions.add_child(clone_environment_button)

	var clear_environment_button := Button.new()
	clear_environment_button.text = "Clear"
	clear_environment_button.pressed.connect(_clear_environment_profile_form)
	environment_actions.add_child(clear_environment_button)

	var detail_panel := VBoxContainer.new()
	detail_panel.custom_minimum_size = Vector2(DETAIL_PANEL_MIN_WIDTH, 0)
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(detail_panel)

	var detail_label := Label.new()
	detail_label.text = "Biome Details"
	detail_panel.add_child(detail_label)

	_biome_base_detail_text = TextEdit.new()
	_biome_base_detail_text.editable = false
	_biome_base_detail_text.custom_minimum_size = Vector2(0, DETAIL_SUMMARY_MIN_HEIGHT)
	_biome_base_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_biome_base_detail_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	detail_panel.add_child(_biome_base_detail_text)

	_composite_detail_text = TextEdit.new()
	_composite_detail_text.editable = false
	_composite_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_composite_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_composite_detail_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	detail_panel.add_child(_composite_detail_text)

	_environment_profile_detail_text = TextEdit.new()
	_environment_profile_detail_text.editable = false
	_environment_profile_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_environment_profile_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_environment_profile_detail_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	detail_panel.add_child(_environment_profile_detail_text)

	return panel


func _build_terrain_panel() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 420)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(root)

	var hint := Label.new()
	hint.text = "Semantic surfaces define meaning. Terrain3D families and variants resolve that meaning into slot-ready materials. Mappings connect biome logic to those families."
	hint.tooltip_text = "Semantic surfaces define meaning. Terrain3D families and variants resolve that meaning into slot-ready materials. Mappings connect biome logic to those families."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(hint)

	_terrain_target_status_label = Label.new()
	_terrain_target_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_terrain_target_status_label)

	var target_tab := VBoxContainer.new()
	target_tab.name = "Linked Targets"
	target_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_terrain_target_mode_panel = target_tab
	root.add_child(target_tab)

	var split := HSplitContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = TERRAIN_CONTROLS_MIN_WIDTH
	target_tab.add_child(split)

	var controls_scroll := ScrollContainer.new()
	controls_scroll.custom_minimum_size = Vector2(TERRAIN_CONTROLS_MIN_WIDTH, 0)
	controls_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(controls_scroll)

	var controls := VBoxContainer.new()
	controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_scroll.add_child(controls)

	var target_label := Label.new()
	target_label.text = "Terrain Target"
	target_label.tooltip_text = "Linked Terrain3D targets available for capture, assignment, and slot-binding work."
	controls.add_child(target_label)

	_terrain_target_option = OptionButton.new()
	_terrain_target_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terrain_target_option.item_selected.connect(_terrain_target_selected)
	controls.add_child(_terrain_target_option)

	var slot_list_label := Label.new()
	slot_list_label.text = "Detected Slots"
	slot_list_label.tooltip_text = "Texture slots detected on the selected Terrain3D target."
	controls.add_child(slot_list_label)

	_terrain_slot_list = ItemList.new()
	_terrain_slot_list.custom_minimum_size = Vector2(0, 128)
	_terrain_slot_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terrain_slot_list.item_selected.connect(_terrain_slot_list_selected)
	controls.add_child(_terrain_slot_list)

	_terrain_slot_index_input = SpinBox.new()
	_terrain_slot_index_input.min_value = 0
	_terrain_slot_index_input.max_value = 255
	_terrain_slot_index_input.step = 1
	_terrain_slot_index_input.prefix = "Slot "
	_terrain_slot_index_input.editable = false
	_terrain_slot_index_input.value_changed.connect(_terrain_slot_index_changed)
	controls.add_child(_terrain_slot_index_input)

	_terrain_surface_profile_option = OptionButton.new()
	_terrain_surface_profile_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terrain_surface_profile_option.disabled = true
	controls.add_child(_terrain_surface_profile_option)

	_terrain_binding_notes_input = LineEdit.new()
	_terrain_binding_notes_input.placeholder_text = "setup notes"
	_terrain_binding_notes_input.editable = false
	controls.add_child(_terrain_binding_notes_input)

	var profile_label := Label.new()
	profile_label.text = "Biome Surface Set"
	profile_label.tooltip_text = "Reusable Terrain3D slot/material/SemSurf binding set for the selected target."
	controls.add_child(profile_label)

	_terrain_biome_profile_option = OptionButton.new()
	_terrain_biome_profile_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terrain_biome_profile_option.item_selected.connect(_terrain_surface_set_selected)
	controls.add_child(_terrain_biome_profile_option)

	_terrain_surface_set_id_input = LineEdit.new()
	_terrain_surface_set_id_input.placeholder_text = "surface_set_id"
	_terrain_surface_set_id_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(_terrain_surface_set_id_input)

	_terrain_surface_set_name_input = LineEdit.new()
	_terrain_surface_set_name_input.placeholder_text = "surface set display name"
	_terrain_surface_set_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(_terrain_surface_set_name_input)

	var actions := HBoxContainer.new()
	controls.add_child(actions)

	var use_primary_target_button := Button.new()
	use_primary_target_button.text = "Use Primary Terrain"
	use_primary_target_button.tooltip_text = "Pick the current primary Terrain3D target from authoring context."
	use_primary_target_button.pressed.connect(_use_primary_terrain_target_pressed)
	actions.add_child(use_primary_target_button)

	var capture_surface_set_new_button := Button.new()
	capture_surface_set_new_button.text = "Capture As New"
	capture_surface_set_new_button.tooltip_text = "Capture the selected Terrain3D target's current texture-slot state into a new reusable set using the id and name fields."
	capture_surface_set_new_button.pressed.connect(_capture_terrain_surface_set_as_new_pressed)
	actions.add_child(capture_surface_set_new_button)

	var capture_surface_set_overwrite_button := Button.new()
	capture_surface_set_overwrite_button.text = "Capture Overwrite"
	capture_surface_set_overwrite_button.tooltip_text = "Overwrite the selected biome surface set with the current Terrain3D target's texture-slot state."
	capture_surface_set_overwrite_button.pressed.connect(_capture_terrain_surface_set_overwrite_pressed)
	actions.add_child(capture_surface_set_overwrite_button)

	var clone_surface_set_button := Button.new()
	clone_surface_set_button.text = "Clone Set"
	clone_surface_set_button.tooltip_text = "Duplicate the selected biome surface set into a new DB record."
	clone_surface_set_button.pressed.connect(_clone_selected_terrain_surface_set_pressed)
	actions.add_child(clone_surface_set_button)

	var new_surface_set_button := Button.new()
	new_surface_set_button.text = "New Set"
	new_surface_set_button.tooltip_text = "Clear the set form to author a new biome surface set."
	new_surface_set_button.pressed.connect(_clear_terrain_surface_set_fields)
	actions.add_child(new_surface_set_button)

	var apply_profile_button := Button.new()
	apply_profile_button.text = "Assign Set To Terrain"
	apply_profile_button.tooltip_text = "Apply the selected biome surface set back onto the active Terrain3D target."
	apply_profile_button.pressed.connect(_apply_selected_terrain3d_profile_pressed)
	actions.add_child(apply_profile_button)

	_terrain_binding_detail_text = TextEdit.new()
	_terrain_binding_detail_text.editable = false
	_terrain_binding_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terrain_binding_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_terrain_binding_detail_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	split.add_child(_terrain_binding_detail_text)

	var surface_tab := VBoxContainer.new()
	surface_tab.name = "Semantic Surface Editor"
	surface_tab.visible = false
	surface_tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_surface_profile_mode_panel = surface_tab
	root.add_child(surface_tab)

	var surface_hint := Label.new()
	surface_hint.text = "Coarse semantic surfaces and family/state relationships"
	surface_hint.tooltip_text = "Semantic surfaces stay coarse. Saved floors are grass/dirt/sand; ordinary wet/dry response should come from Terrain3D wetness/color, while underwater, rock, and snow stay in overlays and derived masks."
	surface_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	surface_tab.add_child(surface_hint)

	_terrain_surface_editor_tabs = TabContainer.new()
	_terrain_surface_editor_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terrain_surface_editor_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	surface_tab.add_child(_terrain_surface_editor_tabs)

	_build_surface_profile_editor_tab(_terrain_surface_editor_tabs)
	_build_surface_family_editor_tab(_terrain_surface_editor_tabs)
	_build_surface_variant_editor_tab(_terrain_surface_editor_tabs)
	_build_surface_mapping_editor_tab(_terrain_surface_editor_tabs)
	_build_surface_detail_editor_tab(_terrain_surface_editor_tabs)

	return panel


func _build_surface_profile_editor_tab(parent: TabContainer) -> void:
	var surface_split := HSplitContainer.new()
	surface_split.name = "Semantic Surfaces"
	surface_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surface_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	surface_split.split_offset = FORM_PANEL_MIN_WIDTH
	parent.add_child(surface_split)

	var surface_form_scroll := ScrollContainer.new()
	surface_form_scroll.custom_minimum_size = Vector2(FORM_PANEL_MIN_WIDTH, 0)
	surface_form_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surface_form_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	surface_split.add_child(surface_form_scroll)

	var surface_form := VBoxContainer.new()
	surface_form.size_flags_vertical = Control.SIZE_EXPAND_FILL
	surface_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surface_form_scroll.add_child(surface_form)

	_surface_profile_id_input = LineEdit.new()
	_surface_profile_id_input.placeholder_text = "surface_profile_id"
	surface_form.add_child(_surface_profile_id_input)

	_surface_profile_key_input = LineEdit.new()
	_surface_profile_key_input.placeholder_text = "semantic slot key"
	surface_form.add_child(_surface_profile_key_input)

	_surface_profile_name_input = LineEdit.new()
	_surface_profile_name_input.placeholder_text = "display name"
	surface_form.add_child(_surface_profile_name_input)

	_surface_profile_category_option = OptionButton.new()
	_surface_profile_category_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_profile_category_option.tooltip_text = "Logical surface bucket used for DB-side grouping and future policy routing."
	surface_form.add_child(_surface_profile_category_option)

	_surface_profile_material_option = OptionButton.new()
	_surface_profile_material_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surface_form.add_child(_surface_profile_material_option)

	_surface_profile_surface_family_option = OptionButton.new()
	_surface_profile_surface_family_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surface_form.add_child(_surface_profile_surface_family_option)

	_surface_profile_topology_option = OptionButton.new()
	_surface_profile_topology_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surface_form.add_child(_surface_profile_topology_option)

	_surface_profile_grass_check = CheckBox.new()
	_surface_profile_grass_check.text = "Allows grass filler"
	surface_form.add_child(_surface_profile_grass_check)

	_surface_profile_rocks_check = CheckBox.new()
	_surface_profile_rocks_check.text = "Allows simple rocks"
	surface_form.add_child(_surface_profile_rocks_check)

	_surface_profile_reserved_check = CheckBox.new()
	_surface_profile_reserved_check.text = "Reserved semantic slot"
	surface_form.add_child(_surface_profile_reserved_check)

	_surface_profile_active_check = CheckBox.new()
	_surface_profile_active_check.text = "Active"
	_surface_profile_active_check.button_pressed = true
	surface_form.add_child(_surface_profile_active_check)

	_surface_profile_notes_input = TextEdit.new()
	_surface_profile_notes_input.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	surface_form.add_child(_surface_profile_notes_input)

	var surface_actions := HBoxContainer.new()
	surface_form.add_child(surface_actions)

	var use_slot_material_button := Button.new()
	use_slot_material_button.text = "Use Selected Terrain Slot"
	use_slot_material_button.pressed.connect(_use_selected_terrain_slot_material_pressed)
	surface_actions.add_child(use_slot_material_button)

	var clone_surface_button := Button.new()
	clone_surface_button.text = "Clone"
	clone_surface_button.pressed.connect(_clone_selected_surface_profile_pressed)
	surface_actions.add_child(clone_surface_button)

	var clear_surface_button := Button.new()
	clear_surface_button.text = "Clear"
	clear_surface_button.pressed.connect(_clear_surface_profile_form)
	surface_actions.add_child(clear_surface_button)

	_surface_profile_detail_text = TextEdit.new()
	_surface_profile_detail_text.editable = false
	_surface_profile_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_profile_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_surface_profile_detail_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	surface_split.add_child(_surface_profile_detail_text)


func _build_surface_family_editor_tab(parent: TabContainer) -> void:
	var split := HSplitContainer.new()
	split.name = "Surface Families"
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = FORM_PANEL_MIN_WIDTH
	parent.add_child(split)

	var form_scroll := ScrollContainer.new()
	form_scroll.custom_minimum_size = Vector2(FORM_PANEL_MIN_WIDTH, 0)
	form_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(form_scroll)

	var form := VBoxContainer.new()
	form.size_flags_vertical = Control.SIZE_EXPAND_FILL
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_scroll.add_child(form)

	_surface_family_id_input = LineEdit.new()
	_surface_family_id_input.placeholder_text = "terrain3d_surface_family_id"
	form.add_child(_surface_family_id_input)

	_surface_family_name_input = LineEdit.new()
	_surface_family_name_input.placeholder_text = "display name"
	form.add_child(_surface_family_name_input)

	_surface_family_semantic_option = OptionButton.new()
	_surface_family_semantic_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_family_semantic_option)

	_surface_family_shader_family_option = OptionButton.new()
	_surface_family_shader_family_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_family_shader_family_option)

	_surface_family_overlay_slot_option = OptionButton.new()
	_surface_family_overlay_slot_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_family_overlay_slot_option.tooltip_text = "Recommended Terrain3D semantic/slot reference for this family's overlay source. This records per-slot overlay relationships without relying on free text."
	form.add_child(_surface_family_overlay_slot_option)

	_surface_family_role_option = OptionButton.new()
	_surface_family_role_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_family_role_option.tooltip_text = "Authoring contract role for this family: coarse saved floor, shader overlay, derived mask support, or archived compatibility family."
	form.add_child(_surface_family_role_option)

	_surface_family_state_option = OptionButton.new()
	_surface_family_state_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_family_state_option.tooltip_text = "Visual or physical state carried by this family. Ordinary damp/dry should prefer Terrain3D wetness/color; new terrain authoring should use wetland/underwater, rock, and snow states instead of explicit wet material duplication."
	form.add_child(_surface_family_state_option)

	_surface_family_temperature_option = OptionButton.new()
	_surface_family_temperature_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_family_temperature_option)

	_surface_family_logical_family_option = OptionButton.new()
	_surface_family_logical_family_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_family_logical_family_option.add_item("Logical Family")
	_surface_family_logical_family_option.set_item_metadata(0, "")
	form.add_child(_surface_family_logical_family_option)

	_surface_family_status_option = OptionButton.new()
	_surface_family_status_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_family_status_option)

	var visual_defaults_label := Label.new()
	visual_defaults_label.text = "Visual Driver Defaults"
	form.add_child(visual_defaults_label)

	_surface_family_visual_defaults_input = TextEdit.new()
	_surface_family_visual_defaults_input.custom_minimum_size = Vector2(0, 112)
	_surface_family_visual_defaults_input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	form.add_child(_surface_family_visual_defaults_input)

	_surface_family_notes_input = TextEdit.new()
	_surface_family_notes_input.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	form.add_child(_surface_family_notes_input)

	var actions := HBoxContainer.new()
	form.add_child(actions)

	var clone_button := Button.new()
	clone_button.text = "Clone"
	clone_button.pressed.connect(_clone_selected_surface_family_pressed)
	actions.add_child(clone_button)

	var clear_button := Button.new()
	clear_button.text = "Clear"
	clear_button.pressed.connect(_clear_surface_family_form)
	actions.add_child(clear_button)

	_surface_family_detail_text = TextEdit.new()
	_surface_family_detail_text.editable = false
	_surface_family_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_family_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_surface_family_detail_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	split.add_child(_surface_family_detail_text)


func _build_surface_variant_editor_tab(parent: TabContainer) -> void:
	var split := HSplitContainer.new()
	split.name = "Surface Variants"
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = FORM_PANEL_MIN_WIDTH
	parent.add_child(split)

	var form_scroll := ScrollContainer.new()
	form_scroll.custom_minimum_size = Vector2(FORM_PANEL_MIN_WIDTH, 0)
	form_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(form_scroll)

	var form := VBoxContainer.new()
	form.size_flags_vertical = Control.SIZE_EXPAND_FILL
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_scroll.add_child(form)

	_surface_variant_id_input = LineEdit.new()
	_surface_variant_id_input.placeholder_text = "terrain3d_surface_variant_id"
	form.add_child(_surface_variant_id_input)

	_surface_variant_name_input = LineEdit.new()
	_surface_variant_name_input.placeholder_text = "display name"
	form.add_child(_surface_variant_name_input)

	_surface_variant_family_option = OptionButton.new()
	_surface_variant_family_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_variant_family_option)

	_surface_variant_material_option = OptionButton.new()
	_surface_variant_material_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_variant_material_option)

	_surface_variant_default_check = CheckBox.new()
	_surface_variant_default_check.text = "Default variant"
	form.add_child(_surface_variant_default_check)

	var variant_tags_label := Label.new()
	variant_tags_label.text = "Variant Tags"
	variant_tags_label.tooltip_text = "Resolver-facing tags used to match this variant against biome, slope, shoreline, and environment context."
	form.add_child(variant_tags_label)
	_surface_variant_tags_list = _create_metadata_check_list()
	form.add_child(_surface_variant_tags_list)

	_surface_variant_status_option = OptionButton.new()
	_surface_variant_status_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_variant_status_option)

	_surface_variant_notes_input = TextEdit.new()
	_surface_variant_notes_input.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	form.add_child(_surface_variant_notes_input)

	var actions := HBoxContainer.new()
	form.add_child(actions)

	var clone_button := Button.new()
	clone_button.text = "Clone"
	clone_button.pressed.connect(_clone_selected_surface_variant_pressed)
	actions.add_child(clone_button)

	var clear_button := Button.new()
	clear_button.text = "Clear"
	clear_button.pressed.connect(_clear_surface_variant_form)
	actions.add_child(clear_button)

	_surface_variant_detail_text = TextEdit.new()
	_surface_variant_detail_text.editable = false
	_surface_variant_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_variant_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_surface_variant_detail_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	split.add_child(_surface_variant_detail_text)


func _build_surface_mapping_editor_tab(parent: TabContainer) -> void:
	var split := HSplitContainer.new()
	split.name = "Surface Mappings"
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = FORM_PANEL_MIN_WIDTH
	parent.add_child(split)

	var form_scroll := ScrollContainer.new()
	form_scroll.custom_minimum_size = Vector2(FORM_PANEL_MIN_WIDTH, 0)
	form_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(form_scroll)

	var form := VBoxContainer.new()
	form.size_flags_vertical = Control.SIZE_EXPAND_FILL
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_scroll.add_child(form)

	_surface_mapping_id_input = LineEdit.new()
	_surface_mapping_id_input.placeholder_text = "biome_surface_family_mapping_id"
	form.add_child(_surface_mapping_id_input)

	_surface_mapping_semantic_option = OptionButton.new()
	_surface_mapping_semantic_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_mapping_semantic_option.item_selected.connect(_surface_mapping_filter_changed)
	form.add_child(_surface_mapping_semantic_option)

	_surface_mapping_family_option = OptionButton.new()
	_surface_mapping_family_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_mapping_family_option)

	_surface_mapping_role_option = OptionButton.new()
	_surface_mapping_role_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_mapping_role_option.tooltip_text = "Mapping intent: coarse saved floor, shader overlay/state hint, derived mask support, or archived compatibility ownership."
	_surface_mapping_role_option.item_selected.connect(_surface_mapping_filter_changed)
	form.add_child(_surface_mapping_role_option)

	_surface_mapping_state_option = OptionButton.new()
	_surface_mapping_state_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_mapping_state_option.tooltip_text = "State layer carried by this mapping. Ordinary damp/dry should prefer Terrain3D wetness/color; new terrain authoring should use wetland/underwater, rock, and snow states instead of explicit wet material duplication."
	_surface_mapping_state_option.item_selected.connect(_surface_mapping_filter_changed)
	form.add_child(_surface_mapping_state_option)

	_surface_mapping_composite_option = OptionButton.new()
	_surface_mapping_composite_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_mapping_composite_option)

	_surface_mapping_biome_base_option = OptionButton.new()
	_surface_mapping_biome_base_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_mapping_biome_base_option)

	_surface_mapping_weight_input = SpinBox.new()
	_surface_mapping_weight_input.min_value = 0.0
	_surface_mapping_weight_input.max_value = 1000.0
	_surface_mapping_weight_input.step = 0.05
	_surface_mapping_weight_input.value = 1.0
	_surface_mapping_weight_input.prefix = "Weight "
	form.add_child(_surface_mapping_weight_input)

	_surface_mapping_status_option = OptionButton.new()
	_surface_mapping_status_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_mapping_status_option)

	_surface_mapping_notes_input = TextEdit.new()
	_surface_mapping_notes_input.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	form.add_child(_surface_mapping_notes_input)

	var actions := HBoxContainer.new()
	form.add_child(actions)

	var clone_button := Button.new()
	clone_button.text = "Clone"
	clone_button.pressed.connect(_clone_selected_surface_mapping_pressed)
	actions.add_child(clone_button)

	var clear_button := Button.new()
	clear_button.text = "Clear"
	clear_button.pressed.connect(_clear_surface_mapping_form)
	actions.add_child(clear_button)

	_surface_mapping_detail_text = TextEdit.new()
	_surface_mapping_detail_text.editable = false
	_surface_mapping_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_mapping_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_surface_mapping_detail_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	split.add_child(_surface_mapping_detail_text)


func _build_surface_detail_editor_tab(parent: TabContainer) -> void:
	var split := HSplitContainer.new()
	split.name = "Surface Details"
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.split_offset = FORM_PANEL_MIN_WIDTH
	parent.add_child(split)

	var form_scroll := ScrollContainer.new()
	form_scroll.custom_minimum_size = Vector2(FORM_PANEL_MIN_WIDTH, 0)
	form_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(form_scroll)

	var form := VBoxContainer.new()
	form.size_flags_vertical = Control.SIZE_EXPAND_FILL
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_scroll.add_child(form)

	_surface_detail_id_input = LineEdit.new()
	_surface_detail_id_input.placeholder_text = "terrain_surface_detail_profile_id"
	form.add_child(_surface_detail_id_input)

	_surface_detail_name_input = LineEdit.new()
	_surface_detail_name_input.placeholder_text = "display name"
	form.add_child(_surface_detail_name_input)

	_surface_detail_placement_mode_option = OptionButton.new()
	_surface_detail_placement_mode_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_detail_placement_mode_option)

	_surface_detail_palette_category_option = OptionButton.new()
	_surface_detail_palette_category_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_detail_palette_category_option)

	_surface_detail_semantic_option = OptionButton.new()
	_surface_detail_semantic_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_detail_semantic_option.item_selected.connect(_surface_detail_filter_changed)
	form.add_child(_surface_detail_semantic_option)

	_surface_detail_family_option = OptionButton.new()
	_surface_detail_family_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_detail_family_option)

	_surface_detail_state_option = OptionButton.new()
	_surface_detail_state_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_detail_state_option.item_selected.connect(_surface_detail_filter_changed)
	form.add_child(_surface_detail_state_option)

	_surface_detail_source_kind_option = OptionButton.new()
	_surface_detail_source_kind_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_detail_source_kind_option)

	var mesh_box := VBoxContainer.new()
	mesh_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_detail_mesh_resource_picker = EditorResourcePicker.new()
	_surface_detail_mesh_resource_picker.base_type = "Resource"
	_surface_detail_mesh_resource_picker.editable = true
	_surface_detail_mesh_resource_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_detail_mesh_resource_picker.resource_changed.connect(_surface_detail_mesh_resource_changed)
	mesh_box.add_child(_surface_detail_mesh_resource_picker)
	_surface_detail_mesh_path_input = LineEdit.new()
	_surface_detail_mesh_path_input.placeholder_text = "res://...scene or mesh resource"
	mesh_box.add_child(_surface_detail_mesh_path_input)
	form.add_child(mesh_box)

	var material_box := VBoxContainer.new()
	material_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_detail_material_resource_picker = EditorResourcePicker.new()
	_surface_detail_material_resource_picker.base_type = "Material"
	_surface_detail_material_resource_picker.editable = true
	_surface_detail_material_resource_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_detail_material_resource_picker.resource_changed.connect(_surface_detail_material_resource_changed)
	material_box.add_child(_surface_detail_material_resource_picker)
	_surface_detail_material_path_input = LineEdit.new()
	_surface_detail_material_path_input.placeholder_text = "res://...material resource"
	material_box.add_child(_surface_detail_material_path_input)
	form.add_child(material_box)

	_surface_detail_density_input = SpinBox.new()
	_surface_detail_density_input.min_value = 0.0
	_surface_detail_density_input.max_value = 100.0
	_surface_detail_density_input.step = 0.05
	_surface_detail_density_input.prefix = "Density "
	form.add_child(_surface_detail_density_input)

	_surface_detail_spacing_input = SpinBox.new()
	_surface_detail_spacing_input.min_value = 0.0
	_surface_detail_spacing_input.max_value = 16.0
	_surface_detail_spacing_input.step = 0.05
	_surface_detail_spacing_input.prefix = "Spacing "
	form.add_child(_surface_detail_spacing_input)

	_surface_detail_cell_width_input = SpinBox.new()
	_surface_detail_cell_width_input.min_value = 1.0
	_surface_detail_cell_width_input.max_value = 512.0
	_surface_detail_cell_width_input.step = 1.0
	_surface_detail_cell_width_input.prefix = "Cell width "
	form.add_child(_surface_detail_cell_width_input)

	_surface_detail_grid_width_input = SpinBox.new()
	_surface_detail_grid_width_input.min_value = 1.0
	_surface_detail_grid_width_input.max_value = 31.0
	_surface_detail_grid_width_input.step = 2.0
	_surface_detail_grid_width_input.prefix = "Grid width "
	form.add_child(_surface_detail_grid_width_input)

	var scale_row := HBoxContainer.new()
	_surface_detail_scale_min_input = SpinBox.new()
	_surface_detail_scale_min_input.min_value = 0.01
	_surface_detail_scale_min_input.max_value = 100.0
	_surface_detail_scale_min_input.step = 0.01
	scale_row.add_child(_surface_detail_scale_min_input)
	_surface_detail_scale_max_input = SpinBox.new()
	_surface_detail_scale_max_input.min_value = 0.01
	_surface_detail_scale_max_input.max_value = 100.0
	_surface_detail_scale_max_input.step = 0.01
	scale_row.add_child(_surface_detail_scale_max_input)
	form.add_child(scale_row)

	_surface_detail_align_to_normal_check = CheckBox.new()
	_surface_detail_align_to_normal_check.text = "Align to terrain normal"
	form.add_child(_surface_detail_align_to_normal_check)

	_surface_detail_wind_enabled_check = CheckBox.new()
	_surface_detail_wind_enabled_check.text = "Enable wind"
	form.add_child(_surface_detail_wind_enabled_check)

	_surface_detail_wind_strength_input = SpinBox.new()
	_surface_detail_wind_strength_input.min_value = 0.0
	_surface_detail_wind_strength_input.max_value = 100.0
	_surface_detail_wind_strength_input.step = 0.05
	_surface_detail_wind_strength_input.prefix = "Wind strength "
	form.add_child(_surface_detail_wind_strength_input)

	_surface_detail_wind_scale_input = SpinBox.new()
	_surface_detail_wind_scale_input.min_value = 0.0
	_surface_detail_wind_scale_input.max_value = 100.0
	_surface_detail_wind_scale_input.step = 0.05
	_surface_detail_wind_scale_input.prefix = "Wind scale "
	form.add_child(_surface_detail_wind_scale_input)

	_surface_detail_wind_distance_input = SpinBox.new()
	_surface_detail_wind_distance_input.min_value = 0.0
	_surface_detail_wind_distance_input.max_value = 100000.0
	_surface_detail_wind_distance_input.step = 1.0
	_surface_detail_wind_distance_input.prefix = "Wind distance "
	form.add_child(_surface_detail_wind_distance_input)

	_surface_detail_fade_start_input = SpinBox.new()
	_surface_detail_fade_start_input.min_value = 0.0
	_surface_detail_fade_start_input.max_value = 100000.0
	_surface_detail_fade_start_input.step = 1.0
	_surface_detail_fade_start_input.prefix = "Fade start "
	form.add_child(_surface_detail_fade_start_input)

	_surface_detail_fade_end_input = SpinBox.new()
	_surface_detail_fade_end_input.min_value = 0.0
	_surface_detail_fade_end_input.max_value = 100000.0
	_surface_detail_fade_end_input.step = 1.0
	_surface_detail_fade_end_input.prefix = "Fade end "
	form.add_child(_surface_detail_fade_end_input)

	_surface_detail_lod_bias_input = SpinBox.new()
	_surface_detail_lod_bias_input.min_value = 0.0
	_surface_detail_lod_bias_input.max_value = 100.0
	_surface_detail_lod_bias_input.step = 0.05
	_surface_detail_lod_bias_input.prefix = "LOD bias "
	form.add_child(_surface_detail_lod_bias_input)

	_surface_detail_status_option = OptionButton.new()
	_surface_detail_status_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_surface_detail_status_option)

	_surface_detail_notes_input = TextEdit.new()
	_surface_detail_notes_input.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	form.add_child(_surface_detail_notes_input)

	var actions := HBoxContainer.new()
	form.add_child(actions)

	var clone_button := Button.new()
	clone_button.text = "Clone"
	clone_button.pressed.connect(_clone_selected_surface_detail_profile_pressed)
	actions.add_child(clone_button)

	var clear_button := Button.new()
	clear_button.text = "Clear"
	clear_button.pressed.connect(_clear_surface_detail_profile_form)
	actions.add_child(clear_button)

	_surface_detail_detail_text = TextEdit.new()
	_surface_detail_detail_text.editable = false
	_surface_detail_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_surface_detail_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_surface_detail_detail_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	split.add_child(_surface_detail_detail_text)


func _build_materials_panel() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 420)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(root)

	var title := Label.new()
	title.text = "Material Library Intake And Assignment"
	root.add_child(title)

	_material_target_status_label = Label.new()
	_material_target_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_material_target_status_label)

	_material_preview_status_label = Label.new()
	_material_preview_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_material_preview_status_label)

	_material_preview_texture = TextureRect.new()
	_material_preview_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_material_preview_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_material_preview_texture.custom_minimum_size = Vector2(0, 180)
	_material_preview_texture.visible = false
	root.add_child(_material_preview_texture)

	_material_intake_drop_zone = MaterialIntakeDropZone.new()
	_material_intake_drop_zone.set_message("Drop material files or folders here. Curate DB entries manually; extraction no longer auto-adds them.")
	_material_intake_drop_zone.resources_dropped.connect(_on_material_intake_dropped)
	root.add_child(_material_intake_drop_zone)

	var actions := HBoxContainer.new()
	root.add_child(actions)

	var add_selection_button := Button.new()
	add_selection_button.text = "Add FileSystem Selection"
	add_selection_button.pressed.connect(_import_selected_materials_pressed)
	actions.add_child(add_selection_button)

	_assign_selected_material_button = Button.new()
	_assign_selected_material_button.text = "Bind + Apply To Selected Nodes"
	_assign_selected_material_button.disabled = true
	_assign_selected_material_button.pressed.connect(_assign_selected_material_profile_pressed)
	actions.add_child(_assign_selected_material_button)

	_edit_selected_material_button = Button.new()
	_edit_selected_material_button.text = "Edit Material Resource"
	_edit_selected_material_button.disabled = true
	_edit_selected_material_button.pressed.connect(_edit_selected_material_profile_pressed)
	actions.add_child(_edit_selected_material_button)

	_clear_selected_material_binding_button = Button.new()
	_clear_selected_material_binding_button.text = "Clear Selected Bindings"
	_clear_selected_material_binding_button.disabled = true
	_clear_selected_material_binding_button.pressed.connect(_clear_selected_material_bindings_pressed)
	actions.add_child(_clear_selected_material_binding_button)

	_material_detail_text = TextEdit.new()
	_material_detail_text.editable = false
	_material_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_material_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_material_detail_text)

	return panel


func _build_scatter_family_panel() -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(0, 420)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(root)

	_scatter_family_title_label = Label.new()
	_scatter_family_title_label.text = "Scatter Families"
	root.add_child(_scatter_family_title_label)

	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(split)

	var parameter_scroll := ScrollContainer.new()
	_scatter_parameter_scroll = parameter_scroll
	parameter_scroll.custom_minimum_size = Vector2(SCATTER_PARAMETER_MIN_WIDTH, 0)
	parameter_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parameter_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parameter_scroll.size_flags_stretch_ratio = 2.0
	split.add_child(parameter_scroll)

	var parameter_root := VBoxContainer.new()
	parameter_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parameter_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parameter_scroll.add_child(parameter_root)

	_scatter_family_sheet = GridContainer.new()
	(_scatter_family_sheet as GridContainer).columns = 2
	_scatter_family_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parameter_root.add_child(_scatter_family_sheet)
	var form := _scatter_family_sheet as GridContainer

	var id_label := Label.new()
	id_label.text = "Family id"
	form.add_child(id_label)
	_scatter_family_id_input = LineEdit.new()
	_scatter_family_id_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_family_id_input)

	var key_label := Label.new()
	key_label.text = "Family key"
	form.add_child(key_label)
	_scatter_family_key_input = LineEdit.new()
	_scatter_family_key_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_family_key_input)

	var name_label := Label.new()
	name_label.text = "Display name"
	form.add_child(name_label)
	_scatter_family_name_input = LineEdit.new()
	_scatter_family_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_family_name_input)

	var associated_label := Label.new()
	associated_label.text = "Default SemSurf"
	form.add_child(associated_label)
	_scatter_family_associated_surface_option = OptionButton.new()
	_scatter_family_associated_surface_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_family_associated_surface_option)

	var limit_label := Label.new()
	limit_label.text = "Default allowed SemSurfs"
	form.add_child(limit_label)
	_scatter_family_limit_surfaces_list = _create_semantic_surface_check_list()
	form.add_child(_scatter_family_limit_surfaces_list)

	var auto_label := Label.new()
	auto_label.text = "Auto scatter"
	form.add_child(auto_label)
	_scatter_family_auto_check = CheckBox.new()
	_scatter_family_auto_check.text = "Enabled"
	_scatter_family_auto_check.button_pressed = true
	form.add_child(_scatter_family_auto_check)

	var seed_label := Label.new()
	seed_label.text = "Deterministic seed"
	form.add_child(seed_label)
	_scatter_family_seed_input = SpinBox.new()
	_scatter_family_seed_input.min_value = 0
	_scatter_family_seed_input.max_value = 2147483647
	_scatter_family_seed_input.step = 1
	_scatter_family_seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_family_seed_input)

	var lod_label := Label.new()
	lod_label.text = "Global LOD profile"
	form.add_child(lod_label)
	_scatter_family_lod_option = OptionButton.new()
	_scatter_family_lod_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_family_lod_option)

	var status_label := Label.new()
	status_label.text = "Status"
	form.add_child(status_label)
	_scatter_family_status_option = OptionButton.new()
	_scatter_family_status_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_family_status_option)

	var notes_label := Label.new()
	notes_label.text = "Notes"
	form.add_child(notes_label)
	_scatter_family_notes_input = TextEdit.new()
	_scatter_family_notes_input.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	form.add_child(_scatter_family_notes_input)

	var spacer := Control.new()
	form.add_child(spacer)
	var actions := HBoxContainer.new()
	form.add_child(actions)

	var save_button := Button.new()
	save_button.text = "Save Family"
	save_button.pressed.connect(_save_scatter_family_pressed)
	actions.add_child(save_button)

	var clear_button := Button.new()
	clear_button.text = "Clear"
	clear_button.pressed.connect(_clear_scatter_family_form)
	actions.add_child(clear_button)

	var setup_mesh_button := Button.new()
	setup_mesh_button.text = "Setup Empty Mesh Entry"
	setup_mesh_button.pressed.connect(_setup_scatter_mesh_slot_pressed)
	actions.add_child(setup_mesh_button)

	var capture_meshes_button := Button.new()
	capture_meshes_button.text = "Capture FileSystem Meshes"
	capture_meshes_button.pressed.connect(_capture_filesystem_selection_as_scatter_meshes_pressed)
	actions.add_child(capture_meshes_button)

	_scatter_mesh_sheet = GridContainer.new()
	(_scatter_mesh_sheet as GridContainer).columns = 2
	_scatter_mesh_sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parameter_root.add_child(_scatter_mesh_sheet)
	form = _scatter_mesh_sheet as GridContainer

	var mesh_header := Label.new()
	mesh_header.text = "Scatter Mesh Entry"
	form.add_child(mesh_header)
	_scatter_mesh_option = OptionButton.new()
	_scatter_mesh_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scatter_mesh_option.item_selected.connect(_scatter_mesh_slot_selected)
	form.add_child(_scatter_mesh_option)

	var mesh_id_label := Label.new()
	mesh_id_label.text = "Mesh slot id"
	form.add_child(mesh_id_label)
	_scatter_mesh_id_input = LineEdit.new()
	_scatter_mesh_id_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_mesh_id_input)

	var mesh_name_label := Label.new()
	mesh_name_label.text = "Mesh display name"
	form.add_child(mesh_name_label)
	_scatter_mesh_name_input = LineEdit.new()
	_scatter_mesh_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_mesh_name_input)

	var scene_path_label := Label.new()
	scene_path_label.text = "Scene path"
	form.add_child(scene_path_label)
	var scene_path_box := VBoxContainer.new()
	scene_path_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scatter_mesh_scene_resource_picker = EditorResourcePicker.new()
	_scatter_mesh_scene_resource_picker.base_type = "PackedScene"
	_scatter_mesh_scene_resource_picker.editable = true
	_scatter_mesh_scene_resource_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scatter_mesh_scene_resource_picker.resource_changed.connect(_scatter_mesh_scene_resource_changed)
	scene_path_box.add_child(_scatter_mesh_scene_resource_picker)
	_scatter_mesh_scene_path_input = LineEdit.new()
	_scatter_mesh_scene_path_input.placeholder_text = "res://assets/Prefabs/..."
	_scatter_mesh_scene_path_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scene_path_box.add_child(_scatter_mesh_scene_path_input)
	form.add_child(scene_path_box)

	var mesh_associated_label := Label.new()
	mesh_associated_label.text = "Mesh source SemSurf"
	form.add_child(mesh_associated_label)
	_scatter_mesh_associated_surface_option = OptionButton.new()
	_scatter_mesh_associated_surface_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_mesh_associated_surface_option)

	var mesh_limit_label := Label.new()
	mesh_limit_label.text = "Mesh placement SemSurfs"
	form.add_child(mesh_limit_label)
	_scatter_mesh_limit_surfaces_list = _create_semantic_surface_check_list()
	form.add_child(_scatter_mesh_limit_surfaces_list)

	var mesh_allowed_label := Label.new()
	mesh_allowed_label.text = "Mesh allow override"
	form.add_child(mesh_allowed_label)
	_scatter_mesh_allowed_surfaces_list = _create_semantic_surface_check_list()
	form.add_child(_scatter_mesh_allowed_surfaces_list)

	var mesh_blocked_label := Label.new()
	mesh_blocked_label.text = "Mesh block override"
	form.add_child(mesh_blocked_label)
	_scatter_mesh_blocked_surfaces_list = _create_semantic_surface_check_list()
	form.add_child(_scatter_mesh_blocked_surfaces_list)

	var mesh_auto_label := Label.new()
	mesh_auto_label.text = "Mesh auto scatter"
	form.add_child(mesh_auto_label)
	_scatter_mesh_auto_check = CheckBox.new()
	_scatter_mesh_auto_check.text = "Enabled"
	_scatter_mesh_auto_check.button_pressed = true
	form.add_child(_scatter_mesh_auto_check)

	var mesh_seed_label := Label.new()
	mesh_seed_label.text = "Mesh seed"
	form.add_child(mesh_seed_label)
	_scatter_mesh_seed_input = SpinBox.new()
	_scatter_mesh_seed_input.min_value = 0
	_scatter_mesh_seed_input.max_value = 2147483647
	_scatter_mesh_seed_input.step = 1
	_scatter_mesh_seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_mesh_seed_input)

	var density_label := Label.new()
	density_label.text = "Density / m2"
	form.add_child(density_label)
	_scatter_mesh_density_input = SpinBox.new()
	_scatter_mesh_density_input.min_value = 0.0
	_scatter_mesh_density_input.max_value = 100.0
	_scatter_mesh_density_input.step = 0.001
	_scatter_mesh_density_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_mesh_density_input)

	var scale_label := Label.new()
	scale_label.text = "Scale min / max"
	form.add_child(scale_label)
	var scale_row := HBoxContainer.new()
	_scatter_mesh_min_scale_input = SpinBox.new()
	_scatter_mesh_min_scale_input.min_value = 0.01
	_scatter_mesh_min_scale_input.max_value = 100.0
	_scatter_mesh_min_scale_input.step = 0.01
	_scatter_mesh_min_scale_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_row.add_child(_scatter_mesh_min_scale_input)
	_scatter_mesh_max_scale_input = SpinBox.new()
	_scatter_mesh_max_scale_input.min_value = 0.01
	_scatter_mesh_max_scale_input.max_value = 100.0
	_scatter_mesh_max_scale_input.step = 0.01
	_scatter_mesh_max_scale_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_row.add_child(_scatter_mesh_max_scale_input)
	form.add_child(scale_row)

	var offset_jitter_label := Label.new()
	offset_jitter_label.text = "Offset jitter horiz / vert"
	form.add_child(offset_jitter_label)
	var offset_jitter_row := HBoxContainer.new()
	_scatter_mesh_horizontal_jitter_input = SpinBox.new()
	_scatter_mesh_horizontal_jitter_input.min_value = 0.0
	_scatter_mesh_horizontal_jitter_input.max_value = 64.0
	_scatter_mesh_horizontal_jitter_input.step = 0.05
	_scatter_mesh_horizontal_jitter_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	offset_jitter_row.add_child(_scatter_mesh_horizontal_jitter_input)
	_scatter_mesh_vertical_jitter_input = SpinBox.new()
	_scatter_mesh_vertical_jitter_input.min_value = 0.0
	_scatter_mesh_vertical_jitter_input.max_value = 64.0
	_scatter_mesh_vertical_jitter_input.step = 0.05
	_scatter_mesh_vertical_jitter_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	offset_jitter_row.add_child(_scatter_mesh_vertical_jitter_input)
	form.add_child(offset_jitter_row)

	var rotation_jitter_label := Label.new()
	rotation_jitter_label.text = "Rotation jitter pitch / yaw / roll"
	form.add_child(rotation_jitter_label)
	var rotation_jitter_row := HBoxContainer.new()
	_scatter_mesh_pitch_jitter_input = SpinBox.new()
	_scatter_mesh_pitch_jitter_input.min_value = 0.0
	_scatter_mesh_pitch_jitter_input.max_value = 180.0
	_scatter_mesh_pitch_jitter_input.step = 0.5
	_scatter_mesh_pitch_jitter_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotation_jitter_row.add_child(_scatter_mesh_pitch_jitter_input)
	_scatter_mesh_yaw_jitter_input = SpinBox.new()
	_scatter_mesh_yaw_jitter_input.min_value = 0.0
	_scatter_mesh_yaw_jitter_input.max_value = 180.0
	_scatter_mesh_yaw_jitter_input.step = 0.5
	_scatter_mesh_yaw_jitter_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotation_jitter_row.add_child(_scatter_mesh_yaw_jitter_input)
	_scatter_mesh_roll_jitter_input = SpinBox.new()
	_scatter_mesh_roll_jitter_input.min_value = 0.0
	_scatter_mesh_roll_jitter_input.max_value = 180.0
	_scatter_mesh_roll_jitter_input.step = 0.5
	_scatter_mesh_roll_jitter_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotation_jitter_row.add_child(_scatter_mesh_roll_jitter_input)
	form.add_child(rotation_jitter_row)

	var slope_label := Label.new()
	slope_label.text = "Slope min / max"
	form.add_child(slope_label)
	var slope_row := HBoxContainer.new()
	_scatter_mesh_slope_min_input = SpinBox.new()
	_scatter_mesh_slope_min_input.min_value = 0.0
	_scatter_mesh_slope_min_input.max_value = 90.0
	_scatter_mesh_slope_min_input.step = 0.5
	_scatter_mesh_slope_min_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slope_row.add_child(_scatter_mesh_slope_min_input)
	_scatter_mesh_slope_max_input = SpinBox.new()
	_scatter_mesh_slope_max_input.min_value = 0.0
	_scatter_mesh_slope_max_input.max_value = 90.0
	_scatter_mesh_slope_max_input.step = 0.5
	_scatter_mesh_slope_max_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slope_row.add_child(_scatter_mesh_slope_max_input)
	form.add_child(slope_row)

	var height_label := Label.new()
	height_label.text = "Height min / max"
	form.add_child(height_label)
	var height_row := HBoxContainer.new()
	_scatter_mesh_height_min_input = SpinBox.new()
	_scatter_mesh_height_min_input.min_value = -100000.0
	_scatter_mesh_height_min_input.max_value = 100000.0
	_scatter_mesh_height_min_input.step = 1.0
	_scatter_mesh_height_min_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	height_row.add_child(_scatter_mesh_height_min_input)
	_scatter_mesh_height_max_input = SpinBox.new()
	_scatter_mesh_height_max_input.min_value = -100000.0
	_scatter_mesh_height_max_input.max_value = 100000.0
	_scatter_mesh_height_max_input.step = 1.0
	_scatter_mesh_height_max_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	height_row.add_child(_scatter_mesh_height_max_input)
	form.add_child(height_row)

	var mesh_lod_label := Label.new()
	mesh_lod_label.text = "Mesh LOD profile"
	form.add_child(mesh_lod_label)
	_scatter_mesh_lod_option = OptionButton.new()
	_scatter_mesh_lod_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_mesh_lod_option)

	var mesh_status_label := Label.new()
	mesh_status_label.text = "Mesh status"
	form.add_child(mesh_status_label)
	_scatter_mesh_status_option = OptionButton.new()
	_scatter_mesh_status_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scatter_mesh_status_option)

	var mesh_notes_label := Label.new()
	mesh_notes_label.text = "Mesh notes"
	form.add_child(mesh_notes_label)
	_scatter_mesh_notes_input = TextEdit.new()
	_scatter_mesh_notes_input.custom_minimum_size = Vector2(0, NOTES_INPUT_MIN_HEIGHT)
	form.add_child(_scatter_mesh_notes_input)

	var mesh_spacer := Control.new()
	form.add_child(mesh_spacer)
	var mesh_actions := HBoxContainer.new()
	form.add_child(mesh_actions)

	var save_mesh_button := Button.new()
	save_mesh_button.text = "Save Mesh Slot"
	save_mesh_button.pressed.connect(_save_scatter_mesh_profile_pressed)
	mesh_actions.add_child(save_mesh_button)

	var duplicate_mesh_button := Button.new()
	duplicate_mesh_button.text = "Duplicate Entry"
	duplicate_mesh_button.pressed.connect(_duplicate_selected_scatter_mesh_profile_pressed)
	mesh_actions.add_child(duplicate_mesh_button)

	var selected_scene_button := Button.new()
	selected_scene_button.text = "Use FileSystem Selection"
	selected_scene_button.pressed.connect(_use_filesystem_selection_for_scatter_mesh_pressed)
	mesh_actions.add_child(selected_scene_button)

	_scatter_family_detail_text = TextEdit.new()
	_scatter_family_detail_text.editable = false
	_scatter_family_detail_text.custom_minimum_size = Vector2(DETAIL_PANEL_MIN_WIDTH, 0)
	_scatter_family_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scatter_family_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scatter_family_detail_text.size_flags_stretch_ratio = 1.0
	_scatter_family_detail_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	split.add_child(_scatter_family_detail_text)

	return panel


func _refresh_catalog_views() -> void:
	if _navigation_tree == null or _catalog_preview_text == null:
		return
	var status: Dictionary = _database_service.call("refresh_status") if _database_service != null else {}
	if not bool(status.get("schema_ready", false)):
		_populate_navigation_tree([], [], [], [], [], [], [], [], [], [], [], [], [], [], [], [], [])
		_catalog_preview_text.text = "Initialize the authoring database to browse entity and variant records."
		return
	var repo := EntityRepositoryScript.new(_database_service)
	var asset_repo := AssetRepositoryScript.new(_database_service)
	var biome_repo := BiomeRepositoryScript.new(_database_service)
	var material_repo := MaterialProfileRepositoryScript.new(_database_service)
	var domain_filter := _catalog_domain_filter_input.text.strip_edges() if _catalog_domain_filter_input != null else ""
	var entity_rows: Array = repo.call("list_entities", 256, domain_filter)
	var variant_rows: Array = repo.call("list_variants", 512, domain_filter, "")
	var asset_rows: Array = asset_repo.call("list_assets", 1024, domain_filter, "")
	var material_rows: Array = material_repo.call("list_material_profiles", 512, "", "", domain_filter)
	var biome_base_rows: Array = biome_repo.call("list_biome_bases", 256)
	var composite_biome_rows: Array = biome_repo.call("list_composite_biomes", 256)
	var environment_profile_rows: Array = biome_repo.call("list_environment_profiles", 256, true)
	var terrain_surface_rows: Array = biome_repo.call("list_terrain_surface_profiles", 64, true)
	var terrain_surface_family_rows: Array = biome_repo.call("list_terrain3d_surface_families", 256, true)
	var terrain_surface_variant_rows: Array = biome_repo.call("list_terrain3d_surface_variants", "", 512)
	var terrain_surface_mapping_rows: Array = biome_repo.call("list_biome_surface_family_mappings", 512, "", "")
	var terrain_surface_detail_rows: Array = biome_repo.call("list_terrain_surface_detail_profiles", 512, true)
	var vegetation_family_rows: Array = biome_repo.call("list_vegetation_families", 64)
	var rock_family_rows: Array = biome_repo.call("list_rock_families", 64)
	var vegetation_mesh_rows: Array = biome_repo.call("list_scatter_mesh_profiles", "vegetation", "", 512)
	var rock_mesh_rows: Array = biome_repo.call("list_scatter_mesh_profiles", "rocks", "", 512)
	var detected_terrain_targets := _collect_current_scene_terrain_targets()
	var linked_terrain_targets := _collect_linked_terrain_targets(biome_repo, detected_terrain_targets)
	_refresh_overview_reference_options(repo, asset_rows)
	_populate_navigation_tree(entity_rows, variant_rows, material_rows, asset_rows, biome_base_rows, composite_biome_rows, environment_profile_rows, terrain_surface_rows, terrain_surface_family_rows, terrain_surface_variant_rows, terrain_surface_mapping_rows, terrain_surface_detail_rows, linked_terrain_targets, vegetation_family_rows, rock_family_rows, vegetation_mesh_rows, rock_mesh_rows)
	if not _selected_variant_id.is_empty():
		_update_catalog_preview(_selected_variant_id)
	elif not _selected_asset_id.is_empty():
		_update_asset_preview(_selected_asset_id)
	elif not _selected_entity_id.is_empty():
		_update_catalog_preview(_selected_entity_id)
	else:
		_catalog_preview_text.text = "Select a base entity, variant, or registered asset to inspect its resolved data."


func _refresh_overview_reference_options(repo: RefCounted, asset_rows: Array = []) -> void:
	if repo == null:
		return
	var entity_rows: Array = repo.call("list_entities", 2048, "")
	if _variant_base_option != null:
		var previous_base := _option_button_selected_metadata(_variant_base_option)
		_variant_base_option.clear()
		_variant_base_option.add_item("Base Record")
		_variant_base_option.set_item_metadata(0, "")
		for row_any in entity_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var item_index := _variant_base_option.item_count
			var entity_id := String(row.get("entity_id", ""))
			var label := "%s | %s" % [entity_id, String(row.get("display_name", entity_id))]
			_variant_base_option.add_item(label)
			_variant_base_option.set_item_metadata(item_index, entity_id)
		var effective_base := previous_base if not previous_base.is_empty() else _selected_entity_id
		_select_option_button_metadata(_variant_base_option, effective_base)
	if _asset_link_entity_option != null:
		var previous_link := _option_button_selected_metadata(_asset_link_entity_option)
		_asset_link_entity_option.clear()
		_asset_link_entity_option.add_item("Linked Entity")
		_asset_link_entity_option.set_item_metadata(0, "")
		for row_any in entity_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var item_index := _asset_link_entity_option.item_count
			var entity_id := String(row.get("entity_id", ""))
			var label := "%s | %s" % [entity_id, String(row.get("display_name", entity_id))]
			_asset_link_entity_option.add_item(label)
			_asset_link_entity_option.set_item_metadata(item_index, entity_id)
		var effective_link := previous_link if not previous_link.is_empty() else _selected_entity_id
		_select_option_button_metadata(_asset_link_entity_option, effective_link)
	if _asset_owner_domain_option != null:
		var previous_domain := _option_button_selected_metadata(_asset_owner_domain_option)
		var owner_domains := {}
		owner_domains["project"] = true
		for row_any in entity_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var domain := String(row.get("domain", "")).strip_edges()
			if not domain.is_empty():
				owner_domains[domain] = true
		for row_any in asset_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var owner_domain := String(row.get("owner_domain", "")).strip_edges()
			if not owner_domain.is_empty():
				owner_domains[owner_domain] = true
		_asset_owner_domain_option.clear()
		_asset_owner_domain_option.add_item("Owner Domain Override")
		_asset_owner_domain_option.set_item_metadata(0, "")
		var domain_values := PackedStringArray(owner_domains.keys())
		domain_values.sort()
		for owner_domain in domain_values:
			var item_index := _asset_owner_domain_option.item_count
			_asset_owner_domain_option.add_item(String(owner_domain).capitalize())
			_asset_owner_domain_option.set_item_metadata(item_index, owner_domain)
		_select_option_button_metadata(_asset_owner_domain_option, previous_domain)


func _populate_navigation_tree(
	entity_rows: Array,
	variant_rows: Array,
	material_rows: Array,
	asset_rows: Array,
	biome_base_rows: Array,
	composite_biome_rows: Array,
	environment_profile_rows: Array,
	terrain_surface_rows: Array,
	terrain_surface_family_rows: Array,
	terrain_surface_variant_rows: Array,
	terrain_surface_mapping_rows: Array,
	terrain_surface_detail_rows: Array,
	terrain_targets: Array,
	vegetation_family_rows: Array,
	rock_family_rows: Array,
	vegetation_mesh_rows: Array,
	rock_mesh_rows: Array
) -> void:
	_suppress_navigation_selection = true
	_remember_navigation_expanded_state()
	_navigation_tree.clear()
	var root := _navigation_tree.create_item()
	var module_items: Dictionary = {}
	for module_name in MODULE_ORDER:
		var module_item := _navigation_tree.create_item(root)
		module_item.set_text(0, module_name)
		module_item.set_metadata(0, {"kind": "module", "id": module_name})
		module_item.collapsed = false
		module_items[module_name] = module_item
	var variants_by_base: Dictionary = {}
	var vegetation_meshes_by_family := _group_scatter_mesh_rows_by_family(vegetation_mesh_rows)
	var rock_meshes_by_family := _group_scatter_mesh_rows_by_family(rock_mesh_rows)
	var selected_item: TreeItem = null
	for row_any in variant_rows:
		if row_any is Dictionary:
			var row := row_any as Dictionary
			var base_record_id := String(row.get("base_record_id", ""))
			if not variants_by_base.has(base_record_id):
				variants_by_base[base_record_id] = []
			var bucket: Array = variants_by_base[base_record_id]
			bucket.append(row)
			variants_by_base[base_record_id] = bucket
	var overview_item: TreeItem = module_items.get("Overview", null)
	if overview_item != null:
		overview_item.collapsed = false
	var database_item: TreeItem = module_items.get("Database", null)
	if database_item != null:
		database_item.collapsed = false
	var materials_item: TreeItem = module_items.get("Materials", null)
	if materials_item != null:
		materials_item.collapsed = false
	var biome_item: TreeItem = module_items.get("Biome", null)
	if biome_item != null:
		biome_item.collapsed = false
	var terrain_item: TreeItem = module_items.get("Terrain", null)
	if terrain_item != null:
		terrain_item.collapsed = false
	var vegetation_item: TreeItem = module_items.get("Vegetation", null)
	if vegetation_item != null:
		vegetation_item.collapsed = false
	var rocks_item: TreeItem = module_items.get("Rocks", null)
	if rocks_item != null:
		rocks_item.collapsed = false
	if database_item != null:
		for tab_def in [
			{"label": "Workspace", "id": "workspace"},
			{"label": "Status", "id": "status"},
			{"label": "Context", "id": "context"},
			{"label": "Bindings", "id": "bindings"},
			{"label": "Actions", "id": "actions"},
		]:
			var tab_item := _navigation_tree.create_item(database_item)
			tab_item.set_text(0, String(tab_def.get("label", "")))
			tab_item.set_metadata(0, {"kind": "database_tab", "id": String(tab_def.get("id", ""))})
			if _navigation_selection_kind == "database_tab" and String(tab_def.get("id", "")) == _navigation_selection_id:
				selected_item = tab_item
	var catalog_item: TreeItem = null
	var asset_root_item: TreeItem = null
	if overview_item != null:
		catalog_item = _navigation_tree.create_item(overview_item)
		catalog_item.set_text(0, "Catalog")
		catalog_item.set_selectable(0, false)
		catalog_item.collapsed = false
		asset_root_item = _navigation_tree.create_item(overview_item)
		asset_root_item.set_text(0, "Assets")
		asset_root_item.set_selectable(0, false)
		asset_root_item.collapsed = false
	var domain_items: Dictionary = {}
	for row_any in entity_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var domain := String(row.get("domain", "unclassified"))
		var entity_id := String(row.get("entity_id", ""))
		if catalog_item == null:
			continue
		if not domain_items.has(domain):
			var domain_item := _navigation_tree.create_item(catalog_item)
			domain_item.set_text(0, "%s" % domain)
			domain_item.set_selectable(0, false)
			domain_item.collapsed = false
			domain_items[domain] = domain_item
		var entity_item := _navigation_tree.create_item(domain_items[domain])
		entity_item.set_text(0, "%s | %s variant(s)" % [
			String(row.get("display_name", entity_id)),
			str(int(row.get("variant_count", 0))),
		])
		entity_item.set_tooltip_text(0, entity_id)
		entity_item.set_metadata(0, {"kind": "entity", "id": entity_id})
		entity_item.collapsed = false
		if _navigation_selection_kind == "entity" and entity_id == _navigation_selection_id:
			selected_item = entity_item
		var variant_rows_for_entity: Array = variants_by_base.get(entity_id, [])
		for variant_any in variant_rows_for_entity:
			if not (variant_any is Dictionary):
				continue
			var variant_row := variant_any as Dictionary
			var variant_id := String(variant_row.get("variant_id", ""))
			var variant_item := _navigation_tree.create_item(entity_item)
			variant_item.set_text(0, "%s | %s override(s)" % [
				String(variant_row.get("display_name", variant_id)),
				str(int(variant_row.get("override_count", 0))),
			])
			variant_item.set_tooltip_text(0, variant_id)
			variant_item.set_metadata(0, {"kind": "variant", "id": variant_id})
			if _navigation_selection_kind == "variant" and variant_id == _navigation_selection_id:
				selected_item = variant_item
	var asset_domain_items: Dictionary = {}
	var asset_type_items: Dictionary = {}
	for row_any in asset_rows:
		if not (row_any is Dictionary):
			continue
		if asset_root_item == null:
			continue
		var row := row_any as Dictionary
		var owner_domain := String(row.get("owner_domain", "project"))
		if owner_domain.is_empty():
			owner_domain = "project"
		var asset_type := String(row.get("asset_type", "file"))
		var asset_id := String(row.get("asset_id", ""))
		if not asset_domain_items.has(owner_domain):
			var owner_item := _navigation_tree.create_item(asset_root_item)
			owner_item.set_text(0, owner_domain)
			owner_item.set_selectable(0, false)
			owner_item.collapsed = false
			asset_domain_items[owner_domain] = owner_item
		var type_key := "%s::%s" % [owner_domain, asset_type]
		if not asset_type_items.has(type_key):
			var type_item := _navigation_tree.create_item(asset_domain_items[owner_domain])
			type_item.set_text(0, asset_type)
			type_item.set_selectable(0, false)
			type_item.collapsed = false
			asset_type_items[type_key] = type_item
		var asset_item := _navigation_tree.create_item(asset_type_items[type_key])
		asset_item.set_text(0, "%s | %s link(s)" % [String(row.get("path", asset_id)).get_file(), str(int(row.get("link_count", 0)))])
		asset_item.set_tooltip_text(0, String(row.get("path", "")))
		asset_item.set_metadata(0, {"kind": "asset", "id": asset_id})
		if _navigation_selection_kind == "asset" and asset_id == _navigation_selection_id:
			selected_item = asset_item
	var material_library_item: TreeItem = null
	if materials_item != null:
		material_library_item = _navigation_tree.create_item(materials_item)
		material_library_item.set_text(0, "Library")
		material_library_item.set_selectable(0, false)
		material_library_item.collapsed = false
	var biome_base_root_item: TreeItem = null
	var composite_root_item: TreeItem = null
	var environment_root_item: TreeItem = null
	if biome_item != null:
		biome_base_root_item = _navigation_tree.create_item(biome_item)
		biome_base_root_item.set_text(0, "Bases")
		biome_base_root_item.set_selectable(0, false)
		biome_base_root_item.collapsed = false
		composite_root_item = _navigation_tree.create_item(biome_item)
		composite_root_item.set_text(0, "Composites")
		composite_root_item.set_selectable(0, false)
		composite_root_item.collapsed = false
		environment_root_item = _navigation_tree.create_item(biome_item)
		environment_root_item.set_text(0, "Environments")
		environment_root_item.set_selectable(0, false)
		environment_root_item.collapsed = false
	var terrain_target_root_item: TreeItem = null
	var terrain_surface_root_item: TreeItem = null
	var terrain_surface_family_root_item: TreeItem = null
	var terrain_surface_variant_root_item: TreeItem = null
	var terrain_surface_mapping_root_item: TreeItem = null
	var terrain_surface_detail_root_item: TreeItem = null
	if terrain_item != null:
		terrain_target_root_item = _navigation_tree.create_item(terrain_item)
		terrain_target_root_item.set_text(0, "Linked Targets")
		terrain_target_root_item.set_selectable(0, false)
		terrain_target_root_item.collapsed = false
		terrain_surface_root_item = _navigation_tree.create_item(terrain_item)
		terrain_surface_root_item.set_text(0, "Semantic Surfaces")
		terrain_surface_root_item.set_selectable(0, false)
		terrain_surface_root_item.collapsed = false
		terrain_surface_family_root_item = _navigation_tree.create_item(terrain_item)
		terrain_surface_family_root_item.set_text(0, "Surface Families")
		terrain_surface_family_root_item.set_selectable(0, false)
		terrain_surface_family_root_item.collapsed = false
		terrain_surface_variant_root_item = _navigation_tree.create_item(terrain_item)
		terrain_surface_variant_root_item.set_text(0, "Surface Variants")
		terrain_surface_variant_root_item.set_selectable(0, false)
		terrain_surface_variant_root_item.collapsed = false
		terrain_surface_mapping_root_item = _navigation_tree.create_item(terrain_item)
		terrain_surface_mapping_root_item.set_text(0, "Surface Mappings")
		terrain_surface_mapping_root_item.set_selectable(0, false)
		terrain_surface_mapping_root_item.collapsed = false
		terrain_surface_detail_root_item = _navigation_tree.create_item(terrain_item)
		terrain_surface_detail_root_item.set_text(0, "Surface Details")
		terrain_surface_detail_root_item.set_selectable(0, false)
		terrain_surface_detail_root_item.collapsed = false
	var vegetation_family_root_item: TreeItem = null
	if vegetation_item != null:
		vegetation_family_root_item = _navigation_tree.create_item(vegetation_item)
		vegetation_family_root_item.set_text(0, "Families")
		vegetation_family_root_item.set_selectable(0, false)
		vegetation_family_root_item.collapsed = false
	var rock_family_root_item: TreeItem = null
	if rocks_item != null:
		rock_family_root_item = _navigation_tree.create_item(rocks_item)
		rock_family_root_item.set_text(0, "Families")
		rock_family_root_item.set_selectable(0, false)
		rock_family_root_item.collapsed = false
	var logic_group_items: Dictionary = {}
	for row_any in material_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		if material_library_item == null:
			continue
		var logic_label := String(row.get("logic_label", row.get("class_name", "Other")))
		var logic_key := String(row.get("logic_key", logic_label))
		var logic_group_id := "%s::%s" % [String(row.get("logic_family", "other")), logic_key]
		if not logic_group_items.has(logic_group_id):
			var logic_item := _navigation_tree.create_item(material_library_item)
			logic_item.set_text(0, logic_label)
			logic_item.set_metadata(0, {"kind": "material_logic_group", "id": logic_group_id})
			logic_item.set_tooltip_text(0, String(row.get("shader_path", logic_key)))
			logic_item.collapsed = false
			logic_group_items[logic_group_id] = logic_item
		var material_item := _navigation_tree.create_item(logic_group_items[logic_group_id])
		material_item.set_text(0, "%s | %s use(s)" % [
			String(row.get("display_name", row.get("id", ""))),
			str(int(row.get("last_usage_count", 0))),
		])
		material_item.set_tooltip_text(0, String(row.get("resource_path", "")))
		material_item.set_metadata(0, {"kind": "material_profile", "id": String(row.get("id", ""))})
		if _navigation_selection_kind == "material_profile" and String(row.get("id", "")) == _navigation_selection_id:
			selected_item = material_item
		elif _navigation_selection_kind == "material_logic_group" and logic_group_id == _navigation_selection_id:
			selected_item = logic_group_items[logic_group_id]
	for row_any in biome_base_rows:
		if not (row_any is Dictionary) or biome_base_root_item == null:
			continue
		var row := row_any as Dictionary
		var biome_base_id := String(row.get("biome_base_id", ""))
		var substrate := String(row.get("base_substrate", "")).strip_edges()
		var climate := String(row.get("temperature_band", "")).strip_edges()
		var moisture := String(row.get("moisture_band", "")).strip_edges()
		var density := String(row.get("cover_density", "")).strip_edges()
		var qualifiers := PackedStringArray()
		if not substrate.is_empty():
			qualifiers.append(substrate)
		for qualifier in [climate, moisture, density]:
			if not String(qualifier).is_empty():
				qualifiers.append(String(qualifier))
		var base_item := _navigation_tree.create_item(biome_base_root_item)
		base_item.set_text(0, "%s%s" % [
			String(row.get("display_name", biome_base_id)),
			"" if qualifiers.is_empty() else " | %s" % "/".join(qualifiers),
		])
		base_item.set_tooltip_text(0, biome_base_id)
		base_item.set_metadata(0, {"kind": "biome_base", "id": biome_base_id})
		if _navigation_selection_kind == "biome_base" and biome_base_id == _navigation_selection_id:
			selected_item = base_item
	for row_any in composite_biome_rows:
		if not (row_any is Dictionary) or composite_root_item == null:
			continue
		var row := row_any as Dictionary
		var composite_biome_id := String(row.get("composite_biome_id", ""))
		var composite_item := _navigation_tree.create_item(composite_root_item)
		composite_item.set_text(0, "%s | %s" % [String(row.get("display_name", composite_biome_id)), String(row.get("blend_policy", ""))])
		composite_item.set_tooltip_text(0, composite_biome_id)
		composite_item.set_metadata(0, {"kind": "composite_biome", "id": composite_biome_id})
		if _navigation_selection_kind == "composite_biome" and composite_biome_id == _navigation_selection_id:
			selected_item = composite_item
	for row_any in environment_profile_rows:
		if not (row_any is Dictionary) or environment_root_item == null:
			continue
		var row := row_any as Dictionary
		var environment_profile_id := String(row.get("environment_profile_id", ""))
		var humidity_band := String(row.get("humidity_band", "")).strip_edges()
		var suffix := String(row.get("temperature_band", "")).strip_edges()
		if not humidity_band.is_empty():
			suffix = humidity_band if suffix.is_empty() else "%s / %s" % [suffix, humidity_band]
		var environment_item := _navigation_tree.create_item(environment_root_item)
		environment_item.set_text(0, "%s%s" % [
			String(row.get("display_name", environment_profile_id)),
			"" if suffix.is_empty() else " | %s" % suffix,
		])
		environment_item.set_tooltip_text(0, environment_profile_id)
		environment_item.set_metadata(0, {"kind": "environment_profile", "id": environment_profile_id})
		if _navigation_selection_kind == "environment_profile" and environment_profile_id == _navigation_selection_id:
			selected_item = environment_item
	for row_any in terrain_targets:
		if not (row_any is Dictionary) or terrain_target_root_item == null:
			continue
		var row := row_any as Dictionary
		var target_path := String(row.get("terrain_path", ""))
		var target_item := _navigation_tree.create_item(terrain_target_root_item)
		var suffix := ""
		if not bool(row.get("is_present_in_scene", true)):
			suffix = " [missing in scene]"
		target_item.set_text(0, "%s | %d slot(s)%s" % [String(row.get("display_name", target_path)), int(row.get("slot_count", 0)), suffix])
		target_item.set_tooltip_text(0, target_path)
		target_item.set_metadata(0, {"kind": "terrain_target", "id": target_path})
		if _navigation_selection_kind == "terrain_target" and target_path == _navigation_selection_id:
			selected_item = target_item
	for row_any in terrain_surface_rows:
		if not (row_any is Dictionary) or terrain_surface_root_item == null:
			continue
		var row := row_any as Dictionary
		var surface_profile_id := String(row.get("surface_profile_id", ""))
		var slot_key := String(row.get("semantic_slot_key", ""))
		var surface_item := _navigation_tree.create_item(terrain_surface_root_item)
		surface_item.set_text(0, "%s | %s" % [slot_key, String(row.get("display_name", surface_profile_id))])
		surface_item.set_tooltip_text(0, surface_profile_id)
		surface_item.set_metadata(0, {"kind": "terrain_surface_profile", "id": surface_profile_id})
		if _navigation_selection_kind == "terrain_surface_profile" and surface_profile_id == _navigation_selection_id:
			selected_item = surface_item
	for row_any in terrain_surface_family_rows:
		if not (row_any is Dictionary) or terrain_surface_family_root_item == null:
			continue
		var row := row_any as Dictionary
		var family_id := String(row.get("terrain3d_surface_family_id", ""))
		var family_role := String(row.get("family_role", "floor")).strip_edges()
		var state_layer := String(row.get("state_layer", "base")).strip_edges()
		var family_item := _navigation_tree.create_item(terrain_surface_family_root_item)
		family_item.set_text(0, "%s | %s [%s/%s]" % [String(row.get("semantic_slot_key", "")), String(row.get("display_name", family_id)), family_role, state_layer])
		family_item.set_tooltip_text(0, family_id)
		family_item.set_metadata(0, {"kind": "terrain_surface_family", "id": family_id})
		if _navigation_selection_kind == "terrain_surface_family" and family_id == _navigation_selection_id:
			selected_item = family_item
	for row_any in terrain_surface_variant_rows:
		if not (row_any is Dictionary) or terrain_surface_variant_root_item == null:
			continue
		var row := row_any as Dictionary
		var variant_id := String(row.get("terrain3d_surface_variant_id", ""))
		var variant_item := _navigation_tree.create_item(terrain_surface_variant_root_item)
		variant_item.set_text(0, "%s | %s" % [String(row.get("terrain3d_surface_family_id", "")), String(row.get("display_name", variant_id))])
		variant_item.set_tooltip_text(0, variant_id)
		variant_item.set_metadata(0, {"kind": "terrain_surface_variant", "id": variant_id})
		if _navigation_selection_kind == "terrain_surface_variant" and variant_id == _navigation_selection_id:
			selected_item = variant_item
	for row_any in terrain_surface_mapping_rows:
		if not (row_any is Dictionary) or terrain_surface_mapping_root_item == null:
			continue
		var row := row_any as Dictionary
		var mapping_id := String(row.get("biome_surface_family_mapping_id", ""))
		var mapping_item := _navigation_tree.create_item(terrain_surface_mapping_root_item)
		var owner_label := String(row.get("composite_biome_id", "")).strip_edges()
		if owner_label.is_empty():
			owner_label = String(row.get("biome_base_id", "")).strip_edges()
		mapping_item.set_text(0, "%s | %s -> %s [%s/%s]" % [
			owner_label,
			String(row.get("semantic_slot_key", "")),
			String(row.get("terrain3d_surface_family_id", "")),
			String(row.get("mapping_role", "floor")),
			String(row.get("state_layer", "base")),
		])
		mapping_item.set_tooltip_text(0, mapping_id)
		mapping_item.set_metadata(0, {"kind": "biome_surface_family_mapping", "id": mapping_id})
		if _navigation_selection_kind == "biome_surface_family_mapping" and mapping_id == _navigation_selection_id:
			selected_item = mapping_item
	for row_any in terrain_surface_detail_rows:
		if not (row_any is Dictionary) or terrain_surface_detail_root_item == null:
			continue
		var row := row_any as Dictionary
		var detail_id := String(row.get("terrain_surface_detail_profile_id", ""))
		var detail_item := _navigation_tree.create_item(terrain_surface_detail_root_item)
		detail_item.set_text(0, "%s | %s [%s]" % [
			String(row.get("palette_category", "")),
			String(row.get("display_name", detail_id)),
			String(row.get("placement_mode", "transient_surface_detail")),
		])
		detail_item.set_tooltip_text(0, detail_id)
		detail_item.set_metadata(0, {"kind": "terrain_surface_detail_profile", "id": detail_id})
		if _navigation_selection_kind == "terrain_surface_detail_profile" and detail_id == _navigation_selection_id:
			selected_item = detail_item
	for row_any in vegetation_family_rows:
		if not (row_any is Dictionary) or vegetation_family_root_item == null:
			continue
		var row := row_any as Dictionary
		var family_id := String(row.get("vegetation_family_id", ""))
		var family_item := _navigation_tree.create_item(vegetation_family_root_item)
		family_item.set_text(0, "%s | %s" % [String(row.get("family_key", "")), String(row.get("display_name", family_id))])
		family_item.set_tooltip_text(0, family_id)
		family_item.set_metadata(0, {"kind": "vegetation_family", "id": family_id})
		family_item.collapsed = false
		if _navigation_selection_kind == "vegetation_family" and family_id == _navigation_selection_id:
			selected_item = family_item
		selected_item = _add_scatter_mesh_navigation_children(family_item, vegetation_meshes_by_family.get(family_id, []), "vegetation", family_id, selected_item)
	for row_any in rock_family_rows:
		if not (row_any is Dictionary) or rock_family_root_item == null:
			continue
		var row := row_any as Dictionary
		var family_id := String(row.get("rock_family_id", ""))
		var family_item := _navigation_tree.create_item(rock_family_root_item)
		family_item.set_text(0, "%s | %s" % [String(row.get("family_key", "")), String(row.get("display_name", family_id))])
		family_item.set_tooltip_text(0, family_id)
		family_item.set_metadata(0, {"kind": "rock_family", "id": family_id})
		family_item.collapsed = false
		if _navigation_selection_kind == "rock_family" and family_id == _navigation_selection_id:
			selected_item = family_item
		selected_item = _add_scatter_mesh_navigation_children(family_item, rock_meshes_by_family.get(family_id, []), "rocks", family_id, selected_item)
	if selected_item == null and _navigation_selection_kind == "module" and module_items.has(_navigation_selection_id):
		selected_item = module_items[_navigation_selection_id]
	if selected_item == null and _selected_variant_id.is_empty() and _selected_entity_id.is_empty() and module_items.has(_active_module):
		selected_item = module_items[_active_module]
	_apply_navigation_expanded_state(root.get_first_child())
	if selected_item != null:
		_expand_navigation_ancestors(selected_item)
		selected_item.select(0)
	else:
		var first_module: TreeItem = root.get_first_child()
		if first_module != null:
			first_module.collapsed = false
	_suppress_navigation_selection = false


func _remember_navigation_expanded_state() -> void:
	if _navigation_tree == null:
		return
	var root := _navigation_tree.get_root()
	if root == null:
		return
	_remember_navigation_item_expanded_state(root.get_first_child())


func _remember_navigation_item_expanded_state(item: TreeItem) -> void:
	var current := item
	while current != null:
		var key := _navigation_item_key(current)
		if not key.is_empty():
			_navigation_expanded_state[key] = not current.collapsed
		_remember_navigation_item_expanded_state(current.get_first_child())
		current = current.get_next()


func _apply_navigation_expanded_state(item: TreeItem) -> void:
	var current := item
	while current != null:
		var key := _navigation_item_key(current)
		var expanded := bool(_navigation_expanded_state.get(key, false))
		current.collapsed = not expanded
		_apply_navigation_expanded_state(current.get_first_child())
		current = current.get_next()


func _expand_navigation_ancestors(item: TreeItem) -> void:
	var parent := item.get_parent()
	while parent != null:
		parent.collapsed = false
		var key := _navigation_item_key(parent)
		if not key.is_empty():
			_navigation_expanded_state[key] = true
		parent = parent.get_parent()


func _navigation_item_key(item: TreeItem) -> String:
	if item == null:
		return ""
	var metadata: Variant = item.get_metadata(0)
	if metadata is Dictionary:
		var data := metadata as Dictionary
		var kind := String(data.get("kind", "")).strip_edges()
		var id := String(data.get("id", "")).strip_edges()
		if not kind.is_empty() or not id.is_empty():
			return "%s:%s" % [kind, id]
	var labels := PackedStringArray()
	var current := item
	while current != null:
		var label := current.get_text(0).strip_edges()
		if not label.is_empty():
			labels.insert(0, label)
		current = current.get_parent()
	return "path:%s" % "/".join(labels)


func _group_scatter_mesh_rows_by_family(rows: Array) -> Dictionary:
	var grouped := {}
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var family_id := String(row.get("family_id", "")).strip_edges()
		if family_id.is_empty():
			continue
		if not grouped.has(family_id):
			grouped[family_id] = []
		var family_rows: Array = grouped[family_id]
		family_rows.append(row)
		grouped[family_id] = family_rows
	return grouped


func _add_scatter_mesh_navigation_children(
	family_item: TreeItem,
	rows: Array,
	domain: String,
	family_id: String,
	selected_item: TreeItem
) -> TreeItem:
	var selected := selected_item
	if family_item == null:
		return selected
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var mesh_id := String(row.get("scatter_mesh_profile_id", "")).strip_edges()
		if mesh_id.is_empty():
			continue
		var mesh_item := _navigation_tree.create_item(family_item)
		mesh_item.set_text(0, _scatter_mesh_navigation_label(row))
		mesh_item.set_tooltip_text(0, _scatter_mesh_navigation_tooltip(row))
		mesh_item.set_metadata(0, {
			"kind": "scatter_mesh_profile",
			"id": mesh_id,
			"domain": domain,
			"family_id": family_id,
		})
		if _navigation_selection_kind == "scatter_mesh_profile" and mesh_id == _navigation_selection_id:
			selected = mesh_item
	return selected


func _scatter_mesh_navigation_label(row: Dictionary) -> String:
	var scene_path := String(row.get("scene_path", "")).strip_edges()
	if not scene_path.is_empty():
		return scene_path.get_file()
	var display_name := String(row.get("display_name", "")).strip_edges()
	if not display_name.is_empty():
		return display_name
	return String(row.get("scatter_mesh_profile_id", "mesh"))


func _scatter_mesh_navigation_tooltip(row: Dictionary) -> String:
	var scene_path := String(row.get("scene_path", "")).strip_edges()
	if not scene_path.is_empty():
		return scene_path
	return String(row.get("scatter_mesh_profile_id", ""))


func _save_entity_pressed() -> void:
	if _database_service == null:
		return
	var entity_id := _entity_id_input.text.strip_edges() if _entity_id_input != null else ""
	var domain := _entity_domain_input.text.strip_edges() if _entity_domain_input != null else ""
	var display_name := _entity_name_input.text.strip_edges() if _entity_name_input != null else ""
	var status := _option_button_selected_metadata(_entity_status_option)
	var description := _entity_description_input.text.strip_edges() if _entity_description_input != null else ""
	if entity_id.is_empty() or domain.is_empty() or display_name.is_empty():
		_append_report("Base entity save skipped: id, domain, and display name are required.")
		return
	var repo := EntityRepositoryScript.new(_database_service)
	var success := bool(repo.call("upsert_entity", entity_id, domain, display_name, description, status))
	if not success:
		_append_report("Base entity save failed: %s" % String(_database_service.call("get_last_error")))
		return
	_selected_entity_id = entity_id
	_selected_variant_id = ""
	_append_report("Saved base entity %s [%s]." % [entity_id, domain])
	_refresh_catalog_views()
	_update_catalog_preview(entity_id)


func _save_variant_pressed() -> void:
	if _database_service == null:
		return
	var base_record_id := _option_button_selected_metadata(_variant_base_option)
	var variant_key := _variant_key_input.text.strip_edges() if _variant_key_input != null else ""
	var display_name := _variant_name_input.text.strip_edges() if _variant_name_input != null else ""
	var status := _option_button_selected_metadata(_variant_status_option)
	var priority := int(_variant_priority_input.value) if _variant_priority_input != null else 0
	var description_override := _variant_description_input.text.strip_edges() if _variant_description_input != null else ""
	if base_record_id.is_empty() or variant_key.is_empty():
		_append_report("Variant save skipped: base record and variant key are required.")
		return
	if display_name.is_empty():
		display_name = variant_key.capitalize()
	var repo := EntityRepositoryScript.new(_database_service)
	var result: Dictionary = repo.call("upsert_variant", base_record_id, variant_key, display_name, status, priority)
	if not bool(result.get("ok", false)):
		_append_report("Variant save failed: %s" % String(result.get("error", "Unknown error.")))
		return
	var variant_id := String(result.get("variant_id", ""))
	if description_override.is_empty():
		repo.call("clear_variant_override", variant_id, "description")
	else:
		repo.call("upsert_variant_override", variant_id, "description", description_override)
	_selected_entity_id = base_record_id
	_selected_variant_id = variant_id
	_append_report("Saved variant %s for %s." % [variant_key, base_record_id])
	_refresh_catalog_views()
	_update_catalog_preview(variant_id)


func _clear_entity_form() -> void:
	_selected_entity_id = ""
	if _entity_id_input != null:
		_entity_id_input.text = ""
	if _entity_domain_input != null:
		_entity_domain_input.text = ""
	if _entity_name_input != null:
		_entity_name_input.text = ""
	if _entity_status_option != null:
		_select_option_button_metadata(_entity_status_option, "draft")
	if _entity_description_input != null:
		_entity_description_input.text = ""


func _clear_variant_form() -> void:
	_selected_variant_id = ""
	if _variant_base_option != null:
		_select_option_button_metadata(_variant_base_option, "")
	if _variant_key_input != null:
		_variant_key_input.text = ""
	if _variant_name_input != null:
		_variant_name_input.text = ""
	if _variant_status_option != null:
		_select_option_button_metadata(_variant_status_option, "draft")
	if _variant_priority_input != null:
		_variant_priority_input.value = 0
	if _variant_description_input != null:
		_variant_description_input.text = ""


func _use_selected_base_pressed() -> void:
	if _selected_entity_id.is_empty() or _variant_base_option == null:
		return
	_select_option_button_metadata(_variant_base_option, _selected_entity_id)


func _use_selected_base_for_asset_pressed() -> void:
	if _selected_entity_id.is_empty() or _asset_link_entity_option == null:
		return
	_select_option_button_metadata(_asset_link_entity_option, _selected_entity_id)


func _on_navigation_tree_selected() -> void:
	if _navigation_tree == null or _suppress_navigation_selection:
		return
	var selected := _navigation_tree.get_selected()
	if selected == null:
		return
	var metadata: Variant = selected.get_metadata(0)
	if not (metadata is Dictionary):
		return
	var data := metadata as Dictionary
	var kind := String(data.get("kind", ""))
	var record_id := String(data.get("id", ""))
	call_deferred("_reset_record_scroll_positions")
	match kind:
		"module":
			_navigation_selection_kind = "module"
			_navigation_selection_id = record_id
			_set_active_module(record_id)
		"entity":
			_navigation_selection_kind = "entity"
			_navigation_selection_id = record_id
			_selected_entity_id = record_id
			_selected_variant_id = ""
			_selected_asset_id = ""
			if _active_module != "Overview":
				_set_active_module("Overview", false)
			_select_overview_forms_tab("Base")
			_load_entity_into_form(record_id)
			if _variant_base_option != null:
				_select_option_button_metadata(_variant_base_option, record_id)
			if _asset_link_entity_option != null:
				_select_option_button_metadata(_asset_link_entity_option, record_id)
			_update_catalog_preview(record_id)
		"variant":
			_navigation_selection_kind = "variant"
			_navigation_selection_id = record_id
			_selected_variant_id = record_id
			_selected_asset_id = ""
			if _active_module != "Overview":
				_set_active_module("Overview", false)
			_select_overview_forms_tab("Variant")
			_load_variant_into_form(record_id)
			var repo := EntityRepositoryScript.new(_database_service)
			var variant_row: Dictionary = repo.call("get_variant", record_id)
			_selected_entity_id = String(variant_row.get("base_record_id", ""))
			if _asset_link_entity_option != null:
				_select_option_button_metadata(_asset_link_entity_option, _selected_entity_id)
			_update_catalog_preview(record_id)
		"asset":
			_navigation_selection_kind = "asset"
			_navigation_selection_id = record_id
			_selected_asset_id = record_id
			if _active_module != "Overview":
				_set_active_module("Overview", false)
			_select_overview_forms_tab("Assets")
			_update_asset_preview(record_id)
		"database_tab":
			_navigation_selection_kind = "database_tab"
			_navigation_selection_id = record_id
			if _active_module != "Database":
				_set_active_module("Database", false)
			_select_database_tab(record_id)
		"material_logic_group":
			_navigation_selection_kind = "material_logic_group"
			_navigation_selection_id = record_id
			_selected_asset_id = ""
			_selected_material_profile_id = ""
			_set_active_module("Materials", false)
			_refresh_materials_panel()
		"material_profile":
			_navigation_selection_kind = "material_profile"
			_navigation_selection_id = record_id
			_selected_asset_id = ""
			_selected_material_profile_id = record_id
			_set_active_module("Materials", false)
			_refresh_materials_panel()
		"biome_base":
			_navigation_selection_kind = "biome_base"
			_navigation_selection_id = record_id
			_selected_biome_base_id = record_id
			_set_active_module("Biome", false)
			_select_biome_tab("Bases")
			_load_biome_base_into_form(record_id)
			_refresh_biome_panel()
		"composite_biome":
			_navigation_selection_kind = "composite_biome"
			_navigation_selection_id = record_id
			_selected_composite_biome_id = record_id
			_set_active_module("Biome", false)
			_select_biome_tab("Composites")
			_load_composite_biome_into_form(record_id)
			_refresh_biome_panel()
		"environment_profile":
			_navigation_selection_kind = "environment_profile"
			_navigation_selection_id = record_id
			_selected_environment_profile_id = record_id
			_set_active_module("Biome", false)
			_select_biome_tab("Environments")
			_load_environment_profile_into_form(record_id)
			_refresh_biome_panel()
		"terrain_target":
			_navigation_selection_kind = "terrain_target"
			_navigation_selection_id = record_id
			_selected_terrain_target_path = record_id
			_set_active_module("Terrain", false)
			_select_terrain_tab("Linked Targets")
			_refresh_terrain_panel()
		"terrain_surface_profile":
			_navigation_selection_kind = "terrain_surface_profile"
			_navigation_selection_id = record_id
			_selected_surface_profile_id = record_id
			_set_active_module("Terrain", false)
			_select_terrain_tab("Semantic Surfaces")
			_select_surface_profile_option(record_id)
			_load_surface_profile_into_form(record_id)
		"terrain_surface_family":
			_navigation_selection_kind = "terrain_surface_family"
			_navigation_selection_id = record_id
			_selected_surface_family_id = record_id
			_set_active_module("Terrain", false)
			_select_terrain_tab("Surface Families")
			_load_surface_family_into_form(record_id)
		"terrain_surface_variant":
			_navigation_selection_kind = "terrain_surface_variant"
			_navigation_selection_id = record_id
			_selected_surface_variant_id = record_id
			_set_active_module("Terrain", false)
			_select_terrain_tab("Surface Variants")
			_load_surface_variant_into_form(record_id)
		"biome_surface_family_mapping":
			_navigation_selection_kind = "biome_surface_family_mapping"
			_navigation_selection_id = record_id
			_selected_surface_mapping_id = record_id
			_set_active_module("Terrain", false)
			_select_terrain_tab("Surface Mappings")
			_load_surface_mapping_into_form(record_id)
			_refresh_terrain_panel()
		"terrain_surface_detail_profile":
			_navigation_selection_kind = "terrain_surface_detail_profile"
			_navigation_selection_id = record_id
			_selected_surface_detail_profile_id = record_id
			_set_active_module("Terrain", false)
			_select_terrain_tab("Surface Details")
			_load_surface_detail_profile_into_form(record_id)
			_refresh_terrain_panel()
		"vegetation_family":
			_navigation_selection_kind = "vegetation_family"
			_navigation_selection_id = record_id
			_selected_vegetation_family_id = record_id
			_selected_scatter_mesh_profile_id = ""
			_set_active_module("Vegetation", false)
			_refresh_module_view()
		"rock_family":
			_navigation_selection_kind = "rock_family"
			_navigation_selection_id = record_id
			_selected_rock_family_id = record_id
			_selected_scatter_mesh_profile_id = ""
			_set_active_module("Rocks", false)
			_refresh_module_view()
		"scatter_mesh_profile":
			_navigation_selection_kind = "scatter_mesh_profile"
			_navigation_selection_id = record_id
			_selected_scatter_mesh_profile_id = record_id
			var domain := String(data.get("domain", "vegetation"))
			var family_id := String(data.get("family_id", ""))
			if domain == "rocks":
				_selected_rock_family_id = family_id
				_set_active_module("Rocks", false)
			else:
				_selected_vegetation_family_id = family_id
				_set_active_module("Vegetation", false)
			_refresh_module_view()


func _sync_navigation_tree_selection() -> void:
	if _navigation_tree == null:
		return
	var root := _navigation_tree.get_root()
	if root == null:
		return
	var target := _find_navigation_tree_item(root.get_first_child())
	if target == null:
		return
	_suppress_navigation_selection = true
	target.select(0)
	_navigation_tree.scroll_to_item(target)
	_suppress_navigation_selection = false


func _reset_record_scroll_positions() -> void:
	if _scatter_parameter_scroll != null:
		_scatter_parameter_scroll.scroll_vertical = 0
	for text_edit in [
		_module_content_text,
		_entity_description_input,
		_variant_description_input,
		_biome_base_notes_input,
		_biome_base_detail_text,
		_composite_biome_notes_input,
		_composite_detail_text,
		_terrain_binding_detail_text,
		_surface_profile_notes_input,
		_surface_profile_detail_text,
		_surface_family_notes_input,
		_surface_family_detail_text,
		_surface_variant_notes_input,
		_surface_variant_detail_text,
		_surface_mapping_notes_input,
		_surface_mapping_detail_text,
		_scatter_family_notes_input,
		_scatter_family_detail_text,
		_scatter_mesh_notes_input,
	]:
		if text_edit != null:
			text_edit.scroll_vertical = 0
			text_edit.scroll_horizontal = 0


func _find_navigation_tree_item(item: TreeItem) -> TreeItem:
	var current := item
	while current != null:
		var metadata: Variant = current.get_metadata(0)
		if metadata is Dictionary:
			var data := metadata as Dictionary
			if String(data.get("kind", "")) == _navigation_selection_kind and String(data.get("id", "")) == _navigation_selection_id:
				return current
		var child_match := _find_navigation_tree_item(current.get_first_child())
		if child_match != null:
			return child_match
		current = current.get_next()
	return null


func _load_entity_into_form(entity_id: String) -> void:
	var repo := EntityRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_entity", entity_id)
	if row.is_empty():
		return
	if _entity_id_input != null:
		_entity_id_input.text = String(row.get("entity_id", ""))
	if _entity_domain_input != null:
		_entity_domain_input.text = String(row.get("domain", ""))
	if _entity_name_input != null:
		_entity_name_input.text = String(row.get("display_name", ""))
	if _entity_status_option != null:
		_select_option_button_metadata(_entity_status_option, String(row.get("status", "draft")))
	if _entity_description_input != null:
		_entity_description_input.text = String(row.get("description", ""))


func _load_variant_into_form(variant_id: String) -> void:
	var repo := EntityRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_variant", variant_id)
	if row.is_empty():
		return
	if _variant_base_option != null:
		_select_option_button_metadata(_variant_base_option, String(row.get("base_record_id", "")))
	if _variant_key_input != null:
		_variant_key_input.text = String(row.get("variant_key", ""))
	if _variant_name_input != null:
		_variant_name_input.text = String(row.get("display_name", ""))
	if _variant_status_option != null:
		_select_option_button_metadata(_variant_status_option, String(row.get("status", "draft")))
	if _variant_priority_input != null:
		_variant_priority_input.value = float(int(row.get("priority", 0)))
	if _variant_description_input != null:
		_variant_description_input.text = ""
		var overrides: Array = repo.call("list_variant_overrides", variant_id)
		for override_any in overrides:
			if override_any is Dictionary:
				var override_row := override_any as Dictionary
				if String(override_row.get("field_path", "")) == "description":
					_variant_description_input.text = String(repo.call("_coerce_override_value", override_row))
					break


func _update_catalog_preview(record_id: String) -> void:
	if _catalog_preview_text == null:
		return
	if _database_service == null:
		_catalog_preview_text.text = "Database service unavailable."
		_set_texture_preview(_catalog_preview_texture, _catalog_preview_status_label, null, "")
		return
	var repo := EntityRepositoryScript.new(_database_service)
	var resolved: Dictionary = repo.call("resolve_record", record_id)
	if not bool(resolved.get("ok", false)):
		_catalog_preview_text.text = "Resolve failed: %s" % String(resolved.get("error", "Unknown error."))
		_set_texture_preview(_catalog_preview_texture, _catalog_preview_status_label, null, "")
		return
	_catalog_preview_text.text = _format_record_preview_text(resolved)
	var preview_path := _pick_record_preview_resource_path(resolved)
	_set_preview_from_resource_path(_catalog_preview_texture, _catalog_preview_status_label, preview_path)
	var record_kind := String(resolved.get("record_kind", "entity"))
	if record_kind == "variant":
		_select_overview_forms_tab("Variant")
	else:
		_select_overview_forms_tab("Base")


func _update_asset_preview(asset_id: String) -> void:
	if _catalog_preview_text == null:
		return
	if _database_service == null:
		_catalog_preview_text.text = "Database service unavailable."
		_set_texture_preview(_catalog_preview_texture, _catalog_preview_status_label, null, "")
		return
	var repo := AssetRepositoryScript.new(_database_service)
	var asset: Dictionary = repo.call("get_asset", asset_id)
	if asset.is_empty():
		_catalog_preview_text.text = "Asset not found: %s" % asset_id
		_set_texture_preview(_catalog_preview_texture, _catalog_preview_status_label, null, "")
		return
	_catalog_preview_text.text = _format_asset_preview_text(asset)
	_set_preview_from_resource_path(_catalog_preview_texture, _catalog_preview_status_label, String(asset.get("path", "")))
	_select_overview_forms_tab("Assets")


func _format_record_preview_text(payload: Dictionary) -> String:
	var lines := PackedStringArray()
	var record_kind := String(payload.get("record_kind", "record"))
	var resolved := payload.get("resolved", {}) as Dictionary
	var base := payload.get("base", {}) as Dictionary
	var variant := payload.get("variant", {}) as Dictionary
	var assets := payload.get("assets", []) as Array
	var overrides := payload.get("overrides", []) as Array
	lines.append("Record type: %s" % record_kind.capitalize())
	lines.append("Display name: %s" % String(resolved.get("display_name", base.get("display_name", ""))))
	lines.append("Domain: %s" % String(resolved.get("domain", base.get("domain", ""))))
	lines.append("Status: %s" % String(resolved.get("status", base.get("status", ""))))
	lines.append("Resolved id: %s" % String(resolved.get("entity_id", base.get("entity_id", ""))))
	if record_kind == "variant":
		lines.append("Base record: %s" % String(variant.get("base_record_id", "")))
		lines.append("Variant key: %s" % String(variant.get("variant_key", "")))
		lines.append("Overrides: %d" % overrides.size())
	var description := String(resolved.get("description", base.get("description", ""))).strip_edges()
	if not description.is_empty():
		lines.append("")
		lines.append(description)
	if not assets.is_empty():
		lines.append("")
		lines.append("Linked assets:")
		for asset_any in assets:
			if asset_any is Dictionary:
				var asset := asset_any as Dictionary
				lines.append(
					"- %s | %s | %s" %
					[
						String(asset.get("asset_slot", "")),
						String(asset.get("asset_type", "")),
						String(asset.get("path", "")),
					]
				)
	return "\n".join(lines)


func _format_asset_preview_text(asset: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("Asset id: %s" % String(asset.get("asset_id", "")))
	lines.append("Type: %s" % String(asset.get("asset_type", "")))
	lines.append("Owner domain: %s" % String(asset.get("owner_domain", "")))
	lines.append("Import status: %s" % String(asset.get("import_status", "")))
	lines.append("Path: %s" % String(asset.get("path", "")))
	lines.append("Links: %d" % int(asset.get("link_count", 0)))
	var links_any: Variant = asset.get("links", [])
	if links_any is Array and not (links_any as Array).is_empty():
		lines.append("")
		lines.append("Entity links:")
		for link_any in links_any:
			if link_any is Dictionary:
				var link := link_any as Dictionary
				lines.append(
					"- %s | %s | %s" %
					[
						String(link.get("entity_id", "")),
						String(link.get("asset_slot", "")),
						"primary" if bool(link.get("is_primary", false)) else "secondary",
					]
				)
	return "\n".join(lines)


func _pick_record_preview_resource_path(payload: Dictionary) -> String:
	var assets_any: Variant = payload.get("assets", [])
	if assets_any is Array:
		var assets := assets_any as Array
		for asset_any in assets:
			if asset_any is Dictionary:
				var asset := asset_any as Dictionary
				var path := String(asset.get("path", "")).strip_edges()
				var asset_type := String(asset.get("asset_type", "")).strip_edges().to_lower()
				if asset_type in ["texture", "material"]:
					return path
		for asset_any in assets:
			if asset_any is Dictionary:
				var fallback_path := String((asset_any as Dictionary).get("path", "")).strip_edges()
				if not fallback_path.is_empty():
					return fallback_path
	return ""


func _set_preview_from_resource_path(target: TextureRect, status_label: Label, resource_path: String) -> void:
	var normalized_path := resource_path.strip_edges()
	if target == _catalog_preview_texture:
		_clear_scene_preview()
	if normalized_path.is_empty():
		_set_texture_preview(target, status_label, null, "No direct asset preview available for this selection.")
		return
	var loaded: Variant = load(normalized_path)
	if target == _catalog_preview_texture and _try_set_scene_preview_from_loaded_resource(loaded, normalized_path):
		_set_texture_preview(target, status_label, null, normalized_path)
		return
	var texture := _extract_preview_texture_from_loaded_resource(loaded)
	if texture != null:
		_set_texture_preview(target, status_label, texture, normalized_path)
		return
	_set_texture_preview(target, status_label, null, normalized_path)


func _set_texture_preview(target: TextureRect, status_label: Label, texture: Texture2D, status_text: String) -> void:
	if target != null:
		target.texture = texture
		target.visible = texture != null
	if status_label != null:
		status_label.text = status_text


func _extract_preview_texture_from_resource_path(resource_path: String) -> Texture2D:
	if resource_path.is_empty():
		return null
	var loaded: Variant = load(resource_path)
	return _extract_preview_texture_from_loaded_resource(loaded)


func _extract_preview_texture_from_loaded_resource(loaded: Variant) -> Texture2D:
	if loaded is Texture2D:
		return loaded as Texture2D
	if loaded is BaseMaterial3D:
		var material := loaded as BaseMaterial3D
		if material.albedo_texture is Texture2D:
			return material.albedo_texture
	if loaded is ShaderMaterial:
		var shader_material := loaded as ShaderMaterial
		var texture_any: Variant = shader_material.get_shader_parameter("albedo_texture")
		if texture_any is Texture2D:
			return texture_any as Texture2D
		texture_any = shader_material.get_shader_parameter("texture_albedo")
		if texture_any is Texture2D:
			return texture_any as Texture2D
	return null


func _try_set_scene_preview_from_loaded_resource(loaded: Variant, resource_path: String) -> bool:
	if _catalog_preview_scene_container == null or _catalog_preview_scene_anchor == null:
		return false
	var preview_node := _build_scene_preview_node_from_loaded_resource(loaded)
	if preview_node == null:
		return false
	_clear_scene_preview()
	_catalog_preview_scene_anchor.add_child(preview_node)
	preview_node.owner = null
	_fit_scene_preview_camera(preview_node)
	_catalog_preview_scene_container.visible = true
	if _catalog_preview_scene_viewport != null:
		_catalog_preview_scene_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_catalog_preview_mode = "scene"
	if _catalog_preview_status_label != null:
		_catalog_preview_status_label.text = resource_path
	return true


func _build_scene_preview_node_from_loaded_resource(loaded: Variant) -> Node3D:
	if loaded is PackedScene:
		var scene := loaded as PackedScene
		var instance := scene.instantiate(PackedScene.GEN_EDIT_STATE_DISABLED)
		if instance is Node3D:
			return instance as Node3D
		if instance != null:
			instance.queue_free()
		return null
	if loaded is Mesh:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.mesh = loaded as Mesh
		return mesh_instance
	if loaded is Material:
		var sphere := SphereMesh.new()
		sphere.radial_segments = 32
		sphere.rings = 16
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.mesh = sphere
		mesh_instance.material_override = loaded as Material
		return mesh_instance
	return null


func _clear_scene_preview() -> void:
	if _catalog_preview_scene_anchor != null:
		for child in _catalog_preview_scene_anchor.get_children():
			_catalog_preview_scene_anchor.remove_child(child)
			child.queue_free()
	if _catalog_preview_scene_container != null:
		_catalog_preview_scene_container.visible = false
	_catalog_preview_mode = "none"


func _fit_scene_preview_camera(preview_root: Node3D) -> void:
	if _catalog_preview_scene_camera == null:
		return
	var bounds := _compute_preview_bounds(preview_root)
	var center: Vector3 = bounds.get("center", Vector3.ZERO)
	var radius := float(bounds.get("radius", 1.0))
	if radius <= 0.01:
		radius = 1.0
	var distance := maxf(radius * 2.75, 1.75)
	_catalog_preview_scene_camera.position = center + Vector3(distance * 0.3, radius * 0.75, distance)
	_catalog_preview_scene_camera.look_at(center, Vector3.UP)
	_catalog_preview_scene_camera.near = 0.05
	_catalog_preview_scene_camera.far = maxf(distance * 8.0, 32.0)


func _compute_preview_bounds(preview_root: Node3D) -> Dictionary:
	var state := {
		"has_bounds": false,
		"min": Vector3.ZERO,
		"max": Vector3.ZERO,
	}
	_collect_preview_bounds_recursive(preview_root, Transform3D.IDENTITY, state)
	if not bool(state.get("has_bounds", false)):
		return {
			"center": Vector3.ZERO,
			"radius": 1.0,
		}
	var min_v: Vector3 = state.get("min", Vector3.ZERO)
	var max_v: Vector3 = state.get("max", Vector3.ZERO)
	var center := (min_v + max_v) * 0.5
	var radius := center.distance_to(max_v)
	return {
		"center": center,
		"radius": maxf(radius, 0.5),
	}


func _collect_preview_bounds_recursive(node: Node, parent_transform: Transform3D, state: Dictionary) -> void:
	var next_transform := parent_transform
	if node is Node3D:
		next_transform = parent_transform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			_merge_preview_aabb(next_transform, mesh_instance.mesh.get_aabb(), state)
	elif node != null and node.has_method("get_aabb") and node is Node3D:
		var aabb_any: Variant = node.call("get_aabb")
		if aabb_any is AABB:
			var other_aabb: AABB = aabb_any
			_merge_preview_aabb(next_transform, other_aabb, state)
	for child_any in node.get_children():
		if child_any is Node:
			_collect_preview_bounds_recursive(child_any as Node, next_transform, state)


func _merge_preview_aabb(transform: Transform3D, aabb: AABB, state: Dictionary) -> void:
	var corners := [
		Vector3(aabb.position.x, aabb.position.y, aabb.position.z),
		Vector3(aabb.position.x + aabb.size.x, aabb.position.y, aabb.position.z),
		Vector3(aabb.position.x, aabb.position.y + aabb.size.y, aabb.position.z),
		Vector3(aabb.position.x, aabb.position.y, aabb.position.z + aabb.size.z),
		Vector3(aabb.position.x + aabb.size.x, aabb.position.y + aabb.size.y, aabb.position.z),
		Vector3(aabb.position.x + aabb.size.x, aabb.position.y, aabb.position.z + aabb.size.z),
		Vector3(aabb.position.x, aabb.position.y + aabb.size.y, aabb.position.z + aabb.size.z),
		Vector3(aabb.position.x + aabb.size.x, aabb.position.y + aabb.size.y, aabb.position.z + aabb.size.z),
	]
	for corner in corners:
		var world_point: Vector3 = transform * corner
		if not bool(state.get("has_bounds", false)):
			state["has_bounds"] = true
			state["min"] = world_point
			state["max"] = world_point
			continue
		var min_v: Vector3 = state.get("min", world_point)
		var max_v: Vector3 = state.get("max", world_point)
		min_v = Vector3(minf(min_v.x, world_point.x), minf(min_v.y, world_point.y), minf(min_v.z, world_point.z))
		max_v = Vector3(maxf(max_v.x, world_point.x), maxf(max_v.y, world_point.y), maxf(max_v.z, world_point.z))
		state["min"] = min_v
		state["max"] = max_v


func _on_catalog_filter_submitted(_value: String) -> void:
	_refresh_catalog_views()


func _refresh_materials_panel() -> void:
	if _material_detail_text == null or _material_target_status_label == null:
		return
	var targets := _get_selected_scene_material_targets()
	var scene_root := _editor_interface.get_edited_scene_root() if _editor_interface != null else null
	var scene_path := String(scene_root.scene_file_path if scene_root != null else "").strip_edges()
	var binding_rows: Array = []
	var binding_lookup: Dictionary = {}
	if _database_service != null and not scene_path.is_empty():
		var binding_repo := SceneBindingRepositoryScript.new(_database_service)
		binding_rows = binding_repo.call("list_scene_bindings_for_scene", scene_path)
		for row_any in binding_rows:
			if row_any is Dictionary:
				var row := row_any as Dictionary
				var lookup_key := "%s::%s" % [String(row.get("node_path", "")), String(row.get("binding_key", ""))]
				binding_lookup[lookup_key] = row
	var target_summary := "Selected scene targets: %d override-capable node(s)." % targets.size()
	if targets.is_empty():
		target_summary += " Select GeometryInstance3D or CSG nodes in the scene to enable assignment."
	if scene_path.is_empty():
		target_summary += " Open a saved scene to persist DB-backed bindings."
	else:
		target_summary += " Active scene bindings: %d." % binding_rows.size()
	var detail_text := "Select a material profile from the left tree under Materials -> Library, or add curated material files through drag/drop or FileSystem selection."
	var preview_path := ""
	var can_assign := false
	var can_edit := false
	var can_clear := false
	var bound_target_count := 0
	var bound_to_selected_profile := 0
	if scene_root != null:
		for target in targets:
			var binding_descriptor := _build_material_binding_descriptor_for_target(scene_root, target)
			if binding_descriptor.is_empty():
				continue
			var lookup_key := "%s::%s" % [String(binding_descriptor.get("node_path", "")), String(binding_descriptor.get("binding_key", ""))]
			if binding_lookup.has(lookup_key):
				bound_target_count += 1
				can_clear = true
	if _database_service != null:
		var repo := MaterialProfileRepositoryScript.new(_database_service)
		if _navigation_selection_kind == "material_profile" and not _selected_material_profile_id.is_empty():
			var profile := repo.call("get_material_profile", _selected_material_profile_id) as Dictionary
			if not profile.is_empty():
				for row_any in binding_rows:
					if row_any is Dictionary and _binding_matches_material_profile(row_any as Dictionary, profile):
						bound_to_selected_profile += 1
				detail_text = _build_material_profile_detail_text(profile, targets, scene_path, bound_to_selected_profile, bound_target_count)
				preview_path = String(profile.get("resource_path", ""))
				can_edit = not String(profile.get("resource_path", "")).strip_edges().is_empty()
				can_assign = can_edit and not targets.is_empty() and not scene_path.is_empty()
		elif _navigation_selection_kind == "material_logic_group" and not _navigation_selection_id.is_empty():
			var group_parts := _navigation_selection_id.split("::", false, 1)
			if group_parts.size() == 2:
				var family := group_parts[0]
				var key := group_parts[1]
				var rows: Array = repo.call("list_material_profiles", 32, family, key, "")
				var lines := PackedStringArray()
				var group_label := key
				if family == "pbr":
					group_label = "PBR"
				lines.append("Logic group: %s" % group_label)
				lines.append("Profiles: %d" % rows.size())
				lines.append("")
				for row_any in rows:
					if row_any is Dictionary:
						var row := row_any as Dictionary
						lines.append("- %s | %s use(s)" % [String(row.get("display_name", "")), str(int(row.get("last_usage_count", 0)))])
				detail_text = "\n".join(lines)
	_material_target_status_label.text = target_summary
	_material_detail_text.text = detail_text
	_set_preview_from_resource_path(_material_preview_texture, _material_preview_status_label, preview_path)
	if _assign_selected_material_button != null:
		_assign_selected_material_button.disabled = not can_assign
	if _edit_selected_material_button != null:
		_edit_selected_material_button.disabled = not can_edit
	if _clear_selected_material_binding_button != null:
		_clear_selected_material_binding_button.disabled = not can_clear


func _on_material_intake_dropped(paths: PackedStringArray) -> void:
	if paths.is_empty():
		return
	intake_material_paths(paths)


func _focus_material_profile_if_available(profile_ids: PackedStringArray) -> void:
	if profile_ids.is_empty():
		return
	_selected_material_profile_id = profile_ids[0]
	_navigation_selection_kind = "material_profile"
	_navigation_selection_id = _selected_material_profile_id
	_sync_navigation_tree_selection()


func _focus_asset_if_available(asset_ids: PackedStringArray) -> void:
	if asset_ids.is_empty():
		return
	_selected_asset_id = asset_ids[0]
	_navigation_selection_kind = "asset"
	_navigation_selection_id = _selected_asset_id
	_sync_navigation_tree_selection()


func _select_overview_forms_tab(tab_name: String) -> void:
	if _overview_forms_tabs == null:
		return
	for child in _overview_forms_tabs.get_children():
		if child is Control and String((child as Control).name) == tab_name:
			_overview_forms_tabs.current_tab = _overview_forms_tabs.get_tab_idx_from_control(child)
			return


func _select_database_tab(tab_id: String) -> void:
	if _database_tabs == null:
		return
	var target: Control = null
	match tab_id:
		"workspace":
			target = _database_workspace_tab
		"status":
			target = _database_status_tab
		"context":
			target = _database_context_tab
		"bindings":
			target = _database_bindings_tab
		"actions":
			target = _database_actions_tab
		_:
			target = _database_workspace_tab
	if target != null:
		_database_tabs.current_tab = _database_tabs.get_tab_idx_from_control(target)


func _select_biome_tab(tab_name: String) -> void:
	if _biome_tabs == null:
		return
	for child in _biome_tabs.get_children():
		if child is Control and String((child as Control).name) == tab_name:
			_biome_tabs.current_tab = _biome_tabs.get_tab_idx_from_control(child)
			return


func _select_terrain_tab(tab_name: String) -> void:
	var surface_editor_tabs := {
		"Semantic Surfaces": true,
		"Semantic Surface Editor": true,
		"Surface Families": true,
		"Surface Variants": true,
		"Surface Mappings": true,
		"Surface Details": true,
	}
	var show_surface_editor := surface_editor_tabs.has(tab_name)
	if _terrain_target_mode_panel != null:
		_terrain_target_mode_panel.visible = not show_surface_editor
	if _surface_profile_mode_panel != null:
		_surface_profile_mode_panel.visible = show_surface_editor
	if show_surface_editor and _terrain_surface_editor_tabs != null:
		for child in _terrain_surface_editor_tabs.get_children():
			if child is Control and String((child as Control).name) == tab_name:
				_terrain_surface_editor_tabs.current_tab = _terrain_surface_editor_tabs.get_tab_idx_from_control(child)
				break
	if _terrain_target_mode_panel != null or _surface_profile_mode_panel != null:
		return
	if _terrain_tabs == null:
		return
	for child in _terrain_tabs.get_children():
		if child is Control and String((child as Control).name) == tab_name:
			_terrain_tabs.current_tab = _terrain_tabs.get_tab_idx_from_control(child)
			return


func _refresh_biome_panel() -> void:
	if _biome_panel == null:
		return
	var status: Dictionary = _database_service.call("refresh_status") if _database_service != null else {}
	if not bool(status.get("schema_ready", false)):
		if _biome_base_detail_text != null:
			_biome_base_detail_text.text = "Initialize the authoring database to edit biome bases."
		if _composite_detail_text != null:
			_composite_detail_text.text = "Initialize the authoring database to edit composite biomes."
		if _environment_profile_detail_text != null:
			_environment_profile_detail_text.text = "Initialize the authoring database to edit environment profiles."
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	_refresh_biome_reference_options(repo)
	if not _selected_biome_base_id.is_empty():
		var base_row: Dictionary = repo.call("get_biome_base", _selected_biome_base_id)
		if not base_row.is_empty():
			_select_option_button_metadata(_biome_base_topology_option, String(base_row.get("default_topology_profile_id", "")))
			if _biome_base_detail_text != null:
				_biome_base_detail_text.text = _build_biome_base_detail_text(base_row)
	elif _biome_base_detail_text != null:
		_biome_base_detail_text.text = "Select a biome base from the left tree or create a new one."
	if not _selected_composite_biome_id.is_empty() and _composite_detail_text != null:
		_composite_detail_text.text = _build_composite_detail_text(_selected_composite_biome_id, repo)
	elif _composite_detail_text != null:
		_composite_detail_text.text = "Select a composite biome from the left tree or create a new one."
	if not _selected_environment_profile_id.is_empty() and _environment_profile_detail_text != null:
		var environment_row: Dictionary = repo.call("get_environment_profile", _selected_environment_profile_id)
		if not environment_row.is_empty():
			_environment_profile_detail_text.text = _build_environment_profile_detail_text(environment_row)
	elif _environment_profile_detail_text != null:
		_environment_profile_detail_text.text = "Select an environment profile from the left tree or create a new one."


func _refresh_biome_reference_options(repo: RefCounted) -> void:
	if _biome_base_topology_option == null or _biome_base_surface_family_option == null or _biome_base_allowed_slots_list == null or repo == null:
		return
	var environment_rows: Array = repo.call("list_environment_profiles", 256, true)
	var topology_rows: Array = repo.call("list_topology_profiles", 128)
	_biome_base_topology_option.clear()
	_biome_base_topology_option.add_item("Topology Profile")
	_biome_base_topology_option.set_item_metadata(0, "")
	for row_any in topology_rows:
		if row_any is Dictionary:
			var row := row_any as Dictionary
			var item_index := _biome_base_topology_option.item_count
			_biome_base_topology_option.add_item(String(row.get("display_name", row.get("topology_profile_id", ""))))
			_biome_base_topology_option.set_item_metadata(item_index, String(row.get("topology_profile_id", "")))
	var selected_surface_family := ""
	if not _selected_biome_base_id.is_empty():
		var selected_base: Dictionary = repo.call("get_biome_base", _selected_biome_base_id)
		selected_surface_family = String(selected_base.get("dominant_surface_family", ""))
	_biome_base_surface_family_option.clear()
	_biome_base_surface_family_option.add_item("Dominant Surface Family")
	_biome_base_surface_family_option.set_item_metadata(0, "")
	var family_rows: Array = repo.call("list_terrain3d_surface_families", 512, true)
	for row_any in family_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var family_role := String(row.get("family_role", "floor")).strip_edges()
		if family_role != "floor":
			continue
		var item_index := _biome_base_surface_family_option.item_count
		var family_id := String(row.get("terrain3d_surface_family_id", ""))
		var label := "%s | %s [%s/%s]" % [
			family_id,
			String(row.get("display_name", family_id)),
			family_role,
			String(row.get("state_layer", "base")).strip_edges(),
		]
		_biome_base_surface_family_option.add_item(label)
		_biome_base_surface_family_option.set_item_metadata(item_index, family_id)
	_select_option_button_metadata(_biome_base_surface_family_option, selected_surface_family)
	var semantic_rows: Array = repo.call("list_terrain_surface_profiles", 128, true)
	_populate_semantic_surface_check_list(_biome_base_allowed_slots_list, semantic_rows)
	if not _selected_biome_base_id.is_empty():
		var allowed_slots_row: Dictionary = repo.call("get_biome_base", _selected_biome_base_id)
		_set_checked_item_list_metadata(
			_biome_base_allowed_slots_list,
			_csv_array_from_text(_csv_text_from_json_array(String(allowed_slots_row.get("allowed_semantic_slots_json", "[]"))))
		)
	else:
		_set_checked_item_list_metadata(_biome_base_allowed_slots_list, [])
	var base_rows: Array = repo.call("list_biome_bases", 256)
	var extra_environment_ids := PackedStringArray()
	for row_any in base_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		for environment_any in _json_array_values(String(row.get("default_environment_compatibility_json", "[]"))):
			var environment_id := String(environment_any).strip_edges()
			if not environment_id.is_empty():
				extra_environment_ids.append(environment_id)
	_populate_environment_profile_check_list(_biome_base_environment_list, environment_rows, extra_environment_ids)
	if not _selected_biome_base_id.is_empty():
		var selected_base_row: Dictionary = repo.call("get_biome_base", _selected_biome_base_id)
		_set_checked_item_list_metadata(
			_biome_base_environment_list,
			_json_array_values(String(selected_base_row.get("default_environment_compatibility_json", "[]")))
		)
	else:
		_set_checked_item_list_metadata(_biome_base_environment_list, [])
	if _composite_member_base_option != null:
		var previous_base := _option_button_selected_metadata(_composite_member_base_option)
		_composite_member_base_option.clear()
		_composite_member_base_option.add_item("Biome Base")
		_composite_member_base_option.set_item_metadata(0, "")
		for row_any in base_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var item_index := _composite_member_base_option.item_count
			var base_id := String(row.get("biome_base_id", ""))
			var label := "%s | %s" % [base_id, String(row.get("display_name", base_id))]
			_composite_member_base_option.add_item(label)
			_composite_member_base_option.set_item_metadata(item_index, base_id)
		_select_option_button_metadata(_composite_member_base_option, previous_base if not previous_base.is_empty() else _selected_biome_base_id)
	if _composite_member_role_option != null:
		var previous_role := _option_button_selected_metadata(_composite_member_role_option)
		_composite_member_role_option.clear()
		for role in ["dominant", "secondary", "accent", "transition"]:
			var item_index := _composite_member_role_option.item_count
			_composite_member_role_option.add_item(String(role).capitalize())
			_composite_member_role_option.set_item_metadata(item_index, role)
		_select_option_button_metadata(_composite_member_role_option, previous_role if not previous_role.is_empty() else "dominant")
	if _environment_profile_resolver_tags_list != null:
		var known_environment_tags := PackedStringArray(["cold_bias", "humid_bias", "dry_bias", "warm_bias"])
		for row_any in environment_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			for tag_any in _json_array_values(String(row.get("resolver_tags_json", "[]"))):
				var tag_value := String(tag_any).strip_edges().to_lower()
				if not tag_value.is_empty():
					known_environment_tags.append(tag_value)
		known_environment_tags.sort()
		_populate_metadata_check_list(_environment_profile_resolver_tags_list, known_environment_tags)
		if not _selected_environment_profile_id.is_empty():
			var environment_row: Dictionary = repo.call("get_environment_profile", _selected_environment_profile_id)
			_set_checked_item_list_metadata(_environment_profile_resolver_tags_list, _json_array_values(String(environment_row.get("resolver_tags_json", "[]"))))
		else:
			_set_checked_item_list_metadata(_environment_profile_resolver_tags_list, [])
	if _selected_biome_base_id.is_empty():
		_biome_base_topology_option.select(0)


func _save_biome_base_pressed(silent: bool = false) -> void:
	if _database_service == null:
		return
	var biome_base_id := _biome_base_id_input.text.strip_edges() if _biome_base_id_input != null else ""
	var display_name := _biome_base_name_input.text.strip_edges() if _biome_base_name_input != null else ""
	var temperature_band := _option_button_selected_metadata(_biome_base_temperature_option)
	var moisture_band := _option_button_selected_metadata(_biome_base_moisture_option)
	var cover_density := _option_button_selected_metadata(_biome_base_density_option)
	var base_substrate := _option_button_selected_metadata(_biome_base_substrate_option)
	var dominant_surface_family := _option_button_selected_metadata(_biome_base_surface_family_option)
	var allowed_slots: Array = _checked_item_list_metadata(_biome_base_allowed_slots_list)
	var environment_profiles: Array = _checked_item_list_metadata(_biome_base_environment_list)
	var status_text := _option_button_selected_metadata(_biome_base_status_option)
	var notes := _biome_base_notes_input.text.strip_edges() if _biome_base_notes_input != null else ""
	var topology_profile_id := _option_button_selected_metadata(_biome_base_topology_option)
	if biome_base_id.is_empty() or display_name.is_empty():
		if not silent:
			_append_report("Biome base save skipped: id and display name are required.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var success := bool(repo.call(
		"upsert_biome_base",
		biome_base_id,
		display_name,
		dominant_surface_family,
		temperature_band,
		moisture_band,
		cover_density,
		base_substrate,
		allowed_slots,
		topology_profile_id,
		_biome_base_grass_check.button_pressed if _biome_base_grass_check != null else false,
		_biome_base_rocks_check.button_pressed if _biome_base_rocks_check != null else false,
		environment_profiles,
		notes,
		status_text
	))
	if not success:
		if not silent:
			_append_report("Biome base save failed: %s" % String(_database_service.call("get_last_error")))
		return
	_selected_biome_base_id = biome_base_id
	_navigation_selection_kind = "biome_base"
	_navigation_selection_id = biome_base_id
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_biome_panel()
	if not silent:
		_append_report("Saved biome base %s." % biome_base_id)


func _seed_biome_base_core_slots_pressed() -> void:
	if _biome_base_allowed_slots_list != null and _checked_item_list_metadata(_biome_base_allowed_slots_list).is_empty():
		_set_checked_item_list_metadata(_biome_base_allowed_slots_list, ["grass", "dirt", "sand"])


func _clear_biome_base_form() -> void:
	_suppress_persistent_form_writes = true
	_selected_biome_base_id = ""
	if _biome_base_id_input != null:
		_biome_base_id_input.text = ""
	if _biome_base_name_input != null:
		_biome_base_name_input.text = ""
	if _biome_base_temperature_option != null:
		_select_option_button_metadata(_biome_base_temperature_option, "temperate")
	if _biome_base_moisture_option != null:
		_select_option_button_metadata(_biome_base_moisture_option, "neutral")
	if _biome_base_density_option != null:
		_select_option_button_metadata(_biome_base_density_option, "sparse")
	if _biome_base_substrate_option != null:
		_select_option_button_metadata(_biome_base_substrate_option, "grass")
	if _biome_base_surface_family_option != null:
		_biome_base_surface_family_option.select(0)
	if _biome_base_allowed_slots_list != null:
		_set_checked_item_list_metadata(_biome_base_allowed_slots_list, [])
	if _biome_base_environment_list != null:
		_set_checked_item_list_metadata(_biome_base_environment_list, [])
	if _biome_base_status_option != null:
		_select_option_button_metadata(_biome_base_status_option, "draft")
	if _biome_base_topology_option != null:
		_biome_base_topology_option.select(0)
	if _biome_base_grass_check != null:
		_biome_base_grass_check.button_pressed = false
	if _biome_base_rocks_check != null:
		_biome_base_rocks_check.button_pressed = false
	if _biome_base_notes_input != null:
		_biome_base_notes_input.text = ""
	_suppress_persistent_form_writes = false
	_refresh_biome_resource_preview()


func _load_biome_base_into_form(biome_base_id: String) -> void:
	if _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_biome_base", biome_base_id)
	if row.is_empty():
		return
	_suppress_persistent_form_writes = true
	_selected_biome_base_id = biome_base_id
	if _biome_base_id_input != null:
		_biome_base_id_input.text = String(row.get("biome_base_id", ""))
	if _biome_base_name_input != null:
		_biome_base_name_input.text = String(row.get("display_name", ""))
	if _biome_base_temperature_option != null:
		_select_option_button_metadata(_biome_base_temperature_option, String(row.get("temperature_band", "")))
	if _biome_base_moisture_option != null:
		_select_option_button_metadata(_biome_base_moisture_option, String(row.get("moisture_band", "")))
	if _biome_base_density_option != null:
		_select_option_button_metadata(_biome_base_density_option, String(row.get("cover_density", "")))
	if _biome_base_substrate_option != null:
		_select_option_button_metadata(_biome_base_substrate_option, String(row.get("base_substrate", "")))
	if _biome_base_surface_family_option != null:
		_select_option_button_metadata(_biome_base_surface_family_option, String(row.get("dominant_surface_family", "")))
	if _biome_base_allowed_slots_list != null:
		_set_checked_item_list_metadata(_biome_base_allowed_slots_list, _csv_array_from_text(_csv_text_from_json_array(String(row.get("allowed_semantic_slots_json", "[]")))))
	if _biome_base_environment_list != null:
		_set_checked_item_list_metadata(_biome_base_environment_list, _json_array_values(String(row.get("default_environment_compatibility_json", "[]"))))
	if _biome_base_status_option != null:
		_select_option_button_metadata(_biome_base_status_option, String(row.get("status", "draft")))
	if _biome_base_grass_check != null:
		_biome_base_grass_check.button_pressed = bool(row.get("allows_grass_filler", false))
	if _biome_base_rocks_check != null:
		_biome_base_rocks_check.button_pressed = bool(row.get("allows_simple_rocks", false))
	if _biome_base_notes_input != null:
		_biome_base_notes_input.text = String(row.get("notes", ""))
	_select_option_button_metadata(_biome_base_topology_option, String(row.get("default_topology_profile_id", "")))
	if _composite_member_base_option != null:
		_select_option_button_metadata(_composite_member_base_option, biome_base_id)
	_suppress_persistent_form_writes = false
	_refresh_biome_resource_preview()


func _save_composite_biome_pressed(silent: bool = false) -> void:
	if _database_service == null:
		return
	var composite_biome_id := _composite_biome_id_input.text.strip_edges() if _composite_biome_id_input != null else ""
	var display_name := _composite_biome_name_input.text.strip_edges() if _composite_biome_name_input != null else ""
	var blend_policy := _option_button_selected_metadata(_composite_biome_blend_policy_option)
	var environment_branch_policy := _option_button_selected_metadata(_composite_biome_environment_option)
	var status_text := _option_button_selected_metadata(_composite_biome_status_option)
	var notes := _composite_biome_notes_input.text.strip_edges() if _composite_biome_notes_input != null else ""
	if composite_biome_id.is_empty() or display_name.is_empty():
		if not silent:
			_append_report("Composite biome save skipped: id and display name are required.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var success := bool(repo.call(
		"upsert_composite_biome",
		composite_biome_id,
		display_name,
		blend_policy,
		environment_branch_policy,
		{},
		"",
		"",
		"",
		notes,
		status_text,
		""
	))
	if not success:
		if not silent:
			_append_report("Composite biome save failed: %s" % String(_database_service.call("get_last_error")))
		return
	_selected_composite_biome_id = composite_biome_id
	_navigation_selection_kind = "composite_biome"
	_navigation_selection_id = composite_biome_id
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_biome_panel()
	if not silent:
		_append_report("Saved composite biome %s." % composite_biome_id)


func _clear_composite_biome_form() -> void:
	_suppress_persistent_form_writes = true
	_selected_composite_biome_id = ""
	if _composite_biome_id_input != null:
		_composite_biome_id_input.text = ""
	if _composite_biome_name_input != null:
		_composite_biome_name_input.text = ""
	if _composite_biome_blend_policy_option != null:
		_select_option_button_metadata(_composite_biome_blend_policy_option, "terrain3d_paint_weights")
	if _composite_biome_environment_option != null:
		_select_option_button_metadata(_composite_biome_environment_option, "none")
	if _composite_biome_status_option != null:
		_select_option_button_metadata(_composite_biome_status_option, "draft")
	if _composite_biome_notes_input != null:
		_composite_biome_notes_input.text = ""
	if _composite_member_base_option != null:
		_composite_member_base_option.select(0)
	if _composite_member_role_option != null:
		_select_option_button_metadata(_composite_member_role_option, "dominant")
	if _composite_member_weight_input != null:
		_composite_member_weight_input.value = 1.0
	if _composite_member_priority_input != null:
		_composite_member_priority_input.value = 0
	if _composite_member_notes_input != null:
		_composite_member_notes_input.text = ""
	_suppress_persistent_form_writes = false
	_refresh_composite_biome_resource_preview()


func _load_composite_biome_into_form(composite_biome_id: String) -> void:
	if _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_composite_biome", composite_biome_id)
	if row.is_empty():
		return
	_suppress_persistent_form_writes = true
	_selected_composite_biome_id = composite_biome_id
	if _composite_biome_id_input != null:
		_composite_biome_id_input.text = String(row.get("composite_biome_id", ""))
	if _composite_biome_name_input != null:
		_composite_biome_name_input.text = String(row.get("display_name", ""))
	if _composite_biome_blend_policy_option != null:
		_select_option_button_metadata(_composite_biome_blend_policy_option, String(row.get("blend_policy", "terrain3d_paint_weights")))
	if _composite_biome_environment_option != null:
		_select_option_button_metadata(_composite_biome_environment_option, String(row.get("environment_branch_policy", "none")))
	if _composite_biome_status_option != null:
		_select_option_button_metadata(_composite_biome_status_option, String(row.get("status", "draft")))
	if _composite_biome_notes_input != null:
		_composite_biome_notes_input.text = String(row.get("notes", ""))
	_suppress_persistent_form_writes = false
	_refresh_composite_biome_resource_preview()


func _save_environment_profile_pressed(silent: bool = false) -> void:
	if _database_service == null:
		return
	var environment_profile_id := _environment_profile_id_input.text.strip_edges() if _environment_profile_id_input != null else ""
	var display_name := _environment_profile_name_input.text.strip_edges() if _environment_profile_name_input != null else ""
	if environment_profile_id.is_empty() or display_name.is_empty():
		if not silent:
			_append_report("Environment profile save skipped: id and display name are required.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var success := bool(repo.call(
		"upsert_environment_profile",
		environment_profile_id,
		display_name,
		_option_button_selected_metadata(_environment_profile_temperature_option),
		_option_button_selected_metadata(_environment_profile_humidity_option),
		_checked_item_list_metadata(_environment_profile_resolver_tags_list),
		_environment_profile_notes_input.text.strip_edges() if _environment_profile_notes_input != null else "",
		_option_button_selected_metadata(_environment_profile_status_option),
		[]
	))
	if not success:
		if not silent:
			_append_report("Environment profile save failed: %s" % String(_database_service.call("get_last_error")))
		return
	_selected_environment_profile_id = environment_profile_id
	_navigation_selection_kind = "environment_profile"
	_navigation_selection_id = environment_profile_id
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_biome_panel()
	if not silent:
		_append_report("Saved environment profile %s." % environment_profile_id)


func _clear_environment_profile_form() -> void:
	_suppress_persistent_form_writes = true
	_selected_environment_profile_id = ""
	if _environment_profile_id_input != null:
		_environment_profile_id_input.text = ""
	if _environment_profile_name_input != null:
		_environment_profile_name_input.text = ""
	_select_option_button_metadata(_environment_profile_temperature_option, "")
	_select_option_button_metadata(_environment_profile_humidity_option, "")
	_set_checked_item_list_metadata(_environment_profile_resolver_tags_list, [])
	if _environment_profile_status_option != null:
		_select_option_button_metadata(_environment_profile_status_option, "draft")
	if _environment_profile_notes_input != null:
		_environment_profile_notes_input.text = ""
	_suppress_persistent_form_writes = false
	_refresh_environment_profile_resource_preview()


func _load_environment_profile_into_form(environment_profile_id: String) -> void:
	if _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_environment_profile", environment_profile_id)
	if row.is_empty():
		return
	_suppress_persistent_form_writes = true
	_selected_environment_profile_id = environment_profile_id
	if _environment_profile_id_input != null:
		_environment_profile_id_input.text = String(row.get("environment_profile_id", ""))
	if _environment_profile_name_input != null:
		_environment_profile_name_input.text = String(row.get("display_name", ""))
	_select_option_button_metadata(_environment_profile_temperature_option, String(row.get("temperature_band", "")))
	_select_option_button_metadata(_environment_profile_humidity_option, String(row.get("humidity_band", "")))
	_set_checked_item_list_metadata(_environment_profile_resolver_tags_list, _json_array_values(String(row.get("resolver_tags_json", "[]"))))
	if _environment_profile_status_option != null:
		_select_option_button_metadata(_environment_profile_status_option, String(row.get("status", "draft")))
	if _environment_profile_notes_input != null:
		_environment_profile_notes_input.text = String(row.get("notes", ""))
	_suppress_persistent_form_writes = false
	_refresh_environment_profile_resource_preview()


func _next_duplicate_record_id(repo: RefCounted, fetch_method: String, source_id: String) -> String:
	var base_id := "%s_copy" % _stable_id_fragment(source_id)
	for index in range(1, 10000):
		var candidate := "%s_%02d" % [base_id, index]
		var existing: Dictionary = repo.call(fetch_method, candidate) if repo != null else {}
		if existing.is_empty():
			return candidate
	return "%s_%s" % [base_id, str(Time.get_unix_time_from_system()).replace(".", "_")]


func _terrain3d_material_profile_preview_path(repo: RefCounted, terrain3d_material_profile_id: String) -> String:
	if repo == null:
		return ""
	var profile_id := terrain3d_material_profile_id.strip_edges()
	if profile_id.is_empty():
		return ""
	var row: Dictionary = repo.call("get_terrain3d_material_profile", profile_id)
	for key in ["albedo_texture_path", "texture_asset_resource_path", "normal_texture_path"]:
		var path := String(row.get(key, "")).strip_edges()
		if not path.is_empty():
			return path
	return ""


func _surface_family_preview_material_path(repo: RefCounted, terrain3d_surface_family_id: String) -> String:
	if repo == null:
		return ""
	var family_id := terrain3d_surface_family_id.strip_edges()
	if family_id.is_empty():
		return ""
	var variants: Array = repo.call("list_terrain3d_surface_variants", family_id, 64)
	var fallback_material_id := ""
	for row_any in variants:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var material_id := String(row.get("terrain3d_material_profile_id", "")).strip_edges()
		if fallback_material_id.is_empty() and not material_id.is_empty():
			fallback_material_id = material_id
		if bool(row.get("is_default", false)) and not material_id.is_empty():
			return _terrain3d_material_profile_preview_path(repo, material_id)
	return _terrain3d_material_profile_preview_path(repo, fallback_material_id)


func _refresh_biome_resource_preview() -> void:
	if _catalog_preview_text == null or _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var preview_path := _surface_family_preview_material_path(repo, _option_button_selected_metadata(_biome_base_surface_family_option))
	_catalog_preview_text.text = _biome_base_detail_text.text if _biome_base_detail_text != null else "Biome base preview."
	_set_preview_from_resource_path(_catalog_preview_texture, _catalog_preview_status_label, preview_path)


func _refresh_composite_biome_resource_preview() -> void:
	if _catalog_preview_text == null:
		return
	_catalog_preview_text.text = _composite_detail_text.text if _composite_detail_text != null else "Composite biome preview."
	_set_preview_from_resource_path(_catalog_preview_texture, _catalog_preview_status_label, "")


func _refresh_environment_profile_resource_preview() -> void:
	if _catalog_preview_text == null:
		return
	_catalog_preview_text.text = _environment_profile_detail_text.text if _environment_profile_detail_text != null else "Environment profile preview."
	_set_preview_from_resource_path(_catalog_preview_texture, _catalog_preview_status_label, "")


func _refresh_surface_profile_resource_preview() -> void:
	if _catalog_preview_text == null or _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var preview_path := _terrain3d_material_profile_preview_path(repo, _option_button_selected_metadata(_surface_profile_material_option))
	if preview_path.is_empty():
		preview_path = _surface_family_preview_material_path(repo, _option_button_selected_metadata(_surface_profile_surface_family_option))
	_catalog_preview_text.text = _surface_profile_detail_text.text if _surface_profile_detail_text != null else "Semantic surface preview."
	_set_preview_from_resource_path(_catalog_preview_texture, _catalog_preview_status_label, preview_path)


func _refresh_surface_family_resource_preview() -> void:
	if _catalog_preview_text == null or _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var preview_path := _surface_family_preview_material_path(repo, _selected_surface_family_id if not _selected_surface_family_id.is_empty() else _surface_family_id_input.text)
	_catalog_preview_text.text = _surface_family_detail_text.text if _surface_family_detail_text != null else "Surface family preview."
	_set_preview_from_resource_path(_catalog_preview_texture, _catalog_preview_status_label, preview_path)


func _refresh_surface_variant_resource_preview() -> void:
	if _catalog_preview_text == null or _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var preview_path := _terrain3d_material_profile_preview_path(repo, _option_button_selected_metadata(_surface_variant_material_option))
	_catalog_preview_text.text = _surface_variant_detail_text.text if _surface_variant_detail_text != null else "Surface variant preview."
	_set_preview_from_resource_path(_catalog_preview_texture, _catalog_preview_status_label, preview_path)


func _refresh_surface_mapping_resource_preview() -> void:
	if _catalog_preview_text == null or _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var preview_path := _surface_family_preview_material_path(repo, _option_button_selected_metadata(_surface_mapping_family_option))
	_catalog_preview_text.text = _surface_mapping_detail_text.text if _surface_mapping_detail_text != null else "Surface mapping preview."
	_set_preview_from_resource_path(_catalog_preview_texture, _catalog_preview_status_label, preview_path)


func _refresh_terrain_binding_resource_preview(terrain_targets: Array, repo: RefCounted) -> void:
	if _catalog_preview_text == null or repo == null:
		return
	var preview_path := ""
	var target_row := _find_selected_terrain_target_row(terrain_targets)
	var scene_root := _editor_interface.get_edited_scene_root() if _editor_interface != null else null
	var scene_path := String(scene_root.scene_file_path if scene_root != null else "").strip_edges()
	var slot_index := int(_terrain_slot_index_input.value) if _terrain_slot_index_input != null else -1
	if not target_row.is_empty() and not scene_path.is_empty() and slot_index >= 0:
		var binding_row: Dictionary = repo.call("get_surface_slot_binding", scene_path, _selected_terrain_target_path, slot_index)
		if not binding_row.is_empty():
			var surface_row: Dictionary = repo.call("get_surface_profile", String(binding_row.get("surface_profile_id", "")))
			preview_path = _terrain3d_material_profile_preview_path(repo, String(surface_row.get("terrain3d_material_profile_id", "")))
			if preview_path.is_empty():
				preview_path = _surface_family_preview_material_path(repo, String(surface_row.get("terrain3d_surface_family_id", "")))
	if preview_path.is_empty():
		var terrain3d_biome_profile_id := _option_button_selected_metadata(_terrain_biome_profile_option)
		if not terrain3d_biome_profile_id.is_empty() and slot_index >= 0:
			var profile_slots: Array = repo.call("list_terrain3d_biome_profile_slots", terrain3d_biome_profile_id)
			for slot_any in profile_slots:
				if not (slot_any is Dictionary):
					continue
				var slot := slot_any as Dictionary
				if int(slot.get("slot_index", -1)) != slot_index:
					continue
				preview_path = _terrain3d_material_profile_preview_path(repo, String(slot.get("terrain3d_material_profile_id", "")))
				if preview_path.is_empty():
					preview_path = _surface_family_preview_material_path(repo, String(slot.get("terrain3d_surface_family_id", "")))
				break
	_catalog_preview_text.text = _terrain_binding_detail_text.text if _terrain_binding_detail_text != null else "Terrain slot preview."
	_set_preview_from_resource_path(_catalog_preview_texture, _catalog_preview_status_label, preview_path)


func _refresh_surface_detail_resource_preview() -> void:
	if _catalog_preview_text == null:
		return
	var preview_path := _surface_detail_mesh_path_input.text.strip_edges() if _surface_detail_mesh_path_input != null else ""
	if preview_path.is_empty() and _surface_detail_material_path_input != null:
		preview_path = _surface_detail_material_path_input.text.strip_edges()
	_catalog_preview_text.text = _surface_detail_detail_text.text if _surface_detail_detail_text != null else "Surface detail preview."
	_set_preview_from_resource_path(_catalog_preview_texture, _catalog_preview_status_label, preview_path)


func _clone_selected_biome_base_pressed() -> void:
	if _database_service == null:
		return
	var source_id := _selected_biome_base_id.strip_edges()
	if source_id.is_empty():
		_append_report("Biome base clone skipped: select a biome base first.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_biome_base", source_id)
	if row.is_empty():
		_append_report("Biome base clone skipped: source entry was not found.")
		return
	var duplicate_id := _next_duplicate_record_id(repo, "get_biome_base", source_id)
	var result := repo.call(
		"upsert_biome_base",
		duplicate_id,
		"Copy of %s" % String(row.get("display_name", source_id)),
		String(row.get("dominant_surface_family", "")),
		String(row.get("temperature_band", "")),
		String(row.get("moisture_band", "")),
		String(row.get("cover_density", "")),
		String(row.get("base_substrate", "")),
		_json_array_values(String(row.get("allowed_semantic_slots_json", "[]"))),
		String(row.get("default_topology_profile_id", "")),
		bool(row.get("allows_grass_filler", false)),
		bool(row.get("allows_simple_rocks", false)),
		_json_array_values(String(row.get("default_environment_compatibility_json", "[]"))),
		"Cloned from biome base %s." % source_id,
		String(row.get("status", "draft"))
	)
	if not bool(result):
		_append_report("Biome base clone failed: %s" % String(_database_service.call("get_last_error")))
		return
	_selected_biome_base_id = duplicate_id
	_navigation_selection_kind = "biome_base"
	_navigation_selection_id = duplicate_id
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_biome_panel()
	_load_biome_base_into_form(duplicate_id)
	_append_report("Cloned biome base %s -> %s." % [source_id, duplicate_id])


func _clone_selected_composite_biome_pressed() -> void:
	if _database_service == null:
		return
	var source_id := _selected_composite_biome_id.strip_edges()
	if source_id.is_empty():
		_append_report("Composite biome clone skipped: select a composite biome first.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_composite_biome", source_id)
	if row.is_empty():
		_append_report("Composite biome clone skipped: source entry was not found.")
		return
	var duplicate_id := _next_duplicate_record_id(repo, "get_composite_biome", source_id)
	var success := bool(repo.call(
		"upsert_composite_biome",
		duplicate_id,
		"Copy of %s" % String(row.get("display_name", source_id)),
		String(row.get("blend_policy", "terrain3d_paint_weights")),
		String(row.get("environment_branch_policy", "none")),
		{},
		"",
		"",
		"",
		"Cloned from composite biome %s." % source_id,
		String(row.get("status", "draft")),
		""
	))
	if not success:
		_append_report("Composite biome clone failed: %s" % String(_database_service.call("get_last_error")))
		return
	for member_any in repo.call("list_composite_biome_bases", source_id):
		if not (member_any is Dictionary):
			continue
		var member := member_any as Dictionary
		repo.call(
			"upsert_composite_biome_base",
			duplicate_id,
			String(member.get("biome_base_id", "")),
			String(member.get("role", "dominant")),
			float(member.get("weight", 1.0)),
			int(member.get("priority", 0)),
			String(member.get("notes", ""))
		)
	_selected_composite_biome_id = duplicate_id
	_navigation_selection_kind = "composite_biome"
	_navigation_selection_id = duplicate_id
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_biome_panel()
	_load_composite_biome_into_form(duplicate_id)
	_append_report("Cloned composite biome %s -> %s." % [source_id, duplicate_id])


func _clone_selected_environment_profile_pressed() -> void:
	if _database_service == null:
		return
	var source_id := _selected_environment_profile_id.strip_edges()
	if source_id.is_empty():
		_append_report("Environment profile clone skipped: select an environment profile first.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_environment_profile", source_id)
	if row.is_empty():
		_append_report("Environment profile clone skipped: source entry was not found.")
		return
	var duplicate_id := _next_duplicate_record_id(repo, "get_environment_profile", source_id)
	var success := bool(repo.call(
		"upsert_environment_profile",
		duplicate_id,
		"Copy of %s" % String(row.get("display_name", source_id)),
		String(row.get("temperature_band", "")),
		String(row.get("humidity_band", "")),
		_json_array_values(String(row.get("resolver_tags_json", "[]"))),
		"Cloned from environment profile %s." % source_id,
		String(row.get("status", "draft")),
		[]
	))
	if not success:
		_append_report("Environment profile clone failed: %s" % String(_database_service.call("get_last_error")))
		return
	_selected_environment_profile_id = duplicate_id
	_navigation_selection_kind = "environment_profile"
	_navigation_selection_id = duplicate_id
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_biome_panel()
	_load_environment_profile_into_form(duplicate_id)
	_append_report("Cloned environment profile %s -> %s." % [source_id, duplicate_id])


func _use_selected_biome_base_for_member_pressed() -> void:
	if _composite_member_base_option == null:
		return
	if not _selected_biome_base_id.is_empty():
		_select_option_button_metadata(_composite_member_base_option, _selected_biome_base_id)


func _save_composite_member_pressed(silent: bool = false) -> void:
	if _database_service == null:
		return
	var composite_biome_id := _composite_biome_id_input.text.strip_edges() if _composite_biome_id_input != null else ""
	var biome_base_id := _option_button_selected_metadata(_composite_member_base_option)
	var role := _option_button_selected_metadata(_composite_member_role_option)
	var weight := float(_composite_member_weight_input.value) if _composite_member_weight_input != null else 1.0
	var priority := int(_composite_member_priority_input.value) if _composite_member_priority_input != null else 0
	var notes := _composite_member_notes_input.text.strip_edges() if _composite_member_notes_input != null else ""
	if composite_biome_id.is_empty() or biome_base_id.is_empty():
		if not silent:
			_append_report("Composite member save skipped: composite biome and biome base ids are required.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var success := bool(repo.call("upsert_composite_biome_base", composite_biome_id, biome_base_id, role, weight, priority, notes))
	if not success:
		if not silent:
			_append_report("Composite member save failed: %s" % String(_database_service.call("get_last_error")))
		return
	_selected_composite_biome_id = composite_biome_id
	_refresh_catalog_views()
	_refresh_biome_panel()
	if not silent:
		_append_report("Saved composite member %s -> %s [%s]." % [composite_biome_id, biome_base_id, role])


func _remove_composite_member_pressed() -> void:
	if _database_service == null:
		return
	var composite_biome_id := _composite_biome_id_input.text.strip_edges() if _composite_biome_id_input != null else ""
	var biome_base_id := _option_button_selected_metadata(_composite_member_base_option)
	var role := _option_button_selected_metadata(_composite_member_role_option)
	if composite_biome_id.is_empty() or biome_base_id.is_empty():
		_append_report("Composite member remove skipped: composite biome and biome base ids are required.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	if not bool(repo.call("remove_composite_biome_base", composite_biome_id, biome_base_id, role)):
		_append_report("Composite member remove failed: %s" % String(_database_service.call("get_last_error")))
		return
	_refresh_catalog_views()
	_refresh_biome_panel()
	_append_report("Removed composite member %s -> %s [%s]." % [composite_biome_id, biome_base_id, role])


func _refresh_terrain_panel() -> void:
	if _terrain_panel == null:
		return
	var status: Dictionary = _database_service.call("refresh_status") if _database_service != null else {}
	if not bool(status.get("schema_ready", false)):
		if _terrain_target_status_label != null:
			_terrain_target_status_label.text = "Initialize the authoring database before running Terrain3D Biome Setup."
		if _terrain_binding_detail_text != null:
			_terrain_binding_detail_text.text = ""
		if _surface_profile_detail_text != null:
			_surface_profile_detail_text.text = "Initialize the authoring database to edit semantic surfaces."
		return
	_suppress_persistent_form_writes = true
	_ensure_default_terrain_profile_synced(true)
	var repo := BiomeRepositoryScript.new(_database_service)
	var detected_terrain_targets := _collect_current_scene_terrain_targets()
	var terrain_targets := _collect_linked_terrain_targets(repo, detected_terrain_targets)
	_refresh_terrain_target_options(terrain_targets)
	_refresh_terrain3d_biome_profile_options(repo)
	_refresh_terrain_surface_profile_options(repo)
	_refresh_surface_profile_reference_options(repo)
	_refresh_surface_family_reference_options(repo)
	_refresh_surface_variant_reference_options(repo)
	_refresh_surface_mapping_reference_options(repo)
	_refresh_surface_detail_reference_options(repo)
	if _navigation_selection_kind == "terrain_surface_profile" and not _navigation_selection_id.is_empty():
		_selected_surface_profile_id = _navigation_selection_id
		_select_terrain_tab("Semantic Surfaces")
		_load_surface_profile_into_form(_navigation_selection_id, false)
	elif _navigation_selection_kind == "terrain_surface_family" and not _navigation_selection_id.is_empty():
		_selected_surface_family_id = _navigation_selection_id
		_select_terrain_tab("Surface Families")
		_load_surface_family_into_form(_navigation_selection_id)
	elif _navigation_selection_kind == "terrain_surface_variant" and not _navigation_selection_id.is_empty():
		_selected_surface_variant_id = _navigation_selection_id
		_select_terrain_tab("Surface Variants")
		_load_surface_variant_into_form(_navigation_selection_id)
	elif _navigation_selection_kind == "biome_surface_family_mapping" and not _navigation_selection_id.is_empty():
		_selected_surface_mapping_id = _navigation_selection_id
		_select_terrain_tab("Surface Mappings")
		_load_surface_mapping_into_form(_navigation_selection_id)
	elif _navigation_selection_kind == "terrain_surface_detail_profile" and not _navigation_selection_id.is_empty():
		_selected_surface_detail_profile_id = _navigation_selection_id
		_select_terrain_tab("Surface Details")
		_load_surface_detail_profile_into_form(_navigation_selection_id)
	elif _navigation_selection_kind == "terrain_target" and not _navigation_selection_id.is_empty():
		_select_terrain_tab("Linked Targets")
	else:
		_select_terrain_tab("Linked Targets")
	_refresh_terrain_slot_list(terrain_targets, repo)
	if _terrain_target_status_label != null:
		var snapshot := _context.call("as_dictionary") if _context != null and _context.has_method("as_dictionary") else {}
		_terrain_target_status_label.text = "Active scene: %s | Linked terrains: %d | Unlinked detected terrains: %d | Default slot layout: grass/dirt/sand x barren/sparse/dense, then wetland/rock/snow x barren/sparse/dense | Authoring contract: floors grass/dirt/sand, wetness/color stay in Terrain3D paint channels, overlays/masks carry wetland/rock/snow detail." % [
			String(snapshot.get("active_scene_path", "")),
			terrain_targets.size(),
			_count_unlinked_detected_terrain_targets(detected_terrain_targets, terrain_targets),
		]
	if _terrain_binding_detail_text != null:
		_terrain_binding_detail_text.text = _build_terrain_binding_detail_text(terrain_targets, repo)
	_refresh_terrain_binding_resource_preview(terrain_targets, repo)
	_refresh_surface_profile_detail(repo)
	_suppress_persistent_form_writes = false


func _refresh_terrain_target_options(terrain_targets: Array) -> void:
	if _terrain_target_option == null:
		return
	_terrain_target_option.clear()
	for target_any in terrain_targets:
		if target_any is Dictionary:
			var target := target_any as Dictionary
			var item_index := _terrain_target_option.item_count
			var label := "%s | %d slot(s)" % [String(target.get("display_name", "")), int(target.get("slot_count", 0))]
			if not bool(target.get("is_present_in_scene", true)):
				label += " [missing in scene]"
			_terrain_target_option.add_item(label)
			_terrain_target_option.set_item_metadata(item_index, String(target.get("terrain_path", "")))
	if _terrain_target_option.item_count == 0:
		_selected_terrain_target_path = ""
		return
	var found_existing := false
	for target_any in terrain_targets:
		if target_any is Dictionary and String((target_any as Dictionary).get("terrain_path", "")) == _selected_terrain_target_path:
			found_existing = true
			break
	if _selected_terrain_target_path.is_empty() or not found_existing:
		var first_target: Dictionary = terrain_targets[0] as Dictionary
		_selected_terrain_target_path = String(first_target.get("terrain_path", ""))
	_select_option_button_metadata(_terrain_target_option, _selected_terrain_target_path)


func _ensure_default_terrain_profile_synced(force_refresh: bool = false) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable."}
	if _default_terrain_profile_synced and not force_refresh:
		return {"ok": true, "cached": true}
	var sync_report: Dictionary = TerrainBiomeLinkBridgeScript.new().call("sync_default_biome_profile", _database_service)
	if bool(sync_report.get("ok", false)):
		_default_terrain_profile_synced = true
	else:
		_default_terrain_profile_synced = false
	return sync_report


func _refresh_terrain3d_biome_profile_options(repo: RefCounted) -> void:
	if _terrain_biome_profile_option == null:
		return
	_terrain_biome_profile_option.clear()
	_terrain_biome_profile_option.add_item("Biome Surface Set")
	_terrain_biome_profile_option.set_item_metadata(0, "")
	if repo == null:
		return
	var rows: Array = repo.call("list_terrain3d_biome_profiles", 128)
	var default_profile_id := ""
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var item_index := _terrain_biome_profile_option.item_count
		var profile_id := String(row.get("terrain3d_biome_profile_id", ""))
		var label := String(row.get("display_name", profile_id))
		if bool(row.get("is_default", false)):
			label += " [default]"
			default_profile_id = profile_id
		_terrain_biome_profile_option.add_item(label)
		_terrain_biome_profile_option.set_item_metadata(item_index, profile_id)
	if _terrain_biome_profile_option.item_count <= 1:
		_terrain_biome_profile_option.select(0)
	elif not default_profile_id.is_empty():
		_select_option_button_metadata(_terrain_biome_profile_option, default_profile_id)
	else:
		_terrain_biome_profile_option.select(1)
	_sync_surface_set_inputs_from_selected_option()


func _refresh_terrain_surface_profile_options(repo: RefCounted) -> void:
	if _terrain_surface_profile_option == null or repo == null:
		return
	var rows: Array = repo.call("list_terrain_surface_profiles", 64, true)
	_terrain_surface_profile_option.clear()
	_terrain_surface_profile_option.add_item("Semantic Surface")
	_terrain_surface_profile_option.set_item_metadata(0, "")
	for row_any in rows:
		if row_any is Dictionary:
			var row := row_any as Dictionary
			var item_index := _terrain_surface_profile_option.item_count
			var label := "%s | %s" % [String(row.get("semantic_slot_key", "")), String(row.get("display_name", ""))]
			if not bool(row.get("is_active", true)):
				label += " [reserved]"
			_terrain_surface_profile_option.add_item(label)
			_terrain_surface_profile_option.set_item_metadata(item_index, String(row.get("surface_profile_id", "")))
	if _navigation_selection_kind == "terrain_surface_profile" and not _navigation_selection_id.is_empty():
		_select_option_button_metadata(_terrain_surface_profile_option, _navigation_selection_id)
	else:
		_terrain_surface_profile_option.select(0)
	_terrain_surface_profile_option.disabled = false


func _refresh_surface_profile_reference_options(repo: RefCounted) -> void:
	if repo == null:
		return
	var selected_row: Dictionary = repo.call("get_surface_profile", _selected_surface_profile_id) if not _selected_surface_profile_id.is_empty() else {}
	if _surface_profile_topology_option != null:
		var topology_profile_id := String(selected_row.get("default_topology_profile_id", ""))
		var topology_rows: Array = repo.call("list_topology_profiles", 128)
		_surface_profile_topology_option.clear()
		_surface_profile_topology_option.add_item("Topology Profile")
		_surface_profile_topology_option.set_item_metadata(0, "")
		for row_any in topology_rows:
			if row_any is Dictionary:
				var row := row_any as Dictionary
				var item_index := _surface_profile_topology_option.item_count
				_surface_profile_topology_option.add_item(String(row.get("display_name", row.get("topology_profile_id", ""))))
				_surface_profile_topology_option.set_item_metadata(item_index, String(row.get("topology_profile_id", "")))
		_select_option_button_metadata(_surface_profile_topology_option, topology_profile_id)
	if _surface_profile_category_option != null:
		var selected_category := String(selected_row.get("surface_category", "")).strip_edges().to_lower()
		var categories := {
			"floor": true,
			"transition": true,
			"shore": true,
			"path": true,
			"special": true,
			"sterile": true,
		}
		var profile_rows: Array = repo.call("list_terrain_surface_profiles", 256, true)
		for row_any in profile_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var category := String(row.get("surface_category", "")).strip_edges().to_lower()
			if not category.is_empty():
				categories[category] = true
		_surface_profile_category_option.clear()
		_surface_profile_category_option.add_item("Surface Category")
		_surface_profile_category_option.set_item_metadata(0, "")
		var category_values := PackedStringArray(categories.keys())
		category_values.sort()
		for category in category_values:
			var item_index := _surface_profile_category_option.item_count
			_surface_profile_category_option.add_item(String(category).replace("_", " ").capitalize())
			_surface_profile_category_option.set_item_metadata(item_index, category)
		_select_option_button_metadata(_surface_profile_category_option, selected_category)
	if _surface_profile_material_option != null:
		var material_profile_id := String(selected_row.get("terrain3d_material_profile_id", ""))
		var material_rows: Array = repo.call("list_terrain3d_material_profiles", 256, "")
		_surface_profile_material_option.clear()
		_surface_profile_material_option.add_item("Terrain3D Material Profile")
		_surface_profile_material_option.set_item_metadata(0, "")
		for row_any in material_rows:
			if row_any is Dictionary:
				var row := row_any as Dictionary
				var item_index := _surface_profile_material_option.item_count
				var albedo_path := String(row.get("albedo_texture_path", "")).strip_edges()
				var label := String(row.get("display_name", row.get("terrain3d_material_profile_id", "")))
				if not albedo_path.is_empty():
					label = "%s | %s" % [label, albedo_path.get_file()]
				_surface_profile_material_option.add_item(label)
				_surface_profile_material_option.set_item_metadata(item_index, String(row.get("terrain3d_material_profile_id", "")))
		_select_option_button_metadata(_surface_profile_material_option, material_profile_id)
	if _surface_profile_surface_family_option != null:
		var surface_family_id := String(selected_row.get("terrain3d_surface_family_id", ""))
		var family_rows: Array = repo.call("list_terrain3d_surface_families", 512, true)
		_surface_profile_surface_family_option.clear()
		_surface_profile_surface_family_option.add_item("Terrain3D Surface Family")
		_surface_profile_surface_family_option.set_item_metadata(0, "")
		for row_any in family_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var item_index := _surface_profile_surface_family_option.item_count
			var family_id := String(row.get("terrain3d_surface_family_id", ""))
			var label := "%s | %s [%s/%s]" % [
				family_id,
				String(row.get("display_name", family_id)),
				String(row.get("family_role", "floor")).strip_edges(),
				String(row.get("state_layer", "base")).strip_edges(),
			]
			_surface_profile_surface_family_option.add_item(label)
			_surface_profile_surface_family_option.set_item_metadata(item_index, family_id)
		_select_option_button_metadata(_surface_profile_surface_family_option, surface_family_id)


func _refresh_surface_family_reference_options(repo: RefCounted) -> void:
	if _surface_family_semantic_option == null:
		return
	var previous := _option_button_selected_metadata(_surface_family_semantic_option)
	var previous_logical_family := _option_button_selected_metadata(_surface_family_logical_family_option)
	var previous_overlay_slot := _option_button_selected_metadata(_surface_family_overlay_slot_option)
	var seen := {}
	_surface_family_semantic_option.clear()
	_surface_family_semantic_option.add_item("Semantic Surface")
	_surface_family_semantic_option.set_item_metadata(0, "")
	if repo != null:
		var surface_rows: Array = repo.call("list_terrain_surface_profiles", 128, true)
		for row_any in surface_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var semantic_key := String(row.get("semantic_slot_key", "")).strip_edges()
			if semantic_key.is_empty() or seen.has(semantic_key):
				continue
			seen[semantic_key] = true
			var label := "%s | %s" % [semantic_key, String(row.get("display_name", semantic_key))]
			var index := _surface_family_semantic_option.item_count
			_surface_family_semantic_option.add_item(label)
			_surface_family_semantic_option.set_item_metadata(index, semantic_key)
	var fallback_order := ["grass", "dirt", "sand", "rock", "snow", "special"]
	for semantic_key in fallback_order:
		if seen.has(semantic_key):
			continue
		var index := _surface_family_semantic_option.item_count
		_surface_family_semantic_option.add_item(String(semantic_key).capitalize())
		_surface_family_semantic_option.set_item_metadata(index, semantic_key)
	if not previous.is_empty():
		_select_option_button_metadata(_surface_family_semantic_option, previous)
	if _surface_family_overlay_slot_option != null:
		_surface_family_overlay_slot_option.clear()
		_surface_family_overlay_slot_option.add_item("Overlay Slot Ref")
		_surface_family_overlay_slot_option.set_item_metadata(0, "")
		var overlay_values := PackedStringArray(seen.keys())
		overlay_values.sort()
		for semantic_key in overlay_values:
			var index := _surface_family_overlay_slot_option.item_count
			_surface_family_overlay_slot_option.add_item(String(semantic_key).replace("_", " ").capitalize())
			_surface_family_overlay_slot_option.set_item_metadata(index, semantic_key)
		if not previous_overlay_slot.is_empty():
			_select_option_button_metadata(_surface_family_overlay_slot_option, previous_overlay_slot)
	if _surface_family_logical_family_option != null:
		var logical_families := {}
		if repo != null:
			var family_rows: Array = repo.call("list_terrain3d_surface_families", 512, true)
			for row_any in family_rows:
				if not (row_any is Dictionary):
					continue
				var row := row_any as Dictionary
				var logical_family := String(row.get("logical_family", "")).strip_edges()
				if not logical_family.is_empty():
					logical_families[logical_family] = true
			var biome_rows: Array = repo.call("list_biomes", 256)
			for row_any in biome_rows:
				if not (row_any is Dictionary):
					continue
				var row := row_any as Dictionary
				var logical_family := String(row.get("logical_family", "")).strip_edges()
				if not logical_family.is_empty():
					logical_families[logical_family] = true
		_surface_family_logical_family_option.clear()
		_surface_family_logical_family_option.add_item("Logical Family")
		_surface_family_logical_family_option.set_item_metadata(0, "")
		var logical_values := PackedStringArray(logical_families.keys())
		logical_values.sort()
		for logical_family in logical_values:
			var index := _surface_family_logical_family_option.item_count
			_surface_family_logical_family_option.add_item(String(logical_family).replace("_", " ").capitalize())
			_surface_family_logical_family_option.set_item_metadata(index, logical_family)
		if not previous_logical_family.is_empty():
			_select_option_button_metadata(_surface_family_logical_family_option, previous_logical_family)


func _refresh_surface_variant_reference_options(repo: RefCounted) -> void:
	if repo == null:
		return
	if _surface_variant_family_option != null:
		var selected_family := _option_button_selected_metadata(_surface_variant_family_option)
		_surface_variant_family_option.clear()
		_surface_variant_family_option.add_item("Surface Family")
		_surface_variant_family_option.set_item_metadata(0, "")
		var family_rows: Array = repo.call("list_terrain3d_surface_families", 512, true)
		for row_any in family_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var index := _surface_variant_family_option.item_count
			var family_id := String(row.get("terrain3d_surface_family_id", ""))
			var label := "%s | %s" % [family_id, String(row.get("display_name", family_id))]
			_surface_variant_family_option.add_item(label)
			_surface_variant_family_option.set_item_metadata(index, family_id)
		_select_option_button_metadata(_surface_variant_family_option, selected_family)
	if _surface_variant_material_option != null:
		var selected_material := _option_button_selected_metadata(_surface_variant_material_option)
		_surface_variant_material_option.clear()
		_surface_variant_material_option.add_item("Terrain3D Material Profile")
		_surface_variant_material_option.set_item_metadata(0, "")
		var material_rows: Array = repo.call("list_terrain3d_material_profiles", 512, "")
		for row_any in material_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var index := _surface_variant_material_option.item_count
			var material_id := String(row.get("terrain3d_material_profile_id", ""))
			var label := String(row.get("display_name", material_id))
			var albedo_path := String(row.get("albedo_texture_path", "")).strip_edges()
			if not albedo_path.is_empty():
				label = "%s | %s" % [label, albedo_path.get_file()]
			_surface_variant_material_option.add_item(label)
			_surface_variant_material_option.set_item_metadata(index, material_id)
		_select_option_button_metadata(_surface_variant_material_option, selected_material)
	if _surface_variant_tags_list != null:
		var selected_tags: Array = []
		if not _selected_surface_variant_id.is_empty():
			var selected_variant_row: Dictionary = repo.call("get_terrain3d_surface_variant", _selected_surface_variant_id)
			selected_tags = _json_array_values(String(selected_variant_row.get("variant_tags_json", "[]")))
		var tags := {
			"flat": true,
			"medium_slope": true,
			"steep": true,
			"shore": true,
			"wetland": true,
			"underwater": true,
			"warm_bias": true,
			"cold_bias": true,
			"humid_bias": true,
			"dry_bias": true,
		}
		var variant_rows: Array = repo.call("list_terrain3d_surface_variants", "", 512)
		for row_any in variant_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			for tag_any in _json_array_values(row.get("variant_tags_json", "[]")):
				var tag := String(tag_any).strip_edges().to_lower()
				if not tag.is_empty():
					tags[tag] = true
		var family_rows: Array = repo.call("list_terrain3d_surface_families", 512, true)
		for row_any in family_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			for value in [
				String(row.get("terrain3d_surface_family_id", "")),
				String(row.get("semantic_slot_key", "")),
				String(row.get("temperature_band", "")),
				String(row.get("logical_family", "")),
			]:
				var tag_text: String = value.strip_edges().to_lower()
				if not tag_text.is_empty():
					tags[tag_text] = true
		var biome_rows: Array = repo.call("list_biomes", 256)
		for row_any in biome_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			for value in [
				String(row.get("biome_id", "")),
				String(row.get("temperature_band", "")),
				String(row.get("logical_family", "")),
			]:
				var tag_text: String = value.strip_edges().to_lower()
				if not tag_text.is_empty():
					tags[tag_text] = true
			for tag_any in _json_array_values(row.get("tags_json", "[]")):
				var tag := String(tag_any).strip_edges().to_lower()
				if not tag.is_empty():
					tags[tag] = true
		_populate_metadata_check_list(_surface_variant_tags_list, PackedStringArray(tags.keys()))
		_set_checked_item_list_metadata(_surface_variant_tags_list, selected_tags)


func _refresh_surface_mapping_reference_options(repo: RefCounted) -> void:
	if repo == null:
		return
	if _surface_mapping_semantic_option != null:
		_populate_semantic_surface_option(_surface_mapping_semantic_option, repo.call("list_terrain_surface_profiles", 128, true))
	if _surface_mapping_family_option != null:
		var selected_family := _option_button_selected_metadata(_surface_mapping_family_option)
		var selected_semantic := _option_button_selected_metadata(_surface_mapping_semantic_option)
		var selected_role := _option_button_selected_metadata(_surface_mapping_role_option)
		var selected_state := _option_button_selected_metadata(_surface_mapping_state_option)
		_surface_mapping_family_option.clear()
		_surface_mapping_family_option.add_item("Surface Family")
		_surface_mapping_family_option.set_item_metadata(0, "")
		var family_rows: Array = repo.call("list_terrain3d_surface_families", 512, true)
		for row_any in family_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var family_semantic := String(row.get("semantic_slot_key", "")).strip_edges()
			var family_role := String(row.get("family_role", "floor")).strip_edges()
			var state_layer := String(row.get("state_layer", "base")).strip_edges()
			if not selected_semantic.is_empty() and family_semantic != selected_semantic:
				continue
			if not selected_role.is_empty() and family_role != selected_role:
				continue
			if not selected_state.is_empty() and state_layer != selected_state:
				continue
			var index := _surface_mapping_family_option.item_count
			var family_id := String(row.get("terrain3d_surface_family_id", ""))
			_surface_mapping_family_option.add_item("%s | %s [%s/%s]" % [
				family_id,
				String(row.get("display_name", family_id)),
				family_role,
				state_layer,
			])
			_surface_mapping_family_option.set_item_metadata(index, family_id)
		_select_option_button_metadata(_surface_mapping_family_option, selected_family)
	if _surface_mapping_composite_option != null:
		var selected_composite := _option_button_selected_metadata(_surface_mapping_composite_option)
		_surface_mapping_composite_option.clear()
		_surface_mapping_composite_option.add_item("Composite Biome")
		_surface_mapping_composite_option.set_item_metadata(0, "")
		var composite_rows: Array = repo.call("list_composite_biomes", 256)
		for row_any in composite_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var index := _surface_mapping_composite_option.item_count
			var composite_id := String(row.get("composite_biome_id", ""))
			_surface_mapping_composite_option.add_item("%s | %s" % [composite_id, String(row.get("display_name", composite_id))])
			_surface_mapping_composite_option.set_item_metadata(index, composite_id)
		_select_option_button_metadata(_surface_mapping_composite_option, selected_composite)
	if _surface_mapping_biome_base_option != null:
		var selected_base := _option_button_selected_metadata(_surface_mapping_biome_base_option)
		_surface_mapping_biome_base_option.clear()
		_surface_mapping_biome_base_option.add_item("Biome Base")
		_surface_mapping_biome_base_option.set_item_metadata(0, "")
		var base_rows: Array = repo.call("list_biome_bases", 256)
		for row_any in base_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var index := _surface_mapping_biome_base_option.item_count
			var base_id := String(row.get("biome_base_id", ""))
			_surface_mapping_biome_base_option.add_item("%s | %s" % [base_id, String(row.get("display_name", base_id))])
			_surface_mapping_biome_base_option.set_item_metadata(index, base_id)
		_select_option_button_metadata(_surface_mapping_biome_base_option, selected_base)


func _surface_mapping_filter_changed(_index: int) -> void:
	if _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	_refresh_surface_mapping_reference_options(repo)
	_refresh_surface_mapping_resource_preview()


func _refresh_surface_detail_reference_options(repo: RefCounted) -> void:
	if repo == null:
		return
	if _surface_detail_semantic_option != null:
		_populate_semantic_surface_option(_surface_detail_semantic_option, repo.call("list_terrain_surface_profiles", 128, true))
	if _surface_detail_family_option != null:
		var selected_family := _option_button_selected_metadata(_surface_detail_family_option)
		var selected_semantic := _option_button_selected_metadata(_surface_detail_semantic_option)
		var selected_state := _option_button_selected_metadata(_surface_detail_state_option)
		_surface_detail_family_option.clear()
		_surface_detail_family_option.add_item("Surface Family")
		_surface_detail_family_option.set_item_metadata(0, "")
		var family_rows: Array = repo.call("list_terrain3d_surface_families", 512, true)
		for row_any in family_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var family_semantic := String(row.get("semantic_slot_key", "")).strip_edges()
			var family_state := String(row.get("state_layer", "base")).strip_edges()
			if not selected_semantic.is_empty() and family_semantic != selected_semantic:
				continue
			if not selected_state.is_empty() and family_state != selected_state:
				continue
			var family_id := String(row.get("terrain3d_surface_family_id", ""))
			var index := _surface_detail_family_option.item_count
			_surface_detail_family_option.add_item("%s | %s [%s/%s]" % [
				family_id,
				String(row.get("display_name", family_id)),
				String(row.get("family_role", "floor")).strip_edges(),
				family_state,
			])
			_surface_detail_family_option.set_item_metadata(index, family_id)
		_select_option_button_metadata(_surface_detail_family_option, selected_family)


func _surface_detail_filter_changed(_index: int) -> void:
	if _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	_refresh_surface_detail_reference_options(repo)
	_refresh_surface_detail_resource_preview()


func _refresh_surface_profile_detail(repo: RefCounted) -> void:
	if _surface_profile_detail_text == null:
		return
	if repo == null:
		_surface_profile_detail_text.text = ""
		return
	if _selected_surface_profile_id.is_empty():
		_surface_profile_detail_text.text = "Select a semantic surface from the left tree or create a new one."
		return
	var row: Dictionary = repo.call("get_surface_profile", _selected_surface_profile_id)
	if row.is_empty():
		_surface_profile_detail_text.text = "Semantic surface not found: %s" % _selected_surface_profile_id
		return
	_surface_profile_detail_text.text = _build_surface_profile_detail_text(row)


func _refresh_terrain_slot_list(terrain_targets: Array, repo: RefCounted) -> void:
	if _terrain_slot_list == null:
		return
	_terrain_slot_list.clear()
	var scene_root := _editor_interface.get_edited_scene_root() if _editor_interface != null else null
	var scene_path := String(scene_root.scene_file_path if scene_root != null else "").strip_edges()
	var target_row := _find_selected_terrain_target_row(terrain_targets)
	if target_row.is_empty():
		return
	var surface_rows: Array = repo.call("list_terrain_surface_profiles", 64, true)
	var surface_lookup := _build_surface_profile_lookup(surface_rows)
	var slot_rows_any: Variant = target_row.get("slot_rows", [])
	if not (slot_rows_any is Array):
		return
	var slot_rows := slot_rows_any as Array
	for slot_row_any in slot_rows:
		if not (slot_row_any is Dictionary):
			continue
		var slot_row := slot_row_any as Dictionary
		var slot_index := int(slot_row.get("slot_index", -1))
		var binding_row: Dictionary = repo.call("get_surface_slot_binding", scene_path, _selected_terrain_target_path, slot_index) if not scene_path.is_empty() else {}
		var item_text := "slot %d | %s" % [slot_index, String(slot_row.get("slot_label", ""))]
		if not binding_row.is_empty():
			var profile_id := String(binding_row.get("surface_profile_id", ""))
			var profile := surface_lookup.get(profile_id, {})
			item_text += " -> %s" % String((profile as Dictionary).get("semantic_slot_key", profile_id))
			var family_id := String((profile as Dictionary).get("terrain3d_surface_family_id", "")).strip_edges()
			if not family_id.is_empty():
				item_text += " [%s]" % family_id
		var item_index := _terrain_slot_list.item_count
		_terrain_slot_list.add_item(item_text)
		_terrain_slot_list.set_item_metadata(item_index, slot_index)
	var desired_slot := int(_terrain_slot_index_input.value) if _terrain_slot_index_input != null else -1
	if desired_slot >= 0:
		_select_terrain_slot_in_list(desired_slot)
	_load_current_terrain_slot_binding_into_controls(repo)


func _terrain_target_selected(index: int) -> void:
	if _terrain_target_option == null or index < 0 or index >= _terrain_target_option.item_count:
		return
	_selected_terrain_target_path = String(_terrain_target_option.get_item_metadata(index))
	_navigation_selection_kind = "terrain_target"
	_navigation_selection_id = _selected_terrain_target_path
	_refresh_terrain_panel()


func _terrain_surface_set_selected(_index: int) -> void:
	_sync_surface_set_inputs_from_selected_option()


func _persist_active_terrain_slot_binding_form() -> void:
	if _suppress_persistent_form_writes or _database_service == null:
		return
	if _active_module != "Terrain" or _terrain_tabs == null:
		return
	if _terrain_tabs.current_tab < 0 or _terrain_tabs.current_tab >= _terrain_tabs.get_tab_count():
		return
	if _terrain_tabs.get_tab_title(_terrain_tabs.current_tab) != "Linked Targets":
		return
	if _terrain_surface_profile_option == null or _terrain_surface_profile_option.disabled:
		return
	var surface_profile_id := _option_button_selected_metadata(_terrain_surface_profile_option)
	if surface_profile_id.is_empty():
		_clear_terrain_slot_binding_pressed(true)
		return
	_save_terrain_slot_binding_pressed(true)


func _terrain_slot_list_selected(index: int) -> void:
	if _terrain_slot_list == null or index < 0 or index >= _terrain_slot_list.item_count or _terrain_slot_index_input == null:
		return
	var slot_index := int(_terrain_slot_list.get_item_metadata(index))
	_terrain_slot_index_input.value = slot_index
	var repo := BiomeRepositoryScript.new(_database_service)
	_load_current_terrain_slot_binding_into_controls(repo)


func _terrain_slot_index_changed(value: float) -> void:
	if _terrain_slot_list != null:
		_select_terrain_slot_in_list(int(value))
	if _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	_load_current_terrain_slot_binding_into_controls(repo)


func _use_primary_terrain_target_pressed() -> void:
	var snapshot := _context.call("as_dictionary") if _context != null and _context.has_method("as_dictionary") else {}
	var primary_target := String(snapshot.get("primary_terrain_target_path", "")).strip_edges()
	if primary_target.is_empty():
		return
	if _terrain_target_option == null:
		return
	var has_primary_link := false
	for index in range(_terrain_target_option.item_count):
		if String(_terrain_target_option.get_item_metadata(index)) == primary_target:
			has_primary_link = true
			break
	if not has_primary_link:
		_append_report("Primary Terrain3D is not linked for biome authoring yet. Use Terrain3D Biome Setup to link it and seed the static semantic surface order.")
		return
	_selected_terrain_target_path = primary_target
	_navigation_selection_kind = "terrain_target"
	_navigation_selection_id = primary_target
	_select_option_button_metadata(_terrain_target_option, primary_target)
	_sync_navigation_tree_selection()
	_refresh_terrain_panel()


func _save_terrain_slot_binding_pressed(silent: bool = false) -> void:
	if _database_service == null or _editor_interface == null:
		return
	var scene_root := _editor_interface.get_edited_scene_root()
	var scene_path := String(scene_root.scene_file_path if scene_root != null else "").strip_edges()
	if scene_path.is_empty():
		if not silent:
			_append_report("Terrain binding save skipped: open a saved scene first.")
		return
	var terrain_path := _selected_terrain_target_path.strip_edges()
	if terrain_path.is_empty():
		if not silent:
			_append_report("Terrain binding save skipped: select a Terrain3D target first.")
		return
	var surface_profile_id := _option_button_selected_metadata(_terrain_surface_profile_option)
	if surface_profile_id.is_empty():
		if not silent:
			_append_report("Terrain binding save skipped: select a semantic surface profile.")
		return
	var slot_index := int(_terrain_slot_index_input.value) if _terrain_slot_index_input != null else -1
	if slot_index < 0:
		if not silent:
			_append_report("Terrain binding save skipped: slot index must be non-negative.")
		return
	var notes := _terrain_binding_notes_input.text.strip_edges() if _terrain_binding_notes_input != null else ""
	var repo := BiomeRepositoryScript.new(_database_service)
	var result: Dictionary = repo.call("upsert_surface_slot_binding", scene_path, terrain_path, slot_index, surface_profile_id, notes)
	if not bool(result.get("ok", false)):
		if not silent:
			_append_report("Terrain binding save failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_navigation_selection_kind = "terrain_target"
	_navigation_selection_id = terrain_path
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_terrain_panel()
	if not silent:
		_append_report("Bound %s slot %d to semantic surface %s." % [terrain_path, slot_index, surface_profile_id])


func _clear_terrain_slot_binding_pressed(silent: bool = false) -> void:
	if _database_service == null or _editor_interface == null:
		return
	var scene_root := _editor_interface.get_edited_scene_root()
	var scene_path := String(scene_root.scene_file_path if scene_root != null else "").strip_edges()
	var terrain_path := _selected_terrain_target_path.strip_edges()
	var slot_index := int(_terrain_slot_index_input.value) if _terrain_slot_index_input != null else -1
	if scene_path.is_empty() or terrain_path.is_empty() or slot_index < 0:
		if not silent:
			_append_report("Terrain binding clear skipped: open a saved scene, select a terrain target, and set a slot index.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	if not bool(repo.call("clear_surface_slot_binding", scene_path, terrain_path, slot_index)):
		if not silent:
			_append_report("Terrain binding clear failed: %s" % String(_database_service.call("get_last_error")))
		return
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_terrain_panel()
	if not silent:
		_append_report("Cleared terrain semantic binding for %s slot %d." % [terrain_path, slot_index])


func _load_current_terrain_slot_binding_into_controls(repo: RefCounted) -> void:
	if repo == null or _terrain_surface_profile_option == null:
		return
	var scene_root := _editor_interface.get_edited_scene_root() if _editor_interface != null else null
	var scene_path := String(scene_root.scene_file_path if scene_root != null else "").strip_edges()
	var terrain_path := _selected_terrain_target_path.strip_edges()
	var slot_index := int(_terrain_slot_index_input.value) if _terrain_slot_index_input != null else -1
	_suppress_persistent_form_writes = true
	var is_binding_editable := not scene_path.is_empty() and not terrain_path.is_empty() and slot_index >= 0
	_terrain_surface_profile_option.disabled = not is_binding_editable
	if _terrain_binding_notes_input != null:
		_terrain_binding_notes_input.editable = is_binding_editable
	if scene_path.is_empty() or terrain_path.is_empty() or slot_index < 0:
		_terrain_surface_profile_option.select(0)
		if _terrain_binding_notes_input != null:
			_terrain_binding_notes_input.text = ""
		_suppress_persistent_form_writes = false
		return
	var binding_row: Dictionary = repo.call("get_surface_slot_binding", scene_path, terrain_path, slot_index)
	if binding_row.is_empty():
		if _navigation_selection_kind == "terrain_surface_profile" and not _navigation_selection_id.is_empty():
			_select_option_button_metadata(_terrain_surface_profile_option, _navigation_selection_id)
		else:
			_terrain_surface_profile_option.select(0)
		if _terrain_binding_notes_input != null:
			_terrain_binding_notes_input.text = ""
		_suppress_persistent_form_writes = false
		return
	_select_option_button_metadata(_terrain_surface_profile_option, String(binding_row.get("surface_profile_id", "")))
	if _terrain_binding_notes_input != null:
		_terrain_binding_notes_input.text = String(binding_row.get("notes", ""))
	_suppress_persistent_form_writes = false


func _use_selected_terrain_slot_material_pressed() -> void:
	if _database_service == null or _editor_interface == null:
		return
	var scene_root := _editor_interface.get_edited_scene_root()
	var scene_path := String(scene_root.scene_file_path if scene_root != null else "").strip_edges()
	var terrain_path := _selected_terrain_target_path.strip_edges()
	var slot_index := int(_terrain_slot_index_input.value) if _terrain_slot_index_input != null else -1
	if scene_root == null or scene_path.is_empty() or terrain_path.is_empty() or slot_index < 0:
		_append_report("Terrain3D material intake skipped: open a saved scene, select a linked terrain target, and select a slot.")
		return
	var terrain_node := scene_root.get_node_or_null(NodePath(terrain_path))
	if terrain_node == null:
		_append_report("Terrain3D material intake skipped: selected terrain target is not present in the open scene.")
		return
	var assets := _get_terrain_assets_object(terrain_node)
	if assets == null or not assets.has_method("get_texture_count") or not assets.has_method("get_texture"):
		_append_report("Terrain3D material intake skipped: selected terrain has no readable Terrain3D assets object.")
		return
	if slot_index >= int(assets.call("get_texture_count")):
		_append_report("Terrain3D material intake skipped: selected slot does not exist on this Terrain3D target.")
		return
	var texture_asset: Variant = assets.call("get_texture", slot_index)
	if texture_asset == null:
		_append_report("Terrain3D material intake skipped: selected Terrain3D slot is empty.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var result: Dictionary = _upsert_terrain3d_material_profile_from_slot(repo, scene_path, terrain_path, slot_index, texture_asset)
	if not bool(result.get("ok", false)):
		_append_report("Terrain3D material intake failed: %s" % String(result.get("error", "Unknown error.")))
		return
	var profile_id := String(result.get("terrain3d_material_profile_id", ""))
	_refresh_surface_profile_reference_options(repo)
	_select_option_button_metadata(_surface_profile_material_option, profile_id)
	_append_report("Added Terrain3D material profile %s from slot %d." % [profile_id, slot_index])


func _capture_terrain_surface_set_as_new_pressed() -> void:
	var profile_id := _terrain_surface_set_id_input.text.strip_edges() if _terrain_surface_set_id_input != null else ""
	var display_name := _terrain_surface_set_name_input.text.strip_edges() if _terrain_surface_set_name_input != null else ""
	if profile_id.is_empty() or display_name.is_empty():
		_append_report("Surface set capture as new skipped: surface set id and display name are required.")
		return
	var result: Dictionary = _capture_terrain3d_surface_set(profile_id, display_name, false)
	if not bool(result.get("ok", false)):
		_append_report("Surface set capture as new failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_select_option_button_metadata(_terrain_biome_profile_option, profile_id)
	_sync_surface_set_inputs_from_selected_option()
	_append_report("Captured new biome surface set %s from selected Terrain3D: %d slot material(s)." % [profile_id, int(result.get("captured_count", 0))])


func _capture_terrain_surface_set_overwrite_pressed() -> void:
	var profile_id := _option_button_selected_metadata(_terrain_biome_profile_option)
	if profile_id.is_empty():
		_append_report("Surface set capture overwrite skipped: select a biome surface set first.")
		return
	var display_name := ""
	if _terrain_biome_profile_option != null and _terrain_biome_profile_option.selected > 0:
		display_name = _terrain_biome_profile_option.get_item_text(_terrain_biome_profile_option.selected).strip_edges()
	if display_name.is_empty() and _terrain_surface_set_name_input != null:
		display_name = _terrain_surface_set_name_input.text.strip_edges()
	if display_name.is_empty() and _database_service != null:
		var repo := BiomeRepositoryScript.new(_database_service)
		var profile_row: Dictionary = repo.call("get_terrain3d_biome_profile", profile_id)
		display_name = String(profile_row.get("display_name", "")).strip_edges()
	if display_name.is_empty():
		_append_report("Surface set capture overwrite skipped: could not resolve a display name for the selected set.")
		return
	var result: Dictionary = _capture_terrain3d_surface_set(profile_id, display_name, false)
	if not bool(result.get("ok", false)):
		_append_report("Surface set capture overwrite failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_select_option_button_metadata(_terrain_biome_profile_option, profile_id)
	_sync_surface_set_inputs_from_selected_option()
	_append_report("Overwrote biome surface set %s from selected Terrain3D: %d slot material(s)." % [profile_id, int(result.get("captured_count", 0))])


func _clone_selected_terrain_surface_set_pressed() -> void:
	if _database_service == null:
		return
	var source_profile_id := _option_button_selected_metadata(_terrain_biome_profile_option)
	var target_profile_id := _terrain_surface_set_id_input.text.strip_edges() if _terrain_surface_set_id_input != null else ""
	var display_name := _terrain_surface_set_name_input.text.strip_edges() if _terrain_surface_set_name_input != null else ""
	if source_profile_id.is_empty() or target_profile_id.is_empty() or display_name.is_empty():
		_append_report("Surface set clone skipped: select a source set and provide a target id/display name.")
		return
	if source_profile_id == target_profile_id:
		_append_report("Surface set clone skipped: target id must differ from the selected source set.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var result: Dictionary = repo.call(
		"clone_terrain3d_biome_profile",
		source_profile_id,
		target_profile_id,
		display_name,
		false,
		"Cloned from biome surface set %s." % source_profile_id
	)
	if not bool(result.get("ok", false)):
		_append_report("Surface set clone failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_terrain_panel()
	_select_option_button_metadata(_terrain_biome_profile_option, target_profile_id)
	_sync_surface_set_inputs_from_selected_option()
	_append_report("Cloned biome surface set %s -> %s (%d slot(s))." % [source_profile_id, target_profile_id, int(result.get("copied_slot_count", 0))])


func _capture_default_terrain3d_profile_pressed() -> void:
	if _database_service == null:
		return
	var result: Dictionary = TerrainBiomeLinkBridgeScript.new().call("sync_default_biome_profile", _database_service)
	if not bool(result.get("ok", false)):
		_append_report("Default biome surface set refresh failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_default_terrain_profile_synced = true
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_terrain_panel()
	_append_report("Refreshed the canonical default Terrain3D baseline from %s: %d material profile(s), %d slot binding(s)." % [
		"res://scenes/biome_test.tscn",
		int(result.get("synced_count", 0)),
		int(result.get("slot_sync_count", 0)),
	])


func _capture_terrain3d_surface_set(profile_id: String, display_name: String, is_default: bool) -> Dictionary:
	if _database_service == null or _editor_interface == null:
		return {"ok": false, "error": "Database service or editor interface unavailable.", "captured_count": 0}
	var scene_root := _editor_interface.get_edited_scene_root()
	var scene_path := String(scene_root.scene_file_path if scene_root != null else "").strip_edges()
	var terrain_path := _selected_terrain_target_path.strip_edges()
	if scene_root == null or scene_path.is_empty() or terrain_path.is_empty():
		return {"ok": false, "error": "Open a saved scene and select a linked Terrain3D target.", "captured_count": 0}
	var terrain_node := scene_root.get_node_or_null(NodePath(terrain_path))
	if terrain_node == null:
		return {"ok": false, "error": "Selected Terrain3D target is not present in the open scene.", "captured_count": 0}
	var assets := _get_terrain_assets_object(terrain_node)
	if assets == null or not assets.has_method("get_texture_count") or not assets.has_method("get_texture"):
		return {"ok": false, "error": "Selected terrain has no readable Terrain3D texture assets.", "captured_count": 0}
	var slot_count := int(assets.call("get_texture_count"))
	if slot_count <= 0:
		return {"ok": false, "error": "Selected terrain has no Terrain3D texture slots.", "captured_count": 0}
	var repo := BiomeRepositoryScript.new(_database_service)
	var terrain_material := _get_terrain_material_object(terrain_node)
	var material_resource_path := _resource_path_from_variant(terrain_material)
	var material_state_json := Terrain3DMaterialProfileCodecScript.new().call("capture_resource_state", terrain_material)
	var profile_result: Dictionary = repo.call(
		"upsert_terrain3d_biome_profile",
		profile_id,
		display_name,
		is_default,
		material_resource_path,
		material_state_json,
		"Captured from %s:%s as a reusable biome surface set." % [scene_path, terrain_path],
		"active"
	)
	if not bool(profile_result.get("ok", false)):
		return {"ok": false, "error": String(profile_result.get("error", "Unknown error.")), "captured_count": 0}
	if not bool(repo.call("clear_terrain3d_biome_profile_slots", profile_id)):
		return {"ok": false, "error": String(_database_service.call("get_last_error")), "captured_count": 0}
	var surface_rows: Array = repo.call("list_terrain_surface_profiles", 128, true)
	var surface_by_id := _build_surface_profile_lookup(surface_rows)
	var slot_bindings: Array = repo.call("list_surface_slot_bindings_for_scene", scene_path, terrain_path)
	var semantic_by_slot := {}
	var surface_id_by_slot := {}
	for binding_any in slot_bindings:
		if not (binding_any is Dictionary):
			continue
		var binding := binding_any as Dictionary
		var surface_id := String(binding.get("surface_profile_id", ""))
		var surface: Dictionary = surface_by_id.get(surface_id, {})
		var slot_index := int(binding.get("slot_index", -1))
		if slot_index < 0:
			continue
		semantic_by_slot[slot_index] = String(surface.get("semantic_slot_key", ""))
		surface_id_by_slot[slot_index] = surface_id
	var captured_count := 0
	for slot_index in range(slot_count):
		var texture_asset: Variant = assets.call("get_texture", slot_index)
		if texture_asset == null:
			continue
		var material_result: Dictionary = _upsert_terrain3d_material_profile_from_slot(repo, scene_path, terrain_path, slot_index, texture_asset)
		if not bool(material_result.get("ok", false)):
			return {"ok": false, "error": "Slot %d: %s" % [slot_index, String(material_result.get("error", "Unknown error."))], "captured_count": captured_count}
		var material_profile_id := String(material_result.get("terrain3d_material_profile_id", ""))
		var semantic_slot_key := String(semantic_by_slot.get(slot_index, ""))
		var terrain3d_surface_family_id := ""
		var surface_id := String(surface_id_by_slot.get(slot_index, ""))
		if not surface_id.is_empty():
			var surface: Dictionary = surface_by_id.get(surface_id, {})
			terrain3d_surface_family_id = String(surface.get("terrain3d_surface_family_id", ""))
		var slot_result: Dictionary = repo.call(
			"upsert_terrain3d_biome_profile_slot",
			profile_id,
			slot_index,
			semantic_slot_key,
			material_profile_id,
			terrain3d_surface_family_id,
			"Captured from %s slot %d." % [terrain_path, slot_index]
		)
		if not bool(slot_result.get("ok", false)):
			return {"ok": false, "error": "Slot %d: %s" % [slot_index, String(slot_result.get("error", "Failed to save surface-set slot."))], "captured_count": captured_count}
		if not surface_id.is_empty():
			var surface: Dictionary = surface_by_id.get(surface_id, {})
			repo.call(
				"upsert_surface_profile",
				surface_id,
				String(surface.get("semantic_slot_key", semantic_slot_key)),
				String(surface.get("display_name", surface_id)),
				material_profile_id,
				String(surface.get("surface_category", "")),
				String(surface.get("default_topology_profile_id", "")),
				bool(surface.get("allows_grass_filler", false)),
				bool(surface.get("allows_simple_rocks", false)),
				bool(surface.get("is_reserved", false)),
				bool(surface.get("is_active", true)),
				String(surface.get("notes", "")),
				String(surface.get("terrain3d_surface_family_id", ""))
			)
		captured_count += 1
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_terrain_panel()
	return {"ok": true, "error": "", "captured_count": captured_count, "terrain3d_biome_profile_id": profile_id}


func _apply_selected_terrain3d_profile_pressed() -> void:
	if _database_service == null or _editor_interface == null:
		return
	var terrain3d_biome_profile_id := _option_button_selected_metadata(_terrain_biome_profile_option)
	if terrain3d_biome_profile_id.is_empty():
		_append_report("Surface set assign skipped: select a biome surface set first.")
		return
	var scene_root := _editor_interface.get_edited_scene_root()
	var scene_path := String(scene_root.scene_file_path if scene_root != null else "").strip_edges()
	var terrain_path := _selected_terrain_target_path.strip_edges()
	if scene_root == null or scene_path.is_empty() or terrain_path.is_empty():
		_append_report("Surface set assign skipped: open a saved scene and select a linked Terrain3D target.")
		return
	var terrain_node := scene_root.get_node_or_null(NodePath(terrain_path))
	if terrain_node == null:
		_append_report("Surface set assign skipped: selected Terrain3D target is not present in the open scene.")
		return
	var assets := _get_terrain_assets_object(terrain_node)
	if assets == null or not assets.has_method("set_texture"):
		_append_report("Surface set assign skipped: selected terrain has no writable Terrain3D texture assets.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	if terrain3d_biome_profile_id == "terrain3d_default":
		var sync_report: Dictionary = TerrainBiomeLinkBridgeScript.new().call("sync_default_biome_profile", _database_service)
		if not bool(sync_report.get("ok", false)):
			_append_report("Surface set assign skipped: failed to sync the canonical default Terrain3D baseline first: %s" % String(sync_report.get("error", "Unknown error.")))
			return
	var profile_row: Dictionary = repo.call("get_terrain3d_biome_profile", terrain3d_biome_profile_id)
	var profile_slots: Array = repo.call("list_terrain3d_biome_profile_slots", terrain3d_biome_profile_id)
	if profile_slots.is_empty():
		_append_report("Surface set assign skipped: selected set has no stored slots.")
		return
	var terrain_material := _make_terrain_material_from_biome_profile(profile_row, _get_terrain_material_object(terrain_node))
	if terrain_material != null:
		_set_terrain_material_object(terrain_node, terrain_material)
	var material_lookup := {}
	var material_rows: Array = repo.call("list_terrain3d_material_profiles", 1024, "")
	for material_any in material_rows:
		if material_any is Dictionary:
			var material := material_any as Dictionary
			material_lookup[String(material.get("terrain3d_material_profile_id", ""))] = material
	var surface_by_key := {}
	var surface_rows: Array = repo.call("list_terrain_surface_profiles", 128, true)
	for surface_any in surface_rows:
		if surface_any is Dictionary:
			var surface := surface_any as Dictionary
			surface_by_key[String(surface.get("semantic_slot_key", ""))] = surface
	var applied_count := 0
	var binding_count := 0
	for slot_any in profile_slots:
		if not (slot_any is Dictionary):
			continue
		var slot := slot_any as Dictionary
		var slot_index := int(slot.get("slot_index", -1))
		if slot_index < 0:
			continue
		var material_id := String(slot.get("terrain3d_material_profile_id", ""))
		var material: Dictionary = material_lookup.get(material_id, {})
		if material.is_empty():
			_append_report("Surface set assign failed: Terrain3D material profile is missing for slot %d: %s" % [slot_index, material_id])
			return
		var texture_asset := _make_terrain3d_texture_asset_from_material_profile(material)
		if texture_asset == null:
			_append_report("Surface set assign failed: could not rebuild Terrain3D texture asset for slot %d." % slot_index)
			return
		assets.call("set_texture", slot_index, texture_asset)
		applied_count += 1
		var semantic_slot_key := String(slot.get("semantic_slot_key", "")).strip_edges()
		if semantic_slot_key.is_empty():
			continue
		var surface: Dictionary = surface_by_key.get(semantic_slot_key, {})
		var surface_id := String(surface.get("surface_profile_id", ""))
		if surface_id.is_empty():
			continue
		var binding_result: Dictionary = repo.call(
			"upsert_surface_slot_binding",
			scene_path,
			terrain_path,
			slot_index,
			surface_id,
			"Applied from Terrain3D biome profile %s." % terrain3d_biome_profile_id
		)
		if not bool(binding_result.get("ok", false)):
			_append_report("Surface set assign failed while binding slot %d: %s" % [slot_index, String(binding_result.get("error", "Unknown error."))])
			return
		binding_count += 1
	if _editor_interface.has_method("mark_scene_as_unsaved"):
		_editor_interface.call("mark_scene_as_unsaved")
	_refresh_context_view()
	_refresh_catalog_views()
	_refresh_terrain_panel()
	_append_report("Assigned biome surface set %s to selected Terrain3D: %d texture slot(s), %d semantic binding(s)." % [terrain3d_biome_profile_id, applied_count, binding_count])


func _save_surface_profile_pressed(silent: bool = false) -> void:
	if _database_service == null:
		return
	var surface_profile_id := _surface_profile_id_input.text.strip_edges() if _surface_profile_id_input != null else ""
	var semantic_slot_key := _surface_profile_key_input.text.strip_edges() if _surface_profile_key_input != null else ""
	var display_name := _surface_profile_name_input.text.strip_edges() if _surface_profile_name_input != null else ""
	if surface_profile_id.is_empty() or semantic_slot_key.is_empty() or display_name.is_empty():
		_append_report("Semantic surface save skipped: id, semantic slot key, and display name are required.")
		return
	var terrain3d_material_profile_id := _option_button_selected_metadata(_surface_profile_material_option)
	var terrain3d_surface_family_id := _option_button_selected_metadata(_surface_profile_surface_family_option)
	var topology_profile_id := _option_button_selected_metadata(_surface_profile_topology_option)
	var category := _option_button_selected_metadata(_surface_profile_category_option)
	var notes := _surface_profile_notes_input.text.strip_edges() if _surface_profile_notes_input != null else ""
	var repo := BiomeRepositoryScript.new(_database_service)
	var result: Dictionary = repo.call(
		"upsert_surface_profile",
		surface_profile_id,
		semantic_slot_key,
		display_name,
		terrain3d_material_profile_id,
		category,
		topology_profile_id,
		_surface_profile_grass_check.button_pressed if _surface_profile_grass_check != null else false,
		_surface_profile_rocks_check.button_pressed if _surface_profile_rocks_check != null else false,
		_surface_profile_reserved_check.button_pressed if _surface_profile_reserved_check != null else false,
		_surface_profile_active_check.button_pressed if _surface_profile_active_check != null else true,
		notes,
		terrain3d_surface_family_id
	)
	if not bool(result.get("ok", false)):
		if not silent:
			_append_report("Semantic surface save failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_surface_profile_id = surface_profile_id
	_navigation_selection_kind = "terrain_surface_profile"
	_navigation_selection_id = surface_profile_id
	_refresh_db_status()
	_refresh_catalog_views()
	_select_terrain_tab("Semantic Surfaces")
	_load_surface_profile_into_form(surface_profile_id)
	_refresh_terrain_panel()
	if not silent:
		_append_report("Saved semantic surface %s." % surface_profile_id)


func _clear_surface_profile_form() -> void:
	_suppress_persistent_form_writes = true
	_selected_surface_profile_id = ""
	if _surface_profile_id_input != null:
		_surface_profile_id_input.text = ""
	if _surface_profile_key_input != null:
		_surface_profile_key_input.text = ""
	if _surface_profile_name_input != null:
		_surface_profile_name_input.text = ""
	if _surface_profile_category_option != null:
		_select_option_button_metadata(_surface_profile_category_option, "")
	if _surface_profile_material_option != null:
		_surface_profile_material_option.select(0)
	if _surface_profile_surface_family_option != null:
		_surface_profile_surface_family_option.select(0)
	if _surface_profile_topology_option != null:
		_surface_profile_topology_option.select(0)
	if _surface_profile_grass_check != null:
		_surface_profile_grass_check.button_pressed = false
	if _surface_profile_rocks_check != null:
		_surface_profile_rocks_check.button_pressed = false
	if _surface_profile_reserved_check != null:
		_surface_profile_reserved_check.button_pressed = false
	if _surface_profile_active_check != null:
		_surface_profile_active_check.button_pressed = true
	if _surface_profile_notes_input != null:
		_surface_profile_notes_input.text = ""
	if _surface_profile_detail_text != null:
		_surface_profile_detail_text.text = "Select a semantic surface from the left tree or create a new one."
	_suppress_persistent_form_writes = false
	_refresh_surface_profile_resource_preview()


func _load_surface_profile_into_form(surface_profile_id: String, refresh_references: bool = true) -> void:
	if _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_surface_profile", surface_profile_id)
	if row.is_empty():
		return
	_suppress_persistent_form_writes = true
	_selected_surface_profile_id = surface_profile_id
	if _surface_profile_id_input != null:
		_surface_profile_id_input.text = String(row.get("surface_profile_id", ""))
	if _surface_profile_key_input != null:
		_surface_profile_key_input.text = String(row.get("semantic_slot_key", ""))
	if _surface_profile_name_input != null:
		_surface_profile_name_input.text = String(row.get("display_name", ""))
	if _surface_profile_category_option != null:
		_select_option_button_metadata(_surface_profile_category_option, String(row.get("surface_category", "")))
	if _surface_profile_grass_check != null:
		_surface_profile_grass_check.button_pressed = bool(row.get("allows_grass_filler", false))
	if _surface_profile_rocks_check != null:
		_surface_profile_rocks_check.button_pressed = bool(row.get("allows_simple_rocks", false))
	if _surface_profile_reserved_check != null:
		_surface_profile_reserved_check.button_pressed = bool(row.get("is_reserved", false))
	if _surface_profile_active_check != null:
		_surface_profile_active_check.button_pressed = bool(row.get("is_active", true))
	if _surface_profile_notes_input != null:
		_surface_profile_notes_input.text = String(row.get("notes", ""))
	if refresh_references:
		_refresh_surface_profile_reference_options(repo)
	if _surface_profile_surface_family_option != null:
		_select_option_button_metadata(_surface_profile_surface_family_option, String(row.get("terrain3d_surface_family_id", "")))
	if _surface_profile_detail_text != null:
		_surface_profile_detail_text.text = _build_surface_profile_detail_text(row)
	_suppress_persistent_form_writes = false
	_refresh_surface_profile_resource_preview()


func _save_surface_family_pressed(silent: bool = false) -> void:
	if _database_service == null:
		return
	var family_id := _surface_family_id_input.text.strip_edges() if _surface_family_id_input != null else ""
	var display_name := _surface_family_name_input.text.strip_edges() if _surface_family_name_input != null else ""
	var semantic_slot_key := _option_button_selected_metadata(_surface_family_semantic_option)
	var shader_family := _option_button_selected_metadata(_surface_family_shader_family_option)
	var overlay_slot_ref := _option_button_selected_metadata(_surface_family_overlay_slot_option)
	if family_id.is_empty() or display_name.is_empty() or semantic_slot_key.is_empty() or shader_family.is_empty():
		if not silent:
			_append_report("Surface family save skipped: id, display name, semantic surface, and shader family are required.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var result: Dictionary = repo.call(
		"upsert_terrain3d_surface_family",
		family_id,
		display_name,
		semantic_slot_key,
		shader_family,
		overlay_slot_ref,
		_surface_family_visual_defaults_input.text if _surface_family_visual_defaults_input != null else "{}",
		_option_button_selected_metadata(_surface_family_role_option),
		_option_button_selected_metadata(_surface_family_state_option),
		_option_button_selected_metadata(_surface_family_temperature_option),
		_option_button_selected_metadata(_surface_family_logical_family_option),
		_option_button_selected_metadata(_surface_family_status_option),
		_surface_family_notes_input.text.strip_edges() if _surface_family_notes_input != null else ""
	)
	if not bool(result.get("ok", false)):
		if not silent:
			_append_report("Surface family save failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_surface_family_id = family_id
	_navigation_selection_kind = "terrain_surface_family"
	_navigation_selection_id = family_id
	_refresh_db_status()
	_refresh_catalog_views()
	_select_terrain_tab("Surface Families")
	_load_surface_family_into_form(family_id)
	_refresh_terrain_panel()
	if not silent:
		_append_report("Saved Terrain3D surface family %s." % family_id)


func _clear_surface_family_form() -> void:
	_suppress_persistent_form_writes = true
	_selected_surface_family_id = ""
	if _surface_family_id_input != null:
		_surface_family_id_input.text = ""
	if _surface_family_name_input != null:
		_surface_family_name_input.text = ""
	if _surface_family_semantic_option != null:
		_surface_family_semantic_option.select(0)
	if _surface_family_shader_family_option != null:
		_select_option_button_metadata(_surface_family_shader_family_option, "terrain3d_slot_material")
	if _surface_family_overlay_slot_option != null:
		_select_option_button_metadata(_surface_family_overlay_slot_option, "")
	if _surface_family_role_option != null:
		_select_option_button_metadata(_surface_family_role_option, "floor")
	if _surface_family_state_option != null:
		_select_option_button_metadata(_surface_family_state_option, "base")
	if _surface_family_temperature_option != null:
		_select_option_button_metadata(_surface_family_temperature_option, "")
	if _surface_family_logical_family_option != null:
		_select_option_button_metadata(_surface_family_logical_family_option, "")
	if _surface_family_status_option != null:
		_select_option_button_metadata(_surface_family_status_option, "draft")
	if _surface_family_visual_defaults_input != null:
		_surface_family_visual_defaults_input.text = _default_surface_family_visual_driver_defaults_json()
	if _surface_family_notes_input != null:
		_surface_family_notes_input.text = ""
	if _surface_family_detail_text != null:
		_surface_family_detail_text.text = "Select a surface family from the left tree or create a new one."
	_suppress_persistent_form_writes = false
	_refresh_surface_family_resource_preview()


func _load_surface_family_into_form(surface_family_id: String) -> void:
	if _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_terrain3d_surface_family", surface_family_id)
	if row.is_empty():
		return
	_suppress_persistent_form_writes = true
	_selected_surface_family_id = surface_family_id
	if _surface_family_id_input != null:
		_surface_family_id_input.text = String(row.get("terrain3d_surface_family_id", ""))
	if _surface_family_name_input != null:
		_surface_family_name_input.text = String(row.get("display_name", ""))
	if _surface_family_shader_family_option != null:
		_select_option_button_metadata(_surface_family_shader_family_option, String(row.get("shader_family", "terrain3d_slot_material")))
	if _surface_family_overlay_slot_option != null:
		_select_option_button_metadata(_surface_family_overlay_slot_option, String(row.get("overlay_slot_ref", "")))
	if _surface_family_role_option != null:
		_select_option_button_metadata(_surface_family_role_option, String(row.get("family_role", "floor")))
	if _surface_family_state_option != null:
		_select_option_button_metadata(_surface_family_state_option, String(row.get("state_layer", "base")))
	if _surface_family_temperature_option != null:
		_select_option_button_metadata(_surface_family_temperature_option, String(row.get("temperature_band", "")))
	if _surface_family_logical_family_option != null:
		_select_option_button_metadata(_surface_family_logical_family_option, String(row.get("logical_family", "")))
	if _surface_family_status_option != null:
		_select_option_button_metadata(_surface_family_status_option, String(row.get("status", "draft")))
	if _surface_family_visual_defaults_input != null:
		_surface_family_visual_defaults_input.text = String(row.get("visual_driver_defaults_json", "{}"))
	if _surface_family_notes_input != null:
		_surface_family_notes_input.text = String(row.get("notes", ""))
	_refresh_surface_family_reference_options(repo)
	_select_option_button_metadata(_surface_family_semantic_option, String(row.get("semantic_slot_key", "")))
	if _surface_family_overlay_slot_option != null:
		_select_option_button_metadata(_surface_family_overlay_slot_option, String(row.get("overlay_slot_ref", "")))
	if _surface_family_detail_text != null:
		_surface_family_detail_text.text = _build_surface_family_detail_text(row)
	_suppress_persistent_form_writes = false
	_refresh_surface_family_resource_preview()


func _save_surface_variant_pressed(silent: bool = false) -> void:
	if _database_service == null:
		return
	var variant_id := _surface_variant_id_input.text.strip_edges() if _surface_variant_id_input != null else ""
	var family_id := _option_button_selected_metadata(_surface_variant_family_option)
	var display_name := _surface_variant_name_input.text.strip_edges() if _surface_variant_name_input != null else ""
	if variant_id.is_empty() or family_id.is_empty() or display_name.is_empty():
		if not silent:
			_append_report("Surface variant save skipped: id, display name, and surface family are required.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var result: Dictionary = repo.call(
		"upsert_terrain3d_surface_variant",
		variant_id,
		family_id,
		display_name,
		_option_button_selected_metadata(_surface_variant_material_option),
		_surface_variant_default_check.button_pressed if _surface_variant_default_check != null else false,
		_checked_item_list_metadata(_surface_variant_tags_list),
		_option_button_selected_metadata(_surface_variant_status_option),
		_surface_variant_notes_input.text.strip_edges() if _surface_variant_notes_input != null else ""
	)
	if not bool(result.get("ok", false)):
		if not silent:
			_append_report("Surface variant save failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_surface_variant_id = variant_id
	_navigation_selection_kind = "terrain_surface_variant"
	_navigation_selection_id = variant_id
	_refresh_db_status()
	_refresh_catalog_views()
	_select_terrain_tab("Surface Variants")
	_load_surface_variant_into_form(variant_id)
	_refresh_terrain_panel()
	if not silent:
		_append_report("Saved Terrain3D surface variant %s." % variant_id)


func _clear_surface_variant_form() -> void:
	_suppress_persistent_form_writes = true
	_selected_surface_variant_id = ""
	if _surface_variant_id_input != null:
		_surface_variant_id_input.text = ""
	if _surface_variant_name_input != null:
		_surface_variant_name_input.text = ""
	if _surface_variant_family_option != null:
		_surface_variant_family_option.select(0)
	if _surface_variant_material_option != null:
		_surface_variant_material_option.select(0)
	if _surface_variant_default_check != null:
		_surface_variant_default_check.button_pressed = false
	if _surface_variant_tags_list != null:
		_set_checked_item_list_metadata(_surface_variant_tags_list, [])
	if _surface_variant_status_option != null:
		_select_option_button_metadata(_surface_variant_status_option, "draft")
	if _surface_variant_notes_input != null:
		_surface_variant_notes_input.text = ""
	if _surface_variant_detail_text != null:
		_surface_variant_detail_text.text = "Select a surface variant from the left tree or create a new one."
	_suppress_persistent_form_writes = false
	_refresh_surface_variant_resource_preview()


func _load_surface_variant_into_form(surface_variant_id: String) -> void:
	if _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_terrain3d_surface_variant", surface_variant_id)
	if row.is_empty():
		return
	_suppress_persistent_form_writes = true
	_selected_surface_variant_id = surface_variant_id
	if _surface_variant_id_input != null:
		_surface_variant_id_input.text = String(row.get("terrain3d_surface_variant_id", ""))
	if _surface_variant_name_input != null:
		_surface_variant_name_input.text = String(row.get("display_name", ""))
	if _surface_variant_default_check != null:
		_surface_variant_default_check.button_pressed = bool(row.get("is_default", false))
	if _surface_variant_tags_list != null:
		_set_checked_item_list_metadata(_surface_variant_tags_list, _json_array_values(String(row.get("variant_tags_json", "[]"))))
	if _surface_variant_status_option != null:
		_select_option_button_metadata(_surface_variant_status_option, String(row.get("status", "draft")))
	if _surface_variant_notes_input != null:
		_surface_variant_notes_input.text = String(row.get("notes", ""))
	_refresh_surface_variant_reference_options(repo)
	_select_option_button_metadata(_surface_variant_family_option, String(row.get("terrain3d_surface_family_id", "")))
	_select_option_button_metadata(_surface_variant_material_option, String(row.get("terrain3d_material_profile_id", "")))
	if _surface_variant_detail_text != null:
		_surface_variant_detail_text.text = _build_surface_variant_detail_text(row)
	_suppress_persistent_form_writes = false
	_refresh_surface_variant_resource_preview()


func _save_surface_mapping_pressed(silent: bool = false) -> void:
	if _database_service == null:
		return
	var mapping_id := _surface_mapping_id_input.text.strip_edges() if _surface_mapping_id_input != null else ""
	var semantic_slot_key := _option_button_selected_metadata(_surface_mapping_semantic_option)
	var family_id := _option_button_selected_metadata(_surface_mapping_family_option)
	if mapping_id.is_empty() or semantic_slot_key.is_empty() or family_id.is_empty():
		if not silent:
			_append_report("Surface mapping save skipped: id, semantic surface, and surface family are required.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var result: Dictionary = repo.call(
		"upsert_biome_surface_family_mapping",
		mapping_id,
		semantic_slot_key,
		family_id,
		_option_button_selected_metadata(_surface_mapping_biome_base_option),
		_option_button_selected_metadata(_surface_mapping_composite_option),
		_option_button_selected_metadata(_surface_mapping_role_option),
		_option_button_selected_metadata(_surface_mapping_state_option),
		_surface_mapping_weight_input.value if _surface_mapping_weight_input != null else 1.0,
		_option_button_selected_metadata(_surface_mapping_status_option),
		_surface_mapping_notes_input.text.strip_edges() if _surface_mapping_notes_input != null else ""
	)
	if not bool(result.get("ok", false)):
		if not silent:
			_append_report("Surface mapping save failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_surface_mapping_id = mapping_id
	_navigation_selection_kind = "biome_surface_family_mapping"
	_navigation_selection_id = mapping_id
	_refresh_db_status()
	_refresh_catalog_views()
	_select_terrain_tab("Surface Mappings")
	_load_surface_mapping_into_form(mapping_id)
	_refresh_terrain_panel()
	if not silent:
		_append_report("Saved biome surface-family mapping %s." % mapping_id)


func _clear_surface_mapping_form() -> void:
	_suppress_persistent_form_writes = true
	_selected_surface_mapping_id = ""
	if _surface_mapping_id_input != null:
		_surface_mapping_id_input.text = ""
	if _surface_mapping_semantic_option != null:
		_surface_mapping_semantic_option.select(0)
	if _surface_mapping_family_option != null:
		_surface_mapping_family_option.select(0)
	if _surface_mapping_composite_option != null:
		_surface_mapping_composite_option.select(0)
	if _surface_mapping_biome_base_option != null:
		_surface_mapping_biome_base_option.select(0)
	if _surface_mapping_role_option != null:
		_select_option_button_metadata(_surface_mapping_role_option, "floor")
	if _surface_mapping_state_option != null:
		_select_option_button_metadata(_surface_mapping_state_option, "base")
	if _surface_mapping_weight_input != null:
		_surface_mapping_weight_input.value = 1.0
	if _surface_mapping_status_option != null:
		_select_option_button_metadata(_surface_mapping_status_option, "draft")
	if _surface_mapping_notes_input != null:
		_surface_mapping_notes_input.text = ""
	if _surface_mapping_detail_text != null:
		_surface_mapping_detail_text.text = "Select a surface mapping from the left tree or create a new one."
	_suppress_persistent_form_writes = false
	_refresh_surface_mapping_resource_preview()


func _load_surface_mapping_into_form(mapping_id: String) -> void:
	if _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_biome_surface_family_mapping", mapping_id)
	if row.is_empty():
		return
	_suppress_persistent_form_writes = true
	_selected_surface_mapping_id = mapping_id
	if _surface_mapping_id_input != null:
		_surface_mapping_id_input.text = String(row.get("biome_surface_family_mapping_id", ""))
	if _surface_mapping_weight_input != null:
		_surface_mapping_weight_input.value = float(row.get("weight", 1.0))
	if _surface_mapping_status_option != null:
		_select_option_button_metadata(_surface_mapping_status_option, String(row.get("status", "draft")))
	if _surface_mapping_notes_input != null:
		_surface_mapping_notes_input.text = String(row.get("notes", ""))
	_refresh_surface_mapping_reference_options(repo)
	_select_option_button_metadata(_surface_mapping_semantic_option, String(row.get("semantic_slot_key", "")))
	_select_option_button_metadata(_surface_mapping_role_option, String(row.get("mapping_role", "floor")))
	_select_option_button_metadata(_surface_mapping_state_option, String(row.get("state_layer", "base")))
	_refresh_surface_mapping_reference_options(repo)
	_select_option_button_metadata(_surface_mapping_family_option, String(row.get("terrain3d_surface_family_id", "")))
	_select_option_button_metadata(_surface_mapping_composite_option, String(row.get("composite_biome_id", "")))
	_select_option_button_metadata(_surface_mapping_biome_base_option, String(row.get("biome_base_id", "")))
	if _surface_mapping_detail_text != null:
		_surface_mapping_detail_text.text = _build_surface_mapping_detail_text(row)
	_suppress_persistent_form_writes = false
	_refresh_surface_mapping_resource_preview()


func _save_surface_detail_profile_pressed(silent: bool = false) -> void:
	if _database_service == null:
		return
	var detail_id := _surface_detail_id_input.text.strip_edges() if _surface_detail_id_input != null else ""
	var display_name := _surface_detail_name_input.text.strip_edges() if _surface_detail_name_input != null else ""
	var semantic_slot_key := _option_button_selected_metadata(_surface_detail_semantic_option)
	var placement_mode := _option_button_selected_metadata(_surface_detail_placement_mode_option)
	var palette_category := _option_button_selected_metadata(_surface_detail_palette_category_option)
	var state_layer := _option_button_selected_metadata(_surface_detail_state_option)
	var source_kind := _option_button_selected_metadata(_surface_detail_source_kind_option)
	if detail_id.is_empty() or display_name.is_empty() or semantic_slot_key.is_empty() or placement_mode.is_empty() or palette_category.is_empty() or state_layer.is_empty() or source_kind.is_empty():
		if not silent:
			_append_report("Surface detail save skipped: id, display name, placement mode, category, semantic surface, state, and source kind are required.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var pass_metadata := _surface_detail_pass_metadata(placement_mode, palette_category, semantic_slot_key)
	var result: Dictionary = repo.call(
		"upsert_terrain_surface_detail_profile",
		detail_id,
		display_name,
		placement_mode,
		String(pass_metadata.get("pass_role", "")),
		palette_category,
		semantic_slot_key,
		_option_button_selected_metadata(_surface_detail_family_option),
		state_layer,
		source_kind,
		_surface_detail_mesh_path_input.text.strip_edges() if _surface_detail_mesh_path_input != null else "",
		_surface_detail_material_path_input.text.strip_edges() if _surface_detail_material_path_input != null else "",
		_surface_detail_density_input.value if _surface_detail_density_input != null else 1.0,
		_surface_detail_spacing_input.value if _surface_detail_spacing_input != null else 0.5,
		_surface_detail_cell_width_input.value if _surface_detail_cell_width_input != null else 32.0,
		int(round(_surface_detail_grid_width_input.value if _surface_detail_grid_width_input != null else 9.0)),
		_surface_detail_scale_min_input.value if _surface_detail_scale_min_input != null else 0.85,
		_surface_detail_scale_max_input.value if _surface_detail_scale_max_input != null else 1.25,
		_surface_detail_align_to_normal_check.button_pressed if _surface_detail_align_to_normal_check != null else true,
		_surface_detail_wind_enabled_check.button_pressed if _surface_detail_wind_enabled_check != null else true,
		_surface_detail_wind_strength_input.value if _surface_detail_wind_strength_input != null else 1.0,
		_surface_detail_wind_scale_input.value if _surface_detail_wind_scale_input != null else 1.0,
		_surface_detail_wind_distance_input.value if _surface_detail_wind_distance_input != null else 48.0,
		_surface_detail_fade_start_input.value if _surface_detail_fade_start_input != null else 32.0,
		_surface_detail_fade_end_input.value if _surface_detail_fade_end_input != null else 96.0,
		_surface_detail_lod_bias_input.value if _surface_detail_lod_bias_input != null else 1.0,
		pass_metadata.get("density_band_filter", []),
		pass_metadata.get("derived_state_filter", []),
		_option_button_selected_metadata(_surface_detail_status_option),
		_surface_detail_notes_input.text.strip_edges() if _surface_detail_notes_input != null else ""
	)
	if not bool(result.get("ok", false)):
		if not silent:
			_append_report("Surface detail save failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_surface_detail_profile_id = detail_id
	_navigation_selection_kind = "terrain_surface_detail_profile"
	_navigation_selection_id = detail_id
	_refresh_db_status()
	_refresh_catalog_views()
	_select_terrain_tab("Surface Details")
	_load_surface_detail_profile_into_form(detail_id)
	_refresh_terrain_panel()
	if not silent:
		_append_report("Saved surface detail profile %s." % detail_id)


func _clear_surface_detail_profile_form() -> void:
	_suppress_persistent_form_writes = true
	_selected_surface_detail_profile_id = ""
	if _surface_detail_id_input != null:
		_surface_detail_id_input.text = ""
	if _surface_detail_name_input != null:
		_surface_detail_name_input.text = ""
	if _surface_detail_placement_mode_option != null:
		_select_option_button_metadata(_surface_detail_placement_mode_option, "transient_surface_detail")
	if _surface_detail_palette_category_option != null:
		_select_option_button_metadata(_surface_detail_palette_category_option, "grass")
	if _surface_detail_semantic_option != null:
		_select_option_button_metadata(_surface_detail_semantic_option, "grass")
	if _surface_detail_state_option != null:
		_select_option_button_metadata(_surface_detail_state_option, "base")
	if _surface_detail_source_kind_option != null:
		_select_option_button_metadata(_surface_detail_source_kind_option, "terrain3d_particles")
	if _surface_detail_family_option != null:
		_surface_detail_family_option.select(0)
	if _surface_detail_mesh_resource_picker != null:
		_surface_detail_mesh_resource_picker.edited_resource = null
	if _surface_detail_mesh_path_input != null:
		_surface_detail_mesh_path_input.text = ""
	if _surface_detail_material_resource_picker != null:
		_surface_detail_material_resource_picker.edited_resource = null
	if _surface_detail_material_path_input != null:
		_surface_detail_material_path_input.text = ""
	if _surface_detail_density_input != null:
		_surface_detail_density_input.value = 1.0
	if _surface_detail_spacing_input != null:
		_surface_detail_spacing_input.value = 0.5
	if _surface_detail_cell_width_input != null:
		_surface_detail_cell_width_input.value = 32.0
	if _surface_detail_grid_width_input != null:
		_surface_detail_grid_width_input.value = 9.0
	if _surface_detail_scale_min_input != null:
		_surface_detail_scale_min_input.value = 0.85
	if _surface_detail_scale_max_input != null:
		_surface_detail_scale_max_input.value = 1.25
	if _surface_detail_align_to_normal_check != null:
		_surface_detail_align_to_normal_check.button_pressed = true
	if _surface_detail_wind_enabled_check != null:
		_surface_detail_wind_enabled_check.button_pressed = true
	if _surface_detail_wind_strength_input != null:
		_surface_detail_wind_strength_input.value = 1.0
	if _surface_detail_wind_scale_input != null:
		_surface_detail_wind_scale_input.value = 1.0
	if _surface_detail_wind_distance_input != null:
		_surface_detail_wind_distance_input.value = 48.0
	if _surface_detail_fade_start_input != null:
		_surface_detail_fade_start_input.value = 32.0
	if _surface_detail_fade_end_input != null:
		_surface_detail_fade_end_input.value = 96.0
	if _surface_detail_lod_bias_input != null:
		_surface_detail_lod_bias_input.value = 1.0
	if _surface_detail_status_option != null:
		_select_option_button_metadata(_surface_detail_status_option, "draft")
	if _surface_detail_notes_input != null:
		_surface_detail_notes_input.text = ""
	if _surface_detail_detail_text != null:
		_surface_detail_detail_text.text = "Select a surface detail profile from the left tree or create a new one."
	_suppress_persistent_form_writes = false
	_refresh_surface_detail_reference_options(BiomeRepositoryScript.new(_database_service) if _database_service != null else null)
	_refresh_surface_detail_resource_preview()


func _load_surface_detail_profile_into_form(detail_id: String) -> void:
	if _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_terrain_surface_detail_profile", detail_id)
	if row.is_empty():
		return
	_suppress_persistent_form_writes = true
	_selected_surface_detail_profile_id = detail_id
	if _surface_detail_id_input != null:
		_surface_detail_id_input.text = String(row.get("terrain_surface_detail_profile_id", ""))
	if _surface_detail_name_input != null:
		_surface_detail_name_input.text = String(row.get("display_name", ""))
	_refresh_surface_detail_reference_options(repo)
	_select_option_button_metadata(_surface_detail_placement_mode_option, String(row.get("placement_mode", "transient_surface_detail")))
	_select_option_button_metadata(_surface_detail_palette_category_option, String(row.get("palette_category", "grass")))
	_select_option_button_metadata(_surface_detail_semantic_option, String(row.get("semantic_slot_key", "")))
	_select_option_button_metadata(_surface_detail_state_option, String(row.get("state_layer", "base")))
	_refresh_surface_detail_reference_options(repo)
	_select_option_button_metadata(_surface_detail_family_option, String(row.get("terrain3d_surface_family_id", "")))
	_select_option_button_metadata(_surface_detail_source_kind_option, String(row.get("source_kind", "terrain3d_particles")))
	if _surface_detail_mesh_path_input != null:
		_surface_detail_mesh_path_input.text = String(row.get("mesh_resource_path", ""))
	if _surface_detail_material_path_input != null:
		_surface_detail_material_path_input.text = String(row.get("material_resource_path", ""))
	if _surface_detail_density_input != null:
		_surface_detail_density_input.value = float(row.get("density", 1.0))
	if _surface_detail_spacing_input != null:
		_surface_detail_spacing_input.value = float(row.get("spacing", 0.5))
	if _surface_detail_cell_width_input != null:
		_surface_detail_cell_width_input.value = float(row.get("cell_width", 32.0))
	if _surface_detail_grid_width_input != null:
		_surface_detail_grid_width_input.value = float(row.get("grid_width", 9))
	if _surface_detail_scale_min_input != null:
		_surface_detail_scale_min_input.value = float(row.get("scale_min", 0.85))
	if _surface_detail_scale_max_input != null:
		_surface_detail_scale_max_input.value = float(row.get("scale_max", 1.25))
	if _surface_detail_align_to_normal_check != null:
		_surface_detail_align_to_normal_check.button_pressed = bool(row.get("align_to_normal", true))
	if _surface_detail_wind_enabled_check != null:
		_surface_detail_wind_enabled_check.button_pressed = bool(row.get("wind_enabled", true))
	if _surface_detail_wind_strength_input != null:
		_surface_detail_wind_strength_input.value = float(row.get("wind_strength", 1.0))
	if _surface_detail_wind_scale_input != null:
		_surface_detail_wind_scale_input.value = float(row.get("wind_scale", 1.0))
	if _surface_detail_wind_distance_input != null:
		_surface_detail_wind_distance_input.value = float(row.get("wind_distance_meters", 48.0))
	if _surface_detail_fade_start_input != null:
		_surface_detail_fade_start_input.value = float(row.get("fade_start_meters", 32.0))
	if _surface_detail_fade_end_input != null:
		_surface_detail_fade_end_input.value = float(row.get("fade_end_meters", 96.0))
	if _surface_detail_lod_bias_input != null:
		_surface_detail_lod_bias_input.value = float(row.get("lod_distance_bias", 1.0))
	if _surface_detail_status_option != null:
		_select_option_button_metadata(_surface_detail_status_option, String(row.get("status", "draft")))
	if _surface_detail_notes_input != null:
		_surface_detail_notes_input.text = String(row.get("notes", ""))
	_surface_detail_mesh_resource_changed(load(String(row.get("mesh_resource_path", ""))) if not String(row.get("mesh_resource_path", "")).strip_edges().is_empty() else null)
	_surface_detail_material_resource_changed(load(String(row.get("material_resource_path", ""))) if not String(row.get("material_resource_path", "")).strip_edges().is_empty() else null)
	if _surface_detail_detail_text != null:
		_surface_detail_detail_text.text = _build_surface_detail_profile_detail_text(row)
	_suppress_persistent_form_writes = false
	_refresh_surface_detail_resource_preview()


func _surface_detail_mesh_resource_changed(resource: Resource) -> void:
	if _surface_detail_mesh_path_input != null:
		_surface_detail_mesh_path_input.text = "" if resource == null else String(resource.resource_path)
	if not _suppress_persistent_form_writes:
		_persist_active_biome_or_terrain_form()


func _surface_detail_material_resource_changed(resource: Resource) -> void:
	if _surface_detail_material_path_input != null:
		_surface_detail_material_path_input.text = "" if resource == null else String(resource.resource_path)
	if not _suppress_persistent_form_writes:
		_persist_active_biome_or_terrain_form()


func _clone_selected_surface_profile_pressed() -> void:
	if _database_service == null:
		return
	var source_id := _selected_surface_profile_id.strip_edges()
	if source_id.is_empty():
		_append_report("Semantic surface clone skipped: select a semantic surface first.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_surface_profile", source_id)
	if row.is_empty():
		_append_report("Semantic surface clone skipped: source entry was not found.")
		return
	var duplicate_id := _next_duplicate_record_id(repo, "get_surface_profile", source_id)
	var result: Dictionary = repo.call(
		"upsert_surface_profile",
		duplicate_id,
		String(row.get("semantic_slot_key", "")),
		"Copy of %s" % String(row.get("display_name", source_id)),
		String(row.get("terrain3d_material_profile_id", "")),
		String(row.get("surface_category", "")),
		String(row.get("default_topology_profile_id", "")),
		bool(row.get("allows_grass_filler", false)),
		bool(row.get("allows_simple_rocks", false)),
		bool(row.get("is_reserved", false)),
		bool(row.get("is_active", true)),
		"Cloned from semantic surface %s." % source_id,
		String(row.get("terrain3d_surface_family_id", ""))
	)
	if not bool(result.get("ok", false)):
		_append_report("Semantic surface clone failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_surface_profile_id = duplicate_id
	_navigation_selection_kind = "terrain_surface_profile"
	_navigation_selection_id = duplicate_id
	_refresh_db_status()
	_refresh_catalog_views()
	_select_terrain_tab("Semantic Surfaces")
	_load_surface_profile_into_form(duplicate_id)
	_refresh_terrain_panel()
	_append_report("Cloned semantic surface %s -> %s." % [source_id, duplicate_id])


func _clone_selected_surface_family_pressed() -> void:
	if _database_service == null:
		return
	var source_id := _selected_surface_family_id.strip_edges()
	if source_id.is_empty():
		_append_report("Surface family clone skipped: select a surface family first.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_terrain3d_surface_family", source_id)
	if row.is_empty():
		_append_report("Surface family clone skipped: source entry was not found.")
		return
	var duplicate_id := _next_duplicate_record_id(repo, "get_terrain3d_surface_family", source_id)
	var result: Dictionary = repo.call(
		"upsert_terrain3d_surface_family",
		duplicate_id,
		"Copy of %s" % String(row.get("display_name", source_id)),
		String(row.get("semantic_slot_key", "")),
		String(row.get("shader_family", "terrain3d_slot_material")),
		String(row.get("overlay_slot_ref", "")),
		String(row.get("visual_driver_defaults_json", "{}")),
		String(row.get("family_role", "floor")),
		String(row.get("state_layer", "base")),
		String(row.get("temperature_band", "")),
		String(row.get("logical_family", "")),
		String(row.get("status", "draft")),
		"Cloned from surface family %s." % source_id
	)
	if not bool(result.get("ok", false)):
		_append_report("Surface family clone failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_surface_family_id = duplicate_id
	_navigation_selection_kind = "terrain_surface_family"
	_navigation_selection_id = duplicate_id
	_refresh_db_status()
	_refresh_catalog_views()
	_select_terrain_tab("Surface Families")
	_load_surface_family_into_form(duplicate_id)
	_refresh_terrain_panel()
	_append_report("Cloned surface family %s -> %s." % [source_id, duplicate_id])


func _clone_selected_surface_variant_pressed() -> void:
	if _database_service == null:
		return
	var source_id := _selected_surface_variant_id.strip_edges()
	if source_id.is_empty():
		_append_report("Surface variant clone skipped: select a surface variant first.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_terrain3d_surface_variant", source_id)
	if row.is_empty():
		_append_report("Surface variant clone skipped: source entry was not found.")
		return
	var duplicate_id := _next_duplicate_record_id(repo, "get_terrain3d_surface_variant", source_id)
	var result: Dictionary = repo.call(
		"upsert_terrain3d_surface_variant",
		duplicate_id,
		String(row.get("terrain3d_surface_family_id", "")),
		"Copy of %s" % String(row.get("display_name", source_id)),
		String(row.get("terrain3d_material_profile_id", "")),
		bool(row.get("is_default", false)),
		_json_array_values(String(row.get("variant_tags_json", "[]"))),
		String(row.get("status", "draft")),
		"Cloned from surface variant %s." % source_id
	)
	if not bool(result.get("ok", false)):
		_append_report("Surface variant clone failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_surface_variant_id = duplicate_id
	_navigation_selection_kind = "terrain_surface_variant"
	_navigation_selection_id = duplicate_id
	_refresh_db_status()
	_refresh_catalog_views()
	_select_terrain_tab("Surface Variants")
	_load_surface_variant_into_form(duplicate_id)
	_refresh_terrain_panel()
	_append_report("Cloned surface variant %s -> %s." % [source_id, duplicate_id])


func _clone_selected_surface_mapping_pressed() -> void:
	if _database_service == null:
		return
	var source_id := _selected_surface_mapping_id.strip_edges()
	if source_id.is_empty():
		_append_report("Surface mapping clone skipped: select a surface mapping first.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_biome_surface_family_mapping", source_id)
	if row.is_empty():
		_append_report("Surface mapping clone skipped: source entry was not found.")
		return
	var duplicate_id := _next_duplicate_record_id(repo, "get_biome_surface_family_mapping", source_id)
	var result: Dictionary = repo.call(
		"upsert_biome_surface_family_mapping",
		duplicate_id,
		String(row.get("semantic_slot_key", "")),
		String(row.get("terrain3d_surface_family_id", "")),
		String(row.get("biome_base_id", "")),
		String(row.get("composite_biome_id", "")),
		String(row.get("mapping_role", "floor")),
		String(row.get("state_layer", "base")),
		float(row.get("weight", 1.0)),
		String(row.get("status", "draft")),
		"Cloned from surface mapping %s." % source_id
	)
	if not bool(result.get("ok", false)):
		_append_report("Surface mapping clone failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_surface_mapping_id = duplicate_id
	_navigation_selection_kind = "biome_surface_family_mapping"
	_navigation_selection_id = duplicate_id
	_refresh_db_status()
	_refresh_catalog_views()
	_select_terrain_tab("Surface Mappings")
	_load_surface_mapping_into_form(duplicate_id)
	_refresh_terrain_panel()
	_append_report("Cloned surface mapping %s -> %s." % [source_id, duplicate_id])


func _clone_selected_surface_detail_profile_pressed() -> void:
	if _database_service == null:
		return
	var source_id := _selected_surface_detail_profile_id.strip_edges()
	if source_id.is_empty():
		_append_report("Surface detail clone skipped: select a surface detail profile first.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_terrain_surface_detail_profile", source_id)
	if row.is_empty():
		_append_report("Surface detail clone skipped: source entry was not found.")
		return
	var duplicate_id := _next_duplicate_record_id(repo, "get_terrain_surface_detail_profile", source_id)
	var pass_metadata := _surface_detail_pass_metadata(
		String(row.get("placement_mode", "transient_surface_detail")),
		String(row.get("palette_category", "grass")),
		String(row.get("semantic_slot_key", ""))
	)
	var result: Dictionary = repo.call(
		"upsert_terrain_surface_detail_profile",
		duplicate_id,
		"Copy of %s" % String(row.get("display_name", source_id)),
		String(row.get("placement_mode", "transient_surface_detail")),
		String(row.get("pass_role", String(pass_metadata.get("pass_role", "")))),
		String(row.get("palette_category", "grass")),
		String(row.get("semantic_slot_key", "")),
		String(row.get("terrain3d_surface_family_id", "")),
		String(row.get("state_layer", "base")),
		String(row.get("source_kind", "terrain3d_particles")),
		String(row.get("mesh_resource_path", "")),
		String(row.get("material_resource_path", "")),
		float(row.get("density", 1.0)),
		float(row.get("spacing", 0.5)),
		float(row.get("cell_width", 32.0)),
		int(row.get("grid_width", 9)),
		float(row.get("scale_min", 0.85)),
		float(row.get("scale_max", 1.25)),
		bool(row.get("align_to_normal", true)),
		bool(row.get("wind_enabled", true)),
		float(row.get("wind_strength", 1.0)),
		float(row.get("wind_scale", 1.0)),
		float(row.get("wind_distance_meters", 48.0)),
		float(row.get("fade_start_meters", 32.0)),
		float(row.get("fade_end_meters", 96.0)),
		float(row.get("lod_distance_bias", 1.0)),
		_json_array_values(String(row.get("density_band_filter_json", JSON.stringify(pass_metadata.get("density_band_filter", []))))),
		_json_array_values(String(row.get("derived_state_filter_json", JSON.stringify(pass_metadata.get("derived_state_filter", []))))),
		String(row.get("status", "draft")),
		"Cloned from surface detail profile %s." % source_id
	)
	if not bool(result.get("ok", false)):
		_append_report("Surface detail clone failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_surface_detail_profile_id = duplicate_id
	_navigation_selection_kind = "terrain_surface_detail_profile"
	_navigation_selection_id = duplicate_id
	_refresh_db_status()
	_refresh_catalog_views()
	_select_terrain_tab("Surface Details")
	_load_surface_detail_profile_into_form(duplicate_id)
	_refresh_terrain_panel()
	_append_report("Cloned surface detail profile %s -> %s." % [source_id, duplicate_id])


func _refresh_scatter_family_panel(domain: String) -> void:
	if _scatter_family_panel == null:
		return
	_scatter_family_domain = domain
	var editing_mesh := _navigation_selection_kind == "scatter_mesh_profile" and not _selected_scatter_mesh_profile_id.is_empty()
	_set_scatter_parameter_sheet_visible(editing_mesh)
	if _scatter_family_title_label != null:
		_scatter_family_title_label.text = ("Vegetation Mesh Entry" if domain == "vegetation" else "Rock Mesh Entry") if editing_mesh else ("Vegetation Families" if domain == "vegetation" else "Rock Families")
	var status: Dictionary = _database_service.call("refresh_status") if _database_service != null else {}
	if not bool(status.get("schema_ready", false)):
		_clear_scatter_family_form(false)
		if _scatter_family_detail_text != null:
			_scatter_family_detail_text.text = "Initialize the authoring database to edit scatter families."
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var selected_family_id := _selected_vegetation_family_id if domain == "vegetation" else _selected_rock_family_id
	var rows: Array = repo.call("list_vegetation_families", 64) if domain == "vegetation" else repo.call("list_rock_families", 64)
	_refresh_scatter_semantic_surface_controls(repo)
	var id_key := "vegetation_family_id" if domain == "vegetation" else "rock_family_id"
	if selected_family_id.is_empty() and not rows.is_empty() and rows[0] is Dictionary:
		selected_family_id = String((rows[0] as Dictionary).get(id_key, ""))
		if domain == "vegetation":
			_selected_vegetation_family_id = selected_family_id
		else:
			_selected_rock_family_id = selected_family_id
	var row: Dictionary = {}
	if not selected_family_id.is_empty():
		row = repo.call("get_vegetation_family", selected_family_id) if domain == "vegetation" else repo.call("get_rock_family", selected_family_id)
	_refresh_scatter_family_lod_options(repo, domain, String(row.get("default_lod_profile_id", "")))
	_refresh_scatter_mesh_lod_options(repo, domain, String(row.get("default_lod_profile_id", "")))
	if row.is_empty():
		_clear_scatter_family_form(false)
		_clear_scatter_mesh_form(false)
		if _scatter_family_detail_text != null:
			_scatter_family_detail_text.text = _build_scatter_family_list_text(rows, domain)
		return
	_load_scatter_family_into_form(row, domain)
	_refresh_scatter_mesh_options(repo, domain, selected_family_id)
	if _scatter_family_detail_text != null:
		var mesh_rows: Array = repo.call("list_scatter_mesh_profiles", domain, selected_family_id, 128)
		_scatter_family_detail_text.text = "%s\n\n%s\n\n%s" % [
			_build_scatter_family_detail_text(row, domain),
			_build_scatter_mesh_list_text(mesh_rows),
			_build_scatter_family_list_text(rows, domain),
		]


func _create_semantic_surface_check_list() -> ItemList:
	var list := ItemList.new()
	list.custom_minimum_size = Vector2(0, 96)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.select_mode = ItemList.SELECT_MULTI
	list.allow_reselect = true
	return list


func _create_metadata_check_list() -> ItemList:
	return _create_semantic_surface_check_list()


func _set_scatter_parameter_sheet_visible(editing_mesh: bool) -> void:
	if _scatter_family_sheet != null:
		_scatter_family_sheet.visible = not editing_mesh
	if _scatter_mesh_sheet != null:
		_scatter_mesh_sheet.visible = editing_mesh


func _refresh_scatter_semantic_surface_controls(repo: RefCounted) -> void:
	var rows: Array = []
	if repo != null:
		rows = repo.call("list_terrain_surface_profiles", 128, true)
	for option in [_scatter_family_associated_surface_option, _scatter_mesh_associated_surface_option]:
		_populate_semantic_surface_option(option, rows)
	for list in [
		_scatter_family_limit_surfaces_list,
		_scatter_mesh_limit_surfaces_list,
		_scatter_mesh_allowed_surfaces_list,
		_scatter_mesh_blocked_surfaces_list,
	]:
		_populate_semantic_surface_check_list(list, rows)


func _populate_semantic_surface_option(option: OptionButton, rows: Array) -> void:
	if option == null:
		return
	var previous := _option_button_selected_metadata(option)
	option.clear()
	option.add_item("SemSurf")
	option.set_item_metadata(0, "")
	var seen := {}
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var semantic_key := String(row.get("semantic_slot_key", "")).strip_edges()
		if semantic_key.is_empty():
			semantic_key = String(row.get("surface_profile_id", "")).strip_edges()
		if semantic_key.is_empty() or seen.has(semantic_key):
			continue
		seen[semantic_key] = true
		var label := "%s | %s" % [semantic_key, String(row.get("display_name", semantic_key))]
		var index := option.item_count
		option.add_item(label)
		option.set_item_metadata(index, semantic_key)
	if not previous.is_empty():
		_select_option_button_metadata(option, previous)


func _populate_semantic_surface_check_list(list: ItemList, rows: Array) -> void:
	if list == null:
		return
	var previous := _checked_item_list_metadata(list)
	list.clear()
	var seen := {}
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var semantic_key := String(row.get("semantic_slot_key", "")).strip_edges()
		if semantic_key.is_empty():
			semantic_key = String(row.get("surface_profile_id", "")).strip_edges()
		if semantic_key.is_empty() or seen.has(semantic_key):
			continue
		seen[semantic_key] = true
		var index := list.item_count
		list.add_item("%s | %s" % [semantic_key, String(row.get("display_name", semantic_key))])
		list.set_item_metadata(index, semantic_key)
		if semantic_key in previous:
			list.select(index, false)


func _populate_metadata_check_list(list: ItemList, values: PackedStringArray) -> void:
	if list == null:
		return
	var previous := _checked_item_list_metadata(list)
	list.clear()
	values.sort()
	for value_any in values:
		var value := String(value_any).strip_edges().to_lower()
		if value.is_empty():
			continue
		var index := list.item_count
		list.add_item(value.replace("_", " ").capitalize())
		list.set_item_metadata(index, value)
		if value in previous:
			list.select(index, false)


func _populate_environment_profile_check_list(list: ItemList, rows: Array, extra_ids: PackedStringArray = PackedStringArray()) -> void:
	if list == null:
		return
	var previous := _checked_item_list_metadata(list)
	list.clear()
	var seen := {}
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var environment_profile_id := String(row.get("environment_profile_id", "")).strip_edges()
		if environment_profile_id.is_empty() or seen.has(environment_profile_id):
			continue
		seen[environment_profile_id] = true
		var label := "%s | %s" % [environment_profile_id, String(row.get("display_name", environment_profile_id))]
		var temperature_band := String(row.get("temperature_band", "")).strip_edges()
		var humidity_band := String(row.get("humidity_band", "")).strip_edges()
		if not temperature_band.is_empty() or not humidity_band.is_empty():
			var qualifiers := PackedStringArray()
			if not temperature_band.is_empty():
				qualifiers.append(temperature_band)
			if not humidity_band.is_empty():
				qualifiers.append(humidity_band)
			label += " [%s]" % ", ".join(qualifiers)
		var index := list.item_count
		list.add_item(label)
		list.set_item_metadata(index, environment_profile_id)
		if environment_profile_id in previous:
			list.select(index, false)
	for extra_id_any in extra_ids:
		var extra_id := String(extra_id_any).strip_edges()
		if extra_id.is_empty() or seen.has(extra_id):
			continue
		seen[extra_id] = true
		var index := list.item_count
		list.add_item("%s | Legacy value" % extra_id)
		list.set_item_metadata(index, extra_id)
		if extra_id in previous:
			list.select(index, false)


func _checked_item_list_metadata(list: ItemList) -> Array:
	var values: Array = []
	if list == null:
		return values
	for index in range(list.item_count):
		if list.is_selected(index):
			var value := String(list.get_item_metadata(index)).strip_edges()
			if not value.is_empty():
				values.append(value)
	return values


func _set_checked_item_list_metadata(list: ItemList, values: Array) -> void:
	if list == null:
		return
	var lookup := {}
	for value_any in values:
		var value := String(value_any).strip_edges()
		if not value.is_empty():
			lookup[value] = true
	for index in range(list.item_count):
		var item_value := String(list.get_item_metadata(index)).strip_edges()
		if lookup.has(item_value):
			list.select(index, false)
		else:
			list.deselect(index)


func _first_csv_value_from_json_array(json_text: String) -> String:
	var values := _csv_array_from_text(_csv_text_from_json_array(json_text))
	return String(values[0]) if not values.is_empty() else ""


func _refresh_scatter_family_lod_options(repo: RefCounted, domain: String, selected_lod_profile_id: String) -> void:
	if _scatter_family_lod_option == null:
		return
	_scatter_family_lod_option.clear()
	_scatter_family_lod_option.add_item("LOD Profile")
	_scatter_family_lod_option.set_item_metadata(0, "")
	if repo == null:
		return
	var rows: Array = repo.call("list_scatter_lod_profiles", domain, 128)
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var item_index := _scatter_family_lod_option.item_count
		var profile_id := String(row.get("lod_profile_id", ""))
		_scatter_family_lod_option.add_item("%s | %s" % [String(row.get("family_key", "")), String(row.get("display_name", profile_id))])
		_scatter_family_lod_option.set_item_metadata(item_index, profile_id)
	if selected_lod_profile_id.strip_edges().is_empty():
		if _scatter_family_lod_option.item_count > 1:
			_scatter_family_lod_option.select(1)
		return
	_select_option_button_metadata(_scatter_family_lod_option, selected_lod_profile_id)


func _refresh_scatter_mesh_lod_options(repo: RefCounted, domain: String, selected_lod_profile_id: String) -> void:
	if _scatter_mesh_lod_option == null:
		return
	_scatter_mesh_lod_option.clear()
	_scatter_mesh_lod_option.add_item("LOD Profile")
	_scatter_mesh_lod_option.set_item_metadata(0, "")
	if repo == null:
		return
	var rows: Array = repo.call("list_scatter_lod_profiles", domain, 128)
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var item_index := _scatter_mesh_lod_option.item_count
		var profile_id := String(row.get("lod_profile_id", ""))
		_scatter_mesh_lod_option.add_item("%s | %s" % [String(row.get("family_key", "")), String(row.get("display_name", profile_id))])
		_scatter_mesh_lod_option.set_item_metadata(item_index, profile_id)
	_select_option_button_metadata(_scatter_mesh_lod_option, selected_lod_profile_id)


func _refresh_scatter_mesh_options(repo: RefCounted, domain: String, family_id: String) -> void:
	if _scatter_mesh_option == null:
		return
	_scatter_mesh_option.clear()
	_scatter_mesh_option.add_item("Scatter Mesh Slot")
	_scatter_mesh_option.set_item_metadata(0, "")
	if repo == null or family_id.strip_edges().is_empty():
		_clear_scatter_mesh_form(false)
		return
	var rows: Array = repo.call("list_scatter_mesh_profiles", domain, family_id, 128)
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var item_index := _scatter_mesh_option.item_count
		var profile_id := String(row.get("scatter_mesh_profile_id", ""))
		var scene_path := String(row.get("scene_path", "")).strip_edges()
		var label := "%s | %s" % [String(row.get("display_name", profile_id)), "empty" if scene_path.is_empty() else scene_path.get_file()]
		_scatter_mesh_option.add_item(label)
		_scatter_mesh_option.set_item_metadata(item_index, profile_id)
	if rows.is_empty():
		_clear_scatter_mesh_form(false)
		return
	if _selected_scatter_mesh_profile_id.is_empty():
		_clear_scatter_mesh_form(false)
		return
	_select_option_button_metadata(_scatter_mesh_option, _selected_scatter_mesh_profile_id)
	_load_scatter_mesh_profile_into_form(_selected_scatter_mesh_profile_id)


func _scatter_mesh_slot_selected(index: int) -> void:
	if _scatter_mesh_option == null or index < 0 or index >= _scatter_mesh_option.item_count:
		return
	_selected_scatter_mesh_profile_id = String(_scatter_mesh_option.get_item_metadata(index))
	_load_scatter_mesh_profile_into_form(_selected_scatter_mesh_profile_id)


func _load_scatter_family_into_form(row: Dictionary, domain: String) -> void:
	var id_key := "vegetation_family_id" if domain == "vegetation" else "rock_family_id"
	if _scatter_family_id_input != null:
		_scatter_family_id_input.text = String(row.get(id_key, ""))
	if _scatter_family_key_input != null:
		_scatter_family_key_input.text = String(row.get("family_key", ""))
	if _scatter_family_name_input != null:
		_scatter_family_name_input.text = String(row.get("display_name", ""))
	_select_option_button_metadata(_scatter_family_associated_surface_option, _first_csv_value_from_json_array(String(row.get("associated_semantic_surfaces_json", "[]"))))
	_set_checked_item_list_metadata(_scatter_family_limit_surfaces_list, _csv_array_from_text(_csv_text_from_json_array(String(row.get("limit_semantic_surfaces_json", "[]")))))
	if _scatter_family_auto_check != null:
		_scatter_family_auto_check.button_pressed = bool(row.get("auto_scatter_enabled", false))
	if _scatter_family_seed_input != null:
		_scatter_family_seed_input.value = float(int(row.get("deterministic_seed", 0)))
	if _scatter_family_status_option != null:
		_select_option_button_metadata(_scatter_family_status_option, String(row.get("status", "draft")))
	if _scatter_family_notes_input != null:
		_scatter_family_notes_input.text = String(row.get("notes", ""))
	_select_option_button_metadata(_scatter_family_lod_option, String(row.get("default_lod_profile_id", "")))


func _load_scatter_mesh_profile_into_form(scatter_mesh_profile_id: String) -> void:
	if _database_service == null:
		return
	var normalized_id := scatter_mesh_profile_id.strip_edges()
	if normalized_id.is_empty():
		_clear_scatter_mesh_form(false)
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_scatter_mesh_profile", normalized_id)
	if row.is_empty():
		_clear_scatter_mesh_form(false)
		return
	_selected_scatter_mesh_profile_id = normalized_id
	if _scatter_mesh_id_input != null:
		_scatter_mesh_id_input.text = String(row.get("scatter_mesh_profile_id", ""))
	if _scatter_mesh_name_input != null:
		_scatter_mesh_name_input.text = String(row.get("display_name", ""))
	_set_scatter_mesh_scene_path(String(row.get("scene_path", "")))
	_select_option_button_metadata(_scatter_mesh_associated_surface_option, _first_csv_value_from_json_array(String(row.get("associated_semantic_surfaces_json", "[]"))))
	_set_checked_item_list_metadata(_scatter_mesh_limit_surfaces_list, _csv_array_from_text(_csv_text_from_json_array(String(row.get("limit_semantic_surfaces_json", "[]")))))
	_set_checked_item_list_metadata(_scatter_mesh_allowed_surfaces_list, _csv_array_from_text(_csv_text_from_json_array(String(row.get("allowed_semantic_surfaces_json", "[]")))))
	_set_checked_item_list_metadata(_scatter_mesh_blocked_surfaces_list, _csv_array_from_text(_csv_text_from_json_array(String(row.get("blocked_semantic_surfaces_json", "[]")))))
	if _scatter_mesh_auto_check != null:
		_scatter_mesh_auto_check.button_pressed = bool(row.get("auto_scatter_enabled", false))
	if _scatter_mesh_seed_input != null:
		_scatter_mesh_seed_input.value = float(int(row.get("deterministic_seed", 0)))
	if _scatter_mesh_density_input != null:
		_scatter_mesh_density_input.value = float(row.get("density_per_square_meter", 0.0))
	if _scatter_mesh_min_scale_input != null:
		_scatter_mesh_min_scale_input.value = float(row.get("min_scale", 1.0))
	if _scatter_mesh_max_scale_input != null:
		_scatter_mesh_max_scale_input.value = float(row.get("max_scale", 1.0))
	if _scatter_mesh_horizontal_jitter_input != null:
		_scatter_mesh_horizontal_jitter_input.value = float(row.get("horizontal_jitter_m", 0.0))
	if _scatter_mesh_vertical_jitter_input != null:
		_scatter_mesh_vertical_jitter_input.value = float(row.get("vertical_jitter_m", 0.0))
	if _scatter_mesh_pitch_jitter_input != null:
		_scatter_mesh_pitch_jitter_input.value = float(row.get("pitch_jitter_degrees", 0.0))
	if _scatter_mesh_yaw_jitter_input != null:
		_scatter_mesh_yaw_jitter_input.value = float(row.get("yaw_jitter_degrees", 15.0))
	if _scatter_mesh_roll_jitter_input != null:
		_scatter_mesh_roll_jitter_input.value = float(row.get("roll_jitter_degrees", 0.0))
	if _scatter_mesh_slope_min_input != null:
		_scatter_mesh_slope_min_input.value = float(row.get("slope_min_degrees", 0.0))
	if _scatter_mesh_slope_max_input != null:
		_scatter_mesh_slope_max_input.value = float(row.get("slope_max_degrees", 90.0))
	if _scatter_mesh_height_min_input != null:
		_scatter_mesh_height_min_input.value = float(row.get("height_min", -100000.0))
	if _scatter_mesh_height_max_input != null:
		_scatter_mesh_height_max_input.value = float(row.get("height_max", 100000.0))
	if _scatter_mesh_status_option != null:
		_select_option_button_metadata(_scatter_mesh_status_option, String(row.get("status", "draft")))
	if _scatter_mesh_notes_input != null:
		_scatter_mesh_notes_input.text = String(row.get("notes", ""))
	_select_option_button_metadata(_scatter_mesh_lod_option, String(row.get("lod_profile_id", "")))


func _save_scatter_mesh_profile_pressed() -> void:
	if _database_service == null:
		return
	var domain := _scatter_family_domain
	if not (domain in ["vegetation", "rocks"]):
		domain = "rocks" if _active_module == "Rocks" else "vegetation"
	var family_id := _scatter_family_id_input.text.strip_edges() if _scatter_family_id_input != null else ""
	var mesh_id := _scatter_mesh_id_input.text.strip_edges() if _scatter_mesh_id_input != null else ""
	var display_name := _scatter_mesh_name_input.text.strip_edges() if _scatter_mesh_name_input != null else ""
	if mesh_id.is_empty() or family_id.is_empty() or display_name.is_empty():
		_append_report("Scatter mesh save skipped: mesh slot id, family id, and display name are required.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var scene_path := _scatter_mesh_scene_path_input.text.strip_edges() if _scatter_mesh_scene_path_input != null else ""
	var profile_metadata := _scatter_mesh_profile_metadata(domain, family_id, display_name, scene_path)
	var result: Dictionary = repo.call(
		"upsert_scatter_mesh_profile",
		mesh_id,
		domain,
		family_id,
		display_name,
		scene_path,
		_single_metadata_array(_option_button_selected_metadata(_scatter_mesh_associated_surface_option)),
		_checked_item_list_metadata(_scatter_mesh_limit_surfaces_list),
		_checked_item_list_metadata(_scatter_mesh_allowed_surfaces_list),
		_checked_item_list_metadata(_scatter_mesh_blocked_surfaces_list),
		_scatter_mesh_auto_check.button_pressed if _scatter_mesh_auto_check != null else true,
		int(_scatter_mesh_seed_input.value) if _scatter_mesh_seed_input != null else 0,
		float(_scatter_mesh_density_input.value) if _scatter_mesh_density_input != null else 0.0,
		float(_scatter_mesh_min_scale_input.value) if _scatter_mesh_min_scale_input != null else 1.0,
		float(_scatter_mesh_max_scale_input.value) if _scatter_mesh_max_scale_input != null else 1.0,
		float(_scatter_mesh_horizontal_jitter_input.value) if _scatter_mesh_horizontal_jitter_input != null else 0.0,
		float(_scatter_mesh_vertical_jitter_input.value) if _scatter_mesh_vertical_jitter_input != null else 0.0,
		float(_scatter_mesh_pitch_jitter_input.value) if _scatter_mesh_pitch_jitter_input != null else 0.0,
		float(_scatter_mesh_yaw_jitter_input.value) if _scatter_mesh_yaw_jitter_input != null else 15.0,
		float(_scatter_mesh_roll_jitter_input.value) if _scatter_mesh_roll_jitter_input != null else 0.0,
		float(_scatter_mesh_slope_min_input.value) if _scatter_mesh_slope_min_input != null else 0.0,
		float(_scatter_mesh_slope_max_input.value) if _scatter_mesh_slope_max_input != null else 90.0,
		float(_scatter_mesh_height_min_input.value) if _scatter_mesh_height_min_input != null else -100000.0,
		float(_scatter_mesh_height_max_input.value) if _scatter_mesh_height_max_input != null else 100000.0,
		_option_button_selected_metadata(_scatter_mesh_lod_option),
		String(profile_metadata.get("pass_role", "")),
		String(profile_metadata.get("major_group", "")),
		profile_metadata.get("bbox_size", [0.0, 0.0, 0.0]),
		float(profile_metadata.get("bbox_longest_axis_m", 0.0)),
		String(profile_metadata.get("size_band", "")),
		String(profile_metadata.get("manual_size_override", "")),
		String(profile_metadata.get("placement_mode", "")),
		profile_metadata.get("compatible_density_bands", []),
		profile_metadata.get("compatible_state_layers", []),
		_scatter_mesh_notes_input.text.strip_edges() if _scatter_mesh_notes_input != null else "",
		_option_button_selected_metadata(_scatter_mesh_status_option)
	)
	if not bool(result.get("ok", false)):
		_append_report("Scatter mesh save failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_scatter_mesh_profile_id = mesh_id
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_scatter_family_panel(domain)
	_append_report("Saved scatter mesh slot %s." % mesh_id)


func _use_filesystem_selection_for_scatter_mesh_pressed() -> void:
	var selection := _get_filesystem_selection()
	if selection.is_empty():
		_append_report("Scatter mesh path update skipped: select a scene/resource in the FileSystem dock first.")
		return
	var selected_path := String(selection[0]).strip_edges()
	if selected_path.is_empty():
		return
	_set_scatter_mesh_scene_path(selected_path)


func _scatter_mesh_scene_resource_changed(resource: Resource) -> void:
	if resource == null:
		return
	_set_scatter_mesh_scene_path(resource.resource_path)


func _set_scatter_mesh_scene_path(path: String) -> void:
	var normalized := path.strip_edges()
	if _scatter_mesh_scene_path_input != null:
		_scatter_mesh_scene_path_input.text = normalized
	if _scatter_mesh_scene_resource_picker == null:
		return
	if normalized.is_empty():
		_scatter_mesh_scene_resource_picker.edited_resource = null
		return
	var resource := ResourceLoader.load(normalized)
	if resource is PackedScene:
		_scatter_mesh_scene_resource_picker.edited_resource = resource


func _duplicate_selected_scatter_mesh_profile_pressed() -> void:
	if _database_service == null:
		return
	var source_id := _selected_scatter_mesh_profile_id.strip_edges()
	if source_id.is_empty():
		_append_report("Scatter mesh duplicate skipped: select a mesh entry first.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var source: Dictionary = repo.call("get_scatter_mesh_profile", source_id)
	if source.is_empty():
		_append_report("Scatter mesh duplicate skipped: source entry was not found.")
		return
	var duplicate_id := _next_duplicate_scatter_mesh_profile_id(repo, source_id)
	var source_name := String(source.get("display_name", source_id)).strip_edges()
	var duplicate_name := "Copy of %s" % (source_name if not source_name.is_empty() else source_id)
	var duplicate_scene_path := String(source.get("scene_path", "")).strip_edges()
	var profile_metadata := _scatter_mesh_profile_metadata(
		String(source.get("domain", "")),
		String(source.get("family_id", "")),
		duplicate_name,
		duplicate_scene_path
	)
	var result: Dictionary = repo.call(
		"upsert_scatter_mesh_profile",
		duplicate_id,
		String(source.get("domain", "")),
		String(source.get("family_id", "")),
		duplicate_name,
		duplicate_scene_path,
		_json_array_values(String(source.get("associated_semantic_surfaces_json", "[]"))),
		_json_array_values(String(source.get("limit_semantic_surfaces_json", "[]"))),
		_json_array_values(String(source.get("allowed_semantic_surfaces_json", "[]"))),
		_json_array_values(String(source.get("blocked_semantic_surfaces_json", "[]"))),
		bool(source.get("auto_scatter_enabled", true)),
		int(source.get("deterministic_seed", 0)) + 1,
		float(source.get("density_per_square_meter", 0.0)),
		float(source.get("min_scale", 1.0)),
		float(source.get("max_scale", 1.0)),
		float(source.get("horizontal_jitter_m", 0.0)),
		float(source.get("vertical_jitter_m", 0.0)),
		float(source.get("pitch_jitter_degrees", 0.0)),
		float(source.get("yaw_jitter_degrees", 15.0)),
		float(source.get("roll_jitter_degrees", 0.0)),
		float(source.get("slope_min_degrees", 0.0)),
		float(source.get("slope_max_degrees", 90.0)),
		float(source.get("height_min", -100000.0)),
		float(source.get("height_max", 100000.0)),
		String(source.get("lod_profile_id", "")),
		String(source.get("pass_role", String(profile_metadata.get("pass_role", "")))),
		String(source.get("major_group", String(profile_metadata.get("major_group", "")))),
		_json_array_values(String(source.get("bbox_size_json", JSON.stringify(profile_metadata.get("bbox_size", [0.0, 0.0, 0.0]))))),
		float(source.get("bbox_longest_axis_m", float(profile_metadata.get("bbox_longest_axis_m", 0.0)))),
		String(source.get("size_band", String(profile_metadata.get("size_band", "")))),
		String(source.get("manual_size_override", String(profile_metadata.get("manual_size_override", "")))),
		String(source.get("placement_mode", String(profile_metadata.get("placement_mode", "")))),
		_json_array_values(String(source.get("compatible_density_bands_json", JSON.stringify(profile_metadata.get("compatible_density_bands", []))))),
		_json_array_values(String(source.get("compatible_state_layers_json", JSON.stringify(profile_metadata.get("compatible_state_layers", []))))),
		"Duplicated from scatter mesh entry %s." % source_id,
		String(source.get("status", "draft"))
	)
	if not bool(result.get("ok", false)):
		_append_report("Scatter mesh duplicate failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_scatter_mesh_profile_id = duplicate_id
	_navigation_selection_kind = "scatter_mesh_profile"
	_navigation_selection_id = duplicate_id
	var domain := String(source.get("domain", "vegetation"))
	if domain == "rocks":
		_selected_rock_family_id = String(source.get("family_id", ""))
	else:
		_selected_vegetation_family_id = String(source.get("family_id", ""))
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_scatter_family_panel(domain)
	_append_report("Duplicated scatter mesh entry %s -> %s." % [source_id, duplicate_id])


func _setup_scatter_mesh_slot_pressed() -> void:
	if _database_service == null:
		return
	var context := _current_scatter_family_context()
	if context.is_empty():
		_append_report("Scatter mesh setup skipped: select or save a vegetation/rock family first.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var rows: Array = repo.call("list_scatter_mesh_profiles", String(context.get("domain", "")), String(context.get("family_id", "")), 256)
	var slot_number := rows.size() + 1
	var mesh_id := _next_scatter_mesh_profile_id(repo, context, "")
	var display_name := "%s Mesh Slot %02d" % [String(context.get("display_name", "Scatter")), slot_number]
	var result: Dictionary = _upsert_scatter_mesh_from_context(
		repo,
		context,
		mesh_id,
		display_name,
		"",
		int(context.get("deterministic_seed", 0)) + slot_number
	)
	if not bool(result.get("ok", false)):
		_append_report("Scatter mesh setup failed: %s" % String(result.get("error", "Unknown error.")))
		return
	_selected_scatter_mesh_profile_id = mesh_id
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_scatter_family_panel(String(context.get("domain", "")))
	_append_report("Created empty scatter mesh slot %s for %s." % [mesh_id, String(context.get("family_id", ""))])


func _capture_filesystem_selection_as_scatter_meshes_pressed() -> void:
	if _database_service == null:
		return
	var context := _current_scatter_family_context()
	if context.is_empty():
		_append_report("Scatter mesh capture skipped: select or save a vegetation/rock family first.")
		return
	var selection := _get_filesystem_selection()
	if selection.is_empty():
		_append_report("Scatter mesh capture skipped: select scene/resource files in the FileSystem dock first.")
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var imported_count := 0
	var skipped_count := 0
	var failed_count := 0
	var last_mesh_id := ""
	for selected_any in selection:
		var selected_path := String(selected_any).strip_edges()
		if not _is_scatter_mesh_candidate_path(selected_path):
			skipped_count += 1
			continue
		var mesh_id := _next_scatter_mesh_profile_id(repo, context, selected_path)
		var display_name := selected_path.get_file().get_basename().replace("_", " ").capitalize()
		var result: Dictionary = _upsert_scatter_mesh_from_context(
			repo,
			context,
			mesh_id,
			display_name,
			selected_path,
			int(context.get("deterministic_seed", 0)) + imported_count + 1
		)
		if bool(result.get("ok", false)):
			imported_count += 1
			last_mesh_id = mesh_id
		else:
			failed_count += 1
	if not last_mesh_id.is_empty():
		_selected_scatter_mesh_profile_id = last_mesh_id
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_scatter_family_panel(String(context.get("domain", "")))
	_append_report(
		"Scatter mesh capture complete for %s: %d captured, %d skipped, %d failed." %
		[String(context.get("family_id", "")), imported_count, skipped_count, failed_count]
	)


func _current_scatter_family_context() -> Dictionary:
	var domain := _scatter_family_domain
	if not (domain in ["vegetation", "rocks"]):
		domain = "rocks" if _active_module == "Rocks" else "vegetation"
	var family_id := _scatter_family_id_input.text.strip_edges() if _scatter_family_id_input != null else ""
	var family_key := _scatter_family_key_input.text.strip_edges() if _scatter_family_key_input != null else ""
	var display_name := _scatter_family_name_input.text.strip_edges() if _scatter_family_name_input != null else ""
	if family_id.is_empty() or family_key.is_empty() or display_name.is_empty():
		return {}
	var associated_surfaces := _single_metadata_array(_option_button_selected_metadata(_scatter_family_associated_surface_option))
	var limit_surfaces := _checked_item_list_metadata(_scatter_family_limit_surfaces_list)
	if limit_surfaces.is_empty() and not associated_surfaces.is_empty():
		limit_surfaces = associated_surfaces.duplicate()
	var defaults := _scatter_mesh_defaults_for_family(family_key)
	return {
		"domain": domain,
		"family_id": family_id,
		"family_key": family_key,
		"display_name": display_name,
		"associated_surfaces": associated_surfaces,
		"limit_surfaces": limit_surfaces,
		"allowed_surfaces": limit_surfaces.duplicate(),
		"auto_scatter_enabled": _scatter_family_auto_check.button_pressed if _scatter_family_auto_check != null else true,
		"deterministic_seed": int(_scatter_family_seed_input.value) if _scatter_family_seed_input != null else 0,
		"lod_profile_id": _option_button_selected_metadata(_scatter_family_lod_option),
		"density_per_square_meter": float(defaults.get("density_per_square_meter", 0.0)),
		"min_scale": float(defaults.get("min_scale", 1.0)),
		"max_scale": float(defaults.get("max_scale", 1.0)),
		"horizontal_jitter_m": float(defaults.get("horizontal_jitter_m", 0.0)),
		"vertical_jitter_m": float(defaults.get("vertical_jitter_m", 0.0)),
		"pitch_jitter_degrees": float(defaults.get("pitch_jitter_degrees", 0.0)),
		"yaw_jitter_degrees": float(defaults.get("yaw_jitter_degrees", 15.0)),
		"roll_jitter_degrees": float(defaults.get("roll_jitter_degrees", 0.0)),
		"slope_min_degrees": float(defaults.get("slope_min_degrees", 0.0)),
		"slope_max_degrees": float(defaults.get("slope_max_degrees", 90.0)),
	}


func _next_scatter_mesh_profile_id(repo: RefCounted, context: Dictionary, scene_path: String) -> String:
	var family_key := _stable_id_fragment(String(context.get("family_key", "scatter")))
	var normalized_scene := scene_path.strip_edges()
	if not normalized_scene.is_empty():
		return "scatter_mesh_%s_%s" % [family_key, _stable_id_fragment(normalized_scene.get_file().get_basename())]
	var family_id := String(context.get("family_id", ""))
	var index := 1
	while index < 10000:
		var candidate := "scatter_mesh_%s_%02d" % [family_key, index]
		var existing: Dictionary = repo.call("get_scatter_mesh_profile", candidate) if repo != null else {}
		if existing.is_empty() or String(existing.get("family_id", "")) == family_id:
			if existing.is_empty():
				return candidate
		index += 1
	return "scatter_mesh_%s_%s" % [family_key, str(Time.get_unix_time_from_system()).replace(".", "_")]


func _next_duplicate_scatter_mesh_profile_id(repo: RefCounted, source_id: String) -> String:
	var base_id := "%s_copy" % _stable_id_fragment(source_id)
	for index in range(1, 10000):
		var candidate := "%s_%02d" % [base_id, index]
		var existing: Dictionary = repo.call("get_scatter_mesh_profile", candidate) if repo != null else {}
		if existing.is_empty():
			return candidate
	return "%s_%s" % [base_id, str(Time.get_unix_time_from_system()).replace(".", "_")]


func _scatter_mesh_profile_metadata(domain: String, family_id: String, display_name: String, scene_path: String) -> Dictionary:
	var out := {
		"pass_role": "",
		"major_group": "",
		"bbox_size": [0.0, 0.0, 0.0],
		"bbox_longest_axis_m": 0.0,
		"size_band": "",
		"manual_size_override": "",
		"placement_mode": "",
		"compatible_density_bands": [],
		"compatible_state_layers": [],
	}
	var normalized_domain := domain.strip_edges().to_lower()
	var normalized_family := family_id.strip_edges().to_lower()
	var label_haystack := "%s %s %s" % [normalized_domain, normalized_family, display_name.strip_edges().to_lower()]
	if normalized_domain == "rocks":
		out["pass_role"] = "rock_scatter_persistent"
		out["compatible_density_bands"] = ["sparse", "dense"]
		out["compatible_state_layers"] = ["rock", "cliff_candidate"]
		if label_haystack.contains("cliff"):
			out["major_group"] = "cliff"
			out["placement_mode"] = "cliff"
		elif label_haystack.contains("full") or label_haystack.contains("formation") or normalized_family.contains("big_rock"):
			out["major_group"] = "full_rock"
			out["placement_mode"] = "full_rock"
		else:
			out["major_group"] = "half_rock"
			out["placement_mode"] = "half_rock"
	elif normalized_family.contains("tree"):
		out["pass_role"] = "tree_scatter_persistent"
		out["major_group"] = "tree"
		out["placement_mode"] = "tree"
		out["compatible_density_bands"] = ["sparse", "dense"]
		out["compatible_state_layers"] = ["base", "snow"]
	elif normalized_family.contains("grass"):
		out["pass_role"] = "runtime_grass"
		out["major_group"] = "grass"
		out["placement_mode"] = "runtime_grass"
		out["compatible_density_bands"] = ["sparse", "dense"]
		out["compatible_state_layers"] = ["base"]
	else:
		out["pass_role"] = "ground_foliage_persistent"
		out["major_group"] = "ground_foliage"
		out["placement_mode"] = "ground_foliage"
		out["compatible_density_bands"] = ["barren", "sparse", "dense"]
		out["compatible_state_layers"] = ["base", "snow"]
	var bbox_report := _measure_scatter_scene_bbox(scene_path)
	if not bbox_report.is_empty():
		var bbox_size_any: Variant = bbox_report.get("size", Vector3.ZERO)
		var bbox_size: Vector3 = bbox_size_any if bbox_size_any is Vector3 else Vector3.ZERO
		var longest := maxf(bbox_size.x, maxf(bbox_size.y, bbox_size.z))
		out["bbox_size"] = [bbox_size.x, bbox_size.y, bbox_size.z]
		out["bbox_longest_axis_m"] = longest
		out["size_band"] = _scatter_size_band_for_longest_axis(longest)
	return out


func _surface_detail_pass_metadata(placement_mode: String, palette_category: String, semantic_slot_key: String) -> Dictionary:
	var normalized_placement_mode := placement_mode.strip_edges().to_lower()
	var normalized_category := palette_category.strip_edges().to_lower()
	var normalized_semantic := semantic_slot_key.strip_edges().to_lower()
	var pass_role := "ground_foliage_persistent"
	if normalized_category == "grass" or normalized_semantic == "grass":
		pass_role = "runtime_grass"
	elif normalized_category in ["rocks_small_medium", "rocks_large_cliff"] or normalized_semantic == "rock":
		pass_role = "rock_scatter_persistent"
	elif normalized_category == "tree":
		pass_role = "tree_scatter_persistent"
	elif normalized_placement_mode == "transient_surface_detail":
		pass_role = "runtime_grass" if normalized_category == "grass" else "ground_foliage_persistent"
	var density_band_filter: Array = ["barren", "sparse", "dense"]
	if pass_role in ["runtime_grass", "rock_scatter_persistent", "tree_scatter_persistent"]:
		density_band_filter = ["sparse", "dense"]
	var derived_state_filter: Array = []
	if normalized_category in ["wetland", "underwater"] or normalized_semantic in ["wetland", "water_edge"]:
		derived_state_filter = ["wetland"]
	elif pass_role == "rock_scatter_persistent":
		derived_state_filter = ["rock", "cliff_candidate"]
	return {
		"pass_role": pass_role,
		"density_band_filter": density_band_filter,
		"derived_state_filter": derived_state_filter,
	}


func _scatter_size_band_for_longest_axis(longest_axis_m: float) -> String:
	if longest_axis_m <= 0.0:
		return ""
	if longest_axis_m < 3.0:
		return "small"
	if longest_axis_m <= 15.0:
		return "medium"
	return "large"


func _measure_scatter_scene_bbox(scene_path: String) -> Dictionary:
	var normalized_path := scene_path.strip_edges()
	if normalized_path.is_empty():
		return {}
	var resource := ResourceLoader.load(normalized_path)
	if not (resource is PackedScene):
		return {}
	var instance := (resource as PackedScene).instantiate()
	if instance == null:
		return {}
	var report := _collect_scatter_node_mesh_aabb(instance, Transform3D.IDENTITY)
	instance.free()
	return report


func _collect_scatter_node_mesh_aabb(node: Node, parent_transform: Transform3D) -> Dictionary:
	var current_transform := parent_transform
	if node is Node3D:
		current_transform = parent_transform * (node as Node3D).transform
	var has_bounds := false
	var merged := AABB()
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		if mesh != null:
			merged = _transform_scatter_aabb(current_transform, mesh.get_aabb())
			has_bounds = true
	for child_any in node.get_children():
		if not (child_any is Node):
			continue
		var child_report := _collect_scatter_node_mesh_aabb(child_any as Node, current_transform)
		if not bool(child_report.get("has_bounds", false)):
			continue
		var child_aabb_any: Variant = child_report.get("aabb", AABB())
		if not (child_aabb_any is AABB):
			continue
		var child_aabb := child_aabb_any as AABB
		if not has_bounds:
			merged = child_aabb
			has_bounds = true
		else:
			merged = merged.merge(child_aabb)
	return {
		"has_bounds": has_bounds,
		"aabb": merged,
		"size": merged.size if has_bounds else Vector3.ZERO,
	}


func _transform_scatter_aabb(transform: Transform3D, aabb: AABB) -> AABB:
	var points := [
		aabb.position,
		aabb.position + Vector3(aabb.size.x, 0.0, 0.0),
		aabb.position + Vector3(0.0, aabb.size.y, 0.0),
		aabb.position + Vector3(0.0, 0.0, aabb.size.z),
		aabb.position + Vector3(aabb.size.x, aabb.size.y, 0.0),
		aabb.position + Vector3(aabb.size.x, 0.0, aabb.size.z),
		aabb.position + Vector3(0.0, aabb.size.y, aabb.size.z),
		aabb.position + aabb.size,
	]
	var transformed_points: Array[Vector3] = []
	for point in points:
		transformed_points.append(transform * point)
	var merged := AABB(transformed_points[0], Vector3.ZERO)
	for index in range(1, transformed_points.size()):
		merged = merged.expand(transformed_points[index])
	return merged


func _upsert_scatter_mesh_from_context(
	repo: RefCounted,
	context: Dictionary,
	mesh_id: String,
	display_name: String,
	scene_path: String,
	deterministic_seed: int
) -> Dictionary:
	if repo == null:
		return {"ok": false, "error": "Biome repository unavailable.", "scatter_mesh_profile_id": mesh_id}
	var scene_metadata := _scatter_mesh_profile_metadata(
		String(context.get("domain", "")),
		String(context.get("family_id", "")),
		display_name,
		scene_path
	)
	return repo.call(
		"upsert_scatter_mesh_profile",
		mesh_id,
		String(context.get("domain", "")),
		String(context.get("family_id", "")),
		display_name,
		scene_path,
		context.get("associated_surfaces", []),
		context.get("limit_surfaces", []),
		context.get("allowed_surfaces", []),
		[],
		bool(context.get("auto_scatter_enabled", true)),
		deterministic_seed,
		float(context.get("density_per_square_meter", 0.0)),
		float(context.get("min_scale", 1.0)),
		float(context.get("max_scale", 1.0)),
		float(context.get("horizontal_jitter_m", 0.0)),
		float(context.get("vertical_jitter_m", 0.0)),
		float(context.get("pitch_jitter_degrees", 0.0)),
		float(context.get("yaw_jitter_degrees", 15.0)),
		float(context.get("roll_jitter_degrees", 0.0)),
		float(context.get("slope_min_degrees", 0.0)),
		float(context.get("slope_max_degrees", 90.0)),
		-100000.0,
		100000.0,
		String(context.get("lod_profile_id", "")),
		String(scene_metadata.get("pass_role", "")),
		String(scene_metadata.get("major_group", "")),
		scene_metadata.get("bbox_size", [0.0, 0.0, 0.0]),
		float(scene_metadata.get("bbox_longest_axis_m", 0.0)),
		String(scene_metadata.get("size_band", "")),
		String(scene_metadata.get("manual_size_override", "")),
		String(scene_metadata.get("placement_mode", "")),
		scene_metadata.get("compatible_density_bands", []),
		scene_metadata.get("compatible_state_layers", []),
		"Captured from FileSystem selection." if not scene_path.strip_edges().is_empty() else "Empty draft scatter mesh slot created from family defaults.",
		"draft"
	)


func _is_scatter_mesh_candidate_path(path: String) -> bool:
	var normalized := path.strip_edges()
	if normalized.is_empty():
		return false
	var extension := normalized.get_extension().to_lower()
	if not (extension in ["tscn", "scn", "res", "tres"]):
		return false
	return ResourceLoader.exists(normalized) or FileAccess.file_exists(normalized)


func _scatter_mesh_defaults_for_family(family_key: String) -> Dictionary:
	var normalized := family_key.strip_edges().to_lower()
	if normalized == "grass":
		return {"density_per_square_meter": 1.0, "min_scale": 0.85, "max_scale": 1.2, "horizontal_jitter_m": 0.2, "vertical_jitter_m": 0.0, "pitch_jitter_degrees": 0.0, "yaw_jitter_degrees": 25.0, "roll_jitter_degrees": 0.0, "slope_min_degrees": 0.0, "slope_max_degrees": 45.0}
	if normalized == "bush":
		return {"density_per_square_meter": 0.08, "min_scale": 0.8, "max_scale": 1.25, "horizontal_jitter_m": 0.4, "vertical_jitter_m": 0.1, "pitch_jitter_degrees": 6.0, "yaw_jitter_degrees": 20.0, "roll_jitter_degrees": 4.0, "slope_min_degrees": 0.0, "slope_max_degrees": 40.0}
	if normalized == "tree":
		return {"density_per_square_meter": 0.025, "min_scale": 0.9, "max_scale": 1.35, "horizontal_jitter_m": 0.75, "vertical_jitter_m": 0.15, "pitch_jitter_degrees": 4.0, "yaw_jitter_degrees": 18.0, "roll_jitter_degrees": 3.0, "slope_min_degrees": 0.0, "slope_max_degrees": 65.0}
	if normalized == "stones":
		return {"density_per_square_meter": 0.16, "min_scale": 0.65, "max_scale": 1.15, "horizontal_jitter_m": 0.25, "vertical_jitter_m": 0.05, "pitch_jitter_degrees": 10.0, "yaw_jitter_degrees": 30.0, "roll_jitter_degrees": 10.0, "slope_min_degrees": 0.0, "slope_max_degrees": 55.0}
	if normalized == "small_rock":
		return {"density_per_square_meter": 0.08, "min_scale": 0.75, "max_scale": 1.2, "horizontal_jitter_m": 0.35, "vertical_jitter_m": 0.08, "pitch_jitter_degrees": 12.0, "yaw_jitter_degrees": 25.0, "roll_jitter_degrees": 12.0, "slope_min_degrees": 0.0, "slope_max_degrees": 60.0}
	if normalized == "medium_rock":
		return {"density_per_square_meter": 0.035, "min_scale": 0.85, "max_scale": 1.35, "horizontal_jitter_m": 0.55, "vertical_jitter_m": 0.1, "pitch_jitter_degrees": 14.0, "yaw_jitter_degrees": 22.0, "roll_jitter_degrees": 14.0, "slope_min_degrees": 0.0, "slope_max_degrees": 70.0}
	if normalized == "big_rock":
		return {"density_per_square_meter": 0.012, "min_scale": 0.9, "max_scale": 1.5, "horizontal_jitter_m": 0.8, "vertical_jitter_m": 0.12, "pitch_jitter_degrees": 16.0, "yaw_jitter_degrees": 18.0, "roll_jitter_degrees": 16.0, "slope_min_degrees": 0.0, "slope_max_degrees": 85.0}
	if normalized == "cliff":
		return {"density_per_square_meter": 0.006, "min_scale": 0.9, "max_scale": 1.4, "horizontal_jitter_m": 0.9, "vertical_jitter_m": 0.18, "pitch_jitter_degrees": 10.0, "yaw_jitter_degrees": 15.0, "roll_jitter_degrees": 10.0, "slope_min_degrees": 45.0, "slope_max_degrees": 90.0}
	return {"density_per_square_meter": 0.0, "min_scale": 1.0, "max_scale": 1.0, "horizontal_jitter_m": 0.0, "vertical_jitter_m": 0.0, "pitch_jitter_degrees": 0.0, "yaw_jitter_degrees": 15.0, "roll_jitter_degrees": 0.0, "slope_min_degrees": 0.0, "slope_max_degrees": 90.0}


func _json_array_values(json_text: String) -> Array:
	var normalized := json_text.strip_edges()
	if normalized.is_empty():
		return []
	var parsed: Variant = JSON.parse_string(normalized)
	if parsed is Array:
		return parsed as Array
	return _csv_array_from_text(normalized)


func _save_scatter_family_pressed() -> void:
	if _database_service == null:
		return
	var domain := _scatter_family_domain
	if not (domain in ["vegetation", "rocks"]):
		domain = "rocks" if _active_module == "Rocks" else "vegetation"
	var family_id := _scatter_family_id_input.text.strip_edges() if _scatter_family_id_input != null else ""
	var family_key := _scatter_family_key_input.text.strip_edges() if _scatter_family_key_input != null else ""
	var display_name := _scatter_family_name_input.text.strip_edges() if _scatter_family_name_input != null else ""
	if family_id.is_empty() or family_key.is_empty() or display_name.is_empty():
		_append_report("Scatter family save skipped: family id, key, and display name are required.")
		return
	var associated_surfaces := _single_metadata_array(_option_button_selected_metadata(_scatter_family_associated_surface_option))
	var limit_surfaces := _checked_item_list_metadata(_scatter_family_limit_surfaces_list)
	var auto_scatter := _scatter_family_auto_check.button_pressed if _scatter_family_auto_check != null else true
	var deterministic_seed := int(_scatter_family_seed_input.value) if _scatter_family_seed_input != null else 0
	var lod_profile_id := _option_button_selected_metadata(_scatter_family_lod_option)
	var notes := _scatter_family_notes_input.text.strip_edges() if _scatter_family_notes_input != null else ""
	var status_text := _option_button_selected_metadata(_scatter_family_status_option)
	var repo := BiomeRepositoryScript.new(_database_service)
	var result: Dictionary = {}
	if domain == "vegetation":
		result = repo.call(
			"upsert_vegetation_family",
			family_id,
			family_key,
			display_name,
			associated_surfaces,
			limit_surfaces,
			auto_scatter,
			deterministic_seed,
			lod_profile_id,
			notes,
			status_text
		)
	else:
		result = repo.call(
			"upsert_rock_family",
			family_id,
			family_key,
			display_name,
			associated_surfaces,
			limit_surfaces,
			auto_scatter,
			deterministic_seed,
			lod_profile_id,
			notes,
			status_text
		)
	if not bool(result.get("ok", false)):
		_append_report("Scatter family save failed: %s" % String(result.get("error", "Unknown error.")))
		return
	if domain == "vegetation":
		_selected_vegetation_family_id = family_id
		_navigation_selection_kind = "vegetation_family"
	else:
		_selected_rock_family_id = family_id
		_navigation_selection_kind = "rock_family"
	_navigation_selection_id = family_id
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_scatter_family_panel(domain)
	_append_report("Saved %s scatter family %s." % [domain, family_id])


func _clear_scatter_family_form(clear_selection: bool = true) -> void:
	if clear_selection:
		if _scatter_family_domain == "vegetation":
			_selected_vegetation_family_id = ""
		else:
			_selected_rock_family_id = ""
	if _scatter_family_id_input != null:
		_scatter_family_id_input.text = ""
	if _scatter_family_key_input != null:
		_scatter_family_key_input.text = ""
	if _scatter_family_name_input != null:
		_scatter_family_name_input.text = ""
	_select_option_button_metadata(_scatter_family_associated_surface_option, "")
	_set_checked_item_list_metadata(_scatter_family_limit_surfaces_list, [])
	if _scatter_family_auto_check != null:
		_scatter_family_auto_check.button_pressed = true
	if _scatter_family_seed_input != null:
		_scatter_family_seed_input.value = 0
	if _scatter_family_lod_option != null and _scatter_family_lod_option.item_count > 0:
		_scatter_family_lod_option.select(0)
	if _scatter_family_status_option != null:
		_select_option_button_metadata(_scatter_family_status_option, "draft")
	if _scatter_family_notes_input != null:
		_scatter_family_notes_input.text = ""
	if _scatter_family_detail_text != null and clear_selection:
		_scatter_family_detail_text.text = "Select a family from the left tree or create a new one."


func _clear_scatter_mesh_form(clear_selection: bool = true) -> void:
	if clear_selection:
		_selected_scatter_mesh_profile_id = ""
	if _scatter_mesh_option != null and _scatter_mesh_option.item_count > 0:
		_scatter_mesh_option.select(0)
	if _scatter_mesh_id_input != null:
		_scatter_mesh_id_input.text = ""
	if _scatter_mesh_name_input != null:
		_scatter_mesh_name_input.text = ""
	if _scatter_mesh_scene_path_input != null:
		_set_scatter_mesh_scene_path("")
	_select_option_button_metadata(_scatter_mesh_associated_surface_option, "")
	_set_checked_item_list_metadata(_scatter_mesh_limit_surfaces_list, [])
	_set_checked_item_list_metadata(_scatter_mesh_allowed_surfaces_list, [])
	_set_checked_item_list_metadata(_scatter_mesh_blocked_surfaces_list, [])
	if _scatter_mesh_auto_check != null:
		_scatter_mesh_auto_check.button_pressed = true
	if _scatter_mesh_seed_input != null:
		_scatter_mesh_seed_input.value = 0
	if _scatter_mesh_density_input != null:
		_scatter_mesh_density_input.value = 0.0
	if _scatter_mesh_min_scale_input != null:
		_scatter_mesh_min_scale_input.value = 1.0
	if _scatter_mesh_max_scale_input != null:
		_scatter_mesh_max_scale_input.value = 1.0
	if _scatter_mesh_horizontal_jitter_input != null:
		_scatter_mesh_horizontal_jitter_input.value = 0.0
	if _scatter_mesh_vertical_jitter_input != null:
		_scatter_mesh_vertical_jitter_input.value = 0.0
	if _scatter_mesh_pitch_jitter_input != null:
		_scatter_mesh_pitch_jitter_input.value = 0.0
	if _scatter_mesh_yaw_jitter_input != null:
		_scatter_mesh_yaw_jitter_input.value = 15.0
	if _scatter_mesh_roll_jitter_input != null:
		_scatter_mesh_roll_jitter_input.value = 0.0
	if _scatter_mesh_slope_min_input != null:
		_scatter_mesh_slope_min_input.value = 0.0
	if _scatter_mesh_slope_max_input != null:
		_scatter_mesh_slope_max_input.value = 90.0
	if _scatter_mesh_height_min_input != null:
		_scatter_mesh_height_min_input.value = -100000.0
	if _scatter_mesh_height_max_input != null:
		_scatter_mesh_height_max_input.value = 100000.0
	if _scatter_mesh_lod_option != null and _scatter_mesh_lod_option.item_count > 0:
		_scatter_mesh_lod_option.select(0)
	if _scatter_mesh_status_option != null:
		_select_option_button_metadata(_scatter_mesh_status_option, "draft")
	if _scatter_mesh_notes_input != null:
		_scatter_mesh_notes_input.text = ""


func focus_terrain_target(terrain_path: String) -> void:
	var normalized_path := terrain_path.strip_edges()
	if normalized_path.is_empty():
		return
	_selected_terrain_target_path = normalized_path
	_navigation_selection_kind = "terrain_target"
	_navigation_selection_id = normalized_path
	_set_active_module("Terrain", false)
	_select_terrain_tab("Linked Targets")
	_refresh_context_view()
	_refresh_catalog_views()
	_refresh_terrain_panel()
	_sync_navigation_tree_selection()


func _build_biome_base_detail_text(row: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("Biome base: %s" % String(row.get("biome_base_id", "")))
	lines.append("Display name: %s" % String(row.get("display_name", "")))
	lines.append("Temperature band: %s" % String(row.get("temperature_band", "")))
	lines.append("Moisture band: %s" % String(row.get("moisture_band", "")))
	lines.append("Cover density: %s" % String(row.get("cover_density", "")))
	lines.append("Base substrate: %s" % String(row.get("base_substrate", "")))
	lines.append("Dominant surface family: %s" % String(row.get("dominant_surface_family", "")))
	lines.append("Allowed semantic slots: %s" % _csv_text_from_json_array(String(row.get("allowed_semantic_slots_json", "[]"))))
	lines.append("Default topology: %s" % String(row.get("default_topology_profile_id", "")))
	lines.append("Allows grass filler: %s" % str(bool(row.get("allows_grass_filler", false))))
	lines.append("Allows simple rocks: %s" % str(bool(row.get("allows_simple_rocks", false))))
	lines.append("Environment compatibility: %s" % _csv_text_from_json_array(String(row.get("default_environment_compatibility_json", "[]"))))
	lines.append("Status: %s" % String(row.get("status", "")))
	var notes := String(row.get("notes", "")).strip_edges()
	if not notes.is_empty():
		lines.append("")
		lines.append(notes)
	return "\n".join(lines)


func _build_composite_detail_text(composite_biome_id: String, repo: RefCounted) -> String:
	var row: Dictionary = repo.call("get_composite_biome", composite_biome_id)
	if row.is_empty():
		return "Composite biome not found: %s" % composite_biome_id
	var lines := PackedStringArray()
	lines.append("Composite biome: %s" % String(row.get("composite_biome_id", "")))
	lines.append("Display name: %s" % String(row.get("display_name", "")))
	lines.append("Blend policy: %s" % String(row.get("blend_policy", "")))
	lines.append("Environment branch policy: %s" % String(row.get("environment_branch_policy", "")))
	lines.append("Default surface set: %s" % String(row.get("default_surface_set_id", "")))
	lines.append("Status: %s" % String(row.get("status", "")))
	var notes := String(row.get("notes", "")).strip_edges()
	if not notes.is_empty():
		lines.append("")
		lines.append(notes)
	var members: Array = repo.call("list_composite_biome_bases", composite_biome_id)
	lines.append("")
	lines.append("Members:")
	if members.is_empty():
		lines.append("- none")
	else:
		for member_any in members:
			if member_any is Dictionary:
				var member := member_any as Dictionary
				lines.append(
					"- %s | role=%s | weight=%s | priority=%d" % [
						String(member.get("biome_base_name", member.get("biome_base_id", ""))),
						String(member.get("role", "")),
						str(member.get("weight", 1.0)),
						int(member.get("priority", 0)),
					]
				)
	return "\n".join(lines)


func _build_environment_profile_detail_text(row: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("Environment profile: %s" % String(row.get("environment_profile_id", "")))
	lines.append("Display name: %s" % String(row.get("display_name", "")))
	lines.append("Temperature band: %s" % String(row.get("temperature_band", "")))
	lines.append("Humidity band: %s" % String(row.get("humidity_band", "")))
	lines.append("Resolver tags: %s" % _csv_text_from_json_array(String(row.get("resolver_tags_json", "[]"))))
	lines.append("Status: %s" % String(row.get("status", "")))
	var notes := String(row.get("notes", "")).strip_edges()
	if not notes.is_empty():
		lines.append("")
		lines.append(notes)
	return "\n".join(lines)


func _build_scatter_family_detail_text(row: Dictionary, domain: String) -> String:
	var id_key := "vegetation_family_id" if domain == "vegetation" else "rock_family_id"
	var lines := PackedStringArray()
	lines.append("Selected %s family: %s" % [domain, String(row.get(id_key, ""))])
	lines.append("Family key: %s" % String(row.get("family_key", "")))
	lines.append("Display name: %s" % String(row.get("display_name", "")))
	lines.append("Associated SemSurf: %s" % _csv_text_from_json_array(String(row.get("associated_semantic_surfaces_json", "[]"))))
	lines.append("Limit to SemSurf: %s" % _csv_text_from_json_array(String(row.get("limit_semantic_surfaces_json", "[]"))))
	lines.append("Auto scatter: %s" % str(bool(row.get("auto_scatter_enabled", false))))
	lines.append("Deterministic seed: %d" % int(row.get("deterministic_seed", 0)))
	lines.append("Default LOD profile: %s" % String(row.get("default_lod_profile_id", "")))
	lines.append("Status: %s" % String(row.get("status", "")))
	var notes := String(row.get("notes", "")).strip_edges()
	if not notes.is_empty():
		lines.append("")
		lines.append(notes)
	return "\n".join(lines)


func _build_scatter_family_list_text(rows: Array, domain: String) -> String:
	var id_key := "vegetation_family_id" if domain == "vegetation" else "rock_family_id"
	var lines := PackedStringArray()
	lines.append("Available %s families:" % domain)
	if rows.is_empty():
		lines.append("- none")
		return "\n".join(lines)
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		lines.append("- %s | %s | SemSurf=%s | limit=%s | lod=%s" % [
			String(row.get(id_key, "")),
			String(row.get("display_name", row.get("family_key", ""))),
			_csv_text_from_json_array(String(row.get("associated_semantic_surfaces_json", "[]"))),
			_csv_text_from_json_array(String(row.get("limit_semantic_surfaces_json", "[]"))),
			String(row.get("default_lod_profile_id", "")),
		])
	return "\n".join(lines)


func _build_scatter_mesh_list_text(rows: Array) -> String:
	var lines := PackedStringArray()
	lines.append("Scatter mesh slots:")
	if rows.is_empty():
		lines.append("- none")
		return "\n".join(lines)
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var scene_path := String(row.get("scene_path", "")).strip_edges()
		lines.append("- %s | %s | scene=%s" % [
			String(row.get("scatter_mesh_profile_id", "")),
			String(row.get("display_name", "")),
			"<empty>" if scene_path.is_empty() else scene_path,
		])
		lines.append("  allow: %s" % _csv_text_from_json_array(String(row.get("allowed_semantic_surfaces_json", "[]"))))
		lines.append("  block: %s" % _csv_text_from_json_array(String(row.get("blocked_semantic_surfaces_json", "[]"))))
		lines.append("  limit: %s" % _csv_text_from_json_array(String(row.get("limit_semantic_surfaces_json", "[]"))))
		lines.append("  density=%s scale=%s-%s slope=%s-%s lod=%s" % [
			str(row.get("density_per_square_meter", 0.0)),
			str(row.get("min_scale", 1.0)),
			str(row.get("max_scale", 1.0)),
			str(row.get("slope_min_degrees", 0.0)),
			str(row.get("slope_max_degrees", 90.0)),
			String(row.get("lod_profile_id", "")),
		])
	return "\n".join(lines)


func _build_terrain_binding_detail_text(terrain_targets: Array, repo: RefCounted) -> String:
	var scene_root := _editor_interface.get_edited_scene_root() if _editor_interface != null else null
	var scene_path := String(scene_root.scene_file_path if scene_root != null else "").strip_edges()
	var lookup: Dictionary = {}
	var family_lookup: Dictionary = {}
	var surface_rows: Array = repo.call("list_terrain_surface_profiles", 64, true)
	for row_any in surface_rows:
		if row_any is Dictionary:
			var row := row_any as Dictionary
			lookup[String(row.get("surface_profile_id", ""))] = row
	var family_rows: Array = repo.call("list_terrain3d_surface_families", 512, true)
	for family_any in family_rows:
		if family_any is Dictionary:
			var family := family_any as Dictionary
			family_lookup[String(family.get("terrain3d_surface_family_id", ""))] = family
	var lines := PackedStringArray()
	if scene_path.is_empty():
		lines.append("Open a saved scene to inspect terrain surface-slot bindings.")
		return "\n".join(lines)
	lines.append("Scene: %s" % scene_path)
	if terrain_targets.is_empty():
		lines.append("No linked Terrain3D targets are available for this scene.")
		lines.append("Select a Terrain3D node and use Terrain3D Biome Setup to link it and seed the static semantic surface order.")
		return "\n".join(lines)
	var target_path := _selected_terrain_target_path
	if target_path.is_empty():
		var first_target: Dictionary = terrain_targets[0] as Dictionary
		target_path = String(first_target.get("terrain_path", ""))
	var matched_target := {}
	for target_any in terrain_targets:
		if target_any is Dictionary and String((target_any as Dictionary).get("terrain_path", "")) == target_path:
			matched_target = target_any
			break
	var binding_rows: Array = repo.call("list_surface_slot_bindings_for_scene", scene_path, target_path)
	lines.append("Target: %s" % target_path)
	if not matched_target.is_empty() and not bool((matched_target as Dictionary).get("is_present_in_scene", true)):
		lines.append("Status: linked in DB, but not currently present in the open scene.")
		return "\n".join(lines)
	lines.append("")
	if not matched_target.is_empty():
		lines.append("Detected slots: %d" % int(matched_target.get("slot_count", 0)))
	lines.append("Default slot layout: grass/dirt/sand x barren/sparse/dense, then wetland/rock/snow x barren/sparse/dense")
	lines.append("Current authoring contract: coarse floors grass/dirt/sand; ordinary wet/dry lives in Terrain3D wetness/color; wetland, rock, snow, and cliff meaning live in overlays and derived masks.")
	var slot_rows_any: Variant = matched_target.get("slot_rows", [])
	if slot_rows_any is Array and not (slot_rows_any as Array).is_empty():
		lines.append("Local Terrain3D slots:")
		for slot_row_any in slot_rows_any:
			if slot_row_any is Dictionary:
				var slot_row := slot_row_any as Dictionary
				lines.append("- slot %d | %s" % [int(slot_row.get("slot_index", -1)), String(slot_row.get("slot_label", ""))])
		lines.append("")
	if binding_rows.is_empty():
		lines.append("No DB slot bindings stored for this terrain target. Run Terrain3D Biome Setup again to seed the static base set.")
	else:
		lines.append("DB slot bindings:")
		for row_any in binding_rows:
			if row_any is Dictionary:
				var row := row_any as Dictionary
				var profile := lookup.get(String(row.get("surface_profile_id", "")), {})
				var family_id := String((profile as Dictionary).get("terrain3d_surface_family_id", ""))
				var family := family_lookup.get(family_id, {})
				lines.append(
					"- slot %d -> %s (%s)" % [
						int(row.get("slot_index", -1)),
						String((profile as Dictionary).get("semantic_slot_key", row.get("surface_profile_id", ""))),
						String((profile as Dictionary).get("display_name", "")),
					]
				)
				if not family_id.is_empty():
					lines.append("  family: %s%s" % [
						family_id,
						"" if family.is_empty() else " | %s" % String((family as Dictionary).get("display_name", family_id)),
					])
					var overlay_slot_ref := String((family as Dictionary).get("overlay_slot_ref", "")).strip_edges()
					if not overlay_slot_ref.is_empty():
						lines.append("  overlay slot: %s" % overlay_slot_ref)
	lines.append("")
	lines.append(_build_terrain3d_surface_set_library_detail(repo))
	return "\n".join(lines)


func _build_default_terrain3d_biome_profile_detail(repo: RefCounted) -> String:
	if repo == null:
		return "Default biome surface set: unavailable"
	var profile: Dictionary = repo.call("get_default_terrain3d_biome_profile")
	if profile.is_empty():
		return "Default biome surface set: none captured yet"
	return _build_terrain3d_surface_set_detail(repo, profile)


func _build_terrain3d_surface_set_library_detail(repo: RefCounted) -> String:
	if repo == null:
		return "Biome surface sets: unavailable"
	var rows: Array = repo.call("list_terrain3d_biome_profiles", 64)
	if rows.is_empty():
		return "Biome surface sets: none captured yet"
	var lines := PackedStringArray()
	lines.append("Biome surface sets:")
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		lines.append(_build_terrain3d_surface_set_detail(repo, row))
	return "\n".join(lines)


func _build_terrain3d_surface_set_detail(repo: RefCounted, profile: Dictionary) -> String:
	var lines := PackedStringArray()
	var profile_id := String(profile.get("terrain3d_biome_profile_id", ""))
	var title := String(profile.get("display_name", profile_id))
	if bool(profile.get("is_default", false)):
		title += " [default]"
	lines.append("- %s" % title)
	lines.append("  id: %s" % profile_id)
	var profile_slots: Array = repo.call("list_terrain3d_biome_profile_slots", profile_id)
	if profile_slots.is_empty():
		lines.append("  no slots stored")
	else:
		var material_lookup := {}
		var family_lookup := {}
		var material_rows: Array = repo.call("list_terrain3d_material_profiles", 512, "")
		for material_any in material_rows:
			if material_any is Dictionary:
				var material := material_any as Dictionary
				material_lookup[String(material.get("terrain3d_material_profile_id", ""))] = material
		var family_rows: Array = repo.call("list_terrain3d_surface_families", 512, true)
		for family_any in family_rows:
			if family_any is Dictionary:
				var family := family_any as Dictionary
				family_lookup[String(family.get("terrain3d_surface_family_id", ""))] = family
		for slot_any in profile_slots:
			if not (slot_any is Dictionary):
				continue
			var slot := slot_any as Dictionary
			var material_id := String(slot.get("terrain3d_material_profile_id", ""))
			var material: Dictionary = material_lookup.get(material_id, {})
			var family_id := String(slot.get("terrain3d_surface_family_id", ""))
			var family: Dictionary = family_lookup.get(family_id, {})
			var material_name := String(material.get("display_name", material_id))
			var albedo_path := String(material.get("albedo_texture_path", ""))
			lines.append("  slot %d | %s | %s" % [
				int(slot.get("slot_index", -1)),
				String(slot.get("semantic_slot_key", "")),
				material_name,
			])
			if not family_id.is_empty():
				lines.append("    family: %s%s" % [
					family_id,
					"" if family.is_empty() else " | %s" % String(family.get("display_name", family_id)),
				])
				var overlay_slot_ref := String(family.get("overlay_slot_ref", "")).strip_edges()
				if not overlay_slot_ref.is_empty():
					lines.append("    overlay slot: %s" % overlay_slot_ref)
			if not albedo_path.is_empty():
				lines.append("    albedo: %s" % albedo_path)
	return "\n".join(lines)


func _build_surface_profile_detail_text(row: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("Semantic surface: %s" % String(row.get("surface_profile_id", "")))
	lines.append("Slot key: %s" % String(row.get("semantic_slot_key", "")))
	lines.append("Display name: %s" % String(row.get("display_name", "")))
	lines.append("Category: %s" % String(row.get("surface_category", "")))
	lines.append("Authoring role: coarse semantic identity. Use linked surface families for Terrain3D wetness/color response, wetland/underwater, rock, and snow overlays rather than expanding saved splat ownership.")
	lines.append("Terrain3D material profile: %s" % String(row.get("terrain3d_material_profile_id", "")))
	lines.append("Terrain3D surface family: %s" % String(row.get("terrain3d_surface_family_id", "")))
	lines.append("Default topology: %s" % String(row.get("default_topology_profile_id", "")))
	lines.append("Allows grass filler: %s" % str(bool(row.get("allows_grass_filler", false))))
	lines.append("Allows simple rocks: %s" % str(bool(row.get("allows_simple_rocks", false))))
	lines.append("Reserved: %s" % str(bool(row.get("is_reserved", false))))
	lines.append("Active: %s" % str(bool(row.get("is_active", true))))
	var notes := String(row.get("notes", "")).strip_edges()
	if not notes.is_empty():
		lines.append("")
		lines.append(notes)
	return "\n".join(lines)


func _build_surface_family_detail_text(row: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("Surface family: %s" % String(row.get("terrain3d_surface_family_id", "")))
	lines.append("Display name: %s" % String(row.get("display_name", "")))
	lines.append("Semantic slot: %s" % String(row.get("semantic_slot_key", "")))
	lines.append("Family role: %s" % String(row.get("family_role", "floor")))
	lines.append("State layer: %s" % String(row.get("state_layer", "base")))
	lines.append("Shader family: %s" % String(row.get("shader_family", "")))
	lines.append("Overlay slot ref: %s" % String(row.get("overlay_slot_ref", "")))
	lines.append("Temperature band: %s" % String(row.get("temperature_band", "")))
	lines.append("Logical family: %s" % String(row.get("logical_family", "")))
	lines.append("Status: %s" % String(row.get("status", "")))
	lines.append("Driver defaults: %s" % String(row.get("visual_driver_defaults_json", "{}")))
	var notes := String(row.get("notes", "")).strip_edges()
	if not notes.is_empty():
		lines.append("")
		lines.append(notes)
	return "\n".join(lines)


func _build_surface_variant_detail_text(row: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("Surface variant: %s" % String(row.get("terrain3d_surface_variant_id", "")))
	lines.append("Display name: %s" % String(row.get("display_name", "")))
	lines.append("Family: %s" % String(row.get("terrain3d_surface_family_id", "")))
	lines.append("Terrain3D material: %s" % String(row.get("terrain3d_material_profile_id", "")))
	lines.append("Default: %s" % str(bool(row.get("is_default", false))))
	lines.append("Tags: %s" % _csv_text_from_json_array(String(row.get("variant_tags_json", "[]"))))
	lines.append("Resolver tag vocabulary: biome key, topology key, temperature/moisture band, logical family, wetland/underwater or shoreline state, slope band (`flat`/`medium_slope`/`steep`), and environment bias tags (`warm_bias`, `cold_bias`, `humid_bias`, `dry_bias`).")
	lines.append("Status: %s" % String(row.get("status", "")))
	var notes := String(row.get("notes", "")).strip_edges()
	if not notes.is_empty():
		lines.append("")
		lines.append(notes)
	return "\n".join(lines)


func _build_surface_mapping_detail_text(row: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("Surface mapping: %s" % String(row.get("biome_surface_family_mapping_id", "")))
	lines.append("Semantic slot: %s" % String(row.get("semantic_slot_key", "")))
	lines.append("Surface family: %s" % String(row.get("terrain3d_surface_family_id", "")))
	lines.append("Mapping role: %s" % String(row.get("mapping_role", "floor")))
	lines.append("State layer: %s" % String(row.get("state_layer", "base")))
	lines.append("Composite biome: %s" % String(row.get("composite_biome_id", "")))
	lines.append("Biome base: %s" % String(row.get("biome_base_id", "")))
	lines.append("Weight: %s" % str(float(row.get("weight", 1.0))))
	lines.append("Status: %s" % String(row.get("status", "")))
	var notes := String(row.get("notes", "")).strip_edges()
	if not notes.is_empty():
		lines.append("")
		lines.append(notes)
	return "\n".join(lines)


func _build_surface_detail_profile_detail_text(row: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("Surface detail: %s" % String(row.get("terrain_surface_detail_profile_id", "")))
	lines.append("Display name: %s" % String(row.get("display_name", "")))
	lines.append("Placement mode: %s" % String(row.get("placement_mode", "transient_surface_detail")))
	lines.append("Pass role: %s" % String(row.get("pass_role", "")))
	lines.append("Palette category: %s" % String(row.get("palette_category", "")))
	lines.append("Semantic slot: %s" % String(row.get("semantic_slot_key", "")))
	lines.append("Surface family: %s" % String(row.get("terrain3d_surface_family_id", "")))
	lines.append("State layer: %s" % String(row.get("state_layer", "base")))
	lines.append("Source kind: %s" % String(row.get("source_kind", "terrain3d_particles")))
	lines.append("Source resource: %s" % String(row.get("mesh_resource_path", "")))
	lines.append("Material resource: %s" % String(row.get("material_resource_path", "")))
	lines.append("Density / spacing: %s / %s" % [str(float(row.get("density", 1.0))), str(float(row.get("spacing", 0.5)))])
	lines.append("Cell width / grid width: %s / %s" % [str(float(row.get("cell_width", 32.0))), str(int(row.get("grid_width", 9)))])
	lines.append("Scale min / max: %s / %s" % [str(float(row.get("scale_min", 0.85))), str(float(row.get("scale_max", 1.25)))])
	lines.append("Align to normal: %s" % str(bool(row.get("align_to_normal", true))))
	lines.append("Wind enabled: %s" % str(bool(row.get("wind_enabled", true))))
	lines.append("Wind strength / scale / distance: %s / %s / %s" % [
		str(float(row.get("wind_strength", 1.0))),
		str(float(row.get("wind_scale", 1.0))),
		str(float(row.get("wind_distance_meters", 48.0))),
	])
	lines.append("Fade start / end: %s / %s" % [str(float(row.get("fade_start_meters", 32.0))), str(float(row.get("fade_end_meters", 96.0)))])
	lines.append("LOD bias: %s" % str(float(row.get("lod_distance_bias", 1.0))))
	lines.append("Density bands: %s" % _csv_text_from_json_array(String(row.get("density_band_filter_json", "[]"))))
	lines.append("Derived states: %s" % _csv_text_from_json_array(String(row.get("derived_state_filter_json", "[]"))))
	lines.append("Status: %s" % String(row.get("status", "")))
	var notes := String(row.get("notes", "")).strip_edges()
	if not notes.is_empty():
		lines.append("")
		lines.append(notes)
	return "\n".join(lines)


func _terrain3d_texture_asset_name(texture_asset: Variant, slot_index: int) -> String:
	if texture_asset is Object and (texture_asset as Object).has_method("get_name"):
		var name_text := String((texture_asset as Object).call("get_name")).strip_edges()
		if not name_text.is_empty():
			return name_text
	return "Terrain3D Slot %d" % slot_index


func _terrain3d_texture_asset_texture_path(texture_asset: Variant, getter_name: String) -> String:
	if not (texture_asset is Object) or not (texture_asset as Object).has_method(getter_name):
		return ""
	var texture_resource: Variant = (texture_asset as Object).call(getter_name)
	return _resource_path_from_variant(texture_resource)


func _upsert_terrain3d_material_profile_from_slot(
	repo: RefCounted,
	scene_path: String,
	terrain_path: String,
	slot_index: int,
	texture_asset: Variant
) -> Dictionary:
	if repo == null:
		return {"ok": false, "error": "Biome repository unavailable.", "terrain3d_material_profile_id": ""}
	var display_name := _terrain3d_texture_asset_name(texture_asset, slot_index)
	var texture_asset_resource_path := _resource_path_from_variant(texture_asset)
	var albedo_texture_path := _terrain3d_texture_asset_texture_path(texture_asset, "get_albedo_texture")
	var normal_texture_path := _terrain3d_texture_asset_texture_path(texture_asset, "get_normal_texture")
	var texture_asset_state_json := Terrain3DMaterialProfileCodecScript.new().call("capture_texture_asset_state", texture_asset)
	var stable_source := albedo_texture_path
	if stable_source.is_empty():
		stable_source = texture_asset_resource_path
	if stable_source.is_empty():
		stable_source = "%s/%s/slot_%d" % [scene_path, terrain_path, slot_index]
	var profile_id := "terrain3d_material_%s" % _stable_id_fragment(stable_source)
	return repo.call(
		"upsert_terrain3d_material_profile",
		profile_id,
		display_name,
		scene_path,
		terrain_path,
		slot_index,
		texture_asset_resource_path,
		albedo_texture_path,
		normal_texture_path,
		texture_asset_state_json,
		"Captured from linked Terrain3D slot %d on %s." % [slot_index, terrain_path],
		"draft"
	)


func _make_terrain3d_texture_asset_from_material_profile(material_profile: Dictionary) -> Resource:
	return Terrain3DMaterialProfileCodecScript.new().call("make_texture_asset_from_material_profile", material_profile)


func _resource_path_from_variant(value: Variant) -> String:
	if value is Resource:
		return String((value as Resource).resource_path).strip_edges()
	return ""


func _stable_id_fragment(text: String) -> String:
	var normalized := text.strip_edges().to_lower()
	var output := PackedStringArray()
	for index in range(normalized.length()):
		var character := normalized.substr(index, 1)
		if character.is_valid_identifier() or character.is_valid_int():
			output.append(character)
		else:
			output.append("_")
	var joined := "".join(output)
	while joined.contains("__"):
		joined = joined.replace("__", "_")
	while joined.begins_with("_"):
		joined = joined.trim_prefix("_")
	while joined.ends_with("_"):
		joined = joined.trim_suffix("_")
	if joined.is_empty():
		return "unnamed"
	return joined


func _option_button_selected_metadata(option: OptionButton) -> String:
	if option == null or option.selected < 0 or option.selected >= option.item_count:
		return ""
	return String(option.get_item_metadata(option.selected))


func _select_option_button_metadata(option: OptionButton, target_id: String) -> void:
	if option == null:
		return
	var normalized := target_id.strip_edges()
	if normalized.is_empty():
		if option.item_count > 0:
			option.select(0)
		return
	for index in range(option.item_count):
		if String(option.get_item_metadata(index)) == normalized:
			option.select(index)
			return


func _populate_fixed_metadata_option(option: OptionButton, entries: Array, default_value: String = "") -> void:
	if option == null:
		return
	var previous := _option_button_selected_metadata(option)
	option.clear()
	for entry_any in entries:
		if not (entry_any is Dictionary):
			continue
		var entry := entry_any as Dictionary
		var label := String(entry.get("label", ""))
		var value := String(entry.get("value", ""))
		option.add_item(label)
		option.set_item_metadata(option.item_count - 1, value)
	var effective := previous if not previous.is_empty() else default_value
	_select_option_button_metadata(option, effective)
	if option.selected < 0 and option.item_count > 0:
		option.select(0)


func _default_surface_family_visual_driver_defaults_json() -> String:
	return JSON.stringify({
		"overlay_enabled": false,
		"overlay_slot_hint": "",
		"slope_shape": 1.0,
		"height_shape": 1.0,
		"shore_distance_shape": 1.0,
		"snow_distance_shape": 1.0,
		"wetness_enabled": true,
		"snow_enabled": true,
		"tint_enabled": true,
		"wetness_strength": 1.0,
		"wetness_darken_strength": 0.2,
		"wetness_roughness_delta": -0.15,
		"wetness_specular_delta": 0.1,
		"snow_strength": 1.0,
		"tint_strength": 1.0,
		"color_tint_bias": 0.0,
		"roughness_response": 1.0,
		"specular_response": 1.0,
	})


func _initialize_fixed_authoring_options() -> void:
	var status_entries := [
		{"label": "Draft", "value": "draft"},
		{"label": "Active", "value": "active"},
		{"label": "Archived", "value": "archived"},
	]
	for option in [
		_entity_status_option,
		_variant_status_option,
		_biome_base_status_option,
		_composite_biome_status_option,
		_environment_profile_status_option,
		_surface_family_status_option,
		_surface_variant_status_option,
		_surface_mapping_status_option,
		_surface_detail_status_option,
		_scatter_family_status_option,
		_scatter_mesh_status_option,
	]:
		_populate_fixed_metadata_option(option, status_entries, "draft")
	_populate_fixed_metadata_option(
		_composite_biome_blend_policy_option,
		[
			{"label": "Terrain3D Paint Weights", "value": "terrain3d_paint_weights"},
		],
		"terrain3d_paint_weights"
	)
	_populate_fixed_metadata_option(
		_composite_biome_environment_option,
		[
			{"label": "None", "value": "none"},
		],
		"none"
	)
	_populate_fixed_metadata_option(
		_biome_base_temperature_option,
		[
			{"label": "Temperature Band", "value": ""},
			{"label": "Cold", "value": "cold"},
			{"label": "Temperate", "value": "temperate"},
			{"label": "Warm", "value": "warm"},
		],
		"temperate"
	)
	_populate_fixed_metadata_option(
		_biome_base_moisture_option,
		[
			{"label": "Moisture Band", "value": ""},
			{"label": "Arid", "value": "arid"},
			{"label": "Neutral", "value": "neutral"},
			{"label": "Humid", "value": "humid"},
		],
		"neutral"
	)
	_populate_fixed_metadata_option(
		_biome_base_density_option,
		[
			{"label": "Cover Density", "value": ""},
			{"label": "Barren", "value": "barren"},
			{"label": "Sparse", "value": "sparse"},
			{"label": "Dense", "value": "dense"},
		],
		"sparse"
	)
	_populate_fixed_metadata_option(
		_biome_base_substrate_option,
		[
			{"label": "Base Substrate", "value": ""},
			{"label": "Grass", "value": "grass"},
			{"label": "Dirt", "value": "dirt"},
			{"label": "Sand", "value": "sand"},
		],
		"grass"
	)
	_populate_fixed_metadata_option(
		_surface_detail_placement_mode_option,
		[
			{"label": "Runtime Grass", "value": "runtime_grass"},
			{"label": "Ground Foliage Persistent", "value": "ground_foliage_persistent"},
			{"label": "Rock Scatter Persistent", "value": "rock_scatter_persistent"},
			{"label": "Tree Scatter Persistent", "value": "tree_scatter_persistent"},
			{"label": "Transient Surface Detail [Legacy]", "value": "transient_surface_detail"},
			{"label": "Persistent Scatter Catalog [Legacy]", "value": "persistent_scatter_catalog"},
			{"label": "Hybrid Detail [Legacy]", "value": "hybrid"},
		],
		"runtime_grass"
	)
	_populate_fixed_metadata_option(
		_surface_detail_palette_category_option,
		[
			{"label": "Grass", "value": "grass"},
			{"label": "Brush", "value": "brush"},
			{"label": "Tree", "value": "tree"},
			{"label": "Small & Medium Rocks", "value": "rocks_small_medium"},
			{"label": "Large Rocks & Cliffs", "value": "rocks_large_cliff"},
			{"label": "Wetland Flora", "value": "wetland"},
			{"label": "Wetland / Underwater Flora", "value": "underwater"},
			{"label": "Misc Detail", "value": "misc"},
		],
		"grass"
	)
	_populate_fixed_metadata_option(
		_surface_detail_state_option,
		[
			{"label": "Base State", "value": "base"},
			{"label": "Wet State [Archived]", "value": "wet"},
			{"label": "Wetland / Underwater State", "value": "underwater"},
			{"label": "Rock State", "value": "rock"},
			{"label": "Snow State", "value": "snow"},
			{"label": "Dry State", "value": "dry"},
			{"label": "Ash State", "value": "ash"},
			{"label": "Transition State", "value": "transition"},
			{"label": "Special State", "value": "special"},
		],
		"base"
	)
	_populate_fixed_metadata_option(
		_surface_detail_source_kind_option,
		[
			{"label": "Terrain3D Particles", "value": "terrain3d_particles"},
			{"label": "Striped Grass Cards", "value": "striped_grass_cards"},
			{"label": "Billboard Cards", "value": "billboard_cards"},
			{"label": "Packed Scene Catalog", "value": "packed_scene"},
		],
		"terrain3d_particles"
	)
	_populate_fixed_metadata_option(
		_surface_family_shader_family_option,
		[
			{"label": "Terrain3D Slot Material", "value": "terrain3d_slot_material"},
			{"label": "Terrain3D Shared Projection", "value": "terrain3d_material_share"},
			{"label": "Two-Material Slope/Altitude", "value": "two_material_slope_altitude"},
			{"label": "Two-Material Triplanar", "value": "two_material_triplanar"},
			{"label": "Terrain3D Detile Single Material", "value": "terrain3d_detile_single_material"},
		],
		"terrain3d_slot_material"
	)
	_populate_fixed_metadata_option(
		_surface_family_role_option,
		[
			{"label": "Floor Family", "value": "floor"},
			{"label": "Overlay Family", "value": "overlay"},
			{"label": "Derived Mask", "value": "mask"},
			{"label": "Legacy", "value": "legacy"},
		],
		"floor"
	)
	_populate_fixed_metadata_option(
		_surface_family_state_option,
		[
			{"label": "Base State", "value": "base"},
			{"label": "Wet State [Archived]", "value": "wet"},
			{"label": "Wetland / Underwater State", "value": "underwater"},
			{"label": "Rock State", "value": "rock"},
			{"label": "Snow State", "value": "snow"},
			{"label": "Dry State", "value": "dry"},
			{"label": "Ash State", "value": "ash"},
			{"label": "Transition State", "value": "transition"},
			{"label": "Special State", "value": "special"},
		],
		"base"
	)
	_populate_fixed_metadata_option(
		_surface_mapping_role_option,
		[
			{"label": "Floor Mapping", "value": "floor"},
			{"label": "Overlay Mapping", "value": "overlay"},
			{"label": "Derived Mask Mapping", "value": "mask"},
			{"label": "Legacy Mapping", "value": "legacy"},
		],
		"floor"
	)
	_populate_fixed_metadata_option(
		_surface_mapping_state_option,
		[
			{"label": "Base State", "value": "base"},
			{"label": "Wet State [Archived]", "value": "wet"},
			{"label": "Wetland / Underwater State", "value": "underwater"},
			{"label": "Rock State", "value": "rock"},
			{"label": "Snow State", "value": "snow"},
			{"label": "Dry State", "value": "dry"},
			{"label": "Ash State", "value": "ash"},
			{"label": "Transition State", "value": "transition"},
			{"label": "Special State", "value": "special"},
		],
		"base"
	)
	_populate_fixed_metadata_option(
		_surface_family_temperature_option,
		[
			{"label": "Any Temperature", "value": ""},
			{"label": "Cold", "value": "cold"},
			{"label": "Temperate", "value": "temperate"},
			{"label": "Warm", "value": "warm"},
		],
		""
	)
	_populate_fixed_metadata_option(
		_environment_profile_temperature_option,
		[
			{"label": "Any Temperature", "value": ""},
			{"label": "Cold", "value": "cold"},
			{"label": "Temperate", "value": "temperate"},
			{"label": "Warm", "value": "warm"},
		],
		""
	)
	_populate_fixed_metadata_option(
		_environment_profile_humidity_option,
		[
			{"label": "Any Humidity", "value": ""},
			{"label": "Dry", "value": "dry"},
			{"label": "Balanced", "value": "balanced"},
			{"label": "Humid", "value": "humid"},
		],
		""
	)


func _single_metadata_array(value: String) -> Array:
	var normalized := value.strip_edges()
	return [] if normalized.is_empty() else [normalized]


func _sync_surface_set_inputs_from_selected_option() -> void:
	var profile_id := _option_button_selected_metadata(_terrain_biome_profile_option)
	if _terrain_surface_set_id_input != null:
		_terrain_surface_set_id_input.text = profile_id
	if _terrain_surface_set_name_input == null:
		return
	if profile_id.is_empty() or _database_service == null:
		_terrain_surface_set_name_input.text = ""
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var row: Dictionary = repo.call("get_terrain3d_biome_profile", profile_id)
	_terrain_surface_set_name_input.text = String(row.get("display_name", ""))


func _clear_terrain_surface_set_fields() -> void:
	if _terrain_surface_set_id_input != null:
		_terrain_surface_set_id_input.text = ""
	if _terrain_surface_set_name_input != null:
		_terrain_surface_set_name_input.text = ""


func _select_surface_profile_option(surface_profile_id: String) -> void:
	_select_option_button_metadata(_terrain_surface_profile_option, surface_profile_id)


func _csv_array_from_text(text: String) -> Array:
	var output: Array = []
	for part in text.split(","):
		var normalized := String(part).strip_edges()
		if not normalized.is_empty():
			output.append(normalized)
	return output


func _csv_text_from_json_array(json_text: String) -> String:
	var normalized := json_text.strip_edges()
	if normalized.is_empty():
		return ""
	var parsed: Variant = JSON.parse_string(normalized)
	if parsed is Array:
		var parts := PackedStringArray()
		for value_any in parsed:
			var value_text := String(value_any).strip_edges()
			if not value_text.is_empty():
				parts.append(value_text)
		return ", ".join(parts)
	return normalized


func _collect_current_scene_terrain_targets() -> Array:
	var targets: Array = []
	var scene_root := _editor_interface.get_edited_scene_root() if _editor_interface != null else null
	if scene_root == null:
		return targets
	var nodes: Array[Node] = []
	_collect_nodes_recursive(scene_root, nodes)
	for node in nodes:
		if not node.is_class("Terrain3D"):
			continue
		var terrain_path := String(scene_root.get_path_to(node))
		var slot_rows := _describe_terrain_texture_slots(node)
		targets.append({
			"display_name": node.name,
			"terrain_path": terrain_path,
			"slot_count": slot_rows.size(),
			"slot_rows": slot_rows,
		})
	return targets


func _collect_linked_terrain_targets(repo: RefCounted, detected_targets: Array) -> Array:
	var output: Array = []
	if repo == null:
		return output
	var scene_root := _editor_interface.get_edited_scene_root() if _editor_interface != null else null
	var scene_path := String(scene_root.scene_file_path if scene_root != null else "").strip_edges()
	if scene_path.is_empty():
		return output
	var linked_rows: Array = repo.call("list_linked_terrain_targets", 256, scene_path)
	var detected_lookup: Dictionary = {}
	for target_any in detected_targets:
		if target_any is Dictionary:
			var target := target_any as Dictionary
			detected_lookup[String(target.get("terrain_path", ""))] = target
	for linked_any in linked_rows:
		if not (linked_any is Dictionary):
			continue
		var linked_row := linked_any as Dictionary
		var terrain_path := String(linked_row.get("terrain_path", ""))
		var detected_row := detected_lookup.get(terrain_path, {})
		var merged_row := linked_row.duplicate(true)
		merged_row["display_name"] = String(detected_row.get("display_name", linked_row.get("display_name", terrain_path)))
		merged_row["slot_count"] = int(detected_row.get("slot_count", 0))
		merged_row["slot_rows"] = detected_row.get("slot_rows", [])
		merged_row["is_present_in_scene"] = not (detected_row as Dictionary).is_empty()
		output.append(merged_row)
	return output


func _count_unlinked_detected_terrain_targets(detected_targets: Array, linked_targets: Array) -> int:
	var linked_paths := {}
	for target_any in linked_targets:
		if target_any is Dictionary:
			linked_paths[String((target_any as Dictionary).get("terrain_path", ""))] = true
	var count := 0
	for target_any in detected_targets:
		if target_any is Dictionary and not linked_paths.has(String((target_any as Dictionary).get("terrain_path", ""))):
			count += 1
	return count


func _find_selected_terrain_target_row(terrain_targets: Array) -> Dictionary:
	for target_any in terrain_targets:
		if target_any is Dictionary:
			var target := target_any as Dictionary
			if String(target.get("terrain_path", "")) == _selected_terrain_target_path:
				return target
	return {}


func _build_surface_profile_lookup(surface_rows: Array) -> Dictionary:
	var lookup: Dictionary = {}
	for row_any in surface_rows:
		if row_any is Dictionary:
			var row := row_any as Dictionary
			lookup[String(row.get("surface_profile_id", ""))] = row
	return lookup


func _select_terrain_slot_in_list(slot_index: int) -> void:
	if _terrain_slot_list == null:
		return
	for index in range(_terrain_slot_list.item_count):
		if int(_terrain_slot_list.get_item_metadata(index)) == slot_index:
			_terrain_slot_list.select(index)
			_terrain_slot_list.ensure_current_is_visible()
			return


func _collect_nodes_recursive(node: Node, out: Array[Node]) -> void:
	out.append(node)
	for child_any in node.get_children():
		if child_any is Node:
			_collect_nodes_recursive(child_any as Node, out)


func _describe_terrain_texture_slots(terrain_node: Node) -> Array:
	var output: Array = []
	var assets := _get_terrain_assets_object(terrain_node)
	if assets == null or not assets.has_method("get_texture_count"):
		return output
	var texture_count := int(assets.call("get_texture_count"))
	for slot_index in range(texture_count):
		var slot_label := "slot %d" % slot_index
		if assets.has_method("get_texture"):
			var texture_asset_any: Variant = assets.call("get_texture", slot_index)
			slot_label = _describe_terrain_texture_asset(texture_asset_any, slot_index)
		output.append({
			"slot_index": slot_index,
			"slot_label": slot_label,
		})
	return output


func _get_terrain_assets_object(terrain_node: Node) -> Object:
	if terrain_node == null:
		return null
	var assets_any: Variant = null
	if terrain_node.has_method("get_assets"):
		assets_any = terrain_node.call("get_assets")
	elif _object_has_property(terrain_node, &"assets"):
		assets_any = terrain_node.get("assets")
	if assets_any is Object:
		return assets_any as Object
	return null


func _get_terrain_material_object(terrain_node: Node) -> Resource:
	if terrain_node == null:
		return null
	if _object_has_property(terrain_node, &"material"):
		var material_any: Variant = terrain_node.get("material")
		if material_any is Resource:
			return material_any as Resource
	return null


func _set_terrain_material_object(terrain_node: Node, material_resource: Resource) -> void:
	if terrain_node == null or material_resource == null:
		return
	if _object_has_property(terrain_node, &"material"):
		terrain_node.set("material", material_resource)


func _make_terrain_material_from_biome_profile(biome_profile: Dictionary, existing_material: Variant = null) -> Resource:
	return Terrain3DMaterialProfileCodecScript.new().call("make_terrain_material_from_biome_profile", biome_profile, existing_material)


func _describe_terrain_texture_asset(texture_asset_any: Variant, slot_index: int) -> String:
	if not (texture_asset_any is Object):
		return "slot %d" % slot_index
	var texture_asset := texture_asset_any as Object
	var label := ""
	if texture_asset is Resource:
		var resource := texture_asset as Resource
		label = resource.resource_name.strip_edges()
		if label.is_empty():
			label = resource.resource_path.get_file().get_basename()
	if label.is_empty() and texture_asset.has_method("get_name"):
		label = String(texture_asset.call("get_name")).strip_edges()
	for property_name in [&"name", &"albedo_texture"]:
		if label.is_empty() and _object_has_property(texture_asset, property_name):
			var property_value: Variant = texture_asset.get(property_name)
			if property_value is String:
				label = String(property_value).strip_edges()
			elif property_value is Texture2D:
				label = String((property_value as Texture2D).resource_path).get_file().get_basename()
	return "slot %d | %s" % [slot_index, label if not label.is_empty() else "unnamed"]


func _object_has_property(object: Object, property_name: StringName) -> bool:
	if object == null:
		return false
	for property_any in object.get_property_list():
		if property_any is Dictionary and StringName((property_any as Dictionary).get("name", "")) == property_name:
			return true
	return false


func _get_filesystem_selection() -> PackedStringArray:
	var output := PackedStringArray()
	if _editor_interface == null:
		return output
	if _editor_interface.has_method("get_selected_paths"):
		var selected_any: Variant = _editor_interface.call("get_selected_paths")
		if selected_any is PackedStringArray:
			return selected_any
		if selected_any is Array:
			for selected_path_any in selected_any:
				output.append(String(selected_path_any))
			if not output.is_empty():
				return output
	var dock: Object = _editor_interface.get_file_system_dock()
	if dock == null:
		return output
	for method_name in ["get_selected_paths", "get_selected_files", "get_selected_file"]:
		if not dock.has_method(method_name):
			continue
		var selection_any: Variant = dock.call(method_name)
		if selection_any is PackedStringArray:
			return selection_any
		if selection_any is Array:
			for selected_path_any in selection_any:
				output.append(String(selected_path_any))
			if not output.is_empty():
				return output
		elif selection_any is String and not String(selection_any).strip_edges().is_empty():
			output.append(String(selection_any))
			return output
	return output


func _get_selected_scene_material_targets() -> Array:
	var targets: Array = []
	if _editor_interface == null:
		return targets
	var selection := _editor_interface.get_selection()
	if selection == null:
		return targets
	for node_any in selection.get_selected_nodes():
		if node_any is GeometryInstance3D or node_any is CSGShape3D:
			targets.append(node_any)
	return targets


func _build_material_profile_detail_text(profile: Dictionary, targets: Array, scene_path: String, bound_to_selected_profile: int, bound_target_count: int) -> String:
	var lines := PackedStringArray()
	lines.append("Display name: %s" % String(profile.get("display_name", "")))
	lines.append("Logic: %s" % String(profile.get("logic_label", profile.get("class_name", ""))))
	lines.append("Class: %s" % String(profile.get("class_name", "")))
	lines.append("Resource: %s" % String(profile.get("resource_path", "")))
	var shader_path := String(profile.get("shader_path", ""))
	if not shader_path.is_empty():
		lines.append("Shader: %s" % shader_path)
	lines.append("DB usage count: %d" % int(profile.get("last_usage_count", 0)))
	lines.append("Source scene: %s" % String(profile.get("source_scene_path", "")))
	lines.append("Assignable targets now: %d" % targets.size())
	lines.append("Current scene: %s" % ("<unsaved>" if scene_path.is_empty() else scene_path))
	lines.append("Bindings already targeting this profile: %d" % bound_to_selected_profile)
	lines.append("Selected targets with any stored binding: %d" % bound_target_count)
	lines.append("")
	lines.append("Binding mode in this slice: GeometryInstance3D -> material_override, CSGShape3D -> material property.")
	return "\n".join(lines)


func _assign_selected_material_profile_pressed() -> void:
	if _database_service == null or _selected_material_profile_id.is_empty():
		return
	var repo := MaterialProfileRepositoryScript.new(_database_service)
	var profile := repo.call("get_material_profile", _selected_material_profile_id) as Dictionary
	if profile.is_empty():
		_append_report("Material assignment skipped: selected database material was not found.")
		return
	var resource_path := String(profile.get("resource_path", "")).strip_edges()
	if resource_path.is_empty():
		_append_report("Material assignment skipped: selected database material has no resource path.")
		return
	var material_any: Variant = load(resource_path)
	if not (material_any is Material):
		_append_report("Material assignment failed: %s did not load as a Material." % resource_path)
		return
	var material := material_any as Material
	var scene_root := _editor_interface.get_edited_scene_root() if _editor_interface != null else null
	if scene_root == null or String(scene_root.scene_file_path).strip_edges().is_empty():
		_append_report("Material binding skipped: open a saved scene before storing DB-backed bindings.")
		return
	var scene_path := String(scene_root.scene_file_path).strip_edges()
	var targets := _get_selected_scene_material_targets()
	if targets.is_empty():
		_append_report("Material assignment skipped: no assignable scene nodes are selected.")
		return
	var binding_repo := SceneBindingRepositoryScript.new(_database_service)
	var asset_repo := AssetRepositoryScript.new(_database_service)
	var asset_row := asset_repo.call("get_asset_by_path", resource_path) as Dictionary
	var source_asset_id := String(asset_row.get("asset_id", ""))
	var applied_count := 0
	var binding_count := 0
	var skipped_targets := PackedStringArray()
	for target in targets:
		var binding_descriptor := _build_material_binding_descriptor_for_target(scene_root, target)
		if binding_descriptor.is_empty():
			skipped_targets.append(target.name)
			continue
		if not _apply_material_binding_to_target(target, material, binding_descriptor):
			skipped_targets.append(String(binding_descriptor.get("node_path", target.name)))
			continue
		applied_count += 1
		var upsert_report: Dictionary = binding_repo.call(
			"upsert_scene_binding",
			scene_path,
			String(binding_descriptor.get("node_path", "")),
			String(binding_descriptor.get("binding_kind", "")),
			String(binding_descriptor.get("binding_key", "")),
			String(binding_descriptor.get("property_path", "")),
			_selected_material_profile_id,
			source_asset_id,
			resource_path,
			"active",
			"Stored from Authoring materials module."
		)
		if bool(upsert_report.get("ok", false)):
			binding_count += 1
	if applied_count == 0 or binding_count == 0:
		_append_report("Material assignment skipped: selected nodes are not assignable targets.")
		return
	_refresh_context_view()
	_refresh_db_status()
	_refresh_module_view()
	var summary := "Bound and applied DB material %s to %d selected scene node(s); stored %d binding(s)." % [resource_path.get_file(), applied_count, binding_count]
	if not skipped_targets.is_empty():
		summary += " Skipped: %s." % ", ".join(skipped_targets)
	_append_report(summary)


func _clear_selected_material_bindings_pressed() -> void:
	if _database_service == null or _editor_interface == null:
		return
	var scene_root := _editor_interface.get_edited_scene_root()
	if scene_root == null or String(scene_root.scene_file_path).strip_edges().is_empty():
		_append_report("Clear bindings skipped: open a saved scene first.")
		return
	var scene_path := String(scene_root.scene_file_path).strip_edges()
	var targets := _get_selected_scene_material_targets()
	if targets.is_empty():
		_append_report("Clear bindings skipped: no assignable scene nodes are selected.")
		return
	var binding_repo := SceneBindingRepositoryScript.new(_database_service)
	var cleared_count := 0
	for target in targets:
		var binding_descriptor := _build_material_binding_descriptor_for_target(scene_root, target)
		if binding_descriptor.is_empty():
			continue
		if binding_repo.call(
			"clear_scene_binding",
			scene_path,
			String(binding_descriptor.get("node_path", "")),
			String(binding_descriptor.get("binding_kind", "")),
			String(binding_descriptor.get("binding_key", ""))
		):
			_clear_material_binding_from_target(target, binding_descriptor)
			cleared_count += 1
	if cleared_count == 0:
		_append_report("Clear bindings skipped: no stored bindings matched the selected nodes.")
		return
	_refresh_db_status()
	_refresh_module_view()
	_append_report("Cleared %d stored material binding(s) from the selected scene nodes." % cleared_count)


func _build_material_binding_descriptor_for_target(scene_root: Node, target: Node) -> Dictionary:
	if scene_root == null or target == null or not scene_root.is_ancestor_of(target):
		return {}
	var node_path := String(scene_root.get_path_to(target))
	if node_path.is_empty():
		return {}
	if target is GeometryInstance3D:
		return {
			"node_path": node_path,
			"binding_kind": "material_override",
			"binding_key": "material_override",
			"property_path": "material_override",
		}
	if target is CSGShape3D:
		return {
			"node_path": node_path,
			"binding_kind": "property_ref",
			"binding_key": "material",
			"property_path": "material",
		}
	return {}


func _apply_material_binding_to_target(target: Node, material: Material, binding_descriptor: Dictionary) -> bool:
	var binding_kind := String(binding_descriptor.get("binding_kind", ""))
	var property_path := String(binding_descriptor.get("property_path", ""))
	match binding_kind:
		"material_override":
			if target is GeometryInstance3D:
				(target as GeometryInstance3D).material_override = material
				return true
		"property_ref":
			if not property_path.is_empty():
				target.set(property_path, material)
				return true
	return false


func _clear_material_binding_from_target(target: Node, binding_descriptor: Dictionary) -> void:
	if target == null:
		return
	var binding_kind := String(binding_descriptor.get("binding_kind", ""))
	var property_path := String(binding_descriptor.get("property_path", ""))
	match binding_kind:
		"material_override":
			if target is GeometryInstance3D:
				(target as GeometryInstance3D).material_override = null
		"property_ref":
			if not property_path.is_empty():
				target.set(property_path, null)


func _binding_matches_material_profile(binding_row: Dictionary, profile: Dictionary) -> bool:
	if binding_row.is_empty() or profile.is_empty():
		return false
	var source_record_id := String(binding_row.get("source_record_id", "")).strip_edges()
	var profile_id := String(profile.get("id", "")).strip_edges()
	if not source_record_id.is_empty() and not profile_id.is_empty() and source_record_id == profile_id:
		return true
	var resource_path := String(binding_row.get("resource_path", "")).strip_edges()
	return not resource_path.is_empty() and resource_path == String(profile.get("resource_path", "")).strip_edges()


func apply_scene_bindings_to_open_scene(reason: String = "") -> Dictionary:
	if _database_service == null or _editor_interface == null:
		return {"ok": false, "error": "Authoring workspace is not ready."}
	var scene_root := _editor_interface.get_edited_scene_root()
	if scene_root == null:
		return {
			"ok": true,
			"error": "",
			"scene_path": "",
			"binding_count": 0,
			"applied_count": 0,
			"skipped_count": 0,
			"missing_node_paths": PackedStringArray(),
			"missing_resource_paths": PackedStringArray(),
			"invalid_bindings": PackedStringArray(),
		}
	var binding_repo := SceneBindingRepositoryScript.new(_database_service)
	var report: Dictionary = binding_repo.call("apply_bindings_to_scene", scene_root)
	_handle_scene_binding_apply_report(report, reason)
	return report


func notify_scene_binding_report(report: Dictionary, reason: String = "") -> void:
	_handle_scene_binding_apply_report(report, reason)


func _handle_scene_binding_apply_report(report: Dictionary, reason: String = "") -> void:
	if report.is_empty():
		return
	if not bool(report.get("ok", false)):
		_append_report("Scene binding apply failed%s: %s" % [_format_scene_binding_reason(reason), String(report.get("error", "Unknown error."))])
		return
	_refresh_scene_bindings_view()
	if _materials_panel != null and _materials_panel.visible:
		_refresh_materials_panel()
	var binding_count := int(report.get("binding_count", 0))
	var applied_count := int(report.get("applied_count", 0))
	var skipped_count := int(report.get("skipped_count", 0))
	var missing_node_paths: PackedStringArray = report.get("missing_node_paths", PackedStringArray())
	var missing_resource_paths: PackedStringArray = report.get("missing_resource_paths", PackedStringArray())
	var invalid_bindings: PackedStringArray = report.get("invalid_bindings", PackedStringArray())
	if binding_count == 0 and missing_node_paths.is_empty() and missing_resource_paths.is_empty() and invalid_bindings.is_empty():
		return
	var summary := "Applied %d / %d stored scene binding(s)%s." % [applied_count, binding_count, _format_scene_binding_reason(reason)]
	if skipped_count > 0:
		summary += " Skipped: %d." % skipped_count
	if not missing_node_paths.is_empty():
		summary += " Missing nodes: %s." % ", ".join(missing_node_paths)
	if not missing_resource_paths.is_empty():
		summary += " Missing resources: %s." % ", ".join(missing_resource_paths)
	if not invalid_bindings.is_empty():
		summary += " Invalid bindings: %s." % ", ".join(invalid_bindings)
	_append_report(summary)


func _format_scene_binding_reason(reason: String) -> String:
	var normalized := reason.strip_edges()
	return "" if normalized.is_empty() else " (%s)" % normalized


func _edit_selected_material_profile_pressed() -> void:
	if _database_service == null or _editor_interface == null or _selected_material_profile_id.is_empty():
		return
	var repo := MaterialProfileRepositoryScript.new(_database_service)
	var profile := repo.call("get_material_profile", _selected_material_profile_id) as Dictionary
	if profile.is_empty():
		return
	var resource_path := String(profile.get("resource_path", "")).strip_edges()
	if resource_path.is_empty():
		return
	var material_any: Variant = load(resource_path)
	if material_any is Material:
		_editor_interface.edit_resource(material_any)


func _finish_material_extraction_job() -> void:
	if _material_extraction_job.is_empty():
		_material_extraction_running = false
		_set_material_extraction_controls_enabled(true)
		return
	var report: Dictionary = _material_extraction_tool.call("finish_extraction_job", _material_extraction_job)
	_material_extraction_running = false
	_set_material_extraction_controls_enabled(true)
	_refresh_db_status()
	_refresh_catalog_views()
	_refresh_module_view()
	_material_extraction_job = {}
	if bool(report.get("ok", false)):
		_append_report(
			"Material extraction complete: %d scenes scanned, %d scenes updated, %d materials externalized into %s. DB intake is manual in this flow." %
			[
				int(report.get("processed_scene_count", 0)),
				int(report.get("updated_scene_count", 0)),
				int(report.get("saved_material_count", 0)),
				ProjectRootsScript.DESIGNATED_MATERIAL_ROOT,
			]
		)
	else:
		_append_report("Material extraction completed with issues: %s" % String(report.get("error", "Unknown error.")))


func _set_material_extraction_controls_enabled(enabled: bool) -> void:
	if _extract_project_materials_button != null:
		_extract_project_materials_button.disabled = not enabled
	if _import_selected_assets_button != null:
		_import_selected_assets_button.disabled = not enabled
	if _import_selected_materials_button != null:
		_import_selected_materials_button.disabled = not enabled


func _append_report(message: String) -> void:
	var prefix := "[%s] " % Time.get_time_string_from_system()
	if _report_text.text.is_empty():
		_report_text.text = prefix + message
	else:
		_report_text.text += "\n" + prefix + message
	_report_text.scroll_vertical = _report_text.get_line_count()


func _on_context_changed(_snapshot: Dictionary) -> void:
	_refresh_context_view()
	_refresh_module_view()


func _apply_scene_policy_for_active_module() -> void:
	if _context == null or not _context.has_method("set_scene_interaction_policy"):
		return
	var policy: Dictionary = MODULE_SCENE_POLICIES.get(_active_module, MODULE_SCENE_POLICIES.get("Overview", {}))
	_context.call("set_scene_interaction_policy", policy)
