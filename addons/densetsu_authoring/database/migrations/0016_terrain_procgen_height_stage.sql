ALTER TABLE terrain_procgen_targets ADD COLUMN height_field_mode TEXT NOT NULL DEFAULT 'image';
ALTER TABLE terrain_procgen_targets ADD COLUMN height_field_source_path TEXT NOT NULL DEFAULT '';
ALTER TABLE terrain_procgen_targets ADD COLUMN height_block_size_regions INTEGER NOT NULL DEFAULT 1;
ALTER TABLE terrain_procgen_targets ADD COLUMN height_min_meters REAL NOT NULL DEFAULT 0.0;
ALTER TABLE terrain_procgen_targets ADD COLUMN height_max_meters REAL NOT NULL DEFAULT 64.0;

ALTER TABLE terrain_procgen_region_state ADD COLUMN height_dirty INTEGER NOT NULL DEFAULT 1;
