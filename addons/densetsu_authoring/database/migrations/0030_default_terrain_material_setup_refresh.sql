UPDATE biome_bases
SET
	cover_density = 'sparse',
	updated_at = strftime('%s','now')
WHERE LOWER(TRIM(cover_density)) = 'medium';

INSERT INTO terrain3d_surface_families(
	terrain3d_surface_family_id,
	display_name,
	semantic_slot_key,
	shader_family,
	overlay_slot_ref,
	visual_driver_defaults_json,
	family_role,
	state_layer,
	temperature_band,
	logical_family,
	status,
	notes,
	created_at,
	updated_at
) VALUES (
	'surface_family_wetland_overlay',
	'Wetland Overlay',
	'dirt',
	'terrain3d_slot_material',
	'dirt',
	'{"overlay_enabled":true,"overlay_slot_hint":"dirt","wetness_enabled":true,"wetness_strength":1.0,"wetness_darken_strength":0.35,"wetness_roughness_delta":-0.2,"wetness_specular_delta":0.12,"snow_enabled":false,"tint_enabled":true,"color_tint_bias":0.05,"roughness_response":1.0,"specular_response":1.0}',
	'overlay',
	'underwater',
	'',
	'wetland',
	'active',
	'Distinct saturated/submerged terrain family for wetlands, river beds, and other authored water-driven ground that must not depend on sea-level altitude alone.',
	strftime('%s','now'),
	strftime('%s','now')
)
ON CONFLICT(terrain3d_surface_family_id) DO UPDATE SET
	display_name = excluded.display_name,
	semantic_slot_key = excluded.semantic_slot_key,
	shader_family = excluded.shader_family,
	overlay_slot_ref = excluded.overlay_slot_ref,
	visual_driver_defaults_json = excluded.visual_driver_defaults_json,
	family_role = excluded.family_role,
	state_layer = excluded.state_layer,
	temperature_band = excluded.temperature_band,
	logical_family = excluded.logical_family,
	status = excluded.status,
	notes = excluded.notes,
	updated_at = excluded.updated_at;

UPDATE terrain3d_surface_families
SET
	overlay_slot_ref = CASE terrain3d_surface_family_id
		WHEN 'surface_family_grass_base' THEN 'grass'
		WHEN 'surface_family_dirt_base' THEN 'dirt'
		WHEN 'surface_family_sand_base' THEN 'sand'
		WHEN 'surface_family_rock_overlay' THEN 'rock'
		WHEN 'surface_family_snow_overlay' THEN 'snow'
		WHEN 'surface_family_wetland_overlay' THEN 'dirt'
		ELSE overlay_slot_ref
	END,
	updated_at = strftime('%s','now')
WHERE terrain3d_surface_family_id IN (
	'surface_family_grass_base',
	'surface_family_dirt_base',
	'surface_family_sand_base',
	'surface_family_rock_overlay',
	'surface_family_snow_overlay',
	'surface_family_wetland_overlay'
);

INSERT INTO terrain3d_material_profiles(
	terrain3d_material_profile_id,
	display_name,
	source_scene_path,
	terrain_path,
	slot_index,
	texture_asset_resource_path,
	albedo_texture_path,
	normal_texture_path,
	texture_asset_state_json,
	notes,
	status,
	created_at,
	updated_at
) VALUES
	('terrain3d_material_default_grass_barren', 'Grass Barren', '', '', 0, '', 'res://assets/textures/Densetsu/terrain/base/floor/grass/barren/albedo.png', 'res://assets/textures/Densetsu/terrain/base/floor/grass/barren/normal.png', '{}', 'Seeded default terrain baseline slot. Place grass barren textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_grass_sparse', 'Grass Sparse', '', '', 1, '', 'res://assets/textures/Densetsu/terrain/base/floor/grass/sparse/albedo.png', 'res://assets/textures/Densetsu/terrain/base/floor/grass/sparse/normal.png', '{}', 'Seeded default terrain baseline slot. Place grass sparse textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_grass_dense', 'Grass Dense', '', '', 2, '', 'res://assets/textures/Densetsu/terrain/base/floor/grass/dense/albedo.png', 'res://assets/textures/Densetsu/terrain/base/floor/grass/dense/normal.png', '{}', 'Seeded default terrain baseline slot. Place grass dense textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_dirt_barren', 'Dirt Barren', '', '', 3, '', 'res://assets/textures/Densetsu/terrain/base/floor/dirt/barren/albedo.png', 'res://assets/textures/Densetsu/terrain/base/floor/dirt/barren/normal.png', '{}', 'Seeded default terrain baseline slot. Place dirt barren textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_dirt_sparse', 'Dirt Sparse', '', '', 4, '', 'res://assets/textures/Densetsu/terrain/base/floor/dirt/sparse/albedo.png', 'res://assets/textures/Densetsu/terrain/base/floor/dirt/sparse/normal.png', '{}', 'Seeded default terrain baseline slot. Place dirt sparse textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_dirt_dense', 'Dirt Dense', '', '', 5, '', 'res://assets/textures/Densetsu/terrain/base/floor/dirt/dense/albedo.png', 'res://assets/textures/Densetsu/terrain/base/floor/dirt/dense/normal.png', '{}', 'Seeded default terrain baseline slot. Place dirt dense textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_sand_barren', 'Sand Barren', '', '', 6, '', 'res://assets/textures/Densetsu/terrain/base/floor/sand/barren/albedo.png', 'res://assets/textures/Densetsu/terrain/base/floor/sand/barren/normal.png', '{}', 'Seeded default terrain baseline slot. Place sand barren textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_sand_sparse', 'Sand Sparse', '', '', 7, '', 'res://assets/textures/Densetsu/terrain/base/floor/sand/sparse/albedo.png', 'res://assets/textures/Densetsu/terrain/base/floor/sand/sparse/normal.png', '{}', 'Seeded default terrain baseline slot. Place sand sparse textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_sand_dense', 'Sand Dense', '', '', 8, '', 'res://assets/textures/Densetsu/terrain/base/floor/sand/dense/albedo.png', 'res://assets/textures/Densetsu/terrain/base/floor/sand/dense/normal.png', '{}', 'Seeded default terrain baseline slot. Place sand dense textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_wetland_barren', 'Wetland Barren', '', '', 9, '', 'res://assets/textures/Densetsu/terrain/base/overlay/wetland/barren/albedo.png', 'res://assets/textures/Densetsu/terrain/base/overlay/wetland/barren/normal.png', '{}', 'Seeded default terrain detail slot. Place wetland barren textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_wetland_sparse', 'Wetland Sparse', '', '', 10, '', 'res://assets/textures/Densetsu/terrain/base/overlay/wetland/sparse/albedo.png', 'res://assets/textures/Densetsu/terrain/base/overlay/wetland/sparse/normal.png', '{}', 'Seeded default terrain detail slot. Place wetland sparse textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_wetland_dense', 'Wetland Dense', '', '', 11, '', 'res://assets/textures/Densetsu/terrain/base/overlay/wetland/dense/albedo.png', 'res://assets/textures/Densetsu/terrain/base/overlay/wetland/dense/normal.png', '{}', 'Seeded default terrain detail slot. Place wetland dense textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_rock_barren', 'Rock Barren', '', '', 12, '', 'res://assets/textures/Densetsu/terrain/base/overlay/rock/barren/albedo.png', 'res://assets/textures/Densetsu/terrain/base/overlay/rock/barren/normal.png', '{}', 'Seeded default terrain detail slot. Place rock barren textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_rock_sparse', 'Rock Sparse', '', '', 13, '', 'res://assets/textures/Densetsu/terrain/base/overlay/rock/sparse/albedo.png', 'res://assets/textures/Densetsu/terrain/base/overlay/rock/sparse/normal.png', '{}', 'Seeded default terrain detail slot. Place rock sparse textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_rock_dense', 'Rock Dense', '', '', 14, '', 'res://assets/textures/Densetsu/terrain/base/overlay/rock/dense/albedo.png', 'res://assets/textures/Densetsu/terrain/base/overlay/rock/dense/normal.png', '{}', 'Seeded default terrain detail slot. Place rock dense textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_snow_barren', 'Snow Barren', '', '', 15, '', 'res://assets/textures/Densetsu/terrain/base/overlay/snow/barren/albedo.png', 'res://assets/textures/Densetsu/terrain/base/overlay/snow/barren/normal.png', '{}', 'Seeded default terrain detail slot. Place snow barren textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_snow_sparse', 'Snow Sparse', '', '', 16, '', 'res://assets/textures/Densetsu/terrain/base/overlay/snow/sparse/albedo.png', 'res://assets/textures/Densetsu/terrain/base/overlay/snow/sparse/normal.png', '{}', 'Seeded default terrain detail slot. Place snow sparse textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_material_default_snow_dense', 'Snow Dense', '', '', 17, '', 'res://assets/textures/Densetsu/terrain/base/overlay/snow/dense/albedo.png', 'res://assets/textures/Densetsu/terrain/base/overlay/snow/dense/normal.png', '{}', 'Seeded default terrain detail slot. Place snow dense textures in the matching terrain/base folder.', 'active', strftime('%s','now'), strftime('%s','now'))
ON CONFLICT(terrain3d_material_profile_id) DO UPDATE SET
	display_name = excluded.display_name,
	source_scene_path = excluded.source_scene_path,
	terrain_path = excluded.terrain_path,
	slot_index = excluded.slot_index,
	texture_asset_resource_path = excluded.texture_asset_resource_path,
	albedo_texture_path = excluded.albedo_texture_path,
	normal_texture_path = excluded.normal_texture_path,
	notes = excluded.notes,
	status = excluded.status,
	updated_at = excluded.updated_at;

UPDATE terrain3d_surface_variants
SET
	is_default = 0,
	updated_at = strftime('%s','now')
WHERE terrain3d_surface_family_id IN (
	'surface_family_grass_base',
	'surface_family_dirt_base',
	'surface_family_sand_base',
	'surface_family_wetland_overlay',
	'surface_family_rock_overlay',
	'surface_family_snow_overlay'
);

INSERT INTO terrain3d_surface_variants(
	terrain3d_surface_variant_id,
	terrain3d_surface_family_id,
	display_name,
	terrain3d_material_profile_id,
	is_default,
	variant_tags_json,
	status,
	notes,
	created_at,
	updated_at
) VALUES
	('surface_variant_grass_barren', 'surface_family_grass_base', 'Grass Barren', 'terrain3d_material_default_grass_barren', 0, '["barren"]', 'active', 'Default barren grass-floor variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_grass_sparse', 'surface_family_grass_base', 'Grass Sparse', 'terrain3d_material_default_grass_sparse', 1, '["sparse"]', 'active', 'Default sparse grass-floor variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_grass_dense', 'surface_family_grass_base', 'Grass Dense', 'terrain3d_material_default_grass_dense', 0, '["dense"]', 'active', 'Default dense grass-floor variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_dirt_barren', 'surface_family_dirt_base', 'Dirt Barren', 'terrain3d_material_default_dirt_barren', 0, '["barren"]', 'active', 'Default barren dirt-floor variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_dirt_sparse', 'surface_family_dirt_base', 'Dirt Sparse', 'terrain3d_material_default_dirt_sparse', 1, '["sparse"]', 'active', 'Default sparse dirt-floor variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_dirt_dense', 'surface_family_dirt_base', 'Dirt Dense', 'terrain3d_material_default_dirt_dense', 0, '["dense"]', 'active', 'Default dense dirt-floor variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_sand_barren', 'surface_family_sand_base', 'Sand Barren', 'terrain3d_material_default_sand_barren', 0, '["barren"]', 'active', 'Default barren sand-floor variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_sand_sparse', 'surface_family_sand_base', 'Sand Sparse', 'terrain3d_material_default_sand_sparse', 1, '["sparse"]', 'active', 'Default sparse sand-floor variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_sand_dense', 'surface_family_sand_base', 'Sand Dense', 'terrain3d_material_default_sand_dense', 0, '["dense"]', 'active', 'Default dense sand-floor variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_wetland_barren', 'surface_family_wetland_overlay', 'Wetland Barren', 'terrain3d_material_default_wetland_barren', 0, '["barren","wetland"]', 'active', 'Default barren wetland overlay variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_wetland_sparse', 'surface_family_wetland_overlay', 'Wetland Sparse', 'terrain3d_material_default_wetland_sparse', 1, '["sparse","wetland"]', 'active', 'Default sparse wetland overlay variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_wetland_dense', 'surface_family_wetland_overlay', 'Wetland Dense', 'terrain3d_material_default_wetland_dense', 0, '["dense","wetland"]', 'active', 'Default dense wetland overlay variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_rock_barren', 'surface_family_rock_overlay', 'Rock Barren', 'terrain3d_material_default_rock_barren', 0, '["barren","rock"]', 'active', 'Default barren rock overlay variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_rock_sparse', 'surface_family_rock_overlay', 'Rock Sparse', 'terrain3d_material_default_rock_sparse', 1, '["sparse","rock"]', 'active', 'Default sparse rock overlay variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_rock_dense', 'surface_family_rock_overlay', 'Rock Dense', 'terrain3d_material_default_rock_dense', 0, '["dense","rock"]', 'active', 'Default dense rock overlay variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_snow_barren', 'surface_family_snow_overlay', 'Snow Barren', 'terrain3d_material_default_snow_barren', 0, '["barren","snow"]', 'active', 'Default barren snow overlay variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_snow_sparse', 'surface_family_snow_overlay', 'Snow Sparse', 'terrain3d_material_default_snow_sparse', 1, '["sparse","snow"]', 'active', 'Default sparse snow overlay variant.', strftime('%s','now'), strftime('%s','now')),
	('surface_variant_snow_dense', 'surface_family_snow_overlay', 'Snow Dense', 'terrain3d_material_default_snow_dense', 0, '["dense","snow"]', 'active', 'Default dense snow overlay variant.', strftime('%s','now'), strftime('%s','now'))
ON CONFLICT(terrain3d_surface_variant_id) DO UPDATE SET
	terrain3d_surface_family_id = excluded.terrain3d_surface_family_id,
	display_name = excluded.display_name,
	terrain3d_material_profile_id = excluded.terrain3d_material_profile_id,
	is_default = excluded.is_default,
	variant_tags_json = excluded.variant_tags_json,
	status = excluded.status,
	notes = excluded.notes,
	updated_at = excluded.updated_at;

INSERT INTO terrain3d_biome_profiles(
	terrain3d_biome_profile_id,
	display_name,
	is_default,
	status,
	notes,
	created_at,
	updated_at
) VALUES(
	'terrain3d_default',
	'Default Terrain Material Set',
	1,
	'active',
	'Default Terrain3D material set: grass/dirt/sand floors in barren/sparse/dense, then wetland/rock/snow detail slots in barren/sparse/dense.',
	strftime('%s','now'),
	strftime('%s','now')
)
ON CONFLICT(terrain3d_biome_profile_id) DO UPDATE SET
	display_name = excluded.display_name,
	is_default = excluded.is_default,
	status = excluded.status,
	notes = excluded.notes,
	updated_at = excluded.updated_at;

UPDATE terrain3d_biome_profiles
SET
	is_default = CASE WHEN terrain3d_biome_profile_id = 'terrain3d_default' THEN 1 ELSE 0 END,
	updated_at = strftime('%s','now')
WHERE is_default = 1 OR terrain3d_biome_profile_id = 'terrain3d_default';

DELETE FROM terrain3d_biome_profile_slots
WHERE terrain3d_biome_profile_id = 'terrain3d_default';

INSERT INTO terrain3d_biome_profile_slots(
	terrain3d_biome_profile_id,
	slot_index,
	semantic_slot_key,
	terrain3d_material_profile_id,
	terrain3d_surface_family_id,
	notes,
	created_at,
	updated_at
) VALUES
	('terrain3d_default', 0, 'grass', 'terrain3d_material_default_grass_barren', 'surface_family_grass_base', 'Default floor slot 0: grass barren.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 1, 'grass', 'terrain3d_material_default_grass_sparse', 'surface_family_grass_base', 'Default floor slot 1: grass sparse.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 2, 'grass', 'terrain3d_material_default_grass_dense', 'surface_family_grass_base', 'Default floor slot 2: grass dense.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 3, 'dirt', 'terrain3d_material_default_dirt_barren', 'surface_family_dirt_base', 'Default floor slot 3: dirt barren.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 4, 'dirt', 'terrain3d_material_default_dirt_sparse', 'surface_family_dirt_base', 'Default floor slot 4: dirt sparse.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 5, 'dirt', 'terrain3d_material_default_dirt_dense', 'surface_family_dirt_base', 'Default floor slot 5: dirt dense.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 6, 'sand', 'terrain3d_material_default_sand_barren', 'surface_family_sand_base', 'Default floor slot 6: sand barren.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 7, 'sand', 'terrain3d_material_default_sand_sparse', 'surface_family_sand_base', 'Default floor slot 7: sand sparse.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 8, 'sand', 'terrain3d_material_default_sand_dense', 'surface_family_sand_base', 'Default floor slot 8: sand dense.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 9, 'water_edge', 'terrain3d_material_default_wetland_barren', 'surface_family_wetland_overlay', 'Default detail slot 9: wetland barren.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 10, 'water_edge', 'terrain3d_material_default_wetland_sparse', 'surface_family_wetland_overlay', 'Default detail slot 10: wetland sparse.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 11, 'water_edge', 'terrain3d_material_default_wetland_dense', 'surface_family_wetland_overlay', 'Default detail slot 11: wetland dense.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 12, 'rock', 'terrain3d_material_default_rock_barren', 'surface_family_rock_overlay', 'Default detail slot 12: rock barren.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 13, 'rock', 'terrain3d_material_default_rock_sparse', 'surface_family_rock_overlay', 'Default detail slot 13: rock sparse.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 14, 'rock', 'terrain3d_material_default_rock_dense', 'surface_family_rock_overlay', 'Default detail slot 14: rock dense.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 15, 'snow', 'terrain3d_material_default_snow_barren', 'surface_family_snow_overlay', 'Default detail slot 15: snow barren.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 16, 'snow', 'terrain3d_material_default_snow_sparse', 'surface_family_snow_overlay', 'Default detail slot 16: snow sparse.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 17, 'snow', 'terrain3d_material_default_snow_dense', 'surface_family_snow_overlay', 'Default detail slot 17: snow dense.', strftime('%s','now'), strftime('%s','now'));

UPDATE composite_biomes
SET
	default_surface_set_id = 'terrain3d_default',
	updated_at = strftime('%s','now')
WHERE composite_biome_id = 'composite_default_biome';
