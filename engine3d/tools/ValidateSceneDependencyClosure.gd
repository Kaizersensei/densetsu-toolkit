@tool
extends SceneTree

const DEFAULT_SCAN_DIR: String = "res://Maps"
const DEFAULT_REPORT_PATH: String = "res://temp/scene_dependency_validation.txt"

const _MTL_MAP_OPTION_ARITY: Dictionary = {
	"-blendu": 1,
	"-blendv": 1,
	"-boost": 1,
	"-mm": 2,
	"-o": 3,
	"-s": 3,
	"-t": 3,
	"-texres": 1,
	"-clamp": 1,
	"-bm": 1,
	"-imfchan": 1,
	"-type": 1,
	"-cc": 1,
}

var _visited: Dictionary = {}
var _missing: Dictionary = {}
var _missing_edges: Dictionary = {}
var _edges: int = 0
var _seed_scenes: PackedStringArray = PackedStringArray()


func _init() -> void:
	var cfg: Dictionary = _parse_args(OS.get_cmdline_user_args())
	var code: int = _run(cfg)
	quit(code)


func _parse_args(args: PackedStringArray) -> Dictionary:
	var scan_dir: String = DEFAULT_SCAN_DIR
	var report_path: String = DEFAULT_REPORT_PATH
	var dump_text_path: String = ""
	var explicit_scenes: PackedStringArray = PackedStringArray()

	for arg: String in args:
		if arg.begins_with("--scan-dir="):
			scan_dir = arg.substr("--scan-dir=".length()).strip_edges()
			continue
		if arg.begins_with("--scene="):
			var scene_path: String = arg.substr("--scene=".length()).strip_edges()
			if not scene_path.is_empty():
				explicit_scenes.append(scene_path)
			continue
		if arg.begins_with("--report="):
			report_path = arg.substr("--report=".length()).strip_edges()
			continue
		if arg.begins_with("--dump-text="):
			dump_text_path = arg.substr("--dump-text=".length()).strip_edges()
			continue

	return {
		"scan_dir": scan_dir,
		"report_path": report_path,
		"dump_text_path": dump_text_path,
		"scenes": explicit_scenes,
	}


func _run(cfg: Dictionary) -> int:
	var scenes: PackedStringArray = PackedStringArray(cfg.get("scenes", PackedStringArray()))
	var scan_dir: String = str(cfg.get("scan_dir", DEFAULT_SCAN_DIR))
	var report_path: String = str(cfg.get("report_path", DEFAULT_REPORT_PATH))
	var dump_text_path: String = str(cfg.get("dump_text_path", ""))

	if scenes.is_empty() and not scan_dir.is_empty():
		_collect_scenes_from_dir(scan_dir, scenes)

	scenes = _sorted_unique(scenes)
	_seed_scenes = scenes
	if scenes.is_empty():
		push_error("ValidateSceneDependencyClosure: no scenes to validate.")
		return 1

	for scene_path: String in scenes:
		if not _exists_path(scene_path):
			_mark_missing(scene_path, "<seed_scene>")
			continue
		_collect_recursive(scene_path)

	var lines: PackedStringArray = PackedStringArray()
	lines.append("ValidateSceneDependencyClosure")
	lines.append("seed_scenes=%d" % _seed_scenes.size())
	lines.append("visited_resources=%d" % _visited.size())
	lines.append("dependency_edges=%d" % _edges)
	lines.append("missing=%d" % _missing.size())
	lines.append("")
	lines.append("[seed_scenes]")
	for s: String in _seed_scenes:
		lines.append(s)
		lines.append("  [direct_dependencies]")
		for dep_raw: String in ResourceLoader.get_dependencies(s):
			lines.append("  - %s" % dep_raw)
		if not dump_text_path.is_empty():
			var loaded: Resource = ResourceLoader.load(s)
			if loaded == null:
				lines.append("  [load_test] failed")
			else:
				var dump_target: String = dump_text_path
				if _seed_scenes.size() > 1:
					dump_target = "%s_%s.tscn" % [dump_text_path.get_basename(), s.get_file().get_basename()]
				var save_error: Error = ResourceSaver.save(loaded, dump_target)
				lines.append("  [load_test] ok class=%s save_error=%s dump=%s" % [loaded.get_class(), error_string(save_error), dump_target])

	if not _missing.is_empty():
		lines.append("")
		lines.append("[missing_paths]")
		var keys: Array = _missing.keys()
		keys.sort()
		for k: Variant in keys:
			lines.append(str(k))
		lines.append("")
		lines.append("[missing_edges]")
		for k: Variant in keys:
			var missing_path: String = str(k)
			lines.append("%s" % missing_path)
			var parents: PackedStringArray = PackedStringArray(_missing_edges.get(missing_path, PackedStringArray()))
			for parent: String in parents:
				lines.append("  <- %s" % parent)

	_write_lines(report_path, lines)
	print("ValidateSceneDependencyClosure: seeds=%d visited=%d edges=%d missing=%d report=%s" % [
		_seed_scenes.size(),
		_visited.size(),
		_edges,
		_missing.size(),
		report_path,
	])

	if not _missing.is_empty():
		push_error("ValidateSceneDependencyClosure: missing dependencies detected. See report: %s" % report_path)
		return 2
	return 0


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


func _collect_recursive(res_path: String) -> void:
	if res_path.is_empty():
		return
	if _visited.has(res_path):
		return
	_visited[res_path] = true

	if not _exists_path(res_path):
		_mark_missing(res_path, "<direct>")
		return

	_collect_file_level_deps(res_path)
	if not ResourceLoader.exists(res_path):
		return

	var deps: PackedStringArray = ResourceLoader.get_dependencies(res_path)
	for dep_raw: String in deps:
		var dep_res: String = _extract_res_path(dep_raw)
		if dep_res.is_empty():
			continue
		_edges += 1
		if not _exists_path(dep_res):
			_mark_missing(dep_res, res_path)
			continue
		_collect_recursive(dep_res)


func _collect_file_level_deps(res_path: String) -> void:
	var ext: String = res_path.get_extension().to_lower()
	match ext:
		"obj":
			for dep: String in _parse_obj_mtllib_paths(res_path):
				if not _exists_path(dep):
					_mark_missing(dep, res_path)
				else:
					_collect_recursive(dep)
		"mtl":
			for dep: String in _parse_mtl_texture_paths(res_path):
				if not _exists_path(dep):
					_mark_missing(dep, res_path)
				else:
					_collect_recursive(dep)
		"import":
			for dep: String in _parse_import_embedded_paths(res_path):
				if not _exists_path(dep):
					_mark_missing(dep, res_path)
				else:
					_collect_recursive(dep)
		"fbx":
			for dep: String in _collect_fbx_folder_dependencies_as_list(res_path):
				if not _exists_path(dep):
					_mark_missing(dep, res_path)
				else:
					_collect_recursive(dep)
		_:
			pass


func _collect_fbx_folder_dependencies_as_list(fbx_res_path: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var fbx_abs: String = ProjectSettings.globalize_path(fbx_res_path)
	var folder_abs: String = "%s.fbm" % fbx_abs.get_basename()
	if not DirAccess.dir_exists_absolute(folder_abs):
		return out
	var folder_res: String = ProjectSettings.localize_path(folder_abs)
	_list_dir_files_recursive(folder_res, out)
	return _sorted_unique(out)


func _list_dir_files_recursive(dir_res_path: String, out: PackedStringArray) -> void:
	if not dir_res_path.begins_with("res://"):
		return
	var dir: DirAccess = DirAccess.open(dir_res_path)
	if dir == null:
		return
	dir.list_dir_begin()
	while true:
		var name: String = dir.get_next()
		if name.is_empty():
			break
		if name == "." or name == "..":
			continue
		var child_res: String = dir_res_path.path_join(name)
		if dir.current_is_dir():
			_list_dir_files_recursive(child_res, out)
		else:
			out.append(child_res)
	dir.list_dir_end()


func _parse_obj_mtllib_paths(obj_res_path: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var file: FileAccess = FileAccess.open(obj_res_path, FileAccess.READ)
	if file == null:
		return out
	while not file.eof_reached():
		var raw_line: String = file.get_line().strip_edges()
		if raw_line.is_empty() or raw_line.begins_with("#"):
			continue
		if raw_line.begins_with("mtllib "):
			var ref_text: String = raw_line.substr(7).strip_edges()
			var resolved: String = _resolve_asset_relative_path(obj_res_path, ref_text)
			if not resolved.is_empty():
				out.append(resolved)
	file.close()
	return _sorted_unique(out)


func _parse_mtl_texture_paths(mtl_res_path: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var file: FileAccess = FileAccess.open(mtl_res_path, FileAccess.READ)
	if file == null:
		return out
	while not file.eof_reached():
		var line: String = file.get_line()
		var hash_idx: int = line.find("#")
		if hash_idx >= 0:
			line = line.substr(0, hash_idx)
		line = line.strip_edges()
		if line.is_empty():
			continue
		var first_space: int = line.find(" ")
		if first_space <= 0:
			continue
		var keyword: String = line.substr(0, first_space).to_lower()
		var rest: String = line.substr(first_space + 1).strip_edges()
		if rest.is_empty():
			continue
		if not (keyword.begins_with("map_") or keyword == "bump" or keyword == "disp" or keyword == "decal" or keyword == "refl" or keyword == "norm" or keyword == "normal"):
			continue
		var tex_ref: String = _mtl_extract_map_path(rest)
		if tex_ref.is_empty():
			continue
		var resolved: String = _resolve_asset_relative_path(mtl_res_path, tex_ref)
		if not resolved.is_empty():
			out.append(resolved)
	file.close()
	return _sorted_unique(out)


func _parse_import_embedded_paths(import_res_path: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var file: FileAccess = FileAccess.open(import_res_path, FileAccess.READ)
	if file == null:
		return out
	while not file.eof_reached():
		var line: String = file.get_line()
		for dep: String in _extract_res_paths_from_text_line(line):
			out.append(dep)
	file.close()
	return _sorted_unique(out)


func _mtl_extract_map_path(rest: String) -> String:
	var tokens: PackedStringArray = PackedStringArray(rest.split(" ", false))
	if tokens.is_empty():
		return ""
	var i: int = 0
	while i < tokens.size():
		var token: String = tokens[i]
		if not token.begins_with("-"):
			break
		var arity: int = int(_MTL_MAP_OPTION_ARITY.get(token.to_lower(), -1))
		if arity < 0:
			break
		i += 1 + arity
	if i >= tokens.size():
		return ""
	var parts: PackedStringArray = PackedStringArray()
	for j: int in range(i, tokens.size()):
		parts.append(tokens[j])
	return " ".join(parts).strip_edges()


func _extract_res_paths_from_text_line(line: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var start_idx: int = 0
	while true:
		var idx: int = line.find("res://", start_idx)
		if idx == -1:
			break
		var end_idx: int = line.length()
		var quoted: bool = idx > 0 and line.unicode_at(idx - 1) == 34
		if quoted:
			var q: int = line.find("\"", idx)
			if q != -1:
				end_idx = q
		else:
			for delim: String in [" ", "\t", ",", "]", "}", ")"]:
				var d: int = line.find(delim, idx)
				if d != -1 and d < end_idx:
					end_idx = d
		var dep: String = line.substr(idx, end_idx - idx).strip_edges()
		if not dep.is_empty():
			out.append(dep)
		start_idx = idx + 6
	return _sorted_unique(out)


func _resolve_asset_relative_path(base_res_path: String, raw_ref: String) -> String:
	var ref: String = raw_ref.strip_edges().trim_prefix("\"").trim_suffix("\"")
	ref = ref.replace("\\", "/")
	if ref.is_empty():
		return ""
	if ref.begins_with("res://"):
		return ref
	if ref.find("://") != -1:
		return ""
	if ref.length() >= 2 and ref.unicode_at(1) == 58:
		return ""
	var base_dir_res: String = base_res_path.get_base_dir()
	var candidate_abs: String = ProjectSettings.globalize_path(base_dir_res.path_join(ref))
	if FileAccess.file_exists(candidate_abs) or DirAccess.dir_exists_absolute(candidate_abs):
		return ProjectSettings.localize_path(candidate_abs)
	return ""


func _extract_res_path(dep: String) -> String:
	var idx: int = dep.find("res://")
	if idx == -1:
		return ""
	var s: String = dep.substr(idx)
	var delim: int = s.find("::")
	if delim != -1:
		s = s.substr(0, delim)
	return s


func _exists_path(res_path: String) -> bool:
	if not res_path.begins_with("res://"):
		return false
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	return FileAccess.file_exists(abs_path) or DirAccess.dir_exists_absolute(abs_path)


func _mark_missing(res_path: String, parent_path: String = "") -> void:
	if res_path.is_empty():
		return
	_missing[res_path] = true
	if parent_path.is_empty():
		return
	var parents: PackedStringArray = PackedStringArray(_missing_edges.get(res_path, PackedStringArray()))
	if not parents.has(parent_path):
		parents.append(parent_path)
	_missing_edges[res_path] = _sorted_unique(parents)


func _sorted_unique(paths: PackedStringArray) -> PackedStringArray:
	var map: Dictionary = {}
	for p: String in paths:
		var s: String = p.strip_edges()
		if s.is_empty():
			continue
		map[s] = true
	var keys: Array = map.keys()
	keys.sort()
	var out: PackedStringArray = PackedStringArray()
	for k: Variant in keys:
		out.append(str(k))
	return out


func _write_lines(path: String, lines: PackedStringArray) -> void:
	var abs_path: String = ProjectSettings.globalize_path(path)
	var base_dir: String = abs_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(base_dir)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("ValidateSceneDependencyClosure: cannot write %s" % path)
		return
	for line: String in lines:
		file.store_line(line)
	file.close()
