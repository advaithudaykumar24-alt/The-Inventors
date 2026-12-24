--!strict
-- Moves the heroes that have an idle in Shared/HeroIdles, in houses, in town and as pets. It is
-- only for show, so each device does it for itself, and only for heroes nearby. The server has
-- already put them in their pose, so they still look right when this rests.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local HeroIdles = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HeroIdles"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local TAG = "HeroLimb"
local DRAW_DISTANCE = 90
local LONGEST_FRAME = 1 / 20 -- a slow frame moves heroes this many seconds at most, so they don't jump
local STATUE = "StatueHero" -- the bronze ones on the fountain in town, which hold still

type Hero = {
	Parts: HeroIdles.Pieces,
	Shift: number, -- so two of the same hero don't move together
}

local heroes: { [Model]: Hero } = {}
local owners: { [Instance]: Model } = {}

local function add(item: Instance)
	local model = item.Parent
	if not item:IsA("BasePart") or not model or not model:IsA("Model") then
		return
	end
	-- HeroCards moves the ones in menus.
	if model.Name == STATUE or not item:IsDescendantOf(Workspace) then
		return
	end
	local hero = heroes[model]
	if not hero then
		hero = { Parts = {}, Shift = math.random() * 60 }
		heroes[model] = hero
	end
	HeroIdles.addPiece(hero.Parts, item)
	owners[item] = model
end

local function remove(item: Instance)
	local model = owners[item]
	local hero = model and heroes[model]
	owners[item] = nil
	if hero then
		hero.Parts[item :: BasePart] = nil
		if not next(hero.Parts) then
			heroes[model] = nil
		end
	end
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
for _, item in CollectionService:GetTagged(TAG) do
	add(item)
end

-- Adds up the length of each frame. os.clock() is read a little earlier or later in every frame,
-- which made heroes jitter.
local now = 0

RunService.RenderStepped:Connect(function(deltaTime)
	now += math.min(deltaTime, LONGEST_FRAME)
	local camera = Workspace.CurrentCamera
	if not camera or Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled then
		return
	end
	local eye = camera.CFrame.Position
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for model, hero in heroes do
		local body = model.PrimaryPart
		-- The body can arrive a moment after the other parts. Carried heroes are joined together.
		if not body or not body.Anchored or (body.Position - eye).Magnitude > DRAW_DISTANCE then
			continue
		end
		HeroIdles.addPlaces(model, body, hero.Parts, now + hero.Shift, parts, places)
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
