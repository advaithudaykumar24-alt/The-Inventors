--!strict
-- The hero abilities in the hotbar, and the events that change how players move. HouseService
-- sets which abilities a player has, from the owned heroes they equipped. The numbers are in
-- Shared/Config. What everyone can do, dashing and jumping twice, is in BasicMoves.
--
-- Attributes on the HumanoidRootPart, for the hotbar, effects and sounds: NinjaReady,
-- SwordsmanReady and SorcererReady say when that ability can be used again. HighJumpEnds,
-- RushEnds and GlideEnds say when those stop. All are in time().

local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)

local group = {}

-- The keys for each hotbar slot. On a phone players tap the slot.
group.Actions = {
	{ Name = "Ability1Action", Keys = { Enum.KeyCode.One, Enum.KeyCode.ButtonL1 } },
	{ Name = "Ability2Action", Keys = { Enum.KeyCode.Two, Enum.KeyCode.ButtonR1 } },
	{ Name = "Ability3Action", Keys = { Enum.KeyCode.Three, Enum.KeyCode.ButtonY } },
}

-- What the player stands on.
local function getFloor(root: BasePart): BasePart?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root.Parent :: Instance }
	params.RespectCanCollide = true
	local hit = Workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), params)
	return if hit then hit.Instance :: BasePart else nil
end

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function simulateEvent(humanoid: Humanoid, root: BasePart, floor: BasePart?, inAir: boolean, deltaTime: number)
	local name = Workspace:GetAttribute("ActiveEvent")
	local event = nil
	for _, one in Config.Events.List do
		if one.Name == name then
			event = one
		end
	end
	local slip = root:GetAttribute("Slip")
	local velocity = root.AssemblyLinearVelocity

	if event and event.Lift and inAir then
		root.AssemblyLinearVelocity = velocity + Vector3.new(0, Workspace.Gravity * event.Lift * deltaTime, 0)
	end
	if event and event.Slide then
		-- Slip is the player's speed as it would be on ice, a little behind what they press.
		-- The difference is added to their place, because the character brakes any speed.
		local after = flat(velocity)
		if floor and string.match(floor.Name, "^Step%d") then
			local wanted = humanoid.MoveDirection * humanoid.WalkSpeed
			local before = if typeof(slip) == "Vector3" then slip else wanted
			after = before:Lerp(wanted, 1 - math.exp(-deltaTime / event.Slide))
			root.CFrame += (after - wanted) * deltaTime
		end
		root:SetAttribute("Slip", after)
	elseif slip ~= nil then
		root:SetAttribute("Slip", nil)
	end
end

local function getNumber(item: Instance, name: string, default: number): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else default
end

-- Multiplies the walking speed or the jump height while a boost is on. CarryService sets their normal
-- value: if it isn't the one that was set here in the last step, CarryService has just changed it.
local function boost(humanoid: Humanoid, root: BasePart, property: string, name: string, factor: number)
	local value: number = (humanoid :: any)[property]
	if property == "WalkSpeed" then
		-- Sprint comes after this in every step, and makes players faster again.
		local sprint = getNumber(root, "SprintSpeed", 0)
		if sprint > 0 and math.abs(value - sprint) < 0.01 then
			value = getNumber(root, "SprintBase", value)
		end
	end
	local set = getNumber(root, `{name}Set`, 0)
	local base = if set > 0 and math.abs(value - set) < 0.01 then getNumber(root, `{name}Base`, value) else value
	local wanted = base * factor
	if math.abs(value - wanted) >= 0.01 then
		(humanoid :: any)[property] = wanted
	end
	root:SetAttribute(`{name}Base`, base)
	root:SetAttribute(`{name}Set`, if factor > 1 then wanted else 0)
end

local function simulateAbilities(player: Player, humanoid: Humanoid, root: BasePart, inAir: boolean)
	local context = player:FindFirstChild("GameplayContext")
	if not context then
		return
	end
	local now = time()
	local highEnds, highPower = getNumber(root, "HighJumpEnds", 0), getNumber(root, "HighJumpPower", 1)
	local rushEnds, rushPower = getNumber(root, "RushEnds", 0), getNumber(root, "RushPower", 1)
	local glideEnds, glidePower = getNumber(root, "GlideEnds", 0), getNumber(root, "GlidePower", 1)

	for slot, wanted in group.Actions do
		local action = context:FindFirstChild(wanted.Name) :: InputAction?
		local held = action ~= nil and action:GetState() == true
		local pressed = held and root:GetAttribute(`Slot{slot}Held`) ~= true
		root:SetAttribute(`Slot{slot}Held`, held)

		local class = player:GetAttribute(`Ability{slot}`)
		local power = getNumber(player, `AbilityPower{slot}`, 1)
		local ability = if type(class) == "string" then (Config.Abilities :: any)[class] else nil
		if not pressed or not ability or ability.Cooldown <= 0 or now < getNumber(root, `{class}Ready`, 0) then
			continue
		end
		if class == "Ninja" then
			highEnds, highPower = now + ability.Time, power
		elseif class == "Swordsman" then
			rushEnds, rushPower = now + ability.Time, power
		elseif class == "Sorcerer" and inAir then
			glideEnds, glidePower = now + ability.Time, power
		else
			continue -- a glide only works in the air, so a press on the ground costs nothing
		end
		root:SetAttribute(`{class}Ready`, now + ability.Cooldown)
	end

	if not inAir then
		glideEnds = 0 -- landing ends it
	end
	local velocity = root.AssemblyLinearVelocity
	if now < glideEnds then
		local fall = -Config.Abilities.Sorcerer.Strength / glidePower
		if velocity.Y < fall then
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, fall, velocity.Z)
		end
	end
	local abilities = Config.Abilities
	boost(humanoid, root, "JumpHeight", "HighJump", if now < highEnds then 1 + abilities.Ninja.Strength * highPower else 1)
	boost(humanoid, root, "WalkSpeed", "Rush", if now < rushEnds then 1 + abilities.Swordsman.Strength * rushPower else 1)

	root:SetAttribute("HighJumpEnds", highEnds)
	root:SetAttribute("HighJumpPower", highPower)
	root:SetAttribute("RushEnds", rushEnds)
	root:SetAttribute("RushPower", rushPower)
	root:SetAttribute("GlideEnds", glideEnds)
	root:SetAttribute("GlidePower", glidePower)
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, deltaTime: number)
	-- Roblox takes the edge of a thin platform for a ladder, so players who missed a jump hung
	-- there, stuck. Nothing in the game can be climbed.
	if humanoid:GetStateEnabled(Enum.HumanoidStateType.Climbing) then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	end
	local inAir = humanoid.FloorMaterial == Enum.Material.Air
	simulateEvent(humanoid, root, if inAir then nil else getFloor(root), inAir, deltaTime)
	simulateAbilities(player, humanoid, root, inAir)
end

return group
