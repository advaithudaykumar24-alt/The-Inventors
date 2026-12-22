--!strict
-- Faces, bodies, hair, clothes and weapons that the hero designs share. Heroes face -Z, the
-- middle of the body is at 0, the feet at -3 and the head around 1.65.

local Kit = require(script.Parent.Kit)

type Kit = Kit.Kit

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local INK = Color3.fromRGB(28, 22, 38)

local Pieces = {}

export type Outfit = {
	Skin: Color3,
	Top: Color3,
	Trim: Color3,
	Pants: Color3,
	Boots: Color3,
	Sleeve: Color3?,
	Glove: Color3?,
}

local function shade(color: Color3, amount: number): Color3
	return if amount < 0 then color:Lerp(BLACK, -amount) else color:Lerp(WHITE, amount)
end
Pieces.shade = shade

-- Big anime eyes. mood is how angry the eyebrows are: 0.3 is fierce, -0.15 is gentle.
function Pieces.eyes(k: Kit, eye: Color3, brow: Color3, mood: number, glow: boolean?)
	for _, side in { -1, 1 } do
		k.Block(V(0.42, 0.5, 0.04), V(side * 0.37, 1.53, -0.76), WHITE, "Face")
		k.Block(V(0.3, 0.45, 0.04), V(side * 0.35, 1.52, -0.78), eye, if glow then "Neon" else "Face")
		k.Block(V(0.14, 0.26, 0.04), V(side * 0.35, 1.5, -0.8), shade(eye, -0.75), "Face")
		k.Block(V(0.12, 0.14, 0.04), V(side * 0.35 + 0.08, 1.65, -0.82), WHITE, "Face")
		k.Block(V(0.5, 0.1, 0.07), C(side * 0.38, 1.81, -0.78) * A(0, 0, side * mood * 0.5), INK, "Face")
		k.Block(V(0.42, 0.09, 0.06), C(side * 0.39, 1.99, -0.77) * A(0, 0, side * mood), shade(brow, -0.25), "Face")
	end
end

function Pieces.mouth(k: Kit, smile: boolean?)
	if smile then
		k.Block(V(0.34, 0.16, 0.04), V(0, 1.12, -0.76), Color3.fromRGB(150, 50, 60), "Face")
		k.Block(V(0.34, 0.05, 0.04), V(0, 1.18, -0.77), WHITE, "Face")
	else
		k.Block(V(0.2, 0.05, 0.04), V(0, 1.12, -0.76), Color3.fromRGB(130, 60, 60), "Face")
	end
end

-- A cloth over the nose and mouth.
function Pieces.mask(k: Kit, color: Color3)
	k.Block(V(1.66, 0.55, 1.56), V(0, 1.14, 0), color, "Flat")
end

-- Body, arms, legs and head, without a face or hair.
function Pieces.human(k: Kit, outfit: Outfit)
	local sleeve = outfit.Sleeve or outfit.Top
	k.Block(V(1.5, 1.7, 0.9), V(0, 0, 0), outfit.Top)
	for _, side in { -1, 1 } do
		k.Block(V(0.68, 1.15, 0.74), V(side * 0.38, -1.4, 0), outfit.Pants)
		k.Block(V(0.76, 0.95, 0.86), V(side * 0.38, -2.35, -0.02), outfit.Boots)
		k.Block(V(0.8, 0.2, 1.06), V(side * 0.38, -2.9, -0.1), shade(outfit.Boots, -0.45), "Flat")
		k.Block(V(0.56, 1, 0.64), C(side * 1.02, 0.33, 0) * A(0, 0, side * 0.1), sleeve, "Flat")
		k.Block(V(0.5, 0.65, 0.56), C(side * 1.1, -0.45, -0.05) * A(0.12, 0, side * 0.06), outfit.Glove or outfit.Skin, "Flat")
		k.Block(V(0.4, 0.32, 0.46), V(side * 1.12, -0.88, -0.1), outfit.Skin, "Flat")
	end
	k.Block(V(1.58, 0.26, 0.98), V(0, -0.62, 0), outfit.Trim, "Flat")
	k.Block(V(1.6, 1.5, 1.5), V(0, 1.65, 0), outfit.Skin, "Flat").Name = "Skin"
end

-- Crossed cloth at the neck, like a training robe.
function Pieces.collar(k: Kit, color: Color3)
	for _, side in { -1, 1 } do
		k.Block(V(0.26, 1.25, 0.08), C(side * 0.28, 0.3, -0.47) * A(0, 0, side * -0.5), color, "Flat")
	end
	k.Block(V(1.2, 0.24, 1), V(0, 0.84, 0), color, "Flat")
end

function Pieces.pads(k: Kit, color: Color3, trim: Color3, size: number)
	for _, side in { -1, 1 } do
		k.Block(V(0.8, 0.42, 0.95) * size, C(side * 1.08, 0.86, 0) * A(0, 0, side * -0.25), color, "Flat")
		k.Block(V(0.86, 0.13, 1.02) * size, C(side * 1.14, 0.64, 0) * A(0, 0, side * -0.25), trim, "Metal")
	end
end

-- Long cloth from the belt, wider at the bottom.
function Pieces.robe(k: Kit, color: Color3, trim: Color3)
	k.Block(V(1.62, 0.95, 1.1), V(0, -1.2, 0), color)
	k.Block(V(1.86, 0.95, 1.34), V(0, -2.05, 0), shade(color, -0.08))
	k.Block(V(1.94, 0.18, 1.42), V(0, -2.52, 0), trim, "Flat")
end

function Pieces.coatTails(k: Kit, color: Color3, lining: Color3)
	for _, side in { -1, 1 } do
		k.Block(V(0.74, 1.9, 0.14), C(side * 0.42, -1.55, 0.72) * A(-0.22, 0, side * 0.1), color, "Flat")
		k.Block(V(0.66, 1.8, 0.06), C(side * 0.42, -1.55, 0.63) * A(-0.22, 0, side * 0.1), lining, "Flat")
		k.Spike(C(side * 0.52, -2.45, 0.92) * A(PI + 0.22, 0, 0), 0.74, 0.5, 0.14, color, side > 0)
	end
end

function Pieces.cape(k: Kit, color: Color3, bottom: Color3)
	k.Block(V(1.7, 0.3, 0.5), V(0, 0.86, 0.4), bottom, "Flat")
	k.Block(V(1.75, 1.4, 0.14), C(0, 0.15, 0.72) * A(-0.12, 0, 0), color)
	k.Block(V(2, 1.3, 0.14), C(0, -1.12, 0.93) * A(-0.2, 0, 0), color:Lerp(bottom, 0.45))
	for index = -1, 1 do
		k.Spike(C(index * 0.66, -1.72, 1.06) * A(PI + 0.25, 0, 0), 0.67, 0.85, 0.14, bottom, index > 0)
	end
end

-- The top, back and sides of a head of hair.
function Pieces.hair(k: Kit, color: Color3)
	k.Block(V(1.74, 0.42, 1.66), V(0, 2.5, 0.04), color, "Flat")
	k.Block(V(1.74, 1.3, 0.32), V(0, 1.85, 0.8), shade(color, -0.12), "Flat")
	for _, side in { -1, 1 } do
		k.Block(V(0.16, 0.95, 1.1), V(side * 0.86, 1.95, 0.25), shade(color, -0.06), "Flat")
	end
end

-- Each lock: across, width, length, tilt. They hang over the forehead.
function Pieces.fringe(k: Kit, color: Color3, locks: { { number } })
	for index, lock in locks do
		local at = C(lock[1], 2.58, -0.84 - (index % 2) * 0.05) * A(0, 0, PI + lock[4])
		k.Spike(at, lock[2], lock[3], 0.18, shade(color, if index % 2 == 0 then 0.1 else 0), lock[1] < 0)
	end
end

-- Long locks in front of the ears.
function Pieces.locks(k: Kit, color: Color3, length: number)
	for _, side in { -1, 1 } do
		k.Spike(C(side * 0.86, 2.4, -0.62) * A(PI, 0, side * -0.06), 0.36, length, 0.3, shade(color, 0.06), side < 0)
	end
end

-- Hair that stands up. Each point: across, up, back, lean back, lean left, width, length.
function Pieces.points(k: Kit, color: Color3, tip: Color3, points: { { number } })
	for index, point in points do
		local at = C(point[1], point[2], point[3]) * A(point[4], 0, point[5])
		k.Spike(at, point[6], point[7], 0.5, color:Lerp(tip, (index % 3) * 0.35), point[5] > 0)
	end
end

-- Hair, a scarf or a tail: pieces that hang from a place and bend a little each time.
function Pieces.strand(k: Kit, at: CFrame, count: number, width: number, length: number, bend: number, color: Color3, tip: Color3, thickness: number?)
	local thick = thickness or 0.22
	for index = 1, count do
		local shown = color:Lerp(tip, (index - 1) / count)
		k.Block(V(width, length, thick), at * C(0, -length / 2, 0), shown, "Flat")
		at = at * C(0, -length * 0.94, 0) * A(bend, 0, 0)
	end
	k.Spike(at * A(PI, 0, 0), width, length, thick, tip)
end

-- Blocks along part of a circle. arc is in degrees, and 360 makes a ring. Returns them.
function Pieces.arc(k: Kit, at: CFrame, radius: number, arc: number, count: number, width: number, color: Color3, style: string?): { BasePart }
	local made = {}
	local step = math.rad(arc) / count
	for index = 1, count do
		local turn = (index - (count + 1) / 2) * step
		local taper = if arc >= 360 then 1 else 1 - math.abs(turn) / math.rad(arc) * 1.3
		local place = at * A(0, 0, turn) * C(0, radius, 0)
		table.insert(made, k.Block(V(2 * radius * math.tan(step / 2) + width * 0.25, width * taper, 0.14), place, color, style or "Flat"))
	end
	return made
end

-- A four-pointed star.
function Pieces.star(k: Kit, at: CFrame, size: number, color: Color3, style: string?): { BasePart }
	local made = { k.Block(V(size * 0.4, size * 0.4, 0.12), at * A(0, 0, PI / 4), color, style or "Neon") }
	for turn = 0, 1 do
		table.insert(made, k.Block(V(size * 0.16, size, 0.1), at * A(0, 0, turn * PI / 2), color, style or "Neon"))
	end
	return made
end

-- Held at its place, with the blade pointing along +Y.
function Pieces.sword(k: Kit, at: CFrame, length: number, width: number, blade: Color3, hilt: Color3, guard: Color3, style: string?)
	k.Block(V(0.17, 0.75, 0.17), at, hilt, "Flat")
	k.Block(V(width + 0.5, 0.15, 0.3), at * C(0, 0.42, 0), guard, "Metal")
	k.Block(V(width, length, 0.1), at * C(0, 0.48 + length / 2, 0), blade, style or "Metal")
	k.Spike(at * C(0, 0.48 + length, 0), width, width * 1.8, 0.1, blade, false, style or "Metal")
end

-- Good places for a weapon: crossing the back from the right shoulder, and in the right hand.
Pieces.Back = C(1.1, 1.35, 1.02) * A(0, 0, PI - 0.64)
Pieces.BackLeft = C(-1.1, 1.35, 1.14) * A(0, 0, PI + 0.64)
Pieces.Hand = C(1.14, -0.9, -0.3) * A(-0.3, 0, 0)

-- A robot's body, arms, legs and head, with glowing joints.
function Pieces.robot(k: Kit, plate: Color3, frame: Color3, glow: Color3)
	k.Block(V(1.05, 1.7, 0.75), V(0, 0, 0), frame, "Metal") -- first, because the body has to be at 0
	k.Block(V(1.6, 1.1, 1.05), V(0, 0.3, 0), plate)
	k.Block(V(1.4, 0.35, 0.95), V(0, -0.9, 0), plate, "Flat")
	for _, side in { -1, 1 } do
		k.Block(V(0.46, 0.75, 0.5), V(side * 0.4, -1.35, 0), frame, "Metal")
		k.Block(V(0.78, 1.05, 0.92), V(side * 0.42, -2.2, -0.02), plate)
		k.Block(V(0.84, 0.3, 1.2), V(side * 0.42, -2.85, -0.12), shade(plate, -0.3), "Flat")
		k.Block(V(0.5, 0.14, 0.06), V(side * 0.42, -1.85, -0.5), glow, "Neon")
		k.Block(V(0.38, 0.75, 0.42), V(side * 1.03, 0.3, 0), frame, "Metal")
		k.Block(V(0.62, 0.8, 0.7), V(side * 1.1, -0.45, -0.05), plate, "Flat")
		k.Block(V(0.46, 0.34, 0.5), V(side * 1.12, -0.98, -0.08), frame, "Metal")
	end
	k.Block(V(0.6, 0.3, 0.6), V(0, 0.95, 0), frame, "Metal")
end

return Pieces
