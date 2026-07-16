@tool
extends ShaderMaterial
class_name Terrain3DMaterialShareShaderMaterial

const TERRAIN_SHARE_SHADER := preload("res://shaders/environment/terrain3d_material_share.gdshader")


func _init() -> void:
	if shader == null:
		shader = TERRAIN_SHARE_SHADER
