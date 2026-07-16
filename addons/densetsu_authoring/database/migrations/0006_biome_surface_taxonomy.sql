CREATE TABLE IF NOT EXISTS topology_profiles (
	topology_profile_id TEXT PRIMARY KEY,
	display_name TEXT NOT NULL,
	allows_grass_filler INTEGER NOT NULL DEFAULT 0,
	allows_simple_rocks INTEGER NOT NULL DEFAULT 0,
	allows_trees INTEGER NOT NULL DEFAULT 0,
	allows_cliffs INTEGER NOT NULL DEFAULT 0,
	allows_resources INTEGER NOT NULL DEFAULT 0,
	allows_creatures INTEGER NOT NULL DEFAULT 0,
	nav_priority INTEGER NOT NULL DEFAULT 0,
	notes TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS biome_bases (
	biome_base_id TEXT PRIMARY KEY,
	display_name TEXT NOT NULL,
	dominant_surface_family TEXT NOT NULL DEFAULT '',
	allowed_semantic_slots_json TEXT NOT NULL DEFAULT '[]',
	default_topology_profile_id TEXT NOT NULL DEFAULT '',
	allows_grass_filler INTEGER NOT NULL DEFAULT 0,
	allows_simple_rocks INTEGER NOT NULL DEFAULT 0,
	default_environment_compatibility_json TEXT NOT NULL DEFAULT '[]',
	notes TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'draft',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS composite_biomes (
	composite_biome_id TEXT PRIMARY KEY,
	display_name TEXT NOT NULL,
	blend_policy TEXT NOT NULL DEFAULT 'terrain3d_paint_weights',
	environment_branch_policy TEXT NOT NULL DEFAULT 'none',
	foliage_rule_set_id TEXT NOT NULL DEFAULT '',
	rock_rule_set_id TEXT NOT NULL DEFAULT '',
	cliff_rule_set_id TEXT NOT NULL DEFAULT '',
	notes TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'draft',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS composite_biome_bases (
	composite_biome_id TEXT NOT NULL,
	biome_base_id TEXT NOT NULL,
	role TEXT NOT NULL DEFAULT 'dominant',
	weight REAL NOT NULL DEFAULT 1.0,
	priority INTEGER NOT NULL DEFAULT 0,
	notes TEXT NOT NULL DEFAULT '',
	PRIMARY KEY(composite_biome_id, biome_base_id, role),
	FOREIGN KEY(composite_biome_id) REFERENCES composite_biomes(composite_biome_id) ON DELETE CASCADE,
	FOREIGN KEY(biome_base_id) REFERENCES biome_bases(biome_base_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS terrain_surface_profiles (
	surface_profile_id TEXT PRIMARY KEY,
	semantic_slot_key TEXT NOT NULL UNIQUE,
	display_name TEXT NOT NULL,
	material_profile_id TEXT NOT NULL DEFAULT '',
	surface_category TEXT NOT NULL DEFAULT '',
	default_topology_profile_id TEXT NOT NULL DEFAULT '',
	allows_grass_filler INTEGER NOT NULL DEFAULT 0,
	allows_simple_rocks INTEGER NOT NULL DEFAULT 0,
	is_reserved INTEGER NOT NULL DEFAULT 0,
	is_active INTEGER NOT NULL DEFAULT 1,
	notes TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS terrain_surface_slot_bindings (
	binding_id TEXT PRIMARY KEY,
	scene_path TEXT NOT NULL,
	terrain_path TEXT NOT NULL,
	slot_index INTEGER NOT NULL,
	surface_profile_id TEXT NOT NULL,
	notes TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL,
	UNIQUE(scene_path, terrain_path, slot_index),
	FOREIGN KEY(surface_profile_id) REFERENCES terrain_surface_profiles(surface_profile_id) ON DELETE RESTRICT
);

CREATE TABLE IF NOT EXISTS biome_surface_spawn_rules (
	rule_id TEXT PRIMARY KEY,
	composite_biome_id TEXT NOT NULL DEFAULT '',
	biome_base_id TEXT NOT NULL DEFAULT '',
	terrain_surface_profile_id TEXT NOT NULL,
	output_kind TEXT NOT NULL,
	density_scale REAL NOT NULL DEFAULT 1.0,
	weight_scale REAL NOT NULL DEFAULT 1.0,
	notes TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'draft',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL,
	FOREIGN KEY(terrain_surface_profile_id) REFERENCES terrain_surface_profiles(surface_profile_id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_biome_bases_status ON biome_bases(status);
CREATE INDEX IF NOT EXISTS idx_composite_biomes_status ON composite_biomes(status);
CREATE INDEX IF NOT EXISTS idx_composite_biome_bases_base_id ON composite_biome_bases(biome_base_id);
CREATE INDEX IF NOT EXISTS idx_terrain_surface_profiles_slot_key ON terrain_surface_profiles(semantic_slot_key);
CREATE INDEX IF NOT EXISTS idx_terrain_surface_slot_bindings_scene_path ON terrain_surface_slot_bindings(scene_path);
CREATE INDEX IF NOT EXISTS idx_terrain_surface_slot_bindings_terrain_path ON terrain_surface_slot_bindings(terrain_path);
CREATE INDEX IF NOT EXISTS idx_biome_surface_spawn_rules_composite_id ON biome_surface_spawn_rules(composite_biome_id);
CREATE INDEX IF NOT EXISTS idx_biome_surface_spawn_rules_base_id ON biome_surface_spawn_rules(biome_base_id);
CREATE INDEX IF NOT EXISTS idx_biome_surface_spawn_rules_surface_id ON biome_surface_spawn_rules(terrain_surface_profile_id);

INSERT OR IGNORE INTO topology_profiles(
	topology_profile_id,
	display_name,
	allows_grass_filler,
	allows_simple_rocks,
	allows_trees,
	allows_cliffs,
	allows_resources,
	allows_creatures,
	nav_priority,
	notes,
	created_at,
	updated_at
) VALUES
	('topology_grassland', 'Grassland', 1, 0, 1, 0, 1, 1, 10, 'Seeded default topology for grass-bearing surfaces.', strftime('%s','now'), strftime('%s','now')),
	('topology_sterile_ground', 'Sterile Ground', 0, 0, 0, 0, 0, 1, 5, 'Seeded default topology for non-spawning dirt/path surfaces.', strftime('%s','now'), strftime('%s','now')),
	('topology_rock_outcrop', 'Rock Outcrop', 0, 1, 0, 1, 1, 0, 8, 'Seeded default topology for rock surfaces and future cliff branching.', strftime('%s','now'), strftime('%s','now'));

INSERT OR IGNORE INTO terrain_surface_profiles(
	surface_profile_id,
	semantic_slot_key,
	display_name,
	material_profile_id,
	surface_category,
	default_topology_profile_id,
	allows_grass_filler,
	allows_simple_rocks,
	is_reserved,
	is_active,
	notes,
	created_at,
	updated_at
) VALUES
	('surface_grass', 'grass', 'Grass', '', 'core', 'topology_grassland', 1, 0, 0, 1, 'Core semantic surface slot: grass filler source.', strftime('%s','now'), strftime('%s','now')),
	('surface_dirt', 'dirt', 'Dirt', '', 'core', 'topology_sterile_ground', 0, 0, 0, 1, 'Core semantic surface slot: sterile ground.', strftime('%s','now'), strftime('%s','now')),
	('surface_rock', 'rock', 'Rock', '', 'core', 'topology_rock_outcrop', 0, 1, 0, 1, 'Core semantic surface slot: simple-rock source and future cliff family base.', strftime('%s','now'), strftime('%s','now')),
	('surface_path', 'path', 'Path', '', 'reserve', 'topology_sterile_ground', 0, 0, 1, 0, 'Reserved semantic slot for standardized path surfaces.', strftime('%s','now'), strftime('%s','now')),
	('surface_mud', 'mud', 'Mud', '', 'reserve', 'topology_sterile_ground', 0, 0, 1, 0, 'Reserved semantic slot for standardized mud surfaces.', strftime('%s','now'), strftime('%s','now')),
	('surface_sand', 'sand', 'Sand', '', 'reserve', 'topology_sterile_ground', 0, 0, 1, 0, 'Reserved semantic slot for standardized sand surfaces.', strftime('%s','now'), strftime('%s','now')),
	('surface_snow', 'snow', 'Snow', '', 'reserve', 'topology_sterile_ground', 0, 0, 1, 0, 'Reserved semantic slot for standardized snow surfaces.', strftime('%s','now'), strftime('%s','now')),
	('surface_water_edge', 'water_edge', 'Water Edge', '', 'reserve', 'topology_sterile_ground', 0, 0, 1, 0, 'Reserved semantic slot for shore, bank, and water-edge transitions.', strftime('%s','now'), strftime('%s','now')),
	('surface_special', 'special', 'Special', '', 'reserve', 'topology_sterile_ground', 0, 0, 1, 0, 'Reserved semantic slot for biome-local or map-local special use.', strftime('%s','now'), strftime('%s','now'));
