#include "RenderTexture2D.h"
#include <glad/glad.h>
#include <cstddef>

RenderTexture2D::RenderTexture2D(int _textureUint, int w, int h, bool isMipmap, int _format)
{
	glGenTextures(1, &texture);
	width = w;
	height = h;
	glActiveTexture(GL_TEXTURE0 + _textureUint);
	glBindTexture(GL_TEXTURE_2D, texture);

	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
	if (isMipmap) { glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR_MIPMAP_LINEAR); }
	else { glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR); }
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
	glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
	format = _format;
	if (format == 0)
	{
		glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA32F, width, height, 0, GL_RGBA,
			GL_FLOAT, NULL);
	}
	else
	{
		glTexImage2D(GL_TEXTURE_2D, 0, GL_R32F, width, height, 0, GL_RED,
			GL_FLOAT, NULL);
	}

	glActiveTexture(GL_TEXTURE0);
	glBindTexture(GL_TEXTURE_2D, 0);
}

void RenderTexture2D::SetWidthHeight(int w, int h)
{
	width = w;
	height = h;
}

void RenderTexture2D::Bind(GLuint binding)
{
	if (format == 0)
	{
		glBindImageTexture(binding, texture, 0, GL_FALSE, 0, GL_READ_WRITE, GL_RGBA32F);
	}
	else
	{
		glBindImageTexture(binding, texture, 0, GL_FALSE, 0, GL_READ_WRITE, GL_R32F);
	}
}

void RenderTexture2D::GenerateMip()
{
	glBindTexture(GL_TEXTURE_2D, texture);
	glGenerateMipmap(GL_TEXTURE_2D);
	glBindTexture(GL_TEXTURE_2D, 0);
}

