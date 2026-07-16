ALTER TABLE scatter_mesh_profiles ADD COLUMN horizontal_jitter_m REAL NOT NULL DEFAULT 0.0;
ALTER TABLE scatter_mesh_profiles ADD COLUMN vertical_jitter_m REAL NOT NULL DEFAULT 0.0;
ALTER TABLE scatter_mesh_profiles ADD COLUMN pitch_jitter_degrees REAL NOT NULL DEFAULT 0.0;
ALTER TABLE scatter_mesh_profiles ADD COLUMN yaw_jitter_degrees REAL NOT NULL DEFAULT 15.0;
ALTER TABLE scatter_mesh_profiles ADD COLUMN roll_jitter_degrees REAL NOT NULL DEFAULT 0.0;
