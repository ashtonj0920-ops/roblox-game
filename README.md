# Fling Squad (working title)

A co-op ragdoll launch game for Roblox. Stand on the pad, time your power meter,
get flung down a 12,000 stud track, earn cash for every stud, buy upgrades, fly farther.
Launching with friends on the pad gives everyone a **squad bonus**, so players are rewarded
for inviting people (which the Roblox algorithm loves).

## The MVP plan

| Piece | What it does | Status |
|---|---|---|
| Launch pad + power meter | Hold the button (or F) and release at the right moment | Done |
| Ragdoll flight | Server ragdolls and flings you, tracks distance, pays out on landing | Done |
| World | Lobby, pad, 12 themed zones, distance markers every 100 studs (all built from code) | Done |
| Upgrades | Launch Power, Aerodynamics (glide), Cash Bonus, with exponential costs | Done |
| Squad bonus | +10% cash per player on the pad, +20% if they're your friend, up to +60% | Done |
| Saving | Cash, best distance, upgrades saved with DataStores (autosave + on leave) | Done |
| Leaderboard | Cash and Best show on the Roblox player list | Done |
| Monetization | 2x Cash pass, Rainbow Trail pass, Mega Launch boost, two cash packs | Code done, IDs needed |

Next up after the MVP is tested: a global best-distance leaderboard, rebirths, more
launchers (cannon, slingshot), daily rewards, and real art/sounds.

## Project layout

```
default.project.json        Rojo map: which folder goes where in Studio
src/shared/                 ReplicatedStorage.Shared (both sides can use these)
  Config.luau               EVERY tunable number: speeds, costs, zones, product IDs
  Remotes.luau              Client <-> server events
  Format.luau               1234 -> "1.23K"
src/server/                 ServerScriptService.Server
  Main.server.luau          Starts everything
  Services/WorldBuilder     Builds the map
  Services/DataService      Saving/loading + leaderstats
  Services/LaunchService    The launch -> fly -> score loop
  Services/Ragdoll          Turns a character floppy
  Services/UpgradeService   Buying upgrades
  Services/MonetizationService  Game passes + dev products
src/client/
  Main.client.luau          All the UI and input
```

## First-time setup (Windows, about 15 minutes)

1. **Install Roblox Studio** from https://create.roblox.com and sign in.
2. **Install VS Code** from https://code.visualstudio.com.
3. **Get the code.** Easiest way: install GitHub Desktop (https://desktop.github.com), sign in,
   then File > Clone repository > `ashtonj0920-ops/roblox-game`. Switch to the branch with the
   latest code (Current Branch menu at the top).
4. **Open the folder in VS Code** (File > Open Folder > the `roblox-game` folder).
5. **Install the Rojo extension in VS Code:** Extensions tab (the four squares icon on the left),
   search **Rojo**, install "Rojo - Roblox Studio Sync" by evaera.
6. **Start Rojo:** click the **Rojo** button in the bottom status bar (or Ctrl+Shift+P > "Rojo: Open menu").
   - If it says Rojo isn't installed, click **Install Rojo** and let it finish.
   - In the same menu click **Install Roblox Studio plugin**.
   - Then click **default.project.json** to start the server. It shows the port (34872).
7. **Connect Studio:** open Roblox Studio, create a new **Baseplate** place, go to the
   **Plugins** tab, click **Rojo**, then **Connect**. The code appears in the Explorer.
   (The script deletes the default baseplate and builds its own world when you press Play.)
8. **Turn on saving:** File > **Publish to Roblox** (make a new private experience), then
   Home > **Game Settings** > Security > turn on **Enable Studio Access to API Services**. Save.
9. **Press Play** (F5). Walk onto the glowing orange pad, hold the LAUNCH button, release. Yeet.

From now on: open VS Code, start Rojo, open Studio, click Connect. Any code change syncs live.

## Test checklist

- [ ] You spawn in the lobby and see the orange pad, the arch and the track.
- [ ] Holding LAUNCH (or F) on the pad shows a power meter that bounces up and down.
- [ ] Releasing flings you down the track as a ragdoll with a white trail.
- [ ] The distance counter climbs while you fly; a popup shows studs and cash when you land.
- [ ] You respawn about 2.5 seconds after landing.
- [ ] UPGRADES: buying Launch Power makes you fly farther; you can't buy without cash.
- [ ] Stop and Play again: your cash and best distance are still there (needs step 8).
- [ ] Test > Clients and Servers > 2 players: stand both on the pad, launch, see the squad bonus.

## Turning on monetization

1. Publish the game (step 8 above).
2. Go to https://create.roblox.com/dashboard/creations, open the experience, then
   **Monetization > Passes**: create "2x Cash" and "Rainbow Trail", set a price, put them on sale.
3. **Monetization > Developer Products**: create "3x Mega Launch", "Cash Pouch" and "Cash Vault".
4. Copy each ID into `src/shared/Config.luau` (`Config.GamePasses` / `Config.DevProducts`).
   Anything left at 0 shows as "SOON" in the shop.

Suggested starting prices: 2x Cash 199 R$, Rainbow Trail 99 R$, Mega Launch 25 R$,
Cash Pouch 19 R$, Cash Vault 99 R$. Test purchases in Studio are free and don't charge you.

## Tuning

Everything lives in `src/shared/Config.luau`. Upgrade cost = `BaseCost * Growth ^ level`.
Distance grows with speed squared, while costs grow exponentially, so early upgrades feel
huge and later ones are a grind (the good kind). If it's too easy or too hard, change
`Growth` first.
