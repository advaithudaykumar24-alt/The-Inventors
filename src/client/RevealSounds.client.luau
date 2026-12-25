--!strict
-- What the cutscenes of the Raging Fox, the Wood Ninja and the Ancient Ninja sound like, on this device only. HeroReveal
-- says what is happening in the attributes of its ScreenGui, and SCENES says what plays then.
--
-- The songs of Client/Music make way for it: they fade out when the card starts to shake, and come
-- back after it. The ominous music belongs to the scene, just like its sound effects. So players who
-- turned the songs of the game off hear it too.
--
-- Two sounds of the Wood Ninja can be changed in Studio without any code: Landing and Summon in
-- SoundService.WoodNinjaSounds. Change the SoundId, Volume or PlaybackSpeed there, or put another Sound
-- with the same name in its place. Without that folder, the ones below play.
--
-- All of it is free, from official Creator Store accounts. It is listed here instead of in
-- Shared/Sounds, because that list is Crisp1237's. The volumes come from measuring, not from listening.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local LOUDNESS = 0.55 -- of everything. This makes the hits about as loud as an Arcane relic from a crate.

local STUDIO = "WoodNinjaSounds" -- the folder with the sounds that can be changed in Studio

-- Studio is the name of the Sound in that folder that is used instead.
type Sound = { Title: string, Asset: string, Volume: number, Creator: string, Studio: string? }
local SOUNDS = {
	-- Music: one until the reveal, and one from there
	Dread = { Title = "Mark Of The Beast", Asset = "rbxassetid://1845126750", Volume = 0.55, Creator = "APMOfficial" },
	Gate = { Title = "Hell's Gate", Asset = "rbxassetid://1837795049", Volume = 0.6, Creator = "APMOfficial" },
	-- The card
	Bang = { Title = "Echoing Metal Bangs 1 (SFX)", Asset = "rbxassetid://9114225400", Volume = 0.9, Creator = "ProSoundEffects" },
	Rattle = { Title = "Metal Cage Rattle Squeaks Cu 1 (SFX)", Asset = "rbxassetid://9116535452", Volume = 0.45, Creator = "ProSoundEffects" },
	-- The heart of whoever is watching. The same recording twice, because the two beats overlap.
	HeartOne = { Title = "Underwater Impact 105 (SFX)", Asset = "rbxassetid://9120316945", Volume = 1.9, Creator = "ProSoundEffects" },
	HeartTwo = { Title = "Underwater Impact 105 (SFX)", Asset = "rbxassetid://9120316945", Volume = 1.25, Creator = "ProSoundEffects" },
	-- The Ancient Ninja's is louder.
	LoudHeartOne = { Title = "Underwater Impact 105 (SFX)", Asset = "rbxassetid://9120316945", Volume = 2.7, Creator = "ProSoundEffects" },
	LoudHeartTwo = { Title = "Underwater Impact 105 (SFX)", Asset = "rbxassetid://9120316945", Volume = 1.8, Creator = "ProSoundEffects" },
	-- The eye
	Breath = { Title = "Lion Roar Growl Exhale Low Rumble Breath 1 (SFX)", Asset = "rbxassetid://9116300504", Volume = 0.8, Creator = "ProSoundEffects" },
	WetOne = { Title = "Eyeball Toss In Liquid 1 (SFX)", Asset = "rbxassetid://9114365225", Volume = 2.4, Creator = "ProSoundEffects" },
	WetTwo = { Title = "Eyeball Toss In Liquid 2 (SFX)", Asset = "rbxassetid://9114365255", Volume = 2.4, Creator = "ProSoundEffects" },
	Thud = { Title = "Boom Impact Deep Distant Thumping Hits Boomi (SFX)", Asset = "rbxassetid://9125403433", Volume = 1.1, Creator = "ProSoundEffects" },
	VoiceOne = { Title = "Goliath Vocal Deep Growling Voice 17 (SFX)", Asset = "rbxassetid://9114628321", Volume = 1.5, Creator = "ProSoundEffects" },
	VoiceTwo = { Title = "Goliath Vocal Deep Growling Voice 22 (SFX)", Asset = "rbxassetid://9114628818", Volume = 1.5, Creator = "ProSoundEffects" },
	Bars = { Title = "Prison Bars Rattle 8 (SFX)", Asset = "rbxassetid://9117907161", Volume = 0.4, Creator = "ProSoundEffects" },
	-- The cage
	Rise = { Title = "Time Warp Searing Build Up Large Suck Rumble (SFX)", Asset = "rbxassetid://9126102694", Volume = 0.6, Creator = "ProSoundEffects" },
	HitOne = { Title = "Metal Tank Impact Deep Metallic Boom 1 (SFX)", Asset = "rbxassetid://9116892160", Volume = 1.5, Creator = "ProSoundEffects" },
	HitTwo = { Title = "Metal Tank Impact Deep Metallic Boom 2 (SFX)", Asset = "rbxassetid://9116892199", Volume = 1.6, Creator = "ProSoundEffects" },
	HitThree = { Title = "Metal Tank Impact Deep Metallic Boom 3 (SFX)", Asset = "rbxassetid://9116892391", Volume = 1.8, Creator = "ProSoundEffects" },
	Crash = { Title = "Metal Crash 1 (SFX)", Asset = "rbxassetid://9116546325", Volume = 0.8, Creator = "ProSoundEffects" },
	-- The fox
	Boom = { Title = "Boom Impact Deep Distant Thumping Hits Boomi (SFX)", Asset = "rbxassetid://9125402735", Volume = 1.2, Creator = "ProSoundEffects" },
	Fire = { Title = "Fire Whoosh 1 (SFX)", Asset = "rbxassetid://9114439212", Volume = 0.9, Creator = "ProSoundEffects" },
	Flare = { Title = "Fire Whoosh 1 (SFX)", Asset = "rbxassetid://9114439212", Volume = 0.7, Creator = "ProSoundEffects" },
	-- The Wood Ninja. Some recordings are in here more than once, because they overlap.
	CardCreak = { Title = "Wood Creak Intense Cracking Splintering 2 (SFX)", Asset = "rbxassetid://9120831677", Volume = 0.45, Creator = "ProSoundEffects" },
	Birds = { Title = "Birds Park 2 (SFX)", Asset = "rbxassetid://9113444360", Volume = 0.6, Creator = "ProSoundEffects" },
	LeavesOne = { Title = "Foliage Movement 1 (SFX)", Asset = "rbxassetid://9114518077", Volume = 0.7, Creator = "ProSoundEffects" },
	LeavesTwo = { Title = "Foliage Movement 2 (SFX)", Asset = "rbxassetid://9114518070", Volume = 0.35, Creator = "ProSoundEffects" },
	RootsGrow = { Title = "Wood Crack Thick Splintering Bursts Creaking (SFX)", Asset = "rbxassetid://9126239755", Volume = 0.6, Creator = "ProSoundEffects" },
	Leap = { Title = "Whooshes Fast Wipes Quick Airy Slices 3 (SFX)", Asset = "rbxassetid://9120704978", Volume = 0.7, Creator = "ProSoundEffects" },
	Spin = { Title = "Whoosh Heavy Punches 3 (SFX)", Asset = "rbxassetid://9120729007", Volume = 0.8, Creator = "ProSoundEffects" },
	Kick = { Title = "Fist Hit Palm 5 (SFX)", Asset = "rbxassetid://9114456898", Volume = 0.8, Creator = "ProSoundEffects" },
	Landing = { Title = "Body Fall 1 (SFX)", Asset = "rbxassetid://9113469292", Volume = 1, Creator = "ProSoundEffects", Studio = "Landing" },
	LandingBoom = { Title = "Boom Impact Deep Distant Thumping Hits Boomi (SFX)", Asset = "rbxassetid://9125403433", Volume = 0.9, Creator = "ProSoundEffects" },
	LandingRocks = { Title = "Deep Impacts 7 (SFX)", Asset = "rbxassetid://9114036511", Volume = 0.8, Creator = "ProSoundEffects" },
	Rustle = { Title = "Foliage Movement 1 (SFX)", Asset = "rbxassetid://9114518077", Volume = 0.7, Creator = "ProSoundEffects" }, -- its card
	Summon = { Title = "Deep Gaia Rolling Impact 3", Asset = "rbxassetid://1841354543", Volume = 1, Creator = "APMOfficial", Studio = "Summon" },
	GuardianWood = { Title = "Wood Crack Thick Splintering Bursts Creaking (SFX)", Asset = "rbxassetid://9126239755", Volume = 0.8, Creator = "ProSoundEffects" },
	SettleThud = { Title = "Boom Impact Deep Distant Thumping Hits Boomi (SFX)", Asset = "rbxassetid://9125403433", Volume = 0.9, Creator = "ProSoundEffects" },
	Gong = { Title = "Gong Hit Resonant Trail 1 (SFX)", Asset = "rbxassetid://9114630316", Volume = 0.7, Creator = "ProSoundEffects" },
	-- The Ancient Ninja
	WindOne = { Title = "Whoosh By Howling Wind Light Rumbling 12 (SFX)", Asset = "rbxassetid://9120698415", Volume = 0.6, Creator = "ProSoundEffects" },
	WindTwo = { Title = "Whoosh By Howling Wind Light Rumbling 1 (SFX)", Asset = "rbxassetid://9120697823", Volume = 0.6, Creator = "ProSoundEffects" },
	WarDrums = { Title = "War Drums Of The North (Loop)", Asset = "rbxassetid://1843011412", Volume = 0.5, Creator = "APMOfficial" },
	Army = { Title = "Foreign Crowd Yelling 2 (SFX)", Asset = "rbxassetid://9114526683", Volume = 0.8, Creator = "ProSoundEffects" },
	Chime = { Title = "Glass Tinks 2 (SFX)", Asset = "rbxassetid://9114619050", Volume = 2.4, Creator = "ProSoundEffects" },
	ChimeEcho = { Title = "Glass Tinks 2 (SFX)", Asset = "rbxassetid://9114619050", Volume = 1.2, Creator = "ProSoundEffects" },
	ChimeFar = { Title = "Glass Tinks 2 (SFX)", Asset = "rbxassetid://9114619050", Volume = 0.6, Creator = "ProSoundEffects" },
	Bells = { Title = "Sparkle Bell Tree Wind Chimes 1 (SFX)", Asset = "rbxassetid://9119447936", Volume = 2.4, Creator = "ProSoundEffects" },
	Shimmer = { Title = "Magic Tone Tonal Shimmer Shaking Rattle 3 (SFX)", Asset = "rbxassetid://9116420454", Volume = 1.4, Creator = "ProSoundEffects" },
	BassDrop = { Title = "BOOM-Sub Boom 01", Asset = "rbxassetid://1837830050", Volume = 1.7, Creator = "APMOfficial" },
	Surge = { Title = "Spacecraft Engine Constant Mild Roar Rumble  (SFX)", Asset = "rbxassetid://9125970426", Volume = 1.3, Creator = "ProSoundEffects" },
	Arcs = { Title = "Magic Glow Constant Arcing Zaps Electrical H (SFX)", Asset = "rbxassetid://9125636371", Volume = 0.6, Creator = "ProSoundEffects" },
	SurgeFire = { Title = "Fire Whoosh 1 (SFX)", Asset = "rbxassetid://9114439212", Volume = 0.8, Creator = "ProSoundEffects" },
	SurgeBoom = { Title = "Boom Impact Deep Distant Thumping Hits Boomi (SFX)", Asset = "rbxassetid://9125402735", Volume = 1.1, Creator = "ProSoundEffects" },
} :: { [string]: Sound }

-- From skips the quiet start of a recording, and After waits. A Speed below 1 is slower and deeper.
-- From doesn't count for another recording that was picked in Studio.
type Play = { Sound: string, From: number?, After: number?, Speed: number? }
-- What plays at each moment. A moment with more than one list takes the next one every time.
type Moments = { [string]: { { Play } } }
local FOX: Moments = {
	Shake = { { { Sound = "Bang", From = 0.4 }, { Sound = "Flare", From = 1.2 }, { Sound = "Rattle", From = 0.3, After = 0.5 } } },
	Buildup = { { { Sound = "Dread", From = 0.25 } } },
	Heart = { { { Sound = "HeartOne" }, { Sound = "HeartTwo", After = 0.17, Speed = 0.85 } } },
	EyeOpens = { { { Sound = "Breath", From = 0.2, Speed = 0.75 }, { Sound = "WetTwo", Speed = 0.6 } } },
	Dart = {
		{ { Sound = "WetOne", Speed = 1.15 } },
		{ { Sound = "WetTwo" } },
		{ { Sound = "WetOne", Speed = 1.35 } },
		{ { Sound = "WetTwo", Speed = 1.2 } },
	},
	Found = { { { Sound = "Thud" } } },
	Voice = { { { Sound = "VoiceOne", Speed = 0.85 }, { Sound = "Bars", From = 0.1, After = 0.1 }, { Sound = "VoiceTwo", After = 0.62, Speed = 0.85 } } },
	Rage = { { { Sound = "Rise", From = 0.85 } } }, -- ends exactly at the reveal
	Impact = { { { Sound = "HitOne", From = 0.7 } }, { { Sound = "HitTwo", From = 0.33 } } },
	Break = { { { Sound = "HitThree", From = 0.33 }, { Sound = "Crash", From = 0.17 } } },
	Reveal = { { { Sound = "Boom" }, { Sound = "Fire", From = 1.2 }, { Sound = "Gate" } } },
	Flip = { { { Sound = "Flare", From = 1.2 } } }, -- the flames of its card
}
local FOREST: Moments = {
	Shake = { { { Sound = "CardCreak", Speed = 0.8 } } },
	Stir = { { { Sound = "Birds", From = 2 }, { Sound = "LeavesOne" } } },
	Leap = { { { Sound = "Leap" }, { Sound = "LeavesTwo" } } },
	Kick = { { { Sound = "Kick", Speed = 0.8 } } },
	Spin = { { { Sound = "Spin" } } },
	Land = { { { Sound = "Landing" }, { Sound = "LandingBoom" }, { Sound = "LandingRocks" } } },
	Pulse = { { { Sound = "Summon", From = 0.36 }, { Sound = "RootsGrow" } } },
	Guardian = { { { Sound = "GuardianWood", Speed = 0.7 } } },
	Reveal = { { { Sound = "SettleThud" }, { Sound = "Gong", After = 0.4, Speed = 0.8 } } },
	Flip = { { { Sound = "Rustle" } } }, -- the leaves of its card
}
local ANCIENT: Moments = {
	Shake = { { { Sound = "WindOne" } } },
	Buildup = { { { Sound = "WarDrums" }, { Sound = "Army" }, { Sound = "WindTwo", After = 1.6 } } },
	Brace = { { { Sound = "Thud" } } },
	Step = { { { Sound = "SettleThud", Speed = 1.25 } } },
	Heart = { { { Sound = "LoudHeartOne", Speed = 0.85 }, { Sound = "LoudHeartTwo", After = 0.3, Speed = 0.72 } } }, -- slow (SenzTenBoi's request)
	EyeOpens = {
		{
			{ Sound = "BassDrop" },
			{ Sound = "Chime" },
			{ Sound = "ChimeEcho", After = 0.2 },
			{ Sound = "ChimeFar", After = 0.4 },
			{ Sound = "Bells", From = 0.55 },
			{ Sound = "Shimmer", From = 0.9 },
		},
	},
	Reveal = { { { Sound = "SurgeBoom" }, { Sound = "SurgeFire", From = 1.2 }, { Sound = "Surge" }, { Sound = "Arcs" } } },
}
-- By the id of the hero
local SCENES: { [string]: Moments } = { GearGuardian = FOX, RootQueen = FOREST, MoonlitMaster = ANCIENT }

local output = Instance.new("AudioDeviceOutput")
output.Name = "RevealOutput"
output.Parent = SoundService

local function connect(from: Instance, to: Instance?)
	local wire = Instance.new("Wire")
	wire.SourceInstance = from
	wire.TargetInstance = to
	wire.Parent = from
end

-- Everything goes through this, so a hit on top of all the rest doesn't crackle.
local limiter = Instance.new("AudioLimiter")
limiter.MaxLevel = -1
limiter.Parent = output
connect(limiter, output)

local function createFader(name: string): AudioFader
	local fader = Instance.new("AudioFader")
	fader.Name = name
	fader.Volume = LOUDNESS
	fader.Parent = output
	connect(fader, limiter)
	return fader
end
local before, after, card = createFader("BeforeReveal"), createFader("AfterReveal"), createFader("Card")

local sounds: { [string]: AudioPlayer } = {}
for name, look in SOUNDS do
	local sound = Instance.new("AudioPlayer")
	sound.Name = name
	sound.Asset = look.Asset
	sound.Volume = look.Volume
	sound.Parent = output
	connect(sound, before)
	sounds[name] = sound
end

-- What was picked in Studio. It is read before every scene, so changes in the middle of a playtest count too.
type Pick = { Volume: number, Speed: number, IsOther: boolean }
local picks: { [string]: Pick } = {}
local function readPicks()
	local folder = SoundService:FindFirstChild(STUDIO)
	for name, look in SOUNDS do
		local own = if folder and look.Studio then folder:FindFirstChild(look.Studio) else nil
		local pick = { Volume = look.Volume, Speed = 1, IsOther = false }
		if own and (own:IsA("Sound") or own:IsA("AudioPlayer")) then
			local asset: string = if own:IsA("Sound") then own.SoundId else own.Asset
			pick.Volume = math.clamp(own.Volume, 0, 3) -- an AudioPlayer can't be louder
			pick.Speed = own.PlaybackSpeed
			pick.IsOther = string.match(asset, "%d+") ~= string.match(look.Asset, "%d+")
			local wanted = if pick.IsOther then asset else look.Asset
			if sounds[name].Asset ~= wanted then
				sounds[name].Asset = wanted
			end
		end
		picks[name] = pick
	end
end
readPicks() -- already here, so they have time to load
local cardSounds: { [string]: boolean } = {} -- these go on after the scene
for _, moments in SCENES do
	for fader, moment in { [after] = "Reveal", [card] = "Flip" } do
		for _, item in if moments[moment] then moments[moment][1] else {} do
			cardSounds[item.Sound] = cardSounds[item.Sound] or moment == "Flip"
			local wire = sounds[item.Sound]:FindFirstChildWhichIsA("Wire")
			if wire then
				wire.TargetInstance = fader
			end
		end
	end
end

-- This goes between the songs of the game and the speakers. Music.setVolume would do the same, but
-- that is the player's own volume, which is saved.
local songs = SoundService:WaitForChild("MusicOutput"):WaitForChild("MusicVolume") :: AudioFader
local hush = Instance.new("AudioFader")
hush.Name = "SceneHush"
for _, wire in songs:GetConnectedWires("Output") do
	connect(hush, wire.TargetInstance)
	wire.TargetInstance = hush
end
hush.Parent = songs.Parent

local function fade(item: AudioFader | AudioPlayer, volume: number, duration: number)
	TweenService:Create(item, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Volume = volume }):Play()
end

local isPlaying = false
local moments: Moments = {} -- of the hero whose scene is on
local part = 0 -- goes up at the start, the reveal and the end, so sounds that were still waiting stay silent
local counts: { [string]: number } = {}

local function play(item: Play)
	local sound = sounds[item.Sound]
	local pick = picks[item.Sound]
	sound.PlaybackSpeed = (item.Speed or 1) * pick.Speed
	sound.TimePosition = if pick.IsOther then 0 else item.From or 0
	sound:Play()
end

local function playMoment(moment: string)
	local lists = moments[moment]
	if not lists then
		return
	end
	local count = counts[moment] or 0
	counts[moment] = count + 1
	local current = part
	for _, item in lists[count % #lists + 1] do
		if item.After then
			task.delay(item.After, function()
				if part == current then
					play(item)
				end
			end)
		else
			play(item)
		end
	end
end

local function start(scene: Moments)
	isPlaying = true
	moments = scene
	part += 1
	table.clear(counts)
	readPicks()
	for name, sound in sounds do
		sound:Stop()
		fade(sound, picks[name].Volume, 0.01)
	end
	fade(before, LOUDNESS, 0.01)
	fade(after, LOUDNESS, 0.01)
	fade(hush, 0, 0.4)
end

local function stop()
	isPlaying = false
	part += 1
	local current = part
	fade(before, 0, 0.4)
	fade(after, 0, 1.5)
	fade(hush, 1, 2.5)
	task.delay(1.6, function()
		if part == current then
			for name, sound in sounds do
				if not cardSounds[name] then
					sound:Stop()
				end
			end
		end
	end)
end

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HeroReveal")
gui:GetAttributeChangedSignal("Moments"):Connect(function()
	local moment = gui:GetAttribute("Moment") :: string
	local scene = SCENES[gui:GetAttribute("Hero") or ""]
	if moment == "Shake" and scene then
		start(scene)
	elseif moment == "End" or moment == "Flip" or moment == "Cards" then
		if isPlaying then
			stop() -- a scene that failed has no End
		end
		if moment == "Flip" and scene then
			moments = scene
			playMoment(moment)
		end
		return
	elseif not isPlaying then
		return
	end

	if moment == "Buildup" then
		fade(sounds.Rattle, 0, 0.3)
	elseif moment == "Found" then
		-- For a moment everything holds its breath.
		fade(sounds.Dread, SOUNDS.Dread.Volume * 0.15, 0.05)
		local current = part
		task.delay(0.45, function()
			if part == current then
				fade(sounds.Dread, SOUNDS.Dread.Volume, 1)
			end
		end)
	elseif moment == "Hush" then
		-- The army is far away now. Only his heart is close.
		for _, name in { "WarDrums", "Army", "WindOne", "WindTwo" } do
			fade(sounds[name], 0, 0.35)
		end
	elseif moment == "Reveal" then
		part += 1
		fade(before, 0, 0.6)
	end
	playMoment(moment)
end)
