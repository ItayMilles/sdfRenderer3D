#pragma once
#include <glad/glad.h>

class RenderTexture3D
{
public:
	GLuint texture;
	int width;
	int height;
	int depth;

	RenderTexture3D(int _textureUint, int w, int h, int d);
	RenderTexture3D() = default;
	void SetWidthHeightDepth(int w, int h, int d);
	void Bind(GLuint binding);
};

