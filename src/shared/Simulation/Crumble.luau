--!strict
-- The bones and pillars of World 2 that don't last, by Crisp1237. Nothing happens to them until a
-- player stands on one:
-- * "Crumble": an old, cracked rib or a broken pillar. It shakes for a moment, then falls apart.
-- * "Slide": a round stone. It slips down into the sand, slowly, from the first step on it.
-- They don't come back during a run. All of them are whole again once the player is on the start roof,
-- so after a delivery, a fall or walking back.
--
-- Server/DuneCourse sets the tag and these attributes on the invisible shapes: Step (its number),
-- Falls (which of the two), Home (its place) and Wait or Speed. FallAt is when someone first stood on
-- it, in time(). It is the only thing that changes, and Client/BoneDunes draws from it.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local DuneData = require(ReplicatedStorage.Shared.DuneData)

local group = {}

group.TAG = "CrumbleStep"
group.DEEP = 44 -- studs that a round stone slips down before it is gone

local WORLD = 2
local AWAY = Vector3.new(0, 200, 0) -- where a crumbled one goes, under the map
local FOOT = Vector3.new(1.4, 0.4, 1.4) -- about as wide as a player's feet
local DOWN = Vector3.new(0, -3.6, 0) -- from the middle of a player to just below the floor
local WALL = 60 -- studs from the middle of a course: farther away is someone else's

-- The shapes of each step of each course. Only a list of what is in the map, so it never has to be
-- rolled back.
type Steps = { [number]: { BasePart } }
local courses: { [Instance]: Steps } = {}

-- How far a round stone has slipped, for show too.
function group.getDepth(fallAt: number, speed: number): number
	return math.min((time() - fallAt) * speed, group.DEEP)
end

local function getSteps(player: Player): (Steps?, number)
	local map = Workspace:FindFirstChild("Map")
	local name = player:GetAttribute("Island")
	local island = map and type(name) == "string" and map:FindFirstChild(name)
	local course = island and island:FindFirstChild("Course")
	local middle = island and island:GetAttribute("Middle")
	if not course or type(middle) ~= "number" then
		return nil, 0
	end
	return courses[course], middle
end

function group.Simulate()
	for _, steps in courses do
		for _, parts in steps do
			for _, part in parts do
				if RunService:GetPredictionStatus(part) == Enum.PredictionStatus.None and RunService:IsClient() then
					continue
				end
				local home = part:GetAttribute("Home") :: CFrame
				local fallAt = part:GetAttribute("FallAt")
				local at, speed = home, 0
				if type(fallAt) == "number" and fallAt > 0 then
					if part:GetAttribute("Falls") == "Slide" then
						speed = part:GetAttribute("Speed") :: number
						local depth = group.getDepth(fallAt, speed)
						at = if depth >= group.DEEP then home - AWAY else home - Vector3.new(0, depth, 0)
						speed = if depth >= group.DEEP then 0 else speed
					elseif time() >= fallAt + (part:GetAttribute("Wait") :: number) then
						at = home - AWAY
					end
				end
				if part.CFrame ~= at then
					part.CFrame = at
				end
				local velocity = Vector3.new(0, -speed, 0) -- so a player goes down with it
				if part.AssemblyLinearVelocity ~= velocity then
					part.AssemblyLinearVelocity = velocity
				end
			end
		end
	end
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart)
	if player:GetAttribute("PlayLevel") ~= WORLD then
		return
	end
	local steps, middle = getSteps(player)
	if not steps then
		return
	end
	local along = DuneData.Start.Z - root.Position.Z
	if along <= 0 or math.abs(root.Position.X - middle) > WALL then
		for _, parts in steps do
			for _, part in parts do
				if (part:GetAttribute("FallAt") or 0) ~= 0 then
					part:SetAttribute("FallAt", 0)
				end
			end
		end
		return
	end
	if humanoid.FloorMaterial == Enum.Material.Air then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	local hit = Workspace:Blockcast(CFrame.new(root.Position), FOOT, DOWN, params)
	local index = hit and hit.Instance:GetAttribute("Step")
	local parts = if type(index) == "number" then steps[index] else nil
	for _, part in parts or {} do
		if (part:GetAttribute("FallAt") or 0) == 0 then
			part:SetAttribute("FallAt", time())
		end
	end
end

function group.Start()
	local function add(part: Instance)
		local course, index = part.Parent, part:GetAttribute("Step")
		if not course or not part:IsA("BasePart") or type(index) ~= "number" then
			return
		end
		local steps = courses[course] or {}
		courses[course] = steps
		steps[index] = steps[index] or {}
		table.insert(steps[index], part)
		if RunService:IsClient() then
			RunService:SetPredictionMode(part, Enum.PredictionMode.On) -- devices only simulate anchored parts when asked
		end
	end
	local function remove(part: Instance)
		for course, steps in courses do
			for index, parts in steps do
				local place = table.find(parts, part :: BasePart)
				if place then
					table.remove(parts, place)
					if #parts == 0 then
						steps[index] = nil
					end
					if next(steps) == nil then
						courses[course] = nil
					end
					return
				end
			end
		end
	end
	CollectionService:GetInstanceAddedSignal(group.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(group.TAG):Connect(remove)
	for _, part in CollectionService:GetTagged(group.TAG) do
		add(part)
	end
end

return group
