shader_type spatial;
render_mode depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

global uniform float densetsu_env_wetness_amount;
global uniform float densetsu_env_snow_amount;
global uniform vec4 densetsu_env_global_tint : source_color;

group_uniforms material_a;
uniform bool material_a_use_terrain3d_share = false;
uniform sampler2D albedo_texture_a : source_color;
uniform vec4 albedo_tint_a : source_color = vec4(1.0);
uniform sampler2D normal_texture_a : hint_normal;
uniform float normal_scale_a : hint_range(0.0, 4.0) = 1.0;
uniform sampler2D orm_texture_a;
uniform float roughness_multiplier_a : hint_range(0.0, 4.0) = 1.0;
uniform float metallic_multiplier_a : hint_range(0.0, 4.0) = 1.0;
uniform vec2 uv_scale_a = vec2(1.0);
uniform vec2 uv_offset_a = vec2(0.0);
uniform vec3 triplanar_scale_a = vec3(1.0);
uniform vec3 triplanar_offset_a = vec3(0.0);

group_uniforms material_b;
uniform bool material_b_use_terrain3d_share = false;
uniform sampler2D albedo_texture_b : source_color;
uniform vec4 albedo_tint_b : source_color = vec4(1.0);
uniform sampler2D normal_texture_b : hint_normal;
uniform float normal_scale_b : hint_range(0.0, 4.0) = 1.0;
uniform sampler2D orm_texture_b;
uniform float roughness_multiplier_b : hint_range(0.0, 4.0) = 1.0;
uniform float metallic_multiplier_b : hint_range(0.0, 4.0) = 1.0;
uniform vec2 uv_scale_b = vec2(1.0);
uniform vec2 uv_offset_b = vec2(0.0);
uniform vec3 triplanar_scale_b = vec3(1.0);
uniform vec3 triplanar_offset_b = vec3(0.0);

group_uniforms blend_settings;
uniform float slope_start_degrees : hint_range(0.0, 90.0) = 25.0;
uniform float slope_end_degrees : hint_range(0.0, 90.0) = 55.0;
uniform bool invert_slope = false;
uniform int slope_face_filter : hint_enum("Any", "Upward Only", "Downward Only") = 0;
uniform float slope_influence : hint_range(0.0, 1.0) = 1.0;
uniform float altitude_start = 0.0;
uniform float altitude_end = 10.0;
uniform bool invert_altitude = false;
uniform float altitude_influence : hint_range(0.0, 1.0) = 0.0;
uniform float blend_bias : hint_range(-1.0, 1.0) = 0.0;
uniform int albedo_blend_mode : hint_enum("Mix", "Add", "Subtract", "Multiply", "Normalized Blend") = 0;
uniform bool use_world_altitude = true;
uniform float altitude_world_offset = 0.0;
uniform bool normal_priority_blending = true;
uniform float normal_priority_strength : hint_range(0.0, 1.0, 0.01) = 0.75;
uniform float normal_priority_contrast : hint_range(0.1, 8.0, 0.01) = 2.0;

group_uniforms triplanar;
uniform int projection_mode : hint_enum("Mesh UV", "Object Triplanar", "World Triplanar") = 2;
uniform float triplanar_sharpness : hint_range(1.0, 32.0) = 6.0;
uniform vec3 triplanar_world_offset = vec3(0.0);
uniform vec3 triplanar_object_offset = vec3(0.0);

group_uniforms lod;
uniform bool use_distance_lod = false;
// Fades normal-map sampling/detail out over distance. Equal/invalid values disable this LOD.
uniform float normal_lod_start_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;
uniform float normal_lod_end_distance : hint_range(0.0, 2000.0, 0.1) = 0.0;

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

group_uniforms terrain3d_share;
uniform float terrain3d_blend_sharpness : hint_range(0.0, 1.0, 0.01) = 0.5;
uniform bool terrain3d_enable_projection = true;
uniform float terrain3d_projection_threshold : hint_range(0.0, 0.99, 0.01) = 0.8;
uniform float terrain3d_vertex_spacing = 1.0;
uniform float terrain3d_region_size = 1024.0;
uniform float terrain3d_region_texel_size = 0.0009765625;
uniform int terrain3d_region_map_size = 32;
uniform int terrain3d_region_map[1024];
uniform vec2 terrain3d_region_locations[1024];
uniform float terrain3d_texture_normal_depth_array[32];
uniform float terrain3d_texture_roughness_mod_array[32];
uniform float terrain3d_texture_uv_scale_array[32];
uniform vec2 terrain3d_texture_detile_array[32];
uniform vec4 terrain3d_texture_color_array[32];
uniform bool terrain3d_share_available = false;
uniform highp sampler2DArray terrain3d_control_maps : repeat_disable;
uniform highp sampler2DArray terrain3d_texture_array_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform highp sampler2DArray terrain3d_texture_array_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
group_uniforms;

const float DEFAULT_PBR_SPECULAR = 0.25;
const float DIV_255 = 0.003921568627450;
const float TAU_16TH = -0.392699081698724;

varying vec3 local_position;
varying vec3 model_origin_world;
varying vec3 world_position;
varying vec3 world_normal;
varying float camera_distance;

#define DECODE_BLEND(control) float(control >> 14u & 0xFFu) * DIV_255
#define DECODE_BASE(control) int(control >> 27u & 0x1Fu)
#define DECODE_OVER(control) int(control >> 22u & 0x1Fu)
#define DECODE_ANGLE(control) float(control >> 10u & 0xFu) * TAU_16TH
#define DECODE_SCALE(control) (0.9 - float(((control >> 7u & 0x7u) + 3u) % 8u + 1u) * 0.1)

vec2 apply_uv(vec2 base_uv, vec2 uv_scale, vec2 uv_offset) {
	return base_uv * uv_scale + uv_offset;
}

vec2 rotate_vec2(const vec2 v, const vec2 cs) {
	return vec2(cs.x * v.x + cs.y * v.y, cs.x * v.y - cs.y * v.x);
}

float random(in vec2 xy) {
	return fract(sin(dot(xy, vec2(12.9898, 78.233))) * 43758.5453);
}

float slope_factor_from_normal(vec3 nrm) {
	vec3 normalized_normal = normalize(nrm);
	if (slope_face_filter == 1 && normalized_normal.y < 0.0) {
		return invert_slope ? 1.0 : 0.0;
	}
	if (slope_face_filter == 2 && normalized_normal.y > 0.0) {
		return invert_slope ? 1.0 : 0.0;
	}
	float up_dot = clamp(abs(normalized_normal.y), 0.0, 1.0);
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

float normal_priority_from_tangent(vec3 tangent_normal_value) {
	return clamp(normalize(tangent_normal_value).z * 0.5 + 0.5, 0.0, 1.0);
}

float normal_priority_from_world(vec3 sampled_world_normal, vec3 reference_world_normal) {
	return clamp(dot(normalize(sampled_world_normal), normalize(reference_world_normal)) * 0.5 + 0.5, 0.0, 1.0);
}

float apply_normal_priority_blend(float base_blend, float priority_a, float priority_b) {
	if (!normal_priority_blending) {
		return clamp(base_blend, 0.0, 1.0);
	}
	float center_mix = 1.0 - abs(clamp(base_blend, 0.0, 1.0) * 2.0 - 1.0);
	if (center_mix <= 0.0001) {
		return clamp(base_blend, 0.0, 1.0);
	}
	float weighted_a = pow(max(priority_a, 0.0001), normal_priority_contrast);
	float weighted_b = pow(max(priority_b, 0.0001), normal_priority_contrast);
	float total_weight = max(weighted_a + weighted_b, 0.0001);
	float target_blend = weighted_b / total_weight;
	return clamp(mix(base_blend, target_blend, center_mix * normal_priority_strength), 0.0, 1.0);
}

vec3 triplanar_weights(vec3 nrm) {
	vec3 weights = pow(abs(normalize(nrm)), vec3(max(triplanar_sharpness, 1.0)));
	float total = max(weights.x + weights.y + weights.z, 0.0001);
	return weights / total;
}

vec3 triplanar_sample_position() {
	if (projection_mode == 2) {
		return world_position + triplanar_world_offset;
	}
	return local_position + triplanar_object_offset;
}

vec3 apply_triplanar_position(vec3 sample_pos, vec3 axis_scale, vec3 axis_offset) {
	return sample_pos * axis_scale + axis_offset;
}

float normal_lod_weight() {
	if (!use_distance_lod || normal_lod_end_distance <= normal_lod_start_distance) {
		return 1.0;
	}
	return 1.0 - smoothstep(normal_lod_start_distance, normal_lod_end_distance, camera_distance);
}

vec4 sample_triplanar_albedo(sampler2D texture_sampler, vec3 sample_pos, vec3 weights, vec3 axis_scale, vec3 axis_offset) {
	vec3 p = apply_triplanar_position(sample_pos, axis_scale, axis_offset);
	vec4 sample_x = texture(texture_sampler, p.zy);
	vec4 sample_y = texture(texture_sampler, p.xz);
	vec4 sample_z = texture(texture_sampler, p.xy);
	return sample_x * weights.x + sample_y * weights.y + sample_z * weights.z;
}

vec3 sample_triplanar_orm(sampler2D texture_sampler, vec3 sample_pos, vec3 weights, vec3 axis_scale, vec3 axis_offset) {
	vec3 p = apply_triplanar_position(sample_pos, axis_scale, axis_offset);
	vec3 sample_x = texture(texture_sampler, p.zy).rgb;
	vec3 sample_y = texture(texture_sampler, p.xz).rgb;
	vec3 sample_z = texture(texture_sampler, p.xy).rgb;
	return sample_x * weights.x + sample_y * weights.y + sample_z * weights.z;
}

vec3 decode_normal_map(vec3 encoded_normal) {
	return normalize(encoded_normal * 2.0 - 1.0);
}

struct Terrain3DSharedSample {
	vec4 albedo;
	vec3 orm;
	vec3 tangent_normal;
	vec3 world_normal_value;
};

ivec3 terrain3d_get_index_coord(const vec2 uv) {
	vec2 r_uv = round(uv);
	ivec2 pos = ivec2(floor(r_uv * terrain3d_region_texel_size)) + ivec2(terrain3d_region_map_size / 2);
	int bounds = int(uint(pos.x | pos.y) < uint(terrain3d_region_map_size));
	int layer_index = terrain3d_region_map[pos.y * terrain3d_region_map_size + pos.x] * bounds - 1;
	return ivec3(ivec2(mod(r_uv, terrain3d_region_size)), layer_index);
}

Terrain3DSharedSample sample_terrain3d_shared_material() {
	Terrain3DSharedSample result;
	result.albedo = vec4(1.0);
	result.orm = vec3(1.0, 1.0, 0.0);
	result.tangent_normal = vec3(0.0, 0.0, 1.0);
	result.world_normal_value = world_normal;

	ivec3 control_index = terrain3d_get_index_coord(world_position.xz);
	if (control_index.z < 0) {
		return result;
	}

	uint control = floatBitsToUint(texelFetch(terrain3d_control_maps, control_index, 0).r);
	float blend = DECODE_BLEND(control);
	ivec2 texture_id = ivec2(DECODE_BASE(control), DECODE_OVER(control));
	vec2 texture_weight = vec2(1.0 - blend, blend);

	vec2 i_pos = (terrain3d_region_locations[control_index.z] * terrain3d_region_size + vec2(control_index.xy)) * terrain3d_vertex_spacing;
	vec2 i_uv = world_position.xz;
	vec3 base_ddx = dFdx(world_position);
	vec3 base_ddy = dFdy(world_position);
	vec4 i_dd = vec4(base_ddx.xz, base_ddy.xz);
	mat2 p_align = mat2(1.0);

	if (world_normal.y <= terrain3d_projection_threshold && terrain3d_enable_projection) {
		p_align = mat2(vec2(world_normal.z, -world_normal.x), vec2(world_normal.x, world_normal.z));
		vec2 xz = round(normalize(-world_normal.xz) * 1.3065629648763765);
		xz *= abs(xz.x) + abs(xz.y) > 1.5 ? 0.7071067811865475 : 1.0;
		xz = vec2(-xz.y, xz.x);
		i_pos = floor(vec2(dot(i_pos, xz), -world_position.y));
		i_uv = vec2(dot(world_position.xz, xz), -world_position.y);
		i_dd.xy = vec2(dot(base_ddx.xz, xz), -base_ddx.y);
		i_dd.zw = vec2(dot(base_ddy.xz, xz), -base_ddy.y);
	}

	float control_scale = DECODE_SCALE(control);
	i_dd *= control_scale;
	i_uv *= control_scale;
	i_pos *= control_scale;

	float c_angle = DECODE_ANGLE(control);
	vec2 c_cs_angle = vec2(cos(c_angle), sin(c_angle));
	i_uv = rotate_vec2(i_uv, c_cs_angle);
	i_pos = rotate_vec2(i_pos, c_cs_angle);

	float sharpness = 56.0 * terrain3d_blend_sharpness + 8.0;
	float accumulated_weight = 0.0;
	vec4 albedo_sum = vec4(0.0);
	vec4 normal_rough_sum = vec4(0.0);
	float world_normal_factor = 1.0;
	vec3 T = normalize(base_ddx);
	vec3 B = -normalize(base_ddy);

	for (int layer = 0; layer < 2; layer++) {
		if (layer == 1 && (blend <= 0.0 || texture_id.y == texture_id.x)) {
			continue;
		}
		if (layer == 0 && blend >= 1.0) {
			continue;
		}
		int id = layer == 0 ? texture_id.x : texture_id.y;
		float id_weight_raw = layer == 0 ? texture_weight.x : texture_weight.y;
		float id_scale = terrain3d_texture_uv_scale_array[id];
		vec4 id_dd = i_dd * id_scale;

		vec2 uv_center = floor(i_pos * id_scale + vec2(0.5));
		vec2 id_detile = terrain3d_texture_detile_array[id] * (random(uv_center) * 2.0 - 1.0) * 6.28318530718;
		vec2 id_cs_angle = vec2(cos(id_detile.x), sin(id_detile.x));
		vec2 id_uv = rotate_vec2(i_uv * id_scale - uv_center, id_cs_angle) + uv_center + id_detile.y - 0.5;
		id_cs_angle = vec2(
			id_cs_angle.x * c_cs_angle.x - id_cs_angle.y * c_cs_angle.y,
			id_cs_angle.y * c_cs_angle.x + id_cs_angle.x * c_cs_angle.y
		);
		id_dd.xy = rotate_vec2(id_dd.xy, id_cs_angle);
		id_dd.zw = rotate_vec2(id_dd.zw, id_cs_angle);

		vec4 alb = textureGrad(terrain3d_texture_array_albedo, vec3(id_uv, float(id)), id_dd.xy, id_dd.zw);
		vec4 nrm = textureGrad(terrain3d_texture_array_normal, vec3(id_uv, float(id)), id_dd.xy, id_dd.zw);
		alb.rgb *= terrain3d_texture_color_array[id].rgb;
		nrm.a = clamp(nrm.a + terrain3d_texture_roughness_mod_array[id], 0.0, 1.0);
		nrm.xyz = nrm.xzy * 2.0 - 1.0;
		nrm.xz = p_align * rotate_vec2(nrm.xz, id_cs_angle);

		if (layer == 0) {
			world_normal_factor = dot(normalize(T * nrm.x + B * nrm.z + world_normal * nrm.y), vec3(0.0, 1.0, 0.0));
		}
		float weight_term = layer == 0 ? 1.0 : clamp(world_normal_factor, 0.0, 1.0);
		float id_weight = exp2(sharpness * log2(1.0 + id_weight_raw + alb.a * weight_term));
		albedo_sum += alb * id_weight;
		normal_rough_sum += nrm * id_weight;
		accumulated_weight += id_weight;
	}

	if (accumulated_weight <= 0.0001) {
		return result;
	}

	float inv_weight = 1.0 / accumulated_weight;
	albedo_sum *= inv_weight;
	normal_rough_sum *= inv_weight;
	result.albedo = albedo_sum;
	result.orm = vec3(1.0, clamp(normal_rough_sum.a, 0.0, 1.0), 0.0);
	result.tangent_normal = normalize(normal_rough_sum.xyz);
	result.world_normal_value = normalize(T * result.tangent_normal.x + B * result.tangent_normal.z + world_normal * result.tangent_normal.y);
	return result;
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

vec3 sample_triplanar_world_normal(sampler2D texture_sampler, vec3 sample_pos, vec3 weights, vec3 axis_scale, vec3 axis_offset, float strength, vec3 base_world_normal) {
	vec3 p = apply_triplanar_position(sample_pos, axis_scale, axis_offset);
	vec3 map_x = decode_normal_map(texture(texture_sampler, p.zy).rgb);
	vec3 map_y = decode_normal_map(texture(texture_sampler, p.xz).rgb);
	vec3 map_z = decode_normal_map(texture(texture_sampler, p.xy).rgb);

	map_x.xy *= strength;
	map_y.xy *= strength;
	map_z.xy *= strength;

	float sign_x = base_world_normal.x < 0.0 ? -1.0 : 1.0;
	float sign_y = base_world_normal.y < 0.0 ? -1.0 : 1.0;
	float sign_z = base_world_normal.z < 0.0 ? -1.0 : 1.0;

	vec3 world_x = normalize(vec3(map_x.z * sign_x, map_x.y, map_x.x));
	vec3 world_y = normalize(vec3(map_y.x, map_y.z * sign_y, map_y.y));
	vec3 world_z = normalize(vec3(map_z.x, map_z.y, map_z.z * sign_z));

	vec3 combined = world_x * weights.x + world_y * weights.y + world_z * weights.z;
	if (dot(combined, combined) <= 0.000001) {
		return normalize(base_world_normal);
	}
	return normalize(combined);
}

void vertex() {
	local_position = VERTEX;
	model_origin_world = MODEL_MATRIX[3].xyz;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	camera_distance = distance(world_position, INV_VIEW_MATRIX[3].xyz);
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

	vec4 albedo_a;
	vec4 albedo_b;
	vec3 orm_a;
	vec3 orm_b;
	vec3 final_normal;
	vec3 final_world_normal;
	vec3 tangent_normal_a = vec3(0.0, 0.0, 1.0);
	vec3 tangent_normal_b = vec3(0.0, 0.0, 1.0);
	vec3 terrain_world_normal_a = world_normal;
	vec3 terrain_world_normal_b = world_normal;
	float normal_priority_a = 0.5;
	float normal_priority_b = 0.5;
	float normal_weight = normal_lod_weight();
	if (material_a_use_terrain3d_share && terrain3d_share_available) {
		Terrain3DSharedSample terrain_sample_a = sample_terrain3d_shared_material();
		albedo_a = terrain_sample_a.albedo * albedo_tint_a;
		orm_a = terrain_sample_a.orm;
		tangent_normal_a = terrain_sample_a.tangent_normal;
		terrain_world_normal_a = terrain_sample_a.world_normal_value;
		normal_priority_a = normal_priority_from_tangent(tangent_normal_a);
	}
	if (material_b_use_terrain3d_share && terrain3d_share_available) {
		Terrain3DSharedSample terrain_sample_b = sample_terrain3d_shared_material();
		albedo_b = terrain_sample_b.albedo * albedo_tint_b;
		orm_b = terrain_sample_b.orm;
		tangent_normal_b = terrain_sample_b.tangent_normal;
		terrain_world_normal_b = terrain_sample_b.world_normal_value;
		normal_priority_b = normal_priority_from_tangent(tangent_normal_b);
	}
	if (projection_mode == 0) {
		vec2 uv_a = apply_uv(UV, uv_scale_a, uv_offset_a);
		vec2 uv_b = apply_uv(UV, uv_scale_b, uv_offset_b);
		if (!material_a_use_terrain3d_share || !terrain3d_share_available) {
			albedo_a = texture(albedo_texture_a, uv_a) * albedo_tint_a;
			orm_a = texture(orm_texture_a, uv_a).rgb;
		}
		if (!material_b_use_terrain3d_share || !terrain3d_share_available) {
			albedo_b = texture(albedo_texture_b, uv_b) * albedo_tint_b;
			orm_b = texture(orm_texture_b, uv_b).rgb;
		}
		if (normal_weight > 0.001) {
			if (!material_a_use_terrain3d_share || !terrain3d_share_available) {
				tangent_normal_a = texture(normal_texture_a, uv_a).rgb * 2.0 - 1.0;
				normal_priority_a = normal_priority_from_tangent(tangent_normal_a);
			}
			if (!material_b_use_terrain3d_share || !terrain3d_share_available) {
				tangent_normal_b = texture(normal_texture_b, uv_b).rgb * 2.0 - 1.0;
				normal_priority_b = normal_priority_from_tangent(tangent_normal_b);
			}
			blend = apply_normal_priority_blend(blend, normal_priority_a, normal_priority_b);
			final_normal = normalize(mix(tangent_normal_a, tangent_normal_b, blend));
		} else {
			final_normal = vec3(0.0, 0.0, 1.0);
		}
		final_world_normal = world_normal;
	} else {
		vec3 sample_pos = triplanar_sample_position();
		vec3 axis_weights = triplanar_weights(world_normal);
		if (!material_a_use_terrain3d_share || !terrain3d_share_available) {
			albedo_a = sample_triplanar_albedo(albedo_texture_a, sample_pos, axis_weights, triplanar_scale_a, triplanar_offset_a) * albedo_tint_a;
			orm_a = sample_triplanar_orm(orm_texture_a, sample_pos, axis_weights, triplanar_scale_a, triplanar_offset_a);
		}
		if (!material_b_use_terrain3d_share || !terrain3d_share_available) {
			albedo_b = sample_triplanar_albedo(albedo_texture_b, sample_pos, axis_weights, triplanar_scale_b, triplanar_offset_b) * albedo_tint_b;
			orm_b = sample_triplanar_orm(orm_texture_b, sample_pos, axis_weights, triplanar_scale_b, triplanar_offset_b);
		}
		if (normal_weight > 0.001) {
			vec3 world_normal_a = terrain_world_normal_a;
			vec3 world_normal_b = terrain_world_normal_b;
			if (!material_a_use_terrain3d_share || !terrain3d_share_available) {
				world_normal_a = sample_triplanar_world_normal(normal_texture_a, sample_pos, axis_weights, triplanar_scale_a, triplanar_offset_a, normal_scale_a, world_normal);
				normal_priority_a = normal_priority_from_world(world_normal_a, world_normal);
			}
			if (!material_b_use_terrain3d_share || !terrain3d_share_available) {
				world_normal_b = sample_triplanar_world_normal(normal_texture_b, sample_pos, axis_weights, triplanar_scale_b, triplanar_offset_b, normal_scale_b, world_normal);
				normal_priority_b = normal_priority_from_world(world_normal_b, world_normal);
			}
			if (material_a_use_terrain3d_share && terrain3d_share_available) {
				normal_priority_a = normal_priority_from_world(terrain_world_normal_a, world_normal);
			}
			if (material_b_use_terrain3d_share && terrain3d_share_available) {
				normal_priority_b = normal_priority_from_world(terrain_world_normal_b, world_normal);
			}
			blend = apply_normal_priority_blend(blend, normal_priority_a, normal_priority_b);
			final_world_normal = normalize(mix(world_normal, normalize(mix(world_normal_a, world_normal_b, blend)), normal_weight));
		} else {
			final_world_normal = world_normal;
		}
		final_normal = vec3(0.0, 0.0, 1.0);
	}
	vec4 final_albedo = blend_albedo(albedo_a, albedo_b, blend);
	vec3 final_orm = mix(orm_a, orm_b, blend);
	float final_roughness = mix(orm_a.g * roughness_multiplier_a, orm_b.g * roughness_multiplier_b, blend);
	float final_metallic = 0.0;
	float output_roughness = final_roughness;
	vec3 output_albedo = final_albedo.rgb;
	float output_specular = DEFAULT_PBR_SPECULAR;

	if (environment_response_enabled) {
		float geometric_up_dot = clamp(world_normal.y, -1.0, 1.0);
		float tangent_normal_z = projection_mode == 0 ? final_normal.z : 1.0;
		float wetness_amount = clamp(environment_local_wetness_amount + (environment_response_use_global_controls ? densetsu_env_wetness_amount : 0.0), 0.0, 1.0);
		float snow_amount = clamp(environment_local_snow_amount + (environment_response_use_global_controls ? densetsu_env_snow_amount : 0.0), 0.0, 1.0);
		vec4 final_tint = environment_local_tint * (environment_response_use_global_controls ? densetsu_env_global_tint : vec4(1.0));

		if (environment_wetness_enabled && wetness_amount > 0.0) {
			float wetness_mask = wetness_amount * build_environment_accumulation_mask(
				geometric_up_dot,
				tangent_normal_z,
				environment_wetness_upward_min_dot,
				environment_wetness_upward_max_dot,
				environment_wetness_surface_angle_influence,
				environment_wetness_normal_min_z,
				environment_wetness_normal_max_z,
				environment_wetness_normal_influence
			);
			if (environment_wetness_affect_albedo && environment_wetness_albedo_darken > 0.0) {
				output_albedo = mix(output_albedo, output_albedo * (1.0 - environment_wetness_albedo_darken), wetness_mask);
			}
			if (environment_wetness_affect_albedo && environment_wetness_albedo_tint_strength > 0.0) {
				vec3 wetness_tinted_albedo = output_albedo * environment_wetness_albedo_tint.rgb;
				output_albedo = mix(output_albedo, wetness_tinted_albedo, wetness_mask * environment_wetness_albedo_tint_strength);
			}
			output_roughness = mix(output_roughness, environment_wetness_roughness_target, wetness_mask);
			output_specular = mix(output_specular, environment_wetness_specular_target, wetness_mask);
		}

		if (environment_snow_enabled && snow_amount > 0.0) {
			float snow_mask = snow_amount * environment_snow_blend_strength * build_environment_accumulation_mask(
				geometric_up_dot,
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
						snow_albedo = sample_triplanar_albedo(environment_snow_albedo_texture, world_position, triplanar_weights(final_world_normal), environment_snow_uv_scale, environment_snow_uv_offset) * environment_snow_albedo_color;
					} else if (environment_snow_use_albedo_texture) {
						snow_albedo = texture(environment_snow_albedo_texture, apply_uv(UV, environment_snow_uv_scale.xy, environment_snow_uv_offset.xy)) * environment_snow_albedo_color;
					}
					output_albedo = mix(output_albedo, snow_albedo.rgb, snow_mask);
				}
				output_roughness = mix(output_roughness, environment_snow_roughness_target, snow_mask);
				output_specular = mix(output_specular, environment_snow_specular_target, snow_mask);
			}
		}

		output_albedo *= final_tint.rgb;
	}

	ALBEDO = output_albedo;
	AO = final_orm.r;
	ROUGHNESS = output_roughness;
	METALLIC = final_metallic;
	SPECULAR = output_specular;
	if (projection_mode == 0) {
		NORMAL_MAP = final_normal * 0.5 + 0.5;
		NORMAL_MAP_DEPTH = mix(normal_scale_a, normal_scale_b, blend) * normal_weight;
	} else {
		NORMAL = normalize((VIEW_MATRIX * vec4(final_world_normal, 0.0)).xyz);
	}
}
