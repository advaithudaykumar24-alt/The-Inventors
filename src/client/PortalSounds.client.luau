--!strict
-- The sounds of the portals, on this device only: a shimmer near one, a warp while the player holds
-- the prompt, and a whoosh when they come out on the other side. Shared/Sounds lists them.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))

local TAG = "PortalSurface"
local LOUD, SILENT = 10, 45 -- studs from the portal
-- The shimmer swells and fades, so a new one starts before the last one is gone. Then there is no gap.
local SHIMMERS, SHIMMER_EVERY = 3, 1.25 -- seconds
local LET_GO_FADE = 0.15 -- seconds
local TRAVEL_START = 0.8 -- seconds to skip, so it is loudest when the player hits the floor
local TRAVEL_TIME, TRAVEL_FADE = 2, 1 -- seconds. They stand up after about 2.7.
local ARRIVE_TIME = 3 -- seconds to wait for the server, in case it refuses the trip
local GONE = 100 -- studs. Only a trip moves the player this far at once.

local player = Players.LocalPlayer

local output = Instance.new("AudioDeviceOutput")
output.Name = "PortalOutput"
output.Parent = SoundService

local function connect(from: Instance, to: Instance)
	local wire = Instance.new("Wire")
	wire.SourceInstance = from
	wire.TargetInstance = to
	wire.Parent = from
end

local function createSound(name: string, target: Instance): AudioPlayer
	local sound = Instance.new("AudioPlayer")
	sound.Name = name
	sound.Asset = Sounds.List[name].Asset
	sound.Volume = Sounds.List[name].Volume
	connect(sound, target)
	sound.Parent = output
	return sound
end

-- Every shimmer goes through this, so it gets louder closer to the portal.
local nearness = Instance.new("AudioFader")
nearness.Name = "Nearness"
nearness.Volume = 0
nearness.Parent = output
connect(nearness, output)

local shimmers: { AudioPlayer } = {}
for _ = 1, SHIMMERS do
	table.insert(shimmers, createSound("PortalShimmer", nearness))
end
local pull = createSound("PortalPull", output)
local travel = createSound("PortalTravel", output)

local fades: { [AudioPlayer]: Tween } = {}

local function fadeOut(sound: AudioPlayer, duration: number, delay: number)
	local tween = TweenService:Create(sound, TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, delay), { Volume = 0 })
	fades[sound] = tween
	tween.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed then
			sound:Stop()
		end
	end)
	tween:Play()
end

local function play(sound: AudioPlayer, from: number)
	local fading = fades[sound]
	if fading then
		fading:Cancel()
	end
	sound.Volume = Sounds.List[sound.Name].Volume
	sound.TimePosition = from
	sound:Play()
end

local function getRoot(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function isPortal(prompt: ProximityPrompt): boolean
	local marker = prompt:FindFirstAncestorWhichIsA("BasePart")
	return marker ~= nil and marker:HasTag(TAG)
end

local leftFrom: Vector3?, leftAt = nil, 0 -- while waiting for the trip

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	-- The server refuses the trip while the player carries fighters.
	if isPortal(prompt) and not player:GetAttribute("Carrying") then
		play(pull, 0)
	end
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	if isPortal(prompt) and pull.IsPlaying then
		fadeOut(pull, LET_GO_FADE, 0)
	end
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local root = getRoot()
	if root and isPortal(prompt) then
		leftFrom, leftAt = root.Position, os.clock()
	end
end)

local nextShimmer, turn = 0, 0

RunService.Heartbeat:Connect(function()
	local root = getRoot()
	local now = os.clock()
	if leftFrom and not TravelScreen.isUp() then -- the whoosh comes when the loading screen goes away
		if root and (root.Position - leftFrom).Magnitude > GONE then
			leftFrom = nil
			play(travel, TRAVEL_START)
			fadeOut(travel, TRAVEL_FADE, TRAVEL_TIME)
		elseif now - leftAt > ARRIVE_TIME then
			leftFrom = nil
		end
	end

	local nearest = SILENT
	if root then
		for _, marker in CollectionService:GetTagged(TAG) do
			if marker:IsA("BasePart") then
				nearest = math.min(nearest, (marker.Position - root.Position).Magnitude)
			end
		end
	end
	nearness.Volume = math.clamp((SILENT - nearest) / (SILENT - LOUD), 0, 1) ^ 2
	if nearest < SILENT and now >= nextShimmer then
		nextShimmer = now + SHIMMER_EVERY
		turn = turn % SHIMMERS + 1
		play(shimmers[turn], 0)
	end
end)
