@tool
extends RefCounted

const SIDE_TOP := "top"
const SIDE_BOTTOM := "bottom"
const SIDE_FRONT := "front"
const SIDE_BACK := "back"
const SIDE_LEFT := "left"
const SIDE_RIGHT := "right"

const SIDE_LABELS := {
	SIDE_TOP: "Top",
	SIDE_BOTTOM: "Bottom",
	SIDE_FRONT: "Front",
	SIDE_BACK: "Back",
	SIDE_LEFT: "Left",
	SIDE_RIGHT: "Right",
}

const VISIBILITY_MIN := "min"
const VISIBILITY_MAX := "max"
const MIN_IMAGE_SIZE := 16
const MAX_IMAGE_SIZE := 8192
const RASTER_EPSILON := 0.000001


func build_heightmap_plan_for_selection(editor_iface: EditorInterface, projection_side: String, image_width: int, image_height: int, invert_depth: bool) -> Dictionary:
	if editor_iface == null:
		return {"ok": false, "error": "EditorInterface unavailable."}
	var resolved := _resolve_selected_target(editor_iface)
	if not bool(resolved.get("ok", false)):
		return resolved
	var source_node: MeshInstance3D = resolved.get("source_node", null)
	var source_mesh: Mesh = resolved.get("source_mesh", null)
	if source_node == null or source_mesh == null:
		return {"ok": false, "error": "Selected target has no mesh resource."}
	var side := projection_side.strip_edges().to_lower()
	var projection := _projection_config(side)
	if not bool(projection.get("ok", false)):
		return projection
	var clamped_width := clampi(image_width, MIN_IMAGE_SIZE, MAX_IMAGE_SIZE)
	var clamped_height := clampi(image_height, MIN_IMAGE_SIZE, MAX_IMAGE_SIZE)
	var output_info := _resolve_output_info(source_mesh, side, clamped_width, clamped_height)
	if not bool(output_info.get("ok", false)):
		return output_info
	return _build_heightmap_plan(source_node, source_mesh, side, clamped_width, clamped_height, invert_depth, projection, output_info)


func commit_heightmap_plan(plan: Dictionary) -> Dictionary:
	if not bool(plan.get("ok", false)):
		return {"ok": false, "error": "Cannot commit an invalid heightmap plan."}
	var image_any: Variant = plan.get("image", null)
	if not (image_any is Image):
		return {"ok": false, "error": "Preview image is missing from the heightmap plan."}
	var image: Image = image_any
	if image.is_empty():
		return {"ok": false, "error": "Preview image is empty."}
	var output_root_dir := str(plan.get("output_root_dir", "")).strip_edges()
	var output_path := str(plan.get("output_path", "")).strip_edges()
	if output_root_dir.is_empty() or output_path.is_empty():
		return {"ok": false, "error": "Output path is missing from the heightmap plan."}
	var ensure_error := _ensure_directory(output_root_dir)
	if not ensure_error.is_empty():
		return {"ok": false, "error": ensure_error}
	var save_error := image.save_png(output_path)
	if save_error != OK:
		return {"ok": false, "error": "Failed to save heightmap %s: %s" % [output_path, error_string(save_error)]}
	return {
		"ok": true,
		"source_label": str(plan.get("source_label", "")),
		"projection_side": str(plan.get("projection_side", "")),
		"image_width": int(plan.get("image_width", 0)),
		"image_height": int(plan.get("image_height", 0)),
		"output_path": output_path,
		"output_root_dir": output_root_dir,
		"coverage_pixels": int(plan.get("coverage_pixels", 0)),
		"coverage_percent": float(plan.get("coverage_percent", 0.0)),
		"triangle_count": int(plan.get("triangle_count", 0)),
	}


func _resolve_selected_target(editor_iface: EditorInterface) -> Dictionary:
	var selection := editor_iface.get_selection()
	if selection == null:
		return {"ok": false, "error": "Editor selection is unavailable."}
	var selected_nodes := selection.get_selected_nodes()
	if selected_nodes.is_empty():
		return {"ok": false, "error": "Select one mesh-bearing scene node first."}
	if selected_nodes.size() > 1:
		return {"ok": false, "error": "Select exactly one mesh-bearing scene node for heightmap generation."}
	var selected := selected_nodes[0]
	if selected is MeshInstance3D:
		var mesh_instance := selected as MeshInstance3D
		if mesh_instance.mesh == null:
			return {"ok": false, "error": "Selected MeshInstance3D has no mesh resource."}
		return {
			"ok": true,
			"source_node": mesh_instance,
			"source_mesh": mesh_instance.mesh,
			"selected_node": selected,
		}
	if not (selected is Node3D):
		return {"ok": false, "error": "Select a MeshInstance3D or a Node3D that contains exactly one MeshInstance3D."}
	var mesh_nodes := _collect_mesh_descendants(selected)
	if mesh_nodes.is_empty():
		return {"ok": false, "error": "Selected Node3D does not contain a MeshInstance3D descendant."}
	if mesh_nodes.size() > 1:
		return {"ok": false, "error": "Selected Node3D contains multiple MeshInstance3D descendants. Select the mesh node directly for heightmap generation."}
	var mesh_instance := mesh_nodes[0]
	if mesh_instance.mesh == null:
		return {"ok": false, "error": "Resolved MeshInstance3D has no mesh resource."}
	return {
		"ok": true,
		"source_node": mesh_instance,
		"source_mesh": mesh_instance.mesh,
		"selected_node": selected,
	}


func _collect_mesh_descendants(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root == null:
		return out
	for child in root.get_children():
		if child is MeshInstance3D:
			out.append(child as MeshInstance3D)
		out.append_array(_collect_mesh_descendants(child))
	return out


func _projection_config(side: String) -> Dictionary:
	match side:
		SIDE_TOP:
			return {
				"ok": true,
				"side": side,
				"label": SIDE_LABELS.get(side, side),
				"u_axis": Vector3.RIGHT,
				"v_axis": Vector3.BACK,
				"depth_axis": Vector3.UP,
				"visibility_mode": VISIBILITY_MAX,
			}
		SIDE_BOTTOM:
			return {
				"ok": true,
				"side": side,
				"label": SIDE_LABELS.get(side, side),
				"u_axis": Vector3.RIGHT,
				"v_axis": Vector3.FORWARD,
				"depth_axis": Vector3.UP,
				"visibility_mode": VISIBILITY_MIN,
			}
		SIDE_FRONT:
			return {
				"ok": true,
				"side": side,
				"label": SIDE_LABELS.get(side, side),
				"u_axis": Vector3.RIGHT,
				"v_axis": Vector3.UP,
				"depth_axis": Vector3.BACK,
				"visibility_mode": VISIBILITY_MIN,
			}
		SIDE_BACK:
			return {
				"ok": true,
				"side": side,
				"label": SIDE_LABELS.get(side, side),
				"u_axis": Vector3.LEFT,
				"v_axis": Vector3.UP,
				"depth_axis": Vector3.BACK,
				"visibility_mode": VISIBILITY_MAX,
			}
		SIDE_LEFT:
			return {
				"ok": true,
				"side": side,
				"label": SIDE_LABELS.get(side, side),
				"u_axis": Vector3.BACK,
				"v_axis": Vector3.UP,
				"depth_axis": Vector3.RIGHT,
				"visibility_mode": VISIBILITY_MIN,
			}
		SIDE_RIGHT:
			return {
				"ok": true,
				"side": side,
				"label": SIDE_LABELS.get(side, side),
				"u_axis": Vector3.FORWARD,
				"v_axis": Vector3.UP,
				"depth_axis": Vector3.RIGHT,
				"visibility_mode": VISIBILITY_MAX,
			}
	return {"ok": false, "error": "Unsupported projection side: %s" % side}


func _resolve_output_info(source_mesh: Mesh, side: String, image_width: int, image_height: int) -> Dictionary:
	if source_mesh == null:
		return {"ok": false, "error": "Source mesh is missing."}
	var source_path := str(source_mesh.resource_path).strip_edges()
	if source_path.is_empty():
		return {"ok": false, "error": "Source mesh must come from a saved resource file so an asset-local heightmap folder can be derived."}
	if not source_path.begins_with("res://"):
		return {"ok": false, "error": "Source mesh path must live under res://. Got: %s" % source_path}
	var asset_dir := source_path.get_base_dir()
	var asset_base := source_path.get_file().get_basename()
	if asset_dir.is_empty() or asset_base.is_empty():
		return {"ok": false, "error": "Could not derive an asset-local output folder from %s." % source_path}
	var output_root_dir := asset_dir.path_join("%s_heightmaps" % asset_base)
	var file_stem := "%s_%dx%d" % [side, image_width, image_height]
	var output_path := _next_output_path(output_root_dir, file_stem, "png")
	return {
		"ok": true,
		"source_path": source_path,
		"asset_dir": asset_dir,
		"asset_base": asset_base,
		"output_root_dir": output_root_dir,
		"output_path": output_path,
	}


func _next_output_path(output_root_dir: String, file_stem: String, extension: String) -> String:
	var candidate := output_root_dir.path_join("%s.%s" % [file_stem, extension])
	if not ResourceLoader.exists(candidate) and not FileAccess.file_exists(candidate):
		return candidate
	var suffix := 1
	while suffix < 10000:
		var numbered := output_root_dir.path_join("%s_%03d.%s" % [file_stem, suffix, extension])
		if not ResourceLoader.exists(numbered) and not FileAccess.file_exists(numbered):
			return numbered
		suffix += 1
	return output_root_dir.path_join("%s_%s.%s" % [file_stem, Time.get_datetime_string_from_system(false, true).replace(":", "-"), extension])


func _build_heightmap_plan(source_node: MeshInstance3D, source_mesh: Mesh, side: String, image_width: int, image_height: int, invert_depth: bool, projection: Dictionary, output_info: Dictionary) -> Dictionary:
	var projected := _collect_projected_triangles(source_node, source_mesh, projection)
	if not bool(projected.get("ok", false)):
		return projected
	var raster := _rasterize_depth(projected, image_width, image_height, invert_depth)
	if not bool(raster.get("ok", false)):
		return raster
	var coverage_pixels := int(raster.get("coverage_pixels", 0))
	var total_pixels := maxi(1, image_width * image_height)
	var coverage_percent := (float(coverage_pixels) / float(total_pixels)) * 100.0
	var triangle_count := int(projected.get("triangle_count", 0))
	var skipped_surfaces := int(projected.get("skipped_surfaces", 0))
	var bounds_u_min := float(projected.get("u_min", 0.0))
	var bounds_u_max := float(projected.get("u_max", 0.0))
	var bounds_v_min := float(projected.get("v_min", 0.0))
	var bounds_v_max := float(projected.get("v_max", 0.0))
	var depth_min := float(projected.get("depth_min", 0.0))
	var depth_max := float(projected.get("depth_max", 0.0))
	var source_label := "%s (%s)" % [source_node.name, source_mesh.resource_path]
	var summary_lines := PackedStringArray()
	summary_lines.append("Mesh Heightmap Preview")
	summary_lines.append("")
	summary_lines.append("Source Mesh: %s" % source_label)
	summary_lines.append("Projection Side: %s" % str(projection.get("label", side)))
	summary_lines.append("Output Size: %dx%d" % [image_width, image_height])
	summary_lines.append("Invert Depth: %s" % ("Yes" if invert_depth else "No"))
	summary_lines.append("Triangle Count: %d" % triangle_count)
	summary_lines.append("Skipped Non-triangle Surfaces: %d" % skipped_surfaces)
	summary_lines.append("Coverage: %d / %d pixels (%.2f%%)" % [coverage_pixels, total_pixels, coverage_percent])
	summary_lines.append("Projection U Bounds: %.3f .. %.3f" % [bounds_u_min, bounds_u_max])
	summary_lines.append("Projection V Bounds: %.3f .. %.3f" % [bounds_v_min, bounds_v_max])
	summary_lines.append("Depth Bounds: %.3f .. %.3f" % [depth_min, depth_max])
	summary_lines.append("Output Path: %s" % str(output_info.get("output_path", "")))
	summary_lines.append("")
	summary_lines.append("Projection uses an orthographic software depth buffer over the selected mesh instance's current scene transform.")
	return {
		"ok": true,
		"source_node": source_node,
		"source_mesh": source_mesh,
		"source_label": source_label,
		"projection_side": side,
		"projection_label": str(projection.get("label", side)),
		"image_width": image_width,
		"image_height": image_height,
		"invert_depth": invert_depth,
		"triangle_count": triangle_count,
		"skipped_surfaces": skipped_surfaces,
		"coverage_pixels": coverage_pixels,
		"coverage_percent": coverage_percent,
		"u_min": bounds_u_min,
		"u_max": bounds_u_max,
		"v_min": bounds_v_min,
		"v_max": bounds_v_max,
		"depth_min": depth_min,
		"depth_max": depth_max,
		"output_root_dir": str(output_info.get("output_root_dir", "")),
		"output_path": str(output_info.get("output_path", "")),
		"summary_lines": summary_lines,
		"image": raster.get("image", null),
	}


func _collect_projected_triangles(source_node: MeshInstance3D, source_mesh: Mesh, projection: Dictionary) -> Dictionary:
	if source_node == null or source_mesh == null:
		return {"ok": false, "error": "Source mesh selection is no longer valid."}
	var u_axis: Vector3 = projection.get("u_axis", Vector3.RIGHT)
	var v_axis: Vector3 = projection.get("v_axis", Vector3.UP)
	var depth_axis: Vector3 = projection.get("depth_axis", Vector3.FORWARD)
	var global_transform := source_node.global_transform
	var triangles: Array = []
	var triangle_count := 0
	var skipped_surfaces := 0
	var u_min := INF
	var u_max := -INF
	var v_min := INF
	var v_max := -INF
	var depth_min := INF
	var depth_max := -INF
	for surface_index in source_mesh.get_surface_count():
		if source_mesh.surface_get_primitive_type(surface_index) != Mesh.PRIMITIVE_TRIANGLES:
			skipped_surfaces += 1
			continue
		var arrays: Array = source_mesh.surface_get_arrays(surface_index)
		if arrays.size() <= Mesh.ARRAY_VERTEX:
			continue
		var vertices_any: Variant = arrays[Mesh.ARRAY_VERTEX]
		if not (vertices_any is PackedVector3Array):
			continue
		var vertices: PackedVector3Array = vertices_any
		if vertices.is_empty():
			continue
		var indices: PackedInt32Array = PackedInt32Array()
		if arrays.size() > Mesh.ARRAY_INDEX:
			var indices_any: Variant = arrays[Mesh.ARRAY_INDEX]
			if indices_any is PackedInt32Array:
				indices = indices_any
		if indices.is_empty():
			var sequential := PackedInt32Array()
			sequential.resize(vertices.size())
			for i in vertices.size():
				sequential[i] = i
			indices = sequential
		var index_count := indices.size() - (indices.size() % 3)
		var transformed_cache: Dictionary = {}
		for tri_index in range(0, index_count, 3):
			var i0 := indices[tri_index]
			var i1 := indices[tri_index + 1]
			var i2 := indices[tri_index + 2]
			if i0 < 0 or i1 < 0 or i2 < 0:
				continue
			if i0 >= vertices.size() or i1 >= vertices.size() or i2 >= vertices.size():
				continue
			var p0: Vector3 = _get_transformed_vertex(global_transform, vertices, i0, transformed_cache)
			var p1: Vector3 = _get_transformed_vertex(global_transform, vertices, i1, transformed_cache)
			var p2: Vector3 = _get_transformed_vertex(global_transform, vertices, i2, transformed_cache)
			var tri := PackedFloat32Array([
				p0.dot(u_axis), p0.dot(v_axis), p0.dot(depth_axis),
				p1.dot(u_axis), p1.dot(v_axis), p1.dot(depth_axis),
				p2.dot(u_axis), p2.dot(v_axis), p2.dot(depth_axis),
			])
			triangles.append(tri)
			triangle_count += 1
			u_min = minf(u_min, minf(tri[0], minf(tri[3], tri[6])))
			u_max = maxf(u_max, maxf(tri[0], maxf(tri[3], tri[6])))
			v_min = minf(v_min, minf(tri[1], minf(tri[4], tri[7])))
			v_max = maxf(v_max, maxf(tri[1], maxf(tri[4], tri[7])))
			depth_min = minf(depth_min, minf(tri[2], minf(tri[5], tri[8])))
			depth_max = maxf(depth_max, maxf(tri[2], maxf(tri[5], tri[8])))
	if triangle_count <= 0:
		return {"ok": false, "error": "No triangle surfaces were found on the selected mesh."}
	if not is_finite(u_min) or not is_finite(u_max) or not is_finite(v_min) or not is_finite(v_max) or not is_finite(depth_min) or not is_finite(depth_max):
		return {"ok": false, "error": "Projected mesh bounds are invalid."}
	if is_equal_approx(u_min, u_max):
		u_min -= 0.5
		u_max += 0.5
	if is_equal_approx(v_min, v_max):
		v_min -= 0.5
		v_max += 0.5
	if is_equal_approx(depth_min, depth_max):
		depth_min -= 0.5
		depth_max += 0.5
	return {
		"ok": true,
		"triangles": triangles,
		"triangle_count": triangle_count,
		"skipped_surfaces": skipped_surfaces,
		"u_min": u_min,
		"u_max": u_max,
		"v_min": v_min,
		"v_max": v_max,
		"depth_min": depth_min,
		"depth_max": depth_max,
		"visibility_mode": str(projection.get("visibility_mode", VISIBILITY_MAX)),
	}


func _get_transformed_vertex(global_transform: Transform3D, vertices: PackedVector3Array, index: int, cache: Dictionary) -> Vector3:
	if cache.has(index):
		return cache[index]
	var transformed: Vector3 = global_transform * vertices[index]
	cache[index] = transformed
	return transformed


func _rasterize_depth(projected: Dictionary, image_width: int, image_height: int, invert_depth: bool) -> Dictionary:
	var triangles: Array = projected.get("triangles", [])
	if triangles.is_empty():
		return {"ok": false, "error": "No projected triangles were available for rasterization."}
	var u_min := float(projected.get("u_min", 0.0))
	var u_max := float(projected.get("u_max", 1.0))
	var v_min := float(projected.get("v_min", 0.0))
	var v_max := float(projected.get("v_max", 1.0))
	var depth_min := float(projected.get("depth_min", 0.0))
	var depth_max := float(projected.get("depth_max", 1.0))
	var visibility_mode := str(projected.get("visibility_mode", VISIBILITY_MAX))
	var total := image_width * image_height
	var depth_buffer := PackedFloat32Array()
	depth_buffer.resize(total)
	var coverage := PackedByteArray()
	coverage.resize(total)
	var initial_depth := -INF if visibility_mode == VISIBILITY_MAX else INF
	for i in total:
		depth_buffer[i] = initial_depth
		coverage[i] = 0
	var u_span := maxf(u_max - u_min, RASTER_EPSILON)
	var v_span := maxf(v_max - v_min, RASTER_EPSILON)
	for tri_any in triangles:
		if not (tri_any is PackedFloat32Array):
			continue
		var tri: PackedFloat32Array = tri_any
		if tri.size() < 9:
			continue
		var a := Vector2(_u_to_pixel(tri[0], u_min, u_span, image_width), _v_to_pixel(tri[1], v_min, v_span, image_height))
		var b := Vector2(_u_to_pixel(tri[3], u_min, u_span, image_width), _v_to_pixel(tri[4], v_min, v_span, image_height))
		var c := Vector2(_u_to_pixel(tri[6], u_min, u_span, image_width), _v_to_pixel(tri[7], v_min, v_span, image_height))
		var area := _edge(a, b, c)
		if absf(area) <= RASTER_EPSILON:
			continue
		var min_x := clampi(int(floor(minf(a.x, minf(b.x, c.x)))), 0, image_width - 1)
		var max_x := clampi(int(ceil(maxf(a.x, maxf(b.x, c.x)))), 0, image_width - 1)
		var min_y := clampi(int(floor(minf(a.y, minf(b.y, c.y)))), 0, image_height - 1)
		var max_y := clampi(int(ceil(maxf(a.y, maxf(b.y, c.y)))), 0, image_height - 1)
		for y in range(min_y, max_y + 1):
			for x in range(min_x, max_x + 1):
				var sample := Vector2(float(x) + 0.5, float(y) + 0.5)
				var w0 := _edge(b, c, sample) / area
				var w1 := _edge(c, a, sample) / area
				var w2 := _edge(a, b, sample) / area
				if w0 < -RASTER_EPSILON or w1 < -RASTER_EPSILON or w2 < -RASTER_EPSILON:
					continue
				var depth_value := (tri[2] * w0) + (tri[5] * w1) + (tri[8] * w2)
				var pixel_index := (y * image_width) + x
				if coverage[pixel_index] == 0 or _is_closer_depth(depth_value, depth_buffer[pixel_index], visibility_mode):
					depth_buffer[pixel_index] = depth_value
					coverage[pixel_index] = 1
	var bytes := PackedByteArray()
	bytes.resize(total * 4)
	var coverage_pixels := 0
	for pixel_index in total:
		var color_value := 0.0
		if coverage[pixel_index] != 0:
			coverage_pixels += 1
			var normalized := _inverse_lerp(depth_min, depth_max, depth_buffer[pixel_index])
			color_value = normalized if visibility_mode == VISIBILITY_MAX else (1.0 - normalized)
			if invert_depth:
				color_value = 1.0 - color_value
			color_value = clampf(color_value, 0.0, 1.0)
		var byte_value := int(round(color_value * 255.0))
		var byte_index := pixel_index * 4
		bytes[byte_index] = byte_value
		bytes[byte_index + 1] = byte_value
		bytes[byte_index + 2] = byte_value
		bytes[byte_index + 3] = 255
	if coverage_pixels <= 0:
		return {"ok": false, "error": "The selected projection side does not cover any raster pixels."}
	var image := Image.create_from_data(image_width, image_height, false, Image.FORMAT_RGBA8, bytes)
	if image == null or image.is_empty():
		return {"ok": false, "error": "Failed to build the heightmap image from raster data."}
	return {
		"ok": true,
		"image": image,
		"coverage_pixels": coverage_pixels,
	}


func _u_to_pixel(value: float, min_value: float, span: float, image_width: int) -> float:
	if image_width <= 1:
		return 0.0
	return ((value - min_value) / span) * float(image_width - 1)


func _v_to_pixel(value: float, min_value: float, span: float, image_height: int) -> float:
	if image_height <= 1:
		return 0.0
	return (1.0 - ((value - min_value) / span)) * float(image_height - 1)


func _edge(a: Vector2, b: Vector2, c: Vector2) -> float:
	return ((c.x - a.x) * (b.y - a.y)) - ((c.y - a.y) * (b.x - a.x))


func _is_closer_depth(candidate: float, current: float, visibility_mode: String) -> bool:
	if visibility_mode == VISIBILITY_MAX:
		return candidate > current
	return candidate < current


func _inverse_lerp(a: float, b: float, value: float) -> float:
	var denom := b - a
	if absf(denom) <= RASTER_EPSILON:
		return 0.0
	return (value - a) / denom


func _ensure_directory(path: String) -> String:
	if path.is_empty():
		return "Output directory path is empty."
	var absolute := ProjectSettings.globalize_path(path)
	if DirAccess.dir_exists_absolute(absolute):
		return ""
	var error := DirAccess.make_dir_recursive_absolute(absolute)
	if error != OK:
		return "Failed to create output directory %s: %s" % [path, error_string(error)]
	return ""
