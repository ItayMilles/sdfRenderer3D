#pragma once
#include "../Cameras/Camera.h"

glm::mat4 GenerateRandomRotationMatrix3x3();

void LoadRayMarchingUniforms(ComputeShader computeShader, Camera cam, int root_index, int max_num_of_objects, int numOfNodes,
							int light_root_index, int max_num_of_lights, int num_of_dir_lights);
void LoadRayMarching2Uniforms(ComputeShader computeShader, Camera cam, glm::vec2 terrianSize, unsigned int vectorSize);
void LoadVoxelsMapUniforms(ComputeShader computeShader, unsigned int vectorSize, glm::vec2 terrianSize);
void LoadCapsulesBufferUniforms(ComputeShader computeShader);
void LoadScreenUniforms(Shader computeShader);
void LoadTerrainUniforms(ComputeShader computeShader, unsigned int vectorSize, unsigned int terrainSize);
void LoadFXAAUniforms(ComputeShader computeShader);
void LoadBloomUniforms(ComputeShader computeShader);
void LoadGenRaysUniforms(ComputeShader computeShader, int root_index, int max_num_of_objects, int numOfNodes);
void LoadUpdateProbesUniforms(ComputeShader computeShader, bool is_irradiance);
void LoadSampleLightingUniforms(ComputeShader computeShader, Camera cam);
void LoadProbeOffsetUniforms(ComputeShader computeShader, bool& is_first_frame);
