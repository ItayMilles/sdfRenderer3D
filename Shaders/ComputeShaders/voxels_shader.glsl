#version 430 core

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

struct PrimitiveStruct
{
	float pos_x;
	float pos_y;
	float pos_z;

	float dim_x;
	float dim_y;
	float dim_z;

	float r;

	float id;

	int type;
};

layout (local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
layout(std430, binding = 3) buffer Voxels {Voxel voxels[];};
layout(std430, binding = 5) buffer Spheres {Sphere spheres[];};

uniform vec3 mapSize;
uniform float voxelSize;
uniform sampler2D terrianTexture;
uniform uint numOfShapes;
uniform vec2 terrianMapSize;

float inf_norm(vec3 v)
{
    return max(max(abs(v.x), abs(v.y)), abs(v.z));
}

float smin( float a, float b, float k )
{
    float h = max( k-abs(a-b), 0.0 )/k;
    return min( a, b ) - h*h*k*(1.0/4.0);
}

void main()
{
    const uint index = gl_GlobalInvocationID.x + 
                 gl_GlobalInvocationID.y * uint(mapSize.x) + 
                 gl_GlobalInvocationID.z * uint(mapSize.x) * uint(mapSize.y);

    const vec3 center = vec3(gl_GlobalInvocationID.xyz)*voxelSize + 0.5*voxelSize;
    const vec2 fuv = vec2(gl_GlobalInvocationID.x, gl_GlobalInvocationID.z) / vec2(800.0);
    const float h = texture(terrianTexture, fuv).w + 1.5;

    float minSdf = 100000.0;
    int minId = 0;
    for (int i = 0; i < numOfShapes; i++)
    {
        Sphere sphere = spheres[i];
        const float d = length(center - vec3(sphere.x, sphere.y, sphere.z)) - sphere.r;
        if (d < minSdf) {minSdf = d; minId = i;}
    }

    if (center.y < h + 0.5)
    {
        voxels[index] = Voxel(-1.0, minSdf < 0.75? minId: -1);
        return;
    }

    if (minSdf < 0.75)
    {
        voxels[index] = Voxel(minSdf, minId);
        return;
    }

    float minDist = 1000.0;
    vec2 terrianSize = mapSize.xz;
    ivec2 inc = ivec2(1);

    for (int i = 0; i < int(terrianSize.x); i+= inc.x)
    {
        for (int j = 0; j < int(terrianSize.y); j+= inc.y)
        {
            const vec2 uv = vec2(i, j) / terrianMapSize;
            const float height = texture(terrianTexture, uv).w;
            const vec3 p = vec3(i + voxelSize*0.5, height, j + voxelSize*0.5);

            minDist = min(minDist, length(center - p));
        }
    }

    voxels[index] = Voxel(min(minDist, minSdf), 0);
}