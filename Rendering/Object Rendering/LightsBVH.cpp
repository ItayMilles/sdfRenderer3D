#include "LightsBVH.h"

LightAABB LightUnion(LightAABB a, LightAABB b)
{
	glm::vec3 upper_bounds = glm::vec3(glm::max(a.upperBound_x, b.upperBound_x), glm::max(a.upperBound_y, b.upperBound_y),
		glm::max(a.upperBound_z, b.upperBound_z));

	glm::vec3 lower_bounds = glm::vec3(glm::min(a.lowerBound_x, b.lowerBound_x), glm::min(a.lowerBound_y, b.lowerBound_y),
		glm::min(a.lowerBound_z, b.lowerBound_z));

	return LightAABB(lower_bounds, upper_bounds);
}

LightAABB PointLightToAABB(PointLight l)
{
	glm::vec3 light_pos = glm::vec3(l.pos_x, l.pos_y, l.pos_z);
	return LightAABB(light_pos - l.radius, light_pos + l.radius);
}

int LightSplitAxis(LightAABB aabb)
{
	glm::vec3 sides = glm::vec3(aabb.upperBound_x, aabb.upperBound_y, aabb.upperBound_z) -
		glm::vec3(aabb.lowerBound_x, aabb.lowerBound_y, aabb.lowerBound_z);

	float increase_x = sides.y * sides.z;
	float increase_y = sides.x * sides.z;
	float increase_z = sides.x * sides.y;

	if (increase_x < increase_y && increase_x < increase_z)
	{
		return 0;
	}
	else if (increase_y < increase_z)
	{
		return 1;
	}
	else
	{
		return 2;
	}
}

glm::vec3 LightAABBCenter(LightAABB aabb)
{
	return glm::vec3((aabb.lowerBound_x + aabb.upperBound_x) / 2, (aabb.lowerBound_y + aabb.upperBound_y) / 2,
		(aabb.lowerBound_z + aabb.upperBound_z) / 2);
}

void LightsBVH::Build()
{

	std::vector<int> light_indices(lights.size());
	for (int i = 0; i < light_indices.size(); i++)
	{
		light_indices[i] = i;
	}
	rootIndex = BuildRecursive(light_indices, 0, light_indices.size());
}

int LightsBVH::BuildRecursive(std::vector<int>& light_indices, int start, int end)
{
	int num_of_objects = end - start;
	if (num_of_objects == 1)
	{
		// One Object
		LightBVHNode node = { bboxes[light_indices[start]], light_indices[start], -1, -1, 1 };
		const int node_index = AddNode(node);
		return node_index;
	}
	else if (num_of_objects > 1)
	{
		LightAABB combined_bounds = bboxes[light_indices[start]];
		for (int i = start + 1; i < end; i++)
		{
			combined_bounds = LightUnion(combined_bounds, bboxes[light_indices[i]]);
		}

		int split_axis = LightSplitAxis(combined_bounds);
		int mid = (start + end) / 2;

		if (num_of_objects == 2)
		{
			// Two Objects
			LightBVHNode left_node = LightBVHNode(bboxes[light_indices[start]], light_indices[start], -1, -1, 1);
			LightBVHNode right_node = LightBVHNode(bboxes[light_indices[start + 1]], light_indices[start + 1], -1, -1, 1);
			const int left_node_index = AddNode(left_node);
			const int right_node_index = AddNode(right_node);

			LightBVHNode parent_node = LightBVHNode(combined_bounds, -1, left_node_index, right_node_index, 0);
			return AddNode(parent_node);
		}
		// General Case
		std::sort(light_indices.begin() + start, light_indices.begin() + end, [&](int a, int b)
			{ return LightAABBCenter(bboxes[a])[split_axis] < LightAABBCenter(bboxes[b])[split_axis]; });

		int left_node_index = BuildRecursive(light_indices, start, mid);
		int right_node_index = BuildRecursive(light_indices, mid, end);

		LightBVHNode parent_node = LightBVHNode(combined_bounds, -1, left_node_index, right_node_index, 0);
		return AddNode(parent_node);
	}
	else
	{
		// No Objects In Range
		return -1;
	}
}

int LightsBVH::AddNode(const LightBVHNode& node) {
	nodes.push_back(node);
	return nodes.size() - 1;
}

void LightsBVH::InsertLight(PointLight l)
{
	lights.push_back(l);
	LightAABB bbox = PointLightToAABB(l);
	bboxes.push_back(bbox);
}