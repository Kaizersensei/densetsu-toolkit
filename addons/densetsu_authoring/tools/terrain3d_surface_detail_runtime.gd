@tool
extends Node3D

## Project-owned Terrain3D transient surface-detail runtime scaffold.
## This is the base for real-time grass cards and similar cheap non-persistent
## surface detail. It follows Terrain3D's particle-grid example rather than a
## scatter-instancer path, so dense grass, tiny stones, wetland flora, and
## underwater filler can share one camera-centered runtime model.

@export var terrain: Node:
	set(value):
		terrain = value
		_create_grid()

@export var detail_profile_id: String = ""
@export var placement_mode: String = "transient_surface_detail"
@export var palette_category: String = "grass"
@export_range(0.125, 4.0, 0.015625) var instance_spacing: float = 0.5:
	set(value):
		instance_spacing = clamp(round(value * 64.0) * 0.015625, 0.125, 4.0)
		rows = maxi(int(cell_width / instance_spacing), 1)
		amount = rows * rows
		_set_offsets()
@export_range(8.0, 256.0, 1.0) var cell_width: float = 32.0:
	set(value):
		cell_width = clamp(value, 8.0, 256.0)
		rows = maxi(int(cell_width / instance_spacing), 1)
		amount = rows * rows
		min_draw_distance = 1.0
		_update_aabb()
		_set_offsets()
@export_range(1, 15, 2) var grid_width: int = 9:
	set(value):
		grid_width = value
		particle_count = 1
		min_draw_distance = 1.0
		_create_grid()
@export_storage var rows: int = 1
@export_storage var amount: int = 1:
	set(value):
		amount = value
		particle_count = value
		last_pos = Vector3.ZERO
		for p in particle_nodes:
			p.amount = amount
@export_range(1, 256, 1) var process_fixed_fps: int = 30:
	set(value):
		process_fixed_fps = maxi(value, 1)
		for p in particle_nodes:
			p.fixed_fps = process_fixed_fps
			p.preprocess = 1.0 / float(process_fixed_fps)

@export_group("Detail Source")
@export var process_material: ShaderMaterial
@export var mesh: Mesh
@export_custom(PROPERTY_HINT_RESOURCE_TYPE, "BaseMaterial3D,ShaderMaterial") var mesh_material_override: Material:
	set(value):
		mesh_material_override = value
		for p in particle_nodes:
			p.material_override = mesh_material_override

@export_group("Detail Behavior")
@export var align_to_normal: bool = true
@export var wind_enabled: bool = true
@export_range(0.0, 10.0, 0.05) var wind_strength: float = 1.0
@export_range(0.0, 10.0, 0.05) var wind_scale: float = 1.0
@export_range(0.0, 2048.0, 1.0) var wind_distance_meters: float = 48.0
@export_range(0.0, 2048.0, 1.0) var fade_start_meters: float = 32.0
@export_range(0.0, 4096.0, 1.0) var fade_end_meters: float = 96.0
@export_range(0.0, 4.0, 0.05) var lod_distance_bias: float = 1.0

@export_group("Render")
@export var shadow_mode: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
	set(value):
		shadow_mode = value
		for p in particle_nodes:
			p.cast_shadow = value
@export var min_draw_distance: float = 1.0:
	set(value):
		min_draw_distance = float(cell_width * grid_width) * 0.5
@export var particle_count: int = 1:
	set(value):
		particle_count = amount * grid_width * grid_width

var offsets: Array[Vector3] = []
var last_pos: Vector3 = Vector3.ZERO
var particle_nodes: Array[GPUParticles3D] = []


func _ready() -> void:
	if terrain == null:
		var parent: Node = get_parent()
		if parent != null and parent.is_class("Terrain3D"):
			terrain = parent
	_create_grid()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_destroy_grid()


func _physics_process(_delta: float) -> void:
	if terrain == null:
		set_physics_process(false)
		return
	var camera: Camera3D = terrain.call("get_camera") if terrain.has_method("get_camera") else null
	if camera != null:
		if last_pos.distance_squared_to(camera.global_position) > 1.0:
			var pos: Vector3 = camera.global_position.snapped(Vector3.ONE)
			_position_grid(pos)
			_set_material_param(process_material, "camera_position", pos)
			_set_material_param(mesh_material_override, "camera_position", pos)
			last_pos = camera.global_position
	_update_process_parameters()
	_update_render_parameters()


func _create_grid() -> void:
	_destroy_grid()
	if terrain == null:
		return
	set_physics_process(true)
	_set_offsets()
	_update_aabb()
	var half_grid: int = grid_width / 2
	for x in range(-half_grid, half_grid + 1):
		for z in range(-half_grid, half_grid + 1):
			var particle_node := GPUParticles3D.new()
			particle_node.lifetime = 600.0
			particle_node.amount = amount
			particle_node.explosiveness = 1.0
			particle_node.amount_ratio = 1.0
			particle_node.process_material = process_material
			particle_node.draw_pass_1 = mesh
			particle_node.speed_scale = 1.0
			particle_node.cast_shadow = shadow_mode
			particle_node.fixed_fps = process_fixed_fps
			particle_node.preprocess = 1.0 / float(process_fixed_fps)
			if mesh_material_override != null:
				particle_node.material_override = mesh_material_override
			particle_node.use_fixed_seed = true
			if x > -half_grid and z > -half_grid and not particle_nodes.is_empty():
				particle_node.seed = particle_nodes[0].seed
			add_child(particle_node)
			particle_node.emitting = true
			particle_nodes.push_back(particle_node)
	last_pos = Vector3.ZERO


func _set_offsets() -> void:
	var half_grid: int = grid_width / 2
	offsets.clear()
	for x in range(-half_grid, half_grid + 1):
		for z in range(-half_grid, half_grid + 1):
			offsets.append(Vector3(float(x * rows) * instance_spacing, 0.0, float(z * rows) * instance_spacing))


func _destroy_grid() -> void:
	for node in particle_nodes:
		if is_instance_valid(node):
			node.queue_free()
	particle_nodes.clear()


func _position_grid(pos: Vector3) -> void:
	for i in particle_nodes.size():
		var node: GPUParticles3D = particle_nodes[i]
		var snap := Vector3(pos.x, 0.0, pos.z).snapped(Vector3.ONE) + offsets[i]
		node.global_position = (snap / instance_spacing).round() * instance_spacing
		node.reset_physics_interpolation()
		node.restart(true)


func _update_aabb() -> void:
	if terrain == null or not terrain.has_method("get"):
		return
	var data: Object = terrain.get("data")
	if data == null or not data.has_method("get_height_range"):
		return
	var height_range: Vector2 = data.call("get_height_range")
	var height: float = height_range.x - height_range.y
	var aabb := AABB()
	aabb.size = Vector3(cell_width, height, cell_width)
	aabb.position = aabb.size * -0.5
	aabb.position.y = height_range.y
	for p in particle_nodes:
		p.custom_aabb = aabb


func _update_process_parameters() -> void:
	if process_material == null or terrain == null:
		return
	var data: Object = terrain.get("data")
	if data == null:
		return
	var terrain_material: Variant = terrain.get("material")
	var world_background := 0
	if terrain_material is Object and _object_has_property(terrain_material as Object, &"world_background"):
		world_background = int((terrain_material as Object).get("world_background"))
	var vertex_spacing := float(terrain.get("vertex_spacing"))
	var region_size := float(terrain.get("region_size"))
	_set_material_param(process_material, "_background_mode", world_background)
	_set_material_param(process_material, "_vertex_spacing", vertex_spacing)
	_set_material_param(process_material, "_vertex_density", 1.0 / maxf(vertex_spacing, 0.001))
	_set_material_param(process_material, "_region_size", region_size)
	_set_material_param(process_material, "_region_texel_size", 1.0 / maxf(region_size, 1.0))
	_set_material_param(process_material, "_region_map_size", 32)
	_set_material_param(process_material, "_region_map", data.call("get_region_map"))
	_set_material_param(process_material, "_region_locations", data.call("get_region_locations"))
	_set_material_param(process_material, "_height_maps", data.call("get_height_maps_rid"))
	_set_material_param(process_material, "_control_maps", data.call("get_control_maps_rid"))
	_set_material_param(process_material, "_color_maps", data.call("get_color_maps_rid"))
	_set_material_param(process_material, "instance_spacing", instance_spacing)
	_set_material_param(process_material, "instance_rows", rows)
	_set_material_param(process_material, "max_dist", min_draw_distance)
	_set_material_param(process_material, "detail_profile_id", detail_profile_id)
	_set_material_param(process_material, "placement_mode", placement_mode)
	_set_material_param(process_material, "palette_category", palette_category)
	_set_material_param(process_material, "align_to_normal", 1.0 if align_to_normal else 0.0)
	_set_material_param(process_material, "wind_enabled", 1.0 if wind_enabled else 0.0)
	_set_material_param(process_material, "wind_strength", wind_strength)
	_set_material_param(process_material, "wind_scale", wind_scale)
	_set_material_param(process_material, "wind_distance_meters", wind_distance_meters)
	_set_material_param(process_material, "fade_start_meters", fade_start_meters)
	_set_material_param(process_material, "fade_end_meters", fade_end_meters)
	_set_material_param(process_material, "lod_distance_bias", lod_distance_bias)


func _update_render_parameters() -> void:
	if mesh_material_override == null:
		return
	_set_material_param(mesh_material_override, "detail_profile_id", detail_profile_id)
	_set_material_param(mesh_material_override, "placement_mode", placement_mode)
	_set_material_param(mesh_material_override, "palette_category", palette_category)
	_set_material_param(mesh_material_override, "align_to_normal", 1.0 if align_to_normal else 0.0)
	_set_material_param(mesh_material_override, "wind_enabled", 1.0 if wind_enabled else 0.0)
	_set_material_param(mesh_material_override, "wind_strength", wind_strength)
	_set_material_param(mesh_material_override, "wind_scale", wind_scale)
	_set_material_param(mesh_material_override, "wind_distance_meters", wind_distance_meters)
	_set_material_param(mesh_material_override, "fade_start_meters", fade_start_meters)
	_set_material_param(mesh_material_override, "fade_end_meters", fade_end_meters)
	_set_material_param(mesh_material_override, "lod_distance_bias", lod_distance_bias)


func _set_material_param(material: Material, parameter_name: String, value: Variant) -> void:
	if material == null:
		return
	RenderingServer.material_set_param(material.get_rid(), parameter_name, value)


func _object_has_property(object: Object, property_name: StringName) -> bool:
	if object == null:
		return false
	for property_any in object.get_property_list():
		if property_any is Dictionary and StringName((property_any as Dictionary).get("name", "")) == property_name:
			return true
	return false
