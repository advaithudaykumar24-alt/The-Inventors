--!strict
-- Hero abilities, used with the jump button in the air. CarryService sets which one the
-- character has, from the first fighter in the stack. The numbers are in Shared/Config.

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

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart)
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
