@tool
extends RefCounted

const _SKIPPED_PROPERTIES := {
	"script": true,
	"resource_local_to_scene": true,
	"resource_name": true,
	"resource_path": true,
	"resource_scene_unique_id": true,
	"resource_uid": true,
	"name": true,
	"id": true,
}


func capture_texture_asset_state(texture_asset: Variant) -> String:
	return capture_resource_state(texture_asset)


func capture_resource_state(resource_any: Variant) -> String:
	if not (resource_any is Object):
		return "{}"
	var object := resource_any as Object
	return JSON.stringify(_capture_object_state(object))


func apply_resource_state(resource_any: Variant, state_json: String) -> void:
	if not (resource_any is Resource):
		return
	_apply_resource_state(resource_any as Resource, state_json)


func make_terrain_material_from_biome_profile(biome_profile: Dictionary, existing_material: Variant = null) -> Resource:
	var material := _load_or_instantiate_terrain_material(biome_profile, existing_material)
	if material == null:
		return null
	_apply_resource_state(material, String(biome_profile.get("material_state_json", "{}")))
	return material


func _capture_object_state(object: Object) -> Dictionary:
	var encoded := {}
	for property_any in object.get_property_list():
		if not (property_any is Dictionary):
			continue
		var property := property_any as Dictionary
		var property_name := String(property.get("name", "")).strip_edges()
		if property_name.is_empty() or _SKIPPED_PROPERTIES.has(property_name):
			continue
		var usage := int(property.get("usage", PROPERTY_USAGE_STORAGE))
		if (usage & PROPERTY_USAGE_STORAGE) == 0:
			continue
		var encoded_value := _encode_variant(object.get(property_name))
		if encoded_value == null:
			continue
		encoded[property_name] = encoded_value
	return encoded


func make_texture_asset_from_material_profile(material_profile: Dictionary) -> Resource:
	var asset := _load_or_instantiate_texture_asset(material_profile)
	if asset == null:
		return null
	_apply_display_name(asset, String(material_profile.get("display_name", "")).strip_edges())
	_apply_slot_id(asset, int(material_profile.get("slot_index", -1)))
	_apply_texture_asset_state(asset, String(material_profile.get("texture_asset_state_json", "{}")))
	_apply_texture_column(asset, material_profile, "albedo_texture_path", &"albedo_texture")
	_apply_texture_column(asset, material_profile, "normal_texture_path", &"normal_texture")
	return asset


func _load_or_instantiate_texture_asset(material_profile: Dictionary) -> Resource:
	var texture_asset_resource_path := String(material_profile.get("texture_asset_resource_path", "")).strip_edges()
	if not texture_asset_resource_path.is_empty() and ResourceLoader.exists(texture_asset_resource_path):
		var loaded_asset: Resource = load(texture_asset_resource_path)
		if loaded_asset != null:
			return loaded_asset.duplicate(true) as Resource
	if not ClassDB.class_exists(&"Terrain3DTextureAsset"):
		return null
	var asset_any: Variant = ClassDB.instantiate(&"Terrain3DTextureAsset")
	if not (asset_any is Resource):
		return null
	return asset_any as Resource


func _load_or_instantiate_terrain_material(biome_profile: Dictionary, existing_material: Variant = null) -> Resource:
	if existing_material is Resource:
		return (existing_material as Resource).duplicate(true) as Resource
	var material_resource_path := String(biome_profile.get("material_resource_path", "")).strip_edges()
	if not material_resource_path.is_empty() and ResourceLoader.exists(material_resource_path):
		var loaded_material: Resource = load(material_resource_path)
		if loaded_material != null:
			return loaded_material.duplicate(true) as Resource
	if not ClassDB.class_exists(&"Terrain3DMaterial"):
		return null
	var material_any: Variant = ClassDB.instantiate(&"Terrain3DMaterial")
	if not (material_any is Resource):
		return null
	return material_any as Resource


func _apply_display_name(asset: Resource, display_name: String) -> void:
	if asset == null or display_name.is_empty():
		return
	if asset.has_method("set_name"):
		asset.call("set_name", display_name)
	elif _object_has_property(asset, &"name"):
		asset.set("name", display_name)
	else:
		asset.resource_name = display_name


func _apply_texture_asset_state(asset: Resource, state_json: String) -> void:
	_apply_resource_state(asset, state_json)


func _apply_resource_state(resource: Resource, state_json: String) -> void:
	if resource == null:
		return
	var parsed: Variant = JSON.parse_string(state_json.strip_edges())
	if not (parsed is Dictionary):
		return
	var pending_shader_parameters: Dictionary = {}
	for property_name_any in (parsed as Dictionary).keys():
		var property_name := String(property_name_any).strip_edges()
		if property_name.is_empty() or _SKIPPED_PROPERTIES.has(property_name):
			continue
		var decoded := _decode_variant((parsed as Dictionary).get(property_name_any))
		if decoded == null:
			continue
		if property_name == "_shader_parameters" and decoded is Dictionary:
			pending_shader_parameters = (decoded as Dictionary).duplicate(true)
			continue
		if not _object_has_property(resource, StringName(property_name)):
			continue
		resource.set(property_name, decoded)
	if not pending_shader_parameters.is_empty():
		_apply_terrain3d_shader_parameters(resource, pending_shader_parameters)
	if _is_terrain3d_material(resource) and resource.has_method("update"):
		resource.call("update")


func _apply_terrain3d_shader_parameters(resource: Resource, shader_parameters: Dictionary) -> void:
	if resource == null or shader_parameters.is_empty():
		return
	if _object_has_property(resource, &"_shader_parameters"):
		resource.set("_shader_parameters", shader_parameters.duplicate(true))
	if resource.has_method("set_shader_param"):
		for parameter_name_any in shader_parameters.keys():
			var parameter_name := String(parameter_name_any).strip_edges()
			if parameter_name.is_empty():
				continue
			resource.call("set_shader_param", StringName(parameter_name), shader_parameters.get(parameter_name_any))


func _is_terrain3d_material(resource: Resource) -> bool:
	return resource != null and String(resource.get_class()) == "Terrain3DMaterial"


func _apply_slot_id(asset: Resource, slot_index: int) -> void:
	if asset == null or slot_index < 0:
		return
	if asset.has_method("set_id"):
		asset.call("set_id", slot_index)
	elif _object_has_property(asset, &"id"):
		asset.set("id", slot_index)


func _apply_texture_column(asset: Resource, material_profile: Dictionary, field_name: String, property_name: StringName) -> void:
	if asset == null:
		return
	var texture_path := String(material_profile.get(field_name, "")).strip_edges()
	if texture_path.is_empty():
		return
	if not ResourceLoader.exists(texture_path):
		return
	var texture_resource: Resource = load(texture_path)
	if texture_resource == null:
		return
	var setter_name := StringName("set_%s" % String(property_name))
	if asset.has_method(setter_name):
		asset.call(setter_name, texture_resource)
	elif _object_has_property(asset, property_name):
		asset.set(String(property_name), texture_resource)


func _encode_variant(value: Variant) -> Variant:
	match typeof(value):
		TYPE_NIL:
			return null
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return value
		TYPE_STRING_NAME:
			return String(value)
		TYPE_VECTOR2:
			var vector2: Vector2 = value
			return {"__type": "Vector2", "x": vector2.x, "y": vector2.y}
		TYPE_VECTOR2I:
			var vector2i: Vector2i = value
			return {"__type": "Vector2i", "x": vector2i.x, "y": vector2i.y}
		TYPE_VECTOR3:
			var vector3: Vector3 = value
			return {"__type": "Vector3", "x": vector3.x, "y": vector3.y, "z": vector3.z}
		TYPE_VECTOR3I:
			var vector3i: Vector3i = value
			return {"__type": "Vector3i", "x": vector3i.x, "y": vector3i.y, "z": vector3i.z}
		TYPE_COLOR:
			var color: Color = value
			return {"__type": "Color", "r": color.r, "g": color.g, "b": color.b, "a": color.a}
		TYPE_PACKED_BYTE_ARRAY:
			return {"__type": "PackedByteArray", "values": Array(value)}
		TYPE_PACKED_INT32_ARRAY:
			return {"__type": "PackedInt32Array", "values": Array(value)}
		TYPE_PACKED_INT64_ARRAY:
			return {"__type": "PackedInt64Array", "values": Array(value)}
		TYPE_PACKED_FLOAT32_ARRAY:
			return {"__type": "PackedFloat32Array", "values": Array(value)}
		TYPE_PACKED_FLOAT64_ARRAY:
			return {"__type": "PackedFloat64Array", "values": Array(value)}
		TYPE_PACKED_STRING_ARRAY:
			return {"__type": "PackedStringArray", "values": Array(value)}
		TYPE_PACKED_VECTOR2_ARRAY:
			return {"__type": "PackedVector2Array", "values": _encode_array_items(Array(value))}
		TYPE_PACKED_VECTOR3_ARRAY:
			return {"__type": "PackedVector3Array", "values": _encode_array_items(Array(value))}
		TYPE_PACKED_COLOR_ARRAY:
			return {"__type": "PackedColorArray", "values": _encode_array_items(Array(value))}
		TYPE_ARRAY:
			return _encode_array_items(value)
		TYPE_DICTIONARY:
			var encoded_dict := {}
			for key_any in (value as Dictionary).keys():
				var encoded_item := _encode_variant((value as Dictionary).get(key_any))
				if encoded_item == null and (value as Dictionary).get(key_any) != null:
					continue
				encoded_dict[String(key_any)] = encoded_item
			return encoded_dict
		TYPE_OBJECT:
			if value is Resource:
				var resource := value as Resource
				var resource_path := String(resource.resource_path).strip_edges()
				if resource_path.is_empty():
					return {
						"__type": "InlineResource",
						"class": resource.get_class(),
						"properties": _capture_object_state(resource),
					}
				return {"__type": "ResourcePath", "path": resource_path}
	return null


func _decode_variant(value: Variant) -> Variant:
	if value == null:
		return null
	if value is Dictionary:
		var dict := value as Dictionary
		var type_name := String(dict.get("__type", "")).strip_edges()
		match type_name:
			"Vector2":
				return Vector2(float(dict.get("x", 0.0)), float(dict.get("y", 0.0)))
			"Vector2i":
				return Vector2i(int(dict.get("x", 0)), int(dict.get("y", 0)))
			"Vector3":
				return Vector3(float(dict.get("x", 0.0)), float(dict.get("y", 0.0)), float(dict.get("z", 0.0)))
			"Vector3i":
				return Vector3i(int(dict.get("x", 0)), int(dict.get("y", 0)), int(dict.get("z", 0)))
			"Color":
				return Color(float(dict.get("r", 1.0)), float(dict.get("g", 1.0)), float(dict.get("b", 1.0)), float(dict.get("a", 1.0)))
			"PackedByteArray":
				return PackedByteArray(dict.get("values", []))
			"PackedInt32Array":
				return PackedInt32Array(dict.get("values", []))
			"PackedInt64Array":
				return PackedInt64Array(dict.get("values", []))
			"PackedFloat32Array":
				return PackedFloat32Array(dict.get("values", []))
			"PackedFloat64Array":
				return PackedFloat64Array(dict.get("values", []))
			"PackedStringArray":
				return PackedStringArray(dict.get("values", []))
			"PackedVector2Array":
				return PackedVector2Array(_decode_array_items(dict.get("values", [])))
			"PackedVector3Array":
				return PackedVector3Array(_decode_array_items(dict.get("values", [])))
			"PackedColorArray":
				return PackedColorArray(_decode_array_items(dict.get("values", [])))
			"ResourcePath":
				var resource_path := String(dict.get("path", "")).strip_edges()
				if resource_path.is_empty() or not ResourceLoader.exists(resource_path):
					return null
				return load(resource_path)
			"InlineResource":
				var inline_class := StringName(String(dict.get("class", "")).strip_edges())
				if inline_class.is_empty() or not ClassDB.class_exists(inline_class):
					return null
				var resource_any: Variant = ClassDB.instantiate(inline_class)
				if not (resource_any is Resource):
					return null
				var resource := resource_any as Resource
				var properties := dict.get("properties", {})
				if properties is Dictionary:
					for property_name_any in (properties as Dictionary).keys():
						var property_name := String(property_name_any).strip_edges()
						if property_name.is_empty() or not _object_has_property(resource, StringName(property_name)):
							continue
						var decoded_value := _decode_variant((properties as Dictionary).get(property_name_any))
						if decoded_value == null:
							continue
						resource.set(property_name, decoded_value)
				return resource
		var decoded_dict := {}
		for key_any in dict.keys():
			var key := String(key_any)
			if key == "__type":
				continue
			decoded_dict[key] = _decode_variant(dict.get(key_any))
		return decoded_dict
	if value is Array:
		return _decode_array_items(value)
	return value


func _encode_array_items(values: Array) -> Array:
	var encoded_array := []
	for item in values:
		var encoded_item := _encode_variant(item)
		if encoded_item == null and item != null:
			continue
		encoded_array.append(encoded_item)
	return encoded_array


func _decode_array_items(values: Variant) -> Array:
	var decoded_array := []
	if not (values is Array):
		return decoded_array
	for item in values:
		decoded_array.append(_decode_variant(item))
	return decoded_array


func _object_has_property(object: Object, property_name: StringName) -> bool:
	if object == null:
		return false
	for property_any in object.get_property_list():
		if property_any is Dictionary and StringName(String((property_any as Dictionary).get("name", ""))) == property_name:
			return true
	return false
