#include "TestGame.h"
#include <glad/glad.h>
#include <GLFW/glfw3.h>
#include "Rendering/Display/DisplayManager.h"
#include <string>
#include <iostream>
#include "GameLoop/GameTime.h"
#include "Rendering/Uniforms/SetUniformsFunctions.h"
#include <GLSL_Shader_Include/Shadinclude.hpp>
#include "Rendering/Textures/CubeMapTexture.h"
#include <vector>
#include "Rendering/Noise/Noise.h"

TestGame::TestGame(int _width, int _height, std::string _title, bool isFullscreen) : Game(_width, _height, _title, isFullscreen)
{
	is_first_frame = true;
}

void TestGame::Init()
{
	cam = new Camera(0.0f, 30.0f, 0.0f, 60.0f, 0.0f, 0.0f);
	keyboard = new Keyboard(40.5f, cam);
	mouse = new Mouse(0.4f, cam);

	tree = new BVH();
	glm::vec3 offset = { -1.41f ,-0.22f, -0.77f };
	glm::vec3 size = { 0.9f, 0.9f, 0.9f };
	tree->InsertFractal(Fractal(1.65f, 4.09f, 5.26f, offset, 12, size, { 20.0, 30.0f, 0.0 }, 4), 0);
	tree->InsertFractal(Fractal(1.65f, 4.09f, 5.26f, offset, 12, size, { 0.0, 30.0f, 20.0 }, 3), 0);

	//tree->InsertSphere(Sphere(0.0f, 25.0f, 0.0f, 2.5f, 3));
	//tree->InsertSphere(Sphere(6.0f, 25.0f, 0.0f, 2.5f, 1));
	tree->InsertTerrain(Terrain(480, 480, 18.5f, 40.0f, 0.2f, 0.0f, 0.0f, 0.0f, 0));
	sphere1 = tree->InsertSphere(Sphere(8.0f, 25.0f, 0.0f, 2.0f, 1), 0, 0.0);
	sphere1 = tree->InsertSphere(Sphere(0.0f, 25.0f, 8.0f, 2.0f, 2), 0, 0.0);
	sphere1 = tree->InsertSphere(Sphere(0.0f, 25.0f, 14.0f, 2.0f, 2), 0, 0.0);
	sphere1 = tree->InsertSphere(Sphere(16.0f, 25.0f, 12.0f, 3.2f, 4), 0, 0.0);
	tree->InsertBox(Box(10.0, 35.0, -6.0, 2.0, 5.0, 2.0, 0.3, 3));
	tree->InsertBox(Box(25.0, 35.0, -16.0, 3.0, 7.0, 2.3, 0.05, 2));

	//tree->InsertBox(Box(10.0, 35.0, -6.0, 2.8, 2.8, 2.8, 0.0, 0), 1, 0.0);
	tree->InsertBox(Box(0.0, 35.0, 0.0, 3.0, 3.0, 3.0, 0.0, 5));

	tree->InsertBox(Box(5.0, 35.0, 10.0, 3.0, 0.03, 3.0, 0.0, 5));
	//tree->InsertGemFractal(GemFractal(glm::vec3(32.0f, 35.0f, 32.0f), glm::vec3(1.0f/3.0f), 0.0f, 2, 5));
	sphere1 = tree->InsertSphere(Sphere(18.0f, 35.0f, 24.0f, 3.2f, 6));
	sphere1 = tree->InsertSphere(Sphere(-5.0f, 35.0f, -24.0f, 3.2f, 7));
	//tree->InsertSphere(Sphere(10.0f, 25.0f, 20.0f, 2.5f, 1), 0, 0.0, glm::vec3(0.0));

	//BVH bvh = BVH();
	//bvh.InsertSphere(Sphere(0.0f, 25.0f, 3.5f, 2.5f, 4));
	//bvh.InsertSphere(Sphere(3.5f, 25.0f, 0.0f, 2.5f, 6));
	//bvh.CreateBbox(glm::vec3(10.0f));
	//bvh.Build();

	//BVH bvh2 = BVH();
	//bvh2.InsertSphere(Sphere(0.0f, 25.0f, 11.5f, 2.5f, 4));
	//bvh2.InsertSphere(Sphere(3.5f, 25.0f, 8.0f, 2.5f, 6));
	//bvh2.CreateBbox(glm::vec3(0.0f, 15.0f, 0.0f));
	//bvh2.Build();

	//bvh1_index = tree->InsertBVH(bvh);
	//bvh2_index = tree->InsertBVH(bvh2);

	tree->Build();
	maxNumOfObjects = tree->primitives.size();


	lightsBVHTree = new LightsBVH();
	//lightsBVHTree->InsertLight(PointLight(glm::vec3(20.0f, 50.0f, 20.0f), glm::vec3(0.4, 0.6, 0.8), 120.0f));
	//lightsBVHTree->InsertLight(PointLight(glm::vec3(60.0f, 65.0f, 60.0f), glm::vec3(0.3, 0.0, 0.4), 120.0f));
	lightsBVHTree->InsertLight(PointLight(glm::vec3(0.0f, 70.0f, 0.0f), glm::vec3(1.0f, 1.0f, 1.0f), 120.0f));
	//lightsBVHTree->InsertLight(Light(glm::vec3(100.0f, 65.0f, 100.0f), glm::vec3(0.4, 0.0, 0.1), 120.0f));
	lightsBVHTree->Build();
	maxNumOfLights = lightsBVHTree->lights.size();
}

void TestGame::LoadContent()
{
	// Textures
	Texture2D floorTexture(GL_TEXTURE8, GL_RGB);
	floorTexture.LoadTexture("./Rendering/Textures/textures_files/floor1.png");
	Texture2D greenMarbelTexture(GL_TEXTURE9, GL_RGB);
	greenMarbelTexture.LoadTexture("./Rendering/Textures/textures_files/green_marble.png");
	Texture2D blueMarbelTexture(GL_TEXTURE10, GL_RGB);
	blueMarbelTexture.LoadTexture("./Rendering/Textures/textures_files/blue_marble.png");
	Texture2D groundTexture(GL_TEXTURE11, GL_RGB);
	groundTexture.LoadTexture("./Rendering/Textures/textures_files/ground1.png");

	// Cube Map
	CubeMapTexture cubeMap(GL_TEXTURE12, GL_RGB);
	std::vector<std::string> faces
	{
		"./Rendering/Textures/textures_files/CubeMaps/skybox1/right.jpg",
		"./Rendering/Textures/textures_files/CubeMaps/skybox1/left.jpg",
		"./Rendering/Textures/textures_files/CubeMaps/skybox1/bottom.jpg",
		"./Rendering/Textures/textures_files/CubeMaps/skybox1/top.jpg",
		"./Rendering/Textures/textures_files/CubeMaps/skybox1/front.jpg",
		"./Rendering/Textures/textures_files/CubeMaps/skybox1/back.jpg"
	};
	cubeMap.LoadTexture(faces);
	// Screen Shader
	screenShader = new Shader("./Shaders/vertex_shader.glsl",
		"./Shaders/screen_shader.glsl");
	screenShader->LoadShader();
	screenShader->LoadScreenQuad();

	std::vector<Material> mats = { Material(glm::vec3(0.9, 0.2, 0.1), 0.8f, glm::vec3(0.02), 0.0f, 0.0f, 0.0f, 0.0f, false),
				Material(glm::vec3(0.5), 0.4f, glm::vec3(0.04), 0.0f, 0.0f, 0.0f, 0.0f, false),
				Material(glm::vec3(0.6), 0.2f, glm::vec3(0.6), 0.0f, 0.0f, 0.0f, 0.8f, false),
				Material(glm::vec3(1.0, 0.843, 0.0), 0.1f, glm::vec3(0.97f, 0.97f, 0.88f), 0.0f, 0.0f, 0.0f, 1.2f, false),
				Material(3.0f*glm::vec3(0.862f, 0.847f, 0.7803f), 0.3f, glm::vec3(0.04), 0.0f, 0.0f, 0.0f, 0.0f, false),
				Material(glm::vec3(2.0, 0.1, 0.2), 0.8f, glm::vec3(0.05), 1.0f, 0.2f, 1.45f, 1.0f, false),
				Material(glm::vec3(0.1, 0.8, 0.1), 0.8f, glm::vec3(0.05), 1.0f, 0.01f, 1.45f, 1.0f, false),
				Material(glm::vec3(0.1, 0.2, 0.9), 0.8f, glm::vec3(0.02), 0.0f, 0.0f, 0.0f, 0.0f, true)};
	glm::vec3 sun_pos_on_unit_sphere = glm::normalize(glm::vec3(50.0f, 50.0f, 100.0f));
	std::vector<DirectionalLight> dir_lights = { DirectionalLight(sun_pos_on_unit_sphere, glm::vec3(1.0, 1.0, 1.0), 1.0) };
	//dir_lights = {};
	numOfDirLights = dir_lights.size();

	treeBuffer = new StructuredBuffer(tree->nodes.size(), sizeof(int) * 4 + sizeof(AABB));
	primitives = new StructuredBuffer(tree->primitives.size(), sizeof(Primitive));
	spheres = new StructuredBuffer(tree->spheres.size(), sizeof(Sphere));
	boxes = new StructuredBuffer(tree->boxes.size(), sizeof(Box));
	stack = new StructuredBuffer(glm::max(tree->nodes.size(), lightsBVHTree->nodes.size()) *DisplayManager::width * DisplayManager::height, sizeof(int));
	objectsNearRay = new StructuredBuffer(maxNumOfObjects * DisplayManager::width * DisplayManager::height, sizeof(int));
	fractals = new StructuredBuffer(tree->fractals.size(), sizeof(Fractal));
	gemFractals = new StructuredBuffer(tree->gem_fractals.size(), sizeof(GemFractal));
	terrians = new StructuredBuffer(tree->terrains.size(), sizeof(Terrain));
	materials = new StructuredBuffer(mats.size(), sizeof(Material));
	lights = new StructuredBuffer(lightsBVHTree->lights.size(), sizeof(PointLight));
	lightInRange = new StructuredBuffer(maxNumOfLights * DisplayManager::width * DisplayManager::height, sizeof(int));
	lightTree = new StructuredBuffer(lightsBVHTree->nodes.size(), sizeof(int) * 4 + sizeof(LightAABB));
	dirLightsBuffer = new StructuredBuffer(dir_lights.size(), sizeof(DirectionalLight));

	treeBuffer->BindData(3, tree->nodes, GL_DYNAMIC_DRAW);
	if (lightsBVHTree->nodes.size() > 0) { lightTree->BindData(12, lightsBVHTree->nodes, GL_DYNAMIC_DRAW); }
	if (mats.size() > 0) { materials->BindData(11, mats, GL_DYNAMIC_DRAW); }
	if (dir_lights.size() > 0) { dirLightsBuffer->BindData(15, dir_lights, GL_DYNAMIC_DRAW); }
	if (lightsBVHTree->lights.size() > 0) { lights->BindData(14, lightsBVHTree->lights, GL_DYNAMIC_DRAW); }
	if (tree->primitives.size() > 0) 
	{
		primitives->BindData(4, tree->primitives, GL_DYNAMIC_DRAW);
		if (tree->spheres.size() > 0) { spheres->BindData(5, tree->spheres, GL_DYNAMIC_DRAW); }
		if (tree->boxes.size() > 0) { boxes->BindData(6, tree->boxes, GL_DYNAMIC_DRAW); }
		if (tree->fractals.size() > 0) { fractals->BindData(7, tree->fractals, GL_DYNAMIC_DRAW); }
		if (tree->gem_fractals.size() > 0) { gemFractals->BindData(16, tree->gem_fractals, GL_DYNAMIC_DRAW); }
		if (tree->terrains.size() > 0) { terrians->BindData(8, tree->terrains, GL_DYNAMIC_DRAW); }
	}
	stack->Bind(9, GL_DYNAMIC_DRAW);
	objectsNearRay->Bind(10, GL_DYNAMIC_DRAW);
	lightInRange->Bind(13, GL_DYNAMIC_DRAW);
	//operations->BindData(9, tree->operations, GL_DYNAMIC_DRAW);

	terrianMapShader = new ComputeShader("./Shaders/ComputeShaders/terrian_normals_shader.glsl");
	terrianMapShader->LoadShader();
	terrianMapTexture = new RenderTexture2D(1, 480, 480, true, 1);
	terrianMapTexture->GenerateMip();
	terrianMapShader->Use();
	terrianMapTexture->Bind(1);
	terrianMapShader->Dispatch(terrianMapTexture->width / 8, terrianMapTexture->height / 8, 1, GL_SHADER_IMAGE_ACCESS_BARRIER_BIT);
	terrianMapTexture->GenerateMip();

	// Raymarching Shader
	raymarchingShader = new ComputeShader("./Shaders/ComputeShaders/raymarching_shader.glsl");
	raymarchingShader->LoadShader();
	raymarchingTexture = new RenderTexture2D(2, DisplayManager::width, DisplayManager::height, true);
	/*normalTexture = new RenderTexture2D(6, DisplayManager::width, DisplayManager::height);
	pointTexture = new RenderTexture2D(7, DisplayManager::width, DisplayManager::height);*/

	// Gen Rays Shader
	/*genrayShader = new ComputeShader("./Shaders/ComputeShaders/gen_rays.glsl");
	genrayShader->LoadShader();
	radianceTexture = new RenderTexture2D(3, 128, 24);*/

	// Update Probes Shader
	/*updateprobesShader = new ComputeShader("./Shaders/ComputeShaders/update_probes.glsl");
	updateprobesShader->LoadShader();
	irradianceTexture = new RenderTexture2D(4, 64, 96);
	visibilityTexture = new RenderTexture2D(5, 64, 96);*/

	// Probe Offset Shader
	/*probeoffsetShader = new ComputeShader("./Shaders/ComputeShaders/probe_offset_shader.glsl");
	probeoffsetTexture = new RenderTexture2D(0, 6, 4);*/

	// Sampling Lighing Shader
	/*samplinglightingShader = new ComputeShader("./Shaders/ComputeShaders/indirect_lighting_sampling.glsl");
	samplinglightingShader->LoadShader();
	indirectoutputTexture = new RenderTexture2D(18, DisplayManager::width / 2, DisplayManager::height / 2);*/

	// FXAA
	FXAAShader = new ComputeShader("./Shaders/ComputeShaders/FXAA.glsl");
	FXAAShader->LoadShader();
	FXAATexture = new RenderTexture2D(3, DisplayManager::width, DisplayManager::height, true);
	FXAATexture->GenerateMip();
}

void TestGame::Render()
{
	glClearColor(1.0f, 0.0f, 0.0f, 0.0f);
	glClear(GL_COLOR_BUFFER_BIT);

	raymarchingShader->Use();
	raymarchingTexture->Bind(2);
	LoadRayMarchingUniforms(*raymarchingShader, *cam, tree->rootIndex, maxNumOfObjects, 
		glm::max(tree->nodes.size(), lightsBVHTree->nodes.size()), lightsBVHTree->rootIndex, maxNumOfLights, numOfDirLights);
	raymarchingShader->Dispatch(raymarchingTexture->width / 8, raymarchingTexture->height / 8, 1, GL_SHADER_IMAGE_ACCESS_BARRIER_BIT);
	raymarchingTexture->GenerateMip();

	FXAAShader->Use();
	FXAATexture->Bind(3);
	FXAAShader->Dispatch(FXAATexture->width / 8, FXAATexture->height / 8, 1, GL_SHADER_IMAGE_ACCESS_BARRIER_BIT);
	LoadFXAAUniforms(*FXAAShader);
	FXAATexture->GenerateMip();

	screenShader->Use();
	LoadScreenUniforms(*screenShader);
	screenShader->DrawScreenQuad();

	glfwSwapBuffers(DisplayManager::window);
}

void TestGame::Update()
{
	keyboard->UpdateCameraPosition();
	mouse->UpdateCameraRotation();
	keyboard->CheckExit();
	keyboard->ShowFPS();
	keyboard->ShowPos();

	//const float time = GameTime::TotalElapsedSeconds;
	//tree->UpdateInside(bvh1_index, glm::vec3(10.0 * glm::sin(time), 0.0f, 10.0 * glm::cos(time)), glm::bvec3(false, true, false));
	//tree->UpdateInside(bvh2_index, glm::vec3(0.0f, 5.0f + 10.0f * glm::cos(time), 0.0f), glm::bvec3(true, false, true));
}
