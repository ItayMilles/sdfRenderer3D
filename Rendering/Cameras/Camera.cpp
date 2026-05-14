#include "Camera.h"
#include <glm/glm.hpp>

const float pi180 = 0.01745f;

Camera::Camera(float x, float y, float z, float fov, float _yaw, float _pitch)
{
	pos = glm::vec3(x, y, z);
    SetRotation(_yaw, _pitch);
    CalculateScale(fov);
    yaw = 0.0f;
    pitch = 0.0f;
}

void Camera::UpdatePos(glm::vec3 new_pos)
{
    pos = new_pos;
    CalculateD();
    CalculateR();
    CalculateU();
    CalculateCameraToWorld();
}

void Camera::SetRotation(float _yaw, float _pitch)
{
    yaw = _yaw;
    pitch = _pitch;
    CalculateD();
    CalculateR();
    CalculateU();
    CalculateCameraToWorld();
}

void Camera::CalculateScale(float fov)
{
    scale = glm::tan(pi180 * (fov * 0.5f));
}

void Camera::CalculateD()
{
    D = glm::vec3(glm::cos(yaw) * glm::cos(pitch),
        glm::sin(pitch),
        glm::sin(yaw) * glm::cos(pitch));
}

void Camera::CalculateR()
{
    glm::vec3 up = glm::vec3(0.0f, 1.0f, 0.0f);
    R = glm::normalize(glm::cross(up, D));
}

void Camera::CalculateU()
{
    U = -glm::cross(D, R);
}

void Camera::CalculateCameraToWorld()
{
    glm::mat4x4 orientation = glm::mat4x4(R.x, U.x, D.x, 0.0f,
                                          R.y, U.y, D.y, 0.0f,
                                          R.z, U.z, D.z, 0.0f,
                                          0.0f, 0.0f, 0.0f, 1.0f);
    glm::mat4x4 translation = glm::mat4x4(1.0f, 0.0f, 0.0f, 0.0f,
                                          0.0f, 1.0f, 0.0f, 0.0f,
                                          0.0f, 0.0f, 1.0f, 0.0f,
                                          -pos.x, -pos.y, -pos.z, 1.0f);

    CameraToWorldMatrix = orientation * translation;
}

