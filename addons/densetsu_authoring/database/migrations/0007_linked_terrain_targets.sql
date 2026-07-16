CREATE TABLE IF NOT EXISTS linked_terrain_targets (
	target_id TEXT PRIMARY KEY,
	scene_path TEXT NOT NULL,
	terrain_path TEXT NOT NULL,
	display_name TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'linked',
	notes TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL,
	UNIQUE(scene_path, terrain_path)
);

CREATE INDEX IF NOT EXISTS idx_linked_terrain_targets_scene_path ON linked_terrain_targets(scene_path);
CREATE INDEX IF NOT EXISTS idx_linked_terrain_targets_status ON linked_terrain_targets(status);
