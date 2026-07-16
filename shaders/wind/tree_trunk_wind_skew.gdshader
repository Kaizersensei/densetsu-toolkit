shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;

group_uniforms RigidityCurve;
uniform sampler2D rigidity_ramp;
uniform int axis : hint_enum("X", "Y", "Z") = 1;
uniform bool axis_flip = false;
uniform float axis_min = 0.0;
uniform float axis_max = 1.0;
uniform float rigidity_power : hint_range(0.01, 8.0, 0.01) = 1.0;
uniform bool black_is_rigid = true;

group_uniforms Wind;
uniform vec3 wind_dir = vec3(1.0, 0.0, 0.0);
uniform float amp : hint_range(0.0, 4.0, 0.001) = 0.15;
uniform float speed : hint_range(0.0, 20.0, 0.001) = 1.0;
uniform float pivot = 0.0;
uniform bool skew_bbox_only = true;

group_uniforms Gust;
uniform float gust_amount : hint_range(0.0, 4.0, 0.001) = 0.35;
uniform float gust_speed : hint_range(0.0, 8.0, 0.001) = 0.2;

group_uniforms Determinism;
uniform float seed = 1.0;
uniform float phase_quantize : hint_range(0.001, 32.0, 0.001) = 0.25;

group_uniforms OptionalNoise;
uniform bool use_noise_tex = false;
uniform sampler2D noise_tex;
uniform float noise_tex_scale : hint_range(0.001, 32.0, 0.001) = 1.0;
uniform float noise_tex_influence : hint_range(0.0, 2.0, 0.001) = 0.2;

group_uniforms Surface;
uniform int cull_mode : hint_enum("Back", "Front", "Double Sided") = 0;
uniform vec4 albedo_color : source_color = vec4(0.35, 0.7, 0.35, 1.0);
uniform sampler2D albedo_tex;
uniform bool use_albedo_tex = false;
uniform float albedo_tex_mix : hint_range(0.0, 1.0, 0.001) = 1.0;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform vec2 uv_offset = vec2(0.0, 0.0);
uniform sampler2D normal_tex : hint_normal;
uniform bool use_normal_tex = false;
uniform float normal_scale : hint_range(0.0, 4.0, 0.01) = 1.0;
uniform float roughness : hint_range(0.0, 1.0, 0.001) = 0.8;
uniform float metallic : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float specular : hint_range(0.0, 1.0, 0.001) = 0.12;

group_uniforms Alpha;
uniform int alpha_mode : hint_enum("Auto", "Opaque", "Blend", "Scissor") = 1;
uniform float opacity : hint_range(0.0, 1.0, 0.001) = 1.0;
uniform float alpha_mul : hint_range(0.0, 1.0, 0.001) = 1.0;
uniform float alpha_power : hint_range(0.01, 4.0, 0.01) = 1.0;
uniform float alpha_bias : hint_range(-1.0, 1.0, 0.001) = 0.0;
uniform bool use_albedo_tex_alpha = true;
uniform float albedo_tex_alpha_weight : hint_range(0.0, 1.0, 0.001) = 1.0;
uniform bool use_alpha_scissor = false;
uniform float alpha_scissor_threshold : hint_range(0.0, 1.0, 0.001) = 0.5;
uniform bool force_transparent = false;

group_uniforms LOD;
uniform bool use_distance_lod = false;
uniform float wind_disable_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;
uniform float fade_start_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;
uniform float fade_end_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;

group_uniforms Debug;
uniform bool debug_rigidity = false;

varying float v_rigidity;
varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying float v_camera_distance;
varying vec3 v_view_tangent;
varying vec3 v_view_binormal;

vec3 _safe_normalize(vec3 value, vec3 fallback) {
	float len_sq = dot(value, value);
	if (len_sq <= 0.0000001) {
		return fallback;
	}
	return value * inversesqrt(len_sq);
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

float _axis_value(vec3 v, int axis_id) {
	if (axis_id == 0) {
		return v.x;
	}
	if (axis_id == 1) {
		return v.y;
	}
	return v.z;
}

float _hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec3 _unpack_tangent_normal(vec3 packed_normal, float scale_value) {
	vec3 tangent_normal = packed_normal * 2.0 - 1.0;
	tangent_normal.xy *= scale_value;
	float xy_len_sq = clamp(dot(tangent_normal.xy, tangent_normal.xy), 0.0, 1.0);
	tangent_normal.z = sqrt(max(1.0 - xy_len_sq, 0.0));
	return _safe_normalize(tangent_normal, vec3(0.0, 0.0, 1.0));
}

vec3 _sample_view_space_normal(vec2 uv_value, vec3 geometric_normal, vec3 tangent_basis, vec3 binormal_basis) {
	if (!use_normal_tex) {
		return geometric_normal;
	}
	float tangent_len_sq = dot(tangent_basis, tangent_basis);
	float binormal_len_sq = dot(binormal_basis, binormal_basis);
	if (tangent_len_sq <= 0.0001 || binormal_len_sq <= 0.0001) {
		return geometric_normal;
	}
	vec3 tangent = tangent_basis * inversesqrt(tangent_len_sq);
	vec3 binormal = binormal_basis * inversesqrt(binormal_len_sq);
	vec3 tangent_normal = _unpack_tangent_normal(texture(normal_tex, uv_value).rgb, normal_scale);
	vec3 sampled_normal = tangent * tangent_normal.x + binormal * tangent_normal.y + geometric_normal * tangent_normal.z;
	return _safe_normalize(sampled_normal, geometric_normal);
}

void vertex() {
	vec3 base_local_pos = VERTEX;
	vec3 base_local_normal = NORMAL;
	vec3 base_world_pos = (MODEL_MATRIX * vec4(base_local_pos, 1.0)).xyz;
	vec3 base_world_normal = normalize((MODEL_MATRIX * vec4(base_local_normal, 0.0)).xyz);
	v_camera_distance = distance(base_world_pos, INV_VIEW_MATRIX[3].xyz);
	bool wind_lod_disabled = use_distance_lod && wind_disable_distance > 0.0 && v_camera_distance > wind_disable_distance;
	v_view_tangent = MODELVIEW_NORMAL_MATRIX * TANGENT;
	v_view_binormal = MODELVIEW_NORMAL_MATRIX * BINORMAL;

	float pos_axis = _axis_value(base_local_pos, axis);
	float span = max(axis_max - axis_min, 1e-5);
	float u = clamp((pos_axis - axis_min) / span, 0.0, 1.0);
	if (axis_flip) {
		u = 1.0 - u;
	}

	float rigidity_sample = texture(rigidity_ramp, vec2(u, 0.5)).r;
	float flex = black_is_rigid ? rigidity_sample : (1.0 - rigidity_sample);
	flex = pow(clamp(flex, 0.0, 1.0), max(rigidity_power, 0.01));
	float rigidity = 1.0 - flex;

	float quant = max(phase_quantize, 1e-5);
	vec2 phase_cell = floor(base_world_pos.xz / quant);
	float phase = _hash12(phase_cell + vec2(seed, seed * 1.6180339)) * 6.28318530718;
	if (!wind_lod_disabled && use_noise_tex) {
		vec2 nuv = phase_cell * noise_tex_scale * 0.01 + vec2(seed * 0.017, seed * 0.023);
		float n = texture(noise_tex, nuv).r * 2.0 - 1.0;
		phase += n * noise_tex_influence * 6.28318530718;
	}

	if (!wind_lod_disabled) {
		float main_wave = sin(TIME * speed + phase);
		float gust = 1.0 + gust_amount * sin(TIME * gust_speed + phase * 1.7);
		float signal = main_wave * amp * gust;
		vec3 dir = wind_dir;
		float dir_len = length(dir);
		if (dir_len > 1e-5) {
			dir /= dir_len;
			vec3 axis_vec = _axis_vector(axis);
			dir -= axis_vec * dot(dir, axis_vec);
			float axis_dir_len = length(dir);
			if (axis_dir_len > 1e-5) {
				dir /= axis_dir_len;
				float bbox_weight = skew_bbox_only ? clamp((pos_axis - pivot) / span, 0.0, 1.0) : max(pos_axis - pivot, 0.0);
				VERTEX += dir * signal * bbox_weight * flex;
			}
		}
	}

	v_rigidity = rigidity;
	v_world_pos = base_world_pos;
	v_world_normal = base_world_normal;
}

void fragment() {
	if (cull_mode == 0 && !FRONT_FACING) {
		discard;
	}
	if (cull_mode == 1 && FRONT_FACING) {
		discard;
	}

	vec2 mapped_uv = UV * uv_scale + uv_offset;
	vec3 base_albedo = albedo_color.rgb;
	float src_color_alpha = clamp(albedo_color.a, 0.0, 1.0);
	float out_alpha = clamp(src_color_alpha * alpha_mul * opacity, 0.0, 1.0);
	if (use_albedo_tex) {
		vec4 tex_sample = texture(albedo_tex, mapped_uv);
		vec3 tinted_tex = tex_sample.rgb * albedo_color.rgb;
		base_albedo = mix(base_albedo, tinted_tex, clamp(albedo_tex_mix, 0.0, 1.0));
		if (use_albedo_tex_alpha) {
			float tex_alpha_factor = mix(1.0, clamp(tex_sample.a, 0.0, 1.0), clamp(albedo_tex_alpha_weight, 0.0, 1.0));
			out_alpha *= tex_alpha_factor;
		}
	}
	out_alpha = pow(clamp(out_alpha, 0.0, 1.0), max(alpha_power, 0.01));
	out_alpha = clamp(out_alpha + alpha_bias, 0.0, 1.0);
	if (use_distance_lod && fade_end_distance > fade_start_distance) {
		float fade = 1.0 - smoothstep(fade_start_distance, fade_end_distance, v_camera_distance);
		out_alpha *= clamp(fade, 0.0, 1.0);
	}

	if (debug_rigidity) {
		ALBEDO = vec3(v_rigidity);
		EMISSION = vec3(v_rigidity);
		ROUGHNESS = 1.0;
		METALLIC = 0.0;
		SPECULAR = 0.0;
		ALPHA = 1.0;
	} else {
		ALBEDO = base_albedo;
		vec3 geometric_normal = _safe_normalize(NORMAL, vec3(0.0, 0.0, 1.0));
		NORMAL = _sample_view_space_normal(mapped_uv, geometric_normal, v_view_tangent, v_view_binormal);
		ROUGHNESS = roughness;
		METALLIC = metallic;
		SPECULAR = specular;
		bool scissor_active = (alpha_mode == 3) || use_alpha_scissor;
		ALPHA_SCISSOR_THRESHOLD = scissor_active ? alpha_scissor_threshold : 0.0;
		bool blend_active = (alpha_mode != 1) || force_transparent;
		ALPHA = blend_active ? out_alpha : 1.0;
	}
}
