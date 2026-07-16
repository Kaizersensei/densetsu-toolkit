@tool
extends RefCounted

const FIELD_IMAGE_SIZE := Vector2i(256, 256)
const FIELD_PIXELS_PER_REGION := 128
const BIOME_FIELD := "biome"
const TOPOLOGY_FIELD := "topology"

const BIOME_PALETTE := [
	{"key": "grassland", "label": "Grassland", "color": Color8(128, 255, 0)},
	{"key": "sparse_forest", "label": "Sparse Forest", "color": Color8(96, 192, 0)},
	{"key": "dense_forest", "label": "Dense Forest", "color": Color8(64, 128, 0)},
	{"key": "jungle", "label": "Jungle", "color": Color8(32, 64, 0)},
	{"key": "wetland", "label": "Wetland", "color": Color8(24, 96, 72)},
	{"key": "tundra", "label": "Tundra", "color": Color8(96, 224, 224)},
	{"key": "snowfield", "label": "Snowfield", "color": Color8(224, 240, 255)},
	{"key": "desert", "label": "Desert", "color": Color8(232, 214, 96)},
	{"key": "ashen_sands", "label": "Ashen Sands", "color": Color8(104, 96, 92)},
	{"key": "burned", "label": "Burned", "color": Color.BLACK},
]

const TOPOLOGY_PALETTE := [
	{"key": "none", "label": "Neutral", "color": Color8(128, 128, 128)},
	{"key": "clearing", "label": "Clearing", "color": Color8(224, 224, 160)},
	{"key": "plant_cluster", "label": "Plant Cluster", "color": Color8(0, 200, 120)},
	{"key": "rock_cluster", "label": "Rock Cluster", "color": Color8(176, 120, 80)},
	{"key": "cliff_force", "label": "Cliff Force", "color": Color8(192, 96, 32)},
	{"key": "cliff_block", "label": "Cliff Block", "color": Color8(64, 96, 192)},
	{"key": "sterile", "label": "Sterile", "color": Color8(96, 96, 96)},
	{"key": "water_edge_bias", "label": "Water Edge Bias", "color": Color8(64, 192, 255)},
]


func get_palette(field_kind: String) -> Array:
	return BIOME_PALETTE if field_kind.strip_edges().to_lower() == BIOME_FIELD else TOPOLOGY_PALETTE


func default_formula_json(field_kind: String) -> String:
	if field_kind.strip_edges().to_lower() == BIOME_FIELD:
		return JSON.stringify({
			"seed": 21005,
			"macro_scale": 0.0025,
			"temperature_bias": 0.0,
			"humidity_bias": 0.0,
			"cold_mix": 1.0,
			"temperate_mix": 1.0,
			"warm_mix": 1.0,
			"equator_heat": 0.35,
			"pole_coldness": 0.35,
			"north_south_skew": 0.0,
			"snow_enabled": true,
			"snow_line": 96.0,
			"shore_enabled": true,
			"shore_line": 2.0,
			"burned_threshold": 1.1,
		})
	return JSON.stringify({
		"seed": 21005,
		"macro_scale": 0.0045,
		"cliff_slope_min": 52.0,
		"rock_cluster_threshold": 0.62,
		"plant_cluster_threshold": 0.58,
		"clearing_threshold": -0.35,
	})


func parse_formula_json(field_kind: String, json_text: String) -> Dictionary:
	var normalized := json_text.strip_edges()
	if normalized.is_empty():
		normalized = default_formula_json(field_kind)
	var parsed: Variant = JSON.parse_string(normalized)
	if parsed is Dictionary:
		return (parsed as Dictionary).duplicate(true)
	var fallback: Variant = JSON.parse_string(default_formula_json(field_kind))
	return fallback.duplicate(true) if fallback is Dictionary else {}


func default_field_path(scene_path: String, terrain_path: String, field_kind: String) -> String:
	var target_dir := _ensure_target_directory(scene_path, terrain_path)
	return "%s/%s_field.png" % [target_dir, field_kind.strip_edges().to_lower()]


func default_baked_field_path(scene_path: String, terrain_path: String, field_kind: String) -> String:
	var target_dir := _ensure_target_directory(scene_path, terrain_path)
	return "%s/%s_field_baked.png" % [target_dir, field_kind.strip_edges().to_lower()]


func default_derived_mask_path(scene_path: String, terrain_path: String, mask_kind: String) -> String:
	var target_dir := _ensure_target_directory(scene_path, terrain_path)
	return "%s/%s_mask.png" % [target_dir, mask_kind.strip_edges().to_lower()]


func load_source_image(path: String) -> Image:
	var normalized := path.strip_edges()
	if normalized.is_empty():
		return null
	if normalized.begins_with("res://") and ResourceLoader.exists(normalized):
		var loaded: Resource = load(normalized)
		if loaded is Texture2D:
			var image := (loaded as Texture2D).get_image()
			if image != null:
				return image.duplicate()
	if normalized.is_absolute_path():
		if FileAccess.file_exists(normalized):
			var file_image := Image.new()
			if file_image.load(normalized) == OK:
				return file_image
	else:
		var globalized := ProjectSettings.globalize_path(normalized)
		if FileAccess.file_exists(globalized):
			var project_image := Image.new()
			if project_image.load(globalized) == OK:
				return project_image
	return null


func load_field_image(field_kind: String, resource_path: String, size: Vector2i = FIELD_IMAGE_SIZE) -> Image:
	var loaded_image := load_source_image(resource_path)
	if loaded_image != null:
		var copy := loaded_image.duplicate()
		copy.convert(Image.FORMAT_RGBA8)
		return copy
	return make_blank_field_image(field_kind, size)


func recommended_field_image_size(region_span: Vector2i) -> Vector2i:
	var width := clampi(maxi(region_span.x, 1) * FIELD_PIXELS_PER_REGION, FIELD_PIXELS_PER_REGION, 2048)
	var height := clampi(maxi(region_span.y, 1) * FIELD_PIXELS_PER_REGION, FIELD_PIXELS_PER_REGION, 2048)
	return Vector2i(width, height)


func make_blank_field_image(field_kind: String, size: Vector2i = FIELD_IMAGE_SIZE) -> Image:
	var image := Image.create(maxi(size.x, 1), maxi(size.y, 1), false, Image.FORMAT_RGBA8)
	image.fill(color_for_key(field_kind, _default_key(field_kind)))
	return image


func save_field_image(resource_path: String, image: Image) -> Dictionary:
	var normalized := resource_path.strip_edges()
	if normalized.is_empty() or image == null:
		return {"ok": false, "error": "Field image save requires a path and image."}
	var target_dir := normalized.get_base_dir()
	if not target_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target_dir))
	var err := image.save_png(ProjectSettings.globalize_path(normalized))
	return {"ok": err == OK, "error": "" if err == OK else error_string(err), "path": normalized}


func generate_formula_field(
	field_kind: String,
	world_rect: Rect2,
	terrain_node: Node3D,
	size: Vector2i,
	params: Dictionary
) -> Image:
	var normalized_kind := field_kind.strip_edges().to_lower()
	var image := Image.create(maxi(size.x, 1), maxi(size.y, 1), false, Image.FORMAT_RGBA8)
	var macro_noise := FastNoiseLite.new()
	macro_noise.seed = int(params.get("seed", 21005))
	macro_noise.frequency = float(params.get("macro_scale", 0.0025))
	macro_noise.fractal_octaves = 4
	var detail_noise := FastNoiseLite.new()
	detail_noise.seed = int(params.get("seed", 21005)) + 701
	detail_noise.frequency = float(params.get("macro_scale", 0.0025)) * 2.25
	detail_noise.fractal_octaves = 3
	var moisture_noise := FastNoiseLite.new()
	moisture_noise.seed = int(params.get("seed", 21005)) + 131
	moisture_noise.frequency = float(params.get("macro_scale", 0.0025)) * 1.5
	moisture_noise.fractal_octaves = 3
	for y in range(image.get_height()):
		var v := float(y) / float(maxi(image.get_height() - 1, 1))
		for x in range(image.get_width()):
			var u := float(x) / float(maxi(image.get_width() - 1, 1))
			var world_position := _world_from_rect(world_rect, u, v)
			var key := _default_key(normalized_kind)
			if normalized_kind == BIOME_FIELD:
				key = _generate_biome_key(world_position, v, terrain_node, macro_noise, moisture_noise, params)
			else:
				key = _generate_topology_key(world_position, terrain_node, detail_noise, params)
			image.set_pixel(x, y, color_for_key(normalized_kind, key))
	return image


func key_from_color(field_kind: String, color: Color) -> String:
	var palette := get_palette(field_kind)
	var best_key := _default_key(field_kind)
	var best_distance := INF
	for entry_any in palette:
		if not (entry_any is Dictionary):
			continue
		var entry := entry_any as Dictionary
		var entry_color := entry.get("color", Color.WHITE)
		if not (entry_color is Color):
			continue
		var candidate := entry_color as Color
		var distance := absf(candidate.r - color.r) + absf(candidate.g - color.g) + absf(candidate.b - color.b)
		if distance < best_distance:
			best_distance = distance
			best_key = String(entry.get("key", best_key))
	return best_key


func color_for_key(field_kind: String, key: String) -> Color:
	var normalized := key.strip_edges().to_lower()
	for entry_any in get_palette(field_kind):
		if entry_any is Dictionary:
			var entry := entry_any as Dictionary
			if String(entry.get("key", "")).strip_edges().to_lower() == normalized:
				var color_any: Variant = entry.get("color", Color.WHITE)
				if color_any is Color:
					return color_any as Color
	return Color.WHITE


func sample_key(field_kind: String, image: Image, world_rect: Rect2, world_position: Vector3) -> String:
	if image == null or image.is_empty() or absf(world_rect.size.x) <= 0.0001 or absf(world_rect.size.y) <= 0.0001:
		return _default_key(field_kind)
	return key_from_color(field_kind, sample_color(field_kind, image, world_rect, world_position))


func sample_color(_field_kind: String, image: Image, world_rect: Rect2, world_position: Vector3) -> Color:
	if image == null or image.is_empty() or absf(world_rect.size.x) <= 0.0001 or absf(world_rect.size.y) <= 0.0001:
		return Color.WHITE
	var uv := world_uv(world_rect, world_position)
	return _sample_bilinear_color(image, uv)


func sample_key_weights(field_kind: String, image: Image, world_rect: Rect2, world_position: Vector3) -> Dictionary:
	if image == null or image.is_empty():
		return {_default_key(field_kind): 1.0}
	return key_weights_from_color(field_kind, sample_color(field_kind, image, world_rect, world_position))


func key_weights_from_color(field_kind: String, color: Color) -> Dictionary:
	var palette := get_palette(field_kind)
	var weighted_entries: Array = []
	for entry_any in palette:
		if not (entry_any is Dictionary):
			continue
		var entry := entry_any as Dictionary
		var key := String(entry.get("key", "")).strip_edges().to_lower()
		var entry_color_any: Variant = entry.get("color", Color.WHITE)
		if key.is_empty() or not (entry_color_any is Color):
			continue
		var entry_color := entry_color_any as Color
		var distance := sqrt(
			pow(entry_color.r - color.r, 2.0)
			+ pow(entry_color.g - color.g, 2.0)
			+ pow(entry_color.b - color.b, 2.0)
		)
		if distance <= 0.0001:
			return {key: 1.0}
		weighted_entries.append({"key": key, "distance": distance})
	weighted_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("distance", INF)) < float(b.get("distance", INF))
	)
	var out := {}
	var sum := 0.0
	var limit := mini(weighted_entries.size(), 3)
	for index in range(limit):
		var row := weighted_entries[index] as Dictionary
		var weight := 1.0 / maxf(float(row.get("distance", 1.0)), 0.0001)
		out[String(row.get("key", ""))] = weight
		sum += weight
	if sum <= 0.0001:
		return {_default_key(field_kind): 1.0}
	for key in out.keys():
		out[key] = float(out.get(key, 0.0)) / sum
	return out


func world_uv(world_rect: Rect2, world_position: Vector3) -> Vector2:
	if absf(world_rect.size.x) <= 0.0001 or absf(world_rect.size.y) <= 0.0001:
		return Vector2.ZERO
	return Vector2(
		clampf((world_position.x - world_rect.position.x) / world_rect.size.x, 0.0, 1.0),
		clampf((world_position.z - world_rect.position.y) / world_rect.size.y, 0.0, 1.0)
	)


func _default_key(field_kind: String) -> String:
	return "grassland" if field_kind.strip_edges().to_lower() == BIOME_FIELD else "none"


func _ensure_target_directory(scene_path: String, terrain_path: String) -> String:
	var normalized_scene := _sanitize_path_token(scene_path.get_basename().get_file())
	var normalized_terrain := _sanitize_path_token(terrain_path)
	var target_dir := "res://data/authoring/terrain_procgen/%s/%s" % [normalized_scene, normalized_terrain]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target_dir))
	return target_dir


func _sanitize_path_token(text: String) -> String:
	var normalized := text.strip_edges().to_lower()
	if normalized.is_empty():
		return "unnamed"
	var output := ""
	for index in range(normalized.length()):
		var token := normalized.substr(index, 1)
		if token.is_valid_identifier() or token.is_valid_int():
			output += token
		else:
			output += "_"
	while output.contains("__"):
		output = output.replace("__", "_")
	output = output.trim_prefix("_").trim_suffix("_")
	return output if not output.is_empty() else "unnamed"


func _world_from_rect(world_rect: Rect2, u: float, v: float) -> Vector3:
	return Vector3(
		world_rect.position.x + world_rect.size.x * u,
		0.0,
		world_rect.position.y + world_rect.size.y * v
	)


func _sample_bilinear_color(image: Image, uv: Vector2) -> Color:
	if image == null or image.is_empty():
		return Color.WHITE
	var width := maxi(image.get_width(), 1)
	var height := maxi(image.get_height(), 1)
	var fx := clampf(uv.x, 0.0, 1.0) * float(maxi(width - 1, 0))
	var fy := clampf(uv.y, 0.0, 1.0) * float(maxi(height - 1, 0))
	var x0 := clampi(int(floor(fx)), 0, maxi(width - 1, 0))
	var y0 := clampi(int(floor(fy)), 0, maxi(height - 1, 0))
	var x1 := clampi(x0 + 1, 0, maxi(width - 1, 0))
	var y1 := clampi(y0 + 1, 0, maxi(height - 1, 0))
	var tx := fx - float(x0)
	var ty := fy - float(y0)
	var c00 := image.get_pixel(x0, y0)
	var c10 := image.get_pixel(x1, y0)
	var c01 := image.get_pixel(x0, y1)
	var c11 := image.get_pixel(x1, y1)
	var top := c00.lerp(c10, tx)
	var bottom := c01.lerp(c11, tx)
	return top.lerp(bottom, ty)


func _terrain_height_and_slope(terrain_node: Node3D, world_position: Vector3) -> Dictionary:
	var data := terrain_node.get("data") as Object if terrain_node != null else null
	var height := 0.0
	var normal := Vector3.UP
	if data != null and data.has_method("get_height"):
		height = float(data.call("get_height", world_position))
	if data != null and data.has_method("get_normal"):
		var normal_variant: Variant = data.call("get_normal", Vector3(world_position.x, height, world_position.z))
		if normal_variant is Vector3 and (normal_variant as Vector3).length_squared() > 0.000001:
			normal = (normal_variant as Vector3).normalized()
	var slope := rad_to_deg(acos(clampf(normal.dot(Vector3.UP), -1.0, 1.0)))
	return {"height": height, "slope": slope, "normal": normal}


func _resolve_temperature_band(
	v: float,
	temperature: float,
	altitude: float,
	cold_mix: float,
	temperate_mix: float,
	warm_mix: float,
	params: Dictionary
) -> String:
	var best_band := "temperate"
	var best_score := -INF
	var equator_factor := 1.0 - absf(v - 0.5) * 2.0
	var pole_factor := absf(v - 0.5) * 2.0
	var temperate_factor := clampf(1.0 - absf(equator_factor - 0.5) * 2.0, 0.0, 1.0)
	var snow_enabled := bool(params.get("snow_enabled", true))
	var snow_line := float(params.get("snow_line", 96.0))
	var altitude_cold_bias := 0.0
	if snow_enabled and altitude > snow_line:
		altitude_cold_bias = clampf((altitude - snow_line) / maxf(24.0, snow_line * 0.35), 0.0, 0.55)
	var candidates := [
		{
			"band": "cold",
			"enabled": cold_mix > 0.0001,
			"score": maxf(
				pole_factor * 1.35
				+ maxf(0.5 - temperature, 0.0) * 1.1
				+ altitude_cold_bias,
				0.0
			) * maxf(cold_mix, 0.001),
		},
		{
			"band": "temperate",
			"enabled": temperate_mix > 0.0001,
			"score": maxf(
				temperate_factor * 1.4
				+ (1.0 - absf(temperature - 0.5) * 2.0) * 0.45
				- altitude_cold_bias * 0.35,
				0.0
			) * maxf(temperate_mix, 0.001),
		},
		{
			"band": "warm",
			"enabled": warm_mix > 0.0001,
			"score": maxf(
				equator_factor * 1.5
				+ maxf(temperature - 0.5, 0.0) * 1.15
				- altitude_cold_bias * 0.65,
				0.0
			) * maxf(warm_mix, 0.001),
		},
	]
	for candidate_any: Variant in candidates:
		var candidate := candidate_any as Dictionary
		if candidate.is_empty() or not bool(candidate.get("enabled", false)):
			continue
		var score := float(candidate.get("score", 0.0))
		if score > best_score:
			best_score = score
			best_band = String(candidate.get("band", "temperate"))
	if best_score < 0.0:
		return "temperate"
	return best_band


func _resolve_moisture_band(humidity: float) -> String:
	if humidity <= 0.34:
		return "arid"
	if humidity >= 0.68:
		return "humid"
	return "neutral"


func _shore_proximity_weight(altitude: float, params: Dictionary) -> float:
	var shore_enabled := bool(params.get("shore_enabled", true))
	if not shore_enabled:
		return 0.0
	var shore_line := float(params.get("shore_line", 2.0))
	var wetland_band := 6.0
	if altitude <= shore_line:
		return 1.0
	if altitude >= shore_line + wetland_band:
		return 0.0
	return clampf(1.0 - ((altitude - shore_line) / wetland_band), 0.0, 1.0)


func _resolve_cover_density(
	temperature_band: String,
	moisture_band: String,
	temperature: float,
	humidity: float,
	altitude: float,
	slope: float,
	params: Dictionary
) -> String:
	var density_score := 0.5
	density_score += (humidity - 0.5) * 0.9
	density_score -= clampf(slope / 60.0, 0.0, 1.0) * 0.38
	var snow_enabled := bool(params.get("snow_enabled", true))
	var snow_line := float(params.get("snow_line", 96.0))
	var shore_weight := _shore_proximity_weight(altitude, params)
	if snow_enabled and altitude > snow_line:
		density_score -= clampf((altitude - snow_line) / maxf(24.0, snow_line * 0.35), 0.0, 0.45)
	match temperature_band:
		"cold":
			density_score -= 0.08
		"warm":
			density_score += 0.04
	match moisture_band:
		"arid":
			density_score -= 0.22
		"humid":
			density_score += 0.16
	if temperature <= 0.2:
		density_score -= 0.12
	if slope <= 12.0 and humidity >= 0.74:
		density_score += 0.08
	density_score += shore_weight * 0.18
	if density_score <= 0.33:
		return "barren"
	if density_score <= 0.66:
		return "sparse"
	return "dense"


func _is_wetland_candidate(moisture_band: String, humidity: float, altitude: float, slope: float, params: Dictionary) -> bool:
	var shore_weight := _shore_proximity_weight(altitude, params)
	if shore_weight >= 0.45 and slope <= 22.0:
		return true
	if moisture_band != "humid":
		return false
	if slope > 16.0:
		return false
	if shore_weight >= 0.15:
		return true
	return humidity >= 0.78 and slope <= 10.0


func _resolve_biome_key_from_axes(
	temperature_band: String,
	moisture_band: String,
	density_band: String,
	temperature: float,
	humidity: float,
	altitude: float,
	slope: float,
	snow_enabled: bool,
	snow_line: float,
	burned_threshold: float,
	burned_noise: float,
	params: Dictionary
) -> String:
	if snow_enabled and altitude > snow_line + 10.0:
		return "snowfield"
	match temperature_band:
		"cold":
			if snow_enabled and (temperature <= 0.2 or altitude > snow_line + 4.0):
				return "snowfield"
			return "tundra"
		"warm":
			if moisture_band == "arid" or density_band == "barren":
				return "ashen_sands" if burned_noise >= 0.46 else "desert"
			if _is_wetland_candidate(moisture_band, humidity, altitude, slope, params):
				return "wetland"
			if humidity < 0.58:
				return "desert"
			if humidity >= 0.72:
				return "jungle"
			if density_band == "dense":
				return "dense_forest"
			if density_band == "sparse":
				return "sparse_forest" if humidity >= 0.62 else "grassland"
			return "grassland"
		_:
			if _is_wetland_candidate(moisture_band, humidity, altitude, slope, params):
				return "wetland"
			if density_band == "dense":
				return "dense_forest"
			if density_band == "sparse":
				return "sparse_forest"
			return "grassland"


func _generate_biome_key(
	world_position: Vector3,
	v: float,
	terrain_node: Node3D,
	climate_noise: FastNoiseLite,
	moisture_noise: FastNoiseLite,
	params: Dictionary
) -> String:
	var terrain := _terrain_height_and_slope(terrain_node, world_position)
	var altitude := float(terrain.get("height", 0.0))
	var temperature := 0.5
	temperature += float(params.get("temperature_bias", 0.0))
	var equator_factor := 1.0 - absf(v - 0.5) * 2.0
	var pole_factor := 1.0 - equator_factor
	temperature += equator_factor * float(params.get("equator_heat", 0.35))
	temperature -= pole_factor * float(params.get("pole_coldness", 0.35))
	temperature += (v - 0.5) * float(params.get("north_south_skew", 0.0))
	temperature += climate_noise.get_noise_2d(world_position.x, world_position.z) * 0.25
	var cold_mix := maxf(float(params.get("cold_mix", 1.0)), 0.0)
	var temperate_mix := maxf(float(params.get("temperate_mix", 1.0)), 0.0)
	var warm_mix := maxf(float(params.get("warm_mix", 1.0)), 0.0)
	var total_mix := maxf(cold_mix + temperate_mix + warm_mix, 0.001)
	var climate_bias := ((warm_mix - cold_mix) / total_mix) * 0.42
	temperature += climate_bias
	var snow_enabled := bool(params.get("snow_enabled", true))
	var snow_line := float(params.get("snow_line", 96.0))
	if snow_enabled and altitude > snow_line:
		temperature -= clampf((altitude - snow_line) / maxf(16.0, snow_line * 0.5), 0.0, 0.6)
	var humidity := 0.5 + float(params.get("humidity_bias", 0.0))
	humidity += moisture_noise.get_noise_2d(world_position.x, world_position.z) * 0.35
	var shore_weight := _shore_proximity_weight(altitude, params)
	humidity = maxf(humidity, 0.56 + shore_weight * 0.34)
	temperature = clampf(temperature, 0.0, 1.0)
	humidity = clampf(humidity, 0.0, 1.0)
	var temperature_band := _resolve_temperature_band(v, temperature, altitude, cold_mix, temperate_mix, warm_mix, params)
	var moisture_band := _resolve_moisture_band(humidity)
	var density_band := _resolve_cover_density(
		temperature_band,
		moisture_band,
		temperature,
		humidity,
		altitude,
		float(terrain.get("slope", 0.0)),
		params
	)
	var burned_threshold := float(params.get("burned_threshold", 1.1))
	var burned_noise := absf(climate_noise.get_noise_2d(world_position.x + 913.0, world_position.z - 471.0))
	return _resolve_biome_key_from_axes(
		temperature_band,
		moisture_band,
		density_band,
		temperature,
		humidity,
		altitude,
		float(terrain.get("slope", 0.0)),
		snow_enabled,
		snow_line,
		burned_threshold,
		burned_noise,
		params
	)


func _generate_topology_key(
	world_position: Vector3,
	terrain_node: Node3D,
	detail_noise: FastNoiseLite,
	params: Dictionary
) -> String:
	var terrain := _terrain_height_and_slope(terrain_node, world_position)
	var slope := float(terrain.get("slope", 0.0))
	var macro := detail_noise.get_noise_2d(world_position.x, world_position.z)
	if slope >= float(params.get("cliff_slope_min", 52.0)):
		return "cliff_force"
	if macro >= float(params.get("rock_cluster_threshold", 0.62)):
		return "rock_cluster"
	if macro <= float(params.get("clearing_threshold", -0.35)):
		return "clearing"
	if macro >= float(params.get("plant_cluster_threshold", 0.58)):
		return "plant_cluster"
	return "none"
