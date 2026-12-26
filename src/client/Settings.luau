--!strict
-- The player's own settings, on this device only. SettingsMenu shows one row for each entry in
-- List, so a new setting only has to be added here and read where it is used.

-- Isn't about graphics? Then set Group to "General".
export type Setting = { Key: string, Name: string, About: string, Default: boolean, Group: string? }

local Settings = {}

Settings.List = {
	{ Key = "LowGraphics", Name = "Low graphics", About = "Fewer effects and less scenery, for smoother play", Default = false },
	{ Key = "EasyParkour", Name = "Easy parkour", About = "Vaults, wall runs and swings start by themselves", Default = true, Group = "General" },
	{ Key = "LeapScenes", Name = "Leap cutscenes", About = "The slow motion and spins of a big leap", Default = true, Group = "General" },
	{ Key = "PowerScenes", Name = "Ability cutscenes", About = "The short scenes of Ascendant and Arcane abilities", Default = true, Group = "General" },
} :: { Setting }

local values: { [string]: boolean } = {}
local listeners: { [string]: { (boolean) -> () } } = {}
for _, setting in Settings.List do
	values[setting.Key] = setting.Default
	listeners[setting.Key] = {}
end

function Settings.get(key: string): boolean
	return values[key]
end

function Settings.set(key: string, value: boolean)
	if values[key] ~= value then
		values[key] = value
		for _, listener in listeners[key] do
			task.spawn(listener, value)
		end
	end
end

function Settings.onChanged(key: string, listener: (boolean) -> ())
	table.insert(listeners[key], listener)
end

return Settings
