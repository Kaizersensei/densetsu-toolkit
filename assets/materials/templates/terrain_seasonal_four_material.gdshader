shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

global uniform bool densetsu_calendar_available;
global uniform int densetsu_calendar_month;
global uniform int densetsu_calendar_day;
global uniform bool densetsu_calendar_leap_year;

group_uniforms calendar;
uniform bool use_calendar_globals = true;
uniform int current_month : hint_range(1, 12) = 3;
uniform int current_day : hint_range(1, 31) = 14;
uniform bool leap_year = false;
uniform float season_crossfade_days : hint_range(0.01, 45.0) = 10.0;
uniform int fallback_season_index : hint_range(0, 3) = 0;
uniform float fallback_season_crossfade : hint_range(0.0, 1.0) = 0.0;

group_uniforms spring_material;
uniform sampler2D spring_albedo_texture : source_color;
uniform vec4 spring_albedo_tint : source_color = vec4(1.0);
uniform sampler2D spring_normal_texture : hint_normal;
uniform float spring_normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform sampler2D spring_orm_texture;
uniform float spring_roughness_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float spring_metallic_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform vec2 spring_uv_scale = vec2(1.0);
uniform vec2 spring_uv_offset = vec2(0.0);

group_uniforms summer_material;
uniform sampler2D summer_albedo_texture : source_color;
uniform vec4 summer_albedo_tint : source_color = vec4(1.0);
uniform sampler2D summer_normal_texture : hint_normal;
uniform float summer_normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform sampler2D summer_orm_texture;
uniform float summer_roughness_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float summer_metallic_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform vec2 summer_uv_scale = vec2(1.0);
uniform vec2 summer_uv_offset = vec2(0.0);

group_uniforms autumn_material;
uniform sampler2D autumn_albedo_texture : source_color;
uniform vec4 autumn_albedo_tint : source_color = vec4(1.0);
uniform sampler2D autumn_normal_texture : hint_normal;
uniform float autumn_normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform sampler2D autumn_orm_texture;
uniform float autumn_roughness_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float autumn_metallic_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform vec2 autumn_uv_scale = vec2(1.0);
uniform vec2 autumn_uv_offset = vec2(0.0);

group_uniforms winter_material;
uniform sampler2D winter_albedo_texture : source_color;
uniform vec4 winter_albedo_tint : source_color = vec4(1.0);
uniform sampler2D winter_normal_texture : hint_normal;
uniform float winter_normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform sampler2D winter_orm_texture;
uniform float winter_roughness_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float winter_metallic_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform vec2 winter_uv_scale = vec2(1.0);
uniform vec2 winter_uv_offset = vec2(0.0);

int days_in_month(int month_value, bool is_leap) {
	if month_value == 2:
		return is_leap ? 29 : 28;
	if month_value == 4 || month_value == 6 || month_value == 9 || month_value == 11:
		return 30;
	return 31;
}

int day_of_year_from_calendar(int month_value, int day_value, bool is_leap) {
	int clamped_month = clamp(month_value, 1, 12);
	int clamped_day = clamp(day_value, 1, days_in_month(clamped_month, is_leap));
	int total = clamped_day;
	for (int month_index = 1; month_index < clamped_month; month_index++) {
		total += days_in_month(month_index, is_leap);
	}
	return total;
}

float wrapped_days_since(float current_doy, float start_doy, float year_length) {
	return current_doy >= start_doy ? current_doy - start_doy : current_doy + year_length - start_doy;
}

vec4 season_weights(float current_doy, float year_length, float fade_days, float spring_start, float summer_start, float autumn_start, float winter_start) {
	float fade = max(fade_days, 0.01);
	vec4 weights = vec4(0.0);

	if (current_doy >= winter_start || current_doy < spring_start) {
		float since_start = wrapped_days_since(current_doy, winter_start, year_length);
		float t = clamp(since_start / fade, 0.0, 1.0);
		weights.z = 1.0 - t;
		weights.w = t;
		return weights;
	}

	if (current_doy < summer_start) {
		float since_start = wrapped_days_since(current_doy, spring_start, year_length);
		float t = clamp(since_start / fade, 0.0, 1.0);
		weights.w = 1.0 - t;
		weights.x = t;
		return weights;
	}

	if (current_doy < autumn_start) {
		float since_start = wrapped_days_since(current_doy, summer_start, year_length);
		float t = clamp(since_start / fade, 0.0, 1.0);
		weights.x = 1.0 - t;
		weights.y = t;
		return weights;
	}

	float since_start = wrapped_days_since(current_doy, autumn_start, year_length);
	float t = clamp(since_start / fade, 0.0, 1.0);
	weights.y = 1.0 - t;
	weights.z = t;
	return weights;
}

vec4 fallback_season_weights(int season_index, float crossfade) {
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

vec2 apply_uv(vec2 base_uv, vec2 uv_scale, vec2 uv_offset) {
	return base_uv * uv_scale + uv_offset;
}

void fragment() {
	bool calendar_available = use_calendar_globals && densetsu_calendar_available;
	bool active_leap_year = calendar_available ? densetsu_calendar_leap_year : leap_year;
	int active_month = calendar_available ? densetsu_calendar_month : current_month;
	int active_day = calendar_available ? densetsu_calendar_day : current_day;
	vec4 weights;
	if (calendar_available) {
		float year_length = active_leap_year ? 366.0 : 365.0;
		float current_doy = float(day_of_year_from_calendar(active_month, active_day, active_leap_year));
		float spring_start = float(day_of_year_from_calendar(3, 20, active_leap_year));
		float summer_start = float(day_of_year_from_calendar(6, 21, active_leap_year));
		float autumn_start = float(day_of_year_from_calendar(9, 22, active_leap_year));
		float winter_start = float(day_of_year_from_calendar(12, 21, active_leap_year));
		weights = season_weights(current_doy, year_length, season_crossfade_days, spring_start, summer_start, autumn_start, winter_start);
	} else {
		weights = fallback_season_weights(clamp(fallback_season_index, 0, 3), fallback_season_crossfade);
	}

	vec2 spring_uv = apply_uv(UV, spring_uv_scale, spring_uv_offset);
	vec2 summer_uv = apply_uv(UV, summer_uv_scale, summer_uv_offset);
	vec2 autumn_uv = apply_uv(UV, autumn_uv_scale, autumn_uv_offset);
	vec2 winter_uv = apply_uv(UV, winter_uv_scale, winter_uv_offset);

	vec4 spring_albedo = texture(spring_albedo_texture, spring_uv) * spring_albedo_tint;
	vec4 summer_albedo = texture(summer_albedo_texture, summer_uv) * summer_albedo_tint;
	vec4 autumn_albedo = texture(autumn_albedo_texture, autumn_uv) * autumn_albedo_tint;
	vec4 winter_albedo = texture(winter_albedo_texture, winter_uv) * winter_albedo_tint;

	vec3 spring_orm = texture(spring_orm_texture, spring_uv).rgb;
	vec3 summer_orm = texture(summer_orm_texture, summer_uv).rgb;
	vec3 autumn_orm = texture(autumn_orm_texture, autumn_uv).rgb;
	vec3 winter_orm = texture(winter_orm_texture, winter_uv).rgb;

	vec3 spring_normal = texture(spring_normal_texture, spring_uv).rgb;
	vec3 summer_normal = texture(summer_normal_texture, summer_uv).rgb;
	vec3 autumn_normal = texture(autumn_normal_texture, autumn_uv).rgb;
	vec3 winter_normal = texture(winter_normal_texture, winter_uv).rgb;

	vec4 final_albedo =
		spring_albedo * weights.x +
		summer_albedo * weights.y +
		autumn_albedo * weights.z +
		winter_albedo * weights.w;

	vec3 final_orm =
		spring_orm * weights.x +
		summer_orm * weights.y +
		autumn_orm * weights.z +
		winter_orm * weights.w;

	vec3 final_normal =
		spring_normal * weights.x +
		summer_normal * weights.y +
		autumn_normal * weights.z +
		winter_normal * weights.w;

	float final_roughness =
		spring_orm.g * spring_roughness_multiplier * weights.x +
		summer_orm.g * summer_roughness_multiplier * weights.y +
		autumn_orm.g * autumn_roughness_multiplier * weights.z +
		winter_orm.g * winter_roughness_multiplier * weights.w;

	float final_metallic =
		spring_orm.b * spring_metallic_multiplier * weights.x +
		summer_orm.b * summer_metallic_multiplier * weights.y +
		autumn_orm.b * autumn_metallic_multiplier * weights.z +
		winter_orm.b * winter_metallic_multiplier * weights.w;

	float final_normal_scale =
		spring_normal_scale * weights.x +
		summer_normal_scale * weights.y +
		autumn_normal_scale * weights.z +
		winter_normal_scale * weights.w;

	ALBEDO = final_albedo.rgb;
	ALPHA = final_albedo.a;
	AO = final_orm.r;
	ROUGHNESS = final_roughness;
	METALLIC = final_metallic;
	NORMAL_MAP = final_normal;
	NORMAL_MAP_DEPTH = final_normal_scale;
}
