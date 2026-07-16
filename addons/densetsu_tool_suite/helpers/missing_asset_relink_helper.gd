@tool
extends RefCounted

const TEXT_RESOURCE_EXTENSIONS := {
	"tscn": true,
	"tres": true,
	"material": true,
	"theme": true,
}


func repair_active_scene_or_selection(editor_iface: EditorInterface, dry_run: bool = true) -> Dictionary:
	var scene_paths := _resolve_target_scene_paths(editor_iface)
	if scene_paths.is_empty():
		return {
			"ok": false,
			"error": "No active .tscn scene or selected .tscn files found."
		}
	return repair_scene_paths(scene_paths, dry_run)


func repair_scene_paths(scene_paths: PackedStringArray, dry_run: bool = true) -> Dictionary:
	var project_files: PackedStringArray = PackedStringArray()
	_collect_project_files("res://", project_files)
	var index := _build_filename_index(project_files)

	var visited_text_resources: Dictionary = {}
	var modified_files: PackedStringArray = PackedStringArray()
	var unresolved: Array[Dictionary] = []
	var ambiguous: Array[Dictionary] = []
	var rewrites: Array[Dictionary] = []
	var parse_failures: PackedStringArray = PackedStringArray()

	for input_path: String in scene_paths:
		_repair_text_resource_recursive(input_path, dry_run, index, visited_text_resources, modified_files, unresolved, ambiguous, rewrites, parse_failures)

	return {
		"ok": unresolved.is_empty() and ambiguous.is_empty() and parse_failures.is_empty(),
		"scene_paths": scene_paths,
		"dry_run": dry_run,
		"modified_files": modified_files,
		"rewrite_count": rewrites.size(),
		"rewrites": rewrites,
		"unresolved": unresolved,
		"ambiguous": ambiguous,
		"parse_failures": parse_failures,
	}


func _repair_text_resource_recursive(
	resource_path: String,
	dry_run: bool,
	index: Dictionary,
	visited_text_resources: Dictionary,
	modified_files: PackedStringArray,
	unresolved: Array[Dictionary],
	ambiguous: Array[Dictionary],
	rewrites: Array[Dictionary],
	parse_failures: PackedStringArray
) -> void:
	if visited_text_resources.has(resource_path):
		return
	visited_text_resources[resource_path] = true

	if not FileAccess.file_exists(resource_path):
		unresolved.append({
			"file": resource_path,
			"missing_path": resource_path,
			"reason": "Target text resource does not exist."
		})
		return

	if not _is_supported_text_resource(resource_path):
		return

	var source_text := FileAccess.get_file_as_string(resource_path)
	if source_text.is_empty() and FileAccess.get_open_error() != OK:
		parse_failures.append(resource_path)
		return

	var paths_in_file := _extract_res_paths(source_text)
	var rewritten_text := source_text
	var local_rewrites: Array[Dictionary] = []

	for referenced_path: String in paths_in_file:
		if FileAccess.file_exists(referenced_path) or ResourceLoader.exists(referenced_path):
			if _is_supported_text_resource(referenced_path):
				_repair_text_resource_recursive(referenced_path, dry_run, index, visited_text_resources, modified_files, unresolved, ambiguous, rewrites, parse_failures)
			continue
		var resolution := _resolve_missing_asset_candidate(referenced_path, resource_path, index)
		var status := str(resolution.get("status", "unresolved"))
		match status:
			"resolved":
				var replacement_path := str(resolution.get("path", ""))
				if replacement_path.is_empty():
					unresolved.append({
						"file": resource_path,
						"missing_path": referenced_path,
						"reason": "Resolved candidate was empty."
					})
					continue
				rewritten_text = rewritten_text.replace(referenced_path, replacement_path)
				var rewrite_entry := {
					"file": resource_path,
					"from": referenced_path,
					"to": replacement_path,
				}
				local_rewrites.append(rewrite_entry)
				rewrites.append(rewrite_entry)
				if _is_supported_text_resource(replacement_path):
					_repair_text_resource_recursive(replacement_path, dry_run, index, visited_text_resources, modified_files, unresolved, ambiguous, rewrites, parse_failures)
			"ambiguous":
				ambiguous.append({
					"file": resource_path,
					"missing_path": referenced_path,
					"candidates": resolution.get("candidates", PackedStringArray()),
				})
			_:
				unresolved.append({
					"file": resource_path,
					"missing_path": referenced_path,
					"reason": "No unique candidate found."
				})

	if local_rewrites.is_empty():
		return
	if not dry_run:
		var file := FileAccess.open(resource_path, FileAccess.WRITE)
		if file == null:
			parse_failures.append(resource_path)
			return
		file.store_string(rewritten_text)
		file.close()
	modified_files.append(resource_path)


func _resolve_target_scene_paths(editor_iface: EditorInterface) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if editor_iface != null:
		var root := editor_iface.get_edited_scene_root()
		if root != null:
			var scene_file_path := str(root.scene_file_path).strip_edges()
			if scene_file_path.get_extension().to_lower() == "tscn":
				out.append(scene_file_path)
		var dock: Object = editor_iface.get_file_system_dock()
		if dock != null and dock.has_method("get_selected_paths"):
			var selected_any: Variant = dock.call("get_selected_paths")
			if selected_any is PackedStringArray:
				for path_text: String in selected_any:
					if path_text.get_extension().to_lower() == "tscn":
						out.append(path_text)
			elif selected_any is Array:
				for path_any: Variant in selected_any:
					var path_text := str(path_any)
					if path_text.get_extension().to_lower() == "tscn":
						out.append(path_text)
	out.sort()
	return _unique_paths(out)


func _collect_project_files(dir_path: String, out: PackedStringArray) -> void:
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
			_collect_project_files(child_path, out)
		else:
			out.append(child_path)
	dir.list_dir_end()


func _build_filename_index(paths: PackedStringArray) -> Dictionary:
	var index: Dictionary = {}
	for path_text: String in paths:
		var file_name := path_text.get_file().to_lower()
		if file_name.is_empty():
			continue
		if not index.has(file_name):
			index[file_name] = PackedStringArray()
		var bucket: PackedStringArray = index[file_name]
		bucket.append(path_text)
		index[file_name] = bucket
	return index


func _resolve_missing_asset_candidate(missing_path: String, owner_path: String, index: Dictionary) -> Dictionary:
	var file_name := missing_path.get_file().to_lower()
	if file_name.is_empty() or not index.has(file_name):
		return {"status": "unresolved"}
	var candidates: PackedStringArray = index[file_name]
	if candidates.is_empty():
		return {"status": "unresolved"}
	if candidates.size() == 1:
		return {"status": "resolved", "path": candidates[0]}

	var owner_dir := owner_path.get_base_dir()
	var missing_parent := missing_path.get_base_dir().get_file().to_lower()
	var owner_parent := owner_dir.get_file().to_lower()
	var scored: Array[Dictionary] = []
	for candidate_path: String in candidates:
		var score := 0
		if candidate_path.get_extension().to_lower() == missing_path.get_extension().to_lower():
			score += 8
		if candidate_path.get_base_dir().get_file().to_lower() == missing_parent:
			score += 6
		if candidate_path.get_base_dir().get_file().to_lower() == owner_parent:
			score += 3
		var candidate_dir := candidate_path.get_base_dir()
		if candidate_dir.find(owner_dir) >= 0 or owner_dir.find(candidate_dir) >= 0:
			score += 2
		if candidate_path.get_basename().get_file().to_lower() == missing_path.get_basename().get_file().to_lower():
			score += 4
		scored.append({
			"path": candidate_path,
			"score": score,
		})

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("score", 0)) == int(b.get("score", 0)):
			return str(a.get("path", "")) < str(b.get("path", ""))
		return int(a.get("score", 0)) > int(b.get("score", 0))
	)
	if scored.is_empty():
		return {"status": "unresolved"}
	var best_score := int(scored[0].get("score", 0))
	var best_candidates: PackedStringArray = PackedStringArray()
	for entry: Dictionary in scored:
		if int(entry.get("score", 0)) != best_score:
			break
		best_candidates.append(str(entry.get("path", "")))
	if best_candidates.size() == 1 and best_score > 0:
		return {"status": "resolved", "path": best_candidates[0]}
	return {"status": "ambiguous", "candidates": best_candidates}


func _extract_res_paths(text: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var start_idx := 0
	while true:
		var idx := text.find("res://", start_idx)
		if idx == -1:
			break
		var end_idx := idx
		while end_idx < text.length():
			var ch := text.unicode_at(end_idx)
			if ch == 34 or ch == 39 or ch == 44 or ch == 93 or ch == 41 or ch == 32:
				break
			end_idx += 1
		out.append(text.substr(idx, end_idx - idx).strip_edges())
		start_idx = end_idx + 1
	out.sort()
	return _unique_paths(out)


func _is_supported_text_resource(path: String) -> bool:
	return TEXT_RESOURCE_EXTENSIONS.has(path.get_extension().to_lower())


func _unique_paths(paths: PackedStringArray) -> PackedStringArray:
	var seen: Dictionary = {}
	var out: PackedStringArray = PackedStringArray()
	for path_text: String in paths:
		if seen.has(path_text):
			continue
		seen[path_text] = true
		out.append(path_text)
	return out
