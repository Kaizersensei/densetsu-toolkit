extends SceneTree

const HELP_TEXT := "Usage:\n" \
	+ "  --scene=res://path/to/scene.tscn\n" \
	+ "  --baseline=res://path/to/baseline.txt\n" \
	+ "  [--write-baseline]\n" \
	+ "  [--max-diff=40]\n"


func _init() -> void:
	var argv: PackedStringArray = OS.get_cmdline_user_args()
	if argv.is_empty():
		argv = OS.get_cmdline_args()
	var cfg: Dictionary = _parse_args(argv)
	if cfg.get("help", false):
		print(HELP_TEXT)
		quit(0)
		return

	var scene_path: String = String(cfg.get("scene", ""))
	var baseline_path: String = String(cfg.get("baseline", ""))
	var write_baseline: bool = bool(cfg.get("write_baseline", false))
	var max_diff: int = int(cfg.get("max_diff", 40))

	if scene_path == "" or baseline_path == "":
		push_error("ActorSceneStructureGuard: --scene and --baseline are required.")
		print(HELP_TEXT)
		quit(2)
		return

	var lines: PackedStringArray = _build_scene_signature(scene_path)
	if lines.is_empty():
		push_error("ActorSceneStructureGuard: failed to build signature for %s" % scene_path)
		quit(3)
		return

	if write_baseline:
		var write_err: Error = _write_lines(baseline_path, lines)
		if write_err != OK:
			push_error("ActorSceneStructureGuard: failed writing baseline %s (err=%d)" % [baseline_path, write_err])
			quit(4)
			return
		print("ActorSceneStructureGuard: baseline written: %s (%d lines)" % [baseline_path, lines.size()])
		quit(0)
		return

	var baseline_lines: PackedStringArray = _read_lines(baseline_path)
	if baseline_lines.is_empty():
		push_error("ActorSceneStructureGuard: baseline is missing/empty: %s" % baseline_path)
		quit(5)
		return

	var cmp: Dictionary = _compare_lines(baseline_lines, lines)
	var removed: PackedStringArray = cmp.get("removed", PackedStringArray())
	var added: PackedStringArray = cmp.get("added", PackedStringArray())

	if removed.is_empty() and added.is_empty():
		print("ActorSceneStructureGuard: OK no node-structure drift detected.")
		quit(0)
		return

	push_error("ActorSceneStructureGuard: structure drift detected.")
	print("Baseline: %s" % baseline_path)
	print("Scene: %s" % scene_path)
	print("Removed: %d  Added: %d" % [removed.size(), added.size()])
	_print_preview("Removed", removed, max_diff)
	_print_preview("Added", added, max_diff)
	quit(6)


func _parse_args(args: PackedStringArray) -> Dictionary:
	var out: Dictionary = {
		"help": false,
		"scene": "",
		"baseline": "",
		"write_baseline": false,
		"max_diff": 40,
	}
	for raw in args:
		var a: String = String(raw)
		if a == "--help" or a == "-h":
			out["help"] = true
		elif a == "--write-baseline":
			out["write_baseline"] = true
		elif a.begins_with("--scene="):
			out["scene"] = a.substr("--scene=".length())
		elif a.begins_with("--baseline="):
			out["baseline"] = a.substr("--baseline=".length())
		elif a.begins_with("--max-diff="):
			out["max_diff"] = int(a.substr("--max-diff=".length()))
	return out


func _build_scene_signature(scene_path: String) -> PackedStringArray:
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		return PackedStringArray()
	var inst: Node = packed.instantiate()
	if inst == null:
		return PackedStringArray()

	var out: PackedStringArray = PackedStringArray()
	_collect_node_lines(inst, ".", out)
	inst.free()
	inst = null
	packed = null
	return out


func _collect_node_lines(node: Node, path: String, out: PackedStringArray) -> void:
	if node == null:
		return
	var type_name: String = node.get_class()
	var script_path: String = ""
	var script_any: Variant = node.get_script()
	if script_any is Script:
		script_path = String((script_any as Script).resource_path)
	out.append("%s | %s | %s" % [path, type_name, script_path])
	for child in node.get_children():
		if not (child is Node):
			continue
		var child_node: Node = child as Node
		var next_path: String = child_node.name
		if path != ".":
			next_path = path + "/" + child_node.name
		_collect_node_lines(child_node, next_path, out)


func _read_lines(path: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var resolved: String = _resolve_fs_path(path)
	if not FileAccess.file_exists(resolved):
		return out
	var f: FileAccess = FileAccess.open(resolved, FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var line: String = f.get_line()
		if line.strip_edges() == "":
			continue
		out.append(line)
	return out


func _write_lines(path: String, lines: PackedStringArray) -> Error:
	var resolved: String = _resolve_fs_path(path)
	var dir_path: String = resolved.get_base_dir()
	if dir_path != "":
		var mk_err: Error = DirAccess.make_dir_recursive_absolute(dir_path)
		if mk_err != OK and mk_err != ERR_ALREADY_EXISTS:
			return mk_err
	var f: FileAccess = FileAccess.open(resolved, FileAccess.WRITE)
	if f == null:
		return ERR_CANT_OPEN
	for line in lines:
		f.store_line(String(line))
	return OK


func _resolve_fs_path(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://"):
		return ProjectSettings.globalize_path(path)
	return path


func _compare_lines(old_lines: PackedStringArray, new_lines: PackedStringArray) -> Dictionary:
	var old_set: Dictionary = {}
	var new_set: Dictionary = {}
	for l in old_lines:
		old_set[String(l)] = true
	for l2 in new_lines:
		new_set[String(l2)] = true

	var removed: PackedStringArray = PackedStringArray()
	var added: PackedStringArray = PackedStringArray()

	for k in old_set.keys():
		var s: String = String(k)
		if not new_set.has(s):
			removed.append(s)
	for k2 in new_set.keys():
		var s2: String = String(k2)
		if not old_set.has(s2):
			added.append(s2)

	removed.sort()
	added.sort()
	return {"removed": removed, "added": added}


func _print_preview(label: String, lines: PackedStringArray, max_items: int) -> void:
	if lines.is_empty():
		return
	print("-- %s --" % label)
	var lim: int = min(max_items, lines.size())
	for i in range(lim):
		print(lines[i])
	if lines.size() > lim:
		print("... (%d more)" % (lines.size() - lim))
