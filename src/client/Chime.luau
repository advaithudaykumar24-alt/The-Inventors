--!strict
-- Plays a short sound from Shared/Sounds once, for screens that aren't covered by SoundEffects.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Sounds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sounds"))

local Chime = {}

function Chime.play(name: string)
	local output = SoundService:FindFirstChild("EffectsOutput") -- of Client/SoundEffects
	local entry = Sounds.List[name]
	if not output or not entry then
		return
	end
	local sound = Instance.new("AudioPlayer")
	sound.Name = name
	sound.Asset = entry.Asset
	sound.Volume = entry.Volume
	local wire = Instance.new("Wire")
	wire.SourceInstance = sound
	wire.TargetInstance = output
	wire.Parent = sound
	sound.Parent = output
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
end

return Chime
