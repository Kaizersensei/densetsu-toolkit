CREATE TABLE IF NOT EXISTS terrain_procgen_targets (
	scene_path TEXT NOT NULL,
	terrain_path TEXT NOT NULL,
	active_composite_biome_id TEXT NOT NULL DEFAULT '',
	scope_mode TEXT NOT NULL DEFAULT 'selected_regions',
	biome_field_mode TEXT NOT NULL DEFAULT 'formula',
	biome_field_source_path TEXT NOT NULL DEFAULT '',
	biome_field_baked_path TEXT NOT NULL DEFAULT '',
	biome_field_formula_json TEXT NOT NULL DEFAULT '{}',
	topology_field_mode TEXT NOT NULL DEFAULT 'formula',
	topology_field_source_path TEXT NOT NULL DEFAULT '',
	topology_field_baked_path TEXT NOT NULL DEFAULT '',
	topology_field_formula_json TEXT NOT NULL DEFAULT '{}',
	density_mask_path TEXT NOT NULL DEFAULT '',
	notes TEXT NOT NULL DEFAULT '',
	created_at INTEGER NOT NULL DEFAULT 0,
	updated_at INTEGER NOT NULL DEFAULT 0,
	PRIMARY KEY(scene_path, terrain_path)
);

CREATE TABLE IF NOT EXISTS terrain_procgen_region_state (
	scene_path TEXT NOT NULL,
	terrain_path TEXT NOT NULL,
	region_x INTEGER NOT NULL,
	region_y INTEGER NOT NULL,
	is_selected INTEGER NOT NULL DEFAULT 1,
	biome_field_dirty INTEGER NOT NULL DEFAULT 1,
	topology_field_dirty INTEGER NOT NULL DEFAULT 1,
	splat_dirty INTEGER NOT NULL DEFAULT 1,
	grass_dirty INTEGER NOT NULL DEFAULT 1,
	scatter_dirty INTEGER NOT NULL DEFAULT 1,
	dirty_reason TEXT NOT NULL DEFAULT '',
	updated_at INTEGER NOT NULL DEFAULT 0,
	PRIMARY KEY(scene_path, terrain_path, region_x, region_y)
);

CREATE TABLE IF NOT EXISTS terrain_procgen_override_volumes (
	override_volume_id TEXT PRIMARY KEY,
	scene_path TEXT NOT NULL,
	terrain_path TEXT NOT NULL DEFAULT '',
	display_name TEXT NOT NULL DEFAULT '',
	environment_scalars_json TEXT NOT NULL DEFAULT '{}',
	shape_type TEXT NOT NULL DEFAULT 'box',
	center_json TEXT NOT NULL DEFAULT '[0,0,0]',
	size_json TEXT NOT NULL DEFAULT '[1,1,1]',
	enabled INTEGER NOT NULL DEFAULT 1,
	notes TEXT NOT NULL DEFAULT '',
	created_at INTEGER NOT NULL DEFAULT 0,
	updated_at INTEGER NOT NULL DEFAULT 0
);

ALTER TABLE composite_biomes ADD COLUMN environment_scalars_json TEXT NOT NULL DEFAULT '{}';
