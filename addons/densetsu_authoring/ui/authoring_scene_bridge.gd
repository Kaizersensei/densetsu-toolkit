@tool
extends PanelContainer

const BiomeRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/biome_repository.gd")
const AutocliffDockScript := preload("res://addons/densetsu_autocliff/autocliff_dock.gd")
const TerrainProcgenFieldServiceScript := preload("res://addons/densetsu_authoring/tools/terrain_procgen_field_service.gd")
const TerrainBiomeLinkBridgeScript := preload("res://addons/densetsu_authoring/tools/terrain_biome_link_bridge.gd")
const ProcgenFieldCanvasScript := preload("res://addons/densetsu_authoring/ui/procgen_field_canvas.gd")
const ProcgenFieldEditorWindowScript := preload("res://addons/densetsu_authoring/ui/procgen_field_editor_window.gd")
const WaterSurfaceControllerScript := preload("res://engine3d/water/DensetsuWaterSurfaceController3D.gd")

const SURFACE_DIRT := "dirt"
const SURFACE_GRASS := "grass"
const SURFACE_ROCK := "rock"
const SURFACE_PATH := "path"
const SURFACE_MUD := "mud"
const SURFACE_SAND := "sand"
const SURFACE_SNOW := "snow"
const SURFACE_WATER_EDGE := "water_edge"
const SURFACE_SPECIAL := "special"
const WATER_EDGE_HEIGHT_METERS := 2.0
const SPLAT_COVERAGE_OVERLAP := 0.5
const SPLAT_BLEND_DOWNSCALE := 2
const SPLAT_SHORELINE_BORDER_BAND_METERS := 0.5
const SPLAT_SNOW_BORDER_BAND_METERS := 0.5
const SPLAT_ADAPTIVE_ROOT_MULTIPLIER := 4
const SPLAT_FLOOR_SOURCE_SCALE := 0.25
const SPLAT_SPECIAL_SOURCE_SCALE := 0.5
const SPLAT_MAX_MERGED_REGIONS_PER_SIDE := 2
const TERRAIN3D_GRASS_MESH_SLOT := 0
const TERRAIN3D_MAP_TYPE_CONTROL := 1
const TERRAIN3D_REGION_TYPE_MAX := 3
const GENERATED_GROUP := "densetsu_authoring_surface_scatter"
const EDITOR_GRASS_GROUP := "densetsu_authoring_editor_grass_preview"
const PASS_ROLE_RUNTIME_GRASS := "runtime_grass"
const PASS_ROLE_ROCKS := "rock_scatter_persistent"
const PASS_ROLE_TREES := "tree_scatter_persistent"
const PASS_ROLE_GROUND_FOLIAGE := "ground_foliage_persistent"
const PROCGEN_SCOPE_SELECTED_REGIONS := "selected_regions"
const PROCGEN_SCOPE_CAMERA_AREA := "camera_area"

var _editor_interface: EditorInterface = null
var _context: RefCounted = null
var _database_service: RefCounted = null

var _status_label: Label = null
var _target_label: Label = null
var _region_label: Label = null
var _surface_set_label: Label = null
var _height_status_label: Label = null
var _height_summary_label: Label = null
var _splat_scope_note_label: Label = null
var _progress_label: Label = null
var _progress_bar: ProgressBar = null
var _procgen_scope_option: OptionButton = null
var _composite_biome_option: OptionButton = null
var _biome_preset_option: OptionButton = null
var _region_list: ItemList = null
var _height_source_path_edit: LineEdit = null
var _height_preview_rect: TextureRect = null
var _height_block_size_spin: SpinBox = null
var _height_min_spin: SpinBox = null
var _height_max_spin: SpinBox = null
var _height_blur_spin: SpinBox = null
var _height_source_dialog: EditorFileDialog = null
var _reset_terrain_confirm_dialog: ConfirmationDialog = null
var _field_controls: Dictionary = {}
var _splat_preview_text: TextEdit = null
var _resolver_probe_text: TextEdit = null
var _scatter_preview_text: TextEdit = null
var _clear_pick_button: Button = null
var _area_size_spin: SpinBox = null
var _sample_spacing_spin: SpinBox = null
var _weight_blur_spin: SpinBox = null
var _weight_relax_spin: SpinBox = null
var _grass_slope_max_spin: SpinBox = null
var _rock_slope_min_spin: SpinBox = null
var _rock_shoulder_spin: SpinBox = null
var _emit_rock_splat_check: CheckBox = null
var _water_edge_slope_max_spin: SpinBox = null
var _underwater_rock_mix_spin: SpinBox = null
var _snow_enabled_check: CheckBox = null
var _snow_line_spin: SpinBox = null
var _water_edge_enabled_check: CheckBox = null
var _water_edge_height_spin: SpinBox = null
var _scatter_spacing_spin: SpinBox = null
var _scatter_density_spin: SpinBox = null
var _scatter_seed_spin: SpinBox = null
var _grass_density_spin: SpinBox = null
var _grass_scale_min_spin: SpinBox = null
var _grass_scale_max_spin: SpinBox = null
var _grass_jitter_spin: SpinBox = null
var _grass_yaw_jitter_spin: SpinBox = null
var _use_multimesh_check: CheckBox = null
var _generate_rocks_check: CheckBox = null
var _generate_trees_check: CheckBox = null
var _generate_ground_foliage_check: CheckBox = null
var _setup_grass_mesh_slot_button: Button = null
var _rebuild_terrain3d_grass_button: Button = null
var _clear_terrain3d_grass_button: Button = null
var _active_procgen_target: Dictionary = {}
var _active_biome_field_image: Image = null
var _active_topology_field_image: Image = null
var _active_biome_field_revision: int = 0
var _active_topology_field_revision: int = 0
var _suppress_region_sync: bool = false
var _suppress_procgen_target_option_signals: bool = false
var _suppress_biome_preset_signal: bool = false
var _suppress_height_config_signals: bool = false
var _suppress_splat_config_signals: bool = false
var _suppress_biome_mix_signals: bool = false
var _suppress_persistent_pass_signals: bool = false
var _preview_refresh_timer: Timer = null
var _bridge_refresh_timer: Timer = null
var _dirty_commit_timer: Timer = null
var _pending_refresh_snapshot: Dictionary = {}
var _pending_refresh_force: bool = false
var _pending_preview_include_grass_status: bool = false
var _last_refreshed_scene_path: String = ""
var _last_refreshed_terrain_path: String = ""
var _sticky_scene_path: String = ""
var _sticky_terrain_path: String = ""
var _pending_dirty_scene_path: String = ""
var _pending_dirty_terrain_path: String = ""
var _pending_dirty_regions: Array = []
var _pending_dirty_domains: Dictionary = {}
var _pending_dirty_reason: String = ""
var _preview_request_serial: int = 0
var _suppress_biome_seed_signals: bool = false
var _biome_seed_dirty: bool = false
var _surface_resolution_cache_key: String = ""
var _surface_resolution_cache: Dictionary = {}
var _splat_compile_cache: Dictionary = {}
var _progress_context_label: String = ""
var _field_service: RefCounted = TerrainProcgenFieldServiceScript.new()
var _stage_section_states: Dictionary = {
	"target": true,
	"height": false,
	"fields": true,
	"splat": true,
	"grass": false,
	"scatter": false,
}


func setup(editor_interface: EditorInterface, context: RefCounted, database_service: RefCounted) -> void:
	_editor_interface = editor_interface
	_context = context
	_database_service = database_service
	_build_ui()
	if _context != null and _context.has_signal("changed") and not _context.changed.is_connected(_on_context_changed):
		_context.changed.connect(_on_context_changed)
	_queue_bridge_refresh(_snapshot(), true)


func open_field_editor(field_kind: String = TerrainProcgenFieldServiceScript.BIOME_FIELD) -> void:
	_open_field_editor_pressed(field_kind)


func _build_ui() -> void:
	custom_minimum_size = Vector2(340, 0)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var shell := VBoxContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(shell)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(scroll)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(root)

	var title_label := Label.new()
	title_label.text = "Terrain Procgen"
	title_label.tooltip_text = "Manual Terrain3D procgen pipeline: target, height, fields, splat, grass, and persistent scatter."
	root.add_child(title_label)

	_status_label = _make_wrapped_label()
	root.add_child(_status_label)
	_target_label = _make_wrapped_label()
	root.add_child(_target_label)
	_region_label = _make_wrapped_label()
	root.add_child(_region_label)
	_surface_set_label = _make_wrapped_label()
	root.add_child(_surface_set_label)
	var progress_strip := VBoxContainer.new()
	progress_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.add_child(progress_strip)
	_progress_label = _make_wrapped_label()
	_progress_label.visible = false
	progress_strip.add_child(_progress_label)
	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 1.0
	_progress_bar.step = 0.001
	_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_bar.visible = false
	progress_strip.add_child(_progress_bar)
	_preview_refresh_timer = Timer.new()
	_preview_refresh_timer.one_shot = true
	_preview_refresh_timer.wait_time = 0.6
	_preview_refresh_timer.timeout.connect(_on_preview_refresh_timeout)
	add_child(_preview_refresh_timer)
	_bridge_refresh_timer = Timer.new()
	_bridge_refresh_timer.one_shot = true
	_bridge_refresh_timer.wait_time = 0.12
	_bridge_refresh_timer.timeout.connect(_on_bridge_refresh_timeout)
	add_child(_bridge_refresh_timer)
	_dirty_commit_timer = Timer.new()
	_dirty_commit_timer.one_shot = true
	_dirty_commit_timer.wait_time = 0.4
	_dirty_commit_timer.timeout.connect(_on_dirty_commit_timeout)
	add_child(_dirty_commit_timer)

	_height_source_dialog = EditorFileDialog.new()
	_height_source_dialog.access = EditorFileDialog.ACCESS_FILESYSTEM
	_height_source_dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
	_height_source_dialog.title = "Select Heightmap Source"
	_height_source_dialog.add_filter("*.png,*.jpg,*.jpeg,*.bmp,*.tga,*.webp,*.exr,*.hdr ; Image Files")
	_height_source_dialog.file_selected.connect(_height_source_file_selected)
	add_child(_height_source_dialog)
	_reset_terrain_confirm_dialog = ConfirmationDialog.new()
	_reset_terrain_confirm_dialog.title = "Reset Terrain"
	_reset_terrain_confirm_dialog.dialog_text = "Reset the selected Terrain3D target to one flat origin region and clear its procgen state?"
	_reset_terrain_confirm_dialog.confirmed.connect(_reset_terrain_confirmed)
	add_child(_reset_terrain_confirm_dialog)

	var target_stage := _add_stage_section(root, "target", "1 Terrain Target", "Pick the active Terrain3D target, scope mode, composite biome, and working regions.")

	var procgen_form := GridContainer.new()
	procgen_form.columns = 2
	procgen_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_stage.add_child(procgen_form)

	var scope_label := Label.new()
	scope_label.text = "Scope mode"
	scope_label.tooltip_text = "Selected Regions uses the region list. Camera Area uses the editor camera as the center of a square scope."
	procgen_form.add_child(scope_label)
	_procgen_scope_option = OptionButton.new()
	_procgen_scope_option.add_item("Selected Regions")
	_procgen_scope_option.set_item_metadata(0, PROCGEN_SCOPE_SELECTED_REGIONS)
	_procgen_scope_option.add_item("Camera Area")
	_procgen_scope_option.set_item_metadata(1, PROCGEN_SCOPE_CAMERA_AREA)
	_procgen_scope_option.item_selected.connect(_procgen_scope_mode_selected)
	procgen_form.add_child(_procgen_scope_option)

	var biome_label := Label.new()
	biome_label.text = "Composite biome"
	biome_label.tooltip_text = "Active biome recipe for field generation and surface-family resolution."
	procgen_form.add_child(biome_label)
	_composite_biome_option = OptionButton.new()
	_composite_biome_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_composite_biome_option.item_selected.connect(_active_composite_biome_selected)
	procgen_form.add_child(_composite_biome_option)

	var terrain_actions := HBoxContainer.new()
	target_stage.add_child(terrain_actions)
	var setup_biome_target_button := Button.new()
	setup_biome_target_button.text = "Setup Terrain Materials"
	setup_biome_target_button.tooltip_text = "Link the selected Terrain3D target into authoring, ensure the static semantic slot count exists, and seed the default slot bindings."
	setup_biome_target_button.pressed.connect(_setup_terrain_biome_target_pressed)
	terrain_actions.add_child(setup_biome_target_button)

	var region_header := Label.new()
	region_header.text = "Regions"
	region_header.tooltip_text = "Selected regions are the default procgen scope. Camera Area only applies when that scope mode is selected."
	target_stage.add_child(region_header)

	_region_list = ItemList.new()
	_region_list.custom_minimum_size = Vector2(0, 120)
	_region_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_region_list.select_mode = ItemList.SELECT_MULTI
	_region_list.allow_reselect = true
	_region_list.multi_selected.connect(_region_list_multi_selected)
	target_stage.add_child(_region_list)

	var region_actions := HBoxContainer.new()
	target_stage.add_child(region_actions)
	var select_all_regions_button := Button.new()
	select_all_regions_button.text = "Select All"
	select_all_regions_button.tooltip_text = "Select every linked Terrain3D region in the current target."
	select_all_regions_button.pressed.connect(_select_all_regions_pressed)
	region_actions.add_child(select_all_regions_button)
	var select_dirty_regions_button := Button.new()
	select_dirty_regions_button.text = "Select Dirty"
	select_dirty_regions_button.tooltip_text = "Select only regions currently marked dirty by procgen edits."
	select_dirty_regions_button.pressed.connect(_select_dirty_regions_pressed)
	region_actions.add_child(select_dirty_regions_button)
	var to_region_button := Button.new()
	to_region_button.text = "To Region"
	to_region_button.tooltip_text = "Center the editor camera on the first selected region."
	to_region_button.pressed.connect(_focus_selected_region_pressed)
	region_actions.add_child(to_region_button)

	_clear_pick_button = Button.new()
	_clear_pick_button.text = "Clear Pick"
	_clear_pick_button.tooltip_text = "Clear the last clicked terrain sample point used by Probe Pick."
	_clear_pick_button.pressed.connect(_clear_pick_pressed)
	region_actions.add_child(_clear_pick_button)
	var reset_terrain_button := Button.new()
	reset_terrain_button.text = "Reset Terrain"
	reset_terrain_button.tooltip_text = "Destructive. Resets the selected Terrain3D target to one flat origin region and clears target-local procgen state."
	reset_terrain_button.pressed.connect(_reset_terrain_pressed)
	region_actions.add_child(reset_terrain_button)

	root.add_child(HSeparator.new())
	var height_stage := _add_stage_section(root, "height", "2 Height", "Import a grayscale height source into an origin-centered NxN Terrain3D region block.")
	_height_status_label = _make_wrapped_label()
	height_stage.add_child(_height_status_label)
	_height_summary_label = _make_wrapped_label()
	height_stage.add_child(_height_summary_label)

	var height_form := GridContainer.new()
	height_form.columns = 2
	height_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	height_stage.add_child(height_form)

	var height_path_label := Label.new()
	height_path_label.text = "Source image"
	height_form.add_child(height_path_label)
	var height_path_row := HBoxContainer.new()
	height_path_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_height_source_path_edit = LineEdit.new()
	_height_source_path_edit.placeholder_text = "Absolute path or res:// image"
	_height_source_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_height_source_path_edit.text_submitted.connect(_height_source_path_submitted)
	_height_source_path_edit.focus_exited.connect(_commit_height_source_path)
	height_path_row.add_child(_height_source_path_edit)
	var height_browse_button := Button.new()
	height_browse_button.text = "Browse"
	height_browse_button.pressed.connect(_height_source_browse_pressed)
	height_path_row.add_child(height_browse_button)
	height_form.add_child(height_path_row)

	_height_block_size_spin = _add_spin(height_form, "Square block size (N)", 1.0, 10.0, 1.0, 1.0)
	_height_block_size_spin.value_changed.connect(_height_config_value_changed)
	_height_min_spin = _add_spin(height_form, "Min meters", -100000.0, 100000.0, 1.0, 0.0)
	_height_min_spin.value_changed.connect(_height_config_value_changed)
	_height_max_spin = _add_spin(height_form, "Max meters", -100000.0, 100000.0, 1.0, 64.0)
	_height_max_spin.value_changed.connect(_height_config_value_changed)
	_height_blur_spin = _add_spin(height_form, "Blur strength", 0.0, 16.0, 1.0, 0.0)
	_height_blur_spin.value_changed.connect(_height_config_value_changed)

	_height_preview_rect = TextureRect.new()
	_height_preview_rect.custom_minimum_size = Vector2(0, 132)
	_height_preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_height_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	height_stage.add_child(_height_preview_rect)

	var height_actions := HBoxContainer.new()
	height_stage.add_child(height_actions)
	var apply_height_button := Button.new()
	apply_height_button.text = "Apply Height"
	apply_height_button.tooltip_text = "Imports the current height image into an origin-centered NxN Terrain3D region block. Missing regions in that block are created as needed."
	apply_height_button.pressed.connect(_apply_height_pressed)
	height_actions.add_child(apply_height_button)

	root.add_child(HSeparator.new())
	var field_stage := _add_stage_section(root, "fields", "3-4 Biome / Topology Fields", "Edit the typed biome and topology fields that drive SemSurf compilation.")
	var field_tabs := TabContainer.new()
	field_tabs.custom_minimum_size = Vector2(0, 360)
	field_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field_stage.add_child(field_tabs)
	_field_controls[TerrainProcgenFieldServiceScript.BIOME_FIELD] = _build_field_editor(field_tabs, "3 Biome Field", TerrainProcgenFieldServiceScript.BIOME_FIELD)
	_field_controls[TerrainProcgenFieldServiceScript.TOPOLOGY_FIELD] = _build_field_editor(field_tabs, "4 Topology Field", TerrainProcgenFieldServiceScript.TOPOLOGY_FIELD)
	_biome_preset_option = _field_controls.get(TerrainProcgenFieldServiceScript.BIOME_FIELD, {}).get("preset_option", null) as OptionButton

	root.add_child(HSeparator.new())
	var splat_stage := _add_stage_section(root, "splat", "5 Coarse Splat", "Compile biome/topology influence into coarse Terrain3D floor-family weights. Terrain3D shader overlays own local rock, snow, and shoreline nuance.")
	_splat_scope_note_label = _make_wrapped_label()
	splat_stage.add_child(_splat_scope_note_label)
	var splat_form := GridContainer.new()
	splat_form.columns = 2
	splat_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	splat_stage.add_child(splat_form)
	_area_size_spin = _add_spin(splat_form, "Camera area size", 16.0, 8192.0, 1.0, 256.0)
	_weight_blur_spin = _add_spin(splat_form, "Weight blur radius", 0.0, 12.0, 1.0, 2.0)
	_weight_blur_spin.value_changed.connect(_splat_post_compile_config_value_changed)
	_weight_relax_spin = _add_spin(splat_form, "Weight relax strength", 0.0, 1.0, 0.05, 0.0)
	_weight_relax_spin.value_changed.connect(_splat_post_compile_config_value_changed)
	_emit_rock_splat_check = CheckBox.new()
	_emit_rock_splat_check.text = "Emit rock into saved splat"
	_emit_rock_splat_check.tooltip_text = "Advanced path. Off by default; when disabled, rock remains a derived procgen mask and Terrain3D overlay concern instead of a saved splat surface."
	_emit_rock_splat_check.toggled.connect(_splat_lattice_config_toggled)
	splat_form.add_child(_emit_rock_splat_check)
	splat_form.add_child(Control.new())
	_rock_slope_min_spin = _add_spin(splat_form, "Rock min slope", 0.0, 90.0, 0.5, 52.0)
	_rock_slope_min_spin.value_changed.connect(_splat_lattice_config_value_changed)
	_rock_shoulder_spin = _add_spin(splat_form, "Rock shoulder", 0.0, 30.0, 0.5, 8.0)
	_rock_shoulder_spin.value_changed.connect(_splat_lattice_config_value_changed)
	_underwater_rock_mix_spin = _add_spin(splat_form, "Underwater rock mix", 0.0, 1.0, 0.05, 0.15)
	_underwater_rock_mix_spin.value_changed.connect(_splat_lattice_config_value_changed)

	_splat_preview_text = TextEdit.new()
	_splat_preview_text.editable = false
	_splat_preview_text.custom_minimum_size = Vector2(0, 120)
	_splat_preview_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	splat_stage.add_child(_splat_preview_text)

	var splat_actions := HBoxContainer.new()
	splat_stage.add_child(splat_actions)
	var refresh_button := Button.new()
	refresh_button.text = "Refresh"
	refresh_button.tooltip_text = "Status-only refresh. Re-reads target, region, dirty-state, slot-binding, grass-slot, and saved authoring state without compiling or writing splat data."
	refresh_button.pressed.connect(_preview_pressed)
	splat_actions.add_child(refresh_button)
	var apply_splat_button := Button.new()
	apply_splat_button.text = "Apply Splat"
	apply_splat_button.tooltip_text = "Writes coarse grass / dirt / sand Terrain3D control data for the selected regions, or the camera area when that scope mode is active. Rock splat is optional and off by default."
	apply_splat_button.pressed.connect(_apply_splat_pressed)
	splat_actions.add_child(apply_splat_button)

	var resolver_probe_header := Label.new()
	resolver_probe_header.text = "Resolver Probe"
	resolver_probe_header.tooltip_text = "Inspection tools for one concrete terrain sample point. Use these to debug family, slot, and variant resolution."
	splat_stage.add_child(resolver_probe_header)
	_resolver_probe_text = TextEdit.new()
	_resolver_probe_text.editable = false
	_resolver_probe_text.custom_minimum_size = Vector2(0, 150)
	_resolver_probe_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	splat_stage.add_child(_resolver_probe_text)
	var resolver_actions := HBoxContainer.new()
	splat_stage.add_child(resolver_actions)
	var probe_scope_button := Button.new()
	probe_scope_button.text = "Probe Scope Center"
	probe_scope_button.tooltip_text = "Shows biome/topology weights, family weights, request tags, and slot/variant resolution at the center of the active procgen scope."
	probe_scope_button.pressed.connect(_probe_scope_center_pressed)
	resolver_actions.add_child(probe_scope_button)
	var probe_region_button := Button.new()
	probe_region_button.text = "Probe Selected Region"
	probe_region_button.tooltip_text = "Shows terrain DB/procgen resolution at the center of the first selected Terrain3D region."
	probe_region_button.pressed.connect(_probe_selected_region_pressed)
	resolver_actions.add_child(probe_region_button)
	var probe_pick_button := Button.new()
	probe_pick_button.text = "Probe Pick"
	probe_pick_button.tooltip_text = "Shows terrain DB/procgen resolution at the last clicked point on the active Terrain3D target."
	probe_pick_button.pressed.connect(_probe_picked_point_pressed)
	resolver_actions.add_child(probe_pick_button)
	var probe_camera_button := Button.new()
	probe_camera_button.text = "Probe Camera"
	probe_camera_button.tooltip_text = "Shows terrain DB/procgen resolution at the editor camera's X/Z position."
	probe_camera_button.pressed.connect(_probe_camera_pressed)
	resolver_actions.add_child(probe_camera_button)

	root.add_child(HSeparator.new())
	var grass_stage := _add_stage_section(root, "grass", "6 Terrain3D Grass", "Rebuild Terrain3D-native grass from the compiled grass surface distribution.")
	var grass_actions := HBoxContainer.new()
	grass_stage.add_child(grass_actions)
	_setup_grass_mesh_slot_button = Button.new()
	_setup_grass_mesh_slot_button.text = "Setup Terrain3D Grass Slot"
	_setup_grass_mesh_slot_button.tooltip_text = "Creates a Terrain3D-generated foliage-card mesh slot when the selected terrain has no grass mesh slot yet."
	_setup_grass_mesh_slot_button.pressed.connect(_setup_grass_mesh_slot_pressed)
	grass_actions.add_child(_setup_grass_mesh_slot_button)
	_rebuild_terrain3d_grass_button = Button.new()
	_rebuild_terrain3d_grass_button.text = "Rebuild Terrain3D Grass"
	_rebuild_terrain3d_grass_button.tooltip_text = "Samples grass SemSurf/material distribution and rebuilds Terrain3D instances using mesh slot 0."
	_rebuild_terrain3d_grass_button.pressed.connect(_rebuild_terrain3d_grass_pressed)
	grass_actions.add_child(_rebuild_terrain3d_grass_button)
	_clear_terrain3d_grass_button = Button.new()
	_clear_terrain3d_grass_button.text = "Clear Terrain3D Grass"
	_clear_terrain3d_grass_button.tooltip_text = "Clears Terrain3D instances for mesh slot 0."
	_clear_terrain3d_grass_button.pressed.connect(_clear_terrain3d_grass_pressed)
	grass_actions.add_child(_clear_terrain3d_grass_button)

	var grass_form := GridContainer.new()
	grass_form.columns = 2
	grass_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grass_stage.add_child(grass_form)
	_sample_spacing_spin = _add_spin(grass_form, "Grass sample spacing", 1.0, 256.0, 1.0, 8.0)
	_sample_spacing_spin.value_changed.connect(_grass_scatter_spacing_value_changed)
	_grass_slope_max_spin = _add_spin(grass_form, "Grass max slope", 0.0, 90.0, 0.5, 42.0)
	_grass_slope_max_spin.value_changed.connect(_grass_rule_value_changed)
	_grass_density_spin = _add_spin(grass_form, "Grass density / cell", 0.0, 32.0, 0.25, 1.0)
	_grass_jitter_spin = _add_spin(grass_form, "Grass jitter (m)", 0.0, 64.0, 0.05, 3.5)
	var grass_scale_label := Label.new()
	grass_scale_label.text = "Grass scale min / max"
	grass_form.add_child(grass_scale_label)
	var grass_scale_row := HBoxContainer.new()
	_grass_scale_min_spin = SpinBox.new()
	_grass_scale_min_spin.min_value = 0.01
	_grass_scale_min_spin.max_value = 100.0
	_grass_scale_min_spin.step = 0.01
	_grass_scale_min_spin.value = 0.85
	_grass_scale_min_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grass_scale_row.add_child(_grass_scale_min_spin)
	_grass_scale_max_spin = SpinBox.new()
	_grass_scale_max_spin.min_value = 0.01
	_grass_scale_max_spin.max_value = 100.0
	_grass_scale_max_spin.step = 0.01
	_grass_scale_max_spin.value = 1.25
	_grass_scale_max_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grass_scale_row.add_child(_grass_scale_max_spin)
	grass_form.add_child(grass_scale_row)
	_grass_yaw_jitter_spin = _add_spin(grass_form, "Grass yaw jitter", 0.0, 180.0, 0.5, 180.0)

	root.add_child(HSeparator.new())
	var scatter_stage := _add_stage_section(root, "scatter", "7 Terrain Scatter Passes", "Run detachable persistent passes for rocks, trees, and ground foliage. Runtime grass stays in the Terrain3D grass stage.")
	var scatter_form := GridContainer.new()
	scatter_form.columns = 2
	scatter_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scatter_stage.add_child(scatter_form)
	_scatter_spacing_spin = _add_spin(scatter_form, "Scatter spacing", 1.0, 256.0, 1.0, 12.0)
	_scatter_density_spin = _add_spin(scatter_form, "Persistent density scale", 0.0, 4.0, 0.01, 0.35)
	_scatter_seed_spin = _add_spin(scatter_form, "Seed", 0.0, 2147483647.0, 1.0, 21005.0)

	var rocks_label := Label.new()
	rocks_label.text = "Rocks"
	scatter_form.add_child(rocks_label)
	_generate_rocks_check = CheckBox.new()
	_generate_rocks_check.text = "Enable"
	_generate_rocks_check.tooltip_text = "Generate the persistent rock pass from rock/cliff meaning and rock-prefab metadata."
	_generate_rocks_check.button_pressed = true
	_generate_rocks_check.toggled.connect(_persistent_pass_toggle_changed)
	scatter_form.add_child(_generate_rocks_check)

	var trees_label := Label.new()
	trees_label.text = "Trees"
	scatter_form.add_child(trees_label)
	_generate_trees_check = CheckBox.new()
	_generate_trees_check.text = "Enable"
	_generate_trees_check.tooltip_text = "Generate the persistent tree pass from terrain meaning and tree profile filters."
	_generate_trees_check.button_pressed = true
	_generate_trees_check.toggled.connect(_persistent_pass_toggle_changed)
	scatter_form.add_child(_generate_trees_check)

	var ground_foliage_label := Label.new()
	ground_foliage_label.text = "Ground Foliage"
	scatter_form.add_child(ground_foliage_label)
	_generate_ground_foliage_check = CheckBox.new()
	_generate_ground_foliage_check.text = "Enable"
	_generate_ground_foliage_check.tooltip_text = "Generate persistent non-tree ground foliage. Runtime grass remains separate and non-persistent."
	_generate_ground_foliage_check.button_pressed = true
	_generate_ground_foliage_check.toggled.connect(_persistent_pass_toggle_changed)
	scatter_form.add_child(_generate_ground_foliage_check)

	var multimesh_label := Label.new()
	multimesh_label.text = "Output"
	scatter_form.add_child(multimesh_label)
	_use_multimesh_check = CheckBox.new()
	_use_multimesh_check.text = "Use MultiMesh"
	_use_multimesh_check.tooltip_text = "Prefer grouped MultiMesh output when a scatter entry can use it."
	_use_multimesh_check.button_pressed = true
	scatter_form.add_child(_use_multimesh_check)

	_scatter_preview_text = TextEdit.new()
	_scatter_preview_text.editable = false
	_scatter_preview_text.custom_minimum_size = Vector2(0, 150)
	_scatter_preview_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	scatter_stage.add_child(_scatter_preview_text)

	var scatter_actions := HBoxContainer.new()
	scatter_stage.add_child(scatter_actions)
	var run_chain_button := Button.new()
	run_chain_button.text = "Run Full Chain"
	run_chain_button.tooltip_text = "Recapture terrain meaning from live Terrain3D materials, then run runtime grass, rocks, trees, and ground foliage in the default order."
	run_chain_button.pressed.connect(_run_full_terrain_pass_chain_pressed)
	scatter_actions.add_child(run_chain_button)
	var run_rocks_button := Button.new()
	run_rocks_button.text = "Run Rocks"
	run_rocks_button.tooltip_text = "Run only the persistent rock pass."
	run_rocks_button.pressed.connect(_run_rock_pass_pressed)
	scatter_actions.add_child(run_rocks_button)
	var run_trees_button := Button.new()
	run_trees_button.text = "Run Trees"
	run_trees_button.tooltip_text = "Run only the persistent tree pass."
	run_trees_button.pressed.connect(_run_tree_pass_pressed)
	scatter_actions.add_child(run_trees_button)
	var run_ground_foliage_button := Button.new()
	run_ground_foliage_button.text = "Run Ground Foliage"
	run_ground_foliage_button.tooltip_text = "Run only the persistent ground-foliage pass."
	run_ground_foliage_button.pressed.connect(_run_ground_foliage_pass_pressed)
	scatter_actions.add_child(run_ground_foliage_button)
	var apply_button := Button.new()
	apply_button.text = "Run Enabled Persistent Passes"
	apply_button.tooltip_text = "Run the enabled persistent passes without rebuilding runtime grass."
	apply_button.pressed.connect(_apply_scatter_pressed)
	scatter_actions.add_child(apply_button)
	var clear_generated_button := Button.new()
	clear_generated_button.text = "Clear Generated"
	clear_generated_button.tooltip_text = "Remove generated persistent scatter and stale editor grass preview roots for the active terrain."
	clear_generated_button.pressed.connect(_clear_generated_pressed)
	scatter_actions.add_child(clear_generated_button)


func _make_wrapped_label() -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _make_stage_header(text: String, tooltip: String = "") -> Label:
	var label := Label.new()
	label.text = text
	label.tooltip_text = tooltip
	return label


func _add_stage_section(parent: VBoxContainer, stage_key: String, title: String, tooltip: String = "") -> VBoxContainer:
	var shell := VBoxContainer.new()
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(shell)
	var header := Button.new()
	header.toggle_mode = true
	header.button_pressed = bool(_stage_section_states.get(stage_key, true))
	header.tooltip_text = tooltip
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.add_child(header)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.visible = header.button_pressed
	shell.add_child(body)
	var _refresh_header := func() -> void:
		var expanded := header.button_pressed
		body.visible = expanded
		_stage_section_states[stage_key] = expanded
		header.text = "%s %s" % ["[v]" if expanded else "[>]", title]
	_refresh_header.call()
	header.pressed.connect(func() -> void:
		_refresh_header.call()
	)
	return body


func _add_spin(form: GridContainer, label_text: String, min_value: float, max_value: float, step: float, value: float) -> SpinBox:
	var label := Label.new()
	label.text = label_text
	form.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = min_value
	spin.max_value = max_value
	spin.step = step
	spin.value = value
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(spin)
	return spin


func _height_source_browse_pressed() -> void:
	if _height_source_dialog != null:
		_height_source_dialog.popup_centered_ratio(0.75)


func _height_source_file_selected(path: String) -> void:
	if _height_source_path_edit != null:
		_height_source_path_edit.text = path
	_commit_height_source_path()


func _height_source_path_submitted(_text: String) -> void:
	_commit_height_source_path()


func _height_config_value_changed(_value: float) -> void:
	_commit_height_stage_config("Height stage config changed.")


func _splat_post_compile_config_value_changed(_value: float) -> void:
	if _suppress_splat_config_signals:
		return
	_commit_splat_stage_config("Splat blend config changed.", ["splat", "grass", "scatter"])


func _splat_lattice_config_value_changed(_value: float) -> void:
	if _suppress_splat_config_signals:
		return
	_commit_splat_stage_config("Splat threshold config changed.", ["splat", "grass", "scatter"])


func _splat_lattice_config_toggled(_pressed: bool) -> void:
	if _suppress_splat_config_signals:
		return
	_commit_splat_stage_config("Splat threshold config changed.", ["splat", "grass", "scatter"])


func _grass_scatter_spacing_value_changed(_value: float) -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if scene_path.is_empty() or terrain_path.is_empty() or terrain_node == null:
		return
	_mark_terrain_procgen_dirty(
		scene_path,
		terrain_path,
		_scope_region_locations(_procgen_scope_descriptor(scene_path, terrain_path, terrain_node)),
		["grass", "scatter"],
		"Grass / scatter sample spacing changed."
	)


func _grass_rule_value_changed(_value: float) -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if scene_path.is_empty() or terrain_path.is_empty() or terrain_node == null:
		return
	_mark_terrain_procgen_dirty(
		scene_path,
		terrain_path,
		_scope_region_locations(_procgen_scope_descriptor(scene_path, terrain_path, terrain_node)),
		["grass", "scatter"],
		"Grass rule config changed."
	)


func _persistent_pass_toggle_changed(_pressed: bool) -> void:
	if _suppress_persistent_pass_signals:
		return
	_persist_persistent_pass_settings("Persistent pass enablement changed.")


func _persist_persistent_pass_settings(reason: String) -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if scene_path.is_empty() or terrain_path.is_empty() or terrain_node == null:
		return
	_upsert_active_procgen_target({
		"rock_pass_enabled": _generate_rocks_check == null or _generate_rocks_check.button_pressed,
		"tree_pass_enabled": _generate_trees_check == null or _generate_trees_check.button_pressed,
		"ground_foliage_pass_enabled": _generate_ground_foliage_check == null or _generate_ground_foliage_check.button_pressed,
	})
	_mark_terrain_procgen_dirty(
		scene_path,
		terrain_path,
		_scope_region_locations(_procgen_scope_descriptor(scene_path, terrain_path, terrain_node)),
		["scatter"],
		reason
	)


func _biome_mix_value_changed(_value: float) -> void:
	if _suppress_biome_mix_signals:
		return
	_commit_biome_mix_config("Biome temperature mix changed.")


func _commit_height_source_path() -> void:
	_commit_height_stage_config("Height source path changed.")


func _commit_height_stage_config(reason: String) -> void:
	if _suppress_height_config_signals:
		return
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if scene_path.is_empty() or terrain_path.is_empty() or terrain_node == null:
		return
	var block_size := _height_block_size()
	var height_range := _normalized_height_meter_range()
	_suppress_height_config_signals = true
	if _height_block_size_spin != null:
		_height_block_size_spin.value = block_size
	if _height_min_spin != null:
		_height_min_spin.value = height_range.x
	if _height_max_spin != null:
		_height_max_spin.value = height_range.y
	_suppress_height_config_signals = false
	_upsert_active_procgen_target({
		"height_field_mode": "image",
		"height_field_source_path": _height_source_path(),
		"height_block_size_regions": block_size,
		"height_min_meters": height_range.x,
		"height_max_meters": height_range.y,
		"height_blur_radius": _height_blur_radius(),
	})
	_mark_terrain_procgen_dirty(scene_path, terrain_path, _height_target_region_locations(block_size), ["height"], reason)
	_refresh_height_ui(scene_path, terrain_path, _active_procgen_target, terrain_node)


func _commit_splat_stage_config(reason: String, dirty_domains: Array = ["splat", "grass", "scatter"]) -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if scene_path.is_empty() or terrain_path.is_empty() or terrain_node == null:
		return
	_upsert_active_procgen_target({
		"weight_blur_radius": _weight_blur_radius(),
		"weight_relax_strength": _weight_relax_strength(),
		"emit_rock_splat": _emit_rock_splat(),
		"underwater_rock_mix": _underwater_rock_mix(),
	})
	_mark_terrain_procgen_dirty(scene_path, terrain_path, _scope_region_locations(_procgen_scope_descriptor(scene_path, terrain_path, terrain_node)), dirty_domains, reason)


func _commit_biome_mix_config(reason: String) -> void:
	var controls := _field_controls.get(TerrainProcgenFieldServiceScript.BIOME_FIELD, {})
	var formula_edit := controls.get("formula_edit", null) as TextEdit
	var service := TerrainProcgenFieldServiceScript.new()
	var params := service.call("parse_formula_json", TerrainProcgenFieldServiceScript.BIOME_FIELD, formula_edit.text if formula_edit != null else "")
	params = _apply_live_biome_generator_params(params)
	if formula_edit != null and not formula_edit.has_focus():
		formula_edit.text = JSON.stringify(params, "\t")
	_upsert_active_procgen_target({"biome_field_formula_json": JSON.stringify(params)})
	var status_label := controls.get("status_label", null) as Label
	if status_label != null:
		status_label.text = "%s Generate to rebuild." % reason


func _commit_biome_environment_config(reason: String) -> void:
	_commit_biome_mix_config(reason)
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if scene_path.is_empty() or terrain_path.is_empty() or terrain_node == null:
		return
	_mark_terrain_procgen_dirty(
		scene_path,
		terrain_path,
		_scope_region_locations(_procgen_scope_descriptor(scene_path, terrain_path, terrain_node)),
		["splat", "grass", "scatter"],
		reason
	)


func _biome_seed_value_changed(value: float) -> void:
	if _suppress_biome_seed_signals:
		return
	var controls := _field_controls.get(TerrainProcgenFieldServiceScript.BIOME_FIELD, {})
	var formula_edit := controls.get("formula_edit", null) as TextEdit
	var status_label := controls.get("status_label", null) as Label
	var service := TerrainProcgenFieldServiceScript.new()
	var params := service.call("parse_formula_json", TerrainProcgenFieldServiceScript.BIOME_FIELD, formula_edit.text if formula_edit != null else "")
	params = _apply_live_biome_generator_params(params)
	var normalized_seed := clampi(int(round(value)), 0, 2147483647)
	params["seed"] = normalized_seed
	var formula_json := JSON.stringify(params, "\t")
	if formula_edit != null and formula_edit.text != formula_json:
		formula_edit.text = formula_json
	_upsert_active_procgen_target({"biome_field_formula_json": formula_json})
	_biome_seed_dirty = true
	if status_label != null:
		status_label.text = "Seed %d set. Generate to rebuild." % normalized_seed


func _apply_live_biome_generator_params(params: Dictionary) -> Dictionary:
	var out := params.duplicate(true)
	out["cold_mix"] = _biome_mix_spin_value("cold_mix_spin", float(out.get("cold_mix", 1.0)))
	out["temperate_mix"] = _biome_mix_spin_value("temperate_mix_spin", float(out.get("temperate_mix", 1.0)))
	out["warm_mix"] = _biome_mix_spin_value("warm_mix_spin", float(out.get("warm_mix", 1.0)))
	out["seed"] = _current_biome_seed_value(int(out.get("seed", 21005)))
	out["snow_enabled"] = _snow_enabled()
	out["snow_line"] = _snow_line_meters()
	out["shore_enabled"] = _water_edge_enabled()
	out["shore_line"] = _water_edge_height_meters()
	return out


func _biome_environment_value_changed(_value: float) -> void:
	if _suppress_biome_mix_signals:
		return
	_commit_biome_environment_config("Biome environment changed.")


func _biome_environment_value_toggled(_pressed: bool) -> void:
	if _suppress_biome_mix_signals:
		return
	_commit_biome_environment_config("Biome environment changed.")


func _height_source_path() -> String:
	return String(_height_source_path_edit.text).strip_edges() if _height_source_path_edit != null else String(_active_procgen_target.get("height_field_source_path", "")).strip_edges()


func _height_block_size() -> int:
	var raw := _height_block_size_spin.value if _height_block_size_spin != null else _active_procgen_target.get("height_block_size_regions", 1)
	return clampi(int(round(float(raw))), 1, 10)


func _normalized_height_meter_range() -> Vector2:
	var min_value := float(_height_min_spin.value if _height_min_spin != null else _active_procgen_target.get("height_min_meters", 0.0))
	var max_value := float(_height_max_spin.value if _height_max_spin != null else _active_procgen_target.get("height_max_meters", 64.0))
	if max_value < min_value:
		max_value = min_value
	return Vector2(min_value, max_value)


func _height_blur_radius() -> int:
	var raw := _height_blur_spin.value if _height_blur_spin != null else _active_procgen_target.get("height_blur_radius", 0)
	return clampi(int(round(float(raw))), 0, 16)


func _weight_blur_radius() -> int:
	var raw := _weight_blur_spin.value if _weight_blur_spin != null else _active_procgen_target.get("weight_blur_radius", 2)
	return clampi(int(round(float(raw))), 0, 12)


func _weight_relax_strength() -> float:
	var raw := _weight_relax_spin.value if _weight_relax_spin != null else _active_procgen_target.get("weight_relax_strength", 0.0)
	return clampf(float(raw), 0.0, 1.0)


func _emit_rock_splat() -> bool:
	if _emit_rock_splat_check != null:
		return _emit_rock_splat_check.button_pressed
	return bool(_active_procgen_target.get("emit_rock_splat", false))


func _water_edge_slope_max() -> float:
	var raw := _water_edge_slope_max_spin.value if _water_edge_slope_max_spin != null else _active_procgen_target.get("water_edge_max_slope", 32.0)
	return clampf(float(raw), 0.0, 90.0)


func _underwater_rock_mix() -> float:
	var raw := _underwater_rock_mix_spin.value if _underwater_rock_mix_spin != null else _active_procgen_target.get("underwater_rock_mix", 0.15)
	return clampf(float(raw), 0.0, 1.0)


func _snow_enabled() -> bool:
	return _snow_enabled_check.button_pressed if _snow_enabled_check != null else bool(_current_biome_formula_dict().get("snow_enabled", true))


func _snow_line_meters() -> float:
	var raw := _snow_line_spin.value if _snow_line_spin != null else _current_biome_formula_dict().get("snow_line", 96.0)
	return float(raw)


func _water_edge_enabled() -> bool:
	return _water_edge_enabled_check.button_pressed if _water_edge_enabled_check != null else bool(_current_biome_formula_dict().get("shore_enabled", true))


func _water_edge_height_meters() -> float:
	var raw := _water_edge_height_spin.value if _water_edge_height_spin != null else _current_biome_formula_dict().get("shore_line", WATER_EDGE_HEIGHT_METERS)
	return maxf(float(raw), 0.0)


func _biome_mix_spin_value(control_key: String, fallback: float) -> float:
	var controls := _field_controls.get(TerrainProcgenFieldServiceScript.BIOME_FIELD, {})
	var spin := controls.get(control_key, null) as SpinBox
	return maxf(float(spin.value if spin != null else fallback), 0.0)


func _biome_seed_spin() -> SpinBox:
	return _field_controls.get(TerrainProcgenFieldServiceScript.BIOME_FIELD, {}).get("seed_spin", null) as SpinBox


func _current_biome_seed_value(fallback: int = 21005) -> int:
	var spin := _biome_seed_spin()
	if spin == null:
		return fallback
	return clampi(int(round(spin.value)), 0, 2147483647)


func _set_biome_seed_ui_value(seed_value: int, mark_manual: bool) -> void:
	var spin := _biome_seed_spin()
	_suppress_biome_seed_signals = true
	if spin != null:
		spin.value = clampi(seed_value, 0, 2147483647)
	_suppress_biome_seed_signals = false
	_biome_seed_dirty = mark_manual


func _next_biome_generation_seed() -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng.randi_range(1, 2147483646)


func _height_target_region_locations(block_size: int) -> Array:
	var out: Array = []
	var normalized_size := clampi(block_size, 1, 10)
	var start := -int(floor(float(normalized_size) * 0.5))
	for region_y in range(start, start + normalized_size):
		for region_x in range(start, start + normalized_size):
			out.append(Vector2i(region_x, region_y))
	return out


func _terrain_height_range(terrain_node: Node3D) -> Vector2:
	if terrain_node == null:
		return Vector2.ZERO
	var data := terrain_node.get("data") as Object
	if data != null and data.has_method("get_height_range"):
		var range_any: Variant = data.call("get_height_range")
		if range_any is Vector2:
			return range_any as Vector2
		if range_any is Array:
			var values := range_any as Array
			if values.size() >= 2:
				return Vector2(float(values[0]), float(values[1]))
	return Vector2.ZERO


func _height_block_summary(terrain_node: Node3D, block_size: int) -> String:
	var normalized_size := clampi(block_size, 1, 10)
	var world_size := _terrain_region_world_size(terrain_node) * float(normalized_size)
	var start := -int(floor(float(normalized_size) * 0.5))
	return "Target block: %dx%d region(s), origin-centered, start r(%d, %d), %.0fm x %.0fm, blur %d." % [
		normalized_size,
		normalized_size,
		start,
		start,
		world_size,
		world_size,
		_height_blur_radius(),
	]


func _refresh_height_preview(source_path: String) -> void:
	if _height_preview_rect == null:
		return
	if source_path.strip_edges().is_empty():
		_height_preview_rect.texture = null
		return
	var service := TerrainProcgenFieldServiceScript.new()
	var image := service.call("load_source_image", source_path) as Image
	if image == null or image.is_empty():
		_height_preview_rect.texture = null
		return
	if image.get_width() > 256 or image.get_height() > 256:
		image.resize(256, 256, Image.INTERPOLATE_BILINEAR)
	_height_preview_rect.texture = ImageTexture.create_from_image(image)


func _height_import_resolution(terrain_node: Node3D, block_size: int) -> int:
	if terrain_node == null or not terrain_node.has_method("get_region_size"):
		return 0
	var region_resolution := int(terrain_node.call("get_region_size"))
	if region_resolution <= 0:
		return 0
	return region_resolution * clampi(block_size, 1, 10)


func _prepare_height_import_image(source_image: Image, import_resolution: int) -> Image:
	if source_image == null or source_image.is_empty() or import_resolution <= 0:
		return null
	var resized: Image = source_image.duplicate()
	if resized.get_width() != import_resolution or resized.get_height() != import_resolution:
		resized.resize(import_resolution, import_resolution, Image.INTERPOLATE_BILINEAR)
	resized.convert(Image.FORMAT_RGBA8)
	var normalized: Image = Image.create(import_resolution, import_resolution, false, Image.FORMAT_RF)
	for y in range(import_resolution):
		for x in range(import_resolution):
			var color: Color = resized.get_pixel(x, y)
			var luminance := clampf(color.r * 0.2126 + color.g * 0.7152 + color.b * 0.0722, 0.0, 1.0)
			normalized.set_pixel(x, y, Color(luminance, 0.0, 0.0, 1.0))
		if y % 64 == 0:
			_set_progress("Preparing height import...", 0.08 + 0.72 * (float(y) / float(maxi(import_resolution - 1, 1))))
			await get_tree().process_frame
	_set_progress("Preparing height import...", 0.8)
	return normalized


func _apply_height_blur(image: Image, blur_radius: int) -> Image:
	if image == null or image.is_empty() or blur_radius <= 0:
		return image
	var width := image.get_width()
	var height := image.get_height()
	var divisor := clampi(blur_radius + 1, 1, 16)
	var target_width := maxi(int(round(float(width) / float(divisor))), 1)
	var target_height := maxi(int(round(float(height) / float(divisor))), 1)
	if target_width == width and target_height == height:
		return image
	var softened: Image = image.duplicate()
	softened.resize(target_width, target_height, Image.INTERPOLATE_BILINEAR)
	_set_progress("Softening height import...", 0.9)
	await get_tree().process_frame
	softened.resize(width, height, Image.INTERPOLATE_BILINEAR)
	_set_progress("Softening height import...", 0.96)
	return softened


func _height_import_world_origin(terrain_node: Node3D, block_size: int) -> Vector3:
	if terrain_node == null:
		return Vector3.ZERO
	var start := -int(floor(float(clampi(block_size, 1, 10)) * 0.5))
	var region_world_size := _terrain_region_world_size(terrain_node)
	return terrain_node.to_global(Vector3(float(start) * region_world_size, 0.0, float(start) * region_world_size))


func _build_field_editor(parent: TabContainer, tab_name: String, field_kind: String) -> Dictionary:
	var page := VBoxContainer.new()
	page.name = tab_name
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(page)

	var status_label := _make_wrapped_label()
	page.add_child(status_label)

	var palette_form := GridContainer.new()
	palette_form.columns = 2
	palette_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(palette_form)

	var palette_label := Label.new()
	palette_label.text = "Paint key"
	palette_label.tooltip_text = "Current palette entry used when painting in the field editor window."
	palette_form.add_child(palette_label)
	var palette_option := OptionButton.new()
	palette_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	palette_form.add_child(palette_option)
	var palette := TerrainProcgenFieldServiceScript.BIOME_PALETTE if field_kind == TerrainProcgenFieldServiceScript.BIOME_FIELD else TerrainProcgenFieldServiceScript.TOPOLOGY_PALETTE
	for entry_any in palette:
		if not (entry_any is Dictionary):
			continue
		var entry := entry_any as Dictionary
		var item_index := palette_option.item_count
		palette_option.add_item(String(entry.get("label", entry.get("key", ""))))
		palette_option.set_item_metadata(item_index, String(entry.get("key", "")))
	palette_option.item_selected.connect(_field_palette_selected.bind(field_kind))

	var brush_label := Label.new()
	brush_label.text = "Brush radius"
	brush_label.tooltip_text = "Brush radius used in the field editor window."
	palette_form.add_child(brush_label)
	var brush_spin := SpinBox.new()
	brush_spin.min_value = 1.0
	brush_spin.max_value = 128.0
	brush_spin.step = 1.0
	brush_spin.value = 8.0
	brush_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brush_spin.value_changed.connect(_field_brush_changed.bind(field_kind))
	palette_form.add_child(brush_spin)

	var preset_option: OptionButton = null
	var cold_mix_spin: SpinBox = null
	var temperate_mix_spin: SpinBox = null
	var warm_mix_spin: SpinBox = null
	var seed_spin: SpinBox = null
	if field_kind == TerrainProcgenFieldServiceScript.BIOME_FIELD:
		var preset_label := Label.new()
		preset_label.text = "Generation preset"
		preset_label.tooltip_text = "Loads stored biome-generation formula settings from the DB."
		palette_form.add_child(preset_label)
		preset_option = OptionButton.new()
		preset_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		preset_option.item_selected.connect(_biome_generation_preset_selected)
		palette_form.add_child(preset_option)

		var mix_label := Label.new()
		mix_label.text = "Temperature band mix"
		mix_label.tooltip_text = "Bias the generated biome field toward cold, temperate, or warm macro distribution."
		page.add_child(mix_label)
		var mix_form := GridContainer.new()
		mix_form.columns = 2
		mix_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_child(mix_form)
		cold_mix_spin = _add_spin(mix_form, "Cold mix", 0.0, 4.0, 0.05, 1.0)
		cold_mix_spin.value_changed.connect(_biome_mix_value_changed)
		temperate_mix_spin = _add_spin(mix_form, "Temperate mix", 0.0, 4.0, 0.05, 1.0)
		temperate_mix_spin.value_changed.connect(_biome_mix_value_changed)
		warm_mix_spin = _add_spin(mix_form, "Warm mix", 0.0, 4.0, 0.05, 1.0)
		warm_mix_spin.value_changed.connect(_biome_mix_value_changed)
		seed_spin = _add_spin(mix_form, "Seed", 0.0, 2147483647.0, 1.0, 21005.0)
		seed_spin.value_changed.connect(_biome_seed_value_changed)
		_snow_enabled_check = CheckBox.new()
		_snow_enabled_check.text = "Enable snow"
		_snow_enabled_check.tooltip_text = "Disable to prevent snowfield generation."
		_snow_enabled_check.toggled.connect(_biome_environment_value_toggled)
		page.add_child(_snow_enabled_check)
		var environment_form := GridContainer.new()
		environment_form.columns = 2
		environment_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_child(environment_form)
		_snow_line_spin = _add_spin(environment_form, "Snow line (m)", -1.0, 100000.0, 1.0, 96.0)
		_snow_line_spin.value_changed.connect(_biome_environment_value_changed)
		_water_edge_enabled_check = CheckBox.new()
		_water_edge_enabled_check.text = "Enable underwater / shoreline mask"
		_water_edge_enabled_check.tooltip_text = "Disable to stop deriving submerged/shoreline state from the height threshold. Ordinary damp transition should come from Terrain3D wetness/color response instead."
		_water_edge_enabled_check.toggled.connect(_biome_environment_value_toggled)
		page.add_child(_water_edge_enabled_check)
		_water_edge_height_spin = _add_spin(environment_form, "Water edge height (m)", 0.0, 100000.0, 0.25, WATER_EDGE_HEIGHT_METERS)
		_water_edge_height_spin.value_changed.connect(_biome_environment_value_changed)

	var canvas := ProcgenFieldCanvasScript.new()
	canvas.field_kind = field_kind
	canvas.set("painting_enabled", false)
	canvas.set("navigation_enabled", false)
	canvas.custom_minimum_size = Vector2(0, 132)
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(canvas)

	var editor_window := ProcgenFieldEditorWindowScript.new()
	editor_window.configure(field_kind, "%s Editor" % tab_name, palette)
	editor_window.field_image_changed.connect(_field_canvas_image_changed.bind(field_kind))
	editor_window.selected_key_changed.connect(_field_window_key_changed)
	editor_window.brush_radius_changed.connect(_field_window_brush_changed)
	add_child(editor_window)

	var formula_edit := TextEdit.new()
	formula_edit.custom_minimum_size = Vector2(0, 84)
	formula_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	formula_edit.text = TerrainProcgenFieldServiceScript.new().call("default_formula_json", field_kind)

	var path_label := _make_wrapped_label()
	page.add_child(path_label)

	var actions := HBoxContainer.new()
	page.add_child(actions)
	var reload_button := Button.new()
	reload_button.text = "Reload"
	reload_button.tooltip_text = "Reload the current field image from its source path."
	reload_button.pressed.connect(_reload_field_pressed.bind(field_kind))
	actions.add_child(reload_button)
	var open_editor_button := Button.new()
	open_editor_button.text = "Open Editor"
	open_editor_button.tooltip_text = "Open the dedicated field editor window for painting."
	open_editor_button.pressed.connect(_open_field_editor_pressed.bind(field_kind))
	actions.add_child(open_editor_button)
	var generate_button := Button.new()
	generate_button.text = "Generate"
	generate_button.tooltip_text = "Rebuild this field from the active formula settings."
	generate_button.pressed.connect(_generate_field_pressed.bind(field_kind))
	actions.add_child(generate_button)
	var save_button := Button.new()
	save_button.text = "Save"
	save_button.tooltip_text = "Write the current in-memory field image back to its source path."
	save_button.pressed.connect(_save_field_pressed.bind(field_kind))
	actions.add_child(save_button)
	var bake_button := Button.new()
	bake_button.text = "Bake"
	bake_button.tooltip_text = "Bake the current in-memory field image to the configured baked output path."
	bake_button.pressed.connect(_bake_field_pressed.bind(field_kind))
	actions.add_child(bake_button)

	return {
		"page": page,
		"status_label": status_label,
		"palette_option": palette_option,
		"brush_spin": brush_spin,
		"canvas": canvas,
		"editor_window": editor_window,
		"formula_edit": formula_edit,
		"path_label": path_label,
		"preset_option": preset_option,
		"cold_mix_spin": cold_mix_spin,
		"temperate_mix_spin": temperate_mix_spin,
		"warm_mix_spin": warm_mix_spin,
		"seed_spin": seed_spin,
	}


func _clear_pick_pressed() -> void:
	if _context != null and _context.has_method("clear_scene_pick"):
		_context.call("clear_scene_pick")


func _reset_terrain_pressed() -> void:
	var snapshot := _snapshot()
	var terrain_node := _get_terrain_node(_terrain_path_from_snapshot(snapshot))
	if terrain_node == null:
		if _height_status_label != null:
			_height_status_label.text = "Reset skipped: select a Terrain3D node first."
		return
	if _reset_terrain_confirm_dialog != null:
		_reset_terrain_confirm_dialog.dialog_text = "Reset `%s` to one flat origin region and clear its procgen state?\nThis clears Terrain3D height/control/grass, generated scatter, and target-local biome/topology references." % terrain_node.name
		_reset_terrain_confirm_dialog.popup_centered()


func _reset_terrain_confirmed() -> void:
	await _perform_reset_terrain()


func _setup_terrain_biome_target_pressed() -> void:
	var snapshot := _snapshot()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		if _status_label != null:
			_status_label.text = "Terrain setup skipped: select a Terrain3D node first."
		return
	var bridge := TerrainBiomeLinkBridgeScript.new()
	var report: Dictionary = bridge.call("link_terrain_node", _editor_interface, terrain_node, false)
	if not bool(report.get("ok", false)):
		if _status_label != null:
			_status_label.text = "Terrain setup failed: %s" % String(report.get("error", "Unknown error."))
		return
	if _status_label != null:
		_status_label.text = "Terrain setup complete: %s | %d slot(s), %d created, %d binding(s) seeded." % [
			String(report.get("display_name", terrain_node.name)),
			int(report.get("total_slot_count", 0)),
			int(report.get("created_slot_count", 0)),
			int(report.get("seeded_slot_count", 0)),
		]
	_queue_bridge_refresh(snapshot, true)


func _setup_grass_mesh_slot_pressed() -> void:
	var snapshot := _snapshot()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		_scatter_preview_text.text = "Grass slot setup skipped: select a Terrain3D node first."
		return
	var setup_report := _setup_terrain3d_grass_mesh_slot(terrain_node)
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var grass_report := _build_grass_surface_status(scene_path, terrain_path, terrain_node)
	_scatter_preview_text.text = "%s\n\n%s" % [
		String(setup_report.get("message", "")),
		_build_scatter_preview_text(terrain_path, grass_report),
	]


func _rebuild_terrain3d_grass_pressed() -> void:
	var snapshot := _snapshot()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		_scatter_preview_text.text = "Terrain3D grass rebuild skipped: select a Terrain3D node first."
		return
	var report := _rebuild_terrain3d_grass_from_distribution(scene_path, terrain_path, terrain_node)
	var grass_report := _build_grass_surface_status(scene_path, terrain_path, terrain_node)
	_scatter_preview_text.text = "%s\n\n%s" % [
		String(report.get("message", "")),
		_build_scatter_preview_text(terrain_path, grass_report),
	]


func _clear_terrain3d_grass_pressed() -> void:
	var terrain_path := _terrain_path_from_snapshot(_snapshot())
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		_scatter_preview_text.text = "Terrain3D grass clear skipped: select a Terrain3D node first."
		return
	var report := _clear_terrain3d_grass_instances(terrain_node)
	_scatter_preview_text.text = String(report.get("message", ""))


func _on_context_changed(snapshot: Dictionary) -> void:
	_queue_bridge_refresh(snapshot, false)


func _queue_bridge_refresh(snapshot: Dictionary = {}, force_target_refresh: bool = false) -> void:
	_pending_refresh_snapshot = snapshot.duplicate(true) if not snapshot.is_empty() else _snapshot()
	_pending_refresh_force = _pending_refresh_force or force_target_refresh
	if _bridge_refresh_timer == null:
		_refresh_from_snapshot(_pending_refresh_snapshot, _pending_refresh_force)
		_pending_refresh_force = false
		return
	_restart_timer_or_defer(_bridge_refresh_timer, &"_deferred_start_bridge_refresh_timer")


func _deferred_start_bridge_refresh_timer() -> void:
	if _bridge_refresh_timer != null and is_inside_tree() and _bridge_refresh_timer.is_inside_tree():
		_bridge_refresh_timer.stop()
		_bridge_refresh_timer.start()


func _on_bridge_refresh_timeout() -> void:
	var snapshot := _pending_refresh_snapshot.duplicate(true) if not _pending_refresh_snapshot.is_empty() else _snapshot()
	var force_refresh := _pending_refresh_force
	_pending_refresh_force = false
	_refresh_from_snapshot(snapshot, force_refresh)


func _refresh_from_snapshot(snapshot: Dictionary, force_target_refresh: bool = false) -> void:
	var active_module := String(snapshot.get("active_module", "Overview"))
	var scene_required := bool(snapshot.get("scene_view_required", false))
	var active_screen := String(snapshot.get("active_editor_screen", ""))
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	if not scene_path.is_empty():
		_sticky_scene_path = scene_path
	if not terrain_path.is_empty():
		_sticky_terrain_path = terrain_path
	var status := ""
	if scene_required:
		status = "%s uses the 3D sidecar." % active_module
	else:
		status = "%s reads the current Terrain3D selection." % active_module
	status += " Camera probe ready." if active_screen.contains("3D") else " Scene selection context only."
	_status_label.text = status
	_target_label.text = "Scene: %s | Terrain: %s" % [_label_or_none(scene_path), _label_or_none(terrain_path)]
	_clear_pick_button.disabled = String(snapshot.get("picked_node_name", "")).strip_edges().is_empty()
	var target_changed := force_target_refresh or scene_path != _last_refreshed_scene_path or terrain_path != _last_refreshed_terrain_path
	if not target_changed:
		return
	if scene_path != _last_refreshed_scene_path or terrain_path != _last_refreshed_terrain_path:
		_invalidate_splat_compile_cache()
	_last_refreshed_scene_path = scene_path
	_last_refreshed_terrain_path = terrain_path
	_refresh_target_summary(scene_path, terrain_path)


func _refresh_target_summary(scene_path: String, terrain_path: String) -> void:
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		_clear_all_editor_grass_previews()
		_active_procgen_target = {}
		_active_biome_field_image = null
		_active_topology_field_image = null
		if _setup_grass_mesh_slot_button != null:
			_setup_grass_mesh_slot_button.disabled = true
		if _rebuild_terrain3d_grass_button != null:
			_rebuild_terrain3d_grass_button.disabled = true
		if _clear_terrain3d_grass_button != null:
			_clear_terrain3d_grass_button.disabled = true
		_region_label.text = "Regions: no target selected."
		_surface_set_label.text = "Set: unavailable."
		if _height_status_label != null:
			_height_status_label.text = "Select a Terrain3D target."
		if _height_summary_label != null:
			_height_summary_label.text = ""
		if _height_preview_rect != null:
			_height_preview_rect.texture = null
		if _splat_scope_note_label != null:
			_splat_scope_note_label.text = "Scope: waiting for target."
		_refresh_procgen_region_list([], {})
		_refresh_height_ui(scene_path, terrain_path, {}, null)
		_refresh_field_ui(scene_path, terrain_path, {})
		_splat_preview_text.text = "Select a Terrain3D target to inspect procgen status."
		if _resolver_probe_text != null:
			_resolver_probe_text.text = "Select a Terrain3D target to inspect one sample point."
		_scatter_preview_text.text = "Persistent scatter is manual."
		_clear_progress()
		return
	if _setup_grass_mesh_slot_button != null:
		_setup_grass_mesh_slot_button.disabled = false
	if _rebuild_terrain3d_grass_button != null:
		_rebuild_terrain3d_grass_button.disabled = false
	if _clear_terrain3d_grass_button != null:
		_clear_terrain3d_grass_button.disabled = false
	var procgen_target := _ensure_procgen_target(scene_path, terrain_path)
	_active_procgen_target = procgen_target.duplicate(true)
	var region_rows := _sync_and_list_procgen_regions(scene_path, terrain_path, terrain_node)
	_region_label.text = "Regions: %d | Selected: %d | Slots: %d" % [_terrain_region_count(terrain_node), _count_selected_regions(region_rows), _terrain_texture_slot_count(terrain_node)]
	_surface_set_label.text = _surface_binding_summary(scene_path, terrain_path).replace("SemSurf set:", "Set:")
	if _splat_scope_note_label != null:
		var scope_mode := String(procgen_target.get("scope_mode", PROCGEN_SCOPE_SELECTED_REGIONS)).strip_edges()
		if scope_mode == PROCGEN_SCOPE_CAMERA_AREA:
			_splat_scope_note_label.text = "Scope: camera area."
		else:
			_splat_scope_note_label.text = "Scope: selected regions."
	_refresh_procgen_target_options(scene_path, terrain_path, procgen_target)
	_refresh_procgen_region_list(region_rows, procgen_target)
	_refresh_height_ui(scene_path, terrain_path, procgen_target, terrain_node)
	_refresh_field_ui(scene_path, terrain_path, procgen_target)
	_splat_preview_text.text = _build_procgen_status_text(scene_path, terrain_path, terrain_node, procgen_target, region_rows)
	if _resolver_probe_text != null:
		_resolver_probe_text.text = "Probe ready. Use Scope, Region, Pick, or Camera."
	_scatter_preview_text.text = _build_scatter_preview_text(terrain_path, _terrain3d_grass_mesh_slot_status(terrain_node))


func _preview_pressed() -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		_splat_preview_text.text = "Refresh failed: select a Terrain3D node first."
		return
	var region_rows := _sync_and_list_procgen_regions(scene_path, terrain_path, terrain_node)
	_refresh_procgen_region_list(region_rows, _active_procgen_target)
	_splat_preview_text.text = _build_procgen_status_text(scene_path, terrain_path, terrain_node, _active_procgen_target, region_rows)
	_scatter_preview_text.text = _build_scatter_preview_text(terrain_path, _terrain3d_grass_mesh_slot_status(terrain_node))


func _probe_scope_center_pressed() -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		if _resolver_probe_text != null:
			_resolver_probe_text.text = "Resolver probe failed: select a Terrain3D node first."
		return
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	var field_rect := scope.get("field_rect", Rect2()) as Rect2
	if absf(field_rect.size.x) <= 0.0001 or absf(field_rect.size.y) <= 0.0001:
		if _resolver_probe_text != null:
			_resolver_probe_text.text = "Resolver probe failed: the active procgen scope has no usable area."
		return
	var center := field_rect.get_center()
	var probe_position := Vector3(center.x, terrain_node.global_position.y, center.y)
	_run_surface_resolver_probe(scene_path, terrain_path, terrain_node, scope, probe_position, "Scope center")


func _probe_selected_region_pressed() -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		if _resolver_probe_text != null:
			_resolver_probe_text.text = "Resolver probe failed: select a Terrain3D node first."
		return
	var region_any: Variant = _first_selected_region_location()
	if not (region_any is Vector2i):
		if _resolver_probe_text != null:
			_resolver_probe_text.text = "Resolver probe failed: select at least one Terrain3D region first."
		return
	var region := region_any as Vector2i
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	var rect := _terrain_region_world_rect(terrain_node, region)
	var center := rect.get_center()
	var probe_position := Vector3(center.x, terrain_node.global_position.y, center.y)
	_run_surface_resolver_probe(scene_path, terrain_path, terrain_node, scope, probe_position, "Selected region r(%d, %d)" % [region.x, region.y])


func _probe_picked_point_pressed() -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		if _resolver_probe_text != null:
			_resolver_probe_text.text = "Resolver probe failed: select a Terrain3D node first."
		return
	var picked_terrain_path := String(snapshot.get("picked_terrain_target_path", "")).strip_edges()
	if not picked_terrain_path.is_empty() and picked_terrain_path != terrain_path:
		if _resolver_probe_text != null:
			_resolver_probe_text.text = "Resolver probe failed: the stored pick belongs to a different Terrain3D target."
		return
	var picked_position_any: Variant = snapshot.get("picked_world_position", Vector3(INF, INF, INF))
	if not (picked_position_any is Vector3) or not (picked_position_any as Vector3).is_finite():
		if _resolver_probe_text != null:
			_resolver_probe_text.text = "Resolver probe failed: click a point on the active Terrain3D target first."
		return
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	_run_surface_resolver_probe(scene_path, terrain_path, terrain_node, scope, picked_position_any as Vector3, "Picked terrain point")


func _probe_camera_pressed() -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		if _resolver_probe_text != null:
			_resolver_probe_text.text = "Resolver probe failed: select a Terrain3D node first."
		return
	var camera_position := _current_editor_camera_position()
	if not camera_position.is_finite():
		if _resolver_probe_text != null:
			_resolver_probe_text.text = "Resolver probe failed: no active 3D editor camera is available."
		return
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	var probe_position := Vector3(camera_position.x, terrain_node.global_position.y, camera_position.z)
	_run_surface_resolver_probe(scene_path, terrain_path, terrain_node, scope, probe_position, "Camera")


func _run_surface_resolver_probe(
	scene_path: String,
	terrain_path: String,
	terrain_node: Node3D,
	scope: Dictionary,
	world_position: Vector3,
	label: String
) -> void:
	if _resolver_probe_text == null:
		return
	var surface_resolution_context := _surface_resolution_context(scene_path, terrain_path)
	var semantic_to_slot := _semantic_to_slot_map(scene_path, terrain_path, terrain_node)
	var supported_semantics := semantic_to_slot.keys()
	var sample := _terrain_sample_metrics(scene_path, terrain_path, terrain_node, scope, world_position)
	if not bool(sample.get("valid", false)):
		_resolver_probe_text.text = "Resolver probe failed: could not sample terrain data at `%s`." % label
		return
	var family_weights := _surface_family_weights_for_sample(sample, surface_resolution_context)
	var floor_weights := _fold_surface_weights_to_supported(
		_surface_semantic_weights_from_family_weights(family_weights, surface_resolution_context),
		supported_semantics
	)
	var special_weights := _special_surface_weights_for_sample(sample, supported_semantics)
	var folded := _compose_control_surface_weights(floor_weights, special_weights, supported_semantics, _special_surface_semantics_for_splat(supported_semantics))
	var ranked := _rank_surface_weights(folded)
	var base_semantic := SURFACE_DIRT
	var overlay_semantic := SURFACE_DIRT
	var blend := 0.0
	if not ranked.is_empty():
		base_semantic = String((ranked[0] as Dictionary).get("semantic", SURFACE_DIRT))
		overlay_semantic = base_semantic
		if ranked.size() > 1:
			overlay_semantic = String((ranked[1] as Dictionary).get("semantic", base_semantic))
			var top_weight := float((ranked[0] as Dictionary).get("weight", 0.0))
			var second_weight := float((ranked[1] as Dictionary).get("weight", 0.0))
			if top_weight + second_weight > 0.0001:
				blend = clampf(second_weight / (top_weight + second_weight), 0.0, 1.0)
	var base_family := _top_family_for_semantic(family_weights, base_semantic, surface_resolution_context)
	var overlay_family := _top_family_for_semantic(family_weights, overlay_semantic, surface_resolution_context)
	var base_request_tags := _variant_request_tags_for_sample(sample, base_semantic, base_family, surface_resolution_context)
	var overlay_request_tags := _variant_request_tags_for_sample(sample, overlay_semantic, overlay_family, surface_resolution_context)
	var base_choice := _resolve_slot_candidate_for_surface_family(base_semantic, base_family, semantic_to_slot, surface_resolution_context, base_request_tags)
	var overlay_choice := _resolve_slot_candidate_for_surface_family(overlay_semantic, overlay_family, semantic_to_slot, surface_resolution_context, overlay_request_tags)
	_resolver_probe_text.text = _build_surface_resolver_probe_text(
		label,
		scope,
		world_position,
		sample,
		family_weights,
		floor_weights,
		special_weights,
		folded,
		base_semantic,
		overlay_semantic,
		base_family,
		overlay_family,
		blend,
		base_request_tags,
		overlay_request_tags,
		base_choice,
		overlay_choice
	)


func _apply_height_pressed() -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		if _height_status_label != null:
			_height_status_label.text = "Apply height failed: select a Terrain3D node first."
		return
	var source_path := _height_source_path()
	if source_path.is_empty():
		if _height_status_label != null:
			_height_status_label.text = "Apply height failed: choose a source image first."
		return
	var data := terrain_node.get("data") as Object
	if data == null or not data.has_method("import_images"):
		if _height_status_label != null:
			_height_status_label.text = "Apply height failed: Terrain3D data import_images() is unavailable."
		return
	var block_size := _height_block_size()
	var block_regions := _height_target_region_locations(block_size)
	_progress_context_label = "Target %s" % _region_locations_label(block_regions)
	var import_resolution := _height_import_resolution(terrain_node, block_size)
	if import_resolution <= 0:
		_progress_context_label = ""
		if _height_status_label != null:
			_height_status_label.text = "Apply height failed: invalid Terrain3D region size."
		return
	var service := TerrainProcgenFieldServiceScript.new()
	_set_progress("Loading height source...", 0.0)
	var source_image := service.call("load_source_image", source_path) as Image
	if source_image == null or source_image.is_empty():
		_clear_progress()
		if _height_status_label != null:
			_height_status_label.text = "Apply height failed: could not load %s." % source_path
		return
	var prepared_image := await _prepare_height_import_image(source_image, import_resolution)
	var blur_radius := _height_blur_radius()
	if blur_radius > 0:
		prepared_image = await _apply_height_blur(prepared_image, blur_radius)
	var height_range := _normalized_height_meter_range()
	var imported_images: Array[Image] = []
	imported_images.resize(3)
	imported_images[0] = prepared_image
	_set_progress("Importing Terrain3D height...", 0.88)
	data.call(
		"import_images",
		imported_images,
		_height_import_world_origin(terrain_node, block_size),
		height_range.x,
		height_range.y - height_range.x
	)
	if data.has_method("calc_height_range"):
		data.call("calc_height_range", true)
	_clear_progress()
	_invalidate_splat_compile_cache()
	if _editor_interface != null and _editor_interface.has_method("mark_scene_as_unsaved"):
		_editor_interface.call("mark_scene_as_unsaved")
	_clear_terrain_procgen_dirty(scene_path, terrain_path, block_regions, ["height"])
	_mark_terrain_procgen_dirty(scene_path, terrain_path, block_regions, ["splat", "grass", "scatter"], "Heightmap applied.")
	_queue_bridge_refresh(snapshot, true)
	if _height_status_label != null:
		_height_status_label.text = "Height import complete: %s -> %dx%d samples over %s." % [
			source_path.get_file(),
			import_resolution,
			import_resolution,
			_height_block_summary(terrain_node, block_size),
		]


func _apply_splat_pressed() -> void:
	var snapshot := _snapshot()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		_splat_preview_text.text = "Apply splat failed: select a Terrain3D node first."
		return
	_set_progress("Compiling SemSurf raster...", 0.0)
	var report := await _apply_procedural_splat(scene_path, terrain_path, terrain_node)
	_clear_progress()
	var message := String(report.get("message", ""))
	if bool(report.get("ok", false)):
		_mark_terrain_procgen_dirty(
			scene_path,
			terrain_path,
			_scope_region_locations(_procgen_scope_descriptor(scene_path, terrain_path, terrain_node)),
			["grass", "scatter"],
			"Splat applied."
		)
		message += "\nGrass and persistent scatter remain manual. Rebuild them explicitly when needed."
	_splat_preview_text.text = message
	var grass_report := _build_grass_surface_status(scene_path, terrain_path, terrain_node)
	_scatter_preview_text.text = _build_scatter_preview_text(terrain_path, grass_report)


func _apply_scatter_pressed() -> void:
	_run_enabled_persistent_passes()


func _run_rock_pass_pressed() -> void:
	_run_single_persistent_pass(PASS_ROLE_ROCKS, "rocks")


func _run_tree_pass_pressed() -> void:
	_run_single_persistent_pass(PASS_ROLE_TREES, "trees")


func _run_ground_foliage_pass_pressed() -> void:
	_run_single_persistent_pass(PASS_ROLE_GROUND_FOLIAGE, "ground foliage")


func _run_full_terrain_pass_chain_pressed() -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if scene_path.is_empty() or terrain_node == null:
		_scatter_preview_text.text = "Full chain skipped: open a scene and select a Terrain3D target."
		return
	var lines := PackedStringArray()
	var recapture := _recapture_material_density_meaning(scene_path, terrain_path, terrain_node)
	lines.append(String(recapture.get("message", "")))
	var grass_report := _rebuild_terrain3d_grass_from_distribution(scene_path, terrain_path, terrain_node)
	lines.append(String(grass_report.get("message", "")))
	for pass_role in [PASS_ROLE_ROCKS, PASS_ROLE_TREES, PASS_ROLE_GROUND_FOLIAGE]:
		var report := _run_persistent_pass(pass_role)
		lines.append(String(report.get("message", "")))
	_scatter_preview_text.text = "\n".join(lines)


func _run_enabled_persistent_passes() -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(_snapshot())
	var scene_root := _edited_scene_root()
	var terrain_node := _get_terrain_node(terrain_path)
	if scene_root == null or terrain_node == null:
		_scatter_preview_text.text = "Apply skipped: open a scene and select a Terrain3D target."
		return
	var enabled_roles := PackedStringArray()
	if _generate_rocks_check == null or _generate_rocks_check.button_pressed:
		enabled_roles.append(PASS_ROLE_ROCKS)
	if _generate_trees_check == null or _generate_trees_check.button_pressed:
		enabled_roles.append(PASS_ROLE_TREES)
	if _generate_ground_foliage_check == null or _generate_ground_foliage_check.button_pressed:
		enabled_roles.append(PASS_ROLE_GROUND_FOLIAGE)
	if enabled_roles.is_empty():
		_scatter_preview_text.text = "Apply skipped: no persistent passes are enabled."
		return
	var total_rows := 0
	for pass_role in enabled_roles:
		total_rows += _collect_scatter_mesh_rows_for_pass(pass_role).size()
	if total_rows <= 0:
		_scatter_preview_text.text = "Apply skipped: no persistent scatter entries are active."
		return
	var messages := PackedStringArray()
	messages.append(String(_recapture_material_density_meaning(scene_path, terrain_path, terrain_node).get("message", "")))
	for pass_role in enabled_roles:
		var report := _run_persistent_pass(pass_role)
		messages.append(String(report.get("message", "")))
	_scatter_preview_text.text = "\n".join(messages)


func _run_single_persistent_pass(pass_role: String, label: String) -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	var messages := PackedStringArray()
	if not scene_path.is_empty() and terrain_node != null:
		messages.append(String(_recapture_material_density_meaning(scene_path, terrain_path, terrain_node).get("message", "")))
	var report := _run_persistent_pass(pass_role)
	messages.append("%s pass: %s" % [label.capitalize(), String(report.get("message", ""))])
	if _scatter_preview_text != null:
		_scatter_preview_text.text = "\n".join(messages)


func _run_persistent_pass(pass_role: String) -> Dictionary:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var scene_root := _edited_scene_root()
	var terrain_node := _get_terrain_node(terrain_path)
	if scene_root == null or terrain_node == null:
		return {"ok": false, "message": "Pass skipped: open a scene and select a Terrain3D target."}
	var rows := _collect_scatter_mesh_rows_for_pass(pass_role)
	if rows.is_empty():
		return {"ok": false, "message": "%s: no active entries." % _persistent_pass_label(pass_role)}
	var grouped := _group_scatter_rows_for_generation(rows)
	var generated := 0
	var failed := 0
	var messages := PackedStringArray()
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	var scope_rects: Array = scope.get("rects", [])
	if scope_rects.is_empty():
		return {"ok": false, "message": "%s: no selected regions or valid camera area available." % _persistent_pass_label(pass_role)}
	for group_key in grouped.keys():
		var rect_index := 0
		for rect_any in scope_rects:
			if not (rect_any is Rect2):
				continue
			var rect := rect_any as Rect2
			var center := Vector3(rect.position.x + rect.size.x * 0.5, terrain_node.global_position.y, rect.position.y + rect.size.y * 0.5)
			var report := _run_autocliff_scatter_group(scene_root, terrain_node, scene_path, terrain_path, "%s_%s_r%d" % [pass_role, String(group_key), rect_index], grouped[group_key], center, rect.size)
			if bool(report.get("ok", false)):
				generated += int(report.get("generated_groups", 0))
			else:
				failed += 1
			messages.append(String(report.get("message", "")))
			rect_index += 1
	if _editor_interface != null and _editor_interface.has_method("mark_scene_as_unsaved") and generated > 0:
		_editor_interface.call("mark_scene_as_unsaved")
	if generated > 0:
		_clear_terrain_procgen_dirty(scene_path, terrain_path, _scope_region_locations(scope), ["scatter"])
	return {
		"ok": failed == 0,
		"generated": generated,
		"failed": failed,
		"message": "%s: %d group(s), %d failed.\n%s" % [_persistent_pass_label(pass_role), generated, failed, "\n".join(messages)],
	}


func _persistent_pass_label(pass_role: String) -> String:
	match pass_role:
		PASS_ROLE_ROCKS:
			return "Rocks"
		PASS_ROLE_TREES:
			return "Trees"
		PASS_ROLE_GROUND_FOLIAGE:
			return "Ground foliage"
		_:
			return pass_role.replace("_", " ").capitalize()


func _clear_generated_pressed() -> void:
	var terrain_path := _terrain_path_from_snapshot(_snapshot())
	var scene_root := _edited_scene_root()
	var terrain_node := _get_terrain_node(terrain_path)
	if scene_root == null or terrain_node == null:
		_scatter_preview_text.text = "Clear skipped: open a scene and select a Terrain3D target."
		return
	var removed := _clear_generated_surface_scatter_roots(scene_root, terrain_node, terrain_path)
	if removed > 0 and _editor_interface != null and _editor_interface.has_method("mark_scene_as_unsaved"):
		_editor_interface.call("mark_scene_as_unsaved")
	var cleared_grass := _clear_editor_grass_preview(terrain_node)
	_scatter_preview_text.text = "Cleared %d scatter root(s) and %d grass preview root(s) for %s." % [removed, cleared_grass, terrain_node.name]


func _build_splat_preview(terrain_node: Node3D) -> Dictionary:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	_surface_resolution_cache_key = ""
	_surface_resolution_cache = {}
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	var semantic_to_slot := _semantic_to_slot_map(scene_path, terrain_path, terrain_node)
	var supported_semantics := semantic_to_slot.keys()
	var scope_rects := _ordered_scope_rects_by_camera(scope)
	if scope_rects.is_empty():
		return {"counts": _empty_splat_counts(), "text": "Splat preview failed: no valid selected scope rects."}
	var counts := _empty_splat_counts()
	var family_counts := {}
	var biome_counts := {}
	var total_control_cells := 0
	var total_blend_cells := 0
	var total_source_cells := 0
	var total_compile_ms := 0
	var total_sampling_ms := 0
	var total_assignment_ms := 0
	var accepted_blocks := 0
	var refined_blocks := 0
	var adaptive_blocks := 0
	var floor_eligible_count := 0
	var floor_refine_eligible_count := 0
	var water_broad_eligible_count := 0
	var water_border_eligible_count := 0
	var snow_broad_eligible_count := 0
	var snow_border_eligible_count := 0
	var rock_eligible_count := 0
	var derived_mask_counts := {}
	for rect_any in scope_rects:
		if not (rect_any is Rect2):
			continue
		var rect_scope := _scope_for_field_rect(scope, rect_any as Rect2)
		var compile := await _compile_surface_weight_raster(scene_path, terrain_path, terrain_node, rect_scope, supported_semantics)
		if not bool(compile.get("ok", false)):
			return {"counts": _empty_splat_counts(), "text": String(compile.get("message", "Splat preview failed."))}
		_merge_surface_counts(counts, compile.get("counts", _empty_splat_counts()) as Dictionary)
		_merge_named_counts(family_counts, compile.get("family_counts", {}) as Dictionary)
		_merge_named_counts(biome_counts, compile.get("biome_counts", {}) as Dictionary)
		_merge_named_counts(derived_mask_counts, compile.get("derived_mask_counts", {}) as Dictionary)
		total_control_cells += int(compile.get("control_raster_width", 0)) * int(compile.get("control_raster_height", 0))
		total_blend_cells += int(compile.get("blend_raster_width", 0)) * int(compile.get("blend_raster_height", 0))
		total_source_cells += int(compile.get("source_lattice_cells", 0))
		total_compile_ms += int(compile.get("compile_ms", 0))
		total_sampling_ms += int(compile.get("sampling_ms", 0))
		total_assignment_ms += int(compile.get("assignment_ms", 0))
		accepted_blocks += int(compile.get("accepted_block_count", 0))
		refined_blocks += int(compile.get("refined_block_count", 0))
		adaptive_blocks += int(compile.get("adaptive_block_count", 0))
		floor_eligible_count += int(compile.get("floor_eligible_count", 0))
		floor_refine_eligible_count += int(compile.get("floor_refine_eligible_count", 0))
		water_broad_eligible_count += int(compile.get("water_broad_eligible_count", 0))
		water_border_eligible_count += int(compile.get("water_border_eligible_count", 0))
		snow_broad_eligible_count += int(compile.get("snow_broad_eligible_count", 0))
		snow_border_eligible_count += int(compile.get("snow_border_eligible_count", 0))
		rock_eligible_count += int(compile.get("rock_eligible_count", 0))
	return {
		"counts": counts,
		"text": _format_splat_preview_text(
			scope,
			counts,
			1,
			"Source lattice %d cell(s) | control cells %d | blend cells %d | compile %.2fs (sampling %.2fs, assignment %.2fs) | accepted blocks %d | refined blocks %d | adaptive splits %d | blur radius %d | relax %.2f | rock splat %s | underwater rock mix %.2f | derived masks shoreline %d snow %d rock %d cliff %d | eligible floor %d refine %d water %d/%d snow %d/%d rock %d | half-res blend yes." % [
				total_source_cells,
				total_control_cells,
				total_blend_cells,
				float(total_compile_ms) / 1000.0,
				float(total_sampling_ms) / 1000.0,
				float(total_assignment_ms) / 1000.0,
				accepted_blocks,
				refined_blocks,
				adaptive_blocks,
				_weight_blur_radius(),
				_weight_relax_strength(),
				"on" if _emit_rock_splat() else "off",
				_underwater_rock_mix(),
				int(derived_mask_counts.get(SURFACE_WATER_EDGE, 0)),
				int(derived_mask_counts.get(SURFACE_SNOW, 0)),
				int(derived_mask_counts.get(SURFACE_ROCK, 0)),
				int(derived_mask_counts.get("cliff_candidate", 0)),
				floor_eligible_count,
				floor_refine_eligible_count,
				water_broad_eligible_count,
				water_border_eligible_count,
				snow_broad_eligible_count,
				snow_border_eligible_count,
				rock_eligible_count,
			],
			family_counts,
			biome_counts
		)
	}


func _apply_procedural_splat(scene_path: String, terrain_path: String, terrain_node: Node3D) -> Dictionary:
	var data := terrain_node.get("data") as Object
	if data == null:
		return {"ok": false, "message": "Apply splat failed: Terrain3D data is unavailable."}
	_surface_resolution_cache_key = ""
	_surface_resolution_cache = {}
	if not _terrain_data_supports_direct_control_write(data):
		return {"ok": false, "message": "Apply splat failed: Terrain3D data does not expose direct control writes."}
	var surface_resolution_context := _surface_resolution_context(scene_path, terrain_path)
	var semantic_to_slot := _semantic_to_slot_map(scene_path, terrain_path, terrain_node)
	var required := [SURFACE_DIRT, SURFACE_GRASS, SURFACE_SAND]
	if _snow_enabled():
		required.append(SURFACE_SNOW)
	if _emit_rock_splat():
		required.append(SURFACE_ROCK)
	for semantic in required:
		if not semantic_to_slot.has(semantic):
			return {"ok": false, "message": "Apply splat failed: no Terrain3D slot binding for `%s`." % semantic}
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	var supported_semantics := semantic_to_slot.keys()
	var work_items := _ordered_scope_work_items(scope, terrain_node)
	if work_items.is_empty():
		return {"ok": false, "message": "Apply splat failed: no selected regions or valid camera area available."}
	var wrote := 0
	var skipped_invalid := 0
	var verify_samples: Array = []
	var family_choice_counts := {}
	var slot_choice_counts := {}
	var variant_choice_counts := {}
	var choice_examples := PackedStringArray()
	var total_compile_ms := 0
	var total_sampling_ms := 0
	var total_assignment_ms := 0
	var total_import_ms := 0
	var total_source_cells := 0
	var total_control_cells := 0
	var total_blend_cells := 0
	var preserved_height_min := INF
	var preserved_height_max := -INF
	var accepted_blocks := 0
	var refined_blocks := 0
	var adaptive_blocks := 0
	var floor_eligible_count := 0
	var floor_refine_eligible_count := 0
	var water_broad_eligible_count := 0
	var water_border_eligible_count := 0
	var snow_broad_eligible_count := 0
	var snow_border_eligible_count := 0
	var rock_eligible_count := 0
	var counts := _empty_splat_counts()
	var single_scope_compile := {}
	for work_index in range(work_items.size()):
		var work_item_any: Variant = work_items[work_index]
		if not (work_item_any is Dictionary):
			continue
		var work_item := work_item_any as Dictionary
		var rect_any: Variant = work_item.get("region_rect", Rect2())
		if not (rect_any is Rect2):
			continue
		_progress_context_label = _work_item_progress_label(work_item, work_index, work_items.size())
		var rect_scope := _scope_for_field_rect(scope, rect_any as Rect2)
		var compile := await _compile_surface_weight_raster(scene_path, terrain_path, terrain_node, rect_scope, supported_semantics)
		if not bool(compile.get("ok", false)):
			_progress_context_label = ""
			return compile
		total_compile_ms += int(compile.get("compile_ms", 0))
		total_sampling_ms += int(compile.get("sampling_ms", 0))
		total_assignment_ms += int(compile.get("assignment_ms", 0))
		total_source_cells += int(compile.get("source_lattice_cells", 0))
		total_control_cells += int(compile.get("control_raster_width", 0)) * int(compile.get("control_raster_height", 0))
		total_blend_cells += int(compile.get("blend_raster_width", 0)) * int(compile.get("blend_raster_height", 0))
		accepted_blocks += int(compile.get("accepted_block_count", 0))
		refined_blocks += int(compile.get("refined_block_count", 0))
		adaptive_blocks += int(compile.get("adaptive_block_count", 0))
		floor_eligible_count += int(compile.get("floor_eligible_count", 0))
		floor_refine_eligible_count += int(compile.get("floor_refine_eligible_count", 0))
		water_broad_eligible_count += int(compile.get("water_broad_eligible_count", 0))
		water_border_eligible_count += int(compile.get("water_border_eligible_count", 0))
		snow_broad_eligible_count += int(compile.get("snow_broad_eligible_count", 0))
		snow_border_eligible_count += int(compile.get("snow_border_eligible_count", 0))
		rock_eligible_count += int(compile.get("rock_eligible_count", 0))
		_merge_surface_counts(counts, compile.get("counts", _empty_splat_counts()) as Dictionary)
		if work_items.size() == 1:
			single_scope_compile = compile
		var import_report := await _import_compiled_splat_control_image(
			data,
			scene_path,
			terrain_path,
			terrain_node,
			rect_scope,
			compile,
			semantic_to_slot,
			surface_resolution_context
		)
		if not bool(import_report.get("ok", false)):
			_progress_context_label = ""
			return import_report
		total_import_ms += int(import_report.get("import_ms", 0))
		preserved_height_min = minf(preserved_height_min, float(import_report.get("preserved_height_min", preserved_height_min)))
		preserved_height_max = maxf(preserved_height_max, float(import_report.get("preserved_height_max", preserved_height_max)))
		wrote += int(import_report.get("wrote", 0))
		skipped_invalid += int(import_report.get("skipped_invalid", 0))
		_merge_named_counts(family_choice_counts, import_report.get("family_choice_counts", {}) as Dictionary)
		_merge_named_counts(slot_choice_counts, import_report.get("slot_choice_counts", {}) as Dictionary)
		_merge_named_counts(variant_choice_counts, import_report.get("variant_choice_counts", {}) as Dictionary)
		for example_any in import_report.get("choice_examples", PackedStringArray()):
			if choice_examples.size() >= 6:
				break
			choice_examples.append(String(example_any))
		for sample_any in import_report.get("verify_samples", []):
			if verify_samples.size() >= 64:
				break
			verify_samples.append(sample_any)
	_progress_context_label = ""
	var derived_mask_note := " Derived masks were not persisted for this scope."
	if work_items.size() == 1 and not single_scope_compile.is_empty():
		var mask_report := _persist_single_scope_derived_masks(scene_path, terrain_path, single_scope_compile)
		if bool(mask_report.get("ok", false)):
			derived_mask_note = " Derived masks saved."
		else:
			derived_mask_note = " Derived mask save skipped: %s" % String(mask_report.get("error", "unknown error"))
	elif work_items.size() > 1:
		derived_mask_note = " Derived masks are not persisted for multi-region scopes in this slice."
	if data.has_method("update_maps"):
		data.call("update_maps", TERRAIN3D_MAP_TYPE_CONTROL, true, true)
	var verify_report := _verify_imported_control_samples(data, verify_samples)
	if _editor_interface != null and _editor_interface.has_method("mark_scene_as_unsaved") and wrote > 0:
		_editor_interface.call("mark_scene_as_unsaved")
	if wrote > 0:
		_clear_terrain_procgen_dirty(scene_path, terrain_path, _scope_region_locations(scope), ["splat"])
	var family_summary := _format_top_named_counts(family_choice_counts, 8)
	var slot_summary := _format_top_named_counts(slot_choice_counts, 8)
	var variant_summary := _format_top_named_counts(variant_choice_counts, 8)
	var example_summary := "; ".join(choice_examples)
	var resolver_details := PackedStringArray()
	if not family_summary.is_empty():
		resolver_details.append("families %s" % family_summary)
	if not slot_summary.is_empty():
		resolver_details.append("slots %s" % slot_summary)
	if not variant_summary.is_empty():
		resolver_details.append("variants %s" % variant_summary)
	if not example_summary.is_empty():
		resolver_details.append("examples %s" % example_summary)
	var resolver_suffix := ""
	if not resolver_details.is_empty():
		resolver_suffix = " Resolver: %s." % " | ".join(resolver_details)
	var derived_mask_counts: Dictionary = single_scope_compile.get("derived_mask_counts", {}) as Dictionary if not single_scope_compile.is_empty() else {}
	var preserved_height_summary := ""
	if is_finite(preserved_height_min) and is_finite(preserved_height_max) and (preserved_height_min != 0.0 or preserved_height_max != 0.0):
		preserved_height_summary = " Preserved height %.2fm..%.2fm." % [preserved_height_min, preserved_height_max]
	return {
		"ok": wrote > 0,
		"message": ("Apply splat complete: wrote %d control cell(s), skipped %d invalid sample(s). Verified %d/%d control readbacks and %d/%d dominant-surface readbacks. grass %d | dirt %d | sand %d | rock %d. Derived masks shoreline %d | snow %d | rock %d | cliff %d. Source lattice %d cell(s), control cells %d, blend cells %d, compile %.2fs (sampling %.2fs, assignment %.2fs), import %.2fs, accepted blocks %d, refined blocks %d, adaptive splits %d, blur radius %d, relax %.2f, rock splat %s, underwater rock mix %.2f, eligible floor %d refine %d water %d/%d snow %d/%d rock %d, scope %s, half-res blend yes." % [
			wrote,
			skipped_invalid,
			int(verify_report.get("verified_control", 0)),
			int(verify_report.get("sample_count", 0)),
			int(verify_report.get("verified_dominant", 0)),
			int(verify_report.get("sample_count", 0)),
			int(counts.get(SURFACE_GRASS, 0)),
			int(counts.get(SURFACE_DIRT, 0)),
			int(counts.get(SURFACE_SAND, 0)),
			int(counts.get(SURFACE_ROCK, 0)),
			int(derived_mask_counts.get(SURFACE_WATER_EDGE, 0)),
			int(derived_mask_counts.get(SURFACE_SNOW, 0)),
			int(derived_mask_counts.get(SURFACE_ROCK, 0)),
			int(derived_mask_counts.get("cliff_candidate", 0)),
			total_source_cells,
			total_control_cells,
			total_blend_cells,
			float(total_compile_ms) / 1000.0,
			float(total_sampling_ms) / 1000.0,
			float(total_assignment_ms) / 1000.0,
			float(total_import_ms) / 1000.0,
			accepted_blocks,
			refined_blocks,
			adaptive_blocks,
			_weight_blur_radius(),
			_weight_relax_strength(),
			"on" if _emit_rock_splat() else "off",
			_underwater_rock_mix(),
			floor_eligible_count,
			floor_refine_eligible_count,
			water_broad_eligible_count,
			water_border_eligible_count,
			snow_broad_eligible_count,
			snow_border_eligible_count,
			rock_eligible_count,
			String(scope.get("summary", "selected regions")),
		]) + preserved_height_summary + resolver_suffix + derived_mask_note,
	}


func _mask_image_from_weight_buffer(buffer: PackedFloat32Array, raster_size: Vector2i) -> Image:
	var width := maxi(raster_size.x, 1)
	var height := maxi(raster_size.y, 1)
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	for y in range(height):
		var row_offset := y * width
		for x in range(width):
			var index := row_offset + x
			var value := 0.0
			if index < buffer.size():
				value = clampf(buffer[index], 0.0, 1.0)
			image.set_pixel(x, y, Color(value, value, value, 1.0))
	return image


func _persist_single_scope_derived_masks(scene_path: String, terrain_path: String, compile: Dictionary) -> Dictionary:
	if scene_path.is_empty() or terrain_path.is_empty():
		return {"ok": false, "error": "Scene path and terrain path are required for derived mask persistence."}
	if compile.is_empty():
		return {"ok": false, "error": "Compile result is empty."}
	var control_raster_size := compile.get("control_raster_size", Vector2i.ZERO) as Vector2i
	if control_raster_size.x <= 0 or control_raster_size.y <= 0:
		return {"ok": false, "error": "Derived mask save skipped: invalid control raster size."}
	var service := TerrainProcgenFieldServiceScript.new()
	var target := _ensure_procgen_target(scene_path, terrain_path)
	var control_derived_mask_buffers := compile.get("control_derived_mask_buffers", {}) as Dictionary
	var total_pixels := control_raster_size.x * control_raster_size.y
	var mask_specs := [
		{"mask_key": SURFACE_ROCK, "path_key": "derived_rock_mask_path", "default_kind": "rock"},
		{"mask_key": SURFACE_SNOW, "path_key": "derived_snow_mask_path", "default_kind": "snow"},
		{"mask_key": SURFACE_WATER_EDGE, "path_key": "derived_shoreline_mask_path", "default_kind": "shoreline"},
		{"mask_key": "cliff_candidate", "path_key": "derived_cliff_candidate_mask_path", "default_kind": "cliff_candidate"},
	]
	var path_overrides := {}
	var saved_paths := {}
	for spec_any in mask_specs:
		if not (spec_any is Dictionary):
			continue
		var spec := spec_any as Dictionary
		var mask_key := String(spec.get("mask_key", "")).strip_edges().to_lower()
		var path_key := String(spec.get("path_key", "")).strip_edges()
		if mask_key.is_empty() or path_key.is_empty():
			continue
		var target_path := String(target.get(path_key, "")).strip_edges()
		if target_path.is_empty():
			target_path = String(service.call("default_derived_mask_path", scene_path, terrain_path, String(spec.get("default_kind", mask_key))))
		var buffer_any: Variant = control_derived_mask_buffers.get(mask_key, PackedFloat32Array())
		var buffer := PackedFloat32Array()
		if buffer_any is PackedFloat32Array:
			buffer = buffer_any as PackedFloat32Array
		if buffer.size() != total_pixels:
			var resized := PackedFloat32Array()
			resized.resize(total_pixels)
			var limit := mini(buffer.size(), total_pixels)
			for index in range(limit):
				resized[index] = buffer[index]
			buffer = resized
		var mask_image := _mask_image_from_weight_buffer(buffer, control_raster_size)
		var save_report := service.call("save_field_image", target_path, mask_image) as Dictionary
		if not bool(save_report.get("ok", false)):
			return {
				"ok": false,
				"error": "Failed to save `%s` derived mask: %s" % [mask_key, String(save_report.get("error", "unknown error"))],
				"mask_key": mask_key,
				"path": target_path,
			}
		path_overrides[path_key] = target_path
		saved_paths[mask_key] = target_path
	if not path_overrides.is_empty():
		_upsert_active_procgen_target(path_overrides)
	return {"ok": true, "saved_paths": saved_paths}


func _compile_surface_weight_raster(
	scene_path: String,
	terrain_path: String,
	terrain_node: Node3D,
	scope: Dictionary,
	supported_semantics: Array
) -> Dictionary:
	var floor_raster_size := _floor_procgen_raster_size(terrain_node, scope)
	var special_raster_size := _special_procgen_raster_size(terrain_node, scope)
	var control_raster_size := _splat_control_raster_size(terrain_node, scope, floor_raster_size, special_raster_size)
	if floor_raster_size.x <= 0 or floor_raster_size.y <= 0 or special_raster_size.x <= 0 or special_raster_size.y <= 0 or control_raster_size.x <= 0 or control_raster_size.y <= 0:
		return {"ok": false, "message": "Splat compile failed: raster size is invalid.", "counts": _empty_splat_counts()}
	var source_lattice_size := _source_lattice_raster_size(control_raster_size, floor_raster_size, special_raster_size)
	var compile_started_ms := Time.get_ticks_msec()
	var semantics := _active_surface_semantics_for_splat(supported_semantics)
	var floor_semantics := _floor_surface_semantics_for_splat(supported_semantics)
	var control_special_semantics := _special_surface_semantics_for_splat(supported_semantics)
	var derived_mask_semantics := _derived_mask_semantics_for_procgen()
	var surface_resolution_context := _surface_resolution_context(scene_path, terrain_path)
	var floor_families := _floor_surface_families_for_splat(surface_resolution_context, floor_semantics)
	var cache_key := _splat_compile_cache_key(scene_path, terrain_path, scope, semantics, floor_families, derived_mask_semantics)
	var lattice_refresh_signature := _splat_lattice_refresh_signature()
	var floor_stride := _raster_stride_from_target(source_lattice_size, floor_raster_size)
	var water_broad_stride := floor_stride
	var water_border_stride := _raster_stride_from_target(source_lattice_size, special_raster_size)
	var snow_broad_stride := floor_stride
	var snow_border_stride := _raster_stride_from_target(source_lattice_size, special_raster_size)
	var rock_stride := _raster_stride_from_target(source_lattice_size, special_raster_size)
	var floor_radius := _raster_stamp_radius_from_stride(floor_stride)
	var water_broad_radius := _raster_stamp_radius_from_stride(water_broad_stride)
	var water_border_radius := _raster_stamp_radius_from_stride(water_border_stride)
	var snow_broad_radius := _raster_stamp_radius_from_stride(snow_broad_stride)
	var snow_border_radius := _raster_stamp_radius_from_stride(snow_border_stride)
	var rock_radius := _raster_stamp_radius_from_stride(rock_stride)
	var sampling_ms := 0
	var adaptive_ms := 0
	var cache_entry := _splat_compile_cache.get(cache_key, {}) as Dictionary
	var lattice := cache_entry.get("lattice", {}) as Dictionary
	var adaptive := {}
	if lattice.is_empty():
		_set_progress("Sampling Terrain3D + fields into cached lattice...", 0.0)
		lattice = await _build_procgen_source_lattice(
			scene_path,
			terrain_path,
			terrain_node,
			scope,
			source_lattice_size,
			floor_families,
			derived_mask_semantics,
			surface_resolution_context
		)
		if not bool(lattice.get("ok", false)):
			return {"ok": false, "message": String(lattice.get("message", "Splat compile failed: lattice build failed.")), "counts": _empty_splat_counts()}
		sampling_ms = int(lattice.get("sampling_ms", 0))
	var lattice_total_pixels := maxi(source_lattice_size.x * source_lattice_size.y, 1)
	if not cache_entry.is_empty() and String(cache_entry.get("lattice_refresh_signature", "")) == lattice_refresh_signature:
		adaptive = cache_entry.get("adaptive", {}) as Dictionary
	if adaptive.is_empty():
		var adaptive_started_ms := Time.get_ticks_msec()
		adaptive = await _adaptive_splat_buffers_from_lattice(
			lattice,
			floor_families,
			derived_mask_semantics,
			source_lattice_size,
			floor_stride,
			floor_radius,
			water_broad_radius,
			water_border_radius,
			snow_broad_radius,
			snow_border_radius,
			rock_radius,
			surface_resolution_context
		)
		if not bool(adaptive.get("ok", false)):
			return {"ok": false, "message": String(adaptive.get("message", "Splat compile failed: adaptive pass failed.")), "counts": _empty_splat_counts()}
		adaptive_ms = Time.get_ticks_msec() - adaptive_started_ms
	_splat_compile_cache[cache_key] = {
		"lattice": lattice,
		"adaptive": adaptive,
		"lattice_refresh_signature": lattice_refresh_signature,
	}
	var effective_blur_radius := _effective_weight_blur_radius()
	var smoothed_floor_family_buffers := _smooth_weight_buffers(adaptive.get("floor_family_buffers", {}) as Dictionary, floor_families, source_lattice_size, effective_blur_radius)
	var smoothed_derived_mask_buffers := _smooth_weight_buffers(adaptive.get("special_buffers", {}) as Dictionary, derived_mask_semantics, source_lattice_size, effective_blur_radius)
	var semantic_weight_buffers := _create_weight_buffer_dict(semantics, lattice_total_pixels)
	_set_progress("Composing semantic weight raster...", 0.78)
	await get_tree().process_frame
	for y in range(source_lattice_size.y):
		for x in range(source_lattice_size.x):
			var index := y * source_lattice_size.x + x
			var family_weights := _named_weights_from_buffers_at(smoothed_floor_family_buffers, floor_families, index)
			var floor_weights := _fold_surface_weights_to_supported(
				_surface_semantic_weights_from_family_weights(family_weights, surface_resolution_context),
				supported_semantics
			)
			var derived_masks := _named_weights_from_buffers_at(smoothed_derived_mask_buffers, derived_mask_semantics, index)
			var folded := _compose_control_surface_weights(floor_weights, derived_masks, supported_semantics, control_special_semantics)
			_write_weight_value_at(semantic_weight_buffers, semantics, index, folded)
		if y % 64 == 0:
			_set_progress("Composing semantic weight raster...", 0.78 + 0.1 * (float(y) / float(maxi(source_lattice_size.y - 1, 1))))
			await get_tree().process_frame
	var blend_raster_size := Vector2i(
		maxi(int(ceil(float(control_raster_size.x) / float(SPLAT_BLEND_DOWNSCALE))), 1),
		maxi(int(ceil(float(control_raster_size.y) / float(SPLAT_BLEND_DOWNSCALE))), 1)
	)
	var blend_semantic_weight_buffers := _resample_weight_buffers(semantic_weight_buffers, semantics, source_lattice_size, blend_raster_size)
	var blend_floor_family_buffers := _resample_weight_buffers(smoothed_floor_family_buffers, floor_families, source_lattice_size, blend_raster_size)
	var blend_blur_radius := clampi(maxi(_weight_blur_radius(), 0), 0, 24)
	if blend_blur_radius > 0:
		blend_semantic_weight_buffers = _smooth_weight_buffers(blend_semantic_weight_buffers, semantics, blend_raster_size, blend_blur_radius)
		blend_floor_family_buffers = _smooth_weight_buffers(blend_floor_family_buffers, floor_families, blend_raster_size, maxi(int(round(float(blend_blur_radius) * 0.5)), 1))
	var control_semantic_weight_buffers := blend_semantic_weight_buffers
	var control_floor_family_buffers := blend_floor_family_buffers
	var control_derived_mask_buffers := smoothed_derived_mask_buffers
	if blend_raster_size != control_raster_size:
		control_semantic_weight_buffers = _resample_weight_buffers(
			blend_semantic_weight_buffers,
			semantics,
			blend_raster_size,
			control_raster_size,
			true
		)
		control_floor_family_buffers = _resample_weight_buffers(
			blend_floor_family_buffers,
			floor_families,
			blend_raster_size,
			control_raster_size,
			true
		)
	if source_lattice_size != control_raster_size:
		control_derived_mask_buffers = _resample_weight_buffers(
			smoothed_derived_mask_buffers,
			derived_mask_semantics,
			source_lattice_size,
			control_raster_size,
			true
		)
	_set_progress("Resolving top-two SemSurf weights...", 0.92)
	await get_tree().process_frame
	var assignment_started_ms := Time.get_ticks_msec()
	var counts := _empty_splat_counts()
	var family_counts := {}
	var biome_counts := {}
	var counted := 0
	var control_total_pixels := control_raster_size.x * control_raster_size.y
	var assignment_base_semantics: Array = []
	assignment_base_semantics.resize(control_total_pixels)
	var assignment_overlay_semantics: Array = []
	assignment_overlay_semantics.resize(control_total_pixels)
	var assignment_base_families: Array = []
	assignment_base_families.resize(control_total_pixels)
	var assignment_overlay_families: Array = []
	assignment_overlay_families.resize(control_total_pixels)
	var assignment_blends := PackedFloat32Array()
	assignment_blends.resize(control_total_pixels)
	var assignment_valid := PackedByteArray()
	assignment_valid.resize(control_total_pixels)
	var assignment_heights := PackedFloat32Array()
	assignment_heights.resize(control_total_pixels)
	var assignment_slopes := PackedFloat32Array()
	assignment_slopes.resize(control_total_pixels)
	var assignment_biome_keys: Array = []
	assignment_biome_keys.resize(control_total_pixels)
	var assignment_topology_keys: Array = []
	assignment_topology_keys.resize(control_total_pixels)
	var derived_mask_counts := {}
	var lattice_valid := lattice.get("valid", PackedByteArray()) as PackedByteArray
	var lattice_heights := lattice.get("heights", PackedFloat32Array()) as PackedFloat32Array
	var lattice_slopes := lattice.get("slopes", PackedFloat32Array()) as PackedFloat32Array
	var lattice_biome_keys: Array = lattice.get("biome_keys", [])
	var lattice_topology_keys: Array = lattice.get("topology_keys", [])
	for y in range(control_raster_size.y):
		for x in range(control_raster_size.x):
			var index := y * control_raster_size.x + x
			var uv := _procgen_raster_uv(control_raster_size, x, y, true)
			var source_x := clampi(int(floor(uv.x * float(maxi(source_lattice_size.x, 1)))), 0, maxi(source_lattice_size.x - 1, 0))
			var source_y := clampi(int(floor(uv.y * float(maxi(source_lattice_size.y, 1)))), 0, maxi(source_lattice_size.y - 1, 0))
			var source_index := source_y * source_lattice_size.x + source_x
			if source_index >= 0 and source_index < lattice_valid.size() and lattice_valid[source_index] != 0:
				assignment_valid[index] = 1
				assignment_heights[index] = lattice_heights[source_index] if source_index < lattice_heights.size() else 0.0
				assignment_slopes[index] = lattice_slopes[source_index] if source_index < lattice_slopes.size() else 0.0
				assignment_biome_keys[index] = String(lattice_biome_keys[source_index]) if source_index < lattice_biome_keys.size() else "grassland"
				assignment_topology_keys[index] = String(lattice_topology_keys[source_index]) if source_index < lattice_topology_keys.size() else "none"
			var semantic_weights := _normalize_surface_weights(_named_weights_from_buffers_at(control_semantic_weight_buffers, semantics, index))
			var family_weights := _normalize_surface_weights(_named_weights_from_buffers_at(control_floor_family_buffers, floor_families, index))
			var derived_masks := _positive_surface_weights(_named_weights_from_buffers_at(control_derived_mask_buffers, derived_mask_semantics, index))
			var sample_height := assignment_heights[index] if index < assignment_heights.size() else 0.0
			var transition_radius := _transition_accumulation_radius(semantic_weights, sample_height)
			var pair_hint := PackedStringArray()
			if transition_radius > 0:
				var neighborhood_semantic := _accumulate_transition_weight_buffers_index(
					control_semantic_weight_buffers,
					semantics,
					control_raster_size,
					x,
					y,
					transition_radius
				)
				if not neighborhood_semantic.is_empty():
					semantic_weights = _normalize_surface_weights(_average_named_weight_sets([semantic_weights, neighborhood_semantic]))
					pair_hint = _top_two_semantic_pair(neighborhood_semantic)
				var neighborhood_family := _accumulate_transition_weight_buffers_index(
					control_floor_family_buffers,
					floor_families,
					control_raster_size,
					x,
					y,
					transition_radius
				)
				if not neighborhood_family.is_empty():
					family_weights = _normalize_surface_weights(_average_named_weight_sets([family_weights, neighborhood_family]))
			for mask_key_any in derived_masks.keys():
				var mask_key := String(mask_key_any).strip_edges().to_lower()
				if float(derived_masks.get(mask_key_any, 0.0)) > 0.25:
					derived_mask_counts[mask_key] = int(derived_mask_counts.get(mask_key, 0)) + 1
			var assignment := _assignment_from_semantic_and_family_weights(
				semantic_weights,
				family_weights,
				surface_resolution_context,
				pair_hint
			)
			var dominant := String(assignment.get("dominant", SURFACE_DIRT))
			counts[dominant] = int(counts.get(dominant, 0)) + 1
			var base_family := String(assignment.get("base_family", "")).strip_edges()
			var overlay_family := String(assignment.get("overlay_family", base_family)).strip_edges()
			assignment_base_semantics[index] = String(assignment.get("base", SURFACE_DIRT))
			assignment_overlay_semantics[index] = String(assignment.get("overlay", SURFACE_DIRT))
			assignment_base_families[index] = base_family
			assignment_overlay_families[index] = overlay_family
			assignment_blends[index] = clampf(float(assignment.get("blend", 0.0)), 0.0, 1.0)
			var dominant_family := overlay_family if float(assignment.get("blend", 0.0)) >= 0.5 else base_family
			_increment_named_count(family_counts, dominant_family)
			counted += 1
			if counted % 4096 == 0:
				_set_progress("Resolving top-two SemSurf weights...", 0.92 + 0.08 * (float(counted) / float(maxi(control_raster_size.x * control_raster_size.y, 1))))
				await get_tree().process_frame
	_set_progress("Stabilizing Terrain3D control pairs...", 0.985)
	await get_tree().process_frame
	var stabilized_pair_count := _stabilize_assignment_pair_field(
		assignment_base_semantics,
		assignment_overlay_semantics,
		assignment_base_families,
		assignment_overlay_families,
		assignment_blends,
		assignment_valid,
		assignment_heights,
		control_raster_size,
		control_semantic_weight_buffers,
		semantics,
		control_floor_family_buffers,
		floor_families,
		surface_resolution_context
	)
	counts = _empty_splat_counts()
	family_counts = {}
	for index in range(control_total_pixels):
		if index < 0 or index >= assignment_valid.size() or assignment_valid[index] == 0:
			continue
		var base_semantic := String(assignment_base_semantics[index] if index < assignment_base_semantics.size() else SURFACE_DIRT)
		var overlay_semantic := String(assignment_overlay_semantics[index] if index < assignment_overlay_semantics.size() else base_semantic)
		var base_family := String(assignment_base_families[index] if index < assignment_base_families.size() else "")
		var overlay_family := String(assignment_overlay_families[index] if index < assignment_overlay_families.size() else base_family)
		var blend := float(assignment_blends[index] if index < assignment_blends.size() else 0.0)
		var dominant := overlay_semantic if blend >= 0.5 else base_semantic
		counts[dominant] = int(counts.get(dominant, 0)) + 1
		var dominant_family := overlay_family if blend >= 0.5 else base_family
		_increment_named_count(family_counts, dominant_family)
		var dominant_biome := String(assignment_biome_keys[index] if index < assignment_biome_keys.size() else "grassland").strip_edges().to_lower()
		_increment_named_count(biome_counts, dominant_biome)
	counts["miss"] = int(lattice.get("misses", 0))
	var compile_finished_ms := Time.get_ticks_msec()
	return {
		"ok": true,
		"counts": counts,
		"misses": int(lattice.get("misses", 0)),
		"raster_size": control_raster_size,
		"floor_raster_size": floor_raster_size,
		"floor_raster_width": floor_raster_size.x,
		"floor_raster_height": floor_raster_size.y,
		"special_raster_size": special_raster_size,
		"special_raster_width": special_raster_size.x,
		"special_raster_height": special_raster_size.y,
		"control_raster_size": control_raster_size,
		"control_raster_width": control_raster_size.x,
		"control_raster_height": control_raster_size.y,
		"blend_raster_size": blend_raster_size,
		"blend_raster_width": blend_raster_size.x,
		"blend_raster_height": blend_raster_size.y,
		"semantics": semantics,
		"floor_semantics": floor_semantics,
		"floor_families": floor_families,
		"special_semantics": control_special_semantics,
		"derived_mask_semantics": derived_mask_semantics,
		"weight_blur_radius": _weight_blur_radius(),
		"weight_relax_strength": _weight_relax_strength(),
		"family_counts": family_counts,
		"biome_counts": biome_counts,
		"derived_mask_counts": derived_mask_counts,
		"lattice": lattice,
		"floor_family_weight_buffers": smoothed_floor_family_buffers,
		"special_weight_buffers": smoothed_derived_mask_buffers,
		"semantic_weight_buffers": semantic_weight_buffers,
		"blend_floor_family_weight_buffers": blend_floor_family_buffers,
		"blend_semantic_weight_buffers": blend_semantic_weight_buffers,
		"control_floor_family_weight_buffers": control_floor_family_buffers,
		"control_semantic_weight_buffers": control_semantic_weight_buffers,
		"control_derived_mask_buffers": control_derived_mask_buffers,
		"assignment_base_semantics": assignment_base_semantics,
		"assignment_overlay_semantics": assignment_overlay_semantics,
		"assignment_base_families": assignment_base_families,
		"assignment_overlay_families": assignment_overlay_families,
		"assignment_blends": assignment_blends,
		"assignment_valid": assignment_valid,
		"assignment_heights": assignment_heights,
		"assignment_slopes": assignment_slopes,
		"assignment_biome_keys": assignment_biome_keys,
		"assignment_topology_keys": assignment_topology_keys,
		"stabilized_pair_count": stabilized_pair_count,
		"floor_stride": floor_stride,
		"floor_radius": floor_radius,
		"water_broad_stride": water_broad_stride,
		"water_border_stride": water_border_stride,
		"snow_broad_stride": snow_broad_stride,
		"snow_border_stride": snow_border_stride,
		"rock_stride": rock_stride,
		"water_broad_radius": water_broad_radius,
		"water_border_radius": water_border_radius,
		"snow_broad_radius": snow_broad_radius,
		"snow_border_radius": snow_border_radius,
		"rock_radius": rock_radius,
		"source_lattice_width": source_lattice_size.x,
		"source_lattice_height": source_lattice_size.y,
		"source_lattice_cells": source_lattice_size.x * source_lattice_size.y,
		"floor_eligible_count": int(adaptive.get("floor_eligible_count", 0)),
		"floor_refine_eligible_count": int(adaptive.get("floor_refine_eligible_count", 0)),
		"adaptive_block_count": int(adaptive.get("adaptive_block_count", 0)),
		"accepted_block_count": int(adaptive.get("accepted_block_count", 0)),
		"refined_block_count": int(adaptive.get("refined_block_count", 0)),
		"water_broad_eligible_count": int(adaptive.get("water_broad_eligible_count", 0)),
		"water_border_eligible_count": int(adaptive.get("water_border_eligible_count", 0)),
		"snow_broad_eligible_count": int(adaptive.get("snow_broad_eligible_count", 0)),
		"snow_border_eligible_count": int(adaptive.get("snow_border_eligible_count", 0)),
		"rock_eligible_count": int(adaptive.get("rock_eligible_count", 0)),
		"sampling_ms": sampling_ms,
		"adaptive_ms": adaptive_ms,
		"assignment_ms": compile_finished_ms - assignment_started_ms,
		"compile_ms": compile_finished_ms - compile_started_ms,
		"uses_half_resolution_blend": true,
	}


func _scope_for_field_rect(scope: Dictionary, rect: Rect2) -> Dictionary:
	var scoped := scope.duplicate(true)
	scoped["rects"] = [rect]
	scoped["field_rect"] = rect
	scoped["sample_field_rect"] = scope.get("sample_field_rect", scope.get("field_rect", rect))
	scoped["summary"] = "region rect %.1f x %.1f" % [rect.size.x, rect.size.y]
	return scoped


func _topology_weight_keys() -> Array:
	return ["sterile", "clearing", "rock_cluster", "cliff_force", "cliff_block"]


func _splat_compile_cache_key(
	scene_path: String,
	terrain_path: String,
	scope: Dictionary,
	active_semantics: Array,
	floor_families: Array,
	derived_mask_semantics: Array
) -> String:
	var field_rect := scope.get("field_rect", Rect2()) as Rect2
	var sample_field_rect := scope.get("sample_field_rect", field_rect) as Rect2
	var active_labels := PackedStringArray()
	for semantic_any in active_semantics:
		active_labels.append(String(semantic_any).strip_edges().to_lower())
	var family_labels := PackedStringArray()
	for family_any in floor_families:
		family_labels.append(String(family_any).strip_edges().to_lower())
	var mask_labels := PackedStringArray()
	for semantic_any in derived_mask_semantics:
		mask_labels.append(String(semantic_any).strip_edges().to_lower())
	return "%s|%s|%s|%s|%s|%s|%s" % [
		scene_path,
		terrain_path,
		_rect2_signature(field_rect),
		_rect2_signature(sample_field_rect),
		",".join(active_labels),
		"%s|%s" % [",".join(family_labels), ",".join(mask_labels)],
		_field_image_revision_signature(),
	]


func _splat_lattice_refresh_signature() -> String:
	return "%s|%d|%d|%.3f|%d|%.3f|%.3f|%.3f|%.3f" % [
		_field_image_revision_signature(),
		1 if _emit_rock_splat() else 0,
		1 if _water_edge_enabled() else 0,
		_water_edge_height_meters(),
		1 if _snow_enabled() else 0,
		_snow_line_meters(),
		_rock_slope_min_spin.value if _rock_slope_min_spin != null else 52.0,
		_rock_shoulder_spin.value if _rock_shoulder_spin != null else 8.0,
		_underwater_rock_mix(),
	]


func _merge_surface_counts(into: Dictionary, delta: Dictionary) -> void:
	for key_any in delta.keys():
		var key := String(key_any)
		into[key] = int(into.get(key, 0)) + int(delta.get(key_any, 0))


func _merge_named_counts(into: Dictionary, delta: Dictionary) -> void:
	for key_any in delta.keys():
		var key := String(key_any).strip_edges()
		if key.is_empty():
			continue
		_increment_named_count(into, key, int(delta.get(key_any, 0)))


func _next_power_of_two_int(value: int) -> int:
	var out := maxi(value, 1)
	out -= 1
	out |= out >> 1
	out |= out >> 2
	out |= out >> 4
	out |= out >> 8
	out |= out >> 16
	return out + 1


func _create_weight_buffer_dict(keys: Array, total_pixels: int) -> Dictionary:
	var out := {}
	for key_any in keys:
		var key := String(key_any).strip_edges().to_lower()
		if key.is_empty():
			continue
		var buffer := PackedFloat32Array()
		buffer.resize(maxi(total_pixels, 0))
		out[key] = buffer
	return out


func _write_weight_value_at(weight_buffers: Dictionary, keys: Array, index: int, weights: Dictionary) -> void:
	for key_any in keys:
		var key := String(key_any).strip_edges().to_lower()
		var buffer_any: Variant = weight_buffers.get(key, PackedFloat32Array())
		if not (buffer_any is PackedFloat32Array):
			continue
		var buffer := buffer_any as PackedFloat32Array
		if index < 0 or index >= buffer.size():
			continue
		buffer[index] = maxf(float(weights.get(key, 0.0)), 0.0)
		weight_buffers[key] = buffer


func _named_weights_from_buffers_at(weight_buffers: Dictionary, keys: Array, index: int) -> Dictionary:
	var out := {}
	for key_any in keys:
		var key := String(key_any).strip_edges().to_lower()
		var buffer_any: Variant = weight_buffers.get(key, PackedFloat32Array())
		if not (buffer_any is PackedFloat32Array):
			continue
		var buffer := buffer_any as PackedFloat32Array
		if index < 0 or index >= buffer.size():
			continue
		out[key] = maxf(buffer[index], 0.0)
	return out


func _write_weight_block(weight_buffers: Dictionary, keys: Array, block: Rect2i, raster_size: Vector2i, weights: Dictionary) -> void:
	var x0 := maxi(block.position.x, 0)
	var y0 := maxi(block.position.y, 0)
	var x1 := mini(block.position.x + block.size.x, raster_size.x)
	var y1 := mini(block.position.y + block.size.y, raster_size.y)
	for key_any in keys:
		var key := String(key_any).strip_edges().to_lower()
		var weight := maxf(float(weights.get(key, 0.0)), 0.0)
		if weight <= 0.0:
			continue
		var buffer_any: Variant = weight_buffers.get(key, PackedFloat32Array())
		if not (buffer_any is PackedFloat32Array):
			continue
		var buffer := buffer_any as PackedFloat32Array
		for py in range(y0, y1):
			var row_index := py * raster_size.x
			for px in range(x0, x1):
				var index := row_index + px
				buffer[index] += weight
		weight_buffers[key] = buffer


func _write_weight_block_with_radius(
	weight_buffers: Dictionary,
	keys: Array,
	block: Rect2i,
	raster_size: Vector2i,
	weights: Dictionary,
	radius: Vector2i
) -> void:
	var rx := maxi(radius.x, 0)
	var ry := maxi(radius.y, 0)
	var expanded := Rect2i(
		block.position.x - rx,
		block.position.y - ry,
		block.size.x + rx * 2,
		block.size.y + ry * 2
	)
	_write_weight_block(weight_buffers, keys, expanded, raster_size, weights)


func _sample_bilinear_float_buffer(buffer: PackedFloat32Array, raster_size: Vector2i, uv: Vector2) -> float:
	if buffer.is_empty() or raster_size.x <= 0 or raster_size.y <= 0:
		return 0.0
	var fx := clampf(uv.x, 0.0, 1.0) * float(maxi(raster_size.x - 1, 0))
	var fy := clampf(uv.y, 0.0, 1.0) * float(maxi(raster_size.y - 1, 0))
	var x0 := clampi(int(floor(fx)), 0, maxi(raster_size.x - 1, 0))
	var y0 := clampi(int(floor(fy)), 0, maxi(raster_size.y - 1, 0))
	var x1 := clampi(x0 + 1, 0, maxi(raster_size.x - 1, 0))
	var y1 := clampi(y0 + 1, 0, maxi(raster_size.y - 1, 0))
	var tx := fx - float(x0)
	var ty := fy - float(y0)
	var i00 := y0 * raster_size.x + x0
	var i10 := y0 * raster_size.x + x1
	var i01 := y1 * raster_size.x + x0
	var i11 := y1 * raster_size.x + x1
	var top := lerpf(buffer[i00], buffer[i10], tx)
	var bottom := lerpf(buffer[i01], buffer[i11], tx)
	return lerpf(top, bottom, ty)


func _weights_from_buffers_uv(weight_buffers: Dictionary, keys: Array, raster_size: Vector2i, uv: Vector2) -> Dictionary:
	var weights := {}
	for key_any in keys:
		var key := String(key_any).strip_edges().to_lower()
		var buffer_any: Variant = weight_buffers.get(key, PackedFloat32Array())
		if not (buffer_any is PackedFloat32Array):
			continue
		weights[key] = maxf(_sample_bilinear_float_buffer(buffer_any as PackedFloat32Array, raster_size, uv), 0.0)
	return _normalize_surface_weights(weights)


func _weights_from_buffers_footprint_uv(
	weight_buffers: Dictionary,
	keys: Array,
	raster_size: Vector2i,
	uv: Vector2,
	footprint_uv: Vector2
) -> Dictionary:
	var half_u := clampf(footprint_uv.x * 0.5, 0.0, 0.5)
	var half_v := clampf(footprint_uv.y * 0.5, 0.0, 0.5)
	if half_u <= 0.0001 and half_v <= 0.0001:
		return _weights_from_buffers_uv(weight_buffers, keys, raster_size, uv)
	var sample_sets: Array = []
	for oy in [-1.0, 0.0, 1.0]:
		for ox in [-1.0, 0.0, 1.0]:
			var sample_uv := Vector2(
				clampf(uv.x + half_u * ox, 0.0, 1.0),
				clampf(uv.y + half_v * oy, 0.0, 1.0)
			)
			sample_sets.append(_weights_from_buffers_uv(weight_buffers, keys, raster_size, sample_uv))
	return _normalize_surface_weights(_average_named_weight_sets(sample_sets))


func _top_two_blend_from_weights(weights: Dictionary) -> float:
	var ranked := _rank_surface_weights(_normalize_surface_weights(weights))
	if ranked.size() < 2:
		return 0.0
	var dominant := ranked[0] as Dictionary
	var secondary := ranked[1] as Dictionary
	var top_weight := float(dominant.get("weight", 0.0))
	var second_weight := float(secondary.get("weight", 0.0))
	if top_weight + second_weight <= 0.0001:
		return 0.0
	return clampf(second_weight / (top_weight + second_weight), 0.0, 1.0)


func _weights_need_transition_accumulation(weights: Dictionary) -> bool:
	var ranked := _rank_surface_weights(_normalize_surface_weights(weights))
	if ranked.size() < 2:
		return false
	var dominant := ranked[0] as Dictionary
	var secondary := ranked[1] as Dictionary
	var top_weight := float(dominant.get("weight", 0.0))
	var second_weight := float(secondary.get("weight", 0.0))
	if second_weight < 0.04:
		return false
	var blend := _top_two_blend_from_weights(weights)
	return blend > 0.06 and blend < 0.94 and top_weight < 0.98


func _top_two_semantic_pair(weights: Dictionary) -> PackedStringArray:
	var ranked := _rank_surface_weights(_normalize_surface_weights(weights))
	var pair := PackedStringArray()
	if ranked.size() < 2:
		return pair
	pair.append(String((ranked[0] as Dictionary).get("semantic", "")).strip_edges().to_lower())
	pair.append(String((ranked[1] as Dictionary).get("semantic", "")).strip_edges().to_lower())
	return pair


func _transition_accumulation_radius(weights: Dictionary, height: float = 0.0) -> int:
	var radius := 0
	if _weights_need_transition_accumulation(weights):
		radius = 1
	var pair := _top_two_semantic_pair(weights)
	if pair.size() >= 2:
		var a := pair[0]
		var b := pair[1]
		if (a == SURFACE_WATER_EDGE and b == SURFACE_GRASS) or (a == SURFACE_GRASS and b == SURFACE_WATER_EDGE):
			radius = maxi(radius, 2)
	if _water_edge_enabled():
		var shoreline_band := maxf(SPLAT_SHORELINE_BORDER_BAND_METERS * 2.0, 1.0)
		if absf(height - _water_edge_height_meters()) <= shoreline_band:
			radius = maxi(radius, 2)
	if _snow_enabled():
		var snow_band := maxf(SPLAT_SNOW_BORDER_BAND_METERS * 2.0, 1.0)
		if absf(height - _snow_line_meters()) <= snow_band:
			radius = maxi(radius, 2)
	return radius


func _accumulate_transition_weight_buffers_uv(
	weight_buffers: Dictionary,
	keys: Array,
	raster_size: Vector2i,
	uv: Vector2,
	step_uv: Vector2,
	radius: int = 1
) -> Dictionary:
	var totals := {}
	var total_weight := 0.0
	var clamped_radius := maxi(radius, 1)
	for oy in range(-clamped_radius, clamped_radius + 1):
		for ox in range(-clamped_radius, clamped_radius + 1):
			var manhattan: int = abs(ox) + abs(oy)
			var sample_weight := 1.0
			if manhattan == 0:
				sample_weight = 4.0
			elif manhattan == 1:
				sample_weight = 2.0
			var sample_uv := Vector2(
				clampf(uv.x + step_uv.x * float(ox), 0.0, 1.0),
				clampf(uv.y + step_uv.y * float(oy), 0.0, 1.0)
			)
			var sample_weights := _weights_from_buffers_uv(weight_buffers, keys, raster_size, sample_uv)
			for key_any in sample_weights.keys():
				var key := String(key_any).strip_edges().to_lower()
				if key.is_empty():
					continue
				totals[key] = float(totals.get(key, 0.0)) + maxf(float(sample_weights.get(key_any, 0.0)), 0.0) * sample_weight
			total_weight += sample_weight
	if total_weight <= 0.0001:
		return {}
	for key_any in totals.keys():
		totals[key_any] = float(totals.get(key_any, 0.0)) / total_weight
	return _normalize_surface_weights(totals)


func _accumulate_transition_weight_buffers_index(
	weight_buffers: Dictionary,
	keys: Array,
	raster_size: Vector2i,
	center_x: int,
	center_y: int,
	radius: int = 1
) -> Dictionary:
	var totals := {}
	var total_weight := 0.0
	var clamped_radius := maxi(radius, 1)
	for oy in range(-clamped_radius, clamped_radius + 1):
		var py := center_y + oy
		if py < 0 or py >= raster_size.y:
			continue
		for ox in range(-clamped_radius, clamped_radius + 1):
			var px := center_x + ox
			if px < 0 or px >= raster_size.x:
				continue
			var manhattan: int = abs(ox) + abs(oy)
			var sample_weight := 1.0
			if manhattan == 0:
				sample_weight = 4.0
			elif manhattan == 1:
				sample_weight = 2.0
			var index := py * raster_size.x + px
			var sample_weights := _named_weights_from_buffers_at(weight_buffers, keys, index)
			for key_any in sample_weights.keys():
				var key := String(key_any).strip_edges().to_lower()
				if key.is_empty():
					continue
				totals[key] = float(totals.get(key, 0.0)) + maxf(float(sample_weights.get(key_any, 0.0)), 0.0) * sample_weight
			total_weight += sample_weight
	if total_weight <= 0.0001:
		return {}
	for key_any in totals.keys():
		totals[key_any] = float(totals.get(key_any, 0.0)) / total_weight
	return _normalize_surface_weights(totals)


func _special_surface_semantic_set() -> Dictionary:
	return {
		SURFACE_WATER_EDGE: true,
		SURFACE_SNOW: true,
		SURFACE_ROCK: true,
	}


func _highest_ranked_special_semantic(weights: Dictionary) -> String:
	var special_set := _special_surface_semantic_set()
	for row_any in _rank_surface_weights(_normalize_surface_weights(weights)):
		if not (row_any is Dictionary):
			continue
		var semantic := String((row_any as Dictionary).get("semantic", "")).strip_edges().to_lower()
		if special_set.has(semantic):
			return semantic
	return ""


func _highest_ranked_floor_semantic(weights: Dictionary) -> String:
	var special_set := _special_surface_semantic_set()
	for row_any in _rank_surface_weights(_normalize_surface_weights(weights)):
		if not (row_any is Dictionary):
			continue
		var semantic := String((row_any as Dictionary).get("semantic", "")).strip_edges().to_lower()
		if special_set.has(semantic):
			continue
		return semantic
	return ""


func _soft_blur_float_buffer(buffer: PackedFloat32Array, raster_size: Vector2i, blur_radius: int) -> PackedFloat32Array:
	if buffer.is_empty() or blur_radius <= 0 or raster_size.x <= 0 or raster_size.y <= 0:
		return buffer
	var width := raster_size.x
	var height := raster_size.y
	var radius := clampi(blur_radius, 1, 64)
	var horizontal := PackedFloat32Array()
	horizontal.resize(buffer.size())
	for y in range(height):
		var prefix := PackedFloat32Array()
		prefix.resize(width + 1)
		prefix[0] = 0.0
		var row_offset := y * width
		for x in range(width):
			prefix[x + 1] = prefix[x] + buffer[row_offset + x]
		for x in range(width):
			var x0 := maxi(x - radius, 0)
			var x1 := mini(x + radius, width - 1)
			horizontal[row_offset + x] = (prefix[x1 + 1] - prefix[x0]) / float(x1 - x0 + 1)
	var out := PackedFloat32Array()
	out.resize(buffer.size())
	for x in range(width):
		var prefix := PackedFloat32Array()
		prefix.resize(height + 1)
		prefix[0] = 0.0
		for y in range(height):
			prefix[y + 1] = prefix[y] + horizontal[y * width + x]
		for y in range(height):
			var y0 := maxi(y - radius, 0)
			var y1 := mini(y + radius, height - 1)
			out[y * width + x] = (prefix[y1 + 1] - prefix[y0]) / float(y1 - y0 + 1)
	return out


func _smooth_weight_buffers(weight_buffers: Dictionary, keys: Array, raster_size: Vector2i, blur_radius: int) -> Dictionary:
	if blur_radius <= 0:
		return weight_buffers.duplicate(true)
	var out := {}
	for key_any in keys:
		var key := String(key_any).strip_edges().to_lower()
		var buffer_any: Variant = weight_buffers.get(key, PackedFloat32Array())
		if not (buffer_any is PackedFloat32Array):
			continue
		out[key] = _soft_blur_float_buffer(buffer_any as PackedFloat32Array, raster_size, blur_radius)
	return out


func _resample_weight_buffers(
	weight_buffers: Dictionary,
	keys: Array,
	source_size: Vector2i,
	target_size: Vector2i,
	align_to_vertices: bool = false
) -> Dictionary:
	var out := {}
	var width := maxi(target_size.x, 1)
	var height := maxi(target_size.y, 1)
	for key_any in keys:
		var key := String(key_any).strip_edges().to_lower()
		var buffer_any: Variant = weight_buffers.get(key, PackedFloat32Array())
		if not (buffer_any is PackedFloat32Array):
			continue
		var source_buffer := buffer_any as PackedFloat32Array
		var resized := PackedFloat32Array()
		resized.resize(width * height)
		for y in range(height):
			for x in range(width):
				var sample_uv := Vector2.ZERO
				if align_to_vertices:
					sample_uv = _procgen_raster_uv(target_size, x, y, true)
				else:
					sample_uv = Vector2(
						(float(x) + 0.5) / float(width),
						(float(y) + 0.5) / float(height)
					)
				resized[y * width + x] = _sample_bilinear_float_buffer(source_buffer, source_size, sample_uv)
		out[key] = resized
	return out


func _assignment_from_semantic_and_family_weights(
	semantic_weights: Dictionary,
	family_weights: Dictionary,
	surface_resolution_context: Dictionary,
	pair_hint: PackedStringArray = PackedStringArray()
) -> Dictionary:
	return _build_stable_surface_assignment(semantic_weights, family_weights, surface_resolution_context, pair_hint)


func _stable_surface_pair(base_semantic: String, overlay_semantic: String) -> PackedStringArray:
	var base := base_semantic.strip_edges().to_lower()
	var overlay := overlay_semantic.strip_edges().to_lower()
	var pair := PackedStringArray()
	if base.is_empty() and overlay.is_empty():
		pair.append(SURFACE_DIRT)
		pair.append(SURFACE_DIRT)
		return pair
	if overlay.is_empty() or base == overlay:
		pair.append(base if not base.is_empty() else overlay)
		pair.append(base if not base.is_empty() else overlay)
		return pair
	var special_set := _special_surface_semantic_set()
	var base_is_special := special_set.has(base)
	var overlay_is_special := special_set.has(overlay)
	if base_is_special != overlay_is_special:
		pair.append(overlay if overlay_is_special else base)
		pair.append(base if overlay_is_special else overlay)
		return pair
	var base_rank := _surface_order_rank(base)
	var overlay_rank := _surface_order_rank(overlay)
	if base_rank < 0 and overlay_rank < 0:
		if base <= overlay:
			pair.append(base)
			pair.append(overlay)
		else:
			pair.append(overlay)
			pair.append(base)
		return pair
	if base_rank < 0:
		pair.append(overlay)
		pair.append(base)
		return pair
	if overlay_rank < 0:
		pair.append(base)
		pair.append(overlay)
		return pair
	if base_rank <= overlay_rank:
		pair.append(base)
		pair.append(overlay)
	else:
		pair.append(overlay)
		pair.append(base)
	return pair


func _stable_surface_pair_key(base_semantic: String, overlay_semantic: String) -> String:
	var pair := _stable_surface_pair(base_semantic, overlay_semantic)
	var a := String(pair[0] if pair.size() > 0 else SURFACE_DIRT).strip_edges().to_lower()
	var b := String(pair[1] if pair.size() > 1 else a).strip_edges().to_lower()
	return "%s|%s" % [a, b]


func _stable_surface_pair_from_key(pair_key: String) -> PackedStringArray:
	var parts := pair_key.split("|", false)
	var base := String(parts[0] if parts.size() > 0 else SURFACE_DIRT).strip_edges().to_lower()
	var overlay := String(parts[1] if parts.size() > 1 else base).strip_edges().to_lower()
	return _stable_surface_pair(base, overlay)


func _build_stable_surface_assignment(
	semantic_weights: Dictionary,
	family_weights: Dictionary,
	surface_resolution_context: Dictionary,
	pair_hint: PackedStringArray = PackedStringArray()
) -> Dictionary:
	var folded := _normalize_surface_weights(semantic_weights)
	var ranked := _rank_surface_weights(folded)
	if ranked.is_empty():
		return {
			"base": SURFACE_DIRT,
			"overlay": SURFACE_DIRT,
			"blend": 0.0,
			"dominant": SURFACE_DIRT,
			"weights": folded,
			"family_weights": family_weights,
			"base_family": _default_surface_family_for_semantic(SURFACE_DIRT, surface_resolution_context),
			"overlay_family": _default_surface_family_for_semantic(SURFACE_DIRT, surface_resolution_context),
		}
	var dominant := ranked[0] as Dictionary
	var dominant_semantic := String(dominant.get("semantic", SURFACE_DIRT)).strip_edges().to_lower()
	var base := dominant_semantic
	var overlay := dominant_semantic
	if pair_hint.size() >= 2:
		base = String(pair_hint[0]).strip_edges().to_lower()
		overlay = String(pair_hint[1]).strip_edges().to_lower()
	elif ranked.size() > 1:
		var secondary := ranked[1] as Dictionary
		var secondary_semantic := String(secondary.get("semantic", dominant_semantic)).strip_edges().to_lower()
		var preferred_special := _highest_ranked_special_semantic(folded)
		var preferred_floor := _highest_ranked_floor_semantic(folded)
		if not preferred_special.is_empty() and not preferred_floor.is_empty() and preferred_special != preferred_floor:
			base = preferred_floor
			overlay = preferred_special
		else:
			var stable_pair := _stable_surface_pair(dominant_semantic, secondary_semantic)
			base = String(stable_pair[0] if stable_pair.size() > 0 else dominant_semantic)
			overlay = String(stable_pair[1] if stable_pair.size() > 1 else base)
	var base_family := _top_family_for_semantic(family_weights, base, surface_resolution_context)
	if overlay == base:
		return {
			"base": base,
			"overlay": base,
			"blend": 0.0,
			"dominant": base,
			"weights": folded,
			"family_weights": family_weights,
			"base_family": base_family,
			"overlay_family": base_family,
		}
	var overlay_family := _top_family_for_semantic(family_weights, overlay, surface_resolution_context)
	var base_weight := float(folded.get(base, 0.0))
	var overlay_weight := float(folded.get(overlay, 0.0))
	var blend := 0.0
	if base_weight + overlay_weight > 0.0001:
		blend = overlay_weight / (base_weight + overlay_weight)
	var resolved_dominant := overlay if overlay_weight > base_weight else base
	return {
		"base": base,
		"overlay": overlay,
		"blend": clampf(blend, 0.0, 1.0),
		"dominant": resolved_dominant,
		"weights": folded,
		"family_weights": family_weights,
		"base_family": base_family,
		"overlay_family": overlay_family,
	}


func _dominant_neighbor_surface_pair(
	index: int,
	raster_size: Vector2i,
	assignment_valid: PackedByteArray,
	base_semantics: Array,
	overlay_semantics: Array
) -> PackedStringArray:
	if index < 0 or index >= assignment_valid.size() or assignment_valid[index] == 0:
		return PackedStringArray()
	var x := index % raster_size.x
	var y := int(index / raster_size.x)
	var pair_votes := {}
	var current_key := _stable_surface_pair_key(
		String(base_semantics[index] if index < base_semantics.size() else SURFACE_DIRT),
		String(overlay_semantics[index] if index < overlay_semantics.size() else SURFACE_DIRT)
	)
	for oy in range(-1, 2):
		var py := y + oy
		if py < 0 or py >= raster_size.y:
			continue
		for ox in range(-1, 2):
			var px := x + ox
			if px < 0 or px >= raster_size.x:
				continue
			var neighbor_index := py * raster_size.x + px
			if neighbor_index < 0 or neighbor_index >= assignment_valid.size() or assignment_valid[neighbor_index] == 0:
				continue
			var pair_key := _stable_surface_pair_key(
				String(base_semantics[neighbor_index] if neighbor_index < base_semantics.size() else SURFACE_DIRT),
				String(overlay_semantics[neighbor_index] if neighbor_index < overlay_semantics.size() else SURFACE_DIRT)
			)
			pair_votes[pair_key] = int(pair_votes.get(pair_key, 0)) + 1
	var best_key := current_key
	var best_count := int(pair_votes.get(current_key, 0))
	for pair_key_any in pair_votes.keys():
		var pair_key := String(pair_key_any)
		var vote_count := int(pair_votes.get(pair_key_any, 0))
		if vote_count > best_count:
			best_count = vote_count
			best_key = pair_key
	if best_key == current_key or best_count < 5:
		return PackedStringArray()
	return _stable_surface_pair_from_key(best_key)


func _stabilize_assignment_pair_field(
	base_semantics: Array,
	overlay_semantics: Array,
	base_families: Array,
	overlay_families: Array,
	blends: PackedFloat32Array,
	assignment_valid: PackedByteArray,
	assignment_heights: PackedFloat32Array,
	control_raster_size: Vector2i,
	control_semantic_weight_buffers: Dictionary,
	semantics: Array,
	control_floor_family_buffers: Dictionary,
	floor_families: Array,
	surface_resolution_context: Dictionary
) -> int:
	var changed := 0
	for index in range(control_raster_size.x * control_raster_size.y):
		if index < 0 or index >= assignment_valid.size() or assignment_valid[index] == 0:
			continue
		var pair_hint := _dominant_neighbor_surface_pair(index, control_raster_size, assignment_valid, base_semantics, overlay_semantics)
		if pair_hint.is_empty():
			continue
		var x := index % control_raster_size.x
		var y := int(index / control_raster_size.x)
		var semantic_weights := _normalize_surface_weights(_named_weights_from_buffers_at(control_semantic_weight_buffers, semantics, index))
		var family_weights := _normalize_surface_weights(_named_weights_from_buffers_at(control_floor_family_buffers, floor_families, index))
		var sample_height := assignment_heights[index] if index < assignment_heights.size() else 0.0
		var transition_radius := _transition_accumulation_radius(semantic_weights, sample_height)
		if transition_radius > 0:
			var neighborhood_semantic := _accumulate_transition_weight_buffers_index(
				control_semantic_weight_buffers,
				semantics,
				control_raster_size,
				x,
				y,
				transition_radius
			)
			if not neighborhood_semantic.is_empty():
				semantic_weights = _normalize_surface_weights(_average_named_weight_sets([semantic_weights, neighborhood_semantic]))
			var neighborhood_family := _accumulate_transition_weight_buffers_index(
				control_floor_family_buffers,
				floor_families,
				control_raster_size,
				x,
				y,
				transition_radius
			)
			if not neighborhood_family.is_empty():
				family_weights = _normalize_surface_weights(_average_named_weight_sets([family_weights, neighborhood_family]))
		var current_key := _stable_surface_pair_key(
			String(base_semantics[index] if index < base_semantics.size() else SURFACE_DIRT),
			String(overlay_semantics[index] if index < overlay_semantics.size() else SURFACE_DIRT)
		)
		var hinted_key := _stable_surface_pair_key(String(pair_hint[0]), String(pair_hint[1]))
		if current_key == hinted_key:
			continue
		var hinted_weight := float(semantic_weights.get(String(pair_hint[0]), 0.0)) + float(semantic_weights.get(String(pair_hint[1]), 0.0))
		if hinted_weight < 0.12:
			continue
		var assignment := _build_stable_surface_assignment(semantic_weights, family_weights, surface_resolution_context, pair_hint)
		base_semantics[index] = String(assignment.get("base", SURFACE_DIRT))
		overlay_semantics[index] = String(assignment.get("overlay", SURFACE_DIRT))
		base_families[index] = String(assignment.get("base_family", ""))
		overlay_families[index] = String(assignment.get("overlay_family", ""))
		blends[index] = clampf(float(assignment.get("blend", 0.0)), 0.0, 1.0)
		changed += 1
	return changed


func _build_procgen_source_lattice(
	scene_path: String,
	terrain_path: String,
	terrain_node: Node3D,
	scope: Dictionary,
	raster_size: Vector2i,
	floor_families: Array,
	special_semantics: Array,
	surface_resolution_context: Dictionary
) -> Dictionary:
	var width := maxi(raster_size.x, 0)
	var height := maxi(raster_size.y, 0)
	var total_pixels := width * height
	if total_pixels <= 0:
		return {"ok": false, "message": "Splat compile failed: lattice size is invalid."}
	var valid := PackedByteArray()
	valid.resize(total_pixels)
	var heights := PackedFloat32Array()
	heights.resize(total_pixels)
	var slopes := PackedFloat32Array()
	slopes.resize(total_pixels)
	var biome_keys: Array = []
	biome_keys.resize(total_pixels)
	var topology_keys: Array = []
	topology_keys.resize(total_pixels)
	var floor_family_buffers := _create_weight_buffer_dict(floor_families, total_pixels)
	var field_rect := scope.get("field_rect", Rect2()) as Rect2
	var sample_runtime_context := _terrain_sample_runtime_context(scene_path, terrain_path, terrain_node, scope, false)
	var topology_weight_buffers := _create_weight_buffer_dict(_topology_weight_keys(), total_pixels)
	var misses := 0
	var started_ms := Time.get_ticks_msec()
	for y in range(height):
		for x in range(width):
			var index := y * width + x
			var world_position := _procgen_raster_world_position(field_rect, raster_size, x, y)
			var sample := _terrain_sample_metrics(scene_path, terrain_path, terrain_node, scope, world_position, [], sample_runtime_context)
			if not bool(sample.get("valid", false)):
				misses += 1
				continue
			valid[index] = 1
			heights[index] = float(sample.get("height", 0.0))
			slopes[index] = float(sample.get("slope", 0.0))
			biome_keys[index] = String(sample.get("biome_key", "grassland")).strip_edges().to_lower()
			topology_keys[index] = String(sample.get("topology_key", "none")).strip_edges().to_lower()
			_write_weight_value_at(floor_family_buffers, floor_families, index, _surface_family_weights_for_sample(sample, surface_resolution_context))
			_write_weight_value_at(topology_weight_buffers, _topology_weight_keys(), index, sample.get("topology_weights", {}) as Dictionary)
		if y % 64 == 0:
			_set_progress("Sampling Terrain3D + fields into cached lattice...", 0.02 + 0.38 * (float(y) / float(maxi(height - 1, 1))))
			await get_tree().process_frame
	return {
		"ok": true,
		"width": width,
		"height": height,
		"total_pixels": total_pixels,
		"field_rect": field_rect,
		"valid": valid,
		"heights": heights,
		"slopes": slopes,
		"biome_keys": biome_keys,
		"topology_keys": topology_keys,
		"environment_scalars": sample_runtime_context.get("environment_scalars", {}) as Dictionary,
		"floor_family_buffers": floor_family_buffers,
		"topology_weight_buffers": topology_weight_buffers,
		"misses": misses,
		"sampling_ms": Time.get_ticks_msec() - started_ms,
	}


func _lattice_sample_stub(lattice: Dictionary, index: int) -> Dictionary:
	var valid_buffer := lattice.get("valid", PackedByteArray()) as PackedByteArray
	if index < 0 or index >= valid_buffer.size() or valid_buffer[index] == 0:
		return {"valid": false}
	var heights := lattice.get("heights", PackedFloat32Array()) as PackedFloat32Array
	var slopes := lattice.get("slopes", PackedFloat32Array()) as PackedFloat32Array
	var biome_keys: Array = lattice.get("biome_keys", [])
	var topology_keys: Array = lattice.get("topology_keys", [])
	return {
		"valid": true,
		"height": heights[index] if index < heights.size() else 0.0,
		"slope": slopes[index] if index < slopes.size() else 0.0,
		"biome_key": String(biome_keys[index]) if index < biome_keys.size() else "grassland",
		"topology_key": String(topology_keys[index]) if index < topology_keys.size() else "none",
		"environment_scalars": lattice.get("environment_scalars", {}) as Dictionary,
	}


func _lattice_signature_for_index(lattice: Dictionary, index: int, floor_families: Array) -> Dictionary:
	var sample := _lattice_sample_stub(lattice, index)
	if not bool(sample.get("valid", false)):
		return {"valid": false}
	var family_weights := _named_weights_from_buffers_at(lattice.get("floor_family_buffers", {}) as Dictionary, floor_families, index)
	var topology_weights := _named_weights_from_buffers_at(lattice.get("topology_weight_buffers", {}) as Dictionary, _topology_weight_keys(), index)
	sample["topology_weights"] = topology_weights
	var water_weight := _water_edge_weight_for_sample(sample)
	var snow_weight := _surface_snow_weight_for_sample(sample)
	var cliff_candidate_weight := _cliff_candidate_weight_for_sample(sample, topology_weights)
	var rock_weight := _surface_rock_weight_for_sample(sample, topology_weights)
	return {
		"valid": true,
		"index": index,
		"height": float(sample.get("height", 0.0)),
		"slope": float(sample.get("slope", 0.0)),
		"biome_key": String(sample.get("biome_key", "")),
		"topology_key": String(sample.get("topology_key", "")),
		"family_weights": family_weights,
		"topology_weights": topology_weights,
		"water_weight": water_weight,
		"snow_weight": snow_weight,
		"water_edge": water_weight > 0.25,
		"snow": snow_weight > 0.25,
		"cliff_candidate_weight": cliff_candidate_weight,
		"rock_weight": rock_weight,
		"dominant_family": _dominant_named_weight_key(family_weights),
	}


func _block_center_index(block: Rect2i, width: int) -> int:
	var center_x := block.position.x + maxi(int(floor(float(block.size.x - 1) * 0.5)), 0)
	var center_y := block.position.y + maxi(int(floor(float(block.size.y - 1) * 0.5)), 0)
	return center_y * width + center_x


func _subdivide_block_rect(block: Rect2i) -> Array:
	var out: Array = []
	var widths: Array = [block.size.x]
	var heights: Array = [block.size.y]
	if block.size.x > 1:
		var first_w := maxi(int(ceil(float(block.size.x) * 0.5)), 1)
		widths = [first_w, block.size.x - first_w]
	if block.size.y > 1:
		var first_h := maxi(int(ceil(float(block.size.y) * 0.5)), 1)
		heights = [first_h, block.size.y - first_h]
	var current_y := block.position.y
	for height_any in heights:
		var child_h := int(height_any)
		if child_h <= 0:
			continue
		var current_x := block.position.x
		for width_any in widths:
			var child_w := int(width_any)
			if child_w <= 0:
				continue
			out.append(Rect2i(current_x, current_y, child_w, child_h))
			current_x += child_w
		current_y += child_h
	return out


func _adaptive_splat_buffers_from_lattice(
	lattice: Dictionary,
	floor_families: Array,
	special_semantics: Array,
	raster_size: Vector2i,
	floor_stride: Vector2i,
	floor_radius: Vector2i,
	water_broad_radius: Vector2i,
	water_border_radius: Vector2i,
	snow_broad_radius: Vector2i,
	snow_border_radius: Vector2i,
	rock_radius: Vector2i,
	surface_resolution_context: Dictionary
) -> Dictionary:
	var total_pixels := int(lattice.get("total_pixels", 0))
	if total_pixels <= 0:
		return {"ok": false, "message": "Splat compile failed: lattice is empty."}
	var floor_family_buffers := _create_weight_buffer_dict(floor_families, total_pixels)
	var special_buffers := _create_weight_buffer_dict(special_semantics, total_pixels)
	var root_block_size := _next_power_of_two_int(maxi(maxi(floor_stride.x, floor_stride.y), 1) * SPLAT_ADAPTIVE_ROOT_MULTIPLIER)
	root_block_size = mini(root_block_size, maxi(raster_size.x, raster_size.y))
	var stack: Array = []
	for y in range(0, raster_size.y, root_block_size):
		for x in range(0, raster_size.x, root_block_size):
			stack.append(Rect2i(
				x,
				y,
				mini(root_block_size, raster_size.x - x),
				mini(root_block_size, raster_size.y - y)
			))
	var initial_block_count := maxi(stack.size(), 1)
	var accepted_block_count := 0
	var refined_block_count := 0
	var adaptive_block_count := 0
	var floor_eligible_count := 0
	var floor_refine_eligible_count := 0
	var water_broad_eligible_count := 0
	var water_border_eligible_count := 0
	var snow_broad_eligible_count := 0
	var snow_border_eligible_count := 0
	var rock_eligible_count := 0
	var processed_blocks := 0
	while not stack.is_empty():
		var block_any: Variant = stack.pop_back()
		if not (block_any is Rect2i):
			continue
		var block := block_any as Rect2i
		var signatures: Array = []
		var has_valid_probe := false
		for pixel_any in _adaptive_probe_pixels_for_block(block):
			var pixel := pixel_any as Vector2i
			var index := pixel.y * raster_size.x + pixel.x
			var signature := _lattice_signature_for_index(lattice, index, floor_families)
			signatures.append(signature)
			has_valid_probe = has_valid_probe or bool(signature.get("valid", false))
		if not has_valid_probe:
			processed_blocks += 1
			continue
		var can_split := block.size.x > 1 or block.size.y > 1
		if can_split and _adaptive_block_needs_refine(signatures):
			adaptive_block_count += 1
			refined_block_count += 1
			for child_any in _subdivide_block_rect(block):
				if child_any is Rect2i:
					stack.append(child_any as Rect2i)
			processed_blocks += 1
			if processed_blocks % 256 == 0:
				_set_progress("Adaptive splat coverage...", 0.40 + 0.24 * clampf(float(processed_blocks) / float(initial_block_count * 8), 0.0, 1.0))
				await get_tree().process_frame
			continue
		var aggregate := _aggregate_block_signature(signatures, floor_families)
		if not bool(aggregate.get("valid", false)):
			processed_blocks += 1
			continue
		var area := block.size.x * block.size.y
		var family_weights := aggregate.get("family_weights", {}) as Dictionary
		_write_weight_block_with_radius(floor_family_buffers, floor_families, block, raster_size, family_weights, floor_radius)
		floor_eligible_count += area
		if block.size.x < root_block_size or block.size.y < root_block_size:
			floor_refine_eligible_count += area
		var water_weight := clampf(float(aggregate.get("water_weight", 0.0)), 0.0, 1.0)
		var snow_weight := clampf(float(aggregate.get("snow_weight", 0.0)), 0.0, 1.0)
		var rock_weight := clampf(float(aggregate.get("rock_weight", 0.0)), 0.0, 1.0)
		if water_weight > 0.0 and SURFACE_WATER_EDGE in special_semantics:
			var is_water_broad := float(aggregate.get("height", 0.0)) <= _water_edge_height_meters() - SPLAT_SHORELINE_BORDER_BAND_METERS
			_write_weight_block_with_radius(
				special_buffers,
				[SURFACE_WATER_EDGE],
				block,
				raster_size,
				{SURFACE_WATER_EDGE: water_weight},
				water_broad_radius if is_water_broad else water_border_radius
			)
			if is_water_broad:
				water_broad_eligible_count += area
			else:
				water_border_eligible_count += area
		if snow_weight > 0.0 and SURFACE_SNOW in special_semantics:
			var is_snow_broad := float(aggregate.get("height", 0.0)) >= _snow_line_meters() + SPLAT_SNOW_BORDER_BAND_METERS
			_write_weight_block_with_radius(
				special_buffers,
				[SURFACE_SNOW],
				block,
				raster_size,
				{SURFACE_SNOW: snow_weight},
				snow_broad_radius if is_snow_broad else snow_border_radius
			)
			if is_snow_broad:
				snow_broad_eligible_count += area
			else:
				snow_border_eligible_count += area
		if rock_weight > 0.0001 and SURFACE_ROCK in special_semantics:
			_write_weight_block_with_radius(special_buffers, [SURFACE_ROCK], block, raster_size, {SURFACE_ROCK: rock_weight}, rock_radius)
			rock_eligible_count += area
		var cliff_candidate_weight := clampf(float(aggregate.get("cliff_candidate_weight", 0.0)), 0.0, 1.0)
		if cliff_candidate_weight > 0.0001 and "cliff_candidate" in special_semantics:
			_write_weight_block_with_radius(special_buffers, ["cliff_candidate"], block, raster_size, {"cliff_candidate": cliff_candidate_weight}, rock_radius)
		accepted_block_count += 1
		processed_blocks += 1
		if processed_blocks % 256 == 0:
			_set_progress("Adaptive splat coverage...", 0.40 + 0.24 * clampf(float(processed_blocks) / float(initial_block_count * 8), 0.0, 1.0))
			await get_tree().process_frame
	return {
		"ok": true,
		"floor_family_buffers": floor_family_buffers,
		"special_buffers": special_buffers,
		"accepted_block_count": accepted_block_count,
		"refined_block_count": refined_block_count,
		"adaptive_block_count": adaptive_block_count,
		"floor_eligible_count": floor_eligible_count,
		"floor_refine_eligible_count": floor_refine_eligible_count,
		"water_broad_eligible_count": water_broad_eligible_count,
		"water_border_eligible_count": water_border_eligible_count,
		"snow_broad_eligible_count": snow_broad_eligible_count,
		"snow_border_eligible_count": snow_border_eligible_count,
		"rock_eligible_count": rock_eligible_count,
	}


func _pack_terrain3d_control_word(base_slot: int, overlay_slot: int, blend: float) -> int:
	var clamped_base := clampi(base_slot, 0, 31)
	var clamped_overlay := clampi(overlay_slot, 0, 31)
	var blend_byte := clampi(int(round(clampf(blend, 0.0, 1.0) * 255.0)), 0, 255)
	return ((clamped_base & 0x1F) << 27) | ((clamped_overlay & 0x1F) << 22) | ((blend_byte & 0xFF) << 14)


func _uniform_region_fill_candidate(
	raster_size: Vector2i,
	assignment_valid: PackedByteArray,
	base_semantics: Array,
	overlay_semantics: Array,
	base_families: Array,
	overlay_families: Array,
	blends: PackedFloat32Array,
	biome_keys: Array,
	topology_keys: Array
) -> Dictionary:
	var first_index := -1
	var first_base_semantic := ""
	var first_overlay_semantic := ""
	var first_base_family := ""
	var first_overlay_family := ""
	var first_blend_byte := -1
	var first_biome_key := ""
	var first_topology_key := ""
	var valid_count := 0
	for index in range(raster_size.x * raster_size.y):
		if index < 0 or index >= assignment_valid.size() or assignment_valid[index] == 0:
			continue
		valid_count += 1
		var base_semantic := String(base_semantics[index] if index < base_semantics.size() else SURFACE_DIRT)
		var overlay_semantic := String(overlay_semantics[index] if index < overlay_semantics.size() else base_semantic)
		var base_family := String(base_families[index] if index < base_families.size() else "")
		var overlay_family := String(overlay_families[index] if index < overlay_families.size() else base_family)
		var blend_byte := clampi(int(round((blends[index] if index < blends.size() else 0.0) * 255.0)), 0, 255)
		var biome_key := String(biome_keys[index] if index < biome_keys.size() else "")
		var topology_key := String(topology_keys[index] if index < topology_keys.size() else "")
		if first_index < 0:
			first_index = index
			first_base_semantic = base_semantic
			first_overlay_semantic = overlay_semantic
			first_base_family = base_family
			first_overlay_family = overlay_family
			first_blend_byte = blend_byte
			first_biome_key = biome_key
			first_topology_key = topology_key
			continue
		if base_semantic != first_base_semantic:
			return {}
		if overlay_semantic != first_overlay_semantic:
			return {}
		if base_family != first_base_family:
			return {}
		if overlay_family != first_overlay_family:
			return {}
		if blend_byte != first_blend_byte:
			return {}
		if biome_key != first_biome_key:
			return {}
		if topology_key != first_topology_key:
			return {}
	if first_index < 0 or valid_count <= 0:
		return {}
	return {
		"index": first_index,
		"base_semantic": first_base_semantic,
		"overlay_semantic": first_overlay_semantic,
		"base_family": first_base_family,
		"overlay_family": first_overlay_family,
		"blend": float(first_blend_byte) / 255.0,
		"valid_count": valid_count,
	}


func _height_import_payload_from_terrain(data: Object, field_rect: Rect2, raster_size: Vector2i) -> Dictionary:
	var total_pixels := raster_size.x * raster_size.y
	if total_pixels <= 0:
		return {"ok": false, "message": "Apply splat failed: invalid raster for height preservation."}
	if data == null or not data.has_method("get_height"):
		return {"ok": false, "message": "Apply splat failed: Terrain3D height sampling is unavailable."}
	var valid := PackedByteArray()
	valid.resize(total_pixels)
	var heights := PackedFloat32Array()
	heights.resize(total_pixels)
	var min_height := INF
	var max_height := -INF
	for y in range(raster_size.y):
		for x in range(raster_size.x):
			var index := y * raster_size.x + x
			var world_position := _procgen_height_grid_world_position(field_rect, raster_size, x, y)
			var height := float(data.call("get_height", world_position))
			if not is_finite(height):
				continue
			valid[index] = 1
			heights[index] = height
			if height < min_height:
				min_height = height
			if height > max_height:
				max_height = height
		if y % 64 == 0:
			_set_progress("Preserving Terrain3D height...", 0.965)
			await get_tree().process_frame
	if not is_finite(min_height) or not is_finite(max_height):
		min_height = 0.0
		max_height = 0.0
	var height_scale := maxf(max_height - min_height, 0.0)
	var encoded_scale := maxf(height_scale, 1.0)
	var bytes := PackedByteArray()
	bytes.resize(total_pixels * 4)
	for index in range(total_pixels):
		var normalized := 0.0
		if valid[index] != 0:
			if height_scale > 0.0001:
				normalized = clampf((float(heights[index]) - min_height) / height_scale, 0.0, 1.0)
			else:
				normalized = 0.0
		bytes.encode_float(index * 4, normalized)
	var height_image := Image.create_from_data(raster_size.x, raster_size.y, false, Image.FORMAT_RF, bytes)
	if height_image == null or height_image.is_empty():
		return {"ok": false, "message": "Apply splat failed: could not build height preservation image."}
	return {
		"ok": true,
		"image": height_image,
		"height_offset": min_height,
		"height_scale": encoded_scale,
		"height_min": min_height,
		"height_max": max_height,
	}


func _procgen_height_grid_world_position(rect: Rect2, raster_size: Vector2i, x: int, y: int) -> Vector3:
	if absf(rect.size.x) <= 0.0001 or absf(rect.size.y) <= 0.0001:
		return Vector3.ZERO
	var u := 0.5
	var v := 0.5
	if raster_size.x > 1:
		u = float(x) / float(raster_size.x - 1)
	if raster_size.y > 1:
		v = float(y) / float(raster_size.y - 1)
	return Vector3(
		rect.position.x + rect.size.x * u,
		0.0,
		rect.position.y + rect.size.y * v
	)


func _procgen_raster_axis_positions(rect: Rect2, raster_size: Vector2i) -> Dictionary:
	var x_positions := PackedFloat32Array()
	var z_positions := PackedFloat32Array()
	x_positions.resize(maxi(raster_size.x, 0))
	z_positions.resize(maxi(raster_size.y, 0))
	for x in range(raster_size.x):
		var u := 0.5
		if raster_size.x > 1:
			u = float(x) / float(raster_size.x - 1)
		x_positions[x] = rect.position.x + rect.size.x * clampf(u, 0.0, 1.0)
	for y in range(raster_size.y):
		var v := 0.5
		if raster_size.y > 1:
			v = float(y) / float(raster_size.y - 1)
		z_positions[y] = rect.position.y + rect.size.y * clampf(v, 0.0, 1.0)
	return {
		"x_positions": x_positions,
		"z_positions": z_positions,
	}


func _source_lattice_raster_size(control_raster_size: Vector2i, floor_raster_size: Vector2i, special_raster_size: Vector2i) -> Vector2i:
	var special_x := int(ceil(float(maxi(special_raster_size.x, 1)) * SPLAT_SPECIAL_SOURCE_SCALE))
	var special_y := int(ceil(float(maxi(special_raster_size.y, 1)) * SPLAT_SPECIAL_SOURCE_SCALE))
	return Vector2i(
		clampi(maxi(maxi(floor_raster_size.x, special_x), 1), 1, maxi(control_raster_size.x, 1)),
		clampi(maxi(maxi(floor_raster_size.y, special_y), 1), 1, maxi(control_raster_size.y, 1))
	)


func _terrain_data_supports_direct_control_write(data: Object) -> bool:
	if data == null:
		return false
	return data.has_method("set_control")


func _import_compiled_splat_control_image(
	data: Object,
	scene_path: String,
	terrain_path: String,
	terrain_node: Node3D,
	scope: Dictionary,
	compile: Dictionary,
	semantic_to_slot: Dictionary,
	surface_resolution_context: Dictionary
) -> Dictionary:
	var raster_any: Variant = compile.get("control_raster_size", Vector2i.ZERO)
	if not (raster_any is Vector2i):
		return {"ok": false, "message": "Apply splat failed: missing control raster size."}
	var raster_size := raster_any as Vector2i
	var total_pixels := raster_size.x * raster_size.y
	if total_pixels <= 0:
		return {"ok": false, "message": "Apply splat failed: empty control raster."}
	var lattice := compile.get("lattice", {}) as Dictionary
	var base_semantics: Array = compile.get("assignment_base_semantics", [])
	var overlay_semantics: Array = compile.get("assignment_overlay_semantics", [])
	var base_families: Array = compile.get("assignment_base_families", [])
	var overlay_families: Array = compile.get("assignment_overlay_families", [])
	var blends := compile.get("assignment_blends", PackedFloat32Array()) as PackedFloat32Array
	var assignment_valid := compile.get("assignment_valid", PackedByteArray()) as PackedByteArray
	var assignment_heights := compile.get("assignment_heights", PackedFloat32Array()) as PackedFloat32Array
	var assignment_slopes := compile.get("assignment_slopes", PackedFloat32Array()) as PackedFloat32Array
	var assignment_biome_keys: Array = compile.get("assignment_biome_keys", [])
	var assignment_topology_keys: Array = compile.get("assignment_topology_keys", [])
	var wrote := 0
	var skipped_invalid := 0
	var verify_samples: Array = []
	var family_choice_counts := {}
	var slot_choice_counts := {}
	var variant_choice_counts := {}
	var choice_examples := PackedStringArray()
	var field_rect := scope.get("field_rect", Rect2()) as Rect2
	var raster_axes := _procgen_raster_axis_positions(field_rect, raster_size)
	var x_positions := raster_axes.get("x_positions", PackedFloat32Array()) as PackedFloat32Array
	var z_positions := raster_axes.get("z_positions", PackedFloat32Array()) as PackedFloat32Array
	var supports_direct_write := _terrain_data_supports_direct_control_write(data)
	var touched_region_keys := {}
	for region_any in _scope_region_locations(scope):
		if region_any is Vector2i:
			var region_location := region_any as Vector2i
			touched_region_keys["%d,%d" % [region_location.x, region_location.y]] = region_location
	if not supports_direct_write:
		return {"ok": false, "message": "Apply splat failed: Terrain3D direct control writes are unavailable."}
	var slot_choice_cache := {}
	var uniform_fill := _uniform_region_fill_candidate(
		raster_size,
		assignment_valid,
		base_semantics,
		overlay_semantics,
		base_families,
		overlay_families,
		blends,
		assignment_biome_keys,
		assignment_topology_keys
	)
	if not uniform_fill.is_empty():
		var fill_index := int(uniform_fill.get("index", -1))
		if fill_index >= 0:
			var fill_sample := {
				"valid": true,
				"height": assignment_heights[fill_index] if fill_index < assignment_heights.size() else 0.0,
				"slope": assignment_slopes[fill_index] if fill_index < assignment_slopes.size() else 0.0,
				"biome_key": String(assignment_biome_keys[fill_index] if fill_index < assignment_biome_keys.size() else "grassland"),
				"topology_key": String(assignment_topology_keys[fill_index] if fill_index < assignment_topology_keys.size() else "none"),
				"environment_scalars": lattice.get("environment_scalars", {}) as Dictionary,
			}
			var fill_base_semantic := String(uniform_fill.get("base_semantic", SURFACE_DIRT))
			var fill_overlay_semantic := String(uniform_fill.get("overlay_semantic", fill_base_semantic))
			var fill_base_family := String(uniform_fill.get("base_family", ""))
			var fill_overlay_family := String(uniform_fill.get("overlay_family", fill_base_family))
			var fill_blend := clampf(float(uniform_fill.get("blend", 0.0)), 0.0, 1.0)
			var fill_base_request_tags := _variant_request_tags_for_sample(fill_sample, fill_base_semantic, fill_base_family, surface_resolution_context)
			var fill_overlay_request_tags := _variant_request_tags_for_sample(fill_sample, fill_overlay_semantic, fill_overlay_family, surface_resolution_context)
			var fill_base_choice := _resolve_slot_candidate_for_surface_family(fill_base_semantic, fill_base_family, semantic_to_slot, surface_resolution_context, fill_base_request_tags)
			var fill_overlay_choice := _resolve_slot_candidate_for_surface_family(fill_overlay_semantic, fill_overlay_family, semantic_to_slot, surface_resolution_context, fill_overlay_request_tags)
			var fill_base_slot := int(fill_base_choice.get("slot_index", _variant_to_int_or_default(semantic_to_slot.get(fill_base_semantic, -1), -1)))
			var fill_overlay_slot := int(fill_overlay_choice.get("slot_index", _variant_to_int_or_default(semantic_to_slot.get(fill_overlay_semantic, -1), -1)))
			if fill_base_slot < 0:
				fill_base_slot = _variant_to_int_or_default(semantic_to_slot.get(SURFACE_DIRT, 0), 0)
			if fill_overlay_slot < 0:
				fill_overlay_slot = fill_base_slot
			var fill_word := _pack_terrain3d_control_word(fill_base_slot, fill_overlay_slot, fill_blend)
			var fill_dominant_is_overlay := fill_blend >= 0.5
			var fill_dominant_slot := fill_overlay_slot if fill_dominant_is_overlay else fill_base_slot
			var fill_dominant_family := fill_overlay_family if fill_dominant_is_overlay else fill_base_family
			var fill_dominant_choice := fill_overlay_choice if fill_dominant_is_overlay else fill_base_choice
			var fill_dominant_variant_id := String(fill_dominant_choice.get("terrain3d_surface_variant_id", "")).strip_edges()
			for index in range(total_pixels):
				if index < 0 or index >= assignment_valid.size() or assignment_valid[index] == 0:
					skipped_invalid += 1
					continue
				var x := index % raster_size.x
				var y := int(index / raster_size.x)
				var world_position := Vector3(
					x_positions[x] if x < x_positions.size() else field_rect.position.x,
					0.0,
					z_positions[y] if y < z_positions.size() else field_rect.position.y
				)
				data.call("set_control", world_position, fill_word)
				if verify_samples.size() < 16:
					verify_samples.append({
						"world_position": world_position,
						"base_slot": fill_base_slot,
						"overlay_slot": fill_overlay_slot,
						"dominant_slot": fill_dominant_slot,
						"blend": fill_blend,
					})
				wrote += 1
				if wrote % 4096 == 0:
					_set_progress(
						"Applying Terrain3D replace-paint fast path...",
						0.96 * clampf(float(wrote) / float(maxi(total_pixels, 1)), 0.0, 1.0)
					)
					await get_tree().process_frame
			_increment_named_count(family_choice_counts, fill_dominant_family, int(uniform_fill.get("valid_count", wrote)))
			_increment_named_count(slot_choice_counts, "slot %d" % fill_dominant_slot, int(uniform_fill.get("valid_count", wrote)))
			if not fill_dominant_variant_id.is_empty():
				_increment_named_count(variant_choice_counts, fill_dominant_variant_id, int(uniform_fill.get("valid_count", wrote)))
			if choice_examples.is_empty():
				var fill_example_target := fill_dominant_family if not fill_dominant_family.is_empty() else (fill_overlay_semantic if fill_dominant_is_overlay else fill_base_semantic)
				var fill_example_line := "uniform region -> slot %d <- %s" % [fill_dominant_slot, fill_example_target]
				if not fill_dominant_variant_id.is_empty():
					fill_example_line += " <- %s" % fill_dominant_variant_id
				choice_examples.append(fill_example_line)
			var import_started_ms := Time.get_ticks_msec()
			if data.has_method("set_region_modified"):
				for region_any in touched_region_keys.values():
					if region_any is Vector2i:
						data.call("set_region_modified", region_any)
			if terrain_node.has_method("update_aabbs"):
				terrain_node.call("update_aabbs")
			var verify_report := _verify_imported_control_samples(data, verify_samples)
			return {
				"ok": wrote > 0,
				"message": "Apply splat complete: uniform replace-paint fast path wrote %d control cell(s), skipped %d invalid sample(s). Verified %d/%d control readbacks and %d/%d dominant-surface readbacks." % [
					wrote,
					skipped_invalid,
					int(verify_report.get("verified_control", 0)),
					int(verify_report.get("sample_count", 0)),
					int(verify_report.get("verified_dominant", 0)),
					int(verify_report.get("sample_count", 0)),
				],
				"import_ms": Time.get_ticks_msec() - import_started_ms,
				"family_choice_counts": family_choice_counts,
				"slot_choice_counts": slot_choice_counts,
				"variant_choice_counts": variant_choice_counts,
				"choice_examples": choice_examples,
				"verify_report": verify_report,
			}
	for index in range(total_pixels):
		var sample := {
			"valid": index >= 0 and index < assignment_valid.size() and assignment_valid[index] != 0,
			"height": assignment_heights[index] if index < assignment_heights.size() else 0.0,
			"slope": assignment_slopes[index] if index < assignment_slopes.size() else 0.0,
			"biome_key": String(assignment_biome_keys[index]) if index < assignment_biome_keys.size() else "grassland",
			"topology_key": String(assignment_topology_keys[index]) if index < assignment_topology_keys.size() else "none",
			"environment_scalars": lattice.get("environment_scalars", {}) as Dictionary,
		}
		if not bool(sample.get("valid", false)):
			skipped_invalid += 1
			continue
		var base_semantic := String(base_semantics[index] if index < base_semantics.size() else SURFACE_DIRT)
		var overlay_semantic := String(overlay_semantics[index] if index < overlay_semantics.size() else base_semantic)
		var base_family := String(base_families[index] if index < base_families.size() else "")
		var overlay_family := String(overlay_families[index] if index < overlay_families.size() else base_family)
		var blend := blends[index] if index < blends.size() else 0.0
		var sample_signature := _sample_variant_context_signature(sample)
		var base_cache_key := "%s|%s|%s" % [base_semantic.strip_edges().to_lower(), base_family.strip_edges().to_lower(), sample_signature]
		var overlay_cache_key := "%s|%s|%s" % [overlay_semantic.strip_edges().to_lower(), overlay_family.strip_edges().to_lower(), sample_signature]
		var base_cached_any: Variant = slot_choice_cache.get(base_cache_key, {})
		var base_cached: Dictionary = base_cached_any if base_cached_any is Dictionary else {}
		var base_request_tags: Array = []
		var base_choice := {}
		if base_cached.is_empty():
			base_request_tags = _variant_request_tags_for_sample(sample, base_semantic, base_family, surface_resolution_context)
			base_choice = _resolve_slot_candidate_for_surface_family(base_semantic, base_family, semantic_to_slot, surface_resolution_context, base_request_tags)
			slot_choice_cache[base_cache_key] = {
				"tags": base_request_tags.duplicate(),
				"choice": base_choice.duplicate(true),
			}
		else:
			base_request_tags = (base_cached.get("tags", []) as Array).duplicate()
			base_choice = (base_cached.get("choice", {}) as Dictionary).duplicate(true)
		var overlay_cached_any: Variant = slot_choice_cache.get(overlay_cache_key, {})
		var overlay_cached: Dictionary = overlay_cached_any if overlay_cached_any is Dictionary else {}
		var overlay_request_tags: Array = []
		var overlay_choice := {}
		if overlay_cached.is_empty():
			overlay_request_tags = _variant_request_tags_for_sample(sample, overlay_semantic, overlay_family, surface_resolution_context)
			overlay_choice = _resolve_slot_candidate_for_surface_family(overlay_semantic, overlay_family, semantic_to_slot, surface_resolution_context, overlay_request_tags)
			slot_choice_cache[overlay_cache_key] = {
				"tags": overlay_request_tags.duplicate(),
				"choice": overlay_choice.duplicate(true),
			}
		else:
			overlay_request_tags = (overlay_cached.get("tags", []) as Array).duplicate()
			overlay_choice = (overlay_cached.get("choice", {}) as Dictionary).duplicate(true)
		var base_slot := int(base_choice.get("slot_index", _variant_to_int_or_default(semantic_to_slot.get(base_semantic, -1), -1)))
		var overlay_slot := int(overlay_choice.get("slot_index", _variant_to_int_or_default(semantic_to_slot.get(overlay_semantic, -1), -1)))
		if base_slot < 0:
			base_slot = _variant_to_int_or_default(semantic_to_slot.get(SURFACE_DIRT, 0), 0)
		if overlay_slot < 0:
			overlay_slot = base_slot
		var x := index % raster_size.x
		var y := int(index / raster_size.x)
		var world_position := Vector3(
			x_positions[x] if x < x_positions.size() else field_rect.position.x,
			0.0,
			z_positions[y] if y < z_positions.size() else field_rect.position.y
		)
		data.call("set_control", world_position, _pack_terrain3d_control_word(base_slot, overlay_slot, blend))
		var dominant_is_overlay := blend >= 0.5
		var dominant_slot := overlay_slot if dominant_is_overlay else base_slot
		var dominant_family := overlay_family if dominant_is_overlay else base_family
		var dominant_choice := overlay_choice if dominant_is_overlay else base_choice
		var dominant_variant_id := String(dominant_choice.get("terrain3d_surface_variant_id", "")).strip_edges()
		_increment_named_count(family_choice_counts, dominant_family)
		_increment_named_count(slot_choice_counts, "slot %d" % dominant_slot)
		if not dominant_variant_id.is_empty():
			_increment_named_count(variant_choice_counts, dominant_variant_id)
		if choice_examples.size() < 6:
			var example_tags := PackedStringArray()
			for tag_any in dominant_choice.get("matched_tags", []):
				var tag := String(tag_any).strip_edges()
				if not tag.is_empty():
					example_tags.append(tag)
			var example_target := dominant_family if not dominant_family.is_empty() else (overlay_semantic if dominant_is_overlay else base_semantic)
			var example_line := "slot %d <- %s" % [dominant_slot, example_target]
			if not dominant_variant_id.is_empty():
				example_line += " <- %s" % dominant_variant_id
			if not example_tags.is_empty():
				example_line += " (%s)" % ", ".join(example_tags)
			choice_examples.append(example_line)
		if verify_samples.size() < 16:
			var verify_x := index % raster_size.x
			var verify_y := int(index / raster_size.x)
			verify_samples.append({
				"world_position": _procgen_raster_world_position(field_rect, raster_size, verify_x, verify_y),
				"base_slot": base_slot,
				"overlay_slot": overlay_slot,
				"dominant_slot": dominant_slot,
				"blend": clampf(blend, 0.0, 1.0),
			})
		wrote += 1
		if wrote % 4096 == 0:
			_set_progress(
				"Applying Terrain3D control...",
				0.96 * clampf(float(wrote) / float(maxi(total_pixels, 1)), 0.0, 1.0)
			)
			await get_tree().process_frame
	var import_started_ms := Time.get_ticks_msec()
	if data.has_method("set_region_modified"):
		for region_any in touched_region_keys.values():
			if region_any is Vector2i:
				data.call("set_region_modified", region_any as Vector2i, true)
	return {
		"ok": true,
		"wrote": wrote,
		"skipped_invalid": skipped_invalid,
		"family_choice_counts": family_choice_counts,
		"slot_choice_counts": slot_choice_counts,
		"variant_choice_counts": variant_choice_counts,
		"choice_examples": choice_examples,
		"verify_samples": verify_samples,
		"preserved_height_min": 0.0,
		"preserved_height_max": 0.0,
		"direct_control_write": true,
		"import_ms": Time.get_ticks_msec() - import_started_ms,
	}


func _verify_imported_control_samples(data: Object, verify_samples: Array) -> Dictionary:
	var verified_control := 0
	var verified_dominant := 0
	for sample_any in verify_samples:
		if not (sample_any is Dictionary):
			continue
		var sample := sample_any as Dictionary
		var world_position_any: Variant = sample.get("world_position", Vector3.ZERO)
		if not (world_position_any is Vector3):
			continue
		var texture_ids := _terrain_texture_ids_at(data, world_position_any as Vector3)
		if int(texture_ids.get("base", -1)) == int(sample.get("base_slot", -1)) and int(texture_ids.get("overlay", -1)) == int(sample.get("overlay_slot", -1)):
			verified_control += 1
		if int(texture_ids.get("dominant", -1)) == int(sample.get("dominant_slot", -1)):
			verified_dominant += 1
	return {
		"verified_control": verified_control,
		"verified_dominant": verified_dominant,
		"sample_count": verify_samples.size(),
	}


func _active_surface_semantics_for_splat(supported_semantics: Array = []) -> Array:
	var ordered := [SURFACE_DIRT, SURFACE_GRASS, SURFACE_SAND]
	if _snow_enabled():
		ordered.append(SURFACE_SNOW)
	if _emit_rock_splat():
		ordered.append(SURFACE_ROCK)
	if supported_semantics.is_empty():
		return ordered
	var supported := {}
	for semantic_any in supported_semantics:
		supported[String(semantic_any).strip_edges().to_lower()] = true
	var out: Array = []
	for semantic in ordered:
		if supported.has(semantic):
			out.append(semantic)
	return out if not out.is_empty() else [SURFACE_DIRT]


func _floor_surface_semantics_for_splat(supported_semantics: Array = []) -> Array:
	var ordered := [SURFACE_DIRT, SURFACE_GRASS, SURFACE_SAND]
	if supported_semantics.is_empty():
		return ordered
	var supported := {}
	for semantic_any in supported_semantics:
		supported[String(semantic_any).strip_edges().to_lower()] = true
	var out: Array = []
	for semantic in ordered:
		if supported.has(semantic):
			out.append(semantic)
	return out if not out.is_empty() else [SURFACE_DIRT]


func _floor_surface_families_for_splat(surface_resolution_context: Dictionary, supported_floor_semantics: Array = []) -> Array:
	var supported := {}
	for semantic_any in supported_floor_semantics:
		supported[String(semantic_any).strip_edges().to_lower()] = true
	var out: Array = []
	var seen := {}
	for semantic_any in supported.keys():
		var semantic := String(semantic_any).strip_edges().to_lower()
		var family_id := _default_surface_family_for_semantic(semantic, surface_resolution_context).strip_edges().to_lower()
		if not family_id.is_empty() and not seen.has(family_id):
			out.append(family_id)
			seen[family_id] = true
	var preset_hints := surface_resolution_context.get("preset_hints", {}) as Dictionary
	for hint_any in preset_hints.values():
		var family_id := _resolve_surface_family_hint(String(hint_any), surface_resolution_context).strip_edges().to_lower()
		var semantic := _surface_semantic_for_family(family_id, surface_resolution_context)
		if family_id.is_empty() or semantic.is_empty() or (not supported.is_empty() and not supported.has(semantic)) or seen.has(family_id):
			continue
		out.append(family_id)
		seen[family_id] = true
	var biome_surface_families := surface_resolution_context.get("biome_surface_families", {}) as Dictionary
	for hint_any in biome_surface_families.values():
		var family_id := _resolve_surface_family_hint(String(hint_any), surface_resolution_context).strip_edges().to_lower()
		var semantic := _surface_semantic_for_family(family_id, surface_resolution_context)
		if family_id.is_empty() or semantic.is_empty() or (not supported.is_empty() and not supported.has(semantic)) or seen.has(family_id):
			continue
		out.append(family_id)
		seen[family_id] = true
	var semantic_family_candidates := surface_resolution_context.get("semantic_family_candidates", {}) as Dictionary
	for semantic_any in semantic_family_candidates.keys():
		var semantic := String(semantic_any).strip_edges().to_lower()
		if not supported.is_empty() and not supported.has(semantic):
			continue
		for candidate_any in semantic_family_candidates.get(semantic_any, []):
			if not (candidate_any is Dictionary):
				continue
			var family_id := String((candidate_any as Dictionary).get("family_id", "")).strip_edges().to_lower()
			if family_id.is_empty() or seen.has(family_id):
				continue
			out.append(family_id)
			seen[family_id] = true
	return out if not out.is_empty() else [_default_surface_family_for_semantic(SURFACE_DIRT, surface_resolution_context)]


func _special_surface_semantics_for_splat(supported_semantics: Array = []) -> Array:
	var ordered: Array = []
	if _water_edge_enabled():
		ordered.append(SURFACE_WATER_EDGE)
	if _snow_enabled():
		ordered.append(SURFACE_SNOW)
	if _emit_rock_splat():
		ordered.append(SURFACE_ROCK)
	if supported_semantics.is_empty():
		return ordered
	var supported := {}
	for semantic_any in supported_semantics:
		supported[String(semantic_any).strip_edges().to_lower()] = true
	var out: Array = []
	for semantic in ordered:
		if supported.has(semantic):
			out.append(semantic)
	return out


func _derived_mask_semantics_for_procgen() -> Array:
	return [SURFACE_WATER_EDGE, SURFACE_SNOW, SURFACE_ROCK, "cliff_candidate"]


func _create_surface_weight_images(raster_size: Vector2i, semantics: Array) -> Dictionary:
	var images := {}
	for semantic_any in semantics:
		var semantic := String(semantic_any).strip_edges().to_lower()
		var image := Image.create(maxi(raster_size.x, 1), maxi(raster_size.y, 1), false, Image.FORMAT_RF)
		image.fill(Color(0.0, 0.0, 0.0, 1.0))
		images[semantic] = image
	return images


func _write_surface_weight_pixel(weight_images: Dictionary, keys: Array, x: int, y: int, weights: Dictionary) -> void:
	for key_any in keys:
		var key := String(key_any).strip_edges().to_lower()
		var image := weight_images.get(key, null) as Image
		if image == null:
			continue
		image.set_pixel(x, y, Color(float(weights.get(key, 0.0)), 0.0, 0.0, 1.0))


func _write_surface_weight_stamp(weight_images: Dictionary, keys: Array, x: int, y: int, radius: Vector2i, weights: Dictionary) -> void:
	var rx := maxi(radius.x, 0)
	var ry := maxi(radius.y, 0)
	for key_any in keys:
		var key := String(key_any).strip_edges().to_lower()
		var image := weight_images.get(key, null) as Image
		if image == null:
			continue
		var base_weight := float(weights.get(key, 0.0))
		if base_weight <= 0.0:
			continue
		var width := image.get_width()
		var height := image.get_height()
		for py in range(maxi(y - ry, 0), mini(y + ry + 1, height)):
			for px in range(maxi(x - rx, 0), mini(x + rx + 1, width)):
				var existing := image.get_pixel(px, py).r
				image.set_pixel(px, py, Color(existing + base_weight, 0.0, 0.0, 1.0))


func _raster_stride_from_target(source_raster: Vector2i, target_raster: Vector2i) -> Vector2i:
	if source_raster.x <= 0 or source_raster.y <= 0:
		return Vector2i.ONE
	if target_raster.x <= 0 or target_raster.y <= 0:
		return Vector2i.ONE
	return Vector2i(
		maxi(int(ceil(float(source_raster.x) / float(maxi(target_raster.x, 1)))), 1),
		maxi(int(ceil(float(source_raster.y) / float(maxi(target_raster.y, 1)))), 1)
	)


func _raster_stamp_radius_from_stride(stride: Vector2i) -> Vector2i:
	return Vector2i(
		maxi(stride.x - 1, 0),
		maxi(stride.y - 1, 0)
	)


func _adaptive_block_rect(x: int, y: int, stride: Vector2i, raster_size: Vector2i) -> Rect2i:
	return Rect2i(
		x,
		y,
		maxi(mini(stride.x, raster_size.x - x), 1),
		maxi(mini(stride.y, raster_size.y - y), 1)
	)


func _adaptive_probe_pixels_for_block(block: Rect2i) -> Array:
	var max_x := block.position.x + block.size.x - 1
	var max_y := block.position.y + block.size.y - 1
	var mid_x := block.position.x + maxi(int(floor(float(block.size.x - 1) * 0.5)), 0)
	var mid_y := block.position.y + maxi(int(floor(float(block.size.y - 1) * 0.5)), 0)
	var probes := [
		Vector2i(mid_x, mid_y),
		Vector2i(block.position.x, block.position.y),
		Vector2i(max_x, block.position.y),
		Vector2i(block.position.x, max_y),
		Vector2i(max_x, max_y),
		Vector2i(mid_x, block.position.y),
		Vector2i(mid_x, max_y),
		Vector2i(block.position.x, mid_y),
		Vector2i(max_x, mid_y),
	]
	var seen := {}
	var out: Array = []
	for probe_any in probes:
		if not (probe_any is Vector2i):
			continue
		var probe := probe_any as Vector2i
		var key := "%d,%d" % [probe.x, probe.y]
		if seen.has(key):
			continue
		seen[key] = true
		out.append(probe)
	return out


func _average_named_weight_sets(weight_sets: Array) -> Dictionary:
	var totals := {}
	var valid_count := 0
	for weights_any in weight_sets:
		if not (weights_any is Dictionary):
			continue
		valid_count += 1
		var weights := weights_any as Dictionary
		for key_any in weights.keys():
			var key := String(key_any).strip_edges().to_lower()
			if key.is_empty():
				continue
			totals[key] = float(totals.get(key, 0.0)) + maxf(float(weights.get(key_any, 0.0)), 0.0)
	if valid_count <= 0:
		return {}
	for key_any in totals.keys():
		totals[key_any] = float(totals.get(key_any, 0.0)) / float(valid_count)
	return totals


func _aggregate_block_signature(signatures: Array, floor_families: Array) -> Dictionary:
	var valid_signatures: Array = []
	for signature_any in signatures:
		if signature_any is Dictionary and bool((signature_any as Dictionary).get("valid", false)):
			valid_signatures.append(signature_any)
	if valid_signatures.is_empty():
		return {"valid": false}
	var family_sets: Array = []
	var topology_sets: Array = []
	var height_total := 0.0
	var slope_total := 0.0
	var water_total := 0.0
	var snow_total := 0.0
	var cliff_candidate_total := 0.0
	var rock_total := 0.0
	for signature_any in valid_signatures:
		var signature := signature_any as Dictionary
		family_sets.append(signature.get("family_weights", {}) as Dictionary)
		topology_sets.append(signature.get("topology_weights", {}) as Dictionary)
		height_total += float(signature.get("height", 0.0))
		slope_total += float(signature.get("slope", 0.0))
		water_total += clampf(float(signature.get("water_weight", 0.0)), 0.0, 1.0)
		snow_total += clampf(float(signature.get("snow_weight", 0.0)), 0.0, 1.0)
		cliff_candidate_total += clampf(float(signature.get("cliff_candidate_weight", 0.0)), 0.0, 1.0)
		rock_total += clampf(float(signature.get("rock_weight", 0.0)), 0.0, 1.0)
	var count := float(valid_signatures.size())
	var family_weights := _average_named_weight_sets(family_sets)
	var topology_weights := _average_named_weight_sets(topology_sets)
	return {
		"valid": true,
		"family_weights": family_weights,
		"topology_weights": topology_weights,
		"height": height_total / count,
		"slope": slope_total / count,
		"water_weight": water_total / count,
		"snow_weight": snow_total / count,
		"cliff_candidate_weight": cliff_candidate_total / count,
		"rock_weight": rock_total / count,
		"dominant_family": _dominant_named_weight_key(family_weights),
	}


func _adaptive_signature_for_sample(sample: Dictionary, surface_resolution_context: Dictionary) -> Dictionary:
	if not bool(sample.get("valid", false)):
		return {"valid": false}
	var family_weights := _surface_family_weights_for_sample(sample, surface_resolution_context)
	var special_weights := _special_surface_weights_for_sample(sample)
	return {
		"valid": true,
		"biome_key": String(sample.get("biome_key", "")).strip_edges().to_lower(),
		"topology_key": String(sample.get("topology_key", "")).strip_edges().to_lower(),
		"family_weights": family_weights,
		"special_weights": special_weights,
		"height": float(sample.get("height", 0.0)),
		"slope": float(sample.get("slope", 0.0)),
		"water_edge": float(special_weights.get(SURFACE_WATER_EDGE, 0.0)) > 0.25,
		"snow": float(special_weights.get(SURFACE_SNOW, 0.0)) > 0.25,
		"rock_weight": float(special_weights.get(SURFACE_ROCK, 0.0)),
		"dominant_family": _dominant_named_weight_key(family_weights),
	}


func _dominant_named_weight_key(weights: Dictionary) -> String:
	var best_key := ""
	var best_weight := -1.0
	for key_any in weights.keys():
		var key := String(key_any).strip_edges().to_lower()
		var weight := float(weights.get(key_any, 0.0))
		if weight > best_weight:
			best_weight = weight
			best_key = key
	return best_key


func _named_weight_delta(a: Dictionary, b: Dictionary) -> float:
	var total := 0.0
	var keys := {}
	for key_any in a.keys():
		keys[String(key_any).strip_edges().to_lower()] = true
	for key_any in b.keys():
		keys[String(key_any).strip_edges().to_lower()] = true
	for key in keys.keys():
		total += absf(float(a.get(key, 0.0)) - float(b.get(key, 0.0)))
	return total


func _adaptive_block_needs_refine(signatures: Array) -> bool:
	if signatures.size() <= 1:
		return false
	var first := signatures[0] as Dictionary
	for index in range(1, signatures.size()):
		var other := signatures[index] as Dictionary
		if bool(first.get("valid", false)) != bool(other.get("valid", false)):
			return true
		if not bool(first.get("valid", false)) or not bool(other.get("valid", false)):
			continue
		if String(first.get("dominant_family", "")) != String(other.get("dominant_family", "")):
			return true
		if String(first.get("biome_key", "")) != String(other.get("biome_key", "")):
			return true
		if String(first.get("topology_key", "")) != String(other.get("topology_key", "")):
			return true
		if bool(first.get("water_edge", false)) != bool(other.get("water_edge", false)):
			return true
		if bool(first.get("snow", false)) != bool(other.get("snow", false)):
			return true
		if _named_weight_delta(first.get("family_weights", {}) as Dictionary, other.get("family_weights", {}) as Dictionary) >= 0.35:
			return true
		if absf(float(first.get("rock_weight", 0.0)) - float(other.get("rock_weight", 0.0))) >= 0.2:
			return true
		if absf(float(first.get("slope", 0.0)) - float(other.get("slope", 0.0))) >= 6.0:
			return true
	return false


func _surface_weights_from_sample(sample: Dictionary, supported_semantics: Array = [], surface_resolution_context: Dictionary = {}) -> Dictionary:
	if not bool(sample.get("valid", false)):
		return _fold_surface_weights_to_supported({SURFACE_DIRT: 1.0}, supported_semantics)
	var floor_weights := _surface_floor_weights_for_sample(sample, supported_semantics, surface_resolution_context)
	var special_weights := _special_surface_weights_for_sample(sample)
	return _compose_control_surface_weights(floor_weights, special_weights, supported_semantics, _special_surface_semantics_for_splat(supported_semantics))


func _smooth_surface_weight_images(weight_images: Dictionary, semantics: Array, blur_radius: int) -> Dictionary:
	var out := {}
	for semantic_any in semantics:
		var semantic := String(semantic_any).strip_edges().to_lower()
		var image := weight_images.get(semantic, null) as Image
		if image == null:
			continue
		out[semantic] = _soft_blur_grayscale_image(image, blur_radius)
	return out


func _resample_surface_weight_images(weight_images: Dictionary, semantics: Array, target_size: Vector2i) -> Dictionary:
	var out := {}
	var width := maxi(target_size.x, 1)
	var height := maxi(target_size.y, 1)
	for semantic_any in semantics:
		var semantic := String(semantic_any).strip_edges().to_lower()
		var image := weight_images.get(semantic, null) as Image
		if image == null:
			continue
		var resized := Image.create(width, height, false, Image.FORMAT_RF)
		for y in range(height):
			var v := (float(y) + 0.5) / float(height)
			for x in range(width):
				var u := (float(x) + 0.5) / float(width)
				resized.set_pixel(x, y, Color(_sample_bilinear_grayscale_image(image, Vector2(u, v)), 0.0, 0.0, 1.0))
		out[semantic] = resized
	return out


func _soft_blur_grayscale_image(image: Image, blur_radius: int) -> Image:
	if image == null or image.is_empty() or blur_radius <= 0:
		return image.duplicate() if image != null else null
	var width := image.get_width()
	var height := image.get_height()
	var radius := clampi(blur_radius, 1, 64)
	var source_rows: Array = []
	source_rows.resize(height)
	for y in range(height):
		var row := PackedFloat32Array()
		row.resize(width)
		for x in range(width):
			row[x] = image.get_pixel(x, y).r
		source_rows[y] = row
	var horizontal_rows: Array = []
	horizontal_rows.resize(height)
	for y in range(height):
		var src_row: PackedFloat32Array = source_rows[y]
		var prefix := PackedFloat32Array()
		prefix.resize(width + 1)
		prefix[0] = 0.0
		for x in range(width):
			prefix[x + 1] = prefix[x] + src_row[x]
		var dst_row := PackedFloat32Array()
		dst_row.resize(width)
		for x in range(width):
			var x0 := maxi(x - radius, 0)
			var x1 := mini(x + radius, width - 1)
			var count := float(x1 - x0 + 1)
			dst_row[x] = (prefix[x1 + 1] - prefix[x0]) / count
		horizontal_rows[y] = dst_row
	var blurred := Image.create(width, height, false, Image.FORMAT_RF)
	for x in range(width):
		var prefix := PackedFloat32Array()
		prefix.resize(height + 1)
		prefix[0] = 0.0
		for y in range(height):
			var row: PackedFloat32Array = horizontal_rows[y]
			prefix[y + 1] = prefix[y] + row[x]
		for y in range(height):
			var y0 := maxi(y - radius, 0)
			var y1 := mini(y + radius, height - 1)
			var count := float(y1 - y0 + 1)
			var value := (prefix[y1 + 1] - prefix[y0]) / count
			blurred.set_pixel(x, y, Color(value, 0.0, 0.0, 1.0))
	return blurred


func _effective_weight_blur_radius() -> int:
	var blur_radius := _weight_blur_radius()
	var relax_strength := _weight_relax_strength()
	return clampi((blur_radius * 2) + int(round(float(maxi(blur_radius, 1)) * relax_strength * 2.0)), 0, 48)


func _weights_from_weight_images(weight_images: Dictionary, semantics: Array, x: int, y: int) -> Dictionary:
	var weights := {}
	for semantic_any in semantics:
		var semantic := String(semantic_any).strip_edges().to_lower()
		var image := weight_images.get(semantic, null) as Image
		if image == null:
			continue
		weights[semantic] = maxf(float(image.get_pixel(x, y).r), 0.0)
	return _normalize_surface_weights(weights)


func _weights_from_weight_images_uv(weight_images: Dictionary, semantics: Array, uv: Vector2) -> Dictionary:
	var weights := {}
	for semantic_any in semantics:
		var semantic := String(semantic_any).strip_edges().to_lower()
		var image := weight_images.get(semantic, null) as Image
		if image == null:
			continue
		weights[semantic] = maxf(float(_sample_bilinear_grayscale_image(image, uv)), 0.0)
	return _normalize_surface_weights(weights)


func _sample_surface_channel_images_uv(weight_images: Dictionary, semantics: Array, uv: Vector2) -> Dictionary:
	var weights := {}
	for semantic_any in semantics:
		var semantic := String(semantic_any).strip_edges().to_lower()
		var image := weight_images.get(semantic, null) as Image
		if image == null:
			continue
		weights[semantic] = maxf(float(_sample_bilinear_grayscale_image(image, uv)), 0.0)
	return weights


func _weights_from_pass_images_uv(
	floor_weight_images: Dictionary,
	floor_semantics: Array,
	special_weight_images: Dictionary,
	special_semantics: Array,
	uv: Vector2,
	supported_semantics: Array = []
) -> Dictionary:
	var floor_weights := _weights_from_weight_images_uv(floor_weight_images, floor_semantics, uv)
	var special_weights := _sample_surface_channel_images_uv(special_weight_images, special_semantics, uv)
	return _compose_control_surface_weights(floor_weights, special_weights, supported_semantics, special_semantics)


func _family_weights_from_pass_images_uv(
	floor_family_weight_images: Dictionary,
	floor_families: Array,
	uv: Vector2
) -> Dictionary:
	return _weights_from_weight_images_uv(floor_family_weight_images, floor_families, uv)


func _top_family_for_semantic(family_weights: Dictionary, semantic: String, surface_resolution_context: Dictionary) -> String:
	var normalized_semantic := semantic.strip_edges().to_lower()
	var best_family := ""
	var best_weight := -1.0
	for family_id_any in family_weights.keys():
		var family_id := String(family_id_any).strip_edges().to_lower()
		if family_id.is_empty():
			continue
		if _surface_semantic_for_family(family_id, surface_resolution_context) != normalized_semantic:
			continue
		var weight := float(family_weights.get(family_id_any, 0.0))
		if weight > best_weight:
			best_weight = weight
			best_family = family_id
	if best_family.is_empty():
		best_family = _default_surface_family_for_semantic(normalized_semantic, surface_resolution_context).strip_edges().to_lower()
	return best_family


func _assignment_from_weight_images(weight_images: Dictionary, semantics: Array, x: int, y: int) -> Dictionary:
	var folded := _weights_from_weight_images(weight_images, semantics, x, y)
	return _build_stable_surface_assignment(folded, {}, {})


func _assignment_from_weight_images_uv(weight_images: Dictionary, semantics: Array, uv: Vector2) -> Dictionary:
	var folded := _weights_from_weight_images_uv(weight_images, semantics, uv)
	return _build_stable_surface_assignment(folded, {}, {})


func _assignment_from_pass_images_uv(
	floor_weight_images: Dictionary,
	floor_semantics: Array,
	special_weight_images: Dictionary,
	special_semantics: Array,
	uv: Vector2,
	supported_semantics: Array = []
) -> Dictionary:
	var folded := _weights_from_pass_images_uv(
		floor_weight_images,
		floor_semantics,
		special_weight_images,
		special_semantics,
		uv,
		supported_semantics
	)
	return _build_stable_surface_assignment(folded, {}, {})


func _assignment_from_family_pass_images_uv(
	floor_family_weight_images: Dictionary,
	floor_families: Array,
	special_weight_images: Dictionary,
	special_semantics: Array,
	uv: Vector2,
	supported_semantics: Array,
	surface_resolution_context: Dictionary
) -> Dictionary:
	var family_weights := _family_weights_from_pass_images_uv(floor_family_weight_images, floor_families, uv)
	var floor_weights := _fold_surface_weights_to_supported(
		_surface_semantic_weights_from_family_weights(family_weights, surface_resolution_context),
		supported_semantics
	)
	var special_weights := _sample_surface_channel_images_uv(special_weight_images, special_semantics, uv)
	var folded := _compose_control_surface_weights(floor_weights, special_weights, supported_semantics, special_semantics)
	return _build_stable_surface_assignment(folded, family_weights, surface_resolution_context)


func _assignment_from_semantic_and_family_images_uv(
	semantic_weight_images: Dictionary,
	semantics: Array,
	floor_family_weight_images: Dictionary,
	floor_families: Array,
	uv: Vector2,
	surface_resolution_context: Dictionary
) -> Dictionary:
	var folded := _weights_from_weight_images_uv(semantic_weight_images, semantics, uv)
	var family_weights := _family_weights_from_pass_images_uv(floor_family_weight_images, floor_families, uv)
	return _build_stable_surface_assignment(folded, family_weights, surface_resolution_context)


func _variant_request_tags_for_sample(sample: Dictionary, semantic: String, family_id: String, surface_resolution_context: Dictionary) -> Array:
	var tags := {}
	var normalized_semantic := semantic.strip_edges().to_lower()
	if not normalized_semantic.is_empty():
		tags[normalized_semantic] = true
	var normalized_family := family_id.strip_edges().to_lower()
	if not normalized_family.is_empty():
		tags[normalized_family] = true
	var biome_key := String(sample.get("biome_key", "")).strip_edges().to_lower()
	if not biome_key.is_empty():
		tags[biome_key] = true
	var topology_key := String(sample.get("topology_key", "")).strip_edges().to_lower()
	if not topology_key.is_empty() and topology_key != "none":
		tags[topology_key] = true
	var biome_metadata := (surface_resolution_context.get("biome_metadata", {}) as Dictionary).get(biome_key, {})
	if biome_metadata is Dictionary:
		var biome_row := biome_metadata as Dictionary
		var temperature_band := String(biome_row.get("temperature_band", "")).strip_edges().to_lower()
		if not temperature_band.is_empty():
			tags[temperature_band] = true
		var logical_family := String(biome_row.get("logical_family", "")).strip_edges().to_lower()
		if not logical_family.is_empty():
			tags[logical_family] = true
		for tag_any in _json_array_values(biome_row.get("tags_json", "[]")):
			var biome_tag := String(tag_any).strip_edges().to_lower()
			if not biome_tag.is_empty():
				tags[biome_tag] = true
	var family_metadata := (surface_resolution_context.get("family_metadata", {}) as Dictionary).get(normalized_family, {})
	if family_metadata is Dictionary:
		var family_row := family_metadata as Dictionary
		var family_shader_family := String(family_row.get("shader_family", "")).strip_edges().to_lower()
		if not family_shader_family.is_empty():
			tags[family_shader_family] = true
		var family_temperature_band := String(family_row.get("temperature_band", "")).strip_edges().to_lower()
		if not family_temperature_band.is_empty():
			tags[family_temperature_band] = true
		var family_logical_family := String(family_row.get("logical_family", "")).strip_edges().to_lower()
		if not family_logical_family.is_empty():
			tags[family_logical_family] = true
	if _is_water_edge_sample(sample) or normalized_semantic == SURFACE_WATER_EDGE:
		tags["shore"] = true
		tags["water_edge"] = true
	var slope := float(sample.get("slope", 0.0))
	if slope >= 55.0:
		tags["steep"] = true
	elif slope >= 20.0:
		tags["medium_slope"] = true
	else:
		tags["flat"] = true
	var environment_scalars := sample.get("environment_scalars", {}) as Dictionary
	var temperature_bias := float(environment_scalars.get("temperature_bias", 0.0))
	if temperature_bias >= 0.15:
		tags["warm_bias"] = true
	elif temperature_bias <= -0.15:
		tags["cold_bias"] = true
	var humidity_bias := float(environment_scalars.get("humidity_bias", 0.0))
	if humidity_bias >= 0.15:
		tags["humid_bias"] = true
	elif humidity_bias <= -0.15:
		tags["dry_bias"] = true
	var density_tag := _density_variant_tag_for_sample(sample, normalized_semantic, normalized_family)
	if not density_tag.is_empty():
		tags[density_tag] = true
	if normalized_semantic == SURFACE_DIRT or normalized_family.contains("dirt"):
		tags["path"] = true
	return tags.keys()


func _density_variant_tag_for_sample(sample: Dictionary, semantic: String, family_id: String) -> String:
	var normalized_semantic := semantic.strip_edges().to_lower()
	var normalized_family := family_id.strip_edges().to_lower()
	var biome_key := String(sample.get("biome_key", "")).strip_edges().to_lower()
	var topology_key := String(sample.get("topology_key", "")).strip_edges().to_lower()
	var environment_scalars := sample.get("environment_scalars", {}) as Dictionary
	var temperature_bias := float(environment_scalars.get("temperature_bias", 0.0))
	var humidity_bias := float(environment_scalars.get("humidity_bias", 0.0))
	var slope := float(sample.get("slope", 0.0))
	var height := float(sample.get("height", 0.0))
	var shoreline := _water_edge_height_meters()
	var snow_line := _snow_line_meters()
	if normalized_semantic == SURFACE_DIRT or normalized_family.contains("dirt"):
		return "sparse"
	if topology_key == "sterile" or topology_key == "clearing":
		return "barren"
	if normalized_semantic == SURFACE_GRASS or normalized_family.contains("grass"):
		if topology_key == "plant_cluster":
			return "dense"
		match biome_key:
			"sparse_forest":
				return "sparse"
			"dense_forest", "jungle":
				return "dense"
			"grassland":
				return "barren"
			"wetland":
				if height <= shoreline + 0.5:
					return "dense"
				return "dense" if slope >= 16.0 or humidity_bias >= 0.05 else "sparse"
			"tundra":
				return "dense" if height >= snow_line + 8.0 else ("sparse" if temperature_bias <= -0.15 else "barren")
		return "sparse"
	if normalized_semantic == SURFACE_SAND or normalized_family.contains("sand"):
		if biome_key == "ashen_sands":
			return "dense"
		if temperature_bias >= 0.15:
			return "dense"
		if biome_key == "desert" and temperature_bias >= 0.0:
			return "dense"
		if biome_key == "desert":
			return "sparse"
		return "barren"
	if normalized_semantic == SURFACE_SNOW or normalized_family.contains("snow"):
		if biome_key == "snowfield" or height >= snow_line + 8.0:
			return "dense"
		if biome_key == "tundra" or height >= snow_line:
			return "sparse"
		return "barren"
	if normalized_semantic == SURFACE_ROCK or normalized_family.contains("rock"):
		if topology_key == "rock_cluster" or topology_key == "cliff_force":
			return "dense"
		if slope >= 55.0:
			return "dense"
		if slope >= 20.0:
			return "sparse"
		return "barren"
	if normalized_family.contains("wetland"):
		if height <= shoreline:
			return "dense"
		if slope >= 28.0:
			return "dense"
		if slope >= 12.0 or height <= shoreline + 2.0:
			return "sparse"
		return "barren"
	return ""


func _density_tag_for_slot_index(slot_index: int) -> String:
	match posmod(slot_index, 3):
		0:
			return "barren"
		1:
			return "sparse"
		2:
			return "dense"
		_:
			return ""


func _density_band_multiplier(density_tag: String) -> float:
	match density_tag.strip_edges().to_lower():
		"barren":
			return 0.25
		"sparse":
			return 0.66
		"dense":
			return 1.0
		_:
			return 0.5


func _terrain_material_meaning_at(scene_path: String, terrain_path: String, terrain_node: Node3D, world_position: Vector3) -> Dictionary:
	var data := terrain_node.get("data") as Object
	if data == null:
		return {}
	var slot_map := _semantic_slot_map(scene_path, terrain_path, terrain_node)
	var ids := _terrain_texture_ids_at(data, world_position)
	var base_slot := int(ids.get("base", -1))
	var overlay_slot := int(ids.get("overlay", -1))
	var dominant_slot := int(ids.get("dominant", -1))
	var blend := clampf(float(ids.get("blend", 0.0)), 0.0, 1.0)
	var base_semantic := String(slot_map.get(base_slot, "")).strip_edges().to_lower()
	var overlay_semantic := String(slot_map.get(overlay_slot, "")).strip_edges().to_lower()
	var dominant_semantic := String(slot_map.get(dominant_slot, "")).strip_edges().to_lower()
	var base_weight := 1.0
	var overlay_weight := 0.0
	if overlay_slot >= 0:
		base_weight = 1.0 - blend
		overlay_weight = blend
	var semantic_weights := {}
	if not base_semantic.is_empty():
		semantic_weights[base_semantic] = float(semantic_weights.get(base_semantic, 0.0)) + base_weight
	if not overlay_semantic.is_empty():
		semantic_weights[overlay_semantic] = float(semantic_weights.get(overlay_semantic, 0.0)) + overlay_weight
	return {
		"base_slot": base_slot,
		"overlay_slot": overlay_slot,
		"dominant_slot": dominant_slot,
		"blend": blend,
		"base_semantic": base_semantic,
		"overlay_semantic": overlay_semantic,
		"dominant_semantic": dominant_semantic,
		"base_density": _density_tag_for_slot_index(base_slot),
		"overlay_density": _density_tag_for_slot_index(overlay_slot),
		"dominant_density": _density_tag_for_slot_index(dominant_slot if dominant_slot >= 0 else base_slot),
		"semantic_weights": semantic_weights,
		"wetland": float(semantic_weights.get(SURFACE_WATER_EDGE, 0.0)) > 0.25,
		"rock": float(semantic_weights.get(SURFACE_ROCK, 0.0)) > 0.25,
		"snow": float(semantic_weights.get(SURFACE_SNOW, 0.0)) > 0.25,
	}


func _runtime_grass_density_multiplier(material_meaning: Dictionary) -> float:
	if material_meaning.is_empty():
		return 0.0
	if bool(material_meaning.get("wetland", false)) or bool(material_meaning.get("rock", false)) or bool(material_meaning.get("snow", false)):
		return 0.0
	var semantic_weights := material_meaning.get("semantic_weights", {}) as Dictionary
	var grass_weight := clampf(float(semantic_weights.get(SURFACE_GRASS, 0.0)), 0.0, 1.0)
	var dirt_weight := clampf(float(semantic_weights.get(SURFACE_DIRT, 0.0)), 0.0, 1.0)
	var sand_weight := clampf(float(semantic_weights.get(SURFACE_SAND, 0.0)), 0.0, 1.0)
	var substrate_weight := maxf(grass_weight, maxf(dirt_weight * 0.2, sand_weight * 0.1))
	if substrate_weight <= 0.001:
		return 0.0
	var density_multiplier := _density_band_multiplier(String(material_meaning.get("dominant_density", "")))
	return substrate_weight * density_multiplier


func _sample_variant_context_signature(sample: Dictionary) -> String:
	var biome_key := String(sample.get("biome_key", "")).strip_edges().to_lower()
	var topology_key := String(sample.get("topology_key", "")).strip_edges().to_lower()
	var slope := float(sample.get("slope", 0.0))
	var slope_class := "flat"
	if slope >= 55.0:
		slope_class = "steep"
	elif slope >= 20.0:
		slope_class = "medium_slope"
	var shore_state := "shore" if _is_water_edge_sample(sample) else "land"
	var environment_scalars := sample.get("environment_scalars", {}) as Dictionary
	var temperature_bias := "neutral_temp"
	var temperature_value := float(environment_scalars.get("temperature_bias", 0.0))
	if temperature_value >= 0.15:
		temperature_bias = "warm_bias"
	elif temperature_value <= -0.15:
		temperature_bias = "cold_bias"
	var humidity_bias := "neutral_humidity"
	var humidity_value := float(environment_scalars.get("humidity_bias", 0.0))
	if humidity_value >= 0.15:
		humidity_bias = "humid_bias"
	elif humidity_value <= -0.15:
		humidity_bias = "dry_bias"
	return "%s|%s|%s|%s|%s|%s" % [
		biome_key,
		topology_key,
		slope_class,
		shore_state,
		temperature_bias,
		humidity_bias,
	]


func _empty_splat_counts() -> Dictionary:
	return {
		SURFACE_GRASS: 0,
		SURFACE_DIRT: 0,
		SURFACE_ROCK: 0,
		SURFACE_SAND: 0,
		SURFACE_SNOW: 0,
		SURFACE_WATER_EDGE: 0,
		"miss": 0,
	}


func _splat_count_total(counts: Dictionary) -> int:
	return int(counts.get(SURFACE_GRASS, 0)) + int(counts.get(SURFACE_DIRT, 0)) + int(counts.get(SURFACE_ROCK, 0)) + int(counts.get(SURFACE_SAND, 0)) + int(counts.get(SURFACE_SNOW, 0)) + int(counts.get(SURFACE_WATER_EDGE, 0))


func _accumulate_splat_preview_counts_for_rect(
	scene_path: String,
	terrain_path: String,
	terrain_node: Node3D,
	scope: Dictionary,
	rect: Rect2,
	preview_stride: int,
	supported_semantics: Array,
	counts: Dictionary,
	surface_resolution_context: Dictionary = {}
) -> void:
	var raster_size := _terrain_control_raster_size_for_rect(terrain_node, rect)
	for y in range(0, raster_size.y, preview_stride):
		for x in range(0, raster_size.x, preview_stride):
			var world_position := _procgen_raster_world_position(rect, raster_size, x, y)
			var sample := _terrain_sample_metrics(scene_path, terrain_path, terrain_node, scope, world_position)
			if not bool(sample.get("valid", false)):
				counts["miss"] = int(counts.get("miss", 0)) + 1
				continue
			var assignment := _splat_assignment_for_sample(sample, supported_semantics, surface_resolution_context)
			var surface := String(assignment.get("dominant", SURFACE_DIRT))
			counts[surface] = int(counts.get(surface, 0)) + 1


func _increment_named_count(counts: Dictionary, key: String, amount: int = 1) -> void:
	var normalized := key.strip_edges()
	if normalized.is_empty() or amount == 0:
		return
	counts[normalized] = int(counts.get(normalized, 0)) + amount


func _format_top_named_counts(counts: Dictionary, limit: int = 6) -> String:
	if counts.is_empty():
		return ""
	var rows: Array = []
	for key_any in counts.keys():
		var key := String(key_any).strip_edges()
		if key.is_empty():
			continue
		rows.append({
			"key": key,
			"count": int(counts.get(key_any, 0)),
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var count_a := int(a.get("count", 0))
		var count_b := int(b.get("count", 0))
		if count_a != count_b:
			return count_a > count_b
		return String(a.get("key", "")) < String(b.get("key", ""))
	)
	var labels := PackedStringArray()
	for index in range(mini(limit, rows.size())):
		var row := rows[index] as Dictionary
		labels.append("%s=%d" % [String(row.get("key", "")), int(row.get("count", 0))])
	return ", ".join(labels)


func _format_splat_preview_text(scope: Dictionary, counts: Dictionary, preview_stride: int, progress_note: String = "", family_counts: Dictionary = {}, biome_counts: Dictionary = {}) -> String:
	var total := _splat_count_total(counts)
	var lines := PackedStringArray()
	lines.append("Preview policy: Terrain data is not mutated by preview. Coarse floor families are compiled first, smoothed before top-two extraction, then resolved into base / overlay / blend. Rock, snow, and shoreline local nuance belong to Terrain3D overlays and derived masks.")
	lines.append("Scope: %s" % String(scope.get("summary", "selected regions")))
	if not progress_note.is_empty():
		lines.append(progress_note)
	lines.append("Raster samples: %d valid, %d missed | preview stride %dx" % [total, int(counts.get("miss", 0)), preview_stride])
	lines.append("grass: %d | dirt: %d | sand: %d | rock: %d" % [
		int(counts.get(SURFACE_GRASS, 0)),
		int(counts.get(SURFACE_DIRT, 0)),
		int(counts.get(SURFACE_SAND, 0)),
		int(counts.get(SURFACE_ROCK, 0)),
	])
	var family_summary := _format_top_named_counts(family_counts, 8)
	if not family_summary.is_empty():
		lines.append("Dominant families: %s" % family_summary)
	var biome_summary := _format_top_named_counts(biome_counts, 8)
	if not biome_summary.is_empty():
		lines.append("Dominant biome keys: %s" % biome_summary)
	var active_family_count := 0
	for family_any in family_counts.keys():
		if int(family_counts.get(family_any, 0)) > 0:
			active_family_count += 1
	var active_biome_count := 0
	for biome_any in biome_counts.keys():
		if int(biome_counts.get(biome_any, 0)) > 0:
			active_biome_count += 1
	if active_biome_count > active_family_count and active_family_count > 0:
		lines.append("Biome collapse: %d biome key(s) currently resolve into %d dominant Terrain3D family/families for splat." % [active_biome_count, active_family_count])
	lines.append("Biome field edges are decoded as weighted palette blends. One coarse raster is compiled for Terrain3D output; shader overlays and derived masks handle shoreline, snow, and optional rock detail more cheaply than saved fine splat.")
	return "\n".join(lines)


func _format_named_weights(weights: Dictionary, limit: int = 8) -> String:
	if weights.is_empty():
		return "(none)"
	var rows: Array = []
	for key_any in weights.keys():
		var key := String(key_any).strip_edges()
		var weight := maxf(float(weights.get(key_any, 0.0)), 0.0)
		if key.is_empty() or weight <= 0.0001:
			continue
		rows.append({"key": key, "weight": weight})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_weight := float(a.get("weight", 0.0))
		var b_weight := float(b.get("weight", 0.0))
		if absf(a_weight - b_weight) > 0.0001:
			return a_weight > b_weight
		return String(a.get("key", "")) < String(b.get("key", ""))
	)
	var labels := PackedStringArray()
	for index in range(mini(limit, rows.size())):
		var row := rows[index] as Dictionary
		labels.append("%s=%.2f" % [String(row.get("key", "")), float(row.get("weight", 0.0))])
	return ", ".join(labels) if not labels.is_empty() else "(none)"


func _format_tag_list(tags: Array) -> String:
	if tags.is_empty():
		return "(none)"
	var out := PackedStringArray()
	for tag_any in tags:
		var tag := String(tag_any).strip_edges()
		if not tag.is_empty():
			out.append(tag)
	out.sort()
	return ", ".join(out) if not out.is_empty() else "(none)"


func _build_surface_resolver_probe_text(
	label: String,
	scope: Dictionary,
	requested_position: Vector3,
	sample: Dictionary,
	family_weights: Dictionary,
	floor_weights: Dictionary,
	special_weights: Dictionary,
	final_weights: Dictionary,
	base_semantic: String,
	overlay_semantic: String,
	base_family: String,
	overlay_family: String,
	blend: float,
	base_request_tags: Array,
	overlay_request_tags: Array,
	base_choice: Dictionary,
	overlay_choice: Dictionary
) -> String:
	var sampled_position := sample.get("position", requested_position) as Vector3
	var lines := PackedStringArray()
	lines.append("Probe: %s | Scope: %s" % [label, String(scope.get("summary", "selected regions"))])
	lines.append("Requested XZ: %.2f, %.2f | Sampled XYZ: %.2f, %.2f, %.2f" % [
		requested_position.x,
		requested_position.z,
		sampled_position.x,
		sampled_position.y,
		sampled_position.z,
	])
	lines.append("Terrain semantic: %s | Height: %.2f m | Slope: %.2f deg | Water edge: %s" % [
		String(sample.get("terrain_semantic", "")),
		float(sample.get("height", 0.0)),
		float(sample.get("slope", 0.0)),
		"yes" if _is_water_edge_sample(sample) else "no",
	])
	lines.append("Biome: %s | Topology: %s" % [String(sample.get("biome_key", "")), String(sample.get("topology_key", ""))])
	lines.append("Environment scalars: %s" % JSON.stringify(sample.get("environment_scalars", {})))
	lines.append("Biome weights: %s" % _format_named_weights(sample.get("biome_weights", {}) as Dictionary))
	lines.append("Topology weights: %s" % _format_named_weights(sample.get("topology_weights", {}) as Dictionary))
	lines.append("Family weights: %s" % _format_named_weights(family_weights))
	lines.append("Floor semantic weights: %s" % _format_named_weights(floor_weights))
	lines.append("Special weights: %s" % _format_named_weights(special_weights))
	lines.append("Final semantic weights: %s" % _format_named_weights(final_weights))
	lines.append("Base -> semantic `%s`, family `%s`, slot %d, variant `%s`, fallback `%s`" % [
		base_semantic,
		base_family,
		int(base_choice.get("slot_index", -1)),
		String(base_choice.get("terrain3d_surface_variant_id", "")),
		String(base_choice.get("fallback_kind", "")),
	])
	lines.append("Base tags: %s" % _format_tag_list(base_request_tags))
	lines.append("Base matched tags: %s" % _format_tag_list(base_choice.get("matched_tags", []) as Array))
	lines.append("Overlay -> semantic `%s`, family `%s`, slot %d, variant `%s`, fallback `%s`, blend %.2f" % [
		overlay_semantic,
		overlay_family,
		int(overlay_choice.get("slot_index", -1)),
		String(overlay_choice.get("terrain3d_surface_variant_id", "")),
		String(overlay_choice.get("fallback_kind", "")),
		blend,
	])
	lines.append("Overlay tags: %s" % _format_tag_list(overlay_request_tags))
	lines.append("Overlay matched tags: %s" % _format_tag_list(overlay_choice.get("matched_tags", []) as Array))
	return "\n".join(lines)


func _active_procgen_raster_size(terrain_node: Node3D = null, scope: Dictionary = {}) -> Vector2i:
	var floor_raster := _floor_procgen_raster_size(terrain_node, scope)
	var special_raster := _special_procgen_raster_size(terrain_node, scope)
	return _splat_control_raster_size(terrain_node, scope, floor_raster, special_raster)


func _floor_procgen_raster_size(terrain_node: Node3D = null, scope: Dictionary = {}) -> Vector2i:
	var field_raster := _active_field_image_size()
	var control_raster := _terrain_control_raster_size(terrain_node, scope)
	if control_raster.x <= 0 or control_raster.y <= 0:
		return field_raster
	if field_raster.x <= 0 or field_raster.y <= 0:
		return Vector2i(
			maxi(int(ceil(float(control_raster.x) * SPLAT_FLOOR_SOURCE_SCALE)), 1),
			maxi(int(ceil(float(control_raster.y) * SPLAT_FLOOR_SOURCE_SCALE)), 1)
		)
	var scaled_control := Vector2i(
		maxi(int(ceil(float(control_raster.x) * SPLAT_FLOOR_SOURCE_SCALE)), 1),
		maxi(int(ceil(float(control_raster.y) * SPLAT_FLOOR_SOURCE_SCALE)), 1)
	)
	return Vector2i(mini(scaled_control.x, field_raster.x), mini(scaled_control.y, field_raster.y))


func _special_procgen_raster_size(terrain_node: Node3D = null, scope: Dictionary = {}) -> Vector2i:
	var field_raster := _active_field_image_size()
	var control_raster := _terrain_control_raster_size(terrain_node, scope)
	if control_raster.x <= 0 or control_raster.y <= 0:
		return field_raster
	if field_raster.x <= 0 or field_raster.y <= 0:
		return Vector2i(
			maxi(int(ceil(float(control_raster.x) * SPLAT_SPECIAL_SOURCE_SCALE)), 1),
			maxi(int(ceil(float(control_raster.y) * SPLAT_SPECIAL_SOURCE_SCALE)), 1)
		)
	var scaled_control := Vector2i(
		maxi(int(ceil(float(control_raster.x) * SPLAT_SPECIAL_SOURCE_SCALE)), 1),
		maxi(int(ceil(float(control_raster.y) * SPLAT_SPECIAL_SOURCE_SCALE)), 1)
	)
	return Vector2i(mini(scaled_control.x, field_raster.x), mini(scaled_control.y, field_raster.y))


func _active_field_image_size() -> Vector2i:
	var biome_image := _current_field_image(TerrainProcgenFieldServiceScript.BIOME_FIELD)
	var topology_image := _current_field_image(TerrainProcgenFieldServiceScript.TOPOLOGY_FIELD)
	var width := 0
	var height := 0
	if biome_image != null and not biome_image.is_empty():
		width = maxi(width, biome_image.get_width())
		height = maxi(height, biome_image.get_height())
	if topology_image != null and not topology_image.is_empty():
		width = maxi(width, topology_image.get_width())
		height = maxi(height, topology_image.get_height())
	if width <= 0 or height <= 0:
		var fallback := _recommended_field_image_size()
		width = maxi(width, fallback.x)
		height = maxi(height, fallback.y)
	return Vector2i(maxi(width, 1), maxi(height, 1))


func _terrain_control_raster_size(terrain_node: Node3D, scope: Dictionary) -> Vector2i:
	if terrain_node == null or scope.is_empty():
		return Vector2i.ZERO
	var field_rect := scope.get("field_rect", Rect2()) as Rect2
	return _terrain_control_raster_size_for_rect(terrain_node, field_rect)


func _splat_control_raster_size(
	terrain_node: Node3D,
	scope: Dictionary,
	floor_raster_size: Vector2i = Vector2i.ZERO,
	special_raster_size: Vector2i = Vector2i.ZERO
) -> Vector2i:
	var control_raster := _terrain_control_raster_size(terrain_node, scope)
	# Terrain3D control writes must target the real control grid, not the coarser
	# authored field/source raster. Floor/special/source rasters may stay coarse
	# for compilation, but the final base/overlay/blend assignment must resolve on
	# the full Terrain3D control lattice or visible sparse stamp patterns appear.
	return control_raster


func _procgen_raster_uv(raster_size: Vector2i, x: int, y: int, align_to_vertices: bool = true) -> Vector2:
	if align_to_vertices:
		var u := 0.5
		var v := 0.5
		if raster_size.x > 1:
			u = float(x) / float(raster_size.x - 1)
		if raster_size.y > 1:
			v = float(y) / float(raster_size.y - 1)
		return Vector2(clampf(u, 0.0, 1.0), clampf(v, 0.0, 1.0))
	return Vector2(
		(float(x) + 0.5) / float(maxi(raster_size.x, 1)),
		(float(y) + 0.5) / float(maxi(raster_size.y, 1))
	)


func _terrain_control_raster_size_for_rect(terrain_node: Node3D, field_rect: Rect2) -> Vector2i:
	if terrain_node == null:
		return Vector2i.ZERO
	if absf(field_rect.size.x) <= 0.0001 or absf(field_rect.size.y) <= 0.0001:
		return Vector2i.ZERO
	var vertex_spacing := _terrain_vertex_spacing(terrain_node)
	if vertex_spacing <= 0.0001:
		return Vector2i.ZERO
	# Terrain3D control writes land on grid points across the full region span, so
	# the endpoint sample count is inclusive rather than a pure interval count.
	var width := maxi(int(ceil(absf(field_rect.size.x) / vertex_spacing)) + 1, 1)
	var height := maxi(int(ceil(absf(field_rect.size.y) / vertex_spacing)) + 1, 1)
	return Vector2i(width, height)


func _procgen_raster_world_position(rect: Rect2, raster_size: Vector2i, x: int, y: int) -> Vector3:
	if absf(rect.size.x) <= 0.0001 or absf(rect.size.y) <= 0.0001:
		return Vector3.ZERO
	var uv := _procgen_raster_uv(raster_size, x, y, true)
	return Vector3(
		rect.position.x + rect.size.x * uv.x,
		0.0,
		rect.position.y + rect.size.y * uv.y
	)


func _world_rect_uv(rect: Rect2, world_position: Vector3) -> Vector2:
	if absf(rect.size.x) <= 0.0001 or absf(rect.size.y) <= 0.0001:
		return Vector2.ZERO
	return Vector2(
		clampf((world_position.x - rect.position.x) / rect.size.x, 0.0, 1.0),
		clampf((world_position.z - rect.position.y) / rect.size.y, 0.0, 1.0)
	)


func _sample_bilinear_grayscale_image(image: Image, uv: Vector2) -> float:
	if image == null or image.is_empty():
		return 0.0
	var width := maxi(image.get_width(), 1)
	var height := maxi(image.get_height(), 1)
	var fx := clampf(uv.x, 0.0, 1.0) * float(maxi(width - 1, 0))
	var fy := clampf(uv.y, 0.0, 1.0) * float(maxi(height - 1, 0))
	var x0 := clampi(int(floor(fx)), 0, maxi(width - 1, 0))
	var y0 := clampi(int(floor(fy)), 0, maxi(height - 1, 0))
	var x1 := clampi(x0 + 1, 0, maxi(width - 1, 0))
	var y1 := clampi(y0 + 1, 0, maxi(height - 1, 0))
	var tx := fx - float(x0)
	var ty := fy - float(y0)
	var c00 := image.get_pixel(x0, y0).r
	var c10 := image.get_pixel(x1, y0).r
	var c01 := image.get_pixel(x0, y1).r
	var c11 := image.get_pixel(x1, y1).r
	var top := lerpf(c00, c10, tx)
	var bottom := lerpf(c01, c11, tx)
	return lerpf(top, bottom, ty)


func _splat_assignment_for_sample(sample: Dictionary, supported_semantics: Array = [], surface_resolution_context: Dictionary = {}) -> Dictionary:
	var folded := _surface_weights_from_sample(sample, supported_semantics, surface_resolution_context)
	return _build_stable_surface_assignment(folded, _surface_family_weights_for_sample(sample, surface_resolution_context), surface_resolution_context)


func _surface_floor_weights_for_sample(sample: Dictionary, supported_semantics: Array = [], surface_resolution_context: Dictionary = {}) -> Dictionary:
	var family_weights := _surface_family_weights_for_sample(sample, surface_resolution_context)
	var weights := _surface_semantic_weights_from_family_weights(family_weights, surface_resolution_context)
	for semantic in [SURFACE_GRASS, SURFACE_DIRT, SURFACE_SAND]:
		if not weights.has(semantic):
			weights[semantic] = 0.0
	var topology_weights := sample.get("topology_weights", {}) as Dictionary
	var sterile_weight := float(topology_weights.get("sterile", 0.0))
	var clearing_weight := float(topology_weights.get("clearing", 0.0))
	if sterile_weight > 0.0:
		weights[SURFACE_DIRT] += sterile_weight
		weights[SURFACE_GRASS] *= maxf(0.0, 1.0 - sterile_weight)
		weights[SURFACE_SNOW] *= maxf(0.0, 1.0 - sterile_weight * 0.5)
	if clearing_weight > 0.0:
		weights[SURFACE_DIRT] += clearing_weight * 0.75
		weights[SURFACE_GRASS] *= maxf(0.0, 1.0 - clearing_weight * 0.65)
	return _fold_surface_weights_to_supported(weights, supported_semantics)


func _surface_family_weights_for_sample(sample: Dictionary, surface_resolution_context: Dictionary = {}) -> Dictionary:
	var family_weights := {}
	var biome_weights := sample.get("biome_weights", {}) as Dictionary
	for biome_key_any in biome_weights.keys():
		var biome_key := String(biome_key_any).strip_edges().to_lower()
		var biome_weight := maxf(0.0, float(biome_weights.get(biome_key_any, 0.0)))
		if biome_weight <= 0.0:
			continue
		var family_id := _base_surface_family_for_biome_key(biome_key, surface_resolution_context)
		if family_id.is_empty():
			continue
		family_weights[family_id] = float(family_weights.get(family_id, 0.0)) + biome_weight
	return _redistribute_surface_family_weights(family_weights, surface_resolution_context)


func _surface_semantic_weights_from_family_weights(family_weights: Dictionary, surface_resolution_context: Dictionary = {}) -> Dictionary:
	var weights := {}
	for family_id_any in family_weights.keys():
		var family_id := String(family_id_any).strip_edges()
		if family_id.is_empty():
			continue
		var semantic := _surface_semantic_for_family(family_id, surface_resolution_context)
		if semantic.is_empty():
			continue
		weights[semantic] = float(weights.get(semantic, 0.0)) + float(family_weights.get(family_id_any, 0.0))
	return weights


func _redistribute_surface_family_weights(family_weights: Dictionary, surface_resolution_context: Dictionary = {}) -> Dictionary:
	if family_weights.is_empty() or surface_resolution_context.is_empty():
		return family_weights
	var semantic_totals := {}
	for family_id_any in family_weights.keys():
		var family_id := String(family_id_any).strip_edges()
		if family_id.is_empty():
			continue
		var semantic := _surface_semantic_for_family(family_id, surface_resolution_context)
		if semantic.is_empty():
			continue
		semantic_totals[semantic] = float(semantic_totals.get(semantic, 0.0)) + float(family_weights.get(family_id_any, 0.0))
	var semantic_candidates := surface_resolution_context.get("semantic_family_candidates", {}) as Dictionary
	if semantic_candidates.is_empty():
		return family_weights
	var redistributed := family_weights.duplicate()
	for semantic_any in semantic_candidates.keys():
		var semantic := String(semantic_any).strip_edges().to_lower()
		var semantic_total := float(semantic_totals.get(semantic, 0.0))
		if semantic_total <= 0.0001:
			continue
		var candidates := semantic_candidates.get(semantic_any, []) as Array
		if candidates.is_empty():
			continue
		var candidate_weights := {}
		var candidate_total := 0.0
		for candidate_any in candidates:
			if not (candidate_any is Dictionary):
				continue
			var candidate := candidate_any as Dictionary
			var family_id := String(candidate.get("family_id", "")).strip_edges()
			if family_id.is_empty():
				continue
			var weight := maxf(0.0, float(candidate.get("weight", 0.0)))
			if weight <= 0.0:
				continue
			candidate_weights[family_id] = float(candidate_weights.get(family_id, 0.0)) + weight
			candidate_total += weight
		if candidate_total <= 0.0001:
			continue
		for family_id_any in redistributed.keys().duplicate():
			var family_id := String(family_id_any).strip_edges()
			if family_id.is_empty():
				continue
			if _surface_semantic_for_family(family_id, surface_resolution_context) == semantic:
				redistributed.erase(family_id_any)
		for family_id_any in candidate_weights.keys():
			var family_id := String(family_id_any).strip_edges()
			var scaled_weight := semantic_total * float(candidate_weights.get(family_id_any, 0.0)) / candidate_total
			redistributed[family_id] = scaled_weight
	return redistributed


func _special_surface_weights_for_sample(sample: Dictionary, supported_semantics: Array = []) -> Dictionary:
	if not bool(sample.get("valid", false)):
		return {}
	var topology_weights := sample.get("topology_weights", {}) as Dictionary
	return _fold_surface_channels_to_supported({
		SURFACE_WATER_EDGE: _water_edge_weight_for_sample(sample),
		SURFACE_SNOW: _surface_snow_weight_for_sample(sample),
		SURFACE_ROCK: _surface_rock_weight_for_sample(sample, topology_weights),
	}, supported_semantics)


func _water_edge_weight_for_sample(sample: Dictionary) -> float:
	if not _water_edge_enabled():
		return 0.0
	var biome_weights := sample.get("biome_weights", {}) as Dictionary
	var wetland_weight := clampf(float(biome_weights.get("wetland", 0.0)), 0.0, 1.0)
	if wetland_weight > 0.0001:
		return wetland_weight
	var biome_key := String(sample.get("biome_key", "")).strip_edges().to_lower()
	if biome_key == "wetland":
		return 1.0
	var height := float(sample.get("height", 0.0))
	var shoreline := _water_edge_height_meters()
	var band := maxf(SPLAT_SHORELINE_BORDER_BAND_METERS, 0.001)
	if height <= shoreline:
		return 1.0
	if height >= shoreline + band:
		return 0.0
	return clampf(1.0 - ((height - shoreline) / band), 0.0, 1.0)


func _surface_snow_weight_for_sample(sample: Dictionary) -> float:
	if not _snow_enabled():
		return 0.0
	var biome_weights := sample.get("biome_weights", {}) as Dictionary
	var snowfield_weight := clampf(float(biome_weights.get("snowfield", 0.0)), 0.0, 1.0)
	if snowfield_weight > 0.0001:
		return snowfield_weight
	var tundra_weight := clampf(float(biome_weights.get("tundra", 0.0)), 0.0, 1.0)
	if tundra_weight > 0.0001:
		return tundra_weight * 0.5
	var height := float(sample.get("height", 0.0))
	var snow_line := _snow_line_meters()
	var band := maxf(SPLAT_SNOW_BORDER_BAND_METERS, 0.001)
	if height >= snow_line + SPLAT_SNOW_BORDER_BAND_METERS:
		return 1.0
	if height <= snow_line - band:
		return 0.0
	return clampf((height - (snow_line - band)) / (band * 2.0), 0.0, 1.0)


func _surface_rock_weight_for_sample(sample: Dictionary, topology_weights: Dictionary) -> float:
	var rock_weight := _cliff_candidate_weight_for_sample(sample, topology_weights)
	if _is_water_edge_sample(sample):
		rock_weight = minf(rock_weight, _underwater_rock_mix())
	return clampf(rock_weight, 0.0, 1.0)


func _cliff_candidate_weight_for_sample(sample: Dictionary, topology_weights: Dictionary) -> float:
	var slope := float(sample.get("slope", 0.0))
	var rock_min := _rock_slope_min_spin.value if _rock_slope_min_spin != null else 52.0
	var rock_shoulder := _rock_shoulder_spin.value if _rock_shoulder_spin != null else 8.0
	var shoulder_start := maxf(0.0, rock_min - rock_shoulder)
	var rock_weight := 0.0
	if slope >= rock_min:
		rock_weight = 1.0
	elif slope >= shoulder_start and rock_shoulder > 0.0001:
		rock_weight = clampf((slope - shoulder_start) / rock_shoulder, 0.0, 1.0)
	rock_weight = maxf(rock_weight, float(topology_weights.get("rock_cluster", 0.0)))
	rock_weight = maxf(rock_weight, float(topology_weights.get("cliff_force", 0.0)))
	rock_weight *= maxf(0.0, 1.0 - float(topology_weights.get("cliff_block", 0.0)))
	return clampf(rock_weight, 0.0, 1.0)


func _is_water_edge_sample(sample: Dictionary) -> bool:
	if not _water_edge_enabled():
		return false
	var height := float(sample.get("height", 0.0))
	return height <= _water_edge_height_meters()


func _surface_order_rank(semantic: String) -> int:
	match semantic:
		SURFACE_DIRT:
			return 0
		SURFACE_GRASS:
			return 1
		SURFACE_ROCK:
			return 2
		SURFACE_SAND:
			return 3
		SURFACE_SNOW:
			return 4
		SURFACE_WATER_EDGE:
			return 5
		_:
			return -1


func _base_surface_for_biome_key(biome_key: String, surface_resolution_context: Dictionary = {}) -> String:
	var family_id := _base_surface_family_for_biome_key(biome_key, surface_resolution_context)
	if not family_id.is_empty():
		var semantic := _surface_semantic_for_family(family_id, surface_resolution_context)
		if not semantic.is_empty():
			return semantic
	var normalized_biome_key := biome_key.strip_edges().to_lower()
	match normalized_biome_key:
		"grassland", "sparse_forest", "dense_forest", "jungle":
			return SURFACE_GRASS
		"wetland":
			return SURFACE_GRASS
		"desert", "ashen_sands":
			return SURFACE_SAND
		"tundra":
			return SURFACE_GRASS
		"snowfield":
			return SURFACE_SNOW
		"burned":
			return SURFACE_DIRT
		_:
			return SURFACE_DIRT


func _base_surface_family_for_biome_key(biome_key: String, surface_resolution_context: Dictionary = {}) -> String:
	var normalized_biome_key := biome_key.strip_edges().to_lower()
	if not surface_resolution_context.is_empty():
		var preset_hints := surface_resolution_context.get("preset_hints", {}) as Dictionary
		if preset_hints.has(normalized_biome_key):
			var preset_family := _resolve_surface_family_hint(String(preset_hints.get(normalized_biome_key, "")), surface_resolution_context)
			if not preset_family.is_empty():
				return preset_family
		var biome_surface_families := surface_resolution_context.get("biome_surface_families", {}) as Dictionary
		if biome_surface_families.has(normalized_biome_key):
			var family_id := _resolve_surface_family_hint(String(biome_surface_families.get(normalized_biome_key, "")), surface_resolution_context)
			if not family_id.is_empty():
				return family_id
	match normalized_biome_key:
		"grassland", "sparse_forest", "dense_forest", "jungle":
			return _default_surface_family_for_semantic(SURFACE_GRASS, surface_resolution_context)
		"wetland":
			return _default_surface_family_for_semantic(SURFACE_GRASS, surface_resolution_context)
		"desert", "ashen_sands":
			return _default_surface_family_for_semantic(SURFACE_SAND, surface_resolution_context)
		"tundra":
			return _default_surface_family_for_semantic(SURFACE_GRASS, surface_resolution_context)
		"snowfield":
			return _default_surface_family_for_semantic(SURFACE_SNOW, surface_resolution_context)
		"burned":
			return _default_surface_family_for_semantic(SURFACE_DIRT, surface_resolution_context)
		_:
			return _default_surface_family_for_semantic(SURFACE_DIRT, surface_resolution_context)


func _normalize_biome_palette_lookup_token(text: String) -> String:
	var normalized := text.strip_edges().to_lower().replace(" ", "_").replace("-", "_")
	while normalized.contains("__"):
		normalized = normalized.replace("__", "_")
	return normalized.trim_prefix("_").trim_suffix("_")


func _known_biome_palette_key_map() -> Dictionary:
	var out := {}
	var palette: Array = _field_service.call("get_palette", TerrainProcgenFieldServiceScript.BIOME_FIELD)
	for entry_any in palette:
		if not (entry_any is Dictionary):
			continue
		var entry := entry_any as Dictionary
		var key := String(entry.get("key", "")).strip_edges().to_lower()
		var label := String(entry.get("label", "")).strip_edges()
		if key.is_empty():
			continue
		out[_normalize_biome_palette_lookup_token(key)] = key
		if not label.is_empty():
			out[_normalize_biome_palette_lookup_token(label)] = key
	return out


func _biome_palette_key_from_row(row: Dictionary) -> String:
	var key_map := _known_biome_palette_key_map()
	for candidate_any in [
		row.get("generator_key", ""),
		row.get("field_key", ""),
		row.get("id", ""),
		row.get("display_name", ""),
	]:
		var candidate := _normalize_biome_palette_lookup_token(String(candidate_any))
		if not candidate.is_empty() and key_map.has(candidate):
			return String(key_map.get(candidate, ""))
	for tag_any in _json_array_values(row.get("tags_json", "[]")):
		var tag := _normalize_biome_palette_lookup_token(String(tag_any))
		if not tag.is_empty() and key_map.has(tag):
			return String(key_map.get(tag, ""))
	return ""


func _resolve_surface_family_hint(hint: String, surface_resolution_context: Dictionary) -> String:
	var normalized := hint.strip_edges().to_lower()
	if normalized.is_empty():
		return ""
	var family_to_semantic := surface_resolution_context.get("family_to_semantic", {}) as Dictionary
	if family_to_semantic.has(normalized):
		return normalized
	var semantic_keys := surface_resolution_context.get("semantic_keys", {}) as Dictionary
	if semantic_keys.has(normalized):
		return _default_surface_family_for_semantic(normalized, surface_resolution_context)
	return ""


func _surface_semantic_for_family(family_id: String, surface_resolution_context: Dictionary) -> String:
	var normalized := family_id.strip_edges().to_lower()
	if normalized.is_empty():
		return ""
	var family_to_semantic := surface_resolution_context.get("family_to_semantic", {}) as Dictionary
	if family_to_semantic.has(normalized):
		return String(family_to_semantic.get(normalized, "")).strip_edges().to_lower()
	var semantic_keys := surface_resolution_context.get("semantic_keys", {}) as Dictionary
	return normalized if semantic_keys.has(normalized) else ""


func _default_surface_family_for_semantic(semantic: String, surface_resolution_context: Dictionary) -> String:
	var normalized := semantic.strip_edges().to_lower()
	if normalized.is_empty():
		return ""
	var semantic_default_families := surface_resolution_context.get("semantic_default_families", {}) as Dictionary
	var family_id := String(semantic_default_families.get(normalized, "")).strip_edges()
	return family_id if not family_id.is_empty() else normalized


func _resolve_slot_candidate_for_surface_family(
	semantic: String,
	family_id: String,
	semantic_to_slot: Dictionary,
	surface_resolution_context: Dictionary,
	variant_request_tags: Array = []
) -> Dictionary:
	var normalized_semantic := semantic.strip_edges().to_lower()
	var normalized_family := family_id.strip_edges().to_lower()
	if not normalized_family.is_empty():
		var family_slot_candidates := surface_resolution_context.get("family_slot_candidates", {}) as Dictionary
		var candidates := family_slot_candidates.get(normalized_family, []) as Array
		var requested := {}
		for tag_any in variant_request_tags:
			var tag := String(tag_any).strip_edges().to_lower()
			if not tag.is_empty():
				requested[tag] = true
		var best_slot := -1
		var best_score := -INF
		var best_candidate := {}
		var best_variant_id := ""
		var best_variant_tags: Array = []
		var best_matched_tags: Array = []
		for candidate_any in candidates:
			if not (candidate_any is Dictionary):
				continue
			var candidate := candidate_any as Dictionary
			var slot_index := int(candidate.get("slot_index", -1))
			if slot_index < 0:
				continue
			var score := 0.0
			var best_variant_bonus := 0.0
			var candidate_variant_id := String(candidate.get("terrain3d_surface_variant_id", "")).strip_edges()
			var candidate_variant_tags := candidate.get("variant_tags", []) as Array
			var candidate_matched_tags: Array = []
			var variant_options := candidate.get("variant_options", []) as Array
			if variant_options.is_empty():
				variant_options = [{
					"terrain3d_surface_variant_id": candidate_variant_id,
					"variant_tags": candidate.get("variant_tags", []),
					"is_default": candidate.get("variant_is_default", false),
				}]
			for option_any in variant_options:
				if not (option_any is Dictionary):
					continue
				var option := option_any as Dictionary
				var option_bonus := 0.0
				var option_matched_tags: Array = []
				for tag_any in option.get("variant_tags", []):
					var tag := String(tag_any).strip_edges().to_lower()
					if requested.has(tag):
						option_bonus += 5.0
						option_matched_tags.append(tag)
				if bool(option.get("is_default", false)):
					option_bonus += 0.25
				if not option_matched_tags.is_empty():
					option_bonus += 10.0
				if option_bonus > best_variant_bonus:
					best_variant_bonus = option_bonus
					candidate_variant_id = String(option.get("terrain3d_surface_variant_id", candidate_variant_id)).strip_edges()
					candidate_variant_tags = option.get("variant_tags", []) as Array
					candidate_matched_tags = option_matched_tags
			var inferred_density_tag := _density_tag_for_slot_index(slot_index)
			if not inferred_density_tag.is_empty() and requested.has(inferred_density_tag):
				score += 12.0
			score += best_variant_bonus
			if score > best_score:
				best_score = score
				best_slot = slot_index
				best_candidate = candidate
				best_variant_id = candidate_variant_id
				best_variant_tags = candidate_variant_tags
				best_matched_tags = candidate_matched_tags
		if best_slot >= 0:
			return {
				"slot_index": best_slot,
				"semantic": normalized_semantic,
				"family_id": normalized_family,
				"surface_profile_id": String(best_candidate.get("surface_profile_id", "")).strip_edges(),
				"terrain3d_material_profile_id": String(best_candidate.get("terrain3d_material_profile_id", "")).strip_edges(),
				"terrain3d_surface_variant_id": best_variant_id,
				"variant_tags": best_variant_tags,
				"matched_tags": best_matched_tags,
				"score": best_score,
				"fallback_kind": "family",
			}
	var fallback_slot := int(semantic_to_slot.get(normalized_semantic, -1))
	return {
		"slot_index": fallback_slot,
		"semantic": normalized_semantic,
		"family_id": normalized_family,
		"surface_profile_id": "",
		"terrain3d_material_profile_id": "",
		"terrain3d_surface_variant_id": "",
		"variant_tags": [],
		"matched_tags": [],
		"score": 0.0,
		"fallback_kind": "semantic",
	}


func _resolve_slot_for_surface_family(
	semantic: String,
	family_id: String,
	semantic_to_slot: Dictionary,
	surface_resolution_context: Dictionary,
	variant_request_tags: Array = []
) -> int:
	return int(_resolve_slot_candidate_for_surface_family(
		semantic,
		family_id,
		semantic_to_slot,
		surface_resolution_context,
		variant_request_tags
	).get("slot_index", -1))


func _resolve_surface_semantic_hint(hint: String, surface_resolution_context: Dictionary) -> String:
	var normalized := hint.strip_edges().to_lower()
	if normalized.is_empty():
		return ""
	if (surface_resolution_context.get("semantic_keys", {}) as Dictionary).has(normalized):
		return normalized
	return _surface_semantic_for_family(normalized, surface_resolution_context)


func _surface_resolution_context(scene_path: String, terrain_path: String) -> Dictionary:
	var preset_id := String(_active_procgen_target.get("active_biome_generation_preset_id", "")).strip_edges()
	var composite_id := String(_active_procgen_target.get("active_composite_biome_id", "")).strip_edges()
	var cache_key := "%s|%s|%s|%s" % [scene_path, terrain_path, preset_id, composite_id]
	if cache_key == _surface_resolution_cache_key and not _surface_resolution_cache.is_empty():
		return _surface_resolution_cache
	var out := {
		"family_to_semantic": {},
		"family_metadata": {},
		"biome_surface_families": {},
		"biome_metadata": {},
		"preset_hints": {},
		"semantic_default_families": {},
		"semantic_family_candidates": {},
		"family_slot_candidates": {},
		"semantic_keys": {
			SURFACE_GRASS: true,
			SURFACE_DIRT: true,
			SURFACE_ROCK: true,
			SURFACE_PATH: true,
			SURFACE_MUD: true,
			SURFACE_SAND: true,
			SURFACE_SNOW: true,
			SURFACE_WATER_EDGE: true,
			SURFACE_SPECIAL: true,
		},
	}
	if _database_service == null:
		_surface_resolution_cache_key = cache_key
		_surface_resolution_cache = out
		return out
	var repo := BiomeRepositoryScript.new(_database_service)
	var family_rows: Array = repo.call("list_terrain3d_surface_families", 512, true)
	var family_to_semantic := {}
	var family_metadata := {}
	for row_any in family_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var family_id := String(row.get("terrain3d_surface_family_id", "")).strip_edges().to_lower()
		var semantic_slot_key := String(row.get("semantic_slot_key", "")).strip_edges().to_lower()
		if not family_id.is_empty():
			family_metadata[family_id] = row
		if not family_id.is_empty() and not semantic_slot_key.is_empty():
			family_to_semantic[family_id] = semantic_slot_key
	out["family_to_semantic"] = family_to_semantic
	out["family_metadata"] = family_metadata
	var variant_rows: Array = repo.call("list_terrain3d_surface_variants", "", 512)
	var family_default_variant_materials := {}
	var family_material_variants := {}
	for row_any in variant_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var family_id := String(row.get("terrain3d_surface_family_id", "")).strip_edges().to_lower()
		var material_profile_id := String(row.get("terrain3d_material_profile_id", "")).strip_edges()
		if family_id.is_empty():
			continue
		if not material_profile_id.is_empty():
			if not family_material_variants.has(family_id):
				family_material_variants[family_id] = {}
			var family_by_material := family_material_variants.get(family_id, {}) as Dictionary
			if not family_by_material.has(material_profile_id):
				family_by_material[material_profile_id] = []
			(family_by_material[material_profile_id] as Array).append({
				"terrain3d_surface_variant_id": String(row.get("terrain3d_surface_variant_id", "")).strip_edges(),
				"display_name": String(row.get("display_name", "")).strip_edges(),
				"variant_tags": _json_array_values(row.get("variant_tags_json", "[]")),
				"is_default": bool(row.get("is_default", false)),
			})
			family_material_variants[family_id] = family_by_material
		if bool(row.get("is_default", false)) and not family_default_variant_materials.has(family_id):
			family_default_variant_materials[family_id] = material_profile_id
	var profile_rows: Array = repo.call("list_terrain_surface_profiles", 128, true)
	var semantic_default_families := {}
	var profile_lookup := {}
	for row_any in profile_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var surface_profile_id := String(row.get("surface_profile_id", "")).strip_edges()
		var semantic_slot_key := String(row.get("semantic_slot_key", "")).strip_edges().to_lower()
		var family_id := String(row.get("terrain3d_surface_family_id", "")).strip_edges()
		if not surface_profile_id.is_empty():
			profile_lookup[surface_profile_id] = row
		if semantic_slot_key.is_empty() or family_id.is_empty():
			continue
		if not semantic_default_families.has(semantic_slot_key):
			semantic_default_families[semantic_slot_key] = family_id
	out["semantic_default_families"] = semantic_default_families
	var family_slot_candidates := {}
	var slot_binding_rows: Array = repo.call("list_surface_slot_bindings_for_scene", scene_path, terrain_path)
	for row_any in slot_binding_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var slot_index := int(row.get("slot_index", -1))
		var profile_id := String(row.get("surface_profile_id", "")).strip_edges()
		if slot_index < 0 or profile_id.is_empty():
			continue
		var profile := profile_lookup.get(profile_id, {})
		if not (profile is Dictionary):
			continue
		var profile_row := profile as Dictionary
		var semantic_slot_key := String(profile_row.get("semantic_slot_key", "")).strip_edges().to_lower()
		var family_id := String(profile_row.get("terrain3d_surface_family_id", "")).strip_edges().to_lower()
		var material_profile_id := String(profile_row.get("terrain3d_material_profile_id", "")).strip_edges()
		if family_id.is_empty():
			family_id = String(semantic_default_families.get(semantic_slot_key, "")).strip_edges().to_lower()
		if family_id.is_empty():
			continue
		if not family_slot_candidates.has(family_id):
			family_slot_candidates[family_id] = []
		var score := 1.0
		if String(family_default_variant_materials.get(family_id, "")).strip_edges() == material_profile_id and not material_profile_id.is_empty():
			score += 10.0
		var family_variants_for_material := ((family_material_variants.get(family_id, {}) as Dictionary).get(material_profile_id, [])) as Array
		var variant_tags: Array = []
		var variant_is_default := false
		var variant_id := ""
		if not family_variants_for_material.is_empty():
			var preferred_variant := family_variants_for_material[0] as Dictionary
			variant_tags = preferred_variant.get("variant_tags", []) as Array
			variant_is_default = bool(preferred_variant.get("is_default", false))
			variant_id = String(preferred_variant.get("terrain3d_surface_variant_id", "")).strip_edges()
		(family_slot_candidates[family_id] as Array).append({
			"slot_index": slot_index,
			"surface_profile_id": profile_id,
			"semantic_slot_key": semantic_slot_key,
			"terrain3d_surface_family_id": family_id,
			"terrain3d_material_profile_id": material_profile_id,
			"terrain3d_surface_variant_id": variant_id,
			"variant_options": family_variants_for_material,
			"variant_tags": variant_tags,
			"variant_is_default": variant_is_default,
			"score": score,
		})
	for family_id_any in family_slot_candidates.keys():
		var family_id := String(family_id_any).strip_edges().to_lower()
		var candidates := family_slot_candidates.get(family_id_any, []) as Array
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var score_a := float(a.get("score", 0.0))
			var score_b := float(b.get("score", 0.0))
			if not is_equal_approx(score_a, score_b):
				return score_a > score_b
			return int(a.get("slot_index", 999999)) < int(b.get("slot_index", 999999))
		)
		family_slot_candidates[family_id] = candidates
	out["family_slot_candidates"] = family_slot_candidates
	var biome_rows: Array = repo.call("list_biomes", 512)
	var biome_surface_families := {}
	var biome_metadata := {}
	for row_any in biome_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var biome_id := String(row.get("id", "")).strip_edges().to_lower()
		var biome_palette_key := _biome_palette_key_from_row(row)
		if not biome_id.is_empty():
			biome_metadata[biome_id] = row
		if not biome_palette_key.is_empty():
			biome_metadata[biome_palette_key] = row
		var surface_family := String(row.get("surface_family", "")).strip_edges()
		if not biome_id.is_empty() and not surface_family.is_empty():
			biome_surface_families[biome_id] = surface_family
		if not biome_palette_key.is_empty() and not surface_family.is_empty():
			biome_surface_families[biome_palette_key] = surface_family
	out["biome_surface_families"] = biome_surface_families
	out["biome_metadata"] = biome_metadata
	if not preset_id.is_empty():
		var preset := repo.call("get_biome_generation_preset", preset_id) as Dictionary
		var parsed_hints := _parse_json_object(String(preset.get("material_surface_family_hints_json", "{}")))
		var normalized_hints := {}
		for key_any in parsed_hints.keys():
			var key := String(key_any).strip_edges().to_lower()
			var value := String(parsed_hints.get(key_any, "")).strip_edges()
			if not key.is_empty() and not value.is_empty():
				normalized_hints[key] = value
		out["preset_hints"] = normalized_hints
	if not composite_id.is_empty():
		var direct_mapping_rows: Array = repo.call("list_biome_surface_family_mappings", 1024, composite_id, "")
		var direct_candidates := {}
		for row_any in direct_mapping_rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			var semantic_key := String(row.get("semantic_slot_key", "")).strip_edges().to_lower()
			var family_id := String(row.get("terrain3d_surface_family_id", "")).strip_edges()
			if semantic_key.is_empty() or family_id.is_empty():
				continue
			if not direct_candidates.has(semantic_key):
				direct_candidates[semantic_key] = []
			(direct_candidates[semantic_key] as Array).append({
				"family_id": family_id,
				"weight": maxf(0.0, float(row.get("weight", 1.0))),
				"source": "composite",
				"scope_id": composite_id,
			})
		var member_rows: Array = repo.call("list_composite_biome_bases", composite_id)
		var base_candidates := {}
		for member_any in member_rows:
			if not (member_any is Dictionary):
				continue
			var member := member_any as Dictionary
			var base_id := String(member.get("biome_base_id", "")).strip_edges()
			if base_id.is_empty():
				continue
			var member_weight := maxf(0.0, float(member.get("weight", 1.0)))
			var member_priority := maxi(int(member.get("priority", 0)), 0)
			var base_mapping_rows: Array = repo.call("list_biome_surface_family_mappings", 256, "", base_id)
			for row_any in base_mapping_rows:
				if not (row_any is Dictionary):
					continue
				var row := row_any as Dictionary
				var semantic_key := String(row.get("semantic_slot_key", "")).strip_edges().to_lower()
				var family_id := String(row.get("terrain3d_surface_family_id", "")).strip_edges()
				if semantic_key.is_empty() or family_id.is_empty():
					continue
				if not base_candidates.has(semantic_key):
					base_candidates[semantic_key] = []
				(base_candidates[semantic_key] as Array).append({
					"family_id": family_id,
					"weight": member_weight * maxf(0.0, float(row.get("weight", 1.0))),
					"priority": member_priority,
					"source": "base",
					"scope_id": base_id,
				})
		var semantic_family_candidates := {}
		for semantic_any in out["semantic_keys"].keys():
			var semantic_key := String(semantic_any).strip_edges().to_lower()
			var candidates := []
			if direct_candidates.has(semantic_key):
				candidates = direct_candidates.get(semantic_key, []) as Array
			elif base_candidates.has(semantic_key):
				candidates = base_candidates.get(semantic_key, []) as Array
			if not candidates.is_empty():
				semantic_family_candidates[semantic_key] = candidates
		out["semantic_family_candidates"] = semantic_family_candidates
	_surface_resolution_cache_key = cache_key
	_surface_resolution_cache = out
	return out


func _fold_surface_weights_to_supported(weights: Dictionary, supported_semantics: Array) -> Dictionary:
	if supported_semantics.is_empty():
		return _normalize_surface_weights(weights)
	var supported := {}
	for semantic_any in supported_semantics:
		supported[String(semantic_any).strip_edges().to_lower()] = true
	var out := {}
	for semantic_any in weights.keys():
		var semantic := String(semantic_any).strip_edges().to_lower()
		var target := semantic
		if not supported.has(target):
			target = _fallback_surface_for_missing_semantic(target, supported)
		out[target] = float(out.get(target, 0.0)) + float(weights.get(semantic_any, 0.0))
	return _normalize_surface_weights(out)


func _fold_surface_channels_to_supported(weights: Dictionary, supported_semantics: Array) -> Dictionary:
	if supported_semantics.is_empty():
		return weights.duplicate(true)
	var supported := {}
	for semantic_any in supported_semantics:
		supported[String(semantic_any).strip_edges().to_lower()] = true
	var out := {}
	for semantic_any in weights.keys():
		var semantic := String(semantic_any).strip_edges().to_lower()
		var target := semantic
		if not supported.has(target):
			target = _fallback_surface_for_missing_semantic(target, supported)
		out[target] = float(out.get(target, 0.0)) + maxf(float(weights.get(semantic_any, 0.0)), 0.0)
	return out


func _fallback_surface_for_missing_semantic(semantic: String, supported: Dictionary) -> String:
	match semantic:
		SURFACE_WATER_EDGE:
			if supported.has(SURFACE_DIRT):
				return SURFACE_DIRT
			if supported.has(SURFACE_SAND):
				return SURFACE_SAND
		SURFACE_SAND:
			if supported.has(SURFACE_DIRT):
				return SURFACE_DIRT
		SURFACE_SNOW:
			if supported.has(SURFACE_GRASS):
				return SURFACE_GRASS
			if supported.has(SURFACE_DIRT):
				return SURFACE_DIRT
	if supported.has(SURFACE_DIRT):
		return SURFACE_DIRT
	if supported.has(SURFACE_GRASS):
		return SURFACE_GRASS
	if supported.has(SURFACE_ROCK):
		return SURFACE_ROCK
	return semantic


func _normalize_surface_weights(weights: Dictionary) -> Dictionary:
	var out := {}
	var sum := 0.0
	for semantic_any in weights.keys():
		var semantic := String(semantic_any).strip_edges().to_lower()
		var weight := maxf(float(weights.get(semantic_any, 0.0)), 0.0)
		if weight <= 0.0001:
			continue
		out[semantic] = weight
		sum += weight
	if sum <= 0.0001:
		return {SURFACE_DIRT: 1.0}
	for semantic in out.keys():
		out[semantic] = float(out.get(semantic, 0.0)) / sum
	return out


func _positive_surface_weights(weights: Dictionary) -> Dictionary:
	var out := {}
	for semantic_any in weights.keys():
		var semantic := String(semantic_any).strip_edges().to_lower()
		var weight := maxf(float(weights.get(semantic_any, 0.0)), 0.0)
		if semantic.is_empty() or weight <= 0.0001:
			continue
		out[semantic] = weight
	return out


func _compose_surface_weights(floor_weights: Dictionary, special_weights: Dictionary, supported_semantics: Array = []) -> Dictionary:
	var combined := _fold_surface_weights_to_supported(floor_weights, supported_semantics)
	var snow_weight := clampf(float(special_weights.get(SURFACE_SNOW, 0.0)), 0.0, 1.0)
	if snow_weight > 0.0001:
		for semantic_any in combined.keys():
			var semantic := String(semantic_any).strip_edges().to_lower()
			if semantic == SURFACE_SNOW:
				continue
			combined[semantic] = maxf(float(combined.get(semantic, 0.0)) * (1.0 - snow_weight), 0.0)
		combined[SURFACE_SNOW] = float(combined.get(SURFACE_SNOW, 0.0)) + snow_weight
	var rock_weight := clampf(float(special_weights.get(SURFACE_ROCK, 0.0)), 0.0, 1.0)
	if rock_weight > 0.0001:
		for semantic_any in combined.keys():
			var semantic := String(semantic_any).strip_edges().to_lower()
			if semantic == SURFACE_ROCK:
				continue
			combined[semantic] = maxf(float(combined.get(semantic, 0.0)) * (1.0 - rock_weight), 0.0)
		combined[SURFACE_ROCK] = float(combined.get(SURFACE_ROCK, 0.0)) + rock_weight
	var water_edge_weight := clampf(float(special_weights.get(SURFACE_WATER_EDGE, 0.0)), 0.0, 1.0)
	if water_edge_weight > 0.0001:
		for semantic_any in combined.keys():
			var semantic := String(semantic_any).strip_edges().to_lower()
			if semantic == SURFACE_WATER_EDGE:
				continue
			combined[semantic] = maxf(float(combined.get(semantic, 0.0)) * (1.0 - water_edge_weight * 0.85), 0.0)
		combined[SURFACE_WATER_EDGE] = float(combined.get(SURFACE_WATER_EDGE, 0.0)) + water_edge_weight
	return _fold_surface_weights_to_supported(combined, supported_semantics)


func _compose_control_surface_weights(
	floor_weights: Dictionary,
	derived_mask_weights: Dictionary,
	supported_semantics: Array = [],
	control_special_semantics: Array = []
) -> Dictionary:
	var combined := _fold_surface_weights_to_supported(floor_weights, supported_semantics)
	var allowed_specials := {}
	for semantic_any in control_special_semantics:
		var semantic := String(semantic_any).strip_edges().to_lower()
		if not semantic.is_empty():
			allowed_specials[semantic] = true
	if allowed_specials.has(SURFACE_SNOW):
		var snow_weight := clampf(float(derived_mask_weights.get(SURFACE_SNOW, 0.0)), 0.0, 1.0)
		if snow_weight > 0.0001:
			for semantic_any in combined.keys():
				var semantic := String(semantic_any).strip_edges().to_lower()
				if semantic == SURFACE_SNOW:
					continue
				combined[semantic] = maxf(float(combined.get(semantic, 0.0)) * (1.0 - snow_weight), 0.0)
			combined[SURFACE_SNOW] = float(combined.get(SURFACE_SNOW, 0.0)) + snow_weight
	if allowed_specials.has(SURFACE_WATER_EDGE):
		var water_edge_weight := clampf(float(derived_mask_weights.get(SURFACE_WATER_EDGE, 0.0)), 0.0, 1.0)
		if water_edge_weight > 0.0001:
			for semantic_any in combined.keys():
				var semantic := String(semantic_any).strip_edges().to_lower()
				if semantic == SURFACE_WATER_EDGE:
					continue
				combined[semantic] = maxf(float(combined.get(semantic, 0.0)) * (1.0 - water_edge_weight * 0.85), 0.0)
			combined[SURFACE_WATER_EDGE] = float(combined.get(SURFACE_WATER_EDGE, 0.0)) + water_edge_weight
	if allowed_specials.has(SURFACE_ROCK):
		var rock_weight := clampf(float(derived_mask_weights.get(SURFACE_ROCK, 0.0)), 0.0, 1.0)
		if rock_weight > 0.0001:
			for semantic_any in combined.keys():
				var semantic := String(semantic_any).strip_edges().to_lower()
				if semantic == SURFACE_ROCK:
					continue
				combined[semantic] = maxf(float(combined.get(semantic, 0.0)) * (1.0 - rock_weight), 0.0)
			combined[SURFACE_ROCK] = float(combined.get(SURFACE_ROCK, 0.0)) + rock_weight
	return _fold_surface_weights_to_supported(combined, supported_semantics)


func _rank_surface_weights(weights: Dictionary) -> Array:
	var rows: Array = []
	for semantic_any in weights.keys():
		rows.append({
			"semantic": String(semantic_any),
			"weight": float(weights.get(semantic_any, 0.0)),
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_weight := float(a.get("weight", 0.0))
		var b_weight := float(b.get("weight", 0.0))
		if absf(a_weight - b_weight) <= 0.0001:
			return _surface_order_rank(String(a.get("semantic", ""))) > _surface_order_rank(String(b.get("semantic", "")))
		return a_weight > b_weight
	)
	return rows


func _build_scatter_preview_text(terrain_path: String, grass_report: Dictionary = {}) -> String:
	var rock_count := _collect_scatter_mesh_rows_for_pass(PASS_ROLE_ROCKS).size()
	var tree_count := _collect_scatter_mesh_rows_for_pass(PASS_ROLE_TREES).size()
	var ground_foliage_count := _collect_scatter_mesh_rows_for_pass(PASS_ROLE_GROUND_FOLIAGE).size()
	var grass_line := String(grass_report.get("message", "Grass system: waiting for Terrain3D target."))
	var grass_density := _grass_density_spin.value if _grass_density_spin != null else 1.0
	var grass_scale_min := _grass_scale_min_spin.value if _grass_scale_min_spin != null else 0.85
	var grass_scale_max := _grass_scale_max_spin.value if _grass_scale_max_spin != null else 1.25
	return "Terrain pass target: %s\nPersistent entries ready: rocks %d, trees %d, ground foliage %d\nRuntime grass: density %.2f/cell, scale %.2f..%.2f\n%s\nBackend: runtime grass reads live Terrain3D weights; persistent passes still route through the generalized scatter backend during this slice." % [
		_label_or_none(terrain_path),
		rock_count,
		tree_count,
		ground_foliage_count,
		grass_density,
		grass_scale_min,
		grass_scale_max,
		grass_line,
	]


func _build_grass_surface_status(scene_path: String, terrain_path: String, terrain_node: Node3D) -> Dictionary:
	var cleared := _clear_editor_grass_preview(terrain_node)
	var report := _collect_grass_compatible_surface_samples(scene_path, terrain_path, terrain_node)
	var mesh_report := _terrain3d_grass_mesh_slot_status(terrain_node)
	var total := int(report.get("samples", 0))
	var grass := int(report.get("grass", 0))
	var percent := 0.0
	if total > 0:
		percent = float(grass) * 100.0 / float(total)
	var cleanup_note := ""
	if cleared > 0:
		cleanup_note = " Removed %d obsolete preview root(s)." % cleared
	return {
		"samples": total,
		"grass": grass,
		"cleared": cleared,
		"message": "Grass system: Terrain3D-native mesh distribution. Compatible grass SemSurf/material samples: %d/%d (%.1f%%). %s%s" % [
			grass,
			total,
			percent,
			String(mesh_report.get("message", "")),
			cleanup_note,
		],
	}


func _recapture_material_density_meaning(scene_path: String, terrain_path: String, terrain_node: Node3D) -> Dictionary:
	var report := _collect_grass_compatible_surface_samples(scene_path, terrain_path, terrain_node)
	var total := int(report.get("samples", 0))
	var strong_grass := int(report.get("grass", 0))
	var compatible := int(report.get("compatible", 0))
	return {
		"ok": true,
		"message": "Material/density recapture: live Terrain3D weights sampled from %d point(s). Strong grass surfaces %d, compatible sparse surfaces %d." % [
			total,
			strong_grass,
			compatible,
		],
	}


func _terrain3d_grass_mesh_slot_status(terrain_node: Node3D) -> Dictionary:
	var assets := _terrain_assets(terrain_node)
	if assets == null:
		return {"ok": false, "message": "Terrain3D assets unavailable; assign grass foliage through the Terrain3D asset dock first."}
	var mesh_count := _terrain_mesh_slot_count(terrain_node)
	if mesh_count <= TERRAIN3D_GRASS_MESH_SLOT:
		return {"ok": false, "message": "No Terrain3D mesh slot 0 detected. Assign the grass card mesh/material to slot 0 first."}
	if assets.has_method("get_mesh_asset"):
		var mesh_asset: Variant = assets.call("get_mesh_asset", TERRAIN3D_GRASS_MESH_SLOT)
		if mesh_asset == null:
			return {"ok": false, "message": "Terrain3D mesh slot 0 is empty. Assign the grass card mesh/material to slot 0 first."}
		return {"ok": true, "message": "Using Terrain3D mesh slot 0 for grass. Terrain3D owns rendering; the grass material distribution is the map."}
	return {"ok": false, "message": "Terrain3D mesh asset API unavailable; cannot verify grass slot 0."}


func _setup_terrain3d_grass_mesh_slot(terrain_node: Node3D) -> Dictionary:
	var existing := _terrain3d_grass_mesh_slot_status(terrain_node)
	if bool(existing.get("ok", false)):
		var repaired := _repair_terrain3d_grass_mesh_slot_zero(terrain_node)
		var suffix := " Defaults verified."
		if repaired > 0:
			suffix = " Repaired default generated foliage-card settings on slot 0 without changing your assigned material."
		return {"ok": true, "message": "Grass slot setup skipped: %s%s" % [String(existing.get("message", "")), suffix]}
	var assets := _terrain_assets(terrain_node)
	if assets == null or not assets.has_method("set_mesh_asset"):
		return {"ok": false, "message": "Grass slot setup failed: Terrain3D assets do not expose set_mesh_asset()."}
	var slot := TERRAIN3D_GRASS_MESH_SLOT
	if _terrain_mesh_slot_count(terrain_node) > TERRAIN3D_GRASS_MESH_SLOT:
		return {"ok": false, "message": "Grass slot setup failed: Terrain3D mesh slot 0 exists but could not be verified. Assign the grass mesh/material there manually and rebuild grass."}
	var mesh_asset := ClassDB.instantiate("Terrain3DMeshAsset")
	if mesh_asset == null:
		return {"ok": false, "message": "Grass slot setup failed: could not instantiate Terrain3DMeshAsset."}
	if mesh_asset is Resource:
		(mesh_asset as Resource).resource_name = "Grass Cards"
	if mesh_asset is Object:
		_ensure_terrain3d_grass_mesh_asset_defaults(mesh_asset as Object)
	assets.call("set_mesh_asset", slot, mesh_asset)
	if _editor_interface != null and _editor_interface.has_method("mark_scene_as_unsaved"):
		_editor_interface.call("mark_scene_as_unsaved")
	return {"ok": true, "message": "Created Terrain3D grass mesh asset slot 0 using Terrain3D's generated foliage-card mesh. Assign your intended material there, then rebuild grass from the grass SemSurf/material distribution."}


func _repair_terrain3d_grass_mesh_slot_zero(terrain_node: Node3D) -> int:
	var assets := _terrain_assets(terrain_node)
	if assets == null or not assets.has_method("get_mesh_asset"):
		return 0
	var mesh_asset: Variant = assets.call("get_mesh_asset", TERRAIN3D_GRASS_MESH_SLOT)
	if mesh_asset is Object and _ensure_terrain3d_grass_mesh_asset_defaults(mesh_asset as Object, false):
		if _editor_interface != null and _editor_interface.has_method("mark_scene_as_unsaved"):
			_editor_interface.call("mark_scene_as_unsaved")
		return 1
	return 0


func _rebuild_terrain3d_grass_from_distribution(scene_path: String, terrain_path: String, terrain_node: Node3D) -> Dictionary:
	if not bool(_active_procgen_target.get("runtime_grass_enabled", true)):
		return {"ok": false, "message": "Terrain3D grass rebuild skipped: runtime grass is disabled for this terrain target."}
	var slot_report := _terrain3d_grass_mesh_slot_status(terrain_node)
	if not bool(slot_report.get("ok", false)):
		return {"ok": false, "message": "Terrain3D grass rebuild failed: %s" % String(slot_report.get("message", ""))}
	if not terrain_node.has_method("get_instancer"):
		return {"ok": false, "message": "Terrain3D grass rebuild failed: selected terrain does not expose get_instancer()."}
	var instancer: Variant = terrain_node.call("get_instancer")
	if instancer == null or not (instancer is Object) or not (instancer as Object).has_method("add_multimesh"):
		return {"ok": false, "message": "Terrain3D grass rebuild failed: Terrain3D instancer does not expose add_multimesh()."}
	var transforms := _collect_terrain3d_grass_transforms(scene_path, terrain_path, terrain_node)
	if transforms.is_empty():
		return {"ok": false, "message": "Terrain3D grass rebuild found no valid grass-distribution samples for mesh slot 0."}
	if (instancer as Object).has_method("clear_by_mesh"):
		(instancer as Object).call("clear_by_mesh", TERRAIN3D_GRASS_MESH_SLOT)
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = PlaneMesh.new()
	multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	(instancer as Object).call("add_multimesh", TERRAIN3D_GRASS_MESH_SLOT, multimesh, terrain_node.global_transform)
	if _editor_interface != null and _editor_interface.has_method("mark_scene_as_unsaved"):
		_editor_interface.call("mark_scene_as_unsaved")
	_clear_terrain_procgen_dirty(scene_path, terrain_path, _scope_region_locations(_procgen_scope_descriptor(scene_path, terrain_path, terrain_node)), ["grass"])
	return {"ok": true, "message": "Rebuilt Terrain3D grass: %d instance seed(s) written to mesh slot 0 from grass SemSurf/material distribution." % transforms.size()}


func _clear_terrain3d_grass_instances(terrain_node: Node3D) -> Dictionary:
	if terrain_node == null or not terrain_node.has_method("get_instancer"):
		return {"ok": false, "message": "Terrain3D grass clear failed: selected terrain does not expose get_instancer()."}
	var instancer: Variant = terrain_node.call("get_instancer")
	if instancer == null or not (instancer is Object) or not (instancer as Object).has_method("clear_by_mesh"):
		return {"ok": false, "message": "Terrain3D grass clear failed: Terrain3D instancer does not expose clear_by_mesh()."}
	(instancer as Object).call("clear_by_mesh", TERRAIN3D_GRASS_MESH_SLOT)
	if _editor_interface != null and _editor_interface.has_method("mark_scene_as_unsaved"):
		_editor_interface.call("mark_scene_as_unsaved")
	return {"ok": true, "message": "Cleared Terrain3D grass instances from mesh slot 0."}


func _clear_generated_surface_scatter_roots(scene_root: Node, terrain_node: Node3D, terrain_path: String) -> int:
	if scene_root == null or terrain_node == null:
		return 0
	var removed := 0
	var terrain_name_prefix := "SurfaceScatter_%s_" % _safe_node_name(terrain_node.name)
	var sibling_parent := terrain_node.get_parent()
	for node_any in scene_root.get_tree().get_nodes_in_group(GENERATED_GROUP):
		if not (node_any is Node):
			continue
		var node := node_any as Node
		var node_terrain_path := String(node.get_meta("densetsu_terrain_path", ""))
		var same_target := node_terrain_path == terrain_path
		if not same_target and sibling_parent != null:
			same_target = node.get_parent() == sibling_parent and node.name.begins_with(terrain_name_prefix)
		if not same_target:
			continue
		node.queue_free()
		removed += 1
	return removed


func _perform_reset_terrain() -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var scene_root := _edited_scene_root()
	var terrain_node := _get_terrain_node(terrain_path)
	if scene_root == null or terrain_node == null:
		if _height_status_label != null:
			_height_status_label.text = "Reset failed: open a scene and select a Terrain3D target."
		return
	var data := terrain_node.get("data") as Object
	if data == null or not data.has_method("import_images") or not data.has_method("get_regions_active") or not data.has_method("remove_region"):
		if _height_status_label != null:
			_height_status_label.text = "Reset failed: Terrain3D data does not expose the required reset/import APIs."
		return
	_set_progress("Resetting Terrain3D regions...", 0.0)
	var active_regions: Array = data.call("get_regions_active")
	var removed_regions := 0
	for index in range(active_regions.size()):
		if active_regions[index] is Vector2i:
			_progress_context_label = "Region %d/%d %s" % [
				index + 1,
				maxi(active_regions.size(), 1),
				_region_locations_label([active_regions[index]])
			]
		data.call("remove_region", active_regions[index], false)
		removed_regions += 1
		if index % 8 == 0:
			_set_progress("Resetting Terrain3D regions...", 0.2 * (float(index + 1) / float(maxi(active_regions.size(), 1))))
			await get_tree().process_frame
	if data.has_method("update_maps"):
		data.call("update_maps", TERRAIN3D_REGION_TYPE_MAX, true, false)
	var import_resolution := _height_import_resolution(terrain_node, 1)
	if import_resolution <= 0:
		_clear_progress()
		if _height_status_label != null:
			_height_status_label.text = "Reset failed: invalid Terrain3D region size."
		return
	var flat_height := Image.create(import_resolution, import_resolution, false, Image.FORMAT_RF)
	flat_height.fill(Color(0.0, 0.0, 0.0, 1.0))
	var imported_images: Array[Image] = []
	imported_images.resize(TERRAIN3D_REGION_TYPE_MAX)
	imported_images[0] = flat_height
	_set_progress("Importing flat reset region...", 0.35)
	data.call("import_images", imported_images, _height_import_world_origin(terrain_node, 1), 0.0, 1.0)
	if data.has_method("calc_height_range"):
		data.call("calc_height_range", true)
	var cleared_grass_report := _clear_terrain3d_grass_instances(terrain_node)
	var cleared_grass := 1 if bool(cleared_grass_report.get("ok", false)) else 0
	var removed_scatter := _clear_generated_surface_scatter_roots(scene_root, terrain_node, terrain_path)
	var removed_previews := _clear_editor_grass_preview(terrain_node)
	var reset_target_report := _reset_procgen_target_state(scene_path, terrain_path)
	_active_biome_field_image = null
	_active_topology_field_image = null
	_invalidate_splat_compile_cache()
	_clear_progress()
	if _editor_interface != null and _editor_interface.has_method("mark_scene_as_unsaved"):
		_editor_interface.call("mark_scene_as_unsaved")
	_queue_bridge_refresh(snapshot, true)
	var reset_ok := bool(reset_target_report.get("ok", false))
	if _height_status_label != null:
		_height_status_label.text = "Terrain reset complete: %d region(s) removed, flat origin region restored, %d scatter root(s) cleared, %d editor grass preview root(s) cleared.%s" % [
			removed_regions,
			removed_scatter,
			removed_previews,
			"" if reset_ok else " Procgen DB reset reported: %s" % String(reset_target_report.get("error", "")),
		]
	if _scatter_preview_text != null:
		_scatter_preview_text.text = "Reset cleared %d generated Surface Scatter root(s). Terrain3D grass clear: %s" % [
			removed_scatter,
			String(cleared_grass_report.get("message", "")),
		]
	if _splat_preview_text != null:
		_splat_preview_text.text = "Terrain reset complete. Apply Height, Generate fields, and Apply Splat manually when ready."


func _reset_procgen_target_state(scene_path: String, terrain_path: String) -> Dictionary:
	if _database_service == null or scene_path.is_empty() or terrain_path.is_empty():
		return {"ok": false, "error": "Database service unavailable."}
	var repo := BiomeRepositoryScript.new(_database_service)
	var clear_report: Dictionary = repo.call("reset_terrain_procgen_target_state", scene_path, terrain_path)
	if not bool(clear_report.get("ok", false)):
		return clear_report
	var service := TerrainProcgenFieldServiceScript.new()
	var target_report: Dictionary = repo.call(
		"upsert_terrain_procgen_target",
		scene_path,
		terrain_path,
		"",
		PROCGEN_SCOPE_SELECTED_REGIONS,
		"image",
		"",
		1,
		0.0,
		64.0,
		0,
		2,
		0.0,
		false,
		32.0,
		0.15,
		"",
		"formula",
		"",
		"",
		service.call("default_formula_json", TerrainProcgenFieldServiceScript.BIOME_FIELD),
		"formula",
		"",
		"",
		service.call("default_formula_json", TerrainProcgenFieldServiceScript.TOPOLOGY_FIELD),
		String(service.call("default_derived_mask_path", scene_path, terrain_path, "wet")),
		String(service.call("default_derived_mask_path", scene_path, terrain_path, "underwater")),
		String(service.call("default_derived_mask_path", scene_path, terrain_path, "rock")),
		String(service.call("default_derived_mask_path", scene_path, terrain_path, "snow")),
		String(service.call("default_derived_mask_path", scene_path, terrain_path, "shoreline")),
		String(service.call("default_derived_mask_path", scene_path, terrain_path, "cliff_candidate")),
		"",
		true,
		true,
		true,
		true,
		1.0,
		1.0,
		1.0,
		1.0,
		"Terrain procgen target reset from the authoring bridge."
	)
	if not bool(target_report.get("ok", false)):
		return target_report
	var region_locations := [Vector2i.ZERO]
	var sync_report: Dictionary = repo.call("sync_terrain_procgen_regions", scene_path, terrain_path, region_locations, true)
	if not bool(sync_report.get("ok", false)):
		return sync_report
	repo.call("clear_terrain_procgen_region_dirty_domains", scene_path, terrain_path, region_locations, ["height", "biome_field", "topology_field", "splat", "grass", "scatter"], "")
	return {"ok": true, "error": ""}


func _collect_terrain3d_grass_transforms(scene_path: String, terrain_path: String, terrain_node: Node3D) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	var spacing := maxf(0.5, _sample_spacing_spin.value if _sample_spacing_spin != null else 8.0)
	var density_per_cell := maxf(0.0, (_grass_density_spin.value if _grass_density_spin != null else 1.0) * float(_active_procgen_target.get("runtime_grass_density_scale", 1.0)))
	if density_per_cell <= 0.0:
		return out
	var scale_min := minf(_grass_scale_min_spin.value if _grass_scale_min_spin != null else 0.85, _grass_scale_max_spin.value if _grass_scale_max_spin != null else 1.25)
	var scale_max := maxf(_grass_scale_min_spin.value if _grass_scale_min_spin != null else 0.85, _grass_scale_max_spin.value if _grass_scale_max_spin != null else 1.25)
	var jitter_radius := maxf(0.0, _grass_jitter_spin.value if _grass_jitter_spin != null else spacing * 0.45)
	var yaw_jitter_radians := deg_to_rad(maxf(0.0, _grass_yaw_jitter_spin.value if _grass_yaw_jitter_spin != null else 180.0))
	var seed := int(_scatter_seed_spin.value if _scatter_seed_spin != null else 21005.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var slot_map := _semantic_slot_map(scene_path, terrain_path, terrain_node)
	for sample_origin in _procgen_scope_sample_points(scope, spacing):
		var probe := _terrain_sample_at(terrain_node, sample_origin, slot_map)
		if probe.is_empty():
			continue
		var probe_position_any: Variant = probe.get("position", Vector3.ZERO)
		if not (probe_position_any is Vector3):
			continue
		var density_multiplier := _runtime_grass_density_multiplier(_terrain_material_meaning_at(scene_path, terrain_path, terrain_node, probe_position_any as Vector3))
		var effective_density := density_per_cell * density_multiplier
		if effective_density <= 0.001:
			continue
		var spawn_count := int(floor(effective_density))
		var fractional := effective_density - float(spawn_count)
		if rng.randf() < fractional:
			spawn_count += 1
		if spawn_count <= 0:
			continue
		for _instance_index in range(spawn_count):
			var tangent_jitter := Vector3(rng.randf_range(-jitter_radius, jitter_radius), 0.0, rng.randf_range(-jitter_radius, jitter_radius))
			var sample := _terrain_sample_at(terrain_node, sample_origin + tangent_jitter, slot_map)
			if sample.is_empty():
				continue
			var world_position_any: Variant = sample.get("position", Vector3.ZERO)
			if not (world_position_any is Vector3):
				continue
			var world_position: Vector3 = world_position_any
			if not world_position.is_finite():
				continue
			var local_density := _runtime_grass_density_multiplier(_terrain_material_meaning_at(scene_path, terrain_path, terrain_node, world_position))
			if local_density <= 0.001:
				continue
			var normal := sample.get("normal", Vector3.UP) as Vector3
			if normal.length_squared() <= 0.000001:
				normal = _terrain_normal_at(terrain_node, world_position)
			if normal.length_squared() <= 0.000001:
				normal = Vector3.UP
			normal = normal.normalized()
			var local_position := terrain_node.global_transform.affine_inverse() * world_position
			if not local_position.is_finite():
				continue
			var forward := Vector3.FORWARD - normal * Vector3.FORWARD.dot(normal)
			if forward.length_squared() <= 0.000001:
				forward = Vector3.RIGHT - normal * Vector3.RIGHT.dot(normal)
			forward = forward.normalized()
			var scale := rng.randf_range(scale_min, scale_max) * maxf(0.5, local_density)
			var yaw := rng.randf_range(-yaw_jitter_radians, yaw_jitter_radians)
			var basis := Basis().looking_at(forward, normal).orthonormalized()
			basis = (Basis(normal, yaw) * basis).orthonormalized().scaled(Vector3.ONE * scale)
			if not basis.is_finite():
				continue
			out.append(Transform3D(basis, local_position))
	return out


func _ensure_terrain3d_grass_mesh_asset_defaults(mesh_asset: Object, assign_default_material: bool = true) -> bool:
	var changed := false
	if mesh_asset is Resource and (mesh_asset as Resource).resource_name.strip_edges().is_empty():
		(mesh_asset as Resource).resource_name = "Grass Cards"
		changed = true
	changed = _set_object_property_if_present(mesh_asset, &"generated_type", 1) or changed
	changed = _set_object_property_if_present(mesh_asset, &"density", 10.0) or changed
	changed = _set_object_property_if_present(mesh_asset, &"height_offset", 0.5) or changed
	changed = _set_object_property_if_present(mesh_asset, &"enabled", true) or changed
	if assign_default_material and _object_has_property(mesh_asset, &"material_override") and mesh_asset.get("material_override") == null:
		mesh_asset.set("material_override", _make_default_grass_card_material())
		changed = true
	return changed


func _make_default_grass_card_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.cull_mode = 2
	material.vertex_color_use_as_albedo = true
	material.backlight_enabled = true
	material.backlight = Color(0.5, 0.5, 0.5, 1.0)
	return material


func _terrain3d_asset_mentions_grass(asset: Variant) -> bool:
	if asset == null:
		return false
	var haystack := PackedStringArray()
	if asset is Object:
		var object := asset as Object
		if object.has_method("get_name"):
			haystack.append(str(object.call("get_name")))
		if object.has_method("get_scene_file"):
			haystack.append(_resource_path_from_variant(object.call("get_scene_file")))
		for property_name in ["resource_name", "resource_path", "scene_file", "mesh", "material_override"]:
			if _object_has_property(object, StringName(property_name)):
				var value: Variant = object.get(property_name)
				if value != null:
					haystack.append(_resource_path_from_variant(value))
	elif asset is Resource:
		haystack.append((asset as Resource).resource_path)
	for text in haystack:
		if text.strip_edges().to_lower().contains("grass"):
			return true
	return false


func _resource_path_from_variant(value: Variant) -> String:
	if value is Resource:
		return String((value as Resource).resource_path)
	return str(value)


func _terrain_assets(terrain_node: Node3D) -> Object:
	if terrain_node == null:
		return null
	if terrain_node.has_method("get_assets"):
		return terrain_node.call("get_assets") as Object
	if _object_has_property(terrain_node, &"assets"):
		return terrain_node.get("assets") as Object
	return null


func _terrain_mesh_slot_count(terrain_node: Node3D) -> int:
	var assets := _terrain_assets(terrain_node)
	if assets != null and assets.has_method("get_mesh_count"):
		return int(assets.call("get_mesh_count"))
	return 0


func _set_object_property_if_present(object: Object, property_name: StringName, value: Variant) -> bool:
	if object != null and _object_has_property(object, property_name):
		if object.get(property_name) == value:
			return false
		object.set(property_name, value)
		return true
	return false


func _collect_grass_compatible_surface_samples(scene_path: String, terrain_path: String, terrain_node: Node3D) -> Dictionary:
	var spacing := maxf(1.0, _sample_spacing_spin.value if _sample_spacing_spin != null else 8.0)
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	var slot_map := _semantic_slot_map(scene_path, terrain_path, terrain_node)
	var total := 0
	var grass := 0
	var compatible := 0
	for sample_origin in _procgen_scope_sample_points(scope, spacing):
		var sample := _terrain_sample_at(terrain_node, sample_origin, slot_map)
		if sample.is_empty():
			continue
		total += 1
		var world_position_any: Variant = sample.get("position", Vector3.ZERO)
		if not (world_position_any is Vector3):
			continue
		var material_meaning := _terrain_material_meaning_at(scene_path, terrain_path, terrain_node, world_position_any as Vector3)
		var density_multiplier := _runtime_grass_density_multiplier(material_meaning)
		if density_multiplier <= 0.001:
			continue
		compatible += 1
		if clampf(float((material_meaning.get("semantic_weights", {}) as Dictionary).get(SURFACE_GRASS, 0.0)), 0.0, 1.0) > 0.25:
			grass += 1
	return {
		"samples": total,
		"grass": grass,
		"compatible": compatible,
	}


func _clear_editor_grass_preview(terrain_node: Node3D) -> int:
	if terrain_node == null:
		return 0
	var parent := terrain_node.get_parent()
	if parent == null:
		return 0
	var removed := 0
	for child in parent.get_children():
		if child is Node and (child as Node).is_in_group(EDITOR_GRASS_GROUP):
			(child as Node).queue_free()
			removed += 1
	return removed


func _clear_all_editor_grass_previews() -> int:
	var scene_root := _edited_scene_root()
	if scene_root == null:
		return 0
	var removed := 0
	for node in scene_root.get_tree().get_nodes_in_group(EDITOR_GRASS_GROUP):
		if node is Node:
			(node as Node).queue_free()
			removed += 1
	return removed


func _terrain_sample_at(terrain_node: Node3D, sample_origin: Vector3, slot_map: Dictionary, include_semantic: bool = true) -> Dictionary:
	var data := terrain_node.get("data") as Object
	if data == null or not data.has_method("get_height"):
		return {}
	var height_variant: Variant = data.call("get_height", sample_origin)
	if typeof(height_variant) != TYPE_FLOAT and typeof(height_variant) != TYPE_INT:
		return {}
	var position := Vector3(sample_origin.x, float(height_variant), sample_origin.z)
	var normal := Vector3.UP
	if data.has_method("get_normal"):
		var normal_variant: Variant = data.call("get_normal", position)
		if normal_variant is Vector3:
			normal = (normal_variant as Vector3)
	if normal.length_squared() <= 0.000001:
		normal = Vector3.UP
	else:
		normal = normal.normalized()
	var slope := rad_to_deg(acos(clampf(normal.dot(Vector3.UP), -1.0, 1.0)))
	var semantic := ""
	if include_semantic:
		semantic = _terrain_semantic_at(terrain_node, position, slot_map)
	if semantic.is_empty():
		semantic = _fallback_semantic_from_slope(slope)
	return {
		"position": position,
		"normal": normal,
		"slope": slope,
		"semantic_surface": semantic,
	}


func _terrain_semantic_at(terrain_node: Node3D, world_position: Vector3, slot_map: Dictionary) -> String:
	if slot_map.is_empty():
		return ""
	var data := terrain_node.get("data") as Object
	if data == null:
		return ""
	var texture_ids := _terrain_texture_ids_at(data, world_position)
	var dominant_id := int(texture_ids.get("dominant", -1))
	if dominant_id >= 0 and slot_map.has(dominant_id):
		return String(slot_map.get(dominant_id, ""))
	var blend := float(texture_ids.get("blend", -1.0))
	var base_id := int(texture_ids.get("base", -1))
	var overlay_id := int(texture_ids.get("overlay", -1))
	if blend >= 0.5 and overlay_id >= 0 and slot_map.has(overlay_id):
		return String(slot_map.get(overlay_id, ""))
	if base_id >= 0 and slot_map.has(base_id):
		return String(slot_map.get(base_id, ""))
	if overlay_id >= 0 and slot_map.has(overlay_id):
		return String(slot_map.get(overlay_id, ""))
	return ""


func _terrain_texture_ids_at(terrain_data: Object, world_position: Vector3) -> Dictionary:
	var base_id := -1
	var overlay_id := -1
	var dominant_id := -1
	var blend_value := -1.0
	if terrain_data.has_method("get_control_base_id"):
		base_id = _variant_to_int_or_default(terrain_data.call("get_control_base_id", world_position), -1)
	if terrain_data.has_method("get_control_overlay_id"):
		overlay_id = _variant_to_int_or_default(terrain_data.call("get_control_overlay_id", world_position), -1)
	if terrain_data.has_method("get_texture_id"):
		var parsed := _parse_terrain_texture_id_variant(terrain_data.call("get_texture_id", world_position))
		var parsed_base := _variant_to_int_or_default(parsed.get("base", -1), -1)
		var parsed_overlay := _variant_to_int_or_default(parsed.get("overlay", -1), -1)
		var parsed_dominant := _variant_to_int_or_default(parsed.get("dominant", -1), -1)
		var parsed_blend := _variant_to_float_or_default(parsed.get("blend", -1.0), -1.0)
		if base_id < 0 and parsed_base >= 0:
			base_id = parsed_base
		if overlay_id < 0 and parsed_overlay >= 0:
			overlay_id = parsed_overlay
		dominant_id = parsed_dominant
		blend_value = parsed_blend
	if dominant_id < 0:
		if blend_value >= 0.0 and base_id >= 0 and overlay_id >= 0:
			dominant_id = overlay_id if blend_value >= 0.5 else base_id
		elif base_id >= 0:
			dominant_id = base_id
		elif overlay_id >= 0:
			dominant_id = overlay_id
	return {"base": base_id, "overlay": overlay_id, "dominant": dominant_id, "blend": blend_value}


func _fallback_semantic_from_slope(slope: float) -> String:
	var grass_max := _grass_slope_max_spin.value if _grass_slope_max_spin != null else 42.0
	var rock_min := _rock_slope_min_spin.value if _rock_slope_min_spin != null else 52.0
	var rock_shoulder := _rock_shoulder_spin.value if _rock_shoulder_spin != null else 8.0
	if slope >= maxf(0.0, rock_min - rock_shoulder):
		return SURFACE_ROCK
	if slope <= grass_max:
		return SURFACE_GRASS
	return SURFACE_DIRT


func _scatter_row_allows_sample(row: Dictionary, semantic_surface: String, slope: float) -> bool:
	var semantic := semantic_surface.strip_edges().to_lower()
	if semantic.is_empty():
		return false
	if slope < float(row.get("slope_min_degrees", 0.0)) or slope > float(row.get("slope_max_degrees", 90.0)):
		return false
	var blocked := _json_array_values(row.get("blocked_semantic_surfaces_json", "[]"))
	if blocked.has(semantic):
		return false
	var allowed := _json_array_values(row.get("allowed_semantic_surfaces_json", "[]"))
	if not allowed.is_empty() and not allowed.has(semantic):
		return false
	var limits := _json_array_values(row.get("limit_semantic_surfaces_json", "[]"))
	if not limits.is_empty() and not limits.has(semantic):
		return false
	var associated := _json_array_values(row.get("associated_semantic_surfaces_json", "[]"))
	if not associated.is_empty() and not associated.has(semantic):
		return false
	return true


func _semantic_slot_map(scene_path: String, terrain_path: String, terrain_node: Node3D = null) -> Dictionary:
	var out := _static_core_semantic_slot_map()
	var slot_limit := _terrain_texture_slot_count(terrain_node) if terrain_node != null else -1
	if slot_limit >= 0:
		for slot_any in out.keys().duplicate():
			if int(slot_any) >= slot_limit:
				out.erase(slot_any)
	if _database_service == null or scene_path.strip_edges().is_empty() or terrain_path.strip_edges().is_empty():
		return out
	var repo := BiomeRepositoryScript.new(_database_service)
	var profiles: Array = repo.call("list_terrain_surface_profiles", 128, true)
	var semantic_by_profile := {}
	for profile_any in profiles:
		if profile_any is Dictionary:
			var profile := profile_any as Dictionary
			semantic_by_profile[String(profile.get("surface_profile_id", ""))] = String(profile.get("semantic_slot_key", "")).strip_edges().to_lower()
	var bindings: Array = repo.call("list_surface_slot_bindings_for_scene", scene_path, terrain_path)
	for binding_any in bindings:
		if not (binding_any is Dictionary):
			continue
		var binding := binding_any as Dictionary
		var slot := int(binding.get("slot_index", -1))
		var profile_id := String(binding.get("surface_profile_id", ""))
		var semantic := String(semantic_by_profile.get(profile_id, "")).strip_edges().to_lower()
		if slot >= 0 and not semantic.is_empty() and (slot_limit < 0 or slot < slot_limit):
			out[slot] = semantic
	return out


func _semantic_to_slot_map(scene_path: String, terrain_path: String, terrain_node: Node3D = null) -> Dictionary:
	var slot_map := _semantic_slot_map(scene_path, terrain_path, terrain_node)
	var out := {}
	for slot_any in slot_map.keys():
		var semantic := String(slot_map.get(slot_any, "")).strip_edges().to_lower()
		var slot := int(slot_any)
		if not semantic.is_empty() and not out.has(semantic):
			out[semantic] = slot
	return out


func _static_core_semantic_slot_map() -> Dictionary:
	return {
		0: SURFACE_GRASS,
		1: SURFACE_DIRT,
		2: SURFACE_ROCK,
		3: SURFACE_PATH,
		4: SURFACE_MUD,
		5: SURFACE_SAND,
		6: SURFACE_SNOW,
		7: SURFACE_WATER_EDGE,
		8: SURFACE_SPECIAL,
	}


func _scatter_lod_cull_distance(lod_profile_id: String) -> float:
	var normalized := lod_profile_id.strip_edges()
	if normalized.is_empty() or _database_service == null:
		return 0.0
	var repo := BiomeRepositoryScript.new(_database_service)
	var profiles: Array = repo.call("list_scatter_lod_profiles", "", 256)
	for profile_any in profiles:
		if profile_any is Dictionary:
			var profile := profile_any as Dictionary
			if String(profile.get("lod_profile_id", "")) == normalized:
				return maxf(0.0, float(profile.get("cull_distance", 0.0)))
	return 0.0


func _json_array_values(value: Variant) -> Array:
	var out: Array = []
	if value is Array:
		for item in value:
			var normalized := str(item).strip_edges().to_lower()
			if not normalized.is_empty():
				out.append(normalized)
		return out
	var text := str(value).strip_edges()
	if text.is_empty():
		return out
	var parsed := JSON.parse_string(text)
	if parsed is Array:
		for item in parsed:
			var normalized := str(item).strip_edges().to_lower()
			if not normalized.is_empty():
				out.append(normalized)
	return out


func _parse_json_object(text: String) -> Dictionary:
	var normalized := text.strip_edges()
	if normalized.is_empty():
		return {}
	var parsed := JSON.parse_string(normalized)
	return parsed as Dictionary if parsed is Dictionary else {}


func _variant_to_int_or_default(value: Variant, fallback: int) -> int:
	var value_type := typeof(value)
	if value_type == TYPE_INT or value_type == TYPE_FLOAT:
		return int(value)
	var text := str(value).strip_edges()
	if text.is_valid_int():
		return int(text)
	if text.is_valid_float():
		return int(float(text))
	return fallback


func _variant_to_float_or_default(value: Variant, fallback: float) -> float:
	var value_type := typeof(value)
	if value_type == TYPE_FLOAT or value_type == TYPE_INT:
		return float(value)
	var text := str(value).strip_edges()
	if text.is_valid_float():
		return float(text)
	return fallback


func _parse_terrain_texture_id_variant(value: Variant) -> Dictionary:
	if value is Vector3:
		var vector := value as Vector3
		return {"base": int(vector.x), "overlay": int(vector.y), "blend": float(vector.z), "dominant": int(vector.y) if vector.z >= 0.5 else int(vector.x)}
	if value is Vector2:
		var vector2 := value as Vector2
		return {"base": int(vector2.x), "overlay": -1, "blend": -1.0, "dominant": int(vector2.x)}
	if value is Dictionary:
		var dict := value as Dictionary
		var base_id := _variant_to_int_or_default(dict.get("base", dict.get("base_id", -1)), -1)
		var overlay_id := _variant_to_int_or_default(dict.get("overlay", dict.get("overlay_id", -1)), -1)
		var blend := _variant_to_float_or_default(dict.get("blend", dict.get("weight", -1.0)), -1.0)
		var dominant := _variant_to_int_or_default(dict.get("dominant", dict.get("texture_id", -1)), -1)
		if dominant < 0:
			dominant = overlay_id if blend >= 0.5 and overlay_id >= 0 else base_id
		return {"base": base_id, "overlay": overlay_id, "blend": blend, "dominant": dominant}
	if value is Array:
		var array := value as Array
		var base_from_array := _variant_to_int_or_default(array[0], -1) if array.size() > 0 else -1
		var overlay_from_array := _variant_to_int_or_default(array[1], -1) if array.size() > 1 else -1
		var blend_from_array := _variant_to_float_or_default(array[2], -1.0) if array.size() > 2 else -1.0
		return {"base": base_from_array, "overlay": overlay_from_array, "blend": blend_from_array, "dominant": overlay_from_array if blend_from_array >= 0.5 and overlay_from_array >= 0 else base_from_array}
	var id := _variant_to_int_or_default(value, -1)
	return {"base": id, "overlay": -1, "blend": -1.0, "dominant": id}


func _collect_persistent_scatter_mesh_rows() -> Array:
	var rows: Array = []
	if _generate_rocks_check == null or _generate_rocks_check.button_pressed:
		rows.append_array(_collect_scatter_mesh_rows_for_pass(PASS_ROLE_ROCKS))
	if _generate_trees_check == null or _generate_trees_check.button_pressed:
		rows.append_array(_collect_scatter_mesh_rows_for_pass(PASS_ROLE_TREES))
	if _generate_ground_foliage_check == null or _generate_ground_foliage_check.button_pressed:
		rows.append_array(_collect_scatter_mesh_rows_for_pass(PASS_ROLE_GROUND_FOLIAGE))
	return rows


func _collect_scatter_mesh_rows_for_pass(pass_role: String) -> Array:
	var out: Array = []
	for domain in ["vegetation", "rocks"]:
		for row_any in _collect_scatter_mesh_rows(domain):
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			if _scatter_row_pass_role(row) != pass_role:
				continue
			out.append(row)
	return out


func _collect_scatter_mesh_rows(domain: String) -> Array:
	if _database_service == null:
		return []
	var repo := BiomeRepositoryScript.new(_database_service)
	var rows: Array = repo.call("list_scatter_mesh_profiles", domain, "", 1024)
	var out: Array = []
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		if not bool(row.get("auto_scatter_enabled", false)):
			continue
		var scene_path := String(row.get("scene_path", "")).strip_edges()
		if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
			continue
		out.append(row)
	return out


func _scatter_row_is_grass(row: Dictionary) -> bool:
	var family_id := String(row.get("family_id", "")).to_lower()
	var display_name := String(row.get("display_name", "")).to_lower()
	return family_id.contains("grass") or display_name.contains("grass")


func _scatter_row_pass_role(row: Dictionary) -> String:
	var explicit_role := String(row.get("pass_role", "")).strip_edges().to_lower()
	if not explicit_role.is_empty():
		return explicit_role
	var domain := String(row.get("domain", "")).strip_edges().to_lower()
	var family_id := String(row.get("family_id", "")).strip_edges().to_lower()
	var display_name := String(row.get("display_name", "")).strip_edges().to_lower()
	if domain == "rocks":
		return PASS_ROLE_ROCKS
	if family_id.contains("tree") or display_name.contains("tree"):
		return PASS_ROLE_TREES
	if family_id.contains("grass") or display_name.contains("grass"):
		return PASS_ROLE_RUNTIME_GRASS
	return PASS_ROLE_GROUND_FOLIAGE


func _scatter_material_filter_slot(scene_path: String, terrain_path: String, terrain_node: Node3D, rows: Array) -> int:
	var semantic_to_slot := _semantic_to_slot_map(scene_path, terrain_path, terrain_node)
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		for list_key in [
			"associated_semantic_surfaces_json",
			"limit_semantic_surfaces_json",
			"allowed_semantic_surfaces_json",
		]:
			var semantics := _json_array_values(row.get(list_key, "[]"))
			for semantic_any in semantics:
				var semantic := String(semantic_any).strip_edges().to_lower()
				if semantic_to_slot.has(semantic):
					return int(semantic_to_slot.get(semantic, -1))
	return -1


func _group_scatter_rows_for_generation(rows: Array) -> Dictionary:
	var grouped := {}
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var key := "%s_%s" % [String(row.get("domain", "scatter")), String(row.get("family_id", "default"))]
		if not grouped.has(key):
			grouped[key] = []
		var group_rows: Array = grouped[key]
		group_rows.append(row)
		grouped[key] = group_rows
	return grouped


func _run_autocliff_scatter_group(
	scene_root: Node,
	terrain_node: Node3D,
	scene_path: String,
	terrain_path: String,
	group_key: String,
	rows: Array,
	scope_center: Vector3,
	scope_size: Vector2
) -> Dictionary:
	var dock: Control = AutocliffDockScript.new()
	dock.call("setup", _editor_interface)
	var target_path_edit := dock.get("_target_path_edit") as LineEdit
	var output_name_edit := dock.get("_output_name_edit") as LineEdit
	var output_name := _generated_output_name(terrain_node, group_key)
	var tuning := _scatter_tuning_from_rows(rows)
	var material_filter_slot := _scatter_material_filter_slot(scene_path, terrain_path, terrain_node, rows)
	if target_path_edit != null:
		target_path_edit.text = terrain_path
	if output_name_edit != null:
		output_name_edit.text = output_name
	dock.call("set_external_target_center_override", scope_center)
	_set_autocliff_spin(dock, "_area_size_x_spin", maxf(scope_size.x, _sample_spacing_spin.value if _sample_spacing_spin != null else 8.0))
	_set_autocliff_spin(dock, "_area_size_z_spin", maxf(scope_size.y, _sample_spacing_spin.value if _sample_spacing_spin != null else 8.0))
	_set_autocliff_spin(dock, "_sample_spacing_spin", _scatter_spacing_spin.value if _scatter_spacing_spin != null else 12.0)
	_set_autocliff_spin(dock, "_density_spin", clampf(float(tuning.get("density", 0.35)) * (_scatter_density_spin.value if _scatter_density_spin != null else 1.0), 0.0, 1.0))
	_set_autocliff_spin(dock, "_seed_spin", float(tuning.get("seed", _scatter_seed_spin.value if _scatter_seed_spin != null else 21005.0)))
	_set_autocliff_spin(dock, "_slope_min_spin", float(tuning.get("slope_min", 0.0)))
	_set_autocliff_spin(dock, "_slope_max_spin", float(tuning.get("slope_max", 90.0)))
	_set_autocliff_spin(dock, "_height_min_spin", float(tuning.get("height_min", -100000.0)))
	_set_autocliff_spin(dock, "_height_max_spin", float(tuning.get("height_max", 100000.0)))
	_set_autocliff_spin(dock, "_scale_min_spin", float(tuning.get("scale_min", 1.0)))
	_set_autocliff_spin(dock, "_scale_max_spin", float(tuning.get("scale_max", 1.0)))
	_set_autocliff_spin(dock, "_horizontal_jitter_spin", float(tuning.get("horizontal_jitter", 0.0)))
	_set_autocliff_spin(dock, "_vertical_jitter_spin", float(tuning.get("vertical_jitter", 0.0)))
	_set_autocliff_spin(dock, "_pitch_jitter_spin", float(tuning.get("pitch_jitter", 0.0)))
	_set_autocliff_spin(dock, "_yaw_jitter_spin", float(tuning.get("yaw_jitter", 15.0)))
	_set_autocliff_spin(dock, "_roll_jitter_spin", float(tuning.get("roll_jitter", 0.0)))
	_set_autocliff_check(dock, "_material_filter_enabled_check", material_filter_slot >= 0)
	_set_autocliff_spin(dock, "_material_filter_id_spin", float(material_filter_slot))
	var material_mode_option := dock.get("_material_filter_mode_option") as OptionButton
	if material_mode_option != null and material_mode_option.item_count > 0:
		material_mode_option.select(mini(3, material_mode_option.item_count - 1))
	_set_autocliff_check(dock, "_use_multimesh_check", _use_multimesh_check.button_pressed if _use_multimesh_check != null else true)
	_set_autocliff_check(dock, "_replace_existing_check", true)
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var mesh_scene_path := String((row_any as Dictionary).get("scene_path", "")).strip_edges()
		if not mesh_scene_path.is_empty():
			dock.call("_on_mesh_files_selected", PackedStringArray([mesh_scene_path]))
	dock.call("_on_generate_pressed")
	var parent := terrain_node.get_parent()
	if parent == null:
		parent = scene_root
	var generated_node := parent.get_node_or_null(NodePath(output_name))
	if generated_node != null:
		generated_node.add_to_group(GENERATED_GROUP)
		generated_node.set_meta("densetsu_terrain_path", terrain_path)
		return {"ok": true, "generated_groups": 1, "message": "%s: generated from %d source entry path(s), slope %.1f..%.1f, material slot %d." % [group_key, rows.size(), float(tuning.get("slope_min", 0.0)), float(tuning.get("slope_max", 90.0)), material_filter_slot]}
	return {"ok": false, "generated_groups": 0, "message": "%s: no generated output. Check slopes, density, and source scene paths." % group_key}


func _scatter_tuning_from_rows(rows: Array) -> Dictionary:
	var tuning := {
		"density": 0.35,
		"seed": _scatter_seed_spin.value if _scatter_seed_spin != null else 21005.0,
		"slope_min": 90.0,
		"slope_max": 0.0,
		"height_min": 100000.0,
		"height_max": -100000.0,
		"scale_min": 100.0,
		"scale_max": 0.01,
		"horizontal_jitter": 0.0,
		"vertical_jitter": 0.0,
		"pitch_jitter": 0.0,
		"yaw_jitter": 15.0,
		"roll_jitter": 0.0,
	}
	var density_total := 0.0
	var density_count := 0
	var first_seed := -1
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		density_total += maxf(0.0, float(row.get("density_per_square_meter", 0.0)))
		density_count += 1
		if first_seed < 0:
			first_seed = int(row.get("deterministic_seed", int(tuning.get("seed", 21005))))
		tuning["slope_min"] = minf(float(tuning.get("slope_min", 90.0)), float(row.get("slope_min_degrees", 0.0)))
		tuning["slope_max"] = maxf(float(tuning.get("slope_max", 0.0)), float(row.get("slope_max_degrees", 90.0)))
		tuning["height_min"] = minf(float(tuning.get("height_min", 100000.0)), float(row.get("height_min", -100000.0)))
		tuning["height_max"] = maxf(float(tuning.get("height_max", -100000.0)), float(row.get("height_max", 100000.0)))
		tuning["scale_min"] = minf(float(tuning.get("scale_min", 100.0)), float(row.get("min_scale", 1.0)))
		tuning["scale_max"] = maxf(float(tuning.get("scale_max", 0.01)), float(row.get("max_scale", 1.0)))
		tuning["horizontal_jitter"] = maxf(float(tuning.get("horizontal_jitter", 0.0)), float(row.get("horizontal_jitter_m", 0.0)))
		tuning["vertical_jitter"] = maxf(float(tuning.get("vertical_jitter", 0.0)), float(row.get("vertical_jitter_m", 0.0)))
		tuning["pitch_jitter"] = maxf(float(tuning.get("pitch_jitter", 0.0)), float(row.get("pitch_jitter_degrees", 0.0)))
		tuning["yaw_jitter"] = maxf(float(tuning.get("yaw_jitter", 15.0)), float(row.get("yaw_jitter_degrees", 15.0)))
		tuning["roll_jitter"] = maxf(float(tuning.get("roll_jitter", 0.0)), float(row.get("roll_jitter_degrees", 0.0)))
	if density_count > 0:
		tuning["density"] = density_total / float(density_count)
	if first_seed >= 0:
		tuning["seed"] = first_seed
	if float(tuning.get("slope_min", 90.0)) > float(tuning.get("slope_max", 0.0)):
		tuning["slope_min"] = 0.0
		tuning["slope_max"] = 90.0
	if float(tuning.get("height_min", 100000.0)) > float(tuning.get("height_max", -100000.0)):
		tuning["height_min"] = -100000.0
		tuning["height_max"] = 100000.0
	if float(tuning.get("scale_min", 100.0)) > float(tuning.get("scale_max", 0.01)):
		tuning["scale_min"] = 1.0
		tuning["scale_max"] = 1.0
	return tuning


func _set_autocliff_spin(dock: Object, property_name: String, value: float) -> void:
	var spin := dock.get(property_name) as SpinBox
	if spin != null:
		spin.value = value


func _set_autocliff_check(dock: Object, property_name: String, value: bool) -> void:
	var check := dock.get(property_name) as CheckBox
	if check != null:
		check.button_pressed = value


func _generated_output_name(terrain_node: Node3D, group_key: String) -> String:
	return _safe_node_name("SurfaceScatter_%s_%s" % [terrain_node.name, group_key])


func _safe_node_name(value: String) -> String:
	var output := value.strip_edges()
	for token in [" ", "/", "\\", ":", ";", ".", ","]:
		output = output.replace(token, "_")
	return output


func _surface_binding_summary(scene_path: String, terrain_path: String) -> String:
	if _database_service == null or scene_path.is_empty() or terrain_path.is_empty():
		return "SemSurf set: DB unavailable."
	var repo := BiomeRepositoryScript.new(_database_service)
	var rows: Array = repo.call("list_surface_slot_bindings_for_scene", scene_path, terrain_path)
	if rows.is_empty():
		return "SemSurf set: no DB slot bindings stored for this terrain target."
	var labels := PackedStringArray()
	for row_any in rows:
		if row_any is Dictionary:
			var row := row_any as Dictionary
			labels.append("slot %d -> %s" % [int(row.get("slot_index", -1)), String(row.get("surface_profile_id", ""))])
	return "SemSurf set: %s" % ", ".join(labels)


func _surface_contract_summary(scene_path: String, terrain_path: String) -> String:
	var context := _surface_resolution_context(scene_path, terrain_path)
	var semantic_defaults := context.get("semantic_default_families", {}) as Dictionary
	var semantic_candidates := context.get("semantic_family_candidates", {}) as Dictionary
	var family_slot_candidates := context.get("family_slot_candidates", {}) as Dictionary
	var family_metadata := context.get("family_metadata", {}) as Dictionary
	var shader_families := {}
	for family_any in family_metadata.values():
		if not (family_any is Dictionary):
			continue
		var family_row := family_any as Dictionary
		var shader_family := String(family_row.get("shader_family", "")).strip_edges()
		if not shader_family.is_empty():
			shader_families[shader_family] = true
	return "Surface contract: %d semantic default(s) | %d mapped semantic override(s) | %d bound family candidate set(s) | %d shader family type(s)." % [
		semantic_defaults.size(),
		semantic_candidates.size(),
		family_slot_candidates.size(),
		shader_families.size(),
	]


func _build_procgen_status_text(scene_path: String, terrain_path: String, terrain_node: Node3D, procgen_target: Dictionary, region_rows: Array) -> String:
	var scope_mode := String(procgen_target.get("scope_mode", PROCGEN_SCOPE_SELECTED_REGIONS)).replace("_", " ")
	var selected_regions := 0
	var dirty_regions := 0
	var dirty_domain_counts := {}
	for row_any in region_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		if bool(row.get("is_selected", false)):
			selected_regions += 1
		var dirty_domains: Array = row.get("dirty_domains", []) if row.has("dirty_domains") else []
		if not dirty_domains.is_empty():
			dirty_regions += 1
		for domain_any in dirty_domains:
			var domain := String(domain_any).strip_edges()
			if domain.is_empty():
				continue
			dirty_domain_counts[domain] = int(dirty_domain_counts.get(domain, 0)) + 1
	var dirty_parts := PackedStringArray()
	for domain_any in dirty_domain_counts.keys():
		var domain := String(domain_any).strip_edges()
		dirty_parts.append("%s:%d" % [domain, int(dirty_domain_counts.get(domain_any, 0))])
	dirty_parts.sort()
	var biome_source_path := String(procgen_target.get("biome_field_source_path", "")).strip_edges()
	var topology_source_path := String(procgen_target.get("topology_field_source_path", "")).strip_edges()
	var biome_baked_path := String(procgen_target.get("biome_field_baked_path", "")).strip_edges()
	var topology_baked_path := String(procgen_target.get("topology_field_baked_path", "")).strip_edges()
	var scope_summary := "Scope: %s | selected regions %d/%d" % [scope_mode, selected_regions, region_rows.size()]
	var dirty_summary := "Dirty: %d region(s)" % dirty_regions
	if not dirty_parts.is_empty():
		dirty_summary += " | %s" % ", ".join(dirty_parts)
	var cache_summary := "Splat cache: %d region compile entr%s ready." % [_splat_compile_cache.size(), "y" if _splat_compile_cache.size() == 1 else "ies"]
	var lines := PackedStringArray()
	lines.append("Refresh complete. Saved terrain data stays authoritative until Apply Height / Apply Splat / Rebuild Terrain3D Grass / Apply Scatter.")
	lines.append(scope_summary)
	lines.append(dirty_summary)
	lines.append(_surface_binding_summary(scene_path, terrain_path).replace("SemSurf set:", "Slot bindings:"))
	lines.append(_surface_contract_summary(scene_path, terrain_path))
	lines.append("Biome field: %s | baked %s" % [_label_or_none(biome_source_path), _label_or_none(biome_baked_path)])
	lines.append("Topology field: %s | baked %s" % [_label_or_none(topology_source_path), _label_or_none(topology_baked_path)])
	if terrain_node != null:
		lines.append(_height_block_summary(terrain_node, _height_block_size()))
	lines.append(cache_summary)
	lines.append("Status only. No splat compile or Terrain3D write was run.")
	return "\n".join(lines)


func _procgen_scope_mode_selected(index: int) -> void:
	if _suppress_procgen_target_option_signals:
		return
	if _procgen_scope_option == null or index < 0 or index >= _procgen_scope_option.item_count:
		return
	var scope_mode := String(_procgen_scope_option.get_item_metadata(index)).strip_edges()
	_upsert_active_procgen_target({"scope_mode": scope_mode})
	_invalidate_splat_compile_cache()
	var snapshot := _snapshot()
	_mark_terrain_procgen_dirty(
		String(snapshot.get("active_scene_path", "")).strip_edges(),
		_terrain_path_from_snapshot(snapshot),
		_selected_region_locations(),
		["splat", "grass", "scatter"],
		"Procgen scope changed."
	)
	_queue_bridge_refresh(snapshot, true)


func _active_composite_biome_selected(index: int) -> void:
	if _suppress_procgen_target_option_signals:
		return
	if _composite_biome_option == null or index < 0 or index >= _composite_biome_option.item_count:
		return
	var composite_id := String(_composite_biome_option.get_item_metadata(index)).strip_edges()
	_upsert_active_procgen_target({"active_composite_biome_id": composite_id})
	_invalidate_splat_compile_cache()
	var snapshot := _snapshot()
	_mark_terrain_procgen_dirty(
		String(snapshot.get("active_scene_path", "")).strip_edges(),
		_terrain_path_from_snapshot(snapshot),
		_selected_region_locations(),
		["splat", "grass", "scatter"],
		"Active composite biome changed."
	)
	_queue_bridge_refresh(snapshot, true)


func _biome_generation_preset_selected(index: int) -> void:
	if _suppress_biome_preset_signal:
		return
	if _biome_preset_option == null or _database_service == null or index < 0 or index >= _biome_preset_option.item_count:
		return
	var preset_id := String(_biome_preset_option.get_item_metadata(index)).strip_edges()
	_invalidate_splat_compile_cache()
	var overrides := {"active_biome_generation_preset_id": preset_id}
	var biome_formula_text := ""
	var topology_formula_text := ""
	if not preset_id.is_empty():
		var repo := BiomeRepositoryScript.new(_database_service)
		var preset := repo.call("get_biome_generation_preset", preset_id) as Dictionary
		if preset.is_empty():
			return
		biome_formula_text = String(preset.get("biome_field_formula_json", ""))
		topology_formula_text = String(preset.get("topology_field_formula_json", ""))
		if not biome_formula_text.strip_edges().is_empty():
			overrides["biome_field_formula_json"] = biome_formula_text
		if not topology_formula_text.strip_edges().is_empty():
			overrides["topology_field_formula_json"] = topology_formula_text
	_upsert_active_procgen_target(overrides)
	if not biome_formula_text.strip_edges().is_empty():
		var biome_controls := _field_controls.get(TerrainProcgenFieldServiceScript.BIOME_FIELD, {})
		var biome_formula_edit := biome_controls.get("formula_edit", null) as TextEdit
		var biome_status := biome_controls.get("status_label", null) as Label
		if biome_formula_edit != null:
			biome_formula_edit.text = biome_formula_text
			_sync_biome_mix_controls_from_formula_text(biome_formula_text)
			_sync_biome_seed_control_from_formula_text(biome_formula_text, false)
		if biome_status != null:
			biome_status.text = "Biome preset loaded into formula controls. Generate or paint when ready."
	if not topology_formula_text.strip_edges().is_empty():
		var topology_controls := _field_controls.get(TerrainProcgenFieldServiceScript.TOPOLOGY_FIELD, {})
		var topology_formula_edit := topology_controls.get("formula_edit", null) as TextEdit
		var topology_status := topology_controls.get("status_label", null) as Label
		if topology_formula_edit != null:
			topology_formula_edit.text = topology_formula_text
		if topology_status != null:
			topology_status.text = "Biome preset loaded into formula controls. Generate or paint when ready."


func _region_list_multi_selected(index: int, selected: bool) -> void:
	if _suppress_region_sync or _region_list == null or index < 0 or index >= _region_list.item_count:
		return
	var metadata: Variant = _region_list.get_item_metadata(index)
	if not (metadata is Dictionary):
		return
	var row := metadata as Dictionary
	var scene_path := String(row.get("scene_path", "")).strip_edges()
	var terrain_path := String(row.get("terrain_path", "")).strip_edges()
	if scene_path.is_empty() or terrain_path.is_empty():
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	var dirty_domains := row.get("dirty_domains", []) if row.has("dirty_domains") else []
	repo.call(
		"upsert_terrain_procgen_region_state",
		scene_path,
		terrain_path,
		int(row.get("region_x", 0)),
		int(row.get("region_y", 0)),
		selected,
		dirty_domains,
		String(row.get("dirty_reason", ""))
	)
	_invalidate_splat_compile_cache()
	_queue_bridge_refresh(_snapshot(), true)


func _select_all_regions_pressed() -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		return
	var regions := _terrain_region_locations(terrain_node)
	var repo := BiomeRepositoryScript.new(_database_service)
	repo.call("set_selected_terrain_procgen_regions", scene_path, terrain_path, regions, true)
	_invalidate_splat_compile_cache()
	_queue_bridge_refresh(snapshot, true)


func _select_dirty_regions_pressed() -> void:
	if _region_list == null:
		return
	_suppress_region_sync = true
	for index in range(_region_list.item_count):
		var metadata: Variant = _region_list.get_item_metadata(index)
		var row: Dictionary = {}
		if metadata is Dictionary:
			row = metadata as Dictionary
		var select_value := bool(row.get("is_dirty", false))
		_region_list.set_item_disabled(index, false)
		if select_value:
			_region_list.select(index, false)
		else:
			_region_list.deselect(index)
	_region_selection_commit_from_ui()
	_suppress_region_sync = false


func _focus_selected_region_pressed() -> void:
	var scope_regions := _selected_region_locations()
	if scope_regions.is_empty():
		return
	var snapshot := _snapshot()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		return
	var first_region: Variant = scope_regions[0]
	if first_region is Vector2i:
		var rect := _terrain_region_world_rect(terrain_node, first_region as Vector2i)
		_focus_editor_camera_on_position(Vector3(rect.position.x + rect.size.x * 0.5, terrain_node.global_position.y + rect.size.x * 0.35, rect.position.y + rect.size.y * 0.5), maxf(rect.size.x, rect.size.y))


func _field_palette_selected(index: int, field_kind: String) -> void:
	var controls := _field_controls.get(field_kind, {})
	var option := controls.get("palette_option", null) as OptionButton
	var canvas := controls.get("canvas", null) as Object
	var editor_window := controls.get("editor_window", null) as AcceptDialog
	if option == null or canvas == null or index < 0 or index >= option.item_count:
		return
	var key := String(option.get_item_metadata(index))
	canvas.set("selected_key", key)
	if editor_window != null:
		editor_window.call("set_selected_key", key)


func _field_brush_changed(value: float, field_kind: String) -> void:
	var controls := _field_controls.get(field_kind, {})
	var canvas := controls.get("canvas", null) as Object
	var editor_window := controls.get("editor_window", null) as AcceptDialog
	if canvas != null:
		canvas.set("brush_radius", int(round(value)))
	if editor_window != null:
		editor_window.call("set_brush_radius", int(round(value)))


func _field_window_key_changed(field_kind: String, key: String) -> void:
	var controls := _field_controls.get(field_kind, {})
	var option := controls.get("palette_option", null) as OptionButton
	if option == null:
		return
	var normalized := key.strip_edges().to_lower()
	for index in range(option.item_count):
		if String(option.get_item_metadata(index)).strip_edges().to_lower() == normalized:
			option.select(index)
			break
	var canvas := controls.get("canvas", null) as Object
	if canvas != null:
		canvas.set("selected_key", key)


func _field_window_brush_changed(field_kind: String, radius: int) -> void:
	var controls := _field_controls.get(field_kind, {})
	var spin := controls.get("brush_spin", null) as SpinBox
	if spin != null:
		spin.value = radius
	var canvas := controls.get("canvas", null) as Object
	if canvas != null:
		canvas.set("brush_radius", radius)


func _field_canvas_image_changed(image: Image, field_kind: String) -> void:
	_set_current_field_image(field_kind, image)
	_invalidate_splat_compile_cache()
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var dirty_domains := ["splat", "grass", "scatter"]
	dirty_domains.push_front("%s_field" % field_kind)
	var controls := _field_controls.get(field_kind, {})
	var status_label := controls.get("status_label", null) as Label
	var canvas := controls.get("canvas", null) as Object
	if canvas != null:
		canvas.call("set_field_image", image)
		canvas.call("set_field_context", _current_scope_field_rect(), _current_scope_region_rects())
	if status_label != null:
		status_label.text = "%s edited in memory. Save or bake when ready." % field_kind.capitalize()
	_schedule_field_dirty_commit(scene_path, terrain_path, _selected_region_locations(), dirty_domains, "%s field edited." % field_kind.capitalize())


func _open_field_editor_pressed(field_kind: String) -> void:
	var controls := _field_controls.get(field_kind, {})
	var editor_window := controls.get("editor_window", null) as AcceptDialog
	if editor_window == null:
		return
	var image := _current_field_image(field_kind)
	editor_window.call("set_field_image", image, _current_scope_field_rect(), _current_scope_region_rects())
	var option := controls.get("palette_option", null) as OptionButton
	if option != null and option.selected >= 0 and option.selected < option.item_count:
		editor_window.call("set_selected_key", String(option.get_item_metadata(option.selected)))
	var brush_spin := controls.get("brush_spin", null) as SpinBox
	if brush_spin != null:
		editor_window.call("set_brush_radius", int(round(brush_spin.value)))
	editor_window.call("popup_field_editor")


func _reload_field_pressed(field_kind: String) -> void:
	var snapshot := _snapshot()
	_invalidate_splat_compile_cache()
	_load_field_image_into_ui(String(snapshot.get("active_scene_path", "")).strip_edges(), _terrain_path_from_snapshot(snapshot), field_kind, true)


func _generate_field_pressed(field_kind: String) -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	var controls := _field_controls.get(field_kind, {})
	var status_label := controls.get("status_label", null) as Label
	if terrain_node == null:
		if status_label != null:
			status_label.text = "%s generation failed: select a Terrain3D target first." % field_kind.capitalize()
		return
	var formula_edit := controls.get("formula_edit", null) as TextEdit
	var service := TerrainProcgenFieldServiceScript.new()
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	var world_rect := scope.get("field_rect", Rect2()) as Rect2
	if world_rect.size.length_squared() <= 0.0001:
		if status_label != null:
			status_label.text = "%s generation failed: current scope is empty." % field_kind.capitalize()
		return
	var params := service.call("parse_formula_json", field_kind, formula_edit.text if formula_edit != null else "")
	if field_kind == TerrainProcgenFieldServiceScript.BIOME_FIELD:
		params = _apply_live_biome_generator_params(params)
		var next_seed := _current_biome_seed_value(int(params.get("seed", 21005)))
		if not _biome_seed_dirty:
			next_seed = _next_biome_generation_seed()
			_set_biome_seed_ui_value(next_seed, false)
		else:
			_set_biome_seed_ui_value(next_seed, false)
		params["seed"] = next_seed
		if formula_edit != null:
			formula_edit.text = JSON.stringify(params, "\t")
	var image := service.call("generate_formula_field", field_kind, world_rect, terrain_node, _recommended_field_image_size(), params)
	if image == null or image.is_empty():
		if status_label != null:
			status_label.text = "%s generation failed: field service returned no image." % field_kind.capitalize()
		return
	_invalidate_splat_compile_cache()
	_set_current_field_image(field_kind, image)
	var canvas := controls.get("canvas", null) as Object
	if canvas != null:
		canvas.call("set_field_context", _current_scope_field_rect(), _current_scope_region_rects())
		canvas.call("set_field_image", image)
	var editor_window := controls.get("editor_window", null) as AcceptDialog
	if editor_window != null:
		editor_window.call("set_field_image", image, _current_scope_field_rect(), _current_scope_region_rects())
	var formula_key := "%s_field_formula_json" % field_kind
	var source_key := "%s_field_source_path" % field_kind
	var source_path := String(_active_procgen_target.get(source_key, "")).strip_edges()
	if source_path.is_empty():
		source_path = String(service.call("default_field_path", scene_path, terrain_path, field_kind))
	var save_report := service.call("save_field_image", source_path, image)
	var overrides := {
		formula_key: JSON.stringify(params),
		source_key: source_path,
	}
	var updated_target := _upsert_active_procgen_target(overrides)
	_mark_terrain_procgen_dirty(scene_path, terrain_path, _scope_region_locations(scope), ["%s_field" % field_kind, "splat", "grass", "scatter"], "%s field regenerated from formula." % field_kind.capitalize())
	_refresh_procgen_region_list(_list_region_rows(scene_path, terrain_path), _active_procgen_target)
	_refresh_field_ui(scene_path, terrain_path, updated_target)
	if status_label != null:
		if bool(save_report.get("ok", false)):
			status_label.text = "%s field generated with seed %d and saved to source." % [
				field_kind.capitalize(),
				int(params.get("seed", 21005)),
			]
		else:
			status_label.text = "%s field generated with seed %d, but source save failed: %s" % [
				field_kind.capitalize(),
				int(params.get("seed", 21005)),
				String(save_report.get("error", "Unknown save error.")),
			]


func _field_formula_focus_exited(field_kind: String) -> void:
	var controls := _field_controls.get(field_kind, {})
	var formula_edit := controls.get("formula_edit", null) as TextEdit
	if formula_edit == null:
		return
	var service := TerrainProcgenFieldServiceScript.new()
	var params := service.call("parse_formula_json", field_kind, formula_edit.text)
	var formula_json := JSON.stringify(params, "\t")
	if formula_edit.text != formula_json:
		formula_edit.text = formula_json
	if field_kind == TerrainProcgenFieldServiceScript.BIOME_FIELD:
		_sync_biome_mix_controls_from_formula_text(formula_json)
		_sync_biome_seed_control_from_formula_text(formula_json, true)
	var formula_key := "%s_field_formula_json" % field_kind
	_upsert_active_procgen_target({formula_key: formula_json})


func _save_field_pressed(field_kind: String) -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var field_image := _current_field_image(field_kind)
	if field_image == null:
		return
	var service := TerrainProcgenFieldServiceScript.new()
	var source_key := "%s_field_source_path" % field_kind
	var source_path := String(_active_procgen_target.get(source_key, "")).strip_edges()
	if source_path.is_empty():
		source_path = String(service.call("default_field_path", scene_path, terrain_path, field_kind))
	var save_report := service.call("save_field_image", source_path, field_image)
	var controls := _field_controls.get(field_kind, {})
	var status_label := controls.get("status_label", null) as Label
	if bool(save_report.get("ok", false)):
		_upsert_active_procgen_target({source_key: source_path})
		if status_label != null:
			status_label.text = "%s saved." % field_kind.capitalize()
	else:
		if status_label != null:
			status_label.text = "%s field save failed: %s" % [field_kind.capitalize(), String(save_report.get("error", "Unknown save error."))]
	_refresh_field_ui(scene_path, terrain_path, _active_procgen_target)


func _bake_field_pressed(field_kind: String) -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var field_image := _current_field_image(field_kind)
	if field_image == null:
		return
	var service := TerrainProcgenFieldServiceScript.new()
	var baked_key := "%s_field_baked_path" % field_kind
	var baked_path := String(_active_procgen_target.get(baked_key, "")).strip_edges()
	if baked_path.is_empty():
		baked_path = String(service.call("default_baked_field_path", scene_path, terrain_path, field_kind))
	var bake_report := service.call("save_field_image", baked_path, field_image)
	var controls := _field_controls.get(field_kind, {})
	var status_label := controls.get("status_label", null) as Label
	if bool(bake_report.get("ok", false)):
		_upsert_active_procgen_target({baked_key: baked_path})
		if status_label != null:
			status_label.text = "%s baked." % field_kind.capitalize()
	else:
		if status_label != null:
			status_label.text = "%s field bake failed: %s" % [field_kind.capitalize(), String(bake_report.get("error", "Unknown bake error."))]
	_refresh_field_ui(scene_path, terrain_path, _active_procgen_target)


func _ensure_procgen_target(scene_path: String, terrain_path: String) -> Dictionary:
	if _database_service == null or scene_path.is_empty() or terrain_path.is_empty():
		return {}
	var repo := BiomeRepositoryScript.new(_database_service)
	var target: Dictionary = repo.call("get_terrain_procgen_target", scene_path, terrain_path)
	if not target.is_empty():
		return target
	var service := TerrainProcgenFieldServiceScript.new()
	repo.call(
		"upsert_terrain_procgen_target",
		scene_path,
		terrain_path,
		"",
		PROCGEN_SCOPE_SELECTED_REGIONS,
		"image",
		"",
		1,
		0.0,
		64.0,
		0,
		2,
		0.0,
		false,
		32.0,
		0.15,
		"preset_full_world",
		"formula",
		String(service.call("default_field_path", scene_path, terrain_path, TerrainProcgenFieldServiceScript.BIOME_FIELD)),
		String(service.call("default_baked_field_path", scene_path, terrain_path, TerrainProcgenFieldServiceScript.BIOME_FIELD)),
		String(service.call("default_formula_json", TerrainProcgenFieldServiceScript.BIOME_FIELD)),
		"formula",
		String(service.call("default_field_path", scene_path, terrain_path, TerrainProcgenFieldServiceScript.TOPOLOGY_FIELD)),
		String(service.call("default_baked_field_path", scene_path, terrain_path, TerrainProcgenFieldServiceScript.TOPOLOGY_FIELD)),
		String(service.call("default_formula_json", TerrainProcgenFieldServiceScript.TOPOLOGY_FIELD)),
		String(service.call("default_derived_mask_path", scene_path, terrain_path, "wet")),
		String(service.call("default_derived_mask_path", scene_path, terrain_path, "underwater")),
		String(service.call("default_derived_mask_path", scene_path, terrain_path, "rock")),
		String(service.call("default_derived_mask_path", scene_path, terrain_path, "snow")),
		String(service.call("default_derived_mask_path", scene_path, terrain_path, "shoreline")),
		String(service.call("default_derived_mask_path", scene_path, terrain_path, "cliff_candidate")),
		"",
		true,
		true,
		true,
		true,
		1.0,
		1.0,
		1.0,
		1.0,
		"Terrain procgen target initialized from authoring bridge."
	)
	return repo.call("get_terrain_procgen_target", scene_path, terrain_path)


func _upsert_active_procgen_target(overrides: Dictionary = {}) -> Dictionary:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	if scene_path.is_empty() or terrain_path.is_empty():
		return {}
	var current := _ensure_procgen_target(scene_path, terrain_path)
	if current.is_empty():
		return {}
	for key in overrides.keys():
		current[key] = overrides[key]
	var repo := BiomeRepositoryScript.new(_database_service)
	repo.call(
		"upsert_terrain_procgen_target",
		scene_path,
		terrain_path,
		String(current.get("active_composite_biome_id", "")),
		String(current.get("scope_mode", PROCGEN_SCOPE_SELECTED_REGIONS)),
		String(current.get("height_field_mode", "image")),
		String(current.get("height_field_source_path", "")),
		clampi(int(current.get("height_block_size_regions", 1)), 1, 10),
		float(current.get("height_min_meters", 0.0)),
		float(current.get("height_max_meters", 64.0)),
		clampi(int(current.get("height_blur_radius", 0)), 0, 16),
		clampi(int(current.get("weight_blur_radius", 2)), 0, 12),
		clampf(float(current.get("weight_relax_strength", 0.0)), 0.0, 1.0),
		bool(current.get("emit_rock_splat", false)),
		clampf(float(current.get("water_edge_max_slope", 32.0)), 0.0, 90.0),
		clampf(float(current.get("underwater_rock_mix", 0.15)), 0.0, 1.0),
		String(current.get("active_biome_generation_preset_id", "")),
		String(current.get("biome_field_mode", "formula")),
		String(current.get("biome_field_source_path", "")),
		String(current.get("biome_field_baked_path", "")),
		current.get("biome_field_formula_json", "{}"),
		String(current.get("topology_field_mode", "formula")),
		String(current.get("topology_field_source_path", "")),
		String(current.get("topology_field_baked_path", "")),
		current.get("topology_field_formula_json", "{}"),
		String(current.get("derived_wet_mask_path", "")),
		String(current.get("derived_underwater_mask_path", "")),
		String(current.get("derived_rock_mask_path", "")),
		String(current.get("derived_snow_mask_path", "")),
		String(current.get("derived_shoreline_mask_path", "")),
		String(current.get("derived_cliff_candidate_mask_path", "")),
		String(current.get("density_mask_path", "")),
		bool(current.get("runtime_grass_enabled", true)),
		bool(current.get("rock_pass_enabled", true)),
		bool(current.get("tree_pass_enabled", true)),
		bool(current.get("ground_foliage_pass_enabled", true)),
		maxf(float(current.get("runtime_grass_density_scale", 1.0)), 0.0),
		maxf(float(current.get("rock_pass_density_scale", 1.0)), 0.0),
		maxf(float(current.get("tree_pass_density_scale", 1.0)), 0.0),
		maxf(float(current.get("ground_foliage_density_scale", 1.0)), 0.0),
		String(current.get("notes", ""))
	)
	_active_procgen_target = repo.call("get_terrain_procgen_target", scene_path, terrain_path)
	return _active_procgen_target


func _sync_and_list_procgen_regions(scene_path: String, terrain_path: String, terrain_node: Node3D) -> Array:
	if _database_service == null or scene_path.is_empty() or terrain_path.is_empty() or terrain_node == null:
		return []
	var repo := BiomeRepositoryScript.new(_database_service)
	repo.call("sync_terrain_procgen_regions", scene_path, terrain_path, _terrain_region_locations(terrain_node), true)
	return repo.call("list_terrain_procgen_region_state", scene_path, terrain_path)


func _refresh_procgen_target_options(scene_path: String, terrain_path: String, procgen_target: Dictionary) -> void:
	_suppress_procgen_target_option_signals = true
	if _procgen_scope_option != null:
		var scope_mode := String(procgen_target.get("scope_mode", PROCGEN_SCOPE_SELECTED_REGIONS)).strip_edges()
		for index in range(_procgen_scope_option.item_count):
			if String(_procgen_scope_option.get_item_metadata(index)) == scope_mode:
				_procgen_scope_option.select(index)
				break
	_suppress_splat_config_signals = true
	if _weight_blur_spin != null:
		_weight_blur_spin.value = clampi(int(procgen_target.get("weight_blur_radius", 2)), 0, 12)
	if _weight_relax_spin != null:
		_weight_relax_spin.value = clampf(float(procgen_target.get("weight_relax_strength", 0.0)), 0.0, 1.0)
	if _emit_rock_splat_check != null:
		_emit_rock_splat_check.button_pressed = bool(procgen_target.get("emit_rock_splat", false))
	if _water_edge_slope_max_spin != null:
		_water_edge_slope_max_spin.value = clampf(float(procgen_target.get("water_edge_max_slope", 32.0)), 0.0, 90.0)
	if _underwater_rock_mix_spin != null:
		_underwater_rock_mix_spin.value = clampf(float(procgen_target.get("underwater_rock_mix", 0.15)), 0.0, 1.0)
	_suppress_splat_config_signals = false
	_suppress_persistent_pass_signals = true
	if _generate_rocks_check != null:
		_generate_rocks_check.button_pressed = bool(procgen_target.get("rock_pass_enabled", true))
	if _generate_trees_check != null:
		_generate_trees_check.button_pressed = bool(procgen_target.get("tree_pass_enabled", true))
	if _generate_ground_foliage_check != null:
		_generate_ground_foliage_check.button_pressed = bool(procgen_target.get("ground_foliage_pass_enabled", true))
	_suppress_persistent_pass_signals = false
	if _composite_biome_option == null or _database_service == null:
		_suppress_procgen_target_option_signals = false
		return
	_composite_biome_option.clear()
	_composite_biome_option.add_item("<none>")
	_composite_biome_option.set_item_metadata(0, "")
	var repo := BiomeRepositoryScript.new(_database_service)
	var rows: Array = repo.call("list_composite_biomes", 256)
	var selected_id := String(procgen_target.get("active_composite_biome_id", "")).strip_edges()
	var selected_index := 0
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var item_index := _composite_biome_option.item_count
		_composite_biome_option.add_item(String(row.get("display_name", row.get("composite_biome_id", ""))))
		_composite_biome_option.set_item_metadata(item_index, String(row.get("composite_biome_id", "")))
		if String(row.get("composite_biome_id", "")) == selected_id:
			selected_index = item_index
	_composite_biome_option.select(selected_index)
	_suppress_procgen_target_option_signals = false
	_refresh_biome_generation_preset_options(procgen_target)


func _refresh_biome_generation_preset_options(procgen_target: Dictionary) -> void:
	if _biome_preset_option == null or _database_service == null:
		return
	_suppress_biome_preset_signal = true
	var repo := BiomeRepositoryScript.new(_database_service)
	var rows: Array = repo.call("list_biome_generation_presets", 256, true)
	_biome_preset_option.clear()
	_biome_preset_option.add_item("<none>")
	_biome_preset_option.set_item_metadata(0, "")
	var selected_preset_id := String(procgen_target.get("active_biome_generation_preset_id", "")).strip_edges()
	var selected_index := 0
	var default_index := 0
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var item_index := _biome_preset_option.item_count
		var label := String(row.get("display_name", row.get("preset_id", "")))
		if bool(row.get("is_default", false)):
			label += " [default]"
			default_index = item_index
		_biome_preset_option.add_item(label)
		_biome_preset_option.set_item_metadata(item_index, String(row.get("preset_id", "")))
		if String(row.get("preset_id", "")) == selected_preset_id:
			selected_index = item_index
	if selected_preset_id.is_empty() and default_index > 0:
		selected_index = default_index
	_biome_preset_option.select(selected_index)
	_suppress_biome_preset_signal = false


func _refresh_procgen_region_list(region_rows: Array, _procgen_target: Dictionary) -> void:
	if _region_list == null:
		return
	_suppress_region_sync = true
	_region_list.clear()
	for row_any in region_rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var label := "r(%d, %d)" % [int(row.get("region_x", 0)), int(row.get("region_y", 0))]
		var dirty_domains: Array = row.get("dirty_domains", []) if row.has("dirty_domains") else []
		if not dirty_domains.is_empty():
			label = "%s * %s" % [label, ",".join(dirty_domains)]
		var item_index := _region_list.item_count
		_region_list.add_item(label)
		_region_list.set_item_metadata(item_index, row.duplicate(true))
		if bool(row.get("is_selected", false)):
			_region_list.select(item_index, false)
	_suppress_region_sync = false


func _refresh_height_ui(scene_path: String, terrain_path: String, procgen_target: Dictionary, terrain_node: Node3D) -> void:
	if _height_status_label == null or _height_summary_label == null:
		return
	if scene_path.is_empty() or terrain_path.is_empty() or terrain_node == null:
		_height_status_label.text = "Select a Terrain3D target to import a heightmap."
		_height_summary_label.text = ""
		if _height_preview_rect != null:
			_height_preview_rect.texture = null
		return
	var height_range := _terrain_height_range(terrain_node)
	var default_min := float(height_range.x)
	var default_max := float(height_range.y)
	if is_zero_approx(default_min) and is_zero_approx(default_max):
		default_max = 64.0
	_suppress_height_config_signals = true
	if _height_source_path_edit != null:
		_height_source_path_edit.text = String(procgen_target.get("height_field_source_path", ""))
	if _height_block_size_spin != null:
		_height_block_size_spin.value = clampi(int(procgen_target.get("height_block_size_regions", 1)), 1, 10)
	if _height_min_spin != null:
		_height_min_spin.value = float(procgen_target.get("height_min_meters", default_min))
	if _height_max_spin != null:
		_height_max_spin.value = float(procgen_target.get("height_max_meters", default_max))
	if _height_blur_spin != null:
		_height_blur_spin.value = clampi(int(procgen_target.get("height_blur_radius", 0)), 0, 16)
	_suppress_height_config_signals = false
	var source_path := String(procgen_target.get("height_field_source_path", "")).strip_edges()
	_height_status_label.text = "Saved height stays active until Apply Height."
	_height_summary_label.text = "Source: %s\n%s" % [
		_label_or_none(source_path),
		_height_block_summary(terrain_node, _height_block_size()),
	]
	_refresh_height_preview(source_path)


func _refresh_field_ui(scene_path: String, terrain_path: String, procgen_target: Dictionary) -> void:
	for field_kind in [TerrainProcgenFieldServiceScript.BIOME_FIELD, TerrainProcgenFieldServiceScript.TOPOLOGY_FIELD]:
		var controls := _field_controls.get(field_kind, {})
		var status_label := controls.get("status_label", null) as Label
		var formula_edit := controls.get("formula_edit", null) as TextEdit
		var path_label := controls.get("path_label", null) as Label
		var palette_option := controls.get("palette_option", null) as OptionButton
		var canvas := controls.get("canvas", null) as Object
		var brush_spin := controls.get("brush_spin", null) as SpinBox
		var editor_window := controls.get("editor_window", null) as AcceptDialog
		if status_label == null or formula_edit == null or path_label == null or canvas == null:
			continue
		if scene_path.is_empty() or terrain_path.is_empty():
			status_label.text = "Select a Terrain3D target."
			path_label.text = ""
			canvas.call("set_field_image", null)
			canvas.call("set_field_context", Rect2(), [])
			continue
		var formula_key := "%s_field_formula_json" % field_kind
		var stored_formula := String(procgen_target.get(formula_key, TerrainProcgenFieldServiceScript.new().call("default_formula_json", field_kind)))
		if not formula_edit.has_focus() and formula_edit.text != stored_formula:
			formula_edit.text = stored_formula
		if field_kind == TerrainProcgenFieldServiceScript.BIOME_FIELD:
			_sync_biome_mix_controls_from_formula_text(stored_formula)
			_sync_biome_seed_control_from_formula_text(stored_formula, false)
		var source_key := "%s_field_source_path" % field_kind
		var baked_key := "%s_field_baked_path" % field_kind
		path_label.text = "Source: %s\nBaked: %s" % [
			_label_or_none(String(procgen_target.get(source_key, ""))),
			_label_or_none(String(procgen_target.get(baked_key, ""))),
		]
		_load_field_image_into_ui(scene_path, terrain_path, field_kind, false)
		if palette_option != null and palette_option.item_count > 0:
			if palette_option.selected < 0:
				palette_option.select(0)
			var selected_index := clampi(palette_option.selected, 0, palette_option.item_count - 1)
			var selected_key := String(palette_option.get_item_metadata(selected_index))
			if canvas != null:
				canvas.set("selected_key", selected_key)
			if editor_window != null:
				editor_window.call("set_selected_key", selected_key)
		if brush_spin != null and canvas != null:
			canvas.set("brush_radius", int(round(brush_spin.value)))
			if editor_window != null:
				editor_window.call("set_brush_radius", int(round(brush_spin.value)))


func _sync_biome_mix_controls_from_formula_text(formula_text: String) -> void:
	var controls := _field_controls.get(TerrainProcgenFieldServiceScript.BIOME_FIELD, {})
	var cold_mix_spin := controls.get("cold_mix_spin", null) as SpinBox
	var temperate_mix_spin := controls.get("temperate_mix_spin", null) as SpinBox
	var warm_mix_spin := controls.get("warm_mix_spin", null) as SpinBox
	if cold_mix_spin == null or temperate_mix_spin == null or warm_mix_spin == null:
		return
	var params := TerrainProcgenFieldServiceScript.new().call("parse_formula_json", TerrainProcgenFieldServiceScript.BIOME_FIELD, formula_text)
	_suppress_biome_mix_signals = true
	cold_mix_spin.value = maxf(float(params.get("cold_mix", 1.0)), 0.0)
	temperate_mix_spin.value = maxf(float(params.get("temperate_mix", 1.0)), 0.0)
	warm_mix_spin.value = maxf(float(params.get("warm_mix", 1.0)), 0.0)
	if _snow_enabled_check != null:
		_snow_enabled_check.button_pressed = bool(params.get("snow_enabled", true))
	if _snow_line_spin != null:
		_snow_line_spin.value = float(params.get("snow_line", 96.0))
	if _water_edge_enabled_check != null:
		_water_edge_enabled_check.button_pressed = bool(params.get("shore_enabled", true))
	if _water_edge_height_spin != null:
		_water_edge_height_spin.value = maxf(float(params.get("shore_line", WATER_EDGE_HEIGHT_METERS)), 0.0)
	_suppress_biome_mix_signals = false


func _sync_biome_seed_control_from_formula_text(formula_text: String, mark_manual: bool) -> void:
	var seed_spin := _biome_seed_spin()
	if seed_spin == null:
		return
	var params := TerrainProcgenFieldServiceScript.new().call("parse_formula_json", TerrainProcgenFieldServiceScript.BIOME_FIELD, formula_text)
	_set_biome_seed_ui_value(int(params.get("seed", 21005)), mark_manual)


func _load_field_image_into_ui(scene_path: String, terrain_path: String, field_kind: String, force_reload: bool) -> void:
	var controls := _field_controls.get(field_kind, {})
	var canvas := controls.get("canvas", null) as Object
	var status_label := controls.get("status_label", null) as Label
	var editor_window := controls.get("editor_window", null) as AcceptDialog
	if canvas == null:
		return
	var image := _current_field_image(field_kind)
	if image != null and not force_reload:
		canvas.call("set_field_context", _current_scope_field_rect(), _current_scope_region_rects())
		canvas.call("set_field_image", image)
		if editor_window != null:
			editor_window.call("set_field_image", image, _current_scope_field_rect(), _current_scope_region_rects())
		return
	var service := TerrainProcgenFieldServiceScript.new()
	var source_key := "%s_field_source_path" % field_kind
	var baked_key := "%s_field_baked_path" % field_kind
	var source_path := String(_active_procgen_target.get(source_key, "")).strip_edges()
	if source_path.is_empty():
		source_path = String(service.call("default_field_path", scene_path, terrain_path, field_kind))
		_upsert_active_procgen_target({source_key: source_path})
	var load_path := source_path
	var loaded_image := service.call("load_source_image", load_path) as Image
	if loaded_image == null or loaded_image.is_empty():
		var baked_path := String(_active_procgen_target.get(baked_key, "")).strip_edges()
		if not baked_path.is_empty():
			var baked_image := service.call("load_source_image", baked_path) as Image
			if baked_image != null and not baked_image.is_empty():
				load_path = baked_path
				loaded_image = baked_image
				var recovered_source: Dictionary = service.call("save_field_image", source_path, baked_image)
				if bool(recovered_source.get("ok", false)):
					load_path = source_path
	if loaded_image == null or loaded_image.is_empty():
		loaded_image = service.call("make_blank_field_image", field_kind, _recommended_field_image_size())
	else:
		loaded_image = loaded_image.duplicate()
		loaded_image.convert(Image.FORMAT_RGBA8)
	_set_current_field_image(field_kind, loaded_image)
	canvas.call("set_field_context", _current_scope_field_rect(), _current_scope_region_rects())
	canvas.call("set_field_image", loaded_image)
	if editor_window != null:
		editor_window.call("set_field_image", loaded_image, _current_scope_field_rect(), _current_scope_region_rects())
	if status_label != null:
		if load_path == source_path:
			status_label.text = "%s loaded." % field_kind.capitalize()
		else:
			status_label.text = "%s loaded from baked fallback." % field_kind.capitalize()


func _selected_region_locations() -> Array:
	var out: Array = []
	if _region_list == null:
		return out
	for index in range(_region_list.item_count):
		if not _region_list.is_selected(index):
			continue
		var metadata: Variant = _region_list.get_item_metadata(index)
		if metadata is Dictionary:
			var row := metadata as Dictionary
			out.append(Vector2i(int(row.get("region_x", 0)), int(row.get("region_y", 0))))
	return out


func _first_selected_region_location() -> Variant:
	if _region_list == null:
		return null
	for index in range(_region_list.item_count):
		if not _region_list.is_selected(index):
			continue
		var metadata: Variant = _region_list.get_item_metadata(index)
		if metadata is Dictionary:
			var row := metadata as Dictionary
			return Vector2i(int(row.get("region_x", 0)), int(row.get("region_y", 0)))
	return null


func _region_selection_commit_from_ui() -> void:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	if scene_path.is_empty() or terrain_path.is_empty() or _database_service == null:
		return
	var repo := BiomeRepositoryScript.new(_database_service)
	repo.call("set_selected_terrain_procgen_regions", scene_path, terrain_path, _selected_region_locations(), true)
	_invalidate_splat_compile_cache()
	_queue_bridge_refresh(snapshot, true)


func _count_selected_regions(region_rows: Array) -> int:
	var count := 0
	for row_any in region_rows:
		if row_any is Dictionary and bool((row_any as Dictionary).get("is_selected", false)):
			count += 1
	return count


func _list_region_rows(scene_path: String, terrain_path: String) -> Array:
	if _database_service == null or scene_path.is_empty() or terrain_path.is_empty():
		return []
	return BiomeRepositoryScript.new(_database_service).call("list_terrain_procgen_region_state", scene_path, terrain_path)


func _current_field_image(field_kind: String) -> Image:
	return _active_biome_field_image if field_kind == TerrainProcgenFieldServiceScript.BIOME_FIELD else _active_topology_field_image


func _set_current_field_image(field_kind: String, image: Image) -> void:
	if field_kind == TerrainProcgenFieldServiceScript.BIOME_FIELD:
		_active_biome_field_image = image
		_active_biome_field_revision += 1
	else:
		_active_topology_field_image = image
		_active_topology_field_revision += 1


func _field_image_revision_signature() -> String:
	return "b%d|t%d" % [_active_biome_field_revision, _active_topology_field_revision]


func _recommended_field_image_size() -> Vector2i:
	var span := _selected_region_span()
	return TerrainProcgenFieldServiceScript.new().call("recommended_field_image_size", span)


func _selected_region_span() -> Vector2i:
	var regions := _selected_region_locations()
	if regions.is_empty():
		var snapshot := _snapshot()
		var terrain_node := _get_terrain_node(_terrain_path_from_snapshot(snapshot))
		regions = _terrain_region_locations(terrain_node)
	if regions.is_empty():
		return Vector2i.ONE
	var min_x := 2147483647
	var min_y := 2147483647
	var max_x := -2147483648
	var max_y := -2147483648
	for region_any in regions:
		if not (region_any is Vector2i):
			continue
		var region := region_any as Vector2i
		min_x = mini(min_x, region.x)
		min_y = mini(min_y, region.y)
		max_x = maxi(max_x, region.x)
		max_y = maxi(max_y, region.y)
	return Vector2i(maxi(max_x - min_x + 1, 1), maxi(max_y - min_y + 1, 1))


func _current_scope_field_rect() -> Rect2:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		return Rect2()
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	return scope.get("field_rect", Rect2()) as Rect2


func _current_scope_region_rects() -> Array:
	var snapshot := _snapshot()
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		return []
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	var rects: Array = scope.get("rects", [])
	return rects.duplicate(true)


func _schedule_preview_refresh(include_grass_status: bool = false) -> void:
	if _preview_refresh_timer == null:
		return
	_preview_request_serial += 1
	_pending_preview_include_grass_status = _pending_preview_include_grass_status or include_grass_status
	_restart_timer_or_defer(_preview_refresh_timer, &"_deferred_start_preview_refresh_timer")


func _deferred_start_preview_refresh_timer() -> void:
	if _preview_refresh_timer != null and is_inside_tree() and _preview_refresh_timer.is_inside_tree():
		_preview_refresh_timer.stop()
		_preview_refresh_timer.start()


func _on_preview_refresh_timeout() -> void:
	var snapshot := _snapshot()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	var terrain_node := _get_terrain_node(terrain_path)
	if terrain_node == null:
		return
	var include_grass_status := _pending_preview_include_grass_status
	_pending_preview_include_grass_status = false
	var serial := _preview_request_serial
	await _run_lazy_preview_refresh(snapshot, terrain_node, serial)
	if serial != _preview_request_serial:
		return
	if include_grass_status:
		var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
		var grass_report := _build_grass_surface_status(scene_path, terrain_path, terrain_node)
		_scatter_preview_text.text = _build_scatter_preview_text(terrain_path, grass_report)
	_clear_progress()


func _run_lazy_preview_refresh(snapshot: Dictionary, terrain_node: Node3D, serial: int) -> void:
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	var terrain_path := _terrain_path_from_snapshot(snapshot)
	_surface_resolution_cache_key = ""
	_surface_resolution_cache = {}
	var scope := _procgen_scope_descriptor(scene_path, terrain_path, terrain_node)
	var semantic_to_slot := _semantic_to_slot_map(scene_path, terrain_path, terrain_node)
	var supported_semantics := semantic_to_slot.keys()
	var raster_size := _active_procgen_raster_size(terrain_node, scope)
	var preview_stride := maxi(int(ceil(float(maxi(raster_size.x, raster_size.y)) / 160.0)), 1)
	var ordered_rects := _ordered_scope_rects_by_camera(scope)
	if ordered_rects.is_empty():
		_splat_preview_text.text = _format_splat_preview_text(scope, _empty_splat_counts(), preview_stride, "No valid scope rects.")
		return
	var counts := _empty_splat_counts()
	var surface_resolution_context := _surface_resolution_context(scene_path, terrain_path)
	var total_regions := ordered_rects.size()
	var region_index := 0
	for rect_any in ordered_rects:
		if serial != _preview_request_serial:
			return
		if rect_any is Rect2:
			_accumulate_splat_preview_counts_for_rect(
				scene_path,
				terrain_path,
				terrain_node,
				scope,
				rect_any as Rect2,
				preview_stride,
				supported_semantics,
				counts,
				surface_resolution_context
			)
		region_index += 1
		_set_progress("Refreshing procgen preview...", float(region_index) / float(maxi(total_regions, 1)))
		_splat_preview_text.text = _format_splat_preview_text(
			scope,
			counts,
			preview_stride,
			"Lazy preview: updated %d/%d region chunks, prioritizing the camera-nearest chunks first." % [region_index, total_regions]
		)
		await get_tree().process_frame


func _schedule_field_dirty_commit(scene_path: String, terrain_path: String, regions: Array, domains: Array, reason: String) -> void:
	if scene_path.is_empty() or terrain_path.is_empty():
		return
	_pending_dirty_scene_path = scene_path
	_pending_dirty_terrain_path = terrain_path
	_pending_dirty_regions = regions.duplicate(true)
	for domain_any in domains:
		var domain := String(domain_any).strip_edges()
		if domain.is_empty():
			continue
		_pending_dirty_domains[domain] = true
	_pending_dirty_reason = reason
	if _dirty_commit_timer == null:
		_on_dirty_commit_timeout()
		return
	_restart_timer_or_defer(_dirty_commit_timer, &"_deferred_start_dirty_commit_timer")


func _deferred_start_dirty_commit_timer() -> void:
	if _dirty_commit_timer != null and is_inside_tree() and _dirty_commit_timer.is_inside_tree():
		_dirty_commit_timer.stop()
		_dirty_commit_timer.start()


func _restart_timer_or_defer(timer: Timer, deferred_method: StringName) -> void:
	if timer == null:
		return
	if not is_inside_tree() or not timer.is_inside_tree():
		call_deferred(deferred_method)
		return
	timer.stop()
	timer.start()


func _on_dirty_commit_timeout() -> void:
	if _pending_dirty_scene_path.is_empty() or _pending_dirty_terrain_path.is_empty() or _pending_dirty_domains.is_empty():
		return
	var domains: Array = []
	for domain in _pending_dirty_domains.keys():
		domains.append(domain)
	_mark_terrain_procgen_dirty(
		_pending_dirty_scene_path,
		_pending_dirty_terrain_path,
		_pending_dirty_regions,
		domains,
		_pending_dirty_reason
	)
	_refresh_procgen_region_list(_list_region_rows(_pending_dirty_scene_path, _pending_dirty_terrain_path), _active_procgen_target)
	_pending_dirty_scene_path = ""
	_pending_dirty_terrain_path = ""
	_pending_dirty_regions = []
	_pending_dirty_domains.clear()
	_pending_dirty_reason = ""


func _set_progress(message: String, fraction: float) -> void:
	var decorated_message := message
	if not _progress_context_label.is_empty():
		decorated_message = "%s | %s" % [message, _progress_context_label]
	if _progress_label != null:
		_progress_label.text = decorated_message
		_progress_label.visible = not decorated_message.strip_edges().is_empty()
	if _progress_bar != null:
		_progress_bar.value = clampf(fraction, 0.0, 1.0)
		_progress_bar.visible = true


func _clear_progress() -> void:
	_progress_context_label = ""
	if _progress_label != null:
		_progress_label.text = ""
		_progress_label.visible = false
	if _progress_bar != null:
		_progress_bar.value = 0.0
		_progress_bar.visible = false


func _procgen_scope_descriptor(scene_path: String, terrain_path: String, terrain_node: Node3D) -> Dictionary:
	var mode := String(_active_procgen_target.get("scope_mode", PROCGEN_SCOPE_SELECTED_REGIONS)).strip_edges()
	if _procgen_scope_option != null and _procgen_scope_option.selected >= 0 and _procgen_scope_option.selected < _procgen_scope_option.item_count:
		mode = String(_procgen_scope_option.get_item_metadata(_procgen_scope_option.selected))
	var scope := {"mode": mode, "rects": [], "region_locations": [], "summary": "", "field_rect": Rect2(), "selected_region_count": 0, "merged_rect_count": 0}
	if terrain_node == null:
		return scope
	var rects: Array = []
	var region_locations: Array = []
	if mode == PROCGEN_SCOPE_CAMERA_AREA:
		var camera_rect := _camera_area_rect(terrain_node)
		rects.append(camera_rect)
		scope["summary"] = "camera area %.1fm x %.1fm" % [camera_rect.size.x, camera_rect.size.y]
		var region_rows := _list_region_rows(scene_path, terrain_path)
		for row_any in region_rows:
			if row_any is Dictionary and bool((row_any as Dictionary).get("is_selected", false)):
				region_locations.append(Vector2i(int((row_any as Dictionary).get("region_x", 0)), int((row_any as Dictionary).get("region_y", 0))))
	else:
		var rows := _list_region_rows(scene_path, terrain_path)
		if rows.is_empty():
			rows = _sync_and_list_procgen_regions(scene_path, terrain_path, terrain_node)
		for row_any in rows:
			if not (row_any is Dictionary):
				continue
			var row := row_any as Dictionary
			if not bool(row.get("is_selected", false)):
				continue
			var region := Vector2i(int(row.get("region_x", 0)), int(row.get("region_y", 0)))
			region_locations.append(region)
			rects.append(_terrain_region_world_rect(terrain_node, region))
		if rects.is_empty():
			for region in _terrain_region_locations(terrain_node):
				if region is Vector2i:
					region_locations.append(region)
		rects = _merge_scope_region_world_rects(terrain_node, region_locations)
		if rects.is_empty():
			for region_any in region_locations:
				if region_any is Vector2i:
					rects.append(_terrain_region_world_rect(terrain_node, region_any as Vector2i))
		scope["summary"] = "%d selected region(s), %d merged rect(s)" % [region_locations.size(), rects.size()]
	scope["rects"] = rects
	scope["region_locations"] = region_locations
	scope["field_rect"] = _world_rect_union(rects)
	scope["selected_region_count"] = region_locations.size()
	scope["merged_rect_count"] = rects.size()
	return scope


func _scope_region_locations(scope: Dictionary) -> Array:
	return scope.get("region_locations", []) as Array


func _ordered_scope_work_items(scope: Dictionary, terrain_node: Node3D) -> Array:
	var ordered_rects := _ordered_scope_apply_rects(scope, terrain_node)
	var rect_to_region := {}
	for region_any in _scope_region_locations(scope):
		if not (region_any is Vector2i):
			continue
		var region := region_any as Vector2i
		rect_to_region[_rect2_signature(_terrain_region_world_rect(terrain_node, region))] = region
	var work_items: Array = []
	var order_index := 0
	for rect_any in ordered_rects:
		if not (rect_any is Rect2):
			continue
		var rect := rect_any as Rect2
		var item := {
			"region_rect": rect,
			"camera_order": order_index,
		}
		var signature := _rect2_signature(rect)
		if rect_to_region.has(signature):
			item["region_location"] = rect_to_region.get(signature)
		work_items.append(item)
		order_index += 1
	return work_items


func _work_item_progress_label(work_item: Dictionary, index: int, total: int) -> String:
	var label := "Region %d/%d" % [index + 1, maxi(total, 1)]
	var region_any: Variant = work_item.get("region_location", null)
	if region_any is Vector2i:
		var region := region_any as Vector2i
		label += " (%d,%d)" % [region.x, region.y]
	elif work_item.has("region_rect"):
		var rect_any: Variant = work_item.get("region_rect", Rect2())
		if rect_any is Rect2:
			var rect := rect_any as Rect2
			label += " %.0fm x %.0fm" % [rect.size.x, rect.size.y]
	return label


func _region_locations_label(region_locations: Array, limit: int = 4) -> String:
	if region_locations.is_empty():
		return "no regions"
	var labels := PackedStringArray()
	for region_any in region_locations:
		if not (region_any is Vector2i):
			continue
		var region := region_any as Vector2i
		labels.append("(%d,%d)" % [region.x, region.y])
		if labels.size() >= limit:
			break
	if region_locations.size() > labels.size():
		labels.append("+%d more" % (region_locations.size() - labels.size()))
	return ", ".join(labels)


func _rect2_signature(rect: Rect2) -> String:
	return "%.4f,%.4f,%.4f,%.4f" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y]


func _invalidate_splat_compile_cache() -> void:
	_splat_compile_cache.clear()


func _ordered_scope_apply_rects(scope: Dictionary, terrain_node: Node3D) -> Array:
	var region_rects: Array = []
	for region_any in _scope_region_locations(scope):
		if region_any is Vector2i:
			region_rects.append(_terrain_region_world_rect(terrain_node, region_any as Vector2i))
	if not region_rects.is_empty():
		var region_scope := scope.duplicate(true)
		region_scope["rects"] = region_rects
		return _ordered_scope_rects_by_camera(region_scope)
	return _ordered_scope_rects_by_camera(scope)


func _ordered_scope_rects_by_camera(scope: Dictionary) -> Array:
	var rects: Array = []
	for rect_any in scope.get("rects", []):
		if rect_any is Rect2:
			rects.append(rect_any)
	var camera_position := _current_editor_camera_position()
	rects.sort_custom(func(a: Rect2, b: Rect2) -> bool:
		var ac := Vector3(a.position.x + a.size.x * 0.5, 0.0, a.position.y + a.size.y * 0.5)
		var bc := Vector3(b.position.x + b.size.x * 0.5, 0.0, b.position.y + b.size.y * 0.5)
		return ac.distance_squared_to(camera_position) < bc.distance_squared_to(camera_position)
	)
	return rects


func _merge_scope_region_world_rects(terrain_node: Node3D, region_locations: Array) -> Array:
	if terrain_node == null or region_locations.is_empty():
		return []
	var spans_by_row := {}
	for region_any in region_locations:
		if not (region_any is Vector2i):
			continue
		var region := region_any as Vector2i
		var row_any: Variant = spans_by_row.get(region.y, [])
		var row: Array = row_any if row_any is Array else []
		row.append(region.x)
		spans_by_row[region.y] = row
	var y_values := PackedInt32Array()
	for y_any in spans_by_row.keys():
		y_values.append(int(y_any))
	y_values.sort()
	var active_runs := {}
	var completed_runs: Array = []
	for y in y_values:
		var x_values_any: Variant = spans_by_row.get(y, [])
		var x_values: Array = x_values_any if x_values_any is Array else []
		if x_values.is_empty():
			continue
		var x_coords := PackedInt32Array()
		for x_any in x_values:
			x_coords.append(int(x_any))
		x_coords.sort()
		var row_spans: Array = []
		var span_start := x_coords[0]
		var previous_x := x_coords[0]
		for index in range(1, x_coords.size()):
			var current_x := x_coords[index]
			if current_x == previous_x + 1:
				previous_x = current_x
				continue
			row_spans.append(Vector2i(span_start, previous_x))
			span_start = current_x
			previous_x = current_x
		row_spans.append(Vector2i(span_start, previous_x))
		var next_active_runs := {}
		for span_any in row_spans:
			if not (span_any is Vector2i):
				continue
			var span := span_any as Vector2i
			var key := "%d:%d" % [span.x, span.y]
			if active_runs.has(key):
				var existing_any: Variant = active_runs.get(key, {})
				var existing: Dictionary = existing_any if existing_any is Dictionary else {}
				existing["y_max"] = y
				next_active_runs[key] = existing
			else:
				next_active_runs[key] = {
					"x_min": span.x,
					"x_max": span.y,
					"y_min": y,
					"y_max": y,
				}
		for key_any in active_runs.keys():
			var key := String(key_any)
			if not next_active_runs.has(key):
				var finished_any: Variant = active_runs.get(key, {})
				if finished_any is Dictionary:
					completed_runs.append((finished_any as Dictionary).duplicate(true))
		active_runs = next_active_runs
	for run_any in active_runs.values():
		if run_any is Dictionary:
			completed_runs.append((run_any as Dictionary).duplicate(true))
	var rects: Array = []
	for run_any in completed_runs:
		if not (run_any is Dictionary):
			continue
		var run := run_any as Dictionary
		var x_min := int(run.get("x_min", 0))
		var x_max := int(run.get("x_max", x_min))
		var y_min := int(run.get("y_min", 0))
		var y_max := int(run.get("y_max", y_min))
		rects.append_array(_tile_scope_run_rects(terrain_node, x_min, x_max, y_min, y_max))
	return rects


func _tile_scope_run_rects(terrain_node: Node3D, x_min: int, x_max: int, y_min: int, y_max: int) -> Array:
	var rects: Array = []
	if terrain_node == null:
		return rects
	var max_regions_per_side := maxi(SPLAT_MAX_MERGED_REGIONS_PER_SIDE, 1)
	for tile_y in range(y_min, y_max + 1, max_regions_per_side):
		for tile_x in range(x_min, x_max + 1, max_regions_per_side):
			var tile_x_max := mini(tile_x + max_regions_per_side - 1, x_max)
			var tile_y_max := mini(tile_y + max_regions_per_side - 1, y_max)
			var region_rect := _terrain_region_world_rect(terrain_node, Vector2i(tile_x, tile_y))
			var region_size := region_rect.size
			rects.append(Rect2(
				region_rect.position,
				Vector2(
					region_size.x * float(tile_x_max - tile_x + 1),
					region_size.y * float(tile_y_max - tile_y + 1)
				)
			))
	return rects


func _procgen_scope_sample_points(scope: Dictionary, spacing: float) -> Array:
	var out: Array = []
	var seen := {}
	for rect_any in scope.get("rects", []):
		if not (rect_any is Rect2):
			continue
		var rect := rect_any as Rect2
		var x_count := int(floor(rect.size.x / spacing)) + 1
		var y_count := int(floor(rect.size.y / spacing)) + 1
		for xi in range(maxi(x_count, 1)):
			var u := float(xi) / float(maxi(x_count - 1, 1))
			for yi in range(maxi(y_count, 1)):
				var v := float(yi) / float(maxi(y_count - 1, 1))
				var x := rect.position.x + rect.size.x * u
				var z := rect.position.y + rect.size.y * v
				var key := "%0.3f:%0.3f" % [x, z]
				if seen.has(key):
					continue
				seen[key] = true
				out.append(Vector3(x, 0.0, z))
	return out


func _terrain_sample_runtime_context(
	scene_path: String,
	terrain_path: String,
	terrain_node: Node3D,
	scope: Dictionary,
	include_terrain_semantic: bool = false
) -> Dictionary:
	return {
		"slot_map": _semantic_slot_map(scene_path, terrain_path, terrain_node),
		"field_rect": scope.get("field_rect", Rect2()) as Rect2,
		"sample_field_rect": scope.get("sample_field_rect", scope.get("field_rect", Rect2())) as Rect2,
		"biome_image": _current_field_image(TerrainProcgenFieldServiceScript.BIOME_FIELD),
		"topology_image": _current_field_image(TerrainProcgenFieldServiceScript.TOPOLOGY_FIELD),
		"environment_scalars": _current_environment_scalars(),
		"water_surfaces": [],
		"include_terrain_semantic": include_terrain_semantic,
	}


func _terrain_sample_metrics(scene_path: String, terrain_path: String, terrain_node: Node3D, scope: Dictionary, world_position: Vector3, water_surfaces: Array = [], runtime_context: Dictionary = {}) -> Dictionary:
	if terrain_node == null:
		return {"valid": false}
	var effective_context := runtime_context
	if effective_context.is_empty():
		effective_context = _terrain_sample_runtime_context(scene_path, terrain_path, terrain_node, scope, true)
		effective_context["water_surfaces"] = water_surfaces
	elif effective_context.get("water_surfaces", []).is_empty() and not water_surfaces.is_empty():
		effective_context["water_surfaces"] = water_surfaces
	var slot_map := effective_context.get("slot_map", {}) as Dictionary
	var sample := _terrain_sample_at(
		terrain_node,
		world_position,
		slot_map,
		bool(effective_context.get("include_terrain_semantic", false))
	)
	if sample.is_empty():
		return {"valid": false}
	var field_rect := effective_context.get("sample_field_rect", effective_context.get("field_rect", scope.get("field_rect", Rect2()))) as Rect2
	var biome_image := effective_context.get("biome_image", _current_field_image(TerrainProcgenFieldServiceScript.BIOME_FIELD)) as Image
	var topology_image := effective_context.get("topology_image", _current_field_image(TerrainProcgenFieldServiceScript.TOPOLOGY_FIELD)) as Image
	var biome_weights: Dictionary = _field_service.call("sample_key_weights", TerrainProcgenFieldServiceScript.BIOME_FIELD, biome_image, field_rect, world_position)
	var topology_weights: Dictionary = _field_service.call("sample_key_weights", TerrainProcgenFieldServiceScript.TOPOLOGY_FIELD, topology_image, field_rect, world_position)
	var biome_key := _dominant_weight_key(biome_weights, "grassland")
	var topology_key := _dominant_weight_key(topology_weights, "none")
	var sample_position := sample.get("position", world_position) as Vector3
	var effective_water_surfaces := effective_context.get("water_surfaces", water_surfaces) as Array
	var water_surface_height := _water_surface_height_at(sample_position, effective_water_surfaces)
	return {
		"valid": true,
		"position": sample_position,
		"height": float(sample_position.y),
		"normal": sample.get("normal", Vector3.UP),
		"slope": float(sample.get("slope", 0.0)),
		"terrain_semantic": String(sample.get("semantic_surface", "")),
		"biome_key": biome_key,
		"biome_weights": biome_weights,
		"topology_key": topology_key,
		"topology_weights": topology_weights,
		"environment_scalars": effective_context.get("environment_scalars", _current_environment_scalars()),
		"water_surface_height": water_surface_height,
	}


func _collect_water_surface_bounds(scene_root: Node) -> Array:
	var out: Array = []
	if scene_root == null:
		return out
	var stack: Array = [scene_root]
	while not stack.is_empty():
		var node_any: Variant = stack.pop_back()
		var node: Node = node_any as Node
		if node == null:
			continue
		if node.get_script() == WaterSurfaceControllerScript:
			var water_surface := _water_surface_entry_from_controller(node)
			if not water_surface.is_empty():
				out.append(water_surface)
		for child_any: Variant in node.get_children():
			var child: Node = child_any as Node
			if child != null:
				stack.append(child)
	return out


func _water_surface_entry_from_controller(controller: Node) -> Dictionary:
	var mesh_instance := _resolve_water_surface_mesh(controller)
	if mesh_instance == null or mesh_instance.mesh == null:
		return {}
	var local_aabb := mesh_instance.mesh.get_aabb()
	var corners := [
		local_aabb.position,
		local_aabb.position + Vector3(local_aabb.size.x, 0.0, 0.0),
		local_aabb.position + Vector3(0.0, 0.0, local_aabb.size.z),
		local_aabb.position + Vector3(local_aabb.size.x, 0.0, local_aabb.size.z),
	]
	var min_x := INF
	var min_z := INF
	var max_x := -INF
	var max_z := -INF
	for corner_any in corners:
		var corner := corner_any as Vector3
		var world_corner := mesh_instance.to_global(corner)
		min_x = minf(min_x, world_corner.x)
		min_z = minf(min_z, world_corner.z)
		max_x = maxf(max_x, world_corner.x)
		max_z = maxf(max_z, world_corner.z)
	if not is_finite(min_x) or not is_finite(min_z) or not is_finite(max_x) or not is_finite(max_z):
		return {}
	return {
		"height": mesh_instance.global_position.y,
		"rect": Rect2(Vector2(min_x, min_z), Vector2(maxf(max_x - min_x, 0.001), maxf(max_z - min_z, 0.001))),
	}


func _resolve_water_surface_mesh(controller: Node) -> MeshInstance3D:
	if controller == null:
		return null
	var target_path_any: Variant = controller.get("target_mesh_path")
	if target_path_any is NodePath and not (target_path_any as NodePath).is_empty():
		var explicit_target := controller.get_node_or_null(target_path_any as NodePath) as MeshInstance3D
		if explicit_target != null:
			return explicit_target
	if controller is MeshInstance3D:
		return controller as MeshInstance3D
	var parent_mesh := controller.get_parent() as MeshInstance3D
	if parent_mesh != null:
		return parent_mesh
	for child_any: Variant in controller.get_children():
		var child_mesh := child_any as MeshInstance3D
		if child_mesh != null:
			return child_mesh
	return null


func _water_surface_height_at(world_position: Vector3, water_surfaces: Array) -> float:
	var best_height := -INF
	for surface_any in water_surfaces:
		if not (surface_any is Dictionary):
			continue
		var surface := surface_any as Dictionary
		var rect := surface.get("rect", Rect2()) as Rect2
		if rect.has_point(Vector2(world_position.x, world_position.z)):
			best_height = maxf(best_height, float(surface.get("height", -INF)))
	return best_height


func _current_environment_scalars() -> Dictionary:
	var composite_id := String(_active_procgen_target.get("active_composite_biome_id", "")).strip_edges()
	if composite_id.is_empty() or _database_service == null:
		return _current_biome_formula_dict()
	var repo := BiomeRepositoryScript.new(_database_service)
	var row := repo.call("get_composite_biome", composite_id)
	var parsed := JSON.parse_string(String(row.get("environment_scalars_json", "{}")))
	var scalars: Dictionary = parsed.duplicate(true) if parsed is Dictionary else {}
	for key in _current_biome_formula_dict().keys():
		if not scalars.has(key):
			scalars[key] = _current_biome_formula_dict()[key]
	return scalars


func _current_biome_formula_dict() -> Dictionary:
	var controls := _field_controls.get(TerrainProcgenFieldServiceScript.BIOME_FIELD, {})
	var formula_edit := controls.get("formula_edit", null) as TextEdit
	return _field_service.call("parse_formula_json", TerrainProcgenFieldServiceScript.BIOME_FIELD, formula_edit.text if formula_edit != null else "")


func _dominant_weight_key(weights: Dictionary, fallback: String) -> String:
	var best_key := fallback
	var best_weight := -1.0
	for key_any in weights.keys():
		var key := String(key_any)
		var weight := float(weights.get(key_any, 0.0))
		if weight > best_weight:
			best_weight = weight
			best_key = key
	return best_key


func _terrain_region_world_size(terrain_node: Node3D) -> float:
	if terrain_node == null:
		return 0.0
	var region_size := float(terrain_node.call("get_region_size")) if terrain_node.has_method("get_region_size") else 0.0
	var vertex_spacing := _terrain_vertex_spacing(terrain_node)
	return region_size * vertex_spacing


func _terrain_vertex_spacing(terrain_node: Node3D) -> float:
	if terrain_node == null:
		return 1.0
	return float(terrain_node.call("get_vertex_spacing")) if terrain_node.has_method("get_vertex_spacing") else 1.0


func _terrain_region_locations(terrain_node: Node3D) -> Array:
	var out: Array = []
	if terrain_node == null:
		return out
	var data := terrain_node.get("data") as Object
	if data != null and data.has_method("get_region_locations"):
		var region_locations: Variant = data.call("get_region_locations")
		if region_locations is Array:
			for region_any in region_locations:
				if region_any is Vector2i:
					out.append(region_any)
				elif region_any is Vector2:
					out.append(Vector2i(int(round((region_any as Vector2).x)), int(round((region_any as Vector2).y))))
	return out


func _terrain_region_world_rect(terrain_node: Node3D, region: Vector2i) -> Rect2:
	var region_size := _terrain_region_world_size(terrain_node)
	var world_origin := terrain_node.to_global(Vector3(float(region.x) * region_size, 0.0, float(region.y) * region_size))
	return Rect2(Vector2(world_origin.x, world_origin.z), Vector2(region_size, region_size))


func _camera_area_rect(terrain_node: Node3D) -> Rect2:
	var center := _current_editor_camera_position()
	if not center.is_finite():
		center = terrain_node.global_position
	var size := maxf(16.0, _area_size_spin.value if _area_size_spin != null else 256.0)
	return Rect2(Vector2(center.x - size * 0.5, center.z - size * 0.5), Vector2(size, size))


func _world_rect_union(rects: Array) -> Rect2:
	if rects.is_empty():
		return Rect2()
	var first := rects[0] as Rect2
	var min_x := first.position.x
	var min_y := first.position.y
	var max_x := first.position.x + first.size.x
	var max_y := first.position.y + first.size.y
	for rect_any in rects:
		if not (rect_any is Rect2):
			continue
		var rect := rect_any as Rect2
		min_x = minf(min_x, rect.position.x)
		min_y = minf(min_y, rect.position.y)
		max_x = maxf(max_x, rect.position.x + rect.size.x)
		max_y = maxf(max_y, rect.position.y + rect.size.y)
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))


func _current_editor_camera_position() -> Vector3:
	var viewport: SubViewport = EditorInterface.get_editor_viewport_3d(0)
	if viewport == null:
		return Vector3(INF, INF, INF)
	var camera := viewport.get_camera_3d()
	return camera.global_position if camera != null else Vector3(INF, INF, INF)


func _focus_editor_camera_on_position(world_position: Vector3, area_size: float = 128.0) -> void:
	var viewport: SubViewport = EditorInterface.get_editor_viewport_3d(0)
	if viewport == null:
		return
	var camera := viewport.get_camera_3d()
	if camera == null:
		return
	var view_dir := -camera.global_transform.basis.z.normalized()
	var distance := maxf(24.0, area_size * 0.9)
	camera.global_position = world_position - view_dir * distance
	camera.look_at(world_position, Vector3.UP)


func _mark_terrain_procgen_dirty(scene_path: String, terrain_path: String, regions: Array, domains: Array, reason: String) -> void:
	if _database_service == null or scene_path.is_empty() or terrain_path.is_empty():
		return
	BiomeRepositoryScript.new(_database_service).call("mark_terrain_procgen_region_dirty_domains", scene_path, terrain_path, regions, domains, reason)


func _clear_terrain_procgen_dirty(scene_path: String, terrain_path: String, regions: Array, domains: Array) -> void:
	if _database_service == null or scene_path.is_empty() or terrain_path.is_empty():
		return
	BiomeRepositoryScript.new(_database_service).call("clear_terrain_procgen_region_dirty_domains", scene_path, terrain_path, regions, domains, "")


func _terrain_region_count(terrain_node: Node3D) -> int:
	var data := terrain_node.get("data") as Object
	if data == null:
		return 0
	if data.has_method("get_region_count"):
		return int(data.call("get_region_count"))
	if data.has_method("get_regions_active"):
		var regions: Variant = data.call("get_regions_active")
		if regions is Array:
			return (regions as Array).size()
	return 0


func _terrain_texture_slot_count(terrain_node: Node3D) -> int:
	var assets: Object = null
	if terrain_node.has_method("get_assets"):
		assets = terrain_node.call("get_assets") as Object
	elif _object_has_property(terrain_node, &"assets"):
		assets = terrain_node.get("assets") as Object
	if assets != null and assets.has_method("get_texture_count"):
		return int(assets.call("get_texture_count"))
	return 0


func _terrain_normal_at(terrain_node: Node3D, world_position: Vector3) -> Vector3:
	var data := terrain_node.get("data") as Object
	if data == null or not data.has_method("get_height"):
		return Vector3.ZERO
	var height_variant: Variant = data.call("get_height", world_position)
	if typeof(height_variant) != TYPE_FLOAT and typeof(height_variant) != TYPE_INT:
		return Vector3.ZERO
	if is_nan(float(height_variant)):
		return Vector3.ZERO
	if data.has_method("get_normal"):
		var normal_variant: Variant = data.call("get_normal", world_position)
		if normal_variant is Vector3:
			return normal_variant as Vector3
	return Vector3.UP


func _get_terrain_node(terrain_path: String) -> Node3D:
	var scene_root := _edited_scene_root()
	if scene_root == null or terrain_path.strip_edges().is_empty():
		return null
	var node := scene_root.get_node_or_null(NodePath(terrain_path.strip_edges()))
	if node is Node3D and _is_terrain_node(node):
		return node as Node3D
	return null


func _is_terrain_node(node: Node) -> bool:
	return node != null and (node.get_class() == "Terrain3D" or node.is_class("Terrain3D"))


func _edited_scene_root() -> Node:
	return _editor_interface.get_edited_scene_root() if _editor_interface != null else null


func _get_autoload_node(path: NodePath) -> Node:
	var tree: SceneTree = get_tree()
	if tree == null:
		var main_loop: MainLoop = Engine.get_main_loop()
		if main_loop is SceneTree:
			tree = main_loop as SceneTree
	if tree == null or tree.root == null:
		return null
	var root_relative_path := String(path)
	if root_relative_path.begins_with("/root/"):
		root_relative_path = root_relative_path.trim_prefix("/root/")
	elif root_relative_path == "/root":
		return tree.root
	if root_relative_path.is_empty():
		return tree.root
	return tree.root.get_node_or_null(NodePath(root_relative_path))


func _snapshot() -> Dictionary:
	return _context.call("as_dictionary") if _context != null and _context.has_method("as_dictionary") else {}


func _terrain_path_from_snapshot(snapshot: Dictionary) -> String:
	var picked_path := String(snapshot.get("picked_terrain_target_path", "")).strip_edges()
	if not picked_path.is_empty():
		return picked_path
	var selected_path := String(snapshot.get("selected_terrain_target_path", "")).strip_edges()
	if not selected_path.is_empty():
		return selected_path
	var primary_path := String(snapshot.get("primary_terrain_target_path", "")).strip_edges()
	if not primary_path.is_empty():
		return primary_path
	var scene_path := String(snapshot.get("active_scene_path", "")).strip_edges()
	if scene_path == _sticky_scene_path:
		return _sticky_terrain_path
	return ""


func _label_or_none(value: String) -> String:
	var normalized := value.strip_edges()
	return normalized if not normalized.is_empty() else "<none>"


func _object_has_property(object: Object, property_name: StringName) -> bool:
	if object == null:
		return false
	for property_any in object.get_property_list():
		if property_any is Dictionary and StringName((property_any as Dictionary).get("name", "")) == property_name:
			return true
	return false
