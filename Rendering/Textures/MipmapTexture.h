#pragma once
#include <glm/fwd.hpp>
#include <glm/ext/vector_float2.hpp>
#include <vector>
#include <glad/glad.h>
#include "../Compute/ComputeShader.h"
#include "RenderTexture2D.h"


struct Mip
{
	unsigned int texture;
	int width;
	int height;
};

class MipmapTexture
{
public:

	std::vector<Mip> mips;

	MipmapTexture() {};
	~MipmapTexture();
	bool Create(int width, int height, int length, int image_binding);
	void Destroy();
	void Bind(int binding, int mip_index);

private:

};

