ALTER TABLE scatter_mesh_profiles ADD COLUMN pass_role TEXT NOT NULL DEFAULT '';
ALTER TABLE scatter_mesh_profiles ADD COLUMN major_group TEXT NOT NULL DEFAULT '';
ALTER TABLE scatter_mesh_profiles ADD COLUMN bbox_size_json TEXT NOT NULL DEFAULT '[0,0,0]';
ALTER TABLE scatter_mesh_profiles ADD COLUMN bbox_longest_axis_m REAL NOT NULL DEFAULT 0.0;
ALTER TABLE scatter_mesh_profiles ADD COLUMN size_band TEXT NOT NULL DEFAULT '';
ALTER TABLE scatter_mesh_profiles ADD COLUMN manual_size_override TEXT NOT NULL DEFAULT '';
ALTER TABLE scatter_mesh_profiles ADD COLUMN placement_mode TEXT NOT NULL DEFAULT '';
ALTER TABLE scatter_mesh_profiles ADD COLUMN compatible_density_bands_json TEXT NOT NULL DEFAULT '[]';
ALTER TABLE scatter_mesh_profiles ADD COLUMN compatible_state_layers_json TEXT NOT NULL DEFAULT '[]';

CREATE INDEX IF NOT EXISTS idx_scatter_mesh_profiles_pass_role
	ON scatter_mesh_profiles(pass_role, domain);

CREATE INDEX IF NOT EXISTS idx_scatter_mesh_profiles_major_group
	ON scatter_mesh_profiles(major_group, size_band);

ALTER TABLE terrain_surface_detail_profiles ADD COLUMN pass_role TEXT NOT NULL DEFAULT '';
ALTER TABLE terrain_surface_detail_profiles ADD COLUMN density_band_filter_json TEXT NOT NULL DEFAULT '[]';
ALTER TABLE terrain_surface_detail_profiles ADD COLUMN derived_state_filter_json TEXT NOT NULL DEFAULT '[]';

CREATE INDEX IF NOT EXISTS idx_surface_detail_profiles_pass_role
	ON terrain_surface_detail_profiles(pass_role, placement_mode, palette_category);

ALTER TABLE terrain_procgen_targets ADD COLUMN runtime_grass_enabled INTEGER NOT NULL DEFAULT 1;
ALTER TABLE terrain_procgen_targets ADD COLUMN rock_pass_enabled INTEGER NOT NULL DEFAULT 1;
ALTER TABLE terrain_procgen_targets ADD COLUMN tree_pass_enabled INTEGER NOT NULL DEFAULT 1;
ALTER TABLE terrain_procgen_targets ADD COLUMN ground_foliage_pass_enabled INTEGER NOT NULL DEFAULT 1;
ALTER TABLE terrain_procgen_targets ADD COLUMN runtime_grass_density_scale REAL NOT NULL DEFAULT 1.0;
ALTER TABLE terrain_procgen_targets ADD COLUMN rock_pass_density_scale REAL NOT NULL DEFAULT 1.0;
ALTER TABLE terrain_procgen_targets ADD COLUMN tree_pass_density_scale REAL NOT NULL DEFAULT 1.0;
ALTER TABLE terrain_procgen_targets ADD COLUMN ground_foliage_density_scale REAL NOT NULL DEFAULT 1.0;

UPDATE terrain_surface_detail_profiles
SET
	pass_role = CASE
		WHEN placement_mode = 'transient_surface_detail' AND palette_category = 'grass' THEN 'runtime_grass'
		WHEN placement_mode = 'transient_surface_detail' AND palette_category IN ('brush', 'wetland', 'underwater', 'misc') THEN 'ground_foliage_persistent'
		WHEN placement_mode = 'persistent_scatter_catalog' AND palette_category IN ('tree') THEN 'tree_scatter_persistent'
		WHEN placement_mode = 'persistent_scatter_catalog' AND palette_category IN ('rocks_small_medium', 'rocks_large_cliff') THEN 'rock_scatter_persistent'
		WHEN placement_mode = 'hybrid' AND palette_category = 'grass' THEN 'runtime_grass'
		WHEN placement_mode = 'hybrid' AND palette_category IN ('tree') THEN 'tree_scatter_persistent'
		WHEN placement_mode = 'hybrid' AND palette_category IN ('rocks_small_medium', 'rocks_large_cliff') THEN 'rock_scatter_persistent'
		ELSE pass_role
	END,
	density_band_filter_json = CASE
		WHEN density_band_filter_json = '[]' AND palette_category = 'grass' THEN '["sparse","dense"]'
		WHEN density_band_filter_json = '[]' AND palette_category IN ('brush', 'wetland', 'underwater', 'misc') THEN '["barren","sparse","dense"]'
		WHEN density_band_filter_json = '[]' AND palette_category IN ('rocks_small_medium', 'rocks_large_cliff') THEN '["sparse","dense"]'
		ELSE density_band_filter_json
	END,
	derived_state_filter_json = CASE
		WHEN derived_state_filter_json = '[]' AND palette_category = 'wetland' THEN '["wetland"]'
		WHEN derived_state_filter_json = '[]' AND palette_category = 'underwater' THEN '["wetland"]'
		WHEN derived_state_filter_json = '[]' AND palette_category IN ('rocks_small_medium', 'rocks_large_cliff') THEN '["rock","cliff_candidate"]'
		ELSE derived_state_filter_json
	END;

UPDATE scatter_mesh_profiles
SET
	pass_role = CASE
		WHEN domain = 'rocks' THEN 'rock_scatter_persistent'
		WHEN lower(family_id) LIKE '%tree%' THEN 'tree_scatter_persistent'
		WHEN lower(family_id) LIKE '%grass%' THEN 'runtime_grass'
		ELSE 'ground_foliage_persistent'
	END,
	major_group = CASE
		WHEN domain = 'rocks' AND (lower(family_id) LIKE '%cliff%' OR lower(display_name) LIKE '%cliff%') THEN 'cliff'
		WHEN domain = 'rocks' THEN 'half_rock'
		WHEN lower(family_id) LIKE '%tree%' THEN 'tree'
		ELSE 'ground_foliage'
	END,
	placement_mode = CASE
		WHEN domain = 'rocks' AND (lower(family_id) LIKE '%cliff%' OR lower(display_name) LIKE '%cliff%') THEN 'cliff'
		WHEN domain = 'rocks' THEN 'half_rock'
		WHEN lower(family_id) LIKE '%tree%' THEN 'tree'
		WHEN lower(family_id) LIKE '%grass%' THEN 'runtime_grass'
		ELSE 'ground_foliage'
	END,
	compatible_density_bands_json = CASE
		WHEN compatible_density_bands_json = '[]' AND lower(family_id) LIKE '%tree%' THEN '["sparse","dense"]'
		WHEN compatible_density_bands_json = '[]' AND domain = 'rocks' THEN '["sparse","dense"]'
		WHEN compatible_density_bands_json = '[]' AND lower(family_id) LIKE '%grass%' THEN '["sparse","dense"]'
		WHEN compatible_density_bands_json = '[]' THEN '["barren","sparse","dense"]'
		ELSE compatible_density_bands_json
	END,
	compatible_state_layers_json = CASE
		WHEN compatible_state_layers_json = '[]' AND domain = 'rocks' THEN '["rock","cliff_candidate"]'
		WHEN compatible_state_layers_json = '[]' AND lower(family_id) LIKE '%tree%' THEN '["base","snow"]'
		ELSE compatible_state_layers_json
	END,
	size_band = CASE
		WHEN size_band = '' AND domain = 'rocks' AND lower(family_id) LIKE '%stones%' THEN 'small'
		WHEN size_band = '' AND domain = 'rocks' AND lower(family_id) LIKE '%small%' THEN 'small'
		WHEN size_band = '' AND domain = 'rocks' AND lower(family_id) LIKE '%medium%' THEN 'medium'
		WHEN size_band = '' AND domain = 'rocks' AND lower(family_id) LIKE '%big%' THEN 'large'
		WHEN size_band = '' AND domain = 'rocks' AND lower(family_id) LIKE '%cliff%' THEN 'large'
		WHEN size_band = '' AND lower(family_id) LIKE '%tree%' THEN 'large'
		ELSE size_band
	END;
