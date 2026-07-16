@tool
extends EditorPlugin

const STATIC_PACK_PLUGIN_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/static_pack_helper.gd"
const ARRAY_EXTRACT_PLUGIN_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/arraymesh_extract_helper.gd"
const TEXTURE_RESIZE_PLUGIN_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/texture_resize_helper.gd"
const IMAGE_TRANSFORM_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/image_transform_helper.gd"
const TERRAIN3D_IMAGE_IMPORT_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/terrain3d_image_import_helper.gd"
const PIVOT_REASSIGN_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/pivot_reassign_helper.gd"
const MESH_OBJ_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/mesh_obj_helper.gd"
const FBX_ANIM_PERSIST_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/fbx_anim_persist_helper.gd"
const OCCLUSION_PRUNE_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/occlusion_prune_helper.gd"
const SELECT_SAME_MESH_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/select_same_mesh_helper.gd"
const SELECT_INTERSECTING_MESH_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/select_intersecting_mesh_helper.gd"
const MESH_SUBDIVIDE_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/mesh_subdivide_helper.gd"
const MESH_TO_CSG_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/mesh_to_csg_helper.gd"
const MESH_CHUNK_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/mesh_chunk_helper.gd"
const MESH_SLICE_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/mesh_slice_helper.gd"
const MESH_HEIGHTMAP_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/mesh_heightmap_helper.gd"
const TERRAIN_PREFAB_PACK_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/terrain_prefab_pack_helper.gd"
const IMPORT_SIDECAR_CLEANUP_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/import_sidecar_cleanup_helper.gd"
const MISSING_ASSET_RELINK_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/missing_asset_relink_helper.gd"
const MESH_FLIP_NORMALS_HELPER_SCRIPT: String = "res://addons/densetsu_tool_suite/helpers/mesh_flip_normals_helper.gd"
const TERRAIN_BLEND_BAKER_SCRIPT := preload("res://engine3d/tools/TerrainBlendMaterialBaker.gd")
const SELECTED_MESH_TEXTURE_BAKER_SCRIPT: GDScript = preload("res://engine3d/tools/SelectedMeshTextureBaker.gd")
const KITBASH_COMPOSITE_BAKER_SCRIPT: GDScript = preload("res://engine3d/tools/KitbashCompositeBaker.gd")
const ENVIRONMENT_CONTROL_MAP_BAKER_SCRIPT := preload("res://engine3d/tools/EnvironmentControlMapBaker.gd")
const TEXTURE_MAP_GENERATOR_SCRIPT := preload("res://addons/densetsu_texture_maps/texture_map_generator.gd")
const TEXTURE_UPSCALE_NATIVE_SCRIPT := preload("res://engine3d/tools/TextureUpscaleNative.gd")
const TERRAIN_BLEND_SHADER_PATH := "res://assets/materials/templates/terrain_slope_altitude_two_material.gdshader"
const TERRAIN_BLEND_SHADER := preload(TERRAIN_BLEND_SHADER_PATH)
const DISABLED_GIT_TOOL_SCRIPT: String = ""
const DISABLED_RELEASE_REGULAR_SCRIPT: String = ""
const DISABLED_RELEASE_CURRENT_SCENE_SCRIPT: String = ""
const DISABLED_ANIMATION_LIBRARY_REBUILD_SCRIPT: String = ""
const FORCE_SCENE_MATERIAL_FILTER_SCRIPT: String = "res://engine3d/tools/ForceSceneMaterialFiltering.gd"
const DISABLED_OPTIMIZATION_PIPELINE_SCRIPT: String = ""
const DENSETSU_TOOL_MENU_ROOT: String = "Densetsu"
const DEFAULT_REMOTE_URL: String = "ssh://git@example.invalid/owner/project.git"
const MOVE_HELPER_METADATA_SECTION: String = "densetsu_tool_suite"
const MOVE_HELPER_METADATA_KEY_LAST_FOLDER: String = "move_last_folder"

enum ToolMenuId {
	NEW_MAP = 1,
	SPREAD_SELECTED_ON_FLOOR,
	SELECT_SAME_MESH,
	SELECT_INTERSECTING_MESH,
	PRUNE_OCCLUDED,
	PACK_STATIC_MESH,
	PACK_TERRAIN_PREFAB_ROCK_FULL,
	PACK_TERRAIN_PREFAB_ROCK_HALF,
	PACK_TERRAIN_PREFAB_ROCK_CLIFF,
	PACK_TERRAIN_PREFAB_FOLIAGE_TREE,
	PACK_TERRAIN_PREFAB_FOLIAGE_BUSH,
	PACK_TERRAIN_PREFAB_FOLIAGE_SPECIAL,
	PACK_TERRAIN_PREFAB_FOLIAGE_GRASS,
	EXTRACT_ARRAY_PER_FILE,
	EXTRACT_ARRAY_COMMON,
	EXTRACT_MATERIAL_PER_FILE,
	EXTRACT_MATERIAL_COMMON,
	EXTRACT_COMBINED_PER_FILE,
	EXTRACT_COMBINED_COMMON,
	PIVOT_CENTER_MASS,
	PIVOT_CENTER_BOTTOM,
	CONVERT_MESH_RES_TO_OBJ,
	SUBDIVIDE_MESH_TO_OBJ,
	CONVERT_SELECTED_MESH_TO_CSG,
	CHUNK_SELECTED_SCENE_MESH,
	HEIGHTMAP_FROM_SELECTED_SCENE_MESH,
	REPLACE_MESH_REFS_WITH_OBJ,
	REPLACE_MESH_REFS_WITH_OBJ_PROJECT,
	SCALE_SELECTED_MESH_FILES_OVERWRITE_2X,
	SCALE_SELECTED_MESH_FILES_OVERWRITE_10X,
	SCALE_SELECTED_MESH_FILES_OVERWRITE_025X,
	SCALE_SELECTED_MESH_FILES_OVERWRITE_01X,
	FLIP_SELECTED_MESH_FILES_OVERWRITE_H_SIDES,
	FLIP_SELECTED_MESH_FILES_OVERWRITE_H_DEPTH,
	FLIP_SELECTED_MESH_FILES_OVERWRITE_V,
	ROTATE_SELECTED_MESH_FILES_OVERWRITE_X_CW,
	ROTATE_SELECTED_MESH_FILES_OVERWRITE_Y_CW,
	ROTATE_SELECTED_MESH_FILES_OVERWRITE_Z_CW,
	OPEN_TEXTURE_UTILITY,
	RESIZE_OVERWRITE,
	RESIZE_COPY,
	FLIP_IMAGE_H,
	FLIP_IMAGE_V,
	ROTATE_IMAGE_90,
	ROTATE_IMAGE_180,
	ROTATE_IMAGE_270,
	GENERATE_NORMAL_COMPANION_MAP_SINGLE,
	GENERATE_AMBIENT_COMPANION_MAP_SINGLE,
	GENERATE_SPECULAR_COMPANION_MAP_SINGLE,
	GENERATE_DISPLACEMENT_COMPANION_MAP_SINGLE,
	GENERATE_ORM_COMPANION_MAP_SINGLE,
	GENERATE_MISSING_COMPANION_MAPS_SINGLE,
	GENERATE_ALL_COMPANION_MAPS_SINGLE,
	CLEANUP_ORPHAN_COMPANION_MAPS_SINGLE,
	CLEANUP_ALL_COMPANION_MAPS_SINGLE,
	GENERATE_MISSING_COMPANION_MAPS_SELECTED,
	GENERATE_ALL_COMPANION_MAPS_SELECTED,
	GENERATE_MISSING_COMPANION_MAPS_CURRENT_FOLDER,
	CLEANUP_ORPHAN_COMPANION_MAPS_SELECTED,
	CLEANUP_ALL_COMPANION_MAPS_SELECTED,
	CLEANUP_ORPHAN_COMPANION_MAPS_CURRENT_FOLDER_NON_RECURSIVE,
	CLEANUP_ORPHAN_COMPANION_MAPS_CURRENT_FOLDER,
	CLEANUP_ALL_COMPANION_MAPS_CURRENT_FOLDER_NON_RECURSIVE,
	CLEANUP_ALL_COMPANION_MAPS_CURRENT_FOLDER,
	TERRAIN3D_IMPORT_SELECTED_IMAGES,
	TERRAIN3D_IMPORT_CURRENT_FOLDER_IMAGES,
	ENABLE_ANIM_IMPORT_PERSISTENCE,
	ENABLE_ANIM_IMPORT_PERSISTENCE_ALL,
	REBUILD_ANIMATION_LIBRARY,
	FORCE_THUMBNAIL_REFRESH,
	FORCE_THUMBNAIL_REFRESH_SELECTED,
	FORCE_SCENE_FILTER_DRY,
	FORCE_SCENE_FILTER_RUN,
	BUILD_TEST_RELEASE_REGULAR,
	BUILD_TEST_RELEASE_CURRENT_SCENE,
	OPTIMIZE_EDITING,
	OPTIMIZE_RUNTIME,
	POSER_CR2_TO_GLTF,
	MOVE_SELECTED_TO_FOLDER,
	BAKE_SELECTED_TERRAIN_BLEND_MATERIALS,
	BAKE_ALL_TERRAIN_BLEND_MATERIALS_IN_SCENE,
	BAKE_SELECTED_STATIC_PBR_MESHES,
	BAKE_SELECTED_FILESYSTEM_MESH_ASSETS,
	BAKE_SELECTED_KITBASH_COMPOSITE_SINGLE_MATERIAL,
	BAKE_ENVIRONMENT_CONTROL_MAP_SELECTED,
	BAKE_ENVIRONMENT_CONTROL_MAP_CURRENT_SCENE,
	CLEANUP_ORPHAN_IMPORT_SIDECARS_PROJECT,
	RELINK_MISSING_ASSETS_ACTIVE_SCENE_DRY,
	RELINK_MISSING_ASSETS_ACTIVE_SCENE_RUN,
	FLIP_MODEL_NORMALS_SELECTED,
	SLICE_SELECTED_MESH_FILES_DIALOG,
	SLICE_SELECTED_MESH_FILES_HORIZONTAL_XZ_3,
	SLICE_SELECTED_MESH_FILES_VERTICAL_XY_3,
	SLICE_SELECTED_MESH_FILES_VERTICAL_YZ_3,
	SLICE_SELECTED_MESH_FILES_GRID_3X3X3,
	GIT_PULL_INTERNAL,
}

const PIVOT_MODE_CENTER_MASS := 0
const PIVOT_MODE_CENTER_BOTTOM := 1
const IMAGE_TRANSFORM_FLIP_H := 0
const IMAGE_TRANSFORM_FLIP_V := 1
const IMAGE_TRANSFORM_ROT_90 := 2
const IMAGE_TRANSFORM_ROT_180 := 3
const IMAGE_TRANSFORM_ROT_270 := 4
const FLOOR_SPREAD_GAP: float = 0.25
const FLOOR_SPREAD_MIN_SIZE: float = 0.5
const FLOOR_SPREAD_RAY_HEIGHT: float = 4096.0
const FLOOR_SPREAD_RAY_DEPTH: float = 8192.0

var _ctx_plugin: EditorContextMenuPlugin
var _tool_root_menu: PopupMenu
var _scene_tool_button: MenuButton
var _tool_action_map: Dictionary = {}
var _static_pack_helper: Object
var _terrain_prefab_pack_helper: Object
var _array_extract_helper: Object
var _texture_resize_helper: Object
var _image_transform_helper: Object
var _terrain3d_image_import_helper: Object
var _pivot_reassign_helper: Object
var _mesh_obj_helper: Object
var _fbx_anim_persist_helper: Object
var _occlusion_prune_helper: Object
var _select_same_mesh_helper: Object
var _select_intersecting_mesh_helper: Object
var _mesh_subdivide_helper: Object
var _mesh_to_csg_helper: Object
var _mesh_chunk_helper: Object
var _mesh_slice_helper: Object
var _mesh_heightmap_helper: Object
var _import_sidecar_cleanup_helper: Object
var _missing_asset_relink_helper: Object
var _mesh_flip_normals_helper: Object
var _terrain3d_image_reimport_queue: PackedStringArray = PackedStringArray()
var _terrain3d_image_reimport_requested: bool = false
var _new_map_dialog: FileDialog
var _mesh_ref_replace_dialog: ConfirmationDialog
var _mesh_ref_replace_scope_current_folder_check: CheckBox
var _mesh_ref_replace_dry_run_check: CheckBox
var _mesh_ref_replace_same_folder_check: CheckBox
var _mesh_ref_replace_allow_fallback_check: CheckBox
var _mesh_ref_replace_report_dialog: AcceptDialog
var _mesh_ref_replace_report_text: TextEdit
var _tool_log_dialog: AcceptDialog
var _tool_log_text: TextEdit
var _companion_map_generation_session: Dictionary = {}
var _texture_utility_dialog: AcceptDialog
var _texture_utility_status_label: Label
var _texture_utility_scope_label: Label
var _texture_utility_recursive_check: CheckBox
var _texture_utility_upscale_check: CheckBox
var _texture_utility_upscale_mode_option: OptionButton
var _texture_utility_pot_check: CheckBox
var _texture_utility_pot_target_option: OptionButton
var _texture_utility_generation_check: CheckBox
var _texture_utility_generation_mode_option: OptionButton
var _texture_utility_output_mode_option: OptionButton
var _texture_utility_run_button: Button
var _texture_utility_summary_text: TextEdit
var _texture_utility_session: Dictionary = {}
var _selected_mesh_bake_preview_dialog: AcceptDialog
var _selected_mesh_bake_preview_status_label: Label
var _selected_mesh_bake_preview_job_label: Label
var _selected_mesh_bake_preview_commit_mode_label: Label
var _selected_mesh_bake_preview_commit_mode_option: OptionButton
var _selected_mesh_bake_preview_unwrap_mode_label: Label
var _selected_mesh_bake_preview_unwrap_mode_option: OptionButton
var _selected_mesh_bake_preview_width_spin: SpinBox
var _selected_mesh_bake_preview_height_spin: SpinBox
var _selected_mesh_bake_preview_output_scale_label: Label
var _selected_mesh_bake_preview_output_scale_option: OptionButton
var _selected_mesh_bake_preview_padding_label: Label
var _selected_mesh_bake_preview_padding_spin: SpinBox
var _selected_mesh_bake_preview_dilation_label: Label
var _selected_mesh_bake_preview_dilation_spin: SpinBox
var _selected_mesh_bake_preview_emission_label: Label
var _selected_mesh_bake_preview_emission_check: CheckBox
var _selected_mesh_bake_preview_output_root_edit: LineEdit
var _selected_mesh_bake_preview_prev_button: Button
var _selected_mesh_bake_preview_next_button: Button
var _selected_mesh_bake_preview_rebuild_button: Button
var _selected_mesh_bake_preview_uv_rect: TextureRect
var _selected_mesh_bake_preview_albedo_rect: TextureRect
var _selected_mesh_bake_preview_normal_rect: TextureRect
var _selected_mesh_bake_preview_orm_rect: TextureRect
var _selected_mesh_bake_preview_emission_rect: TextureRect
var _selected_mesh_bake_preview_blend_rect: TextureRect
var _selected_mesh_bake_preview_summary_text: TextEdit
var _selected_mesh_bake_session: Dictionary = {}
var _kitbash_bake_preview_dialog: AcceptDialog
var _kitbash_bake_preview_status_label: Label
var _kitbash_bake_preview_root_label: Label
var _kitbash_bake_preview_preview_size_spin: SpinBox
var _kitbash_bake_preview_final_size_spin: SpinBox
var _kitbash_bake_preview_padding_spin: SpinBox
var _kitbash_bake_preview_margin_spin: SpinBox
var _kitbash_bake_preview_packing_option: OptionButton
var _kitbash_bake_preview_collapse_shared_check: CheckBox
var _kitbash_bake_preview_preserve_groups_check: CheckBox
var _kitbash_bake_preview_emission_check: CheckBox
var _kitbash_bake_preview_collision_check: CheckBox
var _kitbash_bake_preview_instantiate_check: CheckBox
var _kitbash_bake_preview_output_root_edit: LineEdit
var _kitbash_bake_preview_rebuild_button: Button
var _kitbash_bake_preview_armorpaint_button: Button
var _kitbash_bake_preview_source_mesh_rect: TextureRect
var _kitbash_bake_preview_baked_mesh_rect: TextureRect
var _kitbash_bake_preview_uv_rect: TextureRect
var _kitbash_bake_preview_albedo_rect: TextureRect
var _kitbash_bake_preview_normal_rect: TextureRect
var _kitbash_bake_preview_orm_rect: TextureRect
var _kitbash_bake_preview_material_id_rect: TextureRect
var _kitbash_bake_preview_emission_rect: TextureRect
var _kitbash_bake_preview_summary_text: TextEdit
var _kitbash_bake_session: Dictionary = {}
var _poser_dialog: AcceptDialog
var _poser_file_dialog: FileDialog
var _move_dialog: ConfirmationDialog
var _move_destination_edit: LineEdit
var _move_folder_dialog: FileDialog
var _move_pending_paths: PackedStringArray = PackedStringArray()
var _mesh_chunk_dialog: ConfirmationDialog
var _mesh_chunk_status_label: Label
var _mesh_chunk_grid_spin: SpinBox
var _mesh_chunk_summary_text: TextEdit
var _mesh_chunk_session: Dictionary = {}
var _mesh_slice_dialog: ConfirmationDialog
var _mesh_slice_status_label: Label
var _mesh_slice_x_check: CheckBox
var _mesh_slice_y_check: CheckBox
var _mesh_slice_z_check: CheckBox
var _mesh_slice_x_spin: SpinBox
var _mesh_slice_y_spin: SpinBox
var _mesh_slice_z_spin: SpinBox
var _mesh_slice_preview_rect: TextureRect
var _mesh_slice_summary_text: TextEdit
var _mesh_slice_session: Dictionary = {}
var _mesh_heightmap_dialog: ConfirmationDialog
var _mesh_heightmap_status_label: Label
var _mesh_heightmap_side_option: OptionButton
var _mesh_heightmap_width_spin: SpinBox
var _mesh_heightmap_height_spin: SpinBox
var _mesh_heightmap_invert_check: CheckBox
var _mesh_heightmap_preview_rect: TextureRect
var _mesh_heightmap_summary_text: TextEdit
var _mesh_heightmap_session: Dictionary = {}
var _poser_pick_target: String = ""
var _poser_cr2_edit: LineEdit
var _poser_obj_edit: LineEdit
var _poser_out_edit: LineEdit
var _poser_runtime_edit: LineEdit
var _poser_status_label: Label
var _filesystem_refresh_pending: bool = false

@export_group("Scene Tools")
## Template scene used as source when creating a new editable Densetsu map.
@export_file("*.tscn") var new_map_template_scene: String = ""
## Default save directory shown when creating a new map scene.
@export_dir var new_map_output_dir: String = "res://scenes"
## Default file name suggested in the save dialog.
@export var new_map_default_file: String = "new_densetsu_map.tscn"
## Occlusion threshold percentage to prune mesh instances (100 = only fully occluded).
@export_range(0.0, 100.0, 0.1) var prune_occluded_threshold_percent: float = 100.0
## If true, only selected scene node subtree is scanned when a scene node is selected.
@export var prune_occluded_use_selection_scope: bool = true
## If true, reports candidates without deleting them.
@export var prune_occluded_dry_run: bool = true

@export_group("Disabled Internal Integrations")
## SSH URL enforced for in-editor git operations.
@export var git_remote_url: String = DEFAULT_REMOTE_URL
## Branch used by the full in-editor pull action.
@export var git_main_branch: String = "main"
## Auto-commit message used before in-editor pulls when the worktree is dirty.
@export var git_in_editor_commit_message: String = "Godot In-editor commit"
## Remote Git name (usually origin).
@export var git_remote_name: String = "origin"
## Optional override for nested Godot executable path. Leave empty to use the current editor executable.
@export_file("*") var tool_godot_exe_override: String = ""

@export_group("Disabled Internal Release Flows")
## Root folder where test release builds are generated.
@export_global_dir var test_release_output_root: String = "user://exports"
## If true, publish finished test release zips to a configured remote when a token is available.
@export var test_release_publish_enabled: bool = false
## Base URL used for optional test release publishing.
@export var test_release_publish_base_url: String = "https://example.invalid"
## Owner or namespace used for optional test release publishing.
@export var test_release_publish_owner: String = "owner"
## Repository or package target used for optional test release publishing.
@export var test_release_publish_repo: String = "project"
## Git-ignored token file read before each test release build.
@export var test_release_publish_token_file: String = "user://secrets/release_token.txt"
## Environment variable fallback if the token file is missing.
@export var test_release_publish_token_env_var: String = "TOOLKIT_RELEASE_TOKEN"

@export_group("Disabled Internal Optimization Flow")
## Blender executable for UV template export (optional).
@export_file("*") var map_opt_blender_exe: String = ""
## Blender UV template script path.
@export_file("*.py") var map_opt_blender_script: String = ""
## Default report output directory.
@export_dir var map_opt_report_dir: String = "res://artifacts/optimization"
## Staging directory required for runtime optimization passes.
@export_dir var map_opt_staging_dir: String = "res://artifacts/opt_stage"
## Export UV templates during editing optimization.
@export var map_opt_export_uv_templates_editing: bool = true
## Export UV templates during runtime optimization.
@export var map_opt_export_uv_templates_runtime: bool = false
## UV template format (PNG or SVG).
@export var map_opt_uv_template_format: String = "PNG"
## UV template resolution (PNG only).
@export_range(64, 8192, 32) var map_opt_uv_template_resolution: int = 2048
## Export UV templates per object (true) or per asset (false).
@export var map_opt_uv_template_per_object: bool = true
## Include LOD meshes when exporting UV templates.
@export var map_opt_uv_template_include_lods: bool = false
## Destination for UV template artifacts.
@export_dir var map_opt_uv_template_destination: String = "res://artifacts/uv_templates"

@export_group("Poser CR2 Converter")
## Blender executable used for CR2->glTF conversion.
@export_file("*") var poser_cr2_blender_exe: String = "F:/Blender/blender.exe"
## Blender python script for CR2->glTF conversion.
@export_file("*.py") var poser_cr2_blender_script: String = "res://scripts/poser_cr2_to_gltf.py"
## Default runtime root for Poser content.
@export_dir var poser_cr2_default_runtime_root: String = "F:/poser4/Runtime"
## Default output directory for generated glTF files.
@export_dir var poser_cr2_default_output_dir: String = "res://temp"

@export_group("Texture Companion Maps")
## Number of source images processed per editor tick during chunked companion map generation.
@export_range(1, 256, 1) var companion_map_generation_chunk_size: int = 8

@export_group("Texture Utility")
## Number of texture files processed per editor tick during chunked upscale/PoT work.
@export_range(1, 128, 1) var texture_utility_chunk_size: int = 1

@export_group("Terrain Blend Bake")
## Root directory where baked terrain blend outputs are written.
@export_dir var terrain_blend_bake_output_root: String = "res://assets/materials/baked"
## Fallback bake resolution used only when no source textures are available.
@export var terrain_blend_bake_texture_size: Vector2i = Vector2i(1024, 1024)
## Output scale multiplier relative to the largest source texture.
@export_enum("1x:1", "2x:2", "4x:4") var terrain_blend_bake_output_scale: int = 1

@export_group("Selected Mesh Texture Bake")
## Root directory where selected-scene baked texture outputs are written.
@export_dir var selected_mesh_bake_scene_output_root: String = "res://assets/materials/baked_selected"
## Filesystem derivatives are always written beside the source asset in a sibling baked folder.
@export_enum("Sibling Folder:sibling_folder") var selected_mesh_bake_filesystem_output_mode: String = "sibling_folder"
## Fallback bake resolution used only when no source textures are available.
@export var selected_mesh_bake_texture_size: Vector2i = Vector2i(1024, 1024)
## Output scale multiplier relative to the largest source texture.
@export_enum("1x:1", "2x:2", "4x:4") var selected_mesh_bake_output_scale: int = 1
## Approximate chart padding hint passed into the native unwrap path.
@export_range(0, 64, 1) var selected_mesh_bake_unwrap_padding: int = 4
## Number of dilation passes used to grow colors into empty gutter pixels.
@export_range(0, 64, 1) var selected_mesh_bake_edge_dilation_pixels: int = 8
## Export an emission texture when the source material uses emission.
@export var selected_mesh_bake_export_emission: bool = true

@export_group("Kitbash Composite Bake")
## Blender executable used to run the kitbash composite bake pipeline.
@export_file("*") var kitbash_bake_blender_exe: String = "F:/Blender/blender.exe"
## Optional ArmorPaint executable used for post-commit handoff.
@export_file("*") var kitbash_bake_armorpaint_exe: String = ""
## Root directory where baked kitbash composite outputs are written.
@export_dir var kitbash_bake_output_root: String = "res://assets/3d-baked/kitbash_composites"
## Preview atlas resolution used before commit.
@export_range(64, 8192, 32) var kitbash_bake_preview_atlas_size: int = 1024
## Final atlas resolution used for committed outputs.
@export_range(64, 8192, 32) var kitbash_bake_final_atlas_size: int = 2048
## Approximate UV chart padding in pixels.
@export_range(0, 128, 1) var kitbash_bake_unwrap_padding: int = 12
## Bake gutter dilation margin in pixels.
@export_range(0, 128, 1) var kitbash_bake_margin: int = 12
## UV packing algorithm used for the merged bake target.
@export_enum("xatlas", "angle_based", "smart_project") var kitbash_bake_packing_algorithm: String = "xatlas"
## Collapse repeated shared source materials so they are processed only once where possible.
@export var kitbash_bake_collapse_shared_materials: bool = true
## Preserve baked material groups in preview/export artifacts instead of collapsing to one slot.
@export var kitbash_bake_preserve_material_groups: bool = true
## Export an emission texture when source materials emit.
@export var kitbash_bake_export_emission: bool = true
## Generate a trimesh collision shape in the baked prefab.
@export var kitbash_bake_generate_trimesh_collision: bool = true
## Instantiate the baked prefab beside the selected source root after commit.
@export var kitbash_bake_instantiate_baked_prefab: bool = true

@export_group("Environment Control Bake")
## Root directory where baked environment control maps are written.
@export_dir var environment_control_bake_output_root: String = "res://assets/materials/control_maps"
## Default RGBA control map resolution.
@export var environment_control_bake_resolution: Vector2i = Vector2i(1024, 1024)


class _DensetsuSuiteContextMenuPlugin:
	extends EditorContextMenuPlugin
	var _owner: EditorPlugin
	var _submenu_serial: int = 0

	func _init(owner: EditorPlugin) -> void:
		_owner = owner

	func _popup_menu(paths: PackedStringArray) -> void:
		if paths.is_empty():
			return
		var geometry_menu := _build_submenu("Geometry", [
			{"id": ToolMenuId.PACK_STATIC_MESH, "label": "Extract / Pack to Static Mesh"},
			{"id": ToolMenuId.EXTRACT_ARRAY_PER_FILE, "label": "Extract / ArrayMeshes (Per File)"},
			{"id": ToolMenuId.EXTRACT_ARRAY_COMMON, "label": "Extract / ArrayMeshes (Common)"},
			{"id": ToolMenuId.EXTRACT_MATERIAL_PER_FILE, "label": "Extract / Material Meshes (Per File)"},
			{"id": ToolMenuId.EXTRACT_MATERIAL_COMMON, "label": "Extract / Material Meshes (Common)"},
			{"id": ToolMenuId.EXTRACT_COMBINED_PER_FILE, "label": "Extract / Combined Mesh (Per File)"},
			{"id": ToolMenuId.EXTRACT_COMBINED_COMMON, "label": "Extract / Combined Mesh (Common)"},
			{"separator": true},
			{"id": ToolMenuId.PIVOT_CENTER_MASS, "label": "Transform / Reassign Pivot (Center Mass)"},
			{"id": ToolMenuId.PIVOT_CENTER_BOTTOM, "label": "Transform / Reassign Pivot (Center Bottom)"},
			{"id": ToolMenuId.SCALE_SELECTED_MESH_FILES_OVERWRITE_2X, "label": "Transform / Scale Mesh x2 (Overwrite)"},
			{"id": ToolMenuId.SCALE_SELECTED_MESH_FILES_OVERWRITE_10X, "label": "Transform / Scale Mesh x10 (Overwrite)"},
			{"id": ToolMenuId.SCALE_SELECTED_MESH_FILES_OVERWRITE_025X, "label": "Transform / Scale Mesh x0.25 (Overwrite)"},
			{"id": ToolMenuId.SCALE_SELECTED_MESH_FILES_OVERWRITE_01X, "label": "Transform / Scale Mesh x0.1 (Overwrite)"},
			{"id": ToolMenuId.FLIP_SELECTED_MESH_FILES_OVERWRITE_H_SIDES, "label": "Transform / Flip H (Sides) (Overwrite)"},
			{"id": ToolMenuId.FLIP_SELECTED_MESH_FILES_OVERWRITE_H_DEPTH, "label": "Transform / Flip H (Depth) (Overwrite)"},
			{"id": ToolMenuId.FLIP_SELECTED_MESH_FILES_OVERWRITE_V, "label": "Transform / Flip V (Overwrite)"},
			{"id": ToolMenuId.ROTATE_SELECTED_MESH_FILES_OVERWRITE_X_CW, "label": "Transform / Rotate 90 X Clockwise (Overwrite)"},
			{"id": ToolMenuId.ROTATE_SELECTED_MESH_FILES_OVERWRITE_Y_CW, "label": "Transform / Rotate 90 Y Clockwise (Overwrite)"},
			{"id": ToolMenuId.ROTATE_SELECTED_MESH_FILES_OVERWRITE_Z_CW, "label": "Transform / Rotate 90 Z Clockwise (Overwrite)"},
			{"id": ToolMenuId.FLIP_MODEL_NORMALS_SELECTED, "label": "Transform / Flip Model Normals (Copy)"},
			{"id": ToolMenuId.SUBDIVIDE_MESH_TO_OBJ, "label": "Transform / Subdivide Mesh -> OBJ (1x/2x/4x)"},
			{"id": ToolMenuId.CONVERT_SELECTED_MESH_TO_CSG, "label": "Transform / Convert Selected MeshInstance3D to CSGMesh3D"},
			{"id": ToolMenuId.HEIGHTMAP_FROM_SELECTED_SCENE_MESH, "label": "Transform / Generate Heightmap From Selected Mesh..."},
			{"separator": true},
			{"id": ToolMenuId.SLICE_SELECTED_MESH_FILES_DIALOG, "label": "Slice / Slice Mesh Files..."},
			{"id": ToolMenuId.SLICE_SELECTED_MESH_FILES_HORIZONTAL_XZ_3, "label": "Slice / 2 Slices Horizontal (XZ)"},
			{"id": ToolMenuId.SLICE_SELECTED_MESH_FILES_VERTICAL_XY_3, "label": "Slice / 2 Slices Vertical (XY)"},
			{"id": ToolMenuId.SLICE_SELECTED_MESH_FILES_VERTICAL_YZ_3, "label": "Slice / 2 Slices Vertical (YZ)"},
			{"id": ToolMenuId.SLICE_SELECTED_MESH_FILES_GRID_3X3X3, "label": "Slice / 3x3x3 Grid Slices"},
			{"separator": true},
			{"id": ToolMenuId.CONVERT_MESH_RES_TO_OBJ, "label": "Misc / Convert Mesh TRES/RES to OBJ"},
			{"id": ToolMenuId.CHUNK_SELECTED_SCENE_MESH, "label": "Misc / Chunk Selected Mesh..."},
			{"id": ToolMenuId.REPLACE_MESH_REFS_WITH_OBJ, "label": "Misc / Replace Scene TRES/RES Refs with Selected OBJ"},
		], paths)
		add_context_submenu_item("Densetsu > Geometry", geometry_menu)

		var textures_menu := _build_submenu("Textures", [
			{"id": ToolMenuId.OPEN_TEXTURE_UTILITY, "label": "Open Texture Utility"},
			{"separator": true},
			{"id": ToolMenuId.RESIZE_OVERWRITE, "label": "Transform / Resize Textures POT (Overwrite)"},
			{"id": ToolMenuId.RESIZE_COPY, "label": "Transform / Resize Textures POT (Copy)"},
			{"id": ToolMenuId.FLIP_IMAGE_H, "label": "Transform / Flip Image Horizontal (Copy)"},
			{"id": ToolMenuId.FLIP_IMAGE_V, "label": "Transform / Flip Image Vertical (Copy)"},
			{"id": ToolMenuId.ROTATE_IMAGE_90, "label": "Transform / Rotate Image 90 (Copy)"},
			{"id": ToolMenuId.ROTATE_IMAGE_180, "label": "Transform / Rotate Image 180 (Copy)"},
			{"id": ToolMenuId.ROTATE_IMAGE_270, "label": "Transform / Rotate Image 270 (Copy)"},
			{"separator": true},
			{"id": ToolMenuId.GENERATE_NORMAL_COMPANION_MAP_SINGLE, "label": "Companion Maps / Generate Normal"},
			{"id": ToolMenuId.GENERATE_AMBIENT_COMPANION_MAP_SINGLE, "label": "Companion Maps / Generate Ambient"},
			{"id": ToolMenuId.GENERATE_SPECULAR_COMPANION_MAP_SINGLE, "label": "Companion Maps / Generate Specular"},
			{"id": ToolMenuId.GENERATE_DISPLACEMENT_COMPANION_MAP_SINGLE, "label": "Companion Maps / Generate Displacement"},
			{"id": ToolMenuId.GENERATE_ORM_COMPANION_MAP_SINGLE, "label": "Companion Maps / Generate ORM"},
			{"separator": true},
			{"id": ToolMenuId.GENERATE_MISSING_COMPANION_MAPS_SINGLE, "label": "Companion Maps / Generate Missing (Single File)"},
			{"id": ToolMenuId.GENERATE_ALL_COMPANION_MAPS_SINGLE, "label": "Companion Maps / Generate All (Single File)"},
			{"id": ToolMenuId.CLEANUP_ORPHAN_COMPANION_MAPS_SINGLE, "label": "Companion Maps / Cleanup Orphan (Single File)"},
			{"id": ToolMenuId.CLEANUP_ALL_COMPANION_MAPS_SINGLE, "label": "Companion Maps / Cleanup All (Single File)"},
			{"separator": true},
			{"id": ToolMenuId.GENERATE_MISSING_COMPANION_MAPS_SELECTED, "label": "Companion Maps / Generate Missing (Selection)"},
			{"id": ToolMenuId.GENERATE_ALL_COMPANION_MAPS_SELECTED, "label": "Companion Maps / Generate All (Selection)"},
			{"id": ToolMenuId.CLEANUP_ORPHAN_COMPANION_MAPS_SELECTED, "label": "Companion Maps / Cleanup Orphan (Selection)"},
			{"id": ToolMenuId.CLEANUP_ALL_COMPANION_MAPS_SELECTED, "label": "Companion Maps / Cleanup All (Selection)"},
			{"separator": true},
			{"id": ToolMenuId.CLEANUP_ORPHAN_COMPANION_MAPS_CURRENT_FOLDER_NON_RECURSIVE, "label": "Companion Maps / Cleanup Orphan (Current Folder)"},
			{"id": ToolMenuId.CLEANUP_ALL_COMPANION_MAPS_CURRENT_FOLDER_NON_RECURSIVE, "label": "Companion Maps / Cleanup All (Current Folder)"},
			{"separator": true},
			{"id": ToolMenuId.GENERATE_MISSING_COMPANION_MAPS_CURRENT_FOLDER, "label": "Companion Maps / Generate Missing (Current Folder Recursive)"},
			{"id": ToolMenuId.CLEANUP_ORPHAN_COMPANION_MAPS_CURRENT_FOLDER, "label": "Companion Maps / Cleanup Orphan (Current Folder Recursive)"},
			{"id": ToolMenuId.CLEANUP_ALL_COMPANION_MAPS_CURRENT_FOLDER, "label": "Companion Maps / Cleanup All (Current Folder Recursive)"},
			{"separator": true},
			{"id": ToolMenuId.TERRAIN3D_IMPORT_SELECTED_IMAGES, "label": "Terrain3D / Apply Terrain3D Image Import Standards"},
		], paths)
		add_context_submenu_item("Densetsu > Textures", textures_menu)

		var animation_menu := _build_submenu("Animation", [
			{"id": ToolMenuId.ENABLE_ANIM_IMPORT_PERSISTENCE, "label": "Enable Imported Animation Persistence"},
		], paths)
		add_context_submenu_item("Densetsu > Animation", animation_menu)

		var assets_menu := _build_submenu("Assets", [
			{"id": ToolMenuId.MOVE_SELECTED_TO_FOLDER, "label": "Move Selected To Folder..."},
			{"id": ToolMenuId.REPLACE_MESH_REFS_WITH_OBJ, "label": "Replace Scene TRES/RES Refs with Selected OBJ"},
		], paths)
		add_context_submenu_item("Densetsu > Assets", assets_menu)


	func _build_submenu(_category_name: String, items: Array, paths: PackedStringArray) -> PopupMenu:
		var popup_menu := PopupMenu.new()
		_submenu_serial += 1
		popup_menu.name = "%s_%d" % [_category_name.to_snake_case(), _submenu_serial]
		_populate_submenu(popup_menu, items, paths, _category_name)
		popup_menu.id_pressed.connect(_on_submenu_id_pressed.bind(paths))
		return popup_menu


	func _populate_submenu(popup_menu: PopupMenu, items: Array, paths: PackedStringArray, category_name: String) -> void:
		for item_any: Variant in items:
			var item: Dictionary = item_any as Dictionary
			if item.is_empty():
				continue
			if bool(item.get("separator", false)):
				popup_menu.add_separator()
				continue
			var item_label: String = str(item.get("label", "")).strip_edges()
			if item_label.is_empty():
				continue
			var submenu_items_any: Variant = item.get("submenu", null)
			if submenu_items_any is Array and not (submenu_items_any as Array).is_empty():
				var submenu_items: Array = submenu_items_any as Array
				var child_popup := _build_submenu("%s_%s" % [category_name, item_label], submenu_items, paths)
				popup_menu.add_submenu_node_item(item_label, child_popup, -1)
				continue
			var item_id: int = int(item.get("id", -1))
			if item_id < 0:
				continue
			popup_menu.add_item(item_label, item_id)


	func _on_submenu_id_pressed(id: int, paths: PackedStringArray) -> void:
		match id:
			ToolMenuId.PACK_STATIC_MESH:
				_owner.call("_on_ctx_static_pack", paths)
			ToolMenuId.EXTRACT_ARRAY_PER_FILE:
				_owner.call("_on_ctx_extract_mesh_per_file", paths)
			ToolMenuId.EXTRACT_ARRAY_COMMON:
				_owner.call("_on_ctx_extract_mesh_common", paths)
			ToolMenuId.EXTRACT_MATERIAL_PER_FILE:
				_owner.call("_on_ctx_extract_material_per_file", paths)
			ToolMenuId.EXTRACT_MATERIAL_COMMON:
				_owner.call("_on_ctx_extract_material_common", paths)
			ToolMenuId.EXTRACT_COMBINED_PER_FILE:
				_owner.call("_on_ctx_extract_combined_per_file", paths)
			ToolMenuId.EXTRACT_COMBINED_COMMON:
				_owner.call("_on_ctx_extract_combined_common", paths)
			ToolMenuId.PIVOT_CENTER_MASS:
				_owner.call("_on_ctx_pivot_center_mass", paths)
			ToolMenuId.PIVOT_CENTER_BOTTOM:
				_owner.call("_on_ctx_pivot_center_bottom", paths)
			ToolMenuId.CONVERT_MESH_RES_TO_OBJ:
				_owner.call("_on_ctx_convert_mesh_res_to_obj", paths)
			ToolMenuId.SUBDIVIDE_MESH_TO_OBJ:
				_owner.call("_on_ctx_subdivide_mesh_to_obj", paths)
			ToolMenuId.CONVERT_SELECTED_MESH_TO_CSG:
				_owner.call("_on_ctx_convert_selected_mesh_to_csg", paths)
			ToolMenuId.CHUNK_SELECTED_SCENE_MESH:
				_owner.call("_on_ctx_chunk_selected_scene_mesh", paths)
			ToolMenuId.HEIGHTMAP_FROM_SELECTED_SCENE_MESH:
				_owner.call("_on_ctx_heightmap_from_selected_scene_mesh", paths)
			ToolMenuId.SCALE_SELECTED_MESH_FILES_OVERWRITE_2X:
				_owner.call("_on_ctx_scale_mesh_files_overwrite_2x", paths)
			ToolMenuId.SCALE_SELECTED_MESH_FILES_OVERWRITE_10X:
				_owner.call("_on_ctx_scale_mesh_files_overwrite_10x", paths)
			ToolMenuId.SCALE_SELECTED_MESH_FILES_OVERWRITE_025X:
				_owner.call("_on_ctx_scale_mesh_files_overwrite_025x", paths)
			ToolMenuId.SCALE_SELECTED_MESH_FILES_OVERWRITE_01X:
				_owner.call("_on_ctx_scale_mesh_files_overwrite_01x", paths)
			ToolMenuId.FLIP_SELECTED_MESH_FILES_OVERWRITE_H_SIDES:
				_owner.call("_on_ctx_flip_mesh_files_overwrite_h_sides", paths)
			ToolMenuId.FLIP_SELECTED_MESH_FILES_OVERWRITE_H_DEPTH:
				_owner.call("_on_ctx_flip_mesh_files_overwrite_h_depth", paths)
			ToolMenuId.FLIP_SELECTED_MESH_FILES_OVERWRITE_V:
				_owner.call("_on_ctx_flip_mesh_files_overwrite_v", paths)
			ToolMenuId.ROTATE_SELECTED_MESH_FILES_OVERWRITE_X_CW:
				_owner.call("_on_ctx_rotate_mesh_files_overwrite_x_cw", paths)
			ToolMenuId.ROTATE_SELECTED_MESH_FILES_OVERWRITE_Y_CW:
				_owner.call("_on_ctx_rotate_mesh_files_overwrite_y_cw", paths)
			ToolMenuId.ROTATE_SELECTED_MESH_FILES_OVERWRITE_Z_CW:
				_owner.call("_on_ctx_rotate_mesh_files_overwrite_z_cw", paths)
			ToolMenuId.FLIP_MODEL_NORMALS_SELECTED:
				_owner.call("_on_ctx_flip_model_normals", paths)
			ToolMenuId.SLICE_SELECTED_MESH_FILES_DIALOG:
				_owner.call("_on_ctx_slice_mesh_files_dialog", paths)
			ToolMenuId.SLICE_SELECTED_MESH_FILES_HORIZONTAL_XZ_3:
				_owner.call("_on_ctx_slice_mesh_files_horizontal_xz_3", paths)
			ToolMenuId.SLICE_SELECTED_MESH_FILES_VERTICAL_XY_3:
				_owner.call("_on_ctx_slice_mesh_files_vertical_xy_3", paths)
			ToolMenuId.SLICE_SELECTED_MESH_FILES_VERTICAL_YZ_3:
				_owner.call("_on_ctx_slice_mesh_files_vertical_yz_3", paths)
			ToolMenuId.SLICE_SELECTED_MESH_FILES_GRID_3X3X3:
				_owner.call("_on_ctx_slice_mesh_files_grid_3x3x3", paths)
			ToolMenuId.RESIZE_OVERWRITE:
				_owner.call("_on_ctx_resize_overwrite", paths)
			ToolMenuId.RESIZE_COPY:
				_owner.call("_on_ctx_resize_copy", paths)
			ToolMenuId.OPEN_TEXTURE_UTILITY:
				_owner.call("_on_ctx_open_texture_utility", paths)
			ToolMenuId.FLIP_IMAGE_H:
				_owner.call("_on_ctx_flip_image_h", paths)
			ToolMenuId.FLIP_IMAGE_V:
				_owner.call("_on_ctx_flip_image_v", paths)
			ToolMenuId.ROTATE_IMAGE_90:
				_owner.call("_on_ctx_rotate_image_90", paths)
			ToolMenuId.ROTATE_IMAGE_180:
				_owner.call("_on_ctx_rotate_image_180", paths)
			ToolMenuId.ROTATE_IMAGE_270:
				_owner.call("_on_ctx_rotate_image_270", paths)
			ToolMenuId.GENERATE_NORMAL_COMPANION_MAP_SINGLE:
				_owner.call("_on_ctx_generate_normal_companion_map_single", paths)
			ToolMenuId.GENERATE_AMBIENT_COMPANION_MAP_SINGLE:
				_owner.call("_on_ctx_generate_ambient_companion_map_single", paths)
			ToolMenuId.GENERATE_SPECULAR_COMPANION_MAP_SINGLE:
				_owner.call("_on_ctx_generate_specular_companion_map_single", paths)
			ToolMenuId.GENERATE_DISPLACEMENT_COMPANION_MAP_SINGLE:
				_owner.call("_on_ctx_generate_displacement_companion_map_single", paths)
			ToolMenuId.GENERATE_ORM_COMPANION_MAP_SINGLE:
				_owner.call("_on_ctx_generate_orm_companion_map_single", paths)
			ToolMenuId.GENERATE_MISSING_COMPANION_MAPS_SINGLE:
				_owner.call("_on_ctx_generate_missing_companion_maps_single", paths)
			ToolMenuId.GENERATE_ALL_COMPANION_MAPS_SINGLE:
				_owner.call("_on_ctx_generate_all_companion_maps_single", paths)
			ToolMenuId.CLEANUP_ORPHAN_COMPANION_MAPS_SINGLE:
				_owner.call("_on_ctx_cleanup_orphan_companion_maps_single", paths)
			ToolMenuId.CLEANUP_ALL_COMPANION_MAPS_SINGLE:
				_owner.call("_on_ctx_cleanup_all_companion_maps_single", paths)
			ToolMenuId.GENERATE_MISSING_COMPANION_MAPS_SELECTED:
				_owner.call("_on_ctx_generate_missing_companion_maps", paths)
			ToolMenuId.GENERATE_ALL_COMPANION_MAPS_SELECTED:
				_owner.call("_on_ctx_generate_all_companion_maps", paths)
			ToolMenuId.GENERATE_MISSING_COMPANION_MAPS_CURRENT_FOLDER:
				_owner.call("_on_ctx_generate_missing_companion_maps_current_folder", paths)
			ToolMenuId.CLEANUP_ORPHAN_COMPANION_MAPS_SELECTED:
				_owner.call("_on_ctx_cleanup_orphan_companion_maps", paths)
			ToolMenuId.CLEANUP_ORPHAN_COMPANION_MAPS_CURRENT_FOLDER_NON_RECURSIVE:
				_owner.call("_on_ctx_cleanup_orphan_companion_maps_current_folder_non_recursive", paths)
			ToolMenuId.CLEANUP_ORPHAN_COMPANION_MAPS_CURRENT_FOLDER:
				_owner.call("_on_ctx_cleanup_orphan_companion_maps_recursive", paths)
			ToolMenuId.CLEANUP_ALL_COMPANION_MAPS_SELECTED:
				_owner.call("_on_ctx_cleanup_all_companion_maps", paths)
			ToolMenuId.CLEANUP_ALL_COMPANION_MAPS_CURRENT_FOLDER_NON_RECURSIVE:
				_owner.call("_on_ctx_cleanup_all_companion_maps_current_folder_non_recursive", paths)
			ToolMenuId.CLEANUP_ALL_COMPANION_MAPS_CURRENT_FOLDER:
				_owner.call("_on_ctx_cleanup_all_companion_maps_recursive", paths)
			ToolMenuId.TERRAIN3D_IMPORT_SELECTED_IMAGES:
				_owner.call("_on_ctx_terrain3d_import_standards", paths)
			ToolMenuId.ENABLE_ANIM_IMPORT_PERSISTENCE:
				_owner.call("_on_ctx_enable_anim_import_persistence", paths)
			ToolMenuId.REPLACE_MESH_REFS_WITH_OBJ:
				_owner.call("_on_ctx_replace_mesh_refs_with_obj", paths)
			ToolMenuId.MOVE_SELECTED_TO_FOLDER:
				_owner.call("_on_ctx_move_selected_to_folder", paths)


func _enter_tree() -> void:
	_static_pack_helper = _instantiate_plugin(STATIC_PACK_PLUGIN_SCRIPT)
	_array_extract_helper = _instantiate_plugin(ARRAY_EXTRACT_PLUGIN_SCRIPT)
	_texture_resize_helper = _instantiate_plugin(TEXTURE_RESIZE_PLUGIN_SCRIPT)
	_image_transform_helper = _instantiate_plugin(IMAGE_TRANSFORM_HELPER_SCRIPT)
	_terrain3d_image_import_helper = _instantiate_plugin(TERRAIN3D_IMAGE_IMPORT_HELPER_SCRIPT)
	_pivot_reassign_helper = _instantiate_plugin(PIVOT_REASSIGN_HELPER_SCRIPT)
	_mesh_obj_helper = _instantiate_plugin(MESH_OBJ_HELPER_SCRIPT)
	_fbx_anim_persist_helper = _instantiate_plugin(FBX_ANIM_PERSIST_HELPER_SCRIPT)
	_occlusion_prune_helper = _instantiate_plugin(OCCLUSION_PRUNE_HELPER_SCRIPT)
	_select_same_mesh_helper = _instantiate_plugin(SELECT_SAME_MESH_HELPER_SCRIPT)
	_select_intersecting_mesh_helper = _instantiate_plugin(SELECT_INTERSECTING_MESH_HELPER_SCRIPT)
	_mesh_subdivide_helper = _instantiate_plugin(MESH_SUBDIVIDE_HELPER_SCRIPT)
	_mesh_to_csg_helper = _instantiate_plugin(MESH_TO_CSG_HELPER_SCRIPT)
	_mesh_chunk_helper = _instantiate_plugin(MESH_CHUNK_HELPER_SCRIPT)
	_mesh_slice_helper = _instantiate_plugin(MESH_SLICE_HELPER_SCRIPT)
	_mesh_heightmap_helper = _instantiate_plugin(MESH_HEIGHTMAP_HELPER_SCRIPT)
	_import_sidecar_cleanup_helper = _instantiate_plugin(IMPORT_SIDECAR_CLEANUP_HELPER_SCRIPT)
	_missing_asset_relink_helper = _instantiate_plugin(MISSING_ASSET_RELINK_HELPER_SCRIPT)
	_mesh_flip_normals_helper = _instantiate_plugin(MESH_FLIP_NORMALS_HELPER_SCRIPT)
	_build_new_map_dialog()
	_build_mesh_ref_replace_dialog()
	_build_mesh_ref_replace_report_dialog()
	_build_tool_log_dialog()
	_build_selected_mesh_bake_preview_dialog()
	_build_kitbash_bake_preview_dialog()
	_build_move_dialog()
	_build_mesh_chunk_dialog()
	_build_mesh_slice_dialog()
	_build_mesh_heightmap_dialog()
	_build_poser_cr2_dialog()
	_build_tool_menus()
	set_input_event_forwarding_always_enabled()
	set_process(false)

	_ctx_plugin = _DensetsuSuiteContextMenuPlugin.new(self)
	add_context_menu_plugin(EditorContextMenuPlugin.CONTEXT_SLOT_FILESYSTEM, _ctx_plugin)


func _forward_3d_gui_input(_camera: Camera3D, event: InputEvent) -> int:
	if not _should_handle_floor_spread_shortcut(event):
		return AFTER_GUI_INPUT_PASS
	_on_tool_spread_selected_on_floor()
	return AFTER_GUI_INPUT_STOP


func _exit_tree() -> void:
	_clear_tool_menus()
	if _ctx_plugin:
		remove_context_menu_plugin(_ctx_plugin)
		_ctx_plugin = null
	_dispose_node(_new_map_dialog)
	_new_map_dialog = null
	_dispose_node(_mesh_ref_replace_dialog)
	_mesh_ref_replace_dialog = null
	_dispose_node(_mesh_ref_replace_report_dialog)
	_mesh_ref_replace_report_dialog = null
	_mesh_ref_replace_report_text = null
	_dispose_node(_tool_log_dialog)
	_tool_log_dialog = null
	_tool_log_text = null
	_dispose_node(_texture_utility_dialog)
	_texture_utility_dialog = null
	_texture_utility_status_label = null
	_texture_utility_scope_label = null
	_texture_utility_recursive_check = null
	_texture_utility_upscale_check = null
	_texture_utility_upscale_mode_option = null
	_texture_utility_pot_check = null
	_texture_utility_pot_target_option = null
	_texture_utility_generation_check = null
	_texture_utility_generation_mode_option = null
	_texture_utility_output_mode_option = null
	_texture_utility_run_button = null
	_texture_utility_summary_text = null
	_texture_utility_session.clear()
	_dispose_node(_selected_mesh_bake_preview_dialog)
	_selected_mesh_bake_preview_dialog = null
	_selected_mesh_bake_preview_status_label = null
	_selected_mesh_bake_preview_job_label = null
	_selected_mesh_bake_preview_commit_mode_label = null
	_selected_mesh_bake_preview_commit_mode_option = null
	_selected_mesh_bake_preview_unwrap_mode_label = null
	_selected_mesh_bake_preview_unwrap_mode_option = null
	_selected_mesh_bake_preview_width_spin = null
	_selected_mesh_bake_preview_height_spin = null
	_selected_mesh_bake_preview_output_scale_label = null
	_selected_mesh_bake_preview_output_scale_option = null
	_selected_mesh_bake_preview_padding_label = null
	_selected_mesh_bake_preview_padding_spin = null
	_selected_mesh_bake_preview_dilation_label = null
	_selected_mesh_bake_preview_dilation_spin = null
	_selected_mesh_bake_preview_emission_label = null
	_selected_mesh_bake_preview_emission_check = null
	_selected_mesh_bake_preview_output_root_edit = null
	_selected_mesh_bake_preview_prev_button = null
	_selected_mesh_bake_preview_next_button = null
	_selected_mesh_bake_preview_rebuild_button = null
	_selected_mesh_bake_preview_uv_rect = null
	_selected_mesh_bake_preview_albedo_rect = null
	_selected_mesh_bake_preview_normal_rect = null
	_selected_mesh_bake_preview_orm_rect = null
	_selected_mesh_bake_preview_emission_rect = null
	_selected_mesh_bake_preview_blend_rect = null
	_selected_mesh_bake_preview_summary_text = null
	_selected_mesh_bake_session.clear()
	_dispose_node(_kitbash_bake_preview_dialog)
	_kitbash_bake_preview_dialog = null
	_kitbash_bake_preview_status_label = null
	_kitbash_bake_preview_root_label = null
	_kitbash_bake_preview_preview_size_spin = null
	_kitbash_bake_preview_final_size_spin = null
	_kitbash_bake_preview_padding_spin = null
	_kitbash_bake_preview_margin_spin = null
	_kitbash_bake_preview_packing_option = null
	_kitbash_bake_preview_collapse_shared_check = null
	_kitbash_bake_preview_preserve_groups_check = null
	_kitbash_bake_preview_emission_check = null
	_kitbash_bake_preview_collision_check = null
	_kitbash_bake_preview_instantiate_check = null
	_kitbash_bake_preview_output_root_edit = null
	_kitbash_bake_preview_rebuild_button = null
	_kitbash_bake_preview_armorpaint_button = null
	_kitbash_bake_preview_source_mesh_rect = null
	_kitbash_bake_preview_baked_mesh_rect = null
	_kitbash_bake_preview_uv_rect = null
	_kitbash_bake_preview_albedo_rect = null
	_kitbash_bake_preview_normal_rect = null
	_kitbash_bake_preview_orm_rect = null
	_kitbash_bake_preview_material_id_rect = null
	_kitbash_bake_preview_emission_rect = null
	_kitbash_bake_preview_summary_text = null
	_kitbash_bake_session.clear()
	_companion_map_generation_session.clear()
	_dispose_node(_move_dialog)
	_move_dialog = null
	_move_destination_edit = null
	_dispose_node(_move_folder_dialog)
	_move_folder_dialog = null
	_move_pending_paths = PackedStringArray()
	_dispose_node(_mesh_chunk_dialog)
	_mesh_chunk_dialog = null
	_mesh_chunk_status_label = null
	_mesh_chunk_grid_spin = null
	_mesh_chunk_summary_text = null
	_mesh_chunk_session.clear()
	_dispose_node(_mesh_slice_dialog)
	_mesh_slice_dialog = null
	_mesh_slice_status_label = null
	_mesh_slice_x_check = null
	_mesh_slice_y_check = null
	_mesh_slice_z_check = null
	_mesh_slice_x_spin = null
	_mesh_slice_y_spin = null
	_mesh_slice_z_spin = null
	_mesh_slice_preview_rect = null
	_mesh_slice_summary_text = null
	_mesh_slice_session.clear()
	_dispose_node(_mesh_heightmap_dialog)
	_mesh_heightmap_dialog = null
	_mesh_heightmap_status_label = null
	_mesh_heightmap_side_option = null
	_mesh_heightmap_width_spin = null
	_mesh_heightmap_height_spin = null
	_mesh_heightmap_invert_check = null
	_mesh_heightmap_preview_rect = null
	_mesh_heightmap_summary_text = null
	_mesh_heightmap_session.clear()
	_filesystem_refresh_pending = false
	_dispose_node(_poser_dialog)
	_poser_dialog = null
	_dispose_node(_poser_file_dialog)
	_poser_file_dialog = null
	_poser_status_label = null
	_terrain3d_image_reimport_queue = PackedStringArray()
	_terrain3d_image_reimport_requested = false
	set_process(false)


func _process(_delta: float) -> void:
	if _terrain3d_image_reimport_requested:
		_flush_terrain3d_image_reimport_queue()
	if _filesystem_refresh_pending:
		_flush_filesystem_refresh()
	if not _companion_map_generation_session.is_empty():
		_poll_companion_map_generation()
	if not _texture_utility_session.is_empty():
		_poll_texture_utility_session()
	var kitbash_pending_any: Variant = _kitbash_bake_session.get("pending_operation", {}) if not _kitbash_bake_session.is_empty() else {}
	var kitbash_pending: Dictionary = kitbash_pending_any if kitbash_pending_any is Dictionary else {}
	if not _kitbash_bake_session.is_empty() and not kitbash_pending.is_empty():
		_kitbash_bake_poll_pending_operation()
	if not _terrain3d_image_reimport_requested and not _filesystem_refresh_pending and _companion_map_generation_session.is_empty() and _texture_utility_session.is_empty() and (_kitbash_bake_session.is_empty() or kitbash_pending.is_empty()):
		set_process(false)


func _dispose_node(node: Variant) -> void:
	if not is_instance_valid(node):
		return
	if node.is_inside_tree():
		node.queue_free()
	else:
		node.free()


func _instantiate_plugin(path: String) -> Object:
	var script_res: Script = load(path)
	if script_res == null:
		push_warning("Densetsu Suite: failed to load helper plugin script: " + path)
		return null
	if script_res.has_method("can_instantiate") and not script_res.can_instantiate():
		push_warning("Densetsu Suite: helper script is not instantiable: " + path)
		return null
	var instance: Object = script_res.new()
	if instance == null:
		push_warning("Densetsu Suite: failed to instantiate helper plugin script: " + path)
	return instance


func _build_tool_menus() -> void:
	_clear_tool_menus()
	_tool_action_map.clear()

	_tool_root_menu = PopupMenu.new()
	_tool_root_menu.name = &"DensetsuToolsRootMenu"

	var scene_menu: PopupMenu = _create_tool_submenu("Scene")
	var geometry_menu: PopupMenu = _create_tool_submenu("Geometry")
	var textures_menu: PopupMenu = _create_tool_submenu("Textures")
	var animation_menu: PopupMenu = _create_tool_submenu("Animation")
	var maintenance_menu: PopupMenu = _create_tool_submenu("Maintenance")
	var assets_menu: PopupMenu = _create_tool_submenu("Assets")

	_register_tool_menu_item(scene_menu, ToolMenuId.SPREAD_SELECTED_ON_FLOOR, "Spread Selected On Floor", _on_tool_spread_selected_on_floor)
	scene_menu.add_separator()
	_register_tool_menu_item(scene_menu, ToolMenuId.SELECT_SAME_MESH, "Select Nodes With Same Mesh As Selected", _on_tool_select_same_mesh_nodes)
	_register_tool_menu_item(scene_menu, ToolMenuId.SELECT_INTERSECTING_MESH, "Select Nodes Intersecting Selected Mesh", _on_tool_select_intersecting_mesh_nodes)
	_register_tool_menu_item(scene_menu, ToolMenuId.PRUNE_OCCLUDED, "Prune Occluded MeshInstances (Current Scene/Selection)", _on_tool_prune_occluded_mesh_instances)

	_register_tool_menu_item(geometry_menu, ToolMenuId.PACK_STATIC_MESH, "Pack to Static Mesh (Selected)", _on_tool_static_pack)
	_register_tool_menu_item(geometry_menu, ToolMenuId.PACK_TERRAIN_PREFAB_ROCK_FULL, "Pack Terrain Prefab: Rock / Full", _on_tool_pack_terrain_prefab_rock_full)
	_register_tool_menu_item(geometry_menu, ToolMenuId.PACK_TERRAIN_PREFAB_ROCK_HALF, "Pack Terrain Prefab: Rock / Half", _on_tool_pack_terrain_prefab_rock_half)
	_register_tool_menu_item(geometry_menu, ToolMenuId.PACK_TERRAIN_PREFAB_ROCK_CLIFF, "Pack Terrain Prefab: Rock / Cliff", _on_tool_pack_terrain_prefab_rock_cliff)
	_register_tool_menu_item(geometry_menu, ToolMenuId.PACK_TERRAIN_PREFAB_FOLIAGE_TREE, "Pack Terrain Prefab: Foliage / Tree", _on_tool_pack_terrain_prefab_foliage_tree)
	_register_tool_menu_item(geometry_menu, ToolMenuId.PACK_TERRAIN_PREFAB_FOLIAGE_BUSH, "Pack Terrain Prefab: Foliage / Bush", _on_tool_pack_terrain_prefab_foliage_bush)
	_register_tool_menu_item(geometry_menu, ToolMenuId.PACK_TERRAIN_PREFAB_FOLIAGE_SPECIAL, "Pack Terrain Prefab: Foliage / Special", _on_tool_pack_terrain_prefab_foliage_special)
	_register_tool_menu_item(geometry_menu, ToolMenuId.PACK_TERRAIN_PREFAB_FOLIAGE_GRASS, "Pack Terrain Prefab: Foliage / Grass", _on_tool_pack_terrain_prefab_foliage_grass)
	geometry_menu.add_separator()
	_register_tool_menu_item(geometry_menu, ToolMenuId.EXTRACT_ARRAY_PER_FILE, "Extract ArrayMeshes (Per File)", _on_tool_extract_mesh_per_file)
	_register_tool_menu_item(geometry_menu, ToolMenuId.EXTRACT_ARRAY_COMMON, "Extract ArrayMeshes (Common)", _on_tool_extract_mesh_common)
	_register_tool_menu_item(geometry_menu, ToolMenuId.EXTRACT_MATERIAL_PER_FILE, "Extract Material Meshes (Per File)", _on_tool_extract_material_per_file)
	_register_tool_menu_item(geometry_menu, ToolMenuId.EXTRACT_MATERIAL_COMMON, "Extract Material Meshes (Common)", _on_tool_extract_material_common)
	_register_tool_menu_item(geometry_menu, ToolMenuId.EXTRACT_COMBINED_PER_FILE, "Extract Combined Mesh (Per File)", _on_tool_extract_combined_per_file)
	_register_tool_menu_item(geometry_menu, ToolMenuId.EXTRACT_COMBINED_COMMON, "Extract Combined Mesh (Common)", _on_tool_extract_combined_common)
	geometry_menu.add_separator()
	_register_tool_menu_item(geometry_menu, ToolMenuId.PIVOT_CENTER_MASS, "Reassign Pivot (Center Mass)", _on_tool_pivot_center_mass)
	_register_tool_menu_item(geometry_menu, ToolMenuId.PIVOT_CENTER_BOTTOM, "Reassign Pivot (Center Bottom)", _on_tool_pivot_center_bottom)
	geometry_menu.add_separator()
	_register_tool_menu_item(geometry_menu, ToolMenuId.CONVERT_MESH_RES_TO_OBJ, "Convert Mesh TRES_RES to OBJ (Selected)", _on_tool_convert_mesh_res_to_obj)
	_register_tool_menu_item(geometry_menu, ToolMenuId.SUBDIVIDE_MESH_TO_OBJ, "Subdivide Mesh -> OBJ (1x/2x/4x)", _on_tool_subdivide_mesh_to_obj)
	geometry_menu.add_separator()
	_register_tool_menu_item(geometry_menu, ToolMenuId.SCALE_SELECTED_MESH_FILES_OVERWRITE_2X, "Scale Selected Mesh Files x2 (Overwrite)", _on_tool_scale_selected_mesh_files_overwrite_2x)
	_register_tool_menu_item(geometry_menu, ToolMenuId.SCALE_SELECTED_MESH_FILES_OVERWRITE_10X, "Scale Selected Mesh Files x10 (Overwrite)", _on_tool_scale_selected_mesh_files_overwrite_10x)
	_register_tool_menu_item(geometry_menu, ToolMenuId.SCALE_SELECTED_MESH_FILES_OVERWRITE_025X, "Scale Selected Mesh Files x0.25 (Overwrite)", _on_tool_scale_selected_mesh_files_overwrite_025x)
	_register_tool_menu_item(geometry_menu, ToolMenuId.SCALE_SELECTED_MESH_FILES_OVERWRITE_01X, "Scale Selected Mesh Files x0.1 (Overwrite)", _on_tool_scale_selected_mesh_files_overwrite_01x)
	_register_tool_menu_item(geometry_menu, ToolMenuId.FLIP_SELECTED_MESH_FILES_OVERWRITE_H_SIDES, "Flip Selected Mesh Files H (Sides) (Overwrite)", _on_tool_flip_mesh_files_overwrite_h_sides)
	_register_tool_menu_item(geometry_menu, ToolMenuId.FLIP_SELECTED_MESH_FILES_OVERWRITE_H_DEPTH, "Flip Selected Mesh Files H (Depth) (Overwrite)", _on_tool_flip_mesh_files_overwrite_h_depth)
	_register_tool_menu_item(geometry_menu, ToolMenuId.FLIP_SELECTED_MESH_FILES_OVERWRITE_V, "Flip Selected Mesh Files V (Overwrite)", _on_tool_flip_mesh_files_overwrite_v)
	_register_tool_menu_item(geometry_menu, ToolMenuId.ROTATE_SELECTED_MESH_FILES_OVERWRITE_X_CW, "Rotate Selected Mesh Files 90 X Clockwise (Overwrite)", _on_tool_rotate_mesh_files_overwrite_x_cw)
	_register_tool_menu_item(geometry_menu, ToolMenuId.ROTATE_SELECTED_MESH_FILES_OVERWRITE_Y_CW, "Rotate Selected Mesh Files 90 Y Clockwise (Overwrite)", _on_tool_rotate_mesh_files_overwrite_y_cw)
	_register_tool_menu_item(geometry_menu, ToolMenuId.ROTATE_SELECTED_MESH_FILES_OVERWRITE_Z_CW, "Rotate Selected Mesh Files 90 Z Clockwise (Overwrite)", _on_tool_rotate_mesh_files_overwrite_z_cw)
	_register_tool_menu_item(geometry_menu, ToolMenuId.FLIP_MODEL_NORMALS_SELECTED, "Flip Model Normals (Selected, Copy)", _on_tool_flip_model_normals_selected)
	geometry_menu.add_separator()
	_register_tool_menu_item(geometry_menu, ToolMenuId.SLICE_SELECTED_MESH_FILES_DIALOG, "Slice Mesh Files...", _on_tool_slice_mesh_files_dialog)
	_register_tool_menu_item(geometry_menu, ToolMenuId.SLICE_SELECTED_MESH_FILES_HORIZONTAL_XZ_3, "2 Slices Horizontal (XZ)", _on_tool_slice_mesh_files_horizontal_xz_3)
	_register_tool_menu_item(geometry_menu, ToolMenuId.SLICE_SELECTED_MESH_FILES_VERTICAL_XY_3, "2 Slices Vertical (XY)", _on_tool_slice_mesh_files_vertical_xy_3)
	_register_tool_menu_item(geometry_menu, ToolMenuId.SLICE_SELECTED_MESH_FILES_VERTICAL_YZ_3, "2 Slices Vertical (YZ)", _on_tool_slice_mesh_files_vertical_yz_3)
	_register_tool_menu_item(geometry_menu, ToolMenuId.SLICE_SELECTED_MESH_FILES_GRID_3X3X3, "3x3x3 Grid Slices", _on_tool_slice_mesh_files_grid_3x3x3)
	_register_tool_menu_item(geometry_menu, ToolMenuId.CONVERT_SELECTED_MESH_TO_CSG, "Convert Selected MeshInstance3D to CSGMesh3D", _on_tool_convert_selected_mesh_to_csg)
	_register_tool_menu_item(geometry_menu, ToolMenuId.CHUNK_SELECTED_SCENE_MESH, "Chunk Selected Mesh...", _on_tool_chunk_selected_scene_mesh)
	_register_tool_menu_item(geometry_menu, ToolMenuId.HEIGHTMAP_FROM_SELECTED_SCENE_MESH, "Generate Heightmap From Selected Mesh...", _on_tool_heightmap_from_selected_scene_mesh)
	_register_tool_menu_item(geometry_menu, ToolMenuId.REPLACE_MESH_REFS_WITH_OBJ, "Replace Scene TRES_RES Mesh Refs With Selected OBJ", _on_tool_replace_mesh_refs_with_obj)
	_register_tool_menu_item(geometry_menu, ToolMenuId.REPLACE_MESH_REFS_WITH_OBJ_PROJECT, "Replace TRES_RES Mesh Refs With OBJ (Project-Wide)", _on_tool_replace_mesh_refs_with_obj_project)

	_register_tool_menu_item(textures_menu, ToolMenuId.OPEN_TEXTURE_UTILITY, "Open Texture Utility", _on_tool_open_texture_utility)
	textures_menu.add_separator()
	_register_tool_menu_item(textures_menu, ToolMenuId.RESIZE_OVERWRITE, "Resize Textures POT (Overwrite)", _on_tool_resize_overwrite)
	_register_tool_menu_item(textures_menu, ToolMenuId.RESIZE_COPY, "Resize Textures POT (Copy)", _on_tool_resize_copy)
	textures_menu.add_separator()
	_register_tool_menu_item(textures_menu, ToolMenuId.FLIP_IMAGE_H, "Flip Image Horizontal (Copy)", _on_tool_flip_image_h)
	_register_tool_menu_item(textures_menu, ToolMenuId.FLIP_IMAGE_V, "Flip Image Vertical (Copy)", _on_tool_flip_image_v)
	_register_tool_menu_item(textures_menu, ToolMenuId.ROTATE_IMAGE_90, "Rotate Image 90 (Copy)", _on_tool_rotate_image_90)
	_register_tool_menu_item(textures_menu, ToolMenuId.ROTATE_IMAGE_180, "Rotate Image 180 (Copy)", _on_tool_rotate_image_180)
	_register_tool_menu_item(textures_menu, ToolMenuId.ROTATE_IMAGE_270, "Rotate Image 270 (Copy)", _on_tool_rotate_image_270)
	textures_menu.add_separator()
	_register_tool_menu_item(textures_menu, ToolMenuId.GENERATE_MISSING_COMPANION_MAPS_SELECTED, "Generate Missing Companion Maps (Selection)", _on_tool_generate_missing_companion_maps_selected)
	_register_tool_menu_item(textures_menu, ToolMenuId.GENERATE_ALL_COMPANION_MAPS_SELECTED, "Generate All Companion Maps (Selection)", _on_tool_generate_all_companion_maps_selected)
	_register_tool_menu_item(textures_menu, ToolMenuId.GENERATE_MISSING_COMPANION_MAPS_CURRENT_FOLDER, "Generate Missing Companion Maps (Current Folder Recursive)", _on_tool_generate_missing_companion_maps_current_folder)
	_register_tool_menu_item(textures_menu, ToolMenuId.CLEANUP_ORPHAN_COMPANION_MAPS_SELECTED, "Cleanup Orphan Companion Maps (Selection)", _on_tool_cleanup_orphan_companion_maps_selected)
	_register_tool_menu_item(textures_menu, ToolMenuId.CLEANUP_ALL_COMPANION_MAPS_SELECTED, "Cleanup All Companion Maps (Selection)", _on_tool_cleanup_all_companion_maps_selected)
	_register_tool_menu_item(textures_menu, ToolMenuId.CLEANUP_ORPHAN_COMPANION_MAPS_CURRENT_FOLDER_NON_RECURSIVE, "Cleanup Orphan Companion Maps (Current Folder)", _on_tool_cleanup_orphan_companion_maps_current_folder_non_recursive)
	_register_tool_menu_item(textures_menu, ToolMenuId.CLEANUP_ORPHAN_COMPANION_MAPS_CURRENT_FOLDER, "Cleanup Orphan Companion Maps (Current Folder Recursive)", _on_tool_cleanup_orphan_companion_maps_current_folder)
	_register_tool_menu_item(textures_menu, ToolMenuId.CLEANUP_ALL_COMPANION_MAPS_CURRENT_FOLDER_NON_RECURSIVE, "Cleanup All Companion Maps (Current Folder)", _on_tool_cleanup_all_companion_maps_current_folder_non_recursive)
	_register_tool_menu_item(textures_menu, ToolMenuId.CLEANUP_ALL_COMPANION_MAPS_CURRENT_FOLDER, "Cleanup All Companion Maps (Current Folder Recursive)", _on_tool_cleanup_all_companion_maps_current_folder)
	textures_menu.add_separator()
	_register_tool_menu_item(textures_menu, ToolMenuId.TERRAIN3D_IMPORT_SELECTED_IMAGES, "Apply Terrain3D Image Import Standards (Selection)", _on_tool_terrain3d_import_selected_images)
	_register_tool_menu_item(textures_menu, ToolMenuId.TERRAIN3D_IMPORT_CURRENT_FOLDER_IMAGES, "Apply Terrain3D Image Import Standards (Current Folder Recursive)", _on_tool_terrain3d_import_current_folder_images)

	_register_tool_menu_item(animation_menu, ToolMenuId.ENABLE_ANIM_IMPORT_PERSISTENCE, "Enable Imported Animation Persistence (Selected)", _on_tool_enable_anim_import_persistence)

	_register_tool_menu_item(maintenance_menu, ToolMenuId.FORCE_THUMBNAIL_REFRESH, "Force Thumbnail Refresh", _on_tool_force_thumbnail_refresh)
	_register_tool_menu_item(maintenance_menu, ToolMenuId.FORCE_THUMBNAIL_REFRESH_SELECTED, "Force Thumbnail Refresh (Selected)", _on_tool_force_thumbnail_refresh_selected)
	maintenance_menu.add_separator()
	_register_tool_menu_item(maintenance_menu, ToolMenuId.FORCE_SCENE_FILTER_DRY, "Force Scene Material Filtering (Current Scene, Dry Run)", _on_tool_force_scene_filter_dry)
	_register_tool_menu_item(maintenance_menu, ToolMenuId.FORCE_SCENE_FILTER_RUN, "Force Scene Material Filtering (Current Scene)", _on_tool_force_scene_filter_run)
	maintenance_menu.add_separator()
	_register_tool_menu_item(maintenance_menu, ToolMenuId.CLEANUP_ORPHAN_IMPORT_SIDECARS_PROJECT, "Cleanup Orphan .import Sidecars (Project)", _on_tool_cleanup_orphan_import_sidecars_project)
	_register_tool_menu_item(maintenance_menu, ToolMenuId.RELINK_MISSING_ASSETS_ACTIVE_SCENE_DRY, "Relink Missing Assets (Active Scene/Selection, Dry Run)", _on_tool_relink_missing_assets_active_scene_dry)
	_register_tool_menu_item(maintenance_menu, ToolMenuId.RELINK_MISSING_ASSETS_ACTIVE_SCENE_RUN, "Relink Missing Assets (Active Scene/Selection)", _on_tool_relink_missing_assets_active_scene_run)

	_register_tool_menu_item(assets_menu, ToolMenuId.MOVE_SELECTED_TO_FOLDER, "Move Selected To Folder...", _on_tool_move_selected_to_folder)
	assets_menu.add_separator()
	_register_tool_menu_item(assets_menu, ToolMenuId.BAKE_SELECTED_TERRAIN_BLEND_MATERIALS, "Bake Selected Terrain Blend Materials", _on_tool_bake_selected_terrain_blend_materials)
	_register_tool_menu_item(assets_menu, ToolMenuId.BAKE_ALL_TERRAIN_BLEND_MATERIALS_IN_SCENE, "Bake All Terrain Blend Materials In Scene", _on_tool_bake_all_terrain_blend_materials_in_scene)
	assets_menu.add_separator()
	_register_tool_menu_item(assets_menu, ToolMenuId.BAKE_SELECTED_STATIC_PBR_MESHES, "Bake Selected Static PBR Meshes", _on_tool_bake_selected_static_pbr_meshes)
	_register_tool_menu_item(assets_menu, ToolMenuId.BAKE_SELECTED_FILESYSTEM_MESH_ASSETS, "Bake Selected FileSystem Mesh Assets", _on_tool_bake_selected_filesystem_mesh_assets)
	_register_tool_menu_item(assets_menu, ToolMenuId.BAKE_SELECTED_KITBASH_COMPOSITE_SINGLE_MATERIAL, "Bake Selected Group to Single Mesh", _on_tool_bake_selected_kitbash_composite_single_material)
	assets_menu.add_separator()
	_register_tool_menu_item(assets_menu, ToolMenuId.BAKE_ENVIRONMENT_CONTROL_MAP_SELECTED, "Bake Environment Control Map (Selected Root)", _on_tool_bake_environment_control_map_selected)
	_register_tool_menu_item(assets_menu, ToolMenuId.BAKE_ENVIRONMENT_CONTROL_MAP_CURRENT_SCENE, "Bake Environment Control Map (Current Scene)", _on_tool_bake_environment_control_map_current_scene)
	assets_menu.add_separator()
	_register_tool_menu_item(assets_menu, ToolMenuId.POSER_CR2_TO_GLTF, "Convert Poser CR2 to glTF...", _on_tool_poser_cr2_to_gltf)

	add_tool_submenu_item(DENSETSU_TOOL_MENU_ROOT, _tool_root_menu)

	_build_scene_tool_button()


func _create_tool_submenu(label: String) -> PopupMenu:
	var submenu := PopupMenu.new()
	submenu.name = StringName("%sMenu" % label)
	submenu.id_pressed.connect(_on_tool_menu_id_pressed)
	_tool_root_menu.add_child(submenu)
	_tool_root_menu.add_submenu_item(label, String(submenu.name))
	return submenu


func _build_scene_tool_button() -> void:
	_remove_scene_tool_button()
	_scene_tool_button = MenuButton.new()
	_scene_tool_button.name = &"DensetsuSceneToolsButton"
	_scene_tool_button.text = "Scene Tools"
	_scene_tool_button.tooltip_text = "Scene-only Densetsu tools."
	var popup := _scene_tool_button.get_popup()
	popup.id_pressed.connect(_on_tool_menu_id_pressed)
	_register_tool_menu_item(popup, ToolMenuId.SPREAD_SELECTED_ON_FLOOR, "Spread Selected On Floor", _on_tool_spread_selected_on_floor)
	_register_tool_menu_item(popup, ToolMenuId.SELECT_SAME_MESH, "Select Nodes With Same Mesh As Selected", _on_tool_select_same_mesh_nodes)
	_register_tool_menu_item(popup, ToolMenuId.SELECT_INTERSECTING_MESH, "Select Nodes Intersecting Selected Mesh", _on_tool_select_intersecting_mesh_nodes)
	_register_tool_menu_item(popup, ToolMenuId.PRUNE_OCCLUDED, "Prune Occluded MeshInstances (Current Scene/Selection)", _on_tool_prune_occluded_mesh_instances)
	popup.add_separator()
	_register_tool_menu_item(popup, ToolMenuId.PACK_TERRAIN_PREFAB_ROCK_FULL, "Pack Terrain Prefab: Rock / Full", _on_tool_pack_terrain_prefab_rock_full)
	_register_tool_menu_item(popup, ToolMenuId.PACK_TERRAIN_PREFAB_ROCK_HALF, "Pack Terrain Prefab: Rock / Half", _on_tool_pack_terrain_prefab_rock_half)
	_register_tool_menu_item(popup, ToolMenuId.PACK_TERRAIN_PREFAB_ROCK_CLIFF, "Pack Terrain Prefab: Rock / Cliff", _on_tool_pack_terrain_prefab_rock_cliff)
	_register_tool_menu_item(popup, ToolMenuId.PACK_TERRAIN_PREFAB_FOLIAGE_TREE, "Pack Terrain Prefab: Foliage / Tree", _on_tool_pack_terrain_prefab_foliage_tree)
	_register_tool_menu_item(popup, ToolMenuId.PACK_TERRAIN_PREFAB_FOLIAGE_BUSH, "Pack Terrain Prefab: Foliage / Bush", _on_tool_pack_terrain_prefab_foliage_bush)
	_register_tool_menu_item(popup, ToolMenuId.PACK_TERRAIN_PREFAB_FOLIAGE_SPECIAL, "Pack Terrain Prefab: Foliage / Special", _on_tool_pack_terrain_prefab_foliage_special)
	_register_tool_menu_item(popup, ToolMenuId.PACK_TERRAIN_PREFAB_FOLIAGE_GRASS, "Pack Terrain Prefab: Foliage / Grass", _on_tool_pack_terrain_prefab_foliage_grass)
	_register_tool_menu_item(popup, ToolMenuId.CONVERT_SELECTED_MESH_TO_CSG, "Convert Selected MeshInstance3D to CSGMesh3D", _on_tool_convert_selected_mesh_to_csg)
	_register_tool_menu_item(popup, ToolMenuId.CHUNK_SELECTED_SCENE_MESH, "Chunk Selected Mesh...", _on_tool_chunk_selected_scene_mesh)
	_register_tool_menu_item(popup, ToolMenuId.HEIGHTMAP_FROM_SELECTED_SCENE_MESH, "Generate Heightmap From Selected Mesh...", _on_tool_heightmap_from_selected_scene_mesh)
	popup.add_separator()
	_register_tool_menu_item(popup, ToolMenuId.BAKE_SELECTED_TERRAIN_BLEND_MATERIALS, "Bake Selected Terrain Blend Materials", _on_tool_bake_selected_terrain_blend_materials)
	_register_tool_menu_item(popup, ToolMenuId.BAKE_ALL_TERRAIN_BLEND_MATERIALS_IN_SCENE, "Bake All Terrain Blend Materials In Scene", _on_tool_bake_all_terrain_blend_materials_in_scene)
	_register_tool_menu_item(popup, ToolMenuId.BAKE_SELECTED_STATIC_PBR_MESHES, "Bake Selected Static PBR Meshes", _on_tool_bake_selected_static_pbr_meshes)
	_register_tool_menu_item(popup, ToolMenuId.BAKE_SELECTED_KITBASH_COMPOSITE_SINGLE_MATERIAL, "Bake Selected Group to Single Mesh", _on_tool_bake_selected_kitbash_composite_single_material)
	_register_tool_menu_item(popup, ToolMenuId.BAKE_ENVIRONMENT_CONTROL_MAP_SELECTED, "Bake Environment Control Map (Selected Root)", _on_tool_bake_environment_control_map_selected)
	_register_tool_menu_item(popup, ToolMenuId.BAKE_ENVIRONMENT_CONTROL_MAP_CURRENT_SCENE, "Bake Environment Control Map (Current Scene)", _on_tool_bake_environment_control_map_current_scene)
	add_control_to_container(EditorPlugin.CONTAINER_SPATIAL_EDITOR_MENU, _scene_tool_button)


func _remove_scene_tool_button() -> void:
	if _scene_tool_button == null:
		return
	remove_control_from_container(EditorPlugin.CONTAINER_SPATIAL_EDITOR_MENU, _scene_tool_button)
	_scene_tool_button.queue_free()
	_scene_tool_button = null


func _register_tool_menu_item(menu: PopupMenu, id: int, label: String, callback: Callable) -> void:
	menu.add_item(label, id)
	_tool_action_map[id] = callback


func _on_tool_menu_id_pressed(id: int) -> void:
	var callback_variant: Variant = _tool_action_map.get(id, null)
	if callback_variant == null:
		push_warning("Densetsu Suite: Unhandled tool menu id %d" % id)
		return
	var callback: Callable = callback_variant
	if callback.is_valid():
		callback.call()


func _clear_tool_menus() -> void:
	remove_tool_menu_item(DENSETSU_TOOL_MENU_ROOT)
	_remove_scene_tool_button()
	_tool_action_map.clear()
	_dispose_node(_tool_root_menu)
	_tool_root_menu = null


func _build_new_map_dialog() -> void:
	_dispose_node(_new_map_dialog)
	_new_map_dialog = FileDialog.new()
	_new_map_dialog.title = "Create New Densetsu Map"
	_new_map_dialog.access = FileDialog.ACCESS_RESOURCES
	_new_map_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_new_map_dialog.filters = PackedStringArray(["*.tscn ; Godot Scene"])
	_new_map_dialog.file_selected.connect(_on_new_map_file_selected)
	add_child(_new_map_dialog)


func _build_mesh_ref_replace_dialog() -> void:
	_dispose_node(_mesh_ref_replace_dialog)

	_mesh_ref_replace_dialog = ConfirmationDialog.new()
	_mesh_ref_replace_dialog.title = "Replace Mesh References With OBJ"
	_mesh_ref_replace_dialog.ok_button_text = "Run"
	_mesh_ref_replace_dialog.confirmed.connect(_on_mesh_ref_replace_dialog_confirmed)
	add_child(_mesh_ref_replace_dialog)

	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.custom_minimum_size = Vector2(640, 0)
	_mesh_ref_replace_dialog.add_child(root_box)

	var intro: Label = Label.new()
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.text = "Project-wide replacement with conflict controls. Recommended flow: keep Dry Run ON first, check report, then apply."
	root_box.add_child(intro)

	_mesh_ref_replace_scope_current_folder_check = CheckBox.new()
	_mesh_ref_replace_scope_current_folder_check.text = "Use Current Filesystem Folder as Candidate Scope"
	_mesh_ref_replace_scope_current_folder_check.button_pressed = true
	root_box.add_child(_mesh_ref_replace_scope_current_folder_check)

	_mesh_ref_replace_dry_run_check = CheckBox.new()
	_mesh_ref_replace_dry_run_check.text = "Dry Run (Preview Only)"
	_mesh_ref_replace_dry_run_check.button_pressed = true
	root_box.add_child(_mesh_ref_replace_dry_run_check)

	_mesh_ref_replace_same_folder_check = CheckBox.new()
	_mesh_ref_replace_same_folder_check.text = "Same Folder OBJ Only (Safe)"
	_mesh_ref_replace_same_folder_check.button_pressed = true
	_mesh_ref_replace_same_folder_check.toggled.connect(_on_mesh_ref_same_folder_toggled)
	root_box.add_child(_mesh_ref_replace_same_folder_check)

	_mesh_ref_replace_allow_fallback_check = CheckBox.new()
	_mesh_ref_replace_allow_fallback_check.text = "Allow Basename Fallback Across Scope (Use with care)"
	_mesh_ref_replace_allow_fallback_check.button_pressed = false
	_mesh_ref_replace_allow_fallback_check.disabled = true
	root_box.add_child(_mesh_ref_replace_allow_fallback_check)

	var note: Label = Label.new()
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.text = "Target scan is project-wide. Candidate scope limits which OBJ/TRES assets are considered. Missing same-folder OBJ is skipped. Ambiguous fallback is skipped and reported."
	root_box.add_child(note)


func _build_mesh_ref_replace_report_dialog() -> void:
	_dispose_node(_mesh_ref_replace_report_dialog)

	_mesh_ref_replace_report_dialog = AcceptDialog.new()
	_mesh_ref_replace_report_dialog.title = "OBJ Replacement Report"
	_mesh_ref_replace_report_dialog.ok_button_text = "Close"
	_mesh_ref_replace_report_dialog.min_size = Vector2i(420, 280)
	add_child(_mesh_ref_replace_report_dialog)

	_mesh_ref_replace_report_text = TextEdit.new()
	_mesh_ref_replace_report_text.custom_minimum_size = Vector2(360, 220)
	_mesh_ref_replace_report_text.editable = false
	_mesh_ref_replace_report_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mesh_ref_replace_report_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mesh_ref_replace_report_dialog.add_child(_mesh_ref_replace_report_text)


func _build_tool_log_dialog() -> void:
	_dispose_node(_tool_log_dialog)

	_tool_log_dialog = AcceptDialog.new()
	_tool_log_dialog.title = "Densetsu Tool Log"
	_tool_log_dialog.ok_button_text = "Close"
	_tool_log_dialog.min_size = Vector2i(540, 340)
	add_child(_tool_log_dialog)

	_tool_log_text = TextEdit.new()
	_tool_log_text.custom_minimum_size = Vector2(500, 300)
	_tool_log_text.editable = false
	_tool_log_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tool_log_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tool_log_dialog.add_child(_tool_log_text)


func _build_texture_utility_dialog() -> void:
	_dispose_node(_texture_utility_dialog)

	_texture_utility_dialog = AcceptDialog.new()
	_texture_utility_dialog.title = "Texture Utility"
	_texture_utility_dialog.ok_button_text = "Run Utility"
	_texture_utility_dialog.min_size = Vector2i(920, 700)
	_texture_utility_dialog.confirmed.connect(_on_texture_utility_confirmed)
	_texture_utility_dialog.canceled.connect(_on_texture_utility_canceled)
	add_child(_texture_utility_dialog)
	_texture_utility_dialog.add_cancel_button("Close")
	_texture_utility_run_button = _texture_utility_dialog.get_ok_button()

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(880, 640)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_texture_utility_dialog.add_child(scroll)

	var root_box := VBoxContainer.new()
	root_box.custom_minimum_size = Vector2(840, 0)
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(root_box)

	_texture_utility_status_label = Label.new()
	_texture_utility_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_texture_utility_status_label)

	_texture_utility_scope_label = Label.new()
	_texture_utility_scope_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_texture_utility_scope_label)

	var controls_grid := GridContainer.new()
	controls_grid.columns = 2
	controls_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(controls_grid)

	_texture_utility_recursive_check = CheckBox.new()
	_texture_utility_recursive_check.text = "Recursive folders"
	controls_grid.add_child(_texture_utility_recursive_check)
	controls_grid.add_child(Control.new())

	_texture_utility_upscale_check = CheckBox.new()
	_texture_utility_upscale_check.text = "1. Upscale"
	_texture_utility_upscale_check.toggled.connect(_on_texture_utility_stage_toggled)
	controls_grid.add_child(_texture_utility_upscale_check)
	_texture_utility_upscale_mode_option = OptionButton.new()
	_texture_utility_upscale_mode_option.add_item("xBRZ 2x", 0)
	_texture_utility_upscale_mode_option.add_item("xBRZ 4x", 1)
	controls_grid.add_child(_texture_utility_upscale_mode_option)

	_texture_utility_pot_check = CheckBox.new()
	_texture_utility_pot_check.text = "2. Normalize to PoT"
	_texture_utility_pot_check.toggled.connect(_on_texture_utility_stage_toggled)
	controls_grid.add_child(_texture_utility_pot_check)
	_texture_utility_pot_target_option = OptionButton.new()
	_texture_utility_pot_target_option.add_item("512", 512)
	_texture_utility_pot_target_option.add_item("1024", 1024)
	_texture_utility_pot_target_option.add_item("2048", 2048)
	_texture_utility_pot_target_option.add_item("4096", 4096)
	_texture_utility_pot_target_option.select(1)
	controls_grid.add_child(_texture_utility_pot_target_option)

	_texture_utility_generation_check = CheckBox.new()
	_texture_utility_generation_check.text = "3. Generation"
	_texture_utility_generation_check.toggled.connect(_on_texture_utility_stage_toggled)
	controls_grid.add_child(_texture_utility_generation_check)
	_texture_utility_generation_mode_option = OptionButton.new()
	_texture_utility_generation_mode_option.add_item("Generate Missing Companion Maps", 0)
	_texture_utility_generation_mode_option.add_item("Generate All Companion Maps", 1)
	controls_grid.add_child(_texture_utility_generation_mode_option)

	var output_label := Label.new()
	output_label.text = "Output Mode"
	controls_grid.add_child(output_label)
	_texture_utility_output_mode_option = OptionButton.new()
	_texture_utility_output_mode_option.add_item("Overwrite Source", 0)
	_texture_utility_output_mode_option.add_item("Copy / Variant Output", 1)
	controls_grid.add_child(_texture_utility_output_mode_option)

	_texture_utility_summary_text = TextEdit.new()
	_texture_utility_summary_text.custom_minimum_size = Vector2(820, 420)
	_texture_utility_summary_text.editable = false
	_texture_utility_summary_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texture_utility_summary_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(_texture_utility_summary_text)

	_refresh_texture_utility_dialog()


func _build_selected_mesh_bake_preview_dialog() -> void:
	_dispose_node(_selected_mesh_bake_preview_dialog)

	_selected_mesh_bake_preview_dialog = AcceptDialog.new()
	_selected_mesh_bake_preview_dialog.title = "Selected Mesh Texture Bake Preview"
	_selected_mesh_bake_preview_dialog.ok_button_text = "Commit Current Job"
	_selected_mesh_bake_preview_dialog.min_size = Vector2i(1120, 780)
	_selected_mesh_bake_preview_dialog.confirmed.connect(_on_selected_mesh_bake_preview_confirmed)
	_selected_mesh_bake_preview_dialog.canceled.connect(_on_selected_mesh_bake_preview_canceled)
	add_child(_selected_mesh_bake_preview_dialog)
	_selected_mesh_bake_preview_dialog.add_cancel_button("Close")

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1080, 720)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_selected_mesh_bake_preview_dialog.add_child(scroll)

	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.custom_minimum_size = Vector2(1040, 0)
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(root_box)

	_selected_mesh_bake_preview_status_label = Label.new()
	_selected_mesh_bake_preview_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_selected_mesh_bake_preview_status_label)

	_selected_mesh_bake_preview_job_label = Label.new()
	_selected_mesh_bake_preview_job_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_selected_mesh_bake_preview_job_label)

	var button_row: HBoxContainer = HBoxContainer.new()
	button_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(button_row)

	_selected_mesh_bake_preview_prev_button = Button.new()
	_selected_mesh_bake_preview_prev_button.text = "Previous"
	_selected_mesh_bake_preview_prev_button.pressed.connect(_on_selected_mesh_bake_preview_previous_pressed)
	button_row.add_child(_selected_mesh_bake_preview_prev_button)

	_selected_mesh_bake_preview_next_button = Button.new()
	_selected_mesh_bake_preview_next_button.text = "Next"
	_selected_mesh_bake_preview_next_button.pressed.connect(_on_selected_mesh_bake_preview_next_pressed)
	button_row.add_child(_selected_mesh_bake_preview_next_button)

	_selected_mesh_bake_preview_rebuild_button = Button.new()
	_selected_mesh_bake_preview_rebuild_button.text = "Rebuild Preview"
	_selected_mesh_bake_preview_rebuild_button.pressed.connect(_on_selected_mesh_bake_preview_rebuild_pressed)
	button_row.add_child(_selected_mesh_bake_preview_rebuild_button)

	var controls_grid: GridContainer = GridContainer.new()
	controls_grid.columns = 4
	controls_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(controls_grid)

	_selected_mesh_bake_preview_commit_mode_label = Label.new()
	_selected_mesh_bake_preview_commit_mode_label.text = "Commit Target"
	controls_grid.add_child(_selected_mesh_bake_preview_commit_mode_label)
	_selected_mesh_bake_preview_commit_mode_option = OptionButton.new()
	_selected_mesh_bake_preview_commit_mode_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selected_mesh_bake_preview_commit_mode_option.item_selected.connect(_on_selected_mesh_bake_preview_commit_mode_selected)
	controls_grid.add_child(_selected_mesh_bake_preview_commit_mode_option)

	_selected_mesh_bake_preview_unwrap_mode_label = Label.new()
	_selected_mesh_bake_preview_unwrap_mode_label.text = "Unwrap Mode"
	controls_grid.add_child(_selected_mesh_bake_preview_unwrap_mode_label)
	_selected_mesh_bake_preview_unwrap_mode_option = OptionButton.new()
	_selected_mesh_bake_preview_unwrap_mode_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selected_mesh_bake_preview_unwrap_mode_option.item_selected.connect(_on_selected_mesh_bake_preview_control_changed)
	controls_grid.add_child(_selected_mesh_bake_preview_unwrap_mode_option)

	var width_label: Label = Label.new()
	width_label.text = "Bake Width"
	controls_grid.add_child(width_label)
	_selected_mesh_bake_preview_width_spin = SpinBox.new()
	_selected_mesh_bake_preview_width_spin.min_value = 16
	_selected_mesh_bake_preview_width_spin.max_value = 8192
	_selected_mesh_bake_preview_width_spin.step = 16
	_selected_mesh_bake_preview_width_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selected_mesh_bake_preview_width_spin.value_changed.connect(_on_selected_mesh_bake_preview_control_changed)
	controls_grid.add_child(_selected_mesh_bake_preview_width_spin)

	var height_label: Label = Label.new()
	height_label.text = "Bake Height"
	controls_grid.add_child(height_label)
	_selected_mesh_bake_preview_height_spin = SpinBox.new()
	_selected_mesh_bake_preview_height_spin.min_value = 16
	_selected_mesh_bake_preview_height_spin.max_value = 8192
	_selected_mesh_bake_preview_height_spin.step = 16
	_selected_mesh_bake_preview_height_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selected_mesh_bake_preview_height_spin.value_changed.connect(_on_selected_mesh_bake_preview_control_changed)
	controls_grid.add_child(_selected_mesh_bake_preview_height_spin)

	_selected_mesh_bake_preview_output_scale_label = Label.new()
	_selected_mesh_bake_preview_output_scale_label.text = "Output Scale"
	controls_grid.add_child(_selected_mesh_bake_preview_output_scale_label)
	_selected_mesh_bake_preview_output_scale_option = OptionButton.new()
	_selected_mesh_bake_preview_output_scale_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for scale_value in [1, 2, 4]:
		var scale_item_index := _selected_mesh_bake_preview_output_scale_option.item_count
		_selected_mesh_bake_preview_output_scale_option.add_item("%dx" % scale_value)
		_selected_mesh_bake_preview_output_scale_option.set_item_metadata(scale_item_index, scale_value)
	_selected_mesh_bake_preview_output_scale_option.item_selected.connect(_on_selected_mesh_bake_preview_control_changed)
	controls_grid.add_child(_selected_mesh_bake_preview_output_scale_option)

	_selected_mesh_bake_preview_padding_label = Label.new()
	_selected_mesh_bake_preview_padding_label.text = "Unwrap Padding"
	controls_grid.add_child(_selected_mesh_bake_preview_padding_label)
	_selected_mesh_bake_preview_padding_spin = SpinBox.new()
	_selected_mesh_bake_preview_padding_spin.min_value = 0
	_selected_mesh_bake_preview_padding_spin.max_value = 64
	_selected_mesh_bake_preview_padding_spin.step = 1
	_selected_mesh_bake_preview_padding_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selected_mesh_bake_preview_padding_spin.value_changed.connect(_on_selected_mesh_bake_preview_control_changed)
	controls_grid.add_child(_selected_mesh_bake_preview_padding_spin)

	_selected_mesh_bake_preview_dilation_label = Label.new()
	_selected_mesh_bake_preview_dilation_label.text = "Edge Dilation"
	controls_grid.add_child(_selected_mesh_bake_preview_dilation_label)
	_selected_mesh_bake_preview_dilation_spin = SpinBox.new()
	_selected_mesh_bake_preview_dilation_spin.min_value = 0
	_selected_mesh_bake_preview_dilation_spin.max_value = 64
	_selected_mesh_bake_preview_dilation_spin.step = 1
	_selected_mesh_bake_preview_dilation_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selected_mesh_bake_preview_dilation_spin.value_changed.connect(_on_selected_mesh_bake_preview_control_changed)
	controls_grid.add_child(_selected_mesh_bake_preview_dilation_spin)

	_selected_mesh_bake_preview_emission_label = Label.new()
	_selected_mesh_bake_preview_emission_label.text = "Emission Export"
	controls_grid.add_child(_selected_mesh_bake_preview_emission_label)
	_selected_mesh_bake_preview_emission_check = CheckBox.new()
	_selected_mesh_bake_preview_emission_check.text = "Write emission map"
	_selected_mesh_bake_preview_emission_check.toggled.connect(_on_selected_mesh_bake_preview_control_changed)
	controls_grid.add_child(_selected_mesh_bake_preview_emission_check)

	var output_root_label: Label = Label.new()
	output_root_label.text = "Output Root"
	root_box.add_child(output_root_label)

	_selected_mesh_bake_preview_output_root_edit = LineEdit.new()
	_selected_mesh_bake_preview_output_root_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selected_mesh_bake_preview_output_root_edit.text_changed.connect(_on_selected_mesh_bake_preview_output_root_changed)
	root_box.add_child(_selected_mesh_bake_preview_output_root_edit)

	var preview_grid: GridContainer = GridContainer.new()
	preview_grid.columns = 2
	preview_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(preview_grid)

	_selected_mesh_bake_preview_uv_rect = _build_selected_mesh_bake_preview_image_panel(preview_grid, "UV Template")
	_selected_mesh_bake_preview_albedo_rect = _build_selected_mesh_bake_preview_image_panel(preview_grid, "Albedo")
	_selected_mesh_bake_preview_normal_rect = _build_selected_mesh_bake_preview_image_panel(preview_grid, "Normal")
	_selected_mesh_bake_preview_orm_rect = _build_selected_mesh_bake_preview_image_panel(preview_grid, "ORM")
	_selected_mesh_bake_preview_emission_rect = _build_selected_mesh_bake_preview_image_panel(preview_grid, "Emission")
	_selected_mesh_bake_preview_blend_rect = _build_selected_mesh_bake_preview_image_panel(preview_grid, "Blend Mask")

	var summary_label: Label = Label.new()
	summary_label.text = "Summary"
	root_box.add_child(summary_label)

	_selected_mesh_bake_preview_summary_text = TextEdit.new()
	_selected_mesh_bake_preview_summary_text.custom_minimum_size = Vector2(0, 220)
	_selected_mesh_bake_preview_summary_text.editable = false
	_selected_mesh_bake_preview_summary_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selected_mesh_bake_preview_summary_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(_selected_mesh_bake_preview_summary_text)


func _build_selected_mesh_bake_preview_image_panel(parent: GridContainer, title: String) -> TextureRect:
	var panel: VBoxContainer = VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var label: Label = Label.new()
	label.text = title
	panel.add_child(label)

	var frame: PanelContainer = PanelContainer.new()
	frame.custom_minimum_size = Vector2(260, 260)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(frame)

	var rect: TextureRect = TextureRect.new()
	rect.custom_minimum_size = Vector2(240, 240)
	rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(rect)
	return rect


func _build_kitbash_bake_preview_dialog() -> void:
	_dispose_node(_kitbash_bake_preview_dialog)

	_kitbash_bake_preview_dialog = AcceptDialog.new()
	_kitbash_bake_preview_dialog.title = "Kitbash Composite Bake Preview"
	_kitbash_bake_preview_dialog.ok_button_text = "Commit Baked Composite"
	_kitbash_bake_preview_dialog.min_size = Vector2i(1180, 820)
	_kitbash_bake_preview_dialog.confirmed.connect(_on_kitbash_bake_preview_confirmed)
	_kitbash_bake_preview_dialog.canceled.connect(_on_kitbash_bake_preview_canceled)
	add_child(_kitbash_bake_preview_dialog)
	_kitbash_bake_preview_dialog.add_cancel_button("Close")

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_kitbash_bake_preview_dialog.add_child(scroll)

	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.custom_minimum_size = Vector2(1120, 760)
	scroll.add_child(root_box)

	_kitbash_bake_preview_status_label = Label.new()
	_kitbash_bake_preview_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_kitbash_bake_preview_status_label)

	_kitbash_bake_preview_root_label = Label.new()
	_kitbash_bake_preview_root_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_kitbash_bake_preview_root_label)

	var button_row: HBoxContainer = HBoxContainer.new()
	root_box.add_child(button_row)

	_kitbash_bake_preview_rebuild_button = Button.new()
	_kitbash_bake_preview_rebuild_button.text = "Rebuild Preview"
	_kitbash_bake_preview_rebuild_button.pressed.connect(_on_kitbash_bake_preview_rebuild_pressed)
	button_row.add_child(_kitbash_bake_preview_rebuild_button)

	_kitbash_bake_preview_armorpaint_button = Button.new()
	_kitbash_bake_preview_armorpaint_button.text = "Open In ArmorPaint"
	_kitbash_bake_preview_armorpaint_button.disabled = true
	_kitbash_bake_preview_armorpaint_button.pressed.connect(_on_kitbash_bake_preview_armorpaint_pressed)
	button_row.add_child(_kitbash_bake_preview_armorpaint_button)

	var controls_grid: GridContainer = GridContainer.new()
	controls_grid.columns = 4
	controls_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(controls_grid)

	var preview_size_label: Label = Label.new()
	preview_size_label.text = "Preview Atlas"
	controls_grid.add_child(preview_size_label)
	_kitbash_bake_preview_preview_size_spin = SpinBox.new()
	_kitbash_bake_preview_preview_size_spin.min_value = 64
	_kitbash_bake_preview_preview_size_spin.max_value = 8192
	_kitbash_bake_preview_preview_size_spin.step = 32
	_kitbash_bake_preview_preview_size_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kitbash_bake_preview_preview_size_spin.value_changed.connect(_on_kitbash_bake_preview_control_changed)
	controls_grid.add_child(_kitbash_bake_preview_preview_size_spin)

	var final_size_label: Label = Label.new()
	final_size_label.text = "Final Atlas"
	controls_grid.add_child(final_size_label)
	_kitbash_bake_preview_final_size_spin = SpinBox.new()
	_kitbash_bake_preview_final_size_spin.min_value = 64
	_kitbash_bake_preview_final_size_spin.max_value = 8192
	_kitbash_bake_preview_final_size_spin.step = 32
	_kitbash_bake_preview_final_size_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kitbash_bake_preview_final_size_spin.value_changed.connect(_on_kitbash_bake_preview_control_changed)
	controls_grid.add_child(_kitbash_bake_preview_final_size_spin)

	var padding_label: Label = Label.new()
	padding_label.text = "UV Padding"
	controls_grid.add_child(padding_label)
	_kitbash_bake_preview_padding_spin = SpinBox.new()
	_kitbash_bake_preview_padding_spin.min_value = 0
	_kitbash_bake_preview_padding_spin.max_value = 128
	_kitbash_bake_preview_padding_spin.step = 1
	_kitbash_bake_preview_padding_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kitbash_bake_preview_padding_spin.value_changed.connect(_on_kitbash_bake_preview_control_changed)
	controls_grid.add_child(_kitbash_bake_preview_padding_spin)

	var margin_label: Label = Label.new()
	margin_label.text = "Bake Margin"
	controls_grid.add_child(margin_label)
	_kitbash_bake_preview_margin_spin = SpinBox.new()
	_kitbash_bake_preview_margin_spin.min_value = 0
	_kitbash_bake_preview_margin_spin.max_value = 128
	_kitbash_bake_preview_margin_spin.step = 1
	_kitbash_bake_preview_margin_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kitbash_bake_preview_margin_spin.value_changed.connect(_on_kitbash_bake_preview_control_changed)
	controls_grid.add_child(_kitbash_bake_preview_margin_spin)

	var packing_label: Label = Label.new()
	packing_label.text = "Packing"
	controls_grid.add_child(packing_label)
	_kitbash_bake_preview_packing_option = OptionButton.new()
	_kitbash_bake_preview_packing_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for packing_mode in ["xatlas", "angle_based", "smart_project"]:
		var item_index := _kitbash_bake_preview_packing_option.item_count
		_kitbash_bake_preview_packing_option.add_item(packing_mode.capitalize().replace("_", " "))
		_kitbash_bake_preview_packing_option.set_item_metadata(item_index, packing_mode)
	_kitbash_bake_preview_packing_option.item_selected.connect(_on_kitbash_bake_preview_control_changed)
	controls_grid.add_child(_kitbash_bake_preview_packing_option)

	_kitbash_bake_preview_collapse_shared_check = CheckBox.new()
	_kitbash_bake_preview_collapse_shared_check.text = "Collapse shared materials"
	_kitbash_bake_preview_collapse_shared_check.toggled.connect(_on_kitbash_bake_preview_control_changed)
	controls_grid.add_child(_kitbash_bake_preview_collapse_shared_check)

	_kitbash_bake_preview_preserve_groups_check = CheckBox.new()
	_kitbash_bake_preview_preserve_groups_check.text = "Keep material groups"
	_kitbash_bake_preview_preserve_groups_check.toggled.connect(_on_kitbash_bake_preview_control_changed)
	controls_grid.add_child(_kitbash_bake_preview_preserve_groups_check)

	_kitbash_bake_preview_emission_check = CheckBox.new()
	_kitbash_bake_preview_emission_check.text = "Write emission map"
	_kitbash_bake_preview_emission_check.toggled.connect(_on_kitbash_bake_preview_control_changed)
	controls_grid.add_child(_kitbash_bake_preview_emission_check)

	_kitbash_bake_preview_collision_check = CheckBox.new()
	_kitbash_bake_preview_collision_check.text = "Generate trimesh collision"
	_kitbash_bake_preview_collision_check.toggled.connect(_on_kitbash_bake_preview_control_changed)
	controls_grid.add_child(_kitbash_bake_preview_collision_check)

	_kitbash_bake_preview_instantiate_check = CheckBox.new()
	_kitbash_bake_preview_instantiate_check.text = "Instantiate baked prefab in scene"
	_kitbash_bake_preview_instantiate_check.toggled.connect(_on_kitbash_bake_preview_control_changed)
	controls_grid.add_child(_kitbash_bake_preview_instantiate_check)
	controls_grid.add_child(Control.new())

	var output_root_label: Label = Label.new()
	output_root_label.text = "Output Root"
	root_box.add_child(output_root_label)

	_kitbash_bake_preview_output_root_edit = LineEdit.new()
	_kitbash_bake_preview_output_root_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kitbash_bake_preview_output_root_edit.text_changed.connect(_on_kitbash_bake_preview_output_root_changed)
	root_box.add_child(_kitbash_bake_preview_output_root_edit)

	var comparison_grid: GridContainer = GridContainer.new()
	comparison_grid.columns = 2
	comparison_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(comparison_grid)
	_kitbash_bake_preview_source_mesh_rect = _build_selected_mesh_bake_preview_image_panel(comparison_grid, "Source Mesh")
	_kitbash_bake_preview_baked_mesh_rect = _build_selected_mesh_bake_preview_image_panel(comparison_grid, "Baked Mesh")

	var preview_grid: GridContainer = GridContainer.new()
	preview_grid.columns = 3
	preview_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(preview_grid)

	_kitbash_bake_preview_uv_rect = _build_selected_mesh_bake_preview_image_panel(preview_grid, "UV Template")
	_kitbash_bake_preview_albedo_rect = _build_selected_mesh_bake_preview_image_panel(preview_grid, "Albedo")
	_kitbash_bake_preview_normal_rect = _build_selected_mesh_bake_preview_image_panel(preview_grid, "Normal")
	_kitbash_bake_preview_orm_rect = _build_selected_mesh_bake_preview_image_panel(preview_grid, "ORM")
	_kitbash_bake_preview_material_id_rect = _build_selected_mesh_bake_preview_image_panel(preview_grid, "Material ID")
	_kitbash_bake_preview_emission_rect = _build_selected_mesh_bake_preview_image_panel(preview_grid, "Emission")

	var summary_label: Label = Label.new()
	summary_label.text = "Summary"
	root_box.add_child(summary_label)

	_kitbash_bake_preview_summary_text = TextEdit.new()
	_kitbash_bake_preview_summary_text.custom_minimum_size = Vector2(0, 240)
	_kitbash_bake_preview_summary_text.editable = false
	_kitbash_bake_preview_summary_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kitbash_bake_preview_summary_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(_kitbash_bake_preview_summary_text)


func _build_move_dialog() -> void:
	_dispose_node(_move_dialog)
	_dispose_node(_move_folder_dialog)

	_move_dialog = ConfirmationDialog.new()
	_move_dialog.title = "Move Selected To Folder"
	_move_dialog.ok_button_text = "Move"
	_move_dialog.confirmed.connect(_on_move_dialog_confirmed)
	_move_dialog.min_size = Vector2i(720, 140)
	add_child(_move_dialog)

	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.custom_minimum_size = Vector2(680, 0)
	_move_dialog.add_child(root_box)

	var intro: Label = Label.new()
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.text = "Moves the current FileSystem selection without using the dock's built-in move flow. Intended to keep your current browsing context stable."
	root_box.add_child(intro)

	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(row)

	var label: Label = Label.new()
	label.text = "Destination Folder"
	label.custom_minimum_size = Vector2(140, 0)
	row.add_child(label)

	_move_destination_edit = LineEdit.new()
	_move_destination_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_move_destination_edit)

	var browse: Button = Button.new()
	browse.text = "..."
	browse.pressed.connect(_on_move_browse_pressed)
	row.add_child(browse)

	_move_folder_dialog = FileDialog.new()
	_move_folder_dialog.title = "Choose Destination Folder"
	_move_folder_dialog.access = FileDialog.ACCESS_RESOURCES
	_move_folder_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	_move_folder_dialog.dir_selected.connect(_on_move_destination_selected)
	_move_folder_dialog.canceled.connect(_on_move_destination_canceled)
	add_child(_move_folder_dialog)


func _build_mesh_chunk_dialog() -> void:
	_dispose_node(_mesh_chunk_dialog)

	_mesh_chunk_dialog = ConfirmationDialog.new()
	_mesh_chunk_dialog.title = "Chunk Selected Mesh"
	_mesh_chunk_dialog.ok_button_text = "Create Chunks"
	_mesh_chunk_dialog.min_size = Vector2i(880, 520)
	_mesh_chunk_dialog.confirmed.connect(_on_mesh_chunk_dialog_confirmed)
	_mesh_chunk_dialog.canceled.connect(_on_mesh_chunk_dialog_canceled)
	add_child(_mesh_chunk_dialog)

	var root_box := VBoxContainer.new()
	root_box.custom_minimum_size = Vector2(840, 0)
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mesh_chunk_dialog.add_child(root_box)

	_mesh_chunk_status_label = Label.new()
	_mesh_chunk_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_mesh_chunk_status_label)

	var controls_row := HBoxContainer.new()
	controls_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(controls_row)

	var grid_label := Label.new()
	grid_label.text = "Grid N"
	grid_label.custom_minimum_size = Vector2(80, 0)
	controls_row.add_child(grid_label)

	_mesh_chunk_grid_spin = SpinBox.new()
	_mesh_chunk_grid_spin.min_value = 1
	_mesh_chunk_grid_spin.max_value = 64
	_mesh_chunk_grid_spin.step = 1
	_mesh_chunk_grid_spin.value = 4
	_mesh_chunk_grid_spin.value_changed.connect(_on_mesh_chunk_grid_changed)
	controls_row.add_child(_mesh_chunk_grid_spin)

	var rebuild_button := Button.new()
	rebuild_button.text = "Refresh Preview"
	rebuild_button.pressed.connect(_on_mesh_chunk_preview_rebuild_pressed)
	controls_row.add_child(rebuild_button)

	_mesh_chunk_summary_text = TextEdit.new()
	_mesh_chunk_summary_text.editable = false
	_mesh_chunk_summary_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mesh_chunk_summary_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mesh_chunk_summary_text.custom_minimum_size = Vector2(0, 360)
	root_box.add_child(_mesh_chunk_summary_text)


func _build_mesh_heightmap_dialog() -> void:
	_dispose_node(_mesh_heightmap_dialog)

	_mesh_heightmap_dialog = ConfirmationDialog.new()
	_mesh_heightmap_dialog.title = "Generate Heightmap From Selected Mesh"
	_mesh_heightmap_dialog.ok_button_text = "Save Heightmap"
	_mesh_heightmap_dialog.min_size = Vector2i(1080, 760)
	_mesh_heightmap_dialog.confirmed.connect(_on_mesh_heightmap_dialog_confirmed)
	_mesh_heightmap_dialog.canceled.connect(_on_mesh_heightmap_dialog_canceled)
	add_child(_mesh_heightmap_dialog)

	var root_box := VBoxContainer.new()
	root_box.custom_minimum_size = Vector2(1020, 0)
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mesh_heightmap_dialog.add_child(root_box)

	_mesh_heightmap_status_label = Label.new()
	_mesh_heightmap_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_mesh_heightmap_status_label)

	var controls_row := HBoxContainer.new()
	controls_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(controls_row)

	var side_label := Label.new()
	side_label.text = "Projection"
	side_label.custom_minimum_size = Vector2(88, 0)
	controls_row.add_child(side_label)

	_mesh_heightmap_side_option = OptionButton.new()
	_mesh_heightmap_side_option.add_item("Top", 0)
	_mesh_heightmap_side_option.set_item_metadata(0, "top")
	_mesh_heightmap_side_option.add_item("Bottom", 1)
	_mesh_heightmap_side_option.set_item_metadata(1, "bottom")
	_mesh_heightmap_side_option.add_item("Front", 2)
	_mesh_heightmap_side_option.set_item_metadata(2, "front")
	_mesh_heightmap_side_option.add_item("Back", 3)
	_mesh_heightmap_side_option.set_item_metadata(3, "back")
	_mesh_heightmap_side_option.add_item("Left", 4)
	_mesh_heightmap_side_option.set_item_metadata(4, "left")
	_mesh_heightmap_side_option.add_item("Right", 5)
	_mesh_heightmap_side_option.set_item_metadata(5, "right")
	_mesh_heightmap_side_option.item_selected.connect(_on_mesh_heightmap_side_selected)
	controls_row.add_child(_mesh_heightmap_side_option)

	var width_label := Label.new()
	width_label.text = "Width"
	width_label.custom_minimum_size = Vector2(56, 0)
	controls_row.add_child(width_label)

	_mesh_heightmap_width_spin = SpinBox.new()
	_mesh_heightmap_width_spin.min_value = 16
	_mesh_heightmap_width_spin.max_value = 8192
	_mesh_heightmap_width_spin.step = 1
	_mesh_heightmap_width_spin.value = 1024
	_mesh_heightmap_width_spin.value_changed.connect(_on_mesh_heightmap_size_changed)
	controls_row.add_child(_mesh_heightmap_width_spin)

	var height_label := Label.new()
	height_label.text = "Height"
	height_label.custom_minimum_size = Vector2(56, 0)
	controls_row.add_child(height_label)

	_mesh_heightmap_height_spin = SpinBox.new()
	_mesh_heightmap_height_spin.min_value = 16
	_mesh_heightmap_height_spin.max_value = 8192
	_mesh_heightmap_height_spin.step = 1
	_mesh_heightmap_height_spin.value = 1024
	_mesh_heightmap_height_spin.value_changed.connect(_on_mesh_heightmap_size_changed)
	controls_row.add_child(_mesh_heightmap_height_spin)

	_mesh_heightmap_invert_check = CheckBox.new()
	_mesh_heightmap_invert_check.text = "Invert"
	_mesh_heightmap_invert_check.toggled.connect(_on_mesh_heightmap_invert_toggled)
	controls_row.add_child(_mesh_heightmap_invert_check)

	var refresh_button := Button.new()
	refresh_button.text = "Refresh Preview"
	refresh_button.pressed.connect(_on_mesh_heightmap_preview_rebuild_pressed)
	controls_row.add_child(refresh_button)

	var body_split := HSplitContainer.new()
	body_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(body_split)

	var preview_panel := PanelContainer.new()
	preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_split.add_child(preview_panel)

	_mesh_heightmap_preview_rect = TextureRect.new()
	_mesh_heightmap_preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mesh_heightmap_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mesh_heightmap_preview_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mesh_heightmap_preview_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mesh_heightmap_preview_rect.custom_minimum_size = Vector2(420, 420)
	preview_panel.add_child(_mesh_heightmap_preview_rect)

	_mesh_heightmap_summary_text = TextEdit.new()
	_mesh_heightmap_summary_text.editable = false
	_mesh_heightmap_summary_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mesh_heightmap_summary_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mesh_heightmap_summary_text.custom_minimum_size = Vector2(420, 420)
	body_split.add_child(_mesh_heightmap_summary_text)


func _build_poser_cr2_dialog() -> void:
	_dispose_node(_poser_dialog)
	_dispose_node(_poser_file_dialog)

	_poser_dialog = AcceptDialog.new()
	_poser_dialog.title = "Convert Poser CR2 to glTF"
	_poser_dialog.ok_button_text = "Run"
	_poser_dialog.confirmed.connect(_on_poser_dialog_confirmed)
	_poser_dialog.min_size = Vector2i(680, 280)
	add_child(_poser_dialog)

	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.custom_minimum_size = Vector2(640, 0)
	_poser_dialog.add_child(root_box)

	_poser_cr2_edit = _build_poser_row(root_box, "CR2 File", "_on_poser_browse_cr2")
	_poser_obj_edit = _build_poser_row(root_box, "Base OBJ (Optional)", "_on_poser_browse_obj")
	_poser_out_edit = _build_poser_row(root_box, "Output glTF/GLB", "_on_poser_browse_out")
	_poser_runtime_edit = _build_poser_row(root_box, "Runtime Root", "_on_poser_browse_runtime")

	_poser_status_label = Label.new()
	_poser_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_poser_status_label.text = ""
	root_box.add_child(_poser_status_label)

	_poser_file_dialog = FileDialog.new()
	_poser_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_poser_file_dialog.file_selected.connect(_on_poser_file_selected)
	add_child(_poser_file_dialog)


func _build_poser_row(parent: VBoxContainer, label_text: String, browse_callback: StringName) -> LineEdit:
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)

	var label: Label = Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	label.custom_minimum_size = Vector2(160, 0)
	row.add_child(label)

	var edit: LineEdit = LineEdit.new()
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(edit)

	var browse: Button = Button.new()
	browse.text = "..."
	browse.pressed.connect(Callable(self, browse_callback))
	row.add_child(browse)
	return edit


func _on_tool_poser_cr2_to_gltf() -> void:
	if not is_instance_valid(_poser_dialog):
		_build_poser_cr2_dialog()
	if not is_instance_valid(_poser_dialog):
		push_warning("Densetsu Suite: Unable to open Poser CR2 dialog.")
		return
	if _poser_runtime_edit != null:
		_poser_runtime_edit.text = poser_cr2_default_runtime_root
	if _poser_out_edit != null:
		var out_dir: String = poser_cr2_default_output_dir
		if out_dir.is_empty():
			out_dir = "res://temp"
		_poser_out_edit.text = out_dir.path_join("poser_export.gltf")
	if _poser_status_label != null:
		_poser_status_label.text = ""
	_popup_window_fit_screen(_poser_dialog, Vector2i(760, 280), Vector2i(640, 260))


func _open_mesh_chunk_dialog() -> void:
	if not is_instance_valid(_mesh_chunk_dialog):
		_build_mesh_chunk_dialog()
	if not is_instance_valid(_mesh_chunk_dialog):
		push_warning("Densetsu Suite: Unable to open Mesh Chunk Utility.")
		return
	_mesh_chunk_session = {
		"grid_size": 4,
		"dirty": false,
		"plan": {},
	}
	if _mesh_chunk_grid_spin != null:
		_mesh_chunk_grid_spin.value = 4
	_mesh_chunk_rebuild_preview()
	_popup_window_fit_screen(_mesh_chunk_dialog, Vector2i(920, 560), Vector2i(760, 460))


func _mesh_chunk_rebuild_preview() -> void:
	if _mesh_chunk_helper == null:
		_mesh_chunk_helper = _instantiate_plugin(MESH_CHUNK_HELPER_SCRIPT)
	if _mesh_chunk_helper == null:
		push_warning("Densetsu Suite: Mesh Chunk helper unavailable.")
		return
	if not _mesh_chunk_helper.has_method("build_chunk_plan_for_selection"):
		push_warning("Densetsu Suite: Mesh Chunk helper missing build_chunk_plan_for_selection.")
		return
	var grid_size := 4
	if _mesh_chunk_grid_spin != null:
		grid_size = maxi(1, int(_mesh_chunk_grid_spin.value))
	if _mesh_chunk_status_label != null:
		_mesh_chunk_status_label.text = "Analyzing selected mesh and building chunk preview..."
	var plan: Dictionary = _mesh_chunk_helper.call("build_chunk_plan_for_selection", get_editor_interface(), grid_size)
	_mesh_chunk_session["grid_size"] = grid_size
	_mesh_chunk_session["plan"] = plan
	_mesh_chunk_session["dirty"] = false
	_mesh_chunk_refresh_dialog()


func _mesh_chunk_refresh_dialog() -> void:
	if not is_instance_valid(_mesh_chunk_dialog):
		return
	var plan: Dictionary = _mesh_chunk_session.get("plan", {})
	var dirty: bool = bool(_mesh_chunk_session.get("dirty", false))
	var ok_button := _mesh_chunk_dialog.get_ok_button()
	if ok_button != null:
		ok_button.disabled = dirty or not bool(plan.get("ok", false))
	if _mesh_chunk_status_label != null:
		if dirty:
			_mesh_chunk_status_label.text = "Preview needs refresh before the report matches the current grid size."
		elif bool(plan.get("ok", false)):
			_mesh_chunk_status_label.text = "Preview ready. Commit will write a new numbered batch and replace the selected mesh instance in-scene."
		else:
			_mesh_chunk_status_label.text = str(plan.get("error", "Chunk preview failed."))
	if _mesh_chunk_summary_text != null:
		if bool(plan.get("ok", false)):
			_mesh_chunk_summary_text.text = "\n".join(plan.get("summary_lines", PackedStringArray()))
		else:
			var lines := PackedStringArray()
			lines.append("Mesh Chunk Utility Preview")
			lines.append("")
			lines.append("[FAIL] %s" % str(plan.get("error", "Chunk preview failed.")))
			_mesh_chunk_summary_text.text = "\n".join(lines)


func _on_mesh_chunk_grid_changed(_value: float) -> void:
	if _mesh_chunk_session.is_empty():
		return
	_mesh_chunk_session["dirty"] = true
	if _mesh_chunk_grid_spin != null:
		_mesh_chunk_session["grid_size"] = maxi(1, int(_mesh_chunk_grid_spin.value))
	_mesh_chunk_refresh_dialog()


func _on_mesh_chunk_preview_rebuild_pressed() -> void:
	_mesh_chunk_rebuild_preview()


func _on_mesh_chunk_dialog_confirmed() -> void:
	if _mesh_chunk_helper == null:
		_mesh_chunk_helper = _instantiate_plugin(MESH_CHUNK_HELPER_SCRIPT)
	if _mesh_chunk_helper == null or not _mesh_chunk_helper.has_method("commit_chunk_plan"):
		push_warning("Densetsu Suite: Mesh Chunk helper unavailable.")
		return
	if bool(_mesh_chunk_session.get("dirty", false)):
		_mesh_chunk_rebuild_preview()
	var plan: Dictionary = _mesh_chunk_session.get("plan", {})
	if not bool(plan.get("ok", false)):
		_mesh_chunk_refresh_dialog()
		return
	var result: Dictionary = _mesh_chunk_helper.call("commit_chunk_plan", plan, get_editor_interface(), get_undo_redo())
	if not bool(result.get("ok", false)):
		push_warning("Densetsu Suite: " + str(result.get("error", "Mesh chunk commit failed.")))
		return
	var lines := PackedStringArray()
	lines.append("Mesh Chunk Utility")
	lines.append("")
	lines.append("Source Mesh: %s" % str(result.get("source_label", "")))
	lines.append("Grid Size N: %d" % int(result.get("grid_size", 1)))
	lines.append("Total Possible Chunks: %d" % int(result.get("total_possible_chunks", 0)))
	lines.append("Non-empty Chunks: %d" % int(result.get("non_empty_chunks", 0)))
	lines.append("Triangle Count: %d" % int(result.get("triangle_count", 0)))
	lines.append("Batch: %s" % str(result.get("batch_name", "")))
	lines.append("Batch Directory: %s" % str(result.get("batch_dir", "")))
	var saved_paths_any: Variant = result.get("saved_paths", PackedStringArray())
	if saved_paths_any is PackedStringArray:
		var saved_paths: PackedStringArray = saved_paths_any
		if not saved_paths.is_empty():
			lines.append("")
			lines.append("Saved Chunks")
			for path in saved_paths:
				lines.append(path)
	_show_tool_log(" - Mesh Chunk Utility", "\n".join(lines))
	_request_filesystem_refresh()
	_mesh_chunk_session.clear()
	if is_instance_valid(_mesh_chunk_dialog):
		_mesh_chunk_dialog.hide()


func _on_mesh_chunk_dialog_canceled() -> void:
	_mesh_chunk_session.clear()


func _build_mesh_slice_dialog() -> void:
	_dispose_node(_mesh_slice_dialog)

	_mesh_slice_dialog = ConfirmationDialog.new()
	_mesh_slice_dialog.title = "Slice Mesh Files"
	_mesh_slice_dialog.ok_button_text = "Create Slice Copies"
	_mesh_slice_dialog.min_size = Vector2i(920, 560)
	_mesh_slice_dialog.confirmed.connect(_on_mesh_slice_dialog_confirmed)
	_mesh_slice_dialog.canceled.connect(_on_mesh_slice_dialog_canceled)
	add_child(_mesh_slice_dialog)

	var root_box := VBoxContainer.new()
	root_box.custom_minimum_size = Vector2(860, 0)
	root_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mesh_slice_dialog.add_child(root_box)

	_mesh_slice_status_label = Label.new()
	_mesh_slice_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_box.add_child(_mesh_slice_status_label)

	var controls_row := HBoxContainer.new()
	controls_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_box.add_child(controls_row)

	var axes := [
		{"label": "Slice X", "check_prop": "_mesh_slice_x_check", "spin_prop": "_mesh_slice_x_spin"},
		{"label": "Slice Y", "check_prop": "_mesh_slice_y_check", "spin_prop": "_mesh_slice_y_spin"},
		{"label": "Slice Z", "check_prop": "_mesh_slice_z_check", "spin_prop": "_mesh_slice_z_spin"},
	]
	for axis_any in axes:
		var axis: Dictionary = axis_any
		var axis_box := HBoxContainer.new()
		controls_row.add_child(axis_box)
		var axis_check := CheckBox.new()
		axis_check.text = str(axis.get("label", "Slice"))
		axis_check.button_pressed = true
		axis_check.toggled.connect(_on_mesh_slice_control_changed)
		axis_box.add_child(axis_check)
		var axis_spin := SpinBox.new()
		axis_spin.min_value = 1
		axis_spin.max_value = 64
		axis_spin.step = 1
		axis_spin.value = 3
		axis_spin.value_changed.connect(_on_mesh_slice_control_changed)
		axis_box.add_child(axis_spin)
		set(str(axis.get("check_prop", "")), axis_check)
		set(str(axis.get("spin_prop", "")), axis_spin)

	var refresh_button := Button.new()
	refresh_button.text = "Refresh Preview"
	refresh_button.pressed.connect(_on_mesh_slice_preview_rebuild_pressed)
	controls_row.add_child(refresh_button)

	var body_split := HSplitContainer.new()
	body_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(body_split)

	var preview_panel := PanelContainer.new()
	preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_split.add_child(preview_panel)

	_mesh_slice_preview_rect = TextureRect.new()
	_mesh_slice_preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mesh_slice_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mesh_slice_preview_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mesh_slice_preview_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mesh_slice_preview_rect.custom_minimum_size = Vector2(360, 360)
	preview_panel.add_child(_mesh_slice_preview_rect)

	_mesh_slice_summary_text = TextEdit.new()
	_mesh_slice_summary_text.editable = false
	_mesh_slice_summary_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mesh_slice_summary_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mesh_slice_summary_text.custom_minimum_size = Vector2(420, 360)
	body_split.add_child(_mesh_slice_summary_text)


func _open_mesh_slice_dialog(paths: PackedStringArray = PackedStringArray()) -> void:
	if not is_instance_valid(_mesh_slice_dialog):
		_build_mesh_slice_dialog()
	if not is_instance_valid(_mesh_slice_dialog):
		push_warning("Densetsu Suite: Unable to open Mesh Slice Utility.")
		return
	var selected_paths: PackedStringArray = paths if not paths.is_empty() else _get_filesystem_selection()
	if selected_paths.size() != 1:
		push_warning("Densetsu Suite: Full slicer accepts exactly one selected mesh file.")
		return
	_mesh_slice_session = {
		"source_path": selected_paths[0],
		"dirty": false,
		"plan": {},
	}
	if _mesh_slice_x_check != null:
		_mesh_slice_x_check.button_pressed = false
	if _mesh_slice_y_check != null:
		_mesh_slice_y_check.button_pressed = true
	if _mesh_slice_z_check != null:
		_mesh_slice_z_check.button_pressed = false
	if _mesh_slice_x_spin != null:
		_mesh_slice_x_spin.value = 3
	if _mesh_slice_y_spin != null:
		_mesh_slice_y_spin.value = 3
	if _mesh_slice_z_spin != null:
		_mesh_slice_z_spin.value = 3
	_mesh_slice_rebuild_preview()
	_popup_window_fit_screen(_mesh_slice_dialog, Vector2i(920, 560), Vector2i(760, 460))


func _mesh_slice_counts_from_controls() -> Vector3i:
	var x_count := maxi(1, int(_mesh_slice_x_spin.value)) if _mesh_slice_x_spin != null and _mesh_slice_x_check != null and _mesh_slice_x_check.button_pressed else 1
	var y_count := maxi(1, int(_mesh_slice_y_spin.value)) if _mesh_slice_y_spin != null and _mesh_slice_y_check != null and _mesh_slice_y_check.button_pressed else 1
	var z_count := maxi(1, int(_mesh_slice_z_spin.value)) if _mesh_slice_z_spin != null and _mesh_slice_z_check != null and _mesh_slice_z_check.button_pressed else 1
	return Vector3i(x_count, y_count, z_count)


func _mesh_slice_build_preview_texture(plan: Dictionary) -> Texture2D:
	if not bool(plan.get("ok", false)):
		return null
	var counts: Vector3i = plan.get("slice_counts", Vector3i(1, 1, 1))
	var source_mesh_any: Variant = plan.get("source_mesh", null)
	if not (source_mesh_any is Mesh):
		return null
	var source_mesh: Mesh = source_mesh_any
	var bounds_min_any: Variant = plan.get("bounds_min", Vector3.ZERO)
	var bounds_max_any: Variant = plan.get("bounds_max", Vector3.ZERO)
	if not (bounds_min_any is Vector3) or not (bounds_max_any is Vector3):
		return null
	var bounds_min: Vector3 = bounds_min_any
	var bounds_max: Vector3 = bounds_max_any

	var margin: int = 12
	var panel_gap: int = 12
	var panel_size: int = 160
	var image_width: int = margin * 2 + panel_size * 3 + panel_gap * 2
	var image_height: int = margin * 2 + panel_size + 28
	var image := Image.create(image_width, image_height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.08, 0.08, 0.08, 1.0))

	_mesh_slice_draw_snapshot_panel(image, source_mesh, bounds_min, bounds_max, Vector2i(margin, margin + 20), panel_size, "xy", counts)
	_mesh_slice_draw_snapshot_panel(image, source_mesh, bounds_min, bounds_max, Vector2i(margin + panel_size + panel_gap, margin + 20), panel_size, "xz", counts)
	_mesh_slice_draw_snapshot_panel(image, source_mesh, bounds_min, bounds_max, Vector2i(margin + (panel_size + panel_gap) * 2, margin + 20), panel_size, "yz", counts)

	return ImageTexture.create_from_image(image)


func _mesh_slice_draw_snapshot_panel(image: Image, source_mesh: Mesh, bounds_min: Vector3, bounds_max: Vector3, panel_origin: Vector2i, panel_size: int, view_mode: String, slice_counts: Vector3i) -> void:
	var projected := _mesh_slice_project_mesh_view(source_mesh, bounds_min, bounds_max, panel_origin, panel_size, view_mode)
	if projected.is_empty():
		return
	image.fill_rect(Rect2i(panel_origin, Vector2i(panel_size, panel_size)), Color(0.12, 0.12, 0.12, 1.0))
	var triangles: Array = projected.get("triangles", [])
	for tri_any in triangles:
		if not (tri_any is Dictionary):
			continue
		var tri: Dictionary = tri_any
		_mesh_slice_fill_projected_triangle(
			image,
			tri.get("p0", Vector2.ZERO),
			tri.get("p1", Vector2.ZERO),
			tri.get("p2", Vector2.ZERO),
			tri.get("color", Color(0.62, 0.62, 0.62, 1.0))
		)
	for tri_any in triangles:
		if not (tri_any is Dictionary):
			continue
		var tri: Dictionary = tri_any
		_mesh_slice_draw_line_2d(image, tri.get("p0", Vector2.ZERO), tri.get("p1", Vector2.ZERO), Color(0.04, 0.04, 0.04, 1.0))
		_mesh_slice_draw_line_2d(image, tri.get("p1", Vector2.ZERO), tri.get("p2", Vector2.ZERO), Color(0.04, 0.04, 0.04, 1.0))
		_mesh_slice_draw_line_2d(image, tri.get("p2", Vector2.ZERO), tri.get("p0", Vector2.ZERO), Color(0.04, 0.04, 0.04, 1.0))
	_mesh_slice_draw_slice_lines(image, panel_origin, panel_size, view_mode, projected.get("view_min", Vector2.ZERO), projected.get("view_max", Vector2.ONE), slice_counts)


func _mesh_slice_project_mesh_view(source_mesh: Mesh, bounds_min: Vector3, bounds_max: Vector3, panel_origin: Vector2i, panel_size: int, view_mode: String) -> Dictionary:
	var raw_triangles: Array = []
	var view_min := Vector2(INF, INF)
	var view_max := Vector2(-INF, -INF)
	var view_dir := Vector3.FORWARD
	match view_mode:
		"xy":
			view_dir = Vector3(0.0, 0.0, 1.0)
		"xz":
			view_dir = Vector3(0.0, 1.0, 0.0)
		"yz":
			view_dir = Vector3(1.0, 0.0, 0.0)
	for surface_index in range(source_mesh.get_surface_count()):
		if source_mesh.surface_get_primitive_type(surface_index) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays: Array = source_mesh.surface_get_arrays(surface_index)
		if arrays.is_empty() or arrays.size() <= Mesh.ARRAY_VERTEX or not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices := _mesh_slice_surface_indices(arrays, vertices.size())
		for tri_start in range(0, indices.size(), 3):
			if tri_start + 2 >= indices.size():
				break
			var i0: int = indices[tri_start]
			var i1: int = indices[tri_start + 1]
			var i2: int = indices[tri_start + 2]
			if i0 < 0 or i1 < 0 or i2 < 0 or i0 >= vertices.size() or i1 >= vertices.size() or i2 >= vertices.size():
				continue
			var v0: Vector3 = vertices[i0]
			var v1: Vector3 = vertices[i1]
			var v2: Vector3 = vertices[i2]
			var p0 := _mesh_slice_project_point(v0, view_mode)
			var p1 := _mesh_slice_project_point(v1, view_mode)
			var p2 := _mesh_slice_project_point(v2, view_mode)
			view_min.x = minf(view_min.x, minf(p0.x, minf(p1.x, p2.x)))
			view_min.y = minf(view_min.y, minf(p0.y, minf(p1.y, p2.y)))
			view_max.x = maxf(view_max.x, maxf(p0.x, maxf(p1.x, p2.x)))
			view_max.y = maxf(view_max.y, maxf(p0.y, maxf(p1.y, p2.y)))
			var normal := (v1 - v0).cross(v2 - v0)
			var normal_len := normal.length()
			if normal_len > 0.00001:
				normal /= normal_len
			var shade := 0.35 + 0.45 * absf(normal.dot(view_dir))
			var depth := _mesh_slice_project_depth((v0 + v1 + v2) / 3.0, view_mode)
			raw_triangles.append({
				"p0": p0,
				"p1": p1,
				"p2": p2,
				"depth": depth,
				"shade": shade,
			})
	if raw_triangles.is_empty():
		return {}
	var span := view_max - view_min
	if span.x <= 0.00001:
		span.x = 1.0
	if span.y <= 0.00001:
		span.y = 1.0
	var padding := 8.0
	var draw_size := float(panel_size) - padding * 2.0
	var scale := minf(draw_size / span.x, draw_size / span.y)
	var offset := Vector2(
		float(panel_origin.x) + padding + (draw_size - span.x * scale) * 0.5,
		float(panel_origin.y) + padding + (draw_size - span.y * scale) * 0.5
	)
	raw_triangles.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("depth", 0.0)) < float(b.get("depth", 0.0))
	)
	var triangles: Array = []
	for tri_any in raw_triangles:
		var tri: Dictionary = tri_any
		var rp0: Vector2 = tri.get("p0", Vector2.ZERO)
		var rp1: Vector2 = tri.get("p1", Vector2.ZERO)
		var rp2: Vector2 = tri.get("p2", Vector2.ZERO)
		var sp0 := Vector2(offset.x + (rp0.x - view_min.x) * scale, offset.y + (view_max.y - rp0.y) * scale)
		var sp1 := Vector2(offset.x + (rp1.x - view_min.x) * scale, offset.y + (view_max.y - rp1.y) * scale)
		var sp2 := Vector2(offset.x + (rp2.x - view_min.x) * scale, offset.y + (view_max.y - rp2.y) * scale)
		var shade: float = float(tri.get("shade", 0.55))
		triangles.append({
			"p0": sp0,
			"p1": sp1,
			"p2": sp2,
			"color": Color(shade, shade, shade, 1.0),
		})
	return {
		"triangles": triangles,
		"view_min": view_min,
		"view_max": view_max,
	}


func _mesh_slice_project_point(point: Vector3, view_mode: String) -> Vector2:
	match view_mode:
		"xy":
			return Vector2(point.x, point.y)
		"xz":
			return Vector2(point.x, point.z)
		"yz":
			return Vector2(point.y, point.z)
	return Vector2(point.x, point.y)


func _mesh_slice_project_depth(point: Vector3, view_mode: String) -> float:
	match view_mode:
		"xy":
			return point.z
		"xz":
			return point.y
		"yz":
			return point.x
	return point.z


func _mesh_slice_surface_indices(arrays: Array, vertex_count: int) -> PackedInt32Array:
	if arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return arrays[Mesh.ARRAY_INDEX]
	var indices := PackedInt32Array()
	indices.resize(vertex_count)
	for index in range(vertex_count):
		indices[index] = index
	return indices


func _mesh_slice_fill_projected_triangle(image: Image, p0_any: Variant, p1_any: Variant, p2_any: Variant, color: Color) -> void:
	if not (p0_any is Vector2) or not (p1_any is Vector2) or not (p2_any is Vector2):
		return
	var p0: Vector2 = p0_any
	var p1: Vector2 = p1_any
	var p2: Vector2 = p2_any
	var min_x := maxi(0, int(floor(minf(p0.x, minf(p1.x, p2.x)))))
	var min_y := maxi(0, int(floor(minf(p0.y, minf(p1.y, p2.y)))))
	var max_x := mini(image.get_width() - 1, int(ceil(maxf(p0.x, maxf(p1.x, p2.x)))))
	var max_y := mini(image.get_height() - 1, int(ceil(maxf(p0.y, maxf(p1.y, p2.y)))))
	var area := _mesh_slice_edge_function(p0, p1, p2)
	if absf(area) <= 0.00001:
		return
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var sample := Vector2(float(x) + 0.5, float(y) + 0.5)
			var w0 := _mesh_slice_edge_function(p1, p2, sample)
			var w1 := _mesh_slice_edge_function(p2, p0, sample)
			var w2 := _mesh_slice_edge_function(p0, p1, sample)
			var inside := (w0 >= 0.0 and w1 >= 0.0 and w2 >= 0.0) or (w0 <= 0.0 and w1 <= 0.0 and w2 <= 0.0)
			if inside:
				image.set_pixel(x, y, color)


func _mesh_slice_edge_function(a: Vector2, b: Vector2, c: Vector2) -> float:
	return (c.x - a.x) * (b.y - a.y) - (c.y - a.y) * (b.x - a.x)


func _mesh_slice_draw_line_2d(image: Image, p0_any: Variant, p1_any: Variant, color: Color) -> void:
	if not (p0_any is Vector2) or not (p1_any is Vector2):
		return
	var p0: Vector2 = p0_any
	var p1: Vector2 = p1_any
	var steps := maxi(1, int(ceil(p0.distance_to(p1))))
	for step in range(steps + 1):
		var t := float(step) / float(steps)
		var pos := p0.lerp(p1, t)
		var px := clampi(int(round(pos.x)), 0, image.get_width() - 1)
		var py := clampi(int(round(pos.y)), 0, image.get_height() - 1)
		image.set_pixel(px, py, color)


func _mesh_slice_draw_slice_lines(image: Image, panel_origin: Vector2i, panel_size: int, view_mode: String, view_min_any: Variant, view_max_any: Variant, slice_counts: Vector3i) -> void:
	if not (view_min_any is Vector2) or not (view_max_any is Vector2):
		return
	var view_min: Vector2 = view_min_any
	var view_max: Vector2 = view_max_any
	var span := view_max - view_min
	if span.x <= 0.00001 or span.y <= 0.00001:
		return
	var padding := 8.0
	var draw_size := float(panel_size) - padding * 2.0
	var scale := minf(draw_size / span.x, draw_size / span.y)
	var offset := Vector2(
		float(panel_origin.x) + padding + (draw_size - span.x * scale) * 0.5,
		float(panel_origin.y) + padding + (draw_size - span.y * scale) * 0.5
	)
	var red := Color(0.95, 0.25, 0.25, 1.0)
	var green := Color(0.35, 0.95, 0.35, 1.0)
	var blue := Color(0.35, 0.55, 1.0, 1.0)
	match view_mode:
		"xy":
			_mesh_slice_draw_axis_planes(image, offset, view_min, view_max, span, scale, slice_counts.x, true, red)
			_mesh_slice_draw_axis_planes(image, offset, view_min, view_max, span, scale, slice_counts.y, false, green)
		"xz":
			_mesh_slice_draw_axis_planes(image, offset, view_min, view_max, span, scale, slice_counts.x, true, red)
			_mesh_slice_draw_axis_planes(image, offset, view_min, view_max, span, scale, slice_counts.z, false, blue)
		"yz":
			_mesh_slice_draw_axis_planes(image, offset, view_min, view_max, span, scale, slice_counts.y, true, green)
			_mesh_slice_draw_axis_planes(image, offset, view_min, view_max, span, scale, slice_counts.z, false, blue)


func _mesh_slice_draw_axis_planes(image: Image, offset: Vector2, view_min: Vector2, view_max: Vector2, span: Vector2, scale: float, slice_count: int, vertical: bool, color: Color) -> void:
	if slice_count <= 1:
		return
	for slice_index in range(1, slice_count):
		var t := float(slice_index) / float(slice_count)
		if vertical:
			var x := offset.x + (span.x * t) * scale
			_mesh_slice_draw_line_2d(image, Vector2(x, offset.y), Vector2(x, offset.y + span.y * scale), color)
		else:
			var y := offset.y + (view_max.y - (view_min.y + span.y * t)) * scale
			_mesh_slice_draw_line_2d(image, Vector2(offset.x, y), Vector2(offset.x + span.x * scale, y), color)


func _mesh_slice_rebuild_preview() -> void:
	if _mesh_slice_helper == null:
		_mesh_slice_helper = _instantiate_plugin(MESH_SLICE_HELPER_SCRIPT)
	if _mesh_slice_helper == null:
		push_warning("Densetsu Suite: Mesh Slice helper unavailable.")
		return
	if not _mesh_slice_helper.has_method("build_slice_plan_for_path"):
		push_warning("Densetsu Suite: Mesh Slice helper missing build_slice_plan_for_path.")
		return
	var source_path := str(_mesh_slice_session.get("source_path", "")).strip_edges()
	if source_path.is_empty():
		push_warning("Densetsu Suite: Mesh Slice Utility has no selected source path.")
		return
	if _mesh_slice_status_label != null:
		_mesh_slice_status_label.text = "Analyzing selected mesh and building slice preview..."
	var plan: Dictionary = _mesh_slice_helper.call("build_slice_plan_for_path", source_path, _mesh_slice_counts_from_controls())
	_mesh_slice_session["plan"] = plan
	_mesh_slice_session["dirty"] = false
	_mesh_slice_refresh_dialog()


func _mesh_slice_refresh_dialog() -> void:
	if not is_instance_valid(_mesh_slice_dialog):
		return
	var plan: Dictionary = _mesh_slice_session.get("plan", {})
	var dirty: bool = bool(_mesh_slice_session.get("dirty", false))
	var ok_button := _mesh_slice_dialog.get_ok_button()
	if ok_button != null:
		ok_button.disabled = dirty or not bool(plan.get("ok", false))
	if _mesh_slice_status_label != null:
		if dirty:
			_mesh_slice_status_label.text = "Preview needs refresh before the report matches the current slice settings."
		elif bool(plan.get("ok", false)):
			_mesh_slice_status_label.text = "Preview ready. Commit will write slice copies into a new numbered `_sliced_meshes` batch."
		else:
			_mesh_slice_status_label.text = str(plan.get("error", "Slice preview failed."))
	if _mesh_slice_preview_rect != null:
		if bool(plan.get("ok", false)):
			_mesh_slice_preview_rect.texture = _mesh_slice_build_preview_texture(plan)
		else:
			_mesh_slice_preview_rect.texture = null
	if _mesh_slice_summary_text != null:
		if bool(plan.get("ok", false)):
			_mesh_slice_summary_text.text = "\n".join(plan.get("summary_lines", PackedStringArray()))
		else:
			var lines := PackedStringArray()
			lines.append("Mesh Slice Utility Preview")
			lines.append("")
			lines.append("[FAIL] %s" % str(plan.get("error", "Slice preview failed.")))
			_mesh_slice_summary_text.text = "\n".join(lines)


func _on_mesh_slice_control_changed(_value: Variant = null) -> void:
	if _mesh_slice_session.is_empty():
		return
	_mesh_slice_session["dirty"] = true
	_mesh_slice_refresh_dialog()


func _on_mesh_slice_preview_rebuild_pressed() -> void:
	_mesh_slice_rebuild_preview()


func _on_mesh_slice_dialog_confirmed() -> void:
	if _mesh_slice_helper == null:
		_mesh_slice_helper = _instantiate_plugin(MESH_SLICE_HELPER_SCRIPT)
	if _mesh_slice_helper == null or not _mesh_slice_helper.has_method("commit_slice_plan"):
		push_warning("Densetsu Suite: Mesh Slice helper unavailable.")
		return
	if bool(_mesh_slice_session.get("dirty", false)):
		_mesh_slice_rebuild_preview()
	var plan: Dictionary = _mesh_slice_session.get("plan", {})
	if not bool(plan.get("ok", false)):
		_mesh_slice_refresh_dialog()
		return
	var result: Dictionary = _mesh_slice_helper.call("commit_slice_plan", plan, get_editor_interface())
	if not bool(result.get("ok", false)):
		push_warning("Densetsu Suite: " + str(result.get("error", "Mesh slice commit failed.")))
		return
	var counts: Vector3i = result.get("slice_counts", Vector3i.ONE)
	var lines := PackedStringArray()
	lines.append("Mesh Slice Utility")
	lines.append("")
	lines.append("Source Mesh: %s" % str(result.get("source_label", "")))
	lines.append("Slice Counts: X=%d Y=%d Z=%d" % [counts.x, counts.y, counts.z])
	lines.append("Total Possible Slices: %d" % int(result.get("total_possible_slices", 0)))
	lines.append("Non-empty Slices: %d" % int(result.get("non_empty_slices", 0)))
	lines.append("Triangle Count: %d" % int(result.get("triangle_count", 0)))
	lines.append("Batch: %s" % str(result.get("batch_name", "")))
	lines.append("Batch Directory: %s" % str(result.get("batch_dir", "")))
	var saved_paths_any: Variant = result.get("saved_paths", PackedStringArray())
	if saved_paths_any is PackedStringArray:
		var saved_paths: PackedStringArray = saved_paths_any
		if not saved_paths.is_empty():
			lines.append("")
			lines.append("Saved Slices")
			for path in saved_paths:
				lines.append(path)
	_show_tool_log(" - Mesh Slice Utility", "\n".join(lines))
	_request_filesystem_refresh()
	_mesh_slice_session.clear()
	if is_instance_valid(_mesh_slice_dialog):
		_mesh_slice_dialog.hide()


func _on_mesh_slice_dialog_canceled() -> void:
	_mesh_slice_session.clear()


func _open_mesh_heightmap_dialog() -> void:
	if not is_instance_valid(_mesh_heightmap_dialog):
		_build_mesh_heightmap_dialog()
	if not is_instance_valid(_mesh_heightmap_dialog):
		push_warning("Densetsu Suite: Unable to open Mesh Heightmap Utility.")
		return
	_mesh_heightmap_session = {
		"projection_side": "top",
		"image_width": 1024,
		"image_height": 1024,
		"invert_depth": false,
		"dirty": false,
		"plan": {},
	}
	if _mesh_heightmap_side_option != null:
		_mesh_heightmap_side_option.select(0)
	if _mesh_heightmap_width_spin != null:
		_mesh_heightmap_width_spin.value = 1024
	if _mesh_heightmap_height_spin != null:
		_mesh_heightmap_height_spin.value = 1024
	if _mesh_heightmap_invert_check != null:
		_mesh_heightmap_invert_check.button_pressed = false
	_mesh_heightmap_rebuild_preview()
	_popup_window_fit_screen(_mesh_heightmap_dialog, Vector2i(1100, 780), Vector2i(840, 600))


func _mesh_heightmap_rebuild_preview() -> void:
	if _mesh_heightmap_helper == null:
		_mesh_heightmap_helper = _instantiate_plugin(MESH_HEIGHTMAP_HELPER_SCRIPT)
	if _mesh_heightmap_helper == null:
		push_warning("Densetsu Suite: Mesh Heightmap helper unavailable.")
		return
	if not _mesh_heightmap_helper.has_method("build_heightmap_plan_for_selection"):
		push_warning("Densetsu Suite: Mesh Heightmap helper missing build_heightmap_plan_for_selection.")
		return
	var side := "top"
	if _mesh_heightmap_side_option != null and _mesh_heightmap_side_option.selected >= 0:
		side = str(_mesh_heightmap_side_option.get_item_metadata(_mesh_heightmap_side_option.selected))
	var image_width := 1024
	var image_height := 1024
	if _mesh_heightmap_width_spin != null:
		image_width = maxi(16, int(_mesh_heightmap_width_spin.value))
	if _mesh_heightmap_height_spin != null:
		image_height = maxi(16, int(_mesh_heightmap_height_spin.value))
	var invert_depth := false
	if _mesh_heightmap_invert_check != null:
		invert_depth = _mesh_heightmap_invert_check.button_pressed
	if _mesh_heightmap_status_label != null:
		_mesh_heightmap_status_label.text = "Analyzing selected mesh and building heightmap preview..."
	var plan: Dictionary = _mesh_heightmap_helper.call("build_heightmap_plan_for_selection", get_editor_interface(), side, image_width, image_height, invert_depth)
	_mesh_heightmap_session["projection_side"] = side
	_mesh_heightmap_session["image_width"] = image_width
	_mesh_heightmap_session["image_height"] = image_height
	_mesh_heightmap_session["invert_depth"] = invert_depth
	_mesh_heightmap_session["plan"] = plan
	_mesh_heightmap_session["dirty"] = false
	_mesh_heightmap_refresh_dialog()


func _mesh_heightmap_refresh_dialog() -> void:
	if not is_instance_valid(_mesh_heightmap_dialog):
		return
	var plan: Dictionary = _mesh_heightmap_session.get("plan", {})
	var dirty: bool = bool(_mesh_heightmap_session.get("dirty", false))
	var ok_button := _mesh_heightmap_dialog.get_ok_button()
	if ok_button != null:
		ok_button.disabled = dirty or not bool(plan.get("ok", false))
	if _mesh_heightmap_status_label != null:
		if dirty:
			_mesh_heightmap_status_label.text = "Preview needs refresh before the report matches the current settings."
		elif bool(plan.get("ok", false)):
			_mesh_heightmap_status_label.text = "Preview ready. Commit will save a new heightmap image beside the source mesh resource."
		else:
			_mesh_heightmap_status_label.text = str(plan.get("error", "Heightmap preview failed."))
	if _mesh_heightmap_preview_rect != null:
		if bool(plan.get("ok", false)):
			var preview_image: Variant = plan.get("image", null)
			if preview_image is Image:
				_mesh_heightmap_preview_rect.texture = ImageTexture.create_from_image(preview_image)
			else:
				_mesh_heightmap_preview_rect.texture = null
		else:
			_mesh_heightmap_preview_rect.texture = null
	if _mesh_heightmap_summary_text != null:
		if bool(plan.get("ok", false)):
			_mesh_heightmap_summary_text.text = "\n".join(plan.get("summary_lines", PackedStringArray()))
		else:
			var lines := PackedStringArray()
			lines.append("Mesh Heightmap Preview")
			lines.append("")
			lines.append("[FAIL] %s" % str(plan.get("error", "Heightmap preview failed.")))
			_mesh_heightmap_summary_text.text = "\n".join(lines)


func _on_mesh_heightmap_side_selected(_index: int) -> void:
	if _mesh_heightmap_session.is_empty():
		return
	_mesh_heightmap_session["dirty"] = true
	_mesh_heightmap_refresh_dialog()


func _on_mesh_heightmap_size_changed(_value: float) -> void:
	if _mesh_heightmap_session.is_empty():
		return
	_mesh_heightmap_session["dirty"] = true
	_mesh_heightmap_refresh_dialog()


func _on_mesh_heightmap_invert_toggled(_enabled: bool) -> void:
	if _mesh_heightmap_session.is_empty():
		return
	_mesh_heightmap_session["dirty"] = true
	_mesh_heightmap_refresh_dialog()


func _on_mesh_heightmap_preview_rebuild_pressed() -> void:
	_mesh_heightmap_rebuild_preview()


func _on_mesh_heightmap_dialog_confirmed() -> void:
	if _mesh_heightmap_helper == null:
		_mesh_heightmap_helper = _instantiate_plugin(MESH_HEIGHTMAP_HELPER_SCRIPT)
	if _mesh_heightmap_helper == null or not _mesh_heightmap_helper.has_method("commit_heightmap_plan"):
		push_warning("Densetsu Suite: Mesh Heightmap helper unavailable.")
		return
	if bool(_mesh_heightmap_session.get("dirty", false)):
		_mesh_heightmap_rebuild_preview()
	var plan: Dictionary = _mesh_heightmap_session.get("plan", {})
	if not bool(plan.get("ok", false)):
		_mesh_heightmap_refresh_dialog()
		return
	var result: Dictionary = _mesh_heightmap_helper.call("commit_heightmap_plan", plan)
	if not bool(result.get("ok", false)):
		push_warning("Densetsu Suite: " + str(result.get("error", "Mesh heightmap commit failed.")))
		return
	var lines := PackedStringArray()
	lines.append("Mesh Heightmap Utility")
	lines.append("")
	lines.append("Source Mesh: %s" % str(result.get("source_label", "")))
	lines.append("Projection Side: %s" % str(result.get("projection_side", "")))
	lines.append("Output Size: %dx%d" % [int(result.get("image_width", 0)), int(result.get("image_height", 0))])
	lines.append("Triangle Count: %d" % int(result.get("triangle_count", 0)))
	lines.append("Coverage: %d pixels (%.2f%%)" % [int(result.get("coverage_pixels", 0)), float(result.get("coverage_percent", 0.0))])
	lines.append("Output Path: %s" % str(result.get("output_path", "")))
	_show_tool_log(" - Mesh Heightmap Utility", "\n".join(lines))
	_request_filesystem_refresh()
	_mesh_heightmap_session.clear()
	if is_instance_valid(_mesh_heightmap_dialog):
		_mesh_heightmap_dialog.hide()


func _on_mesh_heightmap_dialog_canceled() -> void:
	_mesh_heightmap_session.clear()


func _open_poser_picker(target: String, file_mode: int, filters: PackedStringArray) -> void:
	if not is_instance_valid(_poser_file_dialog):
		_build_poser_cr2_dialog()
	if not is_instance_valid(_poser_file_dialog):
		return
	_poser_pick_target = target
	_poser_file_dialog.file_mode = file_mode
	_poser_file_dialog.filters = filters
	_poser_file_dialog.current_file = ""
	_poser_file_dialog.popup_centered_ratio(0.7)


func _on_poser_browse_cr2() -> void:
	_open_poser_picker("cr2", FileDialog.FILE_MODE_OPEN_FILE, PackedStringArray(["*.cr2 ; Poser CR2"]))


func _on_poser_browse_obj() -> void:
	_open_poser_picker("obj", FileDialog.FILE_MODE_OPEN_FILE, PackedStringArray(["*.obj ; Wavefront OBJ"]))


func _on_poser_browse_out() -> void:
	_open_poser_picker("out", FileDialog.FILE_MODE_SAVE_FILE, PackedStringArray(["*.gltf ; glTF", "*.glb ; glTF Binary"]))


func _on_poser_browse_runtime() -> void:
	_open_poser_picker("runtime", FileDialog.FILE_MODE_OPEN_DIR, PackedStringArray())


func _on_poser_file_selected(path: String) -> void:
	if _poser_pick_target == "cr2" and _poser_cr2_edit != null:
		_poser_cr2_edit.text = path
	elif _poser_pick_target == "obj" and _poser_obj_edit != null:
		_poser_obj_edit.text = path
	elif _poser_pick_target == "out" and _poser_out_edit != null:
		_poser_out_edit.text = path
	elif _poser_pick_target == "runtime" and _poser_runtime_edit != null:
		_poser_runtime_edit.text = path
	_poser_pick_target = ""


func _on_poser_dialog_confirmed() -> void:
	if _poser_status_label == null:
		return
	var cr2_path: String = _poser_cr2_edit.text.strip_edges()
	var out_path: String = _poser_out_edit.text.strip_edges()
	var runtime_root: String = _poser_runtime_edit.text.strip_edges()
	var obj_path: String = ""
	if _poser_obj_edit != null:
		obj_path = _poser_obj_edit.text.strip_edges()

	if cr2_path.is_empty() or out_path.is_empty():
		_poser_status_label.text = "CR2 and Output are required."
		return

	var blender_exe: String = poser_cr2_blender_exe
	if blender_exe.is_empty():
		_poser_status_label.text = "Blender executable is not set (poser_cr2_blender_exe)."
		return

	var script_path: String = poser_cr2_blender_script
	if script_path.is_empty():
		_poser_status_label.text = "Blender script path is not set (poser_cr2_blender_script)."
		return

	if script_path.begins_with("res://"):
		script_path = ProjectSettings.globalize_path(script_path)

	var args: PackedStringArray = PackedStringArray([
		"--background",
		"--python", script_path,
		"--",
		"--cr2", cr2_path,
		"--out", out_path
	])
	if not runtime_root.is_empty():
		args.append("--runtime")
		args.append(runtime_root)
	if not obj_path.is_empty():
		args.append("--obj")
		args.append(obj_path)

	var pid: int = OS.create_process(blender_exe, args)
	if pid <= 0:
		_poser_status_label.text = "Failed to launch Blender process."
		return
	_poser_status_label.text = "Launched Blender (PID %d). Output will be written after conversion." % pid


func _on_mesh_ref_same_folder_toggled(pressed: bool) -> void:
	if _mesh_ref_replace_allow_fallback_check == null:
		return
	_mesh_ref_replace_allow_fallback_check.disabled = pressed
	if pressed:
		_mesh_ref_replace_allow_fallback_check.button_pressed = false


func _open_mesh_ref_replace_dialog() -> void:
	if not is_instance_valid(_mesh_ref_replace_dialog):
		_build_mesh_ref_replace_dialog()
	if not is_instance_valid(_mesh_ref_replace_dialog):
		push_warning("Densetsu Suite: Unable to open OBJ replacement dialog.")
		return
	_popup_window_fit_screen(_mesh_ref_replace_dialog, Vector2i(760, 180), Vector2i(560, 150))


func _on_mesh_ref_replace_dialog_confirmed() -> void:
	var dry_run: bool = true
	var same_folder_only: bool = true
	var allow_fallback: bool = false
	var current_folder_only: bool = true
	if _mesh_ref_replace_dry_run_check != null:
		dry_run = _mesh_ref_replace_dry_run_check.button_pressed
	if _mesh_ref_replace_same_folder_check != null:
		same_folder_only = _mesh_ref_replace_same_folder_check.button_pressed
	if _mesh_ref_replace_allow_fallback_check != null and not _mesh_ref_replace_allow_fallback_check.disabled:
		allow_fallback = _mesh_ref_replace_allow_fallback_check.button_pressed
	if _mesh_ref_replace_scope_current_folder_check != null:
		current_folder_only = _mesh_ref_replace_scope_current_folder_check.button_pressed

	var candidate_scope_root: String = "res://"
	if current_folder_only:
		candidate_scope_root = _get_filesystem_current_folder()

	var target_scope_root: String = "res://"
	_run_replace_mesh_refs_with_obj_project(
		dry_run,
		same_folder_only,
		allow_fallback,
		target_scope_root,
		candidate_scope_root
	)


func _get_filesystem_current_folder() -> String:
	var iface: EditorInterface = get_editor_interface()
	if iface == null:
		return "res://"
	var dock: Object = iface.get_file_system_dock()
	if dock == null:
		return "res://"

	if dock.has_method("get_current_path"):
		var p_any: Variant = dock.call("get_current_path")
		var p: String = str(p_any)
		if not p.is_empty():
			if p.get_extension().is_empty():
				return p
			return p.get_base_dir()

	if dock.has_method("get_selected_path"):
		var s_any: Variant = dock.call("get_selected_path")
		var s: String = str(s_any)
		if not s.is_empty():
			if s.get_extension().is_empty():
				return s
			return s.get_base_dir()

	var selected_paths: PackedStringArray = _get_filesystem_selection()
	if not selected_paths.is_empty():
		var first_path: String = selected_paths[0]
		if first_path.get_extension().is_empty():
			return first_path
		return first_path.get_base_dir()

	return "res://"


func _resolve_context_folder_from_paths(paths: PackedStringArray) -> String:
	if paths.is_empty():
		return ""
	var first_path: String = str(paths[0]).strip_edges()
	if first_path.is_empty():
		return ""
	if DirAccess.open(first_path) != null:
		return first_path
	if FileAccess.file_exists(first_path):
		return first_path.get_base_dir()
	return ""


func _resolve_first_companion_source_path(paths: PackedStringArray) -> String:
	if paths.is_empty():
		return ""
	var generator = TEXTURE_MAP_GENERATOR_SCRIPT.new()
	if generator == null or not generator.has_method("collect_generation_sources_for_paths"):
		return ""
	var files: PackedStringArray = generator.collect_generation_sources_for_paths(paths, false)
	if files.is_empty():
		return ""
	return files[0]


func _show_mesh_ref_replace_report(result: Dictionary) -> void:
	if not is_instance_valid(_mesh_ref_replace_report_dialog):
		_build_mesh_ref_replace_report_dialog()
	if not is_instance_valid(_mesh_ref_replace_report_dialog):
		return

	var lines: PackedStringArray = PackedStringArray()
	lines.append("Densetsu OBJ Replacement Report")
	lines.append("")
	lines.append("Scope: %s" % str(result.get("scope_root", "res://")))
	lines.append("OBJ Search Scope: %s" % str(result.get("obj_scope_root", "res://")))
	lines.append("Dry Run: %s" % str(result.get("dry_run", true)))
	lines.append("Same Folder Only: %s" % str(result.get("same_folder_only", true)))
	lines.append("Allow Fallback: %s" % str(result.get("allow_basename_fallback", false)))
	lines.append("")
	lines.append("Scanned Files: %d" % int(result.get("scanned", 0)))
	lines.append("Files With Replacements: %d" % int(result.get("updated_files", 0)))
	lines.append("Total Replacements: %d" % int(result.get("replacements", 0)))
	lines.append("Failed Writes/Reads: %d" % int(result.get("failed", 0)))
	lines.append("")
	lines.append("OBJ In Scope: %d" % int(result.get("obj_total", 0)))
	lines.append("OBJ Basenames Used: %d" % int(result.get("obj_used", 0)))
	lines.append("Duplicate OBJ Basenames: %d" % int(result.get("obj_duplicate_basenames", 0)))
	lines.append("Mesh TRES_RES In OBJ Scope: %d" % int(result.get("mesh_res_total_in_obj_scope", 0)))
	lines.append("Mesh TRES_RES With Same-Folder OBJ: %d" % int(result.get("mesh_res_with_same_folder_obj", 0)))
	lines.append("Mesh TRES_RES Without Same-Folder OBJ: %d" % int(result.get("mesh_res_without_same_folder_obj", 0)))
	lines.append("")
	lines.append("Note: replacement counts below are live path references in text resources, not raw pair totals.")
	lines.append("")
	lines.append("Same-Folder Matches: %d" % int(result.get("same_folder_matches", 0)))
	lines.append("Fallback Matches: %d" % int(result.get("fallback_matches", 0)))
	lines.append("UID Cleanups On Existing OBJ Refs: %d" % int(result.get("uid_cleanups", 0)))
	lines.append("Conflicts (Missing OBJ): %d" % int(result.get("conflicts_missing_obj", 0)))
	lines.append("Conflicts (Ambiguous Fallback): %d" % int(result.get("conflicts_ambiguous_fallback", 0)))
	lines.append("")

	var samples_any: Variant = result.get("conflict_samples", PackedStringArray())
	if samples_any is PackedStringArray:
		var samples: PackedStringArray = samples_any
		if not samples.is_empty():
			lines.append("Conflict Samples:")
			for sample in samples:
				lines.append(" - " + str(sample))

	var report_text: String = "\n".join(lines)
	if _mesh_ref_replace_report_text != null:
		_mesh_ref_replace_report_text.text = report_text
	_popup_window_fit_screen(_mesh_ref_replace_report_dialog, Vector2i(980, 460), Vector2i(680, 280))


func _show_tool_log(title_suffix: String, text: String) -> void:
	if not _tool_log_should_popup(title_suffix, text):
		return
	if not is_instance_valid(_tool_log_dialog):
		_build_tool_log_dialog()
	if not is_instance_valid(_tool_log_dialog):
		return
	_tool_log_dialog.title = "Densetsu Tool Log%s" % title_suffix
	if _tool_log_text != null:
		_tool_log_text.text = text
	_popup_window_fit_screen(_tool_log_dialog, Vector2i(1020, 620), Vector2i(700, 340))


func _tool_log_should_popup(title_suffix: String, text: String) -> bool:
	var title_lower: String = title_suffix.to_lower()
	var text_lower: String = text.to_lower()
	if title_lower.contains("failed") or title_lower.contains("error") or title_lower.contains("warning") or title_lower.contains("missing"):
		return true
	if text_lower.contains("[fail]"):
		return true
	if _tool_log_has_nonzero_counter(text, "Failed:"):
		return true
	if _tool_log_has_nonzero_counter(text, "Errors:"):
		return true
	if _tool_log_has_nonzero_counter(text, "failed="):
		return true
	if _tool_log_has_nonzero_counter(text, "errors="):
		return true
	if _tool_log_has_nonzero_counter(text, "missing_import="):
		return true
	if _tool_log_has_nonzero_counter(text, "missing="):
		return true
	if _tool_log_has_nonzero_counter(text, "ambiguous="):
		return true
	if _tool_log_has_nonzero_counter(text, "conflicts="):
		return true
	return false


func _tool_log_has_nonzero_counter(text: String, token: String) -> bool:
	var lines: PackedStringArray = text.split("\n")
	for line in lines:
		var idx: int = line.find(token)
		if idx < 0:
			continue
		var value_text: String = line.substr(idx + token.length()).strip_edges()
		var digits := ""
		for ch_idx in range(value_text.length()):
			var ch: String = value_text.substr(ch_idx, 1)
			if ch >= "0" and ch <= "9":
				digits += ch
				continue
			if not digits.is_empty():
				break
		if digits.is_empty():
			continue
		if int(digits) > 0:
			return true
	return false


func _open_texture_utility_dialog(paths: PackedStringArray, preset: Dictionary = {}) -> void:
	if not is_instance_valid(_texture_utility_dialog):
		_build_texture_utility_dialog()
	if not is_instance_valid(_texture_utility_dialog):
		push_warning("Densetsu Suite: Unable to open Texture Utility.")
		return
	_texture_utility_session = {
		"paths": paths,
		"recursive": bool(preset.get("recursive", true)),
		"status": "idle",
		"title_suffix": " - Texture Utility",
		"log_lines": PackedStringArray(),
	}
	_texture_utility_recursive_check.button_pressed = bool(preset.get("recursive", true))
	_texture_utility_upscale_check.button_pressed = bool(preset.get("do_upscale", false))
	_texture_utility_pot_check.button_pressed = bool(preset.get("do_pot", true))
	_texture_utility_generation_check.button_pressed = bool(preset.get("do_generation", false))
	_texture_utility_output_mode_option.select(int(preset.get("output_mode", 0)))
	var upscale_mode := str(preset.get("upscale_mode", "xbrz_2x"))
	_texture_utility_upscale_mode_option.select(0 if upscale_mode == "xbrz_2x" else 1)
	var pot_longest := int(preset.get("pot_longest_side", 1024))
	for index in range(_texture_utility_pot_target_option.item_count):
		if int(_texture_utility_pot_target_option.get_item_id(index)) == pot_longest:
			_texture_utility_pot_target_option.select(index)
			break
	_texture_utility_generation_mode_option.select(1 if bool(preset.get("generate_all", false)) else 0)
	_refresh_texture_utility_dialog()
	_popup_window_fit_screen(_texture_utility_dialog, Vector2i(980, 760), Vector2i(760, 520))


func _refresh_texture_utility_dialog() -> void:
	if not is_instance_valid(_texture_utility_dialog):
		return
	var status := "idle"
	var stage := ""
	var files_total := 0
	var files_done := 0
	var generation_total := 0
	var generation_done := 0
	var log_lines := PackedStringArray()
	var paths := PackedStringArray()
	var recursive := true
	if not _texture_utility_session.is_empty():
		status = str(_texture_utility_session.get("status", "idle"))
		stage = str(_texture_utility_session.get("stage", ""))
		files_total = int(_texture_utility_session.get("total_sources", 0))
		files_done = int(_texture_utility_session.get("current_index", 0))
		generation_total = int(_texture_utility_session.get("generation_total", 0))
		generation_done = int(_texture_utility_session.get("generation_index", 0))
		log_lines = _texture_utility_session.get("log_lines", PackedStringArray())
		paths = _texture_utility_session.get("paths", PackedStringArray())
		recursive = bool(_texture_utility_session.get("recursive", true))
	else:
		paths = PackedStringArray()
	if _texture_utility_status_label != null:
		var status_lines := PackedStringArray()
		status_lines.append("Status: %s" % status)
		if not stage.is_empty():
			status_lines.append("Stage: %s" % stage)
		if files_total > 0:
			status_lines.append("Transform Progress: %d / %d" % [files_done, files_total])
		if generation_total > 0:
			status_lines.append("Generation Progress: %d / %d" % [generation_done, generation_total])
		_texture_utility_status_label.text = " | ".join(status_lines)
	if _texture_utility_scope_label != null:
		var scope_lines := PackedStringArray()
		scope_lines.append("Selected Paths: %d" % paths.size())
		scope_lines.append("Recursive: %s" % str(recursive))
		if not paths.is_empty():
			scope_lines.append("First Path: %s" % paths[0])
		_texture_utility_scope_label.text = "\n".join(scope_lines)
	if _texture_utility_summary_text != null:
		var lines := PackedStringArray()
		lines.append("Texture Utility")
		lines.append("")
		lines.append("Pipeline Order:")
		lines.append("  1. Upscale")
		lines.append("  2. Normalize to PoT")
		lines.append("  3. Generation")
		lines.append("")
		lines.append("Current Settings:")
		lines.append("  Upscale: %s" % str(_texture_utility_upscale_check.button_pressed))
		lines.append("  Upscale Mode: %s" % _texture_utility_upscale_mode_name())
		lines.append("  Normalize to PoT: %s" % str(_texture_utility_pot_check.button_pressed))
		lines.append("  Longest Side Target: %d" % _texture_utility_selected_pot_target())
		lines.append("  Generation: %s" % str(_texture_utility_generation_check.button_pressed))
		lines.append("  Generation Mode: %s" % ("Generate All" if _texture_utility_generation_mode_option.selected == 1 else "Missing Only"))
		lines.append("  Output Mode: %s" % ("Copy" if _texture_utility_output_mode_option.selected == 1 else "Overwrite"))
		lines.append("  Chunk Size: %d" % texture_utility_chunk_size)
		lines.append("")
		lines.append("[recent]")
		if log_lines.is_empty():
			lines.append("  <no activity>")
		else:
			_append_limited_paths(lines, log_lines, 24)
		_texture_utility_summary_text.text = "\n".join(lines)
	if _texture_utility_run_button != null:
		_texture_utility_run_button.disabled = status == "running"
	if _texture_utility_upscale_mode_option != null:
		_texture_utility_upscale_mode_option.disabled = not _texture_utility_upscale_check.button_pressed
	if _texture_utility_pot_target_option != null:
		_texture_utility_pot_target_option.disabled = not _texture_utility_pot_check.button_pressed
	if _texture_utility_generation_mode_option != null:
		_texture_utility_generation_mode_option.disabled = not _texture_utility_generation_check.button_pressed


func _on_texture_utility_stage_toggled(_pressed: bool) -> void:
	_refresh_texture_utility_dialog()


func _on_texture_utility_confirmed() -> void:
	_start_texture_utility_session()


func _on_texture_utility_canceled() -> void:
	if _texture_utility_session.is_empty():
		return
	if str(_texture_utility_session.get("status", "idle")) == "running":
		_texture_utility_session["status"] = "canceled"
		var log_lines: PackedStringArray = _texture_utility_session.get("log_lines", PackedStringArray())
		log_lines.append("Canceled by user.")
		_texture_utility_session["log_lines"] = log_lines
	_refresh_texture_utility_dialog()


func _start_texture_utility_session() -> void:
	var paths: PackedStringArray = _texture_utility_session.get("paths", PackedStringArray())
	if paths.is_empty():
		push_warning("Densetsu Suite: Select texture files or folders first.")
		return
	if _texture_resize_helper == null:
		_texture_resize_helper = _instantiate_plugin(TEXTURE_RESIZE_PLUGIN_SCRIPT)
	if _texture_resize_helper == null:
		push_warning("Densetsu Suite: Texture utility backend unavailable.")
		return
	var recursive := _texture_utility_recursive_check.button_pressed if _texture_utility_recursive_check != null else true
	var files: PackedStringArray = _texture_resize_helper.call("collect_source_images_for_paths", paths, recursive)
	if files.is_empty():
		push_warning("Densetsu Suite: No supported source textures found in selection.")
		return
	var do_upscale := _texture_utility_upscale_check.button_pressed if _texture_utility_upscale_check != null else false
	var do_pot := _texture_utility_pot_check.button_pressed if _texture_utility_pot_check != null else false
	var do_generation := _texture_utility_generation_check.button_pressed if _texture_utility_generation_check != null else false
	if not do_upscale and not do_pot and not do_generation:
		push_warning("Densetsu Suite: Enable at least one Texture Utility stage.")
		return
	var output_mode := _texture_utility_output_mode_option.selected if _texture_utility_output_mode_option != null else 0
	var generation_all := _texture_utility_generation_mode_option.selected == 1 if _texture_utility_generation_mode_option != null else false
	var config := {
		"do_upscale": do_upscale,
		"upscale_mode": _texture_utility_upscale_mode_name(),
		"do_pot": do_pot,
		"pot_longest_side": _texture_utility_selected_pot_target(),
		"output_mode": output_mode,
	}
	var upscaler: Object = TEXTURE_UPSCALE_NATIVE_SCRIPT.new()
	_texture_utility_session = {
		"paths": paths,
		"recursive": recursive,
		"status": "running",
		"stage": "transform",
		"title_suffix": " - Texture Utility",
		"config": config,
		"files": files,
		"total_sources": files.size(),
		"current_index": 0,
		"processed_count": 0,
		"saved_files": PackedStringArray(),
		"final_files": PackedStringArray(),
		"skipped_files": PackedStringArray(),
		"errors": PackedStringArray(),
		"log_lines": PackedStringArray([
			"Queued %d source texture(s)." % files.size(),
			"Stages: upscale=%s pot=%s generation=%s" % [str(do_upscale), str(do_pot), str(do_generation)],
		]),
		"upscaler": upscaler,
		"do_generation": do_generation,
		"generate_all": generation_all,
		"generation_index": 0,
		"generation_total": 0,
		"generation_processed_count": 0,
		"generation_generated_files": PackedStringArray(),
		"generation_skipped_files": PackedStringArray(),
		"generation_errors": PackedStringArray(),
	}
	_refresh_texture_utility_dialog()
	set_process(true)


func _poll_texture_utility_session() -> void:
	if _texture_utility_session.is_empty():
		return
	if str(_texture_utility_session.get("status", "")) != "running":
		_refresh_texture_utility_dialog()
		return
	var stage := str(_texture_utility_session.get("stage", "transform"))
	match stage:
		"transform":
			var helper: Object = _texture_resize_helper
			if helper == null:
				_texture_utility_session["status"] = "failed"
				var fail_lines: PackedStringArray = _texture_utility_session.get("log_lines", PackedStringArray())
				fail_lines.append("Texture utility backend is unavailable.")
				_texture_utility_session["log_lines"] = fail_lines
				_refresh_texture_utility_dialog()
				return
			var files: PackedStringArray = _texture_utility_session.get("files", PackedStringArray())
			var current_index := int(_texture_utility_session.get("current_index", 0))
			var config: Dictionary = _texture_utility_session.get("config", {})
			var upscaler: Object = _texture_utility_session.get("upscaler", null)
			var report: Dictionary = helper.call("process_files_chunk", files, current_index, texture_utility_chunk_size, config, upscaler)
			_texture_utility_session["current_index"] = int(report.get("next_index", current_index))
			_texture_utility_session["processed_count"] = int(_texture_utility_session.get("processed_count", 0)) + int(report.get("processed_count", 0))
			_texture_utility_session["saved_files"] = _append_unique_paths(_texture_utility_session.get("saved_files", PackedStringArray()), report.get("saved_files", PackedStringArray()))
			_texture_utility_session["final_files"] = _append_unique_paths(_texture_utility_session.get("final_files", PackedStringArray()), report.get("final_files", PackedStringArray()))
			_texture_utility_session["skipped_files"] = _append_unique_paths(_texture_utility_session.get("skipped_files", PackedStringArray()), report.get("skipped_files", PackedStringArray()))
			_texture_utility_session["errors"] = _append_unique_paths(_texture_utility_session.get("errors", PackedStringArray()), report.get("errors", PackedStringArray()))
			var log_lines: PackedStringArray = _texture_utility_session.get("log_lines", PackedStringArray())
			log_lines.append("Transform chunk: %d -> %d, ok=%d saved=%d skipped=%d errors=%d" % [
				current_index,
				int(report.get("next_index", current_index)),
				int(report.get("processed_count", 0)),
				PackedStringArray(report.get("saved_files", PackedStringArray())).size(),
				PackedStringArray(report.get("skipped_files", PackedStringArray())).size(),
				PackedStringArray(report.get("errors", PackedStringArray())).size(),
			])
			_texture_utility_session["log_lines"] = log_lines
			if bool(report.get("done", false)):
				if bool(_texture_utility_session.get("do_generation", false)):
					var final_files: PackedStringArray = _texture_utility_session.get("final_files", PackedStringArray())
					_texture_utility_session["stage"] = "generation"
					_texture_utility_session["generation_total"] = final_files.size()
					log_lines.append("Starting companion-map generation on %d final file(s)." % final_files.size())
					_texture_utility_session["log_lines"] = log_lines
				else:
					_texture_utility_session["status"] = "done"
					log_lines.append("Texture utility complete.")
					_texture_utility_session["log_lines"] = log_lines
					_request_filesystem_refresh()
		"generation":
			var final_files: PackedStringArray = _texture_utility_session.get("final_files", PackedStringArray())
			var generator: Object = TEXTURE_MAP_GENERATOR_SCRIPT.new()
			var gen_options := {
				"only_missing": not bool(_texture_utility_session.get("generate_all", false)),
			}
			var generation_index := int(_texture_utility_session.get("generation_index", 0))
			var generation_report: Dictionary = generator.call("generate_for_files_chunk", final_files, generation_index, companion_map_generation_chunk_size, gen_options)
			_texture_utility_session["generation_index"] = int(generation_report.get("next_index", generation_index))
			_texture_utility_session["generation_processed_count"] = int(_texture_utility_session.get("generation_processed_count", 0)) + int(generation_report.get("processed_count", 0))
			_texture_utility_session["generation_generated_files"] = _append_unique_paths(_texture_utility_session.get("generation_generated_files", PackedStringArray()), generation_report.get("generated_files", PackedStringArray()))
			_texture_utility_session["generation_skipped_files"] = _append_unique_paths(_texture_utility_session.get("generation_skipped_files", PackedStringArray()), generation_report.get("skipped_files", PackedStringArray()))
			_texture_utility_session["generation_errors"] = _append_unique_paths(_texture_utility_session.get("generation_errors", PackedStringArray()), generation_report.get("errors", PackedStringArray()))
			var generation_lines: PackedStringArray = _texture_utility_session.get("log_lines", PackedStringArray())
			generation_lines.append("Generation chunk: %d -> %d, ok=%d generated=%d skipped=%d errors=%d" % [
				generation_index,
				int(generation_report.get("next_index", generation_index)),
				int(generation_report.get("processed_count", 0)),
				PackedStringArray(generation_report.get("generated_files", PackedStringArray())).size(),
				PackedStringArray(generation_report.get("skipped_files", PackedStringArray())).size(),
				PackedStringArray(generation_report.get("errors", PackedStringArray())).size(),
			])
			_texture_utility_session["log_lines"] = generation_lines
			if bool(generation_report.get("done", false)):
				_texture_utility_session["status"] = "done"
				generation_lines.append("Texture utility complete.")
				_texture_utility_session["log_lines"] = generation_lines
				_request_filesystem_refresh()
	_refresh_texture_utility_dialog()


func _append_unique_paths(existing: PackedStringArray, extra_any: Variant) -> PackedStringArray:
	var out := PackedStringArray(existing)
	if extra_any is PackedStringArray:
		for entry in extra_any:
			if not out.has(entry):
				out.append(entry)
	elif extra_any is Array:
		for entry_any in extra_any:
			var entry := str(entry_any)
			if not out.has(entry):
				out.append(entry)
	return out


func _texture_utility_upscale_mode_name() -> String:
	if _texture_utility_upscale_mode_option == null:
		return "xbrz_2x"
	return "xbrz_4x" if _texture_utility_upscale_mode_option.selected == 1 else "xbrz_2x"


func _texture_utility_selected_pot_target() -> int:
	if _texture_utility_pot_target_option == null:
		return 1024
	return int(_texture_utility_pot_target_option.get_item_id(_texture_utility_pot_target_option.selected))


func _refresh_companion_map_generation_log() -> void:
	if _companion_map_generation_session.is_empty():
		return
	var title_suffix := str(_companion_map_generation_session.get("title_suffix", " - Companion Map Generation"))
	var files: PackedStringArray = _companion_map_generation_session.get("files", PackedStringArray())
	var current_index := int(_companion_map_generation_session.get("current_index", 0))
	var total_sources := int(_companion_map_generation_session.get("total_sources", files.size()))
	var processed_ok := int(_companion_map_generation_session.get("processed_count", 0))
	var generated_files: PackedStringArray = _companion_map_generation_session.get("generated_files", PackedStringArray())
	var skipped_files: PackedStringArray = _companion_map_generation_session.get("skipped_files", PackedStringArray())
	var errors: PackedStringArray = _companion_map_generation_session.get("errors", PackedStringArray())
	var started_at_msec := int(_companion_map_generation_session.get("started_at_msec", Time.get_ticks_msec()))
	var elapsed_msec := maxi(Time.get_ticks_msec() - started_at_msec, 0)
	var lines := PackedStringArray()
	lines.append("Chunked Companion Map Generation")
	lines.append("")
	lines.append("Status: %s" % str(_companion_map_generation_session.get("status", "running")))
	lines.append("Progress: %d / %d source image(s)" % [current_index, total_sources])
	lines.append("Processed OK: %d" % processed_ok)
	lines.append("Generated Files: %d" % generated_files.size())
	lines.append("Skipped: %d" % skipped_files.size())
	lines.append("Errors: %d" % errors.size())
	lines.append("Chunk Size: %d" % int(_companion_map_generation_session.get("chunk_size", companion_map_generation_chunk_size)))
	lines.append("Elapsed: %s" % _format_duration_msec(elapsed_msec))
	var mode_label := str(_companion_map_generation_session.get("mode_label", ""))
	if mode_label.is_empty():
		mode_label = "Missing Only" if bool(_companion_map_generation_session.get("only_missing", true)) else "Generate All"
	lines.append("Mode: %s" % mode_label)
	lines.append("Recursive: %s" % str(bool(_companion_map_generation_session.get("recursive", false))))
	var paths: PackedStringArray = _companion_map_generation_session.get("paths", PackedStringArray())
	if not paths.is_empty():
		lines.append("")
		lines.append("[paths]")
		_append_limited_paths(lines, paths, 12)
	var chunk_messages: PackedStringArray = _companion_map_generation_session.get("chunk_messages", PackedStringArray())
	if not chunk_messages.is_empty():
		lines.append("")
		lines.append("[recent_chunks]")
		_append_limited_paths(lines, chunk_messages, 12)
	if not errors.is_empty():
		lines.append("")
		lines.append("[errors]")
		_append_limited_paths(lines, errors, 24)
	if not skipped_files.is_empty():
		lines.append("")
		lines.append("[skipped]")
		_append_limited_paths(lines, skipped_files, 24)
	if not is_instance_valid(_tool_log_dialog):
		_build_tool_log_dialog()
	if not is_instance_valid(_tool_log_dialog):
		return
	_tool_log_dialog.title = "Densetsu Tool Log%s" % title_suffix
	if _tool_log_text != null:
		_tool_log_text.text = "\n".join(lines)
	if not _tool_log_dialog.visible:
		_popup_window_fit_screen(_tool_log_dialog, Vector2i(1020, 620), Vector2i(700, 340))


func _format_duration_msec(value: int) -> String:
	var total_seconds := maxi(int(floor(float(value) / 1000.0)), 0)
	var minutes := int(total_seconds / 60)
	var seconds := int(total_seconds % 60)
	return "%02d:%02d" % [minutes, seconds]


func _open_move_dialog(paths: PackedStringArray) -> void:
	if paths.is_empty():
		push_warning("Densetsu Suite: Select one or more files or folders first.")
		return
	if not is_instance_valid(_move_dialog):
		_build_move_dialog()
	if not is_instance_valid(_move_dialog):
		return
	_move_pending_paths = paths
	if _move_destination_edit != null:
		var initial_destination: String = _get_last_move_destination_folder()
		if initial_destination.is_empty():
			initial_destination = _get_filesystem_current_folder()
		_move_destination_edit.text = initial_destination
	_popup_window_fit_screen(_move_dialog, Vector2i(760, 160), Vector2i(620, 140))


func _on_move_browse_pressed() -> void:
	if not is_instance_valid(_move_folder_dialog):
		_build_move_dialog()
	if not is_instance_valid(_move_folder_dialog):
		return
	var start_dir: String = _get_filesystem_current_folder()
	if _move_destination_edit != null and not _move_destination_edit.text.strip_edges().is_empty():
		start_dir = _move_destination_edit.text.strip_edges()
	if is_instance_valid(_move_dialog):
		_move_dialog.hide()
	# Opening the folder picker in the same frame can keep the hidden confirmation dialog
	# registered as the exclusive child window. Defer the popup to the next idle frame.
	call_deferred("_popup_move_folder_dialog", start_dir)


func _popup_move_folder_dialog(start_dir: String) -> void:
	if not is_instance_valid(_move_folder_dialog):
		return
	_move_folder_dialog.current_dir = start_dir
	_popup_window_fit_screen(_move_folder_dialog, Vector2i(960, 620), Vector2i(720, 420))


func _on_move_destination_selected(path: String) -> void:
	if _move_destination_edit != null:
		_move_destination_edit.text = path
	_set_last_move_destination_folder(path)
	if is_instance_valid(_move_dialog):
		_popup_window_fit_screen(_move_dialog, Vector2i(760, 160), Vector2i(620, 140))


func _on_move_destination_canceled() -> void:
	if is_instance_valid(_move_dialog):
		_popup_window_fit_screen(_move_dialog, Vector2i(760, 160), Vector2i(620, 140))


func _on_move_dialog_confirmed() -> void:
	var destination_dir: String = ""
	if _move_destination_edit != null:
		destination_dir = _move_destination_edit.text.strip_edges()
	_run_move_selected_to_folder(_move_pending_paths, destination_dir)


func _run_move_selected_to_folder(paths: PackedStringArray, destination_dir: String) -> void:
	if paths.is_empty():
		push_warning("Densetsu Suite: Nothing selected to move.")
		return
	if destination_dir.is_empty():
		push_warning("Densetsu Suite: Destination folder is empty.")
		return
	if not destination_dir.begins_with("res://"):
		push_warning("Densetsu Suite: Destination folder must be inside the project (res://...).")
		return
	_set_last_move_destination_folder(destination_dir)

	var destination_abs: String = ProjectSettings.globalize_path(destination_dir)
	DirAccess.make_dir_recursive_absolute(destination_abs)
	var expanded_paths: PackedStringArray = _expand_move_paths_with_obj_companions(paths)
	var obj_targets_to_rewrite: PackedStringArray = PackedStringArray()

	var moved: int = 0
	var skipped: int = 0
	var failed: int = 0
	var fail_lines: PackedStringArray = PackedStringArray()
	for raw_path: String in expanded_paths:
		var source_path: String = raw_path.strip_edges()
		if source_path.is_empty():
			continue
		var source_name: String = source_path.get_file()
		if source_name.is_empty():
			source_name = source_path.trim_suffix("/").get_file()
		var target_path: String = destination_dir.path_join(source_name)
		if source_path == target_path:
			skipped += 1
			continue
		var target_abs: String = ProjectSettings.globalize_path(target_path)
		if FileAccess.file_exists(target_abs) or DirAccess.dir_exists_absolute(target_abs):
			failed += 1
			fail_lines.append("Target exists: %s" % target_path)
			continue
		var err: int = DirAccess.rename_absolute(ProjectSettings.globalize_path(source_path), target_abs)
		if err == OK:
			moved += 1
			if source_path.get_extension().to_lower() == "obj":
				obj_targets_to_rewrite.append(target_path)
		else:
			failed += 1
			fail_lines.append("%s -> %s (err %d)" % [source_path, target_path, err])

	for obj_path: String in obj_targets_to_rewrite:
		if not _rewrite_obj_mtllibs_to_local(obj_path):
			fail_lines.append("Failed to normalize mtllib refs in %s" % obj_path)

	_request_filesystem_refresh()

	var summary: String = "Densetsu Suite: move complete moved=%d skipped=%d failed=%d dest=%s" % [moved, skipped, failed, destination_dir]
	print(summary)
	if failed > 0:
		push_warning(summary + "\n" + "\n".join(fail_lines))


func _expand_move_paths_with_obj_companions(paths: PackedStringArray) -> PackedStringArray:
	var expanded: PackedStringArray = PackedStringArray()
	var seen: Dictionary = {}
	for raw_path: String in paths:
		var source_path: String = raw_path.strip_edges()
		if source_path.is_empty():
			continue
		if not seen.has(source_path):
			seen[source_path] = true
			expanded.append(source_path)
		if source_path.get_extension().to_lower() != "obj":
			continue
		for companion_path: String in _get_obj_companion_mtl_paths(source_path):
			if seen.has(companion_path):
				continue
			seen[companion_path] = true
			expanded.append(companion_path)
	return expanded


func _get_obj_companion_mtl_paths(obj_path: String) -> PackedStringArray:
	var companions: PackedStringArray = PackedStringArray()
	for raw_ref: String in _get_obj_mtllib_refs(obj_path):
		var source_path: String = _resolve_obj_mtllib_source_path(obj_path, raw_ref)
		if source_path.is_empty():
			continue
		if not FileAccess.file_exists(ProjectSettings.globalize_path(source_path)):
			continue
		companions.append(source_path)
	return companions


func _get_obj_mtllib_refs(obj_path: String) -> PackedStringArray:
	var refs: PackedStringArray = PackedStringArray()
	var file: FileAccess = FileAccess.open(obj_path, FileAccess.READ)
	if file == null:
		return refs
	while not file.eof_reached():
		var line: String = file.get_line()
		if line.begins_with("mtllib "):
			refs.append(line.substr(7).strip_edges())
	return refs


func _decode_obj_mtllib_ref(raw_ref: String) -> String:
	return raw_ref.strip_edges().replace("\\ ", " ").replace("\\", "/")


func _resolve_obj_mtllib_source_path(obj_path: String, raw_ref: String) -> String:
	var decoded_ref: String = _decode_obj_mtllib_ref(raw_ref)
	if decoded_ref.is_empty():
		return ""
	if decoded_ref.contains(":/") or decoded_ref.begins_with("/"):
		if not FileAccess.file_exists(decoded_ref):
			return ""
		var localized: String = ProjectSettings.localize_path(decoded_ref)
		if localized.begins_with("res://"):
			return localized
		return ""
	return obj_path.get_base_dir().path_join(decoded_ref)


func _rewrite_obj_mtllibs_to_local(obj_path: String) -> bool:
	var source_text: String = FileAccess.get_file_as_string(obj_path)
	if source_text.is_empty() and not FileAccess.file_exists(obj_path):
		return false
	var lines: PackedStringArray = source_text.split("\n", false)
	var changed: bool = false
	for i: int in range(lines.size()):
		var line: String = lines[i]
		if not line.begins_with("mtllib "):
			continue
		var basename: String = _decode_obj_mtllib_ref(line.substr(7)).get_file()
		if basename.is_empty():
			continue
		var normalized_line: String = "mtllib %s" % basename
		if lines[i] != normalized_line:
			lines[i] = normalized_line
			changed = true
	if not changed:
		return true
	var file: FileAccess = FileAccess.open(obj_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string("\n".join(lines))
	return true


func _get_last_move_destination_folder() -> String:
	var editor_settings: EditorSettings = EditorInterface.get_editor_settings()
	if editor_settings == null:
		return ""
	var value: Variant = editor_settings.get_project_metadata(
		MOVE_HELPER_METADATA_SECTION,
		MOVE_HELPER_METADATA_KEY_LAST_FOLDER,
		""
	)
	var path: String = str(value).strip_edges()
	if path.begins_with("res://"):
		return path
	return ""


func _set_last_move_destination_folder(path: String) -> void:
	var trimmed: String = path.strip_edges()
	if not trimmed.begins_with("res://"):
		return
	var editor_settings: EditorSettings = EditorInterface.get_editor_settings()
	if editor_settings == null:
		return
	editor_settings.set_project_metadata(
		MOVE_HELPER_METADATA_SECTION,
		MOVE_HELPER_METADATA_KEY_LAST_FOLDER,
		trimmed
	)


func _popup_window_fit_screen(win: Window, preferred_size: Vector2i, min_size: Vector2i) -> void:
	if win == null:
		return
	win.popup()
	_clamp_window_to_usable_screen(win, preferred_size, min_size)
	call_deferred("_clamp_window_to_usable_screen", win, preferred_size, min_size)


func _clamp_window_to_usable_screen(win: Window, preferred_size: Vector2i, min_size: Vector2i) -> void:
	if not is_instance_valid(win):
		return
	var usable: Rect2i = _get_editor_dialog_bounds_rect()
	var margin: int = 8
	var max_w: int = int(max(320, usable.size.x - (margin * 2)))
	var max_h: int = int(max(220, usable.size.y - (margin * 2)))
	win.max_size = Vector2i(max_w, max_h)

	var desired: Vector2i = win.size
	if desired.x <= 0 or desired.y <= 0:
		desired = preferred_size
	desired.x = int(max(min_size.x, desired.x))
	desired.y = int(max(min_size.y, desired.y))
	desired.x = int(min(desired.x, max_w))
	desired.y = int(min(desired.y, max_h))
	win.size = desired

	var pos: Vector2i = win.position
	var min_x: int = usable.position.x + margin
	var min_y: int = usable.position.y + margin
	var max_x: int = usable.position.x + usable.size.x - desired.x - margin
	var max_y: int = usable.position.y + usable.size.y - desired.y - margin
	if max_x < min_x:
		max_x = min_x
	if max_y < min_y:
		max_y = min_y
	pos.x = clampi(pos.x, min_x, max_x)
	pos.y = clampi(pos.y, min_y, max_y)
	win.position = pos


func _get_editor_dialog_bounds_rect() -> Rect2i:
	var screen: int = DisplayServer.window_get_current_screen()
	var screen_usable: Rect2i = DisplayServer.screen_get_usable_rect(screen)
	if screen_usable.size.x <= 0 or screen_usable.size.y <= 0:
		var full_size: Vector2i = DisplayServer.screen_get_size(screen)
		screen_usable = Rect2i(Vector2i.ZERO, full_size)

	var iface: EditorInterface = get_editor_interface()
	if iface != null:
		var base: Control = iface.get_base_control()
		if base != null:
			var editor_window: Window = base.get_window()
			if editor_window != null:
				var editor_rect: Rect2i = Rect2i(editor_window.position, editor_window.size)
				if editor_rect.size.x > 0 and editor_rect.size.y > 0:
					var clipped: Rect2i = editor_rect.intersection(screen_usable)
					if clipped.size.x > 0 and clipped.size.y > 0:
						return clipped
					return screen_usable
	return screen_usable


func _get_filesystem_selection() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var iface: EditorInterface = get_editor_interface()
	if iface and iface.has_method("get_selected_paths"):
		var sel_any: Variant = iface.call("get_selected_paths")
		if sel_any is PackedStringArray:
			out = sel_any
		elif sel_any is Array:
			for p in sel_any:
				out.append(str(p))
	if out.size() > 0:
		return out

	var dock: Object = iface.get_file_system_dock() if iface else null
	if dock == null:
		return out

	if dock.has_method("get_selected_paths"):
		var sel_paths: Variant = dock.get_selected_paths()
		if sel_paths is PackedStringArray:
			return sel_paths
		if sel_paths is Array:
			for p in sel_paths:
				out.append(str(p))
			return out

	if dock.has_method("get_selected_files"):
		var sel_files: Variant = dock.get_selected_files()
		if sel_files is PackedStringArray:
			return sel_files
		if sel_files is Array:
			for p in sel_files:
				out.append(str(p))
			return out

	if dock.has_method("get_selected_file"):
		var sel_file: Variant = dock.get_selected_file()
		if sel_file is String and str(sel_file) != "":
			out.append(str(sel_file))
	return out


func _get_current_edited_scene_path() -> String:
	var iface: EditorInterface = get_editor_interface()
	if iface == null:
		return ""
	var root: Node = iface.get_edited_scene_root()
	if root != null:
		var path: String = str(root.scene_file_path)
		if not path.is_empty():
			return path
	if iface.has_method("get_open_scenes"):
		var scenes_any: Variant = iface.call("get_open_scenes")
		if scenes_any is PackedStringArray:
			var scenes: PackedStringArray = scenes_any as PackedStringArray
			if scenes.size() > 0:
				return scenes[0]
		elif scenes_any is Array:
			for s in scenes_any:
				var sp: String = str(s)
				if not sp.is_empty():
					return sp
	return ""


func _run_static_pack(paths: PackedStringArray) -> void:
	if _static_pack_helper == null:
		push_warning("Densetsu Suite: Static Pack helper unavailable.")
		return
	if _static_pack_helper.has_method("_pack_paths"):
		_static_pack_helper.call("_pack_paths", paths)
		_request_filesystem_refresh()
	else:
		push_warning("Densetsu Suite: Static Pack helper missing _pack_paths.")


func _request_filesystem_refresh() -> void:
	if _filesystem_refresh_pending:
		return
	_filesystem_refresh_pending = true
	set_process(true)


func _flush_filesystem_refresh() -> void:
	var iface: EditorInterface = get_editor_interface()
	if iface == null:
		_filesystem_refresh_pending = false
		return
	var fs: EditorFileSystem = iface.get_resource_filesystem()
	if fs == null:
		_filesystem_refresh_pending = false
		return
	if fs.has_method("is_scanning") and fs.is_scanning():
		return
	_filesystem_refresh_pending = false
	if fs.has_method("scan"):
		# Run from _process(), not call_deferred(), so editor preview/import code is not
		# executed while Godot is flushing deferred callbacks.
		fs.scan()


func _run_array_extract(paths: PackedStringArray, mode: int, output_mode: int) -> void:
	if _array_extract_helper == null:
		push_warning("Densetsu Suite: ArrayMesh Extract helper unavailable.")
		return
	if _array_extract_helper.has_method("_extract_paths"):
		_array_extract_helper.call("_extract_paths", paths, mode, output_mode)
	else:
		push_warning("Densetsu Suite: ArrayMesh Extract helper missing _extract_paths.")


func _run_texture_resize(paths: PackedStringArray, mode: int) -> void:
	if paths.is_empty():
		push_warning("Densetsu Suite: Select texture files or folders in the FileSystem dock first.")
		return
	_open_texture_utility_dialog(paths, {
		"recursive": true,
		"do_upscale": false,
		"do_pot": true,
		"do_generation": false,
		"pot_longest_side": 1024,
		"output_mode": mode,
	})


func _run_open_texture_utility(paths: PackedStringArray) -> void:
	if paths.is_empty():
		push_warning("Densetsu Suite: Select texture files or folders in the FileSystem dock first.")
		return
	_open_texture_utility_dialog(paths, {
		"recursive": true,
		"do_upscale": false,
		"do_pot": true,
		"do_generation": false,
		"pot_longest_side": 1024,
		"output_mode": 0,
	})


func _run_image_transform(paths: PackedStringArray, mode: int) -> void:
	if _image_transform_helper == null:
		_image_transform_helper = _instantiate_plugin(IMAGE_TRANSFORM_HELPER_SCRIPT)
	if _image_transform_helper == null:
		push_warning("Densetsu Suite: Image Transform helper unavailable.")
		return
	if not _image_transform_helper.has_method("transform_image_paths"):
		push_warning("Densetsu Suite: Image Transform helper missing transform_image_paths.")
		return
	var result: Dictionary = _image_transform_helper.call("transform_image_paths", paths, mode, get_editor_interface())
	var converted: int = int(result.get("converted", 0))
	var failed: int = int(result.get("failed", 0))
	var skipped: int = int(result.get("skipped", 0))
	print("Densetsu Suite: Image transform converted=%d failed=%d skipped=%d" % [converted, failed, skipped])


func _run_terrain3d_image_import_standards(paths: PackedStringArray, recursive: bool) -> void:
	if paths.is_empty():
		push_warning("Densetsu Suite: No files or folders selected for Terrain3D image import standards.")
		return
	if _terrain3d_image_import_helper == null:
		_terrain3d_image_import_helper = _instantiate_plugin(TERRAIN3D_IMAGE_IMPORT_HELPER_SCRIPT)
	if _terrain3d_image_import_helper == null:
		push_warning("Densetsu Suite: Terrain3D image import helper unavailable.")
		return
	if not _terrain3d_image_import_helper.has_method("apply_import_standards"):
		push_warning("Densetsu Suite: Terrain3D image import helper missing apply_import_standards.")
		return

	var result: Dictionary = _terrain3d_image_import_helper.call("apply_import_standards", paths, recursive, get_editor_interface(), false)
	var lines: PackedStringArray = _format_terrain3d_image_import_result(result)
	var patched: int = int(result.get("patched", 0))
	var unchanged: int = int(result.get("unchanged", 0))
	var failed_count: int = (result.get("failed", PackedStringArray()) as PackedStringArray).size()
	var missing_count: int = (result.get("missing_import", PackedStringArray()) as PackedStringArray).size()
	print("Densetsu Suite: Terrain3D image import patched=%d unchanged=%d missing_import=%d failed=%d" % [patched, unchanged, missing_count, failed_count])
	if patched > 0:
		_queue_terrain3d_image_reimport(result.get("reimport_paths", PackedStringArray()) as PackedStringArray)
	print("\n".join(lines))


func _queue_terrain3d_image_reimport(paths: PackedStringArray) -> void:
	if paths.is_empty():
		return
	var seen: Dictionary = {}
	for queued_path: String in _terrain3d_image_reimport_queue:
		seen[queued_path] = true
	for path: String in paths:
		if seen.has(path):
			continue
		seen[path] = true
		_terrain3d_image_reimport_queue.append(path)
	_terrain3d_image_reimport_requested = true
	set_process(true)


func _flush_terrain3d_image_reimport_queue() -> void:
	if _terrain3d_image_reimport_queue.is_empty():
		_terrain3d_image_reimport_requested = false
		return
	var paths: PackedStringArray = _terrain3d_image_reimport_queue
	_terrain3d_image_reimport_queue = PackedStringArray()
	_terrain3d_image_reimport_requested = false

	var iface: EditorInterface = get_editor_interface()
	if iface == null:
		return
	var fs: EditorFileSystem = iface.get_resource_filesystem()
	if fs == null:
		return
	if fs.has_method("reimport_files"):
		# Run from _process(), not call_deferred(), because Godot import uses a progress
		# dialog internally and rejects progress tasks while flushing deferred callbacks.
		fs.reimport_files(paths)
	elif fs.has_method("scan"):
		fs.scan()


func _format_terrain3d_image_import_result(result: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Terrain3D Image Import Standards")
	lines.append("Source: %s" % str(result.get("source", "")))
	lines.append("")
	lines.append("Applied settings:")
	lines.append("- compress/mode = 2 (VRAM Compressed)")
	lines.append("- compress/high_quality = true (BPTC_RGBA instead of DXT)")
	lines.append("- compress/normal_map = 0 (Disabled; Terrain3D reads normal/packed textures as texture data)")
	lines.append("- mipmaps/generate = true")
	lines.append("- mipmaps/limit = -1")
	lines.append("- detect_3d/compress_to = 1")
	lines.append("- no channel packing")
	lines.append("")
	lines.append("Scanned: %d" % int(result.get("scanned", 0)))
	lines.append("Supported image files: %d" % int(result.get("supported_images", 0)))
	lines.append("Patched + queued for reimport: %d" % int(result.get("patched", 0)))
	lines.append("Already compliant: %d" % int(result.get("unchanged", 0)))

	var missing_import: PackedStringArray = result.get("missing_import", PackedStringArray()) as PackedStringArray
	var failed: PackedStringArray = result.get("failed", PackedStringArray()) as PackedStringArray
	var direct_textures: PackedStringArray = result.get("direct_textures", PackedStringArray()) as PackedStringArray
	var exr_warnings: PackedStringArray = result.get("exr_warnings", PackedStringArray()) as PackedStringArray
	if not direct_textures.is_empty():
		lines.append("")
		lines.append("Skipped direct texture files (DDS has no Godot texture import settings):")
		_append_limited_paths(lines, direct_textures, 24)
	if not exr_warnings.is_empty():
		lines.append("")
		lines.append("Warnings: EXR/HDR terrain textures are not recommended unless intentional:")
		_append_limited_paths(lines, exr_warnings, 24)
	if not missing_import.is_empty():
		lines.append("")
		lines.append("Missing .import files; let Godot import these once, then run the tool again:")
		_append_limited_paths(lines, missing_import, 48)
	if not failed.is_empty():
		lines.append("")
		lines.append("Failed imports:")
		_append_limited_paths(lines, failed, 48)

	var size_groups: Dictionary = result.get("size_groups", {})
	if size_groups.size() > 1:
		lines.append("")
		lines.append("Size groups found. Terrain3D requires matching sizes inside each albedo array and inside each normal array:")
		for key in size_groups.keys():
			var group: PackedStringArray = size_groups[key] as PackedStringArray
			lines.append("- %s: %d file(s)" % [str(key), group.size()])
	return lines


func _append_limited_paths(lines: PackedStringArray, paths: PackedStringArray, limit: int) -> void:
	var count: int = min(paths.size(), limit)
	for i: int in range(count):
		lines.append("- %s" % paths[i])
	if paths.size() > limit:
		lines.append("- ... %d more" % (paths.size() - limit))


func _build_companion_generation_options(only_missing: bool, extra_options: Dictionary = {}) -> Dictionary:
	var options := {
		"only_generate_missing": only_missing,
		"invert_height": false,
		"preblur_radius": 0,
		"normal_strength": 4.0,
		"invert_green": true,
		"wrap_sampling": false,
		"ambient_radius": 6,
		"ambient_strength": 1.0,
		"specular_radius": 1,
		"specular_power": 1.35,
		"specular_strength": 1.0,
		"displacement_contrast": 1.0,
		"displacement_bias": 0.0,
		"max_source_dimension": 2048,
		"max_files_per_batch": 0,
	}
	for key_any: Variant in extra_options.keys():
		var key: String = str(key_any)
		options[key] = extra_options[key_any]
	return options


func _queue_companion_map_generation(paths: PackedStringArray, recursive: bool, options: Dictionary, only_missing: bool, title_suffix: String, mode_label: String) -> void:
	if paths.is_empty():
		push_warning("Densetsu Suite: No files or folders selected for companion map generation.")
		return
	if not _companion_map_generation_session.is_empty():
		push_warning("Densetsu Suite: Companion map generation is already running.")
		return
	var generator = TEXTURE_MAP_GENERATOR_SCRIPT.new()
	if generator == null:
		push_warning("Densetsu Suite: Companion map generator unavailable.")
		return
	if not generator.has_method("collect_generation_sources_for_paths") or not generator.has_method("generate_for_files_chunk"):
		push_warning("Densetsu Suite: Companion map generator missing chunked processing methods.")
		return
	var files: PackedStringArray = generator.collect_generation_sources_for_paths(paths, recursive)
	if files.is_empty():
		push_warning("Densetsu Suite: No supported source images found for companion map generation.")
		return
	_companion_map_generation_session = {
		"title_suffix": title_suffix,
		"generator": generator,
		"paths": paths,
		"files": files,
		"options": options,
		"only_missing": only_missing,
		"mode_label": mode_label,
		"recursive": recursive,
		"chunk_size": maxi(companion_map_generation_chunk_size, 1),
		"current_index": 0,
		"total_sources": files.size(),
		"processed_sources": 0,
		"processed_count": 0,
		"generated_files": PackedStringArray(),
		"skipped_files": PackedStringArray(),
		"errors": PackedStringArray(),
		"chunk_messages": PackedStringArray(),
		"started_at_msec": Time.get_ticks_msec(),
		"status": "running",
	}
	print("Densetsu Suite: Companion map generation queued total_sources=%d chunk_size=%d recursive=%s only_missing=%s" % [files.size(), int(_companion_map_generation_session.get("chunk_size", 1)), str(recursive), str(only_missing)])
	_refresh_companion_map_generation_log()
	set_process(true)


func _run_generate_texture_companion_maps(paths: PackedStringArray, only_missing: bool, recursive: bool) -> void:
	var mode_label := "Missing Only" if only_missing else "Generate All"
	var options: Dictionary = _build_companion_generation_options(only_missing)
	_queue_companion_map_generation(paths, recursive, options, only_missing, " - Companion Map Generation", mode_label)


func _run_generate_texture_companion_maps_variant(paths: PackedStringArray, recursive: bool, extra_options: Dictionary, title_suffix: String, mode_label: String, only_missing: bool = false) -> void:
	var options: Dictionary = _build_companion_generation_options(only_missing, extra_options)
	_queue_companion_map_generation(paths, recursive, options, only_missing, title_suffix, mode_label)


func _run_generate_single_companion_output(paths: PackedStringArray, output_key: String, label: String) -> void:
	var source_path: String = _resolve_first_companion_source_path(paths)
	if source_path.is_empty():
		push_warning("Densetsu Suite: No supported source image available for %s." % label)
		return
	var options := {
		"generate_normal": output_key == "normal",
		"generate_ambient": output_key == "ambient",
		"generate_specular": output_key == "specular",
		"generate_displacement": output_key == "displacement",
		"generate_orm": output_key == "orm",
	}
	_run_generate_texture_companion_maps_variant(PackedStringArray([source_path]), false, options, " - %s" % label, label, false)


func _run_generate_single_file_companion_maps(paths: PackedStringArray, only_missing: bool) -> void:
	var source_path: String = _resolve_first_companion_source_path(paths)
	if source_path.is_empty():
		push_warning("Densetsu Suite: No supported source image available for single-file companion map generation.")
		return
	var mode_label := "Missing Only (Single File)" if only_missing else "Generate All (Single File)"
	_run_generate_texture_companion_maps_variant(PackedStringArray([source_path]), false, {}, " - Companion Map Generation", mode_label, only_missing)


func _poll_companion_map_generation() -> void:
	if _companion_map_generation_session.is_empty():
		return
	var generator: Object = _companion_map_generation_session.get("generator", null)
	if generator == null:
		push_warning("Densetsu Suite: Companion map generator session lost its generator.")
		_companion_map_generation_session.clear()
		return
	var files: PackedStringArray = _companion_map_generation_session.get("files", PackedStringArray())
	var current_index := int(_companion_map_generation_session.get("current_index", 0))
	var chunk_size := int(_companion_map_generation_session.get("chunk_size", 1))
	var options: Dictionary = _companion_map_generation_session.get("options", {})
	var report: Dictionary = generator.generate_for_files_chunk(files, current_index, chunk_size, options)
	var next_index := int(report.get("next_index", current_index))
	var chunk_source_count := int(report.get("chunk_source_count", 0))
	_companion_map_generation_session["current_index"] = next_index
	_companion_map_generation_session["processed_sources"] = int(_companion_map_generation_session.get("processed_sources", 0)) + chunk_source_count
	_companion_map_generation_session["processed_count"] = int(_companion_map_generation_session.get("processed_count", 0)) + int(report.get("processed_count", 0))
	var generated_files: PackedStringArray = _companion_map_generation_session.get("generated_files", PackedStringArray())
	var chunk_generated_files: Array = report.get("generated_files", [])
	for generated_file: String in chunk_generated_files:
		generated_files.append(generated_file)
	_companion_map_generation_session["generated_files"] = generated_files
	var skipped_files: PackedStringArray = _companion_map_generation_session.get("skipped_files", PackedStringArray())
	var chunk_skipped_files: Array = report.get("skipped_files", [])
	for skipped: String in chunk_skipped_files:
		skipped_files.append(skipped)
	_companion_map_generation_session["skipped_files"] = skipped_files
	var errors: PackedStringArray = _companion_map_generation_session.get("errors", PackedStringArray())
	var chunk_errors: Array = report.get("errors", [])
	for error_text: String in chunk_errors:
		errors.append(error_text)
		push_warning("Densetsu Suite: %s" % error_text)
	_companion_map_generation_session["errors"] = errors
	var chunk_messages: PackedStringArray = _companion_map_generation_session.get("chunk_messages", PackedStringArray())
	var chunk_message := "Chunk %d-%d / %d: ok=%d generated=%d skipped=%d errors=%d" % [
		current_index + 1,
		next_index,
		files.size(),
		int(report.get("processed_count", 0)),
		chunk_generated_files.size(),
		chunk_skipped_files.size(),
		chunk_errors.size(),
	]
	chunk_messages.append(chunk_message)
	while chunk_messages.size() > 24:
		chunk_messages.remove_at(0)
	_companion_map_generation_session["chunk_messages"] = chunk_messages
	print("Densetsu Suite: %s" % chunk_message)
	var done := bool(report.get("done", false))
	if done:
		_companion_map_generation_session["status"] = "done"
		var total_generated := generated_files.size()
		var total_errors := errors.size()
		var total_skipped := skipped_files.size()
		print("Densetsu Suite: Companion map generation finished sources=%d processed_ok=%d generated=%d skipped=%d errors=%d" % [
			files.size(),
			int(_companion_map_generation_session.get("processed_count", 0)),
			total_generated,
			total_skipped,
			total_errors,
		])
		if total_generated == 0 and total_errors == 0:
			push_warning("Densetsu Suite: No companion maps were generated.")
		if total_generated > 0:
			_request_filesystem_refresh()
	_refresh_companion_map_generation_log()
	if done:
		_companion_map_generation_session.clear()


func _run_cleanup_orphan_companion_maps(paths: PackedStringArray, recursive: bool) -> void:
	if paths.is_empty():
		push_warning("Densetsu Suite: No files or folders selected for companion map cleanup.")
		return
	var generator = TEXTURE_MAP_GENERATOR_SCRIPT.new()
	var dry_report: Dictionary = generator.cleanup_orphan_companion_maps_for_paths(paths, recursive, false)
	var apply_report: Dictionary = generator.cleanup_orphan_companion_maps_for_paths(paths, recursive, true)

	var lines: PackedStringArray = PackedStringArray()
	lines.append("Orphan Companion Map Cleanup")
	lines.append("scanned_count=%d" % int(apply_report.get("scanned_count", 0)))
	lines.append("companion_candidate_count=%d" % int(apply_report.get("companion_candidate_count", 0)))
	lines.append("orphan_count=%d" % int(dry_report.get("orphan_count", 0)))
	var removed_files: PackedStringArray = apply_report.get("removed_files", PackedStringArray())
	var removed_import_sidecars: PackedStringArray = apply_report.get("removed_import_sidecars", PackedStringArray())
	lines.append("removed_files=%d" % removed_files.size())
	lines.append("removed_import_sidecars=%d" % removed_import_sidecars.size())

	var orphan_files: PackedStringArray = dry_report.get("orphan_files", PackedStringArray())
	if not orphan_files.is_empty():
		lines.append("")
		lines.append("[orphan_files]")
		_append_limited_paths(lines, orphan_files, 64)

	var failed_removals: PackedStringArray = apply_report.get("failed_removals", PackedStringArray())
	if not failed_removals.is_empty():
		lines.append("")
		lines.append("[failed_removals]")
		_append_limited_paths(lines, failed_removals, 64)

	_show_tool_log(" - Orphan Companion Cleanup", "\n".join(lines))
	if not removed_files.is_empty() or not removed_import_sidecars.is_empty():
		_request_filesystem_refresh()


func _run_cleanup_all_companion_maps(paths: PackedStringArray, recursive: bool) -> void:
	if paths.is_empty():
		push_warning("Densetsu Suite: No files or folders selected for companion map cleanup.")
		return
	var generator = TEXTURE_MAP_GENERATOR_SCRIPT.new()
	var dry_report: Dictionary = generator.cleanup_all_companion_maps_for_paths(paths, recursive, false)
	var apply_report: Dictionary = generator.cleanup_all_companion_maps_for_paths(paths, recursive, true)

	var lines: PackedStringArray = PackedStringArray()
	lines.append("All Companion Map Cleanup")
	lines.append("scanned_count=%d" % int(apply_report.get("scanned_count", 0)))
	lines.append("companion_candidate_count=%d" % int(dry_report.get("companion_candidate_count", 0)))
	var target_files: PackedStringArray = dry_report.get("target_files", PackedStringArray())
	var removed_files: PackedStringArray = apply_report.get("removed_files", PackedStringArray())
	var removed_import_sidecars: PackedStringArray = apply_report.get("removed_import_sidecars", PackedStringArray())
	lines.append("target_files=%d" % target_files.size())
	lines.append("removed_files=%d" % removed_files.size())
	lines.append("removed_import_sidecars=%d" % removed_import_sidecars.size())

	if not target_files.is_empty():
		lines.append("")
		lines.append("[target_files]")
		_append_limited_paths(lines, target_files, 64)

	var failed_removals: PackedStringArray = apply_report.get("failed_removals", PackedStringArray())
	if not failed_removals.is_empty():
		lines.append("")
		lines.append("[failed_removals]")
		_append_limited_paths(lines, failed_removals, 64)

	_show_tool_log(" - All Companion Cleanup", "\n".join(lines))
	if not removed_files.is_empty() or not removed_import_sidecars.is_empty():
		_request_filesystem_refresh()


func _run_pivot_reassign(paths: PackedStringArray, mode: int) -> void:
	if _pivot_reassign_helper == null:
		push_warning("Densetsu Suite: Pivot Reassign helper unavailable.")
		return
	if _pivot_reassign_helper.has_method("reassign_pivot_paths"):
		_pivot_reassign_helper.call("reassign_pivot_paths", paths, mode, get_editor_interface())
	else:
		push_warning("Densetsu Suite: Pivot Reassign helper missing reassign_pivot_paths.")


func _run_convert_mesh_res_to_obj(paths: PackedStringArray) -> void:
	if not _ensure_mesh_obj_helper():
		push_warning("Densetsu Suite: Mesh OBJ helper unavailable.")
		return
	if not _mesh_obj_helper.has_method("convert_mesh_resource_paths_to_obj"):
		push_warning("Densetsu Suite: Mesh OBJ helper missing convert_mesh_resource_paths_to_obj.")
		return
	var result: Dictionary = _mesh_obj_helper.call("convert_mesh_resource_paths_to_obj", paths, get_editor_interface())
	var converted: int = int(result.get("converted", 0))
	var failed: int = int(result.get("failed", 0))
	var skipped: int = int(result.get("skipped", 0))
	print("Densetsu Suite: Mesh TRES/RES -> OBJ converted=%d failed=%d skipped=%d" % [converted, failed, skipped])


func _run_subdivide_mesh_to_obj(paths: PackedStringArray) -> void:
	if _mesh_subdivide_helper == null:
		_mesh_subdivide_helper = _instantiate_plugin(MESH_SUBDIVIDE_HELPER_SCRIPT)
	if _mesh_subdivide_helper == null:
		push_warning("Densetsu Suite: Mesh Subdivide helper unavailable.")
		return
	if not _mesh_subdivide_helper.has_method("subdivide_mesh_paths_to_obj"):
		push_warning("Densetsu Suite: Mesh Subdivide helper missing subdivide_mesh_paths_to_obj.")
		return
	var result: Dictionary = _mesh_subdivide_helper.call("subdivide_mesh_paths_to_obj", paths, get_editor_interface())
	var converted: int = int(result.get("converted", 0))
	var failed: int = int(result.get("failed", 0))
	var skipped: int = int(result.get("skipped", 0))
	print("Densetsu Suite: Mesh Subdivide -> OBJ converted=%d failed=%d skipped=%d" % [converted, failed, skipped])


func _run_scale_mesh_files_overwrite(paths: PackedStringArray, factor: float, title: String) -> void:
	if paths.is_empty():
		push_warning("Densetsu Suite: Select one or more mesh files first.")
		return
	if not _ensure_mesh_obj_helper():
		push_warning("Densetsu Suite: Mesh OBJ helper unavailable.")
		return
	if not _mesh_obj_helper.has_method("scale_mesh_files_overwrite"):
		push_warning("Densetsu Suite: Mesh OBJ helper missing scale_mesh_files_overwrite.")
		return
	var result: Dictionary = _mesh_obj_helper.call("scale_mesh_files_overwrite", paths, factor, get_editor_interface())
	var scaled: int = int(result.get("scaled", 0))
	var failed: int = int(result.get("failed", 0))
	var skipped: int = int(result.get("skipped", 0))
	print("Densetsu Suite: %s scaled=%d failed=%d skipped=%d" % [title, scaled, failed, skipped])
	var lines := PackedStringArray()
	lines.append(title)
	lines.append("Scale Factor: %s" % str(factor))
	lines.append("Scaled: %d" % scaled)
	lines.append("Failed: %d" % failed)
	lines.append("Skipped: %d" % skipped)
	var updated_paths_any: Variant = result.get("paths", PackedStringArray())
	if updated_paths_any is PackedStringArray:
		var updated_paths: PackedStringArray = updated_paths_any
		if not updated_paths.is_empty():
			lines.append("")
			lines.append("Updated Paths")
			for path in updated_paths:
				lines.append(path)
	var errors_any: Variant = result.get("errors", PackedStringArray())
	if errors_any is PackedStringArray:
		var errors: PackedStringArray = errors_any
		if not errors.is_empty():
			lines.append("")
			lines.append("Errors")
			for error_line in errors:
				lines.append(error_line)
	_show_tool_log(" - %s" % title, "\n".join(lines))
	_request_filesystem_refresh()


func _run_flip_mesh_files_overwrite(paths: PackedStringArray, axis_scale: Vector3, title: String) -> void:
	if paths.is_empty():
		push_warning("Densetsu Suite: Select one or more mesh files first.")
		return
	if not _ensure_mesh_obj_helper():
		push_warning("Densetsu Suite: Mesh OBJ helper unavailable.")
		return
	if not _mesh_obj_helper.has_method("flip_mesh_files_overwrite"):
		push_warning("Densetsu Suite: Mesh OBJ helper missing flip_mesh_files_overwrite.")
		return
	var result: Dictionary = _mesh_obj_helper.call("flip_mesh_files_overwrite", paths, axis_scale, get_editor_interface())
	var flipped: int = int(result.get("flipped", 0))
	var failed: int = int(result.get("failed", 0))
	var skipped: int = int(result.get("skipped", 0))
	print("Densetsu Suite: %s flipped=%d failed=%d skipped=%d" % [title, flipped, failed, skipped])
	var lines := PackedStringArray()
	lines.append(title)
	lines.append("Axis Scale: %s" % str(axis_scale))
	lines.append("Flipped: %d" % flipped)
	lines.append("Failed: %d" % failed)
	lines.append("Skipped: %d" % skipped)
	var updated_paths_any: Variant = result.get("paths", PackedStringArray())
	if updated_paths_any is PackedStringArray:
		var updated_paths: PackedStringArray = updated_paths_any
		if not updated_paths.is_empty():
			lines.append("")
			lines.append("Updated Paths")
			for path in updated_paths:
				lines.append(path)
	var errors_any: Variant = result.get("errors", PackedStringArray())
	if errors_any is PackedStringArray:
		var errors: PackedStringArray = errors_any
		if not errors.is_empty():
			lines.append("")
			lines.append("Errors")
			for error_line in errors:
				lines.append(error_line)
	_show_tool_log(" - %s" % title, "\n".join(lines))
	_request_filesystem_refresh()


func _run_rotate_mesh_files_overwrite(paths: PackedStringArray, basis: Basis, title: String) -> void:
	if paths.is_empty():
		push_warning("Densetsu Suite: Select one or more mesh files first.")
		return
	if not _ensure_mesh_obj_helper():
		push_warning("Densetsu Suite: Mesh OBJ helper unavailable.")
		return
	if not _mesh_obj_helper.has_method("rotate_mesh_files_overwrite"):
		push_warning("Densetsu Suite: Mesh OBJ helper missing rotate_mesh_files_overwrite.")
		return
	var result: Dictionary = _mesh_obj_helper.call("rotate_mesh_files_overwrite", paths, basis, get_editor_interface())
	var rotated: int = int(result.get("rotated", 0))
	var failed: int = int(result.get("failed", 0))
	var skipped: int = int(result.get("skipped", 0))
	print("Densetsu Suite: %s rotated=%d failed=%d skipped=%d" % [title, rotated, failed, skipped])
	var lines := PackedStringArray()
	lines.append(title)
	lines.append("Basis: %s" % str(basis))
	lines.append("Rotated: %d" % rotated)
	lines.append("Failed: %d" % failed)
	lines.append("Skipped: %d" % skipped)
	var updated_paths_any: Variant = result.get("paths", PackedStringArray())
	if updated_paths_any is PackedStringArray:
		var updated_paths: PackedStringArray = updated_paths_any
		if not updated_paths.is_empty():
			lines.append("")
			lines.append("Updated Paths")
			for path in updated_paths:
				lines.append(path)
	var errors_any: Variant = result.get("errors", PackedStringArray())
	if errors_any is PackedStringArray:
		var errors: PackedStringArray = errors_any
		if not errors.is_empty():
			lines.append("")
			lines.append("Errors")
			for error_line in errors:
				lines.append(error_line)
	_show_tool_log(" - %s" % title, "\n".join(lines))
	_request_filesystem_refresh()


func _run_slice_mesh_files(paths: PackedStringArray, slice_counts: Vector3i, title: String) -> void:
	_run_slice_mesh_files_with_options(paths, slice_counts, {}, title)


func _run_slice_mesh_files_with_options(paths: PackedStringArray, slice_counts: Vector3i, output_options: Dictionary, title: String) -> void:
	if paths.is_empty():
		push_warning("Densetsu Suite: Select one or more mesh files first.")
		return
	if _mesh_slice_helper == null:
		_mesh_slice_helper = _instantiate_plugin(MESH_SLICE_HELPER_SCRIPT)
	if _mesh_slice_helper == null:
		push_warning("Densetsu Suite: Mesh Slice helper unavailable.")
		return
	if not _mesh_slice_helper.has_method("slice_mesh_paths_with_options"):
		push_warning("Densetsu Suite: Mesh Slice helper missing slice_mesh_paths_with_options.")
		return
	var result: Dictionary = _mesh_slice_helper.call("slice_mesh_paths_with_options", paths, slice_counts, output_options, get_editor_interface())
	var sliced_files: int = int(result.get("sliced_files", 0))
	var failed: int = int(result.get("failed", 0))
	var skipped: int = int(result.get("skipped", 0))
	var total_saved_slices: int = int(result.get("total_saved_slices", 0))
	print("Densetsu Suite: %s sliced_files=%d total_saved_slices=%d failed=%d skipped=%d" % [title, sliced_files, total_saved_slices, failed, skipped])
	var lines := PackedStringArray()
	lines.append(title)
	lines.append("Slice Counts: X=%d Y=%d Z=%d" % [slice_counts.x, slice_counts.y, slice_counts.z])
	lines.append("Sliced Files: %d" % sliced_files)
	lines.append("Saved Slice Copies: %d" % total_saved_slices)
	lines.append("Failed: %d" % failed)
	lines.append("Skipped: %d" % skipped)
	var messages_any: Variant = result.get("messages", PackedStringArray())
	if messages_any is PackedStringArray:
		var messages: PackedStringArray = messages_any
		if not messages.is_empty():
			lines.append("")
			lines.append("Per-file Results")
			for message in messages:
				lines.append(message)
	_show_tool_log(" - %s" % title, "\n".join(lines))
	_request_filesystem_refresh()


func _slice_quick_template_options(batch_name: String) -> Dictionary:
	return {"preferred_batch_name": batch_name}


func _run_flip_model_normals(paths: PackedStringArray) -> void:
	if _mesh_flip_normals_helper == null:
		_mesh_flip_normals_helper = _instantiate_plugin(MESH_FLIP_NORMALS_HELPER_SCRIPT)
	if _mesh_flip_normals_helper == null:
		push_warning("Densetsu Suite: Mesh Flip Normals helper unavailable.")
		return
	if not _mesh_flip_normals_helper.has_method("flip_normals_for_selected_models"):
		push_warning("Densetsu Suite: Mesh Flip Normals helper missing flip_normals_for_selected_models.")
		return
	var result: Dictionary = _mesh_flip_normals_helper.call("flip_normals_for_selected_models", paths, get_editor_interface())
	var written: int = int(result.get("written_count", 0))
	var failed: int = int(result.get("failed_count", 0))
	var skipped: int = int(result.get("skipped_count", 0))
	var details: PackedStringArray = PackedStringArray()
	var details_any: Variant = result.get("details", PackedStringArray())
	if details_any is PackedStringArray:
		details = details_any
	elif details_any is Array:
		for detail_any: Variant in details_any:
			details.append(str(detail_any))
	print("Densetsu Suite: Flip Model Normals written=%d failed=%d skipped=%d" % [written, failed, skipped])
	if not details.is_empty():
		_show_tool_log(" - Flip Model Normals", "\n".join(details))
	_request_filesystem_refresh()


func _run_convert_selected_mesh_to_csg() -> void:
	if _mesh_to_csg_helper == null:
		_mesh_to_csg_helper = _instantiate_plugin(MESH_TO_CSG_HELPER_SCRIPT)
	if _mesh_to_csg_helper == null:
		push_warning("Densetsu Suite: Mesh to CSG helper unavailable.")
		return
	if not _mesh_to_csg_helper.has_method("convert_selected_mesh_instances"):
		push_warning("Densetsu Suite: Mesh to CSG helper missing convert_selected_mesh_instances.")
		return
	var result: Dictionary = _mesh_to_csg_helper.call("convert_selected_mesh_instances", get_editor_interface(), get_undo_redo())
	if not bool(result.get("ok", false)):
		push_warning("Densetsu Suite: " + str(result.get("error", "MeshInstance3D to CSGMesh3D conversion failed.")))
		return
	var converted: int = int(result.get("converted", 0))
	var skipped: int = int(result.get("skipped", 0))
	print("Densetsu Suite: MeshInstance3D -> CSGMesh3D converted=%d skipped=%d" % [converted, skipped])


func _run_pack_terrain_prefabs(category_path: String) -> void:
	if _terrain_prefab_pack_helper == null:
		_terrain_prefab_pack_helper = _instantiate_plugin(TERRAIN_PREFAB_PACK_HELPER_SCRIPT)
	if _terrain_prefab_pack_helper == null:
		push_warning("Densetsu Suite: Terrain Prefab pack helper unavailable.")
		return
	if not _terrain_prefab_pack_helper.has_method("pack_selected_nodes"):
		push_warning("Densetsu Suite: Terrain Prefab pack helper missing pack_selected_nodes.")
		return
	var result: Dictionary = _terrain_prefab_pack_helper.call(
		"pack_selected_nodes",
		get_editor_interface(),
		get_undo_redo(),
		category_path
	)
	if not bool(result.get("ok", false)):
		push_warning("Densetsu Suite: " + str(result.get("error", "Terrain prefab packing failed.")))
		var failures_any: Variant = result.get("failures", PackedStringArray())
		if failures_any is PackedStringArray:
			for failure in failures_any:
				push_warning("Densetsu Suite: " + str(failure))
		return
	var packed: int = int(result.get("packed", 0))
	var failed: int = int(result.get("failed", 0))
	print("Densetsu Suite: Terrain prefab pack category=%s packed=%d failed=%d" % [category_path, packed, failed])
	var failures_any: Variant = result.get("failures", PackedStringArray())
	if failures_any is PackedStringArray:
		for failure in failures_any:
			push_warning("Densetsu Suite: " + str(failure))
	_request_filesystem_refresh()


func _run_chunk_selected_scene_mesh() -> void:
	if _mesh_chunk_helper == null:
		_mesh_chunk_helper = _instantiate_plugin(MESH_CHUNK_HELPER_SCRIPT)
	if _mesh_chunk_helper == null:
		push_warning("Densetsu Suite: Mesh Chunk helper unavailable.")
		return
	_open_mesh_chunk_dialog()


func _run_heightmap_from_selected_scene_mesh() -> void:
	if _mesh_heightmap_helper == null:
		_mesh_heightmap_helper = _instantiate_plugin(MESH_HEIGHTMAP_HELPER_SCRIPT)
	if _mesh_heightmap_helper == null:
		push_warning("Densetsu Suite: Mesh Heightmap helper unavailable.")
		return
	_open_mesh_heightmap_dialog()


func _run_enable_anim_import_persistence(paths: PackedStringArray) -> void:
	if not _ensure_fbx_anim_persist_helper():
		push_warning("Densetsu Suite: Animation persist helper unavailable.")
		return
	if not _fbx_anim_persist_helper.has_method("configure_persistent_animation_import_paths"):
		push_warning("Densetsu Suite: Animation persist helper missing configure_persistent_animation_import_paths.")
		return
	var result: Dictionary = _fbx_anim_persist_helper.call("configure_persistent_animation_import_paths", paths, get_editor_interface())
	var scanned: int = int(result.get("scanned", 0))
	var updated: int = int(result.get("updated", 0))
	var unchanged: int = int(result.get("unchanged", 0))
	var failed: int = int(result.get("failed", 0))
	print("Densetsu Suite: Animation import persistence scanned=%d updated=%d unchanged=%d failed=%d" % [scanned, updated, unchanged, failed])
	if failed > 0:
		var failures_any: Variant = result.get("failures", PackedStringArray())
		if failures_any is PackedStringArray:
			var failures: PackedStringArray = failures_any as PackedStringArray
			var preview_count: int = min(8, failures.size())
			for i in preview_count:
				push_warning("Densetsu Suite: " + failures[i])


func _run_prune_occluded_mesh_instances() -> void:
	if _occlusion_prune_helper == null:
		_occlusion_prune_helper = _instantiate_plugin(OCCLUSION_PRUNE_HELPER_SCRIPT)
	if _occlusion_prune_helper == null:
		push_warning("Densetsu Suite: Occlusion prune helper unavailable.")
		return
	if not _occlusion_prune_helper.has_method("prune_occluded_mesh_instances"):
		push_warning("Densetsu Suite: Occlusion prune helper missing prune_occluded_mesh_instances.")
		return
	var result: Dictionary = _occlusion_prune_helper.call(
		"prune_occluded_mesh_instances",
		get_editor_interface(),
		prune_occluded_threshold_percent,
		prune_occluded_dry_run,
		prune_occluded_use_selection_scope
	)
	if not bool(result.get("ok", false)):
		push_warning("Densetsu Suite: " + str(result.get("error", "Occlusion prune failed.")))
		return
	var scope_path: String = str(result.get("scope_path", ""))
	var scanned: int = int(result.get("scanned", 0))
	var removed: int = int(result.get("removed", 0))
	var retained: int = int(result.get("retained", 0))
	print("Densetsu Suite: Occlusion prune scope=%s scanned=%d removed=%d retained=%d" % [scope_path, scanned, removed, retained])


func _run_select_same_mesh_nodes() -> void:
	if _select_same_mesh_helper == null:
		_select_same_mesh_helper = _instantiate_plugin(SELECT_SAME_MESH_HELPER_SCRIPT)
	if _select_same_mesh_helper == null:
		push_warning("Densetsu Suite: Select Same Mesh helper unavailable.")
		return
	if not _select_same_mesh_helper.has_method("select_same_mesh_nodes"):
		push_warning("Densetsu Suite: Select Same Mesh helper missing select_same_mesh_nodes.")
		return
	var result: Dictionary = _select_same_mesh_helper.call("select_same_mesh_nodes", get_editor_interface())
	if not bool(result.get("ok", false)):
		push_warning("Densetsu Suite: " + str(result.get("error", "Select same mesh failed.")))
		return
	var selected: int = int(result.get("selected", 0))
	var skipped: int = int(result.get("skipped", 0))
	print("Densetsu Suite: Select same mesh selected=%d skipped=%d" % [selected, skipped])


func _run_select_intersecting_mesh_nodes() -> void:
	if _select_intersecting_mesh_helper == null:
		_select_intersecting_mesh_helper = _instantiate_plugin(SELECT_INTERSECTING_MESH_HELPER_SCRIPT)
	if _select_intersecting_mesh_helper == null:
		push_warning("Densetsu Suite: Select Intersecting Mesh helper unavailable.")
		return
	if not _select_intersecting_mesh_helper.has_method("select_intersecting_mesh_nodes"):
		push_warning("Densetsu Suite: Select Intersecting Mesh helper missing select_intersecting_mesh_nodes.")
		return
	var result: Dictionary = _select_intersecting_mesh_helper.call("select_intersecting_mesh_nodes", get_editor_interface())
	if not bool(result.get("ok", false)):
		push_warning("Densetsu Suite: " + str(result.get("error", "Select intersecting mesh failed.")))
		return
	var selected: int = int(result.get("selected", 0))
	var skipped: int = int(result.get("skipped", 0))
	print("Densetsu Suite: Select intersecting mesh selected=%d skipped=%d" % [selected, skipped])


func _run_editor_script(script_path: String, action_name: String) -> bool:
	var script_res: Script = load(script_path)
	if script_res == null:
		push_warning("Densetsu Suite: Missing script for " + action_name + ": " + script_path)
		return false
	if script_res.has_method("can_instantiate") and not script_res.can_instantiate():
		push_warning("Densetsu Suite: Script is not instantiable for " + action_name + ": " + script_path)
		return false
	var instance: Object = script_res.new()
	if instance == null:
		push_warning("Densetsu Suite: Failed to create script instance for " + action_name + ".")
		return false
	if not instance.has_method("_run"):
		push_warning("Densetsu Suite: Script has no _run() for " + action_name + ".")
		return false
	print("Densetsu Suite: Running " + action_name + "...")
	instance.call("_run")
	print("Densetsu Suite: Completed " + action_name + ".")
	return true


func _run_rebuild_animation_library() -> void:
	var ok: bool = _run_editor_script(DISABLED_ANIMATION_LIBRARY_REBUILD_SCRIPT, "animation library rebuild")
	if not ok:
		return
	var report_path: String = "res://artifacts/reports/animation_library_rebuild_report.txt"
	if FileAccess.file_exists(report_path):
		print("Densetsu Suite: Report written: " + report_path)


func _run_replace_mesh_refs_with_obj(paths: PackedStringArray) -> void:
	if not _ensure_mesh_obj_helper():
		push_warning("Densetsu Suite: Mesh OBJ helper unavailable.")
		return
	if not _mesh_obj_helper.has_method("replace_scene_mesh_references_with_obj"):
		push_warning("Densetsu Suite: Mesh OBJ helper missing replace_scene_mesh_references_with_obj.")
		return
	var result: Dictionary = _mesh_obj_helper.call("replace_scene_mesh_references_with_obj", paths, get_editor_interface())
	var updated_scenes: int = int(result.get("updated_scenes", 0))
	var replacements: int = int(result.get("replacements", 0))
	var failed: int = int(result.get("failed", 0))
	if not bool(result.get("ok", false)):
		var err_text: String = str(result.get("error", "No matching scene references updated."))
		push_warning("Densetsu Suite: " + err_text)
	print("Densetsu Suite: Scene mesh refs replaced scenes=%d refs=%d failed=%d" % [updated_scenes, replacements, failed])


func _run_replace_mesh_refs_with_obj_project(
	dry_run: bool = true,
	same_folder_only: bool = true,
	allow_basename_fallback: bool = false,
	scope_root: String = "res://",
	obj_scope_root: String = "res://"
) -> void:
	if not _ensure_mesh_obj_helper():
		push_warning("Densetsu Suite: Mesh OBJ helper unavailable.")
		return
	if not _mesh_obj_helper.has_method("replace_project_mesh_references_with_obj_with_options"):
		if not _mesh_obj_helper.has_method("replace_project_mesh_references_with_obj_auto"):
			push_warning("Densetsu Suite: Mesh OBJ helper missing project replacement methods.")
			return
		var legacy_result: Dictionary = _mesh_obj_helper.call("replace_project_mesh_references_with_obj_auto", get_editor_interface())
		_show_mesh_ref_replace_report(legacy_result)
		return
	var result: Dictionary = _mesh_obj_helper.call(
		"replace_project_mesh_references_with_obj_with_options",
		get_editor_interface(),
		dry_run,
		same_folder_only,
		allow_basename_fallback,
		scope_root,
		obj_scope_root
	)
	var scanned: int = int(result.get("scanned", 0))
	var updated_files: int = int(result.get("updated_files", 0))
	var replacements: int = int(result.get("replacements", 0))
	var failed: int = int(result.get("failed", 0))
	var obj_total: int = int(result.get("obj_total", 0))
	var obj_used: int = int(result.get("obj_used", 0))
	var obj_dupes: int = int(result.get("obj_duplicate_basenames", 0))
	var missing: int = int(result.get("conflicts_missing_obj", 0))
	var ambiguous: int = int(result.get("conflicts_ambiguous_fallback", 0))
	if not bool(result.get("ok", false)):
		var err_text: String = str(result.get("error", "No project references updated."))
		push_warning("Densetsu Suite: " + err_text)
	print(
		"Densetsu Suite: Project OBJ pass scope=%s obj_scope=%s dry_run=%s scanned=%d updated_files=%d refs=%d failed=%d obj_total=%d obj_used=%d dupes=%d missing=%d ambiguous=%d"
		% [
			str(result.get("scope_root", "res://")),
			str(result.get("obj_scope_root", "res://")),
			str(result.get("dry_run", dry_run)),
			scanned,
			updated_files,
			replacements,
			failed,
			obj_total,
			obj_used,
			obj_dupes,
			missing,
			ambiguous
		]
	)
	_show_mesh_ref_replace_report(result)


func _ensure_mesh_obj_helper() -> bool:
	if _mesh_obj_helper != null:
		return true
	_mesh_obj_helper = _instantiate_plugin(MESH_OBJ_HELPER_SCRIPT)
	return _mesh_obj_helper != null


func _ensure_fbx_anim_persist_helper() -> bool:
	if _fbx_anim_persist_helper != null:
		return true
	_fbx_anim_persist_helper = _instantiate_plugin(FBX_ANIM_PERSIST_HELPER_SCRIPT)
	return _fbx_anim_persist_helper != null


func _run_force_thumbnail_refresh() -> void:
	var removed: int = 0
	removed += _clear_project_editor_cache()
	removed += _clear_user_thumbnail_cache()

	var iface: EditorInterface = get_editor_interface()
	_request_filesystem_refresh()
	print("Densetsu Suite: forced thumbnail refresh, removed cache files=", removed)


func _run_force_thumbnail_refresh_selected(paths: PackedStringArray) -> void:
	var files: PackedStringArray = _expand_selected_resource_paths(paths)
	if files.is_empty():
		push_warning("Densetsu Suite: No files selected for thumbnail refresh.")
		return
	var selected_names: PackedStringArray = PackedStringArray()
	var seen: Dictionary = {}
	for p in files:
		if p.ends_with(".import") or p.ends_with(".uid"):
			continue
		var n: String = p.get_file()
		if n.is_empty():
			continue
		if seen.has(n):
			continue
		seen[n] = true
		selected_names.append(n)

	if selected_names.is_empty():
		push_warning("Densetsu Suite: Selected paths did not resolve to refreshable files.")
		return

	var removed: int = _clear_project_editor_cache_for_files(selected_names)
	var iface: EditorInterface = get_editor_interface()
	var fs: EditorFileSystem = null
	if iface != null:
		fs = iface.get_resource_filesystem()
	if fs != null:
		for p in files:
			fs.update_file(p)
	print("Densetsu Suite: selective thumbnail refresh files=%d removed_cache=%d" % [files.size(), removed])


func _run_force_scene_material_filtering_current_scene(dry_run: bool) -> void:
	if not FileAccess.file_exists(FORCE_SCENE_MATERIAL_FILTER_SCRIPT):
		push_warning("Densetsu Suite: Force scene material filtering script not found: " + FORCE_SCENE_MATERIAL_FILTER_SCRIPT)
		return
	var scene_path: String = _get_current_edited_scene_path()
	if scene_path.is_empty():
		push_warning("Densetsu Suite: Current scene must be saved before running material filtering.")
		return
	var godot_exe: String = _resolve_godot_cli_executable(OS.get_executable_path())
	if godot_exe.is_empty():
		push_warning("Densetsu Suite: Could not resolve Godot executable path.")
		return
	var project_root_abs: String = ProjectSettings.globalize_path("res://")
	var report_path: String = "res://temp/force_scene_material_filtering_%s.txt" % scene_path.get_file().get_basename()
	var args: PackedStringArray = PackedStringArray([
		"--headless",
		"--path", project_root_abs,
		"-s", FORCE_SCENE_MATERIAL_FILTER_SCRIPT,
		"--",
		"--scene=%s" % scene_path,
		"--mode=linear_mipmap_aniso",
		"--report=%s" % report_path,
	])
	if dry_run:
		args.append("--dry-run")
	var output: Array = []
	var mode_label: String = "dry-run" if dry_run else "apply"
	print("Densetsu Suite: Running scene material filtering (%s) on %s..." % [mode_label, scene_path])
	var code: int = OS.execute(godot_exe, args, output, true)
	if not output.is_empty():
		for chunk in output:
			print(str(chunk))
	if code != 0:
		push_error("Densetsu Suite: scene material filtering failed (exit %d)." % code)
		return
	print("Densetsu Suite: scene material filtering completed (%s). Report: %s" % [mode_label, report_path])


func _run_cleanup_orphan_import_sidecars_project() -> void:
	if _import_sidecar_cleanup_helper == null:
		_import_sidecar_cleanup_helper = _instantiate_plugin(IMPORT_SIDECAR_CLEANUP_HELPER_SCRIPT)
	if _import_sidecar_cleanup_helper == null:
		push_warning("Densetsu Suite: Import sidecar cleanup helper unavailable.")
		return

	var dry_report: Dictionary = _import_sidecar_cleanup_helper.call("cleanup_orphan_import_sidecars", "res://", false)
	if not bool(dry_report.get("ok", false)):
		push_warning("Densetsu Suite: Failed to scan orphan import sidecars.")
		return
	var apply_report: Dictionary = _import_sidecar_cleanup_helper.call("cleanup_orphan_import_sidecars", "res://", true)

	var lines: PackedStringArray = PackedStringArray()
	lines.append("Orphan Import Sidecar Cleanup")
	lines.append("scanned_count=%d" % int(apply_report.get("scanned_count", 0)))
	lines.append("orphan_count=%d" % int(dry_report.get("orphan_count", 0)))
	lines.append("removed_sidecars=%d" % (apply_report.get("removed_sidecars", PackedStringArray()) as PackedStringArray).size())
	lines.append("removed_cache_files=%d" % (apply_report.get("removed_cache_files", PackedStringArray()) as PackedStringArray).size())

	var failed: PackedStringArray = apply_report.get("failed_removals", PackedStringArray())
	if not failed.is_empty():
		lines.append("")
		lines.append("[failed_removals]")
		for path_text: String in failed:
			lines.append(path_text)

	_show_tool_log(" - Orphan Import Cleanup", "\n".join(lines))
	_request_filesystem_refresh()


func _run_relink_missing_assets_active_scene(dry_run: bool) -> void:
	if _missing_asset_relink_helper == null:
		_missing_asset_relink_helper = _instantiate_plugin(MISSING_ASSET_RELINK_HELPER_SCRIPT)
	if _missing_asset_relink_helper == null:
		push_warning("Densetsu Suite: Missing asset relink helper unavailable.")
		return

	var editor_iface: EditorInterface = get_editor_interface()
	if editor_iface == null:
		push_warning("Densetsu Suite: Editor interface unavailable.")
		return

	var result: Dictionary = _missing_asset_relink_helper.call("repair_active_scene_or_selection", editor_iface, dry_run)
	var error_text := str(result.get("error", "")).strip_edges()
	if not error_text.is_empty():
		push_warning("Densetsu Suite: " + error_text)
		return

	var lines: PackedStringArray = PackedStringArray()
	lines.append("Missing Asset Relink")
	lines.append("dry_run=%s" % str(bool(result.get("dry_run", dry_run))))

	var target_scene_paths: PackedStringArray = result.get("scene_paths", PackedStringArray())
	lines.append("target_scene_count=%d" % target_scene_paths.size())
	for path_text: String in target_scene_paths:
		lines.append("target=%s" % path_text)

	var modified_files: PackedStringArray = result.get("modified_files", PackedStringArray())
	lines.append("modified_files=%d" % modified_files.size())
	lines.append("rewrite_count=%d" % int(result.get("rewrite_count", 0)))

	var rewrites: Array = result.get("rewrites", [])
	if not rewrites.is_empty():
		lines.append("")
		lines.append("[rewrites]")
		for item_any: Variant in rewrites:
			var item: Dictionary = item_any as Dictionary
			lines.append("%s :: %s -> %s" % [
				str(item.get("file", "")),
				str(item.get("from", "")),
				str(item.get("to", "")),
			])

	var ambiguous: Array = result.get("ambiguous", [])
	if not ambiguous.is_empty():
		lines.append("")
		lines.append("[ambiguous]")
		for item_any: Variant in ambiguous:
			var item: Dictionary = item_any as Dictionary
			lines.append("%s :: %s" % [str(item.get("file", "")), str(item.get("missing_path", ""))])
			var candidates: PackedStringArray = item.get("candidates", PackedStringArray())
			for candidate: String in candidates:
				lines.append("  - %s" % candidate)

	var unresolved: Array = result.get("unresolved", [])
	if not unresolved.is_empty():
		lines.append("")
		lines.append("[unresolved]")
		for item_any: Variant in unresolved:
			var item: Dictionary = item_any as Dictionary
			lines.append("%s :: %s :: %s" % [
				str(item.get("file", "")),
				str(item.get("missing_path", "")),
				str(item.get("reason", "")),
			])

	var parse_failures: PackedStringArray = result.get("parse_failures", PackedStringArray())
	if not parse_failures.is_empty():
		lines.append("")
		lines.append("[parse_failures]")
		for path_text: String in parse_failures:
			lines.append(path_text)

	_show_tool_log(" - Missing Asset Relink", "\n".join(lines))
	if not dry_run:
		_request_filesystem_refresh()


func _run_map_optimization(mode: String) -> void:
	if not FileAccess.file_exists(DISABLED_OPTIMIZATION_PIPELINE_SCRIPT):
		push_warning("Densetsu Suite: Internal optimization script not found: " + DISABLED_OPTIMIZATION_PIPELINE_SCRIPT)
		return
	var scene_path: String = _get_current_edited_scene_path()
	if scene_path.is_empty():
		push_warning("Densetsu Suite: Current scene must be saved before running map optimization.")
		return
	var godot_exe: String = _resolve_godot_cli_executable(OS.get_executable_path())
	if godot_exe.is_empty():
		push_warning("Densetsu Suite: Could not resolve Godot executable path.")
		return

	var report_dir: String = map_opt_report_dir.strip_edges()
	if report_dir.is_empty():
		report_dir = "res://artifacts/optimization"
	var report_path: String = report_dir.path_join("map_optimization_%s_%s.json" % [scene_path.get_file().get_basename(), mode])

	var project_root_abs: String = ProjectSettings.globalize_path("res://")
	var args: PackedStringArray = PackedStringArray([
		"--headless",
		"--path", project_root_abs,
		"-s", DISABLED_OPTIMIZATION_PIPELINE_SCRIPT,
		"--",
		"--mode=%s" % mode,
		"--scene=%s" % scene_path,
		"--report=%s" % report_path,
		"--uv-template-format=%s" % map_opt_uv_template_format.strip_edges(),
		"--uv-template-resolution=%d" % map_opt_uv_template_resolution,
	])

	if map_opt_uv_template_per_object:
		args.append("--uv-template-per-object")
	else:
		args.append("--uv-template-per-asset")

	if map_opt_uv_template_include_lods:
		args.append("--uv-template-include-lods")
	else:
		args.append("--uv-template-exclude-lods")

	var uv_dest: String = map_opt_uv_template_destination.strip_edges()
	if not uv_dest.is_empty():
		args.append("--uv-template-destination=%s" % uv_dest)

	var export_uv: bool = map_opt_export_uv_templates_editing if mode == "editing" else map_opt_export_uv_templates_runtime
	if export_uv:
		args.append("--export-uv-templates")
	else:
		args.append("--no-export-uv-templates")

	var staging_dir: String = map_opt_staging_dir.strip_edges()
	if not staging_dir.is_empty():
		args.append("--staging-dir=%s" % staging_dir)

	if not map_opt_blender_exe.strip_edges().is_empty():
		args.append("--blender=%s" % map_opt_blender_exe.strip_edges())
	if not map_opt_blender_script.strip_edges().is_empty():
		args.append("--blender-script=%s" % map_opt_blender_script.strip_edges())

	var output: Array = []
	print("Densetsu Suite: Running map optimization (%s) for %s..." % [mode, scene_path])
	var code: int = OS.execute(godot_exe, args, output, true)
	if not output.is_empty():
		for chunk in output:
			print(str(chunk))
	if code != 0:
		push_error("Densetsu Suite: map optimization failed (exit %d)." % code)
		return
	print("Densetsu Suite: map optimization completed (%s). Report: %s" % [mode, report_path])


func _run_test_release_regular() -> void:
	if not ResourceLoader.exists(DISABLED_RELEASE_REGULAR_SCRIPT, "Script") and not FileAccess.file_exists(ProjectSettings.globalize_path(DISABLED_RELEASE_REGULAR_SCRIPT)):
		push_warning("Densetsu Suite: Test release regular script not found: " + DISABLED_RELEASE_REGULAR_SCRIPT)
		return
	var godot_exe: String = tool_godot_exe_override.strip_edges()
	if godot_exe.is_empty():
		godot_exe = _resolve_godot_cli_executable(OS.get_executable_path())
	if godot_exe.is_empty():
		push_warning("Densetsu Suite: Could not resolve Godot executable path.")
		return
	var project_root_abs: String = ProjectSettings.globalize_path("res://")
	var args: PackedStringArray = PackedStringArray([
		"--headless",
		"--path", project_root_abs,
		"-s", DISABLED_RELEASE_REGULAR_SCRIPT,
		"--",
		"--use-runtime-manifest",
		'--out="%s"' % test_release_output_root.strip_edges(),
	])
	if not tool_godot_exe_override.strip_edges().is_empty():
		args.append('--godot-exe="%s"' % tool_godot_exe_override.strip_edges())
	var publish_requested: bool = false
	if test_release_publish_enabled:
		var token_value: String = _get_test_release_publish_token()
		if token_value.is_empty():
			_warn_missing_test_release_token()
		else:
			publish_requested = true
			args.append("--publish")
			args.append('--release-base-url="%s"' % test_release_publish_base_url.strip_edges())
			args.append('--release-owner="%s"' % test_release_publish_owner.strip_edges())
			args.append('--release-repo="%s"' % test_release_publish_repo.strip_edges())
			args.append('--release-token-file="%s"' % test_release_publish_token_file.strip_edges())
			args.append('--release-token-env="%s"' % test_release_publish_token_env_var.strip_edges())

	var output: Array = []
	print("Densetsu Suite: Preflighting regular test release...")
	var preflight_args: PackedStringArray = args.duplicate()
	preflight_args.append("--preflight-only")
	var preflight_code: int = OS.execute(godot_exe, preflight_args, output, true)
	var log_text: String = ""
	log_text += "Mode: Build Test Release (Regular)\n"
	log_text += "Publish Requested: %s\n" % str(publish_requested)
	log_text += "Preflight Command: %s %s\n\n" % [godot_exe, " ".join(preflight_args)]
	log_text += "Preflight Exit Code: %d\n\n" % preflight_code
	if not output.is_empty():
		for chunk in output:
			log_text += str(chunk)
			if not str(chunk).ends_with("\n"):
				log_text += "\n"
	else:
		log_text += "(No output captured)\n"

	if preflight_code != 0:
		push_error("Densetsu Suite: Regular test release preflight failed (exit %d). See log dialog." % preflight_code)
		_show_tool_log(" - Regular Test Release Failed", log_text)
		return

	output.clear()
	print("Densetsu Suite: Building regular test release...")
	var code: int = OS.execute(godot_exe, args, output, true)
	log_text += "\nBuild Command: %s %s\n\n" % [godot_exe, " ".join(args)]
	log_text += "Build Exit Code: %d\n\n" % code
	if not output.is_empty():
		for chunk in output:
			log_text += str(chunk)
			if not str(chunk).ends_with("\n"):
				log_text += "\n"
	else:
		log_text += "(No output captured)\n"

	if code != 0:
		push_error("Densetsu Suite: Regular test release build failed (exit %d). See log dialog." % code)
		_show_tool_log(" - Regular Test Release Failed", log_text)
		return

	print("Densetsu Suite: Regular test release build completed successfully.")
	_show_tool_log(" - Regular Test Release Built", log_text)


func _run_test_release_current_scene() -> void:
	if not ResourceLoader.exists(DISABLED_RELEASE_CURRENT_SCENE_SCRIPT, "Script") and not FileAccess.file_exists(ProjectSettings.globalize_path(DISABLED_RELEASE_CURRENT_SCENE_SCRIPT)):
		push_warning("Densetsu Suite: Test release current-scene script not found: " + DISABLED_RELEASE_CURRENT_SCENE_SCRIPT)
		return
	var current_scene: String = _get_current_edited_scene_path().strip_edges()
	if current_scene.is_empty():
		push_warning("Densetsu Suite: No current edited scene found for current-scene test release.")
		return
	var godot_exe: String = tool_godot_exe_override.strip_edges()
	if godot_exe.is_empty():
		godot_exe = _resolve_godot_cli_executable(OS.get_executable_path())
	if godot_exe.is_empty():
		push_warning("Densetsu Suite: Could not resolve Godot executable path.")
		return
	var project_root_abs: String = ProjectSettings.globalize_path("res://")
	var args: PackedStringArray = PackedStringArray([
		"--headless",
		"--path", project_root_abs,
		"-s", DISABLED_RELEASE_CURRENT_SCENE_SCRIPT,
		"--",
		"--use-runtime-manifest",
		'--out="%s"' % test_release_output_root.strip_edges().path_join("current_scene"),
		'--current-scene="%s"' % current_scene,
	])
	if not tool_godot_exe_override.strip_edges().is_empty():
		args.append('--godot-exe="%s"' % tool_godot_exe_override.strip_edges())
	var publish_requested: bool = false
	if test_release_publish_enabled:
		var token_value: String = _get_test_release_publish_token()
		if token_value.is_empty():
			_warn_missing_test_release_token()
		else:
			publish_requested = true
			args.append("--publish")
			args.append('--release-base-url="%s"' % test_release_publish_base_url.strip_edges())
			args.append('--release-owner="%s"' % test_release_publish_owner.strip_edges())
			args.append('--release-repo="%s"' % test_release_publish_repo.strip_edges())
			args.append('--release-token-file="%s"' % test_release_publish_token_file.strip_edges())
			args.append('--release-token-env="%s"' % test_release_publish_token_env_var.strip_edges())

	var output: Array = []
	print("Densetsu Suite: Preflighting current-scene test release...")
	var preflight_args: PackedStringArray = args.duplicate()
	preflight_args.append("--preflight-only")
	var preflight_code: int = OS.execute(godot_exe, preflight_args, output, true)
	var log_text: String = ""
	log_text += "Mode: Build Test Release (Current Scene)\n"
	log_text += "Current Scene: %s\n" % current_scene
	log_text += "Publish Requested: %s\n" % str(publish_requested)
	log_text += "Preflight Command: %s %s\n\n" % [godot_exe, " ".join(preflight_args)]
	log_text += "Preflight Exit Code: %d\n\n" % preflight_code
	if not output.is_empty():
		for chunk in output:
			log_text += str(chunk)
			if not str(chunk).ends_with("\n"):
				log_text += "\n"
	else:
		log_text += "(No output captured)\n"

	if preflight_code != 0:
		push_error("Densetsu Suite: Current-scene test release preflight failed (exit %d). See log dialog." % preflight_code)
		_show_tool_log(" - Current Scene Test Release Failed", log_text)
		return

	output.clear()
	print("Densetsu Suite: Building current-scene test release...")
	var code: int = OS.execute(godot_exe, args, output, true)
	log_text += "\nBuild Command: %s %s\n\n" % [godot_exe, " ".join(args)]
	log_text += "Build Exit Code: %d\n\n" % code
	if not output.is_empty():
		for chunk in output:
			log_text += str(chunk)
			if not str(chunk).ends_with("\n"):
				log_text += "\n"
	else:
		log_text += "(No output captured)\n"

	if code != 0:
		push_error("Densetsu Suite: Current-scene test release build failed (exit %d). See log dialog." % code)
		_show_tool_log(" - Current Scene Test Release Failed", log_text)
		return

	print("Densetsu Suite: Current-scene test release build completed successfully.")
	_show_tool_log(" - Current Scene Test Release Built", log_text)


func _get_test_release_publish_token() -> String:
	var token_file_res: String = test_release_publish_token_file.strip_edges()
	if not token_file_res.is_empty():
		var token_file_abs: String = ProjectSettings.globalize_path(token_file_res)
		if FileAccess.file_exists(token_file_abs):
			return FileAccess.get_file_as_string(token_file_abs).strip_edges()
	var token_env: String = test_release_publish_token_env_var.strip_edges()
	if token_env.is_empty():
		token_env = "TOOLKIT_RELEASE_TOKEN"
	return OS.get_environment(token_env).strip_edges()


func _warn_missing_test_release_token() -> void:
	var token_file_res: String = test_release_publish_token_file.strip_edges()
	var token_file_abs: String = ProjectSettings.globalize_path(token_file_res) if not token_file_res.is_empty() else ""
	var token_dir_abs: String = token_file_abs.get_base_dir() if not token_file_abs.is_empty() else ""
	if not token_dir_abs.is_empty():
		DirAccess.make_dir_recursive_absolute(token_dir_abs)
	var text: String = ""
	text += "Test release publish token not found.\n\n"
	text += "Create this git-ignored file and place only the token value inside:\n"
	text += "%s\n\n" % token_file_res
	text += "Current build will continue without publishing.\n"
	text += "Environment fallback: %s" % test_release_publish_token_env_var.strip_edges()
	_show_tool_log(" - Missing Release Token", text)


func _run_git_pull_main() -> void:
	if not FileAccess.file_exists(DISABLED_GIT_TOOL_SCRIPT):
		push_warning("Densetsu Suite: Internal sync script not found: " + DISABLED_GIT_TOOL_SCRIPT)
		return
	var godot_exe: String = tool_godot_exe_override.strip_edges()
	if godot_exe.is_empty():
		godot_exe = _resolve_godot_cli_executable(OS.get_executable_path())
	if godot_exe.is_empty():
		push_warning("Densetsu Suite: Could not resolve Godot executable path.")
		return

	var project_root_abs: String = ProjectSettings.globalize_path("res://")
	var args: PackedStringArray = PackedStringArray([
		"--headless",
		"--path", project_root_abs,
		"-s", DISABLED_GIT_TOOL_SCRIPT,
		"--",
		"--remote=%s" % git_remote_name.strip_edges(),
		"--remote-url=%s" % git_remote_url.strip_edges(),
		"--branch=%s" % git_main_branch.strip_edges(),
		"--commit-message=%s" % git_in_editor_commit_message.strip_edges(),
	])

	var output: Array = []
	print("Densetsu Suite: Running full pull to %s..." % git_main_branch.strip_edges())
	var code: int = OS.execute(godot_exe, args, output, true)
	var log_text: String = ""
	log_text += "Mode: Full Pull to %s\n" % git_main_branch.strip_edges()
	log_text += "Command: %s %s\n\n" % [godot_exe, " ".join(args)]
	log_text += "Exit Code: %d\n\n" % code
	if not output.is_empty():
		for chunk in output:
			log_text += str(chunk)
			if not str(chunk).ends_with("\n"):
				log_text += "\n"
	else:
		log_text += "(No output captured)\n"

	if code != 0:
		push_error("Densetsu Suite: Full pull failed (exit %d). See log dialog." % code)
		_show_tool_log(" - Git Pull Failed", log_text)
		return

	print("Densetsu Suite: Full pull completed successfully.")
	_show_tool_log(" - Git Pull Success", log_text)


func _resolve_godot_cli_executable(preferred_path: String) -> String:
	var exe_path: String = preferred_path.strip_edges()
	if exe_path.is_empty():
		return exe_path
	# Prefer sibling console build on Windows to avoid nested editor/GDExtension issues.
	var lower_name: String = exe_path.get_file().to_lower()
	if lower_name.ends_with("_console.exe"):
		return exe_path
	if lower_name.ends_with(".exe"):
		var sibling_console: String = exe_path.get_base_dir().path_join("%s_console.exe" % exe_path.get_basename().get_file())
		if FileAccess.file_exists(sibling_console):
			return sibling_console
	return exe_path


func _on_tool_static_pack() -> void:
	_run_static_pack(_get_filesystem_selection())


func _on_tool_pack_terrain_prefab_rock_full() -> void:
	_run_pack_terrain_prefabs("rock/full")


func _on_tool_pack_terrain_prefab_rock_half() -> void:
	_run_pack_terrain_prefabs("rock/half")


func _on_tool_pack_terrain_prefab_rock_cliff() -> void:
	_run_pack_terrain_prefabs("rock/cliff")


func _on_tool_pack_terrain_prefab_foliage_tree() -> void:
	_run_pack_terrain_prefabs("foliage/tree")


func _on_tool_pack_terrain_prefab_foliage_bush() -> void:
	_run_pack_terrain_prefabs("foliage/bush")


func _on_tool_pack_terrain_prefab_foliage_special() -> void:
	_run_pack_terrain_prefabs("foliage/special")


func _on_tool_pack_terrain_prefab_foliage_grass() -> void:
	_run_pack_terrain_prefabs("foliage/grass")


func _on_tool_move_selected_to_folder() -> void:
	_open_move_dialog(_get_filesystem_selection())


func _on_tool_bake_selected_terrain_blend_materials() -> void:
	await _run_terrain_blend_bake(true)


func _on_tool_bake_all_terrain_blend_materials_in_scene() -> void:
	await _run_terrain_blend_bake(false)


func _on_tool_bake_selected_static_pbr_meshes() -> void:
	_run_selected_static_pbr_mesh_bake()


func _on_tool_bake_selected_filesystem_mesh_assets() -> void:
	_run_selected_filesystem_mesh_asset_bake()


func _on_tool_bake_selected_kitbash_composite_single_material() -> void:
	_run_selected_kitbash_composite_bake()


func _on_tool_bake_environment_control_map_selected() -> void:
	_run_environment_control_map_bake(true)


func _on_tool_bake_environment_control_map_current_scene() -> void:
	_run_environment_control_map_bake(false)


func _on_tool_extract_mesh_per_file() -> void:
	_run_array_extract(_get_filesystem_selection(), 0, 0)


func _on_tool_extract_mesh_common() -> void:
	_run_array_extract(_get_filesystem_selection(), 0, 1)


func _on_tool_extract_material_per_file() -> void:
	_run_array_extract(_get_filesystem_selection(), 1, 0)


func _on_tool_extract_material_common() -> void:
	_run_array_extract(_get_filesystem_selection(), 1, 1)


func _on_tool_extract_combined_per_file() -> void:
	_run_array_extract(_get_filesystem_selection(), 2, 0)


func _on_tool_extract_combined_common() -> void:
	_run_array_extract(_get_filesystem_selection(), 2, 1)


func _on_tool_open_texture_utility() -> void:
	_run_open_texture_utility(_get_filesystem_selection())


func _on_tool_resize_overwrite() -> void:
	_run_texture_resize(_get_filesystem_selection(), 0)


func _on_tool_resize_copy() -> void:
	_run_texture_resize(_get_filesystem_selection(), 1)


func _on_tool_flip_image_h() -> void:
	_run_image_transform(_get_filesystem_selection(), IMAGE_TRANSFORM_FLIP_H)


func _on_tool_flip_image_v() -> void:
	_run_image_transform(_get_filesystem_selection(), IMAGE_TRANSFORM_FLIP_V)


func _on_tool_rotate_image_90() -> void:
	_run_image_transform(_get_filesystem_selection(), IMAGE_TRANSFORM_ROT_90)


func _on_tool_rotate_image_180() -> void:
	_run_image_transform(_get_filesystem_selection(), IMAGE_TRANSFORM_ROT_180)


func _on_tool_rotate_image_270() -> void:
	_run_image_transform(_get_filesystem_selection(), IMAGE_TRANSFORM_ROT_270)


func _on_tool_generate_missing_companion_maps_selected() -> void:
	_run_generate_texture_companion_maps(_get_filesystem_selection(), true, false)


func _on_tool_generate_all_companion_maps_selected() -> void:
	_run_generate_texture_companion_maps(_get_filesystem_selection(), false, false)


func _on_tool_generate_missing_companion_maps_current_folder() -> void:
	var current_folder: String = _get_filesystem_current_folder()
	if current_folder.is_empty():
		push_warning("Densetsu Suite: No current FileSystem folder available.")
		return
	_run_generate_texture_companion_maps(PackedStringArray([current_folder]), true, true)


func _on_tool_cleanup_orphan_companion_maps_selected() -> void:
	_run_cleanup_orphan_companion_maps(_get_filesystem_selection(), false)


func _on_tool_cleanup_all_companion_maps_selected() -> void:
	_run_cleanup_all_companion_maps(_get_filesystem_selection(), false)


func _on_tool_cleanup_orphan_companion_maps_current_folder_non_recursive() -> void:
	var current_folder: String = _get_filesystem_current_folder()
	if current_folder.is_empty():
		push_warning("Densetsu Suite: No current FileSystem folder available.")
		return
	_run_cleanup_orphan_companion_maps(PackedStringArray([current_folder]), false)


func _on_tool_cleanup_orphan_companion_maps_current_folder() -> void:
	var current_folder: String = _get_filesystem_current_folder()
	if current_folder.is_empty():
		push_warning("Densetsu Suite: No current FileSystem folder available.")
		return
	_run_cleanup_orphan_companion_maps(PackedStringArray([current_folder]), true)


func _on_tool_cleanup_all_companion_maps_current_folder_non_recursive() -> void:
	var current_folder: String = _get_filesystem_current_folder()
	if current_folder.is_empty():
		push_warning("Densetsu Suite: No current FileSystem folder available.")
		return
	_run_cleanup_all_companion_maps(PackedStringArray([current_folder]), false)


func _on_tool_cleanup_all_companion_maps_current_folder() -> void:
	var current_folder: String = _get_filesystem_current_folder()
	if current_folder.is_empty():
		push_warning("Densetsu Suite: No current FileSystem folder available.")
		return
	_run_cleanup_all_companion_maps(PackedStringArray([current_folder]), true)


func _on_tool_terrain3d_import_selected_images() -> void:
	_run_terrain3d_image_import_standards(_get_filesystem_selection(), false)


func _on_tool_terrain3d_import_current_folder_images() -> void:
	var current_folder: String = _get_filesystem_current_folder()
	if current_folder.is_empty():
		push_warning("Densetsu Suite: No current FileSystem folder available.")
		return
	_run_terrain3d_image_import_standards(PackedStringArray([current_folder]), true)


func _on_tool_pivot_center_mass() -> void:
	_run_pivot_reassign(_get_filesystem_selection(), PIVOT_MODE_CENTER_MASS)


func _on_tool_pivot_center_bottom() -> void:
	_run_pivot_reassign(_get_filesystem_selection(), PIVOT_MODE_CENTER_BOTTOM)


func _on_tool_convert_mesh_res_to_obj() -> void:
	_run_convert_mesh_res_to_obj(_get_filesystem_selection())


func _on_tool_subdivide_mesh_to_obj() -> void:
	_run_subdivide_mesh_to_obj(_get_filesystem_selection())


func _on_tool_scale_selected_mesh_files_overwrite_2x() -> void:
	_run_scale_mesh_files_overwrite(_get_filesystem_selection(), 2.0, "Scale Mesh Files x2 (Overwrite)")


func _on_tool_scale_selected_mesh_files_overwrite_10x() -> void:
	_run_scale_mesh_files_overwrite(_get_filesystem_selection(), 10.0, "Scale Mesh Files x10 (Overwrite)")


func _on_tool_scale_selected_mesh_files_overwrite_025x() -> void:
	_run_scale_mesh_files_overwrite(_get_filesystem_selection(), 0.25, "Scale Mesh Files x0.25 (Overwrite)")


func _on_tool_scale_selected_mesh_files_overwrite_01x() -> void:
	_run_scale_mesh_files_overwrite(_get_filesystem_selection(), 0.1, "Scale Mesh Files x0.1 (Overwrite)")


func _on_tool_flip_mesh_files_overwrite_h_sides() -> void:
	_run_flip_mesh_files_overwrite(_get_filesystem_selection(), Vector3(-1.0, 1.0, 1.0), "Flip Mesh Files H (Sides) (Overwrite)")


func _on_tool_flip_mesh_files_overwrite_h_depth() -> void:
	_run_flip_mesh_files_overwrite(_get_filesystem_selection(), Vector3(1.0, 1.0, -1.0), "Flip Mesh Files H (Depth) (Overwrite)")


func _on_tool_flip_mesh_files_overwrite_v() -> void:
	_run_flip_mesh_files_overwrite(_get_filesystem_selection(), Vector3(1.0, -1.0, 1.0), "Flip Mesh Files V (Overwrite)")


func _on_tool_rotate_mesh_files_overwrite_x_cw() -> void:
	_run_rotate_mesh_files_overwrite(_get_filesystem_selection(), Basis(Vector3.RIGHT, deg_to_rad(-90.0)), "Rotate Mesh Files 90 X Clockwise (Overwrite)")


func _on_tool_rotate_mesh_files_overwrite_y_cw() -> void:
	_run_rotate_mesh_files_overwrite(_get_filesystem_selection(), Basis(Vector3.UP, deg_to_rad(-90.0)), "Rotate Mesh Files 90 Y Clockwise (Overwrite)")


func _on_tool_rotate_mesh_files_overwrite_z_cw() -> void:
	_run_rotate_mesh_files_overwrite(_get_filesystem_selection(), Basis(Vector3.BACK, deg_to_rad(-90.0)), "Rotate Mesh Files 90 Z Clockwise (Overwrite)")


func _on_tool_slice_mesh_files_dialog() -> void:
	_open_mesh_slice_dialog(_get_filesystem_selection())


func _on_tool_slice_mesh_files_horizontal_xz_3() -> void:
	_run_slice_mesh_files_with_options(_get_filesystem_selection(), Vector3i(1, 2, 1), _slice_quick_template_options("001"), "Slice Mesh Files - 2 Horizontal (XZ)")


func _on_tool_slice_mesh_files_vertical_xy_3() -> void:
	_run_slice_mesh_files_with_options(_get_filesystem_selection(), Vector3i(1, 1, 2), _slice_quick_template_options("002"), "Slice Mesh Files - 2 Vertical (XY)")


func _on_tool_slice_mesh_files_vertical_yz_3() -> void:
	_run_slice_mesh_files_with_options(_get_filesystem_selection(), Vector3i(2, 1, 1), _slice_quick_template_options("003"), "Slice Mesh Files - 2 Vertical (YZ)")


func _on_tool_slice_mesh_files_grid_3x3x3() -> void:
	_run_slice_mesh_files_with_options(_get_filesystem_selection(), Vector3i(3, 3, 3), _slice_quick_template_options("004"), "Slice Mesh Files - 3x3x3 Grid")


func _on_tool_flip_model_normals_selected() -> void:
	_run_flip_model_normals(_get_filesystem_selection())


func _on_tool_convert_selected_mesh_to_csg() -> void:
	_run_convert_selected_mesh_to_csg()


func _on_tool_chunk_selected_scene_mesh() -> void:
	_run_chunk_selected_scene_mesh()


func _on_tool_heightmap_from_selected_scene_mesh() -> void:
	_run_heightmap_from_selected_scene_mesh()


func _on_tool_enable_anim_import_persistence() -> void:
	_run_enable_anim_import_persistence(_get_filesystem_selection())


func _on_tool_enable_anim_import_persistence_all() -> void:
	_run_enable_anim_import_persistence(PackedStringArray(["res://assets/animations/fbx animations"]))


func _on_tool_rebuild_action_adventure_anim_lib() -> void:
	_run_rebuild_animation_library()


func _on_tool_replace_mesh_refs_with_obj() -> void:
	_run_replace_mesh_refs_with_obj(_get_filesystem_selection())


func _on_tool_replace_mesh_refs_with_obj_project() -> void:
	_open_mesh_ref_replace_dialog()


func _on_tool_force_thumbnail_refresh() -> void:
	_run_force_thumbnail_refresh()


func _on_tool_force_thumbnail_refresh_selected() -> void:
	_run_force_thumbnail_refresh_selected(_get_filesystem_selection())


func _on_tool_force_scene_filter_dry() -> void:
	_run_force_scene_material_filtering_current_scene(true)


func _on_tool_force_scene_filter_run() -> void:
	_run_force_scene_material_filtering_current_scene(false)


func _on_tool_cleanup_orphan_import_sidecars_project() -> void:
	_run_cleanup_orphan_import_sidecars_project()


func _on_tool_relink_missing_assets_active_scene_dry() -> void:
	_run_relink_missing_assets_active_scene(true)


func _on_tool_relink_missing_assets_active_scene_run() -> void:
	_run_relink_missing_assets_active_scene(false)


func _on_tool_optimize_for_editing() -> void:
	_run_map_optimization("editing")


func _on_tool_optimize_for_runtime() -> void:
	_run_map_optimization("runtime")


func _on_tool_new_densetsu_map() -> void:
	var template_path := new_map_template_scene.strip_edges()
	if template_path.is_empty():
		push_warning("Densetsu Suite: Set 'new_map_template_scene' before creating a map.")
		return
	if not ResourceLoader.exists(template_path, "PackedScene"):
		push_warning("Densetsu Suite: Template scene not found: " + template_path)
		return
	if not is_instance_valid(_new_map_dialog):
		_build_new_map_dialog()
	if not is_instance_valid(_new_map_dialog):
		push_warning("Densetsu Suite: Failed to open new map dialog.")
		return

	var dir_path := new_map_output_dir.strip_edges()
	if dir_path.is_empty():
		dir_path = "res://"
	var default_name := new_map_default_file.strip_edges()
	if default_name.is_empty():
		default_name = "new_densetsu_map.tscn"
	_new_map_dialog.current_dir = dir_path
	_new_map_dialog.current_file = default_name
	_popup_window_fit_screen(_new_map_dialog, Vector2i(920, 620), Vector2i(680, 420))


func _on_tool_spread_selected_on_floor() -> void:
	var selected_nodes: Array[Node3D] = _get_selected_scene_nodes_3d()
	if selected_nodes.is_empty():
		push_warning("Densetsu Suite: Select one or more Node3D scene nodes first.")
		return
	var placements: Array[Dictionary] = _compute_floor_spread_placements(selected_nodes)
	if placements.is_empty():
		push_warning("Densetsu Suite: Could not compute floor spread placements for the selection.")
		return
	var undo_redo: EditorUndoRedoManager = get_undo_redo()
	undo_redo.create_action("Densetsu: Spread Selected On Floor")
	for item in placements:
		var node: Node3D = item.get("node", null)
		if node == null:
			continue
		undo_redo.add_do_property(node, "global_position", item.get("new_position", node.global_position))
		undo_redo.add_undo_property(node, "global_position", item.get("old_position", node.global_position))
	undo_redo.commit_action()


func _on_tool_prune_occluded_mesh_instances() -> void:
	_run_prune_occluded_mesh_instances()


func _on_tool_select_same_mesh_nodes() -> void:
	_run_select_same_mesh_nodes()


func _on_tool_select_intersecting_mesh_nodes() -> void:
	_run_select_intersecting_mesh_nodes()


func _get_selected_scene_nodes_3d() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var iface: EditorInterface = get_editor_interface()
	if iface == null:
		return out
	var edited_root: Node = iface.get_edited_scene_root()
	if edited_root == null:
		return out
	var selection: EditorSelection = iface.get_selection()
	if selection == null:
		return out
	var raw_nodes: Array = selection.get_selected_nodes()
	var selected_set: Dictionary = {}
	for raw_node in raw_nodes:
		if raw_node is Node3D and _is_node_in_edited_scene(raw_node as Node, edited_root):
			var node3d: Node3D = raw_node
			selected_set[node3d] = true
	for raw_node in raw_nodes:
		if not (raw_node is Node3D):
			continue
		var node: Node3D = raw_node
		if not _is_node_in_edited_scene(node, edited_root):
			continue
		var has_selected_ancestor: bool = false
		var current: Node = node.get_parent()
		while current != null:
			if selected_set.has(current):
				has_selected_ancestor = true
				break
			current = current.get_parent()
		if not has_selected_ancestor:
			out.append(node)
	return out


func _should_handle_floor_spread_shortcut(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return false
	if key_event.alt_pressed or key_event.ctrl_pressed or key_event.meta_pressed:
		return false
	if key_event.keycode != KEY_PAGEDOWN:
		return false
	if not key_event.shift_pressed:
		return false
	if _is_toolkit_text_input_focused():
		return false
	return not _get_selected_scene_nodes_3d().is_empty()


func _is_toolkit_text_input_focused() -> bool:
	var iface: EditorInterface = get_editor_interface()
	if iface == null:
		return false
	var base: Control = iface.get_base_control()
	if base == null:
		return false
	var focus_owner: Control = base.get_viewport().gui_get_focus_owner()
	if focus_owner == null:
		return false
	return focus_owner is LineEdit or focus_owner is TextEdit or focus_owner is CodeEdit or focus_owner is SpinBox


func _is_node_in_edited_scene(node: Node, edited_root: Node) -> bool:
	if node == null or edited_root == null:
		return false
	return node == edited_root or edited_root.is_ancestor_of(node)


func _get_selected_scene_mesh_instances() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in _get_selected_scene_nodes_3d():
		_collect_mesh_instances_recursive(node, out)
	return out


func _collect_mesh_instances_recursive(node: Node, out: Array[Node3D]) -> void:
	if node is Node3D and _is_mesh_bake_target_node(node as Node3D):
		out.append(node as Node3D)
	for child in node.get_children():
		_collect_mesh_instances_recursive(child, out)


func _get_all_scene_mesh_instances() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var root: Node = get_editor_interface().get_edited_scene_root()
	if root == null:
		return out
	_collect_mesh_instances_recursive(root, out)
	return out


func _get_scene_relative_bake_output_dir() -> String:
	var scene_path := _get_current_edited_scene_path().strip_edges()
	if scene_path.is_empty():
		return terrain_blend_bake_output_root.path_join("unsaved_scene")
	return terrain_blend_bake_output_root.path_join(scene_path.get_file().get_basename())


func _is_mesh_bake_target_node(node: Node3D) -> bool:
	if node == null:
		return false
	return _get_bake_target_surface_count(node) > 0


func _is_terrain_bake_target_node(node: Node3D) -> bool:
	return _is_mesh_bake_target_node(node)


func _get_bake_target_mesh(node: Node3D) -> Mesh:
	if node == null:
		return null
	for property_data_any: Variant in node.get_property_list():
		if not (property_data_any is Dictionary):
			continue
		var property_data: Dictionary = property_data_any
		if str(property_data.get("name", "")) != "mesh":
			continue
		var mesh_any: Variant = node.get("mesh")
		if mesh_any is Mesh:
			return mesh_any as Mesh
		break
	return null


func _get_bake_target_surface_count(node: Node3D) -> int:
	var mesh := _get_bake_target_mesh(node)
	if mesh != null:
		return mesh.get_surface_count()
	return 0


func _get_node_material_override(node: Node3D) -> Material:
	if node == null:
		return null
	for property_data_any: Variant in node.get_property_list():
		if not (property_data_any is Dictionary):
			continue
		var property_data: Dictionary = property_data_any
		if str(property_data.get("name", "")) != "material_override":
			continue
		var override_any: Variant = node.get("material_override")
		if override_any is Material:
			return override_any as Material
		break
	return null


func _get_surface_source_material(mesh_instance: Node3D, surface_index: int) -> TerrainSlopeAltitudeTwoMaterialShaderMaterial:
	if mesh_instance == null:
		return null
	if mesh_instance.has_method("get_active_material"):
		var active_material_any: Variant = mesh_instance.call("get_active_material", surface_index)
		if active_material_any is Material:
			var active_match := _resolve_terrain_blend_material(active_material_any as Material)
			if active_match != null:
				return active_match
	var node_override: Material = _get_node_material_override(mesh_instance)
	var node_override_match := _resolve_terrain_blend_material(node_override)
	if node_override_match != null:
		return node_override_match
	var surface_property_material := _get_surface_materials_property_material(mesh_instance, surface_index)
	var surface_property_match := _resolve_terrain_blend_material(surface_property_material)
	if surface_property_match != null:
		return surface_property_match
	if not mesh_instance.has_method("get_surface_override_material"):
		return null
	var override_material: Material = mesh_instance.call("get_surface_override_material", surface_index)
	var override_match := _resolve_terrain_blend_material(override_material)
	if override_match != null:
		return override_match
	var target_mesh := _get_bake_target_mesh(mesh_instance)
	if target_mesh == null:
		return null
	var mesh_material: Material = target_mesh.surface_get_material(surface_index)
	var mesh_match := _resolve_terrain_blend_material(mesh_material)
	if mesh_match != null:
		return mesh_match
	return null


func _get_surface_materials_property_material(node: Node3D, surface_index: int) -> Material:
	if node == null:
		return null
	for property_data_any: Variant in node.get_property_list():
		if not (property_data_any is Dictionary):
			continue
		var property_data: Dictionary = property_data_any
		if str(property_data.get("name", "")) != "surface_materials":
			continue
		var materials_any: Variant = node.get("surface_materials")
		if not (materials_any is Array):
			return null
		var materials: Array = materials_any as Array
		if surface_index < 0 or surface_index >= materials.size():
			return null
		var material_any: Variant = materials[surface_index]
		if material_any is Material:
			return material_any as Material
		return null
	return null


func _resolve_terrain_blend_material(material: Material) -> TerrainSlopeAltitudeTwoMaterialShaderMaterial:
	if material == null:
		return null
	if material is TerrainSlopeAltitudeTwoMaterialShaderMaterial:
		return material as TerrainSlopeAltitudeTwoMaterialShaderMaterial
	if not (material is ShaderMaterial):
		return null
	var shader_material: ShaderMaterial = material as ShaderMaterial
	if shader_material.shader == null:
		return null
	if shader_material.shader == TERRAIN_BLEND_SHADER:
		return _wrap_plain_terrain_blend_material(shader_material)
	var shader_path := String(shader_material.shader.resource_path).strip_edges()
	if shader_path == TERRAIN_BLEND_SHADER_PATH:
		return _wrap_plain_terrain_blend_material(shader_material)
	return null


func _wrap_plain_terrain_blend_material(source_material: ShaderMaterial) -> TerrainSlopeAltitudeTwoMaterialShaderMaterial:
	if source_material == null:
		return null
	var wrapped := TerrainSlopeAltitudeTwoMaterialShaderMaterial.new()
	wrapped.shader = TERRAIN_BLEND_SHADER
	var uniform_list: Array = TERRAIN_BLEND_SHADER.get_shader_uniform_list()
	for uniform_data_any: Variant in uniform_list:
		if not (uniform_data_any is Dictionary):
			continue
		var uniform_data: Dictionary = uniform_data_any
		var uniform_name := str(uniform_data.get("name", ""))
		if uniform_name.is_empty():
			continue
		wrapped.set_shader_parameter(uniform_name, source_material.get_shader_parameter(uniform_name))
	wrapped.resource_name = source_material.resource_name
	return wrapped


func _sanitize_bake_name(value: String) -> String:
	var result := value.strip_edges()
	if result.is_empty():
		return "terrain_surface"
	for bad in PackedStringArray(["\\", "/", ":", "*", "?", "\"", "<", ">", "|", " "]):
		result = result.replace(bad, "_")
	return result


func _build_terrain_bake_basename(mesh_instance: Node3D, surface_index: int, source_material: TerrainSlopeAltitudeTwoMaterialShaderMaterial) -> String:
	var scene_name := "scene"
	var scene_path := _get_current_edited_scene_path().strip_edges()
	if not scene_path.is_empty():
		scene_name = scene_path.get_file().get_basename()
	var mesh_name := mesh_instance.name.strip_edges()
	if mesh_name.is_empty():
		mesh_name = "mesh"
	var material_name := source_material.get_default_baked_basename()
	return _sanitize_bake_name("%s_%s_surface_%d_%s" % [scene_name, mesh_name, surface_index, material_name])


func _describe_mesh_node(node: Node) -> String:
	if node == null:
		return "<null>"
	if node.is_inside_tree():
		return str(node.get_path())
	return node.name


func _gather_terrain_blend_bake_jobs(selected_only: bool) -> Array[Dictionary]:
	var mesh_instances: Array[Node3D] = _get_selected_scene_mesh_instances() if selected_only else _get_all_scene_mesh_instances()
	var jobs: Array[Dictionary] = []
	var dedupe: Dictionary = {}
	var output_root := _get_scene_relative_bake_output_dir()
	for mesh_instance in mesh_instances:
		if mesh_instance == null:
			continue
		var surface_count := _get_bake_target_surface_count(mesh_instance)
		if surface_count <= 0:
			continue
		for surface_index in range(surface_count):
			var source_material := _get_surface_source_material(mesh_instance, surface_index)
			if source_material == null:
				continue
			var key := "%s::%d" % [_describe_mesh_node(mesh_instance), surface_index]
			if dedupe.has(key):
				continue
			dedupe[key] = true
			var output_basename := _build_terrain_bake_basename(mesh_instance, surface_index, source_material)
			jobs.append({
				"job_kind": "terrain_blend_scene_surface",
				"label": "%s surface %d" % [_describe_mesh_node(mesh_instance), surface_index],
				"mesh_instance": mesh_instance,
				"surface_index": surface_index,
				"source_material": source_material,
				"output_root": output_root,
				"output_basename": output_basename,
				"allowed_commit_modes": ["apply_scene_surface"],
				"default_commit_mode": "apply_scene_surface",
			})
	return jobs


func _apply_baked_surface_material(mesh_instance: Node3D, surface_index: int, baked_material: Material) -> void:
	if mesh_instance == null or baked_material == null:
		return
	if mesh_instance.has_method("set_surface_override_material"):
		mesh_instance.call("set_surface_override_material", surface_index, baked_material)


func _build_terrain_blend_scan_debug(selected_only: bool) -> PackedStringArray:
	var lines := PackedStringArray()
	var mesh_instances: Array[Node3D] = _get_selected_scene_mesh_instances() if selected_only else _get_all_scene_mesh_instances()
	lines.append("Terrain Blend Scan Debug")
	lines.append("Scene: %s" % _get_current_edited_scene_path())
	lines.append("Scope: %s" % ("selection" if selected_only else "current scene"))
	lines.append("Candidate nodes: %d" % mesh_instances.size())
	var shader_hits: Dictionary = {}
	for mesh_instance in mesh_instances:
		if mesh_instance == null:
			continue
		var surface_count := _get_bake_target_surface_count(mesh_instance)
		for surface_index in range(surface_count):
			var materials: Array[Material] = []
			if mesh_instance.has_method("get_active_material"):
				var active_any: Variant = mesh_instance.call("get_active_material", surface_index)
				if active_any is Material:
					materials.append(active_any as Material)
			var node_override := _get_node_material_override(mesh_instance)
			if node_override != null:
				materials.append(node_override)
			if mesh_instance.has_method("get_surface_override_material"):
				var surface_override_any: Variant = mesh_instance.call("get_surface_override_material", surface_index)
				if surface_override_any is Material:
					materials.append(surface_override_any as Material)
			var target_mesh := _get_bake_target_mesh(mesh_instance)
			if target_mesh != null:
				var mesh_material := target_mesh.surface_get_material(surface_index)
				if mesh_material != null:
					materials.append(mesh_material)
			for material in materials:
				if not (material is ShaderMaterial):
					continue
				var shader_material: ShaderMaterial = material as ShaderMaterial
				if shader_material.shader == null:
					continue
				var shader_path := str(shader_material.shader.resource_path).strip_edges()
				if shader_path.is_empty():
					shader_path = "<embedded>"
				shader_hits[shader_path] = int(shader_hits.get(shader_path, 0)) + 1
	if shader_hits.is_empty():
		lines.append("Shader materials seen: 0")
		return lines
	lines.append("Shader materials seen:")
	for shader_path in shader_hits.keys():
		lines.append("- %s : %d" % [shader_path, int(shader_hits.get(shader_path, 0))])
	return lines


func _format_terrain_bake_result(job: Dictionary, result: Dictionary) -> String:
	var mesh_instance: Node3D = job.get("mesh_instance", null)
	var surface_index: int = int(job.get("surface_index", -1))
	var mesh_label := _describe_mesh_node(mesh_instance)
	if bool(result.get("ok", false)):
		var texture_size := result.get("texture_size", Vector2i.ZERO)
		return "[OK] %s surface %d -> %s (%s)" % [mesh_label, surface_index, str(result.get("material_path", "")), str(texture_size)]
	return "[FAIL] %s surface %d -> %s" % [mesh_label, surface_index, str(result.get("error", "Unknown bake error"))]


func _show_terrain_bake_summary(title: String, lines: PackedStringArray) -> void:
	_show_tool_log(title, "\n".join(lines))


func _build_selected_mesh_bake_options() -> Dictionary:
	return {
		"scene_output_root": selected_mesh_bake_scene_output_root,
		"filesystem_output_mode": selected_mesh_bake_filesystem_output_mode,
		"fallback_texture_size": selected_mesh_bake_texture_size,
		"output_scale": selected_mesh_bake_output_scale,
		"unwrap_padding": selected_mesh_bake_unwrap_padding,
		"edge_dilation_pixels": selected_mesh_bake_edge_dilation_pixels,
		"export_emission": selected_mesh_bake_export_emission,
	}


func _build_terrain_blend_bake_options() -> Dictionary:
	return {
		"output_root": _get_scene_relative_bake_output_dir(),
		"fallback_texture_size": terrain_blend_bake_texture_size,
		"output_scale": terrain_blend_bake_output_scale,
	}


func _build_kitbash_bake_options() -> Dictionary:
	return {
		"blender_exe": kitbash_bake_blender_exe,
		"armorpaint_exe": kitbash_bake_armorpaint_exe,
		"output_root": kitbash_bake_output_root,
		"preview_atlas_size": kitbash_bake_preview_atlas_size,
		"final_atlas_size": kitbash_bake_final_atlas_size,
		"unwrap_padding": kitbash_bake_unwrap_padding,
		"bake_margin": kitbash_bake_margin,
		"packing_algorithm": kitbash_bake_packing_algorithm,
		"collapse_shared_materials": kitbash_bake_collapse_shared_materials,
		"preserve_material_groups": kitbash_bake_preserve_material_groups,
		"export_emission": kitbash_bake_export_emission,
		"generate_trimesh_collision": kitbash_bake_generate_trimesh_collision,
		"instantiate_baked_prefab": kitbash_bake_instantiate_baked_prefab,
	}


func _show_selected_mesh_bake_summary(title: String, summary: Dictionary) -> void:
	var lines_any: Variant = summary.get("lines", PackedStringArray())
	var lines := PackedStringArray()
	if lines_any is PackedStringArray:
		lines = lines_any as PackedStringArray
	else:
		lines.append(str(lines_any))
	_show_tool_log(title, "\n".join(lines))


func _selected_mesh_bake_summary_lines(summary: Dictionary) -> PackedStringArray:
	var lines_any: Variant = summary.get("lines", PackedStringArray())
	var lines := PackedStringArray()
	if lines_any is PackedStringArray:
		lines = lines_any as PackedStringArray
	elif lines_any is Array:
		for line_any in lines_any:
			lines.append(str(line_any))
	else:
		var text := str(lines_any).strip_edges()
		if not text.is_empty():
			lines.append(text)
	return lines


func _selected_mesh_bake_commit_mode_label(mode: String) -> String:
	match mode:
		"apply_scene_surface":
			return "Apply To Scene Surface"
		"scene_local":
			return "Make Scene-Local"
		"obj_overwrite":
			return "Overwrite Source OBJ"
		"obj_variant":
			return "Save OBJ Variant"
		"mesh_overwrite":
			return "Overwrite Source Mesh"
		"mesh_variant":
			return "Save Mesh Variant"
		"scene_variant":
			return "Save Scene Variant"
	return mode


func _selected_mesh_bake_unwrap_mode_label(mode: String) -> String:
	match mode:
		"keep_existing_uv1":
			return "Keep Existing UV1"
		"box_axial":
			return "Box Axial"
		"auto_atlas":
			return "Auto Atlas (xatlas)"
	return mode


func _selected_mesh_bake_default_output_root(job: Dictionary, commit_mode: String) -> String:
	var source_path := str(job.get("source_path", "")).strip_edges().replace("\\", "/")
	if source_path.find("::") >= 0:
		source_path = source_path.split("::", false, 1)[0]
	if commit_mode == "scene_local" or source_path.is_empty():
		return str(job.get("output_root", "")).strip_edges()
	return source_path.get_base_dir().path_join("%s_baked" % _sanitize_bake_name(source_path.get_file().get_basename()))


func _create_selected_mesh_bake_job_state(job: Dictionary, base_options: Dictionary, profile: String = "selected_mesh") -> Dictionary:
	var fallback_size_any: Variant = base_options.get("fallback_texture_size", Vector2i(1024, 1024))
	var fallback_size: Vector2i = fallback_size_any if fallback_size_any is Vector2i else Vector2i(1024, 1024)
	var commit_mode := str(job.get("default_commit_mode", "scene_local"))
	var overrides := {
		"commit_mode": commit_mode,
		"fallback_texture_size": fallback_size,
		"output_scale": int(base_options.get("output_scale", 1)),
		"output_root": str(base_options.get("output_root", _selected_mesh_bake_default_output_root(job, commit_mode))),
	}
	if profile == "selected_mesh":
		overrides["unwrap_mode"] = str(job.get("default_unwrap_mode", "auto_atlas"))
		overrides["unwrap_padding"] = int(base_options.get("unwrap_padding", 4))
		overrides["edge_dilation_pixels"] = int(base_options.get("edge_dilation_pixels", 8))
		overrides["export_emission"] = bool(base_options.get("export_emission", true))
		overrides["output_root"] = _selected_mesh_bake_default_output_root(job, commit_mode)
	return {
		"job": job,
		"preview": {},
		"committed": false,
		"commit_summary": {},
		"dirty": false,
		"custom_output_root": false,
		"overrides": overrides,
	}


func _open_selected_mesh_bake_preview_session(title_suffix: String, baker: Object, analysis: Dictionary, base_options: Dictionary, profile: String = "selected_mesh", dialog_title: String = "Selected Mesh Texture Bake Preview") -> void:
	var jobs: Array = analysis.get("jobs", [])
	if jobs.is_empty():
		_show_selected_mesh_bake_summary(title_suffix, analysis.get("summary", {}))
		return
	if not is_instance_valid(_selected_mesh_bake_preview_dialog):
		_build_selected_mesh_bake_preview_dialog()
	if not is_instance_valid(_selected_mesh_bake_preview_dialog):
		push_warning("Densetsu Suite: Unable to open selected mesh bake preview dialog.")
		return
	var states: Array = []
	for job_any in jobs:
		var job: Dictionary = job_any
		states.append(_create_selected_mesh_bake_job_state(job, base_options, profile))
	_selected_mesh_bake_session = {
		"title_suffix": title_suffix,
		"dialog_title": dialog_title,
		"preview_profile": profile,
		"baker": baker,
		"analysis_summary": analysis.get("summary", {}),
		"states": states,
		"current_index": 0,
		"updating_ui": false,
		"commit_log_lines": PackedStringArray(),
	}
	_selected_mesh_bake_show_preview_job(0, true)
	_popup_window_fit_screen(_selected_mesh_bake_preview_dialog, Vector2i(1180, 860), Vector2i(900, 680))


func _selected_mesh_bake_get_profile() -> String:
	if _selected_mesh_bake_session.is_empty():
		return "selected_mesh"
	return str(_selected_mesh_bake_session.get("preview_profile", "selected_mesh"))


func _selected_mesh_bake_profile_uses_unwrap(profile: String) -> bool:
	return profile == "selected_mesh"


func _selected_mesh_bake_profile_uses_padding(profile: String) -> bool:
	return profile == "selected_mesh"


func _selected_mesh_bake_profile_uses_dilation(profile: String) -> bool:
	return profile == "selected_mesh"


func _selected_mesh_bake_profile_uses_emission(profile: String) -> bool:
	return profile == "selected_mesh"


func _selected_mesh_bake_set_control_visible(label_control: Control, field_control: Control, visible: bool) -> void:
	if label_control != null:
		label_control.visible = visible
	if field_control != null:
		field_control.visible = visible


func _selected_mesh_bake_get_current_state() -> Dictionary:
	if _selected_mesh_bake_session.is_empty():
		return {}
	var states: Array = _selected_mesh_bake_session.get("states", [])
	var current_index: int = int(_selected_mesh_bake_session.get("current_index", -1))
	if current_index < 0 or current_index >= states.size():
		return {}
	return states[current_index]


func _selected_mesh_bake_set_current_state(state: Dictionary) -> void:
	if _selected_mesh_bake_session.is_empty():
		return
	var states: Array = _selected_mesh_bake_session.get("states", [])
	var current_index: int = int(_selected_mesh_bake_session.get("current_index", -1))
	if current_index < 0 or current_index >= states.size():
		return
	states[current_index] = state
	_selected_mesh_bake_session["states"] = states


func _selected_mesh_bake_capture_current_state_from_controls(mark_dirty: bool) -> void:
	if _selected_mesh_bake_session.is_empty() or bool(_selected_mesh_bake_session.get("updating_ui", false)):
		return
	var state := _selected_mesh_bake_get_current_state()
	if state.is_empty():
		return
	var profile := _selected_mesh_bake_get_profile()
	var overrides: Dictionary = state.get("overrides", {}).duplicate(true)
	if _selected_mesh_bake_preview_commit_mode_option != null and _selected_mesh_bake_preview_commit_mode_option.selected >= 0:
		overrides["commit_mode"] = str(_selected_mesh_bake_preview_commit_mode_option.get_item_metadata(_selected_mesh_bake_preview_commit_mode_option.selected))
	if _selected_mesh_bake_profile_uses_unwrap(profile) and _selected_mesh_bake_preview_unwrap_mode_option != null and _selected_mesh_bake_preview_unwrap_mode_option.selected >= 0:
		overrides["unwrap_mode"] = str(_selected_mesh_bake_preview_unwrap_mode_option.get_item_metadata(_selected_mesh_bake_preview_unwrap_mode_option.selected))
	if _selected_mesh_bake_preview_width_spin != null and _selected_mesh_bake_preview_height_spin != null:
		overrides["fallback_texture_size"] = Vector2i(int(_selected_mesh_bake_preview_width_spin.value), int(_selected_mesh_bake_preview_height_spin.value))
	if _selected_mesh_bake_preview_output_scale_option != null and _selected_mesh_bake_preview_output_scale_option.selected >= 0:
		overrides["output_scale"] = int(_selected_mesh_bake_preview_output_scale_option.get_item_metadata(_selected_mesh_bake_preview_output_scale_option.selected))
	if _selected_mesh_bake_profile_uses_padding(profile) and _selected_mesh_bake_preview_padding_spin != null:
		overrides["unwrap_padding"] = int(_selected_mesh_bake_preview_padding_spin.value)
	if _selected_mesh_bake_profile_uses_dilation(profile) and _selected_mesh_bake_preview_dilation_spin != null:
		overrides["edge_dilation_pixels"] = int(_selected_mesh_bake_preview_dilation_spin.value)
	if _selected_mesh_bake_profile_uses_emission(profile) and _selected_mesh_bake_preview_emission_check != null:
		overrides["export_emission"] = _selected_mesh_bake_preview_emission_check.button_pressed
	if _selected_mesh_bake_preview_output_root_edit != null:
		overrides["output_root"] = _selected_mesh_bake_preview_output_root_edit.text.strip_edges()
	state["overrides"] = overrides
	if mark_dirty:
		state["dirty"] = true
	_selected_mesh_bake_set_current_state(state)


func _selected_mesh_bake_update_controls_from_state(state: Dictionary) -> void:
	if state.is_empty():
		return
	_selected_mesh_bake_session["updating_ui"] = true
	var profile := _selected_mesh_bake_get_profile()
	var job: Dictionary = state.get("job", {})
	var overrides: Dictionary = state.get("overrides", {})
	var allowed_modes: Array = job.get("allowed_commit_modes", [])
	if _selected_mesh_bake_preview_commit_mode_option != null:
		_selected_mesh_bake_preview_commit_mode_option.clear()
		for mode_any in allowed_modes:
			var mode := str(mode_any)
			var item_index := _selected_mesh_bake_preview_commit_mode_option.item_count
			_selected_mesh_bake_preview_commit_mode_option.add_item(_selected_mesh_bake_commit_mode_label(mode))
			_selected_mesh_bake_preview_commit_mode_option.set_item_metadata(item_index, mode)
			if mode == str(overrides.get("commit_mode", "")):
				_selected_mesh_bake_preview_commit_mode_option.select(item_index)
		if _selected_mesh_bake_preview_commit_mode_option.selected < 0 and _selected_mesh_bake_preview_commit_mode_option.item_count > 0:
			_selected_mesh_bake_preview_commit_mode_option.select(0)
		_selected_mesh_bake_preview_commit_mode_option.disabled = _selected_mesh_bake_preview_commit_mode_option.item_count <= 1
	_selected_mesh_bake_set_control_visible(_selected_mesh_bake_preview_unwrap_mode_label, _selected_mesh_bake_preview_unwrap_mode_option, _selected_mesh_bake_profile_uses_unwrap(profile))
	if _selected_mesh_bake_profile_uses_unwrap(profile) and _selected_mesh_bake_preview_unwrap_mode_option != null:
		_selected_mesh_bake_preview_unwrap_mode_option.clear()
		for mode in ["keep_existing_uv1", "box_axial", "auto_atlas"]:
			var item_index := _selected_mesh_bake_preview_unwrap_mode_option.item_count
			_selected_mesh_bake_preview_unwrap_mode_option.add_item(_selected_mesh_bake_unwrap_mode_label(mode))
			_selected_mesh_bake_preview_unwrap_mode_option.set_item_metadata(item_index, mode)
			if mode == str(overrides.get("unwrap_mode", "")):
				_selected_mesh_bake_preview_unwrap_mode_option.select(item_index)
		if _selected_mesh_bake_preview_unwrap_mode_option.selected < 0 and _selected_mesh_bake_preview_unwrap_mode_option.item_count > 0:
			_selected_mesh_bake_preview_unwrap_mode_option.select(0)
	var fallback_size_any: Variant = overrides.get("fallback_texture_size", Vector2i(1024, 1024))
	var fallback_size: Vector2i = fallback_size_any if fallback_size_any is Vector2i else Vector2i(1024, 1024)
	if _selected_mesh_bake_preview_width_spin != null:
		_selected_mesh_bake_preview_width_spin.value = fallback_size.x
	if _selected_mesh_bake_preview_height_spin != null:
		_selected_mesh_bake_preview_height_spin.value = fallback_size.y
	if _selected_mesh_bake_preview_output_scale_option != null:
		var output_scale := int(overrides.get("output_scale", 1))
		var scale_index := 0
		for item_index in range(_selected_mesh_bake_preview_output_scale_option.item_count):
			if int(_selected_mesh_bake_preview_output_scale_option.get_item_metadata(item_index)) == output_scale:
				scale_index = item_index
				break
		_selected_mesh_bake_preview_output_scale_option.select(scale_index)
	_selected_mesh_bake_set_control_visible(_selected_mesh_bake_preview_padding_label, _selected_mesh_bake_preview_padding_spin, _selected_mesh_bake_profile_uses_padding(profile))
	if _selected_mesh_bake_profile_uses_padding(profile) and _selected_mesh_bake_preview_padding_spin != null:
		_selected_mesh_bake_preview_padding_spin.value = int(overrides.get("unwrap_padding", 4))
	_selected_mesh_bake_set_control_visible(_selected_mesh_bake_preview_dilation_label, _selected_mesh_bake_preview_dilation_spin, _selected_mesh_bake_profile_uses_dilation(profile))
	if _selected_mesh_bake_profile_uses_dilation(profile) and _selected_mesh_bake_preview_dilation_spin != null:
		_selected_mesh_bake_preview_dilation_spin.value = int(overrides.get("edge_dilation_pixels", 8))
	_selected_mesh_bake_set_control_visible(_selected_mesh_bake_preview_emission_label, _selected_mesh_bake_preview_emission_check, _selected_mesh_bake_profile_uses_emission(profile))
	if _selected_mesh_bake_profile_uses_emission(profile) and _selected_mesh_bake_preview_emission_check != null:
		_selected_mesh_bake_preview_emission_check.button_pressed = bool(overrides.get("export_emission", true))
	if _selected_mesh_bake_preview_output_root_edit != null:
		_selected_mesh_bake_preview_output_root_edit.text = str(overrides.get("output_root", ""))
	_selected_mesh_bake_session["updating_ui"] = false


func _selected_mesh_bake_set_preview_texture(rect: TextureRect, image: Image) -> void:
	if rect == null:
		return
	if image == null or image.is_empty():
		rect.texture = null
		return
	rect.texture = ImageTexture.create_from_image(image)


func _kitbash_bake_make_mesh_preview_texture(mesh: Mesh) -> Texture2D:
	if mesh == null:
		return null
	var iface: EditorInterface = get_editor_interface()
	if iface == null or not iface.has_method("make_mesh_previews"):
		return null
	var previews_any: Variant = iface.call("make_mesh_previews", [mesh], 256)
	if previews_any is Array:
		var previews: Array = previews_any
		if not previews.is_empty() and previews[0] is Texture2D:
			return previews[0] as Texture2D
	return null


func _selected_mesh_bake_build_preview_summary_text(job: Dictionary, state: Dictionary, preview: Dictionary) -> String:
	var lines := PackedStringArray()
	lines.append("Job: %s" % str(job.get("label", "<unnamed>")))
	var source_path := str(job.get("source_path", "")).strip_edges()
	if not source_path.is_empty():
		lines.append("Source: %s" % source_path)
	var profile := _selected_mesh_bake_get_profile()
	var overrides: Dictionary = state.get("overrides", {})
	lines.append("Commit Target: %s" % _selected_mesh_bake_commit_mode_label(str(overrides.get("commit_mode", ""))))
	if _selected_mesh_bake_profile_uses_unwrap(profile):
		lines.append("Unwrap Mode: %s" % _selected_mesh_bake_unwrap_mode_label(str(overrides.get("unwrap_mode", ""))))
	lines.append("Output Scale: %dx" % int(overrides.get("output_scale", 1)))
	lines.append("Output Root: %s" % str(overrides.get("output_root", "")))
	lines.append("")
	for line in _selected_mesh_bake_summary_lines(preview.get("summary", {})):
		lines.append(str(line))
	var commit_summary: Dictionary = state.get("commit_summary", {})
	if not commit_summary.is_empty():
		lines.append("")
		lines.append("Last Commit")
		for line in _selected_mesh_bake_summary_lines(commit_summary):
			lines.append(str(line))
	return "\n".join(lines)


func _bake_preview_status_text(preview: Dictionary, dirty: bool, ready_text: String, rebuild_text: String) -> String:
	if dirty:
		return rebuild_text
	if bool(preview.get("ok", false)):
		if bool(preview.get("suspect", false)) or bool(preview.get("prepared_commit", {}).get("suspect", false)):
			var suspect_summary: Dictionary = preview.get("summary", {})
			var suspect_source := str(suspect_summary.get("source_target_label", "preview")).strip_edges()
			return "Preview is suspect for %s. Review the flagged channels before commit." % (suspect_source if not suspect_source.is_empty() else "preview")
		return ready_text
	var summary: Dictionary = preview.get("summary", {})
	var failure_stage := str(summary.get("failure_stage", "")).strip_edges()
	var failure_code := str(summary.get("failure_code", "")).strip_edges()
	var error_text := str(summary.get("error_text", "")).strip_edges()
	var source_label := str(summary.get("source_target_label", "")).strip_edges()
	var debug_log_path := str(preview.get("log_path", summary.get("debug_log_path", ""))).strip_edges()
	var parts := PackedStringArray(["Preview failed"])
	if not failure_code.is_empty() or not failure_stage.is_empty():
		parts[0] += " [%s/%s]" % [failure_code if not failure_code.is_empty() else "unknown", failure_stage if not failure_stage.is_empty() else "unknown"]
	if not source_label.is_empty():
		parts.append(source_label)
	if not error_text.is_empty():
		parts.append(error_text)
	if not debug_log_path.is_empty():
		parts.append("Log: %s" % debug_log_path)
	return " | ".join(parts)


func _selected_mesh_bake_refresh_current_dialog() -> void:
	if _selected_mesh_bake_session.is_empty():
		return
	var state := _selected_mesh_bake_get_current_state()
	if state.is_empty():
		return
	var states: Array = _selected_mesh_bake_session.get("states", [])
	var current_index: int = int(_selected_mesh_bake_session.get("current_index", 0))
	var job: Dictionary = state.get("job", {})
	var preview: Dictionary = state.get("preview", {})
	if _selected_mesh_bake_preview_dialog != null:
		_selected_mesh_bake_preview_dialog.title = "%s%s" % [str(_selected_mesh_bake_session.get("dialog_title", "Selected Mesh Texture Bake Preview")), str(_selected_mesh_bake_session.get("title_suffix", ""))]
	if _selected_mesh_bake_preview_job_label != null:
		var status_suffix := " (Committed)" if bool(state.get("committed", false)) else ""
		_selected_mesh_bake_preview_job_label.text = "Job %d/%d%s\n%s" % [current_index + 1, states.size(), status_suffix, str(job.get("label", ""))]
	if _selected_mesh_bake_preview_status_label != null:
		_selected_mesh_bake_preview_status_label.text = _bake_preview_status_text(
			preview,
			bool(state.get("dirty", false)),
			"Preview ready. Commit will serialize the current preview exactly as shown.",
			"Preview needs rebuild before the images and summary match the current controls."
		)
	if _selected_mesh_bake_preview_prev_button != null:
		_selected_mesh_bake_preview_prev_button.disabled = current_index <= 0
	if _selected_mesh_bake_preview_next_button != null:
		_selected_mesh_bake_preview_next_button.disabled = current_index >= states.size() - 1
	var sample_preview: Dictionary = preview.get("sample_preview", {})
	_selected_mesh_bake_set_preview_texture(_selected_mesh_bake_preview_uv_rect, sample_preview.get("uv_template_image", null))
	_selected_mesh_bake_set_preview_texture(_selected_mesh_bake_preview_albedo_rect, sample_preview.get("albedo_image", null))
	_selected_mesh_bake_set_preview_texture(_selected_mesh_bake_preview_normal_rect, sample_preview.get("normal_image", null))
	_selected_mesh_bake_set_preview_texture(_selected_mesh_bake_preview_orm_rect, sample_preview.get("orm_image", null))
	_selected_mesh_bake_set_preview_texture(_selected_mesh_bake_preview_emission_rect, sample_preview.get("emission_image", null))
	_selected_mesh_bake_set_preview_texture(_selected_mesh_bake_preview_blend_rect, sample_preview.get("blend_image", null))
	if _selected_mesh_bake_preview_summary_text != null:
		_selected_mesh_bake_preview_summary_text.text = _selected_mesh_bake_build_preview_summary_text(job, state, preview)


func _selected_mesh_bake_rebuild_current_preview() -> void:
	if _selected_mesh_bake_session.is_empty():
		return
	var state := _selected_mesh_bake_get_current_state()
	if state.is_empty():
		return
	var baker_any: Variant = _selected_mesh_bake_session.get("baker", null)
	if not (baker_any is Object):
		return
	var job: Dictionary = state.get("job", {})
	var overrides: Dictionary = state.get("overrides", {})
	var preview_any: Variant = (baker_any as Object).call("build_preview", job, overrides)
	if preview_any is Dictionary:
		state["preview"] = preview_any
	else:
		state["preview"] = {"ok": false, "summary": {"lines": PackedStringArray(["[FAIL] Preview builder did not return a Dictionary."]), "failed": 1}}
	state["dirty"] = false
	_selected_mesh_bake_set_current_state(state)
	_selected_mesh_bake_refresh_current_dialog()


func _selected_mesh_bake_show_preview_job(index: int, rebuild: bool) -> void:
	if _selected_mesh_bake_session.is_empty():
		return
	var states: Array = _selected_mesh_bake_session.get("states", [])
	if index < 0 or index >= states.size():
		return
	_selected_mesh_bake_session["current_index"] = index
	var state: Dictionary = states[index]
	_selected_mesh_bake_update_controls_from_state(state)
	var preview_state: Dictionary = state.get("preview", {})
	if rebuild or preview_state.is_empty():
		_selected_mesh_bake_rebuild_current_preview()
	else:
		_selected_mesh_bake_refresh_current_dialog()


func _selected_mesh_bake_finish_session(show_summary: bool) -> void:
	if _selected_mesh_bake_session.is_empty():
		return
	var title_suffix := str(_selected_mesh_bake_session.get("title_suffix", ""))
	var summary_lines := PackedStringArray()
	var analysis_summary: Dictionary = _selected_mesh_bake_session.get("analysis_summary", {})
	summary_lines.append_array(_selected_mesh_bake_summary_lines(analysis_summary))
	var commit_log_lines: PackedStringArray = _selected_mesh_bake_session.get("commit_log_lines", PackedStringArray())
	if not commit_log_lines.is_empty():
		if not summary_lines.is_empty():
			summary_lines.append("")
		summary_lines.append("Commit Results")
		summary_lines.append_array(commit_log_lines)
	_selected_mesh_bake_session.clear()
	if show_summary and not summary_lines.is_empty():
		_show_tool_log(title_suffix, "\n".join(summary_lines))


func _selected_mesh_bake_select_adjacent(delta: int) -> void:
	if _selected_mesh_bake_session.is_empty():
		return
	_selected_mesh_bake_capture_current_state_from_controls(true)
	var states: Array = _selected_mesh_bake_session.get("states", [])
	var current_index: int = int(_selected_mesh_bake_session.get("current_index", 0))
	var next_index := clampi(current_index + delta, 0, maxi(states.size() - 1, 0))
	if next_index == current_index:
		_selected_mesh_bake_refresh_current_dialog()
		return
	_selected_mesh_bake_show_preview_job(next_index, false)


func _selected_mesh_bake_find_next_uncommitted() -> int:
	if _selected_mesh_bake_session.is_empty():
		return -1
	var states: Array = _selected_mesh_bake_session.get("states", [])
	for index in range(states.size()):
		var state: Dictionary = states[index]
		if not bool(state.get("committed", false)):
			return index
	return -1


func _on_selected_mesh_bake_preview_control_changed(_value: Variant = null) -> void:
	if _selected_mesh_bake_session.is_empty() or bool(_selected_mesh_bake_session.get("updating_ui", false)):
		return
	_selected_mesh_bake_capture_current_state_from_controls(true)
	_selected_mesh_bake_refresh_current_dialog()


func _on_selected_mesh_bake_preview_output_root_changed(_text: String) -> void:
	if _selected_mesh_bake_session.is_empty() or bool(_selected_mesh_bake_session.get("updating_ui", false)):
		return
	_selected_mesh_bake_capture_current_state_from_controls(true)
	var state := _selected_mesh_bake_get_current_state()
	if state.is_empty():
		return
	state["custom_output_root"] = true
	_selected_mesh_bake_set_current_state(state)
	_selected_mesh_bake_refresh_current_dialog()


func _on_selected_mesh_bake_preview_commit_mode_selected(_index: int) -> void:
	if _selected_mesh_bake_session.is_empty() or bool(_selected_mesh_bake_session.get("updating_ui", false)):
		return
	_selected_mesh_bake_capture_current_state_from_controls(true)
	var state := _selected_mesh_bake_get_current_state()
	if state.is_empty():
		return
	var overrides: Dictionary = state.get("overrides", {}).duplicate(true)
	var selected_mode := str(_selected_mesh_bake_preview_commit_mode_option.get_item_metadata(_selected_mesh_bake_preview_commit_mode_option.selected))
	overrides["commit_mode"] = selected_mode
	if not bool(state.get("custom_output_root", false)):
		overrides["output_root"] = _selected_mesh_bake_default_output_root(state.get("job", {}), selected_mode)
		_selected_mesh_bake_session["updating_ui"] = true
		if _selected_mesh_bake_preview_output_root_edit != null:
			_selected_mesh_bake_preview_output_root_edit.text = str(overrides.get("output_root", ""))
		_selected_mesh_bake_session["updating_ui"] = false
	state["overrides"] = overrides
	state["dirty"] = true
	_selected_mesh_bake_set_current_state(state)
	_selected_mesh_bake_refresh_current_dialog()


func _on_selected_mesh_bake_preview_previous_pressed() -> void:
	_selected_mesh_bake_select_adjacent(-1)


func _on_selected_mesh_bake_preview_next_pressed() -> void:
	_selected_mesh_bake_select_adjacent(1)


func _on_selected_mesh_bake_preview_rebuild_pressed() -> void:
	_selected_mesh_bake_capture_current_state_from_controls(false)
	_selected_mesh_bake_rebuild_current_preview()


func _on_selected_mesh_bake_preview_confirmed() -> void:
	if _selected_mesh_bake_session.is_empty():
		return
	_selected_mesh_bake_capture_current_state_from_controls(false)
	var state := _selected_mesh_bake_get_current_state()
	if state.is_empty():
		return
	var current_preview: Dictionary = state.get("preview", {})
	if bool(state.get("dirty", false)) or not bool(current_preview.get("ok", false)):
		_selected_mesh_bake_rebuild_current_preview()
		state = _selected_mesh_bake_get_current_state()
	var preview: Dictionary = state.get("preview", {})
	if not bool(preview.get("ok", false)):
		call_deferred("_reopen_selected_mesh_bake_preview_dialog")
		return
	var baker_any: Variant = _selected_mesh_bake_session.get("baker", null)
	if not (baker_any is Object):
		call_deferred("_reopen_selected_mesh_bake_preview_dialog")
		return
	var commit_summary_any: Variant = (baker_any as Object).call("commit_preview", preview, get_undo_redo(), get_editor_interface())
	var commit_summary: Dictionary = commit_summary_any if commit_summary_any is Dictionary else {}
	state["commit_summary"] = commit_summary
	state["committed"] = bool(commit_summary.get("ok", false))
	_selected_mesh_bake_set_current_state(state)
	var commit_lines: PackedStringArray = _selected_mesh_bake_session.get("commit_log_lines", PackedStringArray())
	commit_lines.append("Job: %s" % str(state.get("job", {}).get("label", "")))
	commit_lines.append_array(_selected_mesh_bake_summary_lines(commit_summary))
	commit_lines.append("")
	_selected_mesh_bake_session["commit_log_lines"] = commit_lines
	var created_paths_any: Variant = commit_summary.get("created_paths", PackedStringArray())
	if created_paths_any is PackedStringArray and not (created_paths_any as PackedStringArray).is_empty():
		_request_filesystem_refresh()
	var next_index := _selected_mesh_bake_find_next_uncommitted()
	if next_index < 0:
		call_deferred("_selected_mesh_bake_finish_session", true)
		return
	_selected_mesh_bake_session["current_index"] = next_index
	call_deferred("_reopen_selected_mesh_bake_preview_dialog")


func _reopen_selected_mesh_bake_preview_dialog() -> void:
	if _selected_mesh_bake_session.is_empty() or not is_instance_valid(_selected_mesh_bake_preview_dialog):
		return
	_selected_mesh_bake_show_preview_job(int(_selected_mesh_bake_session.get("current_index", 0)), false)
	_popup_window_fit_screen(_selected_mesh_bake_preview_dialog, Vector2i(1180, 860), Vector2i(900, 680))


func _on_selected_mesh_bake_preview_canceled() -> void:
	_selected_mesh_bake_finish_session(true)


func _show_kitbash_bake_summary(title_suffix: String, summary: Dictionary) -> void:
	var lines := _selected_mesh_bake_summary_lines(summary)
	if lines.is_empty():
		return
	_show_tool_log(title_suffix, "\n".join(lines))


func _open_kitbash_bake_preview_session(title_suffix: String, baker: KitbashCompositeBaker, analysis: Dictionary, base_options: Dictionary) -> void:
	if not bool(analysis.get("ok", false)):
		_show_kitbash_bake_summary(title_suffix, analysis.get("summary", {}))
		return
	var jobs: Array = analysis.get("jobs", [])
	if jobs.is_empty():
		_show_kitbash_bake_summary(title_suffix, analysis.get("summary", {}))
		return
	if not is_instance_valid(_kitbash_bake_preview_dialog):
		_build_kitbash_bake_preview_dialog()
	if not is_instance_valid(_kitbash_bake_preview_dialog):
		push_warning("Densetsu Suite: Failed to build the kitbash bake preview dialog.")
		return
	_kitbash_bake_session = {
		"title_suffix": title_suffix,
		"baker": baker,
		"analysis_summary": analysis.get("summary", {}),
		"job": jobs[0],
		"overrides": base_options.duplicate(true),
		"preview": {},
		"commit_summary": {},
		"armorpaint_summary": {},
		"pending_operation": {},
		"dirty": true,
		"committed": false,
		"updating_ui": false,
	}
	_kitbash_bake_update_controls_from_session()
	_kitbash_bake_refresh_current_dialog()
	_popup_window_fit_screen(_kitbash_bake_preview_dialog, Vector2i(1220, 880), Vector2i(920, 700))


func _kitbash_bake_capture_current_state_from_controls(mark_dirty: bool) -> void:
	if _kitbash_bake_session.is_empty() or bool(_kitbash_bake_session.get("updating_ui", false)):
		return
	var overrides: Dictionary = _kitbash_bake_session.get("overrides", {}).duplicate(true)
	if _kitbash_bake_preview_preview_size_spin != null:
		overrides["preview_atlas_size"] = int(_kitbash_bake_preview_preview_size_spin.value)
	if _kitbash_bake_preview_final_size_spin != null:
		overrides["final_atlas_size"] = int(_kitbash_bake_preview_final_size_spin.value)
	if _kitbash_bake_preview_padding_spin != null:
		overrides["unwrap_padding"] = int(_kitbash_bake_preview_padding_spin.value)
	if _kitbash_bake_preview_margin_spin != null:
		overrides["bake_margin"] = int(_kitbash_bake_preview_margin_spin.value)
	if _kitbash_bake_preview_packing_option != null and _kitbash_bake_preview_packing_option.selected >= 0:
		overrides["packing_algorithm"] = str(_kitbash_bake_preview_packing_option.get_item_metadata(_kitbash_bake_preview_packing_option.selected))
	if _kitbash_bake_preview_collapse_shared_check != null:
		overrides["collapse_shared_materials"] = _kitbash_bake_preview_collapse_shared_check.button_pressed
	if _kitbash_bake_preview_preserve_groups_check != null:
		overrides["preserve_material_groups"] = _kitbash_bake_preview_preserve_groups_check.button_pressed
	if _kitbash_bake_preview_emission_check != null:
		overrides["export_emission"] = _kitbash_bake_preview_emission_check.button_pressed
	if _kitbash_bake_preview_collision_check != null:
		overrides["generate_trimesh_collision"] = _kitbash_bake_preview_collision_check.button_pressed
	if _kitbash_bake_preview_instantiate_check != null:
		overrides["instantiate_baked_prefab"] = _kitbash_bake_preview_instantiate_check.button_pressed
	if _kitbash_bake_preview_output_root_edit != null:
		overrides["output_root"] = _kitbash_bake_preview_output_root_edit.text.strip_edges()
	_kitbash_bake_session["overrides"] = overrides
	if mark_dirty:
		_kitbash_bake_session["dirty"] = true
		_kitbash_bake_session["committed"] = false
		_kitbash_bake_session["commit_summary"] = {}
		_kitbash_bake_session["armorpaint_summary"] = {}


func _kitbash_bake_update_controls_from_session() -> void:
	if _kitbash_bake_session.is_empty():
		return
	var overrides: Dictionary = _kitbash_bake_session.get("overrides", {})
	_kitbash_bake_session["updating_ui"] = true
	if _kitbash_bake_preview_preview_size_spin != null:
		_kitbash_bake_preview_preview_size_spin.value = int(overrides.get("preview_atlas_size", kitbash_bake_preview_atlas_size))
	if _kitbash_bake_preview_final_size_spin != null:
		_kitbash_bake_preview_final_size_spin.value = int(overrides.get("final_atlas_size", kitbash_bake_final_atlas_size))
	if _kitbash_bake_preview_padding_spin != null:
		_kitbash_bake_preview_padding_spin.value = int(overrides.get("unwrap_padding", kitbash_bake_unwrap_padding))
	if _kitbash_bake_preview_margin_spin != null:
		_kitbash_bake_preview_margin_spin.value = int(overrides.get("bake_margin", kitbash_bake_margin))
	if _kitbash_bake_preview_packing_option != null:
		var desired_packing := str(overrides.get("packing_algorithm", kitbash_bake_packing_algorithm))
		for item_index in range(_kitbash_bake_preview_packing_option.item_count):
			if str(_kitbash_bake_preview_packing_option.get_item_metadata(item_index)) == desired_packing:
				_kitbash_bake_preview_packing_option.select(item_index)
				break
		if _kitbash_bake_preview_packing_option.selected < 0 and _kitbash_bake_preview_packing_option.item_count > 0:
			_kitbash_bake_preview_packing_option.select(0)
	if _kitbash_bake_preview_collapse_shared_check != null:
		_kitbash_bake_preview_collapse_shared_check.button_pressed = bool(overrides.get("collapse_shared_materials", kitbash_bake_collapse_shared_materials))
	if _kitbash_bake_preview_preserve_groups_check != null:
		_kitbash_bake_preview_preserve_groups_check.button_pressed = bool(overrides.get("preserve_material_groups", kitbash_bake_preserve_material_groups))
	if _kitbash_bake_preview_emission_check != null:
		_kitbash_bake_preview_emission_check.button_pressed = bool(overrides.get("export_emission", kitbash_bake_export_emission))
	if _kitbash_bake_preview_collision_check != null:
		_kitbash_bake_preview_collision_check.button_pressed = bool(overrides.get("generate_trimesh_collision", kitbash_bake_generate_trimesh_collision))
	if _kitbash_bake_preview_instantiate_check != null:
		_kitbash_bake_preview_instantiate_check.button_pressed = bool(overrides.get("instantiate_baked_prefab", kitbash_bake_instantiate_baked_prefab))
	if _kitbash_bake_preview_output_root_edit != null:
		_kitbash_bake_preview_output_root_edit.text = str(overrides.get("output_root", kitbash_bake_output_root))
	_kitbash_bake_session["updating_ui"] = false


func _kitbash_bake_build_preview_summary_text() -> String:
	if _kitbash_bake_session.is_empty():
		return ""
	var lines := PackedStringArray()
	var job: Dictionary = _kitbash_bake_session.get("job", {})
	var overrides: Dictionary = _kitbash_bake_session.get("overrides", {})
	var preview: Dictionary = _kitbash_bake_session.get("preview", {})
	var commit_summary: Dictionary = _kitbash_bake_session.get("commit_summary", {})
	var pending: Dictionary = _kitbash_bake_session.get("pending_operation", {})
	var debug_log_path := str(pending.get("log_path", ""))
	if debug_log_path.is_empty():
		debug_log_path = str(preview.get("log_path", ""))
	lines.append("Job: %s" % str(job.get("label", "")))
	lines.append("Output Root: %s" % str(overrides.get("output_root", "")))
	if not debug_log_path.is_empty():
		lines.append("Debug Log: %s" % debug_log_path)
	lines.append("Preview Atlas: %d" % int(overrides.get("preview_atlas_size", kitbash_bake_preview_atlas_size)))
	lines.append("Final Atlas: %d" % int(overrides.get("final_atlas_size", kitbash_bake_final_atlas_size)))
	lines.append("UV Padding: %d" % int(overrides.get("unwrap_padding", kitbash_bake_unwrap_padding)))
	lines.append("Bake Margin: %d" % int(overrides.get("bake_margin", kitbash_bake_margin)))
	lines.append("Packing: %s" % str(overrides.get("packing_algorithm", kitbash_bake_packing_algorithm)))
	lines.append("Collapse Shared Materials: %s" % ("Yes" if bool(overrides.get("collapse_shared_materials", kitbash_bake_collapse_shared_materials)) else "No"))
	lines.append("Keep Material Groups: %s" % ("Yes" if bool(overrides.get("preserve_material_groups", kitbash_bake_preserve_material_groups)) else "No"))
	if not pending.is_empty():
		lines.append("Progress: %s" % _kitbash_bake_pending_progress_text(pending))
	lines.append("")
	for line in _selected_mesh_bake_summary_lines(preview.get("summary", {})):
		lines.append(str(line))
	if not commit_summary.is_empty():
		lines.append("")
		lines.append("Commit Result")
		for line in _selected_mesh_bake_summary_lines(commit_summary):
			lines.append(str(line))
	var armorpaint_summary: Dictionary = _kitbash_bake_session.get("armorpaint_summary", {})
	if not armorpaint_summary.is_empty():
		lines.append("")
		lines.append("ArmorPaint")
		for line in _selected_mesh_bake_summary_lines(armorpaint_summary):
			lines.append(str(line))
	return "\n".join(lines)


func _kitbash_bake_pending_progress_text(pending: Dictionary) -> String:
	var progress: Dictionary = pending.get("progress", {})
	var kind := str(pending.get("kind", "preview"))
	var default_label := "Starting %s bake..." % kind
	if progress.is_empty():
		var elapsed_msec := maxi(Time.get_ticks_msec() - int(pending.get("started_at_msec", Time.get_ticks_msec())), 0)
		return "%s (%s elapsed)" % [default_label, _kitbash_bake_format_elapsed_msec(elapsed_msec)]
	var message := str(progress.get("message", "")).strip_edges()
	if message.is_empty():
		message = default_label
	var percent_text := ""
	if progress.has("percent"):
		percent_text = " (%d%%)" % int(round(float(progress.get("percent", 0.0))))
	var elapsed_msec := maxi(Time.get_ticks_msec() - int(pending.get("started_at_msec", Time.get_ticks_msec())), 0)
	return "%s%s - %s elapsed" % [message, percent_text, _kitbash_bake_format_elapsed_msec(elapsed_msec)]


func _kitbash_bake_format_elapsed_msec(value: int) -> String:
	var total_seconds := maxi(int(floor(float(value) / 1000.0)), 0)
	var minutes := int(total_seconds / 60)
	var seconds := int(total_seconds % 60)
	return "%02d:%02d" % [minutes, seconds]


func _kitbash_bake_refresh_current_dialog() -> void:
	if _kitbash_bake_session.is_empty():
		return
	var job: Dictionary = _kitbash_bake_session.get("job", {})
	var preview: Dictionary = _kitbash_bake_session.get("preview", {})
	var dirty: bool = bool(_kitbash_bake_session.get("dirty", true))
	var committed: bool = bool(_kitbash_bake_session.get("committed", false))
	var pending: Dictionary = _kitbash_bake_session.get("pending_operation", {})
	if _kitbash_bake_preview_dialog != null:
		_kitbash_bake_preview_dialog.title = "Kitbash Composite Bake Preview%s" % str(_kitbash_bake_session.get("title_suffix", ""))
		var ok_button := _kitbash_bake_preview_dialog.get_ok_button()
		if ok_button != null:
			ok_button.disabled = not pending.is_empty()
	if _kitbash_bake_preview_root_label != null:
		var scene_path := str(job.get("scene_path", ""))
		_kitbash_bake_preview_root_label.text = "Selected Root: %s\nScene: %s" % [str(job.get("label", "")), scene_path if not scene_path.is_empty() else "<unsaved>"]
	if _kitbash_bake_preview_status_label != null:
		if not pending.is_empty():
			_kitbash_bake_preview_status_label.text = _kitbash_bake_pending_progress_text(pending)
		else:
			_kitbash_bake_preview_status_label.text = _bake_preview_status_text(
				preview,
				dirty,
				"Preview ready. Commit will write GLB, OBJ, maps, runtime material, and prefab outputs.",
				"Preview needs rebuild before commit. The Blender bake will rerun with the current controls."
			)
	if _kitbash_bake_preview_armorpaint_button != null:
		var armorpaint_exe := str(_kitbash_bake_session.get("overrides", {}).get("armorpaint_exe", kitbash_bake_armorpaint_exe)).strip_edges()
		_kitbash_bake_preview_armorpaint_button.disabled = not committed or armorpaint_exe.is_empty() or not pending.is_empty()
	if _kitbash_bake_preview_rebuild_button != null:
		_kitbash_bake_preview_rebuild_button.disabled = not pending.is_empty()
	var sample_preview: Dictionary = preview.get("sample_preview", {})
	if _kitbash_bake_preview_source_mesh_rect != null:
		_kitbash_bake_preview_source_mesh_rect.texture = _kitbash_bake_make_mesh_preview_texture(sample_preview.get("source_mesh", null))
	if _kitbash_bake_preview_baked_mesh_rect != null:
		_kitbash_bake_preview_baked_mesh_rect.texture = _kitbash_bake_make_mesh_preview_texture(sample_preview.get("baked_mesh", null))
	_selected_mesh_bake_set_preview_texture(_kitbash_bake_preview_uv_rect, sample_preview.get("uv_template_image", null))
	_selected_mesh_bake_set_preview_texture(_kitbash_bake_preview_albedo_rect, sample_preview.get("albedo_image", null))
	_selected_mesh_bake_set_preview_texture(_kitbash_bake_preview_normal_rect, sample_preview.get("normal_image", null))
	_selected_mesh_bake_set_preview_texture(_kitbash_bake_preview_orm_rect, sample_preview.get("orm_image", null))
	_selected_mesh_bake_set_preview_texture(_kitbash_bake_preview_material_id_rect, sample_preview.get("material_id_image", null))
	_selected_mesh_bake_set_preview_texture(_kitbash_bake_preview_emission_rect, sample_preview.get("emission_image", null))
	if _kitbash_bake_preview_summary_text != null:
		_kitbash_bake_preview_summary_text.text = _kitbash_bake_build_preview_summary_text()


func _kitbash_bake_rebuild_preview() -> void:
	if _kitbash_bake_session.is_empty():
		return
	var baker: KitbashCompositeBaker = _kitbash_bake_session.get("baker", null)
	if baker == null:
		return
	var pending: Dictionary = _kitbash_bake_session.get("pending_operation", {})
	if not pending.is_empty():
		return
	_kitbash_bake_session["preview"] = {
		"ok": false,
		"summary": {},
	}
	_kitbash_bake_session["pending_operation"] = {
		"kind": "prepare_preview",
		"progress": {"message": "Preparing Godot snapshot and source material descriptors", "percent": 0.0},
		"started_at_msec": Time.get_ticks_msec(),
		"last_ui_refresh_msec": Time.get_ticks_msec(),
	}
	_kitbash_bake_session["dirty"] = false
	_kitbash_bake_session["committed"] = false
	_kitbash_bake_session["commit_summary"] = {}
	_kitbash_bake_session["armorpaint_summary"] = {}
	var job: Dictionary = _kitbash_bake_session.get("job", {})
	var overrides: Dictionary = _kitbash_bake_session.get("overrides", {})
	var prepare_start := baker.start_prepare_preview_job(job, overrides)
	if not bool(prepare_start.get("ok", false)):
		_kitbash_bake_session["preview"] = {
			"ok": false,
			"summary": prepare_start.get("summary", {}),
		}
		_kitbash_bake_session["pending_operation"] = {}
		_kitbash_bake_refresh_current_dialog()
		return
	_kitbash_bake_session["preview"] = {
		"ok": false,
		"summary": prepare_start.get("state", {}).get("summary", {}),
		"log_path": str(prepare_start.get("log_path", "")),
	}
	_kitbash_bake_session["pending_operation"] = {
		"kind": "prepare_preview",
		"prepare_state": prepare_start.get("state", {}),
		"progress": prepare_start.get("progress", {}),
		"log_path": str(prepare_start.get("log_path", "")),
		"started_at_msec": Time.get_ticks_msec(),
		"last_ui_refresh_msec": Time.get_ticks_msec(),
	}
	set_process(true)
	_kitbash_bake_refresh_current_dialog()


func _kitbash_bake_poll_pending_operation() -> void:
	if _kitbash_bake_session.is_empty():
		return
	var pending: Dictionary = _kitbash_bake_session.get("pending_operation", {})
	if pending.is_empty():
		return
	var baker: KitbashCompositeBaker = _kitbash_bake_session.get("baker", null)
	if baker == null:
		_kitbash_bake_session["pending_operation"] = {}
		_kitbash_bake_refresh_current_dialog()
		return
	if str(pending.get("kind", "")) == "prepare_preview":
		var prepare_result := baker.poll_prepare_preview_job(pending.get("prepare_state", {}))
		var prepare_progress: Dictionary = prepare_result.get("progress", {})
		if not prepare_progress.is_empty():
			pending["progress"] = prepare_progress
		var prepare_state_summary: Dictionary = prepare_result.get("state", {}).get("summary", pending.get("prepare_state", {}).get("summary", {}))
		_kitbash_bake_session["preview"] = {
			"ok": false,
			"summary": prepare_state_summary,
			"log_path": str(pending.get("log_path", "")),
		}
		if bool(prepare_result.get("done", false)):
			if bool(prepare_result.get("ok", false)):
				var prepared_preview: Dictionary = prepare_result.get("prepared_preview", {})
				_kitbash_bake_session["preview"] = {
					"ok": false,
					"summary": prepared_preview.get("summary", {}),
				}
				_kitbash_bake_session["pending_operation"] = {
					"kind": "preview",
					"prepared_preview": prepared_preview,
					"launch": prepared_preview.get("launch", {}),
					"progress": {},
					"log_path": str(prepared_preview.get("log_path", "")),
					"started_at_msec": Time.get_ticks_msec(),
					"last_ui_refresh_msec": Time.get_ticks_msec(),
				}
			else:
				_kitbash_bake_session["preview"] = {
					"ok": false,
					"summary": prepare_result.get("summary", {}),
				}
				_kitbash_bake_session["pending_operation"] = {}
			_kitbash_bake_refresh_current_dialog()
			return
		pending["prepare_state"] = prepare_result.get("state", pending.get("prepare_state", {}))
		pending["last_ui_refresh_msec"] = Time.get_ticks_msec()
		_kitbash_bake_session["pending_operation"] = pending
		_kitbash_bake_refresh_current_dialog()
		return
	var run_result := baker.poll_pipeline(pending.get("launch", {}))
	if not bool(run_result.get("done", false)):
		var current_progress: Dictionary = run_result.get("progress", {})
		if current_progress != pending.get("progress", {}):
			pending["progress"] = current_progress
			pending["last_ui_refresh_msec"] = Time.get_ticks_msec()
			_kitbash_bake_session["pending_operation"] = pending
			_kitbash_bake_refresh_current_dialog()
		elif (Time.get_ticks_msec() - int(pending.get("last_ui_refresh_msec", 0))) >= 1000:
			pending["last_ui_refresh_msec"] = Time.get_ticks_msec()
			_kitbash_bake_session["pending_operation"] = pending
			_kitbash_bake_refresh_current_dialog()
		return
	match str(pending.get("kind", "")):
		"preview":
			_kitbash_bake_session["preview"] = baker.finalize_preview_launch(pending.get("prepared_preview", {}), run_result)
			_kitbash_bake_session["committed"] = false
			_kitbash_bake_session["commit_summary"] = {}
			_kitbash_bake_session["armorpaint_summary"] = {}
		"commit":
			var commit_summary := baker.finalize_commit_job(pending.get("prepared", {}), run_result, get_editor_interface(), get_undo_redo())
			_kitbash_bake_session["commit_summary"] = commit_summary
			_kitbash_bake_session["committed"] = bool(commit_summary.get("ok", false))
	_kitbash_bake_session["pending_operation"] = {}
	_kitbash_bake_refresh_current_dialog()


func _kitbash_bake_finish_session(show_summary: bool) -> void:
	if _kitbash_bake_session.is_empty():
		return
	var title_suffix := str(_kitbash_bake_session.get("title_suffix", ""))
	var summary_lines := PackedStringArray()
	summary_lines.append_array(_selected_mesh_bake_summary_lines(_kitbash_bake_session.get("analysis_summary", {})))
	var preview: Dictionary = _kitbash_bake_session.get("preview", {})
	if not preview.is_empty():
		summary_lines.append("")
		summary_lines.append_array(_selected_mesh_bake_summary_lines(preview.get("summary", {})))
	var commit_summary: Dictionary = _kitbash_bake_session.get("commit_summary", {})
	if not commit_summary.is_empty():
		summary_lines.append("")
		summary_lines.append_array(_selected_mesh_bake_summary_lines(commit_summary))
	_kitbash_bake_session.clear()
	if is_instance_valid(_kitbash_bake_preview_dialog):
		_kitbash_bake_preview_dialog.hide()
	if show_summary and not summary_lines.is_empty():
		_show_tool_log(title_suffix, "\n".join(summary_lines))


func _on_kitbash_bake_preview_control_changed(_value: Variant = null) -> void:
	if _kitbash_bake_session.is_empty() or bool(_kitbash_bake_session.get("updating_ui", false)):
		return
	_kitbash_bake_capture_current_state_from_controls(true)
	_kitbash_bake_refresh_current_dialog()


func _on_kitbash_bake_preview_output_root_changed(_text: String) -> void:
	if _kitbash_bake_session.is_empty() or bool(_kitbash_bake_session.get("updating_ui", false)):
		return
	_kitbash_bake_capture_current_state_from_controls(true)
	_kitbash_bake_refresh_current_dialog()


func _on_kitbash_bake_preview_rebuild_pressed() -> void:
	var pending_any: Variant = _kitbash_bake_session.get("pending_operation", {})
	if pending_any is Dictionary and not (pending_any as Dictionary).is_empty():
		return
	_kitbash_bake_capture_current_state_from_controls(false)
	_kitbash_bake_rebuild_preview()


func _on_kitbash_bake_preview_confirmed() -> void:
	if _kitbash_bake_session.is_empty():
		return
	var pending_any: Variant = _kitbash_bake_session.get("pending_operation", {})
	if pending_any is Dictionary and not (pending_any as Dictionary).is_empty():
		call_deferred("_reopen_kitbash_bake_preview_dialog")
		return
	_kitbash_bake_capture_current_state_from_controls(false)
	if bool(_kitbash_bake_session.get("dirty", true)) or not bool(_kitbash_bake_session.get("preview", {}).get("ok", false)):
		_kitbash_bake_rebuild_preview()
		call_deferred("_reopen_kitbash_bake_preview_dialog")
		return
	if not bool(_kitbash_bake_session.get("preview", {}).get("ok", false)):
		call_deferred("_reopen_kitbash_bake_preview_dialog")
		return
	var baker: KitbashCompositeBaker = _kitbash_bake_session.get("baker", null)
	if baker == null:
		call_deferred("_reopen_kitbash_bake_preview_dialog")
		return
	var commit_start := baker.start_commit_job(_kitbash_bake_session.get("preview", {}))
	if not bool(commit_start.get("ok", false)):
		_kitbash_bake_session["commit_summary"] = commit_start.get("summary", {})
		_kitbash_bake_session["committed"] = false
	elif bool(commit_start.get("done", false)):
		var commit_summary := baker.finalize_commit_job(commit_start.get("prepared", {}), commit_start.get("run_result", {}), get_editor_interface(), get_undo_redo())
		_kitbash_bake_session["commit_summary"] = commit_summary
		_kitbash_bake_session["committed"] = bool(commit_summary.get("ok", false))
	else:
		_kitbash_bake_session["pending_operation"] = {
			"kind": "commit",
			"prepared": commit_start.get("prepared", {}),
			"launch": commit_start.get("launch", {}),
			"progress": {},
			"log_path": str(commit_start.get("prepared", {}).get("log_path", "")),
			"started_at_msec": Time.get_ticks_msec(),
			"last_ui_refresh_msec": Time.get_ticks_msec(),
		}
		set_process(true)
	_kitbash_bake_refresh_current_dialog()
	call_deferred("_reopen_kitbash_bake_preview_dialog")


func _reopen_kitbash_bake_preview_dialog() -> void:
	if _kitbash_bake_session.is_empty() or not is_instance_valid(_kitbash_bake_preview_dialog):
		return
	_kitbash_bake_refresh_current_dialog()
	_popup_window_fit_screen(_kitbash_bake_preview_dialog, Vector2i(1220, 880), Vector2i(920, 700))


func _on_kitbash_bake_preview_canceled() -> void:
	_kitbash_bake_finish_session(true)


func _on_kitbash_bake_preview_armorpaint_pressed() -> void:
	if _kitbash_bake_session.is_empty():
		return
	var baker: KitbashCompositeBaker = _kitbash_bake_session.get("baker", null)
	if baker == null:
		return
	var commit_summary: Dictionary = _kitbash_bake_session.get("commit_summary", {})
	if commit_summary.is_empty():
		return
	var armorpaint_exe := str(_kitbash_bake_session.get("overrides", {}).get("armorpaint_exe", kitbash_bake_armorpaint_exe))
	var handoff_summary := baker.open_in_armorpaint(commit_summary, armorpaint_exe)
	_kitbash_bake_session["armorpaint_summary"] = handoff_summary
	_kitbash_bake_refresh_current_dialog()


func _run_selected_static_pbr_mesh_bake() -> void:
	var selected_nodes: Array[Node3D] = _get_selected_scene_mesh_instances()
	if selected_nodes.is_empty():
		push_warning("Densetsu Suite: Select one or more mesh-compatible scene nodes first.")
		return
	var baker: SelectedMeshTextureBaker = SELECTED_MESH_TEXTURE_BAKER_SCRIPT.new()
	var options := _build_selected_mesh_bake_options()
	var analysis := baker.analyze_scene_nodes(self, selected_nodes, options)
	_open_selected_mesh_bake_preview_session(" - Selected Static PBR Mesh Bake", baker, analysis, options)


func _run_selected_filesystem_mesh_asset_bake() -> void:
	var selected_paths: PackedStringArray = _get_filesystem_selection()
	if selected_paths.is_empty():
		push_warning("Densetsu Suite: Select one or more mesh or scene assets in the FileSystem dock first.")
		return
	var baker: SelectedMeshTextureBaker = SELECTED_MESH_TEXTURE_BAKER_SCRIPT.new()
	var options := _build_selected_mesh_bake_options()
	var analysis := baker.analyze_filesystem_paths(selected_paths, options)
	_open_selected_mesh_bake_preview_session(" - Selected FileSystem Mesh Bake", baker, analysis, options)


func _run_selected_kitbash_composite_bake() -> void:
	var selected_roots: Array[Node3D] = _get_selected_scene_nodes_3d()
	if selected_roots.is_empty():
		push_warning("Densetsu Suite: Select exactly one Node3D root in the edited scene first.")
		return
	if selected_roots.size() > 1:
		push_warning("Densetsu Suite: Select only one Node3D root for the kitbash composite bake.")
		return
	var baker: KitbashCompositeBaker = KITBASH_COMPOSITE_BAKER_SCRIPT.new()
	var options := _build_kitbash_bake_options()
	var analysis := baker.analyze_selected_root(self, selected_roots[0], options)
	_open_kitbash_bake_preview_session(" - Selected Kitbash Composite Bake", baker, analysis, options)


func _get_environment_control_bake_output_dir(root: Node3D) -> String:
	var scene_path := _get_current_edited_scene_path().strip_edges()
	var scene_name := "unsaved_scene"
	if not scene_path.is_empty():
		scene_name = scene_path.get_file().get_basename()
	var root_name := "root"
	if root != null and not root.name.strip_edges().is_empty():
		root_name = root.name.strip_edges()
	return environment_control_bake_output_root.path_join(_sanitize_bake_name("%s_%s" % [scene_name, root_name]))


func _run_environment_control_map_bake(selected_only: bool) -> void:
	var scene_root: Node = get_editor_interface().get_edited_scene_root()
	if scene_root == null:
		push_warning("Densetsu Suite: No edited scene root available for environment control map baking.")
		return
	var target_root: Node3D = null
	if selected_only:
		var selected_nodes := _get_selected_scene_nodes_3d()
		if selected_nodes.is_empty():
			push_warning("Densetsu Suite: Select one Node3D root first for environment control map baking.")
			return
		target_root = selected_nodes[0]
	else:
		if scene_root is Node3D:
			target_root = scene_root as Node3D
	if target_root == null:
		push_warning("Densetsu Suite: Could not resolve a Node3D root for environment control map baking.")
		return
	var baker: EnvironmentControlMapBaker = ENVIRONMENT_CONTROL_MAP_BAKER_SCRIPT.new()
	var config := baker.create_default_config_for_root(target_root, environment_control_bake_resolution)
	var output_dir := _get_environment_control_bake_output_dir(target_root)
	var base_name := _sanitize_bake_name("%s_environment_control" % target_root.name)
	var png_path := output_dir.path_join("%s.png" % base_name)
	var resource_path := output_dir.path_join("%s.tres" % base_name)
	var result := baker.bake_to_files(target_root, config, png_path, resource_path)
	var lines := PackedStringArray()
	lines.append("Environment Control Map Bake")
	lines.append("")
	lines.append("Scope: %s" % ("Selected Root" if selected_only else "Current Scene"))
	lines.append("Target Root: %s" % _describe_mesh_node(target_root))
	lines.append("Output Directory: %s" % output_dir)
	lines.append("Resolution: %s" % str(config.get_safe_bake_resolution()))
	lines.append("")
	if bool(result.get("ok", false)):
		lines.append("[OK] Image: %s" % str(result.get("image_path", "")))
		lines.append("[OK] Resource: %s" % str(result.get("resource_path", "")))
		_request_filesystem_refresh()
	else:
		lines.append("[FAIL] %s" % str(result.get("error", "Unknown environment control map bake error")))
	_show_tool_log(" - Environment Control Map Bake", "\n".join(lines))


func _run_terrain_blend_bake(selected_only: bool) -> void:
	var scene_root: Node = get_editor_interface().get_edited_scene_root()
	if scene_root == null:
		push_warning("Densetsu Suite: No edited scene root available for terrain blend baking.")
		return
	var jobs := _gather_terrain_blend_bake_jobs(selected_only)
	if jobs.is_empty():
		var mesh_count := (_get_selected_scene_mesh_instances() if selected_only else _get_all_scene_mesh_instances()).size()
		var debug_lines := _build_terrain_blend_scan_debug(selected_only)
		push_warning("Densetsu Suite: No terrain blend materials found in %s. Mesh-compatible nodes scanned: %d" % [("selection" if selected_only else "current scene"), mesh_count])
		_show_terrain_bake_summary(" - Terrain Blend Scan Debug", debug_lines)
		return
	var options := _build_terrain_blend_bake_options()
	var summary_lines := PackedStringArray()
	summary_lines.append("Terrain Blend Bake Analysis")
	summary_lines.append("")
	summary_lines.append("Scope: %s" % ("Selected MeshInstances" if selected_only else "All MeshInstances In Scene"))
	summary_lines.append("Jobs: %d" % jobs.size())
	summary_lines.append("Output Directory: %s" % str(options.get("output_root", "")))
	summary_lines.append("Output Scale: %dx" % int(options.get("output_scale", 1)))
	var analysis := {
		"ok": true,
		"jobs": jobs,
		"summary": {
			"ok": true,
			"label": "Terrain Blend Bake Analysis",
			"lines": summary_lines,
			"succeeded": jobs.size(),
			"failed": 0,
			"skipped": 0,
			"warnings": PackedStringArray(),
			"created_paths": PackedStringArray(),
		},
	}
	var baker: TerrainBlendMaterialBaker = TERRAIN_BLEND_BAKER_SCRIPT.new()
	_open_selected_mesh_bake_preview_session(" - Terrain Blend Bake", baker, analysis, options, "terrain_blend", "Terrain Blend Material Bake Preview")


func _compute_floor_spread_placements(selected_nodes: Array[Node3D]) -> Array[Dictionary]:
	var scene_root: Node = get_editor_interface().get_edited_scene_root()
	if scene_root == null:
		return []
	var anchor_center: Vector3 = Vector3.ZERO
	var items: Array[Dictionary] = []
	var total_area: float = 0.0
	for node in selected_nodes:
		var world_aabb: AABB = _get_node_world_aabb(node)
		if world_aabb.size.length() <= 0.0001:
			world_aabb = AABB(node.global_position - Vector3.ONE * 0.25, Vector3.ONE * 0.5)
		var width: float = maxf(world_aabb.size.x, FLOOR_SPREAD_MIN_SIZE)
		var depth: float = maxf(world_aabb.size.z, FLOOR_SPREAD_MIN_SIZE)
		var bottom_offset: float = node.global_position.y - world_aabb.position.y
		anchor_center += node.global_position
		total_area += (width + FLOOR_SPREAD_GAP) * (depth + FLOOR_SPREAD_GAP)
		items.append({
			"node": node,
			"aabb": world_aabb,
			"width": width,
			"depth": depth,
			"bottom_offset": bottom_offset,
			"old_position": node.global_position,
		})
	if items.is_empty():
		return []
	anchor_center /= float(items.size())
	var row_width_limit: float = maxf(sqrt(total_area), FLOOR_SPREAD_MIN_SIZE * 4.0)
	var x_cursor: float = 0.0
	var z_cursor: float = 0.0
	var row_depth: float = 0.0
	var local_centers: Array[Vector2] = []
	for item in items:
		var width: float = float(item.get("width", FLOOR_SPREAD_MIN_SIZE))
		var depth: float = float(item.get("depth", FLOOR_SPREAD_MIN_SIZE))
		if x_cursor > 0.0 and x_cursor + width > row_width_limit:
			x_cursor = 0.0
			z_cursor += row_depth + FLOOR_SPREAD_GAP
			row_depth = 0.0
		local_centers.append(Vector2(x_cursor + width * 0.5, z_cursor + depth * 0.5))
		x_cursor += width + FLOOR_SPREAD_GAP
		row_depth = maxf(row_depth, depth)
	var layout_bounds: Rect2 = Rect2(local_centers[0], Vector2.ZERO)
	for i in range(local_centers.size()):
		var center: Vector2 = local_centers[i]
		var width: float = float(items[i].get("width", FLOOR_SPREAD_MIN_SIZE))
		var depth: float = float(items[i].get("depth", FLOOR_SPREAD_MIN_SIZE))
		var rect: Rect2 = Rect2(center - Vector2(width * 0.5, depth * 0.5), Vector2(width, depth))
		layout_bounds = layout_bounds.merge(rect)
	var selection_set: Dictionary = {}
	for node in selected_nodes:
		selection_set[node] = true
	var floor_aabbs: Array[AABB] = _collect_floor_surface_aabbs(scene_root, selection_set)
	var excluded_rids: Array[RID] = _collect_collision_exclude_rids(selected_nodes)
	var placements: Array[Dictionary] = []
	for i in range(items.size()):
		var item: Dictionary = items[i]
		var center: Vector2 = local_centers[i]
		var target_x: float = anchor_center.x + center.x - layout_bounds.get_center().x
		var target_z: float = anchor_center.z + center.y - layout_bounds.get_center().y
		var node: Node3D = item.get("node", null)
		if node == null:
			continue
		var old_position: Vector3 = item.get("old_position", node.global_position)
		var floor_y: float = _find_floor_height(scene_root, floor_aabbs, excluded_rids, target_x, target_z, old_position.y)
		var new_position: Vector3 = Vector3(target_x, floor_y + float(item.get("bottom_offset", 0.0)), target_z)
		placements.append({
			"node": node,
			"old_position": old_position,
			"new_position": new_position,
		})
	return placements


func _collect_collision_exclude_rids(selected_nodes: Array[Node3D]) -> Array[RID]:
	var out: Array[RID] = []
	for node in selected_nodes:
		if node is CollisionObject3D:
			out.append((node as CollisionObject3D).get_rid())
		for child in node.find_children("*", "CollisionObject3D", true, false):
			if child is CollisionObject3D:
				out.append((child as CollisionObject3D).get_rid())
	return out


func _collect_floor_surface_aabbs(scene_root: Node, selection_set: Dictionary) -> Array[AABB]:
	var out: Array[AABB] = []
	for child in scene_root.find_children("*", "", true, false):
		if not (child is Node3D):
			continue
		var node: Node3D = child
		if selection_set.has(node):
			continue
		if _is_under_selected_parent(node, selection_set):
			continue
		var aabb: AABB = _get_node_world_aabb(node)
		if aabb.size.length() <= 0.0001:
			continue
		out.append(aabb)
	return out


func _is_under_selected_parent(node: Node, selection_set: Dictionary) -> bool:
	var current: Node = node.get_parent()
	while current != null:
		if selection_set.has(current):
			return true
		current = current.get_parent()
	return false


func _find_floor_height(scene_root: Node, floor_aabbs: Array[AABB], excluded_rids: Array[RID], x: float, z: float, fallback_y: float) -> float:
	for child in scene_root.find_children("*", "", true, false):
		if child is Node3D:
			var node3d: Node3D = child
			var world_3d: World3D = node3d.get_world_3d()
			if world_3d == null:
				break
			var direct_space: PhysicsDirectSpaceState3D = world_3d.direct_space_state
			if direct_space != null:
				var ray_from: Vector3 = Vector3(x, fallback_y + FLOOR_SPREAD_RAY_HEIGHT, z)
				var ray_to: Vector3 = Vector3(x, fallback_y - FLOOR_SPREAD_RAY_DEPTH, z)
				var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(ray_from, ray_to)
				query.collide_with_areas = true
				query.collide_with_bodies = true
				query.exclude = excluded_rids
				var hit: Dictionary = direct_space.intersect_ray(query)
				if not hit.is_empty():
					var hit_pos: Variant = hit.get("position", null)
					if hit_pos is Vector3:
						return (hit_pos as Vector3).y
			break
	var best_height: float = fallback_y
	var found: bool = false
	for world_aabb in floor_aabbs:
		if x < world_aabb.position.x or x > world_aabb.position.x + world_aabb.size.x:
			continue
		if z < world_aabb.position.z or z > world_aabb.position.z + world_aabb.size.z:
			continue
		var top_y: float = world_aabb.position.y + world_aabb.size.y
		if not found or top_y > best_height:
			best_height = top_y
			found = true
	return best_height if found else fallback_y


func _get_node_world_aabb(node: Node3D) -> AABB:
	var has_bounds: bool = false
	var merged: AABB = AABB()
	if node.has_method("get_aabb"):
		var node_aabb_any: Variant = node.call("get_aabb")
		if node_aabb_any is AABB:
			merged = _transform_aabb(node.global_transform, node_aabb_any)
			has_bounds = true
	for child in node.find_children("*", "", true, false):
		if not (child is Node3D):
			continue
		var child_node: Node3D = child
		if not child_node.has_method("get_aabb"):
			continue
		var child_aabb_any: Variant = child_node.call("get_aabb")
		if not (child_aabb_any is AABB):
			continue
		var child_world_aabb: AABB = _transform_aabb(child_node.global_transform, child_aabb_any)
		if not has_bounds:
			merged = child_world_aabb
			has_bounds = true
		else:
			merged = merged.merge(child_world_aabb)
	return merged if has_bounds else AABB(node.global_position, Vector3.ZERO)


func _transform_aabb(xform: Transform3D, aabb: AABB) -> AABB:
	var corners: Array[Vector3] = [
		aabb.position,
		aabb.position + Vector3(aabb.size.x, 0.0, 0.0),
		aabb.position + Vector3(0.0, aabb.size.y, 0.0),
		aabb.position + Vector3(0.0, 0.0, aabb.size.z),
		aabb.position + Vector3(aabb.size.x, aabb.size.y, 0.0),
		aabb.position + Vector3(aabb.size.x, 0.0, aabb.size.z),
		aabb.position + Vector3(0.0, aabb.size.y, aabb.size.z),
		aabb.position + aabb.size,
	]
	var world_min: Vector3 = xform * corners[0]
	var world_max: Vector3 = world_min
	for i in range(1, corners.size()):
		var point: Vector3 = xform * corners[i]
		world_min = world_min.min(point)
		world_max = world_max.max(point)
	return AABB(world_min, world_max - world_min)


func _on_new_map_file_selected(path: String) -> void:
	var save_path := path
	if not save_path.to_lower().ends_with(".tscn"):
		save_path += ".tscn"
	var result := _create_new_map_from_template(save_path)
	if not bool(result.get("ok", false)):
		push_error("Densetsu Suite: " + str(result.get("error", "Failed to create map scene.")))
		return
	var iface := get_editor_interface()
	if iface:
		iface.open_scene_from_path(save_path)
	print("Densetsu Suite: New map scene created at " + save_path)


func _create_new_map_from_template(save_path: String) -> Dictionary:
	var template_path := new_map_template_scene.strip_edges()
	if template_path.is_empty():
		return {"ok": false, "error": "Template scene path is empty."}

	var template_scene := load(template_path) as PackedScene
	if template_scene == null:
		return {"ok": false, "error": "Failed to load template scene: " + template_path}

	var instance_root := template_scene.instantiate()
	if not (instance_root is Node):
		return {"ok": false, "error": "Template root is not a Node."}

	var root_node := (instance_root as Node).duplicate(Node.DUPLICATE_SIGNALS | Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS)
	instance_root.free()
	if not (root_node is Node):
		return {"ok": false, "error": "Failed to duplicate template instance."}

	var scene_root := root_node as Node
	_set_scene_owner_recursive(scene_root, scene_root)

	var packed := PackedScene.new()
	var pack_err := packed.pack(scene_root)
	if pack_err != OK:
		scene_root.free()
		return {"ok": false, "error": "Failed to pack new scene. Error code: %d" % pack_err}

	_ensure_res_output_dir(save_path)
	var save_err := ResourceSaver.save(packed, save_path)
	scene_root.free()
	if save_err != OK:
		return {"ok": false, "error": "Failed to save new scene. Error code: %d" % save_err}

	return {"ok": true}


func _set_scene_owner_recursive(node: Node, owner: Node) -> void:
	for child in node.get_children():
		if child is Node:
			var child_node := child as Node
			child_node.owner = owner
			_set_scene_owner_recursive(child_node, owner)


func _ensure_res_output_dir(res_path: String) -> void:
	var dir_path := res_path.get_base_dir()
	if dir_path.is_empty():
		return
	var abs_dir := ProjectSettings.globalize_path(dir_path)
	DirAccess.make_dir_recursive_absolute(abs_dir)


func _on_ctx_static_pack(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_static_pack(paths)


func _on_ctx_extract_mesh_per_file(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_array_extract(paths, 0, 0)


func _on_ctx_extract_mesh_common(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_array_extract(paths, 0, 1)


func _on_ctx_extract_material_per_file(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_array_extract(paths, 1, 0)


func _on_ctx_extract_material_common(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_array_extract(paths, 1, 1)


func _on_ctx_extract_combined_per_file(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_array_extract(paths, 2, 0)


func _on_ctx_extract_combined_common(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_array_extract(paths, 2, 1)


func _on_ctx_scale_mesh_files_overwrite_2x(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_scale_mesh_files_overwrite(paths, 2.0, "Scale Mesh Files x2 (Overwrite)")


func _on_ctx_scale_mesh_files_overwrite_10x(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_scale_mesh_files_overwrite(paths, 10.0, "Scale Mesh Files x10 (Overwrite)")


func _on_ctx_scale_mesh_files_overwrite_025x(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_scale_mesh_files_overwrite(paths, 0.25, "Scale Mesh Files x0.25 (Overwrite)")


func _on_ctx_scale_mesh_files_overwrite_01x(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_scale_mesh_files_overwrite(paths, 0.1, "Scale Mesh Files x0.1 (Overwrite)")


func _on_ctx_flip_mesh_files_overwrite_h_sides(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_flip_mesh_files_overwrite(paths, Vector3(-1.0, 1.0, 1.0), "Flip Mesh Files H (Sides) (Overwrite)")


func _on_ctx_flip_mesh_files_overwrite_h_depth(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_flip_mesh_files_overwrite(paths, Vector3(1.0, 1.0, -1.0), "Flip Mesh Files H (Depth) (Overwrite)")


func _on_ctx_flip_mesh_files_overwrite_v(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_flip_mesh_files_overwrite(paths, Vector3(1.0, -1.0, 1.0), "Flip Mesh Files V (Overwrite)")


func _on_ctx_rotate_mesh_files_overwrite_x_cw(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_rotate_mesh_files_overwrite(paths, Basis(Vector3.RIGHT, deg_to_rad(-90.0)), "Rotate Mesh Files 90 X Clockwise (Overwrite)")


func _on_ctx_rotate_mesh_files_overwrite_y_cw(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_rotate_mesh_files_overwrite(paths, Basis(Vector3.UP, deg_to_rad(-90.0)), "Rotate Mesh Files 90 Y Clockwise (Overwrite)")


func _on_ctx_rotate_mesh_files_overwrite_z_cw(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_rotate_mesh_files_overwrite(paths, Basis(Vector3.BACK, deg_to_rad(-90.0)), "Rotate Mesh Files 90 Z Clockwise (Overwrite)")


func _on_ctx_slice_mesh_files_dialog(paths: PackedStringArray = PackedStringArray()) -> void:
	_open_mesh_slice_dialog(paths)


func _on_ctx_slice_mesh_files_horizontal_xz_3(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_slice_mesh_files_with_options(paths, Vector3i(1, 2, 1), _slice_quick_template_options("001"), "Slice Mesh Files - 2 Horizontal (XZ)")


func _on_ctx_slice_mesh_files_vertical_xy_3(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_slice_mesh_files_with_options(paths, Vector3i(1, 1, 2), _slice_quick_template_options("002"), "Slice Mesh Files - 2 Vertical (XY)")


func _on_ctx_slice_mesh_files_vertical_yz_3(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_slice_mesh_files_with_options(paths, Vector3i(2, 1, 1), _slice_quick_template_options("003"), "Slice Mesh Files - 2 Vertical (YZ)")


func _on_ctx_slice_mesh_files_grid_3x3x3(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_slice_mesh_files_with_options(paths, Vector3i(3, 3, 3), _slice_quick_template_options("004"), "Slice Mesh Files - 3x3x3 Grid")


func _on_ctx_convert_selected_mesh_to_csg(_paths: PackedStringArray = PackedStringArray()) -> void:
	_run_convert_selected_mesh_to_csg()


func _on_ctx_chunk_selected_scene_mesh(_paths: PackedStringArray = PackedStringArray()) -> void:
	_run_chunk_selected_scene_mesh()


func _on_ctx_heightmap_from_selected_scene_mesh(_paths: PackedStringArray = PackedStringArray()) -> void:
	_run_heightmap_from_selected_scene_mesh()


func _on_ctx_open_texture_utility(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_open_texture_utility(paths)


func _on_ctx_resize_overwrite(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_texture_resize(paths, 0)


func _on_ctx_resize_copy(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_texture_resize(paths, 1)


func _on_ctx_flip_image_h(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_image_transform(paths, IMAGE_TRANSFORM_FLIP_H)


func _on_ctx_flip_image_v(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_image_transform(paths, IMAGE_TRANSFORM_FLIP_V)


func _on_ctx_rotate_image_90(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_image_transform(paths, IMAGE_TRANSFORM_ROT_90)


func _on_ctx_rotate_image_180(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_image_transform(paths, IMAGE_TRANSFORM_ROT_180)


func _on_ctx_rotate_image_270(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_image_transform(paths, IMAGE_TRANSFORM_ROT_270)


func _on_ctx_generate_normal_companion_map_single(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_generate_single_companion_output(paths, "normal", "Generate Normal")


func _on_ctx_generate_ambient_companion_map_single(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_generate_single_companion_output(paths, "ambient", "Generate Ambient")


func _on_ctx_generate_specular_companion_map_single(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_generate_single_companion_output(paths, "specular", "Generate Specular")


func _on_ctx_generate_displacement_companion_map_single(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_generate_single_companion_output(paths, "displacement", "Generate Displacement")


func _on_ctx_generate_orm_companion_map_single(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_generate_single_companion_output(paths, "orm", "Generate ORM")


func _on_ctx_generate_missing_companion_maps_single(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_generate_single_file_companion_maps(paths, true)


func _on_ctx_generate_all_companion_maps_single(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_generate_single_file_companion_maps(paths, false)


func _on_ctx_cleanup_orphan_companion_maps_single(paths: PackedStringArray = PackedStringArray()) -> void:
	var source_path: String = _resolve_first_companion_source_path(paths)
	if source_path.is_empty():
		push_warning("Densetsu Suite: No supported source image available for single-file companion cleanup.")
		return
	_run_cleanup_orphan_companion_maps(PackedStringArray([source_path]), false)


func _on_ctx_cleanup_all_companion_maps_single(paths: PackedStringArray = PackedStringArray()) -> void:
	var source_path: String = _resolve_first_companion_source_path(paths)
	if source_path.is_empty():
		push_warning("Densetsu Suite: No supported source image available for single-file companion cleanup.")
		return
	_run_cleanup_all_companion_maps(PackedStringArray([source_path]), false)


func _on_ctx_generate_missing_companion_maps(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_generate_texture_companion_maps(paths, true, true)


func _on_ctx_generate_all_companion_maps(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_generate_texture_companion_maps(paths, false, true)


func _on_ctx_generate_missing_companion_maps_current_folder(paths: PackedStringArray = PackedStringArray()) -> void:
	var current_folder: String = _resolve_context_folder_from_paths(paths)
	if current_folder.is_empty():
		push_warning("Densetsu Suite: No current FileSystem folder available.")
		return
	_run_generate_texture_companion_maps(PackedStringArray([current_folder]), true, true)


func _on_ctx_cleanup_orphan_companion_maps(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_cleanup_orphan_companion_maps(paths, false)


func _on_ctx_cleanup_orphan_companion_maps_current_folder_non_recursive(paths: PackedStringArray = PackedStringArray()) -> void:
	var current_folder: String = _resolve_context_folder_from_paths(paths)
	if current_folder.is_empty():
		push_warning("Densetsu Suite: No current FileSystem folder available.")
		return
	_run_cleanup_orphan_companion_maps(PackedStringArray([current_folder]), false)


func _on_ctx_cleanup_orphan_companion_maps_recursive(paths: PackedStringArray = PackedStringArray()) -> void:
	var current_folder: String = _resolve_context_folder_from_paths(paths)
	if current_folder.is_empty():
		push_warning("Densetsu Suite: No current FileSystem folder available.")
		return
	_run_cleanup_orphan_companion_maps(PackedStringArray([current_folder]), true)


func _on_ctx_cleanup_all_companion_maps(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_cleanup_all_companion_maps(paths, false)


func _on_ctx_cleanup_all_companion_maps_current_folder_non_recursive(paths: PackedStringArray = PackedStringArray()) -> void:
	var current_folder: String = _resolve_context_folder_from_paths(paths)
	if current_folder.is_empty():
		push_warning("Densetsu Suite: No current FileSystem folder available.")
		return
	_run_cleanup_all_companion_maps(PackedStringArray([current_folder]), false)


func _on_ctx_cleanup_all_companion_maps_recursive(paths: PackedStringArray = PackedStringArray()) -> void:
	var current_folder: String = _resolve_context_folder_from_paths(paths)
	if current_folder.is_empty():
		push_warning("Densetsu Suite: No current FileSystem folder available.")
		return
	_run_cleanup_all_companion_maps(PackedStringArray([current_folder]), true)


func _on_ctx_terrain3d_import_standards(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_terrain3d_image_import_standards(paths, true)


func _on_ctx_pivot_center_mass(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_pivot_reassign(paths, PIVOT_MODE_CENTER_MASS)


func _on_ctx_pivot_center_bottom(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_pivot_reassign(paths, PIVOT_MODE_CENTER_BOTTOM)


func _on_ctx_convert_mesh_res_to_obj(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_convert_mesh_res_to_obj(paths)


func _on_ctx_subdivide_mesh_to_obj(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_subdivide_mesh_to_obj(paths)


func _on_ctx_flip_model_normals(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_flip_model_normals(paths)


func _on_ctx_enable_anim_import_persistence(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_enable_anim_import_persistence(paths)


func _on_ctx_replace_mesh_refs_with_obj(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_replace_mesh_refs_with_obj(paths)


func _on_ctx_move_selected_to_folder(paths: PackedStringArray = PackedStringArray()) -> void:
	_open_move_dialog(paths)


func _on_ctx_force_thumbnail_refresh_selected(paths: PackedStringArray = PackedStringArray()) -> void:
	_run_force_thumbnail_refresh_selected(paths)


func _clear_project_editor_cache() -> int:
	var removed: int = 0
	var editor_dir_abs: String = ProjectSettings.globalize_path("res://.godot/editor")
	if not DirAccess.dir_exists_absolute(editor_dir_abs):
		return removed
	var file_names: PackedStringArray = PackedStringArray()
	_collect_files_recursive_absolute(editor_dir_abs, file_names)
	for file_path in file_names:
		var file_name: String = file_path.get_file()
		if file_name.begins_with("filesystem_cache"):
			if DirAccess.remove_absolute(file_path) == OK:
				removed += 1
			continue
		if file_name.find(".mesh-folding-") != -1:
			if DirAccess.remove_absolute(file_path) == OK:
				removed += 1
	return removed


func _clear_project_editor_cache_for_files(file_names: PackedStringArray) -> int:
	var removed: int = 0
	var editor_dir_abs: String = ProjectSettings.globalize_path("res://.godot/editor")
	if not DirAccess.dir_exists_absolute(editor_dir_abs):
		return removed
	if file_names.is_empty():
		return removed

	var file_names_set: Dictionary = {}
	for n in file_names:
		file_names_set[n] = true

	var cache_files: PackedStringArray = PackedStringArray()
	_collect_files_recursive_absolute(editor_dir_abs, cache_files)
	for cache_file in cache_files:
		var cache_name: String = cache_file.get_file()
		for n in file_names_set.keys():
			var needle: String = str(n)
			if cache_name.begins_with(needle + "-"):
				if DirAccess.remove_absolute(cache_file) == OK:
					removed += 1
				break
	return removed


func _clear_user_thumbnail_cache() -> int:
	var removed: int = 0
	var appdata: String = OS.get_environment("APPDATA")
	if appdata.is_empty():
		return removed
	var candidate_dirs: PackedStringArray = PackedStringArray([
		appdata.path_join("Godot/editor/cache"),
		appdata.path_join("Godot/editor/thumbnails")
	])
	for dir_path in candidate_dirs:
		if not DirAccess.dir_exists_absolute(dir_path):
			continue
		var files: PackedStringArray = PackedStringArray()
		_collect_files_recursive_absolute(dir_path, files)
		for file_path in files:
			if DirAccess.remove_absolute(file_path) == OK:
				removed += 1
	return removed


func _collect_files_recursive_absolute(dir_path: String, out: PackedStringArray) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var name: String = dir.get_next()
		if name.is_empty():
			break
		if name.begins_with("."):
			continue
		var full_path: String = dir_path.path_join(name)
		if dir.current_is_dir():
			_collect_files_recursive_absolute(full_path, out)
		else:
			out.append(full_path)
	dir.list_dir_end()


func _expand_selected_resource_paths(paths: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for p in paths:
		if p.ends_with(".import") or p.ends_with(".uid"):
			continue
		if _is_resource_dir(p):
			_collect_resource_files_recursive(p, out)
		else:
			out.append(p)
	return out


func _is_resource_dir(path: String) -> bool:
	if path.is_empty():
		return false
	var abs_path: String = ProjectSettings.globalize_path(path)
	return DirAccess.dir_exists_absolute(abs_path)


func _collect_resource_files_recursive(dir_path: String, out: PackedStringArray) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var name: String = dir.get_next()
		if name.is_empty():
			break
		if name.begins_with("."):
			continue
		var full_path: String = dir_path.path_join(name)
		if dir.current_is_dir():
			_collect_resource_files_recursive(full_path, out)
		else:
			if full_path.ends_with(".import") or full_path.ends_with(".uid"):
				continue
			out.append(full_path)
	dir.list_dir_end()


func _on_tool_build_test_release_regular() -> void:
	_run_test_release_regular()


func _on_tool_build_test_release_current_scene() -> void:
	_run_test_release_current_scene()


func _on_tool_git_pull_main() -> void:
	_run_git_pull_main()
