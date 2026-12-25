--!strict
-- Kicking a shuriken away at the right moment. Simulation/Shurikens (by Crisp1237) throws them and keeps what there
-- is to know in attributes on the HumanoidRootPart.

local Numbers = require(script.Parent.Numbers)
local Shurikens = require(script.Parent.Parent.Shurikens)

local Parry = {}

local function getNumber(item: Instance, name: string): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- Seconds until the shuriken that is on its way reaches the player, or nil if none comes close.
function Parry.getTime(player: Player, root: BasePart, now: number): number?
	local start, count, way = getNumber(root, "ShurikenStart"), getNumber(root, "ShurikenCount"), getNumber(root, "ShurikenWay")
	local from = root:GetAttribute("ShurikenFrom")
	if start == 0 or count < 1 or way == 0 or typeof(from) ~= "Vector3" or getNumber(root, "ShurikenHit") == count then
		return nil
	end
	local offset = root.Position - from
	local far = offset.X * way
	local left = Shurikens.getTime(start, count, Shurikens.getPeriod(player)) + Shurikens.WARNING + far / Shurikens.SPEED - now
	if far < 0 or far > Shurikens.REACH or left < 0 then
		return nil
	end
	local numbers = Numbers.Parry
	local aside = offset.Z + root.AssemblyLinearVelocity.Z * left
	return if math.abs(aside) < numbers.Wide and math.abs(offset.Y) < numbers.High then left else nil
end

-- The shuriken is gone. CarryService knows from the 0 that it was no hit.
function Parry.block(root: BasePart)
	root:SetAttribute("ShurikenHit", getNumber(root, "ShurikenCount"))
	root:SetAttribute("ShurikenWay", 0)
end

return Parry
