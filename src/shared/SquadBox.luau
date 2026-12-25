--!strict
-- The wooden box that a squad brings back. Nothing about it says who is inside. The middle of the model is its
-- PrimaryPart, and it weighs nothing and touches nothing.

local SIZE = 2.1 -- studs
local BAND = 0.26
local WOOD, DARK, GOLD = Color3.fromRGB(176, 122, 72), Color3.fromRGB(92, 56, 34), Color3.fromRGB(255, 205, 50)

local SquadBox = {}

function SquadBox.create(anchored: boolean): Model
	local model = Instance.new("Model")
	model.Name = "SquadBox"
	local function add(name: string, size: Vector3, place: CFrame, color: Color3, material: Enum.Material): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = place
		part.Color = color
		part.Material = material
		part.Anchored = anchored
		part.Massless = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.Parent = model
		return part
	end
	local body = add("Box", Vector3.one * SIZE, CFrame.identity, WOOD, Enum.Material.WoodPlanks)
	local half = SIZE / 2
	for _, x in { -half, half } do
		for _, y in { -half, half } do
			add("Band", Vector3.new(BAND, BAND, SIZE + BAND), CFrame.new(x, y, 0), DARK, Enum.Material.Wood)
			add("Band", Vector3.new(BAND, SIZE + BAND, BAND), CFrame.new(x, 0, y), DARK, Enum.Material.Wood)
			add("Band", Vector3.new(SIZE + BAND, BAND, BAND), CFrame.new(0, x, y), DARK, Enum.Material.Wood)
		end
	end
	-- A question mark on every side.
	for turn = 0, 3 do
		local side = CFrame.Angles(0, turn * math.pi / 2, 0) * CFrame.new(0, 0, -half - 0.03)
		add("Mark", Vector3.new(0.7, 0.2, 0.08), side * CFrame.new(0, 0.6, 0), GOLD, Enum.Material.SmoothPlastic)
		add("Mark", Vector3.new(0.2, 0.5, 0.08), side * CFrame.new(-0.32, 0.35, 0), GOLD, Enum.Material.SmoothPlastic)
		add("Mark", Vector3.new(0.42, 0.2, 0.08), side * CFrame.new(-0.12, 0.08, 0), GOLD, Enum.Material.SmoothPlastic)
		add("Mark", Vector3.new(0.2, 0.34, 0.08), side * CFrame.new(0, -0.14, 0), GOLD, Enum.Material.SmoothPlastic)
		add("Mark", Vector3.new(0.22, 0.22, 0.08), side * CFrame.new(0, -0.58, 0), GOLD, Enum.Material.SmoothPlastic)
	end
	model.PrimaryPart = body
	if not anchored then
		for _, part in model:GetChildren() do
			if part ~= body then
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = body, part :: BasePart
				weld.Parent = part
			end
		end
	end
	return model
end

return SquadBox
