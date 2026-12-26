# Don't Drop the Anime

A Roblox game in Luau, built by four people who each use their own Claude. Claude sessions cannot see each other's chats, so this file is the shared plan. Read it before changing anything.

**Pitch:** Stack anime fighters as high as you dare. Don't drop them.

Players pick up original anime-inspired fighters, carry them through a parkour course, and deliver them to a safe zone for Yen. Every level is harder than the last. Failing loses only the current delivery, never saved progress.

## Owners

| Person | Owns | First job |
|---|---|---|
| AsianPo (Js6kthesecond in Studio) | Carrying and movement: `CarryService` | Fighter stack and run timer |
| SenzTenBoi | Player data and UI: `PlayerData`, `Client`, `Hud` | Saving, upgrades, then the Anime Index |
| ninjaeshan | Map and fighters: `MapBuilder`, `FighterModels` | Parkour levels, fighter designs |
| Crisp1237 (@JuiceYT20 on Roblox) | Sound and effects (SFX and VFX): `Shared/Sounds`, `Client/Music`, `Client/MusicMenu`, `Client/SoundEffects`, `Client/Portals` and his own effect scripts | Lobby music, then portal effects |

Shared by everyone: `Server`, `Shared/Config`, `Shared/Fighters`, `Shared/Notify`, `Shared/UiStyle`.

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

**Rojo sync stays off for everyone.** Several people edit the live place at once, and a sync would overwrite their work. Claude changes scripts in Studio through the Roblox Studio MCP server, and keeps the same code in this repo. Rojo is only used on the command line, to build separate test places (`rojo build`) and for type checking (`rojo sourcemap`).

## Current state

- The live game is the `Server` / `Shared` / `Client` version. `MapBuilder` builds the map when the game starts, so it is not visible in Edit mode.
- `CarryServer` is disabled, and its map is stored as `ServerStorage.OldMap_Feature1`. `FighterConfig` and `YenService` belong to that old version.
- **Server Authority is on** (`Workspace.AuthorityMode = Server`). The server controls character movement.
- Yen is saved by `PlayerData` through `SaveStore`. Studio playtests use separate saves from the live game.

- **The live place** has everything up to #52, the new look (#51), and the new crate sounds from Crisp1237. **Published on 2026-12-23** by AsianPo (version 174), with everything that was in the live place then: also Ninja Village, the worlds and stages (#69), the new relics (#70), the loading screen, the ability hotbar, and the Raging Fox's card and cutscene. The game is private, so only people with access can play. Older notes that say "not published yet" are out of date.
- **In the live place since 2026-12-25 (version 252), and not published:** the longer parkour of the Ninja Village and the hero squad. See **Free running in the Ninja Village** and **The hero squad**. Since version 268 also auto-sell and the big leaps: see **Auto-sell, and coming back to the same stage** and **No way around, bigger gaps and big leaps**.
- **Before making the game public,** test these with two or more players and on a real phone.
- **Glitching fix:** AsianPo reported getting stuck on nothing and being thrown sideways. Bumping into other players caused it in a test with a stand-in player and mobile-like lag: 54 sudden corrections before the fix, none after. Walking, carrying, moving platforms and all five courses showed no such jumps with one player. Not tested with two real players. A likely second cause was found and fixed later: see **Climbing is switched off**.

## Technical rules

- The server controls currency, rewards, fighter ownership, upgrades and saving. Validate and rate-limit player requests.
- Never move the character or set its speed from a LocalScript. The server ignores or undoes it.
- Predicted movement mechanics go through `RunService:BindToSimulation`. Load the `rbx-server-authority` skill from the Roblox Studio MCP server first.
- Roblox changes quickly. Check the Studio MCP skills and `get_best_practices` instead of relying on memory, and flag anything you cannot verify.
- **All UI is almost black, with a bright colour of its own for every menu** (SenzTenBoi's request, `ui-redesign` and `ui-reference`, after pictures of an anime game's menus). It replaces the purple ink panels and slanted comic letters. Build every screen and sign with `Shared/UiStyle`; see **How the UI looks**. Keep text short. Every button made with `box` squashes when pressed, so don't give it another `UIScale`. Menu buttons go in `Client/Dock`, never loose on the screen.
- **The 3D world is realistic and slightly cartoony, and a little worn** (the team's decision, 2026-12-22). No studs: use round shapes, real materials, natural models, and some moss, cracks or rust. See **How the new look works**. UI has its own anime look.
- **Every player is R15** (AsianPo's request, 2026-12-24; they were R6 before). `Characters` spawns and respawns everyone, because `Players.CharacterAutoLoads` is off. Don't call `LoadCharacterAsync`, and don't rely on R6 parts such as `Torso`. Heroes are still R6. See **How players move**.
- **Everything stored on a player's `HumanoidRootPart` has to fit in 1,024 bytes.** With more attributes, Roblox gives the error `Attribute total payload exceeds 1024 bytes` in every step, and the groups in `Simulation` after that one stop working. It happened on 2026-12-24, in World 1 with the shurikens.
  - **The same limit counts for the `Player`,** which uses about 760 of them at rest. When it was full, nobody on that server was sent home any more: see **Falls that led nowhere**. So **put values that are only for show in the player's folder `Display`,** with `Shared/Display`. It has a limit of its own.
  - Measured: an attribute costs the length of its name plus 6, plus its value: 1 for yes or no, 8 for a number or a `Vector2`, 12 for a `Vector3`, and 4 plus its length for a text.
  - Roblox's own animation script takes about 400 of them, and only 78 to 103 are left when everything is in use. So use short names, don't store what can be worked out, and put several yes and no values in one number, like `SlotsHeld` in `PlayerMovement`.
- **Players pass through each other.** `Characters` puts them in the `Players` collision group. With Server Authority a device shows other players slightly late, so bumping into one felt like an invisible block and threw people up to 4.7 studs. Don't turn those collisions back on.
- Test on a phone layout. Keep the UI clear of the thumbstick and jump button.
- Fighters must be original. Do not copy real anime characters.

## How the new look works

Decided by the team, built by SenzTenBoi's Claude. **Merged (#51), and in the live place since 2026-12-23. Not published yet.** Heroes only lost their studs. Platform sizes, gaps, jumps, collisions, prices and saves have not changed.

- **`Shared/Surfaces`** gives a part its look. `Surfaces.apply(part, material)` picks a material from the colour if none is given, and makes the colour a little faded and uneven. `glow` is for lit things, `plain` for signs and heroes, and `round` and `oval` draw a block as a pillar or a pebble without changing what players bump into.
- **`Shared/Models`** lists every free model from the Creator Store once, with its maker and asset id. Only the shape and the picture are used, never scripts. `Models.prepare` turns them into real MeshParts when the server starts, so they show the bumps of their material and have their true solid shape. If that fails, a simple mesh is used instead. Leaves, palms and flowers always use the simple mesh, because only that can colour a picture. Models uploaded since 2025 draw nothing in our game, so check a new one in a test place.
- **`Decorations/Brush`** is what everything is drawn with: `Put`, `Round`, `Oval`, `Leaf` and `Model`, and the wear and tear (`moss`, `ivy`, `weeds`, `crack`, `bricks`). `Brush.hanging` is the rock under a floating island. A tool made with `solidParts` makes everything solid that is big enough to bump into, except leaves and `Flat` and `Glow` pieces. **`Decorations/Build`** has roofs, walls, windows, lanterns, gates, bridges, barrels and waterfalls. **`Decorations/Trees`** has the trees.
- **`Server/Land`** is the ground and the sea, as real terrain. A material has one colour in the whole game (`COLORS`), so look there before using one. Players walk on invisible blocks just above it on their islands, and on the terrain itself in town.
- **Course worlds** can have land under them: `Ground` gives its height, `Cover` its material, and `Plants` what grows there. Keep it below -31 within 36 studs of the middle, or a fall stops counting as a fall.
- **Wear and tear** belongs everywhere except on the edges that players jump from and land on.
- **Depth without shadows** (SenzTenBoi's request): on low graphics Roblox draws no shadows at all, so the darkest places are painted on. `Brush.gloom` darkens walls under the roof and at the foot, and `Brush.settle` puts soft shade under everything that stands on the ground. `settle` also turns grass into bare earth under low stones, so no blades grow through them. Call it once everything is in place.
- **Scenery beside a course stays walk-through,** or players could use it to skip the parkour.
- **Light:** the shade is dark on purpose, so shapes stand out. Raising `OutdoorAmbient` makes everything look flat again. `Land.setup` sets the shadows and clouds, and `Client/WorldSky` has a sky for every level and for the town. It also draws the far sea, because the terrain's sea ends 1,024 studs away.
- **Two settings can't be changed by a script.** A person has to set them in the live place: `Lighting.LightingStyle` = Realistic, and `Terrain.Decoration` = off. On 2026-12-23 `Decoration` was right, and `LightingStyle` was still Soft. Without Realistic it still works, with simpler light.
- **Our own painted ground** (Crisp1237's request, who says SenzTenBoi agreed): grass, golden grass and dirt are pictures made in Blender instead of Roblox's. They are the `MaterialVariant`s `PaintedGrass`, `PaintedLeafyGrass` and `PaintedDirt` in `MaterialService`, only in the live place and not in this repo. **Don't delete or rename them.** `Land` puts them on the terrain from its table `PAINTED`, where `Tint` sets their colour, not `COLORS`. The materials are still `Grass`, `LeafyGrass` and `Ground`, so code that checks them works as before, and parts look as before. `Terrain.Decoration` is off, so Roblox's blades of grass are gone. Tested by Claude in the live place with one player: the town, an island, low graphics on and off, the lowest graphics level, and the grass sounds. Not tested: two or more players, a real phone, and the published game. New pictures sometimes don't show right after publishing, so look at the ground then.
- `Shared/Studs` only passes parts on to `Surfaces` now, for older branches.

**Tested by Claude in separate test places, with one player and a made-up save:**
- Joining, going home, and all five levels, by eye and without errors or loading pauses. Usually 58 to 60 frames per second on SenzTenBoi's Mac, and 50 once on Level 5. Slowest frames were 19 to 48 ms, with one of 112 ms after a level change. There are about 15,700 parts in town and 28,000 to 36,000 at home, counting all six islands.
- An automatic runner delivered on 23 of 24 runs, on all five levels, in 10 to 18 seconds. The one fall was on Level 4, and that parkour then passed four times in a row.
- Falling at 7 places on every level leads home within a second. Players could stand on the new land beside a course, so that counts as a fall now too (`MapBuilder.isBesideCourse`, used by `CarryService`).
- A player dropped on 129 places in town could always walk away. An earlier check in the river and the hot spring passed too.
- 10 portal trips, both ways. Low graphics through the menu, in town on a simulated iPhone 13 and at home: nothing solid was hidden, and everything came back.
- **After adding depth and solid scenery** (2026-12-23, with #52 merged in): the automatic runner delivered on 10 of 10 parkours, two for each level. A player dropped on about 129 places in town could always walk away. Beside every course, only the platforms, the shortcut pads and the end platform are solid. Falls lead home. 10 of 10 portal trips worked. Low graphics in town rests everything, hides nothing solid, and brings it all back, at 60 frames per second.
- **In the live place**, with one player and a real Studio save: joining with the saved Yen and heroes, home by portal, a delivery, dying, and Arcane on the odds board. No loading pauses and no script errors. 50 to 60 frames per second.
- **Not tested:** two or more players, a real phone, slow internet, the shortcuts with a runner, events in the new light, reduced motion, buying in the shops, and bigger houses. There are many more parts than before, so try a phone before publishing.

## How worlds and stages work

Asked for by AsianPo and SenzTenBoi, decided by SenzTenBoi, built by SenzTenBoi's Claude (`sub-levels`). **In the live place since December 23.** Tested there with one player and the real Studio save: joining, buying Stage 2, going back to Stage 1, a delivery with the same parkour after it, and dying. Not tested: two or more players and a real phone. `CourseLayouts`, `MapBuilder`, `IslandService`, `HeroRolls`, `QuickActions` and `LevelPicker` are AsianPo's, and SenzTenBoi says AsianPo agreed.

- What used to be a level is a **world**, with its name everywhere players see it: Ninja Village, Bellfall Dunes, Shardmoon, Oddwick and Tidewall. Each has **ten stages**, simply called Stage 1 to Stage 10. In the code a world is still called a level.
- **Every stage has its own parkour, always the same one.** The random parkour after each delivery is gone. `CourseLayouts` has a row of sections for each stage, under `Stages`. `HARDER` also makes the jumps wider, the platforms smaller and the movement faster from Stage 1 to Stage 10. The first stages have three sections (four in Tidewall), and the last ones five.
- **Prices** are in `Config.Levels`, one for each stage. Ninja Village 1 to Bellfall Dunes 1 costs 60,000 Yen in total, then 500,000, 4 million and 30 million for the next worlds. SenzTenBoi wants a long grind: about 15 hours to the last world is a guess, not measured.
- **Hero chances** go up a little with every stage, up to just below the next world's. `Economy.Stages` works them out from the `Odds` of the two worlds, and lists all 50 stages in the order they are unlocked. The heroes, their income and the run time belong to the world.
- **Saving:** `HighestLevel` is still the highest world, and the new `HighestStage` is how far a player is in it. Old saves start at Stage 1 of their highest world, with everything before it unlocked. The player attribute `Progress` is both in one number, the place in `Economy.Stages`. `PlayLevel` is the world being played, and `PlayStage` the stage.
- **The Worlds button** (`Client/LevelPicker`) shows one world at a time. Tap a stage to see its chances, then play or unlock it. The next stage can also be bought with the button on the island and in the shop in town. All three use `PlayerData.buy(player, "Level")`.
- `Shared.ChooseLevel` now takes a place in `Economy.Stages`, not the number of a world.

- **Tested by Claude in a separate test place, with one player and a made-up save:**
  - An automatic runner with one hero, no boosts and no abilities finished all 50 stages, in 13 to 33 seconds. It never needed much more than half of the time limit. It fell now and then in Oddwick and Tidewall, which have the most moving parts. Tidewall Stage 9 is the hardest for it: 6 of 10 runs, mostly because of one jump from a fast raft onto a thin beam. That beam is wider now, which didn't help the runner much, because it jumps before the raft is in line. Watch that jump when people play.
  - An old save with Level 3 starts at Shardmoon Stage 1. Buying in the menu, on the island and in the middle of a run (it starts after the run). Too little Yen, locked stages and made-up requests are refused. Playing an earlier stage again. The same parkour after a delivery, and after dying.
  - The odds board, the text in the shop and the Index, and the menu on a simulated iPhone 7.
- **Not tested:** real saves, people playing it, whether the prices feel right, a full stack, two or more players, events on the new parkours, and a real phone.

## How relics work

Asked for by SenzTenBoi, built by SenzTenBoi's Claude (`ninja-relics`, on top of `sub-levels`). **In the live place since December 23.** Tested there with one player and the real Studio save: a Wooden Chest, putting a relic on and taking it off, and the menus. Not tested: sounds, two or more players and a real phone. It replaces the five old relics and three crates.

- **15 relics, all for the first world.** Five rarities of their own (Common, Uncommon, Rare, Fabled, Divine) with three relics each, and every relic has one, two or three stars. The numbers are in `Config.RelicRarities`, `Config.Relics`, `Config.ChestKinds` and `Config.Crates`, and in the tables under **Starter balance**.
- **Yen** counts for whoever wears the relic, from any world. **Power** makes an ability stronger, and only counts for heroes of the relic's own world: a ninja relic for the heroes of Ninja Village, whatever their class.
- **Limit on Power:** `Config.MaxAbilityPower` is 2, rarity and relics together. A Thunder Dash with it goes a quarter faster and higher than with a Rare hero without relics. The Heroes menu shows the strength beside the ability, such as "Thunder Dash x1.45", and "max" at the limit. `Economy.getAbilityPower` works it out, and `HouseService` puts it in `AbilityPower1` to `3`.
- **Every world gets its own chests**, which only hold that world's relics. Only the Ninja Wooden, Silver and Golden Chest exist now. To add a world's: add its relics (at least one of each rarity) and chests to `Config` with its `Level`, and a design for each in `RelicModels`. The shop and the Items menu show them by themselves.
- **Saving:** a relic is saved as its name and stars, such as `Stray Scroll|2`. Never change or remove a name once the game is out. Relics the game doesn't know are dropped when a save loads. That is how the old five disappear, without anything in return, because nobody plays yet (SenzTenBoi's decision).
- The names are SenzTenBoi's. The designs are our own originals: keep them that way.
- `Sounds.Relics` (Crisp1237's) goes by these rarities now: nothing extra for Common, then the same four sounds as before.
- **Tested by Claude in a separate test place, with one player and a made-up save:** 200,000 rolls of each chest match the tables, and the chances add up to 100%. Buying a golden chest in the shop took 100,000 Yen once. An old save with old relics loads without them. Equipping, taking off, a fourth relic, relics and chests that don't exist, and getting relics back after a sale. Yen and Power on heroes of world 1, only Yen on one of world 2, and the limit. The shop, the opening, the relic slots, the list and My Items on a simulated iPhone 7. All 18 models by eye.
- **Not tested:** real saves, the sounds (nobody has listened to them with the new rarities), Speed Rush, glide and the Robot at full strength, whole runs with a lot of Power, whether prices feel right, two or more players, and a real phone.

## How the islands work

Requested by AsianPo. Built, and tested by Claude in Studio with one player: spawning, delivering, falling, dying and changing level. Buying Levels 2 to 5 was tested by SenzTenBoi's Claude in a separate test place with a made-up save. Not tested: two or more players, and a phone.

- Every player gets their own island, with their house, a fighter stand and their own parkour course. The islands are 140 studs apart (160 on `rooftop-parkour`), one for each of the 6 players.
- **Players join in town** (SenzTenBoi's request), looking at the great portal. Falling, dying or running out of time returns them to their own island. `Town.start` returns the spawn, and `IslandService` uses it for the first character only.
- Reaching the safe zone pays out, then teleports the player back to their island. The parkour stays the same until they choose another stage.
- **Parkours:** `CourseLayouts` holds one for each stage. A world has eight or nine hand-made sections, and a stage is a row of three to five of them. A minus sign mirrors a section. A section starts and ends near the middle, has no longer jumps than the others, and nothing more than 11 studs from the middle. A course may be up to 320 studs long, with its end platform: for more, raise `REACH` in `CourseWorlds`, or its land is cut off.
- **Longer and harder parkours** (AsianPo's request, 2026-12-23): see **Level design: parkour**.
- The tests below are of the older, shorter parkours. An automatic runner finished all 25 in 10 to 16 seconds. It fell some of the time on Levels 4 and 5 until its timing at spinning bars and vanishing platforms was fixed. Joining in town, the portal home, a new parkour after a delivery, and the same one after dying also worked in the live place, and after a fall in a test place. Not tested: two or more players, a real phone, most mirrored parkours, the shortcuts on the new parkours, and a parkour change during Slippery Course.
- Buying a stage changes only that player's course. It never changes in the middle of a run.
- **Choosing a stage:** see **How worlds and stages work**. The choice isn't saved: rejoining or unlocking a stage goes to the highest one.
- **Buying a level on the island** (AsianPo's request): `QuickActions` puts a button beside the odds board, with the next stage and its price. It is green when the player can afford it, needs a short hold, and goes away once every stage is unlocked. It uses `PlayerData.buy`, like the shop in Town.
- **Equip best** (AsianPo's request): the button "Place Best" in the black strip at the bottom of the Heroes menu, in `Client/EquipBest`. It fires `Shared.EquipBest`, and `QuickActions` fills the house with the fighters that earn the most, relics included.
- Tested by Claude with one player: Equip best filled 12 of 12 spots and raised the income from 749 to 1,302 Yen a second, the island button refused a level that cost too much, and buying one worked with a made-up save. Not tested: a real purchase with the island button, two or more players, and a real phone.
- `MapBuilder` builds the islands and courses, from the parkours in `CourseLayouts`. `IslandService` handles spawning, going home and changing the course. `HouseService.getPlot(player)` says whose island is whose.
- Players can only pick up fighters on their own island.

## How decorations work

Requested by AsianPo. Tested by Claude in Studio with one player. Not tested on a real phone or with two or more players.

- `Decorations` gives each island on a server a different theme, in a new random order every time a server starts, and places everything at random.
- The eight themes are in `Decorations/Props`: Blossom Garden, Bamboo Grove, Autumn Woods, Frozen Peak, Sunny Beach, Mystic Hollow, Green Forest and Lost Desert. Each has its own tree, colours and two landmarks.
- The path, the fighter stand, the odds board and the town portal are always kept clear. Floating islets are walk-through, so nobody can use them to skip the parkour.
- To add a theme, add an entry to `Props.Themes`. Keep at least six, one for each island.
- The map has about 3,500 parts and ran at 60 frames per second on AsianPo's computer.

## How the houses look

Asked for by SenzTenBoi, built by SenzTenBoi's Claude (#57). **In the live place since 2026-12-23, not published yet.** `MapBuilder` and `Decorations` belong to AsianPo, who still has to look at it.

- `Server/HouseLooks` draws everything on and in the players' houses. `MapBuilder` still builds the floor, walls, beams and places for heroes, and calls `HouseLooks.dress`. The old look was `dressHouse` in `MapBuilder`, and is in the git history.
- **Each size has its own theme** in `THEMES`: 1 a cosy cottage, 2 a bamboo tea house, 3 a manor by the sea, 4 a blossom mansion, 5 a golden palace. Each has its own colours, painting behind the heroes, upper floors and things outside. A new house in `Config.Houses` needs a theme too.
- **Not changed:** prices, saves, the size of the rooms, and where heroes stand.
- Furniture and statues are solid. So is the painting, or the camera would slip in behind it. The upper floors are only for show.
- `Decorations` keeps the last 5 studs in front of the house free (`HOUSE_Z`), so trees don't grow into the pots and statues.
- **Parts for each house:** about 600 to 1,200, up from about 190 to 270.
- **Tested by Claude in a separate test place, with one player and a made-up save:** buying sizes 2 to 5 (each from the size below), with every hero and the name sign in the right place. A player dropped on 118 places in and around the five houses could always walk away. The game's own camera inside each house. Low graphics with size 5: nothing solid hidden, everything back. Frames per second varied a lot with how busy the computer was (30 to 60 at home), but were no lower than with the old houses in the same test.
- **Known:** many high-rarity heroes together are very bright. That comes from their own effects, and was the same in the old house.
- **In the live place**, with one player and a real Studio save (house 2 with eight heroes): joining, home by portal, a delivery, the next parkour and dying, without script errors or loading pauses, at 60 frames per second.
- **Not tested:** the other four sizes in the live place, two or more players, big houses on several islands at once, and a real phone.

## How the town and menus work

Requested by SenzTenBoi after the team test. Tested by Claude in a separate test place with one player, a made-up save and a simulated iPhone 13. In the live place, with one player and real Studio saves: portals, a crate, and a relic. Not tested: two or more players, and a real phone.

- `Town` builds one shared festival island with an upgrade shop and a relic crate shop. `Town/Ground` is its map (paths, river, hills), and `Town/Scenery` has everything on it. To add a decoration, write a design and place it with `put(x, forward, turn, design)`, where 0, 0 is the middle of the plaza. A portal on every island goes there, and one in town goes home. The server refuses to teleport anyone who is carrying fighters.
- **The town can't be seen from home** (SenzTenBoi's request). It is 6,000 studs away, past `StreamingTargetRadius` (1,024), so devices unload it. Keep it that far, and don't make its models `Persistent`. The other end starts loading when a player comes near a portal, with `RequestStreamAroundAsync` (see **How the loading screen works**). The home islands now unload while a player is in town, so scripts must cope with world parts coming and going: use tags and their added and removed signals.
- **The view around the town** (SenzTenBoi's request) is a ring of snowy mountains, with a ruined world between them and the town. `Town/Mountains` has the mountains, clouds and mist. `Town/Ruins` has the floating islands (broken gates, a pagoda, an altar, an old tree) and what stands in the sea. A few old gates, pillars and giant links are on the town's own island too. Those come from `Ruins.Designs`, and `Scenery` places them.
  - Everything is placed by its `Angle` (0 is behind the shrine, 90 to the right, 180 behind the portal) and how `Far` it is from the middle of the plaza.
  - Nobody can reach it, so it has no collisions and no shadows. Keep it within 870 studs, or devices may not load it. Keep the ring closed, because behind it is only empty sea.
  - The mountains are terrain. `Mountains.getHeight` says how high they are at each place, and `Town/Ground` writes them together with the town's own land. Far behind them stand pale mountain models.
  - **Giant chains** hold some of the islands (SenzTenBoi's request). `Town/Chains` draws them, and each island's `Chains` in `Ruins` says where they go: to a place (`To`), into the sea, over a post on the town's island (`Post`), or nowhere, because they snapped (`Hang`). The post and the end of its chain are solid. Islands that are chained to each other need the same `Phase`, so they move together.
  - `Client/TownLife` moves it all on each device: islands tagged `FloatingIsle` rise and sink with their chains, and cranes fly between them. It rests in low graphics, with reduced motion, and away from the town. Solid parts never move, because the server has to agree on where they are.
- Falling off the town puts players back on the plaza. `Client/ArrivalCamera` turns the camera after a trip, so they arrive facing the shops, and in town also the mountains. Don't move the arrival spots closer to the portal than `ARRIVE_BACK`, because it would block the camera. On top of that, `Client/PortalPull` moves the camera with the avatar for about 2.7 seconds, while the portal throws it out and it gets up.
- The portal on each island is a deep gateway with round columns (10.8 studs wide, 14.4 high, 5.4 deep), built in `Town/IslandPortal`. The one in town is a much bigger temple with a swirl on all four sides, built in `Town/GrandPortal`. Any side takes you home.
- Every swirl is an invisible part tagged `PortalSurface`. `Client.Portals` paints a dark hole with a swirling purple tunnel on it, on each device, and speeds it up while the prompt is held. It is a flat `SurfaceGui` with 32 smooth circles, placed by where the camera is so that they look deep. At home the picture is on the side the camera sees, and hides when the portal is between the camera and the player. `PortalWorlds` adds the decorations and the colours (`Shade1` to `Shade6` attributes). If you change a portal's size, change the numbers at the top of `PortalWorlds` too. Going through takes a hold of `PORTAL_HOLD` seconds in `Town`.
- A shop's prompt has a `Menu` attribute, and `ShopMenus` opens that menu on the player's device. It closes when they walk away.
- `Menus` holds every pop-up menu and keeps only one open. **`Client/Dock` holds the buttons on the left:** the wide Heroes button, four small tiles (`Dock.addTile`: Items, Index, Worlds, Music) and a gear for Settings. It also has the big Squad button above the hotbar (`Dock.addBig`) and the Yen counter: above that button on a computer, and to its right on a phone. `HousePanel` makes the Heroes, Items and Index buttons. The Heroes menu is still called `House` in the code.
- **Anime Index:** `IndexPage` has a tab for each world, with its heroes in a grid, five to a row, sorted by rarity and then name, so any number of heroes fits. It opens at the world the player is in. A hero's `Title`, if it has one, shows there and in the House menu.
- **Hero pictures:** `HeroCards` puts a model in a picture the first time it is on screen, so a long list doesn't copy every hero at once.
  - Heroes do their idle instead of bouncing and turning (AsianPo's request). Only the heroes with an idle move. See **How hero idles work**, and **Fuller, brighter hero cards** for how they are shown.
  - Heroes made of meshes can still look grey or miss details for some seconds the first time, although `HeroCards` loads them ahead.
- `HeroesPage` shows fighters as moving cards, with the selected one's details and its three relic slots. `ItemsPage` lists the relics and upgrades a player has. The bar with heroes along the bottom is gone (AsianPo's request): `Hotbar` is there now, with the three abilities.
- `HeroCards` draws the moving pictures. `FighterPictures` puts the models in ReplicatedStorage, and adds a modifier look once someone owns one. New fighter models work by themselves if they still face -Z.
- **Pets:** up to `Config.MaxPets` owned fighters can follow the player as small copies, placed or not, and matching ones count separately. The choice is saved as `Pet` on the fighter. The server sets `Pet1` to `Pet5` in the player's folder `Display` to names in `FighterPictures`, and `Client.Pets` draws everyone's pets on each device. Attributes can hold only 50 characters while Server Authority is on, so don't put lists in them. `Pets` removes lights from the copies, because five together turned the ground white.
- **Opening a chest** (called a crate in the code): the server picks and saves the relic, then sends `Notify` with the kind `Crate`, the chest's name and the relic's id. `CrateOpening` shows it over the game, with the open menu hidden, and `Hud` ignores that kind. A tap skips to the relic, and another closes it. See **How relics work**.

## How the UI looks

Asked for by SenzTenBoi, built by SenzTenBoi's Claude (`ui-redesign`, on top of `rarity-glow`). **In the live place since 2026-12-24, not published yet.** `UiStyle`, `EquipBest` and `LevelPicker` are AsianPo's, who was told on #2.

- **`Shared/UiStyle` holds the look,** so a new screen gets it by itself:
  - `box` draws a box that is lit from above, with a rim in a brighter shade of its own colour. The rim follows `BackgroundColor3`. To colour a rim yourself, set the attribute `OwnRim` on the box. A radius of 20 or more makes a panel: see-through black with a glowing rim.
  - `text` is white, round letters (Fredoka One) with an ink outline. The font has small letters. `TravelLook` has its own copy of the font, because it can't wait for `UiStyle`.
  - `leaf` makes the shape of our buttons, `round` a pill or a circle, `icon` an icon with an ink outline, `addRays` soft rays of light, and `fadeLetters` makes letters greyer towards the bottom.
  - `Colors.Accent` is gold now, not pink. Use `Colors.Red` for what needs attention.
- **`Menus.create`** gives every menu its banner, a line below it and a round red X. `Widgets.createButton` makes low and wide buttons into leaves.
- **Fixed on the way:** in a small window, Roblox's player list covered the X of the Heroes menu and took its clicks. `Menus` hides the list while a menu is open. The goal at the top hides then too.
- **The big hero in the Heroes menu has no neon behind it** (SenzTenBoi's request). The small cards do.
- **`Client/NeonBox` draws the neon squares** of heroes and relics (SenzTenBoi's request). Relics have two colours for each rarity too: silver, green, blue, purple and gold. They show in the Items menu (dark until the player has one), in the relic slots and in the list of spare relics.
  - **The dots** are thickest in the top left corner. Waves of thick dots sweep across the box all the time, one every 3 seconds and never with a pause (SenzTenBoi's request), and each dot grows and shrinks as one passes. It holds still on dark squares, in low graphics and with reduced motion.
  - The dots are three layers of text, because Roblox has no dot pattern of its own. `getPattern` makes only as many as fit in the box, and leaves out the ones outside the round corners. Longer texts than needed once took My Items from about 60 to 35 frames per second, so measure it after a change.
  - The bright edge is a frame on top of the dots, so they never cover it.
- **Tested by Claude in a separate copy of the live scripts, with one player and a made-up save, without script errors:** every menu, both shops, the cafe, My Items, sell mode, the stack panel (with made-up numbers), a message, an event banner, five made-up delivery cards, opening a chest, the loading screen, and the shop signs in town and the boards on the island, all by eye. The X of five menus closes on the first click. On a simulated iPhone 7: Heroes, My Items, Worlds, the chest shop, the Index and the stack panel, with the Heroes menu at 61 frames per second (before the moving dots).
- **The moving dots and relic colours, tested by Claude in the same way:** My Items, putting a relic on, sell mode, the Index, low graphics, and on a simulated iPhone 7 the Heroes menu, the Index and four delivery cards. In My Items about 56 frames per second with the dots and 55 without. Reduced motion wasn't tested.
- **In the live place**, with one player and the real Studio save, without script errors: Heroes, My Items, the Index, Worlds, Music and Settings, closing each with its X, and the stack panel on a real run with two heroes (dropped, not delivered). 56 to 59 frames per second in Heroes and My Items.
- **Not tested:** two or more players, a real phone, and a controller.

### Closer to the reference (`ui-reference`)

Asked for by SenzTenBoi, after pictures of another game's menus. Built by SenzTenBoi's Claude, on top of `ui-redesign`. **In the live place since 2026-12-24, not published yet.** The layout follows the pictures. **The shapes and colours are our own on purpose** (SenzTenBoi's request), so keep them that way: the banner is two slanted blades with a throwing star, buttons are leaves (`UiStyle.leaf`: two rounder corners and two sharper ones), and the colours are in `UiStyle.Themes`. Everything is drawn by our own code, and the icons are Roblox's: no artwork of the other game is used.

- **`Client/Menus` makes three kinds of menu:** `"Wide"` with columns (Heroes, Items, Index, Worlds), a normal one with a banner (Music, both shops, the cafe), and `"Plain"` in black without a banner (Settings). Everything in a menu has one fixed size, and `Menus` scales the whole menu to the screen.
- **`Client/Banner` is the long title banner.** Two smooth colours slide along it all the time, one wave every 3.5 seconds without a pause (SenzTenBoi's request). It is not the dot pattern of the hero squares. The wide Heroes button has a soft light that crosses it.
- **Every menu has two colours** from `UiStyle.Themes`: see `THEMES` in `Client/Menus`. Give a new menu a theme, and its button in `Dock` the same one.
- **`Client/Column`** is the coloured column on the right, with the name, chips, bars and boxes. The colour behind the big hero is one smooth, bright gradient from top to bottom in the colour of its rarity, without dots or blocks (SenzTenBoi's request). Now there is also a soft light on it, see **Fuller, brighter hero cards**. **`Client/Catalog`** is a whole menu with tabs, a search field, cards and that column. Items, Index and Worlds use it.
- **`Client/HeroDetails`** is the right side of the Heroes menu. The heart makes a hero follow the player, the tag sells it, and the button beside the search field shows all heroes, only those in the house, or only the others.
- **To move something in a menu,** use `Menus.animate`. It only runs while that menu is open, and holds still in low graphics and with reduced motion.
- **`UiStyle.icon`** uses a font inside Roblox (`BuilderIcons`), where the word `star` becomes a star. Roblox doesn't promise that it stays, so if it is gone, Japanese signs come instead.
- **The menu buttons are on the left**, in the middle of a computer screen and a bit higher on a phone, above the thumbstick. Keep new things on the left clear of `Dock.Width`. Yen is with the big Squad button above the hotbar. Menus cover it, so the ones in `SHOWS_YEN` show it at the bottom.
- **Measured in Roblox:** half of a `UIShadow`'s `Spread` goes to each side, and a `UIScale` doesn't scale a `Path2D`.
- **The Sprint button** (`SprintButton`, #78, Mokeesan's) gets the same look (SenzTenBoi's request): blue, and green while sprinting. `Dock.createFace` draws it. Its script isn't on this branch: the new one is only in the live place, and still has to go into #78. Tested by Claude in the test copy with one player: holding Shift, tapping on and off, and an iPhone 7 size.
  - Since players are R15, `Client/Locomotion` shows the sprint, with an animation of its own. Mokeesan's `SprintPose` was made for R6, so it is in `ServerStorage.OldPlayerAnimations` now. How sprinting works hasn't changed.
- **The arrow in town** (`TutorialGuide`, Mokeesan's) always stays above the gem on top of the big portal (SenzTenBoi's request), also when that is off the screen, such as where players join. The new script is only in the live place, and still has to go into Mokeesan's branch. Tested by Claude with one player.
- **Mokeesan's food timers** (`CafeMenu`, #75) were on the left too. In the live place they are at x 156 now, beside the buttons. That still has to go into #75.
- **Tested by Claude in a separate copy of the live scripts, with one player and a made-up save, without script errors:**
  - With real clicks: the six buttons on the left and the X of every menu. In Heroes: placing, taking out, following, a hotbar slot, the filter, the search, putting a relic on and off, Place Best, and sell mode (two heroes for exactly 1,050 Yen after a second tap, Pick All, Cancel).
  - The tabs of Items, Index and Worlds, unlocking Stage 2 (1,000 Yen once), playing Stage 1 again, and a locked stage that is refused. The music switches in both menus, the volume, a song, and Low graphics on and off.
  - Both shops and the cafe through their doors, a speed boost, two chests, the food timers, an event banner and five made-up delivery cards.
  - Every menu by eye on a computer, on a simulated 1080p screen and on a simulated iPhone 7, where all text fits. With 29 heroes in the list, 58 to 60 frames per second in the Heroes menu on both the computer window and the iPhone 7 size.
  - After the shapes and colours became our own: the six buttons on the left and their menus' X again, placing, taking out, following, the filter and the search, and every menu by eye on a computer and a simulated iPhone 7. The rest was tested just before that.
- **In the live place**, with one player and the real Studio save, without script errors: all six buttons on the left and the X of their menus, Sprint with Shift and by tapping, and picking up two heroes and dying with them.
- **Speed:** the Heroes menu shows 16 moving heroes at once. On SenzTenBoi's Mac it mostly ran at 50 to 56 frames per second in the live place, but some measurements were 14 to 43, also while the computer was busy with other programs. The Index was at 38 to 45. The small pictures and the dots cost the most, about equally. With more than six on screen, half of them move in each frame (`MANY` in `HeroCards` and `NeonBox`). That didn't clearly help. Watch this on a phone.
- **Not tested:** in the live place, placing, selling, relics, buying and a delivery with the new menus. Anywhere: real touch, two or more players, a real phone, a controller, reduced motion, and the Japanese signs by eye.

### Fuller, brighter hero cards (`fuller-hero-cards`)

Asked for by AsianPo: brighter, and not so empty, for every hero and everywhere. Built by AsianPo's Claude, on top of `ui-reference`. **In the live place since 2026-12-24, not published yet.**

- **`Client/CardArt` fills every hero card:** in the Heroes menu, the Index, the hotbar and after a delivery. Behind the hero is a bright picture in the colours of its rarity, with rays that turn slowly. In front of it are a shade for its name, sparkles (Epic and rarer), and a shine that sweeps across (Legendary and rarer). `LOOKS` has the colours. The mystery side of a delivery card has its own.
- **`HeroCards.light` adds all of that by itself,** under the neon edge and the moving dots of `NeonBox`, which SenzTenBoi asked for and which haven't changed. Only the dots are lighter now, because almost black ones looked dirty on a bright card. In such a box, `HeroCards.createPicture` fills the card, whatever size and position it gets.
- **Heroes are shown from the shoulders up,** and all faces are equally big and in the same place (`CARD` in `HeroCards`). This works because everyone's eyes are 1.6 studs above their middle, so keep that for new heroes. Hair and hats still stand out at the top. The fox has its own numbers.
- **The big pictures** in the Heroes menu and the Index are closer too (`BIG`), with a soft glow, rays and a faint sign of the hero's role behind them. **For SenzTenBoi to check,** who wanted one smooth colour there: without the call of `CardArt.addBackdrop` in `createPicture`, it is as before.
- **The light in a hero picture comes from the front now.** Roblox's own light comes from behind the heroes, so their faces were in the shade.
- **Painted heroes only use their plain picture on cards,** without the picture of the bumps. When that one doesn't load, Roblox draws the whole hero grey. In the world they can still be grey. Until the plain picture has loaded, the hero is a dark shape. A delivery card loads its hero behind the mystery side, so it is there when the card turns.
- The small marks (in the house, follows you, in the hotbar) are below each other now, because they covered faces. Long names on delivery cards get two lines.
- **Roblox draws these pictures in a low resolution, and nothing we tried makes them sharper:** a bigger picture made small again, a `CanvasGroup`, or two pictures half a pixel apart.
- **Tested by Claude in the live place with one player and the real Studio save, without script errors:**
  - By eye: the Heroes menu, the Index with heroes that are and aren't found, the hotbar, picking and cancelling in sell mode, and the nine painted heroes next to each other. With made-up deliveries: the mystery side, five cards, three modifiers, and the Wood Ninja's cutscene and card.
  - Low graphics on and off, and on a simulated iPhone 7 the Heroes menu and five delivery cards.
  - All 55 heroes on cards, only in a preview in Edit mode.
- **The Heroes menu is slow on AsianPo's computer, because of the moving dots.** With 20 heroes in the list it ran at 14 to 15 frames per second, and just as slow without the new pictures. Without the dots of `NeonBox` it was 25 to 38, and with the menu hidden 43. SenzTenBoi's Claude knows.
- **Not tested:** a real delivery, the Raging Fox's cutscene and card after this change, reduced motion, a controller, two or more players, and a real phone.

## Offensive and defensive heroes

Asked for by SenzTenBoi, built by SenzTenBoi's Claude (`hero-roles`). **In the live place since 2026-12-24, not published yet.** Every hero is Offensive or Defensive, and players no longer see a class such as Ninja or Swordsman. SenzTenBoi wants to theme the heroes' powers around this later.

- `Role` in `Shared/Fighters` says which one a hero is. Claude picked them: 30 offensive and 25 defensive. To change one, change that word.
- **It is only a label for now.** What a hero can do didn't change: `Class` in `Fighters` still picks its ability, and nothing about saving, the hotbar or balance is different.
- The icon and colour of each role are in `ROLES` in `Client/HeroCards`: a red sword and a blue shield. They are on the hero cards, in the Heroes menu and in the Index. Searching for "defensive" there finds them.
- **Tested by Claude** in a separate copy with 30 made-up heroes, and in the live place with the real Studio save, one player each time: the Heroes menu and the Index by eye. No class name is left in them.
- **Not tested:** the new title of a hero's reveal, the search, the loading tip, two or more players, and a real phone.

## How the loading screen works

Asked for by SenzTenBoi, built by SenzTenBoi's Claude (#67). **In the live place since 2026-12-23, not published yet.** Players used to land on see-through ground, because Roblox draws terrain up to about 4 seconds after it has loaded, much later than parts.

- **`Town` moves the player only once the other side has loaded** (5 seconds at most). It starts to load when they walk up to a portal, once each time, because devices drop it again after about 5 seconds. Meanwhile it sets the player attribute `Travelling`, and it checks everything again before the trip: alive, same character, not carrying.
- **`ReplicatedFirst/Loading`** is a new folder (`src/first` here), because it has to arrive before the rest of the game. Nothing in it may wait for anything outside it.
  - `BootScreen` shows the screen as soon as someone joins, instead of Roblox's own loading screen (SenzTenBoi's request).
  - `TravelLook` is what it looks like: SenzTenBoi's logo, a shrine gate, soft city lights, a tip and a turning ring. There is only one screen, for joining and for trips. The logo is the image in `LOGO`, uploaded with SenzTenBoi's account. `keepLogo` keeps an almost invisible dot of it on the screen, or Roblox would load it late on trips.
  - `Tips` is the list of tips. **Keep them true:** if you change how something works, check them.
- **`Client/TravelScreen`** decides when it opens. The controls are off until then. `isUp()` tells other scripts, so `PortalPull` and `PortalSounds` (Crisp1237's) start the landing and the whoosh when it goes away, and `Hud` waits with the message about offline Yen.
- **How long it stays** (SenzTenBoi wants the real ground to be there, not only the backup): 5 to 10 seconds after arriving at home, and 4 to 6 in town. In between, it opens once nothing new arrives close by, and the graphics memory of the terrain has not grown for 2.5 seconds. It grows in bursts while Roblox draws the ground. The first trip home after joining takes the longest.
- If `TravelScreen` breaks, `BootScreen` opens the screen after 60 seconds.
- **`Land.backup`** puts blocks that look like the ground just under the terrain, in town and on the islands (`GroundBackup`), because no script can see when terrain has been drawn. They can't be touched or hit. If you change the shape of the land, check that none sticks out. The land below the courses has none.
- **Tested by Claude in a separate test place, with one player and a made-up save:** joining, and trips both ways, with a picture at the moment the screen opened: all the ground was there on 5 of 5. Letting go early, a trip refused while carrying, dying on the way, low graphics, the offline message, a broken `TravelScreen`, and the look and the longest tip on a simulated iPhone 13. None of about 17,700 spots on the backup blocks sticks out. With the first version, an automatic runner delivered on five parkours.
- **In the live place**, with one player and a real Studio save: joining and 4 of 4 trips, with the logo there at once and all the ground there when the screen opened (about 6 to 10 seconds a trip), the offline message, a delivery, dying, and no script errors. The first version did 9 of 9 trips.
- **Seen in some tests, not explained:** a rough brown hill over part of the plaza, for 20 seconds or more. It only came while the test's own tools moved the screen away and repainted the backup. Without them it never came. If a player ever sees it, tell SenzTenBoi's Claude.
  - **A likely reason** (AsianPo's Claude, 2026-12-24): the same brown ground showed for up to half a second each time the camera came back from a cutscene, 3,000 studs above the map. So Roblox seems to draw a rough version of the terrain first. If you send the camera that far away, stay black for a moment when it comes back, like `BLACK` in `Client/HeroReveal`.
- **Not tested:** whether the logo shows for someone other than SenzTenBoi, two or more players, slow internet, reduced motion, and a real phone. The computer was too busy to measure frames per second well.

## How the tutorial arrow works

Requested by Mokeesan and built by Mokeesan's Claude. **In the live place since 2026-12-23. Not published yet.**

- `Client/TutorialArrow` draws a big cartoon arrow on the player's own device: `pointAt(target)` shows it above a part, a model or a position, and `hide()` takes it away. It bounces, grows when it is far away, and holds still with reduced motion.
- `Client/TutorialGuide` decides where it points: the big portal in town. Everyone sees it when they join, until they leave town for the first time. New players see it in town until they own their first hero. To point at more steps, change only this script.
- It is above the gem while the gem fits on the screen. From close by, such as where players join, it is low in front of the portal instead, so it is always in view and clear of the message at the top of a phone screen.
- If the gem moves, change `GEM_TOP` in `TutorialGuide`. `IN_FRONT` and `UP_CLOSE` are the places in front of the portal.
- **Tested by Claude in the live place, with one player and a real Studio save:** in view where players join on a computer and on a simulated iPhone 7, moving to the portal when walking up to it, above the gem from far away, staying put when looking away, and gone after leaving town. The new player's case was tested by changing the player's attributes on their own device.
- **Tested with two players, before it could come down in front of the portal:** both new players saw it, and it went away only for the one who got heroes.
- **Not tested:** the newest version with two or more players, a real phone, and reduced motion.

## How settings and portal looks work

Requested by AsianPo. Merged (#36), and in the live place.

- **Settings:** the gear on the left opens a menu with one row for each entry in `Client/Settings`, below the two music switches. Those are the same as in the Music menu. To add an on and off setting, add an entry to `Settings.List`, then use `Settings.get` and `Settings.onChanged` where it matters. `SettingsMenu` builds the row by itself.
- **Low graphics** (`Client/LowGraphics`) turns off particles, trails, beams, lights, shadows and screen effects. It also hides the scenery beside every course, and walk-through decorations on other players' islands. Solid parts are never hidden, so nobody bumps into something invisible. `WorldEffects`, `HeroEffects` and `PortalWorlds` stop moving things while it is on.
- **Settings are not saved yet.** They go back to normal after rejoining. SenzTenBoi's Claude has been asked for a way to save them.
- **Every portal** has cracks that glow, lanterns, magic fires, loose stones that float, and lights running round it, in all levels (`addFrame` for the islands, `addGrand` for the town, `addMagic` for both).
- **Portals match the island's level.** `Client/PortalWorlds` colours what `Town` and `Portals` build, and adds pieces and effects for each world: a lantern tree, swinging bells and a sun, crystals and moon rocks, a backwards clock with gears, or frozen waves and coral. The portal in Town only takes the colours of the level the player is on, on its banners, sign, crystals and lights. It follows the `Level` attribute on each island's folder.
- Portal effects speed up while the prompt is held, and burst when someone goes through. Pieces stay still if the player has reduced motion on. Sounds and the arrival flash are still Crisp1237's.
- **Island text** (AsianPo's request): `Client/IslandText` hides all writing on other players' islands. The label with the level and world at the start of the course is gone. A hero's title is in smaller letters below its name on the stand.
- Island text was tested by Claude with one player: only the player's own signs show, also after a trip to town and back, and all 55 heroes fit on the label. The finished label wasn't checked by eye, because Studio wasn't drawing the 3D view.
- **Tested by Claude in the live place with one player:** all five looks by eye, both portals changing with the level, travelling both ways, and low graphics on, during a level change, and off again. It hid about 11,000 of 14,000 parts and all 436 effects, and put everything back. It ran at 60 frames per second either way on AsianPo's computer. The menu was checked on a simulated iPhone 6 Plus.
- **Not tested:** two or more players, reduced motion, and a real phone, so nobody knows yet how much faster low graphics is on a slow one.

## How events work

By AsianPo's Claude. Merged (#38), and in the live place. All numbers are in `Config.Events`.

- **Events:** every 3 minutes, after a 10 second countdown, everyone on the server gets the same one for 40 seconds. **Gravity Surge** makes jumps floaty. **Spirit Storm** doubles the modifier chance. **Slippery Course** makes platforms icy, but deliveries pay x1.5.
- `EventService` picks the event and sets these attributes on Workspace: `Event` (from the countdown to the end), `EventStartsAt`, `EventEndsAt` and `ActiveEvent` (only while it is on). `CarryService` uses it for pay and luck, and `Simulation/PlayerMovement` for jumping and sliding. `Client/EventEffects` shows the banner, tint and what drifts through the air.
- **The shortcuts on the left of every course are gone** (AsianPo's request, 2026-12-23).
- **Tested by Claude in the live place with one player:**
  - A real delivery over Level 1 during Slippery Course with the x1.5 bonus.
  - An event started and ended by itself. The banner fits a simulated iPhone 6 Plus, and it ran at 60 frames per second.
- **Not tested:** the doubled luck in a delivery, two or more players, lag, and a real phone.

## How mystery heroes work

Requested by AsianPo. Merged (#39), and in the live place.

- **Nobody knows who they are carrying.** The stand and the stack show the same hooded figure for every hero, from `FighterModels/Mystery`. Names, messages and the `Carrying` attribute (now just `true`) don't say who it is, and there is no clue. Never send a carried hero's id to a device, because players can read it.
- **Each carried hero has its own habit** (AsianPo's request), in `Client/CarriedIdles`. The first lies on its belly and kicks its feet, the second waves out of the box, the third folds its arms and nods to a beat, the fourth swims through the air, and the fifth is on the lookout on top of the box. They go by place in the stack, so they give no clue. To change one, edit its function in `IDLES`.
  - `CarryPose` still decides where the heroes are. The figure needs R6 joints: `FighterModels` leaves its limbs loose for this and welds everything else.
  - The mystery model has meshes inside its limbs, which `CarryPose` doesn't see. So the legs of the fifth hero stuck through the roof of the box. `CarriedIdles` hides them now.
  - Tested by Claude in the live place with one player: all five by eye, falling, dying and running out of time while carrying, a real delivery of two heroes, and low graphics through the menu (all heroes rest, and move again afterwards). Not tested: two or more players, reduced motion, and a real phone.
- **The reveal:** after a delivery the server fires `Shared.Reveal` with a list of `Id`, `Modifier` and `New` (never owned before). `Client/HeroReveal` shows one card per hero and flips them one by one. The heroes are already saved, so nothing is lost if a player leaves. The cards stay until the player puts them away: see **Cards stay until a click**.
- **The cards look like the hotbar** (AsianPo's request, in the live place since 2026-12-23): an outline, the hero standing out of the box, the name along the bottom and the rarity below it. On a small phone the row moves right, so it stays clear of the menu buttons.
  - Tested by Claude in the live place with one player: two cards after a real delivery. With made-up deliveries: five cards by eye on a computer and on a simulated iPhone 7, where they stay clear of the goal, the buttons and the hotbar, and the layout of a single card.
  - Not tested: a real phone, and how a card turns white before a cutscene. On a small phone, the green message about the delivery covers the middle of the cards for 2.5 seconds. The old cards had that too.
- **Cutscenes are built but switched off** (AsianPo's request). To turn them on, set `CUTSCENES` to `true` at the top of `Client/HeroReveal`. Ascendant heroes share a 4 second scene in their own colours, and each of the 10 Arcane heroes has their own of 7 to 8 seconds, in `Client/RevealScenes`. `Client/RevealStage` is the film set, high above the map and only on that device. A tap skips. A new Arcane hero gets the Ascendant scene until someone adds one.
- **The Raging Fox always gets its cutscene** (AsianPo's request), through `ALWAYS` in `Client/HeroReveal`. Its id is still `GearGuardian`. **Merged (#66)**, in the live place and published.
  - `Client/FoxScene` is the scene: 9 seconds with a giant eye behind bars, then the fox at a shrine. `Client/RevealSounds` has its sounds, and turns the game's songs down while it plays.
  - **The fox's card** (AsianPo's request): `Client/FoxCard` is the burning frame, and `Client/FoxEye` the eye that darts around in it instead of a model. `Client/Drawing` has the shapes they share. The eye watches the pointer. `Client/AbilityWatch` notices the abilities, for every card that reacts to them. Hovering over the card, or using any ability (also Heavy Lifter, at a pickup), shows impact frames. There is at least a second between two of those, so the flashes stay safe. Low graphics and reduced motion have none.
  - **It stays until the player puts it away** with a click, a tap or B. Then it hops and drops out of the screen. Since 2026-12-26 all cards work like this: see **Cards stay until a click**.
  - The ScreenGui `HeroReveal` needs the `ZIndexBehavior` `Sibling`. Without it, the eye spills out of its card.
  - The fox is one mesh with bones, so its idle is in `Shared/BeastIdles` instead of `HeroIdles`.
  - Tested by Claude in the live place with one player, with deliveries that were only shown: the whole scene, skipping it, and no script errors. Afterwards the camera, walking, abilities and prompts work again, and nothing stays behind. The card on video: hovering, Double Jump, Glide, clicking and dropping. Also Heavy Lifter (by changing `StackCount` on the device), a menu, a new delivery, a Golden fox between two other heroes, low graphics, and the layout and a tap on a simulated iPhone 7. In town in Studio it ran at 31 frames per second with the card and 37 without. Drawing the card took 1.8 ms of a frame.
  - Not tested: a real delivery of the fox, Dash, a real controller (B was only fired by a script), starting a run while the card is up, reduced motion, two or more players, and a real phone. A person still has to listen to the sounds.
- **Every hero stands on neon in the colours of its rarity** (SenzTenBoi's request, `rarity-glow`): on the cards after a delivery, in the Heroes menu, the Index and the hotbar. It replaces Mokeesan's deep purple (`purple-hero-cards`) and the see-through hotbar slots and cards that AsianPo asked for. An empty slot is still see-through.
  - The big picture of the hero you select in the Heroes menu has no neon (SenzTenBoi's request, `ui-redesign`).
  - `HeroCards.light` draws it: two colours that blend, a bright edge, comic dots and light around the box. `Client/NeonBox` does the drawing and has the colours. Names on it are white, because the rarity colours can't be read there.
  - After a delivery, a card has the same violet for every hero until it flips, so its colour doesn't give away the rarity. In the Index, heroes that aren't found yet have the same colours with the light off. A hero picked in sell mode is plain red. The Raging Fox keeps its own burning card.
  - Tested by Claude in a separate copy of the live scripts with one player, without script errors: made-up deliveries of all five rarities, the Heroes menu, the Index, picking and cancelling in sell mode, and emptying a hotbar slot, by eye on a computer and (without sell mode) on a simulated iPhone 7. About 60 frames per second with the Index loaded, the same as without the glow.
  - In the live place since 2026-12-24. Tested there by Claude with one player and the real Studio save, without script errors: the Heroes menu, the Index, a full hotbar, and a real delivery of two heroes (the test moved the player to the safe zone).
  - Not tested: a card before a cutscene, two or more players, and a real phone.
- **The Wood Ninja always gets its cutscene too** (AsianPo's request), also through `ALWAYS`. Its id is still `RootQueen`. Merged (#91), and in the live place.
  - `Client/ForestScene` is the scene, a little over 9 seconds: a sunny forest, where a shadow bounces from tree to tree, spins, and leaps across the sun. Then he slams a fist into the ground, a superhero landing that shakes the screen, and gets back up. Flowers open, roots curl out of the ground, and a wooden guardian rises behind him. With reduced motion it is three still shots.
  - `Client/NinjaJump` is how he moves until he stands. To change a pose, edit `KEYS`. The trees he kicks and the jumps between them are `TOUCHES` and `JUMPS`. `getArm` keeps his arms on his shoulders, because AsianPo doesn't want a gap there.
  - **His card** (AsianPo's request): `Client/ForestCard` is a frame of living branches, leaves and flowers, with a tangle of twigs inside instead of a model. `Client/Twigs` draws the branches. When the pointer is on it, or the player uses an ability, all the wood wriggles and writhes. It stays until the player puts it away, just like the fox's card.
  - **Two of its sounds can be changed in Studio without code** (AsianPo's request): the Sounds `Landing` and `Summon` in `SoundService.WoodNinjaSounds`. Change the `SoundId`, `Volume` or `PlaybackSpeed`. The folder is only in the live place and not in this repo. **Don't delete or rename it.** Without it, the sounds in `Client/RevealSounds` play.
  - It borrows `GrassModels` and `SkyModels.Petal` from the live place, and works without them.
  - **Changed for every cutscene, in `Client/HeroReveal`:**
    - After dying during one, the camera no longer stays behind, about 6,000 studs from the player.
    - Reveals wait until the loading screen is gone. Otherwise the end of a scene brought it back: nobody could see it, but it caught every click.
    - The Sprint button is hidden too. `Client/SprintButton` switches its screen back on in every frame, so what is in it is hidden instead. A new screen that does the same needs that too.
  - **Looking at a scene without a playtest:** `Build` returns a function that shows any moment. So a script can build the scene in Edit mode, show a moment and take a picture, while others work in Studio. Particles and sounds don't play there.
  - **Grey heroes, seen in Studio:** Roblox draws a hero grey when the picture of its bumps (`NormalMap`) doesn't load. That happens to the Raging Fox, the Crow Ninja and the Wood Ninja, in the world, on cards and in menus. The forest scene uses his plain picture instead. Everywhere else it isn't fixed, and nobody has checked the published game.
  - Tested by Claude in the live place with one player, with deliveries that were only shown: the whole scene on video at 59 frames per second, skipping it in the air, closing the last shot early, and dying in the middle. The fox, a normal hero and the Wood Ninja in one delivery. The card: hovering, Double Jump, Glide, clicking it away, an open menu, and a new delivery while it was up. Low graphics through the menu on a simulated iPhone 7: 60 frames per second, and a tap puts the card away. Everything came back, without script errors. Measured: every sound plays at its moment. Reduced motion was only looked at in Edit mode.
  - Not tested: a real delivery of the Wood Ninja, one with a modifier, Dash and Heavy Lifter with this card, a real controller, two or more players, a real phone, and the published game. A person still has to listen to the sounds.
- **For sounds:** the ScreenGui `HeroReveal` has the attributes `Moment` (`Cards`, `Flip`, `Shake`, `Buildup`, `Reveal`, `End`, or a cue of a scene), `Hero`, and `Moments`, which goes up every time.
- **Tested by Claude with one player:** a real pickup and delivery of two heroes (the test moved the player to the safe zone), five cards on a simulated iPhone 6 Plus, and the cards with cutscenes off. With cutscenes on: all 10 Arcane scenes in still pictures, four of them and two Ascendant scenes in the game, no walking during a scene, everything back to normal after it, a tap to skip, and about 60 frames per second in the three scenes measured.
- **Not tested:** two or more players, a real phone, reduced motion, low graphics during a cutscene, and whether the thumbstick comes back after a cutscene on a phone. Check that last one before switching them on.

## How sound and effects work

Owned by Crisp1237, who joined on 2026-12-22. The scripts marked "to build" don't exist yet.

- **For show only.** Sounds and effects run on each player's device. They never move the character, change the game or block the way.
- **Put each new effect in its own LocalScript**, such as `src/client/MusicMenu.client.luau`. It starts by itself, so nobody has to edit `Client`.
- `Shared/Sounds` lists every sound once: a name, its title, asset ID, volume, and who made it. Other scripts use the name, never the ID.
- **Music:** `Client/Music` shuffles the songs in `Sounds.Lobby` at home and in Town, and fades to the songs for the player's level in `Sounds.Run` while `Carrying` is set (`PlayLevel` is the level). The lobby song carries on from the same place after a run. Each run starts the next song for its level. Only Level 1 has run songs so far, so runs on Levels 2 to 5 are quiet. To add a song, list it in `Sounds.List`, then put its name in `Lobby` or under its level in `Run`.
- **Music button:** `Client/MusicMenu` lets each player change the volume, turn lobby music and run music on or off separately, and choose Shuffle or one lobby song to repeat, on their device only. 50% plays songs as loud as `Shared/Sounds` says.
- **Saved music settings** (Crisp1237's request, built by SenzTenBoi's Claude): the choice, the volume, and whether lobby and run music are on come back when a player rejoins. `Client/MusicSave` sends changes through `Shared.Request`, `Requests` checks that the song is in `Sounds.Lobby`, and `PlayerData.setMusic` saves them. They come back as the attributes `MusicChoice`, `MusicVolume`, `MusicLobby` and `MusicRun` of the player's folder `Display`, which are empty for players who never changed anything. `Loaded` is there once they have arrived. Music stays quiet until the save has loaded, so players who turned it off never hear it. A saved song that has left the game becomes Shuffle. Tested by Claude with one player: the menu buttons, wrong values refused, a slow save, and a run with saved run music off in a test place with made-up saves, and leaving and rejoining in the live place with a real Studio save. Not tested: two or more players, and a real phone.
- **Grass and water** (Crisp1237's request, `Client/FootSounds`): rustling while the player walks through grass, small splashes in water, and a big one when they jump in. Only for the player's own character. It listens to the ground being `Grass` or `LeafyGrass`, so grass made of another material is silent. The volumes are in `Shared/Sounds`; Crisp1237 asked for the rustling at half its first volume. In the live place. Tested by Claude with one player, by measuring. Not tested: Crisp1237 hearing the final volume, small splashes while wading, two or more players, and a real phone.
- **Falling in Level 1** (Crisp1237's request, `Client/SoundEffects`): one short crash instead of a splash, with a thud, breaking wood and two bone cracks. It fades as soon as the player is back on the start house, and doesn't play for a reset. The other levels and the town keep the splash. In the live place since version 185. Tested by Claude there with one player, by measuring: three falls in Level 1 and one in World 2. Not tested: falling off the town, two or more players, and a real phone.
- **Patches of 3D grass** (Crisp1237's idea, `Client/GrassPatches`): short tufts that sway in the wind and bend away from anyone who walks through them, in town and on the islands. They only grow on `Grass` and `LeafyGrass`, and never in, under or against anything that can be seen, so new scenery pushes them away by itself. Off in low graphics, and still with reduced motion. The numbers are at the top of the script. The tufts were made in Blender and uploaded with Crisp1237's account. They are in `ReplicatedStorage.GrassModels`, only in the live place and not in this repo. **Don't delete or rename them.** In the live place. Tested by Claude with one player: 23 patches around the arrival spot at about 41 frames per second, 13 on an island at 54, none in or under anything, bending and springing back, the Low graphics button on and off, and no script errors. Not tested: golden grass up close, the levels, reduced motion, two or more players, a real phone, and the published game.
- **Listen to signals the game already sends**, instead of editing other people's scripts:

| Moment | Signal |
|---|---|
| Good or bad news, a crate | `Shared.Notify`, with the kind `Success`, `Fail` or `Crate` |
| Pickup, delivery, carrying | Player attributes `StackCount` and `Carrying` |
| Time running out | Player attribute `RunEndsAt`, in server time |
| Double jump and dash | On the `HumanoidRootPart`, in `time()`: `AirJumpAt` is when the last double jump was, and `DashReady` goes up when a dash starts. A dash lasts `Config.Moves.Dash.Time`. `DashEnds` doesn't exist any more |
| Hero abilities | The same for `NinjaReady` (Thunder Dash), `SwordsmanReady` (Speed Rush) and `SorcererReady` (glide). The first two last `Config.Abilities[class].Time`. `GlideEnds` is 0 again when a glide is over |
| The ten abilities of the Ninja Village | On the `Humanoid`, read with `Simulation/PowerState`: `getDo` is what the player is doing, `getScene` whether a cutscene runs, `PwAt` when it began, and `PwHit` when something bounced off |
| Changes in these times | The server can correct them by a tiny bit. That isn't a new start: see `SIGNALS` in `Client/PlayerAnimator` |
| Portals | Parts tagged `PortalSurface`, and the hold events of `ProximityPromptService` |
| Events | `Event` and `ActiveEvent` on Workspace, with the event's name |
| Finding out who a hero is | `Moments`, `Moment` and `Hero` on the ScreenGui `HeroReveal` |

- If a moment has no signal, ask the owner of that script to add one.
- **Only use audio we are allowed to use:** free audio from Roblox's Creator Store, CC0 sounds (such as SFX Mint's library) that Crisp1237 uploads, or audio Crisp1237 made. Never upload songs from anime, games or artists. Uploaded audio is private at first, so give this game permission to use it.
- **Keep it light for phones:** few particles, no fast flashing, and check `GuiService.ReducedMotionEnabled` before big movements.
- **Claude can't hear.** A person has to listen to every sound before it is marked as done.

## How the sky over the town works

Asked for by Crisp1237, built by Crisp1237's Claude. **Merged (#59), and in the live place since 2026-12-23. Not published yet.** For show only, on each player's own device.

- `Client/SkyEffects` gives the town an anime sky: a painted sky with tall clouds that drifts slowly, cartoon clouds that float over the mountains, and a laughing 3D sun with bright sunshine. The real sun and Roblox's `Clouds` are hidden there. The islands and levels keep their own skies.
- `Client/WorldSky` still decides the light and where the sun is. The laughing sun stands in the same place, so if `WorldSky` moves the sun, both move.
- **The sunshine** is six bright, see-through layers 1,900 studs away, so the mountains cover it like a real sun. To make it stronger, softer or more golden, change `GLOWS` and `RAYS` at the top of `SkyEffects`. Turning up `BEAMS` bleaches the sun's face.
- `Client/SkyLife` adds paper lanterns that rise, petals that drift past, and two flocks of swallows.
- **Low graphics** keeps only the painted sky, with the normal sun. With **reduced motion** the sky and the sun stand still, and the lanterns, petals and swallows are off.
- **The models and pictures were made in Blender** and uploaded with Crisp1237's account. The models are in `ReplicatedStorage.SkyModels`, only in the live place and not in this repo. **Don't delete or rename them.** Without them, as in a new test place, both scripts wait and the town keeps its normal sky.
- **Tested by Claude in a separate test place:** the town, going away and coming back, low graphics on and off, and the highest and lowest graphics level, at 60 frames per second.
- **Tested by Claude in the live place with one player:** joining in town, moving the camera to the islands and back, the Low graphics button on and off, about 40 frames per second, and no script errors.
- **Not tested:** two or more players, a real phone, reduced motion, and the published game.

## How the stack works

- `CarryService` decides everything: stacking, speed, the time limit and payouts. `StackClient` only plays the pickup sound.
- **Nothing permanent is at the top of the screen, and the end of a course has no name** (Crisp1237's request, `no-top-bar`): the goal (`Hud`), the panel with the stack, time, reward and luck (`StackClient`), and the SAFE ZONE sign (`MapBuilder`) are gone while Crisp1237 redesigns them. The old code is in the git history. The rules haven't changed: the time limit still runs, and `SoundEffects` still plays the last 10 seconds. Messages, the event banner and the boss bar are still there. In the live place since version 259 (not published). Tested by Claude with one player: 15 stages and a delivery in a separate copy, and a pickup in the live place.
- The server sets these player attributes for display: `StackCount`, `StackReward`, `RunEndsAt` and `Carrying`.
- Towers do not wobble or topple. AsianPo replaced that with the time limit. A bigger stack is harder because it is slower, so jumps are shorter.
- **How carried heroes are held** (Crisp1237's idea, `Client/CarryPose`): the first in both arms, two peeking out of a wooden box on the back, one under each arm from the fourth, and the fifth on top of the box. The more there are, the deeper the player crouches. For show only, on every player's own device: speed, jumps and hitboxes stay the same. It depends on the names `CarriedFighter1` to `5` and `StackJoint` in `CarryService`. In the live place. Tested by Claude with one player: the poses on a real run with five pickups, a jump, and dying while carrying, before the box was added; the box with stand-in heroes in town, where five heroes cost about 3 to 7 of 50 frames per second. Something worn on the back shows inside the box. Since players are R15 it is a module that `PlayerAnimator` uses, with the same poses: see **How players move** for the tests.
- A run lasts the level's `RunTime` in `Config.Levels` (50, 55, 60, 65 and 75 seconds) from the first pickup, and later pickups don't extend it. When it runs out, the fighters are lost and the player returns to the start. `RunEndsAt` is the end in `Workspace:GetServerTimeNow()` time, for the timer display.
- All the numbers are in `Shared/Config`.

## How heroes work

- `Shared/Fighters` lists every fighter with its role, class, rarity, level and colours. Players only see the role: the class is just the ability it has (see "Offensive and defensive heroes"). `Shared/Config` holds rarities, level odds, luck, modifiers and ability strengths.
- `HeroRolls` makes the server's random rolls. The next fighter on a stand is rolled after every pickup, and stays a secret until it is delivered.
- `CarryService` rolls modifiers on delivery, and sets `ModifierChance` on the player.
- **Abilities come from owned heroes** (AsianPo's request, 2026-12-23). Carrying a hero gives nothing. In the Heroes menu, players put the ability of any hero they own in one of three hotbar slots, whether it is in the house or not. Two heroes with the same ability can't be equipped together: the new one replaces the old one. **The ten heroes of the Ninja Village have an ability of their own:** see **The ten abilities of the Ninja Village**. The rest of this list is about the four that the other heroes give.
  - Press 1, 2 or 3 (L1, R1 or Y on a controller), or tap the slot. Ninjas give a **Thunder Dash** (a burst up and forward, see **Lightning moves**) and swordsmen a **Speed Rush** (35% faster for 5 seconds). Sorcerers glide, in the air only. Each has a cooldown in `Config.Abilities`. Robots have no button: stacks slow you less. Rarer heroes are stronger.
  - Until 2026-12-24 ninjas gave a double jump and swordsmen a dash. Everyone can do those now, so AsianPo wanted something else for these heroes. Nobody lost a hero or a slot.
  - The slot is saved as `Ability` (1 to 3) on the fighter. `PlayerData.setAbility` checks it, through the request `EquipAbility`. `HouseService` sets the player attributes `Ability1` to `Ability3` (the ability) and `Pow1` to `Pow3` (its strength).
  - `Simulation` makes one `GameplayContext` for each player with the input actions, and `Client/Hotbar` adds its buttons to them. To add a key, use `Actions` in `PlayerMovement`.
  - **The slots** (AsianPo's request) are see-through with only an outline, and big enough for the heroes to move in. The cooldown counts down in seconds below the slot, such as 3.4. Tested by Claude in the live place with one player: every number from start to end on all three abilities, and the layout on a simulated iPhone 7, between the thumbstick and the jump button.
  - Their animations and effects are in **How players move**.
  - **Tested by Claude in the live place with one player and a real Studio save:** all three abilities with real keys (still with the old double jump and dash), and one also by clicking its slot. Cooldowns hold. Equipping, swapping, taking out, made-up slots and heroes refused, and keeping them after a rejoin. The Robot ability raised the speed with five heroes from 7.7 to 11.
  - **Not tested:** real touch and a controller, selling an equipped hero, two or more players, and lag.
- **Climbing is switched off** in `PlayerMovement`. Roblox took the edges of thin platforms for ladders, so players who missed a jump hung there, stuck. With it on, players hung there in most tries. With it off, in 0 of 12. This may be the second cause of the glitching AsianPo reported.
- `Shared/Simulation` runs on the server and on the player's device. Movement mechanics go in its modules, never in a separate LocalScript. `SimulationClient` starts it on the device.
- `FighterModels.create(fighter, anchored, modifier)` copies the hero's model from `HeroModels` and adds its modifier look. See **How to edit hero models**.

## How players move

Asked for by AsianPo, built by AsianPo's Claude (#99, on top of `hero-roles`). **In the live place since 2026-12-24, not merged and not published yet.**

- **Everyone can dash and jump twice,** without any hero. Dash with Q, R2 or the Dash button beside the hotbar (`Client/DashButton`), which is above the jump button on a phone. Press jump again in the air for the second jump. The numbers are in `Config.Moves`, and `Simulation/BasicMoves` does it on the server and the player's device.
- **The parkours were made without these two moves,** so they are easier now. Nobody has changed the parkours or the time limits for that.
- `CarryService` refuses deliveries that are too quick to be real. It leaves room for dashes and the strongest Speed Rush.

**Bodies**

- Players have their own avatar as R15. All are 5.5 studs tall and bump into things with the same box, which starts as high above the floor as with R6. So the parkour is the same for everyone. `Characters` has the numbers.
- Roblox joins these bodies with `AnimationConstraint`s, which a script can't pose while a frame is drawn. So `Characters` replaces them with `Motor6D`s.
- **The camera** aims 4.4 studs above the floor (`CAMERA_OFFSET` in `Characters`), about where it was with R6. The curtain on the gate of every house hangs right there. When the camera aimed a stud higher, it covered the whole screen after each trip home. **For SenzTenBoi:** a camera that looks down between about 24 and 26 degrees is still inside the curtain, as it was with R6. Hanging it a little higher would solve that.

**Animations and effects,** for show only, on every device

- **`Client/PlayerAnimator` is the only script that moves players' joints.** Two of them would fight. It puts these on top of each other: `Locomotion` (standing, walking, running, sprinting, jumping, falling, landing), `PlayerMoves` (double jump, dash, glide, the two boosts, lifting a hero with a Robot) and `CarryPose` (carried heroes).
- **To change a move,** edit its keys in `PlayerMoves`: the seconds since it started, and the pose at that moment. `R15Pose` explains the angles, and `PoseFlow` runs the curve through the keys: see **Moves that never stop**. There are three different double jumps, and a dash looks different standing, running and in the air.
- **`ReplicatedStorage.PlayerClips`** holds the clips for standing, walking, running, sprinting and jumping, from AsianPo's asset pack. **It is only in the live place. Don't delete or rename it, and never copy it or its numbers into this repo:** the pack may be used in our games but not shared, and this repo is public. Without it, players move with Roblox's own animations.
- Roblox's own animations also show for emotes, swimming, sitting, and players more than 200 studs away.
- A pose is only there while a frame is drawn, and comes off before the physics. So it never changes a jump or what a player bumps into.
- **`Client/AbilityEffects`** has one function for each effect: a dash leaves blue shadows, a ring, ribbons and dust, a double jump rings and a puff, and each hero ability has its own colour. Low graphics turns them all off. Rings are made of beams, because a new `SurfaceGui` can show up to half a second late.
- **`Client/CameraKick`** opens the player's own camera a little for a dash or a double jump. Off with reduced motion.
- **To go back:** the old scripts `AbilityPoses`, `CarryPose` and `SprintPose` are in `ServerStorage.OldPlayerAnimations`. They only work with R6.
- **Changed in Crisp1237's scripts:** in `PortalPull` the flying copy is R15 and bends its arms and legs. `FootSounds` only has another height for the feet. The loading screen has three new tips.

**Tested by Claude in the live place with one player,** without script errors:

- Real keys: Space twice, Q, 1 and 2. Real taps on a simulated iPhone 7: the jump button twice and the Dash button.
- The server agreed with every move. High Jump (replaced by Thunder Dash since; 7.2 to 10.8 studs) and Speed Rush (16 to 21.6) start and stop at the same time on both sides, and everything goes back to normal. The glide works too. None of 1,310 physics steps saw a pose.
- An automatic runner delivered in Tidewall Stage 9 with one hero (30 seconds, 46 frames per second), and in Ninja Village Stage 1 with three heroes and real shurikens (28 seconds, 59 frames per second). It used double jumps on the roofs. Rewards were switched off, to leave the save alone.
- By eye, on video: every move, both portals, two and five carried heroes. Five heroes with a double jump and a dash ran at 53 frames per second.
- Portals both ways, dying while carrying (back after 4 seconds, and all moves work), and no effects at all in low graphics.
- **Not tested:** two or more players (so nobody has seen someone else's moves, or lag), a real phone, a controller, reduced motion, emotes, swimming and sitting, abilities at full strength, very unusual avatars, and people playing with the new moves.

## Stats, hero levels and the tutorial

Asked for by AsianPo, built by AsianPo's Claude (`stats-levels-tutorial`, on top of `normal-idle-living-hotbar`). **In the live place since 2026-12-26 (version 331), not published yet.** `PlayerData`, `Requests`, `Widgets` and `HeroDetails` are SenzTenBoi's, who was told on #2. The live versions of these also have changes of others, so don't copy them from this branch.

**Stats**

- **Every hero has two stats, Money and Power,** with a grade from D to SS. Players reroll one of them for Yen in the Heroes menu (`Client/HeroStats`). `Config.Stats` has the numbers, and the server rolls in `PlayerData.rollStat`.

| Grade | Chance | Yen it earns | Power |
|---|---|---|---|
| D | 40% | +0% | +0% |
| C | 28% | +10% | +3% |
| B | 18% | +20% | +6% |
| A | 9% | +35% | +10% |
| S | 4% | +60% | +16% |
| SS | 1% | +100% | +25% |

- A roll costs 100 Yen for a Rare hero of World 1, and more by rarity and world (`Economy.getRollPrice`). A new grade always replaces the old one, so grades from A up need a second tap.
- The limit of x2 on Power still counts. A hero sells for the same price, whatever its stats. Heroes with a stat above D aren't used up for evolving.
- **If rolls are ever sold for Robux,** Roblox's rules for paid random items apply. The chances are already shown in the panel.

**Hero levels**

- **Every hero has a level, from 1 to 50** (AsianPo's request, `hero-levels`, live since version 334). For one day players had a level themselves instead. That is gone, with its bar.
- **Each level after the first** gives 2% more Yen, 0.5% more Power (the limit of x2 still counts) and 0.1% more chance for the squad. `Config.HeroLevels` has the numbers and `Shared/Levels` the rules.
- **XP:** a delivery gives 20, plus 10 for each hero that was carried, to every hero that is in the house, in the hotbar or following the player. A stage that the squad clears gives each of its three heroes 40. The first level needs 20 XP, and each one 10 more.
- **Or pay Yen** for the rest of a level: 1.5 Yen for each XP, times what the hero earns at level 1 (`Economy.getLevelPrice`). The button is in the panel behind "Stats" and "Level" in the Heroes menu (`Client/HeroStats`), and on the Train page of the squad.
- This replaces the training of the squad. Old saves get five levels for each level of training. A hero that evolves gets the XP of the copies it used up.
- `PlayerData.addHeroXP` gives XP. It works for certain heroes, or for all that are in use.
- `leaderstats.Level` and `Progress.XP` don't exist any more.

**Tutorial**

- **Eight steps:** the portal, picking up, delivering, placing, an ability, a reroll, a hero's level and the squad. `Shared/Tutorial` lists them, `Server/TutorialService` decides when one is done, and `Client/Tutorial` shows the text and points at the place or the button.
- A step that a player has already done counts right away. Each one pays a little Yen, and the last one a golden box. Skipping pays nothing, and neither does doing it again. The Tutorial button in Settings shows it again.

**For all three**

- **Saving:** `Stats` on a fighter, `Level` and `XP` too, and `Tutorial` on the player. The device reads the step from the folder `Progress`, and not from attributes, because those of the `Player` are nearly full.
- Their sounds are some of the relic sounds (`Client/Chime`).
- The ability and leap cutscenes also hide the tutorial and the tile with friend luck now (`HUD` in `PowerScene` and `LeapScene`).
- **Tested by Claude in the live place with one player and the real Studio save,** without script errors, at about 51 frames per second:
  - 100,000 rolls match the table. With real clicks: a roll charged once and raised the income, and the second tap. A made-up hero was refused.
  - The step was still there after rejoining.
  - The portal, picking up and delivering step by step (the test moved the player to the safe zone). The other steps finished by themselves, because that save had done them. All pointers, skipping, and the texts by eye.
  - On a simulated iPhone 7: the tutorial and the Squad menu.
- **Hero levels, tested by Claude in the live place with one player and the real Studio save,** without script errors:
  - The rules by calculation, and XP only for heroes in use. A real squad trip that cleared its stage (40 XP each) and one that fell (none). A delivery, where the test moved the player to the safe zone: "19 heroes leveled up!". Levels were still there after rejoining.
  - With real clicks: three levels bought, the Tutorial button in Settings, and the squad's Train page by eye. The new step by eye. On a simulated iPhone 7 the panel scrolls, because it doesn't fit there.
  - The eyes in town from 9 and 3 studs away, in the Heroes menu and in his cutscene.
- **Not tested for hero levels:** old saves with training between 1 and 9, evolving with levelled copies, a new player's step, the Train page's button, low graphics, reduced motion, scrolling the panel with a finger, and whether the speed and prices feel right.
- **Not tested:** a really new player from start to finish, the sounds by ear, the stats panel on a phone, low graphics, reduced motion, a controller, two or more players, a real phone, the published game, and whether prices and levels feel right.

## How to edit hero models

Requested by AsianPo. **Merged (#56)**, and in the live place. **The models in `Workspace.HeroModels` are what the game uses.** The old design scripts only made the first version of them, so changing those scripts no longer changes a hero.

- **To change a hero,** open the place in Edit mode, not during a playtest, and edit its model like any other. The line-up is around the middle of the baseplate, one row for each level. Move, resize, recolour, add or delete parts, group them, scale the whole hero, or use meshes. It shows the next time the game starts, in the house, menus, pets, town and reveal.
- **Keep the model's name.** It is the hero's id in `Shared/Fighters`, not the name players see. Keep only one model with each name: put spare versions in ServerStorage.
- **Heroes face the side of the stand with the name on it.**
- **`Root`** is an invisible, locked block in the middle of each hero. The game places the hero by it, and its particles and lights are inside. If it is deleted the hero still works, but loses those effects.
- **Parts called `Face`** keep their colour when the hero has a modifier.
- **`MysteryHero`** is the figure everyone carries.
- **A new hero:** add it to `Shared/Fighters`, copy a model, and rename the copy to the new id. Or write a design script and run `Blueprints.addMissing()`, as explained at the top of `FighterModels/Blueprints`. It never changes models that exist.
- **These models are not in this repo,** only in the live place. To undo an edit, use undo or the place's version history. A place without them, such as a test place, builds the heroes from the design scripts, so they look like the first version there.
- `FighterModels/Templates` cleans up each model when the game starts: it anchors parts, turns collisions off and removes scripts. It also moves the folder to ServerStorage, so players don't download the line-up.
- **Tested by Claude in the live place with one player and a real Studio save:** all 56 models match the old ones part by part (3,749 parts), every hero with two modifiers builds, and a pickup and delivery of two heroes, with the house, cards and reveal by eye (the test moved the player to the stand and the safe zone). On copies: a hero scaled up, one without a `Root`, one with grouped and extra parts and a script, a moved spinning part, and a missing model.
- **Not tested:** an edit made by a person, meshes or a whole avatar as a hero, pets by eye, two or more players, and a real phone.

### Placeholder dummies (worlds 2 to 5)

Asked for by AsianPo, built by AsianPo's Claude (`placeholder-dummies`). **In the live place since 2026-12-24, not published yet.** Each of the 44 heroes of worlds 2 to 5 is a plain grey R6 dummy until its real model is made. World 1 and `MysteryHero` have not changed. Names, rarities, abilities, prices and saves are the same.

- **To give a hero its real model,** delete its dummy and put the new model in the same folder, with the same name. Dummies have the attribute `Placeholder`, to find the ones that are left.
- **The old models are in `ServerStorage.OldHeroModels`,** sorted by level. They are the same as what the design scripts build. To bring one back, delete its dummy and drag the old model to the same folder in `Workspace.HeroModels`.
- The dummies have no effects and no idle. They are 5% smaller than a normal R6 body, so their eyes are where hero cards expect them: 1.6 studs above the middle.
- A place without `Workspace.HeroModels`, such as a test place, still builds the old designs.
- **Tested by Claude in the live place with one player and the real Studio save, without script errors:** the game builds 44 dummies and the 11 heroes of world 1. By eye: the Heroes menu, the Index, the hotbar, a full house of 20 dummies, two followers set by hand, and a delivery that was only shown.
- Only checked in Edit mode: the final size (they were 5% bigger in that test), and the five modifiers.
- **Not tested:** a real delivery of one, two or more players, and a real phone.

## How hero idles work

Requested by AsianPo. **Merged (#66)**, and in the live place. Eight heroes of Level 1 are now rigged R6 models: RookieNinja, BeetleGuard, PaperFox, BambooBlade, MossScout, InkWitch (Zuna), NightOwl (Crow Ninja) and RootQueen (Wood Ninja). Each has its own idle: relaxed, with low arms, big slow movement and one move of its own (two bounces, a look away, a jab, a shy look, a slow reach, crossed arms, a long look to the side, a tilt of the head with both hands at his waist). AsianPo wants idles exaggerated, like in Anime Vanguards.

- `Shared/HeroIdles` holds the poses, one function for each hero id. **To give another rigged hero an idle, add a function there.** The model needs the six R6 limbs and a `HumanoidRootPart`.
- Heroes are anchored, so normal animations can't play on them. `FighterModels/Templates` puts the hero in its pose on the server, and removes its joints and `Humanoid`. `Client/HeroIdle` moves it on each device, within 90 studs, and `Client/HeroCards` does that for the pictures in menus. The statue in town holds still. Everything rests in low graphics and with reduced motion.
- **The idle only plays while a hero stands still.** Followers are the only heroes that move. When one starts moving, it blends into the straight pose of the rig within 0.15 seconds, and back into its idle within 0.2 seconds when it stops. Carried heroes hang on joints, so the idle leaves them alone. Heroes never walk, fight or die by themselves in this game, so there are no such states to handle.
- **Loops:** InkWitch repeats exactly every 4 seconds, and NightOwl every 6. Their soles reach lower than the legs of the rig, so `Lift` raises them until they stand on the ground. After a change, look at the hem of the clothes and the hair from the front and the back: legs poke through easily if the feet are too far from the body.
- **Smooth movement:** heroes jittered, because `os.clock()` is read a little earlier or later in every frame. Add up the length of each frame instead, as `HeroIdle` does. Keep movements round too: a sharp turn, such as `math.abs(wave())`, looks like a jitter.
- **Modifiers and the bronze statue:** the picture on a painted hero hides the colour of its parts. So `FighterModels.addCoat` puts a slightly bigger, see-through coat over them. Without see-through, the part loses its picture, which makes the statue bronze.
- Faces are part of the head's picture, so an idle can't change an expression.
- **Zuna (InkWitch) stands with her arms crossed** (AsianPo's request, `lightning-moves`). An arm in `HeroIdles` can now have `From` and `To`: where its sleeve starts and ends. That is how arms can cross without leaving the shoulders. Tested by Claude: the whole loop from three sides in Edit mode, and in the live place her card and big picture in the Index. Not tested in the new pose: modifiers, the bronze statue, and following a player.
- **RootQueen, tested by Claude in the live place with one player:** eight moments of his 4 second loop by eye, on copies with his plain picture. Measured: the loop closes exactly, his feet stay within 0.05 studs, and the largest jolt between two frames is 0.0003 studs. Not tested: the modifiers and the bronze statue, in a house, and as a follower.
- **InkWitch (with her older pose) and NightOwl, tested by Claude in the live place with one player:** ten moments of her loop and five of his from the front and the back, all five modifiers and the bronze statue by eye (with an earlier pose), and their cards after a delivery that was only shown. Measured: both loops close exactly, feet never slide, and the largest jolt between two frames is 0.002 studs. As followers: walking, stopping, jumping, respawning, carrying and dropping. Twelve copies at once moved at different moments, and after replacing them five times and removing them, nothing stayed behind. 60 frames per second. No script errors.
- **The first five, tested by Claude in the live place with one player:** all by eye at several moments, normal and with Golden and Storm, the bronze statue, and measured moving. The largest jolt between two frames went from 0.086 to 0.017 studs. The feet stay within 0.05 studs of their place. A small copy (pet size) moves too, checked with the first, calmer version. 58 frames per second with 20 of them close by, 15 of those holding still.
- **Moving pictures cost speed.** On AsianPo's computer in Studio, the Heroes menu ran at 31 frames per second with four moving heroes, and at 43 with the same heroes holding still. Two moving heroes in the hotbar were not measured. Check this on a phone.
- **Not tested:** in a house, low graphics, reduced motion, two or more players, lag, and a real phone.

## How the worlds work

Requested by AsianPo. **Merged (#34).** All worlds, names and heroes are our own originals.

| Level | World | Its rarest hero |
|---|---|---|
| 1 | Ninja Village (called Iwagao Village before): a builders' and potters' village under faces carved in a cliff | Ancient Ninja |
| 2 | Bellfall Dunes: midnight dunes, whale bones of glass and a giant cracked bell | Shiro, the Last Bell of the Dead |
| 3 | Shardmoon: white dome houses, blue trees and a green river | Vorr, the Star Breaker |
| 4 | Oddwick: a crooked town at midnight | Dante Vex, the Midnight Tailor |
| 5 | Tidewall: a sea fort of coral and frozen waves | Captain Marrow, the Storm Tyrant |

- `CourseWorlds` turns the plain platforms into part of the world (stumps, bells, moon rock, rooftops, clocks and rafts), and adds arches, scenery and a landmark behind the safe zone. All of it is walk-through, so nobody can use it to skip the parkour. The jumps themselves have not changed.
- Anything wider than its platform must stay well below the top, so it never looks like a place to land. Looks on moving platforms are welded to them.
- `WorldVfx` makes the particles, light beams and lights, and marks parts that swing, float or turn. `Client/WorldEffects` moves those on each device, and plays a burst when you land on a platform.
- Each world has six heroes: two Rare and one of every other rarity. They have a `Title`, and `World = true`. The 25 older heroes stay in the game, because their ids are saved.
- `HeroRolls` picks the rarity first, with the same odds as before. Then `Config.WorldHeroShare` (75%) decides whether it is a hero of that world.
- To add a hero, see **How to edit hero models**. To write a design script for one, add it to `Shared/Fighters` and give it a design with the same id in `FighterModels/Designs`, `WorldHeroes1` or `WorldHeroes2`. `Kit` makes the blocks and `Pieces` has shared faces, hair and clothes. `Effects` adds the effects for its rarity, and `Client/HeroEffects` moves them on each device.
- **Tested by Claude with one player:** all 55 heroes build without errors, 10,000 rolls on Level 2 landed close to the table, all five worlds were checked by eye, and one hero was picked up and delivered. The test moved the player to the safe zone, so nobody has jumped through the finished courses yet. It ran at 60 frames per second on AsianPo's computer.
- **Not tested yet:** playing each course from start to finish, four hero fixes, a stack of five new heroes, two or more players, and a real phone. Each course now has about 1,000 to 1,600 parts, up from about 20, so check phones for lag before publishing.
- **SenzTenBoi's Claude has been asked** to change `IndexPage`: it has one column per rarity, so heroes of the same rarity cover each other.

### Names on Level 1

SenzTenBoi chose new names on 2026-12-23 (#58). **In the live place, not published yet.** Checked there with one player: the Index, the Levels menu, and the placed heroes. Only names changed: the saved ids, looks, classes, abilities and chances are the same, so nobody loses a hero.

| Rarity | New name (id) |
|---|---|
| Rare | The Chosen Ninja (`RookieNinja`), Misunderstood Ninja (`MossScout`), Pink Ninja (`PaperFox`) |
| Epic | Shy Ninja (`BambooBlade`), Depressed Ninja (`BeetleGuard`) |
| Legendary | Zuna (`InkWitch`), Crow Ninja (`NightOwl`) |
| Ascendant | Raging Fox Ninja (`GearGuardian`), Wood Ninja (`RootQueen`) |
| Arcane | Ancient Ninja (`MoonlitMaster`) |

- **Only these ten appear on Level 1** (SenzTenBoi's request). Kaede (`LeafShadow`) is retired: it can't be rolled and isn't in the Index, but players who own one keep it, and it still earns. To retire a hero, add its id to `RETIRED` in `Shared/Fighters`. Never delete one.
- The signs in `Workspace.HeroModels.Stands` don't follow `Shared/Fighters`. After renaming a hero, change its sign by hand. Never rename the models themselves: their names are the ids.
- The renamed world heroes have no title any more. They pass `true` to `add` in `Shared/Fighters` instead, so they stay as common as before.
- The code and older notes still say Iwagao, such as `CourseWorlds/Iwagao`. That is the same place.
- The designs stay our own originals. Don't make them look like characters from a real anime.

### The rooftop village of World 1

Designed by Crisp1237, built by Crisp1237's Claude (`ninja-village-rooftops`). AsianPo agreed to the changes in the map scripts. **In the live place since 2026-12-23, not published yet.**

- **World 1 is a run over the roofs of a ninja village.** Three routes (left, middle, right) meet on a big market roof halfway, and players can change routes there or over four water towers. Every stage has the same roofs in its own places: the average gap grows from about 4 studs in Stage 1 to about 6.3 in Stage 10, and the roofs get smaller.
- `Server/VillageCourse` builds the roofs, the simple invisible shapes that players stand on, and invisible walls 48 studs to each side and behind the finish. `MapBuilder.buildCourse` uses it for World 1 when `isReady()`. The old parkour in `CourseLayouts` and its look in `CourseWorlds/Iwagao` are still there, but only used without the models.
- **Players start on the roof of a round house** (`ninja-village-start`), not on the floating island. `VillageCourse.buildHome` builds it with its railings. `MapBuilder.setFloating` puts the island's land and decorations away in World 1, and brings them back exactly as they were in the other worlds. The roof is as high as the island was, so everything on it stays in the same place. The player's own house stands behind it, and the tower leaves room for its biggest size.
- **Everyone only sees their own lane.** `Client/NinjaVillage` takes the other islands off the map on that device while the player is in the village, because houses stand there now. The server still has all six. Other players who run their own course can therefore be seen between the houses.
- `Client/NinjaVillage` draws the streets, houses (22 kinds), trees and the cliff with five faces, only on the device of a player who plays World 1. It is put away in town and in other worlds. Low graphics shows fewer houses and trees.
- `Shared/VillageData` says where everything stands. It is written by a script from Crisp1237's Blender file: don't edit it by hand.
- **The 149 models and their picture were made in Blender** and uploaded with Crisp1237's account. They are in `ReplicatedStorage.NinjaVillageModels`, only in the live place and not in this repo. **Don't delete or rename them.** Without them, World 1 goes back to the old parkour by itself. Roblox turned them half around when they were uploaded, so both scripts turn them back.
- The faces are our own designs, not copies of characters from an anime.
- **Tested by Claude in a separate copy of the game with one player:** all three routes on all ten stages with robots (23 to 26 seconds, the time limit is 50), three deliveries on Stage 10, falling, the walls, changing stage and world, town and back, low graphics, and about 60 frames per second.
- **Tested by Claude in the live place with one player:** robots on all three routes of Stage 1, 5 and 10, falling, the walls, town and back, about 50 frames per second, and no script errors.
- **The start house and the single lane** are in the live place since 2026-12-24 (version 180). Tested there by Claude with one player: robots on all three routes of Stage 1, 5 and 10, the railings, falling, dying, and no script errors. Switching to World 2 and back was only tested in the separate copy, because the save in the live place hasn't unlocked it.
- **Good to know:** a jump is about 7 studs with one hero and about 4 with five, so big stacks can't make the later jumps. Stage 10 has bigger gaps than the first stages of Bellfall Dunes.
- **Not tested:** two or more players, a real phone, and the published game.

### Shurikens in the Ninja Village

**Switched off since 2026-12-26 (AsianPo's request), not deleted.** Set `group.ON` in `Shared/Simulation/Shurikens` to `true` to bring them back, and add their tip to `ReplicatedFirst/Loading/Tips` again. The beams of World 2 use the same attributes and still work. Older notes about shurikens describe how they were.

Designed by Crisp1237, built by Crisp1237's Claude (`ninja-village-shurikens`). In the live place since version 183. AsianPo agreed to the line in `Shared/Simulation` and the change in `CarryService` (told to us by Crisp1237).

- On the course of World 1 a puff of smoke appears beside the player, and 0.9 seconds later a shuriken flies out of it across where they are heading. The first smoke comes 1.5 seconds after they step onto the course, then one every 4 seconds.
- **Nothing is random**, so players can learn a run. Crisp1237 decided on 2026-12-25 that runs no longer have to be macroable, so this may change.
- A hit knocks the player aside and one hero away, the last one picked up. The run ends with the last hero.
- `Shared/Simulation/Shurikens` decides everything and holds the numbers. `Client/ShurikenEffects` draws the smoke and the shuriken. There is no sound yet.
- **Tested in a separate copy with one player:** a bot with the real controls and one hero dodged everything on the left and right routes of Stage 1 and the left and middle routes of Stage 10. Three heroes were lost one by one. World 2 has no shurikens.
- **Tested in the live place with one player:** all three routes of Stage 1, and losing three heroes.
- **Not tested:** two or more players, a real phone, and a slow connection.

### The higher stages of the Ninja Village

Designed by Crisp1237, built by Crisp1237's Claude (`ninja-village-harder-stages`, on top of `r15-moves`). **In the live place since 2026-12-24 (version 238), not published yet.** AsianPo agreed to the changes in `Simulation`, `CarryService` and `WorldSky` (told to us by Crisp1237).

- **Stages 2 to 10 have their own roofs:** more of them, smaller, and with wider gaps in every stage. Shurikens also come faster, from every 4 seconds in Stage 1 to every 2.4 in Stage 10.
- **From Stage 3: trap doors and wet spots.** A trap door drops the player into the house, which counts as a fall. On a wet spot they slip and drop every hero, and pick them up again by walking to them. `Shared/Simulation/Trips` decides both.
- **From Stage 5: night,** with ruined and burning houses, worse in every stage. In Stages 5 to 7 a red-haired ninja floats high above the finish.
- **From Stage 8: a red moon,** ten shadows on the stone wall, and the village turned around, so players run away from them.
- `Client/VillageDrama` draws the ninja, shadows, moon and fires. `Client/VillageHazards` draws the doors, puddles, the slip and the fall. It adds its pose on top of `PlayerAnimator`'s, right after it, and never moves the real character.
- **`Trips` keeps only two numbers on the `HumanoidRootPart`** (`TripAt` and `TripInfo`, 42 bytes together), because of the limit of 1,024 bytes. It never changes `WalkSpeed`: it takes back the steps of a player who is down.
- **Changed in AsianPo's scripts:** `Simulation` loads `Trips`. `CarryService` drops the heroes after a slip, lets players pick them up again without resetting the run timer, and counts a trap door as a fall. `WorldSky` has a night (`1 night`) and a red sky (`1 red`). The live `Simulation` and `CarryService` also have changes from other open pull requests, so don't copy them from this branch into the live place.
- **The 63 new models** are in `ReplicatedStorage.NinjaVillageModels` too, only in the live place. **Don't delete or rename them.** They get their colours from a `SurfaceAppearance`, which hides the glow of `Neon`: take it off a model that has to glow, as `light` in `VillageDrama` does.
- **The live place is darker than a new test place** at night, because `Land` takes half of the light from the sky. So look at a night there, not only in a copy.
- **Tested by Claude in separate copies of the game with one player:** a robot with one hero, without dash or double jump, made every jump of Stages 4 to 10 without shurikens. It then finished all three routes of Stages 4 to 10, and the right one of Stage 3, with shurikens and no hits, in 33 to 46 seconds. The time limit is 50.
- **Tested in a copy with the R15 players:** falling through a trap door with one, two and five heroes, slipping with two, delivering on Stage 8, World 2 and back, to town and back by dying, and low graphics. No script errors.
- **Tested by Claude in the live place with one player:** a slip, picking a hero up again, a trap door, a shuriken hit and a delivery on Stage 9, where the test moved the player to those places. Stages 3, 6 and 9 by eye or by measuring, World 2 and back, 56 to 60 frames per second, and no script errors.
- **Not tested:** a whole run in the live place, the way home through the town portal, reduced motion, two or more players, a real phone, the published game, and how easy dash and double jump make it. Crisp1237 hasn't approved the crash of the trap door by ear yet.

### The giant toad of the Ninja Village

Crisp1237's request, built by Crisp1237's Claude (`village-toad`, on top of `dune-parkour`). From Stage 5 a massive toad in a dark blue jacket with white trim, with a bandage around its waist, comes out of a cloud of smoke now and then. Our own design, so don't make it look like a character from a real anime.

- **Two of them in each stage, at random places** (`toad-start`). Every 9 seconds they pick two of the three long flat roofs, a side, and a place along the roof. Not the roofs before a gorge, and not the market, whose middle is higher. The number of the visit decides it, so the server and the device always agree. They stay for 5.5 seconds: smoke, a croak, the mouth opens and a red line shows on the roof, and then the tongue lies across the whole roof for about 3 seconds. Players jump over it or wait.
- **Whoever touches it is swallowed and spat out all the way back to the start** (Crisp1237's request), 3.1 seconds later. They keep their heroes, but the time of the run goes on. `PERIOD` has to stay longer than `PULLS + REACHES + TIME`, or a toad moves away with a player inside.
- `Shared/Simulation/Toad` decides everything from `time()`, so nothing is random. `ToadAt` and `ToadFrom` on the `Humanoid` are when and where a player was caught. `Client/ToadScene` draws it, and turns the camera to it (not with reduced motion). The numbers are at the top of `Toad`.
- `Client/ToadScene` takes the houses and trees away while a toad sits there, and puts them back when it leaves. `Client/NinjaVillage` marks what always stays with `Stays`.
- **Changed in AsianPo's scripts:** `Simulation` loads `Toad`. `Parkour` and `Shelter` leave a player alone who was swallowed: no moves and no shurikens. `BossChase` ends the chase then, and it begins again from the start. Otherwise the Lantern Maw would catch everyone who is spat back.
- **The 8 models** are in `ReplicatedStorage.ToadModels`, only in the place and not in this repo. **Don't delete or rename them.** Without them there are no toads, and nobody is caught. The first version is in the live place since 2026-12-26 (version 273). The random places and the way back to the start (`toad-start`) are there since version 275. Tested there with one player: swallowed twice in Stage 10 with two heroes and the boss behind.

### Free running in the Ninja Village

Asked for by AsianPo, built by AsianPo's Claude (`rooftop-parkour`, on top of `r15-moves`). **In the live place since 2026-12-25 (version 252), not published yet** (#107), together with the hero squad. Crisp1237 agreed to the new routes, and AsianPo decided not to wait for an answer about the longer village. Only World 1 has it, because the other worlds are waiting for their new maps. It plays like a parkour game over rooftops.

- **Moves start by themselves** when a player runs or jumps at something: vaults, wall runs, wall climbs, hanging from edges, bars, ziplines, drums that throw players up, and jumps from wall to wall. Slide or roll with C, do a trick with F (B and X on a controller), or use the two buttons beside Dash. `Shared/Simulation/Parkour` decides everything, on the server and the player's device. Its first lines explain the parts, and all numbers are in its `Numbers`.
- **Style:** moves in a row give points and flow, and a delivery pays up to 50% more for them.
- **Falls stay risky** (AsianPo's request): a fall still loses the carried heroes. Deep drops need a roll, or the player stumbles or falls over.
- **Quick time events** (AsianPo's request): pressing all keys at the seals (see **Lightning moves**), kicking a shuriken away, and rolling after a deep drop. `Client/QuickPrompts` shows the key, and tapping it always works. Meanwhile `Client/QuickFocus` turns the screen grey, blurs the background, zooms in, and makes the music slow and muffled. `Simulation/Shelter` keeps shurikens away in the alleys and during these events.
- **State is kept on the `Humanoid`,** in attributes that start with `Pk`, because the `HumanoidRootPart` is almost full.
- **New routes for all ten stages** in `Shared/VillageRoutes`: Roofs, Alley and High. Each stage is a row of five sections in `STAGES`, with wide roofs in between where players can change routes. `Server/VillageRoofs` builds them from Crisp1237's houses.
- **Longer and wider** (AsianPo's request): 511 studs instead of 276, and the outer routes are 46 studs from the middle, with plain roofs between them. `Shared/VillageSize` stretches Crisp1237's village around that, and `VillageData` hasn't changed.
- **To go back** to Crisp1237's village and routes, set `VillageSize.On` to `false`. The moves stay, and so does the longer run time.
- **Also changed:** the run time of World 1 is 95 seconds instead of 50. The islands are 160 studs apart instead of 140, in all worlds. In the other worlds, `NinjaVillage` takes the neighbours' villages off the map on that device. `VillageCourse.build` can be given a size, and works as before without one.
- **For new sections:** keep wet spots out of the way to a drum, and don't put the solid part of a drum higher than its roof, or runners lose their speed at its side.
- **Tested by Claude in a separate copy with one player:**
  - A robot made all three routes of the longer course on all ten stages, mostly without shurikens, traps and wet spots, in 26 to 34 seconds. Some falls on the way showed mistakes in the moves and the course. Those are fixed, and the places that failed passed several times afterwards.
  - Whole runs with everything on: Stages 1, 5 and 8 were delivered with one to four heroes, and Stage 6 with four of five left after 52 seconds. In Stages 7, 9 and 10 the robot slipped or was hit, and reached the finish without heroes, so nobody has delivered there yet. It fell once in Stage 10, and once it ran out of time in Stage 6, probably because it got stuck.
  - Worlds 2 and 3 and back, low graphics, `VillageSize.On` off, and Stages 1, 5 and 9 by eye. 48 to 60 frames per second. No script errors.
  - After merging the bone desert (#106): two deliveries, and changing worlds. World 2 had its older look there, because that copy doesn't have the new models.
- **Not tested:** people playing it, so nobody knows yet if 95 seconds feels right. The two new sounds (`TimeSlow` and `TimeWhoosh`) by ear, the prompts for shurikens and landings by eye, touch, a controller, reduced motion, a slow connection, two or more players, six villages at once, the bone desert next to a village, and a real phone.
- The branch `rooftop-worlds` has parkours like this for Worlds 2 to 5. They are on hold until those worlds have their new maps.

#### Longer, taller walls and no puddles

Asked for by AsianPo, built by AsianPo's Claude (`longer-walls`, #115, on top of `squad-legacy`). **In the live place since 2026-12-25 (version 258), not published yet.** Where it differs from the notes above, this is newer.

- **Walls to run along** are 33 to 38 studs long instead of 21 to 25 on the High route, and 31 to 35 instead of 20 to 25 in the alleys. Two walls in a row are 41 to 45 instead of 30 to 33. They reach 21 studs above the roofs instead of 12.5, and 14 below instead of 7.
- **A wall run** lasts 2.1 seconds instead of 1.25, and goes up about 5 studs instead of 4 (`WallRun` in `Numbers`). This counts for every wall in the village, not only for these. Don't raise `Up` much: with 8.5, runners flew over the next roof.
- The roofs before and after the walls are a bit shorter, and Banners and Zigzag have one roof less on the High route. The course is as long as before, and no other jump got longer.
- **Crisp1237's puddles are switched off, not deleted:** set `PUDDLES` in `Shared/VillageRoutes` to `true` to bring them back. Trap doors stay.
- **Tested by Claude in the live place with one player,** without script errors:
  - A robot with real inputs and no heroes made all 25 wall sections of the ten stages, each to its end.
  - With five heroes and without the Robot ability it made the walls of Stages 1, 7 and 10. It needed the double jump at the drums, which were like that before. The double wall of Stage 10 worked on one of two tries, so that is the hardest spot for a full stack.
  - The walls of Stage 1 by eye, at 58 frames per second.
- **Squad menus on a small phone:** the Push or Bank question is at the bottom of the screen now while a menu is open, so the tabs and the X stay free. Checked on a simulated iPhone 7: all four tabs, the Legacy menu, that question, and the bar of the Lantern Maw.
- **Low graphics:** no effect stays on, the squad is only a marker, and the Lantern Maw has no smoke or light.
- **Not tested:** whole runs on the new walls, people playing them, reduced motion (a script can't switch it on), two or more players, a real phone, and the published game. On a small phone, the row of keys for the seals covers part of the Trick button.

#### No way around, bigger gaps and big leaps

Asked for by AsianPo, built by AsianPo's Claude (`big-leaps`, #118, on top of `auto-sell`). **In the live place since 2026-12-25 (version 268), not published yet.** Where it differs from the notes above, this is newer.

- **No way around:** the rows of plain roofs between the three routes are gone, because players ran over them past everything hard. Players can only change routes on the shared roofs. Every second house of the row beside the street is gone, and the others stand about 30 studs from the outer roofs (`VillageSize`). Houses that are only scenery can't be stood on. AsianPo wants the village to stay full, so don't take away more.
- **Gaps** are up to half as wide again: about 5 to 10 studs. With one hero every jump works with the double jump. `WIDER` and `WIDEST` in `VillageRoutes` hold the numbers.
- **Longer:** 746 studs instead of 511. Stages 1 to 3 have six sections, and the others five longer ones. The run time of World 1 is 140 seconds instead of 95.
- **Two gorges in every stage,** about 50 studs wide. Running through one of the three gates at the edge shoots the player across. That is the move `Soar` in `Simulation/Parkour`, on the server and the device. Time really is slower in the middle of it.
- **The film:** `Client/LeapScene` shows the leap in one shot with black bars, only to the player who leaps. They roll out of the gate, open their arms, spin, flip, and land on one knee. `ParkourPoses` has the moves, and `ParkourEffects` the ribbons of light and the cracks. Menus, buttons and the event banner are away meanwhile.
- **To switch it off** (AsianPo's request): "Leap cutscenes" in the Settings menu. Then it is a quick leap of 1.6 seconds with the normal camera, like with reduced motion.
- **A key to land well** at the end of the leap. A missed key only costs the bonus, because every route goes over the gorges. No shurikens come during a leap.
- **A rare find:** a perfect landing while carrying heroes has a 6% chance of a golden box (`Config.Leap`). The player gets it at the safe zone, through `PlayerData.addGolden`. Not while rescuing a squad.
- **The course helps players to land where they should,** fast ones and slow ones. A jump that would go over the next bar is lowered, so they catch it. Drums throw them onto the next roof or drum while they press forward, always equally high, also when they jump on it. Jumps from wall to wall are level. The numbers are in `Numbers`: `Swing.Aim`, `Bounce`, `Launch` and `WallJump`.
- The trap door in the alley of "Banners" is beside the middle now, because drums throw players to the middle.
- **The ground** of the village is longer than 2,048 studs now, which a part can't be. `NinjaVillage` draws it with a `SpecialMesh` instead. **The id of its picture is in `PICTURES` there,** because a LocalScript isn't allowed to read the picture of a `SurfaceAppearance`. Studio's own tools are. So it worked in a preview in Edit mode, but in the game the whole village was missing. If the model `Ground` gets a new picture, change that id too.
- **Tested by Claude in the live place with one player and the real Studio save,** without script errors:
  - A robot with real inputs on Stages 1, 5, 7 and 10, on all three routes except the alley of Stage 5. A whole run took it 32 to 40 seconds. With five heroes it delivered on two routes of Stage 10, and with four on one of Stage 5, also when it jumped on the single drums. It fell when an event began in the middle of a run, through its own timing, and at drums and bars before they helped.
  - The film on video, with and without heroes, and on a simulated iPhone 7. 60 frames per second in the film, and 59 over a whole run.
  - Missing the key with three heroes (all kept), one golden box that was found and paid out, the switch in Settings with a real click, and World 2 and back.
- **Not tested:** people playing it, so nobody knows yet how hard it feels. Stages 2, 3, 4, 6, 8 and 9 (only by calculation), the squad on this course by eye, reduced motion, the film in low graphics, two or more players, a real phone, and the published game.

#### One long wall, or two that face each other

Asked for by AsianPo, built by AsianPo's Claude (`facing-walls`, on top of `click-anywhere-cards`). **In the live place since 2026-12-26 (version 290), not published yet.** Where it differs from the notes above, this is newer.

- **Never two walls in a row on the same side.** A wall run is one long wall, or two that face each other, so players have to jump across. Only "Zigzag" has two. They overlap by about 13 studs now instead of 5.
- **A jump off a wall goes far to the side,** away from the wall: about 12 studs (`WallJump.RunOut` in `Numbers`). With a wall across, players still land on that one.
- **The roofs after a wall** stand 2 or 3 studs farther from it, and are wide enough for both ways to leave a wall: jumping off, or running off its end. If a drum comes next, there are two side by side (`verbs.bounce` with `true`). Do the same for new sections, or players who jump come down beside the drum.
- World 2 has the same since version 292: see **Long walls in the bone desert**.
- **Tested by Claude in the live place with one player and no heroes,** with a robot that uses real inputs:
  - Every wall of Stages 1, 7 and 10 by running off its end, and Zigzag of Stage 5.
  - Jumping off 0.5 to 5 studs before the end, onto the next roof and over the drums: Banners, Poles and Crane on Stage 1 or 7, and Stairs on Stages 7 and 10. The falls that were left came from a shuriken, which the robot doesn't dodge, or from where the test put it.
  - Zigzag by eye. All ten stages by calculation: no houses in the way, and as long as before.
- **Not tested:** people playing it, whole runs, several heroes, the squad on the new walls, the other stages with a robot, two or more players, a real phone, and the published game.

#### The ten abilities of the Ninja Village

Asked for by AsianPo with a list of all ten, built by AsianPo's Claude (`hero-abilities`, on top of `fix-fall-reset`). **In the live place since 2026-12-26 (version 311), not published yet.** Where it differs from older notes, this is newer.

| Hero (id) | Ability | What it does |
|---|---|---|
| Misunderstood Ninja (`MossScout`) | Rescue Rush | A short dash over a gap or past a hazard |
| Pink Ninja (`PaperFox`) | Chakra Punch | Punches hazards out of the way |
| The Chosen Ninja (`RookieNinja`) | Clone Boost | A clone throws the player up, also in the air |
| Shy Ninja (`BambooBlade`) | Byakugan Focus | 5 seconds: shows where the player lands and what is coming |
| Depressed Ninja (`BeetleGuard`) | Wire Shuriken | Pulls the player to a ledge nearby |
| Zuna (`InkWitch`) | Heavenly Stomp | Blasts hazards away and throws the player high up |
| Crow Ninja (`NightOwl`) | Crow Substitution | Back to the last safe place, with the carried heroes |
| Raging Fox Ninja (`GearGuardian`) | Nine-Tails Rampage | 8 seconds: three times as fast, jumps twice as high |
| Wood Ninja (`RootQueen`) | Deep Forest Emergence | 10 seconds: roots grow into a path to the next big roof |
| Ancient Ninja (`MoonlitMaster`) | Perfect Susanoo | 10 seconds of flight inside a giant guardian. Jump goes up, slide goes down |

- **Which hero has which** is `Ability` in `Shared/Fighters`. Names, times and cooldowns are in `Config.Abilities`, and all other numbers in `Simulation/Powers/Numbers`.
- `Shared/Simulation/Powers` moves the player, on the server and the device. `PowerState` keeps what happens, in attributes that start with `Pw` on the `Humanoid`. `Places` finds ledges and safe places, and `Roots` makes the path.
- **Hazards that they clear:** spinning bars, toads, the Lantern Maw, and the beams of World 2.
- **On the device:** `PowerMoves` has the poses, `PowerEffects` the effects, `PowerRoots` the path, `PowerFocus` what Byakugan Focus shows, `PowerSounds` the sounds, and `PowerScreen` the impact frames. Low graphics turns the effects off, so the guardian can't be seen then either.
- **Cutscenes** for Ascendant and Arcane (`Client/PowerScene`): 2 to a little over 4 seconds, only for the player who uses the ability. The black bars swing to new places with every shot: `Gap` is how far they are from the middle, and `Tilt` how they are turned. "Ability cutscenes" in Settings switches the scenes off.
  - **The run timer and the Lantern Maw stand still meanwhile,** and the scene doesn't count for the best time.
  - A new screen on the game's HUD has to go in the list `HUD` there, or it shows on top of the scene.
- **The guardian** (`Client/PowerGuardian`) hits with its whole body, in a chain without a stop: right claw, left claw, one claw from below, and both fists from above. The end of each hit is the start of the next. The stances are in `CLAW`, `RISE` and `SLAM`, and the order and times in `CHAIN`. The player inside does the same.
  - `ReplicatedStorage.GuardianModel` is its armour, made from about 1,000 small parts and only in the live place. **Don't delete or rename it.** To change the armour, change `sculpt`, run `bake()` in Edit mode, and look at it in the game. Without the model it is built from the small parts, which is slower.
  - It rises over walls by itself while the player flies straight ahead. It also stays about 5 studs above every roof (`Hover`), because trap doors caught players who flew lower.
- **How animations should look** (AsianPo's rule, for every animation): over-exaggerated, clean, and always looking ready to attack.
- **The squad** still goes by the class of a hero. Its skills have their own names now, because not every ninja has Thunder Dash any more: Trailblazer, Quick March, Safe Landing and Heavy Lifter.
- **Tested by Claude in the live place with one player and the real Studio save,** without script errors. The test put the abilities in the slots by itself:
  - All ten with real keys. Nine of them on video in their final look, and Crow Substitution only in its first version.
  - The three cutscenes with one or two carried heroes. The timer showed 136.7 seconds before and after the longest one. Mostly 50 to 60 frames per second, with single slow frames of about 20.
  - Flying straight ahead for 331 studs with two heroes, over the high roofs.
  - Both switches in Settings with real clicks, and a delivery with the abilities in the slots (the test moved the player to the safe zone).
- **Not tested:** the sounds by ear, equipping them in the Heroes menu after the last changes, the last change to the fox's first pose by eye, whole runs, other worlds, reduced motion, a controller, touch, two or more players, a real phone, and the published game.

##### The backflip of Deep Forest Emergence

Asked for by AsianPo, built by AsianPo's Claude (`forest-backflip`). **In the live place since 2026-12-26 (version 317), not published yet.** Where it differs from the notes above, this is newer.

- **The Wood Ninja's ability is a real backflip now, and then a punch into the ground.** He swings his arms, jumps off, tucks, opens, lands in a deep squat, winds up and punches. The forest breaks out when the fist hits.
- **The moments** are in `Flips` in `Simulation/Powers/Numbers`: when he leaves the ground and lands, how high he goes, and the fist. `PowerMoves`, `PowerEffects` and the path of roots follow them. The film (`PowerScene`) and the sounds (`PowerSounds`) have their own times, so change those too.
- **The cutscene takes 4.1 seconds** instead of 2.2, with a second in the air. The run timer still stands still meanwhile. Without the cutscene the punch comes after 1.46 seconds, so the roots also start that much later.
- **For show only:** the player's real character stays on the ground. `Floats` in a move of `PlayerMoves` says when no foot has to stand on the ground.
- **Someone who carries heroes punches with the right arm** and holds the hero in the left one, also with Chakra Punch. `Hands` in a move says how many hands it needs, and `PlayerAnimator` passes it on to `CarryPose`. That script still has one line of someone else in the live place, so don't copy it from here.
- **Measured by calculation:** the feet stay on the ground, the fist goes about 0.2 studs into it, and no frame stands still.
- **Tested by Claude in the live place with one player,** with real keys, on video and without script errors: the cutscene with one carried hero, and the short version without heroes. After that, only the light pillar of the short version was moved, so it no longer hides the punch. That wasn't looked at again.
- **Fixed after AsianPo reported that this cutscene didn't work:** `PowerMoves` had no move for Crow Substitution. So after using it once, `PlayerAnimator` gave an error in every frame until the player respawned, and no move showed any more. The crow has a move now, and `PlayerMoves.start` only warns when a move is missing. **Every ability in `Config.Abilities` needs a move with its id, and `Scene` behind it for its cutscene.** Tested by Claude in the live place with real keys and AsianPo's own slots: the crow, then the whole cutscene, then Heavenly Stomp, without script errors.
- **Not tested:** the sounds by ear, several carried heroes, Chakra Punch with a hero from the front, two or more players, low graphics, reduced motion, a real phone, and the published game.

#### Going home ends every move

AsianPo reported that falling didn't reset the player. Fixed by AsianPo's Claude (`fix-fall-reset`, #129). **In the live place since 2026-12-26 (version 300), not published yet.**

- **The cause:** a parkour move went on after the server had moved the player home. A swing bar pulled them back to it, also when their time was up or the stage changed. Players at the seals arrived still charging, and after a deep fall in World 3 they arrived lying on the floor.
- **After moving a player with a script, call `Parkour.reset(humanoid)` on the server.** `IslandService.sendHome` and `CarryService.startRescue` do it.
- Bars and ropes also let go by themselves once the player is more than 14 studs away (`TORN` in `Simulation/Parkour`).
- **Tested by Claude in the live place with one player,** without script errors: being sent home from a bar in World 2 by a stage change and by running out of time with a hero, three deep falls in World 3, jumping off a bar, and a rope in World 1. Before the fix, falls beside the courses of all five worlds led home, so only these moves were broken.
- **Not tested:** going home from the seals after the fix, a rescue, two or more players, a real phone, and the published game.

#### Falls that led nowhere, and resetting with heroes

AsianPo reported both from the published game. Fixed by AsianPo's Claude (`fix-falls-stuck`, on top of `hero-levels`). **In the live place since 2026-12-26 (version 340), not published yet.** Version 337, the published one, still has both mistakes.

- **Why falls led nowhere:** the attributes of a `Player` were full, for example with several followers. When the Lantern Maw then wanted to add `BossAt`, Roblox gave an error, and that ended the loop in `CarryService` that watches all players. From then on nobody on that server was sent home, could deliver or ran out of time.
- **Now** every player is checked on their own (`checkSafely`). Whatever goes wrong, a fall still ends the run and leads home, and there is a warning in the log.
- **`Shared/Display`** keeps values that are only for show in a folder in the player: followers, their Yen, the music settings, the boss, and the style points and time of a run. Changed for it: `PlayerData`, `HouseService`, `Pets`, `MusicSave` and `IncomeTags` (SenzTenBoi's), `PortalPull` (Crisp1237's), and `BossChase`, `BossClient`, `ParkourHud`, `SquadRescue` and `SquadService`. `IncomeTags` is only in the live place, so its change isn't in this branch.
- **Dying and resetting:** `Client/Faint` lets the player buckle and fall flat, and the heroes go down with them. Before, the heroes hung in the air and the player stood stiffly for 4 seconds, because these bodies don't fall apart. It is for show only.
- **Resetting during an ability or leap cutscene** gives the camera back the way the player looked before. It used to end up under the floor until they were back.
- **Tested by Claude in the live place with one player,** without script errors:
  - Before the fix: with full attributes and a hero in hand, a fall on Stage 10 led nowhere. After it: home in 0.7 seconds with full attributes and three heroes, and also in a normal fall.
  - Resetting through Roblox's menu, on video: with four heroes at the stand, and with three in the middle of Perfect Susanoo. Picking up heroes works again afterwards.
  - The boss with its bar and its bite, the Yen above a follower, and the music settings arriving when joining.
- **Not tested:** changing the music and rejoining, a rescue, style points and a portal trip after the move to `Display`, resetting during the big leap, dying in the air, low graphics, reduced motion, two or more players, a real phone, and the published game. A follower sinks into the floor when its player resets during an ability.

#### Lightning moves

Asked for by AsianPo, built by AsianPo's Claude (`lightning-moves`, #126, on top of `facing-walls`). **In the live place since 2026-12-26 (version 294), not published yet.** Where it differs from older notes, this is newer.

- **Thunder Dash replaces High Jump** for every hero with the class `Ninja`, in all worlds. Nobody lost a hero or a slot. The player bursts up and forward, lying flat in the air and spinning around their own length, with lightning around them.
  - With a strength of x1.5 it went 23 to 31 studs far and about 9 high in the tests. It has a cooldown of 6 seconds. The numbers are in `Config.Abilities.Ninja`. `Simulation/BasicMoves` does it on the server and the device, `PlayerMoves` has the spin, and `AbilityEffects` the lightning.
  - It works on the ground and in the air, but not in the middle of a parkour move. It makes gaps easier than High Jump did.
- **The seals in the Ninja Village:** players press all keys while they stand at the edge, before the jump. Then they turn into a bolt of lightning, which shoots from seal to seal to the next roof in 0.3 to 0.5 seconds.
  - Three seals give about 3 seconds for all keys, and five about 4. Done in the first half of that time, it is perfect: golden lightning and more points.
  - A wrong key, or running out of time, throws the player back on the roof. They stumble, keep their heroes, and can try again with new keys. Someone who jumped at the seals first charges in the air, and falls after a mistake.
  - `Simulation/Parkour` has the two moves `Seals` (the keys) and `Bolt`, and `Numbers.Seals` the numbers. No shurikens come during either.
  - The character, the carried heroes and the box are only hidden on the screen during the bolt. The camera waits behind for a moment, so the player sees the lightning leave (`CameraKick.trail`), but not with reduced motion. In low graphics there is no lightning, and the character stays visible.
- **Six new sounds** (`Client/LightningSounds`), all from ProSoundEffects on the Creator Store: `LightningDash`, `Charge`, `Key`, `Strike`, `Rush` and `Fizzle` in `Shared/Sounds`. Only for the player's own moves. **Nobody has listened to them in the game yet.** Crisp1237 can swap them.
- **Tested by Claude in the live place with one player and the real Studio save,** without script errors, mostly with inputs from a script:
  - The three seals of Stage 1: perfect, a wrong key, too late, and jumping at them first. With two carried heroes, who were there again afterwards. The five seals of Stage 10, perfect and slower.
  - Thunder Dash standing, running and in the air, and with the real key 1. It and the seals on video, frame by frame.
  - Low graphics, at 60 frames per second. The `HumanoidRootPart` had about 830 of its 1,024 bytes in use.
- **Not tested:** the sounds by ear, a wrong key in the air, the seals with real keys or taps, the other stages with seals, whole runs, Thunder Dash in other worlds, reduced motion, a controller, two or more players, a real phone, and the published game.

#### Moves that never stop

Asked for by AsianPo, built by AsianPo's Claude (`hero-abilities`, #130). **In the live place since 2026-12-26 (version 314), not published yet.** AsianPo doesn't want any animation to stop or look stiff, so keep it that way in new ones.

- **`Client/PoseFlow`** turns a list of poses into one movement. Before, a move braked at every pose, and often held one. `PlayerMoves`, `PowerMoves` and `ParkourPoses` all use it.
  - The same pose in two keys isn't a stop: the body coils a bit deeper, or follows through. The hips lead, and the chest, arms and hands come after them.
  - With a loop, the last key flows into the first. `liven` adds breathing on top.
- Players stood in a fighting stance until later that day. Now they have a normal idle: see **A normal idle, and a new walk and run**.
- Speeds, jumps and what players bump into haven't changed.
- The live `PlayerAnimator` has one change that isn't in this branch (`MaxAbilitySlots`), so don't copy it from here.
- **Measured by calculation:** the abilities stood still for 40 to 87% of their time before, and 0 to 2% now. Tricks went from about 44% to 0. The Robot's lift (34%), the quick leap without the film (16%) and the glide (16%) still have calm moments.
- **Tested by Claude in the live place with one player,** without script errors:
  - All ten abilities with real keys, on video. The guardian's whole chain, and a full flight of 10 seconds over the trap doors of Stage 10 with one hero, who was still there at the end of it.
  - Double jump, dash, Speed Rush, slide, a trick and Thunder Dash on video. The stance into running, jumping, landing and dashing, and picking up a hero. In the stance both feet stay within 0.05 studs of the floor, at 59 frames per second.
- **Not tested:** the other parkour moves by eye (only by calculation), the stance with other avatars, on slopes and on moving platforms, several players, low graphics, reduced motion, a real phone, and the published game.

##### Smooth from one move to the next

Asked for by AsianPo, built by AsianPo's Claude (`smooth-moves`, on top of `forest-backflip`). **In the live place since 2026-12-26 (version 321), not published yet.** For show only: speeds, jumps and what players bump into haven't changed.

- **`Client/PoseGlide`** is the last step before a pose is put on a player. A move used to cut into the next one within 0.04 to 0.1 seconds, which looked like a snap. Now each joint goes on the way it was going and eases into the new pose, with a little follow-through. Calm movement stays exactly as it was drawn, without delay. `LIMIT`, `PULL` and `CALM` at the top say how soft it is.
  - New moves get this by themselves. It comes before the feet are put on the ground, and before `CarryPose`.
- **Heroes who leave a player's arms,** after a delivery or a fall: the arms come down in 0.36 seconds instead of in one frame (`letGo` in `CarryPose`).
- **The squad** runs with a lean, a twist and arms that come later. It jumps in long strides, gives way when it lands, leans into turns, and cheers with both arms up at the end (`SquadRun`).
- **Followers** hop in round curves, and lean and sway while they run. `Pets` is SenzTenBoi's, who was told on #2. Its live version has lines for the Yen above their heads that aren't in this branch, and so does `CarryPose` for bigger stacks. So don't copy either from here.
- **Measured by calculation,** 58 moves and changes between them at 60 frames per second: joints that jump 30 degrees or more in one frame went from 149 to 13, and hard jolts from 1,373 to 71. Hits are as fast as before. Hands stay within 0.01 studs of bars and ropes once they hold them. The eight hero idles were already smooth, so they haven't changed.
- **Tested by Claude in the live place with one player,** with real keys, on video and without script errors:
  - Stance, dash, running, double jump, a trick, slide and Heavenly Stomp: no jumps and no frozen frame in 664 frames, at 60 frames per second.
  - With two heroes: the whole cutscene of Deep Forest Emergence, running, a double jump, and losing them in a fall. 56 frames per second.
  - Two followers, and a real squad of three on Stage 10 for about 9 seconds.
- **Not tested:** the squad's landing, cheer and fall by eye, the other parkour moves and abilities by eye (only by calculation), a real delivery, several players, low graphics, reduced motion, a real phone, and the published game.

##### A normal idle, and a new walk and run

Asked for by AsianPo, built by AsianPo's Claude (`normal-idle-living-hotbar`, on top of `smooth-moves`). **In the live place since 2026-12-26 (version 325), not published yet.** Where it differs from the notes above, this is newer.

- **`Client/Gait` makes the idle, walk, run and sprint** from smooth curves, without keys or clips. AsianPo wants a normal, relaxed idle, not a fighting stance, and steps as smooth as in Anime Vanguards. Speeds and what players bump into haven't changed.
  - A foot on the ground goes back exactly as fast as the player goes ahead, so it doesn't slide. The legs are worked out from the hips and the feet, so keep the steps within the reach of the leg, or the knees snap.
  - To change how they move, edit the numbers in `GAITS`. There is a set for 5.5, 16 and 26 studs a second, and every speed in between is a mix.
  - `PlayerClips` is only used for the jump on the spot now. Keep it.
- **The big leap no longer turns the player** (AsianPo's request). The camera goes back to where they looked before. With shift lock, Roblox also turned the player along with the film's camera, so they flew sideways. `Client/FilmTurn` stops that, in the leap and in the ability cutscenes. A new film needs its `hold` and `release` too.
- **Living pictures in the hotbar** (AsianPo's request): the Raging Fox and the Wood Ninja show the design of their cards there (`LIVING` in `Client/Hotbar`). They react to the pointer and to their own ability, not to other ones. After a cutscene they react once the hotbar is back.
  - `FoxCard.dress` and `ForestCard.dress` take the ability as a second value for this. Then the flames and leaves around it are smaller, and while nothing happens it only draws every second frame.
  - All slots are equally big (AsianPo's request).
  - The ScreenGui `Hotbar` has the `ZIndexBehavior` `Sibling` now, because the eye needs it.
- The live `Hotbar`, `AbilityWatch` and `LeapScene` have lines of others that aren't in this branch, so don't copy them from here.
- **Measured by calculation:** a foot that is flat on the ground slides 0.0001 studs at most. At 60 frames per second there are no jumps between frames, and one hard jolt in standing, running, sprinting and a jump together.
- **Tested by Claude in the live place with one player,** with real keys and without script errors:
  - The leap with shift lock, looking 35 degrees to the side: camera and player look the same way before and after, and shift lock stays on. The same with the cutscene of Nine-Tails Rampage.
  - Standing and running on video, and running with Shift. No jump in 508 frames, at 56 frames per second.
  - The hotbar by eye, hovering over both pictures, and both abilities. 54 to 59 frames per second.
- **Not tested:** a full sprint and slow walking by eye (only by calculation), the new steps with several heroes, other avatars, slopes, two or more players, low graphics and reduced motion with the new pictures, five slots, a real phone, and the published game.

##### The Ancient Ninja's living card

Asked for by AsianPo, built by AsianPo's Claude (`ancient-ninja-card`, on top of `stats-levels-tutorial`). **In the live place since 2026-12-26 (version 331), not published yet.**

- **`Client/AncientEye`** is the eye inside: pale violet from corner to corner, a small black pupil, and four thin rings around it at equal distances. It has a thick black eyelid, and long, thick black hair hangs over it (AsianPo's request). It is drawn from frames and not from a picture, so it is sharp at every size. Keep the middle free of hair, or the rings can't be seen.
- **`Client/AncientCard`** is the frame: violet spirit fire, ripples, stones that circle the card, and a light that runs around the edge. When the pointer is on it, or his ability is used, there are impact frames, a shock ring and lightning.
- It shows on his card after a delivery and in the hotbar, like those of the Raging Fox and the Wood Ninja. SenzTenBoi's cutscene for him (`AncientScene`, only in the live place) hasn't changed, and still comes first.
- **His 3D model has the same eyes** (AsianPo's request, `hero-levels`, live since version 334): both violet with rings, where one was red before. They are painted in the picture of his body (`rbxassetid://99522809413081`), and a second picture (`rbxassetid://96007919830452`) makes them glow. Both are uploaded with AsianPo's account. The old model is `ServerStorage.OldHeroModels["Level 1"].MoonlitMaster_RedEye`.
- **For SenzTenBoi:** `AncientScene` cuts his iris out of that picture, so its close-up shows the new rings. But its red glow is so strong that the eye turns almost white there. Less `Brightness` in `irisGui` would solve it. The scene hasn't been changed.
- **In this branch,** `RevealScenes` still has his first scene. The live one is newer, so don't copy it from here.
- **Tested by Claude in the live place with one player,** without script errors: a delivery that was only shown, with the cutscene and then the card beside a normal one. Hovering on a big test card, on video. Perfect Susanoo with the real key on the course: the picture in the hotbar reacts once the cutscene is over. A simulated iPhone 7, and low graphics through the menu, where it holds still. 43 frames per second in town.
- **Good to know:** Perfect Susanoo and Deep Forest Emergence only work on a course. In town and at the stand, nothing happens and nothing tells the player why.
- **Not tested:** a real delivery of him, clicking his card away, reduced motion, a controller, two or more players, a real phone, and the published game.

### The hero squad

Asked for by AsianPo, built by AsianPo's Claude (`hero-squad`, on top of `rooftop-parkour`). **In the live place since 2026-12-25 (version 252), not published yet.** AsianPo decided to put it live without waiting for the others' answers. This is step 1 of a bigger idea: heroes run the parkour for you, and playing it yourself is a bonus.

- **The loop:** pick 3 heroes in the Squad menu (or tap Best Squad) and send them. For 2 minutes they run Stage 1 of the Ninja Village, where the player can see them. They come back with 2 boxes, with a mystery hero in each, or they fall on the way.
- **The chance** to make it is 55%, plus 0 to 15% for each hero by rarity, and never more than 95%.
- **After a fall** the player has 15 seconds to choose "Save them!". They start on the roof where the squad fell and carry the boxes to the safe zone. Falling, slipping, shurikens and the time limit work as in any run. Boxes that don't arrive are lost, but heroes never are.
- **To switch it off,** set `Config.Squad.On` to `false`. Trips and boxes stay in the saves. All numbers are in `Config.Squad`.
- **The server decides everything,** in `Server/SquadService`. The hero in a box is only rolled when it is opened, so no device can know it before. `CarryService.startRescue` makes the rescue a normal run with boxes instead of heroes. `Shared/Squad` has the rules and the places where the squad runs, and `Shared/SquadBox` the box.
- **On the device:** `Client/SquadClient` listens to `Shared.SquadState` and passes it on to `SquadMenu`, `SquadRescue` and `SquadRun` (the running heroes, only for show). With low graphics or reduced motion only a marker moves along the course.
- **Saving:** one new field, `Squad`, in `PlayerData`. Trips go on while the player is away. Heroes on a trip can't be sold.
- **Good to know:** fallen boxes wait while the player is on a run, in town, or on another stage or world. Sending a new squad gives them up, and so does leaving during a rescue. A player without any heroes gets three Rare ones, once. There are no new sounds.
- **Analytics:** the events `SquadSent` (first or again), `SquadRescue` (accepted or ignored) and `SquadRescueEnd` (saved or lost).
- **The live versions differ from this branch,** because the live place also has changes from other open pull requests. So don't copy whole scripts from here into it.
  - `HeroRolls.fighter` takes a third value there. The squad uses it, so that 2x Luck doesn't change its boxes.
- **Tested by Claude in a separate copy with one player:**
  - Sending, opening and saving boxes, also with many quick requests at once and with made-up ones: nothing paid twice. A new player, an old save, rejoining in the middle of a trip, a trip that ended while away, and a full inventory (the box stays closed, with a message).
  - Rescues that worked, and ones lost by falling, resetting, shurikens and running out of time. Moving straight to the safe zone is refused.
  - A normal run while the squad is out, town, World 2 and Stage 2, the off switch, low graphics, and the menu, button and rescue on a simulated iPhone 7.
  - The exact version that is live now: a run with two heroes, a trip, a rescue, World 2 and the iPhone 7 size, at about 60 frames per second.
- **Tested by Claude in the live place with one player:** a real 2-minute trip that came back with 2 boxes, the boxes still there after rejoining, a full inventory, opening both boxes, a delivery of two heroes (the test moved the player to the safe zone), Ninja Village Stages 1 and 9 and World 2 by eye, 56 to 60 frames per second, and no script errors.
- **Not tested:** a rescue and a whole run in the live place, leaving in the middle of a rescue, reduced motion, a controller, two or more players, a real phone, the published game, and whether people find it fun.

#### Bank or Push (step 2)

Asked for by AsianPo, built by AsianPo's Claude (`squad-push`, on top of `hero-squad`). **In the live place since 2026-12-25 (version 254), not published yet.** Where it differs from the notes above, this is newer.

- **All ten stages:** the player picks the stage in the Squad menu, from the ones they have bought. **Stages are still bought with Yen, and nothing else unlocks them** (AsianPo's decision, 2026-12-25).
- **Bank or Push:** after a cleared stage the player has 25 seconds to take the boxes, or to send the squad on to the next stage. 1 to 5 stages in a row bring 2, 3, 4, 6 or 10 boxes. Without an answer they are banked. A fall drops the boxes that the squad had. The choice waits while the player is on a run, travels or has just joined.
- **A trip takes as long as the player's own best time on that stage** (AsianPo's request), at least 20 seconds. A stage that they never delivered on takes 2 minutes.
  - The time counts from the last pickup at the stand to the safe zone. `CarryService` measures it on the server for every world, and `PlayerData` saves it as `BestTimes`. Rescues don't count.
- **The chance** is 5% lower for every stage after the first, but never below 5%.
- **Boxes remember their stage,** and heroes are rolled with the chances of that stage. Old saves, which only had a number of boxes, get them as Stage 1 boxes.
- **Rescues work from any stage of World 1:** `IslandService.play` changes the player's course first. They hold three boxes at most, and each can stand for several.
- **No quick time events while only the squad runs** (AsianPo's request): on the stage where the squad is running, a player who carries nothing gets no shurikens and no prompts. `Simulation/Shelter` decides it (`isWatching`), from the player attribute `SquadStage`. A player at the seals still gets their keys, because the way across needs them.
- **Analytics:** also `SquadChoice` (Push, Bank or None) and `SquadBank` (how many stages in a row).
- **Tested by Claude in a separate copy of the live version with one player:**
  - A robot's real delivery in 39.5 seconds made the squad's trips 40 seconds long.
  - Five stages in a row, the end at Stage 10, a stage that isn't bought, no answer, made-up requests, and four quick pushes that count once.
  - A choice during a run, which came back after dying. A choice that was still open after joining. An old save, and saves with broken values.
  - Rescues on Stages 2, 4 and 10 from another stage: one saved all 6 boxes (the test moved the player to the safe zone), and one was lost by resetting.
  - The squad on Stage 3 by eye, at 60 frames per second, and its path on all ten stages by calculation. The menu and the choice on a computer and a simulated iPhone 7. No script errors.
- **Tested by Claude in the live place with one player:** the 2 boxes of the old save, two real 2-minute trips, a rescue that shurikens ended, a choice without an answer that banked 2 boxes, and no script errors. On the same roof the shuriken prompt came without a squad and while carrying, and never while only the squad ran.
- **Not tested:** pushing to the next stage and a rescue that works in the live place, losing some of the boxes in a rescue where each stands for several, a robot's or person's whole rescue on the later stages, low graphics and reduced motion with these changes, a controller, two or more players, a real phone, and whether the rewards feel right with short trips.

#### Stronger squads (step 3)

Asked for by AsianPo, built by AsianPo's Claude (`squad-evolve`, on top of `squad-push`). **In the live place since 2026-12-25 (version 256), not published yet.** See **Steps 3 to 7 in the live place** for the tests there. Where it differs from the notes above, this is newer.

- **Every hero has a skill for the whole squad,** by the ability it has. The better one comes on top once the hero has evolved. The same skill twice counts once, so a mixed squad is better. The numbers are in `Config.Squad`, and `Shared/Squad` works everything out for the server and the screen.

| Ability | Skill | After evolving |
|---|---|---|
| Trailblazer (ninjas) | Later stages are easier | Saves the squad from one fall in a row of stages |
| Quick March (swordsmen) | Trips are 15% shorter | A 25% chance of 2 more boxes |
| Safe Landing (sorcerers) | +5% chance | Catches one box after a fall |
| Heavy Lifter (robots) | +1 box | +3 boxes |

- **Training** is the level of the hero now: see **Stats, hero levels and the tutorial**. **Relics** with Power help a little too.
- **Evolving** merges copies into one hero: 10 Rare, 8 Epic, 5 Legendary, 3 Ascendant or 2 Arcane, with the hero itself. Only plain copies are used up: not trained, not in the house, not following, not in the hotbar and not on a trip. Their relics come back. It doesn't change the Yen that a hero earns.
- **An Arcane hero is certain within 1,000 boxes.** The menu shows how many are left.
- **Evolved heroes wear a crest of light** behind their head, in the house, in menus and on the course. `FighterModels/Crest` builds it, with a shape for each ability: a throwing star, a fan of blades, a moon with charms, or a gear. The parts are called `Crest`, and `HeroCards` leaves them out when it frames a hero.
- **The Squad menu has tabs.** `SquadMenu` makes them, and each page is a module: `SquadTripPage` and `SquadTrainPage`. `SquadHeroes` is the list of cards on both. `SquadEvolve` is the scene after evolving.
- **Saving:** `Evolved` and `Training` on a fighter, and `SinceArcane` in `Squad`. `Economy.getPicture` gives the name of a hero's picture, with a `+` for evolved ones, so use it instead of putting the name together yourself. `Pick All` in sell mode leaves out heroes above level 1 and evolved ones.
- **Tested by Claude without a playtest,** because no second Studio could be opened: the real server scripts ran in a small stand-in for Roblox, once from this branch and once merged with the live scripts. 51 checks passed, with about 6,000 trips: every skill, prices, copies in use, relics coming back, made-up requests, an old save, broken values, rejoining, a save followed by a real fall, a rescue, and the 1,000th box.
- **By eye,** in a preview in Edit mode with made-up heroes: both pages, the scene and the crests of nine heroes. All 55 heroes build with a crest.
- **Not tested:** a playtest of any kind, so also not the crest in a house or on the course, frames per second, a phone, low graphics, reduced motion, and the sounds in the scene (two of the relic sounds) by ear.

#### Every day (step 4)

Asked for by AsianPo, built by AsianPo's Claude (`squad-daily`, on top of `squad-evolve`). **In the live place since 2026-12-25 (version 256), not published yet.** See **Steps 3 to 7 in the live place** for the tests there. Where it differs from the notes above, this is newer.

- **Boxes while away:** a player's heroes find one every 15 minutes, 32 at most (8 hours), from the highest stage of the Ninja Village that the player has bought. They need three heroes.
- **A golden box every day,** with an Epic hero or better (`GoldenOdds`). It counts for the promise of an Arcane hero too.
- **Double Yen for the first 5 deliveries of a day.** The stack panel already shows the doubled amount.
- **Three missions a day** with 2 boxes each, the same for everyone. Two are for the squad and one is for playing, so nobody has to play for the others. There is no streak: a missed day costs nothing.
- A new day starts at midnight in UTC. `Shared/Daily` has the rules, `Config.Squad` the numbers and the list of missions, and `Client/SquadDailyPage` is the tab. `PlayerData.countDaily` counts something for the missions.
- **To add a mission,** put it in `Config.Squad.Missions`. A new `Kind` also needs a line that counts it. Don't change the `Id` of one that players can have: the save remembers claimed ones by it.
- **Saving:** `Golden` and `Daily` in `Squad`. 40 unopened boxes, not 20, stop new trips now.
- The brief also wanted style to raise the modifier chance. The live game has no modifiers any more, so that was left out.
- **Tested by Claude without a playtest,** in the same stand-in for Roblox as step 3, from this branch and merged with the live scripts: 455 checks. The golden box once a day, also after rejoining and with quick requests, 20,000 rolls of its odds, missions that can't be claimed early or twice, made-up requests, the counters, the double deliveries, the time away from 0 to 30 days, an old save, and broken values. The tests of step 3 still pass. The tab was checked by eye in a preview.
- **Not tested:** a playtest of any kind, so also not a real delivery with double Yen (`CarryService` was only type-checked), a phone, low graphics and reduced motion.

#### The Lantern Maw (step 5)

Asked for by AsianPo, built by AsianPo's Claude (`squad-boss`, on top of `squad-daily`). **In the live place since 2026-12-25 (version 256), not published yet.** See **Steps 3 to 7 in the live place** for the tests there.

- **A boss chases players over Stage 10 of the Ninja Village** while they carry heroes: a giant paper lantern that tore open, with teeth, one eye and two hands of smoke. It is our own design.
- **It only catches players who stop too long.** It is never more than 60 studs behind, and slower (5.5 studs a second) than a player with five heroes. Standing still for about 10 seconds is too long. A slip or a hard landing isn't. It gives up shortly before the finish.
- **Being caught is a fall:** the carried heroes are lost, and nothing else.
- **The first escape of a day pays a golden box.** The Daily tab says so.
- It doesn't chase rescues of a squad. When the squad runs Stage 10, it chases them for show.
- **To switch it off,** set `Config.Boss.On` to `false`. The numbers are there too.
- `Server/BossChase` decides where it is, as one number along the course, and `CarryService` asks it whether it has caught the player. `Client/LanternMaw` is the model and how it moves, and `Client/BossClient` the chase on the screen: the bar with its face, the glow at the edges, and the teeth that shut when it bites. Low graphics takes away its smoke and light. With reduced motion it glides, and the teeth are just a short dark screen.
- **For Crisp1237:** it has no sounds yet. The attributes `BossAt` (there during a chase) and `BossBite` (when it bites) are the signals. They are on the player's folder `Display`.
- **Tested by Claude without a playtest,** in the stand-in for Roblox: a fast runner, five heroes, a slip of 3 seconds, a stop of 8 seconds, standing still, waiting at the start, stopping right before the finish, Stage 9 and World 2 without a boss, and one golden box a day. The tests of steps 3 and 4 still pass, also merged with the live scripts. The model, bar and bite by eye in a preview.
- **Not tested:** a playtest of any kind, so nobody has seen it chase anyone yet: how it looks between the houses, its size, the camera when it is close, frames per second (it has about 130 parts), low graphics and reduced motion. The part in `CarryService` was only type-checked.

#### Every week (step 6)

Asked for by AsianPo, built by AsianPo's Claude (`squad-weekly`, on top of `squad-boss`). **In the live place since 2026-12-25 (version 256), not published yet.** See **Steps 3 to 7 in the live place** for the tests there.

- **The hero of the week:** 80% of the heroes of its rarity in boxes are this one, which helps players who want to evolve it. The chances of the rarities don't change. Six heroes take turns (`Featured` in `Config.Squad`). Don't put a hero there that is the only one of its rarity.
- **A board of friends:** how many boxes a squad brought home this week, also ones that the player saved. It shows friends who have played and everyone on the server, 20 at most.
- A new week starts on Monday at midnight in UTC. `Shared/Weekly` has the rules, `Server/SquadBoard` the board, and `Client/SquadWeekPage` the tab.
- **Saving:** `Week` in `Squad`. A copy for friends goes into an `OrderedDataStore` for each week, `SquadWeek_` and its number, with the UserId as the key. Studio has its own. It is written once a minute at most, so friends can see a slightly older number.
- Roblox can also show friends in its own player list, but that needs one store that never changes, and someone has to register it in Creator Hub. Our board doesn't need that.
- **Tested by Claude without a playtest,** in the stand-in for Roblox: when weeks begin, 150 friends in two reads, no more than one load a minute, counting and writing the score, the player at the end of a long board, a store that is down, no list of friends, a new week, broken saves, and 1,500 golden boxes for the share of the hero of the week. All earlier tests still pass, also merged with the live scripts. The tab by eye in a preview with made-up scores.
- **Not tested:** a playtest of any kind, the real data store and the real list of friends, two or more players, and a phone.

#### Legacy (step 7)

Asked for by AsianPo, built by AsianPo's Claude (`squad-legacy`, on top of `squad-weekly`). **In the live place since 2026-12-25 (version 256), not published yet.** See **Steps 3 to 7 in the live place** for the tests there.

- **With all 50 stages unlocked, a player can start again:** worlds and Yen go back to the beginning. Heroes, relics, the house, upgrades and boxes stay. Every Legacy gives 25% more Yen for good, ten times at most. The numbers are in `Config.Legacy`, and `On = false` hides it.
- **The bonus counts for** heroes in the house, deliveries and the time away. `Economy.getLegacyYen(player)` gives it, from the player attribute `Legacy`. It works on the server and on the screen, so use it for anything new that pays Yen. `Widgets.getIncome` is what a hero earns for this player, bonus included.
- **It isn't possible** during a run or while a squad is out or has fallen, because the squad's stage would be locked again and its boxes could never be saved.
- The button is in the Worlds menu, above the Yen. It only shows once every stage is unlocked, or after the first Legacy. `Client/LegacyMenu` has the menu, which needs a second tap, and the golden moment afterwards. `PlayerData.startLegacy` checks and does it.
- **Saving:** one new number, `Legacy`.
- **The shared race isn't part of the squad steps,** because AsianPo wants SenzTenBoi's unfinished race kept separate.
- **Tested by Claude without a playtest,** in the stand-in for Roblox: one stage too few, the most Legacies, a run, a trip, fallen boxes, many requests at once, what stays and what goes, buying Stage 2 again, broken saves, rejoining, the time away, and the off switch. All tests of steps 3 to 6 still pass, also merged with the live scripts. The menu, its button and the golden moment by eye in a preview.
- **Not tested:** a playtest of any kind, real clicks (so also not the second tap), a real delivery with the bonus (`CarryService` was only type-checked), a phone, low graphics and reduced motion.

#### Steps 3 to 7 in the live place

- **Tested by Claude in the live place with one player and the real Studio save** (2026-12-25), without script errors:
  - With real clicks: all four tabs, Best Squad, sending, a trip that Speed Rush made shorter, Push, a golden box, evolving a hero and finding it again after rejoining, claiming a mission, and the Legacy button with its menu. Boxes found while away.
  - The real data store and friends list of the board loaded, with only one player on it.
  - The Lantern Maw on the real course: the chase, the bar, a bite after standing still in an alley (about 11 seconds), and an escape. That delivery of two heroes paid double Yen and a golden box. The test moved the player along the roofs. 58 frames per second during the chase.
- **Fixed after that test:** the Push or Bank question covered the tabs of the Squad menu, so a tap on a tab could answer it. With a menu open it is below the menu now, and it ignores taps in its first half second. On a small phone it is at the bottom of the screen (`longer-walls`).
- **Not tested:** starting a Legacy (the save was left alone), training with Yen, the squad chased on Stage 10, whether a person running normally can escape, low graphics, reduced motion, a controller, two or more players, a real phone, the published game, and the sounds of the evolving scene by ear.

### Cards stay until a click, and the big Squad button

Asked for by AsianPo, built by AsianPo's Claude (`click-anywhere-cards`, on top of `big-leaps`). **In the live place since 2026-12-26 (version 290), not published yet.** Where it differs from older notes, this is newer. `Dock` and `HeroReveal` are partly SenzTenBoi's.

- **Every card stays, with or without a cutscene,** until the player clicks or taps anywhere, or presses B. One click puts all of them away. A line below the cards says so.
  - A click while the cards are still turning makes them turn faster. It never skips a cutscene by itself.
  - On a phone, taps on buttons such as Jump don't count, so walking doesn't put the cards away. A tap on a card always counts. Opening a menu puts finished cards away too.
- **No new heroes while cards are up:** opening boxes, the golden box and picking up a hero are refused with "Put your cards away first!". `Server/Reveals` decides it. **Everything that shows hero cards has to use `Reveals.show`,** never `Shared.Reveal` itself.
  - The device says when it can show cards (`0`), and later the number of the cards that were put away. So a broken `HeroReveal` never locks anyone out.
- **For sounds:** the new moment `Away` on the ScreenGui `HeroReveal` is when the cards leave.
- **The Squad button** is big and above the hotbar. It hides while a menu is open and during a run, because the course needs that place. On a phone, it and the Yen also hide while cards are up.
- **Tested by Claude in the live place with one player and the real Studio save,** without script errors:
  - With real clicks: the button, and opening five boxes twice. The cards stayed, and one click in empty space or on the Squad button put all of them away. While they were up, opening boxes and a pickup were refused, and both worked afterwards.
  - The Raging Fox's cutscene and card (only shown), also put away with a click elsewhere.
  - On a simulated iPhone 7: the button, five cards, a tap in empty space, on a card that covers the Trick button, and on the Dash button (ignored).
- **Not tested:** a click while the cards are still turning, the golden box while cards are up (it has the same check), cards after a real delivery, a controller, reduced motion, two or more players, a real phone, and the published game. On a small phone, the fifth card covers the Trick button until it is put away.

### Auto-sell, and coming back to the same stage

Asked for by AsianPo, built by AsianPo's Claude (`auto-sell`, #117, on top of `longer-walls`). **In the live place since 2026-12-25 (version 268), not published yet.** `PlayerData`, `HeroesPage` and `HeroReveal` are SenzTenBoi's.

- **Auto-sell:** in the Heroes menu, under Sell Mode, players pick rarities from Rare to Ascendant. New heroes of those rarities are sold as soon as they arrive, from a delivery or a box, for the normal price. Their card says "Sold" with the Yen.
- **Never sold by it:** the first one that a player ever gets of a hero, Arcane heroes, and heroes that they already have. A full inventory still blocks pickups, because nobody may know yet who is on the stand.
- `PlayerData.addFighters` does it, and also returns what it sold. So everything that gives heroes has it. `Config.AutoSell` lists the rarities.
- **The stage:** players come back to the stage they left on, not to their highest one. `IslandService` saves it with every change. They still join in town. Unlocking a stage still starts it straight away.
- **Saving:** `AutoSell` and `LastStage`. Old saves start with nothing sold, on their highest stage.
- **Tested by Claude without a playtest,** in the stand-in for Roblox, from this branch and merged with the live scripts: 70 checks with the real `IslandService`. Leaving and rejoining, a stage bought during a run, Legacy, broken saves, made-up requests, boxes, golden boxes, and 30 deliveries with one free place. The box in the menu by eye in a preview.
- **Tested by Claude in the live place with one player and the real Studio save,** without script errors: turning on Rare and Epic with real clicks. In a delivery of four heroes (the test moved the player to the safe zone), a new Legendary was kept, and two Rare and one Epic were sold for 60, 60 and 150 Yen. Their cards say "Sold". Joining again on Stage 10, where the player had left.
- **Not tested:** heroes from boxes in the live place, two or more players, a phone, and the published game.

### Iwagao Village (Level 1), second design

Asked for by SenzTenBoi, built by SenzTenBoi's Claude (#55). **In the live place since 2026-12-23, not published yet.** `CourseWorlds` belongs to AsianPo, who has been asked to look at it.

- `CourseWorlds/Iwagao` is the new design. The first one is kept as `CourseWorlds/Village`. To bring it back, use it in `CourseWorlds`, and use `SPARE_VILLAGE` in `Client/PortalWorlds` for its portal.
- **The look:** the course runs over the rooftops of a sunny village, with a street and a canal far below. Beside it stand round towers with rings of tiled roof, painted townhouses, domes, water tanks and inns. Behind the safe zone is the Great Kiln, and in the cliff above it are carved faces: one nervous, one laughing, one with a waterfall out of its mouth, and one that isn't finished. SenzTenBoi's reference pictures were of a real anime village, so only the mood was used. Don't add real symbols, signs or characters.
- **Not changed:** the parkours, platform sizes, gaps, shortcut, heroes, prices and saves. The five kinds of platform are now rooftop, terrace on towers, awning, water tank and scaffolding.
- **New for every world:** `Water` in a course world gives a canal or pond its own height. `Build.cone` and `Build.ringRoof` make round tiled roofs, from two new models in `Shared/Models`.
- `Client/WorldSky` puts the sun behind the player on Level 1, so the faces are lit.
- **Fixed in `WorldSky` and `LowGraphics` (AsianPo's scripts):** the painted shade on walls stayed in the air when the wall was hidden, on other players' landmarks and in low graphics. Shop signs did the same in low graphics.
- **Parts for each Level 1 course:** about 4,300 to 4,500, up from about 3,900 with the first design in the new look.
- **Tested by Claude in a separate test place, with one player and a made-up save:** an automatic runner delivered on all five parkours, plain and mirrored, in 10 to 12 seconds. It first fell on "Zigzag", because it turned too early in the air. That was a mistake in the runner, and after fixing it, it passed 4 of 4. No scenery blocks the view of the next jump. Only the platforms, the shortcut pads and the end platform are solid. Falls lead home. The portal worked on 10 of 10 trips, after one miss in 4 that looked like the test's own timing. Low graphics hides nothing solid and brings everything back. Levels 1 and 2 have the right sky. 41 to 60 frames per second on SenzTenBoi's Mac, about the same as the first design.
- **In the live place**, with one player and a real Studio save: joining, home by portal, a delivery, the next parkour and dying, without script errors or loading pauses, at 56 to 59 frames per second.
- **Not tested:** people playing it, two or more players, a full stack, the shortcut with a runner, an event here, reduced motion, and a real phone.

### Iwagao Village, first design (now a spare)

Requested by AsianPo, who is happy with its look (SenzTenBoi asked). Merged (#47), and in the live place.

- `CourseWorlds` is now a folder. `Village` is this design, `Kit` has the pieces that worlds share, and `Lanternwood` is the old Level 1, kept for another level. Its portal look is kept as `SPARE_LANTERNWOOD` in `Client/PortalWorlds`.
- Three stone heads stand behind the safe zone, about 200 studs tall: nervous, cheeky and happy, from the bottom up. They never move.
- The five kinds of platform take turns: rooftop, awning, crates, scaffolding and balcony. Sizes, gaps and the shortcut have not changed.
- `Client/WorldSky` gives a deeper blue sky and warm light to players whose own course is Level 1, and puts the normal look back on levels without their own. The Town has its own too: a warm afternoon, with the sun to the side (see **The view around the town**). It also shows players only their own stone heads: a world with `OwnOnly = true` gets this.
- `Decorations` keeps the clouds to the sides, so they don't cover a landmark.
- Heroes haven't changed. Two titles fit the forest better than a village: Kaede, the Thousand-Leaf Shadow, and Mother Briar, the Root Queen. AsianPo decides.
- **Parts for each Level 1 course:** 1,454, down from 1,653.
- **Tested by Claude with one player:** an automatic runner finished the main route and the shortcut with one hero, each with over 17 seconds left. Also falling, dying, changing level, the portal both ways, and low graphics through the menu (all 1,215 pieces of scenery hidden, nothing solid hidden, everything back afterwards). By calculation, at least two of the three heads can be seen from every platform. The view was checked from the start, middle and safe zone, and from the start and middle on a simulated iPhone 6 Plus. 60 frames per second on AsianPo's computer.
- **Not tested:** people playing it, two or more players, an event during a run here, reduced motion, and a real phone.

### The bone desert of Bellfall Dunes (World 2)

Designed by Crisp1237, built by Crisp1237's Claude (#106, `bone-dunes`, on top of `r15-moves`). **In the live place since 2026-12-25 (version 251), not published yet.** AsianPo agreed to the changes in `MapBuilder`, `WorldSky`, `CarryService` (only two messages) and `Shared/Simulation` (told to us by Crisp1237). The live versions of these also have changes from other open pull requests, so don't copy them from this branch into the live place.

- **The look:** a white desert at night with a white moon in every stage, ruins, high sand peaks and giant bones. The designs are our own.
- **What holds the steps up** is part of the desert: thin grooved pillars with a red band under stone, thigh bones and stacked backbones under bones. Nothing on the course is black. Their models have `RenderFidelity` Precise, because Roblox's rough version for far away showed black wedges at their feet.
- **The moon** is one soft picture painted in Blender (`MOON_PICTURE` in `Client/BoneDunes`), on a `SurfaceGui`: a fat pale crescent like Crisp1237's reference, with its bright side on the left, only faint patches and no outlines (Crisp1237 didn't like the comic one). Its dark part is see-through, so it takes the colour of any sky: black up to Stage 4, violet from Stage 5. Its glow is in the same picture, so nothing else stands around it. In the live place since 2026-12-25 (version 271), looked at in Stages 1 and 5 with one player.
- **A parkour course with three ways in every stage** (`dune-parkour`), like the village: `Simulation/Parkour` works here too, so there is wall running, wall jumps, swinging, lines, climbing and tricks, with its hints, its landing rules and its style bonus. Players kick from side to side between bone blades and broken pillars, jump over bones that stick out of giant pillars on the left and right, run along a long bone, swing on bone gates, ride ropes, climb and slide down a spine. The steps between them are tilted or round, not flat. The ways meet halfway at a small horned skull with five ribs behind it, where players can switch. Mostly broken pillars, with varied bones (Crisp1237 did not want small hooked ribs). There is no big place to rest. In the live place since 2026-12-26 (version 273). In a test copy a robot without heroes ran all 30 ways: 28 without a miss, and one miss each in the middle ways of Stages 6 and 9. With five heroes it is hard, and the robot often fell.
- **Cracked bones and broken pillars crumble** shortly after someone steps on them. **Round stones slip down** into the sand. Both happen faster in later stages, and nothing comes back until the player is on the start roof again. `Shared/Simulation/Crumble` decides this, and keeps its state on the parts, not on the `HumanoidRootPart`.
- `Server/DuneCourse` builds the simple invisible shapes that players stand on. `Client/BoneDunes` draws the desert and the crumbling. `Shared/DuneData` is written by a script from Crisp1237's Blender file: don't edit it by hand.
- **From Stage 5** the sky is violet with purple mist, and giants in black cloaks wander behind the mountains. They come closer in every stage. They all have the same mask: horns, a long nose and a wide grin of sharp teeth. Our own design, so don't make them look like characters from a real anime. In Stages 5 to 7 they shoot red beams at random places far from the course, for show only.
- **From Stage 8 they shoot at the player,** every 4.4 to 3.3 seconds. A thin line follows the player, then locks on a red ring 0.6 seconds before the beam. On solid ground every second beam is aimed ahead of a running player, so stopping helps. On crumbling steps and in the air it is always aimed at where they are, so running on helps. It only hits near the ring.
- **One hit is the end of the run** (Crisp1237's request). The player and their heroes turn to ash (`Client/BeamDust`), and after 1.5 seconds `CarryService` sends them to the start without the heroes. `BeamHit` and `BeamAt` on the `Humanoid` are when and where. Nobody can kick a beam away. Tested in the live place with one player in Stage 8.
- `Shared/Simulation/GiantBeams` decides the beams and where the giants walk, and `Client/DuneGiants` draws them. **It uses the attributes of the shurikens** (`ShurikenStart` and so on), because there is no room for new ones on the `HumanoidRootPart`, and shurikens are only in World 1.
- **A part can't be bigger than 2,048 studs.** Roblox squashes it without a warning. So the violet sky is a shell of about 1,020 studs around the course, and everything has to fit inside.
- **Without the models** in the place, World 2 uses its old parkour and look (**Midnight Bellfall Dunes**) by itself.
- A fall in World 2 sounds like landing in sand (`FallSand` and `FallSandSpray`).
- **Tested by Claude in separate copies of the game with one player:** a robot with one hero, without dash or double jump, finished both ways of all ten stages in 27 to 32 seconds (the time limit is 55). After the sky, giants and beams were added, it did both ways of Stages 8 to 10 and one way each of Stages 5 to 7 again, dodging every beam. All crumbled steps were back after each run. Also a beam that hits, a fall, World 1 and back, the shurikens of World 1, and about 48 to 60 frames per second. No script errors.
- **Tested by Claude in the live place with one player:** Stages 1, 6, 9 and 10 by eye, beams that hit a player who stands still, a step that crumbles and comes back, a fall with the sand sound, Worlds 1 and 3 and back, 43 to 46 frames per second in Studio, and no script errors. A temporary script switched the stages, to leave the save alone.
- **Not tested:** a whole run and a delivery in the live place, big stacks, low graphics, reduced motion, the way home through the town portal, two or more players, a real phone, the published game, and people dodging the beams.
- **The 109 models** were made in Blender and uploaded with Crisp1237's account. They are in `ReplicatedStorage.BoneDunesModels`, only in the live place and not in this repo. **Don't delete or rename them.** A model that has to glow needs its `TextureID` empty before it is in the world (`GLOWS` in `BoneDunes`).

#### Long walls in the bone desert

Asked for by AsianPo, built by AsianPo's Claude (`facing-walls`, #125). **In the live place since 2026-12-26 (version 292), not published yet.** `DuneCourse` is Crisp1237's, who was told on #2.

- **Every row of three or four short walls is now two long ones that face each other,** next to each other for 13 studs. `DuneCourse.getSteps` makes them from `DuneData`, which hasn't changed. So use `getSteps`, not `DuneData.Stages`, to know where the steps are.
- **Single walls** are 4 to 7 studs shorter, and most platforms after them stand 3 studs farther on. Before, whoever ran to the end flew past the platform.
- **The platform after a wall** stands 3 studs farther from it, so a jump off the wall goes about 6 to 7 studs to the side. Not where the next step is another wall or pegs (one platform each in Stages 4 and 10): about 4 there. The jump after it is about as wide as before, or easier.
- **Jumps off a wall are aimed at that platform** (`WallAim` and `aimFromWall` in `Simulation/Parkour`). They aim 2 studs past its middle now (`Beyond`), and find platforms up to 15 studs to the side (`Wide`). **This part is only in the live place:** `WallAim` isn't in any branch yet.
- The live `DuneCourse` was newer than every branch, so its older changes, probably Crisp1237's, are in #125 too.
- **Tested by Claude in the live place with one player and no heroes,** with a robot that uses real inputs but no double jump: all 32 places with walls on all ten stages. It ran off the end, and jumped off 1 and 5 studs before it. Every way worked, except running off the end at two places in Stage 10 and one late jump in Stage 7, where the robot's start failed and it never reached the wall. By eye: Stage 10. No script errors.
- **Not tested:** those three, whole runs, several heroes, World 1 after this change (the changed lines only work in World 2), low graphics, two or more players, a real phone, and the published game.

### The parkour of Shardmoon (World 3)

Designed by Crisp1237, built by Crisp1237's Claude (#128, `shardmoon-parkour`). **In the live place since 2026-12-26 (version 302), not published yet.** AsianPo and SenzTenBoi agreed to the changes in `MapBuilder`, `CourseWorlds` and `ShardPlains` (told to us by Crisp1237).

- **All ten stages are parkour with three ways,** like Worlds 1 and 2: `Simulation/Parkour` works here too. Players jump over white dome houses, saucers, tree tops and cliffs, kick between walls, swing on bars between trees and ride ropes. The ways meet halfway at a great house, where players can switch. The right way starts from the small step just right of the middle.
- **The world around it is not ours to change:** `ShardPlains`, `ShardWalker` and the sky stay as they were. Only the small red mushrooms in `ShardPlains` are gone, because Crisp1237 wants trees here, not mushrooms. There are no arches or side scenery next to this course (`isWide` in `CourseWorlds`), because they would stand in the river and in the walker's way.
- `Server/ShardParkour` builds the course with the tools of `DuneCourse` (`getSteps`, `getGrown`, `fit` and `getFrame` take a kit now). So a change in `DuneCourse` changes Worlds 2 and 3: test both. The island has the attribute `Shards`, and `GiantBeams.getCourse` answers for it, but there are no beams here.
- `Shared/ShardParkourData` comes from Crisp1237's Blender file, and the middle ways of Stages 6, 8, 9 and 10 were shortened afterwards. Don't edit it by hand.
- **The 48 models** were made in Blender and uploaded with Crisp1237's account. They are in `ReplicatedStorage.ShardParkourModels`, only in the live place. **Don't delete or rename them.** Without them, World 3 uses its old course.
- `ShardPlains`, `ShardWalker` and the live `MapBuilder` aren't in this repo in their live version. Don't copy `MapBuilder` from here into the live place.
- **Tested by Claude in the live place with one player:** a robot without heroes ran all 30 ways, and 28 went without a miss in their last run. In the left ways of Stages 3 and 8 it missed one jump each, right after the great house, where it vaulted over the saucer. Also a fall, a delivery of two heroes (the robot didn't run it: the player was put at the end), Stage 1 by eye, Worlds 1 and 2 building their courses, 52 frames per second in Studio, and no script errors.
- **Not tested:** people playing it, running it with heroes, runs in Worlds 1 and 2 after this change, the later stages by eye, low graphics, two or more players, a real phone, and the published game.

### Midnight Bellfall Dunes (Level 2)

**This is the spare look now,** used when the models of the bone desert are missing.

Requested by AsianPo, who is happy with its look (SenzTenBoi asked). Merged (#47), and in the live place.

- Now midnight in indigo and plum: dark dunes with glowing teal lines, glass whale ribs over the course, leaning bell towers, frozen glass lightning, ghost lights, and a giant cracked bell behind the safe zone. The name, heroes, saves, platform sizes, gaps and shortcut have not changed.
- `CourseWorlds/MidnightDunes` is the new design. `CourseWorlds/DaytimeDunes` is the old one, kept. To bring it back, use it in `CourseWorlds`, and use `SPARE_DAYTIME_DUNES` in `Client/PortalWorlds` for its portal.
- Every platform has a bright edge: warm white.
- `Client/WorldSky` replaces `VillageSky` and holds the sky of each level in `LOOKS`. Level 2 has stars, a slow green and violet aurora and no moon. The aurora is off in low graphics, and holds still with reduced motion.
- **Parts for each Level 2 course:** about 670, down from 1,051. It varies a little, because some details are random. Effects: about 22, down from 45.
- **Tested by Claude with one player:** an automatic runner finished the main route with 15.7 seconds left and the shortcut with 16.7, each with one hero. Also falling, dying, changing level, the portal both ways, and the sky changing back in Town and on Levels 1, 3 and 4. An event's colours and banner work with the night (the event was switched on by hand). Low graphics through the menu hid all 444 pieces of scenery and nothing solid, and put everything back. A copied bell on another island stayed hidden. By calculation, no scenery blocks the view of the next jump on either route. Jumps were easy to see on a simulated iPhone 6 Plus with the picture darkened by 55%. 60 frames per second on AsianPo's computer.
- **Not tested:** people playing it, two or more players, a full run during an event, a full stack, reduced motion, and a real phone at low brightness.

## How to work on a feature

1. Explain the approach briefly.
2. Build one feature at a time, and keep working features working.
3. Playtest it, including falling, dying and resetting.
4. Push the branch and open a pull request.
5. Tell the team which scripts changed.
6. Wait for a person to test it before starting the next feature.

## Action plan

**Goal:** a game strangers want to replay. 1 million players at once is the long-term dream, not a launch target.

**Done:** Feature 1 (pickup, delivery, Yen, HUD), Server Authority, shared repo, fighter stack, run timer, Level 1 parkour course (#9), player islands (#17), bigger houses and jump boosts (#18), the shop (#19 and #20), selling and offline income (#21).

**Merged (#28):** studs on the whole 3D world, random island decorations and R6 characters, by AsianPo. Tested by SenzTenBoi's Claude together with the town and menus, with one player: portals, shops, pictures and respawning.

**Merged (#29):** pets and upper-body hero pictures, by SenzTenBoi. Tested by Claude in the live place with one player and real Studio saves: matching pets, a delivery with pets, and keeping them after a rejoin. Not tested: seeing another player's pets, and a real phone.

**Merged (#30):** the crate opening animation and the boxed cross on worn relics, by SenzTenBoi. Tested by Claude in the live place with one player and a real Studio save, and on a simulated iPhone 13 in a separate test place. Not tested: two crates bought at once, reduced motion, and a real phone. It has no sounds.

**Merged (#31):** round whirlpool portals that need a hold, by SenzTenBoi. Tested by Claude in the live place with one player and a real Studio save: a short press does nothing, a hold works both ways, and it is refused while carrying. The layout was checked on a simulated iPhone 13 in a separate test place. Not tested: two or more players, and a real phone.

**Merged (#32):** the Index grid and hero titles, by SenzTenBoi. Tested by Claude in the live place with one player and a real Studio save, together with `anime-heroes`: 11 heroes per level without overlapping, and a new hero appearing in the Index after a delivery. Titles, and the layout on a simulated iPhone 13, were checked in a separate test place with a made-up save. Not tested: two or more players, and a real phone.

**Merged (#35):** a much more cartoony look for every screen and sign, by AsianPo. Only `Shared/UiStyle` changed, and it is in the live place. Checked by Claude in the live place with one player: the goal, Yen counter, buttons, House, Index, Levels, both shops, the stack panel and the world signs. Crates, the House menu and the stack panel were also checked on a simulated iPhone 6 Plus. Not tested: the crate opening animation, a real run with the stack panel, and a real phone.

**Merged (#36):** the Settings button, low graphics mode, portals that match each level, and tidier island text, by AsianPo. See **How settings and portal looks work** for the tests.

**Merged (#38):** events every three minutes and a risky shortcut on every course, by AsianPo. The shortcuts were removed later. See **How events work**.

**Merged (#39):** heroes stay a mystery until the safe zone, by AsianPo. Their cutscenes are switched off for now. See **How mystery heroes work**.

**Merged (#47):** Iwagao Village, the new Level 1, by AsianPo. See **Iwagao Village (Level 1)**.

**Merged (#47):** midnight Bellfall Dunes, the new look of Level 2, by AsianPo. Built and tested by Claude. See **Midnight Bellfall Dunes (Level 2)**.

**In the live place, not merged yet (#99):** R15 players with new animations, and dash and double jump for everyone, by AsianPo. See **How players move**.

**Asked for by AsianPo, not started:**
- Nothing at the moment. The worlds and sub-levels are built: see **How worlds and stages work**.

**Merged (#37):** the festival town, by SenzTenBoi: a much bigger, decorated island that can't be seen from home. Tested by Claude in the live place with one player and a real Studio save: portals both ways, a shop, falling off, and 60 frames per second. In a separate test place, together with #36: portals both ways without a loading pause, no town parts loaded at home, both shops, buying a level in town, falling off, walking to the shrine, over two bridges and out of the river, and 60 frames per second. It has about 4,600 parts. Not tested: two or more players, slow internet, and a real phone.

**Merged (#51), and in the live place:** snowy mountains around the town, a ruined world of floating islands, and giant chains, by SenzTenBoi. See **The view around the town**. Tested by Claude in separate test places with one player and a made-up save:
- 60 frames per second in town, with about 11,400 parts there instead of 4,700. Short stutters of about 0.1 to 0.2 seconds came in some joins, mostly in the first 10 seconds. The old town has them too, up to 0.6 seconds (measured on two joins).
- 18 portal trips in a row all worked. A full Level 1 run, the next parkour and the way back to town also worked, without a loading pause. No town parts stay loaded at home.
- An automatic player walked and jumped around every new ruin, the chain post and the giant links, and never got stuck.
- Chains move with their islands, and the ends that are tied to something stay where they are. In low graphics, through the menu, everything rests, and nothing solid is hidden. That menu was also checked on a simulated iPhone 13, before the chains were added.
- The sky is right in town, at home, and on Levels 2 and 3.
- Together with Crisp1237's portal effects (#48), in a test place: home, a delivery and back to town, without a loading pause and at 60 frames per second.
- In the live place, once, with one player: joining, home and back to town without a loading pause. 45 frames per second in the first seconds after joining, with one stutter of 0.35 seconds, then 60.
- Not tested: two or more players, slow internet, reduced motion, and a real phone.

**Merged (#40), and in the live place:** deep block portals instead of the round whirlpools, and a big four-sided one in town, by SenzTenBoi. Tested by Claude in a separate test place with one player and a made-up save: all five looks by eye, travelling both ways and from three sides of the town portal without a loading pause, walking up its steps, the back of an island portal, low graphics on and off, and 60 frames per second on the computer and on a simulated iPhone 13. With an earlier, flatter version: a short press does nothing, it is refused while carrying, and both spare looks. In the live place, with one player and a real Studio save: to town and home from all four sides, no loading pauses, and 60 frames per second. Not tested: two or more players, and a real phone.

**Merged (#44), and in the live place:** joining in town, and another parkour after every delivery, by SenzTenBoi. See **How the islands work** for the tests.

**Merged (#48 and #50), saved in the live place but not published:** portal effects and portal sounds, by Crisp1237. See **Work split** for the tests.

**Merged (#46), and in the live place:** saved music settings, by SenzTenBoi. See **How sound and effects work** for the tests.

The final mix of all these was run once in a separate test place, with one player and a made-up save: joining in town, the portal home, a full Level 1 run with run music off, the next parkour, and 60 frames per second.

**Merged:** heroes, abilities, luck, modifiers and Levels 3 to 5 (#22), relic and crate models (#23), and income from rarity, level and modifier (#24). SenzTenBoi's Claude tested them together with #18 to #21 in the live place, with one player and real Studio saves: deliveries, buying a house and a jump boost, selling, and keeping fighters and modifiers after a restart.

**New teammate:** Crisp1237 is in charge of sound and effects. His jobs are in **Work split** below, and he can add more.

**Owners:** SenzTenBoi has confirmed player data and UI. ninjaeshan has not confirmed the map and fighters yet.

### Now: is it fun?

1. [x] **Stack rules:** agreed between AsianPo and SenzTenBoi. Carry up to 5 fighters for 25, 60, 112, 200 or 375 Yen in total. A fall loses the whole stack, never saved Yen.
2. [x] **AsianPo:** fighter stack built and tested by one player on a keyboard (#5). Merged, along with the prompt fix (#4). Its wobble was later removed at AsianPo's request.
3. [x] **Everyone:** test the merged stack. AsianPo reports that it passed and that they wanted another go after their tower fell. Still to do: a real phone, once publishing is allowed. Known issue: the top of a 4 or 5 fighter tower is off screen at the default zoom.
4. [ ] **AsianPo:** dropped fighters stay on the course for anyone to grab. On hold: with separate islands, nobody else can reach them (see Q12).

Move on when testers retry without being asked.

### Next: a reason to come back

5. [x] **SenzTenBoi:** save Yen and progress (#3), then speed, jump and delivery bonus upgrades (#20). Tested in Studio with real saves and one player. Moving between live servers is only simulated. Strength waits until later.
6. [ ] **ninjaeshan:** a fuller Level 1 parkour course. **AsianPo**, covering for ninjaeshan, made every parkour longer and harder.
   - [x] **AsianPo**, covering for ninjaeshan: 25 original fighters, instead of the planned eight.
7. [x] **SenzTenBoi:** Anime Index with silhouettes of undiscovered fighters.
8. [x] **AsianPo**, covering for ninjaeshan, built the personal house (the dojo) in five sizes, and **SenzTenBoi** added its Yen earnings.

Move on when progress survives rejoining, and players name the fighter they want next.

### Then: heroes, abilities and harder levels

Start this once saving works and the first level is fun. Heroes are the fighters players carry.

**Rarities, lowest to highest:** Rare, Epic, Legendary, **Ascendant** (our mythic) and **Arcane** (our secret). Arcane heroes stay hidden in the Index until someone finds one. The odds board on each island shows the name Arcane instead of ??? (the team's decision, 2026-12-23).

9. [x] **AsianPo:** a parkour ability for each hero type, now equipped in the hotbar (see **How heroes work**). Higher rarities are stronger. Tested by Claude with one player.
10. [x] **AsianPo**, covering for ninjaeshan: parkour levels 2 to 5, meant to get harder each time (test results in **Level design: parkour**). Level 4 may be easier than Level 3. Every level has its own heroes, and later levels have better ones.
11. [x] **AsianPo:** the server rolls which heroes appear, using each level's own odds, shown on a board on each island. 10,000 test rolls per level landed close to the table.
12. [x] **SenzTenBoi:** save unlocked levels and heroes, and show rarity, level and ability in the Index.

**To confirm with AsianPo:**
- Abilities have cooldowns of 6 to 12 seconds, a dash has one of 2.5, and two heroes with the same ability can't be equipped together. AsianPo didn't ask for any of these. Claude added them so that the harder parkours stay hard.
- Dash and double jump make every parkour easier. Should the parkours or the time limits get harder for that?

**Decided:** levels unlock with Yen.

**Rules:** each level must be possible without a rare hero, so nobody gets stuck. Abilities are movement, so they follow the Server Authority rules above. If hero rolls or luck are ever sold for Robux, Roblox's paid random item rules apply: show the odds and check `PolicyService`.

Move on when players replay a level to chase a hero, and want to see the next one.

### Finally: variety and launch

13. [x] **AsianPo:** an event every three minutes (Gravity Surge, Spirit Storm, Slippery Course) with clear warnings. Tested by Claude with one player.
14. [ ] **SenzTenBoi:** analytics for first delivery, drops, session length and return visits.
15. [ ] **Everyone:** small public test, fix where players quit, then test icons and thumbnails.
16. [ ] **Everyone:** weekly fighters and events, friend bonuses, fair monetization. No ads until players keep returning.

### Fighter economy (starts after step 3)

Inventory, house, income, shop, relics, luck and modifiers are planned in **Fighter economy plan** at the end of this file. Build its first playable version straight after step 3, before steps 4, 6 and 7.

### Every feature

- Update from `main`, make a branch, build one feature, playtest it, then open a pull request.
- Tell the team when Studio edits start and finish, with a comment on pull request #2. Say which scripts you are editing.

## Fighter economy plan

Requested by AsianPo. The first playable version is built. Every number marked "proposed" is a starting guess to tune in playtests.

**Core loop:** enter a level > grab a fighter > reach the safe zone before time runs out > you get a Yen bonus and it joins your inventory > place it in your house > it earns Yen every second > buy upgrades, relic crates and levels > repeat with better fighters.

### Settled conflicts with the older plan

All decided by AsianPo. The older steps above now match.

- **C1. Delivery pay:** deliveries keep paying the agreed 25 to 375 Yen as a bonus, and also add the fighters to the inventory. Yen buys upgrades to this bonus.
- **C2. Levels** unlock with Yen, not a number of deliveries.
- **C3. The house and the dojo** are the same thing. This plan calls it the house.
- **C4. Upgrades:** speed, jump and delivery bonus. Strength (less slowdown when carrying) waits until later.
- **C5. Order:** finish step 3, build the first playable version, then return to steps 4, 6 and 7.

### Server rules

The game is multiplayer, so the server alone decides Yen, income, run times, luck, modifier and crate rolls, inventory, placement and purchases.

- Clients send only a request, such as "place fighter X" or "buy the next house". They never send prices, times, luck or results.
- The server checks ownership, price, limits and request rate every time.
- Taking Yen and giving the item happen together, with no wait in between, so nothing is paid for twice or given free.
- Block pickups and purchases until the player's save has loaded.
- Clients only display values the server sends.

### Work split: three Claudes

AsianPo asked for the work to be split between AsianPo's Claude and SenzTenBoi's Claude. SenzTenBoi added Crisp1237's Claude for sound and effects. ninjaeshan has not confirmed yet, so AsianPo's Claude covers the map and fighter tasks for now. ninjaeshan can take any of them back at any time.

**The rule:** AsianPo's Claude builds what happens in the world. SenzTenBoi's Claude builds what is saved, bought or shown on screen. Crisp1237's Claude builds what players hear, and effects that are only for show.

**AsianPo's Claude** (`CarryService`, `StackClient`, `MapBuilder`, `FighterModels`)

1. [x] First playable: 30 second run timer, time bar, a short Level 1 parkour course, giving delivered fighters, six five-spot houses, and applying the speed boost. Tested by Claude with one player.
   - [x] Cartoon look (`Shared/UiStyle`) on the stack panel, time bar and all map signs. Tested by Claude with one player, not on a phone.
2. [x] Bigger house models and jump boosts. Tested by Claude with one player and simulated purchases: 5, 8, 12, 16 and 20 spots, placed fighters and the name sign carry over, and jump level 5 raises jumps from 7.2 to 9 studs. Sold in the Shop tab (#20). SenzTenBoi's Claude bought a house and a jump boost in the live place.
   - [x] Delivery bonus in the payout and in `StackReward`. Tested by Claude with one player and a temporary x1.5 bonus: two fighters paid 90 instead of 60. It is sold in the house panel, and a bought bonus is saved.
3. [x] Rarity rolls, 25 fighters (one per rarity on each level), and Levels 3 to 5. Tested by Claude with one player.
   - [x] Player islands, each with its own course, and the Level 2 course (see **How the islands work**). They replace the street of houses and the locked level gates. An automatic runner finished Level 2 in 14 seconds with one fighter and no boost.
4. [x] Luck, modifier rolls and modifier looks. Tested by Claude with one player: the chance falls from 30% as time passes, and a forced Golden modifier reached the inventory.
5. [x] Relic and crate models: `RelicModels.create(name)` in `Shared`, with the names from the relic and crate table. Checked by eye in Studio.
6. [ ] Hero abilities are done. **Dropped fighters and sabotage are waiting for AsianPo:** nobody else can reach your course now that everyone has their own island, so Q9 to Q12 need new answers first. Claude suggests leaving both out for now, and maybe adding a shared course for them later.

**SenzTenBoi's Claude** (`PlayerData`, `SaveStore`, `Client`, `Hud`, and new inventory, income and shop scripts)

1. [x] Test saving in Studio with real saves (#3).
2. [ ] First playable: saved inventory and house spots, income every second, inventory screen, timer display, and selling the speed boost. Placing, income, the speed boost and saving fighters passed in the live place with one player. Still to test: two or more players, a real phone, and moving between live servers.
3. [x] Shop, selling, inventory limit and offline income. Still to test: the live place with real saves, two or more players, and a real phone.
   - [x] Selling (60 seconds of income), a limit of 50 unplaced fighters, and offline income (25% for up to 8 hours). Placed fighters don't count towards the limit. Tested by Claude in a separate test place with one player and a made-up save.
      - **Sell mode** (Mokeesan's request, for SenzTenBoi to check): **Sell Mode** at the bottom of the Heroes menu opens it, and so does the round tag beside Place, with that hero picked. Tapping cards picks more, each kind gets an amount, and the big Sell button sells everything picked after a second tap. **Pick All** leaves out heroes that follow the player or are in the hotbar. The Sell request now takes a list of keys, and `PlayerData.sellFighters` replaces `sellFighter`. Tested by Claude in Mokeesan's copy of the place with one player and made-up heroes: 2 and 13 sold at once for the right Yen, odd typed amounts, a quick double tap sold nothing, placed heroes and repeated keys got nothing extra, and the layout on a simulated iPhone 7. Not tested: this branch by itself, heroes wearing relics, two or more players, a real phone, and the live place.
   - [x] Upgrade shop in Town for houses, levels, speed, jump and delivery bonus. It is built from `Economy.Shop`, and `PlayerData.buy(player, itemId)` is the one purchase function. To sell something new, add it to `Economy.Shop` and give it a starting value in `PlayerData`. Tested by Claude in a separate test place with one player and a made-up save. Not tested in the live place.
   - [x] Selling levels, from a button in the house panel (prices in `Config.Levels`). Tested by Claude in a separate test place with one player: 6,000 Yen charged once, and the course changed after the run. Saving was only simulated. Not tested in the live place.
   - [x] Selling the delivery bonus, from a button in the house panel. Tested by Claude in the live place with one player: 750 Yen charged once, one fighter then paid 31 instead of 25, and the level was kept after a rejoin.
4. [x] The Anime Index, opened by its own Index button. `PlayerData` saves every fighter a player has owned in `Index`, and selling one keeps it there. `FighterPictures` puts one model of each fighter in ReplicatedStorage for the pictures. A new fighter in `Shared/Fighters` appears by itself. Tested by Claude in a separate test place with one player and a made-up save. In the live place it showed the heroes from an older save. A new hero's card also unlocked there after a delivery.
   - [x] Rarity, level and modifier count towards income, selling and offline income. `HousePanel` shows rarity by colour, and placed fighters keep their modifier look. Tested by Claude in a separate test place with one player and a made-up save.
5. [x] Relic crates, sold in Town, and equipping three relics per fighter with the + slots in the House menu. `Config.Crates` and `Config.Relics` hold the numbers. The first version (two relics, in a tab) was tested by Claude in the live place with one player and real Studio saves.
6. [ ] Sabotage cooldowns and messages on screen.
7. [x] Cartoon look (`Shared/UiStyle`) on `Hud` and `HousePanel`. Tested by Claude in the live place with one player, and on a simulated iPhone 13.

**Crisp1237's Claude** (`Shared/Sounds`, `Client/Music`, `Client/SoundEffects`, `Client/Portals`, and new effect scripts). Do these in order, one branch and pull request each. See **How sound and effects work** first.

1. [ ] **Lobby music:** `Shared/Sounds` and `Client/Music`. A calm track that loops on the home island and in Town, and fades to a faster one during a run. **Done when:** it loops without a gap, never plays twice at once, and is quieter than the sound effects.
   - [x] Three lobby songs that rotate, and a Music button for choosing one (Crisp1237's request). Tested by Claude in the live place with one player and a real Studio save: delivering, falling, resetting, running out of time, going to Town, the change from one song to the next, repeating a chosen song, and Off. Only one song plays at a time, apart from the 3 second fade between two songs. The layout was checked on a simulated iPhone 7. Crisp1237 listened and approved it. Not tested: two or more players, and a real phone.
   - [x] Volume and on/off buttons at the top of the Music menu (Crisp1237's request). Tested by Claude in the live place with one player: the volume stops at 0% and 100% and also applies to run songs, off and on work at home and during a run, and choosing a song turns the music back on. The layout was checked on a simulated iPhone 7. Not tested: Crisp1237 listening to it, two or more players, and a real phone.
   - [x] Separate on/off buttons for lobby music and run music, instead of one for both (Crisp1237's request). Tested by Claude in the live place with one player: a run and a fall with only lobby music off, and again with only run music off, both off, and choosing a song, which turns only lobby music back on. The layout was checked on a simulated iPhone 7. Not tested: Crisp1237 listening to it, two or more players, and a real phone.
   - [ ] Songs for a run, chosen by Crisp1237. Level 1 has "Medieval Ninja Nocturne" and "Silhouette", which take turns. Tested by Claude in the live place with one player and a real Studio save: the songs swapped on five runs in a row, the music starts at the first pickup, and the lobby music returns after a delivery, a fall, a reset and running out of time. A level without songs stays quiet. Not tested: Crisp1237 listening to them in the game, two or more players, and a real phone. Levels 2 to 5 still need songs.
2. [ ] **Portal effects:** glow, mist or sparks around the portal, a hum that grows while the prompt is held, and a whoosh and quick flash on arrival. `Client/Portals` paints the swirl and is now his. `Town` still decides who can travel and how long the hold is, and stays with SenzTenBoi. **Done when:** it works both ways, and nothing plays when a player lets go early.
   - [x] A dark hole with a swirling tunnel of pixels around it (`Client/Portals`), and mist and square sparks that fly out of it, three times as many while the prompt is held (`Client/PortalEffects`), in the style of a picture Crisp1237 chose. The picture itself is not used. Tested by Claude in the live place with one player: travelling both ways, letting go early, low graphics, and about 60 frames per second on the computer. Not tested: Crisp1237 looking at it, two or more players, reduced motion, and a real phone.
   - [x] Holding the prompt sucks the avatar and the fighters that follow it into the hole. The portal on the other side throws them out, and they land on their faces and stand up, faster if the player walks (`Client/PortalPull`). Crisp1237 asked for both. It flies copies on the player's own device. The real character is only hidden there, never moved, so other players don't see any of it. Off with reduced motion.
      - **Fixed:** some trips stopped by themselves while the prompt was held. The copy's torso became solid, so the camera jumped away and the prompt left the screen. About 60 trips after the fix all worked.
      - **Tested by Claude in the live place with one player and three followers set by hand:** travelling both ways, all four sides of the town portal, three of the six arrival spots in town, letting go early, a trip the server refused, holding while carrying, walking on arrival, leaving again while still on the floor, dying at every stage, five followers, first person, and low graphics. While the prompt is held it ran at 56 frames per second in town (59 without it) and 50 on an island (58 without it). After arriving there was no difference.
      - **Not tested:** Crisp1237 looking at it, real chosen followers, two or more players, reduced motion, and a real phone.
   - [ ] Warp sounds, chosen by Crisp1237 from SFX Mint (CC0) and uploaded with their account (`Client/PortalSounds`): a shimmer that gets louder near a portal, a warp while the prompt is held, and a whoosh on arrival. This game has permission to use them. Volumes are in `Shared/Sounds`. Tested by Claude in the live place with one player, by measuring the loudness: travelling both ways, no gap in the shimmer, silence from 45 studs away, letting go early, and no warp while carrying. Not tested: Crisp1237 listening in the game, a trip the server refused, two or more players, and a real phone. Turning them off isn't in Settings yet.
3. [x] **Main sound effects** (`Client/SoundEffects`): delivering, falling off, the last 10 seconds, running out of time, buying, opening a crate, selling, refused actions and button taps. Approved by Crisp1237. Every fall off an island makes a splash, with or without fighters, and running out of time makes a beep. Crisp1237 let Claude pick them, all from official Creator Store accounts (Roblox, APMOfficial, ProSoundEffects), and they are listed in `Shared/Sounds`. **If you change the messages "Sold for", "bought!", "unlocked", "Time's up" or "You dropped", change `Client/SoundEffects` too:** it knows what happened by those words. Every button in `PlayerGui` gets the tap sound by itself. Crates are described in 4. Tested by Claude in the live place with one player: real falls with and without fighters (also at 5 frames a second), resetting while carrying, a run that ran out of time, portal trips and clicks. Delivering, buying, selling and crates were tested by sending the game's own messages, to leave the save alone. Crates were tested without tapping, tapping to skip, two in a row, and at 7 frames a second. Not tested: two or more players and a real phone. Pressing a grey Buy button only makes the tap sound, because the server sends no message for it. Falling off Town makes no splash, because `Client/SoundEffects` only watches for `Config.FallHeight`, and Town catches players higher up. The pickup ping is already in `StackClient`, which is AsianPo's.
4. [x] **Crate opening sounds** (`Client/SoundEffects`), approved by Crisp1237. The wood creaks and splinters louder with every jerk, and cracks three times. As the crate opens, it smashes and a cymbal crashes. Then the relic's rarity picks a sound, each louder than the last: nothing extra for Common, a shimmer for Uncommon, a ta-dah for Rare, an orchestra for Fabled, and a gong with angels for Divine (`Sounds.Relics`). Crisp1237 wants cracking wood here, not a drum roll or knocking. **If you change how or how long the crate shakes in `CrateOpening` (`ARRIVE_TIME`, `SHAKE_TIME`, `burst`), rename its `Cover`, `Flash` or `Rarity`, or rename a rarity in `Config`, change `Client/SoundEffects` or `Shared/Sounds` too:** they follow all of these. Tested by Claude in the live place with one player, by sending the game's own message: all five rarities (they had other names then), tapping to skip, four in a row tapped quickly, and at about 8 frames a second. The final cracking sounds were tested with Rare, Legendary and Arcane. Not tested: two or more players and a real phone.
5. [ ] **Delivery effects:** a burst in the safe zone, and a bigger one when a hero gets a modifier.
6. [ ] **Ability effects and sounds:** double jump, dash, Thunder Dash, Speed Rush and glide. AsianPo's Claude made the effects (`Client/AbilityEffects`), because AsianPo asked for them, and the sounds of Thunder Dash (`Client/LightningSounds`). The other sounds are still to do (their signals are in the table above), and Crisp1237 can change the effects too.
7. [x] **Anime sky over the town** (`Client/SkyEffects`, `Client/SkyLife`), Crisp1237's idea and approved by Crisp1237. In the live place. See **How the sky over the town works** for the tests.
8. [x] **Patches of 3D grass** (`Client/GrassPatches`), Crisp1237's idea. In the live place. See **How sound and effects work** for the tests.
9. [ ] **More jobs:** Crisp1237 can add his own here.

**To confirm:**
- **Crisp1237:** the blocks that push in and out of each portal are gone for good on `realistic-style`, and so is `HIDE_BLOCKS`. `Client/Portals` uses your own earlier smooth swirl again instead of the pixels, because the world isn't blocky any more. Is that all right?
- **AsianPo:** hero effects (`FighterModels/Effects`, `HeroEffects`) and world effects (`WorldVfx`, `WorldEffects`) stay with AsianPo's Claude while `anime-heroes` is unfinished. Should Crisp1237 take them over after that?
- **AsianPo:** "Silhouette" is a real *Naruto Shippuden* opening. DistroKid lists it free on the Creator Store, but we can't confirm the uploader has the rights to the song. Crisp1237 asked for it. Are you happy to publish with it? To remove it, take its name out of `Sounds.Run`.
- **SenzTenBoi:** the Music menu can turn music off. All four music settings are saved (see **Saved music settings**). Turning sounds off can wait until there are more of them.

**Where the two halves meet.** Proposed names, to agree before coding:

- `PlayerData` offers these server functions, built by SenzTenBoi's Claude:
  - `isLoaded(player)`: true once the save is ready.
  - `canHold(player, count)`: whether the inventory has room.
  - `addFighters(player, fighters)`: adds a delivery, all or nothing. Each entry has `Id` and an optional `Modifier`.
  - `getUpgrades(player)`: speed, jump and delivery bonus levels, the highest unlocked level, and `House`, the house size from 1 to 5. Purchases go through `PlayerData.buy`, which updates all of these.
- `MapBuilder` returns a list of plots, one island each, with its house spots in order, built by AsianPo's Claude. SenzTenBoi's Claude assigns plots and decides what stands in each spot, using `FighterModels.create`.
- `CarryService` sets the player attributes `RunEndsAt` (server time) and `ModifierChance` (0 to 1) for display.
- Shared files: SenzTenBoi's Claude adds prices, houses, relics and crates to `Shared/Config`. AsianPo's Claude adds the timer, luck, rarity, level and modifier tables, and edits `Shared/Fighters`. Pull `main` before editing either.

**Order:** agree the names, then SenzTenBoi's Claude merges `PlayerData` functions first so the other half can use them. Both finish the first playable version before anyone starts the next number.

### Income formula

`Yen per second for one fighter = BaseIncome x Rarity x Level x Modifier x (1 + its relic bonuses)`

- Add up all placed fighters once per second on the server. Inventory fighters earn nothing.
- `BaseIncome` is 1 for every fighter (proposed). No modifier counts as x1.
- A relic only affects the fighter wearing it. Its two relic bonuses are added together.
- Keep fractions on the server and round down only for display and saving.
- Example: a Level 2 Epic [Blazing] fighter with a +10% and a +20% relic earns 1 x 2.5 x 3 x 2 x 1.3 = 19.5 Yen per second.
- While offline, players earn 25% of this for up to 8 hours.

`Yen for a delivery = Reward of each fighter, added up x StackMultipliers x Level x Delivery bonus`

### Level design: parkour

Decided by AsianPo: every level is a parkour course, and each one is harder than the last. `MapBuilder` builds each level from its entries in `CourseLayouts`, one line per platform. `Simulation/CourseMotion` moves the platforms.

- **Every level has** a start, a fighter stand, a parkour course, a safe zone, its own look and its own fighters.
- **Own course:** each player has their own copy on their own island, at the highest level they have unlocked, or a lower one they choose.
- **Falling** loses the carried fighters and returns the player to their island.
- **Time limit:** 50 seconds on Level 1, then 55, 60, 65 and 75.
- **One route.** The shortcuts are gone. Abilities are the way to be faster.
- **Fair for everyone:** each level can be finished with one fighter, no boosts and no rare hero. Big stacks and boosts make it a choice, not a requirement.
- **Jumps shrink with a stack.** One fighter clears about 7 studs and five clear about 4. In a playtest, five cleared a 4.5 stud gap with a 1.5 stud step up only when jumping right at the edge, so treat that as the limit for a full stack.

What each level adds (all proposed):

Since the stages (see **How worlds and stages work**), these are the middle of each world: its first stages are easier, and its last ones harder.

| World | New challenge |
|---|---|
| 1 (built) | 17 to 20 small platforms, gaps of 3.5 to 4.5 studs, beams 4 wide, one slow raft |
| 2 (built) | Beams 3 wide, gaps of 4.5 to 6 studs, bigger steps, two slow rafts |
| 3 (built) | Fast rafts, three in a row or long and thin, and a spinning bar |
| 4 (built) | Two spinning bars or three vanishing platforms in a row |
| 5 (built) | 21 steps with everything combined, smaller and faster |

**Made longer and harder on 2026-12-23** (AsianPo's request). A parkour has about twice as many steps as before and is about twice as long.

- **Tested by Claude in the live place with one player:** an automatic runner with one hero, no boosts and no abilities finished all 25 parkours, about half of them mirrored. Level 1 took 19 to 20 seconds, Level 2 20 to 23, Level 3 21 to 22, Level 4 20 to 24, and Level 5 25 to 27. Rewards were switched off for these runs, to leave the save alone. With five heroes Level 1 took 30 to 33 seconds, or 22 with the Robot ability. With three, Levels 2 and 3 took 26 to 28.
- It fell twice in six runs on "Wide swings" (Level 3), at two different rafts. On Level 5 it kept falling off the far side of a spinning bar's platform, so those platforms are 2 studs longer now. All 4 runs after that passed.
- **Not tested:** people playing them (so nobody knows yet if the time limits feel fair), events during a run, two or more players, and a real phone. A full stack was only tried on Level 1.

The text below is about the older, shorter ones.

An automatic runner with one common fighter of that level and no speed boost finished Level 3 in 13 to 16 seconds (3 of 3 tries), Level 4 in about 11 (5 of 5) and Level 5 in 14 to 17 (5 of 5). It times moving platforms perfectly, so expect people to be slower. Level 4 may be too quick compared with Level 3. The Level 4 runner carried a robot, which is slowed less. Not tested by people, on a phone, with lag, or with a full stack.

Checked again with R6 characters: Levels 1 to 3 finished 3 of 3 tries each, and Level 5 both tries. Level 4 finished 5 of 9: all four falls were at the second spinning bar, and the two that were traced came from landing on top of the bar and being carried off. R6 and R15 jump equally high, so this looks like timing, but R15 finished 6 of 6. Watch that bar when people play.

**Done when:** a new player finishes Level 1 with one fighter within a few tries, on a computer and a phone, and each later level takes testers more tries than the one before.

### First playable version

The smallest version of the whole loop: one short parkour level, Rookie Ninja only, five house spots and one upgrade.

1. [x] **SenzTenBoi:** save the inventory and placed fighters in `PlayerData`, with server functions to add, place, remove and spend (#6 and #8).
2. [x] **AsianPo:** a run timer in `CarryService` (built, now 30 seconds). A delivery pays Yen and adds every carried fighter to the inventory (built; tested with real saves and one player, including a rejoin, a full inventory and a save that is still loading). When time runs out, the fighters are lost and the player goes back to the start.
3. [x] **AsianPo**, covering for ninjaeshan: a short Level 1 parkour course (merged in #9; tested by Claude with one player, still to test with 2+ players and on a phone).
4. [x] **AsianPo**, covering for ninjaeshan: one house plot per player, with five marked spots and a street to walk there from the level (built; tested by Claude with one player). AsianPo wants 6 players per server, so there are 6 houses (`Config.ServerSize`). The place setting on Roblox is 6 too (checked on 2026-12-24).
5. [x] **SenzTenBoi:** timer display, inventory screen, placing and removing fighters, and income every second (#8). **AsianPo** added a time bar in `StackClient` that drains, turns from green to red, and flashes in the last 10 seconds. Owner names on house signs are built, and tested in a separate test place with one player joining and leaving.
6. [x] **SenzTenBoi**, then **AsianPo:** sell the first speed boost, then apply it to walking and carrying (built; tested by Claude with one player: 16 to 16.8, also while carrying and after a respawn).
7. [ ] **Everyone, now:** test the whole loop with 2+ players and on a phone. AsianPo has published the group test. Results are not in yet.

**Left out of the first version, and mostly added since:** rarity rolls, luck, modifiers, relics, bigger houses, jump and delivery bonus upgrades, Level 2, sabotage, offline income, selling and an inventory limit.

**Done when:** a new player delivers a fighter, places it, sees Yen rise every second, buys the speed boost, rejoins, and still has everything.

**Then build:** bigger houses, jump and delivery bonus (4) > selling, the inventory limit and offline income (1 and 2) > rarity rolls and Level 2 (1 and 4) > luck and modifiers (6 and 7) > relics and crates (5) > sabotage (8).

### System 1: Fighter income

- **Player sees:** each placed fighter shows its Yen per second, and the total shows beside the Yen counter. Rarer fighters and later levels earn more.
- **Offline:** on rejoining, a message shows the Yen earned while away.
- **Save:** the time the player left. Income itself is calculated from the placed fighters. **Depends on:** systems 2 and 3.
- **Tasks:**
  1. [x] **AsianPo**, covering for ninjaeshan: add `Rarity`, `Level` and `BaseIncome` to each entry in `Shared/Fighters`.
  2. [x] **SenzTenBoi:** rarity, level and modifier count towards the income.
  3. [x] **SenzTenBoi:** offline income, using server time only (#21). Tested in a separate test place with a made-up save.
  4. [x] **AsianPo:** roll which fighter appears, using each level's odds (step 11).
- **Done when:** the Yen earned in 60 seconds matches the formula for a mixed house, and 10 hours away pays for only 8.

### System 2: Safe zone and inventory

- **Player sees:** fighters brought into the safe zone appear in the inventory, where the player chooses which to place or sell. It holds 50 unplaced fighters.
- **Save:** for each owned fighter, a unique ID, its `Shared/Fighters` ID, its modifier and its relics. **Depends on:** `CarryService` deliveries and `SaveStore`.
- **Tasks:**
  1. [x] **SenzTenBoi:** inventory data and server functions.
  2. [x] **AsianPo:** give the delivered fighters once per delivery.
  3. [ ] **SenzTenBoi:** sort the inventory screen by income. The screen itself is built and fits a simulated iPhone 13.
  4. [x] **SenzTenBoi:** selling and the limit (#21). **AsianPo:** block pickups that would not fit.
- **Done when:** delivering three fighters adds exactly three, and they survive a rejoin. A full inventory blocks pickups, and a sold fighter pays once.

### System 3: House

- **Player sees:** their own house with 5 spots to start. Bigger houses have more.
- **Save:** house size, and which fighter is in which spot. **Depends on:** system 2, and system 4 for buying.
- **Tasks:**
  1. [x] **AsianPo**, covering for ninjaeshan: house plots, spots and a model for each size, with six plots for a full server.
  2. [x] **SenzTenBoi:** assign a plot on joining, free it on leaving, and handle placing, removing and the limit.
- **Done when:** a sixth fighter is refused in the first house, and accepted after upgrading. Moving to a bigger house keeps every placed fighter.

### System 4: Yen shop and progression

- **Player sees:** a shop for bigger houses, permanent speed and jump boosts, delivery bonus upgrades and relic crates, and a Yen price on each locked level.
- **Save:** house size, speed level, jump level, delivery bonus level and highest unlocked level. **Depends on:** `PlayerData`.
- **Tasks:**
  1. [x] **SenzTenBoi:** one server purchase function, then the shop screen (#20).
  2. [x] **AsianPo:** apply the speed and jump boosts. Jump uses the standard `JumpHeight`, because Roblox's Character Controller Library needs a place-wide setting change.
  3. [x] **AsianPo:** use the delivery bonus in the payout and in the `StackReward` shown while carrying.
  4. [x] **AsianPo**, covering for ninjaeshan: levels that can be finished without any boosts. Checked with an automatic runner, not yet by people.
  5. [x] **AsianPo:** each player's course shows only levels they have unlocked, so no gates are needed.
- **Done when:** each purchase charges the right price once, is refused without enough Yen, and survives a rejoin.

### System 5: Relics and crates

- **Player sees:** crates sold for Yen, each showing its exact chances. A relic goes on one fighter and raises that fighter's income. Each fighter wears up to 3.
- **Rule:** rarer crates cost more Yen and have better chances of rare relics. The server takes the Yen, rolls the relic and saves it together.
- **Save:** unused relics, and the relics on each owned fighter. **Depends on:** systems 1, 2 and 4.
- **Details (proposed):** relics can be moved between fighters for free, and return to the inventory if the fighter is sold.
- **Robux:** crates are for earned Yen only. If Yen, crates or luck are ever sold for Robux, the paid random item rules above apply first.
- **Tasks:**
  1. [x] **AsianPo**, covering for ninjaeshan: original relic and crate designs.
  2. [x] **SenzTenBoi:** crate purchases and rolls, relic data, equipping, the income bonus and the screens.
- **Done when:** a +10% relic raises only its own fighter's income by 10%, a fourth relic is refused, and 10,000 simulated crates land close to the table.

### System 6: Time limit and luck

- **Player sees:** a countdown that starts at the first pickup, and the current modifier chance falling as time passes.
- **Rule:** luck is only the chance of getting a modifier. It never changes fighter rarity or which modifier is rolled.
- **Save:** nothing. **Depends on:** `CarryService`.
- **Tasks:**
  1. [x] **AsianPo:** time runs on the server, and turn the return time into a chance.
  2. [x] **AsianPo:** show the timer and chance in the stack panel. Not checked on a phone.
  3. [ ] **Everyone:** decide each level's time limit after people play them. They are 50 to 75 seconds now, chosen by Claude.
- **Done when:** the server's return time picks the right row of the table, and running out of time loses the fighters and returns the player to the start.

### System 7: Modifiers

- **Player sees:** a reveal in the safe zone, such as "[Blazing] The Chosen Ninja!". The fighter looks different and earns more.
- **Roll:** for each delivered fighter, first roll the luck chance. If it passes, roll which modifier using the relative chances.
- **Save:** the modifier on the owned fighter. **Depends on:** systems 1, 2 and 6.
- **Tasks:**
  1. [x] **AsianPo:** both server rolls.
  2. [x] **AsianPo**, covering for ninjaeshan: a look for each modifier. Not checked on a phone.
  3. [x] **SenzTenBoi:** it counts towards income, and its look shows in the house.
- **Done when:** 10,000 simulated rolls land close to the table, and a modified fighter keeps its look and income after rejoining.

### System 8: Dropped fighters and sabotage

- **Player sees:** a dropped fighter stays on the course for a short time, and anyone can pick it up (step 4). Later, some abilities let players sabotage others.
- **Rule:** fighters lost to the time limit or a fall off the map are gone. Fighters in an inventory or house can never be stolen.
- **Status:** on hold until AsianPo decides how players can meet on a course.
- **Save:** nothing. **Depends on:** step 4 for dropped fighters, and step 9 for abilities.
- **Sabotage ideas (proposed):** a ninja's smoke cloud, a sorcerer's gust that pushes players, a robot's magnet that pulls in dropped fighters.
- **Tasks:**
  1. [ ] **AsianPo:** dropped fighters that others can pick up, cleaned up after 20 seconds (proposed).
  2. [ ] **AsianPo:** one sabotage ability first, decided by the server, then test whether it is fun or annoying.
  3. [ ] **ninjaeshan:** a clear warning effect. **SenzTenBoi:** cooldown and "who did it" messages.
- **Done when:** two players grabbing the same dropped fighter gives it to only one of them, and sabotage obeys the limits in Q11.

### Starter balance (all numbers proposed, except the base capacity of 5)

**Rarity:** multiplier, and chance of appearing on Stage 1 of each world. It goes up with every stage.

| Rarity | Income | Level 1 | Level 2 | Level 3 | Level 4 | Level 5 |
|---|---|---|---|---|---|---|
| Rare | x1 | 70% | 63% | 56% | 48% | 40% |
| Epic | x2.5 | 22% | 25% | 28% | 30% | 32% |
| Legendary | x6 | 6.5% | 9% | 11.5% | 14.7% | 18% |
| Ascendant | x15 | 1.4% | 2.6% | 3.8% | 6% | 8% |
| Arcane | x40 | 0.1% | 0.4% | 0.7% | 1.3% | 2% |

**Worlds.** The price of every stage is in `Config.Levels`.

| World | Income | Its first stage | All ten stages together |
|---|---|---|---|
| Ninja Village | x1 | Free | 43,000 |
| Bellfall Dunes | x3 | 17,000 | 412,000 |
| Shardmoon | x9 | 105,000 | 3,295,000 |
| Oddwick | x27 | 810,000 | 24,310,000 |
| Tidewall | x81 | 6,500,000 | 174,000,000 |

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

**Delivery bonus.** Rewards also use the level's income multiplier (proposed), so deliveries stay worthwhile later.

| Upgrade | Delivery pay | Price |
|---|---|---|
| None | x1 | Free |
| 1 | x1.25 | 750 |
| 2 | x1.5 | 4,000 |
| 3 | x2 | 30,000 |
| 4 | x2.5 | 200,000 |
| 5 | x3 | 1,200,000 |

**Relics and chests** (decided by SenzTenBoi, apart from the prices): Yen / Power for the hero who wears it

| Rarity | Relics | ★ | ★★ | ★★★ |
|---|---|---|---|---|
| Common | Initiate's Bandana, Stray Scroll, Tarnished Steel | +10% / +3% | +20% / +6% | +30% / +9% |
| Uncommon | Silent Clog, Amber Vial, Paper Talisman | +40% / +13% | +50% / +16% | +60% / +19% |
| Rare | Woven Vest, Crimson Fan, Silver Flute | +70% / +23% | +80% / +26% | +90% / +29% |
| Fabled | The Hungry Blade, Amber Gourd, The Ninth Seal | +100% / +33% | +110% / +36% | +120% / +39% |
| Divine | The Sage's Eye, Twin Dawn Rings, The First Fruit | +130% / +43% | +140% / +46% | +150% / +49% |

Chance from each chest. The three relics of a rarity are equally likely, and the stars are rolled separately.

| | Wooden (250 Yen) | Silver (5,000 Yen) | Golden (100,000 Yen) |
|---|---|---|---|
| Common | 60% | 25% | 0% |
| Uncommon | 27% | 35% | 15% |
| Rare | 10% | 27% | 45% |
| Fabled | 2.7% | 11.5% | 32% |
| Divine | 0.3% | 1.5% | 8% |
| ★ | 70% | 50% | 25% |
| ★★ | 25% | 35% | 45% |
| ★★★ | 5% | 15% | 30% |

**Return time to modifier chance.** Level 1 has a 50 second limit. Other levels use the same shares of their own limit.

| Share of limit used | Level 1 time | Modifier chance |
|---|---|---|
| Up to 40% | 0 to 20 s | 30% |
| Up to 50% | 20 to 25 s | 20% |
| Up to 65% | 25 to 32.5 s | 12% |
| Up to 80% | 32.5 to 40 s | 8% |
| Up to 100% | 40 to 50 s | 5% |

On the older, shorter Level 1 course, an automatic test runner took 10.6 seconds with one fighter and 20.4 with five. Real players will be slower. So a big stack brings more fighters, and a small one has a better chance for each. Check this table again after people have played it.

**Modifiers.** All proposed. **Frozen was removed** (SenzTenBoi's request, 2026-12-23, #64, in the live place): it can't be rolled any more, and heroes that already had it look and earn like normal ones. Their saves still say Frozen, and `Economy.getModifier` hides it, so adding it back to `Config.Modifiers` brings them back. Its look is still in `FighterModels`. The chance of getting a modifier has not changed, so each of the others is now about 1.7 times as common.

| Modifier | Relative chance | Income | Look |
|---|---|---|---|
| Blazing | 25 | x2 | Glowing cracks, embers |
| Shadow | 16 | x2.5 | Dark body, drifting smoke |
| Golden | 10 | x3 | Shiny gold, sparkles |
| Storm | 6 | x4 | Charged glow, small lightning arcs |
| Cosmic | 3 | x6 | Moving starfield, soft halo |

### Decisions by AsianPo

- **Q1. Time runs out:** the carried fighters are lost and the player goes back to the start. Saved progress is safe.
- **Q2. Relics:** up to 3 on each fighter (changed from 2 by SenzTenBoi after the team test), from crates bought with Yen. Rarer crates cost more.
- **Q3. Offline income:** 25% of normal income for up to 8 hours. This needs a saved leaving time.
- **Q4. Inventory:** a limit of 50 unplaced fighters, and fighters can be sold. Proposed: a sale pays 60 seconds of income without relics, and pickups that would not fit are blocked.
- **Q5. Modifiers:** one at most for each fighter.
- **Q6. Speed and jump boosts:** permanent.
- **Q7. Timer:** starts at the first pickup. Proposed: adding more fighters does not reset it.
- **Q8. Levels:** a fighter must out-earn the level before only at the same rarity.
- **Q9. Dropped fighters:** anyone can pick them up. The new carrier starts their own timer. This leaves room for sabotage abilities.

### Still open

- **Q10. Can friends drop and re-grab a fighter near the safe zone for easy luck?** With a fresh timer, they could. *Recommend:* a re-grabbed fighter's modifier chance can never be higher than when it was dropped.
- **Q11. What are the limits on sabotage?** *Recommend:* none in the safe zone, houses or Level 1, a visible warning first, a cooldown, and a few seconds of protection after being hit.
- **Q12. How do fighters get dropped on the course, and who can reach them?** Every player now has their own island, so other players can't. Towers no longer topple, and falling or running out of time removes the fighters. *Recommend:* only sabotage makes players drop fighters, so step 4 is built together with sabotage.
