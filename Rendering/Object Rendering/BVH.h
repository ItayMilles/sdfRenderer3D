#pragma once
#include <glm/ext/vector_float3.hpp>
#include <vector>
#include <algorithm>
#include <glm/fwd.hpp>

struct Sphere
{
	float pos_x;
	float pos_y;
	float pos_z;

	float r;

	int mat;

	Sphere(float pos_x, float pos_y, float pos_z, float r, int mat)
		: pos_x(pos_x), pos_y(pos_y), pos_z(pos_z), r(r), mat(mat) {}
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

	Box(float pos_x, float pos_y, float pos_z, float dim_x, float dim_y, float dim_z, float r, int mat)
		: pos_x(pos_x), pos_y(pos_y), pos_z(pos_z), dim_x(dim_x), dim_y(dim_y), dim_z(dim_z), r(r), mat(mat) {}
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

	Fractal(float scale, float angle_x, float angle_z, glm::vec3 offset, int itr, glm::vec3 size, glm::vec3 pos, int mat)
		: scale(scale), angle_x(angle_x), angle_z(angle_z), offset_x(offset.x), offset_y(offset.y), offset_z(offset.z),
		itr(itr), size_x(size.x), size_y(size.y), size_z(size.z), pos_x(pos.x), pos_y(pos.y), pos_z(pos.z), mat(mat) {}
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

	GemFractal(glm::vec3 pos, glm::vec3 size, float r, int itr, int mat)
		: pos_x(pos.x), pos_y(pos.y), pos_z(pos.z), size_x(size.x), size_y(size.y), size_z(size.z),
		r(r), itr(itr), mat(mat) {}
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

	Terrain(float width, float height, float ampl, float lower_detail_density, float lower_detail_contribution, 
		float center_x, float center_y, float center_z, int mat)
		: width(width), height(height), ampl(ampl), lower_detail_density(lower_detail_density),
		lower_detail_contribution(lower_detail_contribution), center_x(center_x), center_y(center_y), center_z(center_z), mat(mat) {}
};

struct Primitive
{
	int op_type;
	float k;
	int type;
	int index;


};

struct AABB
{
	float lowerBound_x;
	float lowerBound_y;
	float lowerBound_z;

	float upperBound_x;
	float upperBound_y;
	float upperBound_z;
};

struct BVHNode
{
	AABB box;
	int objectIndex;
	int child1;
	int child2;
	int isLeaf;

	BVHNode(AABB box, int objectIndex, int child1, int child2, bool isLeaf)
		: box(box), objectIndex(objectIndex), child1(child1), child2(child2), isLeaf(isLeaf) {}
};

AABB Union(AABB a, AABB b);
float SA(AABB a);
int SplitAxis(AABB aabb);
glm::vec3 AABBCenter(AABB aabb);

AABB GetSphereAABB(Sphere s, glm::vec3 scale);
AABB GetBoxAABB(Box b, float scale);
AABB GetFractalAABB(Fractal f);
AABB GetGemFractalAABB(GemFractal g);
AABB GetTerrainAABB(Terrain t, float scale);

class BVH
{
private:
	std::vector<AABB> bboxes;
	AABB BVH_bbox;
	std::vector<int> rootNodes;

	int spheres_offset;
	int boxes_offset;
	int fractals_offset;
	int terrian_offset;

	int primitives_offset1;
	int primitives_offset2;

	int AddNode(const BVHNode& node);
	void UpdateSubBVH(BVH& bvh);

public:

	int rootIndex;
	glm::vec3 pos;

	std::vector<BVHNode> nodes;

	std::vector<Primitive> primitives;
	std::vector<Sphere> spheres;
	std::vector<Box> boxes;
	std::vector<Fractal> fractals;
	std::vector<GemFractal> gem_fractals;
	std::vector<Terrain> terrains;

	std::vector<BVH> BVHs;

	BVH() { nodes.push_back(BVHNode({ 0, 0, 0, 0, 0, 0 }, -1, -1, -1, 0)); }

	void Build();
	int BuildRecursive(std::vector<int>& object_indices, int start, int end);
	void CreateBbox(glm::vec3 aabb_scale = glm::vec3(0.0f));
	void Clear();
	int InsertBVH(BVH& bvh, int operation_type = 0);
	int InsertSphere(Sphere s, int operation_type = 0, float k = 0.0f, glm::vec3 aabb_scale = glm::vec3(0.0f));
	int InsertBox(Box b, int operation_type = 0, float k = 0.0f);
	int InsertFractal(Fractal f, int operation_type = 0);
	int InsertGemFractal(GemFractal g, int operation_type = 0);
	int InsertTerrain(Terrain t, int operation_type = 0);
	void Remove(int index);
	void UpdateInside(int index, glm::vec3 pos, glm::bvec3 is_update);
	void UpdateOutside(int index, glm::vec3 pos, glm::bvec3 is_update);

};

