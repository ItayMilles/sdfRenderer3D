#pragma once
#include <string>
#include <glad/glad.h>
#include "../Cameras/Camera.h"

std::string ReadFileText(std::string file_address);

class Shader
{
public:
    GLchar* vertex_code;
    GLchar* fragment_code;
    GLuint shaderProgram;
    GLuint vao;
    GLuint vbo;

    Shader(std::string vertex_code_adrress = "", std::string fragment_code_adrress = "");

    void DrawScreenQuad();
    void LoadScreenQuad();
    void LoadShader();
    void Use();

    void SetInt(GLchar* varName, GLint value);
    void SetFloat(GLchar* varName, GLfloat value);
    void SetVec2(GLchar* varName, GLfloat, GLfloat y);
    void SetVec3(GLchar* varName, GLfloat x, GLfloat y, GLfloat z);
    void SetVec4(GLchar* varName, GLfloat x, GLfloat y, GLfloat z, GLfloat w);
    void SetMatrix4x4(GLchar* varName, glm::mat4x4 mat);

};

