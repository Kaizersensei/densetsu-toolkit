# Dependency Inventory

## Included first-party modules

- `addons/densetsu_tool_suite`
- `addons/densetsu_geometry_obj_export`
- `addons/project_audit`
- `addons/densetsu_authoring`
- `addons/densetsu_texture_maps`
- `addons/densetsu_autocliff`
- `addons/densetsu_material_tracker`
- `engine3d/tools` selected helper scripts required by retained toolkit surfaces
- `engine3d/water` helper/runtime subtree required by retained toolkit surfaces
- `assets/materials/templates`
- `data/authoring`
- `temp/autocliff_presets`
- minimal terrain seed textures under `assets/textures/Densetsu/terrain/base`

## Excluded third-party and native dependencies

- `terrain_3d`
- `godot-sqlite`
- `Tree3D`
- `densetsu_selected_mesh_baker_native`

These remain documented external dependencies. They are not shipped in this repository.

## Pruned project-coupled surfaces

- in-editor internal release publishing helpers
- private git pull automation helpers
- engine-project-specific animation rebuild flows
- engine-project-specific map optimization flows
- private-source build/export helper scripts
- large project-only asset families not required by the retained surfaces

## Optional hooks that remain

- Authoring can detect and use `terrain_3d` when installed.
- Authoring can detect and use `godot-sqlite` when installed.
- Terrain-facing menu items may stay visible even when external addons are absent, but they should fail with a clear install instruction instead of breaking editor startup.
