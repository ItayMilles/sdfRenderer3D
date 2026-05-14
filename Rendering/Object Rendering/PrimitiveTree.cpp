#include "PrimitiveTree.h"


PrimitiveTree::PrimitiveTree()
{
	isSpheresInit = false;
	isBoxesInit = false;
	isOpInit = false;
}

void Build()
{

}

Primitive PrimitiveTree::AddSphere(Sphere s)
{
	spheres.push_back(s);
}
Primitive PrimitiveTree::AddBox(Box b)
{
	boxes.push_back(b);
}

int PrimitiveTree::AddOp(Primitive prim, int op_type)
{
	opVector[0] = { prim, op_type, -1 };
	return opVector.size() - 1;
}
int PrimitiveTree::AddOp(Primitive prim, int op_type, int back)
{
	opVector.push_back({ prim, op_type, -1 });
	opVector[back].next = opVector.size() - 1;
	return opVector.size() - 1;
}

int PrimitiveTree::AddSub(Primitive prim, int op_type, int father)
{
	opVector.push_back({ prim, op_type, -1 });
	opVector[father].sub = opVector.size() - 1;
	return opVector.size() - 1;
}

int PrimitiveTree::BindTree(GLuint binding, GLenum glDrawType)
{
	if (!isOpInit)
	{
		glGenBuffers(1, &opBuffer);
		isOpInit = true;
	}
	glBindBuffer(GL_SHADER_STORAGE_BUFFER, opBuffer);
	glBufferData(GL_SHADER_STORAGE_BUFFER, opVector.size() * sizeof(PrimitiveOp), (void*)&opVector[0], glDrawType);
	glBindBufferBase(GL_SHADER_STORAGE_BUFFER, binding, opBuffer);
	glBindBuffer(GL_SHADER_STORAGE_BUFFER, 0);
	return opVector.size();
}

int PrimitiveTree::BindSpheres(GLuint binding, GLenum glDrawType)
{
	if (!isSpheresInit)
	{
		glGenBuffers(1, &spheresBuffer);
		isSpheresInit = true;
	}
	glBindBuffer(GL_SHADER_STORAGE_BUFFER, spheresBuffer);
	glBufferData(GL_SHADER_STORAGE_BUFFER, sphereVector.size() * sizeof(Sphere), (void*)&sphereVector[0], glDrawType);
	glBindBufferBase(GL_SHADER_STORAGE_BUFFER, binding, spheresBuffer);
	glBindBuffer(GL_SHADER_STORAGE_BUFFER, 0);
	return sphereVector.size();
}

int PrimitiveTree::BindBoxes(GLuint binding, GLenum glDrawType)
{
	if (!isBoxesInit)
	{
		glGenBuffers(1, &boxesBuffer);
		isBoxesInit = true;
	}
	glBindBuffer(GL_SHADER_STORAGE_BUFFER, boxesBuffer);
	glBufferData(GL_SHADER_STORAGE_BUFFER, boxVector.size() * sizeof(Box), (void*)&boxVector[0], glDrawType);
	glBindBufferBase(GL_SHADER_STORAGE_BUFFER, binding, boxesBuffer);
	glBindBuffer(GL_SHADER_STORAGE_BUFFER, 0);
	return boxVector.size();
}