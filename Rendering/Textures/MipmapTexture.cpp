#include "MipmapTexture.h"
#include <iostream>

void MipmapTexture::Destroy()
{
	for (int i = 0; i < mips.size(); i++)
	{
		glDeleteTextures(1, &mips[i].texture);
		mips[i] = { 0, 0, 0 };
	}
}

MipmapTexture::~MipmapTexture()
{
	Destroy();
}

bool MipmapTexture::Create(int width, int height, int length, int image_binding)
{
	glm::vec2 mip_size = glm::vec2(width, height);
	//mips.resize(length);

	ComputeShader downscale_shader("./Shaders/ComputeShaders/downscale.glsl");
	downscale_shader.LoadShader();

	for (int i = 0; i < length; i++)
	{
		Mip mip;
		mip_size *= 0.5;
		mip.width = (int)(mip_size.x);
		mip.height = (int)(mip_size.y);

		glGenTextures(1, &mip.texture);
		glBindTexture(GL_TEXTURE_2D, mip.texture);
		glActiveTexture(GL_TEXTURE1);

		glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA32F, mip.width, mip.height, 0, GL_RGBA, GL_FLOAT, nullptr);
		glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
		glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
		glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
		glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);

		// TODO: dispatch downscale compute shader
		/*glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA32F, mip.width, mip.height, 0, GL_RGBA,
			GL_FLOAT, NULL);*/
		glBindImageTexture(1, mip.texture, 0, GL_FALSE, 0, GL_READ_WRITE, GL_RGBA32F);

		downscale_shader.Use();
		downscale_shader.SetInt((GLchar*)"image", image_binding);
		downscale_shader.SetVec2((GLchar*)"resolution", (float)mip.width, (float)mip.height);
		downscale_shader.Dispatch(mip.width / 8, mip.height / 8, 1, GL_SHADER_IMAGE_ACCESS_BARRIER_BIT);

		image_binding = 1;

		mips.push_back(mip);
	}

	glBindTexture(GL_TEXTURE_2D, 0);
	return true;
}

void MipmapTexture::Bind(int binding, int mip_index)
{
	Mip mip = mips[mip_index];
	glActiveTexture(GL_TEXTURE0 + binding);
	glBindTexture(GL_TEXTURE_2D, mip.texture);

	glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA32F, mip.width, mip.height, 0, GL_RGBA,
		GL_FLOAT, NULL);

	glActiveTexture(GL_TEXTURE0);
	glBindTexture(GL_TEXTURE_2D, 0);
}