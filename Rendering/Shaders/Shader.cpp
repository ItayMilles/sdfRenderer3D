#include "Shader.h"
#include <fstream>
#include <string>
#include <sstream>
#include <iostream>
#include <glad/glad.h>
#include "../Display/DisplayManager.h"
#include "../Cameras/Camera.h"
#include <GLSL_Shader_Include/Shadinclude.hpp>

std::string ReadFileText(std::string file_address)
{
	std::ifstream f(file_address);
	std::string outputstring;

	if (f.is_open())
	{
		std::ostringstream ss;
		ss << f.rdbuf();
		outputstring = ss.str();
	}
	f.close();
	return outputstring;
}

Shader::Shader(std::string vertex_code_adrress, std::string fragment_code_adrress)
{
	std::string vertex_code_content = Shadinclude::load(vertex_code_adrress, "#include");
	
	std::string fragment_code_content = Shadinclude::load(fragment_code_adrress, "#include");

	int vertex_code_length = vertex_code_content.length() + 1;
	char* vertex_char_array = new char[vertex_code_length];
	strcpy_s(vertex_char_array, vertex_code_length, vertex_code_content.c_str());

	int fragment_code_length = fragment_code_content.length() + 1;
	char* fragment_char_array = new char[fragment_code_length];
	strcpy_s(fragment_char_array, fragment_code_length, fragment_code_content.c_str());

	vertex_code = vertex_char_array;
	fragment_code = fragment_char_array;

	vao = 0;
	vbo = 0;
	shaderProgram = 0;
}

void Shader::DrawScreenQuad()
{
	glBindVertexArray(vao);
	glDrawArrays(GL_TRIANGLES, 0, 6);
	glBindVertexArray(0);
}

void Shader::LoadScreenQuad()
{
	// Create VBO and VAO
	glGenVertexArrays(1, &vao);
	glGenBuffers(1, &vbo);

	// bind VBO and VAO
	glBindVertexArray(vao);
	glBindBuffer(GL_ARRAY_BUFFER, vbo);

	float vertices[] =
	{
		-1.0f, 1.0, // top left
		1.0, 1.0,// top right
		-1.0, -1.0, // bottom left

		1.0, 1.0,// top right
		1.0, -1.0, // bottom right
		-1.0, -1.0, // bottom left
	};
	
	// set vertex array data
	glBufferData(GL_ARRAY_BUFFER, sizeof(vertices), vertices, GL_STATIC_DRAW);
	glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, sizeof(float) * 2, (void*)0);
	glEnableVertexAttribArray(0);

	// unbind VAO and VBO
	glBindVertexArray(0);
	glBindBuffer(GL_ARRAY_BUFFER, 0);
}

void Shader::LoadShader()
{
	unsigned int vs;
	unsigned int fs;

	// Compile the vertex shader
	vs = glCreateShader(GL_VERTEX_SHADER);
	glShaderSource(vs, 1, &vertex_code, NULL);
	glCompileShader(vs);

	int  success;
	char infoLog[512];
	glGetShaderiv(vs, GL_COMPILE_STATUS, &success);

	if (!success)
	{
		glGetShaderInfoLog(vs, 512, NULL, infoLog);
		std::cout << "ERROR::SHADER::VERTEX::COMPILATION_FAILED\n" << infoLog << std::endl;
	}

	// Compile the fragemnt shader
	fs = glCreateShader(GL_FRAGMENT_SHADER);
	glShaderSource(fs, 1, &fragment_code, NULL);
	glCompileShader(fs);

	glGetShaderiv(fs, GL_COMPILE_STATUS, &success);

	if (!success)
	{
		glGetShaderInfoLog(fs, 512, NULL, infoLog);
		std::cout << "ERROR::SHADER::FRAGMENT::COMPILATION_FAILED\n" << infoLog << std::endl;
	}

	// Create the shader program
	shaderProgram = glCreateProgram();

	// Attach vertex and fragment shaders to the program
	glAttachShader(shaderProgram, vs);
	glAttachShader(shaderProgram, fs);

	// link program
	glLinkProgram(shaderProgram);

	// Delete shaders
	glDetachShader(shaderProgram, vs);
	glDetachShader(shaderProgram, fs);
	glDeleteShader(vs);
	glDeleteShader(fs);
}

void Shader::Use()
{
	glUseProgram(shaderProgram);
}

void Shader::SetInt(GLchar* varName, GLint value)
{
	glUniform1i(glGetUniformLocation(shaderProgram, varName), value);
}
void Shader::SetFloat(GLchar* varName, GLfloat value)
{
	glUniform1f(glGetUniformLocation(shaderProgram, varName), value);
}
void Shader::SetVec2(GLchar* varName, GLfloat x, GLfloat y)
{
	glUniform2f(glGetUniformLocation(shaderProgram, varName), x, y);
}
void Shader::SetVec3(GLchar* varName, GLfloat x, GLfloat y, GLfloat z)
{
	glUniform3f(glGetUniformLocation(shaderProgram, varName), x, y, z);
}
void Shader::SetVec4(GLchar* varName, GLfloat x, GLfloat y, GLfloat z, GLfloat w)
{
	glUniform4f(glGetUniformLocation(shaderProgram, varName), x, y, z, w);
}
void Shader::SetMatrix4x4(GLchar* varName, glm::mat4x4 mat)
{
	glUniformMatrix4fv(glGetUniformLocation(shaderProgram, varName), 1, GL_FALSE, &mat[0][0]);
}

