#include "Game.h"
#include <string>
#include "../Rendering/Display/DisplayManager.h"
#include "GameTime.h"
#include <iostream>

bool Game::closeWindow = false;

Game::Game(int _width, int _height, std::string _title, bool _isFullscreen)
{
	init_width = _width;
	init_height = _height;
	init_title = _title;
	isFullscreen = _isFullscreen;
}

void Game::Run()
{
	Init();

	int titlelen = init_title.length() + 1;
	char* char_array = new char[titlelen];
	strcpy_s(char_array, titlelen, init_title.c_str());
	DisplayManager::CreateWindow(init_width, init_height, char_array, isFullscreen);

	LoadContent();
	
	while (!glfwWindowShouldClose(DisplayManager::window) && !closeWindow)
	{
		GameTime::DeltaTime = glfwGetTime() - GameTime::TotalElapsedSeconds;
		GameTime::TotalElapsedSeconds = glfwGetTime();

		Update();
		glfwPollEvents();
		Render();

		glfwSwapInterval(0);
	}
	closeWindow = false;
	DisplayManager::CloseWindow();
}
