ALTER TABLE composite_biomes ADD COLUMN default_surface_set_id TEXT NOT NULL DEFAULT '';

ALTER TABLE scatter_mesh_profiles ADD COLUMN allowed_semantic_surfaces_json TEXT NOT NULL DEFAULT '[]';
ALTER TABLE scatter_mesh_profiles ADD COLUMN blocked_semantic_surfaces_json TEXT NOT NULL DEFAULT '[]';

INSERT OR IGNORE INTO biome_bases(
	biome_base_id,
	display_name,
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
) VALUES
	('biome_base_default_grass', 'Default Grass Base', 'grass', '["grass"]', 'topology_grassland', 1, 0, '["temperate"]', 'Default base used by the initial Terrain3D biome surface set. Grass SemSurf is the source for transient runtime grass and plant scatter.', 'active', strftime('%s','now'), strftime('%s','now')),
	('biome_base_default_dirt', 'Default Dirt Base', 'dirt', '["dirt"]', 'topology_sterile_ground', 0, 0, '["temperate"]', 'Default sterile terrain base. Dirt participates in environment effects but spawns nothing on its own.', 'active', strftime('%s','now'), strftime('%s','now')),
	('biome_base_default_rock', 'Default Rock Base', 'rock', '["rock"]', 'topology_rock_outcrop', 0, 1, '["temperate"]', 'Default rock base. Rock SemSurf is the source for simple rocks and cliff branching.', 'active', strftime('%s','now'), strftime('%s','now'));

INSERT OR IGNORE INTO composite_biomes(
	composite_biome_id,
	display_name,
	blend_policy,
	environment_branch_policy,
	foliage_rule_set_id,
	rock_rule_set_id,
	cliff_rule_set_id,
	notes,
	status,
	created_at,
	updated_at
) VALUES(
	'composite_default_biome',
	'Default Terrain Biome',
	'terrain3d_paint_weights',
	'biome_defaults_with_volume_overrides',
	'rule_grass_runtime_filler',
	'rule_big_rock_to_cliff',
	'rule_big_rock_to_cliff',
	'Default composite biome seeded from the captured Terrain3D SemSurf surface set. Terrain paint weights remain the low-level distribution source.',
	'active',
	strftime('%s','now'),
	strftime('%s','now')
);

UPDATE composite_biomes
SET
	default_surface_set_id = COALESCE(
		(SELECT terrain3d_biome_profile_id FROM terrain3d_biome_profiles WHERE is_default = 1 ORDER BY updated_at DESC LIMIT 1),
		'terrain3d_default'
	),
	updated_at = strftime('%s','now')
WHERE composite_biome_id = 'composite_default_biome';

INSERT OR IGNORE INTO composite_biome_bases(
	composite_biome_id,
	biome_base_id,
	role,
	weight,
	priority,
	notes
) VALUES
	('composite_default_biome', 'biome_base_default_grass', 'dominant', 1.0, 0, 'Grass SemSurf base: transient grass and plant substrate.'),
	('composite_default_biome', 'biome_base_default_dirt', 'secondary', 0.65, 10, 'Dirt SemSurf base: sterile blending and environmental response.'),
	('composite_default_biome', 'biome_base_default_rock', 'secondary', 0.75, 20, 'Rock SemSurf base: rocks and cliff branching.');

INSERT OR IGNORE INTO scatter_mesh_profiles(
	scatter_mesh_profile_id,
	domain,
	family_id,
	display_name,
	scene_path,
	associated_semantic_surfaces_json,
	limit_semantic_surfaces_json,
	allowed_semantic_surfaces_json,
	blocked_semantic_surfaces_json,
	auto_scatter_enabled,
	deterministic_seed,
	density_per_square_meter,
	min_scale,
	max_scale,
	slope_min_degrees,
	slope_max_degrees,
	height_min,
	height_max,
	lod_profile_id,
	notes,
	status,
	created_at,
	updated_at
) VALUES
	('scatter_mesh_bush_01', 'vegetation', 'vegetation_bush', 'Bush Scatter Slot 01', '', '["grass"]', '["grass"]', '["grass"]', '["dirt","rock"]', 1, 31002, 0.08, 0.8, 1.25, 0.0, 40.0, -100000.0, 100000.0, 'lod_vegetation_bush', 'Populate with a composite bush scene. Persistent authoring output.', 'draft', strftime('%s','now'), strftime('%s','now')),
	('scatter_mesh_tree_01', 'vegetation', 'vegetation_tree', 'Tree Scatter Slot 01', '', '["grass"]', '["grass"]', '["grass"]', '["dirt","rock"]', 1, 31003, 0.025, 0.9, 1.35, 0.0, 65.0, -100000.0, 100000.0, 'lod_vegetation_tree', 'Populate with a composite tree scene. Low/medium slopes prefer upright placement; steep slopes can bias toward floor normal.', 'draft', strftime('%s','now'), strftime('%s','now')),
	('scatter_mesh_stones_01', 'rocks', 'rocks_stones', 'Stone Scatter Slot 01', '', '["rock"]', '["rock"]', '["rock"]', '["grass","dirt"]', 1, 41001, 0.16, 0.65, 1.15, 0.0, 55.0, -100000.0, 100000.0, 'lod_rocks_stones', 'Populate with a composite stones scene. Persistent authoring output.', 'draft', strftime('%s','now'), strftime('%s','now')),
	('scatter_mesh_small_rock_01', 'rocks', 'rocks_small_rock', 'Small Rock Scatter Slot 01', '', '["rock"]', '["rock"]', '["rock"]', '["grass","dirt"]', 1, 41002, 0.08, 0.75, 1.2, 0.0, 60.0, -100000.0, 100000.0, 'lod_rocks_small_rock', 'Populate with a composite small rock scene. Persistent authoring output.', 'draft', strftime('%s','now'), strftime('%s','now')),
	('scatter_mesh_medium_rock_01', 'rocks', 'rocks_medium_rock', 'Medium Rock Scatter Slot 01', '', '["rock"]', '["rock"]', '["rock"]', '["grass","dirt"]', 1, 41003, 0.035, 0.85, 1.35, 0.0, 70.0, -100000.0, 100000.0, 'lod_rocks_medium_rock', 'Populate with a composite medium rock scene. Persistent authoring output.', 'draft', strftime('%s','now'), strftime('%s','now')),
	('scatter_mesh_big_rock_01', 'rocks', 'rocks_big_rock', 'Big Rock Scatter Slot 01', '', '["rock"]', '["rock"]', '["rock"]', '["grass","dirt"]', 1, 41004, 0.012, 0.9, 1.5, 0.0, 85.0, -100000.0, 100000.0, 'lod_rocks_big_rock', 'Populate with a composite big rock scene. Requires broad rock SemSurf and may branch to cliff behavior on steep slopes.', 'draft', strftime('%s','now'), strftime('%s','now')),
	('scatter_mesh_cliff_01', 'rocks', 'rocks_cliff', 'Cliff Scatter Slot 01', '', '["rock"]', '["rock"]', '["rock"]', '["grass","dirt"]', 1, 41005, 0.006, 0.9, 1.4, 45.0, 90.0, -100000.0, 100000.0, 'lod_rocks_cliff', 'Populate with a composite cliff scene. Intended for steep rock SemSurf areas and future Autocliff integration.', 'draft', strftime('%s','now'), strftime('%s','now'));
