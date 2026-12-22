--!strict
-- What every hero looks like. All of them are our own characters. Each design draws one hero
-- around 0, facing -Z. The shared parts are in Pieces, and the glows and magic in Effects.

local Kit = require(script.Parent.Kit)
local Pieces = require(script.Parent.Pieces)

type Kit = Kit.Kit
type Design = (k: Kit, main: Color3, accent: Color3) -> ()

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local shade = Pieces.shade

local LIGHT, TAN, BROWN = rgb(255, 219, 188), rgb(236, 184, 140), rgb(168, 112, 78)
local WHITE, INK = rgb(248, 248, 255), rgb(30, 26, 40)
local STEEL, IRON = rgb(205, 215, 230), rgb(85, 88, 105)
local GOLD, WOOD = rgb(255, 205, 80), rgb(140, 92, 58)

local Designs: { [string]: Design } = {}

-- Level 1 ------------------------------------------------------------------

function Designs.RookieNinja(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = accent, Pants = shade(main, -0.2), Boots = INK, Glove = rgb(235, 225, 210) })
	Pieces.collar(k, shade(main, 0.2))
	Pieces.eyes(k, rgb(255, 140, 50), rgb(95, 60, 45), 0.2)
	Pieces.mouth(k, true)
	local hair = rgb(110, 68, 48)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.5, 0.5, 0.75, 0.2 }, { 0, 0.5, 0.85, -0.1 }, { 0.5, 0.5, 0.7, -0.25 } })
	Pieces.points(k, hair, shade(hair, 0.25), { { -0.5, 2.6, 0, 0.3, 0.6, 0.7, 0.8 }, { 0.1, 2.65, -0.1, 0.1, 0.1, 0.7, 0.9 }, { 0.6, 2.6, 0.2, 0.4, -0.6, 0.7, 0.8 }, { 0, 2.5, 0.7, 1, 0, 0.8, 0.8 } })
	-- A scarf with two tails in the wind.
	k.Block(V(1.7, 0.42, 1.4), V(0, 0.86, 0), accent, "Flat")
	Pieces.strand(k, C(-0.35, 0.8, 0.7) * A(-0.9, 0, 0.15), 2, 0.5, 0.75, -0.25, accent, shade(accent, -0.2), 0.12)
	Pieces.strand(k, C(0.3, 0.8, 0.7) * A(-0.6, 0, -0.15), 2, 0.45, 0.65, -0.2, shade(accent, -0.1), shade(accent, -0.25), 0.12)
end

function Designs.BambooBlade(k, main, accent)
	Pieces.human(k, { Skin = TAN, Top = main, Trim = accent, Pants = shade(main, -0.35), Boots = WOOD, Sleeve = shade(main, 0.12) })
	Pieces.collar(k, accent)
	Pieces.robe(k, shade(main, -0.35), accent)
	Pieces.eyes(k, rgb(90, 200, 90), rgb(35, 70, 45), 0.12)
	Pieces.mouth(k)
	local hair = rgb(45, 90, 60)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.62, 0.45, 0.95, 0.05 }, { -0.2, 0.4, 0.6, 0.1 }, { 0.2, 0.4, 0.6, -0.1 }, { 0.62, 0.45, 0.95, -0.05 } })
	-- A high ponytail with a leaf.
	k.Block(V(0.5, 0.3, 0.5), C(0, 2.75, 0.7) * A(0.5, 0, 0), accent, "Flat")
	Pieces.strand(k, C(0, 2.95, 0.85) * A(-0.9, 0, 0), 3, 0.65, 0.75, 0.3, hair, shade(hair, 0.35), 0.4)
	k.Spike(C(0.7, 2.6, 0.1) * A(0, 0, -0.9), 0.3, 0.7, 0.1, rgb(130, 220, 90))
	-- A bamboo sword in hand and a straw hat on the back.
	for index = 0, 3 do
		k.Block(V(0.24, 0.72, 0.24), Pieces.Hand * C(0, index * 0.78, 0), if index == 0 then WOOD else rgb(150, 205, 95), "Flat")
		k.Block(V(0.29, 0.08, 0.29), Pieces.Hand * C(0, 0.39 + index * 0.78, 0), rgb(105, 160, 70), "Flat")
	end
	k.Disc(2, 0.14, C(0, 0.2, 0.85), rgb(225, 190, 120))
	k.Disc(1.2, 0.24, C(0, 0.2, 0.98), rgb(205, 165, 95))
end

function Designs.InkWitch(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = accent, Pants = INK, Boots = INK, Glove = INK })
	Pieces.robe(k, main, accent)
	Pieces.eyes(k, accent, rgb(200, 205, 225), -0.05, true)
	Pieces.mouth(k, true)
	local hair = rgb(228, 230, 245)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.6, 0.5, 0.9, 0.05 }, { -0.1, 0.55, 0.65, 0.15 }, { 0.5, 0.5, 0.8, -0.1 } })
	-- Long hair dipped in ink.
	for _, side in { -1, 1 } do
		Pieces.strand(k, C(side * 0.75, 1.6, 0.75) * A(-0.15, 0, side * 0.12), 3, 0.6, 0.75, 0.05, hair, accent)
		Pieces.strand(k, C(side * 0.9, 1.9, -0.45), 1, 0.3, 0.8, 0, hair, accent)
	end
	-- A tall bent hat.
	k.Disc(2.7, 0.16, C(0, 2.62, 0) * A(PI / 2 - 0.08, 0, 0), INK)
	k.Block(V(1.56, 0.3, 1.5), V(0, 2.82, 0), accent, "Neon")
	k.Block(V(1.4, 0.6, 1.36), C(0, 3.2, 0.05) * A(0.08, 0, 0), main, "Flat")
	k.Block(V(1, 0.6, 1), C(0.1, 3.7, 0.2) * A(0.25, 0, -0.2), main, "Flat")
	k.Spike(C(0.2, 3.9, 0.3) * A(0.5, 0, -0.7), 0.8, 1.1, 0.7, main)
	-- A brush as tall as she is, wet with glowing ink.
	k.Block(V(0.2, 4.2, 0.2), C(1.35, -0.4, -0.35), WOOD, "Flat")
	k.Block(V(0.42, 0.3, 0.42), C(1.35, 1.75, -0.35), GOLD, "Metal")
	k.Block(V(0.55, 0.55, 0.55), C(1.35, 2.15, -0.35), INK, "Flat")
	k.Spike(C(1.35, 2.4, -0.35), 0.5, 0.75, 0.5, accent, false, "Neon")
	k.Block(V(0.7, 0.9, 0.3), C(-0.95, -0.7, 0.3) * A(0, 0.4, 0), rgb(120, 70, 60), "Flat")
end

function Designs.GearGuardian(k, main, accent)
	local copper = rgb(196, 120, 72)
	Pieces.robot(k, main, IRON, accent)
	-- A helmet with a glowing visor and horns.
	k.Block(V(1.6, 1.45, 1.5), V(0, 1.75, 0), copper)
	k.Block(V(1.3, 0.34, 0.1), V(0, 1.75, -0.76), INK, "Face")
	for _, side in { -1, 1 } do
		k.Block(V(0.4, 0.24, 0.08), C(side * 0.32, 1.75, -0.8) * A(0, 0, side * 0.2), accent, "Neon")
		k.Spike(C(side * 0.8, 2.2, 0) * A(0, 0, side * -0.8), 0.5, 1.3, 0.4, GOLD, side < 0, "Metal")
		k.Block(V(0.24, 0.6, 0.3), V(side * 0.62, 1.2, -0.72), GOLD, "Metal")
		-- Gears for shoulders.
		k.Disc(1.35, 0.34, C(side * 1.4, 0.75, 0) * A(0, PI / 2, 0), GOLD, "Metal")
		k.Disc(0.6, 0.44, C(side * 1.42, 0.75, 0) * A(0, PI / 2, 0), accent, "Neon")
		for tooth = 0, 3 do
			k.Block(V(0.3, 1.65, 0.3), C(side * 1.4, 0.75, 0) * A(tooth * PI / 4, 0, 0), copper, "Metal")
		end
		k.Block(V(0.85, 0.85, 0.95), V(side * 1.2, -0.75, -0.08), main, "Flat")
	end
	k.Block(V(0.3, 0.7, 1.3), V(0, 2.55, 0), GOLD, "Metal")
	k.Disc(0.95, 0.14, V(0, 0.35, -0.56), GOLD, "Metal")
	k.Disc(0.6, 0.16, V(0, 0.35, -0.6), accent, "Neon")
	-- A great gear turning on the back.
	local pivot = V(0, 0.9, 0.95)
	k.Spin(k.Disc(2.6, 0.2, pivot, copper, "Metal"), 0.8, pivot)
	for tooth = 0, 4 do
		k.Spin(k.Block(V(0.42, 3.2, 0.2), C(pivot) * A(0, 0, tooth * PI / 5), GOLD, "Metal"), 0.8, pivot)
	end
	k.Disc(0.9, 0.3, pivot, accent, "Neon")
end

function Designs.MoonlitMaster(k, main, accent)
	local night = rgb(48, 52, 105)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = accent, Pants = night, Boots = shade(main, -0.12), Glove = night })
	Pieces.collar(k, night)
	Pieces.coatTails(k, main, accent)
	Pieces.pads(k, night, STEEL, 1)
	Pieces.eyes(k, accent, rgb(215, 220, 245), 0.18, true)
	Pieces.mask(k, night)
	local hair = rgb(236, 240, 255)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.65, 0.5, 1.1, 0.02 }, { -0.25, 0.5, 0.8, 0.12 }, { 0.2, 0.45, 0.6, -0.15 }, { 0.65, 0.5, 1.05, -0.02 } })
	Pieces.locks(k, hair, 1.7)
	Pieces.points(k, hair, accent, { { -0.5, 2.6, 0.2, 0.7, 0.4, 0.6, 0.7 }, { 0.5, 2.6, 0.2, 0.7, -0.4, 0.6, 0.7 } })
	k.Block(V(0.44, 0.34, 0.44), C(0, 2.7, 0.8) * A(0.5, 0, 0), accent, "Neon")
	for _, side in { -1, 0, 1 } do
		Pieces.strand(k, C(side * 0.35, 2.75, 1) * A(-0.55, 0, side * 0.2), 4, 0.42, 0.85, 0.12, hair, accent)
	end
	-- A crescent moon on the brow, and a great one behind.
	Pieces.arc(k, C(0, 2.62, -0.95) * A(0, 0, PI), 0.3, 200, 5, 0.17, accent, "Neon")
	Pieces.arc(k, C(0, 1.5, 1.7) * A(0, 0, -1.9), 2.3, 250, 15, 0.8, rgb(235, 240, 255), "Neon")
	-- Two curved moon blades.
	for _, side in { -1, 1 } do
		k.Block(V(0.17, 0.8, 0.17), C(side * 1.16, -0.95, -0.25) * A(-0.9, 0, 0), night, "Flat")
		Pieces.arc(k, C(side * 1.16, -0.95, -0.9) * A(0, PI / 2, 0) * A(0, 0, -0.6), 0.85, 170, 7, 0.34, accent, "Neon")
	end
end

-- Level 2 ------------------------------------------------------------------

function Designs.DuskSquire(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = accent, Pants = rgb(70, 60, 95), Boots = rgb(95, 90, 115), Glove = STEEL })
	k.Block(V(1.56, 1, 1), V(0, 0.32, 0), STEEL)
	Pieces.pads(k, STEEL, accent, 0.9)
	Pieces.eyes(k, rgb(190, 110, 220), rgb(120, 70, 130), 0.05)
	Pieces.mouth(k, true)
	local hair = rgb(150, 95, 170)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.6, 0.55, 0.85, 0.1 }, { -0.1, 0.6, 0.95, 0.35 }, { 0.5, 0.55, 0.7, -0.1 } })
	Pieces.locks(k, hair, 1.15)
	Pieces.points(k, hair, accent, { { 0, 2.6, 0, 0.5, -0.2, 0.4, 0.6 } })
	k.Disc(1.7, 0.16, V(0, 0, 0.95), main)
	k.Disc(1.3, 0.2, V(0, 0, 0.98), STEEL, "Metal")
	Pieces.star(k, C(0, 0, 1.12), 0.9, accent, "Flat")
	Pieces.sword(k, Pieces.Hand, 1.7, 0.32, STEEL, main, accent)
end

function Designs.PetalMage(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = WHITE, Trim = accent, Pants = WHITE, Boots = shade(main, -0.15), Sleeve = main })
	Pieces.collar(k, main)
	-- A skirt of petals.
	for index = 0, 7 do
		local turn = A(0, index * PI / 4, 0)
		k.Spike(C(0, -0.6, 0) * turn * C(0, 0, 0.42) * A(PI - 0.5, 0, 0), 0.85, 1.35, 0.14, if index % 2 == 0 then main else shade(main, 0.35), index % 2 == 0)
	end
	Pieces.eyes(k, rgb(90, 200, 120), rgb(200, 100, 150), -0.1)
	Pieces.mouth(k, true)
	local hair = rgb(255, 165, 205)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.6, 0.5, 0.8, 0.1 }, { -0.2, 0.45, 0.65, 0.05 }, { 0.2, 0.45, 0.65, -0.05 }, { 0.6, 0.5, 0.8, -0.1 } })
	for _, side in { -1, 1 } do
		k.Ball(0.55, V(side * 0.98, 2.3, 0.3), accent)
		Pieces.strand(k, C(side * 1.05, 2.35, 0.35) * A(-0.1, 0, side * 0.45), 4, 0.55, 0.75, 0.03, hair, WHITE, 0.45)
		-- A flower on each side.
		for petal = 0, 4 do
			k.Spike(C(side * 0.8, 2.72, -0.55) * A(0.5, 0, petal * PI * 0.4), 0.26, 0.42, 0.12, WHITE)
		end
		k.Ball(0.26, V(side * 0.8, 2.74, -0.62), GOLD)
	end
	-- A staff that ends in a blossom.
	k.Block(V(0.16, 3.6, 0.16), C(1.25, -0.5, -0.4), rgb(120, 150, 90), "Flat")
	for petal = 0, 4 do
		k.Spike(C(1.25, 1.55, -0.4) * A(0, 0, petal * PI * 0.4), 0.42, 0.65, 0.2, main)
	end
	k.Ball(0.42, V(1.25, 1.55, -0.45), GOLD, "Neon")
end

function Designs.ClockworkRonin(k, main, accent)
	Pieces.robot(k, main, IRON, accent)
	k.Block(V(1.5, 1.3, 1.4), V(0, 1.65, 0), rgb(60, 48, 52))
	-- A war mask, and a helmet with a crest.
	k.Block(V(1.2, 0.5, 0.2), V(0, 1.25, -0.72), main, "Flat")
	for _, side in { -1, 1 } do
		k.Block(V(0.42, 0.2, 0.08), C(side * 0.33, 1.72, -0.74) * A(0, 0, side * 0.35), accent, "Neon")
		k.Spike(C(side * 0.35, 1.15, -0.8) * A(PI, 0, 0), 0.24, 0.4, 0.14, WHITE, side > 0)
		k.Block(V(0.5, 0.85, 0.12), C(side * 0.98, 1.95, 0.05) * A(0, side * PI / 2, 0) * A(-0.5, 0, 0), main, "Flat")
		k.Spike(C(side * 0.15, 2.45, -0.85) * A(0, 0, side * -0.5), 0.36, 1.5, 0.12, GOLD, side < 0, "Metal")
		-- Layered shoulder plates.
		for row = 0, 2 do
			k.Block(V(0.2, 0.36, 1), C(side * (1.28 + row * 0.13), 0.85 - row * 0.34, 0) * A(0, 0, side * 0.3), if row % 2 == 0 then main else accent, "Flat")
		end
		for row = 0, 1 do
			k.Block(V(0.72, 0.42, 0.14), C(side * 0.42, -1.05 - row * 0.4, -0.55 - row * 0.05), if row == 0 then main else shade(main, -0.2), "Flat")
		end
	end
	k.Block(V(1.9, 0.35, 1.85), V(0, 2.3, 0.05), main)
	k.Block(V(1.4, 0.35, 1.4), V(0, 2.6, 0.05), shade(main, -0.15), "Flat")
	k.Disc(0.42, 0.2, V(0, 2.42, -0.95), accent, "Neon")
	-- A working clock on the chest.
	local clock = V(0, 0.35, -0.62)
	k.Disc(1.05, 0.16, V(0, 0.35, -0.55), GOLD, "Metal")
	k.Disc(0.84, 0.18, V(0, 0.35, -0.57), WHITE)
	k.Spin(k.Block(V(0.08, 0.36, 0.05), C(clock) * C(0, 0.16, -0.06), INK, "Flat"), 3, clock)
	k.Spin(k.Block(V(0.1, 0.26, 0.05), C(clock) * A(0, 0, -1.8) * C(0, 0.1, -0.06), INK, "Flat"), 0.5, clock)
	Pieces.sword(k, Pieces.Back, 2.8, 0.24, STEEL, main, GOLD)
	Pieces.sword(k, Pieces.BackLeft, 2.4, 0.24, STEEL, main, GOLD)
end

function Designs.VioletViper(k, main, accent)
	local dark = rgb(38, 24, 58)
	Pieces.human(k, { Skin = rgb(240, 214, 214), Top = dark, Trim = accent, Pants = dark, Boots = main, Sleeve = main, Glove = dark })
	k.Block(V(1.2, 0.9, 0.08), V(0, 0.25, -0.47), main, "Flat")
	Pieces.eyes(k, accent, main, 0.32, true)
	Pieces.mask(k, dark)
	-- A hood shaped like a snake's, with its own eyes and fangs.
	k.Block(V(1.9, 0.5, 1.85), V(0, 2.58, 0.05), main)
	k.Block(V(1.9, 1.7, 0.4), V(0, 1.85, 0.85), shade(main, -0.15))
	k.Block(V(1.5, 0.35, 0.6), C(0, 2.62, -1.1) * A(-0.25, 0, 0), main, "Flat")
	for _, side in { -1, 1 } do
		k.Block(V(0.3, 1.5, 1.3), C(side * 0.98, 1.85, 0.2) * A(0, 0, side * -0.12), main, "Flat")
		k.Spike(C(side * 1.05, 1.3, 0.7) * A(0, 0, side * -1.2), 1.5, 0.95, 0.2, shade(main, -0.1), side < 0)
		k.Block(V(0.34, 0.2, 0.3), C(side * 0.55, 2.86, -1) * A(0, 0, side * 0.4), accent, "Neon")
		k.Spike(C(side * 0.5, 2.5, -1.25) * A(PI, 0, 0), 0.2, 0.55, 0.16, WHITE, side > 0)
		-- Venom claws.
		for claw = -1, 1 do
			k.Spike(C(side * 1.14 + claw * 0.16, -1, -0.25) * A(PI + 0.5, 0, 0), 0.14, 0.85, 0.1, accent, claw > 0, "Neon")
		end
		Pieces.strand(k, C(side * 0.75, 2.3, -0.75), 1, 0.3, 0.75, 0, rgb(120, 70, 180), accent)
	end
	-- A snake around the shoulders.
	local last = 7
	for index = 0, last do
		local turn = index / last * 1.7 * PI
		k.Ball(0.62 - index * 0.03, V(math.sin(turn) * 1.15, 0.8 + index * 0.05, math.cos(turn) * 0.85), if index % 2 == 0 then accent else shade(accent, -0.35))
	end
	k.Block(V(0.5, 0.36, 0.7), C(1.35, 1.35, -0.55), accent, "Flat")
	k.Block(V(0.56, 0.12, 0.12), C(1.35, 1.42, -0.86), rgb(255, 60, 90), "Neon")
	-- A long tail behind.
	Pieces.strand(k, C(0, -0.6, 0.55) * A(-0.7, 0, 0.2), 4, 0.6, 0.75, -0.22, main, accent, 0.5)
end

function Designs.TwilightEdge(k, main, accent)
	local dusk = rgb(140, 70, 190)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = GOLD, Pants = INK, Boots = main, Glove = INK })
	k.Block(V(0.7, 1.3, 0.08), V(0, 0.2, -0.47), WHITE, "Flat")
	Pieces.collar(k, accent)
	Pieces.coatTails(k, main, accent)
	Pieces.pads(k, main, GOLD, 1.1)
	-- One eye for the day and one for the night.
	Pieces.eyes(k, accent, main, 0.25, true)
	k.Block(V(0.3, 0.45, 0.04), V(0.35, 1.52, -0.785), rgb(110, 170, 255), "Neon")
	Pieces.mouth(k)
	Pieces.hair(k, main)
	Pieces.fringe(k, dusk, { { -0.65, 0.55, 1.15, 0.05 }, { -0.3, 0.5, 0.75, 0.2 }, { 0.15, 0.55, 0.95, 0.3 }, { 0.62, 0.5, 0.95, -0.05 } })
	Pieces.locks(k, dusk, 1.5)
	Pieces.points(k, main, accent, { { -0.55, 2.6, 0, 0.7, 0.7, 0.7, 0.9 }, { 0, 2.65, 0.1, 0.8, 0, 0.8, 1 }, { 0.55, 2.6, 0, 0.7, -0.7, 0.7, 0.9 } })
	for _, side in { -1, 0, 1 } do
		Pieces.strand(k, C(side * 0.5, 2.1, 0.95) * A(-0.35, 0, side * 0.22), 4, 0.6, 0.8, 0.08, main, accent, 0.26)
	end
	-- Half a wing of light and half of night.
	for _, side in { -1, 1 } do
		local color = if side < 0 then accent else rgb(95, 110, 255)
		for feather = 0, 4 do
			local at = C(side * 0.5, 0.7, 1.15) * A(0, side * 0.3, side * (-0.5 - feather * 0.32))
			k.Spike(at * C(0, 0.4, 0), 0.52, 2.7 - feather * 0.32, 0.1, color:Lerp(main, feather * 0.13), side < 0, "Neon")
		end
	end
	-- A greatsword split between dusk and dawn.
	local at = C(1.25, -0.9, -0.5) * A(-0.2, 0, -0.12)
	k.Block(V(0.2, 1.1, 0.2), at, INK, "Flat")
	k.Block(V(1.3, 0.22, 0.4), at * C(0, 0.6, 0), GOLD, "Metal")
	k.Ball(0.36, at * C(0, 0.6, -0.15), accent, "Neon")
	k.Block(V(0.34, 3, 0.14), at * C(-0.17, 2.2, 0), INK, "Metal")
	k.Block(V(0.34, 3, 0.14), at * C(0.17, 2.2, 0), accent, "Neon")
	k.Spike(at * C(-0.17, 3.7, 0), 0.34, 0.7, 0.14, INK, false, "Metal")
	k.Spike(at * C(0.17, 3.7, 0), 0.34, 0.7, 0.14, accent, true, "Neon")
end

-- Level 3 ------------------------------------------------------------------

function Designs.CloudAcolyte(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = accent, Pants = WHITE, Boots = accent, Sleeve = WHITE })
	Pieces.robe(k, main, accent)
	Pieces.eyes(k, rgb(80, 170, 255), rgb(170, 190, 220), -0.15)
	Pieces.mouth(k, true)
	-- Hair like a cloud.
	Pieces.hair(k, WHITE)
	for _, puff in { { 0, 2.85, 0.1, 1.25 }, { -0.7, 2.6, 0, 1 }, { 0.7, 2.6, 0, 1 }, { -0.35, 2.55, -0.6, 0.75 }, { 0.35, 2.6, -0.6, 0.8 }, { 0, 2.3, 0.85, 1.2 }, { -0.85, 1.9, 0.4, 0.75 }, { 0.85, 1.9, 0.4, 0.75 } } do
		k.Ball(puff[4], V(puff[1], puff[2], puff[3]), WHITE:Lerp(main, puff[4] * 0.2))
	end
	for index = -2, 2 do
		k.Ball(0.55, V(index * 0.42, 0.85, -0.42 + math.abs(index) * 0.12), WHITE)
	end
	k.Block(V(0.16, 3.4, 0.16), C(1.25, -0.6, -0.4), WOOD, "Flat")
	Pieces.arc(k, C(1.25, 1.6, -0.4), 0.45, 360, 8, 0.16, accent)
	k.Ball(0.36, V(1.25, 1.6, -0.4), WHITE, "Neon")
end

function Designs.KiteDrone(k, main, accent)
	Pieces.robot(k, accent, IRON, main)
	k.Block(V(1.55, 1.3, 1.4), V(0, 1.7, 0), accent)
	k.Block(V(1.3, 0.62, 0.1), V(0, 1.7, -0.72), INK, "Face")
	for _, side in { -1, 1 } do
		k.Block(V(0.24, 0.36, 0.06), V(side * 0.32, 1.7, -0.78), rgb(120, 230, 255), "Neon")
		k.Disc(0.5, 0.2, C(side * 0.82, 1.7, 0) * A(0, PI / 2, 0), main)
		k.Spike(C(side * 0.55, 2.3, 0.1) * A(0.3, 0, side * -0.3), 0.3, 0.9, 0.2, main, side < 0)
		-- Kite wings with stripes.
		local wing = C(side * 0.4, 0.6, 0.9) * A(0, side * 0.25, side * -1.15)
		k.Spike(wing, 1.5, 2.5, 0.1, main, side > 0)
		k.Spike(wing * C(side * 0.05, 0.3, 0.07), 0.9, 1.6, 0.06, rgb(255, 215, 90), side > 0)
		k.Block(V(0.1, 2.7, 0.14), wing * C(side * 0.7, 1.3, 0), WOOD, "Flat")
	end
	k.Disc(0.6, 0.16, V(0, 0.35, -0.55), main, "Neon")
	-- A tail with bows.
	for index = 0, 3 do
		local at = C(0, -0.7 - index * 0.55, 0.85 + index * 0.3)
		k.Block(V(0.08, 0.6, 0.08), at * A(-0.5, 0, 0), WHITE, "Flat")
		k.Spike(at * A(0, 0, PI / 2), 0.4, 0.42, 0.08, if index % 2 == 0 then main else rgb(255, 215, 90))
		k.Spike(at * A(0, 0, -PI / 2), 0.4, 0.42, 0.08, if index % 2 == 0 then main else rgb(255, 215, 90), true)
	end
end

function Designs.GaleRunner(k, main, accent)
	Pieces.human(k, { Skin = BROWN, Top = main, Trim = accent, Pants = rgb(35, 60, 75), Boots = accent, Sleeve = rgb(35, 60, 75), Glove = main })
	k.Block(V(0.3, 1.5, 0.96), C(0.2, 0.1, 0) * A(0, 0, 0.5), accent, "Flat")
	Pieces.eyes(k, rgb(70, 235, 215), rgb(150, 235, 215), 0.25, true)
	Pieces.mouth(k, true)
	local hair = rgb(165, 245, 220)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.6, 0.55, 0.7, 0.45 }, { -0.1, 0.55, 0.75, 0.5 }, { 0.4, 0.55, 0.65, 0.5 } })
	-- Hair and scarf blown straight back.
	Pieces.points(k, hair, main, { { -0.6, 2.5, 0.2, 1.25, 0.3, 0.6, 1.5 }, { 0, 2.65, 0.1, 1.05, 0, 0.8, 1.9 }, { 0.6, 2.5, 0.2, 1.25, -0.3, 0.6, 1.5 }, { -0.3, 2, 0.8, 1.6, 0.15, 0.6, 1.3 }, { 0.3, 2, 0.8, 1.6, -0.15, 0.6, 1.3 } })
	-- Goggles pushed up on the forehead.
	k.Block(V(1.8, 0.2, 1.7), V(0, 2.3, 0.02), INK, "Flat")
	for _, side in { -1, 1 } do
		k.Disc(0.58, 0.2, C(side * 0.34, 2.4, -0.98), GOLD, "Metal")
		k.Disc(0.42, 0.22, C(side * 0.34, 2.4, -1), rgb(120, 255, 235), "Neon")
		Pieces.strand(k, C(side * 0.35, 0.85, 0.65) * A(-1.25, 0, side * 0.25), 4, 0.46, 0.85, 0.06, accent, main, 0.1)
	end
	k.Block(V(1.7, 0.4, 1.35), V(0, 0.88, 0), accent, "Flat")
	-- A war fan open in the hand.
	for rib = -3, 3 do
		k.Spike(C(1.2, -0.85, -0.4) * A(-0.3, 0, rib * -0.27) * C(0, 0.25, 0), 0.44, 1.7, 0.08, if rib % 2 == 0 then accent else main, rib < 0)
	end
end

function Designs.HorizonKnight(k, main, accent)
	local sun = rgb(255, 225, 130)
	Pieces.human(k, { Skin = TAN, Top = main, Trim = GOLD, Pants = shade(main, -0.35), Boots = STEEL, Sleeve = main, Glove = STEEL })
	k.Block(V(1.6, 1.15, 1.05), V(0, 0.28, 0), STEEL)
	Pieces.pads(k, main, GOLD, 1.35)
	Pieces.cape(k, main, accent)
	Pieces.eyes(k, rgb(255, 165, 50), rgb(200, 130, 60), 0.2, true)
	Pieces.mouth(k)
	local hair = rgb(255, 205, 105)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.62, 0.5, 0.95, 0.1 }, { -0.2, 0.5, 0.7, 0.25 }, { 0.25, 0.5, 0.8, -0.2 }, { 0.62, 0.5, 0.95, -0.1 } })
	Pieces.points(k, hair, accent, { { -0.6, 2.55, 0.1, 0.5, 0.7, 0.6, 0.7 }, { 0.6, 2.55, 0.1, 0.5, -0.7, 0.6, 0.7 }, { 0, 2.6, 0.5, 0.9, 0, 0.8, 0.9 } })
	-- A crown like the rising sun, and a sunrise on the chest.
	k.Block(V(1.82, 0.2, 1.74), V(0, 2.42, 0.02), GOLD, "Metal")
	for ray = -2, 2 do
		k.Spike(C(ray * 0.3, 2.5, -0.92) * A(-0.1, 0, ray * -0.22), 0.26, 0.85 - math.abs(ray) * 0.16, 0.12, GOLD, ray < 0, "Metal")
		k.Spike(C(0, 0.1, -0.56) * A(0, 0, ray * -0.5) * C(0, 0.28, 0), 0.2, 0.42, 0.08, accent, ray < 0, "Neon")
	end
	k.Disc(0.56, 0.12, V(0, 0.1, -0.56), sun, "Neon")
	-- A greatsword with a sun for a guard.
	local at = C(1.25, -0.9, -0.5) * A(-0.2, 0, -0.1)
	k.Block(V(0.2, 1, 0.2), at, main, "Flat")
	k.Disc(0.8, 0.3, at * C(0, 0.7, 0), GOLD, "Metal")
	k.Disc(0.5, 0.36, at * C(0, 0.7, 0), sun, "Neon")
	k.Block(V(0.6, 2.7, 0.12), at * C(0, 2.3, 0), STEEL, "Metal")
	k.Block(V(0.2, 2.6, 0.16), at * C(0, 2.3, 0), accent, "Neon")
	k.Spike(at * C(0, 3.65, 0), 0.6, 0.8, 0.12, STEEL, false, "Metal")
end

function Designs.CometSage(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = GOLD, Pants = main, Boots = INK, Glove = WHITE })
	Pieces.robe(k, main, accent)
	Pieces.collar(k, WHITE)
	Pieces.pads(k, WHITE, GOLD, 1.1)
	Pieces.eyes(k, accent, rgb(120, 220, 240), 0.05, true)
	Pieces.mouth(k)
	-- Hair that streams behind like a comet's tail.
	local hair = rgb(150, 235, 255)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.65, 0.5, 1.1, 0.05 }, { -0.25, 0.5, 0.75, 0.15 }, { 0.2, 0.5, 0.65, -0.15 }, { 0.65, 0.5, 1.1, -0.05 } })
	Pieces.locks(k, hair, 1.9)
	for index = -2, 2 do
		Pieces.strand(k, C(index * 0.36, 2.4 - math.abs(index) * 0.2, 0.9) * A(-0.95, 0, index * 0.14), 4, 0.46, 0.85, 0.12, hair, rgb(70, 110, 255), 0.3)
	end
	-- A golden circlet with a star, and a high collar.
	k.Block(V(1.84, 0.16, 1.74), V(0, 2.3, 0.02), GOLD, "Metal")
	Pieces.star(k, C(0, 2.55, -1.02), 0.85, GOLD)
	for _, side in { -1, 1 } do
		k.Spike(C(side * 0.75, 0.8, 0.45) * A(0.15, side * 0.4, side * -0.35), 0.9, 1.5, 0.14, main, side < 0)
	end
	-- Planets on a ring around him.
	local pivot = V(0, 0.2, 0)
	for index = 0, 13 do
		local turn = A(0.22, 0, 0.18) * A(0, index * PI / 7, 0)
		k.Spin(k.Block(V(0.95, 0.07, 0.07), C(pivot) * turn * C(0, 0, 2.05), accent, "Neon"), 0.5, pivot, (A(0.22, 0, 0.18) * V(0, 1, 0)) :: Vector3)
	end
	for index, planet in { { 0.75, rgb(255, 150, 90) }, { 0.55, rgb(120, 255, 180) }, { 0.42, rgb(255, 120, 200) } } do
		local turn = A(0.22, 0, 0.18) * A(0, index * PI * 0.66, 0)
		k.Spin(k.Ball(planet[1] :: number, C(pivot) * turn * C(0, 0, 2.05), planet[2] :: Color3, "Neon"), 0.5, pivot, (A(0.22, 0, 0.18) * V(0, 1, 0)) :: Vector3)
	end
	-- A staff with a comet caught on top.
	k.Block(V(0.18, 4, 0.18), C(1.3, -0.4, -0.45), rgb(60, 60, 95), "Flat")
	k.Ball(0.75, V(1.3, 2.05, -0.45), WHITE, "Neon")
	Pieces.arc(k, C(1.3, 2.05, -0.45), 0.62, 240, 7, 0.2, GOLD, "Metal")
	k.Spike(C(1.3, 2.05, -0.2) * A(1, 0, 0), 0.6, 1.6, 0.3, accent, false, "Neon")
end

-- Level 4 ------------------------------------------------------------------

function Designs.ScrapBot(k, main, accent)
	local rust = rgb(165, 95, 60)
	Pieces.robot(k, main, IRON, accent)
	k.Block(V(1.65, 1.3, 1.45), V(0, 1.7, 0), main)
	k.Block(V(0.6, 0.7, 0.06), V(-0.5, 2, -0.74), rust, "Flat")
	-- One big eye and one small.
	k.Disc(0.85, 0.16, V(-0.33, 1.72, -0.76), INK)
	k.Disc(0.62, 0.2, V(-0.33, 1.72, -0.78), accent, "Neon")
	k.Disc(0.5, 0.16, V(0.45, 1.68, -0.76), INK)
	k.Disc(0.3, 0.2, V(0.45, 1.68, -0.78), rgb(120, 230, 255), "Neon")
	k.Block(V(0.8, 0.12, 0.06), C(0, 1.22, -0.74) * A(0, 0, 0.12), INK, "Face")
	k.Block(V(0.1, 0.9, 0.1), C(0.45, 2.75, 0) * A(0, 0, -0.25), IRON, "Metal")
	k.Ball(0.34, V(0.56, 3.2, 0), accent, "Neon")
	k.Disc(0.8, 0.3, C(0.95, 1.7, 0) * A(0, PI / 2, 0), rust)
	k.Block(V(0.7, 0.7, 0.08), C(0.35, 0.4, -0.54) * A(0, 0, 0.2), rust, "Flat")
	k.Block(V(1.2, 0.9, 0.5), V(0, 0.3, 0.75), rust, "Flat")
	for _, side in { -1, 1 } do
		k.Block(V(0.24, 1, 0.24), V(side * 0.4, 1, 0.95), IRON, "Metal")
	end
	-- A giant spanner.
	k.Block(V(0.26, 2.3, 0.2), Pieces.Hand * C(0, 0.6, 0), STEEL, "Metal")
	Pieces.arc(k, Pieces.Hand * C(0, 2.1, 0) * A(0, 0, PI), 0.36, 270, 6, 0.3, STEEL, "Metal")
end

function Designs.EmberShade(k, main, accent)
	Pieces.human(k, { Skin = TAN, Top = main, Trim = accent, Pants = INK, Boots = main, Sleeve = INK, Glove = main })
	Pieces.collar(k, accent)
	Pieces.eyes(k, rgb(255, 170, 50), main, 0.32, true)
	Pieces.mask(k, INK)
	-- Black hair that burns at the tips.
	local hair = rgb(48, 32, 38)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.62, 0.5, 0.9, 0.05 }, { -0.2, 0.5, 0.7, 0.2 }, { 0.3, 0.55, 0.85, -0.2 } })
	Pieces.points(k, hair, accent, { { -0.6, 2.55, 0, 0.3, 0.8, 0.6, 0.8 }, { -0.25, 2.65, 0, 0.3, 0.25, 0.6, 1.1 }, { 0.3, 2.65, 0, 0.3, -0.25, 0.6, 1.2 }, { 0.65, 2.55, 0, 0.3, -0.8, 0.6, 0.8 }, { 0, 2.55, 0.6, 1, 0, 0.7, 1.1 } })
	-- A torn hooded cloak around the neck.
	k.Block(V(1.95, 0.5, 1.55), V(0, 0.86, 0.05), main, "Flat")
	for index = -1, 1 do
		Pieces.strand(k, C(index * 0.55, 0.75, 0.65) * A(-0.35, 0, index * 0.12), 2, 0.55, 0.85, 0.08, main, accent, 0.12)
	end
	-- Two sickles with hot edges.
	for _, side in { -1, 1 } do
		local at = C(side * 1.14, -0.95, -0.3) * A(-0.5, 0, 0)
		k.Block(V(0.15, 1.5, 0.15), at * C(0, 0.3, 0), WOOD, "Flat")
		Pieces.arc(k, at * C(0, 0.55, -0.42) * A(0, PI / 2, 0) * A(0, 0, -0.4), 0.55, 140, 5, 0.24, accent, "Neon")
	end
end

function Designs.MagmaDuelist(k, main, accent)
	local rock = rgb(62, 40, 42)
	Pieces.human(k, { Skin = BROWN, Top = main, Trim = accent, Pants = rock, Boots = rock, Glove = rock })
	k.Block(V(0.6, 1.4, 0.08), V(0, 0.15, -0.47), rock, "Flat")
	Pieces.collar(k, accent)
	Pieces.coatTails(k, main, accent)
	Pieces.eyes(k, rgb(255, 190, 60), main, 0.3, true)
	Pieces.mouth(k, true)
	-- A mane like an eruption.
	Pieces.hair(k, main)
	Pieces.fringe(k, main, { { -0.55, 0.55, 0.7, 0.25 }, { 0, 0.6, 0.6, 0 }, { 0.55, 0.55, 0.7, -0.25 } })
	Pieces.points(k, main, accent, { { -0.7, 2.4, 0, 0.2, 1, 0.7, 1 }, { -0.4, 2.6, 0, 0.2, 0.45, 0.7, 1.3 }, { 0, 2.65, 0, 0.2, 0.05, 0.8, 1.6 }, { 0.4, 2.6, 0, 0.2, -0.45, 0.7, 1.3 }, { 0.7, 2.4, 0, 0.2, -1, 0.7, 1 }, { 0, 2.4, 0.7, 1, 0, 0.9, 1.4 } })
	-- One shoulder of cooling lava.
	k.Block(V(1, 0.7, 1.15), C(-1.15, 0.85, 0) * A(0, 0, 0.2), rock)
	for crack = -1, 1 do
		k.Block(V(0.12, 0.74, 1.18), C(-1.15 + crack * 0.3, 0.85, 0) * A(0, 0, 0.2 + crack * 0.3), rgb(255, 140, 40), "Neon")
		k.Spike(C(-1.3, 1.1, crack * 0.35) * A(crack * 0.3, 0, 0.5), 0.4, 0.75, 0.3, rock)
	end
	-- Twin black sabres with lava inside.
	for _, side in { -1, 1 } do
		local at = C(side * 1.16, -0.92, -0.35) * A(-0.45, 0, side * -0.25)
		Pieces.sword(k, at, 1.9, 0.42, rock, INK, accent, "Flat")
		k.Block(V(0.13, 1.85, 0.14), at * C(0, 1.42, 0), rgb(255, 130, 40), "Neon")
	end
end

function Designs.CinderOracle(k, main, accent)
	local ash = rgb(205, 200, 210)
	Pieces.human(k, { Skin = rgb(232, 214, 208), Top = main, Trim = accent, Pants = main, Boots = INK, Sleeve = shade(main, -0.25), Glove = INK })
	Pieces.robe(k, shade(main, -0.25), accent)
	Pieces.collar(k, accent)
	Pieces.cape(k, rgb(60, 48, 58), accent)
	-- Blindfolded, with a burning third eye.
	k.Block(V(1.68, 0.5, 1.58), V(0, 1.6, 0), INK, "Flat")
	k.Block(V(0.7, 0.34, 0.05), C(0, 1.6, -0.81) * A(0, 0, PI / 4) * A(0, 0, -PI / 4), accent, "Neon")
	k.Block(V(0.2, 0.46, 0.05), V(0, 1.6, -0.84), WHITE, "Neon")
	Pieces.mouth(k)
	Pieces.hair(k, ash)
	Pieces.fringe(k, ash, { { -0.68, 0.45, 1.3, 0 }, { -0.35, 0.45, 0.75, 0.05 }, { 0, 0.45, 0.6, 0 }, { 0.35, 0.45, 0.75, -0.05 }, { 0.68, 0.45, 1.3, 0 } })
	for index = -1, 1 do
		Pieces.strand(k, C(index * 0.55, 2, 1.02) * A(-0.12, 0, index * 0.1), 5, 0.6, 0.75, 0.02, ash, accent)
	end
	-- A crown of embers that turns.
	local pivot = V(0, 3.15, 0)
	for index = 0, 7 do
		local at = C(pivot) * A(0, index * PI / 4, 0) * C(0, 0, 0.95)
		k.Spin(k.Spike(at, 0.32, if index % 2 == 0 then 0.8 else 0.5, 0.12, accent, index % 2 == 0, "Neon"), 0.7, pivot, V(0, 1, 0))
	end
	-- Burning orbs that circle her.
	local middle = V(0, 0.3, 0)
	for index = 0, 3 do
		k.Spin(k.Ball(0.5, C(middle) * A(0, index * PI / 2, 0) * C(0, (index % 2) * 0.7 - 0.35, 2), rgb(255, 140, 90), "Neon"), 1.1, middle, V(0, 1, 0))
	end
	k.Block(V(0.17, 3.9, 0.17), C(1.3, -0.5, -0.45), INK, "Flat")
	Pieces.arc(k, C(1.3, 1.95, -0.45), 0.55, 290, 8, 0.24, rgb(90, 70, 80), "Metal")
	k.Ball(0.5, V(1.3, 1.95, -0.45), accent, "Neon")
end

function Designs.TitanZero(k, main, accent)
	local plate = rgb(62, 64, 80)
	Pieces.robot(k, main, IRON, accent)
	k.Block(V(1.95, 1.15, 0.3), V(0, 0.4, -0.55), plate)
	for index = -1, 1, 2 do
		k.Block(V(0.7, 0.14, 0.08), C(index * 0.5, 0.45, -0.73) * A(0, 0, index * 0.5), accent, "Neon")
	end
	k.Disc(0.62, 0.2, V(0, 0.15, -0.7), accent, "Neon")
	-- A narrow helm with a burning slit and a single great horn.
	k.Block(V(1.35, 1.2, 1.35), V(0, 1.7, 0), main)
	k.Block(V(1.5, 0.45, 1.5), V(0, 2.25, 0.04), plate, "Flat")
	k.Block(V(1.15, 0.16, 0.1), V(0, 1.78, -0.7), accent, "Neon")
	k.Block(V(0.14, 0.4, 0.1), V(0, 1.6, -0.7), accent, "Neon")
	k.Block(V(0.7, 0.5, 0.3), C(0, 1.2, -0.68), plate, "Flat")
	k.Spike(C(0, 2.35, -0.62) * A(-0.25, 0, 0), 0.3, 1.5, 0.26, accent, false, "Neon")
	for _, side in { -1, 1 } do
		k.Spike(C(side * 0.75, 1.9, 0.2) * A(0.7, 0, side * -0.35), 0.4, 1.5, 0.2, plate, side < 0)
		-- Shoulders like towers.
		k.Block(V(1.15, 1.05, 1.5), C(side * 1.6, 0.95, 0) * A(0, 0, side * -0.12), plate)
		k.Block(V(1.2, 0.16, 1.54), C(side * 1.6, 0.65, 0) * A(0, 0, side * -0.12), accent, "Neon")
		k.Spike(C(side * 1.9, 1.4, 0) * A(0, 0, side * -0.4), 0.7, 0.95, 0.6, main, side < 0)
		k.Block(V(0.95, 1.05, 1.05), V(side * 1.2, -0.72, -0.08), plate)
		k.Block(V(0.5, 0.1, 0.08), V(side * 1.2, -0.6, -0.63), accent, "Neon")
		k.Block(V(0.92, 0.7, 0.24), C(side * 0.42, -1.75, -0.5) * A(0.12, 0, 0), plate, "Flat")
		-- Wings made of blades, with a jet under each.
		for blade = 0, 3 do
			local at = C(side * 0.55, 0.8, 0.95) * A(0.1, side * 0.35, side * (-0.45 - blade * 0.36))
			k.Spike(at * C(0, 0.5, 0), 0.5, 3 - blade * 0.35, 0.16, plate, side < 0, "Metal")
			k.Block(V(0.09, 1.7 - blade * 0.2, 0.2), at * C(0, 1.3, 0), accent, "Neon")
		end
		k.Block(V(0.6, 1, 0.6), V(side * 0.5, 0.1, 0.95), IRON, "Metal")
		k.Disc(0.46, 0.2, C(side * 0.5, -0.45, 0.95) * A(PI / 2, 0, 0), rgb(255, 170, 90), "Neon")
	end
end

-- Level 5 ------------------------------------------------------------------

function Designs.VoidStepper(k, main, accent)
	Pieces.human(k, { Skin = rgb(238, 220, 235), Top = main, Trim = accent, Pants = INK, Boots = main, Glove = INK })
	Pieces.collar(k, accent)
	Pieces.eyes(k, accent, main, 0.15, true)
	Pieces.mouth(k)
	-- Hair over one eye.
	local hair = rgb(62, 40, 105)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.45, 0.85, 1.35, 0.05 }, { 0.1, 0.55, 0.75, -0.25 }, { 0.55, 0.5, 0.65, -0.25 } })
	Pieces.points(k, hair, accent, { { -0.5, 2.6, 0.3, 0.9, 0.5, 0.6, 0.9 }, { 0.5, 2.6, 0.3, 0.9, -0.5, 0.6, 0.9 }, { 0, 2.4, 0.8, 1.4, 0, 0.7, 1 } })
	Pieces.locks(k, hair, 1.2)
	k.Block(V(1.7, 0.4, 1.35), V(0, 0.88, 0), INK, "Flat")
	Pieces.strand(k, C(-0.35, 0.8, 0.65) * A(-0.7, 0, 0.2), 3, 0.5, 0.75, 0.1, INK, accent, 0.12)
	for _, side in { -1, 1 } do
		Pieces.sword(k, C(side * 1.14, -0.95, -0.25) * A(-1.1, 0, 0), 0.8, 0.24, accent, INK, main, "Neon")
	end
end

function Designs.StarlitFencer(k, main, accent)
	Pieces.human(k, { Skin = LIGHT, Top = main, Trim = accent, Pants = WHITE, Boots = shade(main, -0.35), Glove = WHITE })
	k.Block(V(0.5, 1.4, 0.08), V(0, 0.15, -0.47), WHITE, "Flat")
	for button = 0, 2 do
		k.Ball(0.14, V(0, 0.55 - button * 0.35, -0.53), GOLD)
	end
	Pieces.coatTails(k, main, accent)
	Pieces.pads(k, accent, GOLD, 0.95)
	Pieces.eyes(k, rgb(90, 130, 255), rgb(190, 165, 100), 0.08, true)
	Pieces.mouth(k, true)
	local hair = rgb(250, 232, 175)
	Pieces.hair(k, hair)
	Pieces.fringe(k, hair, { { -0.6, 0.55, 0.85, 0.2 }, { -0.1, 0.6, 0.9, 0.4 }, { 0.5, 0.5, 0.7, 0.1 } })
	-- A braid over the shoulder.
	for index = 0, 4 do
		k.Ball(0.52 - index * 0.04, V(-0.85, 1.25 - index * 0.4, 0.4 - index * 0.18), if index % 2 == 0 then hair else shade(hair, -0.15))
	end
	k.Block(V(0.3, 0.14, 0.3), V(-0.85, -0.6, -0.4), main, "Flat")
	-- A hat with a star and a feather.
	k.Block(V(2.2, 0.16, 2), C(0, 2.72, 0) * A(0, 0, 0.1), main)
	k.Block(V(1.4, 0.5, 1.3), C(0, 3, 0.05) * A(0, 0, 0.1), main)
	k.Block(V(1.44, 0.16, 1.34), C(0, 2.85, 0.05) * A(0, 0, 0.1), accent, "Flat")
	Pieces.star(k, C(0.45, 3, -0.72), 0.7, accent)
	Pieces.strand(k, C(-0.6, 3.1, 0.3) * A(-1.9, 0, 0.5), 2, 0.4, 0.7, 0.35, WHITE, accent, 0.1)
	-- A rapier.
	local at = C(1.14, -0.9, -0.35) * A(-0.55, 0, 0)
	k.Block(V(0.14, 0.6, 0.14), at, main, "Flat")
	k.Disc(0.7, 0.14, at * C(0, 0.35, 0) * A(PI / 2, 0, 0), GOLD, "Metal")
	k.Spike(at * C(0, 0.4, 0), 0.16, 3, 0.1, accent, false, "Neon")
end

function Designs.NebulaSeer(k, main, accent)
	local deep = rgb(62, 30, 90)
	Pieces.human(k, { Skin = BROWN, Top = deep, Trim = GOLD, Pants = deep, Boots = main, Sleeve = main, Glove = BROWN })
	Pieces.robe(k, main, accent)
	Pieces.collar(k, GOLD)
	Pieces.eyes(k, accent, main, -0.05, true)
	Pieces.mouth(k)
	-- Two round buns and a veil of colours.
	Pieces.hair(k, main)
	Pieces.fringe(k, main, { { -0.62, 0.5, 1, 0.05 }, { -0.25, 0.45, 0.6, 0.15 }, { 0.25, 0.45, 0.6, -0.15 }, { 0.62, 0.5, 1, -0.05 } })
	for _, side in { -1, 1 } do
		k.Ball(1.05, V(side * 0.72, 3, 0.25), main)
		Pieces.arc(k, C(side * 0.72, 3, 0.25) * A(0.5, 0, 0), 0.6, 360, 8, 0.12, GOLD, "Metal")
		Pieces.strand(k, C(side * 0.6, 1.9, 0.95) * A(-0.2, 0, side * 0.25), 4, 0.65, 0.85, 0.05, main, accent)
	end
	k.Block(V(0.24, 0.24, 0.1), C(0, 2.22, -0.96) * A(0, 0, PI / 4), accent, "Neon")
	Pieces.arc(k, C(0, 0.75, 0.62), 1.35, 230, 11, 0.42, GOLD, "Metal")
	-- A crystal ball with a galaxy inside, floating between her hands.
	k.Ball(0.95, V(0, -0.2, -1.35), accent, "Neon")
	local pivot = V(0, -0.2, -1.35)
	for index = 0, 9 do
		k.Spin(k.Block(V(0.56, 0.07, 0.07), C(pivot) * A(0.35, 0, 0.3) * A(0, index * PI / 5, 0) * C(0, 0, 0.82), rgb(255, 150, 240), "Neon"), 1.4, pivot, (A(0.35, 0, 0.3) * V(0, 1, 0)) :: Vector3)
	end
end

function Designs.OrbitSentinel(k, main, accent)
	local dark = rgb(52, 56, 82)
	Pieces.robot(k, main, dark, accent)
	-- A smooth helmet with a wide dark face and two calm eyes.
	k.Block(V(1.65, 1.4, 1.55), V(0, 1.75, 0), main)
	k.Block(V(1.35, 0.85, 0.1), V(0, 1.72, -0.79), dark, "Face")
	for _, side in { -1, 1 } do
		k.Block(V(0.3, 0.42, 0.06), V(side * 0.34, 1.74, -0.85), rgb(120, 215, 255), "Neon")
		k.Disc(0.8, 0.3, C(side * 0.92, 1.75, 0) * A(0, PI / 2, 0), accent)
		k.Disc(0.5, 0.36, C(side * 0.94, 1.75, 0) * A(0, PI / 2, 0), rgb(120, 215, 255), "Neon")
		k.Spike(C(side * 0.98, 2.1, 0.15) * A(0.35, 0, side * -0.15), 0.4, 1.4, 0.16, main, side < 0)
		-- Shoulders that float.
		k.Ball(1.15, V(side * 1.5, 0.95, 0), main)
		Pieces.arc(k, C(side * 1.5, 0.95, 0) * A(PI / 2, 0, 0), 0.68, 360, 8, 0.14, accent, "Neon")
		-- Panels like a satellite's.
		for panel = 0, 1 do
			local at = C(side * (1.35 + panel * 1), 1.5 + panel * 0.4, 1.05) * A(0, 0, side * 0.35)
			k.Block(V(0.92, 1.5, 0.1), at, accent, "Flat")
			k.Block(V(0.98, 0.1, 0.14), at, main, "Flat")
			k.Block(V(0.1, 1.56, 0.14), at, main, "Flat")
		end
	end
	k.Disc(0.78, 0.18, V(0, 0.35, -0.56), rgb(120, 215, 255), "Neon")
	-- A planet's ring around the waist, with a moon.
	local pivot, tilt = V(0, -0.45, 0), A(0.2, 0, -0.24)
	local axis = (tilt * V(0, 1, 0)) :: Vector3
	for index = 0, 15 do
		local at = C(pivot) * tilt * A(0, index * PI / 8, 0) * C(0, 0, 2)
		k.Spin(k.Block(V(0.82, 0.08, 0.42), at, if index % 2 == 0 then accent else rgb(120, 215, 255), "Neon"), 0.7, pivot, axis)
	end
	k.Spin(k.Ball(0.65, C(pivot) * tilt * C(0, 0, 2.05), WHITE, "Flat"), 0.7, pivot, axis)
end

function Designs.EclipsePhantom(k, main, accent)
	local shadow = rgb(48, 38, 62)
	Pieces.human(k, { Skin = rgb(225, 215, 230), Top = main, Trim = accent, Pants = main, Boots = shadow, Sleeve = shadow, Glove = accent })
	Pieces.collar(k, accent)
	Pieces.cape(k, main, rgb(120, 70, 30))
	Pieces.pads(k, main, accent, 1.3)
	-- Half a golden mask, and one burning eye behind it.
	Pieces.eyes(k, accent, WHITE, 0.3, true)
	k.Block(V(0.82, 1.42, 0.08), V(-0.4, 1.65, -0.8), accent, "Metal")
	k.Block(V(0.46, 0.16, 0.06), C(-0.4, 1.58, -0.86) * A(0, 0, -0.3), rgb(255, 80, 50), "Neon")
	k.Block(V(0.1, 0.5, 0.06), V(-0.4, 1.15, -0.86), main, "Flat")
	-- White hair under a black hood.
	Pieces.fringe(k, WHITE, { { 0.15, 0.55, 0.85, -0.2 }, { 0.6, 0.55, 1.15, -0.05 } })
	Pieces.locks(k, WHITE, 1.8)
	k.Block(V(1.95, 0.5, 1.9), V(0, 2.62, 0.08), main)
	k.Block(V(1.95, 1.75, 0.35), V(0, 1.85, 0.95), main)
	for _, side in { -1, 1 } do
		k.Block(V(0.26, 1.6, 1.5), V(side * 0.96, 1.85, 0.2), shadow, "Flat")
		k.Spike(C(side * 0.65, 2.75, -0.35) * A(0.15, 0, side * -0.55), 0.42, 1.5, 0.3, accent, side < 0, "Metal")
		-- Golden rings with blades, one in each hand.
		local at = C(side * 1.2, -1.05, -0.65) * A(0, PI / 2, 0)
		Pieces.arc(k, at, 0.62, 360, 9, 0.16, accent, "Neon")
		for blade = 0, 3 do
			k.Spike(at * A(0, 0, blade * PI / 2 + 0.4) * C(0, 0.62, 0), 0.34, 0.6, 0.08, accent, false, "Metal")
		end
	end
	-- The eclipse: a black sun with a burning edge that slowly turns.
	local pivot = V(0, 1.6, 1.9)
	k.Disc(3.7, 0.1, pivot + V(0, 0, 0.12), accent, "Neon")
	k.Disc(3.3, 0.16, pivot, rgb(8, 6, 12))
	for ray = 0, 11 do
		local length = if ray % 3 == 0 then 1.35 else 0.75
		k.Spin(k.Spike(C(pivot) * A(0, 0, ray * PI / 6) * C(0, 1.8, 0.1), 0.42, length, 0.08, accent, ray % 2 == 0, "Neon"), 0.35, pivot)
	end
end

return Designs
