@tool
extends ShaderMaterial
class_name WeatherSurfaceOverlayShaderMaterial

const WEATHER_OVERLAY_SHADER := preload("res://shaders/environment/weather_surface_overlay.gdshader")


func _init() -> void:
	if shader == null:
		shader = WEATHER_OVERLAY_SHADER
