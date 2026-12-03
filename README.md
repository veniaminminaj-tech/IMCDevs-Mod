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
- The inventory reads harmless Roblox `Tool` instances from the player's Backpack/Character. To categorize a custom safe item, set its `InventoryCategory` attribute to `Building`, `Utility`, `Food`, or `Cosmetic`. It also recognizes `Physics Tool`, `Tool Gun`, `Weld Tool`, `Paint Tool`, `Camera`, and `Flashlight` by name.
- Search items in the backpack. Select an empty hotbar slot, then tap an item to assign it there. The Roblox default Backpack UI is disabled while this custom UI is active.
- Hotbar assignments are session-only and reset when the player rejoins; item ownership remains controlled by the game's existing systems.
