--!strict
-- Makes every portal look like the world of its island's level: the colours of the ring and the
-- whirlpool, the pieces around it, and its effects. The portal in Town matches the level the
-- player is on. For show only. Town builds the portals and does the teleporting, and Portals
-- paints the whirlpool.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Studs = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Studs"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local WHITE = Color3.new(1, 1, 1)
local GOLD = rgb(255, 200, 70)
local TEXTURES = "rbxasset://textures/particles/"
local STAR, SQUARE, SMOKE = TEXTURES .. "sparkles_main.dds", TEXTURES .. "SquareParticle.png", TEXTURES .. "smoke_main.dds"
local WAVE, GLOW = TEXTURES .. "explosion01_shockwave_main.dds", TEXTURES .. "explosion01_implosion_main.dds"
local DRAW_DISTANCE = 130 -- studs. Farther ones stand still.
local HOLD_BOOST = 4 -- how much faster everything goes while the prompt is held

local player = Players.LocalPlayer

type Look = { Texture: string, Color: Color3, Color2: Color3?, Size: number, Grow: number?, Rate: number, Life: number, Speed: number?, Spread: number?, Pull: Vector3?, Light: number?, Fade: number?, Turn: number? }

-- Moves around a point of the portal. Spin turns forever, Swing goes back and forth, and Orbit
-- circles the ring.
type Mover = { Part: BasePart, Rest: CFrame, Pivot: CFrame, Kind: string, Speed: number, Amount: number, Phase: number }

-- The portal's middle is at 0, its front faces -Z, the ground is at -5.9 and the ring's outside
-- is 5.7 away. The sign on top is 10.5 wide, from 5.5 up to 7.9.
type Tool = {
	Put: (size: Vector3, at: CFrame, color: Color3, kind: string?, shape: string?) -> BasePart,
	Move: (kind: string, parts: { BasePart }, pivot: CFrame, speed: number, amount: number?, phase: number?) -> (),
	Emit: (at: CFrame, size: Vector3, look: Look) -> ParticleEmitter,
}

type World = {
	Stones: { Color3 }, -- the ring, taking turns
	Sign: Color3,
	Floor: Color3,
	Water: { Color3 }, -- foam, bright, middle, deep
	Glow: Color3,
	Air: Look, -- drifts around the portal
	Dress: (t: Tool) -> (),
}

-- A round plate facing the front.
local function disc(t: Tool, diameter: number, thick: number, at: CFrame, color: Color3, kind: string?): BasePart
	return t.Put(V(thick, diameter, diameter), at * A(0, PI / 2, 0), color, kind or "Flat", "Cylinder")
end

-- A round pillar standing up.
local function drum(t: Tool, diameter: number, high: number, at: CFrame, color: Color3, kind: string?): BasePart
	return t.Put(V(high, diameter, diameter), at * A(0, 0, PI / 2), color, kind or "Flat", "Cylinder")
end

local function village(t: Tool)
	local wood, plank, rope = rgb(150, 98, 60), rgb(208, 158, 100), rgb(225, 195, 140)
	local cloth = { rgb(245, 90, 85), rgb(255, 200, 70), rgb(60, 185, 200) }
	local rock, dark = rgb(172, 168, 160), rgb(92, 88, 92)
	for _, side in { -1, 1 } do
		-- Scaffolding on each side, with a pennant on top.
		for _, z in { -0.9, 0.9 } do
			t.Put(V(0.6, 14, 0.6), C(side * 7.4, 1, z), wood)
		end
		for level = 0, 2 do
			t.Put(V(2.2, 0.4, 3), C(side * 7.6, -3.4 + level * 4, 0), plank)
			t.Put(V(0.35, 4.3, 0.35), C(side * 7.4, -1.4 + level * 4, -1) * A(level % 2 * 0.9 - 0.45, 0, 0), wood, "Flat")
		end
		local pole = C(side * 7.4, 8, -0.9)
		t.Put(V(0.25, 4, 0.25), pole * C(0, 1.6, 0), wood, "Flat")
		t.Move("Swing", { t.Put(V(2.4, 1.5, 0.15), pole * C(side * 1.3, 2.7, 0), cloth[1], "Flat") }, pole * C(0, 2.7, 0), 2.6, 0.12, side)
		-- Crates at the foot, and a hanging one.
		t.Put(V(2, 2, 2), C(side * 7.8, -4.9, -2.7) * A(0, side * 0.3, 0), plank)
		t.Put(V(1.4, 1.4, 1.4), C(side * 7.6, -3.2, -2.6) * A(0, side * -0.4, 0), wood)
		local hook = C(side * 8.9, 3.6, -1.8)
		t.Move("Swing", {
			t.Put(V(0.12, 2, 0.12), hook * C(0, -1, 0), rope, "Flat"),
			t.Put(V(1.2, 1.2, 1.2), hook * C(0, -2.5, 0), cloth[3]),
		}, hook, 1.5, 0.2, side)
		-- Flags along the ring.
		for index = 0, 4 do
			local turn = side * (0.7 + index * 0.32)
			t.Put(V(0.9, 1.1, 0.12), C(math.sin(turn) * 5.4, math.cos(turn) * 5.4, -1.25) * A(0, 0, -turn), cloth[index % 3 + 1], "Flat")
		end
	end
	-- Three small stone heads on the sign, ready to topple.
	local at = C(0, 8.9, 0)
	for index = 0, 2 do
		local size = 2.9 - index * 0.5
		at *= A(0, 0, if index % 2 == 0 then 0.1 else -0.2)
		t.Put(V(size * 1.15, size, size), at, rock:Lerp(WHITE, index * 0.12))
		t.Put(V(size * 0.2, size * 0.24, 0.3), at * C(0, 0, -size / 2 - 0.1), rgb(205, 200, 190), "Flat")
		for _, side in { -1, 1 } do
			t.Put(V(size * 0.13, size * 0.2, 0.1), at * C(side * size * 0.26, size * 0.14, -size / 2 - 0.02), dark, "Flat")
			t.Put(V(size * 0.24, size * 0.09, 0.1), at * C(side * size * 0.17, -size * 0.27, -size / 2 - 0.02) * A(0, 0, side * 0.45), dark, "Flat")
		end
		at *= C(0, size * 0.93, 0)
	end
	t.Put(V(1.9, 0.35, 1.9), at * C(0, -0.8, 0), rgb(105, 190, 80))
end

-- Not used by a level now. It is kept with the Lanternwood course, which is ready for another
-- level: see SPARE_LANTERNWOOD below.
local function lanternwood(t: Tool)
	local bark, leaf, leaf2 = rgb(112, 74, 48), rgb(86, 165, 70), rgb(140, 200, 80)
	for _, side in { -1, 1 } do
		-- A crooked trunk on each side, with roots and a crown of leaves.
		for index = 0, 3 do
			t.Put(V(1.9 - index * 0.2, 3.2, 1.9 - index * 0.2), C(side * (7.1 - index * 0.25), -4.4 + index * 2.9, 0.4) * A(0, index * 0.3, side * 0.09), bark:Lerp(rgb(150, 105, 65), index * 0.15))
		end
		for root = -1, 1 do
			t.Put(V(0.8, 1.6, 2.2), C(side * 7.3 + root * 0.9, -5.4, root * 0.9 - 0.4) * A(0, root * 0.9, 0), bark, nil, "Wedge")
		end
		for index = 1, 6 do
			local turn = index / 6 * 2 * PI
			t.Put(V(2.6, 1.3, 2.6), C(side * 6.7 + math.cos(turn) * 1.3, 7.2 + index % 3 * 0.8, 0.5 + math.sin(turn) * 1.2) * A(0, turn, 0), if index % 2 == 0 then leaf else leaf2)
		end
		-- Leaves growing over the ring.
		for index = 0, 5 do
			local turn = side * (0.55 + index * 0.36)
			t.Put(V(1.5, 0.6, 2.3), C(math.sin(turn) * 5.85, math.cos(turn) * 5.85, 0) * A(0, 0, -turn + index % 2 * 0.3), if index % 2 == 0 then leaf2 else leaf)
		end
		-- A lantern hanging from a branch.
		t.Put(V(2.2, 0.45, 0.5), C(side * 6.2, 4.9, -1.5), bark, "Flat")
		local hook = C(side * 5.6, 4.7, -1.5)
		t.Move("Swing", {
			t.Put(V(0.12, 1, 0.12), hook * C(0, -0.5, 0), rgb(60, 45, 40), "Flat"),
			t.Put(V(1.3, 0.3, 1.3), hook * C(0, -1.05, 0), rgb(150, 50, 45), "Flat"),
			t.Put(V(0.95, 1.2, 0.95), hook * C(0, -1.8, 0), rgb(255, 200, 105), "Neon"),
			t.Put(V(1.3, 0.25, 1.3), hook * C(0, -2.5, 0), rgb(150, 50, 45), "Flat"),
		}, hook, 1.6, 0.16, side)
		-- Glowing mushrooms at the foot.
		for index = 0, 2 do
			local at = C(side * (4.6 + index * 0.9), -5.5, -2.6 - index % 2 * 0.8)
			drum(t, 0.35, 0.8 + index * 0.2, at, rgb(245, 235, 215))
			drum(t, 1.1, 0.4, at * C(0, 0.55 + index * 0.1, 0), rgb(40, 200, 90), "Neon")
		end
	end
end

local function midnight(t: Tool)
	local bronze, dark, glass, teal = rgb(178, 118, 70), rgb(92, 58, 52), rgb(165, 225, 240), rgb(90, 245, 220)
	-- The glass ribs of a whale, curling around the ring.
	for _, side in { -1, 1 } do
		for z = 0, 1 do
			for piece = 0, 4 do
				local turn = side * (2.35 - piece * 0.42)
				t.Put(V(0.95 - piece * 0.12, 3.1, 0.95 - piece * 0.12), C(math.sin(turn) * (7.2 + z * 0.5), math.cos(turn) * 7.2 + 0.4, z * 2 - 0.4) * A(0, 0, -turn + PI / 2), glass, "Glass")
			end
		end
		-- Dark sand with light under it.
		t.Put(V(5, 2, 4), C(side * 6.6, -5.1, -1.6) * A(0, side * PI / 2, 0), rgb(82, 48, 98), nil, "Wedge")
		t.Put(V(0.25, 0.15, 3.2), C(side * 6.4, -4.75, -1.6) * A(0, 0, side * 0.38), teal, "Neon")
		-- A silent bell on each side.
		local hook = C(side * 9, 3.2, -1)
		t.Put(V(3.4, 0.4, 0.4), C(side * 8, 3.3, -1), dark, "Flat")
		t.Move("Swing", {
			drum(t, 0.25, 1, hook * C(0, -0.5, 0), dark),
			drum(t, 1.1, 0.9, hook * C(0, -1.3, 0), bronze, "Metal"),
			drum(t, 1.6, 0.8, hook * C(0, -2.1, 0), bronze, "Metal"),
			drum(t, 2.1, 0.3, hook * C(0, -2.6, 0), rgb(205, 150, 100), "Metal"),
		}, hook, 0.9, 0.12, side)
	end
	-- A cracked bell, leaning on the sign.
	local bell = C(0, 8.4, 0.2) * A(0, 0, -0.18)
	drum(t, 4.4, 0.7, bell, bronze, "Metal")
	drum(t, 3.7, 1.5, bell * C(0, 1, 0), bronze, "Metal")
	drum(t, 3, 1.3, bell * C(0, 2.3, 0), bronze, "Metal")
	drum(t, 1.6, 0.6, bell * C(0, 3.2, 0), dark)
	for index, bend in { 0.35, -0.4, 0.3 } do
		t.Put(V(0.34, 1.15, 0.2), bell * C(bend * 0.4, index * 1 - 1, -2.25 + index * 0.18) * A(0, 0, bend), teal, "Neon")
	end
end

-- Not used by a level now. See SPARE_DAYTIME_DUNES below.
local function bellfall(t: Tool)
	local sand, dark, clay = rgb(232, 190, 122), rgb(196, 146, 84), rgb(190, 92, 58)
	for _, side in { -1, 1 } do
		-- Pillars with worn steps, and a golden bell on an arm.
		t.Put(V(2.8, 1.2, 2.8), C(side * 7.6, -5.3, 0), dark)
		for index = 0, 3 do
			t.Put(V(1.9, 2.6, 1.9), C(side * 7.6, -3.4 + index * 2.6, 0), if index % 2 == 0 then sand else dark)
		end
		t.Put(V(2.6, 0.7, 2.6), C(side * 7.6, 6.1, 0), clay)
		t.Put(V(1.8, 1.4, 1.8), C(side * 7.6, 7.1, 0) * A(0, PI / 4, 0), sand)
		t.Put(V(0.5, 0.5, 2.6), C(side * 7.6, 4.6, -2), clay, "Flat")
		local hook = C(side * 7.6, 4.4, -3)
		t.Move("Swing", {
			drum(t, 0.3, 0.7, hook * C(0, -0.3, 0), dark),
			drum(t, 1, 0.6, hook * C(0, -0.9, 0), GOLD, "Metal"),
			drum(t, 1.5, 0.9, hook * C(0, -1.6, 0), GOLD, "Metal"),
			drum(t, 2, 0.35, hook * C(0, -2.2, 0), rgb(255, 225, 130), "Metal"),
			t.Put(V(0.55, 0.55, 0.55), hook * C(0, -2.5, 0), rgb(150, 240, 225), "Neon", "Ball"),
		}, hook, 1.9, 0.28, side * 0.8)
		-- Sand blown against the ring.
		t.Put(V(4, 1.5, 3.4), C(side * 5, -5.2, -2.3) * A(0, side * PI / 2, 0), sand, nil, "Wedge")
		t.Put(V(3, 1, 3), C(side * 8.4, -5.4, -2.4) * A(0, side * PI / 2, 0), rgb(242, 205, 140), nil, "Wedge")
	end
	-- A sun behind the sign.
	local sun = C(0, 7.6, 1.3)
	t.Put(V(0.4, 5.4, 5.4), sun * A(0, PI / 2, 0), GOLD, "Metal", "Cylinder")
	local rays = {}
	for index = 1, 12 do
		table.insert(rays, t.Put(V(0.3, if index % 2 == 0 then 2 else 1.3, 0.75), sun * A(0, 0, index / 12 * 2 * PI) * C(0, 3.5, 0) * A(0, PI / 2, 0), rgb(255, 170, 70), "Neon"))
	end
	t.Move("Spin", rays, sun, 0.25)
end

local function shardmoon(t: Tool)
	local rock, colors = rgb(88, 74, 132), { rgb(190, 120, 255), rgb(120, 225, 255), rgb(255, 140, 235) }
	-- Crystals growing out of the ring.
	for index = 0, 13 do
		local turn = 0.85 + index / 13 * (2 * PI - 1.7)
		local high = 1.5 + index * 7 % 5 * 0.45
		local at = C(math.sin(turn) * 5.6, math.cos(turn) * 5.6, (index % 3 - 1) * 0.5) * A((index % 3 - 1) * -0.3, 0, -turn + index % 2 * 0.3 - 0.15)
		local color = colors[index % 3 + 1]
		t.Put(V(0.75, high, 0.75), at * C(0, high / 2, 0) * A(0, PI / 4, 0), color, "Glass")
		t.Put(V(0.36, high * 0.8, 0.36), at * C(0, high / 2, 0) * A(0, PI / 4, 0), color:Lerp(WHITE, 0.4), "Neon")
		for _, flip in { 0, PI } do
			t.Put(V(0.55, 0.7, 0.28), at * C(0, high + 0.35, 0) * A(0, flip, 0) * C(0, 0, 0.14), color, "Neon", "Wedge")
		end
	end
	for _, side in { -1, 1 } do
		t.Put(V(3.2, 1.8, 3), C(side * 6.8, -5.1, 0) * A(0, side * 0.4, 0), rock)
		t.Put(V(2, 1.6, 2), C(side * 7, -3.6, 0.3) * A(0, side * 0.9, 0.15), rock:Lerp(WHITE, 0.12))
	end
	-- Moon rocks circling the portal.
	for index = 0, 5 do
		local size = 0.8 + index % 3 * 0.35
		local stone = t.Put(V(size, size * 0.8, size), C(0, 8.4, 0) * A(index, index * 2, 0), rock:Lerp(WHITE, index % 2 * 0.25), if size < 0.9 then "Flat" else nil)
		t.Move("Orbit", { stone }, C(0, 0, 0.9), 0.32, 8.3, index / 6 * 2 * PI)
	end
	-- A broken moon over the sign.
	local moon = C(0, 9.6, 0.4)
	for index = 0, 8 do
		local turn = PI / 2 + 0.5 + index / 8 * (2 * PI - 2.2)
		local wide = 0.5 + math.sin(index / 8 * PI) * 0.75
		t.Put(V(1.05, wide, 0.7), moon * A(0, 0, turn) * C(0, 1.7, 0), rgb(235, 185, 85), "Neon")
	end
end

local function oddwick(t: Tool)
	local iron, brass, pink = rgb(52, 42, 68), rgb(225, 170, 80), rgb(255, 90, 160)
	-- The ring is a clock that runs backwards.
	for hour = 1, 12 do
		local big = hour % 3 == 0
		t.Put(V(if big then 0.55 else 0.35, if big then 1.1 else 0.75, 0.3), A(0, 0, hour / 12 * 2 * PI) * C(0, 5, -1.1), brass, if big then "Neon" else "Metal")
	end
	t.Move("Spin", { t.Put(V(0.32, 3.9, 0.16), C(0, 1.7, -0.75), iron, "Flat"), t.Put(V(0.9, 0.9, 0.16), C(0, 3.7, -0.75) * A(0, 0, PI / 4), pink, "Neon") }, C(), 0.9)
	t.Move("Spin", { t.Put(V(0.42, 2.6, 0.16), C(0, 1.1, -0.95), iron, "Flat") }, C(), 0.2)
	disc(t, 0.95, 0.3, C(0, 0, -1), brass, "Metal")

	local function gear(at: CFrame, radius: number, teeth: number, color: Color3, speed: number)
		local parts = { disc(t, radius * 2, 0.5, at, color, "Metal"), disc(t, radius, 0.6, at, iron), disc(t, radius * 0.45, 0.72, at, pink, "Neon") }
		for tooth = 1, teeth do
			table.insert(parts, t.Put(V(radius * 0.38, radius * 0.45, 0.5), at * A(0, 0, tooth / teeth * 2 * PI) * C(0, radius * 1.12, 0), color, "Metal"))
		end
		t.Move("Spin", parts, at, speed)
	end
	for _, side in { -1, 1 } do
		gear(C(side * 6.9, -2.6, -0.3), 1.8, 10, brass, side * 0.8)
		gear(C(side * 7.6, 0.75, 0.2), 1.25, 8, rgb(190, 120, 75), side * -1.12)
		-- A crooked lamp post.
		t.Put(V(0.55, 6, 0.55), C(side * 8.9, -3, -1) * A(0, 0, side * -0.08), iron, "Flat")
		t.Put(V(0.45, 3, 0.45), C(side * 8.9, 1.3, -1) * A(0, 0, side * 0.22), iron, "Flat")
		t.Put(V(1, 1.2, 1), C(side * 8.5, 3.4, -1) * A(0, 0, side * 0.12), rgb(255, 225, 130), "Neon")
		t.Put(V(1.5, 0.35, 1.5), C(side * 8.4, 4.15, -1) * A(0, 0, side * 0.12), iron, "Flat")
	end
	-- A top hat, tipped over the corner of the sign.
	local hat = C(3.4, 8.3, 0) * A(0, 0, -0.3)
	drum(t, 4, 0.35, hat, iron)
	drum(t, 2.6, 2.4, hat * C(0, 1.3, 0), iron)
	drum(t, 2.7, 0.55, hat * C(0, 0.5, 0), pink)
	-- A little chimney on the other corner.
	t.Put(V(1.3, 2, 1.3), C(-3.6, 8.8, 0) * A(0, 0, 0.12), rgb(130, 65, 85))
	t.Emit(C(-3.7, 10, 0), V(0.6, 0.2, 0.6), { Texture = SMOKE, Color = rgb(200, 150, 220), Size = 0.8, Grow = 2.6, Rate = 4, Life = 2.4, Speed = 2, Spread = 12, Fade = 0.55 })
end

local function tidewall(t: Tool)
	local sea, foam, coral = rgb(45, 150, 205), rgb(235, 252, 255), { rgb(255, 125, 125), rgb(255, 170, 95), rgb(240, 120, 190) }
	for _, side in { -1, 1 } do
		-- A frozen wave that curls over the ring.
		local at = C(side * 8.6, -6, 0.9)
		for index = 0, 8 do
			local long, thick = 2, 2.5 - index * 0.2
			local bend = side * (if index < 3 then 0.02 else 0.27)
			at *= A(0, 0, bend)
			t.Put(V(thick, long, 2.6 - index * 0.12), at * C(0, long / 2, 0), sea:Lerp(rgb(110, 225, 240), index / 9))
			t.Put(V(0.4, long, 2.7 - index * 0.12), at * C(-side * thick / 2, long / 2, 0), foam, "Flat")
			at *= C(0, long * 0.86, 0)
		end
		for index = -1, 1 do
			t.Put(V(0.9, 1.1, 0.7), at * C(index * 0.5, 0.3, index * 0.7), foam, "Flat")
		end
		-- Coral at the foot, with glowing tips.
		for index = 0, 4 do
			local lean = (index - 2) * 0.32
			local high = 2.6 - math.abs(index - 2) * 0.5
			local stem = C(side * 5.3, -5.8, -2.6) * A(0, index * 0.7, 0) * A(0, 0, lean)
			t.Put(V(0.5, high, 0.5), stem * C(0, high / 2, 0), coral[index % 3 + 1], "Flat")
			t.Put(V(0.7, 0.7, 0.7), stem * C(0, high, 0), coral[index % 3 + 1]:Lerp(rgb(200, 40, 90), 0.4), "Neon", "Ball")
		end
	end
	-- A shell with a pearl on the sign.
	local shell = C(0, 7.9, -0.3)
	for index = -3, 3 do
		t.Put(V(0.95, 3 - math.abs(index) * 0.22, 0.6), shell * A(0, 0, index * 0.36) * C(0, 1.5, 0), if index % 2 == 0 then rgb(255, 190, 200) else rgb(255, 225, 220), "Flat")
	end
	t.Put(V(1.4, 1.4, 1.4), shell * C(0, 0.5, -0.5), rgb(110, 205, 215), "Neon", "Ball")
	t.Emit(C(0, -5.4, -1), V(9, 0.4, 2), { Texture = SMOKE, Color = foam, Size = 1.3, Grow = 2, Rate = 7, Life = 1.8, Speed = 1.6, Spread = 40, Fade = 0.6 })
end

local SPARE_LANTERNWOOD: World = {
		Stones = { rgb(128, 86, 54), rgb(98, 66, 44) }, Sign = rgb(74, 128, 58), Floor = rgb(120, 130, 105),
		Water = { rgb(250, 255, 215), rgb(180, 245, 120), rgb(50, 165, 85), rgb(10, 70, 50) }, Glow = rgb(190, 255, 120),
		Air = { Texture = STAR, Color = rgb(255, 230, 120), Color2 = rgb(170, 255, 130), Size = 0.45, Rate = 9, Life = 4, Speed = 1, Spread = 180, Light = 1 },
		Dress = lanternwood,
}
-- Bellfall Dunes by day.
local SPARE_DAYTIME_DUNES: World = {
	Stones = { rgb(228, 184, 116), rgb(198, 148, 88) }, Sign = rgb(186, 88, 54), Floor = rgb(222, 184, 128),
	Water = { rgb(255, 250, 215), rgb(255, 205, 95), rgb(225, 125, 45), rgb(110, 45, 30) }, Glow = rgb(255, 195, 90),
	Air = { Texture = SQUARE, Color = rgb(255, 220, 150), Size = 0.18, Rate = 22, Life = 2.6, Speed = 4, Spread = 60, Pull = V(3, 0.6, 0), Turn = 200 },
	Dress = bellfall,
}
local _ = SPARE_LANTERNWOOD, SPARE_DAYTIME_DUNES

-- In the same order as Config.Levels.
local WORLDS: { World } = {
	{
		Stones = { rgb(190, 184, 172), rgb(150, 144, 138) }, Sign = rgb(225, 95, 70), Floor = rgb(205, 180, 140),
		Water = { rgb(255, 255, 235), rgb(130, 230, 235), rgb(40, 155, 220), rgb(20, 60, 140) }, Glow = rgb(255, 215, 110),
		Air = { Texture = SQUARE, Color = rgb(245, 90, 85), Color2 = rgb(255, 205, 85), Size = 0.26, Rate = 10, Life = 4, Speed = 1.6, Spread = 180, Pull = V(0.5, -0.4, 0), Turn = 160 },
		Dress = village,
	},
	{
		Stones = { rgb(120, 82, 74), rgb(84, 58, 78) }, Sign = rgb(74, 42, 98), Floor = rgb(104, 72, 122),
		Water = { rgb(215, 255, 245), rgb(90, 240, 215), rgb(85, 70, 190), rgb(26, 12, 58) }, Glow = rgb(90, 245, 220),
		Air = { Texture = GLOW, Color = rgb(90, 245, 220), Color2 = rgb(180, 140, 255), Size = 0.7, Grow = 0.4, Rate = 5, Life = 5, Speed = 0.9, Spread = 40, Pull = V(0, 0.2, 0), Light = 1, Fade = 0.2 },
		Dress = midnight,
	},
	{
		Stones = { rgb(104, 86, 156), rgb(74, 60, 118) }, Sign = rgb(62, 46, 116), Floor = rgb(128, 116, 165),
		Water = { rgb(255, 240, 255), rgb(225, 150, 255), rgb(125, 70, 225), rgb(35, 15, 90) }, Glow = rgb(200, 130, 255),
		Air = { Texture = STAR, Color = rgb(255, 200, 255), Color2 = rgb(130, 225, 255), Size = 0.7, Grow = 0, Rate = 12, Life = 3, Speed = 0.8, Spread = 180, Light = 1, Turn = 90 },
		Dress = shardmoon,
	},
	{
		Stones = { rgb(88, 64, 112), rgb(62, 46, 82) }, Sign = rgb(120, 44, 92), Floor = rgb(92, 82, 108),
		Water = { rgb(255, 240, 200), rgb(255, 125, 185), rgb(135, 45, 150), rgb(28, 14, 58) }, Glow = rgb(255, 120, 185),
		Air = { Texture = STAR, Color = rgb(255, 215, 120), Color2 = rgb(255, 100, 170), Size = 0.55, Grow = 0, Rate = 10, Life = 2.4, Speed = 2.2, Spread = 180, Light = 1, Turn = 160 },
		Dress = oddwick,
	},
	{
		Stones = { rgb(245, 138, 124), rgb(96, 168, 178) }, Sign = rgb(36, 82, 140), Floor = rgb(205, 200, 180),
		Water = { rgb(245, 255, 255), rgb(130, 240, 250), rgb(30, 150, 215), rgb(10, 45, 110) }, Glow = rgb(120, 235, 255),
		Air = { Texture = TEXTURES .. "forcefield_glow_main.dds", Color = rgb(215, 250, 255), Size = 0.5, Grow = 1.5, Rate = 9, Life = 3.4, Speed = 1.8, Spread = 25, Pull = V(0, 0.8, 0), Light = 0.6 },
		Dress = tidewall,
	},
}

type Portal = {
	Marker: BasePart,
	Folder: Folder,
	Movers: { Mover },
	Busy: { [ParticleEmitter]: number }, -- faster while the prompt is held, with the normal rate
	Burst: { ParticleEmitter },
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

-- What every portal has, in the colours of its world.
local function addMagic(portal: Portal, t: Tool, world: World)
	local glow, foam = world.Glow, world.Water[1]
	-- Two rings of light, turning against each other.
	for ring = 0, 1 do
		local count = if ring == 0 then 18 else 12
		local parts = {}
		for index = 1, count do
			local at = A(0, 0, index / count * 2 * PI) * C(0, 4.5 - ring * 0.42, -0.45 - ring * 0.2)
			table.insert(parts, t.Put(if ring == 0 then V(0.85, 0.2, 0.2) else V(0.3, 0.3, 0.15), at, if ring == 0 then glow else foam, "Neon"))
		end
		t.Move("Spin", parts, C(), if ring == 0 then 0.9 else -1.5)
	end
	-- Comets racing around the outside.
	for index = 0, 2 do
		local comet = t.Put(V(0.4, 0.4, 0.4), C(0, 6.1, -1.2), foam, "Neon", "Ball")
		local low, high = Instance.new("Attachment"), Instance.new("Attachment")
		low.Position, high.Position = V(0, 0, -0.22), V(0, 0, 0.22)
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
		t.Move("Orbit", { comet }, C(0, 0, -1.25), 2.3, 6.05, index / 3 * 2 * PI)
	end
	-- A soft glow behind the ring.
	t.Emit(C(0, 0, 1.6), Vector3.zero, { Texture = GLOW, Color = glow, Size = 15, Grow = 1.15, Rate = 0.8, Life = 3, Turn = 25, Light = 1, Fade = 0.72 })
	-- Sparks pulled into the water.
	local pull = t.Emit(C(0, 0, -2.4), V(11, 11, 5), { Texture = STAR, Color = foam, Color2 = glow, Size = 0.75, Grow = 0.1, Rate = 14, Life = 1.1, Speed = 5, Light = 1 })
	pull.Shape = Enum.ParticleEmitterShape.Sphere
	pull.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	pull.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	portal.Busy[pull] = pull.Rate
	-- Rings of light spreading over the ground in front.
	local pulse = t.Emit(C(0, -5.75, -4.6), Vector3.zero, { Texture = WAVE, Color = glow, Size = 1.5, Grow = 5, Rate = 0.7, Life = 1.8, Light = 1, Fade = 0.35 })
	pulse.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	portal.Busy[pulse] = pulse.Rate
	local air = t.Emit(C(0, 0.5, -1), V(17, 12, 6), world.Air)
	portal.Busy[air] = air.Rate
	-- Only when someone goes through.
	local burst = t.Emit(C(0, 0, -1), V(5, 5, 0.5), { Texture = STAR, Color = foam, Color2 = glow, Size = 1.5, Grow = 0, Rate = 0, Life = 0.9, Speed = 20, Spread = 180, Light = 1 })
	local flash = t.Emit(C(0, 0, -1), Vector3.zero, { Texture = WAVE, Color = foam, Color2 = glow, Size = 3, Grow = 6, Rate = 0, Life = 0.6, Light = 1 })
	portal.Burst = { burst, flash }
end

-- Colours what the server and Portals built. They can arrive one by one.
local function paint(portal: Portal, item: Instance)
	local world = WORLDS[portal.Level]
	if item:IsA("UIGradient") then
		local foam, bright, middle, deep = world.Water[1], world.Water[2], world.Water[3], world.Water[4]
		item.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, foam),
			ColorSequenceKeypoint.new(0.1, bright),
			ColorSequenceKeypoint.new(0.27, middle),
			ColorSequenceKeypoint.new(0.42, deep:Lerp(middle, 0.2)),
			ColorSequenceKeypoint.new(0.5, deep),
			ColorSequenceKeypoint.new(0.57, deep:Lerp(middle, 0.2)),
			ColorSequenceKeypoint.new(0.66, middle:Lerp(deep, 0.35)),
			ColorSequenceKeypoint.new(0.8, bright:Lerp(middle, 0.4)),
			ColorSequenceKeypoint.new(1, foam:Lerp(bright, 0.3)),
		})
	elseif item:IsA("SurfaceGui") and item.Parent == portal.Marker then
		item.MaxDistance = if Settings.get("LowGraphics") then 60 else 600
	elseif item:IsA("PointLight") and item.Parent == portal.Marker then
		item.Color = world.Glow
		portal.Lamp = item
	elseif item:IsA("BasePart") then
		if item.Name == "RingStone" then
			local at = portal.Marker.CFrame:PointToObjectSpace(item.Position)
			local index = math.round(math.atan2(at.X, at.Y) / (2 * PI) * 16)
			item.Color = world.Stones[index % 2 + 1]
		elseif item.Name == "Top" then
			item.Color = world.Sign
		elseif item.Name == "Base" or item.Name == "Step" then
			item.Color = world.Floor
		elseif item.Name == "Water" then
			item.Color = world.Water[4]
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
	local world = WORLDS[level]
	local base = portal.Marker.CFrame

	local t: Tool = {
		Put = function(size, at, color, kind, shape)
			local part = (Instance.new(if shape == "Wedge" then "WedgePart" else "Part") :: any) :: BasePart
			if shape == "Cylinder" or shape == "Ball" then
				(part :: Part).Shape = (Enum.PartType :: any)[shape]
			end
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Size = size
			part.CFrame = base * at
			part.Color = color
			if kind == nil then
				Studs.apply(part)
			else
				part.Material = if kind == "Neon" then Enum.Material.Neon elseif kind == "Metal" then Enum.Material.Metal else Enum.Material.Plastic
				part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
				part.CastShadow = kind ~= "Neon" and math.max(size.X, size.Y, size.Z) > 1
				if kind == "Glass" then
					part.Transparency = 0.35
				end
			end
			part.Parent = portal.Folder
			return part
		end,
		Move = function(kind, parts, pivot, speed, amount, phase)
			for _, part in parts do
				if kind == "Orbit" then -- already in its place, so its trail doesn't jump
					part.CFrame = base * pivot * orbit(phase or 0, amount or 0)
				end
				local rest = pivot:Inverse() * base:ToObjectSpace(part.CFrame)
				table.insert(portal.Movers, { Part = part, Rest = rest, Pivot = pivot, Kind = kind, Speed = speed, Amount = amount or 0, Phase = phase or 0 })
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
	}
	world.Dress(t)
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
	local portal: Portal =
		{ Marker = marker, Folder = folder, Movers = {}, Busy = {}, Burst = {}, Lamp = nil, Level = 0, Clock = 0, Boost = 0, Held = false, Links = {} }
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

CollectionService:GetInstanceAddedSignal("Whirlpool"):Connect(add)
CollectionService:GetInstanceRemovedSignal("Whirlpool"):Connect(remove)
for _, marker in CollectionService:GetTagged("Whirlpool") do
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
	for marker, portal in portals do
		if (marker.Position - eye).Magnitude > DRAW_DISTANCE then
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
