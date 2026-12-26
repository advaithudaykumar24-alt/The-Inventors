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
local Trips = require(Shared:WaitForChild("Simulation"):WaitForChild("Trips"))
local notify = Shared:WaitForChild("Notify") :: RemoteEvent
local reveal = Shared:WaitForChild("Reveal") :: RemoteEvent

local HURRY_SECONDS = 10 -- the same as the time bar in StackClient
local LAST_SECONDS, LAST_SPEED = 3, 1.3 -- the ticks are higher at the very end
local SPLASH_START = 0.13 -- seconds to skip, because the recording starts with silence
local FALL_GAP = 1 -- seconds, so one fall is never heard twice
-- A fall in Level 1 is one short crash on debris, and in Level 2 a landing in sand. After is the seconds from the thud, and From skips
-- the silence at the start of a recording. It fades as soon as the player is back on the start house.
local LANDINGS = {
	{
		{ Sound = "FallThud", After = 0, From = 0.18 },
		{ Sound = "FallWood", After = 0, From = 0.15 },
		{ Sound = "BoneCrack1", After = 0, From = 0.1 },
		{ Sound = "BoneCrack2", After = 0.06, From = 0.1 },
	},
	{
		{ Sound = "FallSand", After = 0, From = 0 },
		{ Sound = "FallSandSpray", After = 0.08, From = 0 },
	},
}
local LANDING_LONGEST = { 0.4, 1.1 } -- seconds until it fades anyway, if the server is slow to send them home
local LANDING_FADE = 0.2
local TOWN_FROM = 1000 -- studs. The town is farther away than this, and has the sea below it.
local SELL_START = 0.35 -- seconds to skip, because the recording starts quietly
local ARRIVE_TIME, SHAKE_TIME = 0.45, 2 -- seconds, the same as in CrateOpening
local SPLINTER_START = 0.6 -- seconds to skip, because the recording starts quietly
local SPLINTER_REST = 0.4 -- how loud the wood creaks between two jerks, as a share
-- Seconds after a crate appears, when it jerks on the screen. From is where the recording gets loud.
local CRACKS = {
	{ At = 0.93, Sound = "CrateCrack1", From = 0.17 },
	{ At = 1.62, Sound = "CrateCrack2", From = 0.03 },
	{ At = 2, Sound = "CrateCrack3", From = 0.04 },
}
local SMASH_START = 0.14 -- seconds to skip, because the recording starts with silence
local CRASH_START = 1.77 -- seconds to skip, to the best hit in the recording
local HUSH_TIME = 0.3 -- seconds for a relic's sound to make way for the next crate

local player = Players.LocalPlayer

local output = Instance.new("AudioDeviceOutput")
output.Name = "EffectsOutput"
output.Parent = SoundService

local function createSound(name: string, target: Instance?): AudioPlayer
	local sound = Instance.new("AudioPlayer")
	sound.Name = name
	sound.Asset = Sounds.List[name].Asset
	sound.Volume = Sounds.List[name].Volume
	local wire = Instance.new("Wire")
	wire.SourceInstance = sound
	wire.TargetInstance = target or output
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
local landingFader = Instance.new("AudioFader")
landingFader.Name = "LandingFader"
local landingWire = Instance.new("Wire")
landingWire.SourceInstance = landingFader
landingWire.TargetInstance = output
landingWire.Parent = landingFader
landingFader.Parent = output
local landing: { [string]: AudioPlayer } = {}
for _, layers in LANDINGS do
	for _, layer in layers do
		landing[layer.Sound] = createSound(layer.Sound, landingFader)
	end
end
local fadeLanding = TweenService:Create(landingFader, TweenInfo.new(LANDING_FADE), { Volume = 0 })
local hurryTick = createSound("HurryTick")
local timeUp = createSound("TimeUp")
local buy = createSound("Buy")
local sell = createSound("Sell")
local refused = createSound("Refused")
local tap = createSound("Tap")
local crateSplinter = createSound("CrateSplinter")
local crackSounds: { AudioPlayer } = {}
for index, crack in CRACKS do
	crackSounds[index] = createSound(crack.Sound)
end
local crateSmash = createSound("CrateSmash")
local crateCrash = createSound("CrateCrash")

local relicFader = Instance.new("AudioFader")
relicFader.Name = "RelicFader"
local relicWire = Instance.new("Wire")
relicWire.SourceInstance = relicFader
relicWire.TargetInstance = output
relicWire.Parent = relicFader
relicFader.Parent = output
local relicSounds: { [string]: AudioPlayer } = {}
for _, names in Sounds.Relics do
	for _, name in names do
		relicSounds[name] = createSound(name, relicFader)
	end
end

local lastHeight = -math.huge
local lastFall = -math.huge
local lastSecond: number? = nil

-- Which level's landing it is, or nil for water.
local function getLanding(): number?
	local character = player.Character
	local level = player:GetAttribute("PlayLevel")
	local isHere = character ~= nil and math.abs(character:GetPivot().Position.Z) < TOWN_FROM
	return if isHere and (level == 1 or level == 2) then level else nil
end

-- Every fall off an island is heard, with or without fighters: a crash in Levels 1 and 2, and a splash
-- everywhere else.
local function fall()
	if os.clock() - lastFall <= FALL_GAP then
		return
	end
	lastFall = os.clock()
	local level = getLanding()
	if not level then
		play(splash, SPLASH_START)
		return
	end
	fadeLanding:Cancel()
	landingFader.Volume = 1
	for _, layer in LANDINGS[level] do
		task.delay(layer.After, play, landing[layer.Sound], layer.From)
	end
	task.delay(LANDING_LONGEST[level], function()
		fadeLanding:Play()
	end)
end

local lastTrap: any = nil
RunService.Heartbeat:Connect(function()
	-- The server sends players home from below FallHeight.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local height = if root then root.Position.Y else -math.huge
	if root and height < Config.FallHeight and lastHeight >= Config.FallHeight then
		fall()
	elseif height >= Config.FallHeight and lastHeight < Config.FallHeight then
		if player:GetAttribute("PlayLevel") ~= 2 then -- the sand may run on for a moment
			fadeLanding:Play() -- they are back on the start house
		end
	end
	lastHeight = height

	-- In a trap door of Level 1 they crash once they are completely inside.
	local caught = if root then (Trips.getTrap(root)) else nil
	if caught ~= lastTrap and (type(caught) ~= "number" or time() >= caught + Trips.TRAP_INSIDE) then
		lastTrap = caught
		if type(caught) == "number" and caught > 0 then
			fall()
		end
	end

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
			if not getLanding() then -- there it is only for landing, not for a reset
				fall() -- usually heard already, but a slow device can miss the moment
			end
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

-- Suspense: a crate's wood creaks and cracks more and more, then it breaks and a cymbal crashes
-- when it opens. CrateOpening adds its Cover when a crate drops in, and its Flash when that crate
-- opens, which is sooner if the player taps to skip.
local shakeStart: number? = nil
local nextCrack = 1
RunService.Heartbeat:Connect(function()
	if not shakeStart then
		return
	end
	local time = os.clock() - shakeStart
	-- CrateOpening shakes the crate by this same sum, so the creaking swells with every jerk.
	local power = math.clamp((time - ARRIVE_TIME) / SHAKE_TIME, 0, 1)
	local burst = math.max(math.sin(power * power * 6 * math.pi + power * 2), power * power)
	crateSplinter.Volume = Sounds.List.CrateSplinter.Volume * math.sqrt(power) * math.max(burst, SPLINTER_REST)
	local crack = CRACKS[nextCrack]
	if crack and time >= crack.At then
		play(crackSounds[nextCrack], crack.From)
		nextCrack += 1
	end
end)
-- Then the relic's rarity, which CrateOpening writes in a label called Rarity, picks a sound for it.
local hush = TweenService:Create(relicFader, TweenInfo.new(HUSH_TIME), { Volume = 0 })
playerGui:WaitForChild("CrateOpening").ChildAdded:Connect(function(child)
	if child.Name == "Cover" then
		hush:Play()
		crateSplinter.Volume = 0
		play(crateSplinter, SPLINTER_START)
		shakeStart = os.clock()
		nextCrack = 1
	elseif child.Name == "Flash" then
		shakeStart = nil
		crateSplinter:Stop()
		play(crateSmash, SMASH_START)
		play(crateCrash, CRASH_START)
	elseif child.Name == "Rarity" then
		local names = Sounds.Relics[(child :: TextLabel).Text] or {}
		hush:Cancel()
		relicFader.Volume = 1
		for name, sound in relicSounds do
			sound:Stop() -- the last relic's, if it is still going
			if table.find(names, name) then
				play(sound)
			end
		end
	end
end)
