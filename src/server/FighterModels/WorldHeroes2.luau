--!strict
-- The six heroes that belong to each of the last two worlds: Oddwick and Tidewall. All of them
-- are our own characters. The other worlds are in WorldHeroes1.

local Kit = require(script.Parent.Kit)
local Pieces = require(script.Parent.Pieces)

type Kit = Kit.Kit
type Design = (k: Kit, main: Color3, accent: Color3) -> ()

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local shade = Pieces.shade

local LIGHT, TAN, BROWN = rgb(255, 219, 188), rgb(236, 184, 140), rgb(150, 98, 70)
local WHITE, INK = rgb(248, 248, 255), rgb(30, 26, 40)
local STEEL, IRON = rgb(205, 215, 230), rgb(85, 88, 105)
local GOLD, WOOD = rgb(255, 205, 80), rgb(120, 80, 52)

local Heroes: { [string]: Design } = {}

-- 4. Oddwick -----------------------------------------------------------------

function Heroes.NewsRunner(k, main, accent)
	local paper = rgb(238, 232, 214)
	Pieces.human(k, { Skin = BROWN, Top = main, Trim = WOOD, Pants = IRON, Boots = accent, Sleeve = paper })
	Pieces.eyes(k, rgb(90, 170, 120), INK, -0.05)
	Pieces.mouth(k, true)
	Pieces.hair(k, INK)
	Pieces.fringe(k, INK, { { -0.4, 0.6, 0.45, 0.2 }, { 0.4, 0.6, 0.45, -0.2 } })
	-- A hat folded from yesterday's news, and a bag full of today's.
	for _, side in { -1, 1 } do
		k.Spike(C(side * 0.6, 2.65, 0) * A(0, 0, 0), 1.2, 1.1, 1.3, paper, side > 0)
		k.Block(V(0.7, 0.07, 0.05), C(side * 0.5, 2.82, -0.67), INK, "Flat")
	end
	k.Block(V(2.3, 0.26, 1.5), V(0, 2.66, 0), shade(paper, -0.1), "Flat")
	k.Block(V(0.24, 2, 1), C(0, 0.1, 0) * A(0, 0, 0.7), WOOD, "Flat")
	k.Block(V(0.5, 0.95, 1.05), V(-1.05, -1.1, 0.35), WOOD)
	for roll = -1, 1 do
		k.Block(V(0.24, 0.9, 0.24), C(-1.05, -0.45, 0.35 + roll * 0.3) * A(roll * 0.15, 0, 0), paper, "Flat")
	end
	k.Block(V(0.28, 1.5, 0.28), Pieces.Hand * C(0, 0.4, 0), paper, "Flat")
	k.Block(V(0.32, 0.14, 0.32), Pieces.Hand * C(0, 0.4, 0), accent, "Flat")
end

function Heroes.LampKeeper(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = accent, Pants = INK, Boots = INK, Glove = INK })
	Pieces.coatTails(k, main, accent)
	Pieces.eyes(k, accent, INK, -0.12, true)
	Pieces.mouth(k)
	local hair = rgb(95, 105, 130)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.55, 0.6, 0.9, 0.1 }, { 0, 0.55, 0.6, 0.2 }, { 0.55, 0.6, 0.75, -0.1 } })
	-- A street lamp worn as a hat, and another carried as a staff.
	k.Block(V(1.9, 0.18, 1.85), V(0, 2.76, 0), INK, "Metal")
	k.Block(V(0.85, 0.7, 0.85), V(0, 3.18, 0), accent, "Neon")
	k.Block(V(1.15, 0.2, 1.15), V(0, 3.6, 0), INK, "Metal")
	k.Ball(0.3, V(0, 3.82, 0), INK)
	k.Block(V(0.2, 4.2, 0.2), C(1.3, -0.6, -0.4), INK, "Metal")
	k.Block(V(0.5, 0.65, 0.5), V(1.3, 1.75, -0.4), accent, "Neon")
	k.Block(V(0.72, 0.16, 0.72), V(1.3, 2.15, -0.4), INK, "Metal")
end

function Heroes.TeacupKnight(k, main, accent)
	Pieces.human(k, { Skin = TAN, Top = main, Trim = accent, Pants = main, Boots = main, Glove = main })
	-- Porcelain armour, painted with a blue pattern.
	k.Block(V(1.65, 0.95, 1.12), V(0, 0.35, 0), main)
	Pieces.star(k, C(0, 0.35, -0.6), 0.75, accent, "Flat")
	for _, side in { -1, 1 } do
		k.Block(V(1, 0.55, 1.1), C(side * 1.15, 0.85, 0) * A(0, 0, side * -0.2), main)
		k.Block(V(1.04, 0.14, 1.14), C(side * 1.18, 0.7, 0) * A(0, 0, side * -0.2), accent, "Flat")
		k.Spike(C(side * 0.6, -0.65, 0) * A(PI, 0, side * 0.25), 0.75, 1, 1.05, main, side > 0)
	end
	Pieces.eyes(k, accent, rgb(150, 90, 60), 0.12)
	Pieces.mouth(k)
	Pieces.fringe(k, rgb(190, 110, 70), { { -0.5, 0.6, 0.8, 0.1 }, { 0, 0.5, 0.55, 0.2 }, { 0.5, 0.6, 0.8, -0.1 } })
	-- An upside down teacup for a helmet, handle and all.
	k.Block(V(2, 0.4, 1.9), V(0, 2.55, 0.05), main)
	k.Block(V(2.04, 0.14, 1.94), V(0, 2.5, 0.05), GOLD, "Metal")
	k.Block(V(1.6, 0.6, 1.5), V(0, 3, 0.05), main)
	k.Block(V(1.64, 0.14, 1.54), V(0, 3, 0.05), accent, "Flat")
	k.Block(V(0.9, 0.18, 0.9), V(0, 3.38, 0.05), GOLD, "Metal")
	Pieces.arc(k, C(1.05, 2.95, 0.05) * A(0, 0, -PI / 2), 0.4, 200, 6, 0.24, main)
	-- A saucer shield and a silver spoon.
	k.Disc(2, 0.16, V(-1.25, -0.55, -0.7), main)
	k.Disc(1.5, 0.2, V(-1.25, -0.55, -0.7), accent)
	k.Disc(1.1, 0.24, V(-1.25, -0.55, -0.7), main)
	k.Block(V(0.18, 2.5, 0.14), Pieces.Hand * C(0, 0.9, 0), STEEL, "Metal")
	k.Block(V(0.7, 0.95, 0.2), Pieces.Hand * C(0, 2.4, 0), STEEL, "Metal")
end

function Heroes.SnackTitan(k, main, accent)
	Pieces.robot(k, main, IRON, accent)
	-- A vending machine that got tired of waiting for customers.
	k.Block(V(2, 2.1, 1.2), V(0, 0.25, 0), main)
	k.Block(V(1.35, 1.3, 0.1), V(-0.2, 0.5, -0.62), rgb(25, 35, 60), "Flat")
	local colors = { rgb(255, 95, 110), rgb(110, 230, 140), GOLD, rgb(110, 190, 255), rgb(220, 130, 255), rgb(255, 160, 80) }
	for index = 0, 5 do
		k.Block(V(0.28, 0.42, 0.12), V(-0.62 + (index % 3) * 0.42, if index < 3 then 0.8 else 0.22, -0.68), colors[index + 1], "Neon")
	end
	for button = 0, 2 do
		k.Block(V(0.2, 0.2, 0.1), V(0.76, 0.9 - button * 0.32, -0.63), accent, "Neon")
	end
	k.Block(V(1.1, 0.3, 0.14), V(-0.2, -0.45, -0.62), INK, "Flat")
	k.Block(V(1.75, 1.25, 1.35), V(0, 1.85, 0), shade(main, 0.12))
	k.Block(V(1.4, 0.75, 0.08), V(0, 1.85, -0.7), INK, "Face")
	for _, side in { -1, 1 } do
		k.Block(V(0.34, 0.42, 0.06), V(side * 0.38, 1.88, -0.75), accent, "Neon")
		k.Block(V(0.95, 0.95, 1.1), V(side * 1.35, 0.75, 0), shade(main, -0.15))
		k.Disc(0.6, 0.14, V(side * 1.35, 0.75, -0.58), GOLD, "Metal")
		k.Block(V(0.8, 0.75, 0.9), V(side * 1.3, -0.95, -0.12), main, "Flat")
	end
	k.Block(V(1.9, 0.5, 0.5), V(0, 2.75, 0), accent, "Neon")
	k.Block(V(2.05, 0.14, 0.6), V(0, 3.05, 0), IRON, "Metal")
	local pivot = V(0, 0.2, 0)
	for can = 0, 5 do
		local at = C(pivot) * A(0, can * PI / 3, 0) * C(0, math.sin(can * 2) * 0.7, 2.2) * A(0.4, 0, 0.5)
		k.Spin(k.Block(V(0.34, 0.55, 0.34), at, colors[can + 1], "Metal"), 0.7, pivot, V(0, 1, 0))
	end
end

function Heroes.MirrorTwin(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = STEEL, Pants = main, Boots = main })
	-- The left half is the reflection: every colour swaps.
	k.Block(V(0.78, 1.72, 0.94), V(-0.38, 0, 0), accent, "Flat")
	k.Block(V(0.84, 0.97, 1.14), V(-0.42, -1.2, 0), accent, "Flat")
	k.Block(V(0.84, 0.97, 1.14), V(0.42, -1.2, 0), main, "Flat")
	k.Block(V(0.96, 0.97, 1.38), V(-0.48, -2.05, 0), accent)
	k.Block(V(0.96, 0.97, 1.38), V(0.48, -2.05, 0), main)
	k.Block(V(0.6, 1.04, 0.68), C(-1.02, 0.33, 0) * A(0, 0, -0.1), accent, "Flat")
	Pieces.eyes(k, rgb(190, 120, 255), STEEL, 0.02, true)
	Pieces.mouth(k)
	for _, side in { -1, 1 } do
		local hair = if side < 0 then main else accent
		k.Block(V(0.88, 0.44, 1.68), V(side * 0.44, 2.5, 0.04), hair, "Flat")
		k.Block(V(0.88, 1.4, 0.34), V(side * 0.44, 1.8, 0.8), hair, "Flat")
		k.Spike(C(side * 0.5, 2.6, -0.86) * A(0, 0, PI), 0.75, 0.95, 0.18, hair, side < 0)
		k.Spike(C(side * 0.86, 2.45, -0.5) * A(PI, 0, 0), 0.36, 1.9, 0.34, hair, side < 0)
		Pieces.strand(k, C(side * 0.42, 1.6, 1) * A(-0.15, 0, side * 0.12), 4, 0.6, 0.75, 0.05, hair, STEEL)
	end
	-- An empty mirror frame behind, with shards of glass around it.
	local pivot = V(0, 0.9, 1.7)
	Pieces.arc(k, C(pivot), 2.3, 360, 16, 0.3, STEEL, "Metal")
	Pieces.arc(k, C(pivot), 2.02, 360, 16, 0.1, accent, "Neon")
	for shard = 0, 7 do
		local at = C(pivot) * A(0, 0, shard * PI / 4) * C(0, 2.75, 0)
		k.Spin(k.Spike(at, 0.45, 0.85, 0.1, if shard % 2 == 0 then rgb(190, 235, 255) else accent, shard % 2 == 0, "Neon"), 0.45, pivot)
	end
	k.Disc(1, 0.12, Pieces.Hand * C(0, 0.95, 0), rgb(200, 235, 255), "Neon")
	k.Block(V(0.18, 0.9, 0.16), Pieces.Hand, STEEL, "Metal")
end

function Heroes.MidnightTailor(k, main, accent)
	local shirt = rgb(240, 232, 245)
	Pieces.human(k, { Skin = rgb(226, 200, 190), Top = main, Trim = accent, Pants = main, Boots = INK, Glove = shirt })
	-- A sharp suit held together with glowing thread.
	k.Block(V(0.62, 1.3, 0.06), V(0, 0.2, -0.47), shirt, "Flat")
	k.Spike(C(0, 0.75, -0.54) * A(PI, 0, 0), 0.24, 1.2, 0.06, accent, true, "Neon")
	Pieces.coatTails(k, main, accent)
	for _, side in { -1, 1 } do
		k.Spike(C(side * 0.42, 0.88, -0.5) * A(PI, 0, side * -0.15), 0.42, 1.3, 0.1, shade(main, 0.18), side > 0)
		k.Block(V(0.75, 0.24, 0.8), C(side * 1.02, 0.92, 0) * A(0, 0, side * -0.2), shade(main, 0.18), "Flat")
		for stitch = 0, 3 do
			k.Block(V(0.26, 0.06, 0.05), C(side * 0.62, 0.55 - stitch * 0.32, -0.48) * A(0, 0, side * 0.5), accent, "Neon")
		end
	end
	Pieces.eyes(k, accent, INK, 0.18, true)
	Pieces.mouth(k)
	local hair = rgb(60, 50, 85)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.55, 0.65, 1.2, 0.15 }, { 0, 0.6, 0.8, 0.45 }, { 0.5, 0.55, 0.5, 0.5 } })
	-- A pincushion for a hat, full of glowing pins.
	k.Block(V(1.2, 0.5, 1.2), C(0.25, 2.95, 0) * A(0, 0, -0.18), rgb(170, 40, 75))
	k.Block(V(1.28, 0.16, 1.28), C(0.21, 2.72, 0) * A(0, 0, -0.18), GOLD, "Metal")
	for pin = -1, 1 do
		local at = C(0.25 + pin * 0.32, 3.15, pin * 0.2) * A(pin * 0.2, 0, -0.18 - pin * 0.3)
		k.Block(V(0.06, 0.7, 0.06), at * C(0, 0.3, 0), STEEL, "Metal")
		k.Ball(0.22, at * C(0, 0.68, 0), accent, "Neon")
	end
	-- Enormous scissors float open behind.
	for _, side in { -1, 1 } do
		local at = C(0, 0.7, 1.75) * A(0, 0, side * 0.5)
		k.Block(V(0.46, 3, 0.14), at * C(0, 1.5, side * 0.09), STEEL, "Metal")
		k.Spike(at * C(0, 3, side * 0.09), 0.46, 1.3, 0.14, STEEL, side > 0, "Metal")
		k.Block(V(0.1, 3.2, 0.18), at * C(side * -0.22, 1.6, side * 0.09), accent, "Neon")
		k.Block(V(0.3, 1.5, 0.16), at * C(0, -0.7, side * 0.09), GOLD, "Metal")
		Pieces.arc(k, at * C(0, -2, side * 0.09), 0.62, 360, 9, 0.24, GOLD, "Metal")
	end
	k.Disc(0.5, 0.45, V(0, 0.7, 1.75), accent, "Neon")
	-- Spools and needles circle on a ring of thread.
	local pivot = V(0, -0.5, 0)
	for index = 0, 11 do
		local at = C(pivot) * A(0.15, 0, 0.1) * A(0, index * PI / 6, 0) * C(0, 0, 2.3)
		local axis = (A(0.15, 0, 0.1) * V(0, 1, 0)) :: Vector3
		k.Spin(k.Block(V(1.2, 0.05, 0.05), at, accent, "Neon"), 0.9, pivot, axis)
		if index % 3 == 0 then
			k.Spin(k.Block(V(0.42, 0.5, 0.42), at, rgb(170, 40, 75), "Flat"), 0.9, pivot, axis)
			k.Spin(k.Block(V(0.56, 0.12, 0.56), at * C(0, 0.3, 0), GOLD, "Metal"), 0.9, pivot, axis)
			k.Spin(k.Block(V(0.56, 0.12, 0.56), at * C(0, -0.3, 0), GOLD, "Metal"), 0.9, pivot, axis)
		end
	end
	Pieces.sword(k, Pieces.Hand, 2.3, 0.2, accent, INK, GOLD, "Neon") -- a needle for a sword
end

-- 5. Tidewall ----------------------------------------------------------------

function Heroes.HarborGull(k, main, accent)
	Pieces.human(k, { Skin = TAN, Top = main, Trim = accent, Pants = IRON, Boots = accent, Sleeve = shade(main, -0.12) })
	Pieces.eyes(k, rgb(70, 140, 200), IRON, 0.05)
	Pieces.mouth(k, true)
	-- A seagull hood with a beak, and feathered sleeves.
	k.Block(V(1.9, 0.5, 1.85), V(0, 2.6, 0.05), main)
	k.Block(V(1.9, 1.5, 0.34), V(0, 1.85, 0.9), main)
	k.Spike(C(0, 2.6, -0.9) * A(-1.75, 0, 0), 0.5, 0.75, 0.3, accent)
	for _, side in { -1, 1 } do
		k.Block(V(0.2, 0.24, 0.06), V(side * 0.5, 2.68, -0.9), INK, "Face")
		for feather = 0, 2 do
			k.Spike(C(side * 1.1, 0.7 - feather * 0.35, 0.3) * A(0.3, 0, side * (-1.9 - feather * 0.2)), 0.5, 1.5 - feather * 0.2, 0.14, if feather == 0 then IRON else shade(main, -0.08 * feather), side > 0)
		end
	end
	k.Block(V(1.3, 0.3, 1.02), V(0, 0.8, 0), rgb(70, 140, 200), "Flat")
	k.Block(V(0.14, 2.3, 0.14), Pieces.Hand * C(0, 0.6, 0), WOOD, "Flat")
	Pieces.arc(k, Pieces.Hand * C(0, 1.9, 0), 0.4, 220, 6, 0.2, STEEL, "Metal")
end

function Heroes.BuoyBot(k, main, accent)
	Pieces.robot(k, main, IRON, accent)
	-- A harbour buoy with a warning light.
	k.Block(V(1.9, 0.6, 1.5), V(0, 0.05, 0), WHITE)
	k.Block(V(2.4, 0.5, 1.9), V(0, -0.55, 0), main)
	k.Block(V(1.5, 1.2, 1.4), V(0, 1.65, 0), WHITE)
	k.Block(V(1.56, 0.35, 1.46), V(0, 2.15, 0), main, "Flat")
	k.Block(V(1.1, 0.5, 0.08), V(0, 1.6, -0.72), INK, "Face")
	for _, side in { -1, 1 } do
		k.Disc(0.34, 0.1, V(side * 0.27, 1.6, -0.76), accent, "Neon")
		k.Block(V(0.16, 1, 0.16), C(side * 0.45, 2.75, 0) * A(0, 0, side * 0.35), IRON, "Metal")
	end
	k.Block(V(0.7, 0.14, 0.7), V(0, 3.15, 0), IRON, "Metal")
	k.Ball(0.75, V(0, 3.5, 0), accent, "Neon")
	Pieces.arc(k, C(-1.25, -0.6, -0.6), 0.65, 360, 8, 0.32, WHITE)
	k.Block(V(0.3, 0.4, 0.2), V(-1.25, 0.05, -0.6), main, "Flat")
	k.Block(V(0.3, 0.4, 0.2), V(-1.25, -1.25, -0.6), main, "Flat")
end

function Heroes.PearlFencer(k, main, accent)
	Pieces.human(k, { Skin = BROWN, Top = main, Trim = GOLD, Pants = WHITE, Boots = main, Glove = WHITE })
	Pieces.collar(k, accent)
	Pieces.coatTails(k, main, accent)
	Pieces.eyes(k, rgb(80, 200, 190), INK, 0.1, true)
	Pieces.mouth(k, true)
	local hair = rgb(235, 240, 250)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.55, 0.65, 0.95, 0.1 }, { 0.05, 0.6, 0.65, 0.3 }, { 0.55, 0.6, 0.8, -0.05 } })
	Pieces.strand(k, C(0.35, 2.3, 0.95) * A(-0.5, 0, 0.2), 5, 0.6, 0.65, 0.09, hair, accent, 0.4)
	-- A clam shell on one shoulder, holding a pearl.
	for rib = -2, 2 do
		k.Spike(C(1.15, 0.65, 0) * A(0, 0, -0.5) * A(rib * 0.35, 0, 0), 0.5, 1.15, 0.36, if rib % 2 == 0 then accent else shade(accent, 0.3), true)
	end
	k.Ball(0.5, V(1.4, 1.1, -0.45), WHITE, "Neon")
	for bead = 0, 4 do
		k.Ball(0.22, V(-0.5 + bead * 0.25, 0.62 - math.sin(bead * PI / 4) * 0.25, -0.54), WHITE, "Neon")
	end
	local at = C(1.16, -0.92, -0.35) * A(-0.7, 0, -0.1)
	k.Ball(0.5, at * C(0, 0.35, 0), WHITE, "Neon")
	Pieces.sword(k, at, 2.6, 0.16, STEEL, WOOD, GOLD)
end

function Heroes.LighthouseWarden(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = GOLD, Pants = main, Boots = INK, Sleeve = WHITE, Glove = main })
	Pieces.robe(k, WHITE, main)
	k.Block(V(1.8, 0.4, 1.28), V(0, -1.55, 0), main, "Flat")
	Pieces.pads(k, main, GOLD, 1.2)
	Pieces.eyes(k, accent, rgb(180, 180, 200), -0.05, true)
	-- A beard like sea foam.
	for lock = -2, 2 do
		k.Spike(C(lock * 0.32, 1.12, -0.82) * A(PI, 0, 0), 0.36, 1.15 - math.abs(lock) * 0.22, 0.22, shade(WHITE, -0.04 * math.abs(lock)), lock > 0)
	end
	k.Block(V(1.64, 0.3, 0.16), V(0, 1.1, -0.8), WHITE, "Flat")
	-- The top of a lighthouse on his head, with beams that turn.
	k.Block(V(2, 0.3, 1.95), V(0, 2.5, 0), WHITE)
	k.Block(V(1.7, 0.5, 1.65), V(0, 2.9, 0), main)
	k.Block(V(1.9, 0.14, 1.85), V(0, 3.2, 0), IRON, "Metal")
	k.Block(V(0.85, 0.7, 0.85), V(0, 3.6, 0), accent, "Neon")
	k.Block(V(1.35, 0.24, 1.35), V(0, 4.05, 0), main, "Flat")
	k.Block(V(0.7, 0.3, 0.7), V(0, 4.3, 0), main, "Flat")
	local lamp = V(0, 3.6, 0)
	for _, side in { -1, 1 } do
		for piece = 0, 2 do
			local size = V(0.7, 0.16 + piece * 0.12, 0.16 + piece * 0.16)
			k.Spin(k.Block(size, C(side * (0.85 + piece * 0.65), 3.6, 0), accent:Lerp(WHITE, piece * 0.25), "Neon"), 1.2, lamp, V(0, 1, 0))
		end
	end
	k.Block(V(0.2, 4, 0.2), V(1.35, -0.6, -0.45), WOOD, "Flat")
	Pieces.arc(k, C(1.35, 1.75, -0.45), 0.55, 360, 8, 0.2, GOLD, "Metal")
	k.Ball(0.55, V(1.35, 1.75, -0.45), accent, "Neon")
end

function Heroes.KrakenAdmiral(k, main, accent)
	Pieces.human(k, { Skin = rgb(150, 205, 205), Top = main, Trim = GOLD, Pants = INK, Boots = main, Glove = INK })
	k.Block(V(0.5, 1.4, 0.08), V(0, 0.15, -0.47), INK, "Flat")
	for button = 0, 5 do
		k.Ball(0.17, V(if button % 2 == 0 then -0.34 else 0.34, 0.6 - math.floor(button / 2) * 0.42, -0.5), GOLD, "Metal")
	end
	Pieces.pads(k, main, GOLD, 1.3)
	Pieces.eyes(k, accent, main, 0.25, true)
	-- Tentacles for a beard and for a cloak.
	for index = -2, 2 do
		Pieces.strand(k, C(index * 0.32, 1.2, -0.82) * A(0.1, 0, index * 0.12), 2, 0.28, 0.42, -0.2, shade(main, 0.2), accent, 0.24)
	end
	for _, side in { -1, 1 } do
		for arm = 0, 2 do
			Pieces.strand(k, C(side * 0.5, 0.5 - arm * 0.25, 0.75) * A(0, 0, side * (2.1 - arm * 0.55)), 5, 0.5 - arm * 0.05, 0.72, 0.16, main, accent, 0.42)
			for sucker = 1, 2 do
				k.Ball(0.22, C(side * 0.5, 0.5 - arm * 0.25, 0.5) * A(0, 0, side * (2.1 - arm * 0.55)) * C(0, -0.65 * sucker, 0), accent, "Neon")
			end
		end
	end
	-- A tall admiral's hat with a glowing eye.
	k.Block(V(2.3, 0.35, 1.6), V(0, 2.6, 0), main)
	k.Block(V(2.1, 0.8, 0.5), V(0, 3.05, 0), main, "Flat")
	k.Block(V(2.36, 0.14, 1.66), V(0, 2.8, 0), GOLD, "Metal")
	for _, side in { -1, 1 } do
		k.Spike(C(side * 1.05, 2.68, 0) * A(0, 0, side * -0.4), 0.7, 1, 0.48, main, side < 0)
	end
	k.Disc(0.62, 0.12, V(0, 3.05, -0.3), accent, "Neon")
	k.Block(V(0.13, 0.5, 0.06), V(0, 3.05, -0.38), INK, "Flat")
	local pivot = V(0, -0.6, 0)
	for bubble = 0, 7 do
		local at = C(pivot) * A(0, bubble * PI / 4, 0) * C(0, math.sin(bubble * 2.2) * 1.2, 2.2)
		k.Spin(k.Ball(0.28 + (bubble % 3) * 0.1, at, rgb(150, 240, 255), "Neon"), 0.6, pivot, V(0, 1, 0))
	end
	Pieces.sword(k, Pieces.Hand, 2.4, 0.42, STEEL, INK, GOLD)
end

function Heroes.StormTyrant(k, main, accent)
	local coral, sea = rgb(240, 95, 110), rgb(35, 80, 100)
	Pieces.human(k, { Skin = BROWN, Top = sea, Trim = GOLD, Pants = INK, Boots = main, Sleeve = sea, Glove = coral })
	Pieces.cape(k, main, coral)
	-- Living coral has grown into her armour.
	k.Block(V(1.68, 0.85, 1.14), V(0, 0.38, 0), coral)
	k.Block(V(0.42, 0.42, 0.1), C(0, 0.38, -0.6) * A(0, 0, PI / 4), accent, "Neon")
	for _, side in { -1, 1 } do
		k.Block(V(1.05, 0.55, 1.15), C(side * 1.2, 0.88, 0) * A(0, 0, side * -0.2), coral)
		for branch = 0, 3 do
			local at = C(side * (1 + branch * 0.17), 1.05, (branch - 1.5) * 0.28) * A(0, 0, side * (-0.15 - branch * 0.28))
			k.Block(V(0.2, 0.95, 0.2), at * C(0, 0.4, 0), coral, "Flat")
			k.Ball(0.3, at * C(0, 0.95, 0), if branch % 2 == 0 then accent else WHITE, "Neon")
		end
	end
	Pieces.eyes(k, accent, main, 0.3, true)
	Pieces.mouth(k, true)
	-- Hair like a storm cloud, crowned with coral and lightning.
	local hair = rgb(70, 75, 110)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.6, 0.6, 1.15, 0.05 }, { -0.15, 0.5, 0.7, 0.3 }, { 0.3, 0.5, 0.6, -0.2 }, { 0.65, 0.5, 1.3, 0 } })
	for index = -2, 2 do
		Pieces.strand(k, C(index * 0.38, 2.3, 0.95) * A(-0.45, 0, index * 0.2), 5, 0.52, 0.75, 0.08, hair, accent, 0.34)
	end
	k.Block(V(1.86, 0.2, 1.78), V(0, 2.62, 0.02), GOLD, "Metal")
	for spike = -2, 2 do
		k.Spike(C(spike * 0.38, 2.7, -0.75) * A(0, 0, spike * -0.16), 0.34, 1.2 - math.abs(spike) * 0.22, 0.24, if spike == 0 then accent else coral, spike < 0, if spike == 0 then "Neon" else "Flat")
	end
	-- An anchor as tall as she is, crackling with lightning.
	local at = C(1.5, -0.3, -0.6) * A(-0.1, 0, -0.1)
	k.Block(V(0.34, 4.4, 0.34), at * C(0, 0.3, 0), IRON, "Metal")
	k.Block(V(1.7, 0.3, 0.3), at * C(0, -1.1, 0), GOLD, "Metal")
	Pieces.arc(k, at * C(0, -1.6, 0) * C(0, 2.7, 0), 0.42, 360, 8, 0.2, GOLD, "Metal")
	Pieces.arc(k, at * C(0, 1.1, 0), 1.35, 130, 7, 0.46, IRON, "Metal")
	for _, side in { -1, 1 } do
		k.Spike(at * C(side * 1.25, 1.55, 0) * A(0, 0, side * 0.5), 0.6, 0.95, 0.3, accent, side < 0, "Neon")
	end
	-- A ring of lightning bolts, and a storm of small ones above.
	local pivot = V(0, 0.3, 0)
	local tilt = A(0.2, 0, -0.15)
	local axis = (tilt * V(0, 1, 0)) :: Vector3
	for bolt = 0, 4 do
		local start = C(pivot) * tilt * A(0, bolt * PI / 2.5, 0) * C(0, -0.9, 2.6)
		for zig = -1, 1 do
			local piece = start * C(zig * 0.3, zig * 0.3, 0) * A(0, 0, if zig == 0 then -0.6 else 0.9)
			k.Spin(k.Block(V(0.62, 0.12, 0.1), piece, if zig == 0 then WHITE else accent, "Neon"), 1.5, pivot, axis)
		end
	end
end

return Heroes
