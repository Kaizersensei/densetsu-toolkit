shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

group_uniforms material_a;
uniform sampler2D albedo_texture_a : source_color;
uniform vec4 albedo_tint_a : source_color = vec4(1.0);
uniform sampler2D normal_texture_a : hint_normal;
uniform float normal_scale_a : hint_range(0.0, 4.0) = 1.0;
uniform sampler2D orm_texture_a;
uniform float roughness_multiplier_a : hint_range(0.0, 4.0) = 1.0;
uniform float metallic_multiplier_a : hint_range(0.0, 4.0) = 1.0;
uniform vec2 uv_scale_a = vec2(1.0);
uniform vec2 uv_offset_a = vec2(0.0);

group_uniforms material_b;
uniform sampler2D albedo_texture_b : source_color;
uniform vec4 albedo_tint_b : source_color = vec4(1.0);
uniform sampler2D normal_texture_b : hint_normal;
uniform float normal_scale_b : hint_range(0.0, 4.0) = 1.0;
uniform sampler2D orm_texture_b;
uniform float roughness_multiplier_b : hint_range(0.0, 4.0) = 1.0;
uniform float metallic_multiplier_b : hint_range(0.0, 4.0) = 1.0;
uniform vec2 uv_scale_b = vec2(1.0);
uniform vec2 uv_offset_b = vec2(0.0);

group_uniforms blend_settings;
uniform float slope_start_degrees : hint_range(0.0, 90.0) = 25.0;
uniform float slope_end_degrees : hint_range(0.0, 90.0) = 55.0;
uniform bool invert_slope = false;
uniform float slope_influence : hint_range(0.0, 1.0) = 1.0;
uniform float altitude_start = 0.0;
uniform float altitude_end = 10.0;
uniform bool invert_altitude = false;
uniform float altitude_influence : hint_range(0.0, 1.0) = 0.0;
uniform float blend_bias : hint_range(-1.0, 1.0) = 0.0;
uniform int albedo_blend_mode : hint_enum("Mix", "Add", "Subtract", "Multiply", "Normalized Blend") = 0;
uniform bool use_world_altitude = true;
uniform float altitude_world_offset = 0.0;

group_uniforms bake_settings;
uniform int bake_mode = 0;

varying vec3 local_position;
varying vec3 model_origin_world;
varying vec3 world_normal;

vec2 apply_uv(vec2 base_uv, vec2 uv_scale, vec2 uv_offset) {
	return base_uv * uv_scale + uv_offset;
}

float slope_factor_from_normal(vec3 nrm) {
	float up_dot = clamp(abs(normalize(nrm).y), 0.0, 1.0);
	float slope_radians = acos(up_dot);
	float slope_degrees = degrees(slope_radians);
	float factor = smoothstep(slope_start_degrees, slope_end_degrees, slope_degrees);
	return invert_slope ? 1.0 - factor : factor;
}

float altitude_factor_from_height(float height_value) {
	float factor = smoothstep(altitude_start, altitude_end, height_value);
	return invert_altitude ? 1.0 - factor : factor;
}

vec4 blend_albedo(vec4 albedo_a, vec4 albedo_b, float blend) {
	float t = clamp(blend, 0.0, 1.0);
	if (albedo_blend_mode == 1) {
		return vec4(clamp(albedo_a.rgb + albedo_b.rgb * t, vec3(0.0), vec3(1.0)), mix(albedo_a.a, max(albedo_a.a, albedo_b.a), t));
	}
	if (albedo_blend_mode == 2) {
		return vec4(clamp(albedo_a.rgb - albedo_b.rgb * t, vec3(0.0), vec3(1.0)), mix(albedo_a.a, min(albedo_a.a, 1.0 - albedo_b.a), t));
	}
	if (albedo_blend_mode == 3) {
		return vec4(mix(albedo_a.rgb, albedo_a.rgb * albedo_b.rgb, t), mix(albedo_a.a, albedo_a.a * albedo_b.a, t));
	}
	if (albedo_blend_mode == 4) {
		vec2 weights = vec2((1.0 - t) * max(albedo_a.a, 0.0001), t * max(albedo_b.a, 0.0001));
		float total_weight = max(weights.x + weights.y, 0.0001);
		vec3 rgb = (albedo_a.rgb * weights.x + albedo_b.rgb * weights.y) / total_weight;
		float alpha = clamp(weights.x + weights.y, 0.0, 1.0);
		return vec4(clamp(rgb, vec3(0.0), vec3(1.0)), alpha);
	}
	return mix(albedo_a, albedo_b, t);
}

void vertex() {
	local_position = VERTEX;
	model_origin_world = MODEL_MATRIX[3].xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	vec2 clip_uv = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	POSITION = vec4(clip_uv, 0.0, 1.0);
}

void fragment() {
	float slope_factor = slope_factor_from_normal(world_normal);
	float altitude_sample = local_position.y + altitude_world_offset;
	if (use_world_altitude) {
		altitude_sample += model_origin_world.y;
	}
	float altitude_factor = altitude_factor_from_height(altitude_sample);
	float total_influence = max(slope_influence + altitude_influence, 0.0001);
	float blend = (slope_factor * slope_influence + altitude_factor * altitude_influence) / total_influence;
	blend = clamp(blend + blend_bias, 0.0, 1.0);

	vec2 uv_a = apply_uv(UV, uv_scale_a, uv_offset_a);
	vec2 uv_b = apply_uv(UV, uv_scale_b, uv_offset_b);

	vec4 albedo_a = texture(albedo_texture_a, uv_a) * albedo_tint_a;
	vec4 albedo_b = texture(albedo_texture_b, uv_b) * albedo_tint_b;
	vec3 orm_a = texture(orm_texture_a, uv_a).rgb;
	vec3 orm_b = texture(orm_texture_b, uv_b).rgb;
	vec3 normal_a = texture(normal_texture_a, uv_a).rgb;
	vec3 normal_b = texture(normal_texture_b, uv_b).rgb;

	vec4 final_albedo = blend_albedo(albedo_a, albedo_b, blend);
	vec3 final_orm = mix(orm_a, orm_b, blend);
	vec3 final_normal = normalize(mix(normal_a * 2.0 - 1.0, normal_b * 2.0 - 1.0, blend));
	float final_roughness = mix(orm_a.g * roughness_multiplier_a, orm_b.g * roughness_multiplier_b, blend);
	float final_metallic = 0.0;
	float output_roughness = final_roughness;
	vec3 output_albedo = final_albedo.rgb;

	vec3 out_color = output_albedo;
	if (bake_mode == 1) {
		out_color = final_normal * 0.5 + 0.5;
	} else if (bake_mode == 2) {
		out_color = vec3(final_orm.r, output_roughness, final_metallic);
	} else if (bake_mode == 3) {
		out_color = vec3(blend);
	}

	ALBEDO = clamp(out_color, vec3(0.0), vec3(1.0));
	ALPHA = 1.0;
}
