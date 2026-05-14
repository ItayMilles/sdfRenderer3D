#include "FrameBuffer.h"
#include <glad/glad.h>
#include <cstddef>
#include <iostream>

FrameBuffer::FrameBuffer()
{
	glGenFramebuffers(1, &fbo);
}

void FrameBuffer::AttachTexture2D(Texture2D texture)
{
	glBindFramebuffer(GL_FRAMEBUFFER, fbo);

	texture.CreateEmptyTexture();
	glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, texture.texture, 0);

	if (!IsCompleted())
		std::cout << "ERROR::FRAMEBUFFER:: Framebuffer is not complete!" << std::endl;
}

bool FrameBuffer::IsCompleted()
{
	return glCheckFramebufferStatus(GL_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE;
}

void FrameBuffer::Disable()
{
	glBindFramebuffer(GL_FRAMEBUFFER, 0);
}

void FrameBuffer::Delete()
{
	glDeleteFramebuffers(1, &fbo);
}

