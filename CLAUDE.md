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
- Yen is saved by `PlayerData` through `SaveStore`. Studio playtests use separate saves from the live game.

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

**Done:** Feature 1 (pickup, delivery, Yen, HUD), Server Authority, shared repo, wobbling stack (merged).

**Owners:** SenzTenBoi has confirmed player data and UI. ninjaeshan has not confirmed the map and fighters yet.

### Now: is it fun?

1. [x] **Stack rules:** agreed between AsianPo and SenzTenBoi. Carry up to 5 fighters for 25, 60, 112, 200 or 375 Yen in total. A fall loses the whole stack, never saved Yen.
2. [x] **AsianPo:** wobbling stack built and tested by one player on a keyboard (#5). Merged, along with the prompt fix (#4).
3. [ ] **Everyone, next:** test the merged stack with 2+ players and on a phone. Also check jumping, sharp turns, the Reset Character button and the pickup sound. Known issue: the top of a 4 or 5 fighter tower is off screen at the default zoom.
4. [ ] **AsianPo:** dropped fighters stay on the bridge for anyone to grab.

Move on when testers retry without being asked.

### Next: a reason to come back

5. [ ] **SenzTenBoi:** save Yen and progress (merged in #3; no Studio test is recorded yet, so test it with real saves), then strength and speed upgrades.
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

### Fighter economy (not scheduled yet)

Inventory, house, income, shop, relics, luck and modifiers are planned in **Fighter economy plan** at the end of this file. Settle its conflicts before building any of it. Steps 1 to 16 stay as they are until then.

### Every feature

- Update from `main`, make a branch, build one feature, playtest it, then open a pull request.
- Tell the team when Studio edits start and finish.

## Fighter economy plan

Requested by AsianPo. Nothing here is built. Every number marked "proposed" is a starting guess to tune in playtests.

**Core loop:** enter a level > grab a fighter > reach the safe zone before time runs out > it joins your inventory > place it in your house > it earns Yen every second > buy upgrades and levels > repeat with better fighters.

### Conflicts to settle first

The older text above has not been changed. AsianPo decides, with the owners affected.

- **C1. Delivery pay.** Now: delivering pays 25 to 375 Yen at once. New loop: delivering gives you the fighters, and they earn Yen. *Recommend:* stop the instant payout. A bigger stack then means more fighters per trip, and `StackMultipliers` is no longer used. The tables below assume this.
- **C2. Unlocking levels.** Now: a set number of deliveries is suggested. New: Yen. *Recommend:* Yen only.
- **C3. House or dojo.** Step 8 has a personal dojo that earns Yen. *Recommend:* they are the same thing, so build one. This plan calls it the house.
- **C4. Upgrades.** Now: strength and speed. New: speed and jump. *Recommend:* build speed and jump, and keep strength (a steadier tower) as a later idea.
- **C5. Order.** Now: the bridge, eight fighters and the Index come before the dojo. New: the loop needs an inventory and house first. *Recommend:* finish step 3, then build the first playable version, then return to steps 4, 6 and 7.

### Server rules

The game is multiplayer, so the server alone decides Yen, income, run times, luck, modifier rolls, inventory, placement and purchases.

- Clients send only a request, such as "place fighter X" or "buy the next house". They never send prices, times, luck or results.
- The server checks ownership, price, limits and request rate every time.
- Taking Yen and giving the item happen together, with no wait in between, so nothing is paid for twice or given free.
- Block pickups and purchases until the player's save has loaded.
- Clients only display values the server sends.

### Income formula

`Yen per second = BaseIncome x Rarity x Level x Modifier x (1 + total relic bonus)`

- Add up all placed fighters once per second on the server. Inventory fighters earn nothing.
- `BaseIncome` is 1 for every fighter (proposed). No modifier counts as x1. Relic bonuses are added together, then applied once.
- Keep fractions on the server and round down only for display and saving.
- Example: a Level 2 Epic [Frozen] fighter with +30% from relics earns 1 x 2.5 x 3 x 1.5 x 1.3 = 14.6 Yen per second.

### First playable version

The smallest version of the whole loop: one level, Rookie Ninja only, five house spots and one upgrade. Needs C1, C3 and C5 settled.

1. [ ] **SenzTenBoi:** save the inventory and placed fighters in `PlayerData`, with server functions to add, place, remove and spend.
2. [ ] **AsianPo:** a 60 second run timer in `CarryService`. A delivery adds every carried fighter to the inventory. When time runs out, use the answer to Q1.
3. [ ] **ninjaeshan:** one house plot per player, with five marked spots and a way to walk or teleport to and from the level.
4. [ ] **SenzTenBoi:** timer display, inventory screen, placing and removing fighters, and income every second.
5. [ ] **SenzTenBoi**, then **AsianPo:** sell the first speed boost, then apply it to walking and carrying.
6. [ ] **Everyone:** test with 2+ players and on a phone.

**Left out for now:** rarity rolls, luck, modifiers, relics, bigger houses, jump boosts, Level 2, offline income, selling and an inventory limit.

**Done when:** a new player delivers a fighter, places it, sees Yen rise every second, buys the speed boost, rejoins, and still has everything.

**Then build:** bigger houses and jump (4) > rarity rolls and Level 2 (1 and 4) > luck and modifiers (6 and 7) > relics (5).

### System 1: Fighter income

- **Player sees:** each placed fighter shows its Yen per second, and the total shows beside the Yen counter. Rarer fighters and later levels earn more.
- **Save:** nothing new, because income is calculated from the placed fighters. **Depends on:** systems 2 and 3.
- **Tasks:**
  1. [ ] **ninjaeshan:** add `Rarity`, `Level` and `BaseIncome` to each entry in `Shared/Fighters`.
  2. [ ] **SenzTenBoi:** calculate and pay income on the server, then show it.
  3. [ ] **AsianPo:** roll which fighter appears, using each level's odds (step 11).
- **Done when:** the Yen earned in 60 seconds matches the formula for a mixed house.

### System 2: Safe zone and inventory

- **Player sees:** fighters brought into the safe zone appear in the inventory, where the player chooses which to place.
- **Save:** for each owned fighter, a unique ID, its `Shared/Fighters` ID and its modifier. **Depends on:** `CarryService` deliveries and `SaveStore`.
- **Tasks:**
  1. [ ] **SenzTenBoi:** inventory data and server functions.
  2. [ ] **AsianPo:** give the delivered fighters once per delivery.
  3. [ ] **SenzTenBoi:** a phone-friendly inventory screen, sorted by income.
- **Done when:** delivering three fighters adds exactly three, and they survive a rejoin.

### System 3: House

- **Player sees:** their own house with 5 spots to start. Bigger houses have more.
- **Save:** house size, and which fighter is in which spot. **Depends on:** system 2, and system 4 for buying.
- **Tasks:**
  1. [ ] **ninjaeshan:** house plots, spots and a model for each size, with enough plots for a full server.
  2. [ ] **SenzTenBoi:** assign a plot on joining, free it on leaving, and handle placing, removing and the limit.
- **Done when:** a sixth fighter is refused in the first house, and accepted after upgrading. Moving to a bigger house keeps every placed fighter.

### System 4: Yen shop and progression

- **Player sees:** a shop for bigger houses, speed and jump, and a Yen price on each locked level.
- **Save:** house size, speed level, jump level and highest unlocked level. **Depends on:** system 1 for Yen, C2 and C4.
- **Tasks:**
  1. [ ] **SenzTenBoi:** one server purchase function, then the shop screen.
  2. [ ] **AsianPo:** apply the boosts. `CarryService` resets speed to `BaseWalkSpeed` and uses it to work out `EarliestFinish`, so both must include the boost. Check whether jump should use Roblox's recommended Character Controller Library before building.
  3. [ ] **ninjaeshan:** level gates, and levels that can be finished without any boosts.
  4. [ ] **AsianPo:** the server refuses entry and pickups on locked levels.
- **Done when:** each purchase charges the right price once, is refused without enough Yen, and survives a rejoin.

### System 5: Relics

- **Player sees:** equipped relics raise the income of every placed fighter.
- **Save:** owned relics, equipped relics, and deliveries per level if Q2 is agreed. **Depends on:** system 1.
- **Tasks:**
  1. [ ] **ninjaeshan:** original relic designs.
  2. [ ] **AsianPo:** report each delivery and its level for relic progress.
  3. [ ] **SenzTenBoi:** relic data, equipping, the income bonus and the screen.
- **Done when:** equipping a +10% relic raises total income by exactly 10%, and the equip limit holds.

### System 6: Time limit and luck

- **Player sees:** a countdown during each run, and the current modifier chance falling as time passes.
- **Rule:** luck is only the chance of getting a modifier. It never changes fighter rarity or which modifier is rolled.
- **Save:** nothing. **Depends on:** `CarryService`.
- **Tasks:**
  1. [ ] **AsianPo:** time runs on the server, and turn the return time into a chance.
  2. [ ] **SenzTenBoi:** show the timer and chance, clear of the phone controls.
  3. [ ] **ninjaeshan:** suggest a time limit for each new level.
- **Done when:** the server's return time picks the right row of the table, and running out of time follows Q1.

### System 7: Modifiers

- **Player sees:** a reveal in the safe zone, such as "[Frozen] Rookie Ninja!". The fighter looks different and earns more.
- **Roll:** for each delivered fighter, first roll the luck chance. If it passes, roll which modifier using the relative chances.
- **Save:** the modifier on the owned fighter. **Depends on:** systems 1, 2 and 6.
- **Tasks:**
  1. [ ] **AsianPo:** both server rolls.
  2. [ ] **ninjaeshan:** a visual effect for each modifier that runs well on phones.
  3. [ ] **SenzTenBoi:** save it, include it in income, and show it in the inventory and the reveal.
- **Done when:** 10,000 simulated rolls land close to the table, and a modified fighter keeps its look and income after rejoining.

### Starter balance (all numbers proposed, except the base capacity of 5)

**Rarity:** multiplier, and chance of appearing on each level

| Rarity | Income | Level 1 | Level 2 | Level 3 | Level 4 | Level 5 |
|---|---|---|---|---|---|---|
| Rare | x1 | 70% | 63% | 56% | 48% | 40% |
| Epic | x2.5 | 22% | 25% | 28% | 30% | 32% |
| Legendary | x6 | 6.5% | 9% | 11.5% | 14.7% | 18% |
| Ascendant | x15 | 1.4% | 2.6% | 3.8% | 6% | 8% |
| Arcane | x40 | 0.1% | 0.4% | 0.7% | 1.3% | 2% |

**Levels.** The wait is an estimate for a full house on the previous level, before modifiers, relics and other purchases.

| Level | Income | Unlock cost | Estimated wait |
|---|---|---|---|
| 1 | x1 | Free | None |
| 2 | x3 | 6,000 | 10 min at 10 Yen/s |
| 3 | x9 | 50,000 | 14 min at 60 Yen/s |
| 4 | x27 | 400,000 | 25 min at 270 Yen/s |
| 5 | x81 | 3,000,000 | 39 min at 1,296 Yen/s |

**Houses**

| House | Spots | Price |
|---|---|---|
| 1 | 5 (decided) | Free |
| 2 | 8 | 2,500 |
| 3 | 12 | 25,000 |
| 4 | 16 | 200,000 |
| 5 | 20 | 1,500,000 |

**Speed and jump.** Each is bought separately at the same price. Bonuses are totals.

| Boost level | Speed | Jump height | Price each |
|---|---|---|---|
| 1 | +5% | +5% | 500 |
| 2 | +10% | +10% | 3,000 |
| 3 | +15% | +15% | 20,000 |
| 4 | +20% | +20% | 150,000 |
| 5 | +25% | +25% | 1,000,000 |

**Relics.** The source depends on Q2.

| Relic | Income bonus | Earned with |
|---|---|---|
| Cracked Charm | +10% | 25 deliveries on Level 1 |
| Jade Fan | +20% | 25 deliveries on Level 2 |
| Dragon Bell | +35% | 25 deliveries on Level 3 |
| Moon Mirror | +50% | 25 deliveries on Level 4 |
| Phoenix Crown | +100% | 25 deliveries on Level 5 |

**Return time to modifier chance.** Level 1 has a 60 second limit. Other levels use the same shares of their own limit.

| Share of limit used | Level 1 time | Modifier chance |
|---|---|---|
| Up to 25% | 0 to 15 s | 30% |
| Up to 40% | 15 to 24 s | 20% |
| Up to 60% | 24 to 36 s | 12% |
| Up to 80% | 36 to 48 s | 8% |
| Up to 100% | 48 to 60 s | 5% |

On today's bridge, one fighter takes about 10 seconds and five take at least 21, counting stops to steady the tower. So a big stack brings more fighters, and a small one has a better chance for each. These times are calculated, not playtested.

**Modifiers.** Frozen's look came from AsianPo. The rest are proposed.

| Modifier | Relative chance | Income | Look |
|---|---|---|---|
| Frozen | 40 | x1.5 | Icy texture, cold mist |
| Blazing | 25 | x2 | Glowing cracks, embers |
| Shadow | 16 | x2.5 | Dark body, drifting smoke |
| Golden | 10 | x3 | Shiny gold, sparkles |
| Storm | 6 | x4 | Charged glow, small lightning arcs |
| Cosmic | 3 | x6 | Moving starfield, soft halo |

### Open questions

AsianPo decides. Until then, these are recommendations only.

- **Q1. What happens when time runs out?** *Recommend:* the carried fighters are lost and the player returns to the level's start. Inventory, Yen and placed fighters are safe. This matches "failing loses only the current delivery".
- **Q2. How are relics obtained, and how many can be equipped?** *Recommend:* one per level, for 25 deliveries there, with 3 equipped. This avoids another random system.
- **Q3. Do fighters earn while the player is offline?** *Recommend:* not in the first version. Later, pay 25% of normal income for up to 8 hours, which needs a saved leaving time.
- **Q4. Is there an inventory limit, and can fighters be sold?** *Recommend:* yes to both, added together. Hold 50 unplaced fighters, and sell one for 60 seconds of its income without relics. Block pickups that would not fit, so nobody loses a fighter at the safe zone.
- **Q5. Can a fighter have more than one modifier?** *Recommend:* no, one at most, set for good when it is delivered.
- **Q6. Are speed and jump boosts permanent?** *Recommend:* yes, permanent and saved.
- **Q7. When does the timer start?** *Recommend:* at the first pickup. Adding more fighters does not reset it.
- **Q8. Must every fighter out-earn the level before?** With these numbers, a Level 2 fighter earns 3 times a Level 1 fighter of the same rarity, but a Level 1 Legendary (6) beats a Level 2 Rare (3). *Recommend:* compare the same rarity only, so rare finds stay exciting.
- **Q9. If players can grab dropped fighters (step 4), whose time counts?** *Recommend:* the new carrier starts their own run and timer.
