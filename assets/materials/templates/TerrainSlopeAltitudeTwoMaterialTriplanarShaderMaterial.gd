@tool
extends TerrainSlopeAltitudeTwoMaterialShaderMaterial
class_name TerrainSlopeAltitudeTwoMaterialTriplanarShaderMaterial

const TERRAIN_TRIPLANAR_SHADER := preload("res://assets/materials/templates/terrain_slope_altitude_two_material.gdshader")


func _init() -> void:
	if shader == null:
		shader = TERRAIN_TRIPLANAR_SHADER
	set_shader_parameter("projection_mode", 2)
