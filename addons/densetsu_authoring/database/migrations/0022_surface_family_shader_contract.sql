ALTER TABLE terrain3d_surface_families ADD COLUMN shader_family TEXT NOT NULL DEFAULT 'terrain3d_slot_material';
ALTER TABLE terrain3d_surface_families ADD COLUMN visual_driver_defaults_json TEXT NOT NULL DEFAULT '{}';

UPDATE terrain3d_surface_families
SET
	shader_family = CASE
		WHEN TRIM(shader_family) = '' THEN 'terrain3d_slot_material'
		ELSE shader_family
	END,
	visual_driver_defaults_json = CASE
		WHEN TRIM(visual_driver_defaults_json) = '' THEN '{"slope_shape":1.0,"height_shape":1.0,"shore_distance_shape":1.0,"snow_distance_shape":1.0,"wetness_enabled":true,"snow_enabled":true,"tint_enabled":true,"wetness_strength":1.0,"snow_strength":1.0,"tint_strength":1.0,"roughness_response":1.0,"specular_response":1.0}'
		ELSE visual_driver_defaults_json
	END;
