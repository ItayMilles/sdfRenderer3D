#pragma once
#include <vector>
#include <glad/glad.h>

struct Sphere
{
	float pos_x;
	float pos_y;
	float pos_z;

	float r;

	int mat;
};

struct Box
{
	float pos_x;
	float pos_y;
	float pos_z;

	float dim_x;
	float dim_y;
	float dim_z;

	float r;

	int mat;
};

struct Primitive
{
	int type; // type = 0: Sphere, type = 1: Box
	int index;
};

struct PrimitiveOp
{
	Primitive prim;
	int op_type;
	int next;
	int sub;
};

class PrimitiveTree
{
private:
	std::vector<Sphere> sphereVector;
	std::vector<Box> boxVector;

	std::vector<Sphere> spheres;
	std::vector<Box> boxes;

	GLuint spheresBuffer;
	bool isSpheresInit;
	GLuint boxesBuffer;
	bool isBoxesInit;
	GLuint opBuffer;
	bool isOpInit;

public:
	std::vector<PrimitiveOp> opVector;

	PrimitiveTree();

	Primitive AddSphere(Sphere s);
	Primitive AddBox(Box b);

	int AddOp(Primitive prim, int op_type, int back);
	int AddOp(Primitive prim, int op_type);

	int AddSub(Primitive prim, int op_type, int father);

	int BindTree(GLuint binding, GLenum glDrawType);
	int BindSpheres(GLuint binding, GLenum glDrawType);
	int BindBoxes(GLuint binding, GLenum glDrawType);

	void Build();
};


