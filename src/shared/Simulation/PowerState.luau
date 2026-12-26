--!strict
-- What the hero abilities of Simulation/Powers are doing now. Every other group may ask this, because it needs none
-- of them.
--
-- It is all in attributes on the Humanoid, because the HumanoidRootPart has no room left. Everything is in time():
--   Pw and the name of an ability: when it was used last, and when it ends
--   PwGuard: until then, nothing that flies or grabs can hurt the player. It bounces off
--   PwHit: when something bounced off last. PwBlast: when the player last blew things away
--   PwDo: which ability moves the player now, from PowerState.Does, or 0. Nothing else may move them then
--   PwAt, PwA, PwB and PwC: when that began, and what it needs to know
--   PwSafe: the last place where they stood safely
--   PwSoft: they land softly, however high they fell. The number is from when landing ends it

local Config = require(script.Parent.Parent.Config)

local PowerState = {}

-- Scene: they are held still while a short cutscene shows, before one of the strongest abilities begins.
PowerState.Does = { None = 0, Wire = 1, Stomp = 2, Crows = 3, Fly = 4, Scene = 5 }

function PowerState.getNumber(item: Instance, name: string): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else 0
end
local getNumber = PowerState.getNumber

-- When an ability was used last, and when it ends. 0 if never.
function PowerState.get(humanoid: Humanoid, id: string): (number, number)
	local used = humanoid:GetAttribute(`Pw{id}`)
	if typeof(used) == "Vector2" then
		return used.X, used.Y
	end
	return 0, 0
end

-- How long the cutscene is that they are in, from its start, or 0.
function PowerState.getScene(humanoid: Humanoid): number
	local how = humanoid:GetAttribute("PwC")
	return if getNumber(humanoid, "PwDo") == PowerState.Does.Scene and typeof(how) == "Vector3" then how.X else 0
end

function PowerState.isOn(humanoid: Humanoid, id: string): boolean
	local _, ends = PowerState.get(humanoid, id)
	return time() < ends
end

-- When an ability can be used again, for every kind of ability.
function PowerState.getReady(character: Instance?, id: string): number
	local ability = (Config.Abilities :: any)[id]
	if not character or not ability then
		return 0
	end
	if ability.Power then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local used = if humanoid then PowerState.get(humanoid, id) else 0
		return if used > 0 then used + ability.Cooldown else 0
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root then getNumber(root, `{id}Ready`) else 0
end

function PowerState.isGuarded(humanoid: Humanoid): boolean
	return time() < getNumber(humanoid, "PwGuard")
end

-- Something bounced off a guarded player.
function PowerState.bounce(humanoid: Humanoid)
	humanoid:SetAttribute("PwHit", time())
end

function PowerState.getDo(humanoid: Humanoid): number
	return getNumber(humanoid, "PwDo")
end

-- Whether an ability moves the player, so nothing else may.
function PowerState.isHeld(humanoid: Humanoid): boolean
	return getNumber(humanoid, "PwDo") ~= 0
end

function PowerState.isSoft(humanoid: Humanoid): boolean
	return getNumber(humanoid, "PwSoft") > 0
end

-- Ends every ability that is on, such as after a fall. They still have to wait before the next one.
function PowerState.stop(humanoid: Humanoid)
	local now = time()
	for id, ability in Config.Abilities :: any do
		if ability.Power then
			local used, ends = PowerState.get(humanoid, id)
			if now < ends then
				humanoid:SetAttribute(`Pw{id}`, Vector2.new(used, now))
			end
		end
	end
	for _, name in { "PwDo", "PwGuard", "PwSoft" } do
		if getNumber(humanoid, name) ~= 0 then
			humanoid:SetAttribute(name, 0)
		end
	end
end

return PowerState
