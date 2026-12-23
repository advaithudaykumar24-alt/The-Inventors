--!strict
-- The main sound effects, on this device only: delivering, falling off, the last seconds of a run,
-- running out of time, buying, opening a crate, selling, refused actions and button taps.
-- Shared/Sounds lists them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local notify = Shared:WaitForChild("Notify") :: RemoteEvent
local reveal = Shared:WaitForChild("Reveal") :: RemoteEvent

local HURRY_SECONDS = 10 -- the same as the time bar in StackClient
local LAST_SECONDS, LAST_SPEED = 3, 1.3 -- the ticks are higher at the very end
local SPLASH_START = 0.13 -- seconds to skip, because the recording starts with silence
local SPLASH_GAP = 1 -- seconds, so one fall never splashes twice
local SELL_START = 0.35 -- seconds to skip, because the recording starts quietly
local SHAKE_TIME = 2.45 -- seconds until a crate opens: ARRIVE_TIME + SHAKE_TIME in CrateOpening
-- Seconds of the drum roll to use. A loud joke ending starts at 2.95, and slow devices stop a sound a
-- moment late, so keep ROLL_END well before that.
local ROLL_START, ROLL_END = 0.4, 2.7
local ROLL_QUIET = 0.2 -- how loud the drum roll starts, as a share of its volume
local ROLL_SLOW, ROLL_FAST = 0.85, 1.05 -- its speed at the start and at the end
local CRASH_START = 1.77 -- seconds to skip, to the best hit in the recording

local player = Players.LocalPlayer

local output = Instance.new("AudioDeviceOutput")
output.Name = "EffectsOutput"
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

local function play(sound: AudioPlayer, from: number?)
	sound.TimePosition = from or 0
	sound:Play()
end

local deliver = createSound("Deliver")
local splash = createSound("Splash")
local hurryTick = createSound("HurryTick")
local timeUp = createSound("TimeUp")
local buy = createSound("Buy")
local sell = createSound("Sell")
local refused = createSound("Refused")
local tap = createSound("Tap")
local crateRoll = createSound("CrateRoll")
crateRoll.PlaybackRegion = NumberRange.new(ROLL_START, ROLL_END)
local crateCrash = createSound("CrateCrash")

local lastHeight = -math.huge
local lastSplash = -math.huge
local lastSecond: number? = nil

-- Every fall off an island makes a splash, with or without fighters.
local function fall()
	if os.clock() - lastSplash > SPLASH_GAP then
		lastSplash = os.clock()
		play(splash, SPLASH_START)
	end
end

RunService.Heartbeat:Connect(function()
	-- The server sends players home from below FallHeight.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local height = if root then root.Position.Y else -math.huge
	if root and height < Config.FallHeight and lastHeight >= Config.FallHeight then
		fall()
	end
	lastHeight = height

	local endsAt = player:GetAttribute("RunEndsAt")
	local second = if type(endsAt) == "number" then math.ceil(endsAt - Workspace:GetServerTimeNow()) else nil
	if second ~= lastSecond then
		lastSecond = second
		if second and second > 0 and second <= HURRY_SECONDS then
			hurryTick.PlaybackSpeed = if second <= LAST_SECONDS then LAST_SPEED else 1
			play(hurryTick)
		end
	end
end)

reveal.OnClientEvent:Connect(function()
	play(deliver)
end)

notify.OnClientEvent:Connect(function(kind: string, text: string)
	if kind == "Crate" then
		return -- it has its own sounds, below
	elseif kind == "Fail" then
		if string.find(text, "^Time's up") then -- CarryService writes these two messages
			play(timeUp)
		elseif string.find(text, "^You dropped") then
			fall() -- usually heard already, but a slow device can miss the moment
		else
			play(refused)
		end
	elseif string.find(text, "^Sold for") then -- Requests writes these messages
		play(sell, SELL_START)
	elseif string.find(text, "bought!") or string.find(text, "unlocked") then
		play(buy)
	end
end)

local function onAdded(item: Instance)
	if item:IsA("GuiButton") then
		item.Activated:Connect(function()
			play(tap)
		end)
	end
end
local playerGui = player:WaitForChild("PlayerGui")
playerGui.DescendantAdded:Connect(onAdded)
for _, item in playerGui:GetDescendants() do
	onAdded(item)
end

-- Suspense: the drum roll gets louder and faster while a crate shakes, and a cymbal crashes when it
-- opens. CrateOpening adds its Cover when a crate drops in, and its Flash when that crate opens,
-- which is sooner if the player taps to skip.
local build = TweenService:Create(crateRoll, TweenInfo.new(SHAKE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
	Volume = crateRoll.Volume,
	PlaybackSpeed = ROLL_FAST,
})
playerGui:WaitForChild("CrateOpening").ChildAdded:Connect(function(child)
	if child.Name == "Cover" then
		crateRoll.Volume = Sounds.List.CrateRoll.Volume * ROLL_QUIET
		crateRoll.PlaybackSpeed = ROLL_SLOW
		play(crateRoll, ROLL_START)
		build:Play()
	elseif child.Name == "Flash" then
		build:Cancel()
		crateRoll:Stop()
		play(crateCrash, CRASH_START)
	end
end)
