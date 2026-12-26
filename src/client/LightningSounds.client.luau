--!strict
-- The sounds of lightning, on this device and only for its own player: a Thunder Dash, and the quick time event at
-- the seals of the Ninja Village. It listens to what the game already stores about the player, so nothing has to
-- call it. Shared/Sounds lists the sounds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Parkour = require(Shared:WaitForChild("Simulation"):WaitForChild("Parkour")) :: any
local Sounds = require(Shared:WaitForChild("Sounds"))

local Moves, Results = Parkour.Moves, Parkour.Results
local NEW = 1 -- seconds. The server can correct a time a little, and that isn't a new start.
local KEY_HIGHER = 0.14 -- how much higher every right key sounds
local FADE = 0.18

local player = Players.LocalPlayer

local output = Instance.new("AudioDeviceOutput")
output.Name = "LightningOutput"
output.Parent = SoundService

local function createSound(name: string, from: string?): AudioPlayer
	local sound = Instance.new("AudioPlayer")
	sound.Name = name
	sound.Asset = Sounds.List[from or name].Asset
	sound.Volume = Sounds.List[from or name].Volume
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = sound, output
	wire.Parent = sound
	sound.Parent = output
	return sound
end

local dash, charge, key = createSound("LightningDash"), createSound("LightningCharge"), createSound("LightningKey")
local strike, rush, fizzle = createSound("LightningStrike"), createSound("LightningRush"), createSound("LightningFizzle")
local wind = createSound("LightningWind", "TimeWhoosh")
charge.Looping = true
local chargeVolume = charge.Volume

-- From skips the quiet start of a recording, in seconds.
local function play(sound: AudioPlayer, from: number, speed: number)
	sound.PlaybackSpeed = speed
	sound.TimePosition = from
	sound:Play()
end

local isCharging = false
local fade: Tween? = nil
local function setCharging(on: boolean)
	if on == isCharging then
		return
	end
	isCharging = on
	if fade then
		fade:Cancel()
		fade = nil
	end
	if on then
		charge.Volume = chargeVolume
		play(charge, 0.25, 0.9)
	else
		local out = TweenService:Create(charge, TweenInfo.new(FADE), { Volume = 0 })
		out.Completed:Connect(function(how)
			if how == Enum.PlaybackState.Completed then
				charge:Stop()
			end
		end)
		out:Play()
		fade = out
	end
end

local seen: Humanoid? = nil
local lastDash, lastMove, lastAnswer = 0, 0, 0
RunService.PreRender:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		setCharging(false)
		return
	end
	local ready = root:GetAttribute("NinjaReady")
	local dashed = if type(ready) == "number" then ready else 0
	local state = Parkour.look(humanoid)
	if humanoid ~= seen then
		seen, lastDash, lastMove, lastAnswer = humanoid, dashed, state.Move, state.Quick.X -- a new character
	end

	if dashed > lastDash + NEW then
		play(dash, 0.02, 1.08)
		play(wind, 0.1, 1.7)
	end
	lastDash = dashed

	if state.Quick.X > lastAnswer + 0.05 then
		if state.Quick.Y == Results.Missed and lastMove == Moves.Seals then
			play(fizzle, 0.12, 0.8)
		elseif state.Move == Moves.Seals or state.Move == Moves.Bolt then
			local number = if state.Move == Moves.Seals then state.C.X - 1 else 5
			play(key, 0, 1 + KEY_HIGHER * number)
			charge.PlaybackSpeed = 0.9 + 0.12 * number
			charge.Volume = chargeVolume * (1 + 0.25 * number)
		end
	end
	lastAnswer = state.Quick.X

	setCharging(state.Move == Moves.Seals and humanoid.Health > 0)
	if state.Move ~= lastMove then
		if state.Move == Moves.Bolt then
			play(strike, 0.36, 1)
			play(wind, 0.1, 1.9)
		elseif lastMove == Moves.Bolt then
			play(rush, 0.5, 1) -- where the bolt hits the roof
		end
		lastMove = state.Move
	end
end)
