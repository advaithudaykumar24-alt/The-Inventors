--!strict
-- Keeps models of fighters in ReplicatedStorage, so screens can show pictures of them and
-- Pets can copy them.
-- FighterModels only runs on the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Economy)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local FighterModels = require(script.Parent.FighterModels)

local folder = Instance.new("Folder")
folder.Name = "FighterPictures"

local FighterPictures = {}

-- Makes sure there is a model of this fighter with its modifier and crest. Those looks are only built once
-- someone owns one. Economy.getPicture has the names, also for HeroCards and Pets on the player's device.
function FighterPictures.add(fighter: Economy.Owned)
	local name = Economy.getPicture(fighter)
	local design = Fighters[fighter.Id]
	if design and not folder:FindFirstChild(name) then
		local model = FighterModels.create(design, true, fighter.Modifier, fighter.Evolved)
		model.Name = name
		model.Parent = folder
	end
end

function FighterPictures.start()
	for id in Fighters do
		FighterPictures.add({ Id = id })
	end
	folder.Parent = ReplicatedStorage
end

return FighterPictures
