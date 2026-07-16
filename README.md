# Densetsu Toolkit

This project is the public-safe Densetsu editor toolchain. It is a clean Godot project intended to boot in the editor as a new project with extended Godot functionality. Might work with ongoing projects, but that is untested as of now. Always backup!

## Included in stock v1

- `densetsu_tool_suite`
- `densetsu_geometry_obj_export`
- `project_audit`
- `densetsu_authoring`

The project also includes first-party dependency code required by those surfaces:

- `densetsu_texture_maps`
- `densetsu_autocliff`
- `densetsu_material_tracker`
- selected `engine3d/tools` and `engine3d/water` helper/runtime files
- minimal template, preset, authoring-data, and terrain seed assets required for first use

## External optional dependencies

The following addons are intentionally not vendored into this repository:

- `terrain_3d`
- `godot-sqlite`
- `Tree3D`
- `densetsu_selected_mesh_baker_native`

### Install order for optional Terrain3D and SQLite workflows

1. Install `terrain_3d` into `res://addons/terrain_3d`
2. Install `godot-sqlite` into `res://addons/godot-sqlite`
3. Restart the editor

## Missing dependency behavior

Toolkit startup does not require the external addons above.

- If `terrain_3d` is missing, Terrain3D-facing authoring actions remain visible but fail safely when used.
- If `godot-sqlite` is missing, authoring workspace startup still succeeds and database-backed operations report that SQLite support must be installed.
- Missing optional dependencies should not prevent editor boot, plugin parsing, or unrelated toolkit use.

## Intentionally excluded from stock v1

The extraction prunes source-project-coupled surfaces that are not appropriate for the public stock toolkit:

- internal release and publish flows
- private-source git and remote automation helpers
- engine-project-specific build pipelines
- large engine-only content families not required for toolkit function
- third-party and native addons listed above

## Validation target

This extracted project is the validation target for toolkit boot health. The source engine project contains additional private/runtime dependencies and is not used as the acceptance gate for stock toolkit startup.
