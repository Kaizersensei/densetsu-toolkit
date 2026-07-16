@tool
extends RefCounted
class_name SelectedMeshUvUnwrapper

const UV_UNWRAP_EXTENSION_PATH := "res://addons/densetsu_selected_mesh_baker_native/densetsu_selected_mesh_uv_unwrap.gdextension"
const NATIVE_CLASS_NAME := "DensetsuSelectedMeshUvUnwrapper"

var _extension_checked: bool = false


func _ensure_extension_loaded() -> void:
	if _extension_checked:
		return
	_extension_checked = true
	if not ResourceLoader.exists(UV_UNWRAP_EXTENSION_PATH):
		return
	load(UV_UNWRAP_EXTENSION_PATH)


func is_available() -> bool:
	_ensure_extension_loaded()
	return ClassDB.class_exists(NATIVE_CLASS_NAME)


func unwrap_mesh_uv1_preserve_uv2(mesh: ArrayMesh, texel_size: float = 0.1) -> ArrayMesh:
	if not is_available():
		push_warning("SelectedMeshUvUnwrapper: native unwrap extension is not loaded.")
		return null
	var native: Object = ClassDB.instantiate(NATIVE_CLASS_NAME)
	if native == null:
		push_warning("SelectedMeshUvUnwrapper: failed to instantiate native unwrap extension.")
		return null
	var result: Variant = native.call("unwrap_mesh_uv1_preserve_uv2", mesh, texel_size)
	if result is ArrayMesh:
		return result as ArrayMesh
	return null


func unwrap_surface_arrays(surface_arrays: Array, primitive_type: int = Mesh.PRIMITIVE_TRIANGLES, texel_size: float = 0.1) -> Dictionary:
	if not is_available():
		return {"ok": false, "error": "Native unwrap extension is not loaded."}
	var native: Object = ClassDB.instantiate(NATIVE_CLASS_NAME)
	if native == null:
		return {"ok": false, "error": "Failed to instantiate native unwrap extension."}
	var result: Variant = native.call("unwrap_surface_arrays", surface_arrays, primitive_type, texel_size)
	if result is Dictionary:
		return result as Dictionary
	return {"ok": false, "error": "Native unwrap extension returned an invalid result."}


func unwrap_mesh_with_metadata(mesh: ArrayMesh, resolution: int = 1024, padding: int = 4, texels_per_unit: float = 0.0) -> Dictionary:
	if not is_available():
		return {"ok": false, "error": "Native unwrap extension is not loaded."}
	var native: Object = ClassDB.instantiate(NATIVE_CLASS_NAME)
	if native == null:
		return {"ok": false, "error": "Failed to instantiate native unwrap extension."}
	var result: Variant = native.call("unwrap_mesh_with_metadata", mesh, resolution, padding, texels_per_unit)
	if result is Dictionary:
		return result as Dictionary
	return {"ok": false, "error": "Native unwrap extension returned an invalid metadata result."}


func unwrap_surface_arrays_with_metadata(surface_arrays: Array, primitive_type: int = Mesh.PRIMITIVE_TRIANGLES, resolution: int = 1024, padding: int = 4, texels_per_unit: float = 0.0) -> Dictionary:
	if not is_available():
		return {"ok": false, "error": "Native unwrap extension is not loaded."}
	var native: Object = ClassDB.instantiate(NATIVE_CLASS_NAME)
	if native == null:
		return {"ok": false, "error": "Failed to instantiate native unwrap extension."}
	var result: Variant = native.call("unwrap_surface_arrays_with_metadata", surface_arrays, primitive_type, resolution, padding, texels_per_unit)
	if result is Dictionary:
		return result as Dictionary
	return {"ok": false, "error": "Native unwrap extension returned an invalid metadata result."}
