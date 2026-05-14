#pragma once
#include "../Rendering/Cameras/Camera.h"
#include <GLFW/glfw3.h>
class Mouse
{
public:
    float sensitivity;
    bool isCursorVisible;
    bool firstMousePos;
    double lastX;
    double lastY;
    float timeUntillCursorPressed;
    Camera *cam;

    Mouse(float _sensitivity, Camera *_cam);

    void UpdateCameraRotation();

};

