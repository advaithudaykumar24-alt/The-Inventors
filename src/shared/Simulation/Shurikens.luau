--!strict
-- Shurikens on the rooftop course of World 1, by Crisp1237. On a steady beat a puff of smoke appears
-- beside the player, and then a shuriken flies out of it, across where they are heading. Jump over it
-- or wait. A hit knocks the player aside and one of their heroes away (CarryService does that).
--
-- Nothing is random and the beat starts when the player steps onto the course, so the same run always
-- meets the same shurikens and players can learn it.
--
-- Attributes on the HumanoidRootPart, in time() and studs. Client/ShurikenEffects draws from them:
-- ShurikenStart (when they stepped onto the course, 0 on the start house), ShurikenCount (which one
-- this is), ShurikenFrom (where the smoke is), ShurikenWay (1 or -1: which way it flies, 0 for none),
-- ShurikenHit (the last one that hit), ShurikenPush (when the push ends) and ShurikenHeight (how high
-- the player was on the last roof they stood on).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local VillageData = require(ReplicatedStorage.Shared.VillageData)
local VillageSize = require(ReplicatedStorage.Shared.VillageSize)
local PowerState = require(script.Parent.PowerState)

local group = {}

group.ON = false -- AsianPo wants no shurikens for now. With true they are back, and so should their tip be in ReplicatedFirst
group.FIRST = 1.5 -- seconds from stepping onto the course to the first smoke
-- Seconds from one smoke to the next, by stage. During a run it is always the same. Keep them above
-- WARNING + REACH / SPEED, because only one flies at a time.
group.PERIODS = { 4, 3.7, 3.4, 3.2, 3, 2.85, 2.7, 2.6, 2.5, 2.4 }
group.WARNING = 0.9 -- seconds from the smoke to the throw
group.SPEED = 40 -- studs per second
group.REACH = 45 -- studs that it flies

local WORLD = 1
local SIDE = 15 -- studs from the player to the smoke, so it is on the screen
local EDGE = 50 -- the smoke is never farther than this from the middle of the course: houses stand there
local COURSE = VillageSize.Finish.Along - 14 -- no new ones after this many studs, close to the safe zone
local CHEST = 3 -- studs above the roof
local RISE = 4 -- how much higher or lower than the player the next roof can be, in studs
local PUSH_TIME, PUSH_SPEED = 0.2, 26
local LIFT = 18 -- studs per second upwards, so the player is knocked off their feet
-- How close the middle of the player has to be to the shuriken.
local HIT = Vector3.new(1.6, 3, 1.8)

local function getNumber(item: Instance, name: string): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- The middle of the player's own course, while they play World 1.
function group.getMiddle(player: Player): number?
	if player:GetAttribute("PlayLevel") ~= WORLD then
		return nil
	end
	local map = Workspace:FindFirstChild("Map")
	local name = player:GetAttribute("Island")
	local island = map and type(name) == "string" and map:FindFirstChild(name)
	if not island or island:GetAttribute("Village") ~= true then
		return nil
	end
	local middle = island:GetAttribute("Middle")
	return if type(middle) == "number" then middle else nil
end

function group.getPeriod(player: Player): number
	local stage = player:GetAttribute("PlayStage")
	return if type(stage) == "number" then group.PERIODS[stage] or group.PERIODS[1] else group.PERIODS[1]
end

-- When the smoke of this one appears.
function group.getTime(start: number, count: number, period: number): number
	return start + group.FIRST + (count - 1) * period
end

-- Decides where the next one flies, from where the player is and how fast they go.
local function aim(root: BasePart, middle: number, count: number)
	local position, velocity = root.Position, root.AssemblyLinearVelocity
	local side = if count % 2 == 1 then -1 else 1 -- left, right, left, right
	if math.abs(position.X + side * SIDE - middle) > EDGE then
		side = -side
	end
	local ahead = velocity.Z * (group.WARNING + SIDE / group.SPEED)
	local last = VillageData.Start.Z - COURSE
	local z = math.max(position.Z + ahead, last)

	-- Chest high above the roof there. Over a gap, or at a high ridge, it is as high as the player was
	-- on the last roof.
	local standing = getNumber(root, "ShurikenHeight")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	params.RespectCanCollide = true
	local roof = Workspace:Raycast(Vector3.new(position.X, standing + RISE, z), Vector3.new(0, -RISE * 2 - CHEST, 0), params)
	local y = if roof then roof.Position.Y + CHEST else standing

	root:SetAttribute("ShurikenFrom", Vector3.new(position.X + side * SIDE, y, z))
	root:SetAttribute("ShurikenWay", if position.Z > last then -side else 0)
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, deltaTime: number)
	if player:GetAttribute("PlayLevel") == 2 then
		return -- GiantBeams uses the same attributes there
	end
	local now = time()
	local start = getNumber(root, "ShurikenStart")
	local middle = group.getMiddle(player)
	local along = VillageData.Start.Z - root.Position.Z
	if not group.ON or not middle or along <= 0 or along > VillageSize.Finish.Along then
		if start ~= 0 then
			root:SetAttribute("ShurikenStart", 0)
			root:SetAttribute("ShurikenCount", 0)
			root:SetAttribute("ShurikenWay", 0)
			root:SetAttribute("ShurikenHit", 0)
		end
		return
	end
	if start == 0 then
		start = now
		root:SetAttribute("ShurikenStart", start)
	end

	if humanoid.FloorMaterial ~= Enum.Material.Air and math.abs(root.Position.Y - getNumber(root, "ShurikenHeight")) > 0.5 then
		root:SetAttribute("ShurikenHeight", root.Position.Y)
	end

	local period = group.getPeriod(player)
	local count = math.floor((now - start - group.FIRST) / period) + 1
	if count >= 1 and count ~= getNumber(root, "ShurikenCount") then
		root:SetAttribute("ShurikenCount", count)
		aim(root, middle, count)
	end

	local way = getNumber(root, "ShurikenWay")
	local from = root:GetAttribute("ShurikenFrom")
	local flown = (now - group.getTime(start, count, period) - group.WARNING) * group.SPEED
	if count >= 1 and way ~= 0 and typeof(from) == "Vector3" and flown > 0 and flown < group.REACH and getNumber(root, "ShurikenHit") ~= count then
		-- Everywhere it was during this step, so it can't skip a player.
		local step = deltaTime * group.SPEED
		local offset = root.Position - from
		local passed = offset.X * way
		if passed > flown - step - HIT.X and passed < flown + HIT.X and math.abs(offset.Y) < HIT.Y and math.abs(offset.Z) < HIT.Z then
			root:SetAttribute("ShurikenHit", count)
			if PowerState.isGuarded(humanoid) then
				root:SetAttribute("ShurikenWay", 0) -- it bounces off their ability. 0 means that it was no hit
				PowerState.bounce(humanoid)
				return
			end
			root:SetAttribute("ShurikenPush", now + PUSH_TIME)
			local velocity = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, math.max(velocity.Y, LIFT), velocity.Z)
		end
	end
	if now < getNumber(root, "ShurikenPush") then
		local velocity = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(way * PUSH_SPEED, velocity.Y, velocity.Z)
	end
end

return group
