--!strict
-- The sounds of the ten hero abilities, on this device and only for its own player. It listens to what
-- Shared/Simulation/PowerState stores, so nothing has to call it. Shared/Sounds lists the sounds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local PowerState = require(Shared:WaitForChild("Simulation"):WaitForChild("PowerState"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local PowerGuardian = require(script.Parent:WaitForChild("PowerGuardian"))

-- What each ability plays when it starts: the sound, its speed, and how many seconds later.
local STARTS: { [string]: { { any } } } = {
	RescueRush = { { "PowerRush", 1.5, 0 } },
	ChakraPunch = { { "PowerRush", 1.9, 0 }, { "PowerPunch", 0.85, 0.1 } },
	CloneBoost = { { "PowerRush", 1.25, 0 }, { "PowerPunch", 1.7, 0 } },
	ByakuganFocus = { { "PowerFocus", 0.8, 0 } },
	WireShuriken = { { "PowerWire", 1.4, 0 }, { "PowerRush", 1.7, 0.1 } },
	HeavenlyStomp = { { "PowerRush", 0.9, 0 } },
	CrowSubstitution = { { "PowerCrow", 1, 0 }, { "PowerWings", 1.4, 0 } },
	NineTailsRampage = { { "PowerGrowl", 0.95, 0 }, { "PowerBoom", 1.3, 0.18 } },
	DeepForest = { { "PowerRush", 1.1, 0.36 }, { "PowerPunch", 0.6, 1.46 }, { "PowerBoom", 1.05, 1.46 }, { "PowerRoots", 0.8, 1.52 } },
	PerfectSusanoo = { { "PowerBoom", 0.8, 0 }, { "PowerFocus", 0.45, 0 } },
}
-- The same for those that begin with a cutscene. Client/PowerScene and PowerEffects have the same moments.
local SCENES: { [string]: { { any } } } = {
	NineTailsRampage = { { "PowerFocus", 0.5, 0 }, { "PowerBoom", 0.9, 0.6 }, { "PowerGrowl", 0.75, 0.66 }, { "PowerRush", 0.9, 1.6 } },
	DeepForest = { { "PowerFocus", 0.7, 0 }, { "PowerRush", 0.75, 1 }, { "PowerPunch", 0.6, 2.6 }, { "PowerBoom", 1.05, 2.6 }, { "PowerRoots", 0.7, 2.68 }, { "PowerRush", 0.8, 3.5 } },
	PerfectSusanoo = { { "PowerFocus", 0.4, 0 }, { "PowerBoom", 0.7, 0.75 }, { "PowerFocus", 0.9, 1.68 }, { "PowerRush", 0.55, 2.15 }, { "PowerWire", 0.7, 2.7 }, { "PowerPunch", 0.55, 2.84 }, { "PowerRush", 0.8, 3.6 } },
}

local player = Players.LocalPlayer
local output = Instance.new("AudioDeviceOutput")
output.Name = "PowerOutput"
output.Parent = SoundService

local players: { [string]: AudioPlayer } = {}
local function play(name: string, speed: number)
	local sound = players[name]
	if not sound then
		sound = Instance.new("AudioPlayer")
		sound.Name = name
		sound.Asset = Sounds.List[name].Asset
		sound.Volume = Sounds.List[name].Volume
		local wire = Instance.new("Wire")
		wire.SourceInstance, wire.TargetInstance = sound, output
		wire.Parent = sound
		sound.Parent = output
		players[name] = sound
	end
	sound.PlaybackSpeed = speed
	sound.TimePosition = 0
	sound:Play()
end

local seen: Humanoid? = nil
local last: { [string]: number } = {}
local lastHit, lastDo = 0, 0
local blows = 0 -- how many times the guardian has hit
RunService.PreRender:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local isNew = humanoid ~= seen
	seen = humanoid
	for id, starts in STARTS do
		local used = if (Config.Abilities :: any)[id] then PowerState.get(humanoid, id) else 0
		if not isNew and used > (last[id] or 0) + 0.1 then -- the server can correct a time a little
			for _, start in if PowerState.getScene(humanoid) > 0 and SCENES[id] then SCENES[id] else starts do
				task.delay(start[3], play, start[1], start[2])
			end
		end
		last[id] = used
	end
	local hit, doing = PowerState.getNumber(humanoid, "PwHit"), PowerState.getDo(humanoid)
	if not isNew then
		if hit > lastHit + 0.1 then
			play("PowerBlock", 1.2)
		end
		if lastDo == PowerState.Does.Stomp and doing == 0 then
			play("PowerBoom", 1)
			play("PowerPunch", 0.7)
		end
	end
	if doing == PowerState.Does.Fly then
		-- Its fists are heavy: a low whoosh first, and then the hit.
		local seconds = time() - PowerState.getNumber(humanoid, "PwAt") - 0.25
		local count = math.floor((seconds - PowerGuardian.Lands) / PowerGuardian.Beat) + 1
		if count > blows then
			play("PowerPunch", 0.5)
			play("PowerRush", 0.6)
		end
		blows = math.max(count, 0)
	else
		blows = 0
	end
	lastHit, lastDo = hit, doing
end)
