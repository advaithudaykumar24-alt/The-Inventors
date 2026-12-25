--!strict
-- The one ability of each hero in the hotbar, as far as it changes how someone moves: running faster, being
-- thrown forward, floating over gaps, and being slowed, stunned or pushed by a rival in a race. What an
-- ability does is in Race/RaceConfig. Server/Race/Hits decides who is hit in a race.
--
-- owner is a player, or the model of a computer racer. Its attributes say which heroes it has: Ability1 to
-- Ability5 (their ids) and AbilityPower1 to AbilityPower5 (the Power of their relics). In a race it also has
-- Racing, RaceRest (the slot that has to rest) and RaceGap (studs behind the leader).
--
-- Attributes on the HumanoidRootPart. All times are in time():
--   Used and UsedToo: when the ability in slots 1 to 3, and in slots 4 and 5, was last used
--   Spent: when a shield or The All-Seeing's undo last stopped something. Older ones are used up.
--   GroundY: how high they were when they last stood on something
--   Rush and HighJump: the normal speed and jump height, and the one that was set
-- and only in a race, written by the server:
--   Slow (until, by how much), Gain (until, how much faster), Push (X speed, until, Z speed)
--   Hold: until when they are stunned, silenced, and frozen. Frozen is the start line, and nothing gets rid
--   of it.
--
-- Keep the attributes on the HumanoidRootPart few, small and with short names. All groups together
-- have 1,024 bytes for them. Over that, Roblox gives an error in every step, and the groups after
-- it stop working. So don't store what can be worked out, and put several values in one attribute,
-- like SlotsHeld and Hold.

local Workspace = game:GetService("Workspace")

local RaceConfig = require(script.Parent.Parent.Race.RaceConfig)
local RaceMath = require(script.Parent.Parent.Race.RaceMath)

local group = {}

-- The keys for each hotbar slot. On a phone players tap the slot.
group.Actions = {
	{ Name = "Ability1Action", Keys = { Enum.KeyCode.One, Enum.KeyCode.ButtonL1 } },
	{ Name = "Ability2Action", Keys = { Enum.KeyCode.Two, Enum.KeyCode.ButtonR1 } },
	{ Name = "Ability3Action", Keys = { Enum.KeyCode.Three, Enum.KeyCode.ButtonY } },
	-- Only with a gamepass, and never in a race.
	{ Name = "Ability4Action", Keys = { Enum.KeyCode.Four, Enum.KeyCode.DPadLeft } },
	{ Name = "Ability5Action", Keys = { Enum.KeyCode.Five, Enum.KeyCode.DPadRight } },
}

local SLOTS = #group.Actions
local LIFT_TIME = 0.06 -- seconds at the start of a push that lift the racer off the ground
local FLOAT_AHEAD, FLOAT_UP, FLOAT_DOWN = 5, 7, 14 -- studs that a floating player looks for the next roof
local STANDING = 3 -- studs from the ground to the middle of a player
local FLOAT_SPEED = 26 -- studs per second, the fastest they float up

local flat = Vector3.new(1, 0, 1)

local function getNumber(item: Instance, name: string): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function getVector(item: Instance, name: string): Vector3
	local value = item:GetAttribute(name)
	return if typeof(value) == "Vector3" then value elseif typeof(value) == "Vector2" then Vector3.new(value.X, value.Y, 0) else Vector3.zero
end

-- The hero in a slot, and the Power of its relics. nil if there is none, or if it can't be used now.
function group.getHero(owner: Instance, slot: number): (string?, number)
	local id = owner:GetAttribute(`Ability{slot}`)
	if type(id) ~= "string" then
		return nil, 0
	end
	if owner:GetAttribute("Racing") and (slot > RaceConfig.Loadout.Slots or slot == owner:GetAttribute("RaceRest")) then
		return nil, 0
	end
	return id, getNumber(owner, `AbilityPower{slot}`)
end

function group.getAbility(owner: Instance, slot: number): RaceMath.Scaled?
	local id, power = group.getHero(owner, slot)
	return if id then RaceMath.getAbility(id, power) else nil
end

-- The server uses this in a race: until when they are stunned, silenced or frozen. nil changes nothing.
function group.hold(root: Instance, stunned: number?, silenced: number?, frozen: number?)
	local hold = getVector(root, "Hold")
	root:SetAttribute("Hold", Vector3.new(stunned or hold.X, silenced or hold.Y, frozen or hold.Z))
end

-- When the ability in a slot was last used. 0 for never.
function group.getUsed(root: Instance, slot: number): number
	local times = getVector(root, if slot <= 3 then "Used" else "UsedToo")
	local place = if slot <= 3 then slot else slot - 3
	return if place == 1 then times.X elseif place == 2 then times.Y else times.Z
end

local function setUsed(root: Instance, slot: number, now: number)
	local function get(other: number): number
		return if other == slot then now else group.getUsed(root, other)
	end
	if slot <= 3 then
		root:SetAttribute("Used", Vector3.new(get(1), get(2), get(3)))
	else
		root:SetAttribute("UsedToo", Vector2.new(get(4), get(5)))
	end
end

-- When it can be used again.
function group.getReady(owner: Instance, root: Instance, slot: number): number
	local ability, used = group.getAbility(owner, slot), group.getUsed(root, slot)
	if not ability or used <= 0 then
		return 0
	end
	return used + RaceMath.getCooldown(ability, getNumber(owner, "RaceGap"))
end

-- Whether an ability that is on right now has this, such as "Immune". Returns the slot it is in.
-- Shields and undos are over once they have stopped something.
function group.findActive(owner: Instance, root: Instance, name: string): number?
	local now = time()
	for slot = 1, SLOTS do
		local used = group.getUsed(root, slot)
		if used > 0 then
			local ability = group.getAbility(owner, slot)
			if ability and (ability :: any)[name] and now < used + (ability.Duration or 0) then
				if (name ~= "Blocks" and name ~= "Undo") or used > getNumber(root, "Spent") then
					return slot
				end
			end
		end
	end
	return nil
end

-- Whether they can't walk, jump or dash now.
function group.isHeld(owner: Instance, root: Instance): boolean
	local now, hold = time(), getVector(root, "Hold")
	if now < hold.Z then
		return true
	end
	return now < hold.X and not group.findActive(owner, root, "Immune")
end

-- Stops one shuriken or one hit, if anything can. Only for the simulation and the server.
function group.takeBlock(owner: Instance, root: Instance): boolean
	if group.findActive(owner, root, "Immune") or group.findActive(owner, root, "Hidden") then
		return true
	end
	if group.findActive(owner, root, "Blocks") or group.findActive(owner, root, "Undo") then
		root:SetAttribute("Spent", time())
		return true
	end
	return false
end

-- Multiplies the walking speed or the jump height. CarryService sets their normal value: if it isn't
-- the one that was set here in the last step, CarryService has just changed it. The attribute holds
-- both: the normal value, and the one that was set, or -1 for none.
local function boost(humanoid: Humanoid, root: BasePart, property: string, name: string, factor: number)
	local value: number = (humanoid :: any)[property]
	if property == "WalkSpeed" then
		-- Sprint comes after this in every step, and makes players faster again.
		local sprint = getNumber(root, "SprintSpeed")
		if sprint > 0 and math.abs(value - sprint) < 0.01 then
			value = getNumber(root, "SprintBase")
		end
	end
	local last = root:GetAttribute(name)
	local base = if typeof(last) == "Vector2" and last.Y >= 0 and math.abs(value - last.Y) < 0.01 then last.X else value
	local wanted = base * factor
	if math.abs(value - wanted) >= 0.01 then
		(humanoid :: any)[property] = wanted
	end
	root:SetAttribute(name, Vector2.new(base, if factor ~= 1 then wanted else -1))
end

local function getAhead(humanoid: Humanoid, root: BasePart): Vector3
	local direction = humanoid.MoveDirection * flat
	if direction.Magnitude < 0.1 then
		direction = root.CFrame.LookVector * flat
	end
	return if direction.Magnitude > 0.01 then direction.Unit else Vector3.zAxis
end

-- Thrown forward by Branch Launch or Snake Grab, in an arc that ends as high as they last stood.
local function launch(humanoid: Humanoid, root: BasePart, ability: RaceMath.Scaled)
	local travel = ability.Travel or 0.5
	local low = 0 -- how far they have fallen already
	if ability.Rescue then
		low = math.max(getNumber(root, "GroundY") + 2 - root.Position.Y, 0)
	end
	local rise = Workspace.Gravity * travel / 2 + low / travel
	local ahead = getAhead(humanoid, root) * ((ability.Warp or 0) / travel)
	root.AssemblyLinearVelocity = Vector3.new(ahead.X, rise, ahead.Z)
end

-- Floats at the height of the last roof, or of the next one if that is higher.
local function float(humanoid: Humanoid, root: BasePart)
	local velocity = root.AssemblyLinearVelocity
	local wanted = getNumber(root, "GroundY")
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	params.RespectCanCollide = true
	local from = root.Position + getAhead(humanoid, root) * FLOAT_AHEAD + Vector3.new(0, FLOAT_UP, 0)
	local hit = Workspace:Raycast(from, Vector3.new(0, -FLOAT_DOWN, 0), params)
	if hit then
		wanted = math.max(wanted, hit.Position.Y + STANDING + 0.4)
	end
	local rise = math.min((wanted - root.Position.Y) * 9, FLOAT_SPEED)
	if velocity.Y < rise then
		root.AssemblyLinearVelocity = Vector3.new(velocity.X, rise, velocity.Z)
	end
end

-- One step for a player or a computer racer. held has a bit for each slot whose button is down.
function group.step(owner: Instance, humanoid: Humanoid, root: BasePart, held: number)
	local now = time()
	local inAir = humanoid.FloorMaterial == Enum.Material.Air
	local before = getNumber(root, "SlotsHeld")
	local hold = getVector(root, "Hold")
	local isFrozen = now < hold.Z
	local isHeld = group.isHeld(owner, root)
	local isSilenced = now < hold.Y

	if not inAir and math.abs(root.Position.Y - getNumber(root, "GroundY")) > 0.3 then
		root:SetAttribute("GroundY", root.Position.Y)
	end

	for slot = 1, SLOTS do
		local flag = bit32.lshift(1, slot - 1)
		if not bit32.btest(held, flag) or bit32.btest(before, flag) or isFrozen or humanoid.Health <= 0 then
			continue
		end
		local ability = group.getAbility(owner, slot)
		if not ability or now < group.getReady(owner, root, slot) then
			continue
		end
		-- Can't Get Worse also works while they are stunned: that is what it is for.
		if (isHeld or isSilenced) and not ability.Cleanse then
			continue
		end
		setUsed(root, slot, now)
		if ability.Cleanse then
			for _, name in { "Slow", "Push", "Hold" } do
				if root:GetAttribute(name) ~= nil then
					root:SetAttribute(name, nil)
				end
			end
			isHeld, isSilenced = false, false
		end
		if ability.Warp then
			launch(humanoid, root, ability)
		end
	end

	local faster, isFloating = 0, false
	for slot = 1, SLOTS do
		local used = group.getUsed(root, slot)
		local ability = if used > 0 then group.getAbility(owner, slot) else nil
		if ability then
			local isOn = now < used + (ability.Duration or 0)
			faster += if isOn and ability.Speed then ability.Speed else 0
			isFloating = isFloating or (isOn and ability.Hover == true)
			if ability.Warp and now > used and now < used + (ability.Travel or 0) then
				-- The character brakes in the air, so it needs its speed again in every step.
				local over = root.AssemblyLinearVelocity * flat
				local direction = if over.Magnitude > 1 then over.Unit else getAhead(humanoid, root)
				local fast = direction * (ability.Warp / (ability.Travel or 1))
				root.AssemblyLinearVelocity = Vector3.new(fast.X, root.AssemblyLinearVelocity.Y, fast.Z)
			end
		end
	end

	local isImmune = group.findActive(owner, root, "Immune") ~= nil
	local gain, slow, push = getVector(root, "Gain"), getVector(root, "Slow"), getVector(root, "Push")
	if now < gain.X then
		faster += gain.Y
	end
	local factor = 1 + math.min(faster, RaceConfig.Limits.Speed)
	if now < slow.X and not isImmune then
		factor *= 1 - slow.Y
	end
	if now < push.Y and not isImmune then
		local rise = root.AssemblyLinearVelocity.Y
		if now < push.Y - RaceConfig.Hits.PushTime + LIFT_TIME then
			rise = math.max(rise, RaceConfig.Hits.Lift)
		end
		root.AssemblyLinearVelocity = Vector3.new(push.X, rise, push.Z)
	end
	if isFloating and inAir then
		float(humanoid, root)
	end
	boost(humanoid, root, "JumpHeight", "HighJump", if isHeld then 0 else 1)
	boost(humanoid, root, "WalkSpeed", "Rush", if isHeld then 0 else factor)
	root:SetAttribute("SlotsHeld", held)
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart)
	local context = player:FindFirstChild("GameplayContext")
	if not context then
		return
	end
	local held = 0
	for slot, wanted in group.Actions do
		local action = context:FindFirstChild(wanted.Name) :: InputAction?
		if action and action:GetState() == true then
			held += bit32.lshift(1, slot - 1)
		end
	end
	group.step(player, humanoid, root, held)
end

return group
