#pragma once
#include <glad/glad.h>
#include <vector>
#include <string>

class CubeMapTexture
{
public:
	GLuint texture;

	int width;
	int height;
	GLuint textureSlot;
	GLuint channelType;

	CubeMapTexture(GLuint _textureSlot, GLuint _channelType);
	void LoadTexture(std::vector<std::string> faces);
	void CreateEmptyTexture();
	void SetWidthHeight(int w, int h);
};

