--!strict
-- The hero abilities in the hotbar, and the events that change how players move. HouseService
-- sets which abilities a player has, from the owned heroes they equipped. The numbers are in
-- Shared/Config.
--
-- Attributes on the HumanoidRootPart, for the hotbar, effects and sounds: NinjaReady,
-- SwordsmanReady and SorcererReady say when that ability can be used again. DashEnds and
-- GlideEnds say when those stop. All are in time().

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

local function simulateAbilities(player: Player, humanoid: Humanoid, root: BasePart, inAir: boolean)
	local context = player:FindFirstChild("GameplayContext")
	if not context then
		return
	end
	local now = time()
	local dashEnds, dashPower = getNumber(root, "DashEnds", 0), getNumber(root, "DashPower", 1)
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
		local velocity = root.AssemblyLinearVelocity
		if class == "Swordsman" then
			dashEnds, dashPower = now + ability.Time, power
		elseif not inAir then
			continue -- the others only work in the air, so a press on the ground costs nothing
		elseif class == "Ninja" then
			local jump = math.sqrt(2 * Workspace.Gravity * humanoid.JumpHeight)
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, jump * ability.Strength * power, velocity.Z)
			glideEnds = 0
		elseif class == "Sorcerer" then
			glideEnds, glidePower = now + ability.Time, power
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
	if now < dashEnds then
		local direction = humanoid.MoveDirection
		if direction.Magnitude < 0.1 then
			direction = flat(root.CFrame.LookVector)
		end
		if direction.Magnitude > 0.01 then
			local dash = direction.Unit * Config.Abilities.Swordsman.Strength * dashPower
			root.AssemblyLinearVelocity = Vector3.new(dash.X, math.max(velocity.Y, 0), dash.Z)
		end
	end

	root:SetAttribute("DashEnds", dashEnds)
	root:SetAttribute("DashPower", dashPower)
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
