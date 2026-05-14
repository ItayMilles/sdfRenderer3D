#version 430 core
layout (local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba32f, binding = 2) uniform image2D image_result;
layout(rgba32f, binding = 4) uniform image2D bloom_result;

struct AABB
{
	float lowerBound_x;
	float lowerBound_y;
	float lowerBound_z;

	float upperBound_x;
	float upperBound_y;
	float upperBound_z;
};

struct Node
{
	AABB box;
	int objectIndex;
	int child1;
	int child2;
	int isLeaf;
};
Node EmptyNode = Node(AABB(0.0, 0.0, 0.0, 0.0, 0.0, 0.0), -1, -1, -1, 0);

struct Material
{
	float r;
	float g;
	float b;

	float roughness;

	float F0_r;
	float F0_g;
	float F0_b;

    float refractivity;
    float density;
    float IOR;

	float reflectivity;
    
    int isEmissive;
};

struct Light
{
    float pos_x;
	float pos_y;
	float pos_z;

	float r;
	float g;
	float b;

	float radius;
};

struct DirectionalLight
{
	float direction_x;
	float direction_y;
	float direction_z;

	float r;
	float g;
	float b;

    float intensity;
};

struct LightNode
{
	AABB box;
	int light_index;
	int child1;
	int child2;
	int isLeaf;
};


struct Primitive
{
    int op_type;
    float k;
    int type;
    int index;
};

struct Sphere
{
    float pos_x;
    float pos_y;
    float pos_z;

    float r;

    int mat;
};

struct Box
{
    float pos_x;
    float pos_y;
    float pos_z;

    float dim_x;
    float dim_y;
    float dim_z;

    float r;

    int mat;
};

struct Fractal
{
	float scale;
	float angle_x;
	float angle_z;
	float offset_x;
	float offset_y;
	float offset_z;

	int itr;

	float size_x;
	float size_y;
	float size_z;
	float pos_x;
	float pos_y;
	float pos_z;

    int mat;
};

struct GemFractal
{
    float pos_x;
    float pos_y;
    float pos_z;

    float size_x;
    float size_y;
    float size_z;

    float r;
    int itr;

    int mat;
};

struct Terrain
{
	float width;
	float height;
	float ampl;
	float lower_detail_density;
	float lower_detail_contribution;
    float center_x;
	float center_y;
	float center_z;

	int mat;
};

//struct MapValue
//{
//    float dist;
//    int mat;
//};

struct MapValue
{
    float dist;
    int mat;
    Primitive prim;
};

struct RenderPayLoad
{
    float dist;
    vec3 albedo;
    vec3 normal;
    vec3 p;
};

struct sdTerrianValue
{
    float dist;
    bool hit;
};

struct RefractValue
{
    vec3 pos;
    vec3 rd;
    float dist;
    int nested_mat;
    Primitive prim;
};

struct LightRayValue
{
    float shadow;
    vec3 color;
    float dist;
};

layout(std430, binding = 3) buffer Nodes {Node tree[];};
layout(std430, binding = 4) buffer Primitives {Primitive primitives[];};
layout(std430, binding = 5) buffer Spheres {Sphere spheres[];};
layout(std430, binding = 6) buffer Boxes {Box boxes[];};
layout(std430, binding = 7) buffer Fractals {Fractal fractals[];};
layout(std430, binding = 8) buffer Terrains {Terrain terrains[];};
layout(std430, binding = 9) buffer Stack {int stack[];};
layout(std430, binding = 10) buffer NearObjects {int nearObjects[];};
layout(std430, binding = 11) buffer Materials {Material materials[];};
layout(std430, binding = 12) buffer LightsNodes {LightNode lightsTree[];};
layout(std430, binding = 13) buffer LightsInRange {int lightsInRange[];};
layout(std430, binding = 14) buffer Lights {Light lights[];};
layout(std430, binding = 15) buffer DirectionalLights {DirectionalLight dirLights[];};
layout(std430, binding = 16) buffer GemFractals {GemFractal gem_fractals[];};



uniform ivec2 resultion;
uniform float time;

uniform vec3 _ro;
uniform mat4x4 cameraToWorldMatrix;
uniform float scale;
uniform float aspect_ratio;

uniform int rootIndex;
uniform int maxNumOfObjectsNearRay;

uniform int numOfNodes;

uniform int maxNumOfLightsInRange;
uniform int lightRootIndex;

uniform int numOfDirLights;

uniform sampler2D terrianTexture;
uniform vec2 terrianTextureResolution;

uniform float aoParameter;

#define MAX_ITR 500
#define epsilon 0.015
#define MAX_DST 150
#define FogColor vec3(0.501, 0.752, 0.878)*0.5

uint numOfObjectsNear = 0;
uint numOfLightsNear = 0;
bool isEmissive = false;
bool isSmMat = false;
bool isObjectTerrian = false;
float mat_1 = -1;
float mat_2 = -1;
float smfactor = -1;

const float pi = 3.141592653;

uniform sampler2D floorTexture;
uniform sampler2D greenMarbleTexture;
uniform sampler2D blueMarbleTexture;
uniform sampler2D groundTexture;
uniform samplerCube skybox1;

vec3 triPlanar(sampler2D tex, vec3 p , vec3 normal, float d)
{
    normal = abs(normal);
    normal = pow(normal, vec3(5.0));
    normal /= normal.x + normal.y + normal.z;
    return (textureLod(tex, p.xy * 0.5 + 0.5, log2(d)) * normal.z + 
            textureLod(tex, p.xz * 0.5 + 0.5, log2(d)) * normal.y + 
            textureLod(tex, p.yz * 0.5 + 0.5, log2(d)) * normal.x).xyz;
}

float LodLevel(float d)
{
    const float max_mipmap_level = 36.0;
    return clamp((d*max_mipmap_level)/MAX_DST, 0.0, max_mipmap_level);
}

vec4 getMaterial1(int mat, float d, vec3 p, vec3 n)
{
    vec4 color = vec4(0.5, 0.0, 0.5, 0.0);
    //d *= 0.001;
    switch (mat)
    {
        case 1:
            color = vec4(triPlanar(blueMarbleTexture, p, n, d), 1.0);
            break;
        case 2:
            color = 0.5*vec4(textureLod(floorTexture, p.xz, log2(d)).rgb, 0.0);
            break;
        case 3:
            color = vec4(triPlanar(greenMarbleTexture, p, n, d), 1.0);
            break;
        case 4:
            color = vec4(0.8, 0.1, 0.1, 1.0); break;
        case 5:
            color = vec4(textureLod(groundTexture, p.xz, log2(d)).rgb, 1.0); break;
        case 6:
            color = vec4(0.1, 0.1, 0.4, 1.0); break;
        case 7:
            color = vec4(0.1, 0.8, 0.1, 1.0); break;
        case 8:
            color = vec4(0.1, 0.5, 0.5, 1.0); break;
        case 9:
            color = vec4(1.0, 1.0, 1.0, 1.0); break;
    }
    return color;
}

vec2 unionSdf(vec2 a, vec2 b)
{
    return a.x < b.x? a: b;
}

vec2 smin( float a, float b, float k )
{
    float h = max(k-abs(a-b),0.0) / k;
    const float m = h*h*0.5;
    const float s = m*k*0.5;
    return (a<b) ? vec2(a-s,m) : vec2(b-s,1.0-m);
}

float smax( float a, float b, float k )
{
    float h = max(k-abs(a-b),0.0);
    return max(a, b) + h*h*0.25/k;
}

float hash2(vec2 p)
{
    return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float hash3(vec3 p)
{
    return fract(sin(dot(p, ivec3(127.1, 311.7, 415.3))) * 43758.5453);
}

//float sdBox(vec3 p, Box b)
//{
//    p = abs(p - vec3(b.pos_x, b.pos_y, b.pos_z)) - vec3(b.dim_x, b.dim_y, b.dim_z);
//    return max(p.x, max(p.y, p.z)) - b.r;
//}

float sdBox(vec3 p, Box b)
{
    vec3 q = abs(p - vec3(b.pos_x, b.pos_y, b.pos_z)) - vec3(b.dim_x, b.dim_y, b.dim_z);
    return length(max(q,0.0)) + min(max(q.x,max(q.y,q.z)),0.0) - b.r;
}

float sdBoxFractal(vec4 p, Box b)
{
    const vec3 a = abs(p.xyz - vec3(b.pos_x, b.pos_y, b.pos_z)) - vec3(b.dim_x, b.dim_y, b.dim_z);
	return (min(max(max(a.x, a.y), a.z), 0.0) + length(max(a, 0.0))) / p.w - b.r;
}

float sdSphere(vec3 p, Sphere s)
{
    return length(p - vec3(s.pos_x, s.pos_y, s.pos_z)) - s.r;
}

vec4 mengerFold(vec4 z) {
	float a = min(z.x - z.y, 0.0);
	z.x -= a;
	z.y += a;
	a = min(z.x - z.z, 0.0);
	z.x -= a;
	z.z += a;
	a = min(z.y - z.z, 0.0);
	z.y -= a;
	z.z += a;
    return z;
}

vec4 rotZ(vec4 z, float s, float c) {
	z.xy = vec2(c*z.x + s*z.y, c*z.y - s*z.x);
    return z;
}

vec4 rotX(vec4 z, float s, float c) {
	z.yz = vec2(c*z.y + s*z.z, c*z.z - s*z.y);
    return z;
}

float sdFractal(vec4 p, Fractal f)
{
    //return sdBox(p, Box(0.0, 0.0, 0.0, 6.0, 6.0, 6.0, 0.0, 0));
    const float s1 = sin(f.angle_x);
    const float c1 = cos(f.angle_x);

    const float s2 = sin(f.angle_z);
    const float c2 = cos(f.angle_z);
    
    const vec3 shift = vec3(f.offset_x, f.offset_y, f.offset_z);

    p.xyz -= vec3(f.pos_x, f.pos_y, f.pos_z);
    p *= vec4(f.size_x, f.size_y, f.size_z, max(f.size_x, max(f.size_y, f.size_z)));

    //const int itr = int(clamp(float(f.itr)/de ,8*(f.itr/10), f.itr));
    for (int i = 0; i < f.itr; i++) 
    {
        p.xyz = abs(p.xyz);
        p = rotZ(p, s2, c2);
        p = mengerFold(p);
        p = rotX(p, s1, c1);
        p = p * f.scale;
        p.xyz = p.xyz + shift;
    }
    
    //return length(p) - 6.0;
    return sdBoxFractal(p, Box(f.pos_x, f.pos_y, f.pos_z, 6.0, 6.0, 6.0, 0.5, 0));
}

float sdGemFractal(vec4 p, GemFractal g)
{
    p.xyz -= vec3(g.pos_x, g.pos_y, g.pos_z);
    vec3 scale = vec3(g.size_x, g.size_y, g.size_z);
    p.xyz *= scale;
    bool isCloseToP = length(p) < 10.0;

    const vec3 n = vec3(-0.5, -0.8090169, 0.3090169);

    p.xyz = abs(p.xyz);
    p.xyz -= 2.0*min(0.0, dot(p.xyz, n))*n;

    p.xy = abs(p.xy);
    p.xyz -= 2.0*min(0.0, dot(p.xyz, n))*n;

    p.xy = abs(p.xy);
    p.xyz -= 2.0*min(0.0, dot(p.xyz, n))*n;
    
    const float ret = p.z - 1.0 - g.r;
    return ret;
}

float sdTerrain(vec4 p, Terrain t, float d0)
{
    const vec2 terrain_resolution = vec2(t.width, t.height);

    p.xz += terrain_resolution * 0.5 - vec2(t.center_x, t.center_z);
    p.y -= t.center_y;

    vec2 f = fract(p.xz);
    const float h = t.ampl*textureLod(terrianTexture, p.xz / terrain_resolution, log2(d0)).x;
    float sd = sdBox(vec3(f.x, p.y, f.y), Box(0.0, h, 0.0, 2.0, 2.0, 2.0, 0.0, 0));
    if (sd < t.lower_detail_contribution + 0.1)
    { sd -= t.lower_detail_contribution*(p.y - h)*textureLod(terrianTexture, t.lower_detail_density*p.xz / terrain_resolution, log2(d0)).x;}
    //const float inverse_ampl = 1.0/t.ampl;
    //return mix(sd, sd*0.5, float(sd > 25.0 * inverse_ampl));
    return sd * (-0.012*t.ampl + 0.86);
}

float sdTerrianNoDetail(vec4 p, Terrain t)
{
    const vec2 terrain_resolution = vec2(t.width, t.height);

    p.xz += terrain_resolution * 0.5 - vec2(t.center_x, t.center_z);
    p.y -= t.center_y;

    vec2 f = fract(p.xz);

    const float h = t.ampl*texture(terrianTexture, p.xz / terrain_resolution).x;
    float sd = sdBox(vec3(f.x, p.y, f.y), Box(0.0, h, 0.0, 2.0, 2.0, 2.0, 0.0, 0)) + 2.0;

    return mix(sd, sd*0.5, float(sd > 25.0 / t.ampl));
}

vec2 sdPrimitive(Primitive prim, vec4 p, bool isDeatiled, float d0)
{
    switch (prim.type)
    {
        case 0:
        {
            float sd = sdSphere(p.xyz, spheres[prim.index]);
            const int mat_index = spheres[prim.index].mat;
            if (sd < 1.0 && mat_index == 1)
            {
                sd += 0.1*texture(terrianTexture, 90.0*p.xz / 480.0).x;
            }
            return vec2(sd, mat_index);
        }
        case 1:
            return vec2(sdBox(p.xyz, boxes[prim.index]), boxes[prim.index].mat);
        case 2:
            return vec2(sdFractal(p, fractals[prim.index]), fractals[prim.index].mat);
        case 3:
            if (isDeatiled) {return vec2(sdTerrain(p, terrains[prim.index], d0), terrains[prim.index].mat);}
            else {return vec2(sdTerrianNoDetail(p, terrains[prim.index]), terrains[prim.index].mat);}
        case 4:
        {
            return vec2(sdGemFractal(p, gem_fractals[prim.index]), gem_fractals[prim.index].mat);
        }
        case 32:
            return vec2(length(p.xyz - vec3(0.0, 39.0, 0.0)) - 1.0, 4);
    }
    return vec2(0.0);
}

MapValue sdOperation(int type, MapValue sd1, MapValue sd2, float k)
{
    switch (type)
    {
        case 0:
            return sd1.dist < sd2.dist? sd1: sd2;
        case 1:
            return sd1.dist > -sd2.dist? sd1: MapValue(-sd2.dist, sd2.mat, sd2.prim);
        case 2:
            return sd1.dist > sd2.dist? sd1: sd2;
//        case 3:
//            const vec2 sm = smin(sd1.dist, sd2.dist, k);
//            mat_1 = sd1.mat;
//            mat_2 = sd2.mat;
//            smfactor = sm.y;
//            return MapValue(sm.x, -2, Primitive(-1, -1));
//        case 4:
//            return vec2(smax(sd1.dist, -sd2.dist, k), 1);

    }
    return MapValue(0.0, -1, Primitive(-1, -1, -1, -1));
}

Box AABBtoBox(AABB a)
{
    const vec3 pos = 0.5 * (vec3(a.upperBound_x, a.upperBound_y, a.upperBound_z) + vec3(a.lowerBound_x, a.lowerBound_y, a.lowerBound_z));
    const vec3 dim = 0.5 * vec3(abs(a.upperBound_x - a.lowerBound_x), abs(a.upperBound_y - a.lowerBound_y), abs(a.upperBound_z - a.lowerBound_z));
    return Box(pos.x, pos.y, pos.z, dim.x, dim.y, dim.z, 0.0, 1);
}

bool isInside(vec3 p, AABB bbox)
{
    return p.x < bbox.upperBound_x && p.x > bbox.lowerBound_x &&
           p.y < bbox.upperBound_y && p.y > bbox.lowerBound_y &&
           p.z < bbox.upperBound_z && p.z > bbox.lowerBound_z;
}

void push(int value, int index)
{
    const uint new_index = numOfNodes*(gl_GlobalInvocationID.x + gl_GlobalInvocationID.y*uint(resultion.x)) + uint(index);
    stack[new_index] = value;
}

int pop(int index)
{
    const uint new_index = numOfNodes*(gl_GlobalInvocationID.x + gl_GlobalInvocationID.y*uint(resultion.x)) + uint(index);
    return stack[new_index];
}

bool aabb_intersect(AABB box, vec3 ro, vec3 rd, float len)
{
    const vec3 inv_rd = 1.0 / rd;

    const vec3 tmin = (vec3(box.lowerBound_x, box.lowerBound_y, box.lowerBound_z) - ro) * inv_rd;
    const vec3 tmax = (vec3(box.upperBound_x, box.upperBound_y, box.upperBound_z) - ro) * inv_rd;

    const vec3 t1 = min(tmin, tmax);
    const vec3 t2 = max(tmin, tmax);

    float tnear = max(max(t1.x, t1.y), t1.z);
    float tfar = min(min(t2.x, t2.y), t2.z);

    tnear = max(tnear, 0.0);
    tfar = min(tfar, len);

    return tnear <= tfar && tfar >= 0.0;
}

void objectsNearRay(vec3 ro, vec3 rd, float len)
{
    int stack_ptr = 0;
    push(rootIndex, stack_ptr);
    numOfObjectsNear = 0;

    while (stack_ptr >= 0)
    {
        const Node node = tree[pop(stack_ptr)];
        stack_ptr--;

        if (node.isLeaf == 1)
        {
            // insert objects index to objectsNearRay buffer
            nearObjects[maxNumOfObjectsNearRay*(gl_GlobalInvocationID.x + gl_GlobalInvocationID.y*uint(resultion.x))
            + numOfObjectsNear] = node.objectIndex;
            numOfObjectsNear = min(numOfObjectsNear + 1, maxNumOfObjectsNearRay);
            continue;
        }

        if (aabb_intersect(node.box, ro, rd, len))
        {
            // insert childern to stack
            stack_ptr++;
            push(node.child1, stack_ptr);
            stack_ptr++;
            push(node.child2, stack_ptr);
        }

    }
}

MapValue BVHmap(vec4 p, bool isDeatiled, float d0)
{
    
    const Primitive first_prim = primitives[nearObjects[
        maxNumOfObjectsNearRay*(gl_GlobalInvocationID.x + gl_GlobalInvocationID.y*uint(resultion.x))]];
    vec2 prim_result = sdPrimitive(first_prim, p, isDeatiled, d0);
    MapValue result = MapValue(prim_result.x, int(prim_result.y), first_prim);
    for (int i = 1; i < numOfObjectsNear; i++)
    {
        const Primitive prim = primitives[nearObjects[
        maxNumOfObjectsNearRay*(gl_GlobalInvocationID.x + gl_GlobalInvocationID.y*uint(resultion.x)) + uint(i)]];
        vec2 sd = sdPrimitive(prim, p, isDeatiled, d0);
        //float inverse_d0 = 1.0/d0;
        result = sdOperation(prim.op_type, result, MapValue(sd.x, int(sd.y), prim), prim.k);
    }
    //float sdb = sdTerrain(p, Terrain(200, 200, 16.5, 30.0, 0.02, 0.0, 0.0, 0.0, 0));
    //return result.x < sdb? MapValue(result.x, int(result.y)): MapValue(sdb, 0);
    return result;
}

MapValue raymarching(vec4 p, vec4 rd, bool isDeatiled, float side)
{
    float th = epsilon;
    float d0 = 0.0;
    int mat = 0;
    Primitive prim;

    objectsNearRay(p.xyz, rd.xyz, MAX_DST);

    for (int i = 0; i < MAX_ITR; i++)
    {
        const MapValue mv = BVHmap(p, isDeatiled, d0);
        const float d = side*mv.dist;
        p += d*rd;
        mat = mv.mat;
        prim = mv.prim;

        d0 += d;
        if (d < th || d0 > MAX_DST) {break;}
        th = epsilon*d0*0.1;
    }
    return MapValue(d0, mat, prim);
}

vec3 calcNormal(vec4 p)
{
    const vec2 e = vec2(0.01, 0.0);
    const float vp = BVHmap(p, true, 0).dist;
    const vec3 n = vec3(vp - BVHmap(p - e.xyyy, true, 0).dist,
                    vp - BVHmap(p - e.yxyy, true, 0).dist,
                    vp - BVHmap(p - e.yyxy, true, 0).dist);
    return normalize(n);
}

vec3 calcNormalSinglePrimitive(vec4 p, Primitive prim)
{
    const vec2 e = vec2(0.01, 0.0);
    const float vp = sdPrimitive(prim, p, true, 0).x;
    const vec3 n = vec3(vp - sdPrimitive(prim, p - e.xyyy, true, 0).x,
                    vp - sdPrimitive(prim, p - e.yxyy, true, 0).x,
                    vp - sdPrimitive(prim, p - e.yyxy, true, 0).x);
    return normalize(n);
}

vec3 calcSky(vec3 rd)
{
    //float sun = 0.01 / (1.0 - dot(rd, normalize(sunPos)));
    //return mix(BackgroundColor, vec3(1.5), sun * 0.1);

    return texture(skybox1, -rd).xyz;
}

bool pointInAABB(vec3 p, AABB box)
{
    const vec3 lower_bound = vec3(box.lowerBound_x, box.lowerBound_y, box.lowerBound_z);
    const vec3 upper_bound = vec3(box.upperBound_x, box.upperBound_y, box.upperBound_z);
    return all(greaterThanEqual(p, lower_bound)) && all(lessThanEqual(p, upper_bound));
}

void push_light(inout int stack_ptr, int value)
{
    stack_ptr++;
    const uint new_index = numOfNodes*(gl_GlobalInvocationID.x + gl_GlobalInvocationID.y*uint(resultion.x)) + uint(stack_ptr);
    stack[new_index] = value;
}

int pop_light(inout int stack_ptr)
{
    const uint new_index = numOfNodes*(gl_GlobalInvocationID.x + gl_GlobalInvocationID.y*uint(resultion.x)) + uint(stack_ptr);
    stack_ptr--;
    return stack[new_index];
}

void getLightSourcesInRange(vec3 p)
{
    int stack_ptr = 0;
    push(lightRootIndex, stack_ptr);
    numOfLightsNear = 0;

    while (stack_ptr >= 0)
    {
        int light_index = pop_light(stack_ptr);
        if (light_index == -1) {continue;}
        const LightNode node = lightsTree[light_index];
        if (pointInAABB(p, node.box))
        {
            if (node.isLeaf == 1)
            {
                lightsInRange[maxNumOfLightsInRange*(gl_GlobalInvocationID.x + gl_GlobalInvocationID.y*uint(resultion.x)) + numOfLightsNear]
                = node.light_index;
                numOfLightsNear = min(numOfLightsNear + 1, maxNumOfLightsInRange);
                continue;
            }
            // insert childern to stack
            push_light(stack_ptr, node.child1);
            push_light(stack_ptr, node.child2);
        }

    }
}

vec4 getRd(vec2 uv)
{
    float x = (uv.x - 1.0) * aspect_ratio * scale;
    float y = (1.0 - uv.y) * scale;
    vec4 dir = vec4(x, y, -1.0, 1.0)*cameraToWorldMatrix;
    return vec4(normalize(dir.xyz), 0.0);
    
}

vec2 getUV(vec2 offset)
{
    return 2.0 * (vec2(gl_GlobalInvocationID.xy) + offset) / (gl_NumWorkGroups.xy*gl_WorkGroupSize.xy);
}

RefractValue calcRefractions(vec3 p, vec3 rd, vec3 normal, float IOR, int max_bounces)
{
    // ?
    vec3 rd_exit = vec3(1.0, 0.0, 0.0);
    const float eps = epsilon*3.0;
    vec3 p_enter = p - normal*eps;

    float total_distance = 0.0;

    for (int i = 0; i < max_bounces; i++)
    {
        const vec3 rd_enter = refract(rd, normal, 1.0/IOR);
        const MapValue mv_enter = raymarching(vec4(p_enter, 1.0), vec4(rd_enter, 0.0), true, -1.0);
//        if (mv_enter.mat != m) {return RefractValue(p_enter, rd_enter, total_distance, mv_enter.mat, mv_enter.prim);}
        total_distance += mv_enter.dist;

        const vec3 p_edge_exit = p_enter + rd_enter*mv_enter.dist;
        const vec3 normal_exit = -calcNormal(vec4(p_edge_exit, 1.0));

        p = p_edge_exit;
        normal = -normal_exit;

        rd_exit = refract(rd_enter, normal_exit, IOR);
        if (dot(rd_exit, rd_exit) != 0.0)
        {
            break;
        }

        rd_exit = rd_enter;
        p_enter = p + normal*eps;
        rd = reflect(rd_enter, normal_exit);
     }
     const vec3 p_exit = p + normal*eps;
     return RefractValue(p_exit, rd_exit, total_distance, -1, Primitive(-1, -1, -1, -1));
}

vec3 calcSoftShadow(vec4 ro, vec4 light_dir, float k)
{
    const int max_bounces_refract = 4;
    float d0 = 0.0;

    float res = 1.0;
    float res2 = 1.0;
    float pre_res2 = 1.0;

    vec3 res_color = vec3(1.0);

    float total_d0 = 0.0;

    bool hit_die_flag = false;
    float mix_factor = 1.0;

    objectsNearRay(ro.xyz, light_dir.xyz, MAX_DST*0.8);
    for (int i = 0; i < 64 && total_d0 < MAX_DST; i++)
    {
        const vec4 p = ro + d0*light_dir;
        const MapValue dm = BVHmap(p, false, 2);
        const Material mat = materials[dm.mat];
        const bool cond1 = dm.dist < epsilon;
        const bool cond2 = mat.refractivity > 0;

        if (cond1)
        {
            if (cond2)
            {
                RefractValue rv = calcRefractions(p.xyz, light_dir.xyz, calcNormalSinglePrimitive(p, dm.prim), mat.IOR, max_bounces_refract);
                ro = vec4(rv.pos, 1.0);
                light_dir = vec4(rv.rd, 0.0);
                res_color = vec3(mat.r, mat.g, mat.b);
                mix_factor = exp(-rv.dist * mat.density);
                d0 = 0.05;
                res2 = 1.0;
                hit_die_flag = true;
                continue;
            }
            else {return vec3(0.02);}
        }

        const float shadow = k * dm.dist / total_d0 + 0.02;

        res = mix(min(res, shadow), res, float(cond2));

        res2 = mix(min(res2, shadow), res2, float(!cond2));
        res_color = mix(res_color, vec3(mat.r, mat.g, mat.b), float(res2 < pre_res2));
        pre_res2 = res2;

        d0 += dm.dist;
        total_d0 += dm.dist;
    }
    if (res < res2)
    {
        return clamp(res, 0.02, 1.0) * mix(vec3(1.0), res_color, float(hit_die_flag));
    }
    res2 = clamp(res2, 0.02, 1.0);
    float result = mix(res2, 1.0, mix_factor);
    result = mix(result, res2, mix_factor*0.5);
    return result * mix(res_color, vec3(1.0), res2);
}

float ao(vec3 p, vec3 normal)
{
    float occ = 0.0;
    float weight = 1.0;
    objectsNearRay(p - normal*0.05, normal, 2.0);
    for (int i = 0; i < 6; i++)
    {
        const float len = 0.01 + 0.02 * float(i * i);
        const float dist = BVHmap(vec4(p + normal * len, 1.0), true, 0).dist;
        occ += (len + dist) * weight;
        weight *= 0.85;
    }
    return 1.0 - clamp(occ * 0.6, 0.0, 0.8);
}

float f_schlick_f90(float u, float f0, float f90)
{
    return f0 + (f90 - f0) * pow(1.0 - u, 5.0);
}

float fd_burley(float NoV, float NoL, float LoH, float roughness)
{
    float f90 = 0.5 + 2.0 * roughness * LoH * LoH;
    float lightScatter = f_schlick_f90(NoL, 1.0, f90);
    float viewScatter = f_schlick_f90(NoV, 1.0, f90);
    return lightScatter * viewScatter * (1.0 / pi);
}

float d_ggx(float roughness, float NoH, const vec3 h)
{
    // Walter et al. 2007, "Microfacet Models for Refraction through Rough Surfaces"
    float oneMinusNoHSquared = max(1.0 - NoH * NoH, 0.0001);

    float a = NoH * roughness;
    float k = roughness / (oneMinusNoHSquared + a * a);
    float d = k * k * (1.0 / pi);
    return d;
}

float v_smith_ggx_correlated_fast(float roughness, float NoV, float NoL) 
{
    // Hammon 2017, "PBR Diffuse Lighting for GGX+Smith Microsurfaces"
    float v = 0.5 / mix(2.0 * NoL * NoV, NoL + NoV, roughness);
    return v;
}

vec3 f_schlick(const vec3 f0, float VoH)
{
    float f = pow(1.0 - VoH, 5.0);
    return f + f0 * (1.0 - f);
}

float attenuation_square_falloff(vec3 position_to_light, float light_inverse_radius) {
    const float distance_square = dot(position_to_light, position_to_light);
    const float factor = distance_square * light_inverse_radius * light_inverse_radius;
    const float smoothFactor = max(1.0 - factor * factor, 0.0);
    return (smoothFactor * smoothFactor) / max(distance_square, 1e-4);
}

vec3 calcOneLightSource(vec3 p, vec3 v, vec3 normal, vec3 light_pos, vec3 light_color, float light_radius, float roughness, vec3 albedo,
                        vec3 F0)
{
    const vec3 position_to_light = light_pos - p;
    const vec3 l = normalize(position_to_light);
    const float NoL = clamp(dot(normal, l), 0.00001, 1.0);
    
    const float dist_to_light = length(position_to_light);
    const vec3 shadow = calcSoftShadow(vec4(p + normal*0.02, 1.0), vec4(l, 0.0), 32.0);
    float attenuation =  1.0 - (dist_to_light) / (light_radius);
    attenuation = max(0.0, attenuation);
    attenuation = attenuation * attenuation * 10.0;

    //attenuation *= attenuation * 5.0;

    const float NoV = max(dot(normal, v), 0.000001);

    vec3 pixel_luminance = vec3(0);
 
    if (attenuation > 0.0001 && NoL > 0.0001)
    {
        float light_intensity = NoL * attenuation;

        const vec3 h = normalize(v + l);
        const float NoH = clamp(dot(normal, h), 0.00001, 1.0);
        const float LoH = clamp(dot(l, h), 0.00001, 1.0);

        const vec3 diffuse = fd_burley(NoV, NoL, LoH, roughness) * albedo.rgb;
        const float D = d_ggx(roughness, NoH, h);

        float V = v_smith_ggx_correlated_fast(roughness, NoV, NoL);

        const float VoH = clamp(dot(v, h), 0.000001, 1.0);
        vec3 F = f_schlick(F0, VoH);

        vec3 specular = (D * V) * F;

        pixel_luminance = (diffuse + specular) * light_intensity * light_color * shadow;
    }

    return pixel_luminance;
}

vec3 calcDirectionalLight(vec3 p, vec3 v, vec3 normal, vec3 l, vec3 light_color, float roughness, vec3 albedo, vec3 F0, float light_intensity)
{
    //l = -l;
    const float NoL = clamp(dot(normal, l), 0.00001, 1.0);

    const vec3 shadow = calcSoftShadow(vec4(p + normal*0.02, 1.0), vec4(l, 0.0), 32.0);

    const float NoV = max(dot(normal, v), 0.000001);

    vec3 pixel_luminance = vec3(0.0);
 
    if (NoL > 0.00001)
    {
        const vec3 h = normalize(v + l);
        const float NoH = clamp(dot(normal, h), 0.00001, 1.0);
        const float LoH = clamp(dot(l, h), 0.00001, 1.0);

        const vec3 diffuse = fd_burley(NoV, NoL, LoH, roughness) * albedo.rgb;
        const float D = d_ggx(roughness, NoH, h);

        float V = v_smith_ggx_correlated_fast(roughness, NoV, NoL);

        const float VoH = clamp(dot(v, h), 0.000001, 1.0);
        vec3 F = f_schlick(F0, VoH);

        vec3 specular = (D * V) * F;

        pixel_luminance = (diffuse + specular) * NoL * light_intensity * shadow * light_color;
    }

    return pixel_luminance;
}

vec3 calcLight(vec3 p, vec3 rd, vec3 normal, Material mat)
{
    vec3 total_lighting = vec3(0.0);
    getLightSourcesInRange(p);
    const vec3 albedo = vec3(mat.r, mat.g, mat.b);
    const vec3 F0 = vec3(mat.F0_r, mat.F0_g, mat.F0_b);

    for (uint i = 0; i < numOfLightsNear; i++)
    {
        Light light = lights[lightsInRange[i + (gl_GlobalInvocationID.x + gl_GlobalInvocationID.y*uint(resultion.x))*maxNumOfLightsInRange]];
        const vec3 light_pos = vec3(light.pos_x, light.pos_y, light.pos_z);
        const vec3 light_color = vec3(light.r, light.g, light.b);
        total_lighting += calcOneLightSource(p, -rd, normal, light_pos, light_color, light.radius, mat.roughness, albedo, F0);
    }
    for (int i = 0; i < numOfDirLights; i++)
    {
        DirectionalLight dir_light = dirLights[i];
        const vec3 light_dir = vec3(dir_light.direction_x, dir_light.direction_y, dir_light.direction_z);
        const vec3 light_color = vec3(dir_light.r, dir_light.g, dir_light.b);
        total_lighting += calcDirectionalLight(p, -rd, normal, light_dir, light_color, mat.roughness, albedo, F0, dir_light.intensity);
    }

    float occ = 1.0 - ao(p, normal);
    occ *= occ;

    return aoParameter*occ * total_lighting;
}

vec3 calcOneLightSourceCheap(vec3 p, vec3 rd, vec3 normal, Light light, Material mat)
{
    const vec3 light_pos = vec3(light.pos_x, light.pos_y, light.pos_z);
    const vec3 light_color = vec3(light.r, light.g, light.b);

    const float dist_to_light = length(light_pos - p);
    float attenuation =  1.0 - (dist_to_light) / (light.radius);
    attenuation = max(0.0, attenuation);
    attenuation *= attenuation;

    const vec3 light_direction = normalize(light_pos - p);
    const float diffuse_factor = clamp(dot(normal, light_direction), 0.0, 1.0);
    const float diffuse = mat.roughness * diffuse_factor;

    const vec3 R = reflect(-light_direction, normal);
    const float specular = clamp(dot(R, -rd), 0.0, 1.0);

    //float shadow = calcSoftShadow(vec4(p + normal*0.02, 1.0), vec4(light_direction, 0.0), 8.0);

    return (diffuse + specular) * attenuation * light_color;
}

vec3 calcDirectionalLightCheap(vec3 p, vec3 rd, vec3 normal, DirectionalLight dir_light, Material mat)
{
    const vec3 light_dir = normalize(vec3(dir_light.direction_x, dir_light.direction_y, dir_light.direction_z));
    const vec3 light_color = vec3(dir_light.r, dir_light.g, dir_light.b);

    const float diffuse_factor = clamp(dot(normal, light_dir), 0.0, 1.0);
    const float diffuse = mat.roughness * diffuse_factor;

    const vec3 R = reflect(-light_dir, normal);
    const float specular = clamp(dot(R, -rd), 0.0, 1.0);

    return (diffuse + specular) * light_color * dir_light.intensity;
}

vec3 calcLightCheap(vec3 p, vec3 rd, vec3 normal, Material mat)
{
    vec3 total_lighting = vec3(0.0);
    getLightSourcesInRange(p);

    for (uint i = 0; i < numOfLightsNear; i++)
    {
        Light light = lights[lightsInRange[i + (gl_GlobalInvocationID.x + gl_GlobalInvocationID.y*uint(resultion.x))*maxNumOfLightsInRange]];
        total_lighting += calcOneLightSourceCheap(p, rd, normal, light, mat);
    }
    for (int i = 0; i < numOfDirLights; i++)
    {
        DirectionalLight dir_light = dirLights[i];
        total_lighting += calcDirectionalLightCheap(p, rd, normal, dir_light, mat);
    }

    return total_lighting * vec3(mat.r, mat.g, mat.b);
}

vec3 randUnitVectorFormPoint(vec3 p)
{
    const float a = hash3(p) - 0.5;
    const float b = hash3(vec3(a)) - 0.5;
    const float c = hash3(vec3(b)) - 0.5;
    return normalize(vec3(a, b, c));
}

void floatSwap(inout float var1, inout float var2)
{
    const float temp = var1;
    var1 = var2;
    var2 = temp;
}

void frenselRefract(vec3 rd, vec3 normal, float ior, inout float kr)
{
    float cosi = clamp(1.0, -1.0, dot(rd, normal));
    float etai = 1.0;
    float etat = ior;
    if (cosi > 0.0) {floatSwap(etai, etat);}

    float sint = etai / etat * sqrt(max(0.0, 1.0 - cosi*cosi));
    if (sint < 1)
    {
        const float cost = sqrt(max(0.0, 1 - sint*sint));
        cosi = abs(cosi);
        const float etat_cosi = etat * cosi; const float etai_cost = etai * cost;
        const float etat_cost = etat * cost; const float etai_cosi = etai * cosi;
        const float Rs = (etat_cosi - etai_cost) / (etat_cosi + etai_cost);
        const float Rp = (etai_cosi - etat_cost) / (etai_cosi + etat_cost);
        kr = (Rs*Rs + Rp*Rp) * 0.5;
    }
    else
    {
        kr = 1.0;
    }
}

vec3 calcReflections(vec3 p, vec3 rd, vec3 normal, Material mat, const int max_bounces)
{
    vec3 reflect_normal = normal;
    vec3 reflect_dir = rd.xyz;
    vec3 reflect_p = p;
    Material m = mat;
    for (int i = 0;  i < max_bounces; i++)
    {
        if (m.reflectivity <= 0.0) {break;}
        const vec3 offset_p = reflect_p + reflect_normal*epsilon*3.0;
        const vec3 reflected_rd = reflect(reflect_dir, reflect_normal);
        const MapValue reflected_mv = raymarching(vec4(offset_p, 1.0), vec4(reflected_rd, 0.0), true, 1.0);
        const vec3 new_p = offset_p + reflected_rd*reflected_mv.dist;
        if (reflected_mv.dist >= MAX_DST)
        {
            return calcSky(reflected_rd);
        }

        reflect_normal = calcNormal(vec4(new_p, 0.0));
        reflect_dir = reflected_rd;
        reflect_p = new_p;

        m = materials[reflected_mv.mat];
    }
    return calcLightCheap(reflect_p, reflect_dir, reflect_normal, m);
}

vec3 calcAllRefractions(vec3 p, vec3 rd, vec3 normal, Material mat, vec3 reflect_result, int max_refracted_obj)
{
    //float IOR = mix(mat.IOR, 1.0/mat.IOR, float(mat.IOR < 1.0));
    float IOR = mat.IOR < 1.0? 1.0/mat.IOR: mat.IOR;

    const int max_bounces_refract = 4;

    RefractValue rv = calcRefractions(p, rd, normal, IOR, max_bounces_refract);
    p = rv.pos;
    rd = rv.rd;
    float total_distance = rv.dist;

    MapValue refract_mv;
    Material refract_mat;

    vec3 absortion = vec3(mat.r, mat.g, mat.b)*exp(-total_distance * mat.density);
    const float fresnel = clamp(pow(1.0 + dot(rd, normal), 5.0), 0.0, 1.0);

    for (int i = 0; i < max_refracted_obj; i++)
    {
        refract_mv = raymarching(vec4(p, 1.0), vec4(rd, 0.0), true, 1.0);
        refract_mat = materials[refract_mv.mat];

        if (refract_mv.dist >= MAX_DST) {return mix(calcSky(rd), reflect_result, fresnel)*absortion;}
        if (refract_mat.refractivity <= 0) {break;}

        p = p + rd*refract_mv.dist;

        //IOR = mix(refract_mat.IOR, 1.0/refract_mat.IOR, float(refract_mat.IOR < 1.0));
        IOR = refract_mat.IOR < 1.0? 1.0/refract_mat.IOR: refract_mat.IOR;

        rv = calcRefractions(p, rd, calcNormalSinglePrimitive(vec4(p, 1.0), refract_mv.prim), IOR, max_bounces_refract);
        p = rv.pos;
        rd = rv.rd;
        total_distance = rv.dist;

        absortion = mix(vec3(refract_mat.r, refract_mat.g, refract_mat.b)*exp(-total_distance * refract_mat.density), absortion,
                    refract_mv.dist*0.05);
    }
    const vec3 p_outside = p + rd*refract_mv.dist;
    const vec3 normal_outside = calcNormal(vec4(p_outside, 1.0));
    const vec3 color_outside = calcLight(p_outside, rd, normal_outside, refract_mat);

    return mix(color_outside, reflect_result, fresnel)*absortion;
}

vec3 render(vec2 uv)
{
    const vec3 sky_color = vec3(0.2, 0.4, 1.0);
    const int max_bounces_reflect = 1;
    const int max_bounces_refract = 4;

    vec4 ro = vec4(_ro, 1.0);
    vec4 rd = getRd(uv);

    const MapValue mv = raymarching(ro, rd, true, 1.0);

    const Material mat = materials[mv.mat];
    const vec3 p = ro.xyz + rd.xyz*mv.dist;
    const vec3 normal = calcNormal(vec4(p, 1.0));

    isEmissive = mat.isEmissive == 1;

    if (mv.dist >= MAX_DST)
    {
        const vec3 sky = calcSky(rd.xyz);
        isEmissive = length(sky) > 8.0;
        return sky;
    }

    if (mat.reflectivity > 0.0)
    {
        const vec3 reflect_result = calcReflections(p, rd.xyz, normal, mat, max_bounces_reflect);

        if (mat.refractivity > 0.0)
        {
            return calcAllRefractions(p, rd.xyz, normal, mat, reflect_result, 3);
        }

        const vec3 orginal_color = calcLight(p, rd.xyz, normal, mat);
        return mix(orginal_color, orginal_color * (1.0 + reflect_result*mat.reflectivity), mat.reflectivity);
    }
    const vec3 orginal_color = calcLight(p, rd.xyz, normal, mat);
    return orginal_color;
}

void main() 
{
    const ivec2 texelCoord = ivec2(gl_GlobalInvocationID.xy);
    const vec3 color = render(getUV(vec2(0.0)));


    // tone mapping
    const float exposure = 1.0;
    const vec3 ldr = vec3(1.0) - exp(-color * exposure);
    const vec3 gamma = pow(ldr, vec3(1.0 / 5.2));

    imageStore(image_result, texelCoord, vec4(gamma, 1.0));
    //const float luminance = 0.299 * color.r + 0.587 * color.g + 0.114 * color.b;
    //imageStore(bloom_result, texelCoord, vec4(mix(vec3(0.0), color, float(length(color) > 8.0 || isEmissive)), 1.0));
}