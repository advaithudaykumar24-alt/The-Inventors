--!strict
-- Decorates every portal, and makes it look like the world of its island's level: the colours of
-- the frame and the swirl, the pieces around it, and its effects. The portal in Town matches the level the
-- player is on. For show only. Town builds the portals and does the teleporting, and Portals
-- paints the swirl.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Models = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Models"))
local PortalKit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PortalKit"))
local Surfaces = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Surfaces"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local M = Enum.Material
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local MOSS = rgb(96, 128, 58)
local GOLD = rgb(255, 200, 70)
local TEXTURES = "rbxasset://textures/particles/"
local STAR, SQUARE, SMOKE = TEXTURES .. "sparkles_main.dds", TEXTURES .. "SquareParticle.png", TEXTURES .. "smoke_main.dds"
local WAVE, GLOW = TEXTURES .. "explosion01_shockwave_main.dds", TEXTURES .. "explosion01_implosion_main.dds"
local DRAW_DISTANCE = 130 -- studs. Farther ones stand still.
local FIRE_DISTANCE = 300 -- the same for the fires, which you see from farther away
local HOLD_BOOST = 4 -- how much faster everything goes while the prompt is held

local player = Players.LocalPlayer

type Look = { Texture: string, Color: Color3, Color2: Color3?, Size: number, Grow: number?, Rate: number, Life: number, Speed: number?, Spread: number?, Pull: Vector3?, Light: number?, Fade: number?, Turn: number? }

-- Moves around a point of the portal. Spin turns forever, Swing goes back and forth, Orbit goes
-- in a circle, Lap follows the edge of the frame, Bob floats up and down, and Turn goes round like
-- a merry-go-round.
type Mover = { Scale: number, Part: BasePart, Rest: CFrame, Pivot: CFrame, Kind: string, Speed: number, Amount: number, Phase: number }

-- The portal's middle is at 0, its front faces -Z and the ground is at -7.2. The frame is
-- 1.8 studs thick, 10.8 wide, 14.4 high and 5.4 deep. The sign on top is 10.5 wide, from 7.2 up to 9.6.
local BLOCK, HALF_WIDE, HALF_HIGH = 1.8, 5.4, 7.2
local FRONT = 2.7 -- the frame's front and back are this far from the middle
local GROUND = -HALF_HIGH

-- The great portal in town (Town/GrandPortal) has a swirl on each of its four sides. Seen from
-- the middle of one swirl, the wall's front is at -1.6, the middle of the building is 5.6 behind,
-- the ground is at -12 and the crystal on top floats above 23.
local GRAND_SCALE = 4 / 3 -- how much bigger its openings are
local GRAND_FRONT, GRAND_BACK, GRAND_GROUND, GRAND_TOP = -1.6, 5.6, -12, 23

type Kind = (string | Enum.Material)?
type Tool = {
	-- Kinds: Flat casts no shadow, Neon is lit up. A material can be given instead. Without one,
	-- Surfaces picks it from the colour. Shapes: Round (stands along Y), Oval, Wedge, Cylinder, Ball.
	Put: (size: Vector3, at: CFrame, color: Color3, kind: (string | Enum.Material)?, shape: string?) -> BasePart,
	Model: (name: string, size: Vector3, at: CFrame, color: Color3) -> BasePart, -- one of Shared/Models
	Move: (kind: string, parts: { BasePart }, pivot: CFrame, speed: number, amount: number?, phase: number?) -> (),
	Emit: (at: CFrame, size: Vector3, look: Look) -> ParticleEmitter,
	Burn: (at: CFrame, scale: number) -> (), -- a bowl with a fire in it, from Shared/PortalKit
}

type World = {
	Stone: Color3, -- a hint of this in the dark blocks of the frame
	Sign: Color3,
	Floor: Color3,
	Water: { Color3 }, -- foam, bright, middle, deep. They tint the purple swirl.
	Glow: Color3,
	Air: Look, -- drifts around the portal
	Dress: (t: Tool) -> (),
}

-- A round plate facing the front.
local function disc(t: Tool, diameter: number, thick: number, at: CFrame, color: Color3, kind: Kind): BasePart
	return t.Put(V(thick, diameter, diameter), at * A(0, PI / 2, 0), color, kind or "Flat", "Cylinder")
end

-- A round pillar standing up.
local function drum(t: Tool, diameter: number, high: number, at: CFrame, color: Color3, kind: Kind): BasePart
	return t.Put(V(diameter, high, diameter), at, color, kind or "Flat", "Round")
end

-- A round bar from one point to another.
local function bar(t: Tool, from: Vector3, to: Vector3, thick: number, color: Color3, kind: Kind): BasePart
	local at = CFrame.lookAt(from:Lerp(to, 0.5), to, if math.abs((to - from).Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis)
	return t.Put(V(thick, (to - from).Magnitude + thick * 0.3, thick), at * A(PI / 2, 0, 0), color, kind or "Flat", "Round")
end

-- A thin crack that glows. at is its middle, and it lies flat against whatever faces -Z.
local function crack(t: Tool, at: CFrame, long: number, color: Color3, seed: number)
	local last = V(math.sin(seed * 7) * 0.12, -long / 2, 0)
	for step = 1, 4 do
		local point = V(math.sin(seed * 5 + step * 2.4) * long * 0.11, (step / 4 - 0.5) * long, 0)
		bar(t, (at * C(last)).Position, (at * C(point)).Position, 0.07 + math.sin(step / 5 * PI) * 0.07, color, "Neon")
		if step % 2 == 0 then
			local side = if (step + seed) % 4 < 2 then 1 else -1
			bar(t, (at * C(point)).Position, (at * C(point + V(side * long * 0.13, long * 0.1, 0))).Position, 0.07, color, "Neon")
		end
		last = point
	end
end

-- A crystal that stands on at, with a pointed top and light in it.
local function crystal(t: Tool, wide: number, high: number, at: CFrame, color: Color3)
	local tip = math.min(wide * 1.2, high * 0.35)
	for turn = 0, 1 do
		local slab = at * A(0, turn * PI / 3, 0)
		t.Put(V(wide, high - tip, wide * 0.7), slab * C(0, (high - tip) / 2, 0), color:Lerp(WHITE, turn * 0.12), "Glass")
		for _, flip in { 0, PI } do
			t.Put(V(wide * 0.7, tip, wide / 2), slab * A(0, PI / 2 + flip, 0) * C(0, high - tip / 2, -wide / 4), color:Lerp(WHITE, 0.15), "Glass", "Wedge")
		end
	end
	t.Put(V(wide * 0.34, high * 0.74, wide * 0.34), at * C(0, high * 0.42, 0), color, "Neon", "Oval")
end

-- A bell that hangs from at, wide at the bottom.
local function bell(t: Tool, at: CFrame, wide: number, color: Color3): { BasePart }
	local parts = { drum(t, wide * 0.16, wide * 0.3, at * C(0, -wide * 0.1, 0), color:Lerp(BLACK, 0.4)) }
	local widths = { 0.42, 0.56, 0.64, 0.69, 0.74, 0.8, 0.89, 1 }
	for index, share in widths do
		table.insert(parts, drum(t, wide * share, wide * 0.13, at * C(0, -wide * (0.18 + index * 0.115), 0), if index == 3 or index == 7 then color:Lerp(BLACK, 0.25) else color, M.SmoothPlastic))
	end
	table.insert(parts, t.Put(V(0.2, 0.24, 0.2) * wide, at * C(0, -wide * 1.17, 0), color:Lerp(BLACK, 0.45), "Flat", "Oval"))
	return parts
end

-- A place on the edge of the frame, pointing outwards. Share goes round from 0 to 1, starting at
-- the middle of the top and going right.
local function rim(share: number, out: number): CFrame
	local wide, high = HALF_WIDE + out, HALF_HIGH + out
	local along = share % 1 * 4 * (wide + high)
	if along < wide then
		return C(along, high, 0)
	end
	along -= wide
	if along < high * 2 then
		return C(wide, high - along, 0) * A(0, 0, -PI / 2)
	end
	along -= high * 2
	if along < wide * 2 then
		return C(wide - along, -high, 0) * A(0, 0, PI)
	end
	along -= wide * 2
	if along < high * 2 then
		return C(-wide, along - high, 0) * A(0, 0, PI / 2)
	end
	return C(along - high * 2 - wide, high, 0)
end

-- The same on a bigger frame, for lights that run along it.
local function lap(share: number, out: number, scale: number): CFrame
	local place = rim(share, out)
	return place.Rotation + place.Position * scale
end

-- Scaffolding, barrels and flags, for both designs of Iwagao Village.
local function builders(t: Tool)
	local wood, plank, rope = rgb(124, 86, 58), rgb(178, 136, 92), rgb(196, 168, 122)
	local cloth = { rgb(206, 84, 72), rgb(226, 178, 84), rgb(66, 150, 160) }
	for _, side in { -1, 1 } do
		-- Scaffolding of round poles on each side, with a pennant on top.
		for _, z in { -1.1, 1.1 } do
			t.Put(V(0.5, 15.6, 0.5), C(side * 7.7, 0.6, z) * A(0, 0, side * z * 0.008), wood, M.Wood, "Round")
		end
		for level = 0, 2 do
			local y = -4 + level * 4.4
			for board = -1, 1 do
				t.Put(V(0.82, 0.24, 3.4 + board * 0.25), C(side * 7.7 + board * 0.86, y, board * 0.14) * A(0, board * 0.04, 0), plank:Lerp(wood, 0.2 + board * 0.18), M.Wood)
			end
			bar(t, V(side * 7.7, y - 2, -1.1), V(side * 7.7, y + 2, 1.1), 0.24, wood, M.Wood)
			for _, z in { -1.1, 1.1 } do -- rope round every joint
				drum(t, 0.72, 0.42, C(side * 7.7, y - 0.3, z), rope, M.Fabric)
			end
		end
		local pole = C(side * 7.7, 8.4, -1.1)
		t.Put(V(0.2, 4, 0.2), pole * C(0, 1.6, 0), wood, M.Wood, "Round")
		t.Move("Swing", {
			t.Put(V(1.3, 1.5, 0.12), pole * C(side * 0.7, 2.7, 0), cloth[1], M.Fabric),
			t.Put(V(0.12, 1.2, 1.3), pole * C(side * 1.9, 2.6, 0) * A(0, side * PI / 2, 0) * A(PI, 0, 0), cloth[1], M.Fabric, "Wedge"),
		}, pole * C(0, 2.7, 0), 2.6, 0.12, side)
		-- A barrel and a crate at the foot, and a bucket on a rope.
		for ring, wide in { 1.7, 1.95, 1.7 } do
			drum(t, wide, 0.8, C(side * 9.3, GROUND + ring * 0.78 - 0.4, -1.4), plank:Lerp(wood, 0.3), M.WoodPlanks)
		end
		for _, y in { 0.6, 1.7 } do
			drum(t, 1.96, 0.16, C(side * 9.3, GROUND + y, -1.4), rgb(92, 84, 84), M.CorrodedMetal)
		end
		t.Put(V(1.7, 1.7, 1.7), C(side * 8.3, GROUND + 0.85, -3.4) * A(0, side * 0.3, 0), plank, M.WoodPlanks)
		local hook = C(side * 9.2, 4.6, -1.1)
		bar(t, V(side * 7.7, 4.9, -1.1), hook.Position + V(side * 0.3, 0.2, 0), 0.28, wood, M.Wood)
		t.Move("Swing", {
			drum(t, 0.1, 2.4, hook * C(0, -1.2, 0), rope, M.Fabric),
			drum(t, 1.1, 1, hook * C(0, -2.8, 0), plank, M.WoodPlanks),
			drum(t, 1.18, 0.14, hook * C(0, -2.6, 0), rgb(92, 84, 84), M.CorrodedMetal),
		}, hook, 1.5, 0.2, side)
	end
	-- Flags on a sagging rope under the sign.
	local last = V(-3.6, 7, -3)
	for index = 1, 8 do
		local share = index / 8 * 2 - 1
		local point = V(share * 3.6, 6.3 + share * share * 0.7, -3)
		bar(t, last, point, 0.09, rope, M.Fabric)
		if index ~= 6 then
			t.Put(V(0.62, 0.85, 0.08), C(last:Lerp(point, 0.5) - V(0, 0.45, 0)) * A(0.08, 0, 0), cloth[index % 3 + 1], M.Fabric)
		end
		last = point
	end
end

-- A small copy of the Great Kiln on the sign, with its three stones and a smoking chimney.
local function iwagao(t: Tool)
	builders(t)
	local brick, cream, glaze = rgb(196, 112, 76), rgb(232, 210, 168), rgb(60, 128, 116)
	local at = C(0, 9.6, 0.2)
	drum(t, 4.6, 1.5, at * C(0, 0.6, 0), cream, M.Plaster)
	for window = -1, 1 do
		t.Put(V(0.5, 0.8, 0.3), at * A(0, window * 0.6, 0) * C(0, 0.7, -2.25), rgb(255, 196, 110), "Neon")
	end
	t.Model("Cone", V(6.6, 2, 6.6), at * C(0, 2.3, 0), glaze)
	drum(t, 6.5, 0.18, at * C(0, 1.3, 0), glaze:Lerp(BLACK, 0.4), M.WoodPlanks)
	for ring, wide in { 2.6, 2, 1.6, 1.8 } do
		drum(t, wide, 0.55, at * C(0, 2.1 + ring * 0.5, 0), if ring == 4 then brick:Lerp(WHITE, 0.15) else brick, M.Brick)
	end
	disc(t, 2.1, 0.2, at * C(0, 2.7, -1.9), rgb(222, 170, 78), M.Metal)
	disc(t, 1.8, 0.3, at * C(0, 2.7, -1.9), cream)
	for stone, wide in { 1.1, 0.8, 0.5 } do
		t.Put(V(wide, 0.42, 0.2), at * C((stone - 2) * 0.07, 1.95 + stone * 0.38, -2.06), rgb(150, 66, 48), M.Slate, "Oval")
	end
	t.Emit(at * C(0, 4.5, 0), V(1, 0.2, 1), { Texture = SMOKE, Color = WHITE, Size = 0.9, Grow = 2.6, Rate = 2, Life = 3.5, Speed = 1.8, Spread = 10, Pull = V(0.3, 0, 0), Fade = 0.5 })
	t.Model("Leaves", V(1.6, 0.6, 1.2), at * C(1.9, 1.7, -1.8), MOSS)
end

-- The first design, with three small stone heads on the sign, ready to topple. Not used by a
-- level now. See SPARE_VILLAGE below.
local function village(t: Tool)
	builders(t)
	local rock, dark = rgb(158, 154, 148), rgb(78, 74, 78)
	local at = C(0, 11.3, 0.2)
	for index = 0, 2 do
		local size = 2.9 - index * 0.5
		at *= A(0, 0, if index % 2 == 0 then 0.1 else -0.2)
		t.Put(V(size * 1.2, size * 1.08, size * 1.1), at, rock:Lerp(WHITE, index * 0.1), M.Slate, "Oval")
		t.Put(V(size * 0.22, size * 0.3, size * 0.3), at * C(0, -size * 0.02, -size * 0.53), rock:Lerp(WHITE, 0.16), M.Slate, "Oval")
		for _, side in { -1, 1 } do
			t.Put(V(size * 0.17, size * 0.2, size * 0.1), at * C(side * size * 0.25, size * 0.13, -size * 0.49), dark, M.Slate, "Oval")
			t.Put(V(size * 0.32, size * 0.08, size * 0.12), at * C(side * size * 0.25, size * 0.29, -size * 0.45) * A(0, 0, side * -0.25), rock, M.Slate, "Oval")
			t.Put(V(size * 0.12, size * 0.34, size * 0.26), at * C(side * size * 0.6, size * 0.02, 0), rock, M.Slate, "Oval")
		end
		t.Put(V(size * 0.42, size * 0.1, size * 0.1), at * C(0, -size * 0.26, -size * 0.47), dark, M.Slate, "Oval")
		at *= C(0, size * 0.95, 0)
	end
	t.Model("Leaves", V(1.9, 0.9, 1.9), at * C(0, -0.55, 0), MOSS)
	t.Model("Leaves", V(1.4, 0.7, 1.2), C(1.2, 11.9, -0.9), MOSS)
end

-- Not used by a level now. It is kept with the Lanternwood course, which is ready for another
-- level: see SPARE_LANTERNWOOD below.
local function lanternwood(t: Tool)
	local bark, leaf, leaf2 = rgb(112, 74, 48), rgb(86, 165, 70), rgb(140, 200, 80)
	for _, side in { -1, 1 } do
		-- A crooked trunk on each side, with roots and a crown of leaves.
		for index = 0, 4 do
			t.Put(V(1.9 - index * 0.2, 3.2, 1.9 - index * 0.2), C(side * (7.2 - index * 0.2), -5.7 + index * 2.9, 0.4) * A(0, index * 0.3, side * 0.09), bark:Lerp(rgb(150, 105, 65), index * 0.15), M.Wood, "Round")
		end
		for root = -1, 1 do
			t.Put(V(0.8, 1.6, 2.2), C(side * 7.4 + root * 0.9, GROUND + 0.5, root * 0.9 - 0.4) * A(0, root * 0.9, 0), bark, M.Wood, "Oval")
		end
		for index = 1, 6 do
			local turn = index / 6 * 2 * PI
			t.Model("Leaves", V(3.4, 2.4, 3.4), C(side * 6.9 + math.cos(turn) * 1.3, 8.4 + index % 3 * 0.8, 0.5 + math.sin(turn) * 1.2) * A(0, turn, 0), if index % 2 == 0 then leaf else leaf2)
		end
		-- Leaves growing over the frame.
		for index = 0, 5 do
			t.Model("Leaves", V(1.8, 1, 2.6), rim(side * (0.13 + index * 0.05), 0.1) * A(0, 0, index % 2 * 0.3), if index % 2 == 0 then leaf2 else leaf)
		end
		-- Glowing mushrooms at the foot.
		for index = 0, 2 do
			local at = C(side * (6.9 + index * 0.9), GROUND + 0.4, -1.8 - index % 2 * 0.8)
			drum(t, 0.35, 0.8 + index * 0.2, at, rgb(245, 235, 215))
			drum(t, 1.1, 0.4, at * C(0, 0.55 + index * 0.1, 0), rgb(40, 200, 90), "Neon")
		end
	end
end

local function midnight(t: Tool)
	local bronze, glass, teal = rgb(176, 124, 82), rgb(150, 206, 222), rgb(90, 225, 205)
	local sand = rgb(84, 72, 110)
	for _, side in { -1, 1 } do
		-- The glass ribs of a whale, curling around the frame.
		for z = 0, 1 do
			local at = C(side * (7.8 + z * 0.4), GROUND, z * 2.2 - 0.6)
			for piece = 0, 9 do
				local thick = 1.05 - piece * 0.085
				at *= A(0, 0, side * (if piece < 3 then -0.03 else 0.105))
				t.Put(V(thick, 1.85, thick), at * C(0, 0.85, 0), glass, "Glass", "Round")
				at *= C(0, 1.68, 0)
			end
			t.Put(V(0.3, 1, 0.3), at * C(0, 0.2, 0), glass, "Glass", "Oval")
		end
		-- Dark sand blown against the frame, with light under it.
		t.Put(V(5.4, 2.4, 6.4), C(side * 8.2, GROUND + 0.2, -0.8) * A(0, side * 0.2, 0), sand, M.Sand, "Oval")
		t.Put(V(3.6, 1.4, 4), C(side * 9.6, GROUND + 0.1, -3.4) * A(0, side * -0.4, 0), sand:Lerp(BLACK, 0.12), M.Sand, "Oval")
		for line = 0, 1 do
			bar(t, V(side * (7.4 + line), GROUND + 1.36, -2.2 + line * 0.5), V(side * (8.6 + line * 0.6), GROUND + 1.3, 0.8 + line), 0.1, teal, "Neon")
		end
		-- A silent bell on each side.
		local hook = C(side * 9.6, 3.9, -1.2)
		bar(t, V(side * 6.4, 4.2, -1.2), V(side * 10, 4, -1.2), 0.36, rgb(84, 62, 56), M.Wood)
		drum(t, 0.12, 0.7, hook * C(0, -0.2, 0), rgb(70, 62, 66), M.CorrodedMetal)
		t.Move("Swing", bell(t, hook * C(0, -0.4, 0), 2.2, bronze), hook, 0.9, 0.12, side)
	end
	-- A cracked bell, leaning on the sign.
	local top = C(0.6, 14.4, 0.2) * A(0, 0, -0.16)
	bell(t, top, 4.4, bronze)
	crack(t, top * C(0.5, -3.6, -1.86) * A(-0.1, 0, 0), 2.8, teal, 3)
	t.Put(V(6.4, 0.9, 3.6), C(-0.4, 9.65, 0), sand, M.Sand, "Oval")
end

-- Not used by a level now. See SPARE_DAYTIME_DUNES below.
local function bellfall(t: Tool)
	local sand, dark, clay = rgb(232, 190, 122), rgb(196, 146, 84), rgb(190, 92, 58)
	for _, side in { -1, 1 } do
		-- Pillars with worn steps, and a golden bell on an arm.
		t.Put(V(2.8, 1.2, 2.8), C(side * 7.6, GROUND + 0.6, 0), dark)
		for index = 0, 4 do
			t.Put(V(1.9, 2.6, 1.9), C(side * 7.6, -4.7 + index * 2.6, 0), if index % 2 == 0 then sand else dark, M.Limestone, "Round")
		end
		t.Put(V(2.6, 0.7, 2.6), C(side * 7.6, 7.35, 0), clay)
		t.Put(V(1.8, 1.4, 1.8), C(side * 7.6, 8.35, 0) * A(0, PI / 4, 0), sand)
		t.Put(V(0.5, 0.5, 2.6), C(side * 7.6, 5.2, -2), clay, "Flat")
		local hook = C(side * 7.6, 5, -3)
		t.Move("Swing", {
			drum(t, 0.3, 0.7, hook * C(0, -0.3, 0), dark),
			drum(t, 1, 0.6, hook * C(0, -0.9, 0), GOLD, "Metal"),
			drum(t, 1.5, 0.9, hook * C(0, -1.6, 0), GOLD, "Metal"),
			drum(t, 2, 0.35, hook * C(0, -2.2, 0), rgb(255, 225, 130), "Metal"),
			t.Put(V(0.55, 0.55, 0.55), hook * C(0, -2.5, 0), rgb(150, 240, 225), "Neon", "Ball"),
		}, hook, 1.9, 0.28, side * 0.8)
		-- Sand blown against the frame.
		t.Put(V(4, 1.5, 3.4), C(side * 6.8, GROUND + 0.7, -2) * A(0, side * PI / 2, 0), sand, M.Sand, "Oval")
		t.Put(V(3, 1, 3), C(side * 8.4, GROUND + 0.5, -2.4) * A(0, side * PI / 2, 0), rgb(242, 205, 140), M.Sand, "Oval")
	end
	-- A sun behind the sign.
	local sun = C(0, 9.6, 1.3)
	t.Put(V(0.4, 5.4, 5.4), sun * A(0, PI / 2, 0), GOLD, "Metal", "Cylinder")
	local rays = {}
	for index = 1, 12 do
		table.insert(rays, t.Put(V(0.3, if index % 2 == 0 then 2 else 1.3, 0.75), sun * A(0, 0, index / 12 * 2 * PI) * C(0, 3.5, 0) * A(0, PI / 2, 0), rgb(255, 170, 70), "Neon"))
	end
	t.Move("Spin", rays, sun, 0.25)
end

local function shardmoon(t: Tool)
	local rock, colors = rgb(118, 104, 156), { rgb(164, 122, 236), rgb(104, 214, 232), rgb(232, 112, 190) }
	-- Crystals growing out of the frame.
	for index = 0, 13 do
		local high = 1.7 + index * 7 % 5 * 0.55
		local side = if index < 7 then 1 else -1
		local at = rim(side * (0.125 + index % 7 * 0.046), -0.2) * C(0, 0, (index % 3 - 1) * 0.6) * A((index % 3 - 1) * -0.35, 0, index % 2 * 0.5 - 0.25)
		crystal(t, 0.5 + index % 3 * 0.14, high, at * A(0, index, 0), colors[index % 3 + 1])
	end
	for _, side in { -1, 1 } do
		t.Model("Boulder", V(4, 3, 3.6), C(side * 8, GROUND + 0.7, 0) * A(0, side * 0.4, 0), rock)
		t.Model("Boulder", V(2.6, 2.4, 2.4), C(side * 9.8, GROUND + 0.6, -1.6) * A(0, side * 1.9, 0.15), rock:Lerp(WHITE, 0.1))
		crystal(t, 1.1, 4.4, C(side * 8.6, GROUND + 1, 0.4) * A(0.1, side, side * -0.3), colors[2])
		crystal(t, 0.8, 2.8, C(side * 9.4, GROUND + 0.8, -0.4) * A(-0.2, side, side * -0.6), colors[1])
	end
	-- Moon rocks circling the portal.
	for index = 0, 5 do
		local size = 0.9 + index % 3 * 0.4
		local stone = t.Model("Boulder", V(size * 1.2, size, size), C(0, 9.6, 0) * A(index, index * 2, 0), rock:Lerp(WHITE, index % 2 * 0.2))
		t.Move("Orbit", { stone }, C(0, 1, 1.6), 0.32, 10.4, index / 6 * 2 * PI)
	end
	-- A thin moon over the sign.
	local moon = C(0, 12.3, 0.4) * A(0, 0, -0.5)
	for index = 0, 20 do
		local share = index / 20
		local wide = 0.12 + math.sin(share * PI) * 0.95
		t.Put(V(0.62, wide, wide * 0.7), moon * A(0, 0, PI / 2 + 0.55 + share * (2 * PI - 2.4)) * C(0, 2 - wide * 0.3, 0), rgb(236, 206, 134), "Neon", "Oval")
	end
end

local function oddwick(t: Tool)
	local iron, brass, pink = rgb(62, 54, 72), rgb(190, 148, 84), rgb(232, 92, 150)
	-- A clock over the sign that runs backwards.
	local face = C(0, 11.6, 0)
	disc(t, 5, 0.8, face, brass, M.Metal)
	disc(t, 4.5, 0.9, face, iron, M.Slate)
	disc(t, 4.3, 1, face, rgb(238, 224, 192), M.SmoothPlastic)
	for hour = 1, 12 do
		local big = hour % 3 == 0
		t.Put(V(if big then 0.24 else 0.13, if big then 0.6 else 0.4, 0.2), face * A(0, 0, hour / 12 * 2 * PI) * C(0, 1.75, -0.45), iron, "Flat", "Oval")
	end
	t.Move("Spin", { t.Put(V(0.2, 1.9, 0.12), face * C(0, 0.75, -0.6), iron, "Flat", "Oval"), t.Put(V(0.4, 0.55, 0.12), face * C(0, 1.4, -0.6), pink, "Flat", "Oval") }, face, 0.9)
	t.Move("Spin", { t.Put(V(0.3, 1.3, 0.12), face * C(0, 0.5, -0.68), iron, "Flat", "Oval") }, face, 0.2)
	disc(t, 0.5, 0.3, face * C(0, 0, -0.65), brass, M.Metal)
	crack(t, face * C(-0.9, -0.7, -0.52) * A(0, 0, 0.7), 1.8, rgb(120, 104, 96), 2)

	local function gear(at: CFrame, radius: number, teeth: number, color: Color3, speed: number)
		local parts = { disc(t, radius * 2, 0.5, at, color, M.CorrodedMetal), disc(t, radius * 1.5, 0.58, at, color:Lerp(BLACK, 0.3), M.Metal), disc(t, radius * 0.6, 0.7, at, color, M.Metal), disc(t, radius * 0.26, 0.8, at, iron) }
		for tooth = 1, teeth do
			table.insert(parts, t.Put(V(radius * 0.32, radius * 0.4, 0.5), at * A(0, 0, tooth / teeth * 2 * PI) * C(0, radius * 1.1, 0), color, M.CorrodedMetal))
		end
		for spoke = 1, 3 do
			table.insert(parts, t.Put(V(radius * 0.2, radius * 1.6, 0.66), at * A(0, 0, spoke / 3 * PI), color, M.Metal, "Oval"))
		end
		t.Move("Spin", parts, at, speed)
	end
	for _, side in { -1, 1 } do
		gear(C(side * 7.4, -2.6, -0.3), 1.8, 14, brass, side * 0.8)
		gear(C(side * 7.7, 0.95, 0.2), 1.25, 10, rgb(168, 112, 84), side * -1.12)
		-- A crooked lamp post.
		local bend = V(side * 9.5, -0.2, -1)
		bar(t, V(side * 9.9, GROUND, -1), bend, 0.42, iron, M.Metal)
		bar(t, bend, V(side * 8.8, 3, -1), 0.34, iron, M.Metal)
		drum(t, 1.1, 0.6, C(side * 9.9, GROUND + 0.3, -1), iron, M.Metal)
		drum(t, 0.7, 0.25, C(bend), brass, M.Metal)
		local lamp = C(side * 8.75, 3.7, -1) * A(0, 0, side * 0.12)
		t.Put(V(0.95, 1.4, 0.95), lamp, rgb(238, 166, 84), "Neon", "Oval")
		drum(t, 0.9, 0.2, lamp * C(0, -0.65, 0), iron, M.Metal)
		for ring = 0, 3 do
			drum(t, 1.5 - ring * 0.4, 0.22, lamp * C(0, 0.6 + ring * 0.2, 0), iron, M.Metal)
		end
	end
	-- A top hat, tipped over the corner of the sign.
	local hat = C(4.1, 9.95, 0) * A(0, 0, -0.3)
	drum(t, 3.2, 0.2, hat, iron, M.Fabric)
	drum(t, 1.9, 1.3, hat * C(0, 0.7, 0), iron, M.Fabric)
	drum(t, 2.1, 1.2, hat * C(0, 1.8, 0), iron, M.Fabric)
	drum(t, 2, 0.5, hat * C(0, 0.4, 0), rgb(176, 70, 112), M.Fabric)
	-- A little chimney on the other corner.
	t.Put(V(1.3, 2, 1.3), C(-4, 10.4, 0) * A(0, 0, 0.1), rgb(142, 82, 82), M.Brick)
	t.Put(V(1.6, 0.3, 1.6), C(-4.1, 11.4, 0) * A(0, 0, 0.1), rgb(120, 112, 116), M.Slate)
	drum(t, 0.7, 0.8, C(-4.15, 11.9, 0) * A(0, 0, 0.1), rgb(160, 92, 70), M.SmoothPlastic)
	t.Emit(C(-4.2, 12.4, 0), V(0.4, 0.2, 0.4), { Texture = SMOKE, Color = rgb(186, 164, 198), Size = 0.8, Grow = 2.6, Rate = 4, Life = 2.4, Speed = 2, Spread = 12, Fade = 0.55 })
end

local function tidewall(t: Tool)
	local sea, foam = rgb(48, 134, 168), rgb(226, 240, 246)
	local coral = { rgb(224, 116, 112), rgb(232, 160, 100), rgb(204, 104, 156) }
	for _, side in { -1, 1 } do
		-- A frozen wave that curls over the frame.
		local at = C(side * 8.8, GROUND - 0.1, 0.9)
		for index = 0, 17 do
			local thick = 2.7 - index * 0.12
			at *= A(0, 0, side * (if index < 9 then 0.012 else 0.15))
			local water = t.Put(V(thick, 1.5, 3.4 - index * 0.07), at * C(0, 0.5, 0), sea:Lerp(rgb(126, 206, 216), index / 17), M.SmoothPlastic, "Round")
			water.Transparency = 0.12
			if index % 2 == 0 then
				t.Put(V(0.3, 2.6, 0.5), at * C(-side * thick * 0.42, 0.5, (index % 3 - 1) * 0.8), foam, M.SmoothPlastic, "Oval")
			end
			at *= C(0, 1, 0)
		end
		for index = 0, 6 do
			local size = 1.3 - index % 3 * 0.25
			t.Put(V(size, size * 0.85, size), at * C((index % 3 - 1) * 0.4, 0.2 - index % 2 * 0.4, (index - 3) * 0.42), foam, M.SmoothPlastic, "Oval")
		end
		for index = 0, 4 do -- white water at its foot
			t.Put(V(2.2, 0.9, 1.6), C(side * (7.6 + index * 0.7), GROUND + 0.2, if index % 2 == 0 then -1.4 else -0.8), foam, M.SmoothPlastic, "Oval").Transparency = 0.2
		end
		-- Coral at the foot, with round tips.
		for index = 0, 5 do
			local lean = (index - 2.5) * 0.28
			local high = 2.7 - math.abs(index - 2.5) * 0.45
			local color = coral[index % 3 + 1]
			local stem = C(side * 8.2, GROUND + 0.1, -2.8) * A(0, index * 1.1, 0) * A(0, 0, lean)
			t.Put(V(0.42, high, 0.42), stem * C(0, high / 2, 0), color, M.Limestone, "Round")
			local twig = stem * C(0, high * 0.55, 0) * A(0.7, index, 0)
			t.Put(V(0.28, high * 0.45, 0.28), twig * C(0, high * 0.2, 0), color, M.Limestone, "Round")
			t.Put(V(0.4, 0.4, 0.4), twig * C(0, high * 0.42, 0), color:Lerp(WHITE, 0.3), M.Limestone, "Oval")
			t.Put(V(0.62, 0.62, 0.62), stem * C(0, high, 0), color:Lerp(WHITE, 0.3), M.Limestone, "Oval")
		end
	end
	-- A shell with a pearl on the sign.
	local shell = C(0, 9.7, 0.2)
	for index = -4, 4 do
		t.Put(V(1, 3.2 - math.abs(index) * 0.2, 0.7), shell * A(0, 0, index * 0.3) * C(0, 1.5, 0), if index % 2 == 0 then rgb(226, 158, 162) else rgb(240, 206, 196), M.SmoothPlastic, "Oval")
	end
	t.Put(V(2.6, 0.9, 1.4), shell * C(0, 0.2, -0.2), rgb(226, 158, 162), M.SmoothPlastic, "Oval")
	local pearl = t.Put(V(1.3, 1.3, 1.3), shell * C(0, 0.9, -0.7), rgb(232, 238, 240), M.SmoothPlastic, "Oval")
	pearl.Reflectance = 0.2
	t.Emit(C(0, GROUND + 0.5, -1), V(9, 0.4, 2), { Texture = SMOKE, Color = foam, Size = 1.3, Grow = 2, Rate = 7, Life = 1.8, Speed = 1.6, Spread = 40, Fade = 0.6 })
end

local SPARE_LANTERNWOOD: World = {
		Stone = rgb(128, 86, 54), Sign = rgb(74, 128, 58), Floor = rgb(120, 130, 105),
		Water = { rgb(250, 255, 215), rgb(180, 245, 120), rgb(50, 165, 85), rgb(10, 70, 50) }, Glow = rgb(190, 255, 120),
		Air = { Texture = STAR, Color = rgb(255, 230, 120), Color2 = rgb(170, 255, 130), Size = 0.45, Rate = 9, Life = 4, Speed = 1, Spread = 180, Light = 1 },
		Dress = lanternwood,
}
-- Bellfall Dunes by day.
local SPARE_DAYTIME_DUNES: World = {
	Stone = rgb(228, 184, 116), Sign = rgb(186, 88, 54), Floor = rgb(222, 184, 128),
	Water = { rgb(255, 250, 215), rgb(255, 205, 95), rgb(225, 125, 45), rgb(110, 45, 30) }, Glow = rgb(255, 195, 90),
	Air = { Texture = SQUARE, Color = rgb(255, 220, 150), Size = 0.18, Rate = 22, Life = 2.6, Speed = 4, Spread = 60, Pull = V(3, 0.6, 0), Turn = 200 },
	Dress = bellfall,
}
-- Iwagao Village with the three stacked heads.
local SPARE_VILLAGE: World = {
	Stone = rgb(190, 184, 172), Sign = rgb(225, 95, 70), Floor = rgb(205, 180, 140),
	Water = { rgb(255, 255, 235), rgb(130, 230, 235), rgb(40, 155, 220), rgb(20, 60, 140) }, Glow = rgb(255, 215, 110),
	Air = { Texture = SQUARE, Color = rgb(245, 90, 85), Color2 = rgb(255, 205, 85), Size = 0.26, Rate = 10, Life = 4, Speed = 1.6, Spread = 180, Pull = V(0.5, -0.4, 0), Turn = 160 },
	Dress = village,
}
local _ = { SPARE_LANTERNWOOD, SPARE_DAYTIME_DUNES, SPARE_VILLAGE }

-- In the same order as Config.Levels.
local WORLDS: { World } = {
	{
		Stone = rgb(190, 184, 172), Sign = rgb(225, 95, 70), Floor = rgb(205, 180, 140),
		Water = { rgb(255, 255, 235), rgb(130, 230, 235), rgb(40, 155, 220), rgb(20, 60, 140) }, Glow = rgb(255, 215, 110),
		Air = { Texture = SQUARE, Color = rgb(245, 90, 85), Color2 = rgb(255, 205, 85), Size = 0.26, Rate = 10, Life = 4, Speed = 1.6, Spread = 180, Pull = V(0.5, -0.4, 0), Turn = 160 },
		Dress = iwagao,
	},
	{
		Stone = rgb(120, 82, 74), Sign = rgb(74, 42, 98), Floor = rgb(104, 72, 122),
		Water = { rgb(215, 255, 245), rgb(90, 240, 215), rgb(85, 70, 190), rgb(26, 12, 58) }, Glow = rgb(90, 245, 220),
		Air = { Texture = GLOW, Color = rgb(90, 245, 220), Color2 = rgb(180, 140, 255), Size = 0.7, Grow = 0.4, Rate = 5, Life = 5, Speed = 0.9, Spread = 40, Pull = V(0, 0.2, 0), Light = 1, Fade = 0.2 },
		Dress = midnight,
	},
	{
		Stone = rgb(104, 86, 156), Sign = rgb(62, 46, 116), Floor = rgb(128, 116, 165),
		Water = { rgb(255, 240, 255), rgb(225, 150, 255), rgb(125, 70, 225), rgb(35, 15, 90) }, Glow = rgb(200, 130, 255),
		Air = { Texture = STAR, Color = rgb(255, 200, 255), Color2 = rgb(130, 225, 255), Size = 0.7, Grow = 0, Rate = 12, Life = 3, Speed = 0.8, Spread = 180, Light = 1, Turn = 90 },
		Dress = shardmoon,
	},
	{
		Stone = rgb(88, 64, 112), Sign = rgb(120, 44, 92), Floor = rgb(92, 82, 108),
		Water = { rgb(255, 240, 200), rgb(255, 125, 185), rgb(135, 45, 150), rgb(28, 14, 58) }, Glow = rgb(255, 120, 185),
		Air = { Texture = STAR, Color = rgb(255, 215, 120), Color2 = rgb(255, 100, 170), Size = 0.55, Grow = 0, Rate = 10, Life = 2.4, Speed = 2.2, Spread = 180, Light = 1, Turn = 160 },
		Dress = oddwick,
	},
	{
		Stone = rgb(245, 138, 124), Sign = rgb(36, 82, 140), Floor = rgb(205, 200, 180),
		Water = { rgb(245, 255, 255), rgb(130, 240, 250), rgb(30, 150, 215), rgb(10, 45, 110) }, Glow = rgb(120, 235, 255),
		Air = { Texture = TEXTURES .. "forcefield_glow_main.dds", Color = rgb(215, 250, 255), Size = 0.5, Grow = 1.5, Rate = 9, Life = 3.4, Speed = 1.8, Spread = 25, Pull = V(0, 0.8, 0), Light = 0.6 },
		Dress = tidewall,
	},
}

type Portal = {
	Marker: BasePart,
	Side: number, -- 1 to 4 on the great portal in town, or 0 on the ones at home
	Scale: number,
	Folder: Folder,
	Movers: { Mover },
	Busy: { [ParticleEmitter]: number }, -- faster while the prompt is held, with the normal rate
	Burst: { ParticleEmitter },
	Fires: { { Fire: PortalKit.Fire, At: CFrame, Size: Vector3, Phase: number } },
	Lamp: PointLight?,
	Level: number,
	Clock: number,
	Boost: number,
	Held: boolean,
	Links: { RBXScriptConnection },
}
local portals: { [BasePart]: Portal } = {}

local home = Instance.new("Folder")
home.Name = "PortalLooks"
home.Parent = Workspace

local function makeEmitter(parent: Instance, look: Look): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	local clear = look.Fade or 0.1
	emitter.Texture = look.Texture
	emitter.Color = ColorSequence.new(look.Color, look.Color2 or look.Color)
	emitter.Size = NumberSequence.new(look.Size, look.Size * (look.Grow or 1))
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, clear),
		NumberSequenceKeypoint.new(0.7, clear),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Lifetime = NumberRange.new(look.Life * 0.7, look.Life)
	emitter.Rate = look.Rate
	emitter.Speed = NumberRange.new((look.Speed or 0.01) * 0.6, look.Speed or 0.01)
	emitter.SpreadAngle = Vector2.one * math.min(look.Spread or 0, 180)
	emitter.Acceleration = look.Pull or Vector3.zero
	emitter.LightEmission = look.Light or 0
	emitter.LightInfluence = if (look.Light or 0) > 0 then 0 else 1
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-(look.Turn or 0), look.Turn or 0)
	emitter.Parent = parent
	return emitter
end

-- The colours of the frame: two that glow and two of stone.
local function getDark(world: World): (Color3, Color3, Color3, Color3)
	local violet = rgb(112, 38, 235) -- neon looks much brighter than its colour
	local stone = rgb(74, 64, 96):Lerp(world.Stone, 0.12)
	return violet, violet:Lerp(world.Glow, 0.06), stone, stone:Lerp(BLACK, 0.3)
end

-- An old iron lantern that swings on a chain.
local function addLantern(t: Tool, world: World, hook: CFrame, scale: number, phase: number)
	local iron = rgb(70, 66, 76)
	local lantern = {}
	local function round(wide: number, high: number, y: number, color: Color3, kind: Kind)
		table.insert(lantern, drum(t, wide * scale, high * scale, hook * C(0, y * scale, 0), color, kind))
	end
	for link = 0, 3 do
		table.insert(lantern, t.Put((if link % 2 == 0 then V(0.24, 0.4, 0.08) else V(0.08, 0.4, 0.24)) * scale, hook * C(0, (-0.15 - link * 0.28) * scale, 0), iron, M.CorrodedMetal, "Oval"))
	end
	for ring = 0, 3 do -- a pointed roof
		round(0.35 + ring * 0.32, 0.16, -1.2 - ring * 0.13, iron, M.CorrodedMetal)
	end
	table.insert(lantern, t.Put(V(0.8, 1.15, 0.8) * scale, hook * C(0, -2.2 * scale, 0), world.Glow, "Neon", "Oval"))
	for post = 0, 3 do
		table.insert(lantern, drum(t, 0.1 * scale, 1.15 * scale, hook * A(0, post * PI / 2 + PI / 4, 0) * C(0, -2.2 * scale, 0.5 * scale), iron, M.CorrodedMetal))
	end
	round(1.2, 0.16, -2.8, iron, M.CorrodedMetal)
	round(0.7, 0.2, -2.95, iron, M.CorrodedMetal)
	t.Move("Swing", lantern, hook, 1.4, 0.09, phase)
end

-- A magic fire in a stone bowl.
local function addFire(t: Tool, world: World, fire: CFrame, scale: number)
	local violet, _, stone, dark = getDark(world)
	if PortalKit.isHere() then
		t.Burn(fire, scale)
		t.Emit(fire * C(0, 3 * scale, 0), V(1, 0.4, 1) * scale, { Texture = STAR, Color = violet, Color2 = world.Glow, Size = 0.35 * scale, Grow = 0.2, Rate = 5, Life = 1.5, Speed = 3 * scale, Spread = 14, Light = 1 })
		return
	end
	for index, ring in { V(2, 0.35, 0.17), V(1.2, 0.3, 0.45), V(0.8, 0.9, 1), V(1.2, 0.25, 1.5), V(1.8, 0.3, 1.72), V(2.2, 0.35, 2) } do
		drum(t, ring.X * scale, ring.Y * scale, fire * C(0, ring.Z * scale, 0), if index % 2 == 0 then stone else dark, M.Slate)
	end
	drum(t, 1.8 * scale, 0.1, fire * C(0, 2.2 * scale, 0), rgb(40, 30, 50), M.Slate) -- ash
	for index, flame in { V(0, 1.5, 0), V(0.4, 0.95, 0.2), V(-0.4, 1.1, -0.15), V(0.1, 0.8, -0.45), V(-0.1, 0.9, 0.42) } do
		local color = if index == 1 then rgb(205, 120, 255) elseif index % 2 == 0 then violet else world.Glow
		local at = fire * C(V(flame.X, 2.1 + flame.Y / 2, flame.Z) * scale)
		t.Move("Bob", { t.Put(V(0.55, flame.Y * 1.2, 0.55) * scale, at, color, "Neon", "Oval") }, at, 5 + index, 0.16 * scale, index * 1.3)
	end
	t.Emit(fire * C(0, 2.7 * scale, 0), V(1, 0.4, 1) * scale, { Texture = TEXTURES .. "fire_main.dds", Color = violet, Color2 = world.Glow, Size = 1.7 * scale, Grow = 0.3, Rate = 12, Life = 0.8, Speed = 3 * scale, Spread = 8, Light = 1, Fade = 0.2, Turn = 40 })
	t.Emit(fire * C(0, 3 * scale, 0), V(1, 0.4, 1), { Texture = STAR, Color = violet, Color2 = world.Glow, Size = 0.35 * scale, Grow = 0.2, Rate = 5, Life = 1.5, Speed = 3 * scale, Spread = 14, Light = 1 })
end

-- What every portal at home has: columns that glow through their cracks, with lanterns, fires
-- and stones that have come loose. Town/IslandPortal builds the columns.
local function addFrame(t: Tool, world: World)
	local violet, light, stone, dark = getDark(world)
	local iron = rgb(70, 66, 76)
	for _, side in { -1, 1 } do
		for _, face in { 0, PI } do
			local front = A(0, face, 0) * C(side * (HALF_WIDE - BLOCK / 2), 0, -FRONT - 0.01)
			if PortalKit.isHere() then -- the models have signs that glow in the stone
				break
			end
			crack(t, front * C(0.1, -2.6, 0), 3.6, light, side + 3)
			crack(t, front * C(-0.1, 2.9, 0), 2.6, light, side + 6)
			-- A glowing sign in a ring of stone.
			disc(t, 1.5, 0.3, front * C(0, 0.4, 0), dark, M.Slate)
			disc(t, 1.15, 0.36, front * C(0, 0.4, 0), world.Glow:Lerp(violet, 0.35), "Neon")
			disc(t, 0.85, 0.42, front * C(0, 0.4, 0), dark, M.Slate)
			t.Put(V(0.3, 0.62, 0.5), front * C(0, 0.4, 0), world.Glow:Lerp(violet, 0.35), "Neon", "Oval")
		end
		-- Cracks down the outside, and lines of light inside the gateway.
		if not PortalKit.isHere() then
			crack(t, C(side * (HALF_WIDE - 0.02), -1, -1.8) * A(0, side * -PI / 2, 0), 5, light, side + 9)
			crack(t, C(side * (HALF_WIDE - 0.02), 2, 1.8) * A(0, side * -PI / 2, 0), 4, light, side + 11)
			for _, z in { -2, 2 } do
				bar(t, V(side * (HALF_WIDE - BLOCK), -5.3, z), V(side * (HALF_WIDE - BLOCK), 5.3, z), 0.16, light, "Neon")
			end
		end
		-- A lantern on a chain, in front of each side.
		bar(t, V(side * 4.5, 4.6, -2.4), V(side * 4.5, 4.7, -4.4), 0.22, iron, M.CorrodedMetal)
		bar(t, V(side * 4.5, 3.5, -2.6), V(side * 4.5, 4.6, -3.7), 0.16, iron, M.CorrodedMetal)
		t.Put(V(0.4, 0.4, 0.4), C(side * 4.5, 4.7, -4.5), iron, M.CorrodedMetal, "Oval")
		addLantern(t, world, C(side * 4.5, 4.6, -4.2), 1, side)
		addFire(t, world, C(side * 5.6, GROUND + 0.4, -5.9), 1)
		-- Stones that have come loose and float away.
		for index, spot in { V(6.9, 6.6, 0.2), V(8.3, 8.6, -0.5), V(6.7, 10.2, 2.2), V(9, 11.4, 1.4), V(7.4, 7.4, -3), V(6.2, 11.6, -2.4) } do
			local size = 1.5 - index * 0.14
			local at = C(side * spot.X, spot.Y + side * 0.3, spot.Z) * A(index * 0.4, index * 0.9 + side, 0.3)
			t.Move("Bob", { t.Model("Boulder", V(size * 1.2, size, size), at, if index % 2 == 0 then stone else dark) }, at, 1.1 + index * 0.15, 0.35, index * 1.7 + side)
		end
	end
end

-- The moving parts of the great portal in town. Each side adds its own share, and the first one
-- adds what is on the roof.
local function addGrand(t: Tool, world: World, face: number)
	local violet, light, stone, dark = getDark(world)
	for _, side in { -1, 1 } do
		addFire(t, world, C(side * 6.4, GRAND_GROUND, -9.4), 1.5)
		addLantern(t, world, C(side * 3.6, 8.5, -3.4), 1.3, side + face)
		-- Cracks that glow, up the columns.
		if not PortalKit.isHere() then
			crack(t, C(side * 6 - 0.2, -1.5, GRAND_FRONT - 0.28), 5.6, light, side + face)
			crack(t, C(side * 6 + 0.3, 5, GRAND_FRONT - 0.24), 3, light, side + face + 5)
		end
	end
	if face ~= 1 then
		return
	end
	-- A great crystal that turns above the roof, inside two rings of small ones.
	local middle = C(0, GRAND_TOP + 5.5, GRAND_BACK)
	local color = world.Glow:Lerp(violet, 0.5)
	local heart = { t.Put(V(1.5, 5, 1.5), middle, violet, "Neon", "Oval") }
	for turn = 0, 2 do
		local slab = middle * A(0, turn * PI / 3, 0)
		table.insert(heart, t.Put(V(3, 2.4, 1.73), slab, color, "Glass"))
		for _, up in { 0, PI } do
			for _, flip in { 0, PI } do
				table.insert(heart, t.Put(V(1.73, 2.6, 1.5), slab * A(up, 0, 0) * A(0, PI / 2 + flip, 0) * C(0, 2.5, -0.75), color:Lerp(WHITE, 0.15), "Glass", "Wedge"))
			end
		end
	end
	t.Move("Turn", heart, middle, 0.6)
	for ring = 0, 1 do
		local parts = {}
		for index = 1, 12 do
			local size = if ring == 0 then 0.8 else 0.5
			local at = middle * A(0, index / 12 * 2 * PI, 0) * C(0, 0, 4.6 + ring * 1.5) * A(0, 0, index)
			table.insert(parts, t.Put(V(size * 0.7, size * 1.5, size * 0.7), at, if index % 3 == 0 then world.Glow elseif index % 3 == 1 then rgb(196, 154, 82) else stone, if index % 3 == 0 then "Neon" else "Flat", "Oval"))
		end
		t.Move("Turn", parts, middle * A(0.35 - ring * 0.7, 0, 0), if ring == 0 then 0.7 else -0.45)
	end
	-- Broken stones that circle the whole building.
	for index = 0, 9 do
		local size = 1.4 + index % 3 * 0.6
		local center = C(0, 15 + index % 4 * 3, GRAND_BACK) -- above the swirls
		local at = center * A(0, index / 10 * 2 * PI, 0) * C(0, 0, 17 + index % 3) * A(index, index * 2, 0)
		t.Move("Turn", { t.Model("Boulder", V(size * 1.2, size, size), at, if index % 2 == 0 then stone else dark) }, center, 0.12)
	end
end

-- What every portal has, in the colours of its world.
local function addMagic(portal: Portal, t: Tool, world: World)
	local glow, foam = world.Glow, world.Water[1]
	local grand = portal.Side > 0
	local scale = portal.Scale
	local front = if grand then GRAND_FRONT else -FRONT
	if grand then
		addGrand(t, world, portal.Side)
	else
		addFrame(t, world)
	end
	-- Sparks of light that run around the opening, and the other way around the outside.
	for index = 0, 11 do
		t.Move("Lap", { t.Put(V(if index % 3 == 0 then 1.1 else 0.45, 0.2, 0.2), C(), if index % 3 == 0 then foam else glow, "Neon", "Oval") }, C(0, 0, front), -0.045, -BLOCK - 0.05, index / 12)
	end
	-- Comets racing around the outside.
	for index = 0, 2 do
		local comet = t.Put(V(0.4, 0.4, 0.4), C(0, HALF_HIGH, -FRONT - 0.6), foam, "Neon", "Oval")
		local low, high = Instance.new("Attachment"), Instance.new("Attachment")
		low.Position, high.Position = V(0, -0.22, 0), V(0, 0.22, 0)
		low.Parent, high.Parent = comet, comet
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = low, high
		trail.Lifetime = 0.55
		trail.LightEmission = 1
		trail.LightInfluence = 0
		trail.FaceCamera = true
		trail.Color = ColorSequence.new(foam, glow)
		trail.Transparency = NumberSequence.new(0.1, 1)
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Parent = comet
		t.Move("Lap", { comet }, C(0, 0, front - 0.6), 0.16, if grand then -BLOCK + 0.3 else -0.1, index / 3)
	end
	-- A soft glow behind the frame.
	if portal.Side <= 1 then
		t.Emit(C(0, if grand then GRAND_TOP + 4 else 0, if grand then GRAND_BACK else 3.4), Vector3.zero, { Texture = GLOW, Color = glow, Size = 19, Grow = 1.15, Rate = 0.8, Life = 3, Turn = 25, Light = 1, Fade = 0.72 })
	end
	-- Sparks pulled into the swirl.
	local pull = t.Emit(C(0, 0, front - 0.7), V(9, 12, 6) * scale, { Texture = STAR, Color = rgb(225, 150, 255), Color2 = glow, Size = 0.38, Grow = 0.2, Rate = 16, Life = 1.1, Speed = 5, Light = 1 })
	pull.Shape = Enum.ParticleEmitterShape.Sphere
	pull.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	portal.Busy[pull] = pull.Rate
	-- Rings of light spreading over the ground in front.
	local pulse = t.Emit(if grand then C(0, GRAND_GROUND + 0.5, -10) else C(0, GROUND + 0.15, -8), Vector3.zero, { Texture = WAVE, Color = glow, Size = 1.5, Grow = 5, Rate = 0.7, Life = 1.8, Light = 1, Fade = 0.35 })
	pulse.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	portal.Busy[pulse] = pulse.Rate
	local air = t.Emit(C(0, 0.5, -1), V(17, 15, 9) * scale, world.Air)
	portal.Busy[air] = air.Rate
	-- Only when someone goes through.
	local burst = t.Emit(C(0, 0, -1), V(6, 10, 0.5), { Texture = STAR, Color = foam, Color2 = glow, Size = 1, Grow = 0, Rate = 0, Life = 0.9, Speed = 20, Spread = 180, Light = 1 })
	local flash = t.Emit(C(0, 0, -1), Vector3.zero, { Texture = WAVE, Color = foam, Color2 = glow, Size = 3, Grow = 6, Rate = 0, Life = 0.6, Light = 1 })
	portal.Burst = { burst, flash }
end

-- Colours what the server and Portals built. They can arrive one by one.
local function paint(portal: Portal, item: Instance)
	local world = WORLDS[portal.Level]
	if item:IsA("SurfaceGui") and item.Parent == portal.Marker then
		-- Always purple, and closer to the world's own colours in the bright parts.
		local foam, bright, middle, deep = world.Water[1], world.Water[2], world.Water[3], world.Water[4]
		item:SetAttribute("Shade1", rgb(38, 10, 84):Lerp(deep, 0.3))
		item:SetAttribute("Shade2", rgb(74, 22, 150):Lerp(middle, 0.12))
		item:SetAttribute("Shade3", rgb(116, 40, 214):Lerp(middle, 0.15))
		item:SetAttribute("Shade4", rgb(162, 72, 250):Lerp(bright, 0.12))
		item:SetAttribute("Shade5", rgb(206, 130, 255):Lerp(bright, 0.45))
		item:SetAttribute("Shade6", foam)
		item.MaxDistance = if Settings.get("LowGraphics") then 60 else 600
	elseif item:IsA("PointLight") and item.Parent == portal.Marker then
		item.Color = rgb(170, 80, 255):Lerp(world.Glow, 0.35)
		portal.Lamp = item
	elseif item:IsA("BasePart") then
		if item.Name == "FrameBlock" then
			local at = portal.Marker.CFrame:PointToObjectSpace(item.Position)
			local light = (math.round((at.X + HALF_WIDE) / BLOCK + 0.5) + math.round((at.Y + HALF_HIGH) / BLOCK + 0.5)) % 2 == 1
			item.Color = (if light then rgb(86, 74, 108) else rgb(70, 60, 90)):Lerp(world.Stone, 0.12)
		elseif item.Name == "Top" or item.Name == "WorldSign" then
			item.Color = world.Sign
		elseif portal.Side == 0 and (item.Name == "Base" or item.Name == "Step") then
			item.Color = world.Floor
		elseif item.Name == "WorldBanner" then
			PortalKit.paint(item, world.Sign:Lerp(world.Glow, 0.15))
		elseif item.Name == "Frame" then
			PortalKit.light(item, rgb(160, 70, 255):Lerp(world.Glow, 0.25))
		elseif item.Name == "WorldGlow" then
			item.Color = rgb(112, 38, 235):Lerp(world.Glow, 0.35)
		elseif item.Name == "Water" then
			item.Color = rgb(38, 10, 84):Lerp(world.Water[4], 0.3)
		end
	end
end

-- A place on a circle, turn radians round from the top.
local function orbit(turn: number, radius: number): CFrame
	return C(math.sin(turn) * radius, math.cos(turn) * radius, 0) * A(0, 0, -turn)
end

local function dress(portal: Portal, level: number)
	if not WORLDS[level] or portal.Level == level then
		return
	end
	portal.Level = level
	portal.Folder:ClearAllChildren()
	table.clear(portal.Movers)
	table.clear(portal.Busy)
	table.clear(portal.Fires)
	local world = WORLDS[level]
	local base = portal.Marker.CFrame

	local function make(size: Vector3, at: CFrame, color: Color3, class: string): BasePart
		local part = Instance.new(class) :: BasePart
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.Size = size
		part.CFrame = base * at
		part.Color = color
		return part
	end
	local t: Tool = {
		Put = function(size, at, color, kind, shape)
			local part = make(size, at, color, if shape == "Wedge" then "WedgePart" else "Part")
			if shape == "Cylinder" or shape == "Ball" then
				(part :: Part).Shape = (Enum.PartType :: any)[shape]
			elseif shape == "Round" then
				Surfaces.round(part)
			elseif shape == "Oval" then
				Surfaces.oval(part)
			end
			if kind == "Neon" then
				Surfaces.glow(part)
			else
				Surfaces.apply(part, if kind == "Glass" then M.Glass elseif typeof(kind) == "EnumItem" then kind :: Enum.Material else nil)
			end
			if kind == "Glass" then
				part.Transparency = 0.25
			end
			part.CastShadow = kind ~= "Neon" and kind ~= "Flat" and math.max(size.X, size.Y, size.Z) > 1
			part.Parent = portal.Folder
			return part
		end,
		Model = function(name, size, at, color)
			local part = make(size, at, color, "Part")
			Surfaces.apply(part, M.Slate)
			Models.dress(part, name, color)
			part.CastShadow = size.Magnitude > 2
			part.Parent = portal.Folder
			return part
		end,
		Move = function(kind, parts, pivot, speed, amount, phase)
			for _, part in parts do
				if kind == "Orbit" then -- already in its place, so its trail doesn't jump
					part.CFrame = base * pivot * orbit(phase or 0, amount or 0)
				elseif kind == "Lap" then
					part.CFrame = base * pivot * lap(phase or 0, amount or 0, portal.Scale)
				end
				local rest = pivot:Inverse() * base:ToObjectSpace(part.CFrame)
				table.insert(portal.Movers, { Part = part, Rest = rest, Pivot = pivot, Scale = portal.Scale, Kind = kind, Speed = speed, Amount = amount or 0, Phase = phase or 0 })
			end
		end,
		Emit = function(at, size, look)
			local area = Instance.new("Part")
			area.Name = "EffectArea"
			area.Anchored = true
			area.CanCollide, area.CanTouch, area.CanQuery = false, false, false
			area.CastShadow = false
			area.Transparency = 1
			area.Size = if size == Vector3.zero then Vector3.one * 0.2 else size
			area.CFrame = base * at
			area.Parent = portal.Folder
			local parent: Instance = area
			if size == Vector3.zero then -- from one point
				parent = Instance.new("Attachment")
				parent.Parent = area
			end
			local emitter = makeEmitter(parent, look)
			if size ~= Vector3.zero then
				emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
			end
			return emitter
		end,
		Burn = function(at, scale)
			local size = Vector3.one * scale * 2
			local bowl = PortalKit.put(portal.Folder, "Brazier", base * at, size)
			PortalKit.light(bowl, world.Glow)
			local fire = PortalKit.createFire(portal.Folder)
			local place, high = base * at * C(0, size.Y * 0.8, 0), size * V(1, 0.75, 1)
			local phase = #portal.Fires * 0.37 -- so that they don't all move together
			table.insert(portal.Fires, { Fire = fire, At = place, Size = high, Phase = phase })
			PortalKit.burn(fire, place, high, phase)
		end,
	}
	if portal.Side == 0 then -- the great portal only takes the world's colours
		world.Dress(t)
	end
	addMagic(portal, t, world)
	local model = portal.Marker.Parent
	if model then
		for _, item in model:GetDescendants() do
			paint(portal, item)
		end
	end
end

local function add(marker: Instance)
	if not marker:IsA("BasePart") or portals[marker] or not marker:IsDescendantOf(Workspace) then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "Portal"
	folder.Parent = home
	local side = marker:GetAttribute("Grand")
	local portal: Portal =
		{ Marker = marker, Side = if type(side) == "number" then side else 0, Scale = if side then GRAND_SCALE else 1, Folder = folder, Movers = {}, Busy = {}, Burst = {}, Fires = {}, Lamp = nil, Level = 0, Clock = 0, Boost = 0, Held = false, Links = {} }
	portals[marker] = portal

	-- An island has a Level. The portal in Town follows the player's own level.
	local model = marker.Parent :: Instance
	local island = model.Parent :: Instance
	local source, name = player :: Instance, "PlayLevel"
	if string.match(island.Name, "^Island%d+$") then
		source, name = island, "Level"
	end
	local function update()
		local level = source:GetAttribute(name)
		dress(portal, if type(level) == "number" then level else 1)
	end
	table.insert(portal.Links, source:GetAttributeChangedSignal(name):Connect(update))
	table.insert(portal.Links, model.DescendantAdded:Connect(function(item)
		if portal.Level > 0 then
			paint(portal, item)
		end
	end))
	update()
end

local function remove(marker: Instance)
	local portal = portals[marker :: BasePart]
	if portal then
		for _, link in portal.Links do
			link:Disconnect()
		end
		portal.Folder:Destroy()
		portals[marker :: BasePart] = nil
	end
end

CollectionService:GetInstanceAddedSignal("PortalSurface"):Connect(add)
CollectionService:GetInstanceRemovedSignal("PortalSurface"):Connect(remove)
for _, marker in CollectionService:GetTagged("PortalSurface") do
	add(marker)
end

local function find(prompt: ProximityPrompt): Portal?
	local marker = prompt:FindFirstAncestorWhichIsA("BasePart")
	return if marker then portals[marker] else nil
end

local function setHeld(prompt: ProximityPrompt, held: boolean)
	local portal = find(prompt)
	if portal then
		portal.Held = held
		for emitter, rate in portal.Busy do
			emitter.Rate = if held then rate * HOLD_BOOST else rate
		end
	end
end
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	setHeld(prompt, true)
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	setHeld(prompt, false)
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local portal = find(prompt)
	if portal and portal.Burst[2] and not Settings.get("LowGraphics") then
		portal.Burst[1]:Emit(45)
		portal.Burst[2]:Emit(2)
	end
end)

Settings.onChanged("LowGraphics", function()
	for _, portal in portals do
		for _, item in portal.Marker:GetChildren() do
			paint(portal, item)
		end
	end
end)

RunService.RenderStepped:Connect(function(deltaTime: number)
	local camera = Workspace.CurrentCamera
	if not camera or Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled then
		return
	end
	local eye = camera.CFrame.Position
	local parts: { BasePart }, places: { CFrame } = {}, {}
	local now = Workspace:GetServerTimeNow() % 1000
	for marker, portal in portals do
		local far = (marker.Position - eye).Magnitude
		if far > FIRE_DISTANCE then
			continue
		end
		for _, item in portal.Fires do
			PortalKit.burn(item.Fire, item.At, item.Size, now + item.Phase)
		end
		if far > DRAW_DISTANCE then
			continue
		end
		portal.Boost += ((if portal.Held then 1 else 0) - portal.Boost) * (1 - math.exp(-4 * deltaTime))
		portal.Clock += deltaTime * (1 + (HOLD_BOOST - 1) * portal.Boost)
		if portal.Lamp then
			portal.Lamp.Brightness = 1 + math.sin(portal.Clock * 2) * 0.2 + portal.Boost * 2
		end
		local base = marker.CFrame
		for _, mover in portal.Movers do
			local turn = portal.Clock * mover.Speed + mover.Phase
			local place
			if mover.Kind == "Orbit" then
				place = orbit(turn, mover.Amount)
			elseif mover.Kind == "Lap" then
				place = lap(turn, mover.Amount, mover.Scale)
			elseif mover.Kind == "Turn" then
				place = CFrame.Angles(0, turn % (2 * PI), 0) * mover.Rest
			elseif mover.Kind == "Bob" then
				place = CFrame.new(0, math.sin(turn) * mover.Amount, 0) * mover.Rest
			elseif mover.Kind == "Swing" then
				place = CFrame.Angles(0, 0, math.sin(turn) * mover.Amount) * mover.Rest
			else
				place = CFrame.Angles(0, 0, turn % (2 * PI)) * mover.Rest
			end
			table.insert(parts, mover.Part)
			table.insert(places, base * mover.Pivot * place)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
