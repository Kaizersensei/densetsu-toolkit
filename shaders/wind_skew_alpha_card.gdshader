shader_type spatial;
render_mode depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

global uniform bool densetsu_calendar_available;
global uniform int densetsu_calendar_month;
global uniform int densetsu_calendar_day;
global uniform bool densetsu_calendar_leap_year;

group_uniforms surface;
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_scale : hint_range(0.0, 4.0, 0.01) = 1.0;
uniform sampler2D orm_texture : filter_linear_mipmap, repeat_enable;
uniform float ao_multiplier : hint_range(0.0, 4.0, 0.01) = 1.0;
uniform float roughness_multiplier : hint_range(0.0, 4.0, 0.01) = 1.0;
uniform float metallic_multiplier : hint_range(0.0, 4.0, 0.01) = 1.0;
uniform float specular_multiplier : hint_range(0.0, 4.0, 0.01) = 1.0;
uniform float default_ao : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float default_roughness : hint_range(0.0, 1.0, 0.01) = 0.6;
uniform float default_metallic : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform float default_specular : hint_range(0.0, 1.0, 0.01) = 0.08;
uniform bool use_orm_texture = false;
uniform bool use_normal_texture = false;
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_offset = vec2(0.0);

group_uniforms seasonal_color;
uniform bool seasonal_color_enabled = true;
uniform bool use_calendar_globals = true;
uniform int current_month : hint_range(1, 12) = 3;
uniform int current_day : hint_range(1, 31) = 14;
uniform bool leap_year = false;
uniform float season_crossfade_days : hint_range(0.01, 45.0) = 10.0;
uniform int fallback_season_index : hint_range(0, 3) = 1;
uniform float fallback_season_crossfade : hint_range(0.0, 1.0) = 0.0;
uniform vec4 seasonal_color_spring : source_color = vec4(0.93, 1.0, 0.92, 1.0);
uniform vec4 seasonal_color_summer : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 seasonal_color_autumn : source_color = vec4(1.0, 0.84, 0.62, 1.0);
uniform vec4 seasonal_color_winter : source_color = vec4(0.88, 0.92, 1.0, 1.0);

group_uniforms seasonal_overlay;
uniform bool seasonal_overlay_enabled = false;
uniform bool seasonal_overlay_use_instance_hash = true;
uniform float seasonal_overlay_presence_softness : hint_range(0.0, 0.5, 0.001) = 0.05;
uniform sampler2D spring_overlay_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 spring_overlay_tint : source_color = vec4(1.0);
uniform float spring_overlay_opacity : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float spring_overlay_presence : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform sampler2D summer_overlay_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 summer_overlay_tint : source_color = vec4(1.0);
uniform float summer_overlay_opacity : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float summer_overlay_presence : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform sampler2D autumn_overlay_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 autumn_overlay_tint : source_color = vec4(1.0);
uniform float autumn_overlay_opacity : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float autumn_overlay_presence : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform sampler2D winter_overlay_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 winter_overlay_tint : source_color = vec4(1.0);
uniform float winter_overlay_opacity : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float winter_overlay_presence : hint_range(0.0, 1.0, 0.001) = 0.0;

group_uniforms lighting;
uniform int lighting_model : hint_enum("Physical", "Wrapped Foliage", "Soft Foliage", "Flat Stylized") = 2;
uniform int normal_model : hint_enum("Texture", "Page Flattened", "Card Volume", "View-Biased Volume") = 2;
uniform bool flip_backface_normals = true;
uniform float page_normal_flatten_strength : hint_range(0.0, 1.0, 0.01) = 0.45;
uniform float card_volume_strength : hint_range(0.0, 1.0, 0.01) = 0.55;
uniform float view_normal_bias_strength : hint_range(0.0, 1.0, 0.01) = 0.25;
uniform float roughness_soften : hint_range(0.0, 1.0, 0.01) = 0.12;
uniform float specular_suppression : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float backlight_strength : hint_range(0.0, 2.0, 0.01) = 0.28;
uniform float backlight_albedo_tint : hint_range(0.0, 1.0, 0.01) = 0.85;
uniform float rim_strength : hint_range(0.0, 1.0, 0.01) = 0.08;
uniform float rim_tint : hint_range(0.0, 1.0, 0.01) = 0.8;
uniform float ambient_wrap_emission : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform float sss_strength : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform float sss_transmittance_depth : hint_range(0.0, 8.0, 0.01) = 0.4;
uniform float sss_transmittance_boost : hint_range(0.0, 8.0, 0.01) = 0.0;

group_uniforms lighting_lod;
uniform bool use_lighting_lod = true;
uniform float lighting_lod_start_distance : hint_range(0.0, 2000.0, 0.1) = 20.0;
uniform float lighting_lod_end_distance : hint_range(0.0, 2000.0, 0.1) = 60.0;
uniform float far_normal_flatten_boost : hint_range(0.0, 1.0, 0.01) = 0.3;
uniform float far_view_bias_boost : hint_range(0.0, 1.0, 0.01) = 0.2;
uniform float far_specular_suppression_boost : hint_range(0.0, 1.0, 0.01) = 0.45;
uniform float far_backlight_boost : hint_range(0.0, 1.0, 0.01) = 0.1;
uniform float far_rim_boost : hint_range(0.0, 1.0, 0.01) = 0.04;

group_uniforms wind;
// Local uses mesh-space height/axis. World uses global XYZ for synchronized field-style bending.
uniform int skew_space : hint_enum("Local", "World") = 0;
// Mesh skew axis: this is the axis used to read per-vertex position for the bend mask.
uniform int skew_axis : hint_enum("X", "Y", "Z") = 1;

// Direction the mesh is pushed toward while bending.
uniform vec3 skew_direction = vec3(1.0, 0.0, 0.0);

// Angle range in degrees.
uniform float angle_min_deg : hint_range(-90.0, 90.0, 0.1) = -4.0;
uniform float angle_max_deg : hint_range(-90.0, 90.0, 0.1) = 6.0;

// One full oscillation length in seconds.
uniform float sine_period : hint_range(0.01, 120.0, 0.01) = 2.0;

// Optional phase offset if you want variation between materials.
uniform float phase_offset : hint_range(-6.28318, 6.28318, 0.001) = 0.0;
uniform float instance_phase_jitter : hint_range(0.0, 6.28318, 0.001) = 1.2;

// Pivot along selected axis. Usually 0.0 if mesh base is near origin.
uniform float pivot = 0.0;

group_uniforms falloff;
// Falloff controls.
// false = uniform (all vertices affected equally)
// true  = weighted by selected axis position and curve.
uniform bool weighted_falloff = true;
uniform float falloff_min = 0.0;
uniform float falloff_max = 1.0;
uniform float falloff_curve : hint_range(0.01, 8.0, 0.01) = 1.5;

group_uniforms noise;
// Optional world-space desync so nearby meshes do not move in perfect sync.
uniform bool use_world_noise = true;
uniform float noise_scale : hint_range(0.001, 10.0, 0.001) = 0.2;
uniform float noise_speed : hint_range(0.0, 10.0, 0.01) = 0.6;
uniform float noise_phase_strength : hint_range(0.0, 6.28318, 0.001) = 1.1;
uniform float noise_amplitude_strength : hint_range(0.0, 1.0, 0.001) = 0.3;

group_uniforms alpha;
// Card variant: double-sided alpha scissor by default for foliage/billboard planes.
uniform int alpha_mode : hint_enum("Opaque", "Blend", "Scissor") = 2;
uniform float opacity : hint_range(0.0, 1.0, 0.001) = 1.0;
uniform bool use_alpha_scissor = true;
uniform float alpha_scissor_threshold : hint_range(0.0, 1.0, 0.001) = 0.5;
uniform float alpha_bias : hint_range(-1.0, 1.0, 0.001) = 0.0;
uniform float alpha_power : hint_range(0.01, 4.0, 0.01) = 1.0;

group_uniforms lod;
uniform bool use_distance_lod = false;
// 0 disables skew cutoff. Positive values disable vertex skew beyond this camera distance.
uniform float skew_disable_distance : hint_range(0.0, 1000.0, 0.1) = 0.0;
// Fade alpha from fade_start_distance to fade_end_distance. Equal/invalid values disable fading.
uniform float fade_start_distance : hint_range(0.0, 1000.0, 0.1) = 0.0;
uniform float fade_end_distance : hint_range(0.0, 1000.0, 0.1) = 0.0;
uniform bool y_billboard_enabled = false;
uniform float texture_lod_bias : hint_range(0.0, 8.0, 0.01) = 0.0;

group_uniforms card_density_lod;
uniform bool card_density_lod_enabled = false;
uniform float card_density_lod_start_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;
uniform float card_density_lod_end_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;
uniform float card_density_lod_min_fraction : hint_range(0.0, 1.0, 0.01) = 0.25;

group_uniforms trunk_follow;
uniform bool trunk_follow_enabled = false;
uniform vec3 trunk_follow_direction = vec3(1.0, 0.0, 0.0);
uniform float trunk_follow_amp : hint_range(0.0, 4.0, 0.001) = 0.08;
uniform float trunk_follow_speed : hint_range(0.0, 20.0, 0.001) = 0.9;
uniform float trunk_follow_freq_main : hint_range(0.0, 32.0, 0.001) = 1.35;
uniform float trunk_follow_gust_amount : hint_range(0.0, 4.0, 0.001) = 0.25;
uniform float trunk_follow_gust_speed : hint_range(0.0, 8.0, 0.001) = 0.16;
uniform float trunk_follow_rigidity_power : hint_range(0.01, 8.0, 0.01) = 1.6;
uniform float trunk_follow_strength : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float trunk_follow_disable_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;
uniform float trunk_follow_phase_jitter : hint_range(0.0, 6.28318, 0.001) = 0.45;

group_uniforms triplanar_overlay;
uniform bool triplanar_overlay_enabled = false;
uniform sampler2D triplanar_overlay_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 triplanar_overlay_tint : source_color = vec4(1.0);
uniform vec3 triplanar_overlay_scale = vec3(0.1, 0.1, 0.1);
uniform vec3 triplanar_overlay_offset = vec3(0.0);
uniform float triplanar_overlay_sharpness : hint_range(1.0, 16.0, 0.1) = 4.0;
uniform float triplanar_overlay_strength : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform int triplanar_overlay_blend_mode : hint_enum("Mix", "Multiply", "Overlay", "Soft Light") = 1;

varying float v_camera_distance;
varying vec3 v_world_position;
varying vec3 v_world_normal;
varying vec3 v_view_tangent;
varying vec3 v_view_binormal;
varying vec3 v_view_direction;
varying vec4 v_instance_color;
varying vec4 v_instance_custom;


float _axis_value(vec3 v, int axis_id) {
	if (axis_id == 0) {
		return v.x;
	}
	if (axis_id == 1) {
		return v.y;
	}
	return v.z;
}


vec3 _axis_vector(int axis_id) {
	if (axis_id == 0) {
		return vec3(1.0, 0.0, 0.0);
	}
	if (axis_id == 1) {
		return vec3(0.0, 1.0, 0.0);
	}
	return vec3(0.0, 0.0, 1.0);
}

float _hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float _value_noise(vec2 uv) {
	vec2 i = floor(uv);
	vec2 f = fract(uv);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = _hash12(i + vec2(0.0, 0.0));
	float b = _hash12(i + vec2(1.0, 0.0));
	float c = _hash12(i + vec2(0.0, 1.0));
	float d = _hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float _overlay_channel(float base, float overlay) {
	if (base < 0.5) {
		return 2.0 * base * overlay;
	}
	return 1.0 - 2.0 * (1.0 - base) * (1.0 - overlay);
}

vec3 _blend_overlay(vec3 base, vec3 overlay) {
	return vec3(
		_overlay_channel(base.r, overlay.r),
		_overlay_channel(base.g, overlay.g),
		_overlay_channel(base.b, overlay.b)
	);
}

float _soft_light_channel(float base, float overlay) {
	if (overlay < 0.5) {
		return base - (1.0 - 2.0 * overlay) * base * (1.0 - base);
	}
	return base + (2.0 * overlay - 1.0) * (sqrt(max(base, 0.0)) - base);
}

vec3 _blend_soft_light(vec3 base, vec3 overlay) {
	return vec3(
		_soft_light_channel(base.r, overlay.r),
		_soft_light_channel(base.g, overlay.g),
		_soft_light_channel(base.b, overlay.b)
	);
}

vec3 _apply_overlay_blend(vec3 base, vec3 overlay, int blend_mode, float strength) {
	vec3 blended = overlay;
	if (blend_mode == 1) {
		blended = base * overlay;
	} else if (blend_mode == 2) {
		blended = _blend_overlay(base, overlay);
	} else if (blend_mode == 3) {
		blended = _blend_soft_light(base, overlay);
	}
	return mix(base, blended, clamp(strength, 0.0, 1.0));
}

vec3 _sample_triplanar_overlay(vec3 world_position, vec3 world_normal) {
	vec3 abs_normal = abs(normalize(world_normal));
	vec3 weights = pow(max(abs_normal, vec3(0.0001)), vec3(max(triplanar_overlay_sharpness, 1.0)));
	weights /= max(weights.x + weights.y + weights.z, 0.0001);

	vec3 scaled_pos = (world_position + triplanar_overlay_offset) * max(triplanar_overlay_scale, vec3(0.000001));
	vec4 sample_x = textureLod(triplanar_overlay_texture, scaled_pos.yz, texture_lod_bias);
	vec4 sample_y = textureLod(triplanar_overlay_texture, scaled_pos.xz, texture_lod_bias);
	vec4 sample_z = textureLod(triplanar_overlay_texture, scaled_pos.xy, texture_lod_bias);
	vec4 triplanar_sample = sample_x * weights.x + sample_y * weights.y + sample_z * weights.z;
	return triplanar_sample.rgb * triplanar_overlay_tint.rgb;
}

int _days_in_month(int month_value, bool is_leap) {
	if (month_value == 2) {
		return is_leap ? 29 : 28;
	}
	if (month_value == 4 || month_value == 6 || month_value == 9 || month_value == 11) {
		return 30;
	}
	return 31;
}

int _day_of_year_from_calendar(int month_value, int day_value, bool is_leap) {
	int clamped_month = clamp(month_value, 1, 12);
	int clamped_day = clamp(day_value, 1, _days_in_month(clamped_month, is_leap));
	int total = clamped_day;
	for (int month_index = 1; month_index < clamped_month; month_index++) {
		total += _days_in_month(month_index, is_leap);
	}
	return total;
}

float _wrapped_days_since(float current_doy, float start_doy, float year_length) {
	return current_doy >= start_doy ? current_doy - start_doy : current_doy + year_length - start_doy;
}

vec4 _season_weights(float current_doy, float year_length, float fade_days, float spring_start, float summer_start, float autumn_start, float winter_start) {
	float fade = max(fade_days, 0.01);
	vec4 weights = vec4(0.0);

	if (current_doy >= winter_start || current_doy < spring_start) {
		float since_start = _wrapped_days_since(current_doy, winter_start, year_length);
		float t = clamp(since_start / fade, 0.0, 1.0);
		weights.z = 1.0 - t;
		weights.w = t;
		return weights;
	}
	if (current_doy < summer_start) {
		float since_start = _wrapped_days_since(current_doy, spring_start, year_length);
		float t = clamp(since_start / fade, 0.0, 1.0);
		weights.w = 1.0 - t;
		weights.x = t;
		return weights;
	}
	if (current_doy < autumn_start) {
		float since_start = _wrapped_days_since(current_doy, summer_start, year_length);
		float t = clamp(since_start / fade, 0.0, 1.0);
		weights.x = 1.0 - t;
		weights.y = t;
		return weights;
	}
	float since_start = _wrapped_days_since(current_doy, autumn_start, year_length);
	float t = clamp(since_start / fade, 0.0, 1.0);
	weights.y = 1.0 - t;
	weights.z = t;
	return weights;
}

vec4 _fallback_season_weights(int season_index, float crossfade) {
	float t = clamp(crossfade, 0.0, 1.0);
	if (season_index == 0) {
		return vec4(1.0 - t, t, 0.0, 0.0);
	}
	if (season_index == 1) {
		return vec4(0.0, 1.0 - t, t, 0.0);
	}
	if (season_index == 2) {
		return vec4(0.0, 0.0, 1.0 - t, t);
	}
	return vec4(t, 0.0, 0.0, 1.0 - t);
}

vec4 _resolve_season_weights() {
	bool calendar_available = use_calendar_globals && densetsu_calendar_available;
	bool active_leap_year = calendar_available ? densetsu_calendar_leap_year : leap_year;
	int active_month = calendar_available ? densetsu_calendar_month : current_month;
	int active_day = calendar_available ? densetsu_calendar_day : current_day;
	if (calendar_available) {
		float year_length = active_leap_year ? 366.0 : 365.0;
		float current_doy = float(_day_of_year_from_calendar(active_month, active_day, active_leap_year));
		float spring_start = float(_day_of_year_from_calendar(3, 20, active_leap_year));
		float summer_start = float(_day_of_year_from_calendar(6, 21, active_leap_year));
		float autumn_start = float(_day_of_year_from_calendar(9, 22, active_leap_year));
		float winter_start = float(_day_of_year_from_calendar(12, 21, active_leap_year));
		return _season_weights(current_doy, year_length, season_crossfade_days, spring_start, summer_start, autumn_start, winter_start);
	}
	return _fallback_season_weights(clamp(fallback_season_index, 0, 3), fallback_season_crossfade);
}

vec4 _seasonal_color_tint(vec4 season_weights_value) {
	if (!seasonal_color_enabled) {
		return vec4(1.0);
	}
	return
		seasonal_color_spring * season_weights_value.x +
		seasonal_color_summer * season_weights_value.y +
		seasonal_color_autumn * season_weights_value.z +
		seasonal_color_winter * season_weights_value.w;
}

float _presence_gate(float hash_value, float presence_value, float softness) {
	float presence = clamp(presence_value, 0.0, 1.0);
	float fade = max(softness, 0.0);
	if (fade <= 0.0001) {
		return hash_value <= presence ? 1.0 : 0.0;
	}
	float low = clamp(presence - fade, 0.0, 1.0);
	float high = clamp(presence + fade, 0.0, 1.0);
	if (hash_value <= low) {
		return 1.0;
	}
	if (hash_value >= high) {
		return 0.0;
	}
	return 1.0 - smoothstep(low, high, hash_value);
}

vec4 _sample_seasonal_overlay(vec2 surface_uv, vec4 season_weights_value, float instance_hash) {
	vec4 spring_sample = textureLod(spring_overlay_texture, surface_uv, texture_lod_bias) * spring_overlay_tint;
	vec4 summer_sample = textureLod(summer_overlay_texture, surface_uv, texture_lod_bias) * summer_overlay_tint;
	vec4 autumn_sample = textureLod(autumn_overlay_texture, surface_uv, texture_lod_bias) * autumn_overlay_tint;
	vec4 winter_sample = textureLod(winter_overlay_texture, surface_uv, texture_lod_bias) * winter_overlay_tint;
	vec4 overlay_color =
		spring_sample * season_weights_value.x +
		summer_sample * season_weights_value.y +
		autumn_sample * season_weights_value.z +
		winter_sample * season_weights_value.w;
	float overlay_opacity =
		spring_overlay_opacity * season_weights_value.x +
		summer_overlay_opacity * season_weights_value.y +
		autumn_overlay_opacity * season_weights_value.z +
		winter_overlay_opacity * season_weights_value.w;
	float overlay_presence =
		spring_overlay_presence * season_weights_value.x +
		summer_overlay_presence * season_weights_value.y +
		autumn_overlay_presence * season_weights_value.z +
		winter_overlay_presence * season_weights_value.w;
	float presence_mask = seasonal_overlay_use_instance_hash ? _presence_gate(instance_hash, overlay_presence, seasonal_overlay_presence_softness) : clamp(overlay_presence, 0.0, 1.0);
	overlay_color.a *= clamp(overlay_opacity, 0.0, 1.0) * presence_mask;
	return overlay_color;
}

vec3 _safe_normalize(vec3 value, vec3 fallback) {
	float len_sq = dot(value, value);
	if (len_sq <= 0.0000001) {
		return fallback;
	}
	return value * inversesqrt(len_sq);
}

vec3 _unpack_tangent_normal(vec3 packed_normal, float scale) {
	vec3 tangent_normal = packed_normal * 2.0 - 1.0;
	tangent_normal.xy *= scale;
	float xy_len_sq = clamp(dot(tangent_normal.xy, tangent_normal.xy), 0.0, 1.0);
	tangent_normal.z = sqrt(max(1.0 - xy_len_sq, 0.0));
	return _safe_normalize(tangent_normal, vec3(0.0, 0.0, 1.0));
}

vec3 _sample_view_space_normal(vec2 surface_uv, vec3 geometric_normal, vec3 tangent_basis, vec3 binormal_basis) {
	if (!use_normal_texture) {
		return geometric_normal;
	}

	float tangent_len_sq = dot(tangent_basis, tangent_basis);
	float binormal_len_sq = dot(binormal_basis, binormal_basis);
	if (tangent_len_sq <= 0.0001 || binormal_len_sq <= 0.0001) {
		return geometric_normal;
	}
	vec3 tangent = tangent_basis * inversesqrt(tangent_len_sq);
	vec3 binormal = binormal_basis * inversesqrt(binormal_len_sq);

	vec3 tangent_normal = _unpack_tangent_normal(textureLod(normal_texture, surface_uv, texture_lod_bias).rgb, normal_scale);
	vec3 sampled_normal = tangent * tangent_normal.x + binormal * tangent_normal.y + geometric_normal * tangent_normal.z;
	return _safe_normalize(sampled_normal, geometric_normal);
}

float _lighting_lod_factor() {
	if (!use_lighting_lod || lighting_lod_end_distance <= lighting_lod_start_distance) {
		return 0.0;
	}
	return clamp(
		smoothstep(lighting_lod_start_distance, lighting_lod_end_distance, v_camera_distance),
		0.0,
		1.0
	);
}

vec3 _shape_card_normal(vec3 surface_normal, vec3 geometric_normal, vec3 view_direction, float lod_factor) {
	float flatten = clamp(page_normal_flatten_strength + far_normal_flatten_boost * lod_factor, 0.0, 1.0);
	float view_bias = clamp(view_normal_bias_strength + far_view_bias_boost * lod_factor, 0.0, 1.0);
	vec3 view_facing_normal = _safe_normalize(view_direction, geometric_normal);
	vec3 flattened_normal = _safe_normalize(mix(surface_normal, geometric_normal, flatten), geometric_normal);
	vec3 volume_normal = _safe_normalize(mix(flattened_normal, view_facing_normal, card_volume_strength), flattened_normal);
	vec3 view_biased_normal = _safe_normalize(mix(volume_normal, view_facing_normal, view_bias), volume_normal);

	if (normal_model == 0) {
		return surface_normal;
	}
	if (normal_model == 1) {
		return flattened_normal;
	}
	if (normal_model == 2) {
		return volume_normal;
	}
	return view_biased_normal;
}

void vertex() {
	if (y_billboard_enabled) {
		mat3 model_basis = mat3(MODEL_MATRIX);
		mat3 inverse_model_basis = inverse(model_basis);
		float scale_x = length(model_basis[0]);
		float scale_y = length(model_basis[1]);
		float scale_z = length(model_basis[2]);
		vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 to_camera = INV_VIEW_MATRIX[3].xyz - world_origin;
		to_camera.y = 0.0;
		if (dot(to_camera, to_camera) > 0.000001) {
			vec3 billboard_normal_world = normalize(to_camera);
			vec3 billboard_right_world = normalize(cross(vec3(0.0, 1.0, 0.0), billboard_normal_world));
			vec3 billboard_up_world = vec3(0.0, 1.0, 0.0);
			vec3 billboard_right_local = normalize(inverse_model_basis * (billboard_right_world * max(scale_x, 0.0001)));
			vec3 billboard_up_local = normalize(inverse_model_basis * (billboard_up_world * max(scale_y, 0.0001)));
			vec3 billboard_normal_local = normalize(inverse_model_basis * (billboard_normal_world * max(scale_z, 0.0001)));
			vec3 source_local = VERTEX;
			VERTEX = billboard_right_local * source_local.x + billboard_up_local * source_local.y + billboard_normal_local * source_local.z;
			NORMAL = billboard_normal_local;
			TANGENT = billboard_right_local;
			BINORMAL = normalize(cross(billboard_normal_local, billboard_right_local));
		}
	}
	float period = max(sine_period, 0.01);
	float phase = (TIME / period) * 6.28318530718 + phase_offset;
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_position = world_pos;
	v_world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	v_view_tangent = MODELVIEW_NORMAL_MATRIX * TANGENT;
	v_view_binormal = MODELVIEW_NORMAL_MATRIX * BINORMAL;
	v_instance_color = COLOR;
	v_instance_custom = INSTANCE_CUSTOM;
	vec3 camera_world_pos = INV_VIEW_MATRIX[3].xyz;
	v_camera_distance = distance(world_pos, camera_world_pos);
	bool skew_lod_disabled = use_distance_lod && skew_disable_distance > 0.0 && v_camera_distance > skew_disable_distance;
	bool trunk_follow_lod_disabled = use_distance_lod && trunk_follow_disable_distance > 0.0 && v_camera_distance > trunk_follow_disable_distance;

	// Stable per-instance jitter derived from object world origin.
	vec3 obj_origin = vec3(MODEL_MATRIX[3].x, MODEL_MATRIX[3].y, MODEL_MATRIX[3].z);
	float instance_rand = _hash12(obj_origin.xz * 0.173);
	phase += (instance_rand * 2.0 - 1.0) * instance_phase_jitter;

	float amp = 1.0;
	if (use_world_noise) {
		vec2 noise_uv = world_pos.xz * noise_scale + vec2(TIME * noise_speed, TIME * noise_speed * 0.37);
		float n = _value_noise(noise_uv); // 0..1
		phase += (n * 2.0 - 1.0) * noise_phase_strength;
		amp = mix(1.0 - noise_amplitude_strength, 1.0 + noise_amplitude_strength, n);
	}

	float osc01 = sin(phase) * 0.5 + 0.5;
	float angle_rad = radians(mix(angle_min_deg, angle_max_deg, osc01) * amp);

	if (trunk_follow_enabled && !trunk_follow_lod_disabled) {
		float anchor_u = clamp(v_instance_custom.g, 0.0, 1.0);
		float flex = pow(anchor_u, max(trunk_follow_rigidity_power, 0.01));
		float trunk_phase = TIME * trunk_follow_speed + anchor_u * trunk_follow_freq_main;
		float trunk_main = sin(trunk_phase);
		float trunk_gust = 1.0 + trunk_follow_gust_amount * sin(TIME * trunk_follow_gust_speed);
		vec3 trunk_dir = trunk_follow_direction;
		float trunk_dir_len = length(trunk_dir);
		if (trunk_dir_len >= 0.0001) {
			trunk_dir /= trunk_dir_len;
			vec3 trunk_world_displacement = trunk_dir * (trunk_main * trunk_follow_amp * trunk_gust * flex * trunk_follow_strength);
			mat3 inverse_model_basis = inverse(mat3(MODEL_MATRIX));
			vec3 trunk_local_displacement = inverse_model_basis * trunk_world_displacement;
			VERTEX += trunk_local_displacement;
		}
	}

	bool world_skew = skew_space == 1;
	vec3 space_pos = world_skew ? world_pos : VERTEX;
	float axis_pos = _axis_value(space_pos, skew_axis);
	float axis_distance = axis_pos - pivot;

	float falloff = 1.0;
	if (weighted_falloff) {
		float span = max(abs(falloff_max - falloff_min), 0.0001);
		float t = clamp((axis_pos - falloff_min) / span, 0.0, 1.0);
		falloff = pow(t, max(falloff_curve, 0.01));
	}

	vec3 axis_vec = _axis_vector(skew_axis);
	vec3 dir = skew_direction;

	// Remove axis component so skew stays orthogonal to the selected axis.
	dir -= axis_vec * dot(dir, axis_vec);
	float dir_len = length(dir);
	if (!skew_lod_disabled && dir_len >= 0.0001) {
		dir /= dir_len;

		// Shear-like skew: displacement grows with distance from pivot.
		vec3 displacement = dir * (axis_distance * tan(angle_rad) * falloff);
		if (world_skew) {
			displacement = transpose(MODEL_NORMAL_MATRIX) * displacement;
		}
		VERTEX += displacement;
	}
	v_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_view_direction = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}


void fragment() {
	vec2 surface_uv = UV * uv_scale + uv_offset;
	vec4 season_weights_value = _resolve_season_weights();
	vec4 seasonal_tint = _seasonal_color_tint(season_weights_value);
	vec4 instance_tint = v_instance_color;
	float instance_hash = fract(v_instance_custom.r);
	vec4 albedo_sample = textureLod(albedo_texture, surface_uv, texture_lod_bias) * albedo_tint * instance_tint * seasonal_tint;
	vec3 orm_sample = vec3(default_ao, default_roughness, default_metallic);
	if (use_orm_texture) {
		orm_sample = textureLod(orm_texture, surface_uv, texture_lod_bias).rgb;
	}

	vec3 final_albedo = albedo_sample.rgb;
	if (triplanar_overlay_enabled) {
		final_albedo = _apply_overlay_blend(
			final_albedo,
			_sample_triplanar_overlay(v_world_position, v_world_normal),
			triplanar_overlay_blend_mode,
			triplanar_overlay_strength
		);
	}
	if (seasonal_overlay_enabled) {
		vec4 seasonal_overlay = _sample_seasonal_overlay(surface_uv, season_weights_value, instance_hash);
		final_albedo = mix(final_albedo, seasonal_overlay.rgb, clamp(seasonal_overlay.a, 0.0, 1.0));
	}

	float lod_factor = _lighting_lod_factor();
	vec3 geometric_normal = _safe_normalize(NORMAL, vec3(0.0, 0.0, 1.0));
	if (flip_backface_normals && !FRONT_FACING) {
		geometric_normal *= -1.0;
	}
	vec3 sampled_normal = _sample_view_space_normal(surface_uv, geometric_normal, v_view_tangent, v_view_binormal);
	vec3 shading_normal = _shape_card_normal(sampled_normal, geometric_normal, v_view_direction, lod_factor);
	NORMAL = shading_normal;

	ALBEDO = final_albedo;
	float out_alpha = clamp(albedo_sample.a * opacity, 0.0, 1.0);
	out_alpha = pow(out_alpha, max(alpha_power, 0.01));
	out_alpha = clamp(out_alpha + alpha_bias, 0.0, 1.0);
	if (card_density_lod_enabled && card_density_lod_end_distance > card_density_lod_start_distance) {
		float lod_t = smoothstep(card_density_lod_start_distance, card_density_lod_end_distance, v_camera_distance);
		float visible_fraction = mix(1.0, clamp(card_density_lod_min_fraction, 0.0, 1.0), lod_t);
		out_alpha *= _presence_gate(instance_hash, visible_fraction, 0.05);
	}
	if (use_distance_lod && fade_end_distance > fade_start_distance) {
		float fade = 1.0 - smoothstep(fade_start_distance, fade_end_distance, v_camera_distance);
		out_alpha *= clamp(fade, 0.0, 1.0);
	}
	bool scissor_active = use_alpha_scissor || alpha_mode == 2;
	ALPHA_SCISSOR_THRESHOLD = scissor_active ? alpha_scissor_threshold : 0.0;
	ALPHA = (alpha_mode != 0 || scissor_active) ? out_alpha : 1.0;
	AO = clamp(orm_sample.r * ao_multiplier, 0.0, 1.0);
	float final_roughness = clamp(orm_sample.g * roughness_multiplier, 0.0, 1.0);
	float final_specular = clamp(default_specular * specular_multiplier, 0.0, 1.0);
	float final_backlight = 0.0;
	float final_rim = 0.0;
	float final_sss_strength = 0.0;
	float final_sss_boost = 0.0;
	float final_ambient_wrap = 0.0;

	if (lighting_model == 1) {
		final_roughness = clamp(final_roughness + roughness_soften * 0.75, 0.0, 1.0);
		final_specular *= 1.0 - clamp(specular_suppression * 0.7, 0.0, 1.0);
		final_backlight = backlight_strength * 0.85;
		final_rim = rim_strength * 0.55;
		final_sss_strength = sss_strength * 0.35;
		final_sss_boost = sss_transmittance_boost * 0.35;
		final_ambient_wrap = ambient_wrap_emission * 0.35;
	} else if (lighting_model == 2) {
		final_roughness = clamp(final_roughness + roughness_soften, 0.0, 1.0);
		final_specular *= 1.0 - clamp(specular_suppression, 0.0, 1.0);
		final_backlight = backlight_strength;
		final_rim = rim_strength;
		final_sss_strength = sss_strength;
		final_sss_boost = sss_transmittance_boost;
		final_ambient_wrap = ambient_wrap_emission * 0.5;
	} else if (lighting_model == 3) {
		final_roughness = clamp(max(final_roughness, 0.82), 0.0, 1.0);
		final_specular *= 1.0 - clamp(max(specular_suppression, 0.95), 0.0, 1.0);
		final_backlight = max(backlight_strength * 1.1, 0.24);
		final_rim = max(rim_strength, 0.18);
		final_sss_strength = max(sss_strength, 0.08);
		final_sss_boost = max(sss_transmittance_boost, 0.15);
		final_ambient_wrap = max(ambient_wrap_emission, 0.03);
	}

	final_specular *= 1.0 - clamp(far_specular_suppression_boost * lod_factor, 0.0, 1.0);
	final_backlight += far_backlight_boost * lod_factor;
	final_rim += far_rim_boost * lod_factor;

	ROUGHNESS = clamp(final_roughness, 0.0, 1.0);
	METALLIC = clamp(orm_sample.b * metallic_multiplier, 0.0, 1.0);
	SPECULAR = clamp(final_specular, 0.0, 1.0);
	RIM = clamp(final_rim, 0.0, 1.0);
	RIM_TINT = clamp(rim_tint, 0.0, 1.0);
	BACKLIGHT = mix(vec3(1.0), final_albedo, clamp(backlight_albedo_tint, 0.0, 1.0)) * clamp(final_backlight, 0.0, 2.0);
	SSS_STRENGTH = clamp(final_sss_strength, 0.0, 1.0);
	SSS_TRANSMITTANCE_COLOR = vec4(final_albedo, 1.0);
	SSS_TRANSMITTANCE_DEPTH = max(sss_transmittance_depth, 0.0);
	SSS_TRANSMITTANCE_BOOST = max(final_sss_boost, 0.0);
	if (final_ambient_wrap > 0.0) {
		EMISSION = final_albedo * final_ambient_wrap;
	}
}
