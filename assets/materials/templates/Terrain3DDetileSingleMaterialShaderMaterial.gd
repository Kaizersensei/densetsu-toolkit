@tool
extends ShaderMaterial
class_name Terrain3DDetileSingleMaterialShaderMaterial

const TERRAIN_SHADER := preload("res://assets/materials/templates/terrain3d_detile_single_material.gdshader")


func _init() -> void:
	if shader == null:
		shader = TERRAIN_SHADER
