--!strict
-- Moves the heroes that have an idle in Shared/HeroIdles, in houses, in town and as pets. It is
-- only for show, so each device does it for itself, and only for heroes nearby. The server has
-- already put them in their pose, so they still look right when this rests.
--
-- The idle only plays while a hero stands still. A pet on its way blends out of it, into the straight
-- pose of the rig, and back into it when it stops. Carried heroes hang on joints and are left alone.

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
local BLEND_IN, BLEND_OUT = 0.2, 0.15 -- seconds
-- Studs per second. There is a gap between them, so a slow hero doesn't switch all the time.
local STARTS, STOPS = 1.5, 0.5

type Hero = {
	Parts: HeroIdles.Pieces,
	Shift: number, -- so two of the same hero don't move together
	Limbs: HeroIdles.Places?, -- where they are now. Nothing until it is first drawn.
	From: HeroIdles.Places?, -- where they were when it last started or stopped moving
	Since: number, -- seconds after that
	Moves: boolean,
	Position: Vector3?, -- in the frame before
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
		hero = { Parts = {}, Shift = math.random() * 60, Since = 0, Moves = false }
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

-- Where the limbs of this hero belong now, blended while it starts or stops moving.
local function getLimbs(model: Model, hero: Hero, body: BasePart, deltaTime: number): HeroIdles.Places
	local id = model:GetAttribute("Idle") :: string
	local before = hero.Position
	local speed = if before then (body.Position - before).Magnitude / math.max(deltaTime, 0.001) else 0
	hero.Position = body.Position
	local moves = speed > (if hero.Moves then STOPS else STARTS)
	if moves ~= hero.Moves then
		hero.Moves, hero.From, hero.Since = moves, hero.Limbs, 0
	end
	hero.Since += math.min(deltaTime, LONGEST_FRAME)

	local goal = if moves then HeroIdles.getRest(id) else HeroIdles.getPlaces(id, now + hero.Shift)
	local share = math.min(hero.Since / (if moves then BLEND_OUT else BLEND_IN), 1)
	if share < 1 then
		-- A new hero, or one that was hidden for a while, starts from the pose it is in.
		local from = hero.From or HeroIdles.readLimbs(model, body, hero.Parts) or HeroIdles.getPlaces(id, 0)
		hero.From = from
		goal = HeroIdles.mix(from, goal, share * share * (3 - 2 * share))
	end
	hero.Limbs = goal
	return goal
end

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
			hero.Position = nil
			continue
		end
		local limbs = getLimbs(model, hero, body, deltaTime)
		HeroIdles.addLimbs(model, body, hero.Parts, limbs, parts, places)
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
