CREATE TABLE IF NOT EXISTS entities (
	entity_id TEXT PRIMARY KEY,
	domain TEXT NOT NULL,
	display_name TEXT NOT NULL,
	description TEXT NOT NULL DEFAULT '',
	status TEXT NOT NULL DEFAULT 'draft',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_entities_domain ON entities(domain);

CREATE TABLE IF NOT EXISTS tags (
	tag_id TEXT PRIMARY KEY,
	display_name TEXT NOT NULL,
	notes TEXT NOT NULL DEFAULT ''
);

CREATE TABLE IF NOT EXISTS entity_tags (
	entity_id TEXT NOT NULL,
	tag_id TEXT NOT NULL,
	PRIMARY KEY(entity_id, tag_id),
	FOREIGN KEY(entity_id) REFERENCES entities(entity_id) ON DELETE CASCADE,
	FOREIGN KEY(tag_id) REFERENCES tags(tag_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS asset_registry (
	asset_id TEXT PRIMARY KEY,
	asset_type TEXT NOT NULL,
	path TEXT NOT NULL UNIQUE,
	import_status TEXT NOT NULL DEFAULT 'valid',
	owner_domain TEXT NOT NULL DEFAULT '',
	license_status TEXT NOT NULL DEFAULT '',
	author TEXT NOT NULL DEFAULT '',
	notes TEXT NOT NULL DEFAULT '',
	checksum TEXT NOT NULL DEFAULT '',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_asset_registry_owner_domain ON asset_registry(owner_domain);

CREATE TABLE IF NOT EXISTS entity_assets (
	entity_id TEXT NOT NULL,
	asset_slot TEXT NOT NULL,
	asset_id TEXT NOT NULL,
	is_primary INTEGER NOT NULL DEFAULT 0,
	notes TEXT NOT NULL DEFAULT '',
	PRIMARY KEY(entity_id, asset_slot, asset_id),
	FOREIGN KEY(entity_id) REFERENCES entities(entity_id) ON DELETE CASCADE,
	FOREIGN KEY(asset_id) REFERENCES asset_registry(asset_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS capability_definitions (
	capability_id TEXT PRIMARY KEY,
	display_name TEXT NOT NULL,
	domain TEXT NOT NULL DEFAULT '',
	config_schema_json TEXT NOT NULL DEFAULT '{}',
	notes TEXT NOT NULL DEFAULT ''
);

CREATE TABLE IF NOT EXISTS entity_capabilities (
	entity_id TEXT NOT NULL,
	capability_id TEXT NOT NULL,
	enabled INTEGER NOT NULL DEFAULT 1,
	config_json TEXT NOT NULL DEFAULT '{}',
	PRIMARY KEY(entity_id, capability_id),
	FOREIGN KEY(entity_id) REFERENCES entities(entity_id) ON DELETE CASCADE,
	FOREIGN KEY(capability_id) REFERENCES capability_definitions(capability_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS record_variants (
	variant_id TEXT PRIMARY KEY,
	base_record_id TEXT NOT NULL,
	domain TEXT NOT NULL,
	variant_key TEXT NOT NULL,
	display_name TEXT NOT NULL,
	status TEXT NOT NULL DEFAULT 'draft',
	priority INTEGER NOT NULL DEFAULT 0,
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL,
	UNIQUE(base_record_id, variant_key),
	FOREIGN KEY(base_record_id) REFERENCES entities(entity_id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_record_variants_base_record_id ON record_variants(base_record_id);

CREATE TABLE IF NOT EXISTS record_variant_overrides (
	override_id TEXT PRIMARY KEY,
	variant_id TEXT NOT NULL,
	field_path TEXT NOT NULL,
	value_type TEXT NOT NULL,
	value_text TEXT NOT NULL DEFAULT '',
	value_number REAL,
	value_bool INTEGER,
	value_json TEXT NOT NULL DEFAULT '',
	asset_ref_id TEXT NOT NULL DEFAULT '',
	target_record_id TEXT NOT NULL DEFAULT '',
	FOREIGN KEY(variant_id) REFERENCES record_variants(variant_id) ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_record_variant_overrides_variant_id ON record_variant_overrides(variant_id);

CREATE TABLE IF NOT EXISTS variant_capability_overrides (
	override_id TEXT PRIMARY KEY,
	variant_id TEXT NOT NULL,
	capability_id TEXT NOT NULL,
	operation TEXT NOT NULL,
	config_json TEXT NOT NULL DEFAULT '{}',
	FOREIGN KEY(variant_id) REFERENCES record_variants(variant_id) ON DELETE CASCADE,
	FOREIGN KEY(capability_id) REFERENCES capability_definitions(capability_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS variant_asset_overrides (
	override_id TEXT PRIMARY KEY,
	variant_id TEXT NOT NULL,
	asset_slot TEXT NOT NULL,
	asset_id TEXT NOT NULL,
	operation TEXT NOT NULL,
	FOREIGN KEY(variant_id) REFERENCES record_variants(variant_id) ON DELETE CASCADE,
	FOREIGN KEY(asset_id) REFERENCES asset_registry(asset_id) ON DELETE CASCADE
);
