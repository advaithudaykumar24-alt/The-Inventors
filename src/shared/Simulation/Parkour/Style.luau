--!strict
-- Points and flow. Every move gives some. Moves that follow each other quickly are a combo, which is worth more
-- and more, and its points are only safe once it has ended without a mistake.

local Numbers = require(script.Parent.Numbers)
local State = require(script.Parent.State)

type State = State.State
export type Reward = { Name: string, Points: number, Flow: number }

local Style = {}

-- By the number in the attribute PkLast. The first ones are the moves of Parkour.Moves, and tricks start at 21.
Style.Rewards = {
	[1] = { Name = "Vault", Points = 40, Flow = 11 },
	[2] = { Name = "Climb Up", Points = 25, Flow = 7 },
	[3] = { Name = "Wall Climb", Points = 30, Flow = 8 },
	[5] = { Name = "Wall Run", Points = 60, Flow = 14 },
	[6] = { Name = "Wall Jump", Points = 60, Flow = 12 },
	[7] = { Name = "Slide", Points = 40, Flow = 8 },
	[8] = { Name = "Roll", Points = 50, Flow = 12 },
	[9] = { Name = "Bar Swing", Points = 70, Flow = 15 },
	[10] = { Name = "Zipline", Points = 50, Flow = 12 },
	[11] = { Name = "Seal Kick", Points = 60, Flow = 12 },
	[12] = { Name = "Perfect Kick", Points = 120, Flow = 20 },
	[13] = { Name = "Perfect Roll", Points = 90, Flow = 22 },
	[14] = { Name = "Bounce", Points = 40, Flow = 10 },
	[15] = { Name = "Slide Jump", Points = 45, Flow = 9 },
	[16] = { Name = "Seal Chain", Points = 150, Flow = 30 },
	[17] = { Name = "Perfect Chain", Points = 300, Flow = 100 },
	[18] = { Name = "Parry", Points = 110, Flow = 24 },
	[19] = { Name = "Perfect Parry", Points = 200, Flow = 45 },
	[21] = { Name = "Front Flip", Points = 100, Flow = 16 },
	[22] = { Name = "Backflip", Points = 120, Flow = 16 },
	[23] = { Name = "Side Flip", Points = 110, Flow = 16 },
	[24] = { Name = "Vortex", Points = 100, Flow = 16 },
	-- The second one in the same jump
	[25] = { Name = "Dragon Tuck", Points = 190, Flow = 22 },
	[26] = { Name = "Moon Gainer", Points = 220, Flow = 22 },
	[27] = { Name = "Storm Cork", Points = 210, Flow = 22 },
	[28] = { Name = "Shuriken Spin", Points = 190, Flow = 22 },
	[29] = { Name = "Great Leap", Points = 200, Flow = 35 },
	[30] = { Name = "Perfect Leap", Points = 350, Flow = 100 },
} :: { [number]: Reward }

function Style.getMultiplier(moves: number): number
	return 1 + math.max(moves - 1, 0) * Numbers.Combo.Each
end

function Style.add(state: State, now: number, id: number)
	local reward, numbers = Style.Rewards[id], Numbers.Combo
	local moves = math.min(state.Combo.X + 1, numbers.Most)
	local worth = reward.Points * (if state.Last == id then numbers.Repeat else 1)
	local points = state.Combo.Z + math.round(worth * Style.getMultiplier(moves))
	state.Combo = Vector3.new(moves, now, points)
	state.Last = id
	if now >= state.Flow.Z then
		state.Flow = Vector3.new(math.min(state.Flow.X + reward.Flow, 100), now, state.Flow.Z)
	end
end

-- A mistake: the points that weren't safe yet are gone, and half of the flow.
function Style.fail(state: State)
	state.Combo, state.Last = Vector3.zero, 0
	state.Flow = Vector3.new(state.Flow.X / 2, 0, 0)
end

-- fast is how fast the player moves over the ground.
function Style.step(state: State, now: number, deltaTime: number, fast: number, bursts: boolean)
	if state.Combo.X > 0 and now - state.Combo.Y > Numbers.Combo.Time then
		state.Score += state.Combo.Z
		state.Combo, state.Last = Vector3.zero, 0
	end

	local numbers = Numbers.Flow
	local value, gained, ends = state.Flow.X, state.Flow.Y, state.Flow.Z
	if bursts and value >= 100 and now >= ends then
		ends = now + numbers.Burst
	end
	if now < ends then
		value = 100 * (ends - now) / numbers.Burst
	elseif fast < 4 then
		if now - gained > numbers.KeepsFor then
			value -= numbers.LosesStanding * deltaTime
		end
	elseif value < numbers.ByRunning then
		if fast > numbers.RunFrom then
			value = math.min(value + numbers.RunGain * deltaTime, numbers.ByRunning)
		end
	elseif now - gained > numbers.KeepsFor then
		value = math.max(value - numbers.Loses * deltaTime, numbers.ByRunning)
	end
	state.Flow = Vector3.new(math.clamp(value, 0, 100), gained, ends)
end

-- How much faster than walking.
function Style.getSpeed(flow: Vector3, now: number): number
	if now < flow.Z then
		return 1 + Numbers.Flow.Speed + Numbers.Flow.BurstSpeed
	end
	return 1 + Numbers.Flow.Speed * flow.X / 100
end

return Style
