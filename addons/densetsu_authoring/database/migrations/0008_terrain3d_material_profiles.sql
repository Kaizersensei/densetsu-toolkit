CREATE TABLE IF NOT EXISTS terrain3d_material_profiles (
	terrain3d_material_profile_id TEXT PRIMARY KEY,
	display_name TEXT NOT NULL,
	source_scene_path TEXT NOT NULL DEFAULT '',
	terrain_path TEXT NOT NULL DEFAULT '',
	slot_index INTEGER NOT NULL DEFAULT -1,
	texture_asset_resource_path TEXT NOT NULL DEFAULT '',
	albedo_texture_path TEXT NOT NULL DEFAULT '',
	normal_texture_path TEXT NOT NULL DEFAULT '',
	notes TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'draft',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_terrain3d_material_profiles_scene ON terrain3d_material_profiles(source_scene_path);
CREATE INDEX IF NOT EXISTS idx_terrain3d_material_profiles_terrain ON terrain3d_material_profiles(terrain_path);
CREATE INDEX IF NOT EXISTS idx_terrain3d_material_profiles_albedo ON terrain3d_material_profiles(albedo_texture_path);

ALTER TABLE terrain_surface_profiles ADD COLUMN terrain3d_material_profile_id TEXT NOT NULL DEFAULT '';
