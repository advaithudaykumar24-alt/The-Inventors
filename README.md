# The-Inventors

A Roblox game. Code lives here and syncs into Roblox Studio with [Rojo](https://rojo.space).

## Setup

1. Install Rojo: `brew install rojo`
2. Install the Studio plugin: `rojo plugin install`, then restart Studio
3. Run `rojo serve` in this folder
4. In Studio, open the place, then Plugins > Rojo > Connect

## Layout

| Folder | Where it goes in Studio | Purpose |
| --- | --- | --- |
| `src/server` | ServerScriptService | Game rules, saving, anything players must not control |
| `src/client` | StarterPlayerScripts | Input, camera, UI |
| `src/shared` | ReplicatedStorage | Code and settings used by both |

Edit scripts here, not in Studio: Rojo overwrites Studio's copy.
Maps and models are built in Studio and saved with the place.
