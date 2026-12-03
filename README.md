# IMCDevs Mod 3.6 - Christmas Shop

A classic Roblox sandbox inspired by the 2008–2012 era: blocky R6 characters, plastic parts, Legacy font and grey/blue windows.

## Included systems
- Classic lobby, F6 ModMaker, build palette, Tool Gun and R6 mannequins.
- Custom Railside-inspired backpack UI: six-slot hotbar, searchable inventory, item icons, keyboard/touch equip controls and slot assignment. It displays only harmless building/utility/food/cosmetic Tools.
- Physical MOST PLAYED board in every server lobby, showing the global top 10 by total playtime across all servers. It refreshes every 60 seconds.
- Persistent Tickets currency displayed in leaderstats and a small HUD.
- Christmas cosmetics shop: Santa, Elf, Snowman, Gingerbread and Ice Knight skins purchasable with Tickets. Owned skins and equipped choice are saved; skins apply to R6 player characters.
- Ticket shop UI for Roblox Developer Products. Product IDs and rewards must be configured in IMCDevsSystems.server.lua.
- Admin tools: speed, jump, freeze, unfreeze, bring, goto, sit, visual-only explode, jail, unjail, respawn, announce and help.
- Admin command `;give tckets username amount` grants Tickets.
- `25tome` randomly selects up to 25 players from other active servers of this same experience and teleports them to the admin's current server. There is no opt-in queue.
- `25back` sends meetup participants back to the server they came from when it is still available; if that server has closed, the return may fall back to a public server.

## Install
1. In Roblox Studio, set StarterPlayer > CharacterRigType to R6.
2. Put IMCDevsV3.server.lua, IMCDevsSystems.server.lua and ChristmasShop.server.lua in ServerScriptService as separate Scripts.
3. Put IMCDevsV3.client.lua, IMCDevsSystems.client.lua and IMCDevsInventory.client.lua in StarterPlayer > StarterPlayerScripts as separate LocalScripts.
4. Publish the experience.
5. In Game Settings > Security, enable Enable Studio Access to API Services for Studio DataStore testing.
6. Test cross-server meetup with multiple live servers. MessagingService, MemoryStoreService and TeleportService are required; TeleportService does not fully work in ordinary local Studio Play tests.

## Configure admins and paid Ticket packs
- The experience's user-owner is automatically an admin. For a group-owned experience, add trusted user IDs to AdminUserIds in IMCDevsSystems.server.lua.
- Add each real Roblox Developer Product ID as the key in TicketProducts and the number of Tickets as its value. Example: [1234567890] = 250. Replace the example ID with a product created for this experience.
- The shop will display purchase options only after valid Developer Product IDs have been configured.
- Do not add a second MarketplaceService.ProcessReceipt handler in another script.

## Admin command examples
- `;speed username 40` and `;jump username 80`
- `;freeze username` and `;unfreeze username`
- `;bring username`, `;goto username` and `;sit username`
- `;explode username` (visual effect only; no damage)
- `;jail username`, `;unjail username` and `;respawn username`
- `;announce message` and `;help`
- `;give tckets username 500`
- `25tome` and `25back`

## Notes and limitations
- The cross-server meetup is limited to this same Roblox experience and capped at 25 players per request. Players are randomly selected from active servers; no queue is used. MessagingService delivery, MemoryStore availability, server capacity and teleport failures can affect the result.
- 25back uses the recorded source server JobId. If that server has shut down, Roblox may place the player in another public server instead.
- Admin commands are restricted to the experience owner and configured AdminUserIds.
- Tickets and Christmas skin ownership/equipped choices persist through DataStore. Paid Ticket packs remain unavailable until real Developer Product IDs are configured.
- The Christmas shop uses R6 body colors and simple welded festive accessories; it does not require external clothing asset IDs.
- DataStore and cross-server APIs require a published experience; enable Studio API access for DataStore tests.
- Roblox chat filtering and platform reporting remain enabled.
- The scripts have not been run in Roblox Studio in this environment. Test in a private place with multiple live servers before publishing to players.

## Custom inventory
- Add `IMCDevsInventory.client.lua` as a LocalScript under `StarterPlayer > StarterPlayerScripts`.
- Press `Tab` or `B` (or tap BAG) to open/close the backpack. Use keys `1`–`6` or tap a hotbar slot to equip/unequip.
- The inventory reads only the explicitly allowlisted harmless sandbox utilities: `Physics Tool`, `Tool Gun`, `Weld Tool`, `Paint Tool`, `Camera`, and `Flashlight`.
- Search items in the backpack. Select an empty hotbar slot, then tap an item to assign it there. The Roblox default Backpack UI is disabled while this custom UI is active.
- Hotbar assignments are session-only and reset when the player rejoins; item ownership remains controlled by the game's existing systems.


## Radial tool selector and safe pickup
- Add `IMCDevsRadialTools.client.lua` as a LocalScript under `StarterPlayer > StarterPlayerScripts`.
- Hold `1` to open the circular tool selector, point toward one of the six slots, then release `1` to equip it. The radial selector is bound only to key `1`.
- The custom inventory hotbar uses keys `2`–`6`; key `1` is reserved for the radial menu.
- Add `IMCDevsPickupPhysics.server.lua` as a Script under `ServerScriptService`, and `IMCDevsPhysicsGun.client.lua` as a LocalScript under `StarterPlayer > StarterPlayerScripts`.
- Safe world Tools with a `Handle` can be picked up with `E`. The Physics Tool can grab and reposition loose props. Player characters are excluded.
- Only the allowlisted sandbox tools are shown or picked up: Physics Tool, Tool Gun, Weld Tool, Paint Tool, Camera and Flashlight.

## Download source ZIP
- GitHub Actions workflow `Package IMCDevs Mod` creates a ZIP artifact after each push to `main`. Open the repository's Actions tab, select the latest successful run, and download `IMCDevs-Mod-source`.


## Roblox place file build
- GitHub Actions workflow **Build Roblox Place** creates an `.rbxlx` artifact from all Lua files under `src/`.
- The generated place starts from the complete IMCDevs Mod 3.8 map and keeps its lobby, park/build areas, world props, mannequin and ModMaker scripts.
- The workflow merges the current safe scripts: Tickets/admin/meetup systems, Christmas cosmetics, E pickup, Physics Tool, inventory and radial selector. The seven imported decorative models remain simplified part-based recreations, not the exact original mesh assets.
- Hold **1** for the radial tool selector; release **1** to equip the highlighted safe tool. The inventory hotbar is bound to **2–6**.


## Restored full place
The generated `dist/IMCDevs-Mod.rbxlx` is based on `IMCDevs_Mod_3_8_MODELS.rbxlx`, not a blank starter map. The build keeps the original V3.8 world and swaps the older Tickets UI/server scripts for the current systems scripts to avoid duplicate leaderstats/remotes. The older V2/V3 source files remain in `src` for reference but are not inserted into this place because they duplicate world/core systems already present in V3.8.
