--!strict
-- Sprinting, only in town: hold the key, or tap the button (Client/SprintButton) to keep it on.
-- The numbers are in Shared/Config.
--
-- Attributes on the HumanoidRootPart: SprintOn (the button is on) and Sprinting (running fast right
-- now), for the button and Client/SprintPose. SprintBase and SprintSpeed remember the walking speed.

local Config = require(script.Parent.Parent.Config)

local group = {}

-- LeftControl is for players who lock their camera with Shift.
group.Actions = {
	{ Name = "SprintAction", Keys = { Enum.KeyCode.LeftShift, Enum.KeyCode.LeftControl } },
	{ Name = "SprintToggleAction", Keys = { Enum.KeyCode.ButtonL3 } },
}

local function getNumber(item: Instance, name: string): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function isPressed(context: Instance, name: string): boolean
	local action = context:FindFirstChild(name)
	return action ~= nil and (action :: InputAction):GetState() == true
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart)
	local context = player:FindFirstChild("GameplayContext")
	if not context then
		return
	end
	local inTown = (root.Position * Vector3.new(1, 0, 1)).Magnitude >= Config.Sprint.TownDistance and not player:GetAttribute("Racing")
	local tapped = isPressed(context, "SprintToggleAction")
	local isOn = root:GetAttribute("SprintOn") == true
	if tapped and root:GetAttribute("SprintTapped") ~= true then
		isOn = not isOn
	end
	isOn = isOn and inTown
	local isFast = inTown and (isOn or isPressed(context, "SprintAction"))

	-- CarryService sets the walking speed, with boosts and food. If it isn't the speed that was set
	-- here in the last step, CarryService has just changed it.
	local speed, set = humanoid.WalkSpeed, getNumber(root, "SprintSpeed")
	local base = if set > 0 and math.abs(speed - set) < 0.01 then getNumber(root, "SprintBase") else speed
	local wanted = if isFast then base * Config.Sprint.Speed else base
	if math.abs(speed - wanted) >= 0.01 then
		humanoid.WalkSpeed = wanted
	end

	root:SetAttribute("SprintTapped", tapped)
	root:SetAttribute("SprintOn", isOn)
	root:SetAttribute("SprintBase", base)
	root:SetAttribute("SprintSpeed", if isFast then wanted else 0)
	root:SetAttribute("Sprinting", isFast and humanoid.MoveDirection.Magnitude > 0.1)
end

return group
