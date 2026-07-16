ALTER TABLE biome_surface_family_mappings ADD COLUMN mapping_role TEXT NOT NULL DEFAULT 'floor';
ALTER TABLE biome_surface_family_mappings ADD COLUMN state_layer TEXT NOT NULL DEFAULT 'base';

UPDATE biome_surface_family_mappings
SET
	mapping_role = COALESCE(
		(
			SELECT family_role
			FROM terrain3d_surface_families
			WHERE terrain3d_surface_family_id = biome_surface_family_mappings.terrain3d_surface_family_id
			LIMIT 1
		),
		mapping_role
	),
	state_layer = COALESCE(
		(
			SELECT state_layer
			FROM terrain3d_surface_families
			WHERE terrain3d_surface_family_id = biome_surface_family_mappings.terrain3d_surface_family_id
			LIMIT 1
		),
		state_layer
	),
	updated_at = strftime('%s','now')
WHERE mapping_role = 'floor' AND state_layer = 'base';

DROP TABLE IF EXISTS biome_surface_family_mappings__stage;

CREATE TABLE biome_surface_family_mappings__stage (
	biome_surface_family_mapping_id TEXT PRIMARY KEY,
	biome_base_id TEXT DEFAULT NULL,
	composite_biome_id TEXT DEFAULT NULL,
	semantic_slot_key TEXT NOT NULL DEFAULT '',
	terrain3d_surface_family_id TEXT NOT NULL DEFAULT '',
	mapping_role TEXT NOT NULL DEFAULT 'floor',
	state_layer TEXT NOT NULL DEFAULT 'base',
	weight REAL NOT NULL DEFAULT 1.0,
	status TEXT NOT NULL DEFAULT 'draft',
	notes TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL,
	FOREIGN KEY(biome_base_id) REFERENCES biome_bases(biome_base_id) ON DELETE CASCADE,
	FOREIGN KEY(composite_biome_id) REFERENCES composite_biomes(composite_biome_id) ON DELETE CASCADE,
	FOREIGN KEY(terrain3d_surface_family_id) REFERENCES terrain3d_surface_families(terrain3d_surface_family_id) ON DELETE CASCADE
);

INSERT INTO biome_surface_family_mappings__stage(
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
SELECT
	biome_surface_family_mapping_id,
	NULLIF(TRIM(biome_base_id), ''),
	NULLIF(TRIM(composite_biome_id), ''),
	semantic_slot_key,
	terrain3d_surface_family_id,
	COALESCE(mapping_role, 'floor'),
	COALESCE(state_layer, 'base'),
	weight,
	status,
	notes,
	created_at,
	updated_at
FROM biome_surface_family_mappings;

DROP TABLE biome_surface_family_mappings;
ALTER TABLE biome_surface_family_mappings__stage RENAME TO biome_surface_family_mappings;

CREATE INDEX IF NOT EXISTS idx_biome_surface_family_mappings_base
	ON biome_surface_family_mappings(biome_base_id);
CREATE INDEX IF NOT EXISTS idx_biome_surface_family_mappings_composite
	ON biome_surface_family_mappings(composite_biome_id);
CREATE INDEX IF NOT EXISTS idx_biome_surface_family_mappings_semantic
	ON biome_surface_family_mappings(semantic_slot_key);

INSERT OR IGNORE INTO biome_surface_family_mappings(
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
) VALUES
	('mapping_base_default_grass_floor', 'biome_base_default_grass', NULL, 'grass', 'surface_family_grass_base', 'floor', 'base', 1.0, 'active', 'Default coarse floor mapping for the grass biome base.', strftime('%s','now'), strftime('%s','now')),
	('mapping_base_default_dirt_floor', 'biome_base_default_dirt', NULL, 'dirt', 'surface_family_dirt_base', 'floor', 'base', 1.0, 'active', 'Default coarse floor mapping for the dirt biome base.', strftime('%s','now'), strftime('%s','now')),
	('mapping_base_default_rock_legacy', 'biome_base_default_rock', NULL, 'rock', 'surface_family_rock_base', 'legacy', 'rock', 1.0, 'active', 'Legacy detail mapping for the default rock biome base. Keep for rock/cliff intent while coarse floors stay grass/dirt/sand.', strftime('%s','now'), strftime('%s','now')),
	('mapping_composite_default_grass_floor', NULL, 'composite_default_biome', 'grass', 'surface_family_grass_base', 'floor', 'base', 1.0, 'active', 'Default composite-biome coarse grass floor mapping.', strftime('%s','now'), strftime('%s','now')),
	('mapping_composite_default_dirt_floor', NULL, 'composite_default_biome', 'dirt', 'surface_family_dirt_base', 'floor', 'base', 0.65, 'active', 'Default composite-biome coarse dirt floor mapping.', strftime('%s','now'), strftime('%s','now')),
	('mapping_composite_default_rock_legacy', NULL, 'composite_default_biome', 'rock', 'surface_family_rock_base', 'legacy', 'rock', 0.75, 'active', 'Legacy default composite-biome rock mapping kept for downstream detail masks and optional rock-material ownership.', strftime('%s','now'), strftime('%s','now')),
	('mapping_composite_default_sand_floor', NULL, 'composite_default_biome', 'sand', 'surface_family_sand_base', 'floor', 'base', 0.35, 'draft', 'Draft coarse sand floor mapping for warm/dry terrain once the broader biome catalog is expanded.', strftime('%s','now'), strftime('%s','now'));
