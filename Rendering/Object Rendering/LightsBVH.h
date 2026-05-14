#pragma once
#include <vector>
#include <glm/ext/vector_float3.hpp>
#include <algorithm>
#include <glm/common.hpp>

struct LightAABB
{
	float lowerBound_x;
	float lowerBound_y;
	float lowerBound_z;

	float upperBound_x;
	float upperBound_y;
	float upperBound_z;

	LightAABB(glm::vec3 lowerBound, glm::vec3 upperBound)
		: lowerBound_x(lowerBound.x), lowerBound_y(lowerBound.y), lowerBound_z(lowerBound.z),
		upperBound_x(upperBound.x), upperBound_y(upperBound.y), upperBound_z(upperBound.z) {}
};

struct LightBVHNode
{
	LightAABB box;
	int light_index;
	int child1;
	int child2;
	int isLeaf;

	LightBVHNode(LightAABB box, int light_index, int child1, int child2, bool isLeaf)
		: box(box), light_index(light_index), child1(child1), child2(child2), isLeaf(isLeaf) {}
};

struct PointLight
{
	float pos_x;
	float pos_y;
	float pos_z;

	float r;
	float g;
	float b;

	float radius;

	PointLight(glm::vec3 pos, glm::vec3 color, float radius)
		: pos_x(pos.x), pos_y(pos.y), pos_z(pos.z), r(color.r), g(color.g), b(color.b), radius(radius) {}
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

	DirectionalLight(glm::vec3 direction, glm::vec3 color, float intensity)
		: direction_x(direction.x), direction_y(direction.y), direction_z(direction.z), r(color.r), g(color.g), b(color.b),
		intensity(intensity) {}
};


LightAABB LightUnion(LightAABB a, LightAABB b);
LightAABB PointLightToAABB(PointLight l);

int LightSplitAxis(LightAABB aabb);
glm::vec3 LightAABBCenter(LightAABB aabb);

class LightsBVH
{
private:
	int AddNode(const LightBVHNode& node);

public:
	std::vector<LightBVHNode> nodes;
	std::vector<LightAABB> bboxes;
	std::vector<PointLight> lights;

	int rootIndex;

	LightsBVH() {}
	void Build();
	int BuildRecursive(std::vector<int>& object_indices, int start, int end);
	void InsertLight(PointLight l);
};

