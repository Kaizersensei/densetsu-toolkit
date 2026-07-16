shader_type spatial;
render_mode blend_mix, cull_disabled;

// Densetsu Wind (DFWn): curve-driven wind deformation using a rigidity ramp.
// Black on ramp = floppy (moves more), White = rigid (moves less).

group_uniforms RigidityCurve;
uniform sampler2D rigidity_ramp;
uniform int axis : hint_enum("X", "Y", "Z") = 1;
uniform bool axis_flip = false;
uniform float axis_min = 0.0;
uniform float axis_max = 1.0;
uniform float rigidity_power : hint_range(0.01, 8.0, 0.01) = 1.0;

group_uniforms Wind;
// Wind direction is interpreted in OBJECT SPACE (mesh local space).
uniform vec3 wind_dir = vec3(1.0, 0.0, 0.0);
uniform float amp : hint_range(0.0, 4.0, 0.001) = 0.15;
uniform float speed : hint_range(0.0, 20.0, 0.001) = 1.0;
uniform float freq_main : hint_range(0.0, 32.0, 0.001) = 1.5;

group_uniforms Flutter;
uniform float flutter_amp : hint_range(0.0, 2.0, 0.001) = 0.03;
uniform float flutter_freq : hint_range(0.0, 64.0, 0.001) = 6.0;
uniform float flutter_speed : hint_range(0.0, 32.0, 0.001) = 2.5;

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

group_uniforms UVPan;
uniform bool uv_pan_enabled = false;
uniform vec2 uv_pan_direction = vec2(1.0, 0.0);
uniform float uv_pan_speed : hint_range(-32.0, 32.0, 0.001) = 0.0;

group_uniforms Triplanar;
uniform bool use_triplanar = false;
uniform bool triplanar_world_space = false;
uniform float triplanar_scale : hint_range(0.001, 128.0, 0.001) = 1.0;
uniform vec2 triplanar_offset = vec2(0.0, 0.0);
uniform float triplanar_blend_sharpness : hint_range(0.1, 16.0, 0.1) = 4.0;

group_uniforms Alpha;
uniform int alpha_mode : hint_enum("Auto", "Opaque", "Blend", "Scissor") = 2;
uniform float opacity : hint_range(0.0, 1.0, 0.001) = 1.0;
uniform float alpha_mul : hint_range(0.0, 1.0, 0.001) = 1.0;
uniform float alpha_power : hint_range(0.01, 4.0, 0.01) = 1.0;
uniform float alpha_bias : hint_range(-1.0, 1.0, 0.001) = 0.0;
uniform bool use_albedo_tex_alpha = true;
uniform float albedo_tex_alpha_weight : hint_range(0.0, 1.0, 0.001) = 1.0;
uniform bool alpha_rebuild_enabled = false;
uniform float alpha_rebuild_color_weight : hint_range(0.0, 4.0, 0.001) = 1.0;
uniform float alpha_rebuild_tex_alpha_weight : hint_range(0.0, 4.0, 0.001) = 1.0;
uniform float alpha_rebuild_tex_luma_weight : hint_range(0.0, 4.0, 0.001) = 0.0;
uniform bool alpha_rebuild_normalize_weights = true;
uniform float alpha_rebuild_bias : hint_range(-1.0, 1.0, 0.001) = 0.0;
uniform int alpha_fallback_mode : hint_enum("Off", "Dither Coverage") = 0;
uniform float alpha_dither_scale : hint_range(0.25, 8.0, 0.25) = 1.0;
uniform bool use_alpha_scissor = false;
uniform float alpha_scissor_threshold : hint_range(0.0, 1.0, 0.001) = 0.5;
uniform bool force_transparent = false;
uniform float roughness : hint_range(0.0, 1.0, 0.001) = 0.85;
uniform float metallic : hint_range(0.0, 1.0, 0.001) = 0.0;

group_uniforms LOD;
uniform bool use_distance_lod = false;
uniform float wind_disable_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;
uniform float fade_start_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;
uniform float fade_end_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;

group_uniforms Debug;
uniform bool debug_rigidity = false;

varying float v_rigidity;
varying float v_flex;
varying float v_axis_u;
varying vec3 v_local_pos;
varying vec3 v_local_normal;
varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying float v_camera_distance;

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

void vertex() {
	vec3 base_local_pos = VERTEX;
	vec3 base_local_normal = NORMAL;
	vec3 base_world_pos = (MODEL_MATRIX * vec4(base_local_pos, 1.0)).xyz;
	vec3 base_world_normal = normalize((MODEL_MATRIX * vec4(base_local_normal, 0.0)).xyz);
	v_camera_distance = distance(base_world_pos, INV_VIEW_MATRIX[3].xyz);
	bool wind_lod_disabled = use_distance_lod && wind_disable_distance > 0.0 && v_camera_distance > wind_disable_distance;

	vec3 pos = base_local_pos;
	float pos_axis = _axis_value(pos, axis);
	float span = max(axis_max - axis_min, 1e-5);
	float u = clamp((pos_axis - axis_min) / span, 0.0, 1.0);
	if (axis_flip) {
		u = 1.0 - u;
	}

	float rigidity = texture(rigidity_ramp, vec2(u, 0.5)).r;
	rigidity = pow(clamp(rigidity, 0.0, 1.0), max(rigidity_power, 0.01));
	float flex = 1.0 - rigidity;

	vec3 world_pos = base_world_pos;
	float quant = max(phase_quantize, 1e-5);
	vec2 phase_cell = floor(world_pos.xz / quant);
	float phase = _hash12(phase_cell + vec2(seed, seed * 1.6180339)) * 6.28318530718;

	if (!wind_lod_disabled && use_noise_tex) {
		vec2 nuv = phase_cell * noise_tex_scale * 0.01 + vec2(seed * 0.017, seed * 0.023);
		float n = texture(noise_tex, nuv).r * 2.0 - 1.0;
		phase += n * noise_tex_influence * 6.28318530718;
	}

	float t = TIME;
	if (!wind_lod_disabled) {
		float main_wave = sin(t * speed + phase + u * freq_main);
		float gust = 1.0 + gust_amount * sin(t * gust_speed + phase * 1.7);
		float flutter = sin(t * flutter_speed + phase * 3.1 + u * flutter_freq);
		float signal = (main_wave * amp * gust) + (flutter * flutter_amp * flex);

		vec3 dir = wind_dir;
		float dir_len = length(dir);
		if (dir_len > 1e-5) {
			dir /= dir_len;
			VERTEX += dir * signal * flex;
		}
	}

	v_rigidity = rigidity;
	v_flex = flex;
	v_axis_u = u;
	v_local_pos = base_local_pos;
	v_local_normal = base_local_normal;
	v_world_pos = base_world_pos;
	v_world_normal = base_world_normal;
}

vec4 _sample_albedo_texture(vec2 uv_in) {
	vec2 uv_pan = vec2(0.0);
	if (uv_pan_enabled) {
		vec2 pan_dir = uv_pan_direction;
		float pan_len = length(pan_dir);
		if (pan_len > 1e-5) {
			pan_dir /= pan_len;
		}
		uv_pan = pan_dir * uv_pan_speed * TIME;
	}
	if (use_triplanar) {
		float safe_scale = max(triplanar_scale, 0.0001);
		float sharpness = max(triplanar_blend_sharpness, 0.1);
		vec3 sample_pos = triplanar_world_space ? v_world_pos : v_local_pos;
		vec3 blend_nrm = triplanar_world_space ? v_world_normal : v_local_normal;
		blend_nrm = abs(normalize(blend_nrm));
		blend_nrm = pow(blend_nrm, vec3(sharpness));
		blend_nrm /= max(dot(blend_nrm, vec3(1.0)), 0.0001);

		vec3 p = sample_pos * safe_scale + vec3(triplanar_offset.x + uv_pan.x, 0.0, triplanar_offset.y + uv_pan.y);
		vec4 sx = texture(albedo_tex, p.yz);
		vec4 sy = texture(albedo_tex, p.xz);
		vec4 sz = texture(albedo_tex, p.xy);
		return sx * blend_nrm.x + sy * blend_nrm.y + sz * blend_nrm.z;
	}
	vec2 mapped_uv = uv_in * uv_scale + uv_offset + uv_pan;
	return texture(albedo_tex, mapped_uv);
}

void fragment() {
	if (cull_mode == 0 && !FRONT_FACING) {
		discard;
	}
	if (cull_mode == 1 && FRONT_FACING) {
		discard;
	}

	vec3 base_albedo = albedo_color.rgb;
	float src_color_alpha = clamp(albedo_color.a, 0.0, 1.0);
	float src_tex_alpha = 1.0;
	float src_tex_luma = 1.0;
	float out_alpha = clamp(src_color_alpha * alpha_mul * opacity, 0.0, 1.0);
	if (use_albedo_tex) {
		vec4 tex_sample = _sample_albedo_texture(UV);
		vec3 tinted_tex = tex_sample.rgb * albedo_color.rgb;
		base_albedo = mix(base_albedo, tinted_tex, clamp(albedo_tex_mix, 0.0, 1.0));
		src_tex_alpha = clamp(tex_sample.a, 0.0, 1.0);
		src_tex_luma = clamp(dot(tex_sample.rgb, vec3(0.299, 0.587, 0.114)), 0.0, 1.0);
		if (use_albedo_tex_alpha) {
			float tex_alpha_factor = mix(1.0, src_tex_alpha, clamp(albedo_tex_alpha_weight, 0.0, 1.0));
			out_alpha *= tex_alpha_factor;
		}
	}
	if (alpha_rebuild_enabled) {
		float rebuilt = src_color_alpha * alpha_rebuild_color_weight;
		rebuilt += src_tex_alpha * alpha_rebuild_tex_alpha_weight;
		rebuilt += src_tex_luma * alpha_rebuild_tex_luma_weight;
		float w_sum = alpha_rebuild_color_weight + alpha_rebuild_tex_alpha_weight + alpha_rebuild_tex_luma_weight;
		if (alpha_rebuild_normalize_weights && w_sum > 0.0001) {
			rebuilt /= w_sum;
		}
		rebuilt = clamp(rebuilt + alpha_rebuild_bias, 0.0, 1.0);
		out_alpha = rebuilt * alpha_mul * opacity;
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
		ROUGHNESS = roughness;
		METALLIC = metallic;
		bool scissor_active = (alpha_mode == 3) || use_alpha_scissor;
		if (scissor_active) {
			ALPHA_SCISSOR_THRESHOLD = alpha_scissor_threshold;
		} else {
			ALPHA_SCISSOR_THRESHOLD = 0.0;
		}
		bool blend_active = (alpha_mode != 1) || force_transparent;
		if (blend_active) {
			if (alpha_fallback_mode == 1) {
				float dither = _hash12(floor(FRAGCOORD.xy * max(alpha_dither_scale, 0.25)));
				if (dither > out_alpha) {
					discard;
				}
				ALPHA = 1.0;
			} else {
				ALPHA = out_alpha;
			}
		} else {
			ALPHA = 1.0;
		}
	}
}
