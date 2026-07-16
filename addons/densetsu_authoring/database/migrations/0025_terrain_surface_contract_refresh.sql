UPDATE terrain_surface_profiles
SET
	surface_category = 'coarse_floor',
	is_reserved = 0,
	is_active = 1,
	notes = 'Core coarse floor semantic surface. Saved splat ownership is expected here; wet and underwater nuance should come from linked surface families and derived masks.'
WHERE semantic_slot_key IN ('grass', 'dirt', 'sand');

UPDATE terrain_surface_profiles
SET
	surface_category = 'derived_overlay',
	is_active = 1,
	notes = 'Semantic surface kept for optional advanced use, but default terrain authoring should prefer overlays and derived masks over saved splat ownership here.'
WHERE semantic_slot_key IN ('rock', 'snow');

UPDATE terrain_surface_profiles
SET
	surface_category = 'legacy_transition',
	is_active = 1,
	notes = 'Legacy transition semantic surface. Prefer wet and underwater derived masks plus overlay families instead of expanding saved water-edge splat ownership.'
WHERE semantic_slot_key = 'water_edge';
