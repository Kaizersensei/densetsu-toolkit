CREATE TABLE IF NOT EXISTS scatter_rules (
	scatter_rule_id TEXT PRIMARY KEY,
	domain TEXT NOT NULL,
	family_id TEXT NOT NULL,
	display_name TEXT NOT NULL,
	scatter_mode TEXT NOT NULL DEFAULT 'persistent_authoring',
	required_semantic_surfaces_json TEXT NOT NULL DEFAULT '[]',
	slope_min_degrees REAL NOT NULL DEFAULT 0.0,
	slope_max_degrees REAL NOT NULL DEFAULT 90.0,
	min_continuous_area REAL NOT NULL DEFAULT 0.0,
	spacing_radius REAL NOT NULL DEFAULT 0.0,
	density_multiplier REAL NOT NULL DEFAULT 1.0,
	normal_alignment_mode TEXT NOT NULL DEFAULT 'upright',
	branch_family_id TEXT NOT NULL DEFAULT '',
	branch_when_slope_min_degrees REAL NOT NULL DEFAULT 90.0,
	notes TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'draft',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS scatter_generation_batches (
	scatter_batch_id TEXT PRIMARY KEY,
	scene_path TEXT NOT NULL,
	terrain_path TEXT NOT NULL,
	surface_set_id TEXT NOT NULL DEFAULT '',
	rule_id TEXT NOT NULL DEFAULT '',
	family_id TEXT NOT NULL DEFAULT '',
	output_container_path TEXT NOT NULL DEFAULT '',
	seed INTEGER NOT NULL DEFAULT 0,
	generated_count INTEGER NOT NULL DEFAULT 0,
	status TEXT NOT NULL DEFAULT 'draft',
	notes TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_scatter_rules_domain_family ON scatter_rules(domain, family_id);
CREATE INDEX IF NOT EXISTS idx_scatter_rules_mode ON scatter_rules(scatter_mode);
CREATE INDEX IF NOT EXISTS idx_scatter_generation_batches_target ON scatter_generation_batches(scene_path, terrain_path);
CREATE INDEX IF NOT EXISTS idx_scatter_generation_batches_rule ON scatter_generation_batches(rule_id);

INSERT OR IGNORE INTO scatter_rules(
	scatter_rule_id,
	domain,
	family_id,
	display_name,
	scatter_mode,
	required_semantic_surfaces_json,
	slope_min_degrees,
	slope_max_degrees,
	min_continuous_area,
	spacing_radius,
	density_multiplier,
	normal_alignment_mode,
	branch_family_id,
	branch_when_slope_min_degrees,
	notes,
	status,
	created_at,
	updated_at
) VALUES
	('rule_grass_runtime_filler', 'vegetation', 'vegetation_grass', 'Surface Grass Filler', 'transient_runtime_grass', '["grass"]', 0.0, 45.0, 0.0, 0.0, 1.0, 'floor_normal', '', 90.0, 'Grass is handled by the separate surface-driven grass system from compatible SemSurf and terrain properties; individual placements are not persisted and no scatter mesh slot is required.', 'active', strftime('%s','now'), strftime('%s','now')),
	('rule_tree_persistent_space', 'vegetation', 'vegetation_tree', 'Persistent Tree Scatter', 'persistent_authoring', '["grass"]', 0.0, 65.0, 8.0, 5.0, 0.55, 'slope_weighted_upright', '', 90.0, 'Trees are authored as reversible persistent scatter from grass SemSurf, with slope reducing density and alignment shifting toward floor normal on steeper terrain.', 'draft', strftime('%s','now'), strftime('%s','now')),
	('rule_big_rock_to_cliff', 'rocks', 'rocks_big_rock', 'Big Rock Or Cliff Scatter', 'persistent_authoring', '["rock"]', 0.0, 85.0, 12.0, 4.0, 0.45, 'floor_normal', 'rocks_cliff', 55.0, 'Large rock placement requires broad rock SemSurf; steep slopes may branch into cliff placement.', 'draft', strftime('%s','now'), strftime('%s','now'));
