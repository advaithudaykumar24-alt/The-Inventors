--!strict
-- What every player can do: dash, and jump once more in the air. The numbers are in Config.Moves.
--
-- Attributes on the HumanoidRootPart, for the dash button, effects and sounds: DashReady says when the
-- next dash is possible, so it goes up when one starts, and AirJumpAt when the last jump in the air was.
-- Both are in time(). InAir is true while the player doesn't stand on anything.
--
-- MovesHeld is what this script remembers from the last step, in one number, because space is tight: see
-- the top of PlayerMovement.

local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)
local Parkour = require(script.Parent.Parkour)

local group = {}

local JUMP_HELD, JUMP_USED, DASH_HELD = 1, 2, 4 -- in MovesHeld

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

local function simulateDoubleJump(player: Player, humanoid: Humanoid, root: BasePart, inAir: boolean, before: number): number
	-- Roblox's own jump: Space, A on a controller, or the jump button on a phone.
	local contexts = player:FindFirstChild("InputContexts")
	local held = isHeld(contexts and contexts:FindFirstChild("CharacterContext"), "JumpAction")
	local pressed = held and not bit32.btest(before, JUMP_HELD)
	-- Until they stand on something, or touch a wall, bar or line.
	local isUsed = inAir and bit32.btest(before, JUMP_USED) and not Parkour.isFresh(humanoid)
	local jump = math.sqrt(2 * Workspace.Gravity * humanoid.JumpHeight) * Config.Moves.DoubleJump.Strength
	local speed = root.AssemblyLinearVelocity
	-- Whoever still goes up faster than that, such as from a drum, would only lose height. They keep it for later.
	if pressed and inAir and not isUsed and humanoid.Health > 0 and speed.Y < jump and not Parkour.tookJump(humanoid) then
		isUsed = true
		root.AssemblyLinearVelocity = speed * Vector3.new(1, 0, 1) + Vector3.new(0, jump, 0)
		root:SetAttribute("AirJumpAt", time())
		root:SetAttribute("GlideEnds", 0)
	end
	return (if held then JUMP_HELD else 0) + (if isUsed then JUMP_USED else 0)
end

local function simulateDash(player: Player, humanoid: Humanoid, root: BasePart, before: number): number
	local now, dash = time(), Config.Moves.Dash
	local ready = getNumber(root, "DashReady")
	local held = isHeld(player:FindFirstChild("GameplayContext"), "DashAction")
	local isBusy = Parkour.isBusy(humanoid)
	if held and not bit32.btest(before, DASH_HELD) and now >= ready and humanoid.Health > 0 and not isBusy then
		ready = now + dash.Cooldown
	end
	if now < ready - dash.Cooldown + dash.Time and not isBusy then
		local direction = humanoid.MoveDirection
		if direction.Magnitude < 0.1 then
			direction = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		end
		if direction.Magnitude > 0.01 then
			local fast = direction.Unit * dash.Speed
			root.AssemblyLinearVelocity = Vector3.new(fast.X, math.max(root.AssemblyLinearVelocity.Y, 0), fast.Z)
		end
	end
	root:SetAttribute("DashReady", ready)
	return if held then DASH_HELD else 0
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart)
	local inAir = humanoid.FloorMaterial == Enum.Material.Air
	local before = getNumber(root, "MovesHeld")
	local jump = simulateDoubleJump(player, humanoid, root, inAir, before)
	local dash = simulateDash(player, humanoid, root, before)
	root:SetAttribute("InAir", inAir)
	root:SetAttribute("MovesHeld", jump + dash)
end

return group
