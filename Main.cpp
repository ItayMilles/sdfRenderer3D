#include "GameLoop/Game.h"
#include "TestGame.h"

int main(void)
{
	TestGame game(1080, 720, "Engine0", false);
	game.Run();
	
	return 0;
}