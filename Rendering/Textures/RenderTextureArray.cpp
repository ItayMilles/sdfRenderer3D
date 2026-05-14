#include "RenderTextureArray.h"
#include <cstddef>

RenderTextureArray::RenderTextureArray(int _textureUnit, int w, int h, int l)
{
	glGenTextures(1, &textureArray);
	width = w;
	height = h;
	length = l;
	glActiveTexture(GL_TEXTURE0 + _textureUnit);
	glBindTexture(GL_TEXTURE_2D_ARRAY, textureArray);

	glTexParameteri(GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
	glTexParameteri(GL_TEXTURE_2D_ARRAY, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
	glTexParameteri(GL_TEXTURE_2D_ARRAY, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
	glTexParameteri(GL_TEXTURE_2D_ARRAY, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
	glTexImage3D(GL_TEXTURE_2D_ARRAY, 0, GL_RGBA32F, width, height, length, 0, GL_RGBA,
		GL_FLOAT, NULL);

	glActiveTexture(GL_TEXTURE0);
	glBindTexture(GL_TEXTURE_2D, 0);
}

void RenderTextureArray::Bind(GLuint binding)
{
	glBindImageTexture(binding, textureArray, 0, GL_TRUE, 0, GL_READ_WRITE, GL_RGBA32F);
}

void RenderTextureArray::SetWidthHeightLength(int w, int h, int l)
{
	width = w;
	height = h;
	length = l;
}
