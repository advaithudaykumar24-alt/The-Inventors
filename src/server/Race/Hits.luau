--!strict
-- What the abilities of racers do to each other. HeroPowers does what an ability does to the racer who uses
-- it, and carries out the slows, stuns and pushes that are written on the HumanoidRootPart here. Only the
-- server decides who is hit. The numbers are in Shared/Race/RaceConfig.
--
-- Every attack shows itself first (Warning), nobody can be hit twice in a row, and whoever is hit again and
-- again is hit shorter every time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RaceConfig = require(ReplicatedStorage.Shared.Race.RaceConfig)
local RaceMath = require(ReplicatedStorage.Shared.Race.RaceMath)
local HeroPowers = require(ReplicatedStorage.Shared.Simulation.HeroPowers)

type Ability = RaceMath.Scaled

export type Racer = {
	Index: number,
	Name: string,
	Owner: Instance, -- the player, or the model of a computer racer
	Player: Player?,
	Entry: Configuration, -- what everyone's screen reads
	Target: RaceMath.Target,
	Along: number,
	IsOut: boolean, -- finished, left, or falling
	getBody: () -> (Humanoid?, BasePart?),
}

export type Hits = {
	cast: (attacker: Racer, id: string, ability: Ability) -> (),
	step: () -> (),
}

type Trap = { At: Vector3, Ability: Ability, Id: string, From: Racer, Opens: number, Ends: number, Left: number, Seen: { [Racer]: boolean } }

local TRAP_OPENS = 0.5 -- seconds until a trap works, so its owner's friends see it
local TRAP_HEIGHT = 7 -- studs above and below a trap that count

local flat = Vector3.new(1, 0, 1)
local RULES = RaceConfig.Hits

-- send tells every racer's screen. isOver says when attacks stop, and length is where the finish is.
return function(racers: { Racer }, startedAt: number, length: number, isOver: () -> boolean, send: (...any) -> ()): Hits
	local traps: { Trap } = {}

	local function isSafe(target: Racer): boolean
		return isOver() or target.IsOut or time() < startedAt + RULES.SafeStart or target.Along > length - RULES.SafeFinish
	end

	-- Makes an attacker faster for a moment, and longer for every rival they hit.
	local function reward(attacker: Racer)
		local _, root = attacker.getBody()
		if not root or attacker.IsOut then
			return
		end
		local now = time()
		local before = root:GetAttribute("Gain")
		local from = if typeof(before) == "Vector2" then math.max(before.X, now) else now
		root:SetAttribute("Gain", Vector2.new(math.min(from + RULES.Reward.Time, now + RULES.Reward.Longest), RULES.Reward.Speed))
	end

	-- One attack reaches one rival. strength is 1, or less for what a shield sends back.
	local function hit(attacker: Racer, target: Racer, id: string, ability: Ability, strength: number, isSentBack: boolean, from: Vector3)
		local _, root = target.getBody()
		if not root or isSafe(target) then
			return
		end
		local now = time()
		if now < target.Target.ShieldUntil then
			send("Miss", target.Index, "Shield")
			return
		end
		-- With Immune, only what is left counts: a mask still blinds.
		local isImmune = HeroPowers.findActive(target.Owner, root, "Immune") ~= nil
		local left = ability.Blind or ability.Fakes or ability.Silence
		if isImmune and not left then
			send("Miss", target.Index, "Immune")
			return
		end
		if not isImmune then
			local slot = HeroPowers.findActive(target.Owner, root, "Blocks") or HeroPowers.findActive(target.Owner, root, "Undo")
			if slot then
				local shield = HeroPowers.getAbility(target.Owner, slot)
				root:SetAttribute("Spent", now)
				send("Miss", target.Index, "Block")
				local back = if shield then (if shield.Undo then 1 else shield.Reflect or 0) else 0
				if back > 0 and not isSentBack then
					send("Cast", target.Index, id, { attacker.Index }, 0, root.Position)
					hit(target, attacker, id, ability, back, true, root.Position)
				end
				return
			end
		end
		local share = RaceMath.takeHit(target.Target, attacker, now, RaceMath.getHitTime(ability) * strength) * strength
		if share <= 0 then
			send("Miss", target.Index, "Shield")
			return
		end

		if not isImmune then
			if ability.Slow then
				root:SetAttribute("Slow", Vector2.new(now + (ability.Duration or 0) * share, ability.Slow))
			end
			if ability.Stun then
				HeroPowers.hold(root, now + ability.Stun * share)
			end
			if ability.Push then
				local away = (root.Position - from) * flat
				local direction = if away.Magnitude > 0.5 then away.Unit else Vector3.zAxis
				local speed = direction * ability.Push * share
				root:SetAttribute("Push", Vector3.new(speed.X, now + RULES.PushTime, speed.Z))
			end
		end
		if ability.Silence then
			HeroPowers.hold(root, nil, now + ability.Silence * share)
		end
		send("Hit", target.Index, attacker.Index, id, share)
		reward(attacker)
	end

	-- The closest rivals ahead, or the closest ones behind if nobody is ahead.
	local function findAhead(attacker: Racer, ability: Ability): { Racer }
		local ahead, behind = {}, {}
		for _, other in racers do
			local _, root = other.getBody()
			local gap = other.Along - attacker.Along
			if other ~= attacker and root and not isSafe(other) and math.abs(gap) <= (ability.Range or 0) and not HeroPowers.findActive(other.Owner, root, "Hidden") then
				table.insert(if gap >= 0 then ahead else behind, other)
			end
		end
		local list = if #ahead > 0 then ahead else behind
		table.sort(list, function(a: Racer, b: Racer)
			return math.abs(a.Along - attacker.Along) < math.abs(b.Along - attacker.Along)
		end)
		for index = #list, (ability.Most or 1) + 1, -1 do
			table.remove(list, index)
		end
		return list
	end

	local function getIndexes(list: { Racer }): { number }
		local indexes = {}
		for _, racer in list do
			table.insert(indexes, racer.Index)
		end
		return indexes
	end

	local function cast(attacker: Racer, id: string, ability: Ability)
		local _, root = attacker.getBody()
		if not root or ability.Target == "Self" then
			return
		end
		local from, warning = root.Position, ability.Warning or 0
		if ability.Target == "Trap" then
			local ground = root:GetAttribute("GroundY")
			local at = Vector3.new(from.X, (if type(ground) == "number" then ground else from.Y) - 3, from.Z)
			local now = time()
			table.insert(traps, { At = at, Ability = ability, Id = id, From = attacker, Opens = now + TRAP_OPENS, Ends = now + (ability.Lasts or 5), Left = ability.Most or 1, Seen = {} })
			send("Trap", attacker.Index, id, at, ability.Radius or 10, ability.Lasts or 5)
		elseif ability.Target == "Ahead" then
			local targets = findAhead(attacker, ability)
			send("Cast", attacker.Index, id, getIndexes(targets), warning, from)
			task.delay(warning, function()
				for _, target in targets do
					local _, body = target.getBody()
					if body and not HeroPowers.findActive(target.Owner, body, "Hidden") then
						hit(attacker, target, id, ability, 1, false, from)
					end
				end
			end)
		else
			send("Cast", attacker.Index, id, {}, warning, from)
			task.delay(warning, function()
				local _, middle = attacker.getBody()
				local place = if middle then middle.Position else from
				local list = {}
				for _, other in racers do
					local _, body = other.getBody()
					if other ~= attacker and body and ((body.Position - place) * flat).Magnitude <= (ability.Radius or 0) then
						table.insert(list, other)
					end
				end
				for index = 1, math.min(#list, ability.Most or #list) do
					hit(attacker, list[index], id, ability, 1, false, place)
				end
			end)
		end
	end

	local function step()
		local now = time()
		for index = #traps, 1, -1 do
			local trap = traps[index]
			if now > trap.Ends or trap.Left <= 0 then
				table.remove(traps, index)
				continue
			end
			if now < trap.Opens then
				continue
			end
			for _, racer in racers do
				local humanoid, root = racer.getBody()
				if racer == trap.From or trap.Seen[racer] or not humanoid or not root or racer.IsOut then
					continue
				end
				local offset = root.Position - trap.At
				if humanoid.FloorMaterial == Enum.Material.Air or (offset * flat).Magnitude > (trap.Ability.Radius or 0) or math.abs(offset.Y) > TRAP_HEIGHT then
					continue
				end
				if HeroPowers.findActive(racer.Owner, root, "TrapProof") then
					continue
				end
				trap.Seen[racer] = true
				trap.Left -= 1
				hit(trap.From, racer, trap.Id, trap.Ability, 1, false, trap.At)
			end
		end
	end

	return { cast = cast, step = step }
end
