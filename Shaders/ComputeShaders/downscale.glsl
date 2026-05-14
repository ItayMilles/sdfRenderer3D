#version 430 core

layout (local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba32f, binding = 1) uniform image2D imageTexture;

uniform sampler2D image;
uniform vec2 resolution;

void main() {

    const ivec2 texelCoord = ivec2(gl_GlobalInvocationID.xy);
    const vec2 tex_coord = vec2(texelCoord) / resolution;

    const vec2 texel_size = 1.0 / resolution;
    const float x = texel_size.x;
    const float y = texel_size.y;

    // Take 13 samples around current texel:
    // a - b - c
    // - j - k -
    // d - e - f
    // - l - m -
    // g - h - i
    // === ('e' is the current texel) ===
    const vec3 a = texture(image, vec2(tex_coord.x - 2*x, tex_coord.y + 2*y)).rgb;
    const vec3 b = texture(image, vec2(tex_coord.x,       tex_coord.y + 2*y)).rgb;
    const vec3 c = texture(image, vec2(tex_coord.x + 2*x, tex_coord.y + 2*y)).rgb;

    const vec3 d = texture(image, vec2(tex_coord.x - 2*x, tex_coord.y)).rgb;
    const vec3 e = texture(image, vec2(tex_coord.x,       tex_coord.y)).rgb;
    const vec3 f = texture(image, vec2(tex_coord.x + 2*x, tex_coord.y)).rgb;

    const vec3 g = texture(image, vec2(tex_coord.x - 2*x, tex_coord.y - 2*y)).rgb;
    const vec3 h = texture(image, vec2(tex_coord.x,       tex_coord.y - 2*y)).rgb;
    const vec3 i = texture(image, vec2(tex_coord.x + 2*x, tex_coord.y - 2*y)).rgb;

    const vec3 j = texture(image, vec2(tex_coord.x - x, tex_coord.y + y)).rgb;
    const vec3 k = texture(image, vec2(tex_coord.x + x, tex_coord.y + y)).rgb;
    const vec3 l = texture(image, vec2(tex_coord.x - x, tex_coord.y - y)).rgb;
    const vec3 m = texture(image, vec2(tex_coord.x + x, tex_coord.y - y)).rgb;

    // Apply weighted distribution:
    // 0.5 + 0.125 + 0.125 + 0.125 + 0.125 = 1
    // a,b,d,e * 0.125
    // b,c,e,f * 0.125
    // d,e,g,h * 0.125
    // e,f,h,i * 0.125
    // j,k,l,m * 0.5
    // This shows 5 square areas that are being sampled. But some of them overlap,
    // so to have an energy preserving downsample we need to make some adjustments.
    // The weights are the distributed, so that the sum of j,k,l,m (e.g.)
    // contribute 0.5 to the final color output. The code below is written
    // to effectively yield this sum. We get:
    // 0.125*5 + 0.03125*4 + 0.0625*4 = 1
    vec3 downsample = e*0.125;
    downsample += (a+c+g+i)*0.03125;
    downsample += (b+d+f+h)*0.0625;
    downsample += (j+k+l+m)*0.125;
    imageStore(imageTexture, texelCoord, vec4(1.0, 0.0, 0.0, 1.0));
}

//void main ()
//{
//    const ivec2 texelCoord = ivec2(gl_GlobalInvocationID.xy);   
//    const vec2 uv = vec2(texelCoord) / resolution;
//
//    vec3 bloom = vec3(0.0);
//    for (int i = 0; i < 8; i++)
//    {
//        bloom += textureLod(bloomTexture, uv, i).rgb;
//    }
//
//    const vec3 color = bloom + texture(image, uv).rgb;
//
//    // tone mapping
//    const float exposure = 1.0;
//    const vec3 ldr = vec3(1.0) - exp(-color * exposure);
//    const vec3 gamma = pow(ldr, vec3(1.0 / 5.2));
//
//    imageStore(imageTexture, texelCoord, vec4(gamma, 1.0));
//}
