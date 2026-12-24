--!strict
-- What every player can do: dash, and jump once more in the air. The numbers are in Config.Moves.
--
-- Attributes on the HumanoidRootPart, for the dash button, effects and sounds: DashReady says when the
-- next dash is possible, DashEnds when this one stops, and AirJumpAt when the last jump in the air was.
-- All are in time(). InAir is true while the player doesn't stand on anything.

local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)

local group = {}

-- On a phone, players tap the button of Client/DashButton.
group.Actions = {
	{ Name = "DashAction", Keys = { Enum.KeyCode.Q, Enum.KeyCode.ButtonR2 } },
}

local function getNumber(item: Instance, name: string): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function isHeld(context: Instance?, name: string): boolean
	local action = context and context:FindFirstChild(name)
	return action ~= nil and (action :: InputAction):GetState() == true
end

local function simulateDoubleJump(player: Player, humanoid: Humanoid, root: BasePart, inAir: boolean)
	-- Roblox's own jump: Space, A on a controller, or the jump button on a phone.
	local contexts = player:FindFirstChild("InputContexts")
	local held = isHeld(contexts and contexts:FindFirstChild("CharacterContext"), "JumpAction")
	local pressed = held and root:GetAttribute("JumpHeld") ~= true
	local isUsed = inAir and root:GetAttribute("AirJumped") == true -- until they stand on something
	if pressed and inAir and not isUsed and humanoid.Health > 0 then
		isUsed = true
		local jump = math.sqrt(2 * Workspace.Gravity * humanoid.JumpHeight) * Config.Moves.DoubleJump.Strength
		root.AssemblyLinearVelocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1) + Vector3.new(0, jump, 0)
		root:SetAttribute("AirJumpAt", time())
		root:SetAttribute("GlideEnds", 0)
	end
	root:SetAttribute("JumpHeld", held)
	root:SetAttribute("AirJumped", isUsed)
end

local function simulateDash(player: Player, humanoid: Humanoid, root: BasePart)
	local now, dash = time(), Config.Moves.Dash
	local ready, ends = getNumber(root, "DashReady"), getNumber(root, "DashEnds")
	local held = isHeld(player:FindFirstChild("GameplayContext"), "DashAction")
	if held and root:GetAttribute("DashHeld") ~= true and now >= ready and humanoid.Health > 0 then
		ready, ends = now + dash.Cooldown, now + dash.Time
	end
	if now < ends then
		local direction = humanoid.MoveDirection
		if direction.Magnitude < 0.1 then
			direction = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		end
		if direction.Magnitude > 0.01 then
			local fast = direction.Unit * dash.Speed
			root.AssemblyLinearVelocity = Vector3.new(fast.X, math.max(root.AssemblyLinearVelocity.Y, 0), fast.Z)
		end
	end
	root:SetAttribute("DashHeld", held)
	root:SetAttribute("DashReady", ready)
	root:SetAttribute("DashEnds", ends)
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart)
	local inAir = humanoid.FloorMaterial == Enum.Material.Air
	root:SetAttribute("InAir", inAir)
	simulateDoubleJump(player, humanoid, root, inAir)
	simulateDash(player, humanoid, root)
end

return group
