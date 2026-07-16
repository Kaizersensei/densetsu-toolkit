@tool
extends SceneTree

const DEFAULT_SCAN_DIRS: Array[String] = [
	"res://Maps",
]
const DEFAULT_REPORT_PATH: String = "res://temp/terrain3d_sanity_report.txt"
const FILTER_LINEAR: int = 0 # Terrain3DMaterial.texture_filtering enum: Linear,Nearest

var _scene_count_scanned: int = 0
var _terrain_nodes_scanned: int = 0
var _scene_changes_applied: int = 0
var _import_files_checked: int = 0
var _import_files_changed: int = 0
var _textures_collected: Dictionary = {}
var _warnings: PackedStringArray = PackedStringArray()
var _fix_embedded_normals_enabled: bool = true
var _fix_material_filter_enabled: bool = true
var _force_lossless_enabled: bool = true
var _disable_mipmaps_enabled: bool = false
var _disable_normal_map_import_enabled: bool = false
var _force_vram_compression_enabled: bool = true
var _clear_unmatched_embedded_normals_enabled: bool = true
var _dry_run: bool = false
var _report_path: String = DEFAULT_REPORT_PATH
var _scan_dirs_used: PackedStringArray = PackedStringArray()


func _init() -> void:
	var cfg: Dictionary = _parse_args(OS.get_cmdline_user_args())
	var code: int = _run(cfg)
	quit(code)


func _parse_args(args: PackedStringArray) -> Dictionary:
	var scenes: PackedStringArray = PackedStringArray()
	var scan_dirs: PackedStringArray = PackedStringArray(DEFAULT_SCAN_DIRS)
	var custom_scan_seen: bool = false
	var report_path: String = DEFAULT_REPORT_PATH
	var dry_run: bool = false
	var fix_embedded_normals: bool = true
	var fix_material_filter: bool = true
	var force_lossless: bool = false
	var disable_mipmaps: bool = false
	var disable_normal_map_import: bool = false
	var force_vram_compression: bool = true
	var clear_unmatched_embedded_normals: bool = true

	for arg: String in args:
		if arg.begins_with("--scene="):
			var scene_path: String = arg.substr("--scene=".length()).strip_edges()
			if not scene_path.is_empty():
				scenes.append(scene_path)
			continue
		if arg.begins_with("--scan-dir="):
			var dir_path: String = arg.substr("--scan-dir=".length()).strip_edges()
			if not dir_path.is_empty():
				if not custom_scan_seen:
					scan_dirs.clear()
					custom_scan_seen = true
				scan_dirs.append(dir_path)
			continue
		if arg.begins_with("--report="):
			var custom_report: String = arg.substr("--report=".length()).strip_edges()
			if not custom_report.is_empty():
				report_path = custom_report
			continue
		if arg == "--dry-run":
			dry_run = true
			continue
		if arg == "--no-fix-embedded-normals":
			fix_embedded_normals = false
			continue
		if arg == "--no-fix-material-filter":
			fix_material_filter = false
			continue
		if arg == "--no-force-lossless":
			force_lossless = false
			continue
		if arg == "--force-lossless":
			force_lossless = true
			continue
		if arg == "--keep-mipmaps":
			disable_mipmaps = false
			continue
		if arg == "--disable-mipmaps":
			disable_mipmaps = true
			continue
		if arg == "--keep-normal-import":
			disable_normal_map_import = false
			continue
		if arg == "--disable-normal-import":
			disable_normal_map_import = true
			continue
		if arg == "--no-force-vram-compression":
			force_vram_compression = false
			continue
		if arg == "--keep-unmatched-embedded-normal":
			clear_unmatched_embedded_normals = false
			continue

	return {
		"scenes": _sorted_unique(scenes),
		"scan_dirs": _sorted_unique(scan_dirs),
		"report_path": report_path,
		"dry_run": dry_run,
		"fix_embedded_normals": fix_embedded_normals,
		"fix_material_filter": fix_material_filter,
		"force_lossless": force_lossless,
		"disable_mipmaps": disable_mipmaps,
		"disable_normal_map_import": disable_normal_map_import,
		"force_vram_compression": force_vram_compression,
		"clear_unmatched_embedded_normals": clear_unmatched_embedded_normals,
	}


func _run(cfg: Dictionary) -> int:
	_reset_state()

	_dry_run = bool(cfg.get("dry_run", false))
	_fix_embedded_normals_enabled = bool(cfg.get("fix_embedded_normals", true))
	_fix_material_filter_enabled = bool(cfg.get("fix_material_filter", true))
	_force_lossless_enabled = bool(cfg.get("force_lossless", false))
	_disable_mipmaps_enabled = bool(cfg.get("disable_mipmaps", false))
	_disable_normal_map_import_enabled = bool(cfg.get("disable_normal_map_import", false))
	_force_vram_compression_enabled = bool(cfg.get("force_vram_compression", true))
	_clear_unmatched_embedded_normals_enabled = bool(cfg.get("clear_unmatched_embedded_normals", true))
	_report_path = str(cfg.get("report_path", DEFAULT_REPORT_PATH))
	_scan_dirs_used = PackedStringArray(cfg.get("scan_dirs", PackedStringArray(DEFAULT_SCAN_DIRS)))

	var scenes: PackedStringArray = PackedStringArray(cfg.get("scenes", PackedStringArray()))
	var scan_dirs: PackedStringArray = PackedStringArray(cfg.get("scan_dirs", PackedStringArray(DEFAULT_SCAN_DIRS)))

	if scenes.is_empty():
		for dir_path: String in scan_dirs:
			_collect_scenes_from_dir(dir_path, scenes)
	scenes = _sorted_unique(scenes)
	if scenes.is_empty():
		push_error("Terrain3DSanityPass: no scenes found to scan.")
		return 1

	for scene_path: String in scenes:
		_scan_scene(scene_path)

	_patch_collected_import_files()
	_write_report(scenes)

	print("Terrain3DSanityPass: dry_run=%s scenes=%d terrain_nodes=%d textures=%d imports_changed=%d scenes_changed=%d report=%s" % [
		str(_dry_run),
		_scene_count_scanned,
		_terrain_nodes_scanned,
		_textures_collected.size(),
		_import_files_changed,
		_scene_changes_applied,
		_report_path,
	])

	return 0


func _reset_state() -> void:
	_scene_count_scanned = 0
	_terrain_nodes_scanned = 0
	_scene_changes_applied = 0
	_import_files_checked = 0
	_import_files_changed = 0
	_textures_collected.clear()
	_warnings.clear()


func _collect_scenes_from_dir(dir_path: String, out: PackedStringArray) -> void:
	if not dir_path.begins_with("res://"):
		return
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var name: String = dir.get_next()
		if name.is_empty():
			break
		if name == "." or name == "..":
			continue
		var child: String = dir_path.path_join(name)
		if dir.current_is_dir():
			_collect_scenes_from_dir(child, out)
		else:
			var ext: String = child.get_extension().to_lower()
			if ext == "tscn" or ext == "scn":
				out.append(child)
	dir.list_dir_end()


func _scan_scene(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		_warn("Scene missing: %s" % scene_path)
		return
	var packed: PackedScene = ResourceLoader.load(scene_path) as PackedScene
	if packed == null:
		_warn("Failed to load scene: %s" % scene_path)
		return
	var state: SceneState = packed.get_state()
	var has_terrain: bool = false
	var wants_scene_fix: bool = false

	for ni: int in range(state.get_node_count()):
		if state.get_node_type(ni) != "Terrain3D":
			continue
		has_terrain = true
		_terrain_nodes_scanned += 1

		for pi: int in range(state.get_node_property_count(ni)):
			var prop_name: StringName = state.get_node_property_name(ni, pi)
			if prop_name != &"material" and prop_name != &"assets":
				continue
			var value: Variant = state.get_node_property_value(ni, pi)
			if value is Terrain3DMaterial:
				var mat: Terrain3DMaterial = value as Terrain3DMaterial
				if _fix_material_filter_enabled and mat != null and mat.get_texture_filtering() != FILTER_LINEAR:
					wants_scene_fix = true
			elif value is Terrain3DAssets:
				var assets: Terrain3DAssets = value as Terrain3DAssets
				_collect_assets_textures(scene_path, assets)
				if _fix_embedded_normals_enabled and _assets_have_embedded_normals(assets):
					wants_scene_fix = true

	if not has_terrain:
		return

	_scene_count_scanned += 1
	if wants_scene_fix and not _dry_run:
		if _apply_scene_fixes(scene_path):
			_scene_changes_applied += 1


func _collect_assets_textures(scene_path: String, assets: Terrain3DAssets) -> void:
	if assets == null:
		return
	var count: int = assets.get_texture_count()
	for ti: int in range(count):
		var tex_asset: Terrain3DTextureAsset = assets.get_texture(ti)
		if tex_asset == null:
			continue
		_collect_texture(scene_path, tex_asset.albedo_texture, false)
		_collect_texture(scene_path, tex_asset.normal_texture, true)


func _collect_texture(scene_path: String, texture: Texture2D, is_normal: bool) -> void:
	if texture == null:
		return
	var tex_path: String = texture.resource_path
	if tex_path.is_empty():
		_warn("Scene %s has unnamed %s texture on Terrain3D (cannot patch import)." % [
			scene_path,
			"normal" if is_normal else "albedo",
		])
		return
	if tex_path.find("::") != -1:
		_warn("Scene %s has embedded %s texture: %s" % [
			scene_path,
			"normal" if is_normal else "albedo",
			tex_path,
		])
		return
	if not tex_path.begins_with("res://"):
		return
	if not _textures_collected.has(tex_path):
		_textures_collected[tex_path] = {
			"is_normal": is_normal,
		}
	elif is_normal:
		var existing: Dictionary = _textures_collected[tex_path]
		existing["is_normal"] = true
		_textures_collected[tex_path] = existing


func _assets_have_embedded_normals(assets: Terrain3DAssets) -> bool:
	if assets == null:
		return false
	var count: int = assets.get_texture_count()
	for ti: int in range(count):
		var tex_asset: Terrain3DTextureAsset = assets.get_texture(ti)
		if tex_asset == null or tex_asset.normal_texture == null:
			continue
		var npath: String = tex_asset.normal_texture.resource_path
		if npath.find("::") != -1:
			return true
	return false


func _apply_scene_fixes(scene_path: String) -> bool:
	var packed: PackedScene = ResourceLoader.load(scene_path) as PackedScene
	if packed == null:
		_warn("Failed to reload scene for patching: %s" % scene_path)
		return false
	var root: Node = packed.instantiate()
	if root == null:
		_warn("Failed to instantiate scene for patching: %s" % scene_path)
		return false

	var changed: bool = false
	var terrain_nodes: Array[Node] = root.find_children("", "Terrain3D", true, false)
	for node: Node in terrain_nodes:
		var terrain: Node3D = node as Node3D
		if terrain == null:
			continue

		var material_value: Variant = terrain.get("material")
		if material_value is Terrain3DMaterial and _fix_material_filter_enabled:
			var mat: Terrain3DMaterial = material_value as Terrain3DMaterial
			if mat != null and mat.get_texture_filtering() != FILTER_LINEAR:
				mat.set_texture_filtering(FILTER_LINEAR)
				mat.update()
				changed = true

		var assets_value: Variant = terrain.get("assets")
		if assets_value is Terrain3DAssets and _fix_embedded_normals_enabled:
			var assets: Terrain3DAssets = assets_value as Terrain3DAssets
			if _replace_embedded_normals(assets, scene_path):
				changed = true

	if changed:
		var out_scene: PackedScene = PackedScene.new()
		var pack_err: Error = out_scene.pack(root)
		if pack_err != OK:
			_warn("Failed to pack patched scene (%s): %s" % [scene_path, error_string(pack_err)])
			root.free()
			return false
		var save_err: Error = ResourceSaver.save(out_scene, scene_path)
		if save_err != OK:
			_warn("Failed to save patched scene (%s): %s" % [scene_path, error_string(save_err)])
			root.free()
			return false

	root.free()
	return changed


func _replace_embedded_normals(assets: Terrain3DAssets, scene_path: String) -> bool:
	if assets == null:
		return false
	var changed: bool = false
	var count: int = assets.get_texture_count()
	for ti: int in range(count):
		var tex_asset: Terrain3DTextureAsset = assets.get_texture(ti)
		if tex_asset == null:
			continue
		if tex_asset.normal_texture == null:
			continue
		var npath: String = tex_asset.normal_texture.resource_path
		if npath.find("::") == -1:
			continue
		var replacement: Texture2D = _guess_external_normal_texture(tex_asset.albedo_texture)
		if replacement == null:
			if _clear_unmatched_embedded_normals_enabled:
				tex_asset.normal_texture = null
				changed = true
				_warn("Scene %s slot %d (%s) embedded normal removed (no auto-match found)." % [
					scene_path,
					ti,
					tex_asset.get_name(),
				])
			else:
				_warn("Scene %s slot %d (%s) has embedded normal with no auto-match found." % [
					scene_path,
					ti,
					tex_asset.get_name(),
				])
			continue
		tex_asset.normal_texture = replacement
		_collect_texture(scene_path, replacement, true)
		changed = true
	return changed


func _guess_external_normal_texture(albedo: Texture2D) -> Texture2D:
	if albedo == null:
		return null
	var albedo_path: String = albedo.resource_path
	if albedo_path.is_empty() or not albedo_path.begins_with("res://"):
		return null
	var base: String = albedo_path.get_basename()
	var ext: String = albedo_path.get_extension()
	var candidates: PackedStringArray = PackedStringArray([
		"%s_normal.%s" % [base, ext],
		"%s_nrm.%s" % [base, ext],
		"%s_Normal.%s" % [base, ext],
	])
	for cpath: String in candidates:
		if not ResourceLoader.exists(cpath):
			continue
		var tex: Texture2D = ResourceLoader.load(cpath) as Texture2D
		if tex != null:
			return tex
	return null


func _patch_collected_import_files() -> void:
	var paths: Array = _textures_collected.keys()
	paths.sort()
	for key: Variant in paths:
		var tex_path: String = str(key)
		_patch_texture_import(tex_path)


func _patch_texture_import(tex_path: String) -> void:
	var import_path: String = "%s.import" % tex_path
	if not FileAccess.file_exists(import_path):
		_warn("Missing .import file for terrain texture: %s" % tex_path)
		return
	_import_files_checked += 1

	var cfg: ConfigFile = ConfigFile.new()
	var load_err: Error = cfg.load(import_path)
	if load_err != OK:
		_warn("Failed reading import config %s: %s" % [import_path, error_string(load_err)])
		return

	var changed: bool = false
	if _force_vram_compression_enabled:
		changed = _set_if_different(cfg, "params", "compress/mode", 2) or changed
	elif _force_lossless_enabled:
		changed = _set_if_different(cfg, "params", "compress/mode", 0) or changed
	if _disable_mipmaps_enabled:
		changed = _set_if_different(cfg, "params", "mipmaps/generate", false) or changed
	else:
		changed = _set_if_different(cfg, "params", "mipmaps/generate", true) or changed
		changed = _set_if_different(cfg, "params", "mipmaps/limit", -1) or changed

	# Keep Terrain3D auto-detect consistent with plugin compliance.
	changed = _set_if_different(cfg, "params", "detect_3d/compress_to", 1) or changed

	var tex_info: Dictionary = _textures_collected.get(tex_path, {})
	var is_normal: bool = bool(tex_info.get("is_normal", false))
	if _disable_normal_map_import_enabled:
		changed = _set_if_different(cfg, "params", "compress/normal_map", 0) or changed
	else:
		var normal_mode: int = 2 if is_normal else 0
		changed = _set_if_different(cfg, "params", "compress/normal_map", normal_mode) or changed

	if not changed:
		return

	_import_files_changed += 1
	if _dry_run:
		return

	var save_err: Error = cfg.save(import_path)
	if save_err != OK:
		_warn("Failed writing import config %s: %s" % [import_path, error_string(save_err)])


func _set_if_different(cfg: ConfigFile, section: String, key: String, value: Variant) -> bool:
	var current: Variant = cfg.get_value(section, key, null)
	if current == value:
		return false
	cfg.set_value(section, key, value)
	return true


func _write_report(scenes: PackedStringArray) -> void:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("Terrain3DSanityPass")
	lines.append("dry_run=%s" % str(_dry_run))
	lines.append("scan_dirs=%s" % str(_scan_dirs_used))
	lines.append("scenes_input=%d" % scenes.size())
	lines.append("scenes_with_terrain=%d" % _scene_count_scanned)
	lines.append("terrain_nodes_scanned=%d" % _terrain_nodes_scanned)
	lines.append("terrain_textures_collected=%d" % _textures_collected.size())
	lines.append("import_files_checked=%d" % _import_files_checked)
	lines.append("import_files_changed=%d" % _import_files_changed)
	lines.append("scene_changes_applied=%d" % _scene_changes_applied)
	lines.append("")
	lines.append("[textures]")
	var tex_keys: Array = _textures_collected.keys()
	tex_keys.sort()
	for key: Variant in tex_keys:
		var tex_path: String = str(key)
		var info: Dictionary = _textures_collected.get(tex_path, {})
		lines.append("%s | is_normal=%s" % [tex_path, str(bool(info.get("is_normal", false)))])
	if not _warnings.is_empty():
		lines.append("")
		lines.append("[warnings]")
		for w: String in _warnings:
			lines.append(w)
	_write_lines(_report_path, lines)


func _write_lines(path: String, lines: PackedStringArray) -> void:
	var abs_path: String = ProjectSettings.globalize_path(path)
	var dir_path: String = abs_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(dir_path)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Terrain3DSanityPass: failed writing report %s" % path)
		return
	for line: String in lines:
		file.store_line(line)
	file.close()


func _warn(text: String) -> void:
	_warnings.append(text)
	push_warning("Terrain3DSanityPass: %s" % text)


func _sorted_unique(input: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = input.duplicate()
	out.sort()
	var dedup: PackedStringArray = PackedStringArray()
	var last: String = ""
	for item: String in out:
		if item == last:
			continue
		dedup.append(item)
		last = item
	return dedup
