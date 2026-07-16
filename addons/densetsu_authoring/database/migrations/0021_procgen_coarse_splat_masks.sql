ALTER TABLE terrain_procgen_targets ADD COLUMN emit_rock_splat INTEGER NOT NULL DEFAULT 0;
ALTER TABLE terrain_procgen_targets ADD COLUMN derived_rock_mask_path TEXT NOT NULL DEFAULT '';
ALTER TABLE terrain_procgen_targets ADD COLUMN derived_snow_mask_path TEXT NOT NULL DEFAULT '';
ALTER TABLE terrain_procgen_targets ADD COLUMN derived_shoreline_mask_path TEXT NOT NULL DEFAULT '';
ALTER TABLE terrain_procgen_targets ADD COLUMN derived_cliff_candidate_mask_path TEXT NOT NULL DEFAULT '';
