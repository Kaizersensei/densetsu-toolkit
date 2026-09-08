# Densetsu Toolkit

This repository distributes the public Densetsu editor toolchain. It is a detachment from our closed source game/engine.

Included, at various levels of completion, but working:

- Godot project
- Some example scenes showcasing addons
- All context tools except git workflows for security reasons 
- Sky system with calendar and weather
- A handful of new shaders and scripts to assist you in worldbuilding
- The Terrain3D expansion and integration layer (Requires Terrain3D)
- Scene authoring - Menu, dock, database (Requires Terrain3D and SQLite)
- Filesystem browser context menus for quick asset manipulation/creation without other apps
- Asset baking helpers
- "drop and spread" supporting single and multiple objects, bound to shift+pgdown
  
It's a lot to go into details, but if your work leans heavily into asset production, world building, kitbashing, texture/material/3D mesh edition, my toolkit avoids the following:

- constant switching between apps for minor corrections
- moving files around between exporter apps and Godot
- learning the workflows of several separate apps to do very little and very specific things with them
- spending too much time fixing small issues

You may (and likely will) find bugs. Might work with ongoing projects, but that is untested as of now. Always backup!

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

# Setup & Dependencies

The following addons are intentionally not vendored into this repository:

- `terrain_3d`
- `godot-sqlite`

## Recommended setup

To use the full feature set that depends on and integrates with Terrain3D and SQLite:

1. Install `terrain_3d` into `res://addons/terrain_3d`
https://github.com/TokisanGames/Terrain3D

2. Install `godot-sqlite` into `res://addons/godot-sqlite`
https://github.com/2shady4u/godot-sqlite

3. Restart the editor

## Missing dependency behavior

Toolkit startup does not require the external addons above.

- If `terrain_3d` is missing, Terrain3D-facing authoring actions remain visible but fail safely when used.
- If `godot-sqlite` is missing, authoring workspace startup still succeeds and database-backed operations report that SQLite support must be installed.
- Missing optional dependencies should not prevent editor boot, plugin parsing, or unrelated toolkit use.

# Data Safety Disclaimer

The **Densetsu Toolkit** is provided as-is and may perform operations that create, modify, move, convert, overwrite, or remove project files and associated data.

While reasonable efforts are made to ensure that toolkit operations are safe and predictable, **Retraissance, the Densetsu development team, and individual contributors cannot be held liable for data loss, file corruption, project damage, lost work, or other consequences resulting directly or indirectly from use of the toolkit.**

Use of the toolkit in a production environment **without version control and/or regular, independently maintained backups is strongly discouraged**.

Before using tools that perform batch processing, conversion, optimization, automated editing, file replacement, or other potentially destructive operations, users should ensure that:

* affected files are committed to a version-control system or otherwise recoverable;
* current backups exist and have been verified;
* important operations are tested on copies or non-critical project data first;
* irreversible operations and their consequences are understood before execution.

By using the Densetsu Toolkit, you accept responsibility for maintaining appropriate backups, versioning, and recovery procedures for your own projects and data.


## Final note

This is an ongoing work and an extracted slice of another project. You may encounter issues with functions
