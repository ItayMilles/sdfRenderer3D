#pragma once
#include <glad/glad.h>
class RenderTextureArray
{
public:
	GLuint textureArray;
	int width;
	int height;
	int length;

	RenderTextureArray(int _textureUnit, int w, int h, int l);
	void SetWidthHeightLength(int w, int h, int l);
	void Bind(GLuint binding);
};

