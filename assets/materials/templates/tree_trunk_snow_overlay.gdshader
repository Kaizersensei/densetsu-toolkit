shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

global uniform float densetsu_env_snow_amount;
global uniform vec4 densetsu_env_global_tint : source_color;

group_uniforms base_surface;
uniform sampler2D base_albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 base_albedo_tint : source_color = vec4(1.0);
uniform sampler2D base_normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float base_normal_scale : hint_range(0.0, 4.0, 0.01) = 1.0;
uniform sampler2D base_orm_texture : filter_linear_mipmap, repeat_enable;
uniform bool base_use_orm_texture = false;
uniform bool base_use_normal_texture = false;
uniform float base_default_ao : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float base_default_roughness : hint_range(0.0, 1.0, 0.01) = 0.7;
uniform float base_default_metallic : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform float base_default_specular : hint_range(0.0, 1.0, 0.01) = 0.12;
uniform vec2 base_uv_scale = vec2(1.0);
uniform vec2 base_uv_offset = vec2(0.0);

group_uniforms snow_overlay;
uniform bool snow_overlay_enabled = true;
uniform bool use_global_environment_controls = true;
uniform float local_snow_amount : hint_range(0.0, 1.0) = 0.0;
uniform float snow_response_power : hint_range(0.1, 8.0) = 1.0;
uniform sampler2D snow_albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 snow_albedo_tint : source_color = vec4(1.0);
uniform sampler2D snow_normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float snow_normal_scale : hint_range(0.0, 4.0, 0.01) = 1.0;
uniform sampler2D snow_orm_texture : filter_linear_mipmap, repeat_enable;
uniform bool snow_use_orm_texture = false;
uniform bool snow_use_normal_texture = false;
uniform float snow_default_ao : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float snow_default_roughness : hint_range(0.0, 1.0, 0.01) = 0.88;
uniform float snow_default_metallic : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform float snow_default_specular : hint_range(0.0, 1.0, 0.01) = 0.45;
uniform vec2 snow_uv_scale = vec2(1.0);
uniform vec2 snow_uv_offset = vec2(0.0);
uniform float snow_overlay_opacity : hint_range(0.0, 1.0, 0.001) = 1.0;

group_uniforms accumulation;
uniform float slope_start_degrees : hint_range(0.0, 90.0) = 15.0;
uniform float slope_end_degrees : hint_range(0.0, 90.0) = 70.0;
uniform bool invert_slope = false;
uniform float slope_influence : hint_range(0.0, 1.0) = 1.0;
uniform float upward_min_dot : hint_range(-1.0, 1.0) = 0.2;
uniform float upward_max_dot : hint_range(-1.0, 1.0) = 0.95;
uniform float upward_influence : hint_range(0.0, 1.0) = 1.0;
uniform bool use_world_altitude = true;
uniform float altitude_start = 0.0;
uniform float altitude_end = 10.0;
uniform bool invert_altitude = false;
uniform float altitude_influence : hint_range(0.0, 1.0) = 0.35;
uniform float blend_bias : hint_range(-1.0, 1.0) = 0.0;

group_uniforms tinting;
uniform vec4 local_tint : source_color = vec4(1.0);

varying vec3 v_world_position;
varying vec3 v_world_normal;
varying vec3 v_view_tangent;
varying vec3 v_view_binormal;

vec2 _apply_uv(vec2 base_uv, vec2 scale_value, vec2 offset_value) {
	return base_uv * scale_value + offset_value;
}

vec3 _safe_normalize(vec3 value, vec3 fallback) {
	float len_sq = dot(value, value);
	if (len_sq <= 0.0000001) {
		return fallback;
	}
	return value * inversesqrt(len_sq);
}

vec3 _unpack_tangent_normal(vec3 packed_normal, float scale_value) {
	vec3 tangent_normal = packed_normal * 2.0 - 1.0;
	tangent_normal.xy *= scale_value;
	float xy_len_sq = clamp(dot(tangent_normal.xy, tangent_normal.xy), 0.0, 1.0);
	tangent_normal.z = sqrt(max(1.0 - xy_len_sq, 0.0));
	return _safe_normalize(tangent_normal, vec3(0.0, 0.0, 1.0));
}

vec3 _sample_view_space_normal(bool use_normal, sampler2D normal_tex, vec2 uv_value, float normal_scale_value, vec3 geometric_normal, vec3 tangent_basis, vec3 binormal_basis) {
	if (!use_normal) {
		return geometric_normal;
	}
	float tangent_len_sq = dot(tangent_basis, tangent_basis);
	float binormal_len_sq = dot(binormal_basis, binormal_basis);
	if (tangent_len_sq <= 0.0001 || binormal_len_sq <= 0.0001) {
		return geometric_normal;
	}
	vec3 tangent = tangent_basis * inversesqrt(tangent_len_sq);
	vec3 binormal = binormal_basis * inversesqrt(binormal_len_sq);
	vec3 tangent_normal = _unpack_tangent_normal(texture(normal_tex, uv_value).rgb, normal_scale_value);
	vec3 sampled_normal = tangent * tangent_normal.x + binormal * tangent_normal.y + geometric_normal * tangent_normal.z;
	return _safe_normalize(sampled_normal, geometric_normal);
}

vec4 _sample_albedo(sampler2D tex, vec2 uv_value, vec4 tint_value) {
	return texture(tex, uv_value) * tint_value;
}

vec4 _sample_orm(bool use_orm, sampler2D orm_tex, vec2 uv_value, float default_ao_value, float default_roughness_value, float default_metallic_value, float default_specular_value) {
	if (!use_orm) {
		return vec4(default_ao_value, default_roughness_value, default_metallic_value, default_specular_value);
	}
	vec3 orm_sample = texture(orm_tex, uv_value).rgb;
	return vec4(orm_sample.r, orm_sample.g, orm_sample.b, default_specular_value);
}

float _slope_factor_from_normal(vec3 nrm) {
	float up_dot = clamp(abs(normalize(nrm).y), 0.0, 1.0);
	float slope_radians = acos(up_dot);
	float slope_degrees = degrees(slope_radians);
	float factor = smoothstep(slope_start_degrees, slope_end_degrees, slope_degrees);
	return invert_slope ? 1.0 - factor : factor;
}

float _altitude_factor_from_height(float height_value) {
	float factor = smoothstep(altitude_start, altitude_end, height_value);
	return invert_altitude ? 1.0 - factor : factor;
}

void vertex() {
	v_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_NORMAL_MATRIX * NORMAL).xyz);
	v_view_tangent = MODELVIEW_NORMAL_MATRIX * TANGENT;
	v_view_binormal = MODELVIEW_NORMAL_MATRIX * BINORMAL;
}

void fragment() {
	vec2 base_uv = _apply_uv(UV, base_uv_scale, base_uv_offset);
	vec2 snow_uv = _apply_uv(UV, snow_uv_scale, snow_uv_offset);
	vec4 tint = local_tint * (use_global_environment_controls ? densetsu_env_global_tint : vec4(1.0));

	vec4 base_albedo = _sample_albedo(base_albedo_texture, base_uv, base_albedo_tint);
	vec4 base_orm = _sample_orm(base_use_orm_texture, base_orm_texture, base_uv, base_default_ao, base_default_roughness, base_default_metallic, base_default_specular);
	vec4 snow_albedo = _sample_albedo(snow_albedo_texture, snow_uv, snow_albedo_tint);
	vec4 snow_orm = _sample_orm(snow_use_orm_texture, snow_orm_texture, snow_uv, snow_default_ao, snow_default_roughness, snow_default_metallic, snow_default_specular);

	vec3 geometric_normal = _safe_normalize(NORMAL, vec3(0.0, 0.0, 1.0));
	vec3 base_normal = _sample_view_space_normal(base_use_normal_texture, base_normal_texture, base_uv, base_normal_scale, geometric_normal, v_view_tangent, v_view_binormal);
	vec3 snow_normal = _sample_view_space_normal(snow_use_normal_texture, snow_normal_texture, snow_uv, snow_normal_scale, geometric_normal, v_view_tangent, v_view_binormal);
	NORMAL = base_normal;

	float snow_amount = clamp(local_snow_amount + (use_global_environment_controls ? densetsu_env_snow_amount : 0.0), 0.0, 1.0);
	snow_amount = pow(snow_amount, snow_response_power);
	float slope_factor = _slope_factor_from_normal(v_world_normal);
	float upward_factor = smoothstep(upward_min_dot, upward_max_dot, clamp(v_world_normal.y, -1.0, 1.0));
	float height_value = use_world_altitude ? v_world_position.y : VERTEX.y;
	float altitude_factor = _altitude_factor_from_height(height_value);
	float overlay_mask = snow_amount;
	overlay_mask *= mix(1.0, slope_factor, clamp(slope_influence, 0.0, 1.0));
	overlay_mask *= mix(1.0, upward_factor, clamp(upward_influence, 0.0, 1.0));
	overlay_mask *= mix(1.0, altitude_factor, clamp(altitude_influence, 0.0, 1.0));
	overlay_mask = clamp(overlay_mask + blend_bias, 0.0, 1.0);
	overlay_mask *= snow_overlay_enabled ? snow_overlay_opacity : 0.0;

	vec3 final_albedo = mix(base_albedo.rgb, snow_albedo.rgb, overlay_mask) * tint.rgb;
	float final_alpha = mix(base_albedo.a, snow_albedo.a, overlay_mask) * tint.a;
	vec4 final_orm = mix(base_orm, snow_orm, overlay_mask);
	vec3 final_normal = _safe_normalize(mix(base_normal, snow_normal, overlay_mask), base_normal);

	ALBEDO = final_albedo;
	ALPHA = final_alpha;
	AO = clamp(final_orm.r, 0.0, 1.0);
	ROUGHNESS = clamp(final_orm.g, 0.0, 1.0);
	METALLIC = clamp(final_orm.b, 0.0, 1.0);
	SPECULAR = clamp(final_orm.a, 0.0, 1.0);
	NORMAL = final_normal;
}
