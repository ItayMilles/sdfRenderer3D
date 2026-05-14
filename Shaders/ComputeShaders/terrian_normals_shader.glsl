#version 430 core

layout (local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(r32f, binding = 1) uniform image2D imageTexture;

const int octaves = 6;
const float lacunarity = 0.5;
const float gain = 2.0;

const vec2 period = vec2(20.0);
const float cell_amount = 2000.0;
vec2 _resultion = vec2(1.0);

float smooth_step(float x)
{
    return x * x * (3.0 - 2.0 * x );
}

float hash(vec2 p)
{
    return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec4 mod289(vec4 x)
{
  return x - floor(x * (1.0 / 289.0)) * 289.0;
}

vec4 permute(vec4 x)
{
  return mod289(((x*34.0)+1.0)*x);
}

vec4 taylorInvSqrt(vec4 r)
{
  return 1.79284291400159 - 0.85373472095314 * r;
}

vec2 fade(vec2 t) {
  return t*t*t*(t*(t*6.0-15.0)+10.0);
}

// Classic Perlin noise, periodic variant
float pnoise(vec2 P, vec2 rep)
{
  vec4 Pi = floor(P.xyxy) + vec4(0.0, 0.0, 1.0, 1.0);
  vec4 Pf = fract(P.xyxy) - vec4(0.0, 0.0, 1.0, 1.0);
  Pi = mod(Pi, rep.xyxy); // To create noise with explicit period
  Pi = mod289(Pi);        // To avoid truncation effects in permutation
  vec4 ix = Pi.xzxz;
  vec4 iy = Pi.yyww;
  vec4 fx = Pf.xzxz;
  vec4 fy = Pf.yyww;

  vec4 i = permute(permute(ix) + iy);

  vec4 gx = fract(i * (1.0 / 41.0)) * 2.0 - 1.0 ;
  vec4 gy = abs(gx) - 0.5 ;
  vec4 tx = floor(gx + 0.5);
  gx = gx - tx;

  vec2 g00 = vec2(gx.x,gy.x);
  vec2 g10 = vec2(gx.y,gy.y);
  vec2 g01 = vec2(gx.z,gy.z);
  vec2 g11 = vec2(gx.w,gy.w);

  vec4 norm = taylorInvSqrt(vec4(dot(g00, g00), dot(g01, g01), dot(g10, g10), dot(g11, g11)));
  g00 *= norm.x;
  g01 *= norm.y;
  g10 *= norm.z;
  g11 *= norm.w;

  float n00 = dot(g00, vec2(fx.x, fy.x));
  float n10 = dot(g10, vec2(fx.y, fy.y));
  float n01 = dot(g01, vec2(fx.z, fy.z));
  float n11 = dot(g11, vec2(fx.w, fy.w));

  vec2 fade_xy = fade(Pf.xy);
  vec2 n_x = mix(vec2(n00, n01), vec2(n10, n11), fade_xy.x);
  float n_xy = mix(n_x.x, n_x.y, fade_xy.y);
  return 2.3 * n_xy;
}

float perlin_noise(vec2 p)
{
    vec2 i = floor(p);
    //i = mod(i, period);
    vec2 f = fract(p);
    
    vec2 u = vec2(smooth_step(f.x), smooth_step(f.y));
    
    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));
    
    float result = mix(a, b, u.x) +
    (1.0 - u.x)*(c - a)*u.y + 
    (d - b)*u.x*u.y;

    return result;
}

float fbm(vec2 p)
{
    float amplitude = 1.5;
    float frequency = 0.5;

    float f = 0.0;
    for (int i = 0; i < octaves; i++)
    {
        float n = amplitude*pnoise(p*frequency*20.0, vec2(frequency*20.0))/3.0;
        f += n;
        amplitude *= lacunarity;
        frequency *= gain;
    }
    return f;
}

//vec3 GetNormal(vec2 p)
//{
//    float dx = (fbm(vec2(p.x + 0.001, p.y)) - fbm(p.xy)) / 0.001;
//    float dz = (fbm(vec2(p.x, p.y + 0.001)) - fbm(p.xy)) / 0.001;
//    return normalize(vec3(-dx, 1.0, -dz));
//}

vec3 GetNormal(vec2 coords, float fbm_value)
{
    //vec2 s = 1.0/vec2(gl_NumWorkGroups.xy*gl_WorkGroupSize.xy);
    float h1 = fbm(coords + vec2(1.0 ,0));
    float v1 = fbm(coords + vec2(0, 1.0));
    
    vec2 normal = fbm_value - vec2(h1, v1);
   	return normalize(vec3(normal.x, 1.0, normal.y) + 0.5);
}


void main ()
{
    ivec2 texelCoord = ivec2(gl_GlobalInvocationID.xy);
    vec2 uv = vec2(texelCoord)/vec2(gl_NumWorkGroups.xy*gl_WorkGroupSize.xy);
    //_resultion = vec2(gl_NumWorkGroups.xy*gl_WorkGroupSize.xy);
    float fbm_value = fbm(uv);
    //vec3 normalMap = GetNormal(texelCoord, fbm_value);
    imageStore(imageTexture, texelCoord, vec4(fbm_value, 0.0, 0.0, 0.0));
}
