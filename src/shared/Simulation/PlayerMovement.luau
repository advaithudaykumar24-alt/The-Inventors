--!strict
-- Hero abilities, used with the jump button in the air. CarryService sets which one the
-- character has, from the first fighter in the stack. Also the speed pads of the shortcuts,
-- and the events that change how players move. The numbers are in Shared/Config.

local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)

local group = {}

local function isJumpHeld(player: Player): boolean
	-- Roblox's own jump action, so it works with a keyboard, controller or phone.
	local contexts = player:FindFirstChild("InputContexts")
	local context = contexts and contexts:FindFirstChild("CharacterContext")
	local action = context and context:FindFirstChild("JumpAction")
	return action ~= nil and (action :: InputAction):GetState() == true
end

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

-- A pad makes the player faster while they keep moving, also through the next jump.
local function simulateShortcut(humanoid: Humanoid, root: BasePart, floor: BasePart?)
	local now = time()
	local ends = (root:GetAttribute("BoostEnds") or 0) :: number
	if floor and string.match(floor.Name, "^Shortcut%d") then
		ends = now + Config.Shortcut.Time
		root:SetAttribute("BoostEnds", ends)
	end
	local direction = humanoid.MoveDirection
	if now < ends and direction.Magnitude > 0.1 then
		local push = direction * humanoid.WalkSpeed * Config.Shortcut.Speed
		root.AssemblyLinearVelocity = Vector3.new(push.X, root.AssemblyLinearVelocity.Y, push.Z)
	end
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

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, deltaTime: number)
	local character = root.Parent :: Instance
	local ability = character:GetAttribute("Ability")
	local power = character:GetAttribute("AbilityPower")
	local strength = if type(power) == "number" then power else 1
	local now = time()

	local held = isJumpHeld(player)
	local pressed = held and root:GetAttribute("AbilityHeld") ~= true
	local used = root:GetAttribute("AbilityUsed") == true
	local dashEnds = (root:GetAttribute("DashEnds") or 0) :: number
	local inAir = humanoid.FloorMaterial == Enum.Material.Air

	if not inAir then
		used = false -- one use per jump
	end
	local floor = if inAir then nil else getFloor(root)
	simulateShortcut(humanoid, root, floor)
	simulateEvent(humanoid, root, floor, inAir, deltaTime)
	local velocity = root.AssemblyLinearVelocity

	if inAir and ability == "Ninja" and pressed and not used then
		used = true
		local jump = math.sqrt(2 * Workspace.Gravity * humanoid.JumpHeight)
		root.AssemblyLinearVelocity = Vector3.new(velocity.X, jump * Config.Abilities.Ninja.Strength * strength, velocity.Z)
	elseif inAir and ability == "Swordsman" and pressed and not used then
		used = true
		dashEnds = now + Config.Abilities.Swordsman.Time
	elseif inAir and ability == "Sorcerer" and held then
		local fall = -Config.Abilities.Sorcerer.Strength / strength
		if velocity.Y < fall then
			root.AssemblyLinearVelocity = Vector3.new(velocity.X, fall, velocity.Z)
		end
	end

	if ability == "Swordsman" and now < dashEnds then
		local direction = humanoid.MoveDirection
		if direction.Magnitude < 0.1 then
			direction = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		end
		local dash = direction.Unit * Config.Abilities.Swordsman.Strength * strength
		root.AssemblyLinearVelocity = Vector3.new(dash.X, math.max(velocity.Y, 0), dash.Z)
	end

	root:SetAttribute("AbilityHeld", held)
	root:SetAttribute("AbilityUsed", used)
	root:SetAttribute("DashEnds", dashEnds)
end

return group
