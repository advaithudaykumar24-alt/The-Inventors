--!strict
-- The gateway on each player's island: a deep arch of old, dark stone with round columns, on
-- round steps. On each player's device, Portals paints the swirl inside it wherever it finds the
-- tag, and PortalWorlds adds the lights and the pieces of the island's world. The frame is made of 3D
-- models (Shared/PortalKit), with plain parts under them, like the great portal in town.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PortalKit = require(ReplicatedStorage.Shared.PortalKit)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local Brush = require(script.Parent.Parent.Decorations.Brush)
local addSign = require(script.Parent.addSign)

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local M = Enum.Material

-- Client/PortalWorlds is made for these three numbers.
local BLOCK = 1.8 -- studs. How thick the frame is.
local COLUMNS, ROWS = 6, 8 -- of those, with the frame
local LAYERS = 3 -- from front to back

local STONE = RGB(168, 162, 168)
local DARK, DARK_LIGHT = RGB(58, 50, 74), RGB(82, 70, 102)
local BRASS = RGB(178, 142, 80)
local PORTAL, DEEP = RGB(190, 110, 255), RGB(38, 10, 84)

-- Faces the front of its place, which is on the ground. Returns the part that its prompt goes on.
return function(parent: Instance, place: CFrame, text: string): BasePart
	local portal = Instance.new("Model")
	portal.Name = "Portal"
	local wide, high, deep = COLUMNS * BLOCK, ROWS * BLOCK, LAYERS * BLOCK
	local t = Brush.tool(portal, place, 1, Random.new(5), true)
	local function name(part: BasePart, called: string): BasePart
		part.Name = called
		return part
	end
	local hasModels = PortalKit.isHere()
	-- For players to bump into. The model is in front of it.
	local function core(part: BasePart): BasePart
		if hasModels then
			part.Transparency = 1
			part.CastShadow = false
		end
		return part
	end

	-- What players walk on is a block. The steps look round.
	name(t.Round(V(wide + 5.4, 0.6, 13.4), V(0, 0.3, -0.9), STONE, nil, M.Slate), "Base")
	name(t.Round(V(wide + 2.2, 0.6, 11), V(0, 0.9, -0.6), STONE, nil, M.Slate), "Step")
	for _, step in { { wide + 3.2, 0.3, 10.4, -1.2 }, { wide - 1.2, 0.9, 8.2, -0.7 } } do
		local block = t.Put(V(step[1], 0.6, step[3]), V(0, step[2], step[4]), STONE, "Solid", M.Slate)
		block.Transparency = 1
	end

	-- The frame: a solid core, with a round column at every corner.
	local side = wide / 2 - BLOCK / 2
	for _, x in { -1, 1 } do
		name(core(t.Put(V(BLOCK, high, deep - 1.6), V(x * side, high / 2, 0), DARK, "Solid", M.Slate)), "FrameBlock")
		for _, z in { -1, 1 } do
			local foot = C(x * side, 0, z * (deep / 2 - BLOCK / 2))
			name(core(t.Round(V(BLOCK, high, BLOCK), foot * C(0, high / 2, 0), DARK_LIGHT, "Solid", M.Slate)), "FrameBlock")
			if hasModels then
				name(PortalKit.put(portal, "Column", place * foot, V(0.62, high / 19.2, 0.62)), "Frame")
				continue
			end
			t.Round(V(2.5, 0.9, 2.5), foot * C(0, 1.4, 0), DARK, nil, M.Slate)
			t.Round(V(2.2, 0.35, 2.2), foot * C(0, 2, 0), BRASS, nil, M.Metal)
			t.Round(V(2.2, 0.3, 2.2), foot * C(0, high * 0.52, 0), DARK, nil, M.Slate)
			t.Round(V(2.2, 0.35, 2.2), foot * C(0, high - 2.3, 0), BRASS, nil, M.Metal)
			t.Round(V(2.5, 1, 2.5), foot * C(0, high - 1.6, 0), DARK, nil, M.Slate)
			Brush.crack(t, foot * C(0.1, high * 0.36, -BLOCK / 2 - 0.02), 2.6, RGB(30, 24, 40))
		end
	end
	for _, y in { BLOCK / 2, high - BLOCK / 2 } do
		name(core(t.Put(V(wide - BLOCK * 2, BLOCK, deep - 0.6), V(0, y, 0), DARK, "Solid", M.Slate)), "FrameBlock")
	end
	-- Rounded edges along the top, and a keystone.
	for _, z in { -1, 1 } do
		if hasModels then
			local turn = A(0, if z < 0 then 0 else PI, 0)
			name(PortalKit.put(portal, "HomeGate", place * turn), "Frame")
			name(PortalKit.put(portal, "HomeSide", place * turn), "Frame")
			continue
		end
		Brush.bar(t, V(-wide / 2 + BLOCK, high - 0.55, z * (deep / 2 - 0.55)), V(wide / 2 - BLOCK, high - 0.55, z * (deep / 2 - 0.55)), 1.1, DARK_LIGHT, nil, M.Slate)
		Brush.bar(t, V(-wide / 2 + BLOCK, high - BLOCK + 0.1, z * (deep / 2 - 0.4)), V(wide / 2 - BLOCK, high - BLOCK + 0.1, z * (deep / 2 - 0.4)), 0.4, BRASS, nil, M.Metal)
	end
	addSign(name(t.Put(V(10.5, 2.4, 4.4), V(0, high + 1.2, 0), UiStyle.Colors.Purple), "Top"), text)
	for _, y in { high + 0.05, high + 2.45 } do
		t.Put(V(11.1, 0.35, 4.9), V(0, y, 0), DARK, nil, M.Wood)
	end
	-- Moss and ivy on the side where the sun never comes.
	Brush.ivy(t, C(wide / 2 + 0.05, high - 1, 1) * A(0, -PI / 2, 0), 3, 9)
	Brush.moss(t, C(-wide / 2, 1, -3.6), 3)
	Brush.moss(t, C(3.4, high + 2.6, -2.3), 3.2)
	for index = 1, 9 do
		local turn = A(0, index / 9 * 2 * PI + 0.3, 0)
		local out = (turn * C(0, 0, 1)).Position
		local size = t.Random:NextNumber(0.9, 1.8)
		t.Leaf(V(size * 1.4, size * 0.8, size), C(out.X * (wide / 2 + 2.6), size * 0.2, out.Z * 6.6 - 0.9), Brush.vary(t, Brush.Moss))
	end

	-- The dark sheet behind the swirl, a little thinner than the part the swirl is painted on.
	local opening = V(wide - BLOCK * 2, high - BLOCK * 2, 0.4)
	name(t.Put(opening - V(0, 0, 0.1), V(0, high / 2, 0), DEEP, "Flat", M.SmoothPlastic), "Water")
	local surface = name(t.Put(opening, V(0, high / 2, 0), PORTAL, "Flat", M.SmoothPlastic), "Surface")
	surface.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color = PORTAL
	light.Range = 18
	light.Parent = surface
	CollectionService:AddTag(surface, "PortalSurface")
	portal.Parent = parent
	return surface
end
