#pragma once
#include <glad/glad.h>

class RenderTexture2D
{
public:
	GLuint texture;
	int width;
	int height;
	int format;

	RenderTexture2D(int _textureUint, int w, int h, bool isMipmap, int format = 0);
	RenderTexture2D() = default;
	void SetWidthHeight(int w, int h);
	void Bind(GLuint binding);
	void GenerateMip();
};

