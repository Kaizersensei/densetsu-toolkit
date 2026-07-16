@tool
extends Resource
class_name EnvironmentControlMap3D

@export_group("Control Map")
@export var control_texture: Texture2D
@export var default_weights: Color = Color(1.0, 0.0, 0.0, 0.0)

@export_group("Projection Bounds")
@export var world_bounds_origin: Vector3 = Vector3(-50.0, 0.0, -50.0)
@export var world_bounds_size: Vector3 = Vector3(100.0, 50.0, 100.0)

@export_group("Bake Defaults")
@export var bake_resolution: Vector2i = Vector2i(1024, 1024)
@export_range(0.0, 1.0, 0.001) var height_start_normalized: float = 0.35
@export_range(0.0, 1.0, 0.001) var height_end_normalized: float = 0.85
@export_range(0.0, 89.9, 0.1) var slope_start_degrees: float = 25.0
@export_range(0.0, 89.9, 0.1) var slope_end_degrees: float = 55.0
@export_range(-1.0, 1.0, 0.01) var cover_upward_min_dot: float = 0.35
@export_range(-1.0, 1.0, 0.01) var cover_upward_max_dot: float = 0.9
@export_range(0.0, 4.0, 0.01) var slope_channel_strength: float = 1.0
@export_range(0.0, 4.0, 0.01) var height_channel_strength: float = 1.0
@export_range(0.0, 4.0, 0.01) var cover_channel_strength: float = 1.0
@export_range(0.0, 20.0, 0.05) var blend_skirt_world: float = 1.5
@export_flags_3d_physics var collision_mask: int = 0xFFFFFFFF

@export_group("Shared Defaults")
@export_range(0.0, 1.0, 0.001) var default_wetness_amount: float = 0.0
@export_range(0.0, 1.0, 0.001) var default_snow_amount: float = 0.0
@export var default_global_tint: Color = Color(1.0, 1.0, 1.0, 1.0)


func get_world_min_xz() -> Vector2:
	return Vector2(world_bounds_origin.x, world_bounds_origin.z)


func get_world_size_xz() -> Vector2:
	return Vector2(maxf(world_bounds_size.x, 0.001), maxf(world_bounds_size.z, 0.001))


func get_world_max() -> Vector3:
	return world_bounds_origin + world_bounds_size


func get_safe_bake_resolution() -> Vector2i:
	return Vector2i(maxi(1, bake_resolution.x), maxi(1, bake_resolution.y))


func apply_to_material(material: ShaderMaterial) -> void:
	if material == null:
		return
	material.set_shader_parameter("control_map_texture", control_texture)
	material.set_shader_parameter("control_default_weights", Vector4(default_weights.r, default_weights.g, default_weights.b, default_weights.a))
	material.set_shader_parameter("control_world_min_xz", get_world_min_xz())
	material.set_shader_parameter("control_world_size_xz", get_world_size_xz())
	material.set_shader_parameter("local_wetness_amount", default_wetness_amount)
	material.set_shader_parameter("local_snow_amount", default_snow_amount)
	material.set_shader_parameter("local_global_tint", default_global_tint)
