@tool
extends RefCounted


func build_scene_material_index(scene_root: Node) -> Dictionary:
	if scene_root == null:
		return {
			"scene_name": "",
			"scene_path": "",
			"unique_material_count": 0,
			"builtin_material_count": 0,
			"external_material_count": 0,
			"usage_count": 0,
			"materials": [],
		}

	var entry_map := {}
	_scan_node_recursive(scene_root, scene_root, entry_map)
	var materials: Array = entry_map.values()
	materials.sort_custom(_sort_entries)

	var builtin_count := 0
	var external_count := 0
	var usage_count := 0
	for entry in materials:
		if bool(entry.get("builtin", false)):
			builtin_count += 1
		else:
			external_count += 1
		usage_count += int(entry.get("usage_count", 0))

	return {
		"scene_name": scene_root.name,
		"scene_path": String(scene_root.scene_file_path),
		"unique_material_count": materials.size(),
		"builtin_material_count": builtin_count,
		"external_material_count": external_count,
		"usage_count": usage_count,
		"materials": materials,
	}


func entry_or_usage_matches_filter(entry: Dictionary, usage: Dictionary, filter_text: String) -> bool:
	var needle := filter_text.strip_edges().to_lower()
	if needle.is_empty():
		return true
	var haystack := PackedStringArray([
		String(entry.get("display_name", "")),
		String(entry.get("class_name", "")),
		String(entry.get("resource_path", "")),
	])
	if not usage.is_empty():
		haystack.append(String(usage.get("label", "")))
		haystack.append(String(usage.get("node_path", "")))
		haystack.append(String(usage.get("slot_type", "")))
	for text in haystack:
		if text.to_lower().contains(needle):
			return true
	return false


func _sort_entries(a: Dictionary, b: Dictionary) -> bool:
	return String(a.get("display_name", "")) < String(b.get("display_name", ""))


func _scan_node_recursive(scene_root: Node, node: Node, entry_map: Dictionary) -> void:
	_scan_node_materials(scene_root, node, entry_map)
	for child_any in node.get_children():
		if child_any is Node:
			_scan_node_recursive(scene_root, child_any as Node, entry_map)


func _scan_node_materials(scene_root: Node, node: Node, entry_map: Dictionary) -> void:
	if node is GeometryInstance3D:
		var geometry_node := node as GeometryInstance3D
		_add_material_usage(entry_map, scene_root, geometry_node.material_override, node, "material_override")
		_add_material_usage(entry_map, scene_root, geometry_node.material_overlay, node, "material_overlay")

	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		for surface_index in range(mesh_node.get_surface_override_material_count()):
			_add_material_usage(entry_map, scene_root, mesh_node.get_surface_override_material(surface_index), mesh_node, "surface_override", surface_index)
		var mesh: Mesh = mesh_node.mesh
		if mesh != null:
			var mesh_scene_safe := mesh.resource_path == "" or mesh.resource_local_to_scene
			for surface_index in range(mesh.get_surface_count()):
				_add_material_usage(
					entry_map,
					scene_root,
					mesh.surface_get_material(surface_index),
					mesh_node,
					"mesh_surface",
					surface_index,
					{
						"mesh_scene_safe": mesh_scene_safe,
						"mesh_resource_path": mesh.resource_path,
					}
				)

	if node is CSGShape3D:
		var material_any: Variant = node.get("material")
		if material_any is Material:
			_add_material_usage(entry_map, scene_root, material_any as Material, node, "csg_material")


func _add_material_usage(
	entry_map: Dictionary,
	scene_root: Node,
	material: Material,
	node: Node,
	slot_type: String,
	surface_index: int = -1,
	extra: Dictionary = {}
) -> void:
	if material == null or node == null:
		return
	var key := _material_key(material)
	var entry: Dictionary
	if entry_map.has(key):
		entry = entry_map[key]
	else:
		entry = describe_material(material)
		entry["key"] = key
		entry["material"] = material
		entry["usage_count"] = 0
		entry["usages"] = []
		entry_map[key] = entry
	var usage := {
		"node_path": scene_root.get_path_to(node),
		"slot_type": slot_type,
		"surface_index": surface_index,
		"label": _usage_label(node, slot_type, surface_index),
		"mesh_scene_safe": extra.get("mesh_scene_safe", true),
		"mesh_resource_path": extra.get("mesh_resource_path", ""),
	}
	var usages: Array = entry.get("usages", [])
	usages.append(usage)
	entry["usage_count"] = int(entry.get("usage_count", 0)) + 1


func _material_key(material: Material) -> String:
	if material.resource_path != "":
		return "path:%s" % material.resource_path
	return "iid:%d" % material.get_instance_id()


func _material_display_name(material: Material) -> String:
	if material.resource_path != "":
		return material.resource_path.get_file()
	return "[Built-in] %s #%d" % [material.get_class(), material.get_instance_id()]


func describe_material(material: Material) -> Dictionary:
	if material == null:
		return {}
	var logic_info: Dictionary = _material_logic_info(material)
	return {
		"display_name": _material_display_name(material),
		"class_name": material.get_class(),
		"resource_path": material.resource_path,
		"builtin": material.resource_path == "",
		"logic_family": String(logic_info.get("logic_family", "other")),
		"logic_key": String(logic_info.get("logic_key", material.get_class())),
		"logic_label": String(logic_info.get("logic_label", material.get_class())),
		"shader_path": String(logic_info.get("shader_path", "")),
	}


func _usage_label(node: Node, slot_type: String, surface_index: int) -> String:
	match slot_type:
		"material_override":
			return "%s :: material_override" % node.name
		"material_overlay":
			return "%s :: material_overlay" % node.name
		"surface_override":
			return "%s :: surface_override[%d]" % [node.name, surface_index]
		"mesh_surface":
			return "%s :: mesh_surface[%d]" % [node.name, surface_index]
		"csg_material":
			return "%s :: material" % node.name
		_:
			return "%s :: %s" % [node.name, slot_type]


func _material_logic_info(material: Material) -> Dictionary:
	if material is BaseMaterial3D:
		return {
			"logic_family": "pbr",
			"logic_key": "pbr",
			"logic_label": "PBR",
			"shader_path": "",
		}
	if material is ShaderMaterial:
		var shader_material := material as ShaderMaterial
		var shader_path := ""
		if shader_material.shader != null:
			shader_path = String(shader_material.shader.resource_path).strip_edges()
		var shader_key := shader_path if not shader_path.is_empty() else "<embedded>"
		return {
			"logic_family": "shader",
			"logic_key": shader_key,
			"logic_label": _shader_logic_label(shader_key),
			"shader_path": shader_key,
		}
	return {
		"logic_family": "other",
		"logic_key": material.get_class(),
		"logic_label": material.get_class(),
		"shader_path": "",
	}


func _shader_logic_label(shader_key: String) -> String:
	if shader_key == "<embedded>":
		return "Shader | <embedded>"
	var file_name := shader_key.get_file()
	if file_name.is_empty():
		file_name = shader_key
	return "Shader | %s" % file_name
