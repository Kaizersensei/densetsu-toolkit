ALTER TABLE terrain_surface_profiles ADD COLUMN terrain3d_surface_family_id TEXT NOT NULL DEFAULT '';

CREATE TABLE IF NOT EXISTS terrain3d_surface_families (
	terrain3d_surface_family_id TEXT PRIMARY KEY,
	display_name TEXT NOT NULL,
	semantic_slot_key TEXT NOT NULL DEFAULT '',
	temperature_band TEXT NOT NULL DEFAULT '',
	logical_family TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'draft',
	notes TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS terrain3d_surface_variants (
	terrain3d_surface_variant_id TEXT PRIMARY KEY,
	terrain3d_surface_family_id TEXT NOT NULL,
	display_name TEXT NOT NULL,
	terrain3d_material_profile_id TEXT NOT NULL DEFAULT '',
	is_default INTEGER NOT NULL DEFAULT 0,
	variant_tags_json TEXT NOT NULL DEFAULT '[]',
	status TEXT NOT NULL DEFAULT 'draft',
	notes TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL,
	FOREIGN KEY(terrain3d_surface_family_id) REFERENCES terrain3d_surface_families(terrain3d_surface_family_id) ON DELETE CASCADE,
	FOREIGN KEY(terrain3d_material_profile_id) REFERENCES terrain3d_material_profiles(terrain3d_material_profile_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS biome_surface_family_mappings (
	biome_surface_family_mapping_id TEXT PRIMARY KEY,
	biome_base_id TEXT NOT NULL DEFAULT '',
	composite_biome_id TEXT NOT NULL DEFAULT '',
	semantic_slot_key TEXT NOT NULL DEFAULT '',
	terrain3d_surface_family_id TEXT NOT NULL DEFAULT '',
	weight REAL NOT NULL DEFAULT 1.0,
	status TEXT NOT NULL DEFAULT 'draft',
	notes TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL,
	FOREIGN KEY(biome_base_id) REFERENCES biome_bases(biome_base_id) ON DELETE CASCADE,
	FOREIGN KEY(composite_biome_id) REFERENCES composite_biomes(composite_biome_id) ON DELETE CASCADE,
	FOREIGN KEY(terrain3d_surface_family_id) REFERENCES terrain3d_surface_families(terrain3d_surface_family_id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_terrain3d_surface_families_semantic ON terrain3d_surface_families(semantic_slot_key);
CREATE INDEX IF NOT EXISTS idx_terrain3d_surface_variants_family ON terrain3d_surface_variants(terrain3d_surface_family_id);
CREATE INDEX IF NOT EXISTS idx_terrain3d_surface_variants_material ON terrain3d_surface_variants(terrain3d_material_profile_id);
CREATE INDEX IF NOT EXISTS idx_biome_surface_family_mappings_base ON biome_surface_family_mappings(biome_base_id);
CREATE INDEX IF NOT EXISTS idx_biome_surface_family_mappings_composite ON biome_surface_family_mappings(composite_biome_id);
CREATE INDEX IF NOT EXISTS idx_biome_surface_family_mappings_semantic ON biome_surface_family_mappings(semantic_slot_key);

INSERT OR IGNORE INTO terrain3d_surface_families(
	terrain3d_surface_family_id,
	display_name,
	semantic_slot_key,
	temperature_band,
	logical_family,
	status,
	notes,
	created_at,
	updated_at
) VALUES
	('surface_family_grass_base', 'Grass Base', 'grass', 'temperate', 'grass', 'active', 'Default surface-family scaffold for SemSurf grass.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_dirt_base', 'Dirt Base', 'dirt', '', 'dirt', 'active', 'Default surface-family scaffold for SemSurf dirt.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_rock_base', 'Rock Base', 'rock', '', 'rock', 'active', 'Default surface-family scaffold for SemSurf rock.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_sand_base', 'Sand Base', 'sand', 'warm', 'sand', 'active', 'Default surface-family scaffold for SemSurf sand.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_snow_base', 'Snow Base', 'snow', 'cold', 'snow', 'active', 'Default surface-family scaffold for SemSurf snow.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_water_edge_base', 'Water Edge Base', 'water_edge', '', 'shore', 'active', 'Default surface-family scaffold for SemSurf water edge.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_path_base', 'Path Base', 'path', '', 'path', 'draft', 'Reserved Terrain3D surface-family scaffold for SemSurf path.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_mud_base', 'Mud Base', 'mud', '', 'mud', 'draft', 'Reserved Terrain3D surface-family scaffold for SemSurf mud.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_special_base', 'Special Base', 'special', '', 'special', 'draft', 'Reserved Terrain3D surface-family scaffold for SemSurf special.', strftime('%s','now'), strftime('%s','now'));

UPDATE terrain_surface_profiles
SET terrain3d_surface_family_id = CASE semantic_slot_key
	WHEN 'grass' THEN 'surface_family_grass_base'
	WHEN 'dirt' THEN 'surface_family_dirt_base'
	WHEN 'rock' THEN 'surface_family_rock_base'
	WHEN 'sand' THEN 'surface_family_sand_base'
	WHEN 'snow' THEN 'surface_family_snow_base'
	WHEN 'water_edge' THEN 'surface_family_water_edge_base'
	WHEN 'path' THEN 'surface_family_path_base'
	WHEN 'mud' THEN 'surface_family_mud_base'
	WHEN 'special' THEN 'surface_family_special_base'
	ELSE terrain3d_surface_family_id
END
WHERE terrain3d_surface_family_id = '';
