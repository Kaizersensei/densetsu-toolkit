@tool
extends RefCounted
class_name EnvironmentControlMapBaker

const DEFAULT_CLEAR := Color(1.0, 0.0, 0.0, 0.0)
const CONTROL_MAP_SCRIPT := preload("res://engine3d/environment/EnvironmentControlMap3D.gd")


func create_default_config_for_root(root: Node3D, resolution: Vector2i = Vector2i(1024, 1024)) -> Resource:
	var config: Resource = CONTROL_MAP_SCRIPT.new()
	config.bake_resolution = Vector2i(maxi(1, resolution.x), maxi(1, resolution.y))
	var bounds: AABB = _compute_world_bounds(root)
	config.world_bounds_origin = bounds.position
	config.world_bounds_size = bounds.size
	return config


func bake_to_files(root: Node3D, config: Resource, output_png_path: String, output_resource_path: String = "") -> Dictionary:
	if root == null:
		return {"ok": false, "error": "Root node is null."}
	if config == null:
		return {"ok": false, "error": "EnvironmentControlMap3D is null."}
	var baked := bake_image(root, config)
	if not bool(baked.get("ok", false)):
		return baked
	var image: Image = baked.get("image", null)
	if image == null:
		return {"ok": false, "error": "Bake image is null."}
	var png_dir := output_png_path.get_base_dir()
	var dir_error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(png_dir))
	if dir_error != OK and dir_error != ERR_ALREADY_EXISTS:
		return {"ok": false, "error": "Failed to create output directory %s: %s" % [png_dir, error_string(dir_error)]}
	var save_error := image.save_png(output_png_path)
	if save_error != OK:
		return {"ok": false, "error": "Failed to save control map PNG to %s: %s" % [output_png_path, error_string(save_error)]}
	ResourceLoader.load(output_png_path)
	var tex: Texture2D = load(output_png_path) as Texture2D
	config.control_texture = tex
	var resource_path := output_resource_path
	if resource_path.is_empty():
		resource_path = "%s.tres" % output_png_path.get_basename()
	var res_error := ResourceSaver.save(config, resource_path)
	if res_error != OK:
		return {
			"ok": false,
			"error": "Failed to save control map resource to %s: %s" % [resource_path, error_string(res_error)],
			"image_path": output_png_path,
		}
	return {
		"ok": true,
		"image_path": output_png_path,
		"resource_path": resource_path,
		"resolution": config.get_safe_bake_resolution(),
	}


func bake_image(root: Node3D, config: Resource) -> Dictionary:
	if root == null:
		return {"ok": false, "error": "Root node is null."}
	if config == null:
		return {"ok": false, "error": "EnvironmentControlMap3D is null."}
	var world := root.get_world_3d()
	if world == null:
		return {"ok": false, "error": "Root node has no World3D."}
	var space_state := world.direct_space_state
	if space_state == null:
		return {"ok": false, "error": "Root node has no direct space state."}
	var resolution: Vector2i = config.call("get_safe_bake_resolution")
	var image := Image.create(resolution.x, resolution.y, false, Image.FORMAT_RGBA8)
	var bounds_min: Vector3 = config.world_bounds_origin
	var bounds_max: Vector3 = config.call("get_world_max")
	var bounds_size := Vector3(maxf(config.world_bounds_size.x, 0.001), maxf(config.world_bounds_size.y, 0.001), maxf(config.world_bounds_size.z, 0.001))
	var raw_weights: Array = []
	raw_weights.resize(resolution.x * resolution.y)

	for y in range(resolution.y):
		for x in range(resolution.x):
			var uv := Vector2(
				(float(x) + 0.5) / float(resolution.x),
				(float(y) + 0.5) / float(resolution.y)
			)
			var world_x := lerpf(bounds_min.x, bounds_max.x, uv.x)
			var world_z := lerpf(bounds_min.z, bounds_max.z, uv.y)
			var from := Vector3(world_x, bounds_max.y + 0.5, world_z)
			var to := Vector3(world_x, bounds_min.y - 0.5, world_z)
			var query := PhysicsRayQueryParameters3D.create(from, to, config.collision_mask)
			query.collide_with_areas = false
			query.collide_with_bodies = true
			var hit := space_state.intersect_ray(query)
			var color := DEFAULT_CLEAR
			if not hit.is_empty():
				var position_any: Variant = hit.get("position", Vector3.ZERO)
				var normal_any: Variant = hit.get("normal", Vector3.UP)
				if position_any is Vector3 and normal_any is Vector3:
					var position: Vector3 = position_any
					var normal: Vector3 = (normal_any as Vector3).normalized()
					color = _compute_weights_from_hit(config, position, normal, bounds_min, bounds_size)
			raw_weights[y * resolution.x + x] = color
	_apply_blend_skirt(raw_weights, resolution, config)
	for y in range(resolution.y):
		for x in range(resolution.x):
			image.set_pixel(x, y, raw_weights[y * resolution.x + x])
	return {"ok": true, "image": image}


func _compute_weights_from_hit(config: Resource, position: Vector3, normal: Vector3, bounds_min: Vector3, bounds_size: Vector3) -> Color:
	var slope_angle := rad_to_deg(acos(clampf(absf(normal.y), 0.0, 1.0)))
	var slope_mask: float = smoothstep(config.slope_start_degrees, maxf(config.slope_end_degrees, config.slope_start_degrees + 0.001), slope_angle) * config.slope_channel_strength
	var height_normalized := clampf((position.y - bounds_min.y) / maxf(bounds_size.y, 0.001), 0.0, 1.0)
	var height_mask: float = smoothstep(config.height_start_normalized, maxf(config.height_end_normalized, config.height_start_normalized + 0.001), height_normalized) * config.height_channel_strength
	var cover_mask: float = smoothstep(config.cover_upward_min_dot, maxf(config.cover_upward_max_dot, config.cover_upward_min_dot + 0.001), clampf(normal.y, -1.0, 1.0)) * config.cover_channel_strength
	var blue := clampf(height_mask, 0.0, 1.0)
	var green := clampf(slope_mask * (1.0 - blue), 0.0, 1.0)
	var alpha := clampf(cover_mask * (1.0 - green), 0.0, 1.0)
	var red := clampf(1.0 - maxf(green, maxf(blue, alpha)), 0.0, 1.0)
	return _normalize_color(Color(red, green, blue, alpha))


func _apply_blend_skirt(raw_weights: Array, resolution: Vector2i, config: Resource) -> void:
	var texel_world := maxf(config.world_bounds_size.x / float(maxi(resolution.x, 1)), config.world_bounds_size.z / float(maxi(resolution.y, 1)))
	var blur_radius := int(round(config.blend_skirt_world / maxf(texel_world, 0.001)))
	if blur_radius <= 0:
		for i in range(raw_weights.size()):
			raw_weights[i] = _normalize_color(raw_weights[i])
		return
	var blurred := raw_weights.duplicate()
	for y in range(resolution.y):
		for x in range(resolution.x):
			var accum := Vector4(0.0, 0.0, 0.0, 0.0)
			var samples := 0.0
			for oy in range(-blur_radius, blur_radius + 1):
				var sy := clampi(y + oy, 0, resolution.y - 1)
				for ox in range(-blur_radius, blur_radius + 1):
					var sx := clampi(x + ox, 0, resolution.x - 1)
					var sample: Color = raw_weights[sy * resolution.x + sx]
					accum += Vector4(sample.r, sample.g, sample.b, sample.a)
					samples += 1.0
			if samples <= 0.0:
				continue
			var averaged := Color(accum.x / samples, accum.y / samples, accum.z / samples, accum.w / samples)
			blurred[y * resolution.x + x] = _normalize_color(averaged)
	for i in range(raw_weights.size()):
		raw_weights[i] = blurred[i]


func _normalize_color(color: Color) -> Color:
	var sum := color.r + color.g + color.b + color.a
	if sum <= 0.00001:
		return DEFAULT_CLEAR
	return Color(color.r / sum, color.g / sum, color.b / sum, color.a / sum)


func _compute_world_bounds(root: Node3D) -> AABB:
	var found := false
	var root_origin: Vector3 = root.global_position if root.is_inside_tree() else root.transform.origin
	var bounds := AABB(root_origin - Vector3(50.0, 10.0, 50.0), Vector3(100.0, 20.0, 100.0))
	var geometries: Array[GeometryInstance3D] = []
	_collect_geometry_nodes(root, geometries)
	for geometry in geometries:
		if not geometry.has_method("get_aabb"):
			continue
		var local_aabb_any: Variant = geometry.call("get_aabb")
		if not (local_aabb_any is AABB):
			continue
		var local_aabb: AABB = local_aabb_any
		var geometry_transform: Transform3D = geometry.global_transform if geometry.is_inside_tree() else geometry.transform
		var world_aabb := _transform_aabb(geometry_transform, local_aabb)
		if not found:
			bounds = world_aabb
			found = true
		else:
			bounds = bounds.merge(world_aabb)
	if not found:
		return bounds
	if bounds.size.y < 1.0:
		bounds.size.y = 1.0
	return bounds


func _collect_geometry_nodes(node: Node, out: Array[GeometryInstance3D]) -> void:
	if node is GeometryInstance3D:
		out.append(node as GeometryInstance3D)
	for child in node.get_children():
		_collect_geometry_nodes(child, out)


func _transform_aabb(transform: Transform3D, aabb: AABB) -> AABB:
	var corners := [
		aabb.position,
		aabb.position + Vector3(aabb.size.x, 0.0, 0.0),
		aabb.position + Vector3(0.0, aabb.size.y, 0.0),
		aabb.position + Vector3(0.0, 0.0, aabb.size.z),
		aabb.position + Vector3(aabb.size.x, aabb.size.y, 0.0),
		aabb.position + Vector3(aabb.size.x, 0.0, aabb.size.z),
		aabb.position + Vector3(0.0, aabb.size.y, aabb.size.z),
		aabb.position + aabb.size,
	]
	var first: Vector3 = transform * corners[0]
	var min_v := first
	var max_v := first
	for idx in range(1, corners.size()):
		var p: Vector3 = transform * corners[idx]
		min_v = min_v.min(p)
		max_v = max_v.max(p)
	return AABB(min_v, max_v - min_v)
