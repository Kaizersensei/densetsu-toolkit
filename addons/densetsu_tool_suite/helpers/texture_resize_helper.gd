@tool
extends RefCounted

const MODE_OVERWRITE: int = 0
const MODE_COPY: int = 1
const COPY_SUFFIX: String = "_pot"
const POT_BUCKETS := [512, 1024, 2048, 4096]
const SUPPORTED_EXTS := ["png", "jpg", "jpeg", "webp", "bmp", "tga"]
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


func _resize_paths(paths: PackedStringArray, mode: int) -> void:
	if paths.is_empty():
		push_warning("Select texture files or folders in the FileSystem dock first.")
		return
	var files: PackedStringArray = collect_source_images_for_paths(paths, true)
	if files.is_empty():
		push_warning("No supported source textures found in selection.")
		return
	var longest_target := 1024
	var config := {
		"do_upscale": false,
		"upscale_mode": "xbrz_2x",
		"do_pot": true,
		"pot_longest_side": longest_target,
		"output_mode": mode,
	}
	var report := process_files_chunk(files, 0, files.size(), config, null)
	print("Texture POT resize summary: processed=%d skipped=%d failed=%d target=%d" % [
		int(report.get("processed_count", 0)),
		PackedStringArray(report.get("skipped_files", PackedStringArray())).size(),
		PackedStringArray(report.get("errors", PackedStringArray())).size(),
		longest_target,
	])


func collect_source_images_for_paths(paths: PackedStringArray, recursive: bool) -> PackedStringArray:
	var out := PackedStringArray()
	for path in paths:
		if path.is_empty():
			continue
		if _is_dir(path):
			_collect_source_images_into(path, recursive, out)
		elif FileAccess.file_exists(path) and _is_supported_source_image(path.get_file()):
			out.append(path)
	return _dedupe_sorted_paths(out)


func process_files_chunk(files: PackedStringArray, start_index: int, max_files: int, config: Dictionary, upscaler: Object) -> Dictionary:
	var total_files := files.size()
	var safe_start := clampi(start_index, 0, total_files)
	var chunk_limit := maxi(max_files, 1)
	var report := {
		"processed_count": 0,
		"saved_files": PackedStringArray(),
		"final_files": PackedStringArray(),
		"skipped_files": PackedStringArray(),
		"errors": PackedStringArray(),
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
		var result := process_single_file(file_path, config, upscaler)
		var status := str(result.get("status", "error"))
		match status:
			"ok":
				report["processed_count"] = int(report.get("processed_count", 0)) + 1
				var saved_files: PackedStringArray = report.get("saved_files", PackedStringArray())
				var final_files: PackedStringArray = report.get("final_files", PackedStringArray())
				var final_path := str(result.get("final_path", file_path))
				final_files.append(final_path)
				if bool(result.get("saved", false)):
					saved_files.append(final_path)
				report["saved_files"] = saved_files
				report["final_files"] = final_files
			"skip":
				var skipped_files: PackedStringArray = report.get("skipped_files", PackedStringArray())
				skipped_files.append(str(result.get("reason", file_path)))
				report["skipped_files"] = skipped_files
				var passthrough_files: PackedStringArray = report.get("final_files", PackedStringArray())
				var passthrough_path := str(result.get("final_path", file_path))
				if not passthrough_path.is_empty():
					passthrough_files.append(passthrough_path)
				report["final_files"] = passthrough_files
			_:
				var errors: PackedStringArray = report.get("errors", PackedStringArray())
				errors.append(str(result.get("error", "Unknown error for %s" % file_path)))
				report["errors"] = errors
	report["next_index"] = end_index
	report["done"] = end_index >= total_files
	report["saved_files"] = _dedupe_sorted_paths(report.get("saved_files", PackedStringArray()))
	report["final_files"] = _dedupe_sorted_paths(report.get("final_files", PackedStringArray()))
	report["skipped_files"] = _dedupe_sorted_paths(report.get("skipped_files", PackedStringArray()))
	report["errors"] = _dedupe_sorted_paths(report.get("errors", PackedStringArray()))
	return report


func process_single_file(src_path: String, config: Dictionary, upscaler: Object) -> Dictionary:
	var source_image := Image.new()
	var load_error := source_image.load(src_path)
	if load_error != OK:
		return {"status": "error", "error": "Failed to load %s (%s)" % [src_path, error_string(load_error)]}
	if source_image.is_empty():
		return {"status": "error", "error": "Texture utility: empty image %s" % src_path}
	source_image.convert(Image.FORMAT_RGBA8)
	var output_mode := int(config.get("output_mode", MODE_OVERWRITE))
	var do_upscale := bool(config.get("do_upscale", false))
	var do_pot := bool(config.get("do_pot", false))
	var generation_only := not do_upscale and not do_pot
	var final_image: Image = source_image.duplicate()
	var stage_notes := PackedStringArray()
	var did_change := false
	var target_longest := int(config.get("pot_longest_side", 1024))
	var safe_target_longest := _nearest_bucket(target_longest)
	if do_upscale:
		var current_longest := maxi(final_image.get_width(), final_image.get_height())
		if current_longest != safe_target_longest:
			if upscaler == null or not upscaler.has_method("upscale_image"):
				return {"status": "error", "error": "Texture utility: xBRZ upscale backend is unavailable for %s." % src_path}
			var upscale_mode := str(config.get("upscale_mode", "xbrz_2x"))
			var upscale_result: Variant = upscaler.call("upscale_image", final_image, upscale_mode)
			if not (upscale_result is Image):
				return {"status": "error", "error": "Texture utility: upscale backend returned an invalid image for %s." % src_path}
			final_image = (upscale_result as Image)
			final_image.convert(Image.FORMAT_RGBA8)
			stage_notes.append(_suffix_from_upscale_mode(upscale_mode))
			did_change = true
	if do_pot:
		var target_size := compute_pot_target_size(final_image.get_width(), final_image.get_height(), target_longest)
		if target_size.x <= 0 or target_size.y <= 0:
			return {"status": "error", "error": "Texture utility: invalid PoT target size for %s." % src_path}
		if final_image.get_width() != target_size.x or final_image.get_height() != target_size.y:
			final_image.resize(target_size.x, target_size.y, Image.INTERPOLATE_NEAREST)
			did_change = true
		stage_notes.append("pot%d" % target_longest)
	if generation_only:
		return {
			"status": "skip",
			"reason": "Generation-only passthrough: %s" % src_path,
			"saved": false,
			"final_path": src_path,
			"stages": stage_notes,
		}
	if not did_change:
		return {
			"status": "skip",
			"reason": "No resize required: %s" % src_path,
			"saved": false,
			"final_path": src_path,
			"stages": stage_notes,
		}
	var output_path := src_path
	if output_mode == MODE_COPY:
		output_path = derive_pipeline_copy_path(src_path, stage_notes)
	var save_error := _save_image(final_image, output_path, output_mode)
	if save_error != OK:
		return {"status": "error", "error": "Texture utility: failed to save %s (%s)" % [output_path, error_string(save_error)]}
	return {
		"status": "ok",
		"saved": true,
		"final_path": output_path,
		"source_size": Vector2i(source_image.get_width(), source_image.get_height()),
		"final_size": Vector2i(final_image.get_width(), final_image.get_height()),
		"stages": stage_notes,
	}


func compute_pot_target_size(width: int, height: int, longest_side_target: int) -> Vector2i:
	if width <= 0 or height <= 0:
		return Vector2i.ZERO
	var safe_longest := _nearest_bucket(longest_side_target)
	var current_longest := maxi(width, height)
	var current_shortest := mini(width, height)
	if current_longest <= 0 or current_shortest <= 0:
		return Vector2i.ZERO
	var scaled_shortest := int(round(float(current_shortest) * (float(safe_longest) / float(current_longest))))
	var safe_shortest := _nearest_bucket(scaled_shortest)
	if width >= height:
		return Vector2i(safe_longest, safe_shortest)
	return Vector2i(safe_shortest, safe_longest)


func derive_pipeline_copy_path(src_path: String, stage_notes: PackedStringArray) -> String:
	var ext := src_path.get_extension().to_lower()
	var base := src_path.get_basename()
	var suffix := COPY_SUFFIX if stage_notes.is_empty() else "_" + "_".join(stage_notes)
	if ext == "png" or ext == "jpg" or ext == "jpeg" or ext == "webp":
		return "%s%s.%s" % [base, suffix, ext]
	return "%s%s.png" % [base, suffix]


func list_supported_buckets() -> PackedInt32Array:
	return PackedInt32Array(POT_BUCKETS)


func is_supported_source_image_path(path: String) -> bool:
	return FileAccess.file_exists(path) and _is_supported_source_image(path.get_file())


func is_generated_companion_map_path(path: String) -> bool:
	var lower_name := path.get_file().get_basename().to_lower()
	for suffix in GENERATED_SUFFIXES:
		if lower_name.ends_with(suffix):
			return true
	return false


func _dedupe_sorted_paths(files: PackedStringArray) -> PackedStringArray:
	var unique := {}
	var out := PackedStringArray()
	for file_path in files:
		if file_path.is_empty() or unique.has(file_path):
			continue
		unique[file_path] = true
		out.append(file_path)
	out.sort()
	return out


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


func _is_supported_source_image(file_name: String) -> bool:
	if not _is_supported_image_file(file_name):
		return false
	var lower_name := file_name.get_basename().to_lower()
	for suffix in GENERATED_SUFFIXES:
		if lower_name.ends_with(suffix):
			return false
	return true


func _is_supported_image_file(file_name: String) -> bool:
	return SUPPORTED_EXTS.has(file_name.get_extension().to_lower())


func _is_dir(path: String) -> bool:
	if path.is_empty():
		return false
	var absolute_path := ProjectSettings.globalize_path(path)
	return DirAccess.dir_exists_absolute(absolute_path)


func _nearest_bucket(value: int) -> int:
	var safe_value := maxi(value, int(POT_BUCKETS[0]))
	var nearest: int = int(POT_BUCKETS[0])
	var nearest_distance := absi(safe_value - nearest)
	for bucket in POT_BUCKETS:
		var bucket_value := int(bucket)
		var distance := absi(safe_value - bucket_value)
		if distance < nearest_distance:
			nearest = bucket_value
			nearest_distance = distance
	return nearest


func _save_image(image: Image, path: String, mode: int) -> int:
	var ext := path.get_extension().to_lower()
	if ext == "png":
		return image.save_png(path)
	if ext == "jpg" or ext == "jpeg":
		return image.save_jpg(path)
	if ext == "webp":
		return image.save_webp(path)
	if mode == MODE_OVERWRITE:
		push_warning("Texture utility: overwrite not supported for ." + ext + " (" + path + "), use copy mode.")
		return ERR_UNAVAILABLE
	return image.save_png(path.get_basename() + ".png")


func _suffix_from_upscale_mode(mode: String) -> String:
	match mode:
		"xbrz_2x":
			return "xbrz2"
		"xbrz_4x":
			return "xbrz4"
		"xbrz_6x":
			return "xbrz6"
		_:
			return mode.to_lower().replace(" ", "_")
