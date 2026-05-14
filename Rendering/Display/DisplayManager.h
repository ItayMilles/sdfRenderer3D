#pragma once
#include <GLFW/glfw3.h>
#include <string>

class DisplayManager
{
public:
	static GLFWwindow* window;
	static int width;
	static int height;
	static int windowedWidth;
	static int windowedHeight;
	static bool isFullscreen;
	static char* title;

	static void CreateWindow(int _width, int _height, char* _title, bool _isFullscreen);

	static void CloseWindow();
};

