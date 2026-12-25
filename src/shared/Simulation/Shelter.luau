--!strict
-- Keeps shurikens away where nobody could see them coming: in the alleys of the Ninja Village, where a house stands
-- between the smoke and the player, and during a quick time event. It comes right after Shurikens (by Crisp1237) in
-- every step, and takes back one that was thrown in this step, before anybody sees it.

local Workspace = game:GetService("Workspace")

local Parkour = require(script.Parent.Parkour)
local Shurikens = require(script.Parent.Shurikens)

local group = {}

local NEW = 0.04 -- seconds

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart)
	local start, count, way = root:GetAttribute("ShurikenStart"), root:GetAttribute("ShurikenCount"), root:GetAttribute("ShurikenWay")
	local from = root:GetAttribute("ShurikenFrom")
	if type(start) ~= "number" or type(count) ~= "number" or count < 1 or way == 0 or typeof(from) ~= "Vector3" then
		return
	end
	if time() - Shurikens.getTime(start, count, Shurikens.getPeriod(player)) > NEW then
		return
	end
	local isBusy = humanoid:GetAttribute("PkMove") == Parkour.Moves.Seals
	if not isBusy then
		local sees = RaycastParams.new()
		sees.FilterType = Enum.RaycastFilterType.Exclude
		sees.FilterDescendantsInstances = { root.Parent :: Instance }
		sees.RespectCanCollide = true
		local over = Vector3.new(root.Position.X, from.Y, from.Z) -- where they will be when it comes
		isBusy = Workspace:Raycast(over, from - over, sees) ~= nil
	end
	if isBusy then
		root:SetAttribute("ShurikenWay", 0)
	end
end

return group
