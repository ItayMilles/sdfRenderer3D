#pragma once
#include <string>

class Game
{
	int init_width;
	int init_height;
	std::string init_title;
	bool isFullscreen;

public:
	static bool closeWindow;

	Game(int _width, int _height, std::string _title, bool _isFullscreen);

	void Run();
	virtual void Init() = 0;
	virtual void LoadContent() = 0;
	virtual void Update() = 0;
	virtual void Render() = 0;
};

