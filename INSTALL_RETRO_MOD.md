# Retro Mod — new sandbox scripts

These are new scripts; existing .rbxl/.rbxlx game files are not replaced or edited.

## Features
- Gives each player the original Physics Gun and Tool Gun cloned from the original Tools group.
- Hold the original Tool Gun and press S to open the spawn menu.
- Assets tab lists original Models, Tools and BaseParts from Tools; any item whose name/path contains "house" is excluded.
- Characters tab lists Models from Players and spawns the selected model in front of the player.
- Physics Gun grabs movable world props and Tools by clicking; click again to drop. Player characters are excluded.
- Server refuses to start unless Workspace.RetroModMap is suburban or baseplate. Do not install in the lobby.

## Install in both game maps
1. Open ASSETS TO GAME.rbxl in Roblox Studio.
2. Copy the original Tools group into ServerStorage of suburban.rbxl and baseplate.rbxl.
3. Copy the original Players group into ServerStorage of both maps for the character selector.
4. In each map set the Workspace attribute RetroModMap (String) to suburban or baseplate, matching that map.
5. Add RetroModSandbox.server.lua as a Script under ServerScriptService.
6. Add RetroModSandbox.client.lua as a LocalScript under StarterPlayer > StarterPlayerScripts.
7. Do not add either script to the lobby.

## Original gun naming
The server auto-detects original Tool instances whose names contain physics/physgun and tool gun/toolgun. If the original names differ, update the two checks near physicsSource/toolGunSource in the server script. Do not replace or rename the original models.

## Notes
- The character selector spawns visual NPC models from Players; it does not replace the local player's avatar.
- Scripts and LocalScripts inside cloned character models are disabled.
- The binary maps are preserved unchanged. Test in Roblox Studio before publishing; no live-server runtime test has been performed.
