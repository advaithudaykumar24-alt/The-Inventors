--!strict
-- Builds simple placeholder fighters out of blocks. Replace with real models later.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fighters = require(ReplicatedStorage.Shared.Fighters)

local FighterModels = {}

-- anchored = true for the display stand, false for one being carried.
function FighterModels.create(fighter: Fighters.Fighter, anchored: boolean): Model
	local model = Instance.new("Model")
	model.Name = fighter.Id

	local function addPart(name: string, size: Vector3, position: Vector3, color: Color3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Position = position
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = anchored
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Massless = true
		part.Parent = model
		return part
	end

	local skin = Color3.fromRGB(255, 210, 170)
	local body = addPart("Body", Vector3.new(2, 2, 1), Vector3.zero, fighter.MainColor)
	addPart("FighterHead", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 1.6, 0), skin)
	addPart("Headband", Vector3.new(1.3, 0.3, 1.3), Vector3.new(0, 1.85, 0), fighter.AccentColor)
	addPart("Belt", Vector3.new(2.1, 0.3, 1.1), Vector3.new(0, -0.7, 0), fighter.AccentColor)
	addPart("LegL", Vector3.new(0.9, 2, 0.9), Vector3.new(-0.5, -2, 0), fighter.MainColor)
	addPart("LegR", Vector3.new(0.9, 2, 0.9), Vector3.new(0.5, -2, 0), fighter.MainColor)
	model.PrimaryPart = body

	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part ~= body then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = body
			weld.Part1 = part
			weld.Parent = part
		end
	end

	return model
end

return FighterModels
