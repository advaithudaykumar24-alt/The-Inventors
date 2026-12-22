# The-Inventors

A Roblox game, **Don't Drop the Anime**. [CLAUDE.md](CLAUDE.md) is the shared plan: who owns what, the team rules and the jobs. Read it first.

**Don't connect Rojo to the live game.** A sync would overwrite other people's work.

## Setup for a new teammate

1. **GitHub:** accept the invite to this repo, then clone it.
2. **Roblox:** the game's owner (AsianPo) adds you as a Roblox friend and gives you Edit access in Studio's Manage Collaborators window. Roblox asks everyone who edits together to pass an age check first, and may ask for trusted friends or a parent's permission too.
3. **Studio:** open the game, then open Assistant, click **…** > **Manage MCP Servers**, and turn on **Enable Studio as MCP server**. Use **Quick connect** to add Claude Code, then restart Claude Code.
4. **Check:** ask Claude to read `CLAUDE.md` and to look at the game in Studio without changing anything.

Optional: [Rojo](https://rojo.space) on the command line, to build separate test places (`rojo build -o Test.rbxl`).

## Layout

| Folder | Where it goes in Studio | Purpose |
| --- | --- | --- |
| `src/server` | ServerScriptService | Game rules, saving, anything players must not control |
| `src/client` | StarterPlayerScripts | Input, camera, UI |
| `src/shared` | ReplicatedStorage | Code and settings used by both |

The live game and this repo should hold the same scripts, so change both. `MapBuilder`, `Town` and `Decorations` build the map with code when the game starts.
