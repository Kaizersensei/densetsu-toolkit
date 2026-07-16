shader_type spatial;
render_mode blend_mix, depth_prepass_alpha, cull_back, diffuse_burley, specular_schlick_ggx;

global uniform float densetsu_env_wetness_amount;
global uniform float densetsu_env_snow_amount;
global uniform vec4 densetsu_env_global_tint : source_color;

varying vec3 v_world_position;
varying vec3 v_world_normal;

group_uniforms modulation;
uniform bool use_global_environment_controls = true;
uniform vec4 local_tint : source_color = vec4(1.0);
uniform float wetness_local_amount : hint_range(0.0, 1.0) = 0.0;
uniform float snow_local_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wetness_response_power : hint_range(0.1, 8.0) = 1.0;
uniform float snow_response_power : hint_range(0.1, 8.0) = 1.0;
uniform float surface_push : hint_range(0.0, 0.05, 0.0001) = 0.0;
group_uniforms;

group_uniforms wetness_accumulation;
uniform bool wetness_enabled = true;
uniform float wetness_upward_min_dot : hint_range(-1.0, 1.0) = 0.0;
uniform float wetness_upward_max_dot : hint_range(-1.0, 1.0) = 0.85;
uniform float wetness_surface_angle_influence : hint_range(0.0, 1.0) = 1.0;
uniform bool wetness_use_normal_texture = false;
uniform sampler2D wetness_normal_texture : hint_normal;
uniform float wetness_normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform float wetness_normal_min_z : hint_range(0.0, 1.0) = 0.45;
uniform float wetness_normal_max_z : hint_range(0.0, 1.0) = 0.98;
uniform float wetness_normal_influence : hint_range(0.0, 1.0) = 0.0;
uniform bool wetness_use_mask_texture = false;
uniform sampler2D wetness_mask_texture : source_color;
uniform vec2 wetness_mask_uv_scale = vec2(1.0);
uniform vec2 wetness_mask_uv_offset = vec2(0.0);
uniform float wetness_mask_influence : hint_range(0.0, 1.0) = 1.0;
group_uniforms;

group_uniforms snow_accumulation;
uniform bool snow_enabled = true;
uniform float snow_upward_min_dot : hint_range(-1.0, 1.0) = 0.2;
uniform float snow_upward_max_dot : hint_range(-1.0, 1.0) = 0.95;
uniform float snow_surface_angle_influence : hint_range(0.0, 1.0) = 1.0;
uniform bool snow_use_normal_texture = false;
uniform sampler2D snow_normal_texture : hint_normal;
uniform float snow_normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform float snow_normal_min_z : hint_range(0.0, 1.0) = 0.55;
uniform float snow_normal_max_z : hint_range(0.0, 1.0) = 0.995;
uniform float snow_normal_influence : hint_range(0.0, 1.0) = 0.0;
uniform bool snow_use_mask_texture = false;
uniform sampler2D snow_mask_texture : source_color;
uniform vec2 snow_mask_uv_scale = vec2(1.0);
uniform vec2 snow_mask_uv_offset = vec2(0.0);
uniform float snow_mask_influence : hint_range(0.0, 1.0) = 1.0;
group_uniforms;

group_uniforms wetness_appearance;
uniform vec4 wetness_overlay_color : source_color = vec4(0.06, 0.06, 0.06, 1.0);
uniform float wetness_overlay_alpha : hint_range(0.0, 1.0) = 0.22;
uniform float wetness_overlay_roughness : hint_range(0.0, 1.0) = 0.05;
uniform float wetness_overlay_specular : hint_range(0.0, 1.0) = 0.9;
group_uniforms;

group_uniforms snow_appearance;
uniform bool snow_use_albedo_texture = false;
uniform sampler2D snow_albedo_texture : source_color;
uniform vec4 snow_albedo_color : source_color = vec4(1.0);
uniform bool snow_use_world_triplanar = true;
uniform vec3 snow_uv_scale = vec3(0.12);
uniform vec3 snow_uv_offset = vec3(0.0);
uniform float snow_overlay_alpha : hint_range(0.0, 1.0) = 0.9;
uniform float snow_overlay_roughness : hint_range(0.0, 1.0) = 0.88;
uniform float snow_overlay_specular : hint_range(0.0, 1.0) = 0.45;
group_uniforms;

vec2 apply_uv(vec2 base_uv, vec2 uv_scale, vec2 uv_offset) {
	return base_uv * uv_scale + uv_offset;
}

vec3 unpack_normal_map(vec3 encoded) {
	return normalize(encoded * 2.0 - 1.0);
}

float build_accumulation_mask(float world_up_dot, float tangent_normal_z, float upward_min_dot, float upward_max_dot, float surface_angle_influence, float normal_min_z, float normal_max_z, float normal_influence) {
	float angle_mask = smoothstep(upward_min_dot, upward_max_dot, clamp(world_up_dot, -1.0, 1.0));
	angle_mask = mix(1.0, angle_mask, clamp(surface_angle_influence, 0.0, 1.0));
	float normal_mask = smoothstep(normal_min_z, normal_max_z, clamp(tangent_normal_z, 0.0, 1.0));
	normal_mask = mix(1.0, normal_mask, clamp(normal_influence, 0.0, 1.0));
	return clamp(angle_mask * normal_mask, 0.0, 1.0);
}

vec4 triplanar_sample_color(sampler2D tex, vec3 world_pos, vec3 world_normal, vec3 uv_scale, vec3 uv_offset) {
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

void vertex() {
	if (surface_push > 0.0) {
		VERTEX += NORMAL * surface_push;
	}
	v_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_NORMAL_MATRIX * NORMAL).xyz);
}

void fragment() {
	vec4 tint = local_tint * (use_global_environment_controls ? densetsu_env_global_tint : vec4(1.0));

	float wetness_amount = clamp(wetness_local_amount + (use_global_environment_controls ? densetsu_env_wetness_amount : 0.0), 0.0, 1.0);
	wetness_amount = pow(wetness_amount, wetness_response_power);
	float snow_amount = clamp(snow_local_amount + (use_global_environment_controls ? densetsu_env_snow_amount : 0.0), 0.0, 1.0);
	snow_amount = pow(snow_amount, snow_response_power);

	vec3 wetness_tangent_normal = vec3(0.0, 0.0, 1.0);
	if (wetness_use_normal_texture) {
		wetness_tangent_normal = normalize(mix(vec3(0.0, 0.0, 1.0), unpack_normal_map(texture(wetness_normal_texture, UV).rgb), wetness_normal_scale));
	}
	float wetness_mask = 0.0;
	if (wetness_enabled && wetness_amount > 0.0) {
		wetness_mask = build_accumulation_mask(
			v_world_normal.y,
			wetness_tangent_normal.z,
			wetness_upward_min_dot,
			wetness_upward_max_dot,
			wetness_surface_angle_influence,
			wetness_normal_min_z,
			wetness_normal_max_z,
			wetness_normal_influence
		);
		if (wetness_use_mask_texture) {
			float wetness_texture_mask = texture(wetness_mask_texture, apply_uv(UV, wetness_mask_uv_scale, wetness_mask_uv_offset)).r;
			wetness_mask *= mix(1.0, wetness_texture_mask, wetness_mask_influence);
		}
		wetness_mask = clamp(wetness_mask * wetness_amount * wetness_overlay_alpha, 0.0, 1.0);
	}

	vec3 snow_tangent_normal = vec3(0.0, 0.0, 1.0);
	if (snow_use_normal_texture) {
		snow_tangent_normal = normalize(mix(vec3(0.0, 0.0, 1.0), unpack_normal_map(texture(snow_normal_texture, UV).rgb), snow_normal_scale));
	}
	float snow_mask = 0.0;
	if (snow_enabled && snow_amount > 0.0) {
		snow_mask = build_accumulation_mask(
			v_world_normal.y,
			snow_tangent_normal.z,
			snow_upward_min_dot,
			snow_upward_max_dot,
			snow_surface_angle_influence,
			snow_normal_min_z,
			snow_normal_max_z,
			snow_normal_influence
		);
		if (snow_use_mask_texture) {
			float snow_texture_mask = texture(snow_mask_texture, apply_uv(UV, snow_mask_uv_scale, snow_mask_uv_offset)).r;
			snow_mask *= mix(1.0, snow_texture_mask, snow_mask_influence);
		}
		snow_mask = clamp(snow_mask * snow_amount * snow_overlay_alpha, 0.0, 1.0);
	}

	float combined_alpha = max(wetness_mask, snow_mask);
	if (combined_alpha <= 0.0005) {
		discard;
	}

	vec4 overlay_albedo = wetness_overlay_color;
	float overlay_alpha = wetness_mask;
	float overlay_roughness = wetness_overlay_roughness;
	float overlay_specular = wetness_overlay_specular;

	if (snow_mask > 0.0) {
		vec4 snow_albedo = snow_albedo_color;
		if (snow_use_world_triplanar && snow_use_albedo_texture) {
			snow_albedo = triplanar_sample_color(snow_albedo_texture, v_world_position, v_world_normal, snow_uv_scale, snow_uv_offset) * snow_albedo_color;
		} else if (snow_use_albedo_texture) {
			snow_albedo = texture(snow_albedo_texture, apply_uv(UV, snow_uv_scale.xy, snow_uv_offset.xy)) * snow_albedo_color;
		}
		float snow_over_wetness = clamp(snow_mask, 0.0, 1.0);
		overlay_albedo = mix(overlay_albedo, snow_albedo, snow_over_wetness);
		overlay_alpha = max(overlay_alpha, snow_mask);
		overlay_roughness = mix(overlay_roughness, snow_overlay_roughness, snow_over_wetness);
		overlay_specular = mix(overlay_specular, snow_overlay_specular, snow_over_wetness);
	}

	ALBEDO = overlay_albedo.rgb * tint.rgb;
	ALPHA = overlay_alpha * overlay_albedo.a * tint.a;
	ROUGHNESS = overlay_roughness;
	SPECULAR = overlay_specular;
}
