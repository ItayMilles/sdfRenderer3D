#include "Noise.h"
#include <glm/trigonometric.hpp>
#include <math.h>
#include <glm/geometric.hpp>
#include <glm/fwd.hpp>

float Hash2(float a, float b)
{
	double temp;
	return (float)std::modf(glm::sin(glm::dot(glm::vec2(a, b), glm::vec2(12.9898f, 78.233f))) * 43758.5453f, &temp);
}
