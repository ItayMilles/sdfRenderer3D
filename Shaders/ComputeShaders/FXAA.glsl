#version 430 core

layout (local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba32f, binding = 3) uniform image2D imageTexture;

uniform sampler2D image;
uniform vec2 resolution;

uniform float reduceMul;
uniform float reduceMin;
uniform float spanMax;

void main ()
{
    const ivec2 texelCoord = ivec2(gl_GlobalInvocationID.xy);
    
    const vec2 offset = 1.0 / resolution;
    const vec2 uv = vec2(texelCoord) / resolution;

    const vec3 p0 = texture(image, uv + offset*vec2(-1.0, -1.0)).rgb;
    const vec3 p1 = texture(image, uv + offset*vec2(1.0, -1.0)).rgb;
    const vec3 p2 = texture(image, uv + offset*vec2(-1.0, 1.0)).rgb;
    const vec3 p3 = texture(image, uv + offset*vec2(1.0, 1.0)).rgb;
    const vec3 center = texture(image, uv).rgb;

    const vec3 luma = vec3(0.299, 0.587, 0.114);
    const float luma0 = dot(p0, luma);
    const float luma1 = dot(p1, luma);
    const float luma2 = dot(p2, luma);
    const float luma3 = dot(p3, luma);
    const float luma_center = dot(center, luma);

    const float luma_min = min(luma_center, min(luma0, min(luma1, min(luma2, luma3))));
    const float luma_max = max(luma_center, max(luma0, max(luma1, max(luma2, luma3))));

    vec2 dir = vec2(-luma0 - luma1 + luma2 + luma3, luma0 + luma2 - luma1 - luma3);

    const float dir_reduce = max((luma0 + luma1 + luma2 + luma3) * (0.25 * reduceMul), reduceMin);
    const float rcp_dir_min = 1.0 / (min(abs(dir.x), abs(dir.y)) + dir_reduce);

    dir = min(vec2(spanMax), max(vec2(-spanMax), dir * rcp_dir_min)) * offset;

    const vec3 color0 = 0.5 * (texture(image, uv + dir * -0.1666).rgb + texture(image, uv + dir * 0.1666).rgb);
    const vec3 color1 = color0 * 0.5 + 0.25 * (texture(image, uv + dir * -0.5).rgb + texture(image, uv + dir * 0.5).rgb);
    const float final_luma = dot(color1, luma);
    
    const vec3 color = final_luma < luma_min || final_luma > luma_max ? color0: color1;

    imageStore(imageTexture, texelCoord, vec4(color, 1.0));
}
