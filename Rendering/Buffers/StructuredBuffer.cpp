#include "StructuredBuffer.h"
#include <iostream>

StructuredBuffer::StructuredBuffer(unsigned int _length, unsigned int _componentSize)
{
	glGenBuffers(1, &buffer);
	length = _length;
	componentSize = _componentSize;
}

void StructuredBuffer::Bind(GLuint binding, GLenum glDrawType)
{
	glBindBuffer(GL_SHADER_STORAGE_BUFFER, buffer);
	glBufferData(GL_SHADER_STORAGE_BUFFER, length * componentSize, nullptr, glDrawType);
	glBindBufferBase(GL_SHADER_STORAGE_BUFFER, binding, buffer);
	glBindBuffer(GL_SHADER_STORAGE_BUFFER, 0);
}

//template <typename T>
//void StructuredBuffer::BindData(GLuint binding, const T arr[], GLenum glDrawType)
//{
//	glBindBuffer(GL_SHADER_STORAGE_BUFFER, buffer); 
//	glBufferData(GL_SHADER_STORAGE_BUFFER, length * componentSize, arr, glDrawType);
//	glBindBufferBase(GL_SHADER_STORAGE_BUFFER, binding, buffer);
//	glBindBuffer(GL_SHADER_STORAGE_BUFFER, 0);
//}
