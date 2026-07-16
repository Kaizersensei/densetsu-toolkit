@tool
extends RefCounted

const SUPPORTED_EXTENSIONS := {
	"png": true,
	"jpg": true,
	"jpeg": true,
	"webp": true,
	"bmp": true,
	"tga": true,
}

const GENERATED_SUFFIXES := [
	"_normal",
	"_specular",
	"_ambient",
	"_ao",
	"_displacement",
	"_height",
	"_roughness",
	"_metallic",
	"_orm",
]

const DEFAULT_MAX_SOURCE_DIMENSION := 2048
const DEFAULT_MAX_FILES_PER_BATCH := 64


func generate_batch(folder_path: String, recursive: bool, options: Dictionary) -> Dictionary:
	var report := {
		"folder_path": folder_path,
		"processed_count": 0,
		"generated_files": [],
		"skipped_files": [],
		"errors": [],
	}
	var files: PackedStringArray = _collect_source_images(folder_path, recursive)
	return _generate_for_files(files, options, report)


func generate_for_paths(paths: PackedStringArray, recursive: bool, options: Dictionary) -> Dictionary:
	var report := {
		"paths": paths,
		"processed_count": 0,
		"generated_files": [],
		"skipped_files": [],
		"errors": [],
	}
	var files := PackedStringArray()
	for path in paths:
		if path.is_empty():
			continue
		var normalized_path := path
		if DirAccess.open(normalized_path) != null:
			_collect_source_images_into(normalized_path, recursive, files)
			continue
		if FileAccess.file_exists(normalized_path) and _is_supported_source_image(normalized_path.get_file()):
			files.append(normalized_path)
	return _generate_for_files(files, options, report)


func collect_generation_sources_for_paths(paths: PackedStringArray, recursive: bool) -> PackedStringArray:
	var files := PackedStringArray()
	for path in paths:
		if path.is_empty():
			continue
		var normalized_path := path
		if DirAccess.open(normalized_path) != null:
			_collect_source_images_into(normalized_path, recursive, files)
			continue
		if FileAccess.file_exists(normalized_path) and _is_supported_source_image(normalized_path.get_file()):
			files.append(normalized_path)
	return _dedupe_sorted_paths(files)


func generate_for_files_chunk(files: PackedStringArray, start_index: int, max_files: int, options: Dictionary) -> Dictionary:
	var total_files := files.size()
	var safe_start := clampi(start_index, 0, total_files)
	var chunk_limit := maxi(max_files, 1)
	var report := {
		"processed_count": 0,
		"generated_files": [],
		"skipped_files": [],
		"errors": [],
		"chunk_source_count": 0,
		"start_index": safe_start,
		"next_index": safe_start,
		"total_files": total_files,
		"done": safe_start >= total_files,
	}
	if safe_start >= total_files:
		return report
	var end_index := mini(safe_start + chunk_limit, total_files)
	for index in range(safe_start, end_index):
		var file_path := files[index]
		report["chunk_source_count"] = int(report.get("chunk_source_count", 0)) + 1
		var result: Dictionary = _generate_for_image(file_path, options)
		if result.get("status", "") == "ok":
			report["processed_count"] = int(report.get("processed_count", 0)) + 1
			report["generated_files"].append_array(result.get("generated_files", []))
		elif result.get("status", "") == "skip":
			report["skipped_files"].append(result.get("reason", file_path))
		else:
			report["errors"].append(result.get("error", "Unknown error for %s" % file_path))
	report["next_index"] = end_index
	report["done"] = end_index >= total_files
	return report


func cleanup_orphan_companion_maps_for_paths(paths: PackedStringArray, recursive: bool, delete_files: bool = true) -> Dictionary:
	var report := {
		"paths": paths,
		"scanned_count": 0,
		"companion_candidate_count": 0,
		"orphan_count": 0,
		"orphan_files": PackedStringArray(),
		"removed_files": PackedStringArray(),
		"removed_import_sidecars": PackedStringArray(),
		"kept_files": PackedStringArray(),
		"failed_removals": PackedStringArray(),
		"delete_files": delete_files,
	}
	var files := PackedStringArray()
	_collect_cleanup_candidate_paths(paths, recursive, files)
	return _cleanup_orphan_companion_files(files, report, delete_files)


func cleanup_all_companion_maps_for_paths(paths: PackedStringArray, recursive: bool, delete_files: bool = true) -> Dictionary:
	var report := {
		"paths": paths,
		"scanned_count": 0,
		"companion_candidate_count": 0,
		"target_files": PackedStringArray(),
		"removed_files": PackedStringArray(),
		"removed_import_sidecars": PackedStringArray(),
		"failed_removals": PackedStringArray(),
		"delete_files": delete_files,
	}
	var files := PackedStringArray()
	_collect_cleanup_candidate_paths(paths, recursive, files)
	return _cleanup_all_companion_files(files, report, delete_files)


func _generate_for_files(files: PackedStringArray, options: Dictionary, report: Dictionary) -> Dictionary:
	var unique_files := _dedupe_sorted_paths(files)
	var max_files := int(options.get("max_files_per_batch", DEFAULT_MAX_FILES_PER_BATCH))
	var chunk_report := generate_for_files_chunk(unique_files, 0, (max_files if max_files > 0 else unique_files.size()), options)
	report["processed_count"] = int(chunk_report.get("processed_count", 0))
	report["generated_files"] = chunk_report.get("generated_files", [])
	report["skipped_files"] = chunk_report.get("skipped_files", [])
	report["errors"] = chunk_report.get("errors", [])
	if max_files > 0 and int(chunk_report.get("next_index", 0)) < unique_files.size():
		report["skipped_files"].append("Batch limit reached at %d source images. Re-run on a smaller selection/folder to continue." % max_files)
	return report


func _dedupe_sorted_paths(files: PackedStringArray) -> PackedStringArray:
	var unique := {}
	var out := PackedStringArray()
	for file_path in files:
		if unique.has(file_path):
			continue
		unique[file_path] = true
		out.append(file_path)
	out.sort()
	return out


func _collect_source_images(folder_path: String, recursive: bool) -> PackedStringArray:
	var out := PackedStringArray()
	_collect_source_images_into(folder_path, recursive, out)
	out.sort()
	return out


func _collect_supported_images(folder_path: String, recursive: bool) -> PackedStringArray:
	var out := PackedStringArray()
	_collect_supported_images_into(folder_path, recursive, out)
	out.sort()
	return out


func _collect_cleanup_candidate_paths(paths: PackedStringArray, recursive: bool, out: PackedStringArray) -> void:
	for path in paths:
		if path.is_empty():
			continue
		var normalized_path := path
		if DirAccess.open(normalized_path) != null:
			_collect_supported_images_into(normalized_path, recursive, out)
			continue
		if FileAccess.file_exists(normalized_path) and _is_supported_image_file(normalized_path.get_file()):
			out.append(normalized_path)


func _collect_source_images_into(folder_path: String, recursive: bool, out: PackedStringArray) -> void:
	var directory := DirAccess.open(folder_path)
	if directory == null:
		return
	directory.include_hidden = false
	directory.include_navigational = false
	directory.list_dir_begin()
	while true:
		var entry := directory.get_next()
		if entry.is_empty():
			break
		var full_path := folder_path.path_join(entry)
		if directory.current_is_dir():
			if recursive:
				_collect_source_images_into(full_path, true, out)
			continue
		if not _is_supported_source_image(entry):
			continue
		out.append(full_path)
	directory.list_dir_end()


func _collect_supported_images_into(folder_path: String, recursive: bool, out: PackedStringArray) -> void:
	var directory := DirAccess.open(folder_path)
	if directory == null:
		return
	directory.include_hidden = false
	directory.include_navigational = false
	directory.list_dir_begin()
	while true:
		var entry := directory.get_next()
		if entry.is_empty():
			break
		var full_path := folder_path.path_join(entry)
		if directory.current_is_dir():
			if recursive:
				_collect_supported_images_into(full_path, true, out)
			continue
		if not _is_supported_image_file(entry):
			continue
		out.append(full_path)
	directory.list_dir_end()


func _is_supported_image_file(file_name: String) -> bool:
	var extension := file_name.get_extension().to_lower()
	return SUPPORTED_EXTENSIONS.has(extension)


func _is_supported_source_image(file_name: String) -> bool:
	if not _is_supported_image_file(file_name):
		return false
	var lower_name := file_name.get_basename().to_lower()
	for suffix in GENERATED_SUFFIXES:
		if lower_name.ends_with(suffix):
			return false
	return true


func _generate_for_image(file_path: String, options: Dictionary) -> Dictionary:
	var source_image := Image.new()
	var source_abs_path := ProjectSettings.globalize_path(file_path)
	var load_error := source_image.load(source_abs_path)
	if load_error != OK:
		return {"status": "error", "error": "Failed to load %s (%s)" % [file_path, error_string(load_error)]}
	source_image.convert(Image.FORMAT_RGBA8)
	if source_image.is_empty():
		return {"status": "error", "error": "Loaded empty image: %s" % file_path}

	var width := source_image.get_width()
	var height := source_image.get_height()
	if width <= 0 or height <= 0:
		return {"status": "error", "error": "Invalid image size for %s" % file_path}
	var max_source_dimension := int(options.get("max_source_dimension", DEFAULT_MAX_SOURCE_DIMENSION))
	if max_source_dimension > 0 and (width > max_source_dimension or height > max_source_dimension):
		var scale := minf(float(max_source_dimension) / float(width), float(max_source_dimension) / float(height))
		var resized_width := maxi(1, int(round(float(width) * scale)))
		var resized_height := maxi(1, int(round(float(height) * scale)))
		source_image.resize(resized_width, resized_height, Image.INTERPOLATE_LANCZOS)
		width = source_image.get_width()
		height = source_image.get_height()

	var height_data: PackedFloat32Array = _build_height_data(source_image, options)
	var output_dir := file_path.get_base_dir()
	var base_name := file_path.get_file().get_basename()
	var generated_files: Array[String] = []
	var only_missing := bool(options.get("only_generate_missing", true))
	var generate_normal := bool(options.get("generate_normal", true))
	var generate_ambient := bool(options.get("generate_ambient", true))
	var generate_specular := bool(options.get("generate_specular", true))
	var generate_displacement := bool(options.get("generate_displacement", true))
	var generate_orm := bool(options.get("generate_orm", true))
	if not generate_normal and not generate_ambient and not generate_specular and not generate_displacement and not generate_orm:
		return {"status": "skip", "reason": "No enabled companion-map outputs for %s" % file_path}

	var ambient_image: Image = null
	var specular_image: Image = null
	var displacement_image: Image = null

	if generate_normal:
		var normal_image := _build_normal_map(height_data, width, height, options)
		var normal_path := output_dir.path_join("%s_normal.png" % base_name)
		if _write_output(normal_image, normal_path, only_missing):
			generated_files.append(normal_path)

	if generate_ambient or generate_orm:
		ambient_image = _build_ambient_map(height_data, width, height, options)
		if generate_ambient:
			var ambient_path := output_dir.path_join("%s_ambient.png" % base_name)
			if _write_output(ambient_image, ambient_path, only_missing):
				generated_files.append(ambient_path)

	if generate_specular or generate_orm:
		specular_image = _build_specular_map(height_data, width, height, options)
		if generate_specular:
			var specular_path := output_dir.path_join("%s_specular.png" % base_name)
			if _write_output(specular_image, specular_path, only_missing):
				generated_files.append(specular_path)

	if generate_displacement or generate_orm:
		displacement_image = _build_displacement_map(height_data, width, height, options)
		if generate_displacement:
			var displacement_path := output_dir.path_join("%s_displacement.png" % base_name)
			if _write_output(displacement_image, displacement_path, only_missing):
				generated_files.append(displacement_path)

	if generate_orm:
		var packed_orm_image := _build_packed_companion_orm(ambient_image, displacement_image, specular_image)
		var packed_orm_path := output_dir.path_join("%s_orm.png" % base_name)
		if _write_output(packed_orm_image, packed_orm_path, only_missing):
			generated_files.append(packed_orm_path)

	if generated_files.is_empty():
		return {"status": "skip", "reason": "No files generated for %s" % file_path}
	return {"status": "ok", "generated_files": generated_files}


func _build_height_data(source_image: Image, options: Dictionary) -> PackedFloat32Array:
	var width := source_image.get_width()
	var height := source_image.get_height()
	var pixels := PackedFloat32Array()
	pixels.resize(width * height)
	var source_bytes := source_image.get_data()
	var invert_height := bool(options.get("invert_height", false))
	for y in height:
		var row_offset := y * width
		for x in width:
			var byte_offset := (row_offset + x) * 4
			var luminance := (
				float(source_bytes[byte_offset]) * 0.2126
				+ float(source_bytes[byte_offset + 1]) * 0.7152
				+ float(source_bytes[byte_offset + 2]) * 0.0722
			) / 255.0
			pixels[row_offset + x] = 1.0 - luminance if invert_height else luminance
	var blur_radius := int(options.get("preblur_radius", 0))
	if blur_radius > 0:
		pixels = _box_blur_scalar(pixels, width, height, blur_radius)
	return pixels


func _build_normal_map(height_data: PackedFloat32Array, width: int, height: int, options: Dictionary) -> Image:
	var out_data := PackedByteArray()
	out_data.resize(width * height * 4)
	var strength := float(options.get("normal_strength", 4.0))
	var wrap_sampling := bool(options.get("wrap_sampling", false))
	var invert_green := bool(options.get("invert_green", true))
	if not wrap_sampling:
		return _build_normal_map_clamped(height_data, width, height, strength, invert_green, out_data)
	for y in height:
		var row_offset := y * width
		for x in width:
			var left := _sample_scalar(height_data, width, height, x - 1, y, wrap_sampling)
			var right := _sample_scalar(height_data, width, height, x + 1, y, wrap_sampling)
			var up := _sample_scalar(height_data, width, height, x, y - 1, wrap_sampling)
			var down := _sample_scalar(height_data, width, height, x, y + 1, wrap_sampling)
			var dx := (left - right) * strength
			var dy := (up - down) * strength
			if invert_green:
				dy = -dy
			var inv_len := 1.0 / sqrt(dx * dx + dy * dy + 1.0)
			var byte_offset := (row_offset + x) * 4
			out_data[byte_offset] = _byte_from_unit(dx * inv_len * 0.5 + 0.5)
			out_data[byte_offset + 1] = _byte_from_unit(dy * inv_len * 0.5 + 0.5)
			out_data[byte_offset + 2] = _byte_from_unit(inv_len * 0.5 + 0.5)
			out_data[byte_offset + 3] = 255
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, out_data)


func _build_normal_map_clamped(height_data: PackedFloat32Array, width: int, height: int, strength: float, invert_green: bool, out_data: PackedByteArray) -> Image:
	for y in height:
		var row_offset := y * width
		var up_row_offset := maxi(y - 1, 0) * width
		var down_row_offset := mini(y + 1, height - 1) * width
		for x in width:
			var left_x := maxi(x - 1, 0)
			var right_x := mini(x + 1, width - 1)
			var left := height_data[row_offset + left_x]
			var right := height_data[row_offset + right_x]
			var up := height_data[up_row_offset + x]
			var down := height_data[down_row_offset + x]
			var dx := (left - right) * strength
			var dy := (up - down) * strength
			if invert_green:
				dy = -dy
			var inv_len := 1.0 / sqrt(dx * dx + dy * dy + 1.0)
			var byte_offset := (row_offset + x) * 4
			out_data[byte_offset] = clampi(int(round((dx * inv_len * 0.5 + 0.5) * 255.0)), 0, 255)
			out_data[byte_offset + 1] = clampi(int(round((dy * inv_len * 0.5 + 0.5) * 255.0)), 0, 255)
			out_data[byte_offset + 2] = clampi(int(round((inv_len * 0.5 + 0.5) * 255.0)), 0, 255)
			out_data[byte_offset + 3] = 255
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, out_data)


func _build_ambient_map(height_data: PackedFloat32Array, width: int, height: int, options: Dictionary) -> Image:
	var out_data := PackedByteArray()
	out_data.resize(width * height)
	var blur_radius := int(options.get("ambient_radius", 6))
	var strength := float(options.get("ambient_strength", 1.0))
	var bias := float(options.get("ambient_bias", 0.0))
	var blurred := _box_blur_scalar(height_data, width, height, blur_radius)
	for y in height:
		var row_offset := y * width
		for x in width:
			var idx := row_offset + x
			var cavity := clamp((blurred[idx] - height_data[idx]) * strength * 2.0 + bias, 0.0, 1.0)
			var value := clamp(1.0 - cavity, 0.0, 1.0)
			out_data[idx] = _byte_from_unit(value)
	return Image.create_from_data(width, height, false, Image.FORMAT_L8, out_data)


func _build_specular_map(height_data: PackedFloat32Array, width: int, height: int, options: Dictionary) -> Image:
	var out_data := PackedByteArray()
	out_data.resize(width * height)
	var power := max(float(options.get("specular_power", 1.35)), 0.001)
	var strength := float(options.get("specular_strength", 1.0))
	var blur_radius := int(options.get("specular_radius", 1))
	var data := height_data
	if blur_radius > 0:
		data = _box_blur_scalar(height_data, width, height, blur_radius)
	for y in height:
		var row_offset := y * width
		for x in width:
			var idx := row_offset + x
			var height_value := data[idx]
			var value := pow(clamp(1.0 - height_value, 0.0, 1.0), power) * strength
			out_data[idx] = _byte_from_unit(value)
	return Image.create_from_data(width, height, false, Image.FORMAT_L8, out_data)


func _build_displacement_map(height_data: PackedFloat32Array, width: int, height: int, options: Dictionary) -> Image:
	var out_data := PackedByteArray()
	out_data.resize(width * height)
	var contrast := float(options.get("displacement_contrast", 1.0))
	var bias := float(options.get("displacement_bias", 0.0))
	for y in height:
		var row_offset := y * width
		for x in width:
			var idx := row_offset + x
			var value := (height_data[idx] - 0.5) * contrast + 0.5 + bias
			out_data[idx] = _byte_from_unit(value)
	return Image.create_from_data(width, height, false, Image.FORMAT_L8, out_data)


func _build_packed_companion_orm(ambient_image: Image, displacement_image: Image, specular_image: Image) -> Image:
	var width := ambient_image.get_width()
	var height := ambient_image.get_height()
	var ambient_bytes := ambient_image.get_data()
	var displacement_bytes := displacement_image.get_data()
	var specular_bytes := specular_image.get_data()
	var out_data := PackedByteArray()
	out_data.resize(width * height * 4)
	for index in range(width * height):
		var pixel_offset := index * 4
		out_data[pixel_offset] = ambient_bytes[index]
		out_data[pixel_offset + 1] = displacement_bytes[index]
		out_data[pixel_offset + 2] = specular_bytes[index]
		out_data[pixel_offset + 3] = 255
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, out_data)


func _write_output(image: Image, output_path: String, only_missing: bool) -> bool:
	if only_missing and FileAccess.file_exists(output_path):
		return false
	var directory := ProjectSettings.globalize_path(output_path.get_base_dir())
	if not DirAccess.dir_exists_absolute(directory):
		DirAccess.make_dir_recursive_absolute(directory)
	var save_error := image.save_png(ProjectSettings.globalize_path(output_path))
	return save_error == OK


func _cleanup_orphan_companion_files(files: PackedStringArray, report: Dictionary, delete_files: bool) -> Dictionary:
	var unique: Dictionary = {}
	var orphan_files: PackedStringArray = report.get("orphan_files", PackedStringArray())
	var kept_files: PackedStringArray = report.get("kept_files", PackedStringArray())
	var removed_files: PackedStringArray = report.get("removed_files", PackedStringArray())
	var removed_import_sidecars: PackedStringArray = report.get("removed_import_sidecars", PackedStringArray())
	var failed_removals: PackedStringArray = report.get("failed_removals", PackedStringArray())
	for file_path: String in files:
		if unique.has(file_path):
			continue
		unique[file_path] = true
		report["scanned_count"] = int(report.get("scanned_count", 0)) + 1
		var companion_suffix: String = _get_companion_suffix(file_path.get_file())
		if companion_suffix.is_empty():
			continue
		report["companion_candidate_count"] = int(report.get("companion_candidate_count", 0)) + 1
		if _origin_image_exists_for_companion(file_path, companion_suffix):
			kept_files.append(file_path)
			continue
		orphan_files.append(file_path)
		report["orphan_count"] = int(report.get("orphan_count", 0)) + 1
		if not delete_files:
			continue
		if _remove_file(file_path):
			removed_files.append(file_path)
		elif FileAccess.file_exists(file_path):
			failed_removals.append(file_path)
		var import_sidecar_path := "%s.import" % file_path
		if FileAccess.file_exists(import_sidecar_path):
			if _remove_file(import_sidecar_path):
				removed_import_sidecars.append(import_sidecar_path)
			elif FileAccess.file_exists(import_sidecar_path):
				failed_removals.append(import_sidecar_path)
	report["orphan_files"] = orphan_files
	report["kept_files"] = kept_files
	report["removed_files"] = removed_files
	report["removed_import_sidecars"] = removed_import_sidecars
	report["failed_removals"] = failed_removals
	return report


func _cleanup_all_companion_files(files: PackedStringArray, report: Dictionary, delete_files: bool) -> Dictionary:
	var unique: Dictionary = {}
	var target_files: PackedStringArray = report.get("target_files", PackedStringArray())
	var removed_files: PackedStringArray = report.get("removed_files", PackedStringArray())
	var removed_import_sidecars: PackedStringArray = report.get("removed_import_sidecars", PackedStringArray())
	var failed_removals: PackedStringArray = report.get("failed_removals", PackedStringArray())
	for file_path: String in files:
		if unique.has(file_path):
			continue
		unique[file_path] = true
		report["scanned_count"] = int(report.get("scanned_count", 0)) + 1
		if _get_companion_suffix(file_path.get_file()).is_empty():
			continue
		report["companion_candidate_count"] = int(report.get("companion_candidate_count", 0)) + 1
		target_files.append(file_path)
		if not delete_files:
			continue
		if _remove_file(file_path):
			removed_files.append(file_path)
		elif FileAccess.file_exists(file_path):
			failed_removals.append(file_path)
		var import_sidecar_path := "%s.import" % file_path
		if FileAccess.file_exists(import_sidecar_path):
			if _remove_file(import_sidecar_path):
				removed_import_sidecars.append(import_sidecar_path)
			elif FileAccess.file_exists(import_sidecar_path):
				failed_removals.append(import_sidecar_path)
	report["target_files"] = target_files
	report["removed_files"] = removed_files
	report["removed_import_sidecars"] = removed_import_sidecars
	report["failed_removals"] = failed_removals
	return report


func _get_companion_suffix(file_name: String) -> String:
	if not _is_supported_image_file(file_name):
		return ""
	var lower_base_name := file_name.get_basename().to_lower()
	for suffix: String in GENERATED_SUFFIXES:
		if lower_base_name.ends_with(suffix):
			return suffix
	return ""


func _origin_image_exists_for_companion(companion_path: String, companion_suffix: String) -> bool:
	if companion_suffix.is_empty():
		return false
	var companion_base_name := companion_path.get_file().get_basename()
	if companion_base_name.length() <= companion_suffix.length():
		return false
	var origin_base_name := companion_base_name.substr(0, companion_base_name.length() - companion_suffix.length())
	if origin_base_name.is_empty():
		return false
	var base_dir := companion_path.get_base_dir()
	var directory := DirAccess.open(base_dir)
	if directory == null:
		return false
	var origin_base_name_lower := origin_base_name.to_lower()
	directory.include_hidden = false
	directory.include_navigational = false
	directory.list_dir_begin()
	while true:
		var entry := directory.get_next()
		if entry.is_empty():
			break
		if directory.current_is_dir():
			continue
		if not _is_supported_image_file(entry):
			continue
		if entry.get_basename().to_lower() == origin_base_name_lower:
			directory.list_dir_end()
			return true
	directory.list_dir_end()
	return false


func _remove_file(res_path: String) -> bool:
	if not FileAccess.file_exists(res_path):
		return true
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(res_path)) == OK


func _byte_from_unit(value: float) -> int:
	return clampi(int(round(clampf(value, 0.0, 1.0) * 255.0)), 0, 255)


func _box_blur_scalar(data: PackedFloat32Array, width: int, height: int, radius: int) -> PackedFloat32Array:
	if radius <= 0:
		return data
	if width <= 0 or height <= 0:
		return data
	var window_size := radius * 2 + 1
	var horizontal := PackedFloat32Array()
	horizontal.resize(data.size())
	for y in height:
		var row_start := y * width
		var total := 0.0
		for ox in range(-radius, radius + 1):
			var sx := clampi(ox, 0, width - 1)
			total += data[row_start + sx]
		for x in width:
			horizontal[row_start + x] = total / float(window_size)
			var remove_x := clampi(x - radius, 0, width - 1)
			var add_x := clampi(x + radius + 1, 0, width - 1)
			total += data[row_start + add_x] - data[row_start + remove_x]
	var out := PackedFloat32Array()
	out.resize(data.size())
	for x in width:
		var total := 0.0
		for oy in range(-radius, radius + 1):
			var sy := clampi(oy, 0, height - 1)
			total += horizontal[sy * width + x]
		for y in height:
			out[y * width + x] = total / float(window_size)
			var remove_y := clampi(y - radius, 0, height - 1)
			var add_y := clampi(y + radius + 1, 0, height - 1)
			total += horizontal[add_y * width + x] - horizontal[remove_y * width + x]
	return out


func _sample_scalar(data: PackedFloat32Array, width: int, height: int, x: int, y: int, wrap_sampling: bool) -> float:
	if wrap_sampling:
		var sx := posmod(x, width)
		var sy := posmod(y, height)
		return data[sy * width + sx]
	var clamped_x := clamp(x, 0, width - 1)
	var clamped_y := clamp(y, 0, height - 1)
	return data[clamped_y * width + clamped_x]
