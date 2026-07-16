CREATE TABLE IF NOT EXISTS terrain3d_biome_profiles (
	terrain3d_biome_profile_id TEXT PRIMARY KEY,
	display_name TEXT NOT NULL,
	is_default INTEGER NOT NULL DEFAULT 0,
	status TEXT NOT NULL DEFAULT 'draft',
	notes TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS terrain3d_biome_profile_slots (
	terrain3d_biome_profile_id TEXT NOT NULL,
	slot_index INTEGER NOT NULL,
	semantic_slot_key TEXT NOT NULL DEFAULT '',
	terrain3d_material_profile_id TEXT NOT NULL DEFAULT '',
	notes TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL,
	PRIMARY KEY(terrain3d_biome_profile_id, slot_index),
	FOREIGN KEY(terrain3d_biome_profile_id) REFERENCES terrain3d_biome_profiles(terrain3d_biome_profile_id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_terrain3d_biome_profiles_default ON terrain3d_biome_profiles(is_default);
CREATE INDEX IF NOT EXISTS idx_terrain3d_biome_profile_slots_semantic ON terrain3d_biome_profile_slots(semantic_slot_key);
CREATE INDEX IF NOT EXISTS idx_terrain3d_biome_profile_slots_material ON terrain3d_biome_profile_slots(terrain3d_material_profile_id);
