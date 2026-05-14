#version 430 core

layout (local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba32f, binding = 3) uniform image2D radiance_image;

struct RayPayLoad
{
    vec3 radiance;
    float dist;
};

uniform vec3 probe_count;
uniform sampler2D offsets_texture;
uniform vec3 probe_grid_position;
uniform vec3 probe_spacing;
uniform mat4 random_rotation;
uniform int probe_rays;

const float pi2 = 6.283185;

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

struct Primitive
{
    int op_type;
    float k;
    int type;
    int index;
};

struct Material
{
    float r;
	float g;
	float b;

	float diffuse;
	float specular;
	float shininess;
};

struct Light
{
    float r;
    float g;
    float b;

    float intensity;
    float radius;

    Primitive prim;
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

struct MapValue
{
    float dist;
    int mat;
};

struct sdTerrianValue
{
    float dist;
    bool hit;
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
layout(std430, binding = 12) buffer Lights {Light lights[];};

uniform ivec2 resultion;

uniform int rootIndex;
uniform int maxNumOfObjectsNearRay;
uniform int numOfNodes;

uniform sampler2D terrianTexture;
uniform vec2 terrianTextureResolution;

#define MAX_ITR 500
#define epsilon 0.015
#define MAX_DST 150

uint numOfObjectsNear = 0;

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

float sdBox(vec3 p, Box b)
{
    p = abs(p - vec3(b.pos_x, b.pos_y, b.pos_z)) - vec3(b.dim_x, b.dim_y, b.dim_z);
    return max(p.x, max(p.y, p.z)) - b.r;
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

float terrianBox(vec4 p, vec2 f, const float h, Terrain t, vec2 c)
{
    return sdBox(vec3(f.x, p.y, f.y), Box(c.x, h, c.y, 1.0, 1.0, 1.0, 0.0, 5)) 
                - t.lower_detail_contribution*(p.y - h)*t.ampl*texture(terrianTexture, (t.lower_detail_density*p.xz) / vec2(t.width, t.height)).w;
}

float sdTerrain(vec4 p, Terrain t)
{
    const vec2 terrain_resultion = vec2(t.width, t.height);
    p.xz += terrain_resultion*0.5/t.lower_detail_density - vec2(t.center_x, t.center_z);
    p.y -= t.center_y;
    const vec2 spxz = p.xz;
    const float h = t.ampl*texture(terrianTexture, (p.xz) / terrain_resultion).w;
    if (spxz.x < 0 || spxz.y < 0 || spxz.x > t.width || spxz.y > t.height)
    {
        const vec2 fixed_xz = vec2(clamp(spxz.x, 0.0, t.width), clamp(spxz.y, 0.0, t.height));
        const float y = t.ampl*texture(terrianTexture, fixed_xz / terrain_resultion).w;
        return length(p.xyz - vec3(fixed_xz.x, y, fixed_xz.y));
    }
    vec2 f = fract(p.xz);

    return min(min(terrianBox(p, f, h, t, vec2(0.0, 0.0)),terrianBox(p, f, h, t, vec2(1.0, 0.0))), 
            min(terrianBox(p, f, h, t, vec2(0.0, 1.0)),terrianBox(p, f, h, t, vec2(1.0, 1.0))));
}

vec2 sdPrimitive(Primitive prim, vec4 p)
{
    switch (prim.type)
    {
        case 0:
            return vec2(sdSphere(p.xyz, spheres[prim.index]), spheres[prim.index].mat);
        case 1:
            return vec2(sdBox(p.xyz, boxes[prim.index]), boxes[prim.index].mat);
        case 2:
            return vec2(sdFractal(p, fractals[prim.index]), fractals[prim.index].mat);
        case 3:
            return vec2(sdTerrain(p, terrains[prim.index]), terrains[prim.index].mat);
        case 32:
            return vec2(length(p.xyz - vec3(0.0, 39.0, 0.0)) - 1.0, 4);
    }
    return vec2(0.0);
}

vec3 getPrimitivePos(Primitive prim)
{
    switch (prim.type)
    {
        case 0:
        {
            const Sphere s = spheres[prim.index];
            return vec3(s.pos_x, s.pos_y, s.pos_z);
        }
        case 1:
            const Box b = boxes[prim.index];
            return vec3(b.pos_x, b.pos_y, b.pos_z);
        case 2:
            const Fractal f = fractals[prim.index];
            return vec3(f.pos_x, f.pos_y, f.pos_z);
        case 3:
            const Terrain t = terrains[prim.index];
            return vec3(t.center_x, t.center_y, t.center_z);
    }
    return vec3(0.0);
}

vec2 sdOperation(int type, vec2 sd1, vec2 sd2, float k)
{
    switch (type)
    {
        case 0:
            return sd1.x < sd2.x? sd1: sd2;
        case 1:
            return sd1.x > -sd2.x? sd1: sd2;
        case 2:
            return sd1.x > sd2.x? sd1: sd2;
        case 3:
            const vec2 sm = smin(sd1.x, sd2.x, k);
            return vec2(sm.x, -2);
        case 4:
            return vec2(smax(sd1.x, -sd2.x, k), 1);

    }
    return vec2(0.0);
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

bool aabb_intersect(AABB box, vec3 ro, vec3 rd)
{
    const vec3 inv_rd = 1.0 / rd;

    const vec3 tmin = (vec3(box.lowerBound_x, box.lowerBound_y, box.lowerBound_z) - ro) * inv_rd;
    const vec3 tmax = (vec3(box.upperBound_x, box.upperBound_y, box.upperBound_z) - ro) * inv_rd;

    const vec3 t1 = min(tmin, tmax);
    const vec3 t2 = max(tmin, tmax);

    const float tnear = max(max(t1.x, t1.y), t1.z);
    const float tfar = min(min(t2.x, t2.y), t2.z);

    return tnear <= tfar && tfar >= 0.0;
}

void objectsNearRay(vec3 ro, vec3 rd)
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

        if (aabb_intersect(node.box, ro, rd))
        {
            // insert childern to stack
            stack_ptr++;
            push(node.child1, stack_ptr);
            stack_ptr++;
            push(node.child2, stack_ptr);
        }

    }
}

MapValue BVHmap(vec4 p)
{
    
    const Primitive first_prim = primitives[nearObjects[
        maxNumOfObjectsNearRay*(gl_GlobalInvocationID.x + gl_GlobalInvocationID.y*uint(resultion.x))]];
    vec2 result = sdPrimitive(first_prim, p);
    for (int i = 1; i < numOfObjectsNear; i++)
    {
        const Primitive prim = primitives[nearObjects[
        maxNumOfObjectsNearRay*(gl_GlobalInvocationID.x + gl_GlobalInvocationID.y*uint(resultion.x)) + uint(i)]];
        const vec2 sd = sdPrimitive(prim, p);
        result = sdOperation(prim.op_type, sd, result, prim.k);
    }
    //float sdb = sdBox(p.xyz, Box(0.0, 35.0, 0.0, 1.0, 1.0, 1.0, 0.0, 4));
    //return result.x < sdb? MapValue(result.x, int(result.y)): MapValue(sdb, 4);
    return MapValue(result.x, int(result.y));
}

MapValue raymarching(vec4 p, vec4 rd)
{
    float th = epsilon;
    float d0 = 0.0;
    int mat = 0;
    const int terrian_mat = 5;

    objectsNearRay(p.xyz, rd.xyz);

    for (int i = 0; i < MAX_ITR; i++)
    {
        const MapValue mv = BVHmap(p);
        const float d = mv.dist;
        d0 += d;
        p += d*rd;
        mat = mv.mat;

        if (mv.dist < th || d0 > MAX_DST) {break;}
        th = epsilon*d0*0.1;
    }
    return MapValue(d0, mat);
}

ivec3 GetGridIndices(uint index)
{
    const uvec3 probe_counts = uvec3(probe_count);
    const uint probe_x = index % probe_counts.x;
    const uint probe_counts_xy = probe_counts.x * probe_counts.y;

    const uint probe_y = (index % probe_counts_xy) / probe_counts.x;
    const uint probe_z = index / probe_counts_xy;

    return ivec3( probe_x, probe_y, probe_z );
}

vec3 GridIndicesToWorldWithoutOffsets(ivec3 grid_indices) 
{
    return grid_indices * probe_spacing + probe_grid_position;
}

vec3 GridIndicesToWorld(ivec3 grid_indices, uint index)
{
    const uvec3 probe_counts = uvec3(probe_count);
    const uint probe_counts_xy = probe_counts.x * probe_counts.y;
    ivec2 probe_offset_sampling_coordinates = ivec2(index % probe_counts_xy, index / probe_counts_xy);
   // vec3 probe_offset = texelFetch(offsets_texture, probe_offset_sampling_coordinates, 0).xyz;

    return GridIndicesToWorldWithoutOffsets(grid_indices);// + probe_offset;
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

vec3 calcNormal(vec4 p)
{
    vec2 e = vec2(epsilon, 0.0);
    const float vp = BVHmap(p).dist;
    const vec3 n = vec3(vp - BVHmap(p - e.xyyy).dist,
                    vp - BVHmap(p - e.yxyy).dist,
                    vp - BVHmap(p - e.yyxy).dist);
    return normalize(n);

}

float attenuation_square_falloff(vec3 position_to_light, float light_inverse_radius)
{
    const float distance_square = dot(position_to_light, position_to_light);
    const float factor = distance_square * light_inverse_radius * light_inverse_radius;
    const float smoothFactor = max(1.0 - factor * factor, 0.0);
    return (smoothFactor * smoothFactor) / max(distance_square, 1e-4);
}

float calcLighting(vec3 ld, vec3 normal, vec3 rd, Material mat)
{
    // Diffuse component
    const float diffuse = mat.diffuse * max(dot(normal, ld), 0.0);
    
    // Specular component
    const vec3 reflectDir = reflect(-ld, normal);
    const float specular = mat.specular * pow(max(dot(reflectDir, rd), 0.0), mat.shininess);
    
    return diffuse + specular;
}

void main()
{
    ivec2 texelCoord = ivec2(gl_GlobalInvocationID.xy);

    const uint probe_index = gl_GlobalInvocationID.y;
    const uint ray_index = gl_GlobalInvocationID.x;

     // Convert from linear probe index to grid probe 
     // indices and then position:
     ivec3 probe_grid_indices = GetGridIndices(probe_index);

     const vec3 ro = GridIndicesToWorld(probe_grid_indices, probe_index);
     const vec3 rd = normalize(sphericalFibonacci(ray_index, probe_rays));
     const vec4 ro4 = vec4(ro, 1.0);
     const vec4 rd4 = vec4(rd, 0.0);

     const MapValue mv = raymarching(ro4, rd4);
     RayPayLoad payload;
     if (mv.dist >= MAX_DST)
     {
        payload = RayPayLoad(vec3(0.529, 0.807, 0.921), mv.dist);
     }
     else
     {
         const vec4 p = ro4 + mv.dist*rd4;
         const vec3 normal = calcNormal(p);
         const Light light = lights[0];

         const vec3 light_dir = normalize(getPrimitivePos(light.prim) - p.xyz);
         const Material mat = materials[mv.mat];

         //const float NoL = clamp(dot(light_dir, normal), 0.0, 1.0);
         const vec3 albedo = vec3(mat.r, mat.g, mat.b);
         const float attenuation = attenuation_square_falloff(light_dir, 1.0 / light.radius);
         
         const float lighting = calcLighting(light_dir, normal, rd.xyz, mat);

         vec3 light_intensity = vec3(0.0);
         if (lighting > 0.001 && attenuation > 0.001) 
         {
            light_intensity = (light.intensity * attenuation * lighting) * vec3(light.r, light.g, light.b);
         }

         vec3 diffuse = albedo * light_intensity;
         payload = RayPayLoad(diffuse, mv.dist);
     }

    imageStore(radiance_image, texelCoord, vec4(payload.radiance, payload.dist));
}
