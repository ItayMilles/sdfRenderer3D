#include "BVH.h"
#include <glm/common.hpp>
#include <iostream>

AABB Union(AABB a, AABB b)
{
	AABB c;

	c.upperBound_x = glm::max(a.upperBound_x, b.upperBound_x);
	c.upperBound_y = glm::max(a.upperBound_y, b.upperBound_y);
	c.upperBound_z = glm::max(a.upperBound_z, b.upperBound_z);

	c.lowerBound_x = glm::min(a.lowerBound_x, b.lowerBound_x);
	c.lowerBound_y = glm::min(a.lowerBound_y, b.lowerBound_y);
	c.lowerBound_z = glm::min(a.lowerBound_z, b.lowerBound_z);

	return c;
}

float SA(AABB a)
{
	glm::vec3 d = glm::vec3(a.upperBound_x, a.upperBound_y, a.upperBound_z) - 
				  glm::vec3(a.lowerBound_x, a.lowerBound_y, a.lowerBound_z);
	return 2.0f * (d.x * d.y + d.z * d.y + d.z * d.x);
}

AABB GetSphereAABB(Sphere s, glm::vec3 scale)
{
	AABB result = { s.pos_x - s.r - scale.x, s.pos_y - s.r - scale.y, s.pos_z - s.r - scale.z,
					s.pos_x + s.r + scale.x, s.pos_y + s.r + scale.y, s.pos_z + s.r + scale.z };

	return result;
}
AABB GetBoxAABB(Box b, float scale)
{
	scale = 2.0;
	AABB result = { b.pos_x - b.dim_x - scale - b.r, b.pos_y - b.dim_y - scale - b.r, b.pos_z - b.dim_z - scale - b.r,
				   b.pos_x + b.dim_x + scale + b.r, b.pos_y + b.dim_y + scale + b.r, b.pos_z + b.dim_z + scale + b.r };

	return result;
}

AABB GetTerrainAABB(Terrain t, float scale)
{
	const float xz_scale = 1000.0;
	const float y_scale = 0.0;
	AABB result = { -t.width * 0.5f + t.center_x - xz_scale, -t.ampl + t.center_y - y_scale, -t.height * 0.5f + t.center_z - xz_scale,
					 t.width * 0.5f - t.center_x + xz_scale, t.ampl - t.center_y + y_scale, t.height * 0.5f - t.center_z + xz_scale };
	return result;
}

AABB GetFractalAABB(Fractal f)
{
	float size_x = 1.0f / f.size_x, size_y = 1.0f / f.size_y, size_z = 1.0f / f.size_z;
	const float mul = 3.5;
	return { -mul * size_x + f.pos_x, -mul * size_y + f.pos_y , -mul * size_z + f.pos_z,
			mul* size_x + f.pos_x, mul* size_y + f.pos_y , mul* size_z + f.pos_z };
}

AABB GetGemFractalAABB(GemFractal g)
{
	AABB result = { g.pos_x - 10.0f, g.pos_y - 10.0f, g.pos_z - 10.0f,
				   g.pos_x + 10.0f, g.pos_y + 10.0f, g.pos_x + 10.0f };
	return result;
}

//AABB GetFractalAABB(Fractal f)
//{
//	glm::vec3 min = glm::vec3(-3.0f, -3.0f, -3.0f);
//	glm::vec3 max = glm::vec3(3.0f, 3.0f, 3.0f);
//
//	min = min - glm::vec3(f.pos_x, f.pos_y, f.pos_z);
//	min = min * glm::vec3(f.size_x, f.size_y, f.size_z);
//
//	for (int i = 0; i < f.itr; i++)
//	{
//		min = glm::abs(min);
//		rotZ(min, f.angle_z);
//		mengerFold(min);
//		rotX(min, f.angle_x);
//		min = min * f.scale;
//		min = min + glm::vec3(f.offset_x, f.offset_y, f.offset_z);
//	}
//
//	max = max - glm::vec3(f.pos_x, f.pos_y, f.pos_z);
//	max = max * glm::vec3(f.size_x, f.size_y, f.size_z);
//
//	for (int i = 0; i < f.itr; i++)
//	{
//		max = glm::abs(max);
//		rotZ(max, f.angle_z);
//		mengerFold(max);
//		rotX(max, f.angle_x);
//		max = max * f.scale;
//		max = max + glm::vec3(f.offset_x, f.offset_y, f.offset_z);
//	}
//
//	float scale_factor = 0.0f;
//	return { min.x + scale_factor, min.y + scale_factor, min.z + scale_factor,
//			max.x - scale_factor, max.y - scale_factor, max.z - scale_factor };
//}

int SplitAxis(AABB aabb)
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

glm::vec3 AABBCenter(AABB aabb)
{
	return glm::vec3((aabb.lowerBound_x + aabb.upperBound_x) / 2, (aabb.lowerBound_y + aabb.upperBound_y) / 2,
		(aabb.lowerBound_z + aabb.upperBound_z) / 2);
}

void BVH::Clear()
{
	bboxes.clear();
	rootNodes.clear();
	rootIndex = 0;
	nodes.clear();
	primitives.clear();
	spheres.clear();
	boxes.clear();
	fractals.clear();
	terrains.clear();

}

void BVH::Build()
{
	rootNodes.resize(BVHs.size());

	std::vector<int> object_indices(primitives.size());
	for (int i = 0; i < object_indices.size(); i++)
	{
		object_indices[i] = i;
	}
	rootIndex = BuildRecursive(object_indices, 0, object_indices.size());
	
	for (int i = 0; i < BVHs.size(); i++)
	{
		BVH& current_bvh = BVHs[i];
		current_bvh.spheres_offset = spheres.size();
		spheres.insert(spheres.end(), current_bvh.spheres.begin(), current_bvh.spheres.end());
		current_bvh.boxes_offset = boxes.size();
		boxes.insert(boxes.end(), current_bvh.boxes.begin(), current_bvh.boxes.end());
		current_bvh.fractals_offset = fractals.size();
		fractals.insert(fractals.end(), current_bvh.fractals.begin(), current_bvh.fractals.end());
		current_bvh.terrian_offset = terrains.size();
		terrains.insert(terrains.end(), current_bvh.terrains.begin(), current_bvh.terrains.end());
		

		current_bvh.primitives_offset1 = primitives.size();
		primitives.insert(primitives.end(), current_bvh.primitives.begin(), current_bvh.primitives.end());
		current_bvh.primitives_offset2 = primitives.size();

		for (int j = current_bvh.primitives_offset1; j < primitives.size(); j++)
		{
			Primitive& current_prim = primitives[j];
			switch (current_prim.type)
			{
			case 0:
				current_prim.index += current_bvh.spheres_offset; continue;
			case 1:
				current_prim.index += current_bvh.boxes_offset; continue;
			case 2:
				current_prim.index += current_bvh.fractals_offset; continue;
			case 3:
				current_prim.index += current_bvh.terrian_offset; continue;
			}
		}

		const int offsetNodes = nodes.size();
		for (int j = 0; j < current_bvh.nodes.size(); j++)
		{
			BVHNode& current_node = current_bvh.nodes[j];
			if (current_node.isLeaf == 1)
			{
				current_node.objectIndex += current_bvh.primitives_offset1;
			}
			if (current_node.child1 != -1)
			{
				current_node.child1 += offsetNodes;
			}
			if (current_node.child2 != -1)
			{
				current_node.child2 += offsetNodes;
			}
		}
		nodes.insert(nodes.end(), current_bvh.nodes.begin(), current_bvh.nodes.end());


		// here problem
		BVHNode& current_node = nodes[rootNodes[i]];

		if (primitives[current_node.objectIndex].type == 32)
		{
			current_node = nodes[current_bvh.rootIndex + offsetNodes];
		}
	}
}

int BVH::BuildRecursive(std::vector<int>& object_indices, int start, int end)
{
	int num_of_objects = end - start;
	if (num_of_objects == 1)
	{
		// One Object
		BVHNode node = { bboxes[object_indices[start]], object_indices[start], -1, -1, 1 };
		const int node_index = AddNode(node);
		Primitive prim = primitives[node.objectIndex];
		if (prim.type == 32)
		{
			rootNodes[prim.index] = node_index;
		}
		return node_index;
	}
	else if (num_of_objects > 1)
	{
		AABB combined_bounds = bboxes[object_indices[start]];
		for (int i = start + 1; i < end; i++)
		{
			combined_bounds = Union(combined_bounds, bboxes[object_indices[i]]);
		}

		int split_axis = SplitAxis(combined_bounds);
		int mid = (start + end) / 2;

		if (num_of_objects == 2)
		{
			// Two Objects
			BVHNode left_node = BVHNode(bboxes[object_indices[start]], object_indices[start], -1, -1, 1);
			BVHNode right_node = BVHNode(bboxes[object_indices[start + 1]], object_indices[start + 1], -1, -1, 1);
			const int left_node_index = AddNode(left_node);
			const int right_node_index = AddNode(right_node);

			Primitive left_prim = primitives[left_node.objectIndex];
			if (left_prim.type == 32)
			{
				rootNodes[left_prim.index] = left_node_index;
			}
			Primitive right_prim = primitives[right_node.objectIndex];
			if (right_prim.type == 32)
			{
				rootNodes[right_prim.index] = right_node_index;
			}
			
			BVHNode parent_node = BVHNode(combined_bounds, -1, left_node_index, right_node_index, 0);
			return AddNode(parent_node);
		}
		// General Case
		std::sort(object_indices.begin() + start, object_indices.begin() + end, [&](int a, int b)
			{ return AABBCenter(bboxes[a])[split_axis] < AABBCenter(bboxes[b])[split_axis]; });

		int left_node_index = BuildRecursive(object_indices, start, mid);
		int right_node_index = BuildRecursive(object_indices, mid, end);

		BVHNode parent_node = BVHNode(combined_bounds, -1, left_node_index, right_node_index, 0);
		return AddNode(parent_node);
	}
	else
	{
		// No Objects In Range
		return -1;
	}
}

void BVH::CreateBbox(glm::vec3 aabb_scale)
{
	if (bboxes.size() == 0) { return; }
	AABB result = bboxes[0];
	for (int i = 0; i < bboxes.size(); i++)
	{
		AABB& bbox = bboxes[i];
		bbox.lowerBound_x -= aabb_scale.x; bbox.lowerBound_y -= aabb_scale.y; bbox.lowerBound_z -= aabb_scale.z;
		bbox.upperBound_x += aabb_scale.x; bbox.upperBound_y += aabb_scale.y; bbox.upperBound_z += aabb_scale.z;
		result = Union(result, bbox);
	}

	BVH_bbox = result;
}

int BVH::AddNode(const BVHNode& node) {
	nodes.push_back(node);
	return nodes.size() - 1;
}

int BVH::InsertBVH(BVH& bvh, int operation_type)
{
	BVHs.push_back(bvh);
	Primitive prim = { operation_type, 5.0f, 32, BVHs.size() - 1 };
	primitives.push_back(prim);
	bboxes.push_back(bvh.BVH_bbox);
	return primitives.size() - 1;
}

int BVH::InsertSphere(Sphere s, int operation_type, float k, glm::vec3 aabb_scale)
{
	spheres.push_back(s);
	Primitive prim = { operation_type, k, 0, spheres.size() - 1 };
	primitives.push_back(prim); 
	aabb_scale += prim.op_type == 3 ? glm::vec3(prim.k) : glm::vec3(1.5);
	bboxes.push_back(GetSphereAABB(s, aabb_scale));
	return primitives.size() - 1;
}

int BVH::InsertBox(Box b, int operation_type, float k)
{
	boxes.push_back(b);
	Primitive prim = { operation_type, k, 1, boxes.size() - 1 };
	primitives.push_back(prim);
	const float scale = prim.op_type == 3 ? prim.k : 0.0f;
	bboxes.push_back(GetBoxAABB(b, scale));
	return primitives.size() - 1;
}

int BVH::InsertFractal(Fractal f, int operation_type)
{
	fractals.push_back(f);
	Primitive prim = { operation_type, 5.0f, 2, fractals.size() - 1 };
	primitives.push_back(prim);
	const float scale = prim.op_type == 3 ? prim.k : 0.0f;
	bboxes.push_back(GetFractalAABB(f));
	return primitives.size() - 1;
}

int BVH::InsertGemFractal(GemFractal g, int operation_type)
{
	gem_fractals.push_back(g);
	Primitive prim = { operation_type, 5.0, 4, gem_fractals.size() - 1 };
	primitives.push_back(prim);
	bboxes.push_back(GetGemFractalAABB(g));
	return primitives.size() - 1;
}

int BVH::InsertTerrain(Terrain t, int operation_type)
{
	terrains.push_back(t);
	Primitive prim = { operation_type, 5.0f, 3, terrains.size() - 1 };
	primitives.push_back(prim);
	const float scale = prim.op_type == 3 ? prim.k : 0.0f;
	bboxes.push_back(GetTerrainAABB(t, scale));
	return primitives.size() - 1;
}

void BVH::UpdateInside(int index, glm::vec3 pos, glm::bvec3 is_update)
{
	Primitive prim = primitives[index];
	switch (prim.type)
	{
		case 0:
		{
			Sphere& s = spheres[prim.index];
			s.pos_x = is_update.x? s.pos_x + pos.x: pos.x; s.pos_y = is_update.y? s.pos_y + pos.y: pos.y;
			s.pos_z = is_update.z? s.pos_z + pos.z: pos.z;
			return;
		}
		case 1:
		{
			Box& b = boxes[prim.index];
			b.pos_x = is_update.x ? b.pos_x + pos.x : pos.x; b.pos_y = is_update.y ? b.pos_y + pos.y : pos.y;
			b.pos_z = is_update.z ? b.pos_z + pos.z : pos.z;
			return;
		}
		case 2:
		{
			Fractal& f = fractals[prim.index];
			f.pos_x = is_update.x ? f.pos_x + pos.x : pos.x; f.pos_y = is_update.y ? f.pos_y + pos.y : pos.y;
			f.pos_z = is_update.z ? f.pos_z + pos.z : pos.z;
			return;
		}
		case 3:
		{
			Terrain& t = terrains[prim.index];
			t.center_x = is_update.x ? t.center_x + pos.x : pos.x; t.center_y = is_update.y ? t.center_y + pos.y : pos.y;
			t.center_z = is_update.z ? t.center_z + pos.z : pos.z;
			return;
		}
		case 32:
		{
			BVH& bvh = BVHs[prim.index];
			bvh.pos.x = is_update.x ? bvh.pos.x + pos.x : pos.x; bvh.pos.y = is_update.y ? bvh.pos.y + pos.y : pos.y;
			bvh.pos.z = is_update.z ? bvh.pos.z + pos.z : pos.z;
			UpdateSubBVH(bvh);
			return;
		}
	}
}

void BVH::UpdateSubBVH(BVH& bvh)
{
	for (int i = bvh.primitives_offset1; i < bvh.primitives_offset2; i++)
	{
		Primitive current_prim = primitives[i];
		switch (current_prim.type)
		{
		case 0:
		{
			Sphere& new_sphere = spheres[current_prim.index];
			Sphere& original_sphere = bvh.spheres[current_prim.index - bvh.spheres_offset];
			new_sphere.pos_x = original_sphere.pos_x + bvh.pos.x;
			new_sphere.pos_y = original_sphere.pos_y + bvh.pos.y;
			new_sphere.pos_z = original_sphere.pos_z + bvh.pos.z;
			continue;
		}
		case 1:
		{
			Box& new_box = boxes[current_prim.index];
			Box& original_box = bvh.boxes[current_prim.index - bvh.boxes_offset];
			new_box.pos_x = original_box.pos_x + bvh.pos.x;
			new_box.pos_y = original_box.pos_y + bvh.pos.y;
			new_box.pos_z = original_box.pos_z + bvh.pos.z;
			continue;
		}
		case 2:
		{
			Fractal& new_fractal = fractals[current_prim.index];
			Fractal& original_fractal = bvh.fractals[current_prim.index - bvh.fractals_offset];
			new_fractal.pos_x = original_fractal.pos_x + bvh.pos.x;
			new_fractal.pos_y = original_fractal.pos_y + bvh.pos.y;
			new_fractal.pos_z = original_fractal.pos_z + bvh.pos.z;
			continue;
		}
		case 3:
		{
			Terrain& new_terrain = terrains[current_prim.index];
			Terrain& original_terrrain = bvh.terrains[current_prim.index - bvh.terrian_offset];
			new_terrain.center_x = original_terrrain.center_x + bvh.pos.x;
			new_terrain.center_y = original_terrrain.center_y + bvh.pos.y;
			new_terrain.center_z = original_terrrain.center_z + bvh.pos.z;
			continue;
		}
		}
	}
}