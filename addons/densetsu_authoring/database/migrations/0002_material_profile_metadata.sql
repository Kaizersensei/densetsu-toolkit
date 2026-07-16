ALTER TABLE material_profiles ADD COLUMN resource_path TEXT NOT NULL DEFAULT '';
ALTER TABLE material_profiles ADD COLUMN class_name TEXT NOT NULL DEFAULT '';
ALTER TABLE material_profiles ADD COLUMN is_builtin INTEGER NOT NULL DEFAULT 0;
ALTER TABLE material_profiles ADD COLUMN last_usage_count INTEGER NOT NULL DEFAULT 0;
ALTER TABLE material_profiles ADD COLUMN source_scene_path TEXT NOT NULL DEFAULT '';
