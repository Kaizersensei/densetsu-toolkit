CREATE TABLE IF NOT EXISTS environment_profiles (
	environment_profile_id TEXT PRIMARY KEY,
	display_name TEXT NOT NULL,
	temperature_band TEXT NOT NULL DEFAULT '',
	humidity_band TEXT NOT NULL DEFAULT '',
	resolver_tags_json TEXT NOT NULL DEFAULT '[]',
	status TEXT NOT NULL DEFAULT 'draft',
	notes TEXT NOT NULL DEFAULT '',
	source_doc_refs_json TEXT NOT NULL DEFAULT '[]',
	created_at TEXT NOT NULL,
	updated_at TEXT NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_environment_profiles_temperature ON environment_profiles(temperature_band);
CREATE INDEX IF NOT EXISTS idx_environment_profiles_humidity ON environment_profiles(humidity_band);
CREATE INDEX IF NOT EXISTS idx_environment_profiles_status ON environment_profiles(status);

INSERT OR IGNORE INTO environment_profiles(
	environment_profile_id,
	display_name,
	temperature_band,
	humidity_band,
	resolver_tags_json,
	status,
	notes,
	source_doc_refs_json,
	created_at,
	updated_at
) VALUES
	('cold', 'Cold', 'cold', '', '["cold_bias"]', 'active', 'Cold-environment compatibility scaffold.', '[]', strftime('%s','now'), strftime('%s','now')),
	('temperate', 'Temperate', 'temperate', 'balanced', '[]', 'active', 'Temperate-environment compatibility scaffold.', '[]', strftime('%s','now'), strftime('%s','now')),
	('warm', 'Warm', 'warm', '', '["warm_bias"]', 'active', 'Warm-environment compatibility scaffold.', '[]', strftime('%s','now'), strftime('%s','now')),
	('humid', 'Humid', '', 'humid', '["humid_bias"]', 'active', 'Humid-environment compatibility scaffold.', '[]', strftime('%s','now'), strftime('%s','now')),
	('dry', 'Dry', '', 'dry', '["dry_bias"]', 'active', 'Dry-environment compatibility scaffold.', '[]', strftime('%s','now'), strftime('%s','now')),
	('wetland', 'Wetland', 'temperate', 'humid', '["humid_bias"]', 'active', 'Wetland environment scaffold for marsh and saturated biome variants.', '[]', strftime('%s','now'), strftime('%s','now')),
	('burned', 'Burned', '', 'dry', '[]', 'draft', 'Reserved burned-area environment scaffold.', '[]', strftime('%s','now'), strftime('%s','now'));
