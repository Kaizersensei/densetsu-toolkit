ALTER TABLE terrain3d_surface_families ADD COLUMN family_role TEXT NOT NULL DEFAULT 'floor';
ALTER TABLE terrain3d_surface_families ADD COLUMN state_layer TEXT NOT NULL DEFAULT 'base';

UPDATE terrain3d_surface_families
SET
	family_role = CASE terrain3d_surface_family_id
		WHEN 'surface_family_rock_base' THEN 'legacy'
		WHEN 'surface_family_snow_base' THEN 'legacy'
		WHEN 'surface_family_water_edge_base' THEN 'legacy'
		ELSE 'floor'
	END,
	state_layer = CASE terrain3d_surface_family_id
		WHEN 'surface_family_rock_base' THEN 'rock'
		WHEN 'surface_family_snow_base' THEN 'snow'
		WHEN 'surface_family_water_edge_base' THEN 'wet'
		ELSE 'base'
	END
WHERE family_role = 'floor' AND state_layer = 'base';

INSERT OR IGNORE INTO terrain3d_surface_families(
	terrain3d_surface_family_id,
	display_name,
	semantic_slot_key,
	shader_family,
	visual_driver_defaults_json,
	temperature_band,
	logical_family,
	family_role,
	state_layer,
	status,
	notes,
	created_at,
	updated_at
) VALUES
	('surface_family_dirt_wet_overlay', 'Dirt Wet Overlay', 'dirt', 'terrain3d_slot_material', '{"wetness_enabled":true,"wetness_strength":1.0,"snow_enabled":false,"tint_enabled":false,"roughness_response":1.0,"specular_response":1.0}', '', 'dirt', 'overlay', 'wet', 'active', 'Wet dirt visual state for damp ground, river margins, and humidity-driven overlays. Not intended as a default saved splat floor.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_dirt_underwater_overlay', 'Dirt Underwater Overlay', 'dirt', 'terrain3d_slot_material', '{"wetness_enabled":true,"wetness_strength":1.0,"snow_enabled":false,"tint_enabled":false,"roughness_response":1.0,"specular_response":1.0}', '', 'dirt', 'overlay', 'underwater', 'active', 'Submerged dirt visual state. Use this for river beds and local water bodies where altitude alone is not authoritative.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_sand_wet_overlay', 'Sand Wet Overlay', 'sand', 'terrain3d_slot_material', '{"wetness_enabled":true,"wetness_strength":1.0,"snow_enabled":false,"tint_enabled":false,"roughness_response":1.0,"specular_response":1.0}', 'warm', 'sand', 'overlay', 'wet', 'active', 'Wet sand visual state for shore transitions and damp sand.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_sand_underwater_overlay', 'Sand Underwater Overlay', 'sand', 'terrain3d_slot_material', '{"wetness_enabled":true,"wetness_strength":1.0,"snow_enabled":false,"tint_enabled":false,"roughness_response":1.0,"specular_response":1.0}', 'warm', 'sand', 'overlay', 'underwater', 'active', 'Submerged sand visual state for beaches, shallows, and elevated sandy river beds.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_rock_overlay', 'Rock Overlay', 'rock', 'terrain3d_slot_material', '{"slope_shape":1.0,"height_shape":1.0,"snow_enabled":false,"wetness_enabled":false,"tint_enabled":false,"roughness_response":1.0,"specular_response":1.0}', '', 'rock', 'overlay', 'rock', 'active', 'Rock detail overlay for slope and cliff response. Prefer this over default saved rock splat in the standard terrain contract.', strftime('%s','now'), strftime('%s','now')),
	('surface_family_snow_overlay', 'Snow Overlay', 'snow', 'terrain3d_slot_material', '{"snow_enabled":true,"snow_strength":1.0,"wetness_enabled":false,"tint_enabled":false,"roughness_response":1.0,"specular_response":1.0}', 'cold', 'snow', 'overlay', 'snow', 'active', 'Snow visual overlay for altitude- and climate-driven coverage without requiring saved snow splat ownership.', strftime('%s','now'), strftime('%s','now'));
