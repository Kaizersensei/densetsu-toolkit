CREATE TABLE IF NOT EXISTS scene_bindings (
	binding_id TEXT PRIMARY KEY,
	scene_path TEXT NOT NULL,
	node_path TEXT NOT NULL,
	binding_kind TEXT NOT NULL,
	binding_key TEXT NOT NULL DEFAULT '',
	property_path TEXT NOT NULL DEFAULT '',
	source_record_id TEXT NOT NULL DEFAULT '',
	source_asset_id TEXT NOT NULL DEFAULT '',
	resource_path TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'active',
	notes TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL,
	UNIQUE(scene_path, node_path, binding_kind, binding_key)
);

CREATE INDEX IF NOT EXISTS idx_scene_bindings_scene_path ON scene_bindings(scene_path);
CREATE INDEX IF NOT EXISTS idx_scene_bindings_source_record_id ON scene_bindings(source_record_id);
