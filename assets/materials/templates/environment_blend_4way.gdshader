shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

global uniform float densetsu_env_wetness_amount;
global uniform float densetsu_env_snow_amount;
global uniform vec4 densetsu_env_global_tint : source_color;

varying vec3 v_world_position;
varying vec3 v_world_normal;

group_uniforms control;
uniform sampler2D control_map_texture : source_color;
uniform vec2 control_world_min_xz = vec2(-50.0, -50.0);
uniform vec2 control_world_size_xz = vec2(100.0, 100.0);
uniform bool control_clamp_to_bounds = true;
uniform float control_weight_power : hint_range(0.01, 8.0) = 1.0;
uniform vec4 control_default_weights = vec4(1.0, 0.0, 0.0, 0.0);

group_uniforms modulation;
uniform bool use_global_environment_controls = true;
uniform float local_wetness_amount : hint_range(0.0, 1.0) = 0.0;
uniform float local_snow_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 local_global_tint : source_color = vec4(1.0);

group_uniforms layer_r;
uniform bool layer_r_use_albedo_texture = false;
uniform sampler2D layer_r_albedo_texture : source_color;
uniform vec4 layer_r_albedo_color : source_color = vec4(1.0);
uniform bool layer_r_use_normal_texture = false;
uniform sampler2D layer_r_normal_texture : hint_normal;
uniform float layer_r_normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform bool layer_r_use_orm_texture = false;
uniform sampler2D layer_r_orm_texture;
uniform float layer_r_ao : hint_range(0.0, 1.0) = 1.0;
uniform float layer_r_ao_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float layer_r_roughness : hint_range(0.0, 1.0) = 1.0;
uniform float layer_r_roughness_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float layer_r_metallic : hint_range(0.0, 1.0) = 0.0;
uniform float layer_r_metallic_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float layer_r_specular : hint_range(0.0, 1.0) = 0.5;
uniform vec2 layer_r_uv_scale = vec2(1.0);
uniform vec2 layer_r_uv_offset = vec2(0.0);

group_uniforms layer_g;
uniform bool layer_g_use_albedo_texture = false;
uniform sampler2D layer_g_albedo_texture : source_color;
uniform vec4 layer_g_albedo_color : source_color = vec4(1.0);
uniform bool layer_g_use_normal_texture = false;
uniform sampler2D layer_g_normal_texture : hint_normal;
uniform float layer_g_normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform bool layer_g_use_orm_texture = false;
uniform sampler2D layer_g_orm_texture;
uniform float layer_g_ao : hint_range(0.0, 1.0) = 1.0;
uniform float layer_g_ao_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float layer_g_roughness : hint_range(0.0, 1.0) = 1.0;
uniform float layer_g_roughness_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float layer_g_metallic : hint_range(0.0, 1.0) = 0.0;
uniform float layer_g_metallic_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float layer_g_specular : hint_range(0.0, 1.0) = 0.5;
uniform vec2 layer_g_uv_scale = vec2(1.0);
uniform vec2 layer_g_uv_offset = vec2(0.0);

group_uniforms layer_b;
uniform bool layer_b_use_albedo_texture = false;
uniform sampler2D layer_b_albedo_texture : source_color;
uniform vec4 layer_b_albedo_color : source_color = vec4(1.0);
uniform bool layer_b_use_normal_texture = false;
uniform sampler2D layer_b_normal_texture : hint_normal;
uniform float layer_b_normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform bool layer_b_use_orm_texture = false;
uniform sampler2D layer_b_orm_texture;
uniform float layer_b_ao : hint_range(0.0, 1.0) = 1.0;
uniform float layer_b_ao_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float layer_b_roughness : hint_range(0.0, 1.0) = 1.0;
uniform float layer_b_roughness_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float layer_b_metallic : hint_range(0.0, 1.0) = 0.0;
uniform float layer_b_metallic_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float layer_b_specular : hint_range(0.0, 1.0) = 0.5;
uniform vec2 layer_b_uv_scale = vec2(1.0);
uniform vec2 layer_b_uv_offset = vec2(0.0);

group_uniforms layer_a;
uniform bool layer_a_use_albedo_texture = false;
uniform sampler2D layer_a_albedo_texture : source_color;
uniform vec4 layer_a_albedo_color : source_color = vec4(1.0);
uniform bool layer_a_use_normal_texture = false;
uniform sampler2D layer_a_normal_texture : hint_normal;
uniform float layer_a_normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform bool layer_a_use_orm_texture = false;
uniform sampler2D layer_a_orm_texture;
uniform float layer_a_ao : hint_range(0.0, 1.0) = 1.0;
uniform float layer_a_ao_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float layer_a_roughness : hint_range(0.0, 1.0) = 1.0;
uniform float layer_a_roughness_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float layer_a_metallic : hint_range(0.0, 1.0) = 0.0;
uniform float layer_a_metallic_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float layer_a_specular : hint_range(0.0, 1.0) = 0.5;
uniform vec2 layer_a_uv_scale = vec2(1.0);
uniform vec2 layer_a_uv_offset = vec2(0.0);

group_uniforms wetness;
uniform bool wetness_enabled = true;
uniform float wetness_roughness_target : hint_range(0.0, 1.0) = 0.08;
uniform float wetness_specular_target : hint_range(0.0, 1.0) = 0.85;
uniform float wetness_albedo_darken : hint_range(0.0, 1.0) = 0.08;
uniform float wetness_normal_flatten : hint_range(0.0, 1.0) = 0.0;

group_uniforms snow;
uniform bool snow_enabled = false;
uniform bool snow_use_albedo_texture = false;
uniform sampler2D snow_albedo_texture : source_color;
uniform vec4 snow_albedo_color : source_color = vec4(1.0);
uniform bool snow_use_normal_texture = false;
uniform sampler2D snow_normal_texture : hint_normal;
uniform float snow_normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform bool snow_use_orm_texture = false;
uniform sampler2D snow_orm_texture;
uniform float snow_ao : hint_range(0.0, 1.0) = 1.0;
uniform float snow_ao_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float snow_roughness : hint_range(0.0, 1.0) = 0.85;
uniform float snow_roughness_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float snow_metallic : hint_range(0.0, 1.0) = 0.0;
uniform float snow_metallic_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float snow_specular : hint_range(0.0, 1.0) = 0.55;
uniform bool snow_use_world_triplanar = true;
uniform vec3 snow_uv_scale = vec3(0.15);
uniform vec3 snow_uv_offset = vec3(0.0);
uniform float snow_upward_min_dot : hint_range(-1.0, 1.0) = 0.2;
uniform float snow_upward_max_dot : hint_range(-1.0, 1.0) = 0.9;
uniform float snow_blend_strength : hint_range(0.0, 1.0) = 1.0;

vec2 apply_uv(vec2 base_uv, vec2 uv_scale, vec2 uv_offset) {
	return base_uv * uv_scale + uv_offset;
}

vec4 safe_normalize_weights(vec4 weights) {
	vec4 powered = pow(max(weights, vec4(0.0)), vec4(control_weight_power));
	float sum = powered.x + powered.y + powered.z + powered.w;
	if (sum <= 0.00001) {
		return control_default_weights;
	}
	return powered / sum;
}

vec4 sample_control_weights(vec3 world_position) {
	vec2 size = max(control_world_size_xz, vec2(0.001));
	vec2 uv = (world_position.xz - control_world_min_xz) / size;
	if (control_clamp_to_bounds) {
		bool out_of_bounds = uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0;
		if (out_of_bounds) {
			return control_default_weights;
		}
		uv = clamp(uv, vec2(0.0), vec2(1.0));
	}
	return safe_normalize_weights(texture(control_map_texture, uv));
}

vec4 sample_albedo_texture(bool use_texture, sampler2D tex, vec2 uv, vec4 color_value) {
	if (!use_texture) {
		return color_value;
	}
	return texture(tex, uv) * color_value;
}

vec4 sample_orm_texture(bool use_texture, sampler2D tex, vec2 uv, float ao_value, float ao_mult, float roughness_value, float roughness_mult, float metallic_value, float metallic_mult, float specular_value) {
	if (!use_texture) {
		return vec4(clamp(ao_value, 0.0, 1.0), clamp(roughness_value, 0.0, 1.0), clamp(metallic_value, 0.0, 1.0), clamp(specular_value, 0.0, 1.0));
	}
	vec3 orm = texture(tex, uv).rgb;
	return vec4(
		clamp(orm.r * ao_mult, 0.0, 1.0),
		clamp(orm.g * roughness_mult, 0.0, 1.0),
		clamp(orm.b * metallic_mult, 0.0, 1.0),
		clamp(specular_value, 0.0, 1.0)
	);
}

vec3 sample_normal_texture(bool use_texture, sampler2D tex, vec2 uv) {
	if (!use_texture) {
		return vec3(0.5, 0.5, 1.0);
	}
	return texture(tex, uv).rgb;
}

vec3 unpack_normal_map(vec3 encoded) {
	return normalize(encoded * 2.0 - 1.0);
}

vec4 triplanar_sample_color(sampler2D tex, vec3 world_pos, vec3 world_normal, vec3 uv_scale, vec3 uv_offset, vec4 fallback_color, bool enabled) {
	if (!enabled) {
		return fallback_color;
	}
	vec3 blend = abs(normalize(world_normal));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);
	vec2 uv_x = world_pos.zy * uv_scale.zy + uv_offset.zy;
	vec2 uv_y = world_pos.xz * uv_scale.xz + uv_offset.xz;
	vec2 uv_z = world_pos.xy * uv_scale.xy + uv_offset.xy;
	vec4 sx = texture(tex, uv_x);
	vec4 sy = texture(tex, uv_y);
	vec4 sz = texture(tex, uv_z);
	return sx * blend.x + sy * blend.y + sz * blend.z;
}

vec3 triplanar_sample_normal(sampler2D tex, vec3 world_pos, vec3 world_normal, vec3 uv_scale, vec3 uv_offset, bool enabled) {
	if (!enabled) {
		return vec3(0.5, 0.5, 1.0);
	}
	vec3 blend = abs(normalize(world_normal));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);
	vec2 uv_x = world_pos.zy * uv_scale.zy + uv_offset.zy;
	vec2 uv_y = world_pos.xz * uv_scale.xz + uv_offset.xz;
	vec2 uv_z = world_pos.xy * uv_scale.xy + uv_offset.xy;
	vec3 sx = unpack_normal_map(texture(tex, uv_x).rgb);
	vec3 sy = unpack_normal_map(texture(tex, uv_y).rgb);
	vec3 sz = unpack_normal_map(texture(tex, uv_z).rgb);
	return normalize(sx * blend.x + sy * blend.y + sz * blend.z) * 0.5 + 0.5;
}

vec4 triplanar_sample_orm(sampler2D tex, vec3 world_pos, vec3 world_normal, vec3 uv_scale, vec3 uv_offset, vec4 fallback_values, bool enabled) {
	if (!enabled) {
		return fallback_values;
	}
	vec3 blend = abs(normalize(world_normal));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);
	vec2 uv_x = world_pos.zy * uv_scale.zy + uv_offset.zy;
	vec2 uv_y = world_pos.xz * uv_scale.xz + uv_offset.xz;
	vec2 uv_z = world_pos.xy * uv_scale.xy + uv_offset.xy;
	vec3 sx = texture(tex, uv_x).rgb;
	vec3 sy = texture(tex, uv_y).rgb;
	vec3 sz = texture(tex, uv_z).rgb;
	vec3 orm = sx * blend.x + sy * blend.y + sz * blend.z;
	return vec4(orm, fallback_values.a);
}

void vertex() {
	v_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_NORMAL_MATRIX * NORMAL).xyz);
}

void fragment() {
	vec4 weights = sample_control_weights(v_world_position);
	vec2 uv_r = apply_uv(UV, layer_r_uv_scale, layer_r_uv_offset);
	vec2 uv_g = apply_uv(UV, layer_g_uv_scale, layer_g_uv_offset);
	vec2 uv_b = apply_uv(UV, layer_b_uv_scale, layer_b_uv_offset);
	vec2 uv_a = apply_uv(UV, layer_a_uv_scale, layer_a_uv_offset);

	vec4 albedo_r = sample_albedo_texture(layer_r_use_albedo_texture, layer_r_albedo_texture, uv_r, layer_r_albedo_color);
	vec4 albedo_g = sample_albedo_texture(layer_g_use_albedo_texture, layer_g_albedo_texture, uv_g, layer_g_albedo_color);
	vec4 albedo_b = sample_albedo_texture(layer_b_use_albedo_texture, layer_b_albedo_texture, uv_b, layer_b_albedo_color);
	vec4 albedo_a = sample_albedo_texture(layer_a_use_albedo_texture, layer_a_albedo_texture, uv_a, layer_a_albedo_color);

	vec4 orm_r = sample_orm_texture(layer_r_use_orm_texture, layer_r_orm_texture, uv_r, layer_r_ao, layer_r_ao_multiplier, layer_r_roughness, layer_r_roughness_multiplier, layer_r_metallic, layer_r_metallic_multiplier, layer_r_specular);
	vec4 orm_g = sample_orm_texture(layer_g_use_orm_texture, layer_g_orm_texture, uv_g, layer_g_ao, layer_g_ao_multiplier, layer_g_roughness, layer_g_roughness_multiplier, layer_g_metallic, layer_g_metallic_multiplier, layer_g_specular);
	vec4 orm_b = sample_orm_texture(layer_b_use_orm_texture, layer_b_orm_texture, uv_b, layer_b_ao, layer_b_ao_multiplier, layer_b_roughness, layer_b_roughness_multiplier, layer_b_metallic, layer_b_metallic_multiplier, layer_b_specular);
	vec4 orm_a = sample_orm_texture(layer_a_use_orm_texture, layer_a_orm_texture, uv_a, layer_a_ao, layer_a_ao_multiplier, layer_a_roughness, layer_a_roughness_multiplier, layer_a_metallic, layer_a_metallic_multiplier, layer_a_specular);

	vec3 normal_r = sample_normal_texture(layer_r_use_normal_texture, layer_r_normal_texture, uv_r);
	vec3 normal_g = sample_normal_texture(layer_g_use_normal_texture, layer_g_normal_texture, uv_g);
	vec3 normal_b = sample_normal_texture(layer_b_use_normal_texture, layer_b_normal_texture, uv_b);
	vec3 normal_a = sample_normal_texture(layer_a_use_normal_texture, layer_a_normal_texture, uv_a);

	vec4 final_albedo = albedo_r * weights.r + albedo_g * weights.g + albedo_b * weights.b + albedo_a * weights.a;
	vec4 final_orm = orm_r * weights.r + orm_g * weights.g + orm_b * weights.b + orm_a * weights.a;
	vec3 final_normal = normalize(
		unpack_normal_map(normal_r) * layer_r_normal_scale * weights.r +
		unpack_normal_map(normal_g) * layer_g_normal_scale * weights.g +
		unpack_normal_map(normal_b) * layer_b_normal_scale * weights.b +
		unpack_normal_map(normal_a) * layer_a_normal_scale * weights.a
	) * 0.5 + 0.5;

	float wetness_amount = clamp(local_wetness_amount + (use_global_environment_controls ? densetsu_env_wetness_amount : 0.0), 0.0, 1.0);
	float snow_amount = clamp(local_snow_amount + (use_global_environment_controls ? densetsu_env_snow_amount : 0.0), 0.0, 1.0);
	vec4 final_tint = local_global_tint * (use_global_environment_controls ? densetsu_env_global_tint : vec4(1.0));
	vec3 blended_tangent_normal = unpack_normal_map(final_normal);

	if (wetness_enabled && wetness_amount > 0.0) {
		final_albedo.rgb = mix(final_albedo.rgb, final_albedo.rgb * (1.0 - wetness_albedo_darken), wetness_amount);
		final_orm.g = mix(final_orm.g, wetness_roughness_target, wetness_amount);
		final_orm.a = mix(final_orm.a, wetness_specular_target, wetness_amount);
		vec3 wet_normal = normalize(mix(blended_tangent_normal, vec3(0.0, 0.0, 1.0), wetness_normal_flatten * wetness_amount));
		final_normal = wet_normal * 0.5 + 0.5;
		blended_tangent_normal = wet_normal;
	}

	if (snow_enabled && snow_amount > 0.0) {
		float snow_mask = clamp(snow_amount * snow_blend_strength * smoothstep(snow_upward_min_dot, snow_upward_max_dot, v_world_normal.y), 0.0, 1.0);
		if (snow_mask > 0.0) {
			vec4 snow_albedo = snow_albedo_color;
			vec4 snow_orm = vec4(snow_ao, snow_roughness, snow_metallic, snow_specular);
			vec3 snow_normal = vec3(0.5, 0.5, 1.0);
			if (snow_use_world_triplanar) {
				snow_albedo = triplanar_sample_color(snow_albedo_texture, v_world_position, v_world_normal, snow_uv_scale, snow_uv_offset, snow_albedo_color, snow_use_albedo_texture) * snow_albedo_color;
				snow_orm = triplanar_sample_orm(snow_orm_texture, v_world_position, v_world_normal, snow_uv_scale, snow_uv_offset, snow_orm, snow_use_orm_texture);
				snow_normal = triplanar_sample_normal(snow_normal_texture, v_world_position, v_world_normal, snow_uv_scale, snow_uv_offset, snow_use_normal_texture);
			} else {
				vec2 snow_uv = apply_uv(UV, snow_uv_scale.xy, snow_uv_offset.xy);
				snow_albedo = sample_albedo_texture(snow_use_albedo_texture, snow_albedo_texture, snow_uv, snow_albedo_color);
				snow_orm = sample_orm_texture(snow_use_orm_texture, snow_orm_texture, snow_uv, snow_ao, snow_ao_multiplier, snow_roughness, snow_roughness_multiplier, snow_metallic, snow_metallic_multiplier, snow_specular);
				snow_normal = sample_normal_texture(snow_use_normal_texture, snow_normal_texture, snow_uv);
			}
			final_albedo = mix(final_albedo, snow_albedo, snow_mask);
			final_orm = mix(final_orm, snow_orm, snow_mask);
			final_normal = mix(final_normal, snow_normal, snow_mask * clamp(snow_normal_scale, 0.0, 1.0));
		}
	}

	ALBEDO = final_albedo.rgb * final_tint.rgb;
	ALPHA = final_albedo.a * final_tint.a;
	AO = clamp(final_orm.r, 0.0, 1.0);
	ROUGHNESS = clamp(final_orm.g, 0.0, 1.0);
	METALLIC = clamp(final_orm.b, 0.0, 1.0);
	SPECULAR = clamp(final_orm.a, 0.0, 1.0);
	NORMAL_MAP = final_normal;
	NORMAL_MAP_DEPTH = 1.0;
}
