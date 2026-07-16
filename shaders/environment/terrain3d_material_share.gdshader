shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

global uniform float densetsu_env_wetness_amount;
global uniform float densetsu_env_snow_amount;
global uniform vec4 densetsu_env_global_tint : source_color;

/*
 * Terrain3D material-share shader.
 *
 * Purpose:
 * - let meshes sample the same Terrain3D texture-layer selection used by the terrain
 * - useful for props that need to visually blend into the terrain without relying on
 *   unstable overlay passes or unrelated grass/depth samplers
 *
 * Notes:
 * - this is a project-owned approximation of the Terrain3D surface path
 * - it intentionally focuses on base/overlay layer selection, color tint, UV scale,
 *   roughness, detiling, rotation, and Terrain3D cliff projection
 * - it does not currently reproduce Terrain3D color-map painting, macro variation,
 *   AO logic, or exact tangent-space normal parity
 */

#define DIV_255 0.003921568627450
#define TAU_16TH -0.392699081698724

#define DECODE_BLEND(control) float(control >> 14u & 0xFFu) * DIV_255
#define DECODE_BASE(control) int(control >> 27u & 0x1Fu)
#define DECODE_OVER(control) int(control >> 22u & 0x1Fu)
#define DECODE_ANGLE(control) float(control >> 10u & 0xFu) * TAU_16TH
#define DECODE_SCALE(control) (0.9 - float(((control >> 7u & 0x7u) + 3u) % 8u + 1u) * 0.1)

group_uniforms base_material;
uniform bool base_use_albedo_texture = true;
uniform sampler2D base_albedo_texture : source_color;
uniform vec4 base_albedo_color : source_color = vec4(1.0);
uniform vec2 base_uv_scale = vec2(1.0);
uniform vec2 base_uv_offset = vec2(0.0);
uniform bool base_use_normal_texture = false;
uniform sampler2D base_normal_texture : hint_normal;
uniform float base_normal_scale : hint_range(0.0, 4.0, 0.01) = 1.0;
uniform float base_roughness : hint_range(0.0, 1.0) = 0.8;
uniform float base_specular : hint_range(0.0, 1.0) = 0.5;
uniform float base_metallic : hint_range(0.0, 1.0) = 0.0;
group_uniforms;

group_uniforms terrain3d_share;
uniform bool terrain3d_share_enabled = true;
uniform bool terrain3d_share_available = false;
uniform float terrain3d_share_strength : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float terrain3d_share_upward_min_dot : hint_range(-1.0, 1.0, 0.01) = -1.0;
uniform float terrain3d_share_upward_max_dot : hint_range(-1.0, 1.0, 0.01) = 1.0;
uniform bool terrain3d_share_use_mask_texture = false;
uniform sampler2D terrain3d_share_mask_texture : source_color;
uniform vec2 terrain3d_share_mask_uv_scale = vec2(1.0);
uniform vec2 terrain3d_share_mask_uv_offset = vec2(0.0);
uniform float terrain3d_share_mask_strength : hint_range(0.0, 1.0, 0.01) = 1.0;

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
uniform highp sampler2DArray terrain3d_control_maps : repeat_disable;
uniform highp sampler2DArray terrain3d_texture_array_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform highp sampler2DArray terrain3d_texture_array_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
group_uniforms;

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

struct SharedTerrainMaterial {
	vec4 albedo_height;
	vec4 normal_rough;
	float normal_map_depth;
	float total_weight;
};

varying vec3 v_world_position;
varying vec3 v_world_normal;
varying vec2 v_base_uv;


float random(in vec2 xy) {
	return fract(sin(dot(xy, vec2(12.9898, 78.233))) * 43758.5453);
}


vec2 rotate_vec2(const vec2 v, const vec2 cs) {
	return vec2(cs.x * v.x + cs.y * v.y, cs.x * v.y - cs.y * v.x);
}


ivec3 terrain3d_get_index_coord(const vec2 uv) {
	vec2 r_uv = round(uv);
	ivec2 pos = ivec2(floor(r_uv * terrain3d_region_texel_size)) + ivec2(terrain3d_region_map_size / 2);
	int bounds = int(uint(pos.x | pos.y) < uint(terrain3d_region_map_size));
	int layer_index = terrain3d_region_map[pos.y * terrain3d_region_map_size + pos.x] * bounds - 1;
	return ivec3(ivec2(mod(r_uv, terrain3d_region_size)), layer_index);
}


float build_share_mask(vec3 world_normal) {
	float min_dot = min(terrain3d_share_upward_min_dot, terrain3d_share_upward_max_dot);
	float max_dot = max(terrain3d_share_upward_min_dot, terrain3d_share_upward_max_dot);
	float upward = smoothstep(min_dot, max_dot, dot(normalize(world_normal), vec3(0.0, 1.0, 0.0)));
	float mask = upward;
	if (terrain3d_share_use_mask_texture) {
		vec2 mask_uv = v_base_uv * terrain3d_share_mask_uv_scale + terrain3d_share_mask_uv_offset;
		mask *= mix(1.0, texture(terrain3d_share_mask_texture, mask_uv).r, terrain3d_share_mask_strength);
	}
	return clamp(mask * terrain3d_share_strength, 0.0, 1.0);
}


void accumulate_shared_material(
	vec3 base_ddx,
	vec3 base_ddy,
	float weight,
	ivec3 index,
	uint control,
	vec2 texture_weight,
	ivec2 texture_id,
	vec3 surface_normal,
	float surface_height,
	inout SharedTerrainMaterial mat
) {
	vec2 i_pos = (terrain3d_region_locations[index.z] * terrain3d_region_size + vec2(index.xy)) * terrain3d_vertex_spacing;
	vec2 i_uv = v_world_position.xz;
	vec4 i_dd = vec4(base_ddx.xz, base_ddy.xz);
	mat2 p_align = mat2(1.0);

	if (surface_normal.y <= terrain3d_projection_threshold && terrain3d_enable_projection) {
		p_align = mat2(vec2(surface_normal.z, -surface_normal.x), vec2(surface_normal.x, surface_normal.z));
		vec2 xz = round(normalize(-surface_normal.xz) * 1.3065629648763765);
		xz *= abs(xz.x) + abs(xz.y) > 1.5 ? 0.7071067811865475 : 1.0;
		xz = vec2(-xz.y, xz.x);
		i_pos = floor(vec2(dot(i_pos, xz), -surface_height));
		i_uv = vec2(dot(v_world_position.xz, xz), -v_world_position.y);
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

	float world_normal_factor = 1.0;
	vec3 T = normalize(base_ddx);
	vec3 B = -normalize(base_ddy);

	float blend = DECODE_BLEND(control);
	float sharpness = 56.0 * terrain3d_blend_sharpness + 8.0;

	if (blend < 1.0) {
		int id = texture_id.x;
		float id_weight_raw = texture_weight.x;
		float id_scale = terrain3d_texture_uv_scale_array[id];
		vec4 id_dd = i_dd * id_scale;

		vec2 uv_center = floor(i_pos * id_scale + vec2(0.5));
		vec2 id_detile = (random(uv_center) * 2.0 - 1.0) * terrain3d_texture_detile_array[id] * 6.28318530718;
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
		world_normal_factor = dot(T * nrm.x + B * nrm.z + surface_normal * nrm.y, vec3(0.0, 1.0, 0.0));

		float id_weight = exp2(sharpness * log2(weight + id_weight_raw + alb.a)) * weight;
		mat.albedo_height += alb * id_weight;
		mat.normal_rough += nrm * id_weight;
		mat.normal_map_depth += terrain3d_texture_normal_depth_array[id] * id_weight;
		mat.total_weight += id_weight;
	}

	if (blend > 0.0 && texture_id.y != texture_id.x) {
		int id = texture_id.y;
		float id_weight_raw = texture_weight.y;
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

		float id_weight = exp2(sharpness * log2(weight + id_weight_raw + alb.a * clamp(world_normal_factor, 0.0, 1.0))) * weight;
		mat.albedo_height += alb * id_weight;
		mat.normal_rough += nrm * id_weight;
		mat.normal_map_depth += terrain3d_texture_normal_depth_array[id] * id_weight;
		mat.total_weight += id_weight;
	}
}


void vertex() {
	v_world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_base_uv = UV;
}


void fragment() {
	vec2 base_uv = v_base_uv * base_uv_scale + base_uv_offset;
	vec4 base_albedo = base_albedo_color;
	if (base_use_albedo_texture) {
		base_albedo *= texture(base_albedo_texture, base_uv);
	}

	ALBEDO = base_albedo.rgb;
	ROUGHNESS = base_roughness;
	SPECULAR = base_specular;
	METALLIC = base_metallic;

	if (base_use_normal_texture) {
		NORMAL_MAP = texture(base_normal_texture, base_uv).rgb;
		NORMAL_MAP_DEPTH = base_normal_scale;
	}

	if (!terrain3d_share_enabled || !terrain3d_share_available) {
		return;
	}

	ivec3 control_index = terrain3d_get_index_coord(v_world_position.xz);
	if (control_index.z < 0) {
		return;
	}

	uint control = floatBitsToUint(texelFetch(terrain3d_control_maps, control_index, 0).r);
	float blend = DECODE_BLEND(control);
	ivec2 texture_id = ivec2(DECODE_BASE(control), DECODE_OVER(control));
	vec2 texture_weight = vec2(1.0 - blend, blend);

	vec3 base_ddx = dFdx(v_world_position);
	vec3 base_ddy = dFdy(v_world_position);
	SharedTerrainMaterial shared;
	shared.albedo_height = vec4(0.0);
	shared.normal_rough = vec4(0.0);
	shared.normal_map_depth = 0.0;
	shared.total_weight = 0.0;

	accumulate_shared_material(base_ddx, base_ddy, 1.0, control_index, control, texture_weight, texture_id, normalize(v_world_normal), v_world_position.y, shared);
	if (shared.total_weight <= 0.0001) {
		return;
	}

	float weight_inv = 1.0 / shared.total_weight;
	shared.albedo_height *= weight_inv;
	shared.normal_rough *= weight_inv;

	float share_mask = build_share_mask(v_world_normal);
	float terrain_roughness = clamp(shared.normal_rough.a, 0.0, 1.0);
	float terrain_specular = 1.0 - terrain_roughness;

	ALBEDO = mix(ALBEDO, shared.albedo_height.rgb, share_mask);
	ROUGHNESS = mix(ROUGHNESS, terrain_roughness, share_mask);
	SPECULAR = mix(SPECULAR, terrain_specular, share_mask);
}
