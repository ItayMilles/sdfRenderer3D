#include "RenderTexture3D.h"
#include <glad/glad.h>
#include <cstddef>

RenderTexture3D::RenderTexture3D(int _textureUint, int w, int h, int d)
{
	glGenTextures(1, &texture);
	width = w;
	height = h;
	depth = d;
	glActiveTexture(GL_TEXTURE0 + _textureUint);
	glBindTexture(GL_TEXTURE_3D, texture);

	glTexParameteri(GL_TEXTURE_3D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
	glTexParameteri(GL_TEXTURE_3D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
	glTexParameteri(GL_TEXTURE_3D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
	glTexParameteri(GL_TEXTURE_3D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
	glTexImage3D(GL_TEXTURE_3D, 0, GL_RGBA32F, width, height, depth, 0, GL_RGBA,
		GL_FLOAT, NULL);

	glActiveTexture(GL_TEXTURE0);
	glBindTexture(GL_TEXTURE_3D, 0);
}

void RenderTexture3D::SetWidthHeightDepth(int w, int h, int d)
{
	width = w;
	height = h;
	depth = d;
}

void RenderTexture3D::Bind(GLuint binding)
{
	glBindImageTexture(binding, texture, 0, GL_FALSE, 0, GL_READ_WRITE, GL_RGBA32F);
}

