INSERT OR IGNORE INTO terrain3d_biome_profiles(
	terrain3d_biome_profile_id,
	display_name,
	is_default,
	status,
	notes,
	created_at,
	updated_at
) VALUES(
	'terrain3d_default',
	'Default Biome Surface Set',
	1,
	'active',
	'Static SemSurf base set for the default Terrain3D biome: grass, dirt, rock, path, mud, sand, snow, water_edge, special.',
	strftime('%s','now'),
	strftime('%s','now')
);

INSERT OR IGNORE INTO terrain3d_biome_profile_slots(
	terrain3d_biome_profile_id,
	slot_index,
	semantic_slot_key,
	terrain3d_material_profile_id,
	notes,
	created_at,
	updated_at
) VALUES
	('terrain3d_default', 0, 'grass', '', 'Default SemSurf slot 0: grass substrate and transient grass source.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 1, 'dirt', '', 'Default SemSurf slot 1: sterile base terrain.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 2, 'rock', '', 'Default SemSurf slot 2: rock and cliff source.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 3, 'path', '', 'Reserved SemSurf slot 3: paths.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 4, 'mud', '', 'Reserved SemSurf slot 4: mud.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 5, 'sand', '', 'Reserved SemSurf slot 5: sand.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 6, 'snow', '', 'Reserved SemSurf slot 6: snow.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 7, 'water_edge', '', 'Reserved SemSurf slot 7: water edge.', strftime('%s','now'), strftime('%s','now')),
	('terrain3d_default', 8, 'special', '', 'Reserved SemSurf slot 8: special-purpose authoring surface.', strftime('%s','now'), strftime('%s','now'));

UPDATE composite_biomes
SET
	default_surface_set_id = 'terrain3d_default',
	updated_at = strftime('%s','now')
WHERE composite_biome_id = 'composite_default_biome'
	AND default_surface_set_id = '';
