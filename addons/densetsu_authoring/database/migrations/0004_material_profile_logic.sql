ALTER TABLE material_profiles ADD COLUMN logic_family TEXT NOT NULL DEFAULT 'other';
ALTER TABLE material_profiles ADD COLUMN logic_key TEXT NOT NULL DEFAULT '';
ALTER TABLE material_profiles ADD COLUMN logic_label TEXT NOT NULL DEFAULT '';
ALTER TABLE material_profiles ADD COLUMN shader_path TEXT NOT NULL DEFAULT '';
