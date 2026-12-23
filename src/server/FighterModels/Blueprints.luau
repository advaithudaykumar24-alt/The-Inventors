--!strict
-- Builds a hero from its design script. The game itself uses the models in Workspace.HeroModels,
-- which people edit by hand. This makes the first version of each one, and steps in when a model
-- is missing, such as in a test place.
--
-- To add models for heroes that have a design but no model yet, run this in Studio's command bar:
--   require(game.ServerScriptService.Server.FighterModels.Blueprints).addMissing()
-- It never changes a model that is already there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Designs = require(script.Parent.Designs)
local Effects = require(script.Parent.Effects)
local Kit = require(script.Parent.Kit)
local buildMystery = require(script.Parent.Mystery)
local WorldHeroes1 = require(script.Parent.WorldHeroes1)
local WorldHeroes2 = require(script.Parent.WorldHeroes2)

local FEET = 2.95 -- studs from the middle of a hero to its feet
local ACROSS, BETWEEN = 12, 16 -- studs from one hero to the next, and from one level to the next
local STAND = Vector3.new(7, 1, 7)
local CORNER = Vector3.new(-60, 0, 0) -- where the first hero of Level 1 stands

local rank: { [string]: number } = {}
for index, rarity in Config.Rarities do
	rank[rarity.Name] = index
end

local Blueprints = {}

Blueprints.Folder = "HeroModels"
Blueprints.Mystery = "MysteryHero"

-- An invisible block in the middle of the hero. The game places a hero by its Root and effects
-- come out of it, so every part that can be seen is free to change. It is locked, so clicks in
-- Studio go through it.
local function addRoot(model: Model): BasePart
	local body = model.PrimaryPart :: BasePart
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = body.Size
	root.CFrame = body.CFrame
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide, root.CanTouch, root.CanQuery = false, false, false
	root.CastShadow = false
	root.Massless = true
	root.Locked = true
	for _, item in body:GetChildren() do
		item.Parent = root
	end
	root.Parent = model
	model.PrimaryPart = root
	return root
end

-- The hero with this id, or the mystery hero, standing around 0 and facing -Z.
function Blueprints.build(id: string): Model
	local model = Instance.new("Model")
	model.Name = id
	local kit = Kit.new(model, true)
	if id == Blueprints.Mystery then
		buildMystery(kit, function()
			return model.PrimaryPart :: BasePart
		end)
		addRoot(model)
		return model
	end

	local fighter = Fighters[id]
	local design = Designs[id] or WorldHeroes1[id] or WorldHeroes2[id]
	if not design then
		warn(`{id} has no model and no design yet`)
		design = Designs.RookieNinja
	end
	design(kit, fighter.MainColor, fighter.AccentColor)
	Effects.add(addRoot(model), id, fighter.MainColor, fighter.AccentColor, rank[fighter.Rarity] or 1)
	return model
end

local function addStand(parent: Instance, place: Vector3, title: string)
	local stand = Instance.new("Part")
	stand.Name = "Stand"
	stand.Size = STAND
	stand.Position = place + Vector3.new(0, STAND.Y / 2, 0)
	stand.Color = Color3.fromRGB(60, 58, 72)
	stand.Material = Enum.Material.SmoothPlastic
	stand.Anchored = true
	stand.Locked = true
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = title
	label.Parent = gui
	gui.Parent = stand
	stand.Parent = parent
end

local function getFolder(parent: Instance, name: string): Instance
	local folder = parent:FindFirstChild(name)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = name
		folder.Parent = parent
	end
	return folder :: Instance
end

-- For Studio, not for the running game. Lines up a model of every hero that has none in
-- Workspace.HeroModels, one row for each level, and returns how many it added.
function Blueprints.addMissing(): number
	local rows: { { Fighters.Fighter } } = {}
	for _, fighter in Fighters do
		rows[fighter.Level] = rows[fighter.Level] or {}
		table.insert(rows[fighter.Level], fighter)
	end

	local all = getFolder(Workspace, Blueprints.Folder)
	local count = 0
	local function add(folder: Instance, id: string, title: string, place: Vector3)
		if all:FindFirstChild(id, true) then
			return
		end
		addStand(getFolder(all, "Stands"), place, title)
		local model = Blueprints.build(id)
		model:PivotTo(CFrame.new(place + Vector3.new(0, STAND.Y + FEET, 0)))
		model.Parent = folder
		count += 1
	end

	add(all, Blueprints.Mystery, "Mystery hero (carried by players)", CORNER - Vector3.new(0, 0, BETWEEN))
	for level, row in rows do
		table.sort(row, function(a, b)
			if a.Rarity ~= b.Rarity then
				return rank[a.Rarity] < rank[b.Rarity]
			end
			return a.Name < b.Name
		end)
		local folder = getFolder(all, `Level {level}`)
		for index, fighter in row do
			local place = CORNER + Vector3.new((index - 1) * ACROSS, 0, (level - 1) * BETWEEN)
			add(folder, fighter.Id, `{fighter.Name}\n{fighter.Rarity}`, place)
		end
	end
	return count
end

return Blueprints
