--!strict
-- Puts one model of every fighter in ReplicatedStorage, so screens can show pictures of
-- them. FighterModels only runs on the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fighters = require(ReplicatedStorage.Shared.Fighters)
local FighterModels = require(script.Parent.FighterModels)

local FighterPictures = {}

function FighterPictures.start()
	local folder = Instance.new("Folder")
	folder.Name = "FighterPictures"
	for id, fighter in Fighters do
		local model = FighterModels.create(fighter, true)
		model.Name = id
		model.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

return FighterPictures
