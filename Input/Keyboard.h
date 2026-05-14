#pragma once
#include "../Rendering/Cameras/Camera.h"
class Keyboard
{
public:
	float speed;
	Camera *cam;

	Keyboard(float _speed, Camera *_cam);

	void UpdateCameraPosition();
	void CheckExit();
	void ShowFPS();
	void ShowPos();
};

