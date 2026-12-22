--!strict
-- The six heroes that belong to each of the first three worlds: Lanternwood, Bellfall Dunes and
-- Shardmoon. All of them are our own characters. The rest are in Designs and WorldHeroes2.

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

-- 1. Lanternwood -------------------------------------------------------------

function Heroes.MossScout(k, main, accent)
	Pieces.human(k, { Skin = TAN, Top = main, Trim = WOOD, Pants = shade(main, -0.35), Boots = TAN, Glove = WOOD })
	Pieces.eyes(k, rgb(120, 190, 70), WOOD, -0.05)
	Pieces.mouth(k, true)
	Pieces.fringe(k, WOOD, { { -0.45, 0.5, 0.6, 0.2 }, { 0.05, 0.5, 0.7, -0.1 }, { 0.5, 0.5, 0.6, -0.2 } })
	-- A hood made from one big leaf, with a sprout on top.
	k.Block(V(1.95, 0.4, 1.9), V(0, 2.58, 0.1), accent)
	k.Block(V(1.95, 1.6, 0.35), V(0, 1.8, 0.9), shade(accent, -0.12))
	k.Spike(C(0, 2.55, -0.75) * A(-1.35, 0, 0), 1.3, 0.7, 0.14, accent)
	for _, side in { -1, 1 } do
		k.Spike(C(side * 0.95, 2.6, 0) * A(PI, side * PI / 2, 0), 1.5, 1.5, 0.16, shade(accent, -0.08), side > 0)
		k.Spike(C(side * 0.08, 2.75, 0) * A(0, 0, side * -0.8), 0.4, 0.85, 0.12, rgb(170, 230, 90), side < 0)
	end
	k.Disc(0.6, 0.3, C(0.6, -0.65, -0.55), rgb(240, 180, 70), "Neon")
	Pieces.sword(k, Pieces.Hand, 1, 0.26, rgb(150, 200, 120), WOOD, WOOD, "Flat")
end

function Heroes.PaperFox(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = accent, Pants = accent, Boots = main })
	Pieces.collar(k, accent)
	Pieces.eyes(k, rgb(235, 90, 60), accent, 0.1)
	Pieces.mouth(k, true)
	Pieces.hair(k, main)
	Pieces.fringe(k, main, { { -0.5, 0.75, 0.75, 0 }, { 0.5, 0.75, 0.75, 0 } })
	-- Everything folded from paper: ears, tail and a fan of charms.
	for _, side in { -1, 1 } do
		k.Spike(C(side * 0.55, 2.65, -0.1) * A(0, 0, side * -0.2), 0.75, 1.15, 0.14, main, side < 0)
		k.Spike(C(side * 0.55, 2.68, -0.19) * A(0, 0, side * -0.2), 0.45, 0.75, 0.06, accent, side < 0)
	end
	for index = 0, 2 do
		local at = C(0, -0.5, 0.6) * A(0.9, 0, (index - 1) * 0.6)
		k.Spike(at, 0.95, 2.4, 0.16, if index == 1 then main else shade(main, -0.1), index > 1)
		k.Spike(at * C(0, 1.5, 0.02), 0.5, 0.95, 0.18, accent, index > 1)
	end
	for card = -1, 1 do
		k.Block(V(0.42, 0.85, 0.05), Pieces.Hand * A(0, 0, card * -0.45) * C(0, 0.8, card * 0.05), WHITE, "Flat")
		k.Block(V(0.14, 0.5, 0.07), Pieces.Hand * A(0, 0, card * -0.45) * C(0, 0.8, card * 0.05), accent, "Flat")
	end
end

function Heroes.BeetleGuard(k, main, accent)
	Pieces.human(k, { Skin = BROWN, Top = main, Trim = accent, Pants = INK, Boots = main, Glove = main })
	Pieces.pads(k, main, accent, 1.35)
	k.Block(V(1.6, 1.1, 1.06), V(0, 0.28, 0), main)
	k.Block(V(0.12, 1.12, 0.08), V(0, 0.28, -0.56), accent, "Neon")
	Pieces.eyes(k, accent, INK, 0.25, true)
	Pieces.mouth(k)
	-- A beetle shell helmet with a forked horn, and wing cases on the back.
	k.Block(V(1.85, 0.7, 1.8), V(0, 2.5, 0.05), main)
	k.Block(V(1.85, 1.3, 0.4), V(0, 1.75, 0.85), shade(main, -0.2))
	local horn = C(0, 2.6, -0.65) * A(-0.55, 0, 0)
	k.Block(V(0.4, 1.5, 0.36), horn * C(0, 0.75, 0), main, "Flat")
	for _, side in { -1, 1 } do
		k.Spike(horn * C(side * 0.05, 1.35, 0) * A(0, 0, side * -0.6), 0.34, 0.9, 0.3, accent, side < 0)
		k.Block(V(0.95, 2.3, 0.35), C(side * 0.48, -0.1, 0.85) * A(-0.12, side * -0.2, side * 0.08), shade(main, 0.12))
		k.Spike(C(side * 0.5, -1.2, 1) * A(PI, 0, 0), 0.9, 0.8, 0.3, shade(main, -0.1), side > 0)
	end
	Pieces.sword(k, Pieces.Hand, 1.9, 0.6, STEEL, WOOD, accent)
end

function Heroes.NightOwl(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = accent, Pants = shade(main, -0.4), Boots = accent, Glove = shade(main, -0.4) })
	Pieces.eyes(k, accent, main, 0.2, true)
	Pieces.mask(k, shade(main, -0.4))
	-- A feathered hood with a beak and ear tufts.
	k.Block(V(1.95, 0.5, 1.9), V(0, 2.6, 0.08), main)
	k.Block(V(1.95, 1.7, 0.36), V(0, 1.85, 0.92), shade(main, -0.12))
	k.Spike(C(0, 2.55, -0.9) * A(PI + 0.35, 0, 0), 0.5, 0.65, 0.4, GOLD)
	for _, side in { -1, 1 } do
		k.Disc(0.75, 0.14, C(side * 0.45, 2.68, -0.92), WHITE)
		k.Disc(0.45, 0.18, C(side * 0.45, 2.68, -0.94), accent, "Neon")
		k.Spike(C(side * 0.75, 2.7, 0) * A(0.25, 0, side * -0.45), 0.55, 1.15, 0.3, main, side < 0)
		k.Block(V(0.26, 1.5, 1.4), V(side * 0.95, 1.85, 0.25), shade(main, -0.08), "Flat")
		-- Wide silent wings, folded like a cloak.
		for feather = 0, 5 do
			local at = C(side * 0.55, 0.9, 0.95) * A(0.15, side * 0.35, side * (-1.1 - feather * 0.27))
			k.Spike(at * C(0, 0.3, 0), 0.62, 2.9 - feather * 0.12, 0.12, main:Lerp(if feather % 2 == 0 then WHITE else accent, 0.12 + feather * 0.06), side > 0)
		end
		for claw = -1, 1 do
			k.Spike(C(side * 1.14 + claw * 0.15, -1, -0.2) * A(PI + 0.6, 0, 0), 0.14, 0.7, 0.1, GOLD, claw > 0, "Metal")
		end
	end
	k.Block(V(1.3, 0.5, 0.2), V(0, 0.7, -0.5), WHITE, "Flat")
end

function Heroes.RootQueen(k, main, accent)
	local moss = rgb(95, 140, 70)
	Pieces.human(k, { Skin = rgb(214, 190, 150), Top = main, Trim = moss, Pants = main, Boots = main, Glove = main })
	-- A gown of bark and roots.
	for index = 0, 9 do
		local turn = A(0, index * PI / 5, 0)
		k.Spike(C(0, -0.6, 0) * turn * C(0, 0, 0.45) * A(PI - 0.38, 0, 0), 0.72, 2.45, 0.3, if index % 2 == 0 then main else shade(main, 0.18), index % 2 == 0)
	end
	Pieces.eyes(k, accent, moss, 0, true)
	Pieces.mouth(k)
	local hair = rgb(110, 165, 85)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.62, 0.5, 1.15, 0 }, { -0.22, 0.45, 0.6, 0.1 }, { 0.22, 0.45, 0.6, -0.1 }, { 0.62, 0.5, 1.15, 0 } })
	for index = -1, 1 do
		Pieces.strand(k, C(index * 0.55, 2, 0.98) * A(-0.2, 0, index * 0.16), 5, 0.6, 0.72, 0.04, hair, accent)
	end
	-- Antlers in bloom.
	for _, side in { -1, 1 } do
		local at = C(side * 0.5, 2.65, 0) * A(0, 0, side * -0.55)
		k.Block(V(0.26, 1.5, 0.26), at * C(0, 0.7, 0), main, "Flat")
		k.Spike(at * C(0, 1.4, 0) * A(0, 0, side * 0.5), 0.26, 1.1, 0.22, main, side < 0)
		k.Spike(at * C(0, 0.7, 0) * A(0, 0, side * -0.9), 0.24, 0.9, 0.2, main, side < 0)
		for _, bloom in { V(side * 0.45, 0.95, -0.15), V(side * -0.2, 2.1, -0.1), V(0, 1.45, -0.2) } do
			k.Ball(0.38, at * C(bloom), accent, "Neon")
		end
		-- Root arms that rise from the ground.
		Pieces.strand(k, C(side * 1.9, -2.9, 0.5) * A(PI, 0, side * 0.35), 3, 0.42, 0.95, side * 0.05 + 0.25, main, moss, 0.4)
	end
	local heart = V(0, 0.35, -0.55)
	k.Spin(k.Block(V(0.42, 0.42, 0.16), C(heart) * A(0, 0, PI / 4), accent, "Neon"), 1, heart)
	k.Block(V(0.2, 4, 0.2), C(1.35, -0.5, -0.45), WOOD, "Flat")
	Pieces.arc(k, C(1.35, 2, -0.45), 0.6, 300, 8, 0.24, WOOD)
	k.Ball(0.62, V(1.35, 2, -0.45), accent, "Neon")
end

function Heroes.LeafShadow(k, main, accent)
	local dark = shade(main, -0.55)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = accent, Pants = dark, Boots = dark, Glove = accent })
	Pieces.collar(k, GOLD)
	Pieces.coatTails(k, main, accent)
	Pieces.eyes(k, rgb(255, 170, 50), rgb(170, 60, 40), 0.28, true)
	Pieces.mouth(k)
	-- Autumn hair, from deep red to gold.
	local hair = rgb(185, 55, 40)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.62, 0.5, 1.2, 0.02 }, { -0.25, 0.5, 0.7, 0.3 }, { 0.2, 0.5, 0.85, 0.25 }, { 0.62, 0.5, 0.9, -0.1 } })
	Pieces.points(k, hair, GOLD, { { -0.55, 2.6, 0.1, 0.8, 0.6, 0.6, 0.9 }, { 0.55, 2.6, 0.1, 0.8, -0.6, 0.6, 0.9 } })
	Pieces.strand(k, C(-0.3, 2.6, 0.95) * A(-0.8, 0, -0.25), 5, 0.6, 0.75, 0.16, hair, GOLD, 0.35)
	-- A wide straw hat tipped back, and a long torn cloak.
	k.Disc(2.9, 0.14, C(0, 2.75, 0.5) * A(PI / 2 + 0.45, 0, 0), dark)
	k.Disc(1.5, 0.5, C(0, 2.98, 0.6) * A(PI / 2 + 0.45, 0, 0), main)
	k.Block(V(2, 0.42, 1.5), V(0, 0.88, 0.05), main)
	for index = -2, 2 do
		Pieces.strand(k, C(index * 0.42, 0.75, 0.75) * A(-0.32, 0, index * 0.12), 3, 0.5, 0.95, -0.03, main, accent, 0.12)
	end
	-- Leaves that circle in two rings, one turning each way.
	for ring = 0, 1 do
		local pivot = V(0, 0.5 + ring * 0.4, 0)
		local tilt = A(0.3 - ring * 0.6, 0, 0.2 - ring * 0.4)
		local axis = (tilt * V(0, 1, 0)) :: Vector3
		local colors = { accent, GOLD, rgb(130, 200, 70) }
		for leaf = 0, 8 do
			local at = C(pivot) * tilt * A(0, leaf * PI / 4.5, 0) * C(0, 0, 2.1 + ring * 0.6) * A(0.7, 0.6, 1.2)
			k.Spin(k.Spike(at, 0.42, 0.72, 0.08, colors[leaf % 3 + 1], leaf % 2 == 0, "Neon"), if ring == 0 then 1.1 else -0.8, pivot, axis)
		end
	end
	-- Two leaf-shaped blades.
	for _, side in { -1, 1 } do
		local at = C(side * 1.16, -0.92, -0.3) * A(-0.7, 0, side * -0.2)
		k.Block(V(0.17, 0.75, 0.17), at, WOOD, "Flat")
		k.Spike(at * C(0.18, 0.4, 0), 0.38, 2, 0.1, accent, true, "Neon")
		k.Spike(at * C(-0.18, 0.4, 0), 0.38, 2, 0.1, GOLD, false, "Neon")
	end
end

-- 2. Bellfall Dunes ----------------------------------------------------------

function Heroes.DuneRunner(k, main, accent)
	Pieces.human(k, { Skin = BROWN, Top = main, Trim = accent, Pants = WHITE, Boots = WOOD, Glove = main })
	k.Block(V(0.35, 1.6, 0.98), C(0, 0.1, 0) * A(0, 0, -0.55), accent, "Flat")
	Pieces.eyes(k, accent, INK, 0.12, true)
	Pieces.mask(k, main)
	-- A wrapped headscarf that streams behind.
	k.Block(V(1.8, 0.75, 1.75), V(0, 2.35, 0.05), main)
	k.Block(V(1.86, 0.2, 1.8), C(0, 2.25, 0.05) * A(0, 0, 0.12), accent, "Flat")
	for _, side in { -1, 1 } do
		Pieces.strand(k, C(side * 0.35, 2.2, 0.9) * A(-1, 0, side * 0.2), 3, 0.55, 0.85, 0.12, main, accent, 0.12)
	end
	k.Block(V(0.24, 0.24, 0.1), C(0, 2.4, -0.88) * A(0, 0, PI / 4), rgb(120, 230, 230), "Neon")
	Pieces.arc(k, Pieces.Hand * C(0, 0.8, 0.45) * A(0, PI / 2, 0), 0.8, 150, 6, 0.3, STEEL, "Metal")
end

function Heroes.ChimeMonk(k, main, accent)
	Pieces.human(k, { Skin = TAN, Top = main, Trim = accent, Pants = main, Boots = WOOD, Sleeve = shade(main, -0.15) })
	Pieces.robe(k, main, accent)
	k.Block(V(0.5, 1.75, 0.98), C(0.15, 0, 0) * A(0, 0, 0.55), accent, "Flat")
	Pieces.eyes(k, rgb(120, 85, 60), WOOD, -0.18)
	Pieces.mouth(k, true)
	-- He wears a bell for a hat.
	k.Block(V(2.1, 0.28, 2.1), V(0, 2.4, 0), GOLD, "Metal")
	k.Block(V(1.7, 0.6, 1.7), V(0, 2.8, 0), GOLD, "Metal")
	k.Block(V(1.15, 0.35, 1.15), V(0, 3.2, 0), shade(GOLD, -0.12), "Metal")
	Pieces.arc(k, C(0, 3.5, 0), 0.24, 360, 6, 0.12, shade(GOLD, -0.3), "Metal")
	for bead = 0, 6 do
		local turn = (bead - 3) * 0.42
		k.Ball(0.3, V(math.sin(turn) * 0.62, 0.78 - math.cos(turn) * 0.42, -0.56), WOOD)
	end
	k.Block(V(0.18, 3.3, 0.18), C(1.25, -0.7, -0.4), WOOD, "Flat")
	k.Block(V(0.7, 0.55, 0.7), V(1.25, 1.15, -0.4), GOLD, "Metal")
	k.Block(V(0.9, 0.16, 0.9), V(1.25, 0.85, -0.4), GOLD, "Metal")
end

function Heroes.GlassLancer(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = WHITE, Trim = GOLD, Pants = shade(main, -0.35), Boots = WHITE, Glove = main })
	k.Block(V(1.58, 1.1, 1.02), V(0, 0.28, 0), main)
	Pieces.eyes(k, main, accent, 0.1, true)
	Pieces.mouth(k)
	local hair = accent
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.6, 0.6, 1.05, 0.05 }, { -0.1, 0.55, 0.65, 0.25 }, { 0.5, 0.6, 0.8, -0.1 } })
	Pieces.strand(k, C(0, 2.6, 0.95) * A(-0.6, 0, 0), 4, 0.7, 0.75, 0.12, hair, WHITE, 0.4)
	for _, side in { -1, 1 } do
		-- Shards of coloured glass on the shoulders.
		for shard = 0, 2 do
			k.Spike(C(side * (1 + shard * 0.2), 0.8, (shard - 1) * 0.3) * A(0, 0, side * (-0.3 - shard * 0.35)), 0.4, 1.15 - shard * 0.2, 0.22, if shard == 1 then WHITE else main, side < 0, "Neon")
		end
		k.Spike(C(side * 0.6, -0.65, 0) * A(PI, 0, side * 0.3), 0.8, 1.4, 1.1, main, side > 0)
	end
	k.Block(V(0.2, 4.6, 0.2), C(1.3, 0, -0.45), WHITE, "Metal")
	k.Spike(C(1.42, 2.2, -0.45), 0.26, 1.9, 0.2, main, true, "Neon")
	k.Spike(C(1.18, 2.2, -0.45), 0.26, 1.5, 0.2, WHITE, false, "Neon")
end

function Heroes.BuriedEngine(k, main, accent)
	local sand = rgb(224, 184, 128)
	Pieces.robot(k, main, IRON, accent)
	-- A scarab: a round shell, six legs and a sun disc.
	k.Block(V(1.7, 1.2, 1.5), V(0, 1.65, 0), sand)
	k.Block(V(1.8, 0.4, 1.6), V(0, 2.3, 0), main)
	for _, side in { -1, 1 } do
		k.Disc(0.62, 0.2, C(side * 0.42, 1.75, -0.76), accent, "Neon")
		k.Spike(C(side * 0.42, 1.2, -0.75) * A(PI - 0.3, 0, side * 0.3), 0.3, 0.6, 0.2, GOLD, side > 0, "Metal")
		k.Block(V(1.05, 2.2, 0.5), C(side * 0.56, 0.1, 0.95) * A(0, side * -0.25, side * 0.1), main)
		k.Block(V(0.14, 2.24, 0.54), C(side * 0.75, 0.1, 0.98) * A(0, side * -0.25, side * 0.1), GOLD, "Metal")
		for leg = 0, 2 do
			local at = C(side * 0.8, 0.5 - leg * 0.5, 1) * A(0, side * 0.3, side * (-1.2 - leg * 0.25))
			k.Block(V(0.22, 1.5, 0.22), at * C(0, 0.75, 0), IRON, "Metal")
			k.Spike(at * C(0, 1.45, 0) * A(0, 0, side * -1.1), 0.24, 1.15, 0.2, GOLD, side < 0, "Metal")
		end
		k.Block(V(0.8, 0.5, 1), C(side * 1.12, 0.85, 0) * A(0, 0, side * -0.2), sand, "Flat")
	end
	local pivot = V(0, 3.45, 0.3)
	k.Disc(1.25, 0.2, pivot, accent, "Neon")
	for ray = 0, 7 do
		k.Spin(k.Spike(C(pivot) * A(0, 0, ray * PI / 4) * C(0, 0.6, 0), 0.32, 0.5, 0.14, GOLD, false, "Metal"), 0.8, pivot)
	end
	k.Disc(0.75, 0.16, V(0, 0.35, -0.56), accent, "Neon")
end

function Heroes.MirageDancer(k, main, accent)
	Pieces.human(k, { Skin = BROWN, Top = main, Trim = GOLD, Pants = accent, Boots = GOLD, Sleeve = main, Glove = GOLD })
	Pieces.collar(k, GOLD)
	Pieces.robe(k, shade(main, 0.1), GOLD)
	Pieces.eyes(k, accent, INK, 0.05, true)
	k.Block(V(1.64, 0.5, 0.06), V(0, 1.12, -0.79), accent, "Flat") -- a veil
	local hair = rgb(60, 35, 70)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.62, 0.5, 1, 0 }, { 0.62, 0.5, 1, 0 } })
	for _, side in { -1, 0, 1 } do
		Pieces.strand(k, C(side * 0.5, 2, 1) * A(-0.2, 0, side * 0.2), 4, 0.6, 0.8, 0.05, hair, main)
	end
	-- A crown of hanging gold and a gem.
	k.Block(V(1.84, 0.18, 1.76), V(0, 2.4, 0.02), GOLD, "Metal")
	k.Block(V(0.36, 0.36, 0.14), C(0, 2.42, -0.95) * A(0, 0, PI / 4), accent, "Neon")
	for _, side in { -1, 1 } do
		k.Spike(C(side * 0.45, 2.45, -0.85) * A(0, 0, side * -0.25), 0.4, 0.9, 0.12, GOLD, side < 0, "Metal")
	end
	-- Seven veils of light that float around her.
	local pivot = V(0, 0, 0)
	for veil = 0, 6 do
		local at = C(pivot) * A(0, veil * PI * 2 / 7, 0) * C(0, math.sin(veil * 2) * 0.5, 2)
		local color = accent:Lerp(rgb(120, 230, 255), veil / 6)
		local cloth = k.Block(V(0.7, 1.5, 0.07), at * C(0, -0.5, 0.3) * A(0.2, 0.4, 0.15), color, "Flat")
		cloth.Transparency = 0.35
		k.Spin(cloth, 0.6, pivot, V(0, 1, 0))
	end
	for _, side in { -1, 1 } do
		Pieces.arc(k, C(side * 1.2, -1, -0.5) * A(0, PI / 2, 0), 0.6, 360, 9, 0.16, GOLD, "Metal")
	end
end

function Heroes.LastBell(k, main, accent)
	local bronze, night = rgb(190, 135, 70), rgb(52, 46, 74)
	Pieces.human(k, { Skin = rgb(236, 226, 232), Top = night, Trim = accent, Pants = night, Boots = bronze, Sleeve = main, Glove = bronze })
	-- Armour made from broken bells.
	k.Block(V(1.75, 0.95, 1.2), V(0, 0.4, 0), bronze, "Metal")
	k.Block(V(0.14, 0.95, 0.1), C(0.2, 0.4, -0.62) * A(0, 0, 0.35), accent, "Neon")
	for _, side in { -1, 1 } do
		k.Block(V(1, 0.55, 1.15), C(side * 1.25, 0.95, 0) * A(0, 0, side * -0.2), bronze, "Metal")
		k.Block(V(1.25, 0.2, 1.4), C(side * 1.32, 0.62, 0) * A(0, 0, side * -0.2), accent, "Neon")
		k.Block(V(0.24, 0.5, 0.24), C(side * 1.4, 0.35, -0.5), night, "Metal")
	end
	Pieces.coatTails(k, main, accent)
	Pieces.eyes(k, accent, main, 0.2, true)
	Pieces.mouth(k)
	Pieces.hair(k, main)
	Pieces.fringe(k, main, { { -0.62, 0.55, 1.25, 0.03 }, { -0.2, 0.5, 0.95, 0.12 }, { 0.25, 0.5, 0.6, -0.2 }, { 0.62, 0.5, 1.05, 0 } })
	Pieces.locks(k, main, 1.6)
	k.Block(V(0.1, 0.55, 0.05), V(0.36, 1.2, -0.78), accent, "Neon")
	for index = -1, 1 do
		Pieces.strand(k, C(index * 0.5, 2.1, 1) * A(-0.3, 0, index * 0.2), 4, 0.55, 0.85, 0.06, main, accent)
	end
	-- A cracked bell hangs behind him, and small ones turn around it.
	local pivot = V(0, 2.6, 2)
	k.Block(V(1.3, 0.5, 1.3), C(pivot) * C(0, 1.15, 0), bronze, "Metal")
	k.Block(V(2, 1.3, 1.6), C(pivot) * C(0, 0.35, 0), bronze, "Metal")
	k.Block(V(2.5, 0.9, 1.9), C(pivot) * C(0, -0.65, 0), bronze, "Metal")
	k.Block(V(3.1, 0.32, 2.2), C(pivot) * C(0, -1.2, 0), accent, "Neon")
	k.Block(V(0.14, 2.1, 2), C(pivot) * C(0.5, -0.1, 0) * A(0, 0, 0.3), accent, "Neon")
	for bell = 0, 7 do
		local at = C(pivot) * A(0, 0, bell * PI / 4) * C(0, 2.5, 0)
		k.Spin(k.Block(V(0.42, 0.42, 0.42), at, GOLD, "Metal"), 0.5, pivot)
		k.Spin(k.Block(V(0.62, 0.13, 0.55), at * C(0, -0.24, 0), accent, "Neon"), 0.5, pivot)
	end
	-- A blade with a row of ringing notches.
	local at = C(1.25, -0.95, -0.45) * A(-0.25, 0, -0.1)
	Pieces.sword(k, at, 3.2, 0.5, night, bronze, bronze)
	k.Block(V(0.16, 3.1, 0.14), at * C(0.18, 2.05, 0), accent, "Neon")
	for notch = 0, 3 do
		k.Spike(at * C(-0.22, 0.9 + notch * 0.75, 0) * A(0, 0, 1), 0.3, 0.5, 0.1, accent, false, "Neon")
	end
end

-- 3. Shardmoon ---------------------------------------------------------------

function Heroes.SporeCadet(k, main, accent)
	Pieces.robot(k, WHITE, IRON, accent)
	k.Block(V(1.35, 1.1, 1.25), V(0, 1.55, 0), rgb(245, 235, 220))
	for _, side in { -1, 1 } do
		k.Block(V(0.26, 0.42, 0.06), V(side * 0.3, 1.5, -0.65), INK, "Face")
		k.Block(V(0.1, 0.14, 0.05), V(side * 0.3 + 0.05, 1.6, -0.69), WHITE, "Face")
		k.Block(V(0.24, 0.1, 0.05), V(side * 0.45, 1.24, -0.64), rgb(255, 150, 160), "Face")
	end
	-- A mushroom cap with glowing spots.
	k.Block(V(2.7, 0.55, 2.6), V(0, 2.35, 0), main)
	k.Block(V(2.1, 0.5, 2), V(0, 2.8, 0), main)
	k.Block(V(1.2, 0.35, 1.2), V(0, 3.18, 0), shade(main, 0.12))
	for _, spot in { V(-0.7, 2.4, -1.32), V(0.6, 2.35, -1.32), V(0, 2.85, -1.02), V(1.36, 2.4, 0.2), V(-1.36, 2.4, 0.3) } do
		k.Ball(0.42, spot, accent, "Neon")
	end
	k.Block(V(1.1, 1.2, 0.5), V(0, 0.3, 0.78), main)
	k.Disc(0.5, 0.14, V(0, 0.35, -0.55), accent, "Neon")
end

function Heroes.CraterBoxer(k, main, accent)
	local stone = rgb(120, 108, 150)
	Pieces.human(k, { Skin = main, Top = stone, Trim = accent, Pants = INK, Boots = stone, Sleeve = main })
	Pieces.eyes(k, accent, INK, 0.3, true)
	Pieces.mouth(k, true)
	-- A head of stone plates, and fists like boulders.
	k.Block(V(1.75, 0.5, 1.65), V(0, 2.48, 0), stone)
	k.Block(V(0.5, 0.65, 1.7), V(0, 2.75, 0), accent, "Neon")
	for _, side in { -1, 1 } do
		k.Block(V(0.5, 0.45, 1.3), C(side * 0.6, 2.8, 0) * A(0, 0, side * -0.3), stone, "Flat")
		k.Block(V(0.9, 0.95, 1), V(side * 1.22, -0.85, -0.2), stone)
		k.Block(V(0.94, 0.14, 1.04), V(side * 1.22, -0.6, -0.2), accent, "Neon")
		k.Block(V(0.75, 0.45, 0.9), C(side * 1.08, 0.9, 0) * A(0, 0, side * -0.3), stone, "Flat")
	end
	k.Block(V(0.75, 0.4, 0.1), V(0, -0.62, -0.52), GOLD, "Metal")
end

function Heroes.TidePilot(k, main, accent)
	Pieces.human(k, { Skin = rgb(190, 225, 245), Top = WHITE, Trim = main, Pants = WHITE, Boots = main, Glove = main })
	k.Block(V(1, 0.7, 0.1), V(0, 0.3, -0.47), main, "Flat")
	Pieces.eyes(k, accent, main, -0.08, true)
	Pieces.mouth(k, true)
	-- A jellyfish for a helmet, with trailing ribbons.
	k.Block(V(2.1, 0.5, 2.05), V(0, 2.5, 0), main)
	k.Block(V(1.7, 0.5, 1.65), V(0, 2.95, 0), shade(main, 0.2))
	k.Block(V(1, 0.3, 1), V(0, 3.3, 0), accent, "Neon")
	for index = 0, 7 do
		local at = C(0, 2.3, 0) * A(0, index * PI / 4 + PI / 8, 0) * C(0, 0, 0.98)
		if math.cos(index * PI / 4 + PI / 8) > -0.8 then -- none in front of the face
			Pieces.strand(k, at * A(-0.12, 0, 0), 3, 0.26, 0.7, 0.05, if index % 2 == 0 then main else accent, WHITE, 0.12)
		end
	end
	k.Ball(0.75, V(1.2, -0.9, -0.5), accent, "Neon")
	k.Block(V(1.1, 1.3, 0.5), V(0, 0.2, 0.75), main)
end

function Heroes.PrismHunter(k, main, accent)
	Pieces.human(k, { Skin = rgb(120, 85, 150), Top = INK, Trim = accent, Pants = INK, Boots = main, Sleeve = main, Glove = INK })
	Pieces.eyes(k, accent, WHITE, 0.25, true)
	Pieces.mask(k, INK)
	-- Quills of crystal instead of hair, in every colour.
	local colors = { rgb(255, 110, 190), rgb(255, 200, 90), rgb(110, 255, 190), rgb(110, 190, 255), rgb(190, 130, 255) }
	k.Block(V(1.74, 0.42, 1.66), V(0, 2.5, 0.04), main, "Flat")
	k.Block(V(1.74, 1.3, 0.32), V(0, 1.85, 0.8), main, "Flat")
	for row = 0, 2 do
		for index = -2, 2 do
			local at = C(index * 0.36, 2.62 - row * 0.45, 0.1 + row * 0.45) * A(0.5 + row * 0.45, 0, index * -0.22)
			k.Spike(at, 0.34, 1.35 - math.abs(index) * 0.15, 0.24, colors[(index + row + 2) % 5 + 1], index < 0, "Neon")
		end
	end
	k.Block(V(1.7, 0.4, 1.35), V(0, 0.88, 0), main, "Flat")
	Pieces.strand(k, C(0.3, 0.8, 0.7) * A(-0.7, 0, -0.2), 3, 0.5, 0.8, 0.08, main, accent, 0.12)
	-- A bow of light.
	Pieces.arc(k, C(1.3, -0.4, -0.6) * A(0, PI / 2, 0) * A(0, 0, PI / 2), 1.6, 150, 9, 0.24, main)
	k.Block(V(0.05, 3, 0.05), C(1.3, -0.4, -0.15), accent, "Neon")
	k.Block(V(0.09, 0.09, 2.2), V(1.3, -0.4, -1.1), WHITE, "Neon")
end

function Heroes.GravityDuke(k, main, accent)
	Pieces.human(k, { Skin = rgb(205, 190, 235), Top = main, Trim = accent, Pants = INK, Boots = main, Glove = WHITE })
	k.Block(V(0.6, 1.4, 0.08), V(0, 0.15, -0.47), WHITE, "Flat")
	Pieces.cape(k, main, accent)
	Pieces.pads(k, main, GOLD, 1.25)
	Pieces.eyes(k, accent, WHITE, 0.15, true)
	Pieces.mouth(k)
	Pieces.hair(k, WHITE)
	Pieces.fringe(k, WHITE, { { -0.5, 0.7, 0.7, 0.5 }, { 0.1, 0.6, 0.6, 0.5 } })
	-- Hair, collar and stones all pulled upwards.
	Pieces.points(k, WHITE, accent, { { -0.6, 2.6, 0.2, 0.1, 0.1, 0.5, 1.1 }, { -0.2, 2.65, 0.2, 0.1, 0.05, 0.55, 1.6 }, { 0.25, 2.65, 0.2, 0.1, -0.05, 0.55, 1.4 }, { 0.62, 2.6, 0.2, 0.1, -0.1, 0.5, 1 } })
	for _, side in { -1, 1 } do
		k.Spike(C(side * 0.8, 0.85, 0.4) * A(0.2, side * 0.4, side * -0.3), 0.95, 1.6, 0.14, main, side < 0)
	end
	local pivot = V(0, -0.2, 0)
	for rock = 0, 7 do
		local at = C(pivot) * A(0, rock * PI / 4, 0) * C(0, math.sin(rock * 1.7) * 1.3, 2.1) * A(rock, rock * 2, 0)
		k.Spin(k.Block(V(0.55, 0.45, 0.5), at, if rock % 2 == 0 then rgb(110, 100, 140) else accent, if rock % 2 == 0 then "Flat" else "Neon"), 0.55, pivot, V(0, 1, 0))
	end
	-- A tiny black hole over the hand.
	local hole = V(1.35, 0.35, -0.9)
	k.Ball(0.75, hole, rgb(8, 5, 16))
	for index = 0, 9 do
		local at = C(hole) * A(0.4, 0, 0.3) * A(0, index * PI / 5, 0) * C(0, 0, 0.68)
		k.Spin(k.Block(V(0.46, 0.06, 0.2), at, accent, "Neon"), 2.5, hole, (A(0.4, 0, 0.3) * V(0, 1, 0)) :: Vector3)
	end
end

function Heroes.StarBreaker(k, main, accent)
	local rock = rgb(58, 48, 84)
	Pieces.human(k, { Skin = main, Top = rock, Trim = GOLD, Pants = INK, Boots = rock, Sleeve = main, Glove = rock })
	-- Cracks of starlight across a body of stone.
	for _, crack in { { -0.35, 0.4, 0.6 }, { 0.3, 0.2, -0.5 }, { 0, -0.25, 0.9 } } do
		k.Block(V(0.12, 0.9, 0.06), C(crack[1], crack[2], -0.47) * A(0, 0, crack[3]), accent, "Neon")
	end
	Pieces.eyes(k, accent, rock, 0.35, true)
	Pieces.mouth(k)
	k.Block(V(0.36, 0.36, 0.08), C(0, 2.15, -0.78) * A(0, 0, PI / 4), accent, "Neon")
	-- Horns like meteors, and a burning mane.
	k.Block(V(1.75, 0.45, 1.65), V(0, 2.5, 0.03), rock)
	for _, side in { -1, 1 } do
		k.Block(V(0.75, 0.6, 0.65), C(side * 0.95, 2.4, 0) * A(0, 0, side * -0.4), rock, "Flat")
		k.Spike(C(side * 1.25, 2.55, 0) * A(-0.15, 0, side * -0.15), 0.55, 1.5, 0.5, rock, side > 0)
		k.Spike(C(side * 1.28, 3, -0.05) * A(-0.15, 0, side * -0.15), 0.3, 1.1, 0.56, accent, side > 0, "Neon")
	end
	for index = -2, 2 do
		Pieces.strand(k, C(index * 0.36, 2.5, 0.85) * A(-1.1, 0, index * 0.16), 4, 0.46, 0.8, 0.14, accent, rgb(255, 90, 160), 0.32)
	end
	-- A second pair of arms, raised, each holding a star.
	for _, side in { -1, 1 } do
		local arm = C(side * 0.85, 0.75, 0.35) * A(0, 0, side * -1.05)
		k.Block(V(0.55, 1.2, 0.6), arm * C(0, 0.6, 0), main, "Flat")
		k.Block(V(0.62, 1, 0.66), arm * C(0, 1.15, 0) * A(0, 0, side * 0.75) * C(0, 0.55, 0), rock, "Flat")
		local star = V(side * 2.45, 2.95, 0.25)
		k.Ball(1, star, WHITE, "Neon")
		for ray = 0, 5 do
			k.Spin(k.Spike(C(star) * A(0, 0, ray * PI / 3) * C(0, 0.35, 0), 0.3, 0.85, 0.14, accent, false, "Neon"), side * 1.4, star)
		end
		k.Block(V(0.95, 0.5, 1.1), C(side * 1.15, 0.95, -0.05) * A(0, 0, side * -0.25), rock)
	end
	-- A hammer with a broken star for a head.
	local at = C(1.35, -1, -0.5) * A(0, 0, -PI + 0.25) -- hangs down, so it never hides the face
	k.Block(V(0.24, 3.2, 0.24), at * C(0, -0.4, 0), GOLD, "Metal")
	k.Block(V(1.9, 1.05, 1.05), at * C(0, 1.4, 0), rock)
	k.Block(V(0.34, 1.12, 1.12), at * C(0.35, 1.4, 0) * A(0, 0, 0.3), accent, "Neon")
	k.Spike(at * C(-0.9, 1.4, 0) * A(0, 0, PI / 2), 1, 0.9, 0.9, accent, false, "Neon")
end

return Heroes
