--!strict
-- The formulas of the race mode. The server decides with them, and the menus show the same numbers.

local Fighters = require(script.Parent.Parent.Fighters)
local RaceConfig = require(script.Parent.RaceConfig)

type Ability = RaceConfig.Ability
export type Relic = { Power: number, Upgrades: number? } -- Power as in Economy.getRelic
export type Scaled = Ability & { Cooldown: number }

local RaceMath = {}

local Relics, Limits, Hits = RaceConfig.Relics, RaceConfig.Limits, RaceConfig.Hits

local rarities: { [string]: { Name: string, Cooldown: number, Power: number } } = {}
for _, rarity in RaceConfig.Rarities do
	rarities[rarity.Name] = rarity
end

-- Which curve makes each number of an ability grow.
local CURVES: { [string]: string } = {
	Duration = "Duration", Stun = "Duration", Silence = "Duration", Lasts = "Duration",
	Speed = "Percent", Slow = "Percent",
	Range = "Range", Radius = "Radius", Push = "Force", Warp = "Warp",
}

-- Relics ---------------------------------------------------------------------------------------------

-- How many times stronger this many upgrades make a relic.
function RaceMath.getGrowth(upgrades: number): number
	return (1 + Relics.PerUpgrade) ^ upgrades
end

-- All Power of a hero's relics together. It has no limit.
function RaceMath.getRelicPower(relics: { Relic }): number
	local total = 0
	for _, relic in relics do
		total += relic.Power * RaceMath.getGrowth(relic.Upgrades or 0)
	end
	return total
end

-- How much of what relics can ever give a hero has: 0 without relics, 0.37 with three new Divine ★★★ ones,
-- 0.68 with those at +20, 0.83 at +50, and always a little closer to 1, but never there.
function RaceMath.getShare(power: number): number
	local size = math.log(1 + power) -- because Power multiplies with every upgrade
	return size / (size + Relics.Half)
end

-- The price in Yen of the next upgrade of a relic. worldIncome is the Income of the player's highest world,
-- not of the relic's: relics of world 1 also earn on heroes of world 5, and would be far too cheap there.
function RaceMath.getUpgradePrice(rarity: string, upgrades: number, worldIncome: number): number
	return math.floor((Relics.Prices :: any)[rarity] * worldIncome * Relics.PriceGrowth ^ upgrades + 0.5)
end

-- The number to show off with. It has no limit either.
function RaceMath.getScore(rarity: string, power: number): number
	return math.floor(1000 * rarities[rarity].Power * (1 + power) + 0.5)
end

-- Abilities ------------------------------------------------------------------------------------------

-- What this hero can do, without relics.
function RaceMath.getDesign(id: string): Ability
	local own = RaceConfig.Abilities[id]
	if own then
		return own
	end
	local fighter = Fighters[id]
	local basic: any = table.clone(RaceConfig.Basics[if fighter then fighter.Role else "Defensive"])
	if fighter then
		basic.Hero, basic.Rarity = fighter.Name, fighter.Rarity
	end
	return basic
end

-- The same for this much relic Power. Made once for each, because the simulation asks in every step.
-- Never change what it returns.
local made: { [string]: { [number]: Scaled } } = {}
function RaceMath.getAbility(id: string, power: number): Scaled
	local known = made[id]
	if not known then
		known = {}
		made[id] = known
	elseif known[power] then
		return known[power]
	end
	local design = RaceMath.getDesign(id)
	local share = RaceMath.getShare(power)
	local scaled: any = table.clone(design)
	for name, curve in CURVES do
		if scaled[name] then
			scaled[name] *= 1 + (Relics.Most :: any)[curve] * share
		end
	end
	scaled.Cooldown = rarities[design.Rarity].Cooldown * (1 + Relics.Most.Cooldown * share)
	scaled.Stun = scaled.Stun and math.min(scaled.Stun, Limits.Stun)
	scaled.Slow = scaled.Slow and math.min(scaled.Slow, Limits.Slow)
	scaled.Speed = scaled.Speed and math.min(scaled.Speed, Limits.Speed)
	scaled.Warp = scaled.Warp and math.min(scaled.Warp, Limits.WarpShare * RaceConfig.Track.Length)
	known[power] = scaled
	return scaled
end

-- The cooldown for a racer who is this many studs behind the leader.
function RaceMath.getCooldown(ability: Scaled, gap: number): number
	local help = RaceConfig.CatchUp.Most * math.clamp(gap / RaceConfig.CatchUp.Gap, 0, 1)
	return math.max(
		ability.Cooldown / (1 + help),
		rarities[ability.Rarity].Cooldown * Limits.Cooldown,
		(ability.Duration or 0) + Limits.Rest
	)
end

-- Which of these heroes has to rest in a race, by its place in the list: only two may have the same role.
-- nil if all can race. A place without a hero is false.
function RaceMath.getResting(ids: { string | false }): number?
	local roles: { [string]: number } = {}
	for place, id in ids do
		if id then
			local role = RaceMath.getDesign(id).Role
			roles[role] = (roles[role] or 0) + 1
			if roles[role] > RaceConfig.Loadout.MostOfOneRole then
				return place
			end
		end
	end
	return nil
end

-- Being hit ------------------------------------------------------------------------------------------

-- What the server remembers about each racer. Times are Workspace:GetServerTimeNow().
export type Target = {
	ShieldUntil: number, -- can't be hit before this
	Hits: { number }, -- when the last ones were
	From: { [any]: number }, -- when each rival last hit them
}

function RaceMath.newTarget(): Target
	return { ShieldUntil = 0, Hits = {}, From = {} }
end

-- Whether an attack lands, and how long it is: a share of its normal time. 0 means it does nothing.
-- Call it at the moment of the hit, after blocks and immunity.
function RaceMath.takeHit(target: Target, attacker: any, now: number, longest: number): number
	if now < target.ShieldUntil or now < (target.From[attacker] or -math.huge) + Hits.SameTarget then
		return 0
	end
	for index = #target.Hits, 1, -1 do
		if now - target.Hits[index] > Hits.GritTime then
			table.remove(target.Hits, index)
		end
	end
	local share = math.max(Hits.Grit ^ #target.Hits, Hits.GritLeast)
	table.insert(target.Hits, now)
	target.From[attacker] = now
	target.ShieldUntil = now + longest * share + Hits.ShieldAfterHit
	return share
end

-- How long the longest effect of an ability on a rival is.
function RaceMath.getHitTime(ability: Scaled): number
	local time = math.max(ability.Stun or 0, if ability.Slow or ability.Blind or ability.Fakes then ability.Duration or 0 else 0)
	return math.max(time, if ability.Push then Hits.PushTime else 0)
end

-- Prizes ---------------------------------------------------------------------------------------------

export type Rank = { Name: string, From: number, Color: Color3 }

-- The rank for this many trophies, and the next one.
function RaceMath.getRank(trophies: number): (Rank, Rank?)
	local rank, nextRank = RaceConfig.Ranks[1], nil
	for index, one in RaceConfig.Ranks do
		if trophies >= one.From then
			rank, nextRank = one, RaceConfig.Ranks[index + 1]
		end
	end
	return rank, nextRank
end

-- Which kind of chest a random number from 0 to 1 gives.
function RaceMath.pickChest(roll: number): string
	local odds = RaceConfig.Chests.Odds
	local left = roll * (odds.Wooden + odds.Silver + odds.Golden)
	if left < odds.Golden then
		return "Golden"
	end
	return if left < odds.Golden + odds.Silver then "Silver" else "Wooden"
end

return RaceMath
