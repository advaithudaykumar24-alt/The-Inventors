--!strict
-- The events that change how players move. The abilities of heroes are in HeroPowers. What everyone can
-- do, dashing and jumping twice, is in BasicMoves.
--
-- The attribute Slip on the HumanoidRootPart is the player's speed as it would be on ice. See the top of
-- HeroPowers before adding another one: space is tight.

local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)

local group = {}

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

local function simulateEvent(player: Player, humanoid: Humanoid, root: BasePart, floor: BasePart?, inAir: boolean, deltaTime: number)
	local name = Workspace:GetAttribute("ActiveEvent")
	local event = nil
	for _, one in Config.Events.List do
		if one.Name == name and not player:GetAttribute("Racing") then -- a race is the same for everyone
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
	-- Roblox takes the edge of a thin platform for a ladder, so players who missed a jump hung
	-- there, stuck. Nothing in the game can be climbed.
	if humanoid:GetStateEnabled(Enum.HumanoidStateType.Climbing) then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	end
	local inAir = humanoid.FloorMaterial == Enum.Material.Air
	simulateEvent(player, humanoid, root, if inAir then nil else getFloor(root), inAir, deltaTime)
end

return group
