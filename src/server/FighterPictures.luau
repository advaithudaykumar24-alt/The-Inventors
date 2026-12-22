--!strict
-- Keeps models of fighters in ReplicatedStorage, so screens can show pictures of them.
-- FighterModels only runs on the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fighters = require(ReplicatedStorage.Shared.Fighters)
local FighterModels = require(script.Parent.FighterModels)

local folder = Instance.new("Folder")
folder.Name = "FighterPictures"

local FighterPictures = {}

-- Makes sure there is a model of this fighter with this modifier. Modifier looks are only
-- built once someone owns one. The name must match HeroCards on the player's device.
function FighterPictures.add(id: string, modifier: string?)
	local name = if modifier then `{id}/{modifier}` else id
	local fighter = Fighters[id]
	if fighter and not folder:FindFirstChild(name) then
		local model = FighterModels.create(fighter, true, modifier)
		model.Name = name
		model.Parent = folder
	end
end

function FighterPictures.start()
	for id in Fighters do
		FighterPictures.add(id)
	end
	folder.Parent = ReplicatedStorage
end

return FighterPictures
