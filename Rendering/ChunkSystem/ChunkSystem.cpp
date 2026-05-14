#include "ChunkSystem.h"

ChunkSystem::ChunkSystem(int _width, int _height, int _range, ComputeShader* _compute_shader, int _binding,
	int _texture_range_start)
{	
	width = _width;
	height = _height;

	range = _range;
	compute_shader = _compute_shader;
	binding = _binding;

	texture_index = _texture_range_start;

	num_of_chunks = 1;
	for (int i = 1; i < range; i++)
	{
		num_of_chunks += 8 * num_of_chunks;
	}

	texture_array = new RenderTextureArray(texture_index, width, height, num_of_chunks);
}

void ChunkSystem::LoadChunks()
{

}
