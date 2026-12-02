# IMCDevs Mod

A classic Roblox sandbox prototype inspired by the 2008–2012 Roblox look.

## Included
- R6 player rig configuration and an R6 display mannequin in the lobby.
- F6 ModMaker interface with classic grey panels and blue title bar.
- Build tools: Block, BigBlock, Pillar, Ball, Wedge; six color choices.
- Server-validated prop spawning and per-player cleanup (35-part limit).
- Physics Glove and Portal Pointer tool placeholders, plus 25 fictional toy/sci-fi blasters.
- RemoteFunction-based server/client separation.

## Project layout
- `src/ServerScriptService/IMCDevsV2.server.lua`
- `src/StarterPlayer/StarterPlayerScripts/IMCDevsModMaker.client.lua`

## Install in Roblox Studio
1. Open your Roblox place.
2. Set **StarterPlayer → CharacterRigType** to **R6**.
3. Copy the server script into **ServerScriptService** as a Script.
4. Copy the client script into **StarterPlayer → StarterPlayerScripts** as a LocalScript.
5. Press Play and use **F6** to open ModMaker.

## Important notes
- This is a prototype source project, not a published Roblox experience.
- Teleport/server browser functionality is not yet included in this repository version.
- The Physics Glove and Portal Pointer are currently equipable tool shells; full interactive behavior is a future task.
- The toy blasters are harmless fictional props; no real-world weapon replicas are included.
- Test in Roblox Studio before publishing. Networked teleportation requires a published experience and Roblox platform configuration.
