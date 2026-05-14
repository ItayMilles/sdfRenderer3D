#pragma once
#include <glad/glad.h>

class Texture2D
{
public:
	GLuint texture;

	int width;
	int height;
	GLuint textureSlot;
	int channels;
	GLuint channelType;

	Texture2D(GLuint _textureSlot, GLuint _channel_type);
	void LoadTexture(const char* address);
	void CreateEmptyTexture();
	void SetWidthHeight(int w, int h);
};

