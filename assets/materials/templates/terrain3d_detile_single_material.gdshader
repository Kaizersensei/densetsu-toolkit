shader_type spatial;
render_mode depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

global uniform float densetsu_env_wetness_amount;
global uniform float densetsu_env_snow_amount;
global uniform vec4 densetsu_env_global_tint : source_color;

group_uniforms material;
uniform sampler2D albedo_texture : source_color;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform sampler2D normal_texture : hint_normal;
uniform float normal_scale : hint_range(0.0, 4.0) = 1.0;
uniform sampler2D orm_texture;
uniform float roughness_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float metallic_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform vec2 uv_scale = vec2(1.0);
uniform vec2 uv_offset = vec2(0.0);

group_uniforms detile;
uniform bool use_detile = true;
uniform float detile_cell_scale : hint_range(0.05, 8.0) = 0.75;
uniform float detile_offset_strength : hint_range(0.0, 1.0) = 0.35;
uniform float detile_blend_sharpness : hint_range(0.2, 4.0) = 1.0;
uniform bool detile_random_rotate = true;
uniform bool detile_random_mirror = true;

group_uniforms detile_blend_graph;
uniform int detile_blend_graph_mode : hint_enum("Linear", "Smoothstep", "Smootherstep", "Power", "Clip", "Contrast") = 1;
uniform float detile_blend_input_min : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float detile_blend_input_max : hint_range(0.0, 1.0, 0.001) = 1.0;
uniform float detile_blend_gamma : hint_range(0.05, 8.0, 0.001) = 1.0;
uniform float detile_blend_contrast : hint_range(0.0, 8.0, 0.001) = 1.0;
uniform float detile_blend_clip_threshold : hint_range(0.0, 1.0, 0.001) = 0.5;
uniform float detile_blend_clip_softness : hint_range(0.0, 0.5, 0.001) = 0.0;
uniform float detile_blend_output_min : hint_range(0.0, 1.0, 0.001) = 0.0;
uniform float detile_blend_output_max : hint_range(0.0, 1.0, 0.001) = 1.0;

group_uniforms lod;
uniform bool use_distance_lod = false;
// Detile fades to direct UV sampling from start to end. Equal/invalid values disable this LOD.
uniform float detile_lod_start_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;
uniform float detile_lod_end_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;

group_uniforms environment_response;
uniform bool environment_response_enabled = false;
uniform bool environment_response_use_global_controls = true;
uniform float environment_local_wetness_amount : hint_range(0.0, 1.0) = 0.0;
uniform float environment_local_snow_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 environment_local_tint : source_color = vec4(1.0);

uniform bool environment_wetness_enabled = true;
uniform bool environment_wetness_affect_albedo = false;
uniform vec4 environment_wetness_albedo_tint : source_color = vec4(1.0);
uniform float environment_wetness_albedo_tint_strength : hint_range(0.0, 1.0) = 0.0;
uniform float environment_wetness_albedo_darken : hint_range(0.0, 1.0) = 0.08;
uniform float environment_wetness_roughness_target : hint_range(0.0, 1.0) = 0.08;
uniform float environment_wetness_specular_target : hint_range(0.0, 1.0) = 0.85;
uniform float environment_wetness_upward_min_dot : hint_range(-1.0, 1.0) = 0.0;
uniform float environment_wetness_upward_max_dot : hint_range(-1.0, 1.0) = 0.85;
uniform float environment_wetness_surface_angle_influence : hint_range(0.0, 1.0) = 1.0;
uniform float environment_wetness_normal_min_z : hint_range(0.0, 1.0) = 0.45;
uniform float environment_wetness_normal_max_z : hint_range(0.0, 1.0) = 0.98;
uniform float environment_wetness_normal_influence : hint_range(0.0, 1.0) = 0.0;

uniform bool environment_snow_enabled = false;
uniform bool environment_snow_affect_albedo = false;
uniform bool environment_snow_use_albedo_texture = false;
uniform sampler2D environment_snow_albedo_texture : source_color;
uniform vec4 environment_snow_albedo_color : source_color = vec4(1.0);
uniform bool environment_snow_use_triplanar = true;
uniform vec3 environment_snow_uv_scale = vec3(0.12);
uniform vec3 environment_snow_uv_offset = vec3(0.0);
uniform float environment_snow_roughness_target : hint_range(0.0, 1.0) = 0.88;
uniform float environment_snow_specular_target : hint_range(0.0, 1.0) = 0.45;
uniform float environment_snow_upward_min_dot : hint_range(-1.0, 1.0) = 0.2;
uniform float environment_snow_upward_max_dot : hint_range(-1.0, 1.0) = 0.95;
uniform float environment_snow_surface_angle_influence : hint_range(0.0, 1.0) = 1.0;
uniform float environment_snow_normal_min_z : hint_range(0.0, 1.0) = 0.55;
uniform float environment_snow_normal_max_z : hint_range(0.0, 1.0) = 0.995;
uniform float environment_snow_normal_influence : hint_range(0.0, 1.0) = 0.0;
uniform float environment_snow_blend_strength : hint_range(0.0, 1.0) = 1.0;

group_uniforms terrain_local_driver;
uniform bool terrain_local_driver_enabled = false;
uniform float terrain_local_slope_shape : hint_range(0.05, 8.0, 0.01) = 1.0;
uniform float terrain_local_height_shape : hint_range(0.05, 8.0, 0.01) = 1.0;
uniform float terrain_local_shore_distance_shape : hint_range(0.05, 8.0, 0.01) = 1.0;
uniform float terrain_local_snow_distance_shape : hint_range(0.05, 8.0, 0.01) = 1.0;
uniform bool terrain_local_wetness_enabled = true;
uniform float terrain_local_wetness_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform bool terrain_local_snow_enabled = true;
uniform float terrain_local_snow_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform bool terrain_local_tint_enabled = true;
uniform float terrain_local_tint_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float terrain_local_roughness_response : hint_range(0.0, 2.0, 0.01) = 1.0;
uniform float terrain_local_specular_response : hint_range(0.0, 2.0, 0.01) = 1.0;

varying float camera_distance;
varying vec3 world_position;
varying vec3 world_normal;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

vec2 hash22(vec2 p) {
	return fract(sin(vec2(
		dot(p, vec2(127.1, 311.7)),
		dot(p, vec2(269.5, 183.3))
	)) * 43758.5453123);
}

vec2 rotate_quarter_turn(vec2 value, int turns) {
	if (turns == 1) {
		return vec2(-value.y, value.x);
	}
	if (turns == 2) {
		return vec2(-value.x, -value.y);
	}
	if (turns == 3) {
		return vec2(value.y, -value.x);
	}
	return value;
}

vec2 transform_detile_local(vec2 local_uv, vec2 cell, out int turns, out float mirror_sign) {
	turns = 0;
	if (detile_random_rotate) {
		turns = int(floor(hash21(cell + vec2(17.0, 23.0)) * 4.0));
	}
	mirror_sign = 1.0;
	if (detile_random_mirror && hash21(cell + vec2(41.0, 59.0)) > 0.5) {
		mirror_sign = -1.0;
	}
	vec2 centered = local_uv * 2.0 - 1.0;
	centered.x *= mirror_sign;
	centered = rotate_quarter_turn(centered, turns);
	return centered * 0.5 + 0.5;
}

vec2 detile_sample_uv(vec2 base_uv, vec2 cell, out int turns, out float mirror_sign) {
	float safe_cell_scale = max(detile_cell_scale, 0.0001);
	vec2 scaled_uv = base_uv / safe_cell_scale;
	vec2 local_uv = fract(scaled_uv - cell);
	vec2 transformed_local = transform_detile_local(local_uv, cell, turns, mirror_sign);
	vec2 random_offset = (hash22(cell + vec2(73.0, 29.0)) - 0.5) * detile_offset_strength;
	return (cell + transformed_local + random_offset) * safe_cell_scale;
}

float detile_graph_value(float value) {
	float input_span = max(detile_blend_input_max - detile_blend_input_min, 0.0001);
	float v = clamp((value - detile_blend_input_min) / input_span, 0.0, 1.0);

	if (detile_blend_graph_mode == 1) {
		v = smoothstep(0.0, 1.0, v);
	} else if (detile_blend_graph_mode == 2) {
		v = v * v * v * (v * (v * 6.0 - 15.0) + 10.0);
	} else if (detile_blend_graph_mode == 3) {
		v = pow(max(v, 0.0), max(detile_blend_gamma, 0.0001));
	} else if (detile_blend_graph_mode == 4) {
		float softness = max(detile_blend_clip_softness, 0.0);
		if (softness <= 0.0001) {
			v = step(detile_blend_clip_threshold, v);
		} else {
			v = smoothstep(detile_blend_clip_threshold - softness, detile_blend_clip_threshold + softness, v);
		}
	}

	if (detile_blend_graph_mode != 3) {
		v = pow(max(v, 0.0), max(detile_blend_gamma * detile_blend_sharpness, 0.0001));
	}
	v = clamp((v - 0.5) * detile_blend_contrast + 0.5, 0.0, 1.0);
	return mix(detile_blend_output_min, detile_blend_output_max, v);
}

vec2 detile_graph_vec2(vec2 value) {
	return vec2(detile_graph_value(value.x), detile_graph_value(value.y));
}

float detile_lod_weight() {
	if (!use_distance_lod || detile_lod_end_distance <= detile_lod_start_distance) {
		return 1.0;
	}
	return 1.0 - smoothstep(detile_lod_start_distance, detile_lod_end_distance, camera_distance);
}

float build_environment_accumulation_mask(float world_up_dot, float tangent_normal_z, float upward_min_dot, float upward_max_dot, float surface_angle_influence, float normal_min_z, float normal_max_z, float normal_influence) {
	float min_dot = clamp(min(upward_min_dot, upward_max_dot), 0.0, 1.0);
	float max_dot = clamp(max(upward_min_dot, upward_max_dot), 0.0, 1.0);
	float angle_mask = smoothstep(min_dot, max_dot, clamp(world_up_dot, 0.0, 1.0));
	angle_mask = mix(1.0, angle_mask, clamp(surface_angle_influence, 0.0, 1.0));
	float normal_mask = smoothstep(normal_min_z, normal_max_z, clamp(tangent_normal_z, 0.0, 1.0));
	normal_mask = mix(1.0, normal_mask, clamp(normal_influence, 0.0, 1.0));
	return clamp(angle_mask * normal_mask, 0.0, 1.0);
}

vec3 triplanar_weights(vec3 nrm) {
	vec3 weights = abs(normalize(nrm));
	return weights / max(weights.x + weights.y + weights.z, 0.0001);
}

vec4 sample_environment_triplanar_color(sampler2D texture_sampler, vec3 sample_pos, vec3 sample_normal, vec3 uv_scale_value, vec3 uv_offset_value) {
	vec3 weights = triplanar_weights(sample_normal);
	vec3 p = sample_pos * uv_scale_value + uv_offset_value;
	vec4 sample_x = texture(texture_sampler, p.zy);
	vec4 sample_y = texture(texture_sampler, p.xz);
	vec4 sample_z = texture(texture_sampler, p.xy);
	return sample_x * weights.x + sample_y * weights.y + sample_z * weights.z;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	camera_distance = distance(world_position, INV_VIEW_MATRIX[3].xyz);
}

vec4 sample_detiled_albedo(sampler2D texture_sampler, vec2 base_uv) {
	float lod_weight = detile_lod_weight();
	if (!use_detile || lod_weight <= 0.001) {
		return texture(texture_sampler, base_uv);
	}
	float safe_cell_scale = max(detile_cell_scale, 0.0001);
	vec2 scaled_uv = base_uv / safe_cell_scale;
	vec2 cell = floor(scaled_uv);
	vec2 frac_uv = fract(scaled_uv);
	vec2 blend_uv = detile_graph_vec2(frac_uv);
	float w00 = (1.0 - blend_uv.x) * (1.0 - blend_uv.y);
	float w10 = blend_uv.x * (1.0 - blend_uv.y);
	float w01 = (1.0 - blend_uv.x) * blend_uv.y;
	float w11 = blend_uv.x * blend_uv.y;

	int turns00; float mirror00;
	int turns10; float mirror10;
	int turns01; float mirror01;
	int turns11; float mirror11;
	vec2 uv00 = detile_sample_uv(base_uv, cell, turns00, mirror00);
	vec2 uv10 = detile_sample_uv(base_uv, cell + vec2(1.0, 0.0), turns10, mirror10);
	vec2 uv01 = detile_sample_uv(base_uv, cell + vec2(0.0, 1.0), turns01, mirror01);
	vec2 uv11 = detile_sample_uv(base_uv, cell + vec2(1.0, 1.0), turns11, mirror11);

	vec4 detiled =
		texture(texture_sampler, uv00) * w00 +
		texture(texture_sampler, uv10) * w10 +
		texture(texture_sampler, uv01) * w01 +
		texture(texture_sampler, uv11) * w11;
	if (lod_weight >= 0.999) {
		return detiled;
	}
	return mix(texture(texture_sampler, base_uv), detiled, lod_weight);
}

vec3 sample_detiled_orm(sampler2D texture_sampler, vec2 base_uv) {
	return sample_detiled_albedo(texture_sampler, base_uv).rgb;
}

vec3 transform_normal_xy(vec3 tangent_normal, int turns, float mirror_sign) {
	vec2 xy = tangent_normal.xy;
	xy.x *= mirror_sign;
	xy = rotate_quarter_turn(xy, turns);
	return normalize(vec3(xy, tangent_normal.z));
}

vec3 sample_detiled_normal(sampler2D texture_sampler, vec2 base_uv) {
	float lod_weight = detile_lod_weight();
	if (!use_detile || lod_weight <= 0.001) {
		return normalize(texture(texture_sampler, base_uv).rgb * 2.0 - 1.0);
	}
	float safe_cell_scale = max(detile_cell_scale, 0.0001);
	vec2 scaled_uv = base_uv / safe_cell_scale;
	vec2 cell = floor(scaled_uv);
	vec2 frac_uv = fract(scaled_uv);
	vec2 blend_uv = detile_graph_vec2(frac_uv);
	float w00 = (1.0 - blend_uv.x) * (1.0 - blend_uv.y);
	float w10 = blend_uv.x * (1.0 - blend_uv.y);
	float w01 = (1.0 - blend_uv.x) * blend_uv.y;
	float w11 = blend_uv.x * blend_uv.y;

	int turns00; float mirror00;
	int turns10; float mirror10;
	int turns01; float mirror01;
	int turns11; float mirror11;
	vec2 uv00 = detile_sample_uv(base_uv, cell, turns00, mirror00);
	vec2 uv10 = detile_sample_uv(base_uv, cell + vec2(1.0, 0.0), turns10, mirror10);
	vec2 uv01 = detile_sample_uv(base_uv, cell + vec2(0.0, 1.0), turns01, mirror01);
	vec2 uv11 = detile_sample_uv(base_uv, cell + vec2(1.0, 1.0), turns11, mirror11);

	vec3 n00 = transform_normal_xy(texture(texture_sampler, uv00).rgb * 2.0 - 1.0, turns00, mirror00);
	vec3 n10 = transform_normal_xy(texture(texture_sampler, uv10).rgb * 2.0 - 1.0, turns10, mirror10);
	vec3 n01 = transform_normal_xy(texture(texture_sampler, uv01).rgb * 2.0 - 1.0, turns01, mirror01);
	vec3 n11 = transform_normal_xy(texture(texture_sampler, uv11).rgb * 2.0 - 1.0, turns11, mirror11);

	vec3 detiled = normalize(n00 * w00 + n10 * w10 + n01 * w01 + n11 * w11);
	if (lod_weight >= 0.999) {
		return detiled;
	}
	return normalize(mix(normalize(texture(texture_sampler, base_uv).rgb * 2.0 - 1.0), detiled, lod_weight));
}

void fragment() {
	vec2 base_uv = UV * uv_scale + uv_offset;
	vec4 albedo_sample = sample_detiled_albedo(albedo_texture, base_uv) * albedo_tint;
	vec3 orm_sample = sample_detiled_orm(orm_texture, base_uv);
	vec3 normal_sample = sample_detiled_normal(normal_texture, base_uv);
	vec3 final_albedo = albedo_sample.rgb;
	float final_roughness = orm_sample.g * roughness_multiplier;
	float final_metallic = orm_sample.b * metallic_multiplier;
	float final_specular = 0.5;

	if (environment_response_enabled) {
		float wetness_amount = clamp(environment_local_wetness_amount + (environment_response_use_global_controls ? densetsu_env_wetness_amount : 0.0), 0.0, 1.0);
		float snow_amount = clamp(environment_local_snow_amount + (environment_response_use_global_controls ? densetsu_env_snow_amount : 0.0), 0.0, 1.0);
		vec4 final_tint = environment_local_tint * (environment_response_use_global_controls ? densetsu_env_global_tint : vec4(1.0));
		float tangent_normal_z = normal_sample.z;

		if (environment_wetness_enabled && wetness_amount > 0.0) {
			float wetness_mask = wetness_amount * build_environment_accumulation_mask(
				world_normal.y,
				tangent_normal_z,
				environment_wetness_upward_min_dot,
				environment_wetness_upward_max_dot,
				environment_wetness_surface_angle_influence,
				environment_wetness_normal_min_z,
				environment_wetness_normal_max_z,
				environment_wetness_normal_influence
			);
			if (environment_wetness_affect_albedo && environment_wetness_albedo_darken > 0.0) {
				final_albedo = mix(final_albedo, final_albedo * (1.0 - environment_wetness_albedo_darken), wetness_mask);
			}
			if (environment_wetness_affect_albedo && environment_wetness_albedo_tint_strength > 0.0) {
				vec3 wetness_tinted_albedo = final_albedo * environment_wetness_albedo_tint.rgb;
				final_albedo = mix(final_albedo, wetness_tinted_albedo, wetness_mask * environment_wetness_albedo_tint_strength);
			}
			final_roughness = mix(final_roughness, environment_wetness_roughness_target, wetness_mask);
			final_specular = mix(final_specular, environment_wetness_specular_target, wetness_mask);
		}

		if (environment_snow_enabled && snow_amount > 0.0) {
			float snow_mask = snow_amount * environment_snow_blend_strength * build_environment_accumulation_mask(
				world_normal.y,
				tangent_normal_z,
				environment_snow_upward_min_dot,
				environment_snow_upward_max_dot,
				environment_snow_surface_angle_influence,
				environment_snow_normal_min_z,
				environment_snow_normal_max_z,
				environment_snow_normal_influence
			);
			if (snow_mask > 0.0) {
				if (environment_snow_affect_albedo) {
					vec4 snow_albedo = environment_snow_albedo_color;
					if (environment_snow_use_triplanar && environment_snow_use_albedo_texture) {
						snow_albedo = sample_environment_triplanar_color(environment_snow_albedo_texture, world_position, world_normal, environment_snow_uv_scale, environment_snow_uv_offset) * environment_snow_albedo_color;
					} else if (environment_snow_use_albedo_texture) {
						snow_albedo = texture(environment_snow_albedo_texture, UV * environment_snow_uv_scale.xy + environment_snow_uv_offset.xy) * environment_snow_albedo_color;
					}
					final_albedo = mix(final_albedo, snow_albedo.rgb, snow_mask);
				}
				final_roughness = mix(final_roughness, environment_snow_roughness_target, snow_mask);
				final_specular = mix(final_specular, environment_snow_specular_target, snow_mask);
			}
		}

		final_albedo *= final_tint.rgb;
	}

	ALBEDO = final_albedo;
	AO = orm_sample.r;
	ROUGHNESS = final_roughness;
	METALLIC = final_metallic;
	SPECULAR = final_specular;
	NORMAL_MAP = normal_sample * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = normal_scale;
}
