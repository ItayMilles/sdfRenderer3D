#version 430 core

layout (local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba32f, binding = 0) uniform image2D indirect_output_image;

uniform sampler2D albedo_depth_texture;
uniform sampler2D normal_texture;
uniform sampler2D point_texture;

uniform sampler2D irradiance_texture;
uniform sampler2D visibility_texture;

uniform int visibility_texture_width;
uniform int visibility_texture_height;
uniform int irradiance_texture_width;
uniform int irradiance_texture_height;

uniform int visibility_side_length;
uniform int irradiance_side_length;

uniform sampler2D probe_offset_texture;

uniform vec3 camera_pos;

uniform float shadow_bias;
uniform ivec3 probe_counts;
uniform vec3 probe_spacing;
uniform vec3 probe_grid_position;
uniform vec3 reciprocal_probe_spacing;

ivec2 pixel_offsets[] = ivec2[]( ivec2(0,0), ivec2(0,1), ivec2(1,0), ivec2(1,1));


int probe_indices_to_index(ivec3 probe_coords)
{
    return int(probe_coords.x + probe_coords.y * probe_counts.x + probe_coords.z * probe_counts.x * probe_counts.y);
}

vec3 grid_indices_to_world_no_offsets(ivec3 grid_indices) 
{
    return grid_indices * probe_spacing + probe_grid_position;
}

vec3 grid_indices_to_world(ivec3 grid_indices, int probe_index)
{
    const int probe_counts_xy = probe_counts.x * probe_counts.y;
    ivec2 probe_offset_sampling_coordinates = ivec2(probe_index % probe_counts_xy, probe_index / probe_counts_xy);
    //vec3 probe_offset = texelFetch(probe_offset_texture, probe_offset_sampling_coordinates, 0).xyz;

    return grid_indices_to_world_no_offsets( grid_indices );// + probe_offset;
}

ivec3 world_to_grid_indices(vec3 p) 
{
    return clamp(ivec3((p - probe_grid_position) * reciprocal_probe_spacing), ivec3(0), probe_counts - ivec3(1));
}

float sign_not_zero(in float k)
{
    return mix(-1.0, 1.0, float(k >= 0.0));
}

vec2 sign_not_zero2(in vec2 v) 
{
    return vec2(sign_not_zero(v.x), sign_not_zero(v.y));
}

// Assumes that v is a unit vector. The result is an octahedral vector on the [-1, +1] square.
vec2 oct_encode(in vec3 v) 
{
    float l1norm = abs(v.x) + abs(v.y) + abs(v.z);
    vec2 result = v.xy * (1.0 / l1norm);
    // use mix?
    if (v.z < 0.0) 
    {
        result = (1.0 - abs(result.yx)) * sign_not_zero2(result.xy);
    }
    return result;
}


vec2 get_probe_uv(vec3 direction, int probe_index, int full_texture_width, int full_texture_height, int probe_side_length) 
{
    const vec2 octahedral_coordinates = oct_encode(normalize(direction));
    const float probe_with_border_side = float(probe_side_length) + 2.0;
    const int probes_per_row = (full_texture_width) / int(probe_with_border_side);
    ivec2 probe_indices = ivec2((probe_index % probes_per_row), 
                               (probe_index / probes_per_row));
    
    vec2 atlas_texels = vec2( probe_indices.x * probe_with_border_side, probe_indices.y * probe_with_border_side );
    atlas_texels += vec2(1.0);
    atlas_texels += vec2(probe_side_length * 0.5);
    atlas_texels += octahedral_coordinates * (probe_side_length * 0.5);
    const vec2 uv = atlas_texels / vec2(float(full_texture_width), float(full_texture_height));
    return uv;
}

vec3 sample_irradiance(vec3 p, vec3 n, vec3 ro)
{
    const vec3 rd = normalize(ro - p);
    // Bias vector to offset probe sampling based on normal and ray direction.
    const float minimum_distance_between_probes = 1.0;
    vec3 bias_vector = (n * 0.2 + rd * 0.8) * (0.75 * minimum_distance_between_probes) * shadow_bias;

    vec3 biased_p = p + bias_vector;

    // Sample at p + probe offset, reduces shadow leaking.
    ivec3 base_grid_indices = world_to_grid_indices(biased_p);
    vec3 base_probe_world_position = grid_indices_to_world_no_offsets(base_grid_indices);

    vec3 alpha = clamp((biased_p - base_probe_world_position) , vec3(0.0), vec3(1.0));

    vec3  sum_irradiance = vec3(0.0);
    float sum_weight = 0.0;
    for (int i = 0; i < 8; i++)
    {
        ivec3 offset = ivec3(i, i >> 1, i >> 2) & ivec3(1);
        ivec3 probe_grid_coord = clamp(base_grid_indices + offset, ivec3(0), probe_counts - ivec3(1));
        int probe_index = probe_indices_to_index(probe_grid_coord);

        vec3 probe_pos = grid_indices_to_world(probe_grid_coord, probe_index);

        vec3 trilinear = mix(1.0 - alpha, alpha, offset);
        float weight = 1.0;

        vec3 direction_to_probe = normalize(probe_pos - p);
        const float dir_dot_n = (dot(direction_to_probe, n) + 1.0) * 0.5;
        weight *= (dir_dot_n * dir_dot_n) + 0.2;

        // why not just normalize???
        vec3 probe_to_biased_point_direction = biased_p - probe_pos;
        float distance_to_biased_point = length(probe_to_biased_point_direction);
        probe_to_biased_point_direction *= 1.0 / distance_to_biased_point;

        vec2 uv_vis = get_probe_uv(probe_to_biased_point_direction, probe_index, 
        visibility_texture_width, visibility_texture_height, visibility_side_length);
        vec2 visibility = textureLod(visibility_texture, uv_vis, 0).xy;
        float mean_distance_to_occluder = visibility.x;

        float chebyshev_weight = 1.0;
        if (distance_to_biased_point > mean_distance_to_occluder)
        {
                float variance = abs((visibility.x * visibility.x) - visibility.y);
                const float distance_diff = distance_to_biased_point - mean_distance_to_occluder;
                chebyshev_weight = variance / (variance + (distance_diff * distance_diff));
                chebyshev_weight = max((chebyshev_weight * chebyshev_weight * chebyshev_weight), 0.0);
        }

        chebyshev_weight = max(0.05f, chebyshev_weight);
        weight *= chebyshev_weight;

        weight = max(0.000001, weight);

        // A small amount of light is visible due to logarithmic perception, so
        // crush tiny weights but keep the curve continuous
        const float crushThreshold = 0.2;
        if (weight < crushThreshold) 
        {
            weight *= (weight * weight) * (1.0 / (crushThreshold * crushThreshold));
        }

        vec2 uv_ira = get_probe_uv(n, probe_index, irradiance_texture_width, irradiance_texture_height, irradiance_side_length );
        vec3 probe_irradiance = textureLod(irradiance_texture, uv_ira, 0).rgb;

        probe_irradiance = pow(probe_irradiance, vec3(2.5));

        weight *= trilinear.x * trilinear.y * trilinear.z + 0.001;
        sum_irradiance += weight * probe_irradiance;
        sum_weight += weight;
    }

    vec3 net_irradiance = sum_irradiance / sum_weight;
    net_irradiance = net_irradiance * net_irradiance;
    vec3 irradiance = net_irradiance * 1.492256;
    return irradiance;
}

void main ()
{
    ivec2 texelCoord = ivec2(gl_GlobalInvocationID.xy);
    int resolution_divider = 2;


    float raw_depth = 1.0;
    float min_depth = 1000000.0;
    vec3 min_normal = vec3(0.0);
    vec3 min_point = vec3(0.0);

    for (int i = 0; i < 4; i++)
    {
        const ivec2 coords = texelCoord * 2 + pixel_offsets[i];
        const float depth = texelFetch(albedo_depth_texture, coords, 0).w;
        if (depth < min_depth)
        {
            min_depth = depth;
            min_normal = texelFetch(normal_texture, coords, 0).xyz;
            min_point = texelFetch(point_texture, coords, 0).xyz;
        }
    }

    raw_depth = min_depth;

    if (raw_depth == 1.0)
    {
        imageStore(indirect_output_image, texelCoord, vec4(0.0, 0.0, 0.0, 1.0));
        return;
    }

    vec3 irradiance = sample_irradiance(min_point, min_normal, camera_pos);
    imageStore(indirect_output_image, texelCoord, vec4(texelFetch(albedo_depth_texture, texelCoord, 0).rgb*irradiance,1.0));

    
}
