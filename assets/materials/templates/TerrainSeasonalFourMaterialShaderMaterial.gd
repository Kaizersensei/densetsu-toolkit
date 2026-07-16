@tool
extends ShaderMaterial
class_name TerrainSeasonalFourMaterialShaderMaterial

const TERRAIN_SEASONAL_SHADER := preload("res://assets/materials/templates/terrain_seasonal_four_material.gdshader")


func _init() -> void:
	if shader == null:
		shader = TERRAIN_SEASONAL_SHADER
