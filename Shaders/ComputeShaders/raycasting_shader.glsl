#version 430

layout (local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba32f, binding = 4) uniform image2D imageTexture;

struct Voxel
{
    float dist;
    int shapeId;
};
struct Sphere
{
    float x;
    float y;
    float z;
    float r;
    float id;
};

struct dits
{
    float dist;
    float id;
    int type;
    Sphere s;
};

struct staticData
{
    Sphere s;
    float dist;
};

layout(std430, binding = 3) buffer Voxels {Voxel voxels[];};
layout(std430, binding = 5) buffer Spheres {Sphere spheres[];};

#define MAX_ITR 100
#define epsilon 0.01
#define MAX_DST 100

#define octaves 6
#define lacunarity 0.5
#define gain 2.0

#define fogColor vec3(0.501, 0.752, 0.878)*0.5

uniform vec3 _ro;
uniform mat4x4 cameraToWorldMatrix;
uniform float scale;
uniform float aspect_ratio;

uniform float time;

uniform vec3 voxelMapSize;
uniform vec2 terrianMapSize;
uniform sampler2D terrianTexture;
uniform uint numOfShapes;

uniform samplerCube skybox1;

uniform sampler2D floorTexture;
uniform sampler2D greenMarbleTexture;
uniform sampler2D blueMarbleTexture;
uniform sampler2D groundTexture;

const Sphere emptyS = Sphere(0.0, 0.0, 0.0, 0.0, 0.0);

vec3 triPlanar(sampler2D tex, vec3 p , vec3 normal, float d)
{
    normal = abs(normal);
    normal = pow(normal, vec3(5.0));
    normal /= normal.x + normal.y + normal.z;
    return (texture(tex, p.xy * 0.5 + 0.5, d) * normal.z + 
            texture(tex, p.xz * 0.5 + 0.5, d) * normal.y + 
            texture(tex, p.yz * 0.5 + 0.5, d) * normal.x).xyz;
}

vec4 getMaterial(float id, float d, vec3 p, vec3 n)
{
    vec4 color = vec4(0.5, 0.0, 0.5, 0.0);
    d *= 0.001;
    switch (int(id))
    {
        case 1:
            color = vec4(triPlanar(blueMarbleTexture, p, n, d), 1.0);
            break;
        case 2:
            color = 0.5*vec4(texture(floorTexture, p.xz, d).xyz, 1.0);
            break;
        case 3:
            color = vec4(triPlanar(greenMarbleTexture, p, n, d), 1.0);
            break;
        case 4:
            color = vec4(0.6, 0.1, 0.1, 1.0);
            break;
        case 5:
            color = vec4(n, 1.0);
            break;
        case 6:
            color = 0.5*vec4(texture(groundTexture, p.xz, d).xyz, 1.0);
            break;
    }
    return color;
}

float smin( float a, float b, float k )
{
    float h = max( k-abs(a-b), 0.0 )/k;
    return min( a, b ) - h*h*k*(1.0/4.0);
}

vec2 unionSdf(vec2 s1, vec2 s2)
{
    return s1.x < s2.x? s1: s2;
}

vec2 map(vec3 p)
{
	return vec2(length(p - vec3(45.0, 15.5, 45.0)) - 1.0, 1.0);
}

vec2 raycasting(vec3 ro, vec3 rd, float d0)
{
    const float mint = 0.001;
    const float maxt = 2.0;
    float dist;
    float lh = 0.0;
    float ly = 0.0;
    float dt = 0.02;

    for (dist = mint; dist < maxt; dist+=dt)
    {
        const float t = d0 + dist;
        const vec3 pos = ro + rd*t;
        const float h = texture(terrianTexture, pos.xz / terrianMapSize).w;
        vec2 m = map(pos);
        if (m.x < 0.01) {return vec2(t, m.y);}
        if (pos.y < h) {return vec2(t - dt + dt*(lh-ly)/(pos.y-ly-h+lh), 6.0);}
        dt = min(0.02*max(t, 1.0), m.x);
        lh = h;
        ly = pos.y;
    }
    return vec2(d0 + dist, 0.0);
}

dits raycastingWithSdf(vec3 ro, vec3 rd, float d0, uint id)
{
    const float mint = 0.001;
    const float maxt = 2.0;
    float dist;
    float lh = 0.0;
    float ly = 0.0;
    float dt = 0.02;
    Sphere s = spheres[id];

    for (dist = mint; dist < maxt; dist+=dt)
    {
        const float t = d0 + dist;
        const vec3 pos = ro + rd*t;
        const float h = texture(terrianTexture, pos.xz / terrianMapSize).w;
        vec2 m = map(pos);
        float d = length(pos - vec3(s.x, s.y, s.z)) - s.r;
        if (m.x < 0.01) {return dits(t, m.y, 1, emptyS);}
        if (d < 0.01)   {return dits(t, s.id, 2, s);}
        if (pos.y < h)  {return dits(t - dt + dt*(lh-ly)/(pos.y-ly-h+lh), 6.0, 0, emptyS);}
        dt = min(min(0.02*max(t, 1.0), m.x), d);
        lh = h;
        ly = pos.y;
    }
    return dits(d0 + dist, 0.0, -1, emptyS);
}

staticData raymarching(vec3 ro, vec3 rd, float d0, Voxel voxel)
{
    float dist = 0.0;
    const float max_dist = 2.0;
    for (int i = 0; i < MAX_ITR && dist < max_dist; i++)
    {
        const float sum_dist = dist + d0;
        const vec3 p = ro + rd*sum_dist;
        Sphere s = spheres[voxel.shapeId];
        const float d = length(p - vec3(s.x, s.y, s.z)) - s.r;
        if (d < epsilon) {return staticData(s, sum_dist);}
        dist += d;
    }
    return staticData(emptyS ,-(dist + d0));
}

dits raycastingVoxels(vec3 ro, vec3 rd)
{
    float d0 = 0.0;
    float texIndex;
    vec2 dynamic = vec2(100.0, 0.0);

    for (int i = 0; i < MAX_ITR && d0 < MAX_DST && dynamic.x > epsilon; i++)
    {
        vec3 pos = ro + rd*d0;
        if (pos.x < 0.0 || pos.x > voxelMapSize.x || pos.y < 0.0 || pos.y > voxelMapSize.y || pos.z < 0.0 || pos.z > voxelMapSize.z)
        {
            return dits(d0, -1.0, 0, emptyS);
        }
        const uint index = uint(floor(pos.x) + floor(pos.y) * voxelMapSize.x + floor(pos.z) * voxelMapSize.x * voxelMapSize.y);
        Voxel voxel = voxels[index];
        if (voxel.dist < 0.75)
        {
            if (voxel.shapeId != -1)
            {
                if (voxel.dist == -1.0)
                {
                    //return dits(0, 0, 0, emptyS);
                    const dits result = raycastingWithSdf(ro, rd, d0, voxel.shapeId);
                    if (result.type != -1) {return result;}
                    d0 = result.dist;
                }
                d0 -= 0.75;
                const staticData distSphere = raymarching(ro, rd, d0, voxel);
                if (distSphere.dist >= 0.0)
                {
                    return dits(distSphere.dist, distSphere.s.id, 2, distSphere.s);
                }
                d0 = -distSphere.dist;
            }
            else
            {
                d0 = pos.y < texture(terrianTexture, pos.xz / terrianMapSize).w? d0 - 1.5: d0;
                vec2 result = raycasting(ro, rd, d0);
                if (result.y != 0.0)
                {
                    return dits(result.x, result.y, 0, emptyS);
                }
                d0 = result.x;
            }
            continue;
        }
        dynamic = map(pos);
        vec2 texIndexD0 = unionSdf(vec2(voxel.dist, 6.0), dynamic);
        d0 += texIndexD0.x;
        texIndex = texIndexD0.y;
    }
    return dits(d0, texIndex, int(texIndex != 6.0), emptyS);
}

vec3 getRd(vec2 uv)
{
    float x = (uv.x - 1.0) * aspect_ratio * scale;
    float y = (1.0 - uv.y) * scale;
    vec4 dir = vec4(x, y, -1.0, 1.0)*cameraToWorldMatrix;
    return normalize(dir.xyz);
    
}

vec2 getUV(vec2 offset)
{
    return 2.0 * (vec2(gl_GlobalInvocationID.xy) + offset) / (gl_NumWorkGroups.xy*gl_WorkGroupSize.xy);
}

vec2 shadowRaycasting(vec3 ro, vec3 rd, float d0, float k)
{
    float result = 1.0;
    float t = d0 + 0.001;

    for (int i = 0; i < 32; i++)
    {
        const vec3 pos = ro + rd*t;
        const float h = pos.y - texture(terrianTexture, pos.xz / terrianMapSize).w;
        float m = map(pos).x;
        result = min(result, k*min(h, m)/t);
        if (result < 0.0001) {break;}
        t += min(clamp(h, 2.0+t*0.1, 100.0), m);
    }
    return vec2(clamp(result, 0.0, 1.0), t);
}

float calcShadow(vec3 ro, vec3 rd, float k)
{
    float d0 = 0.0;
    float result = 1.0;

    for (int i = 0; i < MAX_ITR && d0 < MAX_DST && result != 0.0; i++)
    {
        vec3 pos = ro + rd*d0;
        if (pos.x < 0.0 || pos.x > voxelMapSize.x || pos.y < 0.0 || pos.y > voxelMapSize.y || pos.z < 0.0 || pos.z > voxelMapSize.z)
        {
            break;
        }
        uint index = uint(floor(pos.x) + floor(pos.y) * voxelMapSize.x + floor(pos.z) * voxelMapSize.x * voxelMapSize.y);
        if (voxels[index].dist < 0.75)
        {
            d0 = pos.y < texture(terrianTexture, pos.xz / terrianMapSize).w? d0 - 1.5: d0;
            vec2 shadow = shadowRaycasting(ro, rd, d0, k);
            result = min(result, shadow.x);
            d0 = shadow.y;
            continue;
        }
        float m = map(pos).x;
        d0 += min(voxels[index].dist, m);
        result = min(result, k*abs(m)/d0);
    }
    return result;
}

float getAmbOcc (vec3 p, vec3 normal)
{
    float occ = 0.0;
    float weight = 0.0;
    for (int i = 0; i < 8; i++)
    {
        float len = 0.01 + 0.02 * float(i * i);
        float dst = map(p + normal * len).x;
        occ += (len - dst) * weight;
        weight *= 0.85;
    }
    return 1.0 - clamp(0.6 * occ, 0.0, 1.0);
}

vec3 calcLight(vec3 p, vec3 rd, vec3 mat, vec3 sunPos, vec3 normal, bool spec)
{
    // Lighting temrs
    float occ = getAmbOcc(p, normal);
    vec3 sunDir = normalize(sunPos - p);
    //float shadow = calcShadow(p + normal*0.18, sunDir, 32.0);
    float sun = clamp(dot(normal, sunDir), 0.0, 1.0);
    float sky = clamp(0.5 + 0.5*normal.y, 0.0, 1.0);
    float indirect = clamp(dot(normal, normalize(sunDir*vec3(-1.0,0.0,-1.0))), 0.0, 1.0);

    //Specular
    //float specular = spec? 1.3*pow(clamp(dot(reflect(-sunDir, normal), -rd), 0.0, 1.0), 10.0): 0.0;

    //Compute lighting
    vec3 lighting  = sun*vec3(1.64,1.27,0.99);//*pow(vec3(shadow), vec3(1.0, 1.2, 1.5));
        lighting += sky*vec3(0.16,0.20,0.28)*occ;
        lighting += indirect*vec3(0.40,0.28,0.20)*occ;
//        lighting += specular*1.5;
    
    return lighting * mat;
}

vec3 calcSky(vec3 rd, vec3 sunPos)
{
    float sun = 0.01 / (1.0 - dot(rd, normalize(sunPos)));
    //return mix(BackgroundColor, vec3(1.5), sun * 0.1);
    vec3 absRd = abs(normalize(rd));
    //int maxComponentIndex = int(step(absRd.yzx, absRd.xyz)) * 2 + int(step(absRd.zxy, absRd.xyz));
    vec3 sampleCoord = normalize(rd) / max(absRd.x, max(absRd.y, absRd.z));
    ivec2 texture_size = textureSize(skybox1, 0);
    //sampleCoord = (sampleCoord + 1.0)*float(texture_size.x) / 2.0;
    sampleCoord = -sampleCoord;
    return mix(texture(skybox1, sampleCoord).xyz, vec3(1.5), sun * 0.1);
}

vec3 calcNormal(vec3 p)
{
    vec2 e = vec2(epsilon, 0.0);
    float vp = map(p).x;
    vec3 n = vec3(vp - map(p - e.xyy).x,
                        vp - map(p - e.yxy).x,
                        vp - map(p - e.yyx).x);
    return normalize(n);
}

vec3 calcGridNormal(vec3 p, Sphere s)
{
    vec2 e = vec2(epsilon, 0.0);
    vec3 pos = vec3(s.x,s.y, s.z);
    float vp = length(p - pos) - s.r;
    vec3 n = vec3(vp - (length(p - e.xyy - pos) - s.r),
                        vp - (length(p - e.yxy - pos) - s.r),
                        vp - (length(p - e.yyx - pos) - s.r));
    return normalize(n);
}

vec3 getColor(float d, float id, int shapeType, Sphere s, vec3 p, vec3 rd)
{
    vec3 sun = vec3(183.11, 53.7839, 32.9747);//_ro;//vec3((1.0 + cos(0.25*time))*45.0, 60.0, (1.0 + sin(0.25*time))*45.0);
    vec3 color;
    if (d >= MAX_DST || id == -1.0)
    {
        color = calcSky(rd, sun);
    }
    else
    {
        //vec3 normal = id == 6.0? texture(terrianTexture, p.xz / terrianMapSize).xyz: calcNormal(p);
        vec3 normal = vec3(0.0);
        switch (shapeType)
        {
            case 0:
                normal = texture(terrianTexture, p.xz / terrianMapSize).xyz;
                break;
            case 1:
                normal = calcNormal(p);
                break;
            case 2:
                normal = calcGridNormal(p, s);
                break;
        }
        vec4 mat = getMaterial(id, d, p, normal);
        color = calcLight(p, rd, mat.xyz, sun, normal, mat.w == 1.0);
    }
    //color = dot(normalize(sun - p), rd) > 0.9? vec3(1.0, 0.0, 0.0): color;
    return vec3(mix(color, fogColor, 1.0 - exp(-0.008 * d * d))) * 0.7 + color;
}


vec3 render(vec2 uv)
{
    vec3 ro = _ro;
    vec3 rd = getRd(uv);
    dits result = raycastingVoxels(ro, rd);
    float d = result.dist;
    vec3 p = ro + rd*d;
    return getColor(d, result.id, result.type, result.s, p, rd);
}

vec3 renderAAx4()
{
    vec4 e = vec4(0.125, -0.125, 0.375, -0.375);
    //AA
    return (render(getUV(e.xz)) + render(getUV(e.yw)) + render(getUV(e.wx)) + render(getUV(e.zy))) / 4.0;
}

void main()
{
    //vec2 uv = getUV(vec2(0.0));
    ivec2 texelCoord = ivec2(gl_GlobalInvocationID.xy);

    vec3 color = renderAAx4();

    imageStore(imageTexture, texelCoord, vec4(color, 1.0));
}
