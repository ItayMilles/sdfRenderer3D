#pragma once
#include "../Textures/Texture2D.h"
#include <glad/glad.h>
class FrameBuffer
{
public:
	GLuint fbo;

	FrameBuffer();
	void AttachTexture2D(Texture2D texture);
	bool IsCompleted();
	void Disable();
	void Delete();
};

