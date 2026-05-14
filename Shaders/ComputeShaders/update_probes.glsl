#version 430 core

layout (local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba32f, binding = 4) uniform image2D irradiance_image;
layout(rgba32f, binding = 5) uniform image2D visibility_image;

#define epsilon 0.0001
int k_read_table[6] = {5, 3, 1, -1, -3, -5};

uniform sampler2D raddiance_texture;

uniform int is_irradiance;

uniform sampler2D irradiance_texture;
uniform sampler2D visibility_texture;

uniform vec2 irradiance_resolution;
uniform vec2 visibility_resolution;

uniform int irradiance_side_length;
uniform int visibility_side_length;

uniform int probe_rays;
uniform mat4 random_rotation;

uniform float hysteresis;

const float pi2 = 6.283185;

int get_index_from_pixels(ivec2 pixels, int probe_border_side, int texture_width) 
{
    const int probes_per_side = texture_width / probe_border_side;
    return int(pixels.x / probe_border_side) + probes_per_side * int(pixels.y / probe_border_side);
}

vec3 sphericalFibonacci(uint index, int rays)
{
    const float a = float(index);
    const float b = 0.6180339;
    float phi = pi2 * fract(a * b);
    float cos_theta = 1.0 - (2.0 * index + 1.0)/rays;
    float sin_theta = sqrt(clamp(1.0 - cos_theta * cos_theta, 0.0, 1.0));
    
    return vec3(cos(phi) * sin_theta, sin(phi) * sin_theta, cos_theta);
}

vec2 normalizedOctCoord(ivec2 coords, int side_length) 
{

    int probe_border_side = side_length + 2;
    vec2 octahedral_texel_coordinates = ivec2((coords.x - 1) % probe_border_side, (coords.y - 1) % probe_border_side);

    octahedral_texel_coordinates += vec2(0.5);
    octahedral_texel_coordinates *= (2.0 / float(side_length));
    octahedral_texel_coordinates -= vec2(1.0);

    return octahedral_texel_coordinates;
}

float signNotZero(float k) 
{
    return mix(-1.0, 1.0, float(k >= 0));
}

vec2 signNotZero2(vec2 v) 
{
    return vec2(signNotZero(v.x), signNotZero(v.y));
}

vec3 octDecode(vec2 o)
{
    vec3 v = vec3(o.x, o.y, 1.0 - abs(o.x) - abs(o.y));
    if (v.z < 0.0) 
    {
        v.xy = (1.0 - abs(v.yx)) * signNotZero2(v.xy);
    }
    return normalize(v);
}

void main ()
{
    ivec2 texelCoord = ivec2(gl_GlobalInvocationID.xy);

    int probe_texture_width;
    int probe_texture_height;
    int probe_side_length;
    if (is_irradiance == 1)
    {
        probe_texture_width = int(irradiance_resolution.x);
        probe_texture_height = int(irradiance_resolution.y);
        probe_side_length = irradiance_side_length;
    }
    else
    {
        probe_texture_width = int(visibility_resolution.x);
        probe_texture_height = int(visibility_resolution.y);
        probe_side_length = visibility_side_length;
    }

    if (texelCoord.x >= probe_texture_width || texelCoord.y >= probe_texture_height) {return;}

    const uint probe_border_side = probe_side_length + 2;
    const uint probe_last_pixel = probe_side_length + 1;

    int probe_index = get_index_from_pixels(texelCoord, int(probe_border_side), probe_texture_width);
    bool border_pixel = ((gl_GlobalInvocationID.x % probe_border_side) == 0) || ((gl_GlobalInvocationID.x % probe_border_side ) == probe_last_pixel );
    border_pixel = border_pixel || ((gl_GlobalInvocationID.y % probe_border_side) == 0) || ((gl_GlobalInvocationID.y % probe_border_side ) == probe_last_pixel );

    if ( !border_pixel )
    {
        vec4 result = vec4(0);

        const float energy_conservation = 0.95;

        uint backfaces = 0;
        uint max_backfaces = uint(probe_rays * 0.1);

        for (int ray_index = 0; ray_index < probe_rays; ray_index++)
        {
            ivec2 sample_pos = ivec2(ray_index, probe_index);
            vec3 rd = normalize(sphericalFibonacci(ray_index, probe_rays));

            vec3 texel_direction = octDecode(normalizedOctCoord(texelCoord, probe_side_length));
            float weight = max(dot(texel_direction, rd), 0.0);

            vec4 raddiance_payload = texelFetch(raddiance_texture, sample_pos, 0);

            if (raddiance_payload.w < 0.0)
            {
                backfaces++;
                if (backfaces > max_backfaces) {return;}
                continue;
            }

            if (is_irradiance == 1)
            {
                if (weight >= epsilon)
                {
                    vec3 radiance = raddiance_payload.xyz;
                    radiance *= energy_conservation;
                    result += vec4(radiance * weight, weight);
                }
            }
            else
            {
                float probe_max_ray_distance = 1.0 * 1.5;
                weight = pow(weight, 2.5);
                if (weight >= epsilon)
                {
                    float d = raddiance_payload.w;
                    d = min(abs(d), probe_max_ray_distance);
                    vec3 value = vec3(d, d * d, 0);
                    result += vec4(value * weight, weight);
                }
            }
        }
        if (result.w > epsilon)
        {
            result.xyz / result.w;
            result.w = 1.0;
        }

        if (is_irradiance == 1)
        {
            result.xyz = pow(result.xyz, vec3(0.2));
            vec4 pre_value = imageLoad(irradiance_image, texelCoord);
            result = mix(result, pre_value, hysteresis);
            imageStore(irradiance_image, texelCoord, result);
        }
        else
        {
            vec2 pre_value = imageLoad(visibility_image, texelCoord).xy;
            result.xy = mix(result.xy, pre_value, hysteresis);
            imageStore(visibility_image, texelCoord, vec4(result.xy, 0.0, 1.0));
        }
        return;
    }

    groupMemoryBarrier();
    barrier();

    const uint probe_pixel_x = gl_GlobalInvocationID.x % probe_border_side;
    const uint probe_pixel_y = gl_GlobalInvocationID.y % probe_border_side;

    bool corner_pixel = (probe_pixel_x == 0 || probe_pixel_x == probe_last_pixel) &&
                        (probe_pixel_y == 0 || probe_pixel_y == probe_last_pixel);
    bool row_pixel = (probe_pixel_x > 0 && probe_pixel_x < probe_last_pixel);

    ivec2 source_pixel_coords = texelCoord.xy;

    if (corner_pixel)
    {
        source_pixel_coords.x += int(mix(-probe_side_length, probe_side_length, float(probe_pixel_x == 0)));
        source_pixel_coords.y += int(mix(-probe_side_length, probe_side_length, float(probe_pixel_y == 0)));
    }
    else
    {
        source_pixel_coords.x += int(mix(1.0, -1.0, float(probe_pixel_x > 0)));
        source_pixel_coords.y += k_read_table[probe_pixel_y - 1];
    }
    if (is_irradiance == 1)
    {
        const vec4 copied_data = texelFetch(irradiance_texture, source_pixel_coords, 0);
        imageStore(irradiance_image, texelCoord, copied_data);
    }
    else
    {
        const vec4 copied_data = texelFetch(visibility_texture, source_pixel_coords, 0);
        imageStore(visibility_image, texelCoord, copied_data);
    }

}
