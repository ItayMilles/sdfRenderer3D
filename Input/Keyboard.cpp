#include "Keyboard.h"
#include "../Rendering/Cameras/Camera.h"
#include <GLFW/glfw3.h>
#include "../Rendering/Display/DisplayManager.h"
#include "../GameLoop/GameTime.h"
#include <iostream>
#include "../GameLoop/Game.h"

Keyboard::Keyboard(float _speed, Camera *_cam)
{
	speed = _speed;
	cam = _cam;
}

void Keyboard::ShowFPS()
{
	if (glfwGetKey(DisplayManager::window, GLFW_KEY_F) == GLFW_PRESS)
	{
		std::cout << "FPS: " << 1.0f / GameTime::DeltaTime << std::endl;
	}
}

void Keyboard::ShowPos()
{
	if (glfwGetKey(DisplayManager::window, GLFW_KEY_G) == GLFW_PRESS)
	{
		std::cout << "POS: (" << cam->pos.x << ", " << cam->pos.y << ", " << cam->pos.z << ")" << std::endl;
	}
}

void Keyboard::CheckExit()
{
	if (glfwGetKey(DisplayManager::window, GLFW_KEY_ESCAPE) == GLFW_PRESS)
	{
		Game::closeWindow = true;
	}
}

void Keyboard::UpdateCameraPosition()
{
	glm::vec3 offset = glm::vec3(0.0f, 0.0f, 0.0f);
	glm::vec3 forward = glm::vec3(cam->D.x, 0.0f, cam->D.z);
	glm::vec3 right = glm::vec3(cam->R.x, 0.0f, cam->R.z);
	//glm::vec3 up = glm::vec3(0, cam->U.y, 0.0f);

	if (glfwGetKey(DisplayManager::window, GLFW_KEY_W) == GLFW_PRESS)
	{
		offset = offset - forward * speed * GameTime::DeltaTime;
	}
	if (glfwGetKey(DisplayManager::window, GLFW_KEY_S) == GLFW_PRESS)
	{
		offset = offset + forward * speed * GameTime::DeltaTime;
	}
	if (glfwGetKey(DisplayManager::window, GLFW_KEY_A) == GLFW_PRESS)
	{
		offset = offset - right * speed * GameTime::DeltaTime;
	}
	if (glfwGetKey(DisplayManager::window, GLFW_KEY_D) == GLFW_PRESS)
	{
		offset = offset + right * speed * GameTime::DeltaTime;
	}
	if (glfwGetKey(DisplayManager::window, GLFW_KEY_LEFT_SHIFT) == GLFW_PRESS)
	{
		offset = offset - glm::vec3(0.0f, speed, 0.0f) * GameTime::DeltaTime;
	}
	if (glfwGetKey(DisplayManager::window, GLFW_KEY_SPACE) == GLFW_PRESS)
	{
		offset = offset + glm::vec3(0.0f, speed, 0.0f) * GameTime::DeltaTime;
	}

	cam->UpdatePos(cam->pos + offset);
}
