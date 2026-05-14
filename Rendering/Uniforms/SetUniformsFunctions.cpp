#include "../Cameras/Camera.h"
#include <glad/glad.h>
#include "../Display/DisplayManager.h"
#include "../Compute/ComputeShader.h"
#include "../Shaders/Shader.h"
#include "../../GameLoop/GameTime.h"
#include "SetUniformsFunctions.h"
#include <glm/gtc/random.hpp>
#include <glm/gtc/quaternion.hpp>

void LoadRayMarchingUniforms(ComputeShader computeShader, Camera cam, int root_index, int max_num_of_objects, int numOfNodes,
							 int light_root_index, int max_num_of_lights, int num_of_dir_lights)
{
	computeShader.SetInt((GLchar*)"floorTexture", 8);
	computeShader.SetInt((GLchar*)"greenMarbleTexture", 9);
	computeShader.SetInt((GLchar*)"blueMarbleTexture", 10);
	computeShader.SetInt((GLchar*)"groundTexture", 11);

	computeShader.SetInt((GLchar*)"skybox1", 12);

	computeShader.SetIvec2((GLchar*)"resultion", DisplayManager::width, DisplayManager::height);
	computeShader.SetFloat((GLchar*)"time", GameTime::TotalElapsedSeconds);

	computeShader.SetVec3((GLchar*)"_ro", cam.pos.x, cam.pos.y, cam.pos.z);
	computeShader.SetMatrix4x4((GLchar*)"cameraToWorldMatrix", cam.CameraToWorldMatrix);
	computeShader.SetFloat((GLchar*)"scale", cam.scale);
	computeShader.SetFloat((GLchar*)"aspect_ratio", (float)DisplayManager::width / (float)DisplayManager::height);

	computeShader.SetInt((GLchar*)"rootIndex", root_index);
	computeShader.SetInt((GLchar*)"maxNumOfObjectsNearRay", max_num_of_objects);
	computeShader.SetInt((GLchar*)"numOfNodes", numOfNodes);

	computeShader.SetInt((GLchar*)"lightRootIndex", light_root_index);
	computeShader.SetInt((GLchar*)"maxNumOfLightsInRange", max_num_of_lights);

	computeShader.SetInt((GLchar*)"numOfDirLights", num_of_dir_lights);

	computeShader.SetInt((GLchar*)"terrianTexture", 1);
	computeShader.SetVec2((GLchar*)"terrianTextureResolution", 10000, 10000);

	computeShader.SetFloat((GLchar*)"aoParameter", 0.8f);

	computeShader.SetFloat((GLchar*)"terrianMipmapParameter", 0.25f);
}

void LoadRayMarching2Uniforms(ComputeShader computeShader, Camera cam, glm::vec2 terrianSize, unsigned int vectorSize)
{
	computeShader.SetVec3((GLchar*)"_ro", cam.pos.x, cam.pos.y, cam.pos.z);
	computeShader.SetMatrix4x4((GLchar*)"cameraToWorldMatrix", cam.CameraToWorldMatrix);
	computeShader.SetFloat((GLchar*)"scale", cam.scale);
	computeShader.SetFloat((GLchar*)"aspect_ratio", (float)DisplayManager::width / (float)DisplayManager::height);

	computeShader.SetFloat((GLchar*)"time", GameTime::TotalElapsedSeconds);


	computeShader.SetVec3((GLchar*)"voxelMapSize", 96.0f, 96.0f, 96.0f);
	computeShader.SetVec2((GLchar*)"terrianMapSize", terrianSize.x, terrianSize.y);
	computeShader.SetInt((GLchar*)"terrianTexture", 2);
	computeShader.SetUint((GLchar*)"numOfShapes", vectorSize);

	computeShader.SetInt((GLchar*)"floorTexture", 7);
	computeShader.SetInt((GLchar*)"greenMarbleTexture", 8);
	computeShader.SetInt((GLchar*)"blueMarbleTexture", 9);
	computeShader.SetInt((GLchar*)"groundTexture", 10);
	computeShader.SetInt((GLchar*)"skybox1", 6);
}

void LoadVoxelsMapUniforms(ComputeShader computeShader, unsigned int vectorSize, glm::vec2 terrianSize)
{
	computeShader.SetVec3((GLchar*)"mapSize", 96, 96, 96);
	computeShader.SetFloat((GLchar*)"voxelSize", 1.0f);
	computeShader.SetInt((GLchar*)"terrianTexture", 2);

	computeShader.SetVec2((GLchar*)"terrianMapSize", terrianSize.x, terrianSize.y);
	computeShader.SetUint((GLchar*)"numOfShapes", vectorSize);
}

void LoadCapsulesBufferUniforms(ComputeShader computeShader)
{
	computeShader.SetVec2((GLchar*)"mapSize", 96, 96);
	computeShader.SetFloat((GLchar*)"time", GameTime::TotalElapsedSeconds);
}

void LoadScreenUniforms(Shader shader)
{
	shader.SetInt((GLchar*)"imageTexture", 3);
	shader.SetInt((GLchar*)"upsampledTexture", 2);
	shader.SetVec2((GLchar*)"_resolution", (float)DisplayManager::width, (float)DisplayManager::height);
}

void LoadTerrainUniforms(ComputeShader computeShader, unsigned int vectorSize, unsigned int terrainSize)
{
	computeShader.SetInt((GLchar*)"numOfShapes", vectorSize);
	computeShader.SetInt((GLchar*)"terrainSize", terrainSize);
}

void LoadFXAAUniforms(ComputeShader computeShader)
{
	computeShader.SetInt((GLchar*)"image", 2);
	computeShader.SetVec2((GLchar*)"resolution", (float)DisplayManager::width, (float)DisplayManager::height);
	computeShader.SetFloat((GLchar*)"reduceMul", 0.125f);
	computeShader.SetFloat((GLchar*)"reduceMin", 0.0078f);
	computeShader.SetFloat((GLchar*)"spanMax", 8.0f);
}

void LoadBloomUniforms(ComputeShader computeShader)
{
	computeShader.SetInt((GLchar*)"image", 3);
	computeShader.SetInt((GLchar*)"bloomTexture", 4);
	computeShader.SetVec2((GLchar*)"resolution", (float)DisplayManager::width, (float)DisplayManager::height);
}

glm::mat4 GenerateRandomRotationMatrix3x3()
{
	// Generate a random rotation quaternion
	glm::quat rotationQuat = glm::quat(glm::vec3(
		glm::radians(glm::linearRand(0.0f, 180.0f)), // Random pitch angle in radians
		glm::radians(glm::linearRand(0.0f, 180.0f)), // Random yaw angle in radians
		glm::radians(glm::linearRand(0.0f, 180.0f))  // Random roll angle in radians
	));

	// Convert quaternion to rotation matrix
	glm::mat4 rotationMatrix = glm::mat4_cast(rotationQuat);
	return rotationMatrix;
}

void LoadGenRaysUniforms(ComputeShader computeShader, int root_index, int max_num_of_objects, int numOfNodes)
{
	computeShader.SetVec3((GLchar*)"probe_count", 2.0f, 3.0f, 4.0f);
	computeShader.SetInt((GLchar*)"offsets_texture", 7);
	computeShader.SetVec3((GLchar*)"probe_grid_position", 0.0f, 10.0f, 0.0f);
	computeShader.SetVec3((GLchar*)"probe_spacing", 1.0f, 1.0f, 1.0f);
	computeShader.SetInt((GLchar*)"probe_rays", 128);
	computeShader.SetMatrix4x4((GLchar*)"random_rotation", GenerateRandomRotationMatrix3x3());

	computeShader.SetInt((GLchar*)"rootIndex", root_index);
	computeShader.SetInt((GLchar*)"maxNumOfObjectsNearRay", max_num_of_objects);
	computeShader.SetInt((GLchar*)"numOfNodes", numOfNodes);
	computeShader.SetIvec2((GLchar*)"resultion", 128, 24);
	computeShader.SetInt((GLchar*)"terrianTexture", 1);
	computeShader.SetVec2((GLchar*)"terrianTextureResolution", 10000, 10000);
}

void LoadUpdateProbesUniforms(ComputeShader computeShader, bool is_irradiance)
{
	computeShader.SetInt((GLchar*)"raddiance_texture", 3);
	computeShader.SetInt((GLchar*)"is_irradiance", int(is_irradiance));
	computeShader.SetInt((GLchar*)"irradiance_texture", 4);
	computeShader.SetInt((GLchar*)"visibility_texture", 5);

	computeShader.SetVec2((GLchar*)"irradiance_resolution", 64.0f, 96.0f);
	computeShader.SetVec2((GLchar*)"visibility_resolution", 64.0f, 96.0f);

	computeShader.SetInt((GLchar*)"irradiance_side_length", 32);
	computeShader.SetInt((GLchar*)"visibility_side_length", 32);
	
	computeShader.SetInt((GLchar*)"probe_rays", 128);
	computeShader.SetMatrix4x4((GLchar*)"random_rotation", GenerateRandomRotationMatrix3x3());
	computeShader.SetFloat((GLchar*)"hysteresis", 0.25f);
}

void LoadSampleLightingUniforms(ComputeShader computeShader, Camera cam)
{
	computeShader.SetInt((GLchar*)"point_texture", 7);
	computeShader.SetInt((GLchar*)"normal_texture", 6);
	computeShader.SetInt((GLchar*)"albedo_depth_texture", 2);

	computeShader.SetInt((GLchar*)"irradiance_texture", 4);
	computeShader.SetInt((GLchar*)"visibility_texture", 5);

	computeShader.SetInt((GLchar*)"irradiance_texture_width", 48);
	computeShader.SetInt((GLchar*)"irradiance_texture_height", 32);
	computeShader.SetInt((GLchar*)"visibility_texture_width", 48);
	computeShader.SetInt((GLchar*)"visibility_texture_height", 32);

	computeShader.SetInt((GLchar*)"irradiance_side_length", 6);
	computeShader.SetInt((GLchar*)"visibility_side_length", 6);

	computeShader.SetInt((GLchar*)"probe_offset_texture", 7);

	const glm::vec3 cam_pos = cam.pos;
	computeShader.SetVec3((GLchar*)"camera_pos", cam_pos.x, cam_pos.y, cam_pos.z);

	computeShader.SetFloat((GLchar*)"shadow_bias", 0.0025f);
	computeShader.SetIvec3((GLchar*)"probe_counts", 3.0f, 2.0f, 4.0f);
	computeShader.SetVec3((GLchar*)"probe_spacing", 1.0f, 1.0f, 2.0f);
	computeShader.SetVec3((GLchar*)"probe_grid_position", 0.0f, 0.0f, 0.0f);
	computeShader.SetVec3((GLchar*)"reciprocal_probe_spacing", 1.0f, 1.0f, 1.0f);
}

void LoadProbeOffsetUniforms(ComputeShader computeShader, bool& is_first_frame)
{
	computeShader.SetVec3((GLchar*)"probe_count", 3.0f, 2.0f, 4.0f);
	computeShader.SetInt((GLchar*)"probe_rays", 128);
	computeShader.SetMatrix4x4((GLchar*)"random_rotation", GenerateRandomRotationMatrix3x3());

	computeShader.SetInt((GLchar*)"raddiance_texture", 3);
	computeShader.SetInt((GLchar*)"offsets_texture", 7);
	computeShader.SetVec3((GLchar*)"probe_spacing", 2.0f, 2.0f, 2.0f);
	computeShader.SetFloat((GLchar*)"max_probe_offset", 0.2*2.0);

	computeShader.SetInt((GLchar*)"is_first_frame", int(is_first_frame));
	is_first_frame = false;
}
