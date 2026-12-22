# Don't Drop the Anime

A Roblox game in Luau, built by three people who each use their own Claude. Claude sessions cannot see each other's chats, so this file is the shared plan. Read it before changing anything.

**Pitch:** Stack anime fighters as high as you dare. Don't drop them.

Players pick up original anime-inspired fighters, carry them across a dangerous bridge, and deliver them to a safe zone for Yen. Failing loses only the current delivery, never saved progress.

## Owners

| Person | Owns | First job |
|---|---|---|
| AsianPo (Js6kthesecond in Studio) | Carrying and movement: `CarryService` | Wobbling stack |
| SenzTenBoi | Player data and UI: `PlayerData`, `Client`, `Hud` | Saving, upgrades, then the Anime Index |
| ninjaeshan | Map and fighters: `MapBuilder`, `FighterModels` | Better bridge, risky shortcut, fighter designs |

Shared by everyone: `Server`, `Shared/Config`, `Shared/Fighters`, `Shared/Notify`.

## Team rules

1. Edit only your owner's scripts. Ask before touching anyone else's.
2. Tell the others before changing a shared file.
3. Only one person at a time changes place-wide settings, and everyone else stops editing until they say it is done.
4. Read the live script in Studio before editing it. It may have changed since your last look.
5. Never delete a teammate's work. Disable it or move it to ServerStorage.
6. Commit and push after every working feature. Never commit passwords, tokens or personal email addresses.

## Rojo

SenzTenBoi syncs project files into Studio with Rojo. While Rojo is connected, edits made directly in Studio to synced scripts can be overwritten.

- Before someone edits a synced script in Studio, SenzTenBoi disconnects Rojo.
- Before reconnecting, copy the changed scripts from this repo into the Rojo project files.

## Current state

- The live game is the `Server` / `Shared` / `Client` version. `MapBuilder` builds the map when the game starts, so it is not visible in Edit mode.
- `CarryServer` is disabled, and its map is stored as `ServerStorage.OldMap_Feature1`. `FighterConfig` and `YenService` belong to that old version.
- **Server Authority is on** (`Workspace.AuthorityMode = Server`). The server controls character movement.
- Yen is saved by `PlayerData` through `SaveStore`. Studio playtests use separate saves from the live game.

## Technical rules

- The server controls currency, rewards, fighter ownership, upgrades and saving. Validate and rate-limit player requests.
- Never move the character or set its speed from a LocalScript. The server ignores or undoes it.
- Predicted movement mechanics go through `RunService:BindToSimulation`. Load the `rbx-server-authority` skill from the Roblox Studio MCP server first.
- Roblox changes quickly. Check the Studio MCP skills and `get_best_practices` instead of relying on memory, and flag anything you cannot verify.
- Test on a phone layout. Keep the UI clear of the thumbstick and jump button.
- Fighters must be original. Do not copy real anime characters.

## How to work on a feature

1. Explain the approach briefly.
2. Build one feature at a time, and keep working features working.
3. Playtest it, including falling, dying and resetting.
4. Commit and push.
5. Tell the team which scripts changed.
6. Wait for a person to test it before starting the next feature.

## Build order

1. Wobbling fighter stack, with sounds
2. Dropped fighters that anyone can grab
3. Saving, then strength and speed upgrades
4. Eight fighters, the Anime Index and a personal dojo
5. Risky shortcut and timed events: Gravity Surge, Spirit Storm, Slippery Bridge
6. Analytics, a small public test, and icon and thumbnail tests
7. Weekly updates, friend bonuses and fair monetization
