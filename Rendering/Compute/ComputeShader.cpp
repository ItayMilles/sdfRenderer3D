#include "ComputeShader.h"
#include <glad/glad.h>
#include <GLSL_Shader_Include/Shadinclude.hpp>

ComputeShader::ComputeShader(std::string path)
{
	std::string compute_code_content = Shadinclude::load(path, "#include");

	int compute_code_length = compute_code_content.length() + 1;
	char* compute_char_array = new char[compute_code_length];
	strcpy_s(compute_char_array, compute_code_length, compute_code_content.c_str());

	computeCode = compute_char_array;
}

void ComputeShader::LoadShader()
{
	// compute shader
	compute = glCreateShader(GL_COMPUTE_SHADER);
	glShaderSource(compute, 1, &computeCode, NULL);
	glCompileShader(compute);

	// shader Program
	programId = glCreateProgram();
	glAttachShader(programId, compute);
	glLinkProgram(programId);

	int  success;
	char infoLog[512];
	glGetShaderiv(compute, GL_COMPILE_STATUS, &success);

	if (!success)
	{
		glGetShaderInfoLog(compute, 512, NULL, infoLog);
		std::cout << "ERROR::SHADER::COMPUTE::COMPILATION_FAILED\n" << infoLog << std::endl;
	}
}
void ComputeShader::Use()
{
	glUseProgram(programId);
}

void ComputeShader::Dispatch(GLuint d1, GLuint d2, GLuint d3, GLuint MemoryBarrier)
{
	glDispatchCompute(d1, d2, d3);
	glMemoryBarrier(MemoryBarrier);
}

void ComputeShader::SetInt(GLchar* varName, GLint value)
{
	glUniform1i(glGetUniformLocation(programId, varName), value);
}
void ComputeShader::SetFloat(GLchar* varName, GLfloat value)
{
	glUniform1f(glGetUniformLocation(programId, varName), value);
}
void ComputeShader::SetVec2(GLchar* varName, GLfloat x, GLfloat y)
{
	glUniform2f(glGetUniformLocation(programId, varName), x, y);
}
void ComputeShader::SetVec3(GLchar* varName, GLfloat x, GLfloat y, GLfloat z)
{
	glUniform3f(glGetUniformLocation(programId, varName), x, y, z);
}
void ComputeShader::SetVec4(GLchar* varName, GLfloat x, GLfloat y, GLfloat z, GLfloat w)
{
	glUniform4f(glGetUniformLocation(programId, varName), x, y, z, w);
}
void ComputeShader::SetMatrix4x4(GLchar* varName, glm::mat4x4 mat)
{
	glUniformMatrix4fv(glGetUniformLocation(programId, varName), 1, GL_FALSE, &mat[0][0]);
}
void ComputeShader::SetUint(GLchar* varName, unsigned int value)
{
	glUniform1ui(glGetUniformLocation(programId, varName), value);
}
void ComputeShader::SetIvec2(GLchar* varName, GLint x, GLint y)
{
	glUniform2i(glGetUniformLocation(programId, varName), x, y);
}
void ComputeShader::SetIvec3(GLchar* varName, GLint x, GLint y, GLint z)
{
	glUniform3i(glGetUniformLocation(programId, varName), x, y, z);
}