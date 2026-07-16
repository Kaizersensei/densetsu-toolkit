@tool
extends RefCounted

const DatabaseServiceScript := preload("res://addons/densetsu_authoring/database/authoring_database_service.gd")
const BiomeRepositoryScript := preload("res://addons/densetsu_authoring/database/repositories/biome_repository.gd")
const Terrain3DMaterialProfileCodecScript := preload("res://addons/densetsu_authoring/tools/terrain3d_material_profile_codec.gd")
const DEFAULT_TERRAIN_BASELINE_SCENE := "res://scenes/biome_test.tscn"
const DEFAULT_TERRAIN_BASELINE_TERRAIN := ^"Terrain3D"
const DEFAULT_TERRAIN_BASELINE_PROFILE_ID := "terrain3d_default"

const META_AUTHORING_PLUGIN := &"densetsu_authoring_plugin"
const DEFAULT_TERRAIN_SLOT_LAYOUT := [
	{"label": "Grass Barren", "semantic_slot_key": "grass", "terrain3d_surface_family_id": "surface_family_grass_base"},
	{"label": "Grass Sparse", "semantic_slot_key": "grass", "terrain3d_surface_family_id": "surface_family_grass_base"},
	{"label": "Grass Dense", "semantic_slot_key": "grass", "terrain3d_surface_family_id": "surface_family_grass_base"},
	{"label": "Dirt Barren", "semantic_slot_key": "dirt", "terrain3d_surface_family_id": "surface_family_dirt_base"},
	{"label": "Dirt Sparse", "semantic_slot_key": "dirt", "terrain3d_surface_family_id": "surface_family_dirt_base"},
	{"label": "Dirt Dense", "semantic_slot_key": "dirt", "terrain3d_surface_family_id": "surface_family_dirt_base"},
	{"label": "Sand Barren", "semantic_slot_key": "sand", "terrain3d_surface_family_id": "surface_family_sand_base"},
	{"label": "Sand Sparse", "semantic_slot_key": "sand", "terrain3d_surface_family_id": "surface_family_sand_base"},
	{"label": "Sand Dense", "semantic_slot_key": "sand", "terrain3d_surface_family_id": "surface_family_sand_base"},
	{"label": "Wetland Barren", "semantic_slot_key": "water_edge", "terrain3d_surface_family_id": "surface_family_wetland_overlay"},
	{"label": "Wetland Sparse", "semantic_slot_key": "water_edge", "terrain3d_surface_family_id": "surface_family_wetland_overlay"},
	{"label": "Wetland Dense", "semantic_slot_key": "water_edge", "terrain3d_surface_family_id": "surface_family_wetland_overlay"},
	{"label": "Rock Barren", "semantic_slot_key": "rock", "terrain3d_surface_family_id": "surface_family_rock_overlay"},
	{"label": "Rock Sparse", "semantic_slot_key": "rock", "terrain3d_surface_family_id": "surface_family_rock_overlay"},
	{"label": "Rock Dense", "semantic_slot_key": "rock", "terrain3d_surface_family_id": "surface_family_rock_overlay"},
	{"label": "Snow Barren", "semantic_slot_key": "snow", "terrain3d_surface_family_id": "surface_family_snow_overlay"},
	{"label": "Snow Sparse", "semantic_slot_key": "snow", "terrain3d_surface_family_id": "surface_family_snow_overlay"},
	{"label": "Snow Dense", "semantic_slot_key": "snow", "terrain3d_surface_family_id": "surface_family_snow_overlay"},
]


func link_plugin_terrain(plugin: EditorPlugin) -> Dictionary:
	if plugin == null:
		return {
			"ok": false,
			"error": "Terrain3D plugin is unavailable.",
			"scene_path": "",
			"terrain_path": "",
			"display_name": "",
			"target_id": "",
			"created_slot_count": 0,
			"total_slot_count": 0,
			"seeded_slot_count": 0,
			"assigned": [],
		}
	var terrain_any: Variant = plugin.get("terrain")
	if not (terrain_any is Node):
		return {
			"ok": false,
			"error": "Select a Terrain3D node first.",
			"scene_path": "",
			"terrain_path": "",
			"display_name": "",
			"target_id": "",
			"created_slot_count": 0,
			"total_slot_count": 0,
			"seeded_slot_count": 0,
			"assigned": [],
		}
	return link_terrain_node(plugin.get_editor_interface(), terrain_any as Node, true)


func link_terrain_node(editor_interface: EditorInterface, terrain: Node, focus_authoring: bool = true) -> Dictionary:
	var report := {
		"ok": false,
		"error": "",
		"scene_path": "",
		"terrain_path": "",
		"display_name": "",
		"target_id": "",
		"created_slot_count": 0,
		"total_slot_count": 0,
		"seeded_slot_count": 0,
		"applied_profile_id": "",
		"applied_slot_count": 0,
		"assigned": [],
	}
	if terrain == null:
		report.error = "Select a Terrain3D node first."
		return report
	var scene_root := editor_interface.get_edited_scene_root() if editor_interface != null else EditorInterface.get_edited_scene_root()
	if scene_root == null:
		report.error = "Open a scene before linking terrain authoring."
		return report
	var scene_path := String(scene_root.scene_file_path).strip_edges()
	if scene_path.is_empty():
		report.error = "Save the scene before linking Terrain3D to biome authoring."
		return report
	if not scene_root.is_ancestor_of(terrain) and terrain != scene_root:
		report.error = "Selected Terrain3D is not part of the active scene root."
		return report
	var terrain_path := String(scene_root.get_path_to(terrain)).strip_edges()
	if terrain_path.is_empty():
		report.error = "Failed to resolve a relative path for the selected Terrain3D node."
		return report
	var database_service: RefCounted = DatabaseServiceScript.new()
	var schema_report: Dictionary = database_service.call("ensure_schema")
	if not bool(schema_report.get("ok", false)):
		report.error = String(schema_report.get("error", "Failed to initialize the authoring database."))
		return report
	var repo := BiomeRepositoryScript.new(database_service)
	var link_report: Dictionary = repo.call("link_terrain_target", scene_path, terrain_path, terrain.name, "Linked from Terrain3D Biome Setup.")
	report.scene_path = scene_path
	report.terrain_path = terrain_path
	report.display_name = terrain.name
	report.target_id = String(link_report.get("target_id", ""))
	report.ok = bool(link_report.get("ok", false))
	report.error = String(link_report.get("error", ""))
	if report.ok:
		var setup_report := _ensure_static_texture_slots(terrain)
		report.ok = bool(setup_report.get("ok", false))
		report.error = String(setup_report.get("error", ""))
		report.created_slot_count = int(setup_report.get("created_slot_count", 0))
		report.total_slot_count = int(setup_report.get("total_slot_count", 0))
	if report.ok:
		var slot_count := int(report.get("total_slot_count", 0))
		var seed_report: Dictionary = repo.call("seed_static_surface_slot_bindings", scene_path, terrain_path, slot_count, true)
		report.ok = bool(seed_report.get("ok", false))
		report.error = String(seed_report.get("error", ""))
		report.seeded_slot_count = int(seed_report.get("bound_count", 0))
		report.assigned = seed_report.get("assigned", [])
	if report.ok:
		var default_sync_report := _sync_default_biome_profile_from_baseline(repo)
		report.ok = bool(default_sync_report.get("ok", false))
		report.error = String(default_sync_report.get("error", ""))
	if report.ok:
		var apply_report := _apply_default_biome_surface_profile(repo, terrain)
		report.ok = bool(apply_report.get("ok", false))
		report.error = String(apply_report.get("error", ""))
		report.applied_profile_id = String(apply_report.get("terrain3d_biome_profile_id", ""))
		report.applied_slot_count = int(apply_report.get("applied_slot_count", 0))
	if report.ok and focus_authoring:
		_focus_authoring_workspace(terrain_path)
	if report.ok and editor_interface != null and editor_interface.has_method("mark_scene_as_unsaved"):
		editor_interface.call("mark_scene_as_unsaved")
	if database_service != null and database_service.has_method("close_connection"):
		database_service.call("close_connection")
	return report


func sync_default_biome_profile(database_service: RefCounted) -> Dictionary:
	var report := {"ok": false, "error": "", "synced_count": 0, "profile_updated": false, "slot_sync_count": 0}
	if database_service == null:
		report.error = "Database service unavailable."
		return report
	var schema_report: Dictionary = database_service.call("ensure_schema")
	if not bool(schema_report.get("ok", false)):
		report.error = String(schema_report.get("error", "Failed to initialize the authoring database."))
		return report
	var repo := BiomeRepositoryScript.new(database_service)
	return _sync_default_biome_profile_from_baseline(repo)


func _focus_authoring_workspace(terrain_path: String) -> void:
	var base_control := EditorInterface.get_base_control()
	if base_control == null:
		return
	var authoring_plugin_any: Variant = base_control.get_meta(META_AUTHORING_PLUGIN, null)
	if not (authoring_plugin_any is Object):
		return
	var authoring_plugin := authoring_plugin_any as Object
	if authoring_plugin.has_method("focus_terrain_authoring_target"):
		authoring_plugin.call("focus_terrain_authoring_target", terrain_path)


func _get_terrain_slot_count(terrain_node: Node) -> int:
	var assets := _get_terrain_assets_object(terrain_node)
	if assets == null or not assets.has_method("get_texture_count"):
		return 0
	return int(assets.call("get_texture_count"))


func _ensure_static_texture_slots(terrain_node: Node) -> Dictionary:
	var report := {
		"ok": false,
		"error": "",
		"created_slot_count": 0,
		"total_slot_count": 0,
	}
	var assets := _get_terrain_assets_object(terrain_node)
	if assets == null:
		report.error = "Selected Terrain3D has no assets object."
		return report
	if not assets.has_method("get_texture_count") or not assets.has_method("set_texture"):
		report.error = "Selected Terrain3D assets do not expose texture slot editing."
		return report
	var target_slot_count := DEFAULT_TERRAIN_SLOT_LAYOUT.size()
	var current_slot_count := int(assets.call("get_texture_count"))
	for slot_index in range(current_slot_count, target_slot_count):
		var slot_layout: Dictionary = DEFAULT_TERRAIN_SLOT_LAYOUT[slot_index] as Dictionary
		var label := String(slot_layout.get("label", "Terrain Slot %d" % slot_index))
		var asset := _make_empty_texture_asset(label)
		if asset == null:
			report.error = "Failed to create Terrain3D texture asset for slot %d." % slot_index
			return report
		assets.call("set_texture", slot_index, asset)
		report.created_slot_count = int(report.get("created_slot_count", 0)) + 1
	report.total_slot_count = int(assets.call("get_texture_count"))
	report.ok = true
	return report


func _make_empty_texture_asset(slot_label: String) -> Resource:
	if not ClassDB.class_exists(&"Terrain3DTextureAsset"):
		return null
	var asset_any: Variant = ClassDB.instantiate(&"Terrain3DTextureAsset")
	if not (asset_any is Resource):
		return null
	var asset := asset_any as Resource
	var display_name := slot_label.strip_edges()
	if display_name.is_empty():
		display_name = "Terrain Slot"
	if asset.has_method("set_name"):
		asset.call("set_name", display_name)
	elif _object_has_property(asset, &"name"):
		asset.set("name", display_name)
	else:
		asset.resource_name = display_name
	return asset


func _sync_default_biome_profile_from_baseline(repo: RefCounted) -> Dictionary:
	var report := {"ok": false, "error": "", "synced_count": 0, "profile_updated": false, "slot_sync_count": 0}
	if repo == null:
		report.error = "Biome repository unavailable."
		return report
	var baseline := _instantiate_default_baseline_terrain()
	if baseline.is_empty():
		report.error = "Could not load the default Terrain3D baseline scene: %s." % DEFAULT_TERRAIN_BASELINE_SCENE
		return report
	var baseline_root := baseline.get("scene_root", null) as Node
	var baseline_terrain := baseline.get("terrain", null) as Node
	var baseline_path := String(baseline.get("terrain_path", "")).strip_edges()
	var fallback_lookup := _build_default_material_profile_fallback_lookup_from_terrain(baseline_terrain, DEFAULT_TERRAIN_BASELINE_SCENE, baseline_path)
	if fallback_lookup.is_empty():
		if baseline_root != null:
			baseline_root.queue_free()
		report.error = "No canonical default material slots could be read from %s." % DEFAULT_TERRAIN_BASELINE_SCENE
		return report
	for profile_id_any in fallback_lookup.keys():
		var profile_id := String(profile_id_any).strip_edges()
		var fallback_profile: Dictionary = fallback_lookup.get(profile_id, {})
		if fallback_profile.is_empty():
			continue
		var upsert_report: Dictionary = repo.call(
			"upsert_terrain3d_material_profile",
			profile_id,
			String(fallback_profile.get("display_name", "")),
			String(fallback_profile.get("source_scene_path", "")),
			String(fallback_profile.get("terrain_path", "")),
			int(fallback_profile.get("slot_index", -1)),
			String(fallback_profile.get("texture_asset_resource_path", "")),
			String(fallback_profile.get("albedo_texture_path", "")),
			String(fallback_profile.get("normal_texture_path", "")),
			String(fallback_profile.get("texture_asset_state_json", "{}")),
			String(fallback_profile.get("notes", "")),
			"active"
		)
		if not bool(upsert_report.get("ok", false)):
			report.error = "Failed syncing default Terrain3D material `%s`: %s" % [profile_id, String(upsert_report.get("error", ""))]
			return report
		report.synced_count = int(report.get("synced_count", 0)) + 1
	var baseline_material := _get_terrain_material_object(baseline_terrain)
	var material_state_json := Terrain3DMaterialProfileCodecScript.new().call("capture_resource_state", baseline_material)
	var profile_result: Dictionary = repo.call(
		"upsert_terrain3d_biome_profile",
		DEFAULT_TERRAIN_BASELINE_PROFILE_ID,
		"Default Terrain Material Set",
		true,
		_resource_path_from_variant(baseline_material),
		material_state_json,
		"Captured from %s:%s as the canonical Terrain3D material baseline." % [DEFAULT_TERRAIN_BASELINE_SCENE, baseline_path],
		"active"
	)
	if baseline_root != null:
		baseline_root.queue_free()
	if not bool(profile_result.get("ok", false)):
		report.error = "Failed syncing default Terrain3D material state: %s" % String(profile_result.get("error", ""))
		return report
	if not bool(repo.call("clear_terrain3d_biome_profile_slots", DEFAULT_TERRAIN_BASELINE_PROFILE_ID)):
		report.error = "Failed clearing stale default Terrain3D slot layout: %s" % String(repo.call("get_last_error") if repo.has_method("get_last_error") else "")
		return report
	var surface_rows: Array = repo.call("list_terrain_surface_profiles", 128, true)
	var surface_by_key := {}
	for surface_any in surface_rows:
		if surface_any is Dictionary:
			var surface := surface_any as Dictionary
			surface_by_key[String(surface.get("semantic_slot_key", "")).strip_edges()] = surface
	for slot_index in range(DEFAULT_TERRAIN_SLOT_LAYOUT.size()):
		var slot_layout: Dictionary = DEFAULT_TERRAIN_SLOT_LAYOUT[slot_index] as Dictionary
		var semantic_slot_key := String(slot_layout.get("semantic_slot_key", "")).strip_edges()
		var terrain3d_surface_family_id := String(slot_layout.get("terrain3d_surface_family_id", "")).strip_edges()
		var material_profile_id := _default_material_profile_id_for_slot(slot_index)
		var slot_result: Dictionary = repo.call(
			"upsert_terrain3d_biome_profile_slot",
			DEFAULT_TERRAIN_BASELINE_PROFILE_ID,
			slot_index,
			semantic_slot_key,
			material_profile_id,
			terrain3d_surface_family_id,
			"Canonical default Terrain3D slot rebuilt from %s slot %d." % [DEFAULT_TERRAIN_BASELINE_SCENE, slot_index]
		)
		if not bool(slot_result.get("ok", false)):
			report.error = "Failed syncing default Terrain3D slot %d: %s" % [slot_index, String(slot_result.get("error", ""))]
			return report
		var surface_row: Dictionary = surface_by_key.get(semantic_slot_key, {})
		if not surface_row.is_empty():
			repo.call(
				"upsert_surface_profile",
				String(surface_row.get("surface_profile_id", "")),
				semantic_slot_key,
				String(surface_row.get("display_name", semantic_slot_key)),
				material_profile_id,
				String(surface_row.get("surface_category", "")),
				String(surface_row.get("default_topology_profile_id", "")),
				bool(surface_row.get("allows_grass_filler", false)),
				bool(surface_row.get("allows_simple_rocks", false)),
				bool(surface_row.get("is_reserved", false)),
				bool(surface_row.get("is_active", true)),
				String(surface_row.get("notes", "")),
				terrain3d_surface_family_id
			)
		report.slot_sync_count = int(report.get("slot_sync_count", 0)) + 1
	report.profile_updated = true
	report.ok = true
	return report


func _default_material_profile_id_for_slot(slot_index: int) -> String:
	if slot_index < 0 or slot_index >= DEFAULT_TERRAIN_SLOT_LAYOUT.size():
		return ""
	var slot_layout: Dictionary = DEFAULT_TERRAIN_SLOT_LAYOUT[slot_index] as Dictionary
	var label_key := String(slot_layout.get("label", "")).strip_edges().to_lower().replace(" ", "_")
	return "terrain3d_material_default_%s" % label_key


func _default_slot_display_name(slot_index: int) -> String:
	if slot_index < 0 or slot_index >= DEFAULT_TERRAIN_SLOT_LAYOUT.size():
		return "Terrain Slot"
	var slot_layout: Dictionary = DEFAULT_TERRAIN_SLOT_LAYOUT[slot_index] as Dictionary
	return String(slot_layout.get("label", "Terrain Slot %d" % slot_index)).strip_edges()


func _resource_path_from_variant(resource_any: Variant) -> String:
	if not (resource_any is Resource):
		return ""
	return String((resource_any as Resource).resource_path).strip_edges()


func _instantiate_default_baseline_terrain() -> Dictionary:
	if not ResourceLoader.exists(DEFAULT_TERRAIN_BASELINE_SCENE):
		return {}
	var packed_scene: PackedScene = load(DEFAULT_TERRAIN_BASELINE_SCENE)
	if packed_scene == null:
		return {}
	var scene_root := packed_scene.instantiate()
	if scene_root == null:
		return {}
	var terrain := scene_root.get_node_or_null(DEFAULT_TERRAIN_BASELINE_TERRAIN)
	if terrain == null:
		scene_root.queue_free()
		return {}
	return {
		"scene_root": scene_root,
		"terrain": terrain,
		"terrain_path": String(scene_root.get_path_to(terrain)),
	}


func _build_default_material_profile_fallback_lookup_from_terrain(terrain_node: Node, source_scene_path: String, terrain_path: String) -> Dictionary:
	var lookup := {}
	var assets := _get_terrain_assets_object(terrain_node)
	if assets == null or not assets.has_method("get_texture_count") or not assets.has_method("get_texture"):
		return lookup
	var codec := Terrain3DMaterialProfileCodecScript.new()
	var texture_count := int(assets.call("get_texture_count"))
	for slot_index in range(texture_count):
		if slot_index >= DEFAULT_TERRAIN_SLOT_LAYOUT.size():
			continue
		var texture_asset: Variant = assets.call("get_texture", slot_index)
		if texture_asset == null:
			continue
		var profile_id := _default_material_profile_id_for_slot(slot_index)
		lookup[profile_id] = {
			"terrain3d_material_profile_id": profile_id,
			"display_name": _default_slot_display_name(slot_index),
			"source_scene_path": source_scene_path,
			"terrain_path": terrain_path,
			"slot_index": slot_index,
			"texture_asset_resource_path": _resource_path_from_variant(texture_asset),
			"albedo_texture_path": _texture_asset_texture_path(texture_asset, "get_albedo_texture"),
			"normal_texture_path": _texture_asset_texture_path(texture_asset, "get_normal_texture"),
			"texture_asset_state_json": String(codec.call("capture_texture_asset_state", texture_asset)),
			"notes": "Default Terrain3D slot profile rebuilt from %s::slot_%d." % [source_scene_path, slot_index],
		}
	return lookup


func _texture_asset_texture_path(texture_asset: Variant, getter_name: String) -> String:
	if not (texture_asset is Object) or not (texture_asset as Object).has_method(getter_name):
		return ""
	return _resource_path_from_variant((texture_asset as Object).call(getter_name))


func _material_profile_needs_fallback(material_profile: Dictionary) -> bool:
	if material_profile.is_empty():
		return true
	var albedo_texture_path := String(material_profile.get("albedo_texture_path", "")).strip_edges()
	var normal_texture_path := String(material_profile.get("normal_texture_path", "")).strip_edges()
	var state_json := String(material_profile.get("texture_asset_state_json", "{}")).strip_edges()
	var albedo_exists := not albedo_texture_path.is_empty() and ResourceLoader.exists(albedo_texture_path)
	var normal_exists := not normal_texture_path.is_empty() and ResourceLoader.exists(normal_texture_path)
	var has_state := state_json != "" and state_json != "{}"
	return not albedo_exists and not normal_exists and not has_state


func _apply_default_biome_surface_profile(repo: RefCounted, terrain_node: Node) -> Dictionary:
	var report := {
		"ok": false,
		"error": "",
		"terrain3d_biome_profile_id": "",
		"applied_slot_count": 0,
	}
	if repo == null:
		report.error = "Biome repository unavailable."
		return report
	var assets := _get_terrain_assets_object(terrain_node)
	if assets == null or not assets.has_method("set_texture"):
		report.error = "Selected Terrain3D has no writable assets object."
		return report
	var default_profile: Dictionary = repo.call("get_default_terrain3d_biome_profile")
	if default_profile.is_empty():
		report.error = "No default Terrain3D biome surface set is stored in the DB."
		return report
	var profile_id := String(default_profile.get("terrain3d_biome_profile_id", "")).strip_edges()
	if profile_id.is_empty():
		report.error = "Default Terrain3D biome surface set id is empty."
		return report
	report.terrain3d_biome_profile_id = profile_id
	var profile_slots: Array = repo.call("list_terrain3d_biome_profile_slots", profile_id)
	if profile_slots.is_empty():
		report.error = "Default Terrain3D biome surface set has no stored slots."
		return report
	var baseline := _instantiate_default_baseline_terrain()
	var fallback_lookup := _build_default_material_profile_fallback_lookup_from_terrain(
		baseline.get("terrain", null) as Node,
		DEFAULT_TERRAIN_BASELINE_SCENE,
		String(baseline.get("terrain_path", "")).strip_edges()
	)
	var rebuilt_material := _make_terrain_material_from_biome_profile(default_profile, _get_terrain_material_object(terrain_node))
	if rebuilt_material != null:
		_set_terrain_material_object(terrain_node, rebuilt_material)
	var material_lookup := {}
	var material_rows: Array = repo.call("list_terrain3d_material_profiles", 1024, "")
	for material_any in material_rows:
		if material_any is Dictionary:
			var material := material_any as Dictionary
			material_lookup[String(material.get("terrain3d_material_profile_id", "")).strip_edges()] = material
	for slot_any in profile_slots:
		if not (slot_any is Dictionary):
			continue
		var slot := slot_any as Dictionary
		var slot_index := int(slot.get("slot_index", -1))
		if slot_index < 0:
			continue
		var material_profile_id := String(slot.get("terrain3d_material_profile_id", "")).strip_edges()
		if material_profile_id.is_empty():
			report.error = "Default Terrain3D biome surface set slot %d has no material profile id." % slot_index
			return report
		var material_profile: Dictionary = material_lookup.get(material_profile_id, {})
		if _material_profile_needs_fallback(material_profile):
			var fallback_profile: Dictionary = fallback_lookup.get(material_profile_id, {})
			if not fallback_profile.is_empty():
				material_profile = fallback_profile.duplicate(true)
				material_lookup[material_profile_id] = material_profile
				repo.call(
					"upsert_terrain3d_material_profile",
					material_profile_id,
					String(material_profile.get("display_name", "")),
					String(material_profile.get("source_scene_path", "")),
					String(material_profile.get("terrain_path", "")),
					int(material_profile.get("slot_index", -1)),
					String(material_profile.get("texture_asset_resource_path", "")),
					String(material_profile.get("albedo_texture_path", "")),
					String(material_profile.get("normal_texture_path", "")),
					String(material_profile.get("texture_asset_state_json", "{}")),
					String(material_profile.get("notes", "")),
					"active"
				)
		if material_profile.is_empty():
			report.error = "Missing Terrain3D material profile for slot %d: %s" % [slot_index, material_profile_id]
			return report
		var texture_asset := _make_texture_asset_from_material_profile(material_profile)
		if texture_asset == null:
			if baseline.get("scene_root", null) is Node:
				(baseline.get("scene_root", null) as Node).queue_free()
			report.error = "Failed to rebuild Terrain3D texture asset for slot %d: %s" % [slot_index, material_profile_id]
			return report
		assets.call("set_texture", slot_index, texture_asset)
		report.applied_slot_count = int(report.get("applied_slot_count", 0)) + 1
	if baseline.get("scene_root", null) is Node:
		(baseline.get("scene_root", null) as Node).queue_free()
	report.ok = true
	return report


func _make_texture_asset_from_material_profile(material_profile: Dictionary) -> Resource:
	return Terrain3DMaterialProfileCodecScript.new().call("make_texture_asset_from_material_profile", material_profile)


func _make_terrain_material_from_biome_profile(biome_profile: Dictionary, existing_material: Variant = null) -> Resource:
	return Terrain3DMaterialProfileCodecScript.new().call("make_terrain_material_from_biome_profile", biome_profile, existing_material)


func _get_terrain_assets_object(terrain_node: Node) -> Object:
	if terrain_node == null:
		return null
	var assets_any: Variant = null
	if terrain_node.has_method("get_assets"):
		assets_any = terrain_node.call("get_assets")
	elif _object_has_property(terrain_node, &"assets"):
		assets_any = terrain_node.get("assets")
	if assets_any is Object:
		return assets_any as Object
	return null


func _get_terrain_material_object(terrain_node: Node) -> Resource:
	if terrain_node == null:
		return null
	if _object_has_property(terrain_node, &"material"):
		var material_any: Variant = terrain_node.get("material")
		if material_any is Resource:
			return material_any as Resource
	return null


func _set_terrain_material_object(terrain_node: Node, material_resource: Resource) -> void:
	if terrain_node == null or material_resource == null:
		return
	if _object_has_property(terrain_node, &"material"):
		terrain_node.set("material", material_resource)


func _object_has_property(object: Object, property_name: StringName) -> bool:
	if object == null:
		return false
	for property_any in object.get_property_list():
		if property_any is Dictionary and StringName((property_any as Dictionary).get("name", "")) == property_name:
			return true
	return false
