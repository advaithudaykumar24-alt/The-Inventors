--!strict
-- What the cutscene of the Raging Fox sounds like, on this device only. HeroReveal says what is
-- happening in the attributes of its ScreenGui, and MOMENTS says what plays then.
--
-- The songs of Client/Music make way for it: they fade out when the card starts to shake, and come
-- back after it. The ominous music belongs to the scene, just like its sound effects. So players who
-- turned the songs of the game off hear it too.
--
-- All of it is free, from official Creator Store accounts. It is listed here instead of in
-- Shared/Sounds, because that list is Crisp1237's. The volumes come from measuring, not from listening.

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local HERO = "GearGuardian"
local LOUDNESS = 0.55 -- of everything. This makes the hits about as loud as an Arcane relic from a crate.

type Sound = { Title: string, Asset: string, Volume: number, Creator: string }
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
} :: { [string]: Sound }

-- From skips the quiet start of a recording, and After waits. A Speed below 1 is slower and deeper.
type Play = { Sound: string, From: number?, After: number?, Speed: number? }
-- What plays at each moment. A moment with more than one list takes the next one every time.
local MOMENTS: { [string]: { { Play } } } = {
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
for fader, moment in { [after] = "Reveal", [card] = "Flip" } do
	for _, item in MOMENTS[moment][1] do
		local wire = sounds[item.Sound]:FindFirstChildWhichIsA("Wire")
		if wire then
			wire.TargetInstance = fader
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
local part = 0 -- goes up at the start, the reveal and the end, so sounds that were still waiting stay silent
local counts: { [string]: number } = {}

local function play(item: Play)
	local sound = sounds[item.Sound]
	sound.PlaybackSpeed = item.Speed or 1
	sound.TimePosition = item.From or 0
	sound:Play()
end

local function playMoment(moment: string)
	local lists = MOMENTS[moment]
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

local function start()
	isPlaying = true
	part += 1
	table.clear(counts)
	for name, sound in sounds do
		sound:Stop()
		fade(sound, SOUNDS[name].Volume, 0.01)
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
				if name ~= "Flare" then
					sound:Stop()
				end
			end
		end
	end)
end

local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HeroReveal")
gui:GetAttributeChangedSignal("Moments"):Connect(function()
	local moment = gui:GetAttribute("Moment") :: string
	local isFox = gui:GetAttribute("Hero") == HERO
	if moment == "Shake" and isFox then
		start()
	elseif moment == "End" or moment == "Flip" or moment == "Cards" then
		if isPlaying then
			stop() -- a scene that failed has no End
		end
		if moment == "Flip" and isFox then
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
	elseif moment == "Reveal" then
		part += 1
		fade(before, 0, 0.6)
	end
	playMoment(moment)
end)
