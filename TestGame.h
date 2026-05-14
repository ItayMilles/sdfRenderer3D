#pragma once
#include "GameLoop/Game.h"
#include <string>
#include "Rendering/Shaders/Shader.h"
#include "input/Keyboard.h"
#include "input/Mouse.h"
#include "Rendering/Textures/Texture2D.h"
#include "Rendering/Buffers/FrameBuffer.h"
#include "Rendering/Compute/ComputeShader.h"
#include "Rendering/Textures/RenderTexture2D.h"
#include "Rendering/Textures/RenderTextureArray.h"
#include "Rendering/Buffers/StructuredBuffer.h"
#include "Rendering/Object Rendering/BVH.h"
#include "Rendering/Object Rendering/LightsBVH.h"
#include "Rendering/Textures/MipmapTexture.h"

struct Material
{
	float r;
	float g;
	float b;

	float roughness;

	float F0_r;
	float F0_g;
	float F0_b;

	float refractivity;
	float density;
	float IOR;

	float reflectivity;

	int isEmissive;

	Material(glm::vec3 albedo, float roughness, glm::vec3 F0, float refractivity, float density, float IOR, float reflectivity, bool isEmissive)
		: r(albedo.r), g(albedo.g), b(albedo.b), roughness(roughness), F0_r(F0.r), F0_g(F0.g), F0_b(F0.b), reflectivity(reflectivity),
		refractivity(refractivity), density(density), IOR(IOR), isEmissive((int)isEmissive) {}
};

class TestGame: public Game
{
	ComputeShader* raymarchingShader;
	RenderTexture2D* raymarchingTexture;

	RenderTexture2D* normalTexture;
	RenderTexture2D* pointTexture;

	ComputeShader* terrianMapShader;
	RenderTexture2D* terrianMapTexture;

	ComputeShader* FXAAShader;
	RenderTexture2D* FXAATexture;

	MipmapTexture* blooomMipmap;

	ComputeShader* genrayShader;
	RenderTexture2D* radianceTexture;;

	ComputeShader* updateprobesShader;
	RenderTexture2D* irradianceTexture;
	RenderTexture2D* visibilityTexture;

	ComputeShader* samplinglightingShader;
	RenderTexture2D* indirectoutputTexture;

	ComputeShader* probeoffsetShader;
	RenderTexture2D* probeoffsetTexture;

	Shader* screenShader;
	Texture2D* screenTexture;

	Camera* cam;
	Keyboard* keyboard;
	Mouse* mouse;

	BVH* tree;
	LightsBVH* lightsBVHTree;
	StructuredBuffer* treeBuffer;
	StructuredBuffer* primitives;
	StructuredBuffer* spheres;
	StructuredBuffer* boxes;
	StructuredBuffer* fractals;
	StructuredBuffer* gemFractals;
	StructuredBuffer* terrians;
	StructuredBuffer* stack;
	StructuredBuffer* objectsNearRay;
	StructuredBuffer* materials;
	StructuredBuffer* lights;
	StructuredBuffer* lightInRange;
	StructuredBuffer* lightTree;
	StructuredBuffer* dirLightsBuffer;
	int maxNumOfObjects;
	int maxNumOfLights;

	int numOfDirLights;

	int sphere1;
	int bvh1_index;
	int bvh2_index;
	
	bool is_first_frame;

	unsigned int programId;
	unsigned int texture;

public:
	TestGame(int _width, int _height, std::string _title, bool isFullscreen);

	void Init();
	void LoadContent();
	void Update();
	void Render();
};

