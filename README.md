# IMCDevs Mod 3.1

A retro Roblox sandbox prototype inspired by the classic 2008–2012 era. The project deliberately keeps the old Roblox visual language: blocky R6 avatars, plastic parts, Legacy font, grey windows and blue title bars.

## Current features
- Classic lobby with grass base, spawn platform, welcome board, colored pillars and an R6 mannequin.
- F6 ModMaker window with Build, Tool Gun, Dummies and Rules pages.
- Build palette: Block, BigBlock, LongBlock, Pillar, Ball, Wedge and FlatPlate.
- Eight classic colors.
- Tool Gun modes: Move, Rotate, Delete, Freeze and Duplicate.
- Spawn up to 8 R6 dummies and up to 50 parts per player.
- Server-side ownership checks, distance checks and action rate limiting.
- Clear-own-build action.
- Community rules and guidance to use Roblox's built-in Report feature.

## Install in Roblox Studio
1. Open your experience in Roblox Studio.
2. In Explorer, set **StarterPlayer → CharacterRigType** to **R6**.
3. Create a Script in **ServerScriptService** and paste `src/ServerScriptService/IMCDevsV3.server.lua`.
4. Create a LocalScript in **StarterPlayer → StarterPlayerScripts** and paste `src/StarterPlayer/StarterPlayerScripts/IMCDevsV3.client.lua`.
5. Press Play. Press **F6** to open ModMaker.

## Safety and moderation
- Keep Roblox's standard TextChatService filtering enabled. Do not replace it with custom unfiltered chat.
- Do not permit user-generated offensive names, hate speech, harassment, threats, scams, or personal-information sharing.
- The Rules page explains expected conduct and points players to Roblox's built-in Report option.
- A game-side UI cannot prevent players from using Roblox's platform reporting tools. Review reports and moderate fairly.
- This prototype does not claim to submit platform reports or guarantee that no player will report the experience.

## Current limitations
- Server browser, private server creation and TeleportService flow are not included in this build.
- Tool Gun operations currently work only on parts created by the same player.
- The game has not been tested in Roblox Studio in this environment. Test all scripts in a private test place before publishing.


## MOST PLAYED global leaderboard
- Each server creates a classic-style MOST PLAYED board in the lobby.
- The board shows the top 10 players by total playtime across all servers of this experience.
- Playtime is stored in an OrderedDataStore and the board refreshes every 60 seconds.
- Publish the experience and enable **Game Settings → Security → Enable Studio Access to API Services** to test DataStores in Studio.
- DataStore requests can fail or be throttled; the board displays an unavailable message and retries on the next refresh.
- Session time is saved every 60 seconds, when a player leaves, and when the server closes.
