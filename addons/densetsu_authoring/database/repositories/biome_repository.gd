@tool
extends RefCounted

const DEFAULT_TERRAIN_SLOT_LAYOUT := [
	{"label": "Grass Barren", "semantic_slot_key": "grass"},
	{"label": "Grass Sparse", "semantic_slot_key": "grass"},
	{"label": "Grass Dense", "semantic_slot_key": "grass"},
	{"label": "Dirt Barren", "semantic_slot_key": "dirt"},
	{"label": "Dirt Sparse", "semantic_slot_key": "dirt"},
	{"label": "Dirt Dense", "semantic_slot_key": "dirt"},
	{"label": "Sand Barren", "semantic_slot_key": "sand"},
	{"label": "Sand Sparse", "semantic_slot_key": "sand"},
	{"label": "Sand Dense", "semantic_slot_key": "sand"},
	{"label": "Wetland Barren", "semantic_slot_key": "water_edge"},
	{"label": "Wetland Sparse", "semantic_slot_key": "water_edge"},
	{"label": "Wetland Dense", "semantic_slot_key": "water_edge"},
	{"label": "Rock Barren", "semantic_slot_key": "rock"},
	{"label": "Rock Sparse", "semantic_slot_key": "rock"},
	{"label": "Rock Dense", "semantic_slot_key": "rock"},
	{"label": "Snow Barren", "semantic_slot_key": "snow"},
	{"label": "Snow Sparse", "semantic_slot_key": "snow"},
	{"label": "Snow Dense", "semantic_slot_key": "snow"},
]

var _database_service: RefCounted = null


func _init(database_service: RefCounted = null) -> void:
	_database_service = database_service


func count_biomes() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "biomes"))


func list_biomes(limit: int = 64) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	return _database_service.call(
		"fetch_rows",
		"""
		SELECT
			id,
			display_name,
			tags_json,
			density,
			temperature_band,
			logical_family,
			logical_order,
			surface_family,
			source_doc_refs_json,
			notes
		FROM biomes
		ORDER BY display_name ASC
		LIMIT %d;
		""" % safe_limit
	)


func get_biome(biome_id: String) -> Dictionary:
	if _database_service == null or biome_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			id,
			display_name,
			tags_json,
			density,
			temperature_band,
			logical_family,
			logical_order,
			surface_family,
			source_doc_refs_json,
			notes
		FROM biomes
		WHERE id = ?
		LIMIT 1;
		""".strip_edges(),
		[biome_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_biome(
	biome_id: String,
	display_name: String,
	tags: Variant = [],
	density: float = 1.0,
	temperature_band: String = "",
	logical_family: String = "",
	logical_order: int = 0,
	surface_family: String = "",
	source_doc_refs: Variant = [],
	notes: String = ""
) -> bool:
	if _database_service == null:
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	var normalized_id := biome_id.strip_edges()
	var normalized_name := display_name.strip_edges()
	if normalized_id.is_empty() or normalized_name.is_empty():
		return false
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO biomes(
			id,
			display_name,
			tags_json,
			density,
			temperature_band,
			logical_family,
			logical_order,
			surface_family,
			source_doc_refs_json,
			notes
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(id) DO UPDATE SET
			display_name = excluded.display_name,
			tags_json = excluded.tags_json,
			density = excluded.density,
			temperature_band = excluded.temperature_band,
			logical_family = excluded.logical_family,
			logical_order = excluded.logical_order,
			surface_family = excluded.surface_family,
			source_doc_refs_json = excluded.source_doc_refs_json,
			notes = excluded.notes;
		""".strip_edges(),
		[
			normalized_id,
			normalized_name,
			_normalize_json_array_text(tags),
			density,
			temperature_band.strip_edges(),
			logical_family.strip_edges(),
			maxi(logical_order, 0),
			surface_family.strip_edges(),
			_normalize_json_array_text(source_doc_refs),
			notes,
		]
	))


func count_biome_bases() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "biome_bases"))


func count_environment_profiles() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "environment_profiles"))


func list_environment_profiles(limit: int = 64, include_inactive: bool = true) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var filter := "" if include_inactive else "WHERE status != 'archived'"
	return _database_service.call(
		"fetch_rows",
		"""
		SELECT
			environment_profile_id,
			display_name,
			temperature_band,
			humidity_band,
			resolver_tags_json,
			status,
			notes,
			source_doc_refs_json,
			created_at,
			updated_at
		FROM environment_profiles
		%s
		ORDER BY display_name ASC
		LIMIT %d;
		""" % [filter, safe_limit]
	)


func get_environment_profile(environment_profile_id: String) -> Dictionary:
	if _database_service == null or environment_profile_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			environment_profile_id,
			display_name,
			temperature_band,
			humidity_band,
			resolver_tags_json,
			status,
			notes,
			source_doc_refs_json,
			created_at,
			updated_at
		FROM environment_profiles
		WHERE environment_profile_id = ?
		LIMIT 1;
		""".strip_edges(),
		[environment_profile_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_environment_profile(
	environment_profile_id: String,
	display_name: String,
	temperature_band: String = "",
	humidity_band: String = "",
	resolver_tags: Variant = [],
	notes: String = "",
	status: String = "draft",
	source_doc_refs: Variant = []
) -> bool:
	if _database_service == null:
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	var normalized_id := environment_profile_id.strip_edges()
	var normalized_name := display_name.strip_edges()
	if normalized_id.is_empty() or normalized_name.is_empty():
		return false
	var timestamp := str(Time.get_unix_time_from_system())
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO environment_profiles(
			environment_profile_id,
			display_name,
			temperature_band,
			humidity_band,
			resolver_tags_json,
			notes,
			status,
			source_doc_refs_json,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(environment_profile_id) DO UPDATE SET
			display_name = excluded.display_name,
			temperature_band = excluded.temperature_band,
			humidity_band = excluded.humidity_band,
			resolver_tags_json = excluded.resolver_tags_json,
			notes = excluded.notes,
			status = excluded.status,
			source_doc_refs_json = excluded.source_doc_refs_json,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_id,
			normalized_name,
			temperature_band.strip_edges(),
			humidity_band.strip_edges(),
			_normalize_json_array_text(resolver_tags),
			notes,
			status.strip_edges(),
			_normalize_json_array_text(source_doc_refs),
			timestamp,
			timestamp,
		]
	))


func list_biome_bases(limit: int = 64) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	return _database_service.call(
		"fetch_rows",
		"""
		SELECT
			biome_base_id,
			display_name,
			temperature_band,
			moisture_band,
			cover_density,
			base_substrate,
			dominant_surface_family,
			allowed_semantic_slots_json,
			default_topology_profile_id,
			allows_grass_filler,
			allows_simple_rocks,
			default_environment_compatibility_json,
			status,
			notes
		FROM biome_bases
		ORDER BY display_name ASC
		LIMIT %d;
		""" % safe_limit
	)


func get_biome_base(biome_base_id: String) -> Dictionary:
	if _database_service == null or biome_base_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			biome_base_id,
			display_name,
			temperature_band,
			moisture_band,
			cover_density,
			base_substrate,
			dominant_surface_family,
			allowed_semantic_slots_json,
			default_topology_profile_id,
			allows_grass_filler,
			allows_simple_rocks,
			default_environment_compatibility_json,
			status,
			notes,
			created_at,
			updated_at
		FROM biome_bases
		WHERE biome_base_id = ?
		LIMIT 1;
		""".strip_edges(),
		[biome_base_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_biome_base(
	biome_base_id: String,
	display_name: String,
	dominant_surface_family: String,
	temperature_band: String,
	moisture_band: String,
	cover_density: String,
	base_substrate: String,
	allowed_semantic_slots: Variant,
	default_topology_profile_id: String,
	allows_grass_filler: bool,
	allows_simple_rocks: bool,
	default_environment_compatibility: Variant,
	notes: String = "",
	status: String = "draft"
) -> bool:
	if _database_service == null:
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	var normalized_id := biome_base_id.strip_edges()
	var normalized_name := display_name.strip_edges()
	if normalized_id.is_empty() or normalized_name.is_empty():
		return false
	var timestamp := str(Time.get_unix_time_from_system())
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO biome_bases(
			biome_base_id,
			display_name,
			temperature_band,
			moisture_band,
			cover_density,
			base_substrate,
			dominant_surface_family,
			allowed_semantic_slots_json,
			default_topology_profile_id,
			allows_grass_filler,
			allows_simple_rocks,
			default_environment_compatibility_json,
			notes,
			status,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(biome_base_id) DO UPDATE SET
			display_name = excluded.display_name,
			temperature_band = excluded.temperature_band,
			moisture_band = excluded.moisture_band,
			cover_density = excluded.cover_density,
			base_substrate = excluded.base_substrate,
			dominant_surface_family = excluded.dominant_surface_family,
			allowed_semantic_slots_json = excluded.allowed_semantic_slots_json,
			default_topology_profile_id = excluded.default_topology_profile_id,
			allows_grass_filler = excluded.allows_grass_filler,
			allows_simple_rocks = excluded.allows_simple_rocks,
			default_environment_compatibility_json = excluded.default_environment_compatibility_json,
			notes = excluded.notes,
			status = excluded.status,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_id,
			normalized_name,
			temperature_band.strip_edges().to_lower(),
			moisture_band.strip_edges().to_lower(),
			cover_density.strip_edges().to_lower(),
			base_substrate.strip_edges().to_lower(),
			dominant_surface_family.strip_edges(),
			_normalize_json_array_text(allowed_semantic_slots),
			default_topology_profile_id.strip_edges(),
			1 if allows_grass_filler else 0,
			1 if allows_simple_rocks else 0,
			_normalize_json_array_text(default_environment_compatibility),
			notes,
			status.strip_edges(),
			timestamp,
			timestamp,
		]
	))


func count_composite_biomes() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "composite_biomes"))


func list_composite_biomes(limit: int = 64) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	return _database_service.call(
		"fetch_rows",
		"""
		SELECT
			composite_biome_id,
			display_name,
			blend_policy,
			environment_branch_policy,
			environment_scalars_json,
			foliage_rule_set_id,
			rock_rule_set_id,
			cliff_rule_set_id,
			default_surface_set_id,
			status,
			notes
		FROM composite_biomes
		ORDER BY display_name ASC
		LIMIT %d;
		""" % safe_limit
	)


func list_biome_generation_presets(limit: int = 64, include_inactive: bool = true) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var filter := "" if include_inactive else "WHERE status != 'archived'"
	return _database_service.call(
		"fetch_rows",
		"""
		SELECT
			preset_id,
			display_name,
			status,
			is_default,
			preset_scope,
			biome_field_formula_json,
			topology_field_formula_json,
			allowed_biome_ids_json,
			material_surface_family_hints_json,
			notes,
			source_doc_refs_json,
			created_at,
			updated_at
		FROM biome_generation_presets
		%s
		ORDER BY is_default DESC, display_name ASC
		LIMIT %d;
		""" % [filter, safe_limit]
	)


func get_biome_generation_preset(preset_id: String) -> Dictionary:
	if _database_service == null or preset_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			preset_id,
			display_name,
			status,
			is_default,
			preset_scope,
			biome_field_formula_json,
			topology_field_formula_json,
			allowed_biome_ids_json,
			material_surface_family_hints_json,
			notes,
			source_doc_refs_json,
			created_at,
			updated_at
		FROM biome_generation_presets
		WHERE preset_id = ?
		LIMIT 1;
		""".strip_edges(),
		[preset_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func get_default_biome_generation_preset() -> Dictionary:
	if _database_service == null:
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows",
		"""
		SELECT
			preset_id,
			display_name,
			status,
			is_default,
			preset_scope,
			biome_field_formula_json,
			topology_field_formula_json,
			allowed_biome_ids_json,
			material_surface_family_hints_json,
			notes,
			source_doc_refs_json,
			created_at,
			updated_at
		FROM biome_generation_presets
		ORDER BY is_default DESC, display_name ASC
		LIMIT 1;
		""".strip_edges()
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_biome_generation_preset(
	preset_id: String,
	display_name: String,
	status: String = "draft",
	is_default: bool = false,
	preset_scope: String = "full_world",
	biome_field_formula: Variant = {},
	topology_field_formula: Variant = {},
	allowed_biome_ids: Variant = [],
	material_surface_family_hints: Variant = {},
	notes: String = "",
	source_doc_refs: Variant = []
) -> bool:
	if _database_service == null:
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	var normalized_id := preset_id.strip_edges()
	var normalized_name := display_name.strip_edges()
	if normalized_id.is_empty() or normalized_name.is_empty():
		return false
	var timestamp := int(Time.get_unix_time_from_system())
	if is_default:
		_database_service.call("execute", "UPDATE biome_generation_presets SET is_default = 0 WHERE is_default = 1;")
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO biome_generation_presets(
			preset_id,
			display_name,
			status,
			is_default,
			preset_scope,
			biome_field_formula_json,
			topology_field_formula_json,
			allowed_biome_ids_json,
			material_surface_family_hints_json,
			notes,
			source_doc_refs_json,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(preset_id) DO UPDATE SET
			display_name = excluded.display_name,
			status = excluded.status,
			is_default = excluded.is_default,
			preset_scope = excluded.preset_scope,
			biome_field_formula_json = excluded.biome_field_formula_json,
			topology_field_formula_json = excluded.topology_field_formula_json,
			allowed_biome_ids_json = excluded.allowed_biome_ids_json,
			material_surface_family_hints_json = excluded.material_surface_family_hints_json,
			notes = excluded.notes,
			source_doc_refs_json = excluded.source_doc_refs_json,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_id,
			normalized_name,
			status.strip_edges(),
			1 if is_default else 0,
			preset_scope.strip_edges(),
			_normalize_json_object_text(biome_field_formula),
			_normalize_json_object_text(topology_field_formula),
			_normalize_json_array_text(allowed_biome_ids),
			_normalize_json_object_text(material_surface_family_hints),
			notes,
			_normalize_json_array_text(source_doc_refs),
			timestamp,
			timestamp,
		]
	))


func get_composite_biome(composite_biome_id: String) -> Dictionary:
	if _database_service == null or composite_biome_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			composite_biome_id,
			display_name,
			blend_policy,
			environment_branch_policy,
			environment_scalars_json,
			foliage_rule_set_id,
			rock_rule_set_id,
			cliff_rule_set_id,
			default_surface_set_id,
			status,
			notes,
			created_at,
			updated_at
		FROM composite_biomes
		WHERE composite_biome_id = ?
		LIMIT 1;
		""".strip_edges(),
		[composite_biome_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_composite_biome(
	composite_biome_id: String,
	display_name: String,
	blend_policy: String = "terrain3d_paint_weights",
	environment_branch_policy: String = "none",
	environment_scalars: Variant = {},
	foliage_rule_set_id: String = "",
	rock_rule_set_id: String = "",
	cliff_rule_set_id: String = "",
	notes: String = "",
	status: String = "draft",
	default_surface_set_id: String = ""
) -> bool:
	if _database_service == null:
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	var normalized_id := composite_biome_id.strip_edges()
	var normalized_name := display_name.strip_edges()
	if normalized_id.is_empty() or normalized_name.is_empty():
		return false
	var timestamp := str(Time.get_unix_time_from_system())
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO composite_biomes(
			composite_biome_id,
			display_name,
			blend_policy,
			environment_branch_policy,
			environment_scalars_json,
			foliage_rule_set_id,
			rock_rule_set_id,
			cliff_rule_set_id,
			default_surface_set_id,
			notes,
			status,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(composite_biome_id) DO UPDATE SET
			display_name = excluded.display_name,
			blend_policy = excluded.blend_policy,
			environment_branch_policy = excluded.environment_branch_policy,
			environment_scalars_json = excluded.environment_scalars_json,
			foliage_rule_set_id = excluded.foliage_rule_set_id,
			rock_rule_set_id = excluded.rock_rule_set_id,
			cliff_rule_set_id = excluded.cliff_rule_set_id,
			default_surface_set_id = CASE
				WHEN excluded.default_surface_set_id != '' THEN excluded.default_surface_set_id
				ELSE composite_biomes.default_surface_set_id
			END,
			notes = excluded.notes,
			status = excluded.status,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_id,
			normalized_name,
			blend_policy.strip_edges(),
			environment_branch_policy.strip_edges(),
			_normalize_json_object_text(environment_scalars),
			foliage_rule_set_id.strip_edges(),
			rock_rule_set_id.strip_edges(),
			cliff_rule_set_id.strip_edges(),
			default_surface_set_id.strip_edges(),
			notes,
			status.strip_edges(),
			timestamp,
			timestamp,
		]
	))


func list_composite_biome_bases(composite_biome_id: String) -> Array:
	if _database_service == null or composite_biome_id.strip_edges().is_empty():
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	return _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			cbb.composite_biome_id,
			cbb.biome_base_id,
			cbb.role,
			cbb.weight,
			cbb.priority,
			cbb.notes,
			bb.display_name AS biome_base_name
		FROM composite_biome_bases cbb
		LEFT JOIN biome_bases bb ON bb.biome_base_id = cbb.biome_base_id
		WHERE cbb.composite_biome_id = ?
		ORDER BY cbb.priority ASC, cbb.role ASC, cbb.biome_base_id ASC;
		""".strip_edges(),
		[composite_biome_id.strip_edges()]
	)


func upsert_composite_biome_base(
	composite_biome_id: String,
	biome_base_id: String,
	role: String = "dominant",
	weight: float = 1.0,
	priority: int = 0,
	notes: String = ""
) -> bool:
	if _database_service == null:
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	var normalized_composite := composite_biome_id.strip_edges()
	var normalized_base := biome_base_id.strip_edges()
	var normalized_role := role.strip_edges()
	if normalized_composite.is_empty() or normalized_base.is_empty() or normalized_role.is_empty():
		return false
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO composite_biome_bases(
			composite_biome_id,
			biome_base_id,
			role,
			weight,
			priority,
			notes
		)
		VALUES(?, ?, ?, ?, ?, ?)
		ON CONFLICT(composite_biome_id, biome_base_id, role) DO UPDATE SET
			weight = excluded.weight,
			priority = excluded.priority,
			notes = excluded.notes;
		""".strip_edges(),
		[
			normalized_composite,
			normalized_base,
			normalized_role,
			weight,
			priority,
			notes,
		]
	))


func remove_composite_biome_base(composite_biome_id: String, biome_base_id: String, role: String = "dominant") -> bool:
	if _database_service == null:
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	var normalized_composite := composite_biome_id.strip_edges()
	var normalized_base := biome_base_id.strip_edges()
	var normalized_role := role.strip_edges()
	if normalized_composite.is_empty() or normalized_base.is_empty() or normalized_role.is_empty():
		return false
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		DELETE FROM composite_biome_bases
		WHERE composite_biome_id = ? AND biome_base_id = ? AND role = ?;
		""".strip_edges(),
		[normalized_composite, normalized_base, normalized_role]
	))


func count_topology_profiles() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "topology_profiles"))


func list_topology_profiles(limit: int = 64) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	return _database_service.call(
		"fetch_rows",
		"""
		SELECT
			topology_profile_id,
			display_name,
			allows_grass_filler,
			allows_simple_rocks,
			allows_trees,
			allows_cliffs,
			allows_resources,
			allows_creatures,
			nav_priority,
			notes
		FROM topology_profiles
		ORDER BY display_name ASC
		LIMIT %d;
		""" % safe_limit
	)


func count_terrain_surface_profiles() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "terrain_surface_profiles"))


func count_terrain3d_material_profiles() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "terrain3d_material_profiles"))


func list_terrain3d_material_profiles(limit: int = 128, filter_text: String = "") -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var needle := filter_text.strip_edges().to_lower()
	if needle.is_empty():
		return _database_service.call(
			"fetch_rows",
			"""
			SELECT
				terrain3d_material_profile_id,
				display_name,
				source_scene_path,
				terrain_path,
				slot_index,
				texture_asset_resource_path,
				albedo_texture_path,
				normal_texture_path,
				texture_asset_state_json,
				status,
				notes
			FROM terrain3d_material_profiles
			ORDER BY display_name ASC
			LIMIT %d;
			""" % safe_limit
		)
	var like_value := "%%%s%%" % needle
	return _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			terrain3d_material_profile_id,
			display_name,
			source_scene_path,
			terrain_path,
			slot_index,
			texture_asset_resource_path,
			albedo_texture_path,
			normal_texture_path,
			texture_asset_state_json,
			status,
			notes
		FROM terrain3d_material_profiles
		WHERE LOWER(display_name) LIKE ? OR LOWER(albedo_texture_path) LIKE ? OR LOWER(terrain_path) LIKE ?
		ORDER BY display_name ASC
		LIMIT %d;
		""" % safe_limit,
		[like_value, like_value, like_value]
	)


func get_terrain3d_material_profile(terrain3d_material_profile_id: String) -> Dictionary:
	if _database_service == null or terrain3d_material_profile_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			terrain3d_material_profile_id,
			display_name,
			source_scene_path,
			terrain_path,
			slot_index,
			texture_asset_resource_path,
			albedo_texture_path,
			normal_texture_path,
			texture_asset_state_json,
			status,
			notes
		FROM terrain3d_material_profiles
		WHERE terrain3d_material_profile_id = ?
		LIMIT 1;
		""".strip_edges(),
		[terrain3d_material_profile_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_terrain3d_material_profile(
	terrain3d_material_profile_id: String,
	display_name: String,
	source_scene_path: String = "",
	terrain_path: String = "",
	slot_index: int = -1,
	texture_asset_resource_path: String = "",
	albedo_texture_path: String = "",
	normal_texture_path: String = "",
	texture_asset_state: Variant = {},
	notes: String = "",
	status: String = "draft"
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "terrain3d_material_profile_id": ""}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "terrain3d_material_profile_id": ""}
	var normalized_id := terrain3d_material_profile_id.strip_edges()
	var normalized_name := display_name.strip_edges()
	if normalized_id.is_empty() or normalized_name.is_empty():
		return {"ok": false, "error": "Terrain3D material profile id and display name are required.", "terrain3d_material_profile_id": normalized_id}
	var timestamp := str(Time.get_unix_time_from_system())
	var success := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO terrain3d_material_profiles(
			terrain3d_material_profile_id,
			display_name,
			source_scene_path,
			terrain_path,
			slot_index,
			texture_asset_resource_path,
			albedo_texture_path,
			normal_texture_path,
			texture_asset_state_json,
			notes,
			status,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(terrain3d_material_profile_id) DO UPDATE SET
			display_name = excluded.display_name,
			source_scene_path = excluded.source_scene_path,
			terrain_path = excluded.terrain_path,
			slot_index = excluded.slot_index,
			texture_asset_resource_path = excluded.texture_asset_resource_path,
			albedo_texture_path = excluded.albedo_texture_path,
			normal_texture_path = excluded.normal_texture_path,
			texture_asset_state_json = excluded.texture_asset_state_json,
			notes = excluded.notes,
			status = excluded.status,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_id,
			normalized_name,
			source_scene_path.strip_edges(),
			terrain_path.strip_edges(),
			slot_index,
			texture_asset_resource_path.strip_edges(),
			albedo_texture_path.strip_edges(),
			normal_texture_path.strip_edges(),
			_normalize_json_object_text(texture_asset_state),
			notes,
			status.strip_edges(),
			timestamp,
			timestamp,
		]
	))
	return {
		"ok": success,
		"error": "" if success else String(_database_service.call("get_last_error")),
		"terrain3d_material_profile_id": normalized_id,
	}


func count_terrain3d_surface_families() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "terrain3d_surface_families"))


func list_terrain3d_surface_families(limit: int = 128, include_inactive: bool = true) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var sql := """
		SELECT
			terrain3d_surface_family_id,
			display_name,
			semantic_slot_key,
			shader_family,
			overlay_slot_ref,
			visual_driver_defaults_json,
			family_role,
			state_layer,
			temperature_band,
			logical_family,
			status,
			notes
		FROM terrain3d_surface_families
	"""
	if not include_inactive:
		sql += "\nWHERE status != 'archived'"
	sql += "\nORDER BY semantic_slot_key ASC, family_role ASC, state_layer ASC, display_name ASC\nLIMIT %d;" % safe_limit
	return _database_service.call("fetch_rows", sql)


func get_terrain3d_surface_family(terrain3d_surface_family_id: String) -> Dictionary:
	if _database_service == null or terrain3d_surface_family_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			terrain3d_surface_family_id,
			display_name,
			semantic_slot_key,
			shader_family,
			overlay_slot_ref,
			visual_driver_defaults_json,
			family_role,
			state_layer,
			temperature_band,
			logical_family,
			status,
			notes
		FROM terrain3d_surface_families
		WHERE terrain3d_surface_family_id = ?
		LIMIT 1;
		""".strip_edges(),
		[terrain3d_surface_family_id.strip_edges()]
	)
	return rows[0] if not rows.is_empty() else {}


func upsert_terrain3d_surface_family(
	terrain3d_surface_family_id: String,
	display_name: String,
	semantic_slot_key: String,
	shader_family: String = "terrain3d_slot_material",
	overlay_slot_ref: String = "",
	visual_driver_defaults: Variant = {},
	family_role: String = "floor",
	state_layer: String = "base",
	temperature_band: String = "",
	logical_family: String = "",
	status: String = "draft",
	notes: String = ""
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "terrain3d_surface_family_id": ""}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "terrain3d_surface_family_id": ""}
	var normalized_id := terrain3d_surface_family_id.strip_edges()
	var normalized_name := display_name.strip_edges()
	var normalized_slot := semantic_slot_key.strip_edges().to_lower()
	var normalized_shader_family := shader_family.strip_edges().to_lower()
	var normalized_family_role := family_role.strip_edges().to_lower()
	var normalized_state_layer := state_layer.strip_edges().to_lower()
	if normalized_id.is_empty() or normalized_name.is_empty() or normalized_slot.is_empty() or normalized_shader_family.is_empty() or normalized_family_role.is_empty() or normalized_state_layer.is_empty():
		return {"ok": false, "error": "Surface family id, display name, semantic slot key, shader family, family role, and state layer are required.", "terrain3d_surface_family_id": normalized_id}
	var timestamp := str(Time.get_unix_time_from_system())
	var success := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO terrain3d_surface_families(
			terrain3d_surface_family_id,
			display_name,
			semantic_slot_key,
			shader_family,
			overlay_slot_ref,
			visual_driver_defaults_json,
			family_role,
			state_layer,
			temperature_band,
			logical_family,
			status,
			notes,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(terrain3d_surface_family_id) DO UPDATE SET
			display_name = excluded.display_name,
			semantic_slot_key = excluded.semantic_slot_key,
			shader_family = excluded.shader_family,
			overlay_slot_ref = excluded.overlay_slot_ref,
			visual_driver_defaults_json = excluded.visual_driver_defaults_json,
			family_role = excluded.family_role,
			state_layer = excluded.state_layer,
			temperature_band = excluded.temperature_band,
			logical_family = excluded.logical_family,
			status = excluded.status,
			notes = excluded.notes,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_id,
			normalized_name,
			normalized_slot,
			normalized_shader_family,
			overlay_slot_ref.strip_edges().to_lower(),
			_normalize_json_object_text(visual_driver_defaults),
			normalized_family_role,
			normalized_state_layer,
			temperature_band.strip_edges().to_lower(),
			logical_family.strip_edges().to_lower(),
			status.strip_edges(),
			notes,
			timestamp,
			timestamp,
		]
	))
	return {"ok": success, "error": "" if success else String(_database_service.call("get_last_error")), "terrain3d_surface_family_id": normalized_id}


func list_terrain3d_surface_variants(terrain3d_surface_family_id: String = "", limit: int = 256) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var normalized_family := terrain3d_surface_family_id.strip_edges()
	if normalized_family.is_empty():
		return _database_service.call(
			"fetch_rows",
			"""
			SELECT
				terrain3d_surface_variant_id,
				terrain3d_surface_family_id,
				display_name,
				terrain3d_material_profile_id,
				is_default,
				variant_tags_json,
				status,
				notes
			FROM terrain3d_surface_variants
			ORDER BY terrain3d_surface_family_id ASC, is_default DESC, display_name ASC
			LIMIT %d;
			""" % safe_limit
		)
	return _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			terrain3d_surface_variant_id,
			terrain3d_surface_family_id,
			display_name,
			terrain3d_material_profile_id,
			is_default,
			variant_tags_json,
			status,
			notes
		FROM terrain3d_surface_variants
		WHERE terrain3d_surface_family_id = ?
		ORDER BY is_default DESC, display_name ASC
		LIMIT %d;
		""" % safe_limit,
		[normalized_family]
	)


func get_terrain3d_surface_variant(terrain3d_surface_variant_id: String) -> Dictionary:
	if _database_service == null or terrain3d_surface_variant_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			terrain3d_surface_variant_id,
			terrain3d_surface_family_id,
			display_name,
			terrain3d_material_profile_id,
			is_default,
			variant_tags_json,
			status,
			notes
		FROM terrain3d_surface_variants
		WHERE terrain3d_surface_variant_id = ?
		LIMIT 1;
		""".strip_edges(),
		[terrain3d_surface_variant_id.strip_edges()]
	)
	return rows[0] if not rows.is_empty() else {}


func upsert_terrain3d_surface_variant(
	terrain3d_surface_variant_id: String,
	terrain3d_surface_family_id: String,
	display_name: String,
	terrain3d_material_profile_id: String = "",
	is_default: bool = false,
	variant_tags: Variant = [],
	status: String = "draft",
	notes: String = ""
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "terrain3d_surface_variant_id": ""}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "terrain3d_surface_variant_id": ""}
	var normalized_id := terrain3d_surface_variant_id.strip_edges()
	var normalized_family := terrain3d_surface_family_id.strip_edges()
	var normalized_name := display_name.strip_edges()
	if normalized_id.is_empty() or normalized_family.is_empty() or normalized_name.is_empty():
		return {"ok": false, "error": "Surface variant id, family id, and display name are required.", "terrain3d_surface_variant_id": normalized_id}
	var timestamp := str(Time.get_unix_time_from_system())
	var success := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO terrain3d_surface_variants(
			terrain3d_surface_variant_id,
			terrain3d_surface_family_id,
			display_name,
			terrain3d_material_profile_id,
			is_default,
			variant_tags_json,
			status,
			notes,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(terrain3d_surface_variant_id) DO UPDATE SET
			terrain3d_surface_family_id = excluded.terrain3d_surface_family_id,
			display_name = excluded.display_name,
			terrain3d_material_profile_id = excluded.terrain3d_material_profile_id,
			is_default = excluded.is_default,
			variant_tags_json = excluded.variant_tags_json,
			status = excluded.status,
			notes = excluded.notes,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_id,
			normalized_family,
			normalized_name,
			terrain3d_material_profile_id.strip_edges(),
			1 if is_default else 0,
			_normalize_json_array_text(variant_tags),
			status.strip_edges(),
			notes,
			timestamp,
			timestamp,
		]
	))
	return {"ok": success, "error": "" if success else String(_database_service.call("get_last_error")), "terrain3d_surface_variant_id": normalized_id}


func list_biome_surface_family_mappings(limit: int = 256, composite_biome_id: String = "", biome_base_id: String = "") -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var clauses := PackedStringArray()
	var bindings: Array = []
	var normalized_composite := composite_biome_id.strip_edges()
	var normalized_base := biome_base_id.strip_edges()
	if not normalized_composite.is_empty():
		clauses.append("composite_biome_id = ?")
		bindings.append(normalized_composite)
	if not normalized_base.is_empty():
		clauses.append("biome_base_id = ?")
		bindings.append(normalized_base)
	var sql := """
		SELECT
			biome_surface_family_mapping_id,
			biome_base_id,
			composite_biome_id,
			semantic_slot_key,
			terrain3d_surface_family_id,
			mapping_role,
			state_layer,
			weight,
			status,
			notes
		FROM biome_surface_family_mappings
	"""
	if not clauses.is_empty():
		sql += "\nWHERE %s" % " AND ".join(clauses)
	sql += "\nORDER BY composite_biome_id ASC, biome_base_id ASC, semantic_slot_key ASC, mapping_role ASC, state_layer ASC\nLIMIT %d;" % safe_limit
	return _database_service.call("fetch_rows_with_bindings", sql, bindings)


func get_biome_surface_family_mapping(biome_surface_family_mapping_id: String) -> Dictionary:
	if _database_service == null or biome_surface_family_mapping_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			biome_surface_family_mapping_id,
			biome_base_id,
			composite_biome_id,
			semantic_slot_key,
			terrain3d_surface_family_id,
			mapping_role,
			state_layer,
			weight,
			status,
			notes
		FROM biome_surface_family_mappings
		WHERE biome_surface_family_mapping_id = ?
		LIMIT 1;
		""".strip_edges(),
		[biome_surface_family_mapping_id.strip_edges()]
	)
	return rows[0] if not rows.is_empty() else {}


func upsert_biome_surface_family_mapping(
	biome_surface_family_mapping_id: String,
	semantic_slot_key: String,
	terrain3d_surface_family_id: String,
	biome_base_id: String = "",
	composite_biome_id: String = "",
	mapping_role: String = "floor",
	state_layer: String = "base",
	weight: float = 1.0,
	status: String = "draft",
	notes: String = ""
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "biome_surface_family_mapping_id": ""}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "biome_surface_family_mapping_id": ""}
	var normalized_id := biome_surface_family_mapping_id.strip_edges()
	var normalized_slot := semantic_slot_key.strip_edges().to_lower()
	var normalized_family := terrain3d_surface_family_id.strip_edges()
	var normalized_mapping_role := mapping_role.strip_edges().to_lower()
	var normalized_state_layer := state_layer.strip_edges().to_lower()
	var normalized_biome_base_id := biome_base_id.strip_edges()
	var normalized_composite_biome_id := composite_biome_id.strip_edges()
	if normalized_id.is_empty() or normalized_slot.is_empty() or normalized_family.is_empty() or normalized_mapping_role.is_empty() or normalized_state_layer.is_empty():
		return {"ok": false, "error": "Mapping id, semantic slot key, Terrain3D surface family, mapping role, and state layer are required.", "biome_surface_family_mapping_id": normalized_id}
	var timestamp := str(Time.get_unix_time_from_system())
	var success := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO biome_surface_family_mappings(
			biome_surface_family_mapping_id,
			biome_base_id,
			composite_biome_id,
			semantic_slot_key,
			terrain3d_surface_family_id,
			mapping_role,
			state_layer,
			weight,
			status,
			notes,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(biome_surface_family_mapping_id) DO UPDATE SET
			biome_base_id = excluded.biome_base_id,
			composite_biome_id = excluded.composite_biome_id,
			semantic_slot_key = excluded.semantic_slot_key,
			terrain3d_surface_family_id = excluded.terrain3d_surface_family_id,
			mapping_role = excluded.mapping_role,
			state_layer = excluded.state_layer,
			weight = excluded.weight,
			status = excluded.status,
			notes = excluded.notes,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_id,
			null if normalized_biome_base_id.is_empty() else normalized_biome_base_id,
			null if normalized_composite_biome_id.is_empty() else normalized_composite_biome_id,
			normalized_slot,
			normalized_family,
			normalized_mapping_role,
			normalized_state_layer,
			maxf(weight, 0.0),
			status.strip_edges(),
			notes,
			timestamp,
			timestamp,
		]
	))
	return {"ok": success, "error": "" if success else String(_database_service.call("get_last_error")), "biome_surface_family_mapping_id": normalized_id}


func list_terrain_surface_detail_profiles(limit: int = 256, include_inactive: bool = true) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var sql := """
		SELECT
			terrain_surface_detail_profile_id,
			display_name,
			placement_mode,
			pass_role,
			palette_category,
			semantic_slot_key,
			terrain3d_surface_family_id,
			state_layer,
			source_kind,
			mesh_resource_path,
			material_resource_path,
			density,
			spacing,
			cell_width,
			grid_width,
			scale_min,
			scale_max,
			align_to_normal,
			wind_enabled,
			wind_strength,
			wind_scale,
			wind_distance_meters,
			fade_start_meters,
			fade_end_meters,
			lod_distance_bias,
			density_band_filter_json,
			derived_state_filter_json,
			status,
			notes
		FROM terrain_surface_detail_profiles
	"""
	if not include_inactive:
		sql += "\nWHERE status != 'archived'"
	sql += "\nORDER BY palette_category ASC, semantic_slot_key ASC, display_name ASC\nLIMIT %d;" % safe_limit
	return _database_service.call("fetch_rows", sql)


func get_terrain_surface_detail_profile(terrain_surface_detail_profile_id: String) -> Dictionary:
	if _database_service == null or terrain_surface_detail_profile_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			terrain_surface_detail_profile_id,
			display_name,
			placement_mode,
			pass_role,
			palette_category,
			semantic_slot_key,
			terrain3d_surface_family_id,
			state_layer,
			source_kind,
			mesh_resource_path,
			material_resource_path,
			density,
			spacing,
			cell_width,
			grid_width,
			scale_min,
			scale_max,
			align_to_normal,
			wind_enabled,
			wind_strength,
			wind_scale,
			wind_distance_meters,
			fade_start_meters,
			fade_end_meters,
			lod_distance_bias,
			density_band_filter_json,
			derived_state_filter_json,
			status,
			notes
		FROM terrain_surface_detail_profiles
		WHERE terrain_surface_detail_profile_id = ?
		LIMIT 1;
		""".strip_edges(),
		[terrain_surface_detail_profile_id.strip_edges()]
	)
	return rows[0] if not rows.is_empty() else {}


func upsert_terrain_surface_detail_profile(
	terrain_surface_detail_profile_id: String,
	display_name: String,
	placement_mode: String = "transient_surface_detail",
	pass_role: String = "",
	palette_category: String = "grass",
	semantic_slot_key: String = "",
	terrain3d_surface_family_id: String = "",
	state_layer: String = "base",
	source_kind: String = "terrain3d_particles",
	mesh_resource_path: String = "",
	material_resource_path: String = "",
	density: float = 1.0,
	spacing: float = 0.5,
	cell_width: float = 32.0,
	grid_width: int = 9,
	scale_min: float = 0.85,
	scale_max: float = 1.25,
	align_to_normal: bool = true,
	wind_enabled: bool = true,
	wind_strength: float = 1.0,
	wind_scale: float = 1.0,
	wind_distance_meters: float = 48.0,
	fade_start_meters: float = 32.0,
	fade_end_meters: float = 96.0,
	lod_distance_bias: float = 1.0,
	density_band_filter: Variant = [],
	derived_state_filter: Variant = [],
	status: String = "draft",
	notes: String = ""
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "terrain_surface_detail_profile_id": ""}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "terrain_surface_detail_profile_id": ""}
	var normalized_id := terrain_surface_detail_profile_id.strip_edges()
	var normalized_name := display_name.strip_edges()
	var normalized_placement_mode := placement_mode.strip_edges().to_lower()
	var normalized_pass_role := pass_role.strip_edges().to_lower()
	var normalized_palette_category := palette_category.strip_edges().to_lower()
	var normalized_semantic_slot_key := semantic_slot_key.strip_edges().to_lower()
	var normalized_state_layer := state_layer.strip_edges().to_lower()
	var normalized_source_kind := source_kind.strip_edges().to_lower()
	if normalized_id.is_empty() or normalized_name.is_empty() or normalized_placement_mode.is_empty() or normalized_palette_category.is_empty() or normalized_semantic_slot_key.is_empty() or normalized_state_layer.is_empty() or normalized_source_kind.is_empty():
		return {"ok": false, "error": "Detail profile id, display name, placement mode, palette category, semantic slot, state layer, and source kind are required.", "terrain_surface_detail_profile_id": normalized_id}
	var timestamp := str(Time.get_unix_time_from_system())
	var success := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO terrain_surface_detail_profiles(
			terrain_surface_detail_profile_id,
			display_name,
			placement_mode,
			pass_role,
			palette_category,
			semantic_slot_key,
			terrain3d_surface_family_id,
			state_layer,
			source_kind,
			mesh_resource_path,
			material_resource_path,
			density,
			spacing,
			cell_width,
			grid_width,
			scale_min,
			scale_max,
			align_to_normal,
			wind_enabled,
			wind_strength,
			wind_scale,
			wind_distance_meters,
			fade_start_meters,
			fade_end_meters,
			lod_distance_bias,
			density_band_filter_json,
			derived_state_filter_json,
			status,
			notes,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(terrain_surface_detail_profile_id) DO UPDATE SET
			display_name = excluded.display_name,
			placement_mode = excluded.placement_mode,
			pass_role = excluded.pass_role,
			palette_category = excluded.palette_category,
			semantic_slot_key = excluded.semantic_slot_key,
			terrain3d_surface_family_id = excluded.terrain3d_surface_family_id,
			state_layer = excluded.state_layer,
			source_kind = excluded.source_kind,
			mesh_resource_path = excluded.mesh_resource_path,
			material_resource_path = excluded.material_resource_path,
			density = excluded.density,
			spacing = excluded.spacing,
			cell_width = excluded.cell_width,
			grid_width = excluded.grid_width,
			scale_min = excluded.scale_min,
			scale_max = excluded.scale_max,
			align_to_normal = excluded.align_to_normal,
			wind_enabled = excluded.wind_enabled,
			wind_strength = excluded.wind_strength,
			wind_scale = excluded.wind_scale,
			wind_distance_meters = excluded.wind_distance_meters,
			fade_start_meters = excluded.fade_start_meters,
			fade_end_meters = excluded.fade_end_meters,
			lod_distance_bias = excluded.lod_distance_bias,
			density_band_filter_json = excluded.density_band_filter_json,
			derived_state_filter_json = excluded.derived_state_filter_json,
			status = excluded.status,
			notes = excluded.notes,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_id,
			normalized_name,
			normalized_placement_mode,
			normalized_pass_role,
			normalized_palette_category,
			normalized_semantic_slot_key,
			terrain3d_surface_family_id.strip_edges(),
			normalized_state_layer,
			normalized_source_kind,
			mesh_resource_path.strip_edges(),
			material_resource_path.strip_edges(),
			maxf(density, 0.0),
			maxf(spacing, 0.0),
			maxf(cell_width, 1.0),
			maxi(grid_width, 1),
			maxf(scale_min, 0.0),
			maxf(scale_max, 0.0),
			1 if align_to_normal else 0,
			1 if wind_enabled else 0,
			wind_strength,
			maxf(wind_scale, 0.0),
			maxf(wind_distance_meters, 0.0),
			maxf(fade_start_meters, 0.0),
			maxf(fade_end_meters, 0.0),
			maxf(lod_distance_bias, 0.0),
			_normalize_json_array_text(density_band_filter),
			_normalize_json_array_text(derived_state_filter),
			status.strip_edges(),
			notes,
			timestamp,
			timestamp,
		]
	))
	return {"ok": success, "error": "" if success else String(_database_service.call("get_last_error")), "terrain_surface_detail_profile_id": normalized_id}


func count_terrain3d_biome_profiles() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "terrain3d_biome_profiles"))


func list_terrain3d_biome_profiles(limit: int = 64) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	return _database_service.call(
		"fetch_rows",
		"""
		SELECT
			terrain3d_biome_profile_id,
			display_name,
			material_resource_path,
			material_state_json,
			is_default,
			status,
			notes
		FROM terrain3d_biome_profiles
		ORDER BY is_default DESC, display_name ASC
		LIMIT %d;
		""" % safe_limit
	)


func get_terrain3d_biome_profile(terrain3d_biome_profile_id: String) -> Dictionary:
	if _database_service == null or terrain3d_biome_profile_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			terrain3d_biome_profile_id,
			display_name,
			material_resource_path,
			material_state_json,
			is_default,
			status,
			notes
		FROM terrain3d_biome_profiles
		WHERE terrain3d_biome_profile_id = ?
		LIMIT 1;
		""".strip_edges(),
		[terrain3d_biome_profile_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func get_default_terrain3d_biome_profile() -> Dictionary:
	if _database_service == null:
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows",
		"""
		SELECT
			terrain3d_biome_profile_id,
			display_name,
			material_resource_path,
			material_state_json,
			is_default,
			status,
			notes
		FROM terrain3d_biome_profiles
		WHERE is_default = 1
		ORDER BY updated_at DESC
		LIMIT 1;
		"""
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_terrain3d_biome_profile(
	terrain3d_biome_profile_id: String,
	display_name: String,
	is_default: bool = false,
	material_resource_path: String = "",
	material_state: Variant = {},
	notes: String = "",
	status: String = "draft"
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "terrain3d_biome_profile_id": ""}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "terrain3d_biome_profile_id": ""}
	var normalized_id := terrain3d_biome_profile_id.strip_edges()
	var normalized_name := display_name.strip_edges()
	if normalized_id.is_empty() or normalized_name.is_empty():
		return {"ok": false, "error": "Terrain3D biome profile id and display name are required.", "terrain3d_biome_profile_id": normalized_id}
	if is_default:
		_database_service.call("execute", "UPDATE terrain3d_biome_profiles SET is_default = 0 WHERE is_default = 1;")
	var timestamp := str(Time.get_unix_time_from_system())
	var success := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO terrain3d_biome_profiles(
			terrain3d_biome_profile_id,
			display_name,
			is_default,
			material_resource_path,
			material_state_json,
			notes,
			status,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(terrain3d_biome_profile_id) DO UPDATE SET
			display_name = excluded.display_name,
			is_default = excluded.is_default,
			material_resource_path = excluded.material_resource_path,
			material_state_json = excluded.material_state_json,
			notes = excluded.notes,
			status = excluded.status,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_id,
			normalized_name,
			1 if is_default else 0,
			material_resource_path.strip_edges(),
			_normalize_json_object_text(material_state),
			notes,
			status.strip_edges(),
			timestamp,
			timestamp,
		]
	))
	return {
		"ok": success,
		"error": "" if success else String(_database_service.call("get_last_error")),
		"terrain3d_biome_profile_id": normalized_id,
	}


func list_terrain3d_biome_profile_slots(terrain3d_biome_profile_id: String) -> Array:
	if _database_service == null or terrain3d_biome_profile_id.strip_edges().is_empty():
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	return _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			slot_index,
			semantic_slot_key,
			terrain3d_material_profile_id,
			terrain3d_surface_family_id,
			notes
		FROM terrain3d_biome_profile_slots
		WHERE terrain3d_biome_profile_id = ?
		ORDER BY slot_index ASC;
		""".strip_edges(),
		[terrain3d_biome_profile_id.strip_edges()]
	)


func clear_terrain3d_biome_profile_slots(terrain3d_biome_profile_id: String) -> bool:
	if _database_service == null or terrain3d_biome_profile_id.strip_edges().is_empty():
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	return bool(_database_service.call(
		"execute_with_bindings",
		"DELETE FROM terrain3d_biome_profile_slots WHERE terrain3d_biome_profile_id = ?;",
		[terrain3d_biome_profile_id.strip_edges()]
	))


func upsert_terrain3d_biome_profile_slot(
	terrain3d_biome_profile_id: String,
	slot_index: int,
	semantic_slot_key: String,
	terrain3d_material_profile_id: String,
	terrain3d_surface_family_id: String,
	notes: String = ""
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable."}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed."))}
	var normalized_profile := terrain3d_biome_profile_id.strip_edges()
	if normalized_profile.is_empty() or slot_index < 0:
		return {"ok": false, "error": "Terrain3D biome profile id and slot index are required."}
	var timestamp := str(Time.get_unix_time_from_system())
	var success := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO terrain3d_biome_profile_slots(
			terrain3d_biome_profile_id,
			slot_index,
			semantic_slot_key,
			terrain3d_material_profile_id,
			terrain3d_surface_family_id,
			notes,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(terrain3d_biome_profile_id, slot_index) DO UPDATE SET
			semantic_slot_key = excluded.semantic_slot_key,
			terrain3d_material_profile_id = excluded.terrain3d_material_profile_id,
			terrain3d_surface_family_id = excluded.terrain3d_surface_family_id,
			notes = excluded.notes,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_profile,
			slot_index,
			semantic_slot_key.strip_edges(),
			terrain3d_material_profile_id.strip_edges(),
			terrain3d_surface_family_id.strip_edges(),
			notes,
			timestamp,
			timestamp,
		]
	))
	return {"ok": success, "error": "" if success else String(_database_service.call("get_last_error"))}


func clone_terrain3d_biome_profile(
	source_profile_id: String,
	target_profile_id: String,
	display_name: String,
	is_default: bool = false,
	notes: String = ""
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "terrain3d_biome_profile_id": ""}
	var schema_report: Dictionary = _database_service.call("ensure_schema")
	if not bool(schema_report.get("ok", false)):
		return {"ok": false, "error": String(schema_report.get("error", "Schema initialization failed.")), "terrain3d_biome_profile_id": ""}
	var normalized_source := source_profile_id.strip_edges()
	var normalized_target := target_profile_id.strip_edges()
	var normalized_name := display_name.strip_edges()
	if normalized_source.is_empty() or normalized_target.is_empty() or normalized_name.is_empty():
		return {"ok": false, "error": "Source profile, target profile, and display name are required.", "terrain3d_biome_profile_id": normalized_target}
	var source_profile := get_terrain3d_biome_profile(normalized_source)
	if source_profile.is_empty():
		return {"ok": false, "error": "Source biome surface set not found: %s" % normalized_source, "terrain3d_biome_profile_id": normalized_target}
	var effective_notes := notes.strip_edges()
	if effective_notes.is_empty():
		effective_notes = "Cloned from biome surface set %s." % normalized_source
	var profile_result: Dictionary = upsert_terrain3d_biome_profile(
		normalized_target,
		normalized_name,
		is_default,
		String(source_profile.get("material_resource_path", "")),
		String(source_profile.get("material_state_json", "{}")),
		effective_notes,
		"draft"
	)
	if not bool(profile_result.get("ok", false)):
		return profile_result
	if not clear_terrain3d_biome_profile_slots(normalized_target):
		return {"ok": false, "error": String(_database_service.call("get_last_error")), "terrain3d_biome_profile_id": normalized_target}
	var copied_count := 0
	var source_slots: Array = list_terrain3d_biome_profile_slots(normalized_source)
	for slot_any in source_slots:
		if not (slot_any is Dictionary):
			continue
		var slot := slot_any as Dictionary
		var slot_result: Dictionary = upsert_terrain3d_biome_profile_slot(
			normalized_target,
			int(slot.get("slot_index", -1)),
			String(slot.get("semantic_slot_key", "")),
			String(slot.get("terrain3d_material_profile_id", "")),
			String(slot.get("terrain3d_surface_family_id", "")),
			"Cloned from %s slot %d." % [normalized_source, int(slot.get("slot_index", -1))]
		)
		if not bool(slot_result.get("ok", false)):
			return {
				"ok": false,
				"error": String(slot_result.get("error", "Failed to clone profile slot.")),
				"terrain3d_biome_profile_id": normalized_target,
			}
		copied_count += 1
	return {
		"ok": true,
		"error": "",
		"terrain3d_biome_profile_id": normalized_target,
		"copied_slot_count": copied_count,
	}


func count_linked_terrain_targets() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "linked_terrain_targets"))


func list_linked_terrain_targets(limit: int = 256, scene_path: String = "") -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var normalized_scene_path := scene_path.strip_edges()
	var sql := """
		SELECT
			target_id,
			scene_path,
			terrain_path,
			display_name,
			status,
			notes,
			created_at,
			updated_at
		FROM linked_terrain_targets
	""".strip_edges()
	var bindings: Array = []
	if not normalized_scene_path.is_empty():
		sql += "\nWHERE scene_path = ?"
		bindings.append(normalized_scene_path)
	sql += "\nORDER BY scene_path ASC, terrain_path ASC\nLIMIT ?;"
	bindings.append(safe_limit)
	return _database_service.call("fetch_rows_with_bindings", sql, bindings)


func get_linked_terrain_target(scene_path: String, terrain_path: String) -> Dictionary:
	if _database_service == null:
		return {}
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			target_id,
			scene_path,
			terrain_path,
			display_name,
			status,
			notes,
			created_at,
			updated_at
		FROM linked_terrain_targets
		WHERE scene_path = ? AND terrain_path = ?
		LIMIT 1;
		""".strip_edges(),
		[normalized_scene, normalized_terrain]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func link_terrain_target(
	scene_path: String,
	terrain_path: String,
	display_name: String = "",
	notes: String = "",
	status: String = "linked"
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "target_id": ""}
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		return {"ok": false, "error": "Scene path and terrain path are required.", "target_id": ""}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "target_id": ""}
	var target_id := "%s::%s" % [normalized_scene, normalized_terrain]
	var timestamp := str(Time.get_unix_time_from_system())
	var ok := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO linked_terrain_targets(
			target_id,
			scene_path,
			terrain_path,
			display_name,
			status,
			notes,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(scene_path, terrain_path) DO UPDATE SET
			target_id = excluded.target_id,
			display_name = excluded.display_name,
			status = excluded.status,
			notes = excluded.notes,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			target_id,
			normalized_scene,
			normalized_terrain,
			display_name.strip_edges(),
			status.strip_edges(),
			notes,
			timestamp,
			timestamp,
		]
	))
	return {
		"ok": ok,
		"error": "" if ok else String(_database_service.call("get_last_error")),
		"target_id": target_id,
	}


func unlink_terrain_target(scene_path: String, terrain_path: String) -> bool:
	if _database_service == null:
		return false
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		DELETE FROM linked_terrain_targets
		WHERE scene_path = ? AND terrain_path = ?;
		""".strip_edges(),
		[normalized_scene, normalized_terrain]
	))


func get_terrain_procgen_target(scene_path: String, terrain_path: String) -> Dictionary:
	if _database_service == null:
		return {}
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			scene_path,
			terrain_path,
			active_composite_biome_id,
			scope_mode,
			height_field_mode,
			height_field_source_path,
			height_block_size_regions,
			height_min_meters,
			height_max_meters,
			height_blur_radius,
			weight_blur_radius,
			weight_relax_strength,
			emit_rock_splat,
			water_edge_max_slope,
			underwater_rock_mix,
			active_biome_generation_preset_id,
			biome_field_mode,
			biome_field_source_path,
			biome_field_baked_path,
			biome_field_formula_json,
			topology_field_mode,
			topology_field_source_path,
			topology_field_baked_path,
			topology_field_formula_json,
			derived_wet_mask_path,
			derived_underwater_mask_path,
			derived_rock_mask_path,
			derived_snow_mask_path,
			derived_shoreline_mask_path,
			derived_cliff_candidate_mask_path,
			density_mask_path,
			runtime_grass_enabled,
			rock_pass_enabled,
			tree_pass_enabled,
			ground_foliage_pass_enabled,
			runtime_grass_density_scale,
			rock_pass_density_scale,
			tree_pass_density_scale,
			ground_foliage_density_scale,
			notes,
			created_at,
			updated_at
		FROM terrain_procgen_targets
		WHERE scene_path = ? AND terrain_path = ?
		LIMIT 1;
		""".strip_edges(),
		[normalized_scene, normalized_terrain]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_terrain_procgen_target(
	scene_path: String,
	terrain_path: String,
	active_composite_biome_id: String = "",
	scope_mode: String = "selected_regions",
	height_field_mode: String = "image",
	height_field_source_path: String = "",
	height_block_size_regions: int = 1,
	height_min_meters: float = 0.0,
	height_max_meters: float = 64.0,
	height_blur_radius: int = 0,
	weight_blur_radius: int = 2,
	weight_relax_strength: float = 0.0,
	emit_rock_splat: bool = false,
	water_edge_max_slope: float = 32.0,
	underwater_rock_mix: float = 0.15,
	active_biome_generation_preset_id: String = "",
	biome_field_mode: String = "formula",
	biome_field_source_path: String = "",
	biome_field_baked_path: String = "",
	biome_field_formula: Variant = {},
	topology_field_mode: String = "formula",
	topology_field_source_path: String = "",
	topology_field_baked_path: String = "",
	topology_field_formula: Variant = {},
	derived_wet_mask_path: String = "",
	derived_underwater_mask_path: String = "",
	derived_rock_mask_path: String = "",
	derived_snow_mask_path: String = "",
	derived_shoreline_mask_path: String = "",
	derived_cliff_candidate_mask_path: String = "",
	density_mask_path: String = "",
	runtime_grass_enabled: bool = true,
	rock_pass_enabled: bool = true,
	tree_pass_enabled: bool = true,
	ground_foliage_pass_enabled: bool = true,
	runtime_grass_density_scale: float = 1.0,
	rock_pass_density_scale: float = 1.0,
	tree_pass_density_scale: float = 1.0,
	ground_foliage_density_scale: float = 1.0,
	notes: String = ""
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "scene_path": "", "terrain_path": ""}
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		return {"ok": false, "error": "Scene path and terrain path are required.", "scene_path": normalized_scene, "terrain_path": normalized_terrain}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "scene_path": normalized_scene, "terrain_path": normalized_terrain}
	var timestamp := int(Time.get_unix_time_from_system())
	var ok := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO terrain_procgen_targets(
			scene_path,
			terrain_path,
			active_composite_biome_id,
			scope_mode,
			height_field_mode,
			height_field_source_path,
			height_block_size_regions,
			height_min_meters,
			height_max_meters,
			height_blur_radius,
			weight_blur_radius,
			weight_relax_strength,
			emit_rock_splat,
			water_edge_max_slope,
			underwater_rock_mix,
			active_biome_generation_preset_id,
			biome_field_mode,
			biome_field_source_path,
			biome_field_baked_path,
			biome_field_formula_json,
			topology_field_mode,
			topology_field_source_path,
			topology_field_baked_path,
			topology_field_formula_json,
			derived_wet_mask_path,
			derived_underwater_mask_path,
			derived_rock_mask_path,
			derived_snow_mask_path,
			derived_shoreline_mask_path,
			derived_cliff_candidate_mask_path,
			density_mask_path,
			runtime_grass_enabled,
			rock_pass_enabled,
			tree_pass_enabled,
			ground_foliage_pass_enabled,
			runtime_grass_density_scale,
			rock_pass_density_scale,
			tree_pass_density_scale,
			ground_foliage_density_scale,
			notes,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(scene_path, terrain_path) DO UPDATE SET
			active_composite_biome_id = excluded.active_composite_biome_id,
			scope_mode = excluded.scope_mode,
			height_field_mode = excluded.height_field_mode,
			height_field_source_path = excluded.height_field_source_path,
			height_block_size_regions = excluded.height_block_size_regions,
			height_min_meters = excluded.height_min_meters,
			height_max_meters = excluded.height_max_meters,
			height_blur_radius = excluded.height_blur_radius,
			weight_blur_radius = excluded.weight_blur_radius,
			weight_relax_strength = excluded.weight_relax_strength,
			emit_rock_splat = excluded.emit_rock_splat,
			water_edge_max_slope = excluded.water_edge_max_slope,
			underwater_rock_mix = excluded.underwater_rock_mix,
			active_biome_generation_preset_id = excluded.active_biome_generation_preset_id,
			biome_field_mode = excluded.biome_field_mode,
			biome_field_source_path = excluded.biome_field_source_path,
			biome_field_baked_path = excluded.biome_field_baked_path,
			biome_field_formula_json = excluded.biome_field_formula_json,
			topology_field_mode = excluded.topology_field_mode,
			topology_field_source_path = excluded.topology_field_source_path,
			topology_field_baked_path = excluded.topology_field_baked_path,
			topology_field_formula_json = excluded.topology_field_formula_json,
			derived_wet_mask_path = excluded.derived_wet_mask_path,
			derived_underwater_mask_path = excluded.derived_underwater_mask_path,
			derived_rock_mask_path = excluded.derived_rock_mask_path,
			derived_snow_mask_path = excluded.derived_snow_mask_path,
			derived_shoreline_mask_path = excluded.derived_shoreline_mask_path,
			derived_cliff_candidate_mask_path = excluded.derived_cliff_candidate_mask_path,
			density_mask_path = excluded.density_mask_path,
			runtime_grass_enabled = excluded.runtime_grass_enabled,
			rock_pass_enabled = excluded.rock_pass_enabled,
			tree_pass_enabled = excluded.tree_pass_enabled,
			ground_foliage_pass_enabled = excluded.ground_foliage_pass_enabled,
			runtime_grass_density_scale = excluded.runtime_grass_density_scale,
			rock_pass_density_scale = excluded.rock_pass_density_scale,
			tree_pass_density_scale = excluded.tree_pass_density_scale,
			ground_foliage_density_scale = excluded.ground_foliage_density_scale,
			notes = excluded.notes,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_scene,
			normalized_terrain,
			active_composite_biome_id.strip_edges(),
			scope_mode.strip_edges(),
			height_field_mode.strip_edges(),
			height_field_source_path.strip_edges(),
			maxi(height_block_size_regions, 1),
			height_min_meters,
			height_max_meters,
			maxi(height_blur_radius, 0),
			maxi(weight_blur_radius, 0),
			maxf(weight_relax_strength, 0.0),
			1 if emit_rock_splat else 0,
			maxf(water_edge_max_slope, 0.0),
			clampf(underwater_rock_mix, 0.0, 1.0),
			active_biome_generation_preset_id.strip_edges(),
			biome_field_mode.strip_edges(),
			biome_field_source_path.strip_edges(),
			biome_field_baked_path.strip_edges(),
			_normalize_json_object_text(biome_field_formula),
			topology_field_mode.strip_edges(),
			topology_field_source_path.strip_edges(),
			topology_field_baked_path.strip_edges(),
			_normalize_json_object_text(topology_field_formula),
			derived_wet_mask_path.strip_edges(),
			derived_underwater_mask_path.strip_edges(),
			derived_rock_mask_path.strip_edges(),
			derived_snow_mask_path.strip_edges(),
			derived_shoreline_mask_path.strip_edges(),
			derived_cliff_candidate_mask_path.strip_edges(),
			density_mask_path.strip_edges(),
			1 if runtime_grass_enabled else 0,
			1 if rock_pass_enabled else 0,
			1 if tree_pass_enabled else 0,
			1 if ground_foliage_pass_enabled else 0,
			maxf(runtime_grass_density_scale, 0.0),
			maxf(rock_pass_density_scale, 0.0),
			maxf(tree_pass_density_scale, 0.0),
			maxf(ground_foliage_density_scale, 0.0),
			notes,
			timestamp,
			timestamp,
		]
	))
	return {
		"ok": ok,
		"error": "" if ok else String(_database_service.call("get_last_error")),
		"scene_path": normalized_scene,
		"terrain_path": normalized_terrain,
	}


func reset_terrain_procgen_target_state(scene_path: String, terrain_path: String, clear_override_volumes: bool = true) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "scene_path": "", "terrain_path": ""}
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		return {"ok": false, "error": "Scene path and terrain path are required.", "scene_path": normalized_scene, "terrain_path": normalized_terrain}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "scene_path": normalized_scene, "terrain_path": normalized_terrain}
	var ok_regions := bool(_database_service.call(
		"execute_with_bindings",
		"DELETE FROM terrain_procgen_region_state WHERE scene_path = ? AND terrain_path = ?;",
		[normalized_scene, normalized_terrain]
	))
	if not ok_regions:
		return {"ok": false, "error": String(_database_service.call("get_last_error")), "scene_path": normalized_scene, "terrain_path": normalized_terrain}
	if clear_override_volumes:
		var ok_volumes := bool(_database_service.call(
			"execute_with_bindings",
			"DELETE FROM terrain_procgen_override_volumes WHERE scene_path = ? AND terrain_path = ?;",
			[normalized_scene, normalized_terrain]
		))
		if not ok_volumes:
			return {"ok": false, "error": String(_database_service.call("get_last_error")), "scene_path": normalized_scene, "terrain_path": normalized_terrain}
	var ok_target := bool(_database_service.call(
		"execute_with_bindings",
		"DELETE FROM terrain_procgen_targets WHERE scene_path = ? AND terrain_path = ?;",
		[normalized_scene, normalized_terrain]
	))
	return {
		"ok": ok_target,
		"error": "" if ok_target else String(_database_service.call("get_last_error")),
		"scene_path": normalized_scene,
		"terrain_path": normalized_terrain,
	}


func list_terrain_procgen_region_state(scene_path: String, terrain_path: String) -> Array:
	if _database_service == null:
		return []
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			scene_path,
			terrain_path,
			region_x,
			region_y,
			is_selected,
			height_dirty,
			biome_field_dirty,
			topology_field_dirty,
			splat_dirty,
			grass_dirty,
			scatter_dirty,
			dirty_reason,
			updated_at
		FROM terrain_procgen_region_state
		WHERE scene_path = ? AND terrain_path = ?
		ORDER BY region_y ASC, region_x ASC;
		""".strip_edges(),
		[normalized_scene, normalized_terrain]
	)
	var out: Array = []
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := (row_any as Dictionary).duplicate(true)
		row["dirty_domains"] = _row_dirty_domains(row)
		row["is_dirty"] = not (row["dirty_domains"] as Array).is_empty()
		out.append(row)
	return out


func sync_terrain_procgen_regions(scene_path: String, terrain_path: String, region_locations: Array, select_if_missing: bool = true) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "synced": 0}
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		return {"ok": false, "error": "Scene path and terrain path are required.", "synced": 0}
	var schema_report: Dictionary = _database_service.call("ensure_schema")
	if not bool(schema_report.get("ok", false)):
		return {"ok": false, "error": String(schema_report.get("error", "Schema initialization failed.")), "synced": 0}
	var existing_rows := list_terrain_procgen_region_state(normalized_scene, normalized_terrain)
	var existing_by_key := {}
	for row_any in existing_rows:
		if row_any is Dictionary:
			var row := row_any as Dictionary
			existing_by_key[_region_key(int(row.get("region_x", 0)), int(row.get("region_y", 0)))] = row
	var synced := 0
	for region_any in region_locations:
		var region := _region_xy_from_variant(region_any)
		if region.is_empty():
			continue
		var key := _region_key(int(region.get("x", 0)), int(region.get("y", 0)))
		var existing: Dictionary = existing_by_key.get(key, {})
		var selected := bool(existing.get("is_selected", select_if_missing))
		var dirty_domains: Array = []
		if existing.is_empty():
			dirty_domains = ["height", "biome_field", "topology_field", "splat", "grass", "scatter"]
		else:
			dirty_domains = existing.get("dirty_domains", []) if existing.has("dirty_domains") else _row_dirty_domains(existing)
		var upsert_report := upsert_terrain_procgen_region_state(
			normalized_scene,
			normalized_terrain,
			int(region.get("x", 0)),
			int(region.get("y", 0)),
			selected,
			dirty_domains,
			String(existing.get("dirty_reason", ""))
		)
		if not bool(upsert_report.get("ok", false)):
			return {"ok": false, "error": String(upsert_report.get("error", "Failed to sync terrain region.")), "synced": synced}
		synced += 1
	return {"ok": true, "error": "", "synced": synced}


func upsert_terrain_procgen_region_state(
	scene_path: String,
	terrain_path: String,
	region_x: int,
	region_y: int,
	is_selected: bool = true,
	dirty_domains: Variant = [],
	dirty_reason: String = ""
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "region_x": region_x, "region_y": region_y}
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		return {"ok": false, "error": "Scene path and terrain path are required.", "region_x": region_x, "region_y": region_y}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "region_x": region_x, "region_y": region_y}
	var normalized_domains := _normalize_dirty_domain_list(dirty_domains)
	var timestamp := int(Time.get_unix_time_from_system())
	var ok := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO terrain_procgen_region_state(
			scene_path,
			terrain_path,
			region_x,
			region_y,
			is_selected,
			height_dirty,
			biome_field_dirty,
			topology_field_dirty,
			splat_dirty,
			grass_dirty,
			scatter_dirty,
			dirty_reason,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(scene_path, terrain_path, region_x, region_y) DO UPDATE SET
			is_selected = excluded.is_selected,
			height_dirty = excluded.height_dirty,
			biome_field_dirty = excluded.biome_field_dirty,
			topology_field_dirty = excluded.topology_field_dirty,
			splat_dirty = excluded.splat_dirty,
			grass_dirty = excluded.grass_dirty,
			scatter_dirty = excluded.scatter_dirty,
			dirty_reason = excluded.dirty_reason,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_scene,
			normalized_terrain,
			region_x,
			region_y,
			1 if is_selected else 0,
			1 if normalized_domains.has("height") else 0,
			1 if normalized_domains.has("biome_field") else 0,
			1 if normalized_domains.has("topology_field") else 0,
			1 if normalized_domains.has("splat") else 0,
			1 if normalized_domains.has("grass") else 0,
			1 if normalized_domains.has("scatter") else 0,
			dirty_reason,
			timestamp,
		]
	))
	return {
		"ok": ok,
		"error": "" if ok else String(_database_service.call("get_last_error")),
		"region_x": region_x,
		"region_y": region_y,
	}


func set_selected_terrain_procgen_regions(scene_path: String, terrain_path: String, region_locations: Array, clear_others: bool = true) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "selected_count": 0}
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		return {"ok": false, "error": "Scene path and terrain path are required.", "selected_count": 0}
	var sync_report := sync_terrain_procgen_regions(normalized_scene, normalized_terrain, region_locations)
	if not bool(sync_report.get("ok", false)):
		return sync_report
	var selected_keys := {}
	for region_any in region_locations:
		var region := _region_xy_from_variant(region_any)
		if region.is_empty():
			continue
		selected_keys[_region_key(int(region.get("x", 0)), int(region.get("y", 0)))] = true
	var rows := list_terrain_procgen_region_state(normalized_scene, normalized_terrain)
	var selected_count := 0
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var key := _region_key(int(row.get("region_x", 0)), int(row.get("region_y", 0)))
		var select_value := selected_keys.has(key)
		if not select_value and not clear_others:
			continue
		var dirty_domains := row.get("dirty_domains", []) if row.has("dirty_domains") else _row_dirty_domains(row)
		var upsert_report := upsert_terrain_procgen_region_state(
			normalized_scene,
			normalized_terrain,
			int(row.get("region_x", 0)),
			int(row.get("region_y", 0)),
			select_value,
			dirty_domains,
			String(row.get("dirty_reason", ""))
		)
		if not bool(upsert_report.get("ok", false)):
			return {"ok": false, "error": String(upsert_report.get("error", "Failed to update region selection.")), "selected_count": selected_count}
		if select_value:
			selected_count += 1
	return {"ok": true, "error": "", "selected_count": selected_count}


func mark_terrain_procgen_region_dirty_domains(scene_path: String, terrain_path: String, region_locations: Array, dirty_domains: Variant, dirty_reason: String = "") -> Dictionary:
	return _update_terrain_procgen_region_dirty_domains(scene_path, terrain_path, region_locations, dirty_domains, true, dirty_reason)


func clear_terrain_procgen_region_dirty_domains(scene_path: String, terrain_path: String, region_locations: Array, cleared_domains: Variant, dirty_reason: String = "") -> Dictionary:
	return _update_terrain_procgen_region_dirty_domains(scene_path, terrain_path, region_locations, cleared_domains, false, dirty_reason)


func list_selected_terrain_procgen_regions(scene_path: String, terrain_path: String) -> Array:
	var rows := list_terrain_procgen_region_state(scene_path, terrain_path)
	var out: Array = []
	for row_any in rows:
		if row_any is Dictionary and bool((row_any as Dictionary).get("is_selected", false)):
			out.append(row_any)
	return out


func list_terrain_surface_profiles(limit: int = 64, include_inactive: bool = true) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var sql := """
		SELECT
			surface_profile_id,
			semantic_slot_key,
			display_name,
			material_profile_id,
			terrain3d_material_profile_id,
			terrain3d_surface_family_id,
			surface_category,
			default_topology_profile_id,
			allows_grass_filler,
			allows_simple_rocks,
			is_reserved,
			is_active,
			notes
		FROM terrain_surface_profiles
	"""
	if not include_inactive:
		sql += "\nWHERE is_active = 1"
	sql += "\nORDER BY is_reserved ASC, semantic_slot_key ASC\nLIMIT %d;" % safe_limit
	return _database_service.call("fetch_rows", sql)


func get_surface_profile(surface_profile_id: String) -> Dictionary:
	if _database_service == null or surface_profile_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			surface_profile_id,
			semantic_slot_key,
			display_name,
			material_profile_id,
			terrain3d_material_profile_id,
			terrain3d_surface_family_id,
			surface_category,
			default_topology_profile_id,
			allows_grass_filler,
			allows_simple_rocks,
			is_reserved,
			is_active,
			notes
		FROM terrain_surface_profiles
		WHERE surface_profile_id = ?
		LIMIT 1;
		""".strip_edges(),
		[surface_profile_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_surface_profile(
	surface_profile_id: String,
	semantic_slot_key: String,
	display_name: String,
	terrain3d_material_profile_id: String = "",
	surface_category: String = "",
	default_topology_profile_id: String = "",
	allows_grass_filler: bool = false,
	allows_simple_rocks: bool = false,
	is_reserved: bool = false,
	is_active: bool = true,
	notes: String = "",
	terrain3d_surface_family_id: String = ""
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "surface_profile_id": ""}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "surface_profile_id": ""}
	var normalized_id := surface_profile_id.strip_edges()
	var normalized_key := semantic_slot_key.strip_edges().to_lower()
	var normalized_name := display_name.strip_edges()
	if normalized_id.is_empty() or normalized_key.is_empty() or normalized_name.is_empty():
		return {"ok": false, "error": "Surface profile id, semantic slot key, and display name are required.", "surface_profile_id": normalized_id}
	var timestamp := str(Time.get_unix_time_from_system())
	var success := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO terrain_surface_profiles(
			surface_profile_id,
			semantic_slot_key,
			display_name,
			material_profile_id,
			terrain3d_material_profile_id,
			terrain3d_surface_family_id,
			surface_category,
			default_topology_profile_id,
			allows_grass_filler,
			allows_simple_rocks,
			is_reserved,
			is_active,
			notes,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(surface_profile_id) DO UPDATE SET
			semantic_slot_key = excluded.semantic_slot_key,
			display_name = excluded.display_name,
			material_profile_id = excluded.material_profile_id,
			terrain3d_material_profile_id = excluded.terrain3d_material_profile_id,
			terrain3d_surface_family_id = excluded.terrain3d_surface_family_id,
			surface_category = excluded.surface_category,
			default_topology_profile_id = excluded.default_topology_profile_id,
			allows_grass_filler = excluded.allows_grass_filler,
			allows_simple_rocks = excluded.allows_simple_rocks,
			is_reserved = excluded.is_reserved,
			is_active = excluded.is_active,
			notes = excluded.notes,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_id,
			normalized_key,
			normalized_name,
			"",
			terrain3d_material_profile_id.strip_edges(),
			terrain3d_surface_family_id.strip_edges(),
			surface_category.strip_edges(),
			default_topology_profile_id.strip_edges(),
			1 if allows_grass_filler else 0,
			1 if allows_simple_rocks else 0,
			1 if is_reserved else 0,
			1 if is_active else 0,
			notes,
			timestamp,
			timestamp,
		]
	))
	return {
		"ok": success,
		"error": "" if success else String(_database_service.call("get_last_error")),
		"surface_profile_id": normalized_id,
	}


func list_surface_slot_bindings_for_scene(scene_path: String, terrain_path: String = "") -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var normalized_scene_path := scene_path.strip_edges()
	if normalized_scene_path.is_empty():
		return []
	var clauses := PackedStringArray(["scene_path = ?"])
	var bindings: Array = [normalized_scene_path]
	var normalized_terrain_path := terrain_path.strip_edges()
	if not normalized_terrain_path.is_empty():
		clauses.append("terrain_path = ?")
		bindings.append(normalized_terrain_path)
	return _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			binding_id,
			scene_path,
			terrain_path,
			slot_index,
			surface_profile_id,
			notes
		FROM terrain_surface_slot_bindings
		WHERE %s
		ORDER BY terrain_path ASC, slot_index ASC;
		""" % " AND ".join(clauses),
		bindings
	)


func get_surface_slot_binding(scene_path: String, terrain_path: String, slot_index: int) -> Dictionary:
	if _database_service == null:
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty() or slot_index < 0:
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			binding_id,
			scene_path,
			terrain_path,
			slot_index,
			surface_profile_id,
			notes
		FROM terrain_surface_slot_bindings
		WHERE scene_path = ? AND terrain_path = ? AND slot_index = ?
		LIMIT 1;
		""".strip_edges(),
		[normalized_scene, normalized_terrain, slot_index]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_surface_slot_binding(
	scene_path: String,
	terrain_path: String,
	slot_index: int,
	surface_profile_id: String,
	notes: String = ""
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "binding_id": ""}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "binding_id": ""}
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	var normalized_surface := surface_profile_id.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty() or slot_index < 0 or normalized_surface.is_empty():
		return {"ok": false, "error": "Scene path, terrain path, slot index, and surface profile are required.", "binding_id": ""}
	var binding_id := "%s::%s::slot::%d" % [normalized_scene, normalized_terrain, slot_index]
	var timestamp := str(Time.get_unix_time_from_system())
	var success := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO terrain_surface_slot_bindings(
			binding_id,
			scene_path,
			terrain_path,
			slot_index,
			surface_profile_id,
			notes,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(scene_path, terrain_path, slot_index) DO UPDATE SET
			binding_id = excluded.binding_id,
			surface_profile_id = excluded.surface_profile_id,
			notes = excluded.notes,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			binding_id,
			normalized_scene,
			normalized_terrain,
			slot_index,
			normalized_surface,
			notes,
			timestamp,
			timestamp,
		]
	))
	return {
		"ok": success,
		"error": "" if success else String(_database_service.call("get_last_error")),
		"binding_id": binding_id,
	}


func clear_surface_slot_binding(scene_path: String, terrain_path: String, slot_index: int) -> bool:
	if _database_service == null:
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty() or slot_index < 0:
		return false
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		DELETE FROM terrain_surface_slot_bindings
		WHERE scene_path = ? AND terrain_path = ? AND slot_index = ?;
		""".strip_edges(),
		[normalized_scene, normalized_terrain, slot_index]
	))


func clear_surface_slot_bindings_for_terrain(scene_path: String, terrain_path: String) -> bool:
	if _database_service == null:
		return false
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return false
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		return false
	return bool(_database_service.call(
		"execute_with_bindings",
		"""
		DELETE FROM terrain_surface_slot_bindings
		WHERE scene_path = ? AND terrain_path = ?;
		""".strip_edges(),
		[normalized_scene, normalized_terrain]
	))


func seed_static_surface_slot_bindings(
	scene_path: String,
	terrain_path: String,
	slot_count: int,
	overwrite_existing: bool = true
) -> Dictionary:
	var report := {
		"ok": false,
		"error": "",
		"bound_count": 0,
		"assigned": [],
	}
	if _database_service == null:
		report.error = "Database service unavailable."
		return report
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		report.error = "Scene path and terrain path are required."
		return report
	if slot_count <= 0:
		report.ok = true
		return report
	var schema_report: Dictionary = _database_service.call("ensure_schema")
	if not bool(schema_report.get("ok", false)):
		report.error = String(schema_report.get("error", "Schema initialization failed."))
		return report
	var surface_rows: Array = list_terrain_surface_profiles(64, true)
	var surface_by_key := {}
	for row_any in surface_rows:
		if row_any is Dictionary:
			var row := row_any as Dictionary
			surface_by_key[String(row.get("semantic_slot_key", ""))] = row
	if overwrite_existing and not clear_surface_slot_bindings_for_terrain(normalized_scene, normalized_terrain):
		report.error = String(_database_service.call("get_last_error"))
		return report
	var assignment_limit := mini(slot_count, DEFAULT_TERRAIN_SLOT_LAYOUT.size())
	for slot_index in range(assignment_limit):
		var slot_layout: Dictionary = DEFAULT_TERRAIN_SLOT_LAYOUT[slot_index] as Dictionary
		if slot_layout.is_empty():
			continue
		var slot_key := String(slot_layout.get("semantic_slot_key", "")).strip_edges()
		if slot_key.is_empty():
			continue
		var surface_row: Dictionary = surface_by_key.get(slot_key, {})
		if surface_row.is_empty():
			report.error = "Missing terrain surface profile for semantic slot '%s'." % slot_key
			return report
		var upsert_report: Dictionary = upsert_surface_slot_binding(
			normalized_scene,
			normalized_terrain,
			slot_index,
			String(surface_row.get("surface_profile_id", "")),
			"Static biome setup seeded %s." % slot_key
		)
		if not bool(upsert_report.get("ok", false)):
			report.error = String(upsert_report.get("error", "Failed to seed static surface slot bindings."))
			return report
		report.bound_count += 1
		var assigned: Array = report.get("assigned", [])
		assigned.append({
			"slot_index": slot_index,
			"semantic_slot_key": slot_key,
			"surface_profile_id": String(surface_row.get("surface_profile_id", "")),
		})
		report.assigned = assigned
	report.ok = true
	return report


func count_biome_surface_spawn_rules() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "biome_surface_spawn_rules"))


func count_scatter_lod_profiles() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "scatter_lod_profiles"))


func count_vegetation_families() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "vegetation_families"))


func count_rock_families() -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	return int(_database_service.call("count_rows", "rock_families"))


func count_scatter_mesh_profiles(domain: String = "") -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	var normalized_domain := domain.strip_edges()
	if normalized_domain.is_empty():
		return int(_database_service.call("count_rows", "scatter_mesh_profiles"))
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"SELECT COUNT(*) AS row_count FROM scatter_mesh_profiles WHERE domain = ?;",
		[normalized_domain]
	)
	if rows.is_empty() or not (rows[0] is Dictionary):
		return 0
	return int((rows[0] as Dictionary).get("row_count", 0))


func list_scatter_mesh_profiles(domain: String = "", family_id: String = "", limit: int = 128) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var clauses := PackedStringArray()
	var bindings: Array = []
	var normalized_domain := domain.strip_edges()
	var normalized_family := family_id.strip_edges()
	if not normalized_domain.is_empty():
		clauses.append("domain = ?")
		bindings.append(normalized_domain)
	if not normalized_family.is_empty():
		clauses.append("family_id = ?")
		bindings.append(normalized_family)
	var sql := """
		SELECT
			scatter_mesh_profile_id,
			domain,
			family_id,
			display_name,
			scene_path,
			pass_role,
			major_group,
			bbox_size_json,
			bbox_longest_axis_m,
			size_band,
			manual_size_override,
			placement_mode,
			compatible_density_bands_json,
			compatible_state_layers_json,
			associated_semantic_surfaces_json,
			limit_semantic_surfaces_json,
			allowed_semantic_surfaces_json,
			blocked_semantic_surfaces_json,
			auto_scatter_enabled,
			deterministic_seed,
			density_per_square_meter,
			min_scale,
			max_scale,
			horizontal_jitter_m,
			vertical_jitter_m,
			pitch_jitter_degrees,
			yaw_jitter_degrees,
			roll_jitter_degrees,
			slope_min_degrees,
			slope_max_degrees,
			height_min,
			height_max,
			lod_profile_id,
			notes,
			status
		FROM scatter_mesh_profiles
	""".strip_edges()
	if not clauses.is_empty():
		sql += "\nWHERE %s" % " AND ".join(clauses)
	sql += "\nORDER BY domain ASC, family_id ASC, display_name ASC\nLIMIT ?;"
	bindings.append(safe_limit)
	return _database_service.call("fetch_rows_with_bindings", sql, bindings)


func get_scatter_mesh_profile(scatter_mesh_profile_id: String) -> Dictionary:
	if _database_service == null or scatter_mesh_profile_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			scatter_mesh_profile_id,
			domain,
			family_id,
			display_name,
			scene_path,
			pass_role,
			major_group,
			bbox_size_json,
			bbox_longest_axis_m,
			size_band,
			manual_size_override,
			placement_mode,
			compatible_density_bands_json,
			compatible_state_layers_json,
			associated_semantic_surfaces_json,
			limit_semantic_surfaces_json,
			allowed_semantic_surfaces_json,
			blocked_semantic_surfaces_json,
			auto_scatter_enabled,
			deterministic_seed,
			density_per_square_meter,
			min_scale,
			max_scale,
			horizontal_jitter_m,
			vertical_jitter_m,
			pitch_jitter_degrees,
			yaw_jitter_degrees,
			roll_jitter_degrees,
			slope_min_degrees,
			slope_max_degrees,
			height_min,
			height_max,
			lod_profile_id,
			notes,
			status
		FROM scatter_mesh_profiles
		WHERE scatter_mesh_profile_id = ?
		LIMIT 1;
		""".strip_edges(),
		[scatter_mesh_profile_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_scatter_mesh_profile(
	scatter_mesh_profile_id: String,
	domain: String,
	family_id: String,
	display_name: String,
	scene_path: String,
	associated_semantic_surfaces: Variant,
	limit_semantic_surfaces: Variant,
	allowed_semantic_surfaces: Variant,
	blocked_semantic_surfaces: Variant,
	auto_scatter_enabled: bool,
	deterministic_seed: int,
	density_per_square_meter: float,
	min_scale: float,
	max_scale: float,
	horizontal_jitter_m: float,
	vertical_jitter_m: float,
	pitch_jitter_degrees: float,
	yaw_jitter_degrees: float,
	roll_jitter_degrees: float,
	slope_min_degrees: float,
	slope_max_degrees: float,
	height_min: float,
	height_max: float,
	lod_profile_id: String,
	pass_role: String = "",
	major_group: String = "",
	bbox_size: Variant = [0.0, 0.0, 0.0],
	bbox_longest_axis_m: float = 0.0,
	size_band: String = "",
	manual_size_override: String = "",
	placement_mode: String = "",
	compatible_density_bands: Variant = [],
	compatible_state_layers: Variant = [],
	notes: String = "",
	status: String = "draft"
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "scatter_mesh_profile_id": ""}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {"ok": false, "error": String(report.get("error", "Schema initialization failed.")), "scatter_mesh_profile_id": ""}
	var normalized_id := scatter_mesh_profile_id.strip_edges()
	var normalized_domain := domain.strip_edges()
	var normalized_family := family_id.strip_edges()
	var normalized_name := display_name.strip_edges()
	if normalized_id.is_empty() or normalized_domain.is_empty() or normalized_family.is_empty() or normalized_name.is_empty():
		return {"ok": false, "error": "Scatter mesh id, domain, family, and display name are required.", "scatter_mesh_profile_id": normalized_id}
	var timestamp := str(Time.get_unix_time_from_system())
	var success := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO scatter_mesh_profiles(
			scatter_mesh_profile_id,
			domain,
			family_id,
			display_name,
			scene_path,
			pass_role,
			major_group,
			bbox_size_json,
			bbox_longest_axis_m,
			size_band,
			manual_size_override,
			placement_mode,
			compatible_density_bands_json,
			compatible_state_layers_json,
			associated_semantic_surfaces_json,
			limit_semantic_surfaces_json,
			allowed_semantic_surfaces_json,
			blocked_semantic_surfaces_json,
			auto_scatter_enabled,
			deterministic_seed,
			density_per_square_meter,
			min_scale,
			max_scale,
			horizontal_jitter_m,
			vertical_jitter_m,
			pitch_jitter_degrees,
			yaw_jitter_degrees,
			roll_jitter_degrees,
			slope_min_degrees,
			slope_max_degrees,
			height_min,
			height_max,
			lod_profile_id,
			notes,
			status,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(scatter_mesh_profile_id) DO UPDATE SET
			domain = excluded.domain,
			family_id = excluded.family_id,
			display_name = excluded.display_name,
			scene_path = excluded.scene_path,
			pass_role = excluded.pass_role,
			major_group = excluded.major_group,
			bbox_size_json = excluded.bbox_size_json,
			bbox_longest_axis_m = excluded.bbox_longest_axis_m,
			size_band = excluded.size_band,
			manual_size_override = excluded.manual_size_override,
			placement_mode = excluded.placement_mode,
			compatible_density_bands_json = excluded.compatible_density_bands_json,
			compatible_state_layers_json = excluded.compatible_state_layers_json,
			associated_semantic_surfaces_json = excluded.associated_semantic_surfaces_json,
			limit_semantic_surfaces_json = excluded.limit_semantic_surfaces_json,
			allowed_semantic_surfaces_json = excluded.allowed_semantic_surfaces_json,
			blocked_semantic_surfaces_json = excluded.blocked_semantic_surfaces_json,
			auto_scatter_enabled = excluded.auto_scatter_enabled,
			deterministic_seed = excluded.deterministic_seed,
			density_per_square_meter = excluded.density_per_square_meter,
			min_scale = excluded.min_scale,
			max_scale = excluded.max_scale,
			horizontal_jitter_m = excluded.horizontal_jitter_m,
			vertical_jitter_m = excluded.vertical_jitter_m,
			pitch_jitter_degrees = excluded.pitch_jitter_degrees,
			yaw_jitter_degrees = excluded.yaw_jitter_degrees,
			roll_jitter_degrees = excluded.roll_jitter_degrees,
			slope_min_degrees = excluded.slope_min_degrees,
			slope_max_degrees = excluded.slope_max_degrees,
			height_min = excluded.height_min,
			height_max = excluded.height_max,
			lod_profile_id = excluded.lod_profile_id,
			notes = excluded.notes,
			status = excluded.status,
			updated_at = excluded.updated_at;
		""".strip_edges(),
		[
			normalized_id,
			normalized_domain,
			normalized_family,
			normalized_name,
			scene_path.strip_edges(),
			pass_role.strip_edges().to_lower(),
			major_group.strip_edges().to_lower(),
			_normalize_json_vector3_text(bbox_size),
			maxf(bbox_longest_axis_m, 0.0),
			size_band.strip_edges().to_lower(),
			manual_size_override.strip_edges().to_lower(),
			placement_mode.strip_edges().to_lower(),
			_normalize_json_array_text(compatible_density_bands),
			_normalize_json_array_text(compatible_state_layers),
			_normalize_json_array_text(associated_semantic_surfaces),
			_normalize_json_array_text(limit_semantic_surfaces),
			_normalize_json_array_text(allowed_semantic_surfaces),
			_normalize_json_array_text(blocked_semantic_surfaces),
			1 if auto_scatter_enabled else 0,
			deterministic_seed,
			density_per_square_meter,
			min_scale,
			max_scale,
			horizontal_jitter_m,
			vertical_jitter_m,
			pitch_jitter_degrees,
			yaw_jitter_degrees,
			roll_jitter_degrees,
			slope_min_degrees,
			slope_max_degrees,
			height_min,
			height_max,
			lod_profile_id.strip_edges(),
			notes,
			status.strip_edges(),
			timestamp,
			timestamp,
		]
	))
	return {
		"ok": success,
		"error": "" if success else String(_database_service.call("get_last_error")),
		"scatter_mesh_profile_id": normalized_id,
	}


func count_scatter_rules(domain: String = "") -> int:
	if _database_service == null:
		return 0
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return 0
	var normalized_domain := domain.strip_edges()
	if normalized_domain.is_empty():
		return int(_database_service.call("count_rows", "scatter_rules"))
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"SELECT COUNT(*) AS row_count FROM scatter_rules WHERE domain = ?;",
		[normalized_domain]
	)
	if rows.is_empty() or not (rows[0] is Dictionary):
		return 0
	return int((rows[0] as Dictionary).get("row_count", 0))


func list_scatter_rules(domain: String = "", limit: int = 128) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var normalized_domain := domain.strip_edges()
	if normalized_domain.is_empty():
		return _database_service.call(
			"fetch_rows",
			"""
			SELECT scatter_rule_id, domain, family_id, display_name, scatter_mode, required_semantic_surfaces_json, slope_min_degrees, slope_max_degrees, min_continuous_area, spacing_radius, density_multiplier, normal_alignment_mode, branch_family_id, branch_when_slope_min_degrees, status, notes
			FROM scatter_rules
			ORDER BY domain ASC, family_id ASC, display_name ASC
			LIMIT %d;
			""" % safe_limit
		)
	return _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT scatter_rule_id, domain, family_id, display_name, scatter_mode, required_semantic_surfaces_json, slope_min_degrees, slope_max_degrees, min_continuous_area, spacing_radius, density_multiplier, normal_alignment_mode, branch_family_id, branch_when_slope_min_degrees, status, notes
		FROM scatter_rules
		WHERE domain = ?
		ORDER BY family_id ASC, display_name ASC
		LIMIT %d;
		""" % safe_limit,
		[normalized_domain]
	)


func list_scatter_lod_profiles(domain: String = "", limit: int = 128) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	var normalized_domain := domain.strip_edges()
	if normalized_domain.is_empty():
		return _database_service.call(
			"fetch_rows",
			"""
			SELECT lod_profile_id, domain, family_key, display_name, near_distance, mid_distance, far_distance, cull_distance, status, notes
			FROM scatter_lod_profiles
			ORDER BY domain ASC, family_key ASC
			LIMIT %d;
			""" % safe_limit
		)
	return _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT lod_profile_id, domain, family_key, display_name, near_distance, mid_distance, far_distance, cull_distance, status, notes
		FROM scatter_lod_profiles
		WHERE domain = ?
		ORDER BY family_key ASC
		LIMIT %d;
		""" % safe_limit,
		[normalized_domain]
	)


func list_vegetation_families(limit: int = 64) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	return _database_service.call(
		"fetch_rows",
		"""
		SELECT
			vegetation_family_id,
			family_key,
			display_name,
			associated_semantic_surfaces_json,
			limit_semantic_surfaces_json,
			auto_scatter_enabled,
			deterministic_seed,
			default_lod_profile_id,
			status,
			notes
		FROM vegetation_families
		ORDER BY family_key ASC
		LIMIT %d;
		""" % safe_limit
	)


func get_vegetation_family(vegetation_family_id: String) -> Dictionary:
	if _database_service == null or vegetation_family_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			vegetation_family_id,
			family_key,
			display_name,
			associated_semantic_surfaces_json,
			limit_semantic_surfaces_json,
			auto_scatter_enabled,
			deterministic_seed,
			default_lod_profile_id,
			status,
			notes
		FROM vegetation_families
		WHERE vegetation_family_id = ?
		LIMIT 1;
		""".strip_edges(),
		[vegetation_family_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_vegetation_family(
	vegetation_family_id: String,
	family_key: String,
	display_name: String,
	associated_semantic_surfaces: Variant,
	limit_semantic_surfaces: Variant,
	auto_scatter_enabled: bool,
	deterministic_seed: int,
	default_lod_profile_id: String,
	notes: String = "",
	status: String = "draft"
) -> Dictionary:
	return _upsert_scatter_family(
		"vegetation_families",
		"vegetation_family_id",
		vegetation_family_id,
		family_key,
		display_name,
		associated_semantic_surfaces,
		limit_semantic_surfaces,
		auto_scatter_enabled,
		deterministic_seed,
		default_lod_profile_id,
		notes,
		status
	)


func list_rock_families(limit: int = 64) -> Array:
	if _database_service == null:
		return []
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return []
	var safe_limit := maxi(limit, 1)
	return _database_service.call(
		"fetch_rows",
		"""
		SELECT
			rock_family_id,
			family_key,
			display_name,
			associated_semantic_surfaces_json,
			limit_semantic_surfaces_json,
			auto_scatter_enabled,
			deterministic_seed,
			default_lod_profile_id,
			status,
			notes
		FROM rock_families
		ORDER BY family_key ASC
		LIMIT %d;
		""" % safe_limit
	)


func get_rock_family(rock_family_id: String) -> Dictionary:
	if _database_service == null or rock_family_id.strip_edges().is_empty():
		return {}
	var report: Dictionary = _database_service.call("ensure_schema")
	if not bool(report.get("ok", false)):
		return {}
	var rows: Array = _database_service.call(
		"fetch_rows_with_bindings",
		"""
		SELECT
			rock_family_id,
			family_key,
			display_name,
			associated_semantic_surfaces_json,
			limit_semantic_surfaces_json,
			auto_scatter_enabled,
			deterministic_seed,
			default_lod_profile_id,
			status,
			notes
		FROM rock_families
		WHERE rock_family_id = ?
		LIMIT 1;
		""".strip_edges(),
		[rock_family_id.strip_edges()]
	)
	if rows.is_empty():
		return {}
	return rows[0]


func upsert_rock_family(
	rock_family_id: String,
	family_key: String,
	display_name: String,
	associated_semantic_surfaces: Variant,
	limit_semantic_surfaces: Variant,
	auto_scatter_enabled: bool,
	deterministic_seed: int,
	default_lod_profile_id: String,
	notes: String = "",
	status: String = "draft"
) -> Dictionary:
	return _upsert_scatter_family(
		"rock_families",
		"rock_family_id",
		rock_family_id,
		family_key,
		display_name,
		associated_semantic_surfaces,
		limit_semantic_surfaces,
		auto_scatter_enabled,
		deterministic_seed,
		default_lod_profile_id,
		notes,
		status
	)


func _upsert_scatter_family(
	table_name: String,
	id_column: String,
	family_id: String,
	family_key: String,
	display_name: String,
	associated_semantic_surfaces: Variant,
	limit_semantic_surfaces: Variant,
	auto_scatter_enabled: bool,
	deterministic_seed: int,
	default_lod_profile_id: String,
	notes: String,
	status: String
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "family_id": ""}
	var schema_report: Dictionary = _database_service.call("ensure_schema")
	if not bool(schema_report.get("ok", false)):
		return {"ok": false, "error": String(schema_report.get("error", "Schema initialization failed.")), "family_id": ""}
	var normalized_id := family_id.strip_edges()
	var normalized_key := family_key.strip_edges()
	var normalized_name := display_name.strip_edges()
	if normalized_id.is_empty() or normalized_key.is_empty() or normalized_name.is_empty():
		return {"ok": false, "error": "Family id, key, and display name are required.", "family_id": normalized_id}
	if not (table_name in ["vegetation_families", "rock_families"]) or not (id_column in ["vegetation_family_id", "rock_family_id"]):
		return {"ok": false, "error": "Unsupported scatter family table.", "family_id": normalized_id}
	var timestamp := str(Time.get_unix_time_from_system())
	var success := bool(_database_service.call(
		"execute_with_bindings",
		"""
		INSERT INTO %s(
			%s,
			family_key,
			display_name,
			associated_semantic_surfaces_json,
			limit_semantic_surfaces_json,
			auto_scatter_enabled,
			deterministic_seed,
			default_lod_profile_id,
			notes,
			status,
			created_at,
			updated_at
		)
		VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(%s) DO UPDATE SET
			family_key = excluded.family_key,
			display_name = excluded.display_name,
			associated_semantic_surfaces_json = excluded.associated_semantic_surfaces_json,
			limit_semantic_surfaces_json = excluded.limit_semantic_surfaces_json,
			auto_scatter_enabled = excluded.auto_scatter_enabled,
			deterministic_seed = excluded.deterministic_seed,
			default_lod_profile_id = excluded.default_lod_profile_id,
			notes = excluded.notes,
			status = excluded.status,
			updated_at = excluded.updated_at;
		""".strip_edges() % [table_name, id_column, id_column],
		[
			normalized_id,
			normalized_key,
			normalized_name,
			_normalize_json_array_text(associated_semantic_surfaces),
			_normalize_json_array_text(limit_semantic_surfaces),
			1 if auto_scatter_enabled else 0,
			deterministic_seed,
			default_lod_profile_id.strip_edges(),
			notes,
			status.strip_edges(),
			timestamp,
			timestamp,
		]
	))
	return {
		"ok": success,
		"error": "" if success else String(_database_service.call("get_last_error")),
		"family_id": normalized_id,
	}


func _normalize_json_array_text(value: Variant) -> String:
	if value is String:
		var text := String(value).strip_edges()
		if text.is_empty():
			return "[]"
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Array:
			return JSON.stringify(parsed)
		var parts := PackedStringArray()
		for raw_part in text.split(","):
			var normalized_part := String(raw_part).strip_edges()
			if not normalized_part.is_empty():
				parts.append(normalized_part)
		return JSON.stringify(parts)
	if value is PackedStringArray:
		return JSON.stringify(value)
	if value is Array:
		return JSON.stringify(value)
	return "[]"


func _normalize_json_object_text(value: Variant) -> String:
	if value is Dictionary:
		return JSON.stringify(value)
	if value is String:
		var text := String(value).strip_edges()
		if text.is_empty():
			return "{}"
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary:
			return JSON.stringify(parsed)
	return "{}"


func _normalize_json_vector3_text(value: Variant) -> String:
	if value is Vector3:
		var vector := value as Vector3
		return JSON.stringify([vector.x, vector.y, vector.z])
	if value is Array:
		var array := value as Array
		if array.size() >= 3:
			return JSON.stringify([
				float(array[0]),
				float(array[1]),
				float(array[2]),
			])
	if value is String:
		var text := String(value).strip_edges()
		if text.is_empty():
			return "[0,0,0]"
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Array and (parsed as Array).size() >= 3:
			var array := parsed as Array
			return JSON.stringify([
				float(array[0]),
				float(array[1]),
				float(array[2]),
			])
	return "[0,0,0]"


func _normalize_dirty_domain_list(value: Variant) -> Array:
	var allowed := {
		"height": true,
		"biome_field": true,
		"topology_field": true,
		"splat": true,
		"grass": true,
		"scatter": true,
	}
	var out: Array = []
	var raw_items: Array = []
	if value is Array:
		raw_items = value as Array
	elif value is PackedStringArray:
		for entry in (value as PackedStringArray):
			raw_items.append(String(entry))
	elif value is String:
		var text := String(value).strip_edges()
		if not text.is_empty():
			var parsed := JSON.parse_string(text)
			if parsed is Array:
				raw_items = parsed as Array
			else:
				for raw_part in text.split(","):
					raw_items.append(String(raw_part))
	for item in raw_items:
		var normalized := String(item).strip_edges().to_lower()
		if allowed.has(normalized) and not out.has(normalized):
			out.append(normalized)
	return out


func _row_dirty_domains(row: Dictionary) -> Array:
	var out: Array = []
	if bool(row.get("height_dirty", false)):
		out.append("height")
	if bool(row.get("biome_field_dirty", false)):
		out.append("biome_field")
	if bool(row.get("topology_field_dirty", false)):
		out.append("topology_field")
	if bool(row.get("splat_dirty", false)):
		out.append("splat")
	if bool(row.get("grass_dirty", false)):
		out.append("grass")
	if bool(row.get("scatter_dirty", false)):
		out.append("scatter")
	return out


func _update_terrain_procgen_region_dirty_domains(
	scene_path: String,
	terrain_path: String,
	region_locations: Array,
	dirty_domains: Variant,
	set_dirty: bool,
	dirty_reason: String = ""
) -> Dictionary:
	if _database_service == null:
		return {"ok": false, "error": "Database service unavailable.", "updated": 0}
	var normalized_scene := scene_path.strip_edges()
	var normalized_terrain := terrain_path.strip_edges()
	if normalized_scene.is_empty() or normalized_terrain.is_empty():
		return {"ok": false, "error": "Scene path and terrain path are required.", "updated": 0}
	var normalized_domains := _normalize_dirty_domain_list(dirty_domains)
	if normalized_domains.is_empty():
		return {"ok": true, "error": "", "updated": 0}
	var sync_report := sync_terrain_procgen_regions(normalized_scene, normalized_terrain, region_locations)
	if not bool(sync_report.get("ok", false)):
		return {"ok": false, "error": String(sync_report.get("error", "Failed to sync region state.")), "updated": 0}
	var requested_keys := {}
	for region_any in region_locations:
		var region := _region_xy_from_variant(region_any)
		if region.is_empty():
			continue
		requested_keys[_region_key(int(region.get("x", 0)), int(region.get("y", 0)))] = true
	var rows := list_terrain_procgen_region_state(normalized_scene, normalized_terrain)
	var updated := 0
	for row_any in rows:
		if not (row_any is Dictionary):
			continue
		var row := row_any as Dictionary
		var key := _region_key(int(row.get("region_x", 0)), int(row.get("region_y", 0)))
		if not requested_keys.has(key):
			continue
		var next_domains := row.get("dirty_domains", []) if row.has("dirty_domains") else _row_dirty_domains(row)
		for domain in normalized_domains:
			if set_dirty:
				if not next_domains.has(domain):
					next_domains.append(domain)
			else:
				next_domains.erase(domain)
		var next_reason := dirty_reason if set_dirty else String(row.get("dirty_reason", ""))
		if not set_dirty and next_domains.is_empty():
			next_reason = ""
		var upsert_report := upsert_terrain_procgen_region_state(
			normalized_scene,
			normalized_terrain,
			int(row.get("region_x", 0)),
			int(row.get("region_y", 0)),
			bool(row.get("is_selected", true)),
			next_domains,
			next_reason
		)
		if not bool(upsert_report.get("ok", false)):
			return {"ok": false, "error": String(upsert_report.get("error", "Failed to update terrain region dirty state.")), "updated": updated}
		updated += 1
	return {"ok": true, "error": "", "updated": updated}


func _region_xy_from_variant(value: Variant) -> Dictionary:
	if value is Vector2i:
		var vector_i := value as Vector2i
		return {"x": vector_i.x, "y": vector_i.y}
	if value is Vector2:
		var vector := value as Vector2
		return {"x": int(round(vector.x)), "y": int(round(vector.y))}
	if value is Dictionary:
		var dict := value as Dictionary
		return {
			"x": int(dict.get("x", dict.get("region_x", 0))),
			"y": int(dict.get("y", dict.get("region_y", 0))),
		}
	if value is Array:
		var array := value as Array
		if array.size() >= 2:
			return {"x": int(array[0]), "y": int(array[1])}
	return {}


func _region_key(region_x: int, region_y: int) -> String:
	return "%d:%d" % [region_x, region_y]
