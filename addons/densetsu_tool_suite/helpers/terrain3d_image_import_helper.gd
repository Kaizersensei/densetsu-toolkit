@tool
extends RefCounted

const TERRAIN3D_TEXTURE_PREP_URL: String = "https://terrain3d.readthedocs.io/en/latest/docs/texture_prep.html#texture-requirements"
const SUPPORTED_EXTS: Array[String] = ["png", "jpg", "jpeg", "webp", "tga", "bmp", "ktx", "exr", "hdr"]
const DIRECT_TEXTURE_EXTS: Array[String] = ["dds"]
const PARAMS_SECTION: String = "params"

var import_compress_mode: int = 2 # VRAM Compressed.
var import_normal_map_mode: int = 0 # Disabled. Terrain3D reads normal textures as packed color data.
var generate_mipmaps: bool = true
var mipmaps_limit: int = -1
var detect_3d_compress_to: int = 1
var set_high_quality: bool = true
var high_quality_enabled: bool = true # BPTC_RGBA instead of default DXT.


func apply_import_standards(paths: PackedStringArray, recursive: bool, editor_iface: EditorInterface = null, dry_run: bool = false) -> Dictionary:
	var files: PackedStringArray = _expand_paths(paths, recursive)
	var images: PackedStringArray = PackedStringArray()
	var direct_textures: PackedStringArray = PackedStringArray()
	var unsupported: PackedStringArray = PackedStringArray()
	var seen: Dictionary = {}

	for file_path: String in files:
		var normalized_path: String = file_path.strip_edges()
		if normalized_path.is_empty() or normalized_path.ends_with(".import") or normalized_path.ends_with(".uid"):
			continue
		if seen.has(normalized_path):
			continue
		seen[normalized_path] = true
		var ext: String = normalized_path.get_extension().to_lower()
		if SUPPORTED_EXTS.has(ext):
			images.append(normalized_path)
		elif DIRECT_TEXTURE_EXTS.has(ext):
			direct_textures.append(normalized_path)
		else:
			unsupported.append(normalized_path)

	var patched: PackedStringArray = PackedStringArray()
	var unchanged: PackedStringArray = PackedStringArray()
	var missing_import: PackedStringArray = PackedStringArray()
	var failed: PackedStringArray = PackedStringArray()
	var exr_warnings: PackedStringArray = PackedStringArray()
	var size_groups: Dictionary = {}

	for image_path: String in images:
		var ext: String = image_path.get_extension().to_lower()
		if ext == "exr" or ext == "hdr":
			exr_warnings.append(image_path)
		_register_image_size_group(image_path, size_groups)
		var import_path: String = image_path + ".import"
		if not FileAccess.file_exists(import_path):
			missing_import.append(image_path)
			continue
		var patch_result: int = _patch_import_file(import_path, dry_run)
		if patch_result == 1:
			patched.append(image_path)
		elif patch_result == 0:
			unchanged.append(image_path)
		else:
			failed.append(image_path)

	return {
		"ok": failed.is_empty() and missing_import.is_empty(),
		"dry_run": dry_run,
		"recursive": recursive,
		"scanned": files.size(),
		"supported_images": images.size(),
		"patched": patched.size(),
		"unchanged": unchanged.size(),
		"missing_import": missing_import,
		"failed": failed,
		"reimport_paths": patched,
		"direct_textures": direct_textures,
		"unsupported": unsupported,
		"exr_warnings": exr_warnings,
		"size_groups": size_groups,
		"reimported": 0,
		"source": TERRAIN3D_TEXTURE_PREP_URL,
	}


func _patch_import_file(import_path: String, dry_run: bool) -> int:
	var config: ConfigFile = ConfigFile.new()
	var load_err: int = config.load(import_path)
	if load_err != OK:
		push_warning("Terrain3D import standards: failed to load %s (err %d)" % [import_path, load_err])
		return -1

	var changed: bool = false
	changed = _set_param(config, "compress/mode", import_compress_mode) or changed
	changed = _set_param(config, "compress/normal_map", import_normal_map_mode) or changed
	changed = _set_param(config, "mipmaps/generate", generate_mipmaps) or changed
	changed = _set_param(config, "mipmaps/limit", mipmaps_limit) or changed
	changed = _set_param(config, "detect_3d/compress_to", detect_3d_compress_to) or changed
	if set_high_quality:
		changed = _set_param(config, "compress/high_quality", high_quality_enabled) or changed

	if not changed:
		return 0
	if dry_run:
		return 1
	var save_err: int = config.save(import_path)
	if save_err != OK:
		push_warning("Terrain3D import standards: failed to save %s (err %d)" % [import_path, save_err])
		return -1
	return 1


func _set_param(config: ConfigFile, key: String, value: Variant) -> bool:
	if config.has_section_key(PARAMS_SECTION, key) and config.get_value(PARAMS_SECTION, key) == value:
		return false
	config.set_value(PARAMS_SECTION, key, value)
	return true


func _expand_paths(paths: PackedStringArray, recursive: bool) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for raw_path: String in paths:
		var path: String = raw_path.strip_edges()
		if path.is_empty():
			continue
		if _is_resource_dir(path):
			if recursive:
				_collect_resource_files_recursive(path, out)
			else:
				_collect_resource_files_shallow(path, out)
		else:
			out.append(path)
	return out


func _is_resource_dir(path: String) -> bool:
	if path.is_empty():
		return false
	return DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path))


func _collect_resource_files_shallow(dir_path: String, out: PackedStringArray) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var name: String = dir.get_next()
		if name.is_empty():
			break
		if name.begins_with(".") or dir.current_is_dir():
			continue
		var full_path: String = dir_path.path_join(name)
		if full_path.ends_with(".import") or full_path.ends_with(".uid"):
			continue
		out.append(full_path)
	dir.list_dir_end()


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


func _register_image_size_group(path: String, size_groups: Dictionary) -> void:
	var image: Image = Image.new()
	var err: int = _load_image_for_metadata(image, path)
	if err != OK or image.is_empty():
		return
	var key: String = "%dx%d" % [image.get_width(), image.get_height()]
	if not size_groups.has(key):
		size_groups[key] = PackedStringArray()
	var group_any: Variant = size_groups[key]
	if group_any is PackedStringArray:
		var group: PackedStringArray = group_any
		group.append(path)
		size_groups[key] = group


func _load_image_for_metadata(image: Image, path: String) -> int:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return ERR_CANT_OPEN
	var ext: String = path.get_extension().to_lower()
	if ext == "png":
		return image.load_png_from_buffer(bytes)
	if ext == "jpg" or ext == "jpeg":
		return image.load_jpg_from_buffer(bytes)
	if ext == "webp":
		return image.load_webp_from_buffer(bytes)
	if ext == "tga":
		return image.load_tga_from_buffer(bytes)
	if ext == "bmp":
		return image.load_bmp_from_buffer(bytes)
	return ERR_UNAVAILABLE
