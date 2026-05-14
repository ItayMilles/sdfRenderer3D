#version 430 core

layout (local_size_x = 32, local_size_y = 1, local_size_z = 1) in;
layout(rgba32f, binding = 0) uniform image2D offset_image;

const float pi2 = 6.283185;

uniform vec3 probe_counts;
uniform int probe_rays;
uniform mat4 random_rotation;

uniform sampler2D radiance_texture;
uniform sampler2D offset_texture;

uniform vec3 probe_spacing;
uniform float max_probe_offset;

uniform int is_first_frame;

vec3 sphericalFibonacci(uint index, int rays)
{
    const float a = float(index);
    const float b = 0.6180339;
    float phi = pi2 * fract(a * b);
    float cos_theta = 1.0 - (2.0 * index + 1.0)/rays;
    float sin_theta = sqrt(clamp(1.0 - cos_theta * cos_theta, 0.0, 1.0));
    
    return vec3(cos(phi) * sin_theta, sin(phi) * sin_theta, cos_theta);
}

void main()
{

    int probe_index = int(gl_GlobalInvocationID.x);

    const int total_probes = int(probe_counts.x * probe_counts.y * probe_counts.z);
    if (probe_index >= total_probes) {return;}

    int closest_backface_index = -1;
    float closest_backface_distance = 100000000.0;

    int closest_frontface_index = -1;
    float closest_frontface_distance = 100000000.0;

    int farthest_frontface_index = -1;
    float farthest_frontface_distance = 0;

    int backfaces_count = 0;
    // For each ray cache front/backfaces index and distances.
    for (int ray_index = 0; ray_index < probe_rays; ray_index++) 
    {
        ivec2 ray_tex_coord = ivec2(ray_index, probe_index);
        float ray_distance = texelFetch(radiance_texture, ray_tex_coord, 0).w;
        if (ray_distance <= 0.0) 
        {
            backfaces_count++;
            if (-ray_distance < closest_backface_distance) 
            {
                closest_backface_distance = ray_distance;
                closest_backface_index = ray_index;
            }
        }
        else
        {
            if (ray_distance < closest_frontface_distance)
            {
                closest_frontface_distance = ray_distance;
                closest_frontface_index = ray_index;
            } 
            else if (ray_distance > farthest_frontface_distance)
            {
                farthest_frontface_distance = ray_distance;
                farthest_frontface_index = ray_index;
            }
        }
    }
    vec3 full_offset = vec3(10000.0);
    vec3 cell_offset_limit = max_probe_offset * probe_spacing;

    vec4 current_offset = vec4(0);
    if (is_first_frame == 0)
    {
        const int probe_counts_xy = int(probe_counts.x * probe_counts.y);
        ivec2 probe_offset_sampling_coordinates = ivec2(probe_index % probe_counts_xy, probe_index / probe_counts_xy);
        current_offset.xyz = texelFetch(offset_texture, probe_offset_sampling_coordinates, 0).xyz;
    }

    const bool inside_geometry = (float(backfaces_count) / probe_rays) > 0.25;
    if (inside_geometry && (closest_backface_index != -1)) 
    {
        const vec3 closest_backface_direction = closest_backface_distance * normalize( mat3(random_rotation) * sphericalFibonacci(closest_backface_index, probe_rays));
        
        // Find the maximum offset inside the cell.
        const vec3 positive_offset = (current_offset.xyz + cell_offset_limit) / closest_backface_direction;
        const vec3 negative_offset = (current_offset.xyz - cell_offset_limit) / closest_backface_direction;
        const vec3 maximum_offset = vec3(max(positive_offset.x, negative_offset.x), max(positive_offset.y, negative_offset.y), max(positive_offset.z, negative_offset.z));

        // Get the smallest of the offsets to scale the direction
        const float direction_scale_factor = min(min(maximum_offset.x, maximum_offset.y), maximum_offset.z) - 0.001;

        // Move the offset in the opposite direction of the backface one.
        full_offset = current_offset.xyz - closest_backface_direction * direction_scale_factor;
    }
    else if (closest_frontface_distance < 0.05) 
    {
        // In this case we have a very small hit distance.

        // Ensure that we never move through the farthest frontface
        // Move minimum distance to ensure not moving on a future iteration.
        const vec3 farthest_direction = min(0.2, farthest_frontface_distance) * normalize( mat3(random_rotation) * sphericalFibonacci(farthest_frontface_index, probe_rays));
        const vec3 closest_direction = normalize(mat3(random_rotation) * sphericalFibonacci(closest_frontface_index, probe_rays));
        // The farthest frontface may also be the closest if the probe can only 
        // see one surface. If this is the case, don't move the probe.
        if (dot(farthest_direction, closest_direction) < 0.5)
        {
            full_offset = current_offset.xyz + farthest_direction;
        }
    }
    // Move the probe only if the newly calculated offset is within the cell.
    if (all(lessThan(abs(full_offset), cell_offset_limit)))
    {
        current_offset.xyz = full_offset;
    }

    // Write probe offset
    const int probe_counts_xy = int(probe_counts.x * probe_counts.y);

    const int probe_texel_x = (probe_index % probe_counts_xy);
    const int probe_texel_y = probe_index / probe_counts_xy;

    imageStore(offset_image, ivec2(probe_texel_x, probe_texel_y), current_offset);
}