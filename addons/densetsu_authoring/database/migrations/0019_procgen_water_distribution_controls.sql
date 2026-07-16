ALTER TABLE terrain_procgen_targets ADD COLUMN water_edge_max_slope REAL NOT NULL DEFAULT 32.0;
ALTER TABLE terrain_procgen_targets ADD COLUMN underwater_rock_mix REAL NOT NULL DEFAULT 0.15;
