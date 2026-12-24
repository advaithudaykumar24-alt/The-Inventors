--!strict
-- Who runs the cafe, built like a classic blocky Roblox avatar: lavender hair, pointed ears, a
-- crown of flowers, a white and plum dress and big plum gloves. She faces -Z. The middle of the
-- body is at 0 and the feet are at -3.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Surfaces = require(ReplicatedStorage.Shared.Surfaces)

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi

local SKIN, SKIN_DARK = RGB(248, 224, 210), RGB(236, 200, 188)
local HAIR, HAIR_DARK, HAIR_LIGHT = RGB(168, 150, 220), RGB(132, 112, 190), RGB(188, 174, 234)
local CLOTH, FOLD = RGB(238, 238, 252), RGB(210, 204, 236)
local PLUM, DEEP = RGB(88, 50, 118), RGB(54, 32, 78)
local LILAC, PINK = RGB(186, 140, 220), RGB(228, 170, 214)
local EYE, INK = RGB(146, 92, 206), RGB(52, 38, 66)
local GOLD = RGB(232, 206, 150)
local WHITE = RGB(255, 255, 255)

local FACE = 0.75 -- from the middle of the head to the face

return function(parent: Instance, place: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "Shopkeeper"

	local function make(class: string, size: Vector3, at: CFrame, color: Color3): BasePart
		local part = Instance.new(class) :: BasePart
		part.Name = "Piece"
		part.Size = size
		part.CFrame = place * at
		part.Color = color
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.CastShadow = math.max(size.X, size.Y, size.Z) > 0.8
		Surfaces.plain(part)
		part.Parent = model
		return part
	end
	local function block(size: Vector3, at: CFrame, color: Color3): BasePart
		return make("Part", size, at, color)
	end
	-- Small round details, such as eyes.
	local function oval(size: Vector3, at: CFrame, color: Color3)
		Surfaces.oval(block(size, at, color))
	end
	-- A point that grows out of its place along +Y. It leans to +X, or to -X if flipped.
	local function spike(at: CFrame, wide: number, long: number, thick: number, color: Color3, flip: boolean)
		make("WedgePart", V(thick, long, wide), at * C(0, long / 2, 0) * A(0, if flip then -PI / 2 else PI / 2, 0), color)
	end
	-- A flat lock of hair that hangs from at and ends in a point.
	local function lock(at: CFrame, wide: number, long: number, thick: number, color: Color3, flip: boolean)
		local tip = math.min(wide * 1.3, long * 0.6)
		block(V(wide, long - tip, thick), at * C(0, -(long - tip) / 2, 0), color)
		spike(at * C(0, -(long - tip), 0) * A(PI, 0, 0), wide, tip, thick, color, flip)
	end
	-- Five square petals around a middle, facing -Z.
	local function flower(at: CFrame, size: number, color: Color3, middle: Color3)
		for petal = 1, 5 do
			block(V(0.42, 0.42, 0.14) * size, at * A(0, 0, petal * 2 * PI / 5) * C(0, 0.36 * size, petal * 0.004) * A(0.25, 0, PI / 4), color)
		end
		block(V(0.32, 0.32, 0.24) * size, at * C(0, 0, -0.06 * size), middle)
	end

	-- Legs in white stockings, with plum shoes.
	for _, side in { -1, 1 } do
		block(V(0.96, 1.45, 0.96), C(side * 0.5, -1.72, 0), CLOTH)
		block(V(1, 0.14, 1), C(side * 0.5, -1.98, 0), PLUM)
		block(V(1, 0.6, 1.04), C(side * 0.5, -2.7, -0.02), PLUM)
		block(V(1.04, 0.16, 1.1), C(side * 0.5, -2.92, -0.03), DEEP)
	end

	-- The dress: bare shoulders, a white top with a ruffle, a plum corset, and a skirt in layers.
	block(V(2, 0.6, 1), C(0, 0.7, 0), SKIN)
	block(V(2.03, 0.62, 1.05), C(0, 0.22, 0), CLOTH)
	block(V(2.02, 0.66, 1.02), C(0, -0.42, 0), PLUM)
	for index = -2, 2 do
		block(V(0.4, 0.24, 0.12), C(index * 0.41, 0.52 - math.abs(index) % 2 * 0.05, -0.55), if index % 2 == 0 then CLOTH else FOLD)
	end
	for _, side in { -1, 1 } do
		block(V(0.12, 0.24, 1.08), C(side * 1, 0.5, 0), FOLD)
		block(V(0.09, 0.66, 0.05), C(side * 0.42, -0.42, -0.53), GOLD)
		block(V(0.16, 0.62, 1.03), C(side * 0.6, 0.78, 0), CLOTH) -- a strap
	end
	block(V(0.7, 0.66, 0.05), C(0, -0.42, -0.52), CLOTH)
	for index = 0, 2 do
		block(V(0.5, 0.05, 0.04), C(0, -0.24 - index * 0.18, -0.56) * A(0, 0, if index % 2 == 0 then 0.3 else -0.3), PLUM)
	end
	-- The bow, and a flower on the other side of it.
	for _, side in { -1, 1 } do
		block(V(0.44, 0.3, 0.1), C(side * 0.27, 0.13, -0.6) * A(0, 0, side * 0.28), LILAC)
		block(V(0.15, 0.52, 0.07), C(side * 0.14, -0.16, -0.59) * A(0, 0, side * 0.22), LILAC)
	end
	block(V(0.2, 0.2, 0.14), C(0, 0.11, -0.62), GOLD)
	flower(C(0.68, 0.36, -0.6), 0.4, DEEP, GOLD)

	block(V(2.14, 0.32, 1.16), C(0, -0.86, 0), CLOTH)
	block(V(2.42, 0.34, 1.42), C(0, -1.12, 0), CLOTH)
	block(V(2.7, 0.34, 1.68), C(0, -1.4, 0), CLOTH)
	block(V(2.6, 0.34, 1.58), C(0, -1.68, 0), PLUM)
	for index = -3, 3 do
		for _, side in { -1, 1 } do
			block(V(0.36, 0.3, 0.12), C(index * 0.39, -1.55 - math.abs(index) % 2 * 0.05, side * 0.86), if index % 2 == 0 then CLOTH else FOLD)
		end
	end
	for index = -2, 2 do
		for _, side in { -1, 1 } do
			block(V(0.12, 0.3, 0.36), C(side * 1.37, -1.55 - math.abs(index) % 2 * 0.05, index * 0.36), if index % 2 == 0 then CLOTH else FOLD)
		end
	end
	flower(C(-0.75, -1.12, -0.74), 0.4, PLUM, GOLD)
	flower(C(0.85, -1.36, -0.88), 0.46, LILAC, GOLD)

	-- Square arms, like every Roblox avatar: bare at the top, with a big glove on the lower half.
	local function arm(side: number, turn: CFrame): CFrame
		local at = C(side * 1.5, 0.5, 0) * turn * C(0, -0.5, 0)
		block(V(0.96, 1.05, 0.96), at * C(0, 0.47, 0), SKIN)
		block(V(1.1, 1.02, 1.1), at * C(0, -0.48, 0), PLUM)
		block(V(1.16, 0.16, 1.16), at * C(0, 0.04, 0), DEEP)
		block(V(1.13, 0.08, 1.13), at * C(0, -0.14, 0), LILAC)
		block(V(1.14, 0.2, 1.14), at * C(0, -0.9, 0), DEEP)
		block(V(0.26, 0.26, 0.1), at * C(0, -0.5, -0.56) * A(0, 0, PI / 4), GOLD)
		return at * C(0, -1, 0)
	end
	arm(1, A(0, 0, 0.5)) -- held out a little
	local hand = arm(-1, A(1.32, 0, 0)) -- holds out a cup of tea
	local tea = C(hand.Position) * C(0, 0.62, 0.35)
	block(V(1, 0.08, 1), tea * C(0, -0.05, 0), CLOTH)
	for index, wide in { 0.44, 0.56, 0.62 } do
		local ring = block(V(wide, 0.19, wide), tea * C(0, index * 0.17 - 0.08, 0), WHITE)
		Instance.new("CylinderMesh").Parent = ring
	end
	Instance.new("CylinderMesh").Parent = block(V(0.52, 0.03, 0.52), tea * C(0, 0.53, 0), RGB(238, 184, 66))
	block(V(0.24, 0.07, 0.08), tea * C(-0.38, 0.4, 0), WHITE)
	block(V(0.07, 0.26, 0.08), tea * C(-0.47, 0.28, 0), WHITE)
	block(V(0.22, 0.07, 0.08), tea * C(-0.36, 0.17, 0), WHITE)

	-- The neck and the head: Roblox's own round-edged head.
	block(V(0.6, 0.2, 0.6), C(0, 1.03, 0), SKIN_DARK)
	block(V(0.68, 0.12, 0.68), C(0, 1.05, 0), PLUM)
	block(V(0.18, 0.2, 0.1), C(0, 0.98, -0.42) * A(0, 0, PI / 4), EYE)
	local middle = C(0, 1.82, 0)
	local head = block(V(2.4, 1.2, 1.2), middle, SKIN)
	local shape = Instance.new("SpecialMesh")
	shape.MeshType = Enum.MeshType.Head
	shape.Scale = Vector3.one * 1.25
	shape.Parent = head
	-- Something on the face, so far round it (in radians) and so far up.
	local function onFace(turn: number, up: number, out: number): CFrame
		return middle * A(0, turn, 0) * C(0, up, -FACE - out)
	end
	for _, side in { -1, 1 } do
		local eye = onFace(side * -0.44, -0.04, 0)
		oval(V(0.4, 0.48, 0.05), eye, WHITE)
		oval(V(0.31, 0.46, 0.05), eye * C(side * -0.02, -0.01, -0.012), EYE)
		oval(V(0.25, 0.2, 0.05), eye * C(side * -0.02, -0.11, -0.02), LILAC)
		oval(V(0.13, 0.24, 0.05), eye * C(side * -0.02, 0.02, -0.025), DEEP)
		oval(V(0.11, 0.12, 0.05), eye * C(0.05, 0.11, -0.032), WHITE)
		block(V(0.44, 0.07, 0.06), eye * C(side * 0.02, 0.23, -0.02) * A(0, 0, side * -0.1), INK)
		block(V(0.15, 0.06, 0.06), eye * C(side * 0.24, 0.16, -0.01) * A(0, 0, side * -0.75), INK)
		block(V(0.32, 0.04, 0.04), eye * C(0, 0.38, 0) * A(0, 0, side * -0.08), HAIR_DARK)
		oval(V(0.24, 0.1, 0.03), onFace(side * -0.62, -0.32, 0), RGB(250, 186, 190))
		-- A pointed ear, out through the hair.
		local ear = middle * C(side * 0.72, -0.02, 0) * A(0, side * 0.3, side * -1.2)
		spike(ear, 0.36, 0.95, 0.16, SKIN, side > 0)
		spike(ear * C(0, 0.1, -0.05), 0.2, 0.6, 0.1, SKIN_DARK, side > 0)
		block(V(0.12, 0.26, 0.12), middle * C(side * 0.92, -0.4, -0.1), EYE)
	end
	block(V(0.16, 0.035, 0.03), onFace(0, -0.42, 0), RGB(190, 100, 118))

	-- Hair in flat, square locks: a cap, a fringe, long locks beside the face, and a long back.
	block(V(1.62, 0.3, 1.6), C(0, 2.66, 0.06), HAIR)
	block(V(1.28, 0.16, 1.26), C(0, 2.86, 0.08), HAIR_LIGHT)
	block(V(1.7, 1.1, 0.8), C(0, 2.12, 0.5), HAIR)
	for index, piece in { { -0.68, 0.72 }, { -0.42, 0.56 }, { -0.16, 0.66 }, { 0.1, 0.5 }, { 0.36, 0.58 }, { 0.62, 0.74 } } do
		local turn = -piece[1] * 0.95
		local at = C(0, 2.7, 0) * A(0, turn, 0) * C(0, 0, -0.82 - index % 2 * 0.04)
		lock(at, 0.33, piece[2], 0.14, if index % 2 == 0 then HAIR_LIGHT else HAIR, piece[1] > 0)
	end
	for _, side in { -1, 1 } do
		block(V(0.16, 0.6, 0.9), C(side * 0.8, 2.48, 0), HAIR)
		lock(C(side * 0.78, 2.7, -0.55) * A(0, side * -0.6, side * 0.03), 0.34, 2.5, 0.2, HAIR_LIGHT, side < 0)
		lock(C(side * 0.92, 2.4, -0.28) * A(0, side * -0.9, side * 0.06), 0.32, 2.9, 0.18, HAIR, side < 0)
	end
	for index = -2, 2 do
		local color = ({ HAIR, HAIR_DARK, HAIR_LIGHT })[(index + 2) % 3 + 1]
		lock(C(index * 0.36, 2.4, 0.86 + index % 2 * 0.06) * A(-0.05, 0, index * 0.05), 0.42, 4.1 - math.abs(index) * 0.3, 0.24, color, index > 0)
	end

	-- The crown: flowers on top and over both ears, and a dark chain with a gem.
	for index = -2, 2 do
		local at = C(0, 2.95 - math.abs(index) * 0.03, 0) * A(0, -index * 0.42, 0) * C(0, 0, -0.62) * A(0.7, 0, index)
		flower(at, 0.42, if index % 2 == 0 then PINK else CLOTH, if index % 2 == 0 then GOLD else LILAC)
	end
	for _, side in { -1, 1 } do
		flower(C(side * 0.92, 2.42, -0.36) * A(0, side * -1, 0), 0.66, LILAC, GOLD)
		block(V(0.16, 0.8, 0.06), C(side * 0.98, 1.95, -0.2) * A(0, side * -1, side * 0.1), PLUM)
		for step = 1, 3 do
			block(V(0.14, 0.07, 0.06), C(0, 2.62 + step * 0.03, 0) * A(0, -side * step * 0.24, 0) * C(0, 0, -0.95), DEEP)
		end
	end
	block(V(0.16, 0.16, 0.08), C(0, 2.58, -0.96) * A(0, 0, PI / 4), EYE)

	model.Parent = parent
	return model
end
