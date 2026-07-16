DELETE FROM scatter_mesh_profiles
WHERE scatter_mesh_profile_id = 'scatter_mesh_grass_runtime_01';

UPDATE scatter_lod_profiles
SET
	display_name = 'Grass System LOD',
	notes = 'Grass LOD is retained for the separate surface-driven grass renderer; grass is not a Surface Scatter mesh slot.',
	updated_at = strftime('%s','now')
WHERE lod_profile_id = 'lod_vegetation_grass';

UPDATE scatter_rules
SET
	display_name = 'Surface Grass Filler',
	notes = 'Grass is handled by the separate surface-driven grass system from compatible SemSurf and terrain properties; individual placements are not persisted and no scatter mesh slot is required.',
	updated_at = strftime('%s','now')
WHERE scatter_rule_id = 'rule_grass_runtime_filler';
