--!strict
-- How heroes with an R6 rig stand while they wait. Each one has its own pose that moves a little.
-- Templates puts the hero in its pose. Client/HeroIdle keeps it moving in the world, and
-- Client/HeroCards in menus.
--
-- To give another rigged hero an idle, add a function with its id to IDLES. It gets the time in
-- seconds and returns a pose. Angles are in degrees, and lengths in studs. Heroes face -Z.

export type Arm = {
	Forward: number?, -- 0 hangs down, 90 points ahead
	In: number?, -- turns a raised arm towards the other one
	Out: number?, -- away from the body
	Shoulder: number?, -- studs the shoulder is drawn in
}

export type Pose = {
	Turn: number?, -- the whole hero, positive to its own left
	Side: number?, -- the body, over one leg
	Up: number, -- the body
	Lean: number, -- negative leans forward
	Sway: number?, -- tips the body sideways
	Twist: number?, -- turns the body, but not the feet
	Head: Vector3, -- up, to its own left, and tilted
	Right: Arm,
	Left: Arm,
	-- Where the feet stand: to the side, and back (negative is in front). They never slide.
	RightFoot: Vector2,
	LeftFoot: Vector2,
}

export type Places = { [string]: CFrame }
export type Pieces = { [BasePart]: { Limb: string, Offset: CFrame } }

local FLOOR = -3 -- from the middle of the body to the ground
-- Where arms turn: in the middle of the arm, so its top doesn't stick up when it moves outwards.
-- It is a little below the top of the body, so the shoulders look dropped.
local ARM_SIDE = 1.3
local ARM_HEIGHT = 0.28

local function wave(now: number, seconds: number, shift: number?): number
	return math.sin((now / seconds + (shift or 0)) * 2 * math.pi)
end

-- 0 most of the time, and up to 1 and back once in a while. Keep every movement round like this
-- one: a sharp turn, such as math.abs(wave()), looks like a jitter.
local function sometimes(now: number, every: number, length: number): number
	local part = (now % every) / length
	return if part < 1 then math.sin(part * math.pi) ^ 2 else 0
end

-- Relaxed poses with big, slow movement: arms low, weight rolling from leg to leg, and the arms and
-- head a beat behind the body (the shifts in wave). Each hero also has a move of their own.
-- Keep Up below 0, or the legs come off the body.
local IDLES: { [string]: (now: number) -> Pose } = {
	-- Rocks from leg to leg with loose fists. Now and then he bounces twice, eager to go.
	RookieNinja = function(now)
		local breath, late = wave(now, 1.8), wave(now, 1.8, -0.15)
		local shift, lateShift = wave(now, 3.6), wave(now, 3.6, -0.12)
		local eager = sometimes(now, 9, 1.8)
		local hop = eager * wave(now, 1.8) ^ 2
		return {
			Side = shift * 0.16,
			Up = -0.2 + breath * 0.07 - hop * 0.16,
			Lean = -6 + breath * 3 - eager * 5,
			Sway = shift * -5,
			Twist = lateShift * 9,
			Head = Vector3.new(11 - late * 4 + eager * 5, lateShift * -6, shift * 5),
			Right = { Forward = 4 + lateShift * 13 + eager * 16, Out = 10 + late * 5 + eager * 5 },
			Left = { Forward = 4 - lateShift * 13 + eager * 16, Out = 10 + late * 5 + eager * 5 },
			RightFoot = Vector2.new(0.78, 0.25),
			LeftFoot = Vector2.new(-0.78, -0.3),
		}
	end,

	-- Side on, one hand near his waist, with slow, heavy breaths. He looks away and back, unimpressed.
	BeetleGuard = function(now)
		local breath, late = wave(now, 3.2), wave(now, 3.2, -0.15)
		local shift = wave(now, 6.4)
		local glance = sometimes(now, 9, 3.6)
		return {
			Turn = 50,
			Side = -0.05 + shift * 0.08,
			Up = -0.13 + breath * 0.07,
			Lean = 4 + breath * 3.5,
			Sway = 1 - shift * 3,
			Twist = shift * 5 + glance * 8,
			Head = Vector3.new(-9 - late * 4 + glance * 6, -32 + glance * 44, -3 + shift * 3),
			Right = { Forward = 18 + late * 6, In = 30, Out = -5 + late * 3 },
			Left = { Forward = -5 - late * 9, Out = 6 + late * 4 },
			RightFoot = Vector2.new(0.42, -0.4),
			LeftFoot = Vector2.new(-0.42, 0.45),
		}
	end,

	-- Swings her hips with one hand at her side. Now and then she winds up and gives a short jab.
	PaperFox = function(now)
		local breath, late = wave(now, 2.2), wave(now, 2.2, -0.15)
		local shift, lateShift = wave(now, 4.4), wave(now, 4.4, -0.12)
		local windUp, jab = sometimes(now, 8.8, 1.7), sometimes(now - 0.9, 8.8, 1.4)
		return {
			Side = shift * 0.14,
			Up = -0.16 + breath * 0.06 - windUp * 0.06,
			Lean = 3 + breath * 3 - jab * 7,
			Sway = shift * -5,
			Twist = lateShift * 7 - windUp * 14 + jab * 26,
			Head = Vector3.new(7 - late * 3 + jab * 3, lateShift * -6 + windUp * 10 - jab * 20, shift * 6),
			Right = { Forward = 14 + late * 7 - windUp * 22 + jab * 42, In = 6 + jab * 8, Out = 5 + late * 4 },
			Left = { Forward = 13 + late * 5, In = 30, Out = -3 + late * 4 },
			RightFoot = Vector2.new(0.68, 0.15),
			LeftFoot = Vector2.new(-0.7, -0.2),
		}
	end,

	-- Feet together and hands held low, swaying from side to side. Sometimes she shyly looks away.
	BambooBlade = function(now)
		local breath, late = wave(now, 2.8), wave(now, 2.8, -0.15)
		local sway, lateSway = wave(now, 5.6), wave(now, 5.6, -0.12)
		local shy = sometimes(now, 11, 3)
		return {
			Side = sway * 0.12,
			Up = -0.12 + breath * 0.06 - shy * 0.05,
			Lean = -3 + breath * 3 - shy * 4,
			Sway = sway * -4,
			Twist = lateSway * 11,
			Head = Vector3.new(-8 + late * 4 - shy * 12, lateSway * -5 + shy * 26, 5 + sway * 6),
			Right = { Forward = 28 + late * 5 + shy * 7, In = 42, Out = -24, Shoulder = 0.1 },
			Left = { Forward = 26 + late * 5 + shy * 7, In = 42, Out = -24, Shoulder = 0.1 },
			RightFoot = Vector2.new(0.46, 0),
			LeftFoot = Vector2.new(-0.46, 0),
		}
	end,

	-- Sways like a ghost with one hand out, and slowly reaches for whoever is watching. The head
	-- stays on them, and only tips to the side.
	MossScout = function(now)
		local breath, late = wave(now, 3.6), wave(now, 3.6, -0.15)
		local drift, lateDrift = wave(now, 7.2), wave(now, 7.2, -0.12)
		local reach = sometimes(now, 10, 3.4)
		return {
			Turn = 26,
			Side = drift * 0.13,
			Up = -0.16 + breath * 0.07,
			Lean = 2 + breath * 3 - reach * 7,
			Sway = drift * -5,
			Twist = lateDrift * 6 + reach * 10,
			Head = Vector3.new(-10 - late * 3 + reach * 3, -26 - lateDrift * 6 - reach * 10, drift * 7 + reach * 9),
			Right = { Forward = 36 + late * 7 + reach * 18, In = -24 + lateDrift * 7 - reach * 8 },
			Left = { Forward = -4 + late * 9 - reach * 10, Out = 7 + late * 4 },
			RightFoot = Vector2.new(0.66, -0.28),
			LeftFoot = Vector2.new(-0.64, 0.32),
		}
	end,
}

local HeroIdles = {}

-- The parts of an R6 rig that move.
HeroIdles.Limbs = { "Torso", "Head", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }

local function turn(up: number, left: number, tilt: number): CFrame
	return CFrame.fromOrientation(math.rad(up), math.rad(left), math.rad(tilt))
end

-- side is 1 for the right arm and -1 for the left one.
local function placeArm(torso: CFrame, arm: Arm, side: number): CFrame
	local shoulder = CFrame.new(side * (ARM_SIDE - (arm.Shoulder or 0)), ARM_HEIGHT, 0)
	local swing = turn(arm.Forward or 0, side * (arm.In or 0), side * (arm.Out or 0))
	return torso * shoulder * swing * CFrame.new(side * (1.5 - ARM_SIDE), -0.5, 0)
end

-- From the hip to a foot that stays where it is, with the sole on the ground.
local function placeLeg(base: CFrame, torso: CFrame, foot: Vector2, side: number): CFrame
	local ground = base * Vector3.new(foot.X, FLOOR, foot.Y)
	local up = (torso * Vector3.new(side * 0.5, -1, 0) - ground).Unit
	local right = up:Cross(base.ZVector).Unit
	local leg = CFrame.fromMatrix(ground + up, right, up)
	local lowest = math.abs(leg.XVector.Y) / 2 + math.abs(leg.ZVector.Y) / 2 + up.Y
	return leg + Vector3.new(0, FLOOR + lowest - leg.Y, 0)
end

function HeroIdles.has(id: string): boolean
	return IDLES[id] ~= nil
end

-- Where each limb of the rig is at this time, seen from its HumanoidRootPart.
function HeroIdles.getPlaces(id: string, now: number): Places
	local pose = IDLES[id](now)
	local base = turn(0, pose.Turn or 0, 0)
	local torso = base * CFrame.new(pose.Side or 0, pose.Up, 0) * turn(pose.Lean, pose.Twist or 0, pose.Sway or 0)
	return {
		Torso = torso,
		Head = torso * CFrame.new(0, 1, 0) * turn(pose.Head.X, pose.Head.Y, pose.Head.Z) * CFrame.new(0, 0.5, 0),
		["Right Arm"] = placeArm(torso, pose.Right, 1),
		["Left Arm"] = placeArm(torso, pose.Left, -1),
		["Right Leg"] = placeLeg(base, torso, pose.RightFoot, 1),
		["Left Leg"] = placeLeg(base, torso, pose.LeftFoot, -1),
	}
end

-- What Templates wrote on a part about the limb it belongs to.
function HeroIdles.addPiece(pieces: Pieces, part: BasePart)
	pieces[part] = {
		Limb = part:GetAttribute("Limb") :: string,
		Offset = part:GetAttribute("Offset") :: CFrame,
	}
end

-- Adds every part of this hero to parts, and where it belongs at this time to places.
function HeroIdles.addPlaces(model: Model, body: BasePart, pieces: Pieces, now: number, parts: { BasePart }, places: { CFrame })
	local limbs = HeroIdles.getPlaces(model:GetAttribute("Idle") :: string, now)
	local origin = model:GetAttribute("IdleOrigin") :: CFrame
	local size = model:GetAttribute("IdleScale") :: number
	local scale = model:GetScale()
	for part, piece in pieces do
		local limb = limbs[piece.Limb]
		local place = origin * (limb.Rotation + limb.Position * size) * piece.Offset
		table.insert(parts, part)
		table.insert(places, body.CFrame * (place.Rotation + place.Position * scale))
	end
end

return HeroIdles
