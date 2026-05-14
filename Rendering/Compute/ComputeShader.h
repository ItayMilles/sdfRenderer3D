#pragma once
#include <string>
#include <glad/glad.h>
#include "../Textures/RenderTexture2D.h"
#include <glm/ext/matrix_float4x4.hpp>

class ComputeShader
{
public:
	GLuint compute;
	GLuint programId;
	GLuint texture;

	GLchar* computeCode;

	ComputeShader(std::string path);

	void LoadShader();
	void Use();
	void Dispatch(GLuint d1, GLuint d2, GLuint d3, GLuint MemoryBarrier);

	void SetInt(GLchar* varName, GLint value);
	void SetFloat(GLchar* varName, GLfloat value);
	void SetVec2(GLchar* varName, GLfloat, GLfloat y);
	void SetVec3(GLchar* varName, GLfloat x, GLfloat y, GLfloat z);
	void SetVec4(GLchar* varName, GLfloat x, GLfloat y, GLfloat z, GLfloat w);
	void SetMatrix4x4(GLchar* varName, glm::mat4x4 mat);
	void SetUint(GLchar* varName, unsigned int value);
	void SetIvec2(GLchar* varName, GLint x, GLint y);
	void SetIvec3(GLchar* varName, GLint x, GLint y, GLint z);
};

