@tool
extends RefCounted


func cleanup_orphan_import_sidecars(root_dir: String = "res://", delete_files: bool = false) -> Dictionary:
	var import_paths: PackedStringArray = PackedStringArray()
	_collect_import_files(root_dir, import_paths)
	import_paths.sort()

	var orphan_sidecars: PackedStringArray = PackedStringArray()
	var removed_sidecars: PackedStringArray = PackedStringArray()
	var removed_cache_files: PackedStringArray = PackedStringArray()
	var failed_removals: PackedStringArray = PackedStringArray()

	for import_path: String in import_paths:
		var source_path: String = import_path.trim_suffix(".import")
		if ResourceLoader.exists(source_path) or FileAccess.file_exists(source_path):
			continue
		orphan_sidecars.append(import_path)
		if not delete_files:
			continue
		for cache_path: String in _parse_import_cache_paths(import_path):
			if _remove_file(cache_path):
				removed_cache_files.append(cache_path)
			elif FileAccess.file_exists(cache_path):
				failed_removals.append(cache_path)
		if _remove_file(import_path):
			removed_sidecars.append(import_path)
		elif FileAccess.file_exists(import_path):
			failed_removals.append(import_path)

	return {
		"ok": true,
		"root_dir": root_dir,
		"scanned_count": import_paths.size(),
		"orphan_count": orphan_sidecars.size(),
		"orphan_sidecars": orphan_sidecars,
		"removed_sidecars": removed_sidecars,
		"removed_cache_files": removed_cache_files,
		"failed_removals": failed_removals,
		"delete_files": delete_files,
	}


func _collect_import_files(dir_path: String, out: PackedStringArray) -> void:
	if not dir_path.begins_with("res://"):
		return
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var name := dir.get_next()
		if name.is_empty():
			break
		if name == "." or name == "..":
			continue
		var child_path := dir_path.path_join(name)
		if dir.current_is_dir():
			if name == ".godot":
				continue
			_collect_import_files(child_path, out)
		elif child_path.ends_with(".import"):
			out.append(child_path)
	dir.list_dir_end()


func _parse_import_cache_paths(import_path: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var file := FileAccess.open(import_path, FileAccess.READ)
	if file == null:
		return out
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.is_empty():
			continue
		if line.begins_with("path=\"res://"):
			var remap_path := _extract_quoted_value(line)
			if not remap_path.is_empty():
				out.append(remap_path)
		elif line.begins_with("dest_files="):
			for path_text: String in _extract_res_paths_from_text(line):
				out.append(path_text)
	file.close()
	out.sort()
	return _unique_paths(out)


func _extract_quoted_value(line: String) -> String:
	var first_quote := line.find("\"")
	if first_quote < 0:
		return ""
	var second_quote := line.find("\"", first_quote + 1)
	if second_quote <= first_quote:
		return ""
	return line.substr(first_quote + 1, second_quote - first_quote - 1)


func _extract_res_paths_from_text(text: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var start_idx := 0
	while true:
		var idx := text.find("res://", start_idx)
		if idx == -1:
			break
		var end_idx := idx
		while end_idx < text.length():
			var ch := text.unicode_at(end_idx)
			if ch == 34 or ch == 44 or ch == 93:
				break
			end_idx += 1
		out.append(text.substr(idx, end_idx - idx).strip_edges())
		start_idx = end_idx + 1
	return out


func _remove_file(res_path: String) -> bool:
	if not FileAccess.file_exists(res_path):
		return true
	var abs_path := ProjectSettings.globalize_path(res_path)
	return DirAccess.remove_absolute(abs_path) == OK


func _unique_paths(paths: PackedStringArray) -> PackedStringArray:
	var seen: Dictionary = {}
	var out: PackedStringArray = PackedStringArray()
	for path_text: String in paths:
		if seen.has(path_text):
			continue
		seen[path_text] = true
		out.append(path_text)
	return out
