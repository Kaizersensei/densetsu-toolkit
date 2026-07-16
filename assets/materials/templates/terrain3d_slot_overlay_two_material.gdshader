shader_type spatial;
render_mode blend_mix,depth_draw_opaque,cull_back,diffuse_burley,specular_schlick_ggx,skip_vertex_transform;

global uniform float densetsu_env_wetness_amount;
global uniform float densetsu_env_snow_amount;
global uniform vec4 densetsu_env_global_tint : source_color;

/* This is an example stripped down shader with maximum performance in mind.
 * Only Autoshader/Base/Over/Blend/Holes/Colormap are supported.
 * All terrain normal calculations take place in vetex().
 *
 * Control map indices are processed such that each ID only requires reading ONCE.
 * The following features: projection, detiling, and paintable rotation / scale
 * cannot work with this method, without the additional samples required for blending
 * between same ID textures with different values across indices.
 */

// Defined Constants
#define SKIP_PASS 0
#define VERTEX_PASS 1
#define FRAGMENT_PASS 2
#define COLOR_MAP vec4(1.0, 1.0, 1.0, 0.5)
#define DIV_255 0.003921568627450 // 1. / 255.

// Inline Functions
#define DECODE_BLEND(control) float(control >> 14u & 0xFFu) * DIV_255
#define DECODE_AUTO(control) bool(control & 0x1u)
#define DECODE_BASE(control) int(control >> 27u & 0x1Fu)
#define DECODE_OVER(control) int(control >> 22u & 0x1Fu)
#define DECODE_HOLE(control) bool(control >>2u & 0x1u)
#define DECODE_ANGLE(control) float(control >> 10u & 0xFu) * -0.392699081698724
#define DECODE_SCALE(control) (0.9 - float(((control >> 7u & 0x7u) + 3u) % 8u + 1u) * 0.1)

#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    #define fma(a, b, c) ((a) * (b) + (c))
    #define dFdxCoarse(a) dFdx(a)
    #define dFdyCoarse(a) dFdy(a)
#endif

// Private uniforms
uniform vec3 _camera_pos = vec3(0.f);
uniform float _mesh_size = 48.f;
uniform uint _background_mode = 1u; // NONE = 0, FLAT = 1, NOISE = 2
uniform uint _mouse_layer = 0x80000000u; // Layer 32
uniform float _vertex_spacing = 1.0;
uniform float _vertex_density = 1.0; // = 1./_vertex_spacing
uniform float _region_size = 1024.0;
uniform float _region_texel_size = 0.0009765625; // = 1./region_size
uniform int _region_map_size = 32;
uniform int _region_map[1024];
uniform vec2 _region_locations[1024];
uniform float _texture_normal_depth_array[32];
uniform float _texture_ao_strength_array[32];
uniform float _texture_roughness_mod_array[32];
uniform float _texture_uv_scale_array[32];
uniform vec2 _texture_detile_array[32];
uniform vec4 _texture_color_array[32];
uniform highp sampler2DArray _height_maps : repeat_disable;
uniform highp sampler2DArray _control_maps : repeat_disable;
uniform highp sampler2DArray _color_maps : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform highp sampler2DArray _texture_array_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform highp sampler2DArray _texture_array_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

// Public uniforms
uniform bool enable_texturing = true;
uniform float blend_sharpness : hint_range(0, 1) = 0.5;
uniform bool flat_terrain_normals = false;
// Autoshader
uniform float auto_slope : hint_range(0, 10) = 1.0;
uniform float auto_height_reduction : hint_range(0, 1) = 0.1;
uniform int auto_base_texture : hint_range(0, 31) = 0;
uniform int auto_overlay_texture : hint_range(0, 31) = 1;
// Macro Variation
uniform bool enable_macro_variation = true;
uniform vec3 macro_variation1 : source_color = vec3(1.);
uniform vec3 macro_variation2 : source_color = vec3(1.);
uniform float macro_variation_slope : hint_range(0., 1.)  = 0.333;
uniform highp sampler2D noise_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float noise1_scale : hint_range(0.001, 1.) = 0.04; // Used for macro variation 1. Scaled up 10x
uniform float noise1_angle : hint_range(0, 6.283) = 0.;
uniform vec2 noise1_offset = vec2(0.5);
uniform float noise2_scale : hint_range(0.001, 1.) = 0.076; // Used for macro variation 2. Scaled up 10x
// Slot overlay
uniform bool overlay_enabled = false;
uniform vec4 overlay_albedo_tint : source_color = vec4(1.0);
uniform float overlay_roughness_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float overlay_specular_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform float overlay_normal_depth_multiplier : hint_range(0.0, 4.0) = 1.0;
uniform int overlay_albedo_blend_mode : hint_enum("Mix", "Add", "Subtract", "Multiply", "Normalized Blend") = 0;
uniform bool overlay_normal_priority_blending = true;
uniform float overlay_normal_priority_strength : hint_range(0.0, 1.0, 0.01) = 0.75;
uniform float overlay_normal_priority_contrast : hint_range(0.1, 8.0, 0.01) = 2.0;
uniform float overlay_enabled_for_base[32];
uniform int overlay_slot_for_base[32];
uniform float overlay_slope_start_for_base[32];
uniform float overlay_slope_end_for_base[32];
uniform float overlay_slope_influence_for_base[32];
uniform float overlay_altitude_start_for_base[32];
uniform float overlay_altitude_end_for_base[32];
uniform float overlay_altitude_influence_for_base[32];
uniform float overlay_blend_bias_for_base[32];
uniform int overlay_flags_for_base[32];
// Environment response
uniform bool environment_response_enabled = false;
uniform bool environment_response_use_global_controls = true;
uniform float environment_local_wetness_amount : hint_range(0.0, 1.0) = 0.0;
uniform float environment_local_snow_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 environment_local_tint : source_color = vec4(1.0);
uniform float environment_wetness_albedo_darken : hint_range(0.0, 1.0) = 0.08;
uniform float environment_wetness_roughness_target : hint_range(0.0, 1.0) = 0.08;
uniform float environment_wetness_specular_target : hint_range(0.0, 1.0) = 0.85;
uniform vec4 environment_snow_albedo_color : source_color = vec4(1.0);
uniform float environment_snow_roughness_target : hint_range(0.0, 1.0) = 0.88;
uniform float environment_snow_specular_target : hint_range(0.0, 1.0) = 0.45;
uniform float environment_tint_strength : hint_range(0.0, 1.0) = 1.0;

// Varyings & Types
varying vec3 v_normal;
varying vec3 v_vertex;
varying mat3 TBN;

////////////////////////
// Vertex
////////////////////////

// Takes in world space XZ (UV) coordinates & search depth (only applicable for background mode none)
// Returns ivec3 with:
// XY: (0 to _region_size - 1) coordinates within a region
// Z: layer index used for texturearrays, -1 if not in a region
ivec3 get_index_coord(const vec2 uv, const int search) {
	vec2 r_uv = round(uv);
	vec2 o_uv = mod(r_uv,_region_size);
	ivec2 pos;
	int bounds, layer_index = -1;
	for (int i = -1; i < clamp(search, SKIP_PASS, FRAGMENT_PASS); i++) {
		if ((layer_index == -1 && _background_mode == 0u ) || i < 0) {
			r_uv -= i == -1 ? vec2(0.0) : vec2(float(o_uv.x <= o_uv.y), float(o_uv.y <= o_uv.x));
			pos = ivec2(floor((r_uv) * _region_texel_size)) + (_region_map_size / 2);
			bounds = int(uint(pos.x | pos.y) < uint(_region_map_size));
			layer_index = (_region_map[ pos.y * _region_map_size + pos.x ] * bounds - 1);
		}
	}
	return ivec3(ivec2(mod(r_uv,_region_size)), layer_index);
}

// Takes in descaled (world_space / region_size) world to region space XZ (UV2) coordinates, returns vec3 with:
// XY: (0. to 1.) coordinates within a region
// Z: layer index used for texturearrays, -1 if not in a region
vec3 get_index_uv(const vec2 uv2) {
	ivec2 pos = ivec2(floor(uv2)) + (_region_map_size / 2);
	int bounds = int(uint(pos.x | pos.y) < uint(_region_map_size));
	int layer_index = _region_map[ pos.y * _region_map_size + pos.x ] * bounds - 1;
	return vec3(uv2 - _region_locations[layer_index], float(layer_index));
}

void vertex() {
	// Get vertex of flat plane in world coordinates and set world UV
	v_vertex = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

	// Camera distance to vertex on flat plane
	float v_vertex_xz_dist = length(v_vertex.xz - _camera_pos.xz);

	// Geomorph vertex, set end and start for linear height interpolate
	float scale = MODEL_MATRIX[0][0];
	float vertex_lerp = smoothstep(0.55, 0.95, (v_vertex_xz_dist / scale - _mesh_size - 4.0) / (_mesh_size - 2.0));
	vec2 v_fract = fract(VERTEX.xz * 0.5) * 2.0;
	// For LOD0 morph from a regular grid to an alternating grid to align with LOD1+
	vec2 shift = (scale < _vertex_spacing + 1e-6) ? // LOD0 or not
		// Shift from regular to symetric
		mix(v_fract, vec2(v_fract.x, -v_fract.y),
			round(fract(round(mod(v_vertex.z * _vertex_density, 4.0)) *
			round(mod(v_vertex.x * _vertex_density, 4.0)) * 0.25))
			) :
		// Symetric shift
		v_fract * round((fract(v_vertex.xz * 0.25 / scale) - 0.5) * 4.0);
	vec2 start_pos = v_vertex.xz * _vertex_density;
	vec2 end_pos = (v_vertex.xz - shift * scale) * _vertex_density;
	v_vertex.xz -= shift * scale * vertex_lerp;

	// UV coordinates in world space. Values are 0 to _region_size within regions
	UV = v_vertex.xz * _vertex_density;

	// UV coordinates in region space + texel offset. Values are 0 to 1 within regions
	UV2 = fma(UV, vec2(_region_texel_size), vec2(0.5 * _region_texel_size));

	// Discard vertices for Holes. 1 lookup
	ivec3 v_region = get_index_coord(start_pos, VERTEX_PASS);
	uint control = floatBitsToUint(texelFetch(_control_maps, v_region, 0)).r;
	bool hole = DECODE_HOLE(control);

	// Show holes to all cameras except mouse camera (on exactly 1 layer)
	if ( !(CAMERA_VISIBLE_LAYERS == _mouse_layer) &&
			(hole || (_background_mode == 0u && v_region.z == -1))) {
		v_vertex.x = 0. / 0.;
	} else {
		// Set final vertex height & calculate vertex normals. 3 lookups
		ivec3 uv_a = get_index_coord(start_pos, VERTEX_PASS);
		ivec3 uv_b = get_index_coord(end_pos, VERTEX_PASS);
		float h = mix(texelFetch(_height_maps, uv_a, 0).r,texelFetch(_height_maps, uv_b, 0).r,vertex_lerp);
		v_vertex.y = h;

		// Vertex normals
		float u = mix(texelFetch(_height_maps, get_index_coord(start_pos + vec2(1,0), VERTEX_PASS), 0).r,
			texelFetch(_height_maps, get_index_coord(end_pos + vec2(1,0), VERTEX_PASS), 0).r, vertex_lerp);
		float v = mix(texelFetch(_height_maps, get_index_coord(start_pos + vec2(0,1), VERTEX_PASS), 0).r,
			texelFetch(_height_maps, get_index_coord(end_pos + vec2(0,1), VERTEX_PASS), 0).r, vertex_lerp);

		v_normal = normalize(vec3(h - u, _vertex_spacing, h - v));
	}

	// Convert model space to view space w/ skip_vertex_transform render mode
	VERTEX = (VIEW_MATRIX * vec4(v_vertex, 1.0)).xyz;

	// Apply terrain normals
	vec3 w_tangent = normalize(cross(v_normal, vec3(0.0, 0.0, 1.0)));
	vec3 w_binormal = normalize(cross(v_normal, w_tangent));
	TBN = mat3(w_tangent, w_binormal, v_normal);

	NORMAL = normalize((VIEW_MATRIX * vec4(v_normal, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(w_binormal, 0.0)).xyz);
	TANGENT = normalize((VIEW_MATRIX * vec4(w_tangent, 0.0)).xyz);
}

////////////////////////
// Fragment
////////////////////////

mat2 rotate_plane(float angle) {
	float c = cos(angle), s = sin(angle);
	return mat2(vec2(c, s), vec2(-s, c));
}

vec2 rotate_vec2(const vec2 v, const vec2 cs) {
	return vec2(cs.x * v.x + cs.y * v.y, cs.x * v.y - cs.y * v.x);
}

float random(in vec2 xy) {
	return fract(sin(dot(xy, vec2(12.9898, 78.233))) * 43758.5453);
}

vec2 build_control_sample_uv(
	vec2 world_uv,
	vec2 control_position,
	uint control_value,
	int texture_id,
	inout vec4 derivatives
) {
	float control_scale = DECODE_SCALE(control_value);
	float control_angle = DECODE_ANGLE(control_value);
	vec2 control_cs = vec2(cos(control_angle), sin(control_angle));
	vec2 rotated_world_uv = rotate_vec2(world_uv * control_scale, control_cs);
	vec2 rotated_control_pos = rotate_vec2(control_position * control_scale, control_cs);
	float texture_scale = _texture_uv_scale_array[texture_id];
	derivatives *= control_scale * texture_scale;
	vec2 uv_center = floor(rotated_control_pos * texture_scale + vec2(0.5));
	vec2 detile = _texture_detile_array[texture_id] * (random(uv_center) * 2.0 - 1.0) * 6.28318530718;
	vec2 detile_cs = vec2(cos(detile.x), sin(detile.x));
	vec2 sample_uv = rotate_vec2(rotated_world_uv * texture_scale - uv_center, detile_cs) + uv_center + detile.y - 0.5;
	vec2 total_cs = vec2(
		detile_cs.x * control_cs.x - detile_cs.y * control_cs.y,
		detile_cs.y * control_cs.x + detile_cs.x * control_cs.y
	);
	derivatives.xy = rotate_vec2(derivatives.xy, total_cs);
	derivatives.zw = rotate_vec2(derivatives.zw, total_cs);
	return sample_uv;
}

vec2 build_overlay_sample_uv(vec2 world_uv, int texture_id, inout vec4 derivatives) {
	float texture_scale = _texture_uv_scale_array[texture_id];
	derivatives *= texture_scale;
	vec2 control_center = floor(world_uv * texture_scale + vec2(0.5));
	vec2 detile = _texture_detile_array[texture_id] * (random(control_center) * 2.0 - 1.0) * 6.28318530718;
	vec2 detile_cs = vec2(cos(detile.x), sin(detile.x));
	vec2 sample_uv = rotate_vec2(world_uv * texture_scale - control_center, detile_cs) + control_center + detile.y - 0.5;
	derivatives.xy = rotate_vec2(derivatives.xy, detile_cs);
	derivatives.zw = rotate_vec2(derivatives.zw, detile_cs);
	return sample_uv;
}

float get_overlay_slope_factor_with_options(vec3 normal_value, float slope_start, float slope_end, bool invert_value, int face_filter) {
	vec3 normalized_normal = normalize(normal_value);
	if (face_filter == 1 && normalized_normal.y < 0.0) {
		return invert_value ? 1.0 : 0.0;
	}
	if (face_filter == 2 && normalized_normal.y > 0.0) {
		return invert_value ? 1.0 : 0.0;
	}
	float up_dot = clamp(abs(normalized_normal.y), 0.0, 1.0);
	float slope_radians = acos(up_dot);
	float slope_degrees = degrees(slope_radians);
	float factor = smoothstep(slope_start, slope_end, slope_degrees);
	return invert_value ? 1.0 - factor : factor;
}

float get_overlay_altitude_factor_with_options(float height_value, float altitude_start_value, float altitude_end_value, bool invert_value) {
	float factor = smoothstep(altitude_start_value, altitude_end_value, height_value);
	return invert_value ? 1.0 - factor : factor;
}

vec4 blend_overlay_albedo(vec4 base_albedo, vec4 overlay_albedo, float overlay_blend) {
	float t = clamp(overlay_blend, 0.0, 1.0);
	if (overlay_albedo_blend_mode == 1) {
		return vec4(clamp(base_albedo.rgb + overlay_albedo.rgb * t, vec3(0.0), vec3(1.0)), mix(base_albedo.a, max(base_albedo.a, overlay_albedo.a), t));
	}
	if (overlay_albedo_blend_mode == 2) {
		return vec4(clamp(base_albedo.rgb - overlay_albedo.rgb * t, vec3(0.0), vec3(1.0)), mix(base_albedo.a, min(base_albedo.a, 1.0 - overlay_albedo.a), t));
	}
	if (overlay_albedo_blend_mode == 3) {
		return vec4(mix(base_albedo.rgb, base_albedo.rgb * overlay_albedo.rgb, t), mix(base_albedo.a, base_albedo.a * overlay_albedo.a, t));
	}
	if (overlay_albedo_blend_mode == 4) {
		vec2 weights = vec2((1.0 - t) * max(base_albedo.a, 0.0001), t * max(overlay_albedo.a, 0.0001));
		float total_weight = max(weights.x + weights.y, 0.0001);
		vec3 rgb = (base_albedo.rgb * weights.x + overlay_albedo.rgb * weights.y) / total_weight;
		float alpha = clamp(weights.x + weights.y, 0.0, 1.0);
		return vec4(clamp(rgb, vec3(0.0), vec3(1.0)), alpha);
	}
	return mix(base_albedo, overlay_albedo, t);
}

float overlay_normal_priority_value(vec3 tangent_normal_value) {
	return clamp(normalize(tangent_normal_value).z * 0.5 + 0.5, 0.0, 1.0);
}

float apply_overlay_normal_priority_blend(float base_blend, float base_priority, float overlay_priority) {
	if (!overlay_normal_priority_blending) {
		return clamp(base_blend, 0.0, 1.0);
	}
	float center_mix = 1.0 - abs(clamp(base_blend, 0.0, 1.0) * 2.0 - 1.0);
	if (center_mix <= 0.0001) {
		return clamp(base_blend, 0.0, 1.0);
	}
	float weighted_base = pow(max(base_priority, 0.0001), overlay_normal_priority_contrast);
	float weighted_overlay = pow(max(overlay_priority, 0.0001), overlay_normal_priority_contrast);
	float total_weight = max(weighted_base + weighted_overlay, 0.0001);
	float target_blend = weighted_overlay / total_weight;
	return clamp(mix(base_blend, target_blend, center_mix * overlay_normal_priority_strength), 0.0, 1.0);
}

float build_environment_mask(float up_dot, float start_dot, float end_dot) {
	float min_dot = min(start_dot, end_dot);
	float max_dot = max(start_dot, end_dot);
	return smoothstep(min_dot, max_dot, clamp(up_dot, 0.0, 1.0));
}

void fragment() {
	// Recover UVs
	vec2 uv = UV;
	vec2 uv2 = UV2;

	// Lookup offsets, ID and blend weight
	vec3 region_uv = get_index_uv(uv2);
	const vec3 offsets = vec3(0, 1, 2);
	vec2 index_id = floor(uv);
	vec2 weight = fract(uv);
	vec2 invert = 1.0 - weight;
	vec4 weights = vec4(
		invert.x * weight.y, // 0
		weight.x * weight.y, // 1
		weight.x * invert.y, // 2
		invert.x * invert.y  // 3
	);

	ivec3 index[4];
	// control map lookups, used for some normal lookups as well
	index[0] = get_index_coord(index_id + offsets.xy, FRAGMENT_PASS);
	index[1] = get_index_coord(index_id + offsets.yy, FRAGMENT_PASS);
	index[2] = get_index_coord(index_id + offsets.yx, FRAGMENT_PASS);
	index[3] = get_index_coord(index_id + offsets.xx, FRAGMENT_PASS);

	vec3 base_ddx = dFdxCoarse(v_vertex);
	vec3 base_ddy = dFdyCoarse(v_vertex);
	vec4 base_dd = vec4(base_ddx.xz, base_ddy.xz);
	// Calculate the effective mipmap for regionspace
	float region_mip = log2(max(length(base_ddx.xz), length(base_ddy.xz)) * _vertex_density);

	// Color map
	vec4 color_map = region_uv.z > -1.0 ? textureLod(_color_maps, region_uv, region_mip) : COLOR_MAP;

	if (flat_terrain_normals) {
		NORMAL = normalize(cross(dFdyCoarse(VERTEX),dFdxCoarse(VERTEX)));
		TANGENT = normalize(cross(NORMAL, VIEW_MATRIX[2].xyz));
		BINORMAL = normalize(cross(NORMAL, TANGENT));
	}

	// defaults
	vec4 normal_rough = vec4(0., 1., 0., 0.7);
	vec4 albedo_height = vec4(1.);
	float normal_map_depth = 1.;
	float ao_strength = 0.;
	int dominant_slot_id = 0;
	float dominant_slot_weight = -1.0;

	if (enable_texturing) {
		// set to zero before accumulation
		albedo_height = vec4(0.);
		normal_rough = vec4(0.);
		normal_map_depth = 0.;
		ao_strength = 0.;
		float total_weight = 0.;
		float sharpness = fma(56., blend_sharpness, 8.);

		// Get index control data
		// 1 - 4 lookups
		uvec4 control = floatBitsToUint(vec4(
			texelFetch(_control_maps, index[0], 0).r,
			texelFetch(_control_maps, index[1], 0).r,
			texelFetch(_control_maps, index[2], 0).r,
			texelFetch(_control_maps, index[3], 0).r));

		{
			// Auto blend calculation
			float auto_blend = clamp(fma(auto_slope * 2.0, (v_normal.y - 1.0), 1.0)
				- auto_height_reduction * 0.01 * v_vertex.y, 0.0, 1.0);
			// Enable Autoshader if outside regions or painted in regions, otherwise manual painted
			uvec4 is_auto = (control & uvec4(0x1u)) | uvec4(uint(region_uv.z < 0.0));
			uint u_auto = 
				((uint(auto_base_texture) & 0x1Fu) << 27u) |
				((uint(auto_overlay_texture) & 0x1Fu) << 22u) |
				((uint(fma(auto_blend, 255.0 , 0.5)) & 0xFFu) << 14u);
			control = control * (1u - is_auto) + u_auto * is_auto;
		}


		// Texture weights
		// Vectorised Deocode of all texture IDs, then swizzle to per index mapping.
		ivec4 t_id[2] = {ivec4(control >> uvec4(27u) & uvec4(0x1Fu)),
			ivec4(control >> uvec4(22u) & uvec4(0x1Fu))};
		ivec2 texture_ids[4] = ivec2[4](
			ivec2(t_id[0].x, t_id[1].x),
			ivec2(t_id[0].y, t_id[1].y),
			ivec2(t_id[0].z, t_id[1].z),
			ivec2(t_id[0].w, t_id[1].w));

		// interpolated weights.
		vec4 weights_id_1 = vec4(control >> uvec4(14u) & uvec4(0xFFu)) * DIV_255 * weights;
		vec4 weights_id_0 = weights - weights_id_1;
		vec2 t_weights[4] = {vec2(0), vec2(0), vec2(0), vec2(0)};
		for (int i = 0; i < 4; i++) {
				vec2 w_0 = vec2(weights_id_0[i]);
				vec2 w_1 = vec2(weights_id_1[i]);
				ivec2 id_0 = texture_ids[i].xx;
				ivec2 id_1 = texture_ids[i].yy;
				t_weights[0] += fma(w_0, vec2(equal(texture_ids[0], id_0)), w_1 * vec2(equal(texture_ids[0], id_1)));
				t_weights[1] += fma(w_0, vec2(equal(texture_ids[1], id_0)), w_1 * vec2(equal(texture_ids[1], id_1)));
				t_weights[2] += fma(w_0, vec2(equal(texture_ids[2], id_0)), w_1 * vec2(equal(texture_ids[2], id_1)));
				t_weights[3] += fma(w_0, vec2(equal(texture_ids[3], id_0)), w_1 * vec2(equal(texture_ids[3], id_1)));
		}


		// Process control data to determine each texture ID present.
		// 2 to 16 lookups
		uint id_read = 0u; // 1 bit per possible ID
		// world normal adjustment requires acess to previous id during next iteration
		vec4 nrm = vec4(0.0, 1.0, 0.0, 1.0);
		// adjust uv scale to account for vertex spacing
		uv *= _vertex_spacing;
		for (int i = 0; i < 4; i++) {
			for (int t = 0; t < 2; t++) {
				int id = texture_ids[i][t];
				uint mask = 1u << uint(id);
				if ((id_read & mask) == 0u) {
					// Set this id bit
					id_read |= mask;
					float id_w = t_weights[i][t];
					vec2 control_position = vec2(index[i].xy) * _vertex_spacing;
					if (index[i].z >= 0) {
						control_position = (_region_locations[index[i].z] * _region_size + vec2(index[i].xy)) * _vertex_spacing;
					}
					vec4 i_dd = base_dd;
					vec2 id_uv = build_control_sample_uv(uv, control_position, control[i], id, i_dd);
					vec4 alb = textureGrad(_texture_array_albedo, vec3(id_uv, float(id)), i_dd.xy, i_dd.zw);
					float world_normal = clamp(fma(TBN[0], vec3(nrm.x), fma(TBN[1], vec3(nrm.z), v_normal * vec3(nrm.y))).y, 0., 1.);
					nrm = textureGrad(_texture_array_normal, vec3(id_uv, float(id)), i_dd.xy, i_dd.zw);
					alb.rgb *= _texture_color_array[id].rgb;
					nrm.a = clamp(nrm.a + _texture_roughness_mod_array[id], 0., 1.);
					// Unpack normal map for blending.
					nrm.xyz = fma(nrm.xzy, vec3(2.0), vec3(-1.0));
					// height weight modifier.
					float id_weight = exp2(sharpness * log2(id_w + alb.a * world_normal));
					if (id_weight > dominant_slot_weight) {
						dominant_slot_weight = id_weight;
						dominant_slot_id = id;
					}
					albedo_height += alb * id_weight;
					normal_rough += nrm * id_weight;
					normal_map_depth += _texture_normal_depth_array[id] * id_weight;
					ao_strength += _texture_ao_strength_array[id] * id_weight;
					total_weight += id_weight;
				}
			}
		}
		// normalize accumulated values back to 0.0 - 1.0 range.
		float weight_inv = 1.0 / total_weight;
		albedo_height *= weight_inv;
		normal_rough *= weight_inv;
		normal_map_depth *= weight_inv;
		ao_strength *= weight_inv;
	}

	// Macro variation. 2 lookups
	vec3 macrov = vec3(1.);
	if (enable_macro_variation) {
		float noise1 = texture(noise_texture, (uv * noise1_scale * .1 + noise1_offset) * rotate_plane(noise1_angle)).r;
		float noise2 = texture(noise_texture, uv * noise2_scale * .1).r;
		macrov = mix(macro_variation1, vec3(1.), noise1);
		macrov *= mix(macro_variation2, vec3(1.), noise2);
		macrov = mix(vec3(1.0), macrov, clamp(v_normal.y + macro_variation_slope, 0., 1.));
	}

	// Wetness/roughness modifier, converting 0 - 1 range to -1 to 1 range, clamped to Godot roughness values 
	float roughness = clamp(fma(color_map.a - 0.5, 2.0, normal_rough.a), 0., 1.);

	vec4 output_albedo = vec4(albedo_height.rgb * color_map.rgb * macrov, 1.0);
	float output_roughness = roughness;
	float output_specular = 1. - normal_rough.a;
	vec3 output_normal_internal = normalize(normal_rough.xyz);
	float output_normal_depth = normal_map_depth;

	if (overlay_enabled) {
		int base_slot_index = clamp(dominant_slot_id, 0, 31);
		float active_overlay_enable = overlay_enabled_for_base[base_slot_index];
		int active_overlay_slot = clamp(overlay_slot_for_base[base_slot_index], 0, 31);
		float active_slope_start = overlay_slope_start_for_base[base_slot_index];
		float active_slope_end = overlay_slope_end_for_base[base_slot_index];
		float active_slope_influence = overlay_slope_influence_for_base[base_slot_index];
		float active_altitude_start = overlay_altitude_start_for_base[base_slot_index];
		float active_altitude_end = overlay_altitude_end_for_base[base_slot_index];
		float active_altitude_influence = overlay_altitude_influence_for_base[base_slot_index];
		float active_blend_bias = overlay_blend_bias_for_base[base_slot_index];
		int overlay_flags = overlay_flags_for_base[base_slot_index];
		bool active_invert_slope = bool(overlay_flags & 1);
		bool active_invert_altitude = bool(overlay_flags & 2);
		int active_face_filter = 0;
		if ((overlay_flags & 8) != 0) {
			active_face_filter = 2;
		} else if ((overlay_flags & 4) != 0) {
			active_face_filter = 1;
		}

		float total_influence = max(active_slope_influence + active_altitude_influence, 0.0001);
		float slope_factor = get_overlay_slope_factor_with_options(v_normal, active_slope_start, active_slope_end, active_invert_slope, active_face_filter);
		float altitude_factor = get_overlay_altitude_factor_with_options(v_vertex.y, active_altitude_start, active_altitude_end, active_invert_altitude);
		float overlay_blend = (slope_factor * active_slope_influence + altitude_factor * active_altitude_influence) / total_influence;
		overlay_blend = clamp(overlay_blend + active_blend_bias, 0.0, 1.0) * clamp(active_overlay_enable, 0.0, 1.0);

		if (overlay_blend > 0.0001) {
			int id = active_overlay_slot;
			vec4 id_dd = base_dd;
			vec2 id_uv = build_overlay_sample_uv(uv, id, id_dd);
			vec4 overlay_albedo_height = textureGrad(_texture_array_albedo, vec3(id_uv, float(id)), id_dd.xy, id_dd.zw);
			vec4 overlay_normal_rough = textureGrad(_texture_array_normal, vec3(id_uv, float(id)), id_dd.xy, id_dd.zw);
			overlay_albedo_height.rgb *= _texture_color_array[id].rgb * overlay_albedo_tint.rgb;
			overlay_normal_rough.a = clamp(overlay_normal_rough.a + _texture_roughness_mod_array[id], 0.0, 1.0);
			overlay_normal_rough.xyz = fma(overlay_normal_rough.xzy, vec3(2.0), vec3(-1.0));
			float overlay_roughness = clamp(overlay_normal_rough.a * overlay_roughness_multiplier, 0.0, 1.0);
			float overlay_specular = clamp((1.0 - overlay_normal_rough.a) * overlay_specular_multiplier, 0.0, 1.0);
			vec3 overlay_normal_internal = normalize(overlay_normal_rough.xyz);
			float overlay_normal_depth = _texture_normal_depth_array[id] * overlay_normal_depth_multiplier;
			float base_priority = overlay_normal_priority_value(output_normal_internal);
			float overlay_priority = overlay_normal_priority_value(overlay_normal_internal);
			float resolved_overlay_blend = apply_overlay_normal_priority_blend(overlay_blend, base_priority, overlay_priority);

			output_albedo = blend_overlay_albedo(output_albedo, vec4(overlay_albedo_height.rgb * color_map.rgb * macrov, 1.0), resolved_overlay_blend);
			output_roughness = mix(output_roughness, overlay_roughness, resolved_overlay_blend);
			output_specular = mix(output_specular, overlay_specular, resolved_overlay_blend);
			output_normal_internal = normalize(mix(output_normal_internal, overlay_normal_internal, resolved_overlay_blend));
			output_normal_depth = mix(output_normal_depth, overlay_normal_depth, resolved_overlay_blend);
		}
	}

	if (environment_response_enabled) {
		float wetness_amount = clamp(environment_local_wetness_amount + (environment_response_use_global_controls ? densetsu_env_wetness_amount : 0.0), 0.0, 1.0);
		float snow_amount = clamp(environment_local_snow_amount + (environment_response_use_global_controls ? densetsu_env_snow_amount : 0.0), 0.0, 1.0);
		float up_dot = clamp(v_normal.y, 0.0, 1.0);
		if (wetness_amount > 0.0) {
			float wetness_mask = wetness_amount * build_environment_mask(up_dot, 0.0, 0.85);
			output_albedo.rgb = mix(output_albedo.rgb, output_albedo.rgb * (1.0 - environment_wetness_albedo_darken), wetness_mask);
			output_roughness = mix(output_roughness, environment_wetness_roughness_target, wetness_mask);
			output_specular = mix(output_specular, environment_wetness_specular_target, wetness_mask);
		}
		if (snow_amount > 0.0) {
			float snow_mask = snow_amount * build_environment_mask(up_dot, 0.2, 0.95);
			output_albedo.rgb = mix(output_albedo.rgb, environment_snow_albedo_color.rgb, snow_mask);
			output_roughness = mix(output_roughness, environment_snow_roughness_target, snow_mask);
			output_specular = mix(output_specular, environment_snow_specular_target, snow_mask);
		}
		vec4 final_tint = environment_local_tint * (environment_response_use_global_controls ? densetsu_env_global_tint : vec4(1.0));
		output_albedo.rgb *= mix(vec3(1.0), final_tint.rgb, final_tint.a * environment_tint_strength);
	}

	// Apply PBR
	ALBEDO = output_albedo.rgb;
	ROUGHNESS = output_roughness;
	SPECULAR = output_specular;
	// Repack final normal map value.
	NORMAL_MAP = fma(normalize(output_normal_internal.xzy), vec3(0.5), vec3(0.5));
	NORMAL_MAP_DEPTH = output_normal_depth;

	// Higher and/or facing up, less occluded.
	float ao = (1. - (albedo_height.a * log(2.1 - ao_strength))) * (1. - normal_rough.y);
	AO = clamp(1. - ao * ao_strength, albedo_height.a, 1.0);
	AO_LIGHT_AFFECT = (1.0 - albedo_height.a) * clamp(normal_rough.y, 0., 1.);

}
