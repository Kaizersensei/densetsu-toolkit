CREATE TABLE IF NOT EXISTS scatter_lod_profiles (
	lod_profile_id TEXT PRIMARY KEY,
	domain TEXT NOT NULL,
	family_key TEXT NOT NULL DEFAULT '',
	display_name TEXT NOT NULL,
	near_distance REAL NOT NULL DEFAULT 30.0,
	mid_distance REAL NOT NULL DEFAULT 80.0,
	far_distance REAL NOT NULL DEFAULT 160.0,
	cull_distance REAL NOT NULL DEFAULT 220.0,
	notes TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'draft',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS vegetation_families (
	vegetation_family_id TEXT PRIMARY KEY,
	family_key TEXT NOT NULL UNIQUE,
	display_name TEXT NOT NULL,
	associated_semantic_surfaces_json TEXT NOT NULL DEFAULT '[]',
	limit_semantic_surfaces_json TEXT NOT NULL DEFAULT '[]',
	auto_scatter_enabled INTEGER NOT NULL DEFAULT 1,
	deterministic_seed INTEGER NOT NULL DEFAULT 0,
	default_lod_profile_id TEXT NOT NULL DEFAULT '',
	notes TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'draft',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS rock_families (
	rock_family_id TEXT PRIMARY KEY,
	family_key TEXT NOT NULL UNIQUE,
	display_name TEXT NOT NULL,
	associated_semantic_surfaces_json TEXT NOT NULL DEFAULT '[]',
	limit_semantic_surfaces_json TEXT NOT NULL DEFAULT '[]',
	auto_scatter_enabled INTEGER NOT NULL DEFAULT 1,
	deterministic_seed INTEGER NOT NULL DEFAULT 0,
	default_lod_profile_id TEXT NOT NULL DEFAULT '',
	notes TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'draft',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS scatter_mesh_profiles (
	scatter_mesh_profile_id TEXT PRIMARY KEY,
	domain TEXT NOT NULL,
	family_id TEXT NOT NULL,
	display_name TEXT NOT NULL,
	scene_path TEXT NOT NULL DEFAULT '',
	associated_semantic_surfaces_json TEXT NOT NULL DEFAULT '[]',
	limit_semantic_surfaces_json TEXT NOT NULL DEFAULT '[]',
	auto_scatter_enabled INTEGER NOT NULL DEFAULT 1,
	deterministic_seed INTEGER NOT NULL DEFAULT 0,
	density_per_square_meter REAL NOT NULL DEFAULT 0.0,
	min_scale REAL NOT NULL DEFAULT 1.0,
	max_scale REAL NOT NULL DEFAULT 1.0,
	slope_min_degrees REAL NOT NULL DEFAULT 0.0,
	slope_max_degrees REAL NOT NULL DEFAULT 90.0,
	height_min REAL NOT NULL DEFAULT -100000.0,
	height_max REAL NOT NULL DEFAULT 100000.0,
	lod_profile_id TEXT NOT NULL DEFAULT '',
	notes TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'draft',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_scatter_lod_profiles_domain ON scatter_lod_profiles(domain);
CREATE INDEX IF NOT EXISTS idx_vegetation_families_key ON vegetation_families(family_key);
CREATE INDEX IF NOT EXISTS idx_rock_families_key ON rock_families(family_key);
CREATE INDEX IF NOT EXISTS idx_scatter_mesh_profiles_domain ON scatter_mesh_profiles(domain);
CREATE INDEX IF NOT EXISTS idx_scatter_mesh_profiles_family ON scatter_mesh_profiles(domain, family_id);

INSERT OR IGNORE INTO scatter_lod_profiles(
	lod_profile_id,
	domain,
	family_key,
	display_name,
	near_distance,
	mid_distance,
	far_distance,
	cull_distance,
	notes,
	status,
	created_at,
	updated_at
) VALUES
	('lod_vegetation_grass', 'vegetation', 'grass', 'Grass System LOD', 18.0, 45.0, 90.0, 120.0, 'Seeded global LOD profile for the separate surface-driven grass renderer; grass is not a Surface Scatter mesh slot.', 'active', strftime('%s','now'), strftime('%s','now')),
	('lod_vegetation_bush', 'vegetation', 'bush', 'Bush Scatter LOD', 35.0, 90.0, 160.0, 220.0, 'Seeded global LOD profile for bush scatter meshes.', 'active', strftime('%s','now'), strftime('%s','now')),
	('lod_vegetation_tree', 'vegetation', 'tree', 'Tree Scatter LOD', 60.0, 150.0, 280.0, 420.0, 'Seeded global LOD profile for tree scatter meshes.', 'active', strftime('%s','now'), strftime('%s','now')),
	('lod_vegetation_other', 'vegetation', 'other', 'Other Vegetation Scatter LOD', 35.0, 90.0, 160.0, 220.0, 'Seeded global LOD profile for miscellaneous vegetation scatter meshes.', 'active', strftime('%s','now'), strftime('%s','now')),
	('lod_rocks_stones', 'rocks', 'stones', 'Stones Scatter LOD', 22.0, 55.0, 110.0, 150.0, 'Seeded global LOD profile for small stone scatter meshes.', 'active', strftime('%s','now'), strftime('%s','now')),
	('lod_rocks_small_rock', 'rocks', 'small_rock', 'Small Rock Scatter LOD', 30.0, 75.0, 150.0, 210.0, 'Seeded global LOD profile for small rock scatter meshes.', 'active', strftime('%s','now'), strftime('%s','now')),
	('lod_rocks_medium_rock', 'rocks', 'medium_rock', 'Medium Rock Scatter LOD', 45.0, 120.0, 220.0, 320.0, 'Seeded global LOD profile for medium rock scatter meshes.', 'active', strftime('%s','now'), strftime('%s','now')),
	('lod_rocks_big_rock', 'rocks', 'big_rock', 'Big Rock Scatter LOD', 70.0, 170.0, 320.0, 480.0, 'Seeded global LOD profile for large rock scatter meshes.', 'active', strftime('%s','now'), strftime('%s','now')),
	('lod_rocks_cliff', 'rocks', 'cliff', 'Cliff Scatter LOD', 100.0, 240.0, 460.0, 700.0, 'Seeded global LOD profile for cliff scatter meshes.', 'active', strftime('%s','now'), strftime('%s','now'));

INSERT OR IGNORE INTO vegetation_families(
	vegetation_family_id,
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
) VALUES
	('vegetation_grass', 'grass', 'Grass', '["grass"]', '["grass"]', 1, 11001, 'lod_vegetation_grass', 'SemSurf-associated base family for deterministic grass terrain dressing.', 'active', strftime('%s','now'), strftime('%s','now')),
	('vegetation_bush', 'bush', 'Bush', '["grass"]', '["grass"]', 1, 11002, 'lod_vegetation_bush', 'SemSurf-associated base family for bushes; composite scenes preferred for collision/detail extras.', 'active', strftime('%s','now'), strftime('%s','now')),
	('vegetation_tree', 'tree', 'Tree', '["grass"]', '["grass"]', 1, 11003, 'lod_vegetation_tree', 'SemSurf-associated base family for trees; composite scenes preferred.', 'active', strftime('%s','now'), strftime('%s','now')),
	('vegetation_other', 'other', 'Other', '[]', '[]', 0, 11004, 'lod_vegetation_other', 'Reserved vegetation family for authored special cases.', 'draft', strftime('%s','now'), strftime('%s','now'));

INSERT OR IGNORE INTO rock_families(
	rock_family_id,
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
) VALUES
	('rocks_stones', 'stones', 'Stones', '["rock"]', '["rock"]', 1, 21001, 'lod_rocks_stones', 'SemSurf-associated base family for deterministic small stone dressing.', 'active', strftime('%s','now'), strftime('%s','now')),
	('rocks_small_rock', 'small_rock', 'Small Rock', '["rock"]', '["rock"]', 1, 21002, 'lod_rocks_small_rock', 'SemSurf-associated small rock family.', 'active', strftime('%s','now'), strftime('%s','now')),
	('rocks_medium_rock', 'medium_rock', 'Medium Rock', '["rock"]', '["rock"]', 1, 21003, 'lod_rocks_medium_rock', 'SemSurf-associated medium rock family.', 'active', strftime('%s','now'), strftime('%s','now')),
	('rocks_big_rock', 'big_rock', 'Big Rock', '["rock"]', '["rock"]', 1, 21004, 'lod_rocks_big_rock', 'SemSurf-associated large rock family.', 'active', strftime('%s','now'), strftime('%s','now')),
	('rocks_cliff', 'cliff', 'Cliff', '["rock"]', '["rock"]', 0, 21005, 'lod_rocks_cliff', 'Reserved cliff family; usually topology-assisted rather than pure scatter.', 'draft', strftime('%s','now'), strftime('%s','now'));
