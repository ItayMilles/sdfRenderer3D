#include "DisplayManager.h"
#include <glad/glad.h>
#include <GLFW/glfw3.h>
#include <iostream>


GLFWwindow* DisplayManager::window = 0;
int DisplayManager::width = 0;
int DisplayManager::height = 0;
int DisplayManager::windowedWidth = 0;
int DisplayManager::windowedHeight = 0;
char* DisplayManager::title = 0;
bool DisplayManager::isFullscreen = false;


void DisplayManager::CreateWindow(int _width, int _height, char* _title, bool _isFullscreen)
{
	width = _width;
	height = _height;
	title = _title;
	windowedWidth = _width;
	windowedHeight = _height;
	isFullscreen = _isFullscreen;

	if (!glfwInit())
	{
		std::cout << "init failed" << std::endl;
		return;
	}

	glfwWindowHint(GLFW_CONTEXT_VERSION_MAJOR, 4);
	glfwWindowHint(GLFW_CONTEXT_VERSION_MINOR, 3);
	glfwWindowHint(GLFW_OPENGL_PROFILE, GLFW_OPENGL_CORE_PROFILE);
	
	const GLFWvidmode* mode = glfwGetVideoMode(glfwGetPrimaryMonitor());

	if (!isFullscreen)
	{
		glfwWindowHint(GLFW_FOCUSED, GLFW_TRUE);
		glfwWindowHint(GLFW_RESIZABLE, GLFW_FALSE);

		DisplayManager::window = glfwCreateWindow(width, height, title, NULL, NULL);
		if (window == NULL)
		{
			std::cout << "Failed to create GLFW window" << std::endl;
			glfwTerminate();
		}
	}
	else
	{
		width = mode->width;
		height = mode->height;
		DisplayManager::window = glfwCreateWindow(width, height, title, glfwGetPrimaryMonitor(), NULL);
		if (window == NULL)
		{
			std::cout << "Failed to create GLFW window" << std::endl;
			glfwTerminate();
		}
	}

	glfwMakeContextCurrent(window);

	if (!gladLoadGLLoader((GLADloadproc)glfwGetProcAddress))
	{
		std::cout << "Failed to initialize GLAD" << std::endl;
		return;
	}

	glViewport(0, 0, width, height);

}

void DisplayManager::CloseWindow()
{
	glfwDestroyWindow(window);
	glfwTerminate();
}

