--!strict
-- Background music, on this device only. Lobby songs rotate at home and in Town, and fade to
-- the level's run songs while the player carries fighters. The songs are listed in Shared/Sounds.
-- MusicMenu starts this, and changes the choice and the volume.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))

local SONG_FADE = 3 -- seconds, from one song to the next
local RUN_FADE = 1 -- seconds, when a run starts or ends
local LOAD_TIMEOUT = 15 -- seconds before a song that won't load is skipped
local NORMAL_VOLUME = 50 -- percent, which plays songs as loud as Shared/Sounds says

local player = Players.LocalPlayer

local output = Instance.new("AudioDeviceOutput")
output.Name = "MusicOutput"
output.Parent = SoundService

-- Every song goes through this, for the player's own volume.
local fader = Instance.new("AudioFader")
fader.Name = "MusicVolume"
fader.Parent = output
local faderWire = Instance.new("Wire")
faderWire.SourceInstance = fader
faderWire.TargetInstance = output
faderWire.Parent = fader

type Playlist = {
	Songs: { string },
	KeepsPlace: boolean, -- carry on after a pause, instead of starting the next song
	Only: string?, -- repeat this song instead of shuffling
	Queue: { string },
	Last: string?,
	Current: AudioPlayer?,
	Next: AudioPlayer?, -- loaded early, so there is no gap
	Active: boolean,
	LoadingSince: number,
}

local function createPlaylist(songs: { string }, keepsPlace: boolean): Playlist
	return { Songs = songs, KeepsPlace = keepsPlace, Only = nil, Queue = {}, Last = nil, Current = nil, Next = nil, Active = false, LoadingSince = 0 }
end

local lobby = createPlaylist(Sounds.Lobby, true)
local runs: { [number]: Playlist } = {}
for level, songs in Sounds.Run do
	runs[level] = createPlaylist(songs, false) -- runs are short, so each one gets the next song
end
local random = Random.new()
local warned: { [string]: boolean } = {}

local function pick(list: Playlist): string
	if list.Only then
		list.Last = list.Only
		return list.Only
	end
	if #list.Queue == 0 then
		list.Queue = table.clone(list.Songs)
		random:Shuffle(list.Queue)
		-- Songs are taken from the end. Never the same one twice in a row.
		if #list.Queue > 1 and list.Queue[#list.Queue] == list.Last then
			list.Queue[1], list.Queue[#list.Queue] = list.Queue[#list.Queue], list.Queue[1]
		end
	end
	local name = table.remove(list.Queue) :: string
	list.Last = name
	return name
end

local function createSong(name: string): AudioPlayer
	local song = Instance.new("AudioPlayer")
	song.Name = name
	song.Volume = 0
	song.Asset = Sounds.List[name].Asset
	local wire = Instance.new("Wire")
	wire.SourceInstance = song
	wire.TargetInstance = fader
	wire.Parent = song
	song.Parent = output
	return song
end

-- onDone runs only if nothing else starts another fade first.
local function fade(song: AudioPlayer, volume: number, duration: number, onDone: (() -> ())?)
	local tween = TweenService:Create(song, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Volume = volume })
	if onDone then
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				onDone()
			end
		end)
	end
	tween:Play()
end

local function start(list: Playlist, song: AudioPlayer, duration: number)
	list.LoadingSince = os.clock()
	song:Play()
	fade(song, Sounds.List[song.Name].Volume, duration)
end

-- Fades from the current song to the next one.
local function advance(list: Playlist, duration: number)
	local old = list.Current
	local new = list.Next or createSong(pick(list))
	list.Current = new
	list.Next = nil
	if old then
		if old.IsPlaying then
			fade(old, 0, duration, function()
				old:Destroy()
			end)
		else
			old:Destroy()
		end
	end
	if list.Active then
		start(list, new, duration)
	end
end

local function setActive(list: Playlist, active: boolean)
	if list.Active == active or #list.Songs == 0 then
		return
	end
	list.Active = active
	local current = list.Current
	if active then
		if current then
			start(list, current, RUN_FADE)
		else
			advance(list, RUN_FADE)
		end
	elseif current then
		if list.KeepsPlace then
			fade(current, 0, RUN_FADE, function()
				current:Stop()
			end)
		else
			list.Current = nil
			fade(current, 0, RUN_FADE, function()
				current:Destroy()
			end)
		end
	end
end

local function update(list: Playlist)
	local current = list.Current
	if not list.Active or not current then
		return
	end
	if current.IsReady and current.TimeLength > 0 then
		list.LoadingSince = os.clock()
		if not list.Next then
			list.Next = createSong(pick(list))
		end
		if not current.IsPlaying or current.TimePosition >= current.TimeLength - SONG_FADE then
			advance(list, SONG_FADE)
		end
	elseif os.clock() - list.LoadingSince > LOAD_TIMEOUT then
		if not warned[current.Name] then
			warned[current.Name] = true
			warn(`Music: {current.Name} did not load, so it was skipped`)
		end
		advance(list, SONG_FADE)
	end
end

local Music = {}

Music.Shuffle = "Shuffle"
Music.MaxVolume = 100 -- percent

local choice = Music.Shuffle
local isOn = { Lobby = true, Run = true }
local volume = NORMAL_VOLUME
local started = false
local listeners: { () -> () } = {}

local function tellListeners()
	for _, listener in listeners do
		task.spawn(listener)
	end
end

local function refresh()
	local isRunning = player:GetAttribute("Carrying") ~= nil
	setActive(lobby, isOn.Lobby and not isRunning)
	for level, list in runs do
		setActive(list, isOn.Run and isRunning and player:GetAttribute("PlayLevel") == level)
	end
end

function Music.getChoice(): string
	return choice
end

-- Shuffle, or the name of a lobby song to repeat. Choosing also turns lobby music back on.
function Music.choose(new: string)
	if new ~= choice then
		choice = new
		lobby.Only = if new == Music.Shuffle then nil else new
		if lobby.Next then
			lobby.Next:Destroy()
			lobby.Next = nil
		end
		local current = lobby.Current
		if current then
			lobby.Last = current.Name
			if lobby.Only and current.Name ~= lobby.Only then
				advance(lobby, RUN_FADE)
			end
		end
	end
	isOn.Lobby = true
	refresh()
	tellListeners()
end

-- Lobby and run music turn on and off separately.
function Music.isOn(kind: "Lobby" | "Run"): boolean
	return isOn[kind]
end

function Music.setOn(kind: "Lobby" | "Run", on: boolean)
	isOn[kind] = on
	refresh()
	tellListeners()
end

-- In percent, from 0 to MaxVolume.
function Music.getVolume(): number
	return volume
end

function Music.setVolume(percent: number)
	volume = math.clamp(percent, 0, Music.MaxVolume)
	fader.Volume = volume / NORMAL_VOLUME
	tellListeners()
end

-- Runs after any change to the choice, the volume, or on and off.
function Music.onChanged(listener: () -> ())
	table.insert(listeners, listener)
end

function Music.start()
	if started then
		return
	end
	started = true
	player:GetAttributeChangedSignal("Carrying"):Connect(refresh)
	player:GetAttributeChangedSignal("PlayLevel"):Connect(refresh)
	refresh()
	task.spawn(function()
		while true do
			task.wait(0.25)
			update(lobby)
			for _, list in runs do
				update(list)
			end
		end
	end)
end

return Music
