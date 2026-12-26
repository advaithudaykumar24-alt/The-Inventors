--!strict
-- Remembers the player's music settings between visits. The server keeps them in the save and
-- shows them as attributes of the player's folder Display. This applies them after joining, and sends every change.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Display = require(Shared:WaitForChild("Display"))
local Sounds = require(Shared:WaitForChild("Sounds"))
local Music = require(script.Parent:WaitForChild("Music"))

local request = Shared:WaitForChild("Request") :: RemoteEvent
local player = Players.LocalPlayer

local SEND_DELAY = 0.5 -- so holding + or - sends one change, not ten
local MAX_TRIES = 5

-- Quiet until the save is here, so players who turned the music off never hear it.
local firstChoice, firstVolume = Music.getChoice(), Music.getVolume()
Music.setOn("Lobby", false)
Music.setOn("Run", false)
local display = Display.of(player) :: Folder
while display:GetAttribute("Loaded") == nil do
	display:GetAttributeChangedSignal("Loaded"):Wait()
end

-- Anything the player changed while waiting wins. Returns whether they changed something.
local function applySave(): boolean
	local choice, volume = display:GetAttribute("MusicChoice"), display:GetAttribute("MusicVolume")
	local lobbyOn, runOn = Music.isOn("Lobby"), Music.isOn("Run")
	local changed = lobbyOn or runOn or Music.getVolume() ~= firstVolume or Music.getChoice() ~= firstChoice
	if type(volume) == "number" and Music.getVolume() == firstVolume then
		Music.setVolume(volume)
	end
	-- A song that has left the game goes back to Shuffle.
	if type(choice) == "string" and Music.getChoice() == firstChoice and table.find(Sounds.Lobby, choice) then
		Music.choose(choice)
	end
	Music.setOn("Lobby", lobbyOn or display:GetAttribute("MusicLobby") ~= false)
	Music.setOn("Run", runOn or display:GetAttribute("MusicRun") ~= false)
	return changed
end

local function isSaved(): boolean
	return display:GetAttribute("MusicChoice") == Music.getChoice()
		and display:GetAttribute("MusicVolume") == Music.getVolume()
		and display:GetAttribute("MusicLobby") == Music.isOn("Lobby")
		and display:GetAttribute("MusicRun") == Music.isOn("Run")
end

-- Sends until the server has it, because a request too soon after another one is ignored.
local sending = false
local function send()
	if sending then
		return
	end
	sending = true
	for _ = 1, MAX_TRIES do
		task.wait(SEND_DELAY)
		if isSaved() then
			break
		end
		request:FireServer("Music", {
			Choice = Music.getChoice(),
			Volume = Music.getVolume(),
			Lobby = Music.isOn("Lobby"),
			Run = Music.isOn("Run"),
		})
	end
	sending = false
end

local changed = applySave()
Music.onChanged(send)
if changed then
	send()
end
