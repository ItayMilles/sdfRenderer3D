#pragma once
#include <glad/glad.h>
#include <vector>
#include <glm/ext/vector_float3.hpp>
#include <glm/ext/vector_float4.hpp>

class StructuredBuffer
{
public:
	GLuint buffer;
	unsigned int length;
	unsigned int componentSize;

	StructuredBuffer(unsigned int _length, unsigned int _componentSize);
	void Bind(GLuint binding, GLenum glDrawType);

	template <typename T>
	void BindData(GLuint binding, const std::vector<T>& vec, GLenum glDrawType);
	//template <typename T>
	//void BindData(GLuint binding, const T arr[], GLenum glDrawType);

};

template <typename T>
void StructuredBuffer::BindData(GLuint binding, const std::vector<T>& vec, GLenum glDrawType)
{
	glBindBuffer(GL_SHADER_STORAGE_BUFFER, buffer);
	glBufferData(GL_SHADER_STORAGE_BUFFER, length * componentSize, (void*)&vec[0], glDrawType);
	glBindBufferBase(GL_SHADER_STORAGE_BUFFER, binding, buffer);
	glBindBuffer(GL_SHADER_STORAGE_BUFFER, 0);
}

