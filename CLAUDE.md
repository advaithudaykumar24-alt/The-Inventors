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
6. Use one branch and one pull request per feature. Never push straight to `main`.
7. Never commit passwords, tokens or personal email addresses.
8. Update this file after every finished step, in the same pull request as the work: mark the step, and say what was and was not tested.

## Rojo

SenzTenBoi syncs project files into Studio with Rojo. While Rojo is connected, edits made directly in Studio to synced scripts can be overwritten.

- Before someone edits a synced script in Studio, SenzTenBoi disconnects Rojo.
- Reconnect Rojo only after the changes are merged and pulled from `main`.

## Current state

- The live game is the `Server` / `Shared` / `Client` version. `MapBuilder` builds the map when the game starts, so it is not visible in Edit mode.
- `CarryServer` is disabled, and its map is stored as `ServerStorage.OldMap_Feature1`. `FighterConfig` and `YenService` belong to that old version.
- **Server Authority is on** (`Workspace.AuthorityMode = Server`). The server controls character movement.
- Yen is not saved between sessions yet.

## Technical rules

- The server controls currency, rewards, fighter ownership, upgrades and saving. Validate and rate-limit player requests.
- Never move the character or set its speed from a LocalScript. The server ignores or undoes it.
- Predicted movement mechanics go through `RunService:BindToSimulation`. Load the `rbx-server-authority` skill from the Roblox Studio MCP server first.
- Roblox changes quickly. Check the Studio MCP skills and `get_best_practices` instead of relying on memory, and flag anything you cannot verify.
- Test on a phone layout. Keep the UI clear of the thumbstick and jump button.
- Fighters must be original. Do not copy real anime characters.

## How the stack works

- `CarryService` decides everything: stacking, speed, wobble, toppling and payouts. `StackClient` only draws the panel, the swaying and the sound.
- The server sets these player attributes for display: `StackCount`, `StackReward`, `Wobble` (0 to 1) and `Carrying`.
- Walking, turning and jumping add wobble. Standing still removes it. At 1 the tower topples. A single fighter never topples.
- All the numbers are in `Shared/Config`.

## How to work on a feature

1. Explain the approach briefly.
2. Build one feature at a time, and keep working features working.
3. Playtest it, including falling, dying and resetting.
4. Push the branch and open a pull request.
5. Tell the team which scripts changed.
6. Wait for a person to test it before starting the next feature.

## Action plan

**Goal:** a game strangers want to replay. 1 million players at once is the long-term dream, not a launch target.

**Done:** Feature 1 (pickup, delivery, Yen, HUD), Server Authority, shared repo, wobbling stack (built, waiting to merge).

**Owners:** SenzTenBoi has confirmed player data and UI. ninjaeshan has not confirmed the map and fighters yet.

### Now: is it fun?

1. [x] **Stack rules:** agreed between AsianPo and SenzTenBoi. Carry up to 5 fighters for 25, 60, 112, 200 or 375 Yen in total. A fall loses the whole stack, never saved Yen.
2. [x] **AsianPo:** wobbling stack built and tested by one player on a keyboard (#5). It needs the prompt fix in #4 before players can pick up more than one.
3. [ ] **Everyone, next:** merge #4 and #5, then test the stack with 2+ players and on a phone. Also check jumping, sharp turns, the Reset Character button and the pickup sound. Known issue: the top of a 4 or 5 fighter tower is off screen at the default zoom.
4. [ ] **AsianPo:** dropped fighters stay on the bridge for anyone to grab.

Move on when testers retry without being asked.

### Next: a reason to come back

5. [ ] **SenzTenBoi:** save Yen and progress (written in #3, needs testing in Studio before merging), then strength and speed upgrades.
6. [ ] **ninjaeshan:** better bridge, risky shortcut, eight original fighters.
7. [ ] **SenzTenBoi:** Anime Index with silhouettes of undiscovered fighters.
8. [ ] **ninjaeshan** builds the personal dojo, and **SenzTenBoi** adds its Yen earnings.

Move on when progress survives rejoining, and players name the fighter they want next.

### Then: heroes, abilities and harder levels

Start this once saving works and the first level is fun. Heroes are the fighters players carry.

**Rarities, lowest to highest:** Rare, Epic, Legendary, **Ascendant** (our mythic) and **Arcane** (our secret). Arcane heroes stay hidden in the Index until someone finds one.

9. [ ] **AsianPo:** a parkour ability for each hero type, active while carrying it. Ideas: ninjas double jump, swordsmen dash, sorcerers glide, robots steady the tower. Higher rarities get stronger or unique versions.
10. [ ] **ninjaeshan:** a series of parkour levels, each harder than the last. Every level has its own heroes, and later levels have better ones.
11. [ ] **AsianPo:** the server rolls which heroes appear, using each level's own odds. Later levels give better chances of high rarities. Show the odds to players.
12. [ ] **SenzTenBoi:** save unlocked levels and heroes, and show rarity, level and ability in the Index.

**Decide before building:**
- With a stack, does only the first hero's ability work, or do all of them? Suggested: only the first, so choosing it matters and the abilities stay balanced.
- How is the next level unlocked? Suggested: a set number of deliveries on the current level.

**Rules:** each level must be possible without a rare hero, so nobody gets stuck. Abilities are movement, so they follow the Server Authority rules above. If hero rolls or luck are ever sold for Robux, Roblox's paid random item rules apply: show the odds and check `PolicyService`.

Move on when players replay a level to chase a hero, and want to see the next one.

### Finally: variety and launch

13. [ ] **AsianPo:** an event every three minutes (Gravity Surge, Spirit Storm, Slippery Bridge) with clear warnings.
14. [ ] **SenzTenBoi:** analytics for first delivery, drops, session length and return visits.
15. [ ] **Everyone:** small public test, fix where players quit, then test icons and thumbnails.
16. [ ] **Everyone:** weekly fighters and events, friend bonuses, fair monetization. No ads until players keep returning.

### Every feature

- Update from `main`, make a branch, build one feature, playtest it, then open a pull request.
- Tell the team when Studio edits start and finish.
