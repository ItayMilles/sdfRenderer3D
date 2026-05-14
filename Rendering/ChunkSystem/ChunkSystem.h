#pragma once
#include "../Compute/ComputeShader.h"
#include "../Textures/RenderTextureArray.h"
class ChunkSystem
{
private:
	int width;
	int height;
	int range;
	ComputeShader* compute_shader;
	RenderTextureArray* texture_array;
	int binding;
	int texture_index;
	int num_of_chunks;

public:
	ChunkSystem(int _width, int _height, int _range, ComputeShader* _compute_shader, int _binding,
		int _texture_range_start);
	void UpdateChunks();
	void LoadChunks();
};

