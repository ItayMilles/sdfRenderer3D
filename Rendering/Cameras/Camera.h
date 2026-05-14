#pragma once
#include <glm/glm.hpp>

class Camera
{
public:
	glm::vec3 pos;
	glm::vec3 D;
	glm::vec3 R;
	glm::vec3 U;
	glm::mat4x4 CameraToWorldMatrix;
	float scale;
	float yaw;
	float pitch;

	Camera(float x, float y, float z, float fov, float _yaw, float _pitch);

	void UpdatePos(glm::vec3 new_pos);
	void SetRotation(float _yaw, float _pitch);
	void CalculateScale(float fov);
	void CalculateD();
	void CalculateR();
	void CalculateU();
	void CalculateCameraToWorld();

};

