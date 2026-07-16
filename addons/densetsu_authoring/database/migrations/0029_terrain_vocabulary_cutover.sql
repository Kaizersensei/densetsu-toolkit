ALTER TABLE biome_bases ADD COLUMN temperature_band TEXT NOT NULL DEFAULT '';
ALTER TABLE biome_bases ADD COLUMN moisture_band TEXT NOT NULL DEFAULT '';
ALTER TABLE biome_bases ADD COLUMN cover_density TEXT NOT NULL DEFAULT '';
ALTER TABLE biome_bases ADD COLUMN base_substrate TEXT NOT NULL DEFAULT '';

ALTER TABLE terrain3d_surface_families ADD COLUMN overlay_slot_ref TEXT NOT NULL DEFAULT '';

ALTER TABLE terrain3d_biome_profile_slots ADD COLUMN terrain3d_surface_family_id TEXT NOT NULL DEFAULT '';

UPDATE biome_bases
SET
	temperature_band = CASE
		WHEN TRIM(temperature_band) != '' THEN temperature_band
		WHEN dominant_surface_family LIKE '%snow%' THEN 'cold'
		WHEN dominant_surface_family LIKE '%sand%' THEN 'warm'
		ELSE 'temperate'
	END,
	moisture_band = CASE
		WHEN TRIM(moisture_band) != '' THEN moisture_band
		WHEN dominant_surface_family LIKE '%sand%' THEN 'arid'
		WHEN dominant_surface_family LIKE '%grass%' THEN 'neutral'
		ELSE 'neutral'
	END,
	cover_density = CASE
		WHEN TRIM(cover_density) != '' THEN cover_density
		WHEN dominant_surface_family LIKE '%grass%' THEN 'sparse'
		ELSE 'barren'
	END,
	base_substrate = CASE
		WHEN TRIM(base_substrate) != '' THEN base_substrate
		WHEN dominant_surface_family LIKE '%grass%' THEN 'grass'
		WHEN dominant_surface_family LIKE '%sand%' THEN 'sand'
		ELSE 'dirt'
	END
WHERE
	TRIM(temperature_band) = ''
	OR TRIM(moisture_band) = ''
	OR TRIM(cover_density) = ''
	OR TRIM(base_substrate) = '';

UPDATE terrain3d_surface_families
SET
	overlay_slot_ref = CASE
		WHEN TRIM(overlay_slot_ref) != '' THEN overlay_slot_ref
		WHEN semantic_slot_key = 'water_edge' THEN 'dirt'
		ELSE semantic_slot_key
	END
WHERE TRIM(overlay_slot_ref) = '';

UPDATE terrain3d_surface_families
SET
	family_role = 'legacy',
	status = CASE
		WHEN status = 'active' THEN 'archived'
		ELSE status
	END,
	notes = 'Archived explicit wet-state family. Default terrain authoring should use Terrain3D wetness/color channels plus shader response for ordinary damp/dry transitions.'
WHERE state_layer = 'wet';

UPDATE terrain3d_surface_families
SET
	notes = 'Underwater overlay family. Keep distinct from ordinary wetness so riverbeds and submerged areas can be authored above sea level.'
WHERE state_layer = 'underwater'
	AND notes LIKE '%wetness%';

UPDATE terrain_surface_profiles
SET
	notes = 'Core coarse floor semantic surface. Saved splat ownership is expected here; ordinary wet/dry response should come from Terrain3D wetness/color plus shader drivers.'
WHERE semantic_slot_key IN ('grass', 'dirt', 'sand');

UPDATE terrain_surface_profiles
SET
	is_active = 0,
	notes = 'Archived shoreline semantic surface. Default terrain authoring should use coarse floor substrate plus underwater mask and wetness/color response.'
WHERE semantic_slot_key = 'water_edge';

UPDATE terrain_surface_detail_profiles
SET
	terrain3d_surface_family_id = 'surface_family_grass_base',
	state_layer = 'base',
	notes = 'Transient wetland filler profile. Wetland identity should now come from coarse substrate plus underwater mask and Terrain3D wetness/color response instead of explicit wet terrain families.'
WHERE terrain_surface_detail_profile_id = 'surface_detail_wetland_runtime_flora';

UPDATE terrain3d_biome_profile_slots
SET
	terrain3d_surface_family_id = CASE semantic_slot_key
		WHEN 'grass' THEN 'surface_family_grass_base'
		WHEN 'dirt' THEN 'surface_family_dirt_base'
		WHEN 'sand' THEN 'surface_family_sand_base'
		WHEN 'rock' THEN 'surface_family_rock_overlay'
		WHEN 'snow' THEN 'surface_family_snow_overlay'
		WHEN 'water_edge' THEN 'surface_family_dirt_underwater_overlay'
		WHEN 'mud' THEN 'surface_family_dirt_base'
		WHEN 'path' THEN 'surface_family_dirt_base'
		ELSE ''
	END
WHERE TRIM(terrain3d_surface_family_id) = '';
