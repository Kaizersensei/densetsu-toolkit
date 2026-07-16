ALTER TABLE terrain_procgen_targets ADD COLUMN weight_blur_radius INTEGER NOT NULL DEFAULT 2;
ALTER TABLE terrain_procgen_targets ADD COLUMN weight_relax_strength REAL NOT NULL DEFAULT 0.0;
ALTER TABLE terrain_procgen_targets ADD COLUMN active_biome_generation_preset_id TEXT NOT NULL DEFAULT '';

CREATE TABLE IF NOT EXISTS biome_generation_presets (
	preset_id TEXT PRIMARY KEY,
	display_name TEXT NOT NULL,
	status TEXT NOT NULL DEFAULT 'draft',
	is_default INTEGER NOT NULL DEFAULT 0,
	preset_scope TEXT NOT NULL DEFAULT 'full_world',
	biome_field_formula_json TEXT NOT NULL DEFAULT '{}',
	topology_field_formula_json TEXT NOT NULL DEFAULT '{}',
	allowed_biome_ids_json TEXT NOT NULL DEFAULT '[]',
	material_surface_family_hints_json TEXT NOT NULL DEFAULT '{}',
	notes TEXT NOT NULL DEFAULT '',
	source_doc_refs_json TEXT NOT NULL DEFAULT '[]',
	created_at INTEGER NOT NULL DEFAULT 0,
	updated_at INTEGER NOT NULL DEFAULT 0
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_biome_generation_presets_default ON biome_generation_presets(is_default) WHERE is_default = 1;
CREATE INDEX IF NOT EXISTS idx_biome_generation_presets_scope ON biome_generation_presets(preset_scope);
CREATE INDEX IF NOT EXISTS idx_biome_generation_presets_status ON biome_generation_presets(status);

ALTER TABLE biomes ADD COLUMN temperature_band TEXT NOT NULL DEFAULT '';
ALTER TABLE biomes ADD COLUMN logical_family TEXT NOT NULL DEFAULT '';
ALTER TABLE biomes ADD COLUMN logical_order INTEGER NOT NULL DEFAULT 0;
ALTER TABLE biomes ADD COLUMN surface_family TEXT NOT NULL DEFAULT '';
ALTER TABLE biomes ADD COLUMN source_doc_refs_json TEXT NOT NULL DEFAULT '[]';

INSERT OR IGNORE INTO biome_generation_presets(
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
) VALUES (
	'preset_full_world',
	'Full World',
	'active',
	1,
	'full_world',
	'{"seed":21005,"macro_scale":0.0025,"temperature_bias":0.0,"humidity_bias":0.0,"equator_heat":0.35,"pole_coldness":0.35,"north_south_skew":0.0,"snow_line":96.0,"shore_line":4.0,"burned_threshold":1.1}',
	'{"seed":21005,"macro_scale":0.0045,"cliff_slope_min":52.0,"rock_cluster_threshold":0.62,"plant_cluster_threshold":0.58,"clearing_threshold":-0.35}',
	'["grassland","sparse_forest","dense_forest","jungle","tundra","snowfield","desert","burned"]',
	'{"grassland":"grass","sparse_forest":"grass","dense_forest":"grass","jungle":"grass","tundra":"snow","snowfield":"snow","desert":"sand","burned":"dirt"}',
	'Current bridge baseline preset. Final taxonomy-backed preset seeding stays blocked until the local wiki content is available.',
	'[]',
	strftime('%s','now'),
	strftime('%s','now')
);
