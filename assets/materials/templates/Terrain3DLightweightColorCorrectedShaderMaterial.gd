@tool
extends ShaderMaterial
class_name Terrain3DLightweightColorCorrectedShaderMaterial

const TERRAIN3D_SHADER := preload("res://assets/materials/terrain3d/terrain3d_lightweight_color_corrected.gdshader")


func _init() -> void:
	if shader == null:
		shader = TERRAIN3D_SHADER
