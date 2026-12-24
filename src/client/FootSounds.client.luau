--!strict
-- Rustling while the player pushes through grass, steps in water, and a splash when they jump into
-- water. For the player's own character, on this device only. Everywhere else Roblox's normal steps play. Shared/Sounds lists the sounds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))

local GRASS = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true }
local STRIDE = 5.5 -- studs between two steps
local SLOWEST = 2 -- studs a second. Slower than this is standing still.
local FADE = 0.25 -- seconds until the rustling is gone after the player stops
local PITCH = 0.12 -- how much higher or lower a step can sound, so they don't all sound the same
local FEET = 3.3 -- studs from the middle of the body to the feet
local WET = 0.3 -- studs that the feet are under water before it counts
local LOOK_UP, LOOK_DOWN = 4, 8 -- studs from the middle of the body to look for water
local JUMPED = 10 -- studs a second downwards. Slower than this is wading in, without a splash.
local LOUDEST = 50 -- the speed of the loudest splash
local SPLASH_START, SPLASH_GAP = 0.13, 0.5 -- seconds to skip in the recording, and between two

local player = Players.LocalPlayer

local output = Instance.new("AudioDeviceOutput")
output.Name = "FootOutput"
output.Parent = SoundService

local function createSound(name: string): AudioPlayer
	local sound = Instance.new("AudioPlayer")
	sound.Name = name
	sound.Asset = Sounds.List[name].Asset
	sound.Volume = Sounds.List[name].Volume
	local wire = Instance.new("Wire")
	wire.SourceInstance = sound
	wire.TargetInstance = output
	wire.Parent = sound
	sound.Parent = output
	return sound
end

-- They are longer than a step, so they run into each other like one long rustle.
local rustles = {
	{ Sound = createSound("GrassRustle1"), From = 0 },
	{ Sound = createSound("GrassRustle2"), From = 0.3 }, -- seconds of quiet to skip
	{ Sound = createSound("GrassRustle3"), From = 0.1 },
}
local waterSteps = { createSound("WaterStep1"), createSound("WaterStep2") }
local splash = createSound("Splash")

local function play(sound: AudioPlayer, from: number?)
	sound.TimePosition = from or 0
	sound:Play()
end

local function playStep(sound: AudioPlayer, from: number?)
	sound.PlaybackSpeed = 1 + (math.random() * 2 - 1) * PITCH
	play(sound, from)
end

local onlyTerrain = RaycastParams.new()
onlyTerrain.FilterType = Enum.RaycastFilterType.Include
onlyTerrain.FilterDescendantsInstances = { Workspace.Terrain }
onlyTerrain.IgnoreWater = false

local function isInWater(root: BasePart, humanoid: Humanoid): boolean
	if humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		return true
	end
	local from = root.Position + Vector3.yAxis * LOOK_UP
	local hit = Workspace:Raycast(from, -Vector3.yAxis * (LOOK_UP + LOOK_DOWN), onlyTerrain)
	return hit ~= nil and hit.Material == Enum.Material.Water and hit.Position.Y > root.Position.Y - FEET + WET
end

-- Roblox's own sounds for the same things. RbxCharacterSounds keeps changing the volume of Splash.
local muted: { [Sound]: number } = {}
local function setMuted(root: BasePart, name: string, isMuted: boolean)
	local sound = root:FindFirstChild(name)
	if not sound or not sound:IsA("Sound") then
		return
	end
	if isMuted then
		if not muted[sound] then
			muted[sound] = sound.Volume
		end
		sound.Volume = 0
	elseif muted[sound] then
		sound.Volume = muted[sound]
		muted[sound] = nil
	end
end

local loudness = 0 -- of the rustling, from 0 to 1
local function setRustling(isMoving: boolean, deltaTime: number)
	loudness = if isMoving then 1 else math.max(loudness - deltaTime / FADE, 0)
	for _, rustle in rustles do
		rustle.Sound.Volume = Sounds.List[rustle.Sound.Name].Volume * loudness
	end
end

local lastRoot: BasePart? = nil
local walked = 0
local step = 0
local wasWet = false
local fastest = 0 -- how fast the player fell since they last stood somewhere
local lastSplash = -math.huge

RunService.Heartbeat:Connect(function(deltaTime)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end
	local inAir = humanoid.FloorMaterial == Enum.Material.Air
	local isWet = isInWater(root, humanoid)
	if root ~= lastRoot then -- respawned
		lastRoot = root
		table.clear(muted)
		walked, fastest, wasWet = 0, 0, isWet
	end

	local velocity = root.AssemblyLinearVelocity
	fastest = if inAir or isWet ~= wasWet then math.max(fastest, -velocity.Y) else 0
	if isWet and not wasWet and fastest > JUMPED and os.clock() - lastSplash > SPLASH_GAP then
		lastSplash = os.clock()
		splash.Volume = Sounds.List.Splash.Volume * math.clamp(fastest / LOUDEST, 0.4, 1)
		play(splash, SPLASH_START)
	end
	wasWet = isWet

	local onGrass = not isWet and GRASS[humanoid.FloorMaterial] == true
	setMuted(root, "Running", onGrass or isWet)
	setMuted(root, "Splash", true)

	local speed = (velocity * Vector3.new(1, 0, 1)).Magnitude
	setRustling(onGrass and not inAir and speed >= SLOWEST, deltaTime)
	if inAir or speed < SLOWEST or not (onGrass or isWet) then
		walked = STRIDE * 0.7 -- so the first step comes soon after setting off
		return
	end
	walked += speed * deltaTime
	if walked >= STRIDE then
		walked %= STRIDE
		step += 1
		if isWet then
			playStep(waterSteps[step % 2 + 1])
		else
			local rustle = rustles[step % #rustles + 1]
			playStep(rustle.Sound, rustle.From)
		end
	end
end)
