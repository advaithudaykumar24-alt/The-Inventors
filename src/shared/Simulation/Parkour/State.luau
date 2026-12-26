--!strict
-- What the parkour remembers about a player from one step to the next, in attributes on their Humanoid. The
-- HumanoidRootPart has no room left (see the top of PlayerMovement), and the Humanoid is simulated just the same.
--
-- Scripts that only show things read these through Parkour.look.

export type State = {
	Move: number, -- what they do now, from Parkour.Moves, or 0
	At: number, -- when that began, in time()
	A: Vector3, -- what the move needs to know: see each one
	B: Vector3,
	C: Vector3,
	D: Vector3,
	Keys: number, -- the ones that were held in the last step, and what has been used in this jump
	Air: Vector3, -- when they left the ground (0 on it), the highest point since then, and when they pressed roll
	Wall: Vector3, -- the direction of the last wall they used (X and Z), and when
	Trick: Vector3, -- which one (less than 0 is mirrored), when it began, and how many in this jump
	Flow: Vector3, -- from 0 to 100, when a move last added to it, and when a burst ends
	Combo: Vector3, -- how many moves, when the last one was, and the points that aren't safe yet
	Last: number, -- the last move or trick that gave points, for the names on the screen
	Score: number, -- points that are safe
	Quick: Vector3, -- the last quick time event: when it was answered, how (see Parkour.Results), and how many chains of seals they did
}

local ZERO = Vector3.zero
local EMPTY: State = {
	Move = 0, At = 0, A = ZERO, B = ZERO, C = ZERO, D = ZERO, Keys = 0, Air = ZERO, Wall = ZERO, Trick = ZERO, Flow = ZERO,
	Combo = ZERO, Last = 0, Score = 0, Quick = ZERO,
}

local State = {}

function State.read(humanoid: Humanoid): State
	local state: any = {}
	for name, default in EMPTY :: any do
		local value = humanoid:GetAttribute("Pk" .. name)
		state[name] = if typeof(value) == typeof(default) then value else default
	end
	return state
end

function State.write(humanoid: Humanoid, state: State)
	for name, value in state :: any do
		if humanoid:GetAttribute("Pk" .. name) ~= value then
			humanoid:SetAttribute("Pk" .. name, value)
		end
	end
end

-- Forgets everything. Returns whether there was anything.
function State.clear(humanoid: Humanoid): boolean
	if humanoid:GetAttribute("PkKeys") == nil then
		return false
	end
	for name in EMPTY :: any do
		humanoid:SetAttribute("Pk" .. name, nil)
	end
	return true
end

return State
