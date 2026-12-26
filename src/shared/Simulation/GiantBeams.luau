--!strict
-- The beams of the giants in World 2, by Crisp1237. From Stage 8 one of them charges on a steady beat,
-- aims at the player and fires. One hit turns the player and their heroes to dust, and they start again
-- from the beginning: they are held where they are while Client/BeamDust shows it, and after DUST_TIME
-- CarryService sends them home. BeamHit and BeamAt on the Humanoid are when that began, in time(), and where.
--
-- First its thin line follows the player. Then it locks on one place for LOCK seconds, and fires there:
-- * every odd beam is aimed ahead of a player who is running, so wait a moment before going on;
-- * every even one is aimed at where the player is, so keep going.
-- In the air, and on a step that crumbles or sinks, it is always aimed at where the player is, because
-- nobody can wait there. Nothing is random, and the beat starts when the player steps onto the course, so players can learn it.
--
-- There is no room for new attributes on the HumanoidRootPart (see CLAUDE.md), and shurikens are only
-- in World 1. So this uses theirs:
-- ShurikenStart (when they stepped onto the course, 0 on the start roof), ShurikenCount (which beam
-- this is), ShurikenHeight (the last beam that locked), ShurikenFrom (the place it locked on),
-- ShurikenWay (1 or -1: which side it comes from, 0 for no beam) and ShurikenHit (the last one that hit).
-- Client/DuneGiants draws from them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local DuneData = require(ReplicatedStorage.Shared.DuneData)

local group = {}

group.FIRST = 2.5 -- seconds from stepping onto the course to the first charge
group.PERIODS = { [8] = 4.4, [9] = 3.8, [10] = 3.3 } :: { [number]: number } -- seconds from one charge to the next, by stage
group.WARNING = 1.5 -- seconds from the charge to the beam
group.LOCK = 0.6 -- the last part of that, when it doesn't move any more
group.TIME = 0.3 -- seconds that the beam can hit
group.PAST = 80 -- studs that the beam goes on behind the place it is aimed at, into the sand
group.RADIUS = 2.6 -- studs from the middle of the beam to the middle of a player that it hits

local WORLD = 2
local COURSES = { [2] = "Dunes", [3] = "Shards", [5] = "Shibuya" } :: { [number]: string } -- what MapBuilder marks an island with
local ZONE = 5 -- studs from the middle of the ring that it can hit at all. So players who left the ring are safe,
-- also when they jump into the light higher up.
local AHEAD = 25 -- a giant has to be this many studs farther along than the player, so they can see it
local NEAREST = 3 -- only so many of them take turns: the closest ones, beside the course. Their beams come
-- in steep and from the side. One from straight ahead is so flat that players jump into it.
local WANDER = 0.16 -- radians per second: there and back in about 40 seconds
local LEAD = 0.85 -- seconds that it aims ahead. A bit more than LOCK, so there is room to stop
local LAST = 262 -- no new ones after this many studs, close to the safe zone
local FOOT, DOWN = Vector3.new(1.4, 0.4, 1.4), Vector3.new(0, -3.6, 0) -- the same as in Crumble

group.DUST_TIME = 1.5 -- seconds from a hit until they are sent home

local function getNumber(item: Instance, name: string): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- When a beam hit this player, or 0.
function group.getHit(humanoid: Humanoid): number
	return getNumber(humanoid, "BeamHit")
end

-- Whether they are all dust by now, for CarryService.
function group.isGone(humanoid: Humanoid): boolean
	local hit = group.getHit(humanoid)
	return hit > 0 and time() >= hit + group.DUST_TIME
end

-- The middle of the player's own course in the bone desert or on the parkour of World 3 or 5 (ShardParkour and ShibuyaCourse),
-- in any stage. Simulation/Parkour asks for it: all courses are equally long and wide.
function group.getCourse(player: Player): number?
	local mark = COURSES[player:GetAttribute("PlayLevel") :: number]
	if not mark then
		return nil
	end
	local map = Workspace:FindFirstChild("Map")
	local name = player:GetAttribute("Island")
	local island = map and type(name) == "string" and map:FindFirstChild(name)
	if not island or island:GetAttribute(mark) ~= true then
		return nil
	end
	local middle = island:GetAttribute("Middle")
	return if type(middle) == "number" then middle else nil
end

-- The same, but only while they play a stage with beams.
function group.getMiddle(player: Player): number?
	return if group.getPeriod(player) then group.getCourse(player) else nil
end

function group.getPeriod(player: Player): number?
	local stage = player:GetAttribute("PlayStage")
	return if type(stage) == "number" and player:GetAttribute("PlayLevel") == WORLD then group.PERIODS[stage] else nil
end

-- How far a giant has wandered from its place by now, in the world's directions. The server and the
-- device both need it, because a beam starts at its mouth. Client/DuneGiants moves the model with it.
function group.getWalk(index: number, walk: Vector3, now: number): Vector3
	local turn = now * WANDER + index * 2.4
	local share = 0.7 * math.sin(turn) + 0.3 * math.sin(turn * 2.3 + index)
	return Vector3.new(walk.X, 0, -walk.Z) * share
end

-- When this one starts to charge.
function group.getTime(start: number, count: number, period: number): number
	return start + group.FIRST + (count - 1) * period
end

-- Which giant fires this one, and where its mouth is now. nil if none is in front of the player.
function group.getShooter(player: Player, count: number, at: Vector3): (number?, Vector3)
	local middle = group.getMiddle(player)
	local giants = DuneData.Giants[getNumber(player, "PlayStage")]
	if not middle or not giants then
		return nil, Vector3.zero
	end
	local along = DuneData.Start.Z - at.Z
	local ahead: { number } = {}
	for index, giant in giants do
		if giant.Along > along + AHEAD then
			table.insert(ahead, index)
		end
	end
	if #ahead == 0 then
		return nil, Vector3.zero
	end
	table.sort(ahead, function(a, b)
		return giants[a].Along < giants[b].Along
	end)
	local index = ahead[count % math.min(#ahead, NEAREST) + 1]
	local mouth = giants[index].Mouth
	return index, Vector3.new(middle + mouth.X, DuneData.Start.Y + mouth.Y, DuneData.Start.Z - mouth.Z) + group.getWalk(index, giants[index].Walk, time())
end

-- Whether the player stands on something that stays. Simulation/Crumble has the steps that don't.
local function canWait(humanoid: Humanoid, root: BasePart): boolean
	if humanoid.FloorMaterial == Enum.Material.Air then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	params.RespectCanCollide = true
	local floor = Workspace:Blockcast(root.CFrame.Rotation + root.Position, FOOT, DOWN, params)
	return floor ~= nil and floor.Instance:GetAttribute("Falls") == nil
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, deltaTime: number)
	local hit = group.getHit(humanoid)
	if player:GetAttribute("PlayLevel") ~= WORLD then
		if hit ~= 0 then
			humanoid:SetAttribute("BeamHit", 0)
		end
		return -- Shurikens has the other attributes there
	end
	local now = time()
	local start = getNumber(root, "ShurikenStart")
	local along = DuneData.Start.Z - root.Position.Z
	local period = group.getPeriod(player)
	if not period or not group.getMiddle(player) or along <= 0 or along > DuneData.Finish.Along then
		if start ~= 0 then
			root:SetAttribute("ShurikenStart", 0)
			root:SetAttribute("ShurikenCount", 0)
			root:SetAttribute("ShurikenHeight", 0)
			root:SetAttribute("ShurikenWay", 0)
			root:SetAttribute("ShurikenHit", 0)
		end
		if hit ~= 0 then
			humanoid:SetAttribute("BeamHit", 0)
		end
		return
	end
	if hit > 0 then -- they turn to dust where they are
		local at = humanoid:GetAttribute("BeamAt")
		if typeof(at) == "Vector3" then
			root.CFrame += at - root.Position
		end
		root.AssemblyLinearVelocity = Vector3.zero
		return
	end
	if start == 0 then
		start = now
		root:SetAttribute("ShurikenStart", start)
		root:SetAttribute("ShurikenHeight", 0)
	end

	local count = math.floor((now - start - group.FIRST) / period) + 1
	if count < 1 then
		return
	end
	if count ~= getNumber(root, "ShurikenCount") then
		root:SetAttribute("ShurikenCount", count)
		root:SetAttribute("ShurikenWay", if along < LAST then 1 else 0)
	end
	local way = getNumber(root, "ShurikenWay")
	local age = now - group.getTime(start, count, period)
	if way ~= 0 and age >= group.WARNING - group.LOCK and getNumber(root, "ShurikenHeight") ~= count then
		local lead = Vector3.zero
		if count % 2 == 1 and canWait(humanoid, root) then
			lead = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * LEAD
		end
		local place = root.Position + lead
		local shooter, mouth = group.getShooter(player, count, place)
		way = if not shooter then 0 elseif mouth.X > place.X then -1 else 1
		root:SetAttribute("ShurikenHeight", count)
		root:SetAttribute("ShurikenFrom", place)
		root:SetAttribute("ShurikenWay", way)
	end

	local place = root:GetAttribute("ShurikenFrom")
	if way ~= 0 and typeof(place) == "Vector3" and getNumber(root, "ShurikenHeight") == count and age >= group.WARNING and age < group.WARNING + group.TIME and getNumber(root, "ShurikenHit") ~= count then
		local _, mouth = group.getShooter(player, count, place)
		local line = place - mouth
		local offset = root.Position - mouth
		local share = math.clamp(offset:Dot(line.Unit), 0, line.Magnitude + group.PAST)
		if (offset - line.Unit * share).Magnitude < group.RADIUS and (root.Position - place).Magnitude < ZONE then
			root:SetAttribute("ShurikenHit", count)
			humanoid:SetAttribute("BeamHit", now)
			humanoid:SetAttribute("BeamAt", root.Position)
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end
end

return group
