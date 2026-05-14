#include "Mouse.h"
#include "../Rendering/Display/DisplayManager.h"
#include "../GameLoop/GameTime.h"

const float pi180 = 0.01735f;

Mouse::Mouse(float _sensitivity, Camera *_cam)
{
	sensitivity = _sensitivity;
	cam = _cam;
    isCursorVisible = true;
}

void Mouse::UpdateCameraRotation()
{
    if (glfwGetKey(DisplayManager::window, GLFW_KEY_P) == GLFW_PRESS
        && timeUntillCursorPressed < GameTime::TotalElapsedSeconds - 0.15f)
    {
        if (isCursorVisible)
        {
            glfwSetInputMode(DisplayManager::window, GLFW_CURSOR, GLFW_CURSOR_DISABLED);
        }
        else
        {
            glfwSetInputMode(DisplayManager::window, GLFW_CURSOR, GLFW_CURSOR_NORMAL);
        }
        isCursorVisible = !isCursorVisible;
        timeUntillCursorPressed = GameTime::TotalElapsedSeconds;
    }
    double xpos;
    double ypos;
    glfwGetCursorPos(DisplayManager::window, &xpos, &ypos);
    if (isCursorVisible)
    {
        return;
    }
    if (firstMousePos)
    {
        lastX = xpos;
        lastY = ypos;
        firstMousePos = false;
    }

    double xoffset = xpos - lastX;
    double yoffset = lastY - ypos;
    lastX = xpos;
    lastY = ypos;

    xoffset *= sensitivity;
    yoffset *= sensitivity;

    float yaw = cam->yaw + pi180 * (float)xoffset;
    float pitch = cam->pitch - pi180 * (float)yoffset;

    pitch = glm::clamp(pitch, -1.57f, 1.57f);

    cam->SetRotation(yaw, pitch);
}
